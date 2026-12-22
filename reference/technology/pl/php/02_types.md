# PHP 타입

- 기준 버전: PHP 5.6 / 7.0
- 현재 매뉴얼은 8.x 기준이므로 5.6/7.0에 없는 기능은 "7.1+", "8.x" 처럼 표시만 함
- 5.6과 7.0의 동작 차이는 각 위치에 `5.6: ... / 7.0: ...` 형태로 표기

## 타입

> 원문: https://www.php.net/manual/en/language.types.php

- Types 챕터 구성
  - Introduction, Type System, NULL, Booleans, Integers, Floating-point numbers, Strings, Numeric strings, Arrays, Objects, Enumerations, Resources, Callables, Mixed, Void, Never, Relative class types, Singleton types, Iterables, Type declarations, Type Juggling
- 이 중 Mixed(8.0+), Void(7.1+), Never(8.1+), Relative class types의 `static`(8.0+), Singleton types(`false` 8.0+, `true` 8.2+), Enumerations(8.1+)는 5.6/7.0에 없음

## 소개

> 원문: https://www.php.net/manual/en/language.types.intro.php

- PHP의 모든 식(expression)은 값에 따라 다음 내장 타입 중 하나를 가짐
  - `null`
  - `bool`
  - `int`
  - `float` (부동소수점 수)
  - `string`
  - `array`
  - `object`
  - `callable`
  - `resource`
- PHP는 동적 타입 언어
  - 기본적으로 변수의 타입을 지정할 필요가 없으며 런타임에 결정됨
  - 타입 선언(type declaration)으로 언어의 일부를 정적으로 타입 지정할 수 있음
- 타입은 그 타입에 대해 수행할 수 있는 연산을 제한함
  - 식이나 변수를 그 타입이 지원하지 않는 연산에 쓰면 PHP는 연산을 지원하는 타입으로 값을 타입 저글링(type juggle)하려 함
  - 이 과정은 값이 쓰이는 문맥(context)에 따라 다름 → Type Juggling 섹션 참고
- 팁: 타입 비교 표(type comparison tables)에 서로 다른 타입 간 비교 예시가 많음
- 참고
  - 타입 캐스트로 식을 특정 타입으로 평가하도록 강제할 수 있음
  - `settype()` 함수로 변수 자체의 타입을 바꿀 수 있음
- 식의 값과 타입 확인: `var_dump()`
- 식의 타입 조회: `get_debug_type()` (8.0+)
  - 8.0 이전(5.6/7.0)에는 `gettype()` 사용 → 단, 정규(canonical) 타입 이름을 쓰지 않음(예: `integer`, `double`, `boolean`)
- 특정 타입인지 검사: `is_type` 계열 함수(`is_int()`, `is_string()` 등)

```php
<?php
$a_bool = true;   // a bool
$a_str  = "foo";  // a string
$a_str2 = 'foo';  // a string
$an_int = 12;     // an int

echo get_debug_type($a_bool), "\n";
echo get_debug_type($a_str), "\n";

// If this is an integer, increment it by four
if (is_int($an_int)) {
    $an_int += 4;
}
var_dump($an_int);

// If $a_bool is a string, print it out
if (is_string($a_bool)) {
    echo "String: $a_bool";
}
?>
```

- PHP 8 출력

```text
bool
string
int(16)
```

- 5.6/7.0에서 `gettype()`으로 바꾸면 `boolean`, `string`이 출력됨

## 타입 시스템

> 원문: https://www.php.net/manual/en/language.types.type-system.php

- PHP는 강한 행위적 서브타이핑(behavioral subtyping) 관계를 가진 명목적(nominal) 타입 시스템을 사용
  - 서브타입 관계는 컴파일 시점에 검사
  - 타입 검증은 런타임에 동적으로 수행
- 여러 원자 타입(atomic type)을 조합해 더 복잡한 타입을 만들 수 있음
  - 이 중 일부는 타입 선언으로 쓸 수 있음

### 원자 타입

- 내장 타입: 언어와 밀접하게 통합되어 사용자 정의 타입으로 재현할 수 없음
  - 스칼라 타입: `bool`, `int`, `float`, `string`
  - `array`
  - `object`
  - `resource`
  - `never` (8.1+)
  - `void` (7.1+)
  - 상대 클래스 타입: `self`, `parent`, `static`(8.0+ 반환형)
  - 싱글턴 타입: `false`, `true` (8.x)
  - 유닛 타입: `null`
- 사용자 정의 타입(클래스 타입)
  - 인터페이스
  - 클래스
  - 열거형(8.1+)
- `callable` 타입

#### 스칼라 타입

- `int`, `float`, `string`, `bool` 타입의 값을 스칼라로 봄

#### 사용자 정의 타입

- 인터페이스, 클래스, 열거형으로 사용자 정의 타입을 만들 수 있음
  - 이를 사용자 정의 타입 또는 클래스 타입이라 부름
- 예: `Elephant` 클래스를 정의하면 `Elephant` 타입 객체를 생성할 수 있고, 함수가 `Elephant` 타입 매개변수를 요구할 수 있음

### 복합 타입

- 여러 원자 타입을 조합한 타입
  - 교차 타입(intersection, `T&U&V`): 8.1+
  - 유니온 타입(union, `T|U|V`): 8.0+
  - DNF(`T|(X&Y)`): 8.2+
- 5.6/7.0에는 복합 타입이 없음

### 타입 별칭

- `mixed`: `object|resource|array|string|float|int|bool|null`과 같음 (8.0+)
- `iterable`: `Traversable|array`와 같음 (7.1+)
- 참고: 사용자 정의 타입 별칭은 지원하지 않음

## NULL

> 원문: https://www.php.net/manual/en/language.types.null.php

- `null` 타입은 PHP의 유닛 타입 → 값이 `null` 하나뿐임
- 정의되지 않은 변수와 `unset()`된 변수는 `null`로 평가됨

### 문법

- `null` 타입의 값은 대소문자를 구분하지 않는 상수 `null` 하나뿐임

```php
<?php
$var = NULL;
?>
```

### null로 캐스팅

- 7.2.0에서 deprecated, 8.0.0에서 제거됨 → 5.6/7.0에서는 사용 가능
- `(unset) $var`로 캐스팅해도 변수를 제거하거나 값을 unset하지 않음
  - 단지 `null` 값을 반환할 뿐임
- 참고: `is_null()`, `unset()`

## 불리언

> 원문: https://www.php.net/manual/en/language.types.boolean.php

- `bool` 타입은 값이 두 개뿐이며 진리값을 표현함
  - `true` 또는 `false`

### 문법

- 상수 `true` 또는 `false`를 사용하며 둘 다 대소문자를 구분하지 않음

```php
<?php
$foo = True; // assign the value TRUE to $foo
var_dump($foo); // bool(true)
?>
```

- 보통 bool 값을 반환하는 연산자의 결과를 제어 구조에 넘김

```php
<?php
$action = "show_version";
$show_separators = true;

// == is an operator which tests
// equality and returns a boolean
if ($action == "show_version") {
    echo "The version is 1.23";
}

// this is not necessary...
if ($show_separators == TRUE) {
    echo "<hr>\n";
}

// ...because this can be used with exactly the same meaning:
if ($show_separators) {
    echo "<hr>\n";
}
?>
```

### bool로 변환

- 명시적 변환은 `(bool)` 캐스트 사용
  - 논리 문맥에서는 자동으로 bool로 해석되므로 보통 필요 없음
- bool로 변환할 때 `false`로 취급되는 값
  - `false` 자신
  - 정수 `0`
  - 부동소수점 `0.0`, `-0.0`
  - 빈 문자열 `""`, 문자열 `"0"`
  - 원소가 0개인 배열
  - 유닛 타입 `NULL`(unset된 변수 포함)
  - bool 캐스팅 동작을 오버로드한 내부 객체(예: 값 0을 나타내는 GMP 객체)
- 그 외 모든 값은 `true` (resource, `NAN` 포함)
- 경고: `-1`도 0이 아닌 다른 수(음수든 양수든)처럼 `true`로 취급됨
- 주의: 문자열 `"0.0"`, `"false"`, `" "`(공백)은 `true`임

```php
<?php
var_dump((bool) "");        // bool(false)
var_dump((bool) "0");       // bool(false)
var_dump((bool) 1);         // bool(true)
var_dump((bool) -2);        // bool(true)
var_dump((bool) "foo");     // bool(true)
var_dump((bool) 2.3e5);     // bool(true)
var_dump((bool) array(12)); // bool(true)
var_dump((bool) array());   // bool(false)
var_dump((bool) "false");   // bool(true)
?>
```

## 정수

> 원문: https://www.php.net/manual/en/language.types.integer.php

- `int`는 플랫폼에 따라 범위가 다른 유한한 부호 있는 정수
  - 범위: `PHP_INT_MIN` ~ `PHP_INT_MAX`
- 관련: 부동소수점 수, 임의 정밀도(BCMath), 임의 길이 정수(GMP)

### 문법

- 10진수, 16진수, 8진수, 2진수 표기 가능
- 음수는 부정 연산자(`-`)로 표기
- 8진수: 앞에 `0`을 붙임
  - `0o`/`0O` 접두사: 8.1+
- 16진수: 앞에 `0x`
- 2진수: 앞에 `0b` (5.4.0+)
- 숫자 사이 밑줄(`_`) 구분자: 7.4+

```php
<?php
$a = 1234; // decimal number
$a = 0123; // octal number (equivalent to 83 decimal)
$a = 0o123; // octal number (as of PHP 8.1.0)
$a = 0x1A; // hexadecimal number (equivalent to 26 decimal)
$a = 0b11111111; // binary number (equivalent to 255 decimal)
$a = 1_234_567; // decimal number (as of PHP 7.4.0)
?>
```

- 5.6/7.0에서 유효한 줄: `1234`, `0123`, `0x1A`, `0b11111111`
- 정수 리터럴의 형식 구조(8.1.0 기준, 이전에는 `0o`/`0O` 불가, 7.4.0 이전에는 밑줄 불가)

```text
decimal     : [1-9][0-9]*(_[0-9]+)*
            | 0

hexadecimal : 0[xX][0-9a-fA-F]+(_[0-9a-fA-F]+)*

octal       : 0[oO]?[0-7]+(_[0-7]+)*

binary      : 0[bB][01]+(_[01]+)*

integer     : decimal
            | hexadecimal
            | octal
            | binary
```

- 5.6/7.0 기준으로는 밑줄 부분과 `[oO]?`를 빼고 읽으면 됨

### 잘못된 8진수 리터럴 (5.6 vs 7.0)

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 5.6: 잘못된 숫자가 들어간 8진수 리터럴은 조용히 잘림(`0128`은 `012`로 취급)
- 7.0: 잘못된 8진수 리터럴은 parse error

### 정수 크기

- `int` 크기는 플랫폼에 따라 다름
  - 보통 최대값 약 20억(32비트 부호 있는 정수)
  - 64비트 플랫폼은 보통 최대값 약 9E18
- PHP는 부호 없는 정수(unsigned int)를 지원하지 않음
- 관련 상수
  - `PHP_INT_SIZE`: 크기(바이트)
  - `PHP_INT_MAX`: 최대값
  - `PHP_INT_MIN`: 최소값 (7.0.0에서 추가, 5.6에는 없음 → `-PHP_INT_MAX - 1` 사용)
- 참고(5.6 vs 7.0): 5.x의 Windows 64비트 빌드는 int가 32비트였고, 7.0부터 Windows 64비트 빌드에서도 64비트 정수를 지원함 (7.0 "Integer Semantics"/64-bit 지원 변경)

### 정수 오버플로

- `int` 범위를 벗어난 수를 만나면 `float`로 해석함
- `int` 범위를 벗어나는 결과를 내는 연산도 `float`를 반환함

```php
<?php
$large_number = 50000000000000000000;
var_dump($large_number);         // float(5.0E+19)

var_dump(PHP_INT_MAX + 1);       // 32-bit system: float(2147483648)
                                 // 64-bit system: float(9.2233720368548E+18)
?>
```

