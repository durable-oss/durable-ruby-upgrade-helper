# frozen_string_literal: true

module DurableRubyUpgradeHelper
  class Rule
    # Questions rules ask about Prism nodes. The general ones (a call's
    # arguments, a hash's pairs, a constant's name, a receiver chain) come
    # from DurableRubyCodeEdit::NodeQueries. Private to rules.
    module NodeQueries
      include DurableRubyCodeEdit::NodeQueries

      private

      # Whether +node+ is +config.<path...>+ (or +Rails.application.config.<path...>+).
      def config_call?(node, *path)
        chain = call_chain(node)
        chain.last(path.size + 1) == ["config", *path]
      end
    end
  end
end
