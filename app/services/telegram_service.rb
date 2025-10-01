class TelegramService
  def self.send_auth_code(email, code)
    return false unless telegram_configured?

    begin
      bot = Telegram::Bot::Client.new(ENV['TELEGRAM_BOT_TOKEN'])
      message = "🔐 TempBox 인증 코드\n\n이메일: #{email}\n인증 코드: #{code}\n\n유효시간: 10분"

      bot.api.send_message(
        chat_id: ENV['TELEGRAM_CHAT_ID'],
        text: message,
        parse_mode: 'HTML'
      )

      Rails.logger.info "Telegram 인증 코드 발송 성공: #{email}"
      true
    rescue => e
      Rails.logger.error "Telegram 메시지 발송 실패: #{e.message}"
      false
    end
  end

  def self.telegram_configured?
    ENV['TELEGRAM_BOT_TOKEN'].present? && ENV['TELEGRAM_CHAT_ID'].present?
  end
end
