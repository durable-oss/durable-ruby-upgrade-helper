# Changelog

## [Unreleased]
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

## [0.1.0] - 2026-12-08
- Initial release: 29 rules covering Rails 4.0 through 8.0, `--scan`, `--fix`,
  `--fix-unsafe`, `--diff`, `--target`, `--only`/`--except`, text and JSON
  output, per-line disable comments, and `.rails-upgrade-helper.yml`.
