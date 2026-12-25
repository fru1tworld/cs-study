# DuckDB 클라이언트와 확장

## Python에서 저장된 주문 조회하기

[2장](02_file_import_and_export.md)의 CLI를 닫고 `sales.duckdb`가 있는 디렉터리에서 실행한다. DuckDB 2.0 Python 클라이언트에는 Python 3.11 이상이 필요하다. 사용하는 Python 환경에 `python -m pip install 'duckdb>=2.0,<2.1'`로 설치한다.

```python
import duckdb

with duckdb.connect("sales.duckdb", read_only=True) as con:
    result = con.execute(
        "SELECT count(*), sum(amount) FROM orders WHERE region = ?",
        ["서울"],
    ).fetchone()
    print(result)
```

결과는 `(3, 42000)`이다. 지역명은 `?`에 바인딩할 값으로 전달한다. 읽기 전용 연결은 기존 파일을 여는 용도이므로 경로가 잘못되면 새 빈 데이터베이스가 생기는 대신 연결 단계에서 오류를 확인할 수 있다. `with` 블록이 끝나면 연결이 닫힌다.

> 원본 https://duckdb.org/docs/2.0/clients/python/overview

## 결과를 Python 객체로 가져오기

`con.sql()`로 만든 조회 결과는 관계(relation)로 표현된다. 관계에는 어떤 데이터를 구할지가 담기며, 출력하거나 값을 가져올 때 조회가 실행된다. 연결이 열린 동안 필요한 형식으로 변환한다.

```python
import duckdb

with duckdb.connect("sales.duckdb", read_only=True) as con:
    summary = con.sql("""
        SELECT region, sum(amount) AS revenue
        FROM orders GROUP BY region ORDER BY revenue DESC
    """)
    print(summary.fetchall())
```

| 메서드 | 결과 | 사용할 때 |
|---|---|---|
| `fetchall()` | 튜플의 리스트 | 소량의 결과를 Python 코드에서 순회한다. |
| `df()` | pandas DataFrame | pandas를 설치한 환경에서 표를 후처리한다. |
| `to_arrow_table()` | PyArrow Table | 결과 전체를 Arrow 형식으로 넘긴다. |
| `to_arrow_reader()` | Arrow RecordBatchReader | 연결을 열어 둔 채 결과를 배치 단위로 소비한다. |

> 원본 https://duckdb.org/docs/2.0/clients/python/overview

## JDBC에서 같은 파일 열기

프로젝트의 클래스패스에 Maven Central의 JDBC 드라이버를 추가한다. Gradle Kotlin DSL에서는 `implementation("org.duckdb:duckdb_jdbc:2.0.1.0")` 형식으로 의존성을 선언한다. JDBC URL은 `jdbc:duckdb:` 뒤에 파일 경로를 붙인다. 상대 경로는 JVM의 작업 디렉터리를 기준으로 하므로 CLI에서 사용한 디렉터리에서 실행한다.

```java
import java.sql.DriverManager;
import java.sql.SQLException;

class SalesReport {
    public static void main(String[] args) throws SQLException {
        String sql = "SELECT sum(amount) FROM orders WHERE region = ?";
        try (var connection = DriverManager.getConnection("jdbc:duckdb:sales.duckdb");
             var statement = connection.prepareStatement(sql)) {
            statement.setString(1, "서울");
            try (var rows = statement.executeQuery()) {
                if (rows.next()) {
                    System.out.println(rows.getLong(1));
                }
            }
        }
    }
}
```

> 원본 https://duckdb.org/docs/2.0/clients/java/overview

## 확장 설치와 원격 파일 조회

`httpfs`는 HTTP(S) 파일을 읽고 S3 호환 객체 저장소에 접근하는 확장이다. 기본 설정에서는 필요한 기능을 처음 쓸 때 자동으로 불러온다. 수동으로 준비할 때는 설치와 로드를 차례로 실행한다. 설치된 확장은 다음 세션에서 다시 사용할 수 있고, 로드는 현재 인스턴스에서 기능을 활성화한다.

```sql
INSTALL httpfs;
LOAD httpfs;

SELECT extension_name, installed, loaded
FROM duckdb_extensions()
WHERE extension_name = 'httpfs';
```

2장에서 만든 Parquet 파일을 HTTPS로 제공한다면 아래 경로를 실제 파일 URL로 바꿔 조회한다. HTTP 서버가 범위 요청을 지원하면 DuckDB는 Parquet 메타데이터를 확인한 뒤 필요한 바이트 범위만 요청할 수 있다. 일반 HTTP(S) 경로는 읽기 전용이다.

```sql
SELECT region, sum(amount) AS revenue
FROM read_parquet('https://example.org/orders.parquet')
GROUP BY region;
```

> 원본 https://duckdb.org/docs/2.0/extensions/overview  
> 원본 https://duckdb.org/docs/2.0/core_extensions/httpfs/overview  
> 원본 https://duckdb.org/docs/2.0/core_extensions/httpfs/https
