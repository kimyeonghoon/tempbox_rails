# TempBox Rails

임시 파일 공유 서비스

## Ruby 버전

- Ruby 3.2.9
- Rails 7.1.0

## 시스템 의존성

- PostgreSQL
- Docker & Docker Compose

## 설정

### 개발 환경

```bash
# Docker Compose로 실행
docker compose up

# 데이터베이스 생성 및 마이그레이션
docker compose exec web rails db:create db:migrate

# 테스트 실행
docker compose exec web rails test
```

## 주요 기능

- 파일 업로드 (최대 20개, 개별 100MB, 전체 500MB)
- 보관 기간 선택 (1~24시간)
- ZIP 압축 다운로드
- 자동 만료 및 삭제

## 자동 삭제 스케줄러

만료된 파일을 자동으로 삭제하려면 cron을 설정하세요:

```bash
# crontab -e
*/10 * * * * cd /path/to/app && RAILS_ENV=production bundle exec rails cleanup:expired_uploads >> log/cleanup.log 2>&1
```

또는 수동 실행:

```bash
docker compose exec web rails cleanup:expired_uploads
```

## 환경변수

### ALLOWED_EMAILS (선택)

화이트리스트에 등록된 이메일만 로그인 허용:

```bash
# .env 파일 또는 환경변수
ALLOWED_EMAILS=user1@example.com,user2@example.com,admin@example.com
```

설정하지 않으면 모든 이메일 허용.

## 배포

1. 환경변수 설정 (ALLOWED_EMAILS)
2. `docker compose up -d`
3. `docker compose exec web rails db:migrate`
4. cron 설정 (자동 삭제)
