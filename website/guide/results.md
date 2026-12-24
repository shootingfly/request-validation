---
description: Read the typed output of a successful check, pass it on, and turn errors into a response.
---

# Results & Errors

A result is either a success with a value or a failure with errors.

```crystal
class NoteContract < RequestValidation::Contract
  schema do
    required :title, String, max_size: 80
    optional :body, String, nullable: true
  end
end

result = NoteContract.new.from_json(%({"title": "Tea", "body": null}))

if result.success?
  note = result.value!
  puts note.title
else
  puts result.errors.to_json
end
```

`value!` raises `RequestValidation::InvalidResultError` after a failure. There's no way to read half-checked data.

## The output

It's a struct with a getter for each field, and [`_present?`](/guide/fields#left-out-or-cleared) next to it. Its type is named after the contract, which is handy for method signatures:

```crystal
def save(note : NoteContract::Output)
  puts "Saving #{note.title}"
end
```

### As a hash

`to_input` returns only the fields that were sent, checked and converted:

```crystal
note = NoteContract.new.from_json(%({"title": "Tea", "body": null})).value!
note.to_input.to_json   # => {"title":"Tea","body":null}

note = NoteContract.new.from_json(%({"title": "Tea"})).value!
note.to_input.to_json   # => {"title":"Tea"}
```

Use it to forward a request to another service, or to save a list of changes.

## The errors

Each one has three parts, and turns into JSON by itself:

```json
{"path": ["lines", 0, "quantity"], "code": "gt", "params": {"num": 0}}
```

| | |
| --- | --- |
| `path` | Where: field names, and numbers for array elements. `[]` is the whole input |
| `code` | What, for a program. [All codes](/reference/errors) |
| `params` | Details, such as the limit |

The value that was sent isn't included, so passwords don't end up in responses or logs. The names of unknown fields are, in the path.

## In a response

`422` is the usual status, and `400` if the body couldn't be parsed at all:

```crystal
status = result.errors.any? { |error| error.code == :invalid_json } ? 400 : 422
body = {errors: result.errors}.to_json
```

[Recipes](/guide/recipes) has other shapes, and messages for people.

## In your tests

```crystal
it "needs a title" do
  result = NoteContract.new.from_json("{}")
  result.errors.map { |error| {error.path, error.code} }.should eq([{["title"], :missing}])
end
```

A contract needs no server and no database, so its tests are quick.
