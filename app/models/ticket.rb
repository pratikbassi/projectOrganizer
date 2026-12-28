class Ticket < ApplicationRecord
  include BroadcastsTeamChanges
  include GappedPosition

  belongs_to :project
  belongs_to :column
  belongs_to :assignee, class_name: "User", optional: true
  has_many :comments, -> { order(:created_at, :id) }, dependent: :delete_all

  enum :priority, { low: "low", medium: "medium", high: "high" }, default: :medium, validate: true

  validates :title, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 10_000 }
  validate :column_is_on_the_board, if: :column_id_changed?
  validate :assignee_is_on_the_team, if: -> { assignee_id_changed? && assignee_id }

  before_validation :place_at_end_of_column, if: :needs_placement?

  delegate :team, to: :project

  # Puts this ticket in `column`, in front of `before_id` or at the end of the column.
  def move_to!(column_id:, before_id: nil)
    project.with_lock do
      reload
      target = project.columns.find_by(id: column_id)
      unless target
        errors.add(:column_id, "isn't on this board")
        raise ActiveRecord::RecordInvalid, self
      end

      before = find_before_ticket(target, before_id)
      return self if already_at?(target, before)

      self.column = target
      self.position = position_for(target, before)
      save!
    end
  end

  private
    def team_change
      super.merge(project_id:)
    end

    def column_is_on_the_board
      errors.add(:column_id, "isn't on this board") unless project&.columns&.exists?(id: column_id)
    end

    def assignee_is_on_the_team
      errors.add(:assignee_id, "isn't on this team") unless project&.team&.memberships&.exists?(user_id: assignee_id)
    end

    def needs_placement?
      new_record? || (column_id_changed? && !position_changed?)
    end

    def place_at_end_of_column
      return unless column

      self.position = (column.tickets.where.not(id:).maximum(:position) || 0) + POSITION_GAP
    end

    def find_before_ticket(target, before_id)
      return if before_id.blank?

      before = project.tickets.find_by(id: before_id)
      if before.nil? || before.id == id || before.column_id != target.id
        errors.add(:before_id, "isn't a place in that column")
        raise ActiveRecord::RecordInvalid, self
      end
      before
    end

    def already_at?(target, before)
      return false unless column_id == target.id

      ordered = target.tickets.order(:position, :id).to_a
      current_index = ordered.index { it.id == id }
      desired_index = before ? ordered.index { it.id == before.id } : ordered.size
      desired_index -= 1 if before && current_index < desired_index
      current_index == desired_index
    end

    def position_for(target, before)
      siblings = target.tickets.where.not(id:).order(:position, :id).to_a
      index = before ? siblings.index { it.id == before.id } : siblings.size
      low = siblings[index - 1]&.position if index.positive?
      high = siblings[index]&.position

      if gap_exhausted?(low, high)
        rebalance_column!(target)
        siblings = target.tickets.where.not(id:).order(:position, :id).to_a
        low = siblings[index - 1]&.position if index.positive?
        high = siblings[index]&.position
      end

      midpoint(low, high)
    end

    def rebalance_column!(column)
      rebalance_positions!(column.tickets.order(:position, :id).lock.to_a)
    end
end
