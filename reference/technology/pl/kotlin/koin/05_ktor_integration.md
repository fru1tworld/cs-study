# 05. Ktor 연동

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2). 확인일: 2026-12-08.
- 수록 범위: Ktor 튜토리얼의 핵심 코드, `install(Koin)`과 플러그인 동작, 라우트 주입, 기능 함수에서의 모듈 적재, 생명주기 이벤트, 요청 스코프, `KoinIsolated`, Ktor DI 브리지를 선별 번역했다. Ktor 테스트는 06장에 두었다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/quickstart/ktor
- https://insert-koin.io/docs/reference/koin-ktor/ktor
- https://insert-koin.io/docs/reference/koin-ktor/ktor-scopes
- https://insert-koin.io/docs/reference/koin-ktor/ktor-isolated
- https://insert-koin.io/docs/reference/koin-ktor/ktor-bridge

## 튜토리얼로 보는 전체 흐름

> 원문: https://insert-koin.io/docs/quickstart/ktor

튜토리얼은 목록에서 고른 사용자에게 인사하는 `/hello` 엔드포인트를 만든다. JDK 17과 Gradle이 필요하며, Compiler Plugin DSL을 쓰므로 Kotlin 2.3.20 이상이어야 한다. 전체 샘플은 koin-getting-started 레포의 `ktor` 폴더에 있다. 샘플의 앱 모듈은 Koin Compiler Plugin을 적용하고 `koin-ktor`, `koin-logger-slf4j`를, 테스트용으로 `koin-test`, `koin-test-junit4`를 추가한다.

`UserRepositoryImpl`은 의존성이 없고, `UserServiceImpl`은 생성자로 `UserRepository`를 받는다. 두 컴포넌트를 인터페이스에 바인딩한 singleton으로 선언하면, `UserService`를 요청하는 모든 곳이 같은 `UserServiceImpl` 인스턴스를 받는다.

```kotlin
import org.koin.dsl.bind
import org.koin.dsl.module
import org.koin.plugin.module.dsl.single

val appModule = module {
    single<UserRepositoryImpl>() bind UserRepository::class
    single<UserServiceImpl>() bind UserService::class
}
```

Ktor 애플리케이션에 모듈과 함께 `Koin` 플러그인을 설치하고, `UserService`를 주입해 라우트에서 쓴다.

```kotlin
import org.koin.ktor.ext.inject
import org.koin.ktor.plugin.Koin

fun Application.main() {
    install(Koin) {
        modules(appModule)
    }

    val service by inject<UserService>()
    service.loadUsers()

    routing {
        get("/hello") {
            val userName = call.queryParameters["name"] ?: "Alice"
            val user = service.getUserOrNull(userName)
            val message = service.prepareHelloMessage(user)
            call.respondText(message)
        }
    }
}
```

서버는 `embeddedServer(Netty, port = 8080) { main() }.start(wait = true)`로 띄운다. `install(Koin)`은 Ktor 애플리케이션과 함께 Koin을 시작한다. Koin 로그를 SLF4J로 보내려면 `install(Koin)` 블록에 `slf4jLogger()`를 넣는다.

## Koin 플러그인 설치

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor

`koin-ktor`는 Ktor 3을 대상으로 한다. 애플리케이션 모듈에 `Koin`(`org.koin.ktor.plugin.Koin`)을 설치하며, 설정 블록은 `startKoin { }`과 같다. DSL 스타일이라면 튜토리얼처럼 블록 안에 `slf4jLogger()`와 `modules(appModule)`을 넣고, Constructor DSL에서는 모듈만 `singleOf(::UserRepositoryImpl) bind UserRepository::class`, `singleOf(::UserService)`로 바뀐다. 어노테이션 스타일에서는 `withConfiguration<T>()`가 `@KoinApplication` 클래스가 조립한 모듈을 적재한다.

```kotlin
import org.koin.ktor.plugin.Koin
import org.koin.logger.slf4jLogger
import org.koin.plugin.module.dsl.withConfiguration

@Module
@ComponentScan("com.example")
@Configuration
class AppModule

@KoinApplication
object KoinUserApplication

fun Application.module() {
    install(Koin) {
        slf4jLogger()
        withConfiguration<KoinUserApplication>()
    }
}
```

