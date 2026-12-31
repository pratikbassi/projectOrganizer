require "test_helper"

class Api::SignUpsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @token = SignUp.token_for("fresh@example.com") }

  test "emails a link to new addresses and a reminder to existing ones" do
    assert_enqueued_email_with SignUpMailer, :confirm, args: [ "fresh@example.com" ] do
      post api_sign_up_request_path, params: { email_address: " Fresh@example.com" }, as: :json
    end
    new_response = [ response.status, response.body ]

    assert_enqueued_email_with SignUpMailer, :already_registered, args: [ users(:olivia) ] do
      post api_sign_up_request_path, params: { email_address: "olivia@example.com" }, as: :json
    end
    assert_equal new_response, [ response.status, response.body ]
  end

  test "rejects malformed addresses" do
    assert_no_enqueued_emails do
      post api_sign_up_request_path, params: { email_address: "nope" }, as: :json
    end
    assert_equal [ "is invalid" ], response.parsed_body.dig("errors", "email_address")
  end

  test "creates the account and its team, then signs in" do
    post api_sign_up_path, params: valid_params, as: :json
    assert_response :created

    user = User.find_by!(email_address: "fresh@example.com")
    assert_equal [ [ "New Team", "owner", "New Org" ] ], user.memberships.map { [ it.team.name, it.role, it.team.organization.name ] }
    get api_session_path
    assert_equal user.id, response.parsed_body.dig("user", "id")
  end

  test "reports every invalid field and creates nothing" do
    assert_no_difference [ "User.count", "Team.count", "Organization.count" ] do
      post api_sign_up_path, params: { token: @token, name: "", password: "short", team_name: "", organization_name: "" }, as: :json
    end
    assert_equal %w[name organization_name password team_name], response.parsed_body["errors"].keys.sort
  end

  test "takes the address from the link, not the request" do
    post api_sign_up_path, params: valid_params.merge(email_address: "victim@example.com"), as: :json
    assert_not User.exists?(email_address: "victim@example.com")
  end

  test "a link can't be used twice, forged or used late" do
    post api_sign_up_path, params: valid_params, as: :json
    post api_sign_up_path, params: valid_params, as: :json
    assert_response :unprocessable_entity

    post api_sign_up_path, params: valid_params.merge(token: "forged"), as: :json
    assert_response :gone

    travel SignUp::LINK_EXPIRES_IN + 1.minute
    get api_sign_up_path, params: { token: @token }
    assert_response :gone
  end

  private
    def valid_params
      { token: @token, name: "Fresh", password: "long-enough-password", team_name: "New Team", organization_name: "New Org" }
    end
end
