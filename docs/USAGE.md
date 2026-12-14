# Usage

## What it checks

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
[RULES.md](RULES.md); [RULE_COUNTS.md](RULE_COUNTS.md) counts them per
release.

Rules come in two kinds. Deprecation rules find code that a release
deprecates, removes, or gives a new meaning to; they always run.
Modernization rules find code that still works but has a newer idiom
(`params.expect`, `after_create_commit`, Turbo data attributes,
`ApplicationRecord`); they run with `--modernize`, or when named with `--only`.

## Modes

Flags pick the mode. `--scan` reports offenses, `--fix` rewrites files, and
the two together do both. With neither, it scans.

Safe fixes keep behavior the same in ordinary code. Unsafe fixes
(`--fix-unsafe`) are usually right, but can be wrong: `update_attributes` may
belong to something other than a model, `render text:` served HTML, and
`redirect_to :back` needs a fallback route, which the fix sets to `root_path`.
Review those diffs. Rules marked "report" have no mechanical fix.

## Examples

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

## Silencing a line

Add a trailing comment, optionally naming rules. In ERB, use an ERB comment on
the same line (`<%# ruby-upgrade-helper:disable %>`).

```ruby
before_filter :legacy # ruby-upgrade-helper:disable ActionController/FilterToAction
```

## Exit status

| Status | Meaning |
| --- | --- |
| 0 | No offenses remain (after fixing, with `--fix`) |
| 1 | Offenses remain |
| 2 | Bad option, config file, rule name, or path; nothing was checked |
| 3 | A bug in this tool. Either a rule failed on some file (that file was skipped; the others were checked and fixed), or the run stopped on an internal error. Run the same command with `--debug` for the backtrace, and please [report it](https://github.com/durable-oss/durable-ruby-upgrade-helper/issues). |
