# Flags tickets on the same project that belong to different teams and have similar titles.
# Suggestions stay open until someone links, merges, or dismisses them.
class OverlapDetector
  TITLE_THRESHOLD = 0.45
  CANDIDATE_LIMIT = 20

  def self.scan(ticket)
    new(ticket).scan
  end

  def self.scan_all
    shared = ProjectTeam.group(:project_id).having("COUNT(*) > 1").select(:project_id)
    Ticket.where(project: Project.active.where(id: shared)).find_each { scan(it) }
  end

  def self.close_same_team(project)
    ids = Overlap.open.joins(:ticket).where(tickets: { project_id: project.id }).includes(:ticket, :other_ticket)
      .select { it.ticket.team_id == it.other_ticket.team_id }.map(&:id)
    return if ids.empty?

    Overlap.where(id: ids).delete_all
    broadcast(project)
  end

  def self.broadcast(project)
    project.teams.each { |team| TeamChannel.broadcast_to(team, { changed: "overlaps" }) }
  end

  def initialize(ticket)
    @ticket = ticket
  end

  def scan
    close_stale
    return unless scannable?

    rows = []
    open_for_ticket = Overlap.open_count_for(ticket.id)
    now = Time.current

    candidates.each do |other, score|
      break if open_for_ticket >= Overlap::MAX_OPEN_PER_TICKET
      next if Overlap.open_count_for(other.id) >= Overlap::MAX_OPEN_PER_TICKET
      next if already_paired?(other)
      next if linked?(other)

      first, second = pair_ids(other)
      rows << { ticket_id: first, other_ticket_id: second, score:, status: "open", created_at: now, updated_at: now }
      open_for_ticket += 1
    end

    return if rows.empty?

    Overlap.insert_all(rows, unique_by: [ :ticket_id, :other_ticket_id ])
    self.class.broadcast(ticket.project)
  end

  private
    attr_reader :ticket

    def scannable?
      !ticket.project.archived? && ticket.project.project_teams.offset(1).exists?
    end

    def close_stale
      stale = Overlap.open.involving(ticket).includes(:ticket, :other_ticket).select { it.ticket.team_id == it.other_ticket.team_id }
      return if stale.empty?

      Overlap.where(id: stale.map(&:id)).delete_all
      self.class.broadcast(ticket.project)
    end

    def candidates
      score_sql = Ticket.sanitize_sql_array([ "similarity(tickets.title, ?) AS overlap_score", ticket.title ])
      order_sql = Ticket.sanitize_sql_array([ "similarity(tickets.title, ?) DESC, tickets.id", ticket.title ])
      ticket.project.tickets
        .where.not(id: ticket.id)
        .where.not(team_id: ticket.team_id)
        .where("tickets.title % ?", ticket.title)
        .where("similarity(tickets.title, ?) >= ?", ticket.title, TITLE_THRESHOLD)
        .select("tickets.*", score_sql)
        .order(Arel.sql(order_sql))
        .limit(CANDIDATE_LIMIT)
        .map { |other| [ other, other.overlap_score.to_f ] }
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
