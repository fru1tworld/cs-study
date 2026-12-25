# PHP 배열 함수와 PDO

## 배열 함수 (Arrays)

> 원문: https://www.php.net/manual/en/book.array.php , https://www.php.net/manual/en/ref.array.php

- 배열을 다양한 방식으로 다루는 함수 모음. 코어에 포함됨
- 배열 단축 문법 `[]`는 5.4+이므로 5.6/7.0에서 사용 가능
- 원본 배열을 직접 수정하는 함수(참조 인자 `&$array`: `sort` 계열, `array_push`/`pop`/`shift`/`unshift`, `array_splice`, `array_walk`)와 새 배열을 반환하는 함수를 구분해야 함

### 함수 요약표

| 분류 | 함수 |
| --- | --- |
| 크기·검색 | `count`, `in_array`, `array_search`, `array_key_exists`, `isset` |
| 키·값 | `array_keys`, `array_values`, `array_flip`, `array_combine`, `array_column` |
| 병합·분할 | `array_merge`, `+`, `array_slice`, `array_splice`, `array_chunk`, `array_pad` |
| 콜백 | `array_map`, `array_filter`, `array_reduce`, `array_walk` |
| 정렬 | `sort`, `rsort`, `asort`, `arsort`, `ksort`, `krsort`, `usort`, `uasort`, `uksort` |
| 생성 | `array_fill`, `array_fill_keys`, `range`, `compact`, `extract`, `list()` |
| 스택·큐 | `array_push`, `array_pop`, `array_shift`, `array_unshift` |
| 집합 | `array_unique`, `array_diff`, `array_diff_key`, `array_diff_assoc`, `array_intersect`, `array_intersect_key` |
| 집계 | `array_sum`, `array_product` |

### count

> 원문: https://www.php.net/manual/en/function.count.php

```php
count(Countable|array $value, int $mode = COUNT_NORMAL): int
```

- 배열의 원소 수 또는 `Countable` 객체의 개수를 반환함. 별칭 `sizeof`
- `mode`가 `COUNT_RECURSIVE`(1)면 다차원 배열의 모든 원소를 재귀적으로 셈
- 버전 차이
  - 5.6/7.0: 배열·`Countable`이 아닌 값을 넘기면 경고 없이 1을 반환(`null`은 0)
  - 7.2: 잘못된 타입에 경고 발생. 8.0: `TypeError`
  - 주의: 7.2+로 올릴 때 `count(null)`, `count($string)` 같은 레거시 코드가 경고·예외를 일으킴

```php
<?php
$a[0] = 1;
$a[1] = 3;
$a[2] = 5;
var_dump(count($a));

$b[0]  = 7;
$b[5]  = 9;
$b[10] = 11;
var_dump(count($b));
?>
```

```
int(3)
int(3)
```

### in_array / array_search

> 원문: https://www.php.net/manual/en/function.in-array.php , https://www.php.net/manual/en/function.array-search.php

```php
in_array(mixed $needle, array $haystack, bool $strict = false): bool
array_search(mixed $needle, array $haystack, bool $strict = false): int|string|false
```

- `in_array`: 배열에 값이 있으면 `true`
- `array_search`: 값을 찾으면 첫 번째 해당 키를, 없으면 `false` 반환
  - 키가 0일 수 있으므로 `===`로 검사해야 함
  - 일치하는 모든 키가 필요하면 `array_keys($array, $value)` 사용
- `strict`가 `true`면 타입까지 비교(`===`). 기본은 느슨한 비교(`==`)
  - 5.6/7.0의 느슨한 비교에서는 `0 == "abc"`가 `true`이므로 `in_array(0, ["abc"])`가 `true`가 됨. 신뢰할 수 없는 입력에는 `strict` 사용 권장
- `in_array`에서 `needle`이 문자열이면 대소문자를 구분함

```php
<?php
$os = array("Mac", "NT", "Irix", "Linux");
if (in_array("Irix", $os)) {
    echo "Got Irix";
}
if (in_array("mac", $os)) {
    echo "Got mac";
}
?>
```

- 두 번째 조건은 대소문자 구분 때문에 실패하므로 `Got Irix`만 출력됨

```php
<?php
$array = array(0 => 'blue', 1 => 'red', 2 => 'green', 3 => 'red');

$key = array_search('green', $array); // $key = 2;
print_r($key);

$key = array_search('red', $array);   // $key = 1;
print_r($key);
?>
```

### array_key_exists와 isset 차이

> 원문: https://www.php.net/manual/en/function.array-key-exists.php

```php
array_key_exists(string|int $key, array $array): bool
```

- 배열에 주어진 키나 인덱스가 있으면 `true`. 별칭 `key_exists`
- 1차원 키만 검사하며 중첩 키는 찾지 않음
- `isset()`은 값이 `null`인 키에 대해 `false`를 반환하지만 `array_key_exists()`는 `true`를 반환함
  - `isset()`은 언어 구조라 함수 호출보다 빠름. `null` 값을 구분할 필요가 없으면 `isset()` 사용
- 5.6/7.0에서는 객체를 넘겨도 동작했음(7.4 deprecated, 8.0 제거)

```php
<?php
$searchArray = ['first' => null, 'second' => 4];

var_dump(isset($searchArray['first']));
var_dump(array_key_exists('first', $searchArray));
?>
```

```
bool(false)
bool(true)
```

### array_keys / array_values

> 원문: https://www.php.net/manual/en/function.array-keys.php , https://www.php.net/manual/en/function.array-values.php

```php
array_keys(array $array): array
array_keys(array $array, mixed $filter_value, bool $strict = false): array
array_values(array $array): array
```

- `array_keys`: 모든 키, 또는 `filter_value`를 값으로 가진 키만 반환
- `array_values`: 모든 값을 0부터 시작하는 숫자 인덱스 배열로 반환(키 재정렬 용도로 자주 사용)

```php
<?php
$array = array(0 => 100, "color" => "red");
print_r(array_keys($array));

$array = array("blue", "red", "green", "blue", "blue");
print_r(array_keys($array, "blue"));

$array = array("color" => array("blue", "red", "green"),
               "size"  => array("small", "medium", "large"));
print_r(array_keys($array));
?>
```

```
Array
(
    [0] => 0
    [1] => color
)
Array
(
    [0] => 0
    [1] => 3
    [2] => 4
)
Array
(
    [0] => color
    [1] => size
)
```

```php
<?php
$array = array("size" => "XL", "color" => "gold");
print_r(array_values($array));
?>
```

```
Array
(
    [0] => XL
    [1] => gold
)
```

### array_merge와 + 연산자

> 원문: https://www.php.net/manual/en/function.array-merge.php

```php
array_merge(array ...$arrays): array
```

- 여러 배열을 이어 붙인 배열을 반환함
- 문자열 키가 겹치면 뒤 배열의 값이 앞 값을 덮어씀
- 숫자 키는 덮어쓰지 않고 뒤에 추가되며, 결과 배열의 숫자 키는 0부터 다시 매겨짐
- 인자 없이 호출하는 것은 7.4+. 5.6/7.0에서는 최소 1개 필요

```php
<?php
$array1 = ["color" => "red", 2, 4];
$array2 = ["a", "b", "color" => "green", "shape" => "trapezoid", 4];
$result = array_merge($array1, $array2);
print_r($result);
```

```
Array
(
    [color] => green
    [0] => 2
    [1] => 4
    [2] => a
    [3] => b
    [shape] => trapezoid
    [4] => 4
)
```

- 숫자 키 재정렬 주의

```php
<?php
$array1 = [];
$array2 = [1 => "data"];
$result = array_merge($array1, $array2);
print_r($result);
```

```
Array
(
    [0] => data
)
```

- 첫 번째 배열의 원소를 덮어쓰지 않고 재인덱싱 없이 두 번째 배열 원소를 추가하려면 `+` 합집합 연산자 사용
  - 첫 번째 배열의 키가 유지되고, 양쪽에 같은 키가 있으면 첫 번째 배열의 값이 사용됨

```php
<?php
$array1 = [0 => 'zero_a', 2 => 'two_a', 3 => 'three_a'];
$array2 = [1 => 'one_b', 3 => 'three_b', 4 => 'four_b'];
$result = $array1 + $array2;
var_dump($result);
```

```
array(5) {
  [0]=>
  string(6) "zero_a"
  [2]=>
  string(5) "two_a"
  [3]=>
  string(7) "three_a"
  [1]=>
  string(5) "one_b"
  [4]=>
  string(6) "four_b"
}
```

| 구분 | `array_merge($a, $b)` | `$a + $b` |
| --- | --- | --- |
| 문자열 키 충돌 | `$b` 값 사용 | `$a` 값 사용 |
| 숫자 키 충돌 | 둘 다 유지, 재인덱싱 | `$a` 값 사용, `$b` 값 무시 |
| 숫자 키 재정렬 | 함 | 안 함 |

### array_combine

> 원문: https://www.php.net/manual/en/function.array-combine.php

```php
array_combine(array $keys, array $values): array
```

- `keys` 배열 값을 키로, `values` 배열 값을 값으로 하는 배열을 생성함
- 두 배열의 원소 수가 다르면 5.6/7.0에서 `E_WARNING`과 `false` 반환(8.0+는 `ValueError`)

```php
<?php
$a = array('green', 'red', 'yellow');
$b = array('avocado', 'apple', 'banana');
$c = array_combine($a, $b);

print_r($c);
?>
```

```
Array
(
    [green] => avocado
    [red] => apple
    [yellow] => banana
)
```

### array_slice / array_splice

> 원문: https://www.php.net/manual/en/function.array-slice.php , https://www.php.net/manual/en/function.array-splice.php

```php
array_slice(array $array, int $offset, ?int $length = null, bool $preserve_keys = false): array
array_splice(array &$array, int $offset, ?int $length = null, mixed $replacement = []): array
```

- `array_slice`: 배열의 일부를 추출해 반환함. 원본은 그대로
  - 기본적으로 숫자 키는 재정렬됨. `preserve_keys`가 `true`면 유지. 문자열 키는 항상 유지
- `array_splice`: 원본 배열에서 일부를 제거하고 `replacement`로 대체함. 제거된 원소 배열을 반환
  - 원본의 숫자 키는 유지되지 않음(재인덱싱)
  - `length`를 생략하면 `offset`부터 끝까지 제거
  - `replacement`가 배열이 아니면 배열로 형변환됨

```php
<?php
$input = array("a", "b", "c", "d", "e");

$output = array_slice($input, 2);      // returns "c", "d", and "e"
$output = array_slice($input, -2, 1);  // returns "d"
$output = array_slice($input, 0, 3);   // returns "a", "b", and "c"

// note the differences in the array keys
print_r(array_slice($input, 2, -1));
print_r(array_slice($input, 2, -1, true));
?>
```

```
Array
(
    [0] => c
    [1] => d
)
Array
(
    [2] => c
    [3] => d
)
```

```php
<?php
$input = array("red", "green", "blue", "yellow");
array_splice($input, 2);
var_dump($input);

$input = array("red", "green", "blue", "yellow");
array_splice($input, 1, -1);
var_dump($input);

$input = array("red", "green", "blue", "yellow");
array_splice($input, 1, count($input), "orange");
var_dump($input);

$input = array("red", "green", "blue", "yellow");
array_splice($input, -1, 1, array("black", "maroon"));
var_dump($input);
?>
```

