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
    transaction do
      lock_for_merge!
      keep, absorb = tickets.partition { it.id == keep_ticket_id.to_i }.map(&:first)
      reject_merge!("Choose one of the overlapping tickets to keep") unless keep && absorb

      description = merged_description(keep, absorb)
      if description.length > Ticket::DESCRIPTION_LIMIT
        reject_merge!("Together these descriptions are too long to merge. Shorten one first.")
      end

      keep.update!(description:)
      move_comments(absorb, keep)
      move_links(absorb, keep)
      absorb.destroy!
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
      if ticket.team&.organization_id && other_ticket.team&.organization_id &&
          ticket.team.organization_id != other_ticket.team.organization_id
        errors.add(:other_ticket_id, "must belong to the same organization")
      end
    end

    # Reloads after locking, so a merge that waited for another one sees its result.
    # Projects are locked before tickets, the same order ticket edits use.
    def lock_for_merge!
      ticket_ids = [ ticket_id, other_ticket_id ]
      Project.where(id: Ticket.where(id: ticket_ids).select(:project_id)).order(:id).lock.load
      Ticket.where(id: ticket_ids).order(:id).lock.load
      reload
      raise ActiveRecord::RecordNotFound unless open?
    end

    def reject_merge!(message)
      errors.add(:base, message)
      raise ActiveRecord::RecordInvalid, self
    end

    def merged_description(keep, absorb)
      [ keep.description, absorb.title, absorb.description ].compact_blank.join("\n\n")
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
      ids = [ link.from_ticket_id, link.to_ticket_id ].map { it == absorb.id ? keep.id : it }
      return if ids.uniq.one?

      # Related links are stored with the lower id first, so look them up that way too.
      ids.sort! if link.related?
      TicketLink.find_or_create_by!(from_ticket_id: ids.first, to_ticket_id: ids.last, kind: link.kind)
    end

    def broadcast_team_change
      OverlapDetector.broadcast(ticket.project, other_ticket.project)
    end
end
