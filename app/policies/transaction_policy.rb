class TransactionPolicy < ApplicationPolicy
  def index?
    in_org?
  end

  def show?
    in_org?
  end

  def create?
    in_org? && (user.maker? || user.admin?)
  end

  def update?
    in_org? && (user.maker? || user.admin?) && record.active?
  end

  def void?
    in_org? && (user.maker? || user.admin?) && record.active?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.joins(:account).where(accounts: { organization_id: user.organization_id })
    end
  end
end
