require "test_helper"

class OverlapTest < ActiveSupport::TestCase
  setup do
    @project = projects(:website)
    @project.project_teams.create!(team: teams(:rivals), access: :editor)
    @column = columns(:website_todo)
  end

  test "flags similar tickets from different teams and ignores the same team" do
    first = @project.tickets.create!(title: "Rewrite the homepage hero", column: @column, team: teams(:platform))
    second = @project.tickets.create!(title: "Rewrite homepage hero", column: @column, team: teams(:rivals))
    @project.tickets.create!(title: "Rewrite homepage hero again", column: @column, team: teams(:platform))

    overlap = Overlap.open.find_by!(ticket_id: [ first.id, second.id ].min, other_ticket_id: [ first.id, second.id ].max)
    assert_operator overlap.score, :>=, OverlapDetector::TITLE_THRESHOLD
    assert_equal 1, Overlap.open.involving(first).count
  end

  test "does not flag tickets that are already linked or dismissed" do
    first = @project.tickets.create!(title: "Fix login bug", column: @column, team: teams(:platform))
    second = @project.tickets.create!(title: "Fix the login bug", column: @column, team: teams(:rivals))
    overlap = Overlap.open.involving(first).first
    overlap.dismiss!

    OverlapDetector.scan(second)
    assert_equal "dismissed", overlap.reload.status
    assert_not Overlap.open.involving(first).exists?

    overlap.update!(status: :open)
    overlap.link!
    OverlapDetector.scan(first)
    assert_equal "linked", overlap.reload.status
    assert TicketLink.where(kind: :related, from_ticket_id: [ first.id, second.id ].min).exists?
  end

  test "merges the other ticket into the kept one" do
    first = @project.tickets.create!(title: "Plan launch email", column: @column, team: teams(:platform), description: "Draft it")
    second = @project.tickets.create!(title: "Write launch email", column: @column, team: teams(:rivals), description: "Send Friday")
    second.comments.create!(user: users(:rita), body: "Need a subject line")
    overlap = Overlap.open.involving(first).first

    overlap.merge!(first.id)

    assert_not Ticket.exists?(second.id)
    assert_match "Send Friday", first.reload.description
    assert_equal 1, first.comments_count
    assert_equal "Need a subject line", first.comments.first.body
    assert_not Overlap.exists?(overlap.id)
  end
end
