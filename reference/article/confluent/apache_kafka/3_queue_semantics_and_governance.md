# Kafka 큐 시맨틱과 데이터 거버넌스

## 단순 파이프에서 스마트 데이터 플레인으로: Apache Kafka 헤더에 스키마 ID 도입

> **원문:** [From Dumb Pipes to a Smart Data Plane: Introducing Schema IDs in Apache Kafka® Headers](https://www.confluent.io/blog/schema-id-kafka-headers-data-governance/)
> **저자:** David Araujo, Director of Product Management
> **게시일:** 2026년 3월 10일 | **읽는 시간:** 9분

---

서비스 간에 Kafka로 JSON이나 바이트 데이터를 주고받을 때 스키마를 공유하지 않으면 각 팀이 기대하는 데이터 형식이 달라질 수 있습니다. 이 경우 같은 데이터를 분석이나 머신러닝에 재사용하기도 어렵습니다.

Confluent Schema Registry에 스키마를 등록하고 Kafka 메시지 헤더에 스키마 ID를 기록하면, 컨슈머는 이 ID로 메시지에 맞는 스키마를 조회할 수 있습니다.

### 헤더의 스키마 ID가 중요한 이유

역사적으로, Schema Registry를 사용할 때 Kafka 메시지는 페이로드 내에 직접 접두사로 숫자 스키마 ID를 포함합니다. 이 5바이트 블록은 컨슈머에게 역직렬화에 적합한 스키마를 어디서 찾을 수 있는지 알려줍니다.

Schema Registry 외부에서 스키마를 관리하던 토픽에 5바이트 접두사를 추가하면 기존 컨슈머가 메시지를 읽지 못할 수 있습니다. 이 경우 프로듀서와 컨슈머를 동시에 업그레이드해야 할 수도 있습니다.

스키마 ID를 헤더에 기록하면 기존 페이로드 형식을 유지할 수 있습니다. 헤더를 무시하는 컨슈머는 계속 같은 형식으로 메시지를 읽으므로 프로듀서와 컨슈머를 단계적으로 업그레이드할 수 있습니다.

### 스키마 검증과 데이터 재사용

Schema Registry에서 스키마 호환성을 검사하면 기존 컨슈머가 처리할 수 없는 변경을 조기에 발견할 수 있습니다. Apache Flink에서 이벤트를 처리하거나 Tableflow를 통해 레이크하우스에 데이터를 저장할 때도 같은 스키마를 활용할 수 있습니다.

### 작동 방식

#### 프로듀서 동작
이제 프로듀서는 실제 페이로드를 변경하지 않고 `HeaderSchemaIdSerializer` 속성을 설정하여 스키마 ID를 Kafka 헤더에 기록할 수 있습니다. 이를 통해 두 가지 핵심 시나리오가 가능해집니다.

##### 1. Schema Registry 외부 스키마에서 Schema Registry 내부 스키마로
Apache Avro™, Protocol Buffers (Protobuf), 또는 JSON을 Schema Registry 없이 전송하고 있다면, 페이로드 형식을 변경하지 않고 해당 외부 스키마를 메시지에 부착할 수 있습니다.

Kafka JSON 프로듀서 설정 예시:
```
producer.value.serializer=io.confluent.kafka.serializers.json.KafkaJsonSchemaSerializer
value.schema.id.serializer=io.confluent.kafka.serializers.schema.id.HeaderSchemaIdSerializer
```

이 설정을 사용하면:
- 페이로드는 원본 JSON 그대로 유지됩니다 (5바이트 접두사가 추가되지 않습니다).
- 스키마 ID가 Kafka 헤더에 기록되므로, 업그레이드된 컨슈머가 Schema Registry에 대해 데이터를 검증할 수 있습니다.
- 헤더를 무시하는 레거시 JSON 컨슈머는 원본 페이로드 형식이 변경되지 않았기 때문에 계속 동작합니다.

##### 2. 페이로드의 스키마 ID에서 헤더의 스키마 ID로
현재 페이로드의 숫자 스키마 ID를 사용하여 Schema Registry를 사용하고 있다면, 다운타임 없이 해당 메타데이터를 헤더로 이동할 수 있습니다:
- 먼저 최신 Confluent 클라이언트 버전으로 컨슈머를 업그레이드합니다.
- 업그레이드한 컨슈머는 헤더에서 먼저 ID를 찾고, 헤더에 ID가 없는 이전 메시지는 페이로드 접두사에서 ID를 읽습니다.
- 그런 다음 헤더 모드로 프로듀서를 업그레이드합니다:
```
value.schema.id.serializer=io.confluent.kafka.serializers.schema.id.HeaderSchemaIdSerializer
```

#### 컨슈머 동작
컨슈머 측에서는, 새로운 Confluent 디시리얼라이저가 헤더 우선, 접두사 후순위 조회 전략을 구현합니다:
- Kafka 헤더에서 스키마 ID를 찾습니다.
- 찾지 못하면, 레거시 페이로드 접두사로 폴백합니다.
- Schema Registry에서 적절한 스키마를 사용하여 레코드를 역직렬화합니다.

Kafka Avro 컨슈머 설정 예시:
```
consumer.value.deserializer=io.confluent.kafka.serializers.json.KafkaAvroDeserializer
```

이중 동작은 새로운 `DualSchemaIdDeserializer`를 통해 내부적으로 구현되므로, 클라이언트 라이브러리를 업그레이드하는 것 외에 추가 설정이 필요하지 않습니다.

### 헤더의 ID를 위한 새로운 형식
헤더를 사용할 때, 스키마 ID는 레거시 페이로드 접두사의 숫자 ID 대신 16바이트 전역 고유 식별자(GUID)로 표현됩니다. 이러한 GUID는 다음을 포함하는 전체 스키마 엔벨로프의 안정적인 핑거프린트 역할을 합니다:
- 형식화된 스키마
- 모든 스키마 참조
- 모든 규칙 및 메타데이터

내부적으로:
- 버전 바이트가 와이어 포맷 버전을 나타냅니다.
- 16바이트 스키마 GUID가 Kafka 헤더의 값으로 저장됩니다.
- GUID는 Schema Registry API를 통해 해석(resolve)할 수 있습니다. 예: `GET /schemas/guids/{guid}`.

### 헤더의 스키마 ID를 지원하는 클라이언트와 도구

- Schema Registry의 Java(8.1.1+), C/C++(0.1.0+), Python(2.13.0+), .NET(2.13.0+), Go(2.13.0+), JavaScript(1.8.0+) 클라이언트가 헤더의 스키마 ID를 지원합니다.
- Kafka Connect, Apache Flink, 브로커 측 스키마 유효성 검사, Confluent UI 및 CLI에서도 헤더의 스키마 ID를 사용할 수 있습니다.
- 원문 게시 당시 Confluent Cloud에서 이 기능을 지원했고, Confluent Platform은 8.2 버전부터 지원할 예정이었습니다.

### 마이그레이션 경로

#### 1. Schema Registry 없는 Avro, Protobuf, JSON → Schema Registry + 헤더
시작 지점: 프로듀서가 Schema Registry 없이 전송하고, 컨슈머가 페이로드를 직접 읽습니다.
목표: 페이로드를 변경하지 않으면서 더 나은 거버넌스를 위해 Schema Registry를 도입합니다.

업그레이드 계획:
1. Schema Registry에 스키마를 등록합니다 (UI, REST API, CLI를 통해; 또는 Maven 플러그인을 사용하여 샘플 메시지로부터 스키마를 도출; 또는 Confluent Cloud 콘솔을 사용하여 라이브 토픽 트래픽으로부터 스키마를 추론).
2. Confluent 시리얼라이저 + 헤더 모드로 프로듀서를 업그레이드합니다.
3. 원하는 속도에 맞춰 컨슈머를 Confluent 디시리얼라이저로 업그레이드합니다.

#### 2. 기존 Schema Registry (페이로드 접두사) → 헤더
시작 지점: 이미 5바이트 페이로드 접두사와 함께 Schema Registry를 사용 중입니다.
목표: 컨슈머를 중단시키지 않고 스키마 메타데이터를 헤더로 이동합니다.

업그레이드 계획:
- 먼저 컨슈머를 업그레이드합니다 (헤더 우선, 접두사 후순위 동작).
- 그런 다음 헤더 모드로 프로듀서를 업그레이드합니다.
