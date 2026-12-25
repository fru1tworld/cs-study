# VRL (Vector Remap Language)

## VRL (Vector Remap Language) 완벽 가이드

<a id="개요"></a>
### 개요

VRL(Vector Remap Language)은 로그, 메트릭, 트레이스 같은 관측성(Observability) 데이터를 안전하고 효율적으로 변환하기 위한 표현식 지향(expression-oriented) 언어다. 원래 Vector에서 사용하기 위해 만들었지만, 다양한 컨텍스트에서 재사용할 수 있도록 범용적으로 설계했다.

#### VRL을 사용하는 이유

- 안전성: 컴파일 타임에 오류 감지 → 런타임 오류 방지
- 성능: Rust 네이티브 코드로 컴파일 → 빠른 실행 속도
- 간결함: 관측성 데이터 처리에 맞춘 간단한 문법
- 타입 안전성: 컴파일 타임에 타입 검사 수행

#### VRL의 디자인 원칙

VRL은 `.`으로 경로를 참조하는 jq에서 영감을 받아 시작했고, 여러 줄로 변환 과정을 작성하는 언어로 발전했다. 자유 형식(free-form) 언어이므로 공백은 토큰을 구분하는 데 쓰이며, 들여쓰기 자체가 의미를 갖지는 않는다.

<a id="vrl의-특징"></a>

### VRL의 특징

#### 1. Fail Safety (실패 안전성)

VRL은 실패 안전성(fail safety)을 갖춘 언어다. 잠재적 오류를 모두 처리해야 프로그램을 컴파일할 수 있으므로, 아래처럼 파싱에 실패할 때의 동작도 지정해야 한다.

```vrl
# 잘못된 예시 - 컴파일 오류 발생
.parsed = parse_json(.message)

# 올바른 예시 - 오류 처리 필수
.parsed = parse_json!(.message)
# 또는
.parsed = parse_json(.message) ?? {}
```

#### 2. 네이티브 성능

- VRL 프로그램은 Rust 네이티브 코드로 컴파일되어 실행됨
  - 런타임 없음: 가비지 컬렉션(GC) 일시 중지나 메모리 누적 없음
  - FFI 비용 없음: 이벤트마다 외부 함수 인터페이스 변환 비용 없음
  - Rust에 가까운 성능

#### 3. 타입 안전성

- VRL은 컴파일 타임에 타입 검사 수행 → 타입 불일치로 인한 런타임 오류 사전 방지

```vrl
# parse_syslog는 문자열만 받을 수 있음
# 정수를 전달하면 컴파일 오류 발생
.parsed = parse_syslog(.message)  # .message가 문자열이 아니면 오류
```

<a id="기본-문법"></a>

### 기본 문법

#### 프로그램 구조

VRL 프로그램은 값을 반환하는 표현식들로 구성된다. 다음 예제처럼 각 표현식에서 이벤트 필드에 값을 할당해 변환을 이어 간다.

```vrl
# 기본 할당
.field = "value"

# 여러 표현식
.timestamp = now()
.level = "info"
.processed = true
```

#### 주석

```vrl
# 한 줄 주석
.field = "value"  # 라인 끝 주석

# 여러 줄 주석은
# 각 줄마다 # 를 붙임
```

#### 세미콜론

- 표현식은 세미콜론 또는 줄바꿈으로 구분 가능

```vrl
# 세미콜론 사용
.field1 = "value1"; .field2 = "value2"

# 줄바꿈 사용
.field1 = "value1"
.field2 = "value2"
```

<a id="데이터-타입과-리터럴"></a>

### 데이터 타입과 리터럴

- VRL의 리터럴은 다른 언어와 마찬가지로 코드에 그대로 적는 고정 값

#### Boolean (불리언)

- `true` 또는 `false`만 가질 수 있는 이진 값

```vrl
.is_active = true
.is_deleted = false
```

#### Integer (정수)

- 64비트 부호 있는 정수

```vrl
.count = 42
.negative = -100
.hex = 0x2A      # 16진수
.octal = 0o52    # 8진수
.binary = 0b101010  # 2진수
```

#### Float (부동소수점)

- 64비트 부동소수점 숫자

```vrl
.price = 19.99
.scientific = 1.5e10
.negative_exp = 2.5e-3
```

#### String (문자열)

- UTF-8 인코딩된 문자열

```vrl
.message = "Hello, World!"
.escaped = "Line1\nLine2\tTabbed"
.raw = s'원시 문자열: \n은 이스케이프되지 않음'

# 문자열 보간 (템플릿 문자열) - 변수만 지원, 경로 직접 사용 불가
name = .name
.greeting = "Hello, {{name}}!"
```

- 이스케이프 시퀀스

  - `\\`: 백슬래시
  - `\n`: 줄바꿈
  - `\r`: 캐리지 리턴
  - `\t`: 탭
  - `\"`: 큰따옴표
  - `\0`: 널 문자

#### Null

- 값이 없음을 나타냄

```vrl
.optional_field = null
```

#### Array (배열)

- 연속적인 값의 집합
  - 배열 인덱스는 0부터 시작

```vrl
.tags = ["error", "critical", "production"]
.mixed = [1, "two", true, null]
.nested = [[1, 2], [3, 4]]

# 배열 접근
.first = .tags[0]       # "error"
.last = .tags[-1]       # "production"
```

