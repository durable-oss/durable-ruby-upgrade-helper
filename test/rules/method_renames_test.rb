# frozen_string_literal: true

require "test_helper"

class MethodRenamesTest < Minitest::Test
  SPEC = "spec/requests/posts_spec.rb"

  def test_scoped_and_uniq
    assert_fix "ActiveRecord/RenamedMethods", "User.scoped\nscoped\n", "User.all\nall\n"
    assert_fix "ActiveRecord/RenamedMethods", "User.where(a: 1).order(:b).uniq\nUser.uniq.pluck(:x)\n",
               "User.where(a: 1).order(:b).distinct\nUser.distinct.pluck(:x)\n", unsafe: true
    assert_no_fix_safe "ActiveRecord/RenamedMethods", "User.where(a: 1).uniq\n"
    assert_no_offense "ActiveRecord/RenamedMethods",
                      "[1, 1].uniq\nnames.uniq\nUser.pluck(:x).uniq\nitems.select { _1 }.uniq\nITEMS.uniq\nfoo.scoped\n"
  end

  def test_uniq_on_association_and_scope_chains
    assert_fix "ActiveRecord/RenamedMethods", "approved_comments.select(:author_name).uniq.map(&:author_name)\n",
               "approved_comments.select(:author_name).distinct.map(&:author_name)\n", unsafe: true
    assert_fix "ActiveRecord/RenamedMethods", "post.comments.where(ok: true).uniq\n@tags.joins(:posts).uniq\n",
               "post.comments.where(ok: true).distinct\n@tags.joins(:posts).distinct\n", unsafe: true
    assert_no_offense "ActiveRecord/RenamedMethods", "opts.merge(a: 1).uniq\nitems.select.uniq\nlist.select(&:ok?).uniq\n"
  end

  def test_connection_handler_methods
    assert_fix "ActiveRecord/RenamedMethods", "ActiveRecord::Base.clear_active_connections!\n",
               "ActiveRecord::Base.connection_handler.clear_active_connections!\n"
    assert_fix "ActiveRecord/RenamedMethods", "ActiveRecord::Migration.check_pending!\n",
               "ActiveRecord::Migration.check_all_pending!\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "pool.clear_active_connections!\n"
  end

  def test_unsafe_entries_need_fix_unsafe
    assert_no_fix_safe "ActiveRecord/RenamedMethods", "User.connection_config\n"
    assert_fix "ActiveRecord/RenamedMethods", "User.connection_config\n",
               "User.connection_db_config.configuration_hash\n", unsafe: true
  end

  def test_module_parent
    assert_fix "ActiveSupport/RenamedMethods", "Admin::User.parent\nself.class.parent_name\n",
               "Admin::User.module_parent\nself.class.module_parent_name\n"
    assert_no_offense "ActiveSupport/RenamedMethods", "comment.parent\nparent\nself.parent\nnode.parents\n"
  end

  def test_constants_and_unicode
    assert_fix "ActiveSupport/RenamedMethods", "Foo.local_constants\nObject.qualified_const_get(\"A::B\")\n",
               "Foo.constants(false)\nObject.const_get(\"A::B\")\n"
    assert_fix "ActiveSupport/RenamedMethods",
               "ActiveSupport::Multibyte::Unicode.downcase(name)\nActiveSupport::Multibyte::Unicode.upcase(a + b)\n",
               "name.downcase\n(a + b).upcase\n"
    assert_no_fix "ActiveSupport/RenamedMethods", "ActiveSupport::Multibyte::Unicode.normalize(s)\n"
    assert_no_offense "ActiveSupport/RenamedMethods", "s.downcase\nBenchmark.realtime { }\n"
  end

  def test_benchmark_ms_uses_active_support_benchmark
    assert_fix "ActiveSupport/RenamedMethods", "Benchmark.ms { work }\n", "Benchmark.ms { work }\n"
    assert_fix "ActiveSupport/RenamedMethods", "elapsed = Benchmark.ms { work }\n",
               "elapsed = ActiveSupport::Benchmark.realtime(:float_millisecond) { work }\n", unsafe: true
    assert_fix "ActiveSupport/RenamedMethods", "::Benchmark.ms(&job)\n",
               "ActiveSupport::Benchmark.realtime(:float_millisecond, &job)\n", unsafe: true
    assert_fix "ActiveSupport/RenamedMethods", "Benchmark.ms do\n  work\nend\n",
               "ActiveSupport::Benchmark.realtime(:float_millisecond) do\n  work\nend\n", unsafe: true
  end

  def test_chars_normalize_becomes_unicode_normalize
    assert_fix "ActiveSupport/RenamedMethods", "text.mb_chars.normalize(:kd).to_s\n", "text.unicode_normalize(:nfkd).to_s\n"
    assert_fix "ActiveSupport/RenamedMethods", "mb_chars.normalize(:c)\n", "unicode_normalize(:nfc)\n"
    assert_fix "ActiveSupport/RenamedMethods", "s.mb_chars.normalize\n", "s.mb_chars.normalize\n"
    assert_fix "ActiveSupport/RenamedMethods", "s.mb_chars.normalize\n", "s.unicode_normalize(:nfkc)\n", unsafe: true
    assert_no_fix "ActiveSupport/RenamedMethods", "s.mb_chars.normalize(form)\n"
    assert_no_offense "ActiveSupport/RenamedMethods", "s.normalize(:kd)\nform.normalize\n", target: "rails=6.1"
    offense = offenses_for("ActiveSupport/RenamedMethods", "s.mb_chars.normalize(:kd)\n").find { |o| o.message.start_with?("`normalize`") }
    assert_equal ["6.0", "6.1"], [offense.deprecated_in, offense.removed_in]
  end

  def test_direct_descendants_removal_version
    offense = offenses_for("ActiveSupport/RenamedMethods", "Post.direct_descendants\n").first
    assert_equal ["7.0", "7.1"], [offense.deprecated_in, offense.removed_in]
  end

  def test_report_only_entries
    offense = offenses_for("ActiveSupport/RenamedMethods", "Benchmark.ms { work }\n").first
    assert_equal ["8.0", "8.1"], [offense.deprecated_in, offense.removed_in]
    assert_includes offense.message, "ActiveSupport::Benchmark.realtime(:float_millisecond)"
    assert_nil offenses_for("ActiveSupport/RenamedMethods", "name.mb_chars.upcase\n").first.removed_in
  end

  def test_test_response_predicates
    assert_fix "ActionController/TestResponsePredicates",
               "assert response.success?\nexpect(response).to be_success\n@response.missing?\n",
               "assert response.successful?\nexpect(response).to be_successful\n@response.not_found?\n", path: SPEC
    assert_no_fix_safe "ActionController/TestResponsePredicates", "expect(result).to be_error\n", path: SPEC
    assert_no_offense "ActionController/TestResponsePredicates", "result.success?\n", path: SPEC
    assert_no_offense "ActionController/TestResponsePredicates", "response.success?\n", path: "app/models/x.rb"
  end

  def test_active_storage
    assert_fix "ActiveStorage/RenamedMethods", "ActiveStorage::Blob.create_after_upload!(io: f, filename: n)\n",
               "ActiveStorage::Blob.create_and_upload!(io: f, filename: n)\n"
    assert_no_fix_safe "ActiveStorage/RenamedMethods", "user.avatar.service_url\n"
    assert_fix "ActiveStorage/RenamedMethods", "user.avatar.service_url\n", "user.avatar.url\n", unsafe: true
  end

  def test_entries_carry_their_own_versions
    offenses = offenses_for("ActiveRecord/RenamedMethods", "User.scoped\nUser.where(x: 1).uniq\n")
    assert_equal([%w[4.0 4.1], %w[5.0 5.1]], offenses.map { [_1.deprecated_in, _1.removed_in] })
    assert_equal "4.0", DurableRubyUpgradeHelper::Rules::ActiveRecord::RenamedMethods.deprecated_in
  end

  private

  # An offense with a fix that --fix leaves alone.
  def assert_no_fix_safe(rule_id, source, path: "app/models/example.rb")
    result = runner(rule_id, fix: :safe).process_source(source, path: path)
    refute_empty result.offenses
    assert_equal source, result.corrected_source
  end

  def test_renames_that_take_no_arguments_skip_calls_with_some
    assert_fix "ActiveRecord/RenamedMethods", "Post.scoped\n", "Post.all\n"
    assert_fix "ActiveRecord/RenamedMethods", "Post.scoped()\n", "Post.all\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "Post.scoped(1)\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "Post.scoped(&block)\n"
  end
end
