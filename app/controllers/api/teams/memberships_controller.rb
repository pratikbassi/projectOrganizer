class Api::Teams::MembershipsController < Api::Teams::BaseController
  before_action :require_owner, only: :update
  before_action :set_target, only: %i[ update destroy ]
  # Named separately because declaring the same callback twice replaces the first one.
  before_action :require_owner_or_self, only: :destroy

  def index
    memberships = @team.memberships.joins(:user).includes(:user).order("users.name", :id)
    render json: memberships.map { membership_json(it) }
  end

  def update
    if @target.update(role: params[:role])
      render json: membership_json(@target)
    else
      render_errors @target.errors
    end
  end

  # Owners can remove anyone. Members can remove themselves.
  def destroy
    if @target.destroy
      head :no_content
    else
      render_errors @target.errors
    end
  end

  private
    def set_target
      @target = @team.memberships.find(params[:id])
    end

    def require_owner_or_self
      require_owner unless @target == @membership
    end

    def membership_json(membership)
      membership.slice(:id, :user_id, :role).merge(membership.user.slice(:name, :email_address))
    end
end