#### Object (객체)

객체는 키-값 쌍의 집합이다. 올바른 형식의 JSON 문서는 유효한 VRL 객체로 사용할 수 있다.

```vrl
.user = {
    "name": "John",
    "age": 30,
    "active": true
}

# 객체 필드 접근
.username = .user.name
```

객체 필드는 키를 기준으로 알파벳 오름차순으로 정렬되므로, JSON으로 인코딩한 결과에서도 키가 알파벳순으로 출력된다.

#### Timestamp (타임스탬프)

- RFC 3339 형식의 나노초 정밀도 타임스탬프
  - `t` 시길(sigil) 사용

```vrl
.created_at = t'2021-02-11T10:32:50.553955473Z'
.local_time = t'2021-02-11T10:32:50+09:00'
```

#### Regular Expression (정규 표현식)

- 문자열 매칭 및 파싱에 사용되는 정규 표현식
  - `r` 시길 사용

```vrl
.pattern = r'^\d{4}-\d{2}-\d{2}$'
.ip_pattern = r'\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}'

# 플래그 사용
.case_insensitive = r'(?i)error'     # 대소문자 무시
.multiline = r'(?m)^start'           # 멀티라인 모드
.extended = r'(?x) \d+ \s+ \w+'      # 확장 모드 (공백 무시)
```

- 정규 표현식 플래그

  - `i`: 대소문자 무시
  - `m`: 멀티라인 모드 (`^`, `$`가 각 줄의 시작/끝에 매칭)
  - `x`: 확장 모드 (공백 무시, 주석 허용)

  - 플래그는 조합 가능: `r'(?ixm)pattern'`

<a id="변수와-경로"></a>

### 변수와 경로

#### 변수

- 변수 이름은 문자로 시작, 문자와 숫자로 구성

```vrl
# 변수 선언 및 할당
message = "Hello"
count = 42
is_valid = true

# 변수 사용
.output = message
.total = count + 10
```

#### 경로 (Paths)

- 경로 표현식은 점(.)으로 구분된 세그먼트의 연속으로, 객체 내 값의 위치를 나타냄

- 이벤트 경로

  - 맨 앞의 `.`는 현재 이벤트를 가리킴

  ```vrl
  # 현재 이벤트 전체
  .

  # 이벤트의 필드
  .message
  .user.name
  .tags[0]

  # 중첩 필드
  .request.headers."Content-Type"
  ```

- 메타데이터 경로

  - 맨 앞의 `%`는 이벤트 메타데이터를 가리킴

  ```vrl
  # 메타데이터 접근
  %metadata.source_type
  %metadata.host
  ```

- 동적 경로

  - 변수를 사용한 동적 경로 접근:

  ```vrl
  field_name = "status"
  .result = get(.event, [field_name]) ?? "unknown"
  ```

- 경로 예시

  ```vrl
  # 기본 경로
  .message                    # 최상위 필드
  .user.email                 # 중첩 필드
  .items[0]                   # 배열 첫 번째 요소
  .items[-1]                  # 배열 마지막 요소
  .items[0].name              # 배열 요소의 필드

  # 특수 문자가 포함된 필드명
  ."field-name"               # 하이픈 포함
  ."field.name"               # 점 포함
  ."Content-Type"             # 대시 포함
  ```

<a id="연산자"></a>

### 연산자

#### 산술 연산자

- 숫자뿐만 아니라 문자열 등 다른 타입에도 적용 가능

- `+`: 덧셈 / 문자열 연결 (예: `1 + 2`, `"a" + "b"`)
- `-`: 뺄셈 (예: `5 - 3`)
- `*`: 곱셈 (예: `4 * 3`)
- `/`: 나눗셈 (예: `10 / 2`)
- 나머지는 연산자 대신 `mod` 함수로 계산 (예: `mod(10, 3)`)

```vrl
# 숫자 연산
.sum = 10 + 5          # 15
.diff = 10 - 3         # 7
.product = 4 * 3       # 12
.quotient = 10 / 3     # 3.333...
.remainder = mod(10, 3)  # 1

# 문자열 연결
.full_name = .first_name + " " + .last_name
```

#### 비교 연산자

- 두 표현식을 비교해 불리언 값 생성

- `==`: 같음 (예: `.status == 200`)
- `!=`: 같지 않음 (예: `.status != 404`)
- `<`: 작음 (예: `.count < 100`)
- `<=`: 작거나 같음 (예: `.count <= 100`)
- `>`: 큼 (예: `.count > 0`)
- `>=`: 크거나 같음 (예: `.count >= 1`)

```vrl
.is_success = .status == 200
.is_error = .status >= 400
.is_empty = .count == 0
```

- 참고: 정규 표현식 매칭에는 `match` 함수 사용

#### 논리 연산자

- 두 표현식을 논리 연산으로 결합, 단락 평가(short-circuit) 수행

- `&&`: 논리 AND (예: `.a && .b`)
- `||`: 논리 OR (예: `.a || .b`)
- `!`: 논리 NOT (예: `!.flag`)

```vrl
# AND 연산
.is_valid = .status == 200 && .body != null

# OR 연산
.should_alert = .level == "error" || .level == "critical"

# NOT 연산
.is_inactive = !.is_active
```

