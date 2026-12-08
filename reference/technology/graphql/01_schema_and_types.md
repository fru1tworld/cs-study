# GraphQL 스키마와 타입

## 도서 한 권을 조회하는 스키마

> 원본: https://graphql.org/learn/schema/

GraphQL 스키마(schema)는 클라이언트가 선택할 수 있는 필드와 각 필드의 인수 및 결과 타입을 정의한다. 다음은 네 장에서 사용할 도서 서비스의 스키마다. 스키마 정의 언어(SDL)에서 중괄호 안에는 해당 객체가 제공하는 필드를 적는다.

```graphql
type Query {
  book(id: ID!): Book
  books(first: Int!, after: String): BookConnection!
}

type Book {
  id: ID!
  title: String!
  author: Author
}

type Author {
  id: ID!
  name: String!
}

type BookConnection {
  edges: [BookEdge!]!
  pageInfo: PageInfo!
}

type BookEdge {
  cursor: String!
  node: Book!
}

type PageInfo {
  endCursor: String
  hasNextPage: Boolean!
}

input RenameBookInput {
  id: ID!
  title: String!
}

type Mutation {
  renameBook(input: RenameBookInput!): Book
}

type Subscription {
  bookRenamed(id: ID!): Book!
}
```

조회는 루트 객체 타입 Query에서 시작한다. book은 id 인수를 받아 Book 객체를 반환하고, 그 객체에서 다시 title이나 author를 선택할 수 있다. 스키마는 이 관계를 표현한다. 저자를 같은 데이터베이스에서 가져올지 별도 서비스에서 가져올지는 서버 구현이 결정한다.

## 타입 표기를 읽는 법

> 원본: https://graphql.org/learn/schema/

| 표기 | 도서 예제에서 뜻하는 것 |
| --- | --- |
| ID! | 식별자가 필요하다. 결과에 담긴 ID는 문자열로 직렬화한다. |
| Book | 도서 객체 또는 null을 반환할 수 있다. |
| [BookEdge!]! | 목록과 각 원소 모두 null일 수 없다. 빈 목록은 유효하다. |
| String | 문자열 또는 null이다. 기본값 없는 after 인수는 생략할 수 있다. |

String, Int, Float, Boolean, ID는 내장 스칼라(scalar)다. 객체는 하위 필드를 선택할 수 있고 스칼라는 하나의 값으로 선택이 끝난다. 위 스키마에서 Book은 응답에 쓰는 객체 타입이고 RenameBookInput은 요청 인수에 쓰는 입력 객체 타입이다.

허용할 값을 정해 두려면 열거형(enum)을 쓴다. 여러 객체가 공통 필드를 제공하면 인터페이스(interface)로 그 필드를 선언할 수 있다. 유니온(union)은 가능한 객체 타입을 열거한다. 클라이언트는 타입 조건이 있는 프래그먼트로 특정 객체에만 있는 필드를 선택한다.

## 요청 텍스트에서 선택 집합까지

> 원본: https://spec.graphql.org/September2025/#sec-Language
>
> 원본: https://spec.graphql.org/September2025/#sec-Validation

다음 요청이 들어오면 어휘 분석 단계에서 이름, 구두점, 문자열 같은 토큰을 구분한다. 구문 분석은 토큰이 문법에서 허용한 순서인지 확인하면서 문서의 구조를 얻는다. 아래 트리는 명세의 문법 요소를 간추려 쓴 것이다.

```graphql
query Detail { featured: book(id: "b1") { title } }
```

```text
Document
  OperationDefinition  query Detail
    SelectionSet
      Field  name=book, alias=featured
        Argument  name=id, value=StringValue("b1")
        SelectionSet
          Field  name=title
```

이 단계에서 book과 title은 이름 토큰이다. 스키마 검증 단계에서야 각각 어떤 타입에 속하는지가 정해진다. 검증기는 조회 루트 Query에서 book의 필드 정의를 찾아 id 인수의 타입을 확인한 다음, 결과 타입 Book을 부모 타입으로 삼아 title을 찾는다. title을 price로 바꾸어도 같은 모양의 트리가 만들어지지만, Book에는 price가 없으므로 실행 전에 요청 오류가 된다. 별칭 featured는 응답 키이며 스키마에서 조회할 필드 이름은 book이다.

## 감싼 타입을 바깥에서 안으로 읽기

> 원본: https://spec.graphql.org/September2025/#sec-Wrapping-Types
>
> 원본: https://spec.graphql.org/September2025/#sec-Value-Completion

스키마의 `[BookEdge!]!`를 풀면 `NonNull(List(NonNull(BookEdge)))`다. 결과를 완성하는 실행기는 바깥 래퍼부터 내려간다. 목록이 있으면 각 항목을 BookEdge로 완성하고, 원소 자리에서 null이 나오면 안쪽 NonNull 조건에 걸린다. 이 오류 때문에 목록 전체가 null이 되어야 하는데 바깥쪽도 NonNull이므로 오류 처리는 상위 필드까지 이어진다. 반대로 원소 수가 0이면 원소 검사가 한 번도 실패하지 않아 빈 목록이 그대로 유효하다.

같은 필드를 `[BookEdge]!`로 선언하면 null인 항목의 인덱스를 유지한 채 나머지 항목을 반환할 수 있다. 느낌표의 위치가 달라지면 API 사용자가 받는 오류의 범위도 달라진다.

## 서버가 제공하는 타입 조회하기

> 원본: https://graphql.org/learn/introspection/

인트로스펙션(introspection)을 사용하면 스키마 자체를 질의할 수 있다. 다음 요청은 Book 타입에 정의된 필드 이름을 반환한다. 문서 탐색 도구와 편집기의 자동 완성이 이 정보를 활용한다.

```graphql
query BookFields {
  __type(name: "Book") {
    fields { name }
  }
}
```

명세의 타입별 규칙은 [GraphQL Spec 상세 정리](../../standard/graphql-spec/README.md), 이 스키마를 사용하는 요청은 [쿼리, 뮤테이션과 구독](02_operations.md)에서 이어진다.
