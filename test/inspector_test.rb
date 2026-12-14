# frozen_string_literal: true

class InspectorTest < Minitest::Test
  include DurableRubyUpgradeHelper

  # Flags every call to +old+; deprecated in Rails 5.0, removed in 6.0.
  OLD_CALL = Class.new(Rule) do
    rule_id "Test/OldCall"
    summary "Old call."
    deprecated "5.0"
    removed "6.0"

    def on_call(node)
      add_offense(node.message_loc) if node.name == :old
    end
  end

  # Flags every integer literal; deprecated in Rails 7.0, still works.
  INTEGER = Class.new(Rule) do
    rule_id "Test/Integer"
    summary "Integer."
    deprecated "7.0"

    def on_integer(node)
      add_offense(node)
    end
  end

  # Raises on any call.
  BROKEN = Class.new(Rule) do
    rule_id "Test/Broken"
    summary "Broken."
    deprecated "1.0"

    def on_call(_node)
      raise ArgumentError, "kaboom"
    end
  end

  # Applies only to views.
  VIEWS_ONLY = Class.new(OLD_CALL) do
    rule_id "Test/ViewsOnly"
    files "app/views/**/*.erb"
  end

  SOURCE = "x = 1\nold(2)\nfoo.old\n"

  def test_dispatches_by_node_type_and_sorts_by_position
    offenses = inspect_source([INTEGER, OLD_CALL])
    assert_equal([[1, "Test/Integer"], [2, "Test/OldCall"], [2, "Test/Integer"], [3, "Test/OldCall"]],
                 offenses.map { |o| [o.line, o.rule_id] })
    assert_equal [5, 1, 5, 5], offenses.map(&:column)
  end

  def test_rule_handlers_only_see_their_node_types
    assert_equal [:call_node], OLD_CALL.node_types
    assert_equal [:integer_node], INTEGER.node_types
  end

  def test_skips_rules_whose_files_do_not_match
    assert_empty inspect_source([VIEWS_ONLY])
    assert_equal 2, inspect_source([VIEWS_ONLY], path: "app/views/a/b.html.erb", source: "<%= old %>\n<% old %>\n").size
  end

  def test_skips_files_excluded_for_the_rule_in_config
    config = Config.new({ "rules" => { "Test/OldCall" => { "exclude" => ["app/legacy/**"] } } }, Dir.pwd, registry)
    assert_empty inspect_source([OLD_CALL], path: "app/legacy/x.rb", config: config)
    assert_equal 2, inspect_source([OLD_CALL], config: config).size
  end

  def test_target_drops_offenses_deprecated_after_it
    selection = Selection.new(target: "rails=6.1")
    assert_equal ["Test/OldCall"], inspect_source([OLD_CALL, INTEGER], selection: selection).map(&:rule_id).uniq
    assert_equal 4, inspect_source([OLD_CALL, INTEGER], selection: Selection.new(target: "rails=7.0")).size
    assert_equal 4, inspect_source([OLD_CALL, INTEGER], selection: Selection.new(target: "ruby=2.0")).size,
                 "a target for another subject does not limit Rails rules"
  end

  def test_from_drops_offenses_already_removed
    selection = Selection.new(from: "rails=6.0")
    assert_equal ["Test/Integer"], inspect_source([OLD_CALL, INTEGER], selection: selection).map(&:rule_id).uniq
    assert_equal 4, inspect_source([OLD_CALL, INTEGER], selection: Selection.new(from: "rails=5.2")).size
  end

  def test_from_keeps_offenses_never_removed
    assert_equal 2, inspect_source([INTEGER], selection: Selection.new(from: "rails=99")).size
  end

  def test_phases_filter_by_the_at_versions
    removed_only = Selection.new(phases: %i[removed])
    at = Versions.parse("rails=6.0")
    assert_equal ["Test/OldCall"], inspect_source([OLD_CALL, INTEGER], selection: removed_only, at: at)
      .map(&:rule_id).uniq
    upcoming = Selection.new(phases: %i[upcoming])
    assert_equal ["Test/Integer"], inspect_source([OLD_CALL, INTEGER], selection: upcoming, at: at)
      .map(&:rule_id).uniq
  end

  def test_no_rules_means_no_walk
    assert_empty inspect_source([])
  end

  def test_a_failing_rule_raises_rule_error_with_location
    error = assert_raises(RuleError) { inspect_source([BROKEN], source: "x = 1\n\nfoo\n") }
    assert_equal ["Test/Broken", "app/models/x.rb", 3], [error.rule_id, error.path, error.line]
    assert_instance_of ArgumentError, error.cause
    assert_includes error.message, "ArgumentError: kaboom"
  end

  private

  def registry
    Registry.new.tap { |r| [OLD_CALL, INTEGER].each { |rule| r.register(rule) } }
  end

  def inspect_source(rules, source: SOURCE, path: "app/models/x.rb", config: Config.new, **options)
    Inspector.new(rules, config: config, **options).inspect_file(SourceFile.new(source, path: path))
  end
end
