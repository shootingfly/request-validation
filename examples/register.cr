require "../src/request_validation"

class RegisterContract < RequestValidation::Contract
  schema do
    required :email, String
    required :password, String
    required :password_confirmation, String
    optional :age, Int32
    optional :nickname, String, nullable: true
  end

  rule :password_confirmation, :password do |confirmation, password, errors|
    errors.add(:password_confirmation, :does_not_match) unless confirmation == password
  end

  rule :age do |age, errors|
    if age && age < 18
      errors.add(:age, :greater_than_or_equal, {"limit" => 18_i64} of String => RequestValidation::ErrorParam)
    end
  end
end

result = RegisterContract.new.from_params({
  "email"                 => "alice@example.com",
  "password"              => "a-long-password",
  "password_confirmation" => "a-long-password",
  "age"                   => "20",
})

if result.success?
  input = result.value!
  puts "#{input.email}: age=#{input.age}, nickname present=#{input.nickname_present?}"
else
  puts result.errors.to_json
end
