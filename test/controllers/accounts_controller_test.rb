require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  test "create raises a CREATE task" do
    sign_in users(:owner)
    assert_difference("Task.count") do
      post accounts_path, params: { account: { name: "FX", account_type: "checking", opening_balance: "10.50", currency: "INR" } }
    end
    account = Account.order(:id).last
    assert_equal "UNDER_REVIEW", account.status
    assert_equal "CREATE", account.tasks.last.action
    assert_redirected_to account_path(account)
  end

  test "after sign in landing is accounts" do
    post user_session_path, params: { user: { email: users(:owner).email, password: "password123" } }
    assert_redirected_to accounts_path
  end
end
