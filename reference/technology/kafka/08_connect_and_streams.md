# Kafka Connect와 Kafka Streams

## Kafka Connect

> 원본: https://kafka.apache.org/documentation/#connect

<a id="개요"></a>
### 개요

Kafka Connect는 Apache Kafka와 외부 시스템 사이에서 데이터를 안정적으로 전송하는 확장 가능한 도구다. 대량의 데이터를 Kafka로 가져오거나 외부로 내보내는 커넥터를 이 도구로 빠르게 정의할 수 있다.

#### 핵심 기능

- 공통 프레임워크: 외부 데이터 시스템을 Kafka와 통합하는 방식을 표준화 → 커넥터 개발, 배포, 관리의 전체 라이프사이클 단순화
- 배포 유연성: 분산(Distributed) 및 독립 실행(Standalone) 모드로 운영 가능 → 엔터프라이즈 전체 서비스로 확장하거나 개발, 테스트 환경으로 축소 가능
- REST API: Kafka Connect 클러스터에 커넥터를 제출하고 관리
- 자동 오프셋 관리: 오류가 발생하기 쉬운 오프셋 커밋을 자동으로 처리 → 개발자 부담 감소
- 확장성: Kafka의 그룹 관리 프로토콜을 기반으로 구축 → 워커를 추가하여 수평 확장 가능
- 스트리밍/배치 통합: 스트리밍과 배치 시스템을 연결 → 혼합 데이터 처리 워크플로를 관리하는 조직에 적합

#### 사용 사례

- Kafka Connect가 처리하는 시나리오:
- 데이터베이스 수집(Database ingestion)
- 애플리케이션 메트릭 수집
- 보조 저장소 시스템으로의 데이터 내보내기
- 배치 분석 통합

<a id="kafka-connect-실행하기"></a>

### Kafka Connect 실행하기

#### 독립 실행 모드 (Standalone Mode)

- 독립 실행 모드는 개발, 테스트 환경이나 단일 에이전트로 운영해야 하는 경우에 적합

- 실행 명령:

```bash
bin/connect-standalone.sh config/connect-standalone.properties connector1.properties [connector2.properties ...]
```

- 필수 워커 설정:

- `bootstrap.servers`: Kafka 서버 연결 주소
- `key.converter`: 키 형식 변환기 (JSON, Avro 등)
- `value.converter`: 값 형식 변환기
- `plugin.path`: 커넥터 및 변환 플러그인이 포함된 경로
- `offset.storage.file.filename`: 소스 커넥터 오프셋을 저장할 파일

#### 분산 모드 (Distributed Mode)

- 분산 모드는 프로덕션 환경에서 권장 → 내결함성과 확장성 제공

- 실행 명령:

```bash
bin/connect-distributed.sh config/connect-distributed.properties
```

- 주요 설정 파라미터:

- `group.id`
  - 기본값: `connect-cluster`
  - 설명: Connect 클러스터의 고유 식별자
- `config.storage.topic`
  - 기본값: `connect-configs`
  - 설명: 커넥터 설정 저장 토픽 (단일 파티션, 로그 압축)
- `offset.storage.topic`
  - 기본값: `connect-offsets`
  - 설명: 오프셋 저장 토픽 (다중 파티션, 로그 압축)
- `status.storage.topic`
  - 기본값: `connect-status`
  - 설명: 상태 저장 토픽 (다중 파티션, 로그 압축)

<a id="커넥터-구성"></a>

### 커넥터 구성

#### 공통 설정 옵션

- `name`: 고유한 커넥터 식별자
- `connector.class`: 커넥터의 Java 클래스
- `tasks.max`: 최대 태스크 인스턴스 수
- `key.converter`: 키 변환기 (선택적 오버라이드)
- `value.converter`: 값 변환기 (선택적 오버라이드)

#### Sink 커넥터 입력 옵션

- Sink 커넥터는 Kafka에서 데이터를 가져와 외부 시스템으로 내보냄:

- `topics`: 쉼표로 구분된 토픽 목록
- `topics.regex`: 토픽 매칭을 위한 Java 정규 표현식

<a id="변환transformations"></a>

### 변환(Transformations)

변환(Transformations)은 커넥터가 레코드를 처리하기 전이나 후에 메시지를 가볍게 수정하는 기능이다. 다음 예제는 값을 필드로 감싸고 소스 정보를 추가하는 두 변환을 순서대로 설정한다.

#### 변환 설정 구조

```properties
transforms=MakeMap,InsertSource
transforms.MakeMap.type=org.apache.kafka.connect.transforms.HoistField$Value
transforms.MakeMap.field=line
transforms.InsertSource.type=org.apache.kafka.connect.transforms.InsertField$Value
transforms.InsertSource.static.field=source
transforms.InsertSource.static.value=mySource
```

#### 내장 변환 (16가지)

- `Cast`: 필드의 타입 변환
- `DropHeaders`: 이름으로 헤더 제거
- `ExtractField`: 특정 필드 추출
- `Filter`: 조건부로 메시지 제거
- `Flatten`: 중첩 구조 평탄화
- `HeaderFrom`: 필드를 헤더로 복사/이동
- `HoistField`: 데이터를 단일 필드로 래핑
- `InsertField`: 정적 또는 메타데이터 필드 추가
- `InsertHeader`: 레코드에 헤더 추가
- `MaskField`: 필드를 null 또는 사용자 정의 값으로 대체
- `RegexRouter`: 정규식 기반으로 토픽 수정
- `ReplaceField`: 필드 필터링 또는 이름 변경
- `SetSchemaMetadata`: 스키마 메타데이터 수정
- `TimestampConverter`: 타임스탬프 형식 변환
- `TimestampRouter`: 타임스탬프 기반 라우팅
- `ValueToKey`: 값 필드에서 키 대체

#### 조건부 적용 (Predicates)

- Predicate를 사용하면 변환을 조건부로 적용 가능:

- `TopicNameMatches`: 정규식으로 토픽 매칭
- `HasHeaderKey`: 특정 헤더가 있는 레코드 매칭
- `RecordIsTombstone`: null 값 레코드 매칭

- Predicate 설정 예시:

```properties
transforms=Extract
transforms.Extract.type=org.apache.kafka.connect.transforms.ExtractField$Value
transforms.Extract.field=data
transforms.Extract.predicate=IsBar
transforms.Extract.negate=true

predicates=IsBar
predicates.IsBar.type=org.apache.kafka.connect.transforms.predicates.TopicNameMatches
predicates.IsBar.pattern=bar.*
```

