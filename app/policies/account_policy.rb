class AccountPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    owner? || user.admin?
  end

  def update?
    owner?
  end

  def destroy?
    owner?
  end

  def deactivate?
    owner? && record.status == "APPROVED"
  end

  def adjust_balance?
    user.admin? && record.status == "APPROVED"
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user.admin? ? scope.all : scope.where(user: user)
    end
  end

  private

  def owner?
    record.user_id == user.id
  end
end