- 음수 정수 리터럴은 양수 리터럴에 부정 연산자를 적용한 것
  - 그래서 `PHP_INT_MIN`은 리터럴로 쓸 수 없음
  - `-9223372036854775808`에서 `9223372036854775808`은 64비트 int 범위를 넘으므로 부정 전에 float로 해석됨
  - 32비트의 `-2147483648`도 마찬가지
  - `PHP_INT_MIN`이나 `-9223372036854775807 - 1` 같은 식을 사용할 것

```php
<?php
var_dump(-9223372036854775808);     // 64-bit system: float(-9.223372036854776E+18)
var_dump(-9223372036854775807 - 1); // 64-bit system: int(-9223372036854775808)
var_dump(PHP_INT_MIN);              // 32-bit system: int(-2147483648)
                                    // 64-bit system: int(-9223372036854775808)
?>
```

- 위 예시의 `PHP_INT_MIN`은 7.0+

### 정수 나눗셈

- PHP에는 정수 나눗셈 연산자가 없음
  - `intdiv()` 함수 사용 (7.0.0에서 추가, 5.6에는 없음)
- `1/2`는 float `0.5`
- int로 캐스팅하면 0 방향으로 버림, `round()`로 더 세밀하게 반올림 제어 가능

```php
<?php
var_dump(25/7);         // float(3.5714285714286)
var_dump((int) (25/7)); // int(3)
var_dump(round(25/7));  // float(4)
?>
```

### 0으로 나누기 (5.6 vs 7.0)

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 5.6: `/`, `%`의 제수가 0이면 `E_WARNING`과 함께 `false` 반환
- 7.0
  - `/`: IEEE 754에 따라 `+INF`, `-INF`, `NAN` float 반환(경고는 유지)
  - `%`: `DivisionByZeroError` 예외 발생

```php
<?php
var_dump(3/0);
var_dump(0/0);
var_dump(0%0);
?>
```

- PHP 5 출력

```text
Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)
```

- PHP 7 출력

```text
Warning: Division by zero in %s on line %d
float(INF)

Warning: Division by zero in %s on line %d
float(NAN)

PHP Fatal error:  Uncaught DivisionByZeroError: Modulo by zero in %s line %d
```

### 비트 시프트 (5.6 vs 7.0)

- 음수만큼 시프트
  - 5.6: `1 >> -1`은 `int(0)`
  - 7.0: `ArithmeticError` 발생
- int 비트 폭을 넘는 시프트
  - 5.6: 아키텍처에 따라 결과가 다름
  - 7.0: 항상 0

```php
<?php
var_dump(1 >> -1);
?>
```

```text
Fatal error: Uncaught ArithmeticError: Bit shift by negative number in /tmp/test.php:2
Stack trace:
#0 {main}
  thrown in /tmp/test.php on line 2
```

### int로 변환

- 명시적 변환은 `(int)` 캐스트
  - 연산자, 함수, 제어 구조가 int 인자를 요구하면 자동 변환되므로 대부분 필요 없음
  - `intval()` 함수로도 변환 가능
- resource를 int로 변환하면 런타임에 PHP가 부여한 고유 리소스 번호가 됨

#### bool에서

- `false`는 `0`, `true`는 `1`

#### float에서

- 0 방향으로 버림
- 8.1.0부터 정밀도를 잃는 정수가 아닌 float를 암묵적으로 int로 변환하면 deprecation 알림 발생 → 5.6/7.0은 조용히 버림

```php
<?php
function foo($value): int {
  return $value;
}

var_dump(foo(8.1)); // "Deprecated: Implicit conversion from float 8.1 to int loses precision" as of PHP 8.1.0
var_dump(foo(8.1)); // 8 prior to PHP 8.1.0
var_dump(foo(8.0)); // 8 in both cases

var_dump((int) 8.1); // 8 in both cases
var_dump(intval(8.1)); // 8 in both cases
?>
```

- 위 예시의 반환 타입 선언 `: int`는 7.0+ (5.6에서는 문법 에러)
- float가 int 범위를 벗어나면(32비트 약 ±2.15e+9 = 2^31, 64비트 약 ±9.22e+18 = 2^63) 결과는 정의되지 않음
  - float가 정확한 int 결과를 낼 만큼 정밀도가 없기 때문
  - 8.5.0부터 `E_WARNING`, 이전에는 진단 없음
- 참고: `NaN`, `Inf`, `-Inf`를 int로 캐스팅하면 항상 0
  - 5.6: 결과가 정의되지 않고 플랫폼에 따라 다름(64비트에서 `PHP_INT_MIN`이 나오는 경우가 있음)
  - 7.0: 플랫폼과 관계없이 항상 0 (7.0의 Integer Semantics 변경)
- 경고: 값을 모르는 소수를 int로 캐스팅하지 말 것 → 예상치 못한 결과가 나올 수 있음

```php
<?php
echo (int) ( (0.1+0.7) * 10 ); // echoes 7!
?>
```

#### string에서

- 숫자 문자열(numeric) 또는 숫자로 시작하는 문자열(leading numeric)이면 해당 정수 값
- 그 외에는 0

#### NULL에서

- `null`은 항상 0

#### 그 밖의 타입에서

- 다른 타입에서 int로의 변환 동작은 정의되지 않음
- 관찰된 동작에 의존하지 말 것 → 예고 없이 바뀔 수 있음

## 부동소수점 수

> 원문: https://www.php.net/manual/en/language.types.float.php

- float, double, real number라고도 부름

```php
<?php
$a = 1.234;
$b = 1.2e3;
$c = 7E-10;
$d = 1_234.567; // as of PHP 7.4.0
?>
```

- 형식 구조(7.4.0 이전에는 밑줄 불가)

```text
LNUM          [0-9]+(_[0-9]+)*
DNUM          ({LNUM}?"."{LNUM}) | ({LNUM}"."{LNUM}?)
EXPONENT_DNUM (({LNUM} | {DNUM}) [eE][+-]? {LNUM})
```

- 크기는 플랫폼에 따라 다르지만, 보통 최대 약 1.8e308에 약 14자리 10진 정밀도(64비트 IEEE 형식)

### 부동소수점 정밀도

- 경고: 부동소수점 수는 정밀도가 제한됨
  - 시스템에 따라 다르지만 보통 IEEE 754 배정밀도 형식 사용
  - 반올림으로 인한 최대 상대 오차는 1.11e-16 수준
  - 기본 연산이 아니면 오차가 더 커질 수 있고, 여러 연산을 이어 하면 오차 전파도 고려해야 함
- `0.1`, `0.7`처럼 10진수로는 정확히 표현되는 유리수도 내부적으로 쓰는 2진수로는 정확히 표현되지 않음
  - 가수부 크기와 관계없음
  - 내부 2진 표현으로 변환할 때 약간의 정밀도 손실 발생
  - 예: `floor((0.1+0.7)*10)`은 기대한 8이 아니라 보통 7을 반환함 → 내부 표현이 `7.9999999999999991118...` 정도이기 때문
- 따라서 부동소수점 결과를 마지막 자리까지 믿지 말고, 부동소수점 수를 직접 동등 비교하지 말 것
- 더 높은 정밀도가 필요하면 임의 정밀도 수학 함수(BCMath)나 gmp 함수 사용

### float로 변환

#### string에서

- 숫자 문자열 또는 숫자로 시작하는 문자열이면 해당 float 값, 그 외에는 0

#### 그 밖의 타입에서

- 먼저 int로 변환한 뒤 float로 변환함
- 참고: int로 변환할 때 동작이 정의되지 않은 타입은 float 변환도 마찬가지로 정의되지 않음

### float 비교

- 내부 표현 방식 때문에 float의 동등 비교는 문제가 있음
- 반올림으로 인한 상대 오차의 상한(machine epsilon, unit roundoff)을 이용해 비교
- 아래 예는 `$a`와 `$b`가 소수점 5자리까지 같은지 확인

```php
<?php
$a = 1.23456789;
$b = 1.23456780;
$epsilon = 0.00001;

if (abs($a - $b) < $epsilon) {
    echo "true";
}
?>
```

- 참고: `PHP_FLOAT_EPSILON` 상수는 7.2+ → 5.6/7.0에서는 직접 epsilon 값을 정해야 함

### NaN

- 일부 수치 연산은 상수 `NAN`으로 표현되는 값을 결과로 냄
  - 부동소수점 계산에서 정의되지 않거나 표현할 수 없는 값
- `NAN`을 다른 값(자기 자신 포함)과 느슨하게든 엄격하게든 비교하면 `true`와의 비교를 제외하고 항상 `false`
- `NAN`은 여러 다른 값을 대표하므로 비교하지 말고 `is_nan()`으로 검사할 것

## 문자열

> 원문: https://www.php.net/manual/en/language.types.string.php

- `string`은 문자의 나열이며 문자 하나는 바이트 하나와 같음
  - PHP는 256개 문자 집합만 지원 → 네이티브 유니코드 지원 없음
- 참고: 32비트 빌드에서 문자열 최대 길이는 2GB(2147483647바이트)
  - 5.6: 64비트 빌드에서도 2GB 제한
  - 7.0: 64비트 빌드에서는 특별한 길이 제한 없음

### 문법

- 문자열 리터럴 지정 방법 네 가지
  - 작은따옴표
  - 큰따옴표
  - heredoc 문법
  - nowdoc 문법 (5.3.0+)

#### 작은따옴표

- 가장 간단한 방법은 작은따옴표(`'`)로 감싸는 것
- 작은따옴표 자체를 쓰려면 백슬래시로 escape(`\'`)
- 백슬래시 자체를 쓰려면 두 번(`\\`)
- 그 외 백슬래시는 모두 문자 그대로 취급
  - `\r`, `\n` 같은 escape 시퀀스도 특별한 의미 없이 그대로 출력됨
- 참고: 큰따옴표, heredoc과 달리 변수와 특수 문자 escape 시퀀스가 확장되지 않음

```php
<?php
echo 'this is a simple string', PHP_EOL;

echo 'You can also have embedded newlines in
strings this way as it is
okay to do', PHP_EOL;

// Outputs: Arnold once said: "I'll be back"
echo 'Arnold once said: "I\'ll be back"', PHP_EOL;

// Outputs: You deleted C:\*.*?
echo 'You deleted C:\\*.*?', PHP_EOL;

// Outputs: You deleted C:\*.*?
echo 'You deleted C:\*.*?', PHP_EOL;

// Outputs: This will not expand: \n a newline
echo 'This will not expand: \n a newline', PHP_EOL;

// Outputs: Variables do not $expand $either
echo 'Variables do not $expand $either', PHP_EOL;
?>
```

#### 큰따옴표

- 큰따옴표(`"`)로 감싸면 다음 escape 시퀀스를 해석함

| 시퀀스 | 의미 |
| --- | --- |
| `\n` | 줄바꿈(LF, ASCII 0x0A(10)) |
| `\r` | 캐리지 리턴(CR, ASCII 0x0D(13)) |
| `\t` | 수평 탭(HT, ASCII 0x09(9)) |
| `\v` | 수직 탭(VT, ASCII 0x0B(11)) |
| `\e` | escape(ESC, ASCII 0x1B(27)) |
| `\f` | 폼 피드(FF, ASCII 0x0C(12)) |
| `\\` | 백슬래시 |
| `\$` | 달러 기호 |
| `\"` | 큰따옴표 |
| `\[0-7]{1,3}` | 8진수 표기 문자(예: `"\101" === "A"`), 1바이트를 넘으면 조용히 오버플로(`"\400" === "\000"`) |
| `\x[0-9A-Fa-f]{1,2}` | 16진수 표기 문자(예: `"\x41" === "A"`) |
| `\u{[0-9A-Fa-f]+}` | 유니코드 코드포인트를 UTF-8 표현으로 출력, 중괄호 필수(예: `"\u{41}" === "A"`) |

- `\u{...}`는 7.0.0에서 추가됨
  - 주의(7.0): 문자열에 `\u{` 뒤에 잘못된 시퀀스가 오면 fatal error → 앞의 백슬래시를 escape해야 함(`\\u{`)
  - 5.6에서는 `"\u{41}"`가 문자 그대로 `\u{41}`
