# Configuration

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

## Loading rule files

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

See [WRITING_RULES.md](WRITING_RULES.md) for how to write them.
