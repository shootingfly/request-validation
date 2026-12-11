require "./spec_helper"

private class PermissionsContract < RequestValidation::Contract
  schema do
    optional :location, String
  end
  rule :location do |value, errors|
    errors.add(:location, :invalid_permission) if value && !%w(authorized denied).includes?(value)
  end
end

private class SnapshotContract < RequestValidation::Contract
  schema do
    required :total_bytes, Int64
    optional :permissions, PermissionsContract
  end
end

private class StructuredContract < RequestValidation::Contract
  schema do
    required :tags, Array(String)
    optional :ids, Array(Int64), nullable: true
    required :snapshot, SnapshotContract
    optional :raw, JSON::Any, nullable: true
  end
end

describe "structured contracts" do
  it "returns typed arrays and nested outputs without losing false or empty values" do
    output = StructuredContract.new.from_json(%({"tags":[],"ids":[1,9223372036854775807],"snapshot":{"total_bytes":0,"permissions":{"location":"denied"}},"raw":false})).value!
    typeof(output.tags).should eq(Array(String))
    typeof(output.snapshot).should eq(SnapshotContract::Output)
    output.tags.should be_empty
    output.ids.should eq([1_i64, Int64::MAX])
    output.snapshot.permissions.not_nil!.location.should eq("denied")
    output.raw.not_nil!.as_bool.should be_false
    output.to_input["snapshot"]["total_bytes"].as_i64.should eq(0)
    output.to_input.has_key?("ids").should be_true
  end

  it "reports all invalid elements and nested keys with exact paths" do
    result = StructuredContract.new.from_json(%({"tags":[1,false],"ids":["1"],"snapshot":{"total_bytes":"0","permissions":{"location":"bad","secret":"x"}}}))
    result.failure?.should be_true
    result.errors.map(&.path).should contain(["tags", 0])
    result.errors.map(&.path).should contain(["tags", 1])
    result.errors.map(&.path).should contain(["ids", 0])
    result.errors.map(&.path).should contain(["snapshot", "total_bytes"])
    result.errors.map(&.path).should contain(["snapshot", "permissions", "secret"])
    result.errors.map(&.path).should contain(["snapshot", "permissions", "location"])
  end

  it "distinguishes missing, null, empty and non-array objects" do
    base = JSON.parse(%({"tags":[],"snapshot":{"total_bytes":1}}))
    output = StructuredContract.new.from_json(base).value!
    output.ids_present?.should be_false
    base.as_h["ids"] = JSON::Any.new(nil)
    StructuredContract.new.from_json(base).value!.ids_present?.should be_true
    base.as_h["tags"] = JSON.parse("{}")
    StructuredContract.new.from_json(base).errors.first.code.should eq(:invalid_type)
    base.as_h["tags"] = JSON::Any.new(nil)
    StructuredContract.new.from_json(base).errors.first.code.should eq(:null_not_allowed)
  end

  it "accepts one or multiple parameter values for array fields" do
    class_contract = ArrayParametersContract.new
    class_contract.from_params({"tags" => ["one"], "ids" => ["1", "2"]}).value!.tags.should eq(["one"])
    class_contract.from_params({"tags" => [] of String, "ids" => ["1"]}).value!.tags.should be_empty
    class_contract.from_params(HTTP::Params.parse("tags=one&tags=two&ids=3")).value!.tags.should eq(["one", "two"])
  end

  it "rejects non-object nested input and does not execute parent rules on invalid children" do
    result = StructuredContract.new.from_json(%({"tags":[],"snapshot":[]}))
    result.errors.first.path.should eq(["snapshot"])
    result.errors.first.code.should eq(:expected_object)
  end

  it "serializes only present validated fields and strips unknown keys when requested" do
    output = ArrayParametersContract.new(unknown_keys: :strip).from_json(%({"tags":["x"],"secret":42})).value!
    output.to_input.keys.should eq(["tags"])
  end
end

private class LineContract < RequestValidation::Contract
  schema do
    required :sku, String, filled: true
    optional :quantity, Int32, gt: 0
  end

  rule :quantity do |quantity, errors|
    errors.add(:quantity, :too_many) if quantity && quantity > 9
  end
end

private class OrderContract < RequestValidation::Contract
  schema do
    required :lines, Array(LineContract), min_size: 1, max_size: 3
    optional :gifts, Array(LineContract), nullable: true
  end
end

describe "arrays of contracts" do
  it "returns typed nested outputs in order and exports them with to_input" do
    output = OrderContract.new.from_json(%({"lines":[{"sku":"a","quantity":2},{"sku":"b"}],"gifts":null})).value!
    typeof(output.lines).should eq(Array(LineContract::Output))
    output.lines.map(&.sku).should eq(["a", "b"])
    output.lines[1].quantity_present?.should be_false
    output.gifts.should be_nil
    output.gifts_present?.should be_true
    input = output.to_input
    input["lines"].as_a.map { |line| line.as_h.keys }.should eq([["sku", "quantity"], ["sku"]])
    input["gifts"].raw.should be_nil
  end

  it "reports element errors with index paths, including nested rules and unknown keys" do
    result = OrderContract.new.from_json(%({"lines":[{"sku":""},{"sku":"b","quantity":10},{"sku":"c","x":1},"d"]}))
    error_pairs(result).should eq([
      {["lines", 0, "sku"], :filled},
      {["lines", 1, "quantity"], :too_many},
      {["lines", 2, "x"], :unexpected_key},
      {["lines", 3], :expected_object},
    ])
  end

  it "applies array size constraints after every element is valid" do
    error_pairs(OrderContract.new.from_json(%({"lines":[]}))).should eq([{["lines"], :min_size}])
    error_pairs(OrderContract.new.from_json(%({"lines":{}}))).should eq([{["lines"], :invalid_type}])
  end

  it "does not decode objects from parameters" do
    error_pairs(OrderContract.new.from_params({"lines" => "a"})).should eq([{["lines", 0], :expected_object}])
  end
end

private class ArrayParametersContract < RequestValidation::Contract
  schema do
    required :tags, Array(String)
    optional :ids, Array(Int64)
  end
end
