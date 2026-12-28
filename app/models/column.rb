class Column < ApplicationRecord
  include BroadcastsTeamChanges
  include GappedPosition

  belongs_to :project
  has_many :tickets

  validates :name, presence: true, length: { maximum: 50 }

  before_validation :place_at_end, on: :create
  before_destroy :ensure_deletable

  delegate :team, to: :project

  # Puts this column in front of `before_id`, or at the end of the board.
  def move_to!(before_id: nil)
    project.with_lock do
      reload
      before = find_before_column(before_id)
      return self if already_at?(before)

      self.position = position_for(before)
      save!
    end
  end

  private
    def team_change
      { changed: "projects", project_id: }
    end

    def place_at_end
      return unless project

      self.position = (project.columns.where.not(id:).maximum(:position) || 0) + POSITION_GAP
    end

    def ensure_deletable
      errors.add(:base, "A board needs at least one column") if project.columns.where.not(id:).none?
      errors.add(:base, "Move or delete its tickets first") if tickets.exists?
      throw :abort if errors.any?
    end

    def find_before_column(before_id)
      return if before_id.blank?

      before = project.columns.find_by(id: before_id)
      if before.nil? || before.id == id
        errors.add(:before_id, "isn't a place on this board")
        raise ActiveRecord::RecordInvalid, self
      end
      before
    end

    def already_at?(before)
      ordered = project.columns.order(:position, :id).to_a
      current_index = ordered.index { it.id == id }
      desired_index = before ? ordered.index { it.id == before.id } : ordered.size
      desired_index -= 1 if before && current_index < desired_index
      current_index == desired_index
    end

    def position_for(before)
      siblings = project.columns.where.not(id:).order(:position, :id).to_a
      index = before ? siblings.index { it.id == before.id } : siblings.size
      low = siblings[index - 1]&.position if index.positive?
      high = siblings[index]&.position

      if gap_exhausted?(low, high)
        rebalance_positions!(project.columns.order(:position, :id).lock.to_a)
        siblings = project.columns.where.not(id:).order(:position, :id).to_a
        low = siblings[index - 1]&.position if index.positive?
        high = siblings[index]&.position
      end

      midpoint(low, high)
    end
end
