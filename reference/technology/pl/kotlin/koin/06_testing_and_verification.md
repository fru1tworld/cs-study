# 06. 테스트와 설정 검증

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2). 확인일: 2026-12-08.
- 수록 범위: `KoinTest`, 테스트별 시작과 정지, JUnit 4 `KoinTestRule`, JUnit 5 `KoinTestExtension`, 정의 오버라이드, `declareMock`·`declare`, `verify()`와 폐기 예정인 `checkModules()`, Ktor `testApplication` 테스트를 선별 번역했다. Android 계측 테스트와 Compose 테스트는 제외했다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://insert-koin.io/docs/reference/koin-test/testing
- https://insert-koin.io/docs/reference/koin-test/verify
- https://insert-koin.io/docs/reference/koin-ktor/ktor-testing

## KoinTest

> 원문: https://insert-koin.io/docs/reference/koin-test/testing

테스트 의존성으로 `koin-test`와 JUnit 버전에 맞는 아티팩트를 추가한다. `koin-test`는 모킹 라이브러리에 의존하지 않으므로 Mockito, MockK 등을 골라 연결한다.

```kotlin
dependencies {
    testImplementation("io.insert-koin:koin-test")
    // pick one
    testImplementation("io.insert-koin:koin-test-junit4")
    testImplementation("io.insert-koin:koin-test-junit5")
}
```

테스트 클래스가 `KoinTest`를 구현하면 KoinComponent가 되어 테스트 안에서 `get()`과 `by inject()`를 바로 쓸 수 있다. `KoinTest`는 `startKoin`이 만든 전역 Koin 컨텍스트와 함께 동작한다.

```kotlin
import org.koin.test.KoinTest
import org.koin.test.get
import org.koin.test.inject

class UserServiceTest : KoinTest {

    // resolved on first access
    private val userService: UserService by inject()

    @Test
    fun `finds a known user`() {
        startKoin { modules(appModule) }

        val repository = get<UserRepository>()

        assertNotNull(userService.findUser("alice"))
        assertSame(repository, userService.repository)

        stopKoin()
    }
}
```

## 테스트마다 시작하고 멈추기

> 원문: https://insert-koin.io/docs/reference/koin-test/testing

테스트마다 자기 컨테이너를 시작하고 끝에서 멈춰야 한다. 컨테이너가 남아 있으면 다음 `startKoin`이 `KoinApplicationAlreadyStartedException`으로 실패하고, 인스턴스가 테스트 사이로 샌다.

`@Before`에서 `startKoin { modules(appModule) }`을, `@After`에서 `stopKoin()`을 호출하는 것이 기본 형태다. 어노테이션 스타일에서는 `@Before`에서 앱의 `@KoinApplication` 클래스를 `startKoin<MyApp>()`으로 시작한다(`import org.koin.plugin.module.dsl.startKoin`). 일부 모듈만 적재하려면 평범한 `startKoin { }` 안에서 `module<DataModule>()`이나 `modules(DataModule::class, CacheModule::class)`를 쓴다. `@After`를 쓰지 않으려면 `AutoCloseKoinTest`를 상속하거나 `ClosingKoinTest`를 구현한다. 둘 다 테스트마다 `stopKoin()`을 호출하며, JUnit 5 버전은 `org.koin.test.junit5`에 있다. 아래의 JUnit rule과 extension은 시작과 정지를 대신해 주는 더 짧은 방법이다.

## JUnit 4 KoinTestRule과 JUnit 5 KoinTestExtension

> 원문: https://insert-koin.io/docs/reference/koin-test/testing

`koin-test-junit4`의 `KoinTestRule`은 테스트 전에 Koin을 시작하고 뒤에 멈춘다. 람다는 일반적인 `KoinApplication` 선언이므로 `startKoin { }`에 쓰는 모든 것을 쓸 수 있다. 테스트 시작 시 실행 중인 컨테이너가 있으면 먼저 닫고, 시작한 인스턴스는 `koinTestRule.koin`으로 얻는다.

```kotlin
import org.koin.test.KoinTestRule

class UserServiceTest : KoinTest {

    @get:Rule
    val koinTestRule = KoinTestRule.create {
        printLogger()
        modules(appModule)
    }

    private val userService: UserService by inject()

    @Test
    fun `finds a known user`() {
        assertNotNull(userService.findUser("alice"))
    }
}
```

