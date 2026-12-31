# Finds candidate tickets for the current similarity checker and stores open overlap suggestions.
# People link, merge, or dismiss those suggestions.
class OverlapDetector
  CANDIDATE_LIMIT = 200

  def self.scan(ticket)
    new(ticket).scan
  end

  def self.scan_all
    Ticket.where(project: Project.active).find_each { scan(it) }
  end

  def self.close_same_team(project)
    ids = Overlap.open.involving_id(project.tickets.select(:id)).includes(:ticket, :other_ticket)
      .select { it.ticket.team_id == it.other_ticket.team_id }.map(&:id)
    close_ids(ids) if ids.any?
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

  # Scores every candidate once, so closing and opening overlaps always agree.
  def scan
    matches = ticket.project.archived? ? [] : ranked_matches
    close_stale(matches)
    open_new(matches)
    broadcast_open
  end

  private
    attr_reader :ticket

    def close_stale(matches)
      matched_ids = matches.map { |other, _score| other.id }.to_set
      stale_ids = Overlap.open.involving(ticket).reject { |overlap| matched_ids.include?(partner_id(overlap)) }.map(&:id)
      self.class.close_ids(stale_ids) if stale_ids.any?
    end

    def open_new(matches)
      slots = Overlap::MAX_OPEN_PER_TICKET - Overlap.open_count_for(ticket.id)
      return if slots <= 0 || matches.empty?

      unavailable = unavailable_ids(matches.map { |other, _score| other.id })
      now = Time.current
      rows = matches.reject { |other, _score| unavailable.include?(other.id) }.first(slots).map do |other, score|
        first, second = [ ticket.id, other.id ].minmax
        { ticket_id: first, other_ticket_id: second, score:, status: "open", created_at: now, updated_at: now }
      end
      Overlap.insert_all(rows, unique_by: [ :ticket_id, :other_ticket_id ]) if rows.any?
    end

    # Tickets already paired or linked with this one, and tickets that have reached their limit.
    def unavailable_ids(ids)
      paired = Overlap.involving(ticket).pluck(:ticket_id, :other_ticket_id).flatten
      linked = TicketLink.involving(ticket).pluck(:from_ticket_id, :to_ticket_id).flatten
      open_counts = Overlap.open.involving_id(ids).pluck(:ticket_id, :other_ticket_id).flatten.tally
      full = open_counts.select { |_id, count| count >= Overlap::MAX_OPEN_PER_TICKET }.keys
      (paired + linked + full).to_set
    end

    # Also covers a renamed ticket whose overlaps didn't change, because Overlaps shows its title.
    def broadcast_open
      ids = Overlap.open.involving(ticket).map { partner_id(it) }
      return if ids.empty?

      self.class.broadcast(ticket.project, *Project.where(id: Ticket.where(id: ids).select(:project_id)))
    end

    def partner_id(overlap)
      overlap.ticket_id == ticket.id ? overlap.other_ticket_id : overlap.ticket_id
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
      scope = Ticket.joins(:project).merge(Project.active)
        .where.not(id: ticket.id)
        .where(team_id: peer_teams)
      ids = title_candidate_ids(scope) | paired_candidate_ids(scope)
      Ticket.where(id: ids).includes(:comments, :project).to_a
    end

    # Tickets are only ever compared within one organization.
    def peer_teams
      Team.where(organization_id: ticket.team.organization_id).where.not(id: ticket.team_id)
    end

    def title_candidate_ids(scope)
      patterns = TfIdf.tokenize(ticket.title).uniq.map { "%#{Ticket.sanitize_sql_like(it)}%" }
      return [] if patterns.empty?

      closest = Ticket.sanitize_sql_array([ "similarity(tickets.title, ?) DESC, tickets.id", ticket.title ])
      scope.where("tickets.title ILIKE ANY (ARRAY[?])", patterns).order(Arel.sql(closest)).limit(CANDIDATE_LIMIT).pluck(:id)
    end

    # Keep tickets already in an open overlap, even when 200 closer titles exist.
    def paired_candidate_ids(scope)
      ids = Overlap.open.involving(ticket).map { partner_id(it) }
      scope.where(id: ids).pluck(:id)
    end
end
