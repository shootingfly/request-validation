---
description: Required and optional fields, null, and how to tell a field that was left out from one that was cleared.
---

# Fields

Each line of a `schema` is a field: whether it's required, its name and its type.

```crystal
class ProfileContract < RequestValidation::Contract
  schema do
    required :name, String
    optional :age, Int32
    optional :bio, String, nullable: true
  end
end
```

## Required, optional and `null`

These are two separate questions. Must the field be there? And may it be `null`?

| Declaration | Left out | `null` | You get |
| --- | --- | --- | --- |
| `required :age, Int32` | `missing` | `null_not_allowed` | `Int32` |
| `required :age, Int32, nullable: true` | `missing` | OK | `Int32?` |
| `optional :age, Int32` | OK | `null_not_allowed` | `Int32?` |
| `optional :age, Int32, nullable: true` | OK | OK | `Int32?` |

Write `nullable: true`, not `Int32?`. A nilable type in a schema doesn't compile.

`required` only asks that the field is there. `""`, `0`, `false` and `[]` all count. To refuse an empty string, add [`filled: true`](/guide/constraints#strings-and-arrays).

## Left out or cleared? {#left-out-or-cleared}

When someone edits a profile, leaving `bio` out means "don't touch it", and `null` means "clear it". Both give you `nil`, so every field also has a `_present?` method:

| The client sends | `bio_present?` | `bio` | Meaning |
| --- | --- | --- | --- |
| `{"name": "Ada"}` | `false` | `nil` | Leave it alone |
| `{"name": "Ada", "bio": null}` | `true` | `nil` | Clear it |
| `{"name": "Ada", "bio": "Hi"}` | `true` | `"Hi"` | Change it |

```crystal
profile = ProfileContract.new.from_json(%({"name": "Ada", "bio": null})).value!

if profile.bio_present?
  puts "Set bio to #{profile.bio.inspect}"
end
```

## Defaults

There are none, on purpose: what you get is what was sent. Fill the gap where you use the value:

```crystal
profile = ProfileContract.new.from_json(%({"name": "Ada"})).value!
age = profile.age || 18
```

## Names

Lower case, digits and underscores, starting with a letter or an underscore: `:postal_code`. The name in the contract is the name in the input, so a client that sends `postalCode` needs a client-side change or a step that renames keys first.

Two fields can't share a name, and `bio` rules out another field called `bio_present`.
