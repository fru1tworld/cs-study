# 09. Kotlin 연동과 실행 설정

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: Kotlin 기본 사용, ResultQuery 컬렉터, BOOLEAN·ARRAY·JSON 확장, 코루틴, 리액티브 조회, 실행 리스너. 의존성은 Gradle Kotlin DSL을 발췌했고, 실행 리스너는 통계 수집 예제를 수록했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/getting-started/jooq-and-kotlin/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-resultquery-collectors/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-boolean-fields/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-array-access/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-json-access/
- https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-coroutines/
- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/reactive-fetching/
- https://www.jooq.org/doc/3.21/manual/sql-execution/execute-listeners/

## Kotlin에서 jOOQ 사용하기

> 원문: https://www.jooq.org/doc/3.21/manual/getting-started/jooq-and-kotlin/

jOOQ는 Kotlin에서 그대로 사용할 수 있다. 문장 끝의 세미콜론을 생략하거나 지역 변수의 타입 추론을 사용하는 등 Kotlin의 언어 기능도 함께 활용할 수 있다.

다음은 원문의 Kotlin 예제에서 쿼리 부분을 발췌한 것이다. `ctx`는 이미 연결을 설정한 `DSLContext`이고, `AUTHOR`와 `BOOK`은 생성된 테이블이다.

```kotlin
val a = AUTHOR
val b = BOOK

ctx.select(a.FIRST_NAME, a.LAST_NAME, b.TITLE)
   .from(a)
   .join(b).on(a.ID.eq(b.AUTHOR_ID))
   .orderBy(1, 2, 3)
   .forEach {
       println("${it[b.TITLE]} by ${it[a.FIRST_NAME]} ${it[a.LAST_NAME]}")
   }
```

Kotlin의 대괄호 접근은 `get()`·`set()` 호출에 대응한다. 따라서 레코드 값을 `it[b.TITLE]`처럼 읽을 수 있다.

연산자 오버로딩도 일부 활용할 수 있다. 예를 들어 `a + b`는 `a.plus(b)`로 변환되고, jOOQ는 이런 표현에 필요한 메서드를 제공한다.

다만 Kotlin의 모든 연산자가 SQL 조건을 만드는 것은 아니다. `==`는 `equals()`로, `>=` 같은 비교는 `compareTo()`와 정수 비교로 연결된다. 이런 동작은 SQL 조건을 구성하는 jOOQ의 fluent API에 맞지 않는다. 원문의 조인 예제가 `a.ID.eq(b.AUTHOR_ID)`를 사용하는 이유도 여기에 있다.

## Kotlin 확장 모듈

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/

`jooq-kotlin`은 Kotlin의 추가 언어 기능을 활용하는 확장을 제공한다. 기본 jOOQ API도 Kotlin을 고려해 설계되어 있으므로, 이 모듈이 없어도 앞 절의 기본 사용은 가능하다.

조회 시점의 공식 Open Source Edition 의존성 예제는 다음과 같다.

```kotlin
dependencies {
    implementation("org.jooq:jooq-kotlin:3.21.9")
}
```

상용·평가판은 에디션과 JDK 지원 범위에 따라 그룹이 다르다. Maven Central에는 Open Source Edition이 배포된다. 02장에서 생성기 설정과 의존성의 역할을 함께 설명한다.

확장 함수는 `org.jooq.kotlin` 패키지에서 제공된다. 코드 조각을 실제 파일에서 사용할 때는 해당 확장을 import해야 한다.

## ResultQuery 컬렉터

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-resultquery-collectors/

jOOQ의 `Records`에는 결과를 컬렉션으로 모으는 Collector가 있다. 예를 들어 정확히 두 컬럼을 선택한 결과는 첫 번째 컬럼을 키, 두 번째 컬럼을 값으로 하는 맵으로 모을 수 있다.

```kotlin
val map: Map<Int, String> =
    create.select(LANGUAGE.ID, LANGUAGE.CD)
          .from(LANGUAGE)
          .collect(intoMap())
```

