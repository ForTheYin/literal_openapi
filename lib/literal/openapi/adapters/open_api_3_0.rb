# frozen_string_literal: true

# OpenAPI 3.0 adapter: nilable types emit `nullable: true` on the base schema.
module Literal
  module Openapi
    module Adapters
      class OpenAPI3_0 < Literal::Openapi::Adapters::BaseAdapter
        def convert_nilable(type)
          inner = convert_type(type.type)
          # A bare `$ref` with `nullable: true` is invalid OpenAPI 3.0 (the nullable
          # is ignored because siblings to $ref are disallowed). Easy_talk works
          # around this by emitting an `anyOf` with a null branch. Mirror that for
          # parity.
          if inner.is_a?(::Hash) && inner.keys == ["$ref"]
            { "anyOf" => [inner, { "type" => "null" }] }
          else
            inner.merge("nullable" => true)
          end
        end

        def convert_oneof(types, include_null:)
          result = { "oneOf" => types.map { |t| convert_type(t) } }
          result["oneOf"] << { "nullable" => true } if include_null
          result
        end
      end
    end
  end
end
