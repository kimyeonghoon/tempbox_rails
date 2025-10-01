require "test_helper"

class UploadsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # 테스트를 위해 로그인 상태 만들기
    ENV['ALLOWED_EMAILS'] = 'test@example.com'
    ENV['TELEGRAM_BOT_TOKEN'] = 'fake_token'
    ENV['TELEGRAM_CHAT_ID'] = 'fake_chat_id'

    # Telegram stub을 사용하여 인증 프로세스 완료
    TelegramService.stub(:send_auth_code, true) do
      post login_url, params: { email: 'test@example.com' }
      auth_code = session[:auth_code]
      post authenticate_url, params: { code: auth_code }
    end
  end

  test "should get new" do
    get new_upload_url
    assert_response :success
    assert_select "h1", "파일 업로드"
  end

  test "should redirect to login when not logged in" do
    delete logout_url
    get new_upload_url
    assert_redirected_to login_path
  end

  test "should create upload with valid files" do
    file = fixture_file_upload('test.txt', 'text/plain')

    assert_difference('Upload.count', 1) do
      post uploads_url, params: {
        upload: {
          files: [file],
          expires_in: 1
        }
      }
    end

    upload = Upload.last
    assert_equal 1, upload.file_count
    assert upload.files.attached?
    assert_redirected_to download_path(upload.download_id)
  end

  test "should reject when no files" do
    assert_no_difference('Upload.count') do
      post uploads_url, params: {
        upload: {
          expires_in: 1
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match /파일을 선택해주세요/, response.body
  end

  test "should reject when too many files" do
    files = 21.times.map { fixture_file_upload('test.txt', 'text/plain') }

    assert_no_difference('Upload.count') do
      post uploads_url, params: {
        upload: {
          files: files,
          expires_in: 1
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match /최대 20개/, response.body
  end
end
