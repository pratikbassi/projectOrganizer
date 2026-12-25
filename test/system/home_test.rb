require "application_system_test_case"

class HomeTest < ApplicationSystemTestCase
  test "React renders the home page" do
    visit root_path

    assert_selector "h1", text: "Project Organizer"
  end
end
