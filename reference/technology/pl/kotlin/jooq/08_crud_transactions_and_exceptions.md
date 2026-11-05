# 08. CRUD와 트랜잭션, 예외 처리

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: UpdatableRecord의 기본 CRUD, store, 낙관적 잠금, 트랜잭션 범위와 롤백, 예외 분류. Spring TransactionProvider 전체 구현과 중복 리액티브 예제는 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/simple-crud/
- https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/simple-crud/crud-store/
- https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/optimistic-locking/
- https://www.jooq.org/doc/3.21/manual/sql-execution/transaction-management/
- https://www.jooq.org/doc/3.21/manual/sql-execution/exception-handling/

## UpdatableRecord

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/simple-crud/

코드 생성기는 기본 키가 있는 테이블에 대해 `UpdatableRecord` 구현체를 생성한다. 기본적인 조회 과정에서 이 레코드는 자신을 만든 `Configuration`에 연결된다. 레코드가 설정을 내부 참조하므로, 이후 레코드 메서드에서 같은 설정을 사용해 데이터베이스 작업을 실행할 수 있다.

```java
void refresh() throws DataAccessException;
int store() throws DataAccessException;
int delete() throws DataAccessException;
```

`refresh()`는 데이터베이스에서 값을 다시 읽고, `store()`는 INSERT 또는 UPDATE를 수행하며, `delete()`는 행을 삭제한다.

## store의 동작

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/simple-crud/crud-store/

일반적으로 새 레코드는 INSERT하고, 데이터베이스에서 가져온 레코드는 UPDATE한다. 다음은 원문의 예제다. 생성 ID와 필수 컬럼의 기본값 등은 해당 예제의 스키마가 제공한다고 가정한다.

```java
BookRecord book1 = create.newRecord(BOOK);

book1.setTitle("1984");
book1.store();

book1.setPublishedIn(1948);
book1.store();

Integer id = book1.getId();

BookRecord book2 = create.fetchOne(BOOK, BOOK.ID.eq(id));
book2.setTitle("Animal Farm");
book2.store();
```

처음 `store()`를 호출하면 INSERT한다. 같은 레코드의 출판 연도를 바꾼 뒤 다시 저장하면 UPDATE한다. 데이터베이스에서 읽어 온 `book2`도 갱신 대상으로 취급된다.

원문은 저장 동작의 다음 특징을 설명한다.

- INSERT와 UPDATE에는 수정된 값만 설정하므로, INSERT에서 지정하지 않은 컬럼에는 데이터베이스 기본값이 적용될 수 있다.
- INSERT 후에는 생성된 키를 레코드에 다시 가져오려고 시도한다.
- 생성 키뿐 아니라 전체 레코드를 다시 읽도록 설정할 수도 있다.
- POJO에서 새로 만든 레코드는 새 데이터로 간주하므로 INSERT를 시도한다.
- 낙관적 잠금을 켜면 읽은 뒤 데이터가 바뀐 경우 저장에 실패할 수 있다.

첫 번째 예제를 01장의 기본 DDL에서 그대로 실행하면 필수 컬럼이 부족하다. 원문 코드가 보여주는 것은 store의 상태별 동작이며, 모든 제약을 채운 독립 INSERT 예제가 아니다.

## 낙관적 잠금

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/crud-with-updatablerecords/optimistic-locking/

`executeWithOptimisticLocking`을 켜면 레코드를 읽은 뒤 다른 작업이 변경했는지 확인하면서 CRUD를 수행할 수 있다.

버전이나 타임스탬프에 대한 추가 정보가 없는 기본 방식에서는 UPDATE 또는 DELETE 전에 SELECT FOR UPDATE로 행을 읽고 잠근다. 그 값을 레코드가 기억하는 값과 비교한 뒤 변경 작업을 수행한다. INSERT는 이 설정의 영향을 받지 않는다.

읽은 뒤 행이 수정·삭제되었거나, 데이터베이스에서 읽지 않은 버전 없는 레코드에 낙관적 잠금을 적용하면 `DataChangedException`이 발생할 수 있다.

```java
DSLContext optimistic = DSL.using(
    connection,
    SQLDialect.ORACLE,
    new Settings().withExecuteWithOptimisticLocking(true)
);

BookRecord book1 = optimistic.fetchOne(BOOK, BOOK.ID.eq(5));
BookRecord book2 = optimistic.fetchOne(BOOK, BOOK.ID.eq(5));

book1.setTitle("Animal Farm");
book1.store();

book2.setTitle("1984");
book2.store();
```

이 예제는 ID가 5인 책이 존재한다고 가정한다. 첫 번째 저장이 제목을 바꾸므로, 이전 제목을 기억하는 두 번째 레코드의 저장은 실패한다.

### TIMESTAMP 또는 VERSION 사용

생성기에서 수정 시각 컬럼이나 버전 카운터 컬럼을 지정할 수 있다. 이런 정보가 있으면 추가 SELECT FOR UPDATE 대신 UPDATE·DELETE의 WHERE 절에서 해당 값이 유지되어 있는지 확인한다.

TIMESTAMP 방식에서는 jOOQ의 `store()`가 수정 시각을 생성한다. VERSION 방식에서는 숫자 버전을 저장할 때 증가시킨다. 애플리케이션이 사용하는 레코드 API는 동일하지만, 충돌 확인을 위한 SQL이 달라진다.

## 트랜잭션 관리

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/transaction-management/

