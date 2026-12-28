class Api::Teams::ProjectsController < Api::Teams::BaseController
  include Api::ProjectJson

  def index
    projects = @team.accessible_projects.includes(:team)
    projects = params[:archived] == "true" ? projects.archived : projects.active
    render json: projects.order(:name, :id).map { project_json(it) }
  end

  def create
    project = @team.projects.new(project_params)

    if project.save
      render json: project_json(project), status: :created
    else
      render_errors project.errors
    end
  end

  private
    def project_params
      params.permit(:name, :description)
    end

    def project_json(project)
      project_list_json(project, @team)
    end
end
