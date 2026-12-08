# PHP 네임스페이스, 에러 처리, 예외, 제너레이터

## 네임스페이스

> 원문: https://www.php.net/manual/en/language.namespaces.php

- 하위 페이지: 개요, 정의, 하위 네임스페이스, 한 파일에 여러 네임스페이스, 기본 사용법, 동적 언어 기능, `namespace` 키워드와 `__NAMESPACE__`, 별칭과 임포트, 전역 공간, 전역 공간 폴백, 이름 해석 규칙, FAQ

### 버전 메모

- 네임스페이스 자체: PHP 5.3.0부터 지원
- `use function`, `use const`: PHP 5.6.0부터 지원
- 그룹 `use` 선언(`use A\{B, C}`): PHP 7.0.0부터 지원
- 매뉴얼 예제 중 객체에 `::class` 사용(`$a::class`)은 8.0+ 문법임. 5.6/7.0에서는 `get_class($a)` 로 대체해야 함
- 매뉴얼 예제의 nullable 타입(`?\ArrayObject`)은 7.1+ 문법임

## 네임스페이스 개요

> 원문: https://www.php.net/manual/en/language.namespaces.rationale.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)

### 네임스페이스란

- 가장 넓은 의미로 네임스페이스는 항목을 캡슐화하는 방법임
- 여러 곳에서 볼 수 있는 추상적 개념임. 예: 운영체제의 디렉터리는 관련 파일을 묶고, 그 안의 파일들에 대한 네임스페이스 역할을 함
  - `foo.txt` 파일은 `/home/greg` 와 `/home/other` 양쪽에 존재할 수 있음
  - 하지만 같은 디렉터리에 `foo.txt` 두 개가 공존할 수는 없음
  - `/home/greg` 디렉터리 밖에서 `foo.txt` 에 접근하려면 디렉터리 구분자와 함께 디렉터리 이름을 앞에 붙여 `/home/greg/foo.txt` 로 써야 함
- 같은 원리가 프로그래밍 세계의 네임스페이스에도 적용됨

### PHP 네임스페이스가 해결하는 두 가지 문제

- 라이브러리·애플리케이션 작성자가 클래스나 함수 같은 재사용 가능한 코드 요소를 만들 때 마주치는 두 문제를 해결하도록 설계됨
  - 1\. 직접 작성한 코드와 PHP 내부 클래스/함수/상수 또는 서드파티 클래스/함수/상수 사이의 이름 충돌
  - 2\. 첫 번째 문제를 피하려고 만든 `Extra_Long_Names` 에 별칭을 붙이거나 줄여 쓸 수 있는 기능 → 소스 코드 가독성 향상
- PHP 네임스페이스는 관련된 클래스, 인터페이스, 함수, 상수를 묶는 방법을 제공함

#### 예제 #1 네임스페이스 문법 예제

```php
<?php
namespace my\name; // see "Defining Namespaces" section

class MyClass {}
function myfunction() {}
const MYCONST = 1;

$a = new MyClass;
print $a::class . "\n";
$c = new \my\name\MyClass; // see "Global Space" section
print $c::class . "\n";

$a = strlen('hi'); // see "Using namespaces: fallback to global
                   // function/constant" section
print $a . "\n";

$d = namespace\MYCONST; // see "namespace operator and __NAMESPACE__
                        // constant" section
print $d . "\n";
$d = __NAMESPACE__ . '\MYCONST';
echo constant($d); // see "Namespaces and dynamic language features" section
```

- 주의: `$a::class` 는 8.0+ 문법. 5.6/7.0에서는 `get_class($a)` 사용

### 참고

- 네임스페이스 이름은 대소문자를 구분하지 않음
- 네임스페이스 이름 `PHP` 와 이 이름으로 시작하는 복합 이름(예: `PHP\Classes`)은 언어 내부용으로 예약되어 있음 → 사용자 코드에서 쓰면 안 됨

## 네임스페이스 정의

> 원문: https://www.php.net/manual/en/language.namespaces.definition.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 유효한 PHP 코드라면 무엇이든 네임스페이스 안에 넣을 수 있지만, 네임스페이스의 영향을 받는 코드 종류는 다음뿐임
  - 클래스(추상 클래스, 트레이트 포함. enum은 8.1+), 인터페이스, 함수, 상수
- 네임스페이스는 `namespace` 키워드로 선언함
- 네임스페이스를 포함하는 파일은 다른 어떤 코드보다 먼저 파일 맨 위에서 네임스페이스를 선언해야 함
  - 유일한 예외: `declare` 키워드

#### 예제 #1 단일 네임스페이스 선언

```php
<?php
namespace MyProject;

const CONNECT_OK = 1;
class Connection { /* ... */ }
function connect() { /* ... */ }
```

- 참고: 완전한 이름(fully qualified name, 백슬래시로 시작하는 이름)은 네임스페이스 선언에 쓸 수 없음 → 그런 구문은 상대 네임스페이스 표현식으로 해석되기 때문
- 네임스페이스 선언 앞에 올 수 있는 코드 구문은 소스 파일 인코딩을 정의하는 `declare` 문뿐임
- 또한 공백을 포함한 어떤 비 PHP 코드도 네임스페이스 선언 앞에 올 수 없음

#### 예제 #2 단일 네임스페이스 선언 (잘못된 예)

```php
<html>
<?php
namespace MyProject; // fatal error - namespace must be the first statement in the script
```

- 다른 PHP 구문과 달리, 같은 네임스페이스를 여러 파일에서 정의할 수 있음 → 네임스페이스 내용을 파일 시스템 여러 곳에 나눠 둘 수 있음

## 하위 네임스페이스 선언

> 원문: https://www.php.net/manual/en/language.namespaces.nested.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 디렉터리와 파일처럼, PHP 네임스페이스도 네임스페이스 이름의 계층을 지정할 수 있음
- 따라서 네임스페이스 이름을 하위 레벨을 두어 정의할 수 있음

#### 예제 #1 계층이 있는 단일 네임스페이스 선언

```php
<?php
namespace MyProject\Sub\Level;

const CONNECT_OK = 1;
class Connection { /* ... */ }
function connect() { /* ... */  }
```

- 위 예제는 다음을 생성함
  - 상수 `MyProject\Sub\Level\CONNECT_OK`
  - 클래스 `MyProject\Sub\Level\Connection`
  - 함수 `MyProject\Sub\Level\connect`

## 한 파일에 여러 네임스페이스 정의

> 원문: https://www.php.net/manual/en/language.namespaces.definitionmultiple.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 한 파일에 여러 네임스페이스를 선언할 수도 있음. 허용되는 문법은 두 가지

- 예제 #1 단순 결합 문법: `namespace MyProject;` 로 선언하고 코드를 둔 뒤 같은 파일에서 다시 `namespace AnotherProject;` 로 선언하는 방식 (중괄호 없음)
- 이 문법은 여러 네임스페이스를 한 파일에 결합할 때 권장되지 않음
- 대신 중괄호(bracketed) 문법을 권장함

#### 예제 #2 여러 네임스페이스 선언, 중괄호 문법

```php
<?php
namespace MyProject {

const CONNECT_OK = 1;
class Connection { /* ... */ }
function connect() { /* ... */  }
}

namespace AnotherProject {

const CONNECT_OK = 1;
class Connection { /* ... */ }
function connect() { /* ... */  }
}
```

- 여러 네임스페이스를 한 파일에 결합하는 것은 코딩 관례상 강하게 비권장됨
- 주된 용도는 여러 PHP 스크립트를 하나의 파일로 합치는 경우임
- 네임스페이스가 없는 전역 코드와 네임스페이스 코드를 결합하려면 중괄호 문법만 지원됨
- 전역 코드는 이름 없는 `namespace` 문으로 감싸야 함

#### 예제 #3 여러 네임스페이스와 네임스페이스 없는 코드 선언

```php
<?php
namespace MyProject {

const CONNECT_OK = 1;
class Connection {
    public static function start() {
        print __METHOD__ . "\n";
    }
}

function connect() {
    print __FUNCTION__ . "\n";
}
}

namespace { // global code
print strlen("hi") . "\n";
MyProject\connect();
MyProject\Connection::start();
}
```

- 시작 부분의 `declare` 문을 제외하면, 네임스페이스 중괄호 밖에는 어떤 PHP 코드도 존재할 수 없음
  - 원문 예제 #4는 예제 #3 맨 앞에 `declare(strict_types=1);` 한 줄을 추가한 형태임
  - 주의: `declare(strict_types=1)` 는 7.0+. 5.6에서는 `ticks`, `encoding` 만 사용 가능

## 네임스페이스 사용: 기본

> 원문: https://www.php.net/manual/en/language.namespaces.basics.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 네임스페이스 사용을 논하기 전에, 코드가 어떤 네임스페이스 요소를 요청하는지 PHP가 어떻게 알아내는지 이해해야 함
- PHP 네임스페이스는 파일 시스템에 비유할 수 있음. 파일 시스템에서 파일에 접근하는 방법은 세 가지

| 파일 시스템 | 예 | 해석 결과 |
| --- | --- | --- |
| 상대 파일 이름 | `foo.txt` | `currentdirectory/foo.txt` (현재 디렉터리가 `/home/foo` 면 `/home/foo/foo.txt`) |
| 상대 경로 이름 | `subdirectory/foo.txt` | `currentdirectory/subdirectory/foo.txt` |
| 절대 경로 이름 | `/main/foo.txt` | `/main/foo.txt` |

### 이름을 참조하는 세 가지 방식

- 같은 원리를 PHP의 네임스페이스 요소에도 적용할 수 있음. 예를 들어 클래스 이름은 세 가지 방식으로 참조 가능
- 비한정 이름 (Unqualified name): 접두사 없는 클래스 이름
  - 예: `$a = new foo();`, `foo::staticmethod();`
  - 현재 네임스페이스가 `currentnamespace` 면 `currentnamespace\foo` 로 해석됨
  - 네임스페이스가 없는 전역 코드라면 `foo` 로 해석됨
  - 주의할 점: 함수와 상수의 비한정 이름은 네임스페이스 함수/상수가 정의되어 있지 않으면 전역 함수/상수로 해석됨 → "전역 공간으로의 폴백" 절 참고
- 한정 이름 (Qualified name): 접두사가 붙은 클래스 이름
  - 예: `$a = new subnamespace\foo();`, `subnamespace\foo::staticmethod();`
  - 현재 네임스페이스가 `currentnamespace` 면 `currentnamespace\subnamespace\foo` 로 해석됨
  - 전역 코드라면 `subnamespace\foo` 로 해석됨
