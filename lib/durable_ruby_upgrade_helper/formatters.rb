# frozen_string_literal: true

require "json"

module DurableRubyUpgradeHelper
  # Turn a {Report} into output.
  module Formatters
    # @param name [String] "text" or "json"
    # @return [Class]
    # @raise [ConfigurationError] for an unknown format
    def self.fetch(name)
      { "text" => Text, "json" => Json }.fetch(name) do
        raise ConfigurationError, "unknown format #{name.inspect} (expected text or json)"
      end
    end

    # Human-readable output in the style of RuboCop.
    class Text
      COLORS = { red: 31, green: 32, yellow: 33, cyan: 36, bold: 1, dim: 2 }.freeze

      # @param io [IO]
      # @param color [Boolean]
      # @param list_offenses [Boolean] print each offense, not just the summary
      # @param written [Boolean] whether the fixes were written to disk
      def initialize(io, color: false, list_offenses: true, written: true)
        @io = io
        @color = color
        @list_offenses = list_offenses
        @written = written
      end

      # @param report [Report]
      # @return [void]
      def render(report)
        @at = report.at
        @io.puts header(report)
        @io.puts
        report.files.each { |file| render_file(file) }
        @io.puts summary(report)
      end

      private

      def header(report)
        parts = ["Inspected #{plural(report.files.size, "file")} with #{plural(report.rules.size, "rule")}"]
        subjects = report.subjects
        current = report.current.slice(subjects)
        parts << "project runs #{current}" unless current.empty?
        parts << "upgrading from #{report.from}" unless report.from.empty?
        parts << "target #{report.target}" unless report.target.empty?
        judged = subjects.map { |s| "#{Versions.label(s)} #{report.at[s] || "latest"}" }
        parts << "phases judged against #{judged.join(", ")}" unless judged.empty?
        parts.join("; ")
      end

      def render_file(file)
        @io.puts "#{paint(file.path, :yellow)}: #{paint(file.error, :red)}" if file.error
        return unless @list_offenses

        file.offenses.each do |offense|
          @io.puts "#{paint(file.path, :cyan)}:#{offense.line}:#{offense.column}: " \
                   "#{phase(offense)} #{status(file, offense)}#{paint(offense.rule_id, :bold)}: #{offense.message} " \
                   "#{paint("(#{offense.lifecycle})", :dim)}"
          @io.puts "  #{offense.source_line}"
          @io.puts "  #{" " * (offense.column - 1)}#{"^" * offense.length}"
        end
      end

      PHASE_LABELS = { removed: ["removal", :red], deprecated: ["deprecation", :yellow], upcoming: ["upcoming", :dim] }.freeze
      private_constant :PHASE_LABELS

      def phase(offense)
        label, color = PHASE_LABELS.fetch(offense.phase(@at))
        paint(label, color)
      end

      def status(file, offense)
        if file.corrected?(offense) then paint("[Corrected] ", :green)
        elsif offense.correctable? && offense.safe? then paint("[Correctable] ", :yellow)
        elsif offense.correctable? then paint("[Unsafe correctable] ", :yellow)
        else ""
        end
      end

      def summary(report)
        line = "#{plural(report.files.size, "file")} inspected, #{plural(report.offense_count, "offense")} found"
        breakdown = phase_breakdown(report.phase_counts)
        line << " (#{breakdown})" unless breakdown.empty?
        line << (report.fixing? ? fix_summary(report) : fixable_summary(report.offenses))
        line << ", #{plural(report.errors.size, "file")} with errors" unless report.errors.empty?
        line
      end

      # "2 removals, 1 deprecation"
      def phase_breakdown(counts)
        PHASE_LABELS.filter_map do |key, (label, _)|
          next unless counts[key]

          key == :upcoming ? "#{counts[key]} upcoming" : plural(counts[key], label)
        end.join(", ")
      end

      # What a fixing run did, or would do under --diff.
      def fix_summary(report)
        verb = @written ? "corrected" : "fixable"
        changed = plural(report.changed_files.size, "file")
        ", #{report.corrected_count} #{verb}, #{report.remaining_count} remaining" +
          (@written ? "; #{changed} changed" : "; #{changed} would change (nothing written)")
      end

      # What a scan could fix, and with which flag.
      def fixable_summary(offenses)
        safe = offenses.count { |o| o.correctable? && o.safe? }
        unsafe = offenses.count { |o| o.correctable? && !o.safe? }
        text = +""
        text << ", #{safe} fixable with --fix" if safe.positive?
        text << ", #{unsafe} more with --fix-unsafe" if unsafe.positive?
        text
      end

      def plural(count, word)
        "#{count} #{word}#{"s" unless count == 1}"
      end

      def paint(text, color)
        @color ? "\e[#{COLORS.fetch(color)}m#{text}\e[0m" : text
      end
    end

    # Machine-readable output.
    class Json
      # @param io [IO]
      # @param written [Boolean] whether the fixes were written to disk
      def initialize(io, written: true, **)
        @io = io
        @written = written
      end

      # @param report [Report]
      # @return [void]
      def render(report)
        @io.puts JSON.pretty_generate(
          metadata: {
            version: VERSION, current: report.current.slice(report.subjects).to_h, at: report.at.to_h,
            target: report.target.to_h, from: report.from.to_h,
            fix: report.fix, write: report.fixing? && @written, rules: report.rules.map(&:rule_id)
          },
          files: report.files.map { |file| file_hash(file, report.at) },
          summary: {
            files: report.files.size, offenses: report.offense_count, phases: report.phase_counts,
            corrected: report.corrected_count, remaining: report.remaining_count,
            changed_files: report.changed_files.size, errors: report.errors.size
          }
        )
      end

      private

      def file_hash(file, versions)
        offenses = file.offenses.map { |o| o.to_h(versions).merge(corrected: file.corrected?(o)) }
        { path: file.path, error: file.error, changed: file.changed?, offenses: offenses }
      end
    end
  end
end
