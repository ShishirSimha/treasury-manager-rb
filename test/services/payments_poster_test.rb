require "test_helper"

class PaymentsPosterTest < ActiveSupport::TestCase
  test "approve posts one outflow and decreases the book balance" do
    payment = payments(:hotel_payout)
    task = payment.tasks.create!(maker: users(:maker), action: "PAY")

    task.approve!(by: users(:checker))

    payment.reload
    txn = payment.ledger_transaction
    assert_equal "APPROVED", payment.status
    assert_equal "OUTFLOW", txn.transaction_type
    assert_equal "ACTIVE", txn.status
    assert_equal "SUPPLIER_PAYMENT", txn.category
    assert_equal BigDecimal("125.5"), txn.credit
    assert_equal "PAY-#{payment.id}", txn.reference_id
    assert_empty txn.tasks
    assert_equal BigDecimal("874.5"), accounts(:owners_checking).reload.current_balance.amount
  end

  test "reject posts nothing and leaves the balance unchanged" do
    payment = payments(:hotel_payout)
    task = payment.tasks.create!(maker: users(:maker), action: "PAY")

    assert_no_difference("Transaction.count") do
      task.reject!(by: users(:checker), comment: "Duplicate")
    end

    assert_equal "REJECTED", payment.reload.status
    assert_nil payment.ledger_transaction
    assert_equal BigDecimal("1000"), accounts(:owners_checking).reload.current_balance.amount
  end
end
