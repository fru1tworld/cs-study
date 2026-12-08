# 01. Koin 소개와 설치

- 기준 문서: Koin 4.2 공식 문서(안정 버전 4.2.2, Koin Compiler Plugin 1.2.1). 확인일: 2026-12-08.
- 수록 범위: Koin의 동작 방식과 선언 스타일, Gradle 의존성과 BOM, Koin Compiler Plugin 설치를 선별 번역했다. Android·Compose 전용 의존성은 제외했다. 전체 문서의 완역은 아니다.
- 원저작자: Kotzilla 및 Koin 오픈소스 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0
- 원문의 라이선스 안내: https://github.com/InsertKoinIO/koin/blob/main/LICENSE (문서 원본은 같은 레포의 `docs/` 폴더에 있다)

## 수록한 공식 문서

- https://insert-koin.io/docs/intro/what-is-koin
- https://insert-koin.io/docs/setup/gradle
- https://insert-koin.io/docs/setup/compiler-plugin

## Koin의 동작 방식

> 원문: https://insert-koin.io/docs/intro/what-is-koin

Koin은 Kotlin용 의존성 주입 프레임워크다. 클래스를 모듈에 기술하고, Koin을 한 번 시작한 뒤, 필요한 곳에서 인스턴스를 요청하는 흐름으로 사용한다.

```kotlin
class ApiService
class UserRepository(private val api: ApiService)

val appModule = module {
    single<ApiService>()
    single<UserRepository>()
}

fun main() {
    startKoin {
        modules(appModule)
    }
}
```

이 흐름은 두 부분이 함께 만든다.

- 런타임 컨테이너: `startKoin`은 모듈을 컨테이너에 적재한다. 각 정의(definition)는 한 타입을 만드는 Kotlin 함수다. 누군가 `UserRepository`를 요청하면 Koin은 그 함수를 실행하고, 생성자 파라미터를 컨테이너에서 해석한 뒤, 정의 종류(`single`, `factory`, `scoped`)에 따라 인스턴스를 보관하거나 버린다. Koin은 리플렉션으로 객체를 만들지 않는다.
- 컴파일 타임 검사(선택): Koin Compiler Plugin은 Kotlin 컴파일러 플러그인이다. 생성자를 읽어 연결 코드를 생성하고, 조립된 그래프의 모든 의존성이 선언되었는지 빌드 시점에 검사한다. 정의가 빠져 있으면 실행 중 크래시 대신 빌드 오류가 된다.

### 런타임 모델의 이점과 비용

그래프가 런타임 컨테이너에 있으므로 앱이 실행되는 동안 그래프를 바꿀 수 있다.

- 동적 모듈: 시작 후 `loadKoinModules()`와 `unloadKoinModules()`로 모듈을 적재하거나 내릴 수 있다. 기능 플래그나 필요 시점에 켜는 기능에 쓴다.
- 지연 모듈: 그래프 일부를 백그라운드에서 적재해 시작 작업을 줄인다.
- 런타임에 만드는 스코프: 세션, 화면, 요청 단위로 스코프를 열고 닫는다.
- 생성된 소스가 없다: 커밋할 생성 파일도, Kotlin Multiplatform 타깃별 설정도 없다.

같은 모델에는 알아 둘 비용도 있다.

- 시작 작업: Koin이 시작할 때 모듈을 등록하고, 모든 조회는 컨테이너를 거친다. 대부분의 앱에서는 작지만, 즉시 생성 정의(`createdAtStart`)는 Koin을 시작한 스레드에서 실행된다.
- 플러그인 없이 쓸 때의 런타임 오류: Constructor DSL이나 Classic DSL을 플러그인 없이 쓰면 누락된 정의는 코드가 실행될 때에야 드러난다. 단위 테스트의 `verify()`로 잡거나, Compiler Plugin으로 빌드 시점에 잡을 수 있다.
- 컴파일 타임 검사의 한계: 플러그인은 `startKoin` 같은 Koin 진입점에서 조립된 그래프를 검증한다. 나중에 `loadKoinModules()`로 적재하는 모듈은 빌드 시점에 증명할 수 없고, 진입점이 없는 라이브러리 모듈은 앱이 조립할 때에야 검사된다.
- Kotlin 버전 결합: Compiler Plugin은 컴파일러 내부에 의존하므로, 플러그인 릴리스마다 검증된 Kotlin 버전 목록이 있다.

### 생성자 주입과 서비스 로케이터

클래스는 생성자로 의존성을 받는다. Koin이 직접 인스턴스를 꺼내 주는 곳은 객체를 Koin이 만들 수 없는 진입점뿐이다. 의존성이 시그니처에 드러나므로 `UserRepository` 같은 클래스는 Koin 없이 테스트할 수 있다. `by inject()`, `by viewModel()`, `koinInject()` 같은 조회 함수는 `Activity`, 루트 Composable, `main()`, Ktor 라우트, 테스트 같은 진입점에서 쓴다.

