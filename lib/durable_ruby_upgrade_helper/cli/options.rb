# frozen_string_literal: true

require "optparse"

module DurableRubyUpgradeHelper
  class CLI
    # Turns the command line into {Settings} for one run.
    class Options
      HELP_INTRO = <<~TEXT

        Finds code that newer versions of Ruby, Rails, or other gems deprecate or remove,
        and fixes what it can. With neither --scan nor --fix, it scans. Give both to report
        every offense and fix them. Each rule knows which release of its subject (Ruby, Rails,
        or a gem) deprecated and removed its pattern, so every offense is a removal, a
        deprecation, or upcoming; --removals / --deprecations narrow the run to one kind.

        VERSIONS is a comma-separated list of NAME=VERSION pairs, where NAME is ruby, rails,
        or a gem name: --target ruby=3.4,rails=7.1. Rules for a gem the project's Gemfile.lock
        lacks are skipped.

      TEXT
      HELP_EXIT_STATUS = <<~TEXT.chomp
        Exit status: 0 no offenses remain, 1 offenses remain, 2 bad option, config, rule name,
        or path, 3 a bug in this tool (a rule failed, or an internal error).
      TEXT
      private_constant :HELP_INTRO, :HELP_EXIT_STATUS

      # What the command line asked for. +message+ is text to print instead
      # of running (--help, --version).
      Settings = Struct.new(:scan, :fix, :unsafe, :diff, :format, :color, :only, :except, :target, :from,
                            :modernize, :removals, :deprecations, :requires, :config, :trust_config, :root,
                            :list, :debug, :message, keyword_init: true) do
        # @return [Symbol] the fixes to apply, one of {Runner::FIX_LEVELS}
        def fix_level
          return :none unless fix

          unsafe ? :unsafe : :safe
        end

        # @return [Boolean] whether to write fixes (--diff shows them instead)
        def writing?
          fix && !diff
        end

        # @return [Boolean] whether to print each offense, not just the summary
        def list_offenses?
          scan || !fix
        end

        # --removals and --deprecations pick phases; neither or both means all.
        # @return [Array<Symbol>]
        def phases
          selected = []
          selected << :removed if removals
          selected.push(:deprecated, :upcoming) if deprecations
          selected.empty? || selected.size == Lifecycle::PHASES.size ? Lifecycle::PHASES : selected
        end

        # @return [Hash] the {Runner} keywords that pick rules and versions
        def selection
          { target: target, from: from, only: only, except: except, modernize: modernize, phases: phases }
        end
      end

      # @param color [Boolean] whether text output is colored unless --[no-]color says otherwise
      def initialize(color: false)
        @settings = Settings.new(scan: false, fix: false, unsafe: false, diff: false, format: "text", color: color,
                                 only: [], except: [], target: [], from: [], requires: [])
      end

      # @param argv [Array<String>]
      # @return [Array(Settings, Array<String>)] the settings and the paths to check
      # @raise [OptionParser::ParseError] for a bad option
      def parse(argv)
        paths = parser.parse(argv)
        [@settings.dup.freeze, paths]
      end

      # @return [Array<String>] every option spelling, for suggesting a correction
      def option_names
        switches = parser.top.list.select { |item| item.respond_to?(:long) }
        switches.flat_map { |switch| switch.long + switch.short }
      end

      private

      def parser
        @parser ||= OptionParser.new do |o|
          o.banner = "Usage: ruby-upgrade-helper [options] [PATH...]"
          o.separator HELP_INTRO
          mode_options(o)
          phase_options(o)
          selection_options(o)
          output_options(o)
          o.separator ""
          o.separator HELP_EXIT_STATUS
        end
      end

      def mode_options(opts)
        opts.separator "Mode:"
        opts.on("-s", "--scan", "Report offenses") { @settings.scan = true }
        opts.on("-f", "--fix", "Apply safe fixes and write files") { @settings.fix = true }
        opts.on("-F", "--fix-unsafe", "Also apply fixes that may change behavior (implies --fix)") do
          @settings.fix = @settings.unsafe = true
        end
        opts.on("-d", "--diff", "Print fixes as a diff instead of writing files (implies --fix)") do
          @settings.fix = @settings.diff = true
        end
      end

      def phase_options(opts)
        opts.separator ""
        opts.separator "Phases (judged against --target, else the versions in Gemfile.lock and .ruby-version):"
        opts.on("-R", "--removals", "Only code that is broken at that version (removed APIs)") do
          @settings.removals = true
        end
        opts.on("-D", "--deprecations", "Only code that still runs but is deprecated (or will be)") do
          @settings.deprecations = true
        end
      end

      def selection_options(opts)
        opts.separator ""
        opts.separator "Selection:"
        opts.on("--from VERSIONS", "Versions the project runs today; skip what they already removed") do |v|
          @settings.from << v
        end
        opts.on("-t", "--target VERSIONS", "Versions to upgrade to; skip what is deprecated after them") do |v|
          @settings.target << v
        end
        opts.on("-m", "--modernize", "Also run rules for code that works but has a newer idiom") do
          @settings.modernize = true
        end
        opts.on("--only RULES", Array, "Run only these rules (comma-separated)") { |v| @settings.only.concat(v) }
        opts.on("--except RULES", Array, "Skip these rules (comma-separated)") { |v| @settings.except.concat(v) }
        project_options(opts)
      end

      def project_options(opts)
        opts.on("-r", "--require GLOB", "Load extra rule files (repeatable)") { |v| @settings.requires << v }
        opts.on("-c", "--config FILE", "Config file (default: ROOT/#{Config::FILE_NAME})") { |v| @settings.config = v }
        opts.on("--trust-config", "Let the config's require: list load Ruby files from the project") do
          @settings.trust_config = true
        end
        opts.on("--root DIR", "Project root (default: the single directory given, else the current one)") do |v|
          @settings.root = v
        end
      end

      def output_options(opts)
        opts.separator ""
        opts.separator "Output:"
        opts.on("--format FORMAT", %w[text json], "text (default) or json") { |v| @settings.format = v }
        opts.on("--[no-]color", "Colorize text output (default: when stdout is a terminal and NO_COLOR is unset)") do |v|
          @settings.color = v
        end
        opts.on("-l", "--list-rules", "List rules and exit") { @settings.list = true }
        opts.on("-v", "--version", "Print the version and exit") { @settings.message ||= VERSION }
        opts.on("--debug", "Show the backtrace of an internal error, for a bug report") { @settings.debug = true }
        opts.on("-h", "--help", "Print this help and exit") { @settings.message ||= opts.to_s }
      end
    end
  end
end
