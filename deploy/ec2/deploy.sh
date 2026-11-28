#!/bin/sh
set -eu
ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ENV_FILE=${ENV_FILE:-$ROOT_DIR/.env.production}
ACTION=${1:-up}
case "$ACTION" in up|config|ps|logs) ;; *) echo "사용법: $0 [up|config|ps|logs]" >&2; exit 1 ;; esac
if [ ! -f "$ENV_FILE" ]; then
  echo ".env.production.example을 .env.production으로 복사하고 실제 private IP/DNS를 설정하세요." >&2
  exit 1
fi
compose() {
  docker compose --env-file "$ENV_FILE" -p kafka-service-prod -f "$ROOT_DIR/docker-compose.yml" "$@"
}
case "$ACTION" in
  up)
    compose config --quiet
    NETWORK_NAME=$(compose config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["networks"]["service-shared"]["name"])')
    if ! docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
      docker network create "$NETWORK_NAME" >/dev/null
    fi
    compose pull kafka topic-init
    compose up -d --wait --wait-timeout 240 kafka
    compose run --rm --no-deps topic-init
    ;;
  config) compose config --quiet ;;
  ps) compose ps ;;
  logs) compose logs -f --tail 100 kafka ;;
esac
