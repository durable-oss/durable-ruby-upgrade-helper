# frozen_string_literal: true

require_relative "../support/inherit_application_base"

module DurableRailsUpgradeHelper
  module Rules
    module ActiveRecord
      # Models inherit from ApplicationRecord since Rails 5.0.
      class ApplicationRecord < Support::InheritApplicationBase
        deprecated "5.0"
        summary "Models should inherit from ApplicationRecord."
        category :modernization
        autocorrect :safe
        files "**/app/models/**/*.rb"
        self.framework_class = "ActiveRecord::Base"
        self.app_class = "ApplicationRecord"
        self.directory = "app/models"
      end
    end
  end
end
