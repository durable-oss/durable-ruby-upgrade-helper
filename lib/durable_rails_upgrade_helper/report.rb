# frozen_string_literal: true

module DurableRailsUpgradeHelper
  # What happened to one file.
  class FileResult
    # @return [String]
    attr_reader :path
    # @return [Array<Offense>] offenses found in the original source
    attr_reader :offenses
    # @return [Array<Offense>] offenses still present after fixing (same as offenses when not fixing)
    attr_reader :remaining
    # @return [String, nil]
    attr_reader :original_source
    # @return [String, nil] source after fixes, when it changed
    attr_reader :corrected_source
    # @return [String, nil] why the file was skipped or only partly fixed
    attr_reader :error

    # @param path [String]
    # @param offenses [Array<Offense>]
    # @param remaining [Array<Offense>]
    # @param original_source [String, nil]
    # @param corrected_source [String, nil]
    # @param error [String, nil]
    def initialize(path:, offenses: [], remaining: offenses, original_source: nil, corrected_source: nil, error: nil)
      @path = path
      @offenses = offenses
      @remaining = remaining
      @original_source = original_source
      @corrected_source = corrected_source
      @error = error
    end

    # @return [Boolean] whether fixing changed the file
    def changed?
      !corrected_source.nil? && corrected_source != original_source
    end
  end

  # The outcome of a run over a project.
  class Report
    # @return [Array<FileResult>]
    attr_reader :files
    # @return [String, nil] Rails version read from Gemfile.lock
    attr_reader :rails_version
    # @return [String, nil]
    attr_reader :target
    # @return [String, nil]
    attr_reader :from
    # @return [String, nil] Rails version offense phases are judged against
    attr_reader :at
    # @return [Array<Class<Rule>>] rules that ran
    attr_reader :rules
    # @return [Boolean]
    attr_reader :fix
    # @return [Boolean]
    attr_reader :write

    # @param files [Array<FileResult>]
    # @param rules [Array<Class<Rule>>]
    # @param rails_version [String, nil]
    # @param target [String, nil]
    # @param from [String, nil]
    # @param at [String, nil]
    # @param fix [Boolean]
    # @param write [Boolean]
    def initialize(files:, rules:, rails_version: nil, at: nil, target: nil, from: nil, fix: false, write: true)
      @files = files
      @rules = rules
      @rails_version = rails_version
      @target = target
      @from = from
      @at = at
      @fix = fix
      @write = write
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
      offenses.count(&:corrected)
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

    # @return [Boolean] whether the code is clean after this run
    def clean?
      remaining_count.zero?
    end
  end
end
