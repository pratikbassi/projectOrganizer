class PasswordsMailer < ApplicationMailer
  def reset(user)
    @url = reset_password_url(token: user.password_reset_token)
    mail subject: "Reset your password", to: user.email_address
  end
end
