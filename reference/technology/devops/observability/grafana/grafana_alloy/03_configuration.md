# Alloy 구성 문법과 구성 블록 레퍼런스

## Alloy 구성 (Configuration Syntax)

> 원본: https://grafana.com/docs/alloy/latest/concepts/configuration-syntax/

<a id="구성-언어-개요"></a>
### 구성 언어 개요

Alloy는 HCL과 문법 구조가 유사한 자체 구성 언어(Alloy syntax)를 사용한다. 이전에는 River라는 이름으로 불렸다.

#### 특징

- 선언적
- 타입 안전 (정적 타입 체크)
- 표현식 지원
- 컴포넌트 그래프 자동 생성

#### 기본 구조

```alloy
// 주석은 // 또는 /* */

// 블록(Block) - 컴포넌트나 설정
component_type "label" {
  attribute_name = value
  
  nested_block {
    nested_attribute = value
  }
}

// 단일 행 주석
attribute = value
```

<a id="블록blocks"></a>

### 블록(Blocks)

#### 컴포넌트 블록

```alloy
prometheus.scrape "default" {
  targets    = [{__address__ = "localhost:8080"}]
  forward_to = [prometheus.remote_write.mimir.receiver]
}
```

- `prometheus.scrape`: 컴포넌트 종류
- `"default"`: 사용자 정의 라벨 (같은 컴포넌트 종류 내에서 고유해야 함)

#### 설정 블록 (라벨 없음)

```alloy
logging {
  level = "info"
}

tracing {
  sampling_fraction = 0.1
}

// argument와 export는 라벨을 가짐
argument "endpoint" {
  optional = false
}

export "receiver" {
  value = loki.write.default.receiver
}
```

#### 중첩 블록

```alloy
prometheus.remote_write "mimir" {
  endpoint {
    url = "http://mimir:9009/api/v1/push"
    
    basic_auth {
      username = "user"
      password = sys.env("MIMIR_PASSWORD")
    }
    
    queue_config {
      capacity        = 10000
      max_shards      = 30
    }
  }
  
  external_labels = {
    cluster = "prod",
  }
}
```

<a id="속성attributes"></a>

### 속성(Attributes)

#### 단순 속성

```alloy
url      = "http://example.com"
timeout  = "30s"
retries  = 5
enabled  = true
labels   = ["a", "b", "c"]
```

#### 복잡한 값

```alloy
endpoint = {
  url = "http://example.com"
  headers = {
    "X-Custom" = "value",
  }
}

targets = [
  {__address__ = "host1:9090", job = "node"},
  {__address__ = "host2:9090", job = "node"},
]
```

#### 비밀(Secret) 타입

- 비밀 값은 `secret` 타입으로 자동 처리 → 로그/UI에 마스킹됨

```alloy
basic_auth {
  username = "user"
  password = sys.env("PASSWORD")  // 자동 secret
}
```

#### 라벨 객체

```alloy
external_labels = {
  cluster = "prod",
  region  = "us-east-1",
}
```

<a id="표현식expressions"></a>

### 표현식(Expressions)

#### 리터럴

```alloy
"hello"           // String
42                // Number
3.14              // Float
true              // Bool
"30s"             // Duration (string)
[1, 2, 3]         // List
{a = 1, b = 2}    // Object
```

#### 컴포넌트 출력 참조

```alloy
forward_to = [prometheus.remote_write.mimir.receiver]
targets    = discovery.kubernetes.pods.targets
```

#### 산술 연산

```alloy
total = (a + b) * 2
half  = total / 2
```

#### 비교 / 논리

```alloy
condition = (count > 100) && (status == "ok")
```

#### 문자열 연산

```alloy
url      = "http://" + sys.env("HOST") + ":" + sys.env("PORT")
greeting = format("Hello, %s!", name)
```

#### 표준 라이브러리 함수

```alloy
host    = sys.env("HOSTNAME")
content = local.file.secret.content   // 파일 읽기는 local.file 컴포넌트 사용
data    = encoding.from_json(local.file.data.content)
os      = constants.os
```

#### 조건부

삼항 연산자(`? :`)는 없다. 객체를 키로 조회하고, 일치하는 키가 없을 때의 값은 `coalesce`로 정한다.

