require "test_helper"

class TasksControllerTest < ActionDispatch::IntegrationTest
  test "reject without comment redirects with alert and does not 422" do
    sign_in users(:admin)
    patch reject_task_path(tasks(:create_review)), params: { task: { comment: "" } }
    assert_response :redirect
    assert_redirected_to task_path(tasks(:create_review))
    assert_equal "Comment is required to reject a task.", flash[:alert]
    assert_equal "PENDING", tasks(:create_review).reload.status
  end

  test "maker cannot approve their own task" do
    task = tasks(:create_review)
    task.update!(maker: users(:admin))
    sign_in users(:admin)
    patch approve_task_path(task)
    assert_redirected_to root_path
    assert_equal "PENDING", task.reload.status
  end

  test "there is no create route for tasks" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/tasks", method: :post)
    end
  end
end
