# 03. DSLContext와 쿼리 구성

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: DSLContext, 연결 수명, 스레드 공유, 동적 SQL, 바인드 값과 일반 SQL 템플릿. 일반 SQL 팩토리의 전체 오버로드 목록과 반복 예제는 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/
- https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/connection-vs-datasource/
- https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/thread-safety/
- https://www.jooq.org/doc/3.21/manual/sql-building/dynamic-sql/
- https://www.jooq.org/doc/3.21/manual/sql-building/bind-values/
- https://www.jooq.org/doc/3.21/manual/sql-building/plain-sql/plain-sql-api/
- https://www.jooq.org/doc/3.21/manual/sql-building/plain-sql/plain-sql-templating-language/

## DSLContext와 Configuration

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/

`DSLContext`는 쿼리 실행 동작을 정하는 `Configuration`을 참조한다. 정적 `DSL`과 달리, 실행에 필요한 설정이 연결된 SQL 문을 만들 수 있다.

```java
DSLContext create = DSL.using(configuration);
DSLContext create = DSL.using(connection, dialect);
```

두 줄은 서로 다른 생성 방법을 보여준다. 기존 `Configuration`이 없어도 `DSL.using()`의 오버로드에 필요한 값을 전달하면 내부에서 설정을 만든다.

설정에는 SQL 방언인 `SQLDialect`, 런타임 옵션인 `Settings`, 실행·파싱·레코드 처리 리스너, 레코드 매퍼와 출력 형식 제공자 등을 넣을 수 있다. 연결에는 JDBC의 `Connection`, `DataSource`, `ConnectionProvider` 또는 R2DBC의 `Connection`, `ConnectionFactory`를 사용한다.

`DSLContext`에서 만든 쿼리는 이 설정을 내부적으로 참조한다. 따라서 쿼리를 구성한 뒤 별도 변수에서 실행할 수도 있다.

```java
DSLContext create = DSL.using(connection, dialect);
Select<?> select = create.selectOne();
Result<?> result = select.fetch();
```

## 연결의 수명

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/connection-vs-datasource/

JDBC `Connection`을 직접 전달하면 연결의 수명은 호출자가 관리한다. 일반적인 쿼리 실행 과정에서 jOOQ가 이 연결을 임의로 닫거나 트랜잭션을 커밋·롤백하지 않는다. 내부적으로는 `DefaultConnectionProvider`를 사용한다.

`DataSource`를 전달하면 jOOQ가 연결을 얻고 쿼리 실행 후 닫는다. 커넥션 풀을 사용하는 환경에서는 이 닫기 동작이 실제 물리 연결을 끊는 것이 아니라 풀에 반환하는 동작이어야 한다. 이 경우 내부 구현은 `DataSourceConnectionProvider`다.

환경에 맞는 동작이 필요하면 직접 `ConnectionProvider`를 구현할 수 있다.

```java
public interface ConnectionProvider {
    Connection acquire() throws DataAccessException;
    void release(Connection connection) throws DataAccessException;
}
```

R2DBC에서는 JDBC의 `ConnectionProvider`를 전달하지 않는다. R2DBC `Connection`을 직접 주면 jOOQ는 그 연결을 닫지 않는다. `ConnectionFactory`를 주면 jOOQ가 만든 연결은 jOOQ가 닫는다.

## 여러 스레드에서 공유하기

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/dsl-context/thread-safety/

`Configuration`과 `DSLContext`는 무조건적인 스레드 안전성을 보장하지 않는다. 다만 몇 가지 규칙을 지키면 안전하게 공유할 수 있다. 설정에는 기본 레코드 매퍼의 리플렉션 조회 결과 같은 캐시가 있으므로, 원문은 설정 인스턴스를 공유하는 방식을 권장한다.

초기화가 끝난 뒤에는 공유 중인 `Configuration`에 `set()`을 호출하지 않는다. 한 번의 사용을 위해 설정을 바꾸려면 복사본을 만드는 `derive()`를 사용한다. `Settings` 등 설정 안의 가변 객체에도 같은 규칙이 적용된다.

사용자가 주입한 SPI 구현체도 스레드 안전해야 한다. 예를 들어 `DataSourceConnectionProvider`를 공유하려면 그 안의 `DataSource`도 스레드 안전해야 한다. 설정 객체를 공유할 수 있다는 사실만으로 연결이나 사용자 구현체까지 안전해지는 것은 아니다.

## 동적 SQL

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/dynamic-sql/

SQL의 테이블, 컬럼, 조건은 각각 독립적인 표현식이다. 쿼리 체인 안에 직접 작성할 수도 있지만, 먼저 별도의 값으로 구성한 뒤 쿼리에 전달할 수도 있다.

```java
SelectField<?>[] select = {
    AUTHOR.FIRST_NAME.concat(AUTHOR.LAST_NAME),
    count()
};
Table<?> from = AUTHOR.join(BOOK).on(AUTHOR.ID.eq(BOOK.AUTHOR_ID));
GroupField[] groupBy = {
    AUTHOR.ID, AUTHOR.FIRST_NAME, AUTHOR.LAST_NAME
};
SortField<?>[] orderBy = {
    count().desc()
};

create.select(select)
      .from(from)
      .groupBy(groupBy)
      .orderBy(orderBy)
      .fetch();
```

