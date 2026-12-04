require "test_helper"

class PaymentPolicyTest < ActiveSupport::TestCase
  test "maker and admin can create; checker and auditor cannot" do
    assert PaymentPolicy.new(users(:maker), Payment).create?
    assert PaymentPolicy.new(users(:admin), Payment).create?
    assert_not PaymentPolicy.new(users(:checker), Payment).create?
    assert_not PaymentPolicy.new(users(:auditor), Payment).create?
  end

  test "update is limited to a pending payment" do
    payment = payments(:hotel_payout)
    assert PaymentPolicy.new(users(:maker), payment).update?
    assert_not PaymentPolicy.new(users(:auditor), payment).update?

    payment.status = "APPROVED"
    assert_not PaymentPolicy.new(users(:maker), payment).update?
  end
end
