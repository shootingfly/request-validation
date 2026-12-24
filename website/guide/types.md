---
description: The types a field can have, and why text in a URL is converted while a string in JSON isn't.
---

# Types & Conversion

| Type | In JSON | In a query or form |
| --- | --- | --- |
| `String` | A string | Any text |
| `Int32`, `Int64` | An integer in range | `42`, `-7`, `+3`, `007` |
| `Float64` | Any number | `1.5`, `.5`, `1e3` |
| `Bool` | `true`, `false` | Exactly `true` or `false` |
| `Array(T)` of these | An array | `?tag=a&tag=b` |
| `JSON::Any` | Anything | Text |
| Another contract, or an array of them | An object, or an array of objects | — |

A value that doesn't fit gives `invalid_type`, with the type you expected.

## Two sets of rules

```crystal
class SearchContract < RequestValidation::Contract
  schema do
    optional :page, Int32
    optional :open, Bool
  end
end

SearchContract.new.from_params({"page" => "2"}).success?       # => true
SearchContract.new.from_json(%({"page": "2"})).success?        # => false
SearchContract.new.from_json(%({"page": 2})).success?          # => true
```

A URL has no way to say "number": everything in it is text, so text is converted. JSON does have numbers. A client that sends `"2"` has a bug, and accepting it would hide the bug.

## Numbers

- `Int32` and `Int64` never round. `1.0` in JSON isn't an integer, and neither is `"1.5"` in a form.
- A number too large for its type is an error, not a wrong value.
- `Float64` takes integers too. `NaN` and infinity are refused.
- Don't use `Float64` for money. Take an `Int64` in cents, or a `String` that you parse with `BigDecimal`.

## Booleans

In a form, only `true` and `false` count. `1`, `on`, `yes` and `TRUE` are errors. A browser sends `on` for a ticked checkbox, so give it `value="true"`.

## Strings

They arrive unchanged. Nothing is trimmed, and `""` doesn't become `nil`. Text that isn't valid UTF-8 is an error.

## Dates, UUIDs and the rest

Take a `String`, and check it with a [rule](/guide/rules#check-a-format). Convert it where you use it.

## Free-form data

`JSON::Any` accepts whatever is there, unchecked. Use it for data you store without looking inside, not to save writing a [nested contract](/guide/nested).
