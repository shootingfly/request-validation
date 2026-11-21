require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :name, String, gteq: 2
  end
end