- 결과: `["red", "green"]`, `["red", "yellow"]`, `["red", "orange"]`, `["red", "green", "blue", "black", "maroon"]`

### array_map

> 원문: https://www.php.net/manual/en/function.array-map.php

```php
array_map(?callable $callback, array $array, array ...$arrays): array
```

- 각 원소에 콜백을 적용한 결과 배열을 반환함
- 배열을 하나만 넘기면 키가 유지됨. 여러 배열을 넘기면 숫자 키로 재정렬되고 콜백은 배열 수만큼 인자를 받음
- `callback`이 `null`이면 여러 배열을 "zip"한 배열의 배열을 만듦
- 원본을 직접 수정하려면 `array_walk()` 사용

```php
<?php
function cube($n)
{
    return ($n * $n * $n);
}

$a = [1, 2, 3, 4, 5];
$b = array_map('cube', $a);
print_r($b);
?>
```

```
Array
(
    [0] => 1
    [1] => 8
    [2] => 27
    [3] => 64
    [4] => 125
)
```

### array_filter

> 원문: https://www.php.net/manual/en/function.array-filter.php

```php
array_filter(array $array, ?callable $callback = null, int $mode = 0): array
```

- 콜백이 `true`를 반환하는 원소만 남긴 배열을 반환함. 키는 유지됨(필요하면 `array_values()`로 재인덱싱)
- 콜백을 생략하면 `false`로 평가되는 원소(`0`, `""`, `null`, `"0"`, 빈 배열 등)를 제거함
- `mode`(5.6+)
  - `ARRAY_FILTER_USE_KEY`: 값 대신 키만 콜백에 전달
  - `ARRAY_FILTER_USE_BOTH`: 값과 키를 모두 전달
  - 기본값 0: 값만 전달
- 콜백 안에서 배열을 변경(원소 추가·삭제)하면 동작이 정의되지 않음

```php
<?php

function odd($var)
{
    // returns whether the input integer is odd
    return $var & 1;
}

function even($var)
{
    // returns whether the input integer is even
    return !($var & 1);
}

$array1 = ['a' => 1, 'b' => 2, 'c' => 3, 'd' => 4, 'e' => 5];
$array2 = [6, 7, 8, 9, 10, 11, 12];

echo "Odd :\n";
print_r(array_filter($array1, "odd"));
echo "Even:\n";
print_r(array_filter($array2, "even"));
?>
```

```
Odd :
Array
(
    [a] => 1
    [c] => 3
    [e] => 5
)
Even:
Array
(
    [0] => 6
    [2] => 8
    [4] => 10
    [6] => 12
)
```

```php
<?php

$arr = ['a' => 1, 'b' => 2, 'c' => 3, 'd' => 4];

var_dump(array_filter($arr, function($k) {
    return $k == 'b';
}, ARRAY_FILTER_USE_KEY));

var_dump(array_filter($arr, function($v, $k) {
    return $k == 'b' || $v == 4;
}, ARRAY_FILTER_USE_BOTH));

?>
```

```
array(1) {
  ["b"]=>
  int(2)
}
array(2) {
  ["b"]=>
  int(2)
  ["d"]=>
  int(4)
}
```

### array_reduce

> 원문: https://www.php.net/manual/en/function.array-reduce.php

```php
array_reduce(array $array, callable $callback, mixed $initial = null): mixed
```

- 콜백을 반복 적용해 배열을 하나의 값으로 줄임
- 콜백 시그니처: `callback(mixed $carry, mixed $item): mixed`. `carry`는 이전 반복의 반환값(첫 반복은 `initial`)
- 빈 배열이면 `initial`을 반환함

```php
<?php
function sum($carry, $item)
{
    $carry += $item;
    return $carry;
}

function product($carry, $item)
{
    $carry *= $item;
    return $carry;
}

$a = array(1, 2, 3, 4, 5);
$x = array();

var_dump(array_reduce($a, "sum")); // int(15)
var_dump(array_reduce($a, "product", 10)); // int(1200), because: 10*1*2*3*4*5
var_dump(array_reduce($x, "sum", "No data to reduce")); // string(17) "No data to reduce"
?>
```

### array_walk

> 원문: https://www.php.net/manual/en/function.array-walk.php

```php
array_walk(array|object &$array, callable $callback, mixed $arg = null): bool
```

- 배열의 각 원소에 사용자 함수를 적용함. 내부 포인터와 무관하게 전체 배열을 순회
- 콜백은 값과 키를 인자로 받음. `arg`를 넘기면 세 번째 인자로 전달됨
- 값을 수정하려면 콜백의 첫 번째 인자를 참조(`&$item`)로 선언해야 함
- 배열 구조(원소 추가·삭제, 순서 변경)는 콜백에서 바꾸면 안 됨
- 반환값: 5.6/7.0은 성공 시 `true`, 실패 시 `false`(8.2+는 항상 `true`)

```php
<?php
$fruits = array("d" => "lemon", "a" => "orange", "b" => "banana", "c" => "apple");

function test_alter(&$item1, $key, $prefix)
{
    $item1 = "$prefix: $item1";
}

function test_print($item2, $key)
{
    echo "$key. $item2\n";
}

echo "Before ...:\n";
array_walk($fruits, 'test_print');

array_walk($fruits, 'test_alter', 'fruit');
echo "... and after:\n";

array_walk($fruits, 'test_print');
?>
```

```
Before ...:
d. lemon
a. orange
b. banana
c. apple
... and after:
d. fruit: lemon
a. fruit: orange
b. fruit: banana
c. fruit: apple
```

### 정렬 (Sorting Arrays)

> 원문: https://www.php.net/manual/en/array.sorting.php

- 정렬 함수 간 주요 차이
  - 키 기준인지 값 기준인지
  - 정렬 후 키-값 연결이 유지되는지(유지하지 않으면 키가 0, 1, 2...로 재설정)
  - 정렬 순서: 오름차순, 내림차순, 자연 순서, 무작위, 사용자 정의
- 모든 정렬 함수는 새 배열을 반환하지 않고 배열 변수 자체를 직접 수정함
- 두 원소가 같다고 평가되면
  - 8.0+: 원래 순서 유지(안정 정렬)
  - 5.6/7.0: 순서가 정의되지 않음(불안정 정렬). 동점 순서에 의존하는 코드는 버전 간 결과가 달라질 수 있음
- 반환값: 5.6/7.0은 성공 시 `true`, 실패 시 `false`(8.2+는 항상 `true`)

| 함수 | 정렬 기준 | 키 연결 유지 | 정렬 순서 | 관련 함수 |
| --- | --- | --- | --- | --- |
| `array_multisort()` | 값 | 문자열 키는 유지, 숫자 키는 아님 | 첫 배열 또는 정렬 옵션 | `array_walk()` |
| `asort()` | 값 | 유지 | 오름차순 | `arsort()` |
| `arsort()` | 값 | 유지 | 내림차순 | `asort()` |
| `krsort()` | 키 | 유지 | 내림차순 | `ksort()` |
| `ksort()` | 키 | 유지 | 오름차순 | `krsort()` |
| `natcasesort()` | 값 | 유지 | 자연 순서, 대소문자 무시 | `natsort()` |
| `natsort()` | 값 | 유지 | 자연 순서 | `natcasesort()` |
| `rsort()` | 값 | 안 함 | 내림차순 | `sort()` |
| `shuffle()` | 값 | 안 함 | 무작위 | `array_rand()` |
| `sort()` | 값 | 안 함 | 오름차순 | `rsort()` |
| `uasort()` | 값 | 유지 | 사용자 정의 | `uksort()` |
| `uksort()` | 키 | 유지 | 사용자 정의 | `uasort()` |
| `usort()` | 값 | 안 함 | 사용자 정의 | `uasort()` |

#### 정렬 플래그

```php
sort(array &$array, int $flags = SORT_REGULAR): bool
```

- `sort`, `rsort`, `asort`, `arsort`, `ksort`, `krsort`가 받는 `flags`

| 플래그 | 설명 |
| --- | --- |
| `SORT_REGULAR` | 일반 비교(비교 연산자 규칙) |
| `SORT_NUMERIC` | 숫자로 비교 |
| `SORT_STRING` | 문자열로 비교 |
| `SORT_LOCALE_STRING` | 현재 로케일 기준 문자열 비교(`setlocale()`) |
| `SORT_NATURAL` | `natsort()`처럼 자연 순서 문자열 비교(5.4+) |
| `SORT_FLAG_CASE` | `SORT_STRING`/`SORT_NATURAL`과 OR 결합해 대소문자 무시(5.4+) |

#### sort / rsort

```php
<?php

$fruits = array("lemon", "orange", "banana", "apple");
sort($fruits);
foreach ($fruits as $key => $val) {
    echo "fruits[" . $key . "] = " . $val . "\n";
}

?>
```

```
fruits[0] = apple
fruits[1] = banana
fruits[2] = lemon
fruits[3] = orange
```

- `rsort`는 내림차순. 둘 다 기존 키를 버리고 0부터 다시 매김

#### asort / arsort

```php
<?php
$fruits = array("d" => "lemon", "a" => "orange", "b" => "banana", "c" => "apple");
asort($fruits);
foreach ($fruits as $key => $val) {
    echo "$key = $val\n";
}
?>
```

```
c = apple
b = banana
d = lemon
a = orange
```

- 키-값 연결을 유지하므로 연관 배열을 값으로 정렬할 때 사용. `arsort`는 내림차순

#### ksort / krsort

```php
<?php
$fruits = array("d"=>"lemon", "a"=>"orange", "b"=>"banana", "c"=>"apple");
ksort($fruits);
foreach ($fruits as $key => $val) {
    echo "$key = $val\n";
}
?>
```

```
a = orange
b = banana
c = apple
d = lemon
```

#### usort / uasort / uksort

```php
usort(array &$array, callable $callback): bool
uasort(array &$array, callable $callback): bool
uksort(array &$array, callable $callback): bool
```

- 비교 함수는 첫 인자가 두 번째보다 작으면 음수, 같으면 0, 크면 양수를 반환해야 함
- 비교 함수가 정수가 아닌 값(예: float)을 반환하면 내부에서 정수로 변환되므로 `0.5` 같은 값은 0이 됨. 부동소수 비교는 직접 -1/0/1로 변환해야 함
- `usort`는 키를 재설정함. 키를 유지하려면 `uasort`, 키로 정렬하려면 `uksort`

```php
<?php
function cmp($a, $b)
{
    if ($a == $b) {
        return 0;
    }
    return ($a < $b) ? -1 : 1;
}

$a = array(3, 2, 5, 6, 1);

usort($a, "cmp");

foreach ($a as $key => $value) {
    echo "$key: $value\n";
}
?>
```

```
0: 1
1: 2
2: 3
3: 5
4: 6
```

```php
<?php
function cmp($a, $b)
{
    $a = preg_replace('@^(a|an|the) @', '', $a);
    $b = preg_replace('@^(a|an|the) @', '', $b);
    return strcasecmp($a, $b);
}

$a = array("John" => 1, "the Earth" => 2, "an apple" => 3, "a banana" => 4);

uksort($a, "cmp");

foreach ($a as $key => $value) {
    echo "$key: $value\n";
}
?>
```

