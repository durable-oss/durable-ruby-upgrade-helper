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

```bash
gem install durable-ruby-upgrade-helper
```

The gem needs Ruby 3.1 or later, but the project you check can be on any
Ruby: the tool reads its source and never runs it. A standalone Linux binary
and a Docker image bring their own Ruby; see
[docs/INSTALLATION.md](docs/INSTALLATION.md).

## Usage

```bash
# Report everything. Exits 1 when offenses remain.
ruby-upgrade-helper path/to/app

# Only what matters for moving from Rails 6.0 to 6.1
ruby-upgrade-helper --from rails=6.0 --target rails=6.1 path/to/app

# Preview the safe fixes as a diff, then apply them
ruby-upgrade-helper --diff path/to/app
ruby-upgrade-helper --fix path/to/app

# Also apply unsafe fixes (review the diff)
ruby-upgrade-helper --fix-unsafe path/to/app

# Include modernization rules, which flag code that works but has a newer idiom
ruby-upgrade-helper --modernize path/to/app
```

Current versions come from `Gemfile.lock`, `.ruby-version`, or
`.tool-versions`; rules for gems the lockfile lacks are skipped. Exit status
is 0 when no offenses remain, 1 when some do, 2 for bad input, and 3 for a
bug in this tool.

To silence a line, add `# ruby-upgrade-helper:disable`, optionally followed by
rule names.

## Documentation

- [Usage](docs/USAGE.md): what it checks, modes, more examples, exit status
- [Configuration](docs/CONFIGURATION.md): `.ruby-upgrade-helper.yml`
- [Rules](docs/RULES.md): every rule, its versions, and its sources
  ([counts per release](docs/RULE_COUNTS.md))
- [Writing rules](docs/WRITING_RULES.md): add your own
- [Ruby API](docs/RUBY_API.md): run it from Ruby code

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
