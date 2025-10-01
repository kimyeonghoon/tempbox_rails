# DownloadsController
#
# 역할: 업로드된 파일 다운로드 기능 제공
# - 다운로드 페이지 표시 (파일 정보, 만료 시간 등)
# - ZIP 파일 생성 및 다운로드
#
# 접근: 로그인 불필요 (download_id만 있으면 누구나 접근 가능)
class DownloadsController < ApplicationController
  # rubyzip 라이브러리: ZIP 파일 생성용
  require 'zip'

  # 모든 액션 실행 전에 Upload 객체 조회
  before_action :find_upload

  # GET /:download_id
  # 다운로드 페이지 표시
  #
  # 뷰:
  # - app/views/downloads/show.html.erb (정상)
  # - app/views/downloads/expired.html.erb (만료 시)
  #
  # 인스턴스 변수:
  #   @upload - download_id로 조회한 Upload 객체
  def show
    # 만료 여부 확인
    if @upload.expired?
      # 만료된 경우: expired 뷰 렌더링
      # status: :gone => HTTP 410 (리소스가 영구적으로 사라짐)
      render :expired, status: :gone
      return
    end

    # 만료 안 됨: show 뷰 자동 렌더링
    # 파일 정보, 만료 시간, 다운로드 버튼 표시
  end

  # GET /:download_id/download
  # ZIP 파일 다운로드
  #
  # 동작:
  # 1. 만료 검증
  # 2. ZIP 파일 생성 (메모리 상에서)
  # 3. 브라우저로 파일 전송
  def download
    # 만료 검증
    if @upload.expired?
      redirect_to download_path(@upload.download_id), alert: "파일이 만료되었습니다."
      return
    end

    # ZIP 파일 생성 (generate_zip 메서드)
    # - 반환값: 바이너리 데이터 (문자열)
    # - 디스크에 저장 안 함 (메모리에서만 처리)
    zip_data = generate_zip(@upload)

    # send_data: 바이너리 데이터를 브라우저로 전송
    # - type: MIME 타입 (application/zip)
    # - filename: 다운로드 파일명 (ABC12.zip)
    # - disposition: 'attachment' => 브라우저가 파일 다운로드 실행
    #   ('inline'이면 브라우저에서 바로 열림)
    send_data zip_data,
              type: 'application/zip',
              filename: "#{@upload.download_id}.zip",
              disposition: 'attachment'
  end

  private

  # download_id로 Upload 조회
  #
  # before_action으로 모든 액션 실행 전에 자동 호출
  #
  # find_by!: 레코드 찾기 (없으면 예외 발생)
  # - find_by: 없으면 nil 반환
  # - find_by!: 없으면 ActiveRecord::RecordNotFound 예외
  #
  # rescue: 예외 처리
  # - ActiveRecord::RecordNotFound 발생 시 404 페이지 표시
  def find_upload
    # params[:download_id]: URL에서 추출한 ID (예: ABC12)
    # routes.rb: get '/:download_id' => download_id가 params에 저장됨
    @upload = Upload.find_by!(download_id: params[:download_id])
  rescue ActiveRecord::RecordNotFound
    # 404 페이지 렌더링
    # - file: 정적 HTML 파일 경로
    # - layout: false => 레이아웃 없이 HTML만 표시
    render file: "#{Rails.root}/public/404.html", status: :not_found, layout: false
  end

  # ZIP 파일 생성 (메모리 상에서)
  #
  # 파라미터:
  #   upload - Upload 객체 (files 첨부 포함)
  #
  # 반환값:
  #   ZIP 파일 데이터 (바이너리 문자열)
  #
  # Zip::OutputStream.write_buffer:
  # - 메모리 버퍼에 ZIP 파일 작성
  # - 디스크에 파일 생성하지 않음 (빠름)
  # - 블록 종료 후 .string으로 데이터 추출
  #
  # 예시:
  #   파일 3개 (a.txt, b.jpg, c.pdf)
  #   => 하나의 ZIP 파일로 압축
  def generate_zip(upload)
    Zip::OutputStream.write_buffer do |zip|
      # upload.files: ActiveStorage 첨부 파일들
      # - has_many_attached :files 연관관계
      upload.files.each do |file|
        # put_next_entry: ZIP 안에 새 파일 추가
        # - file.filename.to_s: 원본 파일명 (예: "report.pdf")
        zip.put_next_entry(file.filename.to_s)

        # write: 파일 내용 쓰기
        # - file.download: ActiveStorage에서 파일 다운로드 (바이너리)
        zip.write file.download
      end
    end.string  # 버퍼의 내용을 문자열로 반환
  end
end