<a id="rest-api"></a>

### REST API

- 커넥터는 REST API로 관리함

- 기본 엔드포인트: `http://localhost:8083` (`listeners` 설정으로 변경 가능)

#### 커넥터 관리

- `GET`
  - 엔드포인트: `/connectors`
  - 설명: 활성 커넥터 목록 조회
- `POST`
  - 엔드포인트: `/connectors`
  - 설명: 커넥터 생성
- `GET`
  - 엔드포인트: `/connectors/{name}`
  - 설명: 커넥터 정보 조회
- `PUT`
  - 엔드포인트: `/connectors/{name}/config`
  - 설명: 커넥터 설정 업데이트
- `PATCH`
  - 엔드포인트: `/connectors/{name}/config`
  - 설명: 커넥터 설정 부분 업데이트
- `DELETE`
  - 엔드포인트: `/connectors/{name}`
  - 설명: 커넥터 삭제

#### 커넥터 제어

- `PUT`
  - 엔드포인트: `/connectors/{name}/pause`
  - 설명: 처리 일시 중지
- `PUT`
  - 엔드포인트: `/connectors/{name}/stop`
  - 설명: 중지 및 리소스 해제
- `PUT`
  - 엔드포인트: `/connectors/{name}/resume`
  - 설명: 작업 재개
- `POST`
  - 엔드포인트: `/connectors/{name}/restart`
  - 설명: 커넥터 재시작

#### 상태 및 모니터링

- `GET`
  - 엔드포인트: `/connectors/{name}/status`
  - 설명: 전체 상태 조회
- `GET`
  - 엔드포인트: `/connectors/{name}/tasks`
  - 설명: 태스크 목록 조회
- `GET`
  - 엔드포인트: `/connectors/{name}/tasks/{taskid}/status`
  - 설명: 태스크 상태 조회
- `GET`
  - 엔드포인트: `/connectors/{name}/topics`
  - 설명: 활성 토픽 조회

#### 오프셋 관리 (KIP-875)

- `GET`
  - 엔드포인트: `/connectors/{name}/offsets`
  - 설명: 오프셋 조회
- `DELETE`
  - 엔드포인트: `/connectors/{name}/offsets`
  - 설명: 오프셋 리셋
- `PATCH`
  - 엔드포인트: `/connectors/{name}/offsets`
  - 설명: 오프셋 변경

#### 플러그인 정보

- `GET`
  - 엔드포인트: `/connector-plugins`
  - 설명: 설치된 플러그인 목록
- `GET`
  - 엔드포인트: `/connector-plugins/{type}/config`
  - 설명: 설정 정의 조회
- `PUT`
  - 엔드포인트: `/connector-plugins/{type}/config/validate`
  - 설명: 설정 유효성 검사

#### 커넥터 생성 예시

```bash
curl -X POST http://localhost:8083/connectors \
  -H "Content-Type: application/json" \
  -d '{
    "name": "my-connector",
    "config": {
      "connector.class": "org.apache.kafka.connect.file.FileStreamSourceConnector",
      "tasks.max": "1",
      "file": "/tmp/test.txt",
      "topic": "my-topic"
    }
  }'
```

<a id="오류-처리"></a>

### 오류 처리

#### 설정 옵션

- `errors.log.enable`: 오류 로깅 활성화 (`true`/`false`)
- `errors.log.include.messages`: 로그에 레코드 세부 정보 포함
- `errors.deadletterqueue.topic.name`: Dead Letter Queue 토픽 이름
- `errors.retry.timeout`: 재시도 시간 (밀리초)
- `errors.tolerance`: 허용 수준: `none` (기본값), `all`

#### 오류 처리 설정 예시

```properties
# 재시도 설정
errors.retry.timeout=600000
errors.retry.delay.max.ms=30000

# 로깅 설정
errors.log.enable=true
errors.log.include.messages=true

# Dead Letter Queue 설정
errors.deadletterqueue.topic.name=my-connector-errors
errors.deadletterqueue.topic.replication.factor=3

# 오류 허용
errors.tolerance=all
```

- 이 설정의 효과:
- 최대 10분(600000ms) 동안 재시도
- 재시도 간격 최대 30초
- 오류를 로그에 기록
- 처리할 수 없는 레코드를 Dead Letter Queue로 전송
- 모든 오류를 허용하고 계속 처리

<a id="정확히-한-번-시맨틱스exactly-once-semantics"></a>

### 정확히 한 번 시맨틱스(Exactly-Once Semantics)

#### Sink 커넥터

- Sink 커넥터에서 정확히 한 번 시맨틱스를 활성화하려면:

```properties
consumer.isolation.level=read_committed
```

- 이렇게 설정하면 중단된(aborted) 트랜잭션을 무시함

#### Source 커넥터 (분산 모드에서만)

- Source 커넥터에서 정확히 한 번 시맨틱스를 활성화하려면 다음 워커 설정 필요:

- `exactly.once.source.support=enabled`: 새 클러스터에서 활성화
- `exactly.once.source.support=preparing`: 기존 클러스터 업그레이드 시 먼저 설정

- 기존 클러스터 업그레이드 절차:
- 1\. 먼저 `preparing`으로 설정하여 모든 워커 업그레이드
- 2\. 그 다음 `enabled`로 변경

- 필요한 ACL:

- TransactionalId 리소스에 대한 Write/Describe 권한
- 오프셋 토픽에 대한 Write/Read/Describe 권한
- Cluster 리소스에 대한 IdempotentWrite 권한

<a id="플러그인-검색"></a>

### 플러그인 검색

#### 검색 전략

- `hybrid_warn`: 기본값 (3.6+), 비호환성 경고
- `hybrid_fail`: 비호환성 시 오류 발생
- `service_load`: 가장 빠름, 호환 플러그인 필요
- `only_scan`: 가장 느림, 모든 플러그인 호환

#### 검증 단계

- 1\. `hybrid_warn` 전략으로 워커 시작
- 2\. 로그에서 호환성 경고 확인
- 3\. 또는 `hybrid_fail` 전략으로 테스트

#### 아티팩트 마이그레이션

- 플러그인 경로 도구를 사용하여 마이그레이션 가능:

- Linux:

