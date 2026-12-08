# PHP 사전 정의 변수와 주요 기능 (Predefined Variables, Features)

## 사전 정의 변수 (Predefined Variables)

> 원문: https://www.php.net/manual/en/reserved.variables.php

- PHP는 외부 변수, 내장 환경 변수, 실행 환경 정보(CLI 인자 개수·값 등)를 나타내는 사전 정의 변수를 제공함
- 목록

| 변수 | 설명 |
| --- | --- |
| Superglobals | 모든 스코프에서 항상 사용 가능한 내장 변수 |
| `$GLOBALS` | 전역 스코프의 모든 변수를 참조 |
| `$_SERVER` | 서버와 실행 환경 정보 |
| `$_GET` | 쿼리 스트링 변수 |
| `$_POST` | HTTP POST 요청의 폼 데이터 |
| `$_FILES` | HTTP 파일 업로드 변수 |
| `$_REQUEST` | HTTP 요청 변수 |
| `$_SESSION` | 세션 변수 |
| `$_ENV` | 환경 변수 |
| `$_COOKIE` | HTTP 쿠키 |
| `$php_errormsg` | 직전 에러 메시지 (7.2 deprecated, 8.0 제거) |
| `$http_response_header` | HTTP 응답 헤더 |
| `$argc` | 스크립트에 전달된 인자 수 |
| `$argv` | 스크립트에 전달된 인자 배열 |

### Superglobal 공통 노트

- `$GLOBALS`, `$_SERVER`, `$_GET`, `$_POST`, `$_FILES`, `$_REQUEST`, `$_SESSION`, `$_ENV`, `$_COOKIE`는 superglobal(자동 전역) 변수임
- 스크립트의 모든 스코프에서 사용 가능하며, 함수나 메서드 안에서 `global $variable;` 선언 없이 접근 가능함

### $HTTP_RAW_POST_DATA (5.6 deprecated, 7.0 제거)

> 원문: https://www.php.net/manual/en/migration56.deprecated.php , https://www.php.net/manual/en/migration70.incompatible.php

- 현재 매뉴얼에서 개별 페이지는 삭제됨(404). 마이그레이션 가이드 기준으로 정리함
- 5.6: `always_populate_raw_post_data`가 `$HTTP_RAW_POST_DATA`를 채우면 `E_DEPRECATED` 에러가 발생함
  - 새 코드는 `$HTTP_RAW_POST_DATA` 대신 `php://input`을 사용해야 함
  - `always_populate_raw_post_data`를 `-1`로 설정하면 새 동작(변수를 아예 정의하지 않아 `E_DEPRECATED`도 발생하지 않음)을 미리 적용할 수 있음
- 7.0: `$HTTP_RAW_POST_DATA`는 더 이상 사용할 수 없음. `php://input` 스트림을 사용해야 함. `always_populate_raw_post_data` ini 지시어도 제거됨
- 주의(7.0): 레거시 코드에서 JSON/XML 요청 본문을 `$HTTP_RAW_POST_DATA`로 읽는 부분은 `file_get_contents('php://input')`로 교체해야 함

## $GLOBALS

> 원문: https://www.php.net/manual/en/reserved.variables.globals.php

- 스크립트의 전역 스코프에 현재 정의된 모든 변수에 대한 참조를 담은 연관 배열
- 변수 이름이 배열의 키가 됨

```php
<?php

function test()
{
    $foo = "local variable";

    echo '$foo in global scope: ' . $GLOBALS["foo"] . "\n";
    echo '$foo in current scope: ' . $foo . "\n";
}

$foo = "Example content";
test();

?>
```

- 출력 예

```
$foo in global scope: Example content
$foo in current scope: local variable
```

- 다른 superglobal과 달리 `$GLOBALS`는 PHP에서 사실상 항상 사용 가능했음
- 8.1부터 `$GLOBALS` 전체에 대한 쓰기(`$GLOBALS = [];`, `unset($GLOBALS)` 등)는 컴파일 에러가 되고, `$GLOBALS`는 전역 심볼 테이블의 읽기 전용 복사본이 됨
  - 5.6/7.0에서는 `$globals = $GLOBALS; $globals['a'] = 2;`처럼 복사본을 수정해도 실제 전역 변수 `$a`가 바뀜(by-value 의미론 위반 동작)

```php
<?php

// Before PHP 8.1.0
$a = 1;

$globals = $GLOBALS; // Ostensibly by-value copy
$globals['a'] = 2;
var_dump($a); // int(2)

?>
```

## $_SERVER

> 원문: https://www.php.net/manual/en/reserved.variables.server.php

- 헤더, 경로, 스크립트 위치 등의 정보를 담은 배열
- 항목은 웹 서버가 생성하므로 모든 웹 서버가 모든 항목을 제공한다는 보장은 없음. 대부분은 CGI/1.1 명세에 정의되어 있어 존재할 가능성이 높음
- CLI에서 실행하면 대부분의 항목이 없거나 의미가 없음
- 아래 항목 외에, 요청 헤더 값으로 `HTTP_` + 헤더 이름(대문자, 하이픈은 밑줄로)을 키로 하는 항목을 추가로 생성함
  - 예: `Accept-Language` 헤더 → `$_SERVER['HTTP_ACCEPT_LANGUAGE']`

### 주요 인덱스

| 키 | 설명 |
| --- | --- |
| `PHP_SELF` | 문서 루트 기준 현재 실행 중인 스크립트 파일명. `http://example.com/foo/bar.php`이면 `/foo/bar.php`. CLI에서는 스크립트 이름 |
| `argv` | 스크립트에 전달된 인자 배열. CLI에서는 C 스타일의 명령줄 인자, GET 방식 호출 시에는 쿼리 스트링 |
| `argc` | CLI 실행 시 명령줄 인자 개수 |
| `GATEWAY_INTERFACE` | 서버가 사용하는 CGI 명세 버전. 예: `'CGI/1.1'` |
| `SERVER_ADDR` | 현재 스크립트를 실행하는 서버의 IP 주소 |
| `SERVER_NAME` | 서버 호스트 이름. 가상 호스트라면 가상 호스트에 정의된 값 |
| `SERVER_SOFTWARE` | 응답 헤더에 쓰이는 서버 식별 문자열 |
| `SERVER_PROTOCOL` | 요청 프로토콜 이름과 버전. 예: `'HTTP/1.0'` |
| `REQUEST_METHOD` | 요청 메서드. 예: `'GET'`, `'HEAD'`, `'POST'`, `'PUT'` |
| `REQUEST_TIME` | 요청 처리 시작 타임스탬프 |
| `REQUEST_TIME_FLOAT` | 요청 처리 시작 타임스탬프(마이크로초 정밀도) |
| `QUERY_STRING` | 페이지 접근에 사용된 쿼리 스트링 |
| `DOCUMENT_ROOT` | 서버 설정 파일에 정의된 문서 루트 디렉터리 |
| `HTTPS` | HTTPS로 요청되었으면 비어 있지 않은 값 |
| `REMOTE_ADDR` | 페이지를 보고 있는 사용자의 IP 주소 |
| `REMOTE_HOST` | 사용자의 호스트 이름(`REMOTE_ADDR` 역방향 DNS 조회). 웹 서버 설정 필요(Apache `HostnameLookups On`) |
| `REMOTE_PORT` | 사용자 측에서 웹 서버와 통신에 사용하는 포트 |
| `REMOTE_USER` | 인증된 사용자 |
| `REDIRECT_REMOTE_USER` | 내부 리다이렉트된 요청의 인증된 사용자 |
| `SCRIPT_FILENAME` | 현재 실행 중인 스크립트의 절대 경로. CLI에서 상대 경로로 실행하면 사용자가 지정한 상대 경로 |
| `SERVER_ADMIN` | 웹 서버 설정의 `SERVER_ADMIN`(Apache) 값 |
| `SERVER_PORT` | 웹 서버가 사용하는 서버 측 포트. 기본 `'80'`, SSL이면 설정한 보안 포트 |
| `SERVER_SIGNATURE` | 서버 생성 페이지에 추가되는 서버 버전·가상 호스트 이름 문자열 |
| `PATH_TRANSLATED` | 가상→실제 매핑 이후 현재 스크립트의 파일시스템 기준 경로 |
| `SCRIPT_NAME` | 현재 스크립트의 경로. 자기 자신을 가리키는 링크에 유용 |
| `REQUEST_URI` | 페이지 접근에 사용된 URI. 예: `'/index.html'` |
| `PHP_AUTH_DIGEST` | Digest HTTP 인증 시 클라이언트가 보낸 `Authorization` 헤더 값 |
| `PHP_AUTH_USER` | HTTP 인증 시 사용자가 입력한 사용자명 |
| `PHP_AUTH_PW` | HTTP 인증 시 사용자가 입력한 비밀번호 |
| `AUTH_TYPE` | HTTP 인증 시 인증 방식 |
| `PATH_INFO` | 실제 스크립트 파일명 뒤, 쿼리 스트링 앞에 오는 경로 정보 |
| `ORIG_PATH_INFO` | PHP가 처리하기 전의 원래 `PATH_INFO` |

- `PATH_INFO` 예: `http://www.example.com/php/path_info.php/some/stuff?foo=bar`로 접근하면 `$_SERVER['PATH_INFO']`는 `/some/stuff`
- `SERVER_NAME`: Apache 2에서 `UseCanonicalName = On`과 `ServerName`을 설정하지 않으면 클라이언트가 보낸 호스트명이 반영되어 위조 가능함. 보안 관련 판단에 사용하면 안 됨
- `SERVER_PORT`: Apache 2에서 `UseCanonicalName = On`, `UseCanonicalPhysicalPort = On`을 설정해야 실제 물리 포트를 얻을 수 있음. 그렇지 않으면 위조 가능
- `REQUEST_METHOD`가 `HEAD`면 헤더 전송 후(출력 버퍼링 없이 출력이 발생한 시점) 스크립트가 종료됨
- `PATH_INFO`는 Apache 2에서 `httpd.conf`에 `AcceptPathInfo = On`으로 정의 가능

```php
<?php
echo $_SERVER['SERVER_NAME'];
?>
```

```
www.example.com
```

## $_GET

> 원문: https://www.php.net/manual/en/reserved.variables.get.php

- URL 파라미터(쿼리 스트링)로 현재 스크립트에 전달된 변수의 연관 배열
- HTTP 요청 메서드와 관계없이 쿼리 스트링이 있으면 채워짐
- `$_GET`의 값은 자동으로 `urldecode()`를 거침

```php
<?php
echo 'Hello ' . htmlspecialchars($_GET["name"]) . '!';
?>
```

- 사용자가 `http://example.com/?name=Hannes`를 입력했다고 가정하면

```
Hello Hannes!
```

## $_POST

> 원문: https://www.php.net/manual/en/reserved.variables.post.php

- HTTP Content-Type이 `application/x-www-form-urlencoded` 또는 `multipart/form-data`인 HTTP POST 요청으로 전달된 변수의 연관 배열

```php
<?php
echo 'Hello ' . htmlspecialchars($_POST["name"]) . '!';
?>
```

- 본문에 `name=Hannes`를 담아 POST 요청을 보냈다고 가정하면

```
Hello Hannes!
```

- 다른 Content-Type(`application/json`, `application/xml` 등)으로 전송된 POST 데이터는 `php://input`으로 읽어야 함
  - `php://input`은 요청 본문 원본 데이터에 직접 접근함

## $_FILES

> 원문: https://www.php.net/manual/en/reserved.variables.files.php

- HTTP POST 방식으로 현재 스크립트에 업로드된 항목의 연관 배열
- 배열 구조는 아래 "POST 방식 업로드" 섹션 참고
- 관련: `move_uploaded_file()`, 파일 업로드 처리

## $_REQUEST

> 원문: https://www.php.net/manual/en/reserved.variables.request.php

- 기본적으로 `$_GET`, `$_POST`, `$_COOKIE`의 내용을 담는 연관 배열
- CLI에서 실행하면 `argv`, `argc` 항목은 포함되지 않음(이 둘은 `$_SERVER`에 있음)
- GET, POST, COOKIE 입력을 통해 제공되므로 원격 사용자가 조작할 수 있어 신뢰할 수 없음
- 포함 여부와 순서는 `request_order`, `variables_order` 설정 지시어로 결정됨

## $_SESSION

> 원문: https://www.php.net/manual/en/reserved.variables.session.php

- 현재 스크립트에서 사용 가능한 세션 변수의 연관 배열
- 사용법은 아래 "세션" 섹션 참고. 관련 함수: `session_start()`

## $_ENV

> 원문: https://www.php.net/manual/en/reserved.variables.environment.php

- 환경 방식으로 현재 스크립트에 전달된 변수의 연관 배열
- PHP 파서가 실행되는 환경에서 PHP 전역 네임스페이스로 가져온 값임
  - 대부분 PHP를 실행하는 셸이 제공하며 시스템마다 셸이 달라 확정된 목록은 없음
- CGI 변수도 PHP가 서버 모듈이든 CGI 프로세서든 관계없이 여기에 포함됨
- `variables_order`에 `E`가 없으면 비어 있을 수 있음. 개별 값은 `getenv()`로도 조회 가능

```php
<?php
echo 'My username is ' .$_ENV["USER"] . '!';
?>
```

- "bjori"가 실행했다고 가정하면

```
My username is bjori!
```

## $_COOKIE

> 원문: https://www.php.net/manual/en/reserved.variables.cookies.php

- HTTP 쿠키로 현재 스크립트에 전달된 변수의 연관 배열

```php
<?php
echo 'Hello ' . htmlspecialchars($_COOKIE["name"]) . '!';
?>
```

- `name` 쿠키가 이미 설정되어 있다고 가정하면

```
Hello Hannes!
```

## $php_errormsg

> 원문: https://www.php.net/manual/en/reserved.variables.phperrormsg.php

- 7.2에서 deprecated, 8.0에서 제거됨. 대신 `error_get_last()` 사용
- PHP가 생성한 마지막 에러 메시지 텍스트를 담는 변수
- 에러가 발생한 스코프 안에서만, 그리고 `track_errors` 설정이 켜져 있을 때만(기본값 off) 사용 가능
- 사용자 정의 에러 핸들러(`set_error_handler()`)가 설정되어 있으면 핸들러가 `false`를 반환할 때만 설정됨

