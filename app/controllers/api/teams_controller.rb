class Api::TeamsController < Api::BaseController
  def create
    organization = organization_for_new_team
    return render_error "Choose an organization", :unprocessable_entity unless organization

    team = organization.teams.new(name: params[:name])
    team.memberships.build(user: Current.user, role: :owner)

    if save_team(organization, team)
      render json: {
        id: team.id, name: team.name, role: "owner",
        organization_id: team.organization_id, organization_name: team.organization.name
      }, status: :created
    else
      render_errors team.errors
    end
  end

  private
    # A person's only organization is used without asking.
    def organization_for_new_team
      return Current.user.organizations.find(params[:organization_id]) if params[:organization_id].present?

      organizations = Current.user.organizations.limit(2).to_a
      return Organization.new(name: params[:name]) if organizations.empty?

      organizations.first if organizations.one?
    end

    def save_team(organization, team)
      return team.save if organization.persisted?
      return false unless team.valid?

      Team.transaction do
        organization.save!
        team.organization = organization
        team.save!
      end
      true
    rescue ActiveRecord::RecordInvalid
      false
    end
end
