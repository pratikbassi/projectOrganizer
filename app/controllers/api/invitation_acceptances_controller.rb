class Api::InvitationAcceptancesController < Api::BaseController
  allow_unauthenticated_access
  before_action :set_invitation

  def show
    render json: {
      email_address: @invitation.email_address,
      team_name: @invitation.team.name,
      has_account: invited_user.present?
    }
  end

  def create
    if user = resume_session&.user
      return render_error("This invitation is for #{@invitation.email_address}", :forbidden) if user != invited_user
    elsif invited_user
      return render_error("Sign in to accept this invitation", :unauthorized)
    else
      # The link was emailed to this address, so it's already confirmed.
      user = User.new(email_address: @invitation.email_address, name: params[:name], password: params[:password])
      return render_errors(user.errors) unless user.valid?
    end

    User.transaction do
      user.save!
      @invitation.accept(user)
    end
    start_new_session_for user unless Current.session
    render_session status: :created
  end

  private
    def set_invitation
      @invitation = Invitation.find_by_token_for(:acceptance, params[:token].to_s) || render_invalid_link
    end

    def invited_user
      @invited_user ||= User.find_by(email_address: @invitation.email_address)
    end
end
