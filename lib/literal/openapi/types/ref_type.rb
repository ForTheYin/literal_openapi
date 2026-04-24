# frozen_string_literal: true

# A reference to another Literal::OpenAPI::Serializable class.
#
# Runtime: validates via `@type === value` (i.e. value.is_a?(@type)).
# Schema generation: adapters read #type and emit a `$ref` to its schema.
#
# Usage inside a Serializable class:
#   prop :accounts, _Array(_Ref(Bank::AccountSerializer))
module Literal
  module OpenAPI
    module Types
      class RefType
        include Literal::Type

        def initialize(type)
          @type = type
          freeze
        end

        attr_reader :type

        def inspect
          "_Ref(#{@type.name || "<anonymous>"})"
        end

        def ==(other)
          other.is_a?(Literal::OpenAPI::Types::RefType) && other.type == @type
        end

        alias eql? ==

        def hash
          [self.class, @type].hash
        end

        # NOTE: do NOT rewrite to `delegate :===, to: :@type` — the gem has no
        # ActiveSupport dependency, so `delegate` is unavailable.
        def ===(other)
          @type === other # rubocop:disable Style/CaseEquality
        end

        freeze
      end
    end
  end
end
