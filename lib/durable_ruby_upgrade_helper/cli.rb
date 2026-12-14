# frozen_string_literal: true

require_relative "cli/options"

module DurableRubyUpgradeHelper
  # Command-line entry point.
  #
  # Mode comes from flags: --scan reports offenses, --fix corrects them, and
  # both together do both. With neither, it scans. {Options} parses the flags.
  class CLI
    EXIT_CODES = {
      clean: 0,
      offenses: 1,
      # Bad option, config file, rule name, or path: nothing was checked.
      error: 2,
      # A bug in this tool: a rule raised, or something else failed unexpectedly.
      bug: 3
    }.freeze
    BUG_REPORT_URL = "https://github.com/durable-oss/durable-ruby-upgrade-helper/issues"

    # @param argv [Array<String>]
    # @param out [IO]
    # @param err [IO]
    # @return [Integer] exit status
    def self.start(argv = ARGV, out: $stdout, err: $stderr)
      new(out: out, err: err).run(argv)
    end

    # @param out [IO]
    # @param err [IO]
    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
      @options = Options.new(color: default_color?(out))
    end

    # @param argv [Array<String>]
    # @return [Integer] exit status: 0 clean, 1 offenses remain, 2 bad input,
    #   3 a bug in this tool
    # @raise [StandardError] an unexpected error, re-raised under --debug
    def run(argv)
      @settings, paths = @options.parse(argv)
      return print_message if @settings.message

      execute(paths.empty? ? ["."] : paths)
    rescue OptionParser::ParseError, Error => e
      @err.puts "ruby-upgrade-helper: #{input_error_message(e)}"
      EXIT_CODES.fetch(:error)
    rescue StandardError => e
      raise if @settings&.debug

      @err.puts "ruby-upgrade-helper: internal error: #{e.class}: #{e.message}"
      @err.puts bug_report_hint
      EXIT_CODES.fetch(:bug)
    end

    private

    def print_message
      @out.puts @settings.message
      EXIT_CODES.fetch(:clean)
    end

    def execute(paths)
      runner = build_runner(paths)
      return list_rules(runner.rules) if @settings.list

      report = runner.run
      Writer.write(report) if @settings.writing?
      output(report)
      exit_status(report)
    end

    def build_runner(paths)
      root = File.expand_path(project_root(paths))
      # Rules loaded for this run go into a copy, not the process-wide registry.
      registry = Registry.default.dup
      registry.load(*@settings.requires) unless @settings.requires.empty?
      config = Config.load(root: root, path: @settings.config, trust: @settings.trust_config, registry: registry)
      Runner.new(paths: paths, root: root, config: config, registry: registry, fix: @settings.fix_level,
                 **@settings.selection)
    end

    def project_root(paths)
      return @settings.root if @settings.root

      paths.size == 1 && File.directory?(paths.first) ? paths.first : Dir.pwd
    end

    # Color when stdout is a terminal, unless NO_COLOR is set (https://no-color.org).
    def default_color?(out)
      return false if ENV.fetch("NO_COLOR", "") != ""

      out.respond_to?(:tty?) && out.tty?
    end

    def output(report)
      print_diff(report) if @settings.diff
      formatter = Formatters.fetch(@settings.format)
      # With --diff, the diff owns stdout and the text summary goes to stderr.
      target_io = @settings.diff && @settings.format == "text" ? @err : @out
      formatter.new(target_io, color: @settings.color && !@settings.diff, list_offenses: @settings.list_offenses?,
                               written: @settings.writing?).render(report)
    end

    def print_diff(report)
      report.changed_files.each do |file|
        @out.print Diff.unified(file.original_source, file.corrected_source, path: file.path)
      end
    end

    # A rule that raised is a bug in this tool: say so, and fail the run even
    # if the files it did inspect are clean.
    def exit_status(report)
      failed = report.rule_errors
      return report.clean? ? EXIT_CODES.fetch(:clean) : EXIT_CODES.fetch(:offenses) if failed.empty?

      failed.each { |file| print_backtrace(file.rule_error) } if @settings.debug
      @err.puts "ruby-upgrade-helper: skipped #{failed.size} file(s) because a rule failed."
      @err.puts bug_report_hint
      EXIT_CODES.fetch(:bug)
    end

    def print_backtrace(rule_error)
      @err.puts rule_error.message
      @err.puts(rule_error.cause.backtrace.map { |line| "  #{line}" }) if rule_error.cause&.backtrace
    end

    def bug_report_hint
      "This is a bug; please report it at #{BUG_REPORT_URL} with the message above " \
        "and the output of the same command run with --debug."
    end

    # OptionParser suggests a correction for some typos but not others
    # (--fxi), in its own format; give every mistyped option the same hint.
    def input_error_message(error)
      return error.message unless error.is_a?(OptionParser::InvalidOption)

      typed = error.args.first.to_s.split("=").first
      "#{error.reason}: #{error.args.join(" ")}#{Suggestion.hint(typed, @options.option_names)}"
    end

    def list_rules(rules)
      width = rules.map { |r| r.rule_id.size }.max.to_i
      RulesDoc.groups(rules).each do |(subject, version), group|
        @out.puts "#{Versions.label(subject)} #{version}"
        group.each do |rule|
          fix = { safe: "fix", unsafe: "unsafe fix", none: "report" }.fetch(rule.autocorrect)
          @out.puts format("  %-#{width}s  %-12s  %-10s  %s", rule.rule_id, status(rule), fix, rule.summary)
        end
      end
      EXIT_CODES.fetch(:clean)
    end

    def status(rule)
      return "modernize" if rule.modernization?
      return "per setting" if rule.versions_per_offense

      rule.removed_in ? "removed #{rule.removed_in}" : "deprecated"
    end
  end
end
