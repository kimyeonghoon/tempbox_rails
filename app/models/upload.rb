class Upload < ApplicationRecord
  # ActiveStorage 파일 첨부
  has_many_attached :files

  # 가상 속성: 만료 시간 (시간 단위)
  attr_accessor :expires_in

  # Validations
  validates :download_id, presence: true, uniqueness: true, length: { is: 5 }
  validates :expires_at, presence: true
  validates :file_count, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 20 }
  validates :total_size, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 500.megabytes }

  # Callbacks
  before_validation :generate_download_id, on: :create
  before_validation :set_expires_at, on: :create

  # Scopes
  scope :expired, -> { where('expires_at < ?', Time.current) }
  scope :active, -> { where('expires_at >= ?', Time.current) }

  # 만료 여부 확인
  def expired?
    expires_at < Time.current
  end

  # 남은 시간 (초)
  def time_remaining
    return 0 if expired?
    (expires_at - Time.current).to_i
  end

  private

  # 5자리 랜덤 ID 생성 (중복 방지)
  def generate_download_id
    loop do
      self.download_id = SecureRandom.alphanumeric(5).upcase
      break unless Upload.exists?(download_id: download_id)
    end
  end

  # 만료 시간 설정
  def set_expires_at
    hours = expires_in.to_i
    hours = 1 if hours <= 0 # 기본값 1시간
    self.expires_at = hours.hours.from_now
  end
end
