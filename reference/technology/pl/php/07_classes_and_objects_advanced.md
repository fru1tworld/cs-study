# PHP 클래스와 객체 (2) - 트레이트, 익명 클래스, 매직 메서드, 직렬화

> 원문 인덱스: https://www.php.net/manual/en/language.oop5.php

- 기준 버전: PHP 5.6 / 7.0
- 5.6/7.0에 없는 기능은 "7.x+에서 추가", "8.x에서 추가"처럼 짧게 표시만 함
- 클래스 기본, visibility, static, abstract, interface, autoload 등은 05 파일에서 다룸

## 트레이트 (Traits)

> 원문: https://www.php.net/manual/en/language.oop5.traits.php

- PHP 5.4.0에서 추가됨 (5.6/7.0 모두 사용 가능)
- 트레이트(Trait)는 PHP 같은 단일 상속 언어에서 코드를 재사용하기 위한 메커니즘임
- 서로 다른 클래스 계층에 속한 독립적인 여러 클래스에서 메서드 묶음을 자유롭게 재사용하게 하여 단일 상속의 제약을 줄이는 것이 목적임
- 트레이트와 클래스의 조합 방식은 복잡도를 줄이고, 다중 상속과 믹스인(Mixin)에서 흔히 발생하는 문제를 피하도록 정의됨
- 트레이트는 클래스와 비슷하지만 기능을 세밀하고 일관되게 묶는 용도로만 쓰임
  - 트레이트 자체를 인스턴스화할 수 없음
  - 전통적인 상속에 더해지는 기능으로, 행위의 수평적 조합(horizontal composition)을 가능하게 함
  - 즉, 상속 없이 클래스 멤버를 적용할 수 있음

#### 예제 #1 트레이트 예제

```php
<?php

trait TraitA {
    public function sayHello() {
        echo 'Hello';
    }
}

trait TraitB {
    public function sayWorld() {
        echo 'World';
    }
}

class MyHelloWorld
{
    use TraitA, TraitB; // 클래스는 여러 트레이트를 사용할 수 있음

    public function sayHelloWorld() {
        $this->sayHello();
        echo ' ';
        $this->sayWorld();
        echo "!\n";
    }
}

$myHelloWorld = new MyHelloWorld();
$myHelloWorld->sayHelloWorld();

?>
```

- 출력 결과

```
Hello World!
```

### 우선순위 (Precedence)

- 베이스 클래스에서 상속된 멤버는 트레이트가 삽입한 멤버로 오버라이드됨
- 우선순위: 현재 클래스의 멤버 > 트레이트 메서드 > 상속된 메서드
- 8.5.0부터 트레이트가 부모 클래스보다 먼저 바인딩되도록 바뀜 (8.x 변경이므로 5.6/7.0과 무관)

#### 예제 #2 우선순위 예제

- 베이스 클래스에서 상속된 메서드는 SayWorld 트레이트가 MyHelloWorld에 삽입한 메서드로 오버라이드됨
- MyHelloWorld 클래스에 직접 정의한 메서드도 동일하게 동작함

```php
<?php
class Base {
    public function sayHello() {
        echo 'Hello ';
    }
}

trait SayWorld {
    public function sayHello() {
        parent::sayHello();
        echo 'World!';
    }
}

class MyHelloWorld extends Base {
    use SayWorld;
}

$o = new MyHelloWorld();
$o->sayHello();
?>
```

- 출력 결과

```
Hello World!
```

#### 예제 #3 다른 우선순위 예제

```php
<?php
trait HelloWorld {
    public function sayHello() {
        echo 'Hello World!';
    }
}

class TheWorldIsNotEnough {
    use HelloWorld;
    public function sayHello() {
        echo 'Hello Universe!';
    }
}

$o = new TheWorldIsNotEnough();
$o->sayHello();
?>
```

- 출력 결과

```
Hello Universe!
```

### 여러 트레이트 사용

- `use` 문에 쉼표로 구분해 나열하면 여러 트레이트를 클래스에 삽입할 수 있음

#### 예제 #4 여러 트레이트 사용

```php
<?php
trait Hello {
    public function sayHello() {
        echo 'Hello ';
    }
}

trait World {
    public function sayWorld() {
        echo 'World';
    }
}

class MyHelloWorld {
    use Hello, World;
    public function sayExclamationMark() {
        echo '!';
    }
}

$o = new MyHelloWorld();
$o->sayHello();
$o->sayWorld();
$o->sayExclamationMark();
?>
```

- 출력 결과

```
Hello World!
```

### 충돌 해결 (Conflict Resolution)

- 두 트레이트가 같은 이름의 메서드를 삽입하고 충돌을 명시적으로 해결하지 않으면 치명적 오류(fatal error)가 발생함
- 같은 클래스에서 사용하는 트레이트 간 이름 충돌은 `insteadof` 연산자로 충돌 메서드 중 정확히 하나를 선택해 해결함
- `insteadof`는 메서드를 제외하는 기능만 있으므로, `as` 연산자로 메서드에 별칭(alias)을 추가할 수 있음
  - `as`는 메서드 이름을 바꾸는 것이 아니며 다른 메서드에도 영향을 주지 않음

#### 예제 #5 충돌 해결

- Talker는 트레이트 A와 B를 사용함
- A와 B의 메서드가 충돌하므로 smallTalk는 B의 것을, bigTalk는 A의 것을 사용하도록 지정함
- Aliased_Talker는 `as` 연산자로 B의 bigTalk 구현을 `talk`라는 추가 별칭으로 사용함

```php
<?php
trait A {
    public function smallTalk() {
        echo 'a';
    }
    public function bigTalk() {
        echo 'A';
    }
}

trait B {
    public function smallTalk() {
        echo 'b';
    }
    public function bigTalk() {
        echo 'B';
    }
}

class Talker {
    use A, B {
        B::smallTalk insteadof A;
        A::bigTalk insteadof B;
    }
}

class Aliased_Talker {
    use A, B {
        B::smallTalk insteadof A;
        A::bigTalk insteadof B;
        B::bigTalk as talk;
    }
}
?>
```

### 메서드 가시성 변경

- `as` 문법으로 트레이트를 사용하는 클래스 안에서 메서드의 가시성(visibility)도 조정할 수 있음

#### 예제 #6 메서드 가시성 변경

```php
<?php
trait HelloWorld {
    public function sayHello() {
        echo 'Hello World!';
    }
}

// sayHello의 가시성 변경
class MyClass1 {
    use HelloWorld { sayHello as protected; }
}

// 가시성을 바꾼 별칭 메서드 추가
// sayHello 자체의 가시성은 바뀌지 않음
class MyClass2 {
    use HelloWorld { sayHello as private myPrivateHello; }
}
?>
```

### 트레이트로 구성된 트레이트

- 클래스처럼 트레이트도 다른 트레이트를 사용할 수 있음
- 트레이트 정의 안에서 하나 이상의 트레이트를 `use`하면, 해당 트레이트들의 멤버로 일부 또는 전체를 구성할 수 있음

#### 예제 #7 트레이트로 구성된 트레이트

```php
<?php
trait Hello {
    public function sayHello() {
        echo 'Hello ';
    }
}

trait World {
    public function sayWorld() {
        echo 'World!';
    }
}

trait HelloWorld {
    use Hello, World;
}

class MyHelloWorld {
    use HelloWorld;
}

$o = new MyHelloWorld();
$o->sayHello();
$o->sayWorld();
?>
```

- 출력 결과

```
Hello World!
```

### 추상 트레이트 멤버

