require "test_helper"

class TransactionPolicyTest < ActiveSupport::TestCase
  test "owner can index show create" do
    txn = transactions(:opening)
    assert TransactionPolicy.new(users(:maker), txn).index?
    assert TransactionPolicy.new(users(:maker), txn).show?
    assert TransactionPolicy.new(users(:maker), txn).create?
    assert TransactionPolicy.new(users(:other), txn).show?
    assert_not TransactionPolicy.new(users(:auditor), txn).create?
  end

  test "update and void require owner and active status" do
    txn = transactions(:opening)
    assert TransactionPolicy.new(users(:maker), txn).update?
    assert TransactionPolicy.new(users(:maker), txn).void?

    txn.status = "PENDING"
    assert_not TransactionPolicy.new(users(:maker), txn).void?
    assert_not TransactionPolicy.new(users(:maker), txn).update?
  end
end
