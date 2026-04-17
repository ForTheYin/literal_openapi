# frozen_string_literal: true

# Mixin that turns a class into an OpenAPI-documentable serializer.
#
#   class ConnectionSerializer
#     include Literal::Openapi::Serializable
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
# 1. Extends Literal::Properties (gives the `prop` DSL)
# 2. Includes Literal::Types (gives _Array, _Nilable, _Boolean, etc.)
# 3. Extends Literal::Openapi::Types (gives _Ref)
# 4. Overrides `prop` to accept enum:/format:/items_enum: without patching
#    literal (strips the extras, calls super, then tags the created property).
# 5. Exposes .openapi_schema(adapter:) for schema generation.
module Literal
  module Openapi
    module Serializable
      def self.included(base)
        base.extend(Literal::Properties)
        base.include(Literal::Types)
        base.extend(Literal::Openapi::Types)
        base.extend(ClassMethods)
      end

      module ClassMethods
        # OpenAPI-specific kwargs that `prop` should accept. Extracted before
        # forwarding to Literal::Properties#prop.
        OPENAPI_PROP_KWARGS = %i[enum format items_enum].freeze

        def __literal_property_class__
          Literal::Openapi::Property
        end

        # Per-class set of property names that should appear in `required`
        # regardless of nilability. Populated by the EasyTalk compat shim to
        # mirror easy_talk's "everything declared is required" behavior.
        def __openapi_required__
          @__openapi_required__ ||= ::Set.new
        end

        # Per-class set of property names that should NOT appear in `required`
        # even if nilable/required-by-default. Populated by the shim when a
        # property is declared with `optional: true`.
        def __openapi_optional__
          @__openapi_optional__ ||= ::Set.new
        end

        # Per-class map of property-name → extra schema constraints (minimum,
        # maximum, pattern, etc.). Populated by the EasyTalk compat shim and
        # merged into the property schema at build time.
        def __openapi_constraints__
          @__openapi_constraints__ ||= {}
        end

        # Schema-level description (easy_talk `description "..."` in define_schema
        # block). Populated by the shim, emitted at build time.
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

        def openapi_schema(adapter: Literal::Openapi::OpenAPI["3.0"])
          instance = adapter.is_a?(Class) ? adapter.new : adapter
          instance.build_schema(self)
        end

        # Override Literal::Properties#prop to accept enum:, format:, items_enum:.
        # Strips those kwargs, forwards the rest to super (which creates a
        # Literal::Openapi::Property via __literal_property_class__), then tags
        # the created property with the OpenAPI extras.
        def prop(name, type, kind = :keyword, **kwargs, &coercion)
          enum = kwargs.delete(:enum)
          format = kwargs.delete(:format)
          items_enum = kwargs.delete(:items_enum)

          effective_type =
            if enum
              enum_values = enum.freeze
              predicate = Literal::Types::PredicateType.new(
                message: "enum(#{enum_values.inspect})",
                block: ->(v) { enum_values.include?(v) }
              )
              Literal::Types::IntersectionType.new([type, predicate])
            else
              type
            end

          super(name, effective_type, kind, **kwargs, &coercion)

          property = literal_properties[name]
          property.instance_variable_set(:@enum, enum) if enum
          property.instance_variable_set(:@format, format) if format
          property.instance_variable_set(:@items_enum, items_enum) if items_enum

          name
        end
      end
    end
  end
end
