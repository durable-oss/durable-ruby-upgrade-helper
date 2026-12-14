# frozen_string_literal: true

class WriterTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_writes_only_changed_files
    Dir.mktmpdir do |dir|
      changed = "#{dir}/changed.rb"
      same = "#{dir}/same.rb"
      File.write(changed, "old\n")
      File.write(same, "keep\n")
      report = Report.new(files: [result(changed, "old\n", "new\n"), result(same, "keep\n", "keep\n"),
                                  FileResult.new(path: "#{dir}/unfixed.rb")], rules: [])

      assert_equal [changed], Writer.write(report)
      assert_equal "new\n", File.read(changed)
      assert_equal "keep\n", File.read(same)
      refute_path_exists "#{dir}/unfixed.rb"
    end
  end

  def test_write_failure_names_the_file
    Dir.mktmpdir do |dir|
      missing = "#{dir}/no/such/dir/x.rb"
      report = Report.new(files: [result(missing, "a", "b")], rules: [])
      error = assert_raises(WriteError) { Writer.write(report) }
      assert_match(/\Acould not write #{Regexp.escape(missing)}: /, error.message)
    end
  end

  def test_files_before_a_failure_are_written
    Dir.mktmpdir do |dir|
      first = "#{dir}/first.rb"
      File.write(first, "a")
      report = Report.new(files: [result(first, "a", "b"), result("#{dir}/missing/x.rb", "a", "b")], rules: [])
      assert_raises(WriteError) { Writer.write(report) }
      assert_equal "b", File.read(first)
    end
  end

  private

  def result(path, before, after)
    fixes = FileResult::Fixes.new(remaining: [], corrected: [], corrected_source: after)
    FileResult.new(path: path, original_source: before, fixes: fixes)
  end
end
