# 05. SQL 표현식과 집계, MULTISET

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: 컬럼 표현식, 조건식의 NULL 의미, 그룹 집계, FILTER, 윈도 함수, MULTISET 개요와 구현. 개별 함수 전체 목록, MULTISET 출력 형식의 반복 예제, 방언별 변환 표는 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/
- https://www.jooq.org/doc/3.21/manual/sql-building/conditional-expressions/
- https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/aggregate-functions/aggregate-grouping/
- https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/aggregate-functions/aggregate-filter/
- https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/window-functions/
- https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/multiset-value-constructor/

## 컬럼 표현식

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/

컬럼 표현식은 SQL의 여러 절에서 컬럼이나 계산 결과를 참조할 때 사용한다. jOOQ에서는 `Field<T>`로 표현하며, DSL 함수에서 만들거나 기존 컬럼 표현식을 바탕으로 조합할 수 있다.

```java
Field<String> field1 = BOOK.TITLE;
Field<String> field2 = trim(BOOK.TITLE);

Field<String> field4 = listAgg(BOOK.TITLE)
    .withinGroupOrderBy(BOOK.ID.asc())
    .over()
    .partitionBy(AUTHOR.ID);
```

첫 번째는 테이블 컬럼이고, 두 번째는 함수 호출이다. 세 번째처럼 정렬과 윈도 정의를 포함하는 복잡한 표현식도 구성할 수 있다.

## 조건식과 NULL

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/conditional-expressions/

조건식은 WHERE뿐 아니라 CASE, JOIN의 ON, HAVING, CONNECT BY, MERGE의 ON 등에도 사용한다.

SQL의 논릿값에는 참과 거짓 외에 `UNKNOWN`이 있다. NULL이 비교에 참여하면 많은 프로그래밍 언어의 비교와 다른 결과가 나온다.

| 비교 | 결과 |
| --- | --- |
| 임의의 값 `= NULL` | UNKNOWN |
| 임의의 값 `!= NULL` | UNKNOWN |
| `NULL = NULL` | UNKNOWN |
| `NULL != NULL` | UNKNOWN |

따라서 NULL과의 동등 비교를 일반 값의 비교처럼 해석해서는 안 된다. 원문은 NULL 처리를 단순하게 표현하는 수단으로 DISTINCT 술어에 관한 절을 안내한다.

## 그룹 집계

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/aggregate-functions/aggregate-grouping/

집계 함수는 여러 행으로 이루어진 그룹을 하나의 값으로 모은다. 그룹은 크게 세 방식으로 정해진다.

1. GROUP BY로 그룹을 명시한다.
2. GROUP BY 없이 쿼리 전체를 하나의 그룹으로 집계한다.
3. 집계 함수를 윈도 함수로 사용해 해당 윈도 안의 행을 집계한다.

### GROUP BY가 있는 경우

GROUP BY는 FROM의 결과를 그룹별로 다시 구성한다. 그룹을 구분하는 표현식과 각 그룹에 속한 행들의 집합이 생기며, 집계 함수는 그 집합을 대상으로 계산한다.

```sql
SELECT AUTHOR_ID, count(*)
FROM BOOK
GROUP BY AUTHOR_ID;
```

```java
create.select(BOOK.AUTHOR_ID, count())
      .from(BOOK)
      .groupBy(BOOK.AUTHOR_ID)
      .fetch();
```

01장의 샘플 데이터에서는 두 저자 모두 책이 2권이므로 결과는 다음과 같다.

| AUTHOR_ID | count |
| --- | --- |
| 1 | 2 |
| 2 | 2 |

GROUP BY보다 논리적으로 앞서는 FROM과 WHERE의 규칙은 바뀌지 않는다. 그 뒤의 HAVING, WINDOW, SELECT, ORDER BY에서는 그룹 기준 표현식으로 만들 수 있는 값이나 집계 결과를 참조한다.

