require "./spec_helper"

private def compile_fixture(name : String)
  stdout = IO::Memory.new
  stderr = IO::Memory.new
  status = Process.run("crystal", ["build", "--no-codegen", "--no-color", File.join(__DIR__, "fixtures", name)],
    output: stdout, error: stderr)
  {status, stdout.to_s + stderr.to_s}
end

describe "contract compilation" do
  it "generates concrete output types that can be passed to typed consumers" do
    status, diagnostics = compile_fixture("typed_output.cr")
    status.success?.should be_true, diagnostics
  end

  it "does not erase required output types" do
    status, diagnostics = compile_fixture("wrong_output_type.cr")
    status.success?.should be_false
    diagnostics.should contain("String")
    diagnostics.should contain("Int32")
  end

  it "does not allow optional values to bypass nil handling" do
    status, diagnostics = compile_fixture("optional_output_type.cr")
    status.success?.should be_false
    diagnostics.should contain("Int32 | Nil")
  end

  {
    "constraint_uint_overflow.cr"    => "integer bound must fit Int64",
    "constraint_int_overflow.cr"     => "integer bound must fit Int64",
    "constraint_float_overflow.cr"   => "Invalid Float64",
    "constraint_float32_overflow.cr" => "Invalid Float32",
    "constraint_type.cr"             => "filled is only supported",
    "constraint_size.cr"             => "requires a non-negative Int32",
    "constraint_bounds.cr"           => "requires a numeric literal",
    "constraint_order.cr"            => "min_size must not exceed",
    "constraint_blank.cr"            => "filled and allow_blank cannot both",
    "constraint_enum.cr"             => "allowed_values requires",
    "constraint_constant_call.cr"    => "allowed_values requires",
    "items_on_scalar.cr"             => "items is only supported for arrays of scalars",
    "items_not_named_tuple.cr"       => "items requires a non-empty named tuple",
    "items_nullable.cr"              => "nullable is not supported in items",
    "items_wrong_type.cr"            => "items max_size requires",
    "unknown_dependency.cr"          => "Unknown rule dependency: missing",
    "duplicate_field.cr"             => "Duplicate field",
    "unsupported_type.cr"            => "Supported field types",
    "nested_array_type.cr"           => "Supported field types",
    "unknown_option.cr"              => "Unknown schema option: nullabble",
    "wrong_rule_arity.cr"            => "Rules need one block argument per dependency",
    "presence_collision.cr"          => "conflicts with the presence flag",
    "inherited_contract.cr"          => "Contract inheritance is not supported",
    "missing_schema.cr"              => "A contract must declare a schema",
  }.each do |fixture, message|
    it "rejects invalid declarations in #{fixture}" do
      status, diagnostics = compile_fixture(fixture)
      status.success?.should be_false
      diagnostics.should contain(message)
    end
  end
end
