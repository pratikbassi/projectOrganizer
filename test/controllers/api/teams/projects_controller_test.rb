require "test_helper"

class Api::Teams::ProjectsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @project = projects(:website)
    sign_in_as users(:marcus)
  end

  test "lists active and archived projects separately" do
    get api_team_projects_path(@team)
    assert_equal [ "Website" ], response.parsed_body.pluck("name")

    get api_team_projects_path(@team, archived: true)
    assert_equal [ "Retired" ], response.parsed_body.pluck("name")
  end

  test "shows a project with its columns" do
    get api_team_project_path(@team, @project)
    assert_equal "Website", response.parsed_body["name"]
    assert_equal [ "To Do", "Done" ], response.parsed_body["columns"].pluck("name")
  end

  test "any member can create, edit, archive and restore projects" do
    post api_team_projects_path(@team), params: { name: "Mobile app" }, as: :json
    assert_response :created
    project = @team.projects.find(response.parsed_body["id"])

    patch api_team_project_path(@team, project), params: { name: "Phone app", description: "iOS first" }, as: :json
    assert_response :ok
    assert_equal [ "Phone app", "iOS first" ], project.reload.values_at(:name, :description)

    post archive_api_team_project_path(@team, project)
    assert_equal true, response.parsed_body["archived"]

    post restore_api_team_project_path(@team, project)
    assert_equal false, response.parsed_body["archived"]
  end

  test "requires a name" do
    post api_team_projects_path(@team), params: { name: "" }, as: :json
    assert_response :unprocessable_entity
    assert_equal [ "can't be blank" ], response.parsed_body.dig("errors", "name")
  end

  test "hides other teams' projects" do
    get api_team_projects_path(teams(:rivals))
    assert_response :not_found
    get api_team_project_path(@team, projects(:secret))
    assert_response :not_found
    post archive_api_team_project_path(@team, projects(:secret))
    assert_response :not_found
  end
end
