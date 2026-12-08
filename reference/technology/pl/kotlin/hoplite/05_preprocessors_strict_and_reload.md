# 05. 프리프로세서, strict 모드와 리포트, 리로드

- 기준 문서: Hoplite 3.0.7(GitHub 태그 `v3.0.7`)의 `README.md`. 확인일: 2026-12-08.
- 수록 범위: 프리프로세서(내장, 선택, Random, SecretFiles), strict 모드, 설정 리로드, 부가 모듈, GraalVM native image를 선별 번역했다. README에 절이 없는 설정 리포트와 resolver는 같은 태그의 `ConfigLoaderBuilder.kt` KDoc과 `changelog.md`에서 확인한 내용만 보충했다. 전체 문서의 완역은 아니다.
- 원저작자: Stephen Samuel 및 Hoplite 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#preprocessors
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#built-in-preprocessors
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#optional-preprocessors
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#random-preprocessor
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#secretfilespreprocessor
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#strict-mode
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#reloadable-config
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#add-on-modules
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#graalvm-native-image
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt
- https://github.com/sksamuel/hoplite/blob/v3.0.7/changelog.md

## 프리프로세서

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#preprocessors

Hoplite는 프리프로세서라는 기능을 지원한다. 프리프로세서는 설정 파일에서 값을 읽을 때 모든 값에 적용되는 함수일 뿐이다. 프리프로세서는 자기 로직에 따라 값을 변환하거나, 입력을 그대로 돌려줄 수 있다(항등 함수).

예를 들어 프리프로세서는 환경 변수를 치환하거나, 기본값을 설정하거나, 데이터베이스를 조회하는 등 설정을 해석할 때 필요한 어떤 사용자 정의 작업이든 할 수 있다.

