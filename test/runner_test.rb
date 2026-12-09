# frozen_string_literal: true

class RunnerTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_fix_levels
    assert_raises(ArgumentError) { Runner.new(paths: [], config: Config.new, fix: true) }
    source = "File.exists?(\"x\")\nuser.trust\n"
    counts = %i[none safe unsafe].map do |level|
      result = Runner.new(paths: [], config: Config.new, fix: level).process_source(source, path: "app/x.rb")
      result.offenses.count { |o| result.corrected?(o) }
    end
    assert_equal [0, 1, 2], counts
  end

  def test_runner_writes_nothing_until_asked
    Dir.mktmpdir do |dir|
      File.write("#{dir}/a.rb", "File.exists?(\"x\")\n")
      report = Runner.new(paths: [dir], root: dir, config: Config.new, fix: :safe).run
      assert_equal "File.exists?(\"x\")\n", File.read("#{dir}/a.rb")
      assert_equal ["#{dir}/a.rb"], Writer.write(report)
      assert_equal "File.exist?(\"x\")\n", File.read("#{dir}/a.rb")
    end
  end

  def test_scans_builder_views_and_fixture_erb
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(["#{dir}/app/views/posts", "#{dir}/test/fixtures", "#{dir}/config"])
      File.write("#{dir}/app/views/posts/feed.rss.builder", "xml.title @title\nxml.ok File.exists?(path)\n")
      File.write("#{dir}/test/fixtures/posts.yml", "one:\n  author_id: <%= Fixtures.identify(:editor) %>\n")
      File.write("#{dir}/config/settings.yml", "a: <%= File.exists?(x) %>\n")
      report = Runner.new(paths: [dir], root: dir, config: Config.new, fix: :safe).run
      fixed = report.files.to_h { |f| [f.path.delete_prefix("#{dir}/"), f.corrected_source] }
      assert_equal ["app/views/posts/feed.rss.builder", "test/fixtures/posts.yml"], fixed.keys.sort
      assert_equal "xml.title @title\nxml.ok File.exist?(path)\n", fixed["app/views/posts/feed.rss.builder"]
      assert_equal "one:\n  author_id: <%= ActiveRecord::FixtureSet.identify(:editor) %>\n",
                   fixed["test/fixtures/posts.yml"]
    end
  end

  def test_target_filters_rules
    ids = Runner.new(paths: [], config: Config.new, target: "rails=5.0").rules.map(&:rule_id)
    assert_includes ids, "ActionController/FilterToAction"
    refute_includes ids, "ActiveRecord/EnumKeywordArguments"
  end

  def test_invalid_target
    assert_raises(ConfigurationError) { Runner.new(paths: [], config: Config.new, target: "banana") }
  end

  def test_syntax_errors_are_reported_not_raised
    result = runner("UpdateAttributes").process_source("def (\n")
    assert_match(/syntax error/, result.error)
  end

  def test_target_and_from_apply_per_subject
    source = "before_filter :x\nFile.exists?(y)\n"
    only = %w[FilterToAction FileExists]
    ids = lambda do |**options|
      Runner.new(paths: [], only: only, config: Config.new, **options).process_source(source).offenses.map(&:rule_id)
    end
    assert_equal ["ActionController/FilterToAction", "Ruby/FileExists"], ids.call
    assert_equal ["ActionController/FilterToAction"], ids.call(target: "ruby=3.1")
    assert_equal ["Ruby/FileExists"], ids.call(from: "rails=5.1")
    assert_equal ["Ruby/FileExists"], ids.call(target: "rails=4.2,ruby=3.4")
  end

  def test_rules_for_gems_missing_from_gemfile_lock_are_skipped
    gem_rule = Class.new(Rule) do
      rule_id "Devise/Example"
      subject "devise"
      deprecated "4.0"
      summary "x"
    end
    registry = Registry.default.dup
    registry.register(gem_rule)
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    rails (7.1.0)\n")
      ids = Runner.new(paths: [], root: dir, config: Config.new, registry: registry).rules.map(&:rule_id)
      refute_includes ids, "Devise/Example"
      assert_includes ids, "Ruby/FileExists"
      assert_includes ids, "ActionController/FilterToAction"
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    devise (4.9.3)\n")
      ids = Runner.new(paths: [], root: dir, config: Config.new, registry: registry).rules.map(&:rule_id)
      assert_includes ids, "Devise/Example"
      refute_includes ids, "ActionController/FilterToAction"
    end
    assert_nil Registry.default["Devise/Example"]
  end

  def test_invalid_utf8_files_are_skipped
    Dir.mktmpdir do |dir|
      File.binwrite("#{dir}/bad.rb", "x = \"\xFF\"\n".b)
      report = Runner.new(paths: [dir], root: dir, config: Config.new).run
      assert_equal ["not valid UTF-8; skipped"], report.files.map(&:error)
    end
  end

  def test_a_file_named_twice_is_inspected_once
    Dir.mktmpdir do |dir|
      File.write("#{dir}/a.rb", "File.exists?(\"x\")\n")
      report = Runner.new(paths: [dir, "#{dir}/a.rb"], root: dir, config: Config.new).run
      assert_equal ["#{dir}/a.rb"], report.files.map(&:path)
    end
  end

  def test_current_directory_paths_have_no_dot_prefix
    Dir.mktmpdir do |dir|
      File.write("#{dir}/a.rb", "File.exists?(\"x\")\n")
      report = Dir.chdir(dir) { Runner.new(paths: ["."], root: dir, config: Config.new).run }
      assert_equal ["a.rb"], report.files.map(&:path)
    end
  end

  def test_a_fix_that_breaks_the_syntax_is_dropped
    result = fixing_rule("def (").process_source("foo\n", path: "app/x.rb")
    assert_match(/a fix produced invalid Ruby; stopped fixing this file/, result.error)
    assert_equal "foo\n", result.corrected_source
    refute result.changed?
  end

  def test_a_fix_that_changes_nothing_stops_the_passes
    result = fixing_rule("foo").process_source("foo\n", path: "app/x.rb")
    assert_nil result.error
    assert_equal 0, result.corrected_count
    assert_equal 1, result.remaining.size
  end

  def test_template_syntax_errors_name_the_template
    result = runner("UjsToTurbo").process_source("<%= link_to( %>\n", path: "app/views/x.html.erb")
    assert_match(/could not parse embedded Ruby/, result.error)
  end

  private

  # A runner whose only rule rewrites every +foo+ call to +replacement+.
  def fixing_rule(replacement)
    rule = Class.new(Rule) do
      rule_id "Test/Rewrite"
      deprecated "1.0"
      autocorrect :safe
      summary "Rewrite foo."
      define_method(:on_call) do |node|
        add_offense(node) { |c| c.replace(node, replacement) } if node.name == :foo
      end
    end
    registry = Registry.default.dup
    registry.register(rule)
    Runner.new(paths: [], only: ["Test/Rewrite"], config: Config.new, registry: registry, fix: :safe)
  end
end