- 작은따옴표와 마찬가지로 다른 문자를 escape하면 백슬래시도 함께 출력됨
- 큰따옴표 문자열에서는 변수 이름이 확장됨 → 문자열 보간(string interpolation) 참고

#### Heredoc

- 세 번째 방법: `<<<` 연산자 뒤에 식별자, 줄바꿈, 문자열 본문, 같은 식별자로 닫음
- 닫는 식별자는 다른 레이블과 같은 이름 규칙을 따름
  - 영숫자와 밑줄만 포함, 숫자가 아닌 문자나 밑줄로 시작
- 7.3.0부터(유연한 heredoc)
  - 닫는 식별자를 스페이스나 탭으로 들여쓸 수 있고, 그 들여쓰기만큼 본문 각 줄 앞의 공백이 제거됨
  - 닫는 식별자 뒤에 세미콜론이나 줄바꿈이 없어도 됨
- 5.6/7.0 규칙(7.3.0 이전)
  - 닫는 식별자는 반드시 줄의 첫 번째 열에서 시작해야 함
  - 닫는 식별자가 있는 줄에는 세미콜론(`;`) 외에 다른 문자가 있으면 안 됨
    - 식별자를 들여쓰면 안 되고, 세미콜론 앞뒤에 공백이나 탭이 있어도 안 됨
  - 닫는 식별자 앞의 첫 문자는 OS가 정의한 줄바꿈이어야 함(UNIX, macOS는 `\n`)
  - 닫는 구분자 뒤에도 줄바꿈이 와야 함
  - 이 규칙을 어겨 닫는 식별자가 "깨끗"하지 않으면 닫는 식별자로 인식되지 않고 PHP가 계속 찾음
    - 현재 파일 끝까지 적절한 닫는 식별자가 없으면 마지막 줄에서 parse error

```php
<?php
class foo {
    public $bar = <<<EOT
bar
    EOT;
}
// Identifier must not be indented
?>
```

- 위 예시는 7.3.0 이전에 잘못된 코드

```php
<?php
class foo {
    public $bar = <<<EOT
bar
EOT;
}
?>
```

- 위 예시는 7.3.0 이전에도 유효
- 변수를 포함한 heredoc은 클래스 프로퍼티 초기화에 쓸 수 없음
- 7.3+ 예시(들여쓴 닫는 식별자, 들여쓰기 불일치 ParseError, 탭/스페이스 혼용 금지, 닫는 식별자 뒤 식 이어 쓰기)는 5.6/7.0과 무관하므로 생략
- 경고(7.3+ 포함 공통 원칙): 본문에 등장하는 단어를 닫는 식별자로 고르지 말 것

##### heredoc의 동작

- heredoc 텍스트는 큰따옴표 없는 큰따옴표 문자열처럼 동작함
  - heredoc 안의 따옴표는 escape할 필요 없음
  - 위 escape 코드는 그대로 사용 가능
  - 변수가 확장됨 → 복잡한 변수를 표현할 때 문자열과 같은 주의가 필요함

```php
<?php
$str = <<<EOD
Example of string
spanning multiple lines
using heredoc syntax.
EOD;

/* More complex example, with variables. */
class foo
{
    var $foo;
    var $bar;

    function __construct()
    {
        $this->foo = 'Foo';
        $this->bar = array('Bar1', 'Bar2', 'Bar3');
    }
}

$foo = new foo();
$name = 'MyName';

echo <<<EOT
My name is "$name". I am printing some $foo->foo.
Now, I am printing some {$foo->bar[1]}.
This should print a capital 'A': \x41
EOT;
?>
```

```text
My name is "MyName". I am printing some Foo.
Now, I am printing some Bar2.
This should print a capital 'A': A
```

- heredoc은 함수 인자로 전달할 수 있음
- static 변수, 클래스 프로퍼티/상수를 heredoc으로 초기화할 수 있음(5.3.0+)
- 여는 식별자를 큰따옴표로 감쌀 수 있음(`<<<"FOOBAR"`, 5.3.0+)

#### Nowdoc

- nowdoc과 작은따옴표 문자열의 관계 = heredoc과 큰따옴표 문자열의 관계
- heredoc과 비슷하지만 문자열 보간을 하지 않음
  - PHP 코드나 큰 텍스트 블록을 escape 없이 넣기에 적합
  - 파싱하지 않을 텍스트 블록을 선언한다는 점에서 SGML의 `<![CDATA[ ]]>`와 비슷함
- `<<<` 뒤의 식별자를 작은따옴표로 감쌈(예: `<<<'EOT'`)
- heredoc 식별자 규칙이 모두 적용됨(특히 닫는 식별자 위치 규칙)

```php
<?php
echo <<<'EOD'
Example of string spanning multiple lines
using nowdoc syntax. Backslashes are always treated literally,
e.g. \\ and \'.
EOD;
```

```text
Example of string spanning multiple lines
using nowdoc syntax. Backslashes are always treated literally,
e.g. \\ and \'.
```

```php
<?php
class foo
{
    public $foo;
    public $bar;

    function __construct()
    {
        $this->foo = 'Foo';
        $this->bar = array('Bar1', 'Bar2', 'Bar3');
    }
}

$foo = new foo();
$name = 'MyName';

echo <<<'EOT'
My name is "$name". I am printing some $foo->foo.
Now, I am printing some {$foo->bar[1]}.
This should not print a capital 'A': \x41
EOT;
?>
```

```text
My name is "$name". I am printing some $foo->foo.
Now, I am printing some {$foo->bar[1]}.
This should not print a capital 'A': \x41
```

```php
<?php
class foo {
    public $bar = <<<'EOT'
bar
EOT;
}
?>
```

### 문자열 보간

- 큰따옴표나 heredoc으로 지정한 문자열 안에서 변수를 치환할 수 있음
- 기본(basic) 문법과 고급(advanced) 문법 두 가지

#### 기본 문법

- 달러 기호(`$`)를 만나면 뒤따르는 변수 이름에 쓸 수 있는 문자들을 변수 이름으로 해석해 치환함

```php
<?php
$juice = "apple";

echo "He drank some $juice juice." . PHP_EOL;

?>
```

```text
He drank some apple juice.
```

- 형식 구조

```text
string-variable::
     variable-name   (offset-or-property)?
   | ${   expression   }

offset-or-property::
     offset-in-string
   | property-in-string

offset-in-string::
     [   name   ]
   | [   variable-name   ]
   | [   integer-literal   ]

property-in-string::
     ->  name

variable-name::
     $   name

name::
     [a-zA-Z_\x80-\xff][a-zA-Z0-9_\x80-\xff]*
```

- `${ expression }` 문법은 8.2.0에서 deprecated → 5.6/7.0에서는 정상 동작, 이전 대비 `{$var}` 형태 권장
- 참고: 유효한 이름을 만들 수 없으면 달러 기호는 그대로 남음

```php
<?php
echo "No interpolation $  has happened\n";
echo "No interpolation $\n has happened\n";
echo "No interpolation $2 has happened\n";
?>
```

```text
No interpolation $  has happened
No interpolation $
 has happened
No interpolation $2 has happened
```

- 배열의 첫 번째 차원 값이나 프로퍼티 보간

```php
<?php
$juices = array("apple", "orange", "string_key" => "purple");

echo "He drank some $juices[0] juice.";
echo PHP_EOL;
echo "He drank some $juices[1] juice.";
echo PHP_EOL;
echo "He drank some $juices[string_key] juice.";
echo PHP_EOL;

class A {
    public $s = "string";
}

$o = new A();

echo "Object value: $o->s.";
?>
```

```text
He drank some apple juice.
He drank some orange juice.
He drank some purple juice.
Object value: string.
```

- 참고: 기본 문법에서 배열 키는 따옴표 없이 써야 하므로 상수를 키로 쓸 수 없음 → 고급 문법 사용
- 음수 숫자 인덱스(`$string[-2]`): 7.1+
- 더 복잡한 것은 고급 문법을 써야 함

#### 고급(중괄호) 문법

- 임의의 접근자를 가진 변수를 보간할 수 있음
- 문자열 표현이 있는 스칼라 변수, 배열 원소, 객체 프로퍼티(static 포함)를 포함할 수 있음
- 문자열 밖에서 쓰는 것과 똑같이 식을 쓰고 `{`와 `}`로 감쌈
- `{`는 escape할 수 없으므로 `$`가 `{` 바로 뒤에 올 때만 인식됨
  - 문자 그대로 `{$`를 얻으려면 `{\$` 사용

```php
<?php
const DATA_KEY = 'const-key';
$great = 'fantastic';
$arr = [
    '1',
    '2',
    '3',
    [41, 42, 43],
    'key' => 'Indexed value',
    'const-key' => 'Key with minus sign',
    'foo' => ['foo1', 'foo2', 'foo3']
];

// Won't work, outputs: This is { fantastic}
echo "This is { $great}" . PHP_EOL;

// Works, outputs: This is fantastic
echo "This is {$great}" . PHP_EOL;

// To show curly braces in the output:
echo "This is {{$great}}" . PHP_EOL;

class Square {
    public $width;

    public function __construct(int $width) { $this->width = $width; }
}

$square = new Square(5);

// Works
echo "This square is {$square->width}00 centimeters wide." . PHP_EOL;


// Works, quoted keys only work using the curly brace syntax
echo "This works: {$arr['key']}" . PHP_EOL;


// Works
echo "This works: {$arr[3][2]}" . PHP_EOL;

echo "This works: {$arr[DATA_KEY]}" . PHP_EOL;

// When using multidimensional arrays, always use braces around arrays
// when inside of strings
echo "This works: {$arr['foo'][2]}" . PHP_EOL;

echo "This works: {$obj->values[3]->name}" . PHP_EOL;

echo "This works: {$obj->$staticProp}" . PHP_EOL;

// Won't work, outputs: C:\directory\{fantastic}.txt
echo "C:\directory\{$great}.txt" . PHP_EOL;

// Works, outputs: C:\directory\fantastic.txt
echo "C:\\directory\\{$great}.txt" . PHP_EOL;
?>
```

- 5.6에서 위 예시를 돌리려면 `__construct(int $width)`의 `int` 타입 선언을 빼야 함(스칼라 타입 선언은 7.0+)
- 참고: 임의의 식을 허용하므로 고급 문법 안에서 가변 변수도 쓸 수 있음

### 문자 단위 접근과 수정

- 문자열 뒤에 대괄호로 0부터 시작하는 오프셋을 지정해 문자에 접근·수정 가능(예: `$str[42]`)
  - 문자열을 문자 배열로 생각하면 됨
  - 여러 문자를 추출·교체하려면 `substr()`, `substr_replace()` 사용
- 음수 문자열 오프셋(끝에서부터): 7.1+
  - 5.6/7.0: 음수 오프셋 읽기는 `E_NOTICE`와 함께 빈 문자열, 쓰기는 `E_WARNING`과 함께 문자열 변경 없음
- 중괄호 접근 `$str{42}`
  - 5.6/7.0에서는 `$str[42]`와 같은 의미로 사용 가능
  - 7.4.0에서 deprecated, 8.0.0에서 제거 → 이전 시 대괄호로 바꿔 둘 것
- 경고
  - 범위를 벗어난 오프셋에 쓰면 문자열이 공백으로 채워짐
  - 정수가 아닌 타입은 정수로 변환됨
  - 잘못된 오프셋 타입은 `E_WARNING`
  - 할당한 문자열의 첫 문자만 사용됨
  - 빈 문자열 할당: 7.1.0부터 fatal error, 5.6/7.0에서는 NULL 바이트가 할당됨
- 경고: PHP 문자열은 내부적으로 바이트 배열이므로 대괄호 접근·수정은 멀티바이트 안전하지 않음
  - ISO-8859-1 같은 싱글바이트 인코딩 문자열에서만 쓸 것
- 참고: 빈 문자열에 빈 인덱스 연산자(`$str[] = ...`)
  - 7.1.0부터 fatal error
  - 5.6/7.0에서는 빈 문자열이 조용히 배열로 변환됨

