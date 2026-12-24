---
description: Short answers about request_validation — frameworks, JSON::Serializable, performance, strictness and design.
---

# FAQ

### Do I need Runcobo?

No. The library knows nothing about frameworks. [Runcobo](https://runcobo.github.io/runcobo/) uses it and saves you the [part around it](/guide/http-server).

### Why does a number in quotes fail in JSON?

Because JSON has numbers, and `"42"` isn't one. In a query or a form, where everything is text, it's converted. [More about this](/guide/types#two-sets-of-rules).

### Why is an empty string accepted as `required`?

`required` asks whether the field is there. `filled: true` asks whether there's something in it.

### Why was my field refused with `unexpected_key`?

It isn't in the contract, or it's misspelled. To ignore such fields, use [`unknown_keys: :strip`](/guide/input#unknown-fields).

### Can I use camelCase names?

No, fields are Crystal methods and need lower case. Rename the keys before the check if a client insists.

### Can a rule query the database?

It can: [pass what it needs](/guide/rules#rules-that-need-data) to the contract. But for "is this name taken?", rely on a unique index. Another request can get in between the check and the insert.

### Can I check something other than requests?

Yes, anything that's JSON or text by name: messages from a queue, webhooks, rows of a CSV file.

### Is it fast?

The contract turns into ordinary code while compiling, with no reflection. [Limits](/reference/limits#tested-with) has a measurement. In most apps, parsing the JSON and asking the database take far longer.

### Is it like dry-validation?

The names will feel familiar: contracts, a schema and rules that run only when their fields are valid. The difference is that the compiler reads the schema too, so the output has static types.
