# PHP 변수와 상수

- 기준 버전: PHP 5.6 / 7.0
- 현재 매뉴얼은 8.x 기준이므로 5.6/7.0에 없는 기능은 "7.1+", "8.x" 처럼 표시만 함
- 5.6과 7.0의 동작 차이는 각 위치에 `5.6: ... / 7.0: ...` 형태로 표기

## 변수

> 원문: https://www.php.net/manual/en/language.variables.php

- 하위 페이지: Basics, Predefined Variables, Variable scope, Variable variables, Variables From External Sources

## 변수 기초

> 원문: https://www.php.net/manual/en/language.variables.basics.php

- 변수는 달러 기호(`$`) 뒤에 변수 이름을 붙여 표현
- 변수 이름은 대소문자를 구분함
- 유효한 변수 이름
  - 문자(A-Z, a-z, 128~255 바이트) 또는 밑줄로 시작
  - 이후 문자, 숫자, 밑줄을 임의 개수
  - 정규 표현식: `^[a-zA-Z_\x80-\xff][a-zA-Z0-9_\x80-\xff]*$`
- 참고: 변수 이름은 문자가 아니라 바이트로 비교됨
  - 128~255 바이트의 인코딩을 해석하거나 검증하지 않음
  - 바이트가 완전히 같을 때만 같은 변수
  - UTF-8 이름은 동작함 → UTF-8 멀티바이트 시퀀스의 모든 바이트가 허용 범위에 들어가기 때문
  - Shift-JIS, UTF-16처럼 멀티바이트 시퀀스 안에 128 미만 바이트를 쓰는 인코딩은 동작하지 않음
  - 화면상 같아 보이는 두 이름이 다를 수 있음
    - 예: U+00E4로 인코딩한 `ä`와 `a` + 결합 분음 부호 U+0308은 다른 변수
    - 끝에 U+00A0 NO-BREAK SPACE가 붙은 이름과 아닌 이름도 다른 변수
- 참고: `$this`는 할당할 수 없는 특별한 변수
  - 7.1.0 이전(5.6/7.0)에는 가변 변수 등을 통한 간접 할당이 가능했음

```php
<?php
$var = 'Bob';
$Var = 'Joe';
echo "$var, $Var";      // outputs "Bob, Joe"

$_4site = 'not yet';    // valid; starts with an underscore
$täyte = 'mansikka';    // valid; 'ä' is (Extended) ASCII 228.
```

```php
<?php
$4site = 'not yet';     // invalid; starts with a number
```

- PHP는 어떤 바이트 시퀀스든 변수 이름으로 받아들임
  - 위 규칙을 따르지 않는 이름은 런타임에 동적으로만 접근 가능 → 가변 변수 참고

```php
<?php
${'invalid-name'} = 'bar';
$name = 'invalid-name';
echo ${'invalid-name'}, " ", $$name;
```

```text
bar bar
```

### 값 할당과 참조 할당

- 기본적으로 변수는 항상 값으로 할당됨
  - 식을 변수에 할당하면 원래 식의 값 전체가 대상 변수로 복사됨
  - 한 변수를 다른 변수에 할당한 뒤 하나를 바꿔도 다른 하나에는 영향 없음
- 참조 할당
  - 새 변수가 원래 변수를 참조함(별칭이 됨, 가리킴)
  - 새 변수를 바꾸면 원래 변수도 바뀌고 반대도 마찬가지
  - 할당되는 변수(원본 변수) 앞에 `&`를 붙임

```php
<?php
$foo = 'Bob';              // Assign the value 'Bob' to $foo
$bar = &$foo;              // Reference $foo via $bar.
$bar = "My name is $bar";  // Alter $bar...
echo $bar . PHP_EOL;
echo $foo . PHP_EOL;       // $foo is altered too.
```

- 변수만 참조로 할당할 수 있음

```php
<?php
$original = 25;
$ref1 = &$original;        // This is a valid assignment.
$ref2 = &(24 * 7);         // Invalid; references an unnamed expression.
```

```php
<?php
// Note the lack of & indicating a returned reference in the function declaration.
// i.e. the function does not return a reference, so the result cannot be assigned by reference
function test()
{
   $original = 25;
   return $original;
}

// Note: A notice is issued, but the non-reference value is assigned
$result1 = &test();        // Invalid because test() doesn't return a variable by reference.
var_dump($result1);

// This function is defined as returning a reference, but does not return a variable
function &test2()
{
    return 26;             // Invalid because the returned value isn't a variable reference.
}

// Note: The non-reference value is assigned
$result2 = &test2();
var_dump($result2);
```

### 초기화되지 않은 변수

- PHP에서 변수 선언은 필수가 아니지만 선언하는 것이 좋은 습관임
- 정의되지 않은 변수 접근
  - 8.0.0부터 `E_WARNING`
  - 이전(5.6/7.0)에는 `E_NOTICE`
