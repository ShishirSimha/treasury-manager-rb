require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  test "create raises a CREATE task" do
    sign_in users(:maker)
    assert_difference("Task.count") do
      post accounts_path, params: { account: { name: "FX", account_type: "checking", opening_balance: "10.50", currency: "INR" } }
    end
    account = Account.order(:id).last
    assert_equal "UNDER_REVIEW", account.status
    assert_equal "CREATE", account.tasks.last.action
    assert_redirected_to account_path(account)
  end

  test "after sign in landing is cash position" do
    post user_session_path, params: { user: { email: users(:maker).email, password: "password123" } }
    assert_redirected_to cash_position_path
  end

  test "auditor does not see new account" do
    sign_in users(:auditor)
    get accounts_path
    assert_response :success
    assert_select "a[href=?]", new_account_path, count: 0
  end
end
