# frozen_string_literal: true

require "stringio"
require "json"

class FormattersTest < Minitest::Test
  include DurableRubyUpgradeHelper

  SOURCE = "File.exists?(\"x\")\nuser.trust\n"

  def test_text_header_names_the_versions_behind_the_run
    versions = Report::VersionContext.build(current: Versions.parse("ruby=3.3.6"), target: Versions.parse("ruby=3.4"),
                                            from: Versions.parse("ruby=2.7"), at: Versions.parse("ruby=3.4"))
    out = render(Formatters::Text, report(versions: versions))
    assert_includes out, "project runs Ruby 3.3.6; upgrading from Ruby 2.7; target Ruby 3.4; " \
                         "phases judged against Ruby 3.4"
  end

  def test_text_color_paints_only_when_asked
    plain = render(Formatters::Text, report)
    colored = render(Formatters::Text, report, color: true)
    refute_includes plain, "\e["
    assert_includes colored, "\e[1mRuby/FileExists\e[0m"
  end

  def test_text_summary_says_which_flag_fixes_what
    out = render(Formatters::Text, report)
    assert_includes out, "2 offenses found (2 removals), 1 fixable with --fix, 1 more with --fix-unsafe"
  end

  def test_text_summary_after_fixing
    assert_includes render(Formatters::Text, report(fix: :unsafe)),
                    "2 corrected, 0 remaining; 1 file changed"
    assert_includes render(Formatters::Text, report(fix: :unsafe), written: false),
                    "2 fixable, 0 remaining; 1 file would change (nothing written)"
  end

  def test_json_carries_offenses_and_summary
    data = JSON.parse(render(Formatters::Json, report(fix: :safe)))
    assert_equal(%w[Ruby/FileExists Ruby/Taint], data["files"].first["offenses"].map { |o| o["rule"] })
    assert_equal([true, false], data["files"].first["offenses"].map { |o| o["corrected"] })
    assert_equal({ "files" => 1, "offenses" => 2, "phases" => { "removed" => 2 }, "corrected" => 1, "remaining" => 1,
                   "changed_files" => 1, "errors" => 0 }, data["summary"])
  end

  def test_unknown_format
    assert_raises(ConfigurationError) { Formatters.fetch("xml") }
  end

  private

  def report(fix: :none, versions: Report::VersionContext.build)
    runner = Runner.new(paths: [], only: %w[FileExists Taint], config: Config.new, fix: fix)
    result = runner.process_source(SOURCE, path: "app/x.rb")
    Report.new(files: [result], rules: runner.rules, versions: versions, fix: fix)
  end

  def render(formatter, report, color: false, written: true)
    io = StringIO.new
    formatter.new(io, color: color, written: written).render(report)
    io.string
  end

  def test_text_header_omits_versions_it_does_not_know
    out = render(Formatters::Text, Report.new(files: [], rules: []))
    refute_includes out, "phases judged"
    refute_includes out, "project runs"
  end
end
