# frozen_string_literal: true

class OtherRulesTest < Minitest::Test
  CONFIG = "config/application.rb"

  def test_to_formatted_string
    assert_fix "ToFormattedString", "Time.now.to_s(:db)\n", "Time.now.to_fs(:db)\n"
    assert_no_offense "ToFormattedString", "5.to_s(2)\nx.to_s\nto_s(:db)\n"
  end

  def test_alias_method_chain
    assert_equal 1, offenses_for("AliasMethodChain", "alias_method_chain :save, :audit\n").size
  end

  def test_deprecation_singleton
    assert_equal 1, offenses_for("DeprecationSingleton", "ActiveSupport::Deprecation.warn(\"x\")\n").size
    assert_no_offense "DeprecationSingleton", "MyLib.deprecator.warn(\"x\")\n"
  end

  def test_deliver_now
    assert_fix "DeliverNow", "UserMailer.welcome(u).deliver\n", "UserMailer.welcome(u).deliver_now\n"
    assert_fix "DeliverNow", "Admin::ReportMailer.daily.deliver!\n", "Admin::ReportMailer.daily.deliver_now!\n"
    assert_no_offense "DeliverNow", "package.deliver\n"
    offense = offenses_for("DeliverNow", "UserMailer.welcome(u).deliver\n", target: "rails=8.1").first
    assert_equal ["4.2", nil], [offense.deprecated_in, offense.removed_in]
  end

  def test_secrets
    assert_equal 1, offenses_for("Secrets", "Rails.application.secrets.api_key\n").size
    assert_no_offense "Secrets", "Rails.application.credentials.api_key\n"
  end

  def test_renamed_configuration
    assert_fix "RenamedConfiguration", "config.serve_static_files = true\n",
               "config.public_file_server.enabled = true\n", path: CONFIG
    assert_fix "RenamedConfiguration", "Rails.application.config.static_cache_control = \"public\"\n",
               "Rails.application.config.public_file_server.headers = { \"Cache-Control\" => \"public\" }\n",
               path: CONFIG
  end

  def test_raise_on_missing_translations
    assert_fix "RaiseOnMissingTranslations", "config.action_view.raise_on_missing_translations = true\n",
               "config.i18n.raise_on_missing_translations = true\n", path: CONFIG
  end

  def test_fixture_paths
    assert_fix "FixturePaths", "config.fixture_path = \"spec/fixtures\"\n",
               "config.fixture_paths = [\"spec/fixtures\"]\n", path: "spec/rails_helper.rb"
  end

  def test_removed_configuration_deletes_line
    source = "a = 1\n  config.active_record.whitelist_attributes = true # old\nb = 2\n"
    assert_fix "RemovedConfiguration", source, "a = 1\nb = 2\n", path: CONFIG
  end

  def test_removed_configuration_at_start_of_file
    assert_fix "RemovedConfiguration", "config.active_record.raise_in_transactional_callbacks = true\nx\n",
               "x\n", path: CONFIG
  end

  def test_removed_settings_delete_only_when_behavior_is_kept
    assert_fix "RemovedConfiguration", "a\nconfig.action_controller.urlsafe_csrf_tokens = true\n", "a\n", path: CONFIG
    offense = offenses_for("RemovedConfiguration", "config.action_controller.urlsafe_csrf_tokens = false\n",
                           path: CONFIG).first
    assert_nil offense.correction
    assert_includes offense.message, "changes behavior"
    assert_fix "RemovedConfiguration", "a\nRails.application.config.enable_dependency_loading = true\n", "a\n",
               path: CONFIG
    offense = offenses_for("RemovedConfiguration", "config.enable_dependency_loading = true\n", path: CONFIG).first
    assert_equal ["7.1", "7.2"], [offense.deprecated_in, offense.removed_in]
  end

  def test_removed_settings_on_class_receivers
    assert_fix "RemovedConfiguration", "a\nActiveRecord::Base.legacy_connection_handling = false\n", "a\n", path: CONFIG
    offense = offenses_for("RemovedConfiguration", "ActiveRecord.legacy_connection_handling = true\n", path: CONFIG).first
    assert_nil offense.correction
    assert_includes offense.message, "connection handling"
    assert_no_offense "RemovedConfiguration", "Foo.legacy_connection_handling = true\n", path: CONFIG
  end

  def test_removed_settings_with_hint_only_report
    assert_no_fix "RemovedConfiguration", "config.threadsafe!\n", path: CONFIG
    assert_no_fix "RemovedConfiguration", "config.action_mailer.preview_path = \"spec/previews\"\n", path: CONFIG
  end

  def test_renamed_settings
    assert_fix "RenamedConfiguration", "config.active_record.error_on_ignored_order_or_limit = true\n",
               "config.active_record.error_on_ignored_order = true\n", path: CONFIG
    assert_fix "RenamedConfiguration", "  config.active_record.partial_writes = false\n",
               "  config.active_record.partial_inserts = false\n  config.active_record.partial_updates = false\n",
               path: CONFIG
    assert_fix "RenamedConfiguration", "ActiveRecord::Base.partial_writes = true\n",
               "ActiveRecord::Base.partial_inserts = true\nActiveRecord::Base.partial_updates = true\n", path: CONFIG
  end

  def test_renamed_constants_added_from_changelogs
    assert_fix "RenamedConstants", "respond_to Mime::HTML, Mime::JSON\nx = RAILS_CACHE\n",
               "respond_to Mime[:html], Mime[:json]\nx = Rails.cache\n"
    assert_fix "RenamedConstants", "class P < ActiveSupport::BasicObject; end\n", "class P < BasicObject; end\n"
    assert_fix "RenamedConstants", "ActiveSupport::SecureRandom.hex(3)\n", "SecureRandom.hex(3)\n"
    assert_fix "RenamedConstants", "Fixtures.identify(:editor)\n", "ActiveRecord::Fixtures.identify(:editor)\n",
               target: "rails=3.2"
    assert_fix "RenamedConstants", "Fixtures.identify(:editor)\n", "ActiveRecord::FixtureSet.identify(:editor)\n"
    assert_no_offense "RenamedConstants", "class Fixtures; end\n"
    log = offenses_for("RenamedConstants", "ActiveSupport::BufferedLogger.new(x)\n").first
    assert_equal ["4.0", "4.0"], [log.deprecated_in, log.removed_in]
    assert_fix "RenamedConstants", "rescue_from ActionDispatch::ParamsParser::ParseError\n",
               "rescue_from ActionDispatch::Http::Parameters::ParseError\n"
    assert_no_offense "RenamedConstants", "Mime::Type.lookup(x)\nMime::ALL\n"
  end

  def test_removed_requires
    source = "require \"active_support/core_ext/hash/compact\"\n" \
             "require 'active_support/core_ext/range/include_range'\nrequire \"json\"\n"
    assert_fix "RemovedRequires", source, "require 'active_support/core_ext/range/compare_range'\nrequire \"json\"\n"
    offense = offenses_for("RemovedRequires", "require \"rails/console/app.rb\"\n").first
    assert_equal %w[8.0 8.0], [offense.deprecated_in, offense.removed_in]
    assert_no_offense "RemovedRequires", "x.require \"rails/console/app\"\nrequire path\n"
  end

  def test_use_sha1_digests_true_keeps_sha1
    assert_fix "RemovedConfiguration", "config.active_support.use_sha1_digests = true\n",
               "config.active_support.hash_digest_class = ::Digest::SHA1\n", path: CONFIG
    assert_fix "RemovedConfiguration", "x\nconfig.active_support.use_sha1_digests = false\n", "x\n", path: CONFIG
  end

  def test_classic_autoloader_reports_only
    assert_no_fix "RemovedConfiguration", "config.autoloader = :classic\n", path: CONFIG
  end

  def test_obsolete_gems
    assert_fix "ObsoleteGems", "gem \"rails\"\ngem \"quiet_assets\", group: :development\n",
               "gem \"rails\"\n", path: "Gemfile"
    assert_no_fix "ObsoleteGems", "gem \"protected_attributes\"\n", path: "Gemfile"
  end

  def test_obsolete_gems_only_in_gemfiles
    assert_no_offense "ObsoleteGems", "gem \"quiet_assets\"\n", path: "lib/foo.rb"
  end
end
