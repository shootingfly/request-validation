require "./spec_helper"
require "./support/http_harness"

describe "registration service over a real TCP socket" do
  it "returns validated output and structured client errors without secrets" do
    HTTPHarness.with_server do |address|
      client = HTTPHarness.client(address)
      begin
        response = HTTPHarness.post(client, HTTPHarness::VALID_BODY)
        response.status_code.should eq(201)
        JSON.parse(response.body)["name"].as_s.should eq("Alice")
        response.body.should_not contain("password")

        invalid = HTTPHarness::VALID_BODY.sub("\"age\":20", "\"age\":\"20\"").sub("\"tags\":[\"one\"]", "\"tags\":[false]")
        response = HTTPHarness.post(client, invalid)
        response.status_code.should eq(422)
        errors = JSON.parse(response.body)["errors"].as_a
        errors.map { |error| error["path"].to_json }.should eq([%(["profile","age"]), %(["tags",0])])
        response.body.should_not contain("long-password")

        response = HTTPHarness.post(client, HTTPHarness::VALID_BODY.sub("\"age\":20", "\"age\":17").sub("\"password_confirmation\":\"long-password\"", "\"password_confirmation\":\"wrong\""))
        response.status_code.should eq(422)
        response.body.should contain("gteq")
        response.body.should contain("does_not_match")

        HTTPHarness.post(client, "{").status_code.should eq(400)
        client.post("/register", body: "{}").status_code.should eq(415)
        client.get("/missing").status_code.should eq(404)
        HTTPHarness.post(client, HTTPHarness::VALID_BODY.sub("\"tags\":", "\"secret\":true,\"tags\":")).status_code.should eq(422)
        HTTPHarness.post(client, HTTPHarness::VALID_BODY).status_code.should eq(201)
      ensure
        client.close
      end
    end
  end

  it "rejects oversized content-length and chunked bodies before validation" do
    HTTPHarness.with_server do |address|
      oversized = "x" * (RegistrationExample::MAX_BODY_BYTES + 1)
      [oversized, IO::Sized.new(IO::Memory.new(oversized), oversized.bytesize)].each do |body|
        client = HTTPHarness.client(address)
        begin
          response = HTTPHarness.post(client, body)
          response.status_code.should eq(413)
          response.body.should eq(%({"error":"body_too_large"}))
        ensure
          client.close
        end
      end
    end
  end

  it "accepts the exact body budget and refuses huge lengths without reading a body" do
    HTTPHarness.with_server do |address|
      client = HTTPHarness.client(address)
      begin
        body = HTTPHarness::VALID_BODY.ljust(RegistrationExample::MAX_BODY_BYTES)
        HTTPHarness.post(client, body).status_code.should eq(201)
        HTTPHarness.post(client, IO::Sized.new(IO::Memory.new(body), body.bytesize)).status_code.should eq(201)
      ensure
        client.close
      end

      socket = TCPSocket.new(address.address, address.port)
      socket.read_timeout = 5.seconds
      begin
        socket << "POST /register HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/json\r\nContent-Length: 18446744073709551615\r\nExpect: 100-continue\r\n\r\n"
        socket.flush
        response = HTTP::Client::Response.from_io(socket)
        response.status_code.should eq(413)
      ensure
        socket.close
      end
    end
  end

  it "returns a client error for malformed chunk framing" do
    HTTPHarness.with_server do |address|
      socket = TCPSocket.new(address.address, address.port)
      socket.read_timeout = 5.seconds
      begin
        socket << "POST /register HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/json\r\nTransfer-Encoding: chunked\r\n\r\ninvalid\r\n"
        socket.flush
        response = HTTP::Client::Response.from_io(socket)
        response.status_code.should eq(400)
        response.body.should eq(%({"error":"invalid_body"}))
      ensure
        socket.close
      end
    end
  end
end