```bash
# 플러그인 목록 확인
bin/connect-plugin-path.sh list --worker-config config/connect-distributed.properties

# 마이그레이션 시뮬레이션
bin/connect-plugin-path.sh sync-manifests --dry-run

# 실제 마이그레이션 실행
bin/connect-plugin-path.sh sync-manifests
```

- Windows:

```batch
bin\windows\connect-plugin-path.bat list --worker-config config\connect-distributed.properties
bin\windows\connect-plugin-path.bat sync-manifests --dry-run
bin\windows\connect-plugin-path.bat sync-manifests
```

#### 소스 코드 마이그레이션 (개발자용)

- 플러그인 개발자는 `META-INF/services/`에 ServiceLoader 매니페스트 추가 필요:

- 지원되는 플러그인 타입:

- `org.apache.kafka.connect.sink.SinkConnector`
- `org.apache.kafka.connect.source.SourceConnector`
- `org.apache.kafka.connect.storage.Converter`
- `org.apache.kafka.connect.storage.HeaderConverter`
- `org.apache.kafka.connect.transforms.Transformation`
- `org.apache.kafka.connect.transforms.predicates.Predicate`
- `org.apache.kafka.common.config.provider.ConfigProvider`

- 매니페스트 파일 예시:

- `META-INF/services/org.apache.kafka.connect.sink.SinkConnector` 파일 내용:

```
com.example.MySinkConnector
```

<a id="커넥터-개발-가이드"></a>

### 커넥터 개발 가이드

#### 핵심 개념

- 커넥터와 태스크 구조

  - 커넥터의 두 가지 유형:
  - SourceConnector: 다른 시스템에서 데이터를 가져옴
  - SinkConnector: 다른 시스템으로 데이터를 내보냄

  - 커넥터는 실제 복사 작업을 태스크(Task)에 위임 → 태스크는 병렬 처리를 위해 워커 전체에 분산됨

- 데이터 모델

  - 레코드는 키-값 쌍과 스트림 ID, 오프셋으로 구성됨
    - 프레임워크가 주기적으로 오프셋을 자동 커밋 → 실패 시 중복이나 누락 없이 커밋된 위치부터 복구 가능

- 동적 모니터링

  커넥터는 외부 시스템의 변경을 모니터링해야 한다. 새 데이터베이스 테이블 생성처럼 구조적 변경이 생기면 `ConnectorContext.requestTaskReconfiguration()`을 호출해 프레임워크에 알린다.

#### 구현 요구 사항

- 필수 인터페이스

  - 개발자는 `Connector`와 `Task` 두 인터페이스를 구현해야 함

- ServiceLoader 등록

  - 런타임 검색을 위해 `META-INF/services/org.apache.kafka.connect.source.SourceConnector`에 정규화된 클래스 이름 추가

#### SourceTask 구현

- 라이프사이클 메서드

  - `start()`: 리소스 할당
  - `stop()`: 리소스 해제 (스레드 안전을 위해 동기화)
  - `poll()`: 소스 파티션, 오프셋, 토픽, 값을 포함한 `List<SourceRecord>` 반환

- 오프셋 관리

  - 태스크는 `SourceContext.offsetStorageReader()`를 통해 이전 오프셋에 접근 → 데이터 손실 없이 커밋된 위치에서 재개 가능

- 커밋 API

  - `commit()`: 벌크 오프셋 확인
  - `commitRecord()`: 레코드별 확인

#### SinkTask 구현

- Push 기반 인터페이스

  - `put()`: 처리 및 버퍼링을 위해 `Collection<SinkRecord>` 수신
  - `flush()`: 미처리 데이터를 푸시하고 확인될 때까지 블록
  - `initialize()`: `SinkTaskContext` 수신

- 오류 처리

  - `ErrantRecordReporter`를 사용하면 레코드 단위로 안전하게 오류를 보고할 수 있음. 하위 호환성을 위한 null-safe 처리 패턴도 지원

#### 정확히 한 번 시맨틱스 (v3.3.0+)

- 프레임워크 지원

  - 소스 커넥터가 의미 있는 오프셋을 기록하고 메시지 누락이나 중복 없이 재개하면 정확히 한 번 전달을 보장할 수 있음

- 트랜잭션 경계

  - 커넥터 설정으로 활성화하면 태스크가 `TransactionContext`로 트랜잭션의 커밋과 중단 시점을 직접 제어 가능 → 연관된 레코드를 원자적으로 전달 가능

- 검증 메서드

  - `exactlyOnceSupport()`: 기능 수준 선언
  - `canDefineTransactionBoundaries()`: 사용자 정의 경계 지원 표시

#### 설정 및 검증

- ConfigDef 선언

  - 커넥터는 `config()` 메서드로 설정을 노출하며, 이 메서드는 모든 파라미터, 타입, 기본값, 검증기, 추천기를 정의한 `ConfigDef` 인스턴스를 반환함

  ```java
  public ConfigDef config() {
      return new ConfigDef()
          .define("file", ConfigDef.Type.STRING, ConfigDef.Importance.HIGH, "Source file path")
          .define("topic", ConfigDef.Type.STRING, ConfigDef.Importance.HIGH, "Destination topic");
  }
  ```

- 검증 훅

  - 프레임워크 기본 검증 외에 사용자 정의 검증 로직이 필요하면 `validate()`를 오버라이드
    - 설정 간 상호 의존성 검사나 동적 가시성 규칙 처리 가능

#### 스키마 관리

- 복잡한 데이터 처리

  - 구조화된 레코드에는 `Schema`와 `Struct` 클래스를 사용
    - 소스 커넥터는 가능하면 스키마를 정적으로 생성하는 것이 좋고, 싱크 커넥터는 수신한 스키마가 예상 형식과 일치하는지 검증해야 함

- 동적 스키마 진화

  - 데이터베이스 커넥터는 동적 스키마의 예
    - 테이블은 인스턴스마다 다르고 ALTER TABLE 명령으로 바뀔 수도 있어, 변경을 감지하고 그에 맞춰야 함

#### 동적 스트림 관리

- 소스 관점

  - 테이블 추가/삭제를 모니터링하고 재구성을 위해 프레임워크에 알림

- 싱크 관점

  - 다운스트림 리소스(데이터베이스 테이블)를 생성하여 새 입력 스트림을 처리하고, 여러 태스크가 스트림 추가를 동시에 감지할 때 생기는 충돌을 관리

<a id="관리"></a>

### 관리

#### 리밸런싱 메커니즘

