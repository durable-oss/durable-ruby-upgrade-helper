# frozen_string_literal: true

module DurableRubyUpgradeHelper
  # The set of edits that fixes one offense. Rules build it inside the block they
  # pass to {Rule#add_offense}. The edits are applied together or not at all.
  #
  # Every editing method (+replace+, +remove+, +insert_before+,
  # +insert_after+, +remove_lines+, +rename_key+, +remove_list_element+,
  # +remove_list_elements+) comes from DurableRubyCodeEdit::EditSet.
  class Correction < DurableRubyCodeEdit::EditSet
  end
end
