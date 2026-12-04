require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "admin? is true for admins" do
    assert users(:admin).admin?
    assert users(:checker).checker?
    assert_not users(:maker).admin?
    assert users(:auditor).auditor?
  end

  test "requires email and password" do
    user = User.new
    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
    assert_includes user.errors[:password], "can't be blank"
  end
end