```php
<?php
// Get the first character of a string
$str = 'This is a test.';
$first = $str[0];
var_dump($first);

// Get the third character of a string
$third = $str[2];
var_dump($third);

// Get the last character of a string.
$str = 'This is still a test.';
$last = $str[strlen($str)-1];
var_dump($last);

// Modify the last character of a string
$str = 'Look at the sea';
$str[strlen($str)-1] = 'e';
var_dump($str);
?>
```

- 문자열 오프셋은 정수 또는 정수 형태의 문자열이어야 함
  - 8.0.0부터: 그 외 문자열은 `TypeError`, 단 정수로 시작하고 다른 문자가 뒤따르는 문자열은 `E_WARNING`과 함께 앞부분 정수로 해석
  - 8.0.0 이전: `TypeError` 없이 `E_WARNING`

```php
<?php
$str = 'abc';

$keys = [ '1', '1.0', 'x', '1x' ];

foreach ($keys as $keyToTry) {
    var_dump(isset($str[$keyToTry]));

    try {
        var_dump($str[$keyToTry]);
    } catch (TypeError $e) {
        echo $e->getMessage(), PHP_EOL;
    }

    echo PHP_EOL;
}
?>
```

- PHP 7 출력

```text
bool(true)
string(1) "b"

bool(false)

Warning: Illegal string offset '1.0' in example.php on line 10
string(1) "b"

bool(false)

Warning: Illegal string offset 'x' in example.php on line 10
string(1) "a"

bool(false)

Notice: A non well formed numeric value encountered in example.php on line 10
string(1) "b"
```

- 해석(7.x): `'x'`는 0으로 변환되어 `"a"`, `'1.0'`과 `'1x'`는 1로 변환되어 `"b"`
- 5.6 참고: `TypeError` 클래스가 없으므로 `catch (TypeError $e)` 블록은 동작하지 않음(파싱은 되지만 잡히는 예외 없음)
- 참고: 배열이나 적절한 인터페이스를 구현한 객체가 아닌 다른 타입의 변수에 `[]`나 `{}`로 접근하면 조용히 `null` 반환
- 참고: 문자열 리터럴 안의 문자도 `[]`나 `{}`로 접근 가능(`{}`는 7.4 deprecated, 8.0 제거)

### 유용한 함수와 연산자

- 문자열 연결은 `.`(점) 연산자 사용, `+`(덧셈)는 안 됨
- 문자열 함수, PCRE 정규 표현식 함수(고급 찾기/바꾸기), URL 문자열 함수, 암호화/복호화 함수(Sodium, Hash), 문자 타입 함수 참고
  - Sodium은 7.2+ 코어 확장 → 5.6/7.0 레거시에서 ext-mcrypt를 쓰는 배경이 여기 있음(mcrypt는 7.1 deprecated, 7.2에서 코어 제외)

### string으로 변환

- `(string)` 캐스트 또는 `strval()` 함수
- 문자열이 필요한 식에서는 자동 변환
  - `echo`, `print` 사용 시, 변수를 문자열과 비교할 때 등
- `true`는 `"1"`, `false`는 `""`(빈 문자열)
  - bool과 string 간 상호 변환이 가능
- int, float는 숫자를 텍스트로 나타낸 문자열(float는 지수부 포함 가능, 예: `4.1E+6`)
- 참고: 소수점 문자
  - 8.0.0부터 항상 마침표(`.`)
  - 8.0.0 이전(5.6/7.0)에는 스크립트 로케일(`LC_NUMERIC` 카테고리)에 따라 결정 → `setlocale()`로 쉼표 로케일을 쓰면 `(string) 1.5`가 `"1,5"`가 될 수 있음
- 배열은 항상 `"Array"`로 변환됨
  - 그래서 `echo`, `print`만으로는 배열 내용을 볼 수 없음
  - 원소 하나는 `echo $arr['foo']`로 확인
  - 5.6/7.0에서 배열→문자열 변환 시 `E_NOTICE`("Array to string conversion")
- 객체를 문자열로 바꾸려면 `__toString` 매직 메서드가 필요함
- resource는 항상 `"Resource id #1"` 형태로 변환됨
  - `1`은 런타임에 PHP가 부여한 리소스 번호
  - 정확한 구조에 의존하면 안 되지만, 스크립트 실행 수명 동안 리소스마다 고유하고 재사용되지 않음
  - 리소스 타입은 `get_resource_type()`으로 확인
- `null`은 항상 빈 문자열
- 배열, 객체, 리소스를 문자열로 직접 변환하면 타입 외에 유용한 정보가 없음 → `print_r()`, `var_dump()` 사용
- 영구 저장을 위해 대부분의 PHP 값을 문자열로 바꿀 수 있음 → 직렬화(`serialize()`)

### 문자열 타입의 세부 사항

- PHP 문자열은 바이트 배열과 버퍼 길이를 나타내는 정수로 구현됨
  - 바이트를 문자로 해석하는 방법에 대한 정보는 없음 → 프로그래머의 몫
- 문자열을 구성하는 값에 제한이 없음
  - 특히 값이 0인 바이트(NUL 바이트)도 어디든 허용
  - 단, 매뉴얼에서 "바이너리 안전하지 않다(not binary safe)"고 표시한 일부 함수는 NUL 바이트 이후 데이터를 무시하는 라이브러리에 문자열을 넘길 수 있음
- 이런 성질 때문에 PHP에는 별도의 "byte" 타입이 없음
  - 텍스트가 아닌 데이터(예: 네트워크 소켓에서 읽은 임의 데이터)를 반환하는 함수도 문자열을 반환함
- 문자열 리터럴의 인코딩
  - 스크립트 파일이 인코딩된 방식 그대로 인코딩됨
  - 예: `"á"`는 파일이 저장된 방식에 따라 `"\xE1"`(ISO-8859-1), `"\xC3\xA1"`(UTF-8 C형), `"\x61\xCC\x81"`(UTF-8 D형) 중 하나가 됨
  - 단, Zend Multibyte가 켜져 있으면 스크립트를 임의 인코딩으로 작성하고(명시 선언 또는 감지) 내부 인코딩으로 변환할 수 있으며, 그 내부 인코딩이 문자열 리터럴에 쓰임
- 스크립트 인코딩(또는 Zend Multibyte 사용 시 내부 인코딩)에는 제약이 있음
  - 거의 항상 UTF-8, ISO-8859-1처럼 ASCII의 호환 상위 집합이어야 함
  - 같은 바이트 값이 초기/비초기 shift 상태에서 쓰일 수 있는 상태 의존 인코딩은 문제가 될 수 있음
- 텍스트를 다루는 함수들은 문자열 인코딩에 대해 가정을 해야 하며, 함수마다 방식이 다름
  - 싱글바이트 인코딩을 가정하지만 바이트를 특정 문자로 해석할 필요는 없는 함수
    - `substr()`, `strpos()`, `strlen()`, `strcmp()` 등
    - 메모리 버퍼(바이트와 바이트 오프셋)를 다룬다고 보면 됨
  - 인코딩을 인자로 받거나 기본값을 가정하는 함수
    - `htmlentities()`, mbstring 확장 함수 대부분
  - 현재 로케일(`setlocale()`)을 쓰지만 바이트 단위로 동작하는 함수
  - 특정 인코딩(보통 UTF-8)을 가정하는 함수
    - intl 확장 대부분, PCRE 확장(`u` 수정자를 쓸 때만)
- 결국 유니코드를 쓰는 올바른 프로그램을 작성하려면 데이터를 망가뜨릴 함수를 피하고, 올바르게 동작하는 함수(주로 intl, mbstring)를 써야 함
- 유니코드를 다룰 수 있는 함수를 쓰는 것은 시작일 뿐이며 유니코드 명세를 알아야 함
  - 예: 대문자와 소문자만 있다고 가정하는 프로그램은 잘못된 가정을 하는 것

## 숫자 문자열

> 원문: https://www.php.net/manual/en/language.types.numeric-strings.php

- int나 float로 해석할 수 있는 PHP 문자열을 숫자 문자열(numeric string)로 봄
- 8.0.0 기준 형식 구조

```text
WHITESPACES      \s*
LNUM             [0-9]+
DNUM             ([0-9]*[\.]{LNUM}) | ({LNUM}[\.][0-9]*)
EXPONENT_DNUM    (({LNUM} | {DNUM}) [eE][+-]? {LNUM})
INT_NUM_STRING   {WHITESPACES} [+-]? {LNUM} {WHITESPACES}
FLOAT_NUM_STRING {WHITESPACES} [+-]? ({DNUM} | {EXPONENT_DNUM}) {WHITESPACES}
NUM_STRING       ({INT_NUM_STRING} | {FLOAT_NUM_STRING})
```

- 숫자로 시작하는 문자열(leading numeric string)
  - 숫자 문자열처럼 시작하고 뒤에 임의 문자가 따라오는 문자열
- 참고: 숫자 사이에 E(대소문자 무관)가 있는 문자열은 과학적 표기법 숫자로 해석됨 → 예상치 못한 결과가 나올 수 있음

```php
<?php
var_dump("0D1" == "000"); // false, "0D1" is not scientific notation
var_dump("0E1" == "000"); // true, "0E1" is 0 * (10 ^ 1), or 0
var_dump("2E1" == "020"); // true, "2E1" is 2 * (10 ^ 1), or 20
?>
```

- 실무 메모: 해시 문자열 비교에 `==`를 쓰면 `"0e123..." == "0e456..."`이 `true`가 되는 문제가 이 규칙 때문임 → `===` 또는 `hash_equals()`(5.6.0+) 사용

### 16진수 문자열 (5.6 vs 7.0)

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 5.6: `"0x1A"` 같은 16진수 문자열을 숫자 문자열로 취급
- 7.0: 16진수 문자열은 더 이상 숫자 문자열이 아님

```php
<?php
var_dump("0x123" == "291");
var_dump(is_numeric("0x123"));
var_dump("0xe" + "0x1");
var_dump(substr("foo", "0x1"));
?>
```

- PHP 5 출력

```text
bool(true)
bool(true)
int(15)
string(2) "oo"
```

- PHP 7 출력

```text
bool(false)
bool(false)
int(0)

Notice: A non well formed numeric value encountered in /tmp/test.php on line 5
string(3) "foo"
```

- 문자열이 16진수인지 확인하고 int로 변환하려면 `filter_var()` 사용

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

### 숫자 문맥에서 쓰이는 문자열

- 문자열을 숫자로 평가해야 할 때(산술 연산, int 타입 선언 등) 결과 결정 절차(8.0 기준)
  - 숫자 문자열이면
    - 정수 숫자 문자열이고 int 범위(`PHP_INT_MIN`~`PHP_INT_MAX`) 안이면 int
    - 그 외에는 float
  - 문맥이 leading numeric 문자열을 허용하고 문자열이 그에 해당하면
    - 앞부분이 정수 숫자 문자열이고 int 범위 안이면 int, 아니면 float
    - 추가로 `E_WARNING` 발생
  - 숫자 문자열이 아니면 `TypeError`

### 8.0.0 이전 동작 (5.6/7.0)

- 앞쪽 공백만 있을 때 숫자 문자열로 봄
  - 뒤쪽 공백이 있으면 leading numeric 문자열로 봄(예: `"123 "`)
- 숫자 문맥에서의 차이
  - leading numeric 문자열 사용 시 `E_WARNING` 대신 `E_NOTICE`
  - 숫자가 아닌 문자열이면 `E_WARNING`과 함께 0 반환
- 7.1.0 이전(5.6/7.0)에는 `E_NOTICE`, `E_WARNING` 둘 다 발생하지 않음 → 조용히 변환

