class Comment < ApplicationRecord
  include BroadcastsTeamChanges

  belongs_to :ticket, counter_cache: true
  belongs_to :user

  normalizes :body, with: -> { it.strip }
  validates :body, presence: true, length: { maximum: 10_000 }

  delegate :project, to: :ticket
  delegate :team, to: :project

  private
    def team_change
      { changed: "comments", project_id: ticket.project_id, ticket_id: }
    end
end
