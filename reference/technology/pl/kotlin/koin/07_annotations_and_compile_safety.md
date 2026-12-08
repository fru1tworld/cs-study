# 07. Koin Annotations와 컴파일 타임 안전성

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2, Koin Compiler Plugin 1.2.1). 확인일: 2026-12-08.
- 수록 범위: 정의·한정자·파라미터·모듈 어노테이션, `@ComponentScan`과 `@Configuration`, `@KoinApplication` 기반 시작과 적재 순서, 폐기 예정인 KSP 프로세서 설정, Compiler Plugin의 컴파일 타임 검사와 진단 코드를 선별 번역했다. Android 전용 어노테이션(`@KoinWorker`, `@ActivityScope` 등)과 `@Monitor`는 제외했다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/reference/koin-annotations/annotations-inventory
- https://insert-koin.io/docs/reference/koin-core/modules
- https://insert-koin.io/docs/reference/koin-core/starting-koin
- https://insert-koin.io/docs/setup/annotations-ksp
- https://insert-koin.io/docs/reference/koin-compiler/compile-safety

## 어노테이션 한눈에 보기

> 원문: https://insert-koin.io/docs/reference/koin-annotations/annotations-inventory

어노테이션은 Koin과 버전이 같은 `io.insert-koin:koin-annotations` 아티팩트에 있다. Koin Compiler Plugin이 빌드 시점에 이를 읽어 정의를 생성한다. 대부분 `org.koin.core.annotation` 패키지에 있다.

| 어노테이션 | 선언하는 것 |
| --- | --- |
| `@Singleton` / `@Single` | `single` 정의 |
| `@Factory` | `factory` 정의 |
| `@Scoped` | `scoped` 정의 |
| `@Scope` | 정의가 속한 스코프 |
| `@ScopeId` | 지정한 스코프에서 해석하는 파라미터 |
| `@Named` | 문자열 한정자 |
| `@Qualifier` | 타입 또는 문자열 한정자 |
| `@InjectedParam` | 호출자가 넘기는 파라미터 |
| `@Property` | Koin 프로퍼티에서 읽는 파라미터 |
| `@PropertyValue` | 프로퍼티 기본값 |
| `@Provided` | 검사 대상 그래프 밖에서 제공되는 타입 |
| `@Module` | 모듈 클래스 |
| `@ComponentScan` | 정의를 찾을 패키지 |
| `@Configuration` | 모듈의 configuration 라벨 |
| `@KoinApplication` | 애플리케이션 진입점 |

Compiler Plugin은 `jakarta.inject`와 `javax.inject`의 `@Singleton`, `@Named`, `@Inject`, `@Qualifier`도 읽는다.

## 정의 어노테이션

> 원문: https://insert-koin.io/docs/reference/koin-annotations/annotations-inventory

정의 어노테이션은 클래스(Koin이 생성자를 호출한다)나 함수(최상위 함수나 `@Module` 클래스 안의 함수를 Koin이 호출한다)에 붙인다. 생성자와 함수 파라미터는 컨테이너에서 해석한다. `binds`가 비어 있으면 정의는 자기 클래스와 모든 상위 타입에 바인딩되고, `binds`에 타입을 나열하면 그 타입에만 바인딩된다.

`@Singleton`과 `@Single`은 같으며, 원문은 JSR-330 이름인 `@Singleton`을 권한다. 파라미터는 `binds`와, Koin 시작 시 인스턴스를 만드는 `createdAtStart`(기본값 `false`)다.

```kotlin
@Singleton(binds = [UserRepository::class])
class UserRepositoryImpl(private val api: ApiService) : UserRepository
```

`@Factory`는 요청마다 새 인스턴스를 만든다. `@Scoped`는 스코프마다 인스턴스 하나를 두고 스코프가 닫히면 해제하며, `@Scope(UserSession::class)`처럼 `@Scope`와 함께 쓴다.

`@Scope`의 파라미터는 스코프 타입 `value`와, 타입 대신 쓰는 스코프 이름 `name`이다. `@Scope(UserSession::class)`는 `scope<UserSession> { }`과, `@Scope(name = "checkout")`은 `scope(named("checkout")) { }`과 같다. Ktor의 요청 스코프는 `@Scope(RequestScope::class)`로 가리킨다(05장). `@ScopeId`는 생성자 파라미터 하나를 현재 스코프 대신 지정한 ID의 스코프에서 해석하며(`getScope("user_session").get()`으로 생성), 그 스코프는 런타임에만 존재하므로 컴파일 타임 안전성 검사를 받지 않는다.

