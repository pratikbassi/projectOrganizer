class Api::ProjectsController < Api::Projects::BaseController
  include Api::ProjectJson

  before_action :require_manage, only: %i[ update archive restore ]
  before_action :require_active_project, only: %i[ update archive ]

  def show
    counts = @project.tickets.group(:column_id).count
    render json: project_json(@project).merge(
      columns: @project.columns.map { it.slice(:id, :name).merge(ticket_count: counts[it.id] || 0) }
    )
  end

  def update
    if @project.update(project_params)
      render json: project_json(@project)
    else
      render_errors @project.errors
    end
  end

  def archive
    @project.archive
    render json: project_json(@project)
  end

  def restore
    @project.restore
    render json: project_json(@project)
  end

  private
    def project_params
      params.permit(:name, :description)
    end

    def project_json(project)
      board_json(project)
    end
end
