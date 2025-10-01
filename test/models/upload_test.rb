require "test_helper"

class UploadTest < ActiveSupport::TestCase
  test "5자리 download_id 자동 생성" do
    upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    assert_not_nil upload.download_id
    assert_equal 5, upload.download_id.length
    assert_match /^[A-Z0-9]{5}$/, upload.download_id
  end

  test "download_id 중복 방지" do
    upload1 = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    upload2 = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    assert_not_equal upload1.download_id, upload2.download_id
  end

  test "파일 개수 검증 - 최대 20개" do
    upload = Upload.new(
      expires_at: 1.hour.from_now,
      file_count: 21,
      total_size: 1.megabyte
    )

    assert_not upload.valid?
    assert_includes upload.errors[:file_count], "must be less than or equal to 20"
  end

  test "파일 용량 검증 - 최대 500MB" do
    upload = Upload.new(
      expires_at: 1.hour.from_now,
      file_count: 1,
      total_size: 501.megabytes
    )

    assert_not upload.valid?
    assert_includes upload.errors[:total_size], "must be less than or equal to 524288000"
  end

  test "만료 여부 확인" do
    expired_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )
    expired_upload.update_column(:expires_at, 1.hour.ago)

    active_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    assert expired_upload.expired?
    assert_not active_upload.expired?
  end

  test "expired scope" do
    expired_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )
    expired_upload.update_column(:expires_at, 1.hour.ago)

    active_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    assert_includes Upload.expired, expired_upload
    assert_not_includes Upload.expired, active_upload
  end

  test "남은 시간 계산" do
    upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )

    assert_operator upload.time_remaining, :>, 3500 # 약 1시간 (3600초)
    assert_operator upload.time_remaining, :<, 3700
  end

  test "만료된 파일은 남은 시간 0" do
    upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 1.megabyte
    )
    upload.update_column(:expires_at, 1.hour.ago)

    assert_equal 0, upload.time_remaining
  end
end
