class Api::Teams::CommentsController < Api::Teams::BaseController
  before_action :set_project
  before_action :set_ticket
  before_action :require_active_project, only: %i[ create update destroy ]
  before_action :set_comment, only: %i[ update destroy ]
  before_action :require_author, only: %i[ update destroy ]

  def index
    comments = @ticket.comments.includes(:user).order(:created_at, :id)
    render json: comments.map { comment_json(it) }
  end

  def create
    comment = @ticket.comments.new(comment_params.merge(user: Current.user))

    if comment.save
      render json: comment_json(comment), status: :created
    else
      render_errors comment.errors
    end
  end

  def update
    if @comment.update(comment_params)
      render json: comment_json(@comment)
    else
      render_errors @comment.errors
    end
  end

  def destroy
    @comment.destroy!
    head :no_content
  end

  private
    def set_project
      @project = @team.projects.find(params[:project_id])
    end

    def set_ticket
      @ticket = @project.tickets.find(params[:ticket_id])
    end

    def set_comment
      @comment = @ticket.comments.find(params[:id])
    end

    def require_active_project
      render_error "This project is archived. Restore it to make changes.", :conflict if @project.archived?
    end

    def require_author
      render_error "You can only change your own comments", :forbidden unless @comment.user_id == Current.user.id
    end

    def comment_params
      params.permit(:body)
    end

    def comment_json(comment)
      comment.slice(:id, :body, :user_id, :created_at, :updated_at).merge(author_name: comment.user.name)
    end
end
