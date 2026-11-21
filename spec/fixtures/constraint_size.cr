require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :name, String, min_size: -1
  end
end
