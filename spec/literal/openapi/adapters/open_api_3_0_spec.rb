# frozen_string_literal: true

RSpec.describe Literal::Openapi::Adapters::OpenAPI3_0 do
  subject(:adapter) { described_class.new }

  let(:serializer) do
    Class.new do
      include Literal::Openapi::Serializable
      def self.name = "FooSerializer"
    end
  end

  describe "#convert_type" do
    subject { adapter.convert_type(type) }

    context "with String" do
      let(:type) { String }

      it { is_expected.to eq({ "type" => "string" }) }
    end

    context "with Integer" do
      let(:type) { Integer }

      it { is_expected.to eq({ "type" => "integer" }) }
    end

    context "with Float" do
      let(:type) { Float }

      it { is_expected.to eq({ "type" => "number" }) }
    end

    context "with Date" do
      let(:type) { Date }

      it { is_expected.to eq({ "type" => "string", "format" => "date" }) }
    end

    context "with Time" do
      let(:type) { Time }

      it { is_expected.to eq({ "type" => "string", "format" => "date-time" }) }
    end

    context "with DateTime" do
      let(:type) { DateTime }

      it { is_expected.to eq({ "type" => "string", "format" => "date-time" }) }
    end

    context "with _Boolean" do
      let(:type) { serializer._Boolean }

      it { is_expected.to eq({ "type" => "boolean" }) }
    end

    context "with _Any" do
      let(:type) { serializer._Any }

      it { is_expected.to eq({}) }
    end

    context "with _String? (NilableType wrapping String)" do
      let(:type) { serializer._Nilable(String) }

      it { is_expected.to eq({ "type" => "string", "nullable" => true }) }
    end

    context "with _Array(String)" do
      let(:type) { serializer._Array(String) }

      it { is_expected.to eq({ "type" => "array", "items" => { "type" => "string" } }) }
    end

    context "with _Array(_Nilable(String))" do
      let(:type) { serializer._Array(serializer._Nilable(String)) }

      it do
        expect(subject).to eq({
                                "type" => "array",
                                "items" => { "type" => "string", "nullable" => true }
                              })
      end
    end

    context "with _Hash(String, Integer)" do
      let(:type) { serializer._Hash(String, Integer) }

      it { is_expected.to eq({ "type" => "object", "additionalProperties" => { "type" => "integer" } }) }
    end

    context "with _Ref(AccountSerializer)" do
      let(:account_serializer) do
        Class.new do
          include Literal::Openapi::Serializable
          def self.name = "Bank::AccountSerializer"
        end
      end
      let(:type) { serializer._Ref(account_serializer) }

      it { is_expected.to eq({ "$ref" => "#/components/schemas/Bank.Account" }) }
    end

    context "with _Array(_Ref(X))" do
      let(:account_serializer) do
        Class.new do
          include Literal::Openapi::Serializable
          def self.name = "AccountSerializer"
        end
      end
      let(:type) { serializer._Array(serializer._Ref(account_serializer)) }

      it do
        expect(subject).to eq({
                                "type" => "array",
                                "items" => { "$ref" => "#/components/schemas/Account" }
                              })
      end
    end

    context "with an unknown class" do
      let(:type) { Class.new }

      it "raises UnknownTypeError" do
        expect { subject }.to raise_error(Literal::Openapi::UnknownTypeError, /not in PRIMITIVE_MAP/)
      end
    end
  end

  describe "#build_schema" do
    subject(:schema) { adapter.build_schema(serializer) }

    context "with a simple serializer" do
      before do
        serializer.prop :public_id, String, description: "ID"
        serializer.prop :status, String, enum: %w[a b], description: "Status"
        serializer.prop :email, serializer._Nilable(String), description: "Email"
      end

      it "includes properties with descriptions" do
        expect(schema["properties"]["public_id"]).to eq({ "type" => "string", "description" => "ID" })
      end

      it "includes enum on status" do
        expect(schema["properties"]["status"]["enum"]).to eq(%w[a b])
      end

      it "marks nilable props with nullable: true" do
        expect(schema["properties"]["email"]["nullable"]).to be(true)
      end

      it "sets additionalProperties to false by default" do
        expect(schema["additionalProperties"]).to be(false)
      end

      it "puts non-nilable props in required" do
        expect(schema["required"]).to include("public_id", "status")
      end

      it "excludes nilable props from required" do
        expect(schema["required"]).not_to include("email")
      end
    end

    context "when __openapi_required__ contains a prop" do
      before do
        serializer.prop :email, serializer._Nilable(String)
        serializer.__openapi_required__ << :email
      end

      it "adds it to required regardless of nilability" do
        expect(schema["required"]).to include("email")
      end
    end

    context "with openapi_additional_properties(true)" do
      before do
        serializer.prop :id, String
        serializer.openapi_additional_properties(true)
      end

      it "sets additionalProperties: true" do
        expect(schema["additionalProperties"]).to be(true)
      end
    end

    context "with inheritance" do
      let(:child) do
        parent = serializer
        Class.new(parent) do
          def self.name = "ChildSerializer"
          prop :extra, Integer
        end
      end

      before do
        serializer.prop :base_id, String
      end

      it "inherits parent props" do
        schema = adapter.build_schema(child)
        expect(schema["properties"].keys).to contain_exactly("base_id", "extra")
      end
    end

    context "with items_enum on array prop" do
      before do
        serializer.prop :tags, serializer._Array(String), items_enum: %w[red blue]
      end

      it "merges enum into items" do
        expect(schema["properties"]["tags"]["items"]).to eq({ "type" => "string", "enum" => %w[red blue] })
      end
    end
  end

  describe "#schema_name" do
    it "strips Serializer suffix" do
      klass = Class.new { def self.name = "Bank::ConnectionSerializer" }
      expect(adapter.schema_name(klass)).to eq("Bank.Connection")
    end

    it "handles namespaced classes" do
      klass = Class.new { def self.name = "Foo::Bar::Baz" }
      expect(adapter.schema_name(klass)).to eq("Foo.Bar.Baz")
    end

    it "raises for anonymous classes" do
      klass = Class.new { def self.name = nil }
      expect { adapter.schema_name(klass) }.to raise_error(Literal::Openapi::Error, /Anonymous/)
    end
  end
end
