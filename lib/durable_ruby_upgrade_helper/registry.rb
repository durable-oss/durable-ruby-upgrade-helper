# frozen_string_literal: true

require "set"

module DurableRubyUpgradeHelper
  # A set of rules by id.
  #
  # {.default} holds the built-in rules (every concrete {Rule} subclass under
  # the {Rules} namespace, required by glob when this file loads) and any a
  # plugin registers with {DurableRubyUpgradeHelper.register_rule}. A run that
  # loads extra rule files (+--require+, a trusted config's +require:+) loads
  # them into its own copy, so they do not leak into later runs in the same
  # process.
  class Registry
    BUILTIN_GLOB = File.join(__dir__, "rules", "**", "*.rb")

    class << self
      # @return [Registry] the process-wide registry
      def default
        @default ||= new.tap(&:register_all)
      end

      # @return [Array<Class<Rule>>] {#all} of {.default}
      def all
        default.all
      end

      # @param id [String]
      # @return [Class<Rule>] {#find} in {.default}
      # @raise [UnknownRuleError] if no rule matches
      def find(id)
        default.find(id)
      end

      # Registers a rule in {.default}.
      # @param rule [Class<Rule>]
      # @param id [String]
      # @return [Class<Rule>]
      # @raise [ConfigurationError] (see {#register})
      def register(rule, id = rule.rule_id)
        default.register(rule, id)
      end

      # Loads rule files into {.default}.
      # @param patterns [Array<String>]
      # @return [Array<String>] the files required
      # @raise [ConfigurationError] (see {#load})
      def load(*patterns)
        default.load(*patterns)
      end

      # @param base [Class<Rule>]
      # @return [Array<Class<Rule>>] every class that inherits from +base+
      def rule_classes(base = Rule)
        base.subclasses.flat_map { |subclass| [subclass, *rule_classes(subclass)] }
      end

      # Requires rule files and returns the {Rule} classes whose bodies they
      # open, including classes an earlier file defined and these reopen.
      # What each file opened is kept for the life of the process, as
      # +require+ keeps the file itself, so a later registry that loads an
      # already-required file still gets its rules.
      #
      # @param files [Array<String>] real paths
      # @return [Array<Class<Rule>>]
      def require_rules(files)
        @rules_by_file ||= {}
        pending = files.reject { |file| @rules_by_file.key?(file) }
        opened = trace_rule_classes(pending) { pending.each { |file| require file } }
        pending.each { |file| @rules_by_file[file] = opened[file] }
        files.flat_map { |file| @rules_by_file[file] }.uniq
      end

      private

      # Runs the block and collects, per file in +files+, the Rule classes
      # whose +class+ bodies run in that file. Filtering by file keeps out
      # classes from other files and other threads.
      def trace_rule_classes(files, &)
        wanted = files.to_set
        opened = Hash.new { |hash, file| hash[file] = [] }
        trace = TracePoint.new(:class) do |event|
          klass = event.self
          next unless klass.is_a?(Class) && klass < Rule

          file = real_path(event.path)
          opened[file] << klass if wanted.include?(file)
        end
        trace.enable(&)
        opened
      end

      def real_path(path)
        File.realpath(path)
      rescue SystemCallError
        nil
      end
    end

    # @param rules [Hash{String => Class<Rule>}] rules by id
    def initialize(rules = {})
      @rules = rules.dup
    end

    # Copies keep their own rule table.
    # @param source [Registry]
    # @return [void]
    def initialize_copy(source)
      super
      @rules = @rules.dup
    end

    # @param rule [Class<Rule>]
    # @param id [String] defaults to the rule's own id
    # @return [Class<Rule>]
    # @raise [ConfigurationError] if the rule has no id or the id is taken by another class
    def register(rule, id = rule.rule_id)
      raise ConfigurationError, "#{rule} has no rule id; define it under Rules::<Department>" unless id

      existing = @rules[id]
      raise ConfigurationError, "rule id #{id} is taken by #{existing}" if existing && existing != rule

      @rules[id] = rule
    end

    # Registers every concrete rule class found under +namespace+.
    # @param namespace [Module]
    # @return [void]
    def register_all(namespace = Rules)
      namespace.constants.sort.each do |name|
        constant = namespace.const_get(name)
        if constant.is_a?(Class)
          register(constant) if constant < Rule && !constant.abstract?
        elsif constant.is_a?(Module) && constant.name&.start_with?(namespace.name)
          register_all(constant)
        end
      end
    end

    # Requires rule files and registers the concrete rules with ids that
    # they define.
    # @param patterns [Array<String>] files or glob patterns
    # @return [Array<String>] the files required
    # @raise [ConfigurationError] if a pattern matches nothing
    def load(*patterns)
      files = patterns.flat_map do |pattern|
        matches = Dir[File.expand_path(pattern)]
        raise ConfigurationError, "no rule files match #{pattern}" if matches.empty?

        matches
      end
      sources = files.map { |file| File.realpath(file) }
      opened = Registry.require_rules(sources)
      # A file required before, outside any registry, opened its classes
      # untraced; fall back to where their constants were first defined.
      located = Registry.rule_classes.select { |rule| first_defined_in?(rule, sources.to_set) }
      (opened | located).each { |rule| register(rule) if registrable?(rule) }
      files
    end

    # @return [Array<Class<Rule>>] every registered rule, sorted by id
    def all
      @rules.values.sort_by(&:rule_id)
    end

    # @param id [String] full rule id
    # @return [Class<Rule>, nil] the rule registered under exactly that id
    def [](id)
      @rules[id]
    end

    # @param id [String] full id ("ActiveRecord/UpdateAttributes") or the part after the slash
    # @return [Class<Rule>]
    # @raise [UnknownRuleError] if no rule matches; the message suggests
    #   close matches
    def find(id)
      @rules[id] ||
        @rules.values.find { |r| r.rule_id.split("/").last == id } ||
        raise(UnknownRuleError, "unknown rule: #{id}#{Suggestion.hint(id, ids_like(id))}")
    end

    private

    # Full ids when +id+ has a department, else the names after the slash.
    def ids_like(id)
      id.include?("/") ? @rules.keys : @rules.keys.map { |key| key.split("/").last }
    end

    def registrable?(rule)
      !rule.abstract? && !rule.name.nil? && !rule.rule_id.nil?
    end

    def first_defined_in?(rule, sources)
      return false if rule.name.nil?

      file, = Object.const_source_location(rule.name)
      # The file of a rule loaded earlier may be gone by now.
      !file.nil? && File.exist?(file) && sources.include?(File.realpath(file))
    end
  end

  Dir[Registry::BUILTIN_GLOB].each { |file| require file }
end
