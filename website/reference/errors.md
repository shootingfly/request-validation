---
description: Every built-in error code, when it appears and which details come with it.
---

# Error Codes

Codes are part of the public interface and don't change within a major version. In Crystal they're symbols, such as `:missing`, and in JSON strings.

## Reading the input

| Code | When | `params` |
| --- | --- | --- |
| `invalid_json` | The text isn't JSON, or not valid UTF-8 | |
| `expected_object` | It's JSON, but not an object where one belongs | |
| `invalid_key` | A field name isn't valid UTF-8 | |
| `unexpected_key` | A field isn't in the contract | |

`invalid_json` stands alone, with the path `[]`. So does `expected_object`, unless it's about an object inside another.

## Reading a field

| Code | When | `params` |
| --- | --- | --- |
| `missing` | A required field was left out | |
| `null_not_allowed` | It's `null`, without `nullable: true` | |
| `invalid_type` | It has the wrong type, can't be converted or is out of range | `expected`: `"Int32"` |
| `multiple_values` | A single value was sent several times, or an empty list of them | |

## Constraints

| Code | From | `params` |
| --- | --- | --- |
| `filled` | `filled: true` | |
| `min_size`, `max_size`, `size` | The option of the same name | `num`: `80` |
| `gt`, `gteq`, `lt`, `lteq` | The option of the same name | `num`: `0` |
| `enum` | `allowed_values:` | `list`: `"draft, published"` |

## In what order

Unknown fields come first, then problems reading the fields, then constraints, and rules last. Within each group, errors follow the order of your schema.

A field that couldn't be read skips its constraints. A rule skips if one of its fields has an error.

## Your own

[Rules](/guide/rules#report-an-error) add whatever codes you like. If one of these fits, use it, and clients can handle it the same way.
