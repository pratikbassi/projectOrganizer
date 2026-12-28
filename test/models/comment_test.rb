require "test_helper"

class CommentTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "tells the team which board changed" do
    comment = comments(:homepage_header)
    change = { changed: "comments", project_id: comment.ticket.project_id, ticket_id: comment.ticket_id }
    assert_broadcast_on(TeamChannel.broadcasting_for(teams(:platform)), change) do
      comment.update!(body: "Updated")
    end
  end

  test "keeps a ticket's comment count in step" do
    ticket = tickets(:copy)
    comment = ticket.comments.create!(user: users(:marcus), body: "On it.")
    assert_equal 1, ticket.reload.comments_count

    comment.destroy!
    assert_equal 0, ticket.reload.comments_count
  end
end
