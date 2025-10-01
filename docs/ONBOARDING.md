# TempBox 프로젝트 온보딩 가이드

> 🎯 **목표**: 신입 개발자가 TempBox 프로젝트의 전체 흐름을 완벽하게 이해하고, 코드를 수정할 수 있게 되는 것

---

## 📑 목차

1. [프로젝트 개요](#1-프로젝트-개요)
2. [기술 스택 이해하기](#2-기술-스택-이해하기)
3. [프로젝트 구조 파악하기](#3-프로젝트-구조-파악하기)
4. [데이터베이스 이해하기](#4-데이터베이스-이해하기)
5. [전체 흐름 따라가기](#5-전체-흐름-따라가기)
6. [주요 기능 상세 분석](#6-주요-기능-상세-분석)
7. [코드 수정 실습](#7-코드-수정-실습)
8. [자주 묻는 질문](#8-자주-묻는-질문)

---

## 1. 프로젝트 개요

### 1.1 TempBox란?

TempBox는 **임시 파일 공유 서비스**입니다. 쉽게 말해:

```
사용자가 파일을 업로드 → 5자리 코드 발급 (예: ABC12)
→ 이 코드를 다른 사람에게 전달
→ 상대방이 코드로 파일 다운로드
→ 설정한 시간(1~24시간) 후 자동 삭제
```

**실생활 비유**: 우체국 택배 보관함 같은 개념
- 택배를 보관함에 넣으면 → 보관 번호 발급
- 상대방이 번호로 찾아가서 수령
- 일정 시간 지나면 자동 폐기

### 1.2 왜 이런 서비스가 필요한가?

1. **보안**: 영구적으로 파일을 저장하지 않음
2. **편의성**: 회원가입 없이 빠르게 파일 공유
3. **용량 절약**: 자동 삭제로 서버 공간 관리

### 1.3 핵심 기능

| 기능 | 설명 | 예시 |
|------|------|------|
| 📤 파일 업로드 | 최대 20개 파일, 전체 500MB | 보고서 3개 (150MB) 업로드 |
| 🔐 인증 | 이메일 + Telegram 2단계 인증 | admin@company.com 입력 → Telegram으로 코드 수신 |
| ⏰ 자동 삭제 | 1~24시간 후 자동 삭제 | 3시간 설정 → 3시간 후 완전 삭제 |
| 📥 다운로드 | ZIP 파일로 일괄 다운로드 | ABC12.zip 다운로드 |
| 🔍 만료 확인 | 남은 시간 표시 | "1시간 23분 남음" |

---

## 2. 기술 스택 이해하기

### 2.1 왜 Ruby on Rails인가?

Rails는 "Convention over Configuration" (설정보다 관습) 철학을 따릅니다.

**무슨 뜻인가요?**
- 파일 이름, 폴더 구조를 정해진 규칙대로 만들면
- Rails가 자동으로 연결해줌
- 보일러플레이트 코드 최소화

**예시**:
```ruby
# app/models/upload.rb 파일을 만들면
# Rails가 자동으로 "uploads" 테이블과 연결
class Upload < ApplicationRecord
end

# 별도 설정 없이도 이렇게 사용 가능:
Upload.all  # SELECT * FROM uploads
Upload.create!(...)  # INSERT INTO uploads
```

### 2.2 사용 기술 스택

```
┌─────────────────────────────────────────────┐
│  Frontend (View)                            │
│  - ERB (Embedded Ruby)                      │
│  - Tailwind CSS (스타일링)                  │
│  - JavaScript (파일 미리보기)               │
└─────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────┐
│  Backend (Controller + Model)               │
│  - Ruby 3.2.9                               │
│  - Rails 7.1.0 (MVC 프레임워크)             │
│  - ActiveStorage (파일 저장)                │
│  - ActiveRecord (ORM, DB 접근)              │
└─────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────┐
│  Database                                   │
│  - PostgreSQL 15 (관계형 DB)                │
└─────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────┐
│  External Services                          │
│  - Telegram Bot API (인증 코드 발송)        │
└─────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────┐
│  Infrastructure                             │
│  - Docker & Docker Compose (컨테이너)       │
└─────────────────────────────────────────────┘
```

### 2.3 각 기술의 역할

#### Rails MVC 패턴

```
사용자 요청 → Router → Controller → Model → Database
                          ↓
                        View ← Controller
                          ↓
                       HTML 응답
```

**실제 예시로 이해하기**:

1. 사용자가 `/uploads/new` 접속
2. **Router** (`config/routes.rb`): "아, 업로드 폼이구나"
3. **Controller** (`UploadsController#new`): "빈 업로드 객체 만들고 뷰 보여줘"
4. **View** (`app/views/uploads/new.html.erb`): 업로드 폼 HTML 생성
5. 사용자에게 폼 표시

---

## 3. 프로젝트 구조 파악하기

### 3.1 전체 폴더 구조

```
tempbox-rails/
├── app/                    # 📌 애플리케이션 핵심 코드
│   ├── controllers/        # 📌 요청 처리 로직
│   │   ├── application_controller.rb  # 공통 인증
│   │   ├── sessions_controller.rb     # 로그인/로그아웃
│   │   ├── uploads_controller.rb      # 파일 업로드
│   │   └── downloads_controller.rb    # 파일 다운로드
│   │
│   ├── models/             # 📌 비즈니스 로직 & DB 모델
│   │   └── upload.rb       # Upload 모델 (핵심!)
│   │
│   ├── views/              # 📌 HTML 템플릿
│   │   ├── layouts/
│   │   │   └── application.html.erb  # 공통 레이아웃
│   │   ├── sessions/
│   │   │   ├── new.html.erb          # 로그인 폼
│   │   │   └── verify.html.erb       # 인증 코드 입력
│   │   ├── uploads/
│   │   │   └── new.html.erb          # 업로드 폼
│   │   └── downloads/
│   │       ├── show.html.erb         # 다운로드 정보
│   │       └── expired.html.erb      # 만료 페이지
│   │
│   └── services/           # 📌 외부 API 연동
│       └── telegram_service.rb       # Telegram 메시지 발송
│
├── config/                 # 📌 설정 파일
│   ├── routes.rb           # URL 라우팅
│   ├── database.yml        # DB 연결 설정
│   └── environments/       # 환경별 설정
│
├── db/                     # 📌 데이터베이스 관련
│   ├── migrate/            # 마이그레이션 파일
│   └── schema.rb           # DB 스키마 (현재 상태)
│
├── lib/                    # 📌 커스텀 라이브러리
│   └── tasks/
│       └── cleanup.rake    # 만료 파일 삭제 작업
│
├── test/                   # 📌 테스트 코드
│   ├── controllers/        # 컨트롤러 테스트
│   ├── models/             # 모델 테스트
│   └── fixtures/           # 테스트 데이터
│
├── storage/                # 📌 업로드된 파일 저장소
│   └── (파일들이 여기 저장됨)
│
├── .env.example            # 환경변수 예시
├── Gemfile                 # Ruby 패키지 목록
├── docker-compose.yml      # Docker 설정
└── README.md               # 프로젝트 설명
```

### 3.2 핵심 파일 우선순위

신입 개발자가 **반드시** 이해해야 할 파일 순서:

```
1순위 (필수 이해):
  ✅ config/routes.rb          - URL 라우팅
  ✅ app/models/upload.rb      - Upload 모델
  ✅ app/controllers/uploads_controller.rb - 업로드 처리

2순위 (중요):
  ✅ app/controllers/sessions_controller.rb - 인증
  ✅ app/controllers/downloads_controller.rb - 다운로드
  ✅ app/services/telegram_service.rb - 외부 API

3순위 (알면 좋음):
  ✅ app/controllers/application_controller.rb - 공통 로직
  ✅ lib/tasks/cleanup.rake - 자동 삭제
  ✅ test/models/upload_test.rb - 테스트
```

---

## 4. 데이터베이스 이해하기

### 4.1 테이블 구조

#### uploads 테이블 (핵심!)

```sql
CREATE TABLE uploads (
  id SERIAL PRIMARY KEY,              -- 자동 증가 ID
  download_id VARCHAR(5) NOT NULL,    -- 다운로드 코드 (예: ABC12)
  expires_at TIMESTAMP NOT NULL,      -- 만료 시간
  file_count INTEGER NOT NULL,        -- 파일 개수
  total_size BIGINT NOT NULL,         -- 전체 용량 (바이트)
  created_at TIMESTAMP NOT NULL,      -- 생성 시간
  updated_at TIMESTAMP NOT NULL       -- 수정 시간
);

-- 인덱스: download_id로 빠르게 찾기 위함
CREATE UNIQUE INDEX index_uploads_on_download_id ON uploads (download_id);
```

**각 컬럼의 의미**:

| 컬럼 | 타입 | 설명 | 예시 값 |
|------|------|------|---------|
| `id` | SERIAL | 내부용 고유 번호 | 1, 2, 3... |
| `download_id` | VARCHAR(5) | 외부에 공개되는 코드 | "ABC12" |
| `expires_at` | TIMESTAMP | 이 시간이 지나면 삭제 | "2025-10-01 15:30:00" |
| `file_count` | INTEGER | 몇 개 파일? | 3 |
| `total_size` | BIGINT | 전체 몇 바이트? | 157286400 (150MB) |
| `created_at` | TIMESTAMP | 언제 업로드했나? | "2025-10-01 12:30:00" |

**왜 id와 download_id를 분리했나요?**

```ruby
# ❌ 나쁜 예: id를 URL에 노출
# /downloads/1 → 다음 사람은 /downloads/2를 유추 가능 (보안 문제!)

# ✅ 좋은 예: 랜덤한 download_id 사용
# /ABC12 → 다음 코드를 유추할 수 없음 (안전)
```

#### ActiveStorage 테이블들 (자동 생성)

Rails의 ActiveStorage가 자동으로 만드는 테이블:

```
active_storage_blobs         - 파일 메타정보 (이름, 크기, 타입)
active_storage_attachments   - Upload ↔ Blob 연결
active_storage_variant_records - 이미지 변형 (우리는 미사용)
```

**관계도**:

```
┌──────────┐      has_many_attached      ┌─────────────────────┐
│ uploads  │ ───────────────────────────→│ active_storage_blobs│
│          │                              │                     │
│ id: 1    │                              │ filename: "a.txt"   │
│ ABC12    │                              │ byte_size: 1024     │
└──────────┘                              └─────────────────────┘
      ↑                                            ↑
      │                                            │
      └────────────────────────────────────────────┘
              active_storage_attachments
              (중간 연결 테이블)
```

### 4.2 실제 데이터 예시

**uploads 테이블 데이터**:

| id | download_id | expires_at | file_count | total_size | created_at |
|----|-------------|------------|------------|------------|------------|
| 1 | ABC12 | 2025-10-01 15:30 | 3 | 157286400 | 2025-10-01 12:30 |
| 2 | XY9Z3 | 2025-10-01 18:00 | 1 | 52428800 | 2025-10-01 17:00 |

**active_storage_blobs 테이블 데이터**:

| id | key | filename | byte_size | content_type |
|----|-----|----------|-----------|--------------|
| 1 | xyz123... | report.pdf | 52428800 | application/pdf |
| 2 | abc456... | photo.jpg | 52428800 | image/jpeg |
| 3 | def789... | data.xlsx | 52428800 | application/vnd.ms-excel |

**active_storage_attachments 테이블 (연결)**:

| id | record_type | record_id | blob_id | name |
|----|-------------|-----------|---------|------|
| 1 | Upload | 1 | 1 | files |
| 2 | Upload | 1 | 2 | files |
| 3 | Upload | 1 | 3 | files |

→ Upload(id=1)에 파일 3개가 첨부되어 있음을 표현

---

## 5. 전체 흐름 따라가기

### 5.1 사용자 시나리오

**등장인물**:
- 김개발 (발신자): 파일을 업로드하려는 사람
- 박신입 (수신자): 파일을 다운로드 받을 사람

---

### 📍 **1단계: 로그인 (인증)**

#### 사용자 행동:
```
김개발: TempBox 사이트 접속
        ↓
브라우저: http://localhost:3000 접속
        ↓
서버: 로그인 안 되어 있음 → 로그인 페이지로 리다이렉트
```

#### 코드 흐름:

```ruby
# 1. config/routes.rb - URL 매칭
root "uploads#new"  # 루트(/) → UploadsController의 new 액션

# 2. app/controllers/uploads_controller.rb
class UploadsController < ApplicationController
  before_action :require_login  # ← 모든 액션 전에 로그인 체크!

  def new
    # 여기까지 오지도 못하고 require_login에서 걸림
  end
end

# 3. app/controllers/application_controller.rb
def require_login
  unless logged_in?
    redirect_to login_path, alert: "로그인이 필요합니다."
  end
end

# 4. 브라우저가 /login으로 리다이렉트됨
```

#### 화면:

```
┌─────────────────────────────────────┐
│  🔐 로그인                           │
│                                     │
│  이메일 주소                         │
│  ┌───────────────────────────────┐  │
│  │ your@email.com               │  │
│  └───────────────────────────────┘  │
│                                     │
│  [ 로그인 ]                         │
│                                     │
│  🔒 화이트리스트에 등록된 이메일만   │
│     로그인할 수 있습니다             │
└─────────────────────────────────────┘
```

---

### 📍 **2단계: 이메일 입력 & Telegram 인증 코드 발송**

#### 사용자 행동:
```
김개발: "dev@company.com" 입력 후 [로그인] 클릭
```

#### 코드 흐름:

```ruby
# 1. 폼 제출 → POST /login
# routes.rb: post 'login', to: 'sessions#create'

# 2. app/controllers/sessions_controller.rb
def create
  email = params[:email]&.strip&.downcase
  # "  Dev@Company.COM  " → "dev@company.com"

  # 2-1. 빈 값 체크
  if email.blank?
    flash.now[:alert] = "이메일을 입력해주세요."
    render :new, status: :unprocessable_entity
    return
  end

  # 2-2. 화이트리스트 검증
  unless allowed_email?(email)
    flash.now[:alert] = "허용되지 않은 이메일입니다."
    render :new, status: :unprocessable_entity
    return
  end

  # 2-3. 6자리 랜덤 인증 코드 생성
  code = SecureRandom.random_number(100000..999999).to_s
  # "456789"

  # 2-4. 세션에 저장 (브라우저 쿠키에 암호화 저장)
  session[:pending_email] = email        # "dev@company.com"
  session[:auth_code] = code             # "456789"
  session[:auth_code_expires_at] = 10.minutes.from_now.to_i  # Unix timestamp

  # 2-5. Telegram으로 발송
  if TelegramService.send_auth_code(email, code)
    redirect_to verify_path, notice: "인증 코드가 텔레그램으로 발송되었습니다."
  else
    flash.now[:alert] = "Telegram 발송에 실패했습니다."
    render :new, status: :unprocessable_entity
  end
end
```

#### Telegram 메시지:

```
📱 김개발의 Telegram 앱에 도착:

🔐 TempBox 인증 코드

이메일: dev@company.com
인증 코드: 456789

유효시간: 10분
```

#### 화면 전환:

```
┌─────────────────────────────────────┐
│  🔐 인증 코드 입력                   │
│                                     │
│  📧 dev@company.com                 │
│     텔레그램을 확인해주세요          │
│                                     │
│  인증 코드 (6자리)                   │
│  ┌───────────────────────────────┐  │
│  │        456789                │  │  ← 여기에 입력
│  └───────────────────────────────┘  │
│                                     │
│  [ 인증하기 ]                        │
│                                     │
│  ⏰ 인증 코드는 10분간 유효합니다     │
└─────────────────────────────────────┘
```

---

### 📍 **3단계: 인증 코드 확인 & 로그인 완료**

#### 사용자 행동:
```
김개발: Telegram 확인 → "456789" 복사 → 붙여넣기 → [인증하기] 클릭
```

#### 코드 흐름:

```ruby
# 1. POST /authenticate
# routes.rb: post 'authenticate', to: 'sessions#authenticate'

# 2. app/controllers/sessions_controller.rb
def authenticate
  email = session[:pending_email]           # "dev@company.com"
  code = params[:code]&.strip               # "456789"
  expires_at = session[:auth_code_expires_at]  # 1727756400

  # 2-1. 세션 검증
  if email.blank?
    redirect_to login_path, alert: "세션이 만료되었습니다."
    return
  end

  # 2-2. 만료 시간 확인
  if Time.current.to_i > expires_at.to_i
    clear_auth_session  # 세션 정리
    redirect_to login_path, alert: "인증 코드가 만료되었습니다."
    return
  end

  # 2-3. 코드 일치 여부 확인
  if code == session[:auth_code]  # "456789" == "456789" ✅
    # ✅ 인증 성공!
    session[:user_email] = email  # 로그인 완료
    clear_auth_session            # 임시 데이터 삭제
    redirect_to root_path, notice: "로그인되었습니다."
  else
    # ❌ 인증 실패
    flash.now[:alert] = "인증 코드가 일치하지 않습니다."
    render :verify, status: :unprocessable_entity
  end
end

private

def clear_auth_session
  session.delete(:pending_email)
  session.delete(:auth_code)
  session.delete(:auth_code_expires_at)
end
```

#### 세션 상태 변화:

```ruby
# 로그인 전:
session = {}

# 이메일 입력 후:
session = {
  pending_email: "dev@company.com",
  auth_code: "456789",
  auth_code_expires_at: 1727756400
}

# 인증 성공 후:
session = {
  user_email: "dev@company.com"  # ← 이제 로그인 상태!
}
```

---

### 📍 **4단계: 파일 업로드**

#### 사용자 행동:
```
김개발: [파일 선택] 클릭
        → report.pdf (50MB)
        → photo.jpg (50MB)
        → data.xlsx (50MB)
        선택
        ↓
보관 기간: 3시간 선택
        ↓
[업로드] 클릭
```

#### 화면:

```
┌─────────────────────────────────────┐
│  파일 업로드                         │
│                                     │
│  파일 선택                           │
│  ┌───────────────────────────────┐  │
│  │ 📄 report.pdf (50.00 MB)     │  │
│  │ 📄 photo.jpg (50.00 MB)      │  │
│  │ 📄 data.xlsx (50.00 MB)      │  │
│  └───────────────────────────────┘  │
│  최대 20개 파일, 개별 100MB, 전체 500MB │
│                                     │
│  보관 기간                           │
│  ┌───────────────────────────────┐  │
│  │ 3시간                ▼       │  │
│  └───────────────────────────────┘  │
│                                     │
│  [ 업로드 ]                         │
└─────────────────────────────────────┘
```

#### 코드 흐름:

```ruby
# 1. POST /uploads
# routes.rb: resources :uploads, only: [:new, :create]
#            → POST /uploads → UploadsController#create

# 2. app/controllers/uploads_controller.rb
def create
  # 2-1. Upload 객체 생성 (DB 저장 전)
  @upload = Upload.new(upload_params)  # { expires_in: 3 }

  # 2-2. 파일 검증
  if params[:upload][:files].present?
    files = params[:upload][:files]  # [file1, file2, file3]

    # 개수 체크
    if files.size > 20
      flash.now[:alert] = "파일은 최대 20개까지 업로드 가능합니다."
      render :new, status: :unprocessable_entity
      return
    end

    # 전체 용량 체크
    total_size = files.sum { |file| file.size }  # 157286400 (150MB)
    if total_size > 500.megabytes
      flash.now[:alert] = "전체 파일 용량은 500MB를 초과할 수 없습니다."
      render :new, status: :unprocessable_entity
      return
    end

    # 개별 파일 크기 체크
    oversized_files = files.select { |file| file.size > 100.megabytes }
    if oversized_files.any?
      flash.now[:alert] = "개별 파일은 100MB를 초과할 수 없습니다."
      render :new, status: :unprocessable_entity
      return
    end

    # 2-3. Upload 객체에 파일 정보 설정
    @upload.file_count = files.size           # 3
    @upload.total_size = total_size           # 157286400
    @upload.files.attach(files)               # ActiveStorage에 첨부
  else
    flash.now[:alert] = "파일을 선택해주세요."
    render :new, status: :unprocessable_entity
    return
  end

  # 2-4. DB 저장
  if @upload.save
    # 저장 성공!
    redirect_to download_path(@upload.download_id),
                notice: "파일이 업로드되었습니다."
  else
    # 저장 실패 (validates 에러)
    flash.now[:alert] = @upload.errors.full_messages.join(", ")
    render :new, status: :unprocessable_entity
  end
end
```

#### DB 저장 과정 상세:

```ruby
# @upload.save 호출 시 일어나는 일:

# 1. before_validation 콜백 실행
#    app/models/upload.rb
before_validation :generate_download_id, on: :create
# → download_id = "ABC12" 생성

before_validation :set_expires_at, on: :create
# → expires_in(3) → expires_at = 3.hours.from_now
#                 = "2025-10-01 15:30:00"

# 2. validates 검증 실행
validates :download_id, presence: true, uniqueness: true, length: { is: 5 }
validates :expires_at, presence: true
validates :file_count, presence: true,
          numericality: { greater_than: 0, less_than_or_equal_to: 20 }
validates :total_size, presence: true,
          numericality: { greater_than: 0, less_than_or_equal_to: 500.megabytes }

# 3. DB INSERT
# INSERT INTO uploads (download_id, expires_at, file_count, total_size, created_at, updated_at)
# VALUES ('ABC12', '2025-10-01 15:30:00', 3, 157286400, NOW(), NOW())

# 4. ActiveStorage 파일 저장
# - 실제 파일은 storage/ 폴더에 저장
# - DB에는 메타정보만 저장 (active_storage_blobs, active_storage_attachments)
```

#### 저장 후 DB 상태:

**uploads 테이블**:
| id | download_id | expires_at | file_count | total_size | created_at |
|----|-------------|------------|------------|------------|------------|
| 1 | ABC12 | 2025-10-01 15:30 | 3 | 157286400 | 2025-10-01 12:30 |

**active_storage_blobs 테이블**:
| id | key | filename | byte_size |
|----|-----|----------|-----------|
| 1 | xyz123 | report.pdf | 52428800 |
| 2 | abc456 | photo.jpg | 52428800 |
| 3 | def789 | data.xlsx | 52428800 |

**storage/ 폴더**:
```
storage/
└── xy/
    └── z1/
        └── xyz123abc...  ← report.pdf 실제 파일
    └── ab/
        └── c4/
            └── abc456def...  ← photo.jpg 실제 파일
```

---

### 📍 **5단계: 다운로드 링크 공유**

#### 화면 (업로드 후 리다이렉트):

```
┌─────────────────────────────────────┐
│  파일 다운로드                       │
│                                     │
│  다운로드 ID                         │
│  ┌───────────────────────────────┐  │
│  │        ABC12                 │  │  ← 이 코드를 상대방에게 전달
│  └───────────────────────────────┘  │
│                                     │
│  파일 개수        전체 용량           │
│  ┌─────────┐    ┌─────────┐        │
│  │  3개    │    │ 150 MB  │        │
│  └─────────┘    └─────────┘        │
│                                     │
│  ⏰ 만료 시간                        │
│  2025-10-01 15:30:00                │
│  ⏳ 남은 시간: 약 3시간              │
│                                     │
│  📁 파일 목록                        │
│  📄 report.pdf (50 MB)              │
│  📄 photo.jpg (50 MB)               │
│  📄 data.xlsx (50 MB)               │
│                                     │
│  [ ⬇️ ZIP 다운로드 ]                 │
└─────────────────────────────────────┘
```

#### 사용자 행동:
```
김개발: "ABC12" 코드를 복사
        ↓
카카오톡/이메일로 박신입에게 전달
        ↓
박신입: 링크 접속 → http://tempbox.com/ABC12
```

---

### 📍 **6단계: 다운로드 (수신자 관점)**

#### 사용자 행동:
```
박신입: 브라우저에 "http://tempbox.com/ABC12" 입력
```

#### 코드 흐름:

```ruby
# 1. GET /ABC12
# routes.rb: get '/:download_id', to: 'downloads#show', as: :download

# 2. app/controllers/downloads_controller.rb
before_action :find_upload  # 모든 액션 전에 Upload 찾기

def show
  # @upload가 이미 find_upload에서 찾아짐

  # 만료 여부 확인
  if @upload.expired?
    render :expired, status: :gone  # 410 Gone
    return
  end

  # 만료 안 됨 → show.html.erb 렌더링
end

private

def find_upload
  # params[:download_id] = "ABC12"
  @upload = Upload.find_by!(download_id: params[:download_id])
rescue ActiveRecord::RecordNotFound
  # "ABC12"에 해당하는 레코드가 없음 → 404
  render file: "#{Rails.root}/public/404.html",
         status: :not_found, layout: false
end
```

#### 만료 확인 로직:

```ruby
# app/models/upload.rb
def expired?
  expires_at < Time.current
end

# 예시:
# expires_at = 2025-10-01 15:30:00
# Time.current = 2025-10-01 14:00:00
# => 15:30 < 14:00 => false (아직 만료 안 됨)

# Time.current = 2025-10-01 16:00:00
# => 15:30 < 16:00 => true (만료됨!)
```

#### 박신입의 화면 (위와 동일):

```
┌─────────────────────────────────────┐
│  파일 다운로드                       │
│  (위와 동일한 화면)                  │
│                                     │
│  [ ⬇️ ZIP 다운로드 ] ← 클릭!         │
└─────────────────────────────────────┘
```

---

### 📍 **7단계: ZIP 파일 다운로드**

#### 사용자 행동:
```
박신입: [⬇️ ZIP 다운로드] 버튼 클릭
```

#### 코드 흐름:

```ruby
# 1. GET /ABC12/download
# routes.rb: get '/:download_id/download', to: 'downloads#download'

# 2. app/controllers/downloads_controller.rb
def download
  # 2-1. 만료 검증
  if @upload.expired?
    redirect_to download_path(@upload.download_id),
                alert: "파일이 만료되었습니다."
    return
  end

  # 2-2. ZIP 파일 생성 (메모리 상에서)
  zip_data = generate_zip(@upload)

  # 2-3. 브라우저로 전송
  send_data zip_data,
            type: 'application/zip',
            filename: "#{@upload.download_id}.zip",  # "ABC12.zip"
            disposition: 'attachment'
end

private

def generate_zip(upload)
  Zip::OutputStream.write_buffer do |zip|
    upload.files.each do |file|
      # 파일명 추가
      zip.put_next_entry(file.filename.to_s)  # "report.pdf"

      # 파일 내용 쓰기
      zip.write file.download  # ActiveStorage에서 파일 다운로드
    end
  end.string  # ZIP 데이터를 문자열로 반환
end
```

#### ZIP 생성 과정 상세:

```ruby
# 1. 메모리 버퍼 생성
buffer = StringIO.new

# 2. 각 파일을 ZIP에 추가
upload.files.each do |file|  # 3개 파일
  # file = active_storage_blob(id: 1, filename: "report.pdf")

  # 2-1. ZIP 엔트리 생성
  zip.put_next_entry("report.pdf")

  # 2-2. storage/에서 실제 파일 읽기
  file_data = file.download  # 바이너리 데이터

  # 2-3. ZIP에 쓰기
  zip.write file_data
end

# 3. 완성된 ZIP 데이터 반환
buffer.string  # "PK\x03\x04..." (ZIP 바이너리)
```

#### 브라우저 응답:

```http
HTTP/1.1 200 OK
Content-Type: application/zip
Content-Disposition: attachment; filename="ABC12.zip"
Content-Length: 157286400

<ZIP 바이너리 데이터>
```

#### 박신입의 화면:

```
┌─────────────────────────────────────┐
│  브라우저 다운로드 알림               │
│                                     │
│  ABC12.zip (150 MB)                 │
│  [저장] [취소]                       │
└─────────────────────────────────────┘
```

---

### 📍 **8단계: 자동 삭제 (3시간 후)**

#### 시간 경과:
```
2025-10-01 12:30:00  업로드 (expires_at = 15:30:00)
2025-10-01 13:00:00  Cron: cleanup task 실행 → 만료 안 됨
2025-10-01 14:00:00  Cron: cleanup task 실행 → 만료 안 됨
2025-10-01 15:00:00  Cron: cleanup task 실행 → 만료 안 됨
2025-10-01 16:00:00  Cron: cleanup task 실행 → 만료됨! 삭제
```

#### Cleanup Task 실행:

```ruby
# lib/tasks/cleanup.rake
namespace :cleanup do
  desc "만료된 업로드 삭제"
  task expired_uploads: :environment do
    deleted_count = 0

    # Upload.expired: 만료된 것만 조회
    # scope :expired, -> { where('expires_at < ?', Time.current) }
    Upload.expired.find_each do |upload|
      # upload.download_id = "ABC12"

      Rails.logger.info "만료된 업로드 삭제: #{upload.download_id}"

      # 1. 실제 파일 삭제 (storage/에서)
      upload.files.purge
      # → storage/xy/z1/xyz123abc... 파일 삭제
      # → active_storage_blobs, active_storage_attachments 레코드 삭제

      # 2. Upload 레코드 삭제
      upload.destroy
      # → uploads 테이블에서 id=1 레코드 삭제

      deleted_count += 1
    end

    puts "#{deleted_count}개의 만료된 업로드를 삭제했습니다."
    Rails.logger.info "cleanup:expired_uploads 완료 - #{deleted_count}개 삭제"
  end
end
```

#### Cron 설정 (서버):

```bash
# /etc/crontab 또는 crontab -e
# 매시간 정각에 실행
0 * * * * cd /app && rails cleanup:expired_uploads >> /var/log/cleanup.log 2>&1
```

#### 삭제 후:

```
# uploads 테이블: 레코드 없음
SELECT * FROM uploads WHERE download_id = 'ABC12';
-- (Empty set)

# storage/ 폴더: 파일 없음
ls storage/xy/z1/
-- (No such file or directory)
```

#### 만료 후 접속 시:

```
http://tempbox.com/ABC12 접속

┌─────────────────────────────────────┐
│  ⏰ 파일이 만료되었습니다            │
│                                     │
│  이 파일은 보관 기간이 지나           │
│  삭제되었습니다                      │
│                                     │
│  [ 🏠 홈으로 돌아가기 ]              │
└─────────────────────────────────────┘
```

---

## 6. 주요 기능 상세 분석

### 6.1 인증 시스템 (2단계 인증)

#### 왜 2단계 인증인가?

```
1단계: 이메일 화이트리스트 검증
       ↓
       허용된 사용자인지 확인

2단계: Telegram 인증 코드
       ↓
       본인 확인 (휴대폰 인증과 유사)
```

**보안 효과**:
- 이메일만 알아도 로그인 불가
- Telegram 앱에 접근 가능한 본인만 로그인 가능

#### 세션 기반 인증

```ruby
# 세션이란?
# - 서버가 브라우저를 식별하는 방법
# - Rails는 암호화된 쿠키에 세션 저장

# 로그인 전
session = {}

# 로그인 후
session = {
  user_email: "dev@company.com"
}

# 모든 요청마다 브라우저가 이 쿠키를 서버로 전송
# 서버는 쿠키를 복호화해서 user_email 확인
```

#### 세션 vs JWT

| 방식 | 저장 위치 | 장점 | 단점 |
|------|-----------|------|------|
| 세션 (우리) | 서버(암호화 쿠키) | 간단, Rails 기본 | Scale-out 시 세션 공유 필요 |
| JWT | 클라이언트(토큰) | Stateless, Scale-out 쉬움 | 토큰 크기 큼, 무효화 어려움 |

**우리는 왜 세션을 선택했나?**
- 단일 서버 운영 (Scale-out 계획 없음)
- Rails 기본 기능 활용 (추가 Gem 불필요)
- 간단한 구현

### 6.2 파일 저장 (ActiveStorage)

#### ActiveStorage란?

```
Rails의 파일 저장 라이브러리
- 파일을 쉽게 업로드/다운로드
- DB에는 메타정보만 저장
- 실제 파일은 storage/ 폴더 또는 S3 등에 저장
```

#### has_many_attached 동작 원리

```ruby
# app/models/upload.rb
class Upload < ApplicationRecord
  has_many_attached :files
end

# 이 한 줄이 하는 일:
# 1. upload.files 메서드 생성
# 2. upload.files.attach(파일) 메서드 생성
# 3. upload.files.purge 메서드 생성
# 4. active_storage_blobs, active_storage_attachments와 자동 연결
```

#### 파일 저장 경로

```
storage/
└── xy/              ← key의 첫 2글자
    └── z1/          ← key의 3-4번째 글자
        └── xyz123abc456def789...  ← 전체 key (파일명)
```

**왜 이렇게 복잡하게?**
- 한 폴더에 파일이 너무 많으면 성능 저하
- 분산 저장으로 성능 개선

#### 파일 접근 흐름

```ruby
# 1. Upload 찾기
upload = Upload.find_by(download_id: "ABC12")

# 2. 첨부된 파일들 가져오기
upload.files
# → [ActiveStorage::Attached::One, ...]

# 3. 각 파일 정보
upload.files.each do |file|
  file.filename      # "report.pdf"
  file.byte_size     # 52428800
  file.content_type  # "application/pdf"
  file.download      # 실제 파일 데이터 (바이너리)
end
```

### 6.3 ZIP 파일 생성

#### 메모리 vs 디스크

**❌ 나쁜 방법 (디스크 사용)**:
```ruby
# 1. 임시 파일 생성
temp_file = "/tmp/ABC12.zip"

# 2. ZIP 파일 쓰기
Zip::File.open(temp_file, Zip::File::CREATE) do |zip|
  upload.files.each do |file|
    zip.add(file.filename.to_s, file.download)
  end
end

# 3. 파일 읽어서 전송
send_file temp_file

# 4. 파일 삭제
File.delete(temp_file)

# 문제점:
# - 디스크 I/O 느림
# - 동시 요청 시 디스크 부족 가능
# - 파일 삭제 안 하면 디스크 낭비
```

**✅ 좋은 방법 (메모리 사용, 우리 방식)**:
```ruby
# 메모리 버퍼에 ZIP 생성
zip_data = Zip::OutputStream.write_buffer do |zip|
  upload.files.each do |file|
    zip.put_next_entry(file.filename.to_s)
    zip.write file.download
  end
end.string

# 바로 전송
send_data zip_data

# 장점:
# - 빠름 (메모리 I/O)
# - 디스크 공간 절약
# - 정리 불필요
```

#### send_data vs send_file

| 메서드 | 용도 | 예시 |
|--------|------|------|
| `send_data` | 메모리의 데이터 전송 | ZIP 바이너리 |
| `send_file` | 디스크의 파일 전송 | /tmp/ABC12.zip |

### 6.4 자동 삭제 시스템

#### Cron이란?

```
Linux/Unix의 스케줄러
- 정해진 시간에 명령어 자동 실행
- 예: 매일 자정에 백업, 매시간 로그 정리
```

#### Cron 표현식

```bash
# ┌───────── 분 (0 - 59)
# │ ┌─────── 시 (0 - 23)
# │ │ ┌───── 일 (1 - 31)
# │ │ │ ┌─── 월 (1 - 12)
# │ │ │ │ ┌─ 요일 (0 - 7, 0과 7은 일요일)
# │ │ │ │ │
# * * * * * 실행할 명령어

# 예시:
0 * * * *     # 매시간 정각 (13:00, 14:00, ...)
*/10 * * * *  # 10분마다 (13:00, 13:10, 13:20, ...)
0 0 * * *     # 매일 자정
0 9 * * 1     # 매주 월요일 9시
```

#### 우리 설정:

```bash
# 매시간 정각에 실행
0 * * * * cd /app && rails cleanup:expired_uploads >> /var/log/cleanup.log 2>&1

# 설명:
# 0 * * * *              매시간 0분
# cd /app                프로젝트 디렉토리로 이동
# &&                     그리고
# rails cleanup:...      rake task 실행
# >> /var/log/...        출력을 로그 파일에 추가
# 2>&1                   에러도 같은 파일에 기록
```

#### find_each의 중요성

```ruby
# ❌ 나쁜 예
Upload.expired.each do |upload|
  upload.destroy
end
# 만료된 레코드가 10,000개면?
# → 10,000개를 모두 메모리에 로드 → 메모리 부족!

# ✅ 좋은 예
Upload.expired.find_each do |upload|
  upload.destroy
end
# 1,000개씩 나눠서 처리
# → 메모리 사용량 일정 유지
```

---

## 7. 코드 수정 실습

### 7.1 간단한 수정: 최대 파일 개수 변경

**요구사항**: 최대 파일 개수를 20개 → 30개로 변경

#### 수정할 파일들:

**1. app/models/upload.rb (검증 로직)**

```ruby
# 현재:
validates :file_count, presence: true,
          numericality: { greater_than: 0, less_than_or_equal_to: 20 }

# 변경 후:
validates :file_count, presence: true,
          numericality: { greater_than: 0, less_than_or_equal_to: 30 }
```

**2. app/controllers/uploads_controller.rb (컨트롤러 검증)**

```ruby
# 현재:
if files.size > 20
  flash.now[:alert] = "파일은 최대 20개까지 업로드 가능합니다."

# 변경 후:
if files.size > 30
  flash.now[:alert] = "파일은 최대 30개까지 업로드 가능합니다."
```

**3. app/views/uploads/new.html.erb (UI 안내)**

```erb
<!-- 현재: -->
<p class="text-xs text-gray-500 mt-2">
  최대 20개 파일, 개별 100MB, 전체 500MB
</p>

<!-- 변경 후: -->
<p class="text-xs text-gray-500 mt-2">
  최대 30개 파일, 개별 100MB, 전체 500MB
</p>
```

**4. test/controllers/uploads_controller_test.rb (테스트 수정)**

```ruby
# 현재:
test "should reject when too many files" do
  files = Array.new(21) { fixture_file_upload('test.txt', 'text/plain') }

# 변경 후:
test "should reject when too many files" do
  files = Array.new(31) { fixture_file_upload('test.txt', 'text/plain') }
```

**5. test/models/upload_test.rb (모델 테스트 수정)**

```ruby
# 현재:
test "file_count 검증" do
  upload.file_count = 21
  assert_not upload.save
end

# 변경 후:
test "file_count 검증" do
  upload.file_count = 31
  assert_not upload.save
end
```

#### 테스트 실행:

```bash
rails test

# 모든 테스트 통과하면 성공!
```

### 7.2 중간 난이도: 보관 기간 옵션 추가

**요구사항**: 48시간(2일) 보관 옵션 추가

#### 수정할 파일:

**1. app/views/uploads/new.html.erb**

```erb
<%= f.select :expires_in,
    options_for_select([
      ['1시간', 1],
      ['3시간', 3],
      ['6시간', 6],
      ['12시간', 12],
      ['24시간', 24],
      ['48시간', 48]  ← 추가!
    ], 1),
```

**끝!** (다른 코드는 수정 불필요)

**왜?**
- Upload 모델의 `set_expires_at` 메서드가 자동으로 처리
- 48시간도 `48.hours.from_now`로 계산됨

#### 테스트:

```bash
# 브라우저에서 테스트
# 1. 업로드 페이지 접속
# 2. 보관 기간 드롭다운에서 "48시간" 확인
# 3. 파일 업로드 후 만료 시간 확인
```

### 7.3 고급: 다운로드 횟수 제한

**요구사항**: 각 파일은 최대 3번만 다운로드 가능

#### 필요한 작업:

**1. DB 마이그레이션 (컬럼 추가)**

```bash
rails generate migration AddDownloadCountToUploads download_count:integer
```

```ruby
# db/migrate/YYYYMMDDHHMMSS_add_download_count_to_uploads.rb
class AddDownloadCountToUploads < ActiveRecord::Migration[7.1]
  def change
    add_column :uploads, :download_count, :integer, default: 0, null: false
  end
end
```

```bash
rails db:migrate
```

**2. app/models/upload.rb (검증 추가)**

```ruby
class Upload < ApplicationRecord
  # 기존 코드...

  # 다운로드 가능 여부
  def downloadable?
    !expired? && download_count < 3
  end
end
```

**3. app/controllers/downloads_controller.rb (다운로드 횟수 증가)**

```ruby
def download
  if @upload.expired?
    redirect_to download_path(@upload.download_id),
                alert: "파일이 만료되었습니다."
    return
  end

  # 추가: 다운로드 횟수 확인
  unless @upload.downloadable?
    redirect_to download_path(@upload.download_id),
                alert: "다운로드 횟수를 초과했습니다."
    return
  end

  zip_data = generate_zip(@upload)

  # 추가: 다운로드 횟수 증가
  @upload.increment!(:download_count)

  send_data zip_data,
            type: 'application/zip',
            filename: "#{@upload.download_id}.zip",
            disposition: 'attachment'
end
```

**4. app/views/downloads/show.html.erb (남은 횟수 표시)**

```erb
<!-- 추가 -->
<div class="bg-yellow-50 border border-yellow-200 rounded-lg p-4 mb-6">
  <p class="text-sm text-yellow-800">
    📊 다운로드 가능 횟수: <%= 3 - @upload.download_count %>회 남음
  </p>
</div>
```

**5. 테스트 추가**

```ruby
# test/models/upload_test.rb
test "downloadable? 메서드" do
  upload = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)

  # 0회: 다운로드 가능
  assert upload.downloadable?

  # 3회 다운로드 후: 불가능
  upload.update!(download_count: 3)
  assert_not upload.downloadable?
end

# test/controllers/downloads_controller_test.rb
test "should reject when download limit exceeded" do
  @upload.update!(download_count: 3)

  get download_file_path(@upload.download_id)
  assert_redirected_to download_path(@upload.download_id)
  assert_match /횟수를 초과/, flash[:alert]
end
```

---

## 8. 자주 묻는 질문

### Q1. download_id는 어떻게 중복되지 않나요?

**A**: `generate_download_id` 메서드가 중복 체크를 합니다.

```ruby
def generate_download_id
  loop do
    self.download_id = SecureRandom.alphanumeric(5).upcase
    break unless Upload.exists?(download_id: download_id)
    # 중복이면 다시 생성
  end
end
```

**확률 계산**:
- 5자리 (A-Z0-9): 36^5 = 60,466,176 가지
- 1,000개 업로드 시 중복 확률: 0.0016% (거의 없음)
- 만약 중복되면 자동으로 다시 생성

### Q2. 파일이 정말 완전히 삭제되나요?

**A**: 네, 3곳에서 모두 삭제됩니다.

```ruby
upload.files.purge    # 1. storage/ 폴더에서 삭제
                      # 2. active_storage_blobs 삭제
                      # 3. active_storage_attachments 삭제
upload.destroy        # 4. uploads 테이블에서 삭제
```

### Q3. 대용량 파일(1GB)도 처리 가능한가요?

**A**: 현재 설정으로는 불가능합니다.

**제한 사항**:
- 개별 파일: 최대 100MB
- 전체: 최대 500MB

**변경 방법**:
- `app/controllers/uploads_controller.rb`의 검증 로직 수정
- `app/models/upload.rb`의 validates 수정
- 웹 서버(nginx) 설정 수정 필요 (client_max_body_size)
- 메모리 고려 (ZIP 생성 시 메모리 사용)

### Q4. 세션은 언제 만료되나요?

**A**: Rails 기본 설정은 브라우저 종료 시입니다.

```ruby
# config/initializers/session_store.rb (생성 필요)
Rails.application.config.session_store :cookie_store,
  key: '_tempbox_session',
  expire_after: 24.hours  # 24시간 후 만료
```

### Q5. Telegram 없이 이메일로만 인증 가능한가요?

**A**: 네, 코드 수정으로 가능합니다.

```ruby
# app/controllers/sessions_controller.rb
def create
  # ...기존 검증...

  # Telegram 대신 이메일로 코드 발송
  if EmailService.send_auth_code(email, code)  # 새로 만들어야 함
    redirect_to verify_path
  else
    # ...
  end
end
```

**EmailService 예시**:
```ruby
# app/services/email_service.rb
class EmailService
  def self.send_auth_code(email, code)
    # ActionMailer 사용
    AuthMailer.send_code(email, code).deliver_now
  end
end
```

### Q6. 파일을 S3에 저장할 수 있나요?

**A**: 네, ActiveStorage 설정만 변경하면 됩니다.

```ruby
# config/storage.yml
amazon:
  service: S3
  access_key_id: <%= ENV['AWS_ACCESS_KEY_ID'] %>
  secret_access_key: <%= ENV['AWS_SECRET_ACCESS_KEY'] %>
  region: ap-northeast-2
  bucket: tempbox-files

# config/environments/production.rb
config.active_storage.service = :amazon
```

### Q7. 테스트는 어떻게 작성하나요?

**A**: 3단계로 생각하세요.

```ruby
# 1. Arrange (준비)
upload = Upload.create!(expires_in: 1, file_count: 1, total_size: 1.megabyte)

# 2. Act (실행)
result = upload.expired?

# 3. Assert (검증)
assert_not result
```

**컨트롤러 테스트**:
```ruby
# 1. 요청 보내기
get download_path("ABC12")

# 2. 응답 검증
assert_response :success
assert_select "h1", "파일 다운로드"
```

### Q8. 로그는 어디서 확인하나요?

**A**: `log/` 폴더에 있습니다.

```bash
# 개발 환경
tail -f log/development.log

# 프로덕션 환경
tail -f log/production.log

# 특정 문자열 검색
grep "Telegram" log/development.log
```

### Q9. 코드를 수정했는데 반영이 안 돼요.

**A**: Rails 서버를 재시작하세요.

```bash
# Docker Compose 사용 시
docker compose restart web

# 로컬 개발 시
# Ctrl + C로 중단 후 다시 rails server
```

**재시작 불필요한 경우**:
- View 파일 (*.html.erb) 수정
- CSS/JavaScript 수정

**재시작 필요한 경우**:
- Controller, Model 수정
- routes.rb 수정
- config/ 폴더 수정

### Q10. Git 커밋 메시지는 어떻게 작성하나요?

**A**: Conventional Commits 규칙을 따릅니다.

```bash
# 형식
<type>: <제목>

<본문>

# 예시
feat: 다운로드 횟수 제한 기능 추가

- download_count 컬럼 추가
- downloadable? 메서드 구현
- 다운로드 시 횟수 증가 로직
- UI에 남은 횟수 표시

# type 종류
feat:     새 기능
fix:      버그 수정
docs:     문서 수정
style:    코드 포맷팅 (기능 변경 없음)
refactor: 리팩토링
test:     테스트 추가/수정
chore:    빌드 설정, 패키지 업데이트
```

---

## 9. 다음 학습 단계

### 단계 1: 코드 읽기 (1주차)
- [ ] routes.rb 완전히 이해하기
- [ ] Upload 모델 모든 메서드 이해하기
- [ ] SessionsController 흐름 파악하기

### 단계 2: 작은 기능 추가 (2주차)
- [ ] 파일 개수 제한 변경해보기
- [ ] 보관 기간 옵션 추가해보기
- [ ] UI 텍스트 수정해보기

### 단계 3: 중간 기능 추가 (3-4주차)
- [ ] 다운로드 횟수 제한 구현
- [ ] 비밀번호 보호 기능 추가
- [ ] 다운로드 이력 기록

### 단계 4: 복잡한 기능 추가 (5-6주차)
- [ ] 파일 미리보기 (이미지, PDF)
- [ ] 압축 없이 개별 다운로드
- [ ] 업로드 진행률 표시 (Progress Bar)

### 단계 5: 성능 최적화 (7-8주차)
- [ ] 캐싱 추가 (Redis)
- [ ] 백그라운드 작업 (Sidekiq)
- [ ] DB 인덱스 최적화

---

## 10. 유용한 링크

### 공식 문서
- [Ruby on Rails Guides](https://guides.rubyonrails.org/) - Rails 공식 가이드
- [ActiveStorage Overview](https://guides.rubyonrails.org/active_storage_overview.html) - 파일 업로드
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) - 테스트 작성

### 커뮤니티
- [Stack Overflow](https://stackoverflow.com/questions/tagged/ruby-on-rails) - 질문/답변
- [Rails Forum](https://discuss.rubyonrails.org/) - 토론
- [Reddit r/rails](https://www.reddit.com/r/rails/) - 커뮤니티

### 도구
- [RubyDoc](https://ruby-doc.org/) - Ruby API 문서
- [Rails API](https://api.rubyonrails.org/) - Rails API 문서
- [RegExr](https://regexr.com/) - 정규표현식 테스트

---

## 마치며

이 문서를 처음부터 끝까지 읽고 실습을 따라했다면, TempBox 프로젝트의 **70-80%**를 이해한 것입니다!

**다음 단계**:
1. 실제로 코드를 수정해보세요 (작은 것부터!)
2. 에러를 두려워하지 마세요 (Git으로 되돌릴 수 있습니다)
3. 모르는 것이 있으면 코드의 주석을 다시 읽어보세요
4. 그래도 모르겠으면 시니어 개발자에게 질문하세요

**질문할 때 꿀팁**:
```
❌ 나쁜 질문: "이거 왜 안 돼요?"
✅ 좋은 질문:
   "app/controllers/uploads_controller.rb의 46번째 줄에서
    files.attach를 실행했는데 NoMethodError가 발생합니다.
    로그를 보니 files가 nil인 것 같은데,
    왜 params[:upload][:files]가 nil일까요?"
```

**화이팅! 🚀**

---

**문서 작성일**: 2025-10-01
**작성자**: Claude
**문서 버전**: 1.0
**대상**: 신입 개발자 (Rails 초급~중급)
