class Api::OverlapsController < Api::BaseController
  PAGE_LIMIT = 40
  SIDES = { ticket: [ { project: :project_teams }, :team ], other_ticket: [ { project: :project_teams }, :team ] }.freeze

  before_action :set_overlap, only: %i[ dismiss link merge ]
  before_action :require_dismiss, only: :dismiss
  before_action :require_resolve, only: %i[ link merge ]

  def index
    overlaps, next_cursor = overlap_page
    render json: { overlaps: overlaps.map { overlap_json(it) }, next_cursor: }
  end

  def count
    render json: { open_count: visible_overlaps.count }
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
  rescue ActiveRecord::RecordInvalid => error
    render_error error.record.errors.full_messages.to_sentence, :unprocessable_entity
  end

  private
    def set_overlap
      @overlap = visible_overlaps.includes(SIDES).find(params[:id])
    end

    def require_dismiss
      render_error "You can view this project but not change it", :forbidden unless can_dismiss?(@overlap)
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

    # At least one ticket is on an active project this person can open, and the overlap is inside
    # one of their organizations. Both tickets share an organization, so checking one is enough.
    def visible_overlaps
      on_open_projects = Ticket.where(project_id: Project.accessible_to(Current.user).active.select(:id)).select(:id)
      organization_teams = Team.where(organization_id: Current.user.teams.select(:organization_id))
      Overlap.open.involving_id(on_open_projects)
        .where(ticket_id: Ticket.where(team_id: organization_teams).select(:id))
    end

    def overlap_page
      scope = visible_overlaps.includes(SIDES).order(score: :desc, id: :desc)
      scope = after_cursor(scope) if params[:after_id].present?
      records = scope.limit(page_limit + 1).to_a
      page = records.first(page_limit)
      [ page, (page.last.slice(:id, :score) if records.size > page_limit) ]
    end

    # The table name is quoted because OVERLAPS is a reserved word in PostgreSQL.
    def after_cursor(scope)
      scope.where(
        '"overlaps"."score" < :score OR ("overlaps"."score" = :score AND "overlaps"."id" < :id)',
        score: params[:after_score].to_f, id: params[:after_id].to_i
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
          open_team_id: project.open_team_id_for(current_team_ids)
        }
      )
    end

    def accessible?(project)
      accessible_project_ids.include?(project.id)
    end

    def accessible_project_ids
      @accessible_project_ids ||= Project.accessible_to(Current.user).pluck(:id).to_set
    end

    def current_team_ids
      @current_team_ids ||= Current.user.memberships.pluck(:team_id)
    end
end
