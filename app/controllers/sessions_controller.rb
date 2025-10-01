# SessionsController
#
# 역할: 사용자 인증 관련 기능 제공
# - 로그인 (2단계 인증: 이메일 입력 → Telegram 인증 코드 확인)
# - 로그아웃
#
# 인증 흐름:
#   1. 사용자가 이메일 입력 (new, create)
#   2. 이메일 화이트리스트 검증
#   3. Telegram으로 6자리 인증 코드 발송
#   4. 사용자가 인증 코드 입력 (verify, authenticate)
#   5. 코드 일치 시 로그인 완료
#
# 세션 저장 데이터:
#   - pending_email: 인증 대기 중인 이메일
#   - auth_code: Telegram으로 발송한 인증 코드
#   - auth_code_expires_at: 인증 코드 만료 시간 (Unix timestamp)
#   - user_email: 로그인 완료된 사용자 이메일
class SessionsController < ApplicationController
  # ============================================================
  # Public 액션 (라우팅과 연결됨)
  # ============================================================

  # GET /login
  # 로그인 폼 표시
  #
  # 뷰: app/views/sessions/new.html.erb
  # - 이메일 입력 폼
  # - 화이트리스트 안내
  def new
    # 뷰만 렌더링 (추가 로직 없음)
  end

  # POST /login
  # 이메일 제출 → Telegram 인증 코드 발송
  #
  # 파라미터:
  #   params[:email] - 사용자가 입력한 이메일
  #
  # 처리 과정:
  #   1. 이메일 정규화 (공백 제거, 소문자 변환)
  #   2. 빈 값 검증
  #   3. 화이트리스트 검증
  #   4. 6자리 랜덤 인증 코드 생성
  #   5. 세션에 저장 (10분 유효)
  #   6. Telegram으로 발송
  #   7. 인증 코드 입력 페이지로 리다이렉트
  def create
    # 이메일 정규화
    # &. (Safe Navigation Operator): nil이면 메서드 실행 안 함
    # strip: 앞뒤 공백 제거 ("  test@test.com  " => "test@test.com")
    # downcase: 소문자 변환 ("Test@TEST.com" => "test@test.com")
    #
    # 왜 정규화가 필요한가?
    # - 사용자 입력 실수 방지 (공백, 대소문자)
    # - 화이트리스트 비교 시 일관성 확보
    email = params[:email]&.strip&.downcase

    # 빈 값 검증
    # blank?: nil, 빈 문자열(""), 공백만 있는 문자열("  ") 모두 true
    if email.blank?
      # flash.now: 현재 요청에서만 유효한 플래시 메시지
      # (redirect 아니고 render이므로 .now 사용)
      flash.now[:alert] = "이메일을 입력해주세요."

      # render: 뷰 렌더링 (페이지 이동 안 함)
      # :new => app/views/sessions/new.html.erb
      # status: :unprocessable_entity => HTTP 422 상태 코드
      # (클라이언트 입력 오류를 나타내는 표준 코드)
      render :new, status: :unprocessable_entity

      # return: 메서드 종료 (아래 코드 실행 안 함)
      return
    end

    # 화이트리스트 검증
    # allowed_email?: ApplicationController에서 상속받은 메서드
    # .env의 ALLOWED_EMAILS 환경변수와 비교
    unless allowed_email?(email)
      flash.now[:alert] = "허용되지 않은 이메일입니다."
      render :new, status: :unprocessable_entity
      return
    end

    # 인증 코드 생성 (6자리 숫자)
    #
    # SecureRandom.random_number(범위):
    # - 암호학적으로 안전한 난수 생성
    # - 100000..999999: 100000부터 999999까지 (6자리 보장)
    # - to_s: 숫자를 문자열로 변환 (123456 => "123456")
    #
    # 왜 문자열로 변환하는가?
    # - 세션에 저장 시 문자열이 안전
    # - 비교 시 타입 일치 (params[:code]도 문자열)
    code = SecureRandom.random_number(100000..999999).to_s

    # 세션에 저장 (10분 유효)
    #
    # session: Rails의 세션 저장소 (암호화된 쿠키)
    # - 서버 메모리가 아니라 클라이언트 쿠키에 저장됨
    # - 암호화되어 있어 사용자가 직접 수정 불가
    #
    # pending_email: 인증 대기 중인 이메일
    session[:pending_email] = email

    # auth_code: Telegram으로 발송한 인증 코드
    session[:auth_code] = code

    # auth_code_expires_at: 만료 시간 (Unix timestamp)
    # 10.minutes.from_now: 현재 시각에서 10분 후
    # to_i: DateTime을 정수(초)로 변환
    # 예: 2025-10-01 12:30:00 => 1727756400
    #
    # 왜 to_i로 변환하는가?
    # - DateTime 객체를 세션에 저장하면 직렬화 문제 발생 가능
    # - 정수는 간단하고 안전하게 저장됨
    session[:auth_code_expires_at] = 10.minutes.from_now.to_i

    # Telegram으로 인증 코드 발송
    #
    # TelegramService.send_auth_code(이메일, 코드):
    # - app/services/telegram_service.rb의 클래스 메서드
    # - Telegram Bot API를 사용하여 메시지 발송
    # - 반환값: true(성공) / false(실패)
    #
    # if 문으로 성공/실패 분기 처리:
    if TelegramService.send_auth_code(email, code)
      # 성공: 인증 코드 입력 페이지로 이동
      # redirect_to: 다른 페이지로 리다이렉트 (HTTP 302)
      # verify_path: routes.rb의 get 'verify'
      # notice: flash[:notice]에 성공 메시지 저장
      redirect_to verify_path, notice: "인증 코드가 텔레그램으로 발송되었습니다."
    else
      # 실패: 에러 메시지 표시
      # Telegram 설정이 안 되어 있거나 네트워크 오류일 수 있음
      flash.now[:alert] = "Telegram 발송에 실패했습니다. 관리자에게 문의하세요."
      render :new, status: :unprocessable_entity
    end
  end

  # GET /verify
  # 인증 코드 입력 페이지
  #
  # 뷰: app/views/sessions/verify.html.erb
  # - 6자리 코드 입력 폼
  # - 이메일 확인 표시
  # - 10분 유효 안내
  #
  # 접근 조건:
  # - session[:pending_email]이 있어야 함
  # - 없으면 로그인 페이지로 리다이렉트
  def verify
    # 세션에 pending_email이 없으면 비정상 접근
    # (이메일 입력 단계를 건너뛰고 직접 URL 입력한 경우)
    unless session[:pending_email]
      redirect_to login_path, alert: "먼저 이메일을 입력해주세요."
    end

    # pending_email이 있으면 뷰 렌더링
  end

  # POST /authenticate
  # 인증 코드 확인 → 로그인 완료
  #
  # 파라미터:
  #   params[:code] - 사용자가 입력한 인증 코드
  #
  # 검증 항목:
  #   1. 세션에 pending_email 존재 여부
  #   2. 인증 코드 만료 시간 확인
  #   3. 입력한 코드와 세션의 코드 일치 여부
  def authenticate
    # 세션에서 데이터 가져오기
    email = session[:pending_email]
    code = params[:code]&.strip  # 입력값 공백 제거
    expires_at = session[:auth_code_expires_at]

    # 세션 검증: email이 없으면 세션 만료
    # (브라우저 재시작, 세션 타임아웃 등)
    if email.blank?
      redirect_to login_path, alert: "세션이 만료되었습니다. 다시 시도해주세요."
      return
    end

    # 만료 시간 검증
    #
    # Time.current: Rails의 현재 시각 (타임존 고려)
    # to_i: Unix timestamp로 변환
    # expires_at.to_i: 세션에 저장된 만료 시간 (정수)
    #
    # 비교 예시:
    #   현재: 1727756500 (12:35:00)
    #   만료: 1727756400 (12:30:00)
    #   => 현재 > 만료 => true (만료됨)
    if Time.current.to_i > expires_at.to_i
      # 인증 관련 세션 데이터 삭제
      clear_auth_session
      redirect_to login_path, alert: "인증 코드가 만료되었습니다. 다시 시도해주세요."
      return
    end

    # 인증 코드 일치 여부 확인
    #
    # == (동등 비교):
    # - 문자열 비교: "123456" == "123456"
    # - 대소문자 구분 (숫자라서 상관없지만)
    if code == session[:auth_code]
      # ✅ 인증 성공!

      # 로그인 완료: user_email 세션에 저장
      # ApplicationController의 current_user가 이 값을 사용
      session[:user_email] = email

      # 인증 관련 임시 데이터 삭제
      # pending_email, auth_code, auth_code_expires_at
      clear_auth_session

      # 루트 페이지로 이동 (업로드 페이지)
      redirect_to root_path, notice: "로그인되었습니다."
    else
      # ❌ 인증 실패: 코드 불일치

      # 에러 메시지 표시하고 다시 입력 받음
      flash.now[:alert] = "인증 코드가 일치하지 않습니다."
      render :verify, status: :unprocessable_entity
    end
  end

  # DELETE /logout
  # 로그아웃
  #
  # 동작:
  #   1. 세션에서 user_email 삭제
  #   2. 로그인 페이지로 리다이렉트
  def destroy
    # 세션에서 user_email 삭제
    # delete vs clear:
    # - delete: 특정 키만 삭제
    # - clear: 세션 전체 삭제 (CSRF 토큰 등도 삭제되므로 위험)
    session.delete(:user_email)

    # 로그인 페이지로 리다이렉트
    redirect_to login_path, notice: "로그아웃되었습니다."
  end

  # ============================================================
  # Private 메서드 (내부에서만 사용)
  # ============================================================

  private

  # 인증 관련 세션 데이터 삭제
  #
  # 삭제할 데이터:
  #   - pending_email: 인증 대기 중인 이메일
  #   - auth_code: 인증 코드
  #   - auth_code_expires_at: 만료 시간
  #
  # 언제 호출되는가?
  #   - 인증 성공 후 (authenticate)
  #   - 인증 코드 만료 시 (authenticate)
  #
  # 왜 필요한가?
  #   - 보안: 사용된 인증 코드는 즉시 삭제
  #   - 재사용 방지: 같은 코드로 여러 번 로그인 불가
  #   - 세션 정리: 불필요한 데이터 제거
  def clear_auth_session
    session.delete(:pending_email)
    session.delete(:auth_code)
    session.delete(:auth_code_expires_at)
  end
end
