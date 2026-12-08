# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRailsUpgradeHelper
  module Rules
    module ActionController
      # Test response predicates renamed in Rails 5.2.
      class TestResponsePredicates < Support::MethodRenames
        summary "Use successful?/not_found?/server_error? on test responses."
        changelog(
          "5.2 actionpack: success?, missing? and error? are deprecated in favor of successful?, not_found? and server_error?",
          "6.0 actionpack: Remove deprecated methods in ActionDispatch::TestResponse"
        )
        files "**/test/**/*.rb", "**/spec/**/*.rb"

        { success?: "successful?", missing?: "not_found?", error?: "server_error?" }.each do |from, to|
          rename from, to, receiver: :response, args: 0, deprecated: "5.2", removed: "6.0"
        end
        # RSpec predicate matchers call the same methods.
        rename :be_success, "be_successful", receiver: :implicit, args: 0, deprecated: "5.2", removed: "6.0"
        rename :be_missing, "be_not_found", receiver: :implicit, args: 0, deprecated: "5.2", removed: "6.0"
        # be_error is also used with non-response subjects.
        rename :be_error, "be_server_error", receiver: :implicit, args: 0, deprecated: "5.2", removed: "6.0",
                                             fix: :unsafe
      end
    end
  end
end
