require "test_helper"

class Api::InvitationAcceptancesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @invitation = invitations(:newcomer)
    @token = @invitation.generate_token_for(:acceptance)
  end

  test "describes the invitation" do
    get api_invitation_acceptance_path, params: { token: @token }
    assert_equal({ "email_address" => "newcomer@example.com", "team_name" => "Platform", "has_account" => false }, response.parsed_body)
  end

  test "creates an account and joins the team" do
    accept name: "Newcomer", password: "long-enough-password"
    assert_response :created
    assert_equal [ "Platform" ], response.parsed_body["teams"].pluck("name")

    accept name: "Newcomer", password: "long-enough-password"
    assert_response :gone
  end

  test "keeps the invitation when the new account is invalid" do
    accept name: "", password: "short"
    assert_response :unprocessable_entity
    assert Invitation.exists?(@invitation.id)
  end

  test "asks people with an account to sign in first" do
    @invitation.update!(email_address: users(:rita).email_address)
    accept name: "Rita", password: "long-enough-password"
    assert_response :unauthorized

    sign_in_as users(:rita)
    accept
    assert_response :created
    assert_includes users(:rita).teams, teams(:platform)
  end

  test "can't be accepted by someone else" do
    sign_in_as users(:rita)
    accept
    assert_response :forbidden
    assert_not_includes users(:rita).teams, teams(:platform)
  end

  private
    def accept(**params)
      post api_invitation_acceptance_path, params: { token: @token, **params }, as: :json
    end
end
