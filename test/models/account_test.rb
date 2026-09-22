require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "defaults status to UNDER_REVIEW" do
    account = Account.new(organization: organizations(:acme), created_by: users(:maker), name: "Ops", account_type: "checking", opening_balance: 10)
    assert_equal "UNDER_REVIEW", account.status
  end

  test "rejects opening balances with more than two decimal places" do
    account = accounts(:owners_checking)
    account.opening_balance = BigDecimal("10.123")
    assert_not account.valid?
    assert_includes account.errors[:opening_balance], "can have at most 2 decimal places"
  end

  test "current_balance uses activation order" do
    assert_equal Money.from_amount(1000, "INR"), accounts(:owners_checking).current_balance
  end

  test "request_deactivation! only works for approved accounts" do
    assert_raises(ArgumentError) { accounts(:owners_review).request_deactivation!(by: users(:maker)) }

    account = accounts(:owners_checking)
    account.request_deactivation!(by: users(:maker))
    assert_equal "PENDING_DEACTIVATION", account.reload.status
    assert_equal "DEACTIVATE", account.tasks.order(:id).last.action
  end
end
