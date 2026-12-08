# 02. 정의와 모듈

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2). 확인일: 2026-12-08.
- 수록 범위: DSL 형태별 키워드, 정의 종류(single, factory, scoped), 인터페이스 바인딩, 생성자 파라미터 해석, 외부 라이브러리 클래스 선언, 즉시 생성, onClose, 오버라이드, 정의 옵션, 모듈 선언과 `includes()`, 적재 순서를 선별 번역했다. 원문의 탭 예제 가운데 Compiler Plugin DSL과 Constructor/Classic DSL을 중심으로 옮기고, 어노테이션 예제는 07장에 모았다. ViewModel·Worker·Fragment 같은 Android 전용 정의는 제외했다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/reference/koin-core/dsl
- https://insert-koin.io/docs/reference/koin-core/definitions
- https://insert-koin.io/docs/reference/koin-core/modules

## DSL의 세 가지 형태

> 원문: https://insert-koin.io/docs/reference/koin-core/dsl

| 형태 | 예 | import |
| --- | --- | --- |
| Compiler Plugin DSL | `single<UserRepository>()` | `org.koin.plugin.module.dsl.*` |
| Constructor DSL | `singleOf(::UserRepository)` | `org.koin.core.module.dsl.*` |
| Classic DSL | `single { UserRepository(get()) }` | `org.koin.dsl.*` |

Compiler Plugin DSL은 Koin Compiler Plugin이 있어야 한다. 플러그인은 생성자를 읽어 `get()` 호출을 생성하고 빌드 시점에 그래프를 검사한다. 플러그인 없이 `single<T>()` 같은 호출을 실행하면 플러그인이 없다는 메시지와 함께 런타임에 예외가 난다.

생성자 참조 형태(`singleOf(::T)`)도 플러그인이 적용되어 있으면 검사된다. 직접 작성한 람다는 검사 범위가 다르다. 플러그인은 람다가 제공하는 타입을 추적할 뿐 람다 본문이 하는 일을 읽지 않는다.

정의 키워드를 형태별로 비교하면 다음과 같다.

| 정의 | Compiler Plugin DSL | Constructor DSL | Classic DSL |
| --- | --- | --- | --- |
| Single | `single<T>()` | `singleOf(::T)` | `single { T(get()) }` |
| Factory | `factory<T>()` | `factoryOf(::T)` | `factory { T(get()) }` |
| Scoped(스코프 블록 안) | `scoped<T>()` | `scopedOf(::T)` | `scoped { T(get()) }` |
| 함수나 빌더 | `single { create(::buildT) }` | `singleOf(::buildT)` | `single { buildT(get()) }` |

`create(::buildT)`는 람다 안의 유일한 명령이어야 한다. 그렇지 않으면 Compiler Plugin이 `create(::buildT) must be the only instruction in the lambda.`를 보고한다.

### 정의 람다 안에서 쓰는 함수

Classic DSL의 람다는 `Scope`를 수신 객체로, `ParametersHolder`(`params`)를 인자로 받아 실행된다.

| 함수 | 반환 |
| --- | --- |
| `get<T>()`, `get<T>(qualifier)` | 인스턴스. 없으면 `NoDefinitionFoundException`을 던진다 |
| `getOrNull<T>()` | 인스턴스 또는 `null` |
| `inject<T>()` | `Lazy<T>` |
| `getAll<T>()` | `T`에 바인딩된 모든 인스턴스 |
| `getProperty(key)`, `getProperty(key, default)`, `getPropertyOrNull(key)` | Koin 프로퍼티 |
| `params.get<T>()`, `(id) -> ...` 구조 분해 | 주입 파라미터 |
| `new(::T)` | 생성자 파라미터를 모두 `get()`으로 해석한 새 `T` |
| `create(::T)` | Compiler Plugin: 같은 동작에 빌드 시점 검사를 더한다 |
| `getSource<T>()` | 스코프 소스 객체 |

## 정의 종류

> 원문: https://insert-koin.io/docs/reference/koin-core/definitions

정의는 Koin에게 한 타입을 만드는 방법과 인스턴스를 얼마나 오래 보관할지를 알려 준다.