- 정의되지 않은 변수의 기본값은 `null`
- `isset()`으로 변수가 초기화되었는지 확인 가능

```php
<?php
// Unset AND unreferenced (no use context) variable.
var_dump($unset_var);
```

```text
Warning: Undefined variable $unset_var in ...
NULL
```

- 5.6/7.0 출력은 `Notice: Undefined variable: unset_var in ...`
- 정의되지 않은 변수로부터 배열 자동 생성(autovivification) 허용
  - 정의되지 않은 변수에 원소를 추가하면 새 배열이 생성되며 경고 없음

```php
<?php
$unset_array[] = 'value'; // Does not generate a warning.
var_dump($unset_array);
```

- 경고: 같은 변수 이름을 쓰는 파일을 include할 때 초기화되지 않은 변수의 기본값에 의존하면 문제가 됨
- `unset()`으로 변수를 제거할 수 있음

## 미리 정의된 변수

> 원문: https://www.php.net/manual/en/language.variables.predefined.php

- PHP는 여러 미리 정의된 변수를 제공함
- 웹 서버(해당 시), 환경, 사용자 입력 변수를 담은 미리 정의된 배열도 제공
  - 모든 스코프에서 자동으로 사용 가능 → "슈퍼글로벌"이라 부름
  - 사용자 정의 슈퍼글로벌을 만드는 방법은 없음
- 참고: 슈퍼글로벌은 함수나 클래스 메서드 안에서 가변 변수로 쓸 수 없음
- `variables_order`에서 일부 변수가 설정되지 않으면 해당 미리 정의된 배열도 비어 있음

### 슈퍼글로벌 목록

> 원문: https://www.php.net/manual/en/language.variables.superglobals.php

- 스크립트 전체의 모든 스코프에서 사용 가능
- 함수나 메서드 안에서 `global $variable;`을 할 필요 없음

| 변수 | 내용 |
| --- | --- |
| `$GLOBALS` | 전역 스코프의 모든 변수 |
| `$_SERVER` | 서버·실행 환경 정보 |
| `$_GET` | HTTP GET 변수 |
| `$_POST` | HTTP POST 변수 |
| `$_FILES` | HTTP 파일 업로드 변수 |
| `$_COOKIE` | HTTP 쿠키 |
| `$_SESSION` | 세션 변수 |
| `$_REQUEST` | HTTP 요청 변수(GET, POST, COOKIE 병합) |
| `$_ENV` | 환경 변수 |

- 기본적으로 모든 슈퍼글로벌을 사용할 수 있지만 `variables_order` 지시자가 가용성에 영향을 줌
- 주의(7.0): `$HTTP_RAW_POST_DATA`가 제거됨 → `php://input` 스트림 사용 (migration70.incompatible)
  - 관련 ini 지시자 `always_populate_raw_post_data`도 제거
  - 5.6에서는 `always_populate_raw_post_data`를 `-1`로 두지 않으면 deprecation 경고가 나는 상태였음
  - 5.6.0부터 `php://input`은 여러 번 읽을 수 있음

## 변수 스코프

> 원문: https://www.php.net/manual/en/language.variables.scope.php

- 변수의 스코프는 변수가 정의된 문맥
- PHP에는 함수 스코프와 전역 스코프가 있음
- 함수 밖에서 정의한 변수는 전역 스코프에 한정됨
- 파일을 include하면 포함된 코드는 include가 일어난 줄의 변수 스코프를 상속함

```php
<?php
$a = 1;
include 'b.inc'; // Variable $a will be available within b.inc
```

- 이름 있는 함수나 익명 함수 안에서 만든 변수는 함수 본문 스코프에 한정됨
  - 화살표 함수(7.4+)는 부모 스코프의 변수를 바인딩함
- 함수 안에서 파일을 include하면 포함된 파일의 변수는 호출한 함수 안에서 정의한 것처럼 사용 가능

```php
<?php
$a = 1; // global scope

function test()
{
    var_dump($a); // Variable $a is undefined as it refers to a local version of $a
}

test();
```

- 위 예시는 정의되지 않은 변수 `E_WARNING`(8.0 이전 `E_NOTICE`)을 발생시킴
  - 함수 안의 `$a`는 지역 버전을 가리키며 이 스코프에서 값이 할당되지 않았기 때문
- C 언어와의 차이
  - C에서는 지역 정의로 덮어쓰지 않는 한 전역 변수가 함수 안에서 자동으로 보임
  - 이 때문에 실수로 전역 변수를 바꾸는 문제가 생길 수 있음
  - PHP에서는 함수 안에서 전역 변수를 쓰려면 `global`로 선언해야 함

### global 키워드

- 전역 스코프의 변수를 지역 스코프에 바인딩
- 변수 하나 또는 여러 개를 나열할 수 있음
- 같은 이름의 전역 변수를 참조하는 지역 변수가 생성됨
- 전역 변수가 없으면 전역 스코프에 생성되고 `null`이 할당됨