- 트레이트는 사용하는 클래스에 요구사항을 강제하기 위해 추상 메서드를 지원함
- 5.6/7.0에서는 public, protected 추상 메서드만 지원됨
  - private 추상 메서드는 8.0.0부터 지원
- 8.0.0부터 구체 메서드의 시그니처가 시그니처 호환 규칙을 따라야 함. 그 이전(5.6/7.0)에는 시그니처가 달라도 허용됨

#### 예제 #8 추상 메서드로 요구사항 표현

```php
<?php
trait Hello {
    public function sayHelloWorld() {
        echo 'Hello'.$this->getWorld();
    }
    abstract public function getWorld();
}

class MyHelloWorld {
    private $world;
    use Hello;
    public function getWorld() {
        return $this->world;
    }
    public function setWorld($val) {
        $this->world = $val;
    }
}
?>
```

### 정적 트레이트 멤버

- 트레이트는 정적 변수, 정적 메서드, 정적 프로퍼티를 정의할 수 있음
- 8.1.0부터 트레이트에서 직접 정적 메서드를 호출하거나 정적 프로퍼티에 접근하는 것은 deprecated됨. 트레이트를 사용하는 클래스를 통해서만 접근해야 함

#### 예제 #9 정적 변수

```php
<?php

trait Counter
{
    public function inc()
    {
        static $c = 0;
        $c = $c + 1;
        echo "$c\n";
    }
}

class C1
{
    use Counter;
}

class C2
{
    use Counter;
}

$o = new C1();
$o->inc();
$p = new C2();
$p->inc();

?>
```

- 출력 결과

```
1
1
```

#### 예제 #10 정적 메서드

```php
<?php

trait StaticExample
{
    public static function doSomething()
    {
        return 'Doing something';
    }
}

class Example
{
    use StaticExample;
}

echo Example::doSomething();

?>
```

- 출력 결과

```
Doing something
```

#### 예제 #11 정적 프로퍼티

- 주의: 8.3.0 이전에는 트레이트에 정의된 정적 프로퍼티가 해당 트레이트를 사용하는 같은 상속 계층의 모든 클래스에서 공유됨
  - 8.3.0부터는 자식 클래스가 정적 프로퍼티를 가진 트레이트를 사용하면 부모 클래스의 것과 별개로 취급됨
  - 5.6/7.0에서는 아래 예제의 A와 B가 같은 `$counter`를 공유함

```php
<?php

trait T
{
    public static $counter = 1;
}

class A
{
    use T;

    public static function incrementCounter()
    {
        static::$counter++;
    }
}

class B extends A
{
    use T;
}

A::incrementCounter();

echo A::$counter, "\n";
echo B::$counter, "\n";

?>
```

- PHP 8.3에서의 출력 결과 (8.3 이전에는 공유되므로 둘 다 2가 됨)

```
2
1
```

### 프로퍼티

- 트레이트는 프로퍼티도 정의할 수 있음

#### 예제 #12 프로퍼티 정의

```php
<?php

trait PropertiesTrait
{
    public $x = 1;
}

class PropertiesExample
{
    use PropertiesTrait;
}

$example = new PropertiesExample();
$example->x;

?>
```

- 트레이트가 프로퍼티를 정의하면, 클래스는 호환되지 않는 한 같은 이름의 프로퍼티를 정의할 수 없음
  - 호환 조건: 같은 가시성, 같은 타입, readonly 여부, 같은 초기값
  - 호환되지 않으면 치명적 오류 발생
  - 5.6/7.0에서는 typed property(7.4+)와 readonly(8.1+)가 없으므로 가시성과 초기값만 해당됨
- 주의(7.0): 7.0.0부터 사용하는 두 트레이트에 (호환되는) 같은 프로퍼티를 정의해도 더 이상 오류가 발생하지 않음 (OOP Changelog 기준). 5.6에서는 E_STRICT 수준 경고가 발생함

#### 예제 #13 충돌 해결

- 아래 예제는 typed property(7.4+)와 readonly(8.1+)를 포함하므로 5.6/7.0에서는 `$same`, `$different1` 부분만 해당됨

```php
<?php
trait PropertiesTrait {
    public $same = true;
    public $different1 = false;
    public bool $different2;
    public bool $different3;
}

class PropertiesExample {
    use PropertiesTrait;
    public $same = true;
    public $different1 = true; // Fatal error
    public string $different2; // Fatal error
    readonly protected bool $different3; // Fatal error
}
?>
```

### 상수

- 8.2.0에서 추가됨. 트레이트에 상수 정의 가능 (5.6/7.0에서는 불가)

### final 메서드

- 8.3.0에서 추가됨. `as` 연산자로 트레이트에서 가져온 메서드에 `final`을 적용 가능 (5.6/7.0에서는 불가)

## 익명 클래스 (Anonymous classes)

> 원문: https://www.php.net/manual/en/language.oop5.anonymous.php

- PHP 7.0.0에서 추가됨 (`new class` 문법). 5.6에서는 사용 불가
- 간단한 일회성 객체가 필요할 때 유용함

```php
<?php

// 명시적 클래스 사용
class Logger
{
    public function log($msg)
    {
        echo $msg;
    }
}

$util->setLogger(new Logger());

// 익명 클래스 사용
$util->setLogger(new class {
    public function log($msg)
    {
        echo $msg;
    }
});
```

- 일반 클래스처럼 생성자에 인자를 전달하고, 다른 클래스를 상속하고, 인터페이스를 구현하고, 트레이트를 사용할 수 있음

```php
<?php

class SomeClass {}
interface SomeInterface {}
trait SomeTrait {}

var_dump(new class(10) extends SomeClass implements SomeInterface {
    private $num;

    public function __construct($num)
    {
        $this->num = $num;
    }

    use SomeTrait;
});
```

- 출력 결과

```
object(class@anonymous)#1 (1) {
  ["Command line code0x104c5b612":"class@anonymous":private]=>
  int(10)
}
```

- 익명 클래스를 다른 클래스 안에 중첩해도 바깥 클래스의 private, protected 메서드나 프로퍼티에 접근할 수 없음
  - 바깥 클래스의 protected 프로퍼티나 메서드를 사용하려면 익명 클래스가 바깥 클래스를 상속하면 됨
  - 바깥 클래스의 private 프로퍼티를 사용하려면 생성자를 통해 전달해야 함

```php
<?php

class Outer
{
    private $prop = 1;
    protected $prop2 = 2;

    protected function func1()
    {
        return 3;
    }

    public function func2()
    {
        return new class($this->prop) extends Outer {
            private $prop3;

            public function __construct($prop)
            {
                $this->prop3 = $prop;
            }

            public function func3()
            {
                return $this->prop2 + $this->prop3 + $this->func1();
            }
        };
    }
}

echo (new Outer)->func2()->func3();
```

- 출력 결과

```
6
```

- 같은 익명 클래스 선언으로 생성된 객체는 모두 그 동일한 클래스의 인스턴스임

```php
<?php
function anonymous_class()
{
    return new class {};
}

if (get_class(anonymous_class()) === get_class(anonymous_class())) {
    echo 'same class';
} else {
    echo 'different class';
}
```

- 출력 결과

```
same class
```

- 참고: 익명 클래스에는 엔진이 이름을 부여함 (아래 예제 참고)
  - 이 이름은 구현 세부사항이므로 의존하면 안 됨

```php
<?php
echo get_class(new class {});
```

- 출력 결과 (비슷한 형태)

```
class@anonymous/in/oNi1A0x7f8636ad2021
```

### readonly 익명 클래스

- 8.3.0에서 추가됨. 익명 클래스에 `readonly` 수식어 적용 가능 (5.6/7.0과 무관)

## 오버로딩 (Overloading)