```alloy
endpoint = coalesce({"prod" = "https://prod.api"}[sys.env("ENV")], "https://dev.api")
```

#### 리스트/객체 컴프리헨션 (간접적)

```alloy
all_targets = concat(
  discovery.kubernetes.pods.targets,
  discovery.kubernetes.services.targets,
)
```

<a id="데이터-타입"></a>

### 데이터 타입

- `number`: 숫자, 예 `42`, `3.14`
- `string`: 문자열, 예 `"hello"`
- `bool`: 불리언, 예 `true`, `false`
- `duration`: 기간 (문자열로 표현), 예 `"30s"`, `"1h"`
- `list`: 목록, 예 `[1, 2, 3]`
- `map`: 키-값, 예 `{a = 1}`
- `secret`: 비밀 값 (자동)
- `capsule`: 컴포넌트 간 전달 객체 (receiver 등, 특수)
- `null`: 빈 값, 예 `null`

#### Capsule 타입

- 컴포넌트 간 전달되는 특수 객체, 예: `receiver`, `targets`.

```alloy
loki.process "extract" {
  forward_to = [loki.write.default.receiver]  // capsule 전달
}
```

<a id="참조reference와-그래프"></a>

### 참조(Reference)와 그래프

#### 컴포넌트 참조

```
<component_type>.<label>.<exported_field>
```

예를 들어 다음과 같이 참조한다.

- `prometheus.exporter.unix.default.targets`
- `loki.write.default.receiver`
- `discovery.kubernetes.pods.targets`

#### 의존성 그래프

Alloy는 컴포넌트 참조를 분석해 방향성 그래프(DAG)를 만들고, 그래프 순서대로 평가하고 실행한다. 이때 순환 참조가 있으면 에러로 처리한다.

#### 평가 순서

- 1\. 인자(arguments) 변경 감지
- 2\. 의존하는 컴포넌트 재평가
- 3\. 변경된 출력은 다운스트림으로 전파

<a id="표준-라이브러리"></a>

### 표준 라이브러리

#### `sys`

- `sys.env(name)`: 환경 변수 읽기

#### `file`

- `file.path_join(paths...)`: 경로 결합
- 파일 내용을 읽는 함수는 없으며, `local.file` 컴포넌트의 `content`를 참조함 (파일 변경 시 자동 갱신)

#### `string`

- `string.format(fmt, args...)`: 포맷팅
- `string.join(list, sep)`: 결합
- `string.split(s, sep)`: 분할
- `string.to_lower(s)` / `to_upper(s)`: 대소문자 변환
- `string.trim(s, cutset)`: 트림
- `string.replace(s, old, new)`: 치환

#### `array`

- `array.concat(...lists)`: 리스트 결합
- `array.combine_maps(list1, list2, keys)`: 맵 결합

#### `encoding`

- `encoding.from_json(s)`: JSON 디코드
- `encoding.from_yaml(s)`: YAML 디코드
- `encoding.from_base64(s)`: Base64 디코드
- `encoding.to_json(v)`: JSON 인코드

#### `constants`

- `constants.hostname`: 호스트 이름
- `constants.os`: OS 이름
- `constants.arch`: 아키텍처

#### 예시

```alloy
loki.write "default" {
  endpoint {
    url = string.format("http://%s/loki/api/v1/push", sys.env("LOKI_HOST"))
  }
  
  external_labels = {
    cluster  = sys.env("CLUSTER"),
    hostname = constants.hostname,
  }
}
```

<a id="모듈modules"></a>

### 모듈(Modules)

여러 파이프라인에서 같은 구성을 반복한다면 모듈로 분리할 수 있다. 다음 예제는 로그 처리와 Loki 전송을 묶고, 전송 주소와 테넌트 ID를 입력으로 받는다.

#### 모듈 정의

- `modules/log_pipeline.alloy`:

```alloy
argument "endpoint" {
  optional = false
}

argument "tenant_id" {
  optional = true
  default  = "default"
}

loki.process "main" {
  stage.json {
    expressions = {
      level = "level",
      msg   = "message",
    }
  }
  
  stage.labels {
    values = {
      level = "",
    }
  }
  
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = argument.endpoint.value
    headers = {
      "X-Scope-OrgID" = argument.tenant_id.value,
    }
  }
}

export "receiver" {
  value = loki.process.main.receiver
}
```

