require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "should get login page" do
    get login_url
    assert_response :success
    assert_select "h1", "🔐 로그인"
  end

  test "should login with allowed email" do
    # ALLOWED_EMAILS 환경변수 설정
    ENV['ALLOWED_EMAILS'] = 'test@example.com,admin@example.com'

    post login_url, params: { email: 'test@example.com' }
    assert_redirected_to root_path
    assert_equal 'test@example.com', session[:user_email]
  end

  test "should reject non-whitelisted email" do
    ENV['ALLOWED_EMAILS'] = 'test@example.com'

    post login_url, params: { email: 'notallowed@example.com' }
    assert_response :unprocessable_entity
    assert_match /허용되지 않은/, response.body
    assert_nil session[:user_email]
  end

  test "should reject blank email" do
    post login_url, params: { email: '' }
    assert_response :unprocessable_entity
    assert_match /이메일을 입력/, response.body
  end

  test "should logout" do
    # 로그인
    post login_url, params: { email: 'test@example.com' }

    # 로그아웃
    delete logout_url
    assert_redirected_to login_path
    assert_nil session[:user_email]
  end

  test "should allow all emails when whitelist is empty" do
    ENV['ALLOWED_EMAILS'] = ''

    post login_url, params: { email: 'anyone@example.com' }
    assert_redirected_to root_path
    assert_equal 'anyone@example.com', session[:user_email]
  end
end
