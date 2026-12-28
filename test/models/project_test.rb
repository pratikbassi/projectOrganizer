require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "starts with the default columns in order" do
    project = teams(:platform).projects.create!(name: "New")
    assert_equal Project::DEFAULT_COLUMNS, project.columns.pluck(:name)
  end

  test "archiving and restoring" do
    project = projects(:website)
    project.archive
    assert_includes Project.archived, project
    assert_not_includes Project.active, project

    assert_no_changes(-> { project.reload.archived_at }) { project.archive }

    project.restore
    assert_includes Project.active, project
  end

  test "tells the team when it changes" do
    project = projects(:website)
    assert_broadcast_on(TeamChannel.broadcasting_for(teams(:platform)), changed: "projects", project_id: project.id) do
      project.update!(name: "Renamed")
    end
  end
end
