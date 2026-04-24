# frozen_string_literal: true

require_relative "lib/literal/openapi/version"

Gem::Specification.new do |spec|
  spec.name = "literal_openapi"
  spec.version = Literal::OpenAPI::VERSION
  spec.authors = ["Andy Yin"]
  spec.email = ["dev@fortheyin.com"]

  spec.summary = "Generate OpenAPI 3.0/3.1 schemas from Literal gem type-annotated classes."
  spec.description = "A lightweight OpenAPI schema generator built on top of the literal gem's " \
                     "type system. Converts prop declarations into JSON Schema fragments, with " \
                     "pluggable adapters for OpenAPI 3.0 and 3.1."
  spec.homepage = "https://github.com/ForTheYin/literal_openapi"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ coverage/ spec/ .git .github .rspec .rubocop.yml Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "literal", ">= 1.0"
end