이 컬렉터는 두 컬럼으로 이루어진 결과 타입을 사용하므로, 아무 형태의 쿼리 결과에나 같은 방식으로 적용되지 않는다.

Kotlin 확장 모듈은 이를 더 간결하게 호출하는 함수를 제공한다.

```kotlin
val map: Map<Int, String> =
    create.select(LANGUAGE.ID, LANGUAGE.CD)
          .from(LANGUAGE)
          .fetchMap()
```

원문에 제시된 확장 함수는 다음과 같다.

| 확장 함수 | 결과 |
| --- | --- |
| `fetchArray()` | 한 컬럼의 값을 배열로 수집 |
| `fetchList()` | 한 컬럼의 값을 List로 수집 |
| `fetchSet()` | 한 컬럼의 값을 Set으로 수집 |
| `fetchMap()` | 두 컬럼을 키와 값으로 사용해 Map으로 수집 |
| `fetchGroups()` | 두 컬럼을 키와 값으로 사용해 `Map<K, List<V>>`로 수집 |

## BOOLEAN 표현식

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-boolean-fields/

BOOLEAN 컬럼인 `Field<Boolean>`과 조건식인 `Condition`은 여러 위치에서 서로 바꾸어 사용할 수 있다. 하지만 BOOLEAN 컬럼에 논리 연산을 적용할 때는 다음처럼 변환이 필요한 경우가 있다.

```kotlin
condition(BOOLEAN_COLUMN1).and(BOOLEAN_COLUMN2)
```

Kotlin 확장은 `Field<Boolean>`에도 `and`, `or`, `not`을 제공한다.

```kotlin
BOOLEAN_COLUMN1.and(BOOLEAN_COLUMN2)
```

이 확장은 내부적으로 SQL 조건을 구성한다. 애플리케이션의 Boolean 값을 계산하는 Kotlin 연산과 구분해서 읽는다.

## ARRAY와 JSON 접근

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-array-access/

배열 요소 접근은 `arrayGet()`으로 표현할 수 있다. Kotlin 확장은 SQL 배열 표현식에 `get` 연산자를 제공하므로 대괄호로 쓸 수 있다.

```kotlin
create.select(array(1, 2)[1]).fetch()
```

원문에서 이에 대응하는 SQL은 다음과 같다.

```sql
SELECT (ARRAY[1, 2])[1]
```

이 대괄호는 Kotlin의 메모리 내 배열을 조회하는 것이 아니라 SQL 배열 요소 접근을 구성한다.

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-json-access/

JSON 배열의 요소와 JSON 객체의 속성도 인덱스 또는 이름으로 접근할 수 있다. 확장은 `jsonGetElement()`와 `jsonGetAttribute()`를 대괄호 문법으로 연결한다.

```kotlin
create.select(
    jsonArray(value(1), value(2))[1],
    jsonObject("a", value(1))["a"]
).fetch()
```

JSON과 JSONB 컬럼을 대상으로 하며, 실제 SQL 문법은 데이터베이스에 맞게 렌더링된다.

## 코루틴 지원

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/kotlin-sql-building/kotlin-coroutines/

jOOQ 3.17부터 `jooq-kotlin-coroutines`는 Reactive Streams API와 코루틴 API 사이를 연결한다.

```kotlin
dependencies {
    implementation("org.jooq:jooq-kotlin:3.21.9")
    implementation("org.jooq:jooq-kotlin-coroutines:3.21.9")
}
```

다음은 원문의 ACTOR 예제다. ACTOR 테이블과 `ActorRecord`는 이 절의 스키마에서 생성된 것으로, 01장의 책 데이터베이스와 별개다.

```kotlin
suspend fun findActor(id: Long): ActorRecord? {
    return create
        .selectFrom(ACTOR)
        .where(ACTOR.ACTOR_ID.eq(id))
        .awaitFirstOrNull()
}
```

`awaitFirstOrNull()`은 `kotlinx-coroutines-reactive`에서 제공하는 확장으로, Publisher의 결과를 중단 함수에서 받을 수 있게 한다.

