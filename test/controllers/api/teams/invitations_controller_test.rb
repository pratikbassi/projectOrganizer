require "test_helper"

class Api::Teams::InvitationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    @team = teams(:platform)
    @invitation = invitations(:newcomer)
  end

  test "owners can list, send, resend and cancel invitations" do
    sign_in_as users(:olivia)

    assert_enqueued_emails 1 do
      post api_team_invitations_path(@team), params: { email_address: "Another@example.com", role: "owner" }, as: :json
    end
    assert_response :created

    get api_team_invitations_path(@team)
    assert_equal [ "another@example.com", "newcomer@example.com" ], response.parsed_body.pluck("email_address")

    assert_enqueued_emails(1) { post resend_api_team_invitation_path(@team, @invitation) }

    delete api_team_invitation_path(@team, @invitation)
    assert_response :no_content
    assert_not Invitation.exists?(@invitation.id)
  end

  test "members can't see or send invitations" do
    sign_in_as users(:marcus)
    get api_team_invitations_path(@team)
    assert_response :forbidden

    assert_no_enqueued_emails do
      post api_team_invitations_path(@team), params: { email_address: "another@example.com" }, as: :json
    end
    assert_response :forbidden
  end

  test "can't reach another team's invitations" do
    sign_in_as users(:rita)
    delete api_team_invitation_path(teams(:rivals), @invitation)
    assert_response :not_found
  end
end
