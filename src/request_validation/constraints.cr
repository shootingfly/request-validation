module RequestValidation
  # Schema constraints run on successfully read fields, before custom rules.
  module Constraints
    def self.check(value, key : String | Array(PathSegment), errors : Errors, *, filled = false, strip = false, allow_blank = false,
                   min_size : Int32? = nil, max_size : Int32? = nil, size : Int32? = nil,
                   gt = nil, gteq = nil, lt = nil, lteq = nil, allowed_values : Array(String)? = nil) : Nil
      return if value.nil?
      if value.is_a?(String)
        value = value.strip if strip
      end
      if value.is_a?(String) || value.is_a?(Array)
        return if allow_blank && value.empty?
        errors.add(key, :filled) if filled && value.empty?
        errors.add(key, :min_size, number(min_size)) if min_size && value.size < min_size
        errors.add(key, :max_size, number(max_size)) if max_size && value.size > max_size
        errors.add(key, :size, number(size)) if size && value.size != size
      end
      if value.is_a?(Number)
        errors.add(key, :gt, number(gt)) if gt && value <= gt
        errors.add(key, :gteq, number(gteq)) if gteq && value < gteq
        errors.add(key, :lt, number(lt)) if lt && value >= lt
        errors.add(key, :lteq, number(lteq)) if lteq && value > lteq
      end
      if allowed_values && !allowed_values.includes?(value)
        errors.add(key, :enum, {"list" => allowed_values.join(", ")} of String => ErrorParam)
      end
    end

    private def self.number(value : Number) : Hash(String, ErrorParam)
      {"num" => value.is_a?(Float) ? value.to_f64 : value.to_i64} of String => ErrorParam
    end
  end
end
