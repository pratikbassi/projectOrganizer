class Team < ApplicationRecord
  belongs_to :organization
  has_many :memberships
  has_many :users, through: :memberships
  has_many :invitations
  has_many :projects
  has_many :project_teams
  has_many :accessible_projects, through: :project_teams, source: :project
  has_many :tickets

  validates :name, presence: true, length: { maximum: 100 }
end
