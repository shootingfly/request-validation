require "./spec_helper"

describe "input adapters" do
  it "supports standard HTTP parameters" do
    params = HTTP::Params.parse("name=Alice&age=20")
    output = OptionalContract.new.from_params(params).value!
    output.age.should eq(20)
  end

  it "preserves repeated parameters and reports ambiguous scalar values" do
    params = HTTP::Params.parse("name=Alice&age=18&age=20")
    error_pairs(OptionalContract.new.from_params(params)).should eq([{["age"], :multiple_values}])
    params = {"name" => ["Alice"], "age" => ["18", "20"]}
    error_pairs(OptionalContract.new.from_params(params)).should eq([{["age"], :multiple_values}])
  end

  it "accepts one-element arrays from parameter multimap adapters" do
    result = OptionalContract.new.from_params({"name" => ["Alice"], "age" => ["20"]})
    result.value!.age.should eq(20)
    result = OptionalContract.new.from_params({"name" => ["Alice"], "age" => [] of String})
    error_pairs(result).should eq([{["age"], :multiple_values}])
  end

  it "rejects unknown fields by default and can explicitly strip them" do
    input = {"name" => "Alice", "agge" => "20"}
    result = OptionalContract.new.from_params(input)
    error_pairs(result).should eq([{["agge"], :unexpected_key}])
    contract = OptionalContract.new(unknown_keys: :strip)
    contract.from_params(input).value!.name.should eq("Alice")
    input.has_key?("agge").should be_true
    contract.from_json(%({"name":"Alice","extra":true})).success?.should be_true
  end

  it "returns a root error for malformed bodies" do
    ["{", "", %({"name":})].each do |body|
      result = OptionalContract.new.from_json(body)
      error_pairs(result).should eq([{[] of RequestValidation::PathSegment, :invalid_json}])
    end
  end

  it "requires an object at the body root" do
    ["null", "[]", "1", "true", %("Alice")].each do |body|
      result = OptionalContract.new.from_json(body)
      error_pairs(result).should eq([{[] of RequestValidation::PathSegment, :expected_object}])
    end
  end
end