```php
<?php
$a = 1;
$b = 2;

function Sum()
{
    global $a, $b;

    $b = $a + $b;
}

Sum();
echo $b;
```

```text
3
```

- 함수 안에서 `$a`, `$b`를 global로 선언하면 모든 참조가 전역 버전을 가리킴
- 함수가 다룰 수 있는 전역 변수 개수에 제한은 없음
- 두 번째 방법: 특별한 `$GLOBALS` 배열 사용

```php
<?php
$a = 1;
$b = 2;

function Sum()
{
    $GLOBALS['b'] = $GLOBALS['a'] + $GLOBALS['b'];
}

Sum();
echo $b;
```

- `$GLOBALS`는 전역 변수 이름을 키로, 변수 내용을 값으로 하는 연관 배열
  - 슈퍼글로벌이므로 모든 스코프에 존재
  - 5.6/7.0에서는 `$GLOBALS` 자체에 쓰기·통째로 복사가 가능, 8.1부터 읽기 전용 복사로 제한됨

```php
<?php
function test_superglobal()
{
    echo $_POST['name'];
}
```

- 참고: 함수 밖에서 `global` 키워드를 써도 에러가 아님 → 함수 안에서 include되는 파일이라면 유용함

#### global과 가변 변수 (5.6 vs 7.0)

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 7.0부터 간접 변수·프로퍼티·메서드 접근이 엄격하게 왼쪽에서 오른쪽 순서로 평가됨
- 이 변경은 `global` 키워드에도 영향을 줌
  - 이전 동작이 필요하면 중괄호 문법으로 흉내 냄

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

- 7.0에서 `global`은 단순 변수(`$name`, `$$name`, `${expr}`)만 허용

### static 변수

- static 변수는 지역 함수 스코프에만 존재하지만, 실행이 스코프를 벗어나도 값을 잃지 않음

```php
<?php
function test()
{
    $a = 0;
    echo $a . PHP_EOL;
    $a++;
}

test();
test();
test();
```

- 위 함수는 호출할 때마다 `$a`를 0으로 설정하고 `0`을 출력하므로 쓸모가 없음
  - `$a++`도 함수가 끝나면 `$a`가 사라지므로 의미 없음
- `$a`를 static으로 선언하면 현재 카운트를 유지하는 함수가 됨

```php
<?php
function test()
{
    static $a = 0;
    echo $a . PHP_EOL;
    $a++;
}

test();
test();
test();
```

- `$a`는 첫 호출 때만 초기화되고, 이후 `test()`를 호출할 때마다 값을 출력하고 증가시킴
- static 변수는 재귀 함수를 다루는 한 방법이 됨

```php
<?php
function test()
{
    static $count = 0;

    $count++;
    echo $count . PHP_EOL;
    if ($count < 10) {
        test();
    }

    // Undo the increment, so $count is back to 0 once test() has finished
    // and a later call to test() counts from 1 again
    $count--;
}

test();
```

```text
1
2
3
4
5
6
7
8
9
10
```

- static 변수 초기화식
  - 8.3.0 이전(5.6/7.0): 상수 식만 가능
    - 5.6.0부터 상수 스칼라 식(`1+2` 등) 허용
  - 8.3.0부터 함수 호출 등 동적 식 허용

```php
<?php
function foo(){
    static $int = 0;          // correct
    static $int = 1+2;        // correct
    static $int = sqrt(121);  // correct as of PHP 8.3.0

    $int++;
    echo $int;
}
```

- 익명 함수 안의 static 변수는 그 함수 인스턴스 안에서만 유지됨
  - 호출마다 익명 함수를 다시 만들면 static 변수도 다시 초기화됨
- 상속된(오버라이드되지 않은) 메서드의 static 변수
  - 8.1.0부터 부모 메서드와 static 변수를 공유함
  - 이전(5.6/7.0)에는 클래스마다 별도

```php
<?php
class Foo {
    public static function counter() {
        static $counter = 0;
        $counter++;
        return $counter;
    }
}
class Bar extends Foo {}
var_dump(Foo::counter()); // int(1)
var_dump(Foo::counter()); // int(2)
var_dump(Bar::counter()); // int(3), prior to PHP 8.1.0 int(1)
var_dump(Bar::counter()); // int(4), prior to PHP 8.1.0 int(2)
```

### global, static 변수와 참조

- PHP는 `static`, `global` 수식어를 참조로 구현함
  - `global` 문으로 함수 스코프에 가져온 전역 변수는 실제로 전역 변수에 대한 참조를 만듦
  - 이 때문에 예상치 못한 동작이 생길 수 있음