어노테이션 스타일에서는 rule 안에서 `withConfiguration<MyApp>()`으로 앱을 적재한다.

```kotlin
import org.koin.plugin.module.dsl.withConfiguration

@get:Rule
val koinTestRule = KoinTestRule.create {
    withConfiguration<MyApp>()
}
```

`koin-test-junit5`의 `KoinTestExtension`은 JUnit 5에서 같은 일을 한다. `@JvmField`와 `@RegisterExtension`으로 등록한다.

```kotlin
import org.koin.test.junit5.KoinTestExtension

class UserServiceTest : KoinTest {

    @JvmField
    @RegisterExtension
    val koinTestExtension = KoinTestExtension.create {
        modules(appModule)
    }

    private val userService: UserService by inject()

    @Test
    fun `finds a known user`() {
        assertNotNull(userService.findUser("alice"))
    }
}
```

extension은 `fun test(koin: Koin)`처럼 선언한 테스트 함수에 `Koin` 인스턴스를 파라미터로 넘겨줄 수도 있다.

## 정의 오버라이드와 모킹

> 원문: https://insert-koin.io/docs/reference/koin-test/testing

운영 정의를 바꾸려면 운영 모듈 뒤에 테스트 모듈을 적재한다. 마지막에 적재된 모듈이 이긴다. `single<ApiService> { FakeApiService() }` 같은 람다 정의는 모든 스타일에서 동작하므로, 앱이 Compiler Plugin DSL이나 어노테이션을 쓰더라도 테스트 모듈은 이렇게 쓸 수 있다. 앱이 `allowOverride(false)`로 시작한다면 테스트 정의마다 `.override()`를 붙인다.

```kotlin
val testModule = module {
    single<ApiService> { FakeApiService() }
}

@get:Rule
val koinTestRule = KoinTestRule.create {
    modules(appModule, testModule)
}
```

`declareMock<T>()`는 `T`의 목을 만들어 실행 중인 컨테이너에 기존 정의 대신 등록하고 반환한다. `T`에 의존하는 정의는 모두 목을 받는다. Koin은 목을 직접 만들지 않으므로 먼저 목 제공자를 등록한다.

```kotlin
// JUnit 4, MockK
@get:Rule
val mockProvider = MockProviderRule.create { clazz ->
    mockkClass(clazz)
}

// JUnit 5
@JvmField
@RegisterExtension
val mockProvider = MockProviderExtension.create { clazz ->
    mockkClass(clazz)
}
```

그다음 테스트에서 목을 선언하고, 필요하면 스터빙 블록을 넘긴다.

```kotlin
import org.koin.test.mock.declareMock

class UserServiceTest : KoinTest {

    @get:Rule
    val koinTestRule = KoinTestRule.create {
        modules(appModule)
    }

    @get:Rule
    val mockProvider = MockProviderRule.create { clazz -> mockkClass(clazz) }

    private val userService: UserService by inject()

    @Test
    fun `returns the user from the repository`() {
        val repository = declareMock<UserRepository> {
            every { findUser("alice") } returns User("alice")
        }

        assertEquals("alice", userService.findUser("alice")?.name)
        verify { repository.findUser("alice") }
    }
}
```

`declareMock`은 정의와 같은 옵션을 받는다. `qualifier`로 한정된 정의를 바꾸고(`declareMock<Database>(named("local"))`), `secondaryTypes`로 목을 다른 타입에도 바인딩한다. 목은 루트 스코프의 단일 인스턴스로 보관되며, 스코프 안의 정의를 모킹하려면 그 스코프에서 `scope.declareMock<CartState>()`을 호출한다. 목은 그것을 쓰는 클래스가 처음 해석되기 전에 선언해야 한다. 이미 만들어진 `single`은 받은 의존성을 그대로 유지한다.

목 대신 실제 인스턴스나 손으로 만든 인스턴스가 필요하면 `declare<Clock> { FixedClock(...) }`처럼 `declare`(`org.koin.test.mock.declare`)로 실행 중인 컨테이너에 등록한다. `declare`는 그 타입의 기존 정의를 덮어쓰고, `qualifier`를 받고, 선언한 인스턴스를 반환한다. 전역 컨텍스트를 쓰므로 Koin이 시작된 뒤에 호출한다.

