require "../../src/request_validation"

class DuplicateField < RequestValidation::Contract
  schema do
    required :name, String
    optional :name, String
  end
end
