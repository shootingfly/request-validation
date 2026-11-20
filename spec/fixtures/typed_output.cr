require "../../src/request_validation"

module Application
  alias Age = Int32

  class Registration < RequestValidation::Contract
    schema do
      required :name, String
      required :age, Age, nullable: false
      optional :active, Bool
      required :nickname, String, nullable: true
    end

    rule :age do |age, errors|
      only_integer(age)
    end

    private def only_integer(value : Int32) : Nil
    end
  end
end

def consume(name : String, age : Int32, active : Bool?, nickname : String?) : Nil
end

output = Application::Registration.new.from_json(%({"name":"Alice","age":20,"nickname":null})).value!
consume(output.name, output.age, output.active, output.nickname)
