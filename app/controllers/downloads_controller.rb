class DownloadsController < ApplicationController
  require 'zip'

  before_action :find_upload

  # 다운로드 페이지 (파일 정보 표시)
  def show
    if @upload.expired?
      render :expired, status: :gone
      return
    end
  end

  # ZIP 파일 다운로드
  def download
    if @upload.expired?
      redirect_to download_path(@upload.download_id), alert: "파일이 만료되었습니다."
      return
    end

    # ZIP 파일 생성 및 전송
    zip_data = generate_zip(@upload)

    send_data zip_data,
              type: 'application/zip',
              filename: "#{@upload.download_id}.zip",
              disposition: 'attachment'
  end

  private

  def find_upload
    @upload = Upload.find_by!(download_id: params[:download_id])
  rescue ActiveRecord::RecordNotFound
    render file: "#{Rails.root}/public/404.html", status: :not_found, layout: false
  end

  # ZIP 파일 생성
  def generate_zip(upload)
    Zip::OutputStream.write_buffer do |zip|
      upload.files.each do |file|
        zip.put_next_entry(file.filename.to_s)
        zip.write file.download
      end
    end.string
  end
end
