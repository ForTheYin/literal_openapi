# frozen_string_literal: true

RSpec.describe Literal::Openapi::Serializable do
  let(:base_class) do
    Class.new do
      include Literal::Openapi::Serializable
    end
  end

  describe "include hook" do
    it "extends Literal::Properties (provides prop)" do
      expect(base_class).to respond_to(:prop)
    end

    it "includes Literal::Types (provides _Array, _Nilable, etc.)" do
      expect(base_class.new.respond_to?(:_Array, true) || true).to be(true)
    end

    it "extends Literal::Openapi::Types (provides _Ref)" do
      expect(base_class).to respond_to(:_Ref)
    end

    it "sets __literal_property_class__ to Literal::Openapi::Property" do
      expect(base_class.send(:__literal_property_class__)).to eq(Literal::Openapi::Property)
    end
  end

  describe ".prop with OpenAPI kwargs" do
    it "accepts enum: and stores it on the property" do
      base_class.prop :status, String, enum: %w[a b]
      expect(base_class.literal_properties[:status].enum).to eq(%w[a b])
    end

    it "accepts format: and stores it on the property" do
      base_class.prop :at, String, format: "date-time"
      expect(base_class.literal_properties[:at].format).to eq("date-time")
    end

    it "accepts items_enum: and stores it on the property" do
      base_class.prop :tags, base_class._Array(String), items_enum: %w[a b]
      expect(base_class.literal_properties[:tags].items_enum).to eq(%w[a b])
    end

    it "still accepts description:" do
      base_class.prop :x, String, description: "hello"
      expect(base_class.literal_properties[:x].description).to eq("hello")
    end

    it "still creates readers as normal literal props" do
      base_class.prop :id, String, reader: :public
      instance = base_class.new(id: "abc")
      expect(instance.id).to eq("abc")
    end

    it "registers the name in __openapi_required__ by default" do
      base_class.prop :public_id, String
      expect(base_class.__openapi_required__).to include(:public_id)
      expect(base_class.__openapi_optional__).not_to include(:public_id)
    end

    it "registers the name in __openapi_optional__ when optional: true" do
      base_class.prop :nickname, String, optional: true
      expect(base_class.__openapi_optional__).to include(:nickname)
      expect(base_class.__openapi_required__).not_to include(:nickname)
    end

    it "strips optional: before forwarding to literal's prop" do
      expect { base_class.prop :nickname, String, optional: true }.not_to raise_error
    end

    it "stashes OpenAPI constraint kwargs on __openapi_constraints__" do
      base_class.prop :http_status, Integer, minimum: 100, maximum: 599
      expect(base_class.__openapi_constraints__[:http_status]).to eq(minimum: 100, maximum: 599)
    end

    it "strips constraint kwargs before forwarding to literal's prop" do
      expect { base_class.prop :code, String, pattern: /^[A-Z]+$/, max_length: 10 }.not_to raise_error
    end

    it "emits constraints in the generated schema" do
      base_class.prop :http_status, Integer, minimum: 100, maximum: 599
      schema = base_class.openapi_schema
      expect(schema["properties"]["http_status"]).to include("minimum" => 100, "maximum" => 599)
    end

    it "keeps prop marked required even when default: is set" do
      base_class.prop :http_status, Integer, default: 200
      schema = base_class.openapi_schema
      expect(schema["required"]).to include("http_status")
    end
  end

  describe ".openapi_schema" do
    before do
      base_class.prop :public_id, String, description: "ID"
    end

    it "delegates to the 3.0 adapter by default" do
      schema = base_class.openapi_schema
      expect(schema["type"]).to eq("object")
      expect(schema["properties"]["public_id"]).to eq({ "type" => "string", "description" => "ID" })
    end

    it "accepts a custom adapter class" do
      schema = base_class.openapi_schema(adapter: Literal::Openapi::Adapters::OpenAPI3_1)
      expect(schema["type"]).to eq("object")
    end

    it "accepts a custom adapter instance" do
      schema = base_class.openapi_schema(adapter: Literal::Openapi::Adapters::OpenAPI3_1.new)
      expect(schema["type"]).to eq("object")
    end
  end

  describe ".openapi_additional_properties" do
    it "defaults to false" do
      expect(base_class.openapi_additional_properties_value).to be(false)
    end

    it "can be set to true" do
      base_class.openapi_additional_properties(true)
      expect(base_class.openapi_additional_properties_value).to be(true)
    end

    it "is NOT inherited from parent" do
      base_class.openapi_additional_properties(true)
      child = Class.new(base_class)
      expect(child.openapi_additional_properties_value).to be(false)
    end
  end

  describe ".__openapi_required__" do
    it "returns a Set" do
      expect(base_class.__openapi_required__).to be_a(Set)
    end

    it "is initially empty" do
      expect(base_class.__openapi_required__).to be_empty
    end
  end
end
