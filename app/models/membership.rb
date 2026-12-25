class Membership < ApplicationRecord
  include TeamRole
  include BroadcastsTeamChanges

  belongs_to :team
  belongs_to :user

  before_update :keep_an_owner, if: -> { role_changed?(from: "owner") }
  before_destroy :keep_an_owner, if: :owner?
  after_destroy_commit -> { user.sessions.each(&:disconnect) }

  private
    # Locks the team so that two owners can't step down at the same moment.
    def keep_an_owner
      team.lock!
      return if team.memberships.owner.where.not(id:).exists?

      errors.add(:base, "A team needs at least one owner")
      throw :abort
    end
end
