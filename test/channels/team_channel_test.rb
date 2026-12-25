require "test_helper"

class TeamChannelTest < ActionCable::Channel::TestCase
  setup { stub_connection current_session: users(:marcus).sessions.create! }

  test "streams changes to team members" do
    subscribe team_id: teams(:platform).id
    assert subscription.confirmed?
    assert_has_stream_for teams(:platform)
  end

  test "rejects people outside the team" do
    subscribe team_id: teams(:rivals).id
    assert subscription.rejected?
  end
end
