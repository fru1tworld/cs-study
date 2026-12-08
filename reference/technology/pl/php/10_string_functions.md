# PHP 문자열 함수

## 문자열 함수 (Strings)

> 원문: https://www.php.net/manual/en/book.strings.php , https://www.php.net/manual/en/ref.strings.php

- 문자열 조작 함수 모음. 별도 설치 없이 코어에 포함됨
- 함수 레퍼런스 전체가 아니라 실무에서 자주 쓰는 함수만 정리함
- 시그니처는 현재 매뉴얼(8.x) 표기를 따르되, 5.6/7.0에는 스칼라 타입 선언·union 타입이 없으므로 "인자 의미" 위주로 읽으면 됨
- 대부분의 문자열 함수는 바이트 단위로 동작함. UTF-8 한글처럼 멀티바이트 문자는 아래 mbstring 함수를 사용해야 함
- 위치를 반환하는 함수(`strpos` 계열)는 0과 `false`를 구분하기 위해 반드시 `===`/`!==`로 비교해야 함

### 함수 요약표

| 분류 | 함수 |
| --- | --- |
| 길이·검색 | `strlen`, `strpos`, `stripos`, `strrpos`, `strstr`, `substr_count` |
| 추출·치환 | `substr`, `str_replace`, `str_split`, `explode`, `implode` |
| 포맷 | `sprintf`, `printf`, `number_format`, `str_pad`, `str_repeat`, `wordwrap` |
| 공백 제거 | `trim`, `ltrim`, `rtrim` |
| 대소문자 | `strtolower`, `strtoupper`, `ucfirst`, `lcfirst`, `ucwords` |
| 비교 | `strcmp`, `strcasecmp`, `strncmp`, `strncasecmp`, `strnatcmp`, `strnatcasecmp` |
| HTML·이스케이프 | `nl2br`, `htmlspecialchars`, `htmlentities`, `html_entity_decode`, `addslashes`, `stripslashes`, `strip_tags` |
| 해시 | `md5`, `sha1`, `crc32` |
| 기타 | `strrev`, `str_word_count` |
| 8.0+ | `str_contains`, `str_starts_with`, `str_ends_with` |

### strlen

> 원문: https://www.php.net/manual/en/function.strlen.php

```php
strlen(string $string): int
```

- 주어진 문자열의 길이를 바이트 단위로 반환함
- UTF-8 한글 1글자는 3바이트이므로 글자 수가 필요하면 `mb_strlen()` 사용

```php
<?php
$str = 'abcdef';
echo strlen($str), PHP_EOL; // 6

$str = ' ab cd ';
echo strlen($str), PHP_EOL; // 7
?>
```

### strpos / stripos / strrpos

> 원문: https://www.php.net/manual/en/function.strpos.php , https://www.php.net/manual/en/function.stripos.php , https://www.php.net/manual/en/function.strrpos.php

```php
strpos(string $haystack, string $needle, int $offset = 0): int|false
stripos(string $haystack, string $needle, int $offset = 0): int|false
strrpos(string $haystack, string $needle, int $offset = 0): int|false
```

- `strpos`: `haystack`에서 `needle`이 처음 나타나는 위치를 반환함
- `stripos`: `strpos`의 대소문자 구분 없는 버전(5.0+)
- `strrpos`: 마지막으로 나타나는 위치를 반환함
- 반환 위치는 `offset`과 무관하게 `haystack` 시작 기준이며 0부터 시작함. 못 찾으면 `false`
- 0도 `false`로 평가되므로 반드시 `===`로 검사해야 함
- 버전 차이
  - `strpos`/`stripos`의 음수 `offset`은 7.1+. 5.6/7.0에서 `strrpos`는 음수 `offset`(끝에서부터 검색)을 이미 지원함
  - 5.6/7.0에서 `needle`이 문자열이 아니면 정수로 변환해 문자의 서수 값으로 취급함(7.3 deprecated, 8.0 제거)
  - 빈 문자열 `needle`은 8.0+에서만 허용. 5.6/7.0에서는 경고와 함께 `false`

```php
<?php
$mystring = 'abc';
$findme   = 'a';
$pos = strpos($mystring, $findme);

// Note our use of ===.  Simply == would not work as expected
// because the position of 'a' was the 0th (first) character.
if ($pos === false) {
    echo "The string '$findme' was not found in the string '$mystring'";
} else {
    echo "The string '$findme' was found in the string '$mystring'";
    echo " and exists at position $pos";
}
?>
```

### strstr

> 원문: https://www.php.net/manual/en/function.strstr.php

```php
strstr(string $haystack, string $needle, bool $before_needle = false): string|false
```

