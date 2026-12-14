# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Works out which Rails a project runs from the gems it locks.
  #
  # @example
  #   RailsVersion.detect({ "activerecord" => "7.1.3" }) # => "7.1.3"
  module RailsVersion
    # Rails ships as gems that share one version; a project that locks only
    # some of them (activerecord without rails, say) still runs that Rails.
    COMPONENTS = %w[railties activesupport activemodel activerecord actionpack actionview
                    activejob actionmailer actioncable activestorage actionmailbox actiontext].freeze

    # @param gems [Hash{String => String}] locked versions by gem name
    # @return [String, nil] the rails gem's version, else the first Rails
    #   component's; nil when the project locks neither
    def self.detect(gems)
      gems["rails"] || gems.values_at(*COMPONENTS).compact.first
    end
  end
end
