class Overlap < ApplicationRecord
  include BroadcastsTeamChanges

  MAX_OPEN_PER_TICKET = 5

  belongs_to :ticket
  belongs_to :other_ticket, class_name: "Ticket"

  enum :status, { open: "open", dismissed: "dismissed", linked: "linked" }, default: :open, validate: true

  validates :other_ticket_id, uniqueness: { scope: :ticket_id }
  validates :score, numericality: { greater_than_or_equal_to: 0 }
  validate :tickets_are_ordered
  validate :tickets_are_comparable

  def self.involving(ticket)
    where(ticket: ticket).or(where(other_ticket: ticket))
  end

  def self.open_count_for(ticket_id)
    open.involving_id(ticket_id).count
  end

  def self.involving_id(ticket_id)
    where(ticket_id: ticket_id).or(where(other_ticket_id: ticket_id))
  end

  def tickets
    [ ticket, other_ticket ]
  end

  def dismiss!
    update!(status: :dismissed)
  end

  def link!
    transaction do
      TicketLink.find_or_create_by!(from_ticket: ticket, to_ticket: other_ticket, kind: :related)
      update!(status: :linked)
    end
  end

  # Keeps one ticket, moves the other's comments and links onto it, then deletes the other.
  def merge!(keep_ticket_id)
    keep, absorb = tickets.partition { it.id == keep_ticket_id.to_i }.map(&:first)
    unless keep && absorb
      errors.add(:keep_ticket_id, "must be one of the overlapping tickets")
      raise ActiveRecord::RecordInvalid, self
    end

    with_project_locks(keep, absorb) do
      transaction do
        keep.update!(description: merged_description(keep, absorb))
        move_comments(absorb, keep)
        move_links(absorb, keep)
        absorb.destroy!
      end
    end
  end

  private
    def tickets_are_ordered
      return if ticket_id.blank? || other_ticket_id.blank? || ticket_id < other_ticket_id

      errors.add(:other_ticket_id, "must come after the first ticket")
    end

    def tickets_are_comparable
      return if ticket.blank? || other_ticket.blank?
      errors.add(:other_ticket_id, "can't be the same ticket") if ticket_id == other_ticket_id
      errors.add(:other_ticket_id, "must belong to another team") if ticket.team_id == other_ticket.team_id
    end

    def with_project_locks(keep, absorb, &block)
      projects = [ keep.project, absorb.project ].uniq.sort_by(&:id)
      lock_projects(projects, &block)
    end

    def lock_projects(projects, &block)
      return yield if projects.empty?

      projects.first.with_lock { lock_projects(projects.drop(1), &block) }
    end

    def merged_description(keep, absorb)
      extra = [ absorb.title, absorb.description.presence ].compact.join("\n")
      [ keep.description.presence, extra ].compact.join("\n\n").truncate(10_000, omission: "")
    end

    def move_comments(absorb, keep)
      absorb.comments.update_all(ticket_id: keep.id, updated_at: Time.current)
      keep.update_columns(comments_count: keep.comments.count, updated_at: Time.current)
    end

    def move_links(absorb, keep)
      TicketLink.involving(absorb).find_each do |link|
        rewrite_link(link, absorb, keep)
        link.destroy!
      end
    end

    def rewrite_link(link, absorb, keep)
      from_id = link.from_ticket_id == absorb.id ? keep.id : link.from_ticket_id
      to_id = link.to_ticket_id == absorb.id ? keep.id : link.to_ticket_id
      return if from_id == to_id

      TicketLink.find_or_create_by!(from_ticket_id: from_id, to_ticket_id: to_id, kind: link.kind)
    end

    def broadcast_team_change
      OverlapDetector.broadcast(ticket.project, other_ticket.project)
    end

    def broadcast_teams
      (ticket.project.teams + other_ticket.project.teams).uniq
    end

    def team_change
      { changed: "overlaps" }
    end
end
