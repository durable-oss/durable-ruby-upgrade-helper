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

  def test_gemfile_without_lockfile_counts_as_bundled
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile", "source \"https://rubygems.org\"\ngem 'rails'\ngemspec\n")
      File.write("#{dir}/app.gemspec", "Gem::Specification.new do |s|\n  s.add_dependency \"responders\"\nend\n")
      files = Lockfiles.new(dir)
      assert files.bundled?("#{dir}/app/x.rb")
      assert files.locked?("#{dir}/app/x.rb", "rails")
      assert files.locked?("#{dir}/app/x.rb", "responders")
      refute files.locked?("#{dir}/app/x.rb", "csv")
      refute Lockfiles.new("#{dir}/app").bundled?("#{dir}/app/x.rb")
    end
  end

  def test_extracted_libraries_without_lockfile
    Dir.mktmpdir do |dir|
      File.write("#{dir}/Gemfile", "gem \"rails\"\n")
      FileUtils.mkdir_p("#{dir}/app")
      report = Runner.new(paths: [dir], root: dir, config: Config.new, target: "ruby=3.4",
                          only: ["Ruby/ExtractedLibraries"]).process_source("require \"csv\"\n", path: "#{dir}/app/x.rb")
      assert_equal 1, report.offenses.size
    end
  end
end
