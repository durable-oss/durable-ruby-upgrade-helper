# frozen_string_literal: true

class SelectionTest < Minitest::Test
  include DurableRubyUpgradeHelper

  def test_defaults
    selection = Selection.new
    assert_empty selection.target
    assert_empty selection.from
    assert_empty selection.only
    assert_empty selection.except
    refute_predicate selection, :modernize?
    assert_predicate selection, :all_phases?
  end

  def test_parses_versions_from_strings_and_hashes
    selection = Selection.new(target: "ruby=3.4,rails=8.0", from: { "rails" => "6.1" })
    assert_equal Versions.parse("ruby=3.4,rails=8.0"), selection.target
    assert_equal "6.1", selection.from["rails"]
  end

  def test_malformed_versions_name_the_option
    error = assert_raises(ConfigurationError) { Selection.new(from: "rails=banana") }
    assert_match(/\Afrom: /, error.message)
  end

  def test_modernize_must_be_true
    refute_predicate Selection.new(modernize: nil), :modernize?
    refute_predicate Selection.new(modernize: "yes"), :modernize?
    assert_predicate Selection.new(modernize: true), :modernize?
  end

  def test_all_phases_ignores_order_and_duplicates
    assert_predicate Selection.new(phases: %i[removed upcoming deprecated removed]), :all_phases?
    refute_predicate Selection.new(phases: %i[removed]), :all_phases?
    refute_predicate Selection.new(phases: []), :all_phases?
  end

  def test_under_fills_open_versions_from_the_config
    config = Config.new("target" => { "ruby" => "3.3", "rails" => "7.1" }, "from" => { "rails" => "6.0" },
                        "modernize" => true)
    selection = Selection.new(target: "rails=8.0", only: ["Taint"], except: ["Secrets"], phases: %i[removed])
    merged = selection.under(config)

    assert_equal Versions.parse("ruby=3.3,rails=8.0"), merged.target, "the selection wins where both say"
    assert_equal Versions.parse("rails=6.0"), merged.from
    assert_predicate merged, :modernize?
    assert_equal [["Taint"], ["Secrets"], %i[removed]], [merged.only, merged.except, merged.phases]
  end

  def test_under_keeps_modernize_when_the_config_is_silent
    assert_predicate Selection.new(modernize: true).under(Config.new), :modernize?
    refute_predicate Selection.new.under(Config.new), :modernize?
  end
end
