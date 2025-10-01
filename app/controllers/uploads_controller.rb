# UploadsController
#
# 역할: 파일 업로드 관련 기능 제공
# - 업로드 폼 표시
# - 파일 업로드 처리 및 검증
#
# 검증 항목:
#   - 파일 개수: 최대 20개
#   - 개별 파일 크기: 최대 100MB
#   - 전체 파일 크기: 최대 500MB
#
# 접근 제한:
#   - 로그인 필수 (before_action :require_login)
class UploadsController < ApplicationController
  # ============================================================
  # 필터 (Filters)
  # ============================================================

  # before_action: 모든 액션 실행 전에 자동으로 실행되는 메서드
  #
  # require_login:
  # - ApplicationController에서 정의한 메서드
  # - 로그인하지 않은 사용자는 로그인 페이지로 리다이렉트
  #
  # 왜 필요한가?
  # - 파일 업로드는 인증된 사용자만 가능
  # - 익명 사용자의 무단 파일 업로드 방지
  before_action :require_login

  # ============================================================
  # Public 액션 (라우팅과 연결됨)
  # ============================================================

  # GET /uploads/new
  # 파일 업로드 폼 표시
  #
  # 뷰: app/views/uploads/new.html.erb
  # - 파일 선택 (multiple)
  # - 보관 기간 선택 (1~24시간)
  # - 업로드 버튼
  #
  # 인스턴스 변수:
  #   @upload - 빈 Upload 객체 (폼에서 사용)
  def new
    # Upload.new: 새로운 Upload 인스턴스 생성
    # - DB에 저장 안 됨 (아직 빈 객체)
    # - 뷰의 form_with model: @upload에서 사용
    #
    # 왜 빈 객체가 필요한가?
    # - Rails 폼 헬퍼는 모델 객체가 필요
    # - 사용자가 입력한 값이 이 객체에 바인딩됨
    @upload = Upload.new
  end

  # POST /uploads
  # 파일 업로드 처리
  #
  # 파라미터:
  #   params[:upload][:files] - 업로드된 파일 배열
  #   params[:upload][:expires_in] - 보관 기간 (시간)
  #
  # 처리 흐름:
  #   1. Upload 객체 생성 (expires_in 포함)
  #   2. 파일 검증 (개수, 크기)
  #   3. Upload 모델에 파일 정보 설정
  #   4. DB 저장
  #   5. 다운로드 페이지로 리다이렉트
  def create
    # Upload 객체 생성
    # upload_params: Strong Parameters로 필터링된 파라미터
    # - expires_in만 허용 (보안을 위해)
    @upload = Upload.new(upload_params)

    # 파일 첨부 처리
    #
    # params[:upload][:files]:
    # - 뷰의 file_field_tag 'upload[files][]'에서 전송된 파일 배열
    # - 각 파일은 ActionDispatch::Http::UploadedFile 객체
    #
    # present?:
    # - nil, 빈 배열, 빈 문자열이 아닌지 확인
    # - 사용자가 파일을 선택했는지 검사
    if params[:upload][:files].present?
      # 파일 배열을 로컬 변수에 저장 (편의성)
      files = params[:upload][:files]

      # ========================================================
      # 검증 1: 파일 개수 (최대 20개)
      # ========================================================
      #
      # files.size: 배열의 길이
      # 예: [file1, file2, file3].size => 3
      if files.size > 20
        flash.now[:alert] = "파일은 최대 20개까지 업로드 가능합니다."
        render :new, status: :unprocessable_entity
        return  # 메서드 종료 (아래 코드 실행 안 함)
      end

      # ========================================================
      # 검증 2: 전체 파일 용량 (최대 500MB)
      # ========================================================
      #
      # sum: 배열의 모든 요소를 더함
      # { |file| file.size }: 각 파일의 크기(바이트)를 더함
      # 예: [file1(10MB), file2(20MB)].sum => 30MB
      #
      # file.size vs file_size:
      # - file.size: 실제 파일 크기 (바이트)
      # - files.size: 파일 개수
      total_size = files.sum { |file| file.size }

      # 500.megabytes: Rails 헬퍼, 524,288,000 바이트
      if total_size > 500.megabytes
        flash.now[:alert] = "전체 파일 용량은 500MB를 초과할 수 없습니다."
        render :new, status: :unprocessable_entity
        return
      end

      # ========================================================
      # 검증 3: 개별 파일 크기 (최대 100MB)
      # ========================================================
      #
      # select: 조건을 만족하는 요소만 선택
      # { |file| file.size > 100.megabytes }:
      # - 100MB보다 큰 파일들만 골라냄
      # - 예: [50MB, 120MB, 80MB] => [120MB]
      oversized_files = files.select { |file| file.size > 100.megabytes }

      # any?: 배열에 요소가 하나라도 있는지 확인
      # oversized_files.any? => 100MB 초과 파일이 있는가?
      if oversized_files.any?
        flash.now[:alert] = "개별 파일은 100MB를 초과할 수 없습니다."
        render :new, status: :unprocessable_entity
        return
      end

      # ========================================================
      # Upload 모델에 파일 정보 설정
      # ========================================================

      # file_count: 파일 개수 저장 (DB 컬럼)
      # - files.size: 파일 배열의 길이
      # - 나중에 다운로드 페이지에서 "3개 파일" 같이 표시
      @upload.file_count = files.size

      # total_size: 전체 용량 저장 (DB 컬럼, 바이트)
      # - 위에서 계산한 total_size 사용
      # - 나중에 "152.5 MB" 같이 표시
      @upload.total_size = total_size

      # files.attach(파일들): ActiveStorage로 파일 첨부
      # - 실제 파일은 storage/ 폴더에 저장
      # - DB에는 메타정보만 저장 (파일명, 크기, 경로)
      # - Upload 모델의 has_many_attached :files와 연동
      @upload.files.attach(files)
    else
      # 파일을 선택하지 않은 경우
      flash.now[:alert] = "파일을 선택해주세요."
      render :new, status: :unprocessable_entity
      return
    end

    # ========================================================
    # DB 저장 및 리다이렉트
    # ========================================================

    # save: DB에 Upload 레코드 저장
    #
    # 저장 과정:
    # 1. before_validation 콜백 실행:
    #    - generate_download_id: 5자리 랜덤 ID 생성
    #    - set_expires_at: expires_in → expires_at 변환
    # 2. validates 검증 실행:
    #    - download_id, file_count, total_size 등 검증
    # 3. DB INSERT 쿼리 실행
    # 4. true/false 반환
    if @upload.save
      # 저장 성공: 다운로드 페이지로 리다이렉트
      #
      # download_path(@upload.download_id):
      # - routes.rb의 get '/:download_id'
      # - 예: /ABC12
      # - 사용자에게 이 링크를 공유하면 파일 다운로드 가능
      #
      # notice: 성공 메시지 (flash[:notice])
      redirect_to download_path(@upload.download_id), notice: "파일이 업로드되었습니다."
    else
      # 저장 실패: 에러 메시지 표시
      #
      # @upload.errors: ActiveModel::Errors 객체
      # - validates에서 실패한 검증의 에러 메시지들
      #
      # full_messages: 전체 에러 메시지 배열
      # - 예: ["Download id can't be blank", "Expires at can't be blank"]
      #
      # join(", "): 배열을 문자열로 합침
      # - 예: "Download id can't be blank, Expires at can't be blank"
      flash.now[:alert] = @upload.errors.full_messages.join(", ")
      render :new, status: :unprocessable_entity
    end
  end

  # ============================================================
  # Private 메서드
  # ============================================================

  private

  # Strong Parameters
  #
  # 역할: 사용자 입력을 필터링하여 허용된 파라미터만 전달
  #
  # 왜 필요한가?
  # - 보안: 사용자가 임의로 DB 컬럼 값을 수정하는 것을 방지
  # - 예: 사용자가 download_id를 직접 지정하면 다른 사람 파일 덮어쓰기 가능
  #
  # require(:upload):
  # - params에 upload 키가 있어야 함
  # - 없으면 ActionController::ParameterMissing 에러
  #
  # permit(:expires_in):
  # - expires_in 파라미터만 허용
  # - 다른 파라미터는 모두 무시됨
  #
  # 허용되는 것:
  #   params = { upload: { expires_in: 3 } } ✅
  #
  # 무시되는 것:
  #   params = { upload: { expires_in: 3, download_id: 'HACK1' } }
  #   => download_id는 무시됨 ✅ (보안)
  #
  # 사용 예시:
  #   upload_params  # => { expires_in: 3 }
  #   Upload.new(upload_params)  # => Upload(expires_in: 3)
  def upload_params
    params.require(:upload).permit(:expires_in)
  end
end