이렇게 분리한 표현식은 실행 시점의 조건에 따라 만들거나 여러 쿼리에서 재사용할 수 있다. 원문의 다음 예제는 HTTP 요청에 들어온 검색 조건으로 WHERE 식을 구성한다.

```java
public Condition condition(HttpServletRequest request) {
    Condition result = noCondition();

    if (request.getParameter("title") != null)
        result = result.and(
            BOOK.TITLE.like("%" + request.getParameter("title") + "%")
        );

    if (request.getParameter("author") != null)
        result = result.and(BOOK.AUTHOR_ID.in(
            select(AUTHOR.ID)
            .from(AUTHOR)
            .where(
                AUTHOR.FIRST_NAME.like("%" + request.getParameter("author") + "%")
                .or(AUTHOR.LAST_NAME.like("%" + request.getParameter("author") + "%"))
            )
        ));

    return result;
}

create.select()
      .from(BOOK)
      .where(condition(httpRequest))
      .fetch();
```

이 방식은 WHERE 절에만 한정되지 않는다. FROM 절과 JOIN, 필요한 WITH 절도 동적으로 구성할 수 있다.

## 바인드 값

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/bind-values/

바인드 값은 사용자 입력을 SQL 문자열에 직접 끼워 넣는 대신 준비된 문장에 값으로 전달한다. 값의 처리를 JDBC 드라이버와 데이터베이스에 맡기므로 SQL 주입을 방지하는 데 도움이 된다.

일부 데이터베이스는 비슷한 쿼리의 실행 계획을 캐시한다. 바인드 값이 달라져도 같은 계획을 사용할 수 있는 경우에는 쿼리를 다시 파싱하는 비용을 줄일 수 있다. 실제 값이 실행 계획에 영향을 주는 경우도 있으므로, 항상 같은 성능 효과가 생긴다는 뜻은 아니다.

JDBC 수준에서는 SQL 문자열과 `PreparedStatement`를 재사용하고 바인드 값만 바꿀 수도 있다. 원문에 따르면 jOOQ 자체는 내부적으로 준비된 문장을 캐시하지 않는다.

## 일반 SQL API

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/plain-sql/plain-sql-api/

DSL로 표현하기 어렵거나 아직 DSL API가 제공하지 않는 구문은 문자열 SQL을 넣어 사용할 수 있다. 조건, 컬럼, 함수, 테이블 또는 쿼리 전체에 일반 SQL을 사용할 수 있다.

조건을 만드는 API에는 다음 세 형태가 있다.

```java
condition("a = b");
condition("a = ?", 1);
condition("a = {0}", val(1));
```

첫 번째는 SQL만 전달한다. 두 번째는 바인드 값을, 세 번째는 다른 jOOQ `QueryPart`를 전달한다. 일반 SQL 메서드에는 `@PlainSQL` 표시가 있으며, jOOQ checker를 사용하면 이 API의 사용을 전체 또는 특정 범위에서 제한할 수 있다.

문자열 SQL의 문법과 바인드 변수 개수는 호출자가 맞춰야 한다. 문자열 자체에 오류가 있어도 jOOQ는 이를 알지 못하며, JDBC 드라이버나 데이터베이스가 실행 과정에서 발견한다. 일반 SQL 문자열은 추가 검증 없이 쿼리에 들어가므로 사용자 입력을 문자열 연결로 삽입하면 jOOQ가 SQL 주입을 막아 주지 못한다.

식별자를 알고 있다면 `Name`을 받는 API로 이스케이프된 이름을 사용할 수 있다.

```java
Field<Object> field(Name name);
Table<Record> table(Name name);
```

## SQL 템플릿

> 원문: https://www.jooq.org/doc/3.21/manual/sql-building/plain-sql/plain-sql-templating-language/

일반 SQL 템플릿은 `{0}`, `{1}` 같은 자리표시자가 있는 SQL 조각과, 그 자리에 들어갈 `QueryPart` 인자로 구성된다.

```java
condition("{0} && {1}", array1, array2);
```

인덱스는 0부터 시작한다. 같은 인자를 여러 번 참조할 수 있고, `DSL.list()`로 여러 쿼리 조각을 쉼표로 연결한 하나의 인자로 묶을 수도 있다.

```java
Field<String> a = val("a");
Field<String> b = val("b");
Field<String> c = val("c");

condition("my_column IN ({0}, {1}, {2})", a, b, c);
condition("my_column IN ({0})", list(a, b, c));
```

위 두 조건은 같은 결과를 만든다.

템플릿 처리는 문자열 리터럴, 인용된 식별자, 주석, JDBC 이스케이프 구문, 바인드 자리표시자를 구분한다. 주석이나 문자열, 인용된 이름 안에 있는 `{0}` 또는 `?`는 치환 대상으로 보지 않는다. 이는 템플릿의 토큰을 구분하는 기능이며, 임의 SQL 전체의 문법과 안전성을 검증한다는 의미는 아니다.
