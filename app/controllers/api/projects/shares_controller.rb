class Api::Projects::SharesController < Api::Projects::BaseController
  include Api::ProjectJson

  before_action :require_manage
  before_action :set_share, only: %i[ update destroy ]

  def index
    render json: shares.map { share_json(it) }
  end

  def create
    team = find_team
    return if performed?

    share = @project.project_teams.new(team:, access: params[:access].presence || "editor")
    if share.save
      render json: share_json(share), status: :created
    else
      render_errors share.errors
    end
  end

  def update
    if @share.team_id == @project.team_id
      render_error "The owning team always keeps edit access", :unprocessable_entity
    elsif @share.update(access: params[:access])
      render json: share_json(@share)
    else
      render_errors @share.errors
    end
  end

  def destroy
    if @share.team_id == @project.team_id
      render_error "The owning team can't be removed", :unprocessable_entity
    else
      @share.destroy!
      head :no_content
    end
  end

  private
    def shares
      @project.project_teams.includes(:team).order(:id)
    end

    def set_share
      @share = @project.project_teams.find(params[:id])
    end

    def find_team
      organization_id = @project.team.organization_id
      team = if params[:team_id].present?
        Current.user.teams.find_by(id: params[:team_id], organization_id:)
      else
        matches = Team.where(organization_id:, name: params[:team_name].to_s.strip).limit(2).to_a
        matches.first if matches.one?
      end
      render_error "Couldn't share with that team", :unprocessable_entity unless team
      team
    end
end
