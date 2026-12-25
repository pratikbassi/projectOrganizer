class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "Project Organizer <no-reply@localhost>")
  layout "mailer"
end
