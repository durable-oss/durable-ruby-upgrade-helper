# frozen_string_literal: true

require "set"

module DurableRubyUpgradeHelper
  # Finds the Gemfile.lock that governs a source file, and the gems it locks.
  # A project with a Gemfile but no lockfile yet (one that was never
  # bundled) falls back to the gems its Gemfile and gemspecs declare.
  #
  # Lookups walk up from the file's directory but never leave the project
  # root, so a scan reads no lockfile outside the project. Results are cached
  # for the life of the object; a {Runner} makes one per run.
  class Lockfiles
    LOCKED_GEM = /\A {4}([\w.-]+) \(/
    # gem "name" in a Gemfile, spec.add_dependency "name" in a gemspec.
    DECLARED_GEM = /^\s*(?:gem|\w+\.add_(?:runtime_|development_)?dependency)\s*\(?\s*["']([\w.-]+)["']/

    # @param root [String] project root; lookups stop there
    def initialize(root)
      @root = File.expand_path(root)
      @lookups = {}
      @gems = {}
    end

    # @param path [String] a source file
    # @return [String, nil] the nearest Gemfile.lock in the file's directory
    #   or a parent up to the root; nil when there is none or the file is
    #   outside the root
    def lockfile_for(path)
      lookup("Gemfile.lock", File.dirname(File.expand_path(path)))
    end

    # @param path [String] a source file
    # @return [String, nil] the nearest Gemfile, found the same way
    def gemfile_for(path)
      lookup("Gemfile", File.dirname(File.expand_path(path)))
    end

    # @param path [String] a source file
    # @return [Boolean] whether Bundler governs +path+: there is a
    #   Gemfile.lock, or a Gemfile that has not been bundled yet
    def bundled?(path)
      !(lockfile_for(path) || gemfile_for(path)).nil?
    end

    # @param path [String] a source file
    # @param name [String] a gem name
    # @return [Boolean] whether the bundle governing +path+ has +name+: the
    #   lockfile locks it, or, with no lockfile, the Gemfile or a gemspec
    #   beside it declares it
    def locked?(path, name)
      lockfile = lockfile_for(path)
      return gems(lockfile).include?(name) if lockfile

      gemfile = gemfile_for(path)
      !gemfile.nil? && declared(gemfile).include?(name)
    end

    private

    def lookup(name, dir)
      key = [name, dir]
      return @lookups[key] if @lookups.key?(key)

      @lookups[key] = inside_root?(dir) ? file_in_or_above(name, dir) : nil
    end

    def file_in_or_above(name, dir)
      candidate = File.join(dir, name)
      return candidate if File.file?(candidate)

      dir == @root ? nil : lookup(name, File.dirname(dir))
    end

    def inside_root?(dir)
      dir == @root || dir.start_with?(File.join(@root, ""))
    end

    def gems(lockfile)
      @gems[lockfile] ||= File.foreach(lockfile).filter_map { |line| line[LOCKED_GEM, 1] }.to_set
    end

    def declared(gemfile)
      @gems[gemfile] ||= [gemfile, *Dir.glob("*.gemspec", base: File.dirname(gemfile)).map do |spec|
        File.join(File.dirname(gemfile), spec)
      end].flat_map { |file| File.read(file).scan(DECLARED_GEM).flatten }.to_set
    end
  end
end