## 선언 스타일

> 원문: https://insert-koin.io/docs/intro/what-is-koin

| 스타일 | 예 | 필요한 것 |
| --- | --- | --- |
| Compiler Plugin DSL | `single<UserRepository>()` | Koin Compiler Plugin |
| 어노테이션 | `@Singleton class UserRepository(...)` | Koin Compiler Plugin, `koin-annotations` |
| Constructor DSL | `singleOf(::UserRepository)` | 추가 요소 없음(플러그인을 쓰면 컴파일 타임 검사가 붙는다) |
| Classic DSL | `single { UserRepository(get()) }` | 추가 요소 없음(플러그인을 쓰면 컴파일 타임 검사가 붙는다) |

어노테이션이 한 스타일이고, Compiler Plugin DSL·Constructor DSL·Classic DSL은 다른 스타일인 Koin DSL의 세 가지 형태다. 어느 쪽이든 같은 컨테이너에 같은 정의를 만든다. 원문은 프로젝트마다 스타일 하나를 고르라고 권한다.

`koin-annotations` 라이브러리(`@Singleton`, `@Factory`, `@KoinViewModel`, `@Module`, `@ComponentScan`)는 Koin 본 프로젝트에 속하며 레포, 버전, BOM을 공유한다. 폐기 예정(deprecated)이 아니다. 폐기 예정인 것은 이 어노테이션을 읽던 KSP 프로세서 `koin-ksp-compiler`이고, Koin Compiler Plugin이 같은 어노테이션을 그대로 처리하며 이를 대체한다.

Koin은 Kotlin Multiplatform 라이브러리이며, Ktor 서버용 주 아티팩트는 `koin-ktor`다. Koin은 Apache 2.0 라이선스의 오픈소스이고, 다음으로 구성된다.

- Koin 라이브러리: core, Android, Compose, Ktor, test, annotations. 모두 하나의 버전으로 릴리스한다. 소스는 InsertKoinIO/koin이다.
- Koin Compiler Plugin: Kotlin 컴파일러 플러그인과 Gradle 플러그인. 버전이 따로 있다. 소스는 InsertKoinIO/koin-compiler-plugin이다.
- Koin IDE Plugin: Android Studio와 IntelliJ IDEA에서 탐색과 검사를 제공한다.
- 샘플: 튜토리얼마다 실행 가능한 앱이 InsertKoinIO/koin-getting-started에 있다.

## 버전과 BOM

> 원문: https://insert-koin.io/docs/setup/gradle

`koin-annotations`를 포함한 모든 Koin 라이브러리는 하나의 버전을 공유한다. 확인일 기준 안정 버전은 4.2.2다. 모든 아티팩트는 Maven Central의 `io.insert-koin` 그룹에 있다.

Koin BOM(bill of materials)은 모든 Koin 라이브러리를 같은 버전으로 고정한다. BOM 버전을 한 번만 선언하고 라이브러리는 버전 없이 추가하므로, BOM을 올리면 모든 Koin 라이브러리가 함께 움직인다.

`gradle/libs.versions.toml` 예시는 다음과 같다. 원문의 목록에서 Android·Compose 항목을 생략했다.

```toml
[versions]
koin = "4.2.2"

[libraries]
koin-bom = { module = "io.insert-koin:koin-bom", version.ref = "koin" }
koin-core = { module = "io.insert-koin:koin-core" }
koin-ktor = { module = "io.insert-koin:koin-ktor" }
koin-logger-slf4j = { module = "io.insert-koin:koin-logger-slf4j" }
koin-annotations = { module = "io.insert-koin:koin-annotations" }
koin-test = { module = "io.insert-koin:koin-test" }
koin-test-junit4 = { module = "io.insert-koin:koin-test-junit4" }
```

버전 카탈로그 없이 쓸 때는 BOM을 `platform()`으로 선언한다. 원문 예시는 Android 아티팩트를 쓰지만 형태는 같다.

```kotlin
dependencies {
    implementation(platform("io.insert-koin:koin-bom:4.2.2"))
    implementation("io.insert-koin:koin-android")
    testImplementation("io.insert-koin:koin-test-junit4")
}
```

특정 의존성에 버전을 직접 적으면 그 의존성에 한해 BOM을 덮어쓴다. 한 라이브러리에만 새 릴리스의 수정이 필요한 경우가 아니라면 피한다.

BOM 없이 라이브러리마다 버전을 붙여도 된다. Koin 샘플이 이 방식을 쓰며, Kotlin Multiplatform 소스셋에서도 똑같이 동작한다. 다만 모든 Koin 라이브러리에 하나의 `koin` 버전을 유지해야 한다. 버전을 섞어 쓰는 것은 지원하지 않는다.

