# 07. 결과 조회와 매핑

- 기준 문서: jOOQ 3.21 공식 매뉴얼. 확인일: 2026-10-13.
- 수록 범위: 조회 API, Record와 TableRecord, RecordMapper, POJO 매핑의 주요 방식, 지연 조회. 전체 오버로드 목록, JPA 애너테이션·프록시·DAO의 상세 예제는 생략했다.
- 원저작자: Data Geekery GmbH 및 jOOQ 기여자. 한국어 번역과 주제별 재구성을 적용했다.
- 원문과 이 번역의 라이선스: CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/

## 수록한 공식 문서

- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/
- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/record-vs-tablerecord/
- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/recordmapper/
- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/pojos/
- https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/lazy-fetching/
- https://www.jooq.org/doc/3.21/manual/sql-execution/exception-handling/

## 조회 방식 선택

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/

결과 조회는 레코드를 순회하거나 목록으로 받는 작업에 그치지 않는다. jOOQ는 타입이 정해진 레코드, 배열·맵·리스트, 매핑 콜백, 사용자 POJO, 지연 조회, 여러 결과 집합, 비동기·리액티브 조회를 제공한다.

결과를 가져오는 중심 API는 `ResultQuery`다. 같은 쿼리도 결과 개수에 대한 기대에 따라 다른 메서드로 실행할 수 있다.

| 메서드 | 결과 개수에 대한 의미 |
| --- | --- |
| `fetch()` | 전체 결과를 `Result<R>`로 조회 |
| `fetchOne()` | 최대 한 행을 기대. 없으면 null |
| `fetchSingle()` | 정확히 한 행을 기대. null을 반환하지 않음 |
| `fetchOptional()` | 최대 한 행을 기대. 결과를 Optional로 표현 |
| `fetchAny()` | 첫 번째 결과 행만 조회 |
| `fetchLazy()` | JDBC ResultSet을 열어 둔 Cursor로 조회 |
| `stream()` | Stream으로 조회 |
| `fetchMany()` | 여러 결과 집합 조회 |

`fetchOne()`이나 `fetchOptional()`이 최대 한 행을 기대한다는 것은 여러 행 중 하나를 임의로 고른다는 뜻이 아니다. 최대 한 행을 기대한 조회에서 여러 행이 나오면 `TooManyRowsException`이 발생한다. `fetchSingle()`에서 결과가 없으면 `NoDataFoundException`이 발생한다.

예외 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/exception-handling/

### 결과 변환

`ResultQuery`, `Result`, `Record`는 결과를 가공하는 여러 API를 공유한다. 컬럼 하나를 목록이나 배열로 가져오거나, 레코드 전체를 배열·맵·POJO로 바꿀 수 있다.

```java
<T> List<T> fetch(Field<T> field);
<T> T[] fetchArray(Field<T> field);

<K, V> Map<K, V> fetchMap(Field<K> key, Field<V> value);
<K, V> Map<K, List<V>> fetchGroups(Field<K> key, Field<V> value);

<E> List<E> fetchInto(Class<? extends E> type);
```

위 선언은 원문 API 목록에서 발췌했다. 타입 변환기를 받는 오버로드나 컬럼 이름·인덱스로 접근하는 오버로드도 있다.

## Record와 TableRecord

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/record-vs-tablerecord/

SQL은 SELECT 목록과 조인으로 임의의 결과 행 구조를 만들 수 있다. jOOQ의 일반 `Record`는 이런 결과를 표현한다. 반면 하나의 테이블만 조회한다면 코드 생성기가 만든 테이블별 레코드 타입을 사용할 수 있다.

```java
BookRecord book = create.selectFrom(BOOK)
                        .where(BOOK.ID.eq(1))
                        .fetchOne();

System.out.println("Title       : " + book.getTitle());
System.out.println("Published in: " + book.getPublishedIn());
```

위 원문 예제는 ID가 1인 책이 존재한다는 전제다. `selectFrom()`은 전달한 테이블의 레코드 타입을 반환하므로 생성된 getter로 타입 안전하게 접근할 수 있다. 대신 결과 형태를 바꾸는 SELECT 목록이나 JOIN을 추가할 수 없다.

조인 결과에서 개별 테이블 레코드를 꺼낼 때는 `Record.into(Table)`을 사용할 수 있다.

```java
Record record = create.select()
    .from(BOOK)
    .join(AUTHOR).on(BOOK.AUTHOR_ID.eq(AUTHOR.ID))
    .where(BOOK.ID.eq(1))
    .fetchOne();

BookRecord book = record.into(BOOK);
AuthorRecord author = record.into(AUTHOR);
```

필요한 컬럼 일부만 선택한 경우에도 테이블 레코드로 매핑할 수 있다. 다만 결과에서 가져오지 않은 컬럼까지 데이터베이스에서 자동으로 추가 조회한다는 뜻은 아니다.

## RecordMapper

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/recordmapper/

레코드를 다른 값으로 바꾸는 콜백을 전달할 수 있다. `RecordMapper`를 직접 구현하거나 메서드 참조와 람다를 사용한다.

```java
List<Integer> ids = create.selectFrom(BOOK)
    .orderBy(BOOK.ID)
    .fetch()
    .map(BookRecord::getId);
```

