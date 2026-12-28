require "application_system_test_case"

class ProjectsTest < ApplicationSystemTestCase
  test "creating, editing, archiving and restoring a project" do
    sign_in users(:olivia)
    click_on "Create project"
    assert_text "Project name can't be blank"
    fill_in "Project name", with: "Mobile app"
    click_on "Create project"
    click_on "Mobile app"
    assert_selector "h1", text: "Mobile app"
    assert_equal Project::DEFAULT_COLUMNS, all(".column h2").map { it.text.delete("0-9").strip }

    click_on "Edit project"
    fill_in "Project name", with: "Phone app"
    click_on "Save project"
    assert_no_selector "dialog"
    assert_selector "h1", text: "Phone app"

    click_on "Archive project"
    assert_text "Archived"
    assert_no_button "Add ticket to To Do"

    click_on "Back to Platform"
    assert_link "Website"
    assert_no_link "Phone app"
    find("summary", text: "Archived projects").click
    click_on "Phone app"
    click_on "Restore project"
    assert_button "Add ticket to To Do"
  end

  test "managing tickets, with a teammate's board updating live" do
    sign_in users(:olivia)
    click_on "Website"
    using_session :marcus do
      sign_in users(:marcus)
      click_on "Website"
      assert_text "Redesign the homepage"
    end

    click_on "Add ticket to To Do"
    click_on "Create ticket"
    assert_text "Title can't be blank"
    fill_in "Title", with: "Fix the footer"
    fill_in "Description", with: "Broken links"
    select "Marcus Member", from: "Assignee"
    select "High", from: "Priority"
    fill_in "Due date", with: Date.new(2027, 2, 1)
    click_on "Create ticket"
    assert_no_selector "dialog"

    using_session :marcus do
      within(".column", text: "To Do") do
        within("li", text: "Fix the footer") { assert_text(/High.*2027.*Marcus Member/m) }
        click_on "Fix the footer"
      end
      assert_field "Description", with: "Broken links"
      assert_field "Due date", with: "2027-02-01"
      fill_in "Description", with: "Two broken links"
    end

    # Olivia moves the ticket while Marcus is editing its description.
    click_on "Fix the footer"
    select "Done", from: "Column"
    click_on "Save ticket"
    assert_no_selector "dialog"
    within(".column", text: "Done") { assert_text "Fix the footer" }

    using_session :marcus do
      assert_selector ".column", text: /Done.*Fix the footer/m
      click_on "Save ticket"
      assert_no_selector "dialog"
      # His save keeps her move.
      within(".column", text: "Done") { click_on "Fix the footer" }
      assert_field "Description", with: "Two broken links"
      accept_confirm { click_on "Delete ticket" }
      assert_no_text "Fix the footer"
    end
    assert_no_text "Fix the footer"
  end

  test "dragging a ticket to another column and to a new place, with a teammate's board updating live" do
    sign_in users(:olivia)
    click_on "Website"
    using_session :marcus do
      sign_in users(:marcus)
      click_on "Website"
      assert_text "Redesign the homepage"
    end

    drag_ticket "Update the copy", to_column: "Done"
    within(".column", text: "Done") { assert_text "Update the copy" }
    within(".column", text: "To Do") { assert_no_text "Update the copy" }

    using_session :marcus do
      within(".column", text: "Done") { assert_text "Update the copy" }
    end

    drag_ticket "Update the copy", to_column: "To Do", before: "Redesign the homepage"
    within(".column", text: "To Do") do
      assert_equal [ "Update the copy", "Redesign the homepage" ], all(".ticket strong").map(&:text)
    end
  end

  private
    def drag_ticket(title, to_column:, before: nil)
      source = find(".ticket", text: title)
      target = before ? find(".ticket", text: before) : find(".column", text: to_column)
      page.driver.browser.action
        .move_to(source.native)
        .click_and_hold
        .move_by(12, 12)
        .move_to(target.native)
        .release
        .perform
    end
end