#### 병합 연산자 (Coalesce)

- 오류가 나지 않은 첫 번째 표현식의 값을 반환하며, null은 `||`로 처리

- `??`: 오류 병합 (예: `parse_json(.msg) ?? {}`)
- `||`: 왼쪽 값이 null이나 false일 때 오른쪽 값 사용 (예: `.value || "default"`)

```vrl
# null 처리
.name = .username || .email || "anonymous"

# 오류 처리
.data = parse_json(.message) ?? {}
```

#### 할당 연산자

- `=`: 할당 (예: `.field = "value"`)
- `|=`: 병합 할당 (예: `. |= parse_json!(.msg)`)

```vrl
# 기본 할당
.status = "active"

# 병합 할당 (객체 병합)
. |= parse_json!(.message)
. |= {"new_field": "value"}
```

<a id="표현식"></a>

### 표현식

앞에서 본 필드 할당뿐 아니라 블록과 조건문도 표현식이다. 각 표현식이 반환하는 값을 다른 할당이나 연산에 사용할 수 있다.

#### 할당 표현식

- 오른쪽 표현식의 결과값을 왼쪽 대상(경로 또는 변수)에 할당

```vrl
# 변수 할당
message = "Hello"

# 경로 할당
.status = 200
.user.name = "John"
.tags[0] = "important"

# 다중 할당
.a = .b = .c = "same value"
```

#### 블록 표현식

- 중괄호 내의 하나 이상의 표현식 시퀀스
  - 블록은 비어 있을 수 없음(빈 블록 `{}`는 빈 객체로 처리됨).

```vrl
result = {
    temp = .value * 2
    temp + 10
}

# 조건부 블록
if .condition {
    .a = 1
    .b = 2
}
```

#### 조건문 (If 표현식)

- 불리언 표현식의 결과에 따라 두 분기 중 하나를 실행

```vrl
# 기본 if 문
if .status >= 400 {
    .level = "error"
}

# if-else 문
if .status >= 500 {
    .level = "critical"
} else if .status >= 400 {
    .level = "error"
} else {
    .level = "info"
}

# 표현식으로서의 if (값 반환)
.level = if .status >= 400 { "error" } else { "info" }
```

#### 중단 표현식 (Abort)

- VRL 프로그램을 종료 → 이벤트에 가한 모든 변경을 되돌림

```vrl
# 조건부 중단
if .should_drop {
    abort
}

# 유효성 검사 실패 시 중단
if !exists(.required_field) {
    abort
}
```

#### 함수 호출 표현식

- 내장 VRL 함수를 호출

```vrl
# 기본 함수 호출
.timestamp = now()
.upper = upcase(.message)

# 명명된 인자 사용
.parsed = parse_timestamp(.time, format: "%Y-%m-%d %H:%M:%S")

# 오류 처리와 함께 (!를 사용하여 실패 시 중단)
. = parse_json!(.message)
```

#### 인덱스 표현식

- 배열의 요소를 참조
  - VRL의 배열 인덱스는 0부터 시작

```vrl
.first = .items[0]
.second = .items[1]
.last = .items[-1]        # 마지막 요소
.second_last = .items[-2] # 뒤에서 두 번째
```

<a id="함수"></a>

### 함수

- VRL은 관측성 데이터 처리에 특화된 내장 함수를 목적별로 나누어 제공함

#### 파싱 함수 (Parsing Functions)

- 다양한 형식의 데이터를 구조화된 형태로 파싱함

- parse_json

  - JSON 문자열을 VRL 값으로 파싱함

  ```vrl
  # 기본 사용법
  .data = parse_json!(.message)

  # 오류 처리와 함께
  .data = parse_json(.message) ?? {}

  # 이벤트에 병합
  . = parse_json!(.message)
  ```

- parse_syslog

  - Syslog 메시지를 구조화된 데이터로 파싱함 (RFC 5424, RFC 3164 지원).

  ```vrl
  # Syslog 파싱
  . = parse_syslog!(.message)

  # 결과 필드: appname, facility, hostname, message, msgid,
  #           procid, severity, timestamp, version
  ```

- parse_regex

  - 정규 표현식을 사용하여 문자열에서 데이터를 추출함

  ```vrl
  # 정규 표현식으로 파싱
  .parsed = parse_regex!(.message, r'^(?P<ip>\d+\.\d+\.\d+\.\d+) - (?P<user>\S+)')

  # 결과 접근
  .client_ip = .parsed.ip
  .username = .parsed.user
  ```

- parse_apache_log

  - Apache 로그를 파싱함

  ```vrl
  # Common 형식
  .log = parse_apache_log!(.message, format: "common")

  # Combined 형식
  .log = parse_apache_log!(.message, format: "combined")
  ```

- parse_nginx_log

  - Nginx 로그를 파싱함

  ```vrl
  # Combined 형식
  .log = parse_nginx_log!(.message, format: "combined")

  # Error 형식
  .log = parse_nginx_log!(.message, format: "error")
  ```

- parse_key_value

  - 키-값 쌍을 파싱함

  ```vrl
  # 기본 사용법 (key=value 형식)
  .data = parse_key_value!(.message)

  # 커스텀 구분자
  .data = parse_key_value!(.message, key_value_delimiter: ":", field_delimiter: ",")
  ```

