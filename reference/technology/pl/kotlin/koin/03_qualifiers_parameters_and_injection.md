# 03. 한정자, 주입 파라미터, 인스턴스 조회

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2). 확인일: 2026-12-08.
- 수록 범위: 문자열·타입·enum 한정자와 사용자 정의 한정자, `parametersOf`와 `@InjectedParam`, 파라미터 매칭 규칙, `get()`·`inject()`·`getOrNull()`·`getAll()`, `KoinComponent`를 선별 번역했다. Android·Compose 진입점 예제는 제외했다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/reference/koin-core/qualifiers
- https://insert-koin.io/docs/reference/koin-core/injection-parameters
- https://insert-koin.io/docs/reference/koin-core/injection
- https://insert-koin.io/docs/reference/koin-core/koin-component

## 한정자가 필요한 경우

> 원문: https://insert-koin.io/docs/reference/koin-core/qualifiers

Koin은 타입으로 정의를 찾는다. 두 정의가 같은 타입, 예컨대 `Database` 두 개를 제공하면 `Database`만으로는 둘 중 하나를 고를 수 없다. 한정자(qualifier)가 둘을 구분한다.

두 객체의 역할이 다르다면 서로 다른 타입을 주는 방법도 고려한다(`LocalDatabase`와 `RemoteDatabase`를 각각의 인터페이스로). 타입이 어긋나면 컴파일러가 잡지만, 한정자 문자열이 틀리면 잡지 못한다.

## 이름 한정자

> 원문: https://insert-koin.io/docs/reference/koin-core/qualifiers

각 정의를 이름과 함께 선언하고, 주입하는 곳에서 그 이름을 요청한다. Compiler Plugin DSL에서는 생성자 파라미터의 `@Named`를 읽어 한정된 정의를 해석한다. `@Named`는 `koin-annotations` 아티팩트에 있다.

```kotlin
import org.koin.core.annotation.Named
import org.koin.core.qualifier.named
import org.koin.plugin.module.dsl.*

class UserRepository(
    @Named("local") private val localDb: Database,
    @Named("remote") private val remoteDb: Database,
)

val dataModule = module {
    single<Database>(named("local")) { create(::LocalDatabase) }
    single<Database>(named("remote")) { create(::RemoteDatabase) }
    single<UserRepository>()
}
```

`LocalDatabase` 클래스 자체에 `@Named("local")`을 붙이면 `single<LocalDatabase>()`가 그 이름으로 등록한다. Classic DSL에서는 `get(named(...))`로 생성자 호출을 직접 쓴다. `singleOf(::UserRepository)`는 파라미터를 타입으로만 해석하므로 한정자를 넘기지 못한다.

```kotlin
import org.koin.core.qualifier.named

val dataModule = module {
    single<Database>(named("local")) { LocalDatabase() }
    single<Database>(named("remote")) { RemoteDatabase() }
    single {
        UserRepository(
            localDb = get(named("local")),
            remoteDb = get(named("remote")),
        )
    }
}
```

정의 밖에서는 `by inject(named("local"))`, `get(named("remote"))`처럼 `get()`이나 `inject()`에 한정자를 넘긴다.

## 타입 한정자와 enum 한정자

> 원문: https://insert-koin.io/docs/reference/koin-core/qualifiers

타입을 한정자로 쓸 수 있다. 오타가 컴파일 오류가 되고, IDE에서 타입 이름을 바꾸면 모든 사용처가 함께 바뀐다.

```kotlin
import org.koin.core.annotation.Qualifier

object LocalDb
object RemoteDb

class UserRepository(
    @Qualifier(LocalDb::class) private val localDb: Database,
    @Qualifier(RemoteDb::class) private val remoteDb: Database,
)

val dataModule = module {
    single<Database>(named<LocalDb>()) { create(::LocalDatabase) }
    single<Database>(named<RemoteDb>()) { create(::RemoteDatabase) }
    single<UserRepository>()
}
```

Classic DSL에서는 `single { UserRepository(get(named<LocalDb>()), get(named<RemoteDb>())) }`처럼 쓰고, 호출하는 쪽에서는 `get<Database>(named<LocalDb>())`로 쓴다. `qualifier<LocalDb>()`는 `named<LocalDb>()`의 별칭이다.

enum 항목도 한정자가 될 수 있다. `named(DbType.LOCAL)`은 항목 이름을 소문자로 바꾼 문자열 한정자이므로 `named("local")`과 같은 한정자다.

```kotlin
enum class DbType { LOCAL, REMOTE }

val dataModule = module {
    single<Database>(named(DbType.LOCAL)) { LocalDatabase() }
    single<Database>(named(DbType.REMOTE)) { RemoteDatabase() }
}

val localDb: Database = get(named(DbType.LOCAL))
```

## 사용자 정의 한정자 어노테이션

