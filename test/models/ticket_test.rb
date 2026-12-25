require "test_helper"

class TicketTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup { @ticket = tickets(:homepage) }

  test "rejects columns from other boards and people from other teams" do
    assert_not @ticket.update(column: columns(:secret_todo), assignee: users(:rita))
    assert_equal [ "isn't on this board" ], @ticket.errors[:column_id]
    assert_equal [ "isn't on this team" ], @ticket.errors[:assignee_id]
  end

  test "tells the team which board changed" do
    change = { changed: "tickets", project_id: @ticket.project_id }
    assert_broadcast_on(TeamChannel.broadcasting_for(teams(:platform)), change) do
      @ticket.update!(title: "Renamed")
    end
  end

  test "becomes unassigned when its assignee leaves the team" do
    other_team = projects(:secret).tickets.create!(title: "Elsewhere", column: columns(:secret_todo))
    other_team.update_columns(assignee_id: users(:marcus).id)

    memberships(:marcus_platform).destroy!

    assert_nil @ticket.reload.assignee
    assert_equal users(:marcus), other_team.reload.assignee
  end
end
