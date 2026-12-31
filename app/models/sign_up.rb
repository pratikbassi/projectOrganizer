# Creates an account, its organization, and its first team. The email address comes from a signed
# link, so an account never exists for an address its owner hasn't confirmed.
class SignUp
  LINK_EXPIRES_IN = 1.day

  attr_reader :user, :organization, :team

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

  def initialize(email_address:, name:, password:, team_name:, organization_name:)
    @user = User.new(email_address:, name:, password:)
    @organization = Organization.new(name: organization_name)
    @team = @organization.teams.build(name: team_name)
  end

  def save
    return false unless [ user.valid?, organization.valid?, team.valid? ].all?

    User.transaction do
      user.save!
      organization.save!
      team.save!
      team.memberships.create!(user:, role: :owner)
    end
    true
  end

  def errors
    user.errors.to_hash
      .merge(organization.errors.to_hash.slice(:name).transform_keys { :"organization_#{it}" })
      .merge(team.errors.to_hash.slice(:name).transform_keys { :"team_#{it}" })
  end
end
