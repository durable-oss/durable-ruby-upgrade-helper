# frozen_string_literal: true

require_relative "../support/method_renames"

module DurableRailsUpgradeHelper
  module Rules
    module ActiveStorage
      # Active Storage methods renamed in Rails 6.1.
      class RenamedMethods < Support::MethodRenames
        summary "Use url and create_and_upload! instead of service_url and create_after_upload!."
        changelog(
          "6.1 activestorage: Deprecate service_url methods in favour of url",
          "6.1 activestorage: Replace Blob.create_after_upload! with Blob.create_and_upload! and deprecate the former",
          "7.0 activestorage: Remove deprecated methods: build_after_upload, create_after_upload! in favor of create_and_upload!, and service_url in favor of url"
        )

        # Other libraries define service_url too, so the fix needs --fix-unsafe.
        rename :service_url, "url", receiver: :any, deprecated: "6.1", removed: "7.0", fix: :unsafe
        rename :create_after_upload!, "create_and_upload!", receiver: "ActiveStorage::Blob",
                                                            deprecated: "6.1", removed: "7.0"
        rename :build_after_upload, receiver: "ActiveStorage::Blob", deprecated: "6.1", removed: "7.0",
                                    hint: "use `create_and_upload!`, or `build_after_unfurling` and `upload_without_unfurling`"
      end
    end
  end
end