| 버전 | 설명 |
| --- | --- |
| 8.0.0 | `$php_errormsg`를 활성화하던 `track_errors` 지시어 제거 |
| 7.2.0 | `track_errors` 지시어 deprecated |

```php
<?php
@strpos();
echo $php_errormsg;
?>
```

```
Wrong parameter count for strpos()
```

- 5.6/7.0에서는 경고 없이 사용 가능하지만 이후 버전 이전을 고려하면 `error_get_last()`로 작성하는 편이 안전함

## $http_response_header

> 원문: https://www.php.net/manual/en/reserved.variables.httpresponseheader.php

- `get_headers()` 함수와 비슷한 배열
- HTTP 래퍼(`file_get_contents("http://...")` 등)를 사용하면 HTTP 응답 헤더가 채워짐
- 로컬 스코프에 생성됨
- 8.5에서 deprecated(대체: `http_get_last_response_headers()`, 8.4+)

```php
<?php
function get_contents() {
  file_get_contents("http://example.com");
  var_dump($http_response_header); // variable is populated in the local scope
}
get_contents();
var_dump($http_response_header); // a call to get_contents() does not populate the variable outside the function scope
?>
```

```
array(9) {
  [0]=>
  string(15) "HTTP/1.1 200 OK"
  [1]=>
  string(35) "Date: Sat, 12 Apr 2008 17:30:38 GMT"
  [2]=>
  string(29) "Server: Apache/2.2.3 (CentOS)"
  [3]=>
  string(44) "Last-Modified: Tue, 15 Nov 2005 13:24:10 GMT"
  [4]=>
  string(27) "ETag: "280100-1b6-80bfd280""
  [5]=>
  string(20) "Accept-Ranges: bytes"
  [6]=>
  string(19) "Content-Length: 438"
  [7]=>
  string(17) "Connection: close"
  [8]=>
  string(38) "Content-Type: text/html; charset=UTF-8"
}

Warning: Undefined variable $http_response_header
NULL
```

- 5.6/7.0에서 함수 밖 미정의 변수 접근은 `Notice: Undefined variable`로 출력됨(위 출력은 8.x 기준 문구)

## $argc

> 원문: https://www.php.net/manual/en/reserved.variables.argc.php

- 명령줄에서 실행할 때 현재 스크립트에 전달된 인자 수
- 스크립트 파일명이 항상 인자로 전달되므로 최솟값은 `1`
- `register_argc_argv`가 꺼져 있으면 사용 불가
- `$_SERVER['argc']`로도 접근 가능

```php
<?php
var_dump($argc);
?>
```

- `php script.php arg1 arg2 arg3`으로 실행하면

```
int(4)
```

## $argv

> 원문: https://www.php.net/manual/en/reserved.variables.argv.php

- 명령줄에서 실행할 때 스크립트에 전달된 모든 인자의 배열
- 첫 번째 인자 `$argv[0]`은 항상 스크립트를 실행할 때 사용한 이름
- `register_argc_argv`가 꺼져 있으면 사용 불가
- 명령줄 실행 여부 판별에는 `$argv`나 `$_SERVER['argv']` 존재 여부 대신 `php_sapi_name()`을 사용해야 함
- `$_SERVER['argv']`로도 접근 가능

```php
<?php
var_dump($argv);
?>
```

- `php script.php arg1 arg2 arg3`으로 실행하면

```
array(4) {
  [0]=>
  string(10) "script.php"
  [1]=>
  string(4) "arg1"
  [2]=>
  string(4) "arg2"
  [3]=>
  string(4) "arg3"
}
```

## HTTP 인증 (HTTP authentication with PHP)

> 원문: https://www.php.net/manual/en/features.http-auth.php

- `header()` 함수로 "Authentication Required" 메시지를 보내면 클라이언트 브라우저가 사용자명/비밀번호 입력 창을 띄움
- 사용자가 입력하면 같은 PHP 스크립트 URL이 다시 호출되며, `$_SERVER`의 `PHP_AUTH_USER`, `PHP_AUTH_PW`, `AUTH_TYPE`에 각각 사용자명, 비밀번호, 인증 방식이 설정됨
- 현재 매뉴얼 기준 "Basic" 인증 방식만 지원한다고 명시함
  - `$_SERVER['PHP_AUTH_DIGEST']`에는 Digest 인증 시 `Authorization` 헤더 값이 들어오므로, Digest는 이 값을 직접 파싱·검증해야 함

```php
<?php
if (!isset($_SERVER['PHP_AUTH_USER'])) {
    header('HTTP/1.1 401 Unauthorized');
    header('WWW-Authenticate: Basic realm="My Realm"');
    echo 'Text to send if user hits Cancel button';
    exit;
} else {
    echo "<p>Hello {$_SERVER['PHP_AUTH_USER']}.</p>";
    echo "<p>You entered {$_SERVER['PHP_AUTH_PW']} as your password.</p>";
}
?>
```

- 호환성 주의
  - 모든 클라이언트와의 호환성을 위해 `Basic`의 B는 대문자로 씀
  - realm 문자열은 작은따옴표가 아닌 큰따옴표로 감쌈
  - `HTTP/1.1 401` 헤더 줄에서 `401` 앞에는 정확히 공백 하나만 둠
  - 인증 파라미터는 쉼표로 구분함
- 예제처럼 그대로 출력하는 대신 DB 조회나 dbm 파일 조회 등으로 사용자명·비밀번호 유효성을 검사하는 것이 일반적임
- Apache 설정
  - PHP는 `AuthType` 지시어 존재 여부로 외부 인증이 적용 중인지 판단함
  - 다만 같은 서버에서 인증되지 않은 URL을 제어하는 사람이 인증된 URL의 비밀번호를 훔치는 것까지 막지는 못함
- 브라우저 동작
  - Basic 인증은 로그아웃을 고려해 설계되지 않음
  - HTTP는 무상태 프로토콜이므로 대부분의 브라우저는 `2xx` 응답을 받는 즉시 자격 증명을 캐시하고 브라우저를 닫을 때까지 매 요청마다 전송함
  - 서버가 자격 증명 재입력을 요청하는 정의된 방법이 없음. 인터넷에 퍼진 우회책들은 브라우저별 미정의 동작에 의존하므로 피하고, 중요한 용도에는 Basic 인증을 쓰지 않는 편이 좋음
- IIS 설정
  - CGI 버전 PHP로 IIS에서 HTTP 인증을 사용하려면 `cgi.rfc2616_headers`를 `0`(기본값)으로 두고, IIS의 "Directory Security" → "Edit"에서 "Anonymous Access"만 체크해야 함

## 쿠키 (Cookies)

> 원문: https://www.php.net/manual/en/features.cookies.php

- PHP는 HTTP 쿠키를 투명하게 지원함. 쿠키는 원격 브라우저에 데이터를 저장해 재방문 사용자를 추적·식별하는 메커니즘
- `setcookie()` 또는 `setrawcookie()`로 쿠키를 설정함
- 쿠키는 HTTP 헤더의 일부이므로 `setcookie()`는 브라우저로 출력이 나가기 전에 호출해야 함(`header()`와 같은 제약)
  - 출력 버퍼링 함수를 사용하면 쿠키·헤더 전송 여부를 결정할 때까지 출력을 지연할 수 있음
- 클라이언트가 보낸 쿠키는 `variables_order`에 "C"가 포함되어 있으면 자동으로 `$_COOKIE`에 들어감
- 하나의 쿠키에 여러 값을 할당하려면 쿠키 이름에 `[]`를 붙임

### setcookie()

> 원문: https://www.php.net/manual/en/function.setcookie.php

```php
setcookie(
    string $name,
    string $value = "",
    int $expires_or_options = 0,
    string $path = "",
    string $domain = "",
    bool $secure = false,
    bool $httponly = false
): bool
```

- 7.3+: `setcookie(string $name, string $value = "", array $options = [])` 대체 시그니처 추가(SameSite 지원). 5.6/7.0에서는 사용 불가
  - 5.6/7.0에서 SameSite 속성이 필요하면 `header('Set-Cookie: ...')`로 직접 헤더를 작성해야 함
- 다른 헤더와 마찬가지로 스크립트 출력 이전에 보내야 함(`<html>`, `<head>` 태그와 공백 포함)
- 설정된 쿠키는 다음 페이지 로드부터 `$_COOKIE`로 접근 가능. `$_REQUEST`에도 있을 수 있음

#### 파라미터

- 각 파라미터의 해석 기준은 RFC 6265
- `name`: 쿠키 이름
- `value`: 쿠키 값. 클라이언트 컴퓨터에 저장되므로 민감 정보를 저장하지 말 것. `name`이 `'cookiename'`이면 `$_COOKIE['cookiename']`으로 조회
- `expires_or_options`(5.6/7.0 문서에서는 `expire`): 만료 시각. Unix 타임스탬프(epoch 이후 초)
  - `time()+60*60*24*30`은 30일 후 만료
  - `0`이거나 생략하면 세션 종료(브라우저 종료) 시 만료
  - `Wdy, DD-Mon-YYYY HH:MM:SS GMT` 형식이 아닌 타임스탬프를 받음. 변환은 PHP가 내부에서 처리함
- `path`: 쿠키가 유효한 서버 경로
  - `'/'`이면 `domain` 전체에서 유효
  - `'/foo/'`이면 `/foo/` 디렉터리와 `/foo/bar/` 같은 하위 디렉터리에서만 유효
  - 기본값은 쿠키를 설정한 현재 디렉터리
- `domain`: 쿠키가 유효한 (서브)도메인
  - `'www.example.com'`처럼 서브도메인을 지정하면 해당 서브도메인과 그 하위(`w2.www.example.com`)에서 유효
  - 도메인 전체(모든 서브도메인 포함)에 적용하려면 `'example.com'`으로 지정
  - deprecated된 RFC 2109를 구현한 오래된 브라우저는 모든 서브도메인 매칭에 앞의 `.`이 필요할 수 있음
- `secure`: `true`면 HTTPS 연결에서만 전송. 서버 측에서 이런 쿠키를 보안 연결에서만 보내는 것은 개발자 책임(`$_SERVER["HTTPS"]` 확인 등)
- `httponly`: `true`면 HTTP 프로토콜로만 접근 가능, JavaScript 같은 스크립트에서 접근 불가. XSS를 통한 신원 도용 감소에 도움이 된다고 알려져 있으나 이견도 있음
- `options`(7.3+): `expires`, `path`, `domain`, `secure`, `httponly`, `samesite`(7.3+), `partitioned`(8.5+) 키를 가진 연관 배열
  - `samesite`가 `"None"`이면 `secure`도 활성화해야 함

#### 반환값

- 함수 호출 이전에 출력이 있으면 실패하고 `false` 반환. 성공하면 `true` 반환
- `true`가 사용자가 쿠키를 수락했다는 의미는 아님

#### Changelog

| 버전 | 설명 |
| --- | --- |
| 8.5.0 | `options`에 `partitioned` 추가 |
| 8.2.0 | 쿠키 날짜 형식이 `'D, d M Y H:i:s \G\M\T'`로 변경(이전 `'D, d-M-Y H:i:s T'`) |
| 8.0.0 | 지원하지 않는 키 전달 시 `E_WARNING` 대신 `ValueError` |
| 7.3.0 | `options` 배열을 받는 대체 시그니처 추가, SameSite 지원 |

#### 예제

```php
<?php

$value = 'something from somewhere';

// Set a "session cookie" that expires when the browser is closed
setcookie("TestCookie", $value);
// Set a cookie that expires in 1 hour
setcookie("TestCookie", $value, time()+3600);
// Set a cookie that applies only to a specific path on a specific domain
// Note that the domain used should match the site domain
setcookie("TestCookie", $value, time()+3600, "/~rasmus/", "example.com", true);

?>
```

- 쿠키 값은 PHP가 자동으로 urlencode/decode 함. 이를 피하려면 `setrawcookie()` 사용
- 다음 요청에서 확인

```php
<?php
// Print an individual cookie
echo $_COOKIE["TestCookie"];

// Another way to debug/test is to view all cookies
print_r($_COOKIE);
?>
```

- 삭제: 만료 시각을 과거 값으로 설정(0은 세션 쿠키 의미이므로 사용하지 않음)

```php
<?php
// set the expiration date to one hour ago
setcookie("TestCookie", "", time() - 3600);
setcookie("TestCookie", "", time() - 3600, "/~rasmus/", "example.com", 1);
?>
```

- 배열 쿠키: 쿠키 이름에 배열 표기를 쓰면 요소 수만큼 쿠키가 설정되고, 스크립트에서 받을 때는 쿠키 이름의 배열로 합쳐짐

```php
<?php
// set the cookies
setcookie("cookie[three]", "cookiethree");
setcookie("cookie[two]", "cookietwo");
setcookie("cookie[one]", "cookieone");

// after the page reloads, print them out
if (isset($_COOKIE['cookie'])) {
    foreach ($_COOKIE['cookie'] as $name => $value) {
        $name = htmlspecialchars($name);
        $value = htmlspecialchars($value);
        echo "$name : $value <br />\n";
    }
}
?>
```

```
three : cookiethree
two : cookietwo
one : cookieone
```

#### 주의 사항

- 출력 버퍼링(`ob_start()`/`ob_end_flush()` 또는 `output_buffering` 설정)을 쓰면 이 함수 호출 전에 출력이 있어도 됨
- 쿠키는 그 쿠키가 보여야 하는 페이지를 다음에 로드할 때까지 보이지 않음. 설정 성공 여부는 다음 페이지 로드에서 확인해야 함. 디버깅은 `print_r($_COOKIE);`가 편리함
- 쿠키는 설정할 때와 같은 파라미터로 삭제해야 함
  - `value`가 빈 문자열이고 나머지 인자가 이전 `setcookie()` 호출과 일치하면 해당 쿠키가 삭제됨
  - 내부적으로 값을 `'deleted'`로, 만료 시각을 과거로 설정하는 방식
