class Api::Projects::CommentsController < Api::Projects::BaseController
  PAGE_LIMIT = 50

  before_action :set_ticket
  before_action :require_edit, only: %i[ create update destroy ]
  before_action :require_active_project, only: %i[ create update destroy ]
  before_action :set_comment, only: %i[ update destroy ]
  before_action :require_author, only: %i[ update destroy ]

  def index
    render json: comment_page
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
    def set_ticket
      @ticket = @project.tickets.find(params[:ticket_id])
    end

    def set_comment
      @comment = @ticket.comments.find(params[:id])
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

    def comment_page
      scope = @ticket.comments.includes(:user).order(:created_at, :id)
      scope = after_comment(scope) if params[:after_id].present?
      records = scope.limit(page_limit + 1).to_a
      { comments: records.first(page_limit).map { comment_json(it) }, next_id: records[page_limit]&.id }
    end

    def after_comment(scope)
      comment = @ticket.comments.find(params[:after_id])
      scope.where(
        "created_at > :created_at OR (created_at = :created_at AND id > :id)",
        created_at: comment.created_at, id: comment.id
      )
    end

    def page_limit
      (params[:limit].presence || PAGE_LIMIT).to_i.clamp(1, 100)
    end
end
