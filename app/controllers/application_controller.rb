class ApplicationController < ActionController::Base
  include Pundit::Authorization

  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :authenticate_user!

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  def after_sign_in_path_for(_resource)
    accounts_path
  end

  private

  def user_not_authorized
    redirect_to(request.referer.presence || root_path, alert: "You are not authorized to perform this action.")
  end
end
