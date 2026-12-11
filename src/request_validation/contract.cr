module RequestValidation
  annotation Rule
  end

  abstract class Contract
    def initialize(@unknown_keys : UnknownKeys = :reject)
    end

    def from_params(values : Hash(String, T)) forall T
      validate(InputAdapter.params(values), Mode::Params)
    end

    def from_params(values : HTTP::Params)
      validate(InputAdapter.params(values), Mode::Params)
    end

    def from_sources(input : SourcedInput)
      validate(input.values, Mode::Json, input.modes)
    end

    def from_json(source : String)
      unless source.valid_encoding?
        errors = Errors.new
        errors.base(:invalid_json)
        return failed_result(errors)
      end
      parsed = begin
        JSON.parse(source)
      rescue JSON::ParseException
        errors = Errors.new
        errors.base(:invalid_json)
        return failed_result(errors)
      end
      from_json(parsed)
    end

    def from_json(value : JSON::Any)
      if input = value.as_h?
        validate(input, Mode::Json)
      else
        errors = Errors.new
        errors.base(:expected_object)
        failed_result(errors)
      end
    end

    # Overridden by `schema`; every concrete contract must declare one.
    def self.fields : Array(FieldMetadata)
      raise NotImplementedError.new("#{self} does not declare a schema")
    end

    # Declarations are interpreted once at compile time, not as runtime builders.
    macro schema(&block)
      {% fields = block.body.is_a?(Nop) ? [] of Call : (block.body.is_a?(Expressions) ? block.body.expressions : [block.body]) %}
      {% names = [] of String %}
      {% output_types = [] of ASTNode %}
      {% for field in fields %}
        {% unless field.is_a?(Call) && ["required", "optional"].includes?(field.name.stringify) && field.args.size == 2 && !field.block %}
          {% field.raise "Expected required/optional :field, Type, nullable: true/false" %}
        {% end %}
        {% unless field.args[0].is_a?(SymbolLiteral) %}
          {% field.raise "Field names must be symbols" %}
        {% end %}
        {% name = field.args[0].id.stringify %}
        {% unless name.match(/\A[a-z_][a-z0-9_]*\z/) %}
          {% field.raise "Field names must be lowercase Crystal identifiers" %}
        {% end %}
        {% if names.includes?(name) %}
          {% field.raise "Duplicate field: #{name}" %}
        {% end %}
        {% names << name %}
        {% unless field.args[1].is_a?(Path) || field.args[1].is_a?(Generic) %}
          {% field.raise "Supported field types: scalar, JSON::Any, Array(scalar), or a Contract" %}
        {% end %}
        {% resolved = field.args[1].resolve %}
        {% scalar = ["String", "Int32", "Int64", "Float64", "Bool", "JSON::Any"] %}
        {% supported = scalar.includes?(resolved.stringify) || resolved < RequestValidation::Contract %}
        {% output_type = resolved < RequestValidation::Contract ? "#{field.args[1]}::Output".id : field.args[1] %}
        {% if resolved < Array %}
          {% item = resolved.type_vars.first %}
          {% supported = scalar.includes?(item.stringify) || item < RequestValidation::Contract %}
          {% if item < RequestValidation::Contract %}
            {% unless field.args[1].is_a?(Generic) %}
              {% field.raise "Declare contract arrays as Array(ContractType), not through an alias" %}
            {% end %}
            {% output_type = "Array(#{field.args[1].type_vars.first}::Output)".id %}
          {% end %}
        {% end %}
        {% unless supported %}
          {% field.raise "Supported field types: scalar, JSON::Any, Array(scalar), a Contract, or Array(Contract)" %}
        {% end %}
        {% output_types << output_type %}
        {% options = field.named_args || [] of Nil %}
        {% for option in options %}
          {% key = option.name.stringify %}
          {% collection = resolved == String || resolved < Array %}
          {% numeric = ["Int32", "Int64", "Float64"].includes?(resolved.stringify) %}
          {% if ["nullable", "filled", "strip", "allow_blank"].includes?(key) %}
            {% unless ["true", "false"].includes?(option.value.stringify) %}
              {% option.raise "#{option.name} must be true or false" %}
            {% end %}
            {% if ["filled", "allow_blank"].includes?(key) && !collection %}
              {% option.raise "#{option.name} is only supported for strings and arrays" %}
            {% end %}
            {% if key == "strip" && resolved != String %}
              {% option.raise "strip is only supported for strings" %}
            {% end %}
          {% elsif ["min_size", "max_size", "size"].includes?(key) %}
            {% unless collection && option.value.is_a?(NumberLiteral) && option.value.kind.stringify.includes?("i") && option.value >= 0 && option.value <= 2147483647 %}
              {% option.raise "#{option.name} requires a non-negative Int32 literal on a string or array" %}
            {% end %}
          {% elsif ["gt", "gteq", "lt", "lteq"].includes?(key) %}
            {% unless numeric && option.value.is_a?(NumberLiteral) %}
              {% option.raise "#{option.name} requires a numeric literal on a numeric field" %}
            {% end %}
            {% if option.value.kind.stringify.includes?("f") %}
              {% limit = option.value.kind.stringify.includes?("32") ? 3.4028234663852886e38 : 1.7976931348623157e308 %}
              {% unless option.value >= -limit && option.value <= limit %}
                {% option.raise "#{option.name} requires a finite floating-point bound" %}
              {% end %}
            {% else %}
              {% unless option.value >= -9223372036854775808 && option.value <= 9223372036854775807 %}
                {% option.raise "#{option.name} integer bound must fit Int64" %}
              {% end %}
            {% end %}
          {% elsif key == "allowed_values" %}
            {% unless resolved == String && option.value.is_a?(ArrayLiteral) && option.value.size > 0 && option.value.all? { |item| item.is_a?(StringLiteral) } %}
              {% option.raise "allowed_values requires a non-empty string array literal on a string field" %}
            {% end %}
          {% else %}
            {% option.raise "Unknown schema option: #{option.name}" %}
          {% end %}
        {% end %}
        {% minimum = options.find { |option| option.name == "min_size" } %}
        {% maximum = options.find { |option| option.name == "max_size" } %}
        {% if minimum && maximum && minimum.value > maximum.value %}
          {% field.raise "min_size must not exceed max_size" %}
        {% end %}
        {% if options.any? { |option| option.name == "filled" && option.value == true } && options.any? { |option| option.name == "allow_blank" && option.value == true } %}
          {% field.raise "filled and allow_blank cannot both be true" %}
        {% end %}
      {% end %}
      {% for name in names %}
        {% if names.includes?(name + "_present") %}
          {% raise "Field #{name}_present conflicts with the presence flag for #{name}" %}
        {% end %}
      {% end %}

      FIELD_DEFINITIONS = [
        {% for field in fields %}
          {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
          {
            name: {{field.args[0].id.stringify}},
            required: {{field.name == "required"}},
            nullable: {{nullable_option && nullable_option.value || false}},
          },
        {% end %}
      ] of NamedTuple(name: String, required: Bool, nullable: Bool)

      # Field names, types and constraints in declaration order, for tools that describe
      # the contract. Not used during validation.
      def self.fields : Array(RequestValidation::FieldMetadata)
        [
          {% for field in fields %}
            {% resolved = field.args[1].resolve %}
            {% array = resolved < Array %}
            {% item = array ? resolved.type_vars.first : resolved %}
            RequestValidation::FieldMetadata.new(
              {{field.args[0].id.stringify}}, {{item.stringify}},
              {% if item < RequestValidation::Contract %} contract: {{array ? field.args[1].type_vars.first : field.args[1]}}, {% end %}
              array: {{array}},
              required: {{field.name == "required"}},
              {% for option in field.named_args || [] of Nil %} {{option.name.id}}: {{option.value}}, {% end %}
            ),
          {% end %}
        ] of RequestValidation::FieldMetadata
      end

      # Slots only exist during a validation call and never escape into output.
      private struct State
        {% for field, index in fields %}
          getter {{field.args[0].id}} : RequestValidation::Field({{output_types[index]}})
        {% end %}

        def initialize(
          {% for field, index in fields %}
            @{{field.args[0].id}} : RequestValidation::Field({{output_types[index]}}),
          {% end %}
        )
        end
      end

      struct Output
        {% for field, index in fields %}
          {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
          {% nullable = nullable_option && nullable_option.value || false %}
          getter {{field.args[0].id}} : {{output_types[index]}}{{ "?".id if field.name == "optional" || nullable }}
          getter? {{field.args[0].id}}_present : Bool
        {% end %}

        def to_input : RequestValidation::Input
          input = RequestValidation::Input.new
          {% for field in fields %}
            if {{field.args[0].id}}_present?
              {% resolved = field.args[1].resolve %}
              {% if resolved < RequestValidation::Contract %}
                input[{{field.args[0].id.stringify}}] = JSON.parse(@{{field.args[0].id}}.try(&.to_input).to_json)
              {% elsif resolved < Array && resolved.type_vars.first < RequestValidation::Contract %}
                input[{{field.args[0].id.stringify}}] = JSON.parse(@{{field.args[0].id}}.try(&.map(&.to_input)).to_json)
              {% else %}
                input[{{field.args[0].id.stringify}}] = JSON.parse(@{{field.args[0].id}}.to_json)
              {% end %}
            end
          {% end %}
          input
        end

        def initialize(state : State)
          {% for field in fields %}
            {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
            {% nullable = nullable_option && nullable_option.value || false %}
            @{{field.args[0].id}} = state.{{field.args[0].id}}.{{(field.name == "required" && !nullable ? "value!" : "value").id}}
            @{{field.args[0].id}}_present = state.{{field.args[0].id}}.present?
          {% end %}
        end
      end

      def validate(input : RequestValidation::Input, mode : RequestValidation::Mode, modes : Hash(String, RequestValidation::Mode)? = nil) : RequestValidation::Result(Output)
        errors = RequestValidation::Errors.new
        input.each_key do |key|
          if !key.valid_encoding?
            errors.base(:invalid_key)
          elsif @unknown_keys.reject?
            unless FIELD_DEFINITIONS.any? { |definition| definition[:name] == key }
              errors.add(key, :unexpected_key)
            end
          end
        end

        state = State.new(
          {% for field in fields %}
            {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
            {{field.args[0].id}}: RequestValidation::FieldReader.read(
              input, {{field.args[0].id.stringify}}, {{field.args[1]}}, errors, modes.try(&.[{{field.args[0].id.stringify}}]?) || mode,
              required: {{field.name == "required"}},
              nullable: {{nullable_option && nullable_option.value || false}},
            ),
          {% end %}
        )

        {% for field in fields %}
          {% constraints = (field.named_args || [] of Nil).reject { |option| option.name == "nullable" } %}
          {% unless constraints.empty? %}
            if state.{{field.args[0].id}}.valid?
              RequestValidation::Constraints.check(state.{{field.args[0].id}}.value, {{field.args[0].id.stringify}}, errors,
                {% for option in constraints %} {{option.name.id}}: {{option.value}}, {% end %})
            end
          {% end %}
        {% end %}

        run_rules(state, errors)
        if errors.empty?
          RequestValidation::Result(Output).success(Output.new(state))
        else
          RequestValidation::Result(Output).failure(errors.to_a)
        end
      end

      private def failed_result(errors : RequestValidation::Errors) : RequestValidation::Result(Output)
        RequestValidation::Result(Output).failure(errors.to_a)
      end
    end

    macro rule(*keys, &block)
      {% unless block && block.args.size == keys.size + 1 %}
        {% raise "Rules need one block argument per dependency, followed by a rule context" %}
      {% end %}
      {% for key in keys %}
        {% unless key.is_a?(SymbolLiteral) %}
          {% key.raise "Rule dependencies must be field symbols" %}
        {% end %}
      {% end %}

      @[RequestValidation::Rule(keys: [{% for key in keys %} {{key}}, {% end %}] of Symbol)]
      private def {{("__request_validation_rule_" + block.line_number.stringify + "_" + block.column_number.stringify).id}}({{block.args.splat}})
        {{block.body}}
      end
    end

    macro inherited
      {% verbatim do %}
        macro finished
          {% unless @type.superclass == RequestValidation::Contract %}
            {% raise "Contract inheritance is not supported; inherit directly from RequestValidation::Contract" %}
          {% end %}
          {% unless @type.has_constant?("FIELD_DEFINITIONS") %}
            {% raise "A contract must declare a schema" %}
          {% end %}
          {% definitions = @type.constant("FIELD_DEFINITIONS") %}

          private def run_rules(state : State, errors : RequestValidation::Errors) : Nil
            invalid_fields = errors.to_a.compact_map { |error| error.path.first?.as?(String) }
            {% for method in @type.methods %}
              {% if metadata = method.annotation(RequestValidation::Rule) %}
                {% for key in metadata[:keys] %}
                  {% unless definitions.any? { |definition| definition[:name] == key.id.stringify } %}
                    {% method.raise "Unknown rule dependency: #{key.id}" %}
                  {% end %}
                {% end %}

                if true {% for key in metadata[:keys] %} && state.{{key.id}}.valid? && !invalid_fields.includes?({{key.id.stringify}}) {% end %}
                  context = RequestValidation::RuleContext.new(errors, {
                    {% for key in metadata[:keys] %}
                      {{key.id.stringify}} => state.{{key.id}}.present?,
                    {% end %}
                  } of String => Bool)

                  {{method.name}}(
                    {% for key in metadata[:keys] %}
                      {% definition = definitions.find { |definition| definition[:name] == key.id.stringify } %}
                      state.{{key.id}}.{{(definition[:required] && !definition[:nullable] ? "value!" : "value").id}},
                    {% end %}
                    context,
                  )
                end
              {% end %}
            {% end %}
          end
        end
      {% end %}
    end
  end
end