```kotlin
@Factory
class ProfileService(@ScopeId(name = "user_session") val session: UserSession)
```

라이브러리 클래스처럼 어노테이션을 붙일 수 없는 타입은 함수로 선언한다. 최상위 함수에 어노테이션을 붙이면 `@ComponentScan`이 클래스처럼 찾아내고, `@Module` 클래스 안에 제공자 함수를 모을 수도 있다.

```kotlin
@Module(includes = [NetworkModule::class])
class DataModule {

    @Singleton
    fun database(context: Context): AppDatabase =
        Room.databaseBuilder(context, AppDatabase::class.java, "app-db").build()
}
```

## 한정자와 파라미터 어노테이션

> 원문: https://insert-koin.io/docs/reference/koin-annotations/annotations-inventory

`@Named`는 클래스, 함수, 파라미터에 붙는다. 정의와 파라미터에 같은 문자열을 쓰면 둘이 연결된다. `jakarta.inject.Named`와 `javax.inject.Named`도 같은 방식으로 읽는다. `@Named`에도 `type` 파라미터가 있지만 Compiler Plugin에서는 `@Qualifier(Type::class)`를 쓰라고 한다.

```kotlin
@Singleton
@Named("local")
class LocalDatabase : Database

@Singleton
class UserRepository(@Named("local") private val database: Database)
```

`@Qualifier`는 `@Qualifier(Remote::class)`처럼 타입 한정자(`value`)를, 또는 문자열 한정자(`name`)를 지정하고, 직접 만든 한정자 어노테이션을 표시하는 데도 쓴다. 인자 없는 사용자 정의 한정자는 어노테이션 클래스에 대한 타입 한정자이고, 문자열이나 enum 인자를 받으면 인자 값이 한정자가 된다(03장).

`@InjectedParam`이 붙은 값은 컨테이너가 아니라 호출 지점의 `parametersOf(...)`에서 온다. 컴파일 타임 안전성은 호출 지점이 올바른 개수와 타입의 값을 넘기는지 검사한다(`KOIN-D005`, `KOIN-D006`).

```kotlin
@Factory
class UserPresenter(@InjectedParam val userId: String, private val repository: UserRepository)

// caller
val presenter: UserPresenter = get { parametersOf("user-42") }
```

`@Property("api_url")`는 파라미터를 `getProperty("api_url")`로 해석한다. 같은 키의 `@PropertyValue`가 있으면 그 값이 기본값이 되고(`getProperty("api_url", defaultApiUrl)`로 생성), 없으면 빌드에서 `KOIN-P001` 경고가 나며 시작 시 프로퍼티를 설정해야 한다.

```kotlin
@PropertyValue("api_url")
val defaultApiUrl = "https://api.example.com"

@Factory
class ApiClient(@Property("api_url") val url: String)
```

`@Provided`는 플랫폼 객체, SDK, 나중에 적재하는 모듈처럼 검사기가 볼 수 있는 선언 없이 런타임에 존재하는 타입임을 컴파일 타임 안전성에 알린다. 클래스에 붙이면 그 타입의 모든 사용이, 파라미터에 붙이면 그 파라미터만 검사에서 빠진다. 런타임 해석은 바뀌지 않으므로 실제로 아무도 선언하지 않았다면 `get()`이 실패한다. 원문은 파라미터 형태를 권한다.

```kotlin
@Singleton
class AnalyticsService(@Provided val firebase: FirebaseAnalytics)
```

## @Module, @ComponentScan, @Configuration

> 원문: https://insert-koin.io/docs/reference/koin-core/modules

`@Module` 클래스는 `@ComponentScan`이 찾은 어노테이션 클래스와 클래스 안에 선언한 제공자 함수를 모은다. 파라미터는 포함할 다른 `@Module` 클래스 목록 `includes`와, 모듈의 모든 `single`을 시작 시 만드는 `createdAtStart`다.

```kotlin
@Module
class NetworkModule

@Module
class StorageModule

@Module(includes = [NetworkModule::class, StorageModule::class])
@ComponentScan("com.myapp.data")
class DataModule

@KoinApplication(modules = [DataModule::class])
class MyApp
```