> 원문: https://insert-koin.io/docs/reference/koin-core/qualifiers

어노테이션 스타일에서는 직접 한정자 어노테이션을 만들 수 있다. `@Qualifier`(또는 `@Named`)를 붙여 선언하고 `@Named`처럼 쓴다.

```kotlin
import org.koin.core.annotation.Qualifier

@Qualifier
annotation class BaseUrl

@Qualifier
annotation class AuthUrl

@Singleton
@BaseUrl
fun baseUrl(): String = "https://api.example.com"

@Singleton
@AuthUrl
fun authUrl(): String = "https://auth.example.com"

@Singleton
class ApiClient(
    @BaseUrl private val baseUrl: String,
    @AuthUrl private val authUrl: String,
)
```

파라미터가 없는 어노테이션은 어노테이션 클래스에 대한 타입 한정자가 되므로, 코드에서는 `get<String>(named<BaseUrl>())`로 꺼낸다. 파라미터를 받는 사용자 정의 한정자는 파라미터 값이 한정자가 된다.

- 문자열 파라미터: `@ApiName("users")`는 문자열 한정자 `"users"`이며 `@Named("users")`와 같다.
- enum 파라미터: `@Dispatcher(AppDispatchers.IO)`는 enum의 전체 클래스 이름과 항목으로 만든 문자열 한정자 `named("com.myapp.AppDispatchers.IO")`다. 항목 이름을 소문자로 쓰는 `named(AppDispatchers.IO)`와는 다르다.

Compiler Plugin은 사용자 정의 한정자를 빌드 시점에 검사하므로, 제공자와 주입 지점의 한정자가 다르면 빌드 오류가 난다. 사용자 정의 한정자 어노테이션은 Compiler Plugin DSL의 생성자 파라미터와 `single<T>()`에 넘긴 클래스에서도 동작하지만, Constructor DSL과 Classic DSL에서는 쓸 수 없고 `named()`를 써야 한다. `jakarta.inject.Named`, `javax.inject.Named`, `jakarta.inject.Qualifier`를 붙인 어노테이션도 Koin의 대응 어노테이션처럼 동작한다.

자주 하는 실수는 다음과 같다. Compiler Plugin을 쓰면 앞의 두 가지는 빌드 오류가 되고, 한정자가 붙은 파라미터에 맞는 정의가 없지만 같은 타입의 한정자 없는 정의가 있으면 오류 메시지가 그 정의를 알려 준다.

- 주입 지점에서 한정자 누락: 모든 `Database` 정의에 한정자가 있으면 `get<Database>()`는 `NoDefinitionFoundException`으로 실패한다. 한정자가 붙은 정의는 그 한정자로만 찾을 수 있다.
- 철자 차이: `named("encrypted")`와 `named("encrypted_client")`는 서로 다른 한정자다. 타입이나 enum 한정자를 쓰거나, 문자열을 상수로 둔다.
- 모든 정의에 한정자: 타입이 이미 다르면 한정자를 붙여도 얻는 것이 없다.

## 주입 파라미터 선언과 전달

> 원문: https://insert-koin.io/docs/reference/koin-core/injection-parameters

사용자 ID처럼 호출자만 아는 값이 필요한 객체가 있다. 주입 파라미터를 쓰면 호출자가 Koin에 인스턴스를 요청하면서 값을 넘긴다. 생성자 파라미터 가운데 호출자에게서 오는 것을 표시하고, 나머지는 평소처럼 컨테이너에서 해석한다.

```kotlin
import org.koin.core.annotation.InjectedParam

class UserPresenter(
    @InjectedParam val userId: String,
    val repository: UserRepository,
)

val appModule = module {
    single<UserRepository>()
    factory<UserPresenter>()
}
```

`@InjectedParam`은 `koin-annotations`에 있으며, `userId`가 정의가 아니라는 사실을 Compiler Plugin에 알려 빌드 시점 검사가 이를 누락으로 보고하지 않게 한다. Classic DSL에서는 정의 람다가 파라미터를 `params`로 받는다.

```kotlin
val appModule = module {
    singleOf(::UserRepository)
    factory { params -> UserPresenter(userId = params.get(), repository = get()) }
}
```

호출자는 `parametersOf()`로 파라미터 순서대로 값을 넘긴다.

```kotlin
import org.koin.core.parameter.parametersOf

val presenter: UserPresenter = get { parametersOf("user-42") }

// or lazily
val presenter: UserPresenter by inject { parametersOf("user-42") }
```

파라미터 블록은 람다이므로 값은 인스턴스를 만들 때 읽힌다. `by inject()`라면 처음 접근할 때다. 주입 파라미터는 `factory` 정의를 위한 기능이다. `single`은 한 번만 만들어지므로 처음 넘긴 값만 쓰이고 이후 값은 무시된다.

