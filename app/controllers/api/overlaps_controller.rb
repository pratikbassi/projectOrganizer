class Api::OverlapsController < Api::BaseController
  PAGE_LIMIT = 40

  before_action :set_overlap, only: %i[ dismiss link merge ]
  before_action :require_dismiss, only: :dismiss
  before_action :require_resolve, only: %i[ link merge ]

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
      @overlap = visible_overlaps.includes(ticket: [ { project: :project_teams }, :team ], other_ticket: [ { project: :project_teams }, :team ]).find(params[:id])
    end

    def require_dismiss
      projects = visible_projects
      if projects.any? && projects.all?(&:archived?)
        render_error "This project is archived. Restore it to make changes.", :conflict
      elsif projects.none? { |project| !project.archived? && project.access_for(Current.user) == "editor" }
        render_error "You can view this project but not change it", :forbidden
      end
    end

    def require_resolve
      projects = @overlap.tickets.map(&:project)
      if projects.any? { |project| !accessible?(project) }
        render_error "Share access to both tickets before linking or merging", :forbidden
      elsif projects.any?(&:archived?)
        render_error "This project is archived. Restore it to make changes.", :conflict
      elsif projects.any? { |project| project.access_for(Current.user) != "editor" }
        render_error "You can view this project but not change it", :forbidden
      end
    end

    def visible_overlaps
      ticket_ids = Ticket.where(project_id: accessible_projects.select(:id)).select(:id)
      Overlap.open.where(ticket_id: ticket_ids).or(Overlap.open.where(other_ticket_id: ticket_ids))
    end

    def accessible_projects
      Project.accessible_to(Current.user).active
    end

    def overlap_page
      scope = visible_overlaps.includes(ticket: [ { project: :project_teams }, :team ], other_ticket: [ { project: :project_teams }, :team ])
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
      {
        id: overlap.id,
        score: overlap.score,
        can_dismiss: can_dismiss?(overlap),
        can_resolve: can_resolve?(overlap),
        ticket: side_json(overlap.ticket),
        other_ticket: side_json(overlap.other_ticket)
      }
    end

    def can_dismiss?(overlap)
      overlap.tickets.map(&:project).any? { |project| accessible?(project) && !project.archived? && project.access_for(Current.user) == "editor" }
    end

    def can_resolve?(overlap)
      overlap.tickets.map(&:project).all? { |project| accessible?(project) && !project.archived? && project.access_for(Current.user) == "editor" }
    end

    def side_json(ticket)
      project = ticket.project
      payload = { team_id: ticket.team_id, team_name: ticket.team.name, ticket: nil }
      return payload unless accessible?(project)

      payload.merge(
        ticket: {
          id: ticket.id,
          title: ticket.title,
          project_id: ticket.project_id,
          project_name: project.name,
          open_team_id: open_team_id(project)
        }
      )
    end

    def visible_projects
      @overlap.tickets.map(&:project).select { accessible?(it) }
    end

    def accessible?(project)
      accessible_project_ids.include?(project.id)
    end

    def accessible_project_ids
      @accessible_project_ids ||= accessible_projects.pluck(:id).to_set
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