#### 모듈 사용

```alloy
import.file "log_pipeline" {
  filename = "modules/log_pipeline.alloy"
}

log_pipeline.main "default" {
  endpoint  = "http://loki:3100/loki/api/v1/push"
  tenant_id = "tenant-1"
}

loki.source.file "app_logs" {
  targets    = [{__path__ = "/var/log/app.log"}]
  forward_to = [log_pipeline.main.default.receiver]
}
```

#### 임포트 방식

```alloy
// 로컬 파일
import.file "name" { filename = "path.alloy" }

// HTTP
import.http "name" { url = "https://example.com/module.alloy" }

// Git
import.git "name" {
  repository = "https://github.com/org/repo.git"
  path       = "modules/log.alloy"
  revision   = "main"
}

// 문자열
import.string "name" {
  content = "..."
}
```

<a id="디스커버리와-라벨링"></a>

### 디스커버리와 라벨링

#### Discovery 컴포넌트

```alloy
discovery.kubernetes "pods" {
  role = "pod"
}

discovery.dns "service" {
  names = ["service.example.com"]
  type  = "A"
  port  = 80
}

discovery.consul "default" {
  server = "consul:8500"
}

discovery.docker "containers" {
  host = "unix:///var/run/docker.sock"
}
```

#### Relabeling

```alloy
discovery.relabel "filter_pods" {
  targets = discovery.kubernetes.pods.targets
  
  rule {
    source_labels = ["__meta_kubernetes_namespace"]
    regex         = "kube-system"
    action        = "drop"
  }
  
  rule {
    source_labels = ["__meta_kubernetes_namespace"]
    target_label  = "namespace"
  }
  
  rule {
    source_labels = ["__meta_kubernetes_pod_name"]
    target_label  = "pod"
  }
}

prometheus.scrape "kubernetes" {
  targets    = discovery.relabel.filter_pods.output
  forward_to = [prometheus.remote_write.mimir.receiver]
}
```

#### Relabel Actions

- `replace`: 라벨 값 치환
- `keep`: 매칭되는 것만 유지
- `drop`: 매칭되는 것 제거
- `keepequal` / `dropequal`: 두 라벨 비교
- `hashmod`: 해시 기반 샤딩
- `labelmap`: 라벨 이름 패턴 매핑
- `labeldrop`: 라벨 제거
- `labelkeep`: 라벨 유지
- `lowercase` / `uppercase`: 대소문자 변환

<a id="구성-예시-모음"></a>

### 구성 예시 모음

#### 1. Linux 노드 메트릭 → Mimir

```alloy
prometheus.exporter.unix "node" { }

prometheus.scrape "node" {
  targets    = prometheus.exporter.unix.node.targets
  forward_to = [prometheus.remote_write.mimir.receiver]
  scrape_interval = "15s"
}

prometheus.remote_write "mimir" {
  endpoint {
    url = sys.env("MIMIR_URL")
    basic_auth {
      username = sys.env("MIMIR_USER")
      password = sys.env("MIMIR_PASSWORD")
    }
  }
  
  external_labels = {
    cluster  = sys.env("CLUSTER"),
    hostname = constants.hostname,
  }
}
```

#### 2. systemd journal → Loki

```alloy
loki.source.journal "journal" {
  forward_to    = [loki.write.default.receiver]
  relabel_rules = loki.relabel.journal.rules
  labels = {
    job = "systemd-journal",
  }
}

loki.relabel "journal" {
  forward_to = []
  
  rule {
    source_labels = ["__journal__systemd_unit"]
    target_label  = "unit"
  }
  
  rule {
    source_labels = ["__journal__hostname"]
    target_label  = "hostname"
  }
}

loki.write "default" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
  }
}
```

#### 3. OTel 트레이스 → Tempo

```alloy
otelcol.receiver.otlp "default" {
  grpc {
    endpoint = "0.0.0.0:4317"
  }
  http {
    endpoint = "0.0.0.0:4318"
  }
  
  output {
    traces = [otelcol.processor.batch.default.input]
  }
}

otelcol.processor.batch "default" {
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}

otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls {
      insecure = true
    }
  }
}
```

