module TeamRole
  extend ActiveSupport::Concern

  included do
    enum :role, { member: "member", owner: "owner" }, default: :member, validate: true
  end
end
