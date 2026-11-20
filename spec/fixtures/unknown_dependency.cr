require "../../src/request_validation"

class UnknownDependency < RequestValidation::Contract
  schema do
    required :name, String
  end

  rule :missing do |value, errors|
  end
end
