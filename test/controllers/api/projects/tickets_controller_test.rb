require "test_helper"

class Api::Projects::TicketsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @project = projects(:website)
    @ticket = tickets(:homepage)
    sign_in_as users(:marcus)
  end

  test "lists a board's tickets in column order without their descriptions" do
    get api_project_tickets_path(@project)
    assert_equal [ {
      "id" => @ticket.id, "title" => "Redesign the homepage", "column_id" => columns(:website_todo).id,
      "position" => @ticket.position, "assignee_id" => users(:marcus).id, "team_id" => teams(:platform).id,
      "priority" => "high", "due_on" => "2027-01-15", "comments_count" => 1, "blocked" => false
    }, {
      "id" => tickets(:copy).id, "title" => "Update the copy", "column_id" => columns(:website_todo).id,
      "position" => tickets(:copy).position, "assignee_id" => nil, "team_id" => teams(:platform).id,
      "priority" => "medium", "due_on" => nil, "comments_count" => 0, "blocked" => false
    } ], response.parsed_body["tickets"]
    assert_equal({ columns(:website_todo).id.to_s => 2 }, response.parsed_body["counts"])
    assert_equal 2, response.parsed_body["matching"]
  end

  test "searches and filters tickets on the server" do
    get api_project_tickets_path(@project), params: { q: "homepage", priority: "high", assignee: "me" }
    assert_equal [ @ticket.id ], response.parsed_body["tickets"].pluck("id")
    assert_equal 1, response.parsed_body["matching"]
    assert_equal 2, response.parsed_body["total"]
  end

  test "creates, shows, edits and deletes a ticket" do
    post api_project_tickets_path(@project), as: :json, params: {
      title: "Fix the footer", description: "Broken links", column_id: columns(:website_todo).id.to_s,
      assignee_id: "", priority: "low", due_on: ""
    }
    assert_response :created
    path = api_project_ticket_path(@project, response.parsed_body["id"])

    patch path, as: :json, params: {
      column_id: columns(:website_done).id, assignee_id: users(:olivia).id, due_on: "2027-02-01"
    }
    assert_response :ok

    get path
    assert_equal(
      { "title" => "Fix the footer", "description" => "Broken links", "column_id" => columns(:website_done).id,
        "assignee_id" => users(:olivia).id, "priority" => "low", "due_on" => "2027-02-01", "comments_count" => 0 },
      response.parsed_body.except("id", "position", "team_id", "blocked")
    )

    delete path
    assert_response :no_content
    get path
    assert_response :not_found
  end

  test "reorders a ticket and moves it in front of another" do
    patch api_project_ticket_path(@project, tickets(:copy)), as: :json, params: {
      column_id: columns(:website_todo).id, before_id: @ticket.id
    }
    assert_response :ok
    assert_equal [ tickets(:copy).id, @ticket.id ], @project.tickets.order(:position, :id).pluck(:id)

    patch api_project_ticket_path(@project, @ticket), as: :json, params: {
      column_id: columns(:website_done).id, before_id: nil
    }
    assert_response :ok
    assert_equal columns(:website_done).id, @ticket.reload.column_id
    assert_equal [ tickets(:copy).id ], columns(:website_todo).tickets.order(:position, :id).pluck(:id)
  end

  test "rejects a move to a place that isn't in the destination column" do
    patch api_project_ticket_path(@project, @ticket), as: :json, params: {
      column_id: columns(:website_done).id, before_id: tickets(:copy).id
    }
    assert_response :unprocessable_entity
    assert_equal [ "isn't a place in that column" ], response.parsed_body["errors"]["before_id"]
  end

  test "reports invalid fields" do
    post api_project_tickets_path(@project), as: :json, params: {
      title: "", column_id: columns(:secret_todo).id, assignee_id: users(:rita).id, priority: "whenever"
    }
    assert_response :unprocessable_entity
    assert_equal %w[ assignee_id column_id priority title ], response.parsed_body["errors"].keys.sort
  end

  test "archived projects can be read but not changed" do
    project, ticket = projects(:retired), tickets(:old_work)
    get api_project_ticket_path(project, ticket)
    assert_response :ok

    post api_project_tickets_path(project), params: { title: "New" }, as: :json
    assert_response :conflict
    patch api_project_ticket_path(project, ticket), params: { title: "New" }, as: :json
    assert_response :conflict
    delete api_project_ticket_path(project, ticket)
    assert_response :conflict
  end

  test "hides tickets on other boards and other teams" do
    get api_project_tickets_path(projects(:secret))
    assert_response :not_found
    delete api_project_ticket_path(@project, tickets(:secret_plan))
    assert_response :not_found
  end
end
