# Kafka 점검

## 시작과 연결

`./scripts/run.docker.sh up dev`는 broker가 healthy가 된 뒤 topic 초기화를 실행한다. 실패하면 `./scripts/run.docker.sh logs dev`로 원인을 확인한다. `ps`와 `topics`로 상태와 ISR을 확인한다.

- 호스트 앱: `localhost:9092`
- 같은 Docker host의 공유 네트워크: `kafka-server-dev:19092`
- 별도 서버: 해당 서버의 `KAFKA_ADVERTISED_HOST:KAFKA_HOST_PORT`

접속 직후 연결이 끊기면 bootstrap 주소뿐 아니라 broker가 반환하는 advertised 주소까지 클라이언트에서 접근 가능한지 확인한다. 다른 컨테이너에서 `localhost:9092`는 해당 컨테이너 자신을 가리킨다.

## 송수신

`./scripts/smoke-test.sh dev`는 임시 topic에 고유 문자열을 한 건 발행하고 동일 문자열을 소비한 뒤 해당 테스트 topic만 제거한다. 실제 문서 topic에 검증 메시지를 쓰지 않는다.

문서 이벤트를 직접 읽으려면 다음 명령을 사용한다.

```bash
docker exec central-kafka-dev /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:19092 --topic document.events.v1 --from-beginning --property print.key=true
```

consumer group의 지연은 다음 명령으로 확인한다.

```bash
docker exec central-kafka-dev /opt/kafka/bin/kafka-consumer-groups.sh --bootstrap-server localhost:19092 --all-groups --describe
```

## 저장과 복구

`down` 및 재시작은 데이터 볼륨을 보존한다. 볼륨을 삭제하거나 cluster ID를 바꾸지 않는다. 디스크 용량을 점검하고 보존 기간 7일과 실제 유입량에 맞춰 용량을 확보한다. 복제 계수 1이므로 원본 볼륨이 손실되면 Kafka 로그를 복구할 수 없다.

Kafka가 중지된 동안 Editor는 DB 저장과 Outbox 기록을 계속해야 한다. broker 복구 후 relay가 미발행 이벤트를 전달하는지 Editor의 Outbox 미발행 건수와 `published_at`으로 확인한다. Kafka ack 후 DB commit 전에 실패한 이벤트는 중복 전달될 수 있다.

서버가 healthy지만 문서 이벤트가 없으면 Editor 이미지에 Outbox 코드가 포함되었는지, Outbox 테이블이 있는지, `DOCUMENTS_EVENTS_RELAY_ENABLED=true`인지 확인한다. 이 프로젝트는 기존 Editor 컨테이너의 이미지나 설정을 자동으로 교체하지 않는다.
