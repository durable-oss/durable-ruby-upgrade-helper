# Changelog

## [Unreleased]
- CI: the job that pins an older Prism installs again. The Gemfile leaves
  RuboCop, which needs a newer Prism, out of that bundle.
- CI: Prism 1.0.0 and Ruby 3.4 with the newest Prism now get their own jobs.

## [0.5.0] - 2026-12-15
- The source-editing code moved to a new gem, durable-ruby-code-edit, which
  this gem now depends on. `Edit`, `Erb`, and `Diff` are now aliases for its
  classes; `Correction` is a subclass of its `EditSet`; `SourceFile` is a
  subclass of its `Document`. Rules call `rename_key`,
  `remove_list_element`, and `remove_list_elements` on the correction
  (`c.rename_key(pair, "plain")`) instead of as private helpers taking the
  correction as their first argument.
- New rule ActiveRecord/WhereLiteralCondition: `where(1)`, `where(0)`,
  `where(1.5)`, `where(Math::PI)` and `where.not(1)` become `all` or `none`.
  Rails 3.0 to 4.1 sent them to the database as `WHERE (1)`; Rails 4.2
  raises for floats and 5.0 for integers, with no deprecation first.
  `where(true)` and `where(:symbol)` are reported without a fix: on Rails
  3.0 to 4.1 they were quoted strings that matched nothing on SQLite and
  MySQL, so what the code meant has to be decided by hand.
- New rule ActiveRecord/IdAttributeAccess: `read_attribute(:id)` and
  `self[:id]` (deprecated 7.1, mean the `id` column from 7.2) become `id`;
  `write_attribute(:id, v)` and `self[:id] = v` (deprecated on Rails main,
  tagged 8.2 until it ships) become `self.id = v`. The fix is unsafe: on a
  composite primary key `#id` returns an array.
- New rule ActionController/FragmentCacheKey: the `fragment_cache_key(key)`
  instance method (removed in 6.0) becomes `combined_fragment_cache_key`,
  which returns an array instead of a `"views/..."` string, so the fix is
  unsafe. The class-level `fragment_cache_key` prefix macro is not reported.
- New rule ActionController/ForceSsl reports controller-level `force_ssl`
  (deprecated 6.0, removed 6.1) and points to `config.force_ssl`, noting
  when `only:`, `except:` or `if:` scoping will not carry over.
- New rule Routing/ResourceParamColon reports a `resources`/`resource`
  `param:` containing a colon, which raises ArgumentError from Rails 6.0.
- New rule ActiveSupport/StringNegativeLimit: `str.first(-n)` and
  `str.last(-n)` with a literal limit, which raise from Rails 6.1, become
  `str[0...-n]` and `str[n..]`, the strings Rails 6.0 returned (unsafe: the
  receiver may be an Array).
- ActiveSupport/RenamedMethods reports `Module#reachable?` and
  `Inflections#acronym_regex` (both removed in 6.0), and rewrites
  `ActiveSupport::Multibyte::Chars.consumes?(s)` (removed in 6.1) to
  `s.encoding.equal?(Encoding::UTF_8)`.
- New rule Rails/ConfigRuApplicationClass: `run Blog::Application` in
  `config.ru` (deprecated 5.2, removed 6.0) becomes `run Rails.application`.
- New rule Rails/Capify: the `capify!` template action (removed in 6.0)
  becomes `run "capify ."`, what it ran; the message mentions `cap install`
  for Capistrano 3.
- New rule ActiveRecord/WhereBlankStringAsNull reports `where(deleted_at: "")`
  and other finders given `""` for a key named like an id, timestamp, date
  or uuid column. Before Rails 6.0 (and 5.2.3) that matched NULL; now it
  matches nothing. There is no fix, since on a string column `""` still
  matches `''`.
- ActiveRecord/RenamedMethods covers five methods removed in Rails 6.0:
  `set_state(:rolledback/:committed/nil)` becomes `rollback!`, `commit!` or
  `nullify!` (other arguments are left alone, for state machines);
  `ActiveRecord::Migrator.migrations_path = p` becomes
  `migrations_paths = [p]`; `insert_fixtures`, `valid_alter_table_type?`
  and `expand_hash_conditions_for_aggregates` are reported.
