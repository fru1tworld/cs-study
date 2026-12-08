# 클래스와 객체 기초

## 클래스와 객체 (Classes and Objects)

> 원문: https://www.php.net/manual/en/language.oop5.php

### 목차

- Introduction (소개)
- The Basics (기본)
- Properties (프로퍼티)
- Property Hooks (프로퍼티 훅) - 8.4에서 추가, 이 문서에서는 다루지 않음
- Class Constants (클래스 상수)
- Autoloading Classes (클래스 자동 로딩)
- Constructors and Destructors (생성자와 소멸자)
- Visibility (가시성)
- Object Inheritance (객체 상속)
- Scope Resolution Operator (::) (범위 지정 연산자)
- Static Keyword (static 키워드)
- Class Abstraction (클래스 추상화)
- Object Interfaces (객체 인터페이스)
- 이후 항목(Traits, Anonymous classes, Overloading, Object Iteration, Magic Methods, Final Keyword, Object Cloning, Comparing Objects, Late Static Bindings, Objects and references, Object Serialization, Covariance and Contravariance, Lazy Objects, OOP Changelog)은 다음 문서에서 다룸

## 소개

> 원문: https://www.php.net/manual/en/oop5.intro.php

- PHP는 완전한 객체 모델을 포함함
- 주요 기능
  - 가시성(visibility)
  - 추상(abstract) 클래스/메서드와 final 클래스/메서드
  - 추가 매직 메서드
  - 인터페이스
  - 클로닝(cloning)
- PHP는 객체를 참조(reference) 또는 핸들(handle)처럼 다룸
  - 각 변수는 객체 전체의 복사본이 아니라 객체 참조를 담음
  - 자세한 내용은 "Objects and References" 페이지 참고
- 팁: Userland Naming Guide(사용자 영역 명명 가이드)도 참고

## 기본

> 원문: https://www.php.net/manual/en/language.oop5.basic.php

### class

- 기본 클래스 정의는 `class` 키워드로 시작하고, 클래스 이름, 중괄호 한 쌍이 뒤따름
  - 중괄호 안에 클래스에 속하는 프로퍼티와 메서드 정의를 둠
- 클래스 이름은 PHP 예약어가 아니라면 유효한 레이블 무엇이든 가능함
  - 8.4.0부터 단일 밑줄 `_` 을 클래스 이름으로 쓰는 것은 deprecated
- 유효한 클래스 이름은 문자 또는 밑줄로 시작하고, 이후 문자/숫자/밑줄이 임의 개수 이어짐
  - 정규표현식으로는 `^[a-zA-Z_\x80-\xff][a-zA-Z0-9_\x80-\xff]*$`
- 클래스는 자체 상수, 변수("프로퍼티"라 부름), 함수("메서드"라 부름)를 가질 수 있음

#### 예제 #1 간단한 클래스 정의

```php
<?php
class SimpleClass
{
    // property declaration
    public $var = 'a default value';

    // method declaration
    public function displayVar() {
        echo $this->var;
    }
}
?>
```

- 의사 변수(pseudo-variable) `$this` 는 메서드가 객체 컨텍스트에서 호출될 때 사용 가능함
  - `$this` 는 호출한 객체의 값임

#### 경고: non-static 메서드의 정적 호출

- 현재(8.0+) non-static 메서드를 정적으로 호출하면 `Error` 를 던짐
- 8.0.0 이전에는 deprecation 알림을 발생시키고 `$this` 는 정의되지 않음
- 5.6 / 7.0 동작 차이
  - 5.6: non-static 메서드의 정적 호출은 `E_STRICT`. 다른 객체 컨텍스트 안에서 정적으로 호출하면(incompatible context) 호출한 쪽의 `$this` 가 그대로 전달되고 `E_DEPRECATED` 발생
  - 7.0: `E_DEPRECATED` 로 상향. incompatible context에서도 `$this` 가 정의되지 않음
- 주의(7.0): 5.6에서 다른 클래스 메서드 안에서 `A::foo()` 처럼 호출해 호출자의 `$this` 를 빌려 쓰던 코드는 7.0에서 `$this` 가 없어져 동작이 깨짐

#### 예제 #2 `$this` 의사 변수 예제

```php
<?php
class A
{
    function foo()
    {
        if (isset($this)) {
            echo '$this is defined (';
            echo get_class($this);
            echo ")\n";
        } else {
            echo "\$this is not defined.\n";
        }
    }
}

class B
{
    function bar()
    {
        A::foo();
    }
}

$a = new A();
$a->foo();

A::foo();

$b = new B();
$b->bar();

B::bar();
?>
```

- PHP 7에서의 출력

```
$this is defined (A)

Deprecated: Non-static method A::foo() should not be called statically in %s  on line 27
$this is not defined.

Deprecated: Non-static method A::foo() should not be called statically in %s  on line 20
$this is not defined.

Deprecated: Non-static method B::bar() should not be called statically in %s  on line 32

Deprecated: Non-static method A::foo() should not be called statically in %s  on line 20
$this is not defined.
```

- PHP 8에서의 출력

```
$this is defined (A)

Fatal error: Uncaught Error: Non-static method A::foo() cannot be called statically in %s :27
Stack trace:
#0 {main}
  thrown in %s  on line 27
```

- 참고: 5.6에서는 `$b->bar()` 안의 `A::foo()` 호출 시 `$this` 가 B 객체로 정의되어 `$this is defined (B)` 가 출력됨(위 7.0 동작과 다른 부분)

#### readonly 클래스

- 8.2.0에서 추가. 클래스에 `readonly` 수정자를 붙여 모든 선언 프로퍼티를 readonly로 만들고 동적 프로퍼티 생성을 막음
- 5.6/7.0에는 없는 기능이므로 상세 내용 생략

### new

- 클래스의 인스턴스를 만들려면 `new` 키워드를 사용해야 함
- 생성자가 에러 시 예외(Exception)를 던지도록 정의되어 있지 않은 한 객체는 항상 생성됨
- 클래스는 인스턴스화 전에 정의되어 있어야 함(경우에 따라 필수 요구사항)
- 클래스 이름을 담은 문자열 변수를 `new` 와 함께 쓰면 해당 클래스의 새 인스턴스가 생성됨
  - 클래스가 네임스페이스 안에 있으면 완전한 이름(fully qualified name)을 써야 함
- 참고: 생성자에 넘길 인자가 없으면 클래스 이름 뒤 괄호를 생략할 수 있음

#### 예제 #3 인스턴스 생성

```php
<?php
class SimpleClass {
}

$instance = new SimpleClass();
var_dump($instance);

// This can also be done with a variable:
$className = 'SimpleClass';
$instance = new $className(); // new SimpleClass()
var_dump($instance);
?>
```

- 임의 표현식과 함께 쓰는 `new (expr)` 는 8.0.0에서 추가됨 (5.6/7.0에서는 사용 불가)
- 클래스 컨텍스트에서는 `new self`, `new parent` 로 새 객체를 생성할 수 있음
- 이미 생성된 인스턴스를 새 변수에 대입하면 새 변수는 같은 인스턴스에 접근함
  - 함수에 인스턴스를 넘길 때도 동일하게 동작함
  - 복사본이 필요하면 클로닝(`clone`)으로 만듦

#### 예제 #5 객체 대입

```php
<?php
class SimpleClass {
    public string $var;
}

$instance = new SimpleClass();

$assigned   =  $instance;
$reference  =& $instance;

$instance->var = '$assigned will have this value';

$instance = null; // $instance and $reference become null

var_dump($instance);
var_dump($reference);
var_dump($assigned);
?>
```

- 위 예제의 출력

```
NULL
NULL
object(SimpleClass)#1 (1) {
  ["var"]=>
  string(30) "$assigned will have this value"
}
```

- 참고: 예제의 `public string $var;` 는 typed property(7.4+). 5.6/7.0에서는 `public $var;` 로 써야 함
- `$assigned` 는 객체 핸들의 복사본을 가지므로 `$instance = null` 이후에도 객체를 계속 가리킴
- `$reference` 는 변수 `$instance` 자체의 참조이므로 함께 `NULL` 이 됨

#### 예제 #6 새 객체 생성

- 객체 인스턴스는 여러 방식으로 생성할 수 있음

```php
<?php

class Test
{
    public static function getNew()
    {
        return new static();
    }
}

class Child extends Test {}

$obj1 = new Test(); // By the class name
$obj2 = new $obj1(); // Through the variable containing an object
var_dump($obj1 !== $obj2);

$obj3 = Test::getNew(); // By the class method
var_dump($obj3 instanceof Test);

$obj4 = Child::getNew(); // Through a child class method
var_dump($obj4 instanceof Child);

?>
```

- 위 예제의 출력

```
bool(true)
bool(true)
bool(true)
```

- `new static()` 은 late static binding(5.3+)으로, 호출된 클래스(`Child::getNew()` 면 Child)의 인스턴스를 만듦

