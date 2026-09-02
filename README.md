# Database setup

Spring은 운영 환경에서 스키마를 자동 변경하지 않고 `validate`만 수행한다.

새 데이터베이스는 아래 순서로 SQL 파일을 실행한다.

1. `ares_db_users.sql`
2. `ares_db_robots.sql`
3. `ares_db_missions.sql`
4. `ares_db_zones.sql`
5. `ares_db_sensor_logs.sql`
6. `ares_db_survivor_marks.sql`

2026-05-03 최초 dump 구조의 기존 데이터베이스는 백업 후
`migrate_existing_20260702.sql`을 정확히 한 번 실행한다. 이 파일은 부분 실행 또는
재실행용이 아니다. 완료 후 각 로봇의 `video_url`을 실제 Jetson Nano 분석 영상
주소(`http(s)://<Jetson-Nano-IP>:5001/video_feed`)로 수정한다. Raspberry Pi의
원본 영상 주소(`:5000`)를 등록하면 YOLO 분석 결과가 프론트에 전달되지 않는다.
개별 스키마 파일은 기존 테이블을 삭제하지 않는다.

`robots.movement_inhibited`는 안전 STOP interlock이다. STOP 발행 전에 별도 트랜잭션으로
`TRUE`를 저장하고 동일 STOP의 `APPLIED`가 확인된 경우에만 `FALSE`로 되돌린다. 따라서
FAILED, timeout, broker/DB 장애 뒤 Spring이 재시작돼도 이동과 신규 배정은 계속 거부된다.
legacy migration은 모든 기존 로봇을 `TRUE`로 시작시키므로 실제 상태 재확인과 안전 STOP
성공 전에는 움직이지 않는다.

현재 `sensor_logs`는 `robot_id`를 저장하고 `(robot_id, timestamp)` unique key로
동일 장치 측정의 QoS 재전송을 영속적으로 차단한다. 기존 이력은 측정 당시 로봇을
증명할 수 없으므로 migration에서 `robot_id=NULL`을 유지하며, 신규 애플리케이션
insert부터 robotId가 필수다.

`survivor_marks.event_id`도 unique key이며 Jetson의 bbox, frame 크기와 위치 출처를
함께 보존한다. eventId가 없는 구형 producer는 기존 시간·거리 중복 판정을 사용한다.

과거 `survival_rate` 값은 의료 판단에 사용되지 않도록 마이그레이션 과정에서
`legacy_survival_rate`로 이름을 바꾸며 API와 화면에는 노출하지 않는다.