예를 들어 저자별로 묶인 행에서 `BOOK.TITLE` 하나를 그대로 선택하면 어떤 책의 제목을 의미하는지 정할 수 없다. `LISTAGG`나 `ARRAY_AGG` 같은 집계 함수의 인자로 제목을 사용해야 한다.

### GROUP BY가 없는 경우

집계 함수가 있고 GROUP BY가 없으면 전체 데이터가 하나의 그룹이 된다. 다음 두 SQL은 같은 의미다.

```sql
SELECT count(*) FROM BOOK;
SELECT count(*) FROM BOOK GROUP BY ();
```

샘플 데이터에 ID가 1부터 4까지인 책 4권이 있으므로 다음 조회는 개수 4와 합계 10을 반환한다.

```java
create.select(count(), sum(BOOK.ID))
      .from(BOOK)
      .fetch();
```

이 경우에도 그룹 전체에서 하나로 정할 수 없는 `BOOK.TITLE`을 그대로 선택할 수는 없다. 반면 상수처럼 그룹의 개별 행에 의존하지 않는 표현식은 집계 결과와 함께 사용할 수 있다.

```java
create.select(count().plus(sum(BOOK.ID)).plus(1))
      .from(BOOK)
      .fetch();
```

샘플 데이터에서 계산 결과는 15다.

## 집계별 FILTER

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/aggregate-functions/aggregate-filter/

FILTER는 개별 집계 함수에 들어갈 행을 제한한다. 전체 행 수와 서로 다른 조건을 만족하는 행 수를 하나의 쿼리에서 계산할 때 유용하다. 집계 윈도 함수에도 사용할 수 있다.

```sql
SELECT
  count(*),
  count(*) FILTER (WHERE TITLE LIKE 'A%'),
  count(*) FILTER (WHERE TITLE LIKE '%A%')
FROM BOOK
```

```java
create.select(
          count(),
          count().filterWhere(BOOK.TITLE.like("A%")),
          count().filterWhere(BOOK.TITLE.like("%A%")))
      .from(BOOK);
```

원문의 샘플 결과는 차례대로 4, 1, 2다. GROUP BY를 추가하면 각 그룹 안에서 같은 집계를 수행한다.

원문은 FILTER를 지원하지 않는 방언에서 CASE 표현식으로 같은 의미를 구현하는 방식을 설명한다. 다음은 조건에 맞는 행만 1을 전달하고 나머지는 NULL로 두어, COUNT가 NULL을 세지 않는 성질을 사용하는 형태다.

```sql
count(CASE WHEN BOOK.TITLE LIKE 'A%' THEN 1 END)
```

공식 페이지의 방언별 자동 생성 표는 3.22로 생성되었다고 표시되어 있다. 이 번역은 그 표를 3.21 지원 목록으로 옮기지 않는다.

## 윈도 함수

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/window-functions/

윈도 함수는 현재 출력 행을 기준으로 정해진 행의 집합, 즉 윈도에 대해 집계값이나 순위를 계산한다. 다음 예제는 이동 평균과 누적 합을 함께 구한다.

```sql
SELECT
  id,
  avg(amount) OVER (
    ORDER BY id
    ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
  ),
  amount,
  sum(amount) OVER (ORDER BY id)
FROM (VALUES
  (1, 10.0),
  (2, 15.0),
  (3, 20.0),
  (4, 25.0),
  (5, 30.0),
  (6, 35.0)
) AS t (id, amount)
```

| id | 이동 평균 | amount | 누적 합 |
| --- | --- | --- | --- |
| 1 | 12.5 | 10.0 | 10.0 |
| 2 | 15.0 | 15.0 | 25.0 |
| 3 | 20.0 | 20.0 | 45.0 |
| 4 | 25.0 | 25.0 | 70.0 |
| 5 | 30.0 | 30.0 | 100.0 |
| 6 | 32.5 | 35.0 | 135.0 |

