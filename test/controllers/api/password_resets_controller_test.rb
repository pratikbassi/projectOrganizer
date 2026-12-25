require "test_helper"

class Api::PasswordResetsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @user = users(:olivia) }

  test "emails a link without revealing whether the account exists" do
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ] do
      post api_password_reset_path, params: { email_address: @user.email_address }, as: :json
    end
    assert_response :accepted

    assert_no_enqueued_emails do
      post api_password_reset_path, params: { email_address: "nobody@example.com" }, as: :json
    end
    assert_response :accepted
  end

  test "changes the password and signs out other devices" do
    other_device = @user.sessions.create!
    token = @user.password_reset_token

    patch api_password_reset_path, params: { token:, password: "a-brand-new-password" }, as: :json
    assert_response :ok
    assert @user.reload.authenticate("a-brand-new-password")
    assert_not Session.exists?(other_device.id)

    patch api_password_reset_path, params: { token:, password: "another-new-password" }, as: :json
    assert_response :gone
  end

  test "rejects blank and short passwords" do
    [ "", "short" ].each do |password|
      patch api_password_reset_path, params: { token: @user.password_reset_token, password: }, as: :json
      assert_response :unprocessable_entity
      assert response.parsed_body.dig("errors", "password").present?
    end
    assert @user.reload.authenticate("correct-horse")
  end

  test "rejects expired links" do
    token = @user.password_reset_token
    travel 16.minutes
    patch api_password_reset_path, params: { token:, password: "a-brand-new-password" }, as: :json
    assert_response :gone
  end
end
