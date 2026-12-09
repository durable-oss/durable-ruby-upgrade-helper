# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # ERB.new's positional safe_level, trim_mode, and eoutvar gave way to
      # keywords in Ruby 2.6; safe_level stopped meaning anything with $SAFE
      # in 3.0, and from 3.1 every positional option warns.
      class ErbPositionalArguments < Rule
        subject "ruby"
        deprecated "2.6", changelog: "NEWS: Add :trim_mode and :eoutvar keyword arguments to ERB.new"
        changelog "3.1 NEWS: ERB#initialize warns safe_level and later arguments even without -w"
        summary "Pass ERB.new's trim_mode and eoutvar as keywords, and drop safe_level."
        autocorrect :safe

        KEYWORDS = [nil, "trim_mode", "eoutvar"].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :new && constant_name(node.receiver) == "ERB"

          args = positional_arguments(node)
          extra = args.drop(1)
          return if extra.empty? || extra.size > KEYWORDS.size
          return if extra.any? { |arg| arg.is_a?(Prism::SplatNode) || arg.is_a?(Prism::BlockArgumentNode) }

          add_offense(node.message_loc, message: "`ERB.new` takes `trim_mode:` and `eoutvar:` as keywords; " \
                                                 "the positional forms warn since Ruby 3.1.") do |c|
            keywords = extra.each_with_index.filter_map do |arg, i|
              "#{KEYWORDS[i]}: #{arg.slice}" if KEYWORDS[i] && !arg.is_a?(Prism::NilNode)
            end
            all = arguments(node)
            text = [args.first, *keywords, *all.drop(args.size)].map { |a| a.is_a?(String) ? a : a.slice }
            c.replace(all.first.location.start_offset...all.last.location.end_offset, text.join(", "))
          end
        end
      end
    end
  end
end
