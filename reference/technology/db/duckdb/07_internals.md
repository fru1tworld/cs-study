# DuckDB 내부 구조

## 주문 집계 SQL에서 실행 계획까지

[2장](02_file_import_and_export.md)에서 만든 `sales.duckdb`를 열고, 1월 2일 주문의 지역별 매출을 구한다. [6장](06_performance_and_profiling.md)에서는 Parquet 파일을 읽었고, 여기서는 DuckDB 자체 저장 형식의 `orders` 테이블을 읽는다. 두 입력에 같은 주문이 들어 있으므로 기대 결과는 서울 한 행, 30000원이다.

```sql
SELECT region, sum(amount) AS revenue
FROM orders
WHERE ordered_on = DATE '2025-01-02'
GROUP BY region;
```

| 단계 | 이 쿼리에서 일어나는 일 |
|---|---|
| 파서(parser) | SQL 문자열에서 구문 트리를 만든다. 이 단계에서는 `orders`가 테이블 참조이고 `amount`가 열 참조라는 구문상의 역할을 파악한다. |
| 바인더(binder) | 카탈로그에서 `orders`를 찾고 각 열 참조를 테이블의 열에 연결한다. `amount`의 타입에 맞는 `sum`을 결정하고 집계식을 식별한다. 열 이름을 잘못 썼다면 문법이 맞아도 이 단계에서 실패한다. |
| 논리 플래너 | 테이블 읽기, 날짜 필터, 지역별 집계를 논리 연산자 트리로 표현한다. 각 연산자가 어떤 입력을 받아 어떤 결과를 내야 하는지가 정해진다. |
| 옵티마이저 | 같은 결과를 유지하면서 계획을 변환한다. 예를 들어 날짜 조건을 테이블 스캔으로 내려보내면 집계기로 전달할 행이 줄어든다. |
| 물리 플래너 | 논리 연산을 실제로 실행할 스캔·집계 연산자로 바꾼다. 실행에 쓰는 열 참조도 입력 데이터 묶음 안에서 해당 열을 찾을 수 있는 위치로 해석한다. |

아래 예제는 최적화 전후의 논리 계획과 물리 계획을 함께 표시한다. 날짜 조건이 어느 연산자에 붙는지, `region`과 `amount`가 어디에서 집계 입력이 되는지 살펴본다. 날짜 조건이 스캔에 포함되면 별도의 필터 노드가 없어도 조건은 적용된다.

```sql
SET explain_output = 'all';

EXPLAIN
SELECT region, sum(amount) AS revenue
FROM orders
WHERE ordered_on = DATE '2025-01-02'
GROUP BY region;

RESET explain_output;
```

> 원본 https://duckdb.org/docs/2.0/internals/overview  
> 원본 https://duckdb.org/docs/2.0/configuration/pragmas

## 실행 단위인 Vector와 DataChunk

물리 연산자는 같은 타입의 값 여러 개를 하나의 `Vector`로 다룬다. 같은 행 범위에 대응하는 열 벡터들을 모은 것이 `DataChunk`다. 기본 빌드의 표준 벡터 크기는 2048행이며, 실제 청크에는 그보다 적은 행이 들어갈 수 있다.

주문 예제에서 날짜 조건을 통과한 행을 논리적으로 펼치면 아래와 같다. 집계기는 같은 위치의 지역과 금액을 한 주문으로 해석한다. 주문 번호는 조건과 결과 어디에도 쓰이지 않으므로 집계 입력에서 빠진다.

| 집계 입력의 열 | 첫 번째 값 | 두 번째 값 |
|---|---|---|
| `region` | 서울 | 서울 |
| `amount` | 15000 | 15000 |

논리적으로 같은 값의 배열도 메모리에서는 여러 방식으로 표현할 수 있다. *평탄 벡터*(flat vector)는 값들을 연속된 배열에 둔다. *상수 벡터*(constant vector)는 모든 위치의 값이 같을 때 값 하나만 보관한다. *사전 벡터*(dictionary vector)는 자식 벡터와 그 안의 위치를 가리키는 인덱스를 함께 보관한다. 예를 들어 네 주문 중 세 번째와 네 번째 위치만 선택한다면 인덱스 `[2, 3]`으로 원래 값을 참조할 수 있다.

위 표는 연산자가 보는 값의 대응 관계를 나타내며, 실제 벡터 형식은 스캔과 압축 방식에 따라 달라진다.

> 원본 https://duckdb.org/docs/2.0/internals/vector

## 파이프라인에서 집계 결과가 나오는 시점

스캔은 읽은 데이터를 청크 단위로 공급한다. 필터나 프로젝션은 청크를 처리하고 다음 연산자에 넘길 수 있다. 반면 지역별 합계를 확정하려면 뒤에 오는 청크에 같은 지역 주문이 더 있는지까지 고려해야 한다. 이 때문에 해시 집계에는 입력을 모으는 단계와 결과를 읽는 단계 사이에 파이프라인 경계가 생긴다.

DuckDB 2.0.1의 `PhysicalHashAggregate` 구현에서는 다음 메서드로 이 경계를 따라갈 수 있다.

