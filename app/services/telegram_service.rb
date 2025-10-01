# TelegramService
#
# 역할: Telegram Bot API를 사용한 메시지 발송
# - 인증 코드를 Telegram으로 전송
#
# 필수 환경변수:
#   TELEGRAM_BOT_TOKEN - Telegram BotFather에서 발급받은 토큰
#   TELEGRAM_CHAT_ID - 메시지를 받을 채팅방 ID
#
# 사용 예시:
#   TelegramService.send_auth_code("user@test.com", "123456")
#   => true (성공) / false (실패)
class TelegramService
  # 인증 코드를 Telegram으로 발송
  #
  # 파라미터:
  #   email - 사용자 이메일
  #   code - 6자리 인증 코드
  #
  # 반환값:
  #   true - 발송 성공
  #   false - 발송 실패 (설정 안 됨 또는 네트워크 오류)
  #
  # self.메서드명: 클래스 메서드 (인스턴스 생성 없이 호출)
  # - TelegramService.send_auth_code(...)로 사용
  # - TelegramService.new.send_auth_code(...)가 아님
  def self.send_auth_code(email, code)
    # Telegram 설정 확인
    # - TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID가 있는지 확인
    # - 없으면 false 반환 (메시지 발송 안 함)
    return false unless telegram_configured?

    # 예외 처리 (begin-rescue-end)
    begin
      # Telegram Bot 클라이언트 생성
      # - telegram-bot-ruby gem 사용
      # - ENV['TELEGRAM_BOT_TOKEN']: BotFather에서 발급받은 토큰
      bot = Telegram::Bot::Client.new(ENV['TELEGRAM_BOT_TOKEN'])

      # 발송할 메시지 작성
      # - \n: 줄바꿈
      # - #{변수}: 문자열 보간 (변수 값 삽입)
      message = "🔐 TempBox 인증 코드\n\n이메일: #{email}\n인증 코드: #{code}\n\n유효시간: 10분"

      # Telegram API로 메시지 발송
      # - chat_id: 메시지를 받을 채팅방 ID
      # - text: 메시지 내용
      # - parse_mode: 'HTML' => HTML 태그 사용 가능 (현재는 미사용)
      bot.api.send_message(
        chat_id: ENV['TELEGRAM_CHAT_ID'],
        text: message,
        parse_mode: 'HTML'
      )

      # 로그 기록 (성공)
      # - Rails.logger: Rails의 로그 시스템
      # - info: 정보성 로그 (일반 동작)
      # - log/development.log 또는 log/production.log에 기록됨
      Rails.logger.info "Telegram 인증 코드 발송 성공: #{email}"

      # 성공 반환
      true

    # 예외 발생 시 (네트워크 오류, 잘못된 토큰 등)
    rescue => e
      # 로그 기록 (실패)
      # - error: 에러 레벨 로그
      # - e.message: 예외 메시지 (예: "Unauthorized", "Network error")
      Rails.logger.error "Telegram 메시지 발송 실패: #{e.message}"

      # 실패 반환
      false
    end
  end

  # Telegram 설정 여부 확인
  #
  # 반환값:
  #   true - 두 환경변수 모두 설정됨
  #   false - 하나라도 설정 안 됨
  #
  # present?:
  # - nil, 빈 문자열이 아니면 true
  # - ENV['KEY'].present? => KEY가 존재하고 비어있지 않음
  #
  # &&: 논리 AND 연산자
  # - 두 조건 모두 true여야 true 반환
  #
  # 왜 확인이 필요한가?
  # - 개발 환경에서 Telegram 설정 없이 실행 가능하도록
  # - 설정 안 되어 있으면 메시지 발송 시도 안 함 (에러 방지)
  def self.telegram_configured?
    ENV['TELEGRAM_BOT_TOKEN'].present? && ENV['TELEGRAM_CHAT_ID'].present?
  end
end
