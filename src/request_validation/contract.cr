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

    def from_json(source : String)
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

    # Declarations are interpreted once at compile time, not as runtime builders.
    macro schema(&block)
      {% fields = block.body.is_a?(Nop) ? [] of Call : (block.body.is_a?(Expressions) ? block.body.expressions : [block.body]) %}
      {% names = [] of String %}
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
        {% if resolved < Array %}
          {% supported = scalar.includes?(resolved.type_vars.first.stringify) %}
        {% end %}
        {% unless supported %}
          {% field.raise "Supported field types: scalar, JSON::Any, Array(scalar), or a Contract" %}
        {% end %}
        {% for option in (field.named_args || [] of Nil) %}
          {% unless option.name == "nullable" && ["true", "false"].includes?(option.value.stringify) %}
            {% option.raise "Only nullable: true/false is supported" %}
          {% end %}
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

      # Slots only exist during a validation call and never escape into output.
      private struct State
        {% for field in fields %}
          getter {{field.args[0].id}} : RequestValidation::Field({{field.args[1]}}{{ "::Output".id if field.args[1].resolve < RequestValidation::Contract }})
        {% end %}

        def initialize(
          {% for field in fields %}
            @{{field.args[0].id}} : RequestValidation::Field({{field.args[1]}}{{ "::Output".id if field.args[1].resolve < RequestValidation::Contract }}),
          {% end %}
        )
        end
      end

      struct Output
        {% for field in fields %}
          {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
          {% nullable = nullable_option && nullable_option.value || false %}
          getter {{field.args[0].id}} : {{field.args[1]}}{{ "::Output".id if field.args[1].resolve < RequestValidation::Contract }}{{ "?".id if field.name == "optional" || nullable }}
          getter? {{field.args[0].id}}_present : Bool
        {% end %}

        def to_input : RequestValidation::Input
          input = RequestValidation::Input.new
          {% for field in fields %}
            if {{field.args[0].id}}_present?
              {% if field.args[1].resolve < RequestValidation::Contract %}
                input[{{field.args[0].id.stringify}}] = JSON.parse(@{{field.args[0].id}}.try(&.to_input).to_json)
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

      def validate(input : RequestValidation::Input, mode : RequestValidation::Mode) : RequestValidation::Result(Output)
        errors = RequestValidation::Errors.new
        if @unknown_keys.reject?
          input.each_key do |key|
            unless FIELD_DEFINITIONS.any? { |definition| definition[:name] == key }
              errors.add(key, :unexpected_key)
            end
          end
        end

        state = State.new(
          {% for field in fields %}
            {% nullable_option = (field.named_args || [] of Nil).find { |option| option.name == "nullable" } %}
            {{field.args[0].id}}: RequestValidation::FieldReader.read(
              input, {{field.args[0].id.stringify}}, {{field.args[1]}}, errors, mode,
              required: {{field.name == "required"}},
              nullable: {{nullable_option && nullable_option.value || false}},
            ),
          {% end %}
        )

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
            {% for method in @type.methods %}
              {% if metadata = method.annotation(RequestValidation::Rule) %}
                {% for key in metadata[:keys] %}
                  {% unless definitions.any? { |definition| definition[:name] == key.id.stringify } %}
                    {% method.raise "Unknown rule dependency: #{key.id}" %}
                  {% end %}
                {% end %}

                if true {% for key in metadata[:keys] %} && state.{{key.id}}.valid? {% end %}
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
