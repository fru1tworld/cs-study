# PHP 표현식, 연산자, 제어 구조

## 표현식 (Expressions)

> 원문: https://www.php.net/manual/en/language.expressions.php

### 표현식의 정의

- 표현식은 PHP에서 가장 중요한 구성 요소임. PHP에서 작성하는 거의 모든 것이 표현식임
- 가장 단순하고 정확한 정의: "값을 가진 모든 것"
- 가장 기본적인 표현식은 상수와 변수
  - `$a = 5` 에서 `5` 는 값 5를 가진 표현식(정수 상수)임
  - 대입 후 `$a` 도 값 5를 가진 표현식이 됨 → `$b = $a` 는 `$b = 5` 와 같은 동작
- 함수도 표현식임. 함수 표현식의 값은 반환값임

```php
<?php
function foo ()
{
    return 5;
}
?>
```

- `$c = foo()` 는 `$c = 5` 와 본질적으로 같음. `foo()` 가 5를 반환하므로 `foo()` 표현식의 값은 5임
- 보통 함수는 고정값이 아니라 무언가를 계산해서 반환함

### 값의 종류

- 스칼라 타입 4가지: int, float, string, bool
  - 스칼라 값은 배열처럼 더 작은 조각으로 "쪼갤 수 없는" 값임
- 복합(비스칼라) 타입 2가지: array, object
- 각 타입의 값은 변수에 대입하거나 함수에서 반환할 수 있음

### 표현식 지향 언어

- PHP는 거의 모든 것이 표현식이라는 의미에서 표현식 지향 언어임
- `$a = 5` 에는 값이 세 개 관여함
  - 정수 상수 5의 값
  - 5로 갱신되는 `$a` 의 값
  - 대입 자체의 값. 대입은 대입된 값(여기서는 5)으로 평가됨
- 따라서 `$b = ($a = 5)` 는 `$a = 5; $b = 5;` 와 같음
- 대입은 오른쪽에서 왼쪽으로 파싱되므로 `$b = $a = 5` 로도 쓸 수 있음

### 전위/후위 증감

- C와 마찬가지로 전위 증가와 후위 증가 두 종류가 있음
- 둘 다 변수를 증가시키며 변수에 대한 효과는 같음. 차이는 증가 표현식 자체의 값
  - 전위 증가 `++$variable`: 증가된 값으로 평가됨(값을 읽기 전에 증가)
  - 후위 증가 `$variable++`: 증가 전 원래 값으로 평가됨(값을 읽은 뒤 증가)

### 비교 표현식

- `false` 또는 `true` 로 평가됨
- `>`, `>=`, `==`, `!=`, `<`, `<=` 지원
- 엄격 비교 `===`(값과 타입이 같음), `!==`(값이 다르거나 타입이 다름) 지원
- 주로 `if` 등 조건부 실행에서 사용됨

### 복합 대입 표현식

- `$a` 에 3을 더하려면 `$a = $a + 3` 대신 `$a += 3` 으로 쓸 수 있음
  - "`$a` 값을 가져와 3을 더하고 다시 `$a` 에 대입" 이라는 의미
  - 더 짧고 명확할 뿐 아니라 실행도 더 빠름
- `$a += 3` 의 값은 일반 대입처럼 대입된 값임. 3이 아니라 `$a` 에 3을 더한 값임
- 모든 이항 연산자를 이 형태로 쓸 수 있음. 예: `$a -= 5`, `$b *= 7`

### 삼항 조건 연산자

```php
<?php
$first ? $second : $third
?>
```

- 첫 번째 하위 표현식이 true(0이 아님)면 두 번째 하위 표현식이 평가되어 결과가 됨
- 그렇지 않으면 세 번째 하위 표현식이 평가되어 결과가 됨

### 예제: 증감과 표현식

```php
<?php
function double($i)
{
    return $i * 2;
}

$b = $a = 5;        /* assign the value five into the variable $a and $b */
$c = $a++;          /* post-increment, assign original value of $a
                       (5) to $c */
print "a = {$a}; b = {$b}; c = {$c}" . PHP_EOL;

$e = $d = ++$b;     /* pre-increment, assign the incremented value of
                       $b (6) to $d and $e */
print "b = {$b}; d = {$d}; e = {$e}" . PHP_EOL;

/* at this point, both $d and $e are equal to 6 */

$f = double($d++);  /* assign twice the value of $d before
                       the increment, 2*6 = 12 to $f */
print "d = {$d}; f = {$f}" . PHP_EOL;

$g = double(++$e);  /* assign twice the value of $e after
                       the increment, 2*7 = 14 to $g */
print "e = {$e}; g = {$g}" . PHP_EOL;

$h = $g += 10;      /* first, $g is incremented by 10 and ends with the
                       value of 24. the value of the assignment (24) is
                       then assigned into $h, and $h ends with the value
                       of 24 as well. */
print "g = {$g}; h = {$h}" . PHP_EOL;
?>
```

### 표현식과 문장

- 일부 표현식은 문장으로 볼 수 있음. 문장은 `expr ;` 형태(표현식 + 세미콜론)
- `$b = $a = 5;` 에서 `$a = 5` 는 유효한 표현식이지만 그 자체로 문장은 아님. `$b = $a = 5;` 는 유효한 문장임

### 표현식의 진릿값

- 조건부 실행과 루프에서는 표현식의 구체적인 값보다 참/거짓 여부만 중요한 경우가 많음
- 상수 `true`, `false`(대소문자 무시)가 가능한 두 boolean 값임
- 필요하면 표현식은 자동으로 boolean으로 변환됨. 변환 규칙은 타입 캐스팅 절 참고
- 이후 매뉴얼에서는 유효한 PHP 표현식을 `expr` 로 표기함

## 연산자 (Operators)

> 원문: https://www.php.net/manual/en/language.operators.php

- 연산자는 하나 이상의 값(표현식)을 받아 다른 값을 만들어 내는 것임. 따라서 연산자를 사용한 구문도 표현식이 됨
- 받는 값의 수에 따라 분류함
  - 단항 연산자: 값 하나. 예: `!`(논리 부정), `++`(증가)
  - 이항 연산자: 값 두 개. 예: `+`, `-`. PHP 연산자 대부분이 여기 속함
  - 삼항 연산자: `? :` 하나뿐. 값 세 개를 받음. 보통 "the ternary operator" 라고 부르지만 조건 연산자라고 부르는 게 더 정확할 수 있음
- 전체 연산자 목록과 우선순위·결합성은 연산자 우선순위 절에 있음
- 객체에 대해 일부 연산자를 오버로딩할 수 있는 PECL 확장이 있음

하위 항목

- 연산자 우선순위, 산술, 증감, 대입, 비트, 비교, 에러 제어, 실행, 논리, 문자열, 배열, 타입, 함수형

## 연산자 우선순위

> 원문: https://www.php.net/manual/en/language.operators.precedence.php

### 우선순위와 결합성

- 우선순위는 연산자가 두 표현식을 얼마나 "강하게" 묶는지를 나타냄
  - `1 + 5 * 3` 은 18이 아니라 16. `*` 가 `+` 보다 우선순위가 높기 때문
  - 괄호로 우선순위를 강제할 수 있음. `(1 + 5) * 3` 은 18
- 우선순위가 같으면 결합성이 묶는 방식을 결정함
  - `-` 는 좌결합: `1 - 2 - 3` 은 `(1 - 2) - 3` 으로 묶여 -4
  - `=` 는 우결합: `$a = $b = $c` 는 `$a = ($b = $c)` 로 묶임
- 우선순위가 같은 비결합(non-associative) 연산자는 나란히 쓸 수 없음
  - `1 < 2 > 1` 은 문법 오류
  - `1 <= 1 == 1` 은 허용됨. `==` 가 `<=` 보다 우선순위가 낮기 때문
- 결합성은 이항(및 삼항) 연산자에만 의미가 있음. 단항 연산자는 전위 또는 후위이므로 해당 없음
  - 예: `!!$a` 는 `!(!$a)` 로만 묶일 수 있음
- 꼭 필요하지 않아도 괄호를 쓰면 묶음을 명시적으로 드러내 가독성이 좋아짐

### 우선순위 표

- 위에서 아래로 우선순위가 높은 순. 같은 행은 우선순위가 같으며 결합성으로 묶음을 결정함

| 결합성 | 연산자 | 추가 정보 |
| --- | --- | --- |
| (n/a) | `clone` `new` | clone, new |
| 우 | `**` | 산술 (5.6+) |
| (n/a) | `+` `-` `++` `--` `~` `(int)` `(float)` `(string)` `(array)` `(object)` `(bool)` `@` | 산술(단항 +, -), 증감, 비트, 타입 캐스팅, 에러 제어 |
| 좌 | `instanceof` | 타입 |
| (n/a) | `!` | 논리 |
| 좌 | `*` `/` `%` | 산술 |
| 좌 | `+` `-` `.` | 산술(이항 +, -), 배열, 문자열(`.` 은 8.0.0 이전에 여기 속함) |
| 좌 | `<<` `>>` | 비트 |
| 좌 | `.` | 문자열 (8.0.0부터 이 위치) |
| 좌 | `\|>` | 파이프 (8.5 전용) |
| 비결합 | `<` `<=` `>` `>=` | 비교 |
| 비결합 | `==` `!=` `===` `!==` `<>` `<=>` | 비교 (`<=>` 는 7.0+) |
| 좌 | `&` | 비트 및 참조 |
| 좌 | `^` | 비트 |
| 좌 | `\|` | 비트 |
| 좌 | `&&` | 논리 |
| 좌 | `\|\|` | 논리 |
| 우 | `??` | null 병합 (7.0+) |
| 비결합 | `? :` | 삼항 (8.0.0 이전에는 좌결합) |
| 우 | `=` `+=` `-=` `*=` `**=` `/=` `.=` `%=` `&=` `\|=` `^=` `<<=` `>>=` `??=` | 대입 (`??=` 는 7.4+) |
| (n/a) | `yield from` | yield from (7.0+) |
| (n/a) | `=>` | 키가 있는 yield |
| (n/a) | `yield` | yield |
| (n/a) | `print` | print |
| 좌 | `and` | 논리 |
| 좌 | `xor` | 논리 |
| 좌 | `or` | 논리 |
| (n/a) | `include` `include_once` `require` `require_once` | include 계열 |
| (n/a) | `fn (...) =>` | 화살표 함수 (7.4+) |
| (n/a) | `throw` | throw (표현식으로서의 throw는 8.0+) |

- 5.6/7.0 기준 차이
  - 5.6/7.0에서 `.` 는 `+`, `-` 와 같은 행(같은 우선순위)이고 `<<`, `>>` 보다 높음
  - 5.6/7.0에서 삼항 연산자 `? :` 는 좌결합