- `needle`이 처음 나타나는 위치부터 끝까지의 부분 문자열을 반환함. 없으면 `false`
- `before_needle`이 `true`면 `needle` 앞부분을 반환함(5.3+)
- 대소문자 무시 버전은 `stristr()`
- 존재 여부만 확인할 때는 더 빠르고 메모리를 덜 쓰는 `strpos()` 권장

```php
<?php
$email  = 'name@example.com';
$domain = strstr($email, '@');
echo $domain, PHP_EOL; // prints @example.com

$user = strstr($email, '@', true);
echo $user, PHP_EOL; // prints name
?>
```

### substr

> 원문: https://www.php.net/manual/en/function.substr.php

```php
substr(string $string, int $offset, ?int $length = null): string
```

- `offset`과 `length`로 지정한 부분 문자열을 반환함
- `offset`이 음수면 끝에서부터 셈. `length`가 음수면 끝에서 그만큼 제외함
- 버전 차이
  - 5.6/7.0: 실패 시(예: `offset`이 문자열 길이보다 큰 경우) `false` 반환. 8.0+는 빈 문자열 반환
  - 5.6/7.0: `length`에 `null`을 명시하면 빈 문자열을 반환함. 8.0+는 끝까지 반환

```php
<?php
echo substr('abcdef', 1), PHP_EOL;     // bcdef
echo substr("abcdef", 1, null), PHP_EOL; // bcdef; prior to PHP 8.0.0, empty string was returned
echo substr('abcdef', 1, 3), PHP_EOL;  // bcd
echo substr('abcdef', 0, 4), PHP_EOL;  // abcd
echo substr('abcdef', 0, 8), PHP_EOL;  // abcdef
echo substr('abcdef', -1, 1), PHP_EOL; // f

// Accessing single characters in a string
// can also be achieved using "square brackets"
$string = 'abcdef';
echo $string[0], PHP_EOL;                 // a
echo $string[3], PHP_EOL;                 // d
echo $string[strlen($string)-1], PHP_EOL; // f

?>
```

### substr_count

> 원문: https://www.php.net/manual/en/function.substr-count.php

```php
substr_count(string $haystack, string $needle, int $offset = 0, ?int $length = null): int
```

- `haystack`에서 `needle`이 나타나는 횟수를 반환함. 대소문자 구분
- 겹치는 부분 문자열은 세지 않음
- 음수 `offset`/`length`는 7.1+

```php
<?php
$text = 'This is a test';
echo strlen($text), PHP_EOL; // 14

echo substr_count($text, 'is'), PHP_EOL; // 2

// the string is reduced to 's is a test', so it prints 1
echo substr_count($text, 'is', 3), PHP_EOL;

// the text is reduced to 's i', so it prints 0
echo substr_count($text, 'is', 3, 3), PHP_EOL;

// prints only 1, because it doesn't count overlapped substrings
$text2 = 'gcdgcdgcd';
echo substr_count($text2, 'gcdgcd'), PHP_EOL;
?>
```

### str_replace

> 원문: https://www.php.net/manual/en/function.str-replace.php

```php
str_replace(
    array|string $search,
    array|string $replace,
    string|array $subject,
    int &$count = null
): string|array
```

- `subject`에서 `search`를 모두 `replace`로 치환한 문자열(또는 배열)을 반환함
- `search`와 `replace`가 배열이면 대응하는 값끼리 치환함. `replace` 원소가 부족하면 빈 문자열로 치환
- `search`가 배열이고 `replace`가 문자열이면 모든 `search` 값을 그 문자열로 치환
- `subject`가 배열이면 모든 원소에 대해 치환하고 배열을 반환
- `count`에 치환 횟수가 담김
- 대소문자 무시 버전은 `str_ireplace()`. 패턴 기반 치환은 `preg_replace()`
- 배열 치환은 왼쪽에서 오른쪽으로 순서대로 적용되므로, 앞에서 치환한 값이 뒤에서 다시 치환될 수 있음

```php
<?php
// Provides: <body text='black'>
$bodytag = str_replace("%body%", "black", "<body text='%body%'>");
echo $bodytag, PHP_EOL;

// Provides: Hll Wrld f PHP
$vowels = array("a", "e", "i", "o", "u", "A", "E", "I", "O", "U");
$onlyconsonants = str_replace($vowels, "", "Hello World of PHP");
echo $onlyconsonants, PHP_EOL;

// Provides: You should eat pizza, beer, and ice cream every day
$phrase  = "You should eat fruits, vegetables, and fiber every day.";
$healthy = array("fruits", "vegetables", "fiber");
$yummy   = array("pizza", "beer", "ice cream");

$newphrase = str_replace($healthy, $yummy, $phrase);
echo $newphrase, PHP_EOL;

// Provides: 2
$str = str_replace("ll", "", "good golly miss molly!", $count);
echo $count, PHP_EOL;
?>
```