#### 4. Kubernetes Pod 로그 (Alloy DaemonSet)

```alloy
discovery.kubernetes "pods" {
  role = "pod"
}

discovery.relabel "pods" {
  targets = discovery.kubernetes.pods.targets
  
  rule {
    source_labels = ["__meta_kubernetes_namespace"]
    target_label  = "namespace"
  }
  
  rule {
    source_labels = ["__meta_kubernetes_pod_name"]
    target_label  = "pod"
  }
  
  rule {
    source_labels = ["__meta_kubernetes_pod_container_name"]
    target_label  = "container"
  }
  
  rule {
    source_labels = ["__meta_kubernetes_pod_label_app"]
    target_label  = "app"
  }
}

loki.source.kubernetes "pods" {
  targets    = discovery.relabel.pods.output
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = "http://loki-gateway/loki/api/v1/push"
  }
}
```

## Alloy 구성 블록 레퍼런스

> 원본: https://grafana.com/docs/alloy/latest/reference/config-blocks/

<a id="개요"></a>
### 개요

구성 블록(Configuration Blocks)은 Alloy 자체의 동작을 제어한다. 데이터를 수집하고 전달하는 컴포넌트와 달리, 자체 로깅이나 모듈 입력 같은 설정을 담당한다.

#### 컴포넌트 vs 구성 블록

- 구성 블록
  - `logging`, `http`처럼 라벨이 없는 블록은 1개만 정의 가능
  - `argument`, `export`, `declare`, `import.*`는 라벨이 있고 여러 개 정의 가능
  - Alloy 자체 설정과 모듈 구성
- 컴포넌트
  - 라벨 있음 (`"name"`)
  - 데이터 처리
  - 여러 개 가능

#### 종류

- `logging`: 로그 레벨/형식/대상
- `tracing`: 자체 트레이싱
- `livedebugging`: 라이브 디버그
- `argument`: 모듈 입력
- `export`: 모듈 출력
- `declare`: 인라인 모듈 선언
- `import.*`: 외부 모듈 임포트
- `remotecfg`: 원격 구성
- `http`: Alloy HTTP 서버 설정

<a id="logging"></a>

### `logging`

- Alloy 프로세스 자체의 로그를 설정함

```alloy
logging {
  level    = "info"           // debug, info, warn, error
  format   = "logfmt"         // logfmt, json
  
  // 로그를 다른 컴포넌트로 전달
  write_to = [loki.write.default.receiver]
}
```

#### 옵션

- `level`: 로그 레벨, 기본값 `info`
- `format`: 형식, 기본값 `logfmt`
- `write_to`: Loki receiver 목록, 기본값 `[]`

#### 활용: 자체 로그를 Loki로

```alloy
logging {
  level    = "info"
  format   = "logfmt"
  write_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
  }
  external_labels = {
    job = "alloy",
    instance = constants.hostname,
  }
}
```

<a id="tracing"></a>

### `tracing`

- Alloy 프로세스 자체의 분산 트레이싱을 설정함

```alloy
tracing {
  sampling_fraction = 0.1     // 10% 샘플링
  
  write_to = [otelcol.exporter.otlp.tempo.input]
}

otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls { insecure = true }
  }
}
```

#### 옵션

- `sampling_fraction`: 샘플링 비율 (0.0-1.0), 기본값 `0.1`
- `write_to`: OTel exporter input, 기본값 `[]`

#### 활용

- Alloy 내부 동작 디버그 용도:
- 컴포넌트 평가 시간
- 데이터 전달 경로
- 외부 호출 추적

<a id="livedebugging"></a>

### `livedebugging`

`livedebugging`은 라이브 디버깅을 활성화한다. 아래와 같이 설정하면 Alloy UI에서 컴포넌트의 입출력을 실시간으로 확인할 수 있다.

```alloy
livedebugging {
  enabled = true
}
```

#### 활용

- 파이프라인 디버깅
- 데이터 변환 확인
- 라벨링 검증

<a id="argument"></a>

### `argument`

- 모듈의 입력 인자를 정의함

