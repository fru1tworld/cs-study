# PHP 함수와 참조

## 함수 (Functions)

> 원문: https://www.php.net/manual/en/language.functions.php

하위 항목

- 사용자 정의 함수
- 함수 매개변수와 인자
- 반환값
- 가변 함수
- 내장 함수
- 익명 함수
- 화살표 함수 (7.4+)
- First class callable 문법 (8.1+)
- Partial function application (8.x 전용, 이 문서에서는 다루지 않음)

## 사용자 정의 함수

> 원문: https://www.php.net/manual/en/functions.user-defined.php

### 정의 문법

- `function` 키워드, 이름, 괄호로 감싼 쉼표 구분 매개변수 목록(비어 있을 수 있음), 중괄호로 감싼 본문으로 정의함

#### 예제 #1 foo라는 새 함수 선언

```php
<?php
function foo($arg_1, $arg_2, /* ..., */ $arg_n)
{
    echo "Example function.\n";
    return $retval;
}
```

- 매개변수 목록 끝의 trailing comma(`function foo($arg_1, $arg_2,) { }`)는 8.0.0+. 5.6/7.0에서는 parse error
- 함수 본문에는 다른 함수와 클래스 정의를 포함해 모든 유효한 PHP 코드가 올 수 있음

### 함수 이름 규칙

- PHP의 다른 레이블과 같은 규칙. 문자 또는 밑줄로 시작하고 그 뒤에 문자, 숫자, 밑줄이 임의 개수 옴
- 정규식: `^[a-zA-Z_\x80-\xff][a-zA-Z0-9_\x80-\xff]*$`

### 정의 시점

- 함수는 참조되기 전에 정의될 필요가 없음
- 단, 아래 두 예제처럼 조건부로 정의된 함수는 호출 전에 그 정의가 처리되어야 함

#### 예제 #2 조건부 함수

```php
<?php
$makefoo = true;

/* We can't call foo() from here
   since it doesn't exist yet,
   but we can call bar() */
if (function_exists('foo')) {
    foo();
} else {
    echo "Function foo does not exist (yet).\n";
}

bar();

if ($makefoo) {
  function foo()
  {
    echo "I don't exist until program execution reaches me.\n";
  }
}

/* Now we can safely call foo()
   since $makefoo evaluated to true */

if ($makefoo) foo();

function bar()
{
  echo "I exist immediately upon program start.\n";
}
```

#### 예제 #3 함수 안의 함수

```php
<?php
function foo()
{
  function bar()
  {
    echo "I don't exist until foo() is called.\n";
  }
}

/* We can't call bar() yet
   since it doesn't exist. */
if (function_exists('bar')) {
    bar();
}

foo();

/* Now we can call bar(),
   foo()'s processing has
   made it accessible. */

bar();
```

### 스코프와 오버로딩

- PHP의 모든 함수와 클래스는 전역 스코프를 가짐. 함수 안에서 정의되었어도 밖에서 호출할 수 있고 그 반대도 가능
- 함수 오버로딩을 지원하지 않음. 이미 선언된 함수를 정의 해제하거나 재정의할 수도 없음
- 함수 이름은 ASCII `A`~`Z` 에 대해 대소문자를 구분하지 않음. 그래도 선언된 대로 호출하는 것이 좋음
- 가변 인자와 기본 인자 모두 지원함. `func_num_args()`, `func_get_arg()`, `func_get_args()` 참고

### 재귀

#### 예제 #4 재귀 함수

```php
<?php
function recursion($a)
{
    if ($a < 20) {
        echo "$a\n";
        recursion($a + 1);
    }
}

recursion(17);
```

- 재귀 깊이가 100~200을 넘으면 스택이 깨져 현재 스크립트가 종료될 수 있음. 무한 재귀는 프로그래밍 오류로 간주됨

### 5.6 / 7.0 차이: 중복 매개변수 이름

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 7.0부터 같은 이름의 매개변수를 둘 이상 정의할 수 없음 → `E_COMPILE_ERROR`
- 5.6에서는 허용되었음(마지막 매개변수가 값을 가짐)

```php
<?php
function foo($a, $b, $unused, $unused) {
    //
}
?>
```

## 함수 매개변수와 인자

> 원문: https://www.php.net/manual/en/functions.arguments.php

- 매개변수는 함수 시그니처에 선언함
- 인자 목록(쉼표로 구분된 표현식 목록)으로 함수에 정보를 전달함
- 인자는 왼쪽에서 오른쪽으로 평가되고, 함수가 실제로 호출되기 전에 결과가 매개변수에 대입됨(eager evaluation)
- 지원하는 방식
  - 값에 의한 전달(기본)
  - 참조에 의한 전달
  - 기본 인자 값
  - 가변 길이 인자 목록 (`...` 문법은 5.6+)
  - named arguments (8.0+ 전용)
- 함수 호출 인자 목록의 trailing comma는 7.3.0+, 매개변수 목록의 trailing comma는 8.0.0+. 둘 다 5.6/7.0에서는 쓸 수 없음

### 참조에 의한 인자 전달

- 기본적으로 인자는 값으로 전달됨. 함수 안에서 인자 값을 바꿔도 함수 밖에는 영향 없음
- 함수가 인자를 수정하게 하려면 참조로 전달해야 함
- 항상 참조로 전달하려면 함수 정의에서 매개변수 이름 앞에 `&` 를 붙임

#### 예제 #2 함수 인자를 참조로 전달

```php
<?php
function add_some_extra(&$string)
{
    $string .= 'and something extra.';
}
$str = 'This is a string, ';
add_some_extra($str);
echo $str;    // outputs 'This is a string, and something extra.'
```

- 참조를 기대하는 매개변수에 상수 표현식을 인자로 넘기면 오류

### 기본 매개변수 값

- 변수 대입과 비슷한 문법으로 매개변수의 기본값을 정의할 수 있음
- 기본값은 해당 인자가 전달되지 않았을 때만 사용됨. null을 넘기면 기본값이 대입되지 않음

#### 예제 #3 기본 매개변수 사용

```php
<?php
function makecoffee($type = "cappuccino")
{
    return "Making a cup of $type.\n";
}
echo makecoffee();
echo makecoffee(null);
echo makecoffee("espresso");
```

```
Making a cup of cappuccino.
Making a cup of .
Making a cup of espresso.
```

- 기본값으로 쓸 수 있는 것: 스칼라 값, 배열, 특수 타입 null. `new ClassName()` 형태의 객체는 8.1.0+ 전용

#### 예제 #4 스칼라가 아닌 타입을 기본값으로 사용

```php
<?php
function makecoffee($types = array("cappuccino"), $coffeeMaker = NULL)
{
    $device = is_null($coffeeMaker) ? "hands" : $coffeeMaker;
    return "Making a cup of ".join(", ", $types)." with $device.\n";
}
echo makecoffee();
echo makecoffee(array("cappuccino", "lavazza"), "teapot");
```

