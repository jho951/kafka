#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
COMMAND=${1:-up}
TARGET_ENV=${2:-dev}
case "$TARGET_ENV" in
  dev|prod) ;;
  *) echo "환경은 dev 또는 prod를 사용하세요." >&2; exit 1 ;;
esac
case "$COMMAND" in
  up|down|restart|logs|ps|config|topics|init-topic) ;;
  *) echo "사용법: $0 [up|down|restart|logs|ps|config|topics|init-topic] [dev|prod]" >&2; exit 1 ;;
esac

ENV_FILE=${ENV_FILE:-$ROOT_DIR/env.docker.$TARGET_ENV}
if [ ! -f "$ENV_FILE" ]; then
  echo "설정 파일이 없습니다: $ENV_FILE (prod는 env.docker.prod.example을 복사하세요.)" >&2
  exit 1
fi

compose() {
  docker compose --env-file "$ENV_FILE" -p "${KAFKA_COMPOSE_PROJECT:-kafka-service-$TARGET_ENV}" \
    -f "$ROOT_DIR/docker/compose.yml" -f "$ROOT_DIR/docker/$TARGET_ENV/compose.yml" "$@"
}

case "$COMMAND" in
  up)
    compose config --quiet
    NETWORK_NAME=$(compose config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["networks"]["service-shared"]["name"])')
    if ! docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
      docker network create "$NETWORK_NAME" >/dev/null
    fi
    compose up -d --wait --wait-timeout 240 kafka
    compose run --rm --no-deps topic-init
    ;;
  down) compose down ;;
  restart) compose restart kafka ;;
  logs) compose logs -f --tail 100 kafka ;;
  ps) compose ps ;;
  config) compose config --quiet ;;
  topics) compose exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:19092 --describe ;;
  init-topic) compose run --rm topic-init ;;
esac
