# 쿼리, 뮤테이션과 구독

## 쿼리에서 필요한 필드 선택하기

> 원본: https://graphql.org/learn/queries/

도서 상세 화면에서 제목과 저자 이름이 필요하다면 요청에 두 필드를 직접 적는다. 다음 쿼리는 도서 번호를 변수(variable)로 받고, 여러 화면에서 사용할 필드 묶음을 프래그먼트(fragment)로 정의한다.

```graphql
query BookDetail($id: ID!, $showAuthor: Boolean!) {
  featured: book(id: $id) {
    ...BookSummary
    author @include(if: $showAuthor) { name }
  }
}

fragment BookSummary on Book {
  id
  title
}
```

변수 값은 쿼리 문서와 별도로 전달한다.

```json
{"id": "b1", "showAuthor": false}
```

응답에는 별칭(alias)인 featured가 키로 쓰인다. 이 예에서는 @include 조건이 거짓이므로 author 키가 생략된다. 저자를 요청했지만 등록된 저자가 없어 null이 반환되는 경우와 구별할 수 있다.

```json
{"data": {"featured": {"id": "b1", "title": "파일의 구조"}}}
```

## 프래그먼트에 같은 필드가 있으면 몇 번 실행할까

> 원본: https://spec.graphql.org/September2025/#sec-Field-Collection
>
> 원본: https://spec.graphql.org/September2025/#sec-Field-Selection-Merging

```graphql
query TitleTwice($withAuthor: Boolean!) {
  featured: book(id: "b1") {
    title
    ...Details
    author @include(if: $withAuthor) { name }
  }
}
fragment Details on Book {
  title
  author { id }
}
```

명세의 `CollectFields`는 현재 객체 타입에 맞는 프래그먼트를 펼치고, 지시문의 조건을 적용한 뒤, 선택을 **응답 키**별로 묶는다. 응답 키는 별칭이 있으면 별칭, 없으면 필드 이름이다. 위 쿼리에서 도서 한 권을 찾았을 때 Book의 하위 필드는 다음처럼 묶인다.

| 응답 키 | withAuthor가 true | withAuthor가 false |
| --- | --- | --- |
| title | 직접 선택과 Details 안의 선택 | 동일 |
| author | Details의 { id }와 직접 선택한 { name } | Details의 { id } |

`ExecuteCollectedFields`는 키마다 한 번씩 필드를 실행한다. 따라서 같은 Book 객체의 title 값 해석은 한 번이다. withAuthor가 true이면 author도 한 번 해석한 뒤 그 결과에서 id와 name을 선택한다. false이면 name을 요청한 선택만 빠지고 프래그먼트가 요청한 id는 남는다.

직접 선택한 title에 `heading: title`이라는 별칭을 붙이면 heading과 title이라는 두 그룹이 생겨 별도로 실행된다. 반대로 서로 다른 도서 번호를 같은 응답 키로 동시에 선택하면 어느 인수로 값을 구할지 정할 수 없다. 이런 충돌은 필드 병합 검증에서 요청 오류가 된다.

## 뮤테이션으로 변경한 값 받기

> 원본: https://graphql.org/learn/mutations/

뮤테이션(mutation)은 데이터를 바꾸는 작업이다. 첫 장의 입력 객체로 새 제목을 전달하고, 변경 직후 화면에 표시할 필드를 선택한다.

```graphql
mutation RenameBook($input: RenameBookInput!) {
  renameBook(input: $input) {
    id
    title
  }
}
```

```json
{"input": {"id": "b1", "title": "열 단위로 읽기"}}
```

한 뮤테이션에 최상위 필드를 여럿 적으면 서버는 문서에 나타난 순서대로 실행한다. 같은 도서를 연달아 수정할 때 두 번째 필드는 첫 번째 필드 실행이 끝난 뒤에 시작한다. 여러 변경을 한꺼번에 커밋하거나 실패 시 되돌리려면 서버가 별도로 트랜잭션을 구현해야 한다.

## 구독으로 후속 변경 받기

> 원본: https://graphql.org/learn/subscriptions/

구독(subscription)은 이벤트가 발생할 때마다 선택한 필드로 새 결과를 만드는 작업이다. 다음 요청을 열어 둔 클라이언트는 서버가 해당 도서의 제목 변경 이벤트를 발행할 때마다 id와 title을 받는다.

```graphql
subscription WatchBook($id: ID!) {
  bookRenamed(id: $id) { id title }
}
```

구독 작업은 최상위 필드 하나를 선택한다. 서버가 이 필드에 대응하는 이벤트 스트림을 만들고, 이벤트마다 그 아래의 선택 집합(selection set)을 실행한다. 어떤 변경을 이벤트로 발행할지와 연결이 끊긴 동안 놓친 이벤트를 어떻게 다룰지는 서비스가 정한다.

다음 장: [검증, 실행과 응답](03_validation_execution_response.md)
