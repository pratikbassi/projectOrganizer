require "application_system_test_case"

class TeamTest < ApplicationSystemTestCase
  test "inviting someone, with every open page updating live" do
    sign_in users(:olivia)
    assert_text "newcomer@example.com"
    fill_in "Email address", with: "pat@example.com"
    perform_enqueued_jobs do
      click_on "Send invitation"
      # Clears when the request finishes. The list can update sooner, through the live connection.
      assert_field "Email address", with: ""
    end
    assert_selector "li", text: "pat@example.com"

    using_session :pat do
      open_emailed_link { }
      assert_selector "h1", text: "Join Platform"
      fill_in "Your name", with: "Pat Smith"
      fill_in "Password", with: "long-enough-password"
      click_on "Create account and join"
      assert_selector "h1", text: "Platform"
      assert_no_text "Invitations"
    end

    # Olivia's page changes without a reload.
    assert_selector "li", text: "Pat Smith"
    within("section", text: "Invitations") { assert_no_text "pat@example.com" }

    select "Owner", from: "Role for Pat Smith"
    using_session(:pat) { assert_text "Invitations" }

    accept_confirm { within("li", text: "Pat Smith") { click_on "Remove" } }
    assert_no_text "Pat Smith"
    using_session(:pat) { assert_text "You're not on a team yet" }
  end

  test "an existing account signs in to accept an invitation" do
    invitations(:newcomer).update!(email_address: users(:rita).email_address)
    visit accept_invitation_path(token: invitations(:newcomer).generate_token_for(:acceptance))
    fill_in "Password", with: "correct-horse"
    click_on "Sign in"
    assert_selector "h1", text: "Platform"
    assert_link "Rivals"
  end
end