#### 예제 #7 새로 생성한 객체의 멤버에 바로 접근

- 새로 만든 객체의 멤버에 하나의 표현식 안에서 접근할 수 있음

```php
<?php
echo (new DateTime())->format('Y'), PHP_EOL;

// surrounding parentheses are optional as of PHP 8.4.0
echo new DateTime()->format('Y'), PHP_EOL;
?>
```

- 위 예제의 출력 예

```
2025
2025
```

- `(new Foo)->method()` 형태는 5.4부터 가능함. 바깥 괄호 생략은 8.4.0부터
- 참고: 7.1 이전에는 생성자가 정의되어 있지 않으면 인자가 평가되지 않음
  - 5.6/7.0: `new Foo(bar())` 에서 Foo에 생성자가 없으면 `bar()` 가 호출되지 않음

### 프로퍼티와 메서드

- 클래스의 프로퍼티와 메서드는 별개의 "네임스페이스"에 존재함
  - 따라서 같은 이름의 프로퍼티와 메서드를 둘 수 있음
- 프로퍼티와 메서드를 참조하는 표기법은 같음
  - 프로퍼티 접근인지 메서드 호출인지는 오직 컨텍스트로 결정됨
  - 즉, 변수 접근인지 함수 호출인지에 따라 달라짐

#### 예제 #8 프로퍼티 접근 vs 메서드 호출

```php
<?php
class Foo
{
    public $bar = 'property';

    public function bar() {
        return 'method';
    }
}

$obj = new Foo();
echo $obj->bar, PHP_EOL, $obj->bar(), PHP_EOL;
```

- 위 예제의 출력

```
property
method
```

- 이 때문에 프로퍼티에 대입된 익명 함수를 바로 호출할 수 없음
  - `$obj->bar()` 는 메서드 `bar` 호출로 해석됨
  - 프로퍼티를 먼저 변수에 대입한 뒤 호출하거나, 괄호로 감싸 직접 호출해야 함

#### 예제 #9 프로퍼티에 저장된 익명 함수 호출

```php
<?php
class Foo
{
    public $bar;

    public function __construct() {
        $this->bar = function() {
            return 42;
        };
    }
}

$obj = new Foo();

echo ($obj->bar)(), PHP_EOL;
```

- 위 예제의 출력

```
42
```

- `($obj->bar)()` 형태는 7.0의 Uniform Variable Syntax로 가능해짐
  - 5.6: 파싱 에러. `$f = $obj->bar; $f();` 또는 `call_user_func($obj->bar)` 로 호출해야 함

### extends

- 클래스 선언에서 `extends` 키워드로 다른 클래스의 상수, 메서드, 프로퍼티를 상속할 수 있음
- 다중 상속은 불가능함. 클래스는 하나의 기반 클래스만 상속할 수 있음
- 상속한 상수, 메서드, 프로퍼티는 부모와 같은 이름으로 다시 선언해 오버라이드할 수 있음
  - 단, 부모가 메서드나 상수를 `final` 로 정의했다면 오버라이드할 수 없음
  - 상수의 `final` 선언은 8.1.0에서 추가됨
- 오버라이드된 메서드나 정적 프로퍼티는 `parent::` 로 참조해 접근할 수 있음

#### 예제 #10 간단한 클래스 상속

```php
<?php
class SimpleClass
{
    function displayVar()
    {
        echo "Parent class\n";
    }
}

class ExtendClass extends SimpleClass
{
    // Redefine the parent method
    function displayVar()
    {
        echo "Extending class\n";
        parent::displayVar();
    }
}

$extended = new ExtendClass();
$extended->displayVar();
?>
```

- 위 예제의 출력

```
Extending class
Parent class
```

#### 시그니처 호환성 규칙

- 메서드를 오버라이드할 때 시그니처는 부모 메서드와 호환되어야 함
  - 호환되지 않으면 fatal error 발생(8.0+)
  - 8.0.0 이전에는 `E_WARNING` 수준 에러
  - 5.6: `E_STRICT` ("Declaration of ... should be compatible with ...")
  - 7.0: `E_WARNING` 으로 상향 (E_STRICT 재분류)
  - 단, 추상 메서드나 인터페이스 메서드 구현의 시그니처 불일치는 버전과 무관하게 fatal error
- 시그니처가 호환된다는 것의 조건
  - 가변성(variance) 규칙을 지킴
  - 필수 매개변수를 선택(optional)으로 바꾸는 것은 허용
  - 새 매개변수는 선택 매개변수로만 추가 가능
  - 가시성을 제한하지 않고 완화만 함
- 이를 리스코프 치환 원칙(Liskov Substitution Principle, LSP)이라 함
- 생성자와 `private` 메서드는 시그니처 호환성 규칙에서 예외임
  - 시그니처가 맞지 않아도 fatal error가 발생하지 않음

#### 예제 #11 호환되는 자식 메서드

```php
<?php

class Base
{
    public function foo(int $a) {
        echo "Valid\n";
    }
}

class Extend1 extends Base
{
    function foo(int $a = 5)
    {
        parent::foo($a);
    }
}

class Extend2 extends Base
{
    function foo(int $a, $b = 5)
    {
        parent::foo($a);
    }
}

$extended1 = new Extend1();
$extended1->foo();
$extended2 = new Extend2();
$extended2->foo(1);
```

- 위 예제의 출력

```
Valid
Valid
```

- 참고: `int` 같은 스칼라 타입 선언은 7.0부터. 5.6에서는 `int` 가 클래스 이름으로 해석됨

- 다음 예제는 매개변수를 제거하거나, 선택 매개변수를 필수로 만든 자식 메서드가 호환되지 않음을 보여줌

#### 예제 #12 자식 메서드가 매개변수를 제거한 경우의 fatal error

```php
<?php

class Base
{
    public function foo(int $a = 5) {
        echo "Valid\n";
    }
}

class Extend extends Base
{
    function foo()
    {
        parent::foo(1);
    }
}
```

- PHP 8에서의 출력 예

```
Fatal error: Declaration of Extend::foo() must be compatible with Base::foo(int $a = 5) in /in/evtlq on line 13
```

- 예제 #13: 선택 매개변수를 필수로 바꾼 `function foo(int $a)` 도 같은 이유로 fatal error (`Declaration of Extend::foo(int $a) must be compatible with Base::foo(int $a = 5)`)
- 7.0에서는 같은 코드가 fatal error가 아니라 `Warning: Declaration of ... should be compatible with ...` 를 내고 계속 실행됨
- 경고: 자식 클래스에서 메서드 매개변수 이름을 바꾸는 것은 시그니처 비호환이 아님
  - 다만 named arguments(8.0+)를 쓰는 호출에서는 런타임 Error가 발생하므로 권장하지 않음
  - 5.6/7.0에는 named arguments가 없으므로 해당 사항 없음

### ::class

- `class` 키워드는 클래스 이름 해석(class name resolution)에도 쓰임
- 5.5.0에서 추가됨
- `ClassName::class` 로 클래스 `ClassName` 의 완전한 이름(fully qualified name)을 얻음
  - 네임스페이스 안의 클래스에 특히 유용함

#### 예제 #15 클래스 이름 해석

```php
<?php
namespace NS {
    class ClassName {
    }

    echo ClassName::class;
}
?>
```

- 위 예제의 출력

```
NS\ClassName
```

- 참고: `::class` 를 이용한 클래스 이름 해석은 컴파일 타임 변환임
  - 클래스 이름 문자열이 만들어지는 시점에는 아직 오토로딩이 일어나지 않음
  - 그 결과 클래스가 존재하지 않아도 이름이 확장되고, 에러도 발생하지 않음

#### 예제 #16 존재하지 않는 클래스의 이름 해석

```php
<?php
print Does\Not\Exist::class;
?>
```

- 위 예제의 출력

```
Does\Not\Exist
```

- 객체에 `$obj::class` 를 쓰는 기능은 8.0.0에서 추가됨 (런타임 해석, `get_class()` 와 같은 효과)
  - 5.6/7.0에서는 `get_class($obj)` 사용
- 객체가 아닌 값(클래스 이름 문자열 포함)에 `::class` 를 쓰면 `TypeError` (8.x 동작)
- 참고: `'ClassName'::class` 처럼 문자열 리터럴에 쓰면 컴파일 타임에 해석되며, 현재 네임스페이스 기준으로 해석하지 않고 문자열을 완전한 이름으로 취급함. 앞의 백슬래시는 제거됨

### Nullsafe 메서드와 프로퍼티

- 8.0.0에서 추가된 `?->` 연산자
  - 역참조 대상 객체가 `null` 이면 예외 대신 `null` 을 반환하고, 체인의 나머지는 건너뜀
- 5.6/7.0에서는 사용할 수 없음. `is_null()` 검사를 직접 작성해야 함

## 프로퍼티

> 원문: https://www.php.net/manual/en/language.oop5.properties.php