- 참고: 캐스트 연산자와 같은 행에 있는 단항 연산자(`~`, `@`, 단항 `+`/`-`)는 `instanceof` 보다 강하게 묶이고, `!` 는 더 약하게 묶임
  - `(int) $x instanceof Foo` 는 `((int) $x) instanceof Foo`
  - `!$x instanceof Foo` 는 `!($x instanceof Foo)`

#### 예제 #1 결합성

```php
<?php
$a = 3 * 3 % 5; // (3 * 3) % 5 = 4
var_dump($a);

$a = 1;
$b = 2;
$a = $b += 3; // $a = ($b += 3) -> $a = 5, $b = 5
var_dump($a, $b);
?>
```

#### 예제 #2 명시적 우선순위

- 삼항 연산자는 우선순위 구분을 위해 괄호를 반드시 써야 함(8.0+)

```php
<?php
$a = true ? 0 : (true ? 1 : 2);
var_dump($a);

// this is not allowed since PHP 8
// $a = true ? 0 : true ? 1 : 2;
?>
```

### 평가 순서

- 우선순위와 결합성은 표현식이 어떻게 묶이는지만 결정하며, 평가 순서를 규정하지 않음
- PHP는 일반적으로 표현식의 평가 순서를 규정하지 않음. 특정 평가 순서를 가정하는 코드는 피해야 함 → PHP 버전이나 주변 코드에 따라 동작이 바뀔 수 있음

#### 예제 #3 정의되지 않은 평가 순서

```php
<?php
$a = 1;
echo $a + $a++; // may print either 2 or 3

$i = 1;
$array[$i] = $i++; // may set either index 1 or 2
?>
```

#### 예제 #4 `+`, `-`, `.` 우선순위 (8.0+)

```php
<?php
$x = 4;
// this line might result in unexpected output:
echo "x minus one equals " . $x-1 . ", or so I hope\n";

// the desired precedence can be enforced by using parentheses:
echo "x minus one equals " . ($x-1) . ", or so I hope\n";

// this is not allowed, and throws a TypeError:
echo (("x minus one equals " . $x) - 1) . ", or so I hope\n";
?>
```

```
-1, or so I hope
-1, or so I hope
Fatal error: Uncaught TypeError: Unsupported operand types: string - int
```

#### 예제 #5 PHP 8 이전에는 `+`, `-`, `.` 의 우선순위가 같았음 (5.6/7.0 동작)

```php
<?php
$x = 4;
// this line might result in unexpected output:
echo "x minus one equals " . $x-1 . ", or so I hope\n";

// because it is evaluated like this line (prior to PHP 8.0.0):
echo (("x minus one equals " . $x) - 1) . ", or so I hope\n";

// the desired precedence can be enforced by using parentheses:
echo "x minus one equals " . ($x-1) . ", or so I hope\n";
?>
```

```
-1, or so I hope
-1, or so I hope
x minus one equals 3, or so I hope
```

- 5.6/7.0에서는 `"..." . $x-1` 이 `("..." . $x) - 1` 로 평가됨 → 문자열이 숫자로 변환되어 -1이 됨. 괄호로 감싸는 습관이 안전함

### 대입과 전위 연산자

- `=` 는 대부분의 연산자보다 우선순위가 낮지만 `if (!$a = foo())` 같은 표현식이 허용됨. 이 경우 `foo()` 반환값이 `$a` 에 들어감
- 대입의 왼쪽은 변수여야 하므로 대입이 주변의 높은 우선순위 전위 연산자가 아니라 해당 변수와 묶이기 때문임
- `clone`, 캐스트 연산자, `@`, `~` 처럼 피연산자로 표현식을 받는 다른 전위 연산자도 마찬가지
  - `clone $a = $b` 는 `(clone $a) = $b` 가 아니라 `clone ($a = $b)` 로 묶임

### Changelog

| 버전 | 설명 |
| --- | --- |
| 8.0.0 | 문자열 연결(`.`)의 우선순위가 산술 `+`/`-` 및 비트 시프트 `<<`/`>>` 보다 낮아짐. 이전에는 `+`, `-` 와 같고 `<<`, `>>` 보다 높았음 |
| 8.0.0 | 삼항 연산자 `? :` 가 비결합으로 바뀜. 이전에는 좌결합 |
| 7.4.0 | 괄호 없이 `.` 를 `+`/`-` 또는 `<<`/`>>` 와 함께 쓰는 것(우선순위 의존)이 deprecated |
| 7.4.0 | 괄호 없이 삼항 연산자를 중첩하는 것(좌결합성 의존)이 deprecated |

## 산술 연산자

> 원문: https://www.php.net/manual/en/language.operators.arithmetic.php

| 예 | 이름 | 결과 |
| --- | --- | --- |
| `+$a` | 항등 | `$a` 를 적절히 int 또는 float로 변환 |
| `-$a` | 부정 | `$a` 의 반대 부호 |
| `$a + $b` | 덧셈 | 합 |
| `$a - $b` | 뺄셈 | 차 |
| `$a * $b` | 곱셈 | 곱 |
| `$a / $b` | 나눗셈 | 몫 |
| `$a % $b` | 나머지 | `$a` 를 `$b` 로 나눈 나머지 |
| `$a ** $b` | 거듭제곱 | `$a` 의 `$b` 제곱 (5.6+) |

- 나눗셈 `/` 는 float를 반환함. 단, 두 피연산자가 int(또는 int로 변환되는 숫자 문자열)이고 나누어떨어지면 int를 반환함
- 정수 나눗셈은 `intdiv()` 참고 (`intdiv()` 는 7.0+)
- 나머지 연산의 피연산자는 처리 전에 int로 변환됨. 부동소수점 나머지는 `fmod()` 참고
- `%` 결과의 부호는 피제수(왼쪽)와 같음. `$a % $b` 의 부호는 `$a` 의 부호

#### 예제 #1 나머지 연산자

```php
<?php
var_dump(5 % 3);
var_dump(5 % -3);
var_dump(-5 % 3);
var_dump(-5 % -3);
?>
```

```
int(2)
int(2)
int(-2)
int(-2)
```

### 0으로 나누기 (5.6 / 7.0 차이)

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 5.6: `/`, `%` 에서 제수가 0이면 `E_WARNING` 발생 후 `false` 반환
- 7.0: `/` 는 IEEE 754에 따라 `+INF`, `-INF`, `NAN` float 반환(경고는 유지). `%` 는 `DivisionByZeroError` 예외를 던짐

```php
<?php
var_dump(3/0);
var_dump(0/0);
var_dump(0%0);
?>
```

PHP 5 출력

```
Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)

Warning: Division by zero in %s on line %d
bool(false)
```

PHP 7 출력

```
Warning: Division by zero in %s on line %d
float(INF)

Warning: Division by zero in %s on line %d
float(NAN)

PHP Fatal error:  Uncaught DivisionByZeroError: Modulo by zero in %s line %d
```

- 주의(7.0): 나눗셈 결과를 `false` 와 비교해 실패를 판단하던 코드는 동작이 바뀜

### 거듭제곱 연산자 (5.6+)

> 출처: https://www.php.net/manual/en/migration56.new-features.php

- 5.6에서 우결합 `**` 연산자와 `**=` 단축 대입 연산자가 추가됨

```php
<?php
printf("2 ** 3 ==      %d\n", 2 ** 3);
printf("2 ** 3 ** 2 == %d\n", 2 ** 3 ** 2);

$a = 2;
$a **= 3;
printf("a ==           %d\n", $a);
?>
```

```
2 ** 3 ==      8
2 ** 3 ** 2 == 512
a ==           8
```

## 증감 연산자

> 원문: https://www.php.net/manual/en/language.operators.increment.php

- 전위/후위 증가·감소 연산자 지원. 값을 1만큼 증가 또는 감소시키는 단항 연산자임

| 예 | 이름 | 효과 |
| --- | --- | --- |
| `++$a` | 전위 증가 | `$a` 를 1 증가시킨 뒤 `$a` 반환 |
| `$a++` | 후위 증가 | `$a` 를 반환한 뒤 1 증가 |
| `--$a` | 전위 감소 | `$a` 를 1 감소시킨 뒤 `$a` 반환 |
| `$a--` | 후위 감소 | `$a` 를 반환한 뒤 1 감소 |

#### 예제 #1 증감 예제

```php
<?php
echo 'Post-increment:', PHP_EOL;
$a = 5;
var_dump($a++);
var_dump($a);

echo 'Pre-increment:', PHP_EOL;
$a = 5;
var_dump(++$a);
var_dump($a);

echo 'Post-decrement:', PHP_EOL;
$a = 5;
var_dump($a--);
var_dump($a);

echo 'Pre-decrement:', PHP_EOL;
$a = 5;
var_dump(--$a);
var_dump($a);
?>
```


### 주의 사항

- 증감 연산자는 bool 값에 아무 효과가 없음 (8.3.0부터 `E_WARNING`)
- 감소 연산자는 null에 아무 효과가 없음 (8.3.0부터 `E_WARNING`)
  - 참고: 증가 연산자를 null에 쓰면 1이 됨 (원문 경고 문구에서 감소만 언급됨)
- 감소 연산자는 숫자가 아닌 문자열에 효과가 없음. 단, 빈 문자열은 -1이 됨 (8.3.0부터 `E_DEPRECATED`)
- 덧셈/뺄셈 오버로딩을 지원하는 내부 객체(예: GMP)도 증감 가능

### Perl 방식 문자열 증가

- 8.3.0에서 soft-deprecated, `str_increment()` 사용 권장. 8.5.0부터 숫자가 아닌 문자열 증가 시 deprecation 경고. 5.6/7.0에서는 경고 없이 동작함
- 숫자가 아닌 문자열도 증가시킬 수 있음. 영숫자 ASCII 문자열이어야 함
- 글자를 다음 글자로 증가시키고, `Z` 에 도달하면 왼쪽 자리로 올림
  - 예: `$a = 'Z'; $a++;` → `$a` 는 `'AA'`

#### 예제 #2 Perl 방식 문자열 증가

```php
<?php
echo '== Alphabetic strings ==' . PHP_EOL;
$s = 'W';
for ($n=0; $n<6; $n++) {
    echo ++$s . PHP_EOL;
}
// Alphanumeric strings behave differently
echo '== Alphanumeric strings ==' . PHP_EOL;
$d = 'A8';
for ($n=0; $n<6; $n++) {
    echo ++$d . PHP_EOL;
}
$d = 'A08';
for ($n=0; $n<6; $n++) {
    echo ++$d . PHP_EOL;
}
?>
```


- 영숫자 문자열이 숫자 문자열로 해석될 수 있으면 int 또는 float로 변환됨. 지수 표기 float처럼 보이는 문자열에서 특히 문제가 됨

