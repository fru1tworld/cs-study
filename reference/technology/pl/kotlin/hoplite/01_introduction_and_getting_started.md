# 01. Hoplite 소개와 시작하기

- 기준 문서: Hoplite 3.0.7(GitHub 태그 `v3.0.7`)의 `README.md`. 확인일: 2026-12-08.
- 수록 범위: 기능 소개, 설치, 시작 예제, `ConfigLoaderBuilder`와 `loadConfig`/`loadConfigOrThrow`, 접두사 바인딩, 에러 출력, 지원 포맷을 선별 번역했다. 빌더 옵션 일부는 같은 태그의 `ConfigLoaderBuilder.kt` KDoc에서 보충했다. 전체 문서의 완역은 아니다.
- 원저작자: Stephen Samuel 및 Hoplite 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문의 라이선스: Apache License 2.0(레포의 `LICENSE`와 README의 License 절에서 확인, "Copyright 2019 Stephen Samuel"). https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#hoplite-
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#features
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#getting-started
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#config-loader
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#beautiful-errors
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#supported-formats
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

Hoplite는 GitHub Pages 같은 별도 문서 사이트 없이 레포의 `README.md` 하나를 공식 문서로 쓴다. 이 정리도 README를 기준으로 하고, README에 설명이 없는 API는 소스 코드의 KDoc에서 확인한 내용만 덧붙였다.

## Hoplite란

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#hoplite-

Hoplite는 설정 파일을 타입 안전한 클래스로 읽어 들이는 Kotlin 라이브러리로, 보일러플레이트 없이 쓰는 것을 목표로 한다. 설정은 Kotlin data class로 정의한다. 애플리케이션이 시작할 때 Hoplite가 하나 이상의 설정 파일을 읽고, 그 파일의 값을 설정 클래스에 매핑한다. 값이 빠져 있거나 필요한 타입으로 변환할 수 없는 값이 있으면 자세한 에러 메시지와 함께 설정 로딩이 실패한다.

## 기능

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#features

