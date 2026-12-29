require "test_helper"

class TfIdfOverlapSimilarityTest < ActiveSupport::TestCase
  test "matches similar titles when contents confirm the overlap" do
    ticket = ticket_with("Rewrite the homepage hero", "Rewrite the homepage hero for launch")
    other = ticket_with("Rewrite homepage hero", "Rewrite the homepage hero copy")

    match = TfIdfOverlapSimilarity.new.matches(ticket, [ other ]).first
    assert_equal other, match[:ticket]
    assert_operator match[:score], :>=, TfIdfOverlapSimilarity::CONTENT_GATE
  end

  test "does not match similar titles with unrelated contents" do
    ticket = ticket_with("Fix login bug", "Users cannot sign in")
    other = ticket_with("Fix the login bug", "Order more printer paper")

    assert_empty TfIdfOverlapSimilarity.new.matches(ticket, [ other ])
  end

  private
    def ticket_with(title, description)
      Ticket.new(title:, description:).tap { |ticket| ticket.define_singleton_method(:comments) { [] } }
    end
end
