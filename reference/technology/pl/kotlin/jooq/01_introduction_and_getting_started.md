# 01. jOOQ 소개와 시작하기

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: 사용 방식, 매뉴얼의 예제 규칙, 샘플 데이터베이스를 선별 번역했다. 전체 매뉴얼의 완역은 아니다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/
- 원문의 라이선스 안내: https://www.jooq.org/doc/3.21/manual/copyright/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/getting-started/use-cases/
- https://www.jooq.org/doc/3.21/manual/getting-started/the-manual/
- https://www.jooq.org/doc/3.21/manual/getting-started/sample-database/

## jOOQ의 사용 방식

> 원문: https://www.jooq.org/doc/3.21/manual/getting-started/use-cases/

jOOQ는 JDBC와 데이터베이스 상호작용을 추상화하는 라이브러리로 시작했다. 기존 소프트웨어에서 널리 쓰이던 방법을 적용해, SQL을 구성하고 실행하는 과정을 하나의 API로 다룬다.

코드 생성기를 사용하면 스키마, 테이블, 컬럼, 레코드, 프로시저, 사용자 정의 타입 등을 코드로 참조할 수 있다. 생성된 코드에 타입 정보가 들어 있으므로 데이터베이스 객체를 이름만 적은 문자열로 다룰 때보다 IDE와 컴파일러의 도움을 많이 받을 수 있다.

쿼리는 SQL을 모델링한 DSL로 구성한다. 결과 조회 API는 레코드 조회뿐 아니라 다양한 형태로 결과를 변환하는 작업도 제공한다. 데이터베이스마다 다른 SQL 방언을 추상화하고, 일부 데이터베이스에 없는 구문은 다른 구문으로 에뮬레이션한다. 로깅과 디버깅 기능도 개발 과정에서 함께 사용할 수 있다.

원래 jOOQ가 대체하려고 했던 범위에는 데이터베이스 접근 프레임워크의 여러 기능이 포함되지만, 커넥션 풀과 더 복잡한 트랜잭션 관리는 별도의 영역으로 남아 있다.

## 예제를 읽는 방법

> 원문: https://www.jooq.org/doc/3.21/manual/getting-started/the-manual/

매뉴얼은 SQL과 이에 대응하는 jOOQ 코드를 함께 보여준다. 다음 두 예제는 같은 조회를 나타낸다.

```sql
SELECT 1 FROM DUAL
```

```java
create.selectOne().fetch();
```

별도 설명이 없다면 SQL 예제는 Oracle 문법을 가정한다. 특정 데이터베이스에서 실행할 때는 예제의 방언과 해당 데이터베이스의 지원 범위를 확인해야 한다.

Java 예제에서 클래스 이름 없이 호출하는 DSL 함수는 `org.jooq.impl.DSL`에서 정적 import한 것으로 읽는다.

```java
exists();
max();
min();
val();
inline();
```

위 호출은 각각 `DSL.exists()`, `DSL.max()`, `DSL.min()`, `DSL.val()`, `DSL.inline()`에 대응한다. `BOOK`, `AUTHOR`, `FK_BOOK_AUTHOR` 같은 이름은 코드 생성기가 만든 테이블과 키에서 가져온 것이다.

```java
BOOK.TITLE
AUTHOR.LAST_NAME
FK_BOOK_AUTHOR
```

예제의 `create`는 `org.jooq.DSLContext` 인스턴스다. DSL을 통해 쿼리 구성 요소인 `QueryPart`를 만든다는 의미로 이 이름을 사용한다. 애플리케이션에서는 `db` 등 다른 이름을 사용해도 된다.

```java
DSLContext create = DSL.using(connection, SQLDialect.ORACLE);
```

이 번역도 원문의 예제 언어를 유지한다. 코드 조각은 문법과 동작을 설명하기 위한 것으로, import, 생성된 스키마 클래스, 연결 설정이 모두 포함된 독립 실행 프로그램은 아니다.

### 쿼리 구성과 실행

PL/SQL이나 T-SQL 같은 절차적 SQL에서는 SQL 문을 작성하면 그 문장이 실행된다. jOOQ에서는 메서드를 연결해 쿼리를 구성하는 동안 문장이 완성되었는지 알 수 없다. `fetch()`나 `execute()` 같은 실행 메서드를 호출해야 데이터베이스에 전달된다.

```java
create.selectOne().fetch();
create.update(T).set(T.V, 1).execute();
```

매뉴얼의 일부 코드 조각에서 실행 호출이 생략되어 있다면, 문맥상 해당 호출을 가정한 예제로 읽는다.

