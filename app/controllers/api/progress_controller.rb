class Api::ProgressController < Api::BaseController
  def show
    projects = Project.accessible_to(Current.user).active.includes(:team, :columns, project_teams: :team).order(:name, :id)
    ticket_counts = Ticket.where(project_id: projects.map(&:id)).group(:project_id, :column_id).count
    team_counts = Ticket.where(project_id: projects.map(&:id)).group(:project_id, :team_id).count
    team_names = Team.where(id: team_counts.keys.map(&:last)).pluck(:id, :name).to_h
    memberships = Current.user.memberships.pluck(:team_id)

    render json: projects.map { |project|
      {
        id: project.id,
        name: project.name,
        team: project.team.slice(:id, :name),
        open_team_id: open_team_id(project, memberships),
        columns: project.columns.map { |column|
          column.slice(:id, :name).merge(ticket_count: ticket_counts[[ project.id, column.id ]] || 0)
        },
        teams: project.project_teams.map { |share|
          { id: share.team_id, name: team_names[share.team_id] || share.team.name,
            ticket_count: team_counts[[ project.id, share.team_id ]] || 0 }
        }
      }
    }
  end

  private
    def open_team_id(project, memberships)
      ids = project.project_teams.map(&:team_id)
      (ids & memberships).find { it == project.team_id } || (ids & memberships).first
    end
end
