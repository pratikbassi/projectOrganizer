require "test_helper"

class Api::Teams::CommentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @project = projects(:website)
    @ticket = tickets(:homepage)
    @comment = comments(:homepage_header)
    sign_in_as users(:marcus)
  end

  test "lists a ticket's comments oldest first" do
    later = @ticket.comments.create!(user: users(:marcus), body: "I'll take the header.")

    get api_team_project_ticket_comments_path(@team, @project, @ticket)
    assert_equal [ @comment.id, later.id ], response.parsed_body["comments"].map { it["id"] }
    assert_equal(
      { "body" => @comment.body, "user_id" => users(:olivia).id, "author_name" => "Olivia Owner" },
      response.parsed_body["comments"].first.slice("body", "user_id", "author_name")
    )
    assert_nil response.parsed_body["next_id"]
  end

  test "creates, edits and deletes a comment" do
    post api_team_project_ticket_comments_path(@team, @project, @ticket), as: :json, params: { body: "  Looks good.  " }
    assert_response :created
    assert_equal "Looks good.", response.parsed_body["body"]
    assert_equal users(:marcus).id, response.parsed_body["user_id"]
    assert_equal 2, @ticket.reload.comments_count
    path = api_team_project_ticket_comment_path(@team, @project, @ticket, response.parsed_body["id"])

    patch path, as: :json, params: { body: "Looks great." }
    assert_response :ok
    assert_equal "Looks great.", response.parsed_body["body"]

    delete path
    assert_response :no_content
    assert_equal 1, @ticket.reload.comments_count
  end

  test "lets people change only their own comments" do
    patch api_team_project_ticket_comment_path(@team, @project, @ticket, @comment), as: :json, params: { body: "Nope" }
    assert_response :forbidden
    delete api_team_project_ticket_comment_path(@team, @project, @ticket, @comment)
    assert_response :forbidden
    assert_equal "Start with the header, then the rest of the page.", @comment.reload.body
  end

  test "reports a blank comment" do
    post api_team_project_ticket_comments_path(@team, @project, @ticket), as: :json, params: { body: "   " }
    assert_response :unprocessable_entity
    assert_equal [ "can't be blank" ], response.parsed_body.dig("errors", "body")
  end

  test "archived projects can be read but not commented on" do
    project, ticket = projects(:retired), tickets(:old_work)
    comment = ticket.comments.create!(user: users(:olivia), body: "Left as-is.")

    get api_team_project_ticket_comments_path(@team, project, ticket)
    assert_response :ok

    post api_team_project_ticket_comments_path(@team, project, ticket), as: :json, params: { body: "New" }
    assert_response :conflict
    patch api_team_project_ticket_comment_path(@team, project, ticket, comment), as: :json, params: { body: "New" }
    assert_response :conflict
    delete api_team_project_ticket_comment_path(@team, project, ticket, comment)
    assert_response :conflict
  end

  test "hides comments on other boards and other teams" do
    get api_team_project_ticket_comments_path(@team, projects(:secret), tickets(:secret_plan))
    assert_response :not_found
    post api_team_project_ticket_comments_path(@team, @project, tickets(:secret_plan)), as: :json, params: { body: "Hi" }
    assert_response :not_found
  end
end