- parse_csv

  - CSV 형식의 행을 파싱함

  ```vrl
  # 기본 CSV 파싱
  .fields = parse_csv!(.message)

  # 커스텀 구분자
  .fields = parse_csv!(.message, delimiter: ";")
  ```

- parse_timestamp

  - 문자열을 타임스탬프로 파싱함

  ```vrl
  # 형식 지정
  .timestamp = parse_timestamp!(.time_str, format: "%Y-%m-%d %H:%M:%S")

  # ISO 8601 형식
  .timestamp = parse_timestamp!(.time_str, format: "%+")
  ```

- parse_duration

  - 기간 문자열을 초 단위로 파싱함

  ```vrl
  # 기간 파싱
  .seconds = parse_duration!(.duration, "s")

  # 예: "5m" -> 300, "1h30m" -> 5400
  ```

- parse_url

  - URL을 구성 요소로 파싱함

  ```vrl
  .url = parse_url!("https://example.com:8080/path?query=1#fragment")

  # 결과: {
  #   "scheme": "https",
  #   "host": "example.com",
  #   "port": 8080,
  #   "path": "/path",
  #   "query": {"query": "1"},
  #   "fragment": "fragment"
  # }
  ```

- parse_xml

  - XML 문서를 VRL 값으로 파싱함

  ```vrl
  .data = parse_xml!(.xml_content)
  ```

- parse_grok

  - Grok 패턴을 사용하여 파싱함

  ```vrl
  .parsed = parse_grok!(.message, "%{IP:client} %{WORD:method} %{URIPATHPARAM:request}")
  ```

#### 인코딩 함수 (Encoding Functions)

- VRL 값을 다양한 형식으로 인코딩함

- encode_json

  - VRL 값을 JSON 문자열로 인코딩함

  ```vrl
  .json_string = encode_json(.)
  .pretty_json = encode_json(., pretty: true)
  ```

- encode_base64

  - 문자열을 Base64로 인코딩함

  ```vrl
  .encoded = encode_base64(.data)
  .decoded = decode_base64!(.encoded)
  ```

- encode_gzip / decode_gzip

  - Gzip 압축/해제를 수행함

  ```vrl
  .compressed = encode_gzip(.data)
  .decompressed = decode_gzip!(.compressed)
  ```

- encode_zlib / decode_zlib

  - Zlib 압축/해제를 수행함

  ```vrl
  .compressed = encode_zlib(.data)
  .decompressed = decode_zlib!(.compressed)
  ```

#### 문자열 함수 (String Functions)

- upcase / downcase

  - 대소문자 변환을 수행함

  ```vrl
  .upper = upcase(.message)      # 대문자로
  .lower = downcase(.message)    # 소문자로
  ```

- contains

  - 문자열에 하위 문자열이 포함되어 있는지 확인함

  ```vrl
  if contains(.message, "error") {
      .level = "error"
  }

  # 대소문자 무시
  if contains(.message, "ERROR", case_sensitive: false) {
      .level = "error"
  }
  ```

- starts_with / ends_with

  - 문자열의 시작/끝을 확인함

  ```vrl
  if starts_with(.path, "/api/") {
      .type = "api"
  }

  if ends_with(.file, ".log") {
      .is_log = true
  }
  ```

- replace

  - 문자열 치환을 수행함

  ```vrl
  # 첫 번째 일치 항목 치환
  .sanitized = replace(.message, "password", "[REDACTED]", count: 1)

  # 모든 일치 항목 치환 (count를 생략해도 기본값 -1이 적용됨)
  .sanitized = replace(.message, r'\d{4}-\d{4}-\d{4}-\d{4}', "[CARD]", count: -1)
  ```

- split

  - 문자열을 구분자로 분할함

  ```vrl
  .parts = split(.path, "/")
  .words = split(.sentence, " ", limit: 3)
  ```

- join

  - 배열을 문자열로 결합함

  ```vrl
  .path = join(.segments, "/")
  .csv = join(.values, ",")
  ```

- strip_whitespace

  - 앞뒤 공백을 제거함

  ```vrl
  .trimmed = strip_whitespace(.input)
  ```

- slice

  - 문자열의 일부를 추출함

  ```vrl
  .first_10 = slice!(.message, 0, 10)
  .last_5 = slice!(.message, -5)
  ```

- length

  - 문자열(또는 배열/객체)의 길이를 반환함

  ```vrl
  .msg_length = length(.message)
  .item_count = length(.items)
  ```

- match

  - 정규 표현식 매칭을 수행함

  ```vrl
  if match(.message, r'error|fail|exception') {
      .level = "error"
  }
  ```

- find

  - 문자열에서 패턴의 위치를 찾음

  ```vrl
  .position = find(.message, "error") ?? -1
  ```

#### 타입 변환 함수 (Type Functions)

- to_string

  - 값을 문자열로 변환함

  ```vrl
  .status_str = to_string(.status)
  ```

- to_int

  - 값을 정수로 변환함

  ```vrl
  .count = to_int!(.count_str)
  ```

- to_float

  - 값을 부동소수점으로 변환함

  ```vrl
  .price = to_float!(.price_str)
  ```

- to_bool

  - 값을 불리언으로 변환함

  ```vrl
  .flag = to_bool!(.flag_str)
  ```

