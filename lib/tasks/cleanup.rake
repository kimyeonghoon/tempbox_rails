# cleanup.rake
#
# 역할: 만료된 파일을 자동으로 삭제하는 Rake Task
#
# 실행 방법:
#   rails cleanup:expired_uploads
#
# Cron 스케줄링 예시 (매시간 실행):
#   0 * * * * cd /app && rails cleanup:expired_uploads
#
# 또는 서버에서 직접 실행:
#   docker compose exec web rails cleanup:expired_uploads

# namespace: rake task를 그룹으로 묶음
# cleanup 네임스페이스 안에 여러 정리 작업을 둘 수 있음
namespace :cleanup do
  # desc: task 설명 (rails -T로 확인 가능)
  desc "만료된 업로드 삭제"

  # task: rake task 정의
  # expired_uploads: task 이름 (cleanup:expired_uploads로 실행)
  # :environment: Rails 환경 로드 (모델, DB 접근 가능)
  task expired_uploads: :environment do
    # 삭제한 업로드 개수 카운터
    deleted_count = 0

    # Upload.expired: 만료된 업로드만 조회하는 scope
    # - Upload 모델에 정의: scope :expired, -> { where('expires_at < ?', Time.current) }
    #
    # find_each: 메모리 효율적으로 레코드 순회
    # - all.each: 모든 레코드를 한 번에 메모리에 로드 (위험!)
    # - find_each: 1000개씩 나눠서 처리 (메모리 절약)
    # - 만료된 파일이 수천 개여도 안전하게 처리
    Upload.expired.find_each do |upload|
      # 로그 기록
      # - logger.info: 정보성 로그 (일반 동작)
      # - log/development.log 또는 log/production.log에 기록
      # - upload.download_id: 삭제할 업로드의 ID
      # - upload.expires_at: 만료 시간
      Rails.logger.info "만료된 업로드 삭제: #{upload.download_id} (만료: #{upload.expires_at})"

      # ActiveStorage 파일 삭제
      #
      # upload.files: has_many_attached로 연결된 파일들
      # purge: 파일과 메타데이터 모두 삭제
      # - 실제 파일 (storage/...)
      # - DB의 active_storage_blobs, active_storage_attachments 레코드
      #
      # purge vs purge_later:
      # - purge: 즉시 삭제 (동기)
      # - purge_later: 백그라운드 작업으로 삭제 (비동기, Sidekiq 필요)
      upload.files.purge

      # Upload 레코드 삭제
      #
      # destroy: DB에서 레코드 삭제
      # - uploads 테이블에서 해당 행 삭제
      # - 콜백 실행됨 (before_destroy 등)
      #
      # destroy vs delete:
      # - destroy: 콜백 실행O, 연관관계 정리O (권장)
      # - delete: 콜백 실행X, 연관관계 정리X (빠르지만 위험)
      upload.destroy

      # 카운터 증가
      deleted_count += 1
    end

    # 콘솔 출력 (터미널에 표시)
    # - puts: 표준 출력 (stdout)
    # - 사용자가 task 실행 시 결과를 볼 수 있음
    # - Cron에서 실행 시 로그 파일에 기록됨
    puts "#{deleted_count}개의 만료된 업로드를 삭제했습니다."

    # 로그 기록 (완료)
    Rails.logger.info "cleanup:expired_uploads 완료 - #{deleted_count}개 삭제"
  end
end
