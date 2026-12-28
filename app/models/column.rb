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
      ordered = project.columns.order(:position, :id).to_a
      return self if already_in_place?(ordered, before)

      self.position = position_among(ordered.reject { it.id == id }, before, -> { reloaded_siblings })
      save!
    end
  end

  private
    def broadcast_teams
      project.teams
    end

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

    def reloaded_siblings
      rebalance_positions!(project.columns.order(:position, :id).lock.to_a)
      project.columns.where.not(id:).order(:position, :id).to_a
    end
end
