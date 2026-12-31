class ProjectTeam < ApplicationRecord
  include BroadcastsTeamChanges

  belongs_to :project
  belongs_to :team

  enum :access, { viewer: "viewer", editor: "editor" }, default: :editor, validate: true

  validates :team_id, uniqueness: { scope: :project_id }
  validate :owner_stays_an_editor
  validate :team_is_in_the_organization

  after_destroy :return_tickets_to_owner

  private
    def owner_stays_an_editor
      errors.add(:access, "can't be view-only for the owning team") if project && team_id == project.team_id && viewer?
    end

    def team_is_in_the_organization
      return if team.blank? || project&.team.blank?
      return if team.organization_id == project.team.organization_id

      errors.add(:team_id, "must belong to the same organization")
    end

    def return_tickets_to_owner
      return if team_id == project.team_id

      project.tickets.where(team_id:).update_all(team_id: project.team_id, updated_at: Time.current)
      owner_ids = project.team.memberships.select(:user_id)
      project.tickets.where(team_id: project.team_id).where.not(assignee_id: nil)
        .where.not(assignee_id: owner_ids).update_all(assignee_id: nil, updated_at: Time.current)
      OverlapDetector.close_same_team(project)
    end

    def broadcast_teams
      [ team, project.team ].uniq
    end

    def team_change
      { changed: "projects", project_id: }
    end
end
