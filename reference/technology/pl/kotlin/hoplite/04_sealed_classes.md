# 04. sealed class

- 기준 문서: Hoplite 3.0.7(GitHub 태그 `v3.0.7`)의 `README.md`. 확인일: 2026-12-08.
- 수록 범위: sealed class의 키 기반 구현 선택, sealed class 안의 object, 명시적 sealed 타입(`withExplicitSealedTypes`)을 번역했다. `withExplicitSealedTypes`의 KDoc 예제를 보충했다. 전체 문서의 완역은 아니다.
- 원저작자: Stephen Samuel 및 Hoplite 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문의 라이선스: Apache License 2.0. https://www.apache.org/licenses/LICENSE-2.0

## 수록한 공식 문서

- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#sealed-classes
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#objects-in-sealed-classes
- https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#explicit-sealed-types
- https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

## 설정 키로 구현 선택하기

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#sealed-classes

Hoplite는 사용 가능한 설정 키를 sealed class 구현 중 하나의 파라미터와 맞춰 볼 수 있는 경우 sealed class를 지원한다. 예를 들어 sealed class의 구현으로 설정 계층을 만들어 보자.

```kotlin
sealed class Database {
  data class Elasticsearch(val host: String, val port: Int, val index: String) : Database()
  data class Postgres(val host: String, val port: Int, val schema: String, val table: String) : Database()
}

data class TestConfig(val databases: List<Database>)
```

이 정의에서 Hoplite가 `host`, `port`, `index`를 만나면 `Elasticsearch` 인스턴스를 만들어야 한다는 것이 분명하다. 마찬가지로 설정 키가 `host`, `port`, `schema`, `table`이라면 `Postgres` 구현을 써야 한다. 키가 어떤 구현과도 맞지 않으면 설정 로딩이 실패한다. 키가 여러 구현과 맞으면 처음 맞는 구현을 쓴다.

예를 들어 다음 YAML 설정 파일을 쓸 수 있다.

```yaml
databases:
  - host: localhost
    port: 9200
    index: foo
  - host: localhost
    port: 9300
    index: bar
  - host: localhost
    port: 5234
    schema: public
    table: faz
```

출력은 다음과 같다.

```
TestConfig(
  databases=[
    Elasticsearch(host=localhost, port=9200, index=foo),
    Elasticsearch(host=localhost, port=9300, index=bar),
    Postgres(host=localhost, port=5234, schema=public, table=faz)
  ]
)
```

## sealed class 안의 object

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#objects-in-sealed-classes

Hoplite는 sealed class 안의 object도 지원한다. 데이터베이스 정의에 `Embedded`라는 object 하위 타입을 추가해 보자.

```kotlin
sealed class Database {
  data class Elasticsearch(val host: String, val port: Int, val index: String) : Database()
  data class Postgres(val host: String, val port: Int, val schema: String, val table: String) : Database()
  object Embedded : Database()
}

data class TestConfig(val databases: List<Database>)
```

Hoplite에 `Embedded`를 쓰라고 알려 주는 방법은 두 가지다. 첫째는 타입 이름을 적는 것이다.

YAML에서는 다음과 같다.

```yaml
database: Embedded
```

JSON에서는 다음과 같다.

```json
{
  "database": "Embedded"
}
```

리스트에서도 동작하고, 다른 구현과 섞어 쓸 수 있다.

YAML:

```yaml
databases:
  - "Embedded"
  - host: localhost
    port: 9300
    index: bar
```

JSON:

```json
{
  "databases": ["Embedded", { "host": "localhost", "port": 9200, "index": "foo" }]
}
```

둘째 방법은 JSON에서만 쓸 수 있으며, 빈 객체를 지정하는 것이다.

```json
{
  "database": { }
}
```

두 번째 방법을 쓸 때는 계층에 object 인스턴스가 하나만 있어야 한다. 그렇지 않으면 어느 것을 쓸지 정할 수 없다는 에러가 난다. object 인스턴스를 여러 개 지원하려면 타입 이름으로 지정한다.

## 명시적 sealed 타입

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/README.md#explicit-sealed-types

