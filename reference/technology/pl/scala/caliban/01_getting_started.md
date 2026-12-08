# Caliban 소개와 첫 GraphQL 서버

## Scala 타입에서 GraphQL API 만들기

> 원본: https://ghostdogpr.github.io/caliban/docs/

### 1. 스키마와 리졸버(Schema and Resolver)

GraphQL 스키마는 클라이언트가 요청할 수 있는 필드와 각 필드의 타입을 정의한다. 리졸버(resolver)는 요청받은 필드의 값을 구한다. Caliban에서는 케이스 클래스(case class)의 필드로 스키마를 기술하고, 그 클래스의 인스턴스로 리졸버를 제공한다. 컴파일러는 루트에서 참조하는 타입을 따라가며 스키마를 유도한다.

공식 가이드의 버전에 맞춰 `build.sbt`에 다음 의존성을 추가한다.

```scala
libraryDependencies ++= Seq(
  "com.github.ghostdogpr" %% "caliban"       % "3.2.1",
  "com.github.ghostdogpr" %% "caliban-quick" % "3.2.1"
)
```

### 2. 이름으로 책 조회하기

아래 Scala 3 예제에서 `Book`은 응답 객체이고 `BookArgs`는 조회 인자를 담는다. `Query.book`의 함수 타입은 GraphQL에서 인자를 받는 필드가 된다.

```scala
import caliban.*
import caliban.quick.*
import caliban.schema.ArgBuilder.auto.*
import caliban.schema.Schema.auto.*

object BookServer {
  case class Book(title: String, pages: Int)
  case class BookArgs(title: String)
  case class Query(books: List[Book], book: BookArgs => Option[Book])

  private val catalog = List(Book("Scala 입문", 240))
  val api = graphQL(RootResolver(Query(catalog, args => catalog.find(_.title == args.title))))

  def main(args: Array[String]): Unit =
    api.unsafe.runServer(port = 8080, apiPath = "/api/graphql")
}
```

서버를 시작하면 클라이언트는 같은 책에서 필요한 필드만 골라 요청할 수 있다. 다음 쿼리는 페이지 수만 조회한다.

```graphql
query {
  book(title: "Scala 입문") { pages }
}
```

응답의 `data.book.pages`는 `240`이다. 제목이 일치하는 책이 없으면 리졸버가 `None`을 반환하고, 응답의 `data.book`은 `null`이 된다.

### 3. 스키마와 실행 결과 확인하기

`api.render`는 생성된 스키마를 GraphQL 스키마 정의 언어(SDL)로 출력한다. HTTP 없이 쿼리를 실행하려면 `api.interpreter`로 인터프리터를 얻은 뒤 `execute`를 호출한다. 루트 리졸버에는 조회(query) 외에도 데이터 변경(mutation)과 이벤트 구독(subscription)을 추가할 수 있다.
