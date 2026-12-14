# frozen_string_literal: true

require "stringio"
require "json"
require "minitest/mock"

class CLITest < Minitest::Test
  MODEL = "class Post < ApplicationRecord\n  def x\n    update_attributes(a: 1)\n    created_at.to_s(:db)\n  end\nend\n"
  CONTROLLER = "class PostsController < ApplicationController\n  before_filter :login\nend\n"

  def setup
    @dir = Dir.mktmpdir
    FileUtils.mkdir_p(["#{@dir}/app/models", "#{@dir}/app/controllers", "#{@dir}/vendor/bundle"])
    File.write("#{@dir}/app/models/post.rb", MODEL)
    File.write("#{@dir}/app/controllers/posts_controller.rb", CONTROLLER)
    File.write("#{@dir}/vendor/bundle/x.rb", CONTROLLER)
    File.write("#{@dir}/Gemfile.lock", "GEM\n  specs:\n    rails (6.1.7)\n")
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def cli(*args)
    out = StringIO.new
    err = StringIO.new
    status = DurableRubyUpgradeHelper::CLI.start([*args, @dir], out: out, err: err)
    [status, out.string, err.string]
  end

  def test_scan_is_the_default_and_writes_nothing
    status, out, = cli
    assert_equal 1, status
    assert_includes out, "project runs Rails 6.1.7"
    assert_includes out, "posts_controller.rb:2:3: removal [Correctable] ActionController/FilterToAction"
    assert_includes out, "3 offenses found (2 removals, 1 upcoming), 2 fixable with --fix, 1 more with --fix-unsafe"
    refute_includes out, "vendor/bundle"
    assert_equal MODEL, File.read("#{@dir}/app/models/post.rb")
  end

  def test_fix_writes_safe_fixes_and_prints_summary_only
    status, out, = cli("--fix")
    assert_equal 1, status
    refute_includes out, "[Corrected]"
    assert_includes out, "2 corrected, 1 remaining; 2 files changed"
    assert_includes File.read("#{@dir}/app/controllers/posts_controller.rb"), "before_action :login"
    model = File.read("#{@dir}/app/models/post.rb")
    assert_includes model, "to_fs(:db)"
    assert_includes model, "update_attributes"
  end

  def test_scan_and_fix_unsafe_lists_and_fixes_everything
    status, out, = cli("--scan", "--fix-unsafe")
    assert_equal 0, status
    assert_equal 3, out.scan("[Corrected]").size
    assert_includes File.read("#{@dir}/app/models/post.rb"), "update(a: 1)"
  end

  def test_diff_prints_patch_and_writes_nothing
    status, out, err = cli("--diff")
    assert_equal 1, status
    assert_includes out, "-  before_filter :login\n+  before_action :login\n"
    assert_includes err, "would change (nothing written)"
    assert_equal CONTROLLER, File.read("#{@dir}/app/controllers/posts_controller.rb")
  end

  def test_only_and_except
    _, out, = cli("--only", "FilterToAction")
    assert_includes out, "1 offense found"
    _, out, = cli("--except", "FilterToAction,UpdateAttributes")
    assert_includes out, "1 offense found"
  end

  def test_from_skips_patterns_the_current_version_already_removed
    # before_filter was removed in 5.1; to_s(:db) and update_attributes were not yet removed by 6.0.
    _, out, = cli("--from", "rails=6.0")
    assert_includes out, "2 offenses found"
    assert_includes out, "upgrading from Rails 6.0;"
    _, out, = cli("--from", "rails=7.1")
    assert_includes out, "0 offenses found"
  end

  def test_text_output_shows_removal_version
    _, out, = cli
    assert_includes out, "(Rails 5.0, removed in 5.1)"
  end

  def test_target
    _, out, = cli("--target", "rails=6.0")
    assert_includes out, "2 offenses found"
  end

  def test_json
    _, out, = cli("--format", "json")
    data = JSON.parse(out)
    assert_equal "6.1.7", data.dig("metadata", "current", "rails")
    assert_equal 3, data.dig("summary", "offenses")
    rules = data["files"].flat_map { |f| f["offenses"].map { |o| o["rule"] } }
    assert_includes rules, "ActiveSupport/ToFormattedString"
  end

  def test_config_file
    File.write("#{@dir}/.ruby-upgrade-helper.yml", "exclude:\n  - app/models/**/*\n")
    _, out, = cli
    assert_includes out, "1 offense found"
  end

  def test_list_rules
    status, out, = cli("--list-rules")
    assert_equal 0, status
    assert_match(%r{Rails 5.0\n(  .*\n)*  ActionController/FilterToAction\s+removed 5.1\s+fix}, out)
    refute_includes out, "ActionController/ParamsExpect"
    _, out, = cli("--list-rules", "--modernize")
    assert_match(%r{ActionController/ParamsExpect\s+modernize\s+unsafe fix}, out)
  end

  def test_errors_exit_two
    status, _, err = cli("--only", "Bogus")
    assert_equal 2, status
    assert_includes err, "unknown rule: Bogus"
  end

  def test_modernize_flag
    File.write("#{@dir}/app/controllers/posts_controller.rb",
               "class PostsController < ApplicationController\n  def p = params.require(:post).permit(:title)\nend\n")
    _, out, = cli
    assert_includes out, "2 offenses found"
    _, out, = cli("--modernize")
    assert_includes out, "3 offenses found"
    assert_includes out, "ActionController/ParamsExpect"
  end

  def test_erb_layouts_with_yield_are_inspected
    FileUtils.mkdir_p("#{@dir}/app/views/layouts")
    File.write("#{@dir}/app/views/layouts/application.html.erb",
               "<body><%= yield %><%= Time.now.to_s(:db) %></body>\n")
    _, out, = cli
    refute_includes out, "with errors"
    assert_includes out, "application.html.erb:1:"
  end

  def test_phases_against_gemfile_lock_version
    _, out, = cli
    assert_includes out, "phases judged against Ruby latest, Rails 6.1.7"
    assert_includes out, "(2 removals, 1 upcoming)"
    assert_includes out, "post.rb:4:16: upcoming"
  end

  def test_removals_and_deprecations_flags
    _, out, = cli("--removals")
    assert_includes out, "2 offenses found (2 removals)"
    _, out, = cli("--deprecations")
    assert_includes out, "1 offense found (1 upcoming)"
    _, out, = cli("--deprecations", "--target", "rails=7.0")
    assert_includes out, "1 offense found (1 deprecation)"
  end

  def test_fix_only_removals
    cli("--fix", "--removals")
    assert_includes File.read("#{@dir}/app/controllers/posts_controller.rb"), "before_action"
    assert_includes File.read("#{@dir}/app/models/post.rb"), "to_s(:db)"
  end

  def test_require_loads_plugin_rules
    FileUtils.mkdir_p("#{@dir}/upgrade_rules")
    File.write("#{@dir}/upgrade_rules/no_sleep.rb", <<~RUBY)
      module DurableRubyUpgradeHelper
        module Rules
          module Custom
            class NoSleep < Rule
              summary "No sleep in models."
              deprecated "1.0"
              def on_call(node)
                add_offense(node) if node.name == :sleep && node.receiver.nil?
              end
            end
          end
        end
      end
    RUBY
    File.write("#{@dir}/app/models/post.rb", "class Post < ApplicationRecord\n  def x = sleep(1)\nend\n")
    _, out, = cli("--require", "#{@dir}/upgrade_rules/*.rb", "--only", "Custom/NoSleep")
    assert_includes out, "Custom/NoSleep: No sleep in models."
    # The rule was loaded for that run only.
    assert_nil DurableRubyUpgradeHelper::Registry.default["Custom/NoSleep"]
    status, _, err = cli("--only", "Custom/NoSleep")
    assert_equal 2, status
    assert_includes err, "unknown rule: Custom/NoSleep"
  end

  def test_fix_skips_symlinks_found_in_directories
    outside = Dir.mktmpdir
    File.write("#{outside}/victim.rb", "File.exists?(\"x\")\n")
    File.symlink("#{outside}/victim.rb", "#{@dir}/app/models/link.rb")
    File.symlink(outside, "#{@dir}/app/linked_dir")
    _, out, = cli("--scan", "--fix")
    refute_includes out, "link.rb"
    refute_includes out, "linked_dir"
    assert_equal "File.exists?(\"x\")\n", File.read("#{outside}/victim.rb")
  ensure
    FileUtils.rm_rf(outside)
  end

  def test_failing_rule_skips_its_file_and_exits_three
    write_failing_rule
    status, out, err = cli("--fix", "--require", "#{@dir}/upgrade_rules/boom.rb")
    assert_equal 3, status
    assert_includes out, "Custom/Boom failed at #{@dir}/app/models/broken.rb:1: RuntimeError: kaboom; skipped"
    assert_includes err, "This is a bug"
    refute_includes err, "boom.rb:"
    # The failing file is untouched; the others are still fixed.
    assert_equal "boom\nbefore_filter :x\n", File.read("#{@dir}/app/models/broken.rb")
    assert_includes File.read("#{@dir}/app/controllers/posts_controller.rb"), "before_action :login"
  end

  # Both tests define the same class, so the second reopens it.
  def write_failing_rule
    FileUtils.mkdir_p("#{@dir}/upgrade_rules")
    File.write("#{@dir}/upgrade_rules/boom.rb", <<~RUBY)
      module DurableRubyUpgradeHelper
        module Rules
          module Custom
            class Boom < Rule
              summary "Explodes on boom."
              deprecated "1.0"
              def on_call(node)
                raise "kaboom" if node.name == :boom
              end
            end
          end
        end
      end
    RUBY
    File.write("#{@dir}/app/models/broken.rb", "boom\nbefore_filter :x\n")
  end

  def test_failing_rule_backtrace_with_debug
    write_failing_rule
    status, _, err = cli("--debug", "--require", "#{@dir}/upgrade_rules/boom.rb")
    assert_equal 3, status
    assert_includes err, "Custom/Boom failed at #{@dir}/app/models/broken.rb:1: RuntimeError: kaboom"
    assert_match(%r{^  .*upgrade_rules/boom\.rb:\d+:in}, err)
  end

  def test_internal_error_prints_a_bug_report_hint
    DurableRubyUpgradeHelper::Writer.stub(:write, ->(_) { raise "disk on fire" }) do
      status, _, err = cli("--fix")
      assert_equal 3, status
      assert_includes err, "ruby-upgrade-helper: internal error: RuntimeError: disk on fire"
      assert_includes err, "This is a bug"
      refute_includes err, "cli.rb"
      assert_raises(RuntimeError) { cli("--fix", "--debug") }
    end
  end

  def test_mistyped_option_and_rule_get_suggestions
    status, _, err = cli("--fxi")
    assert_equal 2, status
    assert_equal "ruby-upgrade-helper: invalid option: --fxi (did you mean --fix?)\n", err
    _, _, err = cli("--only", "FilterToActon")
    assert_includes err, "unknown rule: FilterToActon (did you mean FilterToAction?)"
    _, _, err = cli("--only", "Qwertyuiop")
    assert_equal "ruby-upgrade-helper: unknown rule: Qwertyuiop\n", err
  end

  def test_missing_path_stops_before_fixing_anything
    out = StringIO.new
    err = StringIO.new
    status = DurableRubyUpgradeHelper::CLI.start(["--fix", @dir, "#{@dir}/nope"], out: out, err: err)
    assert_equal 2, status
    assert_includes err.string, "no such file or directory"
    assert_equal MODEL, File.read("#{@dir}/app/models/post.rb")
  end

  def test_config_require_needs_trust
    write_config_rule("NoNap", :nap)
    status, _, err = cli
    assert_equal 2, status
    assert_includes err, "--trust-config"
  end

  def test_trust_config_loads_config_rules
    write_config_rule("NoDoze", :doze)
    File.write("#{@dir}/app/models/post.rb", "class Post < ApplicationRecord\n  def x = doze(1)\nend\n")
    _, out, = cli("--trust-config", "--only", "Custom/NoDoze")
    assert_includes out, "Custom/NoDoze"
  end

  def test_no_color_env_disables_default_color
    tty = StringIO.new
    def tty.tty? = true
    with_env("NO_COLOR" => "1") do
      refute DurableRubyUpgradeHelper::CLI.new(out: tty).instance_variable_get(:@options).parse([]).first.color
    end
    with_env("NO_COLOR" => nil) do
      assert DurableRubyUpgradeHelper::CLI.new(out: tty).instance_variable_get(:@options).parse([]).first.color
    end
  end

  def test_clean_project_exits_zero
    FileUtils.rm_rf("#{@dir}/app")
    status, out, = cli
    assert_equal 0, status
    assert_includes out, "0 offenses found"
  end

  private

  def write_config_rule(name, method)
    FileUtils.mkdir_p("#{@dir}/upgrade_rules")
    File.write("#{@dir}/upgrade_rules/#{method}.rb", <<~RUBY)
      module DurableRubyUpgradeHelper
        module Rules
          module Custom
            class #{name} < Rule
              summary "No #{method}."
              deprecated "1.0"
              def on_call(node)
                add_offense(node) if node.name == :#{method} && node.receiver.nil?
              end
            end
          end
        end
      end
    RUBY
    File.write("#{@dir}/#{DurableRubyUpgradeHelper::Config::FILE_NAME}", "require:\n  - upgrade_rules/#{method}.rb\n")
  end

  def with_env(vars)
    saved = vars.keys.to_h { |k| [k, ENV.fetch(k, nil)] }
    vars.each { |k, v| ENV[k] = v }
    yield
  ensure
    saved.each { |k, v| ENV[k] = v }
  end

  def test_version_and_help_print_and_exit_zero
    status, out, = cli("--version")
    assert_equal [0, "#{DurableRubyUpgradeHelper::VERSION}\n"], [status, out]
    status, out, = cli("--help")
    assert_equal 0, status
    assert_includes out, "Usage: ruby-upgrade-helper [options] [PATH...]"
    assert_includes out, "Exit status: 0 no offenses remain"
  end

  def test_root_option_sets_where_config_is_read
    File.write("#{@dir}/.ruby-upgrade-helper.yml", "exclude:\n  - app/models/**/*\n")
    out = StringIO.new
    status = DurableRubyUpgradeHelper::CLI.start(["--root", @dir, "#{@dir}/app"], out: out, err: StringIO.new)
    assert_equal 1, status
    refute_includes out.string, "post.rb"
    assert_includes out.string, "posts_controller.rb"
  end

  def test_no_paths_inspects_the_current_directory
    out = StringIO.new
    status = Dir.chdir(@dir) { DurableRubyUpgradeHelper::CLI.start([], out: out, err: StringIO.new) }
    assert_equal 1, status
    assert_includes out.string, "app/models/post.rb"
    refute_includes out.string, "vendor/bundle"
  end

  def test_public_api_registers_plugin_rules_in_the_default_registry
    FileUtils.mkdir_p("#{@dir}/plugin")
    File.write("#{@dir}/plugin/shout.rb", <<~RUBY)
      module DurableRubyUpgradeHelper
        module Rules
          module PluginApi
            class Shout < Rule
              summary "Shout."
              deprecated "1.0"
            end
          end
        end
      end
    RUBY
    with_default_registry do
      assert_equal ["#{@dir}/plugin/shout.rb"], DurableRubyUpgradeHelper.load_rules("#{@dir}/plugin/*.rb")
      assert DurableRubyUpgradeHelper::Registry.find("PluginApi/Shout")
      other = Class.new(DurableRubyUpgradeHelper::Rule)
      assert_same other, DurableRubyUpgradeHelper.register_rule(other, "PluginApi/Other")
      assert_same other, DurableRubyUpgradeHelper::Registry.find("Other")
    end
    assert_raises(DurableRubyUpgradeHelper::UnknownRuleError) { DurableRubyUpgradeHelper::Registry.find("PluginApi/Shout") }
  end

  # Runs the block against a copy of the default registry and restores the original.
  def with_default_registry
    registry = DurableRubyUpgradeHelper::Registry
    original = registry.default
    registry.instance_variable_set(:@default, original.dup)
    yield
  ensure
    registry.instance_variable_set(:@default, original)
  end
end
