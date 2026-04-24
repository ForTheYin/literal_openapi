# frozen_string_literal: true

# Type DSL extensions added on top of Literal::Types.
# Extended into Serializable classes so `_Ref(...)` is available alongside
# `_Array`, `_Nilable`, `_Boolean`, etc.
module Literal
  module OpenAPI
    module Types
      def _Ref(klass)
        Literal::OpenAPI::Types::RefType.new(klass)
      end

      def _Ref?(klass)
        Literal::Types::NilableType.new(_Ref(klass))
      end
    end
  end
end
