# PHP 5.6에서 7.0으로 이전

- 배경: PHP 5.6 + CakePHP 2.5 + ext-mcrypt 레거시 서비스의 7.0+ 이전 검토용 노트
- 구성
  - 1부: PHP 5.6.x → 7.0.x 마이그레이션 가이드 전체 번역
  - 2부: PHP 5.5.x → 5.6.x 마이그레이션 가이드 전체 번역 (5.6 코드베이스가 실제로 5.6 동작을 전제하는지 확인용)
  - 3부: mcrypt 확장의 상태 (7.1 deprecated, 7.2 코어 제거)
  - 4부: 5.6 레거시 코드 기준 이전 체크리스트

---

# 1부. PHP 5.6.x → PHP 7.0.x

## Migrating from PHP 5.6.x to PHP 7.0.x

> 원문: https://www.php.net/manual/en/migration70.php

- 목차: 하위 호환성이 깨지는 변경, 새 기능, deprecated 기능, 변경된 함수, 새 함수, 새 클래스와 인터페이스, 새 전역 상수, SAPI 모듈 변경, 제거된 확장과 SAPI, 기타 변경 (아래 순서대로 각 절로 정리)
- PHP 7.0은 새 메이저 버전이지만 이전 과정을 최대한 수월하게 만들려는 노력이 들어감
- 이번 릴리스는 주로 이전 버전에서 deprecated된 기능 제거와 언어 일관성 개선에 초점을 둠
- 고려해야 할 몇 가지 비호환 사항과 새 기능이 있음
- 운영 환경에서 PHP 버전을 바꾸기 전에 반드시 코드를 테스트해야 함

## 하위 호환성이 깨지는 변경

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

### 에러와 예외 처리 변경

- PHP 7에서 많은 fatal error와 recoverable fatal error가 예외로 바뀜
- 이 에러 예외들은 `Error` 클래스를 상속하고, `Error` 클래스는 `Throwable` 인터페이스를 구현함
  - `Throwable`: 모든 예외가 상속하는 새 기반 인터페이스
- 결과적으로 커스텀 에러 핸들러가 더 이상 호출되지 않을 수 있음. 에러 대신 예외가 던져질 수 있기 때문임
  - 잡히지 않은 `Error` 예외는 새로운 fatal error를 발생시킴
- PHP의 에러 동작에 대한 더 자세한 설명은 Throwable errors 페이지(language.error-handling.throwable) 참고. 이 마이그레이션 가이드는 하위 호환성에 영향을 주는 변경만 나열함

#### set_exception_handler()가 더 이상 Exception 객체만 받는다고 보장되지 않음

- `set_exception_handler()`로 등록한 예외 핸들러에 `Exception` 타입 선언을 쓴 코드는 `Error` 객체가 던져질 때 fatal error를 일으킴
- 핸들러가 PHP 5와 7 양쪽에서 동작해야 한다면 핸들러의 타입 선언을 제거해야 함
- PHP 7 전용으로 이전하는 코드라면 `Exception` 타입 선언을 `Throwable`로 바꾸기만 하면 됨

```php
<?php
// PHP 5 era code that will break.
function handler(Exception $e) { /* ... */ }
set_exception_handler('handler');

// PHP 5 and 7 compatible.
function handler($e) { /* ... */ }

// PHP 7 only.
function handler(Throwable $e) { /* ... */ }
?>
```

#### 내부 클래스 생성자는 실패 시 항상 예외를 던짐

- 이전에는 일부 내부 클래스가 생성자 실패 시 `null` 또는 사용할 수 없는 객체를 반환했음
- 이제 모든 내부 클래스는 이 경우 `Exception`을 던짐. 사용자 클래스가 원래 해야 했던 방식과 동일함

#### 파싱 에러는 ParseError를 던짐

- 파서 에러는 이제 `ParseError` 객체를 던짐
- `eval()`의 에러 처리에는 이 에러를 처리할 수 있는 `catch` 블록이 포함되어야 함

#### E_STRICT 알림의 심각도 변경

- 모든 `E_STRICT` 알림이 다른 레벨로 재분류됨
- `E_STRICT` 상수 자체는 유지되므로 `error_reporting(E_ALL|E_STRICT)` 같은 호출은 에러를 일으키지 않음

| 상황 | 새 레벨/동작 |
|----|----|
| 리소스로 인덱싱 (Indexing by a resource) | `E_NOTICE` |
| 추상 정적 메서드 (Abstract static methods) | 알림 제거, 에러 발생 안 함 |
| 생성자 "재정의" ("Redefining" a constructor) | 알림 제거, 에러 발생 안 함 |
| 상속 시 시그니처 불일치 (Signature mismatch during inheritance) | `E_WARNING` |
| 사용한 두 트레이트에 동일한(호환되는) 프로퍼티 | 알림 제거, 에러 발생 안 함 |
| 정적 프로퍼티에 비정적으로 접근 | `E_NOTICE` |
| 참조로는 변수만 대입해야 함 (Only variables should be assigned by reference) | `E_NOTICE` |
| 참조로는 변수만 전달해야 함 (Only variables should be passed by reference) | `E_NOTICE` |
| 비정적 메서드를 정적으로 호출 | `E_DEPRECATED` |

- 주의(7.0): 상속 시 시그니처 불일치가 `E_WARNING`으로 올라가므로, 5.6에서 `E_STRICT`를 꺼두고 무시하던 코드는 로그에 경고가 쏟아질 수 있음

### 변수 처리 변경

- PHP 7은 소스 파일을 파싱할 때 추상 구문 트리(AST)를 사용함
- 이전 버전 파서의 한계 때문에 불가능했던 언어 개선이 많이 가능해졌지만, 일관성을 위해 몇몇 특수 케이스가 제거되어 하위 호환성이 깨짐
- 해당 케이스는 아래와 같음

#### 간접 변수, 프로퍼티, 메서드 처리 변경 (uniform variable syntax)

- 변수, 프로퍼티, 메서드에 대한 간접 접근은 이제 엄격하게 왼쪽에서 오른쪽 순서로 평가됨. 이전에는 여러 특수 케이스가 섞여 있었음
- 평가 순서 변화는 아래 표와 같음

| 표현식 | PHP 5 해석 | PHP 7 해석 |
|-----------------------|-------------------------|-------------------------|
| `$$foo['bar']['baz']` | `${$foo['bar']['baz']}` | `($$foo)['bar']['baz']` |
| `$foo->$bar['baz']`   | `$foo->{$bar['baz']}`   | `($foo->$bar)['baz']`   |
| `$foo->$bar['baz']()` | `$foo->{$bar['baz']}()` | `($foo->$bar)['baz']()` |
| `Foo::$bar['baz']()`  | `Foo::{$bar['baz']}()`  | `(Foo::$bar)['baz']()`  |

- 이전의 오른쪽→왼쪽 평가 순서에 의존하던 코드는 중괄호로 해당 평가 순서를 명시하도록 다시 작성해야 함 (표의 가운데 열 참고)
  - 이렇게 쓰면 PHP 7.x와의 상위 호환, PHP 5.x와의 하위 호환을 모두 유지함
- `global` 키워드도 영향을 받음. 필요하면 중괄호 문법으로 이전 동작을 흉내 낼 수 있음

```php
<?php
function f() {
    // Valid in PHP 5 only.
    global $$foo->bar;

    // Valid in PHP 5 and 7.
    global ${$foo->bar};
}
?>
```

- 주의(7.0): 이 변경은 문법 에러 없이 조용히 다른 값을 참조하게 되는 경우가 많으므로 `$$`, `->$`, `::$` 패턴을 grep으로 찾아 중괄호를 명시하는 편이 안전함

#### list() 처리 변경

##### list()가 더 이상 역순으로 대입하지 않음

- `list()`는 이제 변수가 정의된 순서대로 값을 대입함. 이전에는 역순이었음
- 일반적으로 `list()`를 배열 `[]` 연산자와 함께 쓰는 경우에만 영향이 있음

```php
<?php
list($a[], $a[], $a[]) = [1, 2, 3];
var_dump($a);
?>
```

- PHP 5에서의 출력

```text
array(3) {
  [0]=>
  int(3)
  [1]=>
  int(2)
  [2]=>
  int(1)
}
```

- PHP 7에서의 출력

```text
array(3) {
  [0]=>
  int(1)
  [1]=>
  int(2)
  [2]=>
  int(3)
}
```

- 일반적으로 `list()` 대입이 일어나는 순서에 의존하지 않는 것을 권장함. 구현 세부 사항이라 앞으로 다시 바뀔 수 있음

##### 빈 list() 대입 제거

- `list()` 구문은 더 이상 비어 있을 수 없음. 다음은 모두 허용되지 않음

```php
<?php
list() = $a;
list(,,) = $a;
list($x, list(), $y) = $a;
?>
```

##### list()로 문자열을 풀 수 없음

- `list()`로 더 이상 문자열 변수를 풀 수 없음. 대신 `str_split()`을 사용해야 함

#### 참조 대입 중 자동 생성된 원소의 배열 순서 변경

- 참조 대입에서 원소를 참조함으로써 자동 생성된 경우, 배열 원소의 순서가 바뀜

```php
<?php
$array = [];
$array["a"] =& $array["b"];
$array["b"] = 1;
var_dump($array);
?>
```

- PHP 5에서의 출력

```text
array(2) {
  ["b"]=>
  &int(1)
  ["a"]=>
  &int(1)
}
```

- PHP 7에서의 출력

```text
array(2) {
  ["a"]=>
  &int(1)
  ["b"]=>
  &int(1)
}
```

#### 함수 인자를 감싼 괄호가 더 이상 동작에 영향을 주지 않음

- PHP 5에서는 참조로 전달되는 함수 인자를 불필요한 괄호로 감싸면 strict standards 경고를 숨길 수 있었음
- 이제 경고가 항상 발생함

```php
<?php
function getArray() {
    return [1, 2, 3];
}

function squareArray(array &$a) {
    foreach ($a as &$v) {
        $v **= 2;
    }
}

// Generates a warning in PHP 7.
squareArray((getArray()));
?>
```

- 출력

```text
Notice: Only variables should be passed by reference in /tmp/test.php on line 13
```

### foreach 변경

- `foreach` 제어 구조의 동작에 작은 변경이 있음. 주로 내부 배열 포인터 처리와, 순회 중인 배열을 수정하는 경우에 관한 것임

#### foreach가 더 이상 내부 배열 포인터를 바꾸지 않음

- PHP 7 이전에는 `foreach`로 배열을 순회하는 동안 내부 배열 포인터가 변경되었음
- 이제는 그렇지 않음

```php
<?php
$array = [0, 1, 2];
foreach ($array as &$val) {
    var_dump(current($array));
}
?>
```

- PHP 5에서의 출력

```text
int(1)
int(2)
bool(false)
```

- PHP 7에서의 출력

```text
int(0)
int(0)
int(0)
```

- 주의(7.0): `foreach` 안팎에서 `current()`, `key()`, `next()` 등으로 포인터 위치를 읽는 코드는 결과가 달라짐

#### 값에 의한 foreach는 배열의 복사본 위에서 동작함

- 기본인 값(by-value) 모드에서 `foreach`는 이제 배열 자체가 아니라 순회 대상 배열의 복사본 위에서 동작함
- 순회 중에 배열을 변경해도 순회되는 값에는 영향을 주지 않음

#### 참조에 의한 foreach의 순회 동작 개선

- 참조(by-reference)로 순회할 때 `foreach`는 순회 중 배열에 가해진 변경을 더 잘 추적함
- 예를 들어 순회 중 배열에 원소를 추가하면 추가된 값도 순회됨

```php
<?php
$array = [0];
foreach ($array as &$val) {
    var_dump($val);
    $array[1] = 1;
}
?>
```

- PHP 5에서의 출력

```text
int(0)
```

- PHP 7에서의 출력

```text
int(0)
int(1)
```

#### Traversable이 아닌 객체의 순회

- Traversable이 아닌 객체를 순회하면 이제 참조에 의한 배열 순회와 같은 동작을 함
- 따라서 순회 중 배열 수정에 대한 개선된 동작이, 객체에 프로퍼티를 추가하거나 제거하는 경우에도 적용됨

### 정수 처리 변경

#### 잘못된 8진수 리터럴

