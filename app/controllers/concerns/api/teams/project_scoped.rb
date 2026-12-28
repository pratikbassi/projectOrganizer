# Nested project resources share the same lookup and archive check.
module Api::Teams::ProjectScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_project
  end

  private
    def set_project
      @project = @team.projects.find(params[:project_id].presence || params[:id])
    end

    def require_active_project
      render_error "This project is archived. Restore it to make changes.", :conflict if @project.archived?
    end
end