- to_timestamp

  - 값을 타임스탬프로 변환함

  ```vrl
  .time = to_timestamp!(.time_value)
  ```

- to_regex

  - 문자열을 정규 표현식으로 변환함

  ```vrl
  pattern_str = "error|warning"
  .pattern = to_regex!(pattern_str)
  ```

#### 배열 함수 (Array Functions)

- push

  - 배열 끝에 요소를 추가함

  ```vrl
  .tags = push(.tags, "new_tag")
  ```

- append

  - 두 배열을 연결함

  ```vrl
  .all_tags = append(.tags1, .tags2)
  ```

- flatten

  - 중첩 배열을 평탄화함

  ```vrl
  .flat = flatten([[1, 2], [3, 4]])  # [1, 2, 3, 4]
  ```

- unique

  - 배열에서 중복을 제거함 (첫 번째 발생 유지).

  ```vrl
  .unique_tags = unique(.tags)
  ```

- filter

  - 조건에 맞는 요소만 필터링함

  ```vrl
  .errors = filter(.logs) -> |_index, value| {
      value.level == "error"
  }
  ```

- map_values

  - 배열 또는 객체의 각 값을 변환함

  ```vrl
  .doubled = map_values(.numbers) -> |value| {
      value * 2
  }
  ```

- reduce

  - 배열을 단일 값으로 축소함

  ```vrl
  .sum = reduce(.numbers, 0) -> |acc, _index, value| {
      acc + value
  }
  ```

- zip

  - 여러 배열을 병렬로 순회하여 새 배열을 생성함

  ```vrl
  .pairs = zip([1, 2, 3], ["a", "b", "c"])
  # 결과: [[1, "a"], [2, "b"], [3, "c"]]
  ```

#### 객체 함수 (Object Functions)

- keys

  - 객체의 모든 키를 배열로 반환함

  ```vrl
  .field_names = keys(.)
  ```

- values

  - 객체의 모든 값을 배열로 반환함

  ```vrl
  .field_values = values(.)
  ```

- merge

  - 두 객체를 병합함

  ```vrl
  .combined = merge(.defaults, .overrides)

  # 깊은 병합
  .combined = merge(.defaults, .overrides, deep: true)
  ```

- del

  - 필드를 삭제하고 삭제된 값을 반환함

  ```vrl
  deleted_value = del(.sensitive_field)
  del(.password)
  del(.user.ssn)
  ```

- exists

  - 경로가 존재하는지 확인함 (null 값과 누락된 경로를 구분).

  ```vrl
  if exists(.optional_field) {
      .has_optional = true
  }
  ```

- get

  - 동적으로 경로의 값을 가져옴

  ```vrl
  field_name = "status"
  .value = get(., [field_name]) ?? "unknown"
  ```

- set

  - 동적으로 경로에 값을 설정함

  ```vrl
  field_name = "new_field"
  . = set!(., [field_name], "value")
  ```

#### 시간 함수 (Time Functions)

- now

  - 현재 타임스탬프를 반환함

  ```vrl
  .processed_at = now()
  ```

- format_timestamp

  - 타임스탬프를 문자열로 형식화함

  ```vrl
  .time_str = format_timestamp!(.timestamp, format: "%Y-%m-%d %H:%M:%S")
  .iso = format_timestamp!(.timestamp, format: "%+")
  ```

- from_unix_timestamp

  - Unix 타임스탬프를 VRL 타임스탬프로 변환함

  ```vrl
  # 초 단위 (기본값)
  .time = from_unix_timestamp!(.unix_time)

  # 밀리초 단위
  .time = from_unix_timestamp!(.unix_time_ms, unit: "milliseconds")

  # 나노초 단위
  .time = from_unix_timestamp!(.unix_time_ns, unit: "nanoseconds")

  # 마이크로초 단위
  .time = from_unix_timestamp!(.unix_time_us, unit: "microseconds")
  ```

- to_unix_timestamp

  - VRL 타임스탬프를 Unix 타임스탬프로 변환함

  ```vrl
  .unix_time = to_unix_timestamp(.timestamp)
  .unix_time_ms = to_unix_timestamp(.timestamp, unit: "milliseconds")
  ```

#### IP 함수 (IP Functions)

- ip_aton

  - IP 주소를 정수로 변환함

  ```vrl
  .ip_int = ip_aton!(.ip_address)
  ```

- ip_ntoa

  - 정수를 IP 주소로 변환함

  ```vrl
  .ip_address = ip_ntoa!(.ip_int)
  ```

- ip_cidr_contains

  - IP 주소가 CIDR 범위에 포함되는지 확인함

  ```vrl
  if ip_cidr_contains!("10.0.0.0/8", .client_ip) {
      .is_internal = true
  }
  ```

- ip_to_ipv6

  - IPv4 주소를 IPv6 형식으로 변환함

  ```vrl
  .ipv6 = ip_to_ipv6!(.ipv4_address)
  ```

#### 해시 함수 (Hash Functions)

- md5

  - MD5 해시를 계산함

  ```vrl
  .hash = md5(.data)
  ```

- sha1

  - SHA-1 해시를 계산함

  ```vrl
  .hash = sha1(.data)
  ```

