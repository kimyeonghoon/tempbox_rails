class SessionsController < ApplicationController
  # 로그인 폼
  def new
  end

  # 로그인 처리 (이메일 화이트리스트 검증)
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

    # 세션 생성
    session[:user_email] = email
    redirect_to root_path, notice: "로그인되었습니다."
  end

  # 로그아웃
  def destroy
    session.delete(:user_email)
    redirect_to login_path, notice: "로그아웃되었습니다."
  end
end
