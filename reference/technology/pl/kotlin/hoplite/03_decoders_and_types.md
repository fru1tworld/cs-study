# 03. 디코더와 지원 타입

- 기준 문서: Hoplite 3.0.7(GitHub 태그 `v3.0.7`)의 `README.md`. 확인일: 2026-12-08.
- 수록 범위: 기본 디코더 목록, duration 포맷, `Masked`, inline class를 선별 번역했다. sealed class는 04 문서에서 다룬다. README에 별도 절이 없는 `Secret` 타입, nullable과 기본값 처리, 커스텀 디코더는 같은 태그의 소스 코드와 KDoc에서 확인한 내용만 보충했다. 전체 문서의 완역은 아니다.
- 원저작자: Stephen Samuel 및 Hoplite 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#decoders
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#duration-formats
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#masked-values
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#inline-classes
- https://github.com/sksamuel/hoplite/blob/v3.0.7/changelog.md
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/types.kt
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/decoder/Decoder.kt
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/decoder/DataClassDecoder.kt
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/decoder/SecretDecoder.kt

## 디코더

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#decoders

Hoplite는 설정 파일의 원시 값을 `Decoder` 인터페이스의 인스턴스로 JDK 타입에 맞게 변환한다. 원시 타입, 날짜, 리스트, 셋, 맵, enum, Arrow 타입처럼 일상적으로 쓰는 표준 타입에는 모두 내장 디코더가 있다. 전체 목록은 다음과 같다. 변환 설명이 없는 타입은 원문에도 설명이 없다.

