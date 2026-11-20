module RequestValidation
  class InvalidResultError < Exception
  end

  class Result(T)
    @value : T?
    @errors : Array(Error)

    private def initialize(@value : T?, @errors : Array(Error))
    end

    def self.success(value : T) : self
      new(value, [] of Error)
    end

    def self.failure(errors : Array(Error)) : self
      raise ArgumentError.new("A failed result must contain an error") if errors.empty?
      new(nil, errors.dup)
    end

    def success? : Bool
      @errors.empty?
    end

    def failure? : Bool
      !success?
    end

    def value! : T
      raise InvalidResultError.new("Cannot read the output of a failed validation") if failure?
      @value.as(T)
    end

    def errors : Array(Error)
      @errors.dup
    end
  end
end