- `false` 값으로 쿠키를 설정하면 삭제를 시도하므로 불리언 값을 쓰지 말고 `0`/`1`을 사용
- 배열 이름 쿠키는 브라우저에는 개별 쿠키로 저장됨. 여러 값을 쿠키 하나에 담으려면 `json_encode()` 고려. `serialize()`는 보안 구멍이 될 수 있어 권장하지 않음
- 여러 번의 `setcookie()` 호출은 호출 순서대로 수행됨

## 세션 (Session Handling)

### 소개

> 원문: https://www.php.net/manual/en/book.session.php

- 세션은 이후 접근 간에 특정 데이터를 보존하는 방법
- 사이트 방문자에게 세션 ID라는 고유 ID가 할당되며, 사용자 측 쿠키에 저장되거나 URL로 전파됨
- 요청 간 데이터는 `$_SESSION` superglobal 배열에 저장함
- 방문자가 접근하면 PHP가 자동으로(`session.auto_start`가 1일 때) 또는 요청 시(`session_start()` 명시 호출) 특정 세션 ID가 함께 전송되었는지 확인하고, 있으면 저장된 환경을 복원함
- `session.auto_start`를 켜면 세션에 객체를 넣는 유일한 방법은 `auto_prepend_file`로 클래스 정의를 로드하는 것. 아니면 직접 `serialize()`/`unserialize()` 해야 함
- `$_SESSION`은 요청 종료 후 `session.serialize_handler` 설정의 직렬화 핸들러로 내부 직렬화됨
- 세션 데이터는 직렬화되므로 resource 변수는 저장할 수 없음
- `php`, `php_binary` 직렬화 핸들러는 `$_SESSION` 최상위 키에 제약이 있음(중첩 키는 제약 없음)
  - 숫자 키(`$_SESSION[0]` 등)는 쓰기 시 건너뛰고 경고 발생
  - `php` 핸들러에서 `|`를 포함한 문자열 키는 세션 쓰기 실패 유발
  - `php_serialize` 핸들러(5.5.4+)는 이런 제약이 없음
- 세션 레코드는 `$_SESSION`에 새 키를 추가해 변수를 등록하기 전까지 생성되지 않음

### 설치

> 원문: https://www.php.net/manual/en/session.installation.php

- 기본 활성화. 컴파일 시 `--disable-session`으로 비활성화 가능
- 세션 저장에 공유 메모리 할당(mm)을 사용하려면 `--with-mm[=DIR]`로 configure
- Windows 버전은 내장 지원
- 기본적으로 세션 데이터는 `session.save_path`가 가리키는 디렉터리의 파일에 저장됨
  - 데이터가 없어도 세션마다 파일 하나가 생성됨(세션을 열면 파일이 생성되고 데이터는 쓰이지 않은 상태)
  - DB 같은 커스텀 세션 핸들러는 데이터가 없는 세션을 추적하지 않을 수도 있음

### 런타임 설정

> 원문: https://www.php.net/manual/en/session.configuration.php

| 이름 | 기본값 | 변경 가능 범위 | 비고 |
| --- | --- | --- | --- |
| `session.save_path` | `""` | `INI_ALL` | |
| `session.name` | `"PHPSESSID"` | `INI_ALL` | |
| `session.save_handler` | `"files"` | `INI_ALL` | |
| `session.auto_start` | `"0"` | `INI_PERDIR` | |
| `session.gc_probability` | `"1"` | `INI_ALL` | |
| `session.gc_divisor` | `"100"` | `INI_ALL` | |
| `session.gc_maxlifetime` | `"1440"` | `INI_ALL` | |
| `session.serialize_handler` | `"php"` | `INI_ALL` | |
| `session.cookie_lifetime` | `"0"` | `INI_ALL` | |
| `session.cookie_path` | `"/"` | `INI_ALL` | |
| `session.cookie_domain` | `""` | `INI_ALL` | |
| `session.cookie_secure` | `"0"` | `INI_ALL` | 7.2 이전 기본값 `""` |
| `session.cookie_httponly` | `"0"` | `INI_ALL` | 7.2 이전 기본값 `""` |
| `session.cookie_samesite` | `""` | `INI_ALL` | 7.3+ |
| `session.use_strict_mode` | `"0"` | `INI_ALL` | 5.5.2+ |
| `session.use_cookies` | `"1"` | `INI_ALL` | |
| `session.use_only_cookies` | `"1"` | `INI_ALL` | 8.4에서 비활성화 deprecated |
| `session.referer_check` | `""` | `INI_ALL` | 8.4에서 비어 있지 않은 값 deprecated |
| `session.cache_limiter` | `"nocache"` | `INI_ALL` | |
| `session.cache_expire` | `"180"` | `INI_ALL` | |
| `session.use_trans_sid` | `"0"` | `INI_ALL` | 8.4에서 활성화 deprecated |
| `session.trans_sid_tags` | `"a=href,area=href,frame=src,form="` | `INI_ALL` | 7.1+ (이전에는 `url_rewriter.tags`) |
| `session.trans_sid_hosts` | `$_SERVER['HTTP_HOST']` | `INI_ALL` | 7.1+ |
| `session.sid_length` | `"32"` | `INI_ALL` | 7.1+ |
| `session.sid_bits_per_character` | `"4"` | `INI_ALL` | 7.1+ |
| `session.upload_progress.enabled` | `"1"` | `INI_PERDIR` | 5.4+ |
| `session.upload_progress.cleanup` | `"1"` | `INI_PERDIR` | 5.4+ |
| `session.upload_progress.prefix` | `"upload_progress_"` | `INI_PERDIR` | 5.4+ |
| `session.upload_progress.name` | `"PHP_SESSION_UPLOAD_PROGRESS"` | `INI_PERDIR` | 5.4+ |
| `session.upload_progress.freq` | `"1%"` | `INI_PERDIR` | 5.4+ |
| `session.upload_progress.min_freq` | `"1"` | `INI_PERDIR` | 5.4+ |
| `session.lazy_write` | `"1"` | `INI_ALL` | 7.0+ |
| `session.hash_function` | `"0"` | `INI_ALL` | 7.1에서 제거 |
| `session.hash_bits_per_character` | `"4"` | `INI_ALL` | 7.1에서 제거 |
| `session.entropy_file` | `""` | `INI_ALL` | 7.1에서 제거 |
| `session.entropy_length` | `"0"` | `INI_ALL` | 7.1에서 제거 |

- 5.6/7.0 기준으로는 `sid_length`, `sid_bits_per_character`, `trans_sid_*`가 없고 대신 `hash_function`, `hash_bits_per_character`, `entropy_file`, `entropy_length`, `url_rewriter.tags`를 사용함

#### 저장 관련

- `session.save_handler` (string)
  - 세션 데이터를 저장·조회하는 핸들러 이름. 기본값 `files`
  - 확장이 자체 핸들러를 등록할 수 있음(등록된 목록은 `phpinfo()`에서 확인). `session_set_save_handler()` 참고
- `session.save_path` (string)
  - 저장 핸들러에 전달되는 인자. 기본 `files` 핸들러에서는 파일이 생성되는 경로. `session_save_path()` 참고
  - 디렉터리 단계 수 `N`을 선택적으로 지정 가능. 예: `'5;/tmp'` → `/tmp/4/b/1/e/3/sess_4b1e384ad74619bd212e236e52a5a174If` 같은 위치
    - `N`을 쓰려면 디렉터리를 미리 만들어야 함(`ext/session`의 `mod_files.sh`, Windows는 `mod_files.bat`)
    - `N`이 0보다 크면 자동 GC가 수행되지 않음
    - 구분자 `;`가 php.ini 주석 문자이기도 하므로 값을 따옴표로 감싸야 함
    - 1~2보다 큰 `N`은 대부분 사이트에 부적절함(디렉터리 수가 지나치게 많아짐)
  - 파일은 기본 모드 600으로 생성됨. `N;MODE;/path` 형식으로 변경 가능(umask에는 영향 없음)
  - `/tmp`(기본값)처럼 누구나 읽을 수 있는 디렉터리로 설정하면 같은 서버의 다른 사용자가 파일 목록으로 세션을 하이재킹할 수 있음
- `session.name` (string): 쿠키 이름으로 쓰이는 세션 이름. 영숫자만 사용해야 함. 기본값 `PHPSESSID`. `session_name()` 참고
- `session.auto_start` (bool): 요청 시작 시 세션 자동 시작 여부. 기본값 `0`
- `session.serialize_handler` (string)
  - 직렬화/역직렬화 핸들러 이름. `php_serialize`(일반 `serialize`/`unserialize` 사용), `php`, `php_binary`, `wddx`(WDDX 지원 컴파일 시) 지원
  - 기존 핸들러는 숫자 인덱스나 특수문자(`|`, `!`)를 포함한 문자열 인덱스를 저장할 수 없음. 이런 에러를 피하려면 `php_serialize` 사용. 기본값 `php`
- `session.lazy_write` (bool, 7.0+): 1이면 세션 데이터가 변경된 경우에만 다시 씀. 기본값 1

#### GC 관련

- `session.gc_probability` (int): `session.gc_divisor`와 함께 GC 루틴이 시작될 확률을 관리. 기본값 `1`, 0 이상
- `session.gc_divisor` (int): 세션 초기화마다 GC가 시작될 확률 = `gc_probability/gc_divisor`. 1/100이면 요청마다 1% 확률. 기본값 `100`, 0보다 커야 함
- `session.gc_maxlifetime` (int)
  - 데이터를 '쓰레기'로 간주해 정리할 수 있게 되는 초 단위 시간. 기본값 `1440`(24분)
  - GC는 세션 시작 중에 확률적으로 발생함
  - 서로 다른 스크립트가 다른 `gc_maxlifetime` 값을 쓰면서 저장 위치를 공유하면 가장 작은 값을 가진 스크립트가 데이터를 정리함. 이 경우 `session.save_path`를 분리해서 사용

#### ID·보안 관련

- `session.use_strict_mode` (bool)
  - 엄격한 세션 ID 모드 사용 여부. 활성화하면 초기화되지 않은 세션 ID를 받아들이지 않고 브라우저에 새 세션 ID를 보냄
  - 세션 채택(session adoption)을 통한 세션 고정(fixation) 공격을 방지함. 기본값 `0`
  - 일반적인 세션 보안을 위해 활성화가 필수이며 모든 사이트에 권장됨
  - `session_set_save_handler()`로 등록한 커스텀 핸들러가 `SessionUpdateTimestampHandlerInterface::validateId()`(7.0+)를 구현하지 않거나 `validate_sid` 콜백을 제공하지 않으면 이 설정 값과 관계없이 사실상 비활성화됨. `SessionHandler`도 `validateId()`를 구현하지 않음
- `session.use_cookies` (bool): 클라이언트 측에 세션 ID를 쿠키로 저장할지 여부. 기본값 `1`
- `session.use_only_cookies` (bool): 세션 ID를 쿠키로만 저장·전달할지 여부. URL로 세션 ID를 넘기는 공격을 방지함. 기본값 `1`
- `session.referer_check` (string): HTTP Referer에서 확인할 부분 문자열. Referer가 있는데 이 문자열이 없으면 내장된 세션 ID를 무효 처리함. 기본값 빈 문자열
- `session.entropy_file`, `session.entropy_length` (7.1에서 제거)
  - 세션 ID 생성 시 추가 엔트로피 소스로 쓸 외부 파일(`/dev/random`, `/dev/urandom` 등)과 읽을 바이트 수
- `session.hash_function` (7.1에서 제거): 세션 ID 생성 해시 알고리즘. `'0'`은 MD5(128비트), `'1'`은 SHA-1(160비트). hash 확장의 `sha512` 같은 알고리즘도 지정 가능
- `session.hash_bits_per_character` (7.1에서 제거): 바이너리 해시를 문자로 변환할 때 문자당 비트 수. `'4'`(0-9, a-f), `'5'`(0-9, a-v), `'6'`(0-9, a-z, A-Z, "-", ",")
- `session.sid_length`(7.1+, 22~256, 기본 32), `session.sid_bits_per_character`(7.1+, 기본 4)는 위 두 설정을 대체함

#### 쿠키 관련

- `session.cookie_lifetime` (int): 브라우저로 보내는 쿠키 수명(초). `0`은 "브라우저를 닫을 때까지". 기본값 `0`. `session_get_cookie_params()`, `session_set_cookie_params()` 참고
  - 만료 타임스탬프는 서버 시간 기준이며 클라이언트 브라우저 시간과 다를 수 있음
- `session.cookie_path` (string): 세션 쿠키의 path. 기본값 `/`
- `session.cookie_domain` (string): 세션 쿠키의 domain. 기본값 없음(쿠키를 생성한 서버 호스트명)
- `session.cookie_secure` (bool): 보안 연결에서만 쿠키를 전송할지 여부. on이면 HTTPS에서만 세션이 동작함. 기본값 off
- `session.cookie_httponly` (bool): HTTP 프로토콜로만 쿠키에 접근 가능하도록 표시. JavaScript 접근을 막아 XSS를 통한 신원 도용 감소에 도움
- `session.cookie_samesite` (string, 7.3+): 교차 사이트 요청에 쿠키를 보내지 않도록 지정. `Lax`, `Strict`

#### 캐시 관련

- `session.cache_limiter` (string): 세션 페이지의 캐시 제어 방식. `nocache`, `private`, `private_no_expire`, `public` 중 하나. 기본값 `nocache`. `session_cache_limiter()` 참고
- `session.cache_expire` (int): 캐시된 세션 페이지의 TTL(분). nocache 리미터에는 효과 없음. 기본값 `180`. `session_cache_expire()` 참고

#### URL 기반 세션 ID (trans sid)

- `session.use_trans_sid` (bool): 투명 sid 지원 활성화 여부. 기본값 `0`
  - URL 기반 세션 관리는 쿠키 기반보다 보안 위험이 큼. 사용자가 활성 세션 ID가 포함된 URL을 이메일로 보내거나 북마크에 저장할 수 있음
  - 7.1부터 전체 URL(예: `https://php.net/`)도 처리. 이전에는 상대 URL만 처리함
- `session.trans_sid_tags` (7.1+): 세션 ID를 포함하도록 재작성할 HTML 태그. 7.1 이전에는 `url_rewriter.tags` 사용
- `session.trans_sid_hosts` (7.1+): 세션 ID를 포함하도록 재작성할 호스트 목록

