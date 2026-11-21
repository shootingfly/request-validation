require "./spec_helper"

describe "cross-field rules" do
  it "passes converted typed values to rules" do
    contract = RangeContract.new
    result = contract.from_params({"minimum" => "20", "maximum" => "10"})
    error_pairs(result).should eq([{["maximum"], :less_than_minimum}])
    contract.calls.should eq([:range, :positive, :reason])
  end

  it "skips only rules whose dependencies failed structural validation" do
    contract = RangeContract.new
    result = contract.from_params({"minimum" => "oops", "maximum" => "10"})
    error_pairs(result).should eq([{["minimum"], :invalid_type}])
    contract.calls.should eq([:reason])

    contract = RangeContract.new
    result = contract.from_params({"minimum" => "-1"})
    error_pairs(result).should eq([{["maximum"], :missing}, {["minimum"], :must_be_positive}])
    contract.calls.should eq([:positive, :reason])
  end

  it "collects independent rule failures in declaration order" do
    result = RangeContract.new.from_params({"minimum" => "-1", "maximum" => "-2"})
    result.errors.map(&.code).should eq([:less_than_minimum, :must_be_positive])
  end

  it "exposes optional presence even when the value is null" do
    result = RangeContract.new.from_json(%({"minimum":1,"maximum":2,"reason":null}))
    error_pairs(result).should eq([{["reason"], :cannot_clear}])
    RangeContract.new.from_json(%({"minimum":1,"maximum":2})).success?.should be_true
  end

  it "runs optional dependencies when absent, supporting conditional requirements" do
    contract = ConditionalContract.new
    contract.from_json("{}").success?.should be_true
    result = contract.from_params({"login" => "Alice"})
    error_pairs(result).should eq([{["password"], :required_with_login}])
  end

  it "supports root errors and schemas with no fields" do
    result = RootRuleContract.new.from_json("{}")
    error_pairs(result).should eq([{[] of RequestValidation::PathSegment, :unavailable}])
  end

  it "does not convert programming exceptions into validation failures" do
    expect_raises(ArgumentError, "rule bug") do
      RaisingContract.new.from_json(%({"name":"Alice"}))
    end
  end

  it "does not leak errors between calls to the same contract" do
    contract = RangeContract.new
    contract.from_params({"minimum" => "10", "maximum" => "1"}).failure?.should be_true
    contract.from_params({"minimum" => "1", "maximum" => "10"}).success?.should be_true
  end

  it "passes false and nullable required values to rules without losing them" do
    contract = DependencyContract.new(18)
    result = contract.from_json(%({"age":16,"active":false,"nickname":null}))
    result.success?.should be_true
    result = contract.from_json(%({"age":16,"active":true,"nickname":null}))
    result.errors.map(&.code).should eq([:too_young, :missing_name])
  end

  it "supports constructor dependencies while preserving input configuration" do
    contract = DependencyContract.new(21, unknown_keys: :strip)
    result = contract.from_json(%({"age":20,"active":true,"nickname":"Alice","extra":true}))
    result.errors.map(&.code).should eq([:too_young])
  end
end

describe RequestValidation::SourcedInput do
  it "runs cross-field rules once with values decoded by their source" do
    contract = RangeContract.new
    input = RequestValidation::SourcedInput.new(
      JSON.parse(%({"minimum":"1","maximum":2,"reason":null})).as_h,
      {"minimum" => RequestValidation::Mode::Params})
    result = contract.from_sources(input)
    result.errors.map(&.code).should eq([:cannot_clear])
    contract.calls.should eq([:range, :positive, :reason])
    input = RequestValidation::SourcedInput.new(
      JSON.parse(%({"minimum":1,"maximum":"2"})).as_h,
      {"minimum" => RequestValidation::Mode::Params})
    contract.from_sources(input).errors.map(&.code).should contain(:invalid_type)
  end
end
