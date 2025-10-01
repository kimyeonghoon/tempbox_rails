class ApplicationController < ActionController::Base
  helper_method :current_user, :logged_in?

  private

  def current_user
    @current_user ||= session[:user_email] if session[:user_email]
  end

  def logged_in?
    !!current_user
  end

  def require_login
    unless logged_in?
      redirect_to login_path, alert: "로그인이 필요합니다."
    end
  end

  def allowed_email?(email)
    allowed_emails = ENV.fetch('ALLOWED_EMAILS', '').split(',').map(&:strip)
    return true if allowed_emails.empty? # 화이트리스트가 없으면 모두 허용
    allowed_emails.include?(email)
  end
end
