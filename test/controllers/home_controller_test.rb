require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "public landing page" do
    get root_path
    assert_response :success
    assert_select "h1", /Ledger-accurate cash control/
  end

  test "signed-in users are redirected to accounts" do
    sign_in users(:owner)
    get root_path
    assert_redirected_to accounts_path
  end
end
