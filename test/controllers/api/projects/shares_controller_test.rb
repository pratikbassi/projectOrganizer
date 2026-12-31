require "test_helper"

class Api::Projects::SharesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @project = projects(:website)
    @organization = Organization.create!(name: "Other")
    @team = @organization.teams.create!(name: "Outsiders")
    sign_in_as users(:olivia)
  end

  test "refuses to share with a team in another organization" do
    post api_project_shares_path(@project), params: { team_name: @team.name }, as: :json
    assert_response :unprocessable_entity
    assert_equal [ "Couldn't share with that team" ], response.parsed_body.dig("errors", "base")
    assert_not @project.project_teams.exists?(team: @team)

    @team.memberships.create!(user: users(:olivia), role: :owner)
    post api_project_shares_path(@project), params: { team_id: @team.id }, as: :json
    assert_response :unprocessable_entity
    assert_equal [ "Couldn't share with that team" ], response.parsed_body.dig("errors", "base")
    assert_not @project.project_teams.exists?(team: @team)
  end
end
