module RequestValidation
  alias PathSegment = String | Int32
  alias ErrorParam = String | Int64 | Float64 | Bool

  # Paths and codes are the stable interface; messages belong to the caller.
  struct Error
    include JSON::Serializable

    getter path : Array(PathSegment)
    getter code : Symbol
    getter params : Hash(String, ErrorParam)

    def initialize(path : Array(PathSegment), @code : Symbol,
                   params : Hash(String, ErrorParam) = {} of String => ErrorParam)
      @path = path.dup
      @params = params.dup
    end
  end

  class Errors
    @items = [] of Error

    def add(key : String | Symbol, code : Symbol,
            params : Hash(String, ErrorParam) = {} of String => ErrorParam) : Nil
      add([key.to_s] of PathSegment, code, params)
    end

    def add(path : Array(PathSegment), code : Symbol,
            params : Hash(String, ErrorParam) = {} of String => ErrorParam) : Nil
      @items << Error.new(path, code, params)
    end

    def base(code : Symbol, params : Hash(String, ErrorParam) = {} of String => ErrorParam) : Nil
      add([] of PathSegment, code, params)
    end

    def empty? : Bool
      @items.empty?
    end

    def size : Int32
      @items.size
    end

    def to_a : Array(Error)
      @items.dup
    end
  end

  # Each rule gets its own context, while errors accumulate across the call.
  class RuleContext
    def initialize(@errors : Errors, @presence : Hash(String, Bool))
    end

    def present?(key : String | Symbol) : Bool
      @presence.fetch(key.to_s) { raise ArgumentError.new("Field #{key} is not a rule dependency") }
    end

    delegate add, base, to: @errors
  end
end
