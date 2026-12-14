# Ruby API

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

To run with a project's config file and its own rules, see
[CONFIGURATION.md](CONFIGURATION.md#loading-rule-files). The full API is on
[rubydoc.info](https://rubydoc.info/gems/durable-ruby-upgrade-helper).
