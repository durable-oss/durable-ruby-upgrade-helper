# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module Ruby
      # Taint and trust tracking stopped doing anything in Ruby 2.7, and the
      # methods were removed in 3.2.
      class Taint < Rule
        subject "ruby"
        deprecated "2.7", changelog: "NEWS: Object#taint, #untaint, #trust, #untrust no longer have an effect"
        removed "3.2", changelog: "NEWS: Removed methods: Kernel#taint, #untaint, #tainted?, #trust, #untrust, #untrusted?"
        summary "Remove taint and trust calls; Ruby 3.2 removed them."
        autocorrect :safe

        # Methods that returned their receiver and can simply be dropped.
        MARKERS = %i[taint untaint trust untrust].freeze
        # Predicates that have always returned false since Ruby 2.7.
        PREDICATES = %i[tainted? untrusted?].freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless (MARKERS + PREDICATES).include?(node.name)
          return if node.arguments || node.block

          # trust and untrust are plausible names for application methods.
          safe = !%i[trust untrust untrusted?].include?(node.name)
          if MARKERS.include?(node.name)
            message = "`#{node.name}` has done nothing since Ruby 2.7 and was removed in 3.2; remove the call."
            add_offense(node.message_loc, message: message, safe: safe) do |c|
              c.remove(node.call_operator_loc.start_offset...node.message_loc.end_offset) if node.receiver
            end
          else
            message = "`#{node.name}` has always returned false since Ruby 2.7 and was removed in 3.2."
            add_offense(node.message_loc, message: message, safe: false) do |c|
              c.replace(node, "false") unless node.receiver && !simple?(node.receiver)
            end
          end
        end

        private

        # Receivers that can be dropped without losing a side effect.
        def simple?(node)
          node.is_a?(Prism::LocalVariableReadNode) || node.is_a?(Prism::InstanceVariableReadNode) ||
            node.is_a?(Prism::SelfNode) || node.is_a?(Prism::StringNode) || constant_name(node)
        end
      end
    end
  end
end
