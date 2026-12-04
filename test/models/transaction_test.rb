require "test_helper"

class TransactionTest < ActiveSupport::TestCase
  def build_txn(attrs = {})
    accounts(:owners_checking).transactions.build({
      transaction_date: Date.current,
      transaction_type: "INFLOW",
      category: "BOOKING_RECEIPT",
      debit: 10,
      credit: 0,
      currency: "INR",
      reference_id: "REF-#{SecureRandom.hex(4)}",
      status: "PENDING"
    }.merge(attrs))
  end

  test "rejects future transaction dates" do
    txn = build_txn(transaction_date: Date.current + 1)
    assert_not txn.valid?
    assert_includes txn.errors[:transaction_date], "cannot be in the future"
  end

  test "requires exactly one of debit or credit" do
    both = build_txn(debit: 10, credit: 5)
    assert_not both.valid?

    neither = build_txn(debit: 0, credit: 0)
    assert_not neither.valid?
  end

  test "INFLOW requires a debit" do
    txn = build_txn(transaction_type: "INFLOW", debit: 0, credit: 10)
    assert_not txn.valid?
    assert_includes txn.errors[:debit], "must be greater than 0 for INFLOW"
  end

  test "rejects more than two decimal places" do
    txn = build_txn(debit: BigDecimal("10.123"))
    assert_not txn.valid?
    assert_includes txn.errors[:debit], "can have at most 2 decimal places"
  end

  test "opening transactions may have both sides zero" do
    txn = build_txn(transaction_type: "OPENING", category: "OTHER", debit: 0, credit: 0, reference_id: "OPENING-ZERO")
    assert txn.valid?
  end

  test "money accessors use from_amount not cents" do
    txn = transactions(:opening)
    assert_equal Money.from_amount(1000, "INR"), txn.debit_money
    assert_equal 1000, txn.debit_money.amount
  end
end
