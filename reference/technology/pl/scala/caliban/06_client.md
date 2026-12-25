# 타입 안전한 GraphQL 클라이언트

## 스키마에서 클라이언트 생성하기

> 원본: https://ghostdogpr.github.io/caliban/docs/client.html

### 1. 요청에 필요한 필드 선택하기(Selection Builder)

Caliban Client는 GraphQL 스키마로부터 필드를 선택하는 Scala 함수를 생성한다. 서버가 Caliban으로 작성되었는지와 관계없이 사용할 수 있다. JVM에서는 `caliban-client`를 `%%`로, Scala.js에서는 `%%%`로 의존성에 추가한다.

`SelectionBuilder[Book, String]`은 책에서 문자열 값을 읽는 선택을 뜻한다. 부모 타입이 같은 선택은 `~`로 조합할 수 있다. 아래 예제는 첫 장의 책 스키마에서 생성한 클라이언트의 타입들을 가져온 경우다.

```scala
val bookFields = Book.title ~ Book.pages
val listBooks = Query.books(bookFields)
```

`bookFields`는 책 한 권에서 제목과 페이지 수를 읽는다. 이를 목록 필드인 `Query.books`에 넘기면 각 책에 같은 선택을 적용한다. 구성한 선택은 다음 GraphQL 쿼리에 대응한다.

```graphql
query {
  books { title pages }
}
```

`toRequest`에 서버 URI를 전달하면 sttp 요청이 만들어진다. 선택을 구성하는 단계와 네트워크 요청을 실행하는 단계가 분리되므로, 같은 선택을 다른 쿼리에도 사용할 수 있다.

## sbt 코드 생성 설정(Code Generation)

> 원본: https://ghostdogpr.github.io/caliban/docs/client-codegen.html

`project/plugins.sbt`에 서버 코드 생성과 같은 `caliban-codegen-sbt` 플러그인을 추가하고 `build.sbt`에서 `enablePlugins(CalibanPlugin)`을 설정한다. 기본 입력 경로는 `src/main/graphql`이며 컴파일할 때 스키마별로 클라이언트를 생성한다. 파일 하나를 직접 변환하려면 출력 디렉터리를 준비한 뒤 sbt 셸에서 실행한다.

```text
calibanGenClient project/schema.graphql src/main/scala/BookClient.scala
```

파일 대신 인트로스펙션을 지원하는 서버 URL을 입력할 수도 있다. 파일별 `calibanSetting`에서는 패키지 이름과 스칼라 타입 매핑을 지정한다. Caliban 서버 코드에서 직접 클라이언트를 생성하는 다중 프로젝트 구성에는 서버와 클라이언트 양쪽의 컴파일 시점 플러그인을 사용한다.

## Scala.js에서 구독하기(Laminext Integration)

> 원본: https://ghostdogpr.github.io/caliban/docs/laminext.html

Laminar 애플리케이션에서는 `caliban-client-laminext`를 추가하고 `caliban.client.laminext._`를 가져온다. 조회 선택에 `toEventStream(uri)`를 적용하면 결과를 화면의 반응형 상태에 연결할 수 있다. 구독은 GraphQL용 WebSocket을 만든 뒤 선택에 `toSubscription(ws)`를 적용한다. 연결을 열고 초기화하면 `received`에서 서버가 보내는 이벤트를 읽는다.