#### 예제 #3 영숫자 문자열이 float로 변환되는 경우

```php
<?php
$s = "5d9";
var_dump(++$s);
var_dump(++$s);
?>
```

```
string(3) "5e0"
float(6)
```

- `"5e0"` 이 float 5.0으로 해석된 뒤 증가되기 때문임

## 대입 연산자

> 원문: https://www.php.net/manual/en/language.operators.assignment.php

### 기본 대입

- 기본 대입 연산자는 `=`. "같다" 가 아니라 "왼쪽 피연산자를 오른쪽 표현식의 값으로 설정한다" 는 의미
- 대입 표현식의 값은 대입된 값임. `$a = 3` 의 값은 3

#### 예제 #1 중첩 대입

```php
<?php
$a = ($b = 4) + 5; // $a is equal to 9 now, and $b has been set to 4.
var_dump($a);
?>
```

### 복합 대입

- 모든 이항 산술, 배열 합집합, 문자열 연산자에 대해 결합 연산자가 있음

#### 예제 #2 복합 대입

```php
<?php
$a = 3;
$a += 5; // sets $a to 8, as if we had said: $a = $a + 5;
$b = "Hello ";
$b .= "There!"; // sets $b to "Hello There!", just like $b = $b . "There!";

var_dump($a, $b);
?>
```

- 대입은 원래 변수를 새 변수로 복사함(값에 의한 대입). 한쪽을 바꿔도 다른 쪽에 영향 없음
  - 큰 배열을 빡빡한 루프 안에서 복사할 때 고려할 부분임
- 예외: 객체는 참조처럼 대입됨. 명시적 복사는 `clone` 키워드 사용

### 참조에 의한 대입

- `$var = &$othervar;` 문법으로 참조 대입 지원
- 두 변수가 같은 데이터를 가리키며 아무것도 복사되지 않음

#### 예제 #3 참조에 의한 대입

```php
<?php
$a = 3;
$b = &$a; // $b is a reference to $a

print "$a\n"; // prints 3
print "$b\n"; // prints 3

$a = 4; // change $a

print "$a\n"; // prints 4
print "$b\n"; // prints 4 as well, since $b is a reference to $a, which has
              // been changed
?>
```

- `new` 연산자는 자동으로 참조를 반환하므로 `new` 결과를 참조로 대입하면 오류임

#### 예제 #4 `new` 의 참조 대입

```php
<?php
class C {}

$o = &new C;
?>
```

```
Parse error: syntax error, unexpected token ";", expecting "("
```

- 5.6: `Deprecated: Assigning the return value of new by reference is deprecated` 경고만 발생
- 7.0: Parse error (`unexpected 'new' (T_NEW)`) → 주의(7.0): `=& new` 레거시 코드는 반드시 수정해야 함

### 산술 대입 연산자

| 예 | 동등 | 연산 |
| --- | --- | --- |
| `$a += $b` | `$a = $a + $b` | 덧셈 |
| `$a -= $b` | `$a = $a - $b` | 뺄셈 |
| `$a *= $b` | `$a = $a * $b` | 곱셈 |
| `$a /= $b` | `$a = $a / $b` | 나눗셈 |
| `$a %= $b` | `$a = $a % $b` | 나머지 |
| `$a **= $b` | `$a = $a ** $b` | 거듭제곱 (5.6+) |

### 비트 대입 연산자

| 예 | 동등 | 연산 |
| --- | --- | --- |
| `$a &= $b` | `$a = $a & $b` | 비트 AND |
| `$a \|= $b` | `$a = $a \| $b` | 비트 OR |
| `$a ^= $b` | `$a = $a ^ $b` | 비트 XOR |
| `$a <<= $b` | `$a = $a << $b` | 왼쪽 시프트 |
| `$a >>= $b` | `$a = $a >> $b` | 오른쪽 시프트 |

### 기타 대입 연산자

| 예 | 동등 | 연산 |
| --- | --- | --- |
| `$a .= $b` | `$a = $a . $b` | 문자열 연결 |
| `$a ??= $b` | `$a = $a ?? $b` | null 병합 (7.4+) |

## 비트 연산자

> 원문: https://www.php.net/manual/en/language.operators.bitwise.php

- 정수의 특정 비트를 평가·조작함

| 예 | 이름 | 결과 |
| --- | --- | --- |
| `$a & $b` | And | 양쪽 모두 1인 비트가 1 |
| `$a \| $b` | Or (inclusive or) | 어느 한쪽이라도 1인 비트가 1 |
| `$a ^ $b` | Xor (exclusive or) | 한쪽만 1인 비트가 1 |
| `~ $a` | Not | `$a` 의 비트를 반전 |
| `$a << $b` | 왼쪽 시프트 | `$a` 의 비트를 `$b` 만큼 왼쪽으로(한 칸마다 ×2) |
| `$a >> $b` | 오른쪽 시프트 | `$a` 의 비트를 `$b` 만큼 오른쪽으로(한 칸마다 ÷2) |

- PHP의 비트 시프트는 산술 시프트임
  - 양 끝으로 밀려난 비트는 버려짐
  - 왼쪽 시프트: 오른쪽에서 0이 채워지고 부호 비트는 왼쪽으로 밀려남 → 부호가 보존되지 않음
  - 오른쪽 시프트: 왼쪽에서 부호 비트 복사본이 채워짐 → 부호가 보존됨
- 원하는 우선순위를 위해 괄호 사용
  - `$a & $b == true` 는 비교 후 비트 AND
  - `($a & $b) == true` 는 비트 AND 후 비교
- `&`, `|`, `^` 의 두 피연산자가 모두 문자열이면 각 문자의 ASCII 값으로 연산하고 결과도 문자열임. 그 외에는 두 피연산자 모두 정수로 변환되고 결과도 정수
- `~` 의 피연산자가 문자열이면 문자의 ASCII 값으로 연산하고 결과도 문자열. 그 외에는 정수로 취급
- `<<`, `>>` 의 피연산자와 결과는 항상 정수로 취급됨

### 5.6 / 7.0 차이: 시프트

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 음수만큼 시프트
  - 5.6: `var_dump(1 >> -1);` → `int(0)`
  - 7.0: `ArithmeticError` 예외 (`Bit shift by negative number`)
- 정수 비트 폭을 넘는 시프트
  - 5.6: 아키텍처에 따라 결과가 다름
  - 7.0: 방향과 무관하게 항상 0

### error_reporting 예시

- `error_reporting` ini 설정은 비트 값을 사용함. notice를 제외한 모든 에러: `E_ALL & ~E_NOTICE`

```
     This works by starting with E_ALL:
     00000000000000000111011111111111
     Then taking the value of E_NOTICE...
     00000000000000000000000000001000
     ... and inverting it via ~:
     11111111111111111111111111110111
     Finally, it uses AND (&) to find the bits turned
     on in both values:
     00000000000000000111011111110111
```

- XOR로도 가능: `E_ALL ^ E_NOTICE`
- 비트를 켜는 예: 에러와 recoverable 에러만 보기 → `E_ERROR | E_RECOVERABLE_ERROR`

```
     This process combines E_ERROR
     00000000000000000000000000000001
     and
     00000000000000000001000000000000
     using the OR (|) operator
     to get the bits turned on in either value:
     00000000000000000001000000000001
```

- 원문 예제 #1(0, 1, 2, 4, 8과 5의 `&`, `|`, `^` 결과를 이진수로 출력)은 생략

#### 예제 #2 문자열의 XOR

```php
<?php
echo 12 ^ 9, PHP_EOL; // Outputs '5'

echo "12" ^ "9", PHP_EOL; // Outputs the Backspace character (ascii 8)
                          // ('1' (ascii 49)) ^ ('9' (ascii 57)) = #8

echo "hallo" ^ "hello", PHP_EOL; // Outputs the ascii values #0 #4 #0 #0 #0
                                 // 'a' ^ 'e' = #4

echo 2 ^ "3", PHP_EOL; // Outputs 1
                       // 2 ^ ((int) "3") == 1

echo "2" ^ 3, PHP_EOL; // Outputs 1
                       // ((int) "2") ^ 3 == 1
?>
```

- 원문 예제 #3(양수/음수 정수의 좌우 시프트를 32/64비트에서 출력)은 생략. 요점: 오른쪽 시프트는 부호 비트 복사, 왼쪽 시프트는 오른쪽에 0이 채워지고 부호 비트가 밀려나 결과 부호가 바뀔 수 있음, 비트 폭을 넘기면 0

- `PHP_INT_MAX` 를 넘는 수의 비트 조작은 gmp 확장 함수 사용
- 관련 함수: `pack()`, `unpack()`, `gmp_and()`, `gmp_or()`, `gmp_xor()`, `gmp_testbit()`, `gmp_clrbit()`

## 비교 연산자

> 원문: https://www.php.net/manual/en/language.operators.comparison.php

| 예 | 이름 | 결과 |
| --- | --- | --- |
| `$a == $b` | Equal | 타입 저글링 후 같으면 true |
| `$a === $b` | Identical | 값이 같고 타입도 같으면 true |
| `$a != $b` | Not equal | 타입 저글링 후 다르면 true |
| `$a <> $b` | Not equal | 타입 저글링 후 다르면 true |
| `$a !== $b` | Not identical | 값이 다르거나 타입이 다르면 true |
| `$a < $b` | Less than | 엄격히 작으면 true |
| `$a > $b` | Greater than | 엄격히 크면 true |
| `$a <= $b` | Less than or equal to | 작거나 같으면 true |
| `$a >= $b` | Greater than or equal to | 크거나 같으면 true |
| `$a <=> $b` | Spaceship (7.0+) | `$a` 가 작으면/같으면/크면 각각 0보다 작은/0인/0보다 큰 int |

- 두 피연산자가 모두 숫자 문자열이거나, 한쪽이 숫자이고 다른 쪽이 숫자 문자열이면 숫자로 비교함
  - 이 규칙은 `switch` 문에도 적용됨
- `===`, `!==` 는 타입까지 비교하므로 타입 변환이 일어나지 않음

### 문자열과 숫자 비교 (5.6/7.0 동작)

- 8.0.0 이전(5.6, 7.0 포함): 문자열을 숫자 또는 숫자 문자열과 비교하면 문자열을 숫자로 변환한 뒤 비교했음 → 의외의 결과가 나옴

```php
<?php
var_dump(0 == "a");
var_dump("1" == "01");
var_dump("10" == "1e1");
var_dump(100 == "1e2");

switch ("a") {
case 0:
    echo "0";
    break;
case "a":
    echo "a";
    break;
}
?>
```

PHP 7 출력 (5.6도 동일)

```
bool(true)
bool(true)
bool(true)
bool(true)
0
```

PHP 8 출력

```
bool(false)
bool(true)
bool(true)
bool(true)
a
```

