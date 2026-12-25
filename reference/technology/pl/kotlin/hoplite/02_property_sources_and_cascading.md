# 02. 프로퍼티 소스와 계단식 설정

- 기준 문서: Hoplite 3.0.7(GitHub 태그 `v3.0.7`)의 `README.md`. 확인일: 2026-12-08.
- 수록 범위: 프로퍼티 소스와 기본 우선순위, 환경 변수 바인딩 규칙, 계단식 설정, 별칭, 파라미터 매퍼를 선별 번역했다. 3.0 변경 사항은 `changelog.md`, 키 정규화는 `PathNormalizer.kt` KDoc에서 보충했다. 전체 문서의 완역은 아니다.
- 원저작자: Stephen Samuel 및 Hoplite 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#property-sources
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#cascading-config
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#aliases
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#param-mappers
- https://github.com/sksamuel/hoplite/blob/v3.0.7/changelog.md
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/transformer/PathNormalizer.kt

## 프로퍼티 소스

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#property-sources

Hoplite는 `PropertySource` 인터페이스를 통해 설정 값을 읽는다. 여러 내장 구현을 제공하고, 필요하면 직접 구현할 수도 있다.

`EnvironmentVariablesPropertySource`, `SystemPropertiesPropertySource`, `UserSettingsPropertySource`, `XdgConfigPropertySource`는 자동으로 등록되며, 우선순위도 이 순서다. 다른 프로퍼티 소스는 필요에 따라 설정 로더 빌더에 넘긴다.

### EnvironmentVariablesPropertySource

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#environmentvariablespropertysource

