require "./support/registration_handler"

server = RegistrationExample::Server.new([RegistrationExample::Handler.new])
address = server.bind_tcp("127.0.0.1", ENV.fetch("PORT", "8080").to_i)
puts "Listening on http://#{address}"
Signal::INT.trap { server.close }
Signal::TERM.trap { server.close }
server.listen
