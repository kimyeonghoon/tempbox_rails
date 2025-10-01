# Upload 모델 테스트
#
# 역할: Upload 모델의 기능이 올바르게 동작하는지 검증
#
# 실행 방법:
#   rails test test/models/upload_test.rb
#
# 테스트 프레임워크: Minitest (Rails 기본)
# - RSpec 대신 Minitest 사용
# - assert_* 메서드로 검증
require "test_helper"

# ActiveSupport::TestCase: Rails 모델 테스트의 부모 클래스
class UploadTest < ActiveSupport::TestCase
  # test "설명": 하나의 테스트 케이스 정의
  # - "설명"은 한글로 작성 가능
  # - 실행 시 "5자리 download_id 자동 생성" 이름으로 표시됨
  test "5자리 download_id 자동 생성" do
    # Upload.create!: DB에 레코드 생성
    # - create: 실패 시 false 반환
    # - create!: 실패 시 예외 발생 (테스트 실패)
    #
    # 필수 속성:
    # - expires_in: 보관 기간 (시간)
    # - file_count: 파일 개수
    # - total_size: 전체 용량
    upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    # assert_not_nil: nil이 아닌지 확인
    # - download_id가 자동 생성되었는지 검증
    assert_not_nil upload.download_id

    # assert_equal: 두 값이 같은지 확인
    # - 5자리 길이인지 검증
    assert_equal 5, upload.download_id.length

    # assert_match: 정규표현식 매칭 확인
    # - /^[A-Z0-9]{5}$/: 시작(^)부터 끝($)까지 대문자+숫자 5자리
    # - 예: "ABC12" => 통과, "abc12" => 실패
    assert_match /^[A-Z0-9]{5}$/, upload.download_id
  end

  # download_id 중복 방지 테스트
  test "download_id 중복 방지" do
    # 첫 번째 업로드 생성
    upload1 = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    # 두 번째 업로드 생성
    upload2 = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    # assert_not_equal: 두 값이 다른지 확인
    # - download_id가 중복되지 않는지 검증
    # - Upload 모델의 generate_download_id가 중복 체크하는지 확인
    assert_not_equal upload1.download_id, upload2.download_id
  end

  test "expires_in으로 expires_at 자동 설정" do
    upload = Upload.create!(
      expires_in: 3,  # 3시간
      file_count: 1,
      total_size: 1.megabyte
    )

    # assert: 조건이 true인지 확인
    # - expires_at이 현재보다 미래인지 검증
    assert upload.expires_at > Time.current

    # assert: expires_at이 약 3시간 후인지 검증
    # - (expires_at - Time.current): 남은 시간 (초)
    # - 2.5시간 이상, 3.5시간 미만이면 통과
    assert (upload.expires_at - Time.current) > 2.5.hours
    assert (upload.expires_at - Time.current) < 3.5.hours
  end

  test "expired? 메서드" do
    # 아직 유효한 업로드
    active_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    # assert_not: 조건이 false인지 확인
    # - expired?가 false를 반환하는지 검증
    assert_not active_upload.expired?

    # 이미 만료된 업로드 (과거 시간으로 설정)
    expired_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )
    # update_column: 콜백 없이 DB 직접 수정
    # - 테스트에서 과거 시간 설정 시 사용
    expired_upload.update_column(:expires_at, 1.hour.ago)

    # assert: 조건이 true인지 확인
    # - expired?가 true를 반환하는지 검증
    assert expired_upload.expired?
  end

  test "time_remaining 계산" do
    upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    # 남은 시간이 0보다 큰지 확인
    assert upload.time_remaining > 0

    # 약 1시간 정도인지 확인 (오차 범위)
    # - 3000초(50분) 이상, 4000초(66분) 미만
    assert upload.time_remaining > 3000
    assert upload.time_remaining < 4000
  end

  test "expired scope" do
    # 유효한 업로드
    active = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)

    # 만료된 업로드
    expired = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)
    expired.update_column(:expires_at, 1.hour.ago)

    # Upload.expired: 만료된 것만 조회
    # - include?: 배열에 특정 요소가 있는지 확인
    assert_includes Upload.expired, expired
    assert_not_includes Upload.expired, active
  end

  test "active scope" do
    active = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)
    expired = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)
    expired.update_column(:expires_at, 1.hour.ago)

    # Upload.active: 유효한 것만 조회
    assert_includes Upload.active, active
    assert_not_includes Upload.active, expired
  end

  test "file_count 검증" do
    # file_count가 0 이하면 실패
    upload = Upload.new(
      expires_in: 1,
      file_count: 0,  # 잘못된 값
      total_size: 1.megabyte
    )

    # assert_not: 조건이 false인지 확인
    # - save가 실패하는지 검증 (유효성 검증 실패)
    assert_not upload.save

    # 21개면 실패 (최대 20개)
    upload.file_count = 21
    assert_not upload.save
  end

  test "total_size 검증" do
    # 501MB이면 실패 (최대 500MB)
    upload = Upload.new(
      expires_in: 1,
      file_count: 1,
      total_size: 501.megabytes  # 잘못된 값
    )

    assert_not upload.save
  end
end
