class Api::TicketSearchesController < Api::BaseController
  LIMIT = 20

  def index
    query = params[:q].to_s.strip
    return render json: [] if query.length < 2

    pattern = "%#{Ticket.sanitize_sql_like(query)}%"
    tickets = Ticket.where(project: Project.accessible_to(Current.user))
      .where("tickets.title ILIKE :q", q: pattern)
      .includes(:project, :team).order(:title, :id).limit(LIMIT)

    render json: tickets.map { |ticket|
      {
        id: ticket.id,
        title: ticket.title,
        project_id: ticket.project_id,
        project_name: ticket.project.name,
        team_id: ticket.team_id,
        team_name: ticket.team.name
      }
    }
  end
end