- sha2

  - SHA-2 해시를 계산함

  ```vrl
  .hash = sha2(.data)                    # SHA-512/256 (기본값)
  .hash = sha2(.data, variant: "SHA-512")
  ```

- sha3

  - SHA-3 해시를 계산함

  ```vrl
  .hash = sha3(.data)
  ```

#### 암호화 함수 (Cryptography Functions)

- hmac

  - HMAC을 계산함

  ```vrl
  .hmac = hmac(.data, key: "secret_key", algorithm: "SHA-256")
  ```

#### 기타 유용한 함수

- uuid_v4

  - 무작위 UUID v4를 생성함

  ```vrl
  .id = uuid_v4()
  ```

- random_bytes

  - 무작위 바이트를 생성함

  ```vrl
  .token = encode_base64(random_bytes(32))
  ```

- assert

  - 조건이 참인지 확인하고, 거짓이면 오류를 발생시킴

  ```vrl
  assert!(.status >= 100 && .status < 600, message: "Invalid HTTP status")
  ```

- log

  - 디버깅을 위해 메시지를 로깅함

  ```vrl
  log("Processing event: " + to_string(.event_id), level: "debug")
  ```

- type_def

  - 값의 타입을 문자열로 반환함

  ```vrl
  .type = type_def(.value)  # "string", "integer", "boolean", etc.
  ```

- compact

  - null 값을 제거함

  ```vrl
  .cleaned = compact(.)
  .cleaned_array = compact(.array)
  ```

- shannon_entropy

  - 문자열의 섀넌 엔트로피를 계산함

  ```vrl
  .entropy = shannon_entropy(.password)
  ```

<a id="에러-처리"></a>

### 에러 처리

- VRL은 실패 안전(fail-safe) 언어로, 잠재적 오류를 하나라도 처리하지 않으면 컴파일되지 않음

#### 오류의 종류

- 컴파일 타임 오류

  - 컴파일 시점에 발생하는 오류임:

  - 1\. 유효하지 않은 토큰: VRL 파서가 인식하지 못하는 문자
  - 2\. 유효하지 않은 인자: 함수에 잘못된 인자 전달
  - 3\. 정적 표현식 필요: 동적 표현식 대신 정적 표현식 필요
  - 4\. 유효하지 않은 타임스탬프: RFC 3339 형식에 맞지 않는 타임스탬프
  - 5\. 유효하지 않은 정규 표현식: 잘못된 정규 표현식 문법
  - 6\. 타입 불일치: 예상 타입과 실제 타입의 불일치

  ```vrl
  # 컴파일 오류 예시
  .result = "10" + 5  # 오류: 문자열과 정수를 더할 수 없음
  ```

- 런타임 오류

  - 실행 시점에 발생할 수 있는 오류임:

  - 1\. 0으로 나누기: 정수 또는 부동소수점을 0으로 나누기
  - 2\. 파싱 실패: 잘못된 형식의 데이터 파싱
  - 3\. 타입 변환 실패: 호환되지 않는 타입으로 변환

  ```vrl
  # 런타임 오류 가능성
  .result = .a / .b  # .b가 0이면 오류
  ```

#### 오류 처리 방법

- 1. ! 연산자 (Abort on Error)

  - 오류 발생 시 프로그램을 중단함

  ```vrl
  # 파싱 실패 시 프로그램 중단
  . = parse_json!(.message)

  # 타입 변환 실패 시 중단
  .count = to_int!(.count_str)
  ```

- 2. ?? 연산자 (Coalesce / Default Value)

  - 오류 발생 시 기본값을 사용함

  ```vrl
  # 파싱 실패 시 빈 객체 사용
  .data = parse_json(.message) ?? {}

  # null이면 || 연산자로 기본값 사용
  .name = .username || "anonymous"

  # 체인으로 여러 대안 제공
  .value = parse_json(.message) ?? parse_syslog(.message) ?? {}
  ```

- 3. 결과 변수 할당

  - 오류를 변수에 캡처하여 처리함

  ```vrl
  result, err = parse_json(.message)

  if err != null {
      log("Parse error: " + to_string(err), level: "error")
      .parse_failed = true
  } else {
      . = result
  }
  ```

#### Fallible vs Infallible 함수

- Fallible 함수

  - 런타임에 실패할 수 있는 함수로, 오류 처리가 필수임

  ```vrl
  # fallible 함수들
  parse_json(.msg)      # 유효하지 않은 JSON
  parse_syslog(.msg)    # 유효하지 않은 Syslog
  to_int(.str)          # 숫자가 아닌 문자열
  ```

- Infallible 함수

  - 올바른 인자가 주어지면 실패하지 않는 함수임

  ```vrl
  # infallible 함수들 (인자 타입이 보장된 경우)
  upcase("hello")       # 항상 성공
  now()                 # 항상 성공
  length([1, 2, 3])     # 항상 성공
  ```

  - 참고: 함수 자체가 infallible이더라도 전달된 인자가 런타임에 실패할 가능성이 있으면 전체 표현식은 fallible로 간주됨

#### 오류 메시지 예시

- 다음 예시처럼 오류가 난 위치와 해결 방법, 참고 문서 링크를 함께 표시함:

```
error[E110]: invalid argument type
  ┌─ :1:21
  │
1 │ parse_syslog(42)
  │              ^^
  │              │
  │              this expression resolves to type integer
  │              but the parameter requires type string
  │
  = try: coercing to a string using the `to_string` function
  = see: https://vector.dev/docs/reference/vrl/errors/#E110
```

<a id="remap-transform-설정"></a>

### Remap Transform 설정

작성한 VRL 프로그램은 주로 Vector의 `remap` transform에 넣어 실행한다. 프로그램 본문은 `source`에 직접 쓰거나 외부 파일로 분리할 수 있다.

#### 기본 설정

```toml
[transforms.parse_logs]
type = "remap"
inputs = ["source"]
source = '''
. = parse_json!(.message)
.timestamp = now()
.processed = true
'''
```

#### 주요 설정 옵션

- source

  - VRL 프로그램을 지정함

  ```toml
  source = '''
  .level = downcase!(.level)
  .timestamp = parse_timestamp!(.time, format: "%Y-%m-%d %H:%M:%S")
  '''
  ```

- file

  - 외부 VRL 파일을 사용함

  ```toml
  file = "/etc/vector/transforms/parse.vrl"
  ```

- drop_on_error

  - VRL 프로그램에서 오류 발생 시 이벤트를 드롭할지 결정함

  ```toml
  drop_on_error = true  # 오류 시 이벤트 드롭 (기본값: false)
  ```

  - `false` (기본값): 오류 발생 시 수정되지 않은 원본 이벤트가 다운스트림으로 전송
  - `true`: 오류 발생 시 이벤트 드롭

- drop_on_abort

  - `abort` 표현식 실행 시 이벤트를 드롭할지 결정함

  ```toml
  drop_on_abort = true  # abort 시 이벤트 드롭 (기본값: true)
  ```

- reroute_dropped

  - 드롭된 이벤트를 별도 출력으로 라우팅함

  ```toml
  reroute_dropped = true
  ```

  - 이 옵션을 활성화하면 드롭된 이벤트가 `<transform_name>.dropped` 출력으로 전송됨

#### 완전한 설정 예시

```toml
[sources.logs]
type = "file"
include = ["/var/log/*.log"]

[transforms.parse_and_enrich]
type = "remap"
inputs = ["logs"]
drop_on_error = true
drop_on_abort = true
reroute_dropped = true
source = '''
# JSON 파싱
. = parse_json!(.message)

# 타임스탬프 처리
.timestamp = parse_timestamp(.time, format: "%Y-%m-%d %H:%M:%S") ?? now()

# 레벨 정규화
.level = downcase(.level) ?? "info"

# 민감 정보 삭제
del(.password)
del(.token)

# 필터링
if .level == "debug" && !exists(.force_log) {
    abort
}
'''

[transforms.handle_dropped]
type = "remap"
inputs = ["parse_and_enrich.dropped"]
source = '''
.error_type = "parse_failure"
.original_message = .message
'''

[sinks.main_output]
type = "console"
inputs = ["parse_and_enrich"]
encoding.codec = "json"

[sinks.error_output]
type = "file"
inputs = ["handle_dropped"]
path = "/var/log/vector/errors.log"
encoding.codec = "json"
```

<a id="실전-예제"></a>

### 실전 예제

#### 예제 1: Syslog 파싱

```vrl
# Syslog 메시지 파싱
. = parse_syslog!(.message)

# 결과 예시:
# {
#   "appname": "myapp",
#   "facility": "local0",
#   "hostname": "server1",
#   "message": "Connection established",
#   "msgid": "12345",
#   "procid": 1234,
#   "severity": "info",
#   "timestamp": "2021-02-11T10:32:50Z",
#   "version": 1
# }
```

#### 예제 2: Apache 로그 파싱

```vrl
# Apache Common Log 형식 파싱
log = parse_apache_log!(.message, format: "common")

# 상태 코드 기반 필터링
if to_int!(log.status) >= 400 {
    .level = "error"
} else {
    .level = "info"
}

# 필드 추출
.client_ip = log.host
.method = log.method
.path = log.path
.status = to_int!(log.status)
.bytes = to_int(log.size) ?? 0
```

#### 예제 3: Nginx 로그 파싱

```vrl
# Nginx Combined 형식 파싱
. = parse_nginx_log!(.message, format: "combined")

# 또는 커스텀 정규 표현식 사용
. |= parse_regex!(
    .message,
    r'^(?P<ip>\d+\.\d+\.\d+\.\d+) - (?P<date>\d+\-\d+\-\d+)T(?P<time>\d+:\d+:\d+).+?"(?P<url>.+?)" (?P<status>\d+) (?P<size>\d+) "(?P<agent>.+?)"$'
)
```

#### 예제 4: JSON 로그 변환

```vrl
# JSON 파싱
. = parse_json!(.message)

# 새 필드 추가
.new_field = "new value"

# 타입 변환
.status = to_int!(.status)
.duration = parse_duration!(.duration, "s")

# 타임스탬프 처리
.time = from_unix_timestamp!(.time)
.time = format_timestamp!(.time, format: "%+")
```

#### 예제 5: 민감 정보 마스킹