jOOQ는 JDBC, Spring, Jakarta EE 등 기존 트랜잭션 모델과 함께 사용할 수 있다. JDBC 연결의 commit·rollback을 직접 호출하거나, 데이터베이스의 트랜잭션 문장을 실행하거나, jOOQ가 제공하는 트랜잭션 API를 사용할 수도 있다.

원문은 Spring Boot의 jOOQ starter가 Spring 트랜잭션을 인식하는 데이터 소스를 미리 구성한다고 설명한다. jOOQ의 트랜잭션 API는 이런 관리 방식을 반드시 대체하기 위한 기능이 아니라, 프로그램에서 트랜잭션 범위를 표현하는 편의 API다.

다음은 저자를 생성한 뒤 같은 트랜잭션에서 책 두 권을 추가하는 원문 예제다.

```java
create.transaction((Configuration trx) -> {
    AuthorRecord author =
    trx.dsl()
       .insertInto(AUTHOR, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
       .values("George", "Orwell")
       .returning()
       .fetchOne();

    trx.dsl()
       .insertInto(BOOK, BOOK.AUTHOR_ID, BOOK.TITLE)
       .values(author.getId(), "1984")
       .values(author.getId(), "Animal Farm")
       .execute();

    // 정상적으로 범위를 벗어나면 커밋한다.
});
```

이 예제 역시 ID와 생략한 필수 컬럼이 생성되거나 기본값을 가진다는 전제다.

### 트랜잭션 안의 설정 사용

콜백이 받은 `trx`는 트랜잭션에 맞게 파생된 설정이다. 트랜잭션 내부 쿼리는 이 설정에서 얻은 `DSLContext`를 사용한다.

```java
create.transaction((Configuration trx) -> {
    DSLContext ctx = trx.dsl();

    ctx.insertInto(...);
    ctx.insertInto(...);
});
```

위 코드는 설정의 사용 위치만 보여주는 원문의 축약 예제다. 바깥 `create`를 그대로 사용하면 트랜잭션 제공자의 구현에 따라 의도한 범위에 참여하지 않을 수 있다.

일부 ThreadLocal 기반 제공자는 외부의 전역 `DSLContext` 참조를 허용한다. 하지만 jOOQ의 API는 반드시 지역 설정을 사용해야 하는 제공자도 지원하므로, 특정 구현의 동작을 모든 환경의 보장으로 가정하지 않는다.

### 롤백과 중첩 트랜잭션

블로킹 트랜잭션 코드에서 처리되지 않은 예외가 발생하거나 리액티브 스트림에서 처리되지 않은 오류가 발생하면 해당 트랜잭션 범위의 시작으로 롤백한다. Java의 checked exception과 unchecked exception을 모두 포함한다.

설정한 `TransactionProvider`가 중첩을 지원하면 트랜잭션을 중첩할 수 있다. 기본 `DefaultTransactionProvider`는 JDBC Savepoint로 이를 구현한다. 내부 트랜잭션의 성공이 곧 외부 트랜잭션 전체의 커밋을 의미하지는 않는다.

원문의 중첩 예제는 내부 작업의 예외를 외부 범위에서 받은 뒤, 오류의 성격에 따라 외부 트랜잭션까지 롤백할지를 결정한다. 외부 범위 밖으로 예외를 다시 던지면 외부 트랜잭션도 롤백된다.

### 결과를 반환하는 트랜잭션

반환값이 필요하면 `transactionResult()`를 사용한다.

```java
int updateCount = create.transactionResult(configuration -> {
    int result = 0;
    DSLContext ctx = DSL.using(configuration);

    result += ctx.insertInto(AUTHOR, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
                 .values("John", "Doe")
                 .execute();
    result += ctx.insertInto(AUTHOR, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME)
                 .values("Jane", "Doe")
                 .execute();

    return result;
});
```

필요하면 사용자 정의 `TransactionProvider`를 설정해 기본 동작을 교체할 수 있다.

## 예외 처리

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/exception-handling/

jOOQ는 자신의 예외를 시스템 예외로 분류하고 모두 unchecked exception으로 제공한다. 원문은 시스템 예외와 비즈니스 예외를 구분하는 설계 관점을 설명하지만, 애플리케이션의 모든 비즈니스 오류 표현 방식을 jOOQ가 정해 주는 것은 아니다.

기반 JDBC 작업에서 발생한 `SQLException`은 `org.jooq.exception.DataAccessException`으로 감싼다. unchecked exception이므로 Java에서 반드시 선언할 필요는 없지만, jOOQ는 관련 메서드의 Javadoc과 시그니처에 가능한 예외를 표시한다.

주요 예외는 다음과 같다.

| 예외 | 의미 |
| --- | --- |
| `ConfigurationException` | 설정 때문에 해당 작업을 수행할 수 없음 |
| `DataChangedException` | 낙관적 잠금 과정에서 데이터 변경 등 감지 |
| `DataDefinitionException` | DDL 해석 과정의 오류 |
| `DataTypeException` | 타입 변환 오류 |
| `DetachedException` | 설정과 분리된 레코드나 SQL 문을 실행 |
| `IntegrityConstraintViolationException` | 무결성 제약 위반 |
| `MappingException` | POJO와 레코드 사이의 매핑 오류 |
| `NoDataFoundException` | 정확히 한 행을 기대했으나 결과가 없음 |
| `TooManyRowsException` | 최대 한 행을 기대했으나 여러 행이 반환됨 |
| `TemplatingException` | 일반 SQL 템플릿 처리 오류 |

제약 위반을 별도로 분류하거나 데이터베이스에서 발생시킨 업무 오류를 다르게 처리해야 한다면 실행 리스너를 통해 예외 처리 동작을 조정할 수 있다.
