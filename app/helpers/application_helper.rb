module ApplicationHelper
  def format_money(money)
    return "—" if money.nil?

    money.format
  end

  def status_badge(status)
    colors = {
      "PENDING" => "bg-amber-500/15 text-amber-200 ring-amber-500/30",
      "UNDER_REVIEW" => "bg-amber-500/15 text-amber-200 ring-amber-500/30",
      "PENDING_DEACTIVATION" => "bg-orange-500/15 text-orange-200 ring-orange-500/30",
      "PENDING_BANK_CHANGE" => "bg-orange-500/15 text-orange-200 ring-orange-500/30",
      "APPROVED" => "bg-emerald-500/15 text-emerald-200 ring-emerald-500/30",
      "ACTIVE" => "bg-emerald-500/15 text-emerald-200 ring-emerald-500/30",
      "REJECTED" => "bg-rose-500/15 text-rose-200 ring-rose-500/30",
      "VOID" => "bg-slate-500/15 text-slate-300 ring-slate-500/30",
      "DEACTIVATED" => "bg-slate-500/15 text-slate-300 ring-slate-500/30"
    }
    css = colors.fetch(status.to_s, "bg-slate-500/15 text-slate-300 ring-slate-500/30")
    content_tag(:span, status.to_s.humanize.upcase, class: "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold ring-1 ring-inset #{css}")
  end

  def taskable_link(taskable)
    label, path = case taskable
    when Account
      [ "View account", account_path(taskable) ]
    when Transaction
      [ "View transaction", account_transaction_path(taskable.account, taskable) ]
    when Payment
      [ "View payment", payment_path(taskable) ]
    when Counterparty
      [ "View counterparty", counterparty_path(taskable) ]
    end
    return if path.blank?

    link_to label, path, class: "text-teal-300 hover:text-teal-200"
  end

  def pending_task_count
    @pending_task_count ||= Task.pending
      .joins("INNER JOIN users makers ON makers.id = tasks.maker_id")
      .where(makers: { organization_id: current_user.organization_id })
      .count
  end
end
