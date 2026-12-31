require "test_helper"

class OverlapTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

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
    second.comments.create!(user: users(:rita), body: "Need a subject line")
    overlap = pair(first, second)

    overlap.merge!(first.id)

    assert_not Ticket.exists?(second.id)
    assert_match "Send the launch email Friday", first.reload.description
    assert_equal 1, first.comments_count
    assert_equal "Need a subject line", first.comments.first.body
    assert_not Overlap.exists?(overlap.id)
  end

  test "a second merge cannot delete the ticket the first merge kept" do
    first = ticket(@project, teams(:platform), "Keep me")
    second = ticket(projects(:secret), teams(:rivals), "Drop me")
    overlap = pair(first, second)
    one = Overlap.find(overlap.id)
    two = Overlap.find(overlap.id)

    one.merge!(first.id)
    assert_raises(ActiveRecord::RecordNotFound) { two.merge!(second.id) }
    assert Ticket.exists?(first.id)
    assert_not Ticket.exists?(second.id)
  end

  test "refuses a merge that would cut the description" do
    first = ticket(@project, teams(:platform), "Short", "z")
    second = ticket(projects(:secret), teams(:rivals), "Long", "y" * Ticket::DESCRIPTION_LIMIT)
    overlap = pair(first, second)

    assert_raises(ActiveRecord::RecordInvalid) { overlap.merge!(second.id) }
    assert Ticket.exists?(first.id)
    assert Ticket.exists?(second.id)
  end

  test "merges when both tickets are related to a third ticket between them" do
    absorb = ticket(@project, teams(:platform), "Absorb")
    shared = ticket(@project, teams(:platform), "Shared")
    keep = ticket(projects(:secret), teams(:rivals), "Keep")
    TicketLink.create!(from_ticket: absorb, to_ticket: shared, kind: :related)
    TicketLink.create!(from_ticket: shared, to_ticket: keep, kind: :related)

    pair(absorb, keep).merge!(keep.id)

    assert_not Ticket.exists?(absorb.id)
    assert_equal 1, TicketLink.involving(keep).count
  end

  test "removing a team closes overlaps on either side of the pair" do
    tools = teams(:platform).projects.create!(name: "Tools")
    share = @project.project_teams.create!(team: teams(:rivals), access: :editor)
    low = ticket(tools, teams(:platform), "Earlier")
    high = ticket(@project, teams(:rivals), "Later")
    overlap = pair(low, high)

    share.destroy!

    assert_not Overlap.exists?(overlap.id)
  end

  test "rescanning an unchanged ticket keeps the same overlap" do
    first = create_ticket(@project, teams(:platform), "Fix login bug", "Users cannot sign in")
    create_ticket(projects(:secret), teams(:rivals), "Fix the login bug", "Users cannot sign in to the app")
    ids = Overlap.open.involving(first).ids

    OverlapDetector.scan(first)

    assert_equal ids, Overlap.open.involving(first).ids
  end

  test "does not flag tickets from another organization" do
    other = Organization.create!(name: "Other")
    team = other.teams.create!(name: "Outsiders")
    project = team.projects.create!(name: "Outside")
    first = create_ticket(@project, teams(:platform), "Rewrite the homepage hero", "Rewrite the homepage hero for launch")
    create_ticket(project, team, "Rewrite homepage hero", "Rewrite the homepage hero copy")

    assert_empty Overlap.open.involving(first)
  end

  test "creating a ticket queues an overlap scan" do
    assert_enqueued_with(job: OverlapScanJob) do
      ticket(@project, teams(:platform), "Queued")
    end
  end

  private
    def create_ticket(project, team, title, description)
      created = nil
      perform_enqueued_jobs { created = ticket(project, team, title, description) }
      created
    end

    def ticket(project, team, title, description = "")
      project.tickets.create!(title:, description:, column: project.columns.first, team:)
    end

    def pair(first, second)
      Overlap.involving(first).delete_all
      Overlap.create!(ticket: [ first, second ].min_by(&:id), other_ticket: [ first, second ].max_by(&:id), score: 0.5)
    end
end
