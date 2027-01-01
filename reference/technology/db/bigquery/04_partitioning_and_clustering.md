# BigQuery 파티셔닝과 클러스터링

## 주문일로 나누고 지역별로 모으기

매일 아침 전날의 서울 매출을 집계한다면 전체 주문 중 하루치만 필요하다. 주문일로 테이블을 나누면 읽을 날짜를 먼저 고를 수 있다. 하루치 데이터도 크다면 각 날짜 안에서 같은 지역의 주문이 가까운 저장 블록에 모이도록 정렬할 수 있다.

[2장](02_loading_and_updating_data.md)의 주문을 새 테이블에 복사하면서 두 기준을 지정한다.

```sql
CREATE TABLE bq_study.orders_by_day
PARTITION BY ordered_on
CLUSTER BY region, order_id
OPTIONS (require_partition_filter = TRUE)
AS SELECT order_id, ordered_on, region, amount
FROM bq_study.orders;
```

| 설정 | 적용 범위 | 예제에서 하는 일 |
|---|---|---|
| `PARTITION BY ordered_on` | 테이블 | 1월 1일과 2일 주문을 서로 다른 일 단위 파티션에 둔다. |
| `CLUSTER BY region, order_id` | 각 파티션 | 지역을 먼저, 같은 지역 안에서는 주문 번호를 다음 정렬 기준으로 삼는다. |
| `require_partition_filter` | 조회 조건 | 파티션을 걸러내는 데 쓸 수 있는 조건을 요구한다. |

[윈도 함수](03_googlesql_and_analytics.md)에서 본 `PARTITION BY`는 계산할 행의 그룹을 지정한다. 여기서는 테이블을 만들 때 데이터가 저장될 구역을 결정한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language
>
> 원본 https://docs.cloud.google.com/bigquery/docs/partitioned-tables

## 날짜 조건으로 파티션 제외하기

```sql
SELECT SUM(amount) AS revenue
FROM bq_study.orders_by_day
WHERE ordered_on >= DATE '2025-01-02'
  AND ordered_on < DATE '2025-01-03'
  AND region = '서울';
```

날짜 범위의 시작은 포함하고 끝은 제외한다. 1월 1일 파티션은 읽기 전에 제외하고 2일 주문 두 건의 합계인 30000원을 반환한다. 조건에 맞지 않는 파티션을 미리 제외하는 과정을 파티션 프루닝(partition pruning)이라고 한다.

| 조건 | 파티션 선택에 미치는 영향 |
|---|---|
| `ordered_on = DATE '2025-01-02'` | 테이블을 읽기 전에 날짜를 확정할 수 있다. |
| `ordered_on = DATE '2025-01-02' AND region = '서울'` | 날짜 조건만으로 먼저 파티션을 고를 수 있다. |
| `ordered_on = DATE '2025-01-02' OR region = '서울'` | 다른 날짜에도 서울 주문이 있을 수 있어 날짜로 범위를 좁힐 수 없다. |

마지막 조건만 사용하면 예제 테이블의 필터 요구 사항을 충족하지 못한다. 또 날짜 조건이 있어도 전체 기간을 지정하면 모든 파티션을 읽을 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/querying-partitioned-tables

## 클러스터링 열 순서와 블록 선택

BigQuery는 클러스터링 열의 값이 어느 범위에 걸쳐 있는지 블록별로 기록한다. `region = '서울'`을 처리할 때 서울이 들어 있을 수 없는 블록을 건너뛴다. 이를 블록 프루닝(block pruning)이라고 한다.

`(region, order_id)` 순서에서는 지역으로 조회하거나 지역과 주문 번호를 함께 지정하는 쿼리가 유리하다. 주문 번호만 지정하면 여러 지역에 걸쳐 같은 번호 범위를 살펴봐야 할 수 있다. 클러스터링은 결과 행의 순서를 보장하지 않으므로 출력 순서가 중요하면 `ORDER BY`를 따로 쓴다.

주문 네 건은 저장 블록 하나에 모두 들어갈 수 있다. 이 예제에서는 날짜별로 행이 나뉘는 원리를 볼 수 있고 실제 블록 절감 효과는 대량 데이터에서 확인할 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/clustered-tables

## 주문일과 적재일이 다를 때

1월 2일 주문이 이틀 늦게 도착했다고 하자. 주문일 기준 테이블에서는 2일 파티션에 들어간다. 수집 시간 기준으로 일 단위 파티션을 나누면 BigQuery가 받은 시각의 UTC 날짜가 기준이 된다. 4일 UTC에 적재한 주문은 4일 파티션에 들어가므로 `_PARTITIONDATE = DATE '2025-01-02'`로 조회하면 빠진다.

매출 보고서가 주문일을 기준으로 한다면 주문일 파티션이 늦게 들어온 주문을 찾기 쉽다. 매일 들어온 파일을 대조할 때는 수집 시간 기준이 편리하다. 일별 데이터가 작아 파티션 수만 늘어난다면 월 단위로 나누거나 클러스터링만 사용하는 방법도 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/partitioned-tables
