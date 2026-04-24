# frozen_string_literal: true

# OpenAPI 3.0 adapter: nilable types emit `nullable: true` on the base schema.
module Literal
  module OpenAPI
    module Adapters
      class OpenAPI3_0 < Literal::OpenAPI::Adapters::BaseAdapter
        def convert_nilable(type)
          inner = convert_type(type.type)
          # OpenAPI 3.0 disallows siblings to `$ref`, so `nullable: true` on a
          # ref is ignored. Emit an `anyOf` with a null branch instead.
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