```php
<?php
// Outputs F because A is replaced with B, then B is replaced with C, and so on...
// Finally E is replaced with F, because of left to right replacements.
$search  = array('A', 'B', 'C', 'D', 'E');
$replace = array('B', 'C', 'D', 'E', 'F');
$subject = 'A';
echo str_replace($search, $replace, $subject), PHP_EOL;
?>
```

### sprintf / printf

> 원문: https://www.php.net/manual/en/function.sprintf.php , https://www.php.net/manual/en/function.printf.php

```php
sprintf(string $format, mixed ...$values): string
printf(string $format, mixed ...$values): int
```

- `sprintf`: 포맷 문자열에 따라 만든 문자열을 반환함
- `printf`: 포맷한 결과를 출력하고 출력한 바이트 길이를 반환함
- 5.6/7.0: 실패 시 `false` 반환(8.0+는 예외)
- 변환 명세 형식: `%[argnum$][flags][width][.precision]specifier`
  - `argnum$`: 몇 번째 인자를 사용할지 지정(예: `%1$s`)
  - flags: `-`(왼쪽 정렬), `+`(양수에 `+` 표시), 공백(기본 패딩), `0`(숫자 왼쪽을 0으로 채움), `'`문자(지정 문자로 패딩)
  - width: 최소 문자 수
  - precision: `e`/`E`/`f`/`F`는 소수점 이하 자릿수(기본 6), `g`/`G`는 최대 유효 자릿수, `s`는 최대 문자 수

| 지정자 | 의미 |
| --- | --- |
| `%` | `%` 문자 그대로. 인자 불필요 |
| `b` | 정수를 2진수로 |
| `c` | 정수를 해당 ASCII 문자로 |
| `d` | 부호 있는 10진 정수 |
| `u` | 부호 없는 10진 정수 |
| `e` / `E` | 과학적 표기법(소문자/대문자) |
| `f` / `F` | 부동소수점(로케일 반영/미반영) |
| `g` / `G` | 일반 형식(`e`/`f` 중 짧은 쪽) |
| `o` | 8진수 |
| `s` | 문자열 |
| `x` / `X` | 16진수(소문자/대문자) |

```php
<?php
$num = 5;
$location = 'tree';

$format = 'There are %d monkeys in the %s';
echo sprintf($format, $num, $location);
?>
```

```
There are 5 monkeys in the tree
```

```php
<?php
$n =  43951789;
$u = -43951789;
$c = 65; // ASCII 65 is 'A'

// notice the double %%, this prints a literal '%' character
printf("%%b = '%b'\n", $n); // binary representation
printf("%%c = '%c'\n", $c); // print the ascii character, same as chr() function
printf("%%d = '%d'\n", $n); // standard integer representation
printf("%%e = '%e'\n", $n); // scientific notation
printf("%%u = '%u'\n", $n); // unsigned integer representation of a positive integer
printf("%%u = '%u'\n", $u); // unsigned integer representation of a negative integer
printf("%%f = '%f'\n", $n); // floating point representation
printf("%%o = '%o'\n", $n); // octal representation
printf("%%s = '%s'\n", $n); // string representation
printf("%%x = '%x'\n", $n); // hexadecimal representation (lower-case)
printf("%%X = '%X'\n", $n); // hexadecimal representation (upper-case)

printf("%%+d = '%+d'\n", $n); // sign specifier on a positive integer
printf("%%+d = '%+d'\n", $u); // sign specifier on a negative integer
?>
```

```
%b = '10100111101010011010101101'
%c = 'A'
%d = '43951789'
%e = '4.39518e+7'
%u = '43951789'
%u = '4251015507'
%f = '43951789.000000'
%o = '247523255'
%s = '43951789'
%x = '29ea6ad'
%X = '29EA6AD'
%+d = '+43951789'
%+d = '-43951789'
```

- `%u` 음수 결과는 32비트 기준 예시이며 64비트 환경에서는 값이 다름

### number_format

> 원문: https://www.php.net/manual/en/function.number-format.php

```php
number_format(
    float $num,
    int $decimals = 0,
    ?string $decimal_separator = ".",
    ?string $thousands_separator = ","
): string
```

- 천 단위 구분자를 넣어 숫자를 포맷함
- 인자를 1개, 2개, 4개로 받음(5.6/7.0에서 3개만 넘기는 것은 불가. 8.0+부터 허용)
- 반올림됨(1234.56 → 1,235)
- 7.2 이전(5.6/7.0)에는 `-0.01` 같은 값이 `-0`을 반환할 수 있었음. 7.2+는 `0`

