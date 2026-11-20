require "./spec_helper"

describe RequestValidation::Error do
  it "serializes stable paths, codes and parameters without input values" do
    result = ScalarContract.new.from_params(scalar_params.merge({"count" => "secret-invalid-value"}))
    error = result.errors.first
    error.path.should eq(["count"])
    error.code.should eq(:invalid_type)
    error.params.should eq({"expected" => "Int32"})
    body = JSON.parse(error.to_json)
    body["path"][0].as_s.should eq("count")
    body["code"].as_s.should eq("invalid_type")
    body["params"]["expected"].as_s.should eq("Int32")
    error.to_json.includes?("secret-invalid-value").should be_false
  end

  it "supports nested error paths and root errors" do
    errors = RequestValidation::Errors.new
    errors.add(["items", 2, "quantity"] of RequestValidation::PathSegment, :invalid)
    errors.base(:unavailable)
    errors.to_a.map(&.path).should eq([["items", 2, "quantity"], [] of RequestValidation::PathSegment])
  end

  it "copies caller-owned paths and metadata" do
    path = ["name"] of RequestValidation::PathSegment
    params = {"limit" => 3_i64} of String => RequestValidation::ErrorParam
    error = RequestValidation::Error.new(path, :too_short, params)
    path.clear
    params.clear
    error.path.should eq(["name"])
    error.params.should eq({"limit" => 3_i64})
  end
end

describe RequestValidation::Result do
  it "does not expose partial output on failure" do
    result = OptionalContract.new.from_json("{}")
    expect_raises(RequestValidation::InvalidResultError) { result.value! }
    result.errors.clear
    result.failure?.should be_true
  end

  it "keeps successful results successful when an error snapshot changes" do
    result = OptionalContract.new.from_params({"name" => "Alice"})
    result.errors << RequestValidation::Error.new(["name"] of RequestValidation::PathSegment, :invalid)
    result.success?.should be_true
    result.value!.name.should eq("Alice")
  end
end