- ActiveRecord/RenamedMethods covers the `DatabaseLimits` methods removed in
  Rails 6.1: `column_name_length` and `table_name_length` become
  `max_identifier_length`; `columns_per_table`, `indexes_per_table`,
  `columns_per_multicolumn_index`, `sql_query_length` and `joins_per_query`
  are reported with the constant each one returned.
- ActiveRecord/RenamedMethods rewrites `connection.supports_multi_insert?`
  (removed in 6.1) to `true`, the only value it returned.
- ActiveRecord/RenamedMethods renames `supports_foreign_keys_in_create?`
  (removed in 6.1) to `supports_foreign_keys?`, which it returned.
- ActiveRecord/RenamedMethods rewrites PostgreSQL's
  `connection.supports_ranges?` (removed in 6.1) to `true`.
- ActiveRecord/RenamedMethods drops the `migrations_paths` argument of
  `assume_migrated_upto_version` (removed in 6.1).
- New rule ActionMailbox/MailgunApiKey reports `MAILGUN_INGRESS_API_KEY` and
  the `mailgun_api_key` credential, which Rails 7.0 ignores; the Mailgun
  ingress needs the webhook signing key under the new names.
- New rule ActiveStorage/Downloading: `include ActiveStorage::Downloading`
  (removed in 6.1) is deleted and `download_blob_to_tempfile { |file| }`
  becomes `blob.open { |file| }` (unsafe: `Blob#open` also checks the
  checksum).
- ActiveStorage/RenamedMethods reports
  `ActiveStorage::Transformers::MiniMagickTransformer.new` (removed in 6.1)
  and points to `ImageProcessingTransformer`.
- New rule ActiveStorage/CombineOptions: `variant(combine_options: { ... })`
  (removed in 6.1) has its operations moved to the top level, as 6.0 did
  with them.
- New rule ActionView/RemovedInternals reports template lookup APIs removed
  in Rails 6.1: `find_all_anywhere`, `find_file` and `rendered_format` on a
  lookup context or view paths, `with_fallbacks` with a block, resolvers
  given a custom path pattern, and `ActionView::Template.new` without
  `locals:` or with `updated_at:`.
- New rule ActionView/ViewBaseConstruction: `ActionView::Base.new(paths, ...)`,
  `.with_view_paths`, `.with_context` and `.empty` go through
  `with_empty_template_cache`, which Rails 6.1 requires; view paths become
  `with_view_paths(...)` as 6.0 did. Subclasses without
  `compiled_method_container` and calls passing `formats` are reported.
- New rule ActionView/TemplateHandlerArity: one-argument template handlers
  (lambdas given to `register_template_handler`, and `call` in `*Handler`
  classes and modules) get a `source` parameter, which Rails 6.1 passes.
- New rule ActionView/LayoutAbsolutePath reports `layout "/abs/path"` and
  `render layout: Rails.root.join(...)`, which raise from Rails 6.1.
- New rule ActionView/RenderFileViewPath: `render file: "posts/show"` relied
  on a view-path fallback that Rails 6.1 removed (it raises unless the file
  exists). Names with no extension become `render template:` (unsafe); paths
  under app-root directories such as `public/` are left alone.
- New rule ActiveRecord/UnsafeRawSql: string literals in `order`, `reorder`,
  `pluck` and `pick` that Rails 6.1 rejects as non-attribute arguments are
  wrapped in `Arel.sql`, as 6.0 treated them; interpolated strings are
  reported without a fix, since they may carry request input. What 6.1
  still accepts (columns, `ASC`/`DESC`, `NULLS FIRST`, one-argument
  functions, aliases) is left alone.
- RemovedConfiguration no longer deletes
  `config.active_record.sqlite3.represent_boolean_as_integer = false`: Rails
  6.1 stores SQLite booleans as 1/0, so rows written as 't'/'f' stop
  matching. It now says to convert them first; `= true` is still deleted.
