---
description: request_validation on one page — fields, types, constraints, rules, input, results and errors.
outline: [2, 2]
---

# Cheat Sheet

For when you know what you want and forgot how to write it. Each section links to its guide.

## A contract

```crystal
class OrderContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, strip: true, max_size: 80
    required :quantity, Int64, gteq: 1, lteq: 100
    optional :note, String, nullable: true
    optional :sort, String, allowed_values: ["newest", "oldest"]
    optional :tags, Array(String), max_size: 5, items: {filled: true, max_size: 30}
    optional :extra, JSON::Any
  end

  rule :title, :note do |title, note, errors|
    errors.add(:note, :same_as_title) if title == note
  end
end
```

## Fields

| | Left out | `null` | You get |
| --- | --- | --- | --- |
| `required :a, Int32` | Error | Error | `Int32` |
| `required :a, Int32, nullable: true` | Error | OK | `Int32?` |
| `optional :a, Int32` | OK | Error | `Int32?` |
| `optional :a, Int32, nullable: true` | OK | OK | `Int32?` |

`output.a_present?` says whether it was sent. [Fields](/guide/fields)

## Types

`String` `Int32` `Int64` `Float64` `Bool` `JSON::Any`, `Array(T)` of these, another contract, `Array(AContract)`. [Types](/guide/types) · [Objects & Arrays](/guide/nested)

## Constraints

| | |
| --- | --- |
| Strings, arrays | `filled:` `min_size:` `max_size:` `size:` `allow_blank:` |
| Strings | `strip:` `allowed_values:` |
| Numbers | `gt:` `gteq:` `lt:` `lteq:` |
| Items of an array | `items: {...}` |

[Constraints](/guide/constraints)

## Rules

| | |
| --- | --- |
| `rule :a, :b do \|a, b, errors\|` | Runs if both are valid |
| `rule do \|errors\|` | Always runs |
| `errors.add(:a, :code)` | Blame a field |
| `errors.base(:code)` | Blame the whole input |
| `errors.present?(:a)` | Was it sent? |

[Rules](/guide/rules)

## Read

```crystal
contract = OrderContract.new                       # or .new(unknown_keys: :strip)
contract.from_json(%({"title": "Tea", "quantity": 2}))
contract.from_params(HTTP::Params.parse("title=Tea&quantity=2"))
contract.from_params({"title" => "Tea", "quantity" => "2"})
```

[Reading Input](/guide/input)

## Results

```crystal
result = OrderContract.new.from_json(%({"title": "Tea", "quantity": 2}))
if result.success?
  result.value!.title                              # typed
  result.value!.to_input                           # only what was sent
else
  result.errors.each { |error| puts error.path, error.code, error.params }
end
```

[Results & Errors](/guide/results) · [Error Codes](/reference/errors)
