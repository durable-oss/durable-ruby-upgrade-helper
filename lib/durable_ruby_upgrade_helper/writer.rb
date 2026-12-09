# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # Writes fixed files back to disk. {Runner} only computes fixes, so a run
  # that fails part way through has changed nothing.
  module Writer
    module_function

    # Writes the corrected source of every file the run changed.
    #
    # @param report [Report]
    # @return [Array<String>] paths written
    # @raise [WriteError] if a file cannot be written; files before it in
    #   the report have been written
    def write(report)
      report.changed_files.map do |file|
        File.write(file.path, file.corrected_source)
        file.path
      rescue SystemCallError => e
        raise WriteError, "could not write #{file.path}: #{e.message}"
      end
    end
  end
end
