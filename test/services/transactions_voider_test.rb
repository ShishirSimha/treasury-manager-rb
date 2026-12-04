require "test_helper"

class TransactionsVoiderTest < ActiveSupport::TestCase
  test "voiding recalculates later active balances" do
    account = accounts(:owners_checking)
    first = Transactions::Creator.new(
      account: account, maker: users(:maker),
      attributes: { transaction_date: Date.current, transaction_type: "INFLOW", category: "OTHER", debit: 200, credit: 0, reference_id: "V-1" }
    ).call
    second = Transactions::Creator.new(
      account: account, maker: users(:maker),
      attributes: { transaction_date: Date.current, transaction_type: "INFLOW", category: "OTHER", debit: 300, credit: 0, reference_id: "V-2" }
    ).call
    first.tasks.first.approve!(by: users(:admin))
    second.tasks.first.approve!(by: users(:checker))

    Transactions::Voider.new(first.reload).call

    assert_equal "VOID", first.reload.status
    assert_equal BigDecimal("1300"), second.reload.balance
    assert_equal Money.from_amount(1300, "INR"), account.reload.current_balance
  end
end
