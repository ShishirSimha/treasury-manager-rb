class AuditLogsController < ApplicationController
  def index
    authorize AuditLog
    @audit_logs = policy_scope(AuditLog).includes(:actor).order(created_at: :desc).page(params[:page]).per(20)
  end
end
