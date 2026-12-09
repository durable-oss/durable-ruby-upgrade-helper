# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionMailer
      # Mail#deliver was deprecated in Rails 4.2. Rails 5.0 removed the
      # deprecated method, but MessageDelivery is a Delegator, so the call
      # still works: it falls through to Mail::Message#deliver and so skips
      # the mailer's rescue_from handlers, which deliver_now applies from 5.0.
      # Nothing raises (checked through 8.1), so no removal is recorded.
      class DeliverNow < Rule
        deprecated "4.2", changelog: "actionmailer: Add #deliver_later and #deliver_now methods and deprecate #deliver in favor of #deliver_now"
        changelog "5.0 actionmailer: Remove deprecated deliver and deliver! methods (calls now reach Mail::Message)"
        summary "Use deliver_now or deliver_later instead of deliver."
        autocorrect :safe

        RENAMES = { deliver: "deliver_now", deliver!: "deliver_now!" }.freeze

        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          replacement = RENAMES[node.name]
          return unless replacement && mailer_call?(node.receiver)

          add_offense(node.message_loc, message: "`#{node.name}` is deprecated since Rails 4.2; from 5.0 it goes " \
                                                 "straight to Mail, skipping the mailer's `rescue_from` handlers. " \
                                                 "Use `#{replacement}` (or `deliver_later`).") do |c|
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