| 종류 | 인스턴스 | 대표 용도 |
| --- | --- | --- |
| `single` | 하나. Koin 컨테이너가 살아 있는 동안 보관한다 | 리포지터리, API 클라이언트, 데이터베이스 |
| `factory` | 요청할 때마다 새로 만든다 | 프레젠터, 유스케이스, 수명이 짧은 객체 |
| `scoped` | 스코프마다 하나. 스코프가 닫히면 해제한다 | Activity, 세션, 요청에 묶인 객체 |

Compiler Plugin DSL과 Constructor/Classic DSL로 선언하면 다음과 같다.

```kotlin
import org.koin.dsl.module
import org.koin.plugin.module.dsl.*

val appModule = module {
    single<Database>()
    single<UserRepository>()
    factory<UserPresenter>()
    viewModel<UserViewModel>()
}
```

```kotlin
import org.koin.dsl.module
import org.koin.core.module.dsl.*

val appModule = module {
    singleOf(::Database)
    singleOf(::UserRepository)
    factoryOf(::UserPresenter)
    viewModelOf(::UserViewModel)
}
```

Classic DSL에서는 `single { UserRepository(get()) }`처럼 생성자 호출을 직접 쓰고 의존성마다 `get()`을 적는다. Compiler Plugin DSL과 어노테이션에서는 `get()`을 쓰지 않는다. 플러그인이 생성자를 읽어 호출을 생성하고, 모든 의존성이 선언되었는지 빌드 시점에 검사한다. `scoped`는 스코프 선언이 필요하며 04장에서 다룬다.

single과 factory 사이에서는 이렇게 고른다. 호출자별 상태가 없고 만드는 비용이 큰 객체(데이터베이스, HTTP 클라이언트)는 `single`로 둔다. 호출자마다 자기 인스턴스가 필요하거나 공유하면 안 되는 상태를 가진 객체는 `factory`로 둔다. factory보다 오래, 앱보다는 짧게 살아야 한다면 스코프가 필요하다.

## 인터페이스 바인딩

> 원문: https://insert-koin.io/docs/reference/koin-core/definitions

소비자는 대개 구현이 아닌 인터페이스에 의존한다. 구현을 인터페이스에 바인딩한다.

```kotlin
val dataModule = module {
    single<UserRepositoryImpl>() bind UserRepository::class

    // several types at once
    single<MyServiceImpl>() binds arrayOf(ServiceA::class, ServiceB::class)
}
```

```kotlin
val dataModule = module {
    singleOf(::UserRepositoryImpl) bind UserRepository::class

    // or declare the interface type directly
    single<UserRepository> { UserRepositoryImpl(get()) }
}
```

소비자가 `UserRepository`를 요청하면 `UserRepositoryImpl` 인스턴스를 받는다. 두 정의가 같은 타입에 바인딩되면 둘을 구분할 한정자가 필요하다(03장).

## 생성자 파라미터 해석

> 원문: https://insert-koin.io/docs/reference/koin-core/definitions

Koin은 생성자 파라미터를 하나씩 컨테이너에서 해석한다. 해석 방식은 파라미터 타입이 정한다.

| 파라미터 | 해석 결과 |
| --- | --- |
| `repository: UserRepository` | `UserRepository` 정의. 없으면 실패한다 |
| `logger: Logger?` | 정의가 있으면 그 인스턴스, 없으면 `null` |
| `heavy: Lazy<HeavyService>` | `heavy.value`에 처음 접근할 때 만든다 |
| `loggers: List<Logger>` | `Logger`에 바인딩된 모든 정의 |
| `@Named("local") db: Database` | 해당 한정자를 가진 정의 |
| `@InjectedParam userId: String` | 해석 시점에 호출자가 넘긴 값 |
| `@Property("api_url") url: String` | Koin 프로퍼티 |

Compiler Plugin DSL과 어노테이션에서는 생성자 시그니처만으로 이 해석이 이루어진다.

```kotlin
class SyncService(
    private val repository: UserRepository,
    private val analytics: Analytics?,
    private val uploader: Lazy<Uploader>,
)

val appModule = module {
    single<SyncService>()
}
```

