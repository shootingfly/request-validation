require "../../src/request_validation"

class ParentContract < RequestValidation::Contract
  schema do
    required :name, String
  end
end

class ChildContract < ParentContract
end