- 이전에는 잘못된 숫자가 포함된 8진수 리터럴이 조용히 잘렸음 (`0128`이 `012`로 처리됨)
- 이제 잘못된 8진수 리터럴은 파싱 에러를 일으킴

#### 음수 비트 시프트

- 음수만큼의 비트 시프트는 이제 `ArithmeticError`를 던짐

```php
<?php
var_dump(1 >> -1);
?>
```

- PHP 5에서의 출력

```text
int(0)
```

- PHP 7에서의 출력

```text
Fatal error: Uncaught ArithmeticError: Bit shift by negative number in /tmp/test.php:2
Stack trace:
#0 {main}
  thrown in /tmp/test.php on line 2
```

#### 범위를 벗어난 비트 시프트

- int의 비트 폭을 넘는 비트 시프트(어느 방향이든)는 항상 0이 됨
- 이전에는 이런 시프트의 동작이 아키텍처에 따라 달랐음

#### 0으로 나누기 변경

- 이전: 나누기(`/`)나 나머지(`%`) 연산자의 제수로 0을 쓰면 `E_WARNING`이 발생하고 `false`를 반환했음
- 이제
  - 나누기 연산자는 IEEE 754에 따라 +INF, -INF, NAN 중 하나의 float를 반환함
  - 나머지 연산자의 `E_WARNING`은 제거되고 `DivisionByZeroError` 예외를 던짐

```php
<?php
var_dump(3/0);
var_dump(0/0);
var_dump(0%0);
?>
```

- PHP 5에서의 출력

```text
Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)
```

- PHP 7에서의 출력

```text
Warning: Division by zero in %s on line %d
float(INF)

Warning: Division by zero in %s on line %d
float(NAN)

PHP Fatal error:  Uncaught DivisionByZeroError: Modulo by zero in %s line %d
```

- 주의(7.0): 나눗셈 결과를 `=== false`로 검사해 0 나누기를 판단하던 코드는 더 이상 동작하지 않음

### 문자열 처리 변경

#### 16진수 문자열은 더 이상 숫자로 간주되지 않음

- 16진수가 담긴 문자열은 더 이상 숫자(numeric)로 간주되지 않음

```php
<?php
var_dump("0x123" == "291");
var_dump(is_numeric("0x123"));
var_dump("0xe" + "0x1");
var_dump(substr("foo", "0x1"));
?>
```

- PHP 5에서의 출력

```text
bool(true)
bool(true)
int(15)
string(2) "oo"
```

- PHP 7에서의 출력

```text
bool(false)
bool(false)
int(0)

Notice: A non well formed numeric value encountered in /tmp/test.php on line 5
string(3) "foo"
```

- 문자열에 16진수가 들어 있는지 검사하고 int로 변환하려면 `filter_var()`를 쓸 수 있음

```php
<?php
$str = "0xffff";
$int = filter_var($str, FILTER_VALIDATE_INT, FILTER_FLAG_ALLOW_HEX);
if (false === $int) {
    throw new Exception("Invalid integer!");
}
var_dump($int); // int(65535)
?>
```

#### `\u{`가 에러를 일으킬 수 있음

- 새 유니코드 코드포인트 이스케이프 문법이 추가되면서, 리터럴 `\u{` 뒤에 잘못된 시퀀스가 오는 문자열은 fatal error를 일으킴
- 이를 피하려면 앞의 백슬래시를 이스케이프해야 함

### 제거된 함수

#### call_user_method()와 call_user_method_array()

- PHP 4.1.0에서 `call_user_func()`, `call_user_func_array()`로 대체되며 deprecated된 함수들임
- 가변 함수(variable functions)나 `...` 연산자 사용도 고려할 수 있음

#### 모든 ereg* 함수

- 모든 `ereg` 함수가 제거됨. 대안으로 PCRE를 권장함

#### mcrypt 별칭

- deprecated였던 `mcrypt_generic_end()` 함수가 제거됨. `mcrypt_generic_deinit()`을 사용해야 함
- deprecated였던 `mcrypt_ecb()`, `mcrypt_cbc()`, `mcrypt_cfb()`, `mcrypt_ofb()` 함수가 제거됨
  - 대신 `mcrypt_decrypt()`에 적절한 `MCRYPT_MODE_*` 상수를 넘겨 사용해야 함
- 주의(7.0): 7.0에서 제거된 것은 위 별칭뿐이고 mcrypt 확장 자체는 7.0에 남아 있음. 확장 자체의 상태는 3부 참고

#### 모든 ext/mysql 함수

- 모든 ext/mysql 함수가 제거됨
- 다른 MySQL API 선택에 대해서는 "Choosing a MySQL API" 문서 참고

#### 모든 ext/mssql 함수

- 모든 `ext/mssql` 함수가 제거됨
- 대안: PDO_SQLSRV, PDO_ODBC, SQLSRV, Unified ODBC API

#### intl 별칭

- deprecated였던 `datefmt_set_timezone_id()`와 `IntlDateFormatter::setTimeZoneID()` 별칭이 제거됨
- 각각 `datefmt_set_timezone()`, `IntlDateFormatter::setTimeZone()`을 사용해야 함

#### set_magic_quotes_runtime()

- `set_magic_quotes_runtime()`과 그 별칭인 `magic_quotes_runtime()`이 제거됨
- PHP 5.3.0에서 deprecated되었고, PHP 5.4.0에서 magic quotes가 제거되면서 사실상 동작하지 않았음

#### set_socket_blocking()

- deprecated였던 `set_socket_blocking()` 별칭이 제거됨. `stream_set_blocking()`을 사용해야 함

#### PHP-FPM에서의 dl()

- PHP-FPM에서는 더 이상 `dl()`을 사용할 수 없음
- CLI와 embed SAPI에서는 계속 동작함

#### GD Type1 함수

- GD 확장에서 PostScript Type1 폰트 지원이 제거되어 다음 함수가 제거됨
  - `imagepsbbox()`, `imagepsencodefont()`, `imagepsextendfont()`, `imagepsfreefont()`, `imagepsloadfont()`, `imagepsslantfont()`, `imagepstext()`
- 대신 TrueType 폰트와 관련 함수 사용을 권장함

### 제거된 INI 지시자

#### 제거된 기능

- 연관 기능이 제거되어 다음 INI 지시자도 제거됨: `always_populate_raw_post_data`, `asp_tags`

#### xsl.security_prefs

- `xsl.security_prefs` 지시자가 제거됨
- 대신 프로세서별로 보안 설정을 제어하도록 `XsltProcessor::setSecurityPrefs()` 메서드를 호출해야 함

### 기타 하위 호환성이 깨지는 변경

#### new 객체를 참조로 대입할 수 없음

- `new` 문의 결과를 더 이상 변수에 참조로 대입할 수 없음

```php
<?php
class C {}
$c =& new C;
?>
```

- PHP 5에서의 출력

```text
Deprecated: Assigning the return value of new by reference is deprecated in /tmp/test.php on line 3
```

- PHP 7에서의 출력

```text
Parse error: syntax error, unexpected 'new' (T_NEW) in /tmp/test.php on line 3
```

- 주의(7.0): 파싱 에러이므로 해당 파일 전체가 로드되지 않음. PHP 4 시절 코드나 오래된 라이브러리에 `=& new`가 남아 있는지 확인 필요

#### 사용할 수 없는 클래스, 인터페이스, 트레이트 이름

- 다음 이름은 클래스, 인터페이스, 트레이트 이름으로 쓸 수 없음
  - `bool`, `int`, `float`, `string`, `null`, `true`, `false`
- 또한 다음 이름은 사용하지 않아야 함. PHP 7.0에서 에러를 일으키지는 않지만 미래를 위해 예약되어 있으므로 deprecated로 간주해야 함
  - `resource`, `object`, `mixed`, `numeric`
- 참고: 이 중 `object`는 7.2에서, `mixed`는 8.0에서 실제 타입으로 도입됨
- 주의(7.0): PHP의 클래스 이름은 대소문자를 구분하지 않으므로 `String`, `Int`, `Float`, `Bool`, `Null` 같은 이름도 해당함

#### ASP 태그와 script PHP 태그 제거

- ASP 태그와 script 태그로 PHP 코드를 구분하는 기능이 제거됨. 해당 태그는 다음과 같음

| 여는 태그 | 닫는 태그 |
|---------------------------|-------------|
| `<%`                      | `%>`        |
| `<%=`                     | `%>`        |
| `<script language="php">` | `</script>` |

#### 비호환 컨텍스트에서의 호출 제거

- PHP 5.6에서 deprecated되었던, 비호환 컨텍스트에서 비정적 메서드를 정적으로 호출하는 경우의 동작이 바뀜
- 이제 호출된 메서드에서 `$this`가 정의되지 않으며 deprecation 경고가 발생함

```php
<?php
class A {
    public function test() { var_dump($this); }
}

// Note: Does NOT extend A
class B {
    public function callNonStaticMethodOfA() { A::test(); }
}

(new B)->callNonStaticMethodOfA();
?>
```

- PHP 5.6에서의 출력

```text
Deprecated: Non-static method A::test() should not be called statically, assuming $this from incompatible context in /tmp/test.php on line 8
object(B)#1 (0) {
}
```

- PHP 7에서의 출력

```text
Deprecated: Non-static method A::test() should not be called statically in /tmp/test.php on line 8

Notice: Undefined variable: this in /tmp/test.php on line 3
NULL
```

#### yield가 우결합 연산자가 됨

- `yield` 구문은 더 이상 괄호가 필요하지 않음
- 우결합(right associative) 연산자로 바뀌었고 우선순위는 `print`와 `=>` 사이임
- 이로 인해 동작이 바뀔 수 있음

```php
<?php
echo yield -1;
// Was previously interpreted as
echo (yield) - 1;
// And is now interpreted as
echo yield (-1);

yield $foo or die;
// Was previously interpreted as
yield ($foo or die);
// And is now interpreted as
(yield $foo) or die;
?>
```

- 괄호를 사용해 모호함을 없앨 수 있음

#### 같은 이름의 매개변수를 여러 개 가질 수 없음

- 같은 이름의 함수 매개변수를 두 개 이상 정의할 수 없음
- 예를 들어 다음 함수는 `E_COMPILE_ERROR`를 일으킴

```php
<?php
function foo($a, $b, $unused, $unused) {
    //
}
?>
```

#### 인자를 검사하는 함수가 *현재* 매개변수 값을 보고함

- `func_get_arg()`, `func_get_args()`, `debug_backtrace()`, 예외 백트레이스는 더 이상 매개변수에 전달된 원래 값을 보고하지 않음
- 대신 (수정되었을 수 있는) 현재 값을 제공함

```php
<?php
function foo($x) {
    $x++;
    var_dump(func_get_arg(0));
}
foo(1);?>
```

- PHP 5에서의 출력

```text
1
```

- PHP 7에서의 출력

```text
2
```

#### switch 문에 default 블록을 여러 개 둘 수 없음

- switch 문에 default 블록을 두 개 이상 정의할 수 없음
- 예를 들어 다음 switch 문은 `E_COMPILE_ERROR`를 일으킴

```php
<?php
switch (1) {
    default:
    break;
    default:
    break;
}
?>
```

#### $HTTP_RAW_POST_DATA 제거

- `$HTTP_RAW_POST_DATA`는 더 이상 사용할 수 없음
- 대신 `php://input` 스트림을 사용해야 함

#### INI 파일의 # 주석 제거

- INI 파일에서 `#`으로 시작하는 주석 지원이 제거됨. 대신 `;`(세미콜론)를 사용해야 함
- `php.ini`뿐 아니라 `parse_ini_file()`, `parse_ini_string()`이 처리하는 파일에도 적용됨

#### JSON 확장이 JSOND로 교체됨

- JSON 확장이 JSOND로 교체되면서 세 가지 작은 BC break가 생김
  - 숫자는 소수점으로 끝나면 안 됨 (`34.`는 `34.0` 또는 `34`로 바꿔야 함)
  - 지수 표기법에서 `e` 지수가 소수점 바로 뒤에 오면 안 됨 (`3.e3`는 `3.0e3` 또는 `3e3`로 바꿔야 함)
  - 빈 문자열은 더 이상 유효한 JSON으로 간주되지 않음

#### 오버플로 시 내부 함수 실패

- 이전에는 float를 정수로 변환할 때 float가 정수로 표현하기에 너무 크면 내부 함수가 조용히 잘라냈음
- 이제는 `E_WARNING`이 발생하고 `null`을 반환함