- 완전한 이름 (Fully qualified name): 전역 접두 연산자(`\`)가 붙은 이름
  - 예: `$a = new \currentnamespace\foo();`, `\currentnamespace\foo::staticmethod();`
  - 항상 코드에 적힌 그대로인 `currentnamespace\foo` 로 해석됨

### 세 가지 문법의 실제 코드 예

- file1.php

```php
<?php
namespace Foo\Bar\subnamespace;

const FOO = 1;
function foo() {}
class foo
{
    static function staticmethod() {}
}
```

- file2.php

```php
<?php
namespace Foo\Bar;
include 'file1.php';

const FOO = 2;
function foo() {}
class foo
{
    static function staticmethod() {}
}

/* Unqualified name */
foo(); // resolves to function Foo\Bar\foo
foo::staticmethod(); // resolves to class Foo\Bar\foo, method staticmethod
echo FOO; // resolves to constant Foo\Bar\FOO

/* Qualified name */
subnamespace\foo(); // resolves to function Foo\Bar\subnamespace\foo
subnamespace\foo::staticmethod(); // resolves to class Foo\Bar\subnamespace\foo,
                                  // method staticmethod
echo subnamespace\FOO; // resolves to constant Foo\Bar\subnamespace\FOO

/* Fully qualified name */
\Foo\Bar\foo(); // resolves to function Foo\Bar\foo
\Foo\Bar\foo::staticmethod(); // resolves to class Foo\Bar\foo, method staticmethod
echo \Foo\Bar\FOO; // resolves to constant Foo\Bar\FOO
```

- 전역 클래스, 함수, 상수에 접근하려면 `\strlen()`, `\Exception`, `\INI_ALL` 처럼 완전한 이름을 쓸 수 있음

#### 예제 #1 네임스페이스 안에서 전역 클래스, 함수, 상수 접근

```php
<?php
namespace Foo;

function strlen() {}
const INI_ALL = 3;
class Exception {}

print \strlen('hi') . "\n"; // calls global function strlen
print \INI_ALL . "\n"; // accesses global constant INI_ALL
$c = new \Exception('error'); // instantiates global class Exception
print $c::class . "\n";
```

- 주의: 마지막 줄의 `$c::class` 는 8.0+ 문법

## 네임스페이스와 동적 언어 기능

> 원문: https://www.php.net/manual/en/language.namespaces.dynamic.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- PHP의 네임스페이스 구현은 PHP가 동적 언어라는 특성의 영향을 받음
- 원문 예제 #1은 전역 코드에서 `$a = 'classname'; new $a;`, `$b = 'funcname'; $b();`, `constant('constname')` 처럼 문자열로 요소에 동적 접근하는 코드임
- 이런 코드를 네임스페이스 코드로 바꿀 때는 반드시 완전한 이름(네임스페이스 접두사가 붙은 클래스 이름)을 사용해야 함
- 동적 클래스 이름, 함수 이름, 상수 이름 안에서는 한정 이름과 완전한 이름 사이에 차이가 없으므로 맨 앞 백슬래시는 필요 없음

#### 예제 #2 네임스페이스 요소에 동적으로 접근

```php
<?php
namespace namespacename;
class classname
{
    function __construct()
    {
        echo __METHOD__,"\n";
    }
}
function funcname()
{
    echo __FUNCTION__,"\n";
}
const constname = "namespaced";

/* note that if using double quotes, "\\namespacename\\classname" must be used */
$a = '\namespacename\classname';
$obj = new $a; // prints namespacename\classname::__construct
$a = 'namespacename\classname';
$obj = new $a; // also prints namespacename\classname::__construct
$b = 'namespacename\funcname';
$b(); // prints namespacename\funcname
$b = '\namespacename\funcname';
$b(); // also prints namespacename\funcname
echo constant('\namespacename\constname'), "\n"; // prints namespaced
echo constant('namespacename\constname'), "\n"; // also prints namespaced
```

- 문자열 안에서 네임스페이스 이름을 이스케이프하는 방법은 FAQ의 관련 항목 참고

## namespace 키워드와 \_\_NAMESPACE\_\_ 매직 상수

> 원문: https://www.php.net/manual/en/language.namespaces.nsconstants.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 현재 네임스페이스 안의 요소에 추상적으로 접근하는 방법 두 가지 지원
  - `__NAMESPACE__` 매직 상수
  - `namespace` 키워드

### \_\_NAMESPACE\_\_

- 현재 네임스페이스 이름을 담은 문자열
- 네임스페이스가 없는 전역 코드에서는 빈 문자열임
  - `namespace MyProject;` 안에서 `echo '"', __NAMESPACE__, '"';` → `"MyProject"` 출력
  - 전역 코드에서 같은 코드 → `""` 출력

- `__NAMESPACE__` 는 이름을 동적으로 구성할 때 유용함

#### 예제 #3 \_\_NAMESPACE\_\_ 로 이름을 동적으로 구성

```php
<?php
namespace MyProject;

function get($classname)
{
    $a = __NAMESPACE__ . '\\' . $classname;
    return new $a;
}
```

### namespace 키워드

- 현재 네임스페이스나 하위 네임스페이스의 요소를 명시적으로 요청할 때 사용
- 클래스에서의 `self` 연산자에 해당하는 네임스페이스 버전임

#### 예제 #4 namespace 연산자, 네임스페이스 안에서

```php
<?php
namespace MyProject;

use blah\blah as mine; // see "Using namespaces: Aliasing/Importing"

blah\mine(); // calls function MyProject\blah\mine()
namespace\blah\mine(); // calls function MyProject\blah\mine()

namespace\func(); // calls function MyProject\func()
namespace\sub\func(); // calls function MyProject\sub\func()
namespace\cname::method(); // calls static method "method" of class MyProject\cname
$a = new namespace\sub\cname(); // instantiates object of class MyProject\sub\cname
$b = namespace\CONSTANT; // assigns value of constant MyProject\CONSTANT to $b
```

- 예제 #5: 전역 코드에서는 `namespace\func()` → `func()`, `namespace\sub\func()` → `sub\func()`, `new namespace\sub\cname()` → `sub\cname`, `namespace\CONSTANT` → `CONSTANT` 로 해석됨

## 네임스페이스 사용: 별칭과 임포트

> 원문: https://www.php.net/manual/en/language.namespaces.importing.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 외부의 완전한 이름을 별칭으로 참조하는 기능(임포트)은 네임스페이스의 중요한 기능임
- 유닉스 계열 파일 시스템에서 파일이나 디렉터리에 심볼릭 링크를 만드는 것과 비슷함
- PHP에서 별칭/임포트할 수 있는 대상: 상수, 함수, 클래스, 인터페이스, 트레이트, enum(8.1+), 네임스페이스
- 버전별 지원 범위
  - 5.3+: 클래스, 인터페이스, 트레이트(5.4+), 네임스페이스 임포트
  - 5.6+: `use function`, `use const` (함수·상수 임포트)
  - 7.0+: 그룹 `use` 선언
- 별칭은 `use` 연산자로 지정함

#### 예제 #1 use 연산자로 임포트/별칭 지정

```php
<?php
namespace foo;
use My\Full\Classname as Another;

// this is the same as use My\Full\NSname as NSname
use My\Full\NSname;

// importing a global class
use ArrayObject;

// importing a function
use function My\Full\functionName;

// aliasing a function
use function My\Full\functionName as func;

// importing a constant
use const My\Full\CONSTANT;

$obj = new namespace\Another; // instantiates object of class foo\Another
$obj = new Another; // instantiates object of class My\Full\Classname
NSname\subns\func(); // calls function My\Full\NSname\subns\func
$a = new ArrayObject(array(1)); // instantiates object of class ArrayObject
// without the "use ArrayObject" we would instantiate an object of class foo\ArrayObject
func(); // calls function My\Full\functionName
echo CONSTANT; // echoes the value of My\Full\CONSTANT
```

- 주의(5.6): `use function`, `use const` 는 5.6.0부터 동작함. 5.5 이하에서는 파싱 에러
- 네임스페이스 구분자를 포함한 이름(`Foo\Bar` 같은 것. `FooBar` 같은 전역 이름과 대비됨)에서는 맨 앞 백슬래시가 불필요하며 권장되지 않음
  - 임포트 이름은 반드시 완전한 이름이어야 하고, 현재 네임스페이스 기준 상대 경로로 처리되지 않기 때문

### 여러 use 문 결합, 동적 이름, 완전한 이름

- 여러 `use` 문을 한 줄에 두는 축약 문법도 지원함 (예제 #2: `use My\Full\Classname as Another, My\Full\NSname;`)
- 임포트는 컴파일 시간에 수행됨 → 동적인 클래스, 함수, 상수 이름에는 영향을 주지 않음
  - 예제 #3: 위 임포트 후 `$a = 'Another'; $obj = new $a;` 는 `My\Full\Classname` 이 아닌 전역 클래스 `Another` 의 객체를 생성함
- 임포트는 비한정 이름과 한정 이름에만 영향을 줌
- 완전한 이름은 절대 경로이므로 임포트의 영향을 받지 않음

#### 예제 #4 임포트와 완전한 이름

```php
<?php
use My\Full\Classname as Another, My\Full\NSname;

$obj = new Another; // instantiates object of class My\Full\Classname
$obj = new \Another; // instantiates object of class Another
$obj = new Another\thing; // instantiates object of class My\Full\Classname\thing
$obj = new \Another\thing; // instantiates object of class Another\thing
```

### 임포트의 스코프 규칙

- `use` 키워드는 파일의 가장 바깥 스코프(전역 스코프)나 네임스페이스 선언 안에서 선언해야 함
- 임포트는 런타임이 아닌 컴파일 시간에 수행되므로 블록 스코프를 가질 수 없음
- 다음은 `use` 키워드의 잘못된 사용 예

- 예제 #5: 함수 `toGreenlandic()` 본문 안에 `use Languages\Danish;` 를 쓰는 것은 잘못된 사용임

- 참고: 임포트 규칙은 파일 단위임 → include된 파일은 부모 파일의 임포트 규칙을 상속하지 않음

### 그룹 use 선언 (7.0+)

- 같은 네임스페이스에서 가져오는 클래스, 함수, 상수를 하나의 `use` 문으로 묶을 수 있음
- 7.0.0에서 추가됨 → 5.6에서는 파싱 에러

```php
<?php

use some\namespace\ClassA;
use some\namespace\ClassB;
use some\namespace\ClassC as C;

use function some\namespace\fn_a;
use function some\namespace\fn_b;
use function some\namespace\fn_c;

use const some\namespace\ConstA;
use const some\namespace\ConstB;
use const some\namespace\ConstC;

// is equivalent to the following grouped use declaration
use some\namespace\{ClassA, ClassB, ClassC as C};
use function some\namespace\{fn_a, fn_b, fn_c};
use const some\namespace\{ConstA, ConstB, ConstC};
```

## 전역 공간

> 원문: https://www.php.net/manual/en/language.namespaces.global.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 네임스페이스 정의가 없으면 모든 클래스와 함수 정의는 전역 공간에 놓임 → 네임스페이스 지원 이전의 PHP와 같음
- 이름 앞에 `\` 를 붙이면 네임스페이스 문맥 안에서도 전역 공간의 이름을 요청하는 것이 됨

#### 예제 #1 전역 공간 지정 사용

```php
<?php
namespace A\B\C;

/* This function is A\B\C\fopen */
function fopen() {
     /* ... */
     $f = \fopen(...); // call global fopen
     return $f;
}
```

## 네임스페이스 사용: 함수와 상수의 전역 공간 폴백

> 원문: https://www.php.net/manual/en/language.namespaces.fallback.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 네임스페이스 안에서 PHP가 클래스 이름, 함수, 상수 문맥의 비한정 이름을 만나면 서로 다른 우선순위로 해석함
- 클래스 이름은 항상 현재 네임스페이스 이름으로 해석됨
- 따라서 내부 클래스나 네임스페이스 없는 사용자 클래스에 접근하려면 완전한 이름으로 참조해야 함

- 예제 #1: `namespace A\B\C;` 에서 `class Exception extends \Exception {}` 를 정의하면
  - `new Exception('hi')` → `A\B\C\Exception` 객체
  - `new \Exception('hi')` → 전역 `Exception` 객체
  - `new ArrayObject` → fatal error, `A\B\C\ArrayObject` 클래스를 찾을 수 없음
- 함수와 상수는, 네임스페이스 함수나 상수가 존재하지 않으면 전역 함수나 상수로 폴백함

#### 예제 #2 네임스페이스 안에서 전역 함수/상수 폴백

```php
<?php
namespace A\B\C;

const E_ERROR = 45;
function strlen($str)
{
    return \strlen($str) - 1;
}

echo E_ERROR, "\n"; // prints "45"
echo INI_ALL, "\n"; // prints "7" - falls back to global INI_ALL

echo strlen('hi'), "\n"; // prints "1"
if (is_array('hi')) { // prints "is not array"
    echo "is array\n";
} else {
    echo "is not array\n";
}
```

## 이름 해석 규칙

> 원문: https://www.php.net/manual/en/language.namespaces.rules.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)

### 네임스페이스 이름 정의

| 구분 | 설명 | 예 |
| --- | --- | --- |
| 비한정 이름 (Unqualified name) | 네임스페이스 구분자가 없는 식별자 | `Foo` |
| 한정 이름 (Qualified name) | 네임스페이스 구분자가 있는 식별자 | `Foo\Bar` |
| 완전한 이름 (Fully qualified name) | 네임스페이스 구분자로 시작하는, 구분자가 있는 식별자. 네임스페이스 `\Foo` 도 완전한 이름임 | `\Foo\Bar` |
| 상대 이름 (Relative name) | `namespace` 로 시작하는 식별자 | `namespace\Foo\Bar` |

### 해석 규칙

- 1\. 완전한 이름은 항상 맨 앞 네임스페이스 구분자를 뺀 이름으로 해석됨
  - 예: `\A\B` → `A\B`
- 2\. 상대 이름은 항상 `namespace` 를 현재 네임스페이스로 바꾼 이름으로 해석됨
  - 전역 네임스페이스에서 쓰이면 `namespace\` 접두사가 제거됨
  - 예: 네임스페이스 `X\Y` 안의 `namespace\A` → `X\Y\A`. 같은 이름이 전역 네임스페이스에 있으면 → `A`
- 3\. 한정 이름은 첫 번째 세그먼트가 현재 클래스/네임스페이스 임포트 테이블에 따라 변환됨
  - 예: 네임스페이스 `A\B\C` 가 `C` 로 임포트되어 있으면 `C\D\E` → `A\B\C\D\E`
- 4\. 한정 이름에 적용되는 임포트 규칙이 없으면 현재 네임스페이스가 앞에 붙음
  - 예: 네임스페이스 `A\B` 안의 `C\D\E` → `A\B\C\D\E`
- 5\. 비한정 이름은 해당 심볼 종류의 현재 임포트 테이블에 따라 변환됨
  - 클래스 계열 이름은 클래스/네임스페이스 임포트 테이블, 함수 이름은 함수 임포트 테이블, 상수는 상수 임포트 테이블을 따름
  - 예: `use A\B\C;` 이후 `new C()` → `A\B\C()`
  - 마찬가지로 `use function A\B\foo;` 이후 `foo()` → `A\B\foo`
- 6\. 비한정 이름에 적용되는 임포트 규칙이 없고 클래스 계열 심볼을 가리키면 현재 네임스페이스가 앞에 붙음
  - 예: 네임스페이스 `A\B` 안의 `new C()` → `A\B\C`
- 7\. 비한정 이름에 적용되는 임포트 규칙이 없고 함수나 상수를 가리키며 코드가 전역 네임스페이스 밖에 있으면, 이름은 런타임에 해석됨
  - 코드가 네임스페이스 `A\B` 안에 있을 때 함수 `foo()` 호출의 해석 순서
    - 현재 네임스페이스의 함수 `A\B\foo()` 를 찾음
    - 전역 함수 `foo()` 를 찾아 호출을 시도함

#### 예제 #1 이름 해석 예시

```php
<?php
namespace A;
use B\D, C\E as F;

// function calls

foo();      // first tries to call "foo" defined in namespace "A"
            // then calls global function "foo"

\foo();     // calls function "foo" defined in global scope

my\foo();   // calls function "foo" defined in namespace "A\my"

F();        // first tries to call "F" defined in namespace "A"
            // then calls global function "F"

// class references

new B();    // creates object of class "B" defined in namespace "A"
            // if not found, it tries to autoload class "A\B"

new D();    // using import rules, creates object of class "D" defined in namespace "B"
            // if not found, it tries to autoload class "B\D"

new F();    // using import rules, creates object of class "E" defined in namespace "C"
            // if not found, it tries to autoload class "C\E"

new \B();   // creates object of class "B" defined in global scope
            // if not found, it tries to autoload class "B"

new \D();   // creates object of class "D" defined in global scope
            // if not found, it tries to autoload class "D"

new \F();   // creates object of class "F" defined in global scope
            // if not found, it tries to autoload class "F"

// static methods/namespace functions from another namespace

B\foo();    // calls function "foo" from namespace "A\B"

B::foo();   // calls method "foo" of class "B" defined in namespace "A"
            // if class "A\B" not found, it tries to autoload class "A\B"

D::foo();   // using import rules, calls method "foo" of class "D" defined in namespace "B"
            // if class "B\D" not found, it tries to autoload class "B\D"

\B\foo();   // calls function "foo" from namespace "B"

\B::foo();  // calls method "foo" of class "B" from global scope
            // if class "B" not found, it tries to autoload class "B"

// static methods/namespace functions of current namespace

A\B::foo();   // calls method "foo" of class "B" from namespace "A\A"
              // if class "A\A\B" not found, it tries to autoload class "A\A\B"

\A\B::foo();  // calls method "foo" of class "B" from namespace "A"
              // if class "A\B" not found, it tries to autoload class "A\B"
```

- `F()` 처럼 클래스 별칭(`C\E as F`)과 같은 이름의 함수 호출에는 클래스 임포트가 적용되지 않음 → 함수 임포트 테이블은 별개이기 때문

## FAQ: 네임스페이스에 대해 알아야 할 것들

> 원문: https://www.php.net/manual/en/language.namespaces.faq.php

- (PHP 5 >= 5.3.0, PHP 7, PHP 8)
- 이 FAQ는 두 부분으로 나뉨: 자주 묻는 질문(이름 해석 방식 위주), 그리고 완전히 이해하는 데 도움이 되는 구현 세부사항(임포트 충돌, 중첩 금지, 문자열 이스케이프, 정의되지 않은 상수, 특수 상수)

### 네임스페이스를 쓰지 않는다면 신경 써야 하는가?

- 아니오. 네임스페이스는 기존 코드나, 네임스페이스를 포함하지 않는 앞으로 작성할 코드에 어떤 영향도 주지 않음
- 원한다면 전역 코드에서 `$a = new \stdClass;` 처럼 쓸 수도 있으며, 이는 `$a = new stdClass;` 와 기능적으로 같음 (예제 #1, #2)

### 네임스페이스 안에서 내부 클래스나 전역 클래스를 어떻게 쓰는가?

- 예제 #3 요지 (`namespace foo;` 안에서)
  - `new \stdClass`, `\FilesystemIterator::CURRENT_AS_FILEINFO` 처럼 내부/전역 클래스는 `\` 를 붙여 참조
  - 파라미터 타입도 `\ArrayObject` 처럼 `\` 를 붙임 (원문은 7.1+ nullable `?\ArrayObject` 사용)
  - 내부/전역 클래스 상속: `class MyException extends \Exception {}`

### 네임스페이스 클래스, 함수, 상수를 그 네임스페이스 안에서 어떻게 쓰는가?

- 예제 #4 요지 (`namespace foo;` 안에서)
  - 현재 네임스페이스의 클래스는 `MyClass` 또는 `\foo\MyClass` 로 파라미터 타입에 쓸 수 있고, `class Extended extends MyClass {}` 로 상속 가능
  - 전역 함수/상수는 `\strlen("test")`, `\INI_ALL` 처럼 접근

### \my\name 이나 \name 같은 이름은 어떻게 해석되는가?

- `\` 로 시작하는 이름은 항상 보이는 그대로 해석됨
  - `\my\name` 은 실제로 `my\name`
  - `\Exception` 은 `Exception`

- 예제 #5 (`namespace foo;` 안에서): `new \my\name()` → `my\name` 클래스, `\strlen('hi')` → 전역 `strlen`, `\INI_ALL` → 전역 상수 `INI_ALL`

### my\name 같은 이름은 어떻게 해석되는가?

- 백슬래시를 포함하지만 백슬래시로 시작하지 않는 `my\name` 같은 이름은 두 가지 방식으로 해석될 수 있음
  - 다른 이름을 `my` 로 별칭 짓는 임포트 문이 있으면 `my\name` 의 `my` 에 그 별칭이 적용됨
  - 그렇지 않으면 현재 네임스페이스 이름이 `my\name` 앞에 붙음

- 예제 #6 (`namespace foo; use blah\blah as foo;` 일 때)
  - `new my\name()` → `foo\my\name` 클래스
  - `foo\bar::name()` → `blah\blah\bar` 클래스의 정적 메서드 `name`
  - `my\bar()` → 함수 `foo\my\bar`
  - `my\BAR` → 상수 `foo\my\BAR`

### name 같은 비한정 클래스 이름은 어떻게 해석되는가?

- 백슬래시가 없는 `name` 같은 클래스 이름은 두 가지 방식으로 해석될 수 있음
  - 다른 이름을 `name` 으로 별칭 짓는 임포트 문이 있으면 그 별칭이 적용됨
  - 그렇지 않으면 현재 네임스페이스 이름이 `name` 앞에 붙음

- 예제 #7 (`namespace foo; use blah\blah as foo;` 일 때)
  - `new name()` → `foo\name` 클래스
  - `foo::name()` → `blah\blah` 클래스의 정적 메서드 `name`

### name 같은 비한정 함수 이름이나 상수 이름은 어떻게 해석되는가?

- 백슬래시가 없는 `name` 같은 함수나 상수 이름은 두 단계로 해석됨
  - 먼저 현재 네임스페이스 이름을 `name` 앞에 붙임
  - 마지막으로, 그 상수나 함수 이름이 현재 네임스페이스에 없으면 전역 상수나 함수 이름이 존재할 경우 그것을 사용함

#### 예제 #8 비한정 함수 또는 상수 이름

```php
<?php
namespace foo;
use blah\blah as foo;

const FOO = 1;

function my() {
    print __FUNCTION__ . "\n";
}
function foo() {
    print __FUNCTION__ . "\n";
}
function sort(&$a)
{
    \sort($a); // calls the global function "sort"
    $a = array_flip($a);
    return $a;
}

my(); // calls "foo\my"
print strlen('hi') . "\n"; // calls global function "strlen" because "foo\strlen" does not exist
$arr = array(1,3,2);
$b = sort($arr); // calls function "foo\sort"
var_dump($b);
foo(); // calls function "foo\foo" - import is not applied

$a = FOO; // sets $a to value of constant "foo\FOO" - import is not applied
print $a;
$b = INI_ALL; // sets $b to value of global constant "INI_ALL"
print $b;
```

### 임포트 이름은 같은 파일에 정의된 클래스와 충돌하면 안 됨

- 다음 조합은 유효함
  - file1.php: `namespace my\stuff; class MyClass {}`
  - another.php: `namespace another; class thing {}`
  - file2.php: `namespace my\stuff;` 에서 두 파일을 include한 뒤 `use another\thing as MyClass; $a = new MyClass;` → `another\thing` 인스턴스 생성
- `my\stuff` 네임스페이스에 `MyClass` 가 있지만 정의가 별도 파일에 있으므로 이름 충돌이 없음
- 그러나 다음은 `MyClass` 가 `use` 문과 같은 파일에 정의되어 있어 fatal error 발생

```php
<?php
namespace my\stuff;
use another\thing as MyClass;
class MyClass {} // fatal error: MyClass conflicts with import statement
$a = new MyClass;
```

### 중첩 네임스페이스는 허용되지 않음

- PHP는 `namespace my\stuff { namespace nested { ... } }` 같은 네임스페이스 중첩을 허용하지 않음
- 대신 `namespace my\stuff\nested { class foo {} }` 처럼 쉽게 흉내 낼 수 있음

### 동적 네임스페이스 이름(따옴표로 감싼 식별자)은 백슬래시를 이스케이프해야 함

- 백슬래시는 문자열 안에서 이스케이프 문자로 쓰이므로, 문자열 안에서 쓸 때는 항상 두 번 써야 함
- 그렇지 않으면 의도치 않은 결과가 생길 위험이 있음

#### 예제 #9 큰따옴표 문자열 안에서 네임스페이스 이름 사용의 위험

```php
<?php
$a = "dangerous\name"; // \n is a newline inside double quoted strings!
$obj = new $a;

$a = 'not\at\all\dangerous'; // no problems here.
$obj = new $a;
```

- 작은따옴표 문자열 안에서는 백슬래시 이스케이프 시퀀스가 훨씬 안전하지만, 모든 문자열에서 백슬래시를 이스케이프하는 것을 모범 관례로 권장함

### 백슬래시를 포함해 참조한 정의되지 않은 상수는 fatal error로 종료됨

- `FOO` 처럼 비한정인 정의되지 않은 상수는, PHP가 `FOO` 를 상수 값으로 가정했다는 notice를 발생시킴
- 백슬래시를 포함한 상수(한정 또는 완전한 이름)는 찾지 못하면 fatal error를 발생시킴

#### 예제 #10 정의되지 않은 상수

```php
<?php
namespace bar;
$a = FOO; // produces notice - undefined constants "FOO" assumed "FOO";
$a = \FOO; // fatal error, undefined namespace constant FOO
$a = Bar\FOO; // fatal error, undefined namespace constant bar\Bar\FOO
$a = \Bar\FOO; // fatal error, undefined namespace constant Bar\FOO
```

- 참고: 비한정 상수의 notice 동작은 5.6/7.0 기준임. 7.2에서 deprecated 경고(E_WARNING)로 바뀌고 8.0부터는 `Error` 예외를 던짐

### 특수 상수 null, true, false 는 재정의할 수 없음

- 특수 내장 상수와 같은 이름의 네임스페이스 상수를 정의하려 하면 fatal error 발생

#### 예제 #11 정의되지 않은 상수

```php
<?php
namespace bar;
const NULL = 0; // fatal error;
const true = 'stupid'; // also fatal error;
// etc.
```

## 에러 처리 개요

> 원문: https://www.php.net/manual/en/language.error-handling.php

- 참고: 2026-10 매뉴얼 개편으로 `language.errors.php`, `language.errors.basics.php`, `language.errors.php7.php`, `language.exceptions.php`, `language.exceptions.extending.php` 가 제거되고 "Error Handling" 장과 `control-structures.try-catch/finally/throw` 페이지로 재편됨
  - 아래에서는 현재 페이지를 기준으로 하고, 제거된 페이지는 php/doc-en 저장소의 제거 직전 XML 소스에서 가져와 함께 번역함
- 에러는 애플리케이션 개발과 수명 주기의 정상적인 일부임 → PHP는 에러를 보고하고 다루는 여러 방법을 제공함
- 에러를 보고하는 두 가지 주요 메커니즘
  - Throwable 에러: `Error` 클래스 계층의 프로그래밍 에러와 `Exception` 클래스 계층의 복구 가능한 에러로 나뉨. `throw` 로 던지고 `catch` 로 잡을 수 있음
  - 진단 에러(Diagnostic errors): 여러 심각도(severity)로 분류됨
- 버전 관점
  - 5.6: `Exception` 계층만 존재함. `Throwable`, `Error` 는 없음. 엔진 에러는 진단 에러(E_ERROR, E_RECOVERABLE_ERROR 등)로만 보고됨
  - 7.0: `Throwable` 인터페이스와 `Error` 계층이 추가되어, 많은 fatal/recoverable fatal 에러가 `Error` 로 던져짐

## 진단 에러 (구 Errors 장의 Basics)

> 원문: https://www.php.net/manual/en/language.error-handling.diagnostic.php , 구 https://www.php.net/manual/en/language.errors.basics.php

- 구 Errors 장 소개: 아무리 조심해도 에러는 피할 수 없음. PHP는 흔한 코딩·런타임 문제에 대해 에러, 경고, 알림(notice)을 보고하며, 이를 탐지하고 다루는 법을 알면 디버깅이 쉬워짐
- 진단 에러는 전통적인 에러(traditional errors)라고도 함. 여러 상황을 알리는 데 쓰이며 필요에 따라 표시하거나 로그로 남길 수 있음
- PHP가 생성하는 모든 에러에는 타입이 있음 → 타입 목록과 동작은 `errorfunc.constants` 페이지 참고
- 기본적으로 PHP는 모든 진단 에러를 보고함
  - 8.0.0 이전에는 `E_NOTICE` 와 `E_DEPRECATED` 가 기본적으로 보고되지 않았음 → 5.6/7.0이 이 경우임
- Throwable 에러와 달리 대부분의 진단 에러는 정상 실행 흐름을 끊지 않음. `E_ERROR` 같은 치명적 진단은 스크립트를 종료시킴

### 보고, 표시, 로그 설정

- 보고 대상은 php.ini 지시어 `error_reporting` 또는 런타임 `error_reporting()` 호출로 제어함
  - 스크립트 실행 전에 발생하는 에러도 있으므로 설정 지시어로 지정하는 것을 강하게 권장함
- 개발 환경: 항상 `E_ALL` 로 설정해 PHP가 제기하는 문제를 알아채고 고쳐야 함
- 운영 환경: `E_ALL & ~E_NOTICE & ~E_DEPRECATED` 정도로 줄일 수 있지만, 잠재 문제를 조기에 경고해 주므로 많은 경우 `E_ALL` 도 적절함
- `display_errors`: 진단을 스크립트 출력에 표시할지 제어
  - 데이터베이스 비밀번호 같은 기밀 정보가 포함될 수 있으므로 운영 환경에서는 항상 끔
  - 개발 환경에서는 문제를 즉시 볼 수 있어 유용함
- `log_errors`: 켜면 `error_log` 에 지정된 파일이나 syslog에 진단을 기록함 → 운영 환경에서 발생 시점 기록과 이후 보고서 작성에 매우 유용함
- 개별 진단은 `@` 연산자로 억제할 수 있음
- 경고: 8.0.0 이전에는 스크립트를 종료시키는 치명적 진단도 `@` 로 억제할 수 있었음
  - 5.6/7.0에서 `@` 가 붙은 호출 안에서 fatal error가 나면 메시지 없이 스크립트가 죽을 수 있음
- 참고: PHP 버전 간에 진단이 추가·제거되거나, 심각도가 바뀌거나, Throwable 에러로 격상될 수 있음

### 사용자 정의 진단 핸들러

- 기본 처리가 부족하면 `set_error_handler()` 로 커스텀 핸들러를 설정할 수 있음
- `E_ERROR`, `E_PARSE` 같은 일부 진단은 이 방식으로 처리할 수 없음
- 처리 가능한 진단은 원하는 방식으로 처리 가능. 예: 사용자에게 에러 페이지를 보여주고, 이메일 발송처럼 로그보다 직접적으로 보고
- 또 다른 전형적 용도: `ErrorException` 으로 진단 에러를 예외로 격상

#### 예제 #1 진단 에러를 예외로 격상

```php
<?php
function exceptions_error_handler($severity, $message, $filename, $lineno) {
    if (error_reporting() & $severity) {
        throw new ErrorException($message, 0, $severity, $filename, $lineno);
    }
}

set_error_handler('exceptions_error_handler');
```

- 심각도가 현재 보고 대상에 포함되는지 반드시 확인해야 함 → 그렇지 않으면 억제된 진단에도 예외가 던져져 `@` 연산자가 깨짐
  - 구 매뉴얼 예제에는 이 검사가 없었음
- 구 매뉴얼 참고: 내부 PHP 함수는 주로 에러 보고를 쓰고 현대적인 객체 지향 확장만 예외를 씀. `ErrorException` 변환 기법은 치명적이지 않은 에러에만 동작함

### set_error_handler() 요점

> 원문: https://www.php.net/manual/en/function.set-error-handler.php

- (PHP 4 >= 4.0.1, PHP 5, PHP 7, PHP 8)
- `error_levels`(기본 `E_ALL`)에 지정한 타입에 대해서는 콜백이 `false` 를 반환하지 않는 한 표준 에러 핸들러가 완전히 우회됨
- `error_reporting()` 설정과 무관하게 핸들러가 호출됨 → 핸들러 안에서 `error_reporting()` 을 읽어 처리해야 함
- 핸들러가 반환하면 에러를 일으킨 문장의 다음 문장부터 실행이 계속됨. 중단하려면 핸들러가 `exit()` 를 호출해야 함
- 사용자 함수로 처리할 수 없는 타입
  - `E_ERROR`, `E_PARSE`, `E_CORE_ERROR`, `E_CORE_WARNING`, `E_COMPILE_ERROR`, `E_COMPILE_WARNING` (발생 위치 무관)
  - `set_error_handler()` 를 호출한 파일에서 발생한 대부분의 `E_STRICT`
- 스크립트 실행 전(예: 파일 업로드 처리 중)에 발생한 에러에는 핸들러가 호출되지 않음
- 핸들러 시그니처: `handler(int $errno, string $errstr, string $errfile = ?, int $errline = ?, array $errcontext = ?): bool`
  - `$errcontext`: 에러 지점의 활성 심볼 테이블. 7.2.0에서 deprecated, 8.0.0에서 제거 → 5.6/7.0에서는 전달됨
- 반환값: 이전 핸들러. 내장 핸들러였다면 `null`

## PHP 7의 에러

> 원문: https://www.php.net/manual/en/language.errors.php7.php (제거됨, doc-en `language/errors/php7.xml`)

- PHP 7은 대부분의 에러를 보고하는 방식을 바꿈
- PHP 5의 전통적인 에러 보고 메커니즘 대신, 대부분의 에러가 `Error` 예외를 던지는 방식으로 보고됨
- 일반 예외처럼 `Error` 도 처음으로 일치하는 `catch` 블록에 도달할 때까지 위로 전파됨
  - 일치하는 블록이 없으면 `set_exception_handler()` 로 설치한 기본 예외 핸들러가 호출됨
  - 기본 예외 핸들러도 없으면 fatal error로 변환되어 전통적인 에러처럼 처리됨
- `Error` 계층은 `Exception` 을 상속하지 않음
  - PHP 5에서 `catch (Exception $e) { ... }` 로 잡히지 않은 예외를 처리하던 코드는 `Error` 를 잡지 못함
  - `catch (Error $e) { ... }` 블록이나 `set_exception_handler()` 핸들러가 필요함

### Error 계층

- 매뉴얼의 현재 계층에 등장 버전을 덧붙임

```
Throwable                          (7.0)
├── Error                          (7.0)
│   ├── ArithmeticError            (7.0)
│   │   └── DivisionByZeroError    (7.0)
│   ├── AssertionError             (7.0)
│   ├── CompileError               (7.3)
│   │   └── ParseError             (7.0, 7.3부터 CompileError 하위)
│   ├── TypeError                  (7.0)
│   │   └── ArgumentCountError     (7.1)
│   ├── ValueError                 (8.0)
│   ├── UnhandledMatchError        (8.0)
│   ├── FiberError                 (8.1)
│   └── RequestParseBodyException  (8.4)
└── Exception
    └── ...
```

- 7.0 시점: `Throwable` → `Error` → { `ArithmeticError` → `DivisionByZeroError`, `AssertionError`, `ParseError`, `TypeError` }, `Throwable` → `Exception`
  - 7.0의 `ParseError` 는 `Error` 를 직접 상속함

### 5.6과 7.0의 차이, set_error_handler() 와의 관계

> 원문: https://www.php.net/manual/en/migration70.incompatible.php

- 많은 fatal error와 recoverable fatal error가 PHP 7에서 예외로 변환됨
  - 이 예외들은 `Error` 를 상속하고, `Error` 는 모든 예외의 새 기반 인터페이스인 `Throwable` 을 구현함
- 그 결과 예외가 대신 던져지므로 커스텀 에러 핸들러가 더 이상 호출되지 않을 수 있음
- 잡히지 않은 `Error` 예외는 새로운 fatal error를 일으킴

| 상황 | 5.6 | 7.0 |
| --- | --- | --- |
| null 등 비객체에 메서드 호출 | Fatal error(E_ERROR). `set_error_handler` 로도 못 잡음 | `Error` 던짐 → `catch` 가능 |
| 타입 힌트 위반 | Catchable fatal error(E_RECOVERABLE_ERROR). `set_error_handler` 로 처리 가능 | `TypeError` 던짐. 에러 핸들러 호출 안 됨 |
| `eval()` 안의 파싱 에러 | Parse error(E_PARSE) | `ParseError` 던짐 |
| `%` 의 0 나누기 | E_WARNING + `false` | `DivisionByZeroError` 던짐 |
| `/` 의 0 나누기 | E_WARNING + `false` | E_WARNING + `INF`/`-INF`/`NAN` (8.0부터 `DivisionByZeroError`) |
| 실패한 `assert()` (`assert.exception=1`) | 해당 없음 | `AssertionError` 던짐 |

- 0 나누기, `eval()`, 생성자 실패, `set_exception_handler()` 항목은 migration70 원문에 기술됨. 앞 두 행은 "fatal/recoverable fatal → `Error`" 원칙을 적용한 정리임
- 주의(7.0): 5.6에서 `set_error_handler()` 로 `E_RECOVERABLE_ERROR` 를 받아 예외로 바꾸던 코드는 7.0에서 핸들러가 호출되지 않음 → `catch (TypeError $e)` 또는 `catch (Error $e)` 로 옮겨야 함
- 내부 생성자는 실패 시 항상 예외를 던짐
  - 이전에는 일부 내부 클래스가 생성자 실패 시 `null` 이나 사용할 수 없는 객체를 반환했음
  - 이제 사용자 클래스와 마찬가지로 `Exception` 을 던짐
- 파서 에러는 `ParseError` 객체를 던짐 → `eval()` 의 에러 처리에 이를 잡는 `catch` 블록이 있어야 함
- 모든 `E_STRICT` 알림은 다른 레벨(E_NOTICE, E_WARNING, E_DEPRECATED 또는 제거)로 재분류됨. `E_STRICT` 상수는 유지되어 `error_reporting(E_ALL|E_STRICT)` 는 에러를 일으키지 않음

#### set_exception_handler() 가 Exception 객체를 받는다는 보장이 사라짐

- `Exception` 타입 선언을 쓴 예외 핸들러는 `Error` 가 던져질 때 fatal error를 일으킴
- 5와 7 양쪽에서 동작해야 하면 타입 선언을 제거하고, 7 전용이면 `Throwable` 로 바꿈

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

- 5.6/7.0 겸용 코드에서 모든 예외와 에러를 잡으려면 catch 블록을 나란히 둠 (multi-catch `|` 는 7.1+)
  - `catch (Exception $e) { ... } catch (Throwable $e) { ... }` 형태. 5.6에서 `Throwable` 은 없는 클래스지만 catch 절의 클래스 이름은 검사되지 않으므로 에러가 아님

## Throwable 에러

> 원문: https://www.php.net/manual/en/language.error-handling.throwable.php

- Throwable 에러는 정상적인 명령 흐름을 끊는 실행 이벤트임
- 던져지면 `catch` 블록에 잡히거나 전역 스코프에 도달할 때까지 호출 스택을 되감음(unwind). 그 과정에서 만나는 모든 `finally` 블록이 실행됨
- 잡히지 않으면 `set_exception_handler()` 로 설정한 핸들러가 있으면 거기로 전달되고, 없으면 fatal error로 종료됨
- PHP 코드에서 던지려면 `throw` 키워드를 사용하고, 처리하려면 해당 코드를 `try` 블록으로 감쌈
- 팁: SPL은 다양한 내장 예외를 제공함. `Exception` 을 상속해 커스텀 예외를 만들 수도 있음
- 경고: Throwable 객체는 복제할 수 없음
  - 복제 시 `Trying to clone an uncloneable object of class ClassName` 메시지의 `Error` 가 던져짐. 하위 클래스가 `__clone()` 을 선언해도 마찬가지
  - 5.6에서는 `Exception::__clone()` 이 `final private` 이므로 fatal error

### 전역 예외 핸들러

- `set_exception_handler()` 로 잡히지 않은 모든 Throwable에 대한 핸들러를 추가할 수 있음
- 전체 코드를 try-catch로 감싼 것과 비슷하지만, 이후 실행이 재개되지 않음 → 핸들러가 반환되면 스크립트가 종료됨

### Throwable 계층

- `Throwable` 아래 `Error`(ArithmeticError/DivisionByZeroError, AssertionError, CompileError/ParseError, TypeError/ArgumentCountError, ValueError, UnhandledMatchError, FiberError)와 `Exception` 이 있음 → 버전 표시는 위 "Error 계층" 참고
- `Exception` 에는 SPL 예외, 확장이 정의한 예외 등 많은 하위 클래스가 있음

## 예외: try / catch

> 원문: https://www.php.net/manual/en/control-structures.try-catch.php , 구 https://www.php.net/manual/en/language.exceptions.php

- 구 Exceptions 장 개요
  - PHP의 예외 모델은 다른 언어와 비슷함. 예외를 던지고(`throw`) 잡을(`catch`) 수 있고, 잠재적 예외를 잡기 위해 코드를 `try` 블록으로 감쌈
  - 일치하는 `catch` 가 현재 함수 스코프에 없으면 예외는 호출 스택을 따라 호출한 함수로 "버블업"함
  - 던지는 객체는 `Throwable` 의 인스턴스여야 하며, 아니면 PHP Fatal Error (5.6에서는 `Exception` 의 인스턴스여야 함)
  - 8.0.0부터 `throw` 는 표현식. 이전에는 문(statement)이었고 단독 줄에 있어야 했음

### try

- (PHP 5, PHP 7, PHP 8)
- `try` 블록은 처리가 필요한 Throwable 에러를 던질 수 있는 코드 구간을 구분함
- 최소 하나의 대응하는 `catch` 또는 `finally` 블록이 있어야 함
  - `finally` 는 5.5.0부터. 5.4 이하에서는 `catch` 가 필수
- `try` 블록에서 던져지면 PHP는 첫 번째로 일치하는 `catch` 블록을 찾고, 없으면 찾거나 전역 스코프에 도달할 때까지 스택을 되감음
- 잡히지 않은 객체는 `set_exception_handler()` 핸들러로 전달되고, 핸들러가 없으면 스크립트가 fatal error로 종료됨

### catch

- (PHP 5, PHP 7, PHP 8)
- 던져진 Throwable 에러에 어떻게 대응할지 정의함
- 처리할 수 있는 `Throwable` 하위 클래스(대개 `Exception`)를 하나 이상 지정하고, 선택적으로 예외를 대입할 변수를 지정함
  - 변수는 8.0.0 이전에는 필수 → 5.6/7.0에서는 반드시 `catch (Foo $e)` 형태
- 던져진 객체의 클래스와 일치하는 첫 번째 `catch` 블록이 처리함. 이후 다른 일치 블록에는 들어가지 않고 그 `catch` 블록 다음부터 정상 실행이 재개됨
- 예외가 없으면 순서상 마지막 `catch` 블록 다음부터 실행이 계속됨
- 예외가 던져지면 그 문장 다음 코드는 실행되지 않음
- 잡히지 않은 예외는 핸들러가 없으면 "`Uncaught Exception ...`" 메시지의 Fatal Error가 됨
- 참고: `Error` 객체는 프로그래밍 에러를 나타내므로 잡는 것을 권장하지 않음
- 7.1.0부터 파이프(`|`)로 여러 클래스를 지정 가능(multi-catch). 서로 다른 계층의 예외를 같은 방식으로 처리할 때 유용 → 5.6/7.0에서는 블록을 나눠야 함
- 8.0.0부터 변수 이름을 생략할 수 있음(`catch (SpecificException)`)

#### 예제 #1 예외 잡기

```php
<?php
try {
    throw new Exception('Error');
} catch (Exception $e) {
    echo 'Caught exception: ', $e->getMessage(), "\n";
}

// Continue execution
echo "Hello World\n";
```

- 출력

```
Caught exception: Error
Hello World
```

- 예제 #2 (7.1+): `MyException`, `MyOtherException` 을 정의하고 `catch (MyException | MyOtherException $e)` 로 잡아 `var_dump(get_class($e))` → `string(11) "MyException"`

- 예제 #3: `catch (FileNotFoundException $e)` 와 `catch (MissingPermissionException $e)` 를 나란히 두어 클래스별로 다르게 처리하는 여러 catch 블록 예제

- 예제 #4 중첩 예외: 안쪽 `try` 에서 `MyException('foo!')` 을 잡아 `throw $e;` 로 다시 던지면 바깥 `catch (Exception $e)` 가 잡아 `string(4) "foo!"` 출력
- 주의: `catch` 블록 안에서 던진 객체는 인접한 `catch` 블록에서 잡히지 않음
  - 예제 #5: `try { throw new A; } catch (A $e) { throw new B; } catch (B) { echo 'Hello'; }` → `Fatal error: Uncaught B` (`catch (B)` 의 변수 생략은 8.0+)
- 예제 #6 (8.0+): `catch (SpecificException)` 처럼 변수를 생략한 catch

## 예외: finally

> 원문: https://www.php.net/manual/en/control-structures.finally.php

- (PHP 5 >= 5.5.0, PHP 7, PHP 8)
- `catch` 블록 뒤에 또는 `catch` 대신 지정할 수 있음
- `try`, `catch` 블록 다음에 항상 실행됨. 정상 실행 흐름이 재개되기 전에 실행됨
  - `return` 이나 `yield` 를 만나도, Throwable 에러가 잡히지 않거나 다시 던져져도 실행됨
- 예외: 스크립트가 갑자기 종료되는 경우(`exit()` 호출, 최대 실행 시간 초과 같은 fatal error)
- 현재 매뉴얼 예제 #1은 `1/$x` 의 `DivisionByZeroError` 를 잡는 코드인데, `/` 연산자가 이 에러를 던지는 것은 8.0+ 동작임
- 5.6/7.0 기준으로는 구 매뉴얼 예제처럼 `inverse()` 안에서 `if (!$x) throw new Exception('Division by zero.');` 로 직접 던지고, `try/catch/finally` 두 번을 실행하는 형태가 맞음
  - 출력: `0.2`, `First finally.`, `Caught exception: Division by zero.`, `Second finally.`, `Hello World` 순서

- 호출 스택이 되감길 때 만나는 모든 `finally` 블록이 실행됨 → 인접한 `catch` 에서 잡히지 않아도 중첩된 `finally` 가 실행됨
  - 예제 #2: 안쪽 `try { throw new Exception(); } finally { echo "Inner finally\n"; }` 를 바깥 `try/catch/finally` 로 감싸면 `Inner finally`, `Outer finally` 순으로 출력

### finally 와 return

- `try` 나 `catch` 에서 `return` 을 만나도 `finally` 는 실행됨
- `return` 문은 만난 시점에 평가되지만 결과는 `finally` 실행 후에 반환됨
- `finally` 에도 `return` 이 있으면 `finally` 의 값이 반환됨
  - 예제 #3: `try` 에서 `return 'try'`, `finally` 에서 `return 'finally'` → `'finally'` 반환

#### 예제 #4 finally 블록과 return 의 상호작용

```php
<?php
function testReturnTry() {
    try {
        return 'try';
    } finally {
        echo 'finally ';
    }
}

function testReturnCatch() {
    try {
        throw new Exception('foo');
    } catch (Exception $e) {
        return 'catch';
    } finally {
        echo 'finally ';
    }
}

echo testReturnTry(), "\n";
echo testReturnCatch(), "\n";
```

- 출력

```
finally try
finally catch
```

- `finally` 안의 `return` 은 그 시점에 전파 중인 예외(잡히지 않은 `try` 의 예외, `catch` 에서 던지거나 다시 던진 예외)를 버림
  - 에러가 보고되지 않고, 예외가 없었던 것처럼 `finally` 의 값을 반환함

- 예제 #5: `catch` 에서 `throw $e;` 로 다시 던지고 `finally` 에서 `return 'finally';` 하면, 호출부의 `catch` 는 실행되지 않고 `Caught: Original exception`, `Within finally`, `finally` 가 출력됨

- `return` 과 달리 `break`, `continue`, `goto` 로 `finally` 를 빠져나가는 것은 허용되지 않음 → 컴파일 시간 fatal error
  - `finally` 안에 완전히 포함된 루프에서는 `break`, `continue` 사용 가능

### finally 와 try 양쪽의 예외

- `try` 와 `finally` 가 모두 예외를 던지면 `finally` 의 예외가 전파되고, `try` 의 예외는 그 이전 예외(previous)로 연결됨

- 예제 #6: `try` 에서 `Exception('Third', previous: Exception('Fourth'))`, `finally` 에서 `Exception('First', previous: Exception('Second'))` 를 던지면, 잡힌 예외의 `getPrevious()` 체인은 `First` → `Second` → `Third` → `Fourth` 순임
  - 원문은 named arguments(`message:`, `previous:`)를 사용 → 8.0+ 문법. 5.6/7.0에서는 `new Exception('Third', 0, new Exception('Fourth'))` 처럼 위치 인자로 씀

### 제너레이터 안의 finally

- 제너레이터 순회 중 Throwable 에러가 던져지면 제너레이터 안의 `finally` 가 실행됨 → 제너레이터가 호출 스택의 이전 요소이기 때문

- 예제 #7: `try { yield 1; yield 2; } ... finally { echo "finally\n"; }` 제너레이터를 `foreach` 로 돌다가 루프 본문에서 `throw new Exception();` 하면 `1`, `finally`, `outer catch` 순으로 출력
- `finally` 안에서 `yield` 할 수는 있지만, 에러가 `foreach` 안에서 잡히지 않으면 `Cannot yield from finally in a force-closed generator` `Error` 가 던져짐 (예제 #8: 위 예제의 `finally` 에 `yield 3;` 추가)

### finally 와 exit()

- `try` 나 `catch` 에서 `exit()` 가 호출되면 모든 `finally` 블록을 건너뜀 (중첩된 바깥 `finally` 포함)
  - 예: `try { echo 'quit'; exit(0); } finally { echo 'finally'; }` → `quit` 만 출력
- `finally` 안에서 `exit()` 가 호출되면 바깥의 모든 `finally` 를 건너뜀
- 제너레이터 `foreach` 안에서 `exit()` 를 호출할 때 제너레이터 내부 `finally` 의 실행 여부는 버전에 따라 다름
  - 7.1.14 이전, 7.2.0~7.2.1, 8.0.0 이상: 내부 `finally` 실행됨 (5.6/7.0 포함)
  - 7.1.14 이상 7.2 미만, 7.2.2 이상 8.0.0 미만: 실행되지 않음

## throw

> 원문: https://www.php.net/manual/en/control-structures.throw.php

- (PHP 5, PHP 7, PHP 8)
- `throw` 는 표현식이며 어떤 표현식 문맥에서도 쓸 수 있음. `Throwable` 객체를 인자로 받음
- 주의: 8.0.0 이전에는 표현식이 아닌 문이었음 → 5.6/7.0에서는 `foo() or throw ...`, `$x ?: throw ...` 불가
- `Throwable` 이 아닌 객체를 던지면 `Error` 가 던져짐
  - 사용자 클래스는 `Throwable` 을 직접 구현할 수 없으므로 던지는 객체는 `Error`, `Exception` 또는 그 하위 클래스 인스턴스여야 함

- 예제 #1: `throw new class {};` → `PHP Fatal error:  Uncaught Error: Cannot throw objects that do not implement Throwable` (익명 클래스는 7.0+ 문법)
- `throw` 후에는 정상 실행이 멈추고, `catch` 에 잡히거나 전역 스코프에 도달할 때까지 스택이 되감기며 그 과정의 모든 `finally` 가 실행됨
- 전역 스코프에 도달하면 `set_exception_handler()` 핸들러가 있으면 호출되고 반환 후 스크립트 종료. 없으면 던진 위치의 스택 트레이스를 담은 fatal error로 종료

#### 예제 #2 전역 스코프에서 예외 던지기

```php
<?php
echo "Before exception\n";
throw new Exception('Stop execution');
echo "After exception\n";
```

- 출력 예

```
Before exception
PHP Fatal error:  Uncaught Exception: Stop execution in Command line code:2
Stack trace:
#0 {main}
  thrown in Command line code on line 2
```

- 예제 #3은 함수 안에서 던지는 경우로, 스택 트레이스에 `#0 Command line code(7): foo()` 프레임이 추가됨

- 예제 #4 (8.0+): `do_something_risky() or throw new Exception('It did not work');` 처럼 표현식으로 사용 → `It did not work` 출력

## 예외 확장

> 원문: https://www.php.net/manual/en/language.exceptions.extending.php (제거됨, doc-en `language/exceptions.xml`), 현재 https://www.php.net/manual/en/language.error-handling.throwable.php

- 내장 `Exception` 클래스를 상속해 사용자 정의 예외를 정의할 수 있음
- 상속한 자식 클래스에서 접근 가능한 멤버
  - protected 프로퍼티: `$message`, `$code`, `$file`, `$line`
  - private 프로퍼티: `$string`(`__toString` 캐시), `$trace`, `$previous`
  - `final public` 메서드: `getMessage()`, `getCode()`, `getFile()`, `getLine()`, `getTrace()`, `getPrevious()`, `getTraceAsString()`
  - 오버라이드 가능: `__toString()`. `__clone()` 은 private으로 복제를 막음
- 버전 차이
  - 5.6: `class Exception` 은 인터페이스를 구현하지 않음. 생성자 세 번째 인자는 `Exception $previous = null`
  - 7.0: `class Exception implements Throwable`. 세 번째 인자는 `Throwable $previous = null`
  - `?Throwable` nullable 표기는 7.1+ 문법
- 생성자를 재정의한다면 `parent::__construct()` 를 호출해 모든 데이터가 올바르게 할당되도록 하는 것을 강하게 권장함
- 객체를 문자열로 표현할 때의 출력을 바꾸려면 `__toString()` 을 오버라이드할 수 있음
- 예외는 복제할 수 없음. 하위 클래스가 `__clone()` 을 선언해도 복제 시도 시 `Error` (5.6에서는 fatal error)

#### 예제 #1 Exception 확장

```php
<?php
class CustomException extends Exception
{
    // Redefine the constructor so message isn't optional
    public function __construct($message, $code = 0, ?Throwable $previous = null) {
        // some code

        // Ensure everything is assigned properly
        parent::__construct($message, $code, $previous);
    }

    // Custom string representation of object
    public function __toString() {
        return __CLASS__ . ": [{$this->code}]: {$this->message}\n";
    }

    public function customFunction() {
        echo "A custom function for this type of exception\n";
    }
}

try {
    throw new CustomException("Something happened", 5);
} catch (CustomException $e) {
    echo "Caught custom exception\n", $e;
    $e->customFunction();
}
```

- 출력

```
Caught custom exception
CustomException: [5]: Something happened
A custom function for this type of exception
```

- 5.6에서는 `?Throwable $previous = null` 을 `Exception $previous = null` 로, 7.0에서는 `Throwable $previous = null` 로 바꿔야 함
- 구 매뉴얼에는 `TestException` 클래스 생성자에서 인자에 따라 `MyException`/`Exception` 을 던지고, `catch (MyException $e)` 와 `catch (Exception $e)` 의 순서에 따라 어느 블록이 잡는지 보여주는 긴 예제가 있었음
  - 하위 클래스 예외는 먼저 나온 `catch (MyException ...)` 에, 상위 `Exception` 은 그 다음 `catch (Exception ...)` 에 잡힘
  - `catch (Exception $e)` 만 있으면 `MyException` 도 잡힘
  - 생성자에서 예외가 던져지면 `$o` 에는 대입되지 않음

## 미리 정의된 예외

> 원문: https://www.php.net/manual/en/reserved.exceptions.php

- 목록과 각 클래스 페이지의 소개·버전 요약. 각 클래스 페이지(`class.<이름>.php`)를 참고함

| 클래스 | 상위 | 버전 | 설명 |
| --- | --- | --- | --- |
| `Exception` | (7.0+ `Throwable` 구현) | 5, 7, 8 | 정상 동작 중 처리할 수 있는 예외의 기반 클래스 |
| `ErrorException` | `Exception` | 5.1.0+ | 에러 예외. `severity` 프로퍼티와 `getSeverity()` 추가. 생성자 `($message, $code, $severity = E_ERROR, $filename, $line, $previous)` |
| `ClosedGeneratorException` | `Exception` | 5.5.0+ | 닫힌 제너레이터에서 값을 가져오려 할 때 던져짐 |
| `Error` | (`Throwable` 구현) | 7.0+ | 프로그래밍 실수를 나타내는 에러의 기반 클래스. 정상 동작 중 처리하기보다 프로그램 수정이 필요한 에러 |
| `ArgumentCountError` | `TypeError` | 7.1.0+ | 사용자 정의 함수/메서드에 인자가 너무 적거나, 가변 인자가 아닌 내장 함수에 인자가 너무 많을 때 |
| `ArithmeticError` | `Error` | 7.0+ | 수학 연산 중 에러. 음수만큼 비트 시프트, 결과가 int 범위를 벗어나는 `intdiv()` 호출 등 |
| `AssertionError` | `Error` | 7.0+ | `assert()` 로 한 단언이 실패할 때 |
| `DivisionByZeroError` | `ArithmeticError` | 7.0+ | 0으로 나누려 할 때 (7.0에서는 `%`, `intdiv()` 만. `/` 는 8.0+) |
| `CompileError` | `Error` | 7.3.0+ | 이전에 fatal error를 내던 일부 컴파일 에러 |
| `ParseError` | `CompileError` (7.3 이전 `Error`) | 7.0+ | PHP 코드 파싱 중 에러. 예: `eval()` 호출 시 |
| `TypeError` | `Error` | 7.0+ | 프로퍼티 타입(7.4+), 인자 타입, 반환 타입 불일치 시 |
| `ValueError` | `Error` | 8.0+ | |
| `UnhandledMatchError` | `Error` | 8.0+ | |
| `FiberError` | `Error` | 8.1+ | |
| `RequestParseBodyException` | `Exception` | 8.4+ | |

- `TypeError` Changelog: 7.1.0부터 strict 모드에서 내장 함수에 잘못된 개수의 인자를 넘기면 일반 `TypeError` 대신 더 구체적인 `ArgumentCountError` 가 던져짐
- SPL 예외도 참고

### Exception / Throwable 메서드

| 메서드 | 설명 |
| --- | --- |
| `__construct($message = "", $code = 0, $previous = null)` | 예외 생성 |
| `getMessage()` | 메시지 |
| `getPrevious()` | 이전 Throwable (5.3.0+) |
| `getCode()` | 코드 |
| `getFile()` | 예외가 생성된 파일 |
| `getLine()` | 예외가 생성된 줄 |
| `getTrace()` | 스택 트레이스 배열 |
| `getTraceAsString()` | 스택 트레이스 문자열 |
| `__toString()` | 문자열 표현 (유일하게 오버라이드 가능) |
| `__clone()` | private. 복제 금지 |

- `Throwable` (7.0+): `throw` 문으로 던질 수 있는 모든 객체(`Error`, `Exception` 포함)의 기반 인터페이스
  - PHP 클래스는 `Throwable` 을 직접 구현할 수 없고 `Exception` 을 상속해야 함
  - 위 표의 `getMessage()` ~ `__toString()` 을 선언함. 8.0.0부터 `Stringable` 을 확장함

## 미리 정의된 인터페이스와 클래스

> 원문: https://www.php.net/manual/en/reserved.interfaces.php

- 목록: Traversable, Iterator, IteratorAggregate, InternalIterator(8.0+), Throwable, Countable, ArrayAccess, Serializable, Closure, stdClass, Generator, Fiber(8.1+), WeakReference(7.4+), WeakMap(8.0+), Stringable(8.0+), UnitEnum/BackedEnum(8.1+), SortDirection, SensitiveParameterValue(8.2+), `__PHP_Incomplete_Class`
- 아래 메서드 시그니처는 8.x 매뉴얼의 반환 타입을 생략해 적음 (5.6/7.0 인터페이스에는 반환 타입 선언이 없음)

| 이름 | 버전 | 요약 |
| --- | --- | --- |
| `Traversable` | 5, 7, 8 | `foreach` 로 순회 가능한지 감지하는 인터페이스. 메서드 없음. 단독 구현 불가, `Iterator` 나 `IteratorAggregate` 로 구현해야 함 (8.0.0부터 추상 클래스는 구현 가능). 내장 클래스는 이것만 구현해도 `foreach` 가능 |
| `Iterator` | 5, 7, 8 | 외부 반복자 또는 내부적으로 스스로 반복 가능한 객체용. `current()`, `key()`, `next()`, `rewind()`, `valid()` |
| `IteratorAggregate` | 5, 7, 8 | 외부 반복자를 생성하는 인터페이스. `getIterator()` 가 `Traversable` 반환 |
| `Throwable` | 7.0+ | 위 "미리 정의된 예외" 참고 |
| `Countable` | 5.1.0+ | 구현하면 `count()` 함수에 사용 가능. `count()` |
| `ArrayAccess` | 5, 7, 8 | 객체를 배열처럼 접근. `offsetExists($offset)`, `offsetGet($offset)`, `offsetSet($offset, $value)`, `offsetUnset($offset)` |
| `Serializable` | 5.1.0+ | 커스텀 직렬화. `serialize()`, `unserialize($data)`. 구현하면 `__sleep()`/`__wakeup()` 미지원. 역직렬화 시 `__construct()` 대신 `unserialize()` 가 생성자처럼 호출됨. 7.4.0+ 에서는 `__serialize()`/`__unserialize()` 권장, 8.1.0부터 이들 없이 구현하면 deprecation 경고 |
| `Closure` | 5.3.0+ | 익명 함수를 나타내는 클래스. `bind()`, `bindTo()` (5.4+), `call()` (7.0+), `fromCallable()` (7.1+). 직렬화 불가 |
| `Generator` | 5.5.0+ | 제너레이터가 반환하는 객체. `final`, `Iterator` 구현, `new` 로 생성 불가 |

### Generator 메서드

| 메서드 | 버전 | 설명 |
| --- | --- | --- |
| `current()` | 5.5+ | yield된 값 |
| `key()` | 5.5+ | yield된 키 |
| `next()` | 5.5+ | 제너레이터 실행 재개 |
| `rewind()` | 5.5+ | 첫 `yield` 까지(포함) 실행 |
| `send($value)` | 5.5+ | 값을 현재 `yield` 표현식의 결과로 보내고 실행 재개 |
| `throw($exception)` | 5.5+ | 제너레이터 안으로 예외를 던짐 |
| `valid()` | 5.5+ | 반복자가 닫혔는지 확인 |
| `getReturn()` | 7.0+ | 제너레이터의 반환값 |
| `__wakeup()` | 5.5+ | 직렬화 콜백 |

## SPL 예외

> 원문: https://www.php.net/manual/en/spl.exceptions.php

- SPL은 표준 예외 집합을 제공함. 모두 5.1 이후부터 존재함

```
LogicException (extends Exception)
├── BadFunctionCallException
│   └── BadMethodCallException
├── DomainException
├── InvalidArgumentException
├── LengthException
└── OutOfRangeException
RuntimeException (extends Exception)
├── OutOfBoundsException
├── OverflowException
├── RangeException
├── UnderflowException
└── UnexpectedValueException
```

## 제너레이터

> 원문: https://www.php.net/manual/en/language.generators.php

- 목차: 제너레이터 개요, 제너레이터 문법, 제너레이터와 Iterator 객체 비교
- 버전: 제너레이터 자체는 5.5.0+. `yield from` 과 제너레이터 `return`(`getReturn()`)은 7.0.0+

## 제너레이터 개요

> 원문: https://www.php.net/manual/en/language.generators.overview.php

- (PHP 5 >= 5.5.0, PHP 7, PHP 8)
- 제너레이터는 `Iterator` 인터페이스를 구현하는 클래스를 만드는 오버헤드나 복잡함 없이 간단한 반복자를 구현하는 쉬운 방법을 제공함
- 배열을 미리 메모리에 만들지 않고 `foreach` 루프에 데이터를 제공함
  - 배열을 미리 만들면 메모리 한도를 넘거나 생성에 상당한 처리 시간이 들 수 있음
- 제너레이터 함수는 일반 함수와 같지만, 한 번 `return` 하는 대신 순회할 값을 제공하기 위해 필요한 만큼 여러 번 `yield` 할 수 있음
- 반복자와 마찬가지로 임의 접근(random access)은 불가능함
- 예: `range()` 를 제너레이터로 재구현
  - 표준 `range()` 는 모든 값을 담은 배열을 만들어 반환해야 하므로 큰 배열이 생길 수 있음. `range(0, 1000000)` 은 10MB 이상의 메모리를 사용함
  - 대안인 `xrange()` 제너레이터는 `Iterator` 객체를 만들고 제너레이터의 현재 상태를 내부적으로 추적할 만큼의 메모리만 필요함 → 1KB 미만

#### 예제 #1 range() 를 제너레이터로 구현

```php
<?php
function xrange($start, $limit, $step = 1) {
    if ($start <= $limit) {
        if ($step <= 0) {
            throw new LogicException('Step must be positive');
        }

        for ($i = $start; $i <= $limit; $i += $step) {
            yield $i;
        }
    } else {
        if ($step >= 0) {
            throw new LogicException('Step must be negative');
        }

        for ($i = $start; $i >= $limit; $i += $step) {
            yield $i;
        }
    }
}

/*
 * Note that both range() and xrange() result in the same
 * output below.
 */

echo 'Single digit odd numbers from range():  ';
foreach (range(1, 9, 2) as $number) {
    echo "$number ";
}
echo "\n";

echo 'Single digit odd numbers from xrange(): ';
foreach (xrange(1, 9, 2) as $number) {
    echo "$number ";
}
```

- 출력

```
Single digit odd numbers from range():  1 3 5 7 9
Single digit odd numbers from xrange(): 1 3 5 7 9
```

### Generator 객체

- 제너레이터 함수를 호출하면 내부 `Generator` 클래스의 새 객체가 반환됨
- 이 객체는 전진 전용(forward-only) 반복자 객체와 거의 같은 방식으로 `Iterator` 인터페이스를 구현함
- 제너레이터 상태를 조작하는 메서드를 제공함 → 값을 보내거나 반환값을 받는 것 포함

## 제너레이터 문법

> 원문: https://www.php.net/manual/en/language.generators.syntax.php

- 제너레이터 함수는 일반 함수와 같아 보이지만, 값을 반환하는 대신 필요한 만큼 값을 `yield` 함
- `yield` 를 포함한 함수는 모두 제너레이터 함수임
- 제너레이터 함수를 호출하면 순회 가능한 객체가 반환됨
  - 그 객체를 순회하면(예: `foreach`) PHP는 값이 필요할 때마다 객체의 반복 메서드를 호출함
  - 제너레이터가 값을 yield하면 다음 값이 필요할 때 재개할 수 있도록 상태를 저장함
- 더 yield할 값이 없으면 제너레이터는 그냥 반환하고, 호출 코드는 배열의 값이 다 떨어진 것처럼 계속 진행함
- 참고: 제너레이터는 값을 반환할 수 있고 `Generator::getReturn()` 으로 가져올 수 있음 (7.0+)
  - 5.6: 제너레이터 안에서는 값 없는 `return;` 만 허용되며, 값을 반환하면 컴파일 에러

### yield 키워드

- 제너레이터 함수의 핵심은 `yield` 키워드임
- 가장 단순한 형태의 `yield` 문은 `return` 문과 비슷해 보임
  - 차이: 함수 실행을 멈추고 반환하는 대신, 제너레이터를 순회하는 코드에 값을 제공하고 제너레이터 함수의 실행을 일시 정지함

#### 예제 #1 값을 yield 하는 간단한 예

```php
<?php
function gen_one_to_three() {
    for ($i = 1; $i <= 3; $i++) {
        // Note that $i is preserved between yields.
        yield $i;
    }
}

$generator = gen_one_to_three();
foreach ($generator as $value) {
    echo "$value\n";
}
```

- 출력

```
1
2
3
```

- 참고: 내부적으로 연관 배열이 아닌 배열처럼 순차적 정수 키가 yield된 값과 짝지어짐

### yield 를 표현식으로 사용 (send)

> 원문: https://www.php.net/manual/en/generator.send.php

- `yield` 는 표현식으로 쓸 수 있으며, 그 값은 `Generator::send()` 로 보낸 값임
- `send()` 는 주어진 값을 현재 `yield` 표현식의 결과로 제너레이터에 보내고 실행을 재개함
- 호출 시 제너레이터가 `yield` 표현식에 있지 않으면, 먼저 첫 `yield` 까지 진행한 뒤 값을 보냄 → Python처럼 `next()` 로 "준비(prime)"할 필요 없음
- 반환값: yield된 값
- 주의(5.6): PHP 5에서는 대입식 오른쪽 같은 표현식 문맥에서 값과 함께 `yield` 를 쓰려면 `$data = (yield $value);` 처럼 괄호로 감싸야 함. 7.0부터 `yield` 가 우결합 연산자로 바뀌어 괄호가 필요 없음

#### 예제 #1 Generator::send() 로 값 주입

```php
<?php
function printer() {
    echo "I'm printer!".PHP_EOL;
    while (true) {
        $string = yield;
        echo $string.PHP_EOL;
    }
}

$printer = printer();
$printer->send('Hello world!');
$printer->send('Bye world!');
?>
```

- 출력

```
I'm printer!
Hello world!
Bye world!
```

### 키와 함께 값 yield

- PHP는 연관 배열을 지원하며 제너레이터도 마찬가지임
- 단순 값 외에 키를 함께 yield할 수 있음. 문법은 연관 배열 정의와 매우 비슷함

#### 예제 #2 키/값 쌍 yield

```php
<?php
/*
 * The input is semi-colon separated fields, with the first
 * field being an ID to use as a key.
 */

$input = <<<'EOF'
1;PHP;Likes dollar signs
2;Python;Likes whitespace
3;Ruby;Likes blocks
EOF;

function input_parser($input) {
    foreach (explode("\n", $input) as $line) {
        $fields = explode(';', $line);
        $id = array_shift($fields);

        yield $id => $fields;
    }
}

foreach (input_parser($input) as $id => $fields) {
    echo "$id:\n";
    echo "    $fields[0]\n";
    echo "    $fields[1]\n";
}
```

- 출력

```
1:
    PHP
    Likes dollar signs
2:
    Python
    Likes whitespace
3:
    Ruby
    Likes blocks
```

- 참고: nowdoc(`<<<'EOF'`)은 5.3+ 문법이므로 5.6에서도 동작함

### null 값 yield

- 인자 없이 `yield` 를 호출하면 자동 키와 함께 `null` 값을 yield함

- 예제 #3: `foreach (range(1, 3) as $i) { yield; }` 를 `iterator_to_array()` 로 모으면 키 0~2에 `NULL` 3개가 담긴 배열이 됨

### 참조로 yield

- 제너레이터 함수는 값뿐 아니라 참조로도 yield할 수 있음
- 함수에서 참조를 반환하는 것과 같은 방식으로, 함수 이름 앞에 앰퍼샌드(`&`)를 붙임

#### 예제 #4 참조로 값 yield

```php
<?php
function &gen_reference() {
    $value = 3;

    while ($value > 0) {
        yield $value;
    }
}

/*
 * Note that we can change $number within the loop, and
 * because the generator is yielding references, $value
 * within gen_reference() changes.
 */
foreach (gen_reference() as &$number) {
    echo (--$number).'... ';
}
```

- 출력

```
2... 1... 0...
```

### yield from 을 통한 제너레이터 위임 (7.0+)

- 제너레이터 위임은 `yield from` 키워드로 다른 제너레이터, `Traversable` 객체, 배열에서 값을 yield하게 해 줌
- 바깥 제너레이터는 안쪽 제너레이터/객체/배열이 더 이상 유효하지 않을 때까지 모든 값을 yield하고, 그 뒤 바깥 제너레이터의 실행이 계속됨
- 제너레이터에 `yield from` 을 쓰면 `yield from` 표현식은 안쪽 제너레이터가 반환한 값도 반환함
- 5.6에는 없음 → 5.6에서는 `foreach ($inner as $k => $v) { yield $k => $v; }` 로 직접 위임해야 함

#### 주의: 배열로 저장할 때 (예: iterator_to_array())

- `yield from` 은 키를 초기화하지 않음 → `Traversable` 객체나 배열이 반환한 키를 그대로 유지함
- 따라서 일부 값이 다른 `yield` 나 `yield from` 과 같은 키를 공유할 수 있고, 배열에 넣을 때 같은 키의 이전 값을 덮어씀
- 흔한 경우: `iterator_to_array()` 는 기본적으로 키가 있는 배열을 반환하므로 예상치 못한 결과가 나올 수 있음
  - 두 번째 인자 `preserve_keys` 를 `false` 로 주면 키를 무시하고 모든 값을 모을 수 있음

#### 예제 #5 yield from 과 iterator_to_array()

```php
<?php
function inner() {
    yield 1; // key 0
    yield 2; // key 1
    yield 3; // key 2
}
function gen() {
    yield 0; // key 0
    yield from inner(); // keys 0-2
    yield 4; // key 1
}
// pass false as second parameter to get an array [0, 1, 2, 3, 4]
var_dump(iterator_to_array(gen()));
```

- 출력

```
array(3) {
  [0]=>
  int(1)
  [1]=>
  int(4)
  [2]=>
  int(3)
}
```

- 예제 #6: `yield 1; yield 2; yield from [3, 4]; yield from new ArrayIterator([5, 6]); yield from seven_eight(); yield 9; yield 10;` 처럼 배열, `Traversable`, 다른 제너레이터(중첩 위임 포함)에 위임하면 `1 2 3 4 5 6 7 8 9 10` 출력. 예제 #7은 마지막 부분을 `return yield from nine_ten();` 로 바꾼 버전

#### 예제 #7 yield from 과 반환값

```php
<?php
function count_to_ten() {
    yield 1;
    yield 2;
    yield from [3, 4];
    yield from new ArrayIterator([5, 6]);
    yield from seven_eight();
    return yield from nine_ten();
}

function seven_eight() {
    yield 7;
    yield from eight();
}

function eight() {
    yield 8;
}

function nine_ten() {
    yield 9;
    return 10;
}

$gen = count_to_ten();
foreach ($gen as $num) {
    echo "$num ";
}
echo $gen->getReturn();
```

- 출력

```
1 2 3 4 5 6 7 8 9 10
```

### 제너레이터 반환 표현식 (7.0+)

> 원문: https://www.php.net/manual/en/migration70.new-features.php , https://www.php.net/manual/en/generator.getreturn.php

- 5.5에서 도입된 제너레이터 기능을 기반으로, 제너레이터 안에서 `return` 문으로 최종 표현식을 반환할 수 있게 됨 (참조 반환은 불가)
- 이 값은 `Generator::getReturn()` 으로 가져오며, 제너레이터가 값 yield를 모두 마친 뒤에만 사용할 수 있음
- 코루틴 계산 등에서 최종 값을 클라이언트 코드가 따로 처리할 수 있게 해 줌 → 최종 값이 yield되었는지 먼저 확인하게 하는 것보다 훨씬 단순함

- 예제는 `yield 1; yield 2; return 3;` 인 익명 제너레이터를 `foreach` 로 돈 뒤 `$gen->getReturn()` 을 출력해 `1`, `2`, `3` 을 출력함
  - 원문 예제는 `(function() { ... })()` 즉시 호출을 사용함 → 이 문법은 7.0+ (통일된 변수 문법)

## 제너레이터와 Iterator 객체 비교

> 원문: https://www.php.net/manual/en/language.generators.comparison.php

- 제너레이터의 주된 장점은 단순함임
- `Iterator` 클래스를 구현하는 것보다 훨씬 적은 상용구 코드로 작성할 수 있고, 일반적으로 가독성도 훨씬 좋음
- 예: 다음 함수와 클래스는 동등함

```php
<?php
function getLinesFromFile($fileName) {
    if (!$fileHandle = fopen($fileName, 'r')) {
        return;
    }

    while (false !== $line = fgets($fileHandle)) {
        yield $line;
    }

    fclose($fileHandle);
}

// versus...

class LineIterator implements Iterator {
    protected $fileHandle;

    protected $line;
    protected $i;

    public function __construct($fileName) {
        if (!$this->fileHandle = fopen($fileName, 'r')) {
            throw new RuntimeException('Couldn\'t open file "' . $fileName . '"');
        }
    }

    public function rewind() {
        fseek($this->fileHandle, 0);
        $this->line = fgets($this->fileHandle);
        $this->i = 0;
    }

    public function valid() {
        return false !== $this->line;
    }

    public function current() {
        return $this->line;
    }

    public function key() {
        return $this->i;
    }

    public function next() {
        if (false !== $this->line) {
            $this->line = fgets($this->fileHandle);
            $this->i++;
        }
    }

    public function __destruct() {
        fclose($this->fileHandle);
    }
}
```

- 이 유연함에는 대가가 있음
  - 제너레이터는 전진 전용 반복자이며, 순회가 시작된 뒤에는 되감을(rewind) 수 없음
  - 같은 제너레이터를 여러 번 순회할 수도 없음 → 제너레이터 함수를 다시 호출해 새로 만들어야 함
- 함께 보기: 객체 순회(Object Iteration)
