# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Which rules and offenses a run reports: the versions it judges against,
  # rule names to run or skip, and the phases to keep. {Runner} builds one
  # from its keyword arguments.
  class Selection
    # @return [Versions] versions to upgrade to; offenses deprecated after them are skipped
    attr_reader :target
    # @return [Versions] versions the project runs today; patterns they already removed are skipped
    attr_reader :from
    # @return [Array<String>] run just these rules (empty: all)
    attr_reader :only
    # @return [Array<String>] skip these rules
    attr_reader :except
    # @return [Array<Symbol>] phases to report and fix (see {Lifecycle::PHASES})
    attr_reader :phases

    # @param target [Versions, Hash, String, nil] by subject, e.g. "ruby=3.4,rails=7.1"
    # @param from [Versions, Hash, String, nil] by subject
    # @param only [Array<String>]
    # @param except [Array<String>]
    # @param modernize [Boolean, nil] also run modernization rules
    # @param phases [Array<Symbol>]
    # @raise [ConfigurationError] for malformed versions
    def initialize(target: nil, from: nil, only: [], except: [], modernize: false, phases: Lifecycle::PHASES)
      @target = Versions.parse(target, what: "target")
      @from = Versions.parse(from, what: "from")
      @only = only
      @except = except
      @modernize = modernize == true
      @phases = phases
    end

    # @return [Boolean] whether modernization rules run
    def modernize?
      @modernize
    end

    # @return [Boolean] whether every phase is kept
    def all_phases?
      (Lifecycle::PHASES - phases).empty?
    end

    # This selection with the config's +target+, +from+, and +modernize+
    # filled in where this one leaves them open.
    #
    # @param config [Config]
    # @return [Selection]
    def under(config)
      Selection.new(target: config.target.merge(target), from: config.from.merge(from), only: only,
                    except: except, modernize: modernize? || config.modernize, phases: phases)
    end
  end
end
