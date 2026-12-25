# DuckDB SQL과 주문 데이터 분석

## 분석 단위와 타입

[2장](02_file_import_and_export.md)의 `orders` 테이블에서 한 행은 주문 한 건이다. `order_id`는 주문을 구별하고, `ordered_on`은 시각을 생략한 달력 날짜다. 기간 조건에는 `DATE '2025-01-02'`처럼 타입이 있는 리터럴을 사용할 수 있다.

| 데이터 | 타입 | 선택 기준 |
|---|---|---|
| 원 단위 주문 금액 | `BIGINT` | 원 단위 정수로 합산한다. |
| 소수점 두 자리의 가격 | `DECIMAL(12, 2)` | 전체 12자리 중 소수부 2자리를 보관한다. |
| 지역명 | `VARCHAR` | 길이가 다른 문자열을 저장한다. |
| 주문 시각 | `TIMESTAMP` | 날짜 안에서 시각까지 구분해야 할 때 사용한다. |

> 원본 https://duckdb.org/docs/2.0/sql/data_types/overview

## 지역별 매출과 GROUP BY ALL

```sql
SELECT region, count(*) AS order_count, sum(amount) AS revenue
FROM orders
GROUP BY ALL
ORDER BY revenue DESC;
```

서울은 3건에 42000원, 부산은 1건에 8000원이다. `GROUP BY ALL`은 선택 목록에서 집계 함수로 감싸지 않은 열을 그룹 기준으로 사용한다. 여기에 `ordered_on`을 추가하면 결과 한 행의 단위가 '지역'에서 '지역과 주문일'로 바뀐다. 총매출이 일정 금액 이상인 그룹만 남기려면 `GROUP BY` 다음에 `HAVING sum(amount) >= 10000`을 둔다.

> 원본 https://duckdb.org/docs/2.0/sql/query_syntax/groupby

## 조인에서 기준 행 보존하기

대구처럼 주문이 없는 지역까지 보고서에 넣으려면 전체 지역 목록에서 출발한다. `LEFT JOIN`은 오른쪽에서 일치하는 주문을 찾지 못해도 지역 행을 남긴다.

```sql
WITH regions(region) AS (VALUES ('서울'), ('부산'), ('대구'))
SELECT r.region, count(o.order_id) AS order_count,
       coalesce(sum(o.amount), 0) AS revenue
FROM regions AS r
LEFT JOIN orders AS o ON o.region = r.region
GROUP BY r.region
ORDER BY revenue DESC;
```

대구에 대응하는 행에서 `o.order_id`와 `o.amount`는 모두 `NULL`이다. `count(o.order_id)`는 0이 되고 `coalesce`는 합계를 0원으로 표시한다. 이 위치에 `count(*)`를 쓰면 조인이 보존한 대구 행까지 세어 1건으로 표시한다.

> 원본 https://duckdb.org/docs/2.0/sql/query_syntax/from

## 윈도 함수와 QUALIFY

서울의 최고 금액은 15000원이고 이 금액의 주문이 두 건이다. 지역마다 주문을 한 건씩 뽑는 보고서라면 동점 처리 기준이 필요하다.

```sql
SELECT region, order_id, amount,
       row_number() OVER (
           PARTITION BY region ORDER BY amount DESC, order_id ASC
       ) AS position_in_region
FROM orders
QUALIFY position_in_region = 1
ORDER BY amount DESC;
```

`PARTITION BY`는 지역마다 순번을 새로 매긴다. 서울에서는 동점인 103번과 104번 중 주문 번호가 작은 103번, 부산에서는 102번이 남는다. 동점 주문을 모두 남기려면 윈도 식을 `rank() OVER (PARTITION BY region ORDER BY amount DESC)`로 바꾼다. 이때 주문 번호까지 정렬 기준에 넣으면 서로 다른 순위가 된다.

| 필터 | 판단 대상 | 예 |
|---|---|---|
| `WHERE` | 집계 전의 개별 주문 | 특정 날짜 이후의 주문 |
| `HAVING` | 집계한 그룹 | 매출 합계가 10000원 이상인 지역 |
| `QUALIFY` | 윈도 함수를 계산한 행 | 지역별 금액 순위가 1인 주문 |

> 원본 https://duckdb.org/docs/2.0/sql/query_syntax/qualify