#### 업로드 진행률 (5.4+)

- `session.upload_progress.enabled`: 업로드 진행률 추적 활성화, `$_SESSION`에 기록. 기본값 1
  - 업로드 중 클라이언트가 보낸 파일명과 필드명을 세션 저장소에 기록함. 진행률 표시를 쓰지 않는 애플리케이션은 비활성화를 고려해야 함(검증되지 않은 값이 PHP 코드를 포함할 수 있어 로컬 파일 포함 취약점 악용이 쉬워짐)
- `session.upload_progress.cleanup`: 모든 POST 데이터를 읽은 직후 진행률 정보를 정리. 기본값 1, 유지 권장
- `session.upload_progress.prefix`: `$_SESSION`의 진행률 키 접두어. `$_POST[ini_get("session.upload_progress.name")]` 값과 연결해 고유 인덱스를 만듦. 기본값 `"upload_progress_"`
- `session.upload_progress.name`: 진행률 정보를 저장하는 키 이름. 해당 `$_POST` 값이 없으면 진행률이 기록되지 않음. 기본값 `"PHP_SESSION_UPLOAD_PROGRESS"`
- `session.upload_progress.freq`: 진행률 갱신 주기(바이트 또는 퍼센트). 기본값 `"1%"`
- `session.upload_progress.min_freq`: 갱신 간 최소 지연(초). 기본값 `"1"`

### 기본 사용법

> 원문: https://www.php.net/manual/en/session.examples.basic.php

- 세션은 고유한 세션 ID에 대해 개별 사용자 데이터를 저장하는 간단한 방법으로, 페이지 요청 간 상태 정보를 유지하는 데 사용함
- 세션 ID는 보통 세션 쿠키로 브라우저에 전송되고, 그 ID로 기존 세션 데이터를 조회함
- ID나 세션 쿠키가 없으면 PHP는 새 세션을 만들고 새 세션 ID를 생성함
- 흐름
  - 세션 시작 시 전달된 ID(보통 세션 쿠키)로 기존 세션을 조회하거나 새 세션을 생성
  - 세션 시작 후 `$_SESSION`에 세션 데이터를 채움
  - PHP 종료 시 `$_SESSION` 내용을 자동으로 직렬화해 세션 저장 핸들러로 보냄
- 기본 저장 핸들러는 내부 `files`(`session.save_handler`)이며 `session.save_path` 위치에 저장함
- `session_start()`로 수동 시작. `session.auto_start`가 `1`이면 요청 시작 시 자동 시작
- 스크립트 실행이 끝나면 자동 종료되며, `session_write_close()`로 수동 종료 가능

```php
<?php
session_start();
if (!isset($_SESSION['count'])) {
  $_SESSION['count'] = 0;
} else {
  $_SESSION['count']++;
}
?>
```

```php
<?php
session_start();
unset($_SESSION['count']);
?>
```

- `unset($_SESSION)`으로 `$_SESSION` 전체를 해제하면 안 됨. `$_SESSION`을 통한 세션 변수 등록이 비활성화됨
- 세션 변수에 참조를 사용할 수 없음(다른 변수에 대한 참조를 복원할 방법이 없음)
- 파일 기반 세션(기본값)은 `session_start()` 또는 `session.auto_start`로 세션을 열면 세션 파일을 잠금
  - 잠금 이후 첫 번째 스크립트가 종료하거나 `session_write_close()`를 호출할 때까지 다른 스크립트는 같은 세션 파일에 접근 불가
  - AJAX를 많이 써서 동시 요청이 많은 사이트에서 문제가 되기 쉬움. 필요한 세션 변경을 마친 직후, 가급적 스크립트 초반에 `session_write_close()`를 호출하는 것이 가장 쉬운 대처. 동시성을 지원하는 다른 세션 백엔드 사용도 가능

### session_start()

> 원문: https://www.php.net/manual/en/function.session-start.php

```php
session_start(array $options = []): bool
```

- GET/POST 요청이나 쿠키로 전달된 세션 식별자를 기준으로 세션을 생성하거나 현재 세션을 재개함
- 호출(또는 자동 시작) 시 PHP는 저장 핸들러의 open, read를 호출함
  - read 콜백이 반환한 직렬화 데이터를 역직렬화해 `$_SESSION`을 채움
- 이름 있는 세션을 쓰려면 `session_start()` 전에 `session_name()` 호출
- `session.use_trans_sid`가 켜져 있으면 URL 재작성용 내부 출력 핸들러를 등록함. `ob_gzhandler` 등을 `ob_start()`로 쓰는 경우 순서가 중요하며, `ob_gzhandler`는 세션 시작 전에 등록해야 함
- `options` 파라미터(7.0+)
  - 5.6: `session_start()`는 인자를 받지 않음. 설정 변경은 `ini_set()`이나 `session_set_cookie_params()` 등으로 해야 함
  - 7.0: 현재 세션 설정 지시어를 덮어쓰는 연관 배열을 받음. 키에 `session.` 접두어는 붙이지 않음
  - 일반 설정 외에 `read_and_close` 옵션 지원. `true`면 읽은 직후 세션을 닫아, 세션 데이터를 바꾸지 않을 때 불필요한 잠금을 피함
- 반환값: 세션 시작에 성공하면 `true`, 실패하면 `false`

| 버전 | 설명 |
| --- | --- |
| 8.5.0 | `options`에 문자열이 아닌 키가 있으면 `ValueError`, `read_and_close`가 int와 호환되지 않으면 `TypeError` |
| 7.1.0 | 세션 시작 실패 시 `false`를 반환하고 `$_SESSION`을 초기화하지 않음 |
| 7.0.0 | `options` 파라미터 추가 |

```php
<?php
// page1.php

session_start();

echo 'Welcome to page #1';

$_SESSION['favcolor'] = 'green';
$_SESSION['animal']   = 'cat';
$_SESSION['time']     = time();

// Works if session cookie was accepted
echo '<br /><a href="page2.php">page 2</a>';

// Or maybe pass along the session id, if needed
echo '<br /><a href="page2.php?' . SID . '">page 2</a>';
?>
```

```php
<?php
// page2.php

session_start();

echo 'Welcome to page #2<br />';

echo $_SESSION['favcolor']; // green
echo $_SESSION['animal'];   // cat
echo date('Y m d H:i:s', $_SESSION['time']);

// You may want to use SID here, like we did in page1.php
echo '<br /><a href="page1.php">page 1</a>';
?>
```

- options 사용 예(7.0+)

```php
<?php
// This sends a persistent cookie that lasts a day.
session_start([
    'cookie_lifetime' => 86400,
]);
?>
```

```php
<?php
// If we know we don't need to change anything in the
// session, we can just read and close rightaway to avoid
// locking the session file and blocking other pages
session_start([
    'cookie_lifetime' => 86400,
    'read_and_close'  => true,
]);
```

- 쿠키 기반 세션을 쓰려면 브라우저로 출력하기 전에 `session_start()`를 호출해야 함
- `ob_gzhandler()` 대신 `zlib.output_compression` 사용 권장
- 설정에 따라 여러 HTTP 헤더를 보냄. `session_cache_limiter()`로 조정

### 세션 ID 전달

> 원문: https://www.php.net/manual/en/session.idpassing.php

- 세션 ID 전파 방법은 쿠키와 URL 파라미터 두 가지
- 쿠키가 최적이지만 항상 사용 가능하지는 않으므로 URL에 세션 ID를 직접 넣는 대안도 제공함
- `session.use_trans_sid`가 켜져 있으면 상대 URI에 세션 ID가 자동으로 추가됨
  - `arg_separator.output` 지시어로 인자 구분자 지정 가능. XHTML 준수가 필요하면 `&amp;` 지정
- 세션이 시작되면 상수 `SID`가 정의됨
  - 클라이언트가 적절한 세션 쿠키를 보내지 않았으면 `session_name=session_id` 형태
  - 보냈으면 빈 문자열. 따라서 URL에 무조건 넣어도 됨

```php
<?php

session_start();

if (empty($_SESSION['count'])) {
   $_SESSION['count'] = 1;
} else {
   $_SESSION['count']++;
}
?>

<p>
Hello visitor, you have seen this page <?php echo $_SESSION['count']; ?> times.
</p>

<p>
To continue, <a href="nextpage.php?<?php echo htmlspecialchars(SID); ?>">click
here</a>.
</p>
```

- `SID` 출력 시 XSS 방지를 위해 `htmlspecialchars()` 사용 가능
- `--enable-trans-sid`로 컴파일했다면 `SID`를 직접 출력할 필요 없음
- 상대 경로가 아닌 URL은 외부 사이트로 간주되어 `SID`를 붙이지 않음(다른 서버로 SID가 유출되는 위험 방지)

### 커스텀 세션 핸들러

> 원문: https://www.php.net/manual/en/session.customhandler.php

- DB 등 다른 저장소를 쓰려면 `session_set_save_handler()`로 사용자 수준 저장 함수 세트를 등록함
- `SessionHandlerInterface`(5.4+)를 구현하거나 PHP 내부 핸들러를 상속(`SessionHandler`, 5.4+)해서 만들 수 있음
- 세션 생명주기에서 호출되는 콜백: `open`, `read`, `write`, `close`, 정리 작업용 `destroy`(세션 삭제), `gc`(주기적 GC)
- PHP는 항상 저장 핸들러를 필요로 함. 기본은 내부 `files` 핸들러이며, 확장이 제공하는 `sqlite`, `memcache`, `memcached` 등을 `session.save_handler`로 지정 가능
- 동작 순서
  - 세션 시작: `open` → `read`. `read`는 저장 시 전달받은 인코딩 문자열을 그대로 반환해야 함. PHP가 이를 디코딩해 `$_SESSION`에 채움
  - PHP 종료(또는 `session_write_close()`): `$_SESSION`을 인코딩해 세션 ID와 함께 `write`에 전달 → `close` 호출
  - 세션을 명시적으로 파괴하면 세션 ID와 함께 `destroy` 호출
  - `gc`는 수시로 호출되어 최대 수명을 넘긴 레코드를 만료시킴. `lifetime`보다 오래전에 마지막으로 접근된 레코드를 모두 삭제해야 함

#### SessionHandlerInterface

> 원문: https://www.php.net/manual/en/class.sessionhandlerinterface.php

- 커스텀 세션 핸들러를 만들기 위한 최소 프로토타입 인터페이스(5.4+)
- `session_set_save_handler()`의 OOP 호출 방식에 이 인터페이스를 구현한 객체를 전달함
- 콜백 메서드는 PHP 내부에서 호출하도록 설계되었으며 사용자 코드에서 호출하는 용도가 아님

```php
interface SessionHandlerInterface {
    /* Methods */
    public function close(): bool
    public function destroy(string $id): bool
    public function gc(int $max_lifetime): int|false
    public function open(string $path, string $name): bool
    public function read(string $id): string|false
    public function write(string $id, string $data): bool
}
```

- 위 시그니처는 8.x 표기. 5.6/7.0에서는 타입 선언 없이 `close()`, `destroy($session_id)`, `gc($maxlifetime)`, `open($save_path, $session_name)`, `read($session_id)`, `write($session_id, $session_data)` 형태로 구현함
  - `gc`는 7.0 시점 문서에서 bool 반환. `int|false`는 8.x 표기
- 기본 `files` 핸들러와 비슷한 파일 기반 저장 예제(원문은 8.x 문법 포함: `: bool` 반환형은 7.0+, `#[\ReturnTypeWillChange]` 속성은 8.1 대응용이며 7.x 이하에서는 주석으로 취급됨)
- 예제는 간결함을 위해 입력 검증을 생략함. `$id`는 사용자가 보낸 값이므로 경로 탐색 등을 막는 검증이 필요하며 운영 환경에 그대로 쓰면 안 됨

```php
<?php
class MySessionHandler implements SessionHandlerInterface
{
    private $savePath;

    public function open($savePath, $sessionName): bool
    {
        $this->savePath = $savePath;
        if (!is_dir($this->savePath)) {
            mkdir($this->savePath, 0777);
        }

        return true;
    }

    public function close(): bool
    {
        return true;
    }

    #[\ReturnTypeWillChange]
    public function read($id)
    {
        return (string) @file_get_contents("$this->savePath/sess_$id");
    }

    public function write($id, $data): bool
    {
        return file_put_contents("$this->savePath/sess_$id", $data) === false ? false : true;
    }

    public function destroy($id): bool
    {
        $file = "$this->savePath/sess_$id";
        if (file_exists($file)) {
            unlink($file);
        }

        return true;
    }

    #[\ReturnTypeWillChange]
    public function gc($maxlifetime)
    {
        $deleted = 0;
        foreach (glob("$this->savePath/sess_*") as $file) {
            if (filemtime($file) + $maxlifetime < time() && file_exists($file) && unlink($file)) {
                $deleted++;
            }
        }

        return $deleted;
    }
}

$handler = new MySessionHandler();
session_set_save_handler($handler, true);
session_start();

// proceed to set and retrieve values by key from $_SESSION
```

- 객체를 저장 핸들러로 등록할 때는 `session_set_save_handler($handler, true)`처럼 두 번째 인자로 shutdown 함수 등록을 함께 하는 것이 권장됨
- 주의(5.6): 5.6에서는 `: bool` 반환형 선언이 문법 에러이므로 제거해야 함

### 세션 관리 기본 (Session Management Basics)

> 원문: https://www.php.net/manual/en/features.session.security.management.php

#### 세션 보안

- 세션 모듈은 세션에 저장된 정보를 세션을 만든 사용자만 본다고 보장할 수 없음. 값의 중요도에 따라 추가 보호가 필요하며 보통 사용자 편의성 저하가 따름
- 단순한 소셜 엔지니어링 공격을 막으려면 `session.use_only_cookies`를 켜야 함. 이 경우 클라이언트에서 쿠키가 반드시 켜져 있어야 세션이 동작함
- 기존 세션 ID 유출 경로: JavaScript 인젝션, URL의 세션 ID, 패킷 스니핑, 기기 물리 접근 등
  - 세션 ID가 포함된 URL로 외부 사이트 링크를 따라가면 외부 사이트의 리퍼러 로그에 남을 수 있음
  - 암호화되지 않은 네트워크에서는 세션 ID가 평문으로 흐름. SSL/TLS를 필수로 적용하고 HSTS 사용 권장