`singleOf(::SyncService)`는 모든 파라미터를 `get()`으로 해석한다. nullable, lazy, list 파라미터가 있으면 대응하는 함수로 호출을 직접 쓴다.

```kotlin
val appModule = module {
    single {
        SyncService(
            repository = get(),
            analytics = getOrNull(),
            uploader = inject(),
        )
    }
}
```

`getAll()`은 `List`를 반환하고, `getProperty("key")`는 프로퍼티를, `params.get()`은 주입 파라미터를 읽는다.

## 직접 소유하지 않은 클래스

> 원문: https://insert-koin.io/docs/reference/koin-core/definitions

라이브러리 클래스에는 어노테이션을 붙일 수 없고, 빌더로 만드는 경우도 많다. 이럴 때는 파라미터를 Koin이 해석하는 함수로 선언한다. 원문의 Room 예제를 그대로 옮긴다.

```kotlin
import org.koin.plugin.module.dsl.create

fun database(context: Context): AppDatabase =
    Room.databaseBuilder(context, AppDatabase::class.java, "app-db").build()

fun topicDao(db: AppDatabase): TopicDao = db.topicDao()

val databaseModule = module {
    single { create(::database) }
    single { create(::topicDao) }
}
```

`create(::function)`은 함수 파라미터를 생성자처럼 해석하며, 같은 컴파일 타임 검사를 받는다. 함수와 파라미터에 붙인 한정자 어노테이션도 동작한다. Classic DSL에서는 `single { get<AppDatabase>().topicDao() }`처럼 람다 안에서 빌더를 직접 호출한다.

## 즉시 생성, 해제 콜백, 오버라이드

> 원문: https://insert-koin.io/docs/reference/koin-core/definitions

Koin은 `single`을 처음 요청받을 때 만든다. Koin이 시작할 때 만들려면 `createdAtStart`를 지정한다.

Classic DSL에서는 `single(createdAtStart = true) { ConfigManager() }`로 쓴다.

```kotlin
val appModule = module {
    single<ConfigManager>() withOptions {
        createdAtStart()
    }
}
```

즉시 생성은 Koin을 시작하는 스레드에서 실행되므로 정의마다 시작 시간이 늘어난다. 첫 요청 전에 반드시 있어야 하는 객체에만 쓴다.

`onClose`는 인스턴스가 해제될 때 실행된다. `single`은 Koin이 멈출 때, `scoped`는 스코프가 닫힐 때다. Koin은 factory 인스턴스를 보관하지 않으므로 `factory`에서는 호출되지 않는다. 어노테이션에는 `onClose` 파라미터가 없어서 이런 정의는 DSL 모듈에 선언해야 한다.

```kotlin
val appModule = module {
    single<Database>() onClose { it?.close() }
}
```

두 모듈이 같은 타입을 선언하면 나중에 적재된 모듈이 이긴다. 테스트에서는 유용하지만, 의도치 않게 일어나면 버그의 원인이 된다. 오버라이드를 명시적으로 만들려면 전역으로 끄고 허용할 정의에만 표시한다. `allowOverride(false)`에서 표시하지 않은 중복은 시작 시점에 실패한다.

```kotlin
val testModule = module {
    single<ApiService> { FakeApi() }.override()
}

startKoin {
    allowOverride(false)
    modules(prodModule, testModule)
}
```

## 정의 옵션

> 원문: https://insert-koin.io/docs/reference/koin-core/dsl

옵션은 정의 뒤에 중위 연산자나 `withOptions { }` 블록으로 붙이며, 모든 정의 키워드에 쓸 수 있다. 중위 연산자로는 `bind`, `binds`, `onClose`를, 체이닝으로는 `.override()`를 쓴다. `withOptions { }` 블록이나 `singleOf(::T) { }`처럼 Constructor DSL의 후행 블록 안에서는 다음을 쓴다.

