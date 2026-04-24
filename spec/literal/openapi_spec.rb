# frozen_string_literal: true

RSpec.describe Literal::OpenAPI do
  it "has a version number" do
    expect(Literal::OpenAPI::VERSION).not_to be_nil
  end

  it "defines Error and UnknownTypeError" do
    expect(Literal::OpenAPI::UnknownTypeError.ancestors).to include(Literal::OpenAPI::Error)
    expect(Literal::OpenAPI::Error.ancestors).to include(StandardError)
  end

  describe ".[]" do
    it "returns the 3.0 adapter class for '3.0'" do
      expect(described_class["3.0"]).to eq(Literal::OpenAPI::Adapters::OpenAPI3_0)
    end

    it "returns the 3.1 adapter class for '3.1'" do
      expect(described_class["3.1"]).to eq(Literal::OpenAPI::Adapters::OpenAPI3_1)
    end

    it "accepts numeric-like keys by stringifying" do
      expect(described_class[3.0]).to eq(Literal::OpenAPI::Adapters::OpenAPI3_0)
    end

    it "raises ArgumentError on unknown versions" do
      expect { described_class["2.0"] }.to raise_error(ArgumentError, /Unknown OpenAPI version/)
    end
  end
end