파라미터가 여럿이면 Classic DSL에서 구조 분해나 인덱스로 받는다. 구조 분해는 다섯 개까지로 제한되며, 선언한 타입이 호출자가 넘긴 값과 맞는지 검사하지 않는다. 순서가 틀리면 런타임에 캐스팅이 실패한다.

```kotlin
val appModule = module {
    factory { (userId: String, orderId: Long) ->
        OrderPresenter(userId, orderId, get())
    }
}
```

인덱스로 받을 때는 `factory { params -> OrderPresenter(params[0], params[1], get()) }`처럼 `params[i]`나 `params.get<T>(i)`를 쓴다.

## 값을 파라미터에 맞추는 규칙

> 원문: https://insert-koin.io/docs/reference/koin-core/injection-parameters

`params.get<T>()`와 생성된 코드는 다음 규칙으로 값을 찾는다.

- 먼저 현재 위치의 값을 본다. 요청한 타입이면 그 값을 반환하고 다음 위치로 넘어간다.
- 그렇지 않으면 위치와 상관없이 요청한 타입의 첫 번째 값을 반환한다.
- `params.getOrNull<T>()`는 그 타입의 값이 없으면 `null`을, `get<T>()`는 `DefinitionParameterException`을 낸다.

실무에서는 생성자 순서대로 값을 넘기면 된다. 한 가지 동작만 원하면 다른 함수로 파라미터를 만든다.

| 함수 | 매칭 |
| --- | --- |
| `parametersOf(...)` | 위치 우선, 그다음 타입(기본값, 위 규칙) |
| `parameterArrayOf(...)` | 위치만. 현재 위치의 값이 요청한 타입이어야 한다 |
| `parameterSetOf(...)` | 타입만. `get<T>()`는 항상 그 타입의 첫 값을 반환한다 |

파라미터와 함께 인스턴스를 만들 때, 정의 안의 평범한 `get()`은 컨테이너보다 넘겨받은 값을 먼저 확인한다. 그래서 표시하지 않은 파라미터도 넘긴 값을 받을 수 있고, 더 아래 의존성에도 값이 전달될 수 있다. 그래도 값의 출처가 드러나고 Compiler Plugin이 나머지 그래프를 검사할 수 있도록 `@InjectedParam`이나 `params.get()`을 쓰는 편이 낫다.

넘긴 값이 요청한 정의와 같은 타입이면 Koin은 정의를 실행하지 않고 그 값을 바로 반환한다. `get<String> { parametersOf("x") }`는 `"x"`를 반환한다. 이런 충돌이 생길 파라미터는 value class 같은 전용 타입으로 감싼다. 또한 `get(named("local"))`처럼 한정자가 붙은 요청은 파라미터에서 값을 가져가지 않는다.

## get()과 inject()

> 원문: https://insert-koin.io/docs/reference/koin-core/injection

대부분의 클래스는 생성자로 의존성을 받고 Koin이 이를 채운다. `main()` 함수나 프레임워크가 만드는 클래스처럼 그럴 수 없는 코드에서만 조회 함수를 쓴다. 생성자 파라미터가 있는 클래스는 Koin 컨테이너 없이 가짜 객체를 넘겨 테스트할 수 있지만, `get()`을 호출하는 클래스는 테스트에 실행 중인 컨테이너가 필요하다. 기본 파라미터 값에서 `get()`을 호출하는 코드(`class UserService(val repository: UserRepository = get())`)는 쓰지 말고, 클래스를 모듈에 선언한다.

| 함수 | 반환 | 해석 시점 |
| --- | --- | --- |
| `by inject<T>()` | 프로퍼티 위임으로 쓰는 `Lazy<T>` | 처음 접근할 때 |
| `get<T>()` | `T` | 즉시 |

프로퍼티에는 `by inject()`를 쓴다. Koin이 모든 준비를 마치기 전에 클래스가 만들어질 수 있고, 쓰이지 않는 인스턴스는 아예 만들어지지 않는다. 함수 본문 안에서 값이 지금 필요하면 `get()`을 쓴다. `inject()`는 Kotlin `LazyThreadSafetyMode`인 `mode` 파라미터를 받으며, JVM의 기본값은 `SYNCHRONIZED`다.

`get()`과 `by inject()`는 `KoinComponent`를 구현한 클래스, `Koin` 인스턴스(`KoinPlatform.getKoin().get<UserService>()`는 전역 컨테이너, `koinApp.koin.get<UserService>()`는 격리 컨테이너), Classic DSL의 정의 안에서 쓸 수 있다. Ktor에서는 `Application`, `Route`, `ApplicationCall`에서 `by inject()`를 쓴다(05장).

정의가 없을 수 있으면 nullable 변형을 쓴다. `NoDefinitionFoundException`을 던지는 대신 `null`을 반환한다.