```
an apple: 3
a banana: 4
the Earth: 2
John: 1
```

- 7.0+에서는 우주선 연산자 `<=>`로 비교 함수를 간단히 쓸 수 있음(`return $a <=> $b;`). 5.6에는 없음

### array_column (5.5+)

> 원문: https://www.php.net/manual/en/function.array-column.php

```php
array_column(array $array, int|string|null $column_key, int|string|null $index_key = null): array
```

- 입력 배열(레코드셋)에서 한 열의 값만 뽑아 배열로 반환함
- `column_key`가 `null`이면 전체 행을 반환(`index_key`와 함께 재인덱싱 용도)
- `index_key`를 지정하면 해당 열 값을 결과 배열의 키로 사용
- 버전 차이
  - 5.5에서 추가
  - 7.0: 행이 배열뿐 아니라 객체여도 됨(public 속성). 5.6은 배열 행만 지원
  - 7.1: 속성 가시성 준수

```php
<?php
// Array representing a possible record set returned from a database
$records = [
    [
        'id' => 2135,
        'first_name' => 'John',
        'last_name' => 'Doe',
    ],
    [
        'id' => 3245,
        'first_name' => 'Sally',
        'last_name' => 'Smith',
    ],
    [
        'id' => 5342,
        'first_name' => 'Jane',
        'last_name' => 'Jones',
    ],
    [
        'id' => 5623,
        'first_name' => 'Peter',
        'last_name' => 'Doe',
    ]
];
 
$first_names = array_column($records, 'first_name');
print_r($first_names);
?>
```

```
Array
(
    [0] => John
    [1] => Sally
    [2] => Jane
    [3] => Peter
)
```

### array_unique

> 원문: https://www.php.net/manual/en/function.array-unique.php

```php
array_unique(array $array, int $flags = SORT_STRING): array
```

- 중복 값을 제거한 배열을 반환함. 키는 유지됨
- 같은 값이 여러 개면 처음 나온 키와 값이 남음
- 기본적으로 `(string) $elem1 === (string) $elem2`로 비교함. `flags`로 `SORT_REGULAR`, `SORT_NUMERIC`, `SORT_LOCALE_STRING` 지정 가능

```php
<?php
$input = ["a" => "green", "red", "b" => "green", "blue", "red"];
$result = array_unique($input);
print_r($result);
?>
```

```
Array
(
    [a] => green
    [0] => red
    [1] => blue
)
```

### array_flip

> 원문: https://www.php.net/manual/en/function.array-flip.php

```php
array_flip(array $array): array
```

- 키와 값을 서로 바꾼 배열을 반환함
- 값은 유효한 키(int 또는 string)여야 함. 아니면 경고 후 해당 원소 무시
- 같은 값이 여러 개면 마지막 키가 값이 됨
- 값 검색이 잦을 때 `array_flip` 후 `isset()`으로 찾으면 `in_array`보다 빠름

```php
<?php
$input = array("oranges", "apples", "pears");
$flipped = array_flip($input);

print_r($flipped);
?>
```

```
Array
(
    [oranges] => 0
    [apples] => 1
    [pears] => 2
)
```

### array_fill / array_fill_keys

> 원문: https://www.php.net/manual/en/function.array-fill.php , https://www.php.net/manual/en/function.array-fill-keys.php

```php
array_fill(int $start_index, int $count, mixed $value): array
array_fill_keys(array $keys, mixed $value): array
```

- `array_fill`: `start_index`부터 `count`개를 `value`로 채운 배열
  - 5.6/7.0에서 `start_index`가 음수면 첫 키만 음수이고 이후 키는 0부터 시작함(8.0+는 음수부터 연속)
  - `count`가 0이면 5.6부터 빈 배열 반환
- `array_fill_keys`: `keys` 배열의 값을 키로, 모두 `value`를 값으로 채운 배열

```php
<?php
$a = array_fill(5, 6, 'banana');
print_r($a);
?>
```

```
Array
(
    [5] => banana
    [6] => banana
    [7] => banana
    [8] => banana
    [9] => banana
    [10] => banana
)
```

```php
<?php
$keys = array('foo', 5, 10, 'bar');
$a = array_fill_keys($keys, 'banana');
print_r($a);
?>
```

```
Array
(
    [foo] => banana
    [5] => banana
    [10] => banana
    [bar] => banana
)
```

### range

> 원문: https://www.php.net/manual/en/function.range.php

```php
range(string|int|float $start, string|int|float $end, int|float $step = 1): array
```

- `start`부터 `end`까지 원소를 담은 배열을 생성함. `start > end`면 내림차순
- 문자 범위도 가능(한 글자만 사용). `step`은 양수로 지정
- 8.3에서 경계 동작이 여러 가지 변경됨. 5.6/7.0 기준 동작은 아래 예제 범위에서는 동일

```php
<?php
echo implode(', ', range(0, 12)), PHP_EOL;

echo implode(', ', range(0, 100, 10)), PHP_EOL;

echo implode(', ', range('a', 'i')), PHP_EOL;

echo implode(', ', range('c', 'a')), PHP_EOL;

echo implode(', ', range('A', 'z')), PHP_EOL;
?>
```

```
0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100
a, b, c, d, e, f, g, h, i
c, b, a
A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q, R, S, T, U, V, W, X, Y, Z, [, \, ], ^, _, `, a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x, y, z
```

### compact / extract

> 원문: https://www.php.net/manual/en/function.compact.php , https://www.php.net/manual/en/function.extract.php

```php
compact(array|string $var_name, array|string ...$var_names): array
extract(array &$array, int $flags = EXTR_OVERWRITE, string $prefix = ""): int
```

- `compact`: 변수 이름(문자열 또는 문자열 배열)으로 "변수명 => 값" 배열을 만듦
  - 정의되지 않은 변수 이름은 5.6/7.0에서 조용히 건너뜀(7.3 `E_NOTICE`, 8.0 `E_WARNING`)
- `extract`: 배열의 키를 변수명으로, 값을 변수값으로 현재 심볼 테이블에 가져옴. 가져온 변수 수 반환
  - 주요 `flags`: `EXTR_OVERWRITE`(기본, 덮어씀), `EXTR_SKIP`(기존 변수 유지), `EXTR_PREFIX_SAME`(충돌 시 접두어), `EXTR_PREFIX_ALL`(모두 접두어), `EXTR_REFS`(참조로 가져옴)
  - `$_GET`, `$_FILES` 같은 신뢰할 수 없는 데이터에 쓰면 안 됨(기존 변수 덮어쓰기 위험). 써야 한다면 `EXTR_SKIP` 등 사용

```php
<?php
$city  = "San Francisco";
$state = "CA";
$event = "SIGGRAPH";

$location_vars = array("city", "state");

$result = compact("event", $location_vars);
print_r($result);
?>
```

```
Array
(
    [event] => SIGGRAPH
    [city] => San Francisco
    [state] => CA
)
```

```php
<?php
$size = "large";
$var_array = array(
    "color" => "blue",
    "size"  => "medium",
    "shape" => "sphere"
);

extract($var_array, EXTR_PREFIX_SAME, "wddx");

echo "$color, $size, $shape, $wddx_size\n";

?>
```

```
blue, large, sphere, medium
```

### list()

> 원문: https://www.php.net/manual/en/function.list.php , https://www.php.net/manual/en/migration70.incompatible.php

```php
list(mixed $var, mixed ...$vars): array
```

- `array()`처럼 함수가 아닌 언어 구조. 여러 변수에 한 번에 값을 할당함
- 숫자 인덱스 배열에만 동작하며 인덱스가 0부터 시작한다고 가정함(키 지정 `list('a' => $a)`와 `[$a, $b] = ...` 단축 문법은 7.1+)
- 정의되지 않은 키에 접근하면 `E_NOTICE`(8.0+는 `E_WARNING`)와 함께 `null` 할당
- 7.0 변경 사항
  - 할당 순서: 5.6은 오른쪽에서 왼쪽(역순), 7.0은 정의된 순서대로 할당. `list($a[], $a[], $a[]) = [1, 2, 3];` 결과가 5.6은 `[3, 2, 1]`, 7.0은 `[1, 2, 3]`
  - 빈 `list()` 할당(`list() = $a;`, `list(,,) = $a;`) 제거
  - 문자열을 풀 수 없음. 5.6에서는 일부 경우 문자열을 풀 수 있었으나 7.0에서는 `str_split()`을 사용해야 함
  - 할당 순서에 의존하지 않는 것이 권장됨

```php
<?php

$info = array('coffee', 'brown', 'caffeine');

// Listing all the variables
list($drink, $color, $power) = $info;
echo "$drink is $color and $power makes it special.\n";

// Listing some of them
list($drink, , $power) = $info;
echo "$drink has $power.\n";

// Or let's skip to only the third one
list( , , $power) = $info;
echo "I need $power!\n";

// list() doesn't work with strings
list($bar) = "abcde";
var_dump($bar); // NULL
?>
```

### array_push / array_pop / array_shift / array_unshift

> 원문: https://www.php.net/manual/en/function.array-push.php , https://www.php.net/manual/en/function.array-shift.php

```php
array_push(array &$array, mixed ...$values): int
array_pop(array &$array): mixed
array_shift(array &$array): mixed
array_unshift(array &$array, mixed ...$values): int
```

| 함수 | 동작 | 반환 |
| --- | --- | --- |
| `array_push` | 끝에 하나 이상 추가 | 새 원소 수 |
| `array_pop` | 끝 원소 제거 | 제거한 값(빈 배열이면 `null`) |
| `array_shift` | 첫 원소 제거, 숫자 키 재인덱싱 | 제거한 값(빈 배열이면 `null`) |
| `array_unshift` | 앞에 하나 이상 추가, 숫자 키 재인덱싱 | 새 원소 수 |

- 원소 하나만 추가할 때는 함수 호출 오버헤드가 없는 `$array[] = $value;`가 나음
- `array_push`/`array_unshift`를 값 없이 배열 하나만으로 호출하는 것은 7.3+
- `array_pop`/`array_shift`는 배열 내부 포인터를 `reset()`함

```php
<?php
$stack = array("orange", "banana");
array_push($stack, "apple", "raspberry");
print_r($stack);
?>
```

```
Array
(
    [0] => orange
    [1] => banana
    [2] => apple
    [3] => raspberry
)
```

```php
<?php
$stack = array("orange", "banana", "apple", "raspberry");
$fruit = array_shift($stack);
print_r($stack);
?>
```

```
Array
(
    [0] => banana
    [1] => apple
    [2] => raspberry
)
```

```php
<?php
$queue = [
    "orange",
    "banana"
];

