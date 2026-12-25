require "test_helper"

class SessionTest < ActiveSupport::TestCase
  test "expires after the maximum age" do
    fresh = users(:olivia).sessions.create!
    old = users(:olivia).sessions.create!(created_at: Session::MAX_AGE.ago - 1.minute)

    assert_equal [ fresh ], Session.active.to_a
    assert_equal [ old ], Session.expired.to_a
  end
end
