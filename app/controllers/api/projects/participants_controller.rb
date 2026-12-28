class Api::Projects::ParticipantsController < Api::Projects::BaseController
  def index
    memberships = Membership.where(team_id: @project.project_teams.select(:team_id)).includes(:user, :team)
      .joins(:user).order("users.name", :id)

    people = memberships.group_by(&:user_id).map do |_user_id, rows|
      user = rows.first.user
      { user_id: user.id, name: user.name, team_ids: rows.map(&:team_id) }
    end

    render json: people
  end
end
