require "test_helper"

class Api::Teams::TicketsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @project = projects(:website)
    @ticket = tickets(:homepage)
    sign_in_as users(:marcus)
  end

  test "lists a board's tickets without their descriptions" do
    get api_team_project_tickets_path(@team, @project)
    assert_equal [ {
      "id" => @ticket.id, "title" => "Redesign the homepage", "column_id" => columns(:website_todo).id,
      "assignee_id" => users(:marcus).id, "priority" => "high", "due_on" => "2027-01-15"
    } ], response.parsed_body
  end

  test "creates, shows, edits and deletes a ticket" do
    post api_team_project_tickets_path(@team, @project), as: :json, params: {
      title: "Fix the footer", description: "Broken links", column_id: columns(:website_todo).id.to_s,
      assignee_id: "", priority: "low", due_on: ""
    }
    assert_response :created
    path = api_team_project_ticket_path(@team, @project, response.parsed_body["id"])

    patch path, as: :json, params: {
      column_id: columns(:website_done).id, assignee_id: users(:olivia).id, due_on: "2027-02-01"
    }
    assert_response :ok

    get path
    assert_equal(
      { "title" => "Fix the footer", "description" => "Broken links", "column_id" => columns(:website_done).id,
        "assignee_id" => users(:olivia).id, "priority" => "low", "due_on" => "2027-02-01" },
      response.parsed_body.except("id")
    )

    delete path
    assert_response :no_content
    get path
    assert_response :not_found
  end

  test "reports invalid fields" do
    post api_team_project_tickets_path(@team, @project), as: :json, params: {
      title: "", column_id: columns(:secret_todo).id, assignee_id: users(:rita).id, priority: "whenever"
    }
    assert_response :unprocessable_entity
    assert_equal %w[ assignee_id column_id priority title ], response.parsed_body["errors"].keys.sort
  end

  test "archived projects can be read but not changed" do
    project, ticket = projects(:retired), tickets(:old_work)
    get api_team_project_ticket_path(@team, project, ticket)
    assert_response :ok

    post api_team_project_tickets_path(@team, project), params: { title: "New" }, as: :json
    assert_response :conflict
    patch api_team_project_ticket_path(@team, project, ticket), params: { title: "New" }, as: :json
    assert_response :conflict
    delete api_team_project_ticket_path(@team, project, ticket)
    assert_response :conflict
  end

  test "hides tickets on other boards and other teams" do
    get api_team_project_tickets_path(@team, projects(:secret))
    assert_response :not_found
    delete api_team_project_ticket_path(@team, @project, tickets(:secret_plan))
    assert_response :not_found
  end
end
