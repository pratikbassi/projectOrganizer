class Invitation < ApplicationRecord
  include EmailAddressable
  include TeamRole
  include BroadcastsTeamChanges

  EXPIRES_IN = 7.days

  belongs_to :team
  belongs_to :invited_by, class_name: "User"

  validates :email_address, uniqueness: { scope: :team_id, message: "has already been invited" }
  validate :not_already_a_member, on: :create

  before_validation -> { self.sent_at ||= Time.current }, on: :create

  # Sending again changes sent_at, which cancels links from earlier emails.
  generates_token_for(:acceptance, expires_in: EXPIRES_IN) { sent_at.iso8601(6) }

  def deliver
    InvitationsMailer.invite(self).deliver_later
  end

  def resend
    update!(sent_at: Time.current)
    deliver
  end

  def expired?
    sent_at <= EXPIRES_IN.ago
  end

  def accept(user)
    with_lock do
      team.memberships.create_or_find_by!(user:) { it.role = role }
      destroy!
    end
  end

  private
    def not_already_a_member
      if team&.users&.exists?(email_address:)
        errors.add(:email_address, "is already on this team")
      end
    end
end
