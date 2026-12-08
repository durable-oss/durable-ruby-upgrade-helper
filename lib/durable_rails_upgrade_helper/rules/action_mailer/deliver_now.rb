# frozen_string_literal: true

module DurableRailsUpgradeHelper
  module Rules
    module ActionMailer
      # Mail#deliver was deprecated in Rails 4.2 and removed in 5.0.
      class DeliverNow < Rule
        deprecated "4.2", changelog: "actionmailer: Add #deliver_later and #deliver_now methods and deprecate #deliver in favor of #deliver_now"
        removed "5.0", changelog: "actionmailer: Remove deprecated deliver and deliver! methods"
        summary "Use deliver_now or deliver_later instead of deliver."
        autocorrect :safe

        RENAMES = { deliver: "deliver_now", deliver!: "deliver_now!" }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          replacement = RENAMES[node.name]
          return unless replacement && mailer_call?(node.receiver)

          add_offense(node.message_loc, message: "`#{node.name}` was removed in Rails 5.0; use `#{replacement}` " \
                                                 "(or `deliver_later`).") do |c|
            c.replace(node.message_loc, replacement)
          end
        end

        private

        # +UserMailer.welcome(user)+
        def mailer_call?(node)
          node.is_a?(Prism::CallNode) && constant_name(node.receiver).to_s.end_with?("Mailer")
        end
      end
    end
  end
end
