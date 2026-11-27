require "http/server"
require "../../src/request_validation"

module RegistrationExample
  MAX_BODY_BYTES = 65_536

  class Server < HTTP::Server
    protected def dispatch(io)
      if io.is_a?(TCPSocket)
        io.read_timeout = 5.seconds
        io.write_timeout = 5.seconds
      end
      super
    end
  end

  class ProfileContract < RequestValidation::Contract
    schema do
      required :name, String, filled: true, max_size: 80
      optional :age, Int32, gteq: 18, lteq: 150
    end
  end

  class RegistrationContract < RequestValidation::Contract
    schema do
      required :profile, ProfileContract
      required :tags, Array(String), max_size: 10
      required :password, String, min_size: 12, max_size: 128
      required :password_confirmation, String
    end

    rule :password, :password_confirmation do |password, confirmation, errors|
      errors.add(:password_confirmation, :does_not_match) unless password == confirmation
    end
  end

  # Request size is bounded before parsing, including chunked bodies.
  # Reuse is safe for this stateless contract; custom rules must avoid shared mutable state.
  class Handler
    include HTTP::Handler

    @contract = RegistrationContract.new

    def call(context : HTTP::Server::Context) : Nil
      context.response.content_type = "application/json"
      unless context.request.method == "POST" && context.request.path == "/register"
        respond(context, 404, "not_found")
        return
      end
      unless context.request.headers["Content-Type"]?.try(&.split(';', 2).first.strip.downcase) == "application/json"
        respond(context, 415, "unsupported_media_type")
        return
      end
      content_length = context.request.headers["Content-Length"]?.try(&.to_u64?)
      if (content_length || 0_u64) > MAX_BODY_BYTES
        reject_large_body(context)
        return
      end

      buffer = Bytes.new(4_096)
      body = IO::Memory.new
      if source = context.request.body
        begin
          loop do
            count = source.read(buffer)
            break if count == 0
            if body.size + count > MAX_BODY_BYTES
              reject_large_body(context)
              return
            end
            body.write(buffer[0, count])
          end
        rescue IO::TimeoutError
          context.response.headers["Connection"] = "close"
          respond(context, 408, "request_timeout")
          return
        rescue IO::Error
          reject_invalid_body(context)
          return
        end
      end
      if content_length && content_length != body.size
        reject_invalid_body(context)
        return
      end

      result = @contract.from_json(body.to_s)
      if result.success?
        # Export selected validated fields; never echo passwords or unknown input.
        context.response.status_code = 201
        context.response.print({name: result.value!.profile.name, tags: result.value!.tags}.to_json)
      else
        context.response.status_code = result.errors.any? { |error| error.code == :invalid_json } ? 400 : 422
        context.response.print({errors: result.errors}.to_json)
      end
    end

    private def reject_large_body(context) : Nil
      context.response.headers["Connection"] = "close"
      respond(context, 413, "body_too_large")
    end

    private def reject_invalid_body(context) : Nil
      context.response.headers["Connection"] = "close"
      respond(context, 400, "invalid_body")
    end

    private def respond(context, status, code) : Nil
      context.response.status_code = status
      context.response.print({error: code}.to_json)
    end
  end
end
