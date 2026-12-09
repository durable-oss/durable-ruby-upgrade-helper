# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # When a release deprecated a pattern and when a release removed it (or
  # changed its meaning), and where an offense stands relative to a given
  # version. Versions are versions of the lifecycle's subject: "ruby",
  # "rails", or a gem name.
  #
  # Phases, for a project evaluated against version +v+ of the subject:
  # - +:upcoming+   v is older than the deprecation: nothing warns yet
  # - +:deprecated+ the code runs but warns
  # - +:removed+    the code fails (or silently means something else)
  class Lifecycle
    PHASES = %i[upcoming deprecated removed].freeze

    # @return [String] what the versions are versions of
    attr_reader :subject
    # @return [String] version that deprecated the pattern
    attr_reader :deprecated_in
    # @return [String, nil] version that removed it; nil if it still works
    attr_reader :removed_in

    # @param deprecated_in [String]
    # @param removed_in [String, nil]
    # @param subject [String] "ruby", "rails", or a gem name
    def initialize(deprecated_in:, removed_in: nil, subject: "rails")
      @deprecated_in = deprecated_in
      @removed_in = removed_in
      @subject = subject
    end

    # @param version [String, Gem::Version, Versions, nil] the subject's version
    #   to evaluate against (a {Versions} is looked up by subject); nil means
    #   "the latest", so anything with a removal counts as removed
    # @return [Symbol] one of {PHASES}
    def phase(version)
      version = version[subject] if version.is_a?(Versions)
      return removed_in ? :removed : :deprecated if version.nil?

      version = Gem::Version.new(version.to_s)
      if removed_in && version >= Gem::Version.new(removed_in) then :removed
      elsif version >= Gem::Version.new(deprecated_in) then :deprecated
      else :upcoming
      end
    end

    # @return [String] e.g. "Rails 5.0, removed in 5.1"
    def to_s
      text = "#{Versions.label(subject)} #{deprecated_in}"
      return text unless removed_in
      return "#{text}, removed" if removed_in == deprecated_in

      "#{text}, removed in #{removed_in}"
    end
  end
end
