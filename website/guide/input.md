---
description: Read JSON, query strings, forms and mixed sources, and decide what happens to fields you didn't declare.
---

# Reading Input

Every method returns a [result](/guide/results). None of them raises for bad input.

```crystal
class NoteContract < RequestValidation::Contract
  schema do
    required :title, String
    optional :page, Int32
  end
end

contract = NoteContract.new
```

## JSON

```crystal
contract.from_json(%({"title": "Tea"}))               # a string
contract.from_json(JSON.parse(%({"title": "Tea"})))   # or parsed already
```

Text that isn't JSON gives `invalid_json`, and JSON that isn't an object gives `expected_object`. Both have an empty path, since they concern the whole input.

If a key appears twice, the last one wins, as in Crystal's parser.

## Query strings and forms

```crystal
contract.from_params(HTTP::Params.parse("title=Tea&page=2"))
contract.from_params({"title" => "Tea", "page" => "2"})
contract.from_params({"title" => ["Tea"], "page" => ["2"]})
```

Text is [converted](/guide/types#two-sets-of-rules). If a single value is sent twice, as in `?page=1&page=2`, you get `multiple_values`: the library won't pick one for you. For an [`Array`](/guide/types) field, one value or several are both fine.

## Several sources at once {#several-sources}

A request can have an id in its path, options in its query and a JSON body. Merge them, and say which fields came as text:

```crystal
values = JSON.parse(%({"title": "Tea"})).as_h
values["page"] = JSON::Any.new("2")

input = RequestValidation::SourcedInput.new(values, {"page" => RequestValidation::Mode::Params})
contract.from_sources(input).value!.page   # => 2
```

Fields you don't list follow the rules for JSON. You decide which source wins when a name appears in two.

## Unknown fields

By default, a field that isn't in the contract is an error, `unexpected_key`. This catches typing mistakes, and a client that hopes to set `admin`. To ignore such fields:

```crystal
contract = NoteContract.new(unknown_keys: :strip)
contract.from_json(%({"title": "Tea", "admin": true})).success?   # => true
```

They don't appear in the output either way. Ignoring them is practical for a public API, where old servers meet new clients. It applies to the outer object only: [objects inside it](/guide/nested#unknown-fields) stay strict.

## Use one contract many times

A contract keeps nothing between calls, so one instance can serve all requests, also at the same time. Just don't change its variables from a [rule](/guide/rules).
