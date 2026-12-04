require "test_helper"

class TasksControllerTest < ActionDispatch::IntegrationTest
  test "reject without comment redirects with alert and does not 422" do
    sign_in users(:checker)
    assert_no_difference("AuditLog.count") do
      patch reject_task_path(tasks(:create_review)), params: { task: { comment: "" } }
    end
    assert_response :redirect
    assert_redirected_to task_path(tasks(:create_review))
    assert_equal "Comment is required to reject a task.", flash[:alert]
    assert_equal "PENDING", tasks(:create_review).reload.status
  end

  test "maker cannot approve their own task" do
    sign_in users(:maker)
    patch approve_task_path(tasks(:create_review))
    assert_response :not_found
    assert_equal "PENDING", tasks(:create_review).reload.status
  end

  test "checker can approve another user's task" do
    sign_in users(:checker)
    assert_difference("AuditLog.where(action: 'task.approve').count") do
      patch approve_task_path(tasks(:create_review))
    end
    assert_redirected_to task_path(tasks(:create_review))
    assert_equal "APPROVED", tasks(:create_review).reload.status
    assert_equal "APPROVED", accounts(:owners_review).reload.status
  end

  test "auditor cannot approve" do
    sign_in users(:auditor)
    patch approve_task_path(tasks(:create_review))
    assert_response :redirect
    assert_equal "PENDING", tasks(:create_review).reload.status
  end

  test "account show offers approve to a checker" do
    sign_in users(:checker)
    get account_path(accounts(:owners_review))
    assert_response :success
    assert_select "form[action=?]", approve_task_path(tasks(:create_review))
  end

  test "account show does not offer approve to the maker" do
    sign_in users(:maker)
    get account_path(accounts(:owners_review))
    assert_response :success
    assert_select "form[action=?]", approve_task_path(tasks(:create_review)), count: 0
    assert_match(/cannot approve your own task/, response.body)
  end

  test "there is no create route for tasks" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/tasks", method: :post)
    end
  end
end
