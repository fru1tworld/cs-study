# Alloy 데이터 수집: OpenTelemetry, Prometheus, Loki, Pyroscope

## OpenTelemetry 데이터 수집

> 원본: https://grafana.com/docs/alloy/latest/collect/opentelemetry-data/

<a id="개요"></a>
### 개요

Alloy에서는 OpenTelemetry Collector의 컴포넌트 중 Alloy가 지원하는 것을 사용할 수 있다. OTel 컴포넌트는 `otelcol.*` 네임스페이스에 있다.

#### 컴포넌트 카테고리

- Receivers: 네임스페이스 `otelcol.receiver.*`, 예 `otlp`, `prometheus`, `jaeger`, `zipkin`
- Processors: 네임스페이스 `otelcol.processor.*`, 예 `batch`, `memory_limiter`, `transform`, `tail_sampling`
- Exporters: 네임스페이스 `otelcol.exporter.*`, 예 `otlp`, `otlphttp`, `prometheus`, `loki`
- Connectors: 네임스페이스 `otelcol.connector.*`, 예 `spanmetrics`, `servicegraph`
- Extensions: 네임스페이스 `otelcol.extension.*`, 예 `basicauth`, `bearertokenauth`

#### 기본 데이터 흐름

```
[Receiver] → [Processor 1] → [Processor 2] → ... → [Exporter]
```

- 각 컴포넌트는 입력(input)과 출력(output)을 가짐

<a id="otlp-receiver-구성"></a>

### OTLP Receiver 구성

#### gRPC와 HTTP 둘 다

```alloy
otelcol.receiver.otlp "default" {
  grpc {
    endpoint = "0.0.0.0:4317"
    
    max_recv_msg_size = "16MiB"
  }
  
  http {
    endpoint = "0.0.0.0:4318"
    cors {
      allowed_origins = ["*"]
    }
  }
  
  output {
    metrics = [otelcol.processor.batch.default.input]
    logs    = [otelcol.processor.batch.default.input]
    traces  = [otelcol.processor.batch.default.input]
  }
}
```

#### TLS 설정

```alloy
otelcol.receiver.otlp "secure" {
  grpc {
    endpoint = "0.0.0.0:4317"
    tls {
      cert_file = "/etc/certs/server.crt"
      key_file  = "/etc/certs/server.key"
      ca_file   = "/etc/certs/ca.crt"
    }
  }
  
  output {
    traces = [otelcol.processor.batch.default.input]
  }
}
```

#### 인증

```alloy
otelcol.auth.basic "default" {
  username = "user"
  password = sys.env("AUTH_PASSWORD")
}

otelcol.receiver.otlp "default" {
  grpc {
    endpoint = "0.0.0.0:4317"
    auth     = otelcol.auth.basic.default.handler
  }
  
  output {
    traces = [otelcol.processor.batch.default.input]
  }
}
```

<a id="프로세서processors"></a>

### 프로세서(Processors)

#### batch

- 여러 작은 신호를 묶어 처리 → 거의 항상 권장