#### 커스텀 세션 핸들러 반환값 수정

- 커스텀 세션 핸들러가 구현한 술어(predicate) 함수가 `false` 또는 `-1`을 반환하면 fatal error가 됨
- 이 함수들이 boolean, `-1`, `0` 이외의 값을 반환하면 실패하고 `E_WARNING`이 발생함

#### 같은 값으로 비교되는 원소의 정렬 순서

- 내부 정렬 알고리즘이 개선되어, 같다고 비교되는 원소들의 정렬 순서가 이전과 다를 수 있음
- 참고: 같다고 비교되는 원소의 순서에 의존하지 말 것. 언제든 바뀔 수 있음

#### 잘못된 위치의 break와 continue

- 루프나 `switch` 제어 구조 밖의 `break`, `continue` 문이 이제 런타임이 아니라 컴파일 타임에 감지되어 `E_COMPILE_ERROR`를 일으킴

#### break와 continue의 인자로 상수 사용 불가

- `break`, `continue` 문의 인자로 상수를 쓸 수 없으며 `E_COMPILE_ERROR`를 일으킴

#### Mhash가 더 이상 별도 확장이 아님

- Mhash 확장이 Hash 확장에 완전히 통합됨
- 따라서 `extension_loaded()`로 Mhash 지원을 감지할 수 없음. 대신 `function_exists()`를 사용해야 함
- Mhash는 `get_loaded_extensions()` 및 관련 기능에서도 더 이상 보고되지 않음

#### declare(ticks)

- `declare(ticks)` 지시자가 더 이상 다른 컴파일 단위로 새어 나가지 않음

## 새 기능

> 원문: https://www.php.net/manual/en/migration70.new-features.php

### 스칼라 타입 선언

- 스칼라 타입 선언은 강제 변환(coercive, 기본)과 엄격(strict) 두 가지 방식이 있음
- 이제 매개변수에 다음 타입을 (강제 변환 또는 엄격하게) 강제할 수 있음
  - 문자열(`string`), 정수(`int`), 부동소수점 수(`float`), 불리언(`bool`)
- PHP 5에서 도입된 다른 타입(클래스 이름, 인터페이스, `array`, `callable`)을 보강함

```php
<?php
// Coercive mode
function sumOfInts(int ...$ints)
{
    return array_sum($ints);
}

var_dump(sumOfInts(2, '3', 4.1));
```

- 출력

```text
int(9)
```

- strict 모드를 켜려면 파일 맨 위에 `declare` 지시자 하나를 두어야 함
  - 즉 스칼라 타입 엄격성은 파일 단위로 설정됨
  - 이 지시자는 매개변수 타입 선언뿐 아니라 함수의 반환 타입(반환 타입 선언 참고), 내장 PHP 함수, 로드된 확장의 함수에도 영향을 줌
- 스칼라 타입 선언의 전체 문서와 예제는 타입 선언 레퍼런스 참고
- 참고: nullable 타입(`?int`)과 `void`는 7.1+에서 추가됨

### 반환 타입 선언

- PHP 7은 반환 타입 선언을 지원함
- 인자 타입 선언과 마찬가지로, 반환 타입 선언은 함수가 반환할 값의 타입을 지정함
- 인자 타입 선언에 쓸 수 있는 타입을 반환 타입 선언에도 똑같이 쓸 수 있음

```php
<?php

function arraysSum(array ...$arrays): array
{
    return array_map(function(array $array): int {
        return array_sum($array);
    }, $arrays);
}

print_r(arraysSum([1,2,3], [4,5,6], [7,8,9]));
```

- 출력

```text
Array
(
    [0] => 6
    [1] => 15
    [2] => 24
)
```

- 반환 타입 선언의 전체 문서와 예제는 반환 타입 선언 레퍼런스 참고

### Null 병합 연산자

- `isset()`과 삼항 연산자를 함께 써야 하는 흔한 경우를 위한 문법 설탕으로 null 병합 연산자(`??`)가 추가됨
- 첫 번째 피연산자가 존재하고 `null`이 아니면 그것을 반환하고, 아니면 두 번째 피연산자를 반환함

```php
<?php
// Fetches the value of $_GET['user'] and returns 'nobody'
// if it does not exist.
$username = $_GET['user'] ?? 'nobody';
// This is equivalent to:
$username = isset($_GET['user']) ? $_GET['user'] : 'nobody';

// Coalescing can be chained: this will return the first
// defined value out of $_GET['user'], $_POST['user'], and
// 'nobody'.
$username = $_GET['user'] ?? $_POST['user'] ?? 'nobody';
?>
```

- 참고: `??=`는 7.4+에서 추가됨

### 우주선 연산자

- 두 표현식을 비교하는 데 사용함
- `$a`가 `$b`보다 각각 작거나, 같거나, 크면 -1, 0, 1을 반환함
- 비교는 PHP의 일반 타입 비교 규칙을 따름

```php
<?php
// Integers
echo 1 <=> 1; // 0
echo 1 <=> 2; // -1
echo 2 <=> 1; // 1

// Floats
echo 1.5 <=> 1.5; // 0
echo 1.5 <=> 2.5; // -1
echo 2.5 <=> 1.5; // 1
 
// Strings
echo "a" <=> "a"; // 0
echo "a" <=> "b"; // -1
echo "b" <=> "a"; // 1
?>
```

### define()으로 배열 상수 정의

- 이제 `define()`으로 배열 상수를 정의할 수 있음
- PHP 5.6에서는 `const`로만 정의할 수 있었음

```php
<?php
define('ANIMALS', [
    'dog',
    'cat',
    'bird'
]);

echo ANIMALS[1]; // outputs "cat"
?>
```

### 익명 클래스

- `new class`로 익명 클래스를 지원함
- 일회용 객체에 대해 완전한 클래스 정의 대신 사용할 수 있음

```php
<?php
interface Logger {
    public function log(string $msg);
}

class Application {
    private $logger;

    public function getLogger(): Logger {
         return $this->logger;
    }

    public function setLogger(Logger $logger) {
         $this->logger = $logger;
    }
}

$app = new Application;
$app->setLogger(new class implements Logger {
    public function log(string $msg) {
        echo $msg;
    }
});

var_dump($app->getLogger());
?>
```

- 출력

```text
object(class@anonymous)#2 (0) {
}
```

- 전체 문서는 익명 클래스 레퍼런스 참고

### 유니코드 코드포인트 이스케이프 문법

- 16진수 형태의 유니코드 코드포인트를 받아, 큰따옴표 문자열이나 heredoc 안에 해당 코드포인트를 UTF-8로 출력함
- 유효한 코드포인트는 모두 허용되며 앞의 0은 생략 가능함

```php
<?php

echo "\u{aa}", PHP_EOL;
echo "\u{0000aa}", PHP_EOL;

echo "\u{9999}", PHP_EOL;

echo <<<EOT
\u{01f418}
EOT;

?>
```

- 출력

```text
ª
ª (same as before but with optional leading 0's)
香
```

### Closure::call()

- 객체 스코프를 클로저에 임시로 바인딩하고 호출하는, 더 성능이 좋고 간결한 방법임

```php
<?php
class A {private $x = 1;}

// Pre PHP 7 code
$getX = function() {return $this->x;};
$getXCB = $getX->bindTo(new A, 'A'); // intermediate closure
echo $getXCB();

// PHP 7+ code
$getX = function() {return $this->x;};
echo $getX->call(new A);
```

- 출력

```text
1
1
```

### 필터링된 unserialize()

- 신뢰할 수 없는 데이터를 unserialize할 때 보안을 강화하기 위한 기능임
- unserialize할 수 있는 클래스를 개발자가 화이트리스트로 지정하게 해 코드 인젝션 가능성을 막음

```php
<?php

// converts all objects into __PHP_Incomplete_Class object
$data = unserialize($foo, ["allowed_classes" => false]);

// converts all objects into __PHP_Incomplete_Class object except those of MyClass and MyClass2
$data = unserialize($foo, ["allowed_classes" => ["MyClass", "MyClass2"]]);

// default behaviour (same as omitting the second argument) that accepts all classes
$data = unserialize($foo, ["allowed_classes" => true]);
```

### IntlChar

- 새 `IntlChar` 클래스는 ICU 기능을 추가로 노출함
- 유니코드 문자를 다루는 데 쓸 수 있는 여러 정적 메서드와 상수를 정의함

```php
<?php

printf('%x', IntlChar::CODEPOINT_MAX);
echo IntlChar::charName('@');
var_dump(IntlChar::ispunct('!'));
```

- 출력

```text
10ffff
COMMERCIAL AT
bool(true)
```

- 이 클래스를 사용하려면 Intl 확장이 설치되어 있어야 함

### Expectations

- 기존 `assert()` 함수를 하위 호환 방식으로 개선한 기능임
- 운영 코드에서 비용이 0인 assertion을 가능하게 하고, assertion 실패 시 커스텀 예외를 던질 수 있게 함
- 기존 API는 호환성을 위해 유지되지만, `assert()`는 이제 언어 구조(language construct)가 되어 첫 번째 매개변수로 표현식을 받을 수 있음
  - 이전에는 평가할 문자열이나 검사할 bool 값만 받았음

```php
<?php
ini_set('assert.exception', 1);

class CustomError extends AssertionError {}

assert(false, new CustomError('Some error message'));
?>
```

- 출력

```text
Fatal error: Uncaught CustomError: Some error message
```

- 개발/운영 환경에서의 설정 방법 등 자세한 내용은 `assert()` 언어 구조의 매뉴얼 페이지 참고

### 그룹 use 선언

- 같은 `namespace`에서 가져오는 클래스, 함수, 상수를 하나의 `use` 문으로 묶을 수 있음

```php
<?php
// Pre PHP 7 code
use some\namespace\ClassA;
use some\namespace\ClassB;
use some\namespace\ClassC as C;

use function some\namespace\fn_a;
use function some\namespace\fn_b;
use function some\namespace\fn_c;

use const some\namespace\ConstA;
use const some\namespace\ConstB;
use const some\namespace\ConstC;

// PHP 7+ code
use some\namespace\{ClassA, ClassB, ClassC as C};
use function some\namespace\{fn_a, fn_b, fn_c};
use const some\namespace\{ConstA, ConstB, ConstC};
?>
```

### 제너레이터 반환 표현식

- PHP 5.5에서 도입된 제너레이터 기능을 확장함
- 제너레이터 안에서 `return` 문으로 최종 표현식을 반환할 수 있음 (참조 반환은 허용되지 않음)
- 이 값은 새 `Generator::getReturn()` 메서드로 가져올 수 있으며, 제너레이터가 값 yield를 끝낸 뒤에만 사용할 수 있음

```php
<?php

$gen = (function() {
    yield 1;
    yield 2;

    return 3;
})();

foreach ($gen as $val) {
    echo $val, PHP_EOL;
}

echo $gen->getReturn(), PHP_EOL;
```

- 출력

```text
1
2
3
```

- 제너레이터에서 최종 값을 명시적으로 반환할 수 있으면 유용함
  - (코루틴 계산 같은 것의) 최종 값을 제너레이터를 실행하는 클라이언트 코드가 따로 처리할 수 있음
  - 클라이언트 코드가 최종 값이 yield되었는지 먼저 확인하고 그 값을 특별 처리하게 만드는 것보다 훨씬 간단함

### 제너레이터 위임

- `yield from` 구문으로 제너레이터가 다른 제너레이터, Traversable 객체, 배열에 자동으로 위임할 수 있음
- 가장 바깥 제너레이터에 보일러플레이트를 쓸 필요가 없음

```php
<?php
function gen()
{
    yield 1;
    yield 2;
    yield from gen2();
}

function gen2()
{
    yield 3;
    yield 4;
}

foreach (gen() as $val)
{
    echo $val, PHP_EOL;
}
?>
```

- 출력

```text
1
2
3
4
```

### intdiv()로 정수 나눗셈

- 새 `intdiv()` 함수는 피연산자의 정수 나눗셈을 수행해 반환함

```php
<?php
var_dump(intdiv(10, 3));
?>
```

- 출력

```text
int(3)
```

### 세션 옵션

