require "http/client"
require "../../examples/support/registration_handler"

module HTTPHarness
  VALID_BODY = %({"profile":{"name":"Alice","age":20},"tags":["one"],"password":"long-password","password_confirmation":"long-password"})

  def self.with_server(&)
    server = RegistrationExample::Server.new([RegistrationExample::Handler.new])
    address = server.bind_tcp("127.0.0.1", 0)
    finished = Channel(Nil).new(1)
    spawn do
      begin
        server.listen
      ensure
        finished.send(nil)
      end
    end
    begin
      yield address
    ensure
      server.close
      select
      when finished.receive
      when timeout(10.seconds)
        raise "Server did not shut down"
      end
    end
  end

  def self.client(address)
    client = HTTP::Client.new(address.address, address.port)
    client.connect_timeout = 5.seconds
    client.read_timeout = 5.seconds
    client.write_timeout = 5.seconds
    client
  end

  def self.post(client, body : String | IO)
    client.post("/register", HTTP::Headers{"Content-Type" => "application/json"}, body)
  end
end
