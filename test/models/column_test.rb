require "test_helper"

class ColumnTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup { @project = projects(:website) }

  test "places a new column at the end of the board" do
    column = @project.columns.create!(name: "Review")
    assert_operator column.position, :>, columns(:website_done).position
  end

  test "moves a column in front of another and to the end of the board" do
    columns(:website_done).move_to!(before_id: columns(:website_todo).id)
    assert_equal [ columns(:website_done), columns(:website_todo) ], @project.columns.reload

    columns(:website_done).move_to!
    assert_equal [ columns(:website_todo), columns(:website_done) ], @project.columns.reload
  end

  test "refuses to delete the last column or a column that still has tickets" do
    assert_not columns(:website_todo).destroy
    assert_equal [ "Move or delete its tickets first" ], columns(:website_todo).errors[:base]

    project = teams(:platform).projects.create!(name: "Solo")
    todo, doing, done = project.columns.to_a
    doing.destroy!
    done.destroy!
    assert_not todo.destroy
    assert_equal [ "A board needs at least one column" ], todo.errors[:base]
  end

  test "tells the team which board changed" do
    change = { changed: "projects", project_id: @project.id }
    assert_broadcast_on(TeamChannel.broadcasting_for(teams(:platform)), change) do
      columns(:website_todo).update!(name: "Backlog")
    end
  end

  test "spreads the board out when a move runs out of room, and still sends one live update" do
    columns(:website_todo).update_columns(position: 1)
    columns(:website_done).update_columns(position: 2)

    assert_broadcasts(TeamChannel.broadcasting_for(teams(:platform)), 1) do
      columns(:website_done).move_to!(before_id: columns(:website_todo).id)
    end

    columns(:website_todo).reload
    columns(:website_done).reload
    assert_operator columns(:website_done).position, :<, columns(:website_todo).position
    assert_operator columns(:website_todo).position - columns(:website_done).position, :>, 1
  end
end
