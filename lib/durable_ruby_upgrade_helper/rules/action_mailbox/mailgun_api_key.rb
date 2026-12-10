# frozen_string_literal: true

module DurableRubyUpgradeHelper
  module Rules
    module ActionMailbox
      # The Mailgun ingress verified webhooks with +MAILGUN_INGRESS_API_KEY+ or
      # the +action_mailbox.mailgun_api_key+ credential until Rails 6.1
      # deprecated both for +MAILGUN_INGRESS_SIGNING_KEY+ and
      # +mailgun_signing_key+; 7.0 ignores the old names, so every inbound
      # email fails verification. Mailgun's webhook signing key is a separate
      # secret from the API key, so the value has to change too: there is no
      # automatic fix. Only references in Ruby are found; values kept in
      # encrypted credentials or deploy configuration have to be checked there.
      class MailgunApiKey < Rule
        deprecated "6.1", changelog: "actionmailbox: Deprecate Rails.application.credentials.action_mailbox.api_key " \
                                     "and MAILGUN_INGRESS_API_KEY in favor of ...signing_key and " \
                                     "MAILGUN_INGRESS_SIGNING_KEY"
        removed "7.0", changelog: "actionmailbox: Removed deprecated environment variable MAILGUN_INGRESS_API_KEY " \
                                  "and credentials.action_mailbox.mailgun_api_key"
        summary "Use Mailgun's webhook signing key (MAILGUN_INGRESS_SIGNING_KEY / mailgun_signing_key)."

        OLD = { "MAILGUN_INGRESS_API_KEY" => "MAILGUN_INGRESS_SIGNING_KEY",
                "mailgun_api_key" => "mailgun_signing_key" }.freeze

        # @param node [Prism::StringNode]
        # @return [void]
        def on_string(node)
          report(node) if node.unescaped == "MAILGUN_INGRESS_API_KEY"
        end

        # @param node [Prism::SymbolNode]
        # @return [void]
        def on_symbol(node)
          report(node) if node.unescaped == "mailgun_api_key"
        end

        # +credentials.action_mailbox.mailgun_api_key+
        # @param node [Prism::CallNode]
        # @return [void]
        def on_call(node)
          report(node.message_loc, "mailgun_api_key") if node.name == :mailgun_api_key && node.receiver
        end

        private

        def report(target, old = target.unescaped)
          add_offense(target, message: "`#{old}` is ignored from Rails 7.0; set Mailgun's webhook signing key as " \
                                       "`#{OLD.fetch(old)}` (a different secret from the API key).")
        end
      end
    end
  end
end
