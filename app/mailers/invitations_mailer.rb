class InvitationsMailer < ApplicationMailer
  def invite(invitation)
    @invitation = invitation
    @url = accept_invitation_url(token: invitation.generate_token_for(:acceptance))
    mail subject: "Join #{invitation.team.name} on Project Organizer", to: invitation.email_address
  end
end
