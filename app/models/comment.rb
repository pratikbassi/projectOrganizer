class Comment < ApplicationRecord
  include BroadcastsTeamChanges

  belongs_to :ticket, counter_cache: true
  belongs_to :user

  normalizes :body, with: -> { it.strip }
  validates :body, presence: true, length: { maximum: 10_000 }

  delegate :project, to: :ticket

  after_commit :scan_ticket_overlaps

  private
    def scan_ticket_overlaps
      ticket.association(:comments).reset
      OverlapDetector.scan(ticket)
    end

    def broadcast_teams
      project.teams
    end

    def team_change
      { changed: "comments", project_id: ticket.project_id, ticket_id: }
    end
end
