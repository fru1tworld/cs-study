# 04. Koin 시작, 프로퍼티, 격리 컨텍스트, 스코프

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2). 확인일: 2026-12-08.
- 수록 범위: `startKoin`과 시작 옵션, `koinApplication`·`koinConfiguration`, 모듈 동적 적재와 해제, `stopKoin`, 로깅, 프로퍼티, 격리 컨텍스트, 스코프 선언·생성·해석·연결을 선별 번역했다. `@KoinApplication` 기반 시작과 configuration 라벨은 07장에 두었고, Android·Compose 스코프와 스코프 archetype은 제외했다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/reference/koin-core/starting-koin
- https://insert-koin.io/docs/reference/koin-core/dsl
- https://insert-koin.io/docs/reference/koin-core/context-isolation
- https://insert-koin.io/docs/reference/koin-core/scopes

## Koin 시작하기

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

```kotlin
import org.koin.core.context.startKoin

fun main() {
    startKoin {
        printLogger()
        modules(appModule)
    }
}
```

`startKoin`은 컨테이너를 만들어 프로세스의 기본 컨텍스트인 `GlobalContext`에 등록한다. 반환된 뒤에는 모든 `get()`, `by inject()`, 플랫폼 API가 이 컨테이너에서 해석한다. `startKoin`은 프로세스당 한 번만 호출할 수 있고, 두 번째 호출은 `KoinApplicationAlreadyStartedException`을 던진다. 시작한 뒤 모듈을 추가하려면 `loadKoinModules`를 쓴다.

`startKoin { }` 블록 안의 모든 내용이 컨테이너를 설정한다.

```kotlin
startKoin {
    printLogger(Level.DEBUG)
    properties(mapOf("server_url" to "https://api.example.com"))
    allowOverride(false)
    modules(coreModule, networkModule)
    lazyModules(analyticsModule)
}
```

| 옵션 | 동작 |
| --- | --- |
| `modules(...)` | 모듈을 즉시 적재한다. 모듈 하나, 여러 개, `List<Module>`을 받는다 |
| `lazyModules(...)` | 모듈을 백그라운드에서 적재한다. `koin-core-coroutines`가 필요하다 |
| `printLogger(level)` | 콘솔에 로그를 남긴다 |
| `logger(logger)` | 직접 구현한 `Logger`를 쓴다 |
| `properties(map)` | 맵에서 프로퍼티를 추가한다 |
| `fileProperties(file)` | 클래스패스 파일에서 프로퍼티를 읽는다. 기본값은 `/koin.properties`(JVM 전용) |
| `environmentProperties()` | 시스템 프로퍼티와 환경 변수를 읽는다(JVM 전용) |
| `allowOverride(false)` | 두 정의가 `.override()` 없이 같은 타입을 선언하면 실패한다 |
| `strictOverride()` | `allowOverride(false)`와 같다 |
| `createEagerInstances()` | `createdAtStart` 정의를 지금 만든다. `startKoin`과 `koinApplication`은 블록 끝에서 이미 이를 수행하므로 `koinApplication(createEagerInstances = false)`에서만 필요하다 |

`startKoin` 블록은 호출한 스레드에서 실행된다. 여기서 적재하는 모듈과 모든 `createdAtStart` 정의가 시작 시간에 더해진다.

Compiler Plugin을 쓰면 `@KoinApplication`을 붙인 애플리케이션 클래스로 `startKoin<MyApp>()`처럼 타입을 지정해 시작할 수 있다. 이 방식은 07장에서 다룬다.

## koinApplication과 koinConfiguration

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

`koinApplication { }`은 `GlobalContext`에 등록되지 않는 컨테이너를 만든다. 전역 API(`KoinComponent` 등)는 이 컨테이너를 보지 못한다. 호스트 앱의 컨테이너와 공유하면 안 되는 라이브러리·SDK나, 자기 인스턴스가 필요한 테스트에 쓴다.

```kotlin
val koinApp = koinApplication {
    modules(sdkModule)
}

val service = koinApp.koin.get<SdkService>()
```

`koinConfiguration { }`은 아무것도 시작하지 않고 설정만 만든다. Ktor 플러그인처럼 Koin을 스스로 시작하는 API에 넘겨 쓴다. 시작 블록에서는 `includes(configuration)`으로 하나 이상의 `KoinConfiguration`이나 `KoinAppDeclaration` 블록을 적용할 수도 있다.

## 런타임 모듈 적재와 Koin 정지

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