- 클래스 멤버 변수를 프로퍼티(property)라 부름
  - 필드(field) 등 다른 용어로 부르기도 하지만 매뉴얼에서는 프로퍼티로 통일함
- 최소 하나의 수정자(modifier)로 정의함
  - 가시성(Visibility), static 키워드, 또는 8.1.0부터 `readonly`
  - 7.4부터는 수정자 뒤에 선택적으로 타입 선언을 둘 수 있음(readonly는 타입 필수)
  - 그 뒤에 일반 변수 선언이 이어짐
- 선언에 초기화를 포함할 수 있으나, 초기값은 상수 값이어야 함
  - 5.6부터 상수 스칼라 표현식(constant scalar expression) 허용: `'hello ' . 'world'`, `1+2` 같은 리터럴/상수 연산
  - 5.5 이하에서는 리터럴 값만 허용
- 참고: 수정자 대신 `var` 키워드로 프로퍼티를 선언하는 방식은 구식(obsolete)임
  - `var` 는 `public` 과 같음
- 참고: 가시성 수정자 없이 선언한 프로퍼티는 `public` 으로 선언됨
- 클래스 메서드 안에서 non-static 프로퍼티는 `->`(객체 연산자)로 접근함: `$this->property`
- 정적 프로퍼티는 `::`(더블 콜론)으로 접근함: `self::$property`
  - static과 non-static 프로퍼티의 차이는 "Static Keyword" 참고
- 의사 변수 `$this` 는 메서드가 객체 컨텍스트에서 호출될 때 모든 클래스 메서드 안에서 사용 가능함
  - `$this` 는 호출한 객체의 값임

### 예제 #1 프로퍼티 선언

```php
<?php
class SimpleClass
{
   public $var1 = 'hello ' . 'world';
   public $var2 = <<<EOD
hello world
EOD;
   public $var3 = 1+2;
   // invalid property declarations:
   public $var4 = self::myStaticMethod();
   public $var5 = $myVar;

   // valid property declarations:
   public $var6 = myConstant;
   public $var7 = [true, false];

   public $var8 = <<<'EOD'
hello world
EOD;

   // Without visibility modifier:
   static $var9;
   readonly int $var10;
}
?>
```

- 버전별 참고
  - `$var1`, `$var3`: 연산이 포함된 초기값은 5.6+
  - `$var2`: heredoc 초기화는 5.3+
  - `$var4`, `$var5`: 함수 호출, 변수는 초기값으로 쓸 수 없음
  - `$var7`: 짧은 배열 문법 `[]` 은 5.4+
  - `$var8`: nowdoc은 5.3+
  - `$var10`: `readonly` 는 8.1+. 5.6/7.0에서는 이 줄이 파싱 에러
- 참고: 클래스와 객체를 다루는 다양한 함수는 "Class/Object Functions" 레퍼런스 참고

### 타입 선언

- 7.4.0에서 추가됨. 프로퍼티 정의에 `callable` 을 제외한 타입 선언을 둘 수 있음
- 5.6/7.0에는 typed property가 없음. 타입 보장이 필요하면 setter의 매개변수 타입 선언(7.0의 스칼라 타입 포함)이나 PHPDoc `@var` 로 대체함
- 타입이 선언된 프로퍼티는 접근 전에 초기화되어야 하며, 그렇지 않으면 `Error` 를 던짐 (7.4+ 동작)

- 예제 #2(`public int $id; public ?string $name;` 선언 예)는 7.4+ 문법이므로 생략
- 예제 #3(초기화 전 접근 시 `Typed property Shape::$numberOfSides must not be accessed before initialization` Error)도 7.4+ 동작이므로 생략

### readonly 프로퍼티

- 8.1.0에서 추가됨. 초기화 이후 수정을 막는 수정자
- 5.6/7.0에서는 사용할 수 없음. 관례적으로 `private` 프로퍼티 + getter만 제공하는 방식으로 대체함

### 동적 프로퍼티

- 객체에 존재하지 않는 프로퍼티에 대입하면 PHP가 해당 프로퍼티를 자동으로 생성함
  - 동적으로 생성된 프로퍼티는 그 인스턴스에만 존재함
- 동적 프로퍼티는 `stdClass` 와 그 하위 클래스에서 지원됨
  - 다른 클래스는 `AllowDynamicProperties` 속성이나 프로퍼티 오버로딩(`__get()`/`__set()`)으로 비슷한 동작을 구현할 수 있음
- 경고: 8.2.0부터 `#[\AllowDynamicProperties]` 가 없는 클래스에서 동적 프로퍼티 생성은 deprecated
  - 5.6/7.0에서는 모든 클래스에서 경고 없이 동적 프로퍼티가 생성됨
  - 향후 8.x 이전을 고려한다면 프로퍼티를 미리 선언해 두는 것이 권장됨
  - 임의 이름의 프로퍼티를 다뤄야 한다면 매직 메서드 `__get()`, `__set()` 을 구현함

## 클래스 상수

> 원문: https://www.php.net/manual/en/language.oop5.constants.php

- 클래스 단위로 상수를 정의할 수 있음
- 클래스 상수의 기본 가시성은 `public`
- 참고: 클래스 상수는 자식 클래스에서 재정의할 수 있음
  - 8.1.0부터 `final` 로 정의된 상수는 자식 클래스에서 재정의할 수 없음
- 인터페이스도 상수를 가질 수 있음. 예제는 인터페이스 문서 참고
- 변수로 클래스를 참조할 수 있음 (5.3.0+)
  - 변수 값은 키워드(`self`, `parent`, `static`)일 수 없음
- 클래스 상수는 인스턴스마다가 아니라 클래스당 한 번 할당됨
- 클래스 상수의 타입 선언(`const int X = 1`)은 8.3.0에서 추가됨

### 예제 #1 상수 정의와 사용

```php
<?php
class MyClass
{
    const CONSTANT = 'constant value';

    function showConstant() {
        echo  self::CONSTANT . "\n";
    }
}

echo MyClass::CONSTANT . "\n";

$classname = "MyClass";
echo $classname::CONSTANT . "\n";

$class = new MyClass();
$class->showConstant();

echo $class::CONSTANT."\n";
?>
```

- 특수 상수 `::class` 는 컴파일 타임에 완전한 클래스 이름을 해석해 줌 (5.5+)
  - 네임스페이스 클래스에서 유용함

### 예제 #2 네임스페이스 `::class` 예제

```php
<?php
namespace foo {
    class bar {
    }

    echo bar::class; // foo\bar
}
?>
```

### 예제 #3 클래스 상수 표현식 예제

```php
<?php
const ONE = 1;
class foo {
    const TWO = ONE * 2;
    const THREE = ONE + self::TWO;
    const SENTENCE = 'The value of THREE is '.self::THREE;
}
?>
```

- 상수 표현식은 5.6.0에서 추가됨
  - 5.5 이하에서는 리터럴 값만 가능
  - 5.6부터 클래스 상수 값으로 배열도 허용됨 (`const ARR = ['a', 'b'];`)

### 예제 #4 클래스 상수 가시성 수정자 (7.1.0+)

```php
<?php
class Foo {
    public const BAR = 'bar';
    private const BAZ = 'baz';
}
echo Foo::BAR, PHP_EOL;
echo Foo::BAZ, PHP_EOL;
?>
```

- PHP 7.1에서의 출력

```
bar
Fatal error: Uncaught Error: Cannot access private const Foo::BAZ in …
```

- 참고: 클래스 상수의 가시성 수정자는 7.1.0에서 추가됨
  - 5.6/7.0에서 `public const` / `private const` 를 쓰면 파싱 에러. 상수는 항상 public
