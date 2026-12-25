class Api::TeamsController < Api::BaseController
  def create
    team = Team.new(name: params[:name])
    team.memberships.build(user: Current.user, role: :owner)

    if team.save
      render json: { id: team.id, name: team.name, role: "owner" }, status: :created
    else
      render_errors team.errors
    end
  end
end