```php
<?php

$number = 1234.56;

// english notation (default)
echo number_format($number), PHP_EOL;
// 1,235

// French notation
echo number_format($number, 2, ',', ' '), PHP_EOL;
// 1 234,56

$number = 1234.5678;

// english notation without thousands separator
echo number_format($number, 2, '.', ''), PHP_EOL;
// 1234.57

?>
```

### explode / implode

> 원문: https://www.php.net/manual/en/function.explode.php , https://www.php.net/manual/en/function.implode.php

```php
explode(string $separator, string $string, int $limit = PHP_INT_MAX): array
implode(string $separator, array $array): string
```

- `explode`: 구분자로 문자열을 나눠 배열로 반환함
  - `limit`이 양수면 최대 `limit`개 원소를 반환하고 마지막 원소에 나머지 문자열 전체가 담김
  - `limit`이 음수면 마지막 `-limit`개를 제외한 원소 반환. 0이면 1로 취급
  - `separator`가 빈 문자열이면 5.6/7.0에서 `false`와 경고(8.0+는 `ValueError`)
- `implode`(별칭 `join`): 배열 원소를 구분자로 이어 붙인 문자열을 반환함
  - 레거시 이유로 인자 순서를 `implode($array, $separator)`로 바꿔도 동작함(7.4 deprecated, 8.0 제거). 5.6/7.0에서는 경고 없음
  - 구분자 생략 가능(`implode($array)`)

```php
<?php
// Example 1
$pizza  = "piece1 piece2 piece3 piece4 piece5 piece6";
$pieces = explode(" ", $pizza);
echo $pieces[0], PHP_EOL; // piece1
echo $pieces[1], PHP_EOL; // piece2

// Example 2
$data = "foo:*:1023:1000::/home/foo:/bin/sh";
list($user, $pass, $uid, $gid, $gecos, $home, $shell) = explode(":", $data);
echo $user, PHP_EOL; // foo
echo $pass, PHP_EOL; // *

?>
```

```php
<?php

$array = ['lastname', 'email', 'phone'];
var_dump(implode(",", $array)); // string(20) "lastname,email,phone"

// Empty string when using an empty array:
var_dump(implode('hello', [])); // string(0) ""

// The separator is optional:
var_dump(implode(['a', 'b', 'c'])); // string(3) "abc"

?>
```

### str_split

> 원문: https://www.php.net/manual/en/function.str-split.php

```php
str_split(string $string, int $length = 1): array
```

- 문자열을 `length` 바이트 단위 조각의 배열로 변환함
- `length`가 1보다 작으면 5.6/7.0에서 `false` 반환(8.0+는 `ValueError`)
- 빈 문자열이면 5.6/7.0에서 빈 문자열 하나를 담은 배열 반환(8.2+는 빈 배열)
- 바이트 단위이므로 멀티바이트 문자열은 `mb_str_split()`(7.4+) 또는 `preg_split('//u', ...)` 사용
- 7.0부터 `list()`로 문자열을 풀 수 없으므로 그 대체로 사용

```php
<?php

$str = "Hello Friend";

$arr1 = str_split($str);
$arr2 = str_split($str, 3);

print_r($arr1);
print_r($arr2);

?>
```

```
Array
(
    [0] => H
    [1] => e
    [2] => l
    [3] => l
    [4] => o
    [5] =>
    [6] => F
    [7] => r
    [8] => i
    [9] => e
    [10] => n
    [11] => d
)

Array
(
    [0] => Hel
    [1] => lo
    [2] => Fri
    [3] => end
)
```

### trim / ltrim / rtrim

> 원문: https://www.php.net/manual/en/function.trim.php

```php
trim(string $string, string $characters = " \n\r\t\v\x00"): string
ltrim(string $string, string $characters = " \n\r\t\v\x00"): string
rtrim(string $string, string $characters = " \n\r\t\v\x00"): string
```

- `trim`: 앞뒤 공백(또는 지정 문자)을 제거함. `ltrim`은 앞쪽만, `rtrim`(별칭 `chop`)은 뒤쪽만
- 기본 제거 문자: 공백 `" "`, 탭 `"\t"`, 줄바꿈 `"\n"`, 캐리지 리턴 `"\r"`, NUL `"\0"`, 수직 탭 `"\v"`(`"\x0B"`)
  - 현재 매뉴얼은 8.6에서 폼 피드 `"\f"`를 추가한 기본값을 표기함. 5.6/7.0 기본값에는 `"\f"`가 없음
- `characters`에 `..`로 범위 지정 가능(예: `"a..z"`)

