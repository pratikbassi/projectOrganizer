require "test_helper"

class MembershipTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup { @owner = memberships(:olivia_platform) }

  test "the last owner can't leave or step down" do
    assert_not @owner.destroy
    assert_includes @owner.errors[:base], "A team needs at least one owner"
    assert_not @owner.reload.update(role: "member")
    assert @owner.reload.owner?
  end

  test "an owner can leave once there is another one" do
    memberships(:marcus_platform).update!(role: "owner")
    assert @owner.destroy
  end

  test "tells the team when it changes" do
    assert_broadcast_on(TeamChannel.broadcasting_for(teams(:platform)), changed: "memberships") do
      memberships(:marcus_platform).update!(role: "owner")
    end
  end
end
