# DuckDB 파일 읽기와 내보내기

## CSV의 열과 타입 확인

[1장](01_getting_started_and_architecture.md)에서 만든 `orders.csv`가 있는 디렉터리에서 `sales.duckdb`를 연다. 처음 보는 CSV는 `DESCRIBE SELECT`로 헤더와 추론된 타입을 확인한 다음 실제 값을 조회한다.

```sql
DESCRIBE SELECT * FROM read_csv('orders.csv');
SELECT * FROM read_csv('orders.csv') ORDER BY order_id;
```

CSV에는 열 타입 정보가 없다. DuckDB는 입력 일부를 읽어 구분 문자, 헤더 유무, 열 타입을 추론한다. 주문 번호에 앞자리 0이 의미가 있다면 숫자로 변환하는 순간 그 정보가 사라진다. 이때는 원본을 읽는 단계에서 해당 열을 `VARCHAR`로 지정한다.

> 원본 https://duckdb.org/docs/2.0/data/csv/overview

## 주문 테이블에 적재

예제의 주문 번호는 정수이고 금액은 원 단위 정수다. 아래처럼 스키마를 선언한 뒤 파일을 한 번 적재한다. `COPY FROM`은 기존 테이블에 행을 추가한다. 같은 파일을 다시 적재하면 이 예제에서는 주문 번호의 기본 키 제약에 걸린다.

```sql
CREATE TABLE orders (
    order_id BIGINT PRIMARY KEY,
    ordered_on DATE NOT NULL,
    region VARCHAR NOT NULL,
    amount BIGINT NOT NULL
);

COPY orders FROM 'orders.csv' (FORMAT CSV, HEADER);
```

파일을 조회할 때만 타입을 고정하려면 읽기 함수의 `columns` 옵션에 파일 순서대로 열을 선언한다. 이 방법은 테이블을 만들지 않아도 적용된다.

```sql
SELECT order_id, ordered_on
FROM read_csv('orders.csv', header = true, columns = {
    'order_id': 'BIGINT', 'ordered_on': 'DATE',
    'region': 'VARCHAR', 'amount': 'BIGINT'
})
ORDER BY order_id;
```

`CREATE TABLE ... AS SELECT ...`는 조회 결과의 열과 타입으로 테이블을 새로 만드는 방법이다. 기본 키처럼 이후 쓰기에도 적용할 제약이 있으면 위 예제처럼 테이블을 먼저 정의한다.

> 원본 https://duckdb.org/docs/2.0/data/csv/overview  
> 원본 https://duckdb.org/docs/2.0/sql/statements/copy

## JSON 객체를 행으로 읽기

주문마다 객체 하나를 한 줄에 쓰는 JSON 형식은 NDJSON(newline-delimited JSON)이라고 한다. `COPY`로 주문 테이블을 이 형식으로 내보낸 뒤 `read_json`으로 다시 읽을 수 있다.

```sql
COPY orders TO 'orders.ndjson' (FORMAT JSON, ARRAY false);

SELECT order_id, region
FROM read_json('orders.ndjson', format = 'newline_delimited')
ORDER BY order_id;
```

위 파일에서 객체 하나는 결과의 한 행, 객체의 키는 열 이름이 된다. 입력이 객체 배열 하나로 감싸진 파일이면 `format = 'array'`를 사용한다. 형식이 일정하지 않은 파일을 처음 살펴볼 때는 `read_json`의 자동 감지로 시작할 수 있다.

> 원본 https://duckdb.org/docs/2.0/data/json/loading_json  
> 원본 https://duckdb.org/docs/2.0/sql/statements/copy

## Parquet로 내보내고 다시 읽기

Parquet는 열 타입을 파일에 기록한다. 아래 예제는 날짜순으로 정렬한 주문을 압축해 내보낸다. 그다음 쿼리는 데이터베이스 테이블을 거치지 않고 이 파일에서 1월 2일 매출 30000원을 구한다.

```sql
COPY (SELECT * FROM orders ORDER BY ordered_on, order_id)
TO 'orders.parquet' (FORMAT PARQUET, COMPRESSION ZSTD);

SELECT sum(amount) AS revenue
FROM read_parquet('orders.parquet')
WHERE ordered_on = DATE '2025-01-02';
```

날짜별로 파일이 여러 개라면 `read_parquet('daily/*.parquet')`처럼 경로 패턴을 넘겨 한 테이블처럼 조회할 수 있다. 테이블을 수정해도 이미 내보낸 파일은 그 시점의 데이터를 유지한다. [6장](06_performance_and_profiling.md)에서 이 파일의 실행 계획을 살펴본다.

> 원본 https://duckdb.org/docs/2.0/data/parquet/overview
