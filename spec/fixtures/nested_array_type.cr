require "../../src/request_validation"

class NestedArrayType < RequestValidation::Contract
  schema do
    required :matrix, Array(Array(String))
  end
end