- 프로토콜 진화

  - 2.3.0 이전: Eager 리밸런싱: 모든 커넥터와 태스크 재분배
  - 2.3.0+: Incremental Cooperative 리밸런싱 (기본값): 새로 추가, 제거 또는 재배치된 태스크만 영향

- 워커 이탈 처리

  워커가 종료되면 Connect는 `scheduled.rebalance.max.delay.ms`(기본값 5분) 동안 기다린 뒤 태스크를 재할당한다. 이 대기 시간 덕분에 태스크를 즉시 재분배하지 않고도 워커가 클러스터에 다시 참여할 수 있다.

#### 태스크 상태

- API가 지원하는 상태:

- `UNASSIGNED`: 아직 워커에 할당되지 않음
- `RUNNING`: 활발히 처리 중
- `PAUSED`: 관리자가 일시 중지함
- `STOPPED`: 커넥터 종료됨 (3.5.0+)
- `FAILED`: 예외 발생
- `RESTARTING`: 활발히 또는 예상대로 재시작 중

#### 운영 기능

- 모니터링

  - REST 엔드포인트로 커넥터와 태스크가 할당된 워커의 ID를 확인함:

  ```bash
  curl http://localhost:8083/connectors/file-source/status
  ```

  - 응답 예시:

  ```json
  {
    "name": "file-source",
    "connector": {
      "state": "RUNNING",
      "worker_id": "192.168.1.10:8083"
    },
    "tasks": [
      {
        "id": 0,
        "state": "RUNNING",
        "worker_id": "192.168.1.10:8083"
      }
    ],
    "type": "source"
  }
  ```

- 일시 중지/재개

  - 리소스 해제 없이 메시지 처리를 일시적으로 중지 → 빠른 재개 가능:

  ```bash
  # 일시 중지
  curl -X PUT http://localhost:8083/connectors/file-source/pause

  # 재개
  curl -X PUT http://localhost:8083/connectors/file-source/resume
  ```

- Stop API (3.5.0+)

  - 커넥터 태스크를 완전히 종료하고 리소스 해제
    - 일시 중지보다 리소스를 더 효율적으로 해제하지만, 재개 시 초기화 비용이 있어 더 오래 걸림:

  ```bash
  # 중지
  curl -X PUT http://localhost:8083/connectors/file-source/stop

  # 재개
  curl -X PUT http://localhost:8083/connectors/file-source/resume
  ```

- 토픽 추적 (2.5.0+)

  - 커넥터별 토픽을 모니터링하고 리셋 가능:

  ```bash
  # 토픽 조회
  curl http://localhost:8083/connectors/file-source/topics

  # 토픽 리셋
  curl -X PUT http://localhost:8083/connectors/file-source/topics/reset
  ```

### 참고 자료