`startKoin`, `KoinTestRule`, `KoinTestExtension`은 모두 하나뿐인 전역 컨텍스트를 쓴다. 그래서 Koin을 시작하는 테스트는 같은 JVM에서 병렬로 실행할 수 없다. 병렬 테스트에는 격리 컨텍스트를 쓴다. 테스트 모듈, `declareMock`, `declare`로 바꾼 정의는 Koin이 멈출 때에야 원래대로 돌아간다.

## verify()

> 원문: https://insert-koin.io/docs/reference/koin-test/verify

Koin Compiler Plugin은 누락된 정의, 한정자 불일치, 스코프 오류, `get()`·`inject()` 호출 지점을 포함해 의존성 그래프 전체를 빌드 시점에 검사한다. 플러그인이 프로젝트를 모두 다룬다면 `verify()` 테스트는 더할 것이 없으므로 지워도 된다. 다음 경우에는 여전히 `verify()`가 필요하다.

- Compiler Plugin 없음: Constructor DSL이나 Classic DSL을 플러그인 없이 쓰는 프로젝트.
- 빌드 시점에 알 수 없는 그래프: 플러그인은 `if`/`when`이나 vararg로 만든 모듈 목록을 해석하지 못한다. 이때 `KOIN-W003`을 보고하고 그 진입점의 검사를 건너뛴다.
- 라이브러리 모듈: 자기 `startKoin`이나 `@KoinApplication`이 없는 라이브러리·기능 모듈은 앱이 조립하기 전까지 누락 검사를 받지 않는다. 라이브러리 안의 `verify()` 테스트로 따로 검사할 수 있다.
- 지연 모듈: 그래프 일부를 지연 모듈로 적재하면서 전체 구성을 테스트 하나로 검사하고 싶을 때.

`verify()`는 `koin-test`의 JVM 전용 `Module` 확장이다. 각 정의 클래스의 생성자를 읽어, 모든 파라미터 타입에 대한 정의가 그 모듈이나 포함된 모듈에 있는지 검사한다. 정의를 실행하지 않으며 목도 필요 없다.

```kotlin
import org.koin.test.verify.verify

class AppModuleCheck {

    @Test
    fun checkKoinModule() {
        appModule.verify()
    }
}
```

누락된 의존성이 있으면 `MissingKoinDefinitionException`을 던지고 수정 제안을 출력한다. 두 생성자 사이에 순환 의존이 있으면 `CircularInjectionException`을 던진다. `includes()`로 연결되지 않은 여러 모듈은 `listOf(dataModule, uiModule).verifyAll()`로 검사한다.

생성자 파라미터는 다음 가운데 하나에 해당하면 통과한다.

- 그 타입의 정의가 모듈 트리에 있다.
- 기본값이 있다(정의가 없으면 경고).
- 선언된 `T`를 감싼 `Lazy<T>`나 `List<T>`다.
- `extraTypes`나 기본 타입(`String`, `Int`, `Long`, `Double`)에 있다.
- `@InjectedParam`·`@Provided`가 붙었거나 `injections`로 선언되었다.

`verify()`는 생성자만 읽으므로 한정자, 프로퍼티, 정의 람다 안의 `get()` 호출은 검사하지 않는다.

프레임워크 객체처럼 모듈에 선언하지 않는 타입은 `appModule.verify(extraTypes = listOf(HttpClientEngine::class, Clock::class))`처럼 `extraTypes`에 넣는다.

`parametersOf()`로 넘기는 파라미터는 정의가 없으므로 누락으로 보고된다. `injections`로 선언하거나, 생성자 파라미터에 `@InjectedParam`을 붙인다. `@Provided`는 Koin 모듈 밖에서 공급되는 타입을 표시한다.

```kotlin
class UserPresenter(val userId: String, val repository: UserRepository)

val presenterModule = module {
    factory { (userId: String) -> UserPresenter(userId, get()) }
}

@Test
fun checkKoinModule() {
    presenterModule.verify(
        injections = injectedParameters(
            definition<UserPresenter>(String::class)
        )
    )
}
```

`checkModules()`, `checkKoinModules()`와 그 DSL은 폐기 예정이다. `verify()`와 달리 `checkModules()`는 모듈을 시작해 모든 정의를 실제로 만들기 때문에 런타임에 해석되는 모든 것에 값이 필요하다. `verify()`로 옮길 때는 프레임워크 타입에 대한 `withInstance`를 지우고(`extraTypes` 사용), `withParameter`를 `injections`나 `@InjectedParam`으로 바꾼다.

