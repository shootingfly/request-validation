module RequestValidation
  module Converters
    def self.convert(value : JSON::Any, type : JSON::Any.class, mode : Mode) : JSON::Any
      value
    end

    INTEGER = /\A[+-]?[0-9]+\z/
    FLOAT   = /\A[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?\z/

    def self.convert(value : JSON::Any, type : String.class, mode : Mode) : String?
      text = value.as_s?
      text if text && text.valid_encoding?
    end

    def self.convert(value : JSON::Any, type : Int32.class, mode : Mode) : Int32?
      if raw = value.as_i64?
        return raw.to_i32 if Int32::MIN <= raw <= Int32::MAX
        return nil
      end
      if mode.params? && (text = value.as_s?) && text.valid_encoding? && INTEGER.matches?(text)
        return text.to_i32?
      end
      nil
    end

    def self.convert(value : JSON::Any, type : Int64.class, mode : Mode) : Int64?
      if raw = value.as_i64?
        return raw
      end
      if mode.params? && (text = value.as_s?) && text.valid_encoding? && INTEGER.matches?(text)
        return text.to_i64?
      end
      nil
    end

    def self.convert(value : JSON::Any, type : Float64.class, mode : Mode) : Float64?
      raw = case number = value.raw
            when Float64 then number
            when Int64   then number.to_f64
            when String
              number.to_f64? if mode.params? && number.valid_encoding? && FLOAT.matches?(number)
            end
      raw if raw && raw.finite?
    end

    def self.convert(value : JSON::Any, type : Bool.class, mode : Mode) : Bool?
      raw = value.raw
      return raw if raw.is_a?(Bool)
      if mode.params?
        case raw
        when "true"  then return true
        when "false" then return false
        end
      end
      nil
    end
  end
end
