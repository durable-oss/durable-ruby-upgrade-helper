# frozen_string_literal: true

module DurableRubyUpgradeHelper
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
    # @return [RuleError, nil] the rule failure that made the run skip the file
    attr_reader :rule_error

    # @param path [String]
    # @param offenses [Array<Offense>]
    # @param remaining [Array<Offense>]
    # @param corrected [Array<Offense>] those of +offenses+ the fixes removed
    # @param original_source [String, nil]
    # @param corrected_source [String, nil]
    # @param error [String, nil]
    # @param rule_error [RuleError, nil]
    def initialize(path:, offenses: [], remaining: offenses, corrected: [], original_source: nil,
                   corrected_source: nil, error: nil, rule_error: nil)
      @path = path
      @offenses = offenses
      @remaining = remaining
      @corrected = corrected.to_h { |offense| [offense, true] }.compare_by_identity
      @original_source = original_source
      @corrected_source = corrected_source
      @error = error
      @rule_error = rule_error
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
    # @return [Array<FileResult>]
    attr_reader :files
    # @return [Versions] versions read from the project's files
    attr_reader :current
    # @return [Versions]
    attr_reader :target
    # @return [Versions]
    attr_reader :from
    # @return [Versions] versions offense phases are judged against
    attr_reader :at
    # @return [Array<Class<Rule>>] rules that ran
    attr_reader :rules
    # @return [Symbol] the fixes applied, one of {Runner::FIX_LEVELS}
    attr_reader :fix

    # @param files [Array<FileResult>]
    # @param rules [Array<Class<Rule>>]
    # @param current [Versions]
    # @param target [Versions]
    # @param from [Versions]
    # @param at [Versions]
    # @param fix [Symbol] one of {Runner::FIX_LEVELS}
    def initialize(files:, rules:, current: Versions.new, at: Versions.new, target: Versions.new,
                   from: Versions.new, fix: :none)
      @files = files
      @rules = rules
      @current = current
      @target = target
      @from = from
      @at = at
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
