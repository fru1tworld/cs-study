# 타입과 중첩 데이터

## 물리 타입에 의미 부여하기

> 원본: https://parquet.apache.org/docs/file-format/types/
>
> 원본: https://parquet.apache.org/docs/file-format/types/logicaltypes/

물리 타입(physical type)은 값을 저장하는 기본 표현이고, 논리 타입(logical type)은 저장한 값을 어떻게 해석할지 정한다. 예를 들어 물리 타입이 같은 두 열도 하나는 주문 수량이고 다른 하나는 주문 날짜일 수 있다.

| 물리 타입 | 논리 타입 예 | 저장한 값의 해석 |
| --- | --- | --- |
| INT32 | DATE | 1970년 1월 1일부터 센 날짜 수. 1은 1970년 1월 2일이다. |
| BYTE_ARRAY | STRING | 바이트열을 UTF-8 문자열로 읽는다. |
| INT64 | DECIMAL(12, 2) | 정수 12345는 소수 둘째 자리까지 표현한 123.45다. |

DECIMAL의 정밀도(precision)는 표현할 수 있는 전체 자릿수이고 스케일(scale)은 소수점 이하 자릿수다. 이 밖에 Parquet에는 BOOLEAN, INT96, FLOAT, DOUBLE, FIXED_LEN_BYTE_ARRAY 등의 물리 타입이 있다. INT96은 기존 파일에서 볼 수 있는 타입이며 공식 문서는 사용 중단된 타입으로 분류한다.

## 정의 수준과 반복 수준

> 원본: https://parquet.apache.org/docs/file-format/nestedencoding/
>
> 원본: https://parquet.apache.org/docs/file-format/nulls/

주문에 배송지 객체가 선택적으로 들어가고 그 안의 우편번호도 생략할 수 있다고 하자. 우편번호 값만 모으면 배송지가 없는 주문과 배송지는 있지만 우편번호가 없는 주문을 구분할 수 없다. Parquet는 값과 함께 **정의 수준**(definition level)을 기록해 경로가 어디까지 존재하는지 나타낸다.

```text
message Order {
  required int64 id;
  optional group delivery {
    optional binary postal_code (STRING);
  }
}
```

| 주문의 delivery | postal_code의 정의 수준 | 값 영역에 기록하는 내용 |
| --- | ---: | --- |
| null | 0 | 없음 |
| 우편번호가 없는 객체 | 1 | 없음 |
| 우편번호가 "04524"인 객체 | 2 | 문자열의 바이트 |

**반복 수준**(repetition level)은 반복 필드를 펼쳤을 때 어느 깊이에서 다음 항목이 이어지는지를 나타낸다. 예를 들어 최상위에 `repeated int64 item_id` 필드 하나가 있고 두 주문의 상품이 각각 [7, 9], [4]라면 값은 7, 9, 4 순서로 이어진다. 반복 수준은 0, 1, 0이다. 가운데 1은 같은 주문의 다음 상품이고 마지막 0에서 새 주문이 시작된다.

## 빈 목록과 null 원소

> 원본: https://parquet.apache.org/docs/file-format/types/logicaltypes/

논리 타입 LIST의 표준 3단계 표현에서는 바깥 그룹이 목록, 가운데 반복 그룹이 항목의 출현, 안쪽 필드가 원소 값을 나타낸다.

```text
optional group tags (LIST) {
  repeated group list {
    optional binary element (STRING);
  }
}
```

이 스키마에서 null 목록, 빈 목록, null 하나가 든 목록, 문자열 하나가 든 목록의 정의 수준은 차례로 0, 1, 2, 3이다. 앞의 세 경우에는 문자열 바이트가 없다. 같은 값 영역을 읽어도 수준 정보를 결합하면 원래의 서로 다른 목록을 복원할 수 있다.

## 수준과 값 스트림에서 네 행 복원하기

> 원본: https://parquet.apache.org/docs/file-format/nestedencoding/
>
> 원본: https://parquet.apache.org/docs/file-format/data-pages/encodings/
>
> 원본: https://github.com/apache/parquet-format/blob/master/src/main/thrift/parquet.thrift

위의 tags 스키마에 `null`, `[]`, `[null]`, `["A", null]` 네 행을 순서대로 쓴다. 반복 수준의 최댓값은 반복 그룹이 하나이므로 1이다. 정의 수준은 바깥 목록, 반복 항목, 실제 원소까지 세 단계를 구분하므로 최댓값이 3이다.

| 위치 | 반복 수준 | 정의 수준 | 디코더 동작 |
| ---: | ---: | ---: | --- |
| 0 | 0 | 0 | 새 행을 열고 목록을 null로 둔다. |
| 1 | 0 | 1 | 새 행에 빈 목록을 만든다. |
| 2 | 0 | 2 | 새 행에 목록을 만들고 null 원소를 넣는다. |
| 3 | 0 | 3 | 새 행에 목록을 만들고 값 스트림에서 문자열 하나를 소비한다. |
| 4 | 1 | 2 | 직전 행의 같은 목록에 null 원소를 추가한다. |

이 표를 압축하지 않은 V2 데이터 페이지로 써 보자. 수준은 각각 비트 패킹 한 묶음, 문자열은 PLAIN을 택한 예다. 아래는 페이지 헤더를 제외한 본문 전체다.

```text
03 10       반복 수준: 0 0 0 0 1
03 E4 02    정의 수준: 0 1 2 3 2
01 00 00 00 41    길이 1인 문자열 A
```

각 수준 스트림의 첫 바이트 03은 8개 슬롯짜리 비트 패킹 묶음 하나를 뜻한다. 반복 수준은 슬롯당 1비트다. 다섯 번째 값만 1이므로 하위 비트부터 채우면 10(16진수)이 된다. 정의 수준은 슬롯당 2비트다. 처음 네 값 0, 1, 2, 3이 E4 한 바이트를 채우고 다섯 번째 값 2가 다음 바이트의 하위 2비트에 들어간다.

헤더의 `num_values`는 5이므로 디코더는 패딩 슬롯을 버린다. `num_rows`는 4이고 `num_nulls`는 값 영역에 대응하는 값이 없는 위치 네 곳을 센다. 실제 문자열을 소비하는 시점은 정의 수준이 3인 한 곳이다. 매 위치마다 값 스트림까지 전진하면 첫 행에서 이미 다음 행의 문자열을 잘못 읽게 된다.

다음 장: [인코딩, 압축과 선택적 읽기](04_encoding_and_selective_reads.md)