| 타입 | 변환 설명 |
| --- | --- |
| **기본 JDK 타입** | |
| `String`, `Long`, `Int`, `Short`, `Byte`, `Double`, `Float` | |
| `Boolean` | `"true"`, `"t"`, `"1"`, `"yes"`는 `true`로, `"false"`, `"f"`, `"0"`, `"no"`는 `false`로 변환한다. |
| `Enums` | Java enum과 Kotlin enum을 모두 지원한다. 설정에 적힌 상수 값으로 해당 enum 인스턴스를 만든다. |
| `BigDecimal` | String, Long, Int, Double, Float에서 변환한다. |
| `BigInteger` | String, Long, Int에서 변환한다. |
| `UUID` | String으로 `java.util.UUID`를 만든다. |
| `Locale` | String으로 `java.util.Locale`을 만든다. |
| **java.time 타입** | |
| `LocalDateTime`, `LocalDate`, `LocalTime` | |
| `Duration` | duration 포맷 문자열이나 밀리초 단위 long으로 Java `Duration`을 만든다. |
| `Instant` | 유닉스 에포크로부터의 밀리초 오프셋으로 `Instant`를 만든다. |
| `Year` | `2007` 형식의 String으로 만든다. |
| `YearMonth` | `2007-12` 형식의 String으로 만든다. |
| `MonthDay` | `08-18` 형식의 String으로 만든다. |
| `java.util.Date` | |
| **Kotlin 타입** | |
| `Duration` | duration 포맷 문자열이나 밀리초 단위 long으로 Kotlin `Duration`을 만든다. |
| `ByteArray` | 문자열로 Kotlin `ByteArray`를 만든다. |
| **java.net 타입** | |
| `URI`, `URL`, `InetAddress` | |
| **JDK IO 타입** | |
| `File` | String 경로로 `java.io.File`을 만든다. |
| `Path` | String 경로로 `java.nio.Path`를 만든다. |
| **Kotlin 표준 라이브러리 타입** | |
| `Pair<A,B>` | 배열로 `Pair<A,B>`를 만든다. 요소가 정확히 두 개가 아니면 실패한다. |
| `Triple<A,B,C>` | 요소 세 개짜리 배열로 `Triple<A,B,C>`를 만든다. 요소가 정확히 세 개가 아니면 실패한다. |
| `kotlin.text.Regex` | 정규식으로 쓸 수 있는 문자열로 `kotlin.text.Regex`를 만든다. |
| **컬렉션** | |
| `List<A>`, `Set<A>`, `SortedSet<A>` | 배열이나 쉼표로 구분한 문자열로 만든다. |
| `Map<K,V>` | |
| `LinkedHashMap<K,V>` | 설정에 정의된 순서를 유지하는 Map이다. |
| **Hoplite 타입** | |
| `Masked` | String을 감싸 `toString()`에서 값을 가리는 `Masked` 객체로 만든다. |
| `SizeInBytes` | `12MiB`, `9KB` 같은 값을 파싱한 `SizeInBytes` 객체를 반환한다. |
| `Seconds`, `Minutes` | 정수를 감싼 객체로, `.duration()` 확장 메서드로 duration으로 바꿀 수 있다. |
| `Base64` | `ByteBuffer`를 감싼 `Base64` 객체로, 입력이 올바른 Base64 문자열일 때만 변환한다. |
| **javax.security.auth** | |
| `X500Principal`, `KerberosPrincipal`, `JMXPrincipal` | String 값으로 각 타입의 인스턴스를 만든다. |
| `Principal` | String 값으로 `BasicPrincipal` 인스턴스를 만든다. |
| **Arrow**(`hoplite-arrow` 모듈 필요) | |
| `arrow.data.NonEmptyList<A>` | 배열이 비어 있지 않으면 `NonEmptyList<A>`로 변환하고, 비어 있으면 에러를 낸다. |
| `arrow.core.Option<A>` | null이거나 정의되지 않은 값은 `None`, 값이 있으면 `Some<A>`가 된다. |
| `arrow.core.Tuple2`~`Tuple5` | 요소 개수가 맞는 배열로 변환한다. 개수가 정확히 맞지 않으면 실패한다. |
| **Hikari 커넥션 풀**(`hoplite-hikaricp` 모듈 필요) | |
| `HikariDataSource` | 중첩 설정을 `HikariDataSource`로 변환한다. 필드 이름 아래에 중첩된 키는 데이터소스를 만들 때 모두 `HikariConfig` 객체로 전달된다. |
| **Hadoop 타입**(`hoplite-hdfs` 모듈 필요) | |
| `org.apache.hadoop.fs.Path` | HDFS `Path` 객체를 반환한다. |
| **CronUtils 타입**(`hoplite-cronutils` 모듈 필요) | |
| `com.cronutils.model.Cron` | 파싱한 cron 표현식 인스턴스를 반환한다. |
| **kotlinx datetime 타입**(`hoplite-datetime` 모듈 필요) | |
| `kotlinx.datetime.LocalDateTime`, `LocalDate`, `Instant` | |
| **AWS SDK 타입**(`hoplite-aws` 모듈 필요) | |
| `com.amazonaws.regions.Region` | |
| **Micrometer 타입**(`hoplite-micrometer-xxx` 모듈 필요) | |
| `DatadogConfig`, `PrometheusConfig`, `StatsdConfig` | 중첩 객체를 각 설정 타입 인스턴스로 변환한다. |

## duration 포맷

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#duration-formats

duration 타입은 다음 단위 문자열을 지원한다. 소문자만 허용하며, 값과 단위 사이에 공백을 하나 둘 수 있다.

- `ns`, `nano`, `nanos`, `nanosecond`, `nanoseconds`
- `us`, `micro`, `micros`, `microsecond`, `microseconds`
- `ms`, `milli`, `millis`, `millisecond`, `milliseconds`
- `s`, `second`, `seconds`
- `m`, `minute`, `minutes`
- `h`, `hour`, `hours`
- `d`, `day`, `days`

예를 들어 `10s`, `3 days`, `12 hours`처럼 쓴다.

## Masked 값

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#masked-values

