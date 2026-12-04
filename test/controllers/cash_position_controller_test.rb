require "test_helper"

class CashPositionControllerTest < ActionDispatch::IntegrationTest
  test "shows this organization's balances and pending work" do
    sign_in users(:maker)
    get cash_position_path

    assert_response :success
    assert_match "Operating", response.body
    assert_match "Pending payments", response.body
    assert_no_match "Other bank", response.body
  end

  test "auditor can open cash position" do
    sign_in users(:auditor)
    get cash_position_path
    assert_response :success
    assert_no_match "Other bank", response.body
  end
end
