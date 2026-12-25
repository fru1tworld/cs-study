# Tempo CLI, HTTP API, 시각화

## Tempo CLI

> 원본: https://grafana.com/docs/tempo/latest/operations/tempo_cli/

<a id="개요"></a>
### 개요

`tempo-cli`는 Tempo의 백엔드 데이터를 직접 조회하고 관리하는 도구다. 아래 명령은 Tempo 2.x 기준이며, `list block`, `list index`, `view index`, `gen bloom`, `gen index`는 Tempo 3.0에서 제거되었다.

#### 주요 용도

- 블록 목록 조회
- 블록 메타데이터/내용 검사
- 손상된 블록의 인덱스/Bloom 필터 재생성
- 트레이스 직접 조회와 특정 트레이스 제거
- 마이그레이션

<a id="설치"></a>

### 설치

#### 바이너리 다운로드

[GitHub Releases](https://github.com/grafana/tempo/releases)에서 바이너리를 받아 설치한다.

```bash
curl -O -L https://github.com/grafana/tempo/releases/latest/download/tempo-cli_linux_amd64.tar.gz
tar -xvzf tempo-cli_linux_amd64.tar.gz
chmod +x tempo-cli
sudo mv tempo-cli /usr/local/bin/
```

#### Docker

```bash
docker run --rm grafana/tempo:latest tempo-cli <command>
```

#### 소스에서 빌드

```bash
git clone https://github.com/grafana/tempo.git
cd tempo
make tempo-cli
```

<a id="공통-옵션"></a>

### 공통 옵션

```bash
tempo-cli [global flags] <command> [command flags]
```

#### 백엔드 지정

```bash
--backend=s3              # local, s3, gcs, azure
--bucket=my-tempo-bucket
--config-file=/etc/tempo.yaml   # 또는 구성 파일에서
```

#### 백엔드별 옵션

- S3

  ```bash
  --s3-endpoint=s3.amazonaws.com
  --s3-user=$AWS_ACCESS_KEY_ID
  --s3-pass=$AWS_SECRET_ACCESS_KEY
  ```

- GCS, Azure: 전용 옵션 없이 `--bucket`에 버킷(컨테이너) 이름을 지정하고, 나머지 설정은 `--config-file`로 전달

#### 출력 옵션

출력 형식을 고르는 공통 옵션은 없다. `list blocks`는 결과를 표로 출력한다.

<a id="list-명령"></a>

### list 명령

#### `list blocks`

- 테넌트의 블록 목록 조회

```bash
tempo-cli list blocks \
  --backend=s3 \
  --bucket=my-tempo \
  <tenant-id>
```

- 출력 열: `id`, `lvl`(컴팩션 레벨), `objects`, `size`, `encoding`, `vers`(블록 형식), `window`(컴팩션 윈도), `start`, `end`, `duration`, `age`
- `--include-compacted`를 지정하면 컴팩션된 블록도 포함하고 `cmp` 열을 추가함

#### `list cache-summary`

- 캐시 요약

#### `list compaction-summary`

- 압축 통계

```bash
tempo-cli list compaction-summary <tenant-id>
```

#### `list block`

- 특정 블록 상세

```bash
tempo-cli list block <tenant-id> <block-id>
```

#### `list index`

- 블록의 인덱스 정보

```bash
tempo-cli list index <tenant-id> <block-id>
```

#### `list column`

- 블록에서 지정한 Parquet 컬럼의 값 출력 (예: 트레이스 ID)

```bash
tempo-cli list column <tenant-id> <block-id> TraceID
```

<a id="view-명령"></a>

### view 명령

#### `view index`

- 인덱스 내용 보기

```bash
tempo-cli view index <tenant-id> <block-id>
```

#### `view schema`

- 블록의 Parquet 스키마 보기

```bash
tempo-cli view schema <tenant-id> <block-id>
```

<a id="query-명령"></a>

### query 명령

#### `query search`

- 시간 범위 안의 블록에서 속성 이름과 값으로 검색

```bash
tempo-cli query search \
  --backend=s3 \
  --bucket=my-tempo \
  service.name frontend \
  2024-01-01T00:00:00 2024-01-02T00:00:00 \
  <tenant-id>
```

- TraceQL 검색은 Tempo API에 질의하는 `query api search` 사용:

```bash
tempo-cli query api search tempo:3200 \
  '{ resource.service.name = "frontend" && status = error }' \
  2024-01-01T00:00:00Z 2024-01-02T00:00:00Z
```

#### 트레이스 ID로 직접 조회

```bash
tempo-cli query trace-id <trace-id> <tenant-id>
```

<a id="analyse-명령"></a>

### analyse 명령

#### `analyse blocks`

- 블록 통계 분석

```bash
tempo-cli analyse blocks \
  --backend=s3 \
  --bucket=my-tempo \
  <tenant-id>
```

- 분석 항목:
- 평균 블록 크기
- 트레이스/스팬 수 분포
- 압축 레벨 분포
- 시간 범위 분포

#### `analyse block`

- 특정 블록 분석

```bash
tempo-cli analyse block <tenant-id> <block-id>
```

- 출력:
- 스팬 속성 카디널리티
- 자주 사용된 속성 키
- Parquet 컬럼별 크기
- Bloom 필터 통계

#### 활용

```bash
# Dedicated columns 후보 식별
tempo-cli analyse block <tenant-id> <block-id> | head -20
```

분석 결과에서 자주 사용되는 속성을 찾아 `parquet_dedicated_columns`에 추가할 후보로 검토한다.

<a id="migrate-명령"></a>

### migrate 명령

#### `migrate tenant`

- 테넌트 ID 변경 또는 데이터 이동

```bash
tempo-cli migrate tenant <source-tenant> <dest-tenant> \
  --source-config-file=source-tempo.yaml \
  --config-file=dest-tempo.yaml
```

#### Parquet 버전 변환

- Parquet 버전 변환 (예: vParquet3 → vParquet4, vParquet4 → vParquet5).

```bash
# vParquet3 → vParquet4
tempo-cli parquet convert-3to4 <in-file> [<out-path>]

# vParquet4 → vParquet5
tempo-cli parquet convert-4to5 <in-file> [<out-path>]
```

> Compactor가 자동으로 새 버전으로 변환하지만, 변환을 앞당겨야 한다면 이 명령을 사용한다.

<a id="gen-명령"></a>

### gen 명령

#### `gen bloom`

- 블록의 Bloom 필터 재생성

```bash
tempo-cli gen bloom --backend=local --bucket=<path>/ \
  <tenant-id> <block-id> <bloom-fp> <bloom-shard-size>
```

- Bloom 필터가 손상되었을 때 복구에 사용
- 블록을 로컬로 내려받아 실행하고, 생성된 파일을 백엔드에 다시 업로드
- `v2` 형식 블록만 지원하며, Parquet 블록에는 사용할 수 없음 (`gen index`도 동일)

#### `gen index`

- 블록 인덱스 재생성

```bash
tempo-cli gen index --backend=local --bucket=<path>/ <tenant-id> <block-id>
```

<a id="기타-명령"></a>

### 기타 명령

#### `rewrite-blocks drop-traces`

- 블록을 다시 써서 특정 트레이스 제거

```bash
tempo-cli rewrite-blocks drop-traces <tenant-id> <trace-ids>
```

- `--drop-trace`를 지정해야 실제로 제거함
- 블록을 다시 쓰는 동안 블록이 중복되지 않도록 컴팩션을 먼저 중지해야 함

### 운영 시나리오

#### 1. 손상된 블록 식별 및 처리

```bash
# 1. 쿼리 오류 메시지에 나온 블록 확인
tempo-cli list block <tenant-id> <block-id>

# 2. v2 형식 블록이면 로컬로 내려받아 Bloom/인덱스 재생성 후 다시 업로드
tempo-cli gen bloom --backend=local --bucket=<path>/ \
  <tenant-id> <block-id> <bloom-fp> <bloom-shard-size>
tempo-cli gen index --backend=local --bucket=<path>/ <tenant-id> <block-id>

# 3. 데이터 파일이 손상되었으면 백엔드 스토리지에서 블록 삭제 (S3 예시)
aws s3 rm --recursive s3://my-tempo/<tenant-id>/<block-id>/
```

> 삭제한 블록의 데이터는 잃게 되므로 백업한 뒤 진행한다.

#### 2. 카디널리티 분석 (전용 컬럼 결정)

```bash
# 분석할 블록 ID 확인
tempo-cli list blocks <tenant-id>

# 각 블록의 속성 사용 빈도 분석
for block in <block-id-1> <block-id-2>; do
  tempo-cli analyse block <tenant-id> $block
done

# 자주 사용되는 속성 → tempo.yaml의 parquet_dedicated_columns에 추가
```

#### 3. 마이그레이션

```bash
# 1. 새 백엔드로 데이터 복사
aws s3 sync s3://old-tempo-bucket s3://new-tempo-bucket

# 2. 또는 tempo-cli로
tempo-cli migrate tenant tenant-1 tenant-1 \
  --source-config-file=old-tempo.yaml \
  --config-file=new-tempo.yaml

# 3. Tempo 구성 변경
# storage.trace.backend: gcs
# storage.trace.gcs.bucket_name: new-tempo-bucket

# 4. 재시작
```

#### 4. 디스크 사용량 분석

```bash
# 블록별 크기 확인 (Size 열)
tempo-cli list blocks <tenant-id>

# 압축 레벨별 요약
tempo-cli list compaction-summary <tenant-id>
```

#### 5. 트레이스 백필 (외부 검증)

```bash
# 1. 트레이스 ID 목록 (예: 의심 사례)
TRACE_IDS=("abc123" "def456" "ghi789")

# 2. 각각 조회
for tid in "${TRACE_IDS[@]}"; do
  echo "=== Trace: $tid ==="
  tempo-cli query trace-id $tid tenant-1
done
```

## Tempo HTTP API 레퍼런스

> 원본: https://grafana.com/docs/tempo/latest/api_docs/

### 개요

Tempo의 HTTP API는 기본적으로 3200 포트를 사용하며, 다음 기능을 제공한다.

- 트레이스 조회 (TraceID 기반)
- TraceQL 검색
- 메트릭 쿼리 (TraceQL Metrics)
- 태그/속성 디스커버리

<a id="공통-사항"></a>

### 공통 사항

#### 인증 헤더

- 멀티 테넌시를 활성화한 경우:

```
X-Scope-OrgID: <tenant-id>
```

#### 시간 형식

- 파라미터: `start`, `end`
  - 형식: Unix seconds 또는 RFC3339

#### 응답 코드

- 200: 성공
- 400: 잘못된 쿼리
- 404: 트레이스 없음
- 422: 처리 불가 (한도 초과)
- 429: Rate Limit
- 5xx: 서버 에러

<a id="트레이스-조회"></a>

### 트레이스 조회

#### `GET /api/traces/<traceID>`

- 특정 TraceID 조회

```bash
curl -H "X-Scope-OrgID: tenant-1" \
  http://tempo:3200/api/traces/2c1b3d8f9e7a4c6b
```

- 응답

  - OTLP/JSON 형식:

  ```json
  {
    "batches": [
      {
        "resource": {
          "attributes": [
            {"key": "service.name", "value": {"stringValue": "frontend"}}
          ]
        },
        "scopeSpans": [
          {
            "spans": [
              {
                "traceId": "...",
                "spanId": "...",
                "name": "HTTP GET /api/users",
                "startTimeUnixNano": "1700000000000000000",
                "endTimeUnixNano": "1700000000100000000",
                "attributes": [...]
              }
            ]
          }
        ]
      }
    ]
  }
  ```

#### `GET /api/v2/traces/<traceID>`

- 확장된 V2 응답 형식

- 옵션:

```bash
?start=1700000000        # 검색 범위 시작
?end=1700003600          # 검색 범위 종료
```

#### Trace 청크 응답

- 트레이스가 크면 여러 청크로 나뉘어 응답됨:

```json
{
  "trace": { "batches": [...] },
  "metrics": {
    "inspectedBytes": "1234567",
    "inspectedTraces": 5
  }
}
```

<a id="traceql-검색"></a>

### TraceQL 검색

#### `GET /api/search`

- TraceQL로 트레이스 검색

```bash
curl -G "http://tempo:3200/api/search" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={ resource.service.name = "frontend" && status = error }' \
  --data-urlencode 'start=1700000000' \
  --data-urlencode 'end=1700003600' \
  --data-urlencode 'limit=20' \
  --data-urlencode 'spss=10'
```

- `q`: TraceQL 쿼리
- `start`: 시작 시간
- `end`: 종료 시간
- `limit`: 반환할 트레이스 수
- `spss`: 트레이스당 최대 스팬 수

- 응답

  ```json
  {
    "traces": [
      {
        "traceID": "abc123...",
        "rootServiceName": "frontend",
        "rootTraceName": "HTTP GET /api/users",
        "startTimeUnixNano": "1700000000000000000",
        "durationMs": 150,
        "spanSets": [
          {
            "spans": [
              {
                "spanID": "...",
                "startTimeUnixNano": "...",
                "durationNanos": "1000000",
                "attributes": [...]
              }
            ],
            "matched": 1
          }
        ]
      }
    ],
    "metrics": {
      "inspectedTraces": 1234,
      "inspectedBytes": "5678901",
      "completedJobs": 10,
      "totalJobs": 10
    }
  }
  ```

#### 레거시: `GET /api/search` (key=value)

- 기존 key=value 방식으로, 현재는 TraceQL 사용을 권장함:

```bash
curl -G "http://tempo:3200/api/search" \
  --data-urlencode 'service.name=frontend' \
  --data-urlencode 'minDuration=100ms' \
  --data-urlencode 'start=1700000000' \
  --data-urlencode 'end=1700003600'
```

<a id="태그속성-조회"></a>

### 태그/속성 조회

#### `GET /api/search/tags`

- 사용 가능한 태그 키 목록

```bash
curl -G "http://tempo:3200/api/search/tags" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'scope=resource'   # span, resource, intrinsic, all
```

- 응답:

```json
{
  "tagNames": ["service.name", "service.namespace", "cluster", "region"]
}
```

#### `GET /api/v2/search/tags`

- V2: scope별로 분리된 응답

```bash
curl -G "http://tempo:3200/api/v2/search/tags" \
  -H "X-Scope-OrgID: tenant-1"
```

```json
{
  "scopes": [
    {
      "name": "span",
      "tags": ["http.method", "http.status_code", ...]
    },
    {
      "name": "resource",
      "tags": ["service.name", "k8s.namespace.name", ...]
    },
    {
      "name": "intrinsic",
      "tags": ["name", "duration", "status", ...]
    }
  ]
}
```

#### `GET /api/search/tag/<tag>/values`

- 특정 태그의 값 목록

```bash
curl -G "http://tempo:3200/api/search/tag/service.name/values" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={resource.cluster="us-east-1"}'   # 옵션: 필터
```

- 응답:

```json
{
  "tagValues": ["frontend", "backend", "checkout", "payment"]
}
```

#### `GET /api/v2/search/tag/<tag>/values`

- 타입 정보가 포함됨:

```json
{
  "tagValues": [
    {"type": "string", "value": "frontend"},
    {"type": "string", "value": "backend"}
  ]
}
```

<a id="traceql-metrics"></a>

### TraceQL Metrics

#### `GET /api/metrics/query`

- Instant 메트릭 쿼리

```bash
curl -G "http://tempo:3200/api/metrics/query" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={resource.service.name="api"} | rate()' \
  --data-urlencode 'start=1700000000' \
  --data-urlencode 'end=1700003600'
```

#### `GET /api/metrics/query_range`

- Range 메트릭 쿼리

```bash
curl -G "http://tempo:3200/api/metrics/query_range" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={resource.service.name="api"} | rate()' \
  --data-urlencode 'start=1700000000' \
  --data-urlencode 'end=1700003600' \
  --data-urlencode 'step=60s'
```

- 응답 (Prometheus 호환)

  ```json
  {
    "status": "success",
    "data": {
      "resultType": "matrix",
      "result": [
        {
          "metric": {"__name__": "rate"},
          "values": [
            [1700000000, "12.5"],
            [1700000060, "13.1"]
          ]
        }
      ]
    }
  }
  ```

#### Metric 함수 예시

```bash
# 초당 스팬 수
?q={status=error} | rate()

# 시간 윈도우 카운트
?q={status=error} | count_over_time()

# 분위수
?q={resource.service.name="api"} | quantile_over_time(duration, 0.95)

# 히스토그램
?q={resource.service.name="api"} | histogram_over_time(duration)

# 그룹화
?q={status=error} | rate() by (resource.service.name)

# 비교
?q={status=error} | compare({status=ok})
```

<a id="수집-api"></a>

### 수집 API

#### OTLP

- gRPC: `4317`

  - OpenTelemetry SDK에서 gRPC로 직접 전송함

- HTTP: `4318`

  ```bash
  curl -X POST -H "Content-Type: application/x-protobuf" \
    -H "X-Scope-OrgID: tenant-1" \
    --data-binary @traces.pb \
    http://tempo:4318/v1/traces
  ```

#### Jaeger

- Thrift HTTP: `14268`

  ```bash
  curl -X POST -H "Content-Type: application/x-thrift" \
    --data-binary @jaeger.thrift \
    http://tempo:14268/api/traces
  ```

- gRPC: `14250`

- Thrift Compact UDP: `6831`

- Thrift Binary UDP: `6832`

#### Zipkin: `9411`

```bash
curl -X POST -H "Content-Type: application/json" \
  -d '[{"id":"abc","traceId":"def","name":"op","timestamp":1700000000000000,"duration":100000}]' \
  http://tempo:9411/api/v2/spans
```

#### OpenCensus: `55678`

- 레거시 프로토콜

<a id="관리헬스-api"></a>

### 관리/헬스 API

#### `GET /ready`

- 준비 상태

```bash
curl http://tempo:3200/ready
# Ready
```

#### `GET /metrics`

- Prometheus 형식 자체 메트릭

#### `GET /config`

- 현재 활성 구성을 반환함
  - 일부 필드는 마스킹됨

```bash
curl http://tempo:3200/config
```

#### `GET /services`

- 실행 중인 서비스 목록

```bash
curl http://tempo:3200/services
```

- 응답:

```
distributor => Running
ingester => Running
querier => Running
query-frontend => Running
compactor => Running
```

#### `GET /memberlist`

- Memberlist 가십 클러스터 상태

```bash
curl http://tempo:3200/memberlist
```

#### `GET /ingester/ring`

- Ingester 해시 링

```bash
curl http://tempo:3200/ingester/ring
```

#### `GET /compactor/ring`

- Compactor 해시 링

#### `GET /distributor/ring`

- Distributor 해시 링 (HA Tracker).

#### `GET /metrics-generator/ring`

- Metrics Generator 해시 링

#### `POST /shutdown`

- 정상 종료 (블록 플러시 후).

```bash
curl -X POST http://tempo:3200/shutdown
```

#### `GET /flush`

- Ingester의 메모리 트레이스를 즉시 플러시함

```bash
curl http://tempo:3200/flush
```

#### `GET /debug/pprof/*`

- Go pprof 프로파일 (디버깅).

```bash
curl http://tempo:3200/debug/pprof/heap > heap.pprof
curl http://tempo:3200/debug/pprof/profile?seconds=30 > cpu.pprof

go tool pprof heap.pprof
```

<a id="echo--buildinfo"></a>

### Echo / Buildinfo

#### `GET /api/echo`

- 수신한 헤더와 본문을 그대로 응답함 (디버깅용).

```bash
curl -H "X-Scope-OrgID: tenant-1" \
  -H "X-Custom: value" \
  http://tempo:3200/api/echo
```

#### `GET /api/status/buildinfo`

- Tempo 버전 정보

```bash
curl http://tempo:3200/api/status/buildinfo
```

- 응답:

```json
{
  "version": "2.4.0",
  "branch": "HEAD",
  "buildDate": "2024-04-01",
  "revision": "abc1234",
  "buildUser": "ci"
}
```

#### `GET /api/overrides`

- 현재 적용 중인 테넌트별 overrides를 조회함 (관리자용).

### API 사용 예시 모음

#### 1. 에러 트레이스 모니터링

```bash
# 최근 1시간 에러 스팬 수
curl -G "http://tempo:3200/api/metrics/query" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={status=error} | count_over_time()' \
  --data-urlencode 'since=1h'
```

#### 2. 서비스별 P95 지연

```bash
curl -G "http://tempo:3200/api/metrics/query_range" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={resource.service.name=~".+"} | quantile_over_time(duration, 0.95) by (resource.service.name)' \
  --data-urlencode 'start='$(date -d '1 hour ago' +%s) \
  --data-urlencode 'end='$(date +%s) \
  --data-urlencode 'step=60s'
```

#### 3. 자동화 스크립트: 느린 트레이스 알림

```bash
#!/bin/bash
SLOW_TRACES=$(curl -s -G "http://tempo:3200/api/search" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode 'q={duration > 5s}' \
  --data-urlencode "start=$(date -d '5 min ago' +%s)" \
  --data-urlencode "end=$(date +%s)" \
  --data-urlencode 'limit=100' | jq '.traces | length')

if [ "$SLOW_TRACES" -gt 10 ]; then
  echo "ALERT: $SLOW_TRACES slow traces detected!"
fi
```

#### 4. CI/CD에 통합 (Smoke Test)

```bash
# 배포 후 새 버전의 에러 트레이스 확인
ERROR_COUNT=$(curl -s -G "http://tempo:3200/api/search" \
  -H "X-Scope-OrgID: tenant-1" \
  --data-urlencode "q={resource.service.version=\"$VERSION\" && status=error}" \
  --data-urlencode "start=$(date -d '5 min ago' +%s)" \
  --data-urlencode "end=$(date +%s)" | jq '.traces | length')

if [ "$ERROR_COUNT" -gt 0 ]; then
  echo "Deployment validation failed: $ERROR_COUNT error traces"
  exit 1
fi
```

## Tempo 시각화 (Grafana 통합)

> 원본: https://grafana.com/docs/tempo/latest/getting-started/tempo-in-grafana/

### 개요

Grafana에 Tempo를 연결하면 트레이스를 검색하고 스팬별 실행 시간을 살펴볼 수 있다. 로그와 메트릭도 연결하면 같은 요청을 여러 데이터소스에서 이어서 확인할 수 있다.

- 트레이스 검색 (TraceID, TraceQL)
- 트레이스 시각화 (Span 시계열, Timeline)
- Service Graph (자동 의존성 그래프)
- 로그/메트릭 연결 (Trace ↔ Logs ↔ Metrics)
- APM 대시보드 (Span Metrics)

<a id="tempo-데이터소스-추가"></a>

### Tempo 데이터소스 추가

#### UI에서

- 1\. Connections → Data sources → Add new
- 2\. Tempo 선택
- 3\. URL: `http://tempo:3200`
- 4\. Save & test

#### Provisioning

```yaml
# /etc/grafana/provisioning/datasources/tempo.yaml
apiVersion: 1

datasources:
  - name: Tempo
    type: tempo
    access: proxy
    url: http://tempo:3200
    uid: tempo
    
    jsonData:
      # 멀티 테넌시
      httpHeaderName1: X-Scope-OrgID
      
      # Trace to logs (Tempo → Loki)
      tracesToLogsV2:
        datasourceUid: loki
        spanStartTimeShift: '-1m'
        spanEndTimeShift: '1m'
        tags:
          - key: 'service.name'
            value: 'service'
          - key: 'k8s.namespace.name'
            value: 'namespace'
        filterByTraceID: true
        filterBySpanID: false
        customQuery: true
        query: '{$${__tags}} |= "$${__span.traceId}"'
      
      # Trace to metrics (Tempo → Mimir)
      tracesToMetrics:
        datasourceUid: mimir
        spanStartTimeShift: '-2m'
        spanEndTimeShift: '2m'
        tags:
          - key: 'service.name'
            value: 'service'
        queries:
          - name: 'Sample query'
            query: 'sum(rate(traces_spanmetrics_calls_total{$${__tags}}[5m]))'
      
      # Service Map
      serviceMap:
        datasourceUid: mimir
      
      # Node Graph
      nodeGraph:
        enabled: true
      
      # Span bar (스팬 표시 옵션)
      spanBar:
        type: 'Tag'
        tag: 'http.method'
      
      # Streaming search (실험적)
      streamingEnabled:
        search: true
        metrics: true
      
      # Trace Drilldown
      traceQuery:
        timeShiftEnabled: true
        spanStartTimeShift: '-1h'
        spanEndTimeShift: '1h'
    
    secureJsonData:
      httpHeaderValue1: 'tenant-1'
```

<a id="explore에서-트레이스-보기"></a>

### Explore에서 트레이스 보기

#### Query Type

Tempo Explore에서는 다음 네 가지 쿼리 타입을 선택할 수 있다.

- Search: TraceQL로 검색
- TraceID: 특정 트레이스 직접 조회
- Service Graph: 서비스 그래프
- Search (legacy): key=value 형식 (구식)

#### TraceQL Search

```traceql
{ resource.service.name = "frontend" && status = error && duration > 100ms }
```

- Query Builder

  서비스, 스팬 이름, 속성, 시간과 지속 시간, 상태를 UI에서 선택해 검색 조건을 구성한다.

#### TraceID 조회

- 직접 입력하거나 다른 데이터에서 클릭으로 이동

#### 결과 표시

검색 결과에는 트레이스 ID, Root Service Name, Root Span Name, Start Time, Duration이 표시된다. 행을 클릭하면 Timeline view에서 해당 트레이스의 상세 내용을 볼 수 있다.

<a id="service-graph"></a>

### Service Graph

#### 자동 생성

- Tempo Metrics Generator가 활성화되어 있으면 자동으로 서비스 그래프 메트릭 생성

#### Grafana에서 보기

- Explore → Tempo → Service Graph 탭

#### 그래프 요소

```
┌──────────┐  요청 수    ┌──────────┐
│ frontend │ ─────────> │   api    │
└──────────┘  에러율    └──────────┘
                │ P95 지연    │
                └──────────────┘
                   │
                   v
           ┌──────────────┐
           │  postgresql  │
           └──────────────┘
```

노드나 연결선에 마우스를 올리면 분당 요청 수, 에러율, P50/P95/P99 지연 시간이 표시된다.

#### 노드 클릭 → 액션

- 해당 서비스의 트레이스 검색
- Span Metrics 패널로 이동
- 관련 로그 조회 (Loki 연결 시)

<a id="node-graph"></a>

### Node Graph

- 대시보드 패널로도 사용 가능

#### 패널 추가

- 1\. Add visualization → Node Graph
- 2\. 데이터소스: Tempo (또는 Mimir)
- 3\. 쿼리:

```promql
# Mimir 데이터소스 사용 시
sum by (client, server) (
  rate(traces_service_graph_request_total[5m])
)
```

#### 활용

- 대시보드에 영구 표시
- 시간 범위에 따른 변화 관찰
- 변수와 결합 (네임스페이스/클러스터별)

<a id="span-패널"></a>

### Span 패널

#### Trace View 패널

- 대시보드에 트레이스를 직접 표시

```yaml
# 패널 쿼리
queryType: traceID
query: ${__data.fields.traceID}
```

#### Span 시계열 (Span Bar Display)

각 스팬을 시간 축에 맞춰 가로 막대로 표시한다.

#### Span 속성 표시

막대에 추가 정보를 표시하려면 `spanBar`를 설정한다. 아래 예제는 각 스팬 옆에 HTTP 메서드를 표시한다.

```yaml
spanBar:
  type: Tag           # None, Duration, Tag
  tag: http.method
```

<a id="데이터소스-간-연결"></a>

### 데이터소스 간 연결

트레이스에서 관련 로그와 메트릭으로 이동하려면 Tempo 데이터소스에 연결 대상을 설정한다. 반대 방향으로 이동할 때는 Loki의 Derived Fields나 Mimir의 Exemplars에 트레이스 ID를 연결한다.

#### Logs ↔ Traces

- Tempo → Loki (Trace to Logs)

  - 트레이스를 보다가 관련 로그로 이동:

  ```yaml
  tracesToLogsV2:
    datasourceUid: loki
    spanStartTimeShift: '-1m'
    spanEndTimeShift: '1m'
    tags:
      - key: service.name
        value: service
    customQuery: true
    query: '{$${__tags}} |= "$${__span.traceId}"'
  ```

  - 스팬 우측 메뉴 → Logs for this span 클릭 → Loki 쿼리로 이동

- Loki → Tempo (Derived Fields)

  - 로그에서 trace_id 클릭 → 트레이스로 이동:

  ```yaml
  # Loki 데이터소스
  derivedFields:
    - name: TraceID
      matcherRegex: '"trace_id":"(\w+)"'
      url: '$${__value.raw}'
      datasourceUid: tempo
  ```

#### Metrics ↔ Traces

- Tempo → Mimir (Trace to Metrics)

  ```yaml
  tracesToMetrics:
    datasourceUid: mimir
    spanStartTimeShift: '-2m'
    spanEndTimeShift: '2m'
    tags:
      - key: service.name
        value: service
    queries:
      - name: Request Rate
        query: 'sum(rate(traces_spanmetrics_calls_total{$${__tags}}[5m]))'
      - name: Error Rate
        query: 'sum(rate(traces_spanmetrics_calls_total{$${__tags}, status_code="STATUS_CODE_ERROR"}[5m]))'
  ```

- Mimir → Tempo (Exemplars)

  - 메트릭 차트의 점에 trace ID가 포함됨:

  ```yaml
  # Mimir 데이터소스
  exemplarTraceIdDestinations:
    - name: trace_id
      datasourceUid: tempo
  ```

  - 차트 점을 클릭하면 해당 트레이스로 이동

<a id="traces-drilldown-plugin"></a>

### Traces Drilldown (Plugin)

#### 개요

- 쿼리 없이 클릭만으로 트레이스를 탐색하는 Grafana 플러그인

#### 설치

```bash
grafana-cli plugins install grafana-exploretraces-app
```

- 또는 Grafana Cloud에서 자동 활성화

#### 사용

- 1\. Grafana → Explore → Traces Drilldown
- 2\. 시간 범위 선택
- 3\. 자동 표시:
  - 서비스 목록과 RED 메트릭
  - 가장 느린/에러 많은 서비스 강조
- 4\. 서비스 클릭 → 해당 서비스의 스팬 분석
- 5\. 스팬 클릭 → 트레이스 상세

#### 활용

시스템 구조를 미리 알지 못해도 서비스 목록과 강조된 이상 징후를 보며 탐색할 수 있다. 문제가 의심되는 서비스를 선택해 디버깅을 시작한다.

<a id="apm-대시보드"></a>

### APM 대시보드

#### Tempo + Span Metrics 활용

Metrics Generator가 만든 메트릭으로 서비스별 요청 수, 에러율, 지연 시간을 표시한다. 아래 패널들을 함께 배치하면 이상 징후를 찾은 뒤 해당 서비스의 트레이스와 의존 관계를 이어서 살펴볼 수 있다.

#### 핵심 패널

- 1. RED 메트릭 (서비스별)

  - Rate:

  ```promql
  sum by (service) (
    rate(traces_spanmetrics_calls_total[5m])
  )
  ```

  - Errors:

  ```promql
  sum by (service) (
    rate(traces_spanmetrics_calls_total{status_code="STATUS_CODE_ERROR"}[5m])
  )
  /
  sum by (service) (
    rate(traces_spanmetrics_calls_total[5m])
  )
  ```

  - Duration P95:

  ```promql
  histogram_quantile(0.95,
    sum by (service, le) (
      rate(traces_spanmetrics_latency_bucket[5m])
    )
  )
  ```

- 2. Service Graph 패널

  - Node Graph 패널 사용

- 3. Top N 느린 엔드포인트

  ```promql
  topk(10,
    histogram_quantile(0.95,
      sum by (service, span_name, le) (
        rate(traces_spanmetrics_latency_bucket[5m])
      )
    )
  )
  ```

- 4. 의존성 변화 (변경 감지)

  ```promql
  # 새 의존성 출현
  sum by (client, server) (
    rate(traces_service_graph_request_total[5m])
  )
  unless
  sum by (client, server) (
    rate(traces_service_graph_request_total[1h] offset 1h)
  )
  ```

#### 변수

```
$service = label_values(traces_spanmetrics_calls_total, service)
$cluster = label_values(traces_spanmetrics_calls_total, cluster)
```

<a id="공식-대시보드"></a>

### 공식 대시보드

#### Tempo Mixin

```bash
jb install github.com/grafana/tempo/operations/tempo-mixin@main
jsonnet -J vendor mixin.libsonnet > dashboards.json
```

- 포함:
- Tempo / Operational: 컴포넌트 운영
- Tempo / Reads: 검색/조회 경로
- Tempo / Writes: 수집 경로
- Tempo / Resources: CPU/메모리/네트워크
- Tempo / Tenants: 테넌트별 사용량

#### Grafana.com 대시보드

- 검색: https://grafana.com/grafana/dashboards/?search=tempo

- 추천:
- Tempo Operational
- APM Dashboard (Tempo + Mimir)
- Service Graph Dashboard

#### Import

```
Dashboards → Import → grafana.com → ID 입력
```

#### 커스텀 대시보드 모범 사례

- 1\. 메트릭 + 트레이스 + 로그 한 화면
  - 좌측: 시계열 메트릭
  - 중간: 트레이스 검색
  - 우측: 관련 로그
- 2\. 시간 범위 동기화: 모든 패널이 같은 시간 범위
- 3\. 변수 활용: `$service`, `$env` 등 드릴다운 가능
- 4\. Exemplar 활성화: 메트릭에서 트레이스로 빠른 점프
