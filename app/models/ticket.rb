class Ticket < ApplicationRecord
  include BroadcastsTeamChanges

  belongs_to :project
  belongs_to :column
  belongs_to :assignee, class_name: "User", optional: true

  enum :priority, { low: "low", medium: "medium", high: "high" }, default: :medium, validate: true

  validates :title, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 10_000 }
  validate :column_is_on_the_board, if: :column_id_changed?
  validate :assignee_is_on_the_team, if: -> { assignee_id_changed? && assignee_id }

  delegate :team, to: :project

  private
    # Names the project so that only browsers showing its board refetch.
    def team_change
      super.merge(project_id:)
    end

    def column_is_on_the_board
      errors.add(:column_id, "isn't on this board") unless project&.columns&.exists?(id: column_id)
    end

    def assignee_is_on_the_team
      errors.add(:assignee_id, "isn't on this team") unless project&.team&.memberships&.exists?(user_id: assignee_id)
    end
end
