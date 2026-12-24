---
description: Put contracts inside contracts, check lists of objects, and read errors that point to the exact element.
---

# Objects & Arrays

Use a contract as the type of a field:

```crystal
class AddressContract < RequestValidation::Contract
  schema do
    required :city, String, filled: true
    optional :zip, String
  end
end

class LineContract < RequestValidation::Contract
  schema do
    required :sku, String
    required :quantity, Int32, gt: 0
  end
end

class OrderContract < RequestValidation::Contract
  schema do
    required :shipping, AddressContract
    required :lines, Array(LineContract), min_size: 1, max_size: 50
    optional :notes, Array(String)
  end
end
```

The output has the same shape, typed all the way down:

```crystal
order = OrderContract.new.from_json(%({
  "shipping": {"city": "London"},
  "lines": [{"sku": "tea", "quantity": 2}]
})).value!

order.shipping.city          # String
order.lines.first.quantity   # Int32
order.lines.sum(&.quantity)  # => 2
```

The type of `order.shipping` is `AddressContract::Output`. Use that name for methods that take one.

## Errors

The path leads to the exact spot, with a number for each element of an array:

```json
[
  {"path": ["shipping", "city"], "code": "missing", "params": {}},
  {"path": ["lines", 1, "quantity"], "code": "gt", "params": {"num": 0}}
]
```

## In what order

The inside is checked first, with its own constraints and [rules](/guide/rules). Then come the limits of the array, such as `max_size:`, and last the rules of the outer contract. An outer rule that depends on `lines` runs only if every line is valid.

## Unknown fields

An object inside another always refuses fields it doesn't know, even if the outer contract was made with [`unknown_keys: :strip`](/guide/input#unknown-fields).

## What it can't do

- Arrays of arrays.
- A contract with [arguments](/guide/rules#rules-that-need-data) inside another. The library creates inner contracts itself, with `.new`.
- One contract inheriting from another. Each inherits directly from `RequestValidation::Contract`.
- Objects from a query or a form. Those are flat, so objects come from JSON.

For data in any other shape, take [`JSON::Any`](/guide/types#free-form-data) and check it in a rule.
