require "../../src/request_validation"

class InvalidBoundContract < RequestValidation::Contract
  schema do
    required :value, Int64, gt: -9223372036854775809_i128
  end
end

InvalidBoundContract.new.from_json(%({"value":0}))