설정 키를 각 구현과 맞춰 보는 방식은 deprecated다. 설정 파일과 환경 변수처럼 여러 설정 소스를 병합하면 결과가 예상과 다를 수 있기 때문이다. 대신 `ConfigLoaderBuilder`에서 `withExplicitSealedTypes()`를 호출하면, 설정이 각 sealed 타입의 구현을 명시적으로 지정해야 하고 지정하지 않으면 로딩이 실패한다. 설정 파일에서는 판별 필드로 구현을 지정한다. 판별 필드 이름은 기본값이 `_type`이며, `withExplicitSealedTypes`에 다른 이름을 넘길 수 있다.

```yaml
database:
  _type: Elasticsearch
  host: localhost
  port: 9200
  index: foo
```

이름만 적으면 object를 선택하거나, 모든 파라미터에 기본값이 있는 data class를 선택한다.

```yaml
database: Embedded
```

환경 변수(그리고 Java properties, 시스템 프로퍼티처럼 키가 평평한 다른 소스)는 키 자체의 값으로 구현을 지정하므로 판별 필드가 필요 없다. 구현의 프로퍼티는 그 키 아래의 키로 둔다.

```
DATABASE=Elasticsearch
DATABASE_HOST=localhost
DATABASE_PORT=9200
DATABASE_INDEX=foo
```

소스는 평소처럼 병합된다. 그래서 설정 파일에서 구현을 선택하고 프로퍼티를 정한 뒤, 일부 프로퍼티만 환경 변수로 덮어쓸 수 있다. 예: `DATABASE_PORT=9300`.

설정 파일에는 프로퍼티만 두고 구현 선택은 환경 변수에 맡길 수도 있다. 예를 들어 다음 설정 파일이 있다고 하자.

```yaml
database:
  host: localhost
  port: 9200
  index: foo
```

여기에 다음 환경 변수를 더하면,

```
DATABASE=Elasticsearch
```

`Elasticsearch(host=localhost, port=9200, index=foo)`가 로드된다.

여러 소스가 구현을 선택하면 우선순위가 가장 높은 소스가 이긴다. 모든 소스의 프로퍼티는 평소처럼 병합되고, 어떤 프로퍼티가 적용될지는 선택된 구현이 정한다. 예를 들어 설정 파일이 `Postgres`를 선택하고 그 프로퍼티를 정했는데 환경 변수가 대신 `Elasticsearch`를 선택했다면, 설정 파일의 프로퍼티 중 `Elasticsearch`에도 있는 것은 여전히 적용된다. strict 모드에서는 선택된 어떤 구현에도 해당하지 않는 프로퍼티가 미사용으로 보고된다. 따라서 strict 모드를 쓴다면 우선순위가 낮은 소스에 다른 구현용 프로퍼티를 두지 않는다.

### KDoc의 예제

> 원문: https://github.com/sksamuel/hoplite/blob/v3.0.7/hoplite-core/src/main/kotlin/com/sksamuel/hoplite/ConfigLoaderBuilder.kt

`withExplicitSealedTypes`는 소스에서 `@ExperimentalHoplite`로 표시되어 있다. KDoc은 sealed interface와 HOCON 문법으로 같은 내용을 설명한다. 판별 필드를 지정하면 Hoplite는 사용 가능한 설정 값으로 타입을 추론하지 않고 이 필드로 sealed 타입을 고른다.

기본 판별 필드 `_type`과 다음 설정 클래스가 있다고 하자.

```
data class Config(val database: Database)
sealed interface Database
data class Postgres(val host: String) : Database
```

설정 파일은 판별 필드로 `Postgres`를 선택한다.

```
database {
  _type = Postgres
  host = localhost
}
```

환경 변수와 시스템 프로퍼티 같은 평평한 키 소스는 이 필드를 쓰지 않고, 키 자체의 값으로 구현을 선택한다. KDoc은 이 방식이 그런 소스에 더 깔끔하고 관용적이라고 설명한다.

```
DATABASE=Postgres
DATABASE_HOST=localhost
```

`withResolveTypesCaseInsensitive()`를 함께 켜면 값, 판별 필드, object 이름으로 지정한 sealed 하위 타입 이름을 대소문자 구분 없이 해석한다.