```php
<?php
$foo = 1 + "10.5";                // $foo is float (11.5)
$foo = 1 + "-1.3e3";              // $foo is float (-1299)
$foo = 1 + "bob-1.3e3";           // TypeError as of PHP 8.0.0, $foo is integer (1) previously
$foo = 1 + "bob3";                // TypeError as of PHP 8.0.0, $foo is integer (1) previously
$foo = 1 + "10 Small Pigs";       // $foo is integer (11) and an E_WARNING is raised in PHP 8.0.0, E_NOTICE previously
$foo = 4 + "10.2 Little Piggies"; // $foo is float (14.2) and an E_WARNING is raised in PHP 8.0.0, E_NOTICE previously
$foo = "10.0 pigs " + 1;          // $foo is float (11) and an E_WARNING is raised in PHP 8.0.0, E_NOTICE previously
$foo = "10.0 pigs " + 1.0;        // $foo is float (11) and an E_WARNING is raised in PHP 8.0.0, E_NOTICE previously
?>
```

- 5.6/7.0 기준 해석: 위 모든 줄이 경고 없이 실행됨, `"bob..."`은 0으로 변환되어 결과 1

## 배열

> 원문: https://www.php.net/manual/en/language.types.array.php

- PHP 배열은 실제로 순서가 있는 맵(ordered map)
  - 맵: 값(value)을 키(key)에 연결하는 타입
  - 배열, 리스트(벡터), 해시 테이블(맵 구현), 딕셔너리, 컬렉션, 스택, 큐 등으로 쓸 수 있도록 최적화됨
  - 배열 값이 다른 배열일 수 있으므로 트리, 다차원 배열도 가능

### 문법

#### array()로 지정

- `array()` 언어 구성 요소로 생성
- 쉼표로 구분한 `key => value` 쌍을 임의 개수 받음

```text
array(
    key  => value,
    key2 => value2,
    key3 => value3,
    ...
)
```

- 마지막 원소 뒤 쉼표는 선택 사항
  - 한 줄 배열은 보통 생략(`array(1, 2)`를 `array(1, 2, )`보다 선호)
  - 여러 줄 배열은 끝에 원소를 추가하기 쉽도록 보통 붙임
- 참고: `array()` 대신 `[]`를 쓰는 짧은 배열 문법이 있음(5.4.0+)

```php
<?php
$array1 = array(
    "foo" => "bar",
    "bar" => "foo",
);

// Using the short array syntax
$array2 = [
    "foo" => "bar",
    "bar" => "foo",
];

var_dump($array1, $array2);
?>
```

#### 키 캐스팅

- 키는 int 또는 string, 값은 아무 타입이나 가능
- 키 캐스팅 규칙
  - 유효한 10진 정수를 담은 문자열은 int로 캐스팅(앞에 `+`가 붙은 경우 제외)
    - `"8"`은 `8`로 저장
    - `"08"`은 유효한 10진 정수가 아니므로 캐스팅되지 않음
  - float도 int로 캐스팅(소수부 버림): `8.7`은 `8`
  - bool도 int로 캐스팅: `true`는 `1`, `false`는 `0`
  - null은 빈 문자열로 캐스팅: `null`은 `""`
  - 배열과 객체는 키로 쓸 수 없음 → "Illegal offset type" 경고
- 같은 키를 여러 번 쓰면 마지막 값만 남음

```php
<?php
$array = array(
    1    => "a",
    "1"  => "b",
    1.5  => "c",
    true => "d",
);
var_dump($array);
?>
```

```text
array(1) {
  [1]=>
  string(1) "d"
}
```

- 모든 키가 `1`로 캐스팅되어 매번 덮어쓰이고 마지막 값 `"d"`만 남음
- PHP는 인덱스 배열과 연관 배열을 구분하지 않으므로 int 키와 string 키를 함께 쓸 수 있음

```php
<?php
$array = array(
    "foo" => "bar",
    "bar" => "foo",
    100   => -100,
    -100  => 100,
);
var_dump($array);
?>
```

```text
array(4) {
  ["foo"]=>
  string(3) "bar"
  ["bar"]=>
  string(3) "foo"
  [100]=>
  int(-100)
  [-100]=>
  int(100)
}
```

#### 키 생략

- 키는 선택 사항
  - 지정하지 않으면 지금까지 쓰인 가장 큰 int 키 + 1을 사용

```php
<?php
$array = array("foo", "bar", "hello", "world");
var_dump($array);
?>
```

```text
array(4) {
  [0]=>
  string(3) "foo"
  [1]=>
  string(3) "bar"
  [2]=>
  string(5) "hello"
  [3]=>
  string(5) "world"
}
```

- 일부 원소에만 키를 지정할 수도 있음

```php
<?php
$array = array(
         "a",
         "b",
    6 => "c",
         "d",
);
var_dump($array);
?>
```

```text
array(4) {
  [0]=>
  string(1) "a"
  [1]=>
  string(1) "b"
  [6]=>
  string(1) "c"
  [7]=>
  string(1) "d"
}
```

- 마지막 값 `"d"`는 그 앞의 가장 큰 정수 키가 6이었으므로 키 7을 받음

#### 복합 캐스팅과 덮어쓰기

```php
<?php
$array = array(
    1    => 'a',
    '1'  => 'b', // the value "a" will be overwritten by "b"
    1.5  => 'c', // the value "b" will be overwritten by "c"
    -1 => 'd',
    '01'  => 'e', // as this is not an integer string it will NOT override the key for 1
    '1.5' => 'f', // as this is not an integer string it will NOT override the key for 1
    true => 'g', // the value "c" will be overwritten by "g"
    false => 'h',
    '' => 'i',
    null => 'j', // the value "i" will be overwritten by "j"
    'k', // value "k" is assigned the key 2. This is because the largest integer key before that was 1
    2 => 'l', // the value "k" will be overwritten by "l"
);

var_dump($array);
?>
```

```text
array(7) {
  [1]=>
  string(1) "g"
  [-1]=>
  string(1) "d"
  ["01"]=>
  string(1) "e"
  ["1.5"]=>
  string(1) "f"
  [0]=>
  string(1) "h"
  [""]=>
  string(1) "j"
  [2]=>
  string(1) "l"
}
```

#### 음수 키 다음 키

```php
<?php
$array = [];

$array[-5] = 1;
$array[] = 2;

var_dump($array);
?>
```

- 8.3.0부터: 다음 키는 `-4`
- 8.3.0 이전(5.6/7.0): 다음 키는 `0`

```text
array(2) {
  [-5]=>
  int(1)
  [0]=>
  int(2)
}
```

### 대괄호로 원소 접근

- `array[key]` 문법으로 원소에 접근

```php
<?php
$array = array(
    "foo" => "bar",
    42    => 24,
    "multi" => array(
         "dimensional" => array(
             "array" => "foo"
         )
    )
);

var_dump($array["foo"]);
var_dump($array[42]);
var_dump($array["multi"]["dimensional"]["array"]);
?>
```

```text
string(3) "bar"
int(24)
string(3) "foo"
```

- 참고: 8.0.0 이전에는 대괄호와 중괄호를 바꿔 쓸 수 있었음(`$array[42]`와 `$array{42}`가 같음)
  - 7.4.0에서 deprecated, 8.0.0에서 제거
- 함수 반환값에 바로 인덱스 접근(array dereferencing): 5.4.0+

```php
<?php
function getArray() {
    return array(1, 2, 3);
}

$secondElement = getArray()[1];

var_dump($secondElement);
?>
```

- 참고: 정의되지 않은 배열 키 접근은 정의되지 않은 변수 접근과 같음
  - 8.0.0부터 `E_WARNING`, 이전(5.6/7.0)에는 `E_NOTICE`
  - 결과는 `null`
- 참고: 문자열이 아닌 스칼라 값에 배열 접근을 하면 `null`
  - 7.4.0 이전(5.6/7.0)에는 에러 메시지 없음

### 대괄호로 생성/수정

- 대괄호에 키를 지정해 값을 할당하면 기존 배열을 수정할 수 있음
- 키를 생략하면 빈 대괄호(`[]`)

```text
$arr[key] = value;
$arr[] = value;
// key may be an int or string
// value may be any value of any type
```

- `$arr`가 아직 없거나 `null`/`false`이면 새로 생성됨 → 배열을 만드는 또 다른 방법
  - 하지만 권장하지 않음
  - `$arr`에 이미 값(예: 요청 변수의 문자열)이 있으면 그 값이 남고, `[]`가 문자열 접근 연산자가 될 수 있음
  - 항상 직접 할당으로 변수를 초기화하는 편이 좋음
- 참고: 문자열에 빈 인덱스 연산자 적용 시
  - 7.1.0부터 fatal error
  - 이전(5.6/7.0)에는 문자열이 조용히 배열로 변환됨
- 참고: `false`에서 새 배열 생성은 8.1.0부터 deprecated
- 값을 바꾸려면 키로 새 값을 할당, 키/값 쌍을 제거하려면 `unset()` 호출

```php
<?php
$arr = array(5 => 1, 12 => 2);

$arr[] = 56;    // This is the same as $arr[13] = 56;
                // at this point of the script

$arr["x"] = 42; // This adds a new element to
                // the array with key "x"

unset($arr[5]); // This removes the element from the array

var_dump($arr);

unset($arr);    // This deletes the whole array

var_dump($arr);
?>
```

- 참고: 키를 지정하지 않으면 기존 최대 정수 인덱스 + 1
  - 양의 정수 인덱스가 없으면 0
  - 사용되는 최대 정수 키는 현재 배열에 존재할 필요가 없음
    - 마지막으로 재인덱싱된 이후 한 번이라도 존재했으면 됨

```php
<?php
// Create a simple array.
$array = array(1, 2, 3, 4, 5);
print_r($array);

// Now delete every item, but leave the array itself intact:
foreach ($array as $i => $value) {
    unset($array[$i]);
}
print_r($array);

// Append an item (note that the new key is 5, instead of 0).
$array[] = 6;
print_r($array);

// Re-index:
$array = array_values($array);
$array[] = 7;
print_r($array);
?>
```

```text
Array
(
    [0] => 1
    [1] => 2
    [2] => 3
    [3] => 4
    [4] => 5
)
Array
(
)
Array
(
    [5] => 6
)
Array
(
    [0] => 6
    [1] => 7
)
```

### 배열 구조 분해

- `list()` 언어 구성 요소로 배열을 개별 변수로 분해
- `[]` 형태의 짧은 구조 분해(`[$a, $b] = ...`)는 7.1+
- 키 지정 구조 분해(`['baz' => $three] = ...`, `list('baz' => $three) = ...`)도 7.1+
- 5.6/7.0에서 쓸 수 있는 형태로 옮긴 예(원문 예제는 `[...]` 형태)

```php
<?php
$source_array = ['foo', 'bar', 'baz'];

[$foo, $bar, $baz] = $source_array;

echo $foo, PHP_EOL;    // prints "foo"
echo $bar, PHP_EOL;    // prints "bar"
echo $baz, PHP_EOL;    // prints "baz"
?>
```

- 위 원문 예제는 7.1+ 문법, 5.6/7.0에서는 `list($foo, $bar, $baz) = $source_array;`
- foreach 안에서 다차원 배열 구조 분해 가능(`foreach ($arr as list($id, $name))`는 5.5.0+)

```php
<?php
$source_array = [
    [1, 'John'],
    [2, 'Jane'],
];

foreach ($source_array as [$id, $name]) {
    echo "{$id}: '{$name}'\n";
}
?>
```

- 변수를 생략하면 해당 원소는 무시됨, 구조 분해는 항상 인덱스 0부터 시작

```php
<?php
$source_array = ['foo', 'bar', 'baz'];

// Assign the element at index 2 to the variable $baz
[, , $baz] = $source_array;

echo $baz;    // prints "baz"
?>
```

- 두 변수 교환에도 쓸 수 있음(5.6/7.0: `list($b, $a) = array($a, $b);`)

```php
<?php
$a = 1;
$b = 2;

[$b, $a] = [$a, $b];

echo $a, PHP_EOL;    // prints 2
echo $b, PHP_EOL;    // prints 1
?>
```

- 참고: 할당에서 spread 연산자(`...`)는 지원하지 않음
- 참고: 정의되지 않은 키 접근은 `E_NOTICE`(8.0부터 `E_WARNING`), 결과는 `null`
- 참고: 스칼라 값을 구조 분해하면 모든 변수에 `null` 할당