`@ComponentScan`은 어노테이션 스타일 전용으로, 한 패키지와 그 하위 패키지의 모든 어노테이션 클래스와 최상위 함수를 모은다. 값이 없으면 어노테이션이 붙은 클래스의 패키지를 스캔하고, `@ComponentScan("com.myapp.data", "com.myapp.network")`처럼 패키지를 여러 개 줄 수도 있다. 스캔은 Gradle 모듈 경계를 넘으므로, 다른 Gradle 모듈에 있는 같은 패키지의 클래스도 찾는다. Compiler Plugin은 패키지 이름과 하위 패키지만 맞추며, KSP 프로세서의 glob 패턴(`com.example.**`, `com.*.service`)은 지원하지 않으므로 패키지를 나열한다.

`@Configuration`은 `@KoinApplication`이 목록에 적지 않아도 찾아낼 수 있게 `@Module`을 표시한다. 모듈은 클래스패스의 어느 Gradle 모듈에 있어도 된다. 그래서 기능을 추가할 때 Gradle 의존성만 더하면 되고 앱의 모듈 목록은 바꾸지 않아도 된다. 대신 적재되는 모듈 목록이 한곳에 적혀 있지 않게 되므로, 명시적인 목록을 원하면 `@KoinApplication(modules = [...])`에 나열한다. `@Configuration`은 `@KoinApplication`과 타입 지정 시작(`startKoin<MyApp>()`)이 필요하다.

```kotlin
// Gradle module "feature-user"
@Module
@Configuration
@ComponentScan("com.myapp.feature.user")
class UserFeatureModule

// Gradle module "app"
@KoinApplication
class MyApp

fun main() {
    startKoin<MyApp>() // loads UserFeatureModule
}
```

## @KoinApplication과 타입 지정 시작

> 원문: https://insert-koin.io/docs/reference/koin-core/starting-koin

Compiler Plugin에서는 `@KoinApplication`을 붙인 애플리케이션 클래스가 적재할 모듈을 기술하고, 그 클래스로 Koin을 시작한다. 플러그인은 `startKoin<MyApp>()`을, `@KoinApplication`에 나열한 모듈과 발견한 `@Configuration` 모듈을 적재하는 `startKoin { }` 호출로 바꿔 끼운다.

| 호출 | 결과 |
| --- | --- |
| `startKoin<MyApp>()` | `MyApp`의 모듈로 `GlobalContext`에서 Koin을 시작한다 |
| `startKoin<MyApp> { ... }` | 같은 동작에 설정 블록(로거, 프로퍼티, 추가 DSL 모듈)을 더한다 |
| `koinApplication<MyApp>()` | 전역에 등록하지 않는 격리 `KoinApplication`을 만든다 |
| `koinConfiguration<MyApp>()` | Koin을 대신 시작하는 API(Ktor 등)용 `KoinConfiguration`을 만든다 |
| `withConfiguration<MyApp>()` | 기존 `KoinApplication`에 `MyApp`의 모듈을 더한다. 예: Ktor의 `install(Koin) { }` 안 |

이 함수들은 `org.koin.plugin.module.dsl`에서 import한다. 컴파일러 스텁이므로 Compiler Plugin이 적용되지 않으면 플러그인이 없다는 메시지와 함께 런타임에 예외를 던진다. `startKoin<MyApp> { }`의 설정 블록은 평범한 `startKoin` 블록이므로 어노테이션 모듈과 DSL 모듈을 섞을 수 있다.

```kotlin
startKoin<MyApp> {
    printLogger()
    modules(legacyDslModule)
}
```

평범한 `startKoin { }`이나 `koinApplication { }` 안에서는 `@KoinApplication` 없이 `@Module` 클래스를 직접 적재할 수 있다. 일부 모듈만 필요한 테스트에 유용하다. 이 함수들도 컴파일러 스텁이며, 플러그인이 이미 다시 쓰는 `startKoin<T> { }` 안에서는 동작하지 않는다. Compiler Plugin에서는 KSP가 생성하던 `AppModule().module` 확장이 없다.

```kotlin
import org.koin.plugin.module.dsl.module
import org.koin.plugin.module.dsl.modules

startKoin {
    module<NetworkModule>()
    modules(DataModule::class, CacheModule::class)
}
```

