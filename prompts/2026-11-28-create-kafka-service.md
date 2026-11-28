# 2026-11-28 독립 Kafka 서버 생성

- 요청: 에디터가 사용할 Kafka 서버를 별도 프로젝트로 생성.
- 구현: KRaft 단일 노드, dev/prod Compose, EC2 배포 파일, 문서 이벤트 topic 초기화, 영속 볼륨, 실행·검증 스크립트.
- 범위: 현재 PC Docker 실행과 검증. 클라우드 인스턴스 생성·원격 배포·consumer 구현은 수행하지 않음.
- 결정: docs/decisions/2026-11-28-independent-kafka-service.md. 기존 프로젝트 REQUIREMENTS 문서는 수정하지 않음.
