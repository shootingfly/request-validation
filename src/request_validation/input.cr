module RequestValidation
  enum Mode
    Params
    Json
  end

  enum UnknownKeys
    Reject
    Strip
  end

  alias Input = Hash(String, JSON::Any)

  # Values retain their native decoding mode after independently decoded sources merge.
  struct SourcedInput
    getter values : Input
    getter modes : Hash(String, Mode)

    def initialize(@values, @modes)
    end
  end

  module InputAdapter
    def self.params(values : Hash(String, T)) : Input forall T
      input = {} of String => JSON::Any
      values.each do |key, value|
        input[key] = case value
                     when String
                       JSON::Any.new(value)
                     when Array(String)
                       if value.size == 1
                         JSON::Any.new(value.first)
                       else
                         JSON::Any.new(value.map { |item| JSON::Any.new(item) })
                       end
                     else
                       raise ArgumentError.new("Parameter values must be strings or arrays of strings")
                     end
      end
      input
    end

    def self.params(values : HTTP::Params) : Input
      grouped = {} of String => Array(String)
      values.each do |key, value|
        (grouped[key] ||= [] of String) << value
      end
      params(grouped)
    end
  end
end
