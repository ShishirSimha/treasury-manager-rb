class AuditLogPolicy < ApplicationPolicy
  def index?
    user.admin? || user.auditor?
  end

  def show?
    index? && in_org?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user.admin? || user.auditor?

      scope.where(organization_id: user.organization_id)
    end
  end
end
