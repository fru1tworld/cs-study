# 06. 데이터 변경과 배치 실행

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: INSERT VALUES, INSERT RETURNING, UPDATE, DELETE, JDBC 배치. 중복 JDBC 구현 예제와 방언별 자동 생성 표는 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/insert-statement/insert-values/
- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/insert-statement/insert-returning/
- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/update-statement/
- https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/delete-statement/
- https://www.jooq.org/doc/3.21/manual/sql-execution/batch-execution/

## INSERT VALUES

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/insert-statement/insert-values/

INSERT에 넣을 행은 VALUES 생성자로 제공하거나 SELECT 결과로 제공할 수 있다. 다음은 VALUES로 한 행을 넣는 예제다.

```sql
INSERT INTO AUTHOR
  (ID, FIRST_NAME, LAST_NAME)
VALUES
  (100, 'Hermann', 'Hesse');
```

```java
create.insertInto(AUTHOR,
          AUTHOR.ID, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .values(100, "Hermann", "Hesse")
      .execute();
```

명시적인 차수가 22 이하이면 VALUES의 인자에도 타입 안전성이 적용된다. 다음 코드에서는 첫 컬럼이 Integer이므로 문자열을 넣으면 컴파일되지 않는다.

```java
InsertValuesStep3<AuthorRecord, Integer, String, String> step =
    create.insertInto(
        AUTHOR, AUTHOR.ID, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME
    );

step.values("A", "B", "C");
// 첫 번째 인자의 기대 타입은 Integer이므로 컴파일되지 않는다.
```

### 여러 행 넣기

여러 행을 넣을 때는 `values()`를 반복한다.

```java
create.insertInto(AUTHOR,
          AUTHOR.ID, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .values(100, "Hermann", "Hesse")
      .values(101, "Alfred", "Döblin")
      .execute();
```

하나의 VALUES 절에 여러 행을 넣는 구문을 지원하지 않는 데이터베이스에서는 원문에 설명된 것처럼 INSERT SELECT와 UNION ALL 등으로 에뮬레이션할 수 있다.

행의 목록을 동적으로 만들었다면 `valuesOfRows()`나 `valuesOfRecords()`를 사용할 수 있다.

```java
List<Record3<Integer, String, String>> records = ...;

create.insertInto(AUTHOR,
          AUTHOR.ID, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .valuesOfRecords(records)
      .execute();
```

이 코드는 `records`를 이미 구성했다는 전제의 원문 코드 조각이다.

## INSERT 결과 반환

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/insert-statement/insert-returning/

PostgreSQL은 INSERT RETURNING을 직접 지원한다. 다른 데이터베이스에서는 지원 구문이나 JDBC의 `getGeneratedKeys()` 등을 통해 생성된 값을 가져온다.

다음은 새 저자를 넣고 생성된 ID를 조회하는 예제다. 해당 스키마에서 ID가 자동 생성된다는 전제가 있다.

```java
Record record =
create.insertInto(AUTHOR, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .values("Charlotte", "Roche")
      .returningResult(AUTHOR.ID)
      .fetchOne();

System.out.println(record.getValue(AUTHOR.ID));
```

일부 데이터베이스에서는 여러 행을 넣으면서 여러 컬럼을 반환받을 수도 있다. 트리거가 만든 값도 요청할 수 있다.

```java
Result<?> result =
create.insertInto(AUTHOR, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
      .values("Johann Wolfgang", "von Goethe")
      .values("Friedrich", "Schiller")
      .returningResult(AUTHOR.ID, AUTHOR.CREATION_DATE)
      .fetch();
```

`CREATION_DATE`는 이 예제의 스키마에 있는 컬럼으로, 01장의 기본 DDL에는 없다.

생성된 키 반환을 충분히 지원하지 않는 데이터베이스에서는 IDENTITY 값을 읽기 위해 추가 SELECT가 필요할 수 있다. 원문은 이런 데이터베이스에서 생성 ID를 올바르게 반환하지 못하면 경쟁 조건이 발생할 수 있다고 설명한다. 다중 행과 임의 컬럼 반환을 모든 방언에서 동일하게 보장한다고 해석해서는 안 된다.

공식 페이지의 방언별 변환 표에는 3.22로 생성되었다는 표시가 있으므로 이 파일에서는 생략했다.

## UPDATE

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/update-statement/

UPDATE는 테이블에 이미 있는 한 행 또는 여러 행의 값을 바꾼다. 원문의 기본 예제는 하나의 테이블을 대상으로 한다.

```sql
UPDATE AUTHOR
SET FIRST_NAME = 'Hermann',
    LAST_NAME = 'Hesse'
WHERE ID = 3;
```

```java
create.update(AUTHOR)
      .set(AUTHOR.FIRST_NAME, "Hermann")
      .set(AUTHOR.LAST_NAME, "Hesse")
      .where(AUTHOR.ID.eq(3))
      .execute();
```

SET에 변경할 값을 지정하고 WHERE로 대상을 제한한 뒤 `execute()`로 실행한다. UPDATE의 개별 절과 데이터베이스별 확장은 원문의 하위 문서에서 다룬다.

## DELETE

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/sql-statements/delete-statement/

DELETE는 테이블에서 행을 제거한다. 다음은 ID가 100인 저자를 삭제하는 예제다.

```sql
DELETE AUTHOR
WHERE ID = 100;
```

```java
create.delete(AUTHOR)
      .where(AUTHOR.ID.eq(100))
      .execute();
```

SQL 코드의 문법은 원문을 유지했다. jOOQ 코드는 설정된 방언에 맞춰 SQL을 렌더링한다.

## JDBC 배치 실행

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/batch-execution/

JDBC 배치에는 두 가지 기본 형태가 있다. 여러 쿼리를 모아 실행하거나, 하나의 쿼리에 서로 다른 바인드 값을 넣어 반복 실행한다. jOOQ도 두 형태를 지원한다.

### 여러 쿼리 묶기

```java
create.batch(
    create.insertInto(AUTHOR, ID, FIRST_NAME, LAST_NAME)
          .values(1, "Erich", "Gamma"),
    create.insertInto(AUTHOR, ID, FIRST_NAME, LAST_NAME)
          .values(2, "Richard", "Helm"),
    create.insertInto(AUTHOR, ID, FIRST_NAME, LAST_NAME)
          .values(3, "Ralph", "Johnson"),
    create.insertInto(AUTHOR, ID, FIRST_NAME, LAST_NAME)
          .values(4, "John", "Vlissides")
).execute();
```

위의 `ID`, `FIRST_NAME`, `LAST_NAME`은 원문처럼 AUTHOR의 필드를 정적 import한 것으로 읽는다.

### 하나의 쿼리에 값을 반복 바인딩하기

```java
create.batch(
    create.insertInto(AUTHOR, ID, FIRST_NAME, LAST_NAME)
          .values((Integer) null, null, null)
)
.bind(1, "Erich", "Gamma")
.bind(2, "Richard", "Helm")
.bind(3, "Ralph", "Johnson")
.bind(4, "John", "Vlissides")
.execute();
```

이 방식에서는 최초 쿼리에도 임시 바인드 값을 넣어야 한다. 원문의 예제는 null을 사용한다. 이후 `bind()` 호출의 인자에는 jOOQ의 타입 안전성이 제공되지 않는다는 점에 주의한다. 타입 검사가 적용되는 `values()`와 같은 수준의 보장으로 읽어서는 안 된다.
