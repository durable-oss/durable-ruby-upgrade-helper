# frozen_string_literal: true

require_relative "../support/inherit_application_base"

module DurableRailsUpgradeHelper
  module Rules
    module ActionMailer
      # Mailers inherit from ApplicationMailer since Rails 5.0.
      class ApplicationMailer < Support::InheritApplicationBase
        deprecated "5.0"
        summary "Mailers should inherit from ApplicationMailer."
        category :modernization
        autocorrect :safe
        files "**/app/mailers/**/*.rb"
        self.framework_class = "ActionMailer::Base"
        self.app_class = "ApplicationMailer"
        self.directory = "app/mailers"
      end
    end
  end
end
