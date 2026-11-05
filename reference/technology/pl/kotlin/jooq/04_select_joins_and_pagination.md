# 04. SELECT와 조인, 페이지네이션

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: SELECT 개요, 단일 테이블 조회, JOIN 구성, SEEK 페이지네이션. 각 SELECT 절과 조인 종류의 전체 레퍼런스는 포함하지 않는다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/
- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/join-clause/
- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/seek-clause/

## SELECT 문

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/

단순히 기본 키로 행 전체를 가져오는 CRUD를 넘어가면, 필요한 컬럼과 계산식을 선택해 새로운 형태의 레코드를 만들게 된다. jOOQ는 이런 프로젝션을 SQL과 비슷한 방식으로 표현한다.

다음은 원문이 여러 SELECT 절을 함께 보여주기 위해 사용한 예제다. 2011년을 기준으로 최근 3년 동안 독일어 책을 5권 넘게 쓴 저자를 조회하고, 성으로 정렬한 뒤 두 번째와 세 번째 행을 가져온다. 마지막으로 이후 갱신을 위해 행을 잠근다.

이 예제의 `BOOK.LANGUAGE`는 해당 원문에서 가정한 컬럼이다. 01장의 기본 DDL에 있는 `LANGUAGE_ID`와 동일한 식별자는 아니다.

```sql
SELECT AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME, COUNT(*)
FROM AUTHOR
JOIN BOOK ON AUTHOR.ID = BOOK.AUTHOR_ID
WHERE BOOK.LANGUAGE = 'DE'
AND BOOK.PUBLISHED_IN > 2008
GROUP BY AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME
HAVING COUNT(*) > 5
ORDER BY AUTHOR.LAST_NAME ASC NULLS FIRST
LIMIT 2
OFFSET 1
FOR UPDATE
```

이에 대응하는 jOOQ 코드는 다음과 같다.

```java
DSLContext create = DSL.using(connection, dialect);

create.select(AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME, count())
      .from(AUTHOR)
      .join(BOOK).on(BOOK.AUTHOR_ID.eq(AUTHOR.ID))
      .where(BOOK.LANGUAGE.eq("DE"))
      .and(BOOK.PUBLISHED_IN.gt(2008))
      .groupBy(AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .having(count().gt(5))
      .orderBy(AUTHOR.LAST_NAME.asc().nullsFirst())
      .limit(2)
      .offset(1)
      .forUpdate()
      .fetch();
```

이 코드는 각 절의 구성 방식을 한 번에 보여주는 원문 예제다. 집계와 잠금 구문의 조합을 포함하므로 모든 데이터베이스에서 그대로 실행되는 공통 SQL로 읽어서는 안 된다.

### 단일 테이블의 레코드 조회

테이블에 대응하는 `TableRecord`나 `UpdatableRecord`를 가져올 때는 `selectFrom()`을 사용할 수 있다.

```java
public <R extends Record> SelectWhereStep<R> selectFrom(Table<R> table);
```

이 메서드는 전달한 테이블에 알려진 모든 `TableField`를 선택하고, 결과의 레코드 타입을 그 테이블의 타입으로 고정한다.

```java
BookRecord book = create.selectFrom(BOOK)
                        .where(BOOK.LANGUAGE.eq("DE"))
                        .orderBy(BOOK.TITLE)
                        .fetchAny();
```

결과 타입을 고정했으므로 이 API에서는 SELECT 목록을 바꾸거나 JOIN을 추가할 수 없다. 여러 테이블을 조합하거나 특정 컬럼만 선택해야 한다면 `select(...).from(...)`으로 시작한다.

## JOIN 구성

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/join-clause/

jOOQ는 표준 SQL과 데이터베이스별 조인 구문을 여러 형태로 지원한다. `Table`에서 조인할 수도 있고, 편의상 FROM 절 바로 뒤에서 조인할 수도 있다.

```java
Result<?> result = create.select()
    .from(AUTHOR.join(BOOK)
                .on(BOOK.AUTHOR_ID.eq(AUTHOR.ID)))
    .fetch();
```

```java
Result<?> result = create.select()
    .from(AUTHOR)
    .join(BOOK)
    .on(BOOK.AUTHOR_ID.eq(AUTHOR.ID))
    .fetch();
```

두 코드는 같은 SQL을 만든다. 테이블 객체에서 직접 조인을 구성하면 조인 표현식 자체를 중첩할 수 있다.

```sql
SELECT *
FROM AUTHOR
LEFT OUTER JOIN (
    BOOK JOIN BOOK_TO_BOOK_STORE
    ON BOOK_TO_BOOK_STORE.BOOK_ID = BOOK.ID
)
ON BOOK.AUTHOR_ID = AUTHOR.ID
```

위 SQL은 먼저 책과 서점별 재고를 내부 조인한 뒤, 그 결과를 저자 테이블과 외부 조인한다. jOOQ에서도 괄호에 대응하는 테이블 표현식을 먼저 구성한다.

```java
create.select()
      .from(AUTHOR
          .leftOuterJoin(BOOK
              .join(BOOK_TO_BOOK_STORE)
              .on(BOOK_TO_BOOK_STORE.BOOK_ID.eq(BOOK.ID)))
          .on(BOOK.AUTHOR_ID.eq(AUTHOR.ID)))
      .fetch();
```

조인 조건은 `Condition` 객체다. 조건식과 테이블 표현식을 독립적으로 구성하는 방식은 03장의 동적 SQL에도 그대로 적용된다.

## SEEK 페이지네이션

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/select-statement/seek-clause/

OFFSET 페이지네이션은 원하는 위치에 도달할 때까지 앞의 행을 건너뛴다. 페이지 번호가 커지면 데이터베이스가 건너뛰어야 할 행도 많아져 성능 문제가 생길 수 있다.

키셋 페이지네이션은 이전 페이지의 마지막 행을 기준으로 그다음 행을 가져온다. jOOQ는 이를 `seek()`로 표현한다. `SEEK`는 실제 SQL에 있는 절이 아니라 jOOQ가 제공하는 합성 구문이다.

원문은 `VALUE`와 `ID`로 정렬된 데이터에서 이전 페이지의 마지막 값이 각각 2와 533인 경우를 사용한다.

```sql
SELECT id, value
FROM t
WHERE (value, id) > (2, 533)
ORDER BY value, id
LIMIT 5
```

jOOQ에서는 다음처럼 작성한다.

```java
DSL.using(configuration)
   .select(T.ID, T.VALUE)
   .from(T)
   .orderBy(T.VALUE, T.ID)
   .seek(lastValue, lastId)
   .limit(5)
   .fetch();
```

이 예제에서 `lastValue = 2`, `lastId = 533`이다. `seek()`의 인자는 SELECT 목록 순서가 아니라 정렬 기준인 `T.VALUE`, `T.ID` 순서에 대응한다.

원문 데이터에서 결과는 다음과 같다.

| ID | VALUE |
| --- | --- |
| 640 | 2 |
| 776 | 2 |
| 815 | 2 |
| 947 | 2 |
| 37 | 3 |

`seek()`를 사용하면 페이지 경계를 나타내는 조건을 일반 검색 조건과 분리할 수 있다. 타입 검사도 적용되며, 행 값 비교를 지원하지 않는 데이터베이스에서는 jOOQ가 해당 조건을 에뮬레이션한다.

SEEK와 OFFSET은 함께 사용할 수 없다. 원문의 예제는 이전 페이지 마지막 행의 정렬 값을 이미 알고 있다는 전제로 작성되었다.
