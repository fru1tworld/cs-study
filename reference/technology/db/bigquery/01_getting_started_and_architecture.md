# BigQuery 시작하기와 실행 구조

## 지역별 매출을 구하는 첫 쿼리

BigQuery는 Google Cloud에서 제공하는 서버리스 데이터 웨어하우스다. 사용자가 SQL로 읽을 열과 집계 기준을 정하면 BigQuery가 데이터를 여러 작업으로 나누고 실행에 필요한 계산 자원을 배분한다.

Google Cloud 콘솔에서 쿼리를 실행할 프로젝트를 선택하고 BigQuery의 SQL 편집기를 연다. [DuckDB에서 다룬 주문 네 건](../duckdb/01_getting_started_and_architecture.md)을 GoogleSQL로 집계해 보자. `WITH`로 정의한 `orders`는 이 문장 안에서만 쓸 수 있어 별도 테이블을 만들 필요가 없다.

```sql
WITH orders AS (
    SELECT 101 AS order_id, DATE '2025-01-01' AS ordered_on,
           '서울' AS region, 12000 AS amount
    UNION ALL SELECT 102, DATE '2025-01-01', '부산',  8000
    UNION ALL SELECT 103, DATE '2025-01-02', '서울', 15000
    UNION ALL SELECT 104, DATE '2025-01-02', '서울', 15000
)
SELECT region, COUNT(*) AS order_count, SUM(amount) AS revenue
FROM orders
GROUP BY region
ORDER BY revenue DESC;
```

| region | order_count | revenue |
|---|---:|---:|
| 서울 | 3 | 42000 |
| 부산 | 1 | 8000 |

103번과 104번은 주문일, 지역, 금액이 같다. `SUM(DISTINCT amount)`를 쓰면 서울 매출에서 15000원 한 건이 빠진다. 주문이 중복됐는지 판단할 때는 주문 번호를 기준으로 삼는다.

> 원본 https://docs.cloud.google.com/bigquery/docs/introduction
>
> 원본 https://docs.cloud.google.com/bigquery/docs/running-queries

## 프로젝트, 데이터 세트, 테이블

주문을 매일 조회한다면 테이블에 저장해 두고 여러 쿼리에서 참조할 수 있다. 예를 들어 `sales-prod.shop.orders`라는 이름은 세 부분으로 나뉜다.

| 구성 요소 | 예 | 역할 |
|---|---|---|
| 프로젝트 | `sales-prod` | 데이터 세트가 속한 Google Cloud 프로젝트 |
| 데이터 세트 | `shop` | 테이블과 뷰를 묶고 데이터 위치와 접근 권한을 관리하는 단위 |
| 테이블 | `orders` | 스키마에 따라 주문 행을 저장하는 대상 |

분석팀은 별도 프로젝트에서 쿼리 작업(job)을 실행하면서 판매팀 프로젝트의 주문 테이블을 읽을 수 있다. 이때 쿼리 실행 권한과 원본 테이블을 읽는 권한은 각각의 프로젝트에서 확인한다. 같은 프로젝트 안에서 실습할 때는 프로젝트 ID를 생략하고 `bq_study.orders`처럼 쓴다.

데이터 세트의 위치는 생성한 뒤 직접 바꿀 수 없다. 이후 예제는 데이터 세트와 쿼리 작업의 위치를 모두 서울 리전(`asia-northeast3`)으로 맞춘다.

> 원본 https://docs.cloud.google.com/bigquery/docs/datasets-intro
>
> 원본 https://docs.cloud.google.com/bigquery/docs/locations

## 테이블을 읽고 결과를 합치는 과정

같은 쿼리를 수억 건의 주문 테이블에 실행한다고 하자. BigQuery는 저장 공간과 계산 자원을 따로 관리한다. 열 단위로 저장한 테이블에서 지역과 금액을 읽고, 여러 작업자가 나눠서 합계를 계산할 수 있다.

```text
작업자 A   서울 12000, 부산 8000    -> 서울 12000, 부산 8000
작업자 B   서울 15000, 서울 15000   -> 서울 30000
                                      |
                               지역 기준으로 재분배
                                      |
                         서울 42000     부산 8000
```

위 그림은 부분 합계를 구한 뒤 같은 지역의 값을 모으는 예다. 실행 계획에서 작업을 나눈 단위를 단계(stage), 단계 사이에서 중간 결과를 주고받는 과정을 셔플(shuffle)이라고 한다. 실제 단계 구성은 데이터 크기와 실행 중 수집한 통계에 따라 달라진다.

슬롯(slot)은 각 단계의 작업을 수행하는 가상 계산 단위다. 여러 슬롯이 동시에 일하므로 쿼리의 경과 시간과 전체 슬롯이 일한 시간의 합은 다르다. [성능과 비용](05_performance_and_costs.md)에서 두 지표를 함께 읽는 방법을 다룬다.

> 원본 https://docs.cloud.google.com/bigquery/docs/slots
>
> 원본 https://docs.cloud.google.com/bigquery/docs/query-plan-explanation
