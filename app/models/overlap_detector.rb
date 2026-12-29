# Finds candidate tickets for the current similarity checker and stores open overlap suggestions.
# People link, merge, or dismiss those suggestions.
class OverlapDetector
  def self.scan(ticket)
    new(ticket).scan
  end

  def self.scan_all
    Ticket.where(project: Project.active).find_each { scan(it) }
  end

  def self.close_same_team(project)
    ids = Overlap.open.joins(:ticket).where(tickets: { project_id: project.id }).includes(:ticket, :other_ticket)
      .select { it.ticket.team_id == it.other_ticket.team_id }.map(&:id)
    return if ids.empty?

    close_ids(ids)
  end

  def self.broadcast(*projects)
    projects.flat_map(&:teams).uniq.each { |team| TeamChannel.broadcast_to(team, { changed: "overlaps" }) }
  end

  def self.close_ids(ids)
    overlaps = Overlap.where(id: ids).includes(ticket: :project, other_ticket: :project)
    projects = overlaps.flat_map { [ it.ticket.project, it.other_ticket.project ] }.uniq
    Overlap.where(id: ids).delete_all
    broadcast(*projects)
  end

  def initialize(ticket)
    @ticket = ticket
  end

  def scan
    close_stale
    return unless scannable?

    rows = []
    matched = []
    open_for_ticket = Overlap.open_count_for(ticket.id)
    now = Time.current

    ranked_matches.each do |other, score|
      break if open_for_ticket >= Overlap::MAX_OPEN_PER_TICKET
      next if Overlap.open_count_for(other.id) >= Overlap::MAX_OPEN_PER_TICKET
      next if already_paired?(other)
      next if linked?(other)

      first, second = pair_ids(other)
      rows << { ticket_id: first, other_ticket_id: second, score:, status: "open", created_at: now, updated_at: now }
      matched << other
      open_for_ticket += 1
    end

    return if rows.empty?

    Overlap.insert_all(rows, unique_by: [ :ticket_id, :other_ticket_id ])
    self.class.broadcast(ticket.project, *matched.map(&:project))
  end

  private
    attr_reader :ticket

    def scannable?
      !ticket.project.archived?
    end

    def close_stale
      overlaps = Overlap.open.involving(ticket).includes(ticket: [ :project, :comments ], other_ticket: [ :project, :comments ])
      return if overlaps.empty?

      others = overlaps.map { it.ticket_id == ticket.id ? it.other_ticket : it.ticket }
      matched_ids = checker_matches(others).map { it[:ticket].id }.to_set
      stale_ids = overlaps.filter_map do |overlap|
        other = overlap.ticket_id == ticket.id ? overlap.other_ticket : overlap.ticket
        overlap.id if ticket.team_id == other.team_id || ticket.project.archived? || other.project.archived? || matched_ids.exclude?(other.id)
      end
      self.class.close_ids(stale_ids) if stale_ids.any?
    end

    def ranked_matches
      checker_matches(candidates).map { [ it[:ticket], it[:score] ] }
        .sort_by { |other, score| [ -score, other.project_id == ticket.project_id ? 1 : 0, other.id ] }
    end

    def checker_matches(others)
      ticket.comments.load unless ticket.association(:comments).loaded?
      OverlapSimilarity.current.matches(ticket, others)
    end

    def candidates
      Ticket.joins(:project).merge(Project.active)
        .where.not(id: ticket.id)
        .where.not(team_id: ticket.team_id)
        .includes(:comments, :project)
        .to_a
    end

    def already_paired?(other)
      first, second = pair_ids(other)
      Overlap.exists?(ticket_id: first, other_ticket_id: second)
    end

    def linked?(other)
      TicketLink.where(from_ticket_id: [ ticket.id, other.id ], to_ticket_id: [ ticket.id, other.id ]).exists?
    end

    def pair_ids(other)
      [ ticket.id, other.id ].minmax
    end
end