트랜잭션에는 `org.jooq.kotlin.coroutines.transactionCoroutine()` 확장을 사용할 수 있다.

```kotlin
suspend fun insertActorTransaction(): ActorRecord {
    return ctx.transactionCoroutine(::insertActor)
}

suspend fun insertActor(c: Configuration): ActorRecord = c.dsl()
    .insertInto(ACTOR)
    .columns(ACTOR.ACTOR_ID, ACTOR.FIRST_NAME, ACTOR.LAST_NAME)
    .values(201L, "A", "A")
    .returning()
    .awaitFirst()
```

트랜잭션 함수가 받은 `Configuration`에서 `dsl()`을 가져와 쿼리를 실행한다. 트랜잭션 내부 설정의 의미는 08장과 같다.

### 코루틴과 논블로킹 실행

jOOQ는 기본적으로 JDBC 위에서도 Reactive Streams API를 구현하지만, 그 경우 기반 JDBC 작업은 블로킹 방식이다. 코루틴으로 결과를 받는다고 해서 JDBC 드라이버가 논블로킹으로 바뀌지는 않는다.

원문은 실제로 논블로킹 실행이 필요한 경우 R2DBC 드라이버 사용을 고려하도록 안내한다.

## 리액티브 조회

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/reactive-fetching/

jOOQ 쿼리는 JDK의 `Flow.Publisher`나 Reactive Streams의 Publisher 같은 API를 구현한다. Reactor를 사용할 때는 쿼리를 Flux나 Mono에 넣을 수 있다.

```java
List<String> authors =
Flux.from(
        create.select(AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
              .from(AUTHOR)
    )
    .map(r -> r.get(AUTHOR.FIRST_NAME) + " " + r.get(AUTHOR.LAST_NAME))
    .collectList()
    .block();
```

원문의 이 예제는 마지막에 `block()`으로 목록을 기다린다. 코드가 Flux를 사용한다는 이유만으로 전체 호출 경로가 논블로킹이라고 읽어서는 안 된다.

jOOQ에 R2DBC의 `Connection` 또는 `ConnectionFactory`를 제공하면 Publisher는 R2DBC 드라이버를 통해 논블로킹으로 쿼리를 실행한다. JDBC 연결을 제공한 경우에는 기반 연결에서 블로킹 작업을 수행한다.

## ExecuteListener

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/execute-listeners/

`ExecuteListener`는 쿼리, 루틴, 결과 집합의 렌더링·준비·바인딩·실행·조회 단계에 참여하는 이벤트 리스너다. 로깅, 디버깅, 프로파일링, 통계 수집 등에 사용할 수 있다. 고급 구현은 적절한 단계에서 사용자 정의 Connection, PreparedStatement, ResultSet을 제공할 수도 있다.

다음은 실행 종류별 횟수를 세는 원문 예제의 핵심 부분이다.

```java
public class StatisticsListener implements ExecuteListener {
    private static final long serialVersionUID = 7399239846062763212L;

    public static final Map<ExecuteType, Integer> STATISTICS =
        new ConcurrentHashMap<>();

    @Override
    public void start(ExecuteContext ctx) {
        STATISTICS.compute(ctx.type(), (k, v) -> v == null ? 1 : v + 1);
    }
}
```

리스너는 Configuration에 제공자를 등록해 사용한다.

```java
Configuration configuration =
    new DefaultConfiguration().set(connection).set(dialect);

configuration.set(
    new DefaultExecuteListenerProvider(new StatisticsListener())
);

DSLContext create = DSL.using(configuration);
```

공유 설정을 초기화한 뒤에는 변경하지 않는다는 03장의 스레드 공유 규칙도 함께 적용한다. 원문에는 SQL 출력과 WHERE 없는 UPDATE·DELETE 탐지 예제도 있지만, 이 파일에서는 실행 생명주기와 등록 방법을 보여주는 통계 예제만 수록했다.
