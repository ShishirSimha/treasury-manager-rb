require "test_helper"

class AccountPolicyTest < ActiveSupport::TestCase
  test "signed-in users can index and create" do
    assert AccountPolicy.new(users(:owner), Account).index?
    assert AccountPolicy.new(users(:owner), Account).create?
  end

  test "update and destroy are owner only" do
    account = accounts(:owners_checking)
    assert AccountPolicy.new(users(:owner), account).update?
    assert_not AccountPolicy.new(users(:other), account).update?
    assert_not AccountPolicy.new(users(:admin), account).destroy?
  end

  test "deactivate requires owner and approved status" do
    assert AccountPolicy.new(users(:owner), accounts(:owners_checking)).deactivate?
    assert_not AccountPolicy.new(users(:owner), accounts(:owners_review)).deactivate?
    assert_not AccountPolicy.new(users(:admin), accounts(:owners_checking)).deactivate?
  end

  test "adjust_balance is admin and approved" do
    assert AccountPolicy.new(users(:admin), accounts(:owners_checking)).adjust_balance?
    assert_not AccountPolicy.new(users(:owner), accounts(:owners_checking)).adjust_balance?
    assert_not AccountPolicy.new(users(:admin), accounts(:owners_review)).adjust_balance?
  end
end
