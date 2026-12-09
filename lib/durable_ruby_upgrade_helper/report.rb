# frozen_string_literal: true

require "forwardable"

module DurableRubyUpgradeHelper
  # What happened to one file.
  class FileResult
    # What fixing a file produced:
    #
    # - +remaining+: offenses still present after fixing
    # - +corrected+: those of the original offenses the fixes removed
    # - +corrected_source+: source after fixes
    Fixes = Struct.new(:remaining, :corrected, :corrected_source, keyword_init: true)

    # @return [String]
    attr_reader :path
    # @return [Array<Offense>] offenses found in the original source
    attr_reader :offenses
    # @return [String, nil]
    attr_reader :original_source
    # @return [String, nil] why the file was skipped or only partly fixed
    attr_reader :error
    # @return [RuleError, nil] the rule failure that made the run skip the file
    attr_reader :rule_error

    # @param path [String]
    # @param offenses [Array<Offense>]
    # @param original_source [String, nil]
    # @param fixes [Fixes, nil] nil when the run did not fix
    # @param error [String, nil] defaults to the rule error's message
    # @param rule_error [RuleError, nil]
    def initialize(path:, offenses: [], original_source: nil, fixes: nil, error: nil, rule_error: nil)
      @path = path
      @offenses = offenses
      @original_source = original_source
      @fixes = fixes
      @corrected = (fixes ? fixes.corrected : []).to_h { |offense| [offense, true] }.compare_by_identity
      @error = error || (rule_error && "#{rule_error.message}; skipped")
      @rule_error = rule_error
    end

    # @return [Array<Offense>] offenses still present after fixing (same as offenses when not fixing)
    def remaining
      @fixes ? @fixes.remaining : offenses
    end

    # @return [String, nil] source after fixes, when the run fixed
    def corrected_source
      @fixes&.corrected_source
    end

    # @return [Integer] how many offenses the fixes removed
    def corrected_count
      @corrected.size
    end

    # @param offense [Offense] one of {#offenses}
    # @return [Boolean] whether a fix removed it (or would, when nothing is written)
    def corrected?(offense)
      @corrected.key?(offense)
    end

    # @return [Boolean] whether fixing changed the file
    def changed?
      !corrected_source.nil? && corrected_source != original_source
    end
  end

  # The outcome of a run over a project.
  class Report
    extend Forwardable

    # The versions behind a run:
    #
    # - +current+: read from the project's files
    # - +target+, +from+: given with --target and --from (or the config)
    # - +at+: what offense phases are judged against
    VersionContext = Struct.new(:current, :target, :from, :at, keyword_init: true) do
      # @param versions [Hash{Symbol => Versions}] any of the members; the rest are empty
      def self.build(**versions)
        new(**members.to_h { |name| [name, Versions.new] }, **versions)
      end
    end

    # @return [Array<FileResult>]
    attr_reader :files
    # @return [VersionContext]
    attr_reader :versions
    # @return [Array<Class<Rule>>] rules that ran
    attr_reader :rules
    # @return [Symbol] the fixes applied, one of {Runner::FIX_LEVELS}
    attr_reader :fix

    # @!method current
    #   @return [Versions] versions read from the project's files
    # @!method target
    #   @return [Versions]
    # @!method from
    #   @return [Versions]
    # @!method at
    #   @return [Versions] versions offense phases are judged against
    def_delegators :versions, :current, :target, :from, :at

    # @param files [Array<FileResult>]
    # @param rules [Array<Class<Rule>>]
    # @param versions [VersionContext]
    # @param fix [Symbol] one of {Runner::FIX_LEVELS}
    def initialize(files:, rules:, versions: VersionContext.build, fix: :none)
      @files = files
      @rules = rules
      @versions = versions
      @fix = fix
    end

    # @return [Boolean] whether the run worked out fixes
    def fixing?
      fix != :none
    end

    # @return [Array<String>] subjects of the rules that ran, Ruby first
    def subjects
      rules.map(&:subject).uniq.sort_by { |s| [Versions::LABELS.keys.index(s) || 2, s] }
    end

    # @return [Array<Offense>] offenses found before fixing
    def offenses
      files.flat_map(&:offenses)
    end

    # @return [Hash{Symbol => Integer}] offense counts by phase
    def phase_counts
      offenses.map { |o| o.phase(at) }.tally
    end

    # @return [Integer]
    def offense_count
      offenses.size
    end

    # @return [Integer]
    def corrected_count
      files.sum(&:corrected_count)
    end

    # @return [Integer] offenses left in the code after this run
    def remaining_count
      files.sum { |f| f.remaining.size }
    end

    # @return [Array<FileResult>]
    def changed_files
      files.select(&:changed?)
    end

    # @return [Array<FileResult>]
    def errors
      files.select(&:error)
    end

    # @return [Array<FileResult>] files skipped because a rule failed
    def rule_errors
      files.select(&:rule_error)
    end

    # @return [Boolean] whether the code is clean after this run
    def clean?
      remaining_count.zero?
    end
  end
end
