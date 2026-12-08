# durable-rails-upgrade-helper

* https://github.com/durable-oss/durable-rails-upgrade-helper
* https://rubydoc.info/gems/durable-rails-upgrade-helper

## Description

Finds code in a Rails application that newer Rails versions deprecate or
remove, and rewrites what has a mechanical fix. Each rule names the Rails
version that deprecated the pattern, the way RuboCop cops name their
department. Fixes are source-level edits in the style of Synvert, so
formatting and comments outside the changed code stay as they were. Ruby files
and ERB templates are parsed with Prism; the tool never loads your application
or Rails. A few rules cover Ruby APIs that were removed in the Ruby versions
newer Rails releases require (`File.exists?`, `Fixnum`, `URI.escape`).

Flags pick the mode. `--scan` reports offenses, `--fix` rewrites files, and
the two together do both. With neither, it scans.

Rules come in two kinds. Deprecation rules find code that a release
deprecates, removes, or gives a new meaning to; they always run.
Modernization rules find code that still works but has a newer idiom
(`params.expect`, `after_create_commit`, Turbo data attributes,
`ApplicationRecord`); they run with `--modernize`, or when named with `--only`.

## Examples

```bash
# Report everything (the default mode). Exits 1 when offenses remain.
rails-upgrade-helper path/to/app

# Only code that is already broken at the target version; fix just that
rails-upgrade-helper --removals --fix --target 7.0 path/to/app

# Load your own rules (also: `require:` in .rails-upgrade-helper.yml)
rails-upgrade-helper --require "lib/upgrade_rules/**/*.rb" path/to/app

# Only what matters for moving from 6.0 to 6.1: skip what 6.0 already
# removed, and what was deprecated after 6.1
rails-upgrade-helper --from 6.0 --target 6.1 path/to/app

# Preview the fixes as a unified diff without writing anything
rails-upgrade-helper --diff path/to/app

# Apply safe fixes; print only the summary
rails-upgrade-helper --fix path/to/app

# Report every offense, and apply safe and unsafe fixes
rails-upgrade-helper --scan --fix-unsafe path/to/app

# One rule, JSON output for CI
rails-upgrade-helper --only FilterToAction --format json path/to/app

# Include modernization rules
rails-upgrade-helper --modernize --diff path/to/app

# Show every rule, its Rails version, its kind, and whether it can fix
rails-upgrade-helper --list-rules --modernize
```

Safe fixes keep behavior the same in ordinary code. Unsafe fixes
(`--fix-unsafe`) are usually right, but can be wrong: `update_attributes` may
belong to something other than a model, `render text:` served HTML, and
`redirect_to :back` needs a fallback route, which the fix sets to `root_path`.
Review those diffs. Rules marked "report" have no mechanical fix.

Run it from Ruby:

```ruby
require "durable_rails_upgrade_helper"

report = DurableRailsUpgradeHelper::Runner.new(paths: ["app", "config"], target: "7.1").run
report.offenses.each { |o| puts "#{o.path}:#{o.line} #{o.rule_id} #{o.message}" }
```

Silence a line with a trailing comment, optionally naming rules. In ERB, use
an ERB comment on the same line (`<%# rails-upgrade-helper:disable %>`).

```ruby
before_filter :legacy # rails-upgrade-helper:disable ActionController/FilterToAction
```

Configure a project with `.rails-upgrade-helper.yml` at its root:

```yaml
target: "7.1"
modernize: true
exclude:
  - "lib/legacy/**/*"
rules:
  ActiveRecord/UpdateAttributes:
    enabled: false
  ActionController/FilterToAction:
    exclude:
      - "app/controllers/admin/**/*"
```

`vendor/`, `node_modules/`, `tmp/`, `log/`, `public/`, `storage/`, and
`db/schema.rb` are always skipped.

Writing a rule: subclass `DurableRailsUpgradeHelper::Rule`, declare its
metadata, and define `on_<node type>` handlers for the Prism nodes it cares
about. Load the file before running and it registers itself.

```ruby
class NoFoo < DurableRailsUpgradeHelper::Rule
  rule_id "Custom/NoFoo"
  rails_version "7.0"
  summary "Use bar instead of foo."
  autocorrect :safe

  def on_call(node)
    return unless node.name == :foo && node.message_loc

    add_offense(node.message_loc) { |fix| fix.replace(node.message_loc, "bar") }
  end
end
```

## Dependencies

* prism (bundled with Ruby 3.3 and later)

## Installation

```bash
gem install durable-rails-upgrade-helper
```

Or add to your Gemfile:

```ruby
gem "durable-rails-upgrade-helper", require: false, group: :development
```

## License

Copyright 2026 Durable Programming, LLC.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS
BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN
ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