```php
<?php

$text   = "\t\tThese are a few words :) ...  ";
$binary = "\x09Example string\x0A";
$hello  = "Hello World";
var_dump($text, $binary, $hello);

print "\n";

$trimmed = trim($text);
var_dump($trimmed);

$trimmed = trim($text, " \t.");
var_dump($trimmed);

$trimmed = trim($hello, "Hdle");
var_dump($trimmed);

$trimmed = trim($hello, 'HdWr');
var_dump($trimmed);

// trim the ASCII control characters at the beginning and end of $binary
// (from 0 to 31 inclusive)
$clean = trim($binary, "\x00..\x1F");
var_dump($clean);

?>
```

```
string(32) "		These are a few words :) ...  "
string(16) "	Example string
"
string(11) "Hello World"

string(28) "These are a few words :) ..."
string(24) "These are a few words :)"
string(5) "o Wor"
string(9) "ello Worl"
string(14) "Example string"
```

### strtolower / strtoupper / ucfirst / lcfirst / ucwords

> 원문: https://www.php.net/manual/en/function.strtolower.php , https://www.php.net/manual/en/function.ucwords.php

```php
strtolower(string $string): string
strtoupper(string $string): string
ucfirst(string $string): string
lcfirst(string $string): string
ucwords(string $string, string $separators = " \t\r\n\f\v"): string
```

- `strtolower`/`strtoupper`: 모든 알파벳을 소문자/대문자로 변환
- `ucfirst`: 첫 글자를 대문자로. `lcfirst`(5.3+): 첫 글자를 소문자로
- `ucwords`: 각 단어의 첫 글자를 대문자로. `separators` 인자는 5.4.32/5.5.16+
- 5.6/7.0에서는 현재 로케일(`setlocale()`)에 따라 변환 대상이 달라질 수 있음. 8.2+는 ASCII만 변환
- 멀티바이트 문자열은 `mb_strtolower()`/`mb_strtoupper()`/`mb_convert_case()` 사용

```php
<?php
$str = "Mary Had A Little Lamb and She LOVED It So";
$str = strtolower($str);
echo $str; // Prints mary had a little lamb and she loved it so
?>
```

```php
<?php
$foo = 'hello world!';
echo ucwords($foo), PHP_EOL;             // Hello World!

$bar = 'HELLO WORLD!';
echo ucwords($bar), PHP_EOL;             // HELLO WORLD!
echo ucwords(strtolower($bar)), PHP_EOL; // Hello World!
?>
```

```php
<?php
$foo = 'HelloWorld';
echo lcfirst($foo), PHP_EOL;             // helloWorld
?>
```

### str_pad

> 원문: https://www.php.net/manual/en/function.str-pad.php

```php
str_pad(
    string $string,
    int $length,
    string $pad_string = " ",
    int $pad_type = STR_PAD_RIGHT
): string
```

- 문자열을 지정 길이까지 다른 문자열로 채움
- `pad_type`: `STR_PAD_RIGHT`(기본), `STR_PAD_LEFT`, `STR_PAD_BOTH`
- `length`가 원래 길이 이하이거나 음수면 채우지 않음

```php
<?php
$input = "Alien";
echo str_pad($input, 10), PHP_EOL;                      // produces "Alien     "
echo str_pad($input, 10, "-=", STR_PAD_LEFT), PHP_EOL;  // produces "-=-=-Alien"
echo str_pad($input, 10, "_", STR_PAD_BOTH), PHP_EOL;   // produces "__Alien___"
echo str_pad($input,  6, "___"), PHP_EOL;               // produces "Alien_"
echo str_pad($input,  3, "*"), PHP_EOL;                 // produces "Alien"
?>
```

### str_repeat

> 원문: https://www.php.net/manual/en/function.str-repeat.php

```php
str_repeat(string $string, int $times): string
```

- 문자열을 `times`번 반복한 문자열 반환. `times`가 0이면 빈 문자열

```php
<?php
echo str_repeat("-=", 10);
?>
```

```
-=-=-=-=-=-=-=-=-=-=
```

### wordwrap

> 원문: https://www.php.net/manual/en/function.wordwrap.php

```php
wordwrap(
    string $string,
    int $width = 75,
    string $break = "\n",
    bool $cut_long_words = false
): string
```

- 지정 너비에서 단어 단위로 줄바꿈 문자열을 삽입함
- `cut_long_words`가 `true`면 `width`보다 긴 단어도 강제로 자름

```php
<?php
$text = "The quick brown fox jumped over the lazy dog.";
$newtext = wordwrap($text, 20, "<br />\n");

echo $newtext;
?>
```

```
The quick brown fox<br />
jumped over the lazy<br />
dog.
```

