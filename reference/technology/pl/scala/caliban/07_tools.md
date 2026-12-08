# 스키마 도구와 변경 비교

## 스키마 가져오기(Introspection)

> 원본: https://ghostdogpr.github.io/caliban/docs/tools.html

`caliban-tools`는 실행 중인 GraphQL 서버의 타입과 필드를 조회하는 `IntrospectionClient`와 스키마 비교 도구를 제공한다. 빌드 플러그인 외부에서 Scala 코드를 생성해야 할 때는 별도 모듈 `caliban-codegen`의 `caliban.codegen.Codegen`을 사용할 수 있다.

## 스키마 변경 비교하기(Schema Comparison)

> 원본: https://ghostdogpr.github.io/caliban/docs/schema-comparison.html

### 1. 변경 전후의 스키마 읽기

`SchemaLoader`는 SDL 문자열, 파일, Caliban API 객체 또는 인트로스펙션을 지원하는 원격 서버에서 스키마를 읽는다. 출처가 서로 달라도 비교할 수 있다. 아래 예제에서는 책 제목 필드의 이름을 바꿨을 때 기존 클라이언트에 어떤 영향이 있는지 살펴본다.

```scala
import caliban.tools.{SchemaComparison, SchemaLoader}

val previous = SchemaLoader.fromString("type Query { title: String! }")
val current  = SchemaLoader.fromString("type Query { bookTitle: String! }")

val breakingChanges =
  SchemaComparison.compare(previous, current).map(_.filter(_.breaking))
```

`compare`의 결과는 `Task[List[SchemaComparisonChange]]`다. 기존 쿼리에서 선택할 수 있었던 `title`의 삭제는 호환성을 깨는 변경(breaking change)이다. 각 변경의 `coordinate`는 영향을 받은 필드나 타입의 위치를 나타내고, `toString`은 변경 내용을 설명한다.

## 원격 필드를 로컬 API에 연결하기(Stitching)

> 원본: https://ghostdogpr.github.io/caliban/docs/stitching.html

스키마 스티칭(schema stitching)은 로컬 객체의 특정 필드를 다른 GraphQL 서버에서 조회하거나 원격 스키마 전체를 프록시하는 방식이다. 예를 들어 사용자 프로필이 참조하는 저장소 정보를 GitHub에서 가져온다면, 로컬 리졸버는 소유자와 저장소 이름을 원격 조회의 인자로 변환해야 한다.

`caliban-stitching`에서는 원격 스키마를 읽고 `RemoteSchemaResolver`로 로컬 필드와 원격 쿼리를 연결한다. 가져오는 타입이 많아지면 로컬 스키마와 타입 이름이 충돌할 수 있다. 공식 가이드는 새 애플리케이션에서 여러 서비스를 하나의 API로 제공할 때 Caliban Gateway를 권장한다.

## 공식 예제 찾아보기

> 원본: https://ghostdogpr.github.io/caliban/docs/examples.html

실행 가능한 프로젝트에서 의존성, 서버 진입점, 라우트 구성을 함께 보려면 공식 예제 목록을 참고한다.