- 5.6/7.0에서는 `0 == "a"` 가 true임. `switch` 도 느슨한 비교를 쓰므로 `case 0` 에 걸림

### 16진수 문자열 (5.6 / 7.0 차이)

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 7.0부터 16진수를 담은 문자열은 더 이상 숫자 문자열로 취급되지 않음

```php
<?php
var_dump("0x123" == "291");
var_dump(is_numeric("0x123"));
var_dump("0xe" + "0x1");
var_dump(substr("foo", "0x1"));
?>
```

PHP 5 출력

```
bool(true)
bool(true)
int(15)
string(2) "oo"
```

PHP 7 출력

```
bool(false)
bool(false)
int(0)

Notice: A non well formed numeric value encountered in /tmp/test.php on line 5
string(3) "foo"
```

### 우주선 연산자 `<=>` (7.0+)

#### 예제 #1 비교 연산자

```php
<?php
// Integers
echo 1 <=> 1, ' '; // 0
echo 1 <=> 2, ' '; // -1
echo 2 <=> 1, ' '; // 1

// Floats
echo 1.5 <=> 1.5, ' '; // 0
echo 1.5 <=> 2.5, ' '; // -1
echo 2.5 <=> 1.5, ' '; // 1

// Strings
echo "a" <=> "a", ' '; // 0
echo "a" <=> "b", ' '; // -1
echo "b" <=> "a", ' '; // 1

echo "a" <=> "aa", ' ';  // -1
echo "zz" <=> "aa", ' '; // 1

// Arrays
echo [] <=> [], ' ';               // 0
echo [1, 2, 3] <=> [1, 2, 3], ' '; // 0
echo [1, 2, 3] <=> [], ' ';        // 1
echo [1, 2, 3] <=> [1, 2, 1], ' '; // 1
echo [1, 2, 3] <=> [1, 2, 4], ' '; // -1


?>
```

- 5.6에는 `<=>` 가 없음. `usort()` 비교 함수 등에서 `$a < $b ? -1 : ($a > $b ? 1 : 0)` 형태로 대체해야 함

### 타입별 비교 규칙

- 다양한 타입 간 비교는 아래 표 순서대로 적용됨

| 피연산자 1 타입 | 피연산자 2 타입 | 결과 |
| --- | --- | --- |
| null 또는 string | string | null을 `""` 로 변환 후 숫자 또는 사전식 비교 |
| bool 또는 null | 무엇이든 | 양쪽을 bool로 변환, `false < true` |
| object | object | 내장 클래스는 자체 비교를 정의할 수 있음. 서로 다른 클래스는 비교 불가. 같은 클래스는 객체 비교 규칙 참고 |
| string, resource, int, float | string, resource, int, float | 문자열과 리소스를 숫자로 변환 후 일반 산술 비교 |
| array | array | 원소 수가 적은 쪽이 작음. 피연산자 1의 키가 피연산자 2에 없으면 비교 불가. 그 외에는 값끼리 하나씩 비교 |
| object | 무엇이든 | object가 항상 큼 |
| array | 무엇이든 | array가 항상 큼 |

#### 예제 #2 boolean/null 비교

```php
<?php
// Bool and null are compared as bool always
var_dump(1 == TRUE);  // TRUE - same as (bool) 1 == TRUE
var_dump(0 == FALSE); // TRUE - same as (bool) 0 == FALSE
var_dump(100 < TRUE); // FALSE - same as (bool) 100 < TRUE
var_dump(-10 < FALSE);// FALSE - same as (bool) -10 < FALSE
var_dump(min(-100, -10, NULL, 10, 100)); // NULL - (bool) NULL < (bool) -100 is FALSE < TRUE
?>
```

### 주의

- 부동소수점 비교: float는 내부 표현 방식 때문에 두 float의 동등성을 직접 비교하면 안 됨
- 서로 다른 타입 비교 시 타입 저글링이 항상 직관적이지 않음(특히 int와 bool, int와 string). 대부분 `===`, `!==` 사용을 권장
- 자기 자신을 참조하는 배열·객체 비교 중 재귀를 만나면 8.4.0부터 `Error`. 이전에는 fatal error
- 비교 불가능한 값: `===`, `!==` 는 임의의 값에 쓸 수 있지만 나머지 비교 연산자는 비교 가능한 값에만 써야 함. 비교 불가능한 값의 비교 결과는 정의되지 않음

### 삼항 연산자

#### 예제 #4 기본값 대입

```php
<?php
// Example usage for: Ternary Operator
$action = (empty($_POST['action'])) ? 'default' : $_POST['action'];

// The above is identical to this if/else statement
if (empty($_POST['action'])) {
    $action = 'default';
} else {
    $action = $_POST['action'];
}
?>
```

- `(expr1) ? (expr2) : (expr3)` 는 `expr1` 이 true면 `expr2`, false면 `expr3` 으로 평가됨
- 가운데를 생략할 수 있음(5.3+). `expr1 ?: expr3` 은 `expr1` 이 true면 `expr1` 의 결과, 아니면 `expr3`. `expr1` 은 한 번만 평가됨
- 삼항 연산자는 변수가 아니라 표현식 결과로 평가됨
  - 참조 반환 함수에서 `return $var == 42 ? $a : $b;` 는 동작하지 않고 경고가 발생함
- 삼항 표현식을 "쌓는" 것은 피할 것
  - 8.0.0 이전(5.6/7.0)에는 대부분의 언어와 달리 좌결합으로 평가됨
  - 7.4.0에서 좌결합 의존이 deprecated, 8.0.0부터 비결합

#### 예제 #5 직관적이지 않은 삼항 동작

```php
<?php
// on first glance, the following appears to output 'true'
echo (true ? 'true' : false ? 't' : 'f');

// however, the actual output of the above is 't' prior to PHP 8.0.0
// this is because ternary expressions are left-associative

// the following is a more obvious version of the same code as above
echo ((true ? 'true' : false) ? 't' : 'f');

// here, one can see that the first expression is evaluated to 'true', which
// in turn evaluates to (bool) true, thus returning the true branch of the
// second ternary expression.
?>
```

- 단축 삼항(`?:`) 체이닝은 안정적이고 합리적으로 동작함. falsy가 아닌 첫 번째 인자로 평가됨. 정의되지 않은 값은 여전히 경고 발생

#### 예제 #6 단축 삼항 체이닝

```php
<?php
echo 0 ?: 1 ?: 2 ?: 3, PHP_EOL; //1
echo 0 ?: 0 ?: 2 ?: 3, PHP_EOL; //2
echo 0 ?: 0 ?: 0 ?: 3, PHP_EOL; //3
?>
```

### null 병합 연산자 `??` (7.0+)

- 5.6에는 없음. 5.6에서는 `isset($x) ? $x : $default` 로 써야 함

#### 예제 #7 기본값 대입

```php
<?php
// Example usage for: Null Coalesce Operator
$action = $_POST['action'] ?? 'default';

// The above is identical to this if/else statement
if (isset($_POST['action'])) {
    $action = $_POST['action'];
} else {
    $action = 'default';
}
?>
```

- `(expr1) ?? (expr2)` 는 `expr1` 이 null이면 `expr2`, 아니면 `expr1` 로 평가됨
- 왼쪽 값이 존재하지 않아도 `isset()` 처럼 notice나 경고를 내지 않음. 배열 키에 특히 유용함
- 표현식 결과로 평가되므로 참조 반환 함수에서 `return $foo ?? $bar;` 는 동작하지 않고 경고 발생
- 우선순위가 낮음. 문자열 연결이나 산술 연산자와 섞으면 괄호가 필요할 가능성이 높음

```php
<?php
// Raises a warning that $name is undefined.
print 'Mr. ' . $name ?? 'Anonymous';

// Prints "Mr. Anonymous"
print 'Mr. ' . ($name ?? 'Anonymous');
?>
```

#### 예제 #8 null 병합 중첩

```php
<?php

$foo = null;
$bar = null;
$baz = 1;
$qux = 2;

echo $foo ?? $bar ?? $baz ?? $qux; // outputs 1

?>
```

## 에러 제어 연산자

> 원문: https://www.php.net/manual/en/language.operators.errorcontrol.php

- 에러 제어 연산자는 `@` 하나뿐임. 표현식 앞에 붙이면 그 표현식이 만들 수 있는 진단 에러가 억제됨
- `set_error_handler()` 로 커스텀 에러 핸들러를 설정했다면 억제되었더라도 핸들러는 호출됨
  - 8.0.0 이전(5.6/7.0): 억제된 에러에 대해 커스텀 핸들러 안에서 `error_reporting()` 을 호출하면 항상 0을 반환
  - 8.0.0부터: `E_ERROR | E_CORE_ERROR | E_COMPILE_ERROR | E_USER_ERROR | E_RECOVERABLE_ERROR | E_PARSE` 값을 반환
  - 5.6/7.0 핸들러에서는 `if (error_reporting() === 0) return false;` 형태로 `@` 억제 여부를 판별하는 관용구가 쓰임
- 표현식이 만든 에러 메시지는 `error_get_last()` 가 반환하는 배열의 `"message"` 원소로 확인 가능. 에러마다 값이 바뀌므로 바로 확인해야 함

#### 예제 #1 의도적인 파일 에러

```php
<?php
$my_file = @file ('non_existent_file') or
    die ("Failed opening file: error was '" . error_get_last()['message'] . "'");
?>
```

#### 예제 #2 표현식 억제

```php
<?php
// this works for any expression, not just functions:
$value = @$cache[$key];
// will not issue a notice if the index $key doesn't exist.
?>
```

- `@` 는 표현식에만 동작함. 값을 얻을 수 있는 것이면 `@` 를 붙일 수 있음
  - 변수, 함수 호출, 일부 언어 구문 호출(예: `include`) 등에 사용 가능
  - 함수·클래스 정의나 `if`, `foreach` 같은 조건 구조에는 붙일 수 없음
- 8.0.0 이전(5.6/7.0): `@` 가 스크립트를 종료시키는 치명적 에러까지 숨길 수 있었음
  - 예: 존재하지 않거나 오타가 난 함수 호출 앞에 `@` 를 붙이면 아무 표시 없이 스크립트가 종료됨

## 실행 연산자

> 원문: https://www.php.net/manual/en/language.operators.execution.php

- 실행 연산자는 백틱(``` `` ```) 하나뿐임. 작은따옴표가 아님
- 백틱 안의 내용을 셸 명령으로 실행하고 출력을 반환함(그냥 출력되는 것이 아니라 변수에 대입 가능)
- `shell_exec()` 와 동일함

#### 예제 #1 백틱 연산자

```php
<?php
$output = `ls -al`;
echo "<pre>$output</pre>";
?>
```

