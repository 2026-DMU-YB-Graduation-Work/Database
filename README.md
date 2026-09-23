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

2026-09-08 19:42:54에 확인한 부분 갱신 DB에는 `migrate_partial_20260908.sql`을
사용한다. 이 전용 파일은 `robots.usage_status`, `missions` 주소 필드, `zones`,
`posx`/`pos_x`가 이미 공존하는 첨부 스키마 기준이며 다른 DB에 일반 적용하지 않는다.
모든 백엔드 쓰기 작업을 중단하고 데이터 포함 백업에 성공한 뒤 정확히 한 번 적용한다.
MySQL DDL은 자동 커밋되므로 오류 시 재실행하거나 `--force`로 계속하지 않는다.
기존 승인 상태와 배정을 보존하고 과거 좌표는 현재 좌표가 NULL일 때만 채운다.
기존 mission/좌표 컬럼은 보존하며, 과거 센서의 robot_id는 추정하지 않고 NULL로 둔다.
기존 로봇은 OFFLINE, hardware_ready=FALSE, movement_inhibited=TRUE로 이관한다.
video_url의 빈 문자열은 미설정 표시다. 실제 Jetson 주소를 등록해야 영상이 동작하며,
이동 잠금은 기존 안전 STOP 확인 절차로 해제한다. 사용자 name은 username의 앞 100자로
초기화하므로 운영자가 실제 표시 이름을 갱신한다. last_operator/last_robot_id는 과거
배정을 추정하지 않고 NULL로 둔다.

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

환경 참고 우선순위 기능을 배포하기 전에 기존 최신 스키마에는
`migrate_detection_priority_20260917.sql`을 백업 후 한 번 적용하고,
`migrate_environment_time_20260922.sql`을 한 번 적용한다. 첫 migration이 이미 적용된 DB에는
두 번째만 적용한다. 새 데이터베이스의 `ares_db_survivor_marks.sql`에는 두 migration의
컬럼이 모두 있으므로 migration을 추가 실행하지 않는다.
이 저장소 작업에서는 운영 DB에 migration을 실행하지 않았다.

`survivor_marks`의 `priority_score/status/reason/model`과
`environment_temperature/humidity/gas_level/gas_unit/measured_at/dht_measured_at`은 탐지 시점 스냅샷이다.
`environment_measured_at`은 센서 프레임 시각을 유지하며, `environment_dht_measured_at`은
프레임 시각에서 Arduino `dht11.sampleAgeMs`를 뺀 온습도 읽기 추정 시각이다.
온습도 시각도 탐지 이전 5초 이내여야 하며, 측정 나이가 누락된 구형 센서는
0ms로 추정하지 않고 `MISSING_ENVIRONMENT_TIME`으로 평가 대기한다.
Pi 프레임 수신 시각 기준 추정값이므로 직렬 전송 지연을 완전히 제거하지는 않는다.
같은 로봇·미션의 측정이 탐지 이전 5초 이내이고 수신도 현재 5초 이내인 경우에만 계산한다.
로봇별 최대 64개 센서 이력에서 선택하며, 탐지의 `positionMeasuredAt`가 제공되면 같은 시각의
환경값을 사용한다. 위치와 환경의 시점이 다르면 다른 샘플로 대체해 계산하지 않는다.
부족하거나 호환되지 않는 센서 값은 미평가(NULL score)로 남으며 0점으로 바꾸지 않는다.
기존 기록은 현재 센서로 소급 계산하지 않으며 eventId 재전송도 저장된 스냅샷을 유지한다.
점수는 비의료 환경 참고값(0~100)이며 생존율/임상 구조 순위를 뜻하지 않는다.
기본 ADC 0~1023은 보정 전 센서 원시값으로 ppm과 교환해 사용할 수 없다.

`priority_model`에는 `ENVIRONMENT_HEURISTIC_V2:<설정 SHA-256 앞12자리>`를 저장한다.
기존 V1 점수와 근거는 소급 변경하지 않으며 새 온습도 시각 컬럼은 NULL로 유지한다.
지문은 `tempBaseline|tempUpper|humidityBoost|gasBaseline|gasUpper|gasUnit` 순서의
Java double 문자열과 단위를 UTF-8로 해시하며 설정 변경 전후 기록을 구분한다.
기본 예시 기준은 25°C~50°C, 습도 보정 0.2, ADC 0~1023이다. 보정값이 바뀐 모델의
점수는 같은 척도로 해석하지 말고 모델 구분과 실제 환경값을 함께 확인한다.
