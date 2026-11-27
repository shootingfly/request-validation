require "../spec/support/http_harness"

# A reproducible release smoke/load check, not a capacity promise for an application.
module ProductionCheck
  CLIENTS             =  16
  REQUESTS_PER_CLIENT = 250
  MAX_SECONDS         =  60
  MAX_LIVE_GROWTH     = 32_u64 * 1024 * 1024

  def self.live_bytes : UInt64
    stats = GC.stats
    stats.heap_size - stats.free_bytes
  end

  def self.run
    # Warm the server and parser before taking the memory baseline.
    contract = RegistrationExample::RegistrationContract.new
    100.times { contract.from_json(HTTPHarness::VALID_BODY).value! }
    GC.collect
    before = live_bytes
    allocations_before = GC.stats.total_bytes
    latencies = [] of Float64
    statuses = Hash(Int32, Int32).new(0)
    started = Time.instant

    HTTPHarness.with_server do |address|
      completed = Channel(Tuple(Array(Float64), Hash(Int32, Int32), String?)).new(CLIENTS)
      CLIENTS.times do |worker|
        spawn do
          samples = [] of Float64
          counts = Hash(Int32, Int32).new(0)
          failure = nil.as(String?)
          client = HTTPHarness.client(address)
          begin
            REQUESTS_PER_CLIENT.times do |index|
              name = "worker_#{worker}_#{index}"
              valid = HTTPHarness::VALID_BODY.sub("Alice", name)
              body, expected = case index % 5
                               when 0 then {valid, 201}
                               when 1 then {valid.sub("\"age\":20", "\"age\":\"20\""), 422}
                               when 2 then {"{", 400}
                               when 3 then {valid.sub("\"tags\":", "\"unknown\":true,\"tags\":"), 422}
                               else        {valid.sub("\"password_confirmation\":\"long-password\"", "\"password_confirmation\":\"wrong\""), 422}
                               end
              request_started = Time.instant
              response = HTTPHarness.post(client, body)
              samples << (Time.instant - request_started).total_milliseconds
              raise "Unexpected status #{response.status_code}, expected #{expected}" unless response.status_code == expected
              parsed = JSON.parse(response.body)
              if expected == 201
                raise "Output leaked between requests" unless parsed["name"].as_s == name
              else
                raise "Missing structured errors" if parsed["errors"].as_a.empty?
              end
              raise "Response exposed password input" if response.body.includes?("long-password")
              counts[response.status_code] += 1
            end
          rescue exception
            failure = "#{exception.class}: #{exception.message}"
          ensure
            client.close
            completed.send({samples, counts, failure})
          end
        end
      end
      CLIENTS.times do
        select
        when result = completed.receive
          samples, counts, failure = result
          raise failure if failure
          latencies.concat(samples)
          counts.each { |status, count| statuses[status] += count }
        when timeout(60.seconds)
          raise "Concurrent request check timed out"
        end
      end
    end
    elapsed = (Time.instant - started).total_seconds
    raise "Request budget exceeded: #{elapsed}s" if elapsed > MAX_SECONDS

    # Repeated error-heavy payloads exercise allocation, error paths and recovery.
    large_started = Time.instant
    invalid_tags = HTTPHarness::VALID_BODY.sub("[\"one\"]", Array.new(10_000, false).to_json)
    raise "Stress body exceeds example's request budget" if invalid_tags.bytesize > RegistrationExample::MAX_BODY_BYTES
    50.times do
      result = contract.from_json(invalid_tags)
      raise "Lost array errors" unless result.errors.size == 10_000
      raise "Wrong final error path" unless result.errors.last.path == ["tags", 9_999]
      JSON.parse(result.errors.to_json)
      contract.from_json(HTTPHarness::VALID_BODY).value!
    end
    large_seconds = (Time.instant - large_started).total_seconds
    raise "Large-input budget exceeded" if large_seconds > MAX_SECONDS
    GC.collect
    after = live_bytes
    growth = after > before ? after - before : 0_u64
    raise "Retained memory grew by #{growth} bytes" if growth > MAX_LIVE_GROWTH
    latencies.sort!
    percentile = ->(fraction : Float64) { latencies[((latencies.size - 1) * fraction).to_i] }
    puts({
      crystal:                Crystal::VERSION,
      target:                 {{ Crystal::DESCRIPTION }},
      clients:                CLIENTS,
      requests:               latencies.size,
      statuses:               statuses,
      elapsed_seconds:        elapsed,
      requests_per_second:    latencies.size / elapsed,
      latency_ms_p50:         percentile.call(0.50),
      latency_ms_p95:         percentile.call(0.95),
      latency_ms_p99:         percentile.call(0.99),
      latency_ms_max:         latencies.last,
      large_input_iterations: 50,
      errors_per_large_input: 10_000,
      large_input_seconds:    large_seconds,
      live_bytes_before:      before,
      live_bytes_after:       after,
      retained_growth_bytes:  growth,
      allocated_bytes:        GC.stats.total_bytes - allocations_before,
      heap_bytes_after:       GC.stats.heap_size,
      passed:                 true,
    }.to_json)
  end
end

ProductionCheck.run
