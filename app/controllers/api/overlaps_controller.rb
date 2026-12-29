class Api::OverlapsController < Api::BaseController
  PAGE_LIMIT = 40

  before_action :set_overlap, only: %i[ dismiss link merge ]
  before_action :require_action, only: %i[ dismiss link merge ]

  def index
    overlaps, next_id = overlap_page
    render json: {
      overlaps: overlaps.map { overlap_json(it) },
      next_id:,
      open_count: visible_overlaps.count
    }
  end

  def dismiss
    @overlap.dismiss!
    head :no_content
  end

  def link
    @overlap.link!
    head :no_content
  end

  def merge
    @overlap.merge!(params[:keep_ticket_id])
    head :no_content
  rescue ActiveRecord::RecordInvalid
    render_errors @overlap.errors
  end

  private
    def set_overlap
      @overlap = visible_overlaps.find(params[:id])
      @project = @overlap.ticket.project
    end

    def require_action
      if @project.archived?
        render_error "This project is archived. Restore it to make changes.", :conflict
      elsif @project.access_for(Current.user) != "editor"
        render_error "You can view this project but not change it", :forbidden
      end
    end

    def visible_overlaps
      Overlap.open.joins(:ticket).where(tickets: { project_id: accessible_projects.select(:id) })
    end

    def accessible_projects
      Project.accessible_to(Current.user).active
    end

    def overlap_page
      scope = visible_overlaps.includes(ticket: [ { project: :project_teams }, :team ], other_ticket: [ :team ])
        .order(score: :desc, id: :desc)
      scope = after_overlap(scope) if params[:after_id].present?
      records = scope.limit(page_limit + 1).to_a
      [ records.first(page_limit), records[page_limit]&.id ]
    end

    def after_overlap(scope)
      overlap = visible_overlaps.find(params[:after_id])
      scope.where(
        "overlaps.score < :score OR (overlaps.score = :score AND overlaps.id < :id)",
        score: overlap.score, id: overlap.id
      )
    end

    def overlap_json(overlap)
      project = overlap.ticket.project
      {
        id: overlap.id,
        score: overlap.score,
        can_act: can_act?(project),
        ticket: ticket_json(overlap.ticket, project),
        other_ticket: ticket_json(overlap.other_ticket, project)
      }
    end

    def can_act?(project)
      @can_act ||= {}
      @can_act[project.id] ||= !project.archived? && project.access_for(Current.user) == "editor"
    end

    def ticket_json(ticket, project)
      {
        id: ticket.id,
        title: ticket.title,
        project_id: ticket.project_id,
        project_name: project.name,
        team_id: ticket.team_id,
        team_name: ticket.team.name,
        open_team_id: open_team_id(project)
      }
    end

    def open_team_id(project)
      ids = project.project_teams.map(&:team_id)
      memberships = current_team_ids
      (ids & memberships).find { it == project.team_id } || (ids & memberships).first
    end

    def current_team_ids
      @current_team_ids ||= Current.user.memberships.pluck(:team_id)
    end

    def page_limit
      (params[:limit].presence || PAGE_LIMIT).to_i.clamp(1, 100)
    end
end