```php
<?php
function test_global_ref() {
    global $obj;
    $new = new stdClass;
    $obj = &$new;
}

function test_global_noref() {
    global $obj;
    $new = new stdClass;
    $obj = $new;
}

test_global_ref();
var_dump($obj);
test_global_noref();
var_dump($obj);
```

```text
NULL
object(stdClass)#1 (0) {
}
```

- 해석: `$obj = &$new`는 지역 `$obj`의 참조 대상을 바꿀 뿐 전역 `$obj`에는 영향 없음
- `static` 문도 마찬가지 → 참조는 정적으로 저장되지 않음

```php
<?php
function &get_instance_ref() {
    static $obj;

    echo 'Static object: ';
    var_dump($obj);
    if (!isset($obj)) {
        $new = new stdClass;
        // Assign a reference to the static variable
        $obj = &$new;
    }
    if (!isset($obj->property)) {
        $obj->property = 1;
    } else {
        $obj->property++;
    }
    return $obj;
}

function &get_instance_noref() {
    static $obj;

    echo 'Static object: ';
    var_dump($obj);
    if (!isset($obj)) {
        $new = new stdClass;
        // Assign the object to the static variable
        $obj = $new;
    }
    if (!isset($obj->property)) {
        $obj->property = 1;
    } else {
        $obj->property++;
    }
    return $obj;
}

$obj1 = get_instance_ref();
$still_obj1 = get_instance_ref();
echo "\n";
$obj2 = get_instance_noref();
$still_obj2 = get_instance_noref();
```

```text
Static object: NULL
Static object: NULL

Static object: NULL
Static object: object(stdClass)#3 (1) {
  ["property"]=>
  int(1)
}
```

- static 변수에 참조를 할당하면 `&get_instance_ref()`를 두 번째 호출할 때 기억되지 않음

## 가변 변수

> 원문: https://www.php.net/manual/en/language.variables.variable.php

- 변수 이름을 동적으로 설정하고 사용할 수 있는 기능
- 일반 변수 설정

```php
<?php
$a = 'hello';
var_dump($a);
```

- 가변 변수는 변수의 값을 변수 이름으로 취급함
  - 위 예시에서는 달러 기호 두 개를 써서 `hello`를 변수 이름으로 쓸 수 있음

```php
<?php
$a = 'hello';
$$a = 'world';
var_dump($hello);
```

- 이 시점에 PHP 심볼 트리에는 `$a`("hello")와 `$hello`("world") 두 변수가 정의됨

```php
<?php
$a = 'hello';
$$a = 'world';
echo "$a {$$a}";
```

- 위 코드는 다음 코드와 똑같이 `hello world`를 출력함

```php
<?php
$a = 'hello';
$$a = 'world';
echo "$a $hello";
```

### 배열과 가변 변수의 모호성

- `$$a[1]`을 만나면 파서는 `$a[1]`을 변수 이름으로 쓸지, `$$a`를 변수로 쓰고 거기서 `[1]` 인덱스를 쓸지 알아야 함
- 해결 문법
  - 첫 번째 경우: `${$a[1]}`
  - 두 번째 경우: `${$a}[1]`
- 주의(5.6 vs 7.0): 중괄호 없이 썼을 때의 해석이 7.0에서 바뀜 (migration70.incompatible)

| 식 | PHP 5 해석 | PHP 7 해석 |
| --- | --- | --- |
| `$$foo['bar']['baz']` | `${$foo['bar']['baz']}` | `($$foo)['bar']['baz']` |
| `$foo->$bar['baz']` | `$foo->{$bar['baz']}` | `($foo->$bar)['baz']` |
| `$foo->$bar['baz']()` | `$foo->{$bar['baz']}()` | `($foo->$bar)['baz']()` |
| `Foo::$bar['baz']()` | `Foo::{$bar['baz']}()` | `(Foo::$bar)['baz']()` |

- 이전의 오른쪽→왼쪽 평가 순서에 의존하던 코드는 중괄호로 순서를 명시하도록 고쳐야 함(표의 가운데 열)
  - 이렇게 쓰면 7.x와 5.x 모두에서 같은 결과
- 레거시 이전 시 `$$`, `->$var[...]`, `::$var[...]` 패턴을 grep해서 확인할 것

### 가변 프로퍼티

- 클래스 프로퍼티도 가변 프로퍼티 이름으로 접근 가능
  - 가변 프로퍼티 이름은 호출이 일어나는 스코프에서 해석됨
  - 예: `$foo->$bar`면 지역 스코프에서 `$bar`를 찾아 그 값을 `$foo`의 프로퍼티 이름으로 사용
  - `$bar`가 배열 접근이어도 마찬가지
- 중괄호로 프로퍼티 이름을 명확히 구분할 수 있음
  - 배열을 담은 프로퍼티 안의 값에 접근할 때
  - 프로퍼티 이름이 여러 부분으로 이루어질 때
  - 프로퍼티 이름에 유효하지 않은 문자가 있을 때(`json_decode()`, SimpleXML 결과 등)

