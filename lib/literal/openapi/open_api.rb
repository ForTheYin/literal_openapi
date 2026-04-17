# frozen_string_literal: true

# Version accessor: returns the adapter class for a given OpenAPI version.
#
#   Literal::Openapi::OpenAPI["3.0"] # => Adapters::OpenAPI3_0
#   Literal::Openapi::OpenAPI["3.1"] # => Adapters::OpenAPI3_1
#
# Strings are used as keys to avoid Float precision surprises (e.g. Float(3.10) == 3.1).
module Literal
  module Openapi
    module OpenAPI
      VERSION_MAP = {
        "3.0" => Literal::Openapi::Adapters::OpenAPI3_0,
        "3.1" => Literal::Openapi::Adapters::OpenAPI3_1
      }.freeze

      def self.[](version)
        key = version.to_s
        VERSION_MAP.fetch(key) do
          raise ArgumentError,
                "Unknown OpenAPI version #{version.inspect}. Supported: #{VERSION_MAP.keys.join(", ")}"
        end
      end
    end
  end
end
