class CashPositionPolicy < ApplicationPolicy
  def show?
    user.present?
  end
end
