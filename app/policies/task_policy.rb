class TaskPolicy < ApplicationPolicy
  def index?
    user.can_review_tasks? || user.auditor?
  end

  def show?
    index?
  end

  def review?
    user.can_review_tasks? && record.maker_id != user.id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user.can_review_tasks? || user.auditor?

      scope.joins("INNER JOIN users makers ON makers.id = tasks.maker_id")
           .where(makers: { organization_id: user.organization_id })
    end
  end
end
