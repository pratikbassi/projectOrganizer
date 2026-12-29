require "test_helper"

class Api::OverlapsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @first = projects(:website).tickets.create!(
      title: "Set up analytics", description: "Add analytics tracking",
      column: columns(:website_todo), team: teams(:platform)
    )
    @second = projects(:secret).tickets.create!(
      title: "Set up analytics tracking", description: "Add analytics tracking events",
      column: columns(:secret_todo), team: teams(:rivals)
    )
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

  test "links, dismisses, and refuses hidden or view-only tickets" do
    post link_api_overlap_path(@overlap)
    assert_response :forbidden

    post dismiss_api_overlap_path(@overlap)
    assert_response :no_content
    assert_equal "dismissed", @overlap.reload.status

    projects(:website).project_teams.create!(team: teams(:rivals), access: :editor)
    other = projects(:website).tickets.create!(
      title: "Audit broken links", description: "Find broken links on the site",
      column: columns(:website_todo), team: teams(:platform)
    )
    match = projects(:website).tickets.create!(
      title: "Fix broken links", description: "Repair broken links on the site",
      column: columns(:website_todo), team: teams(:rivals)
    )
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
end