- HTTPS도 항상 안전하지는 않음(CRIME, BEAST 취약점, 감사 목적의 HTTPS MITM 프록시 등)

#### 비적응형(Non-adaptive) 세션 관리

- PHP 세션 관리자는 기본적으로 적응형(adaptive)이며, 이는 추가 위험을 가짐
- `session.use_strict_mode`가 켜져 있고 저장 핸들러가 지원하면 초기화되지 않은 세션 ID는 거부되고 새 ID가 생성됨
  - 공격자가 `http://example.com/page.php?PHPSESSID=123456789` 같은 링크로 알려진 세션 ID를 강제하는 공격(`use_trans_sid`가 켜진 경우)을 막음
- 사용자 정의 저장 핸들러도 세션 ID 검증을 구현해 strict 모드를 지원해야 함
- 세션 ID 쿠키에는 domain, path, httponly, secure, (7.3+) SameSite 속성을 설정할 수 있고 브라우저가 우선순위를 정함. 공격자가 이를 이용해 영구적으로 쓰일 세션 ID를 심을 수 있음. `use_only_cookies`로는 해결되지 않고 `use_strict_mode`가 완화함
- `use_strict_mode`가 있어도 공격자가 직접 초기화한 세션 ID를 사용자에게 강제할 수 있음(JavaScript 인젝션 등)
  - 대응: `use_strict_mode` 활성화, 타임스탬프 기반 세션 관리, 권장 절차에 따른 `session_regenerate_id()` 사용. 이 모두를 따르면 공격자가 만든 세션 ID는 결국 삭제됨
- 만료된(obsolete) 세션 접근이 발생하면 조사를 위해 사용자의 모든 활성 세션 데이터를 저장하고, 모든 세션에서 강제 로그아웃(재인증 요구)해야 함
  - 다만 불안정한 네트워크나 활성 세션 즉시 삭제로 정상 사용자가 만료 세션에 접근하는 경우도 있음
- 7.1+: `session_create_id()` 추가. 세션 ID 앞에 사용자 ID를 붙여 한 사용자의 모든 활성 세션에 효율적으로 접근 가능(이때 `use_strict_mode` 필수)
  - 7.1 이전(5.6/7.0)에서는 CSPRNG(`/dev/urandom` 또는 `random_bytes()`(7.0+))와 해시 함수로 새 세션 ID를 생성해야 함

#### 세션 ID 재생성

- `use_strict_mode`만으로는 불충분하며 `session_regenerate_id()`도 함께 사용해야 함
- 세션 ID 재생성은 도난 위험을 줄이므로 주기적으로 호출해야 함. 예: 보안 민감 콘텐츠는 15분마다 재생성
  - 세션 ID가 도난당해도 정상 사용자와 공격자 세션이 모두 만료되어 만료 세션 접근 에러가 발생함
- 인증 직후처럼 사용자 권한이 상승할 때 반드시 재생성해야 함
  - `$_SESSION`에 인증 정보를 설정하기 전에 `session_regenerate_id()`를 호출해야 함
  - 새 세션에만 인증 플래그가 들어가도록 해야 함
- `session.gc_maxlifetime`에 의한 세션 ID 만료에 의존하면 안 됨. 공격자가 주기적으로 접근해 만료를 막을 수 있음. 타임스탬프 기반 세션 데이터 관리를 직접 구현해야 함
- 활성 세션에 대해 `session_regenerate_id(true);`와 `session_destroy()`를 함께 호출하면 절대 안 됨
  - `session_regenerate_id()`는 기본적으로 이전 세션을 삭제하지 않음
  - 활성 세션의 갑작스러운 삭제는 동시 연결·불안정 네트워크에서 세션이 사라지는 부작용을 낳고, 악의적 접근 탐지도 불가능하게 함
  - 대신 `$_SESSION`에 짧은 만료 타임스탬프를 설정해 직접 접근을 차단해야 함
  - 재생성 직후가 아니라 나중에 차단해야 함. 유선처럼 안정적인 네트워크는 수 초 후, 모바일·Wi-Fi는 수 분 후
- `use_only_cookies`와 `session_regenerate_id()`의 올바른 사용이 공격자가 심은 삭제 불가 쿠키로 인한 개인 DoS를 일으킬 수 있으나, 이는 계정이 공격받는 경우에만 해당함. `use_strict_mode=On`은 여전히 필수

#### 세션 데이터 삭제

- 만료된 세션 데이터는 접근 불가하게 하고 삭제해야 하나, 활성 세션은 즉시 삭제하면 안 됨
- 이를 위해 `$_SESSION`에 만료 타임스탬프를 두고 직접 관리해야 함
- 만료 세션 데이터 접근이 감지되면 사용자의 모든 세션에서 인증 상태를 제거하고 재인증을 강제하는 것이 권장됨
- 세션 데이터는 `session_regenerate_id()`나 `session_destroy()`로 파괴하지 말고, 타임스탬프로 접근을 제어하며 저장소 정리는 `session_gc()`(7.1+)에 맡김

#### 세션과 잠금

- 기본적으로 세션 데이터는 경쟁 상태를 막기 위해 잠김. 요청 간 일관성을 위해 필수
- 세션 잠금을 악용한 DoS를 완화하려면 잠금을 최소화해야 함
  - 세션 데이터를 갱신하지 않으면 읽기 전용 세션 사용: `session_start(['read_and_close'=>1]);` (7.0+)
  - `$_SESSION` 갱신 후 가능한 빨리 `session_commit()`으로 닫음
- 세션이 비활성 상태일 때 `$_SESSION`을 수정해도 세션 모듈은 감지하지 못함. 수정하지 않는 것은 개발자 책임

#### 활성 세션

- 사용자별 활성 세션(개수, IP·지역, 활성 시간 등)을 추적해 사용자에게 알리는 것이 좋음. PHP는 이를 추적하지 않음
- 구현 방법 예: 추적용 DB 구축, 또는 "사용자 ID 접두어 세션 ID" + `$_SESSION`에 정보 저장
- 기밀 데이터를 접두어로 쓰면 안 됨. 사용자 ID가 기밀이면 `hash_hmac()` 고려
- 이 구성에서는 `use_strict_mode` 활성화 필수

#### 세션과 자동 로그인

- 자동 로그인에 수명이 긴 세션 ID를 쓰면 안 됨
- `setcookie()`로 안전한 일회용 해시 키를 자동 로그인 키로 사용
  - SHA-2 이상(SHA-256 이상)의 해시와 `random_bytes()` 또는 `/dev/urandom`의 난수 사용
  - 미인증 사용자면 자동 로그인 키 유효성을 확인하고, 유효하면 인증 후 새 일회용 키를 설정
  - 키는 절대 재사용하지 않음
  - path/httponly/secure/SameSite 쿠키 속성으로 보호
- 자동 로그인 비활성화 및 불필요한 키 쿠키 제거 기능도 구현해야 함

#### CSRF

- 세션과 인증은 CSRF 공격을 막지 않음. CSRF 방어는 직접 구현해야 함
- `output_add_rewrite_var()`를 CSRF 방어에 사용할 수 있음
  - 7.2 이전에는 trans sid와 같은 출력 버퍼·INI 설정을 사용하므로 7.2 이전 버전에서는 사용을 권장하지 않음
- 대부분의 웹 프레임워크가 CSRF 방어를 지원함
- 7.3+에서는 세션 쿠키에 SameSite 속성을 설정해 CSRF를 추가로 완화할 수 있음

### 세션 INI 보안 설정 (Securing Session INI Settings)

> 원문: https://www.php.net/manual/en/session.security.ini.php

- 일부 중요 설정은 권장값이 없으며 세션 설정 강화는 개발자 책임임

| 설정 | 권장 | 이유 |
| --- | --- | --- |
| `session.cookie_lifetime` | `0` | 브라우저가 쿠키를 영구 저장소에 저장하지 않아 브라우저 종료 시 세션 ID 쿠키가 즉시 삭제됨. 0이 아니면 다른 사용자가 세션 ID를 쓸 수 있음 |
| `session.use_cookies`, `session.use_only_cookies` | `On` | 세션 ID 관리는 쿠키를 우선 사용. `use_only_cookies=Off`면 세션 ID 쿠키가 초기화되지 않은 상태에서 GET/POST로 넘어온 세션 ID를 사용함 |
| `session.use_strict_mode` | `On` | 기본값은 비활성이지만 보안 세션에 필수. 세션 모듈이 생성한 유효한 세션 ID만 받아들임 |
| `session.cookie_httponly` | `On` | JavaScript의 세션 쿠키 접근 차단. 거의 모든 애플리케이션에서 사용해야 함 |
| `session.cookie_secure` | `On` | HTTPS일 때만 세션 ID 쿠키 접근 허용. HTTPS 전용 사이트면 활성화하고 HSTS 고려 |
| `session.cookie_samesite` | `"Lax"` 또는 `"Strict"` | 7.3+. CSRF 완화. Lax는 다른 도메인에서 시작된 GET 요청에 쿠키 전송, Strict는 전송 안 함 |
| `session.gc_maxlifetime` | 가능한 최솟값 | 의존하지 말고 타임스탬프로 직접 관리. GC는 기본적으로 확률적이므로 삭제 보장 안 됨. cron 등에서 `session_gc()`(7.1+) 실행 권장 |
| `session.use_trans_sid` | `Off` | 세션 ID 주입·유출 가능성 제거. 북마크·이메일 URL·저장된 HTML 소스로 유출 가능 |
| `session.trans_sid_tags` | 기본값 | 불필요한 태그는 재작성하지 않음. 이전 버전은 `url_rewriter.tags` 사용 |
| `session.trans_sid_hosts` | `""` | 신뢰할 수 없는 호스트는 추가하지 않음. 비어 있으면 `$_SERVER['HTTP_HOST']`만 허용 |
| `session.referer_check` | `""` | `use_trans_sid` 사용 시 주입 위험을 줄이나, HTTPS에서 브라우저가 Referer를 보내지 않을 수 있어 신뢰할 만한 보안 수단은 아님 |
| `session.cache_limiter` | `nocache` | 인증된 세션의 HTTP 콘텐츠는 캐시하지 않음. `"private"`는 민감 데이터가 없을 때만, `"public"`은 개인 데이터가 전혀 없을 때만 |
| `session.save_path` | 누구나 읽을 수 없는 디렉터리 | `/tmp`(기본) 같은 디렉터리는 다른 사용자가 파일 목록으로 세션을 하이재킹할 수 있음 |

- `use_strict_mode` 보충: 공격자가 자기 기기에서 세션 ID를 초기화한 뒤 피해자에게 심을 수도 있으나, 그 세션 ID를 계속 활성 상태로 유지해야 하는 등 추가 단계가 필요하므로 완화책으로 동작함
- `cookie_httponly` 보충: 세션 ID를 CSRF 토큰으로 쓰는 것은 권장하지 않음. HTML 소스가 저장·전송될 수 있으므로 웹 페이지에 세션 ID를 쓰지 않는 것이 좋음. CSRF 토큰도 세션 ID처럼 주기적으로 갱신해야 함
- `gc_maxlifetime` 보충: memcached, memcache 같은 일부 저장 핸들러는 확률 기반 만료에 이 설정을 사용하지 않음

## 파일 업로드 처리 (Handling file uploads)

> 원문: https://www.php.net/manual/en/features.file-upload.php

- 하위 항목: POST 방식 업로드, 에러 메시지, 흔한 함정, 다중 파일 업로드, PUT 방식 지원

### POST 방식 업로드

> 원문: https://www.php.net/manual/en/features.file-upload.post-method.php

- 텍스트·바이너리 파일 업로드를 지원하며, PHP의 인증·파일 조작 함수로 업로드 허용 대상과 업로드 후 처리를 완전히 제어할 수 있음
- RFC-1867 호환 브라우저의 업로드를 받을 수 있음
- 관련 php.ini 지시어: `file_uploads`, `upload_max_filesize`, `upload_tmp_dir`, `post_max_size`, `max_input_time`
- PUT 방식 업로드도 지원함(아래 참고)

```html
<!-- The data encoding type, enctype, MUST be specified as below -->
<form enctype="multipart/form-data" action="__URL__" method="POST">
    <!-- MAX_FILE_SIZE must precede the file input field -->
    <input type="hidden" name="MAX_FILE_SIZE" value="30000" />
    <!-- Name of input element determines name in $_FILES array -->
    Send this file: <input name="userfile" type="file" />
    <input type="submit" value="Send File" />
</form>
```

- `__URL__`은 PHP 파일을 가리키도록 바꿔야 함
- `MAX_FILE_SIZE` hidden 필드(바이트 단위)는 파일 input 필드보다 앞에 있어야 하며, PHP가 받는 최대 파일 크기를 의미함
  - 큰 파일을 다 전송한 뒤에야 실패를 알게 되는 불편을 줄이는 용도
  - 브라우저 측에서 쉽게 조작 가능하므로 이 값으로 큰 파일이 차단된다고 믿으면 안 됨. 서버 측 PHP 설정의 최대 크기는 조작 불가
- 폼에 `enctype="multipart/form-data"`가 없으면 업로드가 동작하지 않음

#### $_FILES 구조

- 위 폼에서 파일 업로드 이름이 `userfile`이라고 가정

| 키 | 설명 |
| --- | --- |
| `$_FILES['userfile']['name']` | 클라이언트 머신의 원래 파일 이름 |
| `$_FILES['userfile']['type']` | 브라우저가 제공한 경우 파일의 MIME 타입(예: `"image/gif"`). PHP 측에서 검증하지 않으므로 신뢰하면 안 됨 |
| `$_FILES['userfile']['size']` | 업로드된 파일 크기(바이트) |
| `$_FILES['userfile']['tmp_name']` | 서버에 업로드 파일이 저장된 임시 파일 이름 |
| `$_FILES['userfile']['error']` | 업로드 관련 에러 코드 |
| `$_FILES['userfile']['full_path']` | 브라우저가 보낸 전체 경로. 8.1+ |

