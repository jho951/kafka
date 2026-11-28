# 독립 Kafka 서버 프로젝트

## 결정

2026-11-28 사용자 요청에 따라 Kafka를 `editor-service`와 별도 생명주기로 실행하는 `kafka-service`로 구성한다. 기존 `redis-service`의 Docker Compose와 EC2 배포 파일 방식을 따른다.

## 구조와 근거

Kafka 공식 4.1.2 이미지, KRaft 단일 broker/controller, 영속 Docker 볼륨을 사용한다. 개발에서는 host loopback 9092, 같은 host 컨테이너에서는 공유 네트워크 alias 19092, 별도 서버에서는 private endpoint 9092로 연결한다. controller listener는 host에 공개하지 않는다.

초기 서버는 단일 노드로 구성한다. 운영 고가용성을 제공하는 다중 노드 클러스터는 별도 결정과 서버 구성이 필요하다. private network 전용 PLAINTEXT 설정이며 SASL/TLS를 자동으로 구성하지 않는다.

## 메시지 계약

기본 topic은 `document.events.v1`, partition 3, replication factor 1, min ISR 1, delete retention 7일이다. topic 초기화는 재실행 가능하며 기존 topic의 설정이나 partition 수를 바꾸지 않는다. partition 수 변경은 문서 key의 배치와 순서에 영향을 줄 수 있으므로 자동 변경하지 않는다.

Editor DB와 Outbox가 저장의 원본이다. broker 서버 생성만으로 검색·알림 consumer나 실시간 협업 기능이 생기지는 않는다. consumer 구현은 각 후처리 서비스의 책임이다.

## 검증

Shell과 dev/prod/EC2 Compose 설정 검증, 실제 Kafka healthcheck, topic 생성, 별도 테스트 topic의 produce/consume으로 확인한다. 개발 endpoint는 host metadata 조회로도 검증한다. 운영 EC2 생성과 배포는 수행하지 않는다.
