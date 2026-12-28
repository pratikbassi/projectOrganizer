class Api::Projects::LinksController < Api::Projects::BaseController
  before_action :set_ticket
  before_action :require_edit, only: %i[ create destroy ]
  before_action :require_active_project, only: %i[ create destroy ]
  before_action :set_link, only: :destroy

  def index
    render json: links.map { link_json(it) }
  end

  def create
    other = Ticket.where(project: Project.accessible_to(Current.user)).find(params[:linked_ticket_id])
    link = if params[:kind] == "blocks" && params[:direction] == "blocks"
      TicketLink.new(from_ticket: other, to_ticket: @ticket, kind: "blocks")
    else
      TicketLink.new(from_ticket: @ticket, to_ticket: other, kind: params[:kind])
    end

    if link.save
      render json: link_json(link), status: :created
    else
      render_errors link.errors
    end
  end

  def destroy
    @link.destroy!
    head :no_content
  end

  private
    def set_ticket
      @ticket = @project.tickets.find(params[:ticket_id])
    end

    def set_link
      @link = TicketLink.involving(@ticket).find(params[:id])
    end

    def links
      TicketLink.involving(@ticket).includes(from_ticket: [ :project, :team ], to_ticket: [ :project, :team ]).order(:id)
    end

    def link_json(link)
      other = link.from_ticket_id == @ticket.id ? link.to_ticket : link.from_ticket
      visible = accessible_project_ids.include?(other.project_id)
      {
        id: link.id,
        kind: link.kind,
        direction: link_direction(link),
        ticket: visible ? {
          id: other.id,
          title: other.title,
          project_id: other.project_id,
          project_name: other.project.name,
          team_id: other.team_id,
          team_name: other.team.name
        } : nil
      }
    end

    def accessible_project_ids
      @accessible_project_ids ||= Project.accessible_to(Current.user).pluck(:id).to_set
    end

    def link_direction(link)
      return "related" if link.related?
      link.from_ticket_id == @ticket.id ? "blocked_by" : "blocks"
    end
end
