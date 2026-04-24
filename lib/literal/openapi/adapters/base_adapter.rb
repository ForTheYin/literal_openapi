# frozen_string_literal: true

require "date"
require "time"

# Abstract base adapter that converts a Literal::OpenAPI::Serializable class
# into an OpenAPI schema hash. Subclasses override the version-specific
# nullability handling (`convert_nilable`, `convert_union` helpers).
module Literal
  module OpenAPI
    module Adapters
      class BaseAdapter
        PRIMITIVE_MAP = {
          ::String => { "type" => "string" },
          ::Integer => { "type" => "integer" },
          ::Float => { "type" => "number" },
          ::Numeric => { "type" => "number" },
          ::Symbol => { "type" => "string" },
          ::Date => { "type" => "string", "format" => "date" },
          ::Time => { "type" => "string", "format" => "date-time" },
          ::DateTime => { "type" => "string", "format" => "date-time" },
          ::TrueClass => { "type" => "boolean" },
          ::FalseClass => { "type" => "boolean" },
          ::NilClass => { "type" => "null" }
        }.freeze

        def build_schema(klass)
          # Track classes currently being built to catch reference cycles
          # from bare (non-`_Ref`) mutually-recursive serializers. Without
          # this, two serializers referencing each other inline blow the
          # stack via unbounded `inline_schema` recursion.
          @build_stack ||= []
          if @build_stack.include?(klass)
            raise Literal::OpenAPI::Error,
                  "Cycle detected while inlining #{klass.inspect}. Use `_Ref(#{klass})` to emit a $ref instead."
          end

          @build_stack.push(klass)
          begin
            build_schema_body(klass)
          ensure
            @build_stack.pop
          end
        end

        def build_schema_body(klass)
          properties = {}
          required = []

          # Walk the ancestor chain: child class props may inherit constraints from
          # a parent (e.g. ResponseSerializer::http_status). Class-level @ivars don't
          # inherit, so merge parent-first, overriding with child-specific values.
          extra_constraints = {}
          openapi_required = ::Set.new
          openapi_optional = ::Set.new
          openapi_managed = ::Set.new
          chain = []
          cursor = klass
          while cursor
            chain.unshift(cursor) if cursor.respond_to?(:__openapi_constraints__)
            cursor = cursor.superclass
          end
          chain.each do |c|
            extra_constraints.merge!(c.__openapi_constraints__)
            if c.respond_to?(:__openapi_required__)
              openapi_required.merge(c.__openapi_required__)
              openapi_managed.merge(c.__openapi_required__)
            end
            if c.respond_to?(:__openapi_optional__)
              openapi_optional.merge(c.__openapi_optional__)
              openapi_managed.merge(c.__openapi_optional__)
            end
          end

          klass.literal_properties.each do |prop|
            schema = convert_type(prop.type)

            # Drop siblings (description/format/etc.) on $ref-bearing schemas —
            # OpenAPI 3.0 ignores them. Two shapes count as "ref-bearing":
            #   1. Pure `{ "$ref" => "..." }`
            #   2. `{ "anyOf" => [{ "$ref" => "..." }, { "type" => "null" }] }`
            #      (the nilable-ref shape emitted by the 3.0 adapter)
            ref_shape = ref_schema?(schema)

            unless ref_shape
              schema["description"] = prop.description if prop.description
              schema["enum"] = prop.enum if prop.enum
              schema["format"] = prop.format if prop.format
              schema["items"] = schema["items"].merge("enum" => prop.items_enum) if prop.items_enum && schema["items"]
              # Merge OpenAPI schema constraints (minimum/maximum/pattern/etc.).
              if (constraints = extra_constraints[prop.name])
                constraints.each { |k, v| schema[k.to_s] = v }
              end
              schema = reorder_property_keys(schema)
            end
            properties[prop.name.to_s] = schema

            # Required-set resolution:
            #   - Explicit `optional: true` → not required.
            #   - Declared via `prop` at all → every declared prop is required
            #     unless `optional: true` was passed.
            #   - Else → fall back to literal's native prop.required? (for props
            #     registered without going through the Serializable prop override).
            is_required =
              if openapi_optional.include?(prop.name)
                false
              elsif openapi_managed.include?(prop.name)
                openapi_required.include?(prop.name)
              else
                prop.required?
              end
            required << prop.name.to_s if is_required
          end

          result = { "type" => "object" }
          # Omit empty `properties` key entirely to keep output compact.
          result["properties"] = properties unless properties.empty?
          result["additionalProperties"] = klass.openapi_additional_properties_value
          result["required"] = required unless required.empty?
          if klass.respond_to?(:openapi_description) && (desc = klass.openapi_description)
            result["description"] = desc
          end
          result
        end
        private :build_schema_body

        def convert_type(type)
          case type
          when Literal::OpenAPI::Types::RefType
            convert_ref(type)
          when Literal::Types::NilableType
            convert_nilable(type)
          when Literal::Types::ArrayType
            { "type" => "array", "items" => convert_type(type.type) }
          when Literal::Types::BooleanType
            { "type" => "boolean" }
          when Literal::Types::AnyType, Literal::Types::VoidType
            {}
          when Literal::Types::HashType
            { "type" => "object", "additionalProperties" => convert_type(type.value_type) }
          when Literal::Types::UnionType
            convert_union(type)
          when Literal::Types::ConstraintType
            # Strip the constraint and convert the underlying class (e.g. _String? → String).
            # Range/property constraints are not mapped to OpenAPI yet — see TODOS.
            convert_type(type.object_constraints.first)
          when Literal::Types::IntersectionType
            # Intersection is used by enum-wrapping; convert the first non-predicate member.
            non_predicate = type.types.reject { |t| t.is_a?(Literal::Types::PredicateType) }
            if non_predicate.empty?
              raise Literal::OpenAPI::UnknownTypeError,
                    "IntersectionType must have a concrete member"
            end

            convert_type(non_predicate.first)
          when Literal::Types::ClassType
            convert_class_type(type)
          when Module
            convert_primitive(type)
          else
            raise Literal::OpenAPI::UnknownTypeError, "Cannot convert #{type.inspect} (#{type.class})"
          end
        end

        # Version-specific: override in subclass.
        def convert_nilable(_type)
          raise NotImplementedError, "#{self.class}#convert_nilable"
        end

        # Version-specific: override in subclass.
        def convert_oneof(_types, include_null:)
          raise NotImplementedError, "#{self.class}#convert_oneof"
        end

        def convert_union(type)
          members = type.to_a
          nil_members, non_nil = members.partition(&:nil?)

          if nil_members.any? && non_nil.length == 1
            # Single non-nil member with nil — same semantics as NilableType
            convert_nilable(Literal::Types::NilableType.new(non_nil.first))
          elsif nil_members.any?
            convert_oneof(non_nil, include_null: true)
          else
            convert_oneof(non_nil, include_null: false)
          end
        end

        def convert_ref(type)
          { "$ref" => "#/components/schemas/#{schema_name(type.type)}" }
        end

        def convert_class_type(type)
          # `_Class(X)` — if X is a Serializable, treat it as a ref.
          # Otherwise emit a plain object.
          if type.type.respond_to?(:openapi_schema)
            { "$ref" => "#/components/schemas/#{schema_name(type.type)}" }
          else
            { "type" => "object" }
          end
        end

        def convert_primitive(klass)
          mapped = PRIMITIVE_MAP[klass]
          return mapped.dup if mapped

          # A bare serializer class (not wrapped in _Ref) inlines its schema.
          # Use `_Ref(X)` in a `prop` declaration to emit a `$ref` instead.
          if klass.respond_to?(:openapi_schema)
            inline_schema(klass)
          else
            raise Literal::OpenAPI::UnknownTypeError,
                  "Cannot convert #{klass.inspect} — not in PRIMITIVE_MAP and no openapi_schema method."
          end
        end

        def inline_schema(klass)
          klass.openapi_schema(adapter: self)
        end

        def schema_name(klass)
          name = klass.name
          raise Literal::OpenAPI::Error, "Anonymous class #{klass.inspect} cannot be ref'd" if name.nil?

          name.gsub("::", ".").delete_suffix("Serializer")
        end

        # Detect whether a converted schema is a $ref (pure or wrapped in an
        # anyOf-null). These shapes drop sibling keys in the emitted output
        # because OpenAPI 3.0 forbids siblings on `$ref`.
        def ref_schema?(schema)
          return false unless schema.is_a?(::Hash)
          return true if schema.keys == ["$ref"]

          any_of = schema["anyOf"]
          return false unless any_of.is_a?(::Array)

          any_of.any? { |m| m.is_a?(::Hash) && m.key?("$ref") }
        end

        # Canonical property-key order for emitted schemas. Puts type + content
        # first, with nullable LAST. Any keys not in this list preserve their
        # insertion order immediately before nullable. Keeping this deterministic
        # lets downstream consumers diff schema YAML reliably.
        PROPERTY_KEY_ORDER = %w[
          type format items $ref
          properties additionalProperties required
          description enum
          minimum maximum exclusive_minimum exclusive_maximum multiple_of
          min_length max_length pattern
          min_items max_items unique_items
          min_properties max_properties
          default const examples
          nullable
        ].freeze

        def reorder_property_keys(schema)
          return schema unless schema.is_a?(::Hash)

          result = {}
          PROPERTY_KEY_ORDER.each { |k| result[k] = schema[k] if schema.key?(k) }
          # Preserve any unknown keys in their original position, before nullable.
          schema.each_key do |k|
            next if PROPERTY_KEY_ORDER.include?(k)
            next if result.key?(k)

            result[k] = schema[k]
          end
          result
        end
      end
    end
  end
end
