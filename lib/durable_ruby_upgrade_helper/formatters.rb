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
      def initialize(io, color: false, list_offenses: true)
        @io = io
        @color = color
        @list_offenses = list_offenses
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
                   "#{phase(offense)} #{status(offense)}#{paint(offense.rule_id, :bold)}: #{offense.message} " \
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

      def status(offense)
        if offense.corrected then paint("[Corrected] ", :green)
        elsif offense.correctable? && offense.safe? then paint("[Correctable] ", :yellow)
        elsif offense.correctable? then paint("[Unsafe correctable] ", :yellow)
        else ""
        end
      end

      def summary(report)
        line = "#{plural(report.files.size, "file")} inspected, #{plural(report.offense_count, "offense")} found"
        counts = report.phase_counts
        unless counts.empty?
          parts = PHASE_LABELS.filter_map do |key, (label, _)|
            next unless counts[key]

            key == :upcoming ? "#{counts[key]} upcoming" : plural(counts[key], label)
          end
          line << " (#{parts.join(", ")})"
        end
        if report.fix
          verb = report.write ? "corrected" : "fixable"
          line << ", #{report.corrected_count} #{verb}, #{report.remaining_count} remaining"
          changed = plural(report.changed_files.size, "file")
          line << (report.write ? "; #{changed} changed" : "; #{changed} would change (nothing written)")
        else
          safe = report.offenses.count { |o| o.correctable? && o.safe? }
          unsafe = report.offenses.count { |o| o.correctable? && !o.safe? }
          line << ", #{safe} fixable with --fix" if safe.positive?
          line << ", #{unsafe} more with --fix-unsafe" if unsafe.positive?
        end
        line << ", #{plural(report.errors.size, "file")} with errors" unless report.errors.empty?
        line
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
      def initialize(io, **)
        @io = io
      end

      # @param report [Report]
      # @return [void]
      def render(report)
        @io.puts JSON.pretty_generate(
          metadata: {
            version: VERSION, current: report.current.slice(report.subjects).to_h, at: report.at.to_h,
            target: report.target.to_h, from: report.from.to_h,
            fix: report.fix, write: report.write, rules: report.rules.map(&:rule_id)
          },
          files: report.files.map do |file|
            { path: file.path, error: file.error, changed: file.changed?, offenses: file.offenses.map { |o| o.to_h(report.at) } }
          end,
          summary: {
            files: report.files.size, offenses: report.offense_count, phases: report.phase_counts,
            corrected: report.corrected_count, remaining: report.remaining_count,
            changed_files: report.changed_files.size, errors: report.errors.size
          }
        )
      end
    end
  end
end
