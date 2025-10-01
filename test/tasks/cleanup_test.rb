require "test_helper"
require "rake"

class CleanupTaskTest < ActiveSupport::TestCase
  setup do
    # Rake 태스크 로드
    Rails.application.load_tasks if Rake::Task.tasks.empty?

    # 테스트 데이터 생성
    @expired_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 100
    )
    @expired_upload.update_column(:expires_at, 1.hour.ago)

    @active_upload = Upload.create!(
      expires_in: 1,
      file_count: 1,
      total_size: 100
    )
  end

  test "cleanup:expired_uploads deletes expired uploads" do
    assert_difference('Upload.count', -1) do
      Rake::Task['cleanup:expired_uploads'].execute
    end

    assert_not Upload.exists?(@expired_upload.id)
    assert Upload.exists?(@active_upload.id)
  end

  teardown do
    # 다음 테스트를 위해 태스크 재활성화
    Rake::Task['cleanup:expired_uploads'].reenable
  end
end
