# DuckDB 실행 계획과 성능 진단

## EXPLAIN과 EXPLAIN ANALYZE

[2장](02_file_import_and_export.md)의 `orders.parquet`에서 특정 날짜의 매출을 구한다. 먼저 `EXPLAIN`으로 옵티마이저가 선택한 물리 실행 계획을 읽는다. 같은 쿼리에 `EXPLAIN ANALYZE`를 붙이면 실제로 실행해 연산자별 출력 행 수와 소요 시간을 볼 수 있다.

```sql
EXPLAIN
SELECT region, sum(amount) AS revenue
FROM read_parquet('orders.parquet')
WHERE ordered_on = DATE '2025-01-02'
GROUP BY region;

EXPLAIN ANALYZE
SELECT region, sum(amount) AS revenue
FROM read_parquet('orders.parquet')
WHERE ordered_on = DATE '2025-01-02'
GROUP BY region;
```

계획은 데이터를 읽는 스캔부터 그 출력을 소비하는 연산자 방향으로 따라간다. 예제에서는 날짜 조건을 통과하는 주문이 두 건이고 집계 결과는 서울 한 행이다. 스캔의 출력이 두 행이라고 해서 저장 장치에서 물리적으로 두 행만 읽었다는 뜻은 아니다. 연산자 시간 역시 병렬 작업이 겹치므로 단순히 더하면 전체 경과 시간보다 커질 수 있다.

> 원본 https://duckdb.org/docs/2.0/guides/meta/explain_analyze

## Parquet에서 읽기를 줄이는 조건

Parquet 파일은 여러 행을 행 그룹(row group)으로 묶고 그 안에서 열별로 데이터를 저장한다. 위 쿼리는 지역과 금액을 집계하고 주문일로 필터링하므로 주문 번호 열을 읽을 필요가 없다. 필요한 열만 스캔에 전달하는 최적화를 프로젝션 푸시다운(projection pushdown)이라고 한다.

날짜 조건을 스캔에 전달하는 필터 푸시다운(filter pushdown)은 행 그룹 통계와 함께 작동한다. 어떤 그룹의 최대 주문일이 1월 1일이면 1월 2일 주문은 그 안에 없으므로 그룹 전체를 건너뛸 수 있다. 최솟값과 최댓값 사이에 1월 2일이 포함되면 실제 값을 읽어 판별해야 한다.

```sql
SELECT row_group_id, path_in_schema, stats_min_value, stats_max_value
FROM parquet_metadata('orders.parquet')
WHERE path_in_schema = 'ordered_on'
ORDER BY row_group_id;
```

네 건짜리 예제에서는 두 날짜가 한 그룹에 들어가므로 날짜 조건만으로 해당 그룹을 건너뛸 수 없다. 날짜순으로 정렬한 큰 파일이라면 그룹마다 날짜 범위가 좁아져 같은 조건으로 더 많은 그룹을 제외할 수 있다.

> 원본 https://duckdb.org/docs/2.0/data/parquet/overview

## 메모리와 임시 디스크

집계 그룹이 많거나 두 테이블 사이에 일대다 관계가 겹치면 입력 파일보다 중간 결과가 커질 수 있다. DuckDB는 일부 정렬, 조인, 집계의 중간 데이터를 임시 디스크로 내보내 메모리보다 큰 작업을 처리한다. 모든 연산이나 메모리 할당이 같은 방식으로 제한되는 것은 아니다.

```sql
SELECT current_setting('threads') AS threads,
       current_setting('memory_limit') AS memory_limit,
       current_setting('temp_directory') AS temp_directory;
```

아래는 병렬 작업 수와 메모리 한도를 조정하는 예다. 수치는 실행 환경에 맞춰 정한다. 임시 파일 경로에는 쓰기 권한과 여유 공간이 있어야 한다.

```sql
SET threads = 2;
SET memory_limit = '1GB';
SET temp_directory = './duckdb-tmp';
```

> 원본 https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads  
> 원본 https://duckdb.org/docs/2.0/guides/performance/environment

## 느린 쿼리의 원인 좁히기

| 실행 계획이나 환경에서 관찰한 현상 | 확인할 항목 |
|---|---|
| Parquet 스캔이 오래 걸린다. | 읽는 파일과 열의 수, 스캔에 전달된 필터, 행 그룹의 날짜 범위를 확인한다. |
| 조인 직후 행 수가 급증한다. | 각 테이블에서 조인 키가 몇 번씩 나타나는지 센다. 양쪽에 중복 키가 있으면 해당 키의 결과 행 수는 두 건수의 곱이다. |
| 정렬이나 집계 중 메모리가 부족하다. | 중간 결과의 행 수, 그룹 수, 작업 스레드 수, 임시 디스크 경로와 남은 공간을 확인한다. |
| SQL은 빠른데 애플리케이션에서 느리다. | 쿼리 실행과 전체 결과의 전송·객체 변환을 나눠 측정한다. 큰 결과는 배치 단위로 소비할 수 있다. |

네 건의 주문으로는 필터와 집계의 행 수를 해석할 수 있다. 성능 차이를 측정할 때는 실제 작업과 비슷한 데이터 크기와 분포에서 같은 결과를 내는 쿼리끼리 비교한다.

> 원본 https://duckdb.org/docs/2.0/guides/meta/explain_analyze  
> 원본 https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads  
> 원본 https://duckdb.org/docs/2.0/clients/python/overview
