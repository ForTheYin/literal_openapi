# frozen_string_literal: true

require "rake"
require "fileutils"
require "tmpdir"

# Exercise the `openapi:swagger_routes:install` rake task end-to-end. The
# task depends on Rails.root, so we stub a lightweight Rails double for the
# duration of the example. The `rswag:specs:swaggerize` dependency isn't
# required for the install task.
RSpec.describe "openapi:swagger_routes:install (rake task)" do
  let(:tmp_root) { Pathname.new(Dir.mktmpdir) }
  let(:dest) { tmp_root.join("spec/support/swagger.rb") }
  let(:template_path) do
    File.expand_path(
      "../../../../lib/literal/openapi/templates/swagger_config.rb.tt", __dir__
    )
  end

  before do
    rails_double = Class.new do
      attr_accessor :root_path

      def root = root_path
    end.new
    rails_double.root_path = tmp_root
    stub_const("Rails", rails_double)

    # Load the rake file into a fresh Rake application so task definitions
    # don't bleed between examples.
    @rake = Rake::Application.new
    Rake.application = @rake
    # The install task calls `task install: :environment`, so register a
    # no-op environment task to satisfy the dependency.
    Rake::Task.define_task(:environment)
    load File.expand_path(
      "../../../../lib/tasks/literal_openapi/swagger_routes.rake", __dir__
    )
  end

  after do
    Rake.application = Rake::Application.new
    FileUtils.remove_entry(tmp_root)
  end

  def invoke
    @rake["openapi:swagger_routes:install"].invoke
  end

  it "creates spec/support/swagger.rb with the template contents" do
    expect { invoke }.to output(%r{Created spec/support/swagger\.rb}).to_stdout

    expect(dest).to exist
    expect(dest.read).to eq(File.read(template_path))
  end

  it "prints the require instruction for swagger_helper" do
    expect { invoke }.to output(%r{require_relative "support/swagger"}).to_stdout
  end

  it "aborts when the destination already exists" do
    FileUtils.mkdir_p(dest.dirname)
    dest.write("# pre-existing")

    expect { invoke }.to raise_error(SystemExit)
    expect(dest.read).to eq("# pre-existing") # untouched
  end

  it "aborts when the destination is a symlink (refuses to follow)" do
    FileUtils.mkdir_p(dest.dirname)
    target = tmp_root.join("victim.txt")
    target.write("sensitive")
    File.symlink(target.to_s, dest.to_s)

    expect { invoke }.to raise_error(SystemExit)
    expect(target.read).to eq("sensitive") # target untouched
  end
end
