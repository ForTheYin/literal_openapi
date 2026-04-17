# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in crimp.gemspec
gemspec

gem "rake", "~> 13.0"

group :development, :test do
  gem "irb"

  # Load environment variables from .env [https://github.com/bkeepers/dotenv]
  gem "dotenv"

  # RSpec [https://github.com/rspec/rspec]
  gem "rspec", "~> 3.0"

  # Test Coverage [https://github.com/simplecov-ruby/simplecov]
  gem "simplecov", require: false
  gem "simplecov-cobertura", require: false

  # Ruby static code analyzer and formatter [https://docs.rubocop.org/rubocop]
  gem "rubocop", require: false
  gem "rubocop-capybara", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rake", require: false
  gem "rubocop-rspec", require: false
end