> 원문: https://www.php.net/manual/en/language.oop5.overloading.php

- PHP의 오버로딩은 프로퍼티와 메서드를 동적으로 "생성"하는 수단을 제공함
- 이런 동적 엔티티는 클래스에 정의한 매직 메서드로 처리되며, 동작 유형별로 매직 메서드가 있음
- 오버로딩 메서드는 선언되지 않았거나 현재 스코프에서 보이지 않는(visible하지 않은) 프로퍼티나 메서드와 상호작용할 때 호출됨
  - 이 절에서는 선언 여부와 가시성의 조합을 가리켜 "접근 불가 프로퍼티(inaccessible properties)", "접근 불가 메서드(inaccessible methods)"라고 부름
- 모든 오버로딩 메서드는 `public`으로 정의해야 함
- 참고: 이 매직 메서드들의 인자는 참조로 전달(pass by reference)할 수 없음
- 참고: PHP의 "오버로딩" 해석은 대부분의 객체지향 언어와 다름
  - 전통적인 오버로딩은 같은 이름에 인자 개수와 타입이 다른 여러 메서드를 두는 기능을 뜻함

### 프로퍼티 오버로딩

- 시그니처 (원문은 8.x 타입 표기. 5.6/7.0에서는 타입 선언 없이 정의함)

```php
public function __set(string $name, mixed $value): void
public function __get(string $name): mixed
public function __isset(string $name): bool
public function __unset(string $name): void
```

- `__set()`: 접근 불가(protected, private) 또는 존재하지 않는 프로퍼티에 값을 쓸 때 실행됨
- `__get()`: 접근 불가(protected, private) 또는 존재하지 않는 프로퍼티를 읽을 때 사용됨
- `__isset()`: 접근 불가 또는 존재하지 않는 프로퍼티에 `isset()`이나 `empty()`를 호출할 때 트리거됨
- `__unset()`: 접근 불가 또는 존재하지 않는 프로퍼티에 `unset()`을 사용할 때 호출됨
  - `__isset()`, `__unset()`은 5.1.0에서 추가됨
- `$name` 인자: 상호작용 대상 프로퍼티의 이름
- `__set()`의 `$value` 인자: `$name` 프로퍼티에 설정할 값
- 프로퍼티 오버로딩은 객체 컨텍스트에서만 동작함
  - 정적 컨텍스트에서는 이 매직 메서드가 트리거되지 않음
  - 따라서 이 메서드들을 `static`으로 선언하면 안 됨
  - 오버로딩 매직 메서드를 static으로 선언하면 경고(warning)가 발생함 (5.3.0부터 E_WARNING)
- 참고: `__set()`의 반환값은 PHP의 대입 연산자 처리 방식 때문에 무시됨
  - 마찬가지로 아래처럼 대입을 연쇄하면 `__get()`은 호출되지 않음

```php
 $a = $obj->b = 8; 
```

- 참고: PHP는 같은 오버로딩 메서드 안에서 그 오버로딩 메서드를 다시 호출하지 않음
  - 예: `__get()` 안에서 `return $this->foo`를 쓰면, `foo` 프로퍼티가 정의되지 않은 경우 `__get()`을 다시 호출하지 않고 `null`을 반환하며 E_WARNING(5.6/7.0에서는 E_NOTICE)을 발생시킴
  - 단, 오버로딩 메서드가 다른 오버로딩 메서드를 암묵적으로 호출하는 것은 가능함 (예: `__set()`이 `__get()`을 트리거)

#### 예제 #1 `__get()`, `__set()`, `__isset()`, `__unset()`을 이용한 프로퍼티 오버로딩

```php
<?php
class PropertyTest
{
    /**  오버로딩된 데이터를 담는 위치  */
    private $data = array();

    /**  선언된 프로퍼티에는 오버로딩이 사용되지 않음  */
    public $declared = 1;

    /**  클래스 외부에서 접근할 때만 오버로딩이 사용됨  */
    private $hidden = 2;

    public function __set($name, $value)
    {
        echo "Setting '$name' to '$value'\n";
        $this->data[$name] = $value;
    }

    public function __get($name)
    {
        echo "Getting '$name'\n";
        if (array_key_exists($name, $this->data)) {
            return $this->data[$name];
        }

        $trace = debug_backtrace();
        trigger_error(
            'Undefined property via __get(): ' . $name .
            ' in ' . $trace[0]['file'] .
            ' on line ' . $trace[0]['line'],
            E_USER_NOTICE);
        return null;
    }

    public function __isset($name)
    {
        echo "Is '$name' set?\n";
        return isset($this->data[$name]);
    }

    public function __unset($name)
    {
        echo "Unsetting '$name'\n";
        unset($this->data[$name]);
    }

    /**  매직 메서드가 아님. 예제용  */
    public function getHidden()
    {
        return $this->hidden;
    }
}

$obj = new PropertyTest;

$obj->a = 1;
echo $obj->a . "\n\n";

var_dump(isset($obj->a));
unset($obj->a);
var_dump(isset($obj->a));
echo "\n";

echo $obj->declared . "\n\n";

echo "Let's experiment with the private property named 'hidden':\n";
echo "Privates are visible inside the class, so __get() not used...\n";
echo $obj->getHidden() . "\n";
echo "Privates not visible outside of class, so __get() is used...\n";
echo $obj->hidden . "\n";
?>
```

- 출력 결과

```
Setting 'a' to '1'
Getting 'a'
1

Is 'a' set?
bool(true)
Unsetting 'a'
Is 'a' set?
bool(false)

1

Let's experiment with the private property named 'hidden':
Privates are visible inside the class, so __get() not used...
2
Privates not visible outside of class, so __get() is used...
Getting 'hidden'

Notice: Undefined property via __get(): hidden in script on line 71 in script on line 27
```

### 메서드 오버로딩

- 시그니처 (원문은 8.x 타입 표기)

```php
public function __call(string $name, array $arguments): mixed
public static function __callStatic(string $name, array $arguments): mixed
```

- `__call()`: 객체 컨텍스트에서 접근 불가 메서드를 호출할 때 트리거됨
- `__callStatic()`: 정적 컨텍스트에서 접근 불가 메서드를 호출할 때 트리거됨
  - 5.3.0에서 추가됨
- `$name` 인자: 호출된 메서드 이름
- `$arguments` 인자: `$name` 메서드에 전달된 파라미터를 담은 순차(enumerated) 배열

#### 예제 #2 `__call()`과 `__callStatic()`을 이용한 메서드 오버로딩

```php
<?php
class MethodTest
{
    public function __call($name, $arguments)
    {
        // 참고: $name 값은 대소문자를 구분함
        echo "Calling object method '$name' "
             . implode(', ', $arguments). "\n";
    }

    public static function __callStatic($name, $arguments)
    {
        // 참고: $name 값은 대소문자를 구분함
        echo "Calling static method '$name' "
             . implode(', ', $arguments). "\n";
    }
}

$obj = new MethodTest;
$obj->runTest('in object context');

MethodTest::runTest('in static context');
?>
```

- 출력 결과

```
Calling object method 'runTest' in object context
Calling static method 'runTest' in static context
```

## 객체 순회 (Object Iteration)

> 원문: https://www.php.net/manual/en/language.oop5.iterations.php

- PHP는 객체를 정의해 `foreach` 문 등으로 항목 목록을 순회할 수 있게 하는 방법을 제공함
- 기본적으로 보이는(visible) 모든 프로퍼티가 순회 대상이 됨

#### 예제 #1 단순한 객체 순회

