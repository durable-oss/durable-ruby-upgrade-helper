# durable-ruby-upgrade-helper

* https://github.com/durable-oss/durable-ruby-upgrade-helper
* https://rubydoc.info/gems/durable-ruby-upgrade-helper

Finds code that newer versions of Ruby, Rails, or other gems deprecate or
remove, and rewrites what has a mechanical fix. Each rule names its subject
(`ruby`, `rails`, or a gem name) and the releases of that subject that
deprecated and removed the pattern. Fixes are source-level edits in the style
of Synvert, so formatting and comments outside the changed code stay as they
were. Ruby files and ERB templates are parsed with Prism; the tool never loads
your application, Rails, or the gems it checks.

## Quick Start

```bash
gem install durable-ruby-upgrade-helper   # or a standalone binary or Docker; see Installation
cd path/to/app
ruby-upgrade-helper --target ruby=3.4,rails=7.2   # report what breaks or warns
ruby-upgrade-helper --target ruby=3.4,rails=7.2 --diff   # preview the safe fixes
```

Each offense prints its file and line, the rule, and whether the target
versions remove the code (it will break) or deprecate it (it still runs).

## Installation

The gem needs Ruby 3.1 or later. Your project can be on an older Ruby: the
tool reads its source, it does not run it. If the machine has only the old
Ruby your project runs on, use the standalone binary or the Docker image,
which bring their own Ruby.

### RubyGems

```bash
gem install durable-ruby-upgrade-helper
ruby-upgrade-helper --version
```

Or add it to the Gemfile of the project you are upgrading (on Ruby 3.1+):

```ruby
gem "durable-ruby-upgrade-helper", require: false, group: :development
```

