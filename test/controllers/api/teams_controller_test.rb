require "test_helper"

class Api::TeamsControllerTest < ActionDispatch::IntegrationTest
  test "creates a team owned by the signed-in person" do
    sign_in_as users(:marcus)
    post api_teams_path, params: { name: "Side Project" }, as: :json
    assert_response :created
    assert Team.find(response.parsed_body["id"]).memberships.owner.exists?(user: users(:marcus))
  end

  test "refuses another organization's id" do
    other = Organization.create!(name: "Other")
    sign_in_as users(:marcus)
    post api_teams_path, params: { name: "Side Project", organization_id: other.id }, as: :json
    assert_response :not_found
  end

  test "requires signing in" do
    post api_teams_path, params: { name: "Side Project" }, as: :json
    assert_response :unauthorized
  end
end