## Ktor 테스트

> 원문: https://insert-koin.io/docs/reference/koin-ktor/ktor-testing

Ktor 테스트에는 `io.ktor:ktor-server-test-host`, `koin-test`, `koin-test-junit4`(또는 `koin-test-junit5`)를 추가한다. `install(Koin)`은 `testApplication` 안에서도 운영과 똑같이 동작한다. 테스트 모듈과 함께 설치하고 라우트를 붙인다.

```kotlin
class UserRoutesTest {

    @Test
    fun `returns a user`() = testApplication {
        application {
            install(Koin) {
                modules(appModule, testModule)
            }
            configureRouting()
        }

        val response = client.get("/users/1")
        assertEquals(HttpStatusCode.OK, response.status)
    }
}
```

```kotlin
val testModule = module {
    single<UserRepository> { InMemoryUserRepository(User("1", "Alice")) }
}
```

테스트 모듈이 마지막에 적재되므로 그 `UserRepository`가 운영 정의를 대신한다. 어노테이션 스타일이라면 `install(Koin)` 안에서 `withConfiguration<MyApp>()` 뒤에 `modules(testModule)`을 쓴다. `testApplication`이 끝나면 Ktor가 애플리케이션을 멈추고 Koin 플러그인이 컨테이너를 닫는다.

운영 `Application.module()`이 이미 Koin을 설치한다면 테스트에서 그 함수를 호출하고 `koinModules()`로 오버라이드를 더한다. Ktor 플러그인은 한 번만 설치할 수 있으므로 테스트에서 `install(Koin)`을 다시 호출하면 실패한다. 다만 `koinModules()`는 `install(Koin)` 이후에 적재되므로, 설치 시점에 만들어진 정의(`createdAtStart` 등)는 운영 의존성을 그대로 유지한다.

```kotlin
// production
fun Application.module() {
    install(Koin) {
        modules(appModule)
    }
    configureRouting()
}

// test
@Test
fun `returns a user`() = testApplication {
    application {
        module()
        koinModules(testModule)
    }

    assertEquals(HttpStatusCode.OK, client.get("/users/1").status)
}
```

`install(Koin)`은 전역 컨텍스트에서 Koin을 시작하고, 이미 실행 중인 컨테이너가 있으면 먼저 멈춘다. 테스트가 순서대로 실행되면 문제없지만, 동시에 실행되는 두 테스트는 전역 컨텍스트를 공유하며 서로를 깨뜨린다. 테스트가 애플리케이션 종료 전에 실패해도 Koin을 멈추려면 `AutoCloseKoinTest`를 상속한다. 병렬 테스트에는 `testApplication`의 `application { }`에서 `install(Koin)` 대신 `install(KoinIsolated)`를 설치해 애플리케이션마다 전역 컨텍스트 밖의 자기 컨테이너를 쓰게 한다. 이때 의존성은 Ktor 확장(`inject()`, `get()`, `call.scope`)으로 해석해야 하며, `KoinComponent`나 `GlobalContext.get()`은 격리 컨테이너를 보지 못한다.

목은 테스트 모듈에 넣는다. `declareMock`은 전역 컨텍스트를 쓰므로 `install(Koin)`과는 동작하지만 `KoinIsolated`와는 동작하지 않는다.

```kotlin
@Test
fun `returns 404 for an unknown user`() = testApplication {
    val repository = mockk<UserRepository> {
        every { findById(any()) } returns null
    }

    application {
        install(Koin) {
            modules(appModule, module { single { repository } })
        }
        configureRouting()
    }

    assertEquals(HttpStatusCode.NotFound, client.get("/users/999").status)
    verify { repository.findById("999") }
}
```

`requestScope { }`에 선언한 정의는 요청을 통해 테스트한다. `call.scope`는 호출을 처리하는 동안에만 존재하므로 라우트 밖에서 요청 스코프 정의를 해석하면 실패한다. Ktor DI 브리지를 켰다면 운영과 같은 방식으로 테스트 애플리케이션의 `dependencies { }`에서 테스트 값을 제공한다. 서버를 띄우지 않고 설정만 검사하려면 `verify()`를 쓰되, 요청 스코프의 `ApplicationCall`처럼 Ktor가 런타임에 제공하는 타입은 `extraTypes`에 넣는다.