array_unshift($queue, "apple", "raspberry");
var_dump($queue);
?>
```

```
array(4) {
  [0]=>
  string(5) "apple"
  [1]=>
  string(9) "raspberry"
  [2]=>
  string(6) "orange"
  [3]=>
  string(6) "banana"
}
```

### array_diff / array_intersect 계열

> 원문: https://www.php.net/manual/en/function.array-diff.php , https://www.php.net/manual/en/function.array-intersect.php

```php
array_diff(array $array, array ...$arrays): array
array_diff_key(array $array, array ...$arrays): array
array_diff_assoc(array $array, array ...$arrays): array
array_intersect(array $array, array ...$arrays): array
array_intersect_key(array $array, array ...$arrays): array
```

| 함수 | 비교 기준 | 결과 |
| --- | --- | --- |
| `array_diff` | 값 | 첫 배열에만 있는 원소 |
| `array_diff_key` | 키 | 첫 배열에만 있는 키의 원소 |
| `array_diff_assoc` | 키와 값 | 첫 배열에만 있는 키-값 쌍 |
| `array_intersect` | 값 | 모든 배열에 있는 첫 배열 원소 |
| `array_intersect_key` | 키 | 모든 배열에 있는 키의 첫 배열 원소 |

- 결과 배열에서 첫 배열의 키는 유지됨
- 값 비교는 `(string) $elem1 === (string) $elem2` 방식
- 사용자 비교 함수 버전: `array_udiff`, `array_diff_ukey`, `array_uintersect` 등
- 5.6/7.0에서는 최소 2개 배열이 필요함(1개만 허용은 8.0+)

```php
<?php
$array1 = array("a" => "green", "red", "blue", "red");
$array2 = array("b" => "green", "yellow", "red");
$result = array_diff($array1, $array2);
print_r($result);
?>
```

```
Array
(
    [1] => blue
)
```

```php
<?php
$array1 = array("a" => "green", "b" => "brown", "c" => "blue", "red");
$array2 = array("a" => "green", "yellow", "red");
$result = array_diff_assoc($array1, $array2);
print_r($result);
?>
```

```
Array
(
    [b] => brown
    [c] => blue
    [0] => red
)
```

```php
<?php
$array1 = array("a" => "green", "red", "blue");
$array2 = array("b" => "green", "yellow", "red");
$result = array_intersect($array1, $array2);
print_r($result);
?>
```

```
Array
(
    [a] => green
    [0] => red
)
```

```php
<?php
$array1 = array('blue'  => 1, 'red'  => 2, 'green'  => 3, 'purple' => 4);
$array2 = array('green' => 5, 'blue' => 6, 'yellow' => 7, 'cyan'   => 8);

var_dump(array_intersect_key($array1, $array2));
?>
```

```
array(2) {
  ["blue"]=>
  int(1)
  ["green"]=>
  int(3)
}
```

### array_chunk

> 원문: https://www.php.net/manual/en/function.array-chunk.php

```php
array_chunk(array $array, int $length, bool $preserve_keys = false): array
```

- 배열을 `length`개씩 나눈 배열의 배열을 반환함. 마지막 조각은 더 작을 수 있음
- `preserve_keys`가 `true`면 원래 키 유지
- `length`가 1보다 작으면 5.6/7.0에서 `E_WARNING`과 `null`(8.0+는 `ValueError`)

```php
<?php
$input_array = array('a', 'b', 'c', 'd', 'e');
print_r(array_chunk($input_array, 2));
print_r(array_chunk($input_array, 2, true));
?>
```

- 첫 번째 결과는 `[['a','b'], ['c','d'], ['e']]`, 두 번째는 키를 유지해 `[[0=>'a',1=>'b'], [2=>'c',3=>'d'], [4=>'e']]`

### array_pad

> 원문: https://www.php.net/manual/en/function.array-pad.php

```php
array_pad(array $array, int $length, mixed $value): array
```

- 배열을 `length` 크기까지 `value`로 채운 복사본을 반환함
- `length`가 양수면 오른쪽, 음수면 왼쪽을 채움. 절댓값이 배열 길이 이하면 채우지 않음

```php
<?php
$input = array(12, 10, 9);

$result = array_pad($input, 5, 0);
// result is array(12, 10, 9, 0, 0)
echo join(', ', $result), PHP_EOL;

$result = array_pad($input, -7, -1);
// result is array(-1, -1, -1, -1, 12, 10, 9)
echo join(', ', $result), PHP_EOL;

$result = array_pad($input, 2, "noop");
// not padded
echo join(', ', $result), PHP_EOL;
?>
```

### array_sum / array_product

> 원문: https://www.php.net/manual/en/function.array-sum.php , https://www.php.net/manual/en/function.array-product.php

```php
array_sum(array $array): int|float
array_product(array $array): int|float
```

- 배열 값의 합계 / 곱을 int 또는 float로 반환함
- 빈 배열이면 `array_sum`은 0, `array_product`는 1(5.3.6+)

```php
<?php
$a = array(2, 4, 6, 8);
echo "sum(a) = " . array_sum($a) . "\n";

$b = array("a" => 1.2, "b" => 2.3, "c" => 3.4);
echo "sum(b) = " . array_sum($b) . "\n";
?>
```

```
sum(a) = 20
sum(b) = 6.9
```

```php
<?php

$a = array(2, 4, 6, 8);
echo "product(a) = " . array_product($a) . "\n";
echo "product(array()) = " . array_product(array()) . "\n";

?>
```

```
product(a) = 384
product(array()) = 1
```

## PDO (PHP Data Objects)

> 원문: https://www.php.net/manual/en/book.pdo.php

### 소개

- PDO 확장은 PHP에서 데이터베이스에 접근하기 위한 가볍고 일관된 인터페이스를 정의함
- PDO 인터페이스를 구현한 각 DB 드라이버는 DB별 기능을 일반 확장 함수로 노출할 수 있음
- PDO 자체만으로는 DB 기능을 수행할 수 없으며 DB별 PDO 드라이버(PDO_MYSQL, PDO_PGSQL, PDO_SQLITE 등)가 필요함
- PDO는 데이터 접근 추상화 계층을 제공함. 어떤 DB를 쓰든 같은 함수로 쿼리를 실행하고 데이터를 가져옴
- PDO는 데이터베이스 추상화를 제공하지 않음. SQL을 재작성하거나 없는 기능을 에뮬레이션하지 않음. 그런 기능이 필요하면 완전한 추상화 계층(ORM 등)을 사용해야 함
- 5.1부터 PHP에 포함됨

### mysql_* 확장 제거와 이전

> 원문: https://www.php.net/manual/en/changelog.mysql.php , https://www.php.net/manual/en/mysqlinfo.api.choosing.php

- 기존 `ext/mysql`(`mysql_connect()`, `mysql_query()` 등 `mysql_*` 함수)은 5.5에서 deprecated, 7.0에서 제거됨
- 주의(7.0): 5.6에서 `mysql_*`를 쓰는 레거시 코드는 7.0 이전 전에 PDO_MySQL 또는 mysqli로 바꿔야 함
- MySQL 연결 API 비교

| 항목 | ext/mysqli | PDO_MySQL |
| --- | --- | --- |
| 도입 버전 | 5.0 | 5.1 |
| 7.x·8.x 포함 | 예 | 예 |
| 개발 상태 | 활성 | 활성 |
| 신규 프로젝트 권장 | 예 | 예 |

- 두 확장의 전체 성능은 거의 같음. 확장 성능이 웹 요청 전체 실행 시간에서 차지하는 비중은 0.1% 수준인 경우가 많음

```php
<?php
// mysqli
$mysqli = new mysqli("example.com", "user", "password", "database");
$result = $mysqli->query("SELECT 'Hello, dear MySQL user!' AS _message FROM DUAL");
$row = $result->fetch_assoc();
echo htmlentities($row['_message']);

// PDO
$pdo = new PDO('mysql:host=example.com;dbname=database', 'user', 'password');
$statement = $pdo->query("SELECT 'Hello, dear MySQL user!' AS _message FROM DUAL");
$row = $statement->fetch(PDO::FETCH_ASSOC);
echo htmlentities($row['_message']);
```

### 설치

> 원문: https://www.php.net/manual/en/pdo.installation.php

- 기본 활성화. 컴파일 시 `--disable-pdo`로 비활성화 가능
- Unix
  - PDO와 PDO_SQLITE 드라이버는 기본 활성화. 사용할 DB의 PDO 드라이버를 활성화해야 할 수 있음
  - PDO를 공유 확장으로 빌드하면(권장하지 않음) 모든 PDO 드라이버는 PDO 이후에 로드되어야 함
  - 공유 모듈로 설치하면 php.ini에서 `extension=pdo` 줄 뒤에 DB별 드라이버를 나열해야 함. 정적 빌드면 생략

```
extension=pdo
```

- Windows
  - PDO는 기본 활성화. DB별 드라이버를 php.ini에서 필요에 따라 활성화

```
;extension=pdo_odbc
extension=pdo_sqlite
```

- php.ini 변경 후에는 PHP를 재시작해야 설정이 적용됨

### 연결과 연결 관리

> 원문: https://www.php.net/manual/en/pdo.connections.php

- 연결은 PDO 기본 클래스의 인스턴스를 생성해 맺음. 드라이버와 관계없이 항상 `PDO` 클래스 이름을 사용함
- 생성자는 DSN(데이터 소스 이름)과 선택적으로 사용자명·비밀번호를 받음

```php
<?php
$dbh = new PDO('mysql:host=localhost;dbname=test', $user, $pass);
?>
```

- 연결 에러가 있으면 `PDOException` 객체가 던져짐. 직접 잡아서 처리하거나 `set_exception_handler()`로 설정한 전역 예외 핸들러에 맡길 수 있음

```php
<?php
try {
    $dbh = new PDO('mysql:host=localhost;dbname=test', $user, $pass);
} catch (PDOException $e) {
    // attempt to retry the connection after some timeout for example
}
```

- 잡지 않은 예외는 fatal error가 되며 백트레이스에 연결 정보가 노출될 수 있음. 운영 서버에서는 `display_errors`를 `0`으로 설정해야 함
  - 5.6에서는 생성자 인자(비밀번호 포함)가 백트레이스에 그대로 찍힐 수 있으므로 특히 주의(`#[\SensitiveParameter]` 마스킹은 8.2+)
- 연결에 성공하면 PDO 인스턴스가 반환되고, 연결은 그 PDO 객체의 수명 동안 유지됨
- 연결을 닫으려면 객체에 대한 모든 참조를 제거해야 함. 객체를 담은 변수에 `null` 할당
  - `PDOStatement` 인스턴스 등 다른 참조도 함께 제거해야 함
  - 명시적으로 닫지 않으면 스크립트 종료 시 자동으로 닫힘

```php
<?php
$dbh = new PDO('mysql:host=localhost;dbname=test', $user, $pass);
// use the connection here
$sth = $dbh->query('SELECT * FROM foo');

// and now we're done; close it
$sth = null;
$dbh = null;
?>
```

#### 영구 연결

- 영구 연결은 스크립트 종료 시 닫히지 않고 캐시되어, 같은 자격 증명으로 연결을 요청하는 다른 스크립트가 재사용함. 연결 생성 오버헤드를 피할 수 있음

```php
<?php
$dbh = new PDO('mysql:host=localhost;dbname=test', $user, $pass, array(
    PDO::ATTR_PERSISTENT => true
));
?>
```

