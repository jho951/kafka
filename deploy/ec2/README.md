# EC2 실행

기존 EC2 한 대에 Kafka를 실행하는 배포 파일이다. EC2 생성, 클라우드 비용 발생, 원격 배포를 자동으로 수행하지 않는다.

1. Docker Engine, Compose v2, Python 3가 설치된 서버에 이 디렉터리 파일을 복사한다.
2. `.env.production.example`을 `.env.production`으로 복사한다.
3. `KAFKA_BIND_HOST`는 EC2의 실제 private IP, `KAFKA_ADVERTISED_HOST`는 Editor에서 접근할 private IP/DNS로 설정한다. 초기 데이터 저장 후에는 `KAFKA_CLUSTER_ID`를 유지한다.
4. 9092 포트는 허용된 Editor/consumer의 Security Group에서만 접근하게 한다. controller 9093과 Docker 내부 19092는 host에 공개하지 않는다.
5. 아래 명령으로 설정을 검증하고 Kafka와 topic을 준비한다.

```bash
./deploy.sh config
./deploy.sh up
./deploy.sh ps
```

`deploy.sh up`은 공유 네트워크가 없으면 생성하고 broker healthcheck 후 topic을 초기화한다. 호스트 간 연결은 Docker 네트워크가 아니라 VPC private routing과 private endpoint를 사용한다.

Editor 환경에는 아래 값을 주입하고 새 Outbox 코드를 포함한 앱을 실행한다.

```dotenv
KAFKA_BOOTSTRAP_SERVERS=<Kafka private DNS/IP>:9092
DOCUMENTS_EVENTS_TOPIC=document.events.v1
DOCUMENTS_EVENTS_RELAY_ENABLED=true
```

이 구성은 단일 노드이며 복제 계수는 1이다. 서버 또는 볼륨 장애를 견디는 분산 클러스터가 아니다. 최소 운영 준비 사항은 디스크 용량 감시, 볼륨 복구 계획, 접근 제어와 메시지 backlog 점검이다. SASL/TLS를 구성하기 전에는 신뢰할 수 있는 private network 안에서만 사용한다.
