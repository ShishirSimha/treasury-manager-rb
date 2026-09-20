require "test_helper"

class TransactionPolicyTest < ActiveSupport::TestCase
  test "owner can index show create" do
    txn = transactions(:opening)
    assert TransactionPolicy.new(users(:owner), txn).index?
    assert TransactionPolicy.new(users(:owner), txn).show?
    assert TransactionPolicy.new(users(:owner), txn).create?
    assert_not TransactionPolicy.new(users(:other), txn).show?
  end

  test "update and void require owner and active status" do
    txn = transactions(:opening)
    assert TransactionPolicy.new(users(:owner), txn).update?
    assert TransactionPolicy.new(users(:owner), txn).void?

    txn.status = "PENDING"
    assert_not TransactionPolicy.new(users(:owner), txn).void?
    assert_not TransactionPolicy.new(users(:owner), txn).update?
  end
end
