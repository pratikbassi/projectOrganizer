require "test_helper"

class Api::Teams::ColumnsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @project = projects(:website)
    sign_in_as users(:marcus)
  end

  test "creates, renames, reorders and deletes a column" do
    post api_team_project_columns_path(@team, @project), as: :json, params: { name: "Review" }
    assert_response :created
    column = @project.columns.find(response.parsed_body["id"])
    assert_equal "Review", column.name
    assert_equal column, @project.columns.last

    patch api_team_project_column_path(@team, @project, column), as: :json, params: { name: "QA" }
    assert_response :ok
    assert_equal "QA", column.reload.name

    patch api_team_project_column_path(@team, @project, column), as: :json, params: {
      before_id: columns(:website_todo).id
    }
    assert_response :ok
    assert_equal [ column.id, columns(:website_todo).id, columns(:website_done).id ], @project.columns.pluck(:id)

    delete api_team_project_column_path(@team, @project, column)
    assert_response :no_content
    assert_not Column.exists?(column.id)
  end

  test "rejects a blank name, a column that still has tickets, and the last column" do
    post api_team_project_columns_path(@team, @project), as: :json, params: { name: "" }
    assert_response :unprocessable_entity
    assert_equal [ "can't be blank" ], response.parsed_body.dig("errors", "name")

    delete api_team_project_column_path(@team, @project, columns(:website_todo))
    assert_response :unprocessable_entity
    assert_equal [ "Move or delete its tickets first" ], response.parsed_body.dig("errors", "base")

    project = @team.projects.create!(name: "Solo")
    todo, doing, done = project.columns.to_a
    doing.destroy!
    done.destroy!
    delete api_team_project_column_path(@team, project, todo)
    assert_response :unprocessable_entity
    assert_equal [ "A board needs at least one column" ], response.parsed_body.dig("errors", "base")
  end

  test "archived projects cannot change columns" do
    project = projects(:retired)
    post api_team_project_columns_path(@team, project), as: :json, params: { name: "Review" }
    assert_response :conflict
    patch api_team_project_column_path(@team, project, columns(:retired_todo)), as: :json, params: { name: "Backlog" }
    assert_response :conflict
    delete api_team_project_column_path(@team, project, columns(:retired_todo))
    assert_response :conflict
  end

  test "hides columns on other boards and other teams" do
    post api_team_project_columns_path(@team, projects(:secret)), as: :json, params: { name: "Review" }
    assert_response :not_found
    patch api_team_project_column_path(@team, @project, columns(:secret_todo)), as: :json, params: { name: "Backlog" }
    assert_response :not_found
  end
end
