class CounterpartyPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    in_org?
  end

  def create?
    user.maker? || user.admin?
  end

  def update?
    in_org? && (user.maker? || user.admin?) && record.status != "REJECTED"
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(organization_id: user.organization_id)
    end
  end
end
