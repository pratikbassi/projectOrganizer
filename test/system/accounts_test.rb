require "application_system_test_case"

class AccountsTest < ApplicationSystemTestCase
  test "signing up by email" do
    visit root_path
    click_on "Create an account"
    fill_in "Email address", with: "fresh@example.com"
    open_emailed_link do
      click_on "Send link"
      assert_text "Check your email"
    end

    fill_in "Your name", with: "Fresh Face"
    fill_in "Team name", with: "New Team"
    fill_in "Password", with: "short"
    click_on "Create account"
    assert_text "Password is too short"

    fill_in "Password", with: "long-enough-password"
    click_on "Create account"
    assert_selector "h1", text: "New Team"
  end

  test "resetting a password" do
    visit sign_in_path
    click_on "Forgot your password?"
    fill_in "Email address", with: users(:olivia).email_address
    open_emailed_link do
      click_on "Send link"
      assert_text "Check your email"
    end

    fill_in "New password", with: "a-brand-new-password"
    click_on "Save password"
    assert_selector "h1", text: "Platform"

    click_on "Sign out"
    sign_in users(:olivia), password: "a-brand-new-password"
  end
end
