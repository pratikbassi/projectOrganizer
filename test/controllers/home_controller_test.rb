require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root serves the React mount point and bundle" do
    get root_path

    assert_response :success
    assert_select "div#root"
    assert_select "script[type=module][src*=application]"
  end
end
