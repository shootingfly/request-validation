require "../../src/request_validation"

class UnsupportedType < RequestValidation::Contract
  schema do
    required :tags, Array(String)
  end
end