`@Configuration`은 라벨을 받아 환경이나 flavor별로 다른 모듈을 적재하게 한다.

```kotlin
@Module
@Configuration
class CoreModule

@Module
@Configuration("prod")
class ProdDatabaseModule

@Module
@Configuration("test")
class TestDatabaseModule

@Module
@Configuration("default", "test")
class LoggingModule
```

```kotlin
@KoinApplication
class MyApp // loads CoreModule and LoggingModule

@KoinApplication(configurations = ["default", "prod"])
class ProdApp // loads CoreModule, LoggingModule and ProdDatabaseModule

@KoinApplication(configurations = ["test"])
class TestApp // loads TestDatabaseModule and LoggingModule
```

값 없는 `@Configuration`은 `"default"` 라벨이며 `@Configuration("default")`와 같다. `configurations`가 없는 `@KoinApplication`은 `"default"` 라벨만 적재한다. 라벨을 나열하면 그 라벨만 적재되므로, 기본 모듈도 원하면 목록에 `"default"`를 넣는다. 모듈 하나가 여러 라벨을 가질 수 있다.

적재 순서는 이렇다. Compiler Plugin은 먼저 소스와 의존성에서 발견한 `@Configuration` 모듈을, 다음으로 `@KoinApplication(modules = [...])`에 나열한 모듈을 선언 순서대로 적재한다. 나중에 적재된 것이 이기므로 앱의 모듈이 라이브러리의 기본값을 덮어쓴다. 예를 들어 라이브러리의 `@Configuration` 모듈이 `DefaultFeature`를, 앱의 `@KoinApplication(modules = [AppModule::class])`에 나열한 `AppModule`이 `AppFeature`를 제공하면 `get<Feature>()`는 `AppFeature`를 반환한다. 명시 목록 안에서는 `modules = [A::class, B::class, C::class]`가 A, B, C 순으로 적재되고, 명시 목록과 `@Configuration` 양쪽에 걸린 모듈은 명시 목록의 위치에서 한 번만 적재된다.

## KSP 프로세서(폐기 예정)

> 원문: https://insert-koin.io/docs/setup/annotations-ksp

`koin-ksp-compiler`는 폐기 예정이며 향후 Koin 버전에서 제거된다. 어노테이션 자체는 폐기 예정이 아니고 프로세서만 바뀐다. 원문은 Compiler Plugin이 요구하는 Kotlin 2.3.20 이상으로 아직 올라갈 수 없거나, 빌드를 바꾸기 전에 배포해야 하는 경우에만 잠시 KSP를 유지하라고 한다. KSP 프로세서는 눈에 보이는 소스 파일을 생성하고, Kotlin Multiplatform 타깃마다 KSP 설정이 필요하며, `AppModule().module` 같은 생성 확장으로 Koin을 시작한다.

```kotlin
// build.gradle.kts
plugins {
    id("com.google.devtools.ksp") version "$ksp_version"
}

dependencies {
    implementation(platform("io.insert-koin:koin-bom:$koin_version"))
    implementation("io.insert-koin:koin-core")
    implementation("io.insert-koin:koin-annotations:$koin_ksp_version")
    ksp("io.insert-koin:koin-ksp-compiler:$koin_ksp_version")
}
```

KSP에서는 `koin-annotations`와 `koin-ksp-compiler`가 Koin 버전이 아닌 Koin Annotations 버전(`$koin_ksp_version`)을 쓴다. 호환 표는 Koin Annotations 1.4 = KSP 1.9 = Kotlin 1.9, 2.0 = 2.0 = 2.0, 2.1·2.2 = 2.1·2.2 = 2.1·2.2이고, 2.3은 Kotlin 버전과 독립적이다. KSP는 `@Module` 클래스마다 `.module` 확장을 생성하며, 자체 설정 검사는 `ksp { arg("KOIN_CONFIG_CHECK", "true") }`로 켠다.

```kotlin
import org.koin.ksp.generated.*

@Single
class MyComponent

@Module
@ComponentScan
class MyModule

fun main() {
    startKoin {
        modules(MyModule().module)
    }
}
```