`EnvironmentVariablesPropertySource`는 환경 변수에서 설정을 읽는다. 이 소스는 환경 변수의 관용적인 규칙에 따라 변수 이름을 설정 프로퍼티에 매핑한다. 환경 변수 이름은 관례상 대문자이고, 문자(`A`~`Z`), 숫자(`0`~`9`), 밑줄(`_`)만 [포함한다](https://pubs.opengroup.org/onlinepubs/000095399/basedefs/xbd_chap08.html).

Hoplite의 바인딩 규칙은 [Spring Boot의 환경 변수 relaxed binding](https://docs.spring.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.relaxed-binding.environment-variables)에 맞춰져 있다. 그래서 같은 환경 변수로 두 종류의 앱을 모두 구동할 수 있다.

| 규칙 | 환경 변수 | 바인딩 대상 |
| --- | --- | --- |
| 프로퍼티 경로의 점은 밑줄이 된다 | `TOPIC_NAME` | `topic.name` |
| 대소문자를 구분하지 않고 비교한다. 환경 변수는 대문자, 필드는 camelCase여도 된다 | `SPRING_MAIN_LOGSTARTUPINFO` | `spring.main.logStartupInfo` |
| 프로퍼티 경로의 대시는 밑줄로 바뀌지 않고 제거된다 | `LOGSTARTUPINFO` | `log-startup-info`(예: `@ConfigAlias`로 지정한 경우) |
| 리스트나 배열의 인덱스는 밑줄로 감싼다 | `ITEMS_0`, `ITEMS_1` | `items: List<String>` |
| 중첩 객체의 리스트 | `SERVICE_0_OTHER`, `SERVICE_1_OTHER` | `service: List<Service(other = ...)>` |
| 경로의 마지막 세그먼트는 맵 키가 된다 | `LABELS_ENV`, `LABELS_REGION` | `labels: Map<String, String>` |

- 빠진 리스트 인덱스는 무시한다. 그래서 뒤쪽 번호를 다시 매기지 않고도 값을 주석 처리할 수 있다.
- **맵 키는 환경 변수 이름의 대소문자를 그대로 유지한다.** Spring은 맵 키를 소문자로 바꾸지만(`VALUES_KEY=v`는 `{"key": "v"}`가 된다), Hoplite는 그대로 둔다(`{"KEY": "v"}`). 문서에 명시된 Spring 규칙과의 유일한 차이이며, `EnvironmentVariablesPropertySourceTest > build env source can create case sensitive Maps` 테스트로 고정되어 있다. 환경 변수(또는 다른 소스)가 더 낮은 우선순위 소스에 이미 정의된 항목을 덮어쓰면, 키의 철자는 그 키를 정의한 가장 낮은 우선순위 소스의 것을 따른다. 그래서 `APPLICATION_WORKERS_ALPHAWORKER_BATCHSIZE`가 파일의 `application.workers.alphaWorker.batchSize`를 덮어써도 키는 여전히 `alphaWorker`로 디코딩된다.

선택 설정인 `prefix`(기본값은 지정 안 됨)를 주면 그 접두사로 시작하는 환경 변수만 고려하고, 처리하기 전에 접두사를 떼어 낸다.

Hoplite 3부터 `EnvironmentVariablesPropertySource`는 기본으로 적용되며, 다른 설정 프로퍼티를 직접 덮어쓰는 데 쓸 수 있다. `config.override.` 접두사에 대한 내장 지원은 더 이상 없다. 같은 목적이라면 선택 설정인 `prefix`를 쓰면 된다.

`changelog.md`의 3.0.0 항목은 이 변화를 호환성이 깨지는 변경으로 적고 있다. `EnvironmentVariablesPropertySource`는 이제 대문자, 문자, 숫자로 된 관용적인 환경 변수 형식을 쓰고(소문자도 받아들인다) **밑줄 하나**로 경로 계층을 구분한다. `EnvironmentVariableOverridePropertySource`는 제거됐고, 기본으로 로드되는 표준 `EnvironmentVariablesPropertySource`가 예전의 그 소스처럼 다른 기본 소스보다 높은 우선순위를 갖는다. 이전과 비슷하게 동작하게 하려면 필터링용 `prefix`를 설정한다. 또한 `_n` 문법으로 일련의 환경 변수를 배열이나 리스트로 읽을 수 있게 됐다.

### SystemPropertiesPropertySource

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#systempropertiespropertysource

`SystemPropertiesPropertySource`는 `config.override.` 접두사가 붙은 시스템 프로퍼티로 설정을 제공한다. 예를 들어 JVM을 `-Dconfig.override.database.name`으로 시작하면 파일에 있는 `database.name` 키를 덮어쓴다.

생성자에 `prefix` 인자를 넘겨 접두사를 바꿀 수 있고, 빈 문자열로 두면 모든 시스템 프로퍼티를 노출한다.

### UserSettingsPropertySource

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#usersettingspropertysource

`UserSettingsPropertySource`는 `~/.userconfig.[ext]` 파일에서 설정을 제공한다. 여기서 `ext`는 지원 포맷의 확장자 중 하나다.

### InputStreamPropertySource

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#inputstreampropertysource

`InputStreamPropertySource`는 입력 스트림에서 설정을 제공한다. 이 소스에는 포맷을 알려 주는 인자가 필요하다. 예: `InputStreamPropertySource(input, "yml")`.

### ConfigFilePropertySource

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#configfilepropertysource

파일이나 리소스의 설정은 `ConfigFilePropertySource` 인스턴스로 가져온다. `loadConfigOrThrow`나 `loadConfig` 함수에 문자열을 넘기면 이 프로퍼티 소스가 자동으로 추가된다.

`ConfigLoaderBuilder`에는 클래스패스의 리소스나 파일로 `ConfigFilePropertySource`를 만드는 편의 메서드가 있다. 예를 들어 다음 두 코드는 같다.

```kotlin
ConfigLoader().loadConfigOrThrow<MyConfig>("/config.json")
```

```kotlin
ConfigLoaderBuilder.default()
   .addResourceSource("/config.json")
   .build()
   .loadConfigOrThrow<MyConfig>()
```

두 번째 방식은 파일을 선택 사항으로 지정할 수 있다는 장점이 있다.

```kotlin
ConfigLoaderBuilder.default()
  .addResourceSource("/missing.yml", optional = true)
  .addResourceSource("/config.json")
  .build()
  .loadConfigOrThrow<MyConfig>()
```

### 문자열과 Properties 객체를 소스로 쓰기

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#jsonpropertysource

JSON 문자열을 프로퍼티 소스로 쓰려면 `JsonPropertySource` 구현을 쓴다.

```kotlin
ConfigLoaderBuilder.default()
   .addSource(JsonPropertySource(""" { "database": "localhost", "port": 1234 } """))
   .build()
   .loadConfigOrThrow<MyConfig>()
```

YAML 문자열은 `YamlPropertySource`를 쓴다.

```kotlin
ConfigLoaderBuilder.default()
   .addSource(YamlPropertySource(
     """
        database: "localhost"
        port: 1234
     """))
   .build()
   .loadConfigOrThrow<MyConfig>()
```

TOML 문자열은 `TomlPropertySource`를 쓴다.

```kotlin
ConfigLoaderBuilder.default()
  .addSource(TomlPropertySource(
    """
        database = "localhost"
        port = 1234
     """))
  .build()
  .loadConfigOrThrow<MyConfig>()
```

`java.util.Properties` 객체는 `PropsPropertySource`로 소스로 쓸 수 있다.

```kotlin
ConfigLoaderBuilder.default()
  .addSource(PropsPropertySource(myProps))
  .build()
  .loadConfigOrThrow<MyConfig>()
```

## 계단식 설정

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#cascading-config

Hoplite에는 계단식(cascading), 계층형(layered), 대체(fallback) 설정이라는 개념이 있다. `ConfigLoader`에 설정 파일을 둘 이상 넘길 수 있다는 뜻이다. 설정을 Kotlin 클래스로 해석할 때 값 조회는 로더에 넘긴 순서대로 파일을 하나씩 거쳐 내려가고, 그 키를 정의한 첫 파일에서 멈춘다.

예를 들어 YAML 파일 두 개가 있다고 하자.

`application.yaml`:

```yaml
elasticsearch:
  port: 9200
  clusterName: product-search
```

`application-prod.yaml`:

```yaml
elasticsearch:
  host: prd-elasticsearch.scv
  port: 8200
```

두 파일을 `ConfigLoader().loadConfigOrThrow<Config>("/application-prod.yaml", "/application.yaml")`처럼 넘기면 파일을 선언한 순서대로 조회한다. 따라서 설정은 다음처럼 해석된다.

```
elasticsearch.port = 8200 // the value in application-prod.yaml takes priority
elasticsearch.host = prd-elasticsearch.scv // only defined in application-prod.yaml
elasitcsearch.clusterName = product-search // only defined in application.yaml
```

`port`는 `application-prod.yaml`의 값이 우선하고, `host`는 `application-prod.yaml`에만, `clusterName`은 `application.yaml`에만 정의되어 있다.

다음은 JSON 파일을 쓰는 조금 더 복잡한 예다.

`default.json`

```json
{
  "a": "alice",
  "b": {
    "c": true,
    "d": 123
  },
  "e": [
    {
      "x": 1,
      "y": true
    },
    {
      "x": 2,
      "y": false
    }
  ],
  "f": "Fall"
}
```

`prod.json`

```json
{
  "a": "bob",
  "b": {
    "d": 999
  },
  "e": [
    {
      "y": true
    }
  ]
}
```

이 설정 파일들을 다음 data class로 파싱한다.

```kotlin
enum class Season { Fall, Winter, Spring, Summer }
data class Foo(val c: Boolean, val d: Int)
data class Bar(val x: Int?, val y: Boolean)
data class Config(val a: String, val b: Foo, val e: List<Bar>, val f: Season)
```

```kotlin
val config = ConfigLoader.load("prod.json", "default.json")
println(config)
```

해석 규칙은 다음과 같다.

- `a`는 두 파일 모두에 있으므로 첫 파일인 `prod.json`에서 가져온다.
- `b`도 두 파일 모두에 있으므로 마찬가지로 첫 파일에서 가져온다.
- `c`는 `b` 아래의 중첩 값인데 첫 파일에 없으므로 두 번째 파일인 `default.json`에서 가져온다.
- `d`는 `b` 아래의 중첩 값으로 두 파일 모두에 있으므로 첫 파일에서 가져온다.
- `e`는 두 파일 모두에 있으므로 리스트 전체를 첫 파일에서 가져온다. 그래서 리스트에는 요소가 하나뿐이고, 두 번째 파일의 리스트에는 `x`가 있지만 결과의 `x`는 null이다. 리스트는 병합되지 않는다.
- `f`는 두 번째 파일에만 있으므로 두 번째 파일에서 가져온다.

`changelog.md`의 2.6.0 항목에 따르면 파일 사이에서 설정이 어떻게 계단식으로 내려갈지 제어하는 `CascadeMode`가 추가됐다. 빌더에서는 `withCascadeMode`로 지정하며, 소스에서 `@ExperimentalHoplite`로 표시된 실험적 API다.

## 별칭

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#aliases

설정 클래스를 리팩터링하면서 필드 이름을 바꾸고 싶지만 설정 파일을 모두 고치고 싶지는 않다면, 필드가 둘 이상의 이름을 쓸 수 있게 해서 마이그레이션 경로를 만들 수 있다. 이때 `@ConfigAlias` 애너테이션을 쓴다.

다음 설정 파일이 있다고 하자.

```yml
database:
  host: String
```

이 파일은 다음 data class로 읽을 수 있다.

```kotlin
data class Database(val host: String)
data class MyConfig(val database: Database)
```

또는 다음처럼 필드 이름을 바꾸고 별칭으로 예전 키를 받을 수도 있다.

```kotlin
data class Database(@ConfigAlias("host") val hostname: String)
data class MyConfig(val database: Database)
```

`changelog.md`의 2.0.0 항목에 따르면 필드 하나에 `@ConfigAlias`를 여러 개 붙일 수 있다.

## 파라미터 매퍼

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#param-mappers

Hoplite는 `ParameterMapper` 인터페이스를 제공한다. 이 인터페이스로 설정 소스에서 값을 찾기 전에 파라미터 이름을 바꿀 수 있어서, 이름이 정확히 일치하지 않는 설정 키도 찾을 수 있다. 주된 용도는 `snake_case`나 `kebab-case` 이름을 설정 키로 쓰는 것이다.

다음 설정 클래스가 있다고 하자.

```kotlin
data class Database(val instanceHostName: String)
```

설정 파일(YAML 예시)에는 필드 이름을 그대로 쓸 수 있다.

```yml
database:
    instanceHostName: server1.prd
```

Hoplite는 `KebabCaseParamMapper`와 `SnakeCaseParamMapper`를 자동으로 등록하므로, 다음처럼 써도 똑같이 동작한다.

```yml
database:
  instance-host-name: server1.prd
```

```yml
database:
  instance_host_name: server1.prd
```

### 3.0.7 소스에서 확인한 키 정규화

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/transformer/PathNormalizer.kt

README는 `KebabCaseParamMapper`와 `SnakeCaseParamMapper`가 자동 등록된다고 설명하지만, 3.0.7의 `ConfigLoaderBuilder.kt`에서 `defaultParamMappers()`가 등록하는 것은 `DefaultParamMapper`, `LowercaseParamMapper`, `AliasAnnotationParamMapper`다. 대신 기본 `NodeTransformer`인 `PathNormalizer`가 모든 노드 키와 경로 요소에서 대시와 밑줄을 지우고 소문자로 바꾼다.

KDoc에 따르면 이 정규화는 관례가 서로 다른 여러 소스를 한 트리로 계단식 병합하기 위한 것이다. 예를 들어 HOCON 표준 이름인 `abc.foo-bar`와 환경 변수 `ABC_FOOBAR`는 소문자 파라미터 매퍼가 있다는 전제에서 둘 다 `Foo { val fooBar: String }`에 매핑된다. 그 결과 대소문자만 다른 같은 이름의 파라미터는 같은 것으로 보고 같은 값을 받는다. 이런 상황은 피하는 것이 좋고, 생긴다면 `@ConfigAlias`로 구분하라고 안내한다. sealed 타입 판별 필드는 정규화하지 않는다.
