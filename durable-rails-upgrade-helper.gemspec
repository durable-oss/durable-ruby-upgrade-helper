# frozen_string_literal: true

require_relative "lib/durable_rails_upgrade_helper/version"

Gem::Specification.new do |spec|
  spec.name = "durable-rails-upgrade-helper"
  spec.version = DurableRailsUpgradeHelper::VERSION
  spec.authors = ["Durable Programming, LLC"]
  spec.email = ["commercial@durableprogramming.com"]

  spec.summary = "Find and fix code that newer Rails versions deprecate or remove"
  spec.description = <<~DESC
    Scans a Rails application for code patterns that Rails deprecated or removed
    between 4.0 and 8.0 (filters, render text:, update_attributes, keyword enums,
    positional serialize arguments, renamed configuration, and more) and rewrites
    the ones that have a mechanical fix. Built on Prism; no Rails dependency.
  DESC
  spec.homepage = "https://github.com/durable-oss/durable-rails-upgrade-helper"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "exe/*", "LICENSE.txt", "README.md", "CHANGELOG.md"]
  spec.bindir = "exe"
  spec.executables = ["rails-upgrade-helper"]
  spec.require_paths = ["lib"]

  spec.add_dependency "prism", ">= 1.0"
end