```vrl
# 이메일 마스킹
.email = replace(.email, r'(\w{2})\w*(@\w+\.\w+)', "$1*$2")

# 카드 번호 마스킹
.card = replace(.card, r'\d{4}-\d{4}-\d{4}-(\d{4})', "---$1")

# 전화번호 마스킹
.phone = replace(.phone, r'(\d{3})\d{4}(\d{4})', "$1--$2")

# 민감 필드 삭제
del(.password)
del(.ssn)
del(.secret_key)
```

#### 예제 6: 조건부 처리

```vrl
# 로그 레벨에 따른 처리
if .level == "error" || .level == "fatal" {
    .priority = "high"
    .alert = true
} else if .level == "warning" {
    .priority = "medium"
} else {
    .priority = "low"
}

# 필드 존재 여부 확인
if exists(.user_id) {
    .authenticated = true
} else {
    .authenticated = false
    .user_id = "anonymous"
}

# 조건부 드롭
if .level == "debug" {
    abort
}
```

#### 예제 7: 데이터 보강

```vrl
# 타임스탬프 추가
.processed_at = now()
.process_id = uuid_v4()

# 환경 정보 추가
.environment = "production"
.service = "api-gateway"
.version = "1.2.3"

# IP 기반 처리
if ip_cidr_contains!("10.0.0.0/8", .client_ip) {
    .network = "internal"
} else if ip_cidr_contains!("192.168.0.0/16", .client_ip) {
    .network = "private"
} else {
    .network = "external"
}

# 객체 병합
.metadata = merge(object(.metadata) ?? {}, {
    "source": "vector",
    "processed": true
})
```

#### 예제 8: 배열 처리

```vrl
# 태그 정규화
.tags = map_values(.tags) -> |tag| {
    downcase(tag)
}

# 중복 제거
.tags = unique(.tags)

# 특정 태그 필터링
.error_tags = filter(.tags) -> |_index, tag| {
    starts_with(tag, "error-")
}

# 태그 문자열 생성
.tag_string = join(.tags, ",")
```

#### 예제 9: 숫자 계산

```vrl
# 응답 시간 계산 (밀리초를 초로)
.response_time_sec = .response_time_ms / 1000.0

# 백분율 계산
.success_rate = (.success_count / .total_count) * 100

# 반올림
.rounded_rate = round(.success_rate, precision: 2)

# 범위 확인
if .response_time_sec > 5.0 {
    .slow_request = true
}
```

#### 예제 10: 복잡한 로그 파싱

```vrl
# 여러 형식 시도
parsed, err = parse_json(.message)

if err == null {
    . = parsed
} else {
    parsed, err = parse_syslog(.message)
    if err == null {
        . = parsed
    } else {
        # 키-값 형식 시도
        parsed, err = parse_key_value(.message)
        if err == null {
            . = parsed
        } else {
            # 원본 유지, 파싱 실패 표시
            .parse_failed = true
            .raw_message = .message
        }
    }
}

# 공통 필드 정규화
.timestamp = .timestamp || .time || .ts || now()
.level = downcase(.level || .severity || .log_level || "info") ?? "info"
```

<a id="vrl-실행-및-테스트"></a>

### VRL 실행 및 테스트

#### REPL (대화형 모드)

짧은 표현식의 결과를 확인하려면 Vector의 REPL을 사용한다. Vector가 설치된 환경에서 `vector vrl`을 실행하면 표현식을 입력하고 반환값을 바로 볼 수 있다.

```bash
# REPL 시작
vector vrl

# 예시 세션
$ vector vrl
> .message = "Hello, World!"
"Hello, World!"
> upcase(.message)
"HELLO, WORLD!"
```

#### 파일 기반 실행

```bash
# VRL 프로그램 파일 실행
vector vrl --input input.json --program program.vrl --print-object
```

- input.json:

```json
{"message": "test message", "level": "INFO"}
```

- program.vrl:

```vrl
.level = downcase!(.level)
.timestamp = now()
```

#### VRL Playground

- 온라인에서 VRL을 테스트할 수 있는 플레이그라운드도 제공됨

- URL: https://playground.vrl.dev/

#### 단위 테스트

- Vector 설정 파일에서 VRL 프로그램에 대한 단위 테스트를 작성할 수 있음

```toml
[[tests]]
name = "Test JSON parsing"

[[tests.inputs]]
insert_at = "parse_logs"
type = "log"
log_fields.message = '{"level": "ERROR", "msg": "test"}'

[[tests.outputs]]
extract_from = "parse_logs"

[[tests.outputs.conditions]]
type = "vrl"
source = '''
assert_eq!(.level, "error")
assert!(exists(.msg))
'''
```

### 참고 자료

- [VRL Reference](https://vector.dev/docs/reference/vrl/) - 공식 VRL 문서
- [VRL Expression Reference](https://vector.dev/docs/reference/vrl/expressions/) - 표현식 참조
- [VRL Function Reference](https://vector.dev/docs/reference/vrl/functions/) - 함수 참조
- [VRL Example Reference](https://vector.dev/docs/reference/vrl/examples/) - 예제 참조
- [VRL Error Reference](https://vector.dev/docs/reference/vrl/errors/) - 오류 참조
- [Remap Transform](https://vector.dev/docs/reference/configuration/transforms/remap/) - Remap Transform 문서
- [VRL Playground](https://playground.vrl.dev/) - 온라인 VRL 테스트
- [VRL GitHub Repository](https://github.com/vectordotdev/vrl) - VRL 소스 코드
