require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  test "rejects a counterparty that is not approved" do
    payment = build_payment(counterparty: counterparties(:review_supplier), reference: "NOPE-1")

    assert_not payment.valid?
    assert_includes payment.errors[:counterparty], "must be approved"
  end

  test "rejects a counterparty whose bank change is pending" do
    counterparty = counterparties(:supplier)
    counterparty.update!(status: "PENDING_BANK_CHANGE", pending_bank_details: { "ifsc" => "ICIC0000001" })
    payment = build_payment(counterparty: counterparty, reference: "NOPE-2")

    assert_not payment.valid?
    assert_includes payment.errors[:counterparty], "must be approved"
  end

  test "rejects more than two decimal places" do
    payment = build_payment(amount: "10.555", reference: "NOPE-3")

    assert_not payment.valid?
    assert_includes payment.errors[:amount], "can have at most 2 decimal places"
  end

  private

  def build_payment(overrides = {})
    Payment.new({
      organization: organizations(:acme),
      account: accounts(:owners_checking),
      counterparty: counterparties(:supplier),
      created_by: users(:maker),
      amount: "10.00",
      currency: "INR",
      payment_date: Date.current,
      reference: "PAY-TEST"
    }.merge(overrides))
  end
end
