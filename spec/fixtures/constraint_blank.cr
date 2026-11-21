require "../../src/request_validation"

class InvalidConstraints < RequestValidation::Contract
  schema do
    required :name, String, filled: true, allow_blank: true
  end
end
