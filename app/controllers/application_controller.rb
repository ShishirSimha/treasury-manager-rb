class ApplicationController < ActionController::Base
  include Pundit::Authorization

  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :authenticate_user!

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  def after_sign_in_path_for(_resource)
    cash_position_path
  end

  private

  def audit!(action, auditable, changeset = {})
    AuditLog.record!(
      organization: current_user.organization,
      actor: current_user,
      action: action,
      auditable: auditable,
      changeset: changeset,
      ip: request.remote_ip
    )
  end

  def user_not_authorized
    redirect_to(request.referer.presence || root_path, alert: "You are not authorized to perform this action.")
  end
end
