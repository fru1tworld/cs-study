# HTTP 연동과 쿼리 실행

## HTTP 어댑터(HTTP Adapters)

> 원본: https://ghostdogpr.github.io/caliban/docs/adapters.html

### 1. 요청을 인터프리터에 연결하기

GraphQL 인터프리터는 쿼리를 실행하고, 어댑터는 이를 웹 프레임워크의 라우트에 연결한다. ZIO HTTP로 서버를 바로 시작할 때는 QuickAdapter를 사용한다. 기존 http4s, Play, Akka HTTP, Pekko HTTP 애플리케이션에는 Tapir 기반 어댑터로 라우트를 추가할 수 있다.

| 요청 | 인터프리터 | 어댑터 메서드 |
| --- | --- | --- |
| 일반 GraphQL 요청 | `HttpInterpreter` | `makeHttpService` |
| 멀티파트 파일 업로드 | `HttpUploadInterpreter` | `makeHttpUploadService` |
| WebSocket 연결 | `WebSocketInterpreter` | `makeWebSocketService` |

`configure`는 요청마다 실행 설정을 바꾼다. `intercept`는 수신한 HTTP 요청에 접근할 수 있어서 인증 헤더를 읽고, 확인된 사용자를 리졸버의 ZIO 환경에 공급할 때 쓴다.

## 미들웨어(Middleware)

> 원본: https://ghostdogpr.github.io/caliban/docs/middleware.html

### 1. 실행 단계에 래퍼 적용하기

래퍼(wrapper)는 요청 전체나 파싱, 검증, 실행, 개별 필드 계산을 감싼다. 요청 전체의 처리 시간을 측정하려면 `OverallWrapper`, 어떤 필드에서 시간이 오래 걸리는지 보려면 `FieldWrapper`를 사용한다. API에 래퍼를 붙이는 메서드는 `withWrapper`이고 연산자 별칭은 `@@`이다.

```scala
import caliban.wrappers.Wrappers.maxDepth

val limitedApi = api @@ maxDepth(12)
```

깊이 제한은 필드가 몇 단계까지 중첩되는지 검사한다. 얕은 쿼리에서도 많은 필드를 요청할 수 있으므로 필드 수에는 `maxFields`, 예상 실행 비용에는 `maxCost`를 적용할 수 있다.

## 데이터 조회 최적화(Query Optimization)

> 원본: https://ghostdogpr.github.io/caliban/docs/optimization.html

### 1. 독립적인 요청 묶기

책 목록을 한 번 읽고 책마다 저자를 한 번씩 조회하면 책이 N권일 때 저장소를 N+1번 호출한다. `ZQuery`로 저자 조회를 표현하면 독립적인 요청을 같은 데이터 소스(data source)에 모을 수 있다. 데이터 소스가 여러 ID를 한 번에 조회하도록 구현되어 있으면 책 목록 조회 한 번과 저자 일괄 조회 한 번으로 처리할 수 있다.

각 요청에는 결과를 구분할 키가 필요하다. 예를 들어 저자 ID를 요청에 담고, 데이터 소스가 일괄 조회한 결과를 ID별 요청에 연결한다. 같은 저자가 여러 번 등장하면 동일한 요청의 결과를 재사용할 수 있다.

## 다른 라이브러리와 연동하기(Interoperability)

> 원본: https://ghostdogpr.github.io/caliban/docs/interop.html

Cats Effect 연동 모듈 `caliban-cats`는 필드가 `IO[A]` 등의 효과를 반환하도록 지원한다. 스키마 유도에 필요한 `Dispatcher`와 ZIO `Runtime`을 제공하면 Cats Effect에서 인터프리터를 실행할 수 있다. Monix에는 `caliban-monix`, 기존 Tapir 엔드포인트에서 GraphQL API를 구성할 때는 `caliban-tapir`를 사용한다.
