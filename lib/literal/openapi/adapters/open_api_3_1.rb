# frozen_string_literal: true

# OpenAPI 3.1 adapter: nilable types emit `type: [base_type, "null"]` instead
# of the 3.0 `nullable: true` keyword (which was removed in 3.1).
#
# This is a skeleton. Full 3.1 support (const, $defs, JSON Schema superset)
# is deferred.
module Literal
  module Openapi
    module Adapters
      class OpenAPI3_1 < Literal::Openapi::Adapters::OpenAPI3_0
        def convert_nilable(type)
          base = convert_type(type.type)
          base_type = base["type"]

          if base_type.is_a?(::String)
            base.merge("type" => [base_type, "null"])
          else
            { "oneOf" => [base, { "type" => "null" }] }
          end
        end

        def convert_oneof(types, include_null:)
          result = { "oneOf" => types.map { |t| convert_type(t) } }
          result["oneOf"] << { "type" => "null" } if include_null
          result
        end
      end
    end
  end
end