- 파일은 기본적으로 서버의 기본 임시 디렉터리에 저장됨. php.ini의 `upload_tmp_dir`로 다른 위치 지정 가능
  - PHP가 실행되는 환경의 `TMPDIR` 환경 변수로 서버 기본 디렉터리 변경 가능. 스크립트 안에서 `putenv()`로 설정하면 동작하지 않음

#### 업로드 검증

- `is_uploaded_file()`, `move_uploaded_file()` 참고

```php
<?php
$uploaddir = '/var/www/uploads/';
$uploadfile = $uploaddir . basename($_FILES['userfile']['name']);

echo '<pre>';
if (move_uploaded_file($_FILES['userfile']['tmp_name'], $uploadfile)) {
    echo "File is valid, and was successfully uploaded.\n";
} else {
    echo "Possible file upload attack!\n";
}

echo 'Here is some more debugging info:';
print_r($_FILES);

print "</pre>";

?>
```

- 업로드 파일 처리 로직은 받는 스크립트에서 구현해야 함
  - `size`로 너무 작거나 큰 파일 폐기
  - `type`으로 타입 기준에 맞지 않는 파일 폐기 가능하나, 클라이언트가 완전히 제어하는 값이므로 여러 검사 중 첫 단계로만 사용
  - `error` 코드에 따라 로직 분기
- 어떤 로직이든 임시 디렉터리의 파일은 삭제하거나 다른 곳으로 옮겨야 함
- 폼에서 파일을 선택하지 않으면 `size`는 0, `tmp_name`은 none
- 이동하거나 이름을 바꾸지 않은 파일은 요청 종료 시 임시 디렉터리에서 삭제됨

#### 파일 배열 업로드

```html
<form action="" method="post" enctype="multipart/form-data">
<p>Pictures:
<input type="file" name="pictures[]" />
<input type="file" name="pictures[]" />
<input type="file" name="pictures[]" />
<input type="submit" value="Send" />
</p>
</form>
```

```php
<?php
foreach ($_FILES["pictures"]["error"] as $key => $error) {
    if ($error == UPLOAD_ERR_OK) {
        $tmp_name = $_FILES["pictures"]["tmp_name"][$key];
        // basename() may prevent filesystem traversal attacks;
        // further validation/sanitization of the filename may be appropriate
        $name = basename($_FILES["pictures"]["name"][$key]);
        move_uploaded_file($tmp_name, "data/$name");
    }
}
?>
```

- 업로드 진행률 표시는 세션 업로드 진행률(Session Upload Progress, 5.4+)로 구현 가능

### 에러 메시지

> 원문: https://www.php.net/manual/en/features.file-upload.errors.php , https://www.php.net/manual/en/filesystem.constants.php

- PHP는 파일 배열의 `error` 항목(`$_FILES['userfile']['error']`)에 에러 코드를 넣음. 값은 `UPLOAD_ERR_*` 상수 중 하나

| 상수 | 값 | 의미 |
| --- | --- | --- |
| `UPLOAD_ERR_OK` | 0 | 에러 없음, 업로드 성공 |
| `UPLOAD_ERR_INI_SIZE` | 1 | php.ini의 `upload_max_filesize` 초과 |
| `UPLOAD_ERR_FORM_SIZE` | 2 | HTML 폼의 `MAX_FILE_SIZE` 초과 |
| `UPLOAD_ERR_PARTIAL` | 3 | 일부만 업로드됨 |
| `UPLOAD_ERR_NO_FILE` | 4 | 업로드된 파일 없음 |
| `UPLOAD_ERR_NO_TMP_DIR` | 6 | 임시 폴더 없음 |
| `UPLOAD_ERR_CANT_WRITE` | 7 | 디스크 쓰기 실패 |
| `UPLOAD_ERR_EXTENSION` | 8 | PHP 확장이 업로드를 중단함. 어떤 확장인지 알려주는 방법은 없으며 `phpinfo()`의 로드된 확장 목록 확인이 도움이 될 수 있음 |

### 흔한 함정

> 원문: https://www.php.net/manual/en/features.file-upload.common-pitfalls.php

- `MAX_FILE_SIZE`는 php.ini의 `upload_max_filesize`보다 큰 값을 지정할 수 없음. 기본값은 2MB
- 메모리 제한이 있으면 `memory_limit`을 충분히 크게 설정해야 할 수 있음
- `max_execution_time`이 너무 작으면 실행 시간을 초과할 수 있음
  - `max_execution_time`은 스크립트 자체 실행 시간에만 적용됨. `system()` 같은 시스템 호출, `sleep()`, DB 쿼리, 파일 업로드 과정에 걸린 시간 등은 포함되지 않음
- `max_input_time`은 파일 업로드를 포함한 입력 수신 최대 시간(초). 큰 파일·다중 파일·느린 연결에서는 기본값 `60`초를 넘을 수 있음
- `post_max_size`가 너무 작으면 큰 파일을 업로드할 수 없음
- `max_file_uploads`는 한 요청에서 업로드할 수 있는 최대 파일 수. 초과하면 `$_FILES`는 한도에 도달한 시점에 처리를 멈춤. 예: 10이면 `$_FILES`는 10개를 넘지 않음
- 어떤 파일을 다루는지 검증하지 않으면 사용자가 다른 디렉터리의 민감 정보에 접근할 수 있음
- 공백 등 특이한 문자가 포함된 파일 이름이 제대로 처리된다는 보장은 없음
- 같은 폼 변수에 일반 `input` 필드와 파일 업로드 필드를 섞을 수 없음(예: 둘 다 `foo[]`)

### 다중 파일 업로드

> 원문: https://www.php.net/manual/en/features.file-upload.multiple.php

- `input`마다 다른 `name`을 쓰거나, 여러 select·checkbox처럼 배열 제출 문법을 써서 정보를 자동으로 배열로 구성할 수 있음

```html
<form action="file-upload.php" method="post" enctype="multipart/form-data">
  Send these files:<br />
  <input name="userfile[]" type="file" /><br />
  <input name="userfile[]" type="file" /><br />
  <input type="submit" value="Send files" />
</form>
```

- 제출 시 `$_FILES['userfile']`, `$_FILES['userfile']['name']`, `$_FILES['userfile']['size']`가 배열로 초기화됨
  - `/home/test/review.html`, `/home/test/xwp.out`을 제출하면 `$_FILES['userfile']['name'][0]`은 `review.html`, `$_FILES['userfile']['name'][1]`은 `xwp.out`
  - `['tmp_name'][0]`, `['size'][0]`, `['type'][0]`도 마찬가지로 설정됨
- 즉 파일별 배열이 아니라 속성별 배열(`name`, `type`, `tmp_name`, `error`, `size` 각각의 인덱스 배열) 구조임
- `max_file_uploads`가 요청당 파일 수 한도로 동작하므로 폼이 이 한도를 넘지 않게 해야 함
- 디렉터리 전체 업로드(`webkitdirectory` 속성 + `full_path`)는 8.1+ 기능으로 생략함

### PUT 방식 지원

> 원문: https://www.php.net/manual/en/features.file-upload.put-method.php

- 일부 클라이언트가 서버에 파일을 저장할 때 쓰는 HTTP PUT 메서드를 지원함
- PUT 요청은 POST 업로드보다 단순함

```
PUT /path/filename.html HTTP/1.1
```

- 보통 원격 클라이언트가 이어지는 내용을 웹 트리의 `/path/filename.html`로 저장하겠다는 의미
- Apache나 PHP가 누구나 웹 트리의 파일을 덮어쓰게 자동으로 허용하면 안 되므로, 먼저 웹 서버에 특정 PHP 스크립트가 요청을 처리하도록 지정해야 함
  - Apache에서는 `Script` 지시어 사용. `<Directory>` 또는 `<VirtualHost>` 블록 안에 주로 둠

```
Script PUT /put.php
```

- 이 설정은 해당 컨텍스트의 URI에 대한 모든 PUT 요청을 `put.php` 스크립트로 보냄. 요청 대상 리소스는 저장할 파일 이름이 아니라 스크립트 자체여야 함
- 파일 복사 전에 검사·사용자 인증을 수행하는 것이 좋음

```php
<?php
/* PUT data comes in on the stdin stream */
$putdata = fopen("php://input", "r");

/* Open a file for writing */
$fp = fopen("myputfile.ext", "w");

/* Read the data 1 KB at a time
   and write to the file */
while ($data = fread($putdata, 1024))
  fwrite($fp, $data);

/* Close the streams */
fclose($fp);
fclose($putdata);
?>
```

## 연결 처리 (Connection handling)

> 원문: https://www.php.net/manual/en/features.connection-handling.php

- PHP 내부에서 연결 상태를 유지하며 4가지 상태가 있음

| 값 | 상태 |
| --- | --- |
| 0 | NORMAL |
| 1 | ABORTED |
| 2 | TIMEOUT |
| 3 | ABORTED and TIMEOUT |

- 정상 실행 중에는 NORMAL 상태
- 원격 클라이언트가 연결을 끊으면(보통 사용자가 STOP 버튼을 누름) ABORTED 플래그가 켜짐
- PHP 시간 제한(`set_time_limit()`)에 도달하면 TIMEOUT 플래그가 켜짐
- 클라이언트 연결 해제 시 스크립트 중단 여부
  - 기본 동작은 원격 클라이언트가 연결을 끊으면 스크립트를 중단함
  - php.ini의 `ignore_user_abort`, Apache `httpd.conf`의 `php_value ignore_user_abort`, `ignore_user_abort()` 함수로 변경 가능
  - 사용자 중단을 무시하도록 설정하지 않으면 스크립트가 종료됨
  - 예외: `register_shutdown_function()`으로 shutdown 함수를 등록한 경우, 다음 출력 시도 때 연결 중단을 감지하고 shutdown 함수를 호출함
  - shutdown 함수는 정상 종료 시에도 호출되므로, 연결 해제 시 다르게 처리하려면 `connection_aborted()`(중단되었으면 `true`)를 사용
- 내장 스크립트 타이머로도 종료될 수 있음
  - 기본 타임아웃 30초. php.ini `max_execution_time`, Apache `php_value max_execution_time`, `set_time_limit()`로 변경
  - 타이머 만료 시 스크립트가 중단되고, 등록된 shutdown 함수가 있으면 호출됨
  - shutdown 함수 안에서 `connection_status()`가 2를 반환하면 타임아웃이 원인
- ABORTED와 TIMEOUT은 동시에 활성화될 수 있음
  - 사용자 중단을 무시하도록 설정하면 PHP는 연결이 끊긴 사실을 기록하되 스크립트를 계속 실행함
  - 이후 시간 제한에 도달하면 중단되고 shutdown 함수가 호출되며, 이때 `connection_status()`는 3을 반환함

## 영구 DB 연결 (Persistent Database Connections)

> 원문: https://www.php.net/manual/en/features.persistent-connections.php

### 영구 연결이란

- 스크립트 실행이 끝나도 닫히지 않는 링크
- 영구 연결을 요청하면 PHP는 이전에 열린 동일한 영구 연결이 있는지 확인하고 있으면 재사용, 없으면 새로 생성함
- '동일한' 연결: 같은 호스트에 같은 사용자명·비밀번호(해당 시)로 연 연결
- 특정 연결을 요청하거나, 반환된 연결이 기존 것인지 새것인지 보장할 방법은 없음
  - 기존 연결이 모두 사용 중이거나, 별도 연결 풀을 가진 다른 워커가 요청을 처리할 수 있음
- 따라서 다음 용도로는 쓸 수 없음
  - 특정 DB 세션을 특정 웹 사용자에게 할당
  - 여러 요청에 걸친 큰 트랜잭션 생성
  - 한 요청에서 쿼리를 시작하고 다른 요청에서 결과 수집
- 영구 연결은 비영구 연결로 불가능했던 기능을 제공하지 않음

### 웹 요청

- CGI "래퍼" 방식: 요청마다 PHP 인터프리터 인스턴스가 생성·파괴되므로 SQL 서버 링크 등 자원이 매번 닫힘. 영구 연결의 이점이 없음
- PHP-FPM 또는 멀티프로세스 웹 서버(현재 Apache만)의 모듈 방식(가장 일반적)
  - 부모 프로세스가 실제 작업을 하는 자식 프로세스들을 조율함
  - 같은 클라이언트의 두 번째 요청이 다른 자식 프로세스에서 처리될 수 있음
  - 영구 연결이 열리면 같은 자식 프로세스가 처리하는 이후 페이지는 이미 맺어진 SQL 서버 연결을 재사용할 수 있음
- `phpinfo()`의 "Server API" 또는 웹 요청에서의 `PHP_SAPI` 값으로 방식을 확인 가능
  - "Apache 2 Handler" 또는 "FPM/FastCGI"면 같은 워커가 처리하는 요청 간에 영구 연결이 사용됨. 그 외에는 요청마다 유지되지 않음

### 명령줄 프로세스

- CLI는 스크립트마다 새 프로세스를 사용하므로 명령줄 스크립트 간에 영구 연결이 공유되지 않음. cron이나 명령 같은 일시적 스크립트에서는 가치가 없음
- 다만 많은 요청·작업을 처리하는 장기 실행 애플리케이션 서버에서는 유용할 수 있음

### 사용 이유

- SQL 서버 연결 생성 오버헤드가 클 때 유리함(DB 종류, 웹 서버와 같은 머신인지, 머신 부하 등에 따라 다름)
- 각 자식 프로세스는 연결이 필요한 페이지를 처리할 때마다가 아니라 수명 동안 한 번만 연결함
- 영구 연결을 여는 자식마다 자기 연결을 유지함. 예: 자식 20개가 영구 연결을 맺으면 서버에 20개의 별도 연결이 생김

### 단점: 연결 수 제한

- DB 동시 연결 한도가 16인데 바쁜 시점에 자식 17개가 연결을 시도하면 하나는 실패함
- 연결을 닫지 못하게 하는 버그(무한 루프 등)가 있으면 16개 연결이 금세 고갈될 수 있음
- 유휴 워커도 이전 요청에서 연 연결을 유지하므로 동시에 열린 연결 수가 늘어남. 트래픽 급증으로 워커가 많이 생기면 워커가 종료되거나 DB 서버가 연결을 닫을 때까지 연결이 남음
- DB 서버의 최대 연결 수가 웹 요청 워커 최대 수(+ cron, 관리용 연결 등)보다 커야 함
- 버려진·유휴 연결 처리(타임아웃)는 DB 문서 참고. 타임아웃이 길면 동시에 열린 영구 연결 수가 크게 늘 수 있음