### 문자열 비교: strcmp 계열

> 원문: https://www.php.net/manual/en/function.strcmp.php , https://www.php.net/manual/en/function.strnatcmp.php

```php
strcmp(string $string1, string $string2): int
strcasecmp(string $string1, string $string2): int
strncmp(string $string1, string $string2, int $length): int
strncasecmp(string $string1, string $string2, int $length): int
strnatcmp(string $string1, string $string2): int
strnatcasecmp(string $string1, string $string2): int
```

| 함수 | 비교 방식 |
| --- | --- |
| `strcmp` | 바이너리 안전, 대소문자 구분 |
| `strcasecmp` | 바이너리 안전, 대소문자 무시 |
| `strncmp` | 앞 `length` 바이트만, 대소문자 구분 |
| `strncasecmp` | 앞 `length` 바이트만, 대소문자 무시 |
| `strnatcmp` | "자연 순서"(사람이 읽는 숫자 순서), 대소문자 구분 |
| `strnatcasecmp` | 자연 순서, 대소문자 무시 |

- `string1`이 작으면 음수, 크면 양수, 같으면 0 반환
  - 5.6/7.0에서는 `-1`/`1`이 아닌 임의의 음수/양수(바이트 차이 등)가 반환될 수 있으므로 부호로만 판단해야 함. 8.2+는 `-1`/`1` 반환
- `usort()`의 비교 함수로 바로 넘길 수 있음

```php
<?php
$var1 = "Hello";
$var2 = "hello";
if (strcmp($var1, $var2) !== 0) {
    echo '$var1 is not equal to $var2 in a case sensitive string comparison';
}
?>
```

```php
<?php
$arr1 = $arr2 = array("img12.png", "img10.png", "img2.png", "img1.png");
echo "Standard string comparison\n";
usort($arr1, "strcmp");
print_r($arr1);
echo "\nNatural order string comparison\n";
usort($arr2, "strnatcmp");
print_r($arr2);
?>
```

```
Standard string comparison
Array
(
    [0] => img1.png
    [1] => img10.png
    [2] => img12.png
    [3] => img2.png
)

Natural order string comparison
Array
(
    [0] => img1.png
    [1] => img2.png
    [2] => img10.png
    [3] => img12.png
)
```

### nl2br

> 원문: https://www.php.net/manual/en/function.nl2br.php

```php
nl2br(string $string, bool $use_xhtml = true): string
```

- 모든 줄바꿈(`\r\n`, `\n\r`, `\n`, `\r`) 앞에 `<br />`(또는 `<br>`)를 삽입한 문자열 반환
- `use_xhtml`이 `false`면 `<br>` 사용

```php
<?php
echo nl2br("foo isn't\n bar");
?>
```

```
foo isn't<br />
 bar
```

### htmlspecialchars / htmlentities / html_entity_decode

> 원문: https://www.php.net/manual/en/function.htmlspecialchars.php , https://www.php.net/manual/en/function.htmlentities.php

```php
htmlspecialchars(
    string $string,
    int $flags = ENT_QUOTES | ENT_SUBSTITUTE | ENT_HTML401,
    ?string $encoding = null,
    bool $double_encode = true
): string
htmlentities(string $string, int $flags = ..., ?string $encoding = null, bool $double_encode = true): string
html_entity_decode(string $string, int $flags = ..., ?string $encoding = null): string
htmlspecialchars_decode(string $string, int $flags = ...): string
```

- `htmlspecialchars`: HTML에서 특수한 의미를 가진 문자를 엔티티로 변환함. 출력 시 XSS 방지의 기본 수단
- 변환 대상

| 문자 | 변환 |
| --- | --- |
| `&` | `&amp;` |
| `"` | `&quot;` (`ENT_NOQUOTES`가 아니면) |
| `'` | `&#039;`(`ENT_HTML401`) 또는 `&apos;`(`ENT_XML1`/`ENT_XHTML`/`ENT_HTML5`). `ENT_QUOTES`일 때만 |
| `<` | `&lt;` |
| `>` | `&gt;` |

- `htmlentities`: 대응하는 named 엔티티가 있는 모든 문자를 변환함
- `html_entity_decode`: `htmlentities`의 역변환. `htmlspecialchars_decode`: `htmlspecialchars`의 역변환
- 주요 `flags`

| 상수 | 설명 |
| --- | --- |
| `ENT_COMPAT` | 큰따옴표만 변환, 작은따옴표는 그대로 |
| `ENT_QUOTES` | 큰따옴표와 작은따옴표 모두 변환 |
| `ENT_NOQUOTES` | 따옴표 모두 변환하지 않음 |
| `ENT_IGNORE` | 잘못된 코드 단위 시퀀스를 빈 문자열 반환 대신 조용히 버림(보안상 비권장) |
| `ENT_SUBSTITUTE` | 잘못된 코드 단위 시퀀스를 U+FFFD로 대체 |
| `ENT_HTML401` / `ENT_XML1` / `ENT_XHTML` / `ENT_HTML5` | 문서 타입 지정 |

