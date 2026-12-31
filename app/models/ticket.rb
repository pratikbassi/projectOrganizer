class Ticket < ApplicationRecord
  include BroadcastsTeamChanges
  include GappedPosition

  belongs_to :project
  belongs_to :column
  belongs_to :team
  belongs_to :assignee, class_name: "User", optional: true
  has_many :comments, -> { order(:created_at, :id) }, dependent: :delete_all
  has_many :outgoing_links, class_name: "TicketLink", foreign_key: :from_ticket_id, dependent: :delete_all, inverse_of: :from_ticket
  has_many :incoming_links, class_name: "TicketLink", foreign_key: :to_ticket_id, dependent: :delete_all, inverse_of: :to_ticket
  has_many :overlaps, dependent: :delete_all
  has_many :paired_overlaps, class_name: "Overlap", foreign_key: :other_ticket_id, dependent: :delete_all, inverse_of: :other_ticket

  enum :priority, { low: "low", medium: "medium", high: "high" }, default: :medium, validate: true

  DESCRIPTION_LIMIT = 10_000

  validates :title, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: DESCRIPTION_LIMIT }
  validate :column_is_on_the_board, if: :column_id_changed?
  validate :team_is_on_the_project, if: :team_id_changed?
  validate :assignee_is_on_the_team, if: -> { (assignee_id_changed? || team_id_changed?) && assignee_id }

  before_validation :assign_default_team, on: :create
  before_validation :place_at_end_of_column, if: :needs_placement?
  after_commit :scan_overlaps, on: %i[ create update ]
  # Runs before the overlaps are deleted, so it has to come first.
  before_destroy :remember_overlap_projects, prepend: true
  after_destroy_commit -> { OverlapDetector.broadcast(*@overlap_projects) }

  def self.blocked_ids(ticket_ids)
    return [] if ticket_ids.empty?

    TicketLink.blocks.where(from_ticket_id: ticket_ids)
      .joins("INNER JOIN tickets blockers ON blockers.id = ticket_links.to_ticket_id")
      .where(<<~SQL.squish)
        blockers.column_id <> (
          SELECT columns.id FROM columns
          WHERE columns.project_id = blockers.project_id
          ORDER BY columns.position DESC, columns.id DESC
          LIMIT 1
        )
      SQL
      .distinct.pluck(:from_ticket_id)
  end

  def blocked?
    self.class.blocked_ids([ id ]).include?(id)
  end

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
      ordered = target.tickets.select(:id, :position).order(:position, :id).to_a
      return self if self.column_id == target.id && already_in_place?(ordered, before)

      self.column = target
      self.position = position_among(ordered.reject { it.id == id }, before, -> { reloaded_siblings(target) })
      save!
    end
  end

  private
    def scan_overlaps
      return unless previously_new_record? || saved_change_to_title? || saved_change_to_description? || saved_change_to_team_id?

      OverlapScanJob.perform_later(self)
    end

    def remember_overlap_projects
      ids = Overlap.open.involving(self).flat_map { [ it.ticket_id, it.other_ticket_id ] }.uniq
      @overlap_projects = Project.where(id: Ticket.where(id: ids).select(:project_id)).to_a
    end

    def broadcast_teams
      project.teams
    end

    def team_change
      super.merge(project_id:)
    end

    def column_is_on_the_board
      errors.add(:column_id, "isn't on this board") unless project&.columns&.exists?(id: column_id)
    end

    def team_is_on_the_project
      errors.add(:team_id, "isn't on this project") unless project&.project_teams&.exists?(team_id:)
    end

    def assignee_is_on_the_team
      errors.add(:assignee_id, "isn't on this team") unless team&.memberships&.exists?(user_id: assignee_id)
    end

    def assign_default_team
      self.team_id ||= project&.team_id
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

    def rebalance_column!(column)
      rebalance_positions!(column.tickets.order(:position, :id).lock.to_a)
    end

    def reloaded_siblings(column)
      rebalance_column!(column)
      column.tickets.where.not(id:).select(:id, :position).order(:position, :id).to_a
    end
end