- 영구 연결을 쓰려면 PDO 생성자의 드라이버 옵션 배열에 `PDO::ATTR_PERSISTENT`를 설정해야 함. 생성 후 `PDO::setAttribute()`로 설정하면 드라이버가 영구 연결을 사용하지 않음
- PDO는 영구 연결 정리를 수행하지 않음. 임시 테이블, 잠금, 트랜잭션 등 이전 사용 상태가 남아 문제를 일으킬 수 있음(앞 문서의 "영구 DB 연결" 참고)
- PDO ODBC 드라이버를 쓰고 ODBC 라이브러리가 ODBC 커넥션 풀링을 지원하면(unixODBC, Windows 등) 영구 PDO 연결 대신 ODBC 풀링 계층에 맡기는 것이 권장됨

### PDO_MYSQL DSN

> 원문: https://www.php.net/manual/en/ref.pdo-mysql.connection.php

- DSN 접두어는 `mysql:`
- 구성 요소

| 요소 | 설명 |
| --- | --- |
| `host` | DB 서버 호스트명 |
| `port` | DB 서버 포트 |
| `dbname` | 데이터베이스 이름 |
| `unix_socket` | MySQL Unix 소켓(`host`/`port`와 함께 쓰지 않음) |
| `charset` | 문자 집합. 5.3.6 이전에는 무시되었음 |
| `user`, `password` | DSN 안의 사용자명·비밀번호(현재 문서 기준). 생성자 인자로 준 값이 우선함. 5.6/7.0에서는 생성자 인자로 전달하는 방식을 사용 |

```
mysql:host=localhost;dbname=testdb
```

```
mysql:host=localhost;port=3307;dbname=testdb
mysql:unix_socket=/tmp/mysql.sock;dbname=testdb
```

- Unix에서 호스트명이 `"localhost"`면 TCP가 아닌 도메인 소켓으로 연결함
  - libmysqlclient로 컴파일했으면 libmysqlclient의 컴파일 시 소켓 위치를 사용
  - mysqlnd로 컴파일했으면 `pdo_mysql.default_socket` 설정으로 기본 소켓 지정 가능
- 한글 처리를 위해 DSN에 `charset=utf8`(또는 `utf8mb4`)를 지정하는 것이 일반적임. `SET NAMES`를 쿼리로 실행하면 `PDO::quote()` 등 클라이언트 측 이스케이프가 문자 집합을 알지 못함

### PDO::__construct

> 원문: https://www.php.net/manual/en/pdo.construct.php

```php
public PDO::__construct(
    string $dsn,
    ?string $username = null,
    ?string $password = null,
    ?array $options = null
)
```

- DB 연결을 나타내는 PDO 인스턴스를 생성함
- `dsn` 지정 방법 3가지
  - 드라이버 호출: `dsn`에 전체 DSN 지정(일반적인 방식)
  - URI 호출: `uri:file:///path/to/dsnfile`처럼 DSN 문자열이 담긴 파일 위치 지정(8.5 deprecated)
  - 별칭: php.ini의 `pdo.dsn.<name>`에 정의한 이름 사용(.htaccess, httpd.conf가 아닌 php.ini에 정의해야 함)
- `options`: 드라이버별 연결 옵션 key=>value 배열
- 연결 실패 시 `PDO::ATTR_ERRMODE` 설정과 관계없이 항상 `PDOException`을 던짐

```php
<?php
$dsn = 'mysql:dbname=testdb;host=127.0.0.1';
$user = 'dbuser';
$password = 'dbpass';

$dbh = new PDO($dsn, $user, $password);

?>
```

### 트랜잭션과 auto-commit

> 원문: https://www.php.net/manual/en/pdo.transactions.php

- 트랜잭션은 원자성(Atomicity), 일관성(Consistency), 고립성(Isolation), 지속성(Durability), 즉 ACID를 제공함
  - 단계적으로 수행한 작업도 커밋하면 다른 연결의 간섭 없이 안전하게 적용된다고 보장함
  - 커밋 전이면 요청에 따라 자동으로 되돌릴 수 있어 에러 처리가 쉬워짐
- 트랜잭션은 보통 변경 사항을 모아 한 번에 적용하므로 업데이트 효율도 크게 높아짐
- 모든 DB가 트랜잭션을 지원하지는 않으므로 PDO는 연결을 처음 열 때 "auto-commit" 모드로 동작함
  - auto-commit 모드에서는 DB가 지원하면 쿼리마다 암묵적 트랜잭션이, 지원하지 않으면 트랜잭션 없이 실행됨
- 트랜잭션이 필요하면 `PDO::beginTransaction()`으로 시작함
  - 드라이버가 트랜잭션을 지원하지 않으면 에러 처리 설정과 관계없이 `PDOException`이 던져짐(항상 심각한 에러로 취급)
  - 트랜잭션 안에서는 코드 결과에 따라 `PDO::commit()` 또는 `PDO::rollBack()`으로 끝냄
- PDO는 드라이버 수준에서만 트랜잭션 지원을 확인함. 런타임 조건으로 트랜잭션을 쓸 수 없어도 DB 서버가 시작 요청을 받아들이면 `beginTransaction()`은 에러 없이 `true`를 반환함
  - 예: MySQL의 MyISAM 테이블
- DDL 문 암묵적 커밋
  - 일부 DB는 트랜잭션 안에서 `DROP TABLE`, `CREATE TABLE` 같은 DDL을 실행하면 암묵적으로 `COMMIT`을 수행함. 이전 변경 사항이 자동 커밋되어 롤백할 수 없음
  - MySQL, Oracle이 해당됨. 이런 DB에서는 트랜잭션 안에서 DDL을 실행하지 않는 것이 좋음

```php
<?php
$pdo->beginTransaction();

$pdo->exec("INSERT INTO users (name) VALUES ('Rasmus')");
$pdo->exec("CREATE TABLE test (id INT PRIMARY KEY)"); // Implicit COMMIT occurs here
$pdo->rollBack(); // This will NOT undo the INSERT/CREATE for MySQL or Oracle

?>
```

- 스크립트가 끝나거나 연결이 닫힐 때 진행 중인 트랜잭션이 있으면 PDO가 자동으로 롤백함(예상치 못한 종료 시 불일치 방지)
  - 자동 롤백은 `PDO::beginTransaction()`으로 시작한 트랜잭션에만 적용됨. 쿼리로 직접 트랜잭션을 시작하면 PDO가 알 수 없음

```php
<?php
try {
  $dbh = new PDO('odbc:SAMPLE', 'db2inst1', 'ibmdb2', 
      array(PDO::ATTR_PERSISTENT => true));
  echo "Connected\n";
} catch (Exception $e) {
  die("Unable to connect: " . $e->getMessage());
}

try {  
  $dbh->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

  $dbh->beginTransaction();
  $dbh->exec("insert into staff (id, first, last) values (23, 'Joe', 'Bloggs')");
  $dbh->exec("insert into salarychange (id, amount, changedate) 
      values (23, 50000, NOW())");
  $dbh->commit();
  
} catch (Exception $e) {
  $dbh->rollBack();
  echo "Failed: " . $e->getMessage();
}
?>
```

- 위 예제는 ID 23 신규 직원의 기본 정보와 급여를 기록함. `beginTransaction()`과 `commit()`으로 감싸 완료 전까지 다른 사람이 변경을 볼 수 없게 하고, 문제가 생기면 catch 블록에서 롤백함
- 트랜잭션 안에서 업데이트뿐 아니라 복잡한 조회 후 그 결과로 추가 갱신을 수행할 수도 있음

#### beginTransaction / commit / rollBack

> 원문: https://www.php.net/manual/en/pdo.begintransaction.php , https://www.php.net/manual/en/pdo.commit.php , https://www.php.net/manual/en/pdo.rollback.php

```php
public PDO::beginTransaction(): bool
public PDO::commit(): bool
public PDO::rollBack(): bool
```

- `beginTransaction`: auto-commit 모드를 끄고 트랜잭션 시작. 이미 트랜잭션 중이면 예외
- `commit`: 트랜잭션 커밋 후 auto-commit 모드로 복귀
- `rollBack`: 현재 트랜잭션 롤백 후 auto-commit 모드로 복귀. 활성 트랜잭션이 없으면 `PDOException`
- 트랜잭션 진행 여부는 `PDO::inTransaction()`(5.3.3+)으로 확인

```php
<?php
/* Begin a transaction, turning off autocommit */
$dbh->beginTransaction();

/* Insert multiple records on an all-or-nothing basis */
$sql = 'INSERT INTO fruit
    (name, colour, calories)
    VALUES (?, ?, ?)';

$sth = $dbh->prepare($sql);

foreach ($fruits as $fruit) {
    $sth->execute(array(
        $fruit->name,
        $fruit->colour,
        $fruit->calories,
    ));
}

/* Commit the changes */
$dbh->commit();

/* Database connection is now back in autocommit mode */
?>
```

### Prepared statements와 저장 프로시저

> 원문: https://www.php.net/manual/en/pdo.prepared-statements.php

- prepared statement는 애플리케이션이 실행하려는 SQL의 컴파일된 템플릿으로, 변수 파라미터로 내용을 바꿀 수 있음
- 두 가지 주요 이점
  - 쿼리를 한 번만 파싱(prepare)하고 같거나 다른 파라미터로 여러 번 실행 가능. DB가 실행 계획 분석·컴파일·최적화를 반복하지 않으므로 자원을 덜 쓰고 빠름
  - 파라미터에 따옴표를 붙일 필요 없음. 드라이버가 자동 처리함. prepared statement만 사용하면 SQL 인젝션이 발생하지 않음(단, 쿼리의 다른 부분을 이스케이프하지 않은 입력으로 조립하면 여전히 가능)
- prepared statement는 PDO가 지원하지 않는 드라이버를 위해 에뮬레이션하는 유일한 기능임
- 플레이스홀더는 이름 있는(`:name`) 방식과 위치 기반(`?`) 방식이 있으며, 한 쿼리에서 섞어 쓸 수 없음

```php
<?php
$stmt = $dbh->prepare("INSERT INTO REGISTRY (name, value) VALUES (:name, :value)");
$stmt->bindParam(':name', $name);
$stmt->bindParam(':value', $value);

// insert one row
$name = 'one';
$value = 1;
$stmt->execute();

// insert another row with different values
$name = 'two';
$value = 2;
$stmt->execute();
?>
```

```php
<?php
$stmt = $dbh->prepare("INSERT INTO REGISTRY (name, value) VALUES (?, ?)");
$stmt->bindParam(1, $name);
$stmt->bindParam(2, $value);

// insert one row
$name = 'one';
$value = 1;
$stmt->execute();

// insert another row with different values
$name = 'two';
$value = 2;
$stmt->execute();
?>
```

- 폼으로 받은 키 값으로 조회. 사용자 입력은 자동으로 인용 처리되어 SQL 인젝션 위험이 없음

```php
<?php
$stmt = $dbh->prepare("SELECT * FROM REGISTRY where name = ?");
$stmt->execute([$_GET['name']]);
foreach ($stmt as $row) {
  print_r($row);
}
?>
```

- 출력 파라미터가 있는 저장 프로시저 호출
  - 드라이버가 지원하면 입력뿐 아니라 출력 파라미터도 바인딩 가능. 보통 저장 프로시저 결과를 받는 데 사용
  - 바인딩 시 파라미터 최대 크기를 알아야 하며, 실제 값이 더 크면 에러

