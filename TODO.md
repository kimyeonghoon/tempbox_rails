# TempBox Rails 전환 작업 TODO

## 프로젝트 개요
Next.js 기반 TempBox를 Ruby on Rails로 전환

### 기존 기능 (Next.js)
- ✅ 파일 업로드: 드래그앤드롭, 파일당 100MB, 총 500MB, 최대 20개
- ✅ 파일 다운로드: ZIP 압축, 5자리 랜덤 ID
- ✅ 자동 삭제: 1~24시간 보관 기간 선택, node-cron 스케줄러
- ✅ 인증: 이메일 화이트리스트 + 텔레그램 인증코드
- ✅ UI: 실시간 진행상태, 만료 카운트다운

---

## 작업 진행 상황

### 1단계: 데이터베이스 스키마 설계
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] `uploads` 모델 생성
  - `download_id` (string, 5자리 랜덤 ID, unique index)
  - `expires_at` (datetime)
  - `file_count` (integer)
  - `total_size` (bigint)
- [ ] ActiveStorage 설정
  - `rails active_storage:install`
  - 파일 첨부 관계 설정
- [ ] 마이그레이션 실행 및 확인

**예상 소요 시간**: 30분

---

### 2단계: 파일 업로드 기능 구현
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] `UploadsController` 생성
  - `new` 액션: 업로드 폼
  - `create` 액션: 파일 처리 및 저장
- [ ] 파일 용량 검증 로직
  - 파일당 100MB 제한
  - 전체 500MB 제한
  - 최대 20개 파일 제한
- [ ] 5자리 랜덤 ID 생성 (중복 방지)
- [ ] ActiveStorage로 파일 첨부
- [ ] 만료 시간 설정 (1~24시간 선택)

**예상 소요 시간**: 2시간

---

### 3단계: 파일 다운로드 기능 구현
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] `DownloadsController` 생성
  - `show` 액션: 다운로드 페이지 (파일 정보 표시)
  - `download` 액션: ZIP 파일 생성 및 전송
- [ ] rubyzip gem 추가 및 설정
- [ ] ZIP 압축 로직 구현
  - 메모리 효율적인 스트리밍
  - 파일명 인코딩 처리
- [ ] 만료 검증 로직
- [ ] 에러 처리 (만료, 없는 ID 등)

**예상 소요 시간**: 2시간

---

### 4단계: 파일 자동 삭제 스케줄러
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] Background Job 라이브러리 선택 및 설정
  - Option A: Sidekiq + Redis
  - Option B: whenever gem (cron)
  - Option C: solid_queue (Rails 7.1+)
- [ ] 만료된 업로드 삭제 Job 생성
  - 만료시간 체크
  - 파일 삭제
  - DB 레코드 삭제
- [ ] 스케줄 설정 (10분마다 실행)
- [ ] 로깅 추가

**예상 소요 시간**: 1.5시간

---

### 5단계: 인증 시스템 구현
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] `AuthController` 생성
  - `new` 액션: 이메일 입력
  - `verify` 액션: 인증코드 확인
- [ ] 이메일 화이트리스트 설정
  - 환경변수 또는 Rails credentials
  - 검증 로직
- [ ] 텔레그램 봇 연동
  - telegram-bot-ruby gem 추가
  - 인증코드 생성 및 발송
  - 인증코드 저장 (Redis 또는 DB)
- [ ] 세션 관리
  - 인증 성공 시 세션 생성
  - before_action으로 인증 체크
- [ ] 차단 로직 (실패 시 10분 차단)

**예상 소요 시간**: 3시간

---

### 6단계: 프론트엔드 UI 구현
**상태**: ⬜ 대기 중

**작업 내용**:
- [ ] Tailwind CSS 설정
  - `tailwindcss-rails` gem 추가
  - 기본 스타일 설정
- [ ] Stimulus 컨트롤러 작성
  - 드래그앤드롭 업로드
  - 파일 미리보기
  - 진행 상태 표시
  - 만료 카운트다운
- [ ] Turbo Frame/Stream 활용
  - 비동기 파일 업로드
  - 실시간 상태 업데이트
- [ ] 반응형 디자인
- [ ] 에러 메시지 UI

**예상 소요 시간**: 4시간

---

## 추가 작업

### 배포 준비
- [ ] 환경변수 설정 문서화
- [ ] Docker 설정 업데이트
- [ ] README.md 업데이트
- [ ] 프로덕션 설정 점검

### 테스트
- [ ] 모델 테스트 (Minitest)
- [ ] 컨트롤러 테스트
- [ ] 시스템 테스트 (파일 업로드/다운로드)
- [ ] 스케줄러 테스트

---

## 필요한 Gem 목록

```ruby
# Gemfile에 추가 예정
gem 'rubyzip'                    # ZIP 압축
gem 'telegram-bot-ruby'          # 텔레그램 연동
gem 'redis'                      # 캐싱, 인증코드 저장
gem 'sidekiq'                    # Background Job (선택)
gem 'tailwindcss-rails'          # CSS 프레임워크

# 개발/테스트
gem 'faker'                      # 테스트 데이터
```

---

## 환경변수 (.env 또는 credentials)

```bash
# 텔레그램
TELEGRAM_BOT_TOKEN=your_bot_token

# 이메일 화이트리스트
ALLOWED_EMAILS=user1@example.com,user2@example.com

# Redis (Sidekiq 사용 시)
REDIS_URL=redis://localhost:6379/0

# 파일 저장소 (프로덕션)
# AWS S3, Google Cloud Storage 등
```

---

## 진행률
- 전체: 0/6 (0%)
- 완료: 0개
- 진행 중: 0개
- 대기 중: 6개

**최종 업데이트**: 2025-10-01
