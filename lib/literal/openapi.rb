# frozen_string_literal: true

require "literal"
require "set"

require_relative "openapi/version"

module Literal
  # Top-level namespace for the literal_openapi gem. Also acts as the
  # adapter selector:
  #
  #   Literal::OpenAPI["3.0"] # => Literal::OpenAPI::Adapters::OpenAPI3_0
  #   Literal::OpenAPI["3.1"] # => Literal::OpenAPI::Adapters::OpenAPI3_1
  #
  # Strings are used as keys to avoid Float precision surprises
  # (e.g. Float("3.10") == 3.1).
  module OpenAPI
    class Error < StandardError; end
    class UnknownTypeError < Error; end

    module Types; end
    module Adapters; end

    class << self
      def [](version)
        key = version.to_s
        version_map.fetch(key) do
          raise ArgumentError,
                "Unknown OpenAPI version #{version.inspect}. Supported: #{version_map.keys.join(", ")}"
        end
      end

      private

      def version_map
        @version_map ||= {
          "3.0" => Literal::OpenAPI::Adapters::OpenAPI3_0,
          "3.1" => Literal::OpenAPI::Adapters::OpenAPI3_1
        }.freeze
      end
    end
  end
end

require_relative "openapi/types/ref_type"
require_relative "openapi/types"
require_relative "openapi/property"
require_relative "openapi/adapters/base_adapter"
require_relative "openapi/adapters/open_api_3_0"
require_relative "openapi/adapters/open_api_3_1"
require_relative "openapi/serializable"
require_relative "openapi/railtie" if defined?(Rails)