#### list() 동작 변경 (5.6 vs 7.0)

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 할당 순서
  - 5.6: 역순으로 할당
  - 7.0: 정의한 순서대로 할당
  - 주로 `list()`와 `[]` 연산자를 함께 쓸 때만 영향이 있음

```php
<?php
list($a[], $a[], $a[]) = [1, 2, 3];
var_dump($a);
?>
```

- PHP 5 출력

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

- PHP 7 출력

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

- `list()` 할당 순서는 구현 세부 사항이므로 의존하지 말 것
- 빈 `list()` 할당 제거(7.0): `list() = $a;`, `list(,,) = $a;`, `list($x, list(), $y) = $a;` 모두 불가
- `list()`로 문자열 분해 불가(7.0): `str_split()` 사용

#### 참조 할당 시 자동 생성 원소 순서 (5.6 vs 7.0)

```php
<?php
$array = [];
$array["a"] =& $array["b"];
$array["b"] = 1;
var_dump($array);
?>
```

- PHP 5 출력

```text
array(2) {
  ["b"]=>
  &int(1)
  ["a"]=>
  &int(1)
}
```

- PHP 7 출력

```text
array(2) {
  ["a"]=>
  &int(1)
  ["b"]=>
  &int(1)
}
```

### 유용한 함수

- 배열 함수 섹션 참고
- 참고: `unset()`으로 키를 제거해도 재인덱싱되지 않음
  - 진짜 "제거 후 당기기"가 필요하면 `array_values()`로 재인덱싱

```php
<?php
$a = array(1 => 'one', 2 => 'two', 3 => 'three');

/* will produce an array that would have been defined as
   $a = array(1 => 'one', 3 => 'three');
   and NOT
   $a = array(1 => 'one', 2 =>'three');
*/
unset($a[2]);
var_dump($a);

$b = array_values($a);
// Now $b is array(0 => 'one', 1 =>'three')
var_dump($b);
?>
```

- `foreach` 제어 구조는 배열 전용으로 존재하며 배열을 쉽게 순회할 수 있음

### 배열에서 할 일과 하지 말 일

#### $foo[bar]가 왜 잘못인가

- 문자열 리터럴 인덱스에는 항상 따옴표를 붙일 것
  - `$foo['bar']`가 맞고 `$foo[bar]`는 틀림
- 오래된 스크립트에서 흔히 보이는 코드

```php
<?php
$foo[bar] = 'enemy';
echo $foo[bar];
// etc
?>
```

- 틀렸지만 동작하는 이유
  - 문자열 `'bar'`가 아니라 정의되지 않은 상수 `bar`를 쓴 것
  - PHP가 알려진 심볼에 해당하지 않는 bare string을 그 문자열로 자동 변환하기 때문
- 경고: 정의되지 않은 상수를 bare string으로 취급하는 대체 동작
  - 5.6/7.0/7.1: `E_NOTICE`
  - 7.2: deprecated, `E_WARNING`
  - 8.0: 제거, `Error` 예외
  - 레거시 코드에서 `$row[id]` 같은 코드는 8.0 이전 시 반드시 고쳐야 함
- 상수나 변수인 키에는 따옴표를 붙이지 말 것 → 붙이면 PHP가 해석하지 못함

```php
<?php
error_reporting(E_ALL);
ini_set('display_errors', true);
ini_set('html_errors', false);
// Simple array:
$array = array(1, 2);
$count = count($array);
for ($i = 0; $i < $count; $i++) {
    echo "\nChecking $i: \n";
    echo "Bad: " . $array['$i'] . "\n";
    echo "Good: " . $array[$i] . "\n";
    echo "Bad: {$array['$i']}\n";
    echo "Good: {$array[$i]}\n";
}
?>
```

```text
Checking 0:
Notice: Undefined index:  $i in /path/to/script.html on line 9
Bad:
Good: 1
Notice: Undefined index:  $i in /path/to/script.html on line 11
Bad:
Good: 1

Checking 1:
Notice: Undefined index:  $i in /path/to/script.html on line 9
Bad:
Good: 2
Notice: Undefined index:  $i in /path/to/script.html on line 11
Bad:
Good: 2
```

```php
<?php
// This will not work, and will result in a parse error, such as:
// Parse error: parse error, expecting T_STRING' or T_VARIABLE' or T_NUM_STRING'
// This of course applies to using superglobals in strings as well
print "Hello $arr['fruit']";
print "Hello $_GET['foo']";
?>
```

- 대괄호 안은 식이어야 하므로 함수 반환값도 인덱스로 쓸 수 있음

```php
<?php
echo $arr[somefunc($bar)];
?>
```

- 상수도 인덱스로 쓸 수 있음

```php
<?php
$error_descriptions[E_ERROR]   = "A fatal error has occurred";
$error_descriptions[E_WARNING] = "PHP issued a warning";
$error_descriptions[E_NOTICE]  = "This is just an informal notice";
?>
```

- 위 코드는 다음과 같음(`E_ERROR`는 1 등)

```php
<?php
$error_descriptions[1] = "A fatal error has occurred";
$error_descriptions[2] = "PHP issued a warning";
$error_descriptions[8] = "This is just an informal notice";
?>
```

- `$foo[bar]`처럼 쓰면 안 되는 이유
  - 나중에 PHP 팀이 상수나 키워드를 추가하거나, 다른 코드의 상수가 간섭할 수 있음
  - 예: `empty`, `default`는 예약 키워드이므로 이미 이런 식으로 쓰면 안 됨
- 참고: 큰따옴표 문자열 안에서는 배열 인덱스를 따옴표 없이 쓰는 것이 유효함(`"$foo[bar]"`)

### 배열로 변환

- int, float, string, bool, resource를 배열로 변환하면 인덱스 0에 그 값을 가진 원소 하나짜리 배열
  - `(array) $scalarValue`는 `array($scalarValue)`와 정확히 같음
- 객체를 배열로 변환하면 원소가 객체의 프로퍼티인 배열
  - 키는 멤버 변수 이름, 단 예외가 있음
    - 정수 프로퍼티는 접근 불가
    - private 변수는 변수 이름 앞에 클래스 이름이 붙음
    - protected 변수는 변수 이름 앞에 `*`가 붙음
    - 이렇게 붙는 값의 양쪽에 NUL 바이트가 있음
  - 초기화되지 않은 typed property는 조용히 버려짐(7.4+)

```php
<?php

class A {
    private $B;
    protected $C;
    public $D;
    function __construct()
    {
        $this->{1} = null;
    }
}

var_export((array) new A());
?>
```

```text
array (
  '' . "\0" . 'A' . "\0" . 'B' => NULL,
  '' . "\0" . '*' . "\0" . 'C' => NULL,
  'D' => NULL,
  1 => NULL,
)
```

- 이 NUL 바이트 때문에 예상치 못한 동작이 생길 수 있음

```php
<?php

class A {
    private $A; // This will become '\0A\0A'
}

class B extends A {
    private $A; // This will become '\0B\0A'
    public $AA; // This will become 'AA'
}

var_dump((array) new B());
?>
```

- 출력에 'AA' 키가 두 개 있는 것처럼 보이지만 하나는 실제로 `'\0A\0A'`임
- `null`을 배열로 변환하면 빈 배열

### 비교

- `array_diff()` 함수나 배열 연산자로 배열을 비교할 수 있음

### 배열 언패킹

- 배열 정의 안에서 `...` 접두사로 배열 펼치기(spread): 7.4+
- 문자열 키가 있는 배열 언패킹: 8.1+
- 5.6/7.0에서는 `array_merge()` 사용

### 예시

- 참조로 순회하면 배열 값을 직접 바꿀 수 있음

```php
<?php
$colors = array('red', 'blue', 'green', 'yellow');

foreach ($colors as &$color) {
    $color = mb_strtoupper($color);
}
unset($color); /* ensure that following writes to
$color will not modify the last array element */

print_r($colors);
?>
```

```text
Array
(
    [0] => RED
    [1] => BLUE
    [2] => GREEN
    [3] => YELLOW
)
```

- `unset($color)`를 빼먹으면 이후 `$color`에 쓰는 값이 마지막 원소를 바꿈
- 배열은 순서가 있으며 정렬 함수로 순서를 바꿀 수 있음, `count()`로 원소 수를 셈
- 배열 값이 배열일 수 있으므로 재귀·다차원 배열 가능
- 배열 할당은 항상 값 복사
  - 참조로 복사하려면 참조 연산자 사용

```php
<?php
$arr1 = array(2, 3);
$arr2 = $arr1;
$arr2[] = 4; // $arr2 is changed,
             // $arr1 is still array(2, 3)

$arr3 = &$arr1;
$arr3[] = 4; // now $arr1 and $arr3 are the same

var_dump($arr1, $arr2, $arr3);
?>
```

## 객체

> 원문: https://www.php.net/manual/en/language.types.object.php

### 객체 초기화

- 새 객체를 만들려면 `new` 문으로 클래스를 인스턴스화

```php
<?php
class foo
{
    function do_foo()
    {
        echo "Doing foo.";
    }
}

$bar = new foo;
$bar->do_foo();
?>
```

- 자세한 내용은 Classes and Objects 챕터 참고

### object로 변환

- 객체를 객체로 변환하면 변경 없음
- 다른 타입의 값을 객체로 변환하면 내장 클래스 `stdClass`의 새 인스턴스 생성
  - 값이 `null`이면 빈 인스턴스
- 배열은 키를 이름으로, 대응하는 값을 값으로 하는 프로퍼티를 가진 객체로 변환
  - 7.2.0 이전(5.6/7.0): 숫자 키 프로퍼티는 순회하지 않으면 접근할 수 없었음

```php
<?php
$obj = (object) array('1' => 'foo');
var_dump(isset($obj->{'1'})); // outputs 'bool(true)'

// Deprecated as of PHP 8.1
var_dump(key($obj)); // outputs 'string(1) "1"'
?>
```

- 5.6/7.0에서는 `isset($obj->{'1'})`이 `bool(false)`
- 그 외 값은 `scalar`라는 멤버 변수에 값이 들어감

```php
<?php
$obj = (object) 'ciao';
echo $obj->scalar;  // outputs 'ciao'
?>
```

## 열거형

> 원문: https://www.php.net/manual/en/language.types.enumerations.php

- 8.1+ 전용(`enum` 키워드) → 5.6/7.0에는 없음, 클래스 상수로 대체

## 리소스

> 원문: https://www.php.net/manual/en/language.types.resource.php

- 외부 리소스에 대한 참조를 담는 특별한 변수
- 특별한 함수로 생성되고 사용됨
  - 전체 함수 목록과 리소스 타입은 부록 참고
  - `get_resource_type()` 함수 참고

### resource로 변환

- 리소스 변수는 열린 파일, DB 연결, 이미지 캔버스 영역 등에 대한 특별한 핸들을 담으므로 resource로 변환하는 것은 의미가 없음

### 리소스 해제

- Zend 엔진의 참조 카운팅 시스템 덕분에 더 이상 참조가 없는 리소스는 자동 감지되어 가비지 컬렉터가 해제함
  - 수동으로 메모리를 해제할 일은 거의 없음
- 참고: 영구(persistent) DB 링크는 예외 → 가비지 컬렉터가 제거하지 않음

## Callable

> 원문: https://www.php.net/manual/en/language.types.callable.php

- callable: 다른 함수에 인자로 전달되는 함수나 메서드에 대한 참조
- `callable` 타입 선언으로 표현(5.4.0+)

```php
<?php
function foo(callable $callback) {
    $callback();
}
?>
```

- `array_map()`, `usort()`, `preg_replace_callback()` 등은 콜백 함수를 매개변수로 받음

### callable 만들기

- 호출할 수 있는 무언가를 나타내는 타입
  - 콜백 매개변수를 기대하는 함수·메서드에 인자로 넘기거나 직접 호출 가능
