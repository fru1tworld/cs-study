# TypeScript 타입 조작과 모듈

## 타입 조작 (Type Manipulation)

> **원문:** https://www.typescriptlang.org/docs/handbook/2/types-from-types.html

- title: 타입으로부터 타입 만들기
- layout: docs
- permalink: /docs/handbook/2/types-from-types.html
- oneline: "기존 타입에서 새로운 타입을 만드는 다양한 방법 개요"

TypeScript에서는 기존 타입이나 값을 바탕으로 새 타입을 만들 수 있다. 가장 단순한 예가 제네릭이며, 다양한 타입 연산자를 조합하면 복잡한 값과 연산의 관계도 유지보수하기 쉽고 간결하게 표현할 수 있다. 이런 타입을 만드는 방법은 다음과 같다.

- [제네릭](https://www.typescriptlang.org/docs/handbook/2/generics.html) - 매개변수를 받는 타입
- [Keyof 타입 연산자](https://www.typescriptlang.org/docs/handbook/2/keyof-types.html) - `keyof` 연산자를 사용하여 새로운 타입 만들기
- [Typeof 타입 연산자](https://www.typescriptlang.org/docs/handbook/2/typeof-types.html) - `typeof` 연산자를 사용하여 새로운 타입 만들기
- [인덱스 접근 타입](https://www.typescriptlang.org/docs/handbook/2/indexed-access-types.html) - `Type['a']` 문법을 사용하여 타입의 일부에 접근하기
- [조건부 타입](https://www.typescriptlang.org/docs/handbook/2/conditional-types.html) - 타입 시스템에서 if 문처럼 동작하는 타입
- [매핑된 타입](https://www.typescriptlang.org/docs/handbook/2/mapped-types.html) - 기존 타입의 각 속성을 매핑하여 타입 만들기
- [템플릿 리터럴 타입](https://www.typescriptlang.org/docs/handbook/2/template-literal-types.html) - 템플릿 리터럴 문자열을 통해 속성을 변경하는 매핑된 타입

> **원문:** https://www.typescriptlang.org/docs/handbook/2/generics.html

- title: 제네릭
- layout: docs
- permalink: /docs/handbook/2/generics.html
- oneline: 매개변수를 받는 타입

같은 동작을 여러 타입에 적용하려면 타입마다 구현을 반복하지 않고 재사용할 방법이 필요하다. C#이나 Java에서와 마찬가지로 TypeScript에서도 제네릭을 사용한다. API의 동작은 유지하면서 사용하는 쪽에서 자신의 데이터 타입을 지정할 수 있다.

### 제네릭의 Hello World

- 제네릭의 "hello world" = 항등 함수(전달된 것을 그대로 반환하는 함수). `echo` 명령어와 유사
- 제네릭 없이는 항등 함수에 특정 타입 지정 필요

```ts
function identity(arg: number): number {
  return arg;
}
```

- 또는 `any` 타입을 사용해도 항등 함수를 설명 가능

```ts
function identity(arg: any): any {
  return arg;
}
```

`any`를 사용하면 어떤 타입의 인자든 받을 수 있지만 반환할 때 원래 타입 정보를 잃는다. 숫자를 전달해도 반환값은 어떤 타입이든 될 수 있다는 정보만 남는 것이다. 인자의 타입을 반환값에도 사용하려면 값 대신 타입을 담는 타입 변수가 필요하다.

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}
```

`Type`은 인자의 타입을 받아 반환 타입에도 그대로 사용한다. `number`를 넣으면 반환값도 `number`이므로, 여러 타입을 받으면서도 `any`처럼 타입 정보를 잃지 않는다. 호출할 때는 타입 인자를 직접 지정하거나 컴파일러가 추론하게 할 수 있다. 다음은 직접 지정하는 방식이다.

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}
let output = identity<string>("myString");
// 타입: output: string
```

- `()`가 아닌 `<>` 안에 타입 인자를 적어 `Type`을 명시적으로 `string`으로 설정
- 방법 2(가장 일반적): 타입 인자 추론 사용 → 전달하는 인자의 타입에 따라 컴파일러가 자동으로 `Type` 값 설정

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}
let output = identity("myString");
// 타입: output: string
```

- 꺾쇠 괄호(`<>`) 안에 타입을 명시적으로 전달할 필요 없음 → 컴파일러가 `"myString"` 값을 보고 `Type`을 해당 타입으로 설정
- 타입 인자 추론은 코드를 짧고 읽기 쉽게 유지하는 데 유용 → 다만 컴파일러가 타입을 추론하지 못하는 복잡한 예에서는 타입 인자를 명시적으로 전달해야 할 수 있음

### 제네릭 타입 변수 작업

- 제네릭 함수(`identity` 등)를 만들면, 컴파일러는 함수 본문에서 제네릭 타입의 매개변수를 올바르게 사용하도록 강제함
  - 즉 해당 매개변수가 어떤 타입이든 될 수 있다고 보고 다루어야 함
- 앞서의 `identity` 함수

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}
```

- 호출할 때마다 인자 `arg`의 길이를 콘솔에 기록하려고 다음과 같이 작성하면 오류가 발생함

```ts
// 오류: 제약 없는 Type에는 length 속성이 있다고 보장할 수 없음.
function loggingIdentity<Type>(arg: Type): Type {
  console.log(arg.length);
  return arg;
}
```

`Type`에는 어떤 타입이든 들어올 수 있으므로 `arg`에 `.length`가 있다고 보장할 수 없다. 예를 들어 사용자가 `number`를 전달하면 이 멤버가 없어 컴파일러가 오류를 표시한다. 배열을 받으려던 의도라면 아래처럼 인자 타입을 `Type[]`로 선언해 `.length`가 있음을 표현한다.

```ts
function loggingIdentity<Type>(arg: Type[]): Type[] {
  console.log(arg.length);
  return arg;
}
```

- `loggingIdentity`의 타입을 읽는 방법: "제네릭 함수 `loggingIdentity`는 타입 매개변수 `Type`과 `Type` 배열인 인자 `arg`를 받아 `Type` 배열을 반환"
  - 숫자 배열 전달 시 `Type`이 `number`에 바인딩 → 숫자 배열 반환
  - 전체 타입이 아닌 타입의 일부로 `Type` 사용 가능 → 유연성 확대
- 동일한 예제를 다음과 같이 작성 가능

```ts
function loggingIdentity<Type>(arg: Array<Type>): Array<Type> {
  console.log(arg.length); // 배열은 .length를 가지므로 더 이상 오류가 없습니다
  return arg;
}
```

### 제네릭 타입

제네릭 함수를 변수에 담거나 인터페이스로 표현하려면 함수 자체의 타입을 작성해야 한다. 함수 선언과 마찬가지로 타입 매개변수를 앞에 놓는다.

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}

let myIdentity: <Type>(arg: Type) => Type = identity;
```

- 타입 변수의 수와 사용 방식이 일치하는 한, 타입에서 제네릭 타입 매개변수에 다른 이름 사용 가능

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}

let myIdentity: <Input>(arg: Input) => Input = identity;
```

- 객체 리터럴 타입의 호출 시그니처로 제네릭 타입 작성도 가능

```ts
function identity<Type>(arg: Type): Type {
  return arg;
}

let myIdentity: { <Type>(arg: Type): Type } = identity;
```

- 이전 예제의 객체 리터럴을 인터페이스로 옮기면 제네릭 인터페이스가 됨

```ts
interface GenericIdentityFn {
  <Type>(arg: Type): Type;
}

function identity<Type>(arg: Type): Type {
  return arg;
}

let myIdentity: GenericIdentityFn = identity;
```

- 제네릭 매개변수를 전체 인터페이스의 매개변수로 이동하는 경우도 있음
  - 어떤 타입에 대해 제네릭인지 확인 가능(예: `Dictionary` 대신 `Dictionary<string>`)
  - 인터페이스의 다른 모든 멤버에 타입 매개변수가 노출됨

```ts
interface GenericIdentityFn<Type> {
  (arg: Type): Type;
}

function identity<Type>(arg: Type): Type {
  return arg;
}

let myIdentity: GenericIdentityFn<number> = identity;
```

타입 매개변수를 인터페이스로 옮기면 호출마다 타입을 정하는 제네릭 함수가 아니라, 제네릭 타입 안에 고정된 호출 시그니처가 들어간다. 그래서 `GenericIdentityFn<number>`처럼 인터페이스를 사용할 때 타입 인자를 지정해야 하며, 이 시그니처는 `number`를 받아 `number`를 반환하도록 고정된다.
- 제네릭 인터페이스 외에 제네릭 클래스도 가능
  - 제네릭 열거형, 네임스페이스는 불가

### 제네릭 클래스

- 제네릭 클래스는 제네릭 인터페이스와 유사한 형태
- 클래스 이름 뒤 꺾쇠 괄호(`<>`) 안에 제네릭 타입 매개변수 목록을 가짐

```ts
// 컴파일러 설정: strict: false
class GenericNumber<NumType> {
  zeroValue: NumType;
  add: (x: NumType, y: NumType) => NumType;
}

let myGenericNumber = new GenericNumber<number>();
myGenericNumber.zeroValue = 0;
myGenericNumber.add = function (x, y) {
  return x + y;
};
```

- `GenericNumber` 클래스에 `number` 타입만 쓰도록 강제하는 요소는 없음
  - `string`이나 더 복잡한 객체도 사용 가능

```ts
// 컴파일러 설정: strict: false
class GenericNumber<NumType> {
  zeroValue: NumType;
  add: (x: NumType, y: NumType) => NumType;
}
let stringNumeric = new GenericNumber<string>();
stringNumeric.zeroValue = "";
stringNumeric.add = function (x, y) {
  return x + y;
};

console.log(stringNumeric.add(stringNumeric.zeroValue, "test"));
```

- 인터페이스와 마찬가지로, 클래스 자체에 타입 매개변수를 넣으면 클래스의 모든 속성이 동일한 타입으로 작동하도록 보장 가능
- [클래스 섹션](https://www.typescriptlang.org/docs/handbook/2/classes.html)에서 다루듯 클래스 타입에는 정적 측면, 인스턴스 측면 두 가지가 있음
  - 제네릭 클래스는 인스턴스 측면에서만 제네릭 → 정적 멤버는 클래스의 타입 매개변수 사용 불가

### 제네릭 제약 조건

- 어떤 기능을 가질지 어느 정도 알고 있는 타입 집합에서만 작동하는 제네릭 함수가 필요할 수 있음
- `loggingIdentity` 예제: `arg`의 `.length`에 접근하려 했으나, 컴파일러는 모든 타입이 `.length`를 가진다고 증명할 수 없어 경고

```ts
// 오류: 제약 없는 Type에는 length 속성이 있다고 보장할 수 없음.
function loggingIdentity<Type>(arg: Type): Type {
  console.log(arg.length);
  return arg;
}
```

함수에서 필요한 것은 배열 자체가 아니라 `.length` 속성이다. 이 속성을 가진 타입은 모두 받을 수 있도록 `Lengthwise` 인터페이스를 만들고, `extends`로 `Type`의 제약을 지정한다.

```ts
interface Lengthwise {
  length: number;
}

function loggingIdentity<Type extends Lengthwise>(arg: Type): Type {
  console.log(arg.length); // 이제 .length 속성이 있다는 것을 알므로 더 이상 오류가 없습니다
  return arg;
}
```

- 제약을 둔 제네릭 함수는 더 이상 모든 타입에서 작동하지 않음

```ts
// 오류: 숫자 3에는 Lengthwise가 요구하는 length 속성이 없음.
interface Lengthwise {
  length: number;
}

function loggingIdentity<Type extends Lengthwise>(arg: Type): Type {
  console.log(arg.length);
  return arg;
}
loggingIdentity(3);
```

- 대신 필요한 모든 속성을 가진 타입의 값을 전달해야 함

```ts
interface Lengthwise {
  length: number;
}

function loggingIdentity<Type extends Lengthwise>(arg: Type): Type {
  console.log(arg.length);
  return arg;
}
loggingIdentity({ length: 10, value: 3 });
```

### 제네릭 제약 조건에서 타입 매개변수 사용

- 타입 매개변수를 다른 타입 매개변수로 제약할 수 있음
- 예: 이름이 주어지면 객체에서 해당 속성을 가져오는 경우 → `obj`에 없는 속성을 실수로 가져오지 않도록 두 타입 사이에 제약을 둠

```ts
// 오류: "m"은 x의 키인 "a" | "b" | "c" | "d"에 포함되지 않음.
function getProperty<Type, Key extends keyof Type>(obj: Type, key: Key) {
  return obj[key];
}

let x = { a: 1, b: 2, c: 3, d: 4 };

getProperty(x, "a");
getProperty(x, "m");
```

### 제네릭에서 클래스 타입 사용

- TypeScript에서 제네릭으로 팩토리를 만들 때는 생성자 함수로 클래스 타입을 참조해야 함

```ts
function create<Type>(c: { new (): Type }): Type {
  return new c();
}
```

- 더 고급 예제: prototype 속성으로 생성자 함수와 클래스 타입의 인스턴스 측면 사이의 관계를 추론, 제약

```ts
// 컴파일러 설정: strict: false
class BeeKeeper {
  hasMask: boolean = true;
}

class ZooKeeper {
  nametag: string = "Mikle";
}

class Animal {
  numLegs: number = 4;
}

class Bee extends Animal {
  numLegs = 6;
  keeper: BeeKeeper = new BeeKeeper();
}

class Lion extends Animal {
  keeper: ZooKeeper = new ZooKeeper();
}

function createInstance<A extends Animal>(c: new () => A): A {
  return new c();
}

createInstance(Lion).keeper.nametag;
createInstance(Bee).keeper.hasMask;
```

- 이 패턴은 [믹스인](https://www.typescriptlang.org/docs/handbook/mixins.html) 디자인 패턴에 사용됨

### 제네릭 매개변수 기본값

- 제네릭 타입 매개변수에 기본값을 선언하면 해당 타입 인자를 생략할 수 있음
- 예: 새 `HTMLElement`를 만드는 함수
  - 인자 없이 호출 → `HTMLDivElement` 생성
  - 첫 번째 인자로 요소 전달 → 해당 인자 타입의 요소 생성
  - 선택적으로 자식 목록도 전달 가능
  - 이전에는 다음과 같이 정의해야 했음

```ts
type Container<T, U> = {
  element: T;
  children: U;
};

declare function create(): Container<HTMLDivElement, HTMLDivElement[]>;
declare function create<T extends HTMLElement>(element: T): Container<T, T[]>;
declare function create<T extends HTMLElement, U extends HTMLElement>(
  element: T,
  children: U[]
): Container<T, U[]>;
```

- 제네릭 매개변수 기본값을 쓰면 다음과 같이 줄일 수 있음

```ts
type Container<T, U> = {
  element: T;
  children: U;
};

declare function create<T extends HTMLElement = HTMLDivElement, U extends HTMLElement[] = T[]>(
  element?: T,
  children?: U
): Container<T, U>;

const div = create();
// 타입: div: Container<HTMLDivElement, HTMLDivElement[]>

const p = create(new HTMLParagraphElement());
// 타입: p: Container<HTMLParagraphElement, HTMLParagraphElement[]>
```

- 제네릭 매개변수 기본값 규칙:

- 타입 매개변수는 기본값이 있으면 선택적으로 간주됨
- 필수 타입 매개변수는 선택적 타입 매개변수 뒤에 올 수 없음
- 타입 매개변수에 제약이 있으면 기본 타입도 이를 충족해야 함
- 타입 인자는 필수 타입 매개변수의 것만 지정하면 됨 → 지정하지 않은 타입 매개변수는 기본 타입으로 해석됨
- 기본 타입이 지정되고 추론이 후보를 선택할 수 없으면 기본 타입이 추론됨
- 기존 클래스, 인터페이스 선언과 병합되는 클래스, 인터페이스 선언은 기존 타입 매개변수에 대한 기본값 도입 가능
- 기존 클래스, 인터페이스 선언과 병합되는 클래스, 인터페이스 선언은 기본값을 지정하는 한 새 타입 매개변수 도입 가능

### 변성 어노테이션

> 특정 문제를 해결하기 위한 고급 기능이므로, 필요한 이유가 분명한 상황에서만 사용해야 함

- [공변성과 반공변성](https://en.wikipedia.org/wiki/Covariance_and_contravariance_%28computer_science%29) = 두 제네릭 타입 간의 관계를 설명하는 타입 이론 용어
- 예: 특정 타입을 `make`할 수 있는 객체를 나타내는 인터페이스

```ts
interface Producer<T> {
  make(): T;
}
```
- `Cat`은 `Animal`이므로 `Producer<Animal>`이 예상되는 곳에서 `Producer<Cat>` 사용 가능
  - 이 관계 = 공변성: `Producer<T>`에서 `Producer<U>`로의 관계는 `T`에서 `U`로의 관계와 동일
- 반대로 특정 타입을 `consume`할 수 있는 인터페이스

```ts
interface Consumer<T> {
  consume: (arg: T) => void;
}
```
- `Animal`을 받는 모든 함수는 `Cat`도 받을 수 있어야 하므로 `Consumer<Cat>`이 예상되는 곳에서 `Consumer<Animal>` 사용 가능
  - 이 관계 = 반공변성: `Consumer<T>`에서 `Consumer<U>`로의 관계는 `U`에서 `T`로의 관계와 동일
  - 공변성과 방향이 반대이므로, 반공변성은 "스스로 상쇄"되지만 공변성은 그렇지 않음
- TypeScript 같은 구조적 타입 시스템에서 공변성, 반공변성은 타입 정의에서 자연스럽게 나타나는 동작
  - 제네릭이 없어도 공변(및 반공변) 관계를 볼 수 있음

```ts
interface AnimalProducer {
  make(): Animal;
}

// CatProducer는 Animal 생산자가 예상되는
// 모든 곳에서 사용할 수 있습니다
interface CatProducer {
  make(): Cat;
}
```

- TypeScript는 구조적 타입 시스템이므로, 두 타입을 비교할 때(예: `Producer<Animal>`이 예상되는 곳에서 `Producer<Cat>`을 사용할 수 있는지) 일반 알고리즘은 두 정의를 구조적으로 확장해 구조를 비교
  - 변성을 이용하면 비교를 최적화할 수 있음: `Producer<T>`가 `T`에 대해 공변이면 `Producer<Cat>`과 `Producer<Animal>`의 관계는 `Cat`과 `Animal`의 관계와 같으므로 `Cat`과 `Animal`만 확인하면 됨
- 이 로직은 동일한 타입의 두 인스턴스화를 검사할 때만 사용 가능
  - `Producer<T>`와 `FastProducer<U>`처럼 다른 타입이면 `T`, `U`가 동일 위치를 참조한다는 보장이 없어 항상 구조적으로 검사
- 변성은 구조적 타입의 자연스러운 속성 → TypeScript는 모든 제네릭 타입의 변성을 자동으로 추론
  - 특정 종류의 순환 타입에서는 매우 드물게 이 추론이 부정확할 수 있음 → 타입 매개변수에 변성 어노테이션을 추가해 특정 변성 강제 가능

```ts
// 반공변 어노테이션
interface Consumer<in T> {
  consume: (arg: T) => void;
}

// 공변 어노테이션
interface Producer<out T> {
  make(): T;
}

// 불변 어노테이션
interface ProducerConsumer<in out T> {
  consume: (arg: T) => void;
  make(): T;
}
```
- 구조적으로 나타나는 변성과 똑같은 변성을 작성하는 경우에만 사용

> 구조적 변성과 일치하지 않는 변성 어노테이션을 절대 작성하지 마세요!

- 변성 어노테이션은 인스턴스화 기반 비교 중에만 적용 → 구조적 비교 중에는 효과 없음
  - 예: 변성 어노테이션으로 타입을 실제로 불변으로 "강제"할 수 없음

```ts
// 이렇게 하지 마세요 - 변성 어노테이션이
// 구조적 동작과 일치하지 않습니다
interface Producer<in out T> {
  make(): T;
}

// 타입 오류가 아닙니다 -- 이것은 구조적
// 비교이므로, 변성 어노테이션이
// 적용되지 않습니다
const p: Producer<string | number> = {
    make(): number {
        return 42;
    }
}
```
- 위 예에서 객체 리터럴의 `make`는 `number`를 반환 → `number`가 `string | number`가 아니므로 오류가 예상되지만, 객체 리터럴이 `Producer<string | number>`가 아닌 익명 타입이라 인스턴스화 기반 비교가 아님

> 변성 어노테이션은 구조적 동작을 변경하지 않으며 특정 상황에서만 참조됩니다

- 변성 어노테이션을 쓰는 이유와 제한 사항, 적용되지 않는 경우를 확실히 아는 경우에만 작성
  - TypeScript가 인스턴스화 기반 비교와 구조적 비교 중 무엇을 쓰는지는 명세로 정해진 동작이 아니며 버전마다 바뀔 수 있음 → 타입의 구조적 동작과 일치하는 경우에만 작성
  - 특정 변성을 "강제"하려는 용도로 사용하면 예측 불가능한 동작을 유발하므로 금지

> 타입의 구조적 동작과 일치하지 않는 변성 어노테이션을 작성하지 마세요

- TypeScript가 제네릭 타입의 변성을 자동으로 추론할 수 있으므로, 특정 필요성이 확인된 경우가 아니면 변성 어노테이션을 직접 작성할 필요는 거의 없음
  - 변성 어노테이션은 타입의 구조적 동작을 변경하지 않으며, 인스턴스화 기반 비교를 예상한 상황에서 구조적 비교가 이뤄지는 경우도 있음
  - 구조적 컨텍스트에서 타입 동작을 수정하는 용도로 쓸 수 없음 → 어노테이션이 구조적 정의와 동일하지 않으면 작성 금지
  - 올바르게 맞추기 어렵고 TypeScript가 대부분 변성을 올바르게 추론하므로, 일반 코드에서는 변성 어노테이션을 드물게 써야 함

> 타입 검사 동작을 변경하기 위해 변성 어노테이션을 사용하려고 하지 마세요; 이것은 그 용도가 아닙니다

- 변성 어노테이션은 검증되므로, "타입 디버깅" 상황에서 임시로 사용하면 유용할 수 있음
  - 어노테이션한 변성이 명백히 잘못되었으면 TypeScript가 오류를 표시

```ts
// 오류, 이 인터페이스는 확실히 T에 대해 반공변입니다
interface Foo<out T> {
  consume: (arg: T) => void;
}
```
- 다만 변성 어노테이션은 더 엄격할 수 있음(예: 실제 변성이 공변이면 `in out`도 유효). 디버깅이 끝나면 제거
- 타입 검사 성능을 최적화할 때도 매우 복잡한 타입에서는 변성 어노테이션으로 약간의 성능 이점을 볼 수 있음
  - 단, 프로파일러로 느린 특정 타입을 식별하고, 그중 변성 추론이 특히 느리다는 것을 확인하고, 작성할 어노테이션을 주의 깊게 검증한 경우에 한함

> 타입 검사 동작을 변경하기 위해 변성 어노테이션을 사용하려고 하지 마세요; 이것은 그 용도가 아닙니다

> **원문:** https://www.typescriptlang.org/docs/handbook/2/keyof-types.html

- title: Keyof 타입 연산자
- layout: docs
- permalink: /docs/handbook/2/keyof-types.html
- oneline: "타입 컨텍스트에서 keyof 연산자 사용하기"

### `keyof` 타입 연산자

- `keyof` 연산자는 객체 타입을 받아 해당 키의 문자열, 숫자 리터럴 유니온을 생성
- 다음 타입 `P`는 `type P = "x" | "y"`와 동일한 타입

```ts
type Point = { x: number; y: number };
type P = keyof Point;
// 타입: P: "x" | "y"
```

- 타입에 `string`, `number` 인덱스 시그니처가 있으면 `keyof`는 해당 타입을 대신 반환

```ts
type Arrayish = { [n: number]: unknown };
type A = keyof Arrayish;
// 타입: A: number

type Mapish = { [k: string]: boolean };
type M = keyof Mapish;
// 타입: M: string | number
```

- 이 예제에서 `M`이 `string | number`인 이유: JavaScript 객체 키는 항상 문자열로 강제 변환되므로 `obj[0]`은 `obj["0"]`과 동일
- `keyof` 타입은 매핑된 타입과 결합할 때 특히 유용(매핑된 타입은 나중에 자세히 다룸)

> **원문:** https://www.typescriptlang.org/docs/handbook/2/typeof-types.html

- title: Typeof 타입 연산자
- layout: docs
- permalink: /docs/handbook/2/typeof-types.html
- oneline: "타입 컨텍스트에서 typeof 연산자 사용하기"

### `typeof` 타입 연산자

- JavaScript에는 이미 표현식 컨텍스트에서 쓸 수 있는 `typeof` 연산자가 있음

```ts
// "string"을 출력합니다
console.log(typeof "Hello world");
```

- TypeScript는 타입 컨텍스트에서 변수, 속성의 타입을 참조하는 `typeof` 연산자를 추가

```ts
let s = "hello";
let n: typeof s;
// 타입: n: string
```

- 기본 타입에는 그다지 유용하지 않지만, 다른 타입 연산자와 결합하면 `typeof`로 많은 패턴을 편리하게 표현 가능
- 예: 미리 정의된 타입 `ReturnType<T>` → 함수 타입을 받아 반환 타입을 생성

```ts
type Predicate = (x: unknown) => boolean;
type K = ReturnType<Predicate>;
// 타입: K: boolean
```

- 함수 이름에 `ReturnType`을 사용하려 하면 오류가 표시됨

```ts
// 오류: f는 값이므로 타입 인자로 사용할 수 없음. 함수 타입은 typeof f로 참조해야 함.
function f() {
  return { x: 10, y: 3 };
}
type P = ReturnType<f>;
```

- 값과 타입은 같은 것이 아님 → 값 `f`가 가진 타입을 참조하려면 `typeof` 사용

```ts
function f() {
  return { x: 10, y: 3 };
}
type P = ReturnType<typeof f>;
// 타입: P: { x: number; y: number }
```

#### 제한 사항

- TypeScript는 `typeof`에 쓸 수 있는 표현식 종류를 의도적으로 제한
- 구체적으로 `typeof`는 식별자(변수 이름)나 그 속성에만 사용할 수 있음 → 실행된다고 생각하지만 실제로는 실행되지 않는 코드를 작성하는 실수를 방지

```ts
// 오류: 타입 위치의 typeof에는 함수 호출 표현식을 사용할 수 없음.
declare const msgbox: (prompt: string) => boolean;
// type msgbox = any;
// = ReturnType<typeof msgbox>를 사용하려고 했습니다
let shouldContinue: typeof msgbox("Are you sure you want to continue?");
```

> **원문:** https://www.typescriptlang.org/docs/handbook/2/indexed-access-types.html

- title: 인덱스 접근 타입
- layout: docs
- permalink: /docs/handbook/2/indexed-access-types.html
- oneline: "Type['a'] 문법을 사용하여 타입의 일부에 접근하기"

- 인덱스 접근 타입으로 다른 타입의 특정 속성 조회 가능

```ts
type Person = { age: number; name: string; alive: boolean };
type Age = Person["age"];
// 타입: Age: number
```

- 인덱싱에 쓰는 타입도 하나의 타입이므로 유니온, `keyof` 등 다른 타입을 그대로 사용 가능

```ts
type Person = { age: number; name: string; alive: boolean };
type I1 = Person["age" | "name"];
// 타입: I1: string | number

type I2 = Person[keyof Person];
// 타입: I2: string | number | boolean

type AliveOrName = "alive" | "name";
type I3 = Person[AliveOrName];
// 타입: I3: string | boolean
```

- 존재하지 않는 속성을 인덱싱하려 하면 오류 표시

```ts
// 오류: Person에 "alve" 속성이 없음.
type Person = { age: number; name: string; alive: boolean };
type I1 = Person["alve"];
```

- 임의의 타입으로 인덱싱하는 또 다른 예: `number`로 배열 요소의 타입 가져오기
  - `typeof`와 결합하면 배열 리터럴의 요소 타입을 편리하게 캡처 가능

```ts
const MyArray = [
  { name: "Alice", age: 15 },
  { name: "Bob", age: 23 },
  { name: "Eve", age: 38 },
];

type Person = typeof MyArray[number];
// 타입: Person: { name: string; age: number }
type Age = typeof MyArray[number]["age"];
// 타입: Age: number
// 또는
type Age2 = Person["age"];
// 타입: Age2: number
```

- 인덱싱 시 타입만 사용 가능 → `const`로 변수 참조를 만들 수는 없음

```ts
// 오류: key는 값이므로 인덱스 타입으로 사용할 수 없음. 해당 값의 타입은 typeof key로 참조해야 함.
type Person = { age: number; name: string; alive: boolean };
const key = "age";
type Age = Person[key];
```

- 다만 타입 별칭을 쓰면 비슷한 방식으로 리팩토링 가능

```ts
type Person = { age: number; name: string; alive: boolean };
type key = "age";
type Age = Person[key];
```

> **원문:** https://www.typescriptlang.org/docs/handbook/2/conditional-types.html

- title: 조건부 타입
- layout: docs
- permalink: /docs/handbook/2/conditional-types.html
- oneline: "타입 시스템에서 if 문처럼 동작하는 타입 만들기"

입력 타입에 따라 출력 타입이 달라지는 관계는 조건부 타입으로 표현할 수 있다. 다음 예제는 주어진 타입을 `Animal`에 할당할 수 있는지에 따라 `number`와 `string` 중 하나를 선택한다.

```ts
interface Animal {
  live(): void;
}
interface Dog extends Animal {
  woof(): void;
}

type Example1 = Dog extends Animal ? number : string;
// 타입: Example1: number

type Example2 = RegExp extends Animal ? number : string;
// 타입: Example2: string
```

- 조건부 타입은 JavaScript의 조건 표현식(`condition ? trueExpression : falseExpression`)과 비슷한 형태

```ts
type SomeType = any;
type OtherType = any;
type TrueType = any;
type FalseType = any;
type Stuff =
  SomeType extends OtherType ? TrueType : FalseType;
```

- `extends` 왼쪽 타입을 오른쪽 타입에 할당할 수 있으면 첫 번째 분기("true" 분기)의 타입, 아니면 두 번째 분기("false" 분기)의 타입이 됨
- 위 예제에서는 `Dog extends Animal` 여부를 직접 판단해 `number`/`string`을 고를 수 있으므로 조건부 타입이 유용해 보이지 않을 수 있지만, 제네릭과 함께 쓰면 유용함
- 예: `createLabel` 함수

```ts
interface IdLabel {
  id: number /* 일부 필드 */;
}
interface NameLabel {
  name: string /* 다른 필드 */;
}

function createLabel(id: number): IdLabel;
function createLabel(name: string): NameLabel;
function createLabel(nameOrId: string | number): IdLabel | NameLabel;
function createLabel(nameOrId: string | number): IdLabel | NameLabel {
  throw "unimplemented";
}
```

- `createLabel`의 오버로드들은 입력 타입에 따라 동작을 선택하는 단일 JavaScript 함수를 설명하며, 다음과 같은 문제가 있음
  - 라이브러리가 API 전체에서 동일한 종류의 선택을 반복해야 한다면 번거로워짐
  - 세 개의 오버로드가 필요: 타입을 확신할 수 있는 각 경우(`string`용, `number`용)와 가장 일반적인 경우(`string | number`) → `createLabel`이 처리할 수 있는 새 타입이 늘어날수록 오버로드 수가 기하급수적으로 증가
- 대신 조건부 타입으로 해당 로직을 표현 가능

```ts
interface IdLabel {
  id: number /* 일부 필드 */;
}
interface NameLabel {
  name: string /* 다른 필드 */;
}
type NameOrId<T extends number | string> = T extends number
  ? IdLabel
  : NameLabel;
```

- 이 조건부 타입을 이용하면 오버로드 없는 단일 함수로 단순화 가능

```ts
interface IdLabel {
  id: number /* 일부 필드 */;
}
interface NameLabel {
  name: string /* 다른 필드 */;
}
type NameOrId<T extends number | string> = T extends number
  ? IdLabel
  : NameLabel;
function createLabel<T extends number | string>(idOrName: T): NameOrId<T> {
  throw "unimplemented";
}

let a = createLabel("typescript");
// 타입: a: NameLabel

let b = createLabel(2.8);
// 타입: b: IdLabel

let c = createLabel(Math.random() ? "hello" : 42);
// 타입: c: IdLabel | NameLabel
```

#### 조건부 타입 제약

- 조건부 타입의 검사로 새로운 정보를 얻는 경우가 많음
  - 타입 가드로 좁히면 더 구체적인 타입을 얻는 것처럼, 조건부 타입의 true 분기에서는 검사한 타입으로 제네릭이 추가로 제약됨
- 예

```ts
// 오류: 제약 없는 T를 "message"로 인덱싱할 수 없음.
type MessageOf<T> = T["message"];
```

- `T`에 `message` 속성이 있는지 알 수 없으므로 TypeScript가 오류를 발생시킴
  - `T`를 제약하면 더 이상 오류 없음

```ts
type MessageOf<T extends { message: unknown }> = T["message"];

interface Email {
  message: string;
}

type EmailMessageContents = MessageOf<Email>;
// 타입: EmailMessageContents: string
```

- 제약을 밖으로 빼고 조건부 타입을 도입하면, `MessageOf`가 모든 타입을 받으면서 `message`가 없을 때는 `never`가 되게 할 수 있음

```ts
type MessageOf<T> = T extends { message: unknown } ? T["message"] : never;

interface Email {
  message: string;
}

interface Dog {
  bark(): void;
}

type EmailMessageContents = MessageOf<Email>;
// 타입: EmailMessageContents: string

type DogMessageContents = MessageOf<Dog>;
// 타입: DogMessageContents: never
```

- true 분기 내에서 TypeScript는 `T`가 `message` 속성을 가질 것임을 인지
- 또 다른 예: 배열 타입을 요소 타입으로 평탄화하되 그 외엔 그대로 두는 `Flatten` 타입

```ts
type Flatten<T> = T extends any[] ? T[number] : T;

// 요소 타입을 추출합니다.
type Str = Flatten<string[]>;
// 타입: Str: string

// 타입을 그대로 둡니다.
type Num = Flatten<number>;
// 타입: Num: number
```

- `Flatten`에 배열 타입이 주어지면 `number` 인덱스 접근으로 `string[]`의 요소 타입을 가져오고, 아니면 주어진 타입을 그대로 반환

#### 조건부 타입 내에서 추론

- 제약을 적용한 뒤 타입을 추출하는 작업은 매우 흔하므로, 조건부 타입은 true 분기에서 비교 대상 타입을 추론하는 `infer` 키워드를 제공
- 예: 인덱스 접근 타입으로 "수동" 추출하는 대신 `Flatten`에서 요소 타입을 추론

```ts
type Flatten<Type> = Type extends Array<infer Item> ? Item : Type;
```

`infer Item`은 `Type`이 배열일 때 그 요소 타입을 `Item`으로 추론하게 한다. 따라서 true 분기에서는 인덱스로 요소 타입을 꺼내는 과정을 직접 작성하지 않고 `Item`을 그대로 사용할 수 있다.
- `infer` 키워드로 유용한 헬퍼 타입 별칭 작성 가능
- 예: 간단한 경우 함수 타입에서 반환 타입 추출

```ts
type GetReturnType<Type> = Type extends (...args: never[]) => infer Return
  ? Return
  : never;

type Num = GetReturnType<() => number>;
// 타입: Num: number

type Str = GetReturnType<(x: string) => string>;
// 타입: Str: string

type Bools = GetReturnType<(a: boolean, b: boolean) => boolean[]>;
// 타입: Bools: boolean[]
```

- 호출 시그니처가 여러 개인 타입(오버로드된 함수 타입 등)에서는 마지막 시그니처(대개 가장 허용적인 케이스)를 기준으로 추론함 → 인자 타입 목록에 따라 오버로드를 선택할 수는 없음

```ts
declare function stringOrNum(x: string): number;
declare function stringOrNum(x: number): string;
declare function stringOrNum(x: string | number): string | number;

type T1 = ReturnType<typeof stringOrNum>;
// 타입: T1: string | number
```

### 분배적 조건부 타입

- 제네릭 타입에 적용한 조건부 타입은 유니온 타입이 주어지면 분배적이 됨

```ts
type ToArray<Type> = Type extends any ? Type[] : never;
```

- `ToArray`에 유니온 타입을 넣으면 조건부 타입이 해당 유니온의 각 멤버에 적용됨

```ts
type ToArray<Type> = Type extends any ? Type[] : never;

type StrArrOrNumArr = ToArray<string | number>;
// 타입: StrArrOrNumArr: string[] | number[]
```

- 여기서 `ToArray`는 다음 유니온에 대해 분배됨

```ts
type StrArrOrNumArr =
  string | number;
```

- 유니온의 각 멤버 타입에 매핑되어 사실상 다음과 같아짐

```ts
type ToArray<Type> = Type extends any ? Type[] : never;
type StrArrOrNumArr =
  ToArray<string> | ToArray<number>;
```

- 결과적으로 다음이 남음

```ts
type StrArrOrNumArr =
  string[] | number[];
```

- 일반적으로 분배성이 원하는 동작
- 분배를 피하려면 `extends` 키워드의 양쪽을 각각 대괄호로 둘러싸면 됨

```ts
type ToArrayNonDist<Type> = [Type] extends [any] ? Type[] : never;

// 'ArrOfStrOrNum'은 더 이상 유니온이 아닙니다.
type ArrOfStrOrNum = ToArrayNonDist<string | number>;
// 타입: ArrOfStrOrNum: (string | number)[]
```

> **원문:** https://www.typescriptlang.org/docs/handbook/2/mapped-types.html

- title: 매핑된 타입
- layout: docs
- permalink: /docs/handbook/2/mapped-types.html
- oneline: "기존 타입을 재사용하여 타입 생성하기"

- 반복을 피하려면 다른 타입을 기반으로 타입을 만들어야 할 때가 있음
- 매핑된 타입은 미리 선언되지 않은 속성의 타입을 선언하는 인덱스 시그니처 문법을 기반으로 함

```ts
type Horse = {};
type OnlyBoolsAndHorses = {
  [key: string]: boolean | Horse;
};

const conforms: OnlyBoolsAndHorses = {
  del: true,
  rodney: false,
};
```

- 매핑된 타입은 `PropertyKey`의 유니온(주로 [`keyof`](https://www.typescriptlang.org/docs/handbook/2/indexed-access-types.html)로 생성)을 이용해 키를 반복하며 타입을 생성하는 제네릭 타입

```ts
type OptionsFlags<Type> = {
  [Property in keyof Type]: boolean;
};
```

- 위 예제에서 `OptionsFlags`는 `Type`의 모든 속성을 가져와 값을 불리언으로 변경

```ts
type OptionsFlags<Type> = {
  [Property in keyof Type]: boolean;
};
type Features = {
  darkMode: () => void;
  newUserProfile: () => void;
};

type FeatureOptions = OptionsFlags<Features>;
// 타입: FeatureOptions: { darkMode: boolean; newUserProfile: boolean }
```

#### 매핑 수정자

- 매핑 중 적용 가능한 추가 수정자 2가지: `readonly`(가변성), `?`(선택성)
- `-`, `+`를 접두사로 붙여 제거, 추가 가능
  - 접두사 없으면 `+`로 간주

```ts
// 타입의 속성에서 'readonly' 속성을 제거합니다
type CreateMutable<Type> = {
  -readonly [Property in keyof Type]: Type[Property];
};

type LockedAccount = {
  readonly id: string;
  readonly name: string;
};

type UnlockedAccount = CreateMutable<LockedAccount>;
// 타입: UnlockedAccount: { id: string; name: string }
```

```ts
// 타입의 속성에서 'optional' 속성을 제거합니다
type Concrete<Type> = {
  [Property in keyof Type]-?: Type[Property];
};

type MaybeUser = {
  id: string;
  name?: string;
  age?: number;
};

type User = Concrete<MaybeUser>;
// 타입: User: { id: string; name: string; age: number }
```

### `as`를 통한 키 재매핑

- TypeScript 4.1 이상에서는 매핑된 타입의 `as` 절로 키를 다시 매핑 가능

```ts
type MappedTypeWithNewProperties<Type> = {
    [Properties in keyof Type as NewKeyType]: Type[Properties]
}
```

- [템플릿 리터럴 타입](https://www.typescriptlang.org/docs/handbook/2/template-literal-types.html) 같은 기능을 활용해 이전 속성 이름에서 새 속성 이름을 만들 수 있음

```ts
type Getters<Type> = {
    [Property in keyof Type as `get${Capitalize<string & Property>}`]: () => Type[Property]
};

interface Person {
    name: string;
    age: number;
    location: string;
}

type LazyPerson = Getters<Person>;
// 타입: LazyPerson: { getName: () => string; getAge: () => number; getLocation: () => string }
```

- 조건부 타입으로 `never`를 생성해 키를 필터링할 수도 있음

```ts
// 'kind' 속성을 제거합니다
type RemoveKindField<Type> = {
    [Property in keyof Type as Exclude<Property, "kind">]: Type[Property]
};

interface Circle {
    kind: "circle";
    radius: number;
}

type KindlessCircle = RemoveKindField<Circle>;
// 타입: KindlessCircle: { radius: number }
```

- `string | number | symbol` 유니온뿐 아니라 모든 타입의 유니온에 대해 매핑 가능

```ts
type EventConfig<Events extends { kind: string }> = {
    [E in Events as E["kind"]]: (event: E) => void;
}

type SquareEvent = { kind: "square", x: number, y: number };
type CircleEvent = { kind: "circle", radius: number };

type Config = EventConfig<SquareEvent | CircleEvent>
// 타입: Config: { square: (event: SquareEvent) => void; circle: (event: CircleEvent) => void }
```

#### 추가 탐구

- 매핑된 타입은 이 섹션의 다른 타입 조작 기능과 함께 사용할 수 있음
- 예: [조건부 타입을 사용하는 매핑된 타입](https://www.typescriptlang.org/docs/handbook/2/conditional-types.html) → 객체의 `pii` 속성이 리터럴 `true`인지에 따라 `true`/`false` 반환

```ts
type ExtractPII<Type> = {
  [Property in keyof Type]: Type[Property] extends { pii: true } ? true : false;
};

type DBFields = {
  id: { format: "incrementing" };
  name: { type: string; pii: true };
};

type ObjectsNeedingGDPRDeletion = ExtractPII<DBFields>;
// 타입: ObjectsNeedingGDPRDeletion: { id: false; name: true }
```

> **원문:** https://www.typescriptlang.org/docs/handbook/2/template-literal-types.html

- title: 템플릿 리터럴 타입
- layout: docs
- permalink: /docs/handbook/2/template-literal-types.html
- oneline: "템플릿 리터럴 문자열을 통해 속성을 변경하는 매핑된 타입 생성하기"

- 템플릿 리터럴 타입은 [문자열 리터럴 타입](https://www.typescriptlang.org/docs/handbook/2/everyday-types.html#literal-types)을 기반으로 하며, 유니온을 통해 많은 문자열로 확장 가능
- [JavaScript의 템플릿 리터럴 문자열](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Template_literals)과 동일한 문법을 타입 위치에서 사용
  - 구체적인 리터럴 타입과 함께 쓰면 내용을 연결해 새 문자열 리터럴 타입을 생성

```ts
type World = "world";

type Greeting = `hello ${World}`;
// 타입: Greeting: "hello world"
```

- 보간 위치에 유니온을 쓰면, 결과 타입은 각 유니온 멤버가 나타낼 수 있는 모든 문자열 리터럴의 집합이 됨

```ts
type EmailLocaleIDs = "welcome_email" | "email_heading";
type FooterLocaleIDs = "footer_title" | "footer_sendoff";

type AllLocaleIDs = `${EmailLocaleIDs | FooterLocaleIDs}_id`;
// 타입: AllLocaleIDs: "welcome_email_id" | "email_heading_id" | "footer_title_id" | "footer_sendoff_id"
```

- 보간 위치가 여러 개이면 각 위치의 유니온이 교차 곱셈되어 모든 조합이 만들어짐

```ts
type EmailLocaleIDs = "welcome_email" | "email_heading";
type FooterLocaleIDs = "footer_title" | "footer_sendoff";
type AllLocaleIDs = `${EmailLocaleIDs | FooterLocaleIDs}_id`;
type Lang = "en" | "ja" | "pt";

type LocaleMessageIDs = `${Lang}_${AllLocaleIDs}`;
// 타입: LocaleMessageIDs: "en_welcome_email_id" | "en_email_heading_id" | "en_footer_title_id" | "en_footer_sendoff_id" | "ja_welcome_email_id" | "ja_email_heading_id" | "ja_footer_title_id" | "ja_footer_sendoff_id" | "pt_welcome_email_id" | "pt_email_heading_id" | "pt_footer_title_id" | "pt_footer_sendoff_id"
```

- 큰 문자열 유니온은 일반적으로 미리 생성해 두는 것을 권장하지만, 작은 경우에는 교차 곱셈 방식도 유용

#### 타입에서의 문자열 유니온

- 템플릿 리터럴은 타입 내부 정보를 기반으로 새 문자열을 정의할 때 특히 유용
- 예: 함수(`makeWatchedObject`)가 전달된 객체에 `on()`이라는 새 함수를 추가하는 경우
  - JavaScript 호출 예: `makeWatchedObject(baseObject)`. 기본 객체는 다음과 같은 형태

```ts
// 예제 설정: 진단 오류를 표시하지 않음
const passedObject = {
  firstName: "Saoirse",
  lastName: "Ronan",
  age: 26,
};
```

- 기본 객체에 추가될 `on` 함수는 인자 2개를 받음: `eventName`(`string`), `callback`(`function`)
- `eventName`은 `attributeInThePassedObject + "Changed"` 형식 → 예: `firstName` 속성에서 파생된 `firstNameChanged`
- `callback` 호출 시 조건
  - `attributeInThePassedObject` 이름과 연관된 타입의 값이 전달돼야 함: `firstName`이 `string`이므로 `firstNameChanged` 콜백은 `string` 인자를, `age` 이벤트 콜백은 `number` 인자를 받음
  - `void` 반환 타입 (시연 단순화 목적)
- `on()`의 단순한 시그니처는 `on(eventName: string, callback: (newValue: any) => void)`이지만, 여기에는 위 타입 제약이 드러나지 않음 → 템플릿 리터럴 타입으로 이 제약을 코드에 반영 가능

```ts
// 예제 설정: 진단 오류를 표시하지 않음
declare function makeWatchedObject(obj: any): any;
const person = makeWatchedObject({
  firstName: "Saoirse",
  lastName: "Ronan",
  age: 26,
});

// makeWatchedObject가 익명 Object에 `on`을 추가했습니다

person.on("firstNameChanged", (newValue) => {
  console.log(`firstName was changed to ${newValue}!`);
});
```

- `on`은 `"firstName"`이 아닌 `"firstNameChanged"`를 수신 → 이벤트 이름을 관찰 대상 객체의 속성 이름 유니온 + "Changed" 접미사로 제한하면 `on()`의 사양이 더 견고해짐
  - JavaScript에서는 이런 계산이 손쉬우며(예: ``Object.keys(passedObject).map(x => `${x}Changed`)``), 타입 시스템의 템플릿 리터럴도 비슷한 문자열 조작 방법을 제공

```ts
type PropEventSource<Type> = {
    on(eventName: `${string & keyof Type}Changed`, callback: (newValue: any) => void): void;
};

/// 속성의 변경 사항을 관찰할 수 있도록
/// `on` 메서드가 있는 "관찰된 객체"를 생성합니다.
declare function makeWatchedObject<Type>(obj: Type): Type & PropEventSource<Type>;
```

- 이제 잘못된 속성을 전달하면 오류가 발생함

```ts
// 오류: "firstName"과 "frstNameChanged"는 허용된 변경 이벤트 이름에 포함되지 않음.
type PropEventSource<Type> = {
    on(eventName: `${string & keyof Type}Changed`, callback: (newValue: any) => void): void;
};

declare function makeWatchedObject<T>(obj: T): T & PropEventSource<T>;
const person = makeWatchedObject({
  firstName: "Saoirse",
  lastName: "Ronan",
  age: 26
});

person.on("firstNameChanged", () => {});

// 쉬운 인적 오류 방지(이벤트 이름 대신 키 사용)
person.on("firstName", () => {});

// 오타 방지
person.on("frstNameChanged", () => {});
```

#### 템플릿 리터럴을 사용한 추론

- 위 예제는 원래 전달된 객체의 정보를 다 활용하지 못함: `firstName` 변경(`firstNameChanged` 이벤트)이면 콜백이 `string` 인자를, `age` 변경이면 `number` 인자를 받아야 하는데도 `callback` 인자 타입으로 `any`를 사용
  - 템플릿 리터럴 타입으로 속성의 데이터 타입과 해당 콜백 첫 번째 인자의 타입을 동일하게 보장 가능
- 이를 위해 제네릭이 있는 함수로 다음을 수행
  - 1\. 첫 번째 인자에서 사용된 리터럴을 리터럴 타입으로 캡처
  - 2\. 해당 리터럴 타입이 제네릭의 유효한 속성 유니온에 속하는지 검증
  - 3\. 검증된 속성의 타입을 인덱스 접근으로 제네릭 구조에서 조회
  - 4\. 이 타입 정보를 콜백 함수 인자의 타입 확인에 적용

```ts
type PropEventSource<Type> = {
    on<Key extends string & keyof Type>
        (eventName: `${Key}Changed`, callback: (newValue: Type[Key]) => void): void;
};

declare function makeWatchedObject<Type>(obj: Type): Type & PropEventSource<Type>;

const person = makeWatchedObject({
  firstName: "Saoirse",
  lastName: "Ronan",
  age: 26
});

person.on("firstNameChanged", newName => {
    // 타입: newName: string
    console.log(`new name is ${newName.toUpperCase()}`);
});

person.on("ageChanged", newAge => {
    // 타입: newAge: number
    if (newAge < 0) {
        console.warn("warning! negative age");
    }
})
```

`on`을 제네릭 메서드로 정의하면 이벤트 이름에서 속성 이름을 추론할 수 있다. `"firstNameChanged"`를 전달했을 때는 `"Changed"` 앞부분을 `Key`에 맞춰 `"firstName"`을 얻고, 원래 객체에서 그 속성의 타입인 `string`을 가져온다. `"ageChanged"`도 같은 방식으로 `number`에 연결된다. 이런 추론을 조합하면 문자열을 분해하거나 다른 형태로 재구성할 수 있다.

### 내장 문자열 조작 타입

- TypeScript는 문자열 조작에 쓸 수 있는 타입 집합을 내장 제공
- 이 타입들은 성능을 위해 컴파일러에 내장되어 있어 TypeScript의 `.d.ts` 파일에서는 찾을 수 없음

#### `Uppercase<StringType>`

- 문자열의 각 문자를 대문자로 변환

- 예제

  ```ts
  type Greeting = "Hello, world"
  type ShoutyGreeting = Uppercase<Greeting>
  // 타입: ShoutyGreeting: "HELLO, WORLD"

  type ASCIICacheKey<Str extends string> = `ID-${Uppercase<Str>}`
  type MainID = ASCIICacheKey<"my_app">
  // 타입: MainID: "ID-MY_APP"
  ```

#### `Lowercase<StringType>`

- 문자열의 각 문자를 소문자로 변환

- 예제

  ```ts
  type Greeting = "Hello, world"
  type QuietGreeting = Lowercase<Greeting>
  // 타입: QuietGreeting: "hello, world"

  type ASCIICacheKey<Str extends string> = `id-${Lowercase<Str>}`
  type MainID = ASCIICacheKey<"MY_APP">
  // 타입: MainID: "id-my_app"
  ```

#### `Capitalize<StringType>`

- 문자열의 첫 번째 문자를 대문자로 변환

- 예제

  ```ts
  type LowercaseGreeting = "hello, world";
  type Greeting = Capitalize<LowercaseGreeting>;
  // 타입: Greeting: "Hello, world"
  ```

#### `Uncapitalize<StringType>`

- 문자열의 첫 번째 문자를 소문자로 변환

- 예제

  ```ts
  type UppercaseGreeting = "HELLO WORLD";
  type UncomfortableGreeting = Uncapitalize<UppercaseGreeting>;
  // 타입: UncomfortableGreeting: "hELLO WORLD"
  ```

- 내장 문자열 조작 타입의 기술적 세부 사항

  - TypeScript 4.1 기준으로 내장 함수는 JavaScript 문자열 런타임 함수를 직접 사용해 문자열을 조작하며 로케일을 인식하지 않음

  ```typescript
  function applyStringMapping(symbol: Symbol, str: string) {
      switch (intrinsicTypeKinds.get(symbol.escapedName as string)) {
          case IntrinsicTypeKind.Uppercase: return str.toUpperCase();
          case IntrinsicTypeKind.Lowercase: return str.toLowerCase();
          case IntrinsicTypeKind.Capitalize: return str.charAt(0).toUpperCase() + str.slice(1);
          case IntrinsicTypeKind.Uncapitalize: return str.charAt(0).toLowerCase() + str.slice(1);
      }
      return str;
  }
  ```

## 모듈과 네임스페이스

## 모듈

> **원문:** https://www.typescriptlang.org/docs/handbook/2/modules.html

- JavaScript에는 오래전부터 코드를 모듈화하는 다양한 방법이 있었음
- 2012년부터 존재해 온 TypeScript는 이러한 형식 다수를 지원하지만, 시간이 지나며 커뮤니티와 JavaScript 명세는 ES Modules(ES6 modules)로 수렴
  - `import`/`export` 구문으로 알려짐
- ES Modules는 2015년 JavaScript 명세에 추가되었고, 2020년에는 대부분의 웹 브라우저와 JavaScript 런타임이 지원
- 핸드북은 ES Modules와 그 선행자인 CommonJS `module.exports =` 구문을 모두 다룸
  - 다른 모듈 패턴은 [모듈](https://www.typescriptlang.org/docs/handbook/modules.html) 참조 섹션 참고

### JavaScript 모듈이 정의되는 방법

- TypeScript에서(ECMAScript 2015와 마찬가지로) 최상위 `import`, `export`를 포함하는 파일은 모듈로 간주됨
- 반대로 최상위 import, export 선언이 없는 파일은 내용이 전역 범위(모듈에서도 마찬가지)에서 사용 가능한 스크립트로 처리
- 모듈은 전역 범위가 아닌 자체 범위 내에서 실행
  - 모듈에서 선언된 변수, 함수, 클래스는 export로 명시적으로 내보내지 않으면 모듈 외부에서 보이지 않음
  - 다른 모듈에서 내보낸 것을 쓰려면 import로 가져와야 함

### 비모듈

- JavaScript 명세: `import`, `export`, 최상위 `await`이 없는 JavaScript 파일은 스크립트로 간주되며 모듈이 아님
- 스크립트 파일 내 변수, 타입은 공유 전역 범위에 선언됨 → 여러 입력 파일을 하나의 출력으로 합칠 때 [`outFile`](https://www.typescriptlang.org/tsconfig#outFile) 컴파일러 옵션을 쓰거나, HTML에서 여러 `<script>` 태그로 (올바른 순서로!) 로드한다고 가정
- `import`, `export`가 없는 파일을 모듈로 처리하고 싶다면 다음 줄을 추가

```ts
export {};
```

- 이 줄을 추가하면 파일은 아무것도 내보내지 않는 모듈이 됨
  - 이 구문은 모듈 대상과 무관하게 작동

### TypeScript의 모듈

- TypeScript에서 모듈 기반 코드를 작성할 때 고려할 세 가지 주요 사항

- 구문: import와 export에 사용할 구문
- 모듈 해결: 모듈 이름(또는 경로)과 디스크의 파일 사이의 관계
- 모듈 출력 대상: 출력된 JavaScript 모듈의 형태

#### ES Module 구문

- 파일은 `export default`로 주요 내보내기 선언 가능

```ts
// 파일: hello.ts
export default function helloWorld() {
  console.log("Hello, world!");
}
```

- 다음처럼 가져올 수 있음

```ts
// 파일: hello.ts
export default function helloWorld() {
  console.log("Hello, world!");
}
// 파일: index.ts
import helloWorld from "./hello.js";
helloWorld();
```

- 기본 내보내기 외에도 `default`를 생략한 `export`로 변수, 함수를 둘 이상 내보낼 수 있음

```ts
// 파일: maths.ts
export var pi = 3.14;
export let squareTwo = 1.41;
export const phi = 1.61;

export class RandomNumberGenerator {}

export function absolute(num: number) {
  if (num < 0) return num * -1;
  return num;
}
```

- 내보낸 항목은 다른 파일에서 `import` 구문으로 가져와 사용

```ts
// 파일: maths.ts
export var pi = 3.14;
export let squareTwo = 1.41;
export const phi = 1.61;
export class RandomNumberGenerator {}
export function absolute(num: number) {
  if (num < 0) return num * -1;
  return num;
}
// 파일: app.ts
import { pi, phi, absolute } from "./maths.js";

console.log(pi);
const absPhi = absolute(phi);
// 타입: absPhi: number
```

#### 추가 Import 구문

- import는 `import {old as new}` 형식으로 이름을 바꿀 수 있음

```ts
// 파일: maths.ts
export var pi = 3.14;
// 파일: app.ts
import { pi as π } from "./maths.js";

console.log(π);
// 타입: π: number
```

- 위 구문들은 하나의 `import`에 섞어 쓸 수 있음

```ts
// 파일: maths.ts
export const pi = 3.14;
export default class RandomNumberGenerator {}

// 파일: app.ts
import RandomNumberGenerator, { pi as π } from "./maths.js";

RandomNumberGenerator;
// 타입: RandomNumberGenerator: typeof RandomNumberGenerator (클래스 생성자)

console.log(π);
// 타입: π: 3.14
```

- `* as name`으로 내보낸 모든 객체를 단일 네임스페이스에 담아 가져올 수 있음

```ts
// 파일: maths.ts
export var pi = 3.14;
export let squareTwo = 1.41;
export const phi = 1.61;

export function absolute(num: number) {
  if (num < 0) return num * -1;
  return num;
}
// 파일: app.ts
import * as math from "./maths.js";

console.log(math.pi);
const positivePhi = math.absolute(math.phi);
// 타입: positivePhi: number
```

- `import "./file"`로 파일을 가져오면서 현재 모듈에 변수를 전혀 담지 않을 수도 있음

```ts
// 파일: maths.ts
export var pi = 3.14;
// 파일: app.ts
import "./maths.js";

console.log("3.14");
```

- 이 경우 `import` 자체는 아무것도 하지 않지만, `maths.ts`의 모든 코드가 평가되면서 다른 객체에 영향을 미치는 부작용이 생길 수 있음

- TypeScript 전용 ES Module 구문

  - 타입도 JavaScript 값과 같은 구문으로 내보내고 가져올 수 있음

  ```ts
  // 파일: animal.ts
  export type Cat = { breed: string; yearOfBirth: number };

  export interface Dog {
    breeds: string[];
    yearOfBirth: number;
  }

  // 파일: app.ts
  import { Cat, Dog } from "./animal.js";
  type Animals = Cat | Dog;
  ```

  - TypeScript는 타입 import를 선언하는 두 가지 방식을 `import` 구문에 추가

  - `import type`

    - 타입_만_ 가져올 수 있는 import 문

    ```ts
    // 파일: animal.ts
    export type Cat = { breed: string; yearOfBirth: number };
    export type Dog = { breeds: string[]; yearOfBirth: number };
    export const createCatName = () => "fluffy";

    // 파일: valid.ts
    import type { Cat, Dog } from "./animal.js";
    export type Animals = Cat | Dog;

    // 파일: app.ts
    // 오류: import type으로 가져온 createCatName은 런타임 함수로 호출할 수 없음.
    import type { createCatName } from "./animal.js";
    const name = createCatName();
    ```

  - 인라인 `type` imports

    - TypeScript 4.5에서는 개별 import에 `type`을 접두사로 붙여 가져온 참조가 타입임을 표시 가능

    ```ts
    // 파일: animal.ts
    export type Cat = { breed: string; yearOfBirth: number };
    export type Dog = { breeds: string[]; yearOfBirth: number };
    export const createCatName = () => "fluffy";
    // 파일: app.ts
    import { createCatName, type Cat, type Dog } from "./animal.js";

    export type Animals = Cat | Dog;
    const name = createCatName();
    ```

    - 이 두 방식을 사용하면 Babel, swc, esbuild 같은 비TypeScript 트랜스파일러가 안전하게 제거할 수 있는 import를 식별할 수 있음

- CommonJS 동작을 가진 ES Module 구문

  - TypeScript는 CommonJS, AMD `require`에 직접 대응하는 ES Module 구문을 제공
  - ES Module import는 대부분의 경우 해당 환경의 `require`와 같지만, 이 구문은 TypeScript 파일에서 CommonJS 출력과 1대1 일치를 보장

  ```ts
  /// <reference types="node" />
  // 컴파일러 설정: module: commonjs
  import fs = require("fs");
  const code = fs.readFileSync("hello.ts", "utf8");
  ```

  - 이 구문에 대한 자세한 내용은 [모듈 참조 페이지](https://www.typescriptlang.org/docs/handbook/modules.html#export--and-import--require) 참고

### CommonJS 구문

- CommonJS는 npm의 모듈 대부분이 배포되는 형식
- ES Modules 구문으로 작성하더라도, CommonJS 구문의 동작을 간단히 이해해두면 디버깅에 도움이 됨

- 내보내기

  - 식별자는 전역 `module`의 `exports` 속성을 설정해 내보냄

  ```ts
  /// <reference types="node" />
  function absolute(num: number) {
    if (num < 0) return num * -1;
    return num;
  }

  module.exports = {
    pi: 3.14,
    squareTwo: 1.41,
    phi: 1.61,
    absolute,
  };
  ```

  - 이런 파일은 `require` 문으로 가져올 수 있음

  ```ts
  // 컴파일러 설정: module: commonjs
  // 파일: maths.ts
  /// <reference types="node" />
  function absolute(num: number) {
    if (num < 0) return num * -1;
    return num;
  }

  module.exports = {
    pi: 3.14,
    squareTwo: 1.41,
    phi: 1.61,
    absolute,
  };
  // 파일: index.ts
  const maths = require("./maths");
  maths.pi;
  // 타입: maths.pi: any (Node.js require의 반환 타입이 any)
  ```

  - JavaScript 구조 분해로 약간 단순화도 가능

  ```ts
  // 컴파일러 설정: module: commonjs
  // 파일: maths.ts
  /// <reference types="node" />
  function absolute(num: number) {
    if (num < 0) return num * -1;
    return num;
  }

  module.exports = {
    pi: 3.14,
    squareTwo: 1.41,
    phi: 1.61,
    absolute,
  };
  // 파일: index.ts
  const { squareTwo } = require("./maths");
  squareTwo;
  // 타입: squareTwo: any (Node.js require의 반환 타입이 any)
  ```

#### CommonJS와 ES Modules 상호 운용

- 기본 import와 모듈 네임스페이스 객체 import를 구분하는 방식에서 CommonJS와 ES Modules의 기능이 일치하지 않음
- TypeScript는 [`esModuleInterop`](https://www.typescriptlang.org/tsconfig#esModuleInterop) 플래그로 두 제약 집합 간 마찰을 줄임

### TypeScript의 모듈 해결 옵션

- 모듈 해결 = `import`, `require` 문의 문자열이 참조하는 파일을 결정하는 과정
- TypeScript의 두 가지 해결 전략: Classic, Node
  - Classic은 [`module`](https://www.typescriptlang.org/tsconfig#module)이 `commonjs`가 아닐 때의 기본값
    - 이전 버전 호환성 목적
  - Node 전략은 Node.js의 CommonJS 모드 동작을 복제하며 `.ts`, `.d.ts`에 대한 추가 검사 포함
- 모듈 전략에 영향을 주는 TSConfig 플래그: [`moduleResolution`](https://www.typescriptlang.org/tsconfig#moduleResolution), [`baseUrl`](https://www.typescriptlang.org/tsconfig#baseUrl), [`paths`](https://www.typescriptlang.org/tsconfig#paths), [`rootDirs`](https://www.typescriptlang.org/tsconfig#rootDirs)
- 각 전략의 상세 동작은 [모듈 해결](https://www.typescriptlang.org/docs/handbook/modules/reference.html#the-moduleresolution-compiler-option) 참조 페이지 참고

### TypeScript의 모듈 출력 옵션

- 내보낸 JavaScript 출력에 영향을 미치는 옵션 2가지

- [`target`](https://www.typescriptlang.org/tsconfig#target): 어떤 JS 기능을 다운레벨(이전 런타임용으로 변환)하고 어떤 것을 그대로 유지할지 결정
- [`module`](https://www.typescriptlang.org/tsconfig#module): 모듈이 서로 상호 작용하는 데 쓰는 코드를 결정

- 어떤 [`target`](https://www.typescriptlang.org/tsconfig#target)을 쓸지는 코드를 실행할 JavaScript 런타임이 제공하는 기능에 따라 결정 → 예: 지원하는 가장 오래된 웹 브라우저, 실행 대상인 가장 낮은 버전의 Node.js, Electron 같은 런타임의 고유 제약
- 모듈 간 모든 통신은 모듈 로더를 거침 → 어떤 로더를 쓸지는 [`module`](https://www.typescriptlang.org/tsconfig#module) 옵션이 결정
  - 런타임의 모듈 로더는 모듈을 실행하기 전에 모든 종속성을 찾아 실행하는 역할

아래의 TypeScript 파일을 서로 다른 [`module`](https://www.typescriptlang.org/tsconfig#module) 설정으로 컴파일하면 출력 형식의 차이를 확인할 수 있다. 각 예제는 컴파일 입력과 적용할 설정을 보여준다.

```ts
// 파일: constants.ts
export const valueOfPi = 3.142;
// 파일: index.ts
import { valueOfPi } from "./constants.js";

export const twoPi = valueOfPi * 2;
```

- `ES2020`

  ```ts
  // 아래 코드는 컴파일 입력이며, module 설정에 따라 JavaScript 출력이 달라짐
  // 컴파일러 설정: module: es2020
  // 예제 설정: 진단 오류를 표시하지 않음
  import { valueOfPi } from "./constants.js";

  export const twoPi = valueOfPi * 2;
  ```

- `CommonJS`

  ```ts
  // 아래 코드는 컴파일 입력이며, module 설정에 따라 JavaScript 출력이 달라짐
  // 컴파일러 설정: module: commonjs
  // 예제 설정: 진단 오류를 표시하지 않음
  import { valueOfPi } from "./constants.js";

  export const twoPi = valueOfPi * 2;
  ```

- `UMD`

  ```ts
  // 아래 코드는 컴파일 입력이며, module 설정에 따라 JavaScript 출력이 달라짐
  // 컴파일러 설정: module: umd
  // 예제 설정: 진단 오류를 표시하지 않음
  import { valueOfPi } from "./constants.js";

  export const twoPi = valueOfPi * 2;
  ```

  > ES2020 출력은 원래 `index.ts`와 실질적으로 같음.

  - 사용 가능한 모든 옵션과 각 옵션의 출력 JavaScript 코드는 [`module`에 대한 TSConfig 참조](https://www.typescriptlang.org/tsconfig#module) 참고

### TypeScript 네임스페이스

- TypeScript에는 ES Modules 표준보다 먼저 나온 `namespaces`라는 자체 모듈 형식이 있음
- 이 구문은 복잡한 정의 파일을 만드는 데 유용한 기능이 많아 [DefinitelyTyped](https://github.com/DefinitelyTyped/DefinitelyTyped)에서 여전히 활발히 사용됨
- 폐기된 것은 아니지만, 네임스페이스 기능 대부분이 ES Modules에도 있으므로 JavaScript의 방향에 맞춰 ES Modules 사용을 권장
- 네임스페이스 상세는 [네임스페이스 참조 페이지](https://www.typescriptlang.org/docs/handbook/namespaces.html) 참고

## 모듈 - 소개

> **원문:** https://www.typescriptlang.org/docs/handbook/modules/introduction.html

- 이 문서는 네 섹션으로 구성:

- 1\. [이론](https://www.typescriptlang.org/docs/handbook/modules/theory.html): TypeScript가 모듈에 접근하는 방식의 배경
  - 상황에 맞는 모듈 관련 컴파일러 옵션을 작성하거나, TypeScript를 다른 도구와 통합하는 방법을 추론하거나, TypeScript가 의존성 패키지를 처리하는 방식을 이해하려면 여기서 시작하는 것을 권장
  - 이론을 알면 가이드와 참조 페이지를 읽기 쉽고, 문서에서 다루지 않는 실제 문제를 풀 때도 사고의 틀로 쓸 수 있음
- 2\. [가이드](https://www.typescriptlang.org/docs/handbook/modules/guides/choosing-compiler-options.html): 새 프로젝트에 맞는 컴파일 설정을 고르는 것부터 시작해 실제 작업 방법을 보여줌 → 빨리 시작하려는 초보자와, 이론은 알지만 복잡한 작업의 구체적 지침이 필요한 전문가 모두에게 적합
- 3\. [참조](https://www.typescriptlang.org/docs/handbook/modules/reference.html): 앞 섹션에서 제시된 구문, 구성에 대한 상세 설명
- 4\. [부록](https://www.typescriptlang.org/docs/handbook/modules/appendices/esm-cjs-interop.html): 이론, 참조 섹션 범위를 넘어서는 상세 설명이 필요한 복잡한 주제

## 모듈 - 이론

> **원문:** https://www.typescriptlang.org/docs/handbook/modules/theory.html

### JavaScript에서의 스크립트와 모듈

- JavaScript 초기(언어가 브라우저에서만 실행되던 시절)에는 모듈이 없었지만, HTML의 여러 `script` 태그로 웹 페이지의 JavaScript를 여러 파일로 분할 가능

```html
<html>
  <head>
    <script src="a.js"></script>
    <script src="b.js"></script>
  </head>
  <body></body>
</html>
```

이 방식에서는 같은 페이지에 로드한 모든 스크립트가 전역 스코프를 공유한다. 페이지가 커질수록 다른 스크립트의 변수나 함수를 덮어쓰지 않도록 관리하기 어려워진다. 모듈 시스템은 각 파일에 자체 스코프를 주면서도 필요한 코드를 다른 파일에서 사용할 수 있게 한다. 여기서 모듈이라는 말은 전역 스코프에서 실행되는 일반 스크립트 파일과 구분하는 데 쓰인다.

> [많은 모듈 시스템](https://github.com/myshov/history-of-javascript/tree/master/4_evolution_of_js_modularity)이 있으며, TypeScript는 [여러 가지를 출력하도록 지원](https://www.typescriptlang.org/tsconfig/#module)하지만, 이 문서는 오늘날 가장 중요한 두 시스템인 ECMAScript 모듈(ESM)과 CommonJS(CJS)에 초점을 맞춥니다.

>

> ECMAScript 모듈(ESM)은 언어에 내장된 모듈 시스템으로, 최신 브라우저와 v12 이후의 Node.js에서 지원됩니다. 전용 `import` 및 `export` 구문을 사용합니다:

>

> ```js
> // a.js
> export default "Hello from a.js";
> ```

>

> ```js
> // b.js
> import a from "./a.js";
> console.log(a); // 'Hello from a.js'
> ```

>

> CommonJS(CJS)는 ESM이 언어 사양의 일부가 되기 전에 원래 Node.js에 제공된 모듈 시스템입니다. ESM과 함께 Node.js에서 여전히 지원됩니다. `exports`와 `require`라는 일반 JavaScript 객체와 함수를 사용합니다:

>

> ```js
> // a.js
> exports.message = "Hello from a.js";
> ```

>

> ```js
> // b.js
> const a = require("./a");
> console.log(a.message); // 'Hello from a.js'
> ```

- TypeScript는 파일이 CommonJS 또는 ECMAScript 모듈임을 감지하면 해당 파일에 자체 스코프가 있다고 가정하며, 그다음부터 컴파일러가 할 일은 좀 더 복잡해짐

<a id="모듈에-관한-typescript의-역할"></a>

### 모듈에 관한 TypeScript의 역할

- TypeScript 컴파일러의 주요 목표 = 컴파일 시간에 특정 종류의 런타임 오류를 잡아 방지
- 모듈 관련 여부와 무관하게, 컴파일러는 코드의 의도된 런타임 환경(예: 어떤 전역 변수가 사용 가능한지)을 알아야 함
- 모듈이 관련되면 컴파일러가 추가로 답해야 할 질문이 생김. 입력 코드 예시:

```ts
import sayHello from "greetings";
sayHello("world");
```

- 이 파일을 검사하려면 컴파일러가 `sayHello`의 타입(문자열 인자 하나를 받는 함수인가?)을 알아야 하며, 그러려면 다음 질문에 답해야 함
  - 1\. 모듈 시스템이 이 TypeScript 파일을 직접 로드하는가, 아니면 이 파일로부터 생성되는 JavaScript 파일을 로드하는가?
  - 2\. 로드할 파일 이름, 디스크 위치를 고려할 때 모듈 시스템은 어떤 종류의 모듈을 기대하는가?
  - 3\. 출력 JavaScript가 생성된다면, 이 파일의 모듈 구문은 출력 코드에서 어떻게 변환되는가?
  - 4\. 모듈 시스템이 `"greetings"`로 지정된 모듈을 어디서 찾는가? 조회는 성공하는가?
  - 5\. 해당 조회로 해결된 파일은 어떤 종류의 모듈인가?
  - 6\. 모듈 시스템이 (2)의 모듈 종류가 (3)의 구문으로 (5)의 모듈 종류를 참조하도록 허용하는가?
  - 7\. `"greetings"` 모듈이 분석되면, 그 모듈의 어떤 부분이 `sayHello`에 바인딩되는가?

이 질문의 답은 모두 호스트의 특성에 따라 달라진다. 호스트는 출력 JavaScript나 원시 TypeScript를 읽어 모듈 로딩을 제어하는 시스템으로, 보통 Node.js 같은 런타임이나 Webpack 같은 번들러가 해당한다.

- ECMAScript 사양은 ESM import, export의 연결 방식은 정의하지만, (4)의 모듈 해결이 어떻게 일어나는지는 지정하지 않고 CommonJS 같은 다른 모듈 시스템도 다루지 않음 → 런타임, 번들러(특히 ESM, CJS를 모두 지원하려는 것들)는 자체 규칙을 설계할 자유가 큼
  - 따라서 TypeScript가 위 질문에 답하는 방식은 코드가 실행될 환경에 따라 크게 달라짐 → 단일 정답이 없으므로 구성 옵션으로 규칙을 알려줘야 함
- TypeScript는 이 질문들을 거의 항상 입력 TypeScript/JavaScript 파일이 아니라 출력 JavaScript 파일 관점에서 다룸
  - 오늘날 일부 런타임, 번들러는 TypeScript 파일을 직접 로드하며, 이 경우 입력 파일과 출력 파일을 따로 생각하는 것은 무의미
  - 이 문서 대부분은 TypeScript를 JavaScript로 컴파일한 뒤 런타임 모듈 시스템이 로드하는 경우를 다룸 → 컴파일러 옵션과 동작을 이해하려면 이 경우를 알아야 하며, 이를 먼저 이해하면 esbuild, Bun 등 [TypeScript 우선 런타임, 번들러](#번들러-typescript-런타임-및-nodejs-로더를-위한-모듈-해결)를 다룰 때도 단순화하기 쉬움

### 호스트는 누구인가?

- 호스트 = "출력 코드를 소비해 모듈 로딩 동작을 지시하는 시스템" → TypeScript 외부에 있으며, TypeScript의 모듈 분석이 모델링하려는 대상
  - 출력 코드(`tsc`나 타사 트랜스파일러 생성)를 Node.js 같은 런타임에서 직접 실행하면 그 런타임이 호스트
  - 런타임이 TypeScript 파일을 직접 소비해 "출력 코드"가 없어도 그 런타임이 여전히 호스트
  - 번들러가 TypeScript 입력, 출력을 소비해 번들을 생성하면 번들러가 호스트
    - 번들러가 원래 import/require를 보고 참조 파일을 찾아, import/require가 지워지거나 알아볼 수 없게 변환된 새 파일/파일 세트를 만들기 때문
    - 번들 자체가 모듈로 구성돼 이를 실행하는 런타임이 그 번들의 호스트가 될 수 있지만, TypeScript는 번들러 이후에 일어나는 일을 알지 못함
  - TypeScript 출력에 다른 트랜스파일러, 옵티마이저, 포매터를 실행하더라도, import/export를 그대로 두는 한 그 도구는 TypeScript가 신경 쓰는 호스트가 아님
  - 웹 브라우저에서 모듈을 로드할 때는 TypeScript가 모델링해야 하는 동작이 웹 서버와 브라우저에서 실행되는 모듈 시스템으로 나뉨: 브라우저의 JS 엔진(또는 RequireJS 같은 프레임워크)은 허용할 모듈 형식을 제어하고, 웹 서버는 요청을 받았을 때 어떤 파일을 보낼지 결정
  - TypeScript 컴파일러 자체는 호스트가 아님 → 다른 호스트를 모델링하는 것 외에는 모듈 관련 동작을 직접 제공하지 않기 때문

### 모듈 출력 형식

- 모든 프로젝트는 호스트가 어떤 종류의 모듈을 기대하는지부터 확인해야 하며, TypeScript는 이에 맞춰 각 파일의 출력 형식을 설정
  - 호스트가 한 종류만 지원하는 경우도 있음(예: 브라우저의 ESM, Node.js v11 이하의 CJS)
  - Node.js v12 이상은 CJS, ES 모듈을 모두 허용 → 파일 확장자와 `package.json`으로 각 파일의 형식을 결정, 내용이 예상과 다르면 오류
- `module` 컴파일러 옵션이 이 정보를 컴파일러에 전달
  - 주 목적: 컴파일 중 생성되는 JavaScript의 모듈 형식 제어
  - 추가 역할: 각 파일의 모듈 종류 감지 방법, 서로 다른 모듈 종류 간 import 가능 여부, `import.meta`, 최상위 `await` 같은 기능의 사용 가능 여부를 컴파일러에 알림
  - 컴파일러가 import 타입 검사와 IntelliSense를 제공하려면 모듈 시스템을 정확히 이해해야 하므로, `noEmit`을 쓰는 프로젝트라도 올바른 `module` 설정을 선택하는 것이 중요
  - 프로젝트에 맞는 `module` 설정 선택 지침은 [_컴파일러 옵션 선택_](https://www.typescriptlang.org/docs/handbook/modules/guides/choosing-compiler-options.html) 참고

- 사용 가능한 `module` 설정:

- [`node16`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-node18-node20-nodenext): 고유한 상호 운용성 및 감지 규칙에 따라 ES 모듈과 CJS 모듈을 나란히 지원하는 Node.js v16+ 모듈 시스템 반영
- [`node18`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-node18-node20-nodenext): import 속성 지원을 추가한 Node.js v18+ 모듈 시스템 반영
- [`nodenext`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-node18-node20-nodenext): Node.js 모듈 시스템 발전을 따라가는 이동 목표
  - TypeScript 5.8 기준 ECMAScript 모듈의 `require` 지원
- [`es2015`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#es2015-es2020-es2022-esnext): `import`, `export`를 처음 도입한 ES2015 언어 사양 반영
- [`es2020`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#es2015-es2020-es2022-esnext): `es2015` + `import.meta`, `export * as ns from "mod"` 지원 추가
- [`es2022`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#es2015-es2020-es2022-esnext): `es2020` + 최상위 `await` 지원 추가
- [`esnext`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#es2015-es2020-es2022-esnext): 현재는 `es2022`와 동일
  - 향후 ECMAScript 사양의 모듈 관련 Stage 3+ 제안을 반영할 이동 목표
- [`commonjs`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#commonjs), [`system`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#system), [`amd`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#amd), [`umd`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#umd): 각 모듈 시스템으로 모든 것을 출력하며 해당 시스템으로 성공적으로 가져올 수 있다고 가정
  - 새 프로젝트에는 더 이상 권장되지 않음

> Node.js의 모듈 형식 감지와 상호 운용성 규칙 때문에, Node.js에서 실행되는 프로젝트에 `module`을 `esnext`나 `commonjs`로 지정하는 것은(`tsc`가 출력하는 각 파일이 실제로 ESM이나 CJS이더라도) 부정확함. Node.js에서 실행할 프로젝트의 유일한 올바른 `module` 설정은 `node16`, `node18`, `node20`, `nodenext`. 전체 ESM Node.js 프로젝트라면 출력 JavaScript가 `esnext`와 `nodenext` 컴파일 사이에 같아 보일 수 있지만 타입 검사는 다를 수 있음. 자세한 내용은 [`nodenext` 참조 섹션](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-node18-node20-nodenext) 참고

<a id="모듈-형식-감지"></a>

#### 모듈 형식 감지

- Node.js는 ES 모듈, CJS 모듈을 모두 이해하지만, 각 파일의 형식은 파일 확장자와 (해당 디렉토리 및 상위 디렉토리에서 검색한) 가장 가까운 `package.json`의 `type` 필드로 결정됨
  - `.mjs`, `.cjs` 파일 = 항상 각각 ES 모듈, CJS 모듈
  - `.js` 파일: 가장 가까운 `package.json`에 `type: "module"`이면 ES 모듈, 아니면(파일 없음, 필드 없음, 다른 값) CJS 모듈
- ES 모듈로 결정된 파일 → Node.js가 평가 중 CommonJS `module`, `require` 객체를 스코프에 주입하지 않아, 이를 사용하면 충돌
- CJS 모듈로 결정된 파일 → `import`, `export` 선언이 구문 오류로 충돌
- `module` 컴파일러 옵션이 `node16`, `node18`, `nodenext`면, TypeScript는 프로젝트의 입력 파일에 동일 알고리즘을 적용해 각 출력 파일의 모듈 종류를 결정
- `--module nodenext` 예제 프로젝트의 모듈 형식 감지

- `/package.json`: 내용 `{}`
- `/main.mts` → 출력 `/main.mjs`
  - 모듈 종류: ESM
  - 이유: 파일 확장자
- `/utils.cts` → 출력 `/utils.cjs`
  - 모듈 종류: CJS
  - 이유: 파일 확장자
- `/example.ts` → 출력 `/example.js`
  - 모듈 종류: CJS
  - 이유: `package.json`에 `"type": "module"` 없음
- `/node_modules/pkg/package.json`: 내용 `{ "type": "module" }`
- `/node_modules/pkg/index.d.ts`
  - 모듈 종류: ESM
  - 이유: `package.json`의 `"type": "module"`
- `/node_modules/pkg/index.d.cts`
  - 모듈 종류: CJS
  - 이유: 파일 확장자

#### 입력 모듈 구문

- 입력 소스 파일의 모듈 구문과 출력 JS 파일의 모듈 구문은 어느 정도 분리되어 있음
- 예: ESM import가 있는 다음 파일은

```ts
import { sayHello } from "greetings";
sayHello("world");
```

- `module` 컴파일러 옵션에 따라 ESM 형식 그대로 출력될 수도, 아래처럼 CommonJS로 출력될 수도 있음

```ts
Object.defineProperty(exports, "__esModule", { value: true });
const greetings_1 = require("greetings");
(0, greetings_1.sayHello)("world");
```

- 즉 입력 파일 내용만으로는 ES 모듈인지 CJS 모듈인지 알 수 없음

#### ESM과 CJS 상호 운용성

- 상호 운용성 규칙이 정해야 하는 것
  - ES 모듈이 CommonJS 모듈을 `import`할 수 있는지, 그렇다면 기본 import가 `exports`에 연결되는지 `exports.default`에 연결되는지
  - CommonJS 모듈이 ES 모듈을 `require`할 수 있는지
- CommonJS는 ECMAScript 사양의 일부가 아니므로, ESM이 2015년 표준화된 이래 런타임, 번들러, 트랜스파일러가 각자 규칙을 만들어옴 → 표준 상호 운용성 규칙이 존재하지 않음
- 오늘날 대부분의 런타임, 번들러는 세 범주 중 하나
  - 1\. ESM 전용: 브라우저 엔진 등 일부 런타임은 언어에 속한 ECMAScript 모듈만 지원
  - 2\. 번들러 스타일: 주요 JS 엔진이 ES 모듈을 실행할 수 없던 때에도 Babel이 CommonJS로 트랜스파일해 주어 ES 모듈을 작성할 수 있었음 → 이렇게 ESM에서 트랜스파일한 CJS와 직접 작성한 CJS가 상호작용하는 방식이 번들러, 트랜스파일러의 사실상 표준 상호 운용성 규칙이 됨
  - 3\. Node.js: Node.js v20.19.0까지 CommonJS는 ES 모듈을 동기적으로(`require`) 로드 불가 → 동적 `import()`로만 비동기 로드 가능
    - ES 모듈은 CJS 모듈을 기본 import로 가져올 수 있으며 항상 `exports`에 바인딩됨 → 따라서 `__esModule`이 있는 Babel 스타일 CJS 출력의 기본 import는 Node.js와 일부 번들러에서 동작이 다름
- TypeScript가 import(특히 `default`)에 올바른 타입을 부여하고 런타임에 충돌할 import에 오류를 표시하려면, 이 중 어떤 규칙을 가정할지 알아야 함
  - `module`이 `node16`, `node18`, `nodenext`면 Node.js의 버전별 규칙 적용
  - 다른 모든 `module` 설정은 [`esModuleInterop`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#esModuleInterop) 옵션과 결합해 번들러 스타일 상호 운용으로 처리

<a id="모듈-지정자는-기본적으로-변환되지-않음"></a>

#### 모듈 지정자는 기본적으로 변환되지 않음

- `module` 컴파일러 옵션은 입력 파일의 import, export를 다른 출력 모듈 형식으로 변환할 수 있지만, 모듈 지정자(`import`하거나 `require`에 넘기는 문자열) 자체는 작성된 그대로 출력됨
- 예: 다음 입력은

```ts
import { add } from "./math.mjs";
add(1, 2);
```

- 다음 중 하나로 출력될 수 있음

```ts
import { add } from "./math.mjs";
add(1, 2);
```

- 또는:

```ts
const math_1 = require("./math.mjs");
math_1.add(1, 2);
```

- 출력은 `module` 옵션에 따라 다르지만 모듈 지정자는 어느 쪽이든 `"./math.mjs"`로 유지됨
- 따라서 모듈 지정자는 코드의 대상 런타임, 번들러에서 작동하도록 작성해야 하며, TypeScript는 출력 파일을 기준으로 쓴 이 지정자를 이해하는 역할을 함
- 모듈 지정자가 참조하는 파일을 찾는 과정 = 모듈 해결

### 모듈 해결

- [첫 번째 예제](#모듈에-관한-typescript의-역할)의 코드

```ts
import sayHello from "greetings";
sayHello("world");
```

- 호스트의 모듈 시스템과 TypeScript `module` 옵션이 이 코드에 미칠 수 있는 영향
  - 입력 구문은 ESM처럼 보이지만 출력 형식은 `module` 옵션, 파일 확장자, `package.json` `"type"` 필드에 따라 달라짐
  - `sayHello`가 어디에 바인딩되는지, 심지어 import 허용 여부까지 이 파일과 대상 파일의 모듈 종류에 따라 달라질 수 있음
- 대상 파일을 어떻게 찾는지는 모듈 해결이 결정함

<a id="모듈-해결은-호스트가-정의함"></a>

#### 모듈 해결은 호스트가 정의함

- ECMAScript 사양은 `import`, `export` 문의 파싱, 해석 방법은 정의하지만 모듈 해결은 호스트에 맡김
- 예: 새 JavaScript 런타임을 만든다면 다음과 같은 모듈 해결 체계도 만들 수 있음

```ts
import monkey from "🐒"; // './eats/bananas.js'를 찾음
import cow from "🐄";    // './eats/grass.js'를 찾음
import lion from "🦁";   // './eats/you.js'를 찾음
```

- 이렇게 하고도 "표준 호환 ESM"을 구현했다고 주장할 수 있지만, TypeScript는 이 런타임의 모듈 해결 알고리즘을 미리 알고 있지 않는 한 `monkey`, `cow`, `lion`에 어떤 타입을 줘야 할지 알 수 없음
- `module`이 호스트의 예상 모듈 형식을 컴파일러에 알리듯, `moduleResolution`은 호스트가 모듈 지정자를 파일로 해결하는 알고리즘을 (몇 가지 사용자 정의 옵션과 함께) 지정
  - 이는 TypeScript가 emit 중 import 지정자를 수정하지 않는 이유이기도 함: import 지정자와 디스크 파일 사이 관계는 호스트가 정의하며 TypeScript는 호스트가 아님

- 사용 가능한 `moduleResolution` 옵션:

- [`classic`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#classic): TypeScript의 가장 오래된 모듈 해결 모드
  - `module`이 `commonjs`, `node16`, `nodenext` 외의 값일 때 기본값(불행히도) → 다양한 [RequireJS](https://requirejs.org/docs/api.html#packages) 구성을 최대한 해결하기 위해 만들어진 것으로 보임
  - 새 프로젝트(또는 RequireJS, AMD 모듈 로더를 안 쓰는 오래된 프로젝트)에는 사용 금지, TypeScript 6.0에서 폐지 예정
- [`node10`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node10-formerly-known-as-node): 이전 이름 `node`. `module`이 `commonjs`일 때의 기본값(불행히도). v12 이전 Node.js의 동작을 꽤 잘 반영하며, 대부분의 번들러가 모듈을 해결하는 방식과도 어느 정도 비슷함
  - `node_modules` 패키지 조회, 디렉토리 `index.js` 로드, 상대 지정자의 `.js` 확장자 생략을 지원 → 다만 Node.js v12가 ES 모듈에 다른 해결 규칙을 도입했으므로 최신 Node.js의 동작과는 크게 다름
  - 새 프로젝트에 사용 금지
- [`node16`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-nodenext-1): `--module node16`, `node18`의 대응이자 해당 설정의 기본값
  - Node.js v12+는 ESM, CJS를 모두 지원하며 각각 별도 해결 알고리즘 사용
  - import 문, 동적 `import()`의 모듈 지정자는 확장자, `/index.js` 접미사 생략 불가, `require` 호출의 지정자는 생략 가능 → 이 모드는 [모듈 형식 감지 규칙](#모듈-형식-감지)이 결정하는 위치에서 이 제한을 이해, 적용
- [`nodenext`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-nodenext-1): 현재 `node16`과 동일
  - `--module nodenext`의 대응이자 기본값
  - Node.js의 새 모듈 해결 기능이 추가될 때마다 이를 반영하는 미래 지향 모드
- [`bundler`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#bundler): Node.js v12가 도입한 새 모듈 해결 기능(`package.json`의 `"exports"`, `"imports"`)을 많은 번들러가 채택했지만, ESM import에 대한 더 엄격한 규칙은 채택하지 않음 → 이 모드는 번들러 대상 코드의 기본 알고리즘 제공
  - 기본적으로 `"exports"`, `"imports"`를 지원하되 무시하도록 구성 가능
  - `module`을 `esnext`로 설정해야 함

<a id="typescript는-호스트의-모듈-해결을-모방하지만-타입과-함께"></a>

#### TypeScript는 호스트의 모듈 해결을 모방하지만, 타입과 함께

모듈 해결의 목적은 두 가지다. 런타임에서 import가 작동하는지 확인하고, 가져온 이름에 타입을 부여하는 것이다. 입력 파일을 찾는 데만 집중하면 첫 번째 목적을 놓치기 쉽다. TypeScript가 확인하려는 것은 [입력 파일과 동일한 모듈 지정자](#모듈-지정자는-기본적으로-변환되지-않음)를 가진 출력 파일의 import와 `require`가 호스트에서 작동하는지 여부다.

#### 선언 파일의 역할

- 앞의 설명은 모듈 해결이 입력 파일과 출력 파일 사이를 "재매핑"하는 경우
- 라이브러리는 TypeScript로 작성됐더라도 소스 코드를 게시하지 않았을 수 있음
  - JavaScript 파일을 TypeScript 파일로 매핑할 수 없으면 import의 런타임 동작은 확인할 수 있지만, 두 번째 목적인 타입 부여는 할 수 없음
- 이때 필요한 것이 선언 파일(`.d.ts`, `.d.mts` 등)
  - 입력 파일에서 `tsc --declaration`을 실행하면 출력 JavaScript 파일 하나와 출력 선언 파일 하나가 만들어짐
- 이 관계 때문에 컴파일러는 선언 파일을 볼 때마다, 그 타입 정보로 완벽히 설명되는 JavaScript 파일이 있다고 가정
  - 모든 모듈 해결 모드에서 컴파일러는 성능을 위해 항상 TypeScript, 선언 파일을 먼저 찾고, 찾으면 JavaScript 파일을 더 찾지 않음
  - TypeScript 입력 파일을 찾으면 컴파일 후 JavaScript 파일이 생길 것이고, 선언 파일을 찾으면 (누군가) 이미 컴파일해 선언 파일과 동시에 JavaScript 파일을 만들었다고 볼 수 있기 때문
- 선언 파일은 JavaScript 파일의 존재뿐 아니라 그 이름, 확장자도 알려줌

- `.d.ts`: JavaScript `.js` / TypeScript `.ts`
- `.d.ts`: JavaScript `.js` / TypeScript `.tsx`
- `.d.mts`: JavaScript `.mjs` / TypeScript `.mts`
- `.d.cts`: JavaScript `.cjs` / TypeScript `.cts`
- `.d.*.ts`: JavaScript `.*`

- 마지막 행은 `allowArbitraryExtensions` 컴파일러 옵션으로 비-JS 파일에 타입을 지정해 모듈 시스템이 비-JS 파일을 JavaScript 객체로 가져오는 경우를 표현
  - 예: `styles.css`는 `styles.d.css.ts` 선언 파일로 표현 가능

<a id="번들러-typescript-런타임-및-nodejs-로더를-위한-모듈-해결"></a>

#### 번들러, TypeScript 런타임 및 Node.js 로더를 위한 모듈 해결

- 상대 모듈 지정자에 파일 확장자를 쓸 때 TypeScript는 보통 [_출력_ 파일 확장자 사용을 요구](#typescript는-호스트의-모듈-해결을-모방하지만-타입과-함께)

```ts
// 파일: src/math.ts
export function add(a: number, b: number) {
  return a + b;
}

// 파일: src/main.ts
import { add } from "./math.ts";
// 오류: './math.ts'처럼 '.ts'로 끝나는 import 경로는 'allowImportingTsExtensions'가 활성화된 경우에만 사용할 수 있습니다.
```

- TypeScript가 확장자를 `.js`로 [다시 쓰지 않으므로](#모듈-지정자는-기본적으로-변환되지-않음) 이 제한이 적용됨 → 출력 JS 파일에 `"./math.ts"`가 남으면 그 import는 런타임에 다른 JS 파일로 해결되지 않음
  - TypeScript는 안전하지 않은 출력 JS를 만들지 않으려 함
- 하지만 출력 JS 파일이 없는 경우도 있음
  - 번들러가 메모리에서 TypeScript 파일을 트랜스파일하고, 작성한 모든 import를 소비한 뒤 지워 번들을 생성하는 경우
  - Deno, Bun 같은 TypeScript 런타임에서 코드를 직접 실행하는 경우
  - `ts-node`, `tsx` 등 Node용 트랜스파일링 로더를 쓰는 경우
- 이럴 때는 `noEmit`(또는 `emitDeclarationOnly`)과 `allowImportingTsExtensions`를 켜서 안전하지 않은 JS 출력을 끄고 `.ts` 확장자 import 오류를 표시하지 않게 할 수 있음
- `allowImportingTsExtensions` 여부와 무관하게, 모듈 해결 호스트에 맞는 `moduleResolution` 설정 선택은 여전히 중요
  - 번들러, Bun 런타임 = `bundler`. 이 해결기들은 Node.js에서 영감을 받았지만 Node.js가 import에 적용하는 [확장자 검색 비활성화](#확장자-없는-상대-경로) 같은 엄격한 ESM 해결 알고리즘은 채택하지 않음
  - `bundler` 설정은 `node16`-`nodenext`처럼 `package.json` `"exports"`를 지원하면서도 항상 확장자 없는 import를 허용

#### 라이브러리를 위한 모듈 해결

- 앱을 컴파일할 때는 모듈 해결 [호스트](#모듈-해결은-호스트가-정의함)가 누구인지에 따라 `moduleResolution`을 고름
- 라이브러리를 컴파일할 때는 출력 코드가 어디서 실행될지 모르므로, 가능한 한 많은 곳에서 실행되게 해야 함
  - `"module": "node18"`(암시적으로 [`"moduleResolution": "node16"`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#node16-nodenext-1))을 쓰면 Node.js `import` 해결의 더 엄격한 규칙을 강제하므로 출력 JavaScript의 모듈 지정자 호환성이 최대화됨
  - 라이브러리를 `"moduleResolution": "bundler"`(또는 더 나쁜 `"node10"`)로 컴파일하는 경우의 예

```ts
export * from "./utils";
```

- `./utils.ts`(또는 `./utils/index.ts`)가 존재한다고 가정하면 번들러는 이 코드를 문제없이 처리하므로 `"moduleResolution": "bundler"`도 오류를 표시하지 않음
  - `"module": "esnext"`로 컴파일하면 출력 JavaScript는 입력과 정확히 같음 → 이 JavaScript를 npm에 게시하면 번들러 사용 프로젝트에서는 쓸 수 있지만 Node.js에서 실행하면 오류 발생

```
Error [ERR_MODULE_NOT_FOUND]: Cannot find module '.../node_modules/dependency/utils' imported from .../node_modules/dependency/index.js
Did you mean to import ./utils.js?
```

- 반면 다음과 같이 작성하면 Node.js와 번들러 모두에서 작동하는 출력이 만들어짐

```ts
export * from "./utils.js";
```

- `"moduleResolution": "bundler"`는 전염성이 있어 번들러에서만 작동하는 코드를 만들 수 있음
  - 반면 `"moduleResolution": "nodenext"`는 출력이 Node.js에서 작동하는지 확인하며, Node.js에서 작동하는 모듈 코드는 대부분 다른 런타임, 번들러에서도 작동함
- 이 지침은 라이브러리가 `tsc`의 출력을 그대로 제공하는 경우에만 적용됨
  - 제공 전에 번들링한다면 `"moduleResolution": "bundler"`도 허용될 수 있음 → 이때 최종 빌드의 안전성, 호환성 보장은 모듈 형식, 지정자를 바꾸는 빌드 도구의 책임이며, `tsc`는 런타임에 어떤 모듈 코드가 존재할지 알 수 없어 이를 보장할 수 없음

## 모듈 - 참조

> **원문:** https://www.typescriptlang.org/docs/handbook/modules/reference.html

### 모듈 구문

- TypeScript 컴파일러는 TypeScript, JavaScript 파일에서 표준 [ECMAScript 모듈 구문](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Modules)을, JavaScript 파일에서 여러 형태의 [CommonJS 구문](https://www.typescriptlang.org/docs/handbook/type-checking-javascript-files.html#commonjs-modules-are-supported)을 인식
- TypeScript 파일, JSDoc 주석에서 쓸 수 있는 TypeScript 전용 구문 확장도 있음

#### TypeScript 전용 선언의 가져오기 및 내보내기

- 타입 별칭, 인터페이스, 열거형, 네임스페이스도 표준 JavaScript 선언처럼 `export` 수정자로 모듈에서 내보낼 수 있음

```ts
// 표준 JavaScript 구문...
export function f() {}
// ...타입 선언으로 확장됨
export type SomeType = /* ... */;
export interface SomeInterface { /* ... */ }
```

- 명명된 내보내기에 표준 JavaScript 선언과 함께 적을 수도 있음

```ts
export { f, SomeType, SomeInterface };
```

- 내보낸 타입(및 기타 TypeScript 전용 선언)은 표준 ECMAScript import로 가져올 수 있음

```ts
import { f, SomeType, SomeInterface } from "./module.js";
```

- 네임스페이스 import, export를 쓰면 타입 위치에서 네임스페이스를 통해 내보낸 타입에 접근 가능

```ts
import * as mod from "./module.js";
mod.f();
mod.SomeType; // 'SomeType' 속성이 'typeof import("./module.js")' 타입에 존재하지 않습니다
let x: mod.SomeType; // Ok
```

#### 타입 전용 가져오기 및 내보내기

- JavaScript로 emit할 때 TypeScript는 기본적으로 타입 위치에서만 쓰이는 import와 타입만 참조하는 export를 자동으로 생략
- 타입 전용 가져오기, 내보내기를 쓰면 이 동작을 강제하고 생략할 대상을 명시할 수 있음: `import type`으로 쓴 import 선언, `export type { ... }`으로 쓴 export 선언, `type` 키워드를 앞에 붙인 import/export 지정자는 출력 JavaScript에서 반드시 생략됨

```ts
// 파일: main.ts
import { f, type SomeInterface } from "./module.js";
import type { SomeType } from "./module.js";

class C implements SomeInterface {
  constructor(p: SomeType) {
    f();
  }
}

export type { C };

// 파일: main.js
import { f } from "./module.js";

class C {
  constructor(p) {
    f();
  }
}
```

- 값도 `import type`으로 가져올 수 있지만 출력 JavaScript에 존재하지 않으므로 비출력 위치에서만 사용 가능

```ts
import type { f } from "./module.js";
f(); // 'import type'으로 가져왔기 때문에 'f'를 값으로 사용할 수 없습니다
let otherFunction: typeof f = () => {}; // Ok
```

- 타입 전용 import 선언은 기본 import와 명명된 바인딩을 동시에 선언할 수 없음(`type`이 기본 import에 적용되는지 전체 선언에 적용되는지 모호해지므로) → 대신 import 선언을 둘로 분할하거나 `default`를 명명된 바인딩으로 사용

```ts
import type fs, { BigIntOptions } from "fs";
// 오류: 타입 전용 import는 기본 import 또는 명명된 바인딩을 지정할 수 있지만, 둘 다는 안 됩니다.

import type { default as fs, BigIntOptions } from "fs"; // Ok
```

#### `import()` 타입

- TypeScript는 import 선언 없이 모듈의 타입을 참조할 수 있도록 JavaScript의 동적 `import`와 유사한 타입 구문을 제공

```ts
// 내보낸 타입에 접근:
type WriteFileOptions = import("fs").WriteFileOptions;
// 내보낸 값의 타입에 접근:
type WriteFileFunction = typeof import("fs").writeFile;
```

- 타입을 다른 방식으로 가져올 수 없는 JavaScript 파일의 JSDoc 주석에서 특히 유용

```ts
/** @type {import("webpack").Configuration} */
module.exports = {
  // ...
}
```

#### `export =`와 `import = require()`

- CommonJS 모듈 내보내기 시 TypeScript 파일은 `module.exports = ...`와 `const mod = require("...")`에 직접 대응하는 구문을 사용 가능

```ts
// 파일: main.ts
import fs = require("fs");
export = fs.readFileSync("...");

// 파일: main.js
"use strict";
const fs = require("fs");
module.exports = fs.readFileSync("...");
```

- 대응하는 JavaScript 구문 대신 이 구문을 쓰는 이유: 변수 선언, 속성 할당은 TypeScript 타입을 참조할 수 없지만, 이 특별한 TypeScript 구문은 참조 가능

```ts
// 파일: a.ts
interface Options { /* ... */ }
module.exports = Options; // 오류: 'Options'는 타입만 참조하지만, 여기서 값으로 사용되고 있습니다.
export = Options; // Ok

// 파일: b.ts
const Options = require("./a");
const options: Options = { /* ... */ }; // 오류: 'Options'는 값을 참조하지만, 여기서 타입으로 사용되고 있습니다.

// 파일: c.ts
import Options = require("./a");
const options: Options = { /* ... */ }; // Ok
```

#### 앰비언트 모듈

- TypeScript는 런타임에 존재하지만 대응하는 파일이 없는 모듈을 스크립트(비모듈) 파일에서 선언하는 구문을 지원
- 이 앰비언트 모듈은 보통 Node.js의 `"fs"`, `"path"`처럼 런타임이 제공하는 모듈을 나타냄

```ts
declare module "path" {
  export function normalize(p: string): string;
  export function join(...paths: any[]): string;
  export var sep: string;
}
```

- 앰비언트 모듈이 TypeScript 프로그램에 로드되면 TypeScript는 다른 파일에서 선언된 모듈의 import를 인식

```ts
// 👇 앰비언트 모듈이 로드되었는지 확인 -
//    path.d.ts가 프로젝트 tsconfig.json에 어떻게든
//    포함되어 있다면 불필요할 수 있습니다.
/// <reference path="path.d.ts" />

import { normalize, join } from "path";
```

- 패턴 앰비언트 모듈은 이름에 `*` 와일드카드 하나를 포함해 import 경로의 0개 이상 문자와 일치 → 커스텀 로더가 제공하는 모듈 선언에 유용

```ts
declare module "*.html" {
  const content: string;
  export default content;
}
```

### `module` 컴파일러 옵션

- 이 섹션은 각 `module` 옵션 값의 상세를 다룸
  - 배경은 [_모듈 출력 형식_](https://www.typescriptlang.org/docs/handbook/modules/theory.html#the-module-output-format) 이론 섹션 참고
- `module` 옵션은 원래 출력 JavaScript 파일의 모듈 형식만 제어했음
  - 최근의 `node16`, `node18`, `nodenext` 값은 어떤 모듈 형식이 지원되는지, 각 파일의 형식이 어떻게 결정되는지, 다른 형식들이 어떻게 상호 운용되는지까지 포함해 Node.js 모듈 시스템 전반을 설명

#### `node16`, `node18`, `node20`, `nodenext`

- Node.js는 CommonJS, ECMAScript 모듈을 모두 지원 → 각 형식의 조건과 상호 운용 방식에 특정 규칙이 있음
- `node16`, `node18`, `nodenext`는 Node.js의 이중 형식 모듈 시스템 전체를 설명하며 CommonJS 또는 ESM 형식으로 파일을 출력
  - 반면 다른 모든 `module` 옵션은 런타임과 무관하게 모든 출력 파일을 단일 형식으로 강제하고, 출력이 런타임에 유효한지는 사용자가 확인해야 함

> 흔한 오해: `node16`-`nodenext`는 ES 모듈만 출력한다는 것 → 실제로는 ES 모듈을 _지원_하는 Node.js 버전을 설명할 뿐, ES 모듈을 _사용_하는 프로젝트만을 위한 것이 아님. ESM과 CommonJS 출력 모두 각 파일의 [감지된 모듈 형식](#모듈-형식-감지)에 따라 지원됨. Node.js의 이중 모듈 시스템 복잡성을 반영하는 유일한 `module` 옵션이므로, ES 모듈 사용 여부와 무관하게 Node.js v12 이상에서 실행할 모든 앱과 라이브러리에 대한 **유일한 올바른 `module` 옵션**

- 모듈 형식 감지

  - `.mts`/`.mjs`/`.d.mts` 파일 = 항상 ES 모듈
  - `.cts`/`.cjs`/`.d.cts` 파일 = 항상 CommonJS 모듈
  - `.ts`/`.tsx`/`.js`/`.jsx`/`.d.ts` 파일 = 가장 가까운 상위 package.json에 `"type": "module"`이 있으면 ES 모듈, 없으면 CommonJS 모듈

- 상호 운용성 규칙

  - ES 모듈이 CommonJS 모듈을 참조할 때:
    - CommonJS 모듈의 `module.exports`는 ES 모듈의 기본 import로 사용 가능
    - `module.exports`의 속성(`default` 제외)이 명명된 import로 쓰이는지는 상황에 따라 다름 → Node.js는 [정적 분석](https://github.com/nodejs/cjs-module-lexer)으로 이를 가능하게 하려 시도
      - TypeScript는 선언 파일에서 이 정적 분석의 성공 여부를 알 수 없어 낙관적으로 성공을 가정
  - CommonJS 모듈이 ES 모듈을 참조할 때:
    - `node16`, `node18`에서는 `require`가 ES 모듈을 참조 불가
    - `nodenext`에서는 Node.js v22.12.0 이상의 동작을 반영해 `require`로 ES 모듈 참조 가능
    - 동적 `import()` 호출은 항상 ES 모듈을 가져올 수 있음

#### `preserve`

- `--module preserve`(TypeScript 5.4에서 [추가](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-4.html#support-for-require-calls-in---moduleresolution-bundler-and---module-preserve))에서는 입력 파일의 ECMAScript import, export가 출력에서 그대로 보존되고, CommonJS 스타일 `import x = require("...")`, `export = ...`는 CommonJS `require`, `module.exports`로 출력됨
  - 즉 각 import, export 문의 형식이 전체 컴파일(또는 파일)에서 단일 형식으로 강제되지 않고 그대로 유지됨
- 같은 파일에서 import와 require를 섞어야 하는 경우는 드물지만, 이 모드는 최신 번들러 대부분과 Bun 런타임의 기능을 가장 잘 반영

- 예시

  ```ts
  // 파일: main.ts
  import x, { y, z } from "mod";
  import mod = require("mod");
  const dynamic = import("mod");

  export const e1 = 0;
  export default "default export";
  ```

  ```js
  // 파일: main.js
  import x, { y, z } from "mod";
  const mod = require("mod");
  const dynamic = import("mod");

  export const e1 = 0;
  export default "default export";
  ```

#### `es2015`, `es2020`, `es2022`, `esnext`

- 번들러, Bun, tsx용으로는 `esnext`와 `--moduleResolution bundler`를 함께 사용 권장
- Node.js에는 사용 금지 → Node.js용 ES 모듈 출력은 package.json `"type": "module"`과 함께 `node16`, `node18`, `nodenext` 사용
- 비선언 파일에서는 `import mod = require("mod")` 불허
- `es2020`은 `import.meta` 속성 지원 추가
- `es2022`는 최상위 `await` 지원 추가
- `esnext`는 ECMAScript 모듈의 Stage 3 제안 지원을 포함할 수 있는 이동 목표
- 출력 파일은 ES 모듈이지만 의존성은 어떤 형식이든 가능

#### `commonjs`

- 사용 비권장 → Node.js용 CommonJS 모듈 출력은 `node16`, `node18`, `nodenext` 사용
- 출력 파일은 CommonJS 모듈이지만 의존성은 어떤 형식이든 가능
- 동적 `import()`는 `require()` 호출의 Promise로 변환됨
- `esModuleInterop`은 기본, 네임스페이스 import의 출력 코드에 영향

### `moduleResolution` 컴파일러 옵션

- 이 섹션은 여러 `moduleResolution` 모드가 공유하는 기능, 프로세스를 설명한 뒤 각 모드의 세부를 정리
- 배경 정보는 [_모듈 해결_](https://www.typescriptlang.org/docs/handbook/modules/theory.html#module-resolution) 이론 섹션 참고
- `moduleResolution`은 TypeScript가 `import`/`export`/`require` 문의 모듈 지정자(문자열 리터럴)를 디스크 파일로 해결하는 방법을 제어 → 대상 런타임, 번들러가 쓰는 모듈 해결기와 일치하게 설정해야 함

#### 공통 기능 및 프로세스

- <a id="파일-확장자-대체"></a> 파일 확장자 대체

  - TypeScript는 내부적으로 항상 타입 정보를 제공할 파일을 찾으려 하면서도, 런타임, 번들러가 같은 경로로 JavaScript 구현 파일을 찾을 수 있게 함
  - 지정된 `moduleResolution` 알고리즘에 따라 런타임, 번들러가 JavaScript 파일을 조회하게 되는 모든 모듈 지정자에 대해, TypeScript는 먼저 이름이 같고 확장자가 유사한 TypeScript 구현 파일이나 타입 선언 파일을 찾음

  - 런타임 조회 `/mod.js` → TypeScript 조회 순서: `/mod.ts` → `/mod.tsx` → `/mod.d.ts` → `/mod.js` → `/mod.jsx`
  - 런타임 조회 `/mod.mjs` → TypeScript 조회 순서: `/mod.mts` → `/mod.d.mts` → `/mod.mjs`
  - 런타임 조회 `/mod.cjs` → TypeScript 조회 순서: `/mod.cts` → `/mod.d.cts` → `/mod.cjs`

- <a id="상대-파일-경로-해결"></a> 상대 파일 경로 해결

  - TypeScript의 모든 `moduleResolution` 알고리즘은 파일 확장자를 포함한 상대 경로로 모듈을 참조하는 것을 지원(위 [규칙에 따라](#파일-확장자-대체) 대체됨)

  ```ts
  // 파일: a.ts
  export {};

  // 파일: b.ts
  import {} from "./a.js"; // ✅ 모든 `moduleResolution`에서 작동
  ```

- <a id="확장자-없는-상대-경로"></a> 확장자 없는 상대 경로

  - 런타임, 번들러에 따라 상대 경로의 `.js` 확장자를 생략할 수 있음 → TypeScript는 `moduleResolution` 설정과 컨텍스트상 런타임, 번들러가 이를 지원하는 경우 이 동작을 지원

  ```ts
  // 파일: a.ts
  export {};

  // 파일: b.ts
  import {} from "./a";
  ```

- <a id="디렉토리-모듈-인덱스-파일-해결"></a> 디렉토리 모듈 (인덱스 파일 해결)

  - 경우에 따라 파일 대신 디렉토리를 모듈로 참조 가능 → 가장 흔한 경우는 런타임, 번들러가 디렉토리에서 `index.js`를 찾는 것
    - TypeScript도 이를 지원하는 설정, 컨텍스트에서 동일하게 지원

  ```ts
  // 파일: dir/index.ts
  export {};

  // 파일: b.ts
  import {} from "./dir";
  ```

- <a id="paths"></a> `paths`

  - `paths` 컴파일러 옵션으로 컴파일러가 베어 지정자를 해결하는 방식을 재정의할 수 있음
  - 원래는 AMD 모듈 로더용(ESM, 번들러가 보편화되기 전 브라우저에서 모듈을 실행하는 수단)으로 설계되었지만, TypeScript가 모델링하지 않는 해결 기능을 런타임, 번들러가 지원할 때 오늘날에도 여전히 사용됨

  - `paths`는 emit에 영향을 미치지 않음

    - `paths` 옵션은 TypeScript가 출력하는 코드의 import 경로를 변경하지 않음 → TypeScript에서는 작동하는 것처럼 보이지만 런타임에 충돌하는 경로 별칭을 만들기 매우 쉬움

- <a id="node_modules-패키지-조회"></a> `node_modules` 패키지 조회

  - Node.js는 상대, 절대 경로도 URL도 아닌 모듈 지정자를 `node_modules` 하위 디렉토리 패키지 참조로 취급
  - 번들러도 Node.js와 같은(때로는 동일한) 종속성 관리 시스템을 쓸 수 있도록 이 동작을 채택
  - `classic`을 제외한 TypeScript의 모든 `moduleResolution` 옵션은 `node_modules` 조회를 지원

- <a id="packagejson-exports"></a> package.json `"exports"`

  - `moduleResolution`이 `node16`, `nodenext`, `bundler`이고 `resolvePackageJsonExports`가 비활성화되지 않았다면, [베어 지정자 `node_modules` 패키지 조회](#node_modules-패키지-조회)로 찾은 패키지 디렉토리를 해결할 때 Node.js의 [package.json `"exports"` 사양](https://nodejs.org/api/packages.html#packages_package_entry_points)을 따름
  - `"exports"`를 통해 모듈 지정자를 파일 경로로 해결하는 구현은 Node.js를 정확히 따름
    - 다만 파일 경로가 해결된 후에도 TypeScript는 타입을 찾기 위해 여러 파일 확장자를 [시도](#파일-확장자-대체)

#### `node16`, `nodenext`

- 이 모드들은 Node.js v12 이상의 모듈 해결 동작을 반영
  - `node16`, `nodenext`는 현재 동일하지만, Node.js가 향후 모듈 시스템에 중요한 변경을 하면 `node16`은 고정되고 `nodenext`가 새 동작을 반영하도록 업데이트됨
- Node.js에서 ECMAScript import의 해결 알고리즘은 CommonJS `require` 알고리즘과 크게 다름
  - 각 모듈 지정자를 해결할 때는 먼저 구문과 가져오는 파일의 [모듈 형식](#모듈-형식-감지)을 보고 출력 JavaScript에서 `import`가 될지 `require`가 될지 결정

- 지원되는 기능

  - [`paths`](#paths): import 지원, require 지원
  - [`baseUrl`](https://www.typescriptlang.org/tsconfig/#baseUrl): import 지원, require 지원
  - [`node_modules` 패키지 조회](#node_modules-패키지-조회): import 지원, require 지원
  - [package.json `"exports"`](#packagejson-exports): import는 `types`, `node`, `import` 일치 지원, require는 `types`, `node`, `require` 일치 지원
  - [package.json `"imports"` 및 자기 이름 import](https://www.typescriptlang.org/docs/handbook/modules/reference.html#packagejson-imports-and-self-name-imports): import는 `types`, `node`, `import` 일치 지원, require는 `types`, `node`, `require` 일치 지원
#### `bundler`

- `--moduleResolution bundler`는 대부분의 JavaScript 번들러에 공통된 모듈 해결 동작을 모델링
- 즉 기존 Node.js CommonJS `require` 해결의 동작([`node_modules` 조회](#node_modules-패키지-조회), [디렉토리 모듈](#디렉토리-모듈-인덱스-파일-해결), [확장자 없는 경로](#확장자-없는-상대-경로))을 모두 지원하면서, [package.json `"exports"`](#packagejson-exports), [`"imports"`](https://www.typescriptlang.org/docs/handbook/modules/reference.html#packagejson-imports-and-self-name-imports) 같은 최신 Node.js 해결 기능도 지원

- 지원되는 기능

  - [`paths`](#paths): 지원
  - [`baseUrl`](https://www.typescriptlang.org/tsconfig/#baseUrl): 지원
  - [`node_modules` 패키지 조회](#node_modules-패키지-조회): 지원
  - [package.json `"exports"`](#packagejson-exports): 지원, 구문에 따라 `types`, `import`/`require` 일치
  - [package.json `"imports"` 및 자기 이름 import](https://www.typescriptlang.org/docs/handbook/modules/reference.html#packagejson-imports-and-self-name-imports): 지원, 구문에 따라 `types`, `import`/`require` 일치
#### `node10` (이전에 `node`로 알려짐)

- `--moduleResolution node`는 TypeScript 5.0에서 `node10`으로 개명(역호환을 위해 `node`는 별칭으로 유지)
- v12 이전 Node.js의 CommonJS 모듈 해결 알고리즘을 반영 → 사용 금지

#### `classic`

- `classic` 사용 금지

## 네임스페이스 (Namespaces)

> **원문:** https://www.typescriptlang.org/docs/handbook/namespaces.html

> **용어에 대한 참고:**

> TypeScript 1.5에서 용어가 변경된 점에 유의함.

> "내부 모듈"은 이제 "네임스페이스"입니다.

> "외부 모듈"은 이제 단순히 "모듈"로, [ECMAScript 2015](https://www.ecma-international.org/ecma-262/6.0/)의 용어에 맞춰졌습니다 (즉, `module X {`는 이제 선호되는 `namespace X {`와 동등합니다).

- 내부 모듈을 선언할 때 쓰던 `module` 키워드는 `namespace` 키워드로 대체해야 함 → 용어가 비슷해 새 사용자가 혼동하는 것을 방지

### 첫 번째 단계

- 이 페이지 전체 예제로 쓸 프로그램: 간단한 문자열 유효성 검사기 모음
  - 웹페이지 폼 입력 확인, 외부 데이터 파일 형식 확인 같은 용도로 작성할 만한 것

### 단일 파일의 유효성 검사기

```ts
interface StringValidator {
  isAcceptable(s: string): boolean;
}

let lettersRegexp = /^[A-Za-z]+$/;
let numberRegexp = /^[0-9]+$/;

class LettersOnlyValidator implements StringValidator {
  isAcceptable(s: string) {
    return lettersRegexp.test(s);
  }
}

class ZipCodeValidator implements StringValidator {
  isAcceptable(s: string) {
    return s.length === 5 && numberRegexp.test(s);
  }
}

// 시도할 몇 가지 샘플
let strings = ["Hello", "98052", "101"];

// 사용할 유효성 검사기
let validators: { [s: string]: StringValidator } = {};
validators["ZIP code"] = new ZipCodeValidator();
validators["Letters only"] = new LettersOnlyValidator();

// 각 문자열이 각 유효성 검사기를 통과했는지 표시
for (let s of strings) {
  for (let name in validators) {
    let isMatch = validators[name].isAcceptable(s);
    console.log(`'${s}' ${isMatch ? "matches" : "does not match"} '${name}'.`);
  }
}
```

### 네임스페이싱

유효성 검사기가 늘어나면 타입을 관리하고 이름 충돌을 막을 구조가 필요하다. 아래 예제는 전역에 흩어진 선언을 `Validation` 네임스페이스로 묶는다. 외부에서 사용할 인터페이스와 클래스에는 `export`를 붙이고, 구현에만 필요한 `lettersRegexp`와 `numberRegexp`는 내보내지 않는다. 파일 하단의 테스트 코드에서는 `Validation.LettersOnlyValidator`처럼 네임스페이스를 붙여 접근한다.

### 네임스페이스 유효성 검사기

```ts
namespace Validation {
  export interface StringValidator {
    isAcceptable(s: string): boolean;
  }

  const lettersRegexp = /^[A-Za-z]+$/;
  const numberRegexp = /^[0-9]+$/;

  export class LettersOnlyValidator implements StringValidator {
    isAcceptable(s: string) {
      return lettersRegexp.test(s);
    }
  }

  export class ZipCodeValidator implements StringValidator {
    isAcceptable(s: string) {
      return s.length === 5 && numberRegexp.test(s);
    }
  }
}

// 시도할 몇 가지 샘플
let strings = ["Hello", "98052", "101"];

// 사용할 유효성 검사기
let validators: { [s: string]: Validation.StringValidator } = {};
validators["ZIP code"] = new Validation.ZipCodeValidator();
validators["Letters only"] = new Validation.LettersOnlyValidator();

// 각 문자열이 각 유효성 검사기를 통과했는지 표시
for (let s of strings) {
  for (let name in validators) {
    console.log(
      `"${s}" - ${
        validators[name].isAcceptable(s) ? "matches" : "does not match"
      } ${name}`
    );
  }
}
```

### 여러 파일로 분할

- 애플리케이션이 커지면 코드를 여러 파일로 분할해 유지보수를 쉽게 할 수 있음

### 다중 파일 네임스페이스

아래에서는 `Validation`의 인터페이스와 두 검사기를 각각 다른 파일에 둔다. 같은 네임스페이스에 선언을 추가하므로 사용하는 쪽에서는 한곳에 정의된 것처럼 접근할 수 있다. 파일 사이의 의존성은 참조 태그로 컴파일러에 알리며, 테스트 코드의 나머지 부분은 그대로다.

- Validation.ts

  ```ts
  namespace Validation {
    export interface StringValidator {
      isAcceptable(s: string): boolean;
    }
  }
  ```

- LettersOnlyValidator.ts

  ```ts
  /// <reference path="Validation.ts" />
  namespace Validation {
    const lettersRegexp = /^[A-Za-z]+$/;
    export class LettersOnlyValidator implements StringValidator {
      isAcceptable(s: string) {
        return lettersRegexp.test(s);
      }
    }
  }
  ```

- ZipCodeValidator.ts

  ```ts
  /// <reference path="Validation.ts" />
  namespace Validation {
    const numberRegexp = /^[0-9]+$/;
    export class ZipCodeValidator implements StringValidator {
      isAcceptable(s: string) {
        return s.length === 5 && numberRegexp.test(s);
      }
    }
  }
  ```

- Test.ts

  ```ts
  /// <reference path="Validation.ts" />
  /// <reference path="LettersOnlyValidator.ts" />
  /// <reference path="ZipCodeValidator.ts" />

  // 시도할 몇 가지 샘플
  let strings = ["Hello", "98052", "101"];

  // 사용할 유효성 검사기
  let validators: { [s: string]: Validation.StringValidator } = {};
  validators["ZIP code"] = new Validation.ZipCodeValidator();
  validators["Letters only"] = new Validation.LettersOnlyValidator();

  // 각 문자열이 각 유효성 검사기를 통과했는지 표시
  for (let s of strings) {
    for (let name in validators) {
      console.log(
        `"${s}" - ${
          validators[name].isAcceptable(s) ? "matches" : "does not match"
        } ${name}`
      );
    }
  }
  ```

  - 파일이 여러 개이면 컴파일된 코드가 모두 로드되도록 해야 함 → 방법 두 가지
  - 방법 1: [`outFile`](https://www.typescriptlang.org/tsconfig#outFile) 옵션으로 모든 입력 파일을 이어 붙인 단일 JavaScript 출력 파일로 컴파일

  ```Shell
  tsc --outFile sample.js Test.ts
  ```

  - 컴파일러는 파일의 참조 태그를 기반으로 출력 파일을 자동 정렬
    - 각 파일을 개별 지정도 가능

  ```Shell
  tsc --outFile sample.js Validation.ts LettersOnlyValidator.ts ZipCodeValidator.ts Test.ts
  ```

  - 방법 2: 파일별 컴파일(기본값)로 입력 파일마다 JavaScript 파일을 하나씩 출력
    - 여러 JS 파일이 생성되면 웹페이지에서 `<script>` 태그를 사용해 적절한 순서로 각 파일을 로드해야 함
      - 예

- MyTestPage.html (발췌)

  ```html
  <script src="Validation.js" type="text/javascript" />
  <script src="LettersOnlyValidator.js" type="text/javascript" />
  <script src="ZipCodeValidator.js" type="text/javascript" />
  <script src="Test.js" type="text/javascript" />
  ```

### 별칭

- 네임스페이스 작업을 단순화하는 또 다른 방법: `import q = x.y.z`로 자주 쓰는 객체에 짧은 이름 부여
- 모듈 로드용 `import x = require("name")` 구문과는 다름 → 이 구문은 지정된 심볼의 별칭만 만듦
- 모듈 가져오기에서 생성된 객체를 포함해 모든 식별자에 이런 종류의 가져오기(보통 "별칭"이라 부름) 사용 가능

```ts
namespace Shapes {
  export namespace Polygons {
    export class Triangle {}
    export class Square {}
  }
}

import polygons = Shapes.Polygons;
let sq = new polygons.Square(); // 'new Shapes.Polygons.Square()'와 동일
```

- `require` 키워드는 쓰지 않음 → 대신 가져오는 심볼의 정규화된 이름에서 직접 할당
  - `var`와 유사하지만 가져온 심볼의 타입, 네임스페이스 의미에서도 작동
  - 값의 경우 `import`는 원본 심볼과 구별되는 참조라서, 별칭 `var`의 변경이 원본 변수에 반영되지 않음

### 다른 JavaScript 라이브러리와 작업하기

- TypeScript로 작성되지 않은 라이브러리의 형태를 설명하려면 라이브러리가 노출하는 API를 선언해야 함
- 대부분의 JavaScript 라이브러리는 최상위 객체 몇 개만 노출 → 네임스페이스가 이를 나타내는 좋은 방법
- 구현을 정의하지 않는 선언 = "앰비언트" → 보통 `.d.ts` 파일에 정의(C/C++의 `.h` 파일과 유사)

### 앰비언트 네임스페이스

- 인기 라이브러리 D3는 `d3`라는 전역 객체에 기능을 정의
- 이 라이브러리는 (모듈 로더 대신) `<script>` 태그로 로드되므로 선언에서 네임스페이스로 형태를 정의
- TypeScript 컴파일러가 이 형태를 보게 하려면 앰비언트 네임스페이스 선언 사용
  - 예

- D3.d.ts (단순화된 발췌)

  ```ts
  declare namespace D3 {
    export interface Selectors {
      select: {
        (selector: string): Selection;
        (element: EventTarget): Selection;
      };
    }

    export interface Event {
      x: number;
      y: number;
    }

    export interface Base extends Selectors {
      event: Event;
    }
  }

  declare var d3: D3.Base;
  ```

## 네임스페이스와 모듈 (Namespaces and Modules)

> **원문:** https://www.typescriptlang.org/docs/handbook/namespaces-and-modules.html

- ES 모듈 상세는 [모듈](https://www.typescriptlang.org/docs/handbook/modules.html) 문서, TypeScript 네임스페이스 상세는 [네임스페이스](https://www.typescriptlang.org/docs/handbook/namespaces.html) 문서 참고

- 참고: TypeScript의 매우 오래된 버전에서는 네임스페이스를 '내부 모듈'이라 불렀음(JavaScript 모듈 시스템보다 앞선 명칭)

### 모듈 사용하기

- 모듈은 코드와 선언을 모두 포함 가능
- 모듈 로더(CommonJs/Require.js 등)나 ES 모듈 지원 런타임에 대한 종속성을 가짐
- 코드 재사용과 번들링 도구 지원이 더 낫고, 격리가 더 강함
- Node.js 애플리케이션에서는 모듈이 기본값이며 현대 코드에서는 네임스페이스보다 모듈 권장
- ECMAScript 2015부터 모듈은 언어에 포함된 기능이므로 모든 호환 엔진이 지원해야 하며, 새 프로젝트에서 코드를 구성하는 방법으로 권장됨

### 네임스페이스 사용하기

- 네임스페이스는 코드를 구성하는 TypeScript 전용 방법
- 전역 네임스페이스에 있는 이름 붙은 JavaScript 객체일 뿐이라 구조가 매우 간단함
- 모듈과 달리 여러 파일에 걸칠 수 있고 [`outFile`](https://www.typescriptlang.org/tsconfig#outFile)로 연결 가능
- HTML `<script>` 태그로 모든 종속성을 포함하는 웹 애플리케이션 구조화에 좋은 방법일 수 있음
- 다만 모든 전역 네임스페이스 오염과 마찬가지로 대규모 애플리케이션에서는 컴포넌트 종속성 식별이 어려워질 수 있음

### 네임스페이스와 모듈의 함정

- 이 섹션은 네임스페이스, 모듈 사용 시 흔한 함정과 회피 방법을 설명

#### 모듈을 `/// <reference>`하기

- 흔한 실수: `import` 문 대신 `/// <reference ... />` 구문으로 모듈 파일을 참조
- 둘의 차이는 컴파일러가 `import` 경로(`import x from "...";`, `import x = require("...");`의 `...`)로 모듈 타입 정보를 찾는 방식에서 비롯됨
- 컴파일러는 해당 경로에서 `.ts`, `.tsx`, `.d.ts` 순서로 파일을 찾고, 없으면 앰비언트 모듈 선언을 찾음(이들은 `.d.ts` 파일에 선언돼야 함)

- `myModules.d.ts`

  ```ts
  // 모듈이 아닌 .d.ts 파일이나 .ts 파일에서:
  declare module "SomeModule" {
    export function fn(): string;
  }
  ```

- `myOtherModule.ts`

  ```ts
  /// <reference path="myModules.d.ts" />
  import * as m from "SomeModule";
  ```

- 이때 참조 태그는 앰비언트 모듈 선언을 담은 선언 파일의 위치를 지정
- 여러 TypeScript 샘플에서 `node.d.ts` 파일도 이렇게 사용함

#### 불필요한 네임스페이싱

- 네임스페이스에서 모듈로 프로그램을 변환할 때 다음과 같은 파일이 되기 쉬움

- `shapes.ts`

  ```ts
  export namespace Shapes {
    export class Triangle {
      /* ... */
    }
    export class Square {
      /* ... */
    }
  }
  ```

- 최상위 네임스페이스 `Shapes`가 아무 이유 없이 `Triangle`, `Square`를 감싸므로 모듈을 사용하는 쪽에서 혼란스럽고 번거로움

- `shapeConsumer.ts`

  ```ts
  import * as shapes from "./shapes";
  let t = new shapes.Shapes.Triangle(); // shapes.Shapes?
  ```

서로 다른 모듈은 스코프를 공유하지 않으며, 가져오는 쪽에서 사용할 이름을 정한다. 모듈 파일만으로 이미 논리적 그룹화와 이름 충돌 방지가 이루어지므로 내부를 다시 네임스페이스로 감쌀 필요는 없다. 아래처럼 클래스를 직접 내보내면 `shapes.Shapes.Triangle` 대신 `shapes.Triangle`로 접근할 수 있다.

- `shapes.ts`

  ```ts
  export class Triangle {
    /* ... */
  }
  export class Square {
    /* ... */
  }
  ```

- `shapeConsumer.ts`

  ```ts
  import * as shapes from "./shapes";
  let t = new shapes.Triangle();
  ```

#### 모듈의 트레이드오프

- JS 파일과 모듈이 일대일로 대응하듯, TypeScript의 모듈 소스 파일과 출력된 JS 파일도 일대일로 대응함
- 이 때문에 대상 모듈 시스템에 따라 여러 모듈 소스 파일을 연결할 수 없는 경우가 생김
  - 예: `commonjs`, `umd` 대상 시 [`outFile`](https://www.typescriptlang.org/tsconfig#outFile) 옵션 사용 불가
    - 단 TypeScript 1.8 이상에서 `amd`, `system` 대상이면 [`outFile` 사용 가능](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-1-8.html#concatenate-amd-and-system-modules-with---outfile)
