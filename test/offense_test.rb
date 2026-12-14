# frozen_string_literal: true

class OffenseTest < Minitest::Test
  include DurableRubyUpgradeHelper

  SAFE_RULE = Class.new(Rule) do
    rule_id "Test/SafeOffense"
    summary "Safe."
    deprecated "5.0"
    removed "6.0"
    autocorrect :safe
  end

  UNSAFE_RULE = Class.new(Rule) do
    rule_id "Test/UnsafeOffense"
    summary "Unsafe."
    subject "ruby"
    deprecated "2.7"
    autocorrect :unsafe
  end

  def test_location_fields_are_delegated
    offense = build
    assert_equal ["app/x.rb", 3, 5, 4, "save", "  x.save"],
                 [offense.path, offense.line, offense.column, offense.length, offense.snippet, offense.source_line]
    assert_predicate offense.location, :frozen?
  end

  def test_lifecycle_defaults_to_the_rules
    offense = build
    assert_equal ["rails", "5.0", "6.0"], [offense.subject, offense.deprecated_in, offense.removed_in]
  end

  def test_lifecycle_can_be_overridden_per_offense
    offense = build(lifecycle: Lifecycle.new(deprecated_in: "4.2", removed_in: "5.0"))
    assert_equal %w[4.2 5.0], [offense.deprecated_in, offense.removed_in]
  end

  def test_phase_follows_the_versions_for_its_subject
    offense = build
    assert_equal :upcoming, offense.phase(Versions.parse("rails=4.2"))
    assert_equal :deprecated, offense.phase(Versions.parse("rails=5.2"))
    assert_equal :removed, offense.phase(Versions.parse("rails=6.1"))
    assert_equal :removed, offense.phase(Versions.parse("ruby=3.4")), "no Rails version means the latest Rails"
    assert_equal :removed, offense.phase(nil)
  end

  def test_correctable_only_with_a_correction
    refute_predicate build, :correctable?
    assert_predicate build(correction: Correction.new("x")), :correctable?
  end

  def test_safe_falls_back_to_the_rule_unless_overridden
    assert_predicate build, :safe?
    refute_predicate build(rule: UNSAFE_RULE), :safe?
    refute_predicate build(safe: false), :safe?
    assert_predicate build(rule: UNSAFE_RULE, safe: true), :safe?
  end

  def test_fixable_depends_on_level_safety_and_correction
    safe = build(correction: Correction.new("x"))
    unsafe = build(rule: UNSAFE_RULE, correction: Correction.new("x"))
    uncorrectable = build

    assert_equal([false, true, true], %i[none safe unsafe].map { |level| safe.fixable?(level) })
    assert_equal([false, false, true], %i[none safe unsafe].map { |level| unsafe.fixable?(level) })
    assert_equal([false, false, false], %i[none safe unsafe].map { |level| uncorrectable.fixable?(level) })
  end

  def test_match_key_ignores_position
    assert_equal build.match_key, build(line: 9, column: 1).match_key
    assert_equal ["Test/SafeOffense", "save"], build.match_key
  end

  def test_to_h
    expected = { rule: "Test/UnsafeOffense", subject: "ruby", deprecated_in: "2.7", removed_in: nil,
                 phase: :upcoming, path: "app/x.rb", line: 3, column: 5, message: "msg",
                 correctable: false, safe: false }
    assert_equal expected, build(rule: UNSAFE_RULE).to_h(Versions.parse("ruby=2.6"))
    assert_equal :deprecated, build(rule: UNSAFE_RULE).to_h[:phase]
  end

  private

  def build(rule: SAFE_RULE, line: 3, column: 5, **options)
    location = Offense::Location.new(path: "app/x.rb", line: line, column: column, length: 4, snippet: "save",
                                     source_line: "  x.save")
    Offense.new(rule: rule, location: location, message: "msg", **options)
  end
end
