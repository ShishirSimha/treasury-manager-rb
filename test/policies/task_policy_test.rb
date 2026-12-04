require "test_helper"

class TaskPolicyTest < ActiveSupport::TestCase
  test "index and show are for checkers, admins, and auditors" do
    task = tasks(:create_review)
    assert TaskPolicy.new(users(:admin), task).index?
    assert TaskPolicy.new(users(:checker), task).show?
    assert TaskPolicy.new(users(:auditor), task).show?
    assert_not TaskPolicy.new(users(:maker), task).index?
    assert_not TaskPolicy.new(users(:maker), task).show?
  end

  test "review is blocked for the maker even if they are an admin" do
    task = tasks(:create_review)
    task.update!(maker: users(:admin))
    assert_not TaskPolicy.new(users(:admin), task).review?
    assert TaskPolicy.new(users(:checker), task).review?
    assert_not TaskPolicy.new(users(:auditor), task).review?
  end
end
