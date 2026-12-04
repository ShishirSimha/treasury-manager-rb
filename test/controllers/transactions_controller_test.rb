require "test_helper"

class TransactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:owners_checking)
  end

  test "create derives inflow from the debit radio" do
    sign_in users(:maker)
    assert_difference("Transaction.count") do
      post account_transactions_path(@account), params: {
        amount: "80.25",
        entry_type: "debit",
        transaction: {
          transaction_date: Date.current,
          category: "BOOKING_RECEIPT",
          description: "Booking",
          reference_id: "BK-80"
        }
      }
    end
    txn = Transaction.find_by!(reference_id: "BK-80")
    assert_equal "INFLOW", txn.transaction_type
    assert_equal BigDecimal("80.25"), txn.debit
    assert_equal 0, txn.credit
    assert_equal "PENDING", txn.status
  end

  test "update ignores forged debit and date" do
    sign_in users(:maker)
    txn = transactions(:opening)
    original_debit = txn.debit
    original_date = txn.transaction_date

    patch account_transaction_path(@account, txn), params: {
      transaction: {
        description: "Updated opening",
        category: "OTHER",
        debit: 1,
        transaction_date: Date.current - 10
      }
    }

    txn.reload
    assert_equal "Updated opening", txn.description
    assert_equal original_debit, txn.debit
    assert_equal original_date, txn.transaction_date
  end

  test "filters and paginates the ledger" do
    sign_in users(:maker)
    get account_transactions_path(@account), params: { status: "ACTIVE", page: 1 }
    assert_response :success
    assert_match "OPENING-FIXTURE", response.body
  end

  test "void writes an audit log" do
    sign_in users(:maker)
    assert_difference("AuditLog.where(action: 'transaction.void').count") do
      patch void_transaction_path(transactions(:opening))
    end
    assert_equal "VOID", transactions(:opening).reload.status
    assert_equal users(:maker), AuditLog.order(:id).last.actor
  end

  test "void requires an active transaction" do
    sign_in users(:maker)
    pending = Transactions::Creator.new(
      account: @account, maker: users(:maker),
      attributes: { transaction_date: Date.current, transaction_type: "INFLOW", category: "OTHER", debit: 10, credit: 0, reference_id: "PEND-1" }
    ).call

    patch void_transaction_path(pending)
    assert_redirected_to root_path
    assert_equal "PENDING", pending.reload.status
  end

  test "duplicate reference_id re-renders as conflict" do
    sign_in users(:maker)
    post account_transactions_path(@account), params: {
      amount: "10",
      entry_type: "debit",
      transaction: {
        transaction_date: Date.current,
        category: "OTHER",
        reference_id: "OPENING-FIXTURE"
      }
    }
    assert_response :unprocessable_entity
  end
end