```php
<?php
class Foo {
    public $bar = 'I am bar.';
    public $arr = ['I am A.', 'I am B.', 'I am C.'];
    public $r   = 'I am r.';
}

$foo = new Foo();
$bar = 'bar';
$baz = ['foo', 'bar', 'baz', 'quux'];
echo $foo->$bar . "\n";
echo $foo->{$baz[1]} . "\n";

$start = 'b';
$end   = 'ar';
echo $foo->{$start . $end} . "\n";

$arr = 'arr';
echo $foo->{$arr[1]} . "\n";
echo $foo->{$arr}[1] . "\n";
```

```text
I am bar.
I am bar.
I am bar.
I am r.
I am B.
```

- 경고
  - 함수나 클래스 메서드 안에서는 PHP 슈퍼글로벌 배열에 가변 변수를 쓸 수 없음
  - `$this`도 동적으로 참조할 수 없는 특별한 변수

## 외부 소스에서 오는 변수

> 원문: https://www.php.net/manual/en/language.variables.external.php

### HTML 폼 (GET, POST)

- 폼이 PHP 스크립트에 제출되면 폼 정보가 자동으로 스크립트에서 사용 가능해짐

```html
<form action="foo.php" method="post">
    Name:  <input type="text" name="username" /><br />
    Email: <input type="text" name="email" /><br />
    <input type="submit" name="submit" value="Submit me!" />
</form>
```

- HTML 폼 데이터에 접근하는 방법은 두 가지뿐

```php
<?php
echo $_POST['username'];
echo $_REQUEST['username'];
```

- GET 폼도 비슷하며 GET 미리 정의된 변수를 사용
  - GET은 QUERY_STRING(URL의 `?` 뒤 정보)에도 적용됨
  - 예: `http://www.example.com/test.php?id=3`의 GET 데이터는 `$_GET['id']`로 접근
- 참고: 변수 이름의 점과 공백은 밑줄로 변환됨
  - 예: `<input name="a.b" />`는 `$_REQUEST["a_b"]`
- 참고: 5.4.0에서 `register_globals`와 magic quotes가 제거되었으므로 5.6/7.0에서는 폼 값이 전역 변수로 자동 등록되지 않음

### 배열 형태의 폼 변수

- PHP는 폼 변수 이름에 쓴 배열 표기도 해석함
  - 관련 변수를 묶거나, 다중 선택 입력의 값을 받을 때 사용

```php
<?php
if ($_POST) {
    echo '<pre>';
    echo htmlspecialchars(print_r($_POST, true));
    echo '</pre>';
}
?>
<form action="" method="post">
    Name:  <input type="text" name="personal[name]" /><br />
    Email: <input type="text" name="personal[email]" /><br />
    Beer: <br />
    <select multiple name="beer[]">
        <option value="warthog">Warthog</option>
        <option value="guinness">Guinness</option>
        <option value="stuttgarter">Stuttgarter Schwabenbräu</option>
    </select><br />
    <input type="submit" value="submit me!" />
</form>
```

- 참고: 외부 변수 이름이 유효한 배열 문법으로 시작하면 뒤의 문자는 조용히 무시됨
  - 예: `<input name="foo[bar]baz">`는 `$_REQUEST['foo']['bar']`

#### 이미지 SUBMIT 변수 이름

- 표준 제출 버튼 대신 이미지를 쓸 수 있음

```html
<input type="image" src="image.gif" name="sub" />
```

- 사용자가 이미지를 클릭하면 `sub_x`, `sub_y` 두 변수가 추가로 전송됨
  - 이미지 안에서 클릭한 좌표
  - 브라우저가 보내는 실제 이름은 밑줄이 아니라 마침표지만 PHP가 자동으로 밑줄로 바꿈

### HTTP 쿠키

- RFC 6265에 정의된 HTTP 쿠키를 투명하게 지원
  - 원격 브라우저에 데이터를 저장해 재방문 사용자를 추적·식별하는 메커니즘
- `setcookie()` 함수로 쿠키 설정
  - 쿠키는 HTTP 헤더의 일부이므로 브라우저에 출력이 나가기 전에 호출해야 함(`header()`와 같은 제약)
- 쿠키 데이터는 `$_COOKIE`, `$_REQUEST` 같은 쿠키 데이터 배열에서 사용 가능
- 참고: 7.2.34, 7.3.23, 7.4.11부터 보안상 들어오는 쿠키 이름을 URL 디코딩하지 않음 → 5.6/7.0에서는 디코딩됨
- 하나의 쿠키 변수에 여러 값을 넣으려면 배열로 지정

```php
<?php
setcookie("MyCookie[foo]", 'Testing 1', time()+3600);
setcookie("MyCookie[bar]", 'Testing 2', time()+3600);
```

