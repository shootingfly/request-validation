require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :name, String, min_size: 5, max_size: 2
  end
end