시작한 뒤에도 전역 컨테이너에 모듈을 더하거나 뺄 수 있다. 두 함수 모두 모듈 하나나 `List<Module>`을 받는다. `unloadKoinModules`는 모듈의 정의를 제거하고 인스턴스를 버리므로, 이후 그 타입에 대한 `get()`은 실패한다.

```kotlin
import org.koin.core.context.loadKoinModules
import org.koin.core.context.unloadKoinModules

if (premiumEnabled) {
    loadKoinModules(premiumModule)
}

// later
unloadKoinModules(premiumModule)
```

Compiler Plugin은 런타임에 조립되는 그래프를 검증할 수 없다. 모듈이 언제, 혹은 과연 적재될지 알 수 없기 때문이다. 다른 정의가 런타임 적재 모듈에서 받아야 하는 타입은 `@Provided`로 표시해야 하고, 플러그인은 그 모듈을 시작 시점에 적재되지 않은 모듈로 보고한다. 시작을 빠르게 하려고 모듈을 나중에 적재하는 것이라면 지연 모듈이 대개 더 잘 맞는다.

`stopKoin()`(`org.koin.core.context`)은 전역 컨테이너를 닫는다. 모든 인스턴스를 해제하고, 정의의 `onClose` 콜백을 호출하고, `GlobalContext`를 비운다. 그 뒤에는 `startKoin`을 다시 호출할 수 있다. 격리 컨테이너는 `koinApp.close()`처럼 `KoinApplication`의 `close()`를 호출한다. 테스트에서는 다음 테스트가 깨끗하게 시작하도록 테스트마다 Koin을 멈춘다.

## 로깅

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

Koin은 기본적으로 로그를 남기지 않는다(`EmptyLogger`). 시작 블록에서 로깅을 켠다. `Level`은 `DEBUG`, `INFO`, `WARNING`, `ERROR`, `NONE`이며 각 로거의 기본 레벨은 `INFO`다.

| 로거 | 시작 옵션 | 플랫폼 | 아티팩트 |
| --- | --- | --- | --- |
| `EmptyLogger` | (기본값) | 전체 | `koin-core` |
| `PrintLogger` | `printLogger()` | 전체 | `koin-core` |
| `SLF4JLogger` | `slf4jLogger()` | JVM | `koin-logger-slf4j` |

`DEBUG` 레벨에서는 모듈 적재와 해석을 소요 시간과 함께 기록한다. 느린 정의를 찾을 때 유용하지만 운영 환경에는 너무 장황하다. 로그를 다른 곳으로 보내려면 `Logger`를 상속해 `display(level, msg)`를 구현하고 `logger(AppLogger())`처럼 넘긴다.

## 프로퍼티

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

프로퍼티는 컨테이너에 저장되는 키-값 쌍이다. URL이나 키 같은 설정 값에 쓴다.

```kotlin
startKoin {
    properties(mapOf("server_url" to "https://api.example.com"))
    fileProperties()          // JVM: reads /koin.properties from the classpath
    environmentProperties()   // JVM: system properties and environment variables
}
```

런타임에 `Koin` 인스턴스에서 프로퍼티를 설정하고 읽을 수도 있다. 파일이나 환경 변수에서 읽은 값은 `String`이므로 직접 변환한다(`getProperty<String>("timeout").toInt()`).

```kotlin
val koin = KoinPlatform.getKoin()
koin.setProperty("session_token", token)
val token: String? = koin.getProperty("session_token")
```

Compiler Plugin DSL에서는 생성자 파라미터에 `@Property`(`koin-annotations`)를 붙여 주입한다. 기본값은 같은 키로 `@PropertyValue`를 붙인 최상위 값으로 지정하며, 생성된 코드는 `getProperty("server_url", defaultServerUrl)`을 읽는다.

```kotlin
class ApiClient(@Property("server_url") val url: String)

val networkModule = module {
    single<ApiClient>()
}
```

```kotlin
@PropertyValue("server_url")
val defaultServerUrl = "https://api.example.com"
```

Classic DSL에서는 정의 안에서 `getProperty`를 호출한다. `getProperty(key)`는 프로퍼티가 없으면 예외를 던지고, `getPropertyOrNull(key)`은 `null`을 반환한다.

```kotlin
val networkModule = module {
    single { ApiClient(url = getProperty("server_url")) }

    // with a default value
    single { ApiClient(url = getProperty("server_url", "https://api.example.com")) }
}
```

원문은 여러 곳에서 `getProperty`를 호출하기보다 설정 클래스 하나에서 프로퍼티를 읽고 그 클래스를 주입하라고 권한다. 그러면 키가 한 파일에 모인다. `fileProperties()`와 `environmentProperties()`는 JVM에만 있으므로, 다른 플랫폼에서는 `properties()`에 맵을 넘긴다.

