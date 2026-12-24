---
description: Write a contract for a sign-up form, one step at a time, and see what each part does.
---

# Quick Start

You'll check a sign-up form: first its fields, then their limits, then a rule that compares two of them. Every step runs by itself.

## 1. Create a project

```sh
crystal init app signup
cd signup
```

Add the library to the end of `shard.yml`:

```yaml [shard.yml]
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

```sh
shards install
```

## 2. Declare the fields

```crystal [src/demo.cr]
require "request_validation"

class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String
    required :password, String
    optional :age, Int32
  end
end

result = SignUpContract.new.from_json(%({"email": "ada@example.com", "password": "correct horse"}))
puts result.value!.email
```

```sh
crystal run src/demo.cr
# ada@example.com
```

`email` is a `String`, because it's required. `age` is an `Int32?`, because it may be missing, and Crystal won't let you forget that.

## 3. Send something wrong

Replace the last two lines:

```crystal [src/demo.cr]
result = SignUpContract.new.from_json(%({"email": 42, "agee": 30}))
if result.success?
  puts result.value!.email
else
  result.errors.each { |error| puts error.to_json }
end
```

```text
{"path":["agee"],"code":"unexpected_key","params":{}}
{"path":["email"],"code":"invalid_type","params":{"expected":"String"}}
{"path":["password"],"code":"missing","params":{}}
```

All three problems at once, including the misspelled `agee`. `value!` would raise here, so you can't use bad data by accident.

## 4. Add limits

An empty email passes so far, since `""` is a `String`. Say more:

```crystal
schema do
  required :email, String, filled: true, max_size: 254
  required :password, String, min_size: 12
  optional :age, Int32, gteq: 18
end
```

With `{"email": "", "password": "short", "age": 7}` you now get:

```text
{"path":["email"],"code":"filled","params":{}}
{"path":["password"],"code":"min_size","params":{"num":12}}
{"path":["age"],"code":"gteq","params":{"num":18}}
```

`params` holds the limit, ready for a message such as "at least 12 characters".

## 5. Compare two fields

A `rule` names the fields it needs. The block gets their values, and `errors` to report to:

```crystal
class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true, max_size: 254
    required :password, String, min_size: 12
    required :password_confirmation, String
    optional :age, Int32, gteq: 18
  end

  rule :password, :password_confirmation do |password, confirmation, errors|
    errors.add(:password_confirmation, :does_not_match) unless password == confirmation
  end
end
```

`password` is a `String` here, not a `String?`. The rule runs only if both fields were sent and are valid.

## 6. Read a form instead

The same contract reads query strings and forms, where everything is text:

```crystal
form = HTTP::Params.parse("email=ada%40example.com&password=correct+horse&password_confirmation=correct+horse&age=36")
SignUpContract.new.from_params(form).value!.age   # => 36
```

`"36"` became a number. In JSON it wouldn't: there, `"age": "36"` is a mistake. [Types & Conversion](/guide/types) explains why.

## Where to go next

- **Know your fields.** [Fields](/guide/fields) covers `null` and what "required" means.
- **Go deeper.** [Objects & Arrays](/guide/nested) puts contracts inside contracts.
- **Put it to work.** [In an HTTP Server](/guide/http-server) is a complete endpoint.
- **Look something up.** The [Cheat Sheet](/guide/cheatsheet) has it all on one page.
