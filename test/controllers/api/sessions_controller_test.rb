require "test_helper"

class Api::SessionsControllerTest < ActionDispatch::IntegrationTest
  test "signing in, checking the session and signing out" do
    get api_session_path
    assert_nil response.parsed_body["user"]

    post api_session_path, params: { email_address: "OLIVIA@example.com", password: "correct-horse" }, as: :json
    assert_response :created

    get api_session_path
    assert_equal "Olivia Owner", response.parsed_body.dig("user", "name")
    assert_equal [ {
      "id" => teams(:platform).id, "name" => "Platform", "role" => "owner",
      "organization_id" => organizations(:acme).id, "organization_name" => "Acme"
    } ], response.parsed_body["teams"]

    delete api_session_path
    assert_response :no_content
    get api_session_path
    assert_nil response.parsed_body["user"]
  end

  test "gives the same answer for a wrong password and an unknown address" do
    bodies = [ "olivia@example.com", "nobody@example.com" ].map do |email_address|
      post api_session_path, params: { email_address:, password: "wrong-password" }, as: :json
      assert_response :unprocessable_entity
      response.parsed_body
    end
    assert_equal(*bodies)
  end

  test "handles missing credentials" do
    post api_session_path, as: :json
    assert_response :unprocessable_entity
  end

  test "ignores expired sessions" do
    sign_in_as users(:olivia)
    travel Session::MAX_AGE + 1.minute
    get api_session_path
    assert_nil response.parsed_body["user"]
  end
end
