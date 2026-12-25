require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  test "connects with an active session" do
    session = users(:olivia).sessions.create!
    cookies.signed[:session_id] = session.id
    connect
    assert_equal session, connection.current_session
  end

  test "rejects missing and expired sessions" do
    assert_reject_connection { connect }

    cookies.signed[:session_id] = users(:olivia).sessions.create!(created_at: 1.year.ago).id
    assert_reject_connection { connect }
  end
end