1. `Sink`가 입력 청크를 받아 그룹별 집계 상태를 갱신한다. 예제에서는 서울의 합계에 두 주문의 금액을 더한다.
2. 병렬 실행에서는 작업별로 만든 상태를 `Combine` 단계에서 모으고, `Finalize` 단계에서 결과를 읽을 준비를 마친다.
3. `GetDataInternal`이 그룹별 결과를 출력 청크에 담는다. 이 쿼리에서는 서울 한 행이 다음 연산자로 넘어간다.

`EXPLAIN ANALYZE`의 행 수는 각 연산자가 출력한 행 수다. 주문 두 건이 집계 한 행이 되는 과정은 관찰할 수 있지만, 그 수치만으로 청크 수나 작업 스레드 수를 알아낼 수는 없다.

> 원본 https://duckdb.org/docs/2.0/guides/meta/explain_analyze  
> 소스 https://github.com/duckdb/duckdb/blob/v2.0.1/src/execution/operator/aggregate/physical_hash_aggregate.cpp

## 테이블을 디스크에서 읽는 단위

`sales.duckdb` 안에서 `orders`는 일정 범위의 행을 **행 그룹**(row group)으로 묶는다. 한 행 그룹 안에서는 열마다 데이터를 따로 관리하며, 각 열의 연속된 값 범위가 **열 세그먼트**(column segment)를 이룬다. 세그먼트는 저장·압축 단위이고, 앞에서 본 청크는 연산자가 값을 주고받는 단위다. 큰 세그먼트를 스캔하면 여러 청크에 걸쳐 값을 전달할 수 있다.

```sql
SELECT row_group_id, column_name, segment_type, start, count,
       compression, stats, block_id
FROM pragma_storage_info('orders')
WHERE column_name IN ('ordered_on', 'region', 'amount')
ORDER BY row_group_id, column_name, start, segment_type;
```

`start`와 `count`는 각 세그먼트가 어느 행 범위를 담당하는지 보여 준다. `compression`은 적용된 압축 방식이고, `stats`에는 해당 타입에 제공되는 통계가 담긴다. 날짜 범위가 1월 1일부터 2일까지인 그룹에서는 범위 정보만으로 1월 2일 주문의 위치를 결정할 수 없다. 반면 최대 날짜가 1월 1일인 그룹은 이 조건에서 제외할 수 있다. 실제로 어떤 저장 단위를 건너뛸 수 있는지는 그 단위에 기록된 통계와 조건식에 달려 있다.

버퍼 관리자는 실행 중 필요한 블록을 메모리에 올린다. `Pin`은 사용 중인 블록의 메모리를 유지하고, 사용이 끝나 `Unpin`되면 버퍼 관리자가 공간을 회수할 수 있다. 같은 블록이 메모리에 남아 있으면 다음 스캔에서 재사용할 수 있다. `memory_limit`은 버퍼 관리자의 한도이므로 클라이언트가 보관한 결과까지 포함한 프로세스 전체 메모리와는 차이가 날 수 있다.

> 원본 https://duckdb.org/docs/2.0/configuration/pragmas  
> 소스 https://github.com/duckdb/duckdb/blob/v2.0.1/src/include/duckdb/storage/table/column_data.hpp  
> 소스 https://github.com/duckdb/duckdb/blob/v2.0.1/src/storage/standard_buffer_manager.cpp

## 주문이 커밋된 뒤의 WAL과 체크포인트

[4장](04_storage_and_concurrency.md)의 금액 수정을 이번에는 커밋했다고 가정하자. 기본 복구 설정으로 파일 데이터베이스를 사용할 때 DuckDB는 장애가 나도 커밋한 변경을 복원할 수 있도록 선행 기록 로그(write-ahead log, WAL)를 사용한다.

| 시점 | 주문 금액을 복구하는 데 필요한 정보 |
|---|---|
| 커밋 완료 | 변경을 복구할 정보가 영속화된다. 주문 테이블 전체를 커밋할 때마다 다시 쓸 필요가 없다. |
| 체크포인트 이전에 비정상 종료 | 다음에 파일을 열 때 엔진이 마지막 체크포인트의 상태에서 출발해 필요한 WAL 기록을 재생한다. 완료되지 않은 트랜잭션의 변경은 커밋 결과에 포함되지 않는다. |
| 체크포인트 완료 | 엔진이 커밋된 변경을 데이터베이스 파일에 반영한다. 다음 복구에서 이 체크포인트 이전의 변경을 다시 적용할 필요가 없다. |

파일을 연 상태에서 아래 쿼리로 데이터베이스 블록 크기와 현재 WAL 크기를 확인할 수 있다. 자동 체크포인트가 이미 수행됐다면 WAL 크기가 0일 수 있다. 체크포인트는 WAL 크기에 따라 자동으로 일어나며, `CHECKPOINT;`를 실행해 수동으로 요청할 수도 있다. [6장](06_performance_and_profiling.md)의 임시 디렉터리에 기록되는 정렬·집계 중간 데이터는 쿼리 실행에 쓰이고, WAL은 커밋한 데이터의 복구에 쓰인다.

```sql
SELECT database_name, block_size, used_blocks, wal_size
FROM pragma_database_size()
WHERE database_name = 'sales';
```

> 원본 https://duckdb.org/docs/2.0/sql/statements/checkpoint  
> 원본 https://duckdb.org/docs/2.0/configuration/pragmas  
> 소스 https://github.com/duckdb/duckdb/blob/v2.0.1/src/storage/wal_replay.cpp