- 별개의 쿠키 두 개가 만들어지지만 스크립트에서는 `MyCookie`가 하나의 배열이 됨
- 쿠키 하나에 여러 값을 담으려면 값에 먼저 `serialize()`나 `explode()`를 쓰는 것을 고려
- 경로나 도메인이 다르지 않으면 같은 이름의 쿠키는 브라우저에서 이전 쿠키를 대체함

```php
<?php
if (isset($_COOKIE['count'])) {
    $count = $_COOKIE['count'] + 1;
} else {
    $count = 1;
}
setcookie('count', $count, time()+3600);
setcookie("Cart[$count]", $item, time()+3600);
```

### 들어오는 변수 이름의 점

- 보통 PHP는 스크립트에 전달되는 변수 이름을 바꾸지 않음
- 하지만 점(마침표)은 PHP 변수 이름에 유효한 문자가 아님

```php
<?php
$varname.ext;  /* invalid variable name */
```

- 파서는 `$varname` 변수, 문자열 연결 연산자, bare string `'ext'`로 해석함 → 의도한 결과가 아님
- 그래서 PHP는 들어오는 변수 이름의 점을 자동으로 밑줄로 바꿈

### 변수 타입 판별

- PHP는 필요에 따라 변수 타입을 판단·변환하므로 특정 시점의 변수 타입이 명확하지 않을 수 있음
- 타입 확인 함수: `gettype()`, `is_array()`, `is_float()`, `is_int()`, `is_object()`, `is_string()`
- HTTP는 텍스트 프로토콜이므로 `$_POST`, `$_GET` 같은 슈퍼글로벌로 들어오는 내용은 대부분 문자열로 남음
  - PHP는 값을 특정 타입으로 변환하려 하지 않음
  - 예: `/index.php?var1=null&var2=123`이면 `$_GET["var1"]`은 문자열 `"null"`, `$_GET["var2"]`는 문자열 `"123"`
- 7.0 strict_types 파일에서 `$_GET` 값을 `int` 매개변수에 바로 넘기면 `TypeError` → 명시적 캐스팅 필요

## 상수

> 원문: https://www.php.net/manual/en/language.constants.php

- 상수는 단순한 값에 대한 식별자(이름)
  - 이름처럼 스크립트 실행 중에 값이 바뀌지 않음
  - 예외: 매직 상수는 실제로 상수가 아님
- 상수는 대소문자를 구분하며, 관례상 식별자는 항상 대문자
- 참고: 8.0.0 이전(5.6/7.0)에는 `define()`의 세 번째 인자(`case_insensitive`)로 대소문자를 구분하지 않는 상수를 만들 수 있었음(7.3에서 deprecated)
- 참고: 이미 정의된 상수 재선언은 8.5.0부터 deprecated (5.6/7.0에서는 `E_NOTICE`와 함께 무시됨)
- 상수 이름은 PHP 레이블 규칙을 따름
  - 문자 또는 밑줄로 시작, 이후 문자·숫자·밑줄
  - 정규 표현식: `^[a-zA-Z_\x80-\xff][a-zA-Z0-9_\x80-\xff]*$`
- `define()`으로 예약어나 유효하지 않은 이름의 상수를 만들 수 있음
  - 값은 `constant()` 함수로만 꺼낼 수 있음
  - 권장하지 않음

```php
<?php

// Valid constant names
define("FOO",     "something");
define("FOO2",    "something else");
define("FOO_BAR", "something more");

// Invalid constant names
define("2FOO",    "something");

// This is valid, but should be avoided:
// PHP may one day provide a magical constant
// that will break your script
define("__FOO__", "something");
```

- 참고: 여기서 문자는 a-z, A-Z, 128~255(0x80-0xff) ASCII 문자
- 슈퍼글로벌처럼 상수의 스코프는 전역
  - 스코프와 관계없이 스크립트 어디서든 접근 가능
- 클래스 상수 가시성(`protected`, `private`): 7.1+

## 상수 문법

> 원문: https://www.php.net/manual/en/language.constants.syntax.php

- `const` 키워드 또는 `define()` 함수로 정의
  - `define()`은 임의의 식으로 상수를 정의할 수 있음
  - `const`는 아래 제약이 있음
- 한 번 정의한 상수는 바꾸거나 해제할 수 없음
- `const` 키워드로는 스칼라(bool, int, float, string) 식과 스칼라 식만 담은 상수 배열만 허용
- resource로 상수를 정의할 수는 있지만 예상치 못한 결과를 낼 수 있으므로 피할 것
- 상수 값은 이름만 쓰면 접근 가능
  - 변수와 달리 앞에 `$`를 붙이지 않음
- 상수 이름을 동적으로 얻었다면 `constant()` 함수로 값 읽기
- 정의된 모든 상수 목록: `get_defined_constants()`
- 참고: 상수와 (전역) 변수는 네임스페이스가 다름 → `true`와 `$TRUE`는 일반적으로 다름