```php
<?php
$stmt = $dbh->prepare("CALL sp_returns_string(?)");
$stmt->bindParam(1, $return_value, PDO::PARAM_STR, 4000); 

// call the stored procedure
$stmt->execute();

print "procedure returned $return_value\n";
?>
```

- 입출력 파라미터: 'hello'를 전달하고 반환 시 프로시저 반환값으로 대체됨

```php
<?php
$stmt = $dbh->prepare("CALL sp_takes_string_returns_string(?)");
$value = 'hello';
$stmt->bindParam(1, $value, PDO::PARAM_STR|PDO::PARAM_INPUT_OUTPUT, 4000); 

// call the stored procedure
$stmt->execute();

print "procedure returned $value\n";
?>
```

- 잘못된 플레이스홀더 사용: 플레이스홀더는 값 전체 자리에 써야 함

```php
<?php
$stmt = $dbh->prepare("SELECT * FROM REGISTRY where name LIKE '%?%'");
$stmt->execute([$_GET['name']]);

// placeholder must be used in the place of the whole value
$stmt = $dbh->prepare("SELECT * FROM REGISTRY where name LIKE ?");
$stmt->execute(["%$_GET[name]%"]);
?>
```

- 테이블명·컬럼명·`ORDER BY` 방향 같은 식별자는 플레이스홀더로 바인딩할 수 없으므로 화이트리스트로 검증해야 함

### 에러와 에러 처리

> 원문: https://www.php.net/manual/en/pdo.error-handling.php

- PDO는 3가지 에러 처리 전략을 제공함

| 모드 | 동작 |
| --- | --- |
| `PDO::ERRMODE_SILENT` | 에러 코드만 설정. `errorCode()`/`errorInfo()`로 직접 확인해야 함. 8.0 이전(5.6/7.0)의 기본값 |
| `PDO::ERRMODE_WARNING` | 에러 코드 설정 + `E_WARNING` 발생. 흐름을 끊지 않고 문제를 보고 싶은 디버깅·테스트 용도 |
| `PDO::ERRMODE_EXCEPTION` | 에러 코드 설정 + `PDOException` 던짐. 8.0+ 기본값 |

- `ERRMODE_SILENT`
  - 구문 객체 호출에서 난 에러면 `PDOStatement::errorCode()`/`errorInfo()`, DB 객체 호출에서 난 에러면 `PDO::errorCode()`/`errorInfo()`로 확인
- `ERRMODE_EXCEPTION`
  - 에러 지점에서 스크립트를 "터뜨려" 문제 위치를 빨리 찾게 해 줌(예외로 스크립트가 종료되면 트랜잭션은 자동 롤백됨)
  - 전통적인 PHP 경고보다 에러 처리를 명확하게 구조화할 수 있고, silent 모드에서 매 호출 반환값을 확인하는 것보다 코드·중첩이 적음
- 주의(5.6/7.0): 기본값이 `ERRMODE_SILENT`이므로 명시적으로 설정하지 않으면 쿼리 실패가 조용히 `false` 반환으로 끝남. 연결 직후 `PDO::ATTR_ERRMODE`를 `ERRMODE_EXCEPTION`으로 설정하는 것이 일반적임
- PDO는 SQL-92 SQLSTATE 에러 코드 문자열로 표준화함. 드라이버가 네이티브 코드를 SQLSTATE로 매핑함
  - `PDO::errorCode()`: SQLSTATE 코드 하나 반환
  - `PDO::errorInfo()`: [SQLSTATE 코드, 드라이버별 에러 코드, 드라이버별 에러 메시지] 배열 반환
- `PDO::__construct()`는 `PDO::ATTR_ERRMODE` 설정과 관계없이 연결 실패 시 항상 `PDOException`을 던짐

```php
<?php
$dsn = 'mysql:dbname=testdb;host=127.0.0.1';
$user = 'dbuser';
$password = 'dbpass';

$dbh = new PDO($dsn, $user, $password);
$dbh->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

// This will cause PDO to throw a PDOException (when the table doesn't exist)
$dbh->query("SELECT wrongcolumn FROM wrongtable");
```

```
Fatal error: Uncaught PDOException: SQLSTATE[42S02]: Base table or view not found: 1146 Table 'testdb.wrongtable' doesn't exist in /tmp/pdo_test.php:10
Stack trace:
#0 /tmp/pdo_test.php(10): PDO->query('SELECT wrongcol...')
#1 {main}
  thrown in /tmp/pdo_test.php on line 10
```

- 생성자에서 에러 모드 설정

```php
<?php
$dsn = 'mysql:dbname=test;host=127.0.0.1';
$user = 'googleguy';
$password = 'googleguy';

$dbh = new PDO($dsn, $user, $password, array(PDO::ATTR_ERRMODE => PDO::ERRMODE_WARNING));

// This will cause PDO to throw an error of level E_WARNING instead of an exception (when the table doesn't exist)
$dbh->query("SELECT wrongcolumn FROM wrongtable");
```

```
Warning: PDO::query(): SQLSTATE[42S02]: Base table or view not found: 1146 Table 'test.wrongtable' doesn't exist in
/tmp/pdo_test.php on line 9
```

### PDOException

> 원문: https://www.php.net/manual/en/class.pdoexception.php

- PDO가 발생시킨 에러를 나타냄(5.1+). 직접 코드에서 `PDOException`을 던지면 안 됨
- `RuntimeException`을 상속함
- 속성
  - `errorInfo`: `PDO::errorInfo()` 또는 `PDOStatement::errorInfo()`에 해당하는 배열
  - `code`: SQLSTATE 에러 코드. `getCode()`로 접근. 문자열(예: `"42S02"`)일 수 있으므로 int로 가정하면 안 됨
- `getMessage()`, `getFile()`, `getLine()`, `getTrace()` 등은 `Exception`에서 상속

```php
<?php
try {
    $dbh = new PDO('mysql:host=localhost;dbname=test', $user, $pass);
    $dbh->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    $dbh->query("SELECT wrongcolumn FROM wrongtable");
} catch (PDOException $e) {
    // SQLSTATE 코드와 드라이버 에러 정보 확인
    echo $e->getCode();
    print_r($e->errorInfo);
}
```

- 위 예제는 정리용으로 작성한 것으로 원문 예제가 아님

### LOB (Large Objects)

> 원문: https://www.php.net/manual/en/pdo.lobs.php

- "큰" 데이터는 보통 4KB 이상(일부 DB는 32KB까지 문제없음). 텍스트일 수도 바이너리일 수도 있음
- `PDOStatement::bindParam()` 또는 `bindColumn()`에 `PDO::PARAM_LOB` 타입 코드를 사용함
- `PDO::PARAM_LOB`은 데이터를 스트림으로 매핑하므로 PHP Streams API(`fgets()`, `fread()`, `stream_get_contents()`)로 다룰 수 있음

```php
<?php
$db = new PDO('odbc:SAMPLE', 'db2inst1', 'ibmdb2');
$stmt = $db->prepare("select contenttype, imagedata from images where id=?");
$stmt->execute(array($_GET['id']));
$stmt->bindColumn(1, $type, PDO::PARAM_STR, 256);
$stmt->bindColumn(2, $lob, PDO::PARAM_LOB);
$stmt->fetch(PDO::FETCH_BOUND);

header("Content-Type: $type");
fpassthru($lob);
?>
```

- 파일 핸들을 PDO에 넘겨 LOB으로 삽입. PDO가 가능한 효율적인 방식으로 파일 내용을 DB로 보냄

```php
<?php
$db = new PDO('odbc:SAMPLE', 'db2inst1', 'ibmdb2');
$stmt = $db->prepare("insert into images (id, contenttype, imagedata) values (?, ?, ?)");
$id = get_new_id(); // some function to allocate a new ID

// assume that we are running as part of a file upload form
// You can find more information in the PHP documentation

$fp = fopen($_FILES['file']['tmp_name'], 'rb');

$stmt->bindParam(1, $id);
$stmt->bindParam(2, $_FILES['file']['type']);
$stmt->bindParam(3, $fp, PDO::PARAM_LOB);

$db->beginTransaction();
$stmt->execute();
$db->commit();
?>
```

- Oracle은 `EMPTY_BLOB() RETURNING imagedata INTO ?` 구문을 사용해야 하며, 반드시 트랜잭션 안에서 삽입해야 함. 그렇지 않으면 쿼리 실행 시 암묵적 커밋으로 길이 0인 LOB이 커밋됨

### PDO 클래스 주요 메서드

> 원문: https://www.php.net/manual/en/class.pdo.php

| 메서드 | 설명 |
| --- | --- |
| `__construct()` | DB 연결 PDO 인스턴스 생성 |
| `prepare()` | 실행할 구문을 준비하고 `PDOStatement` 반환 |
| `query()` | SQL을 준비·실행하고 결과 집합을 `PDOStatement`로 반환 |
| `exec()` | SQL을 실행하고 영향받은 행 수 반환 |
| `lastInsertId()` | 마지막으로 삽입된 행 ID 또는 시퀀스 값 반환 |
| `quote()` | 쿼리용으로 문자열을 인용·이스케이프 |
| `beginTransaction()` / `commit()` / `rollBack()` | 트랜잭션 제어 |
| `inTransaction()` | 트랜잭션 진행 여부 |
| `setAttribute()` / `getAttribute()` | 연결 속성 설정·조회 |
| `errorCode()` / `errorInfo()` | 마지막 작업의 SQLSTATE / 확장 에러 정보 |
| `getAvailableDrivers()` | 사용 가능한 PDO 드라이버 목록 |

#### PDO::prepare

> 원문: https://www.php.net/manual/en/pdo.prepare.php

```php
public PDO::prepare(string $query, array $options = []): PDOStatement|false
```

- `PDOStatement::execute()`로 실행할 SQL 구문을 준비하고 구문 객체를 반환함
- 0개 이상의 이름 있는(`:name`) 또는 위치 기반(`?`) 파라미터 마커를 포함할 수 있음. 둘을 섞을 수 없음
- 같은 이름의 마커를 여러 번 쓰는 것은 에뮬레이션 모드가 아니면 불가
- 파라미터 마커는 완전한 리터럴 값만 대표함. 리터럴 일부, 키워드, 식별자 등에는 쓸 수 없음
- 여러 번 실행할 쿼리는 `prepare()` + 반복 `execute()`가 성능상 유리함
- `options`: 반환되는 `PDOStatement`의 속성값(예: `PDO::ATTR_CURSOR`)
- 실패 시 `false` 또는 `PDOException`(에러 모드에 따라)

```php
<?php
/* Execute a prepared statement by passing an array of values */
$sql = 'SELECT name, colour, calories
    FROM fruit
    WHERE calories < :calories AND colour = :colour';
$sth = $dbh->prepare($sql, [PDO::ATTR_CURSOR => PDO::CURSOR_FWDONLY]);
$sth->execute(['calories' => 150, 'colour' => 'red']);
$red = $sth->fetchAll();
/* Array keys can be prefixed with colons ":" too (optional) */
$sth->execute([':calories' => 175, ':colour' => 'yellow']);
$yellow = $sth->fetchAll();
?>
```

#### PDO::query

> 원문: https://www.php.net/manual/en/pdo.query.php

