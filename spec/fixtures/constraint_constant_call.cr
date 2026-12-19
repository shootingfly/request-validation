require "../../src/request_validation"

module Kinds
  ALL = %w[a b] + %w[c]
end

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :kind, String, allowed_values: Kinds::ALL
  end
end