플러그인이 하는 일은 다음과 같다.

- 전역 시작: `startKoin`처럼 전역 컨텍스트에서 Koin을 시작한다. 전역 Koin 인스턴스가 이미 돌고 있으면(Ktor 자동 리로드 이후 등) 먼저 멈춘다. 전역 컨텍스트를 쓰지 않으려면 `KoinIsolated`를 쓴다.
- 즉시 생성: `createdAtStart`로 표시한 정의를 설치 시점에 만든다.
- 요청 스코프: 호출마다 Koin 스코프를 연다.
- 종료: Ktor가 `ApplicationStopping`을 발생시키면 Koin 인스턴스를 닫는다.

## 라우트에서 주입하기

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor

`inject()`(지연)와 `get()`(즉시)은 `org.koin.ktor.ext`에 있는 확장 함수로, `Application`, `Route`, `Routing`, `ApplicationCall`에서 쓸 수 있다.

```kotlin
import org.koin.ktor.ext.inject

fun Application.module() {
    install(Koin) { modules(appModule) }

    val userService by inject<UserService>()

    routing {
        get("/users") {
            call.respond(userService.getAllUsers())
        }
    }
}
```

라우트 확장 함수에서는 이렇게 쓴다.

```kotlin
fun Route.customerRoutes() {
    val customerService by inject<CustomerService>()

    get("/customers/{id}") {
        val id = call.parameters["id"] ?: return@get call.respond(HttpStatusCode.BadRequest)
        call.respond(customerService.getCustomer(id))
    }
}
```

핸들러 안에서는 `call.get<UserService>()`처럼 call에서 해석한다. 네 수신 객체 모두 `Application`에 저장된 Koin 인스턴스에서 해석한다. `Koin`이면 전역 인스턴스, `KoinIsolated`면 격리 인스턴스다. 코어 함수처럼 `qualifier`와 `parameters`를 받으며, 같은 수신 객체에서 `getProperty(key)`와 `getProperty(key, defaultValue)`로 Koin 프로퍼티도 읽을 수 있다.

## 기능 함수에서 모듈 적재

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor

플러그인을 설치한 뒤에는 기능 함수가 자기 정의를 더할 수 있다. `koinModule { }`은 모듈을 인라인으로 선언하고, `koinModules(...)`는 기존 `Module` 값을 적재한다. 둘 다 `install(Koin)`을 먼저 호출하지 않으면 "Koin plugin is not installed properly"로 실패한다.

```kotlin
import org.koin.ktor.plugin.koinModule
import org.koin.ktor.plugin.koinModules

fun Application.customerFeature() {
    koinModule {
        singleOf(::CustomerRepository)
        singleOf(::CustomerService)
    }

    routing { customerRoutes() }
}

fun Application.orderFeature() {
    koinModules(orderDataModule, orderServiceModule)

    routing { orderRoutes() }
}

fun Application.module() {
    install(Koin) {
        slf4jLogger()
        modules(coreModule)
    }
    customerFeature()
    orderFeature()
}
```

## 생명주기 이벤트

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor

플러그인은 애플리케이션 모니터에 세 가지 이벤트를 발생시킨다.

| 이벤트 | 발생 시점 |
| --- | --- |
| `KoinApplicationStarted` | 플러그인이 설치되고 Koin이 시작되었을 때 |
| `KoinApplicationStopPreparing` | `ApplicationStopping`에서 Koin을 닫기 전 |
| `KoinApplicationStopped` | Koin을 닫은 뒤 |

`KoinApplicationStarted`는 `install(Koin)` 도중에 발생하므로 플러그인을 설치하기 전에 구독해야 한다. 그렇지 않으면 핸들러가 실행되지 않는다. 각 핸들러는 `KoinApplication`을 받는다.


## 요청 스코프

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor-scopes

Koin Ktor 플러그인은 HTTP 호출마다 Koin 스코프를 열고 응답을 보내면 닫는다. 요청 로거나 현재 사용자처럼 요청별 상태를 가진 객체에 쓴다. `requestScope { }`는 `RequestScope` 타입으로 한정된 스코프이므로, 어노테이션에서는 `@Scope(RequestScope::class)`로 같은 스코프를 가리킨다.