```kotlin
val koin = KoinPlatform.getKoin()

val tracker: Tracker? = koin.getOrNull()
val crashReporter: CrashReporter? by koin.injectOrNull()
```

`getOrNull()`과 `injectOrNull()`은 `Koin`, `Scope`, 정의 안에서 쓸 수 있다. `KoinComponent` 인터페이스는 `get()`과 `inject()`만 제공하므로 거기서는 `getKoin().getOrNull<T>()`을 호출한다. 라이브러리처럼 Koin이 시작되지 않았을 수도 있는 곳에서는 `KoinPlatform.getKoinOrNull()`이 예외 대신 `null`을 반환한다.

`getAll<T>()`는 모든 정의를 가로질러 `T`에 바인딩된 인스턴스를 모두 반환한다. 주 타입이나 바인딩 타입이 `T`인 정의를 한정자 유무와 상관없이 담고, 없으면 빈 목록이다.

```kotlin
val koin = KoinPlatform.getKoin()

val interceptors: List<Interceptor> = koin.getAll()
```

모든 조회 함수는 한정자와 파라미터 블록을 받는다. `by inject()`에서는 파라미터 블록이 처음 접근할 때 실행되므로, 생성 이후에 설정되는 프로퍼티도 읽을 수 있다.

```kotlin
val localDb: Database by inject(named("local"))

val presenter: UserPresenter = get { parametersOf(userId) }

val detail: DetailPresenter = get(named("compact")) { parametersOf(itemId) }
```

타입과 한정자에 맞는 정의가 없으면 `get()`은 `NoDefinitionFoundException`을 던진다. `by inject()`에서는 선언한 곳이 아니라 프로퍼티에 처음 접근하는 곳에서 예외가 난다. Compiler Plugin을 쓰면 `get()`과 `inject()` 호출도 시작 호출의 그래프와 대조해 빌드 시점에 검사된다.

## KoinComponent

> 원문: https://insert-koin.io/docs/reference/koin-core/koin-component

`KoinComponent`는 클래스가 Koin 컨테이너에 접근해 `get()`과 `by inject()`를 호출할 수 있게 하는 인터페이스다. Koin이 만들지 않고 자체 Koin 확장도 없는 클래스에 쓴다. `main()` 클래스, CLI 명령, 프레임워크나 리플렉션이 만드는 클래스 같은 진입점, 생성자를 통제할 수 없는 콜백과 리스너, 아직 생성자 주입으로 옮기지 못한 레거시 코드가 여기에 해당한다. 모듈에 선언한 리포지터리, 서비스, 유스케이스에는 필요 없다.

```kotlin
import org.koin.core.component.KoinComponent
import org.koin.core.component.get
import org.koin.core.component.inject

class SyncCommand : KoinComponent {

    // lazy: resolved on first access
    private val syncService: SyncService by inject()

    // eager: resolved when SyncCommand is created
    private val logger: Logger = get()

    fun run() {
        logger.info("Starting sync")
        syncService.sync()
    }
}

fun main() {
    startKoin {
        modules(appModule)
    }
    SyncCommand().run()
}
```

`get()`과 `inject()`는 확장 함수이므로 `org.koin.core.component`에서 import한다. `KoinComponent`의 유일한 멤버는 `Koin` 인스턴스를 반환하는 `getKoin()`이고, 그 밖의 작업은 이를 통해 한다.

```kotlin
class FeatureLoader : KoinComponent {

    fun optionalTracker(): Tracker? = getKoin().getOrNull()

    fun apiUrl(): String = getKoin().getProperty("server_url", "https://api.example.com")

    fun allPlugins(): List<Plugin> = getKoin().getAll()
}
```

기본적으로 `getKoin()`은 `startKoin`으로 시작한 전역 컨테이너를 반환한다. `startKoin`을 아직 호출하지 않았으면 `get()`은 `IllegalStateException`("KoinApplication has not been started")을 던진다. 자체 격리 컨테이너를 쓰는 라이브러리는 `getKoin()`을 오버라이드해 그 컨테이너를 반환한다(04장). 스코프를 소유하는 클래스는 `KoinScopeComponent`를 구현하며, 이때 `get()`과 `inject()`는 그 스코프에서 해석된다.

원문은 생성자 주입이 나은 이유로 네 가지를 든다. 생성자가 필요한 것을 드러내고, `UserService(FakeUserRepository())`처럼 Koin 없이 테스트할 수 있으며, Compiler Plugin이 선언된 클래스의 생성자 의존성을 그래프와 대조해 검사하고, 클래스가 Koin 없이 컴파일되고 실행된다. 그래서 `KoinComponent`는 가장자리에만 둔다. 위의 `SyncCommand` 같은 진입점 하나가 최상위 객체를 꺼내고, 그 아래의 `SyncService`, `UserRepository`는 모두 생성자 주입을 쓴다.
