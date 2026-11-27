require "./spec_helper"

private class BoundaryConstraintsContract < RequestValidation::Contract
  schema do
    required :low, Int64, gt: -9223372036854775808_i64
    required :high, Int64, lt: 9223372036854775807_u64
    required :small, Float64, gt: -1.7976931348623157e308
    required :large, Float64, lt: 1.7976931348623157e308
  end
end

private class LargeInputContract < RequestValidation::Contract
  schema do
    required :values, Array(Int32), max_size: 10
  end
end

describe "untrusted input boundaries" do
  it "serializes errors at both integer and finite float constraint boundaries" do
    result = BoundaryConstraintsContract.new.from_json(%({"low":-9223372036854775808,"high":9223372036854775807,"small":-1.7976931348623157e308,"large":1.7976931348623157e308}))
    result.errors.map(&.code).should eq([:gt, :lt, :gt, :lt])
    result.errors[0].params["num"].should eq(Int64::MIN)
    result.errors[1].params["num"].should eq(Int64::MAX)
    JSON.parse(result.errors.to_json).as_a.size.should eq(4)
  end

  it "rejects malformed, too deeply nested and incorrectly encoded bodies without exposing input" do
    invalid_utf8 = String.new(Bytes[123, 34, 110, 97, 109, 101, 34, 58, 34, 255, 34, 125])
    corpus = ["", "{", "{\"name\":}", "{} trailing", "{\"name\":NaN}",
              "{\"name\":1e999}", "{\"name\":\"\\uD800\"}",
              "[" * 513 + "0" + "]" * 513, invalid_utf8]
    corpus.each do |body|
      result = OptionalContract.new.from_json(body)
      error_pairs(result).should eq([{[] of RequestValidation::PathSegment, :invalid_json}])
      result.errors.first.params.should be_empty
    end
  end

  it "collects large error sets and recovers on the next call" do
    contract = LargeInputContract.new
    result = contract.from_json({"values" => Array.new(10_000, "private-value")}.to_json)
    result.errors.size.should eq(10_000)
    result.errors.first.path.should eq(["values", 0])
    result.errors.last.path.should eq(["values", 9_999])
    result.errors.to_json.should_not contain("private-value")
    contract.from_json({"values" => Array.new(10_000, 1)}.to_json).errors.map(&.code).should eq([:max_size])
    unknown = (0...5_000).to_h { |i| {"key_#{i}", JSON::Any.new(true)} }
    contract.from_json(JSON::Any.new(unknown)).errors.size.should eq(5_001)
    contract.from_json(%({"values":[1,2]})).value!.values.should eq([1, 2])
  end

  it "returns type errors for incorrectly encoded scalar parameters and parsed strings" do
    invalid_text = String.new(Bytes[255])
    params = {"name" => invalid_text, "count" => invalid_text, "total" => invalid_text, "ratio" => invalid_text, "active" => invalid_text}
    result = ScalarContract.new.from_params(params)
    result.errors.map(&.code).should eq([:invalid_type] * 5)
    result.errors.map(&.path.first).should eq(["name", "count", "total", "ratio", "active"])
    JSON.parse(result.errors.to_json).as_a.size.should eq(5)

    parsed = JSON::Any.new({"name" => JSON::Any.new(invalid_text)})
    OptionalContract.new.from_json(parsed).errors.first.code.should eq(:invalid_type)
  end

  it "round trips a deterministic corpus of parameter integers and rejects suffixes" do
    random = Random.new(20261127_u64)
    contract = OptionalContract.new
    1_000.times do
      number = random.rand(Int32::MIN..Int32::MAX)
      output = contract.from_params({"name" => "Alice", "age" => number.to_s}).value!
      output.age.should eq(number)
      contract.from_json(JSON::Any.new(output.to_input)).value!.age.should eq(number)
      contract.from_params({"name" => "Alice", "age" => "#{number}x"}).errors.first.code.should eq(:invalid_type)
    end
  end

  it "never copies incorrectly encoded field names into error paths" do
    invalid_key = String.new(Bytes[255])
    [RequestValidation::UnknownKeys::Reject, RequestValidation::UnknownKeys::Strip].each do |policy|
      contract = OptionalContract.new(unknown_keys: policy)
      result = contract.from_params({"name" => "Alice", invalid_key => "private-value"})
      error_pairs(result).should eq([{[] of RequestValidation::PathSegment, :invalid_key}])
      JSON.parse(result.errors.to_json).as_a.size.should eq(1)
      result.errors.to_json.valid_encoding?.should be_true
      contract.from_json(JSON::Any.new({"name" => JSON::Any.new("Alice"), invalid_key => JSON::Any.new(true)})).errors.first.code.should eq(:invalid_key)
    end
  end
end
