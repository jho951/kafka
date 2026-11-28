# 2026-11-28 배포 설정과 로컬 에디터 연결
- 요청: EC2 배포 설정을 준비하고 로컬 Editor를 Kafka에 연결. GitHub jho951/kafka 저장소 연결.
- 변경: 소스 없는 EC2 배포용 deploy.sh와 검증 절차 추가. 기존 private endpoint·KRaft·영속 볼륨 정책 유지.
- 검증: 배포 스크립트 구문, Compose 설정 및 기존 dev/prod와 EC2 설정 일치 여부 확인.
- 실제 클라우드 생성·원격 EC2 배포는 수행하지 않음. GitHub에는 검증한 Kafka 서버 프로젝트를 반영.
- 결과: 실제 로컬 Editor 저장 HTTP 200, DocumentSaved Kafka 수신, MySQL Outbox published_at 확인 완료. 전용 테스트 문서 정리 완료.