- **여러 포맷**: YAML, JSON, TOML, HOCON, Java `.props` 파일로 설정을 작성할 수 있고, 한 시스템 안에서 여러 포맷을 섞어 쓸 수도 있다.
- **프로퍼티 소스**: JVM 시스템 프로퍼티, 환경 변수, JNDI, 사용자별 로컬 설정 파일로 시스템마다 값을 덮어쓸 수 있다.
- **기본 지원 타입**: 원시 타입, enum, 날짜, 컬렉션, inline class, UUID, nullable 타입 같은 표준 타입을 지원하고, [Arrow](https://arrow-kt.io/)의 `NonEmptyList`, `Option`, `TupleX`처럼 널리 쓰이는 Kotlin 서드파티 라이브러리 타입도 지원한다.
- **사용자 정의 타입**: `Decoder` 인터페이스를 구현하면 기본 지원에서 빠진 도메인 타입이나 표준 라이브러리 타입을 쉽게 추가할 수 있다.
- **계단식 설정**: 설정 파일을 쌓을 수 있다. 기본 파일에서 시작해 새 설정을 위에 덧댄다. 값을 찾을 때는 그 값을 정의한 첫 파일까지 차례로 내려간다. 기본 설정 파일 위에 환경별 파일을 두는 식으로 쓴다.
- **보기 좋은 에러**: 실행 시점에 빠르게 실패하고, 무엇이 어디서 잘못됐는지 정확히 보여 준다.
- **프리프로세서**: AWS Secrets Manager, Azure Key Vault 같은 외부 설정에서 값을 가져와 플레이스홀더를 치환하는 여러 프리프로세서를 지원한다.
- **설정 리로드**: 고정 주기마다, 또는 Consul 값 변경 같은 외부 이벤트에 반응해 설정을 다시 읽을 수 있다.
- **접두사 바인딩**: 설정 소스를 한 번만 읽은 뒤, 개별 접두사 경로를 서로 독립된 설정 타입에 바인딩할 수 있다.

릴리스별 변경 사항은 레포의 [`changelog.md`](https://github.com/sksamuel/hoplite/blob/v3.0.7/changelog.md)에 정리되어 있다.

## 시작하기

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#getting-started

먼저 빌드에 Hoplite를 추가한다.

```groovy
implementation 'com.sksamuel.hoplite:hoplite-core:<version>'
```

사용할 포맷에 맞는 모듈도 함께 넣어야 한다. 포맷별 모듈은 아래 "지원 포맷" 절에 정리했다.

다음으로 설정을 담을 data class를 정의한다. 최상위 클래스는 단순히 `Config`나 `ProjectNameConfig` 같은 이름으로 만들고, 필요한 설정 값마다 필드를 하나씩 둔다. 관련 있는 설정은 중첩 data class로 묶을 수 있다.

예를 들어 데이터베이스 설정, 내장 HTTP 서버 설정, 그리고 지금 어떤 환경(staging, QA, production 등)에서 실행 중인지를 담는 필드가 필요한 프로젝트라면 클래스를 다음처럼 정의할 수 있다.

```kotlin
data class Database(val host: String, val port: Int, val user: String, val pass: String)
data class Server(val port: Int, val redirectUrl: String)
data class Config(val env: String, val database: Database, val server: Server)
```

staging 환경용으로는 `application-staging.yaml`이라는 YAML(또는 JSON 등) 파일을 만든다. 파일 이름은 중요하지 않으므로 원하는 규칙을 쓰면 된다.

```yaml
env: staging

database:
  host: staging.wibble.com
  port: 3306
  user: theboss
  pass: 0123abcd

server:
  port: 8080
  redirectUrl: /404.html
```

설정 파일이 클래스패스에 있다고 가정하면, 이 파일로 `Config` 인스턴스를 만드는 코드는 다음이 전부다.

```kotlin
val config = ConfigLoaderBuilder.default()
               .addResourceSource("/application-staging.yml")
               .build()
               .loadConfigOrThrow<Config>()
```

설정 파일의 값이 클래스와 맞으면 `Config` 인스턴스가 반환된다. 맞지 않으면 에러 내용을 담은 예외가 던져진다.

## ConfigLoader와 ConfigLoaderBuilder

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#config-loader

시작 예제에서 본 것처럼 Hoplite의 진입점은 `ConfigLoader`다. 이 로더 인스턴스는 `ConfigLoaderBuilder` 빌더로 만든다. 빌더에는 소스를 추가하고, 설정을 지정하고, 리포트를 켜고, 프리프로세서를 추가하는 등의 작업을 한다.

기본 빌더는 `ConfigLoaderBuilder.default()`로 만들고, 소스를 추가한 뒤 `build`를 호출한다.

```kotlin
ConfigLoaderBuilder.default()
  .addResourceSource("/application-prod.yml")
  .addResourceSource("/reference.json")
  .build()
  .loadConfigOrThrow<MyConfig>()
```

`ConfigLoaderBuilder`의 `default` 메서드는 권장 기본값을 설정한다. 아무것도 등록되지 않은 빈 빌더에서 시작하려면 `ConfigLoaderBuilder.empty()`를 쓴다.

설정에서 채운 data class를 받는 방법은 두 가지다. 첫째는 설정을 해석하지 못하면 예외를 던지는 방식으로, `loadConfigOrThrow<T>` 함수를 쓴다. 둘째는 에러를 직접 다루고 싶을 때 `loadConfig<T>` 함수로 `ConfigResult` 검증 모나드를 반환받는 방식이다.

애플리케이션 시작 시점에 설정을 읽는 대부분의 경우에는 예외 방식이 낫다. 설정에 에러가 있으면 보통 애플리케이션 부트스트랩을 중단하고 에러를 곧바로 콘솔에 출력하고 싶기 때문이다.

### 빌더의 기본값 구성

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

`ConfigLoaderBuilder.kt`의 KDoc에 따르면 `default()`는 기본 `Decoder`, `Preprocessor`, `NodeTransformer`, `ParameterMapper`, `PropertySource`, `Parser`를 모두 등록한 빌더를 반환한다. 특정 디코더나 소스를 빼고 싶다면 `empty()`로 빈 빌더를 얻은 뒤 `addDefault...` 메서드를 필요한 것만 직접 호출한다. `defaultWithoutPropertySources()`는 프로퍼티 소스만 빼고 나머지 기본값을 모두 등록한다.

`addOnFailureCallback`으로 등록한 콜백은 `loadConfigOrThrow`가 예외를 던지기 직전에 그 예외를 받아 호출된다. `loadConfig` 계열 메서드는 이 콜백을 호출하지 않으므로, 이때는 반환된 에러 값의 함수를 대신 사용한다.

같은 파일에는 이 밖에도 다음 옵션이 KDoc과 함께 정의되어 있다.

- `allowEmptyConfigFiles()`: 켜면 `ConfigFilePropertySource`가 비어 있어도 허용한다.
- `allowNullOverride()`: 켜면 설정 값이 null로 덮어쓰는 것을 허용한다.
- `withResolveTypesCaseInsensitive()`: 켜면 sealed 하위 타입 이름(값, 판별 필드, object 이름 모두)과 enum 상수 이름을 대소문자 구분 없이 해석한다.

### 접두사 바인딩

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#prefix-binding

접두사를 쓰면 설정의 일부만 골라 독립된 data class에 바인딩할 수 있다. 설정을 모듈 단위로 읽을 때 유용하다. 예를 들어 서로 독립된 모듈이나 플러그인이 공통 설정 소스에서 각자 자기 설정을 읽는 경우다.

다음과 같은 YAML 소스가 있다고 하자.

```yaml
module1:
  foo: bar

module2:
  baz: qux
```

이 소스는 다음 클래스에 바인딩할 수 있다.

```kotlin
data class Module1Config(val foo: String)

data class Module2Config(val baz: String)
```

가장 좋은 방법은 `ConfigLoader`에서 `ConfigBinder`를 얻는 것이다.

```kotlin
val configBinder = ConfigLoaderBuilder.default()
  .addResourceSource("/application-prod.yml")
  .addResourceSource("/reference.json")
  .build()
  .configBinder()

// 보통 ConfigBinder는 DI로 주입받고, 아래 호출은 각 모듈 안에 둔다
val module1Config = configBinder.bindOrThrow<Module1Config>("module1")
val module2Config = configBinder.bindOrThrow<Module2Config>("module2")
```

이렇게 하면 설정 소스는 한 번만 읽고 파싱하지만, 서로 독립된 data class에는 필요한 만큼 몇 번이든 바인딩할 수 있다.

접두사 하나만 읽으면 된다면 `loadConfig`와 그 변형 함수에 `prefix`를 직접 넘겨도 된다.

`prefix` 값이 최상위 프로퍼티만 가리켜야 하는 것은 아니다. `foo.bar`라는 접두사를 주면 `ConfigLoader`가 만든 설정 트리에서 `foo.bar` 노드의 설정에 접근한다.

## 보기 좋은 에러

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#beautiful-errors

에러가 났을 때 예외를 던지는 방식을 골랐다면, 에러는 사람이 읽기 좋은 형태로 가능한 한 많은 위치 정보와 함께 출력된다. 400줄짜리 설정 파일에서 `NumberFormatException`의 원인을 찾아 헤맬 필요가 없다.

다음은 단위 테스트에 쓰는 테스트 파일의 에러 출력 예다. 에러마다 값을 어느 파일에서 가져왔는지 표시하는 것을 볼 수 있다. 예제처럼 문제가 있는 항목 여러 개가 한 번의 출력에 함께 나온다.

```
Error loading config because:

    - Could not instantiate 'com.sksamuel.hoplite.json.Foo' because:

        - 'bar': Required type Boolean could not be decoded from a Long (classpath:/error1.json:2:19)

        - 'baz': Missing from config

        - 'hostname': Type defined as not-null but null was loaded from config (classpath:/error1.json:6:18)

        - 'season': Required a value for the Enum type com.sksamuel.hoplite.json.Season but given value was Fun (/home/user/default.json:8:18)

        - 'users': Defined as a List but a Boolean cannot be converted to a collection (classpath:/error1.json:3:19)

        - 'interval': Required type java.time.Duration could not be decoded from a String (classpath:/error1.json:7:26)

        - 'nested': - Could not instantiate 'com.sksamuel.hoplite.json.Wibble' because:

            - 'a': Required type java.time.LocalDateTime could not be decoded from a String (classpath:/error1.json:10:17)

            - 'b': Unable to locate a decoder for java.time.LocalTime
```

## 지원 포맷

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#supported-formats

Hoplite는 여러 포맷의 설정 파일을 지원하고, 원한다면 포맷을 섞어 쓸 수도 있다. 사용할 포맷마다 해당 Hoplite 모듈을 클래스패스에 넣어야 한다. 파일을 어떤 포맷으로 파싱할지는 파일 확장자로 정한다.

| 포맷 | 모듈 | 파일 확장자 |
| :--- | :--- | :--- |
| [JSON](https://www.json.org/) | `hoplite-json` | `.json` |
| [YAML](https://yaml.org/). YAML 파일은 크기가 3MB로 제한된다. | `hoplite-yaml` | `.yml`, `.yaml` |
| [TOML](https://github.com/toml-lang/toml) | `hoplite-toml` | `.toml` |
| [HOCON](https://github.com/lightbend/config) | `hoplite-hocon` | `.conf` |
| Java Properties 파일 | 내장 | `.props`, `.properties` |

다른 포맷을 추가하려면 `Parser`를 상속해 구현하고, 그 인스턴스를 `ConfigLoaderBuilder`의 `addParser`로 넘긴다.

같은 함수로 기본값이 아닌 파일 확장자를 기존 파서에 연결할 수도 있다. 예를 들어 설정 파일 이름을 `application.data`로 하되 내용은 YAML로 쓰고 싶다면, 다음처럼 `.data`를 YAML 파서에 등록한다.

`ConfigLoaderBuilder.default().addParser("data", YamlParser).build()`

### fat JAR와 shadowJar

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#note-fatjarshadowjar

포맷 모듈을 여러 개 쓰면서 "fat JAR"를 빌드하려면 [shadowJar 플러그인](https://imperceptiblethoughts.com/shadow/)을 써야 하고, shadowJar Gradle 태스크에 `mergeServiceFiles()` 지시어를 반드시 넣어야 한다. 자세한 내용은 [서비스 디스크립터 파일 병합 문서](https://imperceptiblethoughts.com/shadow/configuration/merging/#merging-service-descriptor-files)를 참고한다.
