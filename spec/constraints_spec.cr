require "./spec_helper"

class ConstrainedContract < RequestValidation::Contract
  getter calls = 0

  schema do
    required :name, String, filled: true, strip: true, min_size: 2, max_size: 8
    required :count, Int64, gteq: 2, lteq: 100
    optional :ratio, Float64, gt: 0.5, lt: 2.5
    optional :tags, Array(String), min_size: 1, max_size: 3
    optional :kind, String, nullable: true, strip: true, allow_blank: true, allowed_values: ["one", "two"]
    optional :code, String, size: 3
  end

  rule :count do |count, errors|
    @calls += 1
    errors.add(:count, :custom) if count == 3
  end
end

class NestedConstrainedContract < RequestValidation::Contract
  schema do
    required :child, ConstrainedContract
  end
end

describe "declarative schema constraints" do
  it "checks boundaries and retains the original output, presence and nullability" do
    output = ConstrainedContract.new.from_json(%({"name":"  Alice  ","count":2,"kind":null})).value!
    output.name.should eq("  Alice  ")
    output.count.should eq(2)
    output.kind.should be_nil
    output.kind_present?.should be_true
    output.ratio_present?.should be_false
    ConstrainedContract.new.from_params({"name" => "Bob", "count" => "100", "ratio" => "1.25", "kind" => " two "}).success?.should be_true
  end

  it "collects field errors with stable numeric parameters and paths" do
    contract = ConstrainedContract.new
    result = contract.from_json(%({"name":" ","count":1,"ratio":2.5,"tags":[],"kind":"bad","code":"xy"}))
    result.errors.map(&.code).should eq([:filled, :min_size, :gteq, :lt, :min_size, :enum, :size])
    result.errors.find { |error| error.code == :gteq }.not_nil!.params["num"].should eq(2_i64)
    result.errors.find { |error| error.code == :lt }.not_nil!.params["num"].should eq(2.5)
    contract.calls.should eq(0)
    NestedConstrainedContract.new.from_json(%({"child":{"name":"ok","count":101}})).errors.first.path.should eq(["child", "count"])
  end

  it "accepts declared blank enum values without modifying them" do
    output = ConstrainedContract.new.from_json(%({"name":"ok","count":2,"kind":" "})).value!
    output.kind.should eq(" ")
    ConstrainedContract.new.from_json(%({"name":"ok","count":2,"tags":["a","b","c"]})).success?.should be_true
  end

  it "does not run constraints or custom field rules on missing or incorrectly typed input" do
    contract = ConstrainedContract.new
    result = contract.from_json(%({"name":null,"count":"2","tags":false}))
    result.errors.map(&.code).should eq([:null_not_allowed, :invalid_type, :invalid_type])
    contract.calls.should eq(0)
    result = contract.from_json("{}")
    result.errors.map(&.code).should eq([:missing, :missing])
    result = contract.from_json(%({"name":"ok","count":3}))
    result.errors.map(&.code).should eq([:custom])
    contract.calls.should eq(1)
  end
end