It depends on the `prism` gem (1.x or 2.x), which Ruby 3.3 and later bundle,
and on [durable-ruby-code-edit](https://github.com/durable-oss/durable-ruby-code-edit),
which makes the source edits.

### Standalone binary (Linux x86_64)

Each [release](https://github.com/durable-oss/durable-ruby-upgrade-helper/releases)
has a single-file executable with Ruby inside, built with
[Tebako](https://github.com/tamatebako/tebako). It needs no Ruby and runs on
glibc 2.31 or later (Ubuntu 20.04, Debian 11, RHEL 9, and newer).

```bash
version=0.5.0   # the release you want
base=https://github.com/durable-oss/durable-ruby-upgrade-helper/releases/download/v$version
curl -LO "$base/ruby-upgrade-helper-$version-linux-x86_64"
curl -LO "$base/ruby-upgrade-helper-$version-linux-x86_64.sha256"
sha256sum -c "ruby-upgrade-helper-$version-linux-x86_64.sha256"
install -m 755 "ruby-upgrade-helper-$version-linux-x86_64" ~/.local/bin/ruby-upgrade-helper
```

The file is about 40 MB.

### Docker

```bash
docker run --rm -v "$PWD:/app" ghcr.io/durable-oss/durable-ruby-upgrade-helper --target ruby=3.4
```

With `--fix`, add `--user "$(id -u):$(id -g)"` so rewritten files keep their
owner. Tags follow the gem's versions; `latest` is the newest release.

## Usage

### What it checks

Versions are tracked per subject. The tool reads what the project runs today
from `Gemfile.lock` (every gem, Rails included) and from `Gemfile.lock`'s
`RUBY VERSION`, `.ruby-version`, `.tool-versions`, or the Gemfile's `ruby`
line. `--target` and `--from` take `NAME=VERSION` lists, such as
`--target ruby=3.4,rails=7.1`. Rules for a gem the lockfile lacks are skipped.

Ruby rules cover removed APIs (`File.exists?`, `Fixnum`, `taint`,
`Random::DEFAULT`, `URI.escape`), changed behavior (`$SAFE`, `lambda(&block)`,
`open("|cmd")`), positional options that became keywords (`YAML.safe_load`,
`ERB.new`), and libraries that left the default gems (`require "csv"` on Ruby
3.4 without `csv` in the Gemfile). Every rule and its sources are listed in
[docs/RULES.md](docs/RULES.md); [docs/RULE_COUNTS.md](docs/RULE_COUNTS.md)
counts them per release.

Rules come in two kinds. Deprecation rules find code that a release
deprecates, removes, or gives a new meaning to; they always run.
Modernization rules find code that still works but has a newer idiom
(`params.expect`, `after_create_commit`, Turbo data attributes,
`ApplicationRecord`); they run with `--modernize`, or when named with `--only`.

### Modes

Flags pick the mode. `--scan` reports offenses, `--fix` rewrites files, and
the two together do both. With neither, it scans.

Safe fixes keep behavior the same in ordinary code. Unsafe fixes
(`--fix-unsafe`) are usually right, but can be wrong: `update_attributes` may
belong to something other than a model, `render text:` served HTML, and
`redirect_to :back` needs a fallback route, which the fix sets to `root_path`.
Review those diffs. Rules marked "report" have no mechanical fix.

### Examples

```bash
# Report everything (the default mode). Exits 1 when offenses remain.
ruby-upgrade-helper path/to/app

# Only code that is already broken at the target versions; fix just that
ruby-upgrade-helper --removals --fix --target rails=7.0 path/to/app

# Only what matters for moving from Rails 6.0 to 6.1: skip what 6.0 already
# removed, and what was deprecated after 6.1
ruby-upgrade-helper --from rails=6.0 --target rails=6.1 path/to/app

# Moving Ruby from 3.1 to 3.4 and Rails to 7.2 at the same time
ruby-upgrade-helper --from ruby=3.1 --target ruby=3.4,rails=7.2 path/to/app

# Preview the fixes as a unified diff without writing anything
ruby-upgrade-helper --diff path/to/app

# Apply safe fixes; print only the summary
ruby-upgrade-helper --fix path/to/app

# Report every offense, and apply safe and unsafe fixes
ruby-upgrade-helper --scan --fix-unsafe path/to/app

# One rule, JSON output for CI
ruby-upgrade-helper --only FilterToAction --format json path/to/app

# Include modernization rules
ruby-upgrade-helper --modernize --diff path/to/app

# Load your own rules
ruby-upgrade-helper --require "lib/upgrade_rules/**/*.rb" path/to/app

# Show every rule, its subject and version, its kind, and whether it can fix
ruby-upgrade-helper --list-rules --modernize
```

Text output is colored when stdout is a terminal. `--no-color` or a non-empty
`NO_COLOR` environment variable turns it off.

### Silencing a line

Add a trailing comment, optionally naming rules. In ERB, use an ERB comment on
the same line (`<%# ruby-upgrade-helper:disable %>`).

```ruby
before_filter :legacy # ruby-upgrade-helper:disable ActionController/FilterToAction
```

### From Ruby

```ruby
require "durable_ruby_upgrade_helper"

report = DurableRubyUpgradeHelper::Runner.new(paths: ["app", "config"], target: { ruby: "3.4", rails: "7.1" }).run
report.offenses.each { |o| puts "#{o.path}:#{o.line} #{o.rule_id} #{o.message}" }
```

`fix:` is `:none` (the default), `:safe`, or `:unsafe`. The runner only
works out fixes; nothing is written until you pass the report to
`Writer.write`:

```ruby
report = DurableRubyUpgradeHelper::Runner.new(paths: ["."], fix: :safe).run
DurableRubyUpgradeHelper::Writer.write(report) if report.rule_errors.empty?
```

## Configuration

Configure a project with `.ruby-upgrade-helper.yml` at its root:

```yaml
from:
  ruby: "3.1"
target:
  ruby: "3.4"
  rails: "7.1"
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

Quote versions in YAML: an unquoted `7.10` reads as the number 7.1.

The config can also list rule files to load:

```yaml
require:
  - "lib/upgrade_rules/**/*.rb"
```

Loading them runs Ruby code from the project, so the tool refuses a config
with `require:` unless you pass `--trust-config`. From Ruby, load the config
into a copy of the default registry and give the runner both, so the rules
stay out of later runs:

```ruby
registry = DurableRubyUpgradeHelper::Registry.default.dup
config = DurableRubyUpgradeHelper::Config.load(root: dir, trust: true, registry: registry)
DurableRubyUpgradeHelper::Runner.new(paths: [dir], root: dir, config: config, registry: registry).run
```

## Exit status

| Status | Meaning |
| --- | --- |
| 0 | No offenses remain (after fixing, with `--fix`) |
| 1 | Offenses remain |
| 2 | Bad option, config file, rule name, or path; nothing was checked |
| 3 | A bug in this tool. Either a rule failed on some file (that file was skipped; the others were checked and fixed), or the run stopped on an internal error. Run the same command with `--debug` for the backtrace, and please [report it](https://github.com/durable-oss/durable-ruby-upgrade-helper/issues). |

## Writing rules

Subclass `DurableRubyUpgradeHelper::Rule`, declare its metadata, and define
`on_<node type>` handlers for the Prism nodes it cares about. `subject` names
what the versions belong to: `"rails"` (the default), `"ruby"`, or a gem name.
Rules for a gem run only when the project's Gemfile.lock has it. Put the file
under a department module in `DurableRubyUpgradeHelper::Rules` and load it with
`--require` (or `require:` in the config, with `--trust-config`); the registry
finds it by walking that namespace, the same way it loads the built-in rules.

```ruby
module DurableRubyUpgradeHelper
  module Rules
    module Devise
      class NoFoo < Rule
        subject "devise"
        deprecated "4.0", changelog: "Deprecate foo"
        removed "5.0"
        summary "Use bar instead of foo."
        autocorrect :safe

        def on_call(node)
          return unless node.name == :foo && node.message_loc

          add_offense(node.message_loc) { |fix| fix.replace(node.message_loc, "bar") }
        end
      end
    end
  end
end
```

`rake rules:doc` regenerates docs/RULES.md and docs/RULE_COUNTS.md from the
rule classes; the test suite fails when RULE_COUNTS.md is out of date.

## Security

The tool reads files and, with `--fix`, writes them back in place. Run fixes
on a clean git checkout so every change can be reviewed and reverted.
Symbolic links inside the directories it scans are skipped, so a link that
points outside the project is never read or rewritten; a link you name on the
command line is followed. Gemfile.lock lookups stop at the project root. It runs
no code from the project it scans, except rule files you name with
`--require` or allow with `--trust-config`. See [SECURITY.md](SECURITY.md) to
report a vulnerability.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). In short: `bundle install`, then
`bundle exec rake` runs RuboCop, the tests with coverage, and the
documentation check.

## License

MIT. Copyright 2026 Durable Programming, LLC. See [LICENSE.txt](LICENSE.txt).