- 버전 차이
  - 기본 `flags`: 5.6/7.0은 `ENT_COMPAT | ENT_HTML401`(작은따옴표 미변환). 8.1+는 `ENT_QUOTES | ENT_SUBSTITUTE | ENT_HTML401`
  - 주의(5.6/7.0): 속성값을 작은따옴표로 감싸는 HTML에 출력한다면 `ENT_QUOTES`를 명시해야 함
  - 기본 `encoding`: 5.4~5.5는 UTF-8, 5.6+는 `default_charset` 설정값(기본 UTF-8)
  - `ENT_SUBSTITUTE` 없이 잘못된 UTF-8 입력이 들어오면 빈 문자열을 반환함
- `double_encode`가 `false`면 이미 있는 엔티티는 다시 인코딩하지 않음

```php
<?php
$new = htmlspecialchars("<a href='test'>Test</a>", ENT_QUOTES);
echo $new; // &lt;a href=&#039;test&#039;&gt;Test&lt;/a&gt;
?>
```

```php
<?php
$str = "A 'quote' is <b>bold</b>";

echo htmlentities($str);

echo "\n\n";

echo htmlentities($str, ENT_COMPAT);
?>
```

```
A &#039;quote&#039; is &lt;b&gt;bold&lt;/b&gt;

A 'quote' is &lt;b&gt;bold&lt;/b&gt;
```

- 위 첫 줄 출력은 8.1+ 기본값 기준. 5.6/7.0에서 `htmlentities($str)`는 작은따옴표를 변환하지 않음

```php
<?php
$orig = "I'll \"walk\" the <b>dog</b> now";

$a = htmlentities($orig);

$b = html_entity_decode($a);

echo $a, PHP_EOL; // I'll &quot;walk&quot; the &lt;b&gt;dog&lt;/b&gt; now

echo $b, PHP_EOL; // I'll "walk" the <b>dog</b> now
?>
```

### addslashes / stripslashes

> 원문: https://www.php.net/manual/en/function.addslashes.php , https://www.php.net/manual/en/function.stripslashes.php

```php
addslashes(string $string): string
stripslashes(string $string): string
```