| 옵션 | 동작 |
| --- | --- |
| `named("name")` | 문자열 한정자 |
| `named<Type>()` | 타입 한정자 |
| `bind<I>()` | 보조 타입 추가 |
| `binds(listOf(I::class, J::class))` | 보조 타입 여러 개 추가 |
| `createdAtStart()` | Koin 시작 시 `single` 생성 |
| `onClose { }` | 해제 콜백 |

```kotlin
val appModule = module {
    single<UserRepositoryImpl>() withOptions {
        named("local")
        bind<UserRepository>()
        createdAtStart()
    }

    // Constructor DSL
    singleOf(::UserRepositoryImpl) {
        named("local")
        bind<UserRepository>()
    }
}
```

## 모듈 선언과 includes()

> 원문: https://insert-koin.io/docs/reference/koin-core/modules

모듈은 관련된 정의를 기능이나 계층 단위로 묶는다. 한 모듈의 정의는 다른 모듈의 정의에 의존할 수 있다. Koin은 적재된 모든 모듈을 가로질러 해석하므로, 모듈 사이에 import 같은 연결 없이 `dataModule`의 `UserRepository`가 `networkModule`의 `ApiClient`를 쓸 수 있다. 단, 두 모듈 모두 적재되어 있어야 한다.

모듈은 다른 모듈을 포함할 수 있고, 부모를 적재하면 트리 전체가 적재된다.

```kotlin
val networkModule = module {
    single<ApiClient>()
}

val storageModule = module {
    single<Database>()
}

val dataModule = module {
    includes(networkModule, storageModule)
    single<UserRepository>()
}

startKoin {
    modules(dataModule)
}
```

`startKoin`에 긴 평면 목록을 넘기기보다 루트 모듈 하나를 둔 `includes()` 트리를 권장한다. 모듈 구조가 코드 구조를 따르고 시작 호출이 짧아진다. Koin은 트리를 평탄화해 각 모듈을 한 번만 적재하므로, `featureAModule`과 `featureBModule`이 모두 `commonModule`을 포함해도 `commonModule`은 한 번만 적재된다.

Gradle 멀티 모듈 프로젝트에서는 기능마다 공개 모듈 하나만 노출하고, 그 모듈이 `includes()`로 포함하는 나머지 모듈은 `private`이나 `internal`로 둔다. 앱 모듈은 공개 모듈만 적재하고 내부 모듈은 보지 않는다.

## 적재 순서, 즉시 생성 모듈, 파라미터 모듈

> 원문: https://insert-koin.io/docs/reference/koin-core/modules

적재된 두 모듈이 같은 타입을 선언하면 나중에 적재된 모듈이 이긴다. DSL 시작 블록에서는 `modules(productionModule, debugModule)`처럼 넘긴 순서가 곧 적재 순서이므로 이 경우 `debugModule`의 정의가 이긴다. 실수로 일어난 오버라이드를 시작 시점에 실패시키려면 `allowOverride(false)`를 쓴다. `module(createdAtStart = true) { ... }`처럼 모듈 전체를 즉시 생성으로 표시하면 그 모듈의 모든 `single`이 Koin 시작 시 만들어진다.

DSL 모듈은 값이므로 함수가 인자를 받아 모듈을 만들 수 있다. `@Module` 클래스는 인자를 받지 않으므로 이런 경우에는 DSL 모듈을 쓰거나, 변형마다 `@Module`을 두고 configuration 라벨로 고른다.

```kotlin
fun loggingModule(debug: Boolean) = module {
    if (debug) {
        single<DebugLogger>() bind Logger::class
    } else {
        single<ReleaseLogger>() bind Logger::class
    }
}

startKoin {
    modules(loggingModule(debug = BuildConfig.DEBUG))
}
```

같은 방식으로 구현을 교체할 수도 있다. `repositoryModule`은 고정하고, 옆에 `localDatasourceModule`이나 `remoteDatasourceModule` 가운데 하나를 적재하는 식이다. 다만 조건부 모듈 목록은 런타임에 결정되므로, Compiler Plugin이 모든 조합을 빌드 시점에 검증하지는 못한다.

어노테이션 스타일의 모듈 선언(`@Module`, `@ComponentScan`, `@Configuration`)과 그 적재 순서는 07장에서 다룬다.
