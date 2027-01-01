# BigQuery 데이터 적재와 갱신

## 실습용 주문 테이블 만들기

[첫 쿼리](01_getting_started_and_architecture.md)의 주문 네 건을 다음 장에서도 조회할 수 있도록 저장한다. 데이터 세트를 만들 수 있는 실습 프로젝트에서 아래 두 문장을 순서대로 한 번 실행한다. 새 테이블은 생성 후 7일이 지나면 만료된다. 데이터 세트 자체는 남는다.

```sql
CREATE SCHEMA bq_study
OPTIONS (location = 'asia-northeast3', default_table_expiration_days = 7);

CREATE TABLE bq_study.orders AS
SELECT 101 AS order_id, DATE '2025-01-01' AS ordered_on,
       '서울' AS region, 12000 AS amount
UNION ALL SELECT 102, DATE '2025-01-01', '부산',  8000
UNION ALL SELECT 103, DATE '2025-01-02', '서울', 15000
UNION ALL SELECT 104, DATE '2025-01-02', '서울', 15000;
```

`CREATE TABLE ... AS SELECT`는 쿼리 결과에서 열 이름과 타입을 가져온다. 주문 번호와 원 단위 금액은 `INT64`, 주문일은 `DATE`, 지역은 `STRING`이다. 같은 이름의 데이터 세트나 테이블이 있으면 생성이 실패한다. 기존 데이터를 덮어쓰지 않도록 실습용 이름을 구분한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language

## Cloud Storage에서 Parquet 파일 읽어 오기

매일 밤 주문 파일을 받는다면 파일 단위로 배치 적재할 수 있다. 다음은 별도의 파일이 있을 때만 실행하는 예다. 서울 리전에 있는 버킷과 앞의 네 열을 담은 Parquet 파일을 준비하고 `uris`를 실제 경로로 바꾼다. 작업을 실행하는 계정에는 파일 읽기와 대상 테이블 쓰기 권한이 필요하다.

```sql
LOAD DATA INTO bq_study.orders_stage
FROM FILES (
    format = 'PARQUET',
    uris = ['gs://example-bucket/orders/2025-01-03/*.parquet']
);
```

Parquet 파일에는 열 이름과 타입이 들어 있다. 대상 테이블이 없으면 BigQuery가 파일의 스키마를 읽어 테이블을 만든다. 기존 테이블에 `LOAD DATA INTO`를 다시 실행하면 행이 추가된다. 같은 파일을 두 번 읽으면 같은 주문도 두 번 들어갈 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/loading-data-cloud-storage-parquet
>
> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/load-statements

## 정정 주문과 신규 주문을 한 번에 반영하기

102번 금액이 9000원으로 정정되고 105번이 새로 들어왔다. `MERGE`는 원본과 대상의 주문 번호를 대조해 기존 행을 수정하거나 새 행을 추가한다. 다음 세 문장은 함께 실행한다. 임시 테이블에 복사해 두므로 이후 장에서 읽는 `orders`는 네 건으로 유지된다.

```sql
CREATE TEMP TABLE working_orders AS SELECT * FROM bq_study.orders;

MERGE working_orders AS t
USING (
    SELECT 102 AS order_id, DATE '2025-01-01' AS ordered_on,
           '부산' AS region, 9000 AS amount
    UNION ALL SELECT 105, DATE '2025-01-03', '서울', 6000
) AS s
ON t.order_id = s.order_id
WHEN MATCHED THEN
    UPDATE SET amount = s.amount
WHEN NOT MATCHED THEN
    INSERT (order_id, ordered_on, region, amount)
    VALUES (s.order_id, s.ordered_on, s.region, s.amount);

SELECT COUNT(*) AS order_count, SUM(amount) AS revenue FROM working_orders;
```

결과는 5건, 57000원이다. 이 예제는 한 주문당 입력이 한 행이고 기존 주문에서 금액만 정정된다고 가정한다. 갱신할 대상 한 행에 입력 여러 행이 매칭되면 오류가 난다. 반대로 새 주문이 입력에 두 번 있으면 두 행이 모두 삽입될 수 있다. BigQuery는 기본 키 제약을 강제하지 않으므로 적재 전에 주문 번호별 입력 건수를 확인해야 한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax
>
> 원본 https://docs.cloud.google.com/bigquery/docs/primary-foreign-keys
>
> 원본 https://docs.cloud.google.com/bigquery/docs/multi-statement-queries

## 주문 발생 직후 조회해야 할 때

Storage Write API의 기본 스트림에 쓴 데이터는 쓰기가 성공하면 곧바로 조회할 수 있다. 기본 스트림은 최소 한 번 전달을 보장한다. 서버에 쓰기가 끝났지만 응답을 받지 못한 클라이언트가 재전송하면 중복이 생길 수 있다.

애플리케이션에서 직접 만든 커밋 스트림에 오프셋을 지정하면 같은 스트림의 같은 위치에 두 번 쓰는 일을 막을 수 있다. 서로 다른 오프셋에 같은 주문을 보낸 경우까지 구별하려면 주문 번호나 이벤트 ID가 필요하다.

> 원본 https://docs.cloud.google.com/bigquery/docs/write-api-grpc
