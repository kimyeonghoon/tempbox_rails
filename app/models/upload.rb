# Upload 모델
#
# 역할: 사용자가 업로드한 파일들의 정보를 관리하는 모델
#
# 주요 속성:
# - download_id: 다운로드 링크에 사용되는 5자리 고유 ID (예: ABC12)
# - expires_at: 파일이 자동 삭제될 시간 (DateTime)
# - file_count: 업로드된 파일 개수
# - total_size: 전체 파일 용량 (바이트)
#
# 사용 예시:
#   upload = Upload.new(expires_in: 3)  # 3시간 후 만료
#   upload.files.attach(params[:files]) # 파일 첨부
#   upload.save                         # DB에 저장
class Upload < ApplicationRecord
  # ============================================================
  # 연관관계 (Associations)
  # ============================================================

  # ActiveStorage를 사용한 파일 첨부
  # has_many_attached: 하나의 Upload에 여러 파일을 첨부할 수 있음
  # 실제 파일은 storage/uploads/에 저장되고, DB에는 메타정보만 저장됨
  #
  # 사용법:
  #   upload.files.attach(파일)    # 파일 첨부
  #   upload.files.each { |f| ... } # 파일 순회
  #   upload.files[0].filename      # 파일명 조회
  has_many_attached :files

  # ============================================================
  # 가상 속성 (Virtual Attributes)
  # ============================================================

  # expires_in: 몇 시간 후에 만료될지 입력받는 임시 속성 (DB에 저장되지 않음)
  #
  # 왜 필요한가?
  # - 사용자는 "3시간 후 삭제"처럼 시간 단위로 입력
  # - DB에는 정확한 삭제 시각(expires_at)을 저장해야 함
  # - expires_in을 받아서 expires_at으로 변환하는 중간 역할
  #
  # 사용법:
  #   upload = Upload.new(expires_in: 3)  # "3시간 후"를 입력
  #   upload.save  # set_expires_at 콜백이 자동으로 expires_at 계산
  attr_accessor :expires_in

  # ============================================================
  # 유효성 검증 (Validations)
  # ============================================================

  # download_id 검증
  # - presence: 반드시 존재해야 함 (nil 불가)
  # - uniqueness: 다른 레코드와 중복 불가 (DB 인덱스 필요)
  # - length: 정확히 5자리여야 함 (ABC12 같은 형식)
  validates :download_id, presence: true, uniqueness: true, length: { is: 5 }

  # expires_at 검증
  # - presence: 반드시 만료 시간이 설정되어야 함
  validates :expires_at, presence: true

  # file_count 검증
  # - presence: 파일 개수 정보 필수
  # - numericality: 숫자여야 하며, 1개 이상 20개 이하
  # - 너무 많은 파일 업로드 방지
  validates :file_count, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 20 }

  # total_size 검증
  # - presence: 전체 용량 정보 필수
  # - numericality: 숫자여야 하며, 0보다 크고 500MB 이하
  # - 500.megabytes = 524,288,000 바이트
  validates :total_size, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 500.megabytes }

  # ============================================================
  # 콜백 (Callbacks)
  # ============================================================

  # before_validation: 유효성 검증 전에 자동 실행되는 메서드
  # on: :create => 새로 생성할 때만 실행 (수정 시에는 실행 안 함)

  # 1. download_id 자동 생성
  #    - 사용자가 입력하지 않아도 자동으로 5자리 ID 생성
  before_validation :generate_download_id, on: :create

  # 2. expires_at 자동 계산
  #    - expires_in(시간)을 받아서 정확한 만료 시각 계산
  before_validation :set_expires_at, on: :create

  # ============================================================
  # 스코프 (Scopes)
  # ============================================================

  # 자주 사용하는 쿼리를 미리 정의해둔 것
  #
  # expired: 이미 만료된 업로드들만 조회
  # 사용법: Upload.expired  # SELECT * FROM uploads WHERE expires_at < 현재시간
  scope :expired, -> { where('expires_at < ?', Time.current) }

  # active: 아직 유효한 업로드들만 조회
  # 사용법: Upload.active  # SELECT * FROM uploads WHERE expires_at >= 현재시간
  scope :active, -> { where('expires_at >= ?', Time.current) }

  # ============================================================
  # 인스턴스 메서드 (Instance Methods)
  # ============================================================

  # 만료 여부 확인
  #
  # 반환값: true(만료됨) / false(아직 유효)
  #
  # 사용법:
  #   upload = Upload.find_by(download_id: 'ABC12')
  #   if upload.expired?
  #     redirect_to expired_path
  #   end
  def expired?
    expires_at < Time.current
  end

  # 남은 시간 계산 (초 단위)
  #
  # 반환값: 남은 시간 (정수, 초 단위)
  # - 이미 만료되었으면 0 반환
  # - 아직 유효하면 남은 초 반환
  #
  # 사용법:
  #   upload.time_remaining  # => 3600 (1시간 = 3600초)
  #
  # 뷰에서 사용 예시:
  #   <%= distance_of_time_in_words(upload.time_remaining.seconds) %>
  #   => "약 1시간" 같은 형식으로 표시
  def time_remaining
    # 이미 만료되었으면 0 반환
    return 0 if expired?

    # expires_at(미래) - Time.current(현재) = 남은 시간
    # to_i로 정수 변환 (소수점 제거)
    (expires_at - Time.current).to_i
  end

  # ============================================================
  # Private 메서드 (콜백에서만 사용)
  # ============================================================

  private

  # 5자리 랜덤 ID 생성 (중복 방지)
  #
  # 생성 방식:
  # 1. SecureRandom.alphanumeric(5) => "a3Bc9" (알파벳+숫자 5자리)
  # 2. upcase => "A3BC9" (모두 대문자로 변환)
  # 3. 중복 검사: DB에 이미 존재하면 다시 생성
  #
  # 중복 방지 원리:
  # - loop do ... end: 무한 반복
  # - Upload.exists?(download_id: ...)로 중복 검사
  # - 중복이 아니면 break로 반복 종료
  #
  # 왜 중복 검사가 필요한가?
  # - 랜덤이지만 같은 값이 나올 수 있음 (확률은 낮지만 가능)
  # - download_id는 URL에 사용되므로 절대 중복되면 안 됨
  #   예: /ABC12 => 다른 사람의 파일이 보일 수 있음!
  def generate_download_id
    loop do
      # 5자리 랜덤 ID 생성 (예: A3BC9, XY12Z)
      self.download_id = SecureRandom.alphanumeric(5).upcase

      # DB에 같은 ID가 없으면 반복 종료
      break unless Upload.exists?(download_id: download_id)

      # 중복이면 다시 생성 (loop 계속)
    end
  end

  # 만료 시간 설정
  #
  # 입력: expires_in (시간 단위, 정수)
  # 출력: expires_at (정확한 만료 시각, DateTime)
  #
  # 계산 방식:
  # 1. expires_in을 정수로 변환 (to_i)
  # 2. 0 이하면 기본값 1시간 설정
  # 3. hours.from_now로 현재 시각 + N시간 계산
  #
  # 예시:
  #   expires_in = 3
  #   => expires_at = 2025-10-01 15:30:00 (현재 + 3시간)
  def set_expires_at
    # expires_in을 정수로 변환 (nil이면 0)
    hours = expires_in.to_i

    # 0 이하면 기본값 1시간 설정
    # 사용자가 잘못된 값을 입력해도 안전하게 처리
    hours = 1 if hours <= 0

    # 현재 시각 + hours 계산
    # hours.from_now: Rails의 ActiveSupport 헬퍼 메서드
    # 3.hours.from_now => 현재 시각에서 3시간 후
    self.expires_at = hours.hours.from_now
  end
end
