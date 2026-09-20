class TransactionPolicy < ApplicationPolicy
  def index?
    owner?
  end

  def show?
    owner?
  end

  def create?
    owner?
  end

  def update?
    owner? && record.active?
  end

  def void?
    owner? && record.active?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.joins(:account).where(accounts: { user_id: user.id })
    end
  end

  private

  def owner?
    record.account.user_id == user.id
  end
end
