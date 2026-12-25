require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root serves the React mount point and bundle" do
    get root_path

    assert_response :success
    assert_select "div#root"
    assert_select "script[type=module][src*=application]"
  end

  test "serves React pages to any client, but not missing files or API paths" do
    get "/sign-up", headers: { "Accept" => "*/*" }
    assert_response :success
    assert_select "div#root"

    [ "/missing.png", "/api/missing" ].each do |path|
      get path
      assert_response :not_found
    end
  end
end
