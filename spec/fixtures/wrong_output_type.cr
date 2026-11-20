require "../../src/request_validation"

class TypedContract < RequestValidation::Contract
  schema do
    required :name, String
  end
end

def consume(value : Int32)
end

consume(TypedContract.new.from_params({"name" => "Alice"}).value!.name)
