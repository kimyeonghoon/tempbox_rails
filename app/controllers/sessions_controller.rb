class SessionsController < ApplicationController
  # 로그인 폼
  def new
  end

  # 이메일 제출 → 인증 코드 발송
  def create
    email = params[:email]&.strip&.downcase

    if email.blank?
      flash.now[:alert] = "이메일을 입력해주세요."
      render :new, status: :unprocessable_entity
      return
    end

    unless allowed_email?(email)
      flash.now[:alert] = "허용되지 않은 이메일입니다."
      render :new, status: :unprocessable_entity
      return
    end

    # 인증 코드 생성 (6자리 숫자)
    code = SecureRandom.random_number(100000..999999).to_s

    # 세션에 저장 (10분 유효)
    session[:pending_email] = email
    session[:auth_code] = code
    session[:auth_code_expires_at] = 10.minutes.from_now.to_i

    # Telegram으로 발송
    if TelegramService.send_auth_code(email, code)
      redirect_to verify_path, notice: "인증 코드가 텔레그램으로 발송되었습니다."
    else
      flash.now[:alert] = "Telegram 발송에 실패했습니다. 관리자에게 문의하세요."
      render :new, status: :unprocessable_entity
    end
  end

  # 인증 코드 입력 페이지
  def verify
    unless session[:pending_email]
      redirect_to login_path, alert: "먼저 이메일을 입력해주세요."
    end
  end

  # 인증 코드 확인
  def authenticate
    email = session[:pending_email]
    code = params[:code]&.strip
    expires_at = session[:auth_code_expires_at]

    if email.blank?
      redirect_to login_path, alert: "세션이 만료되었습니다. 다시 시도해주세요."
      return
    end

    if Time.current.to_i > expires_at.to_i
      clear_auth_session
      redirect_to login_path, alert: "인증 코드가 만료되었습니다. 다시 시도해주세요."
      return
    end

    if code == session[:auth_code]
      # 인증 성공
      session[:user_email] = email
      clear_auth_session
      redirect_to root_path, notice: "로그인되었습니다."
    else
      flash.now[:alert] = "인증 코드가 일치하지 않습니다."
      render :verify, status: :unprocessable_entity
    end
  end

  # 로그아웃
  def destroy
    session.delete(:user_email)
    redirect_to login_path, notice: "로그아웃되었습니다."
  end

  private

  def clear_auth_session
    session.delete(:pending_email)
    session.delete(:auth_code)
    session.delete(:auth_code_expires_at)
  end
end