```php
public PDO::query(string $query, ?int $fetchMode = null, mixed ...$fetchModeArgs): PDOStatement|false
```

- SQL 구문을 한 번에 준비·실행하고 `PDOStatement`로 반환함
- 여러 번 실행할 쿼리는 `prepare()`가 더 효율적임
- 결과 집합을 다 가져오기 전에 다음 `query()`를 호출하면 실패할 수 있음. `PDOStatement::closeCursor()`로 자원을 해제한 뒤 호출
- 플레이스홀더가 있으면 `prepare()`와 `execute()`를 따로 써야 함
- `fetchMode`를 넘기면 반환된 구문에 `setFetchMode()`를 호출한 것과 같음

```php
<?php
$sql = 'SELECT name, color, calories FROM fruit ORDER BY name';
foreach ($conn->query($sql) as $row) {
    print $row['name'] . "\t";
    print $row['color'] . "\t";
    print $row['calories'] . "\n";
}
?>
```

```
apple   red     150
banana  yellow  250
kiwi    brown   75
lemon   yellow  25
orange  orange  300
pear    green   150
watermelon      pink    90
```

#### PDO::exec

> 원문: https://www.php.net/manual/en/pdo.exec.php

```php
public PDO::exec(string $statement): int|false
```

- SQL 구문을 실행하고 영향받은 행 수를 반환함
- `SELECT` 결과를 반환하지 않음. 결과가 필요한 `SELECT`는 `query()`, 반복 실행은 `prepare()` 사용
- 영향받은 행이 없으면 `0`을 반환하므로 `false`와 구분하려면 `===` 사용

```php
<?php
$db->exec() or die(print_r($db->errorInfo(), true)); // incorrect
?>
```

- 위 코드는 0행에 영향을 준 정상 실행도 `die()`로 처리하므로 잘못된 사용임

```php
<?php
$dbh = new PDO('odbc:sample', 'db2inst1', 'ibmdb2');

/* Delete all rows from the FRUIT table */
$count = $dbh->exec("DELETE FROM fruit");

/* Return number of rows that were deleted */
print "Deleted $count rows.\n";
?>
```

#### PDO::lastInsertId

> 원문: https://www.php.net/manual/en/pdo.lastinsertid.php

```php
public PDO::lastInsertId(?string $name = null): string|false
```

- 마지막으로 삽입된 행의 ID, 또는 드라이버에 따라 시퀀스 객체의 마지막 값을 반환함(예: PDO_PGSQL은 `name`에 시퀀스 이름 지정)
- 반환값은 문자열
- DB가 auto-increment나 시퀀스 개념을 지원하지 않을 수 있어 드라이버 간 의미 있는 결과를 보장하지 않음
- 드라이버가 지원하지 않으면 `IM001` SQLSTATE 발생
- MySQL에서는 트랜잭션 안이라면 `commit()` 전에 호출해야 함

#### PDO::quote

> 원문: https://www.php.net/manual/en/pdo.quote.php

```php
public PDO::quote(string $string, int $type = PDO::PARAM_STR): string|false
```

- 입력 문자열을 따옴표로 감싸고 내부 특수문자를 드라이버에 맞게 이스케이프함
- SQL 조립에 쓰기보다 바인딩 파라미터를 사용하는 `PDO::prepare()`가 강력히 권장됨(이식성, 편의성, SQL 인젝션 면역, 대개 더 빠름)
- 모든 드라이버가 구현하지는 않음(특히 PDO_ODBC)
- 문자 집합이 서버 수준 또는 연결 자체(드라이버에 따라 DSN `charset`)에 설정되어 있어야 `quote()`에 반영됨

```php
<?php
$conn = new PDO('sqlite:/home/lynn/music.sql3');

/* Simple string */
$string = 'Nice';
print "Unquoted string: $string\n";
print "Quoted string: " . $conn->quote($string) . "\n";
?>
```

```
Unquoted string: Nice
Quoted string: 'Nice'
```

#### PDO::setAttribute

> 원문: https://www.php.net/manual/en/pdo.setattribute.php

```php
public PDO::setAttribute(int $attribute, mixed $value): bool
```

- DB 핸들에 속성을 설정함. 일부 드라이버는 드라이버별 속성을 추가로 사용하며, 드라이버별 속성을 다른 드라이버에 쓰면 안 됨

| 속성 | 값 |
| --- | --- |
| `PDO::ATTR_CASE` | 컬럼명 대소문자: `CASE_LOWER`, `CASE_NATURAL`(드라이버가 반환한 그대로), `CASE_UPPER` |
| `PDO::ATTR_ERRMODE` | 에러 보고 모드: `ERRMODE_SILENT`, `ERRMODE_WARNING`, `ERRMODE_EXCEPTION` |
| `PDO::ATTR_ORACLE_NULLS` | `null`·빈 문자열 변환(모든 드라이버): `NULL_NATURAL`, `NULL_EMPTY_STRING`(빈 문자열 → `null`), `NULL_TO_STRING`(`null` → 빈 문자열) |
| `PDO::ATTR_STRINGIFY_FETCHES` | 가져온 값(`null` 제외)을 문자열로 변환할지 여부(bool) |
| `PDO::ATTR_STATEMENT_CLASS` | `PDOStatement`를 상속한 사용자 구문 클래스 지정. `array(classname, array(ctor_args))`. 영구 연결에서는 사용 불가 |
| `PDO::ATTR_TIMEOUT` | 타임아웃(초). 드라이버마다 의미가 다름 |
| `PDO::ATTR_AUTOCOMMIT` | 구문마다 자동 커밋 여부(OCI, Firebird, MySQL) |
| `PDO::ATTR_EMULATE_PREPARES` | prepared statement 에뮬레이션 활성화 여부(OCI, Firebird, MySQL). 네이티브 준비에 실패하면 항상 에뮬레이션으로 대체 |
| `PDO::MYSQL_ATTR_USE_BUFFERED_QUERY` | 버퍼드 쿼리 사용 여부(MySQL 전용, 기본 `true`) |
| `PDO::ATTR_DEFAULT_FETCH_MODE` | 기본 fetch 모드 |

- MySQL 드라이버는 `ATTR_EMULATE_PREPARES`의 기본값이 `true`(에뮬레이션)임. 이 경우 5.6/7.0에서 숫자 컬럼도 문자열로 반환되는 경우가 많음(mysqlnd + 에뮬레이션 끄기 시 네이티브 타입 반환)

```php
<?php
$dbh = new PDO('mysql:host=localhost;dbname=test;charset=utf8', $user, $pass, array(
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
));
```

- 위 예제는 정리용으로 작성한 것으로 원문 예제가 아님

### PDOStatement 주요 메서드

> 원문: https://www.php.net/manual/en/class.pdostatement.php

- 준비된 구문을 나타내며, 실행 후에는 연관된 결과 집합을 나타냄
- `Traversable`을 구현하므로 `foreach`로 결과 행을 순회할 수 있음
- `queryString` 속성에 사용된 쿼리 문자열이 담김

| 메서드 | 설명 |
| --- | --- |
| `execute()` | 준비된 구문 실행 |
| `bindParam()` | 변수를 참조로 바인딩(실행 시점 값 사용) |
| `bindValue()` | 값을 바인딩(호출 시점 값 사용) |
| `bindColumn()` | 결과 컬럼을 PHP 변수에 바인딩 |
| `fetch()` | 다음 행 가져오기 |
| `fetchAll()` | 남은 모든 행을 배열로 |
| `fetchColumn()` | 다음 행의 한 컬럼 값 |
| `fetchObject()` | 다음 행을 객체로 |
| `rowCount()` | 마지막 DELETE/INSERT/UPDATE가 영향 준 행 수 |
| `columnCount()` | 결과 집합의 컬럼 수 |
| `closeCursor()` | 커서를 닫아 구문을 다시 실행할 수 있게 함 |
| `setFetchMode()` | 이 구문의 기본 fetch 모드 설정 |
| `errorCode()` / `errorInfo()` | 이 구문 작업의 에러 정보 |

#### execute

> 원문: https://www.php.net/manual/en/pdostatement.execute.php

```php
public PDOStatement::execute(?array $params = null): bool
```

- 준비된 구문을 실행함
- 파라미터 마커가 있으면 다음 중 하나를 해야 함
  - `bindParam()`으로 변수 바인딩, 또는 `bindValue()`로 값 바인딩
  - `params`에 입력 전용 파라미터 값 배열 전달. 이 경우 모든 값은 `PDO::PARAM_STR`로 취급됨
- `params`로 값을 넘기면 이전에 바인딩한 값을 대체함. 배열 원소 수가 마커 수보다 많으면 에러
- 성공 시 `true`, 실패 시 `false`

```php
<?php
/* Execute a prepared statement by binding a variable and value */
$calories = 150;
$colour = 'gre';
$sth = $dbh->prepare('SELECT name, colour, calories
    FROM fruit
    WHERE calories < :calories AND colour LIKE :colour');
$sth->bindParam('calories', $calories, PDO::PARAM_INT);
/* Names can be prefixed with colons ":" too (optional) */
$sth->bindValue(':colour', "%$colour%");
$sth->execute();
?>
```

#### bindParam / bindValue

> 원문: https://www.php.net/manual/en/pdostatement.bindparam.php , https://www.php.net/manual/en/pdostatement.bindvalue.php

```php
public PDOStatement::bindParam(
    string|int $param,
    mixed &$var,
    int $type = PDO::PARAM_STR,
    int $maxLength = 0,
    mixed $driverOptions = null
): bool
public PDOStatement::bindValue(string|int $param, mixed $value, int $type = PDO::PARAM_STR): bool
```

- `param`: 이름 있는 마커면 `:name` 형태(콜론 생략 가능), 위치 기반이면 1부터 시작하는 위치
- `bindParam`: 변수를 참조로 바인딩하며 `execute()` 호출 시점에 평가됨. 출력·입출력 파라미터(저장 프로시저)에 사용 가능. `maxLength`는 출력 파라미터 크기
- `bindValue`: 호출 시점의 값을 바인딩함. 루프 안에서 값을 바꿔 바인딩하거나 리터럴을 넘길 때 적합
- `type`: `PDO::PARAM_*` 상수

| 상수 | 의미 |
| --- | --- |
| `PDO::PARAM_NULL` | SQL NULL |
| `PDO::PARAM_BOOL` | 불리언 |
| `PDO::PARAM_INT` | SQL INTEGER |
| `PDO::PARAM_STR` | SQL CHAR, VARCHAR 등 문자열 |
| `PDO::PARAM_LOB` | 큰 객체(스트림) |
| `PDO::PARAM_INPUT_OUTPUT` | 입출력 파라미터임을 나타내는 플래그(OR 결합) |

- 에뮬레이션 모드에서 `LIMIT ?` 같은 정수 자리에 `execute([...])`로 값을 넘기면 문자열로 인용되어 MySQL 문법 에러가 날 수 있음. `bindValue(..., PDO::PARAM_INT)`를 사용해야 함

```php
<?php
/* Execute a prepared statement by binding PHP variables */
$calories = 150;
$colour = 'red';
$sth = $dbh->prepare('SELECT name, colour, calories
    FROM fruit
    WHERE calories < :calories AND colour = :colour');
$sth->bindParam('calories', $calories, PDO::PARAM_INT);
/* Names can be prefixed with colons ":" too (optional) */
$sth->bindParam(':colour', $colour, PDO::PARAM_STR);
$sth->execute();
?>
```

