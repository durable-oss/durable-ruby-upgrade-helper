# frozen_string_literal: true

require_relative "lib/durable_ruby_upgrade_helper/version"

Gem::Specification.new do |spec|
  spec.name = "durable-ruby-upgrade-helper"
  spec.version = DurableRubyUpgradeHelper::VERSION
  spec.authors = ["Durable Programming, LLC"]
  spec.email = ["commercial@durableprogramming.com"]

  spec.summary = "Find and fix code that newer Ruby, Rails, or gem versions deprecate or remove"
  spec.description = <<~DESC
    Scans Ruby and Rails projects for code that newer releases of Ruby, Rails,
    or other gems deprecated or removed (File.exists?, taint, before_filter,
    render text:, update_attributes, positional serialize arguments, renamed
    configuration, and more), judged against the versions in Gemfile.lock or a
    --target, and rewrites the ones that have a mechanical fix. Built on Prism;
    it never loads the application or the gems it checks.
  DESC
  spec.homepage = "https://github.com/durable-oss/durable-ruby-upgrade-helper"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["documentation_uri"] = "https://rubydoc.info/gems/durable-ruby-upgrade-helper"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "exe/*", "LICENSE.txt", "README.md", "CHANGELOG.md"]
  spec.bindir = "exe"
  spec.executables = ["ruby-upgrade-helper"]
  spec.require_paths = ["lib"]

  spec.add_dependency "durable-ruby-code-edit", "~> 0.5"
  # Tested in CI against the oldest and newest versions in this range.
  spec.add_dependency "prism", ">= 1.0", "< 3"
end
