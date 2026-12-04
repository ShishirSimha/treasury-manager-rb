require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "comment is required when rejected" do
    task = tasks(:create_review)
    task.status = "REJECTED"
    assert_not task.valid?
    assert_includes task.errors[:comment], "can't be blank"
  end

  test "checker cannot be the maker" do
    task = tasks(:create_review)
    task.checker = task.maker
    assert_not task.valid?
    assert_includes task.errors[:checker], "must differ from maker"
  end

  test "approve! updates account status and creates opening transaction" do
    task = tasks(:create_review)
    account = accounts(:owners_review)

    task.approve!(by: users(:admin))

    assert_equal "APPROVED", task.reload.status
    assert_equal users(:admin), task.checker
    assert_equal "APPROVED", account.reload.status
    opening = account.transactions.find_by!(transaction_type: "OPENING")
    assert_equal "ACTIVE", opening.status
    assert_equal BigDecimal("250"), opening.balance
  end

  test "reject! of CREATE marks the account rejected" do
    task = tasks(:create_review)
    task.reject!(by: users(:admin), comment: "Incomplete KYC")

    assert_equal "REJECTED", task.reload.status
    assert_equal "REJECTED", accounts(:owners_review).reload.status
  end

  test "rejecting deactivation restores APPROVED" do
    account = accounts(:owners_checking)
    account.request_deactivation!(by: users(:maker))
    task = account.tasks.order(:id).last

    task.reject!(by: users(:admin), comment: "Still needed")

    assert_equal "APPROVED", account.reload.status
  end
end
