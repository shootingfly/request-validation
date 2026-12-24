---
description: A complete endpoint on Crystal's own HTTP server, and what to take care of before the contract runs.
---

# In an HTTP Server

The library starts where the bytes have arrived. This page shows the part before it, with Crystal's own server.

## A complete endpoint

```crystal [src/server.cr]
require "http/server"
require "request_validation"

class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true, max_size: 254
    required :password, String, min_size: 12, max_size: 128
  end
end

MAX_BODY = 64 * 1024

# The body as text, or nil if it's larger than the limit.
def read_body(request) : String?
  source = request.body
  return "" unless source
  text = IO::Memory.new
  copied = IO.copy(source, text, MAX_BODY + 1)
  copied > MAX_BODY ? nil : text.to_s
end

contract = SignUpContract.new

server = HTTP::Server.new do |context|
  context.response.content_type = "application/json"

  unless body = read_body(context.request)
    context.response.status_code = 413
    context.response.headers["Connection"] = "close"
    context.response.print({error: "body_too_large"}.to_json)
    next
  end

  result = contract.from_json(body)
  if result.success?
    context.response.status_code = 201
    context.response.print({email: result.value!.email}.to_json)
  else
    unreadable = result.errors.any? { |error| error.code == :invalid_json }
    context.response.status_code = unreadable ? 400 : 422
    context.response.print({errors: result.errors}.to_json)
  end
end

server.bind_tcp 8080
server.listen
```

```sh
curl localhost:8080 -d '{"email":"ada@example.com","password":"short"}'
# {"errors":[{"path":["password"],"code":"min_size","params":{"num":12}}]}
```

The repository has a [longer version](https://github.com/shootingfly/request-validation/tree/main/examples) with timeouts and a check of the `Content-Type`.

## What's your job

**Limit the body before reading it.** `max_size: 80` is checked after everything is in memory, so it doesn't protect you from a body of 2 GB. `Content-Length` isn't enough either, since a client can leave it out.

**Set timeouts.** A client that sends one byte a minute holds a connection open. A proxy such as nginx can take care of both this and the size.

**Mind the number of errors.** They're all collected, so 10,000 bad elements give 10,000 errors, and the response can be larger than the request. Limit your arrays with a small body, or send only the first errors:

```crystal
context.response.print({errors: result.errors.first(50)}.to_json)
```

**Send back what you chose.** Print the fields you want, as above, not the whole input.

## Queries and forms

```crystal
result = contract.from_params(context.request.query_params)
result = contract.from_params(HTTP::Params.parse(body))        # a form
```

If a request has both, [merge them](/guide/input#several-sources).

## With a framework

Any framework that gives you the body as a string works the same way. [Runcobo](https://runcobo.github.io/runcobo/guide/contracts) does all of this for you, including the merge.