- `session_start()`가 이제 옵션 배열을 받음. 이 옵션은 보통 php.ini에 설정하는 세션 설정 지시자를 덮어씀
- 옵션이 확장되어 다음을 지원함
  - `session.lazy_write`: 기본으로 켜져 있으며, 세션 데이터가 바뀐 경우에만 PHP가 세션 파일을 덮어쓰게 함
  - `read_and_close`: `session_start()`에만 넘길 수 있는 옵션. 세션 데이터를 읽은 뒤 변경 없이 즉시 세션을 닫으라는 의미임
- 예: `session.cache_limiter`를 `private`로 설정하고 읽은 직후 세션을 닫기

```php
<?php
session_start([
    'cache_limiter' => 'private',
    'read_and_close' => true,
]);
?>
```

### preg_replace_callback_array()

- 새 `preg_replace_callback_array()` 함수로 `preg_replace_callback()`을 쓰는 코드를 더 깔끔하게 작성할 수 있음
- PHP 7 이전에는 정규식마다 다른 콜백을 실행해야 할 때 콜백 함수 안에 분기가 잔뜩 들어가야 했음
- 이제 연관 배열로 정규식마다 콜백을 등록할 수 있음. 키는 정규식, 값은 콜백임

### CSPRNG 함수

- 플랫폼에 관계없이 암호학적으로 안전한 정수와 문자열을 생성하는 두 함수가 추가됨
  - `random_bytes()`
  - `random_int()`

### ArrayAccess를 구현한 객체를 list()로 항상 풀 수 있음

- 이전에는 ArrayAccess를 구현한 객체에 대해 `list()`가 올바르게 동작한다고 보장되지 않았음. 이 문제가 수정됨

### 기타 기능

- 복제 시 클래스 멤버 접근이 추가됨. 예: `(clone $foo)->bar()`

## PHP 7.0.x에서 deprecated된 기능

> 원문: https://www.php.net/manual/en/migration70.deprecated.php

### PHP 4 스타일 생성자

- PHP 4 스타일 생성자(정의된 클래스와 이름이 같은 메서드)는 deprecated이며 향후 제거될 예정임
- PHP 7은 PHP 4 생성자가 클래스에 정의된 유일한 생성자인 경우 `E_DEPRECATED`를 발생시킴
- `__construct()` 메서드를 구현한 클래스는 영향받지 않음

```php
<?php
class foo {
    function foo() {
        echo 'I am the constructor';
    }
}
?>
```

- 출력

```text
Deprecated: Methods with the same name as their class will not be constructors in a future version of PHP; foo has a deprecated constructor in example.php on line 3
```

- 참고: 8.0에서 PHP 4 스타일 생성자는 더 이상 생성자로 취급되지 않음

### 비정적 메서드의 정적 호출

- `static`으로 선언되지 않은 메서드를 정적으로 호출하는 것은 deprecated이며 향후 제거될 수 있음

```php
<?php
class foo {
    function bar() {
        echo 'I am not static!';
    }
}

foo::bar();
?>
```

- 출력

```text
Deprecated: Non-static method foo::bar() should not be called statically in - on line 8
I am not static!
```

### password_hash()의 salt 옵션

- 개발자가 직접 (대개 안전하지 않은) salt를 만들지 않도록 `password_hash()`의 salt 옵션이 deprecated됨
- 개발자가 salt를 주지 않으면 함수가 암호학적으로 안전한 salt를 직접 생성하므로, 커스텀 salt 생성은 필요 없음

### capture_session_meta SSL 컨텍스트 옵션

- `capture_session_meta` SSL 컨텍스트 옵션이 deprecated됨
- SSL 메타데이터는 이제 `stream_get_meta_data()` 함수로 얻을 수 있음

### LDAP 관련 deprecated

- 다음 함수가 deprecated됨
  - `ldap_sort()`

## 변경된 함수

> 원문: https://www.php.net/manual/en/migration70.changed-functions.php

### PHP 코어

- `debug_zval_dump()`가 이제 "long" 대신 "int", "double" 대신 "float"를 출력함
- `dirname()`이 선택적 두 번째 매개변수 `depth`를 받음. 현재 디렉터리에서 `depth` 단계 위의 디렉터리 이름을 얻을 수 있음
- `getrusage()`가 Windows에서 지원됨
- `mktime()`과 `gmmktime()` 함수가 더 이상 `is_dst` 매개변수를 받지 않음
- `preg_replace()` 함수가 더 이상 "\e"(`PREG_REPLACE_EVAL`)를 지원하지 않음. 대신 `preg_replace_callback()`을 사용해야 함
- `setlocale()` 함수가 더 이상 `category`를 문자열로 받지 않음. `LC_*` 상수를 사용해야 함
- `exec()`, `system()`, `passthru()` 함수에 NULL 바이트 보호가 추가됨
- `shmop_open()`이 이제 int 대신 리소스를 반환함. 이 리소스를 `shmop_size()`, `shmop_write()`, `shmop_read()`, `shmop_close()`, `shmop_delete()`에 넘겨야 함
- `substr()`과 `iconv_substr()`은 문자열 길이가 `start`와 같으면 이제 빈 문자열을 반환함
- `xml_parser_free()`만으로는 파서 리소스를 해제하기에 충분하지 않은 경우가 생김
  - 파서가 객체를 참조하고 그 객체가 다시 파서 리소스를 참조하는 경우, `$parser`를 추가로 unset해야 함

## 새 함수

> 원문: https://www.php.net/manual/en/migration70.new-functions.php

| 분류 | 함수 |
|----|----|
| Closure | `Closure::call()` |
| CSPRNG | `random_bytes()`, `random_int()` |
| Error Handling and Logging | `error_clear_last()` |
| Generator | `Generator::getReturn()` |
| GNU Multiple Precision | `gmp_random_seed()` |
| Math | `intdiv()` |
| PCRE | `preg_replace_callback_array()` |
| PHP Options/Info | `gc_mem_caches()`, `get_resources()` |
| POSIX | `posix_setrlimit()` |
| Reflection | `ReflectionParameter::getType()`, `ReflectionParameter::hasType()`, `ReflectionFunctionAbstract::getReturnType()`, `ReflectionFunctionAbstract::hasReturnType()` |
| Zip | `ZipArchive::setCompressionIndex()`, `ZipArchive::setCompressionName()` |
| Zlib Compression | `inflate_add()`, `deflate_add()`, `inflate_init()`, `deflate_init()` |

## 새 클래스와 인터페이스

> 원문: https://www.php.net/manual/en/migration70.classes.php

| 분류 | 클래스/인터페이스 |
|----|----|
| Intl | `IntlChar` |
| Reflection | `ReflectionGenerator`, `ReflectionType` |
| Session Handling | `SessionUpdateTimestampHandlerInterface` |
| 예외 계층 | `Throwable`, `Error`, `TypeError`, `ParseError`, `AssertionError`, `ArithmeticError`, `DivisionByZeroError` |

## 새 전역 상수

> 원문: https://www.php.net/manual/en/migration70.constants.php

| 분류 | 상수 |
|----|----|
| Core Predefined Constants | `PHP_INT_MIN` |
| GD | `IMG_WEBP` (PHP 7.0.10부터) |
| JSON | `JSON_ERROR_INVALID_PROPERTY_NAME`, `JSON_ERROR_UTF16` |
| LibXML | `LIBXML_BIGLINES` |
| PCRE | `PREG_JIT_STACKLIMIT_ERROR` |
| POSIX | `POSIX_RLIMIT_AS`, `POSIX_RLIMIT_CORE`, `POSIX_RLIMIT_CPU`, `POSIX_RLIMIT_DATA`, `POSIX_RLIMIT_FSIZE`, `POSIX_RLIMIT_LOCKS`, `POSIX_RLIMIT_MEMLOCK`, `POSIX_RLIMIT_MSGQUEUE`, `POSIX_RLIMIT_NICE`, `POSIX_RLIMIT_NOFILE`, `POSIX_RLIMIT_NPROC`, `POSIX_RLIMIT_RSS`, `POSIX_RLIMIT_RTPRIO`, `POSIX_RLIMIT_RTTIME`, `POSIX_RLIMIT_SIGPENDING`, `POSIX_RLIMIT_STACK`, `POSIX_RLIMIT_INFINITY` |
| Zlib | `ZLIB_ENCODING_RAW`, `ZLIB_ENCODING_DEFLATE`, `ZLIB_ENCODING_GZIP`, `ZLIB_FILTERED`, `ZLIB_HUFFMAN_ONLY`, `ZLIB_FIXED`, `ZLIB_RLE`, `ZLIB_DEFAULT_STRATEGY`, `ZLIB_BLOCK`, `ZLIB_FINISH`, `ZLIB_FULL_FLUSH`, `ZLIB_NO_FLUSH`, `ZLIB_PARTIAL_FLUSH`, `ZLIB_SYNC_FLUSH` |

## SAPI 모듈 변경

> 원문: https://www.php.net/manual/en/migration70.sapi-changes.php

### FPM

#### 주소 없이 포트만 지정한 listen이 IPv4와 IPv6 모두에서 대기함

- PHP 5에서는 포트 번호만 있는 listen 지시자가 모든 인터페이스에서 대기하되 IPv4만 받았음
- PHP 7은 IPv4와 IPv6 양쪽으로 들어오는 요청을 받음
- 특정 IP 주소를 포함한 지시자에는 영향이 없음. 해당 주소와 프로토콜에서만 계속 대기함

## 제거된 확장과 SAPI

> 원문: https://www.php.net/manual/en/migration70.removed-exts-sapis.php

### 제거된 확장

- ereg, mssql, mysql, sybase_ct

### 제거된 SAPI

- aolserver, apache, apache_hooks, apache2filter, caudium, continuity, isapi, milter, nsapi, phttpd, pi3web, roxen, thttpd, tux, webjames

- 주의(7.0): `apache` SAPI(Apache 1.x용)가 제거된 것이며, Apache 2 계열은 위 목록에 없음. 현재 서버가 어떤 SAPI로 PHP를 띄우는지(mod_php `apache2handler`, FPM 등) 확인 필요

## 기타 변경

> 원문: https://www.php.net/manual/en/migration70.other-changes.php

### 예약어 제한 완화

- 전역 예약어를 클래스, 인터페이스, 트레이트 안의 프로퍼티, 상수, 메서드 이름으로 쓸 수 있게 됨
- 새 키워드가 도입될 때 BC break 범위를 줄이고, API 이름에 대한 제약을 피할 수 있음
- fluent interface를 쓰는 내부 DSL을 만들 때 특히 유용함

```php
<?php
// 'new', 'private', and 'for' were previously unusable
Project::new('Project Name')->private()->for('purpose here')->with('username here');
?>
```

- 유일한 제약: `class` 키워드는 여전히 상수 이름으로 쓸 수 없음. 클래스 이름 해석 문법(`ClassName::class`)과 충돌하기 때문임
- 주의(7.0): 이 완화는 클래스 *멤버* 이름에 대한 것이며, 클래스 이름 자체(`String` 등)에 대한 예약어 제한과는 별개임

### date.timezone 경고 제거

- 이전에는 날짜/시간 함수를 쓰기 전에 `date.timezone` INI 설정이 없으면 경고가 발생했음
- 이제 이 경고는 제거됨 (`date.timezone`은 여전히 UTC가 기본값)

---

# 2부. PHP 5.5.x → PHP 5.6.x

## Migrating from PHP 5.5.x to PHP 5.6.x

> 원문: https://www.php.net/manual/en/migration56.php

- 목차: 하위 호환성이 깨지는 변경, 새 기능, deprecated 기능, 변경된 함수, 새 함수, OpenSSL 변경, 확장의 기타 변경, 새 전역 상수
- PHP 5.6.x의 개선 사항 대부분은 기존 코드에 영향을 주지 않음
- 고려해야 할 몇 가지 비호환 사항과 새 기능이 있음
- 운영 환경에서 PHP 버전을 바꾸기 전에 반드시 코드를 테스트해야 함

## 하위 호환성이 깨지는 변경 (5.6)

> 원문: https://www.php.net/manual/en/migration56.incompatible.php

- 기존 PHP 5 코드 대부분은 변경 없이 동작하지만, 다음 비호환 변경에 유의해야 함

### 배열 리터럴로 클래스 프로퍼티 배열을 정의할 때 배열 키가 덮어써지지 않음

