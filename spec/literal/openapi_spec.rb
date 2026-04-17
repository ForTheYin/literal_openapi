# frozen_string_literal: true

RSpec.describe Literal::Openapi do
  it "has a version number" do
    expect(Literal::Openapi::VERSION).not_to be_nil
  end

  it "defines Error and UnknownTypeError" do
    expect(Literal::Openapi::UnknownTypeError.ancestors).to include(Literal::Openapi::Error)
    expect(Literal::Openapi::Error.ancestors).to include(StandardError)
  end
end
