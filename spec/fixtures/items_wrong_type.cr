require "../../src/request_validation"

class InvalidItems < RequestValidation::Contract
  schema do
    required :tags, Array(Int64), items: {max_size: 3}
  end
end
