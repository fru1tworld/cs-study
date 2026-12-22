# Ktor 라우팅, 요청과 응답

## 05. 라우팅 (Routing)

> 출처: https://ktor.io/docs/server-routing.html

### Routing 플러그인

Ktor의 라우팅은 요청을 처리할 핸들러를 선택하는 플러그인이다(`"Routing is a Plugin"`). 별도로 `install`을 호출하지 않아도 `routing { ... }` DSL을 사용하면 자동으로 설치된다.

```kotlin
fun Application.module() {
    routing {
        get("/hello") { call.respondText("Hello") }
    }
}
```

- 라우트 한 개를 정의하려면 세 가지가 필요함

- 1\. HTTP 동사: `get`, `post`, `put`, `patch`, `delete`, `head`, `options`
- 2\. 경로 패턴: `"/users/{id}"`
- 3\. 핸들러 람다: `ApplicationCall` 컨텍스트에서 응답 작성

### 경로 패턴

- `/hello`: 정확히 `/hello`에 매칭, 추출 방법 없음
- `/user/{login}`: 한 세그먼트(필수)에 매칭 → `call.parameters["login"]`으로 추출
- `/user/{login?}`: 선택적 매칭, 경로 끝에서만 사용 가능 → `call.parameters["login"]`으로 추출
- `/user/*`: 임의의 한 세그먼트(와일드카드)에 매칭, 추출 방법 없음
- `/user/{...}`: 남은 경로 전체(tailcard)에 매칭 → `call.parameters.getAll("...")`으로 추출
- `Regex(".+/hello")`: 정규식 매칭, 명명 그룹 사용 가능

```kotlin
get("/users/{id}") {
    val id = call.parameters["id"]   // 필수 파라미터
    call.respondText("user $id")
}

get("/files/{path...}") {
    val segments = call.parameters.getAll("path") ?: emptyList()
    call.respondText(segments.joinToString("/"))
}
```

### 트레일링 슬래시

- Ktor는 기본적으로 `/foo`와 `/foo/`를 다른 라우트로 취급함 → 합치려면 `IgnoreTrailingSlash` 플러그인을 설치함

```kotlin
install(IgnoreTrailingSlash)
```

### 라우트 그룹화

#### 경로 기반 그룹

```kotlin
route("/api/v1") {
    route("/users") {
        get { /* GET /api/v1/users */ }
        get("/{id}") { /* GET /api/v1/users/{id} */ }
        post { /* POST /api/v1/users */ }
    }
}
```

#### 동사 기반 그룹

```kotlin
route("/orders/{id}") {
    get { /* read */ }
    put { /* update */ }
    delete { /* delete */ }
}
```

### Route 확장으로 모듈화하기

라우트가 늘어나면 `Route` 확장 함수로 관련 경로를 묶고 파일을 나눌 수 있다. 아래의 `userRoutes()`처럼 묶은 함수가 Ktor에서 컨트롤러에 해당하는 단위가 된다.

```kotlin
// UserRoutes.kt
fun Route.userRoutes() {
    route("/users") {
        get { /* ... */ }
        get("/{id}") { /* ... */ }
        post { /* ... */ }
    }
}

// Routing.kt
fun Application.configureRouting() {
    routing {
        userRoutes()
        orderRoutes()
        adminRoutes()
    }
}
```

### Route 스코프 플러그인

라우트를 그룹으로 묶으면 플러그인도 그 서브트리에만 적용할 수 있다. 아래 예제의 `SomePlugin`은 `/admin` 아래의 라우트에 적용된다.

```kotlin
routing {
    route("/admin") {
        install(SomePlugin) { /* admin 전용 설정 */ }
        get("/dashboard") { /* ... */ }
    }
}
```

- 같은 플러그인이 글로벌, 라우트 양쪽에 설치되어 있다면 더 안쪽(라우트 쪽) 설정이 우선함

### 디버깅: 라우트 트레이싱

요청이 예상한 핸들러에 도달하지 않으면 라우팅 로거 레벨을 `TRACE`로 올려 매칭 과정을 확인한다.

```xml
<logger name="io.ktor.server.routing" level="TRACE"/>
```

이 로그에는 요청별로 어떤 라우트 후보가 어떻게 평가됐는지가 출력되므로, 경로 패턴이 어느 단계에서 맞지 않았는지 살펴볼 수 있다.

## 06. 요청과 응답

> 출처:

> - https://ktor.io/docs/server-requests.html

> - https://ktor.io/docs/server-responses.html

>

### ApplicationCall

- 핸들러 안에서 사용하는 `call`은 `ApplicationCall` 타입으로, 다음 두 객체를 포함함

