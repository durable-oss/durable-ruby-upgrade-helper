# Contributing

Bug reports, new rules, and fixes are welcome. Open an issue first for
anything larger than a single rule, so we can agree on the approach.

## Setup

The repository has a [devenv](https://devenv.sh) environment with the Ruby
and C toolchain it needs:

```bash
direnv allow      # or: devenv shell
bundle install
bundle exec rake  # RuboCop, tests with coverage, documentation check
```

Without devenv, any Ruby 3.1 or later with a C compiler works.

## Tasks

| Command | What it does |
| --- | --- |
| `bundle exec rake` | Everything CI runs |
| `bundle exec rake test` | Tests only |
| `bundle exec rake coverage` | Tests; fails below 95% line or 90% branch coverage |
| `bundle exec rake rubocop` | Lint |
| `bundle exec rake doc:check` | Fails on YARD warnings or undocumented methods |
| `bundle exec rake rules:doc` | Regenerates docs/RULES.md and docs/RULE_COUNTS.md |
| `bundle exec rake package:standalone` | Builds the Tebako executable into pkg/standalone (Docker) |
| `bundle exec rake package:image` | Builds the container image (Docker) |

`PRISM_VERSION=1.0.0 bundle update prism` runs the suite against an older
Prism, as CI does.

## Adding a rule

1. Add the class under `lib/durable_ruby_upgrade_helper/rules/<department>/`.
   The registry finds it by walking the `Rules` namespace; nothing to register.
2. Give it a `subject`, the `deprecated` and `removed` versions, and a
   `changelog:` source for each: the release note, NEWS entry, or upgrade
   guide line that says so, so a reviewer can check the versions.
3. Pick `autocorrect :safe` only if the fix keeps behavior the same in all
   ordinary code. When in doubt, `:unsafe`, or `:none` to report only.
4. Add tests next to the department's others in `test/rules/`: offenses it
   finds, code it must leave alone, and the fix (`assert_fix`,
   `assert_no_fix`, `assert_no_offense` in `test/test_helper.rb`).
5. Run `bundle exec rake rules:doc` and commit the regenerated docs.

## Pull requests

- One change per pull request, with a CHANGELOG.md line under `[Unreleased]`.
- `bundle exec rake` passes.
- Sign off your commits (`git commit -s`) to certify the
  [Developer Certificate of Origin](https://developercertificate.org).
- `.rubocop_todo.yml` records existing offenses. Don't add to it; removing
  entries is welcome.

## Releasing

Maintainers run `bin/release VERSION`. The script's header lists its steps.
