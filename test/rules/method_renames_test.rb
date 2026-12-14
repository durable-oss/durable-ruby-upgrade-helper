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
    # Only a single string argument can become a String method call.
    assert_no_fix "ActiveSupport/RenamedMethods", "ActiveSupport::Multibyte::Unicode.downcase(a, b)\n"
    assert_no_fix "ActiveSupport/RenamedMethods", "ActiveSupport::Multibyte::Unicode.swapcase\n"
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

  def test_renames_that_take_no_arguments_skip_calls_with_some
    assert_fix "ActiveRecord/RenamedMethods", "Post.scoped\n", "Post.all\n"
    assert_fix "ActiveRecord/RenamedMethods", "Post.scoped()\n", "Post.all\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "Post.scoped(1)\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "Post.scoped(&block)\n"
  end

  def test_active_record_6_0_removals
    rule = "ActiveRecord/RenamedMethods"
    assert_fix rule, "state.set_state(:rolledback)\nt.state.set_state(:committed)\n@state&.set_state(nil)\n",
               "state.rollback!\nt.state.commit!\n@state&.nullify!\n"
    assert_no_offense rule, "order.set_state(:shipped)\nmachine.set_state(state)\n"
    # Inside the transaction state class itself the call has no receiver.
    assert_fix rule, "set_state(:committed)\n", "commit!\n"
    assert_fix rule, "ActiveRecord::Migrator.migrations_path = \"db/other\"\n",
               "ActiveRecord::Migrator.migrations_paths = [\"db/other\"]\n"
    source = "connection.insert_fixtures(rows, \"posts\")\nadapter.valid_alter_table_type?(:string)\n" \
             "expand_hash_conditions_for_aggregates(attrs)\n"
    offenses = offenses_for(rule, source)
    assert_equal 3, offenses.size
    assert(offenses.all? { |o| o.deprecated_in == "5.2" && o.removed_in == "6.0" })
    assert_match(/insert_fixtures_set/, offenses.first.message)
    assert_fix rule, source, source, unsafe: true
  end

  def test_default_normalization_form
    source = "ActiveSupport::Multibyte::Unicode.default_normalization_form = :c\n" \
             "form = ActiveSupport::Multibyte::Unicode.default_normalization_form\n"
    offenses = offenses_for("ActiveSupport/RenamedMethods", source)
    assert_equal 2, offenses.size
    assert(offenses.all? { |o| o.deprecated_in == "6.1" && o.removed_in == "7.0" })
    assert_match(/delete it/, offenses.first.message)
    assert_no_offense "ActiveSupport/RenamedMethods", "config.default_normalization_form = :c\n"
  end

  def test_database_limits
    rule = "ActiveRecord/RenamedMethods"
    assert_fix rule, "connection.column_name_length\nActiveRecord::Base.connection.table_name_length\n",
               "connection.max_identifier_length\nActiveRecord::Base.connection.max_identifier_length\n"
    offenses = offenses_for(rule, "conn.columns_per_table\nconn.sql_query_length\nconn.joins_per_query\n")
    assert_equal 3, offenses.size
    assert_match(/always returned 1024/, offenses.first.message)
    assert(offenses.all? { |o| o.deprecated_in == "6.0" && o.removed_in == "6.1" })
    assert_no_offense rule, "column_name_length\nconn.index_name_length\nconn.table_alias_length\n"
  end

  def test_supports_multi_insert
    assert_fix "ActiveRecord/RenamedMethods", "insert_all if connection.supports_multi_insert?\n",
               "insert_all if true\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "supports_multi_insert?\n"
  end

  def test_supports_foreign_keys_in_create
    assert_fix "ActiveRecord/RenamedMethods", "return unless connection.supports_foreign_keys_in_create?\n",
               "return unless connection.supports_foreign_keys?\n"
  end

  def test_supports_ranges
    assert_fix "ActiveRecord/RenamedMethods", "use_range = connection.supports_ranges?\n", "use_range = true\n"
  end

  def test_assume_migrated_upto_version
    assert_fix "ActiveRecord/RenamedMethods", "connection.assume_migrated_upto_version(version, paths)\n",
               "connection.assume_migrated_upto_version(version)\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "connection.assume_migrated_upto_version(version)\n"
    assert_fix "ActiveRecord/RenamedMethods", "assume_migrated_upto_version(version, migrations_paths)\n",
               "assume_migrated_upto_version(version)\n"
  end

  def test_result_to_hash
    assert_fix "ActiveRecord/RenamedMethods", "rows = connection.select_all(sql).to_hash\nconn.exec_query(q, \"Q\").to_hash\n",
               "rows = connection.select_all(sql).to_a\nconn.exec_query(q, \"Q\").to_a\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "params.to_hash\nresult.to_hash\n"
  end

  def test_result_map_bang
    assert_fix "ActiveRecord/RenamedMethods", "ids = connection.select_all(sql).map! { |r| r[\"id\"] }\nexec_query(q).collect!(&:size)\n",
               "ids = connection.select_all(sql).map { |r| r[\"id\"] }\nexec_query(q).collect(&:size)\n"
    assert_no_offense "ActiveRecord/RenamedMethods", "list.map! { |x| x }\n"
  end

  def test_in_clause_and_allowed_index_name_length
    rule = "ActiveRecord/RenamedMethods"
    assert_fix rule, "max = connection.allowed_index_name_length\n", "max = connection.index_name_length\n"
    offense = offenses_for(rule, "limit = connection.in_clause_length\n").first
    assert_equal(%w[6.1 7.0], [offense.deprecated_in, offense.removed_in])
    assert_match(/no replacement/, offense.message)
  end

  def test_spec_name
    rule = "ActiveRecord/RenamedMethods"
    assert_fix rule, "db = ActiveRecord::Base.configurations.configs_for(env_name: \"test\", spec_name: \"primary\")\ndb.spec_name\n",
               "db = ActiveRecord::Base.configurations.configs_for(env_name: \"test\", name: \"primary\")\ndb.name\n"
    assert_no_offense rule, "configurations.configs_for(env_name: \"test\", name: \"primary\")\nspec_name\n"
    assert_no_offense rule, "configurations.configs_for\n"
  end

  def test_mini_magick_transformer
    source = "ActiveStorage::Transformers::MiniMagickTransformer.new(resize: \"100x100\").transform(file, format: \"png\")\n"
    offense = offenses_for("ActiveStorage/RenamedMethods", source).first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
    assert_match(/ImageProcessingTransformer/, offense.message)
    assert_fix "ActiveStorage/RenamedMethods", source, source, unsafe: true
  end

  def test_chars_consumes
    assert_fix "ActiveSupport/RenamedMethods",
               "ActiveSupport::Multibyte::Chars.consumes?(str)\nok = !ActiveSupport::Multibyte::Chars.consumes?(a + b)\n",
               "str.encoding.equal?(Encoding::UTF_8)\nok = !(a + b).encoding.equal?(Encoding::UTF_8)\n"
    offense = offenses_for("ActiveSupport/RenamedMethods", "ActiveSupport::Multibyte::Chars.consumes?(s)\n").first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
    assert_no_offense "ActiveSupport/RenamedMethods", "parser.consumes?(s)\n"
  end

  def test_active_support_reachable
    source = "Admin::User.reachable?\nself.class.reachable?\n"
    offenses = offenses_for("ActiveSupport/RenamedMethods", source)
    assert_equal 2, offenses.size
    assert_equal(%w[5.2 6.0], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_match(/safe_constantize/, offenses.first.message)
    assert_fix "ActiveSupport/RenamedMethods", source, source, unsafe: true
    assert_no_offense "ActiveSupport/RenamedMethods", "host.reachable?\nreachable?\nNode.reachable?(other)\n"
  end

  def test_active_support_acronym_regex
    source = "ActiveSupport::Inflector.inflections.acronym_regex\n" \
             "ActiveSupport::Inflector.inflections(:en).acronym_regex\n" \
             "ActiveSupport::Inflector::Inflections.instance.acronym_regex\n"
    offenses = offenses_for("ActiveSupport/RenamedMethods", source)
    assert_equal 3, offenses.size
    assert_equal(%w[5.2 6.0], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_match(/acronyms\.values/, offenses.first.message)
    assert_fix "ActiveSupport/RenamedMethods", source, source, unsafe: true
    assert_no_offense "ActiveSupport/RenamedMethods",
                      "parser.acronym_regex\nActiveSupport::Inflector.inflections.acronyms\n" \
                      "instance.acronym_regex\n"
  end

  private

  # An offense with a fix that --fix leaves alone.
  def assert_no_fix_safe(rule_id, source, path: "app/models/example.rb")
    result = runner(rule_id, fix: :safe).process_source(source, path: path)
    refute_empty result.offenses
    assert_equal source, result.corrected_source
  end
end
