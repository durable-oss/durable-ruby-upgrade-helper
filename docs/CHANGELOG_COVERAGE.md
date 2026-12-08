# Rails CHANGELOG coverage

Every Rails CHANGELOG entry from 4.0 to 8.1 that mentions a deprecation or
removal, sorted by whether a rule covers it. Entries were filtered by keyword
and triaged by hand (with model help); verdicts can be wrong, so check the
CHANGELOG before writing a rule.

| Rails | Entries | Covered | Partial | Candidate | Not detectable |
|---|---|---|---|---|---|
| 4.0 | 92 | 18 | 4 | 39 | 31 |
| 4.1 | 83 | 6 | 1 | 41 | 35 |
| 4.2 | 43 | 3 | 0 | 23 | 17 |
| 5.0 | 110 | 15 | 3 | 46 | 46 |
| 5.1 | 111 | 12 | 4 | 57 | 38 |
| 5.2 | 37 | 0 | 0 | 15 | 22 |
| 6.0 | 70 | 3 | 2 | 33 | 32 |
| 6.1 | 107 | 5 | 1 | 52 | 49 |
| 7.0 | 97 | 9 | 0 | 50 | 38 |
| 7.1 | 77 | 4 | 3 | 43 | 27 |
| 7.2 | 81 | 4 | 2 | 58 | 17 |
| 8.0 | 35 | 1 | 0 | 26 | 8 |
| 8.1 | 34 | 0 | 0 | 21 | 13 |
| all | 977 | 80 | 20 | 504 | 373 |

## Covered

- `ActionController/EnvToRequestEnv`: 5.1 actionpack (removal)
- `ActionController/FilterToAction`: 4.0 actionpack (deprecation), 5.0 actionpack (deprecation)
- `ActionController/HeadOptionsOnly`: 5.0 actionpack (deprecation), 5.1 actionpack (removal)
- `ActionController/HttpPositionalArguments`: 5.1 actionpack (removal)
- `ActionController/RedirectToBack`: 5.0 actionpack (deprecation), 5.1 actionpack (removal)
- `ActionController/RenderNothing`: 5.0 actionpack (deprecation), 5.1 actionpack (removal)
- `ActionController/RenderText`: 5.1 actionpack (removal)
- `ActionController/RespondWith`: 5.0 actionpack (removal)
- `ActionMailer/DeliverNow`: 4.2 actionmailer (deprecation), 5.0 actionmailer (removal)
- `ActionView/ConfirmToData`: 4.0 actionpack (deprecation)
- `ActiveModel/ErrorsAddOn`: 5.0 activemodel (deprecation)
- `ActiveModel/ErrorsHashMethods`: 7.0 activemodel (removal)
- `ActiveRecord/BaseConfigMoved`: 7.1 activerecord (removal)
- `ActiveRecord/DependentRestrict`: 4.1 activerecord (removal)
- `ActiveRecord/DynamicFinders`: 4.0 activerecord (deprecation)
- `ActiveRecord/EnumKeywordArguments`: 7.2 activerecord (deprecation), 8.0 activerecord (removal)
- `ActiveRecord/FinderOptions`: 4.0 activerecord (deprecation)
- `ActiveRecord/LambdaScope`: 4.1 activerecord (removal)
- `ActiveRecord/MigrationVersion`: 5.0 activerecord (deprecation)
- `ActiveRecord/SerializeCoder`: 7.2 activerecord (removal)
- `ActiveRecord/SerializedAttributes`: 4.2 activerecord (deprecation), 5.0 activerecord (removal)
- `ActiveRecord/UpdateAttributes`: 4.0 activerecord (deprecation), 6.0 activerecord (deprecation), 6.1 activerecord (removal)
- `ActiveRecord/WhereNotMultiple`: 6.0 activerecord (deprecation)
- `ActiveSupport/AliasMethodChain`: 5.0 activesupport (deprecation), 5.1 activesupport (removal)
- `ActiveSupport/ToFormattedString`: 7.0 activesupport (deprecation), 7.1 activesupport (removal)
- `Bundler/ObsoleteGems`: 5.0 activerecord (removal)
- `Rails/RaiseOnMissingTranslations`: 6.1 actionview (deprecation), 7.0 actionpack (removal)
- `Rails/RemovedConfiguration`: 4.0 actionpack (removal), 4.0 activerecord (deprecation), 4.0 railties (removal), 4.1 activerecord (removal), 4.1 railties (removal), 6.0 activerecord (deprecation), 6.1 activerecord (removal), 6.1 activesupport (deprecation), 6.1 railties (deprecation), 7.0 activerecord (deprecation), 7.0 activesupport (removal)
- `Rails/RenamedConfiguration`: 4.0 actionpack (deprecation), 4.1 actionpack (removal), 4.2 railties (deprecation), 5.0 railties (deprecation), 5.0 railties (removal), 5.1 railties (removal)
- `Rails/RenamedConstants`: 4.0 actionpack (deprecation), 4.1 actionpack (removal), 5.0 activesupport (deprecation), 5.1 activesupport (deprecation), 5.1 activesupport (removal)
- `Rails/Secrets`: 7.1 railties (deprecation), 7.2 railties (removal)
- `Rails/ShowExceptions`: 7.2 actionpack (removal)

## Partly covered

- **4.0 activerecord** `ActiveRecord/AttrAccessible`: Mass-assignment security removed; options dropped from new/create/update_attributes. Missing: `Model.new(attrs, without_protection: true) / Model.create(attrs, as: :admin) / record.update_attributes(attrs, as: :admin) / assign_attributes(attrs, without_protection: true)` → `drop the as:/without_protection: option (use strong parameters)`
- **4.0 activerecord** `ActiveRecord/SerializedAttributes`: serialized_attributes and _attr_readonly instance readers deprecated (class-only). Missing: `record._attr_readonly (instance receiver)` → `self.class._attr_readonly`
- **4.0 activerecord** `ActiveRecord/LambdaScope`: Eager-evaluated scopes (scope/default_scope without callable) deprecated. Missing: `default_scope where(...) / default_scope order(...) (non-block, non-callable argument)` → `default_scope { where(...) }`
- **4.0 activerecord** `Rails/RemovedConfiguration`: IdentityMap removed. Missing: `ActiveRecord::IdentityMap (constant, e.g. ActiveRecord::IdentityMap.use { } / .enabled =)`
- **4.1 activerecord** `Rails/RenamedConstants`: ActiveRecord::Fixtures.find_table_name removed for default_fixture_model_name. Missing: `ActiveRecord::Fixtures.find_table_name(...)` → `ActiveRecord::FixtureSet.default_fixture_model_name(...)`
- **5.0 actionpack** `Rails/MiddlewareStrings`: String/symbol middleware class names deprecated; use constants. Missing: `config.middleware.use :SomeMiddleware   # Symbol argument` → `config.middleware.use SomeMiddleware`
- **5.0 activemodel** `ActiveModel/ErrorsAppend`: ActiveModel::Errors#get, #set, #[]= deprecated. Missing: `errors.get(:attr) / errors.set(:attr, [msgs])` → `errors[:attr] / errors.add(:attr, msg)`
- **5.0 activerecord** `Rails/RemovedConfiguration`: ActiveRecord::Base.errors_in_transactional_callbacks= deprecated. Missing: `ActiveRecord::Base.raise_in_transactional_callbacks = true` → `delete the line`
- **5.1 actionpack** `Rails/MiddlewareStrings`: String/symbol middleware names removed. Missing: `config.middleware.use :SomeMiddleware` → `config.middleware.use SomeMiddleware`
- **5.1 actionpack** `ActionController/FilterToAction`: skip_action_callback and all *_filter methods removed. Missing: `skip_action_callback :foo` → `skip_before_action :foo (or after/around)`
- **5.1 activemodel** `ActiveModel/ErrorsAddOn`: Errors#get, #set, #[]=, add_on_empty, add_on_blank removed. Missing: `errors.get(:attr) / errors.set(:attr, msgs)` → `errors[:attr] / errors.add(:attr, msg)`
- **5.1 activerecord** `Rails/RemovedConfiguration`: raise_in_transactional_callbacks configuration removed. Missing: `ActiveRecord::Base.raise_in_transactional_callbacks = true` → `delete the line`
- **6.0 activerecord** `ActiveRecord/WhereNotMultiple`: where.not with nested relation hash also deprecated as NOR. Missing: `Model.where.not(association: { a: 1, b: 2 })  # single key, nested hash with several conditions` → `Model.where.not(association: { a: 1 }).where.not(association: { b: 2 })`
- **6.0 activestorage** `ActiveStorage/VariantOptions`: Use ImageProcessing for variants; deprecate MiniMagick backend; prefer resize_to_* macros. Missing: `blob.variant(combine_options: { ... })` → `flat ImageProcessing options (resize_to_limit:, ...)`
- **6.1 activemodel** `ActiveModel/ErrorsHashMethods`: ActiveModel::Errors becomes Error objects; hash-style methods deprecated. Missing: `errors.to_xml / errors.each { |attr, msg| } / errors.messages[:a] = x / errors.details[:a].clear` → `errors.each { |error| } / errors.add / errors.delete`
- **7.1 activerecord** `Rails/FixturePaths`: TestFixtures#fixture_path deprecated in favor of fixture_paths. Missing: `fixture_path  # reader, e.g. "#{fixture_path}/file.csv"` → `fixture_paths.first`
- **7.1 activerecord** `Rails/RemovedConfiguration`: Removed ActiveRecord.legacy_connection_handling. Missing: `ActiveRecord.legacy_connection_handling = x`
- **7.1 activesupport** `ActiveSupport/DeprecationSingleton`: Deprecate ActiveSupport::Deprecation singleton usage. Missing: `ActiveSupport::Deprecation.disallowed_warnings = [...]  # also disallowed_behavior=, debug=, other singleton methods` → `Rails.application.deprecators.disallowed_warnings = [...]`
- **7.2 activerecord** `Rails/FixturePaths`: Removed TestFixtures.fixture_path. Missing: `fixture_path  # reader` → `fixture_paths.first`
- **7.2 activesupport** `ActiveSupport/DeprecationSingleton`: Removed ActiveSupport::Deprecation delegation to singleton instance. Missing: `ActiveSupport::Deprecation.disallowed_warnings = [...]  # and other singleton methods not in rule list` → `Rails.application.deprecators.disallowed_warnings = [...]`

## Candidates: application code (343)

