# Leaves room between records so a move usually rewrites only the record that moved.
module GappedPosition
  extend ActiveSupport::Concern

  POSITION_GAP = 1_048_576

  included do
    validates :position, presence: true
  end

  private
    def gap_exhausted?(low, high)
      return false if high.nil?
      return high <= 1 if low.nil?

      high - low <= 1
    end

    def midpoint(low, high)
      if low.nil? && high.nil?
        POSITION_GAP
      elsif low.nil?
        high / 2
      elsif high.nil?
        low + POSITION_GAP
      else
        (low + high) / 2
      end
    end

    # Spreads records out again when repeated inserts have used up the gap. update_columns
    # skips callbacks so the board gets one live update from the move that follows.
    def rebalance_positions!(records)
      records.each_with_index { |record, index| record.update_columns(position: -(index + 1)) }
      records.each_with_index { |record, index| record.update_columns(position: (index + 1) * POSITION_GAP) }
    end

    def already_in_place?(ordered, before)
      current_index = ordered.index { it.id == id }
      return false if current_index.nil?

      desired_index = before ? ordered.index { it.id == before.id } : ordered.size
      desired_index -= 1 if before && current_index < desired_index
      current_index == desired_index
    end

    def position_among(siblings, before, reload_siblings)
      index = before ? siblings.index { it.id == before.id } : siblings.size
      low, high = gap_around(siblings, index)

      if gap_exhausted?(low, high)
        siblings = reload_siblings.call
        low, high = gap_around(siblings, index)
      end

      midpoint(low, high)
    end

    def gap_around(siblings, index)
      low = siblings[index - 1]&.position if index.positive?
      high = siblings[index]&.position
      [ low, high ]
    end
end
