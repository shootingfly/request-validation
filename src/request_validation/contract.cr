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
      {% normalized_options = {} of String => ASTNode %}
      {% normalized_items = {} of String => ASTNode %}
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
        {% item_type = resolved < Array ? resolved.type_vars.first : nil %}
        {% field_options = [] of ASTNode %}
        {% item_options = nil %}
        {% pending = [] of ASTNode %}
        {% for option in options %}
          {% if option.name.stringify == "items" %}
            {% unless item_type && !(item_type < RequestValidation::Contract) %}
              {% option.raise "items is only supported for arrays of scalars" %}
            {% end %}
            {% unless option.value.is_a?(NamedTupleLiteral) && !option.value.empty? %}
              {% option.raise "items requires a non-empty named tuple of constraints, such as items: {filled: true}" %}
            {% end %}
            {% item_options = [] of ASTNode %}
            {% for item_key, item_value in option.value %}
              {% pending << {item_key.stringify, item_value, item_type, option, false} %}
            {% end %}
          {% else %}
            {% pending << {option.name.stringify, option.value, resolved, option, true} %}
          {% end %}
        {% end %}
        {% for entry in pending %}
          {% key = entry[0] %}
          {% value = entry[1] %}
          {% original = entry[1] %}
          {% type = entry[2] %}
          {% option = entry[3] %}
          {% on_field = entry[4] %}
          {% label = on_field ? key : "items #{key.id}" %}
          {% collection = type == String || type < Array %}
          {% numeric = ["Int32", "Int64", "Float64"].includes?(type.stringify) %}
          {% if ["min_size", "max_size", "size", "gt", "gteq", "lt", "lteq", "allowed_values"].includes?(key) && value.is_a?(Path) %}
            {% value = value.resolve %}
          {% end %}
          {% if ["nullable", "filled", "strip", "allow_blank"].includes?(key) %}
            {% if key == "nullable" && !on_field %}
              {% option.raise "nullable is not supported in items" %}
            {% end %}
            {% unless ["true", "false"].includes?(value.stringify) %}
              {% option.raise "#{label.id} must be true or false" %}
            {% end %}
            {% if ["filled", "allow_blank"].includes?(key) && !collection %}
              {% option.raise "#{label.id} is only supported for strings and arrays" %}
            {% end %}
            {% if key == "strip" && type != String %}
              {% option.raise "#{label.id} is only supported for strings" %}
            {% end %}
          {% elsif ["min_size", "max_size", "size"].includes?(key) %}
            {% unless collection && value.is_a?(NumberLiteral) && value.kind.stringify.includes?("i") && value >= 0 && value <= 2147483647 %}
              {% option.raise "#{label.id} requires a non-negative Int32 literal or constant on a string or array" %}
            {% end %}
          {% elsif ["gt", "gteq", "lt", "lteq"].includes?(key) %}
            {% unless numeric && value.is_a?(NumberLiteral) %}
              {% option.raise "#{label.id} requires a numeric literal or constant on a numeric field" %}
            {% end %}
            {% if value.kind.stringify.includes?("f") %}
              {% limit = value.kind.stringify.includes?("32") ? 3.4028234663852886e38 : 1.7976931348623157e308 %}
              {% unless value >= -limit && value <= limit %}
                {% option.raise "#{label.id} requires a finite floating-point bound" %}
              {% end %}
            {% else %}
              {% unless value >= -9223372036854775808 && value <= 9223372036854775807 %}
                {% option.raise "#{label.id} integer bound must fit Int64" %}
              {% end %}
            {% end %}
          {% elsif key == "allowed_values" %}
            {% unless type == String && (value.is_a?(ArrayLiteral) || value.is_a?(TupleLiteral)) && value.size > 0 %}
              {% option.raise "#{label.id} requires a non-empty string array literal, or a constant holding one, on a string field" %}
            {% end %}
            {% strings = [] of ASTNode %}
            {% for item in value %}
              {% if item.is_a?(Path) %}
                {% qualified = nil %}
                {% if original.is_a?(Path) && original.names.size > 1 && !item.global? %}
                  {% namespace = original.names[0...-1].map(&.stringify).join("::") %}
                  {% prefix = original.global? ? "::" : "" %}
                  {% qualified = parse_type(prefix + namespace + "::" + item.stringify).resolve? %}
                {% end %}
                {% item = qualified || item.resolve %}
              {% end %}
              {% unless item.is_a?(StringLiteral) %}
                {% option.raise "#{label.id} requires a non-empty string array literal, or a constant holding one, on a string field" %}
              {% end %}
              {% strings << item %}
            {% end %}
            {% value = strings %}
          {% else %}
            {% option.raise "Unknown schema option: #{label.id}" %}
          {% end %}
          {% if on_field %}
            {% field_options << {key, value} %}
          {% else %}
            {% item_options << {key, value} %}
          {% end %}
        {% end %}
        {% for scope in [field_options, item_options || [] of ASTNode] %}
          {% minimum = scope.find { |pair| pair[0] == "min_size" } %}
          {% maximum = scope.find { |pair| pair[0] == "max_size" } %}
          {% if minimum && maximum && minimum[1] > maximum[1] %}
            {% field.raise "min_size must not exceed max_size" %}
          {% end %}
          {% if scope.any? { |pair| pair[0] == "filled" && pair[1] == true } && scope.any? { |pair| pair[0] == "allow_blank" && pair[1] == true } %}
            {% field.raise "filled and allow_blank cannot both be true" %}
          {% end %}
        {% end %}
        {% normalized_options[name] = field_options %}
        {% normalized_items[name] = item_options %}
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
              {% for pair in normalized_options[field.args[0].id.stringify] %} {{pair[0].id}}: {{pair[1]}}, {% end %}
              {% item_options = normalized_items[field.args[0].id.stringify] %}
              {% if item_options %}
                items: RequestValidation::ItemMetadata.new({% for pair in item_options %} {{pair[0].id}}: {{pair[1]}}, {% end %}),
              {% end %}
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
          {% constraints = normalized_options[field.args[0].id.stringify].reject { |pair| pair[0] == "nullable" } %}
          {% item_options = normalized_items[field.args[0].id.stringify] %}
          {% if !constraints.empty? || item_options %}
            if state.{{field.args[0].id}}.valid?
              __rv_error_count = errors.size
              {% unless constraints.empty? %}
                RequestValidation::Constraints.check(state.{{field.args[0].id}}.value, {{field.args[0].id.stringify}}, errors,
                  {% for pair in constraints %} {{pair[0].id}}: {{pair[1]}}, {% end %})
              {% end %}
              {% if item_options %}
                # Item constraints run once the array itself satisfies its own constraints.
                if errors.size == __rv_error_count && (__rv_items_{{field.args[0].id}} = state.{{field.args[0].id}}.value)
                  __rv_items_{{field.args[0].id}}.each_with_index do |item, index|
                    RequestValidation::Constraints.check(item, [{{field.args[0].id.stringify}}, index] of RequestValidation::PathSegment, errors,
                      {% for pair in item_options %} {{pair[0].id}}: {{pair[1]}}, {% end %})
                  end
                end
              {% end %}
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