- `call.request`: 들어온 요청
- `call.response`: 나갈 응답

### 요청 읽기

#### 경로/쿼리/헤더/쿠키

```kotlin
get("/search") {
    val id = call.parameters["id"]                     // 경로 변수
    val q  = call.request.queryParameters["q"]         // ?q=...
    val ua = call.request.headers[HttpHeaders.UserAgent]
    val sid = call.request.cookies["sid"]
}
```

#### 연결 정보

```kotlin
call.request.local.scheme    // http / https
call.request.local.host
call.request.local.port
call.request.uri             // 풀 경로(쿼리 포함)
```

#### 필수값 강제

- 다음 검증 헬퍼는 값이 없으면 `MissingRequestParameterException`을 던짐

```kotlin
val id    = call.requirePathParameter("id")
val token = call.requireHeader("X-Token")
val sid   = call.requireCookie("sid")
val limit = call.requireQueryParameter("limit")
```

### 본문(Body) 읽기

- `call.receiveText()`: 본문을 `String`으로 읽음
- `call.receive<ByteArray>()`: 바이트 배열로 읽음
- `call.receive<ByteReadChannel>()`: 스트리밍 용도
- `call.receive<T>()`: JSON 등으로 역직렬화(ContentNegotiation 필요)
- `call.receiveParameters()`: `application/x-www-form-urlencoded` 또는 `multipart/form-data` 용도
- `call.receiveMultipart()`: `multipart/form-data` 용도

#### 데이터 클래스 역직렬화

```kotlin
@Serializable
data class CreateUser(val name: String, val email: String)

post("/users") {
    val body = call.receive<CreateUser>()
    // ...
    call.respond(HttpStatusCode.Created, body)
}
```

- `ContentNegotiation` 플러그인 필요 → [Content Negotiation](04_plugins_and_content_negotiation.md#08-content-negotiation-과-직렬화) 참고

#### Multipart 파일 업로드

바이너리/파일 파트는 기본적으로 50MiB까지 받을 수 있으며, 초과하면 `IOException`이 발생한다. 더 큰 파일을 받아야 한다면 아래처럼 `receiveMultipart(formFieldLimit = ...)`에 허용할 바이트 수를 지정한다.

```kotlin
post("/upload") {
    var fileDescription = ""
    var fileName = ""
    val multipart = call.receiveMultipart(formFieldLimit = 1024 * 1024 * 100) // 100MiB
    multipart.forEachPart { part ->
        when (part) {
            is PartData.FormItem -> {
                fileDescription = part.value
            }
            is PartData.FileItem -> {
                fileName = part.originalFileName ?: "file"
                part.provider().copyAndClose(File("uploads/$fileName").writeChannel())
            }
            else -> {}
        }
        part.dispose()
    }
    call.respondText("$fileDescription is uploaded to 'uploads/$fileName'")
}
```

### 응답 쓰기

#### 응답 헬퍼

- `respondText(text, contentType?, status?)`: 평문/HTML 등 텍스트 응답 용도
- `respond(obj)`: 객체를 직렬화해 응답(ContentNegotiation)
- `respond(status, obj)`: 상태 코드 + 본문 응답
- `respondHtml { ... }`: kotlinx.html DSL로 HTML 생성
- `respondFile(file)`: 파일 다운로드 용도
- `respondBytes(bytes)`: 원시 바이트 응답 용도
- `respondOutputStream { ... }`: 스트리밍 용도
- `respondRedirect(url, permanent)`: 301/302 리다이렉트 용도
- `respondNullable(obj)`: nullable 값을 그대로 응답

#### 상태 코드, 콘텐츠 타입, 헤더, 쿠키

```kotlin
get("/x") {
    call.response.status(HttpStatusCode.Created)
    call.response.header("X-Trace-Id", "abc-123")
    call.response.cookies.append(
        Cookie(name = "sid", value = "...", path = "/", httpOnly = true)
    )
    call.respondText("ok", ContentType.Text.Plain)
}
```

#### 리다이렉트

```kotlin
get("/old") {
    call.respondRedirect("/new", permanent = true)
}
```

#### HTML DSL

```kotlin
get("/") {
    call.respondHtml {
        head { title { +"Ktor" } }
        body {
            h1 { +"Hello" }
            p { +"From kotlinx.html" }
        }
    }
}
```

### 자주 쓰는 조합 패턴

```kotlin
post("/login") {
    val req = call.receive<LoginRequest>()
    val user = service.login(req) ?: return@post call.respond(HttpStatusCode.Unauthorized)
    call.sessions.set(UserSession(user.id))
    call.respond(LoginResponse(token = issue(user)))
}
```