- `shell_exec()` 가 비활성화되어 있으면 백틱 연산자도 비활성화됨
- 다른 일부 언어와 달리 큰따옴표 문자열 안의 백틱은 특별한 의미가 없음
- 8.5.0에서 `shell_exec()` 별칭으로서의 백틱 연산자가 deprecated

## 논리 연산자

> 원문: https://www.php.net/manual/en/language.operators.logical.php

| 예 | 이름 | 결과 |
| --- | --- | --- |
| `$a and $b` | And | 둘 다 true면 true |
| `$a or $b` | Or | 하나라도 true면 true |
| `$a xor $b` | Xor | 하나만 true면 true |
| `! $a` | Not | `$a` 가 true가 아니면 true |
| `$a && $b` | And | 둘 다 true면 true |
| `$a \|\| $b` | Or | 하나라도 true면 true |

- "and", "or" 에 두 가지 형태가 있는 이유는 우선순위가 다르기 때문임. `&&`, `||` 는 `=` 보다 높고 `and`, `or` 는 `=` 보다 낮음

#### 예제 #1 논리 연산자

```php
<?php

// --------------------
// foo() will never get called as those operators are short-circuit

$a = (false && foo());
$b = (true  || foo());
$c = (false and foo());
$d = (true  or  foo());

// --------------------
// "||" has a greater precedence than "or"

// The result of the expression (false || true) is assigned to $e
// Acts like: ($e = (false || true))
$e = false || true;

// The constant false is assigned to $f before the "or" operation occurs
// Acts like: (($f = false) or true)
$f = false or true;

var_dump($e, $f);

// --------------------
// "&&" has a greater precedence than "and"

// The result of the expression (true && false) is assigned to $g
// Acts like: ($g = (true && false))
$g = true && false;

// The constant true is assigned to $h before the "and" operation occurs
// Acts like: (($h = true) and false)
$h = true and false;

var_dump($g, $h);
?>
```

```
bool(true)
bool(false)
bool(false)
bool(true)
```

## 문자열 연산자

> 원문: https://www.php.net/manual/en/language.operators.string.php

- 문자열 연산자는 두 가지
  - 연결 연산자 `.`: 왼쪽과 오른쪽 인자를 이어 붙여 반환
  - 연결 대입 연산자 `.=`: 오른쪽 인자를 왼쪽 인자 뒤에 덧붙임

#### 예제 #1 문자열 연결

```php
<?php
$a = "Hello ";
$b = $a . "World!"; // now $b contains "Hello World!"
var_dump($b);

$a = "Hello ";
$a .= "World!";     // now $a contains "Hello World!"
var_dump($a);
?>
```

- 5.6/7.0에서 `.` 는 `+`, `-` 와 우선순위가 같음(연산자 우선순위 절 참고)

## 배열 연산자

> 원문: https://www.php.net/manual/en/language.operators.array.php

| 예 | 이름 | 결과 |
| --- | --- | --- |
| `$a + $b` | Union | `$a` 와 `$b` 의 합집합 |
| `$a == $b` | Equality | 키/값 쌍이 같으면 true |
| `$a === $b` | Identity | 키/값 쌍이 같고 순서와 타입도 같으면 true |
| `$a != $b` | Inequality | 같지 않으면 true |
| `$a <> $b` | Inequality | 같지 않으면 true |
| `$a !== $b` | Non-identity | 동일하지 않으면 true |

- `+` 는 오른쪽 배열을 왼쪽 배열에 덧붙여 반환함. 양쪽에 모두 있는 키는 왼쪽 원소를 쓰고 오른쪽 원소는 무시함

#### 예제 #1 배열 덧붙이기 연산자

```php
<?php
$a = array("a" => "apple", "b" => "banana");
$b = array("a" => "pear", "b" => "strawberry", "c" => "cherry");

$c = $a + $b; // Union of $a and $b
echo "Union of \$a and \$b: \n";
var_dump($c);

$c = $b + $a; // Union of $b and $a
echo "Union of \$b and \$a: \n";
var_dump($c);

$a += $b; // Union of $a += $b is $a and $b
echo "Union of \$a += \$b: \n";
var_dump($a);
?>
```

- 배열 원소는 키와 값이 같으면 비교 시 같다고 봄

#### 예제 #2 배열 비교

```php
<?php
$a = array("apple", "banana");
$b = array(1 => "banana", "0" => "apple");

var_dump($a == $b); // bool(true)
var_dump($a === $b); // bool(false)
?>
```

## 타입 연산자

> 원문: https://www.php.net/manual/en/language.operators.type.php

- `instanceof` 는 변수가 특정 클래스로 인스턴스화된 객체인지 판별함

#### 예제 #1 클래스와 instanceof

```php
<?php
class MyClass
{
}

class NotMyClass
{
}
$a = new MyClass;

var_dump($a instanceof MyClass);
var_dump($a instanceof NotMyClass);
?>
```

```
bool(true)
bool(false)
```

- 부모 클래스를 상속한 경우, 인터페이스를 구현한 경우에도 true
- 인스턴스가 아닌지 확인할 때는 `!($a instanceof stdClass)` 처럼 괄호와 논리 부정 사용
- 클래스 이름 리터럴 대신 다른 객체(`$a instanceof $b`)나 클래스 이름 문자열 변수(`$a instanceof $c`)도 쓸 수 있음

- 검사 대상이 객체가 아니어도 에러 없이 false를 반환함
- 단, 7.3.0 이전(5.6/7.0)에는 왼쪽에 상수를 쓸 수 없었음

#### 예제 #6 다른 값에 instanceof (5.6/7.0 동작)

```php
<?php
$a = 1;
$b = NULL;
$c = fopen('/tmp/', 'r');
var_dump($a instanceof stdClass); // $a is an integer
var_dump($b instanceof stdClass); // $b is NULL
var_dump($c instanceof stdClass); // $c is a resource
var_dump(FALSE instanceof stdClass);
?>
```

```
bool(false)
bool(false)
bool(false)
PHP Fatal error:  instanceof expects an object instance, constant given
```

- 7.3.0+: 왼쪽에 상수 허용 (`FALSE instanceof stdClass` → `bool(false)`)
- 8.0.0+: 괄호로 감싼, 문자열을 만드는 임의의 표현식을 오른쪽에 쓸 수 있음
- `instanceof` 의 함수형 대응은 `is_a()`
- 관련: `get_class()`, `is_a()`

## 함수형 연산자

> 원문: https://www.php.net/manual/en/language.operators.functional.php

- 파이프 연산자 `|>` 는 8.5 이상 전용임. 5.6/7.0에는 없음

## 제어 구조 개요

> 원문: https://www.php.net/manual/en/control-structures.intro.php

- PHP 스크립트는 일련의 문장으로 구성됨
- 문장은 대입, 함수 호출, 루프, 조건문, 아무것도 하지 않는 빈 문장 등이 될 수 있음
- 문장은 보통 세미콜론으로 끝남
- 중괄호로 여러 문장을 묶어 문장 그룹을 만들 수 있음. 문장 그룹도 하나의 문장임
- 매뉴얼에서는 함수 아래에 있지만 실제로는 언어 구문인 것: `list()`, `array()`, `echo`, `eval()`, `print`

## if

> 원문: https://www.php.net/manual/en/control-structures.if.php

- 코드 조각을 조건부로 실행하는 구조. C와 비슷함

```
if (expr)
  statement
```

- `expr` 은 boolean 값으로 평가됨. true면 `statement` 를 실행하고 false면 무시함
- false로 평가되는 값은 "boolean으로 변환" 절 참고

```php
<?php
$a = 3;
$b = 1;
if ($a > $b)
  echo "a is bigger than b\n";
```

```
a is bigger than b
```

- 여러 문장을 조건부로 실행하려면 문장 그룹으로 묶음

```php
<?php
$a = 3;
$b = 1;
if ($a > $b) {
  echo "a is bigger than b\n";
  $b = $a;
}
var_dump($b);
```

```
a is bigger than b
int(3)
```

- `if` 는 다른 `if` 안에 무한히 중첩 가능

## else

> 원문: https://www.php.net/manual/en/control-structures.else.php

- `if` 조건이 false일 때 실행할 문장을 지정함

```php
<?php
$a = 3;
$b = 5;
if ($a > $b) {
  echo "a is greater than b\n";
} else {
  echo "a is NOT greater than b\n";
}
```

```
a is NOT greater than b
```

- `else` 는 `if` 표현식이 false이고, `elseif` 가 있다면 그것들도 모두 false일 때만 실행됨

### dangling else

- 중첩된 `if-else` 에서 `else` 는 항상 가장 가까운 `if` 에 연결됨

```php
<?php
$a = false;
$b = true;
if ($a)
    if ($b)
        echo "b";
else
    echo "c";
```

- 들여쓰기(PHP에서는 의미 없음)와 달리 `else` 는 `if ($b)` 에 연결되므로 아무것도 출력되지 않음
- 유효한 동작이지만 중괄호로 모호함을 없애는 것을 권장

## elseif / else if

> 원문: https://www.php.net/manual/en/control-structures.elseif.php

- `if` 와 `else` 의 조합. 원래 `if` 가 false일 때 다른 문장을 실행하되, `elseif` 조건이 true일 때만 실행함

```php
<?php
$a = 1;
$b = 1;
if ($a > $b) {
    echo "a is bigger than b";
} elseif ($a == $b) {
    echo "a is equal to b";
} else {
    echo "a is smaller than b";
}
```

```
a is equal to b
```

- 한 `if` 안에 `elseif` 를 여러 개 둘 수 있음. true로 평가되는 첫 번째 `elseif` 가 실행됨
- `else if`(두 단어)로 써도 동작은 `elseif` 와 같음. 문법적 의미는 약간 다르지만(C와 같은 방식) 결과는 같음
- `elseif` 는 앞의 `if` 와 모든 `elseif` 가 false이고 현재 조건이 true일 때만 실행됨
- 주의: 중괄호를 쓸 때만 `elseif` 와 `else if` 가 완전히 같음. 콜론(대체 문법)을 쓸 때는 반드시 한 단어 `elseif` 를 써야 하며, `else if` 로 쓰면 parse error

```php
<?php
$a = 3;
$b = 1;

/* Incorrect Method: */
if ($a > $b):
    echo $a." is greater than ".$b;
else if ($a == $b): // Will not compile.
    echo "The above line causes a parse error.";
endif;
```

```
Parse error: syntax error, unexpected token "if", expecting ":" in script on line 8
```

```php
<?php
$a = 3;
$b = 1;

/* Correct Method: */
if ($a > $b):
    echo $a." is greater than ".$b;
elseif ($a == $b): // Note the combination of the words.
    echo $a." equals ".$b;
else:
    echo $a." is neither greater than or equal to ".$b;
endif;
```

```
3 is greater than 1
```

## 제어 구조의 대체 문법

