class Api::PasswordResetsController < Api::BaseController
  allow_unauthenticated_access
  limit_attempts to: 5, within: 15.minutes, by_email: true, only: :create

  # Responds the same way whether or not the address has an account.
  def create
    user = User.find_by(email_address: params[:email_address].to_s)
    PasswordsMailer.reset(user).deliver_later if user
    head :accepted
  end

  def update
    user = User.find_by_password_reset_token(params[:token].to_s)
    return render_invalid_link unless user

    user.password = params[:password].to_s
    if user.save(context: :password_reset)
      user.sessions.destroy_all
      start_new_session_for user
      render_session
    else
      render_errors user.errors
    end
  end
end