### Rails 4.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `class X < ActiveResource::Base / config.active_resource.*` | `add the activeresource gem` |  | 4.0 | none | high | Report-only: Gemfile must gain activeresource. |
| `config.threadsafe!` | `config.eager_load = true (plus config.cache_classes = true / config.allow_concurrency as needed)` | 4.0 | 4.1 | unsafe | high | Unique call; threadsafe! also set other flags, so review. Removed 4.1. |
| `ActiveSupport::BufferedLogger (constant, e.g. ActiveSupport::BufferedLogger.new(...))` | `ActiveSupport::Logger` | 4.0 | 4.1 | safe | high | Common in old config/environments/*.rb. Removed 4.1. |
| `Mod.local_constant_names` | `Mod.local_constants.map(&:to_s)` | 4.0 | 4.1 | safe | high | local_constants returns symbols; map(&:to_s) keeps old string result. Removed 4.1. |
| `ActiveSupport::BasicObject (constant, e.g. class X < ActiveSupport::BasicObject)` | `ActiveSupport::ProxyObject` | 4.0 | 4.1 | safe | high | Constant rename. Removed 4.1. (ProxyObject itself deprecated in 7.2.) |
| `date.to_time_in_current_zone` | `date.in_time_zone` | 4.0 | 4.1 | safe | high | Unique method name; no FP. Removed 4.1. |
| `Time.time_with_datetime_fallback(...) / Time.utc_time(...) / Time.local_time(...)` | `Time.utc(...) / Time.local(...) (time_with_datetime_fallback: Time.utc or Time.local per first arg)` | 4.0 | 4.1 | unsafe | high | utc_time/local_time -> utc/local is a straight rename; time_with_datetime_fallback takes a :utc/:local first arg. Removed 4.1. |
| `ActiveSupport::FrozenObjectError (constant, e.g. rescue ActiveSupport::FrozenObjectError)` | `RuntimeError` |  | 4.0 | safe | high | Constant rename. |
| `assert_present(obj) / assert_blank(obj)` | `assert obj.present? / assert obj.blank?` | 4.0 | 4.1 | safe | high | Test-only. Changelog text swaps present/blank by mistake; map present->present?. Removed 4.1. |
| `obj.in?(a, b, ...) (2+ args)` | `obj.in?([a, b, ...])` | 4.0 |  | safe | high | Arity check is exact. |
| `has_many/has_and_belongs_to_many ..., finder_sql: ..., counter_sql: ..., insert_sql: ..., delete_sql: ...` | `scope lambda on the association (has_many :x, -> { ... }) or has_many :through` | 4.0 | 4.1 | none | high | Option keys are unambiguous on association macros. Deprecated 4.0, removed 4.1. |
| `Model.scoped / relation.scoped` | `Model.all` | 4.0 |  | safe | high | Model.all(options) is covered by ActiveRecord/FinderOptions; relation.all returning an array is not syntactically distinguishable. |
| `relation.count(distinct: true) / count(:col, distinct: true)` | `relation.distinct.count / relation.distinct.count(:col)` | 4.0 | 4.1 | safe | high | Exact keyword match; low FP. Deprecated 4.0, removed 4.1. |
| `ActionController::RecordIdentifier.dom_id(record) / ActionController::RecordIdentifier.dom_class(record); dom_id/dom_class called in a controller` | `ActionView::RecordIdentifier.dom_id(record) (or include ActionView::RecordIdentifier in the controller)` | 4.0 | 4.1 | safe | high | Constant rewrite is safe; bare dom_id inside app/controllers needs an include instead (report only). Removed in 4.1. |
| `image_tag(src, mouseover: ...)` |  |  | 4.0 | none | high | Option key is exact; use JS/CSS hover instead. |
| `link_to_function(name, js, ...) / button_to_function(name, js, ...)` | `link_to(name, "#", onclick: "<js>; return false") / button_tag(name, type: "button", onclick: js)` | 4.0 |  | unsafe | high | Common in ERB of old apps; changelog suggests UJS or onclick:. Removed 4.1 (no separate entry in this slice). |
| `grouped_options_for_select(grouped, selected, "Prompt text") (positional 3rd arg that is a string/true)` | `grouped_options_for_select(grouped, selected, prompt: "Prompt text")` | 4.0 | 4.1 | safe | high | Third positional non-hash arg is unambiguous. Deprecated 4.0, removed 4.1. |
| `Rack::SSL (constant, e.g. config.middleware.use Rack::SSL)` | `config.force_ssl = true (ActionDispatch::SSL)` |  | 4.0 | unsafe | medium | Rack::SSL comes from the rack-ssl gem; still works if that gem is bundled. |
| `config.assets.manifest = ...` |  |  | 4.0 | safe | medium | Delete the line; unsupported by sprockets-rails. |
| `ActiveSupport::JSON::Variable (constant)` |  | 4.0 | 4.1 | none | medium | Define as_json/encode_json on own class instead. Rare. Removed 4.1. |
| `pending(...) / pending do ... end in a class < ActiveSupport::TestCase (or ActionController::TestCase etc.)` | `skip(...)` | 4.0 |  | unsafe | medium | Must restrict to Test::Unit/minitest files; RSpec `pending` is legitimate. Block form has no direct skip equivalent. |
| `ActionDispatch::Head (constant, e.g. config.middleware.use ActionDispatch::Head)` | `Rack::Head` |  | 4.0 | safe | medium | Constant rename; rare in apps. |
| `Model.default_scopes?` | `Model.default_scopes.any?` | 4.0 | 4.1 | safe | medium | Changelog says use default_scopes.empty?; the boolean sense is any?. Removed 4.1. Rare. |
| `add_index(:table, :col, "UNIQUE") (string 3rd positional arg)` | `add_index(:table, :col, unique: true)` | 4.0 |  | unsafe | medium | Only meaningful for old migrations that still run; string may name index type, verify it is UNIQUE. |
| `bare `connection` call inside an instance method of an ActiveRecord model` | `self.class.connection` | 4.0 | 4.1 | unsafe | medium | Model may define its own `connection` method/association; skip if defined. Deprecated 4.0, removed 4.1. |
| `highlight(text, phrase, "<b>\\1</b>") / excerpt(text, phrase, 50, "...") / word_wrap(text, 80)` | `highlight(text, phrase, highlighter: ...) / excerpt(text, phrase, radius: 50, omission: "...") / word_wrap(text, line_width: 80)` |  | 4.0 | safe | low | Entry does not list the old signatures; based on Rails 2.x positional API. Positional non-hash extra args are the signal. |
| `relation chain containing includes(...) and where("table.col ...") string SQL naming another table, without references(...)` | `append .references(:table)` | 4.0 | 4.1 | unsafe | low | Needs heuristic table-name extraction from SQL strings; hash conditions with 'table.col' keys are inferred automatically. Disable setting removed in 5.0. |
| `hash.diff(other) where receiver is a Hash` |  | 4.0 | 4.1 | none | low | High FP: many classes define #diff; only flag hash literals or obvious Hash receivers. Removed 4.1 without replacement. |
| `receiverless `silence do ... end` in controllers/models/views` |  | 4.0 |  | none | low | FP: logger.silence (with receiver) is fine and Kernel#silence_warnings differs. Removed 4.1 without replacement. |
| `def filter(controller) in a class passed as a callback object (before_action MyFilter.new / before_filter MyFilter)` | `rename to def before(controller) / after / around matching the callback kind` | 4.0 |  | unsafe | low | Needs cross-reference of callback registration and class; removed in 4.1 (entry #147). |
| `ERB::Util.j(...)` | `ERB::Util.json_escape(...)` |  | 4.0 | safe | low | Bare `j` in views is escape_javascript and still valid; only explicit ERB::Util.j is affected. |
| `require_association(...)` | `require_dependency(...) or rely on autoloading` |  | 4.0 | unsafe | low | Very old Rails idiom; unique name, low FP. |
| `Mime::Type.browser_generated_types / mime.verify_request?` |  | 4.0 |  | none | low | Rarely called by apps; unique names so low FP. Removed 4.1. |
| `javascript_include_tag(..., cache: ...) / stylesheet_link_tag(..., cache: ..., concat: ...)` | `drop the :cache/:concat option (asset pipeline bundles)` |  | 4.0 | unsafe | low | Entry does not name the option; :cache was the Rails 3 concatenation option. Verify before shipping. |
| `relation.sum { \|r\| ... } where receiver is a relation (Model.where(...).sum { })` | `relation.to_a.sum { \|r\| ... }` | 4.0 |  | unsafe | low | Receiver type is unknowable for arrays; later Rails versions accept a block again, so value is limited to 4.x targets. |
| `config.action_controller.asset_path = ... / config.asset_path = ...` |  |  | 4.0 | safe | low | Entry does not name the exact setting; pattern from pre-pipeline Rails 3. Verify before shipping. |
| `ENV["RAILS_ASSET_ID"] = ... (assignment in config/*.rb)` |  |  | 4.0 | safe | low | Old Rails 3 apps set ENV['RAILS_ASSET_ID'] = '' to disable asset ids; line can be deleted. |

### Rails 4.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `array.uniq_by { ... } / array.uniq_by! { ... }` | `array.uniq { ... } / array.uniq! { ... }` |  | 4.1 | safe | high | Unique name. |
| `str.encoding_aware? / require "active_support/core_ext/string/encoding"` | `true (Ruby 1.9+ strings are always encoding-aware); delete the require` |  | 4.1 | safe | high | Unique name. |
| `Model.scoped / association.scoped (no args)` | `Model.all (association.scope for collection proxies)` |  | 4.1 | safe | high | scoped with options hash is rarer; flag only. Low FP: `scoped` is not a common app method name. Deprecated 4.0, removed 4.1. |
| `establish_connection("name") with a string literal that has no ':' (not a URL)` | `establish_connection(:name)` | 4.1 |  | safe | high | Exclude URL strings (contain '://' or ':') which remain valid. |
| `distance_of_time_in_words(from, to, true) (3rd positional boolean)` | `distance_of_time_in_words(from, to, include_seconds: true)` |  | 4.1 | safe | high | Literal boolean 3rd arg is unambiguous. |
| `connection.outside_transaction?` | `!connection.transaction_open?` |  | 4.1 | safe | medium | Unique name; negation required. |
| `config.active_record.partial_updates = x / ActiveRecord::Base.partial_updates = x / Model.partial_updates?` | `partial_writes / partial_writes?` |  | 4.1 | safe | medium | Target-version dependent: Rails 7.0 reintroduced partial_updates (partial_writes deprecated), so only fire for targets 4.1-6.1. |
| `buffer.prepend!(str) (ActiveSupport::SafeBuffer)` | `buffer.prepend(str)` | 4.1 |  | safe | medium | prepend! is not a core String method, so low FP. Same entry in 4.1 and 4.2. |
| `numeric literal receiver: 5.ago / 5.until / 5.since / 5.from_now` | `5.seconds.ago / 5.seconds.until / 5.seconds.since / 5.seconds.from_now` | 4.1 | 4.2 | safe | medium | Only literal receivers are provably Numeric; `days.ago` with a local Integer var would need type info (and is usually a bug). Deprecated 4.1, removed 4.2. |
| `ActiveSupport.encode_big_decimal_as_string = x / def encode_json(...) in app classes` | `remove the setting (or add activesupport-json_encoder gem); define as_json instead of encode_json` |  | 4.1 | none | medium | Setting raises without the extracted gem; encode_json is silently ignored. |
| `ActiveSupport::JSON::Encoding::CircularReferenceError (e.g. in rescue)` | `SystemStackError` |  | 4.1 | unsafe | medium | Replacement not stated in entry; circular structures now overflow the stack. |
| `def setup(klass) inside class X < ActiveModel::Validator / ActiveModel::EachValidator` | `move logic into initialize(options) (super then use options[:class])` | 4.1 | 4.2 | none | medium | Inheritance check removes FP with test setup methods. Deprecated 4.1, removed 4.2. |
| `require "active_support/core_ext/logger"` | `delete the require; use ActiveSupport::Logger` |  | 4.1 | unsafe | medium | Require path is exact; also removed Logger#silence/around_* helpers not listed in entry. |
| `Model.quoted_locking_column` |  | 4.1 | 4.2 | none | low | Rare. Removed 4.2. |
| `Model.symbolized_base_class / Model.symbolized_sti_name` | `Model.base_class.to_s.to_sym (no official replacement)` | 4.1 |  | none | low | Unique names; rarely used. |
| `travel_to(t) / travel(d) without a block in a test file that never calls travel_back` | `travel_to(t) { ... } or add travel_back in teardown` |  | 4.1 | none | low | File-level heuristic; FP when teardown lives in a shared helper. |
| `def filter(controller) in a class used as a callback object` | `def before(controller) / after / around` |  | 4.1 | unsafe | low | Same as 4.0 deprecation entry #75. |
| `DateTime.local_offset` | `DateTime.now.offset (entry names DateTime.civil_from_format)` |  | 4.1 | unsafe | low | Rare; verify replacement. |
| `proc_or_lambda.bind(obj) where receiver is a lambda/proc literal` | `obj.instance_exec(&proc) or define_method` |  | 4.1 | none | low | High FP: UnboundMethod#bind is legitimate; only flag provable Proc receivers. |

### Rails 4.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `foo_path("id" => 1) / url_for("controller" => ...) (string-literal keys)` | `foo_path(id: 1)` | 4.2 |  | safe | high | Literal string keys only. |
| `foo_path(..., only_path: true\|false)` | `drop only_path: true; use foo_url(...) for only_path: false` | 4.2 | 5.0 | safe | high | Exact keyword on *_path calls. |
| `superclass_delegating_accessor :name` | `class_attribute :name` | 4.2 |  | unsafe | high | Unique macro; semantics differ slightly (instance writers). Removed 5.0. |
| `assert_tag(...) / assert_no_tag(...) / find_tag(...) / find_all_tag(...)` | `assert_select(...)` | 4.2 |  | none | high | Entry names the module only; methods per upgrading guide. Extracted to rails-dom-testing/gem in 5.0. |
| `AbstractController::Helpers::ClassMethods::MissingHelperError` | `AbstractController::Helpers::MissingHelperError` |  | 4.2 | safe | high | Constant rename; rare. |
| `record.reset_changes` | `record.clear_changes_information` | 4.2 |  | safe | high | Unique name; low FP. |
| `Rails::Rack::LogTailer (constant, e.g. middleware use)` |  | 4.2 |  | none | medium | Removed 5.0. |
| `capture(:stdout) { } / capture(:stderr) { } / quietly { }` |  | 4.2 |  | none | medium | Only flag capture with a :stdout/:stderr symbol arg; view helper capture { } is unrelated. |
| `cache_attributes(...) / cached_attributes / cache_attribute?(...) in models` | `delete the call` |  | 4.2 | safe | medium | Class macro is unique; deletion safe since caching is always on. |
| `t.timestamps / add_timestamps(:table) without a null: option in migrations` | `t.timestamps null: false (or null: true to keep old schema)` | 4.2 |  | unsafe | medium | Only matters for migrations still run; choose null value deliberately. |
| `sanitize_sql_hash_for_conditions(...)` | `where(hash) relation API` | 4.2 |  | none | medium | Unique name; mostly in models/concerns. |
| `def self.parent_prefixes / parent_prefixes calls in controllers` | `override self.local_prefixes` | 4.2 |  | none | medium | Report only; semantics differ. |
| `foo_path(...) calls inside app/views/<mailer_name>/* templates (and mailer layouts)` | `foo_url(...)` | 4.2 |  | unsafe | medium | Requires mapping view dirs to mailer classes; *_path in shared partials may be intentional. |
| `ActiveRecord::Tasks::DatabaseTasks.load_schema(format, file)` | `ActiveRecord::Tasks::DatabaseTasks.load_schema_current(format, file)` | 4.2 |  | unsafe | low | Custom rake tasks only. |
| `record.reset_<attribute>! where <attribute> is a model attribute` | `record.restore_<attribute>!` | 4.2 |  | unsafe | low | Needs attribute names (schema); reset_password! etc. are common app methods, high FP otherwise. |
| `ActiveRecord::Migrator.proper_table_name(...)` | `proper_table_name(...) instance method inside a migration` |  | 4.2 | unsafe | low | Rare. |
| `Model.find(record) / Model.exists?(record) where arg is an ivar/local holding a record` | `Model.find(record.id)` | 4.2 |  | unsafe | low | Arg type unknowable; heuristic on arg named like a model (@user, post). |
| `status, headers, body = response (multiple assignment from a response object)` | `status, headers, body = *response (or response.to_a)` | 4.2 |  | unsafe | low | Only provable when RHS is a variable named response/@response. |

### Rails 5.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `RAILS_CACHE` | `Rails.cache` |  | 5.0 | safe | high | Not in Rails/RenamedConstants list; trivial addition there. |
| `ActiveSupport::Cache::Store.instrument = true` | `delete the line` |  | 5.0 | safe | high | Instrumentation is always on. |
| `require "active_support/core_ext/big_decimal/yaml_conversions"` | `delete the require` |  | 5.0 | safe | high | Generic removed-require detector fits several entries. |
| `silence_stream(STDOUT) { } / silence_stderr { } / quietly { } / capture(:stdout) { }` |  |  | 5.0 | none | high | No replacement given. `capture` collides with ActionView#capture in views/helpers; only flag capture(:stdout\|:stderr). |
| `superclass_delegating_accessor :foo` | `class_attribute :foo` |  | 5.0 | unsafe | high | Semantics close but not identical. |
| `ActiveSupport::Concurrency::Latch.new(n)` | `Concurrent::CountDownLatch.new(n)` |  | 5.0 | unsafe | high | API differs slightly (method names); check call sites. |
| `number_to_human_size(n, prefix: :si)` | `drop the prefix: option (no replacement)` | 5.0 |  | unsafe | high | Removed in 5.1. Output changes for :si users. |
| `Object.qualified_const_get("A::B") / qualified_const_defined? / qualified_const_set` | `Object.const_get("A::B") / const_defined? / const_set` | 5.0 |  | safe | high | Removed in 5.1 (#qualified_const_defined?/get/set). |
| `assert_nothing_raised(SomeError) { ... }` | `assert_nothing_raised { ... }` | 5.0 |  | safe | high | Removed in 5.1. Arguments were ignored anyway. |
| `SomeModule.local_constants` | `SomeModule.constants(false)` | 5.0 |  | safe | high | Removed in 5.1. |
| `config.active_record.disable_implicit_join_references = x / ActiveRecord::Base.disable_implicit_join_references = x` | `delete the line` |  | 5.0 | safe | high | Setting had no effect after removal of implicit joins. |
| `Model.delete_all(conditions) / Model.destroy_all(conditions) / relation.delete_all("x = 1")` | `Model.where(conditions).delete_all` | 5.0 |  | safe | high | Removed in 5.1. Skip association collection proxies' delete_all(:dependent) arg (has_many delete_all accepts a dependent strategy symbol). |
| `relation.limit("10, 20")   # string literal containing a comma` | `.limit(20).offset(10)` | 5.0 |  | unsafe | high | Removed in 5.1. Only flag literals; MySQL-style 'offset, count' order assumed. |
| `connection.insert_sql(...) / update_sql / delete_sql` | `connection.insert / update / delete` | 5.0 |  | safe | high | Removed in 5.1. Arguments compatible per entry; method names distinctive. |
| `validates_length_of :body, tokenizer: ... / validates :body, length: { tokenizer: ... }` | `custom validation using plain Ruby (e.g. split before counting)` | 5.0 |  | none | high | Removed in 5.1. |
| `include ActiveModel::Serializers::Xml` | `add gem 'activemodel-serializers-xml'` |  | 5.0 | none | high | Gem name not stated in entry (it says moved out of core). to_xml/from_xml calls on models also break but are FP-prone. |
| `get action: :show, as: :show   # verb/match call in config/routes.rb whose first arg is a Hash` | `get "", action: :show, as: :show` | 5.0 |  | safe | high | Only routes DSL verbs (get/post/put/patch/delete/match) inside routes.draw; 5.1 removed nil paths (see match nil entry). |
| `t("key", rescue_format: :html) / translate(..., rescue_format: ...)` | `drop the rescue_format: option` |  | 5.0 | safe | high | No longer supported by I18n; option is ignored. |
| `Mime::HTML / Mime::JSON / Mime::XML / Mime::JS (Mime::<UPPERCASE>)` | `Mime[:html] / Mime[:json] ...` | 5.0 |  | safe | high | Removed 5.1. Exclude Mime::Type, Mime::Types and non-type constants; Mime[:x] works on older Rails too. |
| `config.ssl_options = { host: "x", port: 443 }   # top-level :host/:port keys` | `config.ssl_options = { redirect: { host: "x", port: 443 } }` | 5.0 |  | safe | high | Only when the hash literal has host:/port: at top level; removed in 5.1. HSTS changes in this entry are behavior-only. |
| `assigns(:foo) / assert_template "x" in test/ or spec/ files` | `add gem 'rails-controller-testing' to Gemfile (test group)` |  | 5.0 | none | high | Suppress when Gemfile already lists rails-controller-testing. `assigns` is a common name; restrict to test/spec files, no receiver. |
| `skip_action_callback :foo` | `skip_before_action :foo (or skip_after_action / skip_around_action)` | 5.0 |  | none | high | Removed in 5.1. Callback kind unknown syntactically; report only. FilterToAction handles skip_filter but not this. |
| `get_via_redirect path, ... / post_via_redirect / patch_via_redirect / put_via_redirect / delete_via_redirect / request_via_redirect` | `get path, ...; follow_redirect!` | 5.0 |  | unsafe | high | Removed in 5.1. Original follows multiple redirects; follow_redirect! follows one, so loop may be needed. |
| `foo_path(...) inside app/views/*_mailer/** templates` | `foo_url(...)` |  | 5.0 | unsafe | medium | Scope to mailer view dirs; path helpers rendered in mailers produce relative links. Mailer partials elsewhere may be missed. |
| `Rails::Rack::LogTailer (e.g. config.middleware.use Rails::Rack::LogTailer)` | `delete the reference` |  | 5.0 | unsafe | medium | No replacement given. |
| `ActionDispatch::ParamsParser (e.g. config.middleware.insert/swap/delete ActionDispatch::ParamsParser, ActionDispatch::ParamsParser.new(app, parsers))` | `ActionDispatch::Request.parameter_parsers = { ... }` | 5.0 |  | none | medium | Removed in 5.1. ParseError constant handled separately; skip ActionDispatch::ParamsParser::ParseError here. |
| `ActiveSupport::JSON::Encoding.encode_big_decimal_as_string = x / ActiveSupport.encode_big_decimal_as_string = x` | `delete the line (use activesupport-json_encoder gem if needed)` |  | 5.0 | unsafe | medium | 4.1 changelog: setting needs activesupport-json_encoder gem. |
| `set_callback :save, :before, "code string" / before_save "self.x = 1"` | `use a symbol (method name), lambda, or block` | 5.0 |  | none | medium | String-literal arguments to callback macros. Entry wording is terse. |
| `foo_path("id" => 1) / foo_url("format" => "json")   # *_path/*_url with string-keyed hash` | `foo_path(id: 1)` |  | 5.0 | safe | medium | Helper names are dynamic; match any *_path/*_url call with string-literal hash keys. Low FP risk. |
| `before_save { false } / before_* callback method whose body ends with `false` or `return false`` | `throw(:abort)` | 5.0 |  | unsafe | medium | Removed in 5.1. Same detector as Active Model entry; needs callback->method resolution. |
| `establish_connection("production")   # string literal without "://"` | `establish_connection(:production)` |  | 5.0 | safe | medium | Only flag string literals lacking a URL scheme. |
| `get "foo", to: "posts"   # to: string literal without '#'` | `to: "posts#index" (or controller:/action: options)` |  | 5.0 | none | medium | Skip to: values that are redirect(...)/Rack apps/procs; intended action is unknown so no autofix. |
| `sanitize_sql_hash_for_conditions(hash)` |  |  | 5.0 | none | medium | Protected AR class method sometimes used in models; no replacement given in entry. |
| `Model.uniq / Model.where(...).uniq / scope chain ending in .uniq` | `Model.distinct` | 5.0 |  | unsafe | medium | Removed in 5.1 (#uniq, #uniq!, #uniq_value). Array#uniq is a big FP risk; only flag when receiver is a model constant or relation-method chain. |
| `user.posts(true) / user.profile(true)   # association reader called with a single true literal` | `user.posts.reload / user.reload_profile (5.1+) or user.reload.profile` | 5.0 |  | unsafe | medium | Removed in 5.1. Receiver/association unknown; flag any no-receiver-type call with sole `true` arg named like an association declared in the app. |
| `request.symbolized_path_parameters` | `request.path_parameters` |  | 5.0 | safe | medium | Replacement not named in entry; path_parameters is already symbol-keyed (assumption, verify). |
| `get :show, use_route: :foo / params: {..., use_route: :foo}` | `remove the use_route option (engine tests: set @routes = Engine.routes)` |  | 5.0 | unsafe | medium | Test files only. Engine replacement is not in the entry text. |
| `before_validation { false } / before_* callback method whose body ends with `false` or `return false`` | `throw(:abort)` | 5.0 |  | unsafe | medium | Removed 5.1. Needs callback->method resolution within the class; false as a last expression may be unintended. Removal entries cover same pattern. |
| `record.reset_changes / reset_name!-style reset_<attr>!` | `clear_changes_information / restore_<attr>!` |  | 5.0 | unsafe | medium | 4.2 changelog gives the replacements. reset_<attr> is dynamic; match only reset_<known column>! or reset_changes. |
| `def self.parent_prefixes ... end / parent_prefixes calls in controllers` | `override self.local_prefixes` |  | 5.0 | none | medium | 4.2 changelog: override local_prefixes to change view lookup. Semantics differ (local vs inherited). |
| `Model.where(type: SomeClass) / where(attr: Constant) where Constant is a class` | `Model.where(type: SomeClass.name)` | 5.0 |  | unsafe | low | Removed 5.1. Constants may hold strings/values; only flag constants defined as classes in the app. |
| `ActionController::HideActions (include/reference); hide_action :foo in controllers` | `make the method private/protected` |  | 5.0 | none | low | Entry names only the module; hide_action as the call it provided is an inference. |
| `ActiveRecord::Serialization::XmlSerializer` | `add gem 'activemodel-serializers-xml'` |  | 5.0 | none | low | Mostly affects Model#to_xml; gem name not stated in entry. Constant rarely referenced directly. |

### Rails 5.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `config.action_controller.raise_on_unfiltered_parameters = x` | `delete the line` | 5.1 |  | safe | high | Fits Rails/RemovedConfiguration SETTINGS table. |
| `connection.insert_sql / update_sql / delete_sql` | `connection.insert / update / delete` |  | 5.1 | safe | high | Same detector as 5.0 deprecation. |
| `self.use_transactional_fixtures = true (in ActiveSupport::TestCase subclasses)` | `self.use_transactional_tests = true` |  | 5.1 | safe | high | 5.0 changelog gives the rename. Do NOT flag RSpec.configure { \|c\| c.use_transactional_fixtures } (rspec-rails setting). |
| `Model.delete_all(cond) / Model.destroy_all(cond)` | `Model.where(cond).delete_all` |  | 5.1 | safe | high | Same detector as 5.0 deprecation. |
| `relation.limit("10, 20")` | `.limit(20).offset(10)` |  | 5.1 | unsafe | high | Same detector as 5.0 deprecation. |
| `sanitize_conditions(...)` | `sanitize_sql(...)` | 5.1 | 5.2 | safe | high | Removed in 5.2. |
| `config.active_record.error_on_ignored_order_or_limit = x / ActiveRecord::Base.error_on_ignored_order_or_limit = x` | `config.active_record.error_on_ignored_order = x` | 5.1 | 5.2 | safe | high | Removed in 5.2. Fits Rails/RenamedConfiguration. |
| `ActiveSupport.halt_callback_chains_on_return_false = x` | `delete the line (use throw(:abort) in callbacks)` | 5.1 | 5.2 | unsafe | high | Removed in 5.2. Usually config/initializers/callback_terminator.rb or new_framework_defaults.rb. Deleting with true value changes behavior. |
| `before_save :x, if: "foo?" / set_callback ..., if: "cond"` | `if: -> { foo? } (or if: :foo?)` | 5.1 |  | safe | high | Removed 5.2. Same option on model callbacks/validations uses this machinery (verify). Rewrite to lambda wraps the string as code. |
| `ActiveSupport::Concurrency::Latch` | `Concurrent::CountDownLatch` |  | 5.1 | unsafe | high | Same as 5.0 entry. |
| `str.parameterize("_")` | `str.parameterize(separator: "_")` |  | 5.1 | safe | high | Single string-literal positional arg. |
| `Object.qualified_const_get("A::B")` | `Object.const_get("A::B")` |  | 5.1 | safe | high | Same detector as 5.0 deprecation. |
| `number_to_human_size(n, prefix: ...)` | `drop prefix:` |  | 5.1 | unsafe | high | Same as 5.0 entry. |
| `ActiveSupport::HashWithIndifferentAccess.new_from_hash_copying_default(h)` | `ActiveSupport::HashWithIndifferentAccess.new(h)` |  | 5.1 | safe | high | 5.0 changelog: it simply invoked .new. |
| `require "active_support/core_ext/time/marshal"` | `delete the require` |  | 5.1 | safe | high | Generic removed-require detector. |
| `require "active_support/core_ext/struct"` | `delete the require` |  | 5.1 | safe | high | Generic removed-require detector. |
| `require "active_support/core_ext/module/method_transplanting"` | `delete the require` |  | 5.1 | safe | high | Generic removed-require detector. |
| `Mod.local_constants` | `Mod.constants(false)` |  | 5.1 | safe | high | Same as 5.0 entry. |
| `require "active_support/core_ext/kernel/debugger"` | `delete the require` |  | 5.1 | safe | high | Generic removed-require detector. |
| `assert_nothing_raised(Err) { }` | `assert_nothing_raised { }` |  | 5.1 | safe | high | Same as 5.0 entry. |
| `get_via_redirect / post_via_redirect / ... / request_via_redirect` | `get path, ...; follow_redirect!` |  | 5.1 | unsafe | high | Same detector as 5.0 deprecation entry. |
| `xml_http_request :get, "/path", params / xhr :get, "/path"` | `get "/path", params: ..., xhr: true` |  | 5.1 | safe | high | 5.0 changelog shows exact rewrite. HttpPositionalArguments already lists xhr as a key but does not detect the method. |
| `config.ssl_options = { host: ..., port: ... }` | `config.ssl_options = { redirect: { host: ..., port: ... } }` |  | 5.1 | safe | high | Same detector as 5.0 deprecation. |
| `ActionDispatch::ParamsParser::ParseError (rescue/rescue_from)` | `ActionDispatch::Http::Parameters::ParseError` | 5.1 |  | safe | high | Removed in 5.2. Fits Rails/RenamedConstants table. |
| `Mime::HTML / Mime::JSON / Mime::XML / Mime::JS ... (Mime::<UPPERCASE>)` | `Mime[:html] / Mime[:json] ...` |  | 5.1 | safe | high | Exclude Mime::Type, Mime::Types and other non-type constants; Mime::ALL kept (verify). |
| `xhr :get, :create, params: {...}` | `get :create, params: {...}, xhr: true` |  | 5.1 | safe | high | Exact rewrite shown in 5.0 actionpack changelog. Test files only. |
| `has_many :posts, class_name: Post   # constant value` | `class_name: "Post"` | 5.1 |  | safe | high | Removed in 5.2. Applies to belongs_to/has_one/has_many/habtm. |
| `validates :x, length: { tokenizer: ... } / validates_length_of :x, tokenizer: ...` | `custom validation` |  | 5.1 | none | high | Same detector as 5.0 deprecation. |
| `require "rails/rack/debugger" / Rails::Rack::Debugger` | `delete the require/middleware` |  | 5.1 | unsafe | medium | Constant name inferred from file path. |
| `ActionDispatch::Reloader.to_prepare { } / .to_cleanup / .prepare! / .cleanup!` | `Rails.application.reloader.to_prepare { } / ActiveSupport::Reloader.to_prepare { } (or config.to_prepare)` |  | 5.1 | unsafe | medium | Replacement inferred from 5.0 entry publishing ActiveSupport::Reloader; not explicit. |
| `ActionDispatch::Callbacks.to_prepare { } / .to_cleanup { }` | `ActiveSupport::Reloader.to_prepare { } (or config.to_prepare)` |  | 5.1 | unsafe | medium | Common in old initializers/engines. Replacement not named in entry. |
| `Model.uniq / relation.uniq` | `Model.distinct` |  | 5.1 | unsafe | medium | Array#uniq FP risk; require model constant or relation chain receiver. |
| `get nil, action: :x / match nil, ... ; also verb calls with no path (Hash first arg)` | `get "", action: :x` |  | 5.1 | safe | medium | Removal counterpart of the 5.0 omitted-path deprecation. |
| `index_name_exists?(:table, :name, false)   # third positional arg` | `index_name_exists?(:table, :name)` | 5.1 |  | safe | medium | Used in migrations; removed in 5.2. |
| `e.original_exception   # SessionRestoreError, ParseError, BadRequest, Template::Error, DeserializationError, StatementInvalid` | `e.cause` |  | 5.1 | unsafe | medium | Replacement (Exception#cause) not stated in entries; method name distinctive but third-party gems define it too. |
| `ActionDispatch::ParamsParser (middleware ops, .new)` | `ActionDispatch::Request.parameter_parsers = {...}` |  | 5.1 | none | medium | Exclude ::ParseError, handled by rename. |
| `e.original_exception` | `e.cause` |  | 5.1 | unsafe | medium | Same detector as other original_exception entries. |
| `relation.select(:a) { \|r\| ... }` | `relation.select(:a) or .to_a.select { ... }` | 5.1 | 5.1 | none | medium | Removal; intent ambiguous. |
| `config.active_job.queue_adapter = ActiveJob::QueueAdapters::SidekiqAdapter / self.queue_adapter = SomeAdapter` | `config.active_job.queue_adapter = :sidekiq` |  | 5.1 | unsafe | medium | Symbol derivable from *Adapter class name; custom adapter classes need a different fix. |
| `record.posts(true) / record.author(true)` | `record.posts.reload / record.reload_author` |  | 5.1 | unsafe | medium | Same detector as 5.0 deprecation. |
| `e.original_exception / ActiveRecord::StatementInvalid.new(msg, original)` | `e.cause` |  | 5.1 | unsafe | medium | Shared original_exception detector. |
| `before_* callback returning false` | `throw(:abort)` |  | 5.1 | unsafe | medium | Removal of 5.0 deprecation; same detector. |
| `class FooTest < ActiveModel::TestCase` | `class FooTest < ActiveSupport::TestCase` |  | 5.1 | safe | low | Entry says 'unused'; replacement assumed (it was a thin subclass). |
| `1234.to_formatted_s(:delimited)` | `1234.to_s(:delimited)` |  | 5.1 | unsafe | low | Entry is terse; Rails 7 reintroduced to_fs, conflicts with ActiveSupport/ToFormattedString direction. Verify which arity was removed before adding. |
| `ActiveRecord::Base.connection_id / .connection_id = x` |  |  | 5.1 | none | low | Described as unused; no replacement. |
| `ActionController::BadRequest.new(:x, e) / e.original_exception` | `ActionController::BadRequest.new(msg); e.cause` |  | 5.1 | unsafe | low | Constructor args shape varies; original_exception part shares the general detector. |
| `connection.indexes(:table, "name")` | `connection.indexes(:table)` | 5.1 |  | safe | low | Rare outside adapters; removed in 5.2. |
| `connection.tables("name")` | `connection.tables` |  | 5.1 | safe | low | Rare in apps. |
| `where(type: SomeClass)` | `where(type: SomeClass.name)` |  | 5.1 | unsafe | low | Same detector as 5.0 deprecation. |

### Rails 5.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActionDispatch::ParamsParser::ParseError (entry text says ActionController::)` | `ActionDispatch::Http::Parameters::ParseError` |  | 5.2 | safe | high | Removal of 5.1 deprecation. Fits Rails/RenamedConstants. |
| `response.success? / response.missing? / response.error?   # in test/spec files` | `response.successful? / response.not_found? / response.server_error?` | 5.2 | 6.0 | safe | high | Entry points to Rack::Response helpers; mapping names are Rack's. Restrict receiver to `response`/`@response` in tests. |
| `belongs_to :author, class_name: User` | `class_name: "User"` |  | 5.2 | safe | high | Same as 5.1 entry. |
| `before_action :x, if: "cond" / validates ..., if: "cond"` | `if: -> { cond }` |  | 5.2 | safe | high | Same detector as 5.1 entry. |
| `config.secret_token = "..." / Rails.application.config.secret_token = ... / Rails.application.secrets.secret_token` | `config.secret_key_base / secret_key_base in secrets` | 5.2 |  | unsafe | high | Rails/Secrets flags secrets usage generally but not config.secret_token=. Changing keys invalidates sessions/cookies; secrets.yml key is YAML. |
| `Model.order("LENGTH(title)") / .pluck("COUNT(*)")   # string literal that is not a plain column[ ASC\|DESC]` | `Model.order(Arel.sql("LENGTH(title)"))` | 5.2 |  | unsafe | medium | Raises in 6.0. Simple column refs exempt. Never auto-wrap interpolated/params values (SQL injection). |
| `index_name_exists?(:t, :name, false)` | `index_name_exists?(:t, :name)` |  | 5.2 | safe | medium | Same as 5.1 entry. |
| `relation.count(:x) { ... } / relation.sum(:x) { ... }` | `relation.count(:x) or relation.to_a.count { ... }` | 5.2 |  | none | medium | Array#count(x){} also warns in Ruby; FP risk low. |
| `connection.indexes(:t, "name")` | `connection.indexes(:t)` |  | 5.2 | safe | low | Same as 5.1 entry. |
| `SomeModule.reachable?` |  | 5.2 | 6.0 | none | low | No replacement given; rare. |
| `run MyApp::Application   # in config.ru` | `run Rails.application` | 5.2 |  | safe | low | Interpretation of terse entry; config.ru is Ruby. Verify before adding. |

### Rails 6.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `LoggerSilence  # bare top-level constant, e.g. include LoggerSilence` | `ActiveSupport::LoggerSilence` | 6.0 | 6.1 | safe | high | Constant rename; fits Rails/RenamedConstants (deprecated 6.0, removed 6.1). Skip when LoggerSilence is defined locally. |
| `ActiveSupport::Multibyte::Unicode.(pack_graphemes\|unpack_graphemes\|normalize\|downcase\|upcase\|swapcase)(...) / ActiveSupport::Multibyte::Chars.consumes?(s) / str.mb_chars.normalize(form)` | `a.flatten.pack("U*") / s.scan(/\X/).map(&:codepoints) / s.unicode_normalize(form) / s.downcase etc. / s.is_utf8?` | 6.0 | 6.1 | safe | high | Constant receiver makes these precise; mb_chars.normalize is the common app form. Deprecated 6.0, removed 6.1. |
| `include ActiveStorage::Downloading  # then download_blob_to_tempfile { \|file\| ... }` | `blob.open { \|file\| ... }` | 6.0 | 6.1 | none | high | Deprecated 6.0, removed 6.1. Usually in custom analyzers/previewers. |
| `config.active_storage.queue = :name` | `config.active_storage.queues.analysis = :name config.active_storage.queues.purge = :name` | 6.0 | 6.1 | safe | high | Deprecated 6.0, removed 6.1; split into two settings with the same value. |
| `ActiveRecord::Base.configurations[Rails.env] / .configurations.(fetch\|each\|first\|values\|to_h\|default_hash) / .configurations["x"] = ...` | `ActiveRecord::Base.configurations.configs_for(env_name: Rails.env, name: "primary").configuration_hash` | 6.0 | 6.1 | unsafe | high | Common in apps reading database.yml. configuration_hash has symbol keys, so string-key lookups on the result must change too. |
| `require "active_support/core_ext/(range/include_range\|hash/transform_values\|hash/compact\|array/prepend_and_append\|numeric/inquiry\|module/reachable)"` | `include_range -> require "active_support/core_ext/range/compare_range"; others: delete the require` | 6.0 | 6.1 | safe | high | File no longer exists, so the require raises LoadError. Exact string match; no FP risk. |
| `connected_to(database: ...)  # e.g. ActiveRecord::Base.connected_to(database: { writing: :primary })` |  | 6.0 | 7.0 | none | high | No replacement; declare connections with connects_to in the model and use connected_to(role:). Soft-deprecated 6.0, deprecated 6.1, removed 7.0. |
| `config.active_job.queue_adapter = :qu` |  |  | 6.0 | none | high | Removed 6.0 without replacement; app must pick another adapter. Also flag gem "qu". |
| `content_tag_for(:li, record) { ... } / div_for(record) { ... }` | `content_tag(:li, id: dom_id(record), class: dom_class(record)) { ... }  # or record_tag_helper gem` |  | 6.0 | none | high | Upgrade guide: moved to record_tag_helper gem. Mostly in ERB templates. |
| `image_alt(src)` |  |  | 6.0 | none | high | Removed 6.0; pass alt: explicitly to image_tag. Distinctive name; low FP. |
| `config.action_view.finalize_compiled_template_methods = value` |  | 6.0 | 6.1 | safe | high | No replacement; add to Rails/RemovedConfiguration (removed 6.1). |
| `ActionView::Template.finalize_compiled_template_methods = value` |  | 6.0 | 6.1 | safe | high | No replacement; delete the line (deprecated 6.0, removed 6.1). |
| `force_ssl  # receiverless, in a controller class body (with or without only:/except:/if:)` | `config.force_ssl = true  # in config/environments/production.rb; exemptions via config.ssl_options` | 6.0 | 6.1 | none | high | Restrict to app/controllers. Per-action options have no direct equivalent (upgrade guide points to config.ssl_options). |
| `ActionDispatch::Http::ParameterFilter.new(filters)` | `ActiveSupport::ParameterFilter.new(filters)` | 6.0 | 6.1 | safe | high | Constant rename; fits Rails/RenamedConstants table (deprecated 6.0, removed 6.1). |
| `ActionMailer::DeliveryJob / ActionMailer::Parameterized::DeliveryJob (constant refs, subclasses, config.action_mailer.delivery_job = "ActionMailer::DeliveryJob")` | `ActionMailer::MailDeliveryJob` | 6.0 | 7.0 | unsafe | high | perform signature differs, so custom subclasses need review; extend Rails/RenamedConstants but report-only for subclasses. |
| `config.secret_token = value / Rails.application.config.secret_token = value` |  |  | 6.0 | safe | high | Removed in 6.0 (secret_key_base replaces it); add to Rails/RemovedConfiguration. |
| `Rails.application.config_for(:x)[:a]["b"] / config_for(:x).a["b"]  # string key on nested hash` | `Rails.application.config_for(:x)[:a][:b]  (or .with_indifferent_access)` | 6.0 | 6.1 | safe | medium | Only literal chains are detectable; values stored in variables are missed. Deprecated 6.0, removed 6.1 (upgrade guide). |
| `gem "chromedriver-helper"  # Gemfile` | `gem "webdrivers"` | 6.0 |  | unsafe | medium | Gem deprecated upstream; fits Bundler/ObsoleteGems. Test helper requires may also need changing. |
| `run MyApp::Application  # in config.ru, class constant as argument` | `run Rails.application` |  | 6.0 | safe | medium | Removed 6.0. File is config.ru; match run with a constant path ending in ::Application. |
| `connection.select_all(sql).to_hash / exec_query(sql).to_hash` | `connection.select_all(sql).to_a` | 6.0 | 6.1 | safe | medium | Only flag when receiver is a literal select_all/exec_query call; to_hash on other objects is common. Deprecated 6.0, removed 6.1. |
| `ActiveRecord::Migrator.migrations_path = path` | `ActiveRecord::Migrator.migrations_paths = [path]` |  | 6.0 | safe | medium | Removed 6.0; plural form assumed from name, entry does not spell it out. Rare outside custom rake setups. |
| `record.cache_key(:updated_at)  # any argument` | `record.cache_key` |  | 6.0 | unsafe | medium | Removed 6.0. Dropping the arg changes key contents; custom cache_key methods with args are FPs. |
| `fragment_cache_key(key)  # receiverless instance/view call` | `combined_fragment_cache_key(key)` |  | 6.0 | unsafe | medium | Class-level fragment_cache_key DSL in controller bodies is still valid; skip calls in class bodies. Return value differs (array). |
| `SomeMailer.receive(raw_email)  # and `def receive(email)` in a mailer` |  | 6.0 | 6.1 | none | medium | Move inbound mail to Action Mailbox (ApplicationMailbox routing). Limit receiver to constants ending in Mailer to avoid FPs. |
| `str.first(-1) / str.last(-2)  # negative integer literal` |  | 6.0 |  | none | low | No replacement given. Only negative literals are detectable; Array#first(-1) raises anyway, so receiver is likely a String. |

### Rails 6.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `URI.parser` | `URI::DEFAULT_PARSER` | 6.1 | 7.0 | safe | high | Exact receiver match. Deprecated 6.1, removed 7.0. |
| `ActiveSupport::Multibyte::Unicode.default_normalization_form = form` |  | 6.1 | 7.0 | safe | high | No replacement; pass the form to String#unicode_normalize. Deprecated 6.1, removed 7.0. |
| `ActiveStorage::Blob.create_after_upload!(io:, filename:, ...) / ActiveStorage::Blob.build_after_upload(...)` | `ActiveStorage::Blob.create_and_upload!(io:, filename:, ...)` | 6.1 |  | safe | high | create_after_upload! -> create_and_upload! is a rename; build_after_upload has no stated 1:1 replacement (report only). Deprecated 6.1, removed 7.0. |
| `blob.variant(combine_options: { ... })  # also preview/representation` | `blob.variant(resize_to_limit: [w, h], ...)  # flat ImageProcessing options` |  | 6.1 | none | high | Deprecated with MiniMagick backend in 6.0, removed 6.1. Natural extension of ActiveStorage/VariantOptions. |
| `relation.reorder(nil).first / .reorder(nil).first!` | `relation.take / relation.take!` | 6.1 | 7.0 | safe | high | Entry names take/take! as the equivalent for non-deterministic results. Deprecated 6.1, removed 7.0. |
| `ActiveRecord::Base.connection_config / Model.connection_config` | `Model.connection_db_config.configuration_hash` | 6.1 | 7.0 | unsafe | high | Returns DatabaseConfig instead of Hash; .configuration_hash restores a symbol-keyed Hash. Deprecated 6.1, removed 7.0. |
| `connection_handler.retrieve_connection("primary") / connection_handler.remove_connection("primary")` | `connection_handler.retrieve_connection("ActiveRecord::Base")` | 6.1 | 7.0 | safe | high | Literal "primary" string argument on connection_handler calls. Deprecated 6.1, removed 7.0. |
| `configs_for(env_name: e, spec_name: "x") / db_config.spec_name` | `configs_for(env_name: e, name: "x") / db_config.name` | 6.1 | 7.0 | safe | high | Keyword rename is safe; .spec_name on a variable needs naming heuristics. Deprecated 6.1, removed 7.0. |
| `config.active_record.allow_unsafe_raw_sql = value / ActiveRecord::Base.allow_unsafe_raw_sql = value` |  | 6.1 | 7.0 | unsafe | high | Deprecated 6.1, removed 7.0. Delete, and wrap raw SQL order/pluck args in Arel.sql (see removal entry). |
| `config.active_job.return_false_on_aborted_enqueue = value` |  | 6.1 | 7.0 | unsafe | high | Deprecated 6.1, removed 7.0. Deleting is a no-op only when value is true; with false, callers checking for false must change. |
| `config.action_dispatch.return_only_media_type_on_content_type = value / ActionDispatch::Response.return_only_media_type_on_content_type = value` |  | 6.1 | 7.0 | unsafe | high | Deprecated 6.1, removed 7.0. If true, code reading response.content_type for MIME only must switch to response.media_type. |
| `Model.transaction do ... return ... end  # also break/throw inside transaction block` |  | 6.1 |  | none | medium | Deprecated 6.1. Syntactic; FP when exit happens before any write. Restructure or raise ActiveRecord::Rollback. |
| `Model.order("LENGTH(name)") / .pluck("DISTINCT x") / .reorder("FIELD(...)")  # string with SQL beyond column[ ASC\|DESC]` | `Model.order(Arel.sql("LENGTH(name)"))` |  | 6.1 | safe | medium | Flag string literals containing ( or SQL keywords; plain column names and "col DESC" are allowed. Interpolated strings need review. |
| `ActiveRecord::Base.connection_handler.remove_connection(name)` | `ActiveRecord::Base.connection_handler.remove_connection_pool(name)` | 6.1 | 7.0 | unsafe | medium | Return value changes from Hash to DatabaseConfig. Model.remove_connection (class method) is not deprecated; only the handler form. Deprecated 6.1, removed 7.0. |
| `require_dependency "path"` |  | 6.1 |  | unsafe | medium | Not formally deprecated here; delete and reference constants directly. Report-only unless app is zeitwerk. |
| `db_config.config  # on configs_for(...) results` | `db_config.configuration_hash` | 6.1 | 7.0 | unsafe | medium | configuration_hash is symbol-keyed while config was string-keyed. Bare .config is very common, so flag only on configs_for(...) chains/blocks. Deprecated 6.1, removed 7.0. |
| `render file: "posts/show"  # string not starting with /` | `render template: "posts/show"  # or an absolute path` |  | 6.1 | unsafe | medium | Removed 6.1. Upgrade guide: render file: no longer uses the ERB handler; template: is usually intended. |
| `render template: "/abs/path" / render template: Rails.root.join(...).to_s` | `render file: "/abs/path"` |  | 6.1 | unsafe | medium | Removed 6.1. Literal strings starting with "/" or Rails.root.join are reliable. ActionController/RenderTemplateFormat does not check this. |
| `blob.service_url / variant.service_url / preview.service_url` | `blob.url` | 6.1 |  | safe | medium | service_url is distinctive but custom objects may define it; restrict to Active Storage contexts if possible. Deprecated 6.1, removed 7.0. |
| `SomeModule.parent / self.class.parent / .parent_name / .parents  # on Module receivers` | `module_parent / module_parent_name / module_parents` |  | 6.1 | safe | medium | Renamed in 6.0, removed 6.1. .parent is common on non-modules (trees, Pathname); only flag constant, self.class, or module-body self receivers. |
| `(start_time..end_time).include?(t)  # date/time ranges` | `(start_time..end_time).cover?(t)` | 6.1 | 7.0 | safe | low | Needs type info; heuristic on ranges built from Time/Date/*.ago/*_at expressions. cover? is safe on any range of comparables. Deprecated 6.1, removed 7.0. |
| `ActionView::Base.new(view_paths, assigns, controller)  # first arg not a LookupContext` | `ActionView::Base.with_empty_template_cache.new(ActionView::LookupContext.new(view_paths), assigns, controller)` |  | 6.1 | unsafe | low | Removed 6.1. Replacement is not from the entry (from Rails 6 API, verify). Used by apps rendering outside controllers (PDFs). |
| `ActionView::Base.new(lookup_context, assigns, controller, formats)  # 4th arg` | `ActionView::Base.new(lookup_context, assigns, controller)  # set formats on lookup_context` |  | 6.1 | unsafe | low | Removed 6.1. Arity-based; rare. |
| `payload[:connection_id]  # inside ActiveSupport::Notifications.subscribe("sql.active_record") blocks` |  |  | 6.1 | none | low | Removed 6.1, no replacement stated. Restrict to sql.active_record subscribers. |
| `connection.select_all(sql).map! / exec_query(sql).collect!` | `connection.select_all(sql).map / .collect (non-mutating)` | 6.1 | 7.0 | unsafe | low | Needs receiver type; only literal select_all/exec_query receivers are reliable. Deprecated 6.1, removed 7.0. |

### Rails 7.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `config.middleware.(delete\|insert_before\|insert_after\|swap) Rack::Runtime, ...` | `config.middleware.delete Rack::Runtime -> remove line; others: add config.middleware.use Rack::Runtime or retarget` |  | 7.0 | unsafe | high | Deprecated 7.0. Exact constant in middleware op; deleting a delete line is safe, retargeting inserts is not. |
| `ActiveStorage::Blob.create_after_upload!(...) / .build_after_upload(...) / blob.service_url` | `ActiveStorage::Blob.create_and_upload!(...) / blob.url` |  | 7.0 | safe | high | Removed 7.0. service_url restricted to Active Storage receivers; build_after_upload report-only. |
| `config.active_storage.replace_on_assign_to_many = value` |  | 7.0 | 7.2 | unsafe | high | Deprecated 7.0; future behavior equals true. If false, assigning to has_many_attached must become attach. |
| `ActiveStorage::Current.host = request.base_url` | `ActiveStorage::Current.url_options = { host: ..., protocol: ..., port: ... }` | 7.0 | 7.1 | unsafe | high | Deprecated 7.0. Common in controller before_actions; base_url includes protocol, so the hash must be built carefully (or include ActiveStorage::SetCurrent). |
| `config.active_record.partial_writes = v / ActiveRecord::Base.partial_writes = v / self.partial_writes = v` | `config.active_record.partial_inserts = v config.active_record.partial_updates = v` | 7.0 |  | safe | high | Deprecated 7.0; split into two settings with the same value. |
| `errors.each { \|attribute, message\| ... }  # two-parameter block` | `errors.each { \|error\| error.attribute; error.message }` |  | 7.0 | unsafe | high | Deprecated 6.1, removed 7.0. Block-arity check on errors.each is precise; rewrite of body is mechanical but needs review. |
| `errors.messages[:attr] = msg / errors.messages[:attr] << msg / errors.messages[:attr].clear / errors.details[:attr] << ...` | `errors.add(:attr, msg) / errors.delete(:attr)` |  | 7.0 | safe | high | Deprecated 6.1, removed 7.0. Mutations of the messages/details hashes have no effect. ActiveModel/ErrorsAppend only matches errors[:attr], not errors.messages[:attr]. |
| `config.active_job.skip_after_callbacks_if_terminated = value` |  | 7.0 |  | unsafe | high | Deprecated 7.0. Delete is a no-op only when value is true; with false, after_* callbacks stop running after throw :abort. |
| `config.action_dispatch.trusted_proxies = IPAddr.new("10.0.0.0/8")  # single non-array value` | `config.action_dispatch.trusted_proxies = [IPAddr.new("10.0.0.0/8")]` | 7.0 |  | unsafe | high | Deprecated 7.0. Wrapping changes RemoteIp semantics in the single-value case; review whether defaults must be added. |
| `driven_by :poltergeist / driven_by :webkit` | `driven_by :cuprite  # plus the cuprite gem` | 7.0 |  | none | high | Deprecated 7.0 (removed 7.1). Only in application_system_test_case.rb; also flag gem "poltergeist"/"capybara-webkit". |
| `config.action_dispatch.hosts_response_app = app` |  |  | 7.0 | none | high | Removed 7.0; replacement not stated in this slice's changelogs. |
| `config.action_controller.urlsafe_csrf_tokens = value` |  | 7.0 |  | safe | high | Deprecated 7.0; always enabled now, so delete the line. |
| `record.errors.to_xml` |  |  | 7.0 | none | medium | Deprecated 6.1, removed 7.0; no replacement given. Receiver errors with no args keeps FP low. |
| `Model.arel_attribute(:name)` | `Model.arel_table[:name]` |  | 7.0 | safe | medium | Removed 7.0; replacement not stated in entry (arel_table[...] is the usual equivalent, verify). |
| `host!("example.com")  # inside ActionDispatch::SystemTestCase subclasses / test/system` |  |  | 7.0 | none | medium | Removed 7.0 with no replacement in the entry (Capybara.app_host is the usual route). host! in integration tests is still valid; restrict to system tests. |
| `SomeClass.direct_descendants / ActiveSupport::DescendantsTracker.direct_descendants(klass)` | `SomeClass.subclasses` | 7.0 |  | safe | medium | Deprecated 7.0; entry points to Ruby 3.1 Class#subclasses/descendants. Method name distinctive; low FP. |
| `render partial: "x", locals: { "@foo" => value }  # local key that is an ivar name` | `render partial: "x", locals: { foo: value }  # and use foo in the view` | 7.0 |  | none | low | Entry is terse; pattern inferred from 5.1 entry allowing locals-to-ivars. Verify before implementing. |
| `ActiveRecord::Tasks::DatabaseTasks.(spec\|current_config\|dump_filename\|schema_file\|schema_file_type) / schema_up_to_date?(..., environment, name)` |  | 7.0 | 7.0 | none | low | Removed/deprecated 7.0 without stated replacements; appears in custom lib/tasks/*.rake. Report only. |
| `record.file.attach(io: io, filename: f, content_type: "image/jpg")  # literal invalid type` |  | 7.0 |  | none | low | Deprecated 7.0. Only literal content_type: strings are detectable; correct type not stated per value. |
| `fixture_file_upload("files/avatar.png")  # path resolves under fixture_path, not file_fixture_path` | `fixture_file_upload("avatar.png")  # relative to file_fixture_path (test/fixtures/files)` |  | 7.0 | unsafe | low | Removed 7.0. Needs a filesystem check: arg exists under test/fixtures but not test/fixtures/files. |
| `record.images.purge / record.images.purge_later  # has_many_attached association` |  | 7.0 |  | none | low | Deprecated 7.0, no replacement in entry. Needs model knowledge to tell has_many_attached from has_one_attached/attachment. |
| `ActiveSupport::TimeWithZone.name / time.class.name == "Time"` |  | 7.0 |  | none | low | Deprecated 7.0; from 7.1 name returns default ("ActiveSupport::TimeWithZone"). Only the constant form is precise. |
| `%w[a b].sum / array_of_strings.sum / nested_arrays.sum  # no init arg, non-numeric elements` | `%w[a b].sum("") / arrays.sum([])` | 7.0 |  | unsafe | low | Deprecated 7.0. Needs element type; only literal string/array arrays are reliable. |

### Rails 7.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `config.enable_dependency_loading = x` |  | 7.1 | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 7.2. |
| `ActiveSupport.to_time_preserves_timezone = false  # or config.active_support.to_time_preserves_timezone = false` |  | 7.1 |  | none | high | Only false triggers; removing changes to_time results. Behavior removed in 8.1, config deprecated in 8.1. |
| `config.cache_store = :redis_cache_store, { pool_size: 5, pool_timeout: 2 }` | `config.cache_store = :redis_cache_store, { pool: { size: 5, timeout: 2 } }` | 7.1 | 7.2 | safe | high | Applies to any cache store. Removed in 7.2. |
| `config.cache_store = :mem_cache_store, Dalli::Client.new(servers, opts)` | `config.cache_store = :mem_cache_store, servers, opts` | 7.1 | 7.2 | unsafe | high | Also ActiveSupport::Cache::MemCacheStore.new(Dalli::Client.new(...)). Removed in 7.2. |
| `config.active_support.disable_to_s_conversion = x` |  | 7.1 | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 7.2. |
| `config.active_support.remove_deprecated_time_with_zone_name = x` |  | 7.1 | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 7.2. |
| `require "active_support/core_ext/range/include_time_with_zone"` |  |  | 7.1 | safe | high | Delete the require; LoadError otherwise. |
| `config.active_support.use_rfc4122_namespaced_uuids = x` |  | 7.1 | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 7.2. |
| `config.active_record.suppress_multiple_database_warning = x` |  | 7.1 | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 7.2. |
| `ActiveRecord::Base.clear_active_connections!  # also clear_reloadable_connections!, clear_all_connections!, flush_idle_connections!` | `ActiveRecord::Base.connection_handler.clear_active_connections!` | 7.1 |  | safe | high | Common in puma/sidekiq/test setup. Removed in 7.2. |
| `ActiveRecord::Base.configurations.configs_for(env_name: "x", include_replicas: true)` | `configs_for(env_name: "x", include_hidden: true)` |  | 7.1 | safe | high | Multi-DB setups and custom tasks. |
| `config.active_record.partial_writes = x` | `config.active_record.partial_inserts = x config.active_record.partial_updates = x` |  | 7.1 | safe | high | Deprecated in 7.0 in favor of partial_inserts and partial_updates. |
| `add_foreign_key :a, :b, deferrable: true` | `add_foreign_key :a, :b, deferrable: :immediate` | 7.1 | 7.2 | safe | high | Old already-run migrations are a low-priority FP. Removed in 7.2. |
| `ActiveRecord::Migration.check_pending!` | `ActiveRecord::Migration.check_all_pending!` | 7.1 | 7.2 | safe | high | Common in older test_helper/rails_helper. Removed in 7.2. |
| `assert_enqueued_email_with Mailer, :meth, args: { k: v }` | `assert_enqueued_email_with Mailer, :meth, params: { k: v }` | 7.1 | 7.2 | safe | high | Only flag when args: value is a braced Hash literal; args: [..] (array) is fine. Removed in 7.2. |
| `config.action_mailer.preview_path = path` | `config.action_mailer.preview_paths << path` | 7.1 | 7.2 | safe | high | Removed in 7.2. Not covered by Rails/RenamedConfiguration. |
| `config.action_dispatch.return_only_request_media_type_on_content_type = x` |  | 7.1 | 7.2 | unsafe | high | Delete the line; removed in 7.2. If it was true, code reading request.content_type expecting media type should use request.media_type. |
| `Rails.application.config.permissions_policy { \|policy\| policy.speaker :none }  # also .vibrate, .vr` |  | 7.1 |  | safe | high | Delete the directive line (config/initializers/permissions_policy.rb). Restrict match to the permissions_policy block param. Removed in 7.2. |
| `ActiveRecord::Base.remove_connection("primary")` | `ConnectionOwnerClass.remove_connection` | 7.1 | 7.2 | none | high | Call on the class that established the connection; removed in 7.2. |
| `relation.merge(other, rewhere: true)` |  | 7.1 | 7.2 | none | high | Removed in 7.2. No replacement; caller must restructure (e.g. unscope + where). |
| `config.active_job.queue_adapter = :que` |  |  | 7.1 | none | medium | Adapter must come from the que gem; flag only if que version in Gemfile.lock lacks its own adapter. |
| `where("col = ?", 1.hour)` | `where("col = ?", 1.hour.to_i)  # or .iso8601` | 7.1 | 7.2 | unsafe | medium | Detect Duration literals (N.seconds/minutes/hours/days/weeks/...) as bind args to string conditions; variables not detectable. Removed in 7.2. |
| `ActiveRecord::ActiveJobRequiredError` | `NameError / ActiveRecord::ConfigurationError` | 7.1 | 7.2 | none | medium | Rescue clauses only; removed in 7.2. |
| `record.images_attachments.purge  # or purge_later` | `record.images.purge` |  | 7.1 | unsafe | medium | Deprecated in 7.0 (association extension). Match *_attachments.purge(_later) chains. |
| `ActionDispatch::IllegalStateError` |  | 7.1 | 7.2 | none | medium | Rare; removed in 7.2. No replacement given. |
| `AbstractController::Helpers::MissingHelperError` |  | 7.1 | 7.2 | none | medium | Usually in rescue clauses; removed in 7.2. Entry gives no replacement. |
| `read_attribute(:id)  # or self[:id], in a model with self.primary_key = "other"` | `id` | 7.1 |  | unsafe | medium | Only flag in models declaring a non-:id primary_key. Removed in 7.2. |
| `extend ActiveSupport::PerThreadRegistry` |  |  | 7.1 | none | medium | No replacement in entry; code must be rewritten (e.g. thread_mattr_accessor / ActiveSupport::IsolatedExecutionState). |
| `config.action_dispatch.trusted_proxies = "10.0.0.1"  # or IPAddr.new(...)` | `config.action_dispatch.trusted_proxies = ["10.0.0.1"]` |  | 7.1 | safe | medium | Flag only literal string / IPAddr.new values; variables may already be arrays. Deprecated in 7.0. |
| `driven_by :poltergeist  # or :webkit` |  |  | 7.1 | none | medium | Rails no longer registers these drivers; switch to :selenium/:cuprite or register driver yourself. Check test/application_system_test_case.rb. |
| `Model.transaction do; ...; return; end` |  | 7.1 | 7.2 | none | medium | Behavior flips to commit in 7.2. Flag return/break/throw lexically inside transaction blocks; use raise ActiveRecord::Rollback or restructure. |
| `render partial: "x", locals: { "@foo" => val }  # ivar-named local keys` | `render partial: "x", locals: { foo: val }` |  | 7.1 | none | low | Entry does not show the exact deprecated form; verify against 6.1/7.0 docs before implementing. |
| `Book.where(authors: author)  # when Book belongs_to :author` | `Book.where(author: author)` | 7.1 |  | unsafe | low | Needs cross-file association lookup; plural could be a real column/has_many. Removed in 7.2. |
| `record.images = files  # has_many_attached` | `record.images.attach(files)  # if appending was intended` |  | 7.1 | none | low | Behavior change; needs model lookup of has_many_attached. Paired with replace_on_assign_to_many removal (7.2). |
| `alias_attribute :new_name, :non_column_method` | `alias_method :new_name, :non_column_method` | 7.1 | 7.2 | unsafe | low | Requires knowing columns (db/schema.rb) or in-file def of target; high FP risk without schema. Removed in 7.2. |

### Rails 7.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActiveRecord::Base.clear_all_connections!` | `ActiveRecord::Base.connection_handler.clear_all_connections!` |  | 7.2 | safe | high | Deprecated in 7.1; common in forking servers. |
| `ActiveRecord::Base.clear_reloadable_connections!` | `ActiveRecord::Base.connection_handler.clear_reloadable_connections!` |  | 7.2 | safe | high | Deprecated in 7.1. |
| `ActiveRecord::Base.clear_active_connections!` | `ActiveRecord::Base.connection_handler.clear_active_connections!` |  | 7.2 | safe | high | Deprecated in 7.1. |
| `config.active_record.allow_deprecated_singular_associations_name = x` |  | 7.2 | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 8.0. |
| `ActiveRecord::Base.flush_idle_connections!` | `ActiveRecord::Base.connection_handler.flush_idle_connections!` |  | 7.2 | safe | high | Deprecated in 7.1. |
| `config.active_record.warn_on_records_fetched_greater_than = x` |  | 7.2 | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 8.0; use sql.active_record :row_count. |
| `config.active_record.commit_transaction_on_non_local_return = x` |  | 7.2 | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 8.0. |
| `config.active_storage.silence_invalid_content_types_warning = x` |  |  | 7.2 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). |
| `ActiveRecord::Base.connection  # also Model.connection` | `ActiveRecord::Base.lease_connection  # or with_connection { \|c\| ... }` | 7.2 |  | safe | high | Soft deprecation, no warning, no removal planned; very noisy, report as info. |
| `ActiveRecord::ImmutableRelation` | `ActiveRecord::UnmodifiableRelation` | 7.2 |  | safe | high | Usually in rescue clauses. Removed in 8.0. |
| `config.active_job.use_big_decimal_serializer = x` |  | 7.2 | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 8.0. |
| `retry_on SomeError, wait: :exponentially_longer` | `retry_on SomeError, wait: :polynomially_longer` |  | 7.2 | safe | high | 7.1 changelog: :polynomially_longer keeps the same behavior. |
| `value.to_default_s` | `value.to_s` |  | 7.2 | safe | high | Distinctive name; rare. |
| `form_with(model: nil, ...)` | `form_with(...)` | 7.2 | 8.0 | safe | high | Only literal nil is detectable (ERB). Removed in 8.0. |
| `config.active_support.cache_format_version = 6.1` | `config.active_support.cache_format_version = 7.0` |  | 7.2 | unsafe | high | Changing format affects cache readability across rolling deploys. |
| `config.action_controller.allow_deprecated_parameters_hash_equality = x` |  | 7.2 | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Removed in 8.0. |
| `policy.speaker :none  # also .vibrate, .vr in permissions_policy block` |  |  | 7.2 | safe | high | Delete the line; deprecated in 7.1. |
| `class Foo < ActiveSupport::ProxyObject` | `class Foo < BasicObject` | 7.2 | 8.0 | unsafe | high | ProxyObject added raise etc.; subclass may rely on it. Removed in 8.0. |
| `deprecate :old_method  # no deprecator: ; also assert_deprecated { }, assert_not_deprecated { }, collect_deprecations { }, deprecate_constant` | `deprecate :old_method, deprecator: MyApp.deprecator  # assert_deprecated(MyApp.deprecator) { }` |  | 7.2 | none | medium | Detect missing deprecator kw/positional arg; also DeprecatedConstantProxy.new etc. Not covered by ActiveSupport/DeprecationSingleton. |
| `read_attribute(:id)  # in model with non-:id primary_key` | `id` |  | 7.2 | unsafe | medium | Deprecated in 7.1. |
| `ActiveRecord::Base.connection_pool.connection` | `ActiveRecord::Base.connection_pool.lease_connection` | 7.2 | 8.0 | safe | medium | Detect only when receiver chain ends in connection_pool; removed in 8.0. |
| `belongs_to :x, query_constraints: [:a, :b]  # any association macro` | `belongs_to :x, foreign_key: [:a, :b]` | 7.2 |  | safe | medium | Composite-key apps only; verify equivalence for has_many. |
| `tag.br("text")  # or tag.br { ... }; also hr, img, input, meta, link, ...` | `tag.br` | 7.2 |  | none | medium | Flag void-element tag.<name> calls with a positional content arg or block; attribute kwargs are fine. Removed in 8.0. |
| `params == { "a" => "1" }  # or params[:x] == { ... }` | `params.to_h == { ... }  # or params.permit(...).to_h` |  | 7.2 | unsafe | medium | Detect == / != with a params-rooted receiver and Hash literal operand; common in controller specs. |
| `Book.where(authors: author)  # belongs_to :author` | `Book.where(author: author)` |  | 7.2 | unsafe | low | Needs model association lookup. |
| `render ..., status: :unprocessable_entity  # also head/assert_response :unprocessable_entity` | `status: :unprocessable_content` | 7.2 |  | safe | low | Rails converts transparently, so modernization only; :unprocessable_content needs Rack >= 3.1. Very common in scaffolds. |

### Rails 8.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `get "/users", "/other_path", to: "users#index"` | `get "/users", to: "users#index" get "/other_path", to: "users#index"` | 8.0 |  | safe | high | config/routes.rb; any verb/match with 2+ positional string paths. Removed in 8.1. |
| `config.active_record.sqlite3_deprecated_warning = x` |  |  | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). |
| `t.unsigned_float :price  # or t.unsigned_decimal; add_column ..., :unsigned_float` | `t.float :price  # plus check_constraint "price >= 0"` | 8.0 |  | none | high | Old already-run migrations are low-priority FP; schema.rb regenerates. Removed in 8.1. |
| `Benchmark.ms { ... }` | `(Benchmark.realtime { ... } * 1000)` | 8.0 | 8.1 | unsafe | high | 8.1 says Benchmark.ms now comes from the benchmark gem; alternatively add that gem. Common in logging code. |
| `require "rails/console/helpers"` |  |  | 8.0 | unsafe | high | Delete require; check for code depending on it. |
| `require "rails/console/app"` |  |  | 8.0 | unsafe | high | Delete require; check dependents. |
| `config.read_encrypted_secrets = x` |  |  | 8.0 | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). |
| `STATS_DIRECTORIES << ["Label", "path"]` | `Rails::CodeStatistics.register_directory("Label", "path")` | 8.0 | 8.1 | safe | high | Usually in Rakefile/lib/tasks/*.rake; removed in 8.1. Also unshift/insert forms. |
| `tag.br("text")` | `tag.br` |  | 8.0 | none | medium | Deprecated in 7.2. |
| `config.active_job.queue_adapter = :sucker_punch` | `config.active_job.queue_adapter = :async` | 8.0 | 8.1 | unsafe | medium | 8.1 removed internal adapter in favor of the sucker_punch gem's own adapter; :async is suggested in 8.0 entry. |
| `ActiveStorage::Service::AzureStorageService  # or service: AzureStorage in config/storage.yml` |  | 8.0 |  | none | medium | Main signal is YAML (config/storage.yml), needs YAML scan; also azure-storage-blob gem in Gemfile. Removed in 8.1. |
| `Rails::ConsoleMethods.include(MyHelpers)  # or module Rails::ConsoleMethods` |  |  | 8.0 | none | medium | No replacement given in entry (e.g. console block in application config). |
| `status: :unprocessable_entity` | `status: :unprocessable_content` | 8.0 |  | safe | low | Rails converts transparently; duplicate of 7.2 entry. |
| `x.ago + y.ago  # or t.since(other_time)` |  | 8.0 |  | none | low | Only literal duration-ago operands are detectable; most cases need types. Removed in 8.1. |

### Rails 8.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `require "rails/console/methods"` |  |  | 8.1 | unsafe | high | Delete require. |
| `get "/a", "/b", to: "c#a"` | `get "/a", to: "c#a" get "/b", to: "c#a"` |  | 8.1 | safe | high | Deprecated in 8.0. |
| `config.action_dispatch.ignore_leading_brackets = x` |  | 8.1 |  | safe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). |
| `include ActiveSupport::Configurable` |  | 8.1 |  | none | high | No replacement in entry. |
| `str.mb_chars.upcase  # also ActiveSupport::Multibyte::Chars` | `str.upcase` | 8.1 |  | unsafe | high | Drop .mb_chars when followed by a String method; some Chars methods (e.g. limit, normalize) differ. |
| `config.active_support.to_time_preserves_timezone = x` |  | 8.1 |  | unsafe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). If value is false, behavior changes. |
| `config.active_job.enqueue_after_transaction_commit = x` |  |  | 8.1 | unsafe | high | Delete the line (config/application.rb, config/environments/*.rb, config/initializers/new_framework_defaults*.rb). Use per-job self.enqueue_after_transaction_commit if needed. |
| `t.unsigned_float :price` | `t.float :price` |  | 8.1 | none | high | Old migrations low-priority FP. |
| `Post.signed_id_verifier_secret = "secret"` | `Post.signed_id_verifier = ActiveSupport::MessageVerifier.new("secret", digest: "SHA256", serializer: JSON, url_safe: true)` | 8.1 |  | safe | high | Replacement taken verbatim from entry. Also ActiveRecord::Base receiver. |
| `ActiveSupport.to_time_preserves_timezone = false` |  |  | 8.1 | none | high | Only false setting signals affected code. |
| `service: AzureStorage  # config/storage.yml` |  |  | 8.1 | none | medium | YAML only; needs YAML scan. |
| `self.enqueue_after_transaction_commit = :never  # or :always, :default` | `self.enqueue_after_transaction_commit = false  # :always -> true; :default -> delete` |  | 8.1 | unsafe | medium | Value mapping inferred, not stated in entry; verify. |
| `config.active_job.queue_adapter = :sidekiq` |  | 8.1 |  | none | medium | Fix is sidekiq >= 7.3.3 (gem ships adapter); only flag when Gemfile.lock sidekiq < 7.3.3. |
| `get ":controller(/:action(/:id))"  # or match ":controller/:action"` |  | 8.1 |  | none | medium | Entry says dynamic :controller support is deprecated/removed in 8.1; replace with explicit routes. |
| `get "/p", { to: "c#a", format: false }  # braced positional hash; also namespace/scope` | `get "/p", to: "c#a", format: false` | 8.1 |  | safe | medium | Entry is a bug fix but confirms the braced-hash form is deprecated; strip braces in config/routes.rb. |
| `t.since(other_time)` |  |  | 8.1 | none | low | Arg type usually unknown. |
| `x.ago + y.ago` |  |  | 8.1 | none | low | Types usually unknown. |
| `Model.distinct.update_all(...)  # or .with(...).update_all` |  | 8.1 |  | none | low | Only same-chain distinct/with is detectable. |

## Candidates: plugin and library code (30)

### Rails 4.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `define_callbacks(..., rescuable: true)` |  | 4.0 |  | none | low | Only code defining its own callback chains. |

### Rails 4.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `Rails.application.railties.engines` | `Rails::Engine.subclasses.map(&:instance) (no replacement named in entry)` |  | 4.1 | none | medium | Mostly gems (e.g. Thinking Sphinx). |
| `FormBuilder.new(...) { ... } (any FormBuilder subclass .new with block)` |  |  | 4.1 | none | low | Rare; mostly custom form builder gems. |

### Rails 4.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `define_callbacks(..., terminator: "result == false") (string value)` | `terminator: ->(target, result) { result == false }` |  | 4.2 | unsafe | medium | Only code defining callback chains. |

### Rails 5.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `include ActionController::ModelNaming / ActionController::ModelNaming` |  |  | 5.0 | none | low | Rarely referenced directly; no replacement given. |

### Rails 5.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `SomeController.call(env)` | `SomeController.action(:index).call(env)` |  | 5.1 | none | low | Rare Rack-level use; replacement not in entry. |
| `ActionView::Template::Handlers::Erubis / config referencing Erubis handler` | `ActionView::Template::Handlers::ERB::Erubi` | 5.1 |  | none | low | Removed 5.2. Constant names not in entry; '<%===' tags dropped too (ERB-detectable). |
| `connection.quote(value, column)` |  |  | 5.1 | none | low | Mostly library code; no replacement given. |

### Rails 5.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActionView::Template::Handlers::Erubis` | `ActionView::Template::Handlers::ERB::Erubi` |  | 5.2 | none | low | Constant name not in entry. |

### Rails 6.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActionView::Template.register_template_handler :ext, ->(template) { ... }  # or handler object whose call takes 1 param` | `->(template, source) { ... }  # handler call must accept (template, source)` | 6.0 | 6.1 | none | medium | Check arity of lambda/def self.call literal; apps occasionally register handlers in initializers. Deprecated 6.0, removed 6.1. |
| `connection.(column_name_length\|table_name_length\|columns_per_table\|indexes_per_table\|columns_per_multicolumn_index\|sql_query_length\|joins_per_query)` |  | 6.0 | 6.1 | none | low | No replacement given; mainly used by gems. Deprecated 6.0, removed 6.1. |
| `ActiveSupport::Inflector.inflections.acronym_regex / inflect.acronym_regex` |  |  | 6.0 | none | low | Removed 6.0; replacement not stated. Mostly gem code. |

### Rails 6.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActionView::Template::Handlers::ERB.escape_whitelist = ...` |  |  | 6.1 | none | low | Removed 6.1; replacement not stated in slice. Rarely set by apps. |
| `connection.in_clause_length / connection.allowed_index_name_length` |  | 6.1 | 7.0 | none | low | No replacement given; mainly adapter/gem code. Deprecated 6.1, removed 7.0. |

### Rails 7.1

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `ActiveRecord::Base.connection_handler.all_connection_pools` | `ActiveRecord::Base.connection_handler.connection_pool_list(:all)` | 7.1 | 7.2 | safe | high | Removed in 7.2. |
| `Rails::Generators::Testing::Behaviour` | `Rails::Generators::Testing::Behavior` | 7.1 | 7.2 | safe | high | Generator tests. Removed in 7.2. |
| `ActionView::Path` |  |  | 7.1 | none | medium | Rarely used by apps; no replacement given. |
| `ActiveRecord::Tasks::DatabaseTasks.schema_file_type` |  |  | 7.1 | none | medium | Custom rake tasks only; deprecated in 7.0, no replacement given. |
| `buffer.clone_empty` |  | 7.1 | 7.2 | none | medium | Rare; method name is distinctive. Removed in 7.2. |
| `job.scheduled_at = 1700000000  # numeric/Float` | `job.scheduled_at = Time.at(1700000000)` | 7.1 |  | unsafe | low | Mostly queue-adapter authors; only literal numerics / .to_f/.to_i values are detectable. Removed in 7.2. |
| `event.children / event.parent_of?(other)` |  | 7.1 | 7.2 | none | low | Receiver type unknown; children is a common name, high FP. Removed in 7.2. |

### Rails 7.2

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `color(text, RED, true)` | `color(text, RED, bold: true)` |  | 7.2 | safe | high | Only inside ActiveSupport::LogSubscriber subclasses; apps with custom subscribers too. |
| `ActiveRecord::LogSubscriber.runtime` |  |  | 7.2 | none | medium | Logging gems; no replacement in entry. |
| `ActiveRecord::LogSubscriber.runtime = x` |  |  | 7.2 | none | medium | No replacement in entry. |
| `ActiveRecord::LogSubscriber.reset_runtime` |  |  | 7.2 | none | medium | No replacement in entry. |
| `ActiveRecord::Tasks::DatabaseTasks.cache_dump_filename("primary")` | `ActiveRecord::Tasks::DatabaseTasks.cache_dump_filename(db_config)` | 7.2 | 8.0 | none | medium | Custom rake tasks only; removed in 8.0. |
| `ActiveSupport::LogSubscriber::BOLD  # or CLEAR, or bare BOLD/CLEAR in a subscriber` |  |  | 7.2 | none | medium | Bare constants inside subclasses are ambiguous; no replacement given (bold: kw for color). |
| `job.scheduled_at = 1700000000` | `job.scheduled_at = Time.at(1700000000)` |  | 7.2 | unsafe | low | Mostly adapter authors. |

### Rails 8.0

| Pattern | Replacement | Deprecated | Removed | Fix | Confidence | Note |
|---|---|---|---|---|---|---|
| `Module.attr_internal_naming_format = "@_%s"` | `Module.attr_internal_naming_format = "_%s"` |  | 8.0 | safe | high | Rare. |
| `deprecator.warn(["a", "b"])` | `deprecator.warn("a b")` |  | 8.0 | unsafe | low | Receiver type unknown; only array-literal arg detectable. |