- 클래스 프로퍼티 타입 선언에는 `callable`을 쓸 수 없음 → `Closure` 사용
- 생성 방법
  - `Closure` 객체
  - 함수나 메서드 이름을 담은 문자열
  - 인덱스 0에 클래스 이름 또는 객체, 인덱스 1에 메서드 이름을 담은 배열
  - `__invoke()` 매직 메서드를 구현한 객체
- `Closure` 객체 생성 방법과 버전
  - 익명 함수 문법: 5.3.0+
  - `Closure::fromCallable()`: 7.1+
  - 화살표 함수(`fn`): 7.4+
  - first-class callable 문법(`foo(...)`): 8.1+
  - partial function application: 8.6+
  - 5.6/7.0에서는 익명 함수만 사용 가능

### 문자열/배열 callable

- 함수나 static 메서드 이름을 담은 문자열도 callable
  - 내장·사용자 정의 함수 모두 가능
  - 언어 구성 요소는 불가: `array()`, `echo`, `empty()`, `eval()`, `isset()`, `list()`, `print`, `unset()`
- static 클래스 메서드는 객체를 만들지 않고 호출 가능
  - 인덱스 0에 클래스 이름, 인덱스 1에 메서드 이름인 배열
  - 또는 `'ClassName::methodName'` 형태(5.2.3+)
- 인스턴스 메서드는 인덱스 0에 객체, 인덱스 1에 메서드 이름인 배열로 callable이 됨
- `Closure` 객체와 `callable` 타입의 주요 차이
  - `Closure`는 스코프 독립적이며 항상 호출 가능
  - `callable`은 스코프에 의존할 수 있고 직접 호출되지 않을 수도 있음
  - callable을 만들 때는 `Closure`가 권장됨
- 참고: `Closure`는 생성된 스코프에 바인딩되지만, 문자열/배열로 클래스 메서드를 가리키는 callable은 호출되는 스코프에서 해석됨
- `'parent::method'`, `["static", "method"]` 같은 문맥 의존 callable은 콜백 인자로는 쓸 수 있지만 직접 호출은 안 됨(8.2.0에서 deprecated)

```php
<?php

// An example callback function
function my_callback_function() {
    echo 'hello world!', PHP_EOL;
}

// An example callback method
class MyClass {
    static function myCallbackMethod() {
        echo 'Hello World!', PHP_EOL;
    }
}

// Type 1: Simple callback
call_user_func('my_callback_function');

// Type 2: Static class method call
call_user_func(['MyClass', 'myCallbackMethod']);

// Type 3: Object method call
$obj = new MyClass();
call_user_func([$obj, 'myCallbackMethod']);

// Type 4: Static class method call
call_user_func('MyClass::myCallbackMethod');

// Type 5: Static class method call using ::class keyword
call_user_func([MyClass::class, 'myCallbackMethod']);

// Type 6: Relative static class method call
class A {
    public static function who() {
        echo 'A', PHP_EOL;
    }
}

class B extends A {
    public static function who() {
        echo 'B', PHP_EOL;
    }
}

call_user_func(['B', 'parent::who']); // deprecated as of PHP 8.2.0

// Type 7: Objects implementing __invoke can be used as callables
class C {
    public function __invoke($name) {
        echo 'Hello ', $name;
    }
}

$c = new C();
call_user_func($c, 'PHP!');
?>
```

```text
hello world!
Hello World!
Hello World!
Hello World!
Hello World!

Deprecated: Callables of the form ["B", "parent::who"] are deprecated in script on line 44
A
Hello PHP!
```

- 5.6/7.0에서는 Deprecated 메시지 없이 실행됨, `MyClass::class`는 5.5.0+
- 참고: 이전 콜백에서 잡히지 않은 예외가 발생하면 `call_user_func()`, `call_user_func_array()`로 등록한 콜백은 호출되지 않음

## Iterable

> 원문: https://www.php.net/manual/en/language.types.iterable.php

- 7.1+ 전용 → 5.6/7.0에는 없음
- `array|Traversable`에 대한 내장 타입 별칭
  - 7.1.0 ~ 8.2.0 이전에는 의사 타입(pseudo-type)으로 타입 선언에 사용
- `foreach`, 제너레이터의 `yield from`(7.0+)에 쓸 수 있음
- 5.6/7.0에서는 타입 선언 없이 `is_array($x) || $x instanceof Traversable`로 검사

## 타입 선언

> 원문: https://www.php.net/manual/en/language.types.declarations.php

- 함수 인자, 반환값, 클래스 프로퍼티(7.4+), 클래스 상수(8.3+)에 타입 선언을 붙일 수 있음
- 호출 시점에 값이 지정한 타입인지 보장하고, 아니면 `TypeError`를 던짐
  - 5.x: `TypeError`가 없고 catchable fatal error(`E_RECOVERABLE_ERROR`) 발생
  - 7.0: `TypeError` 예외 발생
- `resource`를 제외한 PHP의 모든 타입을 사용자 영역 타입 선언에 쓸 수 있음
- 참고: 인터페이스 메서드를 구현하거나 부모 클래스의 메서드를 재정의할 때는 기존 정의와 호환되어야 함(variance 규칙)

### 버전별 지원 타입

| 버전 | 추가된 내용 |
| --- | --- |
| 5.0 | 클래스/인터페이스 이름, `self` |
| 5.1 | `array` |
| 5.4 | `callable` |
| 7.0 | 스칼라 타입(`bool`, `int`, `float`, `string`), 반환 타입 선언, `strict_types` |
| 7.1 | nullable(`?T`), `void`, `iterable` |
| 7.2 | `object` |
| 7.4 | 클래스 프로퍼티 타입 |
| 8.0 | union 타입, `mixed`, 반환 전용 `static` |
| 8.1 | 교차 타입, 반환 전용 `never` |
| 8.2 | DNF 타입, `true`, 독립형 `null`/`false` |
| 8.3 | 클래스 상수 타입 |

- 7.0 이후 항목은 현재 매뉴얼 Changelog, 7.0 이전 항목은 7.0 이전 매뉴얼과 migration70.new-features 기준
  - migration70.new-features: "스칼라 타입 선언은 PHP 5에서 도입된 클래스 이름, 인터페이스, array, callable을 보완한다"

### 스칼라 타입 (7.0+)

> 원문: https://www.php.net/manual/en/migration70.new-features.php

- 7.0에서 `string`, `int`, `float`, `bool` 매개변수 타입을 강제할 수 있게 됨
- 두 가지 방식: coercive(기본), strict

```php
<?php
// Coercive mode
function sumOfInts(int ...$ints)
{
    return array_sum($ints);
}

var_dump(sumOfInts(2, '3', 4.1));
```

```text
int(9)
```

- 경고: 스칼라 타입 이름의 별칭(`boolean`, `integer`, `double` 등)은 지원하지 않음
  - 클래스나 인터페이스 이름으로 취급됨
  - 예: `boolean` 타입 선언은 `bool` 타입이 아니라 `boolean` 클래스/인터페이스의 instanceof를 요구함

```php
<?php
    function test(boolean $param) {}
    test(true);
?>
```

```text
Warning: "boolean" will be interpreted as a class name. Did you mean "bool"? Write "\boolean" to suppress this warning in /in/9YrUX on line 2

Fatal error: Uncaught TypeError: test(): Argument #1 ($param) must be of type boolean, bool given, called in - on line 3 and defined in -:2
```

- 주의(5.6): 5.6에서 `function f(int $x)`라고 쓰면 `int`가 클래스 이름으로 해석됨
  - `f(1)` 호출 시 "Argument 1 passed to f() must be an instance of int, integer given" catchable fatal error
  - 그래서 5.6 코드에는 스칼라 타입 힌트가 없고 PHPDoc `@param int`으로만 표기하는 경우가 많음
- 7.0에서 `bool`, `int`, `float`, `string`, `null`, `true`, `false`는 클래스·인터페이스·트레이트 이름으로 쓸 수 없게 됨 (migration70.incompatible)
  - `resource`, `object`, `mixed`, `numeric`도 향후 예약어로 쓰지 말 것을 권고
  - 5.6 레거시에 `class String`, `class Object` 같은 클래스가 있으면 이전 시 이름 변경 필요

### 반환 타입 선언 (7.0+)

- 7.0에서 반환 타입 선언 추가
  - 인자 타입 선언과 같은 타입 사용 가능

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

```text
Array
(
    [0] => 6
    [1] => 15
    [2] => 24
)
```

### void

- 7.1+ 전용
- void 함수에서 참조로 반환하는 것은 8.1.0부터 deprecated

### callable 타입

- 클래스 프로퍼티 타입 선언으로 쓸 수 없음
- 함수 시그니처를 지정할 수 없음

### 참조 전달 매개변수의 타입 선언

- 참조 전달 매개변수에 타입 선언이 있으면 함수 진입 시점(호출 시작)에만 변수 타입을 검사함
  - 함수가 반환할 때는 검사하지 않음
  - 함수가 참조로 넘어온 변수의 타입을 바꿀 수 있음

```php
<?php
function array_baz(array &$param)
{
    $param = 1;
}
$var = [];
array_baz($var);
var_dump($var);
array_baz($var);
?>
```

```text
int(1)

Fatal error: Uncaught TypeError: array_baz(): Argument #1 ($param) must be of type array, int given, called in - on line 9 and defined in -:2
```

- 메시지 형식은 8.x 기준, 5.6에서는 catchable fatal error, 7.0에서는 `TypeError`

### 복합 타입 사용 참고

- union, 교차, DNF 타입은 8.x 전용 → 상세 규칙(중복·불필요 타입 컴파일 에러 등)은 생략
- nullable 문법 `?T`(= `T|null`)는 7.1+
- 5.6/7.0에서 nullable 인자를 만드는 방법: 기본값을 `null`로 지정
  - 자식 클래스에서 기본값을 바꾸면 타입 호환성 위반이 생기므로 권장되지 않음
  - 8.4부터 이 방식(암묵적 nullable)은 deprecated

```php
<?php
class C {}

function f(C $c = null) {
    var_dump($c);
}

f(new C);
f(null);
?>
```

```text
object(C)#1 (0) {
}
NULL
```

- 5.6/7.0에서 nullable 반환 타입은 표현할 방법이 없음 → 반환 타입 선언을 생략해야 함

### 예시

- 클래스/인터페이스 타입 선언: 지정한 클래스(하위 클래스 포함)나 인터페이스 구현 객체만 허용, 그 외는 7.0에서 `TypeError`(5.6은 catchable fatal error)

- 기본 반환 타입 선언(7.0+)

```php
<?php
function sum($a, $b): float {
    return $a + $b;
}

// Note that a float will be returned.
var_dump(sum(1, 2));
?>
```

```text
float(3)
```

- 객체 반환(7.0+)

```php
<?php
class C {}

function getC(): C {
    return new C;
}

var_dump(getC());
?>
```

```text
object(C)#1 (0) {
}
```

- nullable 인자/반환 타입(`?C`, `?string`): 7.1+
- 클래스 프로퍼티 타입 선언(`public int $id;`): 7.4+

### strict typing (7.0+)

- 기본적으로 PHP는 잘못된 타입의 값을 가능하면 기대하는 스칼라 타입으로 강제 변환(coerce)함
  - 예: string을 기대하는 매개변수에 int를 넘기면 string 변수를 받음
- 파일 단위로 strict 모드를 켤 수 있음
  - strict 모드에서는 타입 선언과 정확히 일치하는 값만 허용, 아니면 `TypeError`
  - 유일한 예외: int 값은 float 타입 선언을 통과함
- 경고: 내부 함수 안에서 일어나는 함수 호출은 `strict_types` 선언의 영향을 받지 않음
- `declare` 문의 `strict_types` 지시자로 켬
  - 파일의 첫 문장이어야 함
- 참고: strict typing은 strict typing이 켜진 파일 안에서 하는 함수 호출에 적용됨
  - 그 파일에서 선언된 함수에 적용되는 것이 아님
  - strict가 꺼진 파일에서 strict 파일에 정의된 함수를 호출하면 호출자의 설정(coercive)이 적용되어 값이 강제 변환됨