```
Making a cup of cappuccino with hands.
Making a cup of cappuccino, lavazza with teapot.
```

- 기본값은 상수 표현식이어야 함. 변수, 클래스 멤버, 함수 호출 등은 불가
  - 5.6에서 상수 표현식(constant expressions)이 추가되어 기본값에 숫자·문자열 리터럴과 상수를 조합한 스칼라 표현식을 쓸 수 있게 됨 (migration56 참고, 아래 예)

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

```
4
The value of THREE is 3
```

### 선택적 매개변수의 위치

- 선택적 매개변수는 필수 매개변수 뒤에 두어야 함. 그렇지 않으면 호출 시 생략할 수 없음

#### 예제 #6 기본 매개변수의 잘못된 사용

```php
<?php
function makeyogurt($container = "bowl", $flavour)
{
    return "Making a $container of $flavour yogurt.\n";
}

echo makeyogurt("raspberry"); // "raspberry" is $container, not $flavour
```

- 원문 출력은 8.x 기준(`Deprecated` + `ArgumentCountError`)
- 5.6/7.0: deprecation 없이 정의되며, 호출 시 `$flavour` 누락에 대해 Warning(`Missing argument 2`)이 나고 `$flavour` 는 null로 처리됨
  - 7.1.0부터 기본값 없는 매개변수를 생략하면 `ArgumentCountError`. 이전(5.6/7.0)에는 Warning

#### 예제 #7 기본 매개변수의 올바른 사용

```php
<?php
function makeyogurt($flavour, $container = "bowl")
{
    return "Making a $container of $flavour yogurt.\n";
}

echo makeyogurt("raspberry"); // "raspberry" is $flavour
```

```
Making a bowl of raspberry yogurt.
```

- 8.0.0+: named arguments로 여러 선택적 매개변수를 건너뛸 수 있음. 필수 매개변수 앞의 선택적 매개변수 선언은 deprecated
- 참조로 인자를 받는 매개변수도 기본값을 가질 수 있음

### 가변 길이 인자 목록 (`...`, 5.6+)

- 사용자 정의 함수에서 `...` 토큰으로 가변 길이 인자 목록을 지원함
- 매개변수 목록에 `...` 를 두면 가변 개수의 인자를 받음. 인자들은 배열로 해당 변수에 전달됨

#### 예제 #10 `...` 로 가변 인자 접근

```php
<?php
function sum(...$numbers) {
    $acc = 0;
    foreach ($numbers as $n) {
        $acc += $n;
    }
    return $acc;
}

echo sum(1, 2, 3, 4);
```

```
10
```

#### 5.6 신규 기능 예제: 필수·선택 매개변수와 함께 사용

> 출처: https://www.php.net/manual/en/migration56.new-features.php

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

```
$req: 1; $opt: 0; number of params: 0
$req: 1; $opt: 2; number of params: 0
$req: 1; $opt: 2; number of params: 1
$req: 1; $opt: 2; number of params: 2
$req: 1; $opt: 2; number of params: 3
```

- `...` 앞에 일반 위치 매개변수를 둘 수 있음. 이 경우 위치 인자와 매칭되지 않은 나머지 인자만 배열에 들어감
- `...` 앞에 타입 선언을 붙일 수 있음. 그러면 `...` 가 받는 모든 인자가 그 타입과 일치해야 함
- `&...` 처럼 앰퍼샌드를 붙이면 가변 인자도 참조로 전달됨

#### 예제 #12 타입이 선언된 가변 인자

```php
<?php
function total_intervals($unit, DateInterval ...$intervals) {
    $time = 0;
    foreach ($intervals as $interval) {
        $time += $interval->$unit;
    }
    return $time;
}

$a = new DateInterval('P1D');
$b = new DateInterval('P2D');
echo total_intervals('d', $a, $b).' days';

// This will fail, since null isn't a DateInterval object.
echo total_intervals('d', null);
```

```
3 days
Fatal error: Uncaught TypeError: total_intervals(): Argument #2 must be of type DateInterval, null given, called in script on line 15 and defined in script:2
```

- 위 오류 메시지는 7.x/8.x 형식. 5.6에서는 `Catchable fatal error: Argument 2 passed to total_intervals() must be an instance of DateInterval, null given` 형태의 recoverable fatal error임 (7.0부터 `TypeError` 예외)

### 5.5 이하 방식: `func_get_args()`

- `...` 가 없던 5.5 이하에서는 매개변수 없이 정의한 뒤 `func_num_args()`, `func_get_arg()`, `func_get_args()` 로 가변 인자를 처리했음
- 5.6/7.0 모두 이 방식도 그대로 동작함

> 출처: https://www.php.net/manual/en/function.func-get-args.php

#### func_get_args() 예제

```php
<?php
function foo()
{
    $numargs = func_num_args();
    echo "Number of arguments: $numargs \n";
    if ($numargs >= 2) {
        echo "Second argument is: " . func_get_arg(1) . "\n";
    }
    $arg_list = func_get_args();
    for ($i = 0; $i < $numargs; $i++) {
        echo "Argument $i is: " . $arg_list[$i] . "\n";
    }
}

foo(1, 2, 3);
?>
```

```
Number of arguments: 3
Second argument is: 2
Argument 0 is: 1
Argument 1 is: 2
Argument 2 is: 3
```

- 사용자 정의 함수 밖에서 호출하면 경고 발생
- 전달된 인자의 복사본만 반환하며, 전달되지 않은(기본값) 인자는 포함하지 않음

#### 5.6 / 7.0 차이: 현재 값 반환

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- `func_get_arg()`, `func_get_args()`, `debug_backtrace()`, 예외 backtrace가 매개변수에 전달된 원래 값이 아니라 현재 값(수정되었을 수 있음)을 보고함
  - 5.6: 원래 전달된 값
  - 7.0: 현재 값
- 참조로 전달된 인자는 5.6에서도 변경이 반영됨. 7.0부터는 값 전달 인자도 현재 값이 반환됨

```php
<?php
function foo($x) {
    $x++;
    var_dump(func_get_arg(0));
}
foo(1);?>
```

PHP 5 출력

```
1
```

PHP 7 출력

```
2
```

- 주의(7.0): 함수 앞부분에서 매개변수를 덮어쓴 뒤 `func_get_args()` 로 원래 인자를 읽던 코드는 결과가 달라짐. 필요하면 `func_get_args()` 를 함수 시작 부분에서 먼저 호출해 둘 것

#### byref/byval 인자 예제 (7.0+ 동작)

```php
<?php
function byVal($arg) {
    echo 'As passed     : ', var_export(func_get_args()), PHP_EOL;
    $arg = 'baz';
    echo 'After change  : ', var_export(func_get_args()), PHP_EOL;
}

function byRef(&$arg) {
    echo 'As passed     : ', var_export(func_get_args()), PHP_EOL;
    $arg = 'baz';
    echo 'After change  : ', var_export(func_get_args()), PHP_EOL;
}

$arg = 'bar';
byVal($arg);
byRef($arg);
?>
```

