require "./spec_helper"

describe "source-specific conversions" do
  it "converts all supported scalar parameter types" do
    output = ScalarContract.new.from_params(scalar_params).value!
    output.count.should eq(2)
    output.total.should eq(Int64::MAX)
    output.ratio.should eq(1.25)
    output.active.should be_false
  end

  it "accepts native body types and already parsed bodies" do
    contract = ScalarContract.new
    contract.from_json(scalar_body).success?.should be_true
    contract.from_json(JSON.parse(scalar_body)).value!.total.should eq(Int64::MAX)
  end

  it "does not coerce body strings or fractional numbers into integers" do
    result = ScalarContract.new.from_json(scalar_params.to_json)
    result.errors.map(&.path.first).should eq(["count", "total", "ratio", "active"])
    result = OptionalContract.new.from_json(%({"name":"Alice","age":20.0}))
    result.errors.first.code.should eq(:invalid_type)
  end

  it "checks integer boundaries without raising overflow errors" do
    contract = OptionalContract.new
    [Int32::MIN.to_s, Int32::MAX.to_s, "+20", "0020", "-0"].each do |age|
      contract.from_params({"name" => "Alice", "age" => age}).success?.should be_true
    end
    ["2147483648", "-2147483649", "9223372036854775808", "-9223372036854775809"].each do |age|
      contract.from_params({"name" => "Alice", "age" => age}).errors.first.code.should eq(:invalid_type)
      contract.from_json(%({"name":"Alice","age":#{age}})).failure?.should be_true
    end
    ["-9223372036854775808", "9223372036854775807"].each do |total|
      ScalarContract.new.from_params(scalar_params.merge({"total" => total})).success?.should be_true
    end
    ["-9223372036854775809", "9223372036854775808"].each do |total|
      ScalarContract.new.from_params(scalar_params.merge({"total" => total})).failure?.should be_true
    end
  end

  it "requires the complete string to be a decimal integer" do
    ["20abc", "20.0", "1e2", "1_000", " 20", "20 ", "+", "--2", "0x10", ""].each do |age|
      result = OptionalContract.new.from_params({"name" => "Alice", "age" => age})
      result.errors.first.code.should eq(:invalid_type)
    end
  end

  it "only recognizes explicit lowercase boolean strings" do
    ["true", "false"].each do |active|
      output = ScalarContract.new.from_params(scalar_params.merge({"active" => active})).value!
      output.active.should eq(active == "true")
    end
    ["TRUE", "1", "0", "yes", "", " false"].each do |active|
      result = ScalarContract.new.from_params(scalar_params.merge({"active" => active}))
      error_pairs(result).should eq([{["active"], :invalid_type}])
    end
  end

  it "accepts decimal and exponent floats, and rejects non-finite values" do
    {"-1.25" => -1.25, "1e2" => 100.0, ".5" => 0.5, "2" => 2.0}.each do |text, expected|
      output = ScalarContract.new.from_params(scalar_params.merge({"ratio" => text})).value!
      output.ratio.should eq(expected)
    end
    ["NaN", "Infinity", "1e999", "1.2x", " 1.2", ""].each do |text|
      ScalarContract.new.from_params(scalar_params.merge({"ratio" => text})).failure?.should be_true
    end
    [Float64::INFINITY, Float64::NAN].each do |number|
      input = JSON.parse(scalar_body)
      input.as_h["ratio"] = JSON::Any.new(number)
      error_pairs(ScalarContract.new.from_json(input)).should eq([{["ratio"], :invalid_type}])
    end
  end

  it "reports invalid native types instead of raising type casts" do
    result = ScalarContract.new.from_json(%({"name":1,"count":true,"total":{},"ratio":[],"active":0}))
    result.errors.map(&.code).should eq([:invalid_type] * 5)
  end
end
