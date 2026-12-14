# Writing rules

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

`rake rules:doc` regenerates [RULES.md](RULES.md) and
[RULE_COUNTS.md](RULE_COUNTS.md) from the rule classes; the test suite fails
when RULE_COUNTS.md is out of date.
