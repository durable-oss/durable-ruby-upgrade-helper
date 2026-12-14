# frozen_string_literal: true

class SourceFileTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_disable_comment
    file = SourceFile.new("a # ruby-upgrade-helper:disable\nb # ruby-upgrade-helper:disable X/Y, Z/W\nc\n")
    assert file.disabled?("Any/Rule", 1)
    assert file.disabled?("Z/W", 2)
    refute file.disabled?("Any/Rule", 2)
    refute file.disabled?("Any/Rule", 3)
  end

  def test_disable_comment_in_erb
    file = SourceFile.new("<%= a %> <%# ruby-upgrade-helper:disable X/Y %>\n<%= b %>\n", path: "app/views/a.html.erb")
    assert file.disabled?("X/Y", 1)
    refute file.disabled?("Z/W", 1)
    refute file.disabled?("X/Y", 2)
  end

  def test_fixture_yaml_counts_as_erb
    assert_predicate SourceFile.new("a: 1\n", path: "test/fixtures/users.yml"), :erb?
    refute_predicate SourceFile.new("a: 1\n", path: "config/users.yml"), :erb?
  end

  def test_lockfile_is_the_nearest_within_the_root
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    rails (7.1.0)\n")
      file = SourceFile.new("x\n", path: "#{dir}/app/x.rb", lockfiles: Lockfiles.new(dir))
      assert_equal "#{dir}/Gemfile.lock", file.lockfile
      assert_predicate file, :bundler?
      assert file.locked_gem?("rails")
      refute file.locked_gem?("devise")
    end
  end
end
