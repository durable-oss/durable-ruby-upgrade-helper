# frozen_string_literal: true

class VersionsTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_parse_pairs_hashes_and_lists
    assert_equal({ "ruby" => "3.4", "rails" => "7.1" }, Versions.parse("ruby=3.4, rails=7.1").to_h)
    assert_equal({ "ruby" => "3.4", "devise" => "4.9" }, Versions.parse(["ruby=3.4", "devise=4.9"]).to_h)
    assert_equal({ "rails" => "7.1" }, Versions.parse({ rails: 7.1 }).to_h)
    assert_empty Versions.parse(nil)
  end

  def test_parse_rejects_bare_and_bad_versions
    error = assert_raises(ConfigurationError) { Versions.parse("7.1", what: "target") }
    assert_includes error.message, "rails=7.1"
    assert_raises(ConfigurationError) { Versions.parse("rails=banana") }
    assert_raises(ConfigurationError) { Versions.parse("=7.1") }
  end

  def test_merge_and_to_s
    merged = Versions.parse("ruby=3.1,rails=6.1").merge(Versions.parse("rails=7.1"))
    assert_equal "Ruby 3.1, Rails 7.1", merged.to_s
  end

  def test_detect_reads_lockfile_and_ruby_version_files
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", <<~LOCK)
        GEM
          specs:
            activerecord (7.1.3)
              activesupport (= 7.1.3)
            nokogiri (1.16.0-x86_64-linux)

        RUBY VERSION
           ruby 3.2.2p53
      LOCK
      versions = Versions.detect(dir)
      assert_equal "7.1.3", versions["rails"], "a Rails component stands in for rails"
      assert_equal "1.16.0", versions["nokogiri"]
      assert_equal "3.2.2", versions["ruby"]
      refute versions.key?("activesupport"), "nested dependency lines are not specs"
    end
  end

  def test_detect_ruby_fallbacks
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile", "source \"https://rubygems.org\"\nruby \"~> 3.3.0\"\n")
      assert_equal "3.3.0", Versions.detect(dir)["ruby"]
      File.write("#{dir}/.tool-versions", "nodejs 20.1.0\nruby 3.1.4\n")
      assert_equal "3.1.4", Versions.detect(dir)["ruby"]
      File.write("#{dir}/.ruby-version", "ruby-3.0.6\n")
      assert_equal "3.0.6", Versions.detect(dir)["ruby"]
    end
  end

  def test_lifecycle_names_its_subject
    assert_equal "Ruby 2.7, removed in 3.2", Lifecycle.new(deprecated_in: "2.7", removed_in: "3.2", subject: "ruby").to_s
    assert_equal "devise 4.0", Lifecycle.new(deprecated_in: "4.0", subject: "devise").to_s
    life = Lifecycle.new(deprecated_in: "2.7", removed_in: "3.2", subject: "ruby")
    assert_equal :deprecated, life.phase(Versions.parse("ruby=3.1,rails=8.0"))
    assert_equal :removed, life.phase(Versions.parse("rails=6.0")), "no Ruby version means the latest Ruby"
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

  def test_config_takes_version_mappings
    config = Config.new({ "target" => { "ruby" => "3.4", "rails" => "7.1" }, "from" => { "ruby" => 3.1 } })
    assert_equal "3.4", config.target["ruby"]
    assert_equal "3.1", config.from["ruby"]
    assert_raises(ConfigurationError) { Config.new({ "target" => "7.1" }) }
  end
end
