# BigQuery 접근 권한과 작업 이력

## 쿼리 실행과 데이터 조회 권한

분석팀이 `analytics-prod` 프로젝트에서 쿼리를 실행해 판매팀의 `sales-prod.shop.orders`를 읽는다고 하자. 작업을 만드는 곳과 데이터를 읽는 곳이 다르다.

```sql
SELECT region, SUM(amount) AS revenue
FROM `sales-prod.shop.orders`
GROUP BY region;
```

| 작업 | 권한을 확인할 대상 | 필요한 권한의 예 | 사전 정의된 역할의 예 |
|---|---|---|---|
| 쿼리 작업 생성 | `analytics-prod` 프로젝트 | `bigquery.jobs.create` | `roles/bigquery.jobUser` |
| 원본 주문 조회 | `sales-prod.shop.orders` 테이블 | `bigquery.tables.getData` | `roles/bigquery.dataViewer` |
| 결과를 새 테이블로 저장 | 대상 데이터 세트 | `bigquery.tables.create`, `bigquery.tables.updateData` | `roles/bigquery.dataEditor` |

결과를 화면에서 확인할 때는 마지막 행의 권한이 필요 없다. 예약 작업에서만 접근이 거부된다면 콘솔에 로그인한 사용자와 예약 작업의 실행 계정이 같은지 먼저 확인한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/running-queries
>
> 원본 https://docs.cloud.google.com/bigquery/docs/access-control

## 주문 원본을 공개하지 않고 매출 공유하기

판매팀은 주문 번호와 개별 결제액을 보관하고 분석팀에는 지역별 일 매출만 공유하려고 한다. 원본과 같은 위치에 별도의 보고용 데이터 세트를 준비한 뒤 다음과 같은 뷰를 만든다. 프로젝트와 데이터 세트 이름은 구성 예시다.

```sql
CREATE VIEW `sales-prod.reports.daily_revenue` AS
SELECT ordered_on, region, SUM(amount) AS revenue
FROM `sales-prod.shop.orders`
GROUP BY ordered_on, region;
```

일반 뷰를 만들기만 하면 조회자에게 원본을 읽을 권한도 필요하다. 승인된 뷰(authorized view)로 공유하려면 원본 데이터 세트 `shop`의 접근 설정에서 `reports.daily_revenue` 뷰가 원본을 읽도록 허용한다. 분석팀에는 뷰 조회 권한과 쿼리를 실행할 프로젝트의 작업 생성 권한을 부여한다.

요구 사항에 따라 공개할 범위를 다르게 정할 수 있다.

| 요구 사항 | 적용 방법 |
|---|---|
| 보고서에 집계 결과만 제공한다. | 승인된 뷰에서 집계 기준과 출력할 열을 고정한다. |
| 각 지점은 자기 지역의 주문만 본다. | 행 수준 액세스 정책으로 사용자 그룹별로 조회할 수 있는 행을 제한한다. |
| 고객 연락처는 담당자만 읽는다. | 민감한 열에 정책 태그를 붙이고 열 수준 접근 제어를 적용한다. |

> 원본 https://docs.cloud.google.com/bigquery/docs/authorized-views
>
> 원본 https://docs.cloud.google.com/bigquery/docs/managing-row-level-security
>
> 원본 https://docs.cloud.google.com/bigquery/docs/column-level-security-intro

## 내 쿼리의 대기 시간과 실행 시간

실습 프로젝트로 돌아와 쿼리 위치를 서울 리전으로 맞춘다. `INFORMATION_SCHEMA.JOBS_BY_USER`에는 현재 프로젝트와 해당 리전에서 내가 실행한 작업이 기록된다. 조회에는 프로젝트의 `bigquery.jobs.list` 권한이 필요하다.

```sql
SELECT job_id, creation_time, state, error_result.message AS error_message,
       TIMESTAMP_DIFF(start_time, creation_time, MILLISECOND) AS wait_ms,
       TIMESTAMP_DIFF(end_time, start_time, MILLISECOND) AS run_ms,
       total_bytes_processed, total_bytes_billed, total_slot_ms, cache_hit
FROM `region-asia-northeast3`.INFORMATION_SCHEMA.JOBS_BY_USER
WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 DAY)
  AND job_type = 'QUERY'
  AND state = 'DONE'
ORDER BY creation_time DESC
LIMIT 20;
```

`DONE`은 작업이 끝났다는 뜻이다. 실패한 작업도 포함하므로 먼저 `error_result`를 확인한다. 실행에 성공한 작업에서는 다음 순서로 지연 원인을 좁힐 수 있다.

1. `cache_hit`이 참이면 저장된 결과를 재사용했다. 실제로 계산한 쿼리와 실행 시간을 비교할 때는 따로 분류한다.
2. `wait_ms`가 길면 같은 시간대에 대기 중이던 작업과 슬롯 사용 현황을 확인한다.
3. `run_ms`가 길면 `total_bytes_processed`와 `total_slot_ms`를 이전 실행과 비교한다. 처리량이 비슷한데 슬롯 사용량이 늘었다면 [실행 그래프](05_performance_and_costs.md)에서 조인과 셔플 단계를 살펴본다.

여러 문장을 한 번에 실행하면 상위 스크립트 작업과 개별 문장의 하위 작업이 함께 기록될 수 있다. 사용량을 합산할 때는 상위 작업(`statement_type = 'SCRIPT'`)을 제외해 중복 집계를 피한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/information-schema-jobs-by-user
>
> 원본 https://docs.cloud.google.com/bigquery/docs/information-schema-jobs
>
> 원본 https://docs.cloud.google.com/bigquery/docs/managing-jobs
