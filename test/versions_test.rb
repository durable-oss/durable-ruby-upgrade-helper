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
end
