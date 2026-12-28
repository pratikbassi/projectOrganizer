class Api::Teams::TicketsController < Api::Teams::BaseController
  include Api::Teams::ProjectScoped

  SUMMARY_FIELDS = %i[ id title column_id position assignee_id priority due_on comments_count ].freeze
  PAGE_LIMIT = 40

  before_action :require_active_project, only: %i[ create update destroy ]
  before_action :set_ticket, only: %i[ show update destroy ]

  # Leaves out descriptions, which can be long and aren't shown on the board.
  def index
    render json: ticket_page
  end

  def show
    render json: ticket_json(@ticket)
  end

  def create
    ticket = @project.tickets.new(ticket_params)
    saved = @project.with_lock { ticket.save }

    if saved
      render json: ticket_json(ticket), status: :created
    else
      render_errors ticket.errors
    end
  end

  def update
    if params.key?(:before_id)
      @ticket.move_to!(column_id: params[:column_id].presence || @ticket.column_id, before_id: params[:before_id])
      render json: ticket_json(@ticket)
    elsif @project.with_lock { @ticket.update(ticket_params) }
      render json: ticket_json(@ticket)
    else
      render_errors @ticket.errors
    end
  rescue ActiveRecord::RecordInvalid
    render_errors @ticket.errors
  end

  def destroy
    @ticket.destroy!
    head :no_content
  end

  private
    def set_ticket
      @ticket = @project.tickets.find(params[:id])
    end

    def ticket_params
      params.permit(:title, :description, :column_id, :assignee_id, :priority, :due_on)
    end

    def ticket_json(ticket)
      ticket.slice(*SUMMARY_FIELDS, :description)
    end

    def ticket_page
      tickets = []
      next_ids = {}
      columns_to_load.each do |column|
        page, next_id = column_page(column)
        tickets.concat(page)
        next_ids[column.id.to_s] = next_id
      end

      {
        tickets: tickets.map { it.slice(SUMMARY_FIELDS) },
        counts: column_counts,
        matching: matching_tickets.count,
        total: @project.tickets.count,
        next_ids:
      }
    end

    def columns_to_load
      params[:column_id].present? ? @project.columns.where(id: params[:column_id]) : @project.columns
    end

    def column_page(column)
      scope = matching_tickets.select(SUMMARY_FIELDS).where(column_id: column.id).order(:position, :id)
      scope = after_ticket(scope, column) if params[:after_id].present?
      records = scope.limit(page_limit + 1).to_a
      [ records.first(page_limit), records[page_limit]&.id ]
    end

    def after_ticket(scope, column)
      ticket = column.tickets.find(params[:after_id])
      scope.where("position > :position OR (position = :position AND id > :id)", position: ticket.position, id: ticket.id)
    end

    def matching_tickets
      tickets = search_tickets(@project.tickets)
      tickets = filter_assignee(tickets)
      tickets = tickets.where(priority: params[:priority]) if Ticket.priorities.key?(params[:priority].to_s)
      filter_due(tickets)
    end

    def search_tickets(tickets)
      query = params[:q].to_s.strip
      return tickets if query.blank?

      pattern = "%#{Ticket.sanitize_sql_like(query)}%"
      tickets.where("title ILIKE :q OR description ILIKE :q", q: pattern)
    end

    def filter_assignee(tickets)
      case params[:assignee]
      when "unassigned" then tickets.where(assignee_id: nil)
      when "me" then tickets.where(assignee_id: Current.user.id)
      when /\A\d+\z/ then tickets.where(assignee_id: params[:assignee])
      else tickets
      end
    end

    def filter_due(tickets)
      case params[:due]
      when "overdue" then tickets.where("due_on < ?", Date.current)
      when "dated" then tickets.where.not(due_on: nil)
      when "undated" then tickets.where(due_on: nil)
      else tickets
      end
    end

    def column_counts
      @project.tickets.group(:column_id).count.transform_keys(&:to_s)
    end

    def page_limit
      (params[:limit].presence || PAGE_LIMIT).to_i.clamp(1, 100)
    end
end
