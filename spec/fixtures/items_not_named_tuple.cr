require "../../src/request_validation"

class InvalidItems < RequestValidation::Contract
  schema do
    required :tags, Array(String), items: true
  end
end
