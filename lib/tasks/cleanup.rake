namespace :cleanup do
  desc "만료된 업로드 삭제"
  task expired_uploads: :environment do
    deleted_count = 0
    
    Upload.expired.find_each do |upload|
      Rails.logger.info "만료된 업로드 삭제: #{upload.download_id} (만료: #{upload.expires_at})"
      
      # ActiveStorage 파일 삭제
      upload.files.purge
      
      # Upload 레코드 삭제
      upload.destroy
      
      deleted_count += 1
    end
    
    puts "#{deleted_count}개의 만료된 업로드를 삭제했습니다."
    Rails.logger.info "cleanup:expired_uploads 완료 - #{deleted_count}개 삭제"
  end
end
