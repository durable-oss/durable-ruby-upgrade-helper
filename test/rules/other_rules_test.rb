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
    assert_fix "FixturePaths", "self.fixture_path = [\"a\", \"b\"]\n", "self.fixture_paths = [\"a\", \"b\"]\n",
               path: "test/test_helper.rb"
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
    assert_no_offense "ObsoleteGems", "spec.gem \"quiet_assets\"\ngem ENV.fetch(\"EXTRA_GEM\")\n", path: "Gemfile"
  end

  def test_obsolete_gems_only_in_gemfiles
    assert_no_offense "ObsoleteGems", "gem \"quiet_assets\"\n", path: "lib/foo.rb"
  end

  def test_resource_param_colon
    path = "config/routes.rb"
    source = "resources :users, param: \"name/:sneaky\"\nresource :profile, param: :\"a:b\"\n" \
             "resources :posts, param: \"\#{prefix}:id\"\n"
    assert_equal 3, offenses_for("ResourceParamColon", source, path: path).size
    assert_no_offense "ResourceParamColon", "resources :users, param: :name\nresources :posts\n", path: path
    assert_no_offense "ResourceParamColon", "resources :users, param: key_name\n", path: path
    assert_no_offense "ResourceParamColon", "resources :users, param: \"a:b\"\n", path: "app/models/x.rb"
  end

  def test_string_negative_limit
    assert_fix "StringNegativeLimit", "name.first(-2)\ntitle.last(-1).strip\n", "name[0...-2]\ntitle[1..].strip\n",
               unsafe: true
    assert_fix "StringNegativeLimit", "name.first(-2)\n", "name.first(-2)\n"
    assert_no_fix "StringNegativeLimit", "name&.first(-2)\n"
    assert_equal(%w[6.0 6.1], offenses_for("StringNegativeLimit", "s.last(-3)\n").map { |o| [o.deprecated_in, o.removed_in] }.first)
    assert_no_offense "StringNegativeLimit", "s.first(2)\ns.last\nfirst(-1)\ns.first(n)\nitems.first(-n)\n"
  end

  def test_removed_configuration_secret_token
    path = "config/initializers/secret_token.rb"
    source = "Blog::Application.config.secret_token = \"abc\"\nRails.application.config.secret_token = ENV[\"T\"]\n"
    assert_fix "Rails/RemovedConfiguration", source, "", path: path
    offense = offenses_for("Rails/RemovedConfiguration", source, path: path).first
    assert_equal(%w[5.2 6.0], [offense.deprecated_in, offense.removed_in])
  end

  def test_removed_configuration_finalize_compiled_template_methods
    source = "config.action_view.finalize_compiled_template_methods = false\n" \
             "ActionView::Template.finalize_compiled_template_methods = false\n"
    offenses = offenses_for("Rails/RemovedConfiguration", source, path: "config/environments/test.rb")
    assert_equal(2, offenses.size)
    assert(offenses.all? { |o| o.removed_in == "6.1" })
  end

  def test_config_ru_application_class
    assert_fix "ConfigRuApplicationClass", "require_relative \"config/environment\"\nrun Blog::Application\n",
               "require_relative \"config/environment\"\nrun Rails.application\n", path: "config.ru"
    assert_fix "ConfigRuApplicationClass", "run ::Admin::Application\n", "run Rails.application\n", path: "config.ru"
    assert_no_offense "ConfigRuApplicationClass", "run Rails.application\nrun MyRackApp\nrun Blog::Application.new\n",
                      path: "config.ru"
    assert_no_offense "ConfigRuApplicationClass", "run Blog::Application\n", path: "lib/tasks/x.rb"
  end

  def test_capify
    assert_fix "Capify", "gem \"capistrano\"\ncapify!\n", "gem \"capistrano\"\nrun \"capify .\"\n",
               path: "template.rb"
    assert_no_offense "Capify", "deployer.capify!\ncapify!(:x)\n", path: "template.rb"
  end

  def test_renamed_constants_parameter_filter
    assert_fix "Rails/RenamedConstants", "f = ActionDispatch::Http::ParameterFilter.new([:password])\n",
               "f = ActiveSupport::ParameterFilter.new([:password])\n"
    offense = offenses_for("Rails/RenamedConstants", "ActionDispatch::Http::ParameterFilter\n").first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
  end

  def test_removed_configuration_return_only_media_type_on_content_type
    path = "config/application.rb"
    assert_fix "Rails/RemovedConfiguration",
               "config.action_dispatch.return_only_media_type_on_content_type = false\n" \
               "ActionDispatch::Response.return_only_media_type_on_content_type = false\n", "", path: path
    kept = "config.action_dispatch.return_only_media_type_on_content_type = true\n"
    assert_fix "Rails/RemovedConfiguration", kept, kept, path: path, unsafe: true
    assert_match(/changes behavior/, offenses_for("Rails/RemovedConfiguration", kept, path: path).first.message)
  end

  def test_removed_configuration_return_false_on_aborted_enqueue
    path = "config/application.rb"
    assert_fix "Rails/RemovedConfiguration", "config.active_job.return_false_on_aborted_enqueue = true\n", "", path: path
    kept = "config.active_job.return_false_on_aborted_enqueue = false\n"
    assert_fix "Rails/RemovedConfiguration", kept, kept, path: path, unsafe: true
    offense = offenses_for("Rails/RemovedConfiguration", kept, path: path).first
    assert_equal(%w[6.1 7.0], [offense.deprecated_in, offense.removed_in])
  end

  def test_logger_after_initialize
    source = "class AppLogger < Logger\n  include ActiveSupport::LoggerThreadSafeLevel\n\n  " \
             "def initialize(*)\n    super\n    after_initialize\n  end\nend\n"
    assert_fix "LoggerAfterInitialize", source, source.sub("    after_initialize\n", ""), path: "lib/app_logger.rb"
    assert_no_offense "LoggerAfterInitialize",
                      "after_initialize :set_defaults\nafter_initialize { self.a ||= 1 }\n" \
                      "config.after_initialize do\nend\n"
  end

  def test_i18n_fallbacks_default_locale
    path = "config/application.rb"
    assert_fix "I18nFallbacksDefaultLocale",
               "config.i18n.fallbacks = { de: :en }\nconfig.i18n.fallbacks = []\nconfig.i18n.fallbacks = [{ fr: :de }]\n",
               "config.i18n.fallbacks = [I18n.default_locale, { de: :en }]\nconfig.i18n.fallbacks = [I18n.default_locale]\n" \
               "config.i18n.fallbacks = [I18n.default_locale, { fr: :de }]\n", path: path, unsafe: true
    assert_fix "I18nFallbacksDefaultLocale", "config.i18n.fallbacks = [de: :en]\n",
               "config.i18n.fallbacks = [I18n.default_locale, de: :en]\n", path: path, unsafe: true
    offense = offenses_for("I18nFallbacksDefaultLocale", "config.i18n.fallbacks = {}\n", path: path).first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
    assert_no_offense "I18nFallbacksDefaultLocale",
                      "config.i18n.fallbacks = true\nconfig.i18n.fallbacks = [:en]\nconfig.i18n.fallbacks = [:en, { de: :fr }]\n" \
                      "x.fallbacks = { de: :en }\n", path: path
  end

  def test_removed_configuration_represent_boolean_as_integer
    path = "config/application.rb"
    source = "config.active_record.sqlite3.represent_boolean_as_integer = true\n"
    offense = offenses_for("Rails/RemovedConfiguration", source, path: path).first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
    assert_fix "Rails/RemovedConfiguration", source, "", path: path
    kept = "config.active_record.sqlite3.represent_boolean_as_integer = false\n"
    assert_fix "Rails/RemovedConfiguration", kept, kept, path: path, unsafe: true
    assert_match(/update_all/, offenses_for("Rails/RemovedConfiguration", kept, path: path).first.message)
  end

  def test_removed_configuration_allow_unsafe_raw_sql
    path = "config/application.rb"
    offense = offenses_for("Rails/RemovedConfiguration", "config.active_record.allow_unsafe_raw_sql = :deprecated\n",
                           path: path).first
    assert_equal(%w[6.1 7.0], [offense.deprecated_in, offense.removed_in])
    assert_match(/Arel\.sql/, offense.message)
  end

  def test_unsafe_raw_sql
    assert_fix "UnsafeRawSql",
               "Post.order(\"COALESCE(a, b) DESC\")\nscope :x, -> { reorder(\"CASE WHEN a THEN 1 END\") }\n" \
               "Post.pluck(\"price * quantity\")\nPost.order([\"id\", \"RANDOM() * 2\"])\n",
               "Post.order(Arel.sql(\"COALESCE(a, b) DESC\"))\nscope :x, -> { reorder(Arel.sql(\"CASE WHEN a THEN 1 END\")) }\n" \
               "Post.pluck(Arel.sql(\"price * quantity\"))\nPost.order([\"id\", Arel.sql(\"RANDOM() * 2\")])\n"
    offense = offenses_for("UnsafeRawSql", "Post.order(\"\#{col} \#{dir}\")\n").first
    assert_match(/request input/, offense.message)
    assert_equal(%w[5.2 6.1], [offense.deprecated_in, offense.removed_in])
    assert_no_offense "UnsafeRawSql", <<~RUBY
      Post.order("title DESC, posts.id")
      Post.order("created_at DESC NULLS LAST")
      Post.order('"posts"."id" ASC')
      Post.order("`posts`.`id`")
      Post.order(Arel.sql("RANDOM()"))
      Post.order(:title, id: :desc)
      Post.pluck("id", "posts.title AS t", "count(id)", "lower(name)")
      Post.pick("max(id)")
      Post.pluck("payload::jsonb")
      Post.order("RANDOM()")
      Post.order("LENGTH(title) DESC")
      Post.pluck("DISTINCT author_id")
    RUBY
  end

  def test_active_storage_combine_options
    assert_fix "CombineOptions",
               "image_tag user.avatar.variant(combine_options: { resize: \"100x100^\", gravity: \"center\" }, format: :png)\n",
               "image_tag user.avatar.variant(resize: \"100x100^\", gravity: \"center\", format: :png)\n",
               path: "app/helpers/users_helper.rb"
    assert_no_fix "CombineOptions", "file.variant(combine_options: opts)\n"
    assert_no_offense "CombineOptions", "file.variant(resize_to_limit: [100, 100])\n"
  end

  def test_active_storage_downloading
    source = "class Analyzer\n  include ActiveStorage::Downloading\n\n  def metadata\n    " \
             "download_blob_to_tempfile do |file|\n      read(file)\n    end\n  end\nend\n"
    expected = "class Analyzer\n\n  def metadata\n    blob.open do |file|\n      read(file)\n    end\n  end\nend\n"
    assert_fix "Downloading", source, expected, path: "app/analyzers/analyzer.rb", unsafe: true
    assert_fix "Downloading", source, source, path: "app/analyzers/analyzer.rb"
    offense = offenses_for("Downloading", source, path: "app/analyzers/analyzer.rb").first
    assert_equal(%w[6.0 6.1], [offense.deprecated_in, offense.removed_in])
    assert_no_offense "Downloading", "include Comparable\nblob.open { |f| f }\nx.download_blob_to_tempfile { }\n"
    assert_no_fix "Downloading", "include ActiveStorage::Downloading, Comparable\n", path: "app/analyzers/analyzer.rb"
  end

  def test_mailgun_api_key
    source = "key = ENV[\"MAILGUN_INGRESS_API_KEY\"]\nRails.application.credentials.dig(:action_mailbox, :mailgun_api_key)\n" \
             "Rails.application.credentials.action_mailbox.mailgun_api_key\n"
    offenses = offenses_for("MailgunApiKey", source, path: "config/initializers/mailbox.rb")
    assert_equal 3, offenses.size
    assert_equal(%w[6.1 7.0], [offenses.first.deprecated_in, offenses.first.removed_in])
    assert_match(/MAILGUN_INGRESS_SIGNING_KEY/, offenses.first.message)
    assert_no_offense "MailgunApiKey", "ENV[\"MAILGUN_INGRESS_SIGNING_KEY\"]\nENV[\"MAILGUN_API_KEY\"]\n"
  end
end