- ActiveRecord/RenamedMethods renames `to_hash` on `select_all` and
  `exec_query` results (removed in 6.1) to `to_a`.
- ActiveRecord/RenamedMethods renames `map!` and `collect!` on `select_all`
  and `exec_query` results (removed in 7.0) to `map` and `collect`, which
  they always were.
- ActiveRecord/RenamedMethods renames `allowed_index_name_length` (removed
  in 7.0) to `index_name_length` and reports `in_clause_length`.
- ActiveRecord/RenamedMethods renames database configs' `spec_name` (removed
  in 7.0) to `name`, including the `configs_for(spec_name:)` keyword.
- New rule Rails/I18nFallbacksDefaultLocale: `config.i18n.fallbacks` set to
  a hash, `[]`, or an array starting with a hash stopped implying
  `I18n.default_locale` in Rails 6.1; the unsafe fix lists it first.
- New rule ActiveSupport/LoggerAfterInitialize deletes bare
  `after_initialize` calls in custom loggers (a no-op in 6.0, removed in
  6.1); Active Record's `after_initialize` callbacks are not matched.
- ActiveSupport/RenamedMethods reports
  `ActiveSupport::Multibyte::Unicode.default_normalization_form` and its
  setter (deprecated 6.1, removed 7.0); nothing reads it after 6.1.
- New rule ActionMailer/Receive reports `def receive(email)` in a mailer and
  `SomeMailer.receive(raw)` calls (deprecated 6.0, removed 6.1 in favor of
  Action Mailbox).
- New rule ActionView/ImageAlt reports `image_alt(src)` (deprecated 5.2,
  removed 6.0); the alt text has to be written by hand.
- New rule ActionView/RecordTagHelper reports `div_for` and
  `content_tag_for` (moved to the record_tag_helper gem in 5.0) unless the
  bundle has that gem.
- RemovedConfiguration also reports
  `ActionView::Template.finalize_compiled_template_methods =` (removed in
  6.1), alongside the `config.action_view` setting.
- ErrorsAppend also finds `errors[:attr].push(msg)`, fixed to `errors.add`,
  and reports `concat` and `unshift` on `errors[:attr]` without a fix.
- An app with a Gemfile but no Gemfile.lock counts as bundled: ExtractedLibraries
  reports `require "csv"` there unless the Gemfile or a gemspec declares csv.
- Builder views (`*.builder`) and the ERB in fixture files
  (`fixtures/**/*.yml`) are now scanned and fixed like other Ruby and ERB
  files.
- LambdaScope rewrites option-hash scopes: `default_scope :order => "x"`
  becomes `default_scope { order("x") }` and `scope :a, :conditions => c`
  becomes `scope :a, -> { where(c) }`. Options with no relation method (such
  as `:extend`) are reported without a fix.
- `uniq` (removed in Rails 5.1) is found on relation chains that start from
  an association, scope, or variable, such as
  `approved_comments.select(:author_name).uniq`, not only from a model class.
- UjsToTurbo moves `button_to`'s `data: { confirm: }` to
  `form: { data: { turbo_confirm: } }`, where Turbo reads it.
- DeliverNow no longer claims Rails 5.0 removed mailer `deliver`: the call
  still sends, through `Mail::Message#deliver`, but skips the mailer's
  `rescue_from` handlers. It is reported as a 4.2 deprecation that says so.
- DependenciesPrivateApi no longer reports
  `ActiveSupport::Dependencies.search_for_file`, which still exists in
  Rails 7.0 through 8.1.
- RenamedConfiguration says `config.serve_static_assets` is silently ignored
  from Rails 5.0, matching its metadata (the message said removed in 5.1).
- RenamedConstants: `ActiveSupport::SecureRandom` becomes `SecureRandom` and
  the 2.x top-level `Fixtures` becomes `ActiveRecord::Fixtures` (both removed
  in Rails 3.2). `ActiveSupport::BufferedLogger` is reported as broken on
  4.0, which stopped autoloading it, rather than 4.1.
