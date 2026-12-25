class Api::Teams::InvitationsController < Api::Teams::BaseController
  before_action :require_owner
  before_action :set_invitation, only: %i[ destroy resend ]
  rate_limit to: 50, within: 1.hour, only: %i[ create resend ], by: -> { Current.user.id },
    with: -> { render_error "Too many invitations. Try again later.", :too_many_requests }

  def index
    render json: @team.invitations.order(:email_address).map { invitation_json(it) }
  end

  def create
    invitation = @team.invitations.new(params.permit(:email_address, :role).merge(invited_by: Current.user))

    if invitation.save
      invitation.deliver
      render json: invitation_json(invitation), status: :created
    else
      render_errors invitation.errors
    end
  end

  def resend
    @invitation.resend
    render json: invitation_json(@invitation)
  end

  def destroy
    @invitation.destroy!
    head :no_content
  end

  private
    def set_invitation
      @invitation = @team.invitations.find(params[:id])
    end

    def invitation_json(invitation)
      invitation.slice(:id, :email_address, :role, :sent_at).merge(expired: invitation.expired?)
    end
end
