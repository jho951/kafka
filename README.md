# Kafka Service

기존 애플리케이션과 독립적으로 실행하는 중앙 Kafka 서버다. Apache Kafka 공식 이미지 `apache/kafka:4.1.2`의 KRaft 단일 노드를 사용한다. Spring Boot 애플리케이션이나 ZooKeeper 서버는 추가하지 않는다.

## 실행

Docker Engine과 Compose v2, Python 3가 필요하다.

```bash
./scripts/validate.sh
./scripts/run.docker.sh up dev
./scripts/run.docker.sh ps dev
./scripts/smoke-test.sh dev
python3 scripts/check-endpoint.py localhost 9092
```

`up`은 Kafka의 healthcheck 완료를 기다리고 `document.events.v1` topic을 생성한다. 이미 존재하는 topic은 덮어쓰지 않는다. 기본 topic은 partition 3개, replication factor 1, 보존 기간 7일이며 자동 topic 생성은 비활성화한다.

## 에디터 연결

현재 PC에서 Editor를 직접 실행할 때:

```dotenv
KAFKA_BOOTSTRAP_SERVERS=localhost:9092
DOCUMENTS_EVENTS_TOPIC=document.events.v1
DOCUMENTS_EVENTS_RELAY_ENABLED=true
```

같은 Docker host의 `service-backbone-shared` 네트워크에 있는 Editor 컨테이너는 `KAFKA_BOOTSTRAP_SERVERS=kafka-server-dev:19092`를 사용한다. `editor-service/docker/dev/compose.kafka-external.yml` 오버레이로 설정할 수 있다. Editor의 새 Outbox 코드를 포함한 이미지와 Outbox 테이블이 준비되어 있어야 한다.

이 서버를 사용할 때 Editor 프로젝트의 내장 Kafka 오버레이 `compose.kafka.yml`은 함께 실행하지 않는다. 두 방식은 기본 host 포트가 같고 서로 다른 Kafka 데이터 저장소를 사용한다.

## 구조

- `docker/compose.yml`: broker, topic 초기화, 볼륨, 공유 네트워크
- `docker/dev/compose.yml`: localhost 포트 바인딩
- `docker/prod/compose.yml`: 명시적인 private IP/DNS 입력
- `env.docker.dev`: 개발용 기본 설정
- `env.docker.prod.example`: 별도 서버용 설정 예제
- `deploy/ec2/`: 소스 없이 실행할 수 있는 EC2 배포 파일
- `docs/runbook/DEBUG.md`: 상태·메시지·장애 점검

## 별도 서버 실행

```bash
cp env.docker.prod.example env.docker.prod
# KAFKA_BIND_HOST와 KAFKA_ADVERTISED_HOST를 실제 서버 private IP/DNS로 수정
./scripts/run.docker.sh up prod
```

Editor가 다른 EC2에 있으면 `KAFKA_BOOTSTRAP_SERVERS=<Kafka EC2 private DNS/IP>:9092`로 지정한다. Docker alias는 호스트 사이에서 전달되지 않는다. Kafka의 advertised 주소도 반드시 Editor에서 접근 가능한 주소여야 한다.

현재 구성은 private network의 단일 노드 PLAINTEXT 서버다. Security Group은 Editor와 consumer의 private 경로에서만 9092 접근을 허용한다. SASL/TLS 인증이 필요한 환경에서는 해당 구성을 추가해야 한다. 단일 노드 장애 중에는 메시징이 중단되므로 고가용성이 필요하면 별도 서버에 분산한 broker/controller 클러스터로 확장해야 한다.

## 운영

```bash
./scripts/run.docker.sh topics dev
./scripts/run.docker.sh logs dev
./scripts/run.docker.sh restart dev
./scripts/run.docker.sh down dev
```

`down`은 컨테이너만 제거하고 데이터 볼륨을 보존한다. KRaft `KAFKA_CLUSTER_ID`는 기존 볼륨을 재사용하는 동안 변경하지 않는다. `kafka_data` 볼륨은 dev/prod Compose project별로 분리된다. dev와 prod는 기본 host 포트가 같으므로 같은 host에서 동시에 시작하지 않는다.

공식 이미지 설정은 [Apache Kafka Docker 문서](https://kafka.apache.org/41/getting-started/docker/)를 따른다.
