# frozen_string_literal: true

# Rules added after comparing against synvert-snippets-ruby's Rails snippets.
class SynvertParityTest < Minitest::Test
  CONTROLLER = "app/controllers/posts_controller.rb"
  MODEL = "app/models/post.rb"
  CONFIG = "config/environments/production.rb"
  TEST = "test/controllers/posts_controller_test.rb"

  def test_application_job_and_mailer
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(["#{dir}/app/jobs", "#{dir}/app/mailers"])
      File.write("#{dir}/app/jobs/application_job.rb", "")
      assert_fix "ActiveJob/ApplicationJob", "class SyncJob < ActiveJob::Base\nend\n",
                 "class SyncJob < ApplicationJob\nend\n", path: "#{dir}/app/jobs/sync_job.rb"
      assert_no_fix "ActionMailer/ApplicationMailer", "class UserMailer < ActionMailer::Base\nend\n",
                    path: "#{dir}/app/mailers/user_mailer.rb"
    end
  end

  def test_env_to_request_env
    assert_fix "EnvToRequestEnv", "auth = env[\"omniauth.auth\"]\n", "auth = request.env[\"omniauth.auth\"]\n",
               path: CONTROLLER
    assert_no_offense "EnvToRequestEnv", "env = 1\nenv[:a]\nrequest.env\nenv()\n", path: CONTROLLER
  end

  def test_head_options_only
    assert_fix "HeadOptionsOnly", "head status: 406\n", "head 406\n"
    assert_fix "HeadOptionsOnly", "head location: \"/x\"\n", "head :ok, location: \"/x\"\n"
    assert_no_offense "HeadOptionsOnly", "head :ok, location: \"/x\"\n"
  end

  def test_render_template_format
    assert_fix "RenderTemplateFormat", "render template: \"posts/index.json\", layout: false\n",
               "render template: \"posts/index\", layout: false, formats: [:json]\n", path: CONTROLLER
    assert_no_fix "RenderTemplateFormat", "render partial: \"row.html.erb\"\n", path: CONTROLLER
    assert_no_offense "RenderTemplateFormat", "render template: \"posts/index\", formats: [:json]\n"
    assert_no_offense "RenderTemplateFormat", "render template: \"posts/index\"\nrender partial: \"shared/row\"\n"
  end

  def test_params_expect
    source = "params.require(:post).permit(:title, tags: [], comments: [:body], meta: {})\n"
    assert_fix "ParamsExpect", source, source, path: CONTROLLER
    assert_fix "ParamsExpect", source,
               "params.expect(post: [:title, tags: [], comments: [[:body]], meta: {}])\n",
               path: CONTROLLER, unsafe: true
    assert_fix "ParamsExpect", "params.require(:post).permit(:a, items: %w[id _destroy], ids: %i[x])\n",
               "params.expect(post: [:a, items: [[\"id\", \"_destroy\"]], ids: [[:x]]])\n",
               path: CONTROLLER, unsafe: true
  end

  def test_request_options_splat
    assert_fix "RequestOptionsSplat", "get :show, options\n", "get :show, **options\n", path: TEST, unsafe: true
    assert_no_offense "RequestOptionsSplat", "get :show, params: { id: 1 }\nget :show, **options\n", path: TEST
    assert_no_offense "RequestOptionsSplat", "get :show, build_options(1)\nget :show, options.merge(a: 1)\n", path: TEST
  end

  def test_response_parsed_body
    assert_fix "ResponseParsedBody", "data = JSON.parse(response.body)\n", "data = response.parsed_body\n", path: TEST
    assert_fix "ResponseParsedBody", "JSON.parse(@response.body)\n", "@response.parsed_body\n", path: TEST
    assert_no_offense "ResponseParsedBody", "JSON.parse(response.body, symbolize_names: true)\n", path: TEST
    assert_no_offense "ResponseParsedBody", "parser.parse(response.body)\nJSON.parse(request.body)\n", path: TEST
  end

  def test_confirm_to_data
    assert_fix "ConfirmToData", "link_to \"x\", y, confirm: \"Sure?\"\n", "link_to \"x\", y, data: { confirm: \"Sure?\" }\n"
    assert_fix "ConfirmToData", "link_to \"x\", y, confirm: \"Sure?\", data: { id: 1 }\n",
               "link_to \"x\", y, data: { confirm: \"Sure?\", id: 1 }\n"
    assert_fix "ConfirmToData", "submit_tag \"Go\", confirm: \"Sure?\", disable_with: \"...\", class: \"b\"\n",
               "submit_tag \"Go\", class: \"b\", data: { confirm: \"Sure?\", disable_with: \"...\" }\n"
    assert_no_offense "ConfirmToData", "link_to \"x\", y, data: { confirm: \"Sure?\" }\n"
    assert_equal "4.1", offenses_for("ConfirmToData", "link_to \"x\", y, confirm: \"Sure?\"\n").first.removed_in
  end

  def test_ujs_to_turbo
    assert_fix "UjsToTurbo", "link_to \"x\", y, method: :delete, data: { confirm: \"Sure?\" }\n",
               "link_to \"x\", y, data: { turbo_method: :delete, turbo_confirm: \"Sure?\" }\n", unsafe: true
    assert_fix "UjsToTurbo", "link_to \"x\", y, \"data-confirm\" => \"Sure?\", \"data-method\" => :post\n",
               "link_to \"x\", y, \"data-turbo-confirm\" => \"Sure?\", \"data-turbo-method\" => :post\n", unsafe: true
    assert_fix "UjsToTurbo", "f.submit \"Save\", data: { disable_with: \"...\" }\n",
               "f.submit \"Save\", data: { turbo_submits_with: \"...\" }\n", unsafe: true
  end

  def test_ujs_to_turbo_button_to_confirm_goes_on_the_form
    assert_fix "UjsToTurbo", "button_to \"Delete\", c, method: :delete, data: { confirm: \"Sure?\" }\n",
               "button_to \"Delete\", c, method: :delete, form: { data: { turbo_confirm: \"Sure?\" } }\n", unsafe: true
    assert_fix "UjsToTurbo", "button_to \"Go\", c, data: { confirm: \"Sure?\", disable_with: \"...\" }, class: \"b\"\n",
               "button_to \"Go\", c, data: { turbo_submits_with: \"...\" }, class: \"b\", " \
               "form: { data: { turbo_confirm: \"Sure?\" } }\n", unsafe: true
    assert_no_fix "UjsToTurbo", "button_to \"Go\", c, data: { confirm: \"Sure?\" }, form: { id: \"f\" }\n"
  end

  def test_association_options_hash
    assert_fix "AssociationOptionsHash", "has_many :comments, { dependent: :destroy }\n",
               "has_many :comments, dependent: :destroy\n"
    assert_fix "AssociationOptionsHash", "has_many :comments, -> { order(:id) }, {}\n",
               "has_many :comments, -> { order(:id) }\n"
  end

  def test_where_not_multiple
    assert_fix "WhereNotMultiple", "Post.where.not(a: nil, b: 1)\n", "Post.where.not(a: nil).where.not(b: 1)\n"
    assert_fix "WhereNotMultiple", "rel.where&.not(a: 1, b: 2)\n", "rel.where&.not(a: 1)&.where&.not(b: 2)\n"
    assert_no_offense "WhereNotMultiple", "Post.where.not(a: nil)\nPost.where(a: 1).not(b: 2, c: 3)\n"
    assert_no_offense "WhereNotMultiple", "Post.where.not(a: nil, **extra)\n"
  end

  def test_dirty_in_after_callbacks
    source = <<~RUBY
      class Post < ApplicationRecord
        after_save :notify, if: -> { title_changed? }
        before_save :prepare
        after_commit do
          log(changes)
        end

        def notify
          Mailer.call(title_was) if self.body_changed?
        end

        def prepare
          title_changed?
        end
      end
    RUBY
    expected = source.sub("{ title_changed? }", "{ saved_change_to_title? }")
                     .sub("log(changes)", "log(saved_changes)")
                     .sub("Mailer.call(title_was) if self.body_changed?",
                          "Mailer.call(title_before_last_save) if self.saved_change_to_body?")
    assert_fix "DirtyInAfterCallbacks", source, expected, path: MODEL, unsafe: true
    assert_equal 4, offenses_for("DirtyInAfterCallbacks", source, path: MODEL).size
  end

  def test_legacy_model_settings
    assert_fix "LegacyModelSettings", "set_table_name \"legacy_posts\"\n", "self.table_name = \"legacy_posts\"\n"
    assert_no_fix "LegacyModelSettings", "set_table_name { \"legacy_\#{name.underscore}\" }\n"
  end

  def test_dependent_restrict
    assert_fix "DependentRestrict", "has_many :posts, dependent: :restrict\n",
               "has_many :posts, dependent: :restrict_with_exception\n"
  end

  def test_serialized_attributes
    assert_equal 1, offenses_for("SerializedAttributes", "self.class.serialized_attributes\n").size
  end

  def test_migration_class_methods
    assert_fix "MigrationClassMethods", "def self.up\nend\n", "def up\nend\n", path: "db/migrate/1_x.rb"
  end

  def test_after_commit_on
    assert_fix "AfterCommitOn", "after_commit :index, on: :create\n", "after_create_commit :index\n"
    assert_fix "AfterCommitOn", "after_commit :index, on: [:update], if: :x?\n", "after_update_commit :index, if: :x?\n"
    assert_fix "AfterCommitOn", "after_commit :index, on: [:create, :update]\n", "after_save_commit :index\n"
    assert_no_offense "AfterCommitOn", "after_commit :index, on: [:create, :destroy]\n"
  end

  def test_after_commit_on_respects_per_offense_target
    result = runner("AfterCommitOn", target: "rails=5.2").process_source("after_commit :a, on: [:create, :update]\n")
    assert_empty result.offenses
  end

  def test_errors_assign_and_hash_methods
    assert_fix "ErrorsAppend", "errors[:base] = \"bad\"\n", "errors.add(:base, \"bad\")\n"
    assert_fix "ErrorsHashMethods", "post.errors.keys\n", "post.errors.attribute_names\n"
    assert_fix "ErrorsHashMethods", "errors.messages.delete(:x)\n", "errors.delete(:x)\n"
    assert_no_fix "ErrorsHashMethods", "errors.values\n"
  end

  def test_renamed_constants
    assert_fix "RenamedConstants", "begin\nrescue MissingSourceFile\nend\nRAILS_ROOT\n::HashWithIndifferentAccess.new\n",
               "begin\nrescue LoadError\nend\nRails.root\n::ActiveSupport::HashWithIndifferentAccess.new\n"
    assert_fix "RenamedConstants", "class T < ActionController::IntegrationTest; end\n",
               "class T < ActionDispatch::IntegrationTest; end\n"
    assert_no_offense "RenamedConstants", "class HashWithIndifferentAccess; end\nFoo::MissingSourceFile\n"
  end

  def test_renamed_configuration_additions
    assert_fix "RenamedConfiguration", "config.serve_static_assets = true\n",
               "config.public_file_server.enabled = true\n", path: CONFIG
    offense = offenses_for("RenamedConfiguration", "config.serve_static_assets = true\n", path: CONFIG).first
    assert_equal "5.0", offense.removed_in
    assert_includes offense.message, "ignored from 5.0"
    assert_fix "RenamedConfiguration", "ActionController::Base.page_cache_extension = \".html\"\n",
               "ActionController::Base.default_static_extension = \".html\"\n", path: CONFIG
  end

  def test_removed_configuration_versions
    source = "config.whiny_nils = true\nconfig.active_record.legacy_connection_handling = false\n"
    offenses = runner("RemovedConfiguration", target: "rails=5.0").process_source(source, path: CONFIG).offenses
    assert_equal [1], offenses.map(&:line)
    assert_no_fix "RemovedConfiguration", "config.assets.compress = true\n", path: CONFIG
  end

  def test_show_exceptions_and_enable_reloading
    assert_fix "ShowExceptions", "config.action_dispatch.show_exceptions = false\n",
               "config.action_dispatch.show_exceptions = :none\n", path: CONFIG
    assert_fix "EnableReloading", "config.cache_classes = true\n", "config.enable_reloading = false\n", path: CONFIG
    assert_no_offense "EnableReloading", "config.cache_classes = ENV[\"CI\"].present?\n", path: CONFIG
  end

  def test_middleware_strings
    assert_fix "MiddlewareStrings", "config.middleware.insert_before \"Rack::Runtime\", \"Rack::Attack\"\n",
               "config.middleware.insert_before Rack::Runtime, Rack::Attack\n", path: "config/application.rb"
    assert_no_offense "MiddlewareStrings", "config.middleware.use Rack::Attack\n", path: "config/application.rb"
    assert_fix "MiddlewareStrings", "config.middleware.delete :\"Rack::Lock\"\nconfig.middleware.use :Foo\n",
               "config.middleware.delete Rack::Lock\nconfig.middleware.use Foo\n", path: "config/application.rb"
  end

  def test_dalli_store
    assert_fix "DalliStore", "config.cache_store = :dalli_store, \"localhost\"\n",
               "config.cache_store = :mem_cache_store, \"localhost\"\n", path: CONFIG
    assert_no_offense "DalliStore", "STORES = { dalli_store: \"legacy\" }\n", path: CONFIG
  end

  def test_match_without_via
    assert_fix "MatchWithoutVia", "match \"/about\" => \"pages#about\"\n", "get \"/about\" => \"pages#about\"\n",
               path: "config/routes.rb", unsafe: true
    assert_no_offense "MatchWithoutVia", "match \"/x\" => \"y#z\", via: [:get, :post]\n", path: "config/routes.rb"
  end

  def test_dependencies_private_api
    assert_fix "DependenciesPrivateApi", "ActiveSupport::Dependencies.constantize(name)\n", "name.constantize\n"
    assert_fix "DependenciesPrivateApi", "ActiveSupport::Dependencies.safe_constantize(\"A\" + b)\n",
               "(\"A\" + b).safe_constantize\n"
    assert_no_fix "DependenciesPrivateApi", "ActiveSupport::Dependencies.load_missing_constant(A, :B)\n"
    assert_no_offense "DependenciesPrivateApi", "ActiveSupport::Dependencies.search_for_file(\"post\")\n"
  end

  def test_variant_options
    assert_fix "VariantOptions", "image.variant(resize: \"100x100>\")\n", "image.variant(resize_to_limit: [100, 100])\n",
               unsafe: true
    assert_fix "VariantOptions", "video.preview(resize: \"300x\")\n", "video.preview(resize_to_fit: [300, nil])\n",
               unsafe: true
    assert_no_fix "VariantOptions", "image.variant(resize: \"100x100^\", monochrome: true)\n"
  end

  def test_ruby_removed_apis
    assert_fix "FileExists", "File.exists?(path) || Dir.exists?(d)\n", "File.exist?(path) || Dir.exist?(d)\n"
    assert_fix "FixnumBignum", "x.is_a?(Fixnum)\n", "x.is_a?(Integer)\n"
    assert_fix "BigDecimalNew", "BigDecimal.new(\"1.5\")\n", "BigDecimal(\"1.5\")\n"
    assert_no_offense "BigDecimalNew", "klass.new(\"1.5\")\nnew(\"1.5\")\n"
    assert_no_fix "UriEscape", "URI.escape(url)\n"
    assert_no_fix "UriEscape", "::URI.decode(url)\n"
    assert_no_offense "UriEscape", "CGI.escape(url)\nescape(url)\n"
    assert_fix "KernelOpenUri", "open(\"https://example.com\").read\n", "URI.open(\"https://example.com\").read\n"
    assert_no_offense "KernelOpenUri", "open(path)\nFile.open(\"http://x\")\nopen(\"data/http.log\")\n"
  end

  def test_big_decimal_new_without_parentheses
    assert_fix "BigDecimalNew", "BigDecimal.new \"1.5\"\n", "BigDecimal(\"1.5\")\n"
    assert_fix "BigDecimalNew", "x = BigDecimal.new value, 4\n", "x = BigDecimal(value, 4)\n"
    assert_fix "BigDecimalNew", "BigDecimal.new(\"1\")\n", "BigDecimal(\"1\")\n"
    assert_fix "BigDecimalNew", "BigDecimal.new *args, &blk\n", "BigDecimal(*args, &blk)\n"
    # Dropping .new would leave a constant reference.
    assert_no_fix "BigDecimalNew", "BigDecimal.new\n"
  end

  def test_big_decimal_new_with_a_top_level_receiver
    assert_fix "BigDecimalNew", "::BigDecimal.new(\"1\")\n", "BigDecimal(\"1\")\n"
    assert_fix "BigDecimalNew", "::BigDecimal.new \"1\"\n", "BigDecimal(\"1\")\n"
  end

  def test_ujs_to_turbo_keeps_string_data_keys_quoted
    assert_fix "UjsToTurbo", "link_to \"x\", y, data: { \"confirm\" => \"Sure?\" }\n",
               "link_to \"x\", y, data: { \"turbo_confirm\" => \"Sure?\" }\n", unsafe: true
  end

  def test_confirm_to_data_fills_an_empty_data_hash_and_skips_a_variable
    assert_fix "ConfirmToData", "link_to \"x\", y, confirm: \"Sure?\", data: {}\n",
               "link_to \"x\", y, data: { confirm: \"Sure?\" }\n"
    assert_no_fix "ConfirmToData", "link_to \"x\", y, confirm: \"Sure?\", data: opts\n"
  end

  def test_after_commit_on_needs_literal_events
    assert_no_offense "AfterCommitOn", "after_commit :index\n"
    assert_no_offense "AfterCommitOn", "after_commit :index, on: events\n"
    assert_no_offense "AfterCommitOn", "after_commit :index, on: [:create, kind]\n"
  end

  def test_dirty_in_after_callbacks_follows_arrays_and_conditions
    source = <<~RUBY
      class Post < ApplicationRecord
        after_save [:notify], if: :publish?
        after_commit ->(post) { title_changed? }

        def notify
          title_changed?
        end

        def publish?
          body_changed?
        end
      end
    RUBY
    assert_equal 3, offenses_for("DirtyInAfterCallbacks", source, path: MODEL).size
    assert_no_offense "DirtyInAfterCallbacks", "class Empty < ApplicationRecord\nend\n", path: MODEL
    # Callback objects and options other than if:/unless: name no methods to scan.
    assert_no_offense "DirtyInAfterCallbacks", <<~RUBY, path: MODEL
      class Post < ApplicationRecord
        after_save Auditor.new
        after_commit :sync, on: :update

        def update
          title_changed?
        end
      end
    RUBY
  end
end
