# frozen_string_literal: true

# A property enriched with OpenAPI-specific metadata.
#
# The `enum`, `format`, and `items_enum` attributes are set by
# Literal::Openapi::Serializable#prop via instance_variable_set after the
# property is created. The base Literal::Property constructor is unchanged.
module Literal
  module Openapi
    class Property < Literal::Property
      attr_reader :enum, :format, :items_enum
    end
  end
end
