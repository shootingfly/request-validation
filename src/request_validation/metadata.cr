module RequestValidation
  # Describes one schema field for tools such as documentation generators. Contracts
  # build it only when `Contract.fields` is called, so validation never pays for it.
  struct FieldMetadata
    alias Bound = Int64 | Float64

    # Field name as declared in the schema.
    getter name : String
    # Scalar type name (`String`, `Int32`, `Int64`, `Float64`, `Bool`, `JSON::Any`) or,
    # for nested contracts, the contract class name. For arrays it names the item type.
    getter type : String
    # The nested contract class, for contract and contract-array fields.
    getter contract : Contract.class | Nil
    getter? array : Bool
    getter? required : Bool
    getter? nullable : Bool
    getter? filled : Bool
    getter? strip : Bool
    getter? allow_blank : Bool
    getter min_size : Int32?
    getter max_size : Int32?
    getter size : Int32?
    getter gt : Bound?
    getter gteq : Bound?
    getter lt : Bound?
    getter lteq : Bound?
    getter allowed_values : Array(String)?
    # Constraints on each item of a scalar array, declared with `items:`.
    getter items : ItemMetadata?

    def initialize(@name : String, @type : String, *, @contract : Contract.class | Nil = nil,
                   @array : Bool = false, @required : Bool, @nullable : Bool = false,
                   @filled : Bool = false, @strip : Bool = false, @allow_blank : Bool = false,
                   @min_size : Int32? = nil, @max_size : Int32? = nil, @size : Int32? = nil,
                   gt : Number? = nil, gteq : Number? = nil, lt : Number? = nil, lteq : Number? = nil,
                   @allowed_values : Array(String)? = nil, @items : ItemMetadata? = nil)
      @gt = RequestValidation.metadata_bound(gt)
      @gteq = RequestValidation.metadata_bound(gteq)
      @lt = RequestValidation.metadata_bound(lt)
      @lteq = RequestValidation.metadata_bound(lteq)
    end
  end

  # Constraints declared with `items:` for each item of a scalar array field.
  struct ItemMetadata
    getter? filled : Bool
    getter? strip : Bool
    getter? allow_blank : Bool
    getter min_size : Int32?
    getter max_size : Int32?
    getter size : Int32?
    getter gt : FieldMetadata::Bound?
    getter gteq : FieldMetadata::Bound?
    getter lt : FieldMetadata::Bound?
    getter lteq : FieldMetadata::Bound?
    getter allowed_values : Array(String)?

    def initialize(*, @filled : Bool = false, @strip : Bool = false, @allow_blank : Bool = false,
                   @min_size : Int32? = nil, @max_size : Int32? = nil, @size : Int32? = nil,
                   gt : Number? = nil, gteq : Number? = nil, lt : Number? = nil, lteq : Number? = nil,
                   @allowed_values : Array(String)? = nil)
      @gt = RequestValidation.metadata_bound(gt)
      @gteq = RequestValidation.metadata_bound(gteq)
      @lt = RequestValidation.metadata_bound(lt)
      @lteq = RequestValidation.metadata_bound(lteq)
    end
  end

  # :nodoc:
  def self.metadata_bound(value : Number?) : FieldMetadata::Bound?
    case value
    when Nil   then nil
    when Float then value.to_f64
    else            value.to_i64
    end
  end

  # Every contract class in the program, except file-private ones, which cannot be
  # referenced from here. Computed at compile time and only compiled into programs
  # that call it.
  def self.contracts : Array(Contract.class)
    {% begin %}
      [{% for contract in Contract.all_subclasses.reject(&.private?) %} ::{{contract}}, {% end %}] of Contract.class
    {% end %}
  end
end
