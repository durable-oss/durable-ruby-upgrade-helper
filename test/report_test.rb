# frozen_string_literal: true

class ReportTest < Minitest::Test
  include DurableRubyUpgradeHelper

  SOURCE = "File.exists?(\"x\")\nuser.trust\n"

  def test_file_result_without_fixes
    result = FileResult.new(path: "a.rb", offenses: %i[a b], original_source: "x")
    assert_equal %i[a b], result.remaining
    assert_nil result.corrected_source
    assert_equal 0, result.corrected_count
    refute_predicate result, :changed?
    assert_nil result.error
  end

  def test_file_result_with_fixes
    fixed = Object.new
    kept = Object.new
    fixes = FileResult::Fixes.new(remaining: [kept], corrected: [fixed], corrected_source: "y")
    result = FileResult.new(path: "a.rb", offenses: [fixed, kept], original_source: "x", fixes: fixes)
    assert_equal [kept], result.remaining
    assert_equal 1, result.corrected_count
    assert result.corrected?(fixed)
    refute result.corrected?(kept)
    assert_predicate result, :changed?
  end

  def test_file_result_matches_corrected_offenses_by_identity
    offense = "same"
    fixes = FileResult::Fixes.new(remaining: [], corrected: [offense], corrected_source: "x")
    result = FileResult.new(path: "a.rb", offenses: [offense], original_source: "x", fixes: fixes)
    assert result.corrected?(offense)
    refute result.corrected?(+"same"), "an equal but distinct offense is not the corrected one"
  end

  def test_file_result_unchanged_when_fixes_leave_source_alone
    fixes = FileResult::Fixes.new(remaining: [], corrected: [], corrected_source: "x")
    refute_predicate FileResult.new(path: "a.rb", original_source: "x", fixes: fixes), :changed?
  end

  def test_file_result_error_comes_from_rule_error
    rule_error = RuleError.new("Ruby/Taint", "a.rb", 4, NoMethodError.new("boom"))
    result = FileResult.new(path: "a.rb", rule_error: rule_error)
    assert_equal "Ruby/Taint failed at a.rb:4: NoMethodError: boom; skipped", result.error
    assert_equal "explicit", FileResult.new(path: "a.rb", error: "explicit", rule_error: rule_error).error
  end

  def test_counts_before_and_after_fixing
    unfixed = report(fix: :none)
    refute_predicate unfixed, :fixing?
    assert_equal [2, 0, 2], [unfixed.offense_count, unfixed.corrected_count, unfixed.remaining_count]
    assert_empty unfixed.changed_files
    refute_predicate unfixed, :clean?

    fixed = report(fix: :unsafe)
    assert_predicate fixed, :fixing?
    assert_equal [2, 2, 0], [fixed.offense_count, fixed.corrected_count, fixed.remaining_count]
    assert_equal ["app/x.rb"], fixed.changed_files.map(&:path)
    assert_predicate fixed, :clean?
  end

  def test_phase_counts_use_the_at_versions
    assert_equal({ removed: 2 }, report.phase_counts)
    versions = Report::VersionContext.build(at: Versions.parse("ruby=2.7"))
    assert_equal({ deprecated: 1, upcoming: 1 }, report(versions: versions).phase_counts)
  end

  def test_subjects_put_ruby_first
    rules = %w[Secrets FileExists DeliverNow].map { |id| Registry.find(id) }
    assert_equal %w[ruby rails], Report.new(files: [], rules: rules).subjects
  end

  def test_errors_include_rule_errors
    rule_error = RuleError.new("Ruby/Taint", "b.rb", 1, RuntimeError.new("x"))
    files = [FileResult.new(path: "a.rb", error: "unreadable"), FileResult.new(path: "b.rb", rule_error: rule_error),
             FileResult.new(path: "c.rb")]
    report = Report.new(files: files, rules: [])
    assert_equal %w[a.rb b.rb], report.errors.map(&:path)
    assert_equal %w[b.rb], report.rule_errors.map(&:path)
    assert_predicate report, :clean?
  end

  def test_version_context_defaults_to_empty_versions
    context = Report::VersionContext.build(target: Versions.parse("rails=8.0"))
    assert_equal Versions.parse("rails=8.0"), context.target
    assert_empty context.current
    assert_empty context.at
  end

  private

  def report(fix: :none, versions: Report::VersionContext.build)
    runner = Runner.new(paths: [], only: %w[FileExists Taint], config: Config.new, fix: fix)
    result = runner.process_source(SOURCE, path: "app/x.rb")
    Report.new(files: [result], rules: runner.rules, versions: versions, fix: fix)
  end
end