### 정의되지 않은 상수

- 8.0.0부터 `Error` 발생
- 8.0.0 이전에는 bare word 문자열로 해석됨(`CONSTANT`를 `"CONSTANT"`로)
  - 7.2.0부터 deprecated, `E_WARNING`
  - 7.2.0 이전(5.6/7.0): `E_NOTICE`
- (완전) 한정된 상수(`\Foo\BAR` 등)는 bare string 대체 없이 정의되지 않으면 항상 에러
- 참고: 상수가 정의되었는지 확인하려면 `defined()` 사용

### 상수와 변수의 차이

- 상수 앞에는 달러 기호(`$`)가 없음
- 변수 스코프 규칙과 관계없이 어디서든 정의·접근 가능
- 한 번 설정하면 재정의·해제 불가
- 스칼라 값 또는 배열로만 평가됨

```php
<?php
define("CONSTANT", "Hello world.");
echo CONSTANT; // outputs "Hello world."
echo Constant; // Emits an Error: Undefined constant "Constant"
               // Prior to PHP 8.0.0, outputs "Constant" and issues a warning.
```

- 5.6/7.0에서 `echo Constant;`는 `E_NOTICE`("Use of undefined constant Constant - assumed 'Constant'")와 함께 `Constant` 출력

### const 키워드로 정의

```php
<?php
// Simple scalar value
const CONSTANT = 'Hello World';

echo CONSTANT . "\n";

// Scalar expression
const ANOTHER_CONST = CONSTANT . '; Goodbye World';
echo ANOTHER_CONST . "\n";

const ANIMALS = array('dog', 'cat', 'bird');
echo ANIMALS[1] . "\n"; // outputs "cat"

// Constant arrays
define('ANIMALS_DEF', array(
    'dog',
    'cat',
    'bird'
));
echo ANIMALS_DEF[1] . "\n"; // outputs "cat"
```

- 버전별 지원
  - 클래스 밖 `const`: 5.3.0+
  - `const`에 스칼라 식(`CONSTANT . '...'`): 5.6.0+
  - `const`로 배열 상수: 5.6.0+
  - `define()`으로 배열 상수: 7.0.0+
- 5.6 vs 7.0
  - 5.6: 배열 상수는 `const`로만 정의 가능, `define('ANIMALS_DEF', array(...))`는 경고와 함께 실패
  - 7.0: `define()`으로도 배열 상수 정의 가능 (migration70.new-features)
- 참고: `const`로 정의한 상수는 컴파일 시점에 정의되므로 최상위 스코프에서 선언해야 함
  - 함수, 루프, `if` 문, `try/catch` 블록 안에서 선언할 수 없음
  - `define()`은 런타임 함수이므로 조건부 정의 가능
- 상수 식에서 타입 캐스트, Closure, first-class callable(8.5+), partial function application(8.6+) 지원은 5.6/7.0과 무관

### 5.6의 상수 스칼라 식

> 원문: https://www.php.net/manual/en/migration56.new-features.php

- 5.6.0부터 상수·프로퍼티 선언, 함수 기본 인자처럼 정적 값이 필요한 곳에 숫자·문자열 리터럴과 상수로 이루어진 스칼라 식을 쓸 수 있음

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

```text
4
The value of THREE is 3
```

```php
<?php
const ARR = ['a', 'b'];

echo ARR[0];
?>
```

```text
a
```

## 미리 정의된 상수

> 원문: https://www.php.net/manual/en/language.constants.predefined.php

- PHP는 실행하는 모든 스크립트에 많은 미리 정의된 상수를 제공함
- 다수는 여러 확장이 만들며, 동적 로딩이나 컴파일 포함으로 그 확장이 있을 때만 존재함

### 코어 미리 정의된 상수(일부)

> 원문: https://www.php.net/manual/en/reserved.constants.php

