require "../../src/request_validation"

class OptionalOutput < RequestValidation::Contract
  schema do
    optional :age, Int32
  end
end

def consume(value : Int32)
end

consume(OptionalOutput.new.from_json("{}").value!.age)
