# frozen_string_literal: true

require_relative "../support/inherit_application_base"

module DurableRailsUpgradeHelper
  module Rules
    module ActiveJob
      # Jobs inherit from ApplicationJob since Rails 5.0.
      class ApplicationJob < Support::InheritApplicationBase
        deprecated "5.0"
        summary "Jobs should inherit from ApplicationJob."
        category :modernization
        autocorrect :safe
        files "**/app/jobs/**/*.rb"
        self.framework_class = "ActiveJob::Base"
        self.app_class = "ApplicationJob"
        self.directory = "app/jobs"
      end
    end
  end
end
