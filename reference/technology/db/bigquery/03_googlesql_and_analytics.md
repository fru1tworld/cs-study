# GoogleSQL로 주문 데이터 분석하기

## 일별 매출과 누적 매출

[주문 테이블](02_loading_and_updating_data.md)의 한 행은 주문 한 건이다. 날짜별 누적 매출을 구하려면 먼저 같은 날짜의 주문을 한 행으로 모은다. 그 결과에 윈도 함수를 적용하면 날짜별 행을 유지하면서 이전 날짜의 매출까지 더할 수 있다.

```sql
WITH daily AS (
    SELECT ordered_on, SUM(amount) AS revenue
    FROM bq_study.orders
    GROUP BY ordered_on
)
SELECT ordered_on, revenue,
       SUM(revenue) OVER (
           ORDER BY ordered_on
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_revenue
FROM daily
ORDER BY ordered_on;
```

| ordered_on | revenue | cumulative_revenue |
|---|---:|---:|
| 2025-01-01 | 20000 | 20000 |
| 2025-01-02 | 30000 | 50000 |

윈도 안의 `ORDER BY`는 합계를 계산할 순서를 정하고 문장 끝의 `ORDER BY`는 결과를 표시할 순서를 정한다. `ROWS`는 행 수를 기준으로 범위를 잡는다. 주문이 없는 날은 `daily`에 행이 없으므로 최근 7개 행의 합이 최근 7일의 합과 다를 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/window-function-calls

## 지역별로 가장 비싼 주문 고르기

서울에는 15000원짜리 주문이 두 건 있다. 지역마다 한 건씩 뽑되 금액이 같으면 주문 번호가 작은 쪽을 선택한다.

```sql
SELECT region, order_id, amount
FROM bq_study.orders
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY region ORDER BY amount DESC, order_id
) = 1
ORDER BY amount DESC;
```

`PARTITION BY region`은 지역이 바뀔 때마다 순번을 새로 매기고, `QUALIFY`는 윈도 함수를 계산한 뒤 조건을 만족하는 행을 남긴다. 서울은 103번, 부산은 102번이 남는다.

공동 1위를 모두 보려면 `RANK() OVER (PARTITION BY region ORDER BY amount DESC)`로 바꾼다. 이때 정렬 기준에 주문 번호까지 넣으면 103번과 104번의 순위가 갈린다.

> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/query-syntax
>
> 원본 https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/numbering_functions

## 품목을 펼치면 주문 금액이 중복되는 이유

101번 주문은 4000원짜리 사과 두 개와 4000원짜리 배 한 개로 구성돼 있다. 한 품목의 상품명, 수량, 단가를 `STRUCT`로 묶고 여러 품목을 `ARRAY`에 담으면 주문 한 행에 품목 목록을 보관할 수 있다.

```sql
WITH basket AS (
    SELECT order_id, amount,
           [STRUCT('사과' AS product, 2 AS qty, 4000 AS price),
            STRUCT('배' AS product, 1 AS qty, 4000 AS price)] AS items
    FROM bq_study.orders
    WHERE order_id = 101
)
SELECT order_id, amount, item.product, item.qty * item.price AS line_amount
FROM basket
CROSS JOIN UNNEST(items) AS item
ORDER BY line_amount DESC;
```

| order_id | amount | product | line_amount |
|---:|---:|---|---:|
| 101 | 12000 | 사과 | 8000 |
| 101 | 12000 | 배 | 4000 |

`UNNEST`가 배열 원소마다 한 행을 만들면서 주문 금액도 두 행에 반복된다. 여기서 `SUM(amount)`는 24000원이고 `SUM(line_amount)`는 12000원이다. 품목별 매출에는 품목 금액을 쓰고, 주문 총액은 배열을 펼치기 전에 합산한다.

품목이 없는 주문은 `CROSS JOIN` 결과에서 빠진다. 빈 배열을 가진 주문까지 남겨야 한다면 `LEFT JOIN UNNEST(items) AS item ON TRUE`를 쓴다. 그 행의 품목 필드는 `NULL`이다.

> 원본 https://docs.cloud.google.com/bigquery/docs/arrays