AVG의 윈도는 현재 행과 앞뒤 한 행이다. 첫 행과 마지막 행에서는 존재하는 행만 포함한다. SUM의 윈도는 이 예제에서 데이터의 시작부터 현재 행까지다.

윈도 계산의 범위는 PARTITION BY, ORDER BY, 프레임 절로 정한다. 이 절은 원문의 개요를 번역했으며 각 프레임과 순위 함수의 상세 규칙은 원문의 하위 문서에서 다룬다.

## MULTISET으로 중첩 컬렉션 만들기

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/column-expressions/multiset-value-constructor/

MULTISET 값 생성자는 여러 행을 반환하는 서브쿼리의 결과를 하나의 중첩 컬렉션 값으로 모은다. MULTISET의 요소에는 본래 위치 순서가 정의되어 있지 않지만, jOOQ는 MULTISET을 출력할 때 ORDER BY로 만든 순서를 유지하려고 한다.

원문은 모든 저자와 함께 각 저자의 책이 출판된 언어, 책을 판매하는 서점을 하나의 쿼리로 가져온다.

```java
var result = create.select(
    AUTHOR.FIRST_NAME,
    AUTHOR.LAST_NAME,
    multiset(
        selectDistinct(
            BOOK.language().CD,
            BOOK.language().DESCRIPTION)
        .from(BOOK)
        .where(BOOK.AUTHOR_ID.eq(AUTHOR.ID))
    ).as("books"),
    multiset(
        selectDistinct(BOOK_TO_BOOK_STORE.BOOK_STORE_NAME)
        .from(BOOK_TO_BOOK_STORE)
        .where(BOOK_TO_BOOK_STORE.tBook().AUTHOR_ID.eq(AUTHOR.ID))
    ).as("book_stores"))
    .from(AUTHOR)
    .orderBy(AUTHOR.ID)
    .fetch();
```

이 절의 예제는 원문에 있는 생성 경로 메서드와 `BOOK_STORE_NAME` 컬럼을 그대로 사용한다. 01장의 기본 DDL만으로 생성한 코드와는 이름이 다를 수 있다.

결과의 각 행에는 저자 이름과 두 개의 중첩 결과가 들어간다. 타입을 모두 쓰면 다음 구조가 된다.

```java
Result<Record4<
    String,
    String,
    Result<Record2<String, String>>,
    Result<Record1<String>>
>> result;
```

이처럼 결과 타입이 길어질 때 Java의 `var`가 유용하다. 중첩 결과를 DTO 트리로 바꿀 때는 `RecordMapper`와 쿼리별 변환기를 함께 사용할 수 있다.

### 구현 방식

MULTISET을 직접 지원하지 않는 방언에서는 SQL/JSON이나 SQL/XML로 에뮬레이션한다. 데이터베이스가 반환한 JSON 또는 XML은 jOOQ의 `Result`와 `Record` 계층으로 다시 파싱된다.

원문에 나온 PostgreSQL 구현은 JSON 객체 대신 배열 안에 배열을 넣는 표현을 사용한다. 객체보다 적은 공간을 사용하고, 중복 컬럼 이름을 다룰 수 있으며, 위치가 정해진 배열 요소를 인덱스로 조회할 수 있다는 이유다.

직렬화 방식은 기본적으로 jOOQ가 선택하며 `Settings.emulateMultiset`으로 변경할 수 있다.

| 설정값 | 의미 |
| --- | --- |
| `DEFAULT` | jOOQ가 중첩 컬렉션의 직렬화 방식 선택 |
| `XML` | XML 사용 |
| `JSON` | JSON 사용 |
| `JSONB` | JSONB 사용 |
| `NATIVE` | 네이티브 구문 생성 |

설정값을 선택할 수 있다는 사실이 모든 데이터베이스가 모든 방식을 지원한다는 뜻은 아니다. 개별 방언의 동작은 사용 중인 버전의 문서에서 확인한다.
