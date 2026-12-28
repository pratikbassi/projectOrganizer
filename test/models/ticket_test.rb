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

  test "places a new ticket at the end of its column" do
    ticket = projects(:website).tickets.create!(title: "Later", column: columns(:website_todo))
    assert_operator ticket.position, :>, tickets(:copy).position
  end

  test "moves a ticket in front of another and to the end of a column" do
    tickets(:copy).move_to!(column_id: columns(:website_todo).id, before_id: tickets(:homepage).id)
    assert_equal [ tickets(:copy), tickets(:homepage) ], columns(:website_todo).tickets.order(:position, :id)

    tickets(:copy).move_to!(column_id: columns(:website_done).id)
    assert_equal columns(:website_done), tickets(:copy).reload.column
    assert_equal [ tickets(:copy) ], columns(:website_done).tickets.order(:position, :id)

    tickets(:homepage).move_to!(column_id: columns(:website_done).id, before_id: tickets(:copy).id)
    assert_equal [ tickets(:homepage), tickets(:copy) ], columns(:website_done).tickets.order(:position, :id)
  end

  test "appends a ticket when its column changes without a new place" do
    @ticket.update!(column: columns(:website_done))
    first = projects(:website).tickets.create!(title: "Also done", column: columns(:website_done))

    @ticket.update!(column: columns(:website_todo))
    @ticket.update!(column: columns(:website_done))

    assert_equal [ first, @ticket ], columns(:website_done).tickets.order(:position, :id)
  end

  test "rejects a place that isn't in the destination column" do
    error = assert_raises(ActiveRecord::RecordInvalid) do
      @ticket.move_to!(column_id: columns(:website_done).id, before_id: tickets(:copy).id)
    end
    assert_equal [ "isn't a place in that column" ], error.record.errors[:before_id]
  end

  test "spreads a column out when a move runs out of room, and still sends one live update" do
    tickets(:homepage).update_columns(position: 1)
    tickets(:copy).update_columns(position: 2)

    assert_broadcasts(TeamChannel.broadcasting_for(teams(:platform)), 1) do
      tickets(:copy).move_to!(column_id: columns(:website_todo).id, before_id: tickets(:homepage).id)
    end

    tickets(:homepage).reload
    tickets(:copy).reload
    assert_operator tickets(:copy).position, :<, tickets(:homepage).position
    assert_operator tickets(:homepage).position - tickets(:copy).position, :>, 1
  end
end