## 격리 컨텍스트

> 원문: https://insert-koin.io/docs/reference/koin-core/context-isolation

`startKoin`은 전역 컨텍스트에 컨테이너 하나를 등록한다. 라이브러리가 `startKoin`을 호출하면 호스트 애플리케이션과 그 한 자리를 두고 다투게 되고, 라이브러리의 정의가 앱의 정의를 덮어쓸 수도 있다. 라이브러리는 `koinApplication`으로 자기 컨테이너를 만들어 비공개로 유지해야 한다.

```kotlin
import org.koin.dsl.koinApplication
import org.koin.dsl.module
import org.koin.plugin.module.dsl.*

internal val sdkModule = module {
    single<SdkRepository>()
    single<SdkService>()
}

internal object SdkKoinContext {
    val koinApp = koinApplication {
        modules(sdkModule)
    }
    val koin = koinApp.koin
}
```

`KoinComponent`는 기본적으로 전역 컨텍스트에서 읽으므로, 내부 인터페이스에서 `getKoin()`을 오버라이드하고 SDK 클래스가 그 인터페이스를 쓰게 한다. Koin이 만드는 클래스는 자신을 만든 컨테이너에서 생성자로 의존성을 받으므로, 호스트 앱이 직접 인스턴스화하는 진입점만 `SdkKoinComponent`가 필요하다.

```kotlin
internal interface SdkKoinComponent : KoinComponent {
    override fun getKoin(): Koin = SdkKoinContext.koin
}

class SdkClient : SdkKoinComponent {
    // resolved from SdkKoinContext, never from the host app
    private val service: SdkService by inject()
}
```

`GlobalContext.get()`이나 `KoinPlatform.getKoin()` 같은 전역 함수는 격리 컨테이너를 보지 못한다. Koin은 격리 컨텍스트를 닫아 주지 않으므로 SDK가 종료될 때 `koinApp.close()`를 호출한다. Ktor에서는 `KoinIsolated` 플러그인이 서버마다 자기 컨테이너를 쓰게 해 준다(05장).

## 스코프 선언

> 원문: https://insert-koin.io/docs/reference/koin-core/scopes

스코프는 `factory`보다 오래, `single`보다는 짧게 사는 인스턴스의 컨테이너다. 스코프는 두 부분으로 이루어진다.

- 스코프 선언: 모듈 안의 한 구역으로, 한정자(타입이나 이름)로 식별한다. 그 스코프에 속한 정의를 나열한다.
- 스코프 인스턴스: 런타임에 선언으로부터 만들며 고유한 스코프 ID를 가진다. 닫히기 전까지 모든 `scoped` 정의의 자기 사본을 보관한다.

로그인 세션, 결제 흐름, 화면처럼 정해진 기간 동안 여러 객체가 같은 인스턴스를 공유하고 그 뒤에는 버려야 할 때 스코프를 쓴다.

```kotlin
import org.koin.dsl.module
import org.koin.plugin.module.dsl.*

val sessionModule = module {
    // scope identified by a type
    scope<UserSession> {
        scoped<SessionData>()
        scoped<CartRepository>()
        factory<CheckoutPresenter>()
    }

    // scope identified by a name
    scope(named("checkout")) {
        scoped<CheckoutNavigator>()
    }
}
```

Constructor DSL에서는 `scopedOf(::SessionData)`, `factoryOf(::CheckoutPresenter)`처럼, Classic DSL에서는 `scoped { CheckoutNavigator() }`처럼 쓴다. 스코프 구역 안의 `factory`는 요청마다 새 인스턴스를 만들지만, 그 스코프의 scoped 인스턴스에 의존할 수 있다. 스코프가 한 클래스에 묶이면(`UserSession`) 타입을, 맞는 클래스가 없으면 이름을 한정자로 쓴다.

## 스코프 생성과 종료

> 원문: https://insert-koin.io/docs/reference/koin-core/scopes

스코프 인스턴스는 `Koin` 인스턴스에서 ID와 스코프 한정자로 만든다. 생명주기가 시작하고 끝나는 진입점(로그인·로그아웃 처리, 요청 핸들러)에서 이 일을 한다.

```kotlin
val koin = KoinPlatform.getKoin()

// on login
val scope = koin.createScope<UserSession>(userId)
val cart: CartRepository = scope.get()

// on logout
koin.getScopeOrNull(userId)?.close()
```

