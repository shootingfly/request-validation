---
description: What request_validation does, why not just JSON::Serializable, what it leaves out, and whether it fits your project.
---

# Why request_validation?

It checks what comes into your program. You declare the fields in a **contract**, and get back typed values or a list of errors.

```crystal
class SignUpContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true
    optional :age, Int32, gteq: 18
  end
end

result = SignUpContract.new.from_json(%({"email": "ada@example.com"}))
result.value!.email   # String
result.value!.age     # Int32 | Nil
```

## Why not `JSON::Serializable`?

It's great for data you trust. For data from a client, four things get in the way:

- **It stops at the first problem** and raises an exception with a message for developers. A form needs all the problems at once, each tied to a field.
- **It knows types, not limits.** An empty title or an age of -5 is fine with it.
- **It can't tell "left out" from `null`** without extra code, and a `PATCH` request depends on that.
- **It only reads JSON.** Query strings and forms are text and need converting.

## How it works

<Flow>
<FlowStep title="Read" note="JSON, a query string or a form" />
<FlowStep title="Convert" note="Each field to its type, strictly" />
<FlowStep title="Check" note="Sizes, ranges, allowed values" />
<FlowStep title="Rules" note="What involves several fields" />
</Flow>

At the end there's either a value with no doubtful parts or a list of errors, never both. A field that failed one step skips the next, so you get one useful error for it, not five.

The contract is worked out while your program compiles. There's no reflection, and a declaration that makes no sense doesn't build.

## What it leaves out

- **Messages.** You get codes such as `min_size`. [Turning them into words](/guide/recipes#turn-codes-into-messages) in the user's language is up to you.
- **Formats.** There's no built-in check for emails or URLs. Write [a rule](/guide/rules).
- **Defaults.** A field that's left out is `nil`, and `||` does the rest.
- **The HTTP part.** It doesn't read the body, limit its size or send a response. [This page](/guide/http-server) shows how to do that well.

It fits JSON APIs, forms and any other place where strangers send you data. For your own configuration files, `YAML::Serializable` is simpler.

::: tip Using Runcobo?
It's already there. `validate(CreatePostContract)` reads the request, runs the contract and answers with the errors. See Runcobo's [guide to contracts](https://runcobo.github.io/runcobo/guide/contracts).
:::

## Start here

<div class="card-grid">
<a class="card link" href="./quick-start">

**Quick Start** →

A contract, step by step.

</a>
<a class="card link" href="./cheatsheet">

**Cheat Sheet** →

Everything on one page.

</a>
<a class="card link" href="./http-server">

**In an HTTP Server** →

A complete endpoint without a framework.

</a>
</div>