- 8.3.0부터의 기능 (5.6/7.0과 무관)
  - 인터페이스 상수 가시성 variance 검사 강화 (예제 #5)
  - 변수로 상수를 동적으로 가져오는 `Foo::{$name}` 문법 (예제 #6). 이전 버전에서는 `constant('Foo::' . $name)` 사용
  - 클래스 상수 타입 지정 (예제 #7)

## 클래스 자동 로딩

> 원문: https://www.php.net/manual/en/language.oop5.autoload.php

- 객체 지향 애플리케이션을 작성하는 많은 개발자는 클래스 정의마다 PHP 소스 파일 하나를 만듦
  - 가장 큰 불편 중 하나는 각 스크립트 시작 부분에 필요한 include 목록(클래스마다 하나)을 길게 써야 한다는 점
- `spl_autoload_register()` 함수는 오토로더를 몇 개든 등록할 수 있음
  - 아직 정의되지 않은 클래스와 인터페이스를 자동으로 로드할 수 있게 해줌
  - 오토로더를 등록하면 PHP는 에러로 실패하기 전에 클래스나 인터페이스를 로드할 마지막 기회를 얻음
- 클래스와 비슷한 구조는 모두 같은 방식으로 오토로드할 수 있음
  - 클래스, 인터페이스, 트레이트, 열거형(enum은 8.1+)

### 주의: `__autoload()`

- 8.0.0 이전에는 `__autoload()` 로 클래스와 인터페이스를 오토로드할 수 있었음
- 그러나 `spl_autoload_register()` 보다 유연성이 떨어지는 대안임
- `__autoload()` 는 7.2.0에서 deprecated, 8.0.0에서 제거됨
- 5.6/7.0에서는 `__autoload()` 가 경고 없이 동작함
  - `__autoload()` 는 하나만 정의할 수 있음
  - `spl_autoload_register()` 를 한 번이라도 호출하면 `__autoload()` 는 자동 호출되지 않으므로, 함께 쓰려면 `spl_autoload_register('__autoload')` 로 명시 등록해야 함
  - 이전을 고려한다면 미리 `spl_autoload_register()` 로 바꿔 두는 것이 좋음

### 참고: 여러 오토로더

- `spl_autoload_register()` 는 여러 번 호출해 여러 오토로더를 등록할 수 있음
- 오토로드 함수에서 예외를 던지면 그 과정이 중단되고 이후 오토로드 함수가 실행되지 않음
  - 따라서 오토로드 함수에서 예외를 던지는 것은 강하게 비권장됨

### 예제 #1 오토로드 예제

- `MyClass1`, `MyClass2` 클래스를 각각 `MyClass1.php`, `MyClass2.php` 파일에서 로드하려는 예제

```php
<?php
spl_autoload_register(function ($class_name) {
    include $class_name . '.php';
});

$obj  = new MyClass1();
$obj2 = new MyClass2(); 
?>
```

- 익명 함수(클로저)를 오토로더로 넘기는 것은 5.3.0+

### 예제 #2 다른 오토로드 예제

- 인터페이스 `ITest` 를 로드하려는 예제

```php
<?php

spl_autoload_register(function ($name) {
    var_dump($name);
});

class Foo implements ITest {
}

/*
string(5) "ITest"

Fatal error: Interface 'ITest' not found in ...
*/
?>
```

- 오토로더가 호출되었지만 실제로 정의를 로드하지 않았으므로 결국 fatal error가 발생함

### 예제 #3 Composer 오토로더 사용

- Composer는 자신이 관리하는 패키지를 자동으로 로드하도록 설정된 `vendor/autoload.php` 를 생성함
- 이 파일을 include하면 추가 작업 없이 해당 패키지를 사용할 수 있음

```php
<?php
require __DIR__ . '/vendor/autoload.php';

$uuid = Ramsey\Uuid\Uuid::uuid7();

echo "Generated new UUID -> ", $uuid->toString(), "\n";
?>
```

- 참고: 예제의 `uuid7()` 은 최신 ramsey/uuid 기준. 5.6/7.0 환경에서는 해당 버전 패키지를 설치할 수 없으므로 `uuid4()` 등 구버전 API를 사용함

### 함께 보기

- `unserialize()`
- `unserialize_callback_func`
- `unserialize_max_depth`
- `spl_autoload_register()`
- `spl_autoload()`
- `__autoload()`

## 생성자와 소멸자

> 원문: https://www.php.net/manual/en/language.oop5.decon.php

### 생성자

```
__construct(mixed ...$values = ""): void
```

- PHP는 클래스에 생성자 메서드를 선언할 수 있게 함
- 생성자가 있는 클래스는 새로 생성된 모든 객체에서 이 메서드를 호출함
  - 객체를 사용하기 전에 필요한 초기화 작업에 적합함
- 참고: 자식 클래스가 생성자를 정의하면 부모 생성자는 암묵적으로 호출되지 않음
  - 부모 생성자를 실행하려면 자식 생성자 안에서 `parent::__construct()` 를 호출해야 함
  - 자식이 생성자를 정의하지 않으면, 일반 메서드처럼 부모 클래스의 생성자를 상속함(`private` 로 선언되지 않은 경우)

#### 예제 #1 상속에서의 생성자

```php
<?php
class BaseClass {
    function __construct() {
        print "In BaseClass constructor\n";
    }
}

class SubClass extends BaseClass {
    function __construct() {
        parent::__construct();
        print "In SubClass constructor\n";
    }
}

class OtherSubClass extends BaseClass {
    // inherits BaseClass's constructor
}

// In BaseClass constructor
$obj = new BaseClass();

// In BaseClass constructor
// In SubClass constructor
$obj = new SubClass();

// In BaseClass constructor
$obj = new OtherSubClass();
?>
```

- 다른 메서드와 달리 `__construct()` 는 상속 시 일반적인 시그니처 호환성 규칙에서 예외임
- 생성자는 해당 객체를 인스턴스화할 때 호출되는 일반 메서드임
  - 따라서 인자를 임의 개수 정의할 수 있고, 필수 인자, 타입, 기본값을 가질 수 있음
  - 생성자 인자는 클래스 이름 뒤 괄호 안에 넣어 전달함

#### 예제 #2 생성자 인자 사용

```php
<?php
class Point {
    protected int $x;
    protected int $y;

    public function __construct(int $x, int $y = 0) {
        $this->x = $x;
        $this->y = $y;
    }
}

// Pass both parameters.
$p1 = new Point(4, 5);
// Pass only the required parameter. $y will take its default value of 0.
$p2 = new Point(4);
// With named parameters (as of PHP 8.0):
$p3 = new Point(y: 5, x: 4);
?>
```

- 버전별 참고
  - `protected int $x;` 의 typed property는 7.4+. 5.6/7.0에서는 `protected $x;`
  - 생성자 매개변수의 `int` 타입 선언은 7.0+
  - `new Point(y: 5, x: 4)` named arguments는 8.0+
- 클래스에 생성자가 없거나 생성자에 필수 인자가 없으면 괄호를 생략할 수 있음

#### 구식 생성자 (Old-style constructors)

- 8.0.0 이전에는 전역 네임스페이스의 클래스에서 클래스와 같은 이름의 메서드를 구식(PHP 4 스타일) 생성자로 해석함
  - 이 문법은 deprecated이며 `E_DEPRECATED` 에러를 내지만, 여전히 그 함수를 생성자로 호출함
  - `__construct()` 와 같은 이름의 메서드가 모두 정의되어 있으면 `__construct()` 가 호출됨
- 네임스페이스 안의 클래스(5.3.3+), 또는 8.0.0부터는 모든 클래스에서, 클래스와 같은 이름의 메서드는 특별한 의미가 없음
- 새 코드에서는 항상 `__construct()` 를 사용함
- 5.6 / 7.0 동작 차이
  - 5.6: 구식 생성자가 경고 없이 동작함
  - 7.0: 구식 생성자가 여전히 생성자로 동작하지만, 클래스 정의 시 `E_DEPRECATED` ("Methods with the same name as their class will not be constructors in a future version of PHP") 발생
  - 8.0: 생성자로 취급되지 않음 (일반 메서드)
- 주의(7.0): 레거시 코드에서 `class Foo { function Foo() {} }` 형태는 `__construct()` 로 바꾸고, 자식에서 `parent::Foo()` 로 부모 생성자를 호출하던 부분도 `parent::__construct()` 로 함께 수정해야 함

#### 생성자 프로모션 (Constructor Promotion)

- 8.0.0에서 추가됨
  - 생성자 매개변수에 수정자(`public`/`protected`/`private` 등)를 붙이면 매개변수이자 객체 프로퍼티로 해석되어 자동 대입됨
- 5.6/7.0에서는 사용할 수 없음. 프로퍼티 선언과 생성자 내 대입을 직접 작성해야 함

#### 초기화식의 new (New in initializers)

- 8.1.0에서 추가됨. 기본 매개변수 값, 정적 변수, 전역 상수, 속성 인자에서 객체 생성 가능
- 5.6/7.0과 무관하므로 생략

#### 정적 생성 메서드 (Static creation methods)

- PHP는 클래스당 하나의 생성자만 지원함
- 서로 다른 입력으로 여러 방식의 객체 생성을 허용하고 싶을 때가 있음
  - 권장 방법은 정적 메서드를 생성자 래퍼로 쓰는 것

##### 예제 #5 정적 생성 메서드 사용

```php
<?php
$some_json_string = '{ "id": 1004, "name": "Elephpant" }';
$some_xml_string = "<animal><id>1005</id><name>Elephpant</name></animal>";

class Product {

    private ?int $id;
    private ?string $name;

    private function __construct(?int $id = null, ?string $name = null) {
        $this->id = $id;
        $this->name = $name;
    }

    public static function fromBasicData(int $id, string $name): static {
        $new = new static($id, $name);
        return $new;
    }

    public static function fromJson(string $json): static {
        $data = json_decode($json, true);
        return new static($data['id'], $data['name']);
    }

    public static function fromXml(string $xml): static {
        $data = simplexml_load_string($xml);
        $new = new static();
        $new->id = (int) $data->id;
        $new->name = $data->name;
        return $new;
    }
}

$p1 = Product::fromBasicData(5, 'Widget');
$p2 = Product::fromJson($some_json_string);
$p3 = Product::fromXml($some_xml_string);

var_dump($p1, $p2, $p3);
```

- 예제 문법의 버전 참고
  - `?int` nullable 타입은 7.1+, typed property는 7.4+, 반환형 `static` 은 8.0+
  - 5.6/7.0에서는 타입 선언을 빼고(7.0은 `int`, `string` 매개변수 타입까지는 가능) 반환형을 생략하거나 `self` 로 쓰면 같은 패턴을 구현할 수 있음
- 생성자를 `private` 또는 `protected` 로 만들어 외부에서 호출하지 못하게 할 수 있음
  - 이 경우 정적 메서드만 클래스를 인스턴스화할 수 있음
  - 같은 클래스 정의 안에 있으므로, 같은 객체 인스턴스가 아니어도 private 메서드에 접근 가능함
  - private 생성자는 선택 사항이며, 사용 사례에 따라 의미가 있을 수도 없을 수도 있음
- 세 개의 public 정적 메서드는 객체를 인스턴스화하는 서로 다른 방법을 보여줌
  - `fromBasicData()`: 필요한 매개변수를 정확히 받아 생성자를 호출해 객체를 만들고 결과를 반환함
  - `fromJson()`: JSON 문자열을 받아 생성자가 원하는 형식으로 직접 전처리한 뒤 새 객체를 반환함
  - `fromXml()`: XML 문자열을 받아 전처리한 뒤 빈 객체를 만듦. 생성자는 여전히 호출되지만 모든 매개변수가 선택이므로 생략함. 이후 반환 전에 객체 프로퍼티에 직접 값을 대입함
- 세 경우 모두 `static` 키워드는 코드가 속한 클래스 이름(여기서는 `Product`)으로 변환됨

### 소멸자

```
__destruct(): void
```

- PHP에는 C++ 같은 다른 객체 지향 언어와 비슷한 소멸자 개념이 있음
- 소멸자 메서드는 특정 객체에 대한 다른 참조가 하나도 없어지는 즉시, 또는 종료(shutdown) 시퀀스 동안 임의 순서로 호출됨

#### 예제 #6 소멸자 예제

```php
<?php

class MyDestructableClass 
{
    function __construct() {
        print "In constructor\n";
    }

    function __destruct() {
        print "Destroying " . __CLASS__ . "\n";
    }
}

$obj = new MyDestructableClass();
```

- 생성자처럼 부모 소멸자도 엔진이 암묵적으로 호출하지 않음
  - 부모 소멸자를 실행하려면 소멸자 본문에서 `parent::__destruct()` 를 명시적으로 호출해야 함
  - 생성자처럼, 자식 클래스가 소멸자를 구현하지 않으면 부모 소멸자를 상속할 수 있음
- `exit()` 로 스크립트 실행을 멈춰도 소멸자는 호출됨
  - 소멸자 안에서 `exit()` 를 호출하면 남은 종료 루틴이 실행되지 않음
- 소멸자가 자기 객체에 대한 새 참조를 만들면, 참조 카운트가 다시 0이 되거나 종료 시퀀스가 진행될 때 소멸자가 두 번째로 호출되지 않음
- 8.4.0부터 Fiber 실행 중 순환 수집이 일어나면 소멸자가 별도 Fiber(`gc_destructor_fiber`)에서 실행됨 (5.6/7.0과 무관)
- 참고: 스크립트 종료 시 호출되는 소멸자에서는 HTTP 헤더가 이미 전송된 상태임
  - 종료 단계의 작업 디렉터리는 일부 SAPI(예: Apache)에서 다를 수 있음
- 참고: 스크립트 종료 시점에 호출된 소멸자에서 예외를 던지려 하면 fatal error가 발생함

## 가시성

> 원문: https://www.php.net/manual/en/language.oop5.visibility.php

- 프로퍼티, 메서드, 상수(7.1.0+)의 가시성은 선언 앞에 `public`, `protected`, `private` 키워드를 붙여 정의함
  - `public`: 어디서든 접근 가능
  - `protected`: 클래스 자신과 상속하는 클래스, 부모 클래스에서만 접근 가능
  - `private`: 멤버를 정의한 클래스에서만 접근 가능

| 키워드 | 클래스 내부 | 자식/부모 클래스 | 외부 |
| --- | --- | --- | --- |
| `public` | O | O | O |
| `protected` | O | O | X |
| `private` | O | X | X |

### 프로퍼티 가시성

- 클래스 프로퍼티는 `public`, `private`, `protected` 로 정의할 수 있음
- 명시적 가시성 키워드 없이 선언한 프로퍼티는 `public` 으로 정의됨

#### 예제 #1 프로퍼티 선언

```php
<?php
/**
 * Define MyClass
 */
class MyClass
{
    public $public = 'Public';
    protected $protected = 'Protected';
    private $private = 'Private';

    function printHello()
    {
        echo $this->public;
        echo $this->protected;
        echo $this->private;
    }
}

$obj = new MyClass();
echo $obj->public; // Works
echo $obj->protected; // Fatal Error
echo $obj->private; // Fatal Error
$obj->printHello(); // Shows Public, Protected and Private


/**
 * Define MyClass2
 */
class MyClass2 extends MyClass
{
    // We can redeclare the public and protected properties, but not private
    public $public = 'Public2';
    protected $protected = 'Protected2';

    function printHello()
    {
        echo $this->public;
        echo $this->protected;
        echo $this->private;
    }
}

$obj2 = new MyClass2();
echo $obj2->public; // Works
echo $obj2->protected; // Fatal Error
echo $obj2->private; // Undefined
$obj2->printHello(); // Shows Public2, Protected2, Undefined

?>
```

- `MyClass2::printHello()` 안의 `$this->private` 는 부모의 private 프로퍼티에 접근할 수 없으므로 정의되지 않은 프로퍼티(Notice)로 처리됨

### 비대칭 프로퍼티 가시성 (Asymmetric Property Visibility)

- 8.4에서 추가됨. 읽기(get)와 쓰기(set) 가시성을 따로 지정함 (`public private(set) string $title`)
- 8.5부터 정적 프로퍼티에도 적용 가능
- typed property 전용이며 5.6/7.0과 무관하므로 상세 내용 생략

### 메서드 가시성

- 클래스 메서드는 `public`, `private`, `protected` 로 정의할 수 있음
- 명시적 가시성 키워드 없이 선언한 메서드는 `public` 으로 정의됨

#### 예제 #5 메서드 선언

```php
<?php
/**
 * Define MyClass
 */
class MyClass
{
    // Declare a public constructor
    public function __construct() { }

    // Declare a public method
    public function MyPublic() { }

    // Declare a protected method
    protected function MyProtected() { }

    // Declare a private method
    private function MyPrivate() { }

    // This is public
    function Foo()
    {
        $this->MyPublic();
        $this->MyProtected();
        $this->MyPrivate();
    }
}

$myclass = new MyClass;
$myclass->MyPublic(); // Works
$myclass->MyProtected(); // Fatal Error
$myclass->MyPrivate(); // Fatal Error
$myclass->Foo(); // Public, Protected and Private work


/**
 * Define MyClass2
 */
class MyClass2 extends MyClass
{
    // This is public
    function Foo2()
    {
        $this->MyPublic();
        $this->MyProtected();
        $this->MyPrivate(); // Fatal Error
    }
}

$myclass2 = new MyClass2;
$myclass2->MyPublic(); // Works
$myclass2->Foo2(); // Public and Protected work, not Private

class Bar 
{
    public function test() {
        $this->testPrivate();
        $this->testPublic();
    }

    public function testPublic() {
        echo "Bar::testPublic\n";
    }
    
    private function testPrivate() {
        echo "Bar::testPrivate\n";
    }
}

class Foo extends Bar 
{
    public function testPublic() {
        echo "Foo::testPublic\n";
    }
    
    private function testPrivate() {
        echo "Foo::testPrivate\n";
    }
}

$myFoo = new Foo();
$myFoo->test(); // Bar::testPrivate 
                // Foo::testPublic
?>
```

- `Bar::test()` 안에서 `$this->testPrivate()` 는 `Bar` 의 private 메서드로 해석됨
  - private 메서드는 오버라이드되지 않으므로 `Foo::testPrivate()` 가 아닌 `Bar::testPrivate()` 가 호출됨
  - 반면 `testPublic()` 은 오버라이드되어 `Foo::testPublic()` 이 호출됨
- 주의(7.0): 5.x에서 private 메서드 호출 실패는 fatal error, 7.0부터는 `Error` 예외(`Call to private method ...`)로 던져짐. 잡지 않으면 결과적으로 fatal error

### 상수 가시성

- 7.1.0부터 클래스 상수를 `public`, `private`, `protected` 로 정의할 수 있음
- 명시적 가시성 키워드 없이 선언한 상수는 `public` 으로 정의됨
- 5.6/7.0에서는 상수에 가시성 키워드를 붙일 수 없음(파싱 에러). 모든 클래스 상수가 public

#### 예제 #6 상수 선언 (7.1.0+)

```php
<?php
/**
 * Define MyClass
 */
class MyClass
{
    // Declare a public constant
    public const MY_PUBLIC = 'public';

    // Declare a protected constant
    protected const MY_PROTECTED = 'protected';

    // Declare a private constant
    private const MY_PRIVATE = 'private';

    public function foo()
    {
        echo self::MY_PUBLIC;
        echo self::MY_PROTECTED;
        echo self::MY_PRIVATE;
    }
}

$myclass = new MyClass();
MyClass::MY_PUBLIC; // Works
MyClass::MY_PROTECTED; // Fatal Error
MyClass::MY_PRIVATE; // Fatal Error
$myclass->foo(); // Public, Protected and Private work


/**
 * Define MyClass2
 */
class MyClass2 extends MyClass
{
    // This is public
    function foo2()
    {
        echo self::MY_PUBLIC;
        echo self::MY_PROTECTED;
        echo self::MY_PRIVATE; // Fatal Error
    }
}

$myclass2 = new MyClass2;
echo MyClass2::MY_PUBLIC; // Works
$myclass2->foo2(); // Public and Protected work, not Private
?>
```

### 다른 객체에서의 가시성

- 같은 타입의 객체는 서로 다른 인스턴스여도 상대의 `private`, `protected` 멤버에 접근할 수 있음
  - 해당 객체 내부에서는 구현 세부 사항을 이미 알고 있기 때문임

#### 예제 #7 같은 타입 객체의 private 멤버 접근

```php
<?php
class Test
{
    private $foo;

    public function __construct($foo)
    {
        $this->foo = $foo;
    }

    private function bar()
    {
        echo 'Accessed the private method.';
    }

    public function baz(Test $other)
    {
        // We can change the private property:
        $other->foo = 'hello';
        var_dump($other->foo);

        // We can also call the private method:
        $other->bar();
    }
}

$test = new Test('test');

$test->baz(new Test('other'));
?>
```

- 위 예제의 출력

```
string(5) "hello"
Accessed the private method.
```

- 가시성은 인스턴스 단위가 아니라 클래스 단위로 판단됨

## 객체 상속

> 원문: https://www.php.net/manual/en/language.oop5.inheritance.php

- 상속은 잘 확립된 프로그래밍 원칙이며, PHP는 객체 모델에서 이 원칙을 사용함
  - 이 원칙은 여러 클래스와 객체가 서로 관계 맺는 방식에 영향을 줌
- 클래스를 확장(extends)하면 하위 클래스는 부모 클래스의 모든 `public`, `protected` 메서드, 프로퍼티, 상수를 상속함
  - 하위 클래스가 오버라이드하지 않는 한 원래 기능을 유지함
- 기능을 정의하고 추상화하는 데 유용함
  - 공유 기능을 다시 구현하지 않고도 비슷한 객체에 추가 기능을 구현할 수 있음
- 부모 클래스의 private 메서드는 자식 클래스에서 접근할 수 없음
  - 따라서 자식 클래스는 일반 상속 규칙과 무관하게 private 메서드를 직접 다시 구현할 수 있음
  - 단, 8.0.0 이전에는 private 메서드에도 `final` 과 `static` 제약이 적용되었음
    - 5.6/7.0: 부모의 `private final` 메서드와 같은 이름을 자식이 선언하면 에러. 부모 private 메서드가 static인데 자식이 non-static으로(또는 반대로) 재선언해도 에러
  - 8.0.0부터 적용되는 private 메서드 제약은 `private final` 생성자뿐임
    - 정적 팩토리 메서드를 쓸 때 생성자를 "비활성화"하는 흔한 방법이기 때문임
- 메서드, 프로퍼티, 상수의 가시성은 완화할 수 있지만 제한할 수는 없음
  - 예: `protected` 메서드를 `public` 으로 바꿀 수 있음
  - 예: `public` 프로퍼티를 `private` 으로 바꿀 수 없음
  - 예외: 생성자는 가시성을 제한할 수 있음. 예를 들어 `public` 생성자를 자식 클래스에서 `private` 로 지정할 수 있음
- 참고: 오토로딩을 쓰지 않는다면 클래스는 사용 전에 정의되어 있어야 함
  - 클래스가 다른 클래스를 확장한다면, 부모 클래스는 자식 클래스 구조보다 먼저 선언되어야 함
  - 이 규칙은 다른 클래스와 인터페이스를 상속하는 클래스에 적용됨
- 참고: read-write 프로퍼티를 readonly 프로퍼티로 오버라이드하거나 그 반대는 허용되지 않음 (readonly는 8.1+)

### 예제 #1 상속 예제

```php
<?php

class Foo
{
    public function printItem($string)
    {
        echo 'Foo: ' . $string . PHP_EOL;
    }
    
    public function printPHP()
    {
        echo 'PHP is great.' . PHP_EOL;
    }
}

class Bar extends Foo
{
    public function printItem($string)
    {
        echo 'Bar: ' . $string . PHP_EOL;
    }
}

$foo = new Foo();
$bar = new Bar();
$foo->printItem('baz'); // Output: 'Foo: baz'
$foo->printPHP();       // Output: 'PHP is great.' 
$bar->printItem('baz'); // Output: 'Bar: baz'
$bar->printPHP();       // Output: 'PHP is great.'

?>
```

### 내부 클래스와의 반환 타입 호환성

- 8.1 이전에는 대부분의 내부 클래스/메서드가 반환 타입을 선언하지 않았고, 확장 시 어떤 반환 타입이든 허용됨
- 8.1.0부터 대부분의 내부 메서드가 반환 타입을 "잠정적(tentatively)"으로 선언함
  - 오버라이드하는 메서드의 반환 타입이 부모와 호환되지 않으면 deprecation 알림 발생
  - 명시적 반환 선언이 없는 것도 시그니처 불일치로 간주됨
  - 버전 호환 문제로 반환 타입을 선언할 수 없다면 `#[\ReturnTypeWillChange]` 속성으로 알림을 숨길 수 있음
- 5.6/7.0에서는 해당 없음. 다만 `DateTime`, `ArrayAccess`, `Iterator`, `Countable`, `JsonSerializable` 등 내장 클래스/인터페이스를 구현한 레거시 코드는 8.1로 올릴 때 이 알림이 대량 발생할 수 있음
  - `#[...]` 속성 문법은 8.0 미만에서 주석(`#`)으로 해석되므로, 7.x 코드에 미리 붙여 두어도 문법 에러가 나지 않음

- 예제 #2~#4(반환 타입 미선언/잘못된 선언 시 `Deprecated: Return type of MyDateTime::modify(...) should either be compatible with ...` 알림, `#[\ReturnTypeWillChange]` 로 억제)는 8.1+ 동작이므로 생략

## 범위 지정 연산자 (::)

> 원문: https://www.php.net/manual/en/language.oop5.paamayim-nekudotayim.php

- 범위 지정 연산자(Scope Resolution Operator, Paamayim Nekudotayim라고도 함), 더 간단히는 더블 콜론
  - 클래스나 그 부모의 상수, 정적 프로퍼티, 정적 메서드에 접근하게 해주는 토큰임
  - 또한 정적 프로퍼티나 메서드는 late static binding으로 오버라이드할 수 있음
- 클래스 정의 바깥에서 이 항목들을 참조할 때는 클래스 이름을 사용함
- 변수로 클래스를 참조할 수 있음 (5.3.0+)
  - 변수 값은 키워드(`self`, `parent`, `static`)일 수 없음
- Paamayim Nekudotayim은 더블 콜론의 이름으로 처음엔 이상해 보일 수 있음
  - Zend Engine 0.5(PHP 3를 구동)를 작성할 때 Zend 팀이 이렇게 부르기로 정함
  - 히브리어로 실제로 "더블 콜론"이라는 뜻임
  - 파싱 에러 메시지에 `T_PAAMAYIM_NEKUDOTAYIM` 으로 나타나는 토큰이 바로 `::` 임

### 예제 #1 클래스 정의 바깥에서의 `::`

```php
<?php
class MyClass {
    const CONST_VALUE = 'A constant value';
}

$classname = 'MyClass';
echo $classname::CONST_VALUE;

echo MyClass::CONST_VALUE;
?>
```

- 클래스 정의 안에서 프로퍼티나 메서드에 접근할 때는 세 가지 특수 키워드 `self`, `parent`, `static` 을 사용함
  - `self`: 코드가 작성된 현재 클래스
  - `parent`: 현재 클래스의 부모 클래스
  - `static`: 런타임에 실제로 호출된 클래스 (late static binding, 5.3.0+)

### 예제 #2 클래스 정의 안에서의 `::`

```php
<?php
class MyClass {
    const CONST_VALUE = 'A constant value';
}

class OtherClass extends MyClass
{
    public static $my_static = 'static var';

    public static function doubleColon() {
        echo parent::CONST_VALUE . "\n";
        echo self::$my_static . "\n";
    }
}

$classname = 'OtherClass';
$classname::doubleColon();

OtherClass::doubleColon();
?>
```

- 확장한 클래스가 부모의 메서드 정의를 오버라이드하면 PHP는 부모의 메서드를 호출하지 않음
  - 부모 메서드를 호출할지는 확장한 클래스가 결정함
  - 생성자와 소멸자, 오버로딩, 매직 메서드 정의에도 동일하게 적용됨

### 예제 #3 부모 메서드 호출

```php
<?php
class MyClass
{
    protected function myFunc() {
        echo "MyClass::myFunc()\n";
    }
}

class OtherClass extends MyClass
{
    // Override parent's definition
    public function myFunc()
    {
        // But still call the parent function
        parent::myFunc();
        echo "OtherClass::myFunc()\n";
    }
}

$class = new OtherClass();
$class->myFunc();
?>
```

- 부모의 `protected` 메서드를 자식에서 `public` 으로 완화해 오버라이드한 예이기도 함
- `parent::myFunc()` 는 정적 호출처럼 보이지만, 객체 컨텍스트에서 호출되므로 `$this` 가 유지됨
- 정적 호출 관련 추가 예제는 "static 키워드" 문서 참고

## static 키워드

> 원문: https://www.php.net/manual/en/language.oop5.static.php

- 팁: 이 페이지는 `static` 키워드로 정적 메서드와 정적 프로퍼티를 정의하는 용도를 설명함
  - `static` 은 정적 변수 정의, 정적 익명 함수 정의, late static binding에도 쓰임
  - 그 의미들은 각 해당 페이지 참고
- 클래스 프로퍼티나 메서드를 static으로 선언하면 클래스를 인스턴스화하지 않고 접근할 수 있음
  - 인스턴스화된 클래스 객체 안에서도 정적으로 접근할 수 있음

### 정적 메서드

- 정적 메서드는 객체 인스턴스 없이 호출할 수 있으므로, static으로 선언한 메서드 안에서는 의사 변수 `$this` 를 쓸 수 없음
- 경고: non-static 메서드를 정적으로 호출하면 `Error` 를 던짐 (8.0+)
  - 8.0.0 이전에는 non-static 메서드의 정적 호출이 deprecated였고 `E_DEPRECATED` 경고를 발생시킴
- 버전별 동작

| 버전 | non-static 메서드를 정적으로 호출 |
| --- | --- |
| 5.6 | `E_STRICT` ("Non-static method ... should not be called statically"). 호환되지 않는 객체 컨텍스트에서 호출하면 `E_DEPRECATED` 이고 호출자의 `$this` 가 전달됨 |
| 7.0 | `E_DEPRECATED`. `$this` 는 항상 정의되지 않음 |
| 8.0 | `Error` 예외 |

- 주의(7.0): 5.6에서는 `error_reporting` 에 `E_STRICT` 가 빠져 있으면 조용히 넘어가던 코드가 7.0에서 `E_DEPRECATED` 로 로그에 찍히기 시작함. CakePHP 2.x 시절 코드에서 `ClassName::method()` 형태로 non-static 유틸 메서드를 부르는 패턴을 점검해야 함

#### 예제 #1 정적 메서드 예제

```php
<?php
class Foo {
    public static function aStaticMethod() {
        // ...
    }
}

Foo::aStaticMethod();
$classname = 'Foo';
$classname::aStaticMethod();
?>
```

### 정적 프로퍼티

- 정적 프로퍼티는 범위 지정 연산자(`::`)로 접근하며, 객체 연산자(`->`)로는 접근할 수 없음
- 변수로 클래스를 참조할 수 있음
  - 변수 값은 키워드(`self`, `parent`, `static`)일 수 없음

#### 예제 #2 정적 프로퍼티 예제

```php
<?php
class Foo
{
    public static $my_static = 'foo';

    public function staticValue() {
        return self::$my_static;
    }
}

class Bar extends Foo
{
    public function fooStatic() {
        return parent::$my_static;
    }
}


print Foo::$my_static . "\n";

$foo = new Foo();
print $foo->staticValue() . "\n";
print $foo->my_static . "\n";      // Undefined "Property" my_static 

print $foo::$my_static . "\n";
$classname = 'Foo';
print $classname::$my_static . "\n";

print Bar::$my_static . "\n";
$bar = new Bar();
print $bar->fooStatic() . "\n";
?>
```

- PHP 8에서의 출력 예

```
foo
foo

Notice: Accessing static property Foo::$my_static as non static in /in/V0Rvv on line 23

Warning: Undefined property: Foo::$my_static in /in/V0Rvv on line 23

foo
foo
foo
foo
```

- `$foo->my_static` 처럼 객체 연산자로 정적 프로퍼티에 접근할 때의 버전별 차이
  - 5.6: `Strict Standards: Accessing static property Foo::$my_static as non static` (`E_STRICT`) + `Notice: Undefined property`
  - 7.0: `E_STRICT` 가 `E_NOTICE` 로 재분류되어 `Notice: Accessing static property ... as non static` + `Notice: Undefined property`
  - 8.0: 정의되지 않은 프로퍼티 알림이 `Warning` 으로 상향됨
- `$foo::$my_static` 처럼 객체 변수에 `::` 를 쓰면 해당 객체의 클래스로 해석되어 정상 접근됨 (5.3+)

## 클래스 추상화

> 원문: https://www.php.net/manual/en/language.oop5.abstract.php

- PHP에는 추상 클래스, 추상 메서드, 추상 프로퍼티가 있음
  - 추상 프로퍼티는 8.4에서 추가됨
- `abstract` 로 정의한 클래스는 인스턴스화할 수 없음
- 추상 메서드나 추상 프로퍼티를 하나라도 가진 클래스는 반드시 추상 클래스여야 함
- 추상 메서드는 메서드 시그니처와 `public` 인지 `protected` 인지만 선언함
  - 구현을 정의할 수 없음
- 추상 클래스를 상속할 때, 부모 클래스 선언에서 `abstract` 로 표시된 모든 메서드를 자식 클래스가 정의해야 함
  - 일반적인 상속 규칙과 시그니처 호환성 규칙을 따라야 함
  - 추상 메서드 구현의 시그니처 불일치는 5.6/7.0에서도 fatal error임 (일반 메서드 오버라이드는 경고 수준인 것과 다름)
- 8.4부터의 추상 프로퍼티(get/set 훅 요구 선언)는 5.6/7.0과 무관하므로 예제 #3, #4 생략

### 예제 #1 추상 메서드 예제

```php
<?php

abstract class AbstractClass
{
    // Force extending class to define this method
    abstract protected function getValue();
    abstract protected function prefixValue($prefix);

    // Common method
    public function printOut()
    {
        print $this->getValue() . "\n";
    }
}

class ConcreteClass1 extends AbstractClass
{
    protected function getValue()
    {
        return "ConcreteClass1";
    }

    public function prefixValue($prefix)
    {
        return "{$prefix}ConcreteClass1";
    }
}

class ConcreteClass2 extends AbstractClass
{
    public function getValue()
    {
        return "ConcreteClass2";
    }

    public function prefixValue($prefix)
    {
        return "{$prefix}ConcreteClass2";
    }
}

$class1 = new ConcreteClass1();
$class1->printOut();
echo $class1->prefixValue('FOO_'), "\n";

$class2 = new ConcreteClass2();
$class2->printOut();
echo $class2->prefixValue('FOO_'), "\n";

?>
```

- 위 예제의 출력

```
ConcreteClass1
FOO_ConcreteClass1
ConcreteClass2
FOO_ConcreteClass2
```

- `protected` 추상 메서드를 자식에서 `public` 으로 구현하는 것은 가시성 완화이므로 허용됨

### 예제 #2 추상 메서드 예제

```php
<?php

abstract class AbstractClass
{
    // An abstract method only needs to define the required arguments
    abstract protected function prefixName($name);

}

class ConcreteClass extends AbstractClass
{

    // A child class may define optional parameters which are not present in the parent's signature
    public function prefixName($name, $separator = ".")
    {
        if ($name == "Pacman") {
            $prefix = "Mr";
        } elseif ($name == "Pacwoman") {
            $prefix = "Mrs";
        } else {
            $prefix = "";
        }

        return "{$prefix}{$separator} {$name}";
    }
}

$class = new ConcreteClass();
echo $class->prefixName("Pacman"), "\n";
echo $class->prefixName("Pacwoman"), "\n";

?>
```

- 위 예제의 출력

```
Mr. Pacman
Mrs. Pacwoman
```

- 추상 메서드는 필수 인자만 정의하면 되고, 자식 클래스는 부모 시그니처에 없는 선택 매개변수를 추가로 정의할 수 있음

## 객체 인터페이스

> 원문: https://www.php.net/manual/en/language.oop5.interfaces.php

- 객체 인터페이스는 클래스가 어떤 메서드(8.4+에서는 프로퍼티도)를 구현해야 하는지 지정하는 코드를 만들게 해줌
  - 그 메서드가 어떻게 구현되는지는 정의하지 않음
- 인터페이스는 클래스, 트레이트, 열거형과 네임스페이스를 공유하므로 같은 이름을 쓸 수 없음
- 인터페이스는 클래스와 같은 방식으로 정의하되, `class` 키워드 대신 `interface` 키워드를 쓰고 메서드 본문을 정의하지 않음
- 인터페이스에 선언된 모든 메서드는 `public` 이어야 함. 이것이 인터페이스의 본질임
- 실무에서 인터페이스는 상호 보완적인 두 가지 목적을 가짐
  - 같은 인터페이스(들)를 구현하므로 서로 바꿔 쓸 수 있는, 서로 다른 클래스의 객체를 만들 수 있게 함
    - 흔한 예: 여러 데이터베이스 접근 서비스, 여러 결제 게이트웨이, 서로 다른 캐싱 전략
    - 사용하는 코드를 바꾸지 않고 구현체를 교체할 수 있음
  - 함수나 메서드가 인터페이스를 따르는 매개변수를 받아 처리하게 하면서, 그 객체가 그 외에 무엇을 하는지, 어떻게 구현되었는지는 신경 쓰지 않게 함
    - 이런 인터페이스는 동작의 의미를 설명하도록 `Iterable`, `Cacheable`, `Renderable` 같은 이름을 자주 가짐
- 인터페이스는 매직 메서드를 정의해 구현 클래스가 그 메서드를 구현하도록 요구할 수 있음
- 참고: 인터페이스에 생성자를 포함하는 것은 지원되지만 강하게 비권장됨
  - 인터페이스를 구현하는 객체의 유연성을 크게 떨어뜨림
  - 생성자는 상속 규칙으로 강제되지 않으므로 일관되지 않고 예상치 못한 동작을 일으킬 수 있음

### implements

- 인터페이스를 구현하려면 `implements` 연산자를 사용함
- 인터페이스의 모든 메서드를 클래스 안에서 구현해야 하며, 그렇지 않으면 fatal error가 발생함
- 필요하면 쉼표로 구분해 여러 인터페이스를 구현할 수 있음
- 경고: 인터페이스를 구현하는 클래스는 인터페이스와 다른 매개변수 이름을 쓸 수 있음
  - 그러나 8.0부터 named arguments가 지원되어 호출자가 인터페이스의 매개변수 이름에 의존할 수 있음
  - 따라서 구현하는 인터페이스와 같은 매개변수 이름을 쓰는 것이 강하게 권장됨
- 참고: 인터페이스는 클래스처럼 `extends` 연산자로 확장할 수 있음
- 참고: 인터페이스를 구현하는 클래스는 인터페이스의 모든 메서드를 호환되는 시그니처로 선언해야 함
  - 클래스는 같은 이름의 메서드를 선언하는 여러 인터페이스를 구현할 수 있음
  - 이 경우 구현은 모든 인터페이스에 대해 시그니처 호환성 규칙을 따라야 함. 따라서 공변성(covariance)과 반공변성(contravariance)을 적용할 수 있음
  - 5.6: 같은 이름의 메서드를 가진 두 인터페이스는 시그니처가 동일할 때만 함께 구현 가능 (5.3.9부터 허용)
  - 반환 타입 공변성/매개변수 타입 반공변성은 7.4+. 7.0에서는 시그니처가 사실상 같아야 함

### 상수

- 인터페이스도 상수를 가질 수 있음. 인터페이스 상수는 클래스 상수와 똑같이 동작함
- 8.1.0 이전에는 인터페이스를 상속하는 클래스/인터페이스가 그 상수를 오버라이드할 수 없음
  - 5.6/7.0: 구현 클래스에서 같은 이름의 상수를 선언하면 fatal error ("Cannot inherit previously-inherited or override constant ...")

### 프로퍼티

- 8.4.0부터 인터페이스도 프로퍼티(`{ get; }`, `{ set; }` 요구)를 선언할 수 있음
- 5.6/7.0과 무관하므로 예제 #1 생략

### 예제

#### 예제 #2 인터페이스 예제

```php
<?php

// Declare the interface 'Template'
interface Template
{
    public function setVariable($name, $var);
    public function getHtml($template);
}

// Implement the interface
// This will work
class WorkingTemplate implements Template
{
    private $vars = [];
  
    public function setVariable($name, $var)
    {
        $this->vars[$name] = $var;
    }
  
    public function getHtml($template)
    {
        foreach($this->vars as $name => $value) {
            $template = str_replace('{' . $name . '}', $value, $template);
        }
 
        return $template;
    }
}

// This will not work
// Fatal error: Class BadTemplate contains 1 abstract methods
// and must therefore be declared abstract (Template::getHtml)
class BadTemplate implements Template
{
    private $vars = [];
  
    public function setVariable($name, $var)
    {
        $this->vars[$name] = $var;
    }
}
?>
```

#### 예제 #3 확장 가능한 인터페이스

```php
<?php
interface A
{
    public function foo();
}

interface B extends A
{
    public function baz(Baz $baz);
}

// This will work
class C implements B
{
    public function foo()
    {
    }

    public function baz(Baz $baz)
    {
    }
}

// This will not work and result in a fatal error
class D implements B
{
    public function foo()
    {
    }

    public function baz(Foo $foo)
    {
    }
}
?>
```

- `D::baz(Foo $foo)` 는 인터페이스의 `baz(Baz $baz)` 와 매개변수 타입이 달라 호환되지 않으므로 fatal error

#### 예제 #4 여러 인터페이스에 대한 가변성 호환

- `interface A { myfunc(Foo $arg): Foo; }`, `interface B { myfunc(Bar $arg): Bar; }` (`Bar extends Foo`)를 `MyClass` 가 `myfunc(Foo $arg): Bar` 하나로 동시에 구현하는 예
- 매개변수는 더 넓은 타입(반공변), 반환은 더 좁은 타입(공변)으로 두 인터페이스를 모두 만족함
- 7.4+에서만 동작함
  - 5.6: 반환 타입 선언 자체가 없음
  - 7.0: 반환 타입은 있으나 가변성이 허용되지 않아 fatal error

#### 예제 #5 다중 인터페이스 상속

```php
<?php
interface A
{
    public function foo();
}

interface B
{
    public function bar();
}

interface C extends A, B
{
    public function baz();
}

class D implements C
{
    public function foo()
    {
    }

    public function bar()
    {
    }

    public function baz()
    {
    }
}
?>
```

- 클래스와 달리 인터페이스는 `extends` 로 여러 인터페이스를 동시에 확장할 수 있음

#### 예제 #6 상수를 가진 인터페이스

```php
<?php
interface A
{
    const B = 'Interface constant';
}

// Prints: Interface constant
echo A::B;


class B implements A
{
    const B = 'Class constant';
}

// Prints: Class constant
// Prior to PHP 8.1.0, this will however not work because it was not
// allowed to override constants.
echo B::B;
?>
```

- 5.6/7.0에서는 `class B` 정의에서 fatal error가 발생함

#### 예제 #7 추상 클래스와 인터페이스

```php
<?php
interface A
{
    public function foo(string $s): string;

    public function bar(int $i): int;
}

// An abstract class may implement only a portion of an interface.
// Classes that extend the abstract class must implement the rest.
abstract class B implements A
{
    public function foo(string $s): string
    {
        return $s . PHP_EOL;
    }
}

class C extends B
{
    public function bar(int $i): int
    {
        return $i * 2;
    }
}
?>
```

- 추상 클래스는 인터페이스의 일부만 구현할 수 있고, 추상 클래스를 확장하는 클래스가 나머지를 구현해야 함
- 스칼라 타입 선언과 반환 타입은 7.0+이므로 이 예제는 7.0부터 그대로 동작함. 5.6에서는 타입 선언을 제거해야 함

#### 예제 #8 확장과 구현을 동시에

```php
<?php

class One
{
    /* ... */
}

interface Usable
{
    /* ... */
}

interface Updatable
{
    /* ... */
}

// The keyword order here is important. 'extends' must come first.
class Two extends One implements Usable, Updatable
{
    /* ... */
}
?>
```

- 키워드 순서가 중요함. `extends` 가 먼저 와야 함
- 인터페이스는 타입 선언과 함께 쓰면 특정 객체가 특정 메서드를 가지고 있음을 보장하는 좋은 방법임
  - `instanceof` 연산자와 타입 선언 문서 참고