```kotlin
import org.koin.module.requestScope

val appModule = module {
    single<UserRepository>() // shared by all requests

    requestScope {
        scoped<RequestLogger>()
        scoped<UserSessionHandler>()
    }
}
```

`call.scope`는 현재 호출의 요청 스코프다. 한 호출 안에서 `call.scope.get<RequestLogger>()`는 항상 같은 인스턴스를 반환하고, 다음 호출은 새 인스턴스를 받는다. 요청 스코프는 루트 스코프로 넘어가므로 요청 스코프 정의는 singleton에 의존할 수 있다. 호출에 스코프가 없으면(`Koin`도 `KoinIsolated`도 설치하지 않은 경우 등) `call.scope`는 "Koin Request Scope is not ready"를 던진다.

```kotlin
routing {
    get("/users/{id}") {
        val logger = call.scope.get<RequestLogger>()
        val userService = call.get<UserService>()

        logger.log("Fetching user")
        call.respond(userService.getUser(call.parameters["id"]!!))
    }
}
```

call은 자기 요청 스코프의 소스이므로, 요청 스코프 클래스는 따로 선언하지 않고도 `ApplicationCall`을 생성자 파라미터로 받을 수 있다. `ApplicationCall`은 요청 스코프에서만 쓸 수 있어서 `single`은 받지 못한다.

```kotlin
class RequestLogger(private val call: ApplicationCall) {
    fun log(message: String) {
        println("[${call.request.httpMethod.value} ${call.request.path()}] $message")
    }
}
```

| 단계 | 시점 |
| --- | --- |
| 스코프 생성 | Ktor `CallSetup`, 라우팅 전 |
| 스코프 ID | `request_` 뒤에 고유한 카운터 |
| 스코프 종료 | Ktor `ResponseSent`, 응답을 보낸 뒤 |

스코프를 닫으면 인스턴스가 모두 버려진다. 정리 코드는 정의에 `onClose`를 붙여 실행한다. `onClose`는 인스턴스를 nullable 값으로 받는다. `onCreate` 콜백은 없으므로 초기화는 생성자나 정의 람다에서 한다.

```kotlin
requestScope {
    scoped { RequestMetrics() } onClose { metrics ->
        metrics?.recordDuration()
    }
}
```

주의할 점이 두 가지 있다. 첫째, 요청 스코프 클래스를 `single`에 주입하지 않는다. singleton은 한 번만 만들어지므로 첫 요청의 인스턴스를 계속 붙잡게 된다. 요청 스코프 객체는 핸들러에서 `call.scope`로 꺼내거나 인자로 넘긴다. 둘째, 핸들러에서 띄운 코루틴이 호출보다 오래 살면 응답을 보낸 뒤 `call.scope`를 써서는 안 된다. 그때는 스코프가 이미 닫혀 있다.

## KoinIsolated

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor-isolated

`KoinIsolated` 플러그인은 전역 컨텍스트에 등록하지 않고 Ktor 애플리케이션 하나를 위해 Koin을 시작한다. 애플리케이션마다 자기 컨테이너를 가지게 된다. `org.koin.ktor.plugin.KoinIsolated`를 `install(KoinIsolated) { ... }`처럼 `Koin` 대신 설치하며 설정 블록은 같다.

| | `install(Koin)` | `install(KoinIsolated)` |
| --- | --- | --- |
| 전역 컨텍스트에 등록 | 예 | 아니요 |
| `Application`, `Route`, `Routing`, `ApplicationCall`의 `inject()`/`get()` | 예 | 예, 애플리케이션의 인스턴스에서 |
| 요청 스코프와 `call.scope` | 예 | 예 |
| 생명주기 이벤트, `ApplicationStopping`에서 종료 | 예 | 예 |
| Ktor DI로의 `bridge { }` | 예 | Koin 4.2에서는 적용되지 않음 |
| `KoinComponent` 클래스, `KoinPlatform.getKoin()` | 이 인스턴스를 본다 | 이 인스턴스를 보지 못한다 |