> 원문: https://www.php.net/manual/en/control-structures.alternative-syntax.php

- `if`, `while`, `for`, `foreach`, `switch`, `declare` 에 대체 문법이 있음
- 여는 중괄호를 콜론(`:`)으로, 닫는 중괄호를 각각 `endif;`, `endwhile;`, `endfor;`, `endforeach;`, `endswitch;`, `enddeclare;` 로 바꿈

```php
<?php
$a = 5;
if ($a == 5): ?>
A is equal to 5
<?php endif; ?>
```

```
A is equal to 5
```

- 위 예에서 HTML 블록 "A is equal to 5" 는 대체 문법 `if` 안에 중첩되어 `$a` 가 5일 때만 출력됨
- `else`, `elseif` 에도 대체 문법 적용 가능

```php
<?php
$a = 5;
if ($a == 5):
    echo "a equals 5";
    echo "...";
elseif ($a == 6):
    echo "a equals 6";
    echo "!!!";
else:
    echo "a is neither 5 nor 6";
endif;
```

```
a equals 5...
```

- 같은 제어 블록 안에서 두 문법을 섞어 쓸 수 없음
- 경고: `switch` 문과 첫 번째 `case` 사이에 출력(공백 포함)이 있으면 문법 오류

```php
<?php
$foo = 1;
switch ($foo): ?>
    <?php case 1: ?>
    Foo is 1
<?php endswitch; ?>
```


- 아래는 유효함. `switch` 문 뒤의 줄바꿈은 닫는 `?>` 의 일부로 취급되어 `switch` 와 `case` 사이에 아무것도 출력되지 않기 때문

```php
<?php
$foo = 1;
switch ($foo): ?>
<?php case 1: ?>
    Foo is 1
<?php endswitch; ?>
```


## while

> 원문: https://www.php.net/manual/en/control-structures.while.php

- PHP에서 가장 단순한 루프. C와 동일하게 동작함

```
while (expr)
    statement
```

- `while` 표현식이 true인 동안 중첩된 문장을 반복 실행함
- 표현식 값은 매 반복 시작 시 검사됨. 반복 도중 값이 바뀌어도 해당 반복이 끝날 때까지는 멈추지 않음
- 처음부터 false면 중첩 문장은 한 번도 실행되지 않음
- 중괄호로 여러 문장을 묶거나 대체 문법 사용 가능

```
while (expr):
    statement
    ...
endwhile;
```

- 아래 두 예제는 같으며 1부터 10까지 출력함

```php
<?php
$i = 1;
while ($i <= 10) {
    echo $i++ . "\n";  /* the printed value would be
                          $i before the increment
                          (post-increment) */
}
```


## do-while

> 원문: https://www.php.net/manual/en/control-structures.do.while.php

- `while` 과 비슷하지만 조건을 각 반복의 시작이 아닌 끝에서 검사함
- 첫 번째 반복은 반드시 실행됨
- 문법은 하나뿐임

```php
<?php
$i = 0;
do {
    echo $i;
} while ($i > 0);
```

```
0
```

- 첫 반복 후 조건이 false(`$i` 가 0보다 크지 않음)이므로 정확히 한 번 실행됨
- C 사용자에게 익숙한 기법: `do-while (0)` 으로 코드 블록을 감싸고 `break` 로 중간에 빠져나감

```php
<?php
$i = 50;
$factor = 0.5;
$minimum_limit = 20;
do {
    if ($i < 5) {
        echo "i is not big enough\n";
        break;
    }
    $i *= $factor;
    if ($i < $minimum_limit) {
        echo "i is less than minimum limit after factor\n";
        break;
    }
    echo $i ." is ok\n";

    /* process i */

} while (0);
```

```
25 is ok
```

- 이 기법 대신 `goto` 를 쓸 수도 있음

## for

> 원문: https://www.php.net/manual/en/control-structures.for.php

- PHP에서 가장 복잡한 루프. C와 동일하게 동작함

```
for (expr1; expr2; expr3)
    statement
```

- `expr1`: 루프 시작 시 무조건 한 번 평가(실행)됨
- `expr2`: 매 반복 시작 시 평가됨. true면 계속 진행하고 false면 루프 종료
- `expr3`: 매 반복 끝에 평가(실행)됨
- 각 표현식은 비어 있거나 쉼표로 구분한 여러 표현식일 수 있음
  - `expr2` 에서는 쉼표로 구분된 모든 표현식이 평가되지만 결과는 마지막 것을 사용함
  - `expr2` 가 비어 있으면 무한 루프(C처럼 암묵적으로 true). 조건부 `break` 로 끝내는 경우에 유용함

- 아래 예제는 모두 1부터 10까지 출력함

```php
<?php
for ($i = 1; $i <= 10; $i++) {
    echo $i . " ";
}
```


```php
<?php
for ($i = 1, $j = 0; $i <= 10; $j += $i, print $i . " ", $i++);
```

```
1 2 3 4 5 6 7 8 9 10
```

- 대체 "콜론 문법" 지원

```
for (expr1; expr2; expr3):
    statement
    ...
endfor;
```

### 성능 관련

- `expr2`, `expr3` 은 매 반복 평가되므로 단순한 표현식을 쓰는 것이 좋음
- 반복 횟수를 미리 알면 `expr2` 에서 함수 호출 대신 변수를 쓰는 것이 좋음

```php
<?php

$people = ['Kalle', 'Pierre'];

// Bad practice: calling a function on every iteration
for($i = 0; $i < getIterationCount($people); ++$i) {
    $people[$i] .= ' is cool';
}

// Good practice: storing the count in a variable
for($i = 0, $peopleCount = getIterationCount($people); $i < $peopleCount; ++$i) {
    $people[$i] .= ' is cool';
}
```

- 첫 번째 루프는 항상 같은 값을 반환하는 함수를 매 반복 호출함. 두 번째는 한 번만 호출함
- 단, 반복 횟수가 고정되므로 루프 안에서 배열을 수정하면 저장된 값이 실제 크기를 반영하지 않음
- 참고
  - 배열 크기는 배열과 함께 저장되므로 내장 `count()` 호출은 원소를 세지 않아 성능 문제가 없음. `COUNT_RECURSIVE` 는 예외(배열 전체를 순회)
  - `Countable` 을 구현한 객체에 대한 `count()` 는 비용이 더 클 수 있음
  - 배열 순회에는 `for` 보다 `foreach` 를 권장

## foreach

> 원문: https://www.php.net/manual/en/control-structures.foreach.php

- 배열과 객체를 쉽게 순회하는 구조
- 다른 타입의 데이터를 담은 변수나 초기화되지 않은 변수에 쓰면 에러 발생
- 키를 선택적으로 받을 수 있음

```
foreach (iterable_expression as $value) {
    statement_list
}

foreach (iterable_expression as $key => $value) {
    statement_list
}
```

- 첫 번째 형태: 매 반복마다 현재 원소의 값을 `$value` 에 대입
- 두 번째 형태: 추가로 현재 원소의 키를 `$key` 에 대입
- `foreach` 는 `current()`, `key()` 등이 쓰는 내부 배열 포인터를 수정하지 않음 (7.0+. 5.6 동작은 아래 참고)
- 객체는 기본적으로 현재 스코프에서 보이는 프로퍼티를 순회함. 객체 순회 방식은 커스터마이즈 가능

#### 예제 #1 일반적인 foreach 사용

```php
<?php

echo "Value only\n";
$array = [1, 2, 3, 17];

foreach ($array as $value) {
    echo "Current element of \$array: $value.\n";
}

echo "\n\nKey and value:\n";
$array = [
    "one" => 1,
    "two" => 2,
    "three" => 3,
    "seventeen" => 17
];

foreach ($array as $key => $value) {
    echo "Key: $key => Value: $value\n";
}

echo "\n\nMulti-dimensional key-value arrays:\n";
$grid = [];
$grid[0][0] = "a";
$grid[0][1] = "b";
$grid[1][0] = "y";
$grid[1][1] = "z";

foreach ($grid as $y => $row) {
    foreach ($row as $x => $value) {
        echo "Value at position x=$x and y=$y: $value\n";
    }
}

echo "\n\nDynamic arrays:\n";
foreach (range(1, 5) as $value) {
    echo "$value\n";
}
```


- `foreach` 는 `@` 로 에러 메시지를 억제하는 기능을 지원하지 않음

### 중첩 배열 언패킹 (5.5+)

- 배열의 배열을 순회하면서 `list()` 로 중첩 배열을 루프 변수에 풀 수 있음
- `[]` 를 이용한 배열 구조분해는 7.1.0+. 5.6/7.0에서는 `list()` 만 사용 가능

```php
<?php
$array = [
    [1, 2],
    [3, 4],
];

foreach ($array as list($a, $b)) {
    echo "A: $a; B: $b\n";
}
```

```
A: 1; B: 2
A: 3; B: 4
```

- 변수가 원소보다 적으면 남는 원소는 무시되고, 쉼표로 원소를 건너뛸 수 있음 (`list(, , $c)`)
- 원소가 모자라면 `Notice: Undefined offset` 발생
- 참고: 원문 예제는 `[$a, $b]` 형태를 함께 쓰지만 7.1+ 문법이라 `list()` 형태만 옮김

### foreach와 참조

- `$value` 앞에 `&` 를 붙이면 루프 안에서 배열 원소를 직접 수정할 수 있음. 값이 참조로 대입됨

```php
<?php
$arr = [1, 2, 3, 4];
foreach ($arr as &$value) {
    $value = $value * 2;
}
// $arr is now [2, 4, 6, 8]
var_dump($arr);
unset($value); // break the reference with the last element
```

- 경고: 마지막 원소에 대한 `$value` 참조는 루프 후에도 남음. `unset()` 으로 제거할 것. 그러지 않으면 아래처럼 동작함

```php
<?php
$arr = [1, 2, 3, 4];
foreach ($arr as &$value) {
    $value = $value * 2;
}
// $arr is now [2, 4, 6, 8]
var_dump($arr);

// without an unset($value), $value is still a reference to the last item: $arr[3]

echo "\nAnother loop:\n";
foreach ($arr as $key => $value) {
    // $arr[3] will be updated with each value from $arr...
    echo "{$key} => {$value}\n";
}
// ...until ultimately the second-to-last value is copied onto the last value
var_dump($arr);
```

```
Another loop:
0 => 2
1 => 4
2 => 6
3 => 6
array(4) {
  [0]=>
  int(2)
  [1]=>
  int(4)
  [2]=>
  int(6)
  [3]=>
  &int(6)
}
```

### foreach 동작 변경 (5.6 → 7.0)

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 7.0에서 주로 내부 배열 포인터 처리와 순회 중 배열 수정에 관한 동작이 바뀜

#### 내부 배열 포인터를 더 이상 변경하지 않음

