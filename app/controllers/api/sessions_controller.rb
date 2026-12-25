class Api::SessionsController < Api::BaseController
  allow_unauthenticated_access
  limit_attempts to: 10, within: 3.minutes, by_email: true, only: :create

  def show
    resume_session
    render_session
  end

  def create
    credentials = { email_address: params[:email_address].to_s, password: params[:password].to_s }

    if user = User.authenticate_by(credentials)
      start_new_session_for user
      render_session status: :created
    else
      render_error "Wrong email address or password", :unprocessable_entity
    end
  end

  def destroy
    terminate_session if resume_session
    head :no_content
  end
end