Compiler Plugin으로 옮길 때 어노테이션 클래스는 그대로 둔다. KSP와 `koin-ksp-compiler`를 제거하고, Compiler Plugin을 적용하고, 생성된 소스를 지우고, `modules(MyModule().module)`을 `startKoin<MyApp>()`으로 바꾼다.

## 컴파일 타임 검사가 이루어지는 곳

> 원문: https://insert-koin.io/docs/reference/koin-compiler/compile-safety

Koin Compiler Plugin은 코드를 컴파일하는 동안 의존성 그래프를 검사한다. 누락된 정의, 잘못된 한정자, 순환 의존은 런타임 크래시 대신 파일과 줄 번호가 담긴 빌드 실패가 된다. 기본으로 켜져 있다(`compileSafety = true`). 검사는 두 수준에서 일어난다.

- 전체 그래프: Koin 진입점마다 그 진입점이 적재하는 모든 모듈을 소스와 의존성 JAR에서 모아, 모든 정의를 완성된 그래프와 대조한다.
- 호출 지점: 모든 `get<T>()`, `inject<T>()` 같은 호출에서 `T`가 조립된 그래프에 있어야 한다. 기능 모듈이 전체 그래프를 볼 수 없으면 컴파일된 모듈에 힌트를 남기고, 앱 모듈이 컴파일될 때 의존성의 힌트를 읽어 검사한다.

인식하는 진입점은 `startKoin`, `koinApplication`, `koinConfiguration`, `@KoinApplication`, `withConfiguration<T>()`, Ktor의 `install(Koin)`이다. `modules(...)`에는 플러그인이 따라갈 수 있는 목록, 즉 `listOf(...)`, `+`, `.toList()`, 최상위 `val`, `List<Module>`을 반환하는 함수를 넘길 수 있다. 자기 진입점이 없는 Gradle 모듈(라이브러리, 대부분의 기능 모듈)은 자기 컴파일에서 누락 진단을 받지 않고, 앱 모듈이 그래프를 조립할 때 검사된다.

모든 스타일과 DSL 형태가 같은 그래프로 검사되며 한 프로젝트에 공존할 수 있다. `singleOf`, `factoryOf`, `scopedOf`, `viewModelOf`, `new(::T)`는 런타임 동작을 유지한 채 검사만 추가되며, Compiler Plugin 1.2.0부터 검사 대상이 되었다. 직접 쓴 람다는 생성자를 읽지 않고 람다 안의 `get()`, `inject()`, `getOrNull()` 호출을 호출 지점으로 검사한다.

## 검사 규칙과 진단

> 원문: https://insert-koin.io/docs/reference/koin-compiler/compile-safety

| 경우 | 결과 |
| --- | --- |
| nullable 아닌 파라미터, 정의 없음 | 오류 |
| nullable 파라미터(`T?`), 정의 없음 | 통과, `getOrNull()`로 해석 |
| 기본값 있는 파라미터, 정의 없음 | 통과, Kotlin 기본값 사용(`skipDefaultValues = true`일 때) |
| 기본값과 한정자(`@Named`)가 함께 있는 파라미터 | 오류, 한정자가 해석을 강제한다 |
| `@InjectedParam` 파라미터 | 통과, 런타임에 `parametersOf()`로 전달 |
| `@Property("key")` 파라미터 | 통과. `@PropertyValue("key")` 기본값이 없으면 경고 |
| `List<T>` 파라미터 | 통과, 없으면 `getAll()`이 빈 목록을 반환 |
| `Lazy<T>`, `T`의 정의 없음 | 오류, 내부 타입을 검사한다 |
| `@Named("x")` 파라미터, 그 한정자의 정의 없음 | 오류. 다른 한정자로 그 타입이 있으면 힌트 |
| 다른 스코프에 선언된 scoped 의존성 | 오류 |
| 순환 의존(A가 B를, B가 A를 필요로 함) | 오류 |
| `@Provided` 타입이나 파라미터, `@ScopeId` 파라미터, `Scope` 파라미터 | 통과 |
| `T`의 정의가 없는 `get<T>()` / `inject<T>()` | 오류 |
| `T`에 `@InjectedParam`이 있는데 `parametersOf()` 없는 `get<T>()` | 오류 |
| 개수나 타입이 틀린 `parametersOf(...)` | 오류 |

