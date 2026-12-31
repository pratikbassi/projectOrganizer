class Api::Projects::TicketsController < Api::Projects::BaseController
  SUMMARY_FIELDS = %i[ id title column_id position assignee_id team_id priority due_on comments_count ].freeze
  PAGE_LIMIT = 40

  before_action :require_edit, only: %i[ create update destroy ]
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
    ticket.team_id ||= default_team_id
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
      params.permit(:title, :description, :column_id, :assignee_id, :team_id, :priority, :due_on)
    end

    def ticket_json(ticket)
      ticket.slice(*SUMMARY_FIELDS, :description).merge(blocked: ticket.blocked?)
    end

    def ticket_page
      tickets = []
      next_ids = {}
      scope = matching_tickets
      columns_to_load.each do |column|
        page, next_id = column_page(scope, column)
        tickets.concat(page)
        next_ids[column.id.to_s] = next_id
      end

      blocked = Ticket.blocked_ids(tickets.map(&:id)).to_set
      matching_counts = scope.group(:column_id).count.transform_keys(&:to_s)
      {
        tickets: tickets.map { it.slice(SUMMARY_FIELDS).merge(blocked: blocked.include?(it.id)) },
        counts: column_counts,
        matching: matching_counts.values.sum,
        matching_counts:,
        total: @project.tickets.count,
        next_ids:
      }
    end

    def columns_to_load
      params[:column_id].present? ? @project.columns.where(id: params[:column_id]) : @project.columns
    end

    def column_page(matching, column)
      scope = matching.select(SUMMARY_FIELDS).where(column_id: column.id).order(:position, :id)
      scope = after_ticket(scope, column) if params[:after_id].present?
      records = scope.limit(page_limit + 1).to_a
      [ records.first(page_limit), records[page_limit]&.id ]
    end

    def after_ticket(scope, column)
      ticket = column.tickets.find(params[:after_id])
      scope.where("position > :position OR (position = :position AND id > :id)", position: ticket.position, id: ticket.id)
    end

    def matching_tickets
      @matching_tickets ||= begin
        tickets = search_tickets(@project.tickets)
        tickets = filter_assignee(tickets)
        tickets = tickets.where(team_id: params[:team_id]) if params[:team_id].to_s.match?(/\A\d+\z/)
        tickets = tickets.where(priority: params[:priority]) if Ticket.priorities.key?(params[:priority].to_s)
        filter_due(tickets)
      end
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

    def default_team_id
      team_ids = Current.user.memberships.where(team_id: @project.project_teams.select(:team_id)).pluck(:team_id)
      return team_ids.first if team_ids.one?
      return @project.team_id if team_ids.include?(@project.team_id)

      team_ids.first || @project.team_id
    end
end
