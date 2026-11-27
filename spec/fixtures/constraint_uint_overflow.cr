require "../../src/request_validation"

class InvalidBoundContract < RequestValidation::Contract
  schema do
    required :value, Int64, gt: 18446744073709551615_u64
  end
end

InvalidBoundContract.new.from_json(%({"value":0}))
