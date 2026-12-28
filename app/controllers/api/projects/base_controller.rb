class Api::Projects::BaseController < Api::BaseController
  before_action :set_project

  private
    def set_project
      @project = Project.accessible_to(Current.user).find(params[:project_id].presence || params[:id])
      @access = @project.access_for(Current.user)
    end

    def require_edit
      render_error "You can view this project but not change it", :forbidden unless editor?
    end

    def require_manage
      render_error "Only the owning team can do that", :forbidden unless @project.managed_by?(Current.user)
    end

    def require_active_project
      render_error "This project is archived. Restore it to make changes.", :conflict if @project.archived?
    end

    def editor?
      @access == "editor"
    end

    def can_edit?
      editor? && !@project.archived?
    end
end
