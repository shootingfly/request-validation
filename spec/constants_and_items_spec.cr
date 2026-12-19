require "./spec_helper"

module ConstantOptions
  KINDS     = %w[draft published]
  TUPLE     = {"red", "green"}
  FIRST     = "first"
  SECOND    = "second"
  REFERENCE = [FIRST, SECOND]
  MAX_TAGS  =  3
  MAX_TAG   =  5
  MINIMUM   = 10
end

class ConstantOptionsContract < RequestValidation::Contract
  schema do
    required :kind, String, allowed_values: ConstantOptions::KINDS
    optional :color, String, allowed_values: ConstantOptions::TUPLE
    optional :order, String, allowed_values: ConstantOptions::REFERENCE
    optional :title, String, max_size: ConstantOptions::MAX_TAG
    optional :count, Int64, gteq: ConstantOptions::MINIMUM
  end
end

class ItemConstraintsContract < RequestValidation::Contract
  getter calls = 0

  schema do
    optional :tags, Array(String), max_size: ConstantOptions::MAX_TAGS,
      items: {filled: true, max_size: ConstantOptions::MAX_TAG, allowed_values: ["alpha", "beta", "", "toolong"]}
    optional :scores, Array(Int64), nullable: true, items: {gteq: 0, lt: 10}
    optional :names, Array(String), items: {strip: true, filled: true}
  end

  rule :tags do |tags, errors|
    @calls += 1
  end
end

describe "constant constraint values" do
  it "reads allowed values and bounds from constants" do
    contract = ConstantOptionsContract.new
    contract.from_json(%({"kind":"draft","color":"green","order":"second","title":"short","count":10})).success?.should be_true
    result = contract.from_json(%({"kind":"other","color":"blue","order":"third","title":"too long","count":9}))
    result.errors.map(&.code).should eq([:enum, :enum, :enum, :max_size, :gteq])
    result.errors[0].params["list"].should eq("draft, published")
    result.errors[1].params["list"].should eq("red, green")
    result.errors[2].params["list"].should eq("first, second")
    result.errors[3].params["num"].should eq(5_i64)
  end

  it "exposes the resolved values in field metadata" do
    fields = ConstantOptionsContract.fields
    fields[0].allowed_values.should eq(["draft", "published"])
    fields[1].allowed_values.should eq(["red", "green"])
    fields[3].max_size.should eq(5)
    fields[4].gteq.should eq(10_i64)
  end
end

describe "item constraints" do
  it "checks each item and reports its index" do
    result = ItemConstraintsContract.new.from_json(%({"tags":["alpha","","toolong"],"scores":[1,10,-1]}))
    result.errors.map { |error| {error.path, error.code} }.should eq([
      {["tags", 1] of RequestValidation::PathSegment, :filled},
      {["tags", 2] of RequestValidation::PathSegment, :max_size},
      {["scores", 1] of RequestValidation::PathSegment, :lt},
      {["scores", 2] of RequestValidation::PathSegment, :gteq},
    ])
  end

  it "reports a value outside the allowed list" do
    result = ItemConstraintsContract.new.from_json(%({"tags":["gamma"]}))
    result.errors.map { |error| {error.path, error.code} }.should eq([{["tags", 0] of RequestValidation::PathSegment, :enum}])
  end

  it "checks items only after the array passes its own constraints" do
    contract = ItemConstraintsContract.new
    result = contract.from_json(%({"tags":["","","",""]}))
    result.errors.map { |error| {error.path, error.code} }.should eq([{["tags"] of RequestValidation::PathSegment, :max_size}])
    contract.calls.should eq(0)
  end

  it "applies strip to items and skips null arrays" do
    contract = ItemConstraintsContract.new
    contract.from_json(%({"names":[" a "],"scores":null})).success?.should be_true
    result = contract.from_json(%({"names":["  "]}))
    result.errors.map(&.code).should eq([:filled])
    ItemConstraintsContract.new.from_params({"tags" => ["alpha", "beta"]}).success?.should be_true
  end

  it "describes item constraints in field metadata" do
    items = ItemConstraintsContract.fields[0].items.not_nil!
    items.filled?.should be_true
    items.max_size.should eq(5)
    items.allowed_values.should eq(["alpha", "beta", "", "toolong"])
    ItemConstraintsContract.fields[1].items.not_nil!.lt.should eq(10_i64)
    ConstantOptionsContract.fields[0].items.should be_nil
  end
end
