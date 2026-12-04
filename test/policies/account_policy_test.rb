require "test_helper"

class AccountPolicyTest < ActiveSupport::TestCase
  test "signed-in users can index" do
    assert AccountPolicy.new(users(:maker), Account).index?
    assert AccountPolicy.new(users(:auditor), Account).index?
  end

  test "maker and admin can create; auditor cannot" do
    assert AccountPolicy.new(users(:maker), Account).create?
    assert AccountPolicy.new(users(:admin), Account).create?
    assert_not AccountPolicy.new(users(:auditor), Account).create?
    assert_not AccountPolicy.new(users(:checker), Account).create?
  end

  test "update and destroy are maker or admin in the org" do
    account = accounts(:owners_checking)
    assert AccountPolicy.new(users(:maker), account).update?
    assert AccountPolicy.new(users(:admin), account).destroy?
    assert_not AccountPolicy.new(users(:checker), account).update?
    assert_not AccountPolicy.new(users(:auditor), account).destroy?
  end

  test "deactivate requires maker or admin and approved status" do
    assert AccountPolicy.new(users(:maker), accounts(:owners_checking)).deactivate?
    assert AccountPolicy.new(users(:admin), accounts(:owners_checking)).deactivate?
    assert_not AccountPolicy.new(users(:maker), accounts(:owners_review)).deactivate?
    assert_not AccountPolicy.new(users(:auditor), accounts(:owners_checking)).deactivate?
  end

  test "adjust_balance is admin and approved" do
    assert AccountPolicy.new(users(:admin), accounts(:owners_checking)).adjust_balance?
    assert_not AccountPolicy.new(users(:maker), accounts(:owners_checking)).adjust_balance?
    assert_not AccountPolicy.new(users(:admin), accounts(:owners_review)).adjust_balance?
  end
end
