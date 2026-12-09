# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Psych 3.1 (Ruby 2.6) moved safe_load's options and load's filename to
      # keyword arguments and deprecated the positional forms; Psych 4.0
      # (Ruby 3.1) accepts only the keywords.
      class PsychPositionalArguments < Rule
        subject "ruby"
        deprecated "2.6", changelog: "NEWS: Upgrade to Psych 3.1.0"
        removed "3.1"
        summary "Pass Psych.safe_load and Psych.load options as keywords."
        autocorrect :safe

        # Positional parameters after the YAML string, in order.
        KEYWORDS = {
          safe_load: %w[permitted_classes permitted_symbols aliases filename],
          load: %w[filename]
        }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          names = KEYWORDS[node.name]
          return unless names && %w[YAML Psych].include?(constant_name(node.receiver))

          extra = positional_arguments(node).drop(1)
          return if extra.empty? || extra.size > names.size
          return if extra.any? { |arg| arg.is_a?(Prism::SplatNode) || arg.is_a?(Prism::BlockArgumentNode) }

          add_offense(node.message_loc, message: "Psych 4.0 (Ruby 3.1) takes `#{names.first(extra.size).join(", ")}` " \
                                                 "only as keywords.") do |c|
            extra.each_with_index { |arg, i| c.insert_before(arg, "#{names[i]}: ") }
          end
        end
      end
    end
  end
end
