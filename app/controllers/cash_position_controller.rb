class CashPositionController < ApplicationController
  def show
    authorize :cash_position, :show?
    @accounts = policy_scope(Account).order(:name)
    @totals = @accounts.group_by(&:currency).transform_values do |rows|
      currency = rows.first.currency
      rows.sum(Money.from_amount(0, currency), &:current_balance)
    end
    @pending_payments_count = policy_scope(Payment).where(status: "PENDING").count
    @pending_tasks_count = helpers.pending_task_count
  end
end
