require "../../src/request_validation"

class InvalidItems < RequestValidation::Contract
  schema do
    required :name, String, items: {filled: true}
  end
end
