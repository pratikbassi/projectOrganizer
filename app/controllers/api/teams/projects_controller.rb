class Api::Teams::ProjectsController < Api::Teams::BaseController
  include Api::Teams::ProjectScoped

  skip_before_action :set_project, only: %i[ index create ]

  def index
    projects = params[:archived] == "true" ? @team.projects.archived : @team.projects.active
    render json: projects.order(:name, :id).map { project_json(it) }
  end

  def show
    counts = @project.tickets.group(:column_id).count
    render json: project_json(@project).merge(
      columns: @project.columns.map { it.slice(:id, :name).merge(ticket_count: counts[it.id] || 0) }
    )
  end

  def create
    project = @team.projects.new(project_params)

    if project.save
      render json: project_json(project), status: :created
    else
      render_errors project.errors
    end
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
      project.slice(:id, :name, :description).merge(archived: project.archived?)
    end
end
