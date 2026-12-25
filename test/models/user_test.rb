require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes the email address" do
    assert_equal "someone@example.com", User.new(email_address: " Someone@EXAMPLE.com ").email_address
  end

  test "requires a password of at least 10 characters" do
    user = User.new(name: "New", email_address: "new@example.com", password: "too-short")
    assert_not user.valid?
    assert_includes user.errors[:password], "is too short (minimum is 10 characters)"
  end
end
