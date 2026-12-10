# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionMailer
      # Receiving mail through a mailer, +UserMailer.receive(raw_email)+
      # calling the mailer's +receive(email)+ instance method, was deprecated
      # in Rails 6.0 and removed in 6.1 in favor of Action Mailbox. Both the
      # class-level call and the instance method are reported.
      class Receive < Rule
        deprecated "6.0", changelog: "actionmailer: Deprecate ActionMailer::Base.receive in favor of Action Mailbox"
        removed "6.1", changelog: "actionmailer: Remove deprecated ActionMailer::Base.receive in favor of " \
                                  "Action Mailbox"
        summary "ActionMailer::Base.receive was removed; process inbound mail with Action Mailbox."

        MESSAGE = "Receiving mail through a mailer was removed in Rails 6.1; move the handling into an " \
                  "Action Mailbox (`ApplicationMailbox` routing to a mailbox's `process`)."

        # @param file [SourceFile]
        def initialize(file)
          super
          @mailer_bodies = []
        end

        # Records the bodies of mailer classes.
        # @param node [Prism::ClassNode]
        # @return [void]
        def on_class(node)
          return unless mailer_name?(constant_name(node.superclass)) || mailer_name?(constant_name(node.constant_path))

          @mailer_bodies << (node.location.start_offset...node.location.end_offset)
        end

        # +def receive(email)+ in a mailer.
        # @param node [Prism::DefNode]
        # @return [void]
        def on_def(node)
          return unless node.name == :receive && node.receiver.nil? && node.parameters&.requireds&.size == 1
          return unless @mailer_bodies.any? { |range| range.cover?(node.location.start_offset) }

          add_offense(node.name_loc, message: MESSAGE)
        end

        # +UserMailer.receive(raw)+ and +ActionMailer::Base.receive(raw)+.
        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          return unless node.name == :receive && arguments(node).size == 1
          return unless mailer_name?(constant_name(node.receiver))

          add_offense(node.message_loc, message: MESSAGE)
        end

        private

        def mailer_name?(name)
          !name.nil? && (name == "ActionMailer::Base" || name.end_with?("Mailer"))
        end
      end
    end
  end
end