```php
<?php
class MyClass
{
    public $var1 = 'value 1';
    public $var2 = 'value 2';
    public $var3 = 'value 3';

    protected $protected = 'protected var';
    private   $private   = 'private var';

    function iterateVisible() {
       echo "MyClass::iterateVisible:\n";
       foreach ($this as $key => $value) {
           print "$key => $value\n";
       }
    }
}

$class = new MyClass();

foreach($class as $key => $value) {
    print "$key => $value\n";
}
echo "\n";

$class->iterateVisible();

?>
```

- 출력 결과

```
var1 => value 1
var2 => value 2
var3 => value 3

MyClass::iterateVisible:
var1 => value 1
var2 => value 2
var3 => value 3
protected => protected var
private => private var
```

- 출력에서 보듯 `foreach`는 현재 스코프에서 접근 가능한 모든 visible 프로퍼티를 순회함
  - 클래스 외부: public 프로퍼티만
  - 클래스 내부(`$this`): protected, private 포함
- 순회 방식을 직접 정의하려면 아래 인터페이스/기능을 참고
  - 제너레이터(Generators, 5.5+)
  - `Iterator` 인터페이스
  - `IteratorAggregate` 인터페이스
  - SPL 반복자(SPL Iterators)
- 주의(7.0): 7.0.0부터 Traversable이 아닌 객체를 순회할 때의 동작이 참조(by-reference) 배열 순회와 같아짐 (OOP Changelog의 Incompatibility 항목)

## 매직 메서드 (Magic Methods)

> 원문: https://www.php.net/manual/en/language.oop5.magic.php

- 매직 메서드는 객체에 특정 동작이 수행될 때 PHP의 기본 동작을 덮어쓰는 특수 메서드임
- 주의: `__`로 시작하는 모든 메서드 이름은 PHP가 예약함
  - PHP 동작을 덮어쓰려는 목적이 아니면 이런 이름을 쓰지 않는 것이 권장됨
- 매직 메서드로 간주되는 이름 목록

| 메서드 | 비고 |
|---|---|
| `__construct()` | 05 파일 참고 |
| `__destruct()` | 05 파일 참고 |
| `__call()` | 오버로딩 절 참고 |
| `__callStatic()` | 5.3.0+, 오버로딩 절 참고 |
| `__get()` | 오버로딩 절 참고 |
| `__set()` | 오버로딩 절 참고 |
| `__isset()` | 5.1.0+, 오버로딩 절 참고 |
| `__unset()` | 5.1.0+, 오버로딩 절 참고 |
| `__serialize()` | 7.4.0+ |
| `__unserialize()` | 7.4.0+ |
| `__sleep()` | |
| `__wakeup()` | |
| `__toString()` | |
| `__invoke()` | 5.3.0+ |
| `__set_state()` | 5.1.0+ |
| `__clone()` | 객체 복제 절 참고 |
| `__debugInfo()` | 5.6.0+ |

- 경고: `__construct()`, `__destruct()`, `__clone()`을 제외한 모든 매직 메서드는 `public`으로 선언해야 하며, 그렇지 않으면 E_WARNING이 발생함
  - 8.0.0 이전(5.6/7.0 포함)에는 `__sleep()`, `__wakeup()`, `__serialize()`, `__unserialize()`, `__set_state()`에 대해서는 진단 메시지가 없었음
- 경고: 매직 메서드 정의에 타입 선언을 쓰면 이 문서에 기술된 시그니처와 동일해야 하며, 아니면 치명적 오류가 발생함
  - 8.0.0 이전(5.6/7.0 포함)에는 진단 메시지가 없었음
  - 단, `__construct()`와 `__destruct()`는 반환 타입을 선언하면 안 됨 (선언 시 치명적 오류)

### `__serialize()`와 `__unserialize()` (7.4.0+)

- 7.4.0에서 추가된 기능이므로 5.6/7.0에서는 사용 불가. 5.6/7.0에서는 아래 `__sleep()`/`__wakeup()` 또는 `Serializable` 인터페이스를 사용함
- 시그니처

```php
public function __serialize(): array
public function __unserialize(array $data): void
```

- `serialize()`는 클래스에 `__serialize()`가 있으면 직렬화 전에 실행함
  - 객체의 직렬화 형태를 나타내는 키/값 연관 배열을 만들어 반환해야 함
  - 배열을 반환하지 않으면 TypeError 발생
- `__serialize()`와 `__sleep()`이 함께 정의되면 `__serialize()`만 호출되고 `__sleep()`은 무시됨
- 객체가 `Serializable` 인터페이스를 구현하더라도 인터페이스의 `serialize()`는 무시되고 `__serialize()`가 사용됨
- 용도: 객체를 직렬화하기 좋은 임의의 형태로 표현하는 것. 배열 요소가 객체 프로퍼티와 대응할 수도 있지만 필수는 아님
- 반대로 `unserialize()`는 `__unserialize()`가 있으면 `__serialize()`가 반환했던 배열을 복원해 전달함. 메서드는 이 배열로 객체 프로퍼티를 적절히 복원함
- `__unserialize()`와 `__wakeup()`이 함께 정의되면 `__unserialize()`만 호출되고 `__wakeup()`은 무시됨

#### 예제 #1 serialize와 unserialize

```php
<?php
class Connection
{
    protected $link;
    private $dsn, $username, $password;

    public function __construct($dsn, $username, $password)
    {
        $this->dsn = $dsn;
        $this->username = $username;
        $this->password = $password;
        $this->connect();
    }

    private function connect()
    {
        $this->link = new PDO($this->dsn, $this->username, $this->password);
    }

    public function __serialize(): array
    {
        return [
          'dsn' => $this->dsn,
          'user' => $this->username,
          'pass' => $this->password,
        ];
    }

    public function __unserialize(array $data): void
    {
        $this->dsn = $data['dsn'];
        $this->username = $data['user'];
        $this->password = $data['pass'];

        $this->connect();
    }
}?>
```

### `__sleep()`와 `__wakeup()`

- 8.5.0부터 이 직렬화 방식은 soft-deprecated됨 (하위 호환을 위해 유지). 5.6/7.0에서는 이 방식이 기본임
- 시그니처

```php
public function __sleep(): array
public function __wakeup(): void
```

- `serialize()`는 클래스에 `__sleep()`이 있으면 직렬화 전에 실행함
  - 객체를 정리(clean up)할 수 있으며, 직렬화할 객체 변수 이름들을 담은 배열을 반환해야 함
  - 아무것도 반환하지 않으면 `null`이 직렬화되고 E_NOTICE가 발생함
  - 8.0.0부터 배열이 아닌 값을 반환하면 warning, 그 이전(5.6/7.0)에는 notice
- 참고: `__sleep()`은 부모 클래스의 private 프로퍼티 이름을 반환할 수 없음
  - 반환하면 E_NOTICE 수준 오류 발생
  - 원문은 `__serialize()` 사용을 권장하지만 5.6/7.0에서는 `Serializable` 인터페이스가 대안임
- `__sleep()`의 용도
  - 보류 중인 데이터를 커밋하거나 비슷한 정리 작업 수행
  - 매우 큰 객체를 전부 저장할 필요가 없을 때 유용함
- 반대로 `unserialize()`는 `__wakeup()`이 있으면 호출함. 이 메서드는 객체가 가졌던 리소스를 재구성할 수 있음
- `__wakeup()`의 용도
  - 직렬화 과정에서 끊어진 데이터베이스 연결을 다시 맺기
  - 그 밖의 재초기화 작업

#### 예제 #2 sleep과 wakeup