```
As passed     : array (
  0 => 'bar',
)
After change  : array (
  0 => 'baz',
)
As passed     : array (
  0 => 'bar',
)
After change  : array (
  0 => 'baz',
)
```

- 5.6에서는 `byVal()` 의 "After change" 가 `'bar'` 로 출력됨(원래 값). `byRef()` 는 5.6/7.0 모두 `'baz'`

### 인자 언패킹 (`...`, 5.6+)

- 함수 호출 시 `...` 로 배열 또는 `Traversable` 변수·리터럴을 인자 목록으로 풀 수 있음. 다른 언어(예: Ruby)의 splat 연산자와 같음

#### 예제 #11 `...` 로 인자 제공

```php
<?php
function add($a, $b) {
    return $a + $b;
}

echo add(...[1, 2])."\n";

$a = [1, 2];
echo add(...$a);
```

```
3
3
```

#### 5.6 신규 기능 예제

```php
<?php
function add($a, $b, $c) {
    return $a + $b + $c;
}

$operators = [2, 3];
echo add(1, ...$operators);
?>
```

```
6
```

- 5.6 이전에는 `call_user_func_array()` 를 써야 했음
- 문자열 키를 가진 배열 언패킹(named arguments로 매핑)과 언패킹 뒤 named argument 사용은 8.1+ 전용

### Named Arguments

- 8.0.0+ 전용. 5.6/7.0에는 없음

## 타입 선언

> 원문: https://www.php.net/manual/en/language.types.declarations.php
> 출처(7.0 신규): https://www.php.net/manual/en/migration70.new-features.php

- 함수 인자, 반환값(7.0+), 클래스 프로퍼티(7.4+), 클래스 상수(8.3+)에 타입 선언을 붙일 수 있음
- 호출 시점에 값이 지정한 타입인지 확인하고, 아니면 오류
  - 5.6: recoverable fatal error (`E_RECOVERABLE_ERROR`, "Catchable fatal error")
  - 7.0: `TypeError` 예외

### 5.6 / 7.0에서 쓸 수 있는 타입

| 타입 | 사용 가능 버전 | 비고 |
| --- | --- | --- |
| 클래스/인터페이스 이름 | 5.0+ | 해당 클래스·인터페이스의 instanceof여야 함 |
| `self` | 5.0+ | 메서드가 정의된 클래스 |
| `array` | 5.1+ | |
| `callable` | 5.4+ | 클래스 프로퍼티 타입으로는 사용 불가. 함수 시그니처는 지정할 수 없음 |
| `bool`, `int`, `float`, `string` | 7.0+ | 스칼라 타입 선언 |

- 7.1+: nullable(`?T`), `void`, `iterable` / 7.2+: `object` / 8.0+: union, `mixed`, `static` 등
- 5.6/7.0에서 null을 허용하려면 기본값을 null로 둠(`function f(C $c = null)`). 이 방식은 8.4에서 deprecated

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

```
object(C)#1 (0) {
}
NULL
```

### 스칼라 타입 별칭 미지원

- `boolean`, `integer`, `double` 같은 별칭은 지원하지 않음. 클래스·인터페이스 이름으로 취급됨
  - 예: `function test(boolean $param) {}` 는 `boolean` 클래스의 인스턴스를 요구함 → `test(true)` 는 오류
- 주의(7.0): 5.6 이하에서는 `int`, `string` 등도 클래스 이름으로 취급되었음. 7.0부터 `bool`, `int`, `float`, `string`, `null`, `true`, `false` 는 클래스·인터페이스·트레이트 이름으로 쓸 수 없음 (`resource`, `object`, `mixed`, `numeric` 은 예약되어 사용 비권장)

### 클래스·인터페이스 타입 예제

#### 예제 #3 기본 클래스 타입 선언

```php
<?php
class C {}
class D extends C {}

// This doesn't extend C.
class E {}

function f(C $c) {
    echo get_class($c)."\n";
}

f(new C);
f(new D);
f(new E);
?>
```

PHP 8 출력

```
C
D

Fatal error: Uncaught TypeError: f(): Argument #1 ($c) must be of type C, E given, called in /in/gLonb on line 14 and defined in /in/gLonb:8
```

#### 예제 #4 기본 인터페이스 타입 선언

```php
<?php
interface I { public function f(); }
class C implements I { public function f() {} }

// This doesn't implement I.
class E {}

function f(I $i) {
    echo get_class($i)."\n";
}

f(new C);
f(new E);
?>
```

### 참조 전달 매개변수의 타입

- 참조 전달 매개변수에 타입 선언이 있으면 변수 타입은 함수 진입 시에만 검사되고 반환 시에는 검사되지 않음 → 함수가 참조로 전달된 변수의 타입을 바꿀 수 있음

#### 예제 #1 타입이 있는 참조 전달 매개변수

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

```
int(1)

Fatal error: Uncaught TypeError: array_baz(): Argument #1 ($param) must be of type array, int given, called in - on line 9 and defined in -:2
```

### 스칼라 타입 선언 (7.0+)

- 7.0에서 추가됨. coercive(기본)와 strict 두 가지 모드가 있음
- 강제 가능한 타입: `string`, `int`, `float`, `bool`. PHP 5의 클래스 이름, 인터페이스, `array`, `callable` 을 보완함

```php
<?php
// Coercive mode
function sumOfInts(int ...$ints)
{
    return array_sum($ints);
}

var_dump(sumOfInts(2, '3', 4.1));
```

```
int(9)
```

### strict_types (7.0+)

- 기본적으로 PHP는 가능하면 잘못된 타입의 값을 기대하는 스칼라 타입으로 강제 변환함
  - 예: `string` 을 기대하는 매개변수에 int를 넘기면 string 변수를 받음
- 파일 단위로 엄격 모드를 켤 수 있음. 엄격 모드에서는 타입 선언과 정확히 일치하는 값만 허용되고 그렇지 않으면 `TypeError`
  - 유일한 예외: int 값은 float 타입 선언을 통과함
- `declare(strict_types=1);` 로 켬. 파일 맨 위(첫 문장)에 있어야 함
- 이 지시어는 매개변수 타입뿐 아니라 반환 타입, 내장 PHP 함수, 로드된 확장의 함수 호출에도 영향을 줌
- 경고: 내장 함수 내부에서 일어나는 함수 호출(예: 콜백 호출)은 `strict_types` 의 영향을 받지 않음
- 엄격 타이핑은 해당 파일 안에서 하는 함수 호출에 적용되며, 그 파일에서 선언된 함수에 적용되는 것이 아님
  - strict가 아닌 파일에서 strict 파일에 정의된 함수를 호출하면 호출자 설정(coercive)이 따르므로 값이 강제 변환됨