Ktor 수신 객체 밖의 코드는 격리 인스턴스에 닿지 못한다. `KoinComponent`를 구현한 클래스나 `KoinPlatform.getKoin()` 호출은 전역 컨텍스트를 쓰므로 "KoinApplication has not been started"로 실패한다. 클래스에는 격리 모듈에 선언한 생성자 파라미터로 의존성을 준다. 스스로 의존성을 꺼내야 하는 연동 진입점이라면 04장의 격리 컨텍스트처럼 `getKoin()`을 오버라이드한다.

한 JVM에서 `embeddedServer`를 여러 개 띄울 때도 각 서버에 `KoinIsolated`를 설치하면 서버마다 자기 컨테이너를 가진다. `install(Koin)`이었다면 두 번째 서버가 첫 번째 서버의 전역 Koin을 멈췄을 것이다. 플러그인이 시작 전에 실행 중인 전역 인스턴스를 멈추기 때문이다.

프로세스에서 Ktor 애플리케이션이 하나만 돌고 다른 진입점(`main()`에서 시작한 예약 작업 등)이 같은 컨테이너를 써야 하거나, Ktor DI 브리지가 필요하면 `install(Koin)`을 유지한다.

## Ktor DI 브리지

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor-bridge

Ktor 3.4에는 자체 의존성 주입 플러그인(`dependencies { provide<T> { } }`와 `by dependencies`)이 있다. Koin 플러그인의 `bridge { }` 옵션으로 이를 Koin과 한 방향 또는 양방향으로 연결한다. 브리지는 Koin 4.2부터 제공되며 함수에 `@KoinExperimentalAPI`가 붙어 있어 향후 API가 바뀔 수 있다.

| 옵션 | 효과 |
| --- | --- |
| `ktorToKoin()` | Ktor의 `by dependencies`가 Koin 정의를 해석할 수 있다 |
| `koinToKtor()` | Koin의 `get()`, `inject()`, 생성자 주입이 Ktor DI 의존성을 해석할 수 있다 |

원문은 쓰는 방향만 켜라고 권한다. `ktorToKoin()`을 켜면 플러그인이 Koin을 백엔드로 하는 의존성 맵과 함께 Ktor의 `DI` 플러그인을 설치한다. 이름이 붙은 Ktor 의존성 키는 같은 값의 Koin `named()` 한정자에 대응한다.

```kotlin
fun Application.module() {
    install(Koin) {
        bridge { ktorToKoin() }
        modules(module {
            single<HelloService> { HelloServiceImpl() }
        })
    }

    routing {
        get("/hello") {
            val helloService: HelloService by dependencies // declared in Koin
            call.respondText(helloService.sayHello())
        }
    }
}
```

`koinToKtor()`를 켜면 Koin에 해석 확장이 추가되어, Koin 정의가 없는 타입을 Ktor DI에 요청한다. Koin 정의도 Ktor DI 타입을 생성자 파라미터로 받을 수 있고, Koin 한정자는 Ktor에 의존성 이름으로 전달된다. Ktor DI에도 없으면 Koin은 경고를 남기고 일반적인 누락 정의처럼 실패한다.

흔한 분할 방식은 프레임워크 수준 객체를 Ktor DI에, 애플리케이션 클래스를 Koin에 두고 `koinToKtor()`만 켜는 것이다.

```kotlin
fun Application.module() {
    // Ktor DI: infrastructure
    val database = Database(environment.config)
    dependencies {
        provide<Database> { database }
        provide<ApplicationConfig> { environment.config }
    }

    // Koin: application classes
    install(Koin) {
        slf4jLogger()
        bridge { koinToKtor() }
        modules(appModule)
    }
}

val appModule = module {
    singleOf(::CustomerRepository) // receives Database from Ktor DI
    singleOf(::CustomerService)
}
```

Koin Compiler Plugin은 Ktor DI 선언을 보지 못한다. 컴파일 타임 안전성 검사가 Ktor DI 타입을 누락으로 보고하면 `@Provided`로 표시한다(07장). 또한 Koin 4.2의 `KoinIsolated`는 `bridge { }` 블록을 받기는 하지만 적용하지 않으므로, 브리지가 필요하면 `install(Koin)`을 쓴다.
