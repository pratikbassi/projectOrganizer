class Api::Teams::BaseController < Api::BaseController
  before_action :set_membership

  private
    # Loads the team through the signed-in user, so other teams look like they don't exist.
    def set_membership
      @membership = Current.user.memberships.includes(:team).find_by!(team_id: params[:team_id])
      @team = @membership.team
    end

    def require_owner
      render_error "Only team owners can do that", :forbidden unless @membership.owner?
    end
end