```php
<?php
class Connection
{
    protected $link;
    private $dsn, $username, $password;

    public function __construct($dsn, $username, $password)
    {
        $this->dsn = $dsn;
        $this->username = $username;
        $this->password = $password;
        $this->connect();
    }

    private function connect()
    {
        $this->link = new PDO($this->dsn, $this->username, $this->password);
    }

    public function __sleep()
    {
        return array('dsn', 'username', 'password');
    }

    public function __wakeup()
    {
        $this->connect();
    }
}?>
```

### `__toString()`

- 시그니처

```php
public function __toString(): string
```

- 클래스가 문자열처럼 취급될 때의 동작을 정할 수 있음. 예: `echo $obj;`가 무엇을 출력할지
- 반환값 규칙의 버전별 차이

| 버전 | 동작 |
|---|---|
| 7.4.0 이전 (5.6/7.0 포함) | 반드시 string을 반환해야 함. 아니면 치명적 E_RECOVERABLE_ERROR 발생 |
| 7.4 | 반드시 string을 반환해야 함. 아니면 Error 발생 |
| 8.0.0 이후 | 일반 PHP 타입 규칙을 따름. strict typing이 꺼져 있으면 가능한 경우 string으로 변환됨. `Stringable` 인터페이스를 암묵적으로 구현함 |

- 경고: 7.4.0 이전(5.6/7.0 포함)에는 `__toString()` 안에서 예외를 던질 수 없음. 던지면 치명적 오류가 발생함
- 5.2.0부터 `echo`/`print`뿐 아니라 모든 문자열 컨텍스트(예: `printf()`의 `%s`)에서 호출됨. 다른 타입 컨텍스트(예: `%d`)에서는 호출되지 않음 (OOP Changelog)
- 5.2.0부터 `__toString()`이 없는 객체를 문자열로 변환하면 E_RECOVERABLE_ERROR 발생 (OOP Changelog)

#### 예제 #3 간단한 예제

```php
<?php
// 간단한 클래스 선언
class TestClass
{
    public $foo;

    public function __construct($foo)
    {
        $this->foo = $foo;
    }

    public function __toString()
    {
        return $this->foo;
    }
}

$class = new TestClass('Hello');
echo $class;
?>
```

- 출력 결과

```
Hello
```

### `__invoke()`

- 5.3.0에서 추가됨
- 시그니처

```php
function __invoke( ...$values): mixed
```

- 스크립트가 객체를 함수처럼 호출하려 할 때 `__invoke()`가 호출됨

#### 예제 #4 `__invoke()` 사용

```php
<?php
class CallableClass
{
    public function __invoke($x)
    {
        var_dump($x);
    }
}
$obj = new CallableClass;
$obj(5);
var_dump(is_callable($obj));
?>
```

- 출력 결과

```
int(5)
bool(true)
```

#### 예제 #5 `__invoke()` 사용

- 이 예제는 스칼라 타입 선언(`string`, `array`의 반환 타입 `int`)과 우주선 연산자(`<=>`)를 쓰므로 7.0+에서만 동작함. 5.6에서는 타입 선언과 `<=>`를 빼고 비교 로직을 직접 작성해야 함

```php
<?php
class Sort
{
    private $key;

    public function __construct(string $key)
    {
        $this->key = $key;
    }

    public function __invoke(array $a, array $b): int
    {
        return $a[$this->key] <=> $b[$this->key];
    }
}

$customers = [
    ['id' => 1, 'first_name' => 'John', 'last_name' => 'Do'],
    ['id' => 3, 'first_name' => 'Alice', 'last_name' => 'Gustav'],
    ['id' => 2, 'first_name' => 'Bob', 'last_name' => 'Filipe']
];

// first_name 기준 정렬
usort($customers, new Sort('first_name'));
print_r($customers);

// last_name 기준 정렬
usort($customers, new Sort('last_name'));
print_r($customers);
?>
```

- 출력 결과 (print_r 출력 요약)
  - first_name 기준: Alice(id 3), Bob(id 2), John(id 1) 순
  - last_name 기준: Do(id 1), Filipe(id 2), Gustav(id 3) 순

### `__set_state()`

- 5.1.0부터 `var_export()`로 내보낸 클래스에 대해 호출됨
- 시그니처

```php
static function __set_state(array $properties): object
```

- `var_export()`로 내보낸 클래스에 대해 호출되는 정적 메서드임
- 유일한 파라미터는 `['property' => value, ...]` 형태로 내보낸 프로퍼티를 담은 배열임

#### 예제 #6 `__set_state()` 사용

```php
<?php

class A
{
    public $var1;
    public $var2;

    public static function __set_state($an_array)
    {
        $obj = new A;
        $obj->var1 = $an_array['var1'];
        $obj->var2 = $an_array['var2'];
        return $obj;
    }
}

$a = new A;
$a->var1 = 5;
$a->var2 = 'foo';

$b = var_export($a, true);
var_dump($b);
eval('$c = ' . $b . ';');
var_dump($c);
?>
```

- 출력 결과

```
string(60) "A::__set_state(array(
   'var1' => 5,
   'var2' => 'foo',
))"
object(A)#2 (2) {
  ["var1"]=>
  int(5)
  ["var2"]=>
  string(3) "foo"
}
```

- 참고: 객체를 내보낼 때 `var_export()`는 클래스에 `__set_state()`가 구현되어 있는지 확인하지 않음
  - 따라서 `__set_state()`가 없으면 다시 가져올 때(re-import) Error 예외가 발생함 (5.6에서는 정의되지 않은 메서드 호출로 치명적 오류)
  - 특히 일부 내장 클래스가 이 영향을 받음
  - `__set_state()`를 구현한 클래스의 객체만 다시 가져오도록 확인하는 것은 프로그래머의 책임임

### `__debugInfo()`

- 5.6.0에서 추가됨
- 시그니처

```php
function __debugInfo(): array
```

- `var_dump()`가 객체를 덤프할 때 표시할 프로퍼티를 얻기 위해 호출함
- 객체에 이 메서드가 정의되지 않으면 public, protected, private 프로퍼티가 모두 표시됨
- 8.5.0부터 `__debugInfo()`에서 `null`을 반환하는 것은 deprecated. 빈 배열을 반환해야 함

#### 예제 #7 `__debugInfo()` 사용

- `**` 거듭제곱 연산자는 5.6.0+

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

- 출력 결과

```
object(C)#1 (1) {
  ["propSquared"]=>
  int(1764)
}
```

## final 키워드

> 원문: https://www.php.net/manual/en/language.oop5.final.php

- `final` 키워드를 정의 앞에 붙이면 자식 클래스가 해당 메서드를 오버라이드할 수 없음
- 클래스 자체를 `final`로 정의하면 상속할 수 없음
- 원문은 프로퍼티(8.4.0+)와 상수(8.1.0+)에도 `final`을 다루지만 5.6/7.0에서는 메서드와 클래스에만 적용 가능

#### 예제 #1 final 메서드 예제

```php
<?php
class BaseClass {
   public function test() {
       echo "BaseClass::test() called\n";
   }

   final public function moreTesting() {
       echo "BaseClass::moreTesting() called\n";
   }
}

class ChildClass extends BaseClass {
   public function moreTesting() {
       echo "ChildClass::moreTesting() called\n";
   }
}
// 결과: Fatal error: Cannot override final method BaseClass::moreTesting()
?>
```

#### 예제 #2 final 클래스 예제

```php
<?php
final class BaseClass {
   public function test() {
       echo "BaseClass::test() called\n";
   }

   // 클래스가 이미 final이므로 final 키워드는 중복임
   final public function moreTesting() {
       echo "BaseClass::moreTesting() called\n";
   }
}

class ChildClass extends BaseClass {
}
// 결과: Fatal error: Class ChildClass may not inherit from final class (BaseClass)
?>
```