- 이전에는 명시적 키와 암묵적 키를 섞어 클래스 프로퍼티로 선언한 배열에서, 명시적 키가 순차적인 암묵적 키와 같으면 원소가 조용히 덮어써질 수 있었음

```php
<?php
class C {
    const ONE = 1;
    public $array = [
        self::ONE => 'foo',
        'bar',
        'quux',
    ];
}

var_dump((new C)->array);
?>
```

- PHP 5.5에서의 출력

```text
array(2) {
  [0]=>
  string(3) "bar"
  [1]=>
  string(4) "quux"
}
```

- PHP 5.6에서의 출력

```text
array(3) {
  [1]=>
  string(3) "foo"
  [2]=>
  string(3) "bar"
  [3]=>
  string(4) "quux"
}
```

### json_decode()의 엄격성

- `json_decode()`는 이제 JSON 명세에 따라 소문자가 아닌 `true`, `false`, `null` 리터럴을 항상 거부하고 `json_last_error()`를 그에 맞게 설정함
- 이전에는 대문자나 대소문자 혼합으로 된 이 값 하나만으로 이루어진 입력을 허용했음
- 이 변경은 잘못된 JSON이 `json_decode()`에 전달되는 경우에만 영향을 줌. 유효한 JSON 입력은 영향 없이 정상 파싱됨

### SSL/TLS 사용 시 스트림 래퍼가 기본으로 피어 인증서와 호스트 이름을 검증함

- 모든 암호화된 클라이언트 스트림은 기본으로 피어 검증을 활성화함
- 기본적으로 OpenSSL의 기본 CA 번들로 피어 인증서를 검증함
- 대부분의 경우 유효한 SSL 인증서를 가진 서버와 통신할 때는 변경이 필요 없음. 배포판이 보통 OpenSSL에 신뢰할 수 있는 CA 번들을 설정해 두기 때문임
- 기본 CA 번들은 덮어쓸 수 있음
  - 전역: `openssl.cafile` 또는 `openssl.capath` 설정
  - 요청 단위: `cafile` 또는 `capath` 컨텍스트 옵션
- 일반적으로 권장하지는 않지만 요청 단위로 비활성화할 수 있음
  - 피어 인증서 검증: `verify_peer` 컨텍스트 옵션을 `false`로
  - 피어 이름 검증: `verify_peer_name` 컨텍스트 옵션을 `false`로

### GMP 리소스가 객체가 됨

- GMP 리소스가 이제 객체임
- GMP 확장의 함수형 API는 바뀌지 않았으므로, `is_resource()` 등으로 리소스인지 명시적으로 검사하지 않는 한 코드는 수정 없이 동작함

### Mcrypt 함수가 유효한 키와 IV를 요구함

- `mcrypt_encrypt()`, `mcrypt_decrypt()`, `mcrypt_cbc()`, `mcrypt_cfb()`, `mcrypt_ecb()`, `mcrypt_generic()`, `mcrypt_ofb()`는 더 이상 크기가 잘못된 키나 IV를 받지 않음
- IV가 필요한 블록 암호 모드는 IV가 제공되지 않으면 실패함
- 주의: 현재 5.6에서 동작하는 mcrypt 코드라면 이 조건은 이미 충족된 상태임. 반대로 5.5 시절 암호문을 복호화하는 경로가 있다면 당시 키 길이 처리가 달랐을 수 있음

### cURL 파일 업로드

- `@file` 문법으로 업로드하려면 이제 `CURLOPT_SAFE_UPLOAD`를 `false`로 설정해야 함
- 대신 `CURLFile`을 사용해야 함

## 새 기능 (5.6)

> 원문: https://www.php.net/manual/en/migration56.new-features.php

### 상수 표현식

- 이전에 정적 값만 받던 문맥(상수 선언, 프로퍼티 선언, 함수 기본 인자)에서 숫자/문자열 리터럴과 상수를 포함한 스칼라 표현식을 쓸 수 있음

```php
<?php
const ONE = 1;
const TWO = ONE * 2;

class C {
    const THREE = TWO + 1;
    const ONE_THIRD = ONE / self::THREE;
    const SENTENCE = 'The value of THREE is '.self::THREE;

    public function f($a = ONE + self::THREE) {
        return $a;
    }
}

echo (new C)->f()."\n";
echo C::SENTENCE;
?>
```

- 출력

```text
4
The value of THREE is 3
```

- `const` 키워드로 배열 상수도 정의할 수 있음

```php
<?php
const ARR = ['a', 'b'];

echo ARR[0];
?>
```

- 출력

```text
a
```

### `...`를 이용한 가변 인자 함수

- `func_get_args()`에 의존하지 않고 `...` 연산자로 가변 인자 함수를 구현할 수 있음

```php
<?php
function f($req, $opt = null, ...$params) {
    // $params is an array containing the remaining arguments.
    printf('$req: %d; $opt: %d; number of params: %d'."\n",
           $req, $opt, count($params));
}

f(1);
f(1, 2);
f(1, 2, 3);
f(1, 2, 3, 4);
f(1, 2, 3, 4, 5);
?>
```

- 출력

```text
$req: 1; $opt: 0; number of params: 0
$req: 1; $opt: 2; number of params: 0
$req: 1; $opt: 2; number of params: 1
$req: 1; $opt: 2; number of params: 2
$req: 1; $opt: 2; number of params: 3
```

### `...`를 이용한 인자 언패킹

- 함수 호출 시 `...` 연산자로 배열과 Traversable 객체를 인자 목록으로 풀 수 있음
- Ruby 등 다른 언어에서는 splat 연산자라고도 함

```php
<?php
function add($a, $b, $c) {
    return $a + $b + $c;
}

$operators = [2, 3];
echo add(1, ...$operators);
?>
```

- 출력

```text
6
```

### `**`를 이용한 거듭제곱

- 거듭제곱을 위한 우결합 `**` 연산자와 축약 대입 연산자 `**=`가 추가됨

```php
<?php
printf("2 ** 3 ==      %d\n", 2 ** 3);
printf("2 ** 3 ** 2 == %d\n", 2 ** 3 ** 2);

$a = 2;
$a **= 3;
printf("a ==           %d\n", $a);
?>
```

- 출력

```text
2 ** 3 ==      8
2 ** 3 ** 2 == 512
a ==           8
```

### `use function`과 `use const`

- `use` 연산자가 클래스뿐 아니라 함수와 상수도 가져올 수 있도록 확장됨
- 각각 `use function`, `use const` 구문을 사용함

```php
<?php
namespace Name\Space {
    const FOO = 42;
    function f() { echo __FUNCTION__."\n"; }
}

namespace {
    use const Name\Space\FOO;
    use function Name\Space\f;

    echo FOO."\n";
    f();
}
?>
```

- 출력

```text
42
Name\Space\f
```

### phpdbg

- PHP에 SAPI 모듈로 구현된 대화형 디버거 phpdbg가 포함됨
- 자세한 내용은 phpdbg 문서 참고

### 기본 문자 인코딩

- `default_charset`이 이제 `htmlentities()`, `html_entity_decode()`, `htmlspecialchars()` 함수의 기본 문자 집합으로 사용됨
- (이제 deprecated된) iconv, mbstring 인코딩 설정이 지정되어 있으면, iconv 함수와 mbstring 함수에 대해서는 각각 그 설정이 `default_charset`보다 우선함
- 이 설정의 기본값은 `UTF-8`임

### php://input 재사용 가능

- `php://input`을 필요한 만큼 다시 열어 읽을 수 있음
- 이 작업 덕분에 POST 데이터 처리에 필요한 메모리도 크게 줄어듦

### 대용량 파일 업로드

- 2GB보다 큰 파일도 업로드할 수 있음

### GMP 연산자 오버로딩

- GMP 객체가 연산자 오버로딩과 스칼라 타입으로의 캐스팅을 지원함
- GMP를 쓰는 코드를 더 표현력 있게 작성할 수 있음

```php
<?php
$a = gmp_init(42);
$b = gmp_init(17);

if (version_compare(PHP_VERSION, '5.6', '<')) {
    echo gmp_intval(gmp_add($a, $b)), PHP_EOL;
    echo gmp_intval(gmp_add($a, 17)), PHP_EOL;
    echo gmp_intval(gmp_add(42, $b)), PHP_EOL;
} else {
    echo $a + $b, PHP_EOL;
    echo $a + 17, PHP_EOL;
    echo 42 + $b, PHP_EOL;
}
?>
```

- 출력

```text
59
59
59
```

### 타이밍 공격에 안전한 문자열 비교를 위한 hash_equals()

- 두 문자열을 상수 시간에 비교하는 `hash_equals()` 함수가 추가됨
- 타이밍 공격을 완화하는 데 사용해야 함
  - 예: `crypt()` 비밀번호 해시를 검사할 때 (`password_hash()`, `password_verify()`를 쓸 수 없다고 가정. 이 두 함수는 타이밍 공격에 취약하지 않음)

```php
<?php
$expected  = crypt('12345', '$2a$07$usesomesillystringforsalt$');
$correct   = crypt('12345', '$2a$07$usesomesillystringforsalt$');
$incorrect = crypt('1234',  '$2a$07$usesomesillystringforsalt$');

var_dump(hash_equals($expected, $correct));
var_dump(hash_equals($expected, $incorrect));
?>
```

- 출력

```text
bool(true)
bool(false)
```

### `__debugInfo()`

- `var_dump()`로 객체를 출력할 때 보여 줄 프로퍼티와 값을 객체가 바꿀 수 있도록 `__debugInfo()` 매직 메서드가 추가됨

```php
<?php
class C {
    private $prop;

    public function __construct($val) {
        $this->prop = $val;
    }

    public function __debugInfo() {
        return [
            'propSquared' => $this->prop ** 2,
        ];
    }
}

var_dump(new C(42));
?>
```

- 출력

```text
object(C)#1 (1) {
  ["propSquared"]=>
  int(1764)
}
```

### gost-crypto 해시 알고리즘

- `gost-crypto` 해시 알고리즘이 추가됨
- RFC 4357 11.2절에 명시된 CryptoPro S-box 테이블을 사용하는 GOST 해시 함수를 구현함

### SSL/TLS 개선

- PHP 5.6에서 SSL/TLS 지원이 폭넓게 개선됨
  - 기본 피어 검증 활성화
  - 인증서 지문(fingerprint) 매칭 지원
  - TLS 재협상 공격 완화
  - 프로토콜과 검증 설정을 더 세밀하게 제어하는 새 SSL 컨텍스트 옵션 다수
- 자세한 내용은 이 가이드의 "PHP 5.6.x의 OpenSSL 변경" 절 참고

### pgsql 비동기 지원

- pgsql 확장이 비동기 연결과 쿼리를 지원하므로 PostgreSQL과 논블로킹으로 상호작용할 수 있음
- 비동기 연결은 `PGSQL_CONNECT_ASYNC` 상수로 수립함
- 새 함수 `pg_connect_poll()`, `pg_socket()`, `pg_consume_input()`, `pg_flush()`로 비동기 연결과 쿼리를 처리함

## PHP 5.6.x에서 deprecated된 기능

> 원문: https://www.php.net/manual/en/migration56.deprecated.php

### 비호환 컨텍스트에서의 호출

- 비호환 컨텍스트에서 호출된 메서드는 deprecated가 되어, 호출 시 `E_STRICT` 대신 `E_DEPRECATED` 에러를 발생시킴
- 이런 호출의 지원은 향후 버전에서 제거될 예정임 (7.0에서 `$this`가 정의되지 않도록 바뀜. 1부 참고)
- 예

```php
<?php
class A {
    function f() { echo get_class($this); }
}
class B {
    function f() { A::f(); }
}
(new B)->f();
?>
```

- 출력

```text
Deprecated: Non-static method A::f() should not be called statically, assuming $this from incompatible context in - on line 7
B
```

### $HTTP_RAW_POST_DATA와 always_populate_raw_post_data

- `always_populate_raw_post_data`는 이제 `$HTTP_RAW_POST_DATA`가 채워질 때 `E_DEPRECATED` 에러를 발생시킴
- 새 코드는 `$HTTP_RAW_POST_DATA` 대신 `php://input`을 사용해야 함. `$HTTP_RAW_POST_DATA`는 향후 릴리스에서 제거될 예정임 (7.0에서 제거됨)
- `always_populate_raw_post_data`를 `-1`로 설정하면 새 동작을 미리 선택할 수 있음
  - 이 경우 `$HTTP_RAW_POST_DATA`가 정의되지 않으므로 `E_DEPRECATED` 에러도 발생하지 않음