디버깅할 때 참고하려고 애플리케이션 시작 시점에 해석된 설정을 출력하는 경우가 많다. 이때 Kotlin data class가 생성하는 기본 `toString`이 매우 유용하다. 하지만 설정에는 보통 비밀번호나 키 같은 민감한 정보가 들어 있고, 이런 값은 로그에 나오지 않아야 한다.

민감한 필드가 로그 출력에 나오지 않도록 Hoplite는 String을 감싸는 `Masked`라는 내장 타입을 제공한다. 필드를 이 타입으로 선언하면 값은 설정 파일에서 그대로 읽지만, 생성된 `toString`에는 포함되지 않는다.

예를 들어 설정 클래스를 이렇게 정의한다.

`data class Database(val host: String, val user: String, val password: Masked)`

대응하는 JSON 설정은 다음과 같다.

```json
{
  "host": "localhost",
  "user": "root",
  "password": "letmein"
}
```

그러면 `Database` 설정 클래스의 `toString` 출력은 `Database(host=localhost, user=root, password=****)`가 된다.

가리는 효과는 `toString`을 쓸 때만 적용된다. Jackson 같은 리플렉션 기반 도구로 설정을 문자열로 직렬화하면 감싼 값이 그대로 보인다. 이때는 커스텀 직렬화기를 등록해야 한다. Jackson용으로는 `hoplite-json` 모듈에 `HopliteModule` 객체가 있다. `mapper.registerModule(HopliteModule)`처럼 Jackson 매퍼에 등록하면 `Masked` 값이 JSON에 `"****"`로 출력된다.

### Secret 타입

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/types.kt

README에는 `Secret`을 따로 설명하는 절이 없다. 3.0.7 소스에서 `Masked`는 `Secret`의 타입 별칭으로 정의되어 있으므로 두 이름은 같은 타입이다.

```kotlin
typealias Masked = Secret

data class Secret(val value: String) {
  override fun toString(): String = "****"
}
```

`SecretDecoder`는 문자열 노드뿐 아니라 정수(`LongNode`)와 실수(`DoubleNode`) 노드도 문자열로 바꿔 `Secret`으로 감싼다. `ConfigLoaderBuilder.withReport()`의 KDoc은 리포트에 비밀번호 같은 비밀 값이 찍히지 않도록 String 대신 `Masked`나 `Secret`을 대상 타입으로 쓰라고 안내한다. 리포트는 05 문서에서 다룬다.

## inline class

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#inline-classes
- https://github.com/sksamuel/hoplite/blob/v3.0.7/changelog.md

필자를 포함한 일부 개발자는 단순한 값도 강한 타입으로 감싸기를 좋아한다. 예를 들어 Int 대신 `Port` 객체를 쓰는 식이다. 이렇게 하면 문자열 위주의 타입 설계를 줄일 수 있다. Kotlin은 이 요구를 채우는 inline class를 지원한다.

Hoplite는 inline class를 직접 지원한다. inline class를 쓸 때는 설정 키를 한 단계 더 중첩할 필요가 없다.

다음 설정 클래스가 있다고 하자.

```kotlin
inline class Port(val value: Int)
inline class Hostname(val value: String)
data class Database(val port: Port, val host: Hostname)
```

설정 파일은 다음과 같다.

```yaml
port: 9200
host: localhost
```

바로 파싱할 수 있다.

```kotlin
val config = ConfigLoader().loadConfigOrThrow<Database>("config.file")
println(config.port) // Port(9200)
println(config.host) // Hostname("localhost")
```

`changelog.md`의 1.3.12 항목에 따르면 `value`라는 필드 하나만 가진 data class도 inline class처럼 취급한다. 예를 들어 `data class RetailerId(val value: String)`은 중첩 없이 `retailerId: "SAKS"`에서 바로 파싱된다. 1.3.13부터는 `data class Weight(val value: Int)`처럼 감싼 타입이 문자열이 아니어도 된다.

