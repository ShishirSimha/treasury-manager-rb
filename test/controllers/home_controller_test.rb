require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "public landing page" do
    get root_path
    assert_response :success
    assert_select "h1", /Ledger-accurate cash control/
  end

  test "signed-in users are redirected to cash position" do
    sign_in users(:maker)
    get root_path
    assert_redirected_to cash_position_path
  end
end