### iconv와 mbstring 인코딩 설정

- 인코딩과 관련된 iconv, mbstring 설정 옵션이 `default_charset`으로 대체되며 deprecated됨
- deprecated된 옵션
  - `iconv.input_encoding`, `iconv.output_encoding`, `iconv.internal_encoding`
  - `mbstring.http_input`, `mbstring.http_output`, `mbstring.internal_encoding`

## 변경된 함수 (5.6)

> 원문: https://www.php.net/manual/en/migration56.changed-functions.php

### PHP 코어

- `crypt()`는 `salt` 매개변수를 생략하면 `E_NOTICE` 에러를 발생시킴
- `substr_compare()`가 `length` 매개변수로 `0`을 받음
- `unserialize()`는 생성자 호출 없이 객체를 인스턴스화하도록 조작된 직렬화 데이터를 받으면 실패함

### cURL

- `@file` 문법을 이용한 업로드는 `CURLOPT_SAFE_UPLOAD` 옵션이 `false`일 때만 지원됨. 대신 `CURLFile`을 사용해야 함

### Mcrypt

- `mcrypt_create_iv()`의 `source` 매개변수 기본값이 `MCRYPT_DEV_RANDOM`에서 `MCRYPT_DEV_URANDOM`으로 바뀜

### OpenSSL

- 스트림의 SSL 컨텍스트에 새 `crypto_type` 옵션이 있으면 `stream_socket_enable_crypto()`의 `crypto_type` 매개변수를 생략할 수 있음

### PostgreSQL

- `pg_insert()`, `pg_select()`, `pg_update()`, `pg_delete()`가 더 이상 실험적(experimental)이지 않음
- `pg_send_execute()`, `pg_send_prepare()`, `pg_send_query()`, `pg_send_query_params()`는 DB 연결의 하위 소켓 스트림이 논블로킹 모드면 쿼리 쓰기 완료까지 더 이상 블록하지 않음

### Reflection

- `ReflectionClass::newInstanceWithoutConstructor()`로 final이 아닌 내부 클래스도 인스턴스화할 수 있음

### XMLReader

- `XMLReader::getAttributeNs()`와 `XMLReader::getAttributeNo()`는 속성을 찾지 못하면 `XMLReader::getAttribute()`처럼 `null`을 반환함

## 새 함수 (5.6)

> 원문: https://www.php.net/manual/en/migration56.new-functions.php

| 분류 | 함수 |
|----|----|
| Date and Time | `DateTimeImmutable::createFromMutable()` |
| GMP | `gmp_root()`, `gmp_rootrem()` |
| Hash | `hash_equals()` |
| LDAP | `ldap_escape()`, `ldap_modify_batch()` |
| MySQLi | `mysqli_get_links_stats()` |
| OCI8 | `oci_get_implicit_resultset()` |
| OpenSSL | `openssl_get_cert_locations()`, `openssl_x509_fingerprint()`, `openssl_spki_new()`, `openssl_spki_verify()`, `openssl_spki_export_challenge()`, `openssl_spki_export()` |
| PostgreSQL | `pg_connect_poll()`, `pg_consume_input()`, `pg_flush()`, `pg_socket()` |
| PDO_PGSQL | `PDO::pgsqlGetNotify()`, `PDO::pgsqlGetPid()` |
| Session | `session_abort()`, `session_reset()` |
| Zip | `ZipArchive::setPassword()` |

## PHP 5.6.x의 OpenSSL 변경

> 원문: https://www.php.net/manual/en/migration56.openssl.php

### SSL/TLS 사용 시 스트림 래퍼가 기본으로 피어 인증서와 호스트 이름을 검증함

- 원문 내용이 "하위 호환성이 깨지는 변경 (5.6)"의 같은 제목 절과 동일함. 해당 절 참고 (기본 피어 검증, `openssl.cafile`/`openssl.capath`, `cafile`/`capath`, `verify_peer`/`verify_peer_name`)

### 인증서 지문

- 인증서 지문을 추출하고 검증하는 기능이 추가됨
  - `openssl_x509_fingerprint()`: X.509 인증서에서 지문을 추출함
  - SSL 스트림 컨텍스트 옵션 `capture_peer_cert`: 피어의 X.509 인증서를 캡처함
  - SSL 스트림 컨텍스트 옵션 `peer_fingerprint`: 피어 인증서가 주어진 지문과 일치해야 함을 단언함

### 기본 암호 목록 갱신

- PHP가 사용하는 기본 암호(cipher) 목록이 Mozilla 암호 권장안을 바탕으로 더 안전한 목록으로 갱신됨
  - 추가로 두 가지를 제외함: 익명 Diffie-Hellman 암호, RC4
- 이 목록은 새 상수 `OPENSSL_DEFAULT_STREAM_CIPHERS`로 확인할 수 있음
- (이전 버전처럼) `ciphers` 컨텍스트 옵션으로 덮어쓸 수 있음

### 압축 기본 비활성화

- CRIME 공격을 완화하기 위해 SSL/TLS 압축이 기본으로 비활성화됨
- PHP 5.4.13에서 압축을 끌 수 있는 `disable_compression` 컨텍스트 옵션이 추가되었고, 이제 이 옵션의 기본값이 `true`(압축 비활성화)임

### 서버가 자신의 암호 순서를 우선하도록 허용

- `honor_cipher_order` SSL 컨텍스트 옵션이 추가됨
- 암호화 스트림 서버가 클라이언트 암호보다 서버 암호를 우선하도록 해 BEAST 취약점을 완화할 수 있음

### 협상된 프로토콜과 암호 확인

- `capture_session_meta` SSL 컨텍스트 옵션을 `true`로 설정하면, 암호화 스트림에서 협상된 프로토콜과 암호를 `stream_get_meta_data()`나 `stream_context_get_options()`로 확인할 수 있음
- 참고: 이 옵션은 7.0에서 deprecated됨 (1부 deprecated 절 참고)

```php
<?php
$ctx = stream_context_create(['ssl' => [
    'capture_session_meta' => TRUE
]]);
 
$html = file_get_contents('https://google.com/', FALSE, $ctx);
$meta = stream_context_get_options($ctx)['ssl']['session_meta'];
var_dump($meta);
?>
```

- 출력

```text
array(4) {
  ["protocol"]=>
  string(5) "TLSv1"
  ["cipher_name"]=>
  string(20) "ECDHE-RSA-AES128-SHA"
  ["cipher_bits"]=>
  int(128)
  ["cipher_version"]=>
  string(11) "TLSv1/SSLv3"
}
```

### 암호화 스트림 서버의 완전 순방향 비밀성(PFS) 관련 새 옵션

- 암호화 클라이언트 스트림은 이미 PFS를 지원함. PFS는 일반적으로 서버가 제어하기 때문임
- PFS가 가능한 인증서를 쓰는 PHP 암호화 서버 스트림은 PFS를 켜기 위해 추가 작업이 필요 없음
- 다만 PFS를 더 세밀하게 제어하고 호환성 문제에 대응하기 위한 새 SSL 컨텍스트 옵션이 추가됨
  - `ecdh_curve`: ECDH 암호에 사용할 특정 곡선을 선택함. 지정하지 않으면 `prime256v1`을 사용함
  - `dh_param`: Diffie-Hellman 키 교환 매개변수가 담긴 파일 경로. 예를 들어 다음 명령으로 만든 파일

    ```text
    openssl dhparam -out /path/to/my/certs/dh-2048.pem 2048
    ```

  - `single_dh_use`: `true`면 Diffie-Hellman 매개변수를 사용할 때 새 키 쌍을 생성해 순방향 비밀성을 높임
  - `single_ecdh_use`: `true`면 ECDH 암호 스위트가 협상될 때 항상 새 키 쌍을 생성함. 순방향 비밀성을 높임

### SSL/TLS 버전 선택

- `crypto_method` SSL 컨텍스트 옵션이나, 스트림 래퍼 생성 시 특정 전송(transport)을 지정하는 방식으로 SSL/TLS의 특정 버전을 선택할 수 있음
  - 예: `stream_socket_client()`나 `stream_socket_server()` 호출
- `crypto_method` SSL 컨텍스트 옵션은 허용할 프로토콜을 열거한 비트마스크를 받음. `stream_socket_enable_crypto()`의 `crypto_type`도 마찬가지임

| 프로토콜 | 클라이언트 플래그 | 서버 플래그 | 전송 |
|----|----|----|----|
| 모든 TLS 또는 SSL 버전 | `STREAM_CRYPTO_METHOD_ANY_CLIENT` | `STREAM_CRYPTO_METHOD_ANY_SERVER` | `ssl://` |
| 모든 TLS 버전 | `STREAM_CRYPTO_METHOD_TLS_CLIENT` | `STREAM_CRYPTO_METHOD_TLS_SERVER` | `tls://` |
| TLS 1.0 | `STREAM_CRYPTO_METHOD_TLSv1_0_CLIENT` | `STREAM_CRYPTO_METHOD_TLSv1_0_SERVER` | `tlsv1.0://` |
| TLS 1.1 | `STREAM_CRYPTO_METHOD_TLSv1_1_CLIENT` | `STREAM_CRYPTO_METHOD_TLSv1_1_SERVER` | `tlsv1.1://` |
| TLS 1.2 | `STREAM_CRYPTO_METHOD_TLSv1_2_CLIENT` | `STREAM_CRYPTO_METHOD_TLSv1_2_SERVER` | `tlsv1.2://` |
| SSL 3 | `STREAM_CRYPTO_METHOD_SSLv3_CLIENT` | `STREAM_CRYPTO_METHOD_SSLv3_SERVER` | `sslv3://` |

```php
<?php

// Requiring TLS 1.0 or better when using file_get_contents():
$ctx = stream_context_create([
    'ssl' => [
        'crypto_method' => STREAM_CRYPTO_METHOD_TLS_CLIENT,
    ],
]);
$html = file_get_contents('https://google.com/', false, $ctx);

// Requiring TLS 1.1 or 1.2:
$ctx = stream_context_create([
    'ssl' => [
        'crypto_method' => STREAM_CRYPTO_METHOD_TLSv1_1_CLIENT |
                           STREAM_CRYPTO_METHOD_TLSv1_2_CLIENT,
    ],
]);
$html = file_get_contents('https://google.com/', false, $ctx);

// Connecting using the tlsv1.2:// stream socket transport.
$sock = stream_socket_client('tlsv1.2://google.com:443/');

?>
```

### openssl_get_cert_locations() 추가

- `openssl_get_cert_locations()` 함수가 추가됨. PHP가 CA 번들을 찾을 때 검색하는 기본 위치를 반환함

```php
<?php
var_dump(openssl_get_cert_locations());
?>
```

- 출력

```text
array(8) {
  ["default_cert_file"]=>
  string(21) "/etc/pki/tls/cert.pem"
  ["default_cert_file_env"]=>
  string(13) "SSL_CERT_FILE"
  ["default_cert_dir"]=>
  string(18) "/etc/pki/tls/certs"
  ["default_cert_dir_env"]=>
  string(12) "SSL_CERT_DIR"
  ["default_private_dir"]=>
  string(20) "/etc/pki/tls/private"
  ["default_default_cert_area"]=>
  string(12) "/etc/pki/tls"
  ["ini_cafile"]=>
  string(0) ""
  ["ini_capath"]=>
  string(0) ""
}
```

### SPKI 지원

- 서명된 공개 키와 챌린지(SPKAC)를 생성, 추출, 검증하는 기능이 추가됨
- `openssl_spki_new()`, `openssl_spki_verify()`, `openssl_spki_export_challenge()`, `openssl_spki_export()`가 추가됨
  - HTML5 `KeyGen` 요소가 생성한 SPKAC로부터 PEM 공개 키와 관련 챌린지를 생성, 검증, 내보내기 위한 함수들임

#### openssl_spki_new

- 개인 키, 챌린지 문자열, 해시 알고리즘으로 새 SPKAC를 생성함

```php
<?php
$pkey = openssl_pkey_new();
openssl_pkey_export($pkey, 'secret passphrase');

$spkac = openssl_spki_new($pkey, 'challenge string');
?>
```

- 출력

