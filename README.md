# 🗄️ ARES Database Setup

> DB 덤프 파일을 Import하기 번거로운 경우 아래 SQL 스크립트를 그대로 실행하여 동일한 환경을 구성할 수 있습니다.

---

# 📌 Database 생성

```sql
DROP DATABASE IF EXISTS ares_db;
CREATE DATABASE ares_db;
USE ares_db;
```

---

# 👤 Users Table

사용자 계정, 권한 및 승인 상태를 관리합니다.

```sql
CREATE TABLE users (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(10) DEFAULT 'OPERATOR' CHECK (role IN ('ADMIN', 'OPERATOR')),
    status VARCHAR(15) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    approved_at DATETIME DEFAULT NULL
);
```

---

# 🤖 Robots Table

로봇 등록 정보 및 현재 상태를 관리합니다.

```sql
CREATE TABLE robots (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    robot_key VARCHAR(50) NOT NULL UNIQUE,
    status VARCHAR(20) DEFAULT 'OFFLINE' CHECK (status IN ('ONLINE','OFFLINE','ERROR')),
    usage_status VARCHAR(20) CHECK (usage_status IN ('AVAILABLE','IN_USE')),
    last_seen_at DATETIME,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

---

# 🎯 Missions Table

재난 현장 탐색 임무 정보를 관리합니다.

```sql
CREATE TABLE missions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    sido VARCHAR(50) NOT NULL,
    sigungu VARCHAR(50) NOT NULL,
    dong VARCHAR(50) NOT NULL,
    description VARCHAR(1000) NOT NULL,
    status VARCHAR(20) CHECK (status IN ('IN_PROGRESS','COMPLETED','ABORTED')),
    started_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    ended_at DATETIME,
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

---

# 📡 Sensor Logs Table

로봇이 수집한 센서 데이터를 저장합니다.

```sql
CREATE TABLE sensor_logs (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    mission_id BIGINT NOT NULL,
    gas_level DOUBLE,
    front_distance INT,
    heading DOUBLE,
    speed DOUBLE,
    posX DOUBLE,
    posY DOUBLE,
    temperature DOUBLE,
    humidity DOUBLE,
    timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (mission_id) REFERENCES missions(id)
);
```

---

# 🧍 Survivor Marks Table

생존자 탐지 결과를 저장합니다.

```sql
CREATE TABLE survivor_marks (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    mission_id BIGINT NOT NULL,
    survival_rate DOUBLE,
    detected_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    posX DOUBLE,
    posY DOUBLE,
    heading DOUBLE,
    FOREIGN KEY (mission_id) REFERENCES missions(id)
);
```

---

# 📍 Zones Table

탐색 구역, 담당 작업자 및 로봇 정보를 저장합니다.

```sql
CREATE TABLE zones (
    id BIGINT NOT NULL AUTO_INCREMENT,
    mission_id BIGINT NOT NULL,
    zone_name VARCHAR(255) NOT NULL,
    operator VARCHAR(100) NULL,
    robot_id VARCHAR(50) NULL,
    status VARCHAR(50) CHECK (status IN ('READY','RUNNING','COMPLETED','ABORTED')),
    PRIMARY KEY (id),
    CONSTRAINT fk_zones_mission_id FOREIGN KEY (mission_id)
        REFERENCES missions (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_zones_robot_key FOREIGN KEY (robot_id)
        REFERENCES robots (robot_key) ON DELETE SET NULL ON UPDATE CASCADE
);
```

---

# 🧪 Test Data

기본 테스트용 로봇을 등록합니다.

```sql
INSERT INTO robots (robot_key, status, created_at)
VALUES ('ARES-TEST', 'ONLINE', NOW());
```

---

# 🔍 Data Check Queries

```sql
SELECT * FROM robots;
SELECT * FROM sensor_logs;
SELECT * FROM survivor_marks;
SELECT * FROM users;
SELECT * FROM missions;
SELECT * FROM zones;
```

---

# 🚀 실행 방법

## 1️⃣ Database 실행

위 SQL 스크립트를 실행하여 데이터베이스를 생성합니다.

## 2️⃣ Backend 실행

Spring Boot 서버를 실행합니다.

## 3️⃣ Frontend 실행

React 프론트엔드 서버를 실행합니다.

---

# 🔑 기본 관리자 계정

백엔드 최초 실행 시 관리자 계정이 자동 생성됩니다.

| 항목 | 값 |
|------|------|
| ID | admin |
| Password | admin |

### 로그인 정보

```text
ID : admin
PW : admin
```

---

# ⚠️ 참고사항

- DB 덤프 파일 대신 위 SQL 스크립트를 사용해도 동일한 환경을 구성할 수 있습니다.
- 관리자 계정은 백엔드 시작 시 자동 생성됩니다.
- 테스트용 로봇(ARES-TEST)이 기본 등록됩니다.
- 실행 순서는 반드시 Database → Backend → Frontend 순서를 권장합니다.