### 단점: 연결 상태 유지

- 일부 DB 확장은 연결 재사용 시 자동 정리를 수행하고, 일부는 개발자에게 맡김
- 연결을 예상치 못한 상태로 남기는 변경
  - 선택된/기본 데이터베이스
  - 테이블 잠금
  - 커밋되지 않은 트랜잭션
  - 임시 테이블
  - 프로파일링 같은 연결별 설정·기능
- 정리되지 않은 테이블 잠금·트랜잭션은 다른 쿼리를 무기한 막거나 이후 재사용 시 예상치 못한 변경을 일으킬 수 있음
- 잘못된 DB가 선택된 상태면 이후 재사용 시 쿼리가 실패하거나(스키마가 비슷하면) 엉뚱한 DB에서 실행될 수 있음
- 임시 테이블을 정리하지 않으면 이후 요청에서 같은 테이블을 다시 만들 수 없음
- 정리는 클래스 소멸자나 `register_shutdown_function()`으로 구현 가능. 정리 기능을 포함한 커넥션 풀링 프록시도 고려 대상

### 결론

- 위 동작과 단점 때문에 충분한 검토 없이 영구 연결을 사용하면 안 됨
- 애플리케이션 변경과 DB 서버·웹 서버·PHP-FPM의 신중한 설정이 함께 필요함
- 대안: 연결 생성 오버헤드 원인 조사·해결(예: DB 서버의 역방향 DNS 조회 비활성화), 전용 커넥션 풀링 프록시
- 관련: `mysqli`의 영구 연결(`p:` 호스트 접두어), PDO 연결 관리(`PDO::ATTR_PERSISTENT`)

## 명령줄 사용 (Using PHP from the command line)

> 원문: https://www.php.net/manual/en/features.commandline.php

### 소개

- CLI SAPI는 PHP로 셸 애플리케이션을 개발하는 데 초점을 둠. CLI와 CGI는 많은 동작을 공유하지만 다른 SAPI임
- CLI SAPI는 `--enable-cli`로 기본 활성화, `./configure` 시 `--disable-cli`로 비활성화 가능
- 기본 `make`는 CGI와 CLI를 모두 빌드해 각각 `sapi/cgi/php-cgi`, `sapi/cli/php`에 둠
  - `make install` 시 configure 옵션에 따라 `{PREFIX}/bin/php`에 CLI 또는 CGI가 복사됨. 예: `--with-apxs`가 있으면 CLI가 복사됨
  - CGI 설치를 덮어쓰려면 `make install` 후 `make install-cli`, 또는 `--disable-cgi` 지정
- Windows에서는 CLI가 `php.exe`, CGI가 `php-cgi.exe`. `--enable-cli-win32`로 구성하면 콘솔 없이 출력하지 않는 `php-win.exe`도 배포됨
- 셸에서 `php -v`로 CGI인지 CLI인지 확인 가능. `php_sapi_name()` 함수, `PHP_SAPI` 상수도 참고
- `man php`로 Unix 매뉴얼 페이지 확인 가능

### 다른 SAPI와의 차이

> 원문: https://www.php.net/manual/en/features.commandline.differences.php

- CGI SAPI와 달리 출력에 헤더를 쓰지 않음
  - CLI는 기본 quiet 모드로 시작하며, `-q`, `--no-header`는 오래된 CGI 스크립트 호환을 위해 남아 있음
  - 작업 디렉터리를 스크립트 디렉터리로 바꾸지 않음(`-C`, `--no-chdir`는 호환용)
  - 에러 메시지는 HTML 형식이 아닌 일반 텍스트
- CLI SAPI가 덮어쓰는 php.ini 지시어(셸 환경에서 의미가 없는 것들)

| 지시어 | CLI 기본값 | 설명 |
| --- | --- | --- |
| `html_errors` | `false` | 셸에서 HTML 태그가 섞인 에러 메시지는 읽기 어려움 |
| `implicit_flush` | `true` | `print`, `echo` 등 출력을 버퍼에 담지 않고 즉시 표시. 출력 버퍼링은 여전히 사용 가능 |
| `max_execution_time` | 0 (무제한) | 셸에서는 다양한 용도로 오래 실행되는 경우가 많음 |
| `register_argc_argv` | `true` | CLI 스크립트는 항상 `argc`, `argv`에 접근 가능. `$argc`, `$argv`, `$_SERVER['argv']`로 사용 |
| `output_buffering` | `false` | 하드코딩되어 있지만 출력 버퍼링 함수는 사용 가능 |
| `max_input_time` | `false` | CLI는 GET, POST, 파일 업로드를 지원하지 않음 |

- 이 지시어들은 php.ini나 커스텀 ini 파일로 다른 값을 초기화할 수 없음(모든 설정 파일 파싱 이후 적용되기 때문). 런타임에는 변경 가능
- `$argv`, `$_SERVER['argv']` 존재는 CLI 실행의 신뢰할 만한 지표가 아님. `php_sapi_name()` 값을 확인해야 함

```php
<?php
if (php_sapi_name() === 'cli') {
    echo "This is being run from the command line!\n";
}
```

- 명령줄 스크립트에는 `ignore_user_abort` 설정 권장
- 셸 작업 편의를 위해 I/O 스트림 상수(`STDIN`, `STDOUT`, `STDERR`)를 정의함
- CLI는 현재 디렉터리를 실행 스크립트의 디렉터리로 바꾸지 않음

```php
<?php
// Our simple test application named test.php
echo getcwd(), "\n";
?>
```

- CGI 버전

```
$ pwd
/tmp

$ php -q another_directory/test.php
/tmp/another_directory
```

- CLI 버전

```
$ pwd
/tmp

$ php -f another_directory/test.php
/tmp
```

- CGI SAPI도 명령줄에서 `-C` 스위치로 CLI 동작을 따를 수 있음

### 명령줄 옵션

> 원문: https://www.php.net/manual/en/features.commandline.options.php

- `php -h`로 옵션 목록 확인

```
Usage: php [options] [-f] <file> [--] [args...]
   php [options] -r <code> [--] [args...]
   php [options] [-B <begin_code>] -R <code> [-E <end_code>] [--] [args...]
   php [options] [-B <begin_code>] -F <file> [-E <end_code>] [--] [args...]
   php [options] -- [args...]
   php [options] -a

  -a               Run interactively
  -c <path>|<file> Look for php.ini file in this directory
  -n               No php.ini file will be used
  -d foo[=bar]     Define INI entry foo with value 'bar'
  -e               Generate extended information for debugger/profiler
  -f <file>        Parse and execute <file>.
  -h               This help
  -i               PHP information
  -l               Syntax check only (lint)
  -m               Show compiled in modules
  -r <code>        Run PHP <code> without using script tags <?..?>
  -B <begin_code>  Run PHP <begin_code> before processing input lines
  -R <code>        Run PHP <code> for every input line
  -F <file>        Parse and execute <file> for every input line
  -E <end_code>    Run PHP <end_code> after processing all input lines
  -H               Hide any passed arguments from external tools.
  -S <addr>:<port> Run with built-in web server.
  -t <docroot>     Specify document root <docroot> for built-in web server.
  -s               Output HTML syntax highlighted source.
  -v               Version number
  -w               Output source with stripped comments and whitespace.

  args...          Arguments passed to script. Use -- args when first argument
                   starts with - or script is read from stdin

  --ini            Show configuration file names

  --rf <name>      Show information about function <name>.
  --rc <name>      Show information about class <name>.
  --re <name>      Show information about extension <name>.
  --rz <name>      Show information about Zend extension <name>.
  --ri <name>      Show configuration for extension <name>.
```

| 옵션 | 긴 옵션 | 설명 |
| --- | --- | --- |
| `-a` | `--interactive` | 대화형 실행 |
| `-c` | `--php-ini` | php.ini를 찾을 디렉터리 또는 커스텀 INI 파일 지정 |
| `-n` | `--no-php-ini` | php.ini 완전히 무시 |
| `-d` | `--define` | php.ini 설정 지시어 값 지정. `-d configuration_directive[=value]` |
| `-e` | `--profile-info` | 디버거/프로파일러용 확장 정보 모드 |
| `-f` | `--file` | 지정 파일 파싱·실행. `-f`는 생략 가능 |
| `-h`, `-?` | `--help`, `--usage` | 옵션 목록 출력 |
| `-i` | `--info` | `phpinfo()` 결과 출력 |
| `-l` | `--syntax-check` | 실행하지 않고 문법 검사만 수행. 정의되지 않은 함수 같은 실행 시점 fatal 에러는 찾지 못함 |
| `-m` | `--modules` | 내장·로드된 PHP 및 Zend 모듈 출력 |
| `-r` | `--run` | 명령줄에서 직접 PHP 코드 실행. `<?php`, `?>` 태그를 쓰면 파스 에러 |
| `-B` | `--process-begin` | stdin 처리 전 실행할 코드 |
| `-R` | `--process-code` | 입력 줄마다 실행할 코드. `$argn`(현재 줄), `$argi`(줄 번호) 사용 가능 |
| `-F` | `--process-file` | 입력 줄마다 실행할 파일 |
| `-E` | `--process-end` | 입력 처리 후 실행할 코드 |
| `-S` | `--server` | 내장 웹 서버 시작(5.4+) |
| `-t` | `--docroot` | 내장 웹 서버 문서 루트 지정(5.4+) |
| `-s` | `--syntax-highlight` | 구문 강조된 HTML 소스 출력 |
| `-v` | `--version` | SAPI 이름과 PHP·Zend 버전 출력 |
| `-w` | `--strip` | 주석과 공백을 제거한 소스 출력 |
| | `--ini` | 설정 파일 이름과 스캔 디렉터리 출력 |
| | `--rf`, `--rc`, `--re`, `--rz`, `--ri` | 함수·클래스·확장·Zend 확장 정보, 확장 설정 출력 |

- `-l`은 8.3 이전에는 파일 하나만 검사 가능. 실패 시 셸 반환 코드 `-1`
- `-r`, `-s`, `-w`, `-l`은 서로 조합 제한이 있음(`-s`, `-w`, `-l`은 `-r`과 함께 동작하지 않음)
- `-d` 예

```
# Omitting the value part will set the given configuration directive to "1"
$ php -d max_execution_time
        -r '$foo = ini_get("max_execution_time"); var_dump($foo);'
string(1) "1"

# Passing an empty value part will set the configuration directive to ""
php -d max_execution_time=
        -r '$foo = ini_get("max_execution_time"); var_dump($foo);'
string(0) ""

# The configuration directive will be set to anything passed after the '=' character
$  php -d max_execution_time=20
        -r '$foo = ini_get("max_execution_time"); var_dump($foo);'
string(2) "20"
$  php
        -d max_execution_time=doesntmakesense
        -r '$foo = ini_get("max_execution_time"); var_dump($foo);'
string(15) "doesntmakesense"
```

- `-r` 사용 시 셸 변수 치환 주의. 큰따옴표 안에서도 sh/bash가 변수를 치환하므로 작은따옴표를 써야 함

```
$ php -r "$foo = get_defined_constants();"
PHP Parse error:  syntax error, unexpected '=' in Command line code on line 1

Parse error: syntax error, unexpected '=' in Command line code on line 1
```

```
$ php -r '$foo = get_defined_constants(); var_dump($foo);'
array(370) {
  ["E_ERROR"]=>
  int(1)
  ["E_WARNING"]=>
  int(2)
  ["E_PARSE"]=>
  int(4)
  ["E_NOTICE"]=>
  int(8)
  ["E_CORE_ERROR"]=>
  [...]
```

- `-r` 모드에서는 `auto_prepend_file`, `auto_append_file` 같은 일부 설정이 무시됨. `-r`은 CGI SAPI에서는 사용 불가
- `-B`, `-R`, `-E`로 프로젝트 줄 수 세기

```
$ find my_proj | php -B '$l=0;' -R '$l += count(@file($argn));' -E 'echo "Total Lines: $l\n";'
Total Lines: 37328
```

### 스크립트 실행

> 원문: https://www.php.net/manual/en/features.commandline.usage.php

- CLI SAPI에 실행할 코드를 전달하는 세 가지 방법(서로 조합 불가)
  - 파일 실행: `php my_script.php` 또는 `php -f my_script.php`. 확장자가 `.php`일 필요 없음
  - 명령줄에서 직접 코드 전달: `php -r 'print_r(get_defined_constants());'`
  - 표준 입력으로 전달: `some_application | some_filter | php | sort -u > final_output.txt`
- 스크립트 인자는 전역 배열 `$argv`로 받음. 인덱스 0은 명령줄에서 호출한 스크립트 이름
  - `-r`로 실행하거나 stdin 파이프로 실행하면 `$argv[0]`은 7.2 이전(5.6/7.0) 기준 대시(`"-"`), 7.2+는 `"Standard input code"`
- `$argc`는 `$argv` 배열의 요소 수(스크립트에 전달된 인자 수가 아님)
- `-`로 시작하는 인자는 PHP 인터프리터가 먼저 처리하려 하므로 인자 목록 구분자 `--` 사용

```
# This will not execute the given code but will show the PHP usage
$ php -r 'var_dump($argv);' -h
Usage: php [options] [-f] <file> [args...]
[...]

# This will pass the '-h' argument to the script and prevent PHP from showing its usage
$ php -r 'var_dump($argv);' -- -h
array(2) {
  [0]=>
  string(1) "-"
  [1]=>
  string(2) "-h"
}
```

- Unix에서는 첫 줄을 `#!/usr/bin/php`(shebang)로 시작하고 실행 권한을 주면 셸 스크립트처럼 실행 가능. 이 경우 `-`로 시작하는 인자도 특별한 처리 없이 전달됨

```php
#!/usr/bin/php
<?php
var_dump($argv);
?>
```

```
$ chmod +x test
$ ./test -h -- foo
array(4) {
  [0]=>
  string(6) "./test"
  [1]=>
  string(2) "-h"
  [2]=>
  string(2) "--"
  [3]=>
  string(3) "foo"
}
```

