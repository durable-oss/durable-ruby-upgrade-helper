# frozen_string_literal: true

class LockfilesTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_lockfile_lookup_stops_at_the_root
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile.lock", "GEM\n  specs:\n    responders (3.1.1)\n")
      FileUtils.mkdir_p("#{dir}/app/sub")
      nested = Lockfiles.new("#{dir}/app")
      assert_nil nested.lockfile_for("#{dir}/app/sub/x.rb")
      assert_nil nested.lockfile_for("#{dir}/x.rb")
      whole = Lockfiles.new(dir)
      assert_equal "#{dir}/Gemfile.lock", whole.lockfile_for("#{dir}/app/sub/x.rb")
      assert whole.locked?("#{dir}/app/sub/x.rb", "responders")
      refute whole.locked?("#{dir}/app/sub/x.rb", "rails")
    end
  end
end