```alloy
otelcol.processor.batch "default" {
  send_batch_size = 1000
  timeout         = "5s"
  send_batch_max_size = 2000
  
  output {
    metrics = [otelcol.exporter.prometheus.mimir.input]
    logs    = [otelcol.exporter.loki.default.input]
    traces  = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### memory_limiter

- 메모리 폭증 방지 → 모든 파이프라인 시작에 권장

```alloy
otelcol.processor.memory_limiter "default" {
  check_interval         = "1s"
  limit_percentage       = 80
  spike_limit_percentage = 25
  
  output {
    metrics = [otelcol.processor.batch.default.input]
    logs    = [otelcol.processor.batch.default.input]
    traces  = [otelcol.processor.batch.default.input]
  }
}
```

#### resource

- 리소스 속성 조작

```alloy
otelcol.processor.resource "default" {
  attributes {
    key    = "cluster"
    value  = "us-east-1"
    action = "upsert"
  }
  attributes {
    key    = "deployment.environment"
    value  = sys.env("ENV")
    action = "upsert"
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### attributes

- 스팬/메트릭/로그 속성 조작

```alloy
otelcol.processor.attributes "default" {
  action {
    key            = "http.url"
    action         = "hash"   // PII 보호
  }
  action {
    key            = "credit_card"
    action         = "delete"
  }
  action {
    key            = "service.name"
    from_attribute = "service_name"
    action         = "insert"
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### transform

- OTTL(OpenTelemetry Transformation Language)을 사용한 자유로운 변환

```alloy
otelcol.processor.transform "default" {
  trace_statements {
    context = "span"
    statements = [
      "set(attributes[\"environment\"], \"production\")",
      "delete_key(attributes, \"sensitive_data\")",
    ]
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### filter

- 조건에 따라 데이터 제거

```alloy
otelcol.processor.filter "drop_health" {
  traces {
    span = ["attributes[\"http.route\"] == \"/health\""]
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

<a id="tail_sampling"></a>

#### tail_sampling

- 트레이스 종료 후 샘플링

```alloy
otelcol.processor.tail_sampling "default" {
  decision_wait               = "10s"
  num_traces                  = 50000
  expected_new_traces_per_sec = 10
  
  policy {
    name = "errors"
    type = "status_code"
    status_code {
      status_codes = ["ERROR"]
    }
  }
  
  policy {
    name = "slow"
    type = "latency"
    latency {
      threshold_ms = 1000
    }
  }
  
  policy {
    name = "probabilistic"
    type = "probabilistic"
    probabilistic {
      sampling_percentage = 10
    }
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### probabilistic_sampler

- Head 샘플링 (트레이스 시작 시점에 결정).

```alloy
otelcol.processor.probabilistic_sampler "default" {
  sampling_percentage = 10
  
  output {
    traces = [otelcol.processor.batch.default.input]
  }
}
```

<a id="익스포터exporters"></a>

### 익스포터(Exporters)

#### otlp (gRPC)

```alloy
otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls {
      insecure = true
    }
    headers = {
      "X-Scope-OrgID" = "tenant-1",
    }
    
    sending_queue {
      enabled       = true
      num_consumers = 10
      queue_size    = 5000
    }
    
    retry_on_failure {
      enabled          = true
      initial_interval = "5s"
      max_interval     = "30s"
      max_elapsed_time = "5m"
    }
  }
}
```

#### otlphttp

```alloy
otelcol.exporter.otlphttp "tempo" {
  client {
    endpoint = "https://tempo:4318"
    headers = {
      "X-Scope-OrgID" = "tenant-1",
    }
    auth = otelcol.auth.basic.default.handler
  }
}
```

#### prometheus / prometheusremotewrite

- OTel 메트릭 → Prometheus 형식

```alloy
otelcol.exporter.prometheus "mimir" {
  forward_to = [prometheus.remote_write.mimir.receiver]
  
  add_metric_suffixes = true
  resource_to_telemetry_conversion = true
}

prometheus.remote_write "mimir" {
  endpoint {
    url = "http://mimir:9009/api/v1/push"
    headers = {
      "X-Scope-OrgID" = "tenant-1",
    }
  }
}
```

#### loki

- OTel 로그 → Loki 형식

```alloy
otelcol.exporter.loki "default" {
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
  }
}
```

#### debug

- 디버그용 stdout 출력

```alloy
otelcol.exporter.debug "default" {
  verbosity = "detailed"   // basic, normal, detailed
}
```

<a id="신호별-파이프라인"></a>

### 신호별 파이프라인

#### 트레이스 전용

```alloy
otelcol.receiver.otlp "default" {
  grpc { endpoint = "0.0.0.0:4317" }
  
  output {
    traces = [otelcol.processor.batch.traces.input]
  }
}

otelcol.processor.batch "traces" {
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}

otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls { insecure = true }
  }
}
```

#### 메트릭 전용

```alloy
otelcol.receiver.otlp "default" {
  grpc { endpoint = "0.0.0.0:4317" }
  
  output {
    metrics = [otelcol.processor.batch.metrics.input]
  }
}

otelcol.processor.batch "metrics" {
  output {
    metrics = [otelcol.exporter.prometheus.mimir.input]
  }
}

otelcol.exporter.prometheus "mimir" {
  forward_to = [prometheus.remote_write.mimir.receiver]
}

prometheus.remote_write "mimir" {
  endpoint {
    url = "http://mimir:9009/api/v1/push"
  }
}
```

#### 로그 전용

```alloy
otelcol.receiver.otlp "default" {
  grpc { endpoint = "0.0.0.0:4317" }
  
  output {
    logs = [otelcol.processor.batch.logs.input]
  }
}

otelcol.processor.batch "logs" {
  output {
    logs = [otelcol.exporter.loki.default.input]
  }
}

otelcol.exporter.loki "default" {
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
  }
}
```

<a id="샘플링"></a>

### 샘플링

#### Head Sampling (시작 시)

```alloy
otelcol.processor.probabilistic_sampler "head" {
  sampling_percentage = 10
  hash_seed           = 22
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### Tail Sampling (종료 후)

- [프로세서 섹션](#tail_sampling) 참조

<a id="배칭과-메모리-제한"></a>

### 배칭과 메모리 제한

#### 권장 파이프라인 순서

```
[Receiver] → [memory_limiter] → [기타 processors (샘플링, 속성 처리 등)] → [batch] → [Exporter]
```

#### memory_limiter 설정

```alloy
otelcol.processor.memory_limiter "default" {
  check_interval         = "1s"
  limit                  = "4000MiB"  // 또는 limit_percentage
  spike_limit            = "800MiB"
  
  output {
    metrics = [otelcol.processor.batch.default.input]
    logs    = [otelcol.processor.batch.default.input]
    traces  = [otelcol.processor.batch.default.input]
  }
}
```

#### batch 권장 값

- Traces: `send_batch_size` 8192, `timeout` 200ms
- Metrics: `send_batch_size` 1024, `timeout` 5s
- Logs: `send_batch_size` 1024, `timeout` 5s

<a id="라벨속성-변환"></a>

### 라벨/속성 변환

#### Resource Attributes 추가

```alloy
otelcol.processor.resource "default" {
  attributes {
    key    = "cluster"
    value  = "prod-us-east-1"
    action = "upsert"
  }
  attributes {
    key    = "deployment.environment"
    value  = "production"
    action = "upsert"
  }
  attributes {
    key    = "host.name"
    from_attribute = "k8s.node.name"
    action = "insert"
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

#### Span Attributes 마스킹

```alloy
otelcol.processor.attributes "mask_pii" {
  action {
    key    = "user.email"
    action = "hash"
  }
  action {
    key    = "credit_card"
    action = "delete"
  }
  action {
    key       = "phone"
    pattern   = "(\\d{3})-(\\d{3,4})-(\\d{4})"
    action    = "hash"
  }
  
  output {
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}
```

<a id="전체-파이프라인-예시"></a>

### 전체 파이프라인 예시

#### 모든 신호 수집

다음 구성은 OTLP로 받은 세 신호를 메모리 제한, 리소스 속성 추가, 배치 처리 순서로 전달한다. 배치 이후에는 메트릭을 Mimir로, 로그를 Loki로, 트레이스를 Tempo로 나누어 보낸다.

```alloy
// === Receivers ===
otelcol.receiver.otlp "default" {
  grpc { endpoint = "0.0.0.0:4317" }
  http { endpoint = "0.0.0.0:4318" }
  
  output {
    metrics = [otelcol.processor.memory_limiter.default.input]
    logs    = [otelcol.processor.memory_limiter.default.input]
    traces  = [otelcol.processor.memory_limiter.default.input]
  }
}

// === Memory Limiter ===
otelcol.processor.memory_limiter "default" {
  check_interval         = "1s"
  limit_percentage       = 80
  spike_limit_percentage = 25
  
  output {
    metrics = [otelcol.processor.resource.default.input]
    logs    = [otelcol.processor.resource.default.input]
    traces  = [otelcol.processor.resource.default.input]
  }
}

// === Resource Enrichment ===
otelcol.processor.resource "default" {
  attributes {
    key    = "cluster"
    value  = sys.env("CLUSTER")
    action = "upsert"
  }
  attributes {
    key    = "deployment.environment"
    value  = sys.env("ENV")
    action = "upsert"
  }
  
  output {
    metrics = [otelcol.processor.batch.default.input]
    logs    = [otelcol.processor.batch.default.input]
    traces  = [otelcol.processor.batch.default.input]
  }
}

// === Batch ===
otelcol.processor.batch "default" {
  send_batch_size = 1024
  timeout         = "5s"
  
  output {
    metrics = [otelcol.exporter.prometheus.mimir.input]
    logs    = [otelcol.exporter.loki.default.input]
    traces  = [otelcol.exporter.otlp.tempo.input]
  }
}

// === Exporters ===

// Metrics → Mimir (via Prometheus Remote Write)
otelcol.exporter.prometheus "mimir" {
  forward_to = [prometheus.remote_write.mimir.receiver]
}

prometheus.remote_write "mimir" {
  endpoint {
    url = sys.env("MIMIR_URL")
    headers = {
      "X-Scope-OrgID" = sys.env("TENANT_ID"),
    }
  }
}

// Logs → Loki
otelcol.exporter.loki "default" {
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = sys.env("LOKI_URL")
    headers = {
      "X-Scope-OrgID" = sys.env("TENANT_ID"),
    }
  }
}

// Traces → Tempo
otelcol.exporter.otlp "tempo" {
  client {
    endpoint = sys.env("TEMPO_GRPC_URL")
    tls { insecure = true }
    headers = {
      "X-Scope-OrgID" = sys.env("TENANT_ID"),
    }
  }
}
```

## Prometheus / Loki / Pyroscope 데이터 수집

> 원본: https://grafana.com/docs/alloy/latest/collect/

### 개요

OpenTelemetry 컴포넌트 외에도 Grafana 생태계 전용 컴포넌트로 여러 신호를 수집할 수 있다. 다음은 신호별 컴포넌트 네임스페이스와 연결할 백엔드다.

- Metrics: 컴포넌트 네임스페이스 `prometheus.*`, 백엔드 Mimir, Prometheus, Cortex, Thanos
- Logs: 컴포넌트 네임스페이스 `loki.*`, 백엔드 Loki
- Profiles: 컴포넌트 네임스페이스 `pyroscope.*`, 백엔드 Pyroscope
- Frontend: 컴포넌트 네임스페이스 `faro.*`, 백엔드 Faro/Loki/Tempo
- eBPF: 컴포넌트 네임스페이스 `beyla.*`, 백엔드 Tempo(트레이스), Mimir(메트릭)

<a id="prometheus-메트릭-수집"></a>

### Prometheus 메트릭 수집

#### Scrape 컴포넌트

- Static Targets

  ```alloy
  prometheus.scrape "static" {
    targets = [
      {__address__ = "host1:9100", job = "node"},
      {__address__ = "host2:9100", job = "node"},
    ]
    forward_to = [prometheus.remote_write.mimir.receiver]
    
    scrape_interval = "15s"
    scrape_timeout  = "10s"
    metrics_path    = "/metrics"
    scheme          = "http"
  }
  ```

- Kubernetes Discovery

  ```alloy
  discovery.kubernetes "pods" {
    role = "pod"
  }

  discovery.relabel "pods" {
    targets = discovery.kubernetes.pods.targets
    
    rule {
      source_labels = ["__meta_kubernetes_pod_annotation_prometheus_io_scrape"]
      regex         = "true"
      action        = "keep"
    }
    
    rule {
      source_labels = ["__meta_kubernetes_pod_annotation_prometheus_io_path"]
      target_label  = "__metrics_path__"
      regex         = "(.+)"
    }
    
    rule {
      source_labels = ["__address__", "__meta_kubernetes_pod_annotation_prometheus_io_port"]
      action        = "replace"
      target_label  = "__address__"
      regex         = "([^:]+)(?::\\d+)?;(\\d+)"
      replacement   = "$1:$2"
    }
  }

  prometheus.scrape "kubernetes_pods" {
    targets    = discovery.relabel.pods.output
    forward_to = [prometheus.remote_write.mimir.receiver]
    
    clustering {
      enabled = true
    }
  }
  ```

- ServiceMonitor / PodMonitor 자동 변환

  ```alloy
  prometheus.operator.servicemonitors "all" {
    forward_to = [prometheus.remote_write.mimir.receiver]
    
    selector {
      match_labels = {
        "monitoring" = "enabled",
      }
    }
  }

  prometheus.operator.podmonitors "all" {
    forward_to = [prometheus.remote_write.mimir.receiver]
  }
  ```

#### 내장 Exporter

- Node Exporter (Linux)

  ```alloy
  prometheus.exporter.unix "node" {
    set_collectors = [
      "cpu", "diskstats", "filesystem", "loadavg",
      "meminfo", "netdev", "netstat", "stat",
    ]
    
    filesystem {
      fs_types_exclude     = "^(autofs|binfmt_misc|cgroup.*|debugfs|devpts|devtmpfs|fusectl|hugetlbfs|mqueue|nsfs|overlay|proc|procfs|pstore|rpc_pipefs|securityfs|selinuxfs|squashfs|sysfs|tracefs)$"
      mount_points_exclude = "^/(dev|proc|sys|var/lib/docker/.+)($|/)"
    }
  }

  prometheus.scrape "node" {
    targets    = prometheus.exporter.unix.node.targets
    forward_to = [prometheus.remote_write.mimir.receiver]
  }
  ```

- MySQL

  ```alloy
  prometheus.exporter.mysql "production" {
    data_source_name = "user:password@tcp(mysql:3306)/"
  }

  prometheus.scrape "mysql" {
    targets    = prometheus.exporter.mysql.production.targets
    forward_to = [prometheus.remote_write.mimir.receiver]
  }
  ```

- PostgreSQL

  ```alloy
  prometheus.exporter.postgres "default" {
    data_source_names = ["postgresql://user:password@postgres:5432/?sslmode=disable"]
    
    enabled_collectors = ["database", "stat_database", "stat_user_tables"]
  }
  ```

- Redis

  ```alloy
  prometheus.exporter.redis "cache" {
    redis_addr = "redis:6379"
    redis_password = sys.env("REDIS_PASSWORD")
  }
  ```

- Cloudwatch

  ```alloy
  prometheus.exporter.cloudwatch "aws" {
    sts_region = "us-east-1"
    
    discovery {
      type = "AWS/EC2"
      
      metric {
        name       = "CPUUtilization"
        statistics = ["Average", "Maximum"]
        period     = "5m"
      }
    }
  }
  ```

#### Remote Write

```alloy
prometheus.remote_write "mimir" {
  endpoint {
    url = "http://mimir:9009/api/v1/push"
    
    headers = {
      "X-Scope-OrgID" = "tenant-1",
    }
    
    basic_auth {
      username = "alloy"
      password = sys.env("MIMIR_PASSWORD")
    }
    
    queue_config {
      capacity            = 10000
      max_samples_per_send = 2000
      max_shards          = 30
      batch_send_deadline = "5s"
    }
    
    write_relabel_config {
      source_labels = ["__name__"]
      regex         = "go_(memstats|gc).*"
      action        = "drop"
    }
  }
  
  external_labels = {
    cluster = sys.env("CLUSTER"),
  }
  
  wal {
    truncate_frequency = "2h"
    min_keepalive_time = "5m"
    max_keepalive_time = "8h"
  }
}
```

#### Relabel

```alloy
prometheus.relabel "drop_internal" {
  forward_to = [prometheus.remote_write.mimir.receiver]
  
  rule {
    source_labels = ["__name__"]
    regex         = "(go_.*|process_.*)"
    action        = "drop"
  }
  
  rule {
    target_label = "cluster"
    replacement  = sys.env("CLUSTER")
  }
}
```

<a id="loki-로그-수집"></a>

### Loki 로그 수집

#### File Logs

파일 로그를 수집하려면 먼저 `local.file_match`로 읽을 경로를 찾고, 그 결과를 `loki.source.file`의 `targets`에 연결한다. 아래에서는 수집한 로그를 뒤에 나오는 `loki.process.parse`로 보내 내용을 처리한다.

```alloy
local.file_match "logs" {
  path_targets = [
    {__path__ = "/var/log/*.log", job = "system"},
    {__path__ = "/var/log/nginx/*.log", job = "nginx"},
  ]
  sync_period = "10s"
}

loki.source.file "logs" {
  targets    = local.file_match.logs.targets
  forward_to = [loki.process.parse.receiver]
  
  legacy_positions_file = "/tmp/positions.yaml"
}
```

#### Kubernetes Pod Logs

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
}

loki.source.kubernetes "pods" {
  targets    = discovery.relabel.pods.output
  forward_to = [loki.write.default.receiver]
}
```

#### Kubernetes Events

```alloy
loki.source.kubernetes_events "events" {
  forward_to = [loki.write.default.receiver]
  
  log_format = "logfmt"   // 또는 json
  
  job_name = "k8s-events"
  
  // 클러스터링 (이벤트 중복 방지)
  clustering {
    enabled = true
  }
}
```

#### Journal (systemd)

```alloy
loki.source.journal "journal" {
  forward_to = [loki.write.default.receiver]
  
  max_age        = "12h"
  path           = "/var/log/journal"
  format_as_json = false
  
  matches = "_SYSTEMD_UNIT=ssh.service"
  
  labels = {
    job = "systemd-journal",
  }
  
  relabel_rules = loki.relabel.journal.rules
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
```

#### Syslog

```alloy
loki.source.syslog "syslog" {
  listener {
    address  = "0.0.0.0:1514"
    protocol = "tcp"
    
    tls_config {
      cert_file = "/etc/certs/server.crt"
      key_file  = "/etc/certs/server.key"
    }
    
    use_incoming_timestamp = true
  }
  
  forward_to = [loki.write.default.receiver]
  
  labels = {
    job = "syslog",
  }
}
```

#### Windows Event Log

```alloy
loki.source.windowsevent "application" {
  eventlog_name          = "Application"
  use_incoming_timestamp = true
  
  forward_to = [loki.write.default.receiver]
  
  labels = {
    job = "windows-events",
  }
}
```

#### Process / Pipeline Stages

```alloy
loki.process "parse" {
  forward_to = [loki.write.default.receiver]
  
  // JSON 파싱
  stage.json {
    expressions = {
      level = "level",
      msg   = "message",
      ts    = "timestamp",
    }
  }
  
  // 라벨 추출
  stage.labels {
    values = {
      level = "",
    }
  }
  
  // 타임스탬프
  stage.timestamp {
    source = "ts"
    format = "RFC3339"
  }
  
  // 메트릭 생성
  stage.metrics {
    error_count {
      type        = "Counter"
      description = "Total errors"
      source      = "level"
      config {
        match_all = false
        value     = "error"
        action    = "inc"
      }
    }
  }
  
  // 출력 변경
  stage.output {
    source = "msg"
  }
  
  // Multi-line
  stage.multiline {
    firstline     = "^\\d{4}-\\d{2}-\\d{2}"
    max_wait_time = "3s"
  }
  
  // Drop
  stage.drop {
    expression = ".*health.*"
  }
  
  // Sample
  stage.sampling {
    rate = 0.1
  }
}
```

#### Loki Write

```alloy
loki.write "default" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
    
    headers = {
      "X-Scope-OrgID" = "tenant-1",
    }
    
    basic_auth {
      username = "alloy"
      password = sys.env("LOKI_PASSWORD")
    }
    
    batch_size = "1MiB"
    batch_wait = "1s"
    
    max_backoff_period = "5m"
    max_retries        = 10
  }
  
  external_labels = {
    cluster  = sys.env("CLUSTER"),
    hostname = constants.hostname,
  }
}
```

<a id="pyroscope-프로파일-수집"></a>

### Pyroscope 프로파일 수집

#### Pull 방식 (HTTP)

```alloy
pyroscope.scrape "default" {
  targets = [
    {__address__ = "app:8080", "service_name" = "myapp"},
  ]
  forward_to = [pyroscope.write.default.receiver]
  
  profiling_config {
    profile.cpu {
      enabled = true
    }
    profile.memory {
      enabled = true
    }
    profile.goroutine {
      enabled = true
    }
    profile.process_cpu {
      enabled = false
    }
  }
}
```

#### eBPF (자동 계측)

```alloy
pyroscope.ebpf "default" {
  forward_to = [pyroscope.write.default.receiver]
  
  targets = discovery.kubernetes.pods.targets
  
  collect_user_profile   = true
  collect_kernel_profile = false
  
  sample_rate = 97   // Hz
}
```

#### Java

```alloy
pyroscope.java "java_app" {
  targets = [
    {__address__ = "app:8080", "service_name" = "java-app"},
  ]
  forward_to = [pyroscope.write.default.receiver]
  
  profiling_config {
    interval   = "60s"
    cpu        = true
    sample_rate = 100
    alloc      = "1MB"
    lock       = "1ms"
  }
}
```

#### Pyroscope Write

```alloy
pyroscope.write "default" {
  endpoint {
    url = "http://pyroscope:4040"
    
    basic_auth {
      username = "alloy"
      password = sys.env("PYROSCOPE_PASSWORD")
    }
  }
  
  external_labels = {
    cluster = sys.env("CLUSTER"),
  }
}
```

<a id="ebpf-자동-계측-beyla"></a>

### eBPF 자동 계측 (Beyla)

- Grafana Beyla로 코드 수정 없이 자동 트레이싱

```alloy
beyla.ebpf "default" {
  open_port = "8080,9090"
  
  // 또는 실행 가능한 파일 모니터링
  executable_name = "myapp"
  
  // Kubernetes
  attributes {
    kubernetes {
      enable = true
    }
  }
  
  output {
    traces  = [otelcol.exporter.otlp.tempo.input]
    metrics = [otelcol.exporter.prometheus.mimir.input]
  }
}

otelcol.exporter.otlp "tempo" {
  client {
    endpoint = "tempo:4317"
    tls { insecure = true }
  }
}

otelcol.exporter.prometheus "mimir" {
  forward_to = [prometheus.remote_write.mimir.receiver]
}
```

<a id="grafana-faro-frontend"></a>

### Grafana Faro (Frontend)

`faro.receiver`는 웹 프론트엔드에서 보내는 RUM 데이터를 받는다. 아래 수신기 설정은 이어지는 Faro Web SDK 예제와 함께 사용한다.

```alloy
faro.receiver "default" {
  server {
    listen_address       = "0.0.0.0"
    listen_port          = 12347
    cors_allowed_origins = ["https://app.example.com"]
    api_key              = sys.env("FARO_API_KEY")
  }
  
  // 일부 필드 마스킹
  sourcemaps {
    download = true
    location {
      minified_path_prefix = "https://app.example.com/static/"
      path                 = "/etc/sourcemaps"
    }
  }
  
  output {
    logs   = [loki.write.faro.receiver]
    traces = [otelcol.exporter.otlp.tempo.input]
  }
}

loki.write "faro" {
  endpoint {
    url = "http://loki:3100/loki/api/v1/push"
    headers = {
      "X-Scope-OrgID" = "faro",
    }
  }
}
```

#### Faro Web SDK

```javascript
import { initializeFaro } from '@grafana/faro-web-sdk';

const faro = initializeFaro({
  url: 'https://alloy.example.com:12347/collect',
  apiKey: 'your-api-key',
  app: {
    name: 'my-app',
    version: '1.0.0',
    environment: 'production',
  },
});
```

<a id="통합-파이프라인"></a>

### 통합 파이프라인

앞의 수집 경로를 하나의 Alloy 구성으로 합칠 수 있다. 다음 예제는 Kubernetes 디스커버리를 바탕으로 메트릭, 로그, 프로파일을 수집하고, OTLP로 트레이스를 받는다.

```alloy
// === Kubernetes Discovery ===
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
}

// === Metrics ===
prometheus.scrape "kubernetes" {
  targets    = discovery.relabel.pods.output
  forward_to = [prometheus.remote_write.mimir.receiver]
  clustering { enabled = true }
}

prometheus.exporter.unix "node" { }

prometheus.scrape "node" {
  targets    = prometheus.exporter.unix.node.targets
  forward_to = [prometheus.remote_write.mimir.receiver]
}

prometheus.remote_write "mimir" {
  endpoint {
    url = sys.env("MIMIR_URL")
    headers = { "X-Scope-OrgID" = sys.env("TENANT") }
  }
}

// === Logs ===
loki.source.kubernetes "pods" {
  targets    = discovery.relabel.pods.output
  forward_to = [loki.write.default.receiver]
  clustering { enabled = true }
}

loki.source.kubernetes_events "events" {
  forward_to = [loki.write.default.receiver]
  clustering { enabled = true }
}

loki.write "default" {
  endpoint {
    url = sys.env("LOKI_URL")
    headers = { "X-Scope-OrgID" = sys.env("TENANT") }
  }
}

// === Traces (OTLP) ===
otelcol.receiver.otlp "default" {
  grpc { endpoint = "0.0.0.0:4317" }
  http { endpoint = "0.0.0.0:4318" }
  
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
    endpoint = sys.env("TEMPO_URL")
    tls { insecure = true }
    headers = { "X-Scope-OrgID" = sys.env("TENANT") }
  }
}

// === Profiles (eBPF) ===
pyroscope.ebpf "default" {
  forward_to = [pyroscope.write.default.receiver]
  targets    = discovery.relabel.pods.output
}

pyroscope.write "default" {
  endpoint {
    url = sys.env("PYROSCOPE_URL")
  }
}

// === 자체 모니터링 ===
logging {
  level    = "info"
  format   = "json"
  write_to = [loki.write.default.receiver]
}
```
