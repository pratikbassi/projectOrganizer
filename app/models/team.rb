class Team < ApplicationRecord
  has_many :memberships
  has_many :users, through: :memberships
  has_many :invitations
  has_many :projects
  has_many :tickets, through: :projects

  validates :name, presence: true, length: { maximum: 100 }
end
