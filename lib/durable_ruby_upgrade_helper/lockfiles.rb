# frozen_string_literal: true

require "set"

module DurableRubyUpgradeHelper
  # Finds the Gemfile.lock that governs a source file, and the gems it locks.
  #
  # Lookups walk up from the file's directory but never leave the project
  # root, so a scan reads no lockfile outside the project. Results are cached
  # for the life of the object; a {Runner} makes one per run.
  class Lockfiles
    LOCKED_GEM = /\A {4}([\w.-]+) \(/

    # @param root [String] project root; lookups stop there
    def initialize(root)
      @root = File.expand_path(root)
      @lockfiles = {}
      @gems = {}
    end

    # @param path [String] a source file
    # @return [String, nil] the nearest Gemfile.lock in the file's directory
    #   or a parent up to the root; nil when there is none or the file is
    #   outside the root
    def lockfile_for(path)
      lookup(File.dirname(File.expand_path(path)))
    end

    # @param path [String] a source file
    # @param name [String] a gem name
    # @return [Boolean] whether the lockfile governing +path+ locks +name+
    def locked?(path, name)
      lockfile = lockfile_for(path)
      !lockfile.nil? && gems(lockfile).include?(name)
    end

    private

    def lookup(dir)
      return @lockfiles[dir] if @lockfiles.key?(dir)

      @lockfiles[dir] = inside_root?(dir) ? lockfile_in_or_above(dir) : nil
    end

    def lockfile_in_or_above(dir)
      candidate = File.join(dir, "Gemfile.lock")
      return candidate if File.file?(candidate)

      dir == @root ? nil : lookup(File.dirname(dir))
    end

    def inside_root?(dir)
      dir == @root || dir.start_with?(File.join(@root, ""))
    end

    def gems(lockfile)
      @gems[lockfile] ||= File.foreach(lockfile).filter_map { |line| line[LOCKED_GEM, 1] }.to_set
    end
  end
end
