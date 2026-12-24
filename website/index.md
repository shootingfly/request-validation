---
layout: home
title: request_validation — Typed requests for Crystal
titleTemplate: false

hero:
  name: request_validation
  text: Typed requests for Crystal
  tagline: Say which fields you accept. Get values with real types, or a list of everything that's wrong. Works with any framework, and needs nothing but the standard library.
  image:
    src: /logo.svg
    alt: request_validation
  actions:
    - theme: brand
      text: Get Started
      link: /guide/quick-start
    - theme: alt
      text: Why request_validation?
      link: /guide/introduction
    - theme: alt
      text: GitHub
      link: https://github.com/shootingfly/request-validation
---

<div class="home-section home-first">

## Declare it, then use it

<p class="home-lead">A contract lists the fields and their limits. After the check, each value has the type you declared.</p>

::: code-group

```crystal [Contract]
class CreatePostContract < RequestValidation::Contract
  schema do
    required :title, String, filled: true, max_size: 80
    required :views, Int32, gteq: 0
    optional :tags, Array(String), max_size: 3
  end
end
```

```crystal [Use it]
result = CreatePostContract.new.from_json(%({"title": "Hello", "views": 3}))

if result.success?
  post = result.value!
  post.title   # String
  post.views   # Int32
  post.tags    # Array(String) | Nil
else
  puts result.errors.to_json
end
```

:::

</div>

<div class="home-section">

## Every problem, in one answer

<p class="home-lead">Each error says where it is and what it is, in codes a program can read. It never repeats what the client sent.</p>

```json [{"title": "", "views": "3", "tags": ["a", 2]}]
[
  {"path": ["views"], "code": "invalid_type", "params": {"expected": "Int32"}},
  {"path": ["tags", 1], "code": "invalid_type", "params": {"expected": "String"}},
  {"path": ["title"], "code": "filled", "params": {}}
]
```

</div>

<div class="home-section">

## Your mistakes stop the build

<p class="home-lead">Contracts are read by the compiler, so a slip in one never reaches a user.</p>

::: code-group

```text [A value that may be missing]
 8 | puts post.title.upcase
                     ^-----
Error: undefined method 'upcase' for Nil (compile-time type is (String | Nil))
```

```text [A limit that makes no sense]
required :views, Int32, filled: true

Error: filled is only supported for strings and arrays
```

```text [A misspelled option]
required :title, String, max: 3

Error: Unknown schema option: max
```

```text [A rule for no field]
rule :titel do |title, errors|

Error: Unknown rule dependency: titel
```

:::

</div>

<div class="home-section">

## What's in the box

<div class="card-grid home-features">
<a class="card" href="./guide/fields">
<img src="/icons/shield.svg" alt="" width="24" height="24">

**Missing or null**

Tell a field that was left out from one that was set to null.

</a>
<a class="card" href="./guide/types">
<img src="/icons/route.svg" alt="" width="24" height="24">

**Strict conversion**

Text from a URL becomes a number. A string in JSON doesn't.

</a>
<a class="card" href="./guide/constraints">
<img src="/icons/layers.svg" alt="" width="24" height="24">

**Constraints**

Sizes, ranges and lists of allowed values, beside the field.

</a>
<a class="card" href="./guide/nested">
<img src="/icons/database.svg" alt="" width="24" height="24">

**Nested objects**

Use a contract as a type. Errors point to the exact element.

</a>
<a class="card" href="./guide/rules">
<img src="/icons/queue.svg" alt="" width="24" height="24">

**Rules**

Compare fields with ordinary Crystal, once they're valid.

</a>
<a class="card" href="./guide/results">
<img src="/icons/terminal.svg" alt="" width="24" height="24">

**Errors as data**

A path, a code and details. The wording is up to you.

</a>
<a class="card" href="./guide/http-server">
<img src="/icons/server.svg" alt="" width="24" height="24">

**Any server**

A JSON string, a query or a form. No framework required.

</a>
<a class="card" href="./reference/metadata">
<img src="/icons/book.svg" alt="" width="24" height="24">

**Readable by tools**

List a contract's fields and limits to generate documents.

</a>
</div>

</div>

<div class="home-section home-start">

## Try it now

It's one shard with no dependencies of its own.

[Write your first contract →](/guide/quick-start){.home-cta}

</div>
