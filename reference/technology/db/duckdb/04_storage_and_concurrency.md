# DuckDB 저장, 트랜잭션과 동시성

## 파일과 데이터베이스 이름

[2장](02_file_import_and_export.md)의 `sales.duckdb`에는 `orders`의 스키마, 제약, 데이터가 저장된다. `orders.parquet`에는 내보낸 시점의 열과 값이 들어 있다. 이후 주문을 수정하려면 데이터베이스 파일을 열고, 내보낸 시점의 주문을 집계하려면 Parquet 파일을 직접 읽는다. DuckDB 2.0의 기본 저장 형식으로 생성한 데이터베이스를 사용할 때는 이를 읽을 수 있는 버전의 클라이언트가 필요하다.

> 원본 https://duckdb.org/docs/2.0/connect/overview

## ATTACH로 두 데이터베이스 함께 조회하기

`sales.duckdb`를 연 상태에서 별도의 `reports.duckdb` 파일을 연결한다. 아래 쿼리는 주문을 원본에서 읽고 집계 결과만 보고서 데이터베이스에 저장한다. 예제는 새 보고서 파일을 기준으로 한다.

```sql
ATTACH 'reports.duckdb' AS reports;

CREATE TABLE reports.main.region_sales AS
SELECT region, sum(amount) AS revenue
FROM sales.main.orders
GROUP BY region;

SELECT * FROM reports.main.region_sales ORDER BY revenue DESC;
DETACH reports;
```

`reports.main.region_sales`는 데이터베이스 이름, 스키마 이름, 테이블 이름 순이다. `DETACH`하면 현재 인스턴스에서 연결이 해제되고 파일에 저장된 테이블은 유지된다. 다음에 조회만 할 때는 `ATTACH 'reports.duckdb' AS reports (READ_ONLY)`로 열 수 있다.

단일 트랜잭션에서 여러 데이터베이스를 읽을 수 있지만, 쓰기는 데이터베이스 하나에만 허용된다. 위 작업은 `sales`에서 읽고 `reports`에만 쓴다. 같은 트랜잭션에서 원본 주문의 상태까지 수정하려 하면 두 파일에 걸친 쓰기가 되어 실패한다.

> 원본 https://duckdb.org/docs/2.0/sql/statements/attach

## COMMIT과 ROLLBACK

주문 금액을 바꾼 뒤 집계가 얼마나 달라지는지 미리 확인할 수 있다. 원본 주문 테이블에서 다음 문장을 순서대로 실행한다.

```sql
BEGIN TRANSACTION;
UPDATE orders SET amount = 14000 WHERE order_id = 101;
SELECT sum(amount) AS revised_revenue FROM orders WHERE region = '서울';
ROLLBACK;

SELECT sum(amount) AS original_revenue FROM orders WHERE region = '서울';
```

현재 트랜잭션에서는 변경한 금액을 즉시 읽을 수 있으므로 첫 번째 합계는 44000원이다. `ROLLBACK` 이후 합계는 다시 42000원이다. 변경을 확정하려면 같은 위치에서 `COMMIT`을 사용한다. 다른 트랜잭션은 커밋 전의 변경을 볼 수 없다.

DuckDB 2.0에서는 여러 SQL 문을 함께 제출하더라도 자동 커밋 모드라면 성공한 문장마다 변경이 확정된다. 뒤쪽 문장의 실패까지 고려해 작업 전체를 취소해야 한다면 첫 문장 앞에서 명시적으로 트랜잭션을 시작한다.

> 원본 https://duckdb.org/docs/2.0/sql/statements/transactions

## 프로세스와 연결의 경계

| 접근 방식 | 동시 접근 범위 |
|---|---|
| 한 프로세스가 파일을 읽기·쓰기로 열기 | 같은 프로세스 안에서 여러 연결이 읽고 쓸 수 있다. |
| 여러 프로세스가 파일을 직접 열기 | 모두 읽기 전용으로 열 때 파일을 함께 읽을 수 있다. |
| 여러 클라이언트가 Quack 서버에 연결하기 | 서버 프로세스가 데이터베이스 파일을 열고 클라이언트의 읽기·쓰기 요청을 처리한다. |

한 프로세스 안에서 DuckDB는 다중 버전 동시성 제어(MVCC)와 낙관적 동시성 제어를 사용한다. 서로 다른 주문을 수정하는 트랜잭션은 함께 진행할 수 있지만, 두 연결이 같은 주문을 동시에 수정하면 충돌 오류가 발생할 수 있다. 재시도할 때는 새 트랜잭션에서 주문을 다시 읽어 수정 조건이 여전히 성립하는지 판단한다.

CLI에서 파일을 읽기·쓰기로 열어 둔 채 별도 Python 프로세스에서 같은 파일을 직접 열면 파일 잠금 오류가 날 수 있다. [5장](05_clients_and_extensions.md)의 예제는 CLI를 종료한 다음 실행한다.

> 원본 https://duckdb.org/docs/2.0/connect/concurrency
