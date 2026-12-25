require "test_helper"

class Api::Teams::MembershipsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @team = teams(:platform)
    @owner = memberships(:olivia_platform)
    @member = memberships(:marcus_platform)
  end

  test "lists members with a fixed number of queries" do
    sign_in_as users(:marcus)
    get api_team_memberships_path(@team)
    assert_equal [ "Marcus Member", "Olivia Owner" ], response.parsed_body.pluck("name")

    before = count_queries { get api_team_memberships_path(@team) }
    5.times do |n|
      user = User.create!(name: "Extra #{n}", email_address: "extra#{n}@example.com", password: "long-enough-password")
      @team.memberships.create!(user:)
    end
    assert_equal before, count_queries { get api_team_memberships_path(@team) }
  end

  test "hides other teams" do
    sign_in_as users(:rita)
    get api_team_memberships_path(@team)
    assert_response :not_found
    delete api_team_membership_path(@team, @member)
    assert_response :not_found
    delete api_team_membership_path(teams(:rivals), @member)
    assert_response :not_found
  end

  test "owners can change roles and remove people" do
    sign_in_as users(:olivia)
    patch api_team_membership_path(@team, @member), params: { role: "owner" }, as: :json
    assert_response :ok
    assert @member.reload.owner?

    patch api_team_membership_path(@team, @member), params: { role: "emperor" }, as: :json
    assert_response :unprocessable_entity

    delete api_team_membership_path(@team, @member)
    assert_response :no_content
  end

  test "members can only remove themselves" do
    sign_in_as users(:marcus)
    patch api_team_membership_path(@team, @member), params: { role: "owner" }, as: :json
    assert_response :forbidden
    delete api_team_membership_path(@team, @owner)
    assert_response :forbidden
    delete api_team_membership_path(@team, @member)
    assert_response :no_content
  end

  test "explains why the last owner can't leave" do
    sign_in_as users(:olivia)
    delete api_team_membership_path(@team, @owner)
    assert_response :unprocessable_entity
    assert_equal [ "A team needs at least one owner" ], response.parsed_body.dig("errors", "base")
  end

  private
    def count_queries(&block)
      count = 0
      counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
      count
    end
end
