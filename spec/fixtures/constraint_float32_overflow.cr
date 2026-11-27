require "../../src/request_validation"

class InvalidBoundContract < RequestValidation::Contract
  schema do
    required :value, Int64, gt: 1e100_f32
  end
end

InvalidBoundContract.new.from_json(%({"value":0}))
