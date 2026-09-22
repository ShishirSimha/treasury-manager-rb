class AccountPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    user.maker? || user.admin?
  end

  def show?
    in_org?
  end

  def update?
    in_org? && (user.maker? || user.admin?)
  end

  def destroy?
    in_org? && (user.maker? || user.admin?)
  end

  def deactivate?
    in_org? && (user.maker? || user.admin?) && record.status == "APPROVED"
  end

  def adjust_balance?
    in_org? && user.admin? && record.status == "APPROVED"
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(organization_id: user.organization_id)
    end
  end
end
