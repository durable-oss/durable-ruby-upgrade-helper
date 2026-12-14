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

  def test_parse_rejects_other_types
    error = assert_raises(ConfigurationError) { Versions.parse(7.1, what: "target") }
    assert_equal "target: expected name=version pairs, got 7.1", error.message
  end

  def test_parse_passes_versions_through
    versions = Versions.parse("rails=7.1")
    assert_same versions, Versions.parse(versions)
  end

  def test_equality_and_lookups
    versions = Versions.parse("Rails=7.1.2")
    assert_equal Versions.parse("rails=7.1.2"), versions, "names are case-insensitive"
    refute_equal versions.to_h, versions
    assert_equal Gem::Version.new("7.1.2"), versions.gem_version("rails")
    assert_nil versions.gem_version("ruby")
    assert_equal({ "rails" => "7.1.2" }, versions.slice("rails", "ruby").to_h)
  end
end
