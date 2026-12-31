module Api::ProjectJson
  private
    def project_list_json(project, team)
      project.slice(:id, :name, :description).merge(
        archived: project.archived?,
        team_id: project.team_id,
        team_name: project.team.name,
        shared: project.team_id != team.id
      )
    end

    def board_json(project)
      project.slice(:id, :name, :description).merge(
        archived: project.archived?,
        can_edit: can_edit?,
        can_manage: project.managed_by?(Current.user),
        team: project.team.slice(:id, :name, :organization_id),
        teams: project.project_teams.includes(:team).order(:id).map { board_team_json(it) }
      )
    end

    def board_team_json(project_team)
      project_team.team.slice(:id, :name).merge(
        access: project_team.access,
        owner: project_team.team_id == project_team.project.team_id
      )
    end

    def share_json(share)
      share.slice(:id, :team_id, :access).merge(
        name: share.team.name,
        owner: share.team_id == share.project.team_id
      )
    end
end
