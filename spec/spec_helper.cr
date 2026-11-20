require "spec"
require "../src/request_validation"

class ScalarContract < RequestValidation::Contract
  schema do
    required :name, String
    required :count, Int32
    required :total, Int64
    required :ratio, Float64
    required :active, Bool
  end
end

class OptionalContract < RequestValidation::Contract
  schema do
    required :name, String
    optional :age, Int32
    optional :nickname, String, nullable: true
  end
end

class NullableContract < RequestValidation::Contract
  schema do
    required :name, String, nullable: true
    optional :active, Bool, nullable: true
  end
end

class RangeContract < RequestValidation::Contract
  getter calls = [] of Symbol

  schema do
    required :minimum, Int32
    required :maximum, Int32
    optional :reason, String, nullable: true
  end

  rule :minimum, :maximum do |minimum, maximum, errors|
    @calls << :range
    errors.add(:maximum, :less_than_minimum) if maximum < minimum
  end

  rule :minimum do |minimum, errors|
    @calls << :positive
    errors.add(:minimum, :must_be_positive) if minimum <= 0
  end

  rule :reason do |reason, errors|
    @calls << :reason
    if errors.present?(:reason) && reason.nil?
      errors.add(:reason, :cannot_clear)
    end
  end
end

class ConditionalContract < RequestValidation::Contract
  schema do
    optional :login, String
    optional :password, String
  end

  rule :login, :password do |login, password, errors|
    if errors.present?(:login) && !errors.present?(:password)
      errors.add(:password, :required_with_login)
    end
  end
end

class RaisingContract < RequestValidation::Contract
  schema do
    required :name, String
  end

  rule :name do |name, errors|
    raise ArgumentError.new("rule bug")
  end
end

class RootRuleContract < RequestValidation::Contract
  schema do
  end

  rule do |errors|
    errors.base(:unavailable)
  end
end

class DependencyContract < RequestValidation::Contract
  def initialize(@minimum_age : Int32, unknown_keys : RequestValidation::UnknownKeys = :reject)
    super(unknown_keys: unknown_keys)
  end

  schema do
    required :age, Int32
    required :active, Bool
    required :nickname, String, nullable: true
  end

  rule :age, :active, :nickname do |age, active, nickname, errors|
    errors.add(:age, :too_young) if active && age < @minimum_age
    errors.add(:nickname, :missing_name) if active && nickname.nil?
  end
end

def scalar_params
  {"name" => "Alice", "count" => "2", "total" => "9223372036854775807", "ratio" => "1.25", "active" => "false"}
end

def scalar_body
  %({"name":"Alice","count":2,"total":9223372036854775807,"ratio":1.25,"active":false})
end

def error_pairs(result)
  result.errors.map { |error| {error.path, error.code} }
end
