require "test_helper"

class Api::OverlapsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    perform_enqueued_jobs do
      @first = projects(:website).tickets.create!(
        title: "Set up analytics", description: "Add analytics tracking",
        column: columns(:website_todo), team: teams(:platform)
      )
      @second = projects(:secret).tickets.create!(
        title: "Set up analytics tracking", description: "Add analytics tracking events",
        column: columns(:secret_todo), team: teams(:rivals)
      )
    end
    @overlap = Overlap.open.involving(@first).first
    sign_in_as users(:marcus)
  end

  test "lists open overlaps and hides tickets the user cannot open" do
    get api_overlaps_path
    assert_response :success
    overlap = response.parsed_body["overlaps"].find { it["id"] == @overlap.id }
    assert overlap
    sides = [ overlap["ticket"], overlap["other_ticket"] ]
    visible = sides.find { it["ticket"] }
    hidden = sides.find { it["ticket"].nil? }
    assert_equal @first.title, visible["ticket"]["title"]
    assert_equal "Platform", visible["team_name"]
    assert_equal "Rivals", hidden["team_name"]
    assert overlap["can_dismiss"]
    assert_not overlap["can_resolve"]

    get count_api_overlaps_path
    assert_operator response.parsed_body["open_count"], :>=, 1
  end

  test "shows both tickets when the user can open both projects" do
    projects(:website).project_teams.create!(team: teams(:rivals), access: :editor)
    sign_out
    sign_in_as users(:rita)

    get api_overlaps_path
    overlap = response.parsed_body["overlaps"].find { it["id"] == @overlap.id }
    titles = [ overlap["ticket"], overlap["other_ticket"] ].map { it["ticket"]["title"] }
    assert_equal [ @first.title, @second.title ].sort, titles.sort
    assert overlap["can_resolve"]
  end

  test "pages through every open overlap" do
    Overlap.delete_all
    made = 3.times.map do |index|
      first = projects(:website).tickets.create!(title: "Page #{index}", column: columns(:website_todo), team: teams(:platform))
      second = projects(:secret).tickets.create!(title: "Other #{index}", column: columns(:secret_todo), team: teams(:rivals))
      Overlap.create!(ticket: first, other_ticket: second, score: index == 2 ? 0.4 : 0.8).id
    end

    seen = []
    cursor = nil
    loop do
      params = { limit: 1 }
      params.merge!(after_score: cursor["score"], after_id: cursor["id"]) if cursor
      get api_overlaps_path, params: params
      assert_response :success
      seen.concat response.parsed_body["overlaps"].pluck("id")
      cursor = response.parsed_body["next_cursor"]
      break unless cursor
    end

    assert_equal made.sort, seen.sort
  end

  test "links, dismisses, and refuses hidden or view-only tickets" do
    post link_api_overlap_path(@overlap)
    assert_response :forbidden

    post dismiss_api_overlap_path(@overlap)
    assert_response :no_content
    assert_equal "dismissed", @overlap.reload.status

    projects(:website).project_teams.create!(team: teams(:rivals), access: :editor)
    other = match = nil
    perform_enqueued_jobs do
      other = projects(:website).tickets.create!(
        title: "Audit broken links", description: "Find broken links on the site",
        column: columns(:website_todo), team: teams(:platform)
      )
      match = projects(:website).tickets.create!(
        title: "Fix broken links", description: "Repair broken links on the site",
        column: columns(:website_todo), team: teams(:rivals)
      )
    end
    overlap = Overlap.open.involving(other).first
    post link_api_overlap_path(overlap)
    assert_response :no_content
    assert_equal "linked", overlap.reload.status

    overlap.update!(status: :open)
    projects(:website).project_teams.find_by!(team: teams(:rivals)).update!(access: :viewer)
    sign_out
    sign_in_as users(:rita)
    post dismiss_api_overlap_path(overlap)
    assert_response :forbidden
  end

  test "refuses to link when a project is archived" do
    projects(:website).project_teams.create!(team: teams(:rivals), access: :editor)
    projects(:website).archive
    sign_out
    sign_in_as users(:rita)

    post link_api_overlap_path(@overlap)
    assert_response :conflict
    assert_match "archived", response.parsed_body.dig("errors", "base", 0)
  end
end
