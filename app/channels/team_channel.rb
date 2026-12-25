class TeamChannel < ApplicationCable::Channel
  def subscribed
    if team = current_session.user.teams.find_by(id: params[:team_id])
      stream_for team
    else
      reject
    end
  end
end
