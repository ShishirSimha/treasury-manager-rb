require "test_helper"

class AuditLogPolicyTest < ActiveSupport::TestCase
  test "index is admin and auditor only" do
    assert AuditLogPolicy.new(users(:admin), AuditLog).index?
    assert AuditLogPolicy.new(users(:auditor), AuditLog).index?
    assert_not AuditLogPolicy.new(users(:maker), AuditLog).index?
    assert_not AuditLogPolicy.new(users(:checker), AuditLog).index?
  end
end
