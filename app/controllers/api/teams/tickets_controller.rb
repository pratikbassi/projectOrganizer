class Api::Teams::TicketsController < Api::Teams::BaseController
  SUMMARY_FIELDS = %i[ id title column_id assignee_id priority due_on ].freeze

  before_action :set_project
  before_action :require_active_project, only: %i[ create update destroy ]
  before_action :set_ticket, only: %i[ show update destroy ]

  # Leaves out descriptions, which can be long and aren't shown on the board.
  def index
    render json: @project.tickets.select(SUMMARY_FIELDS).order(:id).map { it.slice(SUMMARY_FIELDS) }
  end

  def show
    render json: ticket_json(@ticket)
  end

  def create
    ticket = @project.tickets.new(ticket_params)

    if ticket.save
      render json: ticket_json(ticket), status: :created
    else
      render_errors ticket.errors
    end
  end

  def update
    if @ticket.update(ticket_params)
      render json: ticket_json(@ticket)
    else
      render_errors @ticket.errors
    end
  end

  def destroy
    @ticket.destroy!
    head :no_content
  end

  private
    def set_project
      @project = @team.projects.find(params[:project_id])
    end

    def set_ticket
      @ticket = @project.tickets.find(params[:id])
    end

    def require_active_project
      render_error "This project is archived. Restore it to make changes.", :conflict if @project.archived?
    end

    def ticket_params
      params.permit(:title, :description, :column_id, :assignee_id, :priority, :due_on)
    end

    def ticket_json(ticket)
      ticket.slice(*SUMMARY_FIELDS, :description)
    end
end
