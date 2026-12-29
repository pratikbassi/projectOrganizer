require "test_helper"

class Api::OverlapsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @project = projects(:website)
    @project.project_teams.create!(team: teams(:rivals), access: :editor)
    @first = @project.tickets.create!(title: "Set up analytics", column: columns(:website_todo), team: teams(:platform))
    @second = @project.tickets.create!(title: "Set up analytics tracking", column: columns(:website_todo), team: teams(:rivals))
    @overlap = Overlap.open.involving(@first).first
    sign_in_as users(:marcus)
  end

  test "lists open overlaps the user can see" do
    get api_overlaps_path
    assert_response :success
    assert_equal 1, response.parsed_body["open_count"]
    assert_equal @overlap.id, response.parsed_body["overlaps"].first["id"]
    assert_equal [ @first.title, @second.title ].sort, response.parsed_body["overlaps"].first.values_at("ticket", "other_ticket").map { it["title"] }.sort
    assert response.parsed_body["overlaps"].first["can_act"]
  end

  test "hides overlaps on projects the user cannot open" do
    sign_out
    sign_in_as users(:rita)
    get api_overlaps_path
    assert_equal [ @overlap.id ], response.parsed_body["overlaps"].map { it["id"] }

    sign_out
    sign_in_as users(:marcus)
    @project.project_teams.find_by!(team: teams(:rivals)).destroy!
    sign_out
    sign_in_as users(:rita)
    get api_overlaps_path
    assert_equal 0, response.parsed_body["open_count"]
  end

  test "links, dismisses, and refuses viewers" do
    post link_api_overlap_path(@overlap)
    assert_response :no_content
    assert_equal "linked", @overlap.reload.status

    other = @project.tickets.create!(title: "Audit broken links", column: columns(:website_todo), team: teams(:platform))
    match = @project.tickets.create!(title: "Fix broken links", column: columns(:website_todo), team: teams(:rivals))
    overlap = Overlap.open.involving(other).first
    post dismiss_api_overlap_path(overlap)
    assert_response :no_content
    assert_equal "dismissed", overlap.reload.status

    @project.project_teams.find_by!(team: teams(:rivals)).update!(access: :viewer)
    leftover = Overlap.create!(ticket: @first, other_ticket: match, score: 0.9)
    sign_out
    sign_in_as users(:rita)
    post dismiss_api_overlap_path(leftover)
    assert_response :forbidden
  end
end