- 엄격 타이핑은 스칼라 타입 선언에만 정의됨

#### 예제 #10 인자 값에 대한 strict 타이핑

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

PHP 8 출력

```
int(3)

Fatal error: Uncaught TypeError: sum(): Argument #1 ($a) must be of type int, float given, called in - on line 9 and defined in -:4
```

#### 예제 #11 인자 값에 대한 coercive 타이핑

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

```
int(3)
int(3)
```

#### 예제 #12 반환값에 대한 strict 타이핑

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

```
int(3)

Fatal error: Uncaught TypeError: sum(): Return value must be of type int, float returned in -:5
```

- 주의(7.0): 5.6 → 7.0 이전 시 기존 코드에 `strict_types` 를 일괄 적용하면 내장 함수 호출(예: `strlen(123)`, `substr($s, "1")`)까지 `TypeError` 가 날 수 있음. 파일 단위로 점진 적용이 안전함

## 반환값

> 원문: https://www.php.net/manual/en/functions.returning-values.php

- 선택적인 `return` 문으로 값을 반환함. 배열과 객체를 포함해 모든 타입을 반환할 수 있음
- `return` 은 함수 실행을 즉시 끝내고 호출한 줄로 제어를 돌려줌
- `return` 을 생략하면 null이 반환됨

#### 예제 #1 return 사용

```php
<?php
function square($num)
{
    return $num * $num;
}
echo square(4);   // outputs '16'.
```

- 여러 값을 반환할 수 없지만 배열을 반환하면 비슷한 효과를 낼 수 있음

#### 예제 #2 배열을 반환해 여러 값 얻기

```php
<?php
function small_numbers()
{
    return [0, 1, 2];
}
// Array destructuring will collect each member of the array individually
[$zero, $one, $two] = small_numbers();
var_dump($zero, $one, $two);

// Prior to 7.1.0, the only equivalent alternative is using list() construct
list($zero, $one, $two) = small_numbers();
```

- `[$zero, $one, $two] = ...` 형태의 짧은 구조분해는 7.1.0+. 5.6/7.0에서는 `list()` 만 사용 가능

- 참조를 반환하려면 함수 선언과 반환값을 변수에 대입할 때 모두 참조 연산자 `&` 를 씀

#### 예제 #3 함수에서 참조 반환

```php
<?php
function &returns_reference()
{
    return $someref;
}

$newref =& returns_reference();
```

- 자세한 내용은 "참조 반환" 절 참고

### 반환형 선언 (7.0+)

> 출처: https://www.php.net/manual/en/migration70.new-features.php

- 7.0에서 반환형 선언이 추가됨. 5.6에는 없음
- 인자 타입 선언과 마찬가지로 반환될 값의 타입을 지정함. 인자 타입 선언에서 쓸 수 있는 타입과 같은 타입을 쓸 수 있음
- 문법: 매개변수 목록 뒤에 `: 타입`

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

```
Array
(
    [0] => 6
    [1] => 15
    [2] => 24
)
```

#### 예제 #5 기본 반환형 선언

```php
<?php
function sum($a, $b): float {
    return $a + $b;
}

// Note that a float will be returned.
var_dump(sum(1, 2));
?>
```

```
float(3)
```

#### 예제 #6 객체 반환

```php
<?php
class C {}

function getC(): C {
    return new C;
}

var_dump(getC());
?>
```

```
object(C)#1 (0) {
}
```

