---
description: Limit the size of text and arrays, the range of numbers, and the values a string can have.
---

# Constraints

A constraint limits a field, and is written after its type:

```crystal
class ProductContract < RequestValidation::Contract
  schema do
    required :name, String, filled: true, strip: true, max_size: 80
    required :price, Int64, gteq: 0, lt: 1_000_000
    optional :rating, Float64, gteq: 0.0, lteq: 5.0
    optional :status, String, allowed_values: ["draft", "published"]
    optional :tags, Array(String), max_size: 5, items: {filled: true, max_size: 30}
  end
end
```

They run after the type is right, and skip `nil`. One field can collect several errors.

## Strings and arrays {#strings-and-arrays}

| Option | Passes when | Error |
| --- | --- | --- |
| `filled: true` | It isn't empty | `filled` |
| `min_size: 3` | It has at least 3 | `min_size`, `{"num": 3}` |
| `max_size: 80` | It has at most 80 | `max_size`, `{"num": 80}` |
| `size: 6` | It has exactly 6 | `size`, `{"num": 6}` |

Strings are counted in characters, not bytes, so `é` and `中` are one each.

### Spaces

`"   "` is filled, unless you add `strip: true`. Then the spaces around a string are ignored while checking. The value itself isn't changed, so strip it again before you save it:

```crystal
product = ProductContract.new.from_json(%({"name": "  Tea ", "price": 300})).value!
product.name         # => "  Tea "
product.name.strip   # => "Tea"
```

### Empty is fine

An optional form field often arrives as `""`. `allow_blank: true` lets it through and skips the other checks:

```crystal
optional :coupon, String, size: 8, allow_blank: true
```

It can't be combined with `filled: true`.

## Numbers

| Option | Passes when | Error |
| --- | --- | --- |
| `gt: 0` | Greater than 0 | `gt`, `{"num": 0}` |
| `gteq: 1` | 1 or greater | `gteq`, `{"num": 1}` |
| `lt: 100` | Less than 100 | `lt`, `{"num": 100}` |
| `lteq: 5` | 5 or less | `lteq`, `{"num": 5}` |

## A list of values

`allowed_values:` works on strings. The error is `enum`, and lists them: `{"list": "draft, published"}`.

## Items of an array

`items:` holds constraints for each element. They're checked once the array itself passes, and the error says which one:

```json
{"path": ["tags", 2], "code": "filled", "params": {}}
```

All the options above work, depending on the element's type. For arrays of objects, put the constraints in [their contract](/guide/nested).

## Constants

Sizes, bounds and lists can come from a constant, to share them with the rest of your app:

```crystal
module Posts
  STATUSES  = %w[draft published]
  MAX_TITLE = 80
end

class PostContract < RequestValidation::Contract
  schema do
    required :title, String, max_size: Posts::MAX_TITLE
    required :status, String, allowed_values: Posts::STATUSES
  end
end
```

The constant must hold a plain value, because it's read by the compiler. `80` and `["a", "b"]` work, and `40 * 2` or `A + B` don't.

## Mistakes don't compile

A misspelled option, `gt:` on a string, a negative size or a `min_size:` above the `max_size:` all stop the build with a message that says why.
