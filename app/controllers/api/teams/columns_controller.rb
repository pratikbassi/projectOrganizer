class Api::Teams::ColumnsController < Api::Teams::BaseController
  before_action :set_project
  before_action :require_active_project
  before_action :set_column, only: %i[ update destroy ]

  def create
    column = @project.columns.new(column_params)
    saved = @project.with_lock { column.save }

    if saved
      render json: column_json(column), status: :created
    else
      render_errors column.errors
    end
  end

  def update
    if params.key?(:before_id)
      @column.move_to!(before_id: params[:before_id])
      render json: column_json(@column)
    elsif @column.update(column_params)
      render json: column_json(@column)
    else
      render_errors @column.errors
    end
  rescue ActiveRecord::RecordInvalid
    render_errors @column.errors
  end

  def destroy
    if @project.with_lock { @column.destroy }
      head :no_content
    else
      render_errors @column.errors
    end
  end

  private
    def set_project
      @project = @team.projects.find(params[:project_id])
    end

    def set_column
      @column = @project.columns.find(params[:id])
    end

    def require_active_project
      render_error "This project is archived. Restore it to make changes.", :conflict if @project.archived?
    end

    def column_params
      params.permit(:name)
    end

    def column_json(column)
      column.slice(:id, :name)
    end
end
