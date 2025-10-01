class UploadsController < ApplicationController
  before_action :require_login

  # 업로드 폼
  def new
    @upload = Upload.new
  end

  # 파일 업로드 처리
  def create
    @upload = Upload.new(upload_params)

    # 파일 첨부
    if params[:upload][:files].present?
      files = params[:upload][:files]

      # 파일 개수 검증
      if files.size > 20
        flash.now[:alert] = "파일은 최대 20개까지 업로드 가능합니다."
        render :new, status: :unprocessable_entity
        return
      end

      # 파일 용량 검증
      total_size = files.sum { |file| file.size }
      if total_size > 500.megabytes
        flash.now[:alert] = "전체 파일 용량은 500MB를 초과할 수 없습니다."
        render :new, status: :unprocessable_entity
        return
      end

      # 개별 파일 크기 검증
      oversized_files = files.select { |file| file.size > 100.megabytes }
      if oversized_files.any?
        flash.now[:alert] = "개별 파일은 100MB를 초과할 수 없습니다."
        render :new, status: :unprocessable_entity
        return
      end

      # Upload 모델에 파일 정보 설정
      @upload.file_count = files.size
      @upload.total_size = total_size
      @upload.files.attach(files)
    else
      flash.now[:alert] = "파일을 선택해주세요."
      render :new, status: :unprocessable_entity
      return
    end

    if @upload.save
      redirect_to download_path(@upload.download_id), notice: "파일이 업로드되었습니다."
    else
      flash.now[:alert] = @upload.errors.full_messages.join(", ")
      render :new, status: :unprocessable_entity
    end
  end

  private

  def upload_params
    params.require(:upload).permit(:expires_in)
  end
end