| 상수 | 타입 | 설명 | 버전 |
| --- | --- | --- | --- |
| `PHP_VERSION` | string | "major.minor.release[extra]" 형식의 현재 버전 | |
| `PHP_MAJOR_VERSION` | int | major 버전(예: "5.2.7-extra"에서 5) | 5.2.7+ |
| `PHP_MINOR_VERSION` | int | minor 버전 | 5.2.7+ |
| `PHP_RELEASE_VERSION` | int | release 버전 | 5.2.7+ |
| `PHP_VERSION_ID` | int | 버전 비교용 정수(예: "5.2.7-extra"에서 50207) | 5.2.7+ |
| `PHP_EXTRA_VERSION` | string | extra 버전(예: '-extra'), 배포판 패키지 버전 표시용 | 5.2.7+ |
| `ZEND_THREAD_SAFE` | bool | 스레드 안전 빌드 여부 | |
| `ZEND_DEBUG_BUILD` | bool | 디버그 빌드 여부 | |
| `PHP_OS` | string | PHP가 빌드된 운영체제 | |
| `PHP_OS_FAMILY` | string | OS 계열('Windows', 'BSD', 'Darwin', 'Solaris', 'Linux', 'Unknown') | 7.2+ |
| `PHP_SAPI` | string | 이 빌드의 Server API(`php_sapi_name()` 참고) | |
| `PHP_EOL` | string | 플랫폼에 맞는 줄바꿈 기호 | |
| `PHP_INT_MAX` | int | 최대 정수(32비트 2147483647, 64비트 9223372036854775807) | |
| `PHP_INT_MIN` | int | 최소 정수(보통 `~PHP_INT_MAX`) | 7.0+ |
| `PHP_INT_SIZE` | int | 정수 크기(바이트) | |
| `PHP_FLOAT_DIG`, `PHP_FLOAT_EPSILON`, `PHP_FLOAT_MIN`, `PHP_FLOAT_MAX` | int/float | float 관련 한계값 | 7.2+ |
| `PHP_MAXPATHLEN` | int | 지원하는 최대 파일 이름(경로 포함) 길이 | |
| `DEFAULT_INCLUDE_PATH` | string | 기본 include 경로 | |
| `PHP_EXTENSION_DIR` | string | 동적 확장 기본 디렉터리(`extension_dir`로 덮어쓰지 않을 때) | |
| `PHP_BINARY` | string | 스크립트 실행 중 PHP 바이너리 경로 | 5.4+ |
| `PHP_CONFIG_FILE_PATH` | string | 설정 파일 경로 | |
| `PHP_CONFIG_FILE_SCAN_DIR` | string | 설정 파일 스캔 디렉터리 | |

- 버전 분기 예: `if (PHP_VERSION_ID < 70000) { ... }`
- 에러 수준 상수(`E_ALL`, `E_NOTICE` 등), `__COMPILER_HALT_OFFSET__`, `PHP_FLOAT_*` 등 전체 목록은 reserved.constants 참고

## 매직 상수

> 원문: https://www.php.net/manual/en/language.constants.magic.php

- 소스 코드 안에서 자신의 위치 정보로 치환되는 키워드
  - 파일, 줄, 감싸는 함수·클래스·트레이트·네임스페이스·프로퍼티 훅
- 이름과 달리 실제 상수가 아님
  - `defined()`, `constant()`가 인식하지 않음
  - 같은 이름으로 `define()`한 상수가 영향을 주지 않음
- 대소문자를 구분하지 않음
- 관련 문맥 밖에서 쓰면(예: 클래스 밖의 `__CLASS__`) 빈 문자열로 치환됨

| 이름 | 설명 | 버전 |
| --- | --- | --- |
| `__LINE__` | 작성된 줄 번호 | |
| `__FILE__` | 작성된 파일의 전체 경로와 파일 이름(심볼릭 링크 해석됨) | |
| `__DIR__` | 파일의 디렉터리, `dirname(__FILE__)`과 같음. 루트가 아니면 끝에 슬래시 없음 | 5.3.0+ |
| `__FUNCTION__` | 작성된 함수 이름(네임스페이스 포함, 예: `Foo\bar`). 메서드 안에서는 메서드 이름만. 익명 함수는 `{closure}` (8.4부터 정의 위치 포함 이름) | |
| `__CLASS__` | 작성된 클래스 이름(네임스페이스 포함, 예: `Foo\Bar`). 트레이트 안에서는 트레이트를 사용하는 클래스 이름. 익명 클래스는 엔진이 생성한 이름 | |
| `__TRAIT__` | 트레이트 이름(네임스페이스 포함) | 5.4.0+ |
| `__METHOD__` | 클래스와 메서드 이름(예: `Foo\Bar::baz`). 트레이트 안에서는 클래스 대신 트레이트 이름. 메서드 밖에서는 `__FUNCTION__`과 같음 | |
| `__PROPERTY__` | 프로퍼티 훅 안에서 프로퍼티 이름 | 8.4.0+ |
| `__NAMESPACE__` | 현재 네임스페이스 이름 | 5.3.0+ |

- 익명 클래스는 7.0+
- 메서드가 호출된 클래스 이름을 얻으려면 `static::class` 사용(5.5.0+)

```php
<?php
namespace App;

function helper()
{
    echo __FUNCTION__, "\n";
    echo __METHOD__, "\n";
}

trait Greets
{
    public function greet()
    {
        echo __CLASS__, "\n";
        echo __TRAIT__, "\n";
        echo __METHOD__, "\n";
        echo __FUNCTION__, "\n";
    }
}

class Greeter
{
    use Greets;
}

helper();
(new Greeter)->greet();
echo __NAMESPACE__, "\n";
```

```text
App\helper
App\helper
App\Greeter
App\Greets
App\Greets::greet
greet
App
```

- 참고: `::class`, `get_class()`, `get_called_class()`, `dirname()`
