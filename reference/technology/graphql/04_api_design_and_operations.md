# GraphQL API 설계와 운영

## HTTP로 작업 보내기

> 원본: https://graphql.org/learn/serving-over-http/

HTTP로 GraphQL을 제공할 때는 보통 하나의 엔드포인트에서 작업을 받는다. JSON POST 요청 본문에는 쿼리 문서를 문자열로 담고 변수는 별도 객체에 담는다. 한 문서에 여러 작업이 있으면 operationName으로 실행할 작업을 지정한다.

```http
POST /graphql HTTP/1.1
Host: library.example
Content-Type: application/json
Accept: application/graphql-response+json

{"query":"query FindBook($id: ID!) { book(id: $id) { title } }","operationName":"FindBook","variables":{"id":"b1"}}
```

서버가 GET을 지원하면 조회 작업의 문서와 변수를 URL 매개변수로 보낼 수도 있다. 상태를 변경하는 뮤테이션에는 POST를 사용한다. 클라이언트는 HTTP 상태와 응답 본문을 함께 해석해야 한다. 실행을 마친 요청도 일부 필드에서 실패해 data와 errors를 함께 반환할 수 있다.

## 커서로 다음 도서 목록 읽기

> 원본: https://graphql.org/learn/pagination/

도서가 계속 추가되는 목록에서 페이지 번호만 사용하면 앞쪽에 삽입된 항목 때문에 다음 페이지의 시작 위치가 밀릴 수 있다. 커서(cursor) 방식에서는 서버가 반환한 위치 값을 다음 요청에 그대로 돌려준다. 첫 장의 BookConnection은 목록의 각 항목과 페이지 정보를 함께 제공한다.

```graphql
query BooksPage($after: String) {
  books(first: 2, after: $after) {
    edges {
      cursor
      node { id title }
    }
    pageInfo { endCursor hasNextPage }
  }
}
```

첫 요청은 after 없이 보낸다. 서버가 두 권을 반환하고 pageInfo가 {"endCursor":"c2","hasNextPage":true}라면 다음 요청의 변수는 {"after":"c2"}다. 커서가 무엇을 인코딩하는지는 서버가 결정한다. 클라이언트가 번호를 계산할 필요가 없다. edges의 각 항목에는 노드뿐 아니라 목록과 노드의 관계에 속하는 값도 추가할 수 있다.

## 같은 도서에 같은 접근 규칙 적용하기

> 원본: https://graphql.org/learn/authorization/

인증(authentication)은 요청한 사람이 누구인지 확인하는 과정이고, 인가(authorization)는 그 사람이 특정 동작을 할 수 있는지 판단하는 과정이다. 서버는 인증한 사용자 정보를 요청 컨텍스트에 넣어 리졸버와 비즈니스 로직에 전달할 수 있다.

예를 들어 비공개 도서는 소유자만 볼 수 있다고 하자. book 필드에서만 이 규칙을 적용하면 books 목록이라는 다른 경로에서도 같은 도서를 확인해야 한다. 도서를 조회하는 비즈니스 계층에서 규칙을 적용하면 두 진입점이 같은 판단을 공유한다. 제목을 변경하는 동작에는 편집 권한을 별도로 확인한다.

## 목록 하나의 실행 비용

> 원본: https://graphql.org/learn/performance/
>
> 원본: https://graphql.org/learn/security/

도서 20권을 한 번에 읽어도 각 Book.author 리졸버가 저장소를 따로 조회하면 도서 목록 조회 1회에 저자 조회 20회가 더해진다. 이를 N+1 문제라고 한다. 같은 실행 단계에서 필요한 저자 ID를 모아 한 번에 조회하고 결과를 원래 순서에 맞게 대응시키면 왕복 횟수를 줄일 수 있다. 요청 단위 캐시를 함께 사용하면 한 요청 안에서 같은 저자를 다시 읽는 비용도 줄어든다.

목록 크기는 요청 비용에도 영향을 준다. first의 타입 Int!는 정수가 필요하다는 사실만 표현한다. 최대 100권을 제공하는 서비스라면 허용 범위를 서버에서 검사해야 한다. 중첩 목록이 여러 개라면 각 단계의 최대 항목 수를 함께 고려해 요청 비용을 추정할 수 있다.

## 뮤테이션이 다음 최상위 필드를 시작하는 시점

> 원본: https://spec.graphql.org/September2025/#sec-Normal-and-Serial-Execution

```graphql
mutation RenameTwice {
  first: renameBook(input: { id: "b1", title: "초판" }) { title }
  second: renameBook(input: { id: "b1", title: "개정판" }) { title }
}
```

두 별칭은 서로 다른 최상위 응답 키다. 실행기는 first의 값을 해석한 다음, 반환된 Book에서 title까지 완성하고 나서 second를 실행한다. 변경된 제목을 그대로 반환하는 서비스라면 first.title은 “초판”, second.title은 “개정판”이다. 두 변경을 먼저 시작한 뒤 응답만 순서대로 정렬하면 첫 번째 결과까지 “개정판”이 될 수 있으므로 이 방식으로는 직렬 실행의 의미를 보존할 수 없다.

최상위 뮤테이션의 하위 선택 집합에는 일반 실행 규칙이 적용된다. 예컨대 반환된 Book에서 title과 author를 함께 고르면 실행기는 서로 독립적인 두 필드의 값을 동시에 구할 수 있다. 필드 실행 횟수와 저장소 호출 횟수도 구별해야 한다. 목록의 책 두 권이 같은 저자를 가리켜도 두 응답 위치에는 각각 값이 필요하다. 데이터 접근 계층이 저자 조회를 한 번으로 합치는 것은 이 실행 결과를 유지하면서 적용할 수 있는 최적화다.

## 구독의 원본 이벤트와 응답 이벤트

> 원본: https://spec.graphql.org/September2025/#sec-Source-Stream
>
> 원본: https://spec.graphql.org/September2025/#sec-Subscription.Response-Stream

2장의 WatchBook에 id로 b1을 전달하면 `CreateSourceEventStream`이 구독 루트와 인수를 사용해 원본 이벤트 스트림을 만든다. 성공하면 `MapSourceToResponseEvent`가 각 원본 이벤트를 GraphQL 실행 결과 하나에 대응시킨다. 명세에서 두 스트림을 나눈 이유는 저장소나 메시지 시스템이 넘긴 이벤트와 클라이언트가 요청한 결과 모양이 서로 다를 수 있기 때문이다.

예를 들어 원본 이벤트가 도서 ID와 변경 시각만 제공해도 된다. 그 이벤트를 루트 값으로 삼아 bookRenamed를 해석하고, 도서 객체에서 선택한 id와 title을 완성하면 이번 이벤트의 응답이 만들어진다. 다음 이벤트에서도 같은 선택 집합을 다시 실행한다. 구독을 시작할 때 원본 스트림을 만들지 못한 경우와, 이미 열린 스트림에서 특정 이벤트의 필드를 완성하지 못한 경우는 각각 구독 생성 단계와 개별 응답 실행 단계에서 처리된다.

처음으로: [GraphQL 스키마와 타입](01_schema_and_types.md)