| 함수 | 동작 |
| --- | --- |
| `createScope<T>(scopeId)` | 타입 한정자 `T`로 스코프 인스턴스를 만든다 |
| `createScope(scopeId, qualifier)` | `named("checkout")` 같은 임의의 한정자로 만든다 |
| `getOrCreateScope(scopeId, qualifier)` | 그 ID의 열린 스코프를 반환하거나 새로 만든다 |
| `getScope(scopeId)` | 열린 스코프를 반환한다. 없으면 `ScopeNotCreatedException`을 던진다 |
| `getScopeOrNull(scopeId)` | 열린 스코프 또는 `null`을 반환한다 |
| `deleteScope(scopeId)` | 레지스트리에서 스코프 인스턴스를 제거한다 |

스코프 ID는 열린 스코프 사이에서 고유해야 한다. 같은 선언에서 만든 두 스코프 인스턴스는 서로 다른 인스턴스를 가진다. `scope.close()`를 호출하면 Koin은 각 scoped 인스턴스의 `onClose` 콜백을 호출한 뒤 해제하고, 스코프를 레지스트리에서 지운다. 이후 그 스코프에 `get()`하면 `ClosedScopeException`이 난다. 닫힌 스코프는 다시 열 수 없으므로 새 ID로 새로 만든다.

```kotlin
val sessionModule = module {
    scope<UserSession> {
        scoped<SessionData>() onClose { it?.clear() }
    }
}
```

직접 만든 스코프는 닫을 때까지 열려 있고, 보관한 인스턴스도 메모리에 남는다. Koin은 잊어버린 `close()`를 감지하지 않으므로 생명주기 끝(로그아웃, 흐름 종료)에서 반드시 닫는다. 스코프 자체가 닫힐 때 코드를 실행하려면 `scope.registerCallback()`으로 `ScopeCallback`을 등록한다.

## 스코프 안의 해석

> 원문: https://insert-koin.io/docs/reference/koin-core/scopes

스코프 인스턴스에서 Koin은 다음 순서로 정의를 찾는다.

1. 스코프의 정의
2. 스코프 소스
3. 연결된 스코프들, 연결한 순서대로. 모든 `single`과 `factory` 정의를 가진 루트 스코프는 항상 마지막에 연결된다.

그래서 scoped 클래스는 singleton에도, 같은 스코프의 다른 scoped 클래스에도 의존할 수 있다. 반대는 되지 않는다. `single`은 `scoped` 정의에 의존할 수 없고, 루트 스코프에서 `get<SessionData>()`를 호출하면 `NoDefinitionFoundException`으로 실패한다.

```kotlin
class CartRepository(
    private val api: ApiService,        // single, from the root scope
    private val sessionData: SessionData // scoped, from the same scope
)

val sessionModule = module {
    single<ApiService>()
    scope<UserSession> {
        scoped<SessionData>()
        scoped<CartRepository>()
    }
}
```

스코프 소스는 `createScope(scopeId, qualifier, source)`의 `source`로 넘긴, 스코프를 만든 객체다. scoped 정의는 다른 의존성처럼 타입으로 소스를 요청할 수 있다. 소스는 한정자 없는 요청에서만 해석되고, 스코프가 닫힐 때 해제된다. Ktor의 요청 스코프에서 `ApplicationCall`을 생성자로 받을 수 있는 것도 이 때문이다(05장). scoped 정의는 `Scope` 자체를 생성자 파라미터로 받아 나중에 더 해석하거나 스코프를 닫을 수도 있고, `scope.declare(instance)`는 이미 가진 객체를 모듈 정의 없이 한 스코프 인스턴스에 추가한다.

`linkTo`는 다른 스코프를 해석 체인에 더한다. 연결된 스코프는 현재 스코프 다음에 검색되고, `unlink(scope)`로 연결을 끊는다.

```kotlin
val sessionScope = getKoin().createScope<UserSession>(userId)
val checkoutScope = getKoin().createScope("checkout_$userId", named("checkout"))

checkoutScope.linkTo(sessionScope)

// resolved from checkoutScope first, then sessionScope, then root
val cart: CartRepository = checkoutScope.get()
```

스코프 생명주기를 소유하는 클래스는 `KoinScopeComponent`를 구현할 수 있다. `override val scope: Scope by lazy { createScope(this) }`처럼 스코프를 두면 이 클래스의 `get()`과 `inject()`는 자기 스코프에서 해석된다. `createScope(this)`는 클래스 타입을 스코프 한정자로, 클래스 이름과 해시 코드로 만든 값을 ID로, `this`를 스코프 소스로 쓴다. 이는 스코프 소유자를 위한 고급 패턴이고, 스코프 안의 정의는 여전히 생성자로 의존성을 받는다.
