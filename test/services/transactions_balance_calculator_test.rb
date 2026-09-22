require "test_helper"

class TransactionsBalanceCalculatorTest < ActiveSupport::TestCase
  test "activates using previous + debit - credit" do
    txn = Transactions::Creator.new(
      account: accounts(:owners_checking),
      maker: users(:maker),
      attributes: {
        transaction_date: Date.current,
        transaction_type: "OUTFLOW",
        category: "SUPPLIER_PAYMENT",
        debit: 0,
        credit: 200,
        reference_id: "PAY-1"
      }
    ).call

    Transactions::BalanceCalculator.new(txn).call
    txn.reload

    assert_equal "ACTIVE", txn.status
    assert_equal BigDecimal("800"), txn.balance
    assert_not_nil txn.activated_at
  end

  test "approval order not creation order determines the chain" do
    account = accounts(:owners_checking)
    first = Transactions::Creator.new(
      account: account, maker: users(:maker),
      attributes: { transaction_date: Date.current, transaction_type: "INFLOW", category: "OTHER", debit: 200, credit: 0, reference_id: "A-FIRST" }
    ).call
    second = Transactions::Creator.new(
      account: account, maker: users(:maker),
      attributes: { transaction_date: Date.current, transaction_type: "INFLOW", category: "OTHER", debit: 300, credit: 0, reference_id: "B-SECOND" }
    ).call

    second.tasks.first.approve!(by: users(:admin))
    first.tasks.first.approve!(by: users(:checker))

    assert_equal BigDecimal("1300"), second.reload.balance
    assert_equal BigDecimal("1500"), first.reload.balance
    assert_equal Money.from_amount(1500, "INR"), account.reload.current_balance
  end
end
