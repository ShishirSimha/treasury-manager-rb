require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "non-admin cannot list users" do
    sign_in users(:maker)
    get users_path
    assert_redirected_to root_path
  end

  test "admin can create a user" do
    sign_in users(:admin)
    assert_difference("User.count") do
      post users_path, params: { user: { email: "new@example.com", password: "password123", password_confirmation: "password123", role: "maker" } }
    end
    created = User.find_by!(email: "new@example.com")
    assert_equal organizations(:acme), created.organization
    assert_equal "maker", created.role
    assert_redirected_to user_path(created)
    log = AuditLog.order(:id).last
    assert_equal "user.create", log.action
    assert_equal created, log.auditable
    assert_equal "127.0.0.1", log.ip
  end

  test "maker cannot grant themselves admin" do
    sign_in users(:maker)
    patch user_path(users(:maker)), params: { user: { role: "admin", email: users(:maker).email } }
    assert_equal "maker", users(:maker).reload.role
  end

  test "blank password on update does not change the password" do
    sign_in users(:maker)
    original = users(:maker).encrypted_password
    patch user_path(users(:maker)), params: { user: { email: "maker@example.com", password: "", password_confirmation: "" } }
    assert_equal original, users(:maker).reload.encrypted_password
  end
end
