require "net/smtp"

class MailDeliveryJob < ActionMailer::MailDeliveryJob
  # Arguments include email addresses, which don't belong in the logs.
  self.log_arguments = false

  retry_on Net::OpenTimeout, Net::ReadTimeout, Net::SMTPServerBusy, SocketError, SystemCallError,
    wait: :polynomially_longer, attempts: 8
  discard_on ActiveJob::DeserializationError
end
