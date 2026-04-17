# frozen_string_literal: true

RSpec.describe Literal::Openapi::Adapters::OpenAPI3_1 do
  subject(:adapter) { described_class.new }

  let(:serializer) do
    Class.new do
      include Literal::Openapi::Serializable
      def self.name = "FooSerializer"
    end
  end

  describe "#convert_type" do
    subject { adapter.convert_type(type) }

    context "with NilableType wrapping String" do
      let(:type) { serializer._Nilable(String) }

      it "emits type: [string, null] instead of nullable: true" do
        expect(subject).to eq({ "type" => %w[string null] })
      end
    end

    context "with NilableType wrapping Array" do
      let(:type) { serializer._Nilable(serializer._Array(String)) }

      it "emits type: [array, null]" do
        expect(subject).to eq({
                                "type" => %w[array null],
                                "items" => { "type" => "string" }
                              })
      end
    end

    context "with NilableType wrapping a RefType" do
      let(:account_serializer) do
        Class.new do
          include Literal::Openapi::Serializable
          def self.name = "AccountSerializer"
        end
      end
      let(:type) { serializer._Nilable(serializer._Ref(account_serializer)) }

      it "emits oneOf with { type: null } since the base has no `type` key" do
        expect(subject).to eq({
                                "oneOf" => [
                                  { "$ref" => "#/components/schemas/Account" },
                                  { "type" => "null" }
                                ]
                              })
      end
    end

    context "with non-nilable primitives" do
      let(:type) { String }

      it "behaves same as 3.0" do
        expect(subject).to eq({ "type" => "string" })
      end
    end
  end
end
