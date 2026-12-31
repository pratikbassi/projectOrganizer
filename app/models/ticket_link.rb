class TicketLink < ApplicationRecord
  include BroadcastsTeamChanges

  belongs_to :from_ticket, class_name: "Ticket", inverse_of: :outgoing_links
  belongs_to :to_ticket, class_name: "Ticket", inverse_of: :incoming_links

  enum :kind, { blocks: "blocks", related: "related" }, validate: true

  validates :to_ticket_id, uniqueness: { scope: [ :from_ticket_id, :kind ] }
  validate :tickets_are_distinct

  before_validation :normalize_related_pair

  def self.involving(ticket)
    where(from_ticket: ticket).or(where(to_ticket: ticket))
  end

  private
    def tickets_are_distinct
      errors.add(:to_ticket_id, "can't be the same ticket") if from_ticket_id.present? && from_ticket_id == to_ticket_id
    end

    def normalize_related_pair
      return unless related? && from_ticket_id && to_ticket_id && from_ticket_id > to_ticket_id

      self.from_ticket_id, self.to_ticket_id = to_ticket_id, from_ticket_id
    end

    def broadcast_team_change
      [ from_ticket, to_ticket ].compact.map(&:project).uniq.each do |project|
        change = { changed: "tickets", project_id: project.id }
        project.teams.each { |team| TeamChannel.broadcast_to(team, change) }
      end
    end
end
