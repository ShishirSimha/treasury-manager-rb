require "test_helper"

class AuditLogsControllerTest < ActionDispatch::IntegrationTest
  test "auditor sees only this organization's log" do
    AuditLog.record!(organization: organizations(:acme), actor: users(:admin), action: "account.create", auditable: accounts(:owners_checking))
    AuditLog.record!(organization: organizations(:other_co), action: "secret.other", auditable: accounts(:other_checking))

    sign_in users(:auditor)
    get audit_logs_path

    assert_response :success
    assert_match "account.create", response.body
    assert_no_match "secret.other", response.body
  end

  test "maker cannot read the audit log" do
    sign_in users(:maker)
    get audit_logs_path
    assert_redirected_to root_path
  end
end
