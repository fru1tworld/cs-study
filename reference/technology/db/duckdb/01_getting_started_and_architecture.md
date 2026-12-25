# DuckDB 시작하기와 실행 구조

## 주문 파일에 SQL을 실행하는 과정

DuckDB는 애플리케이션 프로세스 안에서 실행할 수 있는 분석용 데이터베이스다. 예를 들어 한 달치 주문에서 지역별 매출을 구하려면 주문 날짜, 지역, 금액 열을 읽어 많은 행을 한꺼번에 집계한다. CLI에서 이 쿼리를 실행하면 CLI 프로세스 안의 엔진이 파일을 읽고 결과를 출력한다. Python이나 Java에서도 같은 방식으로 엔진을 호출할 수 있다.

`FROM`에는 데이터베이스 테이블뿐 아니라 CSV나 Parquet 파일을 지정할 수 있다. 원본 파일을 곧바로 조회할 수도 있고, 여러 차례 수정하거나 다른 프로그램에서 다시 열어야 할 데이터는 DuckDB 테이블에 저장할 수도 있다.

> 원본 https://duckdb.org/docs/2.0/connect/overview  
> 원본 https://duckdb.org/docs/2.0/sql/query_syntax/from

## CLI 설치와 첫 쿼리

DuckDB 2.0 LTS CLI는 단일 실행 파일로 배포된다. 공식 설치 페이지에서 운영체제와 CPU에 맞는 CLI를 내려받아 압축을 푼다. macOS와 Linux에서는 실행 파일이 있는 디렉터리에서 다음 명령으로 시작한다. 이후 예제의 `duckdb`는 실행 파일 디렉터리를 `PATH`에 추가한 경우의 표기다.

```sh
./duckdb
```

CLI 프롬프트에서 SQL 문은 세미콜론으로 끝낸다. 다음 쿼리는 엔진 버전과 두 주문의 총액을 각각 출력한다.

```sql
SELECT version();

SELECT sum(amount) AS total
FROM (VALUES (12000), (8000)) AS orders(amount);
```

두 번째 쿼리의 결과는 20000이다. CLI 명령은 점으로 시작한다. `.tables`는 테이블 목록을 표시하고 `.quit`은 세션을 종료한다. 둘 다 한 줄에 하나씩 입력한다.

> 원본 https://duckdb.org/docs/2.0/clients/cli/overview

## 인메모리와 파일 연결

| 실행 명령 | 저장 위치 | 용도 |
|---|---|---|
| `duckdb` | 인메모리 데이터베이스 | 파일을 잠깐 조회하거나 SQL 식을 실험한다. 세션을 종료하면 생성한 테이블도 사라진다. |
| `duckdb sales.duckdb` | 현재 디렉터리의 데이터베이스 파일 | 새 파일을 만들거나 기존 파일을 열어 이전에 저장한 테이블을 이어서 사용한다. |

인메모리 연결에서도 정렬이나 집계에 필요한 중간 결과가 크면 엔진이 임시 디스크를 사용할 수 있다. 테이블을 다음 세션에 보관할지와 쿼리의 작업 공간을 어디에 둘지는 별개의 결정이다.

> 원본 https://duckdb.org/docs/2.0/connect/overview

## 실습용 주문 데이터 준비

이후 장에서는 같은 디렉터리에서 작업한다. 첫 CLI를 종료하고 빈 실습 디렉터리에서 `duckdb sales.duckdb`로 새 세션을 연다. 아래 쿼리를 한 번 실행하면 현재 디렉터리에 헤더와 주문 네 건이 든 `orders.csv`가 생긴다. 날짜는 주문일, 금액은 원 단위다.

```sql
COPY (
    SELECT * FROM (VALUES
        (101, DATE '2025-01-01', '서울', 12000),
        (102, DATE '2025-01-01', '부산',  8000),
        (103, DATE '2025-01-02', '서울', 15000),
        (104, DATE '2025-01-02', '서울', 15000)
    ) AS sample(order_id, ordered_on, region, amount)
) TO 'orders.csv' (FORMAT CSV, HEADER);

SELECT region, sum(amount) AS revenue
FROM 'orders.csv'
GROUP BY region
ORDER BY revenue DESC;
```

| region | revenue |
|---|---:|
| 서울 | 42000 |
| 부산 | 8000 |

이 시점에 주문은 CSV에만 있다. [파일 읽기와 내보내기](02_file_import_and_export.md)에서 이 데이터를 데이터베이스 테이블에 적재한다.

> 원본 https://duckdb.org/docs/2.0/sql/statements/copy
