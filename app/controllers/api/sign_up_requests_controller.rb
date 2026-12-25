class Api::SignUpRequestsController < Api::BaseController
  allow_unauthenticated_access
  limit_attempts to: 5, within: 15.minutes, by_email: true

  # Responds the same way whether or not the address has an account.
  def create
    candidate = User.new(email_address: params[:email_address].to_s)
    candidate.validate
    format_errors = candidate.errors.where(:email_address).reject { it.type == :taken }
    return render_errors(email_address: format_errors.map(&:message)) if format_errors.any?

    if user = User.find_by(email_address: candidate.email_address)
      SignUpMailer.already_registered(user).deliver_later
    else
      SignUpMailer.confirm(candidate.email_address).deliver_later
    end
    head :accepted
  end
end