### 차수와 설정

매뉴얼은 컬럼 개수를 나타내는 용어로 차수(degree)를 사용한다. `Record[N]`이나 `Row[N]`의 `[N]`은 특정 숫자로 고정하지 않은 차수를 뜻한다. jOOQ에는 1부터 22까지의 차수에 대응하는 타입 안전 API가 있다.

런타임 동작은 `org.jooq.conf.Settings`로 변경할 수 있다. 별도 설정이 제시되지 않은 예제는 기본 설정을 가정한다.

## 샘플 데이터베이스

> 원문: https://www.jooq.org/doc/3.21/manual/getting-started/sample-database/

매뉴얼의 기본 예제는 저자, 책, 언어, 서점, 서점별 재고로 구성된 데이터베이스를 사용한다. 다음 DDL은 원문에 제시된 Oracle 문법이다.

```sql
CREATE TABLE language (
  id              NUMBER(7)     NOT NULL PRIMARY KEY,
  cd              CHAR(2)       NOT NULL,
  description     VARCHAR2(50)
);

CREATE TABLE author (
  id              NUMBER(7)     NOT NULL PRIMARY KEY,
  first_name      VARCHAR2(50),
  last_name       VARCHAR2(50)  NOT NULL,
  date_of_birth   DATE,
  year_of_birth   NUMBER(7),
  distinguished   NUMBER(1)
);

CREATE TABLE book (
  id              NUMBER(7)     NOT NULL PRIMARY KEY,
  author_id       NUMBER(7)     NOT NULL,
  title           VARCHAR2(400) NOT NULL,
  published_in    NUMBER(7)     NOT NULL,
  language_id     NUMBER(7)     NOT NULL,

  CONSTRAINT fk_book_author
    FOREIGN KEY (author_id) REFERENCES author(id),
  CONSTRAINT fk_book_language
    FOREIGN KEY (language_id) REFERENCES language(id)
);

CREATE TABLE book_store (
  name            VARCHAR2(400) NOT NULL UNIQUE
);

CREATE TABLE book_to_book_store (
  name            VARCHAR2(400) NOT NULL,
  book_id         INTEGER       NOT NULL,
  stock           INTEGER,

  PRIMARY KEY(name, book_id),
  CONSTRAINT fk_b2bs_book_store
    FOREIGN KEY (name) REFERENCES book_store(name) ON DELETE CASCADE,
  CONSTRAINT fk_b2bs_book
    FOREIGN KEY (book_id) REFERENCES book(id) ON DELETE CASCADE
);
```

원문의 기본 데이터에는 George Orwell과 Paulo Coelho가 저자로 등록되어 있다. 책 데이터는 다음과 같다.

| ID | 저자 ID | 제목 | 출판 연도 | 언어 ID |
| --- | --- | --- | --- | --- |
| 1 | 1 | 1984 | 1948 | 1 |
| 2 | 1 | Animal Farm | 1945 | 1 |
| 3 | 2 | O Alquimista | 1988 | 4 |
| 4 | 2 | Brida | 1990 | 2 |

여기의 수치는 매뉴얼이 제공한 샘플 데이터를 그대로 옮겼다. 언어 ID 1, 2, 3, 4는 각각 `en`, `de`, `fr`, `pt`다. 서점별 초기 데이터의 INSERT 문은 이 파일에서 생략했다.

일부 절은 설명을 위해 별도의 타입, 저장 프로시저, 패키지, 테이블을 추가한다. 예를 들어 SELECT 절의 예제에 등장하는 `BOOK.LANGUAGE`나 RETURNING 예제의 `AUTHOR.CREATION_DATE`는 위 기본 DDL에 없다. 각 절의 코드는 그 절에서 전제하는 스키마에 맞춰 읽어야 한다.

## 문서 구성

| 파일 | 내용 |
| --- | --- |
| 01 | 소개, 예제 규칙, 샘플 스키마 |
| 02 | 코드 생성, Gradle, KotlinGenerator |
| 03 | DSLContext, 연결 관리, 동적 SQL, 일반 SQL |
| 04 | SELECT, JOIN, SEEK 페이지네이션 |
| 05 | 컬럼과 조건식, 집계, 윈도 함수, MULTISET |
| 06 | INSERT, UPDATE, DELETE, RETURNING, 배치 |
| 07 | 결과 조회, 레코드, 매핑, 지연 조회 |
| 08 | UpdatableRecord, 낙관적 잠금, 트랜잭션, 예외 |
| 09 | Kotlin 확장, 코루틴, 리액티브 조회, 실행 리스너 |