`fetch().map(mapper)`는 `fetch(mapper)`로 줄여 쓸 수 있다.

```java
create.selectFrom(BOOK)
      .orderBy(BOOK.ID)
      .fetch(BookRecord::getId);
```

컬럼의 타입과 개수가 정해진 `Record[N]`을 생성자에 전달할 때는 `Records.mapping()`이 유용하다.

```java
record Book(int id, String title) {}

List<Book> books =
create.select(BOOK.ID, BOOK.TITLE)
      .from(BOOK)
      .orderBy(BOOK.ID)
      .fetch(Records.mapping(Book::new));
```

사용자 정의 매퍼를 POJO 매핑 API에서도 자동으로 사용하려면 `Configuration`에 `RecordMapperProvider`를 주입할 수 있다.

## POJO와 DTO

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/pojos/

애플리케이션의 다른 계층에 jOOQ 레코드를 전달하고 싶지 않다면 POJO를 DTO로 사용할 수 있다. 일반 POJO는 jOOQ의 `Record` 타입에 의존하지 않으며, jOOQ가 연결 설정에 붙여 관리하는 객체도 아니다.

생성기로 POJO를 만들거나 직접 정의한 클래스를 사용할 수 있다. POJO는 레코드의 변경 플래그 같은 기능을 제공하지 않는다. 원문은 계층 분리가 필요한 경우와 실용적으로 `UpdatableRecord`를 직접 사용하는 경우를 모두 허용한다.

생성된 POJO의 `equals()`와 `hashCode()`는 값에 기반한다. 사용자가 만든 DTO에는 다른 동등성 규칙을 적용해도 되며 jOOQ가 한 방식을 강제하지 않는다.

### 가변 POJO

원문은 JPA 애너테이션이 없으면 컬럼에 가장 잘 맞는 생성자, 필드, setter로 매핑한다고 설명한다.

```java
public class MyBook1 {
    public int id;
    public String title;
}

List<MyBook1> myBooks = create.select()
    .from(BOOK)
    .fetchInto(MyBook1.class);
```

### 불변 POJO

기본 생성자가 없으면 적절한 생성자로 매핑한다. 다음은 선택한 컬럼이 생성자에 대응하는 원문 예제다.

```java
public class MyBook2 {
    public final int id;
    public final String title;

    public MyBook2(int id, String title) {
        this.id = id;
        this.title = title;
    }
}

List<MyBook2> myBooks = create.select(BOOK.ID, BOOK.TITLE)
    .from(BOOK)
    .fetchInto(MyBook2.class);
```

이 예제에서는 선택한 필드와 생성자 인자가 정확히 맞아야 한다. 원문은 `@ConstructorProperties`로 이름을 명시하는 다른 매핑 방식도 설명한다. 여기의 규칙을 모든 매핑 설정에 공통으로 적용해서는 안 된다.

### POJO를 다시 저장하기

POJO의 값을 바꿨다고 해서 자동으로 데이터베이스에 반영되지는 않는다. 레코드로 변환한 뒤 저장할 수 있다.

```java
MyBook myBook = new MyBook();
myBook.id = 10;
myBook.title = "Animal Farm";

BookRecord book = create.newRecord(BOOK, myBook);
book.store();
```

위의 `MyBook`은 `id`, `title` 필드를 가진 가변 POJO다. `newRecord()`로 만든 레코드는 새 레코드로 취급되므로, ID에 기존 값처럼 보이는 숫자를 넣어도 `store()`는 INSERT를 시도한다. 명시적 갱신이 필요하면 원문에 제시된 `create.executeUpdate(book)` 같은 별도 연산을 사용한다.

## 지연 조회

> 원문: https://www.jooq.org/doc/3.21/manual/sql-execution/fetching/lazy-fetching/

일반 `Result`는 모든 값을 메모리에 담은 Java List다. 사용 후 닫아야 하는 열린 JDBC 커서가 아니다. 결과가 크거나 작은 단위로 처리하고 싶다면 `Cursor`를 사용한다.

```java
try (Cursor<BookRecord> cursor =
         create.selectFrom(BOOK).fetchLazy()) {
    while (cursor.hasNext()) {
        BookRecord book = cursor.fetchOne();
        Util.doThingsWithBook(book);
    }
}
```

`Util.doThingsWithBook()`은 원문에서 애플리케이션의 처리 작업을 나타내는 자리표시자다.

Cursor는 열린 `ResultSet`을 참조하므로 반드시 수명을 관리한다. 끝까지 읽으면 내부 ResultSet을 닫아 주지만, 원문은 이 동작에만 의존하지 말라고 설명한다. 중간에 반복을 멈추거나 예외가 발생하는 경로도 닫혀야 한다.

### Fetch size

Cursor를 사용하면 jOOQ가 결과 전체를 즉시 메모리에 적재하는 것은 피할 수 있다. 하지만 JDBC 드라이버가 내부적으로 전체 결과를 읽을 수는 있다.

`ResultQuery.fetchSize(int)`는 실행 시 JDBC의 `Statement.setFetchSize(int)`로 전달된다. 기본값과 적용 조건, 제한은 드라이버마다 다르므로 드라이버 문서를 확인한다. Cursor에서도 타입이 정해진 레코드, 매핑 콜백, POJO 조회를 사용할 수 있다.
