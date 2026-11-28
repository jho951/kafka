#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TARGET_ENV=${1:-dev}
case "$TARGET_ENV" in dev|prod) ;; *) echo "환경은 dev 또는 prod를 사용하세요." >&2; exit 1 ;; esac
ENV_FILE=${ENV_FILE:-$ROOT_DIR/env.docker.$TARGET_ENV}
compose() {
  docker compose --env-file "$ENV_FILE" -p "${KAFKA_COMPOSE_PROJECT:-kafka-service-$TARGET_ENV}" \
    -f "$ROOT_DIR/docker/compose.yml" -f "$ROOT_DIR/docker/$TARGET_ENV/compose.yml" "$@"
}

SMOKE_TOPIC="kafka-smoke-$(date +%s)-$$"
SMOKE_MESSAGE="kafka-service-smoke-$$"
cleanup() {
  compose exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:19092 --delete --topic "$SMOKE_TOPIC" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

compose exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:19092 --create \
  --topic "$SMOKE_TOPIC" --partitions 1 --replication-factor 1 --config retention.ms=60000 >/dev/null
printf '%s\n' "$SMOKE_MESSAGE" | compose exec -T kafka /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server localhost:19092 --topic "$SMOKE_TOPIC" --producer-property acks=all
RECEIVED=$(compose exec -T kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:19092 --topic "$SMOKE_TOPIC" --from-beginning --max-messages 1 --timeout-ms 20000)
if [ "$RECEIVED" != "$SMOKE_MESSAGE" ]; then
  echo "Kafka 송수신 검증 실패" >&2
  exit 1
fi
echo "Kafka 송수신 검증 통과"
