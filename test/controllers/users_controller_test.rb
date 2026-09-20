require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "non-admin cannot list users" do
    sign_in users(:owner)
    get users_path
    assert_redirected_to root_path
  end

  test "admin can create a user" do
    sign_in users(:admin)
    assert_difference("User.count") do
      post users_path, params: { user: { email: "new@example.com", password: "password123", password_confirmation: "password123", admin: false } }
    end
    assert_redirected_to user_path(User.find_by!(email: "new@example.com"))
  end

  test "non-admin cannot grant themselves admin" do
    sign_in users(:owner)
    patch user_path(users(:owner)), params: { user: { admin: true, email: users(:owner).email } }
    assert_not users(:owner).reload.admin?
  end

  test "blank password on update does not change the password" do
    sign_in users(:owner)
    original = users(:owner).encrypted_password
    patch user_path(users(:owner)), params: { user: { email: "owner@example.com", password: "", password_confirmation: "" } }
    assert_equal original, users(:owner).reload.encrypted_password
  end
end