- 예제 #3 final 프로퍼티: 8.4.0+ (생략)
- 예제 #4 final 상수: 8.1.0+ (생략)
- 참고: 8.0.0부터 생성자를 제외한 private 메서드는 final로 선언할 수 없음. 5.6/7.0에서는 private final 메서드 선언이 허용됨
- 참고: `private(set)`으로 선언한 프로퍼티는 암묵적으로 final임 (8.4+ 기능)

## 객체 복제 (Object Cloning)

> 원문: https://www.php.net/manual/en/language.oop5.cloning.php

- 프로퍼티를 완전히 복제한 사본을 만드는 것이 항상 원하는 동작은 아님
  - 예 1: GTK 창을 나타내며 그 창의 리소스를 가진 객체를 복제할 때, 같은 속성의 새 창을 만들고 새 객체가 새 창의 리소스를 갖게 하고 싶을 수 있음
  - 예 2: 객체가 다른 객체에 대한 참조를 가지고 있을 때, 부모 객체를 복제하면 그 다른 객체도 새 인스턴스를 만들어 사본이 별도의 복사본을 갖게 하고 싶을 수 있음
- 객체 복사는 `clone` 키워드로 만듦 (가능하면 객체의 `__clone()` 메서드가 호출됨)

```php
$copy_of_object = clone $object;
```

- 객체가 복제되면 PHP는 객체의 모든 프로퍼티를 얕은 복사(shallow copy)함
- 다른 변수에 대한 참조인 프로퍼티는 그대로 참조로 남음
- 시그니처

```php
function __clone(): void
```

- 복제가 끝난 뒤 `__clone()`이 정의되어 있으면 새로 생성된 객체의 `__clone()`이 호출되어 필요한 프로퍼티를 변경할 수 있게 함

#### 예제 #1 객체 복제

```php
<?php
class SubObject
{
    static $instances = 0;
    public $instance;

    public function __construct() {
        $this->instance = ++self::$instances;
    }

    public function __clone() {
        $this->instance = ++self::$instances;
    }
}

class MyCloneable
{
    public $object1;
    public $object2;

    function __clone()
    {
        // this->object의 복사를 강제함. 그렇지 않으면
        // 같은 객체를 가리킴
        $this->object1 = clone $this->object1;
    }
}

$obj = new MyCloneable();

$obj->object1 = new SubObject();
$obj->object2 = new SubObject();

$obj2 = clone $obj;

print "Original Object:\n";
print_r($obj);

print "Cloned Object:\n";
print_r($obj2);

?>
```

- 출력 결과

```
Original Object:
MyCloneable Object
(
    [object1] => SubObject Object
        (
            [instance] => 1
        )

    [object2] => SubObject Object
        (
            [instance] => 2
        )

)
Cloned Object:
MyCloneable Object
(
    [object1] => SubObject Object
        (
            [instance] => 3
        )

    [object2] => SubObject Object
        (
            [instance] => 2
        )

)
```

- `object1`은 `__clone()`에서 명시적으로 복제했으므로 새 인스턴스(3)가 됨
- `object2`는 얕은 복사되어 원본과 같은 인스턴스(2)를 가리킴

#### 예제 #2 새로 복제한 객체의 멤버에 바로 접근

- 새로 복제된 객체의 멤버에 하나의 표현식으로 접근할 수 있음
- 주의(7.0): `(clone $x)->method()` 같은 표현식 직후 멤버 접근은 7.0의 Uniform Variable Syntax로 가능해진 문법임. 5.6에서는 구문 오류이므로 임시 변수에 담아 사용해야 함

```php
<?php
$dateTime = new DateTime();
echo (clone $dateTime)->format('Y');
?>
```

- 출력 결과 (비슷한 형태)

```
2016
```

### 프로퍼티를 덮어쓰며 복제

- 8.5.0에서 추가됨. `clone`을 함수로 쓰고 두 번째 인자 `withProperties`로 사본의 프로퍼티 값을 지정 가능 (5.6/7.0과 무관)

## 객체 비교 (Comparing Objects)

> 원문: https://www.php.net/manual/en/language.oop5.object-comparison.php

- 비교 연산자 `==`를 사용할 때 객체 변수는 단순한 방식으로 비교됨
  - 두 객체 인스턴스가 같은 속성과 값(값은 `==`로 비교)을 가지고, 같은 클래스의 인스턴스이면 동등함
- 동일 연산자 `===`를 사용할 때 객체 변수는 같은 클래스의 같은 인스턴스를 가리킬 때만 동일함

| 비교 | `==` | `===` |
|---|---|---|
| 같은 클래스, 같은 프로퍼티 값, 다른 인스턴스 | TRUE | FALSE |
| 같은 인스턴스를 가리키는 두 변수 | TRUE | TRUE |
| 프로퍼티 값이 같아도 클래스가 다름 | FALSE | FALSE |

#### 예제 #1 객체 비교 예제

```php
<?php
function bool2str($bool)
{
    if ($bool === false) {
        return 'FALSE';
    } else {
        return 'TRUE';
    }
}

function compareObjects($o1, $o2)
{
    echo 'o1 == o2 : ' . bool2str($o1 == $o2) . "\n";
    echo 'o1 != o2 : ' . bool2str($o1 != $o2) . "\n";
    echo 'o1 === o2 : ' . bool2str($o1 === $o2) . "\n";
    echo 'o1 !== o2 : ' . bool2str($o1 !== $o2) . "\n";
}

class Flag
{
    public $flag;

    function __construct($flag = true) {
        $this->flag = $flag;
    }
}

class OtherFlag
{
    public $flag;

    function __construct($flag = true) {
        $this->flag = $flag;
    }
}

$o = new Flag();
$p = new Flag();
$q = $o;
$r = new OtherFlag();

echo "Two instances of the same class\n";
compareObjects($o, $p);

echo "\nTwo references to the same instance\n";
compareObjects($o, $q);

echo "\nInstances of two different classes\n";
compareObjects($o, $r);
?>
```

- 출력 결과

```
Two instances of the same class
o1 == o2 : TRUE
o1 != o2 : FALSE
o1 === o2 : FALSE
o1 !== o2 : TRUE

Two references to the same instance
o1 == o2 : TRUE
o1 != o2 : FALSE
o1 === o2 : TRUE
o1 !== o2 : FALSE

Instances of two different classes
o1 == o2 : FALSE
o1 != o2 : TRUE
o1 === o2 : FALSE
o1 !== o2 : TRUE
```

- 참고: 확장(extension)은 자기 객체의 비교(`==`) 규칙을 따로 정의할 수 있음

## 늦은 정적 바인딩 (Late Static Bindings)

> 원문: https://www.php.net/manual/en/language.oop5.late-static-bindings.php

- 5.3.0에서 추가됨
- 늦은 정적 바인딩(LSB)은 정적 상속 컨텍스트에서 "호출된 클래스"를 참조하는 데 쓰는 기능임
- 정확히는 마지막 "비전달 호출(non-forwarding call)"에서 지정된 클래스 이름을 저장하는 방식으로 동작함
  - 정적 메서드 호출: 명시적으로 지정된 클래스 (보통 `::` 연산자 왼쪽의 클래스)
  - 비정적 메서드 호출: 객체의 클래스
- "전달 호출(forwarding call)": `self::`, `parent::`, `static::`, 또는 클래스 계층을 올라가는 경우의 `forward_static_call()`로 수행하는 정적 호출
- `get_called_class()` 함수로 호출된 클래스 이름 문자열을 얻을 수 있으며, `static::`이 그 스코프를 가리킴
- 이름의 유래
  - "늦은 바인딩(late binding)": `static::`이 메서드가 정의된 클래스로 해석되지 않고 런타임 정보로 계산되기 때문
  - "정적 바인딩(static binding)": 정적 메서드 호출에 쓸 수 있기 때문 (정적 호출에만 국한되지는 않음)

