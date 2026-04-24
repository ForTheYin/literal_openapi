# frozen_string_literal: true

RSpec.describe Literal::OpenAPI::Property do
  let(:serializer_class) do
    Class.new do
      include Literal::OpenAPI::Serializable
    end
  end

  describe "#enum" do
    subject { serializer_class.literal_properties[:status].enum }

    before do
      serializer_class.prop :status, String, enum: %w[a b c]
    end

    it { is_expected.to eq(%w[a b c]) }
  end

  describe "#format" do
    subject { serializer_class.literal_properties[:created_at].format }

    before do
      serializer_class.prop :created_at, String, format: "date-time"
    end

    it { is_expected.to eq("date-time") }
  end

  describe "#items_enum" do
    subject { serializer_class.literal_properties[:tags].items_enum }

    before do
      serializer_class.prop :tags, serializer_class._Array(String), items_enum: %w[red green blue]
    end

    it { is_expected.to eq(%w[red green blue]) }
  end

  describe "readers when nil" do
    before do
      serializer_class.prop :plain, String
    end

    let(:prop) { serializer_class.literal_properties[:plain] }

    it "returns nil for enum/format/items_enum when not set" do
      expect(prop.enum).to be_nil
      expect(prop.format).to be_nil
      expect(prop.items_enum).to be_nil
    end
  end

  describe "enum runtime validation" do
    before do
      serializer_class.prop :status, String, enum: %w[a b], reader: :public
    end

    it "accepts allowed values" do
      expect { serializer_class.new(status: "a") }.not_to raise_error
    end

    it "rejects disallowed values" do
      expect { serializer_class.new(status: "z") }.to raise_error(Literal::TypeError)
    end
  end
end
