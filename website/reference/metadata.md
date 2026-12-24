---
description: List a contract's fields, types and limits at runtime, for documentation generators and other tools.
---

# Field Metadata

A program can ask a contract what it accepts. That's for tools, such as one that writes API documents. Checking input doesn't use it, and if you never call it, it isn't compiled in.

```crystal
class PostContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, max_size: 80
    optional :tags, Array(String), max_size: 5, items: {max_size: 30}
  end
end

PostContract.fields.each do |field|
  puts "#{field.name}: #{field.type}#{"[]" if field.array?}#{" (required)" if field.required?}"
end
# title: String (required)
# tags: String[]
```

`fields` keeps the order of the schema.

## A field

| | |
| --- | --- |
| `name` | `"title"` |
| `type` | `"String"`. For an array, the type of its elements. For an object, the name of its contract |
| `array?`, `required?`, `nullable?` | How it was declared |
| `contract` | The contract of a nested object, or `nil`. Call `fields` on it to go deeper |
| `filled?`, `strip?`, `allow_blank?` | `true` or `false` |
| `min_size`, `max_size`, `size` | `Int32?` |
| `gt`, `gteq`, `lt`, `lteq` | `Int64 \| Float64 \| Nil` |
| `allowed_values` | `Array(String)?` |
| `items` | The constraints on each element, with the same names, or `nil` |

[Constants](/guide/constraints#constants) appear as their values.

## Every contract

```crystal
RequestValidation.contracts.each { |contract| puts contract }
```

It lists all contracts in the program, except those declared `private` in a file.

[Runcobo](https://runcobo.github.io/runcobo/guide/openapi) builds its OpenAPI documents this way.