- 5.6: 순회 중 내부 배열 포인터가 이동함
- 7.0: 이동하지 않음

```php
<?php
$array = [0, 1, 2];
foreach ($array as &$val) {
    var_dump(current($array));
}
?>
```

PHP 5 출력

```
int(1)
int(2)
bool(false)
```

PHP 7 출력

```
int(0)
int(0)
int(0)
```

- 주의(7.0): `foreach` 안이나 직후에 `current()`, `key()`, `next()` 결과에 의존하던 코드는 동작이 바뀜

#### 값 순회는 배열 복사본을 대상으로 함

- 7.0: 기본(값) 모드에서 `foreach` 는 배열 자체가 아니라 복사본을 순회함 → 순회 중 배열을 수정해도 순회되는 값에 영향 없음

#### 참조 순회의 개선

- 7.0: 참조 순회 시 순회 중 배열 변경을 더 잘 추적함. 순회 중 원소를 추가하면 추가된 원소도 순회됨

```php
<?php
$array = [0];
foreach ($array as &$val) {
    var_dump($val);
    $array[1] = 1;
}
?>
```

PHP 5 출력

```
int(0)
```

PHP 7 출력

```
int(0)
int(1)
```

#### Traversable이 아닌 객체 순회

- 7.0: `Traversable` 이 아닌 객체 순회는 참조 배열 순회와 같은 방식으로 동작함 → 순회 중 프로퍼티를 추가·삭제할 때도 위 개선된 동작이 적용됨

## break

> 원문: https://www.php.net/manual/en/control-structures.break.php

- 현재 `for`, `foreach`, `while`, `do-while`, `switch` 구조의 실행을 끝냄
- 선택적 숫자 인자로 몇 단계의 중첩 구조를 빠져나갈지 지정함. 기본값 1(바로 감싸는 구조만)

```php
<?php
$arr = array('one', 'two', 'three', 'four', 'stop', 'five');
foreach ($arr as $val) {
    if ($val == 'stop') {
        break;    /* You could also write 'break 1;' here. */
    }
    echo "$val\n";
}
```

```
one
two
three
four
```

- 선택적 인자 사용

```php
<?php
$i = 0;
while (++$i) {
    switch ($i) {
        case 5:
            echo "At 5\n";
            break 1;  /* Exit only the switch. */
        case 10:
            echo "At 10; quitting\n";
            break 2;  /* Exit the switch and the while. */
        default:
            break;
    }
    echo "$i\n";
}
```

```
1
2
3
4
At 5
5
6
7
8
9
At 10; quitting
```

- 5.4.0부터 `break 0;` 및 변수 인자(`break $num;`)는 허용되지 않음
- 7.0 변경 (migration70.incompatible)
  - 루프나 `switch` 밖의 `break`/`continue` 를 런타임이 아닌 컴파일 시점에 감지하여 `E_COMPILE_ERROR`
  - `break`/`continue` 인자로 상수를 쓸 수 없음 → `E_COMPILE_ERROR`

## continue

> 원문: https://www.php.net/manual/en/control-structures.continue.php

- 루프 구조 안에서 현재 반복의 나머지를 건너뛰고, 조건 평가 후 다음 반복 시작으로 넘어감
- PHP에서 `switch` 는 `continue` 에 대해 루프 구조로 취급됨
  - 인자 없는 `continue` 는 `break` 처럼 동작함. 7.3.0부터는 실수일 가능성이 높으므로 경고 발생(5.6/7.0에서는 경고 없음)
  - 루프 안의 `switch` 에서 바깥 루프의 다음 반복으로 넘어가려면 `continue 2`
- 선택적 숫자 인자로 몇 단계의 감싸는 루프 끝으로 건너뛸지 지정. 기본값 1

```php
<?php
$arr = ['zero', 'one', 'two', 'three', 'four', 'five', 'six'];
foreach ($arr as $key => $value) {
    if (0 === ($key % 2)) { // skip members with even key
        continue;
    }
    echo $value . "\n";
}
```

```
one
three
five
```


| 버전 | 설명 |
| --- | --- |
| 7.3.0 | `switch` 안에서 `break` 처럼 동작하는 `continue` 는 `E_WARNING` 발생 |

## switch

> 원문: https://www.php.net/manual/en/control-structures.switch.php

- 같은 변수(표현식)를 여러 값과 비교하여 일치하는 값에 따라 다른 코드를 실행할 때 연속된 `if` 보다 편리하고 읽기 쉬움
- 다른 언어와 달리 `continue` 가 `switch` 에 적용되어 `break` 처럼 동작함. 루프 안의 `switch` 에서 바깥 루프 다음 반복으로 가려면 `continue 2`
- `switch/case` 는 느슨한 비교(`==`)를 함 → 5.6/7.0에서는 `"a"` 와 `0` 이 일치함(비교 연산자 절 참고)

#### 예제 #1 switch 구조

```php
<?php
$i = 1;

// This switch statement:

switch ($i) {
    case 0:
        echo "i equals 0\n";
        break;
    case 1:
        echo "i equals 1\n";
        break;
    case 2:
        echo "i equals 2\n";
        break;
}

// Is equivalent to:
if ($i == 0) {
    echo "i equals 0\n";
} elseif ($i == 1) {
    echo "i equals 1\n";
} elseif ($i == 2) {
    echo "i equals 2\n";
}
```

```
i equals 1
i equals 1
```

### 실행 방식

- `switch` 는 문장 단위로 실행됨. 처음에는 아무 코드도 실행하지 않음
- `switch` 표현식 값과 일치하는 `case` 를 찾으면 그때부터 문장을 실행함
- `switch` 블록 끝이나 처음 만나는 `break` 까지 계속 실행함. `break` 가 없으면 다음 `case` 의 문장도 실행됨(fall-through)

```php
<?php
$i = 1;

switch ($i) {
    case 0:
        echo "i equals 0\n";
    case 1:
        echo "i equals 1\n";
    case 2:
        echo "i equals 2\n";
}
```

```
i equals 1
i equals 2
```

- `$i` 가 0이면 모든 echo가 실행됨. `break` 를 빠뜨리지 않도록 주의(의도적으로 생략하는 경우도 있음)
- `switch` 는 조건을 한 번만 평가하고 각 `case` 와 비교함. `elseif` 는 조건을 다시 평가함 → 조건이 복잡하거나 빡빡한 루프 안이면 `switch` 가 더 빠를 수 있음
- `case` 의 문장 목록이 비어 있으면 다음 `case` 로 제어가 넘어감

```php
<?php
$i = 1;

switch ($i) {
    case 0:
    case 1:
    case 2:
        echo "i is less than 3 but not negative";
        break;
    case 3:
        echo "i is 3";
}
```

```
i is less than 3 but not negative
```

### default

- 다른 `case` 와 일치하지 않는 모든 값에 일치함

```php
<?php
$i = 4;

switch ($i) {
    case 0:
        echo "i equals 0";
        break;
    case 1:
        echo "i equals 1";
        break;
    case 2:
        echo "i equals 2";
        break;
    default:
       echo "i is not equal to 0, 1 or 2";
}
```

```
i is not equal to 0, 1 or 2
```

- `default` 가 여러 개면 `E_COMPILE_ERROR`
  - 5.6: 여러 `default` 허용(마지막 것이 사용됨)
  - 7.0: 금지 → 주의(7.0): 레거시 코드에 중복 `default` 가 있으면 컴파일 오류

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

- `default` 는 기술적으로 어떤 순서에 둬도 되며 다른 `case` 가 일치하지 않을 때만 사용됨. 관례상 마지막에 둠
- 일치하는 `case` 도 `default` 도 없으면 아무 코드도 실행되지 않음

### case에 표현식 사용

- `case` 값으로 표현식을 쓸 수 있음. 단, 그 표현식은 따로 평가된 뒤 `switch` 값과 느슨하게 비교됨 → `switch` 값에 대한 복잡한 평가에는 쓸 수 없음

```php
<?php
$target = 1;
$start = 3;

switch ($target) {
    case $start - 1:
        print "A";
        break;
    case $start - 2:
        print "B";
        break;
    case $start - 3:
        print "C";
        break;
    case $start - 4:
        print "D";
        break;
}
```

```
B
```

- 더 복잡한 비교에는 `switch (true)` 를 두고 `case $start - $offset === 1:` 처럼 쓰거나 `if-else` 사용

- 대체 문법(`switch ($i):` ... `endswitch;`) 지원
- `case` 뒤에 콜론 대신 세미콜론(`case 'tuborg';`)을 쓸 수 있음. 8.5.0부터 deprecated(5.6/7.0에서는 경고 없음)

## match

> 원문: https://www.php.net/manual/en/control-structures.match.php

- `match` 표현식은 8.0+ 전용. 5.6/7.0에는 없음

## declare

> 원문: https://www.php.net/manual/en/control-structures.declare.php

- 코드 블록의 실행 지시어(directive)를 설정하는 구조

```
declare (directive)
    statement
```

- 인식되는 지시어
  - `ticks`
  - `encoding`
  - `strict_types` (7.0+)
- 지시어는 파일 컴파일 시 처리되므로 값으로 리터럴만 쓸 수 있음. 변수와 상수는 불가

```php
<?php
// This is valid:
declare(ticks=1);

// This is invalid:
const TICK_VALUE = 1;
declare(ticks=TICK_VALUE);
```

- `statement` 부분이 어떻게 실행되고 어떤 부수 효과가 있는지는 지시어에 따라 다름
- 전역 스코프에서 쓰면 그 뒤의 모든 코드에 영향을 줌. 단, `declare` 가 있는 파일이 include된 경우 부모 파일에는 영향 없음

```php
<?php
// these are the same:

// you can use this:
declare(ticks=1) {
    // entire script here
}

// or you can use this:
declare(ticks=1);
// entire script here
```

### Ticks

- tick은 `declare` 블록 안에서 파서가 실행하는 저수준 tickable 문장 N개마다 발생하는 이벤트임
- N은 `ticks=N` 으로 지정
- 모든 문장이 tickable인 것은 아님. 보통 조건 표현식과 인자 표현식은 tickable이 아님
- tick마다 발생할 이벤트는 `register_tick_function()` 으로 지정. tick마다 여러 이벤트가 발생할 수 있음

#### 예제 #1 tick 사용 예

```php
<?php

declare(ticks=1);

// A function called on each tick event
function tick_handler()
{
    echo "tick_handler() called\n";
}

register_tick_function('tick_handler'); // causes a tick event

$a = 1; // causes a tick event

if ($a > 0) {
    $a += 2; // causes a tick event
    print $a . "\n"; // causes a tick event
}
```

```
tick_handler() called
tick_handler() called
tick_handler() called
3
tick_handler() called
```

