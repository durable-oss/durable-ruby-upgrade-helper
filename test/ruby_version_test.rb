# frozen_string_literal: true

class RubyVersionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_detect_fallbacks_in_order
    Dir.mktmpdir do |dir|
      assert_nil RubyVersion.detect(dir)
      File.write("#{dir}/Gemfile", "source \"https://rubygems.org\"\nruby \"~> 3.3.0\"\n")
      assert_equal "3.3.0", RubyVersion.detect(dir)
      File.write("#{dir}/.tool-versions", "nodejs 20.1.0\nruby 3.1.4\n")
      assert_equal "3.1.4", RubyVersion.detect(dir)
      File.write("#{dir}/.ruby-version", "ruby-3.0.6\n")
      assert_equal "3.0.6", RubyVersion.detect(dir)
      File.write("#{dir}/Gemfile.lock", "RUBY VERSION\n   ruby 3.2.2p53\n")
      assert_equal "3.2.2", RubyVersion.detect(dir)
    end
  end

  def test_detect_uses_given_lockfile_text
    Dir.mktmpdir do |dir|
      assert_equal "3.4.1", RubyVersion.detect(dir, "RUBY VERSION\n   ruby 3.4.1\n")
    end
  end
end