내장 프리프로세서 외에 직접 만든 프리프로세서를 추가하려면 `ConfigLoader` 클래스의 `withPreprocessor` 함수에 `Preprocessor` 인터페이스의 인스턴스를 넘긴다. 커스텀 프리프로세서의 대표적인 용도는 데이터베이스나 [Vault](https://www.vaultproject.io/), [Amazon Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html) 같은 서드파티 비밀 저장소에서 값을 조회하는 것이다.

구현하는 한 가지 방법은 접두사를 정해 두고, 프리프로세서가 문자열에서 그 접두사를 찾아 접두사가 있으면 나머지 문자열을 서비스 조회 키로 쓰는 것이다. `PrefixProcessor` 추상 클래스가 노드 순회를 처리해 이 방식을 구현해 두었고, 구체적인 처리는 독자의 몫으로 남겨 두었다.

```yaml
database:
  user: root
  password: vault:/my/key/path
```

`ConfigLoaderBuilder`의 `withPreprocessingIterations`를 1보다 큰 값으로 설정하면 프리프로세서를 반복 적용할 수 있다. 그러면 모든 프리프로세서가 반복해서 적용된다. 한 프리프로세서가 해석한 값을 다른 프리프로세서가 다시 해석해야 할 때 유용하다.

3.0.7 소스의 빌더 메서드는 `addPreprocessor`/`addPreprocessors`이고, `withPreprocessingIterations`에는 `@Deprecated("Replaced with resolvers")`가 붙어 있다. 아래 "resolver" 절을 참고한다.

### 내장 프리프로세서

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#built-in-preprocessors

다음 내장 프리프로세서는 자동으로 등록된다.

| 프리프로세서 | 기능 |
| :--- | :--- |
| `EnvVarPreprocessor` | `${VAR}` 형태의 문자열을 환경 변수 `$VAR`가 정의되어 있으면 그 값으로 바꾼다. 치환 문자열은 다른 문자열 사이에 들어가도 된다. 예를 들어 환경 변수 `USERNAME`이 `SAM`으로 설정되어 있다면 `foo: hello ${USERNAME}`의 foo에는 `hello Sam`이 할당된다. 흔히 쓰는 bash 표현식 문법으로 `foo: hello ${USERNAME:-fallback}`처럼 기본값을 둘 수도 있다. |
| `SystemPropertyPreprocessor` | `${VAR}` 형태의 문자열을 시스템 프로퍼티 `$VAR`가 정의되어 있으면 그 값으로 바꾼다. 치환 문자열은 다른 문자열 사이에 들어가도 된다. 예를 들어 애플리케이션을 `-Ddebug=true`로 시작했다면 `debug: ${DEBUG}`의 debug에는 `true`가 할당된다. |
| `RandomPreprocessor` | 설정에 무작위 문자열을 넣는다. 문법은 아래 Random 프리프로세서 절을 참고한다. |
| `PropsFilePreprocessor` | `${key}` 형태의 문자열을 주어진 `java.util.Properties` 파일에 있는 key의 값으로 바꾼다. 파일은 `Path`나 클래스패스 리소스로 지정한다. |
| `LookupPreprocessor` | `{{key}}` 형태의 문자열을 이미 파싱한 설정에서 그 노드의 값으로 바꾼다. 즉 설정의 한 곳에서 다른 곳으로 값을 치환할 수 있다(파일이 달라도 된다). |
| `SecretFilesPreprocessor` | `${secret:key}` 형태의 문자열을 `<basePath>/<key>` 파일의 내용으로 바꾼다. 비밀 값마다 디렉터리 안의 별도 파일로 마운트하는 Kubernetes, Docker 배포에서 유용하다. 자동으로 등록되지 않으므로 사용법은 아래 SecretFilesPreprocessor 절을 참고한다. |

예시 문구의 `SAM`과 `Sam`, `debug`와 `${DEBUG}`의 대소문자 차이는 원문 그대로다. 3.0.7 소스의 `defaultPreprocessors()`는 `EnvOrSystemPropertyPreprocessor`, `RandomPreprocessor`, `LookupPreprocessor`를 등록한다.

### 선택 프리프로세서

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#optional-preprocessors

다음 프리프로세서는 `ConfigBuilder`에 추가해야 효과가 있고, 빌드에 별도 모듈을 넣어야 한다.

| 프리프로세서 | 기능 | 필요 모듈 |
| :--- | :--- | :--- |
| `AwsSecretsManagerPreprocessor` | `awssm://key` 형태의 문자열을 [AWS Secrets Manager](https://aws.amazon.com/secrets-manager/)에서 key로 조회한 값으로 바꾼다. | `hoplite-aws` |
| `AzureKeyVaultPreprocessor` | `azurekeyvault://key` 형태의 문자열을 [Azure Key Vault](https://docs.microsoft.com/en-us/azure/key-vault/)에서 key로 조회한 값으로 바꾼다. | `hoplite-azure` |
| `ParameterStorePreprocessor` | `${ssm:key}` 형태의 문자열을 [AWS Systems Manager Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html)에서 key로 조회한 값으로 바꾼다. | `hoplite-aws` |
| `ConsulConfigPreprocessor` | `consul://key` 형태의 문자열을 [Consul](https://www.consul.io/) 서버에서 key로 조회한 값으로 바꾼다. | `hoplite-consul` |
| `VaultSecretPreprocessor` | `vault://key` 형태의 문자열을 [Vault](https://www.vaultproject.io/) 인스턴스에서 key로 조회한 값으로 바꾼다. | `hoplite-vault` |
| `GcpSecretManagerPreprocessor` | `gcpsm://projects/{projectId}/secrets/{secretName}/versions/{version:latest}` 형태의 문자열을 [Google Cloud Secret Manager](https://cloud.google.com/secret-manager)에서 조회한 값으로 바꾼다. | `hoplite-gcp` |

`changelog.md`의 2.6.0 항목에 따르면 AWS SDK 버전 2를 쓰는 AWS Secrets Manager 지원도 있다. 문법은 같고, `hoplite-aws` 대신 `hoplite-aws2`를 가져오면 된다.

### Random 프리프로세서

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#random-preprocessor

Random 프리프로세서는 플레이스홀더 문자열을 무작위 값으로 바꾼다.

| 플레이스홀더 | 생성되는 무작위 값 |
| :--- | :--- |
| `${random.int}` | 무작위 int |
| `${random.int(k)}` | 0과 k 사이의 양의 무작위 int |
| `${random.int(k, j)}` | k와 j 사이의 무작위 int |
| `${random.double}` | 무작위 double |
| `${random.boolean` | 무작위 boolean(닫는 중괄호가 빠진 표기는 원문 그대로다) |
| `${random.string(k)}` | 길이 k의 무작위 영숫자 문자열 |
| `${random.uuid}` | 무작위로 생성한 버전 4 UUID |

```
my.number=${random.int}
my.bignumber=${random.long}
my.uuid=${random.uuid}
my.number.less.than.ten=${random.int(10)}
my.number.in.range=${random.int[1024,65536]}
```

### SecretFilesPreprocessor

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#secretfilespreprocessor

`SecretFilesPreprocessor`는 `${secret:key}` 형태의 플레이스홀더를 `<basePath>/<key>` 파일의 내용으로 해석한다. 비밀 값마다 디렉터리 안의 별도 파일로 마운트하는 Kubernetes와 Docker secret의 구조와 같다.

파일 끝의 줄 종결자 하나(`\n` 또는 `\r\n`)는 제거하므로, 편집기나 셸이 붙인 마지막 줄바꿈이 설정 값에 섞이지 않는다. 다른 공백은 그대로 둔다.

자동으로 등록되지 않으므로 비밀 파일이 있는 디렉터리를 지정해 명시적으로 추가해야 한다.

```kotlin
val config = ConfigLoaderBuilder.default()
  .addPreprocessor(SecretFilesPreprocessor(Path.of("/run/secrets")))
  .addResourceSource("/application.yml")
  .build()
  .loadConfigOrThrow<MyConfig>()
```

`/run/secrets/db-password`에 `hunter2`가, `/run/secrets/api-key`에 `abc-123`이 들어 있다면 다음 설정은 `password = "hunter2"`, `apiKey = "abc-123"`으로 해석된다.

```yaml
db:
  user: admin
  password: ${secret:db-password}
apiKey: ${secret:api-key}
```

값 하나에 `${secret:…}` 참조를 여러 개 넣을 수도 있다(예: `jdbc://${secret:user}@${secret:host}/db`). 편의를 위해 basePath를 문자열로 넘겨도 된다: `SecretFilesPreprocessor("/run/secrets")`.

### resolver

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

README에는 설명이 없지만, 3.0.7의 `ConfigLoaderBuilder`에는 프리프로세서 대신 resolver를 쓰는 `newBuilder()`가 있다. KDoc에 따르면 기본 `Decoder`, `Resolver`, `NodeTransformer`, `ParameterMapper`, `PropertySource`, `Parser`를 모두 등록하며, 실험적 빌더라서 설정 파일을 호환되지 않게 바꿔야 할 수도 있다. `@ExperimentalHoplite`로 표시되어 있다.

## strict 모드

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#strict-mode

Hoplite는 쓰이지 않은 설정 값이 있으면 에러를 내도록 설정할 수 있다. 더 이상 쓰이지 않는 오래된 설정을 찾아낼 때 유용하다.

빌더에서 `.strict()`를 호출해 켠다.

```kotlin
ConfigLoaderBuilder.default()
  .addResourceSource("/config-prd.yml", true)
  .addResourceSource("/config.yml")
  .strict()
  .build()
  .loadConfig<MyConfig>()
```

출력 예는 다음과 같다.

```
Error loading config because:

    Config value 'drop_drop' at (classpath:/snake_case.yml:0:10) was unused

    Config value 'double_trouble' at (/home/sam/.userconfig.yml:2:16) was unused
```

`changelog.md`의 1.4.0 항목에 따르면 기본값은 여전히 lenient 모드다. 빌더에는 `strict()`와 짝을 이루는 `lenient()`도 있다.


## 설정 리포트

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

README에는 리포트 절이 없다. `ConfigLoaderBuilder.withReport()`의 KDoc에 따르면 이 옵션은 모든 설정 키와 값, 그리고 각 키가 쓰였는지 여부를 보여 주는 리포트를 켠다. 리포트는 표준 출력으로 찍힌다. 비밀번호 같은 비밀 값이 찍히지 않도록 String 대신 `Masked`나 `Secret`을 대상 타입으로 쓰고, 비밀 관리자 프리프로세서에서 온 값은 자동으로 비밀 값으로 표시된다.

리포트와 관련된 빌더 옵션은 다음과 같다.

- `withReportPrintFn((String) -> Unit)`: 리포트를 표준 출력 대신 지정한 함수로 출력한다. `changelog.md`의 2.7.4 항목은 사용자 정의 함수로 설정을 로깅하려는 용도라고 설명한다.
- `withObfuscator(Obfuscator)`: 리포트에서 값을 가리는 방식을 바꾼다. 소스의 기본값은 `PrefixObfuscator(3)`이다.
- `withSecretsPolicy(SecretsPolicy)`: 어떤 필드를 가릴지 정한다. 소스의 기본값은 `AllStringNodesSecretsPolicy`이며 `@ExperimentalHoplite`로 표시되어 있다.

`changelog.md`에 남은 리포트 관련 항목은 다음과 같다.

- 2.0.0: `report`가 추가됐다. 프로퍼티 소스, 해석된 설정 값(가린 상태), 쓰이지 않은 설정 값을 출력한다.
- 2.0.2: `HashObfuscator`가 추가됐다. SHA-256의 앞 8자로 값을 가린다.
- 2.1.2, 2.1.4: 리포트는 프리프로세서가 실행된 뒤에 출력되고, 설정 파싱에 실패해도 출력된다.
- 2.2.0: 리포트의 키를 알파벳순으로 정렬한다.
- 2.6.0: AWS Secrets Manager, GCP 등에서 원격으로 조회한 키도 리포트에 표시한다.

## 설정 리로드

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#reloadable-config

Hoplite는 불변 설정을 지향하지만, 설정이 동적으로 바뀌어야 한다면 `ReloadableConfig` 래퍼를 제공한다. 이 기능을 쓰려면 빌드에 `hoplite-watch` 모듈을 추가한다. 리로더는 `ConfigLoader`를 받고, 하나 이상의 `Watchable`을 받는다. `Watchable`이 감시하는 대상에서 이벤트가 발생하면 설정을 다시 읽는다.

분명히 해 두면, Hoplite가 한 번 파싱한 설정 객체는 변경하지 않는다. 이 래퍼는 감시자가 트리거되면 백그라운드에서 설정을 다시 읽는다. 최신 설정은 언제든 `getLatest` 메서드로 얻는다.

설정이 다시 로드될 때마다 알림을 받고 싶다면 리로더의 `subscribe`를 호출한다.

10초마다 설정을 새로 읽는 간단한 예는 다음과 같다. 원문 예제에서 로더 변수는 `loader`로 선언하고 `configLoader`로 넘기는데, 그대로 옮겼다.

```kotlin
// 10초마다 트리거되는 watchable을 만든다
val watcher = FixedIntervalWatchable(10.seconds)

// 호출될 때 설정을 파싱할 config loader를 만든다
val loader = ConfigLoaderBuilder.default()
  .addSource(PropertySource.resource("/application.yml"))
  .build()

// watcher, config loader, 대상 설정 클래스를 지정해 리로더를 만든다
val reloader = ReloadableConfig(configLoader, TestConfig::class)
  .addWatcher(watcher)

// 원할 때마다 최신 설정을 얻는다
reloader.getLatest()

// 또는 알림을 구독한다: (TestConfig) -> Unit
reloader.subscribe { println("New config!: $it") }
```

`Watchable` 인터페이스를 직접 구현해 원하는 트리거 로직을 넣을 수도 있고, 미리 만들어 둔 구현을 쓸 수도 있다.

| Watchable | 기능 |
| :--- | :--- |
| `FixedIntervalWatchable` | 밀리초로 지정한 고정 주기마다 리로드를 트리거한다. |
| `FileWatcher` | 지정한 디렉터리 안의 파일이 수정될 때마다 리로드를 트리거한다. |
| `ConsulWatcher` | `Consul` 인스턴스에서 키가 추가, 삭제, 변경될 때마다 트리거한다. `hoplite-watch-consul` 모듈이 필요하다. |

`changelog.md`의 2.7.5 항목에 따르면 `FileWatcher`는 깨끗하게 종료할 수 있도록 데몬 스레드를 쓴다.

## 부가 모듈

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#add-on-modules

Hoplite는 코어 모듈 밖의 기능을 더하는 여러 모듈을 제공한다. 각 프로젝트의 의존성을 끌어오기 때문에 별도 모듈로 나뉘어 있고, 필요할 때만 넣으면 된다.

| 모듈 | 기능 |
| :--- | :--- |
| `hoplite-arrow` | 자주 쓰는 Arrow 타입의 디코더 |
| `hoplite-aws` | AWS `Region` 타입 디코더와 AWS Secrets Manager, Parameter Store 프리프로세서 |
| `hoplite-aws2` | AWS v2 SDK를 쓰는 AWS `Region` 타입 디코더 |
| `hoplite-azure` | Azure Key Vault에서 값을 가져오는 프리프로세서 |
| `hoplite-consul` | Consul 인스턴스에서 값을 가져오는 프리프로세서 |
| `hoplite-datetime` | [kotlinx datetime](https://github.com/Kotlin/kotlinx-datetime) 디코더 |
| `hoplite-gcp` | Google Cloud Platform Secret Manager에서 값을 가져오는 프리프로세서 |
| `hoplite-hdfs` | Hadoop `Path` 디코더 |
| `hoplite-hikaricp` | `HikariDataSource` 디코더 |
| `hoplite-micrometer-datadog` | Micrometer `DatadogConfig` 레지스트리 디코더 |
| `hoplite-micrometer-prometheus` | Micrometer `PrometheusConfig` 레지스트리 디코더 |
| `hoplite-micrometer-statsd` | Micrometer `StatsdConfig` 레지스트리 디코더 |
| `hoplite-javax` | `java.security.Principal` 타입 디코더 |
| `hoplite-vault` | Hashicorp Vault에서 값을 가져오는 프리프로세서 |
| `hoplite-vavr` | [vavr](https://github.com/vavr-io/vavr) 디코더 |

## GraalVM native image

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#graalvm-native-image

GraalVM native image 예제는 레포의 [example-native](https://github.com/sksamuel/hoplite/tree/v3.0.7/example-native) 하위 디렉터리에 있다.