```alloy
argument "endpoint" {
  optional = false
  comment  = "Loki endpoint URL"
}

argument "tenant_id" {
  optional = true
  default  = "default"
  comment  = "Loki tenant ID"
}

argument "external_labels" {
  optional = true
  default  = {}
}
```

#### 옵션

- `optional`: 선택적 인자 여부, 기본값 false
- `default`: 기본값 (optional=true 필요), 기본값 없음
- `comment`: 설명 (UI에 표시), 기본값 ""

#### 사용

```alloy
loki.write "default" {
  endpoint {
    url = argument.endpoint.value
    headers = {
      "X-Scope-OrgID" = argument.tenant_id.value,
    }
  }
  external_labels = argument.external_labels.value
}
```

<a id="export"></a>

### `export`

- 모듈의 출력 값을 정의함

```alloy
export "receiver" {
  value = loki.process.main.receiver
}

export "endpoint_url" {
  value = "http://internal-loki/api/v1/push"
}
```

#### 옵션

- `value`: 출력할 값

#### 사용

- 다른 구성 파일에서 모듈 출력을 참조하는 예시:

```alloy
import.file "log_module" {
  filename = "modules/log.alloy"
}

log_module "default" {
  endpoint = "http://loki:3100/loki/api/v1/push"
}

// 모듈 출력 사용
loki.source.file "app" {
  targets    = [{__path__ = "/var/log/app.log"}]
  forward_to = [log_module.default.receiver]
}
```

<a id="declare"></a>

### `declare`

- 별도 파일 없이 인라인으로 모듈을 선언함

```alloy
declare "log_pipeline" {
  argument "url" { }
  
  loki.process "internal" {
    forward_to = [loki.write.internal.receiver]
    
    stage.json {
      expressions = {
        level = "level",
      }
    }
  }
  
  loki.write "internal" {
    endpoint {
      url = argument.url.value
    }
  }
  
  export "receiver" {
    value = loki.process.internal.receiver
  }
}

// 사용
log_pipeline "default" {
  url = "http://loki:3100/loki/api/v1/push"
}

loki.source.file "app" {
  targets    = [{__path__ = "/var/log/app.log"}]
  forward_to = [log_pipeline.default.receiver]
}
```

<a id="importfile"></a>

### `import.file`

- 로컬 파일에서 모듈을 가져옴

```alloy
import.file "modules" {
  filename = "modules/loki_pipeline.alloy"
}
```

#### 옵션

- `filename`: 파일 경로, 필수

#### 디렉토리 가져오기

```alloy
import.file "all_modules" {
  filename = "modules/"
  // 디렉토리 내 모든 .alloy 파일
}
```

#### 사용

```alloy
import.file "loki" {
  filename = "modules/loki.alloy"
}

loki.pipeline "default" {
  endpoint = "http://loki:3100"
}
```

<a id="importgit"></a>

### `import.git`

- Git 저장소에서 모듈을 가져옴

```alloy
import.git "modules" {
  repository     = "https://github.com/grafana/alloy-modules.git"
  revision       = "main"           // branch, tag, commit
  path           = "modules/kubernetes"
  pull_frequency = "5m"
  
  basic_auth {
    username = "user"
    password = sys.env("GIT_TOKEN")
  }
  
  ssh_key {
    username = "git"
    key_file = "/etc/ssh/id_rsa"
  }
}
```

#### 옵션

- `repository`: Git URL, 필수
- `revision`: branch/tag/commit, 기본값 `HEAD`
- `path`: 저장소 내 경로, 필수
- `pull_frequency`: 저장소를 풀하는 주기, 기본값 `60s`

#### 사용

```alloy
import.git "modules" {
  repository = "https://github.com/grafana/alloy-modules.git"
  revision   = "main"
}

// 저장소 내 모듈 사용
modules.kubernetes.logs.pods "default" {
  forward_to = [loki.write.default.receiver]
}
```

<a id="importhttp"></a>

### `import.http`

- HTTP 엔드포인트에서 모듈을 가져옴

```alloy
import.http "module" {
  url = "https://example.com/modules/loki.alloy"
  
  headers = {
    "Authorization" = "Bearer " + sys.env("API_TOKEN"),
  }
  
  poll_frequency = "1m"
  poll_timeout   = "10s"
  
  basic_auth {
    username = "user"
    password = sys.env("PASSWORD")
  }
}
```