```toml
[versions]
koin = "4.2.2"

[libraries]
koin-core = { module = "io.insert-koin:koin-core", version.ref = "koin" }
koin-android = { module = "io.insert-koin:koin-android", version.ref = "koin" }
```

## 플랫폼별 의존성: Kotlin/JVM, Ktor, 테스트

> 원문: https://insert-koin.io/docs/setup/gradle

Kotlin/JVM 애플리케이션은 `koin-core`만 있으면 된다. 이후 `main`에서 Koin을 시작한다.

```kotlin
dependencies {
    implementation(platform(libs.koin.bom))
    implementation(libs.koin.core)
}
```

Ktor 서버는 `koin-ktor`와, SLF4J로 로그를 보내려면 `koin-logger-slf4j`를 추가한다. Ktor 애플리케이션에 Koin 플러그인을 설치하는 방법은 05장에서 다룬다.

```kotlin
dependencies {
    implementation(platform(libs.koin.bom))
    implementation(libs.koin.ktor)
    implementation(libs.koin.logger.slf4j)
}
```

테스트에는 `koin-test`와 JUnit 버전에 맞는 아티팩트를 추가한다.

```kotlin
dependencies {
    testImplementation(libs.koin.test)
    testImplementation(libs.koin.test.junit4) // or koin-test-junit5
}
```

원문의 전체 아티팩트 표에서 서버 개발에 관련된 항목만 옮기면 다음과 같다.

| 아티팩트 | 플랫폼 | 설명 |
| --- | --- | --- |
| `koin-bom` | 전체 | 아래 모든 아티팩트의 BOM |
| `koin-core` | 전체 | 컨테이너, DSL, 스코프, Compiler Plugin DSL |
| `koin-core-coroutines` | 전체 | 지연 모듈과 백그라운드 적재 |
| `koin-annotations` | 전체 | Compiler Plugin용 어노테이션(`@Singleton`, `@Module`, `@Named` 등) |
| `koin-ktor` | JVM, JS, Wasm, iOS, macOS(Ktor 서버 타깃) | Ktor 서버 플러그인 |
| `koin-logger-slf4j` | JVM | SLF4J 로거 |
| `koin-test` | 전체 | 테스트 API: `KoinTest`, `verify()` |
| `koin-test-coroutines` | JVM | 지연 모듈 검증 |
| `koin-test-junit4` | JVM | JUnit 4 rule |
| `koin-test-junit5` | JVM | JUnit 5 extension |

Koin Compiler Plugin은 라이브러리가 아니라 Gradle 플러그인이므로 버전이 따로 있다.

## Compiler Plugin 설치

> 원문: https://insert-koin.io/docs/setup/compiler-plugin

Koin Compiler Plugin은 Compiler Plugin DSL과 어노테이션을 처리하는 Kotlin 컴파일러 플러그인이다. 요구 사항은 다음과 같다.

- Kotlin 2.3.20 이상(K2 컴파일러)
- Koin 4.2.0 이상
- Gradle 8 이상

플러그인은 Koin과 별개의 버전을 가진다. `koin-annotations`는 Koin 버전을 따른다. 먼저 버전 카탈로그에 플러그인을 선언한다.

```toml
[versions]
koin = "4.2.2"
koin-plugin = "1.2.1"

[libraries]
koin-core = { module = "io.insert-koin:koin-core", version.ref = "koin" }
koin-annotations = { module = "io.insert-koin:koin-annotations", version.ref = "koin" }

[plugins]
koin-compiler = { id = "io.insert-koin.compiler.plugin", version.ref = "koin-plugin" }
```

BOM을 쓴다면 라이브러리의 `version.ref`를 지운다. 플러그인은 BOM에 포함되지 않으므로 자기 버전을 유지한다. 플러그인은 Maven Central과 Gradle Plugin Portal에 배포되므로 `settings.gradle.kts`에 두 저장소를 둔다.

```kotlin
pluginManagement {
    repositories {
        mavenCentral()
        gradlePluginPortal()
    }
}
```

그리고 Koin 정의를 선언하는 모든 Gradle 모듈의 `build.gradle.kts`에 플러그인을 적용한다.

```kotlin
plugins {
    alias(libs.plugins.koin.compiler)
}

dependencies {
    implementation(libs.koin.core)          // or koin-android, koin-ktor, ...
    implementation(libs.koin.annotations)   // for annotations, and for @Named or @InjectedParam in DSL style
}
```

