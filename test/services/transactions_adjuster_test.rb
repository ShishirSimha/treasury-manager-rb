require "test_helper"

class TransactionsAdjusterTest < ActiveSupport::TestCase
  test "creates an ADJUSTMENT task for the delta" do
    txn = Transactions::Adjuster.new(
      account: accounts(:owners_checking),
      maker: users(:admin),
      target_balance: 1250,
      description: "Reconcile"
    ).call

    assert txn.persisted?
    assert_equal "ADJUSTMENT", txn.transaction_type
    assert_equal BigDecimal("250"), txn.debit
    assert_equal 0, txn.credit
    assert_equal "ADJUSTMENT", txn.tasks.last.action
    assert_equal "PENDING", txn.status
  end

  test "raises when there is nothing to adjust" do
    error = assert_raises(ArgumentError) do
      Transactions::Adjuster.new(
        account: accounts(:owners_checking),
        maker: users(:admin),
        target_balance: 1000,
        description: "noop"
      ).call
    end
    assert_equal "nothing to adjust", error.message
  end
end
