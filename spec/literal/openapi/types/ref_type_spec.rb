# frozen_string_literal: true

RSpec.describe Literal::OpenAPI::Types::RefType do
  subject(:ref) { described_class.new(klass) }

  let(:klass) do
    Class.new do
      def self.name = "FooBarSerializer"
    end
  end

  describe "#type" do
    subject { ref.type }

    it { is_expected.to eq(klass) }
  end

  describe "#inspect" do
    subject { ref.inspect }

    it { is_expected.to eq("_Ref(FooBarSerializer)") }

    context "with anonymous class" do
      let(:klass) { Class.new }

      it { is_expected.to eq("_Ref(<anonymous>)") }
    end
  end

  describe "#===" do
    subject { ref === value }

    context "when value is an instance of the ref'd class" do
      let(:value) { klass.new }

      it { is_expected.to be(true) }
    end

    context "when value is a subclass instance" do
      let(:value) { Class.new(klass).new }

      it { is_expected.to be(true) }
    end

    context "when value is the class itself (not an instance)" do
      let(:value) { klass }

      it { is_expected.to be(false) }
    end

    context "when value is nil" do
      let(:value) { nil }

      it { is_expected.to be(false) }
    end

    context "when value is a String" do
      let(:value) { "hello" }

      it { is_expected.to be(false) }
    end
  end

  describe "equality" do
    it "equals another RefType with the same class" do
      expect(ref).to eq(described_class.new(klass))
    end

    it "does not equal a RefType with a different class" do
      other = described_class.new(Class.new)
      expect(ref).not_to eq(other)
    end
  end
end
