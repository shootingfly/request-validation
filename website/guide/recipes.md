---
description: Partial updates, messages for people, another error format, conditional fields and shared contracts.
---

# Recipes

## Change only what was sent

For a `PATCH`, make every field optional and look at `_present?`:

```crystal
class UpdateProfileContract < RequestValidation::Contract
  schema do
    optional :name, String, filled: true
    optional :bio, String, nullable: true
  end

  rule :name, :bio do |name, bio, errors|
    errors.base(:nothing_to_change) unless errors.present?(:name) || errors.present?(:bio)
  end
end

change = UpdateProfileContract.new.from_json(%({"bio": null})).value!

if (name = change.name) && change.name_present?
  puts "name = #{name}"
end
if change.bio_present?
  puts "bio = #{change.bio.inspect}"   # nil clears it
end
```

`name` isn't nullable, so a client can change it but not remove it.

## Turn codes into messages

Keep the wording in one place, with a gap for the details:

```crystal
MESSAGES = {
  "missing"  => "is required",
  "filled"   => "can't be empty",
  "min_size" => "needs at least %{num} characters",
  "max_size" => "can have at most %{num} characters",
  "enum"     => "must be one of: %{list}",
}

def message(error : RequestValidation::Error) : String
  text = MESSAGES.fetch(error.code.to_s, "is invalid")
  error.params.each { |name, value| text = text.gsub("%{#{name}}", value.to_s) }
  text
end

error = RequestValidation::Error.new(["name"] of RequestValidation::PathSegment, :min_size,
  {"num" => 3_i64} of String => RequestValidation::ErrorParam)
message(error)   # => "needs at least 3 characters"
```

For several languages, use one table for each. Or send the codes and let the client choose the words.

## Group errors by field

Forms often want a list per field:

```crystal
class LoginContract < RequestValidation::Contract
  schema do
    required :email, String, filled: true
    required :password, String, min_size: 12
  end
end

errors = LoginContract.new.from_json(%({"email": "", "password": "x"})).errors
errors.group_by(&.path.join(".")).transform_values(&.map(&.code)).to_json
# => {"email":["filled"],"password":["min_size"]}
```

## A field that depends on another

```crystal
class DeliveryContract < RequestValidation::Contract
  schema do
    required :method, String, allowed_values: ["pickup", "courier"]
    optional :address, String, filled: true
  end

  rule :method, :address do |method, address, errors|
    errors.add(:address, :missing) if method == "courier" && address.nil?
  end
end
```

Reusing the built-in code `missing` means clients need nothing new to handle it.

## Pages of a list

```crystal
class ListContract < RequestValidation::Contract
  schema do
    optional :page, Int32, gteq: 1
    optional :per_page, Int32, gteq: 1, lteq: 100
    optional :sort, String, allowed_values: ["newest", "oldest"]
  end
end

list = ListContract.new(unknown_keys: :strip).from_params(HTTP::Params.parse("page=2&utm_source=mail")).value!
page = list.page || 1
per_page = list.per_page || 20
offset = (page - 1).to_i64 * per_page
```

Links pick up extra parameters such as `utm_source`, so ignoring unknown fields makes sense here.

## The same limits in two contracts

Contracts don't inherit from each other. Share the numbers through [constants](/guide/constraints#constants), and groups of fields through a [nested contract](/guide/nested).

## Stop at the first error

You always get them all. Show one if that's what you need:

```crystal
first = errors.first?
```