진단마다 `[Koin][CODE]` 형태의 고정 코드가 있다. 정의 파라미터에 맞는 정의가 없으면 `KOIN-D001`이 난다. 해결하려면 누락된 정의를 선언하거나, 선언한 모듈을 `modules()`나 `includes()`에 추가하거나, 한정자를 고친다.

```text
[Koin][KOIN-D001] Missing dependency: com.myapp.Database
  required by: com.myapp.UserRepository (parameter 'db')
  in module: com.myapp.AppModule
```

주요 코드는 다음과 같다. 순환은 파라미터 하나를 `Lazy<T>`로 바꾸면 끊어진다. `Lazy<T>`, nullable, `List<T>`, `@InjectedParam`, `@Provided`, `@Property`, `@ScopeId`, 기본값 파라미터는 순환의 간선으로 세지 않기 때문이다.

| 코드 | 심각도 | 의미 |
| --- | --- | --- |
| `KOIN-D001` | 오류 | 정의 파라미터의 의존성 누락 |
| `KOIN-D002` | 오류 | 이 모듈의 호출 지점에서 정의 누락 |
| `KOIN-D003` | 오류 | 의존성 모듈의 호출 지점에서 정의 누락 |
| `KOIN-D004` | 오류 | 순환 의존 |
| `KOIN-D005`, `KOIN-D006` | 오류 | `parametersOf(...)` 불일치, 주입 파라미터 미전달 |
| `KOIN-D007` | 오류 | suspend 함수 타입을 상속한 바인딩(지원하지 않음) |
| `KOIN-W001` | 경고 | `startKoin`에서 적재되지 않는 모듈 |
| `KOIN-W003` | 경고 | 컴파일 시점에 검증할 수 없는 그래프 |
| `KOIN-S001` | 오류 | `create(::<Type>)`이 람다의 유일한 명령이 아님 |
| `KOIN-P001` | 경고 | `@PropertyValue` 기본값 누락 |

## 검사의 한계

> 원문: https://insert-koin.io/docs/reference/koin-compiler/compile-safety

- 동적 모듈 목록: `modules(if (debug) a else b)`, `modules(*list)`, 런타임에 만든 목록은 따라갈 수 없다. `KOIN-W003`을 보고하고 그 진입점의 전체 그래프 검사를 건너뛰므로, 검사를 유지하려면 모듈을 직접 넘긴다.
- 직접 쓴 람다와 순환: `single { A(get()) }` 람다는 순환 검사의 간선을 만들지 않으므로, 직접 쓴 람다를 거치는 순환은 감지되지 않는다. 순환이 중요한 곳에는 `single<T>()`, `singleOf(::T)`, `create(::T)`를 쓴다.
- 런타임 적재 모듈: `startKoin` 뒤에 `loadKoinModules(...)`로 적재한 모듈은 플러그인이 조립하는 그래프에 들어가지 않는다. 그런 모듈에서만 오는 타입은 `@Provided`로 표시해야 하고, 플러그인은 그 모듈을 `KOIN-W001`로 보고한다. 이 경고는 `allWarningsAsErrors`일 때만 빌드를 실패시키므로 무시해도 된다.
- 제네릭 타입: Koin은 타입 소거된 클래스로 정의를 해석하므로 타입 인자는 조회 키가 아니다. `single<Box<A>>()`와 `single<Box<B>>()`는 같은 정의라서 두 번째가 첫 번째를 덮어쓴다. 여러 인스턴스를 두려면 타입 인자에서 만든 타입 한정자(`named<T>()`)를 준다.
- 증분 빌드: 전체 그래프 검사는 진입점이 있는 집계 모듈을 컴파일할 때 실행된다. 증분 컴파일이 `module { }` 람다 본문의 변경 같은 것을 놓치고 이 모듈을 건너뛸 수 있으므로, 플러그인은 진입점을 감지한 모듈에서 `strictSafety`를 켜 매 빌드마다 검사를 다시 실행한다.

컴파일 타임 안전성이 켜져 있으면 빌드가 컴파일할 때마다 `verify()`와 `checkModules()` 테스트가 하던 검사를 수행한다. 플러그인이 완전히 검사하는 그래프라면 그런 테스트를 지워도 된다. 다만 검증할 수 없다고 보고된 그래프(`KOIN-W003`)나 런타임 적재 모듈을 쓰는 그래프에는 테스트를 남겨 둔다(06장).
