# 스키마 유도와 서버 코드 생성

## Scala 타입을 GraphQL 타입으로 변환하기

> 원본: https://ghostdogpr.github.io/caliban/docs/schema.html

### 1. 필수 필드와 선택 필드(Nullability)

Scala 타입을 먼저 정의하면 Caliban이 컴파일 시점에 스키마를 유도한다. 예를 들어 `case class Book(title: String, subtitle: Option[String])`은 다음 객체를 만든다.

```graphql
type Book {
  title: String!
  subtitle: String
}
```

느낌표는 해당 위치에서 값을 반드시 반환한다는 뜻이다. 목록 자체와 목록의 각 원소에는 이 규칙이 따로 적용된다.

| Scala 필드 | GraphQL 필드 타입 | 표현할 수 있는 값 |
| --- | --- | --- |
| `List[String]` | `[String!]!` | 빈 목록 또는 문자열 목록 |
| `List[Option[String]]` | `[String]!` | 일부 원소가 비어 있는 목록 |
| `Option[List[String]]` | `[String!]` | 목록이 없거나, 모든 원소가 문자열인 목록 |

### 2. 합 타입과 효과(Sum Types and Effects)

`sealed trait`의 하위 타입이 모두 `case object`이면 열거형(enum)이 된다. 각각 서로 다른 필드를 가진 `case class`이면 유니언(union)이 된다. 유니언을 조회하는 클라이언트는 인라인 프래그먼트(inline fragment)로 각 하위 타입에서 읽을 필드를 지정한다.

`ZIO[R, Nothing, A]` 필드에서는 효과가 성공했을 때의 타입 `A`가 스키마에 나타난다. 기본 유도 규칙에서 `ZIO[R, Throwable, A]`는 실패할 수 있으므로 nullable 필드가 된다. 구독 루트의 `ZStream`은 스트림이 내보내는 각 값을 구독 이벤트로 전달한다.

## GraphQL 스키마에서 서버 타입 생성하기

> 원본: https://ghostdogpr.github.io/caliban/docs/server-codegen.html

### 1. SDL을 기준으로 개발하기(Schema First)

팀이 SDL 파일에서 API 계약을 관리한다면 sbt 플러그인 `caliban-codegen-sbt`로 서버 타입을 생성할 수 있다. `project/plugins.sbt`에 플러그인을 추가하고 대상 프로젝트에서 `enablePlugins(CalibanPlugin)`을 설정한다. sbt 셸에서는 다음과 같이 실행한다.

```text
calibanGenSchema project/schema.graphql src/main/scala/BookApi.scala --addDerives true
```

빌드 설정에서 자동 생성할 때는 `genType(Codegen.GenType.Schema)`로 서버 코드 생성을 지정한다. 사용자 정의 스칼라는 `scalarMappings`로 대응하는 Scala 타입을 알려준다.

### 2. 필드 평가 시점 정하기(Lazy Evaluation)

SDL에 `directive @lazy on FIELD_DEFINITION`을 선언하고 필드에 `@lazy`를 붙이면 생성기가 해당 필드를 효과 타입으로 감싼다. 예를 들어 `summary: String! @lazy`는 기본 설정에서 `UIO[String]`이 된다. 리졸버가 요약을 계산하는 작업을 이 효과에 담으면, 클라이언트가 요약 필드를 선택했을 때 실행된다.
