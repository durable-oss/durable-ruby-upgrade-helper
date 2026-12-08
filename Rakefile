# frozen_string_literal: true

require "bundler/gem_tasks"
require "minitest/test_task"

Minitest::TestTask.create do |t|
  t.libs << "test"
  t.test_globs = FileList["test/**/*_test.rb"]
  t.framework = %(require "test_helper")
  t.warning = false
end

namespace :rules do
  desc "Write docs/RULES.md from the rule metadata"
  task :doc do
    require_relative "lib/durable_rails_upgrade_helper"
    File.write("docs/RULES.md", DurableRailsUpgradeHelper::RulesDoc.render)
    puts "wrote docs/RULES.md"
  end
end

task default: :test
