# request_validation

[![Validate](https://github.com/shootingfly/request-validation/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/shootingfly/request-validation/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/shootingfly/request-validation)](https://github.com/shootingfly/request-validation/releases)
[![Docs](https://img.shields.io/badge/docs-online-blue)](https://shootingfly.github.io/request-validation/)
[![Crystal](https://img.shields.io/badge/crystal-%3E%3D%201.22-black?logo=crystal)](https://crystal-lang.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[简体中文](README.zh-CN.md)

Typed requests for Crystal. Say which fields you accept, and get values with real types, or a list of everything that is wrong. It works with any framework and needs nothing but the standard library.

**[Quick Start](https://shootingfly.github.io/request-validation/guide/quick-start)** · [Why request_validation?](https://shootingfly.github.io/request-validation/guide/introduction) · [Cheat Sheet](https://shootingfly.github.io/request-validation/guide/cheatsheet) · [Documentation](https://shootingfly.github.io/request-validation/)

## Declare it, then use it

```crystal
require "request_validation"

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

result = SignUpContract.new.from_json(%({"email": "", "password": "short", "age": "20"}))

if result.success?
  result.value!.email   # String
  result.value!.age     # Int32 | Nil
else
  puts result.errors.to_json
end
```

Every problem comes back at once, as data:

```json
[
  {"path": ["password_confirmation"], "code": "missing", "params": {}},
  {"path": ["age"], "code": "invalid_type", "params": {"expected": "Int32"}},
  {"path": ["email"], "code": "filled", "params": {}},
  {"path": ["password"], "code": "min_size", "params": {"num": 12}}
]
```

It reads query strings and forms too, tells a missing field from a `null` one, and checks nested objects and arrays. A mistake in a contract stops the build.

## Installation

You need Crystal 1.22 or newer.

```yaml
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

## More

- Contracts: [fields](https://shootingfly.github.io/request-validation/guide/fields), [types](https://shootingfly.github.io/request-validation/guide/types), [constraints](https://shootingfly.github.io/request-validation/guide/constraints), [objects and arrays](https://shootingfly.github.io/request-validation/guide/nested), [rules](https://shootingfly.github.io/request-validation/guide/rules)
- [Use it in an HTTP server](https://shootingfly.github.io/request-validation/guide/http-server)
- [Recipes](https://shootingfly.github.io/request-validation/guide/recipes)
- [Error codes](https://shootingfly.github.io/request-validation/reference/errors)
- [Changelog](CHANGELOG.md)
- [Contributing](https://shootingfly.github.io/request-validation/contributing)

Released under the [MIT License](LICENSE).