- [Apache Kafka 공식 문서](https://kafka.apache.org/documentation/)
- [Kafka Connect Overview](https://kafka.apache.org/41/kafka-connect/overview/)
- [Kafka Connect User Guide](https://kafka.apache.org/41/kafka-connect/user-guide/)
- [Kafka Connect Connector Development Guide](https://kafka.apache.org/41/kafka-connect/connector-development-guide/)
- [Kafka Connect Administration](https://kafka.apache.org/41/kafka-connect/administration/)

## Kafka Streams

> 원본: https://kafka.apache.org/documentation/streams/

### 개요

Kafka Streams는 Kafka 클러스터에 저장된 데이터를 읽고 처리 결과를 다시 Kafka에 기록하는 클라이언트 라이브러리다. Java나 Scala 애플리케이션 안에서 처리 로직을 작성하면서 Kafka 클러스터의 분산 기능을 사용할 수 있다.

#### 주요 장점

- 탄력적이고 확장 가능하며 내결함성을 갖춘 아키텍처
- 컨테이너, VM, 베어메탈, 클라우드 등에 배포 가능
- 프로젝트 규모에 관계없이 사용 가능
- Kafka 보안 기능과 완전히 통합
- 표준 Java 및 Scala 개발 지원
- 정확히 한 번 처리 시맨틱(Exactly-once processing semantics) 지원
- 별도의 처리 클러스터 불필요
- 크로스 플랫폼 개발 지원

#### 실제 사용 사례

- Kafka Streams를 사용하는 기업:

- The New York Times: 실시간 콘텐츠 배포
- Pinterest: 광고 인프라의 예측 예산 책정
- Zalando: 준실시간 비즈니스 인텔리전스
- Rabobank: 금융 알림 시스템의 실시간 이벤트 처리
- Salesforce: 이벤트 기반 레이어를 통한 실시간 고객 인사이트 생성

### 핵심 개념 (Core Concepts)

#### 스트림 처리 토폴로지 (Stream Processing Topology)

- 스트림(Stream)은 무한하고 지속적으로 업데이트되는 데이터 집합으로, 불변의 키-값 쌍으로 구성됨
  - 토폴로지의 구성 요소:

- 소스 프로세서(Source Processor): Kafka 토픽에서 데이터를 소비
- 스트림 프로세서(Stream Processor): 변환 노드
- 싱크 프로세서(Sink Processor): Kafka 토픽에 데이터 기록

#### 시간 시맨틱 (Time Semantics)

- Kafka Streams가 지원하는 세 가지 시간 개념:

- 이벤트 시간(Event Time): 원래 이벤트가 발생한 시점
- 처리 시간(Processing Time): 애플리케이션이 레코드를 처리하는 시점
- 수집 시간(Ingestion Time): Kafka가 레코드를 저장하는 시점

#### 스트림-테이블 이중성 (Stream-Table Duality)

스트림을 테이블의 변경 로그(changelog)로 볼 수 있고, 반대로 테이블을 특정 시점의 스트림 상태를 담은 스냅샷으로 볼 수 있다. 이런 역관계를 스트림-테이블 이중성이라고 한다.

#### 집계 (Aggregations)

- 집계 연산은 여러 입력 레코드를 단일 출력 레코드로 결합
  - 입력 유형에 관계없이 항상 KTable 출력을 생성

#### 윈도잉 (Windowing)

- 윈도잉은 상태 저장 연산을 위해 키별로 레코드를 그룹화함
  - 유예 기간(grace period)은 순서가 맞지 않는 데이터의 허용 범위를 제어

#### 상태 관리 (State Management)

- 애플리케이션은 데이터를 유지하고 쿼리하기 위해 상태 저장소(state store)를 사용함
  - 영구 키-값 저장소와 내결함성 기능을 갖춘 인메모리 구조를 모두 지원

#### 처리 보장 (Processing Guarantees)

- Kafka Streams는 정확히 한 번 시맨틱(exactly-once semantics, EOS v2)을 제공하여(버전 2.6.0 이후) 입력 오프셋, 상태 업데이트, 출력 쓰기가 원자적으로 처리되도록 보장함
  - 애플리케이션에서 `processing.guarantee`를 `exactly_once_v2`로 구성해야 함(브로커 버전 2.5 이상 필요).

- 순서가 맞지 않는 데이터의 처리 방식은 연산 유형에 따라 다름
  - 윈도우 집계와 스트림-스트림 조인은 기본적으로 이러한 데이터를 처리하지만, 다른 조인 유형에서 제대로 처리하려면 버전화된 상태 저장소가 필요함

### 아키텍처 (Architecture)

- Kafka Streams는 Kafka 프로듀서 및 컨슈머 라이브러리를 기반으로 구축 → Kafka의 기본 기능을 활용하여 데이터 병렬 처리, 분산 조정, 내결함성, 운영 단순성 제공

#### 스트림 파티션과 태스크 (Stream Partitions and Tasks)

Kafka Streams에서 병렬 처리의 기본 단위는 파티션과 태스크다. 스트림의 데이터는 다음과 같이 Kafka 토픽에 대응한다.

- 각 스트림 파티션은 Kafka 토픽 파티션에 직접 매핑됨
- 데이터 레코드는 개별 Kafka 메시지에 해당
- 키는 Kafka와 Kafka Streams 양쪽에서 데이터를 어느 파티션으로 보낼지 결정

프레임워크는 입력 스트림 파티션을 기준으로 고정된 수의 태스크를 만든다. 각 태스크에 할당된 파티션은 바뀌지 않으며, 태스크는 자신의 레코드 버퍼에서 메시지를 순차적으로 처리한다. 태스크끼리는 독립적으로 병렬 실행할 수 있다.

따라서 애플리케이션의 최대 병렬성은 입력 토픽의 파티션 수로 제한된다. 사용 가능한 파티션보다 많은 인스턴스를 실행하면 일부는 유휴 상태로 남았다가 활성 인스턴스에 장애가 생겼을 때 작업을 맡는다.

#### 스레딩 모델 (Threading Model)

하나의 Kafka Streams 애플리케이션 인스턴스 안에 여러 스레드를 구성할 수 있다. 각 스레드는 하나 이상의 태스크와 해당 프로세서 토폴로지를 독립적으로 실행하며, 스레드 간 공유 상태가 없어 서로 조정할 필요가 없다.

애플리케이션 인스턴스를 추가로 시작하면 Kafka Streams가 모든 인스턴스의 스레드에 파티션을 자동으로 재분배한다. Kafka 2.8부터는 클라이언트를 재시작하지 않고 스트림 스레드를 동적으로 추가하거나 제거할 수도 있다.

#### 로컬 상태 저장소 (Local State Stores)

- 애플리케이션은 상태 저장 연산에 쓰는 데이터를 상태 저장소(State Store)에 저장하고 쿼리함
  - `join()`, `aggregate()`, 윈도잉과 같은 연산에 필요한 저장소는 프레임워크가 자동으로 생성하고 관리

- 각 태스크는 API로 접근할 수 있는 전용 로컬 상태 저장소를 유지함
  - Kafka Streams는 상태 업데이트를 복제된 변경 로그 토픽에 기록하여 내결함성과 자동 복구 보장
  - 로그 압축(log compaction)은 토픽이 무한정 커지는 것을 방지

#### 내결함성 (Fault Tolerance)

- Kafka Streams는 Kafka의 기본 내결함성을 활용함
  - 머신 장애 시 태스크는 남은 인스턴스에서 자동으로 재시작되고, 상태 저장소는 변경 로그 토픽을 재생하여 복원됨

- 복구 시간을 최소화하려면 대기 복제본(standby replicas) 구성 가능
  - `rack.aware.assignment.tags`와 `rack.aware.assignment.strategy`로 랙 인식 할당을 설정하면 대기 태스크를 다른 랙에 분배 → 장애 시 크로스 랙 트래픽 감소

### 빠른 시작 (Quick Start)

#### WordCount 데모

- 빠른 시작은 무한 데이터 스트림에서 단어 발생 횟수를 계산하는 `WordCountDemo`를 사용함
  - 기존의 유한 wordcount 예제와 달리 이 버전은 무한 스트림에서 작동하며 주기적으로 현재 상태를 출력

#### 단계별 가이드

- 1-2단계: Kafka 4.1.1을 다운로드하고 KRaft 모드로 서버 시작(클러스터 UUID 생성, 로그 디렉토리 포맷, 브로커 시작).

```bash
$ tar -xzf kafka_2.13-4.1.1.tgz
$ cd kafka_2.13-4.1.1
$ KAFKA_CLUSTER_ID="$(bin/kafka-storage.sh random-uuid)"
$ bin/kafka-storage.sh format --standalone -t $KAFKA_CLUSTER_ID -c config/server.properties
$ bin/kafka-server-start.sh config/server.properties
```

- 3단계: 두 개의 토픽 생성:

```bash
$ bin/kafka-topics.sh --create --topic streams-plaintext-input --bootstrap-server localhost:9092
$ bin/kafka-topics.sh --create --topic streams-wordcount-output --config cleanup.policy=compact --bootstrap-server localhost:9092
```

- 4단계: WordCount 애플리케이션 시작:

```bash
$ bin/kafka-run-class.sh org.apache.kafka.streams.examples.wordcount.WordCountDemo
```

- 5단계: 콘솔 프로듀서로 메시지를 전송하고 콘솔 컨슈머로 단어 수 업데이트 확인:

```bash
$ bin/kafka-console-producer.sh --topic streams-plaintext-input --bootstrap-server localhost:9092
>all streams lead to kafka
>hello kafka streams

$ bin/kafka-console-consumer.sh --topic streams-wordcount-output --from-beginning --bootstrap-server localhost:9092 --property print.key=true --property value.deserializer=org.apache.kafka.common.serialization.LongDeserializer
```

- 6단계: Ctrl-C로 모든 컴포넌트를 정상적으로 종료

#### 예제 출력

"all streams lead to kafka"를 처리하면 각 단어의 개수가 기록된다. 이어서 "hello kafka streams"를 처리하면 기존 항목 중 kafka와 streams의 개수가 각각 1에서 2로 바뀐다.

### 튜토리얼: 스트림 애플리케이션 작성

#### Maven 프로젝트 설정

- Kafka Streams Maven Archetype을 사용하여 새 프로젝트 스캐폴딩:

```bash
mvn archetype:generate \
-DarchetypeGroupId=org.apache.kafka \
-DarchetypeArtifactId=streams-quickstart-java \
-DarchetypeVersion=4.1.1 \
-DgroupId=streams.examples \
-DartifactId=streams-quickstart \
-Dversion=0.1 \
-Dpackage=myapps
```

#### 첫 번째 애플리케이션: Pipe

- 목적: 한 Kafka 토픽에서 다른 토픽으로 데이터를 라우팅하는 가장 간단한 Streams 애플리케이션

- 구성 설정:

```java
Properties props = new Properties();
props.put(StreamsConfig.APPLICATION_ID_CONFIG, "streams-pipe");
props.put(StreamsConfig.BOOTSTRAP_SERVERS_CONFIG, "localhost:9092");
props.put(StreamsConfig.DEFAULT_KEY_SERDE_CLASS_CONFIG, Serdes.String().getClass());
props.put(StreamsConfig.DEFAULT_VALUE_SERDE_CLASS_CONFIG, Serdes.String().getClass());
```

- 컴포넌트:

- StreamsBuilder: 처리 토폴로지 구성
- KStream: 연속적인 레코드 스트림을 나타냄
- Topology: 소스 및 싱크 노드가 있는 계산 로직 정의

- 기본 구현:

```java
final StreamsBuilder builder = new StreamsBuilder();
builder.stream("streams-plaintext-input").to("streams-pipe-output");
```

#### 두 번째 애플리케이션: Line Split

- 목적: 텍스트 라인을 개별 단어로 분리하는 상태 비저장 변환 도입

- 핵심 연산:

```java
source.flatMapValues(value -> Arrays.asList(value.split("\\W+")))
      .to("streams-linesplit-output");
```

- `flatMapValues()` 연산자는 레코드마다 문자열 값을 분리하여 여러 출력 레코드를 생성

#### 세 번째 애플리케이션: WordCount

- 목적: 단어 빈도를 계산하며 상태 저장 처리 시연

- 처리 과정:

- 1\. 그룹화(Grouping): `groupBy()` 연산자가 키(단어 자체)별로 스트림을 재구성
- 2\. 집계(Aggregation): `count()` 연산자가 상태 저장소를 사용하여 누적 집계를 유지
- 3\. 상태 관리: 결과가 "counts-store"라는 `KeyValueStore`에 저장됨

- 구현 패턴:

```java
source.flatMapValues(value -> Arrays.asList(value.toLowerCase(Locale.getDefault()).split("\\W+")))
      .groupBy((key, value) -> value)
      .count(Materialized.<String, Long, KeyValueStore<Bytes, byte[]>>as("counts-store"))
      .toStream()
      .to("streams-wordcount-output", Produced.with(Serdes.String(), Serdes.Long()));
```

### DSL API

- Kafka Streams DSL은 세 가지 주요 스트림/테이블 추상화 제공

#### KStream

무한 레코드 스트림을 나타내며 각 레코드를 INSERT 연산으로 취급한다. 같은 키로 레코드가 연속해서 들어와도 이전 값을 덮어쓰지 않는다. 예를 들어 (alice, 1) 다음에 (alice, 3)을 받고 값을 합산하면 두 레코드가 모두 반영되어 결과는 4가 된다.

#### KTable

각 레코드가 UPSERT(INSERT/UPDATE) 연산을 나타내는 변경 로그 스트림을 모델링한다. 같은 키의 기존 행을 덮어쓰므로, 위 예제에서는 두 번째 레코드가 첫 번째 값을 갱신해 합계가 3이 된다.

#### GlobalKTable

- 각 애플리케이션 인스턴스가 토픽의 모든 파티션 데이터를 갖는 특수한 변경 로그 스트림임
  - 데이터를 파티션별로 나누는 KTable과 달리 GlobalKTable은 모든 데이터를 모든 인스턴스에 브로드캐스트 → 공동 파티셔닝 없이 효율적인 스타 조인과 외래 키 조회 가능

#### 상태 비저장 연산 (Stateless Operations)

- 상태 저장소가 필요 없는 필터링, 매핑, 분기, 병합 연산:

- Filter/FilterNot: 조건에 따라 레코드 유지 또는 폐기
- Map/MapValues: 키-값 쌍 변환 (map은 키 변경 허용; mapValues는 키 유지)
- FlatMap/FlatMapValues: 0개, 1개 또는 여러 출력 레코드 생성
- Branch/Split: 조건에 따라 다른 다운스트림 경로로 레코드 라우팅
- Merge: 각 소스 내 상대적 순서를 유지하면서 여러 스트림 결합

#### 상태 저장 변환 (Stateful Transformations)

- 집계, 조인, 윈도잉과 같은 연산에 상태 저장소 필요

- 집계는 초기화자와 가산자를 사용하여 그룹화된 데이터를 축소함
  - 롤링 집계(count, reduce, aggregate)는 비윈도우 데이터에서 작동하고, 윈도우 집계는 텀블링, 호핑, 슬라이딩, 세션 윈도우를 지원

- 조인은 다음 패턴으로 스트림과 테이블을 연결함:

- KStream-KStream: 공동 파티셔닝된 데이터가 필요한 윈도우 조인
- KTable-KTable: 일치하는 키에 대한 비윈도우 등가 조인
- KTable-KTable 외래 키: 공동 파티셔닝 없이 파생된 키로 수행하는 조인
- KStream-KTable: 스트림 레코드로 테이블을 조회하는 비윈도우 조인
- KStream-GlobalKTable: 공동 파티셔닝 없이 완전히 복제된 테이블에 대한 조회

#### 윈도우 유형 (Window Types)

- 텀블링 윈도우(Tumbling Windows): 에포크에 정렬되고 서로 겹치거나 비는 구간이 없는 고정 크기 윈도우
- 호핑 윈도우(Hopping Windows): 진행 간격을 구성할 수 있고 서로 겹치는 고정 크기 윈도우
- 슬라이딩 윈도우(Sliding Windows): 조인을 위한 타임스탬프 차이 기반의 연속 윈도우
- 세션 윈도우(Session Windows): 비활성 갭으로 구분된 동적 크기의 활동 기반 윈도우

### Processor API

- Processor API로 사용자 정의 스트림 프로세서를 구성하고 상태 저장소와 상호 작용할 수 있음
  - 상태 비저장 및 상태 저장 연산을 모두 지원

#### 스트림 프로세서 정의

- 스트림 프로세서는 프로세서 토폴로지의 노드로 작동하며 한 번에 하나의 레코드를 처리함
  - `Processor` 인터페이스를 구현하며 다음 메서드를 포함해야 함:

- `init()`: 태스크 생성 시 호출; 레코드 메타데이터에 접근하고 펑추에이션 함수를 스케줄링할 때 쓰는 `ProcessorContext` 수신
- `process()`: 수신된 각 레코드에 대해 호출
- `close()`: 처리 완료 후 리소스 정리

```java
public class WordCountProcessor implements Processor<String, String, String, String> {
    private ProcessorContext<String, String> context;
    private KeyValueStore<String, Integer> kvStore;

    @Override
    public void init(ProcessorContext<String, String> context) {
        this.context = context;
        this.kvStore = context.getStateStore("Counts");
    }

    @Override
    public void process(Record<String, String> record) {
        // 처리 로직
    }

    @Override
    public void close() {
        // 리소스 정리
    }
}
```

#### 펑추에이션 함수 (Punctuation Functions)

- 펑추에이션은 두 가지 시간 유형 중 하나를 기준으로 주기적으로 호출되도록 스케줄링할 수 있음:

- 1\. 스트림 시간(Stream-time): 데이터가 도착하면 트리거; 레코드가 처리될 때만 진행
- 2\. 벽시계 시간(Wall-clock-time): 데이터 흐름과 관계없이 실제 경과 시간에 따라 트리거

#### 상태 저장소 (State Stores)

- 영구 KeyValueStore
  - 저장 방식: RocksDB
  - 내결함성: 예 (기본)
  - 사용 사례: 대부분의 시나리오에 권장; 디스크 기반
- 인메모리 KeyValueStore
  - 저장 방식: RAM
  - 내결함성: 예 (기본)
  - 사용 사례: 제한된 디스크 가용성 환경

- 상태 저장소의 데이터는 기본적으로 로그 압축(log compaction)된 변경 로그 토픽에도 저장됨
  - 이를 통해 제공하는 기능:
- 장애가 발생해도 데이터 유지
- 인스턴스 간 상태 마이그레이션
- 머신 장애로부터의 복구

#### 토폴로지 구성

```java
Topology builder = new Topology();
builder.addSource("Source", "source-topic")
    .addProcessor("Process", () -> new WordCountProcessor(), "Source")
    .addStateStore(countStoreBuilder, "Process")
    .addSink("Sink", "sink-topic", "Process");
```

### 구성 (Configuration)

- Kafka Streams를 사용하기 전에 `java.util.Properties` 인스턴스에 `APPLICATION_ID_CONFIG` 및 `BOOTSTRAP_SERVERS_CONFIG`와 같은 매개변수를 지정해야 함

#### 필수 매개변수

- application.id: 모든 인스턴스가 공유하는 스트림 처리 애플리케이션의 고유 식별자
- bootstrap.servers: 초기 Kafka 클러스터 연결을 위한 쉼표로 구분된 브로커 주소 목록

#### 복원력 구성 (Resiliency Configuration)

- 프로덕션 내결함성을 위한 권장 설정:

- acks
  - 현재: "all" (3.0부터 기본값, 2.8 이하 프로듀서는 "1")
  - 권장: "all"
- replication.factor
  - 현재: -1
  - 권장: 3
- min.insync.replicas
  - 현재: 1
  - 권장: 2
- num.standby.replicas
  - 현재: 0
  - 권장: 1

#### 주요 선택적 매개변수

- num.stream.threads
  - 기본값: 1
  - 설명: 애플리케이션 인스턴스당 처리 스레드 수
- processing.guarantee
  - 기본값: "at_least_once"
  - 설명: 처리 시맨틱 ("exactly_once_v2"는 브로커 2.5+ 필요)
- state.dir
  - 기본값: `/${java.io.tmpdir}/kafka-streams`
  - 설명: 영구 상태 저장소의 디렉토리 위치
- num.standby.replicas
  - 기본값: 0
  - 설명: 장애 조치 시간을 최소화하기 위해 두는 섀도우 상태 저장소 복사본 수
- max.task.idle.ms
  - 기본값: 0
  - 설명: 입력 파티션 데이터 대기 시간을 제어하여 조인/병합 시 순서 어긋난 레코드 처리 방식 결정

#### 예외 처리

- 실패 시나리오별로 예외 핸들러 세 가지를 구성할 수 있음:

- deserialization.exception.handler: 역직렬화 실패 관리
- production.exception.handler: 브로커 상호 작용 오류 처리
- processing.exception.handler: 레코드 처리 실패 관리

#### 클라이언트 구성 접두사

- 내부 클라이언트 유형별로 매개변수 사용자 정의 가능:

- `consumer.` / `producer.` / `admin.`: 일반 클라이언트 접두사
- `main.consumer.`, `restore.consumer.`, `global.consumer.`: 특정 컨슈머 유형
- `topic.`: 내부 리파티션/변경 로그 토픽 설정

```java
streamsSettings.put("consumer.session.timeout.ms", "60000");
```

### 테스팅 (Testing)

#### 테스트 유틸리티 설정

- 테스트 유틸리티를 사용하려면 다음 Maven 의존성 추가:

```xml
<dependency>
    <groupId>org.apache.kafka</groupId>
    <artifactId>kafka-streams-test-utils</artifactId>
    <version>4.1.1</version>
    <scope>test</scope>
</dependency>
```

#### TopologyTestDriver

- 테스트에는 주로 `TopologyTestDriver`를 사용함
  - 입력 토픽에서 레코드를 지속적으로 읽어 토폴로지로 처리하는 라이브러리 런타임을 시뮬레이션

- 주요 기능:

- Processor API 또는 DSL로 구축한 토폴로지에 데이터를 수동으로 넣어 처리
- 프로세서 결과 및 상태 저장소 업데이트 검증
- 이벤트 시간 및 벽시계 시간 펑추에이션 지원
- 임베디드 상태 저장소의 사전 채우기 및 쿼리

#### 입출력 토픽 테스팅

- TestInputTopic으로 데이터 주입:

```java
TestInputTopic<String, Long> inputTopic = testDriver.createInputTopic(
    "input-topic",
    stringSerde.serializer(),
    longSerde.serializer()
);
inputTopic.pipeInput("key", 42L);
```

- TestOutputTopic으로 결과 검증:

```java
TestOutputTopic<String, Long> outputTopic = testDriver.createOutputTopic(
    "output-topic",
    stringSerde.deserializer(),
    longSerde.deserializer()
);
assertThat(outputTopic.readKeyValue(), equalTo(new KeyValue<>("key", 42L)));
```

#### 고급 테스팅 기능

- 펑추에이션 제어:

```java
testDriver.advanceWallClockTime(Duration.ofSeconds(20));
```

- 상태 저장소 접근:

```java
KeyValueStore store = testDriver.getKeyValueStore("store-name");
```

#### 리소스 관리

- 모든 리소스가 올바르게 해제되도록 테스트가 끝난 후 반드시 테스트 드라이버를 닫을 것:

```java
testDriver.close();
```

### 대화형 쿼리 (Interactive Queries)

- 대화형 쿼리를 사용하면 애플리케이션 인스턴스 외부에서 상태에 접근할 수 있음
  - 여러 애플리케이션 인스턴스에 분산된 상태를 로컬 및 원격 컴포넌트로 쿼리할 수 있음

#### 로컬 상태 쿼리

- 애플리케이션 인스턴스는 자신이 로컬로 관리하는 상태를 로컬 상태 저장소에서 직접 쿼리 가능
  - 내부 저장소를 무단으로 변경하지 못하도록 쿼리는 읽기 전용임

```java
ReadOnlyKeyValueStore<String, Long> keyValueStore =
    streams.store(StoreQueryParameters.fromNameAndType("counts", QueryableStoreTypes.keyValueStore()));
Long value = keyValueStore.get("key");
```

#### 원격 상태 쿼리

전체 애플리케이션 상태를 조회하려면 여러 인스턴스에 분산된 상태를 연결해야 한다. 이를 위한 인스턴스 간 네트워크 통신은 다음 세 단계로 구성한다.

- 1\. RPC 레이어 추가: 애플리케이션 내에 통신 메커니즘(REST API, Thrift 등) 임베드
- 2\. `application.server` 구성: 네트워크에서 인스턴스를 찾을 수 있도록 인스턴스마다 고유한 값을 지정
- 3\. 검색 및 라우팅 구현: `StreamsMetadata` 객체로 인스턴스를 찾아 쿼리를 전달

#### 검색 메서드

- `allMetadata()`: 모든 애플리케이션 인스턴스 찾기
- `allMetadataForStore()`: 특정 저장소를 관리하는 인스턴스 찾기
- `metadataForKey()`: 특정 키의 데이터를 보유한 인스턴스 식별

### 보안 (Security)

- Kafka Streams는 Kafka의 보안 기능과 기본적으로 통합되며 모든 클라이언트 측 보안 기능을 지원함
  - 보안 기능은 Java Producer 및 Consumer API를 활용해 구현

#### 주요 보안 기능

- 데이터 암호화: Streams 앱과 Kafka 브로커 간의 클라이언트-서버 통신 암호화
- 클라이언트 인증: 특정 애플리케이션만 Kafka 클러스터에 접근하도록 연결 제한
- 클라이언트 권한 부여: 특정 토픽을 읽거나 쓸 수 있는 애플리케이션을 정의하는 접근 제어

#### 보안 클러스터를 위한 필수 ACL 설정

- 보안 클러스터에서 Kafka Streams를 실행하려면 애플리케이션을 실행하는 주체에 내부 토픽을 생성하고 읽고 쓸 수 있는 ACL 권한이 있어야 함

#### 구성 예제

```properties
bootstrap.servers=kafka.example.com:9093
security.protocol=SSL
ssl.truststore.location=/etc/security/tls/kafka.client.truststore.jks
ssl.truststore.password=test1234
ssl.keystore.location=/etc/security/tls/kafka.client.keystore.jks
ssl.keystore.password=test1234
ssl.key.password=test1234
```

### 업그레이드 가이드 (Upgrade Guide)

#### 4.1.1로 업그레이드

- 버전 3.4 이전에서 업그레이드할 때는 2단계 롤링 바운스를 권장:

- 1\. 첫 번째 바운스: `upgrade.from` 구성을 현재 버전으로 설정
- 2\. 두 번째 바운스: `upgrade.from` 구성 제거

- 이 절차로 대응하는 변경 사항은 협력적 리밸런싱 프로토콜 도입, 외래 키 조인 직렬화 형식 수정, 내부 리파티션 토픽 직렬화 업데이트 세 가지임

#### 브로커 호환성

- 버전 4.0.0부터 Kafka Streams는 버전 2.1 이상의 브로커와만 호환됨
  - 정확히 한 번 시맨틱(EOS)을 사용하려면 브로커 버전이 2.5 이상이어야 함

#### 4.1.0 기능

- 이 릴리스는 Streams Rebalance Protocol을 얼리 액세스로 도입함
  - Kafka Streams 애플리케이션용으로 설계된 브로커 주도 리밸런싱 시스템임

- 주요 기능:
- `group.protocol=streams`를 사용한 Core Streams Group Rebalance Protocol
- 태스크 이동을 최소화하는 Sticky Task Assignor
- Interactive Query 지원
- 새로운 StreamsGroupDescribe RPC 및 `kafka-streams-groups.sh`를 통한 CLI 도구

- 아직 지원되지 않음: 정적 멤버십, 토폴로지 업데이트, 고가용성 할당자, regex 패턴, 리셋 연산

#### 4.0.0 주요 변경 사항

- 이 릴리스는 EOS 버전 1 지원과, 버전 3.5까지 사용 중단(deprecated)된 다음 항목을 제거함:
- 이전 프로세서 API
- `KStream#through()` 메서드
- Transformer 관련 클래스
- `KStream#branch` 연산
- Window 빌더 메서드

### 참고 자료

- [Apache Kafka 공식 문서](https://kafka.apache.org/documentation/)
- [Kafka Streams 문서](https://kafka.apache.org/documentation/streams/)
- [Kafka Streams 개발자 가이드](https://kafka.apache.org/documentation/streams/developer-guide/)
- [Kafka Streams Javadoc](https://kafka.apache.org/javadoc/)
- [Kafka GitHub Repository](https://github.com/apache/kafka)
