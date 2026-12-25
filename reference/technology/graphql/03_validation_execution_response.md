# 검증, 실행과 응답

## 실행 전에 찾는 오류

> 원본: https://graphql.org/learn/validation/

서버는 먼저 요청 문서를 구문 분석하고, 그 구조가 스키마와 맞는지 검증한다. 첫 장의 스키마에서 다음 세 요청은 문법상 읽을 수 있지만 모두 검증에 실패한다.

| 선택 | 실패하는 이유 |
| --- | --- |
| book(id: "b1") { price } | Book에 price 필드가 없다. |
| book(id: "b1") { author } | Author 객체에서 읽을 하위 필드를 지정해야 한다. |
| book { title } | 기본값이 없는 필수 인수 id를 빠뜨렸다. |

실제 변수 값도 실행 전에 선언된 타입으로 변환할 수 있어야 한다. 예를 들어 작업에 $id를 ID!로 선언하고 변수에 null을 보내면 요청 오류가 된다. 이런 경우에는 필드의 데이터를 가져오는 함수까지 도달하지 않는다.

## 선택한 필드를 실행하는 순서

> 원본: https://graphql.org/learn/execution/

```graphql
query BookAndAuthor {
  featured: book(id: "b1") {
    title
    author { name }
  }
}
```

1. 루트의 book 리졸버(resolver)가 인수 id를 받아 도서를 찾는다. 리졸버는 해당 필드의 값을 구하는 함수다.
2. 도서가 있으면 그 객체를 부모 값으로 삼아 title과 author를 구한다. 서로 의존하지 않는 형제 필드는 병렬로 실행할 수 있다.
3. author가 객체이면 그 안의 name을 구한다. author가 null이면 그 자리에서 처리가 끝난다.
4. 실행기는 값을 스키마의 결과 타입에 맞춰 완성하고, 클라이언트가 선택한 이름과 별칭에 따라 응답을 구성한다.

해당 도서가 없고 book 리졸버가 정상적으로 null을 반환했다면 응답은 {"data":{"featured":null}}이다. 스키마가 이 값을 허용하므로 단지 도서를 찾지 못했다는 이유로 errors가 생기지는 않는다.

## 변수 변환과 필드 인수 변환은 언제 일어나는가

> 원본: https://spec.graphql.org/September2025/#sec-Coercing-Variable-Values
>
> 원본: https://spec.graphql.org/September2025/#sec-Coercing-Field-Arguments

`query Find($id: ID! = "b1") { book(id: $id) { title } }`에서 전송된 변수는 요청 전체에 속하고 book의 인수는 한 필드에 속한다. 실행 명세는 이 두 입력을 따로 처리한다.

| 전송한 변수 | 작업 수준의 CoerceVariableValues | book의 실행 |
| --- | --- | --- |
| `{}` | 생략한 변수에 선언된 기본값 "b1"을 채운다. | CoerceArgumentValues가 변환된 id를 가져와 book에 전달한다. |
| `{"id":"b2"}` | 제공한 값을 ID 입력으로 받아들인다. | book은 "b2"에 해당하는 도서를 찾는다. |
| `{"id":null}` | 값을 제공했으므로 기본값을 적용하지 않는다. ID!에 null을 보냈으므로 실패한다. | 필드 실행을 시작하지 않는다. |

한 변수를 여러 필드에 넘겨도 변수 변환은 작업 실행 전에 이뤄진다. 필드 인수에 스키마 기본값이 있고 해당 인수를 생략했다면 그 기본값은 해당 필드의 인수를 구성할 때 적용한다.

## 값을 가져온 뒤에도 남는 실행 단계

> 원본: https://spec.graphql.org/September2025/#sec-Value-Resolution
>
> 원본: https://spec.graphql.org/September2025/#sec-Value-Completion

`ExecuteField`는 인수를 준비하고 `ResolveFieldValue`로 원래 값을 얻은 다음 `CompleteValue`로 응답에 넣을 값을 만든다. 예를 들어 book의 값으로 저장소의 도서 객체를 얻어도 객체의 모든 속성이 곧바로 클라이언트로 전달되지는 않는다. 아래는 위 BookAndAuthor 요청에서 응답의 한 갈래가 만들어지는 순서다.

```text
Query.book       → 도서 객체 획득 → Book의 하위 선택 수집
Book.author      → 저자 객체 획득 → Author의 하위 선택 수집
Author.name      → 이름 획득 → String으로 직렬화 → String! 조건 충족
응답의 위치       → featured.author.name
```

목록이면 각 항목에 대해 원소 타입의 완성을 반복하고 원래 순서대로 결과를 담는다. 인터페이스나 유니온이면 먼저 실제 객체 타입을 정하고 그 타입에 적용되는 프래그먼트를 수집한다. 이름을 가진 스칼라나 열거형에 도달하면 결과 변환을 수행한다. 이때 타입이 허용하는 결과를 만들 수 없어도 실행 오류가 발생한다.

## 일부 필드만 실패한 응답

> 원본: https://graphql.org/learn/response/
>
> 원본: https://graphql.org/learn/execution/

도서와 저자는 찾았지만 name을 읽는 중 오류가 발생했다고 하자. Author.name은 String!이므로 오류 위치에 null을 둘 수 없다. 실행기는 null을 허용하는 가장 가까운 상위 필드인 Book.author까지 오류를 전파한다.

```json
{
  "data": {
    "featured": {
      "title": "열 단위로 읽기",
      "author": null
    }
  },
  "errors": [
    {
      "message": "저자 이름을 읽을 수 없습니다.",
      "path": ["featured", "author", "name"]
    }
  ]
}
```

path는 실제 오류가 난 필드까지 가리킨다. 첫 요소가 book 대신 featured인 이유는 응답에서 쓰는 별칭을 따르기 때문이다. 목록 원소에서 실패하면 경로에 0부터 시작하는 원소 번호도 포함된다.

구문이나 검증 오류로 실행이 시작되지 않은 응답에는 errors가 있고 data 키는 생략된다. 실행 도중 오류가 발생한 응답에는 data가 포함되며, 오류가 루트까지 전파되면 그 값이 null이 된다. 서버는 추가 메타데이터를 선택적 extensions 객체에 담을 수 있다.

## 같은 오류가 어디까지 전파되는가

> 원본: https://spec.graphql.org/September2025/#sec-Handling-Execution-Errors

위 응답에서 오류가 처음 생긴 위치는 name이다. 그 위치를 null로 완성하려면 String! 제약을 어겨야 하므로 Author 객체를 완성할 수 없다. 그 객체를 받는 Book.author의 타입은 Author이므로 이 위치에는 null을 둘 수 있고, 형제 필드인 title은 응답에 남는다. 다음 표는 스키마의 느낌표만 바꿨을 때 이 경계가 어디로 옮겨 가는지 보여 준다.

| Query.book | Book.author | Author.name | name 읽기 실패 후 data |
| --- | --- | --- | --- |
| Book | Author | String | featured.author.name만 null |
| Book | Author | String! | featured.author가 null |
| Book | Author! | String! | featured가 null |
| Book! | Author! | String! | data 전체가 null |

네 경우 모두 원래 실패 위치를 가리키는 오류 경로는 `["featured", "author", "name"]`이다. 한 번 발생한 오류가 상위 위치로 전파될 때마다 errors에 같은 오류를 다시 추가하지 않는다.

다음 장: [API 설계와 운영](04_api_design_and_operations.md)
