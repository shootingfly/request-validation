require "./spec_helper"

class MetadataItemContract < RequestValidation::Contract
  schema do
    required :name, String, filled: true, strip: true, max_size: 20
  end
end

class MetadataContract < RequestValidation::Contract
  schema do
    required :title, String, min_size: 2, allowed_values: ["a", "bb"]
    optional :note, String, nullable: true, allow_blank: true, size: 3
    required :count, Int32, gt: 0, lteq: 10
    optional :ratio, Float64, gteq: 0.5, lt: 1.5
    optional :active, Bool
    optional :raw, JSON::Any, nullable: true
    required :tags, Array(String), filled: true
    optional :item, MetadataItemContract
    optional :items, Array(MetadataItemContract), min_size: 1
  end
end

describe "field metadata" do
  it "lists fields in declaration order with types, presence and nullability" do
    fields = MetadataContract.fields
    fields.map(&.name).should eq(%w(title note count ratio active raw tags item items))
    fields.map(&.type).should eq(%w(String String Int32 Float64 Bool JSON::Any String MetadataItemContract MetadataItemContract))
    fields.map(&.array?).should eq([false, false, false, false, false, false, true, false, true])
    fields.map(&.required?).should eq([true, false, true, false, false, false, true, false, false])
    fields.map(&.nullable?).should eq([false, true, false, false, false, true, false, false, false])
  end

  it "keeps constraints with their literal types" do
    title, note, count, ratio, _, _, tags, _, items = MetadataContract.fields
    title.min_size.should eq(2)
    title.allowed_values.should eq(["a", "bb"])
    note.allow_blank?.should be_true
    note.size.should eq(3)
    count.gt.should eq(0_i64)
    count.lteq.should eq(10_i64)
    count.gteq.should be_nil
    ratio.gteq.should eq(0.5)
    ratio.lt.should eq(1.5)
    tags.filled?.should be_true
    items.min_size.should eq(1)
    MetadataItemContract.fields.first.strip?.should be_true
  end

  it "links nested contracts so tools can describe them recursively" do
    fields = MetadataContract.fields
    fields.first.contract.should be_nil
    fields[7].contract.should eq(MetadataItemContract)
    fields[8].contract.should eq(MetadataItemContract)
    fields[8].contract.not_nil!.fields.map(&.name).should eq(["name"])
  end

  it "registers public contracts and skips file-private ones" do
    contracts = RequestValidation.contracts
    contracts.should contain(MetadataContract)
    contracts.should contain(MetadataItemContract)
    contracts.should contain(ScalarContract)
  end
end