- 참고: strict typing은 스칼라 타입 선언에만 정의됨
- migration70 기준: 이 지시자는 매개변수 타입뿐 아니라 반환 타입, 내장 PHP 함수, 로드된 확장 함수 호출에도 영향을 줌

```php
<?php
declare(strict_types=1);

function sum(int $a, int $b) {
    return $a + $b;
}

var_dump(sum(1, 2));
var_dump(sum(1.5, 2.5));
?>
```

```text
int(3)

Fatal error: Uncaught TypeError: sum(): Argument #1 ($a) must be of type int, float given, called in - on line 9 and defined in -:4
```

- coercive 모드(기본)

```php
<?php
function sum(int $a, int $b) {
    return $a + $b;
}

var_dump(sum(1, 2));

// These will be coerced to integers: note the output below!
var_dump(sum(1.5, 2.5));
?>
```

```text
int(3)
int(3)
```

- strict 모드의 반환값

```php
<?php
declare(strict_types=1);

function sum($a, $b): int {
    return $a + $b;
}

var_dump(sum(1, 2));
var_dump(sum(1, 2.5));
?>
```

```text
int(3)

Fatal error: Uncaught TypeError: sum(): Return value must be of type int, float returned in -:5
```

- 실무 메모(5.6 → 7.0 이전): 기존 파일에 `strict_types=1`을 일괄 추가하면 내장 함수 호출(예: `strlen(123)`, `round("1.5")`)까지 `TypeError`가 날 수 있으므로 신규 파일부터 적용하는 편이 안전함

## 타입 저글링

> 원문: https://www.php.net/manual/en/language.types.type-juggling.php

- PHP는 변수 선언 시 명시적 타입 정의를 요구하지 않음
  - 변수의 타입은 저장된 값으로 결정됨
  - `$var`에 문자열을 할당하면 string, 이후 int를 할당하면 int
- 특정 문맥에서 값을 다른 타입으로 자동 변환하려 함
  - 숫자, 문자열, 논리, 정수·문자열, 비교, 함수 문맥
- 참고: 값을 다른 타입으로 해석해야 할 때 값 자체의 타입은 바뀌지 않음
- 변수를 특정 타입으로 평가하도록 강제: 타입 캐스팅
- 변수의 타입을 바꾸기: `settype()`

### 숫자 문맥

- 산술 연산자 사용 시
- 피연산자 중 하나가 float이거나 int로 해석할 수 없으면 둘 다 float로 해석, 결과도 float
- 그 외에는 int로 해석, 결과도 int
- 8.0.0부터 해석할 수 없는 피연산자는 `TypeError`
  - 5.6/7.0: 배열 등 일부를 제외하면 경고 없이 0 등으로 변환

### 문자열 문맥

- `echo`, `print`, 문자열 보간, 문자열 연결 연산자 사용 시
- 값을 string으로 해석
- 해석할 수 없으면 `TypeError`, 7.4.0 이전(5.6/7.0)에는 `E_RECOVERABLE_ERROR`
  - 예: `__toString()`이 없는 객체를 echo

### 논리 문맥

- 조건문, 삼항 연산자, 논리 연산자 사용 시
- 값을 bool로 해석

### 정수·문자열 문맥

- 비트 연산자 사용 시
- 모든 피연산자가 string이면 결과도 string
- 그 외에는 int로 해석, 결과도 int
- 8.0.0부터 해석할 수 없는 피연산자는 `TypeError`

### 비교 문맥

- 비교 연산자 사용 시
- 변환 규칙은 "여러 타입 간 비교(Comparison with Various Types)" 표 참고

### 함수 문맥

- 타입이 지정된 매개변수·프로퍼티에 값을 넘기거나, 반환 타입을 선언한 함수에서 반환할 때
- 값은 그 타입이어야 함, 예외 두 가지
  - 값이 int이고 선언 타입이 float면 정수를 부동소수점으로 변환
  - 선언 타입이 스칼라이고, 값이 스칼라로 변환 가능하며, coercive 모드(기본)이면 허용되는 스칼라 값으로 변환될 수 있음
- 경고: 내부 함수는 `null`을 스칼라 타입으로 자동 변환함(8.1.0부터 deprecated) → 5.6/7.0에서는 `strlen(null)`이 조용히 0

#### 단순 타입 선언의 coercive typing

- `bool` 선언: 값을 bool로 해석
- `int` 선언: 변환이 잘 정의되면 int로 해석(예: 문자열이 숫자 문자열)
- `float` 선언: 변환이 잘 정의되면 float로 해석
- `string` 선언: 값을 string으로 해석

#### union 타입의 coercive typing

- 8.0+ 전용 → 생략

### 타입 캐스팅

- 변환할 값 앞에 괄호로 타입을 써서 값을 선택한 타입으로 변환

```php
<?php
$foo = 10;          // $foo is an integer
$bar = (bool) $foo; // $bar is a boolean

var_dump($bar);
?>
```

| 캐스트 | 결과 타입 | 비고 |
| --- | --- | --- |
| `(int)`, `(integer)` | int | |
| `(bool)`, `(boolean)` | bool | |
| `(float)`, `(double)`, `(real)` | float | `(real)`은 7.4 deprecated, 8.0 제거 |
| `(string)` | string | |
| `(binary)` | string | 5.2.1+, 현재 `(string)`과 동일 |
| `(array)` | array | |
| `(object)` | object | |
| `(unset)` | NULL | 7.2 deprecated, 8.0 제거 |

- 별칭 캐스트(`(integer)`, `(boolean)`, `(binary)`, `(double)`)는 8.5.0부터 deprecated
- `(void)` 캐스트는 8.5+
- `(unset)` 캐스트는 변수에 `NULL`을 할당하거나 호출하는 것과 같음
- 주의: `(binary)` 캐스트와 `b` 접두사는 향후 지원용
  - 현재 `(binary)`와 `(string)`은 같지만 바뀔 수 있으므로 의존하지 말 것
- 참고: 캐스트 괄호 안의 공백은 무시됨

```php
<?php
$foo = (int) $bar;
$foo = ( int ) $bar;
?>
```

- 리터럴 문자열과 변수를 바이너리 문자열로 캐스팅

```php
<?php
$binary = (binary) $string;
$binary = b"binary string";
?>
```

- 문자열로 캐스팅하는 대신 변수를 큰따옴표로 감쌀 수도 있음

```php
<?php
$foo = 10;            // $foo is an integer
$str = "$foo";        // $str is a string
$fst = (string) $foo; // $fst is also a string

// This prints out that "they are the same"
if ($fst === $str) {
    echo "they are the same", PHP_EOL;
}
?>
```

- 각 타입 변환 세부 사항은 bool/int/float/string/array/object/resource/NULL로 변환 섹션과 타입 비교 표 참고
- 참고: 문자열 오프셋을 배열 인덱싱과 같은 문법으로 지원하므로 다음 예는 모든 PHP 버전에서 성립함

```php
<?php
$a    = 'car'; // $a is a string
$a[0] = 'b';   // $a is still a string
echo $a;       // bar
?>
```

## 타입 비교 표

> 원문: https://www.php.net/manual/en/types.comparisons.php

- PHP 타입과 비교 연산자의 동작을 느슨한 비교와 엄격한 비교 모두에 대해 보여주는 표
- 타입 저글링 섹션과 관련됨
- 표를 보기 전에 타입과 그 의미를 이해해야 함
  - `"42"`는 string, `42`는 int
  - `false`는 bool, `"false"`는 string
- 참고: HTML 폼은 integer, float, boolean을 넘기지 않고 문자열을 넘김
  - 문자열이 숫자인지 확인하려면 `is_numeric()` 사용
- 참고: `$x`가 정의되지 않은 상태에서 `if ($x)`만 쓰면 `E_NOTICE` 발생
  - `empty()`, `isset()`을 쓰거나 변수를 초기화할 것
- 참고: `NAN`은 자기 자신을 포함한 어떤 값과 느슨하게든 엄격하게든 비교해도 `true`와의 비교를 제외하면 `false`
  - 즉 `NAN != NAN`, `NAN !== NAN`
  - `NAN`을 만드는 연산 예: `sqrt(-1)`, `asin(2)`, `acosh(0)`

### `$x`와 PHP 함수 비교

| 식 | `gettype()` | `empty()` | `is_null()` | `isset()` | `if($x)` |
| --- | --- | --- | --- | --- | --- |
| `$x = "";` | string | true | false | true | false |
| `$x = null;` | NULL | true | true | false | false |
| `var $x;` | NULL | true | true | false | false |
| `$x` 미정의 | NULL | true | true | false | false |
| `$x = [];` | array | true | false | true | false |
| `$x = ['a', 'b'];` | array | false | false | true | true |
| `$x = false;` | bool | true | false | true | false |
| `$x = true;` | bool | false | false | true | true |
| `$x = 1;` | int | false | false | true | true |
| `$x = 42;` | int | false | false | true | true |
| `$x = 0;` | int | true | false | true | false |
| `$x = -1;` | int | false | false | true | true |
| `$x = "1";` | string | false | false | true | true |
| `$x = "0";` | string | true | false | true | false |
| `$x = "-1";` | string | false | false | true | true |
| `$x = "php";` | string | false | false | true | true |
| `$x = "true";` | string | false | false | true | true |
| `$x = "false";` | string | false | false | true | true |

### `==` 느슨한 비교

|   | `true` | `false` | `1` | `0` | `-1` | `"1"` | `"0"` | `"-1"` | `null` | `[]` | `"php"` | `""` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `true` | true | false | true | false | true | true | false | true | false | false | true | false |
| `false` | false | true | false | true | false | false | true | false | true | true | false | true |
| `1` | true | false | true | false | false | true | false | false | false | false | false | false |
| `0` | false | true | false | true | false | false | true | false | true | false | false* | false* |
| `-1` | true | false | false | false | true | false | false | true | false | false | false | false |
| `"1"` | true | false | true | false | false | true | false | false | false | false | false | false |
| `"0"` | false | true | false | true | false | false | true | false | false | false | false | false |
| `"-1"` | true | false | false | false | true | false | false | true | false | false | false | false |
| `null` | false | true | false | true | false | false | false | false | true | true | false | true |
| `[]` | false | true | false | false | false | false | false | false | true | true | false | false |
| `"php"` | true | false | false | false* | false | false | false | false | false | false | true | false |
| `""` | false | true | false | false* | false | false | false | false | true | false | false | true |

- `*`: 8.0.0 이전에는 `true`
  - 즉 5.6/7.0에서는 `0 == "php"`, `0 == ""`, `"php" == 0`, `"" == 0`이 모두 `true`
  - 5.6/7.0의 규칙: 숫자와 숫자가 아닌 문자열을 비교하면 문자열을 숫자로 변환해서 비교함 → `"php"`는 0이 됨
  - 8.0부터는 숫자가 아닌 문자열이면 숫자를 문자열로 바꿔 문자열 비교를 함
  - 주의: 레거시 코드의 `if ($status == 0)`에서 `$status`가 `"pending"` 같은 문자열이면 5.6/7.0에서는 참이 됨

### `===` 엄격한 비교

|   | `true` | `false` | `1` | `0` | `-1` | `"1"` | `"0"` | `"-1"` | `null` | `[]` | `"php"` | `""` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `true` | true | false | false | false | false | false | false | false | false | false | false | false |
| `false` | false | true | false | false | false | false | false | false | false | false | false | false |
| `1` | false | false | true | false | false | false | false | false | false | false | false | false |
| `0` | false | false | false | true | false | false | false | false | false | false | false | false |
| `-1` | false | false | false | false | true | false | false | false | false | false | false | false |
| `"1"` | false | false | false | false | false | true | false | false | false | false | false | false |
| `"0"` | false | false | false | false | false | false | true | false | false | false | false | false |
| `"-1"` | false | false | false | false | false | false | false | true | false | false | false | false |
| `null` | false | false | false | false | false | false | false | false | true | false | false | false |
| `[]` | false | false | false | false | false | false | false | false | false | true | false | false |
| `"php"` | false | false | false | false | false | false | false | false | false | false | true | false |
| `""` | false | false | false | false | false | false | false | false | false | false | false | true |

