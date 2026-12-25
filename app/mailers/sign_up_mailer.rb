class SignUpMailer < ApplicationMailer
  def confirm(email_address)
    @url = complete_sign_up_url(token: SignUp.token_for(email_address))
    mail subject: "Confirm your email address", to: email_address
  end

  def already_registered(user)
    @user = user
    mail subject: "You already have an account", to: user.email_address
  end
end