- `addslashes`: 작은따옴표(`'`), 큰따옴표(`"`), 백슬래시(`\`), NUL 바이트 앞에 백슬래시를 추가함
- `stripslashes`: `addslashes`로 추가된 백슬래시를 제거함
- DB 쿼리 이스케이프 용도로 쓰면 안 됨. DBMS별 이스케이프 함수(`mysqli_real_escape_string()`, `PDO::quote()`)나 prepared statement를 사용해야 함
- 5.4에서 magic quotes(`magic_quotes_gpc`)가 제거되었으므로 5.6/7.0에서 입력값에 자동으로 슬래시가 붙지 않음

```php
<?php
$str = "Is your name O'Reilly?";

// Outputs: Is your name O\'Reilly?
echo addslashes($str);
?>
```

### strip_tags

> 원문: https://www.php.net/manual/en/function.strip-tags.php

```php
strip_tags(string $string, array|string|null $allowed_tags = null): string
```

- NUL 바이트, HTML·PHP 태그를 제거한 문자열 반환
- `allowed_tags`로 제거하지 않을 태그 지정. 5.6/7.0은 문자열(`'<p><a>'`)만 가능, 배열(`['p', 'a']`)은 7.4+
- HTML 주석과 PHP 태그는 항상 제거됨
- 허용한 태그의 속성(예: `onclick`)은 제거하지 않으므로 XSS 방어 수단으로는 부족함

```php
<?php
$text = '<p>Test paragraph.</p><!-- Comment --> <a href="#fragment">Other text</a>';
echo strip_tags($text);
echo "\n";

// Allow <p> and <a>
echo strip_tags($text, '<p><a>');

// as of PHP 7.4.0 the line above can be written as:
// echo strip_tags($text, ['p', 'a']);
?>
```

```
Test paragraph. Other text
<p>Test paragraph.</p> <a href="#fragment">Other text</a>
```

### md5 / sha1 / crc32

> 원문: https://www.php.net/manual/en/function.md5.php , https://www.php.net/manual/en/function.sha1.php , https://www.php.net/manual/en/function.crc32.php

```php
md5(string $string, bool $binary = false): string
sha1(string $string, bool $binary = false): string
crc32(string $string): int
```

- `md5`: RSA MD5 해시. 기본 32자리 16진수 문자열, `binary`가 `true`면 16바이트 원시 바이너리
- `sha1`: US Secure Hash Algorithm 1 해시. 기본 40자리 16진수 문자열, `binary`가 `true`면 20바이트 원시 바이너리
- `crc32`: 32비트 CRC 체크섬. 32비트 플랫폼에서는 음수가 나올 수 있으므로 `printf("%u")`나 `sprintf("%u")`로 문자열화해서 쓰는 것이 안전함
- 비밀번호 해싱에 `md5`/`sha1`을 쓰면 안 됨(빠른 해시라 무차별 대입에 취약). `password_hash()`(5.5+) 사용

```php
<?php
$str = 'apple';

if (md5($str) === '1f3870be274f6c49b3e31a0c6728957f') {
    echo "Would you like a green or red apple?";
}
?>
```

```php
<?php
$checksum = crc32("The quick brown fox jumped over the lazy dog.");
printf("%u\n", $checksum);
?>
```

### strrev / str_word_count

> 원문: https://www.php.net/manual/en/function.strrev.php , https://www.php.net/manual/en/function.str-word-count.php

```php
strrev(string $string): string
str_word_count(string $string, int $format = 0, ?string $characters = null): array|int
```

- `strrev`: 문자열을 뒤집음(바이트 단위)
- `str_word_count`: 단어 수 또는 단어 배열 반환
  - `format` 0: 단어 수, 1: 단어 배열, 2: 위치를 키로 하는 연관 배열
  - `characters`: 단어로 간주할 추가 문자

```php
<?php
echo strrev("Hello world!"); // outputs "!dlrow olleH"
?>
```

### str_contains / str_starts_with / str_ends_with (8.0+)

> 원문: https://www.php.net/manual/en/function.str-contains.php

- 8.0+에서 추가됨. 5.6/7.0에는 없음
- 5.6/7.0 대체
  - 포함 여부: `strpos($haystack, $needle) !== false`
  - 시작 여부: `strncmp($haystack, $needle, strlen($needle)) === 0` 또는 `substr($haystack, 0, strlen($needle)) === $needle`
  - 끝 여부: `substr($haystack, -strlen($needle)) === $needle`(빈 `needle` 주의)

### 멀티바이트 문자열 (mbstring)

> 원문: https://www.php.net/manual/en/ref.mbstring.php , https://www.php.net/manual/en/function.mb-strlen.php , https://www.php.net/manual/en/function.mb-substr.php

- 표준 문자열 함수는 바이트 단위이므로 UTF-8 한글 처리에는 mbstring 확장 함수를 사용해야 함
- mbstring은 기본 활성화가 아니며 `--enable-mbstring`으로 빌드하거나 확장을 로드해야 함
- 주요 함수

| 함수 | 시그니처 | 설명 |
| --- | --- | --- |
| `mb_strlen` | `mb_strlen(string $string, ?string $encoding = null): int` | 문자 수 반환 |
| `mb_substr` | `mb_substr(string $string, int $start, ?int $length = null, ?string $encoding = null): string` | 문자 단위 부분 문자열 |
| `mb_strpos` | `mb_strpos(string $haystack, string $needle, int $offset = 0, ?string $encoding = null): int\|false` | 문자 단위 위치 |
| `mb_strtoupper` / `mb_strtolower` | `mb_strtoupper(string $string, ?string $encoding = null): string` | 대소문자 변환 |
| `mb_internal_encoding` | `mb_internal_encoding(?string $encoding = null): string\|bool` | 내부 문자 인코딩 조회/설정 |
| `mb_convert_encoding` | `mb_convert_encoding(...)` | 인코딩 변환 |
| `mb_strimwidth` | `mb_strimwidth(...)` | 지정 너비로 자르기 |

- `encoding`을 생략하면 내부 인코딩(`mb_internal_encoding()`)을 사용함
- 5.6: `mbstring.internal_encoding` 등 인코딩 관련 ini 설정이 deprecated되고 `default_charset`을 사용하도록 변경됨
- `mb_str_split`은 7.4+, `mbstring.func_overload`(표준 함수를 mb 함수로 덮어쓰기)는 7.2 deprecated, 8.0 제거

```php
<?php
/* Set internal character encoding to UTF-8 */
mb_internal_encoding("UTF-8");

/* Display current internal character encoding */
echo mb_internal_encoding();

?>
```

```php
<?php
$str = "Mary Had A Little Lamb and She LOVED It So";
$str = mb_strtoupper($str);
echo $str; // Prints MARY HAD A LITTLE LAMB AND SHE LOVED IT SO
?>
```

