require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :name, String, allowed_values: [] of String
  end
end
