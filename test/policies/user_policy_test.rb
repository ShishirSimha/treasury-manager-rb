require "test_helper"

class UserPolicyTest < ActiveSupport::TestCase
  test "index and create are admin only" do
    assert UserPolicy.new(users(:admin), User).index?
    assert UserPolicy.new(users(:admin), User).create?
    assert_not UserPolicy.new(users(:owner), User).index?
    assert_not UserPolicy.new(users(:owner), User).create?
  end

  test "show and update are admin or self" do
    assert UserPolicy.new(users(:admin), users(:owner)).show?
    assert UserPolicy.new(users(:owner), users(:owner)).update?
    assert_not UserPolicy.new(users(:owner), users(:other)).show?
    assert_not UserPolicy.new(users(:owner), users(:other)).update?
  end

  test "admin cannot destroy themselves" do
    assert UserPolicy.new(users(:admin), users(:owner)).destroy?
    assert_not UserPolicy.new(users(:admin), users(:admin)).destroy?
    assert_not UserPolicy.new(users(:owner), users(:other)).destroy?
  end
end
