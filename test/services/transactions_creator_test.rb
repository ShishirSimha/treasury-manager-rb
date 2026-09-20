require "test_helper"

class TransactionsCreatorTest < ActiveSupport::TestCase
  test "persists a pending transaction and raises a CREATE task" do
    txn = Transactions::Creator.new(
      account: accounts(:owners_checking),
      maker: users(:owner),
      attributes: {
        transaction_date: Date.current,
        transaction_type: "INFLOW",
        category: "BOOKING_RECEIPT",
        description: "Receipt",
        debit: 50,
        credit: 0,
        reference_id: "REC-1"
      }
    ).call

    assert txn.persisted?
    assert_equal "PENDING", txn.status
    assert_nil txn.balance
    assert_equal "CREATE", txn.tasks.last.action
    assert_equal users(:owner), txn.tasks.last.maker
  end

  test "returns the unsaved transaction when invalid" do
    txn = Transactions::Creator.new(
      account: accounts(:owners_checking),
      maker: users(:owner),
      attributes: {
        transaction_date: Date.current,
        transaction_type: "INFLOW",
        category: "BOOKING_RECEIPT",
        debit: 0,
        credit: 0,
        reference_id: "BAD"
      }
    ).call

    assert_not txn.persisted?
    assert txn.errors.any?
    assert_equal 0, Task.where(action: "CREATE", maker: users(:owner)).where("id > ?", tasks(:create_review).id).count
  end
end