- ConfirmToData records that Rails 4.1 removed `confirm:` and
  `disable_with:` (they render as plain attributes that do nothing).
- BaseConfigMoved records that Rails 7.1 removed the deprecated
  `ActiveRecord::Base` config accessors (it said they still worked), and
  also covers `index_nested_attribute_errors`, `queues`,
  `application_record_class`, and `action_on_strict_loading_violation`.
- `str.mb_chars.normalize(:kd)` (removed in Rails 6.1) is now found and
  fixed to `str.unicode_normalize(:nfkd)`; with no form, the unsafe fix uses
  `:nfkc`, Rails' default. `direct_descendants` is recorded as removed in
  Rails 7.1, not still deprecated.
- `Benchmark.ms { ... }` now has a fix (unsafe: it needs Rails 8.0),
  `ActiveSupport::Benchmark.realtime(:float_millisecond) { ... }`, which is what
  Rails 8.0 runs. The old advice, `Benchmark.realtime { ... } * 1000`, raises
  NameError on Rails 8.1, where Active Support no longer loads `benchmark`.
- Fixed: HttpPositionalArguments wrapped the third argument of an
  integration test request (`get "/admin", {}, { "HTTP_..." => x }`) as
  `session:`; integration tests take headers there, so it is now
  `headers:`. A `nil` params argument (`get "/admin", nil, {...}`) is now
  detected and dropped, and integration tests may name the path with any
  expression (`get posts_path, {...}`).
- Standalone Linux x86_64 executable, built with Tebako and attached to each
  GitHub release, and a container image at
  `ghcr.io/durable-oss/durable-ruby-upgrade-helper`. Neither needs Ruby, so a
  project still on Ruby 2.x can be checked without installing a second Ruby.
  `script/build-tebako` builds the executable locally (it needs Docker).
- Fixed: renaming a string hash key dropped its quotes.
  `render "text" => "ok"` became `render plain => "ok"`, and
  `data: { "confirm" => ... }` became `data: { turbo_confirm => ... }`.
  RenderText and UjsToTurbo now keep the key's quoting.
- Breaking (Ruby API): `Offense.new` takes `location:` (an
  `Offense::Location`) and `lifecycle:` in place of `path:`, `line:`,
  `column:`, `length:`, `snippet:`, `source_line:`, `deprecated_in:`, and
  `removed_in:`; the readers are unchanged. `FileResult.new` takes `fixes:`
  (a `FileResult::Fixes`) in place of `remaining:`, `corrected:`, and
  `corrected_source:`. `Report.new` takes `versions:` (a
  `Report::VersionContext`) in place of `current:`, `target:`, `from:`, and
  `at:`. Rules that call `add_offense` need no change.
- Tested on Ruby 4.0, and on Ruby head without failing the build.
- Security: `--fix` no longer writes through symbolic links found while
  walking a directory. A link inside the project that pointed outside it got
  its target rewritten. Links inside scanned directories are now skipped;
  a link named on the command line is still followed. Gemfile.lock lookups
  (for rules such as RespondWith and SortedSet) no longer search above the
  project root.
- A rule that raises no longer aborts the run. The file it was inspecting is
  skipped and reported with the rule, line, and exception; the other files
  are still checked and fixed; the exit status is 3.
