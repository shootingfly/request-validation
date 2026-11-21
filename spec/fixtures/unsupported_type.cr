require "../../src/request_validation"

class UnsupportedType < RequestValidation::Contract
  schema do
    required :tags, Time
  end
end
