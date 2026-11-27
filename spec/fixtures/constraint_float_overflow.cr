require "../../src/request_validation"

class InvalidBoundContract < RequestValidation::Contract
  schema do
    required :value, Int64, gt: 1e999
  end
end

InvalidBoundContract.new.from_json(%({"value":0}))
