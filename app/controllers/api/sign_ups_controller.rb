class Api::SignUpsController < Api::BaseController
  allow_unauthenticated_access
  before_action :set_email_address

  def show
    render json: { email_address: @email_address }
  end

  def create
    sign_up = SignUp.new(
      email_address: @email_address, name: params[:name], password: params[:password],
      team_name: params[:team_name], organization_name: params[:organization_name]
    )

    if sign_up.save
      start_new_session_for sign_up.user
      render_session status: :created
    else
      render_errors sign_up.errors
    end
  end

  private
    def set_email_address
      @email_address = SignUp.email_address_from(params[:token].to_s) || render_invalid_link
    end
end
