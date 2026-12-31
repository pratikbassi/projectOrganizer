class Project < ApplicationRecord
  include BroadcastsTeamChanges

  DEFAULT_COLUMNS = [ "To Do", "In Progress", "Done" ].freeze

  belongs_to :team
  has_many :project_teams, dependent: :destroy
  has_many :teams, through: :project_teams
  has_many :columns, -> { order(:position, :id) }
  has_many :tickets

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :accessible_to, ->(user) {
    where(id: ProjectTeam.joins(team: :memberships).where(memberships: { user_id: user.id }).select(:project_id))
  }

  validates :name, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 2_000 }

  after_create :add_default_columns
  after_create :add_owning_team

  def archive
    update!(archived_at: Time.current) unless archived?
  end

  def restore
    update!(archived_at: nil)
  end

  def archived?
    archived_at.present?
  end

  def access_for(user)
    team_ids = user.memberships.where(team_id: project_teams.select(:team_id)).pluck(:team_id)
    return if team_ids.empty?
    return "editor" if team_ids.include?(team_id)

    project_teams.where(team_id: team_ids).editor.exists? ? "editor" : "viewer"
  end

  def managed_by?(user)
    team.memberships.exists?(user_id: user.id)
  end

  # Which of a person's teams to open this project under. The owning team comes first.
  def open_team_id_for(team_ids)
    shared = project_teams.map(&:team_id) & team_ids
    shared.include?(team_id) ? team_id : shared.first
  end

  private
    def add_default_columns
      columns.insert_all!(DEFAULT_COLUMNS.each_with_index.map { |name, index|
        { name:, position: (index + 1) * Column::POSITION_GAP }
      })
    end

    def add_owning_team
      project_teams.create!(team:, access: :editor)
    end

    def broadcast_teams
      teams
    end

    def team_change
      { changed: "projects", project_id: id }
    end
end
