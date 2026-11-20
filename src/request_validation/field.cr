module RequestValidation
  # Internal state also represents missing and invalid values. Output does not.
  struct Field(T)
    getter value : T?
    getter? present : Bool
    getter? valid : Bool

    def initialize(@value : T?, @present : Bool, @valid : Bool)
    end

    def value! : T
      @value.as(T)
    end
  end

  module FieldReader
    def self.read(input : Input, key : String, type : T.class, errors : Errors,
                  mode : Mode, required : Bool, nullable : Bool) : Field(T) forall T
      unless input.has_key?(key)
        errors.add(key, :missing) if required
        return Field(T).new(nil, present: false, valid: !required)
      end

      raw = input[key]
      if raw.raw.nil?
        errors.add(key, :null_not_allowed) unless nullable
        return Field(T).new(nil, present: true, valid: nullable)
      end

      if mode.params? && raw.raw.is_a?(Array)
        errors.add(key, :multiple_values)
        return Field(T).new(nil, present: true, valid: false)
      end

      value = Converters.convert(raw, type, mode)
      if value.nil?
        errors.add(key, :invalid_type, {"expected" => type.to_s} of String => ErrorParam)
        Field(T).new(nil, present: true, valid: false)
      else
        Field(T).new(value, present: true, valid: true)
      end
    end
  end
end
