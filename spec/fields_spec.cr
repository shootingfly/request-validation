require "./spec_helper"

describe "field presence and nullability" do
  it "reports every missing required field" do
    result = ScalarContract.new.from_params({} of String => String)
    result.failure?.should be_true
    result.errors.map(&.code).should eq([:missing] * 5)
    result.errors.map(&.path.first).should eq(["name", "count", "total", "ratio", "active"])
  end

  it "accepts missing optional fields and preserves their presence" do
    output = OptionalContract.new.from_params({"name" => "Alice"}).value!
    output.name.should eq("Alice")
    output.name_present?.should be_true
    output.age.should be_nil
    output.age_present?.should be_false
    output.nickname.should be_nil
    output.nickname_present?.should be_false
  end

  it "rejects explicit null for non-nullable required and optional fields" do
    result = OptionalContract.new.from_json(%({"name":null,"age":null}))
    error_pairs(result).should eq([
      {["name"], :null_not_allowed},
      {["age"], :null_not_allowed},
    ])
  end

  it "distinguishes omitted and explicitly null optional fields" do
    output = OptionalContract.new.from_json(%({"name":"Alice","nickname":null})).value!
    output.nickname.should be_nil
    output.nickname_present?.should be_true
  end

  it "requires nullable required fields to exist" do
    result = NullableContract.new.from_json("{}")
    error_pairs(result).should eq([{["name"], :missing}])
    output = NullableContract.new.from_json(%({"name":null,"active":null})).value!
    output.name.should be_nil
    output.name_present?.should be_true
    output.active.should be_nil
    output.active_present?.should be_true
  end

  it "accepts false, zero and empty strings without treating them as missing" do
    output = ScalarContract.new.from_json(%({"name":"","count":0,"total":0,"ratio":0,"active":false})).value!
    output.name.should eq("")
    output.count.should eq(0)
    output.ratio.should eq(0.0)
    output.active.should be_false
  end

  it "does not turn empty or whitespace strings into null" do
    output = OptionalContract.new.from_params({"name" => " Alice ", "nickname" => ""}).value!
    output.name.should eq(" Alice ")
    output.nickname.should eq("")
    output.nickname_present?.should be_true
    result = OptionalContract.new.from_params({"name" => "Alice", "age" => ""})
    result.errors.first.code.should eq(:invalid_type)
  end

  it "returns exact static types for required and optional fields" do
    output = ScalarContract.new.from_json(scalar_body).value!
    typeof(output).should eq(ScalarContract::Output)
    typeof(output.name).should eq(String)
    typeof(output.count).should eq(Int32)
    typeof(output.total).should eq(Int64)
    typeof(output.ratio).should eq(Float64)
    typeof(output.active).should eq(Bool)

    optional = OptionalContract.new.from_json(%({"name":"Alice","age":20})).value!
    typeof(optional.age).should eq(Int32 | Nil)
    nullable = NullableContract.new.from_json(%({"name":"Alice"})).value!
    typeof(nullable.name).should eq(String | Nil)
  end
end
