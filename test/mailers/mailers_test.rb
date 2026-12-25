require "test_helper"

class MailersTest < ActionMailer::TestCase
  test "every link in an email opens a page" do
    {
      SignUpMailer.confirm("fresh@example.com") => "/sign-up/complete?token=",
      SignUpMailer.already_registered(users(:olivia)) => "/sign-in",
      PasswordsMailer.reset(users(:olivia)) => "/reset-password?token=",
      InvitationsMailer.invite(invitations(:newcomer)) => "/invitations/accept?token="
    }.each do |mail, link|
      assert_includes mail.html_part.body.to_s, "http://example.com#{link}"
      assert_includes mail.text_part.body.to_s, "http://example.com#{link}"
    end
  end

  test "escapes names in HTML emails" do
    teams(:platform).update!(name: "<b>Bold</b>")
    mail = InvitationsMailer.invite(invitations(:newcomer))
    assert_includes mail.html_part.body.to_s, "&lt;b&gt;Bold&lt;/b&gt;"
  end
end
