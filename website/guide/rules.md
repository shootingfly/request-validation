---
description: Check what a single constraint can't — two fields together, a format, or something that depends on your data.
---

# Rules

A rule is for whatever a [constraint](/guide/constraints) can't express. Name the fields it needs. The block gets their values in the same order, and then `errors`:

```crystal
class BookingContract < RequestValidation::Contract
  schema do
    required :from, Int64
    required :to, Int64
    optional :email, String
    optional :phone, String
  end

  rule :from, :to do |from, to, errors|
    errors.add(:to, :before_start) if to < from
  end

  rule :email, :phone do |email, phone, errors|
    errors.base(:contact_required) unless email || phone
  end
end
```

## When a rule runs

Only if all of its fields are valid. So the first rule never sees a text or a missing value: `from` and `to` are `Int64`, not `Int64?`.

An optional field that was left out is valid, and the rule gets `nil`. That's why the second rule works.

Rules run in the order you wrote them. One that finds an error doesn't stop the next.

## Report an error

| | |
| --- | --- |
| `errors.add(:to, :before_start)` | A problem with one field |
| `errors.base(:contact_required)` | A problem with the whole input. Its path is `[]` |
| `errors.add(["lines", 2, "sku"] of RequestValidation::PathSegment, :sold_out)` | A problem deeper down |

You choose the code. It's part of your API, so keep it stable.

To pass details, add a hash. Its values can be strings, `Int64`, `Float64` or booleans:

```crystal
errors.add(:to, :too_long, {"days" => 30_i64} of String => RequestValidation::ErrorParam)
```

## Was it sent?

`errors.present?(:email)` is true if the client sent the field, even as `null`. Ask only about fields the rule names.

## Check a format

```crystal
class SignUpContract < RequestValidation::Contract
  EMAIL = /\A[^@\s]+@[^@\s]+\z/

  schema do
    required :email, String, max_size: 254
    optional :born_on, String
  end

  rule :email do |email, errors|
    errors.add(:email, :invalid_email) unless EMAIL.matches?(email)
  end

  rule :born_on do |born_on, errors|
    errors.add(:born_on, :invalid_date) if born_on && !date?(born_on)
  end

  private def date?(text)
    Time.parse_utc(text, "%F")
    true
  rescue Time::Format::Error
    false
  end
end
```

A rule can call methods of the contract, as the second one does.

## Rules that need data {#rules-that-need-data}

A contract is a class, so give it a constructor. Call `super`, or unknown fields won't be handled:

```crystal
class TransferContract < RequestValidation::Contract
  def initialize(@limit : Int64, unknown_keys : RequestValidation::UnknownKeys = :reject)
    super(unknown_keys: unknown_keys)
  end

  schema do
    required :amount, Int64, gt: 0
  end

  rule :amount do |amount, errors|
    errors.add(:amount, :over_limit) if amount > @limit
  end
end

TransferContract.new(500_i64).from_json(%({"amount": 900})).errors.first.code   # => :over_limit
```

## What doesn't belong here

Whether an email is already taken is best left to a unique index in the database: two requests can pass the check at the same moment.

An exception in a rule isn't turned into a validation error. It's a bug, and it's raised as one.

If you keep one contract for all requests, don't store anything in it from a rule. It's shared.
