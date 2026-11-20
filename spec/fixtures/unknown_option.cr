require "../../src/request_validation"

class UnknownOption < RequestValidation::Contract
  schema do
    required :name, String, nullabble: true
  end
end
