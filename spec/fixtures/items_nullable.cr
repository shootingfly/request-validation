require "../../src/request_validation"

class InvalidItems < RequestValidation::Contract
  schema do
    required :tags, Array(String), items: {nullable: true}
  end
end