### `self::`의 한계

- `self::`나 `__CLASS__` 같은 현재 클래스에 대한 정적 참조는 함수가 속한 클래스, 즉 정의된 클래스 기준으로 해석됨

#### 예제 #1 `self::` 사용

```php
<?php

class A
{
    public static function who()
    {
        echo __CLASS__;
    }

    public static function test()
    {
        self::who();
    }
}

class B extends A
{
    public static function who()
    {
        echo __CLASS__;
    }
}

B::test();

?>
```

- 출력 결과

```
A
```

### 늦은 정적 바인딩 사용법

- LSB는 런타임에 처음 호출된 클래스를 참조하는 키워드를 도입해 위 한계를 해결함
  - 즉, 앞 예제의 `test()`에서 `B`를 참조할 수 있게 하는 키워드
- 새 키워드를 도입하지 않고 이미 예약어였던 `static`을 사용하기로 결정됨

#### 예제 #2 `static::` 기본 사용

```php
<?php

class A
{
    public static function who()
    {
        echo __CLASS__;
    }

    public static function test()
    {
        static::who(); // 여기서 늦은 정적 바인딩이 적용됨
    }
}

class B extends A
{
    public static function who()
    {
        echo __CLASS__;
    }
}

B::test();

?>
```

- 출력 결과

```
B
```

- 참고: 비정적 컨텍스트에서 호출된 클래스는 객체 인스턴스의 클래스임
  - `$this->`는 같은 스코프의 private 메서드를 호출하려 하므로 `static::`을 쓰면 결과가 다를 수 있음
  - 또 다른 차이: `static::`은 정적 프로퍼티만 참조할 수 있음

#### 예제 #3 비정적 컨텍스트에서 `static::` 사용

- 주의(7.0): 예제의 `try { ... } catch (Error $e)`는 7.0+ 문법임 (`Error` 클래스는 7.0에서 추가). 5.6에서는 `$c->test()`가 잡을 수 없는 치명적 오류(Fatal error: Call to private method C::foo() from context 'A')로 종료됨

```php
<?php

class A
{
    private function foo()
    {
        echo "Success!\n";
    }

    public function test()
    {
        $this->foo();
        static::foo();
    }
}

class B extends A
{
    /* foo()는 B로 복사되므로 스코프는 여전히 A이며
    * 호출이 성공함 */
}

class C extends A
{
    private function foo()
    {
        /* 원래 메서드가 교체됨. 새 메서드의 스코프는 C */
    }
}

$b = new B();
$b->test();

$c = new C();
try {
    $c->test();
} catch (Error $e) {
    echo $e->getMessage();
}

?>
```

- 출력 결과

```
Success!
Success!
Success!
Call to private method C::foo() from scope A
```

- 참고: LSB 해석은 완전히 해석된(fully resolved) 정적 호출에서 대체(fallback) 없이 멈춤
  - 반면 `parent::`, `self::` 같은 키워드를 쓴 정적 호출은 호출 정보를 전달(forward)함

#### 예제 #4 전달 호출과 비전달 호출

```php
<?php

class A
{
    public static function foo()
    {
        static::who();
    }

    public static function who()
    {
        echo __CLASS__ . "\n";
    }
}

class B extends A
{
    public static function test()
    {
        A::foo();
        parent::foo();
        self::foo();
    }

    public static function who()
    {
        echo __CLASS__ . "\n";
    }
}

class C extends B
{
    public static function who()
    {
        echo __CLASS__ . "\n";
    }
}

C::test();

?>
```

- 출력 결과

```
A
C
C
```

- `A::foo()`: 클래스를 명시한 비전달 호출이므로 호출된 클래스가 A로 바뀜
- `parent::foo()`, `self::foo()`: 전달 호출이므로 처음 호출된 클래스 C 정보가 유지됨

## 객체와 참조 (Objects and references)

> 원문: https://www.php.net/manual/en/language.oop5.references.php

- PHP OOP에서 자주 언급되는 "객체는 기본적으로 참조로 전달된다"는 말은 완전히 맞지 않음
- PHP 참조(reference)는 별칭(alias)으로, 서로 다른 두 변수가 같은 값에 쓸 수 있게 함
- PHP에서 객체 변수는 객체 자체를 값으로 갖지 않음
  - 객체 접근자가 실제 객체를 찾을 수 있게 하는 객체 식별자(object identifier)만 가짐
- 객체를 인자로 넘기거나, 반환하거나, 다른 변수에 대입하면
  - 각 변수는 별칭이 아님
  - 같은 객체를 가리키는 식별자의 복사본을 가짐

#### 예제 #1 참조와 객체

```php
<?php
class A {
    public $foo = 1;
}  

$a = new A;
$b = $a;     // $a와 $b는 같은 식별자의 복사본
             // ($a) = ($b) = <id>
$b->foo = 2;
echo $a->foo."\n";

$c = new A;
$d = &$c;    // $c와 $d는 참조
             // ($c,$d) = <id>

$d->foo = 2;
echo $c->foo."\n";

$e = new A;

function foo($obj) {
    // ($obj) = ($e) = <id>
    $obj->foo = 2;
}

foo($e);
echo $e->foo."\n";

?>
```

- 출력 결과

```
2
2
2
```

- 세 경우 모두 프로퍼티 변경 결과는 같지만 의미는 다름
  - `$b = $a`: 식별자 복사. `$b = new A`처럼 `$b` 자체를 재대입해도 `$a`는 영향받지 않음
  - `$d = &$c`: 참조(별칭). `$d`를 재대입하면 `$c`도 바뀜

## 객체 직렬화 - 세션 안의 객체

> 원문: https://www.php.net/manual/en/language.oop5.serialization.php

- `serialize()`는 PHP에 저장할 수 있는 모든 값을 바이트 스트림 표현으로 담은 문자열을 반환함
- `unserialize()`는 이 문자열로 원래 변수 값을 다시 만들 수 있음
- `serialize()`로 객체를 저장하면 객체의 모든 변수가 저장됨
  - 메서드는 저장되지 않고 클래스 이름만 저장됨
- 객체를 `unserialize()`하려면 그 객체의 클래스가 정의되어 있어야 함
  - 클래스 A의 객체를 직렬화하면 클래스 A를 가리키고 모든 변수 값을 담은 문자열이 생성됨
  - 다른 파일에서 클래스 A의 객체를 역직렬화하려면 그 파일에 클래스 A의 정의가 먼저 있어야 함
  - 예: 클래스 A 정의를 include 파일에 두고 포함하거나, `spl_autoload_register()`를 사용

```php
<?php
// A.php:

  class A {
      public $one = 1;

      public function show_one() {
          echo $this->one;
      }
  }

// page1.php:

  include "A.php";

  $a = new A;
  $s = serialize($a);
  // page2.php가 찾을 수 있는 곳에 $s 저장
  file_put_contents('store', $s);

// page2.php:

  // unserialize가 제대로 동작하려면 필요함
  include "A.php";

  $s = file_get_contents('store');
  $a = unserialize($s);

  // 이제 $a 객체의 show_one() 함수 사용 가능
  $a->show_one();
?>
```