## nullable 타입과 기본값

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/decoder/Decoder.kt

README에는 nullable 타입과 생성자 기본값을 다루는 절이 따로 없다. 다음은 3.0.7 소스의 KDoc과 주석에서 확인한 동작이다.

`NullHandlingDecoder` 인터페이스는 null 처리를 대신 맡는다. 노드가 정의되지 않았거나(`Undefined`) null이면, 요청한 타입이 nullable일 때는 null을 값으로 돌려준다. nullable이 아니면 정의되지 않은 경우는 값 누락 에러(`MissingConfigValue`), null인 경우는 not-null 필드에 null이 들어왔다는 에러(`NullValueForNonNullField`)를 낸다. 01 문서의 에러 출력 예에 나온 `Missing from config`와 `Type defined as not-null but null was loaded from config`가 이 두 경우다.

`DataClassDecoder`는 생성자 파라미터에 값이 전혀 없고 그 파라미터가 선택 파라미터(기본값이 있는 파라미터)이면 인자를 건너뛰어 Kotlin 기본값이 쓰이게 한다. 그래서 설정 파일에 없는 키는 data class의 기본값으로 채울 수 있다.

## 커스텀 디코더

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/decoder/Decoder.kt

README는 `Decoder` 인터페이스로 사용자 정의 타입을 쉽게 추가할 수 있다고만 적고 예제는 두지 않는다. 3.0.7의 인터페이스 정의는 다음과 같다(KDoc은 생략하고 본문만 옮겼다).

```kotlin
interface Decoder<T> {

  fun supports(type: KType): Boolean

  fun priority(): Int = if (this.javaClass.`package`.name.startsWith("com.sksamuel.hoplite")) -100 else 0

  fun decode(
    node: Node,
    type: KType,
    context: DecoderContext
  ): ConfigResult<T>
}
```

KDoc의 설명은 다음과 같다.

- `supports`: 이 디코더가 주어진 타입의 값을 디코딩할 수 있으면 true를 반환한다. 프레임워크가 특정 타입에 맞는 디코더를 찾을 때 호출한다.
- `priority`: 같은 타입을 지원하는 디코더가 여럿이면 값이 가장 큰 디코더가 선택된다. 같으면 임의로 고른다. Hoplite의 디코더는 모두 최소 우선순위를 가지므로 사용자 디코더가 항상 우선한다.
- `decode`: 주어진 노드를 주어진 `KType` 인스턴스로 디코딩한다. `node`는 현재 경로의 노드, `type`은 호출자가 요구한 구체 타입으로 타입 계층을 지원하는 디코더가 쓴다. `context`는 중첩 타입의 디코더를 찾는 데 쓴다.

null 처리를 직접 하고 싶지 않다면 `NullHandlingDecoder`를 구현하고 `safeDecode`만 작성하면 된다. 내장 `SecretDecoder`가 그 예다.

```kotlin
class SecretDecoder : NullHandlingDecoder<Secret> {

  override fun supports(type: KType): Boolean = type.classifier == Secret::class

  override fun safeDecode(
    node: Node,
    type: KType,
    context: DecoderContext
  ): ConfigResult<Secret> {
    return when (node) {
      is StringNode -> Secret(node.value).valid()
      is LongNode -> Secret(node.value.toString()).valid()
      is DoubleNode -> Secret(node.value.toString()).valid()
      else -> ConfigFailure.DecodeError(node, type).invalid()
    }
  }
}
```

만든 디코더는 `ConfigLoaderBuilder`의 `addDecoder` 또는 `addDecoders`로 등록한다. 기본 디코더는 `addDefaultDecoders()`가 `ServiceLoader`로 `com.sksamuel.hoplite.decoder.Decoder` 서비스 구현을 읽어 등록하며, 각 모듈은 `META-INF/services/com.sksamuel.hoplite.decoder.Decoder` 파일에 자기 디코더를 적어 둔다.
