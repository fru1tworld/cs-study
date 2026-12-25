# 페더레이션, 페이지네이션과 스키마 보고

## 서비스 간 엔티티 연결하기(Federation)

> 원본: https://ghostdogpr.github.io/caliban/docs/federation.html

### 1. 여러 서비스에서 같은 객체 식별하기

상품 서비스가 책 제목을 제공하고 리뷰 서비스가 같은 책의 평점을 제공한다고 하자. 페더레이션에서는 각 서비스가 맡은 필드를 자신의 스키마에 정의한다. 게이트웨이가 두 서비스의 책을 연결하려면 양쪽에서 같은 책을 식별할 키가 필요하다.

```graphql
type Book @key(fields: "isbn") {
  isbn: ID!
  title: String!
}
```

`@key`는 어떤 필드로 엔티티(entity)를 식별하는지 선언한다. Caliban에서는 `caliban-federation`의 `@GQLKey`로 키를 지정할 수 있다. 게이트웨이가 키를 보내 해당 객체를 조회할 수 있도록 엔티티 리졸버도 제공한다. 스키마에 페더레이션 래퍼를 적용하면 게이트웨이가 서브그래프를 발견하고 질의하는 데 필요한 필드가 추가된다.

## 커서로 목록 조회하기(Relay Connections)

> 원본: https://ghostdogpr.github.io/caliban/docs/relay-connections.html

### 1. 다음 페이지 요청하기

커넥션(connection)은 페이지로 나눈 관계를 표현한다. 각 에지(edge)는 항목인 노드(node)와 목록에서 그 위치를 나타내는 커서(cursor)를 함께 제공한다.

```graphql
query {
  books(first: 5) {
    edges { cursor node { title } }
    pageInfo { hasNextPage endCursor }
  }
}
```

`hasNextPage`가 참이면 응답의 `endCursor`를 다음 요청의 `after` 인자로 넘긴다. 뒤에서 앞으로 읽을 때는 `last`와 `before`를 사용한다. Caliban은 인덱스 오프셋을 인코딩하는 기본 커서를 제공하며, 저장소에서 사용하는 커서에 맞춰 구현을 바꿀 수도 있다.

## Apollo에 스키마 보고하기(Schema Reporting)

> 원본: https://ghostdogpr.github.io/caliban/docs/schema-reporting.html

`caliban-reporting`은 서버가 시작될 때 스키마를 Apollo에 게시한다. `SchemaReportingRef.make`로 API와 배포 대상 그래프 참조를 연결한 뒤 `ReportingDaemon.register`에 등록한다. 기본 설정의 `SchemaReporter`는 `APOLLO_KEY` 환경 변수에서 인증 정보를 읽는다. 실행 중 스키마가 바뀌는 서비스는 `SchemaReportingRef.fromRef`로 변경을 추적할 수 있다.
