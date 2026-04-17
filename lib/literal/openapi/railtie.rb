# frozen_string_literal: true

# Rails integration: autoloads the `literal_openapi:schema` rake task when
# the host app boots.
module Literal
  module Openapi
    class Railtie < ::Rails::Railtie
      rake_tasks do
        Dir[File.expand_path("../../tasks/**/*.rake", __dir__)].each { |f| load f }
      end
    end
  end
end
