require "../../src/request_validation"

class PresenceCollision < RequestValidation::Contract
  schema do
    required :name, String
    required :name_present, String
  end
end
