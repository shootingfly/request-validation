require "../../src/request_validation"

class WrongRuleArity < RequestValidation::Contract
  schema do
    required :name, String
  end

  rule :name do |value|
  end
end
