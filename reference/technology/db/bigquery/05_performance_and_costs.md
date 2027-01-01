# BigQuery 실행 계획과 쿼리 비용

## 쿼리 비용을 결정하는 기준

매출 보고서에 합계 한 줄만 표시해도 몇 년치 주문을 읽었다면 처리량이 크다. 비용을 추정할 때는 먼저 프로젝트에서 쿼리에 적용하는 요금 방식을 확인한다.

| 요금 방식 | 계산 기준 | 살펴볼 지표 |
|---|---|---|
| 온디맨드 | 쿼리가 처리한 데이터에 과금 단위와 최소 과금량을 적용한다. | 처리 바이트, 청구 바이트 |
| 용량 기반 | 시간에 따라 확보한 슬롯 용량에 과금한다. | 예약 용량, 자동 확장량, 시간대별 슬롯 사용량 |

두 방식 모두 쿼리를 실행할 때 슬롯을 사용한다. 용량 기반 요금에서는 여러 작업이 예약 용량을 공유할 수 있으므로 한 작업의 슬롯 사용 시간만으로 전체 청구액을 계산할 수 없다. 테이블 저장 비용도 쿼리 실행 비용과 별도로 계산한다.

> 원본 https://cloud.google.com/bigquery/pricing

## 실행 전에 읽을 데이터 줄이기

[날짜별 주문 테이블](04_partitioning_and_clustering.md)에서 1월 2일의 서울 매출을 구한다. 같은 값을 얻는 다음 두 쿼리가 어떤 파티션을 읽는지 비교해 보자.

```sql
SELECT SUM(IF(ordered_on = DATE '2025-01-02', amount, NULL)) AS revenue
FROM bq_study.orders_by_day
WHERE ordered_on >= DATE '2025-01-01' AND ordered_on < DATE '2025-02-01'
  AND region = '서울';

SELECT SUM(amount) AS revenue
FROM bq_study.orders_by_day
WHERE ordered_on = DATE '2025-01-02' AND region = '서울';
```

첫 쿼리는 1월 전체를 조회 범위에 넣고 합계에 포함할 날짜를 `IF`로 고른다. 두 번째는 날짜 조건으로 처음부터 하루치 파티션만 지정한다. 두 결과 모두 30000원이다. 네 건짜리 테이블에서는 최소 과금량 때문에 청구 바이트가 같을 수 있다.

열 선택도 처리량에 영향을 준다. 예를 들어 클러스터링하지 않은 테이블에서 `SELECT * LIMIT 10`은 반환 행 수를 제한해도 전체 열을 읽을 수 있다. 샘플 확인에는 콘솔의 미리보기를 쓰고, 분석 쿼리는 실제로 필요한 열만 선택한다.

> 원본 https://docs.cloud.google.com/bigquery/docs/best-practices-performance-compute
>
> 원본 https://docs.cloud.google.com/bigquery/docs/querying-partitioned-tables

## 예상 처리량과 최대 청구 바이트

콘솔의 쿼리 편집기에서 문장을 하나씩 선택하면 검증 결과와 예상 처리량을 볼 수 있다. Google Cloud CLI의 `bq` 도구에서는 실습 프로젝트를 기본 프로젝트로 지정하고 `--dry_run`을 쓴다. 이 옵션은 쿼리를 실행하지 않고 문장을 검증하고 처리량을 추정한다.

```sh
bq --location=asia-northeast3 query --use_legacy_sql=false --dry_run \
  "SELECT SUM(amount)
   FROM bq_study.orders_by_day
   WHERE ordered_on = DATE '2025-01-02' AND region = '서울'"
```

온디맨드 쿼리에 최대 청구 바이트(`maximum_bytes_billed`)를 설정하면 실행 전 추정치가 상한을 넘을 때 쿼리가 과금 없이 실패한다. 클러스터링된 테이블은 실행 중에 건너뛸 블록이 확정되므로 사전 추정치가 실제 청구량보다 클 수 있다. 이때는 실제로는 상한 안에 드는 쿼리도 거부될 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/running-queries
>
> 원본 https://docs.cloud.google.com/bigquery/docs/best-practices-costs

## 실행 그래프에서 병목 찾기

실행이 끝난 쿼리의 실행 세부정보에서 단계별 입력과 출력, 셔플 크기를 확인한다. 캐시된 결과를 반환한 작업에는 실행 그래프가 없을 수 있으므로 두 쿼리의 실행 시간을 비교하기 전에 캐시 사용 여부를 확인한다.

| 관찰한 현상 | 확인할 내용 |
|---|---|
| 첫 단계에서 예상보다 많은 바이트를 읽는다. | 조회 날짜와 선택한 열을 확인한다. |
| 조인 뒤 행 수가 크게 늘어난다. | 양쪽의 조인 키가 각각 몇 번 나타나는지 확인한다. 품목을 펼쳤다면 주문 한 건이 여러 행으로 바뀐다. |
| 셔플 양이 크고 일부 작업만 오래 걸린다. | 특정 키에 데이터가 몰렸는지, 필요한 단위로 먼저 집계한 뒤 조인해도 결과가 같은지 확인한다. |

경과 시간이 2초이고 `total_slot_ms`가 8000이면 실행 중 평균적으로 슬롯 4개를 사용한 셈이다. 작업이 실행되기 전 대기 시간은 이 계산에서 제외한다. [작업 이력](06_access_control_and_operations.md)에서 실행 시간과 대기 시간을 나눠 볼 수 있다.

> 원본 https://docs.cloud.google.com/bigquery/docs/query-plan-explanation
>
> 원본 https://docs.cloud.google.com/bigquery/docs/information-schema-jobs-by-user