- Windows에서는 `.php` 확장자를 `php.exe`에 연결하거나 배치 파일을 만들어 실행. shebang 줄은 Windows에서 PHP 주석으로 처리되어 문제없음

### I/O 스트림

> 원문: https://www.php.net/manual/en/features.commandline.io-streams.php

| 상수 | 설명 |
| --- | --- |
| `STDIN` | 이미 열린 `stdin` 스트림. `fopen('php://stdin', 'r')` 불필요 |
| `STDOUT` | 이미 열린 `stdout` 스트림. `fopen('php://stdout', 'w')` 불필요 |
| `STDERR` | 이미 열린 `stderr` 스트림. `fopen('php://stderr', 'w')` 불필요 |

```php
<?php
$line = trim(fgets(STDIN)); // reads one line from STDIN
fscanf(STDIN, "%d\n", $number); // reads number from STDIN
?>
```

```
php -r 'fwrite(STDERR, "stderr\n");'
```

- 스크립트 종료 시 자동으로 닫히므로 명시적으로 닫을 필요 없음
- PHP 스크립트를 `stdin`에서 읽는 경우 이 상수들은 사용할 수 없음

### 대화형 셸

> 원문: https://www.php.net/manual/en/features.commandline.interactive.php

- `--with-readline`으로 컴파일된 경우 `-a` 옵션으로 대화형 셸 제공(Windows는 7.1+에서 readline 확장 활성화 시)
- 함수, 상수, 클래스 이름, 변수, 정적 메서드 호출, 클래스 상수에 대한 탭 자동 완성 지원

```
$ php -a
Interactive shell

php > echo 5+8;
13
php > function addTwo($n)
php > {
php { return $n + 2;
php { }
php > var_dump(addtwo(2));
int(4)
php >
```

### 내장 웹 서버 (5.4+)

> 원문: https://www.php.net/manual/en/features.commandline.webserver.php

- 애플리케이션 개발을 돕기 위한 서버. 테스트나 통제된 환경의 데모에는 유용하지만 완전한 웹 서버가 아니며 공용 네트워크에서 사용하면 안 됨
- 단일 스레드 프로세스 하나로 동작하므로 요청이 블록되면 애플리케이션이 멈춤
  - 다중 워커(`PHP_CLI_SERVER_WORKERS` 환경 변수)는 7.4+
- URI 요청은 PHP를 시작한 현재 작업 디렉터리 기준으로 제공. `-t`로 문서 루트 지정 가능
- URI가 파일을 지정하지 않으면 해당 디렉터리의 `index.php` 또는 `index.html`을 반환. 없으면 상위 디렉터리로 올라가며 문서 루트까지 찾음. 찾으면 반환하고 `$_SERVER['PATH_INFO']`에 URI 나머지 부분을 설정. 못 찾으면 404
- 시작 시 명령줄에 PHP 파일을 주면 "라우터" 스크립트로 취급
  - 매 HTTP 요청 시작 시 실행됨
  - `false`를 반환하면 요청한 리소스를 그대로 반환, 아니면 스크립트 출력을 브라우저에 반환
- 표준 확장자(`.css`, `.gif`, `.html`, `.jpg`, `.js`, `.png`, `.svg`, `.txt`, `.xml` 등)에 대해 표준 MIME 타입을 반환함

```
$ cd ~/public_html
$ php -S localhost:8000
```

```
PHP 5.4.0 Development Server started at Thu Jul 21 10:43:28 2011
Listening on localhost:8000
Document root is /home/me/public_html
Press Ctrl-C to quit
```

- 문서 루트 지정

```
$ cd ~/public_html
$ php -S localhost:8000 -t foo/
```

- 라우터 스크립트: 이미지 요청은 그대로 표시하고 HTML 요청에는 "Welcome to PHP" 출력

```php
<?php
// router.php
if (preg_match('/\.(?:png|jpg|jpeg|gif)$/', $_SERVER["REQUEST_URI"])) {
    return false;    // serve the requested resource as-is.
} else { 
    echo "<p>Welcome to PHP</p>";
}
?>
```

```
$ php -S localhost:8000 router.php
```

- CLI 웹 서버 여부 확인: `php_sapi_name()`이 `'cli-server'`

```php
<?php
// router.php
if (php_sapi_name() == 'cli-server') {
    /* route static assets and return false */
}
/* go on with normal index.php operations */
?>
```

- 지원하지 않는 MIME 타입 처리

```php
<?php
// router.php
$path = pathinfo($_SERVER["SCRIPT_FILENAME"]);
if ($path["extension"] == "el") {
    header("Content-Type: text/x-script.elisp");
    readfile($_SERVER["SCRIPT_FILENAME"]);
}
else {
    return FALSE;
}
?>
```

- 원격 머신에서 접근: 모든 인터페이스의 8000 포트로 바인딩

```
$ php -S 0.0.0.0:8000
```

## 가비지 컬렉션 (Garbage Collection)

> 원문: https://www.php.net/manual/en/features.gc.php

- PHP 5.3에 도입된 가비지 컬렉션(GC) 메커니즘에 대한 설명
- 하위 항목: 참조 카운팅 기초, 순환 수집, 성능 고려 사항
- 원문은 PHP 5.x의 zval 구조를 기준으로 설명함. 7.0에서 zval 구조가 바뀌어(정수·부동소수 등 스칼라는 refcount를 갖지 않음) `xdebug_debug_zval()` 출력은 버전에 따라 다를 수 있음

### 참조 카운팅 기초

> 원문: https://www.php.net/manual/en/features.gc.refcounting-basics.php

- PHP 변수는 "zval" 컨테이너에 저장됨. zval은 타입과 값 외에 두 가지 정보를 가짐
  - `is_ref`: 변수가 "참조 집합"의 일부인지 나타내는 불리언. `&` 연산자로 만든 사용자 참조와 일반 변수를 구분함
  - `refcount`: 이 zval을 가리키는 변수 이름(심볼) 수
- 모든 심볼은 스코프마다 하나씩 있는 심볼 테이블에 저장됨. 메인 스크립트용 스코프와 함수·메서드별 스코프가 있음
- 상수 값으로 새 변수를 만들면 새 zval이 생성됨

```php
<?php
$a = "new string";
?>
```

- `is_ref`는 기본 `false`, `refcount`는 1. `refcount`가 1인 참조(`is_ref`가 `true`)는 참조가 아닌 것처럼 취급됨
- Xdebug의 `xdebug_debug_zval()`로 정보 확인 가능

```php
<?php
$a = "new string";
xdebug_debug_zval('a');
?>
```

```
a: (refcount=1, is_ref=0)='new string'
```

- 다른 변수에 대입하면 refcount 증가. 불필요하면 실제 컨테이너를 복사하지 않음

```php
<?php
$a = "new string";
$b = $a;
xdebug_debug_zval( 'a' );
?>
```

```
a: (refcount=2, is_ref=0)='new string'
```

- refcount가 0이 되면 컨테이너가 파괴됨. 심볼이 스코프를 벗어나거나(함수 종료 등) `unset()`되면 1 감소

```php
<?php
$a = "new string";
$c = $b = $a;
xdebug_debug_zval( 'a' );
$b = 42;
xdebug_debug_zval( 'a' );
unset( $c );
xdebug_debug_zval( 'a' );
?>
```

```
a: (refcount=3, is_ref=0)='new string'
a: (refcount=2, is_ref=0)='new string'
a: (refcount=1, is_ref=0)='new string'
```

#### 복합 타입

- 배열과 객체는 속성을 자체 심볼 테이블에 저장함. 아래 예제는 zval 3개(`a`, `meaning`, `number`)를 만듦

```php
<?php
$a = array( 'meaning' => 'life', 'number' => 42 );
xdebug_debug_zval( 'a' );
?>
```

```
a: (refcount=1, is_ref=0)=array (
   'meaning' => (refcount=1, is_ref=0)='life',
   'number' => (refcount=1, is_ref=0)=42
)
```

- 배열 자체를 자기 요소로 추가(참조 연산자 사용)

```php
<?php
$a = array( 'one' );
$a[] =& $a;
xdebug_debug_zval( 'a' );
?>
```

```
a: (refcount=2, is_ref=1)=array (
   0 => (refcount=1, is_ref=0)='one',
   1 => (refcount=2, is_ref=1)=...
)
```

- 이후 `unset($a)`하면 refcount가 2에서 1로 줄어듦

```
(refcount=1, is_ref=1)=array (
   0 => (refcount=1, is_ref=0)='one',
   1 => (refcount=1, is_ref=1)=...
)
```

#### 정리 문제

- 어떤 스코프의 심볼도 이 구조를 가리키지 않지만 배열 요소 "1"이 여전히 자기 자신을 가리키므로 정리할 수 없음 → 메모리 누수
- PHP는 요청 종료 시 정리하지만 그 전까지 메모리를 차지함
- 자식이 부모를 가리키는 파싱 알고리즘 등에서 흔하며, 객체는 항상 암묵적으로 "참조처럼" 쓰이므로 더 발생하기 쉬움
- 수천~수백만 번 발생하면 문제가 됨. 데몬 같은 장기 실행 스크립트나 대규모 단위 테스트에서 특히 문제

### 순환 수집

> 원문: https://www.php.net/manual/en/features.gc.collecting-cycles.php

- 전통적인 참조 카운팅은 순환 참조 누수를 해결하지 못함. PHP 5.3.0부터 "Concurrent Cycle Collection in Reference Counted Systems" 논문의 동기 알고리즘을 구현함
- 기본 규칙
  - refcount가 증가하면 여전히 사용 중이므로 쓰레기가 아님
  - refcount가 0이 되면 zval 해제 가능
  - 따라서 쓰레기 순환은 refcount가 0이 아닌 값으로 감소할 때만 생김
  - 순환 안에서 각 refcount를 1씩 줄여본 뒤 0이 되는 zval을 찾으면 쓰레기 부분을 알 수 있음
- 알고리즘
  - A: 가능한 루트(zval)를 "루트 버퍼"에 넣고 "보라색"으로 표시. 각 루트는 한 번만 들어감. 루트 버퍼가 가득 찰 때만 수집 시작
  - B: 모든 가능한 루트에서 깊이 우선 탐색으로 찾은 zval의 refcount를 1씩 감소(같은 zval을 두 번 감소하지 않도록 "회색" 표시)
  - C: 다시 깊이 우선 탐색으로 refcount 확인. 0이면 "흰색", 0보다 크면 감소를 되돌리고 "검은색"
  - D: 루트 버퍼를 돌며 루트를 제거하고 "흰색" zval을 해제
- 설정
  - GC는 기본으로 켜져 있음. php.ini `zend.enable_gc`로 변경
  - GC가 켜져 있으면 루트 버퍼가 가득 찰 때마다 순환 탐지 알고리즘 실행
  - 루트 버퍼 크기는 고정 10,000(`Zend/zend_gc.c`의 `GC_THRESHOLD_DEFAULT` 수정 후 재컴파일로 변경 가능)
  - GC를 꺼도 가능한 루트는 항상 루트 버퍼에 기록됨(켜짐 여부를 매번 확인하는 것보다 기록이 빠르기 때문)
  - GC가 꺼진 상태에서 루트 버퍼가 가득 차면 이후 가능한 루트는 기록되지 않아 분석되지 않음 → 순환의 일부였다면 누수
- 함수
  - `gc_enable()` / `gc_disable()`: 설정 변경과 같은 효과
  - `gc_collect_cycles()`: 루트 버퍼가 차지 않아도 강제로 순환 수집. 수집한 순환 수 반환
- 시간 민감 구간에서 GC를 끌 수 있으나 누수 위험이 있으므로, `gc_disable()` 직전에 `gc_collect_cycles()`를 호출해 버퍼를 비우는 것이 좋음

### 성능 고려 사항

> 원문: https://www.php.net/manual/en/features.gc.performance-considerations.php

- 가능한 루트 기록 자체는 5.2 대비 약간 느리지만, 5.3의 다른 런타임 개선으로 체감되지 않음
- 성능 영향은 메모리 사용 감소와 GC 실행 시 지연 두 가지

#### 메모리 사용 감소

```php
<?php
class Foo
{
    public $var = '3.14159265359';
    public $self;
}

$baseMemory = memory_get_usage();

for ( $i = 0; $i <= 100000; $i++ )
{
    $a = new Foo;
    $a->self = $a;
    if ( $i % 500 === 0 )
    {
        echo sprintf( '%8d: ', $i ), memory_get_usage() - $baseMemory, "\n";
    }
}
?>
```

- 객체 속성이 자기 자신을 가리키게 만들고, 다음 반복에서 `$a`를 재할당하면 누수가 발생함
- 루트 버퍼가 10,000번 반복 후 가득 차면 GC가 동작해 해당 메모리를 해제함. 5.3의 최대 메모리 사용량은 약 9MB, 5.2는 계속 증가함

#### 실행 지연

```php
<?php
class Foo
{
    public $var = '3.14159265359';
    public $self;
}

for ( $i = 0; $i <= 1000000; $i++ )
{
    $a = new Foo;
    $a->self = $a;
}

echo memory_get_peak_usage(), "\n";
?>
```

```
time php -dzend.enable_gc=0 -dmemory_limit=-1 -n example2.php
# and
time php -dzend.enable_gc=1 -dmemory_limit=-1 -n example2.php
```

- 원문 측정: GC 끔 약 10.7초, 켬 약 11.4초로 약 7% 느려짐. 대신 최대 메모리는 931MB → 10MB로 98% 감소
- GC 내부 통계는 `CFLAGS=-DGC_BENCH=1`로 재컴파일하면 실행 종료 시 출력됨(Runs, Collected, Root buffer length/peak 등)

#### 결론

- GC는 순환 수집 알고리즘이 실제로 실행될 때만 느려지며, 일반적인 작은 스크립트에는 성능 영향이 없음
- 순환 수집이 실행되는 경우에도 메모리 감소로 서버에서 더 많은 스크립트를 동시에 실행할 수 있음
- 긴 테스트 스위트, 데몬 스크립트처럼 오래 실행되는 스크립트에서 이점이 가장 큼
