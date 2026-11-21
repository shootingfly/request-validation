require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :enabled, Bool, filled: true
  end
end