```text
SPKAC=MIIBXjCByDCBnzANBgkqhkiG9w0BAQEFAAOBjQAwgYkCgYEA3L0IfUijj7+A8CPC8EmhcdNoe5fUAog7OrBdhn7EkxFButUp40P7+LiYiygYG1TmoI/a5EgsLU3s9twEz3hmgY9mYIqb/rb+SF8qlD/K6KVyUORC7Wlz1Df4L8O3DuRGzx6/+3jIW6cPBpfgH1sVuYS1vDBsP/gMMIxwTsKJ4P0CAwEAARYkYjViMzYxMTktNjY5YS00ZDljLWEyYzctMGZjNGFhMjVlMmE2MA0GCSqGSIb3DQEBAwUAA4GBAF7hu0ifzmjonhAak2FhhBRsKFDzXdKIkrWxVNe8e0bZzMrWOxFM/rqBgeH3/gtOUDRS5Fnzyq425UsTYbjfiKzxGeCYCQJb1KJ2V5Ij/mIJHZr53WYEXHQTNMGR8RPm7IxwVXVSHIgAfXsXZ9IXNbFbcaLRiSTr9/N4U+MXUWL7
```

#### openssl_spki_verify

- 주어진 SPKAC를 검증함

```php
<?php
$pkey = openssl_pkey_new();
openssl_pkey_export($pkey, 'secret passphrase');

$spkac = openssl_spki_new($pkey, 'challenge string');
var_dump(openssl_spki_verify($spkac));
?>
```

#### openssl_spki_export_challenge

- 주어진 SPKAC에서 관련 챌린지를 내보냄

```php
<?php
$pkey = openssl_pkey_new();
openssl_pkey_export($pkey, 'secret passphrase');

$spkac = openssl_spki_new($pkey, 'challenge string');
$challenge = openssl_spki_export_challenge($spkac);
echo $challenge;
?>
```

- 출력

```text
challenge string
```

#### openssl_spki_export

- SPKAC에서 PEM 형식의 RSA 공개 키를 내보냄

```php
<?php
$pkey = openssl_pkey_new();
openssl_pkey_export($pkey, 'secret passphrase');

$spkac = openssl_spki_new($pkey, 'challenge string');
echo openssl_spki_export($spkac);
?>
```

- 출력

```text
-----BEGIN PUBLIC KEY-----
MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDcvQh9SKOPv4DwI8LwSaFx02h7
l9QCiDs6sF2GfsSTEUG61SnjQ/v4uJiLKBgbVOagj9rkSCwtTez23ATPeGaBj2Zg
ipv+tv5IXyqUP8ropXJQ5ELtbXPUN/gvw7cO5EbPHr/7eMhbpw8Gl+AfWxW5hLW8
MGw/+AwwjHBOwong/QIDAQAB
-----END PUBLIC KEY-----
```

## 확장의 기타 변경 (5.6)

> 원문: https://www.php.net/manual/en/migration56.extensions.php

### cURL

- cURL 라이브러리에서 obsolete로 표시된 여러 상수가 제거됨
  - `CURLOPT_CLOSEPOLICY`, `CURLCLOSEPOLICY_CALLBACK`, `CURLCLOSEPOLICY_LEAST_RECENTLY_USED`, `CURLCLOSEPOLICY_LEAST_TRAFFIC`, `CURLCLOSEPOLICY_OLDEST`, `CURLCLOSEPOLICY_SLOWEST`

### OCI8

- 새 `oci_get_implicit_resultset()` 함수로 Oracle Database 12c의 암묵적 결과 집합 지원이 추가됨
- SELECT에 `oci_execute($s, OCI_NO_AUTO_COMMIT)`을 쓸 때 연결 종료 중 불필요하게 내부 ROLLBACK을 시작하지 않음
- `--enable-dtrace` configure 옵션으로 제어하는 DTrace 프로브가 추가됨
- `oci_internal_debug()`가 이제 아무 동작도 하지 않음(no-op)
- OCI8의 `phpinfo()` 출력 형식이 바뀜

### Zip

- 시스템에 설치된 libzip을 사용하기 위한 `--with-libzip` configure 옵션이 추가됨
- libzip 0.11 버전이 필요하며 0.11.2 이상을 권장함

### MySQLi

- 영구 연결의 롤백 동작을 제어하는 새 옵션 `mysqli.rollback_on_cached_plink`가 추가됨

## 새 전역 상수 (5.6)

> 원문: https://www.php.net/manual/en/migration56.constants.php

| 분류 | 상수 |
|----|----|
| GD | `IMG_WEBP` (PHP 5.6.25부터) |
| LDAP | `LDAP_ESCAPE_DN`, `LDAP_ESCAPE_FILTER` |
| OpenSSL | `OPENSSL_DEFAULT_STREAM_CIPHERS`, `STREAM_CRYPTO_METHOD_ANY_CLIENT`, `STREAM_CRYPTO_METHOD_ANY_SERVER`, `STREAM_CRYPTO_METHOD_TLSv1_0_CLIENT`, `STREAM_CRYPTO_METHOD_TLSv1_0_SERVER`, `STREAM_CRYPTO_METHOD_TLSv1_1_CLIENT`, `STREAM_CRYPTO_METHOD_TLSv1_1_SERVER`, `STREAM_CRYPTO_METHOD_TLSv1_2_CLIENT`, `STREAM_CRYPTO_METHOD_TLSv1_2_SERVER` |
| PostgreSQL | `PGSQL_CONNECT_ASYNC`, `PGSQL_CONNECTION_AUTH_OK`, `PGSQL_CONNECTION_AWAITING_RESPONSE`, `PGSQL_CONNECTION_MADE`, `PGSQL_CONNECTION_SETENV`, `PGSQL_CONNECTION_SSL_STARTUP`, `PGSQL_CONNECTION_STARTED`, `PGSQL_DML_ESCAPE`, `PGSQL_POLLING_ACTIVE`, `PGSQL_POLLING_FAILED`, `PGSQL_POLLING_OK`, `PGSQL_POLLING_READING`, `PGSQL_POLLING_WRITING` |

### 5.6 가이드에 없는 페이지

- 현재 매뉴얼의 5.6 가이드 목차에는 "새 클래스", "기타 변경" 페이지가 없음
  - https://www.php.net/manual/en/migration56.classes.php, https://www.php.net/manual/en/migration56.other-changes.php 모두 Not Found

---

# 3부. mcrypt 확장의 상태

## Mcrypt 소개 (PHP 5 레거시 매뉴얼)

> 원문: https://php-legacy-docs.zend.com/manual/php5/en/intro.mcrypt.php