- coercive 모드에서는 반환값도 선언된 스칼라 타입으로 강제 변환됨(위 `float(3)`). strict 모드에서는 `TypeError` (strict_types 절 예제 #12)
- 7.0에는 nullable 반환형(`?string`, 7.1+)과 `void`(7.1+)가 없음 → 7.0에서 반환형을 선언하면 null을 반환할 수 없음
- 7.1.0+: 반환형을 선언한 함수에서 인자 없는 `return;` 은 `E_COMPILE_ERROR`

## 가변 함수

> 원문: https://www.php.net/manual/en/functions.variable-functions.php

- 변수 이름 뒤에 괄호를 붙이면 PHP는 변수 값과 같은 이름의 함수를 찾아 실행하려고 함
- 콜백, 함수 테이블 등을 구현할 때 쓸 수 있음
- `echo`, `print`, `unset()`, `isset()`, `empty()`, `include`, `require` 등 언어 구문에는 동작하지 않음. 래퍼 함수를 만들어 사용해야 함

#### 예제 #1 가변 함수 예제

```php
<?php
function foo() {
    echo "In foo()\n";
}

function bar($arg = '')
{
    echo "In bar(); argument was '$arg'.\n";
}

// This is a wrapper function around echo
function echoit($string)
{
    echo $string;
}

$func = 'foo';
$func();        // This calls foo()

$func = 'bar';
$func('test');  // This calls bar()

$func = 'echoit';
$func('test');  // This calls echoit()
```

- 객체 메서드도 가변 함수 문법으로 호출할 수 있음

#### 예제 #2 가변 메서드 예제

```php
<?php
class Foo
{
    function Variable()
    {
        $name = 'Bar';
        $this->$name(); // This calls the Bar() method
    }

    function Bar()
    {
        echo "This is Bar";
    }
}

$foo = new Foo();
$funcname = "Variable";
$foo->$funcname();  // This calls $foo->Variable()
```

- 정적 메서드를 호출할 때 함수 호출이 정적 프로퍼티 연산자보다 강하게 묶임

#### 예제 #3 정적 프로퍼티와 가변 메서드

```php
<?php
class Foo
{
    static $variable = 'static property';
    static function Variable()
    {
        echo "Method Variable called\n";
    }
}

echo Foo::$variable ."\n"; // This prints 'static property'. It does need a $variable in this scope.
$variable = "Variable";
Foo::$variable();  // This calls $foo->Variable() reading $variable in this scope.
```

```
static property
Method Variable called
```

#### 예제 #4 복합 callable

```php
<?php
class Foo
{
    static function bar()
    {
        echo "bar\n";
    }
    function baz()
    {
        echo "baz\n";
    }
}

$func = array("Foo", "bar");
$func(); // prints "bar"
$func = array(new Foo, "baz");
$func(); // prints "baz"
$func = "Foo::bar";
$func(); // prints "bar"
```

- 5.6 / 7.0 차이
  - 배열 callable을 `$func()` 로 직접 호출하는 것은 5.4+
  - `"Foo::bar"` 문자열을 `$func()` 로 직접 호출하는 것은 7.0+. 5.6에서는 `call_user_func("Foo::bar")` 를 써야 함
- 간접 접근 평가 순서 변경 (7.0, migration70.incompatible): `$foo->$bar['baz']()` 는
  - 5.6: `$foo->{$bar['baz']}()`
  - 7.0: `($foo->$bar)['baz']()`
  - `Foo::$bar['baz']()` 도 5.6 `Foo::{$bar['baz']}()` → 7.0 `(Foo::$bar)['baz']()`
  - 양쪽 호환이 필요하면 중괄호로 의도를 명시
- 관련: `is_callable()`, `call_user_func()`, `function_exists()`, 가변 변수

## 내장 함수

> 원문: https://www.php.net/manual/en/functions.internal.php

- PHP에는 많은 함수와 구문이 기본으로 포함됨
- 특정 확장을 컴파일해야 쓸 수 있는 함수도 있음. 없으면 "undefined function" fatal error
  - 예: `imagecreatetruecolor()` 는 GD 지원, `mysqli_connect()` 는 MySQLi 지원 필요
- 문자열 함수, 변수 함수 등 모든 PHP 버전에 포함된 핵심 함수도 많음
- `phpinfo()` 또는 `get_loaded_extensions()` 로 로드된 확장 확인 가능
- 함수 원형 읽는 법은 매뉴얼의 "함수 정의 읽는 법" 절 참고
- 함수가 무엇을 반환하는지, 전달한 값을 직접 수정하는지 아는 것이 중요함
  - `str_replace()` 는 수정된 문자열을 반환함
  - `usort()` 는 전달된 변수 자체를 수정함
- 각 함수 페이지에는 매개변수, 동작 변경, 성공/실패 반환값, 사용 가능 버전 정보가 있음
- 함수가 기대하지 않는 매개변수(예: string 자리에 array)를 넘기면 반환값은 정의되지 않음
  - 5.6/7.0에서는 보통 경고와 함께 null을 반환하지만 관례일 뿐 의존하면 안 됨
  - 8.0.0부터는 `TypeError` 예외를 던지도록 되어 있음
- coercive 모드에서 내장 함수의 스칼라 타입은 기본적으로 null을 허용함(예: `strlen(null)` → `int(0)`). 8.1.0부터 deprecation 경고. strict 모드에서는 `TypeError`

## 익명 함수

> 원문: https://www.php.net/manual/en/functions.anonymous.php

- 클로저라고도 함. 이름 없이 함수를 만들 수 있음 (5.3+)
- 주로 `callable` 매개변수의 값으로 유용하지만 다른 용도도 많음
- `Closure` 클래스로 구현됨

#### 예제 #1 익명 함수 예제

```php
<?php
echo preg_replace_callback('~-([a-z])~', function ($match) {
    return strtoupper($match[1]);
}, 'hello-world');
// outputs helloWorld
```

- 클로저를 변수 값으로 쓸 수 있음. PHP는 이런 표현식을 `Closure` 내부 클래스의 인스턴스로 자동 변환함
- 변수에 클로저를 대입하는 문법은 일반 대입과 같으며 끝에 세미콜론이 필요함

#### 예제 #2 익명 함수 변수 대입

```php
<?php
$greet = function($name) {
    printf("Hello %s\r\n", $name);
};

$greet('World');
$greet('PHP');
```

### 부모 스코프 변수 상속 (`use`)

- 클로저는 부모 스코프의 변수를 상속할 수 있음. 해당 변수는 `use` 언어 구문으로 전달해야 함
- 7.1부터 superglobal, `$this`, 매개변수와 같은 이름의 변수는 `use` 할 수 없음(5.6/7.0에서는 허용되었음)
- 반환형 선언은 `use` 절 뒤에 둠 (반환형은 7.0+)

#### 예제 #3 부모 스코프에서 변수 상속

```php
<?php
// A variable defined in the parent scope
$message = 'hello';

// $message is not inherited and is undefined due to the
// lack of a "use" clause
$example = function () {
    var_dump($message);
};
$example();

// $message is inherited from the parent scope due to the
// "use" clause
$example = function () use ($message) {
    var_dump($message);
};
$example();

// Inherited variable's value is from when the function
// is defined, not when called
$message = 'world';
$example();

// Reset $message
$message = 'hello';

// Inheriting by reference: a change made in the parent scope
// after the closure is defined is visible inside it
$example = function () use (&$message) {
    var_dump($message);
};
$example();

$message = 'world';
$example();

// Closures can also accept regular arguments
$example = function ($arg) use ($message) {
    var_dump($arg . ' ' . $message);
};
$example("hello");

// Closures can return values like any other function; the
// return type declaration comes after the use clause
$example = function () use ($message): array {
    return ["hello", $message];
};
var_dump($example());
```

```
Warning: Undefined variable $message in script on line 8
NULL
string(5) "hello"
string(5) "hello"
string(5) "hello"
string(5) "world"
string(11) "hello world"
array(2) {
  [0]=>
  string(5) "hello"
  [1]=>
  string(5) "world"
}
```

- 출력의 경고 문구는 8.x 형식. 5.6/7.0에서는 `Notice: Undefined variable: message`
- 값으로 상속한 변수는 클로저 정의 시점의 값임. 호출 시점이 아님
- `use (&$var)` 로 참조 상속하면 클로저 정의 후 부모 스코프의 변경이 클로저 안에서 보임
- `use` 목록의 trailing comma는 8.0.0+

### 클로저 스코프와 전역 변수의 차이

- 부모 스코프에서 변수를 상속하는 것은 전역 변수를 쓰는 것과 다름
- 전역 변수는 어떤 함수가 실행 중이든 같은 전역 스코프에 존재함
- 클로저의 부모 스코프는 클로저가 선언된 함수임(호출된 함수가 아닐 수 있음)

#### 예제 #4 클로저와 스코프

```php
<?php
// A basic shopping cart which contains a list of added products
// and the quantity of each product. Includes a method which
// calculates the total price of the items in the cart using a
// closure as a callback.
class Cart
{
    const PRICE_BUTTER  = 1.00;
    const PRICE_MILK    = 3.00;
    const PRICE_EGGS    = 6.95;

    protected $products = array();

    public function add($product, $quantity)
    {
        $this->products[$product] = ($this->products[$product] ?? 0) + $quantity;
    }

    public function getTotal($tax)
    {
        $total = 0.00;

        $callback =
            function ($quantity, $product) use ($tax, &$total)
            {
                $pricePerItem = constant(__CLASS__ . "::PRICE_" .
                    strtoupper($product));
                $total += ($pricePerItem * $quantity) * ($tax + 1.0);
            };

        array_walk($this->products, $callback);
        return round($total, 2);
    }
}

$my_cart = new Cart;

// Add some items to the cart
$my_cart->add('butter', 1);
$my_cart->add('milk', 3);
$my_cart->add('eggs', 6);

// Print the total with a 5% sales tax.
print $my_cart->getTotal(0.05) . "\n";
// The result is 54.29
```

- `add()` 의 `??` 는 7.0+. 5.6에서는 `isset($this->products[$product]) ? ... : 0` 으로 바꿔야 함

### `$this` 자동 바인딩 (5.4+)

#### 예제 #5 `$this` 자동 바인딩

```php
<?php
class Test
{
    public function testing()
    {
        return function() {
            var_dump($this);
        };
    }
}

$object = new Test;
$function = $object->testing();
$function();
```

```
object(Test)#1 (0) {
}
```

- 클래스 컨텍스트에서 선언하면 현재 클래스가 자동으로 바인딩되어 함수 스코프에서 `$this` 를 쓸 수 있음
- 5.3에서는 클로저 안에서 `$this` 를 쓸 수 없었고 5.4.0부터 자동 바인딩됨
- 자동 바인딩을 원하지 않으면 정적 익명 함수 사용

### 정적 익명 함수 (5.4+)

- 익명 함수를 `static` 으로 선언하면 현재 클래스가 자동 바인딩되지 않음. 런타임에 객체를 바인딩할 수도 없음

#### 예제 #6 정적 익명 함수에서 `$this` 사용 시도

```php
<?php
class Foo
{
    function __construct()
    {
        $func = static function() {
            var_dump($this);
        };
        $func();
    }
};
new Foo();
```

```
Fatal error: Uncaught Error: Using $this when not in object context in script:7
```

- 위 출력은 8.x 기준 형식임. 버전에 따라 메시지 형식은 다르지만 정적 클로저 안에서 `$this` 를 쓸 수 없다는 점은 같음

#### 예제 #7 정적 익명 함수에 객체 바인딩 시도

```php
<?php
$func = static function() {
    // function body
};
$func = $func->bindTo(new stdClass);
$func();
```

- 정적 클로저에 인스턴스를 바인딩하려 하면 경고(`Cannot bind an instance to a static closure`)가 나고 `bindTo()` 는 null을 반환함 → 이후 호출 실패

### Changelog

| 버전 | 설명 |
| --- | --- |
| 8.5.0 | 상수 표현식에서 클로저 사용 가능 |
| 8.3.0 | 매직 메서드로 만든 클로저가 named parameter를 받을 수 있음 |
| 7.1.0 | 익명 함수가 superglobal, `$this`, 매개변수와 같은 이름의 변수를 close over할 수 없음 |

- 클로저 안에서도 `func_num_args()`, `func_get_arg()`, `func_get_args()` 사용 가능

## Closure::bind / bindTo / call

> 원문: https://www.php.net/manual/en/closure.bind.php
> 원문: https://www.php.net/manual/en/closure.bindto.php
> 원문: https://www.php.net/manual/en/closure.call.php

### Closure::bindTo (5.4+)

```
public function Closure::bindTo(?object $newThis, object|string|null $newScope = "static"): ?Closure
```

- 같은 본문과 바인딩된 변수를 갖지만, 다른 바인딩 객체와 새 클래스 스코프를 가질 수 있는 새 익명 함수를 만들어 반환함
- "바인딩 객체" 는 함수 본문에서 `$this` 의 값을 결정함
- "클래스 스코프" 는 익명 함수가 접근할 수 있는 private, protected 멤버를 결정함. 익명 함수가 `newScope` 클래스의 메서드인 것처럼 보이는 멤버가 같아짐
- 정적 클로저는 바인딩 객체를 가질 수 없지만(`newThis` 는 null이어야 함) 이 메서드로 클래스 스코프는 바꿀 수 있음
- 비정적 클로저는 바인딩 인스턴스가 있으면 스코프도 있고 그 반대도 성립하도록 보장됨
  - 스코프는 있지만 인스턴스가 null인 비정적 클로저는 정적 클로저가 됨
  - 스코프가 없는 비정적 클로저에 non-null 인스턴스를 주면 지정되지 않은 클래스로 스코프가 잡힘
- 익명 함수를 단순 복제만 하려면 `clone` 사용

매개변수

- `newThis`: 바인딩할 객체. null이면 바인딩 해제
- `newScope`: 연결할 클래스 스코프, 또는 현재 스코프를 유지하는 `'static'`. 객체를 주면 그 객체의 타입을 사용함. 바인딩된 객체의 protected, private 메서드 가시성을 결정함. 내부 클래스(또는 그 객체)는 넘길 수 없음

반환값

- 새로 만든 `Closure` 객체, 실패 시 null

#### 예제 #1 Closure::bindTo() 예제

```php
<?php

class A
{
    private $val;

    public function __construct($val)
    {
        $this->val = $val;
    }

    public function getClosure()
    {
        // Returns closure bound to this object and scope
        return function() {
            return $this->val;
        };
    }
}

$ob1 = new A(1);
$ob2 = new A(2);

$cl = $ob1->getClosure();
echo $cl(), "\n";

$cl = $cl->bindTo($ob2);
echo $cl(), "\n";

?>
```

```
1
2
```

### Closure::bind (5.4+)

```
public static function Closure::bind(Closure $closure, ?object $newThis, object|string|null $newScope = "static"): ?Closure
```

- `Closure::bindTo()` 의 정적 버전. 지정한 바인딩 객체와 클래스 스코프로 클로저를 복제함
- `closure` 매개변수: 바인딩할 익명 함수. 나머지 매개변수와 반환값은 `bindTo()` 와 같음

#### 예제 #1 Closure::bind() 예제

```php
<?php
class A {
    private static $sfoo = 1;
    private $ifoo = 2;
}
$cl1 = static function() {
    return A::$sfoo;
};
$cl2 = function() {
    return $this->ifoo;
};

$bcl1 = Closure::bind($cl1, null, 'A');
$bcl2 = Closure::bind($cl2, new A(), 'A');
echo $bcl1(), "\n";
echo $bcl2(), "\n";
?>
```

```
1
2
```

### Closure::call (7.0+)

```
public function Closure::call(object $newThis, mixed ...$args): mixed
```

- 7.0에서 추가됨. 5.6에는 없음
- 클로저를 `newThis` 에 일시적으로 바인딩하고 주어진 매개변수로 호출함
- `newThis`: 호출 동안 클로저를 바인딩할 객체
- `args`: 클로저에 전달할 0개 이상의 매개변수
- 반환값: 클로저의 반환값

#### 예제 #1 Closure::call() 예제

```php
<?php
class Value {
    protected $value;

    public function __construct($value) {
        $this->value = $value;
    }

    public function getValue() {
        return $this->value;
    }
}

$three = new Value(3);
$four = new Value(4);

$closure = function ($delta) { var_dump($this->getValue() + $delta); };
$closure->call($three, 4);
$closure->call($four, 4);
?>
```

```
int(7)
int(8)
```

#### 5.6 방식과 7.0 방식 비교

> 출처: https://www.php.net/manual/en/migration70.new-features.php

- `Closure::call()` 은 객체 스코프를 클로저에 일시적으로 바인딩해 호출하는, 더 빠르고 짧은 방법임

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

```
1
1
```

## 화살표 함수

> 원문: https://www.php.net/manual/en/functions.arrow.php

- `fn (argument_list) => expr` 형태의 화살표 함수는 7.4+ 전용. 5.6/7.0에서는 `function () use (...) { return ...; }` 형태의 익명 함수로 써야 함

## First class callable 문법

> 원문: https://www.php.net/manual/en/functions.first_class_callable_syntax.php

- `strlen(...)` 형태로 callable에서 `Closure` 를 만드는 문법은 8.1+ 전용. 5.6/7.0에서는 문자열·배열 callable 또는 익명 함수를 사용함

## 참조 (References Explained)

> 원문: https://www.php.net/manual/en/language.references.php

하위 항목

- 참조란 무엇인가
- 참조가 하는 일
- 참조가 아닌 것
- 참조에 의한 전달
- 참조 반환
- 참조 해제
- 참조 찾아내기

## 참조란 무엇인가

> 원문: https://www.php.net/manual/en/language.references.whatare.php

- PHP의 참조는 같은 변수 내용에 서로 다른 이름으로 접근하는 수단임
- C 포인터와 다름
  - 포인터 산술을 할 수 없음
  - 실제 메모리 주소가 아님
  - 자세한 내용은 "참조가 아닌 것" 참고
- 참조는 심볼 테이블 별칭(alias)임
- PHP에서 변수 이름과 변수 내용은 서로 다르므로 같은 내용이 여러 이름을 가질 수 있음
- 가장 가까운 비유는 Unix 파일 이름과 파일
  - 변수 이름은 디렉터리 엔트리, 변수 내용은 파일 자체
  - 참조는 Unix 파일 시스템의 하드링크에 비유할 수 있음

## 참조가 하는 일

> 원문: https://www.php.net/manual/en/language.references.whatdo.php

- 참조로 하는 기본 연산은 세 가지: 참조에 의한 대입, 참조에 의한 전달, 참조에 의한 반환

### 참조에 의한 대입

- 두 변수가 같은 내용을 가리키게 함

```php
<?php
$a =& $b;
```

- `$a` 와 `$b` 가 같은 내용을 가리킴
- 참고: `$a` 와 `$b` 는 완전히 동등함. `$a` 가 `$b` 를 가리키거나 그 반대가 아니라 둘이 같은 곳을 가리킴
- 참고: 정의되지 않은 변수를 참조로 대입·전달·반환하면 그 변수가 생성됨

#### 예제 #1 정의되지 않은 변수와 참조

```php
<?php

function foo(&$var) {}

foo($a); // $a is "created" and assigned to null

$b = array();
foo($b['b']);
var_dump(array_key_exists('b', $b)); // bool(true)

$c = new stdClass();
foo($c->d);
var_dump(property_exists($c, 'd')); // bool(true)
```

- 참조를 반환하는 함수에도 같은 문법 사용

```php
<?php
$foo =& find_var($bar);
```

- 참조를 반환하지 않는 함수나 `new` 연산자 결과에 같은 문법을 쓰면 오류
  - `$o =& new C;` 는 5.6에서 `E_DEPRECATED`, 7.0에서 parse error
- 객체는 포인터처럼 전달되지만 참조와는 다름 ("객체와 참조" 절 참고)

### 함수 안에서 global 변수에 참조 대입

- 경고: 함수 안에서 `global` 로 선언한 변수에 참조를 대입하면 그 참조는 함수 안에서만 보임. `$GLOBALS` 배열을 쓰면 피할 수 있음

#### 예제 #2 함수 안에서 전역 변수 참조

```php
<?php
$var1 = "Example variable";
$var2 = "";

function global_references($use_globals)
{
    global $var1, $var2;

    if (!$use_globals) {
        $var2 =& $var1; // visible only inside the function
    } else {
        $GLOBALS["var2"] =& $var1; // visible also in global context
    }
}

global_references(false);
echo "var2 is set to '$var2'\n"; // var2 is set to ''

global_references(true);
echo "var2 is set to '$var2'\n"; // var2 is set to 'Example variable'
```

- `global $var;` 는 `$var =& $GLOBALS['var'];` 의 단축형으로 생각하면 됨 → `$var` 에 다른 참조를 대입하면 지역 변수의 참조만 바뀜

### foreach와 참조

- `foreach` 문에서 참조가 걸린 변수에 값을 대입하면 참조 대상도 바뀜

#### 예제 #3 참조와 foreach 문

```php
<?php
$ref = 0;
$row =& $ref;

foreach (array(1, 2, 3) as $row) {
    // Do something
}

echo $ref; // 3 - last element of the iterated array
```

### array()와 참조

- 엄밀히 참조 대입은 아니지만 `array()` 언어 구문으로 만든 표현식에서 추가할 원소 앞에 `&` 를 붙이면 참조처럼 동작함

```php
<?php
$a = 1;
$b = array(2, 3);

$arr = array(&$a, &$b[0], &$b[1]);
$arr[0]++;
$arr[1]++;
$arr[2]++;
/* $a == 2, $b == array(3, 4); */
var_dump($a);
var_dump($b);
```

- 배열 안의 참조는 위험할 수 있음
  - 오른쪽에 참조가 있는 일반 대입(참조 대입 아님)은 왼쪽을 참조로 만들지 않음
  - 하지만 배열 안의 참조는 일반 대입에서도 보존됨. 배열을 값으로 넘기는 함수 호출에도 적용됨

```php
<?php

/* Assignment of scalar variables */
$a = 1;
$b =& $a;
$c = $b;
$c = 7; // $c is not a reference; no change to $a or $b
print "a = {$a}; b = {$b}; c = {$c}\n\n";

/* Assignment of array variables */
$arr = array(1);
$a =& $arr[0]; // $a and $arr[0] are in the same reference set
$arr2 = $arr; // Not an assignment-by-reference!
$arr2[0]++;
/* $a == 2, $arr == array(2) */
/* The contents of $arr are changed even though it's not a reference! */
print "a = {$a}\n";
var_dump($arr);
var_dump($arr2);
```

- 즉, 배열의 참조 동작은 원소 단위로 정의됨. 개별 원소의 참조 상태는 배열 컨테이너의 참조 상태와 분리되어 있음

### 참조에 의한 전달

- 함수 안에 지역 변수를 만들고 호출 스코프의 변수와 같은 내용을 참조하게 함

```php
<?php
function foo(&$var)
{
    $var++;
}

$a = 5;
foo($a);
print $a;
```

- `$a` 는 6이 됨. `foo` 안의 `$var` 가 `$a` 와 같은 내용을 참조하기 때문
- 자세한 내용은 "참조에 의한 전달" 절 참고

### 참조에 의한 반환

- 세 번째 기능은 참조 반환. "참조 반환" 절 참고

### 5.6 / 7.0 차이: 참조 대입으로 자동 생성되는 원소의 순서

> 출처: https://www.php.net/manual/en/migration70.incompatible.php

- 참조 대입에서 참조하면서 자동 생성된 배열 원소의 순서가 바뀜

```php
<?php
$array = [];
$array["a"] =& $array["b"];
$array["b"] = 1;
var_dump($array);
?>
```

PHP 5 출력

```
array(2) {
  ["b"]=>
  &int(1)
  ["a"]=>
  &int(1)
}
```

PHP 7 출력

```
array(2) {
  ["a"]=>
  &int(1)
  ["b"]=>
  &int(1)
}
```

## 참조가 아닌 것

> 원문: https://www.php.net/manual/en/language.references.arent.php

- 앞서 말했듯 참조는 포인터가 아님. 따라서 아래 코드는 기대대로 동작하지 않음

```php
<?php
function foo(&$var)
{
    $var =& $GLOBALS["baz"];
}

foo($bar);
```

- `foo` 의 `$var` 는 호출자의 `$bar` 와 바인딩되지만 이후 `$GLOBALS["baz"]` 와 다시 바인딩됨
- 참조 메커니즘으로는 호출 스코프의 `$bar` 를 다른 것에 바인딩할 수 없음
  - `$bar` 는 `foo` 안에서 사용할 수 없음
  - `$var` 로 표현되지만 `$var` 는 변수 내용만 가질 뿐, 호출 쪽 심볼 테이블의 이름-값 바인딩은 갖지 않음
- 함수가 선택한 변수를 참조하게 하려면 참조 반환을 사용함

## 참조에 의한 전달

> 원문: https://www.php.net/manual/en/language.references.pass.php

- 변수를 참조로 함수에 전달하면 함수가 그 변수를 수정할 수 있음

```php
<?php
function foo(&$var)
{
    $var++;
}

$a = 5;
foo($a);
print $a; // $a is 6 here
```

- 참고: 함수 호출에는 참조 기호를 쓰지 않음. 함수 정의에만 씀. 함수 정의만으로 인자가 올바르게 참조로 전달됨
  - 호출 시점 참조 전달(`foo(&$a);`)은 5.3.0에서 deprecated, 5.4.0에서 제거됨. 5.6/7.0에서는 fatal error

### 참조로 전달할 수 있는 것

- 변수. 예: `foo($a)`
- 함수가 반환한 참조

```php
<?php

function foo(&$var)
{
    $var++;
    print $var;
}

function &bar()
{
    $a = 5;
    return $a;
}

foo(bar());
```

### 참조로 전달하면 안 되는 것

- 그 밖의 표현식은 결과가 정의되지 않으므로 참조로 전달하면 안 됨. 아래는 모두 잘못된 예

```php
<?php

function foo(&$var)
{
    $var++;
}

function bar() // Note the missing &
{
    $a = 5;
    return $a;
}

foo(bar()); // Produces a notice

foo($a = 5); // Expression, not variable
foo(5); // Produces fatal error

class Foobar {}

foo(new Foobar()) // Produces a notice as of PHP 7.0.7
                  // Notice: Only variables should be passed by reference
```

- 5.6 / 7.0 차이 (migration70.incompatible)
  - `Only variables should be passed by reference` 는 5.6에서 `E_STRICT`, 7.0에서 `E_NOTICE` 로 재분류됨
  - 5.6에서는 인자를 불필요한 괄호로 감싸면(`squareArray((getArray()))`) 이 경고를 피할 수 있었지만 7.0부터는 괄호와 무관하게 항상 발생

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

```
Notice: Only variables should be passed by reference in /tmp/test.php on line 13
```

## 참조 반환

> 원문: https://www.php.net/manual/en/language.references.return.php

- 함수를 이용해 참조가 바인딩될 변수를 찾고 싶을 때 유용함
- 성능 향상 목적으로 참조 반환을 쓰지 말 것. 엔진이 알아서 최적화함. 타당한 기술적 이유가 있을 때만 사용

```php
<?php

class Foo
{
    public $value = 42;

    public function &getValue()
    {
        return $this->value;
    }
}

$obj = new Foo();
$myValue = &$obj->getValue(); // $myValue is a reference to $obj->value, which is 42
$obj->value = 2;
echo $myValue;                // Prints the new value of $obj->value, i.e. 2
```

- 이 예제에서는 참조 문법을 쓰지 않았을 때처럼 복사본이 아니라 `getValue` 가 반환한 객체 프로퍼티 자체가 설정됨
- 참고: 매개변수 전달과 달리 두 곳 모두에 `&` 를 써야 함
  - 함수 선언: 복사가 아니라 참조로 반환함을 표시
  - `$myValue` 대입: 일반 대입이 아니라 참조 바인딩을 해야 함을 표시
- 참고: `return ($this->value);` 처럼 쓰면 참조 반환이 동작하지 않음. 변수가 아니라 표현식 결과를 참조로 반환하려는 것이기 때문. 함수에서 참조로 반환할 수 있는 것은 변수뿐임
  - 같은 이유로 삼항 연산자, `??` 결과도 참조로 반환할 수 없음(비교 연산자 절 참고)

### 반환된 참조 사용

- 반환된 참조를 쓰려면 참조 대입을 해야 함

```php
<?php

function &collector()
{
    static $collection = array();
    return $collection;
}

$collection = &collector();
// Now the $collection is a referenced variable that references the static array inside the function

$collection[] = 'foo';

print_r(collector());
```

```
Array
(
    [0] => foo
)
```

- 참고: `$collection = collector();` 처럼 `&` 없이 대입하면 `$collection` 은 반환된 참조가 아니라 값의 복사본을 받음

### 반환된 참조를 다른 함수에 전달

```php
<?php

function &collector()
{
    static $collection = array();
    return $collection;
}

array_push(collector(), 'foo');
```

- 참고: `array_push(&collector(), 'foo');` 는 동작하지 않고 fatal error

## 참조 해제

> 원문: https://www.php.net/manual/en/language.references.unset.php

- 참조를 `unset` 하면 변수 이름과 변수 내용 사이의 바인딩만 끊김. 변수 내용이 파괴되는 것은 아님

```php
<?php

$a = 1;
$b =& $a;
unset($a);
var_dump($a);
var_dump($b);
```

- `$b` 는 해제되지 않고 `$a` 만 해제됨
- Unix의 `unlink` 호출에 비유할 수 있음

## 참조 찾아내기

> 원문: https://www.php.net/manual/en/language.references.spot.php

- PHP의 많은 문법 구문은 참조 메커니즘으로 구현되어 있음. 따라서 참조 바인딩에 관한 모든 내용이 이 구문들에도 적용됨
- 참조 전달, 참조 반환 같은 구문은 앞에서 다룸. 그 밖에 참조를 사용하는 구문은 아래와 같음

### global 참조

- `global $var` 로 변수를 선언하면 실제로는 전역 변수에 대한 참조를 만드는 것임. 즉 아래와 같음

```php
<?php
$var =& $GLOBALS["var"];
```

- 따라서 `$var` 를 `unset` 해도 전역 변수는 해제되지 않음
