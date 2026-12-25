# Creates an account and its first team. The email address comes from a signed link, so an
# account never exists for an address its owner hasn't confirmed.
class SignUp
  LINK_EXPIRES_IN = 1.day

  attr_reader :user, :team

  class << self
    def token_for(email_address)
      verifier.generate(email_address, expires_in: LINK_EXPIRES_IN)
    end

    def email_address_from(token)
      verifier.verified(token)
    end

    private
      def verifier = Rails.application.message_verifier(:sign_up)
  end

  def initialize(email_address:, name:, password:, team_name:)
    @user = User.new(email_address:, name:, password:)
    @team = Team.new(name: team_name)
  end

  def save
    return false unless [ user.valid?, team.valid? ].all?

    User.transaction do
      user.save!
      team.save!
      team.memberships.create!(user:, role: :owner)
    end
    true
  end

  def errors
    user.errors.to_hash.merge(team.errors.to_hash.transform_keys { :"team_#{it}" })
  end
end