- 관련: `register_tick_function()`, `unregister_tick_function()`
- 7.0 변경: `declare(ticks)` 지시어가 다른 컴파일 단위(다른 파일)로 새어 나가지 않음 (migration70.incompatible)

### Encoding

- `encoding` 지시어로 스크립트별 인코딩 지정

#### 예제 #2 스크립트 인코딩 선언

```php
<?php
declare(encoding='ISO-8859-1');
// code here
```

- 네임스페이스와 함께 쓸 때 유효한 문법은 `declare(encoding='...');` 뿐임. `declare(encoding='...') {}` 는 parse error
- 관련: `zend.script_encoding`

### strict_types (7.0+)

> 출처: https://www.php.net/manual/en/language.types.declarations.php#language.types.declarations.strict

- 5.6에는 없음. 7.0에서 스칼라 타입 선언과 함께 추가됨
- 파일 맨 위에 `declare(strict_types=1);` 을 두면 그 파일에서 하는 함수 호출에 엄격 모드가 적용됨
- 자세한 동작은 함수 문서(04 파일)의 타입 선언·strict_types 절 참고

## return

> 원문: https://www.php.net/manual/en/function.return.php

- 호출한 쪽으로 프로그램 제어를 돌려줌. 호출 직후의 표현식부터 실행이 재개됨
- 함수 안에서 호출하면 현재 함수 실행을 즉시 끝내고 인자를 함수 호출의 값으로 반환함
- `eval()` 문이나 스크립트 파일의 실행도 끝냄
- 전역 스코프에서 호출하면 현재 스크립트 파일의 실행을 끝냄
  - 현재 파일이 include/require된 것이면 호출한 파일로 제어가 돌아감
  - include된 경우 `return` 에 준 값이 `include` 호출의 값이 됨
  - 메인 스크립트 파일에서 호출하면 스크립트 실행이 끝남
  - `auto_prepend_file`, `auto_append_file` 로 지정된 파일이면 그 파일의 실행이 끝남
- 참고
  - `return` 은 함수가 아니라 언어 구문이므로 인자를 감싸는 괄호는 필요 없으며 사용을 권장하지 않음
  - 인자가 없으면 괄호도 생략해야 하며 null이 반환됨. 인자 없이 괄호만 쓰면 parse error
  - 7.1.0+: 반환형을 선언한 함수에서 인자 없는 `return` 은 `E_COMPILE_ERROR`(반환형이 void면 반대로 인자가 있는 `return` 이 오류). void는 7.1+ 이므로 7.0에는 해당 없음

## require

> 원문: https://www.php.net/manual/en/function.require.php

- `include` 와 같지만 실패 시 치명적 오류를 냄
  - 8.0.0 이전(5.6/7.0): `E_COMPILE_ERROR` 수준 오류
  - 8.0.0+: `Error` 예외
- `include` 는 실패 시 경고(`E_WARNING`)만 냄
- 동작 방식은 `include` 문서 참고

## include

> 원문: https://www.php.net/manual/en/function.include.php

- 지정한 파일을 포함하고 평가함. 아래 내용은 `require` 에도 적용됨

### 파일 탐색

- 주어진 파일 경로로 포함하며, 경로가 없으면 `include_path` 를 사용함
- `include_path` 에서 찾지 못하면 호출한 스크립트의 디렉터리와 현재 작업 디렉터리를 마지막으로 확인한 뒤 실패함
- 파일을 찾지 못하면 `include` 는 `E_WARNING`, `require` 는 `E_ERROR` 를 냄
- 파일에 접근할 수 없으면 최종 `E_WARNING`/`E_ERROR` 전에 추가 `E_WARNING` 이 발생함
- 경로가 정의되어 있으면(절대 경로: Windows의 드라이브 문자 또는 `\`, Unix/Linux의 `/` 로 시작 / 상대 경로: `.` 또는 `..` 로 시작) `include_path` 는 완전히 무시됨
  - 예: `../` 로 시작하면 부모 디렉터리에서 찾음

### 스코프

- 포함된 파일의 코드는 `include` 가 일어난 줄의 변수 스코프를 물려받음
  - 호출한 파일의 그 줄에서 사용 가능한 모든 변수를 포함된 파일에서 그 시점부터 사용 가능
- 포함된 파일에서 정의한 모든 함수와 클래스는 전역 스코프를 가짐

#### 예제 #1 기본 include

```php
vars.php
<?php

$color = 'green';
$fruit = 'apple';

?>

test.php
<?php

echo "A $color $fruit"; // A

include 'vars.php';

echo "A $color $fruit"; // A green apple

?>
```

- 함수 안에서 include하면 포함된 파일의 코드 전체가 그 함수 안에서 정의된 것처럼 동작함 → 함수의 변수 스코프를 따름
- 예외: 매직 상수는 include 전에 파서가 평가함

#### 예제 #2 함수 안에서 include

```php
<?php

function foo()
{
    global $color;

    include 'vars.php';

    echo "A $color $fruit";
}

/* vars.php is in the scope of foo() so     *
* $fruit is NOT available outside of this  *
* scope.  $color is because we declared it *
* as global.                               */

foo();                    // A green apple
echo "A $color $fruit";   // A green
```

- 파일을 포함하면 대상 파일 시작에서 PHP 모드를 벗어나 HTML 모드가 되고 끝에서 다시 돌아옴 → 대상 파일에서 PHP로 실행할 코드는 반드시 유효한 PHP 시작/종료 태그로 감싸야 함

### URL include

- "URL include wrappers" 가 활성화되어 있으면 로컬 경로 대신 URL(HTTP 등 지원 래퍼)로 포함할 파일을 지정할 수 있음
- 대상 서버가 대상 파일을 PHP로 해석하면 HTTP GET 쿼리 문자열로 변수를 전달할 수 있음
  - 엄밀히는 파일을 포함해 부모 스코프를 물려받는 것과 다름. 스크립트는 원격 서버에서 실행되고 그 결과가 로컬 스크립트에 포함됨

- 보안 경고
  - 원격 파일은 원격 서버에서 처리될 수 있지만(확장자와 원격 서버의 PHP 실행 여부에 따라) 결과는 로컬 서버에서 처리되므로 여전히 유효한 PHP 스크립트를 만들어야 함
  - 원격 서버에서 처리하고 출력만 할 거라면 `readfile()` 이 훨씬 나음
  - 그렇지 않다면 원격 스크립트가 유효하고 의도한 코드를 만들도록 특별히 주의해야 함

### 반환값 처리

- 실패 시 `false` 를 반환하고 경고 발생
- 성공 시 포함된 파일이 따로 지정하지 않으면 1을 반환함
- 포함된 파일 안에서 `return` 을 실행하면 그 파일 처리를 끝내고 호출한 스크립트로 돌아감. 값도 반환 가능
- `include` 호출의 값은 일반 함수처럼 받을 수 있음. 원격 파일은 출력이 유효한 PHP 태그를 가져야만 가능
- `include` 는 특수 언어 구문이므로 인자에 괄호가 필요 없음. 반환값 비교 시 주의

#### 예제 #4 include 반환값 비교

```php
<?php
// won't work, evaluated as include(('vars.php') == TRUE), i.e. include('1')
if (include('vars.php') == TRUE) {
    echo 'OK';
}

// works
if ((include 'vars.php') == TRUE) {
    echo 'OK';
}
```

#### 예제 #5 include와 return

```php
return.php
<?php

$var = 'PHP';

return $var;

?>

noreturn.php
<?php

$var = 'PHP';

?>

testreturns.php
<?php

$foo = include 'return.php';

echo $foo; // prints 'PHP'

$bar = include 'noreturn.php';

echo $bar; // prints 1

?>
```

- `$bar` 는 include가 성공했으므로 1임
- 포함된 파일에 함수가 정의되어 있으면 `return` 앞이든 뒤든 메인 파일에서 사용 가능
- 같은 파일을 두 번 include하면 함수가 이미 선언되어 있으므로 fatal error
- 이미 포함되었는지 확인하고 조건부로 return하는 대신 `include_once` 사용을 권장

- 출력 버퍼링 함수와 함께 쓰면 PHP 파일 실행 결과를 문자열로 받을 수 있음 (`ob_start(); include $filename; return ob_get_clean();`)

- 스크립트에 파일을 자동 포함하려면 php.ini의 `auto_prepend_file`, `auto_append_file` 설정 참고
- 언어 구문이므로 가변 함수나 named arguments로 호출할 수 없음
- 관련: `require`, `require_once`, `include_once`, `get_included_files()`, `readfile()`, `virtual()`, `include_path`

## require_once

> 원문: https://www.php.net/manual/en/function.require-once.php

- `require` 와 같지만 해당 파일이 이미 포함되었는지 확인하고, 포함되었으면 다시 포함하지 않음
- `_once` 동작과 비 `_once` 버전과의 차이는 `include_once` 문서 참고

## include_once

> 원문: https://www.php.net/manual/en/function.include-once.php

- 스크립트 실행 중 지정한 파일을 포함하고 평가함
- `include` 와 비슷하지만, 파일의 코드가 이미 포함되었으면 다시 포함하지 않고 `true` 를 반환함
- 이름 그대로 파일을 한 번만 포함함
- 스크립트 실행 중 같은 파일이 여러 번 포함·평가될 수 있는 경우 함수 재정의, 변수 값 재대입 등의 문제를 피하는 데 도움이 됨
- 동작 방식은 `include` 문서 참고

## goto

> 원문: https://www.php.net/manual/en/control-structures.goto.php

- 5.3.0+
- 프로그램의 다른 부분으로 점프함
- 대상 지점은 대소문자를 구분하는 레이블 + 콜론으로 지정하고, `goto` 뒤에 대상 레이블을 써서 지시함
- 제한 없는 goto가 아님
  - 대상 레이블은 같은 파일, 같은 컨텍스트 안에 있어야 함 → 함수나 메서드 밖으로 나가거나 안으로 들어갈 수 없음
  - 루프나 `switch` 구조 안으로 점프할 수 없음
  - 밖으로 빠져나오는 것은 가능. 다단계 `break` 대신 흔히 쓰임

#### 예제 #1 goto 예제

```php
<?php
goto a;
echo 'Foo';

a:
echo 'Bar';
```

```
Bar
```

#### 예제 #2 goto 루프 예제

```php
<?php
for ($i = 0, $j = 50; $i < 100; $i++) {
    while ($j--) {
        if ($j == 17) {
            goto end;
        }
    }
}
echo "i = $i";
end:
echo 'j hit 17';
```

```
j hit 17
```

#### 예제 #3 동작하지 않는 경우

```php
<?php
goto loop;
for ($i = 0, $j = 50; $i < 100; $i++) {
    while ($j--) {
        loop:
    }
}
echo "$i = $i";
```

```
Fatal error: 'goto' into loop or switch statement is disallowed in script on line 2
```

