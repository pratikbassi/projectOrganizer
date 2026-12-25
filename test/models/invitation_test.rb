require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  setup { @invitation = invitations(:newcomer) }

  test "rejects people who are already invited or on the team" do
    attributes = { invited_by: users(:olivia) }

    invited = teams(:platform).invitations.new(email_address: "NEWCOMER@example.com", **attributes)
    member = teams(:platform).invitations.new(email_address: users(:marcus).email_address, **attributes)

    assert_not invited.valid?
    assert_includes invited.errors[:email_address], "has already been invited"
    assert_not member.valid?
    assert_includes member.errors[:email_address], "is already on this team"
  end

  test "links expire" do
    token = @invitation.generate_token_for(:acceptance)
    assert_equal @invitation, Invitation.find_by_token_for(:acceptance, token)

    travel Invitation::EXPIRES_IN + 1.minute
    assert_nil Invitation.find_by_token_for(:acceptance, token)
    assert_predicate @invitation, :expired?
  end

  test "resending cancels the earlier link" do
    token = @invitation.generate_token_for(:acceptance)
    @invitation.resend
    assert_nil Invitation.find_by_token_for(:acceptance, token)
  end

  test "accepting adds the person with the invited role and uses up the invitation" do
    @invitation.update!(role: "owner")
    @invitation.accept(users(:rita))

    assert teams(:platform).memberships.owner.exists?(user: users(:rita))
    assert_not Invitation.exists?(@invitation.id)
  end
end
