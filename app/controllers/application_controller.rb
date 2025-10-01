# ApplicationController
#
# 역할: 모든 컨트롤러의 부모 클래스
# - 공통으로 사용되는 인증 관련 메서드 제공
# - 모든 컨트롤러에서 사용 가능한 헬퍼 메서드 정의
#
# 상속 구조:
#   ApplicationController (부모)
#   ├─ UploadsController (자식)
#   ├─ DownloadsController (자식)
#   └─ SessionsController (자식)
class ApplicationController < ActionController::Base
  # ============================================================
  # 헬퍼 메서드 등록
  # ============================================================

  # helper_method: 컨트롤러 메서드를 뷰(View)에서도 사용 가능하게 만듦
  #
  # 왜 필요한가?
  # - 컨트롤러 메서드는 기본적으로 뷰에서 사용 불가
  # - 뷰에서도 로그인 상태를 확인해야 하므로 helper_method로 등록
  #
  # 사용 예시 (뷰에서):
  #   <% if logged_in? %>
  #     <%= current_user %>님 환영합니다
  #   <% end %>
  helper_method :current_user, :logged_in?

  # ============================================================
  # Private 메서드 (컨트롤러 내부에서만 사용)
  # ============================================================

  private

  # 현재 로그인한 사용자의 이메일 반환
  #
  # 동작 원리:
  # 1. 세션에 user_email이 있는지 확인
  # 2. 있으면 @current_user 인스턴스 변수에 저장 (캐싱)
  # 3. 없으면 nil 반환
  #
  # ||= (Memoization 패턴):
  # - @current_user가 nil이면 세션에서 가져옴
  # - @current_user가 이미 있으면 그대로 반환 (DB 조회 안 함)
  # - 같은 요청에서 여러 번 호출해도 세션을 한 번만 조회
  #
  # 사용 예시:
  #   current_user  # => "user@example.com" 또는 nil
  def current_user
    # @current_user가 nil이면 session[:user_email]을 저장
    # @current_user가 이미 있으면 그대로 반환
    @current_user ||= session[:user_email] if session[:user_email]
  end

  # 로그인 여부 확인
  #
  # 반환값:
  # - true: 로그인 상태
  # - false: 비로그인 상태
  #
  # !! (Double Bang) 연산자:
  # - nil 또는 false => false
  # - 그 외 모든 값 => true
  # - 예: !!"test@example.com" => true
  # - 예: !!nil => false
  #
  # 왜 !!를 사용하는가?
  # - current_user는 "user@example.com" 문자열 또는 nil
  # - if 문에서는 문자열도 true로 인식되지만, 명시적으로 boolean 반환
  # - 뷰에서 <%= logged_in? %> 했을 때 true/false 표시
  #
  # 사용 예시:
  #   if logged_in?
  #     # 로그인 상태일 때 실행
  #   end
  def logged_in?
    !!current_user
  end

  # 로그인 필수 체크 (before_action에서 사용)
  #
  # 사용법:
  #   class UploadsController < ApplicationController
  #     before_action :require_login  # 모든 액션 실행 전에 로그인 체크
  #   end
  #
  # 동작:
  # - 로그인 안 되어 있으면 로그인 페이지로 리다이렉트
  # - alert 메시지를 flash에 저장 (뷰에서 표시됨)
  #
  # unless vs if:
  # - unless logged_in? == if !logged_in?
  # - 부정 조건을 더 읽기 쉽게 표현
  def require_login
    unless logged_in?
      # redirect_to: 다른 페이지로 이동
      # login_path: routes.rb에 정의된 경로 (get 'login')
      # alert: flash[:alert]에 메시지 저장
      redirect_to login_path, alert: "로그인이 필요합니다."
    end
  end

  # 이메일 화이트리스트 검증
  #
  # 파라미터:
  #   email - 검증할 이메일 주소 (문자열)
  #
  # 반환값:
  #   true - 허용된 이메일
  #   false - 허용되지 않은 이메일
  #
  # 동작 원리:
  # 1. 환경변수 ALLOWED_EMAILS에서 허용 목록 읽기
  #    예: ALLOWED_EMAILS="user1@test.com,user2@test.com"
  # 2. 콤마로 분리하여 배열로 변환
  # 3. 공백 제거 (strip)
  # 4. 이메일이 목록에 있는지 확인
  #
  # ENV.fetch vs ENV[]:
  # - ENV.fetch('KEY', 기본값): 키가 없으면 기본값 반환
  # - ENV['KEY']: 키가 없으면 nil 반환
  #
  # 사용 예시:
  #   allowed_email?("user@test.com")  # => true/false
  def allowed_email?(email)
    # 환경변수에서 허용된 이메일 목록 가져오기
    # 없으면 빈 문자열('')이 기본값
    # split(','): "a,b,c" => ["a", "b", "c"]
    # map(&:strip): 각 요소의 공백 제거 ["  a  ", "b"] => ["a", "b"]
    allowed_emails = ENV.fetch('ALLOWED_EMAILS', '').split(',').map(&:strip)

    # 화이트리스트가 비어있으면 모든 이메일 허용 (개발 환경용)
    return true if allowed_emails.empty?

    # 입력된 이메일이 허용 목록에 포함되어 있는지 확인
    # include?: 배열에 특정 요소가 있는지 확인
    allowed_emails.include?(email)
  end
end