- Exit status 3 now means a bug in this tool: a rule failed, or the run
  stopped on an unexpected error. Status 2 is left for bad options, config,
  rule names, and paths. An unexpected error prints a one-line message and
  where to report it instead of a backtrace; `--debug` shows the backtrace
  (and, for a failed rule, the rule's).
- A mistyped option or rule name suggests the closest match:
  `invalid option: --fxi (did you mean --fix?)`,
  `unknown rule: FilterToActon (did you mean FilterToAction?)`.
- Fixes are written after every file has been inspected and fixed in
  memory, so an error part way through no longer leaves some files
  rewritten. `Runner#run` no longer writes; call `Writer.write(report)`.
- Breaking (Ruby API): `Runner.new` takes `fix: :none | :safe | :unsafe` in
  place of `fix:`, `unsafe:`, and `write:`; `Offense#fixable?` takes the same
  level. `Offense#corrected` is gone: use `FileResult#corrected?(offense)`.
  JSON output reports `metadata.fix` as `"none"`, `"safe"`, or `"unsafe"`,
  and `metadata.write` is true only when fixes were written.
- Rules loaded with `--require` or a trusted config's `require:` go into a
  per-run copy of the registry (`Registry.default.dup`) and no longer stay
  registered for later runs in the same process. `Registry` is now a class;
  `Registry.all`, `.find`, `.register`, and `.load` still act on
  `Registry.default`. `--require` rules can now be named under the config's
  `rules:`.
- Lockfile lookups are cached per run (`Lockfiles`) instead of for the life
  of the process.
- Security: a `require:` list in `.ruby-upgrade-helper.yml` no longer loads
  rule files unless `--trust-config` is given (from Ruby,
  `Config.load(..., trust: true)`). Scanning an unreviewed checkout used to
  run Ruby files its config named. `Config.new` never loads files.
- A missing path now fails before any file is read or written. Before, with
  `--fix`, paths listed ahead of the missing one were already rewritten.
- Ruby/LambdaBlockArgument's fix no longer leaves a stray `)` with Prism
  older than 2.0. The gemspec now allows prism `>= 1.0, < 3`, and CI tests
  1.0, 1.4, and the newest release.
- Text output honors `NO_COLOR`. `--help` lists the exit statuses.
- `rake` runs RuboCop, the tests with a 95% line-coverage floor, and a YARD
  check; `.github/workflows/ci.yml` runs them on Ruby 3.1 through 3.4.
  `bin/release VERSION` replaces the manual release steps.
- README reorganized (Quick Start, exit statuses, security notes); added
  SECURITY.md and CONTRIBUTING.md.
- Renamed to durable-ruby-upgrade-helper (`ruby-upgrade-helper`, config file
  `.ruby-upgrade-helper.yml`, `# ruby-upgrade-helper:disable` comments).
- Versions are tracked per subject. Rules declare `subject "ruby"`,
  `"rails"` (the default), or a gem name; `--target` and `--from` (and the
  config's `target:`/`from:`) take `NAME=VERSION` lists or mappings instead
  of a bare Rails version. Current versions come from every gem in
  Gemfile.lock and from the Ruby version in Gemfile.lock, `.ruby-version`,
  `.tool-versions`, or the Gemfile. Rules for gems the lockfile lacks are
  skipped unless `--target`/`--from` names them. JSON metadata reports
  `current`, `at`, `target`, and `from` as mappings, and each offense its
  `subject`.
- Ruby rules now use Ruby versions (they were pinned to the Rails release
  that required each Ruby): BigDecimalNew, FileExists, FixnumBignum,
  KernelOpenUri, UriEscape.
- New Ruby rules, each sourced from Ruby's NEWS: Ruby/Taint, SafeLevel,
  RandomDefault, BooleanConstants, SortedSet, ProcWithoutBlock,
  LambdaBlockArgument, OpenPipe, ExtractedLibraries (webrick, csv, base64,
  ostruct, logger, cgi, ... per release), PsychPositionalArguments,
  ErbPositionalArguments, ObjectSpaceId2ref.
- docs/RULE_COUNTS.md, generated by `script/rule_counts.rb`
  (`rake rules:counts`) from the rule classes; RULES.md no longer embeds the
  table.
- The registry requires the rule files and registers them when it loads,
  as abachrome does, instead of on first lookup.
- `Support::MethodRenames`: a table-driven base for renamed and removed
  methods; each entry has its own versions, a receiver constraint, and a
  safe/unsafe/report-only fix. Offenses can now override their rule's fix
  safety, and class settings (autocorrect, files, ...) are inherited.
- New rules built on it: ActiveRecord/RenamedMethods (`scoped`, `uniq`,
  `connection_config`, `clear_*_connections!`, `check_pending!`),
  ActiveSupport/RenamedMethods (`Module#parent`, `local_constants`,
  `qualified_const_*`, `Multibyte::Unicode.*`, `direct_descendants`,
  `Benchmark.ms`, `mb_chars`), ActionController/TestResponsePredicates
  (`success?`, `be_success`, ...), ActiveStorage/RenamedMethods
  (`service_url`, `create_after_upload!`).
- ActiveSupport/RemovedRequires (core_ext and rails/ files Rails deleted),
  ActiveJob/RetryOnExponentiallyLonger, ActiveSupport/CacheStorePoolOptions,
  ActiveRecord/ClassNameConstant, ActiveSupport/StringCallbackConditions.
- Fix: ActionController/RespondWith only looks at controllers (it flagged
  RSpec's `respond_to(:x)` matcher) and stays quiet when Gemfile.lock has
  the responders gem. Rules can ask `locked_gem?(name)`.
- docs/CHANGELOG_COVERAGE.md: 217 of 977 entries now covered (was 80).
- Rails/RemovedConfiguration covers 26 more settings from the 5.x-8.1
  changelogs. A setting that is only deprecated is deleted only when it holds
  the value Rails now always uses; other values are reported. Class-level
  setters such as `ActiveRecord::Base.legacy_connection_handling =` count too.
- Rails/RenamedConfiguration: `error_on_ignored_order_or_limit`, and
  `partial_writes` split into `partial_inserts` / `partial_updates`.
- Rails/RenamedConstants: `Mime::HTML` and friends, `RAILS_CACHE`,
  `BufferedLogger`, `ActiveSupport::BasicObject`/`ProxyObject`,
  `ParamsParser::ParseError`, `Http::ParameterFilter`, `LoggerSilence`,
  `ImmutableRelation`, and others.
- Gaps closed: `skip_action_callback`, `default_scope where(...)`,
  `errors.get`/`set`, symbol middleware names, `errors.each { |attr, msg| }`,
  `errors.to_xml`, and writes through `errors.messages`/`details`.
- Rules live one per file in `rules/<department>/<rule>.rb`; the registry
  requires them by glob and registers every `Rule` under `Rules::` (ids come
  from the constant path). `--require GLOB` and the config's `require:` load
  extra rule files.
- Each rule records `deprecated "X.Y", changelog: ...` and `removed "X.Y", ...`.
  Offenses are labelled removal, deprecation, or upcoming relative to
  `--target` (else the Gemfile.lock version); `--removals` and
  `--deprecations` narrow scanning and fixing to one kind.
- Rules record `deprecated_in`, `removed_in`, and the Rails CHANGELOG entries
  they rest on; offenses show both versions. Several versions were corrected
  against the changelogs (e.g. raise_on_missing_translations: 6.1/7.0).
- `--from VERSION` skips patterns the app's current Rails already removed.
- `--list-rules` groups rules by Rails version; `rake rules:doc` writes
  docs/RULES.md; docs/CHANGELOG_COVERAGE.md maps 977 changelog entries to rules.
- Fix: `use_sha1_digests = true` now becomes `hash_digest_class = ::Digest::SHA1`
  instead of being deleted, which would have changed digests.
- ERB templates are inspected and fixed (Ruby is extracted at the same byte
  offsets, so fixes edit the template in place).
- 32 more rules, from a comparison with synvert-snippets-ruby: Rails 4.0
  constants and model settings, `confirm:`/`disable_with:` to `data:`,
  `head` options, `env` in controllers, template names with formats,
  `where.not` NOR/NAND, dirty tracking in after callbacks, errors-as-hash
  methods, string middleware, `:dalli_store`, `show_exceptions` booleans,
  `ActiveSupport::Dependencies` private API, Active Storage variant options,
  Ruby 3 keyword-argument breakage, and removed Ruby APIs.
- `--modernize` (and `modernize: true` in config) enables rules for code that
  still works but has a newer idiom; they no longer run by default.
- Offenses carry their own Rails version, so `--target` filters per setting.