- 현재 php.net 매뉴얼에는 mcrypt 페이지가 없음 (https://www.php.net/manual/en/intro.mcrypt.php 는 Not Found). php.net의 Not Found 페이지가 Zend가 관리하는 PHP 4/5 레거시 매뉴얼로 안내하므로 그 페이지를 기준으로 정리함
- 경고: 이 기능은 PHP 7.1.0에서 DEPRECATED, PHP 7.2.0에서 REMOVED됨
- 대안
  - Sodium (PHP 7.2.0부터 사용 가능)
  - OpenSSL
- 참고: 이 확장은 PECL 저장소로 옮겨졌고 PHP 7.2.0부터 PHP에 번들되지 않음
- mcrypt 라이브러리에 대한 인터페이스이며 다양한 블록 알고리즘을 지원함
  - DES, TripleDES, Blowfish(기본), 3-WAY, SAFER-SK64, SAFER-SK128, TWOFISH, TEA, RC2, GOST
  - CBC, OFB, CFB, ECB 암호 모드
  - "non-free"로 간주되는 RC6, IDEA도 지원함
  - CFB/OFB는 기본이 8비트임

### 요구 사항과 설치 (레거시 매뉴얼)

> 원문: https://php-legacy-docs.zend.com/manual/php5/en/mcrypt.requirements.php , https://php-legacy-docs.zend.com/manual/php5/en/mcrypt.installation.php

- 이 함수들은 mcrypt 라이브러리를 사용함. libmcrypt-x.x.tar.gz를 http://mcrypt.sourceforge.net/ 에서 받아 동봉된 설치 안내를 따라야 함
- PECL 확장 설치 정보는 "Installation of PECL extensions" 장 참고. 릴리스, 다운로드, 소스, 관리자 정보, CHANGELOG는 https://pecl.php.net/package/mcrypt 참고

## 7.1에서 deprecated

> 원문: https://www.php.net/manual/en/migration71.deprecated.php

### ext/mcrypt

- mcrypt 확장은 거의 10년 동안 방치된 소프트웨어(abandonware)였고 사용법도 꽤 복잡했음
- 따라서 OpenSSL을 권장하며 deprecated됨
- PHP 7.2에서 코어에서 제거되어 PECL로 옮겨질 예정임

## 7.2에서 PECL로 이동

> 원문: https://www.php.net/manual/en/migration72.other-changes.php

### MCrypt를 PECL로 이동

- MCrypt 확장이 코어에서 PECL로 옮겨짐
- mcrypt 라이브러리는 2007년 이후 업데이트가 없으므로 사용을 강하게 권장하지 않음
- 대신 OpenSSL 또는 Sodium 확장을 사용해야 함

## 버전별 mcrypt 상태 요약

| 버전 | mcrypt 상태 | 근거 |
|----|----|----|
| 5.6 | 사용 가능. 키/IV 크기 검증이 엄격해짐, `mcrypt_create_iv()` 기본 source가 `MCRYPT_DEV_URANDOM` | migration56.incompatible, migration56.changed-functions |
| 7.0 | 확장 유지. `mcrypt_generic_end()`, `mcrypt_ecb()`, `mcrypt_cbc()`, `mcrypt_cfb()`, `mcrypt_ofb()` 제거 | migration70.incompatible (mcrypt aliases) |
| 7.1 | 확장 전체 deprecated | migration71.deprecated |
| 7.2 | 코어에서 제거, PECL로 이동 | migration72.other-changes, 레거시 intro.mcrypt |

- 7.0까지만 이전한다면 mcrypt는 별칭 함수 사용 여부만 확인하면 동작함
- 7.1에서는 동작하지만 deprecation 알림이 나옴
- 7.2 이상으로 가려면 PECL mcrypt 별도 설치 또는 OpenSSL/Sodium으로 교체가 필요함

## OpenSSL로 대체할 때 매뉴얼상 확인되는 사항

> 원문: https://www.php.net/manual/en/function.openssl-encrypt.php

- `openssl_encrypt()`는 PHP 5.3.0부터 있으므로 5.6 코드에서도 바로 사용 가능함
- 시그니처 (7.0 시점에는 `tag`, `aad`, `tag_length`가 없음. 이 세 매개변수는 7.1.0에서 추가)
  - 5.6/7.0: `openssl_encrypt(string $data, string $method, string $password, int $options = 0, string $iv = "")`
- `passphrase` 매개변수
  - 기대보다 짧으면 조용히 `NUL` 문자로 패딩되고, 길면 조용히 잘림
  - 이름과 달리 키 유도 함수(KDF)를 쓰지 않음. 길이가 다를 때 `NUL` 패딩 또는 잘라내기만 함
- `options`: `OPENSSL_RAW_DATA`, `OPENSSL_ZERO_PADDING` 등의 비트 OR
  - `OPENSSL_RAW_DATA`가 설정되면 원시 바이너리, 아니면 base64 인코딩된 결과를 반환함
- `iv`: 기대보다 짧으면 `NUL`로 패딩되고 경고가 발생, 길면 잘리고 경고가 발생함
- 알 수 없는 암호 알고리즘이면 `E_WARNING`, `iv`가 비어 있으면 `E_WARNING`을 발생시킴
- 매뉴얼의 "PHP 7.1 이전" 예제는 AES-128-CBC + HMAC-SHA256 + `hash_equals()` 조합임

```php
<?php
//$key previously generated safely, ie: openssl_random_pseudo_bytes
$plaintext = "message to be encrypted";
$ivlen = openssl_cipher_iv_length($cipher="AES-128-CBC");
$iv = openssl_random_pseudo_bytes($ivlen);
$ciphertext_raw = openssl_encrypt($plaintext, $cipher, $key, $options=OPENSSL_RAW_DATA, $iv);
$hmac = hash_hmac('sha256', $ciphertext_raw, $key, $as_binary=true);
$ciphertext = base64_encode( $iv.$hmac.$ciphertext_raw );
//decrypt later....
$c = base64_decode($ciphertext);
$ivlen = openssl_cipher_iv_length($cipher="AES-128-CBC");
$iv = substr($c, 0, $ivlen);
$hmac = substr($c, $ivlen, $sha2len=32);
$ciphertext_raw = substr($c, $ivlen+$sha2len);
$original_plaintext = openssl_decrypt($ciphertext_raw, $cipher, $key, $options=OPENSSL_RAW_DATA, $iv);
$calcmac = hash_hmac('sha256', $ciphertext_raw, $key, $as_binary=true);
if (hash_equals($hmac, $calcmac))// timing attack safe comparison
{
    echo $original_plaintext."\n";
}
?>
```

- 기존 mcrypt 암호문과의 호환(알고리즘 매핑, mcrypt의 패딩 방식과 OpenSSL 기본 패딩의 차이 등)은 이 매뉴얼 페이지 범위 밖이므로 별도 확인 필요

---

# 4부. 5.6 레거시 코드 이전 체크리스트

- 위 1~3부 매뉴얼 내용 중 PHP 5.6 + CakePHP 2.5 + ext-mcrypt 코드에서 실제로 걸릴 가능성이 큰 항목만 추림
- "감지"는 파싱 단계에서 바로 드러나는지, 런타임에 조용히 동작이 바뀌는지 구분한 것임

| # | 항목 | 5.6 동작 | 7.0 동작 | 감지 | 대응 | 근거 |
|----|----|----|----|----|----|----|
| 1 | `mysql_*` 함수 | 사용 가능 | 확장 제거, 함수 미정의 → fatal error | 호출 시점 | mysqli 또는 PDO로 교체 | [removed-functions.mysql](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-functions.mysql), [removed-exts-sapis](https://www.php.net/manual/en/migration70.removed-exts-sapis.php) |
| 2 | `ereg*`, `eregi*` 등 ereg 계열 | 사용 가능 | 확장 제거 | 호출 시점 | PCRE(`preg_*`)로 교체 | [removed-functions.ereg](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-functions.ereg) |
| 3 | `mssql_*`, `sybase_ct` | 사용 가능 | 확장 제거 | 호출 시점 | PDO_SQLSRV, PDO_ODBC, SQLSRV, ODBC | [removed-functions.mssql](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-functions.mssql) |
| 4 | `preg_replace()`의 `/e` 수정자 | 사용 가능 | 지원 안 함 | 호출 시점 | `preg_replace_callback()` 또는 `preg_replace_callback_array()` | [changed-functions](https://www.php.net/manual/en/migration70.changed-functions.php#migration70.changed-functions.core) |
| 5 | PHP 4 스타일 생성자 (`function Foo()` in `class Foo`) | 정상 | `__construct()`가 없으면 `E_DEPRECATED` | 로그 | `__construct()`로 변경 | [deprecated.php4-constructors](https://www.php.net/manual/en/migration70.deprecated.php#migration70.deprecated.php4-constructors) |
| 6 | 예약어 클래스명 `bool`, `int`, `float`, `string`, `null`, `true`, `false` (대소문자 무관) | 사용 가능 | 사용 불가 | 컴파일 시점 | 클래스명 변경. `resource`, `object`, `mixed`, `numeric`도 회피 | [other.classes](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.classes) |
| 7 | 간접 변수 접근 `$$foo['bar']`, `$foo->$bar['baz']`, `Foo::$bar['baz']()` | 오른쪽→왼쪽 | 왼쪽→오른쪽 | 조용히 동작 변경 | 중괄호로 의도 명시 (`${$foo['bar']}`) | [variable-handling.indirect](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.variable-handling.indirect) |
| 8 | `global $$foo->bar` | 허용 | 파싱 에러 | 컴파일 시점 | `global ${$foo->bar}` | [variable-handling.indirect](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.variable-handling.indirect) |
| 9 | `foreach` 안에서 `current()`/`key()` 등 내부 포인터 의존 | 포인터 이동 | 포인터 이동 안 함 | 조용히 동작 변경 | 포인터 의존 제거 | [foreach.array-pointer](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.foreach.array-pointer) |
| 10 | `foreach` 참조 순회 중 배열 추가 | 추가 원소 미순회 | 추가 원소도 순회 | 조용히 동작 변경 | 순회 중 수정 로직 점검 | [foreach.by-ref](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.foreach.by-ref) |
| 11 | `foreach` 값 순회 중 배열 수정 | 원본 영향 가능 | 복사본 순회 | 조용히 동작 변경 | 순회 중 수정 로직 점검 | [foreach.by-value](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.foreach.by-value) |
| 12 | `list()` 대입 순서, 빈 `list()`, 문자열 언패킹 | 역순 / 허용 / 허용 | 정순 / 에러 / 불가 | 혼합 | `str_split()` 사용, 순서 의존 제거 | [variable-handling.list](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.variable-handling.list) |
| 13 | `$HTTP_RAW_POST_DATA` | `always_populate_raw_post_data`에 따라 채워짐 (`E_DEPRECATED`) | 제거 | 조용히 undefined | `file_get_contents('php://input')` | [other.http-raw-post-data](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.http-raw-post-data), [5.6 deprecated.raw-post-data](https://www.php.net/manual/en/migration56.deprecated.php#migration56.deprecated.raw-post-data) |
| 14 | ASP 태그 `<% %>`, `<%= %>`, `<script language="php">` | `asp_tags` 설정 시 동작 | 제거 | 코드가 그대로 출력됨 | `<?php ?>`로 교체. 뷰(.ctp) 포함 점검 | [other.php-tags](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.php-tags) |
| 15 | `$x =& new Foo` | `E_DEPRECATED` | 파싱 에러 | 컴파일 시점 | `$x = new Foo` | [other.new-by-ref](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.new-by-ref) |
| 16 | 비호환 컨텍스트에서 비정적 메서드 정적 호출 (`A::f()` from `B`) | `$this`가 호출자 객체 | `$this` 미정의 | 런타임 notice/에러 | 정적 메서드화 또는 인스턴스 호출 | [other.incompatible-this](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.incompatible-this) |
| 17 | 비정적 메서드 정적 호출 일반 | `E_STRICT` | `E_DEPRECATED` | 로그 | `static` 선언 또는 인스턴스 호출 | [deprecated.static-calls](https://www.php.net/manual/en/migration70.deprecated.php#migration70.deprecated.static-calls) |
| 18 | 상속 시 메서드 시그니처 불일치 | `E_STRICT` | `E_WARNING` | 로그 | 시그니처 맞춤 | [error-handling.strict](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.error-handling.strict) |
| 19 | `set_exception_handler(function(Exception $e))` | 정상 | `Error` 발생 시 fatal | 런타임 | 타입 제거 또는 `Throwable` | [error-handling.set-exception-handler](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.error-handling.set-exception-handler) |
| 20 | 커스텀 에러 핸들러 의존 | fatal도 일부 핸들러 경유 | 많은 fatal이 `Error` 예외로 바뀜 | 런타임 | `Throwable` catch 추가 | [error-handling](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.error-handling) |
| 21 | 16진수 문자열 숫자 취급 (`"0x1A" == 26` 등) | numeric | non-numeric | 조용히 동작 변경 | `filter_var(..., FILTER_FLAG_ALLOW_HEX)` | [strings.hex](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.strings.hex) |
| 22 | 0으로 나누기 결과를 `false`로 검사 | `false` + warning | `/`는 INF/NAN, `%`는 `DivisionByZeroError` | 혼합 | 제수 사전 검사 | [integers.div-by-zero](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.integers.div-by-zero) |
| 23 | 잘못된 8진수 리터럴 (`0128`) | 조용히 잘림 | 파싱 에러 | 컴파일 시점 | 리터럴 수정 | [integers.invalid-octals](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.integers.invalid-octals) |
| 24 | `switch` 다중 `default`, 중복 매개변수명, 루프 밖 `break` | 허용/런타임 | `E_COMPILE_ERROR` | 컴파일 시점 | 코드 수정 | [other.multiple-default](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.multiple-default) |
| 25 | `func_get_args()`로 원래 인자 값 기대 | 원래 값 | 현재 값 | 조용히 동작 변경 | 매개변수 수정 전에 읽기 | [other.func-parameter-modified](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.func-parameter-modified) |
| 26 | `call_user_method()`, `set_magic_quotes_runtime()`, `set_socket_blocking()` | 사용 가능 | 제거 | 호출 시점 | `call_user_func()`, 삭제, `stream_set_blocking()` | [removed-functions](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-functions) |
| 27 | INI 파일 `#` 주석, `always_populate_raw_post_data`, `asp_tags` 지시자 | 허용 | 제거 | 기동/파싱 시점 | `;` 주석, 지시자 삭제 | [other.ini-comments](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.ini-comments), [removed-ini-directives](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-ini-directives) |
| 28 | `json_decode('')`, `34.`, `3.e3` | 허용 | JSOND에서 거부 | 조용히 결과 변경 | 입력 검증 | [other.json-to-jsond](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.json-to-jsond) |
| 29 | 커스텀 세션 핸들러 반환값 | 느슨함 | `false`/`-1` 반환 시 fatal, 그 외 비-bool은 warning | 런타임 | 반환값 정리 | [other.fixes-custom-session-handler](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.fixes-custom-session-handler) |
| 30 | 같은 값 원소의 정렬 순서 | 구현 의존 | 바뀔 수 있음 | 조용히 동작 변경 | 순서 의존 테스트 점검 | [other.sort-order](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.other.sort-order) |
| 31 | mcrypt 별칭 `mcrypt_ecb/cbc/cfb/ofb()`, `mcrypt_generic_end()` | 사용 가능 | 제거 | 호출 시점 | `mcrypt_encrypt()/mcrypt_decrypt()` + `MCRYPT_MODE_*`, `mcrypt_generic_deinit()` | [removed-functions.mcrypt](https://www.php.net/manual/en/migration70.incompatible.php#migration70.incompatible.removed-functions.mcrypt) |
| 32 | ext-mcrypt 확장 자체 | 사용 가능 | 7.0 유지, 7.1 deprecated, 7.2 코어 제거(PECL) | 버전별 | 7.2+ 목표면 OpenSSL/Sodium 교체 계획 필요 | [migration71.deprecated](https://www.php.net/manual/en/migration71.deprecated.php), [migration72.other-changes](https://www.php.net/manual/en/migration72.other-changes.php) |
| 33 | `password_hash()`의 `salt` 옵션 | 정상 | `E_DEPRECATED` | 로그 | 옵션 제거 | [deprecated.pwshash-salt-option](https://www.php.net/manual/en/migration70.deprecated.php#migration70.deprecated.pwshash-salt-option) |
| 34 | `mktime()`/`gmmktime()`의 `is_dst`, `setlocale()` 문자열 category | 허용 | 불가 | 호출 시점 | 인자 제거, `LC_*` 상수 사용 | [changed-functions](https://www.php.net/manual/en/migration70.changed-functions.php) |
| 35 | Apache 1.x SAPI 등 제거된 SAPI | 사용 가능 | 제거 | 기동 시점 | 현재 SAPI 확인 | [removed-exts-sapis](https://www.php.net/manual/en/migration70.removed-exts-sapis.php) |

### 매뉴얼 범위 밖이라 별도 확인이 필요한 항목

- CakePHP 2.5 자체의 PHP 7 호환성: 매뉴얼 범위 밖이므로 별도 확인 필요
  - 예: CakePHP 2.x 코어의 `String` 유틸리티 클래스가 7.0의 예약 클래스명 `string`(대소문자 무관)과 충돌하는지, 어느 CakePHP 2.x 버전부터 다른 이름으로 바뀌었는지는 CakePHP 문서/릴리스 노트로 확인 필요
  - CakePHP가 내부에서 `mysql_*`, PHP 4 생성자, `$HTTP_RAW_POST_DATA` 등을 쓰는지도 같은 방식으로 확인 필요
- 사용 중인 PECL/서드파티 확장(예: memcache, apc 등)의 7.0 빌드 제공 여부: 매뉴얼 범위 밖, 별도 확인 필요
- 기존 mcrypt 암호문을 OpenSSL로 복호화할 수 있는지(알고리즘, 모드, 패딩, 키 길이 매핑): 매뉴얼 범위 밖, 실제 데이터로 검증 필요
