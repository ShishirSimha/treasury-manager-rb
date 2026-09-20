require "test_helper"

class TaskPolicyTest < ActiveSupport::TestCase
  test "index and show are admin only" do
    assert TaskPolicy.new(users(:admin), tasks(:create_review)).index?
    assert TaskPolicy.new(users(:admin), tasks(:create_review)).show?
    assert_not TaskPolicy.new(users(:owner), tasks(:create_review)).index?
    assert_not TaskPolicy.new(users(:owner), tasks(:create_review)).show?
  end

  test "review is blocked for the maker even if they are an admin" do
    task = tasks(:create_review)
    task.update!(maker: users(:admin))
    assert_not TaskPolicy.new(users(:admin), task).review?
    assert TaskPolicy.new(users(:checker), task).review?
  end
end