#### 옵션

- `url`: HTTP URL, 필수
- `headers`: 추가 헤더, 기본값 `{}`
- `poll_frequency`: 폴링 주기, 기본값 `0s`
- `poll_timeout`: 타임아웃, 기본값 `30s`

#### 활용

- 중앙 집중식 모듈 관리 서버
- CDN을 통한 모듈 배포
- 환경별 다른 모듈

<a id="importstring"></a>

### `import.string`

- 인라인 문자열로 모듈을 정의함

```alloy
import.string "inline" {
  content = `
    argument "name" {}
    
    export "greeting" {
      value = "Hello, " + argument.name.value
    }
  `
}

inline "world" {
  name = "World"
}

// inline.world.greeting → "Hello, World"
```

#### 활용

- 동적으로 생성된 모듈
- 외부 시크릿 매니저에서 모듈 코드 가져오기

<a id="remotecfg"></a>

### `remotecfg`

- 원격 구성 서버에서 Alloy 구성을 가져옴

```alloy
remotecfg {
  url            = "https://config-server.example.com"
  id             = constants.hostname
  poll_frequency = "1m"
  poll_timeout   = "10s"
  
  basic_auth {
    username = "alloy"
    password = sys.env("CONFIG_SERVER_PASSWORD")
  }
  
  // 또는
  bearer_token = sys.env("CONFIG_TOKEN")
  
  metadata = {
    cluster = "prod",
    region  = "us-east-1",
  }
}
```

#### 옵션

- `url`: 구성 서버 URL
- `id`: Alloy 인스턴스 ID
- `poll_frequency`: 폴링 주기
- `metadata`: 서버에 보낼 메타데이터

#### 활용

- 중앙 집중식 구성 관리
- 동적 구성 변경
- Fleet 관리

<a id="http"></a>

### `http`

- UI와 API를 제공하는 Alloy 자체 HTTP 서버의 TLS와 인증을 설정함

```alloy
http {
  tls {
    cert_file = "/etc/certs/server.crt"
    key_file  = "/etc/certs/server.key"
    
    // 클라이언트 인증서 검증 (mTLS)
    client_auth_type = "RequireAndVerifyClientCert"
    client_ca_file   = "/etc/certs/ca.crt"
  }
  
  auth {
    basic {
      username = "admin"
      password = sys.env("ALLOY_HTTP_PASSWORD")
    }
  }
}
```

이 블록은 서버에만 적용된다. 컴포넌트가 보내는 HTTP 요청의 TLS, 인증, 프록시는 해당 컴포넌트에서 설정한다.

### 종합 예시

```alloy
// === 자체 로그 ===
logging {
  level    = "info"
  format   = "json"
  write_to = [loki.write.self.receiver]
}

// === 자체 트레이스 ===
tracing {
  sampling_fraction = 0.1
  write_to = [otelcol.exporter.otlp.tempo.input]
}

// === 외부 모듈 ===
import.git "modules" {
  repository     = "https://github.com/myorg/alloy-modules.git"
  revision       = "main"
  pull_frequency = "5m"
}

// === 인라인 모듈 ===
declare "metric_pipeline" {
  argument "url" { }
  argument "tenant" {
    optional = true
    default  = "default"
  }
  
  prometheus.remote_write "internal" {
    endpoint {
      url = argument.url.value
      headers = {
        "X-Scope-OrgID" = argument.tenant.value,
      }
    }
  }
  
  export "receiver" {
    value = prometheus.remote_write.internal.receiver
  }
}

// === 모듈 사용 ===
metric_pipeline "default" {
  url    = "http://mimir:9009/api/v1/push"
  tenant = "tenant-1"
}

modules.kubernetes.metrics.kubelet "default" {
  forward_to = [metric_pipeline.default.receiver]
}

// === 자체 모니터링 백엔드 ===
loki.write "self" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
    headers = {
      "X-Scope-OrgID" = "alloy-self",
    }
  }
  external_labels = {
    job      = "alloy",
    instance = constants.hostname,
    cluster  = sys.env("CLUSTER"),
  }
}

otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls { insecure = true }
    headers = {
      "X-Scope-OrgID" = "alloy-self",
    }
  }
}
```