```php
<?php
/* Execute a prepared statement by binding PHP variables */
$calories = 150;
$colour = 'red';
$sth = $dbh->prepare('SELECT name, colour, calories
    FROM fruit
    WHERE calories < :calories AND colour = :colour');
/* Sets a parameter value using its name */
$sth->bindValue('calories', $calories, PDO::PARAM_INT);
/* Optionally, parameter names can also be prefixed with colons ":" */
$sth->bindValue(':colour', $colour, PDO::PARAM_STR);
$sth->execute();
?>
```

#### fetch와 fetch 모드

> 원문: https://www.php.net/manual/en/pdostatement.fetch.php

```php
public PDOStatement::fetch(
    int $mode = PDO::FETCH_DEFAULT,
    int $cursorOrientation = PDO::FETCH_ORI_NEXT,
    int $cursorOffset = 0
): mixed
```

- 결과 집합에서 다음 행을 가져옴. 실패하거나 더 이상 행이 없으면 `false`
- `mode` 기본값은 `PDO::ATTR_DEFAULT_FETCH_MODE`(기본 `PDO::FETCH_BOTH`). `PDO::FETCH_DEFAULT` 상수는 8.x 표기이며 5.6/7.0에서는 인자 생략으로 같은 효과

| 모드 | 반환 |
| --- | --- |
| `PDO::FETCH_ASSOC` | 컬럼명을 키로 하는 배열 |
| `PDO::FETCH_NUM` | 0부터 시작하는 컬럼 번호를 키로 하는 배열 |
| `PDO::FETCH_BOTH` | 컬럼명과 번호를 모두 키로 하는 배열(기본) |
| `PDO::FETCH_NAMED` | `FETCH_ASSOC`과 같되 같은 이름 컬럼이 여러 개면 값 배열 |
| `PDO::FETCH_OBJ` | 컬럼명을 속성으로 가진 `stdClass` 객체 |
| `PDO::FETCH_CLASS` | 지정 클래스의 새 인스턴스. 생성자 호출 전에 속성을 채움(`PDO::FETCH_PROPS_LATE`로 순서 변경) |
| `PDO::FETCH_INTO` | 기존 인스턴스의 속성을 갱신 |
| `PDO::FETCH_BOUND` | `true`를 반환하고 `bindColumn()`으로 바인딩한 변수에 값 할당 |
| `PDO::FETCH_LAZY` | `FETCH_BOTH` + `FETCH_OBJ`. 접근 시 속성을 만드는 `PDORow` 객체 |

- `cursorOrientation`: 스크롤 가능한 커서에서 가져올 행. `PDO::FETCH_ORI_*` 상수. 스크롤 커서를 쓰려면 `prepare()` 시 `PDO::ATTR_CURSOR`를 `PDO::CURSOR_SCROLL`로 설정
- `cursorOffset`: `FETCH_ORI_ABS`면 절대 행 번호, `FETCH_ORI_REL`이면 상대 위치

```php
<?php
$db = new PDO('sqlite::memory:');
$db->exec("CREATE TABLE fruit (name VARCHAR(100), colour VARCHAR(100))");
$db->exec("INSERT INTO fruit (name, colour) VALUES
                             ('apple', 'red'),
                             ('banana', 'yellow'),
                             ('orange', 'orange'),
                             ('kiwi', 'green')");

$sth = $db->prepare("SELECT name, colour FROM fruit");
$sth->execute();

/* Exercise PDOStatement::fetch styles */
echo "PDO::FETCH_ASSOC: ";
echo "Return next row as an array indexed by column name\n";
$result = $sth->fetch(PDO::FETCH_ASSOC);
var_dump($result);
echo "\n";

echo "PDO::FETCH_BOTH: ";
echo "Return next row as an array indexed by both column name and number\n";
$result = $sth->fetch(PDO::FETCH_BOTH);
var_dump($result);
echo "\n";

echo "PDO::FETCH_LAZY: ";
echo "Return next row as a PDORow object with column names as properties\n";
$result = $sth->fetch(PDO::FETCH_LAZY);
var_dump($result);
echo "\n";

echo "PDO::FETCH_OBJ: ";
echo "Return next row as an stdClass object with column names as properties\n";
$result = $sth->fetch(PDO::FETCH_OBJ);
var_dump($result);
echo "\n";
?>
```

```
PDO::FETCH_ASSOC: Return next row as an array indexed by column name
array(2) {
  ["name"]=>
  string(5) "apple"
  ["colour"]=>
  string(3) "red"
}

PDO::FETCH_BOTH: Return next row as an array indexed by both column name and number
array(4) {
  ["name"]=>
  string(6) "banana"
  [0]=>
  string(6) "banana"
  ["colour"]=>
  string(6) "yellow"
  [1]=>
  string(6) "yellow"
}

PDO::FETCH_LAZY: Return next row as a PDORow object with column names as properties
object(PDORow)#3 (3) {
  ["queryString"]=>
  string(30) "SELECT name, colour FROM fruit"
  ["name"]=>
  string(6) "orange"
  ["colour"]=>
  string(6) "orange"
}

PDO::FETCH_OBJ: Return next row as an stdClass object with column names as properties
object(stdClass)#4 (2) {
  ["name"]=>
  string(4) "kiwi"
  ["colour"]=>
  string(5) "green"
}
```

#### fetchAll

> 원문: https://www.php.net/manual/en/pdostatement.fetchall.php

```php
public PDOStatement::fetchAll(int $mode = PDO::FETCH_DEFAULT, mixed ...$args): array
```

- 결과 집합에 남은 모든 행을 담은 배열을 반환함. 결과가 0건이면 빈 배열
  - 5.6/7.0에서는 실패 시 `false`를 반환할 수 있음(8.0+는 항상 배열)
- 추가 모드
  - `PDO::FETCH_COLUMN`: 한 컬럼의 값만 배열로. `column` 인자로 0부터 시작하는 컬럼 지정
  - `PDO::FETCH_UNIQUE`: SQL 컬럼 목록 첫 번째 컬럼 값을 결과 배열 키로 사용(값이 유일해야 함)
  - `PDO::FETCH_GROUP`: 첫 번째 컬럼 값으로 그룹화한 3차원 배열. `FETCH_COLUMN`과 OR 결합하면 2차원
  - `PDO::FETCH_CLASS`: 지정 클래스 인스턴스 배열(`class`, `constructorArgs`)
  - `PDO::FETCH_FUNC`: 각 행의 컬럼을 인자로 콜백을 호출한 결과 배열
- 큰 결과 집합을 한꺼번에 가져오면 시스템·네트워크 자원 부담이 큼. `WHERE`, `ORDER BY` 등으로 DB에서 먼저 줄이는 것이 좋음

```php
<?php
$sth = $dbh->prepare("SELECT name, colour FROM fruit");
$sth->execute();

/* Fetch all of the remaining rows in the result set */
print "Fetch all of the remaining rows in the result set:\n";
$result = $sth->fetchAll();
print_r($result);
?>
```

```
Fetch all of the remaining rows in the result set:
Array
(
    [0] => Array
        (
            [name] => apple
            [0] => apple
            [colour] => red
            [1] => red
        )

    [1] => Array
        (
            [name] => pear
            [0] => pear
            [colour] => green
            [1] => green
        )

    [2] => Array
        (
            [name] => watermelon
            [0] => watermelon
            [colour] => pink
            [1] => pink
        )

)
```

```php
<?php
$sth = $dbh->prepare("SELECT name, colour FROM fruit");
$sth->execute();

/* Fetch all of the values of the first column */
$result = $sth->fetchAll(PDO::FETCH_COLUMN, 0);
var_dump($result);
?>
```

#### fetchColumn

> 원문: https://www.php.net/manual/en/pdostatement.fetchcolumn.php

```php
public PDOStatement::fetchColumn(int $column = 0): mixed
```

- 결과 집합의 다음 행에서 한 컬럼 값을 반환함. 더 이상 행이 없으면 `false`
- 같은 행에서 다른 컬럼을 가져오는 용도가 아님(호출할 때마다 다음 행으로 이동)
- 불리언 컬럼 값이 `false`면 행 없음과 구분할 수 없으므로 주의
- `COUNT(*)` 같은 단일 값 조회에 편리함

```php
<?php
$sth = $dbh->prepare("SELECT name, colour FROM fruit");
$sth->execute();

print "Fetch the first column from the first row in the result set:\n";
$result = $sth->fetchColumn();
print "name = $result\n";

print "Fetch the second column from the second row in the result set:\n";
$result = $sth->fetchColumn(1);
print "colour = $result\n";
?>
```

```
Fetch the first column from the first row in the result set:
name = lemon
Fetch the second column from the second row in the result set:
colour = red
```

#### rowCount

> 원문: https://www.php.net/manual/en/pdostatement.rowcount.php

```php
public PDOStatement::rowCount(): int
```

- 해당 `PDOStatement`가 마지막으로 실행한 DELETE, INSERT, UPDATE가 영향 준 행 수를 반환함
- `SELECT`처럼 결과 집합을 만드는 구문에서는 동작이 정의되지 않으며 드라이버마다 다름
  - MySQL 버퍼드 모드처럼 행 수를 반환하는 경우도 있지만 이식성 있는 코드에서 의존하면 안 됨. `SELECT COUNT(*)`를 사용
- MySQL UPDATE에서는 값이 실제로 바뀐 행만 셈(같은 값으로 갱신한 행은 0)

```php
<?php
/* Delete all rows from the FRUIT table */
$del = $dbh->prepare('DELETE FROM fruit');
$del->execute();

/* Return number of rows that were deleted */
print "Return number of rows that were deleted:\n";
$count = $del->rowCount();
print "Deleted $count rows.\n";
?>
```

```
Return number of rows that were deleted:
Deleted 9 rows.
```

#### closeCursor

> 원문: https://www.php.net/manual/en/pdostatement.closecursor.php

```php
public PDOStatement::closeCursor(): bool
```

- 서버 연결을 해제해 다른 SQL 구문을 실행할 수 있게 하되, 구문은 다시 실행 가능한 상태로 둠
- 이전에 실행한 `PDOStatement`에 아직 가져오지 않은 행이 있으면 다른 `PDOStatement`를 실행할 수 없는 드라이버에서 유용함
- 버퍼드 쿼리를 끈 MySQL(`MYSQL_ATTR_USE_BUFFERED_QUERY = false`)에서 결과를 끝까지 읽지 않고 다음 쿼리를 실행하면 "Cannot execute queries while other unbuffered queries are active" 에러가 날 수 있음

```php
<?php
/* Create a PDOStatement object */
$stmt = $dbh->prepare('SELECT foo FROM bar');

/* Create a second PDOStatement object */
$otherStmt = $dbh->prepare('SELECT foobaz FROM foobar');

/* Execute the first statement */
$stmt->execute();

/* Fetch only the first row from the results */
$stmt->fetch();

/* The following call to closeCursor() may be required by some drivers */
$stmt->closeCursor();

/* Now we can execute the second statement */
$otherStmt->execute();
?>
```