- 애플리케이션이 나중에 쓰려고 객체를 직렬화한다면, 애플리케이션 전체에서 그 객체의 클래스 정의를 포함하는 것을 강력히 권장함
  - 그렇지 않으면 클래스 정의 없이 객체가 역직렬화될 수 있음
  - 이 경우 PHP는 객체에 `__PHP_Incomplete_Class_Name` 클래스를 부여하며, 메서드가 없어 객체가 쓸모없게 됨
- 위 예제에서 `$a`를 `$_SESSION` 슈퍼글로벌 배열에 새 키로 추가해 세션의 일부로 만들었다면, page1.php와 page2.php뿐 아니라 모든 페이지에서 A.php를 포함해야 함
- 이 외에도 `__sleep()`과 `__wakeup()` 메서드로 객체의 직렬화/역직렬화 이벤트에 개입할 수 있음
  - `__sleep()`을 쓰면 객체 프로퍼티 중 일부만 직렬화할 수도 있음
  - 자세한 내용은 위 매직 메서드 절 참고

## 공변성과 반공변성 (Covariance and Contravariance)

> 원문: https://www.php.net/manual/en/language.oop5.variance.php

- 7.2.0에서 자식 메서드의 파라미터 타입 제약을 제거할 수 있는 부분적 반공변성(parameter type widening)이 도입됨
- 7.4.0에서 완전한 공변성/반공변성 지원이 추가됨
- 따라서 5.6/7.0에서는 오버라이드하는 메서드의 파라미터 타입과 반환 타입(7.0+)이 부모와 일치해야 함
- 개념만 간단히 정리
  - 공변성(covariance): 자식 메서드가 부모 메서드의 반환 타입보다 더 구체적인 타입을 반환할 수 있음
  - 반공변성(contravariance): 자식 메서드의 파라미터 타입이 부모보다 덜 구체적일 수 있음
- 타입 선언이 "더 구체적"인 경우
  - 유니온 타입에서 타입이 제거됨 (8.0+)
  - 인터섹션 타입에 타입이 추가됨 (8.1+)
  - 클래스 타입이 자식 클래스 타입으로 바뀜
  - `iterable`(7.1+)이 `array`나 `Traversable`로 바뀜
- 반대의 경우는 "덜 구체적"인 것으로 간주됨
- 원문 예제는 typed property(7.4+)와 반환 타입 공변성(7.4+)을 사용하므로 생략함
- 프로퍼티 가변성: 프로퍼티는 기본적으로 불변(invariant)이며, 8.4.0부터 get/set 한쪽만 있는 추상/가상 프로퍼티에 한해 공변/반공변 허용 (5.6/7.0과 무관)

## OOP 변경 이력 (OOP Changelog)

> 원문: https://www.php.net/manual/en/language.oop5.changelog.php

- PHP OOP 모델의 변경 사항 기록
- 기능 설명과 기타 내용은 OOP 모델 문서 각 절에 있음

### 7.1 이후 (축약)

- 7.1: 클래스 상수 visibility, `void`/`iterable` 클래스명 금지 / 7.2: `__autoload()` deprecated, 파라미터 타입 확장(widening), `object` 클래스명 금지, 추상 메서드 재오버라이드 / 7.3: `instanceof` 리터럴 허용, 참조로 정적 프로퍼티 분리 불가 / 7.4: `__toString()` 내 예외 허용, 공변/반공변, typed properties / 8.0: nullsafe `?->` / 8.1: final 클래스 상수 / 8.4: Property Hooks, Lazy Objects / 8.5: 트레이트 바인딩 순서 변경, final 클래스에서 static 반환 타입 대체

### 5.1 ~ 7.0

| 버전 | 설명 |
|---|---|
| 7.0.0 | Deprecated: static으로 선언되지 않은 메서드를 정적 호출하는 것 |
| 7.0.0 | Deprecated: PHP 4 스타일 생성자. 즉, 클래스와 같은 이름의 메서드 |
| 7.0.0 | Added: 그룹 use 선언. 같은 네임스페이스에서 가져오는 클래스, 함수, 상수를 하나의 `use` 문으로 묶을 수 있음 |
| 7.0.0 | Added: `new class`를 통한 익명 클래스 지원 |
| 7.0.0 | Incompatibility: Traversable이 아닌 객체를 순회하는 동작이 참조(by-reference) 배열 순회와 같아짐 |
| 7.0.0 | Changed: 사용하는 두 트레이트에 (호환되는) 프로퍼티를 정의해도 더 이상 오류가 발생하지 않음 |
| 5.6.0 | Added: `__debugInfo()` 메서드 |
| 5.5.0 | Added: `::class` 매직 상수 |
| 5.5.0 | Added: 예외 처리용 `finally` |
| 5.4.0 | Added: 트레이트 |
| 5.4.0 | Changed: 추상 클래스가 생성자 시그니처를 정의하면 이제 강제됨 |
| 5.3.3 | Changed: 네임스페이스 안의 클래스에서 클래스 이름의 마지막 요소와 같은 이름의 메서드를 더 이상 생성자로 취급하지 않음. 네임스페이스가 없는 클래스에는 영향 없음 |
| 5.3.0 | Changed: 프로토타입에 기본값이 있는 메서드를 가진 인터페이스를 구현할 때, 구현 클래스가 인터페이스의 기본값과 일치하지 않아도 됨 |
| 5.3.0 | Changed: 변수로 클래스를 참조할 수 있음 (예: `echo $classname::constant;`). 변수 값은 키워드(`self`, `parent`, `static`)일 수 없음 |
| 5.3.0 | Changed: 매직 오버로딩 메서드를 static으로 선언하면 E_WARNING 발생. public 가시성 요구도 강제됨 |
| 5.3.0 | Changed: 5.3.0 이전에는 `__autoload()`에서 던진 예외를 `catch` 블록으로 잡을 수 없어 치명적 오류가 됐음. 이제 잡을 수 있음. 단, 사용자 정의 예외를 던진다면 그 예외 클래스가 사용 가능해야 함. `__autoload`를 재귀적으로 사용해 사용자 정의 예외 클래스를 오토로드할 수 있음 |
| 5.3.0 | Added: `__callStatic` 메서드 |
| 5.3.0 | Added: 클래스 상수와 프로퍼티 정의에 heredoc, nowdoc 지원. heredoc 값은 큰따옴표 문자열과 같은 규칙을 따라야 함 (예: 변수 포함 불가) |
| 5.3.0 | Added: 늦은 정적 바인딩 |
| 5.3.0 | Added: `__invoke()` 메서드 |
| 5.2.0 | Changed: `__toString()`은 이전에는 `echo`나 `print`와 직접 결합될 때만 호출됐음. 이제 모든 문자열 컨텍스트(예: `printf()`의 `%s`)에서 호출되지만 다른 타입 컨텍스트(예: `%d`)에서는 호출되지 않음. 5.2.0부터 `__toString`이 없는 객체를 문자열로 변환하면 E_RECOVERABLE_ERROR 발생 |
| 5.1.3 | Changed: 이전 PHP 5 버전에서는 `var` 사용이 deprecated로 간주되어 E_STRICT 오류가 발생했음. 더 이상 deprecated가 아니므로 오류가 발생하지 않음 |
| 5.1.0 | Changed: `var_export()`로 내보낸 클래스에 대해 정적 메서드 `__set_state()`가 호출됨 |
| 5.1.0 | Added: `__isset()`과 `__unset()` 메서드 |

- 주의(7.0): 5.6 → 7.0 이전 시 OOP 관련으로 특히 확인할 항목
  - PHP 4 스타일 생성자(클래스명과 같은 메서드) 사용 시 E_DEPRECATED 발생 → `__construct()`로 변경
  - 비정적 메서드를 정적으로 호출하면 E_DEPRECATED 발생 (5.6에서는 E_STRICT)
