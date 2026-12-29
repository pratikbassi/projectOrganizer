require "test_helper"

class OverlapTest < ActiveSupport::TestCase
  setup do
    @project = projects(:website)
    @column = columns(:website_todo)
  end

  teardown { OverlapSimilarity.checker = nil }

  test "flags similar tickets from different teams on different projects" do
    first = create_ticket(@project, teams(:platform), "Rewrite the homepage hero", "Rewrite the homepage hero for launch")
    second = create_ticket(projects(:secret), teams(:rivals), "Rewrite homepage hero", "Rewrite the homepage hero copy")
    create_ticket(@project, teams(:platform), "Rewrite homepage hero again", "Rewrite the homepage hero again")

    overlap = Overlap.open.find_by!(ticket_id: [ first.id, second.id ].min, other_ticket_id: [ first.id, second.id ].max)
    assert_operator overlap.score, :>=, TfIdfOverlapSimilarity::CONTENT_GATE
    assert_equal 1, Overlap.open.involving(first).count
  end

  test "does not flag tickets that are already linked or dismissed" do
    first = create_ticket(@project, teams(:platform), "Fix login bug", "Users cannot sign in")
    second = create_ticket(projects(:secret), teams(:rivals), "Fix the login bug", "Users cannot sign in to the app")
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

  test "uses the current similarity checker" do
    OverlapSimilarity.checker = Class.new(OverlapSimilarity) do
      def matches(_ticket, candidates)
        candidates.map { { ticket: it, score: 0.9 } }
      end
    end.new

    first = create_ticket(@project, teams(:platform), "Unrelated one", "Alpha")
    second = create_ticket(projects(:secret), teams(:rivals), "Unrelated two", "Beta")
    paired_ids = Overlap.open.involving(first).flat_map { [ it.ticket_id, it.other_ticket_id ] }

    assert_includes paired_ids, second.id
  end

  test "merges the other ticket into the kept one" do
    first = create_ticket(@project, teams(:platform), "Plan launch email", "Draft the launch email")
    second = create_ticket(projects(:secret), teams(:rivals), "Write launch email", "Send the launch email Friday")
    overlap = Overlap.open.involving(first).first
    second.comments.create!(user: users(:rita), body: "Need a subject line")

    overlap.merge!(first.id)

    assert_not Ticket.exists?(second.id)
    assert_match "Send the launch email Friday", first.reload.description
    assert_equal 1, first.comments_count
    assert_equal "Need a subject line", first.comments.first.body
    assert_not Overlap.exists?(overlap.id)
  end

  private
    def create_ticket(project, team, title, description)
      project.tickets.create!(title:, description:, column: project.columns.first, team:)
    end
end
