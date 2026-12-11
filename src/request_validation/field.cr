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
                  mode : Mode, required : Bool, nullable : Bool) forall T
      {% begin %}
      {% value_type = T < Contract ? T.constant("Output") : T %}
      unless input.has_key?(key)
        errors.add(key, :missing) if required
        return Field(typeof(read_value(JSON::Any.new(nil), type, errors, [key] of PathSegment, mode).not_nil!)).new(nil, present: false, valid: !required)
      end
      raw = input[key]
      if raw.raw.nil?
        errors.add(key, :null_not_allowed) unless nullable
        return Field(typeof(read_value(JSON::Any.new(nil), type, errors, [key] of PathSegment, mode).not_nil!)).new(nil, present: true, valid: nullable)
      end
      {% unless T < Array || T == JSON::Any %}
        if mode.params? && raw.raw.is_a?(Array)
          errors.add(key, :multiple_values)
          return Field(typeof(read_value(JSON::Any.new(nil), type, errors, [key] of PathSegment, mode).not_nil!)).new(nil, present: true, valid: false)
        end
      {% end %}
      path = [key] of PathSegment
      value = read_value(raw, type, errors, path, mode)
      Field(typeof(read_value(JSON::Any.new(nil), type, errors, [key] of PathSegment, mode).not_nil!)).new(value, present: true, valid: !value.nil?)
      {% end %}
    end

    def self.read_value(raw : JSON::Any, type : T.class, errors : Errors,
                        path : Array(PathSegment), mode : Mode) forall T
      {% if T < Contract %}
        result = if input = raw.as_h?
                   T.new.validate(input, mode)
                 else
                   T.new.from_json(raw)
                 end
        result.errors.each { |error| errors.add(path + error.path, error.code, error.params) }
        result.success? ? result.value! : nil
      {% else %}
        value = Converters.convert(raw, type, mode)
        errors.add(path, :invalid_type, {"expected" => type.to_s} of String => ErrorParam) if value.nil?
        value
      {% end %}
    end

    def self.read_value(raw : JSON::Any, type : Array(T).class, errors : Errors,
                        path : Array(PathSegment), mode : Mode) forall T
      values = raw.as_a?
      values ||= [raw] if mode.params? && raw.as_s?
      unless values
        errors.add(path, :invalid_type, {"expected" => type.to_s} of String => ErrorParam)
        return nil
      end
      result = {% if T < Contract %} [] of T::Output {% else %} [] of T {% end %}
      valid = true
      values.each_with_index do |item, index|
        value = read_value(item, T, errors, path + [index], mode)
        if value.nil?
          valid = false
        else
          result << value
        end
      end
      valid ? result : nil
    end
  end
end
