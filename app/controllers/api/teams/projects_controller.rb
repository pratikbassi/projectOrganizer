class Api::Teams::ProjectsController < Api::Teams::BaseController
  before_action :set_project, except: %i[ index create ]

  def index
    projects = params[:archived] == "true" ? @team.projects.archived : @team.projects.active
    render json: projects.order(:name, :id).map { project_json(it) }
  end

  def show
    render json: project_json(@project).merge(columns: @project.columns.map { it.slice(:id, :name) })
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
    def set_project
      @project = @team.projects.find(params[:id])
    end

    def project_params
      params.permit(:name, :description)
    end

    def project_json(project)
      project.slice(:id, :name, :description).merge(archived: project.archived?)
    end
end