Compiler Plugin DSL(`single<T>()`, `factory<T>()`, `viewModel<T>()`)은 Koin 라이브러리의 `org.koin.plugin.module.dsl` 패키지에 들어 있다. `koin-annotations`는 어노테이션을 쓸 때만 필요한데, DSL 스타일에서 `@Named` 같은 파라미터 어노테이션을 쓰는 경우도 여기에 해당한다.

플러그인이 동작하는지 확인하려면 한 번 빌드할 때만 로그를 켠다. 빌드 출력에 플러그인이 감지한 정의가 나열된다.

```kotlin
koinCompiler {
    userLogs = true
}
```

멀티 모듈 프로젝트에서는 앱 모듈뿐 아니라 정의를 선언하는 모든 Gradle 모듈에 플러그인을 적용한다. 플러그인으로 컴파일된 모듈은 자기 정의에 대한 메타데이터를 담고, 앱 모듈은 이를 읽어 `startKoin`에서 전체 그래프를 검사한다. 플러그인이 없는 라이브러리 모듈은 이 검사에서 보이지 않는다.

`koinCompiler` 블록의 기본값은 대부분의 프로젝트에 맞다.

```kotlin
koinCompiler {
    compileSafety = true      // validate the graph at build time
    skipDefaultValues = true  // use Kotlin default values instead of injecting
    userLogs = false          // log detected definitions
}
```

플러그인 릴리스마다 검증된 Kotlin 버전은 다음과 같다. 목록에 없는 Kotlin 버전에서는 경고를 출력하고 빌드를 계속한다. Kotlin 2.4.20에서 플러그인 1.2.0은 IR 생성 중 `NoSuchMethodError`로 실패하므로 1.2.1 이상을 쓴다.

| Kotlin | Koin Compiler Plugin |
| --- | --- |
| 2.3.20, 2.4.0, 2.4.10 | 1.2.0+ |
| 2.4.20 | 1.2.1+ |

### 설치 문제 해결

- 플러그인을 찾지 못함: `settings.gradle.kts`의 `pluginManagement.repositories`에 `mavenCentral()`과 `gradlePluginPortal()`이 있는지 확인한다.
- 런타임의 `NotImplementedError`: `single<T>()`, `factory<T>()`, `create(::T)`는 플러그인이 바꿔 끼우는 자리표시자다. 이 코드가 든 Gradle 모듈에 플러그인이 적용되지 않으면 컴파일은 되지만 모듈을 만들 때 `NotImplementedError`를 던진다.
- 잘못된 import: Compiler Plugin DSL과 Constructor DSL에는 이름이 같은 함수가 다른 패키지에 있다.

```kotlin
// Compiler Plugin DSL
import org.koin.plugin.module.dsl.*

// Constructor DSL: singleOf, factoryOf, viewModelOf
import org.koin.core.module.dsl.*

// both
import org.koin.dsl.module
```

- 리팩터링 후의 오래된 결과: 다른 Kotlin IR 플러그인처럼 증분 컴파일에서 결과가 갱신되지 않을 수 있다. 어노테이션을 바꾸거나(`@Singleton`을 `@Factory`로, `@Named` 추가·제거), `@ComponentScan` 대상 패키지 사이로 클래스를 옮기거나, `includes`나 `@Configuration` 라벨을 바꾼 뒤 이상한 오류가 나면 `./gradlew clean build`로 클린 빌드를 한다.

### Compiler Plugin으로 옮기기

Constructor DSL이나 Classic DSL을 쓰던 프로젝트는 플러그인만 적용해도 기존 `singleOf(::T)` 정의와 `get()` 호출이 바뀌지 않은 채 빌드 시점에 검사된다. 이후 모듈 단위로 `single<T>()`로 바꿔 나갈 수 있다. KSP 프로세서를 쓰던 프로젝트는 KSP와 `koin-ksp-compiler`를 제거하고 플러그인을 적용한 뒤, 생성된 `.module` 확장을 `startKoin<MyApp>()`으로 바꾼다. 어노테이션은 그대로 둔다. 자세한 내용은 07장에서 다룬다.

## 문서 구성

| 파일 | 내용 |
| --- | --- |
| 01 | 소개, 선언 스타일, Gradle·BOM, Compiler Plugin 설치 |
| 02 | 정의(single, factory, bind), 정의 옵션, 모듈 구성과 includes |
| 03 | 한정자(named, qualifier), 주입 파라미터, get·inject, KoinComponent |
| 04 | startKoin·KoinApplication, 프로퍼티, 로깅, 격리 컨텍스트, 스코프 |
| 05 | Ktor 연동: install(Koin), 라우트 주입, 요청 스코프, KoinIsolated, DI 브리지 |
| 06 | 테스트: KoinTest, JUnit rule, 모킹, verify, Ktor 테스트 |
| 07 | Koin Annotations, KSP 프로세서, 컴파일 타임 안전성 |
