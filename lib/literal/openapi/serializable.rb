# frozen_string_literal: true

# Mixin that turns a class into an OpenAPI-documentable serializer.
#
#   class ConnectionSerializer
#     include Literal::OpenAPI::Serializable
#
#     prop :public_id, String, description: "The public ID."
#     prop :status, String, enum: %w[ok error], description: "Status."
#     prop :email, _String?, description: "Optional email."
#   end
#
#   ConnectionSerializer.openapi_schema
#   # => { "type" => "object", "properties" => { ... }, ... }
#
# The mixin:
# 1. Extends Literal::Properties (gives the `prop` DSL).
# 2. Includes Literal::Types (gives _Array, _Nilable, _Boolean, etc.).
# 3. Extends Literal::OpenAPI::Types (gives _Ref).
# 4. Overrides `prop` to accept OpenAPI-specific kwargs (`enum:`, `format:`,
#    `items_enum:`, `optional:`, and standard OpenAPI schema constraints
#    like `minimum:`, `pattern:`, etc.) — strips them before forwarding to
#    literal, then tags the created property with the OpenAPI extras and
#    registers it in the required/optional/constraints sets.
# 5. Exposes `.openapi_schema(adapter:)` for schema generation.
module Literal
  module OpenAPI
    module Serializable
      def self.included(base)
        base.extend(Literal::Properties)
        base.include(Literal::Types)
        base.extend(Literal::OpenAPI::Types)
        base.extend(ClassMethods)
      end

      module ClassMethods
        # OpenAPI-specific kwargs that `prop` should accept. Extracted before
        # forwarding to Literal::Properties#prop.
        OPENAPI_PROP_KWARGS = %i[enum format items_enum].freeze

        # Schema constraints that map directly to OpenAPI keywords. Stripped
        # from `prop` kwargs, stashed on the class, and merged into the
        # property schema at build time.
        OPENAPI_CONSTRAINT_KWARGS = %i[
          minimum maximum exclusive_minimum exclusive_maximum multiple_of
          min_length max_length pattern
          min_items max_items unique_items
          min_properties max_properties
          const examples
        ].freeze

        def __literal_property_class__
          Literal::OpenAPI::Property
        end

        # Per-class set of property names that should appear in `required`.
        # Populated automatically by `prop` unless `optional: true` was passed —
        # every declared prop is required by default.
        def __openapi_required__
          @__openapi_required__ ||= ::Set.new
        end

        # Per-class set of property names declared with `optional: true`.
        # These are omitted from the emitted `required` list regardless of
        # runtime nilability or defaults.
        def __openapi_optional__
          @__openapi_optional__ ||= ::Set.new
        end

        # Per-class map of property-name → extra schema constraints (minimum,
        # maximum, pattern, etc.). Populated by `prop` when constraint kwargs
        # are passed, and merged into the property schema at build time.
        def __openapi_constraints__
          @__openapi_constraints__ ||= {}
        end

        # Schema-level description for the class. Emitted at the top level of
        # the generated object schema. Call with no args to read.
        def openapi_description(value = nil)
          @openapi_description = value unless value.nil?
          @openapi_description if instance_variable_defined?(:@openapi_description)
        end

        # Opt out of `additionalProperties: false` for this class.
        # NOT inherited — each class explicitly sets it.
        def openapi_additional_properties(value)
          @openapi_additional_properties = value
        end

        def openapi_additional_properties_value
          return @openapi_additional_properties if instance_variable_defined?(:@openapi_additional_properties)

          false
        end

        def openapi_schema(adapter: Literal::OpenAPI["3.0"])
          instance = adapter.is_a?(Class) ? adapter.new : adapter
          instance.build_schema(self)
        end

        # Override Literal::Properties#prop to accept OpenAPI-specific kwargs
        # (enum, format, items_enum, optional, schema constraints). Strips
        # those kwargs, forwards the rest to super (which creates a
        # Literal::OpenAPI::Property via __literal_property_class__), then
        # tags the created property with the OpenAPI extras and registers
        # the name in the required/optional/constraints sets.
        # rubocop:disable Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
        def prop(name, type, kind = :keyword, **kwargs, &coercion)
          optional = kwargs.delete(:optional)
          enum = kwargs.delete(:enum)
          format = kwargs.delete(:format)
          items_enum = kwargs.delete(:items_enum)
          constraints = OPENAPI_CONSTRAINT_KWARGS.each_with_object({}) do |k, h|
            h[k] = kwargs.delete(k) if kwargs.key?(k)
          end

          effective_type =
            if enum
              enum_values = enum.freeze
              predicate = Literal::Types::PredicateType.new(
                message: "enum(#{enum_values.inspect})",
                block: ->(v) { enum_values.include?(v) }
              )
              # When the declared type is nilable, apply the enum predicate only
              # to the non-nil inner type so that nil stays acceptable. Otherwise
              # `_Nilable(String) & enum(...)` would reject nil (predicate fails
              # because nil isn't in the enum), which contradicts the nilability.
              if type.is_a?(Literal::Types::NilableType)
                Literal::Types::NilableType.new(
                  Literal::Types::IntersectionType.new([type.type, predicate])
                )
              else
                Literal::Types::IntersectionType.new([type, predicate])
              end
            else
              type
            end

          super(name, effective_type, kind, **kwargs, &coercion)

          property = literal_properties[name]
          property.instance_variable_set(:@enum, enum) if enum
          property.instance_variable_set(:@format, format) if format
          property.instance_variable_set(:@items_enum, items_enum) if items_enum

          if optional
            __openapi_optional__ << name
          else
            __openapi_required__ << name
          end
          __openapi_constraints__[name] = constraints if constraints.any?

          name
        end
        # rubocop:enable Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
      end
    end
  end
end
