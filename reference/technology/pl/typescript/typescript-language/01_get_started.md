# TypeScript 시작하기

## TypeScript 시작하기

## TypeScript 핸드북

> **원문:** https://www.typescriptlang.org/docs/handbook/intro.html

### 이 핸드북에 대하여

JavaScript는 웹페이지에 간단한 상호작용을 더하는 작은 스크립팅 언어로 시작했다. 프로그래밍 커뮤니티에 소개된 지 20년 이상이 지나며 가장 널리 쓰이는 크로스 플랫폼 언어 중 하나가 되었고, 이제 다양한 규모의 프론트엔드와 백엔드 애플리케이션에 사용된다.

하지만 프로그램의 크기와 복잡성이 기하급수적으로 늘어나는 동안, 서로 다른 코드 단위의 관계를 표현하는 언어의 능력은 이를 따라가지 못했다. 여기에 JavaScript 특유의 런타임 동작이 겹치면서 큰 프로그램을 관리하기 어려워졌다.

흔한 오류 중 하나는 예상한 종류와 다른 값을 사용하는 타입 오류다. 단순한 오타부터 라이브러리 API에 대한 이해 부족, 런타임 동작에 대한 잘못된 가정까지 여러 원인으로 발생한다. TypeScript는 이런 오류를 실행 전에 찾기 위한 JavaScript의 정적 타입 검사기다. 여기서 정적 검사는 코드를 실행하기 전에 검사한다는 뜻이고, 타입 검사는 프로그램에서 타입을 올바르게 사용하는지 확인한다는 뜻이다.

- JavaScript를 모르고 TypeScript를 첫 언어로 배우려는 경우: [Microsoft Learn JavaScript 튜토리얼](https://developer.microsoft.com/javascript/)이나 [Mozilla Web Docs의 JavaScript](https://developer.mozilla.org/docs/Web/JavaScript/Guide) 문서를 먼저 학습하는 것을 권장
- 다른 언어 경험이 있는 경우: 핸드북을 읽으며 JavaScript 문법을 빠르게 습득 가능

### 이 핸드북의 구성

- 핸드북 구성: 두 섹션
  - 핸드북
    - 일반 프로그래머에게 TypeScript를 설명하는 포괄적 문서
    - 왼쪽 네비게이션에서 위→아래 순서로 읽음
    - 각 장과 페이지에서 해당 개념을 깊이 이해하도록 설명
    - 완전한 언어 명세는 아니지만, 언어의 모든 기능과 동작을 포괄적으로 안내하는 것이 목적
    - 끝까지 읽은 뒤 가능한 것
      - 일반적으로 사용되는 TypeScript 문법과 패턴을 읽고 이해
      - 중요한 컴파일러 옵션의 효과 설명
      - 대부분의 경우 타입 시스템 동작을 올바르게 예측
    - 명확하고 간결하게 설명하기 위해 모든 엣지 케이스와 세부 사항을 다루지는 않음 → 세부 내용은 참조 문서에서 확인
  - 참조 파일
    - 네비게이션에서 핸드북 아래에 있으며, TypeScript의 특정 기능이 작동하는 방식을 더 자세히 설명
    - 위→아래로 읽을 수 있으나, 섹션마다 개념 하나를 깊이 설명하는 것이 목표이므로 내용이 이어지지는 않음

#### 다루지 않는 내용

- 핸드북은 몇 시간 안에 읽을 수 있는 간결한 문서를 지향하므로 특정 주제는 다루지 않음
- 함수, 클래스, 클로저 같은 핵심 JavaScript 기본 사항은 완전히 소개하지 않음(적절한 경우 배경 지식을 설명하는 링크 포함)
- 언어 명세를 대체하는 문서가 아님
  - 이해하기 쉽게 설명하기 위해 일부 엣지 케이스와 동작의 공식 설명은 생략
  - 대신 TypeScript 동작을 더 정확하고 공식적으로 설명하는 별도의 참조 페이지 존재
  - 참조 페이지는 TypeScript 초심자 대상이 아니므로, 고급 용어를 쓰거나 아직 다루지 않은 주제를 참조할 수 있음
- 필요한 경우를 제외하고 TypeScript와 다른 도구의 상호작용은 다루지 않음
  - 범위 밖 예: webpack, rollup, parcel, react, babel, closure, lerna, rush, bazel, preact, vue, angular, svelte, jquery, yarn, npm으로 TypeScript 구성하는 방법
  - 해당 리소스는 웹의 다른 곳에서 확인 가능

### 시작하기

- [기본 사항](https://www.typescriptlang.org/docs/handbook/2/basic-types.html) 진입 전 다음 소개 페이지 중 하나를 읽는 것을 권장
  - 목적: TypeScript와 익숙한 언어의 주요 유사점과 차이점을 설명하고, 그 언어 사용자가 흔히 하는 오해를 해소
- [새 프로그래머를 위한 TypeScript](https://www.typescriptlang.org/docs/handbook/typescript-from-scratch.html)
- [JavaScript 프로그래머를 위한 TypeScript](https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes.html)
- [Java/C# 프로그래머를 위한 TypeScript](https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes-oop.html)
- [함수형 프로그래머를 위한 TypeScript](https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes-func.html)
- 위 항목이 필요 없으면 [기본 사항](https://www.typescriptlang.org/docs/handbook/2/basic-types.html)으로 바로 이동

## 처음 프로그래밍을 배우는 사람을 위한 TypeScript

> **원문:** https://www.typescriptlang.org/docs/handbook/typescript-from-scratch.html

- TypeScript는 흔히 JavaScript의 "변형" 또는 "파생형"으로 소개됨
  - TS와 JS의 관계는 현대 프로그래밍 언어 중에서도 독특하며, 이 관계를 알면 TypeScript가 JavaScript에 무엇을 추가하는지 이해하는 데 도움이 됨

### JavaScript란 무엇인가? 간략한 역사

- JavaScript(ECMAScript)는 브라우저용 간단한 스크립팅 언어로 시작
  - 발명 당시에는 웹 페이지에 넣는 짧은 코드 조각용으로 예상했으며, 수십 줄 이상 작성하는 경우는 드물었음
  - 이 때문에 초기 웹 브라우저는 이러한 코드를 상당히 느리게 실행
  - 시간이 지나며 JS의 인기가 높아졌고, 웹 개발자들이 인터랙티브 경험을 만드는 데 사용
- 웹 브라우저 개발자들은 실행 엔진을 최적화하고(동적 컴파일) JS로 할 수 있는 것을 확장(API 추가)해 대응했으며, 이는 다시 JS 사용 증가로 이어짐
  - 현대 웹사이트: 브라우저가 수십만 줄 규모 애플리케이션을 자주 실행
  - "웹"은 단순한 정적 페이지 네트워크에서 다양한 애플리케이션을 위한 플랫폼으로 진화
- JS는 브라우저 밖에서도 널리 사용됨(예: node.js로 서버 구현)
  - "어디서나 실행 가능"하다는 특성 때문에 크로스 플랫폼 개발에 매력적
  - 최근에는 JavaScript만으로 전체 스택을 프로그래밍하는 개발자도 다수

이렇게 활용 범위는 넓어졌지만, 작은 스크립트를 위해 출발한 JavaScript에는 특유의 동작이 남아 있다. 예를 들어 동등 연산자(`==`)는 피연산자를 강제 변환하므로 예상치 못한 결과를 낼 수 있다.

```ts
if ("" == 0) {
  // 참입니다! 하지만 왜??
}
if (1 < x < 3) {
  // *어떤* x 값에 대해서도 참입니다!
}
```

JavaScript는 존재하지 않는 속성에 접근하는 것도 허용한다. 아래 코드는 `height`의 철자를 잘못 썼지만 실행 자체는 가능하다.

```ts
const obj = { width: 10, height: 15 };
// 왜 이것이 NaN일까요? 철자를 쓰기가 어렵네요!
const area = obj.width * obj.heigth;
```

대부분의 프로그래밍 언어는 이런 상황을 오류로 처리하며, 일부는 실행 전 컴파일 단계에서 오류를 알린다. JavaScript의 이런 특이점은 작은 프로그램에서는 관리할 수 있지만 코드가 수백~수천 줄로 늘어나면 심각한 문제로 이어질 수 있다.

### TypeScript: 정적 타입 검사기

일부 언어는 프로그램을 실행하기 전에 이런 오류를 찾는다. 코드를 실행하지 않고 검사하는 것을 정적 검사라고 하며, 그중 연산에 쓰이는 값의 종류를 기준으로 판단하는 것이 정적 타입 검사다. TypeScript도 이 방식으로 검사하므로 위 예제의 `obj`에 `heigth` 속성이 없다는 것을 실행 전에 알려준다.

```ts
const obj = { width: 10, height: 15 };
const area = obj.width * obj.heigth;
// Property 'heigth' does not exist on type '{ width: number; height: number; }'. Did you mean 'height'?
// '{ width: number; height: number; }' 타입에 'heigth' 속성이 존재하지 않습니다. 'height'를 의미했나요?
```

#### JavaScript의 타입이 있는 상위 집합

- TypeScript와 JavaScript의 관계

- 문법

  - TypeScript는 JavaScript의 상위 집합 → JS 문법은 모두 유효한 TS
    - 문법: 프로그램을 형성하기 위해 텍스트를 작성하는 방식
    - 예: `)`가 빠진 코드는 문법 오류

  ```ts
  let a = (4
  // ')' expected.
  // ')'가 필요합니다.
  ```

  - TypeScript는 문법 때문에 JavaScript 코드를 오류로 간주하지 않으므로, 작동하는 JavaScript 코드를 작성 방식과 관계없이 TypeScript 파일에 그대로 사용 가능

- 타입

  - TypeScript는 "타입이 있는" 상위 집합으로, 여러 종류의 값을 어떻게 사용할 수 있는지에 대한 규칙을 추가
    - 앞의 `obj.heigth` 오류는 문법 오류가 아니라 값(타입)을 잘못된 방식으로 사용한 오류
  - 예: 브라우저에서 실행 가능한 JavaScript 코드, 값을 로그로 출력

  ```ts
  console.log(4 / []);
  ```

    - 문법적으로 유효한 이 프로그램은 `Infinity`를 로그로 출력
    - TypeScript는 숫자를 배열로 나누는 것을 무의미한 연산으로 간주해 오류를 표시

  ```ts
  console.log(4 / []);
  // The right-hand side of an arithmetic operation must be of type 'any', 'number', 'bigint' or an enum type.
  // 산술 연산의 오른쪽은 'any', 'number', 'bigint' 또는 열거형 타입이어야 합니다.
  ```

  - 숫자를 배열로 나누는 의도가 실제로 있을 수도 있으나(동작 확인 목적) 대부분은 프로그래밍 실수
    - TypeScript 타입 검사기 설계 목표: 올바른 프로그램은 통과, 일반적인 오류는 최대한 포착
    - (검사 엄격도를 구성하는 설정은 이후 학습)
  - JavaScript 파일 → TypeScript 파일로 이전 시 코드 작성 방식에 따라 타입 오류가 나타날 수 있음
    - 코드에 실제로 문제가 있을 수도 있고, TypeScript가 지나치게 보수적으로 판단했을 수도 있음

- 런타임 동작

  - TypeScript는 JavaScript 코드의 런타임 동작을 변경하지 않는 것이 원칙
    - 예: JavaScript에서 0으로 나누면 런타임 예외 대신 `Infinity` 생성
  - 코드를 JavaScript에서 TypeScript로 옮기면, TypeScript가 타입 오류를 지적하더라도 동일한 방식으로 실행되는 것을 보장
    - 따라서 두 언어 사이를 전환할 때 프로그램이 동작하지 않게 만드는 미묘한 차이를 걱정할 필요 없음

- 지워지는 타입

  - TypeScript 컴파일러는 코드 검사를 마친 뒤 타입을 지우고 "컴파일된" 코드를 생성하므로, 컴파일된 일반 JS 코드에는 타입 정보가 남지 않음
  - TypeScript는 추론한 타입을 기반으로 프로그램의 동작을 절대 변경하지 않음
    - 컴파일 중 타입 오류는 볼 수 있으나, 타입 시스템 자체는 실행 시 동작에 영향을 주지 않음
  - TypeScript는 추가 런타임 라이브러리를 제공하지 않음
    - 프로그램은 JavaScript 프로그램과 동일한 표준 라이브러리(또는 외부 라이브러리)를 사용하므로, 별도로 배워야 할 TypeScript 전용 프레임워크는 없음

### JavaScript와 TypeScript 배우기

- "JavaScript를 배워야 할까요, TypeScript를 배워야 할까요?"라는 질문이 자주 나오지만, JavaScript를 배우지 않고는 TypeScript를 배울 수 없음
  - TypeScript는 JavaScript와 문법, 런타임 동작을 공유하므로 JavaScript 학습이 곧 TypeScript 학습에 도움이 됨
- JavaScript 학습 리소스는 많으며, TypeScript를 작성할 때도 활용할 것
  - 예: StackOverflow에서 `javascript` 태그 질문 수는 `typescript` 태그의 약 20배이며, 모든 `javascript` 질문은 TypeScript에도 적용됨
- TypeScript는 컴파일 타임 타입 검사기가 있는 JavaScript의 런타임이므로, "TypeScript에서 리스트를 정렬하는 방법"은 JavaScript에서 하는 방법과 동일
  - TypeScript 전용 리소스를 찾으면 좋지만, 런타임 작업에 대한 질문까지 TypeScript 전용 답변으로 제한할 필요는 없음

## JavaScript 프로그래머를 위한 TypeScript

> **원문:** https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes.html

- TypeScript는 JavaScript의 모든 기능을 제공하고, 그 위에 타입 시스템 계층을 추가
  - 예: JavaScript는 `string`, `number` 같은 언어 원시 타입을 제공하지만 일관되게 할당했는지는 검사하지 않으며, TypeScript는 이를 검사함
- 따라서 기존에 작동하는 JavaScript 코드는 TypeScript 코드이기도 함
  - TypeScript의 주요 이점: 코드의 예상치 못한 동작을 표시해 버그 가능성을 줄임
- 이 튜토리얼은 TypeScript 타입 시스템을 중심으로 한 개요

### 추론에 의한 타입

- TypeScript는 JavaScript 언어를 알고 있으므로 많은 경우 타입을 자동 생성
  - 예: 변수를 만들면서 특정 값을 할당하면 TypeScript가 그 값을 타입으로 사용

```ts
let helloWorld = "Hello World";
//  let helloWorld: string
```

TypeScript는 JavaScript의 동작 원리를 바탕으로 코드에서 타입을 추론한다. 따라서 위 예제처럼 타입을 따로 적지 않아도 `helloWorld`가 `string`이라는 것을 알 수 있다.
- Visual Studio Code에서 JavaScript를 작성할 때의 편집기 자동 완성도 내부적으로 TypeScript를 사용

### 타입 정의하기

JavaScript에서는 다양한 디자인 패턴을 사용할 수 있지만, 동적인 패턴 중에는 타입을 자동으로 추론하기 어려운 경우도 있다. 이런 경우 TypeScript가 제공하는 확장 문법으로 의도한 타입을 명시할 수 있다.
- 예: 추론된 타입에 `name: string`, `id: number`가 포함되는 객체 생성

```ts
const user = {
  name: "Hayes",
  id: 0,
};
```

- `interface` 선언으로 객체 모양을 명시적으로 설명 가능

```ts
interface User {
  name: string;
  id: number;
}
```

- 변수 선언 후 `: TypeName` 문법으로 JavaScript 객체가 새로운 `interface`의 모양을 따른다고 선언 가능

```ts
const user: User = {
  name: "Hayes",
  id: 0,
};
```

- 객체가 지정한 인터페이스와 일치하지 않으면 TypeScript가 경고

```ts
interface User {
  name: string;
  id: number;
}

const user: User = {
  username: "Hayes",
  // Object literal may only specify known properties, and 'username' does not exist in type 'User'.
  // 객체 리터럴은 알려진 속성만 지정할 수 있으며, 'username'은 'User' 타입에 존재하지 않습니다.
  id: 0,
};
```

- JavaScript가 클래스와 객체 지향 프로그래밍을 지원하므로 TypeScript도 지원
  - 클래스와 함께 인터페이스 선언 사용 가능

```ts
interface User {
  name: string;
  id: number;
}

class UserAccount {
  name: string;
  id: number;

  constructor(name: string, id: number) {
    this.name = name;
    this.id = id;
  }
}

const user: User = new UserAccount("Murphy", 1);
```

- 인터페이스로 함수의 매개변수, 반환 값에 어노테이션 가능

```ts
function deleteUser(user: User) {
  // ...
}

function getAdminUser(): User {
  //...
}
```

- JavaScript에서 이미 사용 가능한 원시 타입: `boolean`, `bigint`, `null`, `number`, `string`, `symbol`, `undefined` → 인터페이스에서 사용 가능
  - TypeScript가 확장한 타입: `any`(무엇이든 허용), `unknown`(사용하는 쪽에서 타입을 명시하도록 강제), `never`(발생 불가능한 타입), `void`(반환 값이 `undefined`이거나 없는 함수)
- 타입 구축 문법 두 가지: [인터페이스와 타입](https://www.typescriptlang.org/play/?e=83#example/types-vs-interfaces)
  - `interface`를 우선 사용 권장
  - 특정 기능이 필요할 때만 `type` 사용

### 타입 조합하기

- 간단한 타입을 결합해 복잡한 타입 생성 가능
  - 방법: 유니온, 제네릭

#### 유니온

- 유니온: 타입이 여러 타입 중 하나일 수 있다고 선언
  - 예: `boolean` 타입을 `true` 또는 `false`로 설명

```ts
type MyBool = true | false;
```

- 참고: 위 `MyBool`에 마우스를 올리면 `boolean`으로 분류됨 → 구조적 타입 시스템의 속성(아래에서 상세 설명)
- 유니온 타입은 값으로 허용할 `string` 또는 `number` [리터럴](https://www.typescriptlang.org/docs/handbook/2/everyday-types.html#literal-types)의 집합을 나타낼 때 흔히 사용

```ts
type WindowStates = "open" | "closed" | "minimized";
type LockStates = "locked" | "unlocked";
type PositiveOddNumbersUnderTen = 1 | 3 | 5 | 7 | 9;
```

- 유니온은 다양한 타입 처리 방법도 제공
  - 예: `array` 또는 `string`을 받는 함수

```ts
function getLength(obj: string | string[]) {
  return obj.length;
}
```

- 변수의 타입을 알아내려면 `typeof` 사용
  - string: `typeof s === "string"`
  - number: `typeof n === "number"`
  - boolean: `typeof b === "boolean"`
  - undefined: `typeof undefined === "undefined"`
  - function: `typeof f === "function"`
  - array: `Array.isArray(a)`

- 예: 문자열 또는 배열 전달 여부에 따라 다른 값을 반환하는 함수

```ts
function wrapInArray(obj: string | string[]) {
  if (typeof obj === "string") {
    return [obj];
    // 이 분기에서 obj의 타입은 string이다.
  }
  return obj;
}
```

#### 제네릭

- 제네릭: 타입에 변수를 제공
  - 일반적 예: 배열
  - 제네릭이 없는 배열에는 무엇이든 넣을 수 있고, 제네릭이 있는 배열은 담을 값을 명시 가능

```ts
type StringArray = Array<string>;
type NumberArray = Array<number>;
type ObjectWithNameArray = Array<{ name: string }>;
```

- 제네릭을 사용하는 자체 타입 선언 가능

```ts
interface Backpack<Type> {
  add: (obj: Type) => void;
  get: () => Type;
}

// 이 줄은 TypeScript에게 `backpack`이라는 상수가 있고,
// 어디서 왔는지 걱정하지 말라고 알려주는 단축키입니다.
declare const backpack: Backpack<string>;

// 위에서 Backpack의 변수 부분으로 선언했기 때문에 object는 string입니다.
const object = backpack.get();

// backpack 변수가 string이므로 add 함수에 number를 전달할 수 없습니다.
backpack.add(23);
// Argument of type 'number' is not assignable to parameter of type 'string'.
// 'number' 타입의 인수는 'string' 타입의 매개변수에 할당할 수 없습니다.
```

### 구조적 타입 시스템

- TypeScript 핵심 원칙: 타입 검사는 값이 가진 모양에 초점(일명 "덕 타이핑", "구조적 타이핑")
- 구조적 타입 시스템: 두 객체가 같은 모양이면 같은 타입으로 간주

```ts
interface Point {
  x: number;
  y: number;
}

function logPoint(p: Point) {
  console.log(`${p.x}, ${p.y}`);
}

// "12, 26"을 로그로 출력
const point = { x: 12, y: 26 };
logPoint(point);
```

`point`를 `Point` 타입으로 선언하지 않았어도 이 호출은 타입 검사를 통과한다. TypeScript가 두 객체의 모양을 비교했을 때 필요한 속성이 모두 있기 때문이다. 아래 예제처럼 추가 필드가 있더라도 필요한 필드가 일치하면 사용할 수 있다.

```ts
const point3 = { x: 12, y: 26, z: 89 };
logPoint(point3); // "12, 26" 로그 출력

const rect = { x: 33, y: 3, width: 30, height: 80 };
logPoint(rect); // "33, 3" 로그 출력

const color = { hex: "#187ABF" };
logPoint(color);
// Argument of type '{ hex: string; }' is not assignable to parameter of type 'Point'.
//   Type '{ hex: string; }' is missing the following properties from type 'Point': x, y
// '{ hex: string; }' 타입의 인수는 'Point' 타입의 매개변수에 할당할 수 없습니다.
//   '{ hex: string; }' 타입에는 'Point' 타입의 다음 속성이 없습니다: x, y
```

- 클래스와 객체가 모양을 따르는 방식에는 차이 없음

```ts
class VirtualPoint {
  x: number;
  y: number;

  constructor(x: number, y: number) {
    this.x = x;
    this.y = y;
  }
}

const newVPoint = new VirtualPoint(13, 56);
logPoint(newVPoint); // "13, 56" 로그 출력
```

- 객체나 클래스에 필요한 속성이 모두 있으면 TypeScript는 구현 세부 사항과 무관하게 일치한다고 판단

## Java/C# 프로그래머를 위한 TypeScript

> **원문:** https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes-oop.html

- TypeScript는 C#, Java 등 정적 타이핑 언어에 익숙한 프로그래머에게 인기 있는 선택
- TypeScript 타입 시스템의 이점: 더 나은 코드 완성, 더 빠른 오류 감지, 프로그램 부분 간 더 명확한 통신
  - 이런 개발자에게 익숙한 기능이 많지만, JavaScript(및 TypeScript)에는 전통적 OOP 언어와 다른 점이 있음
  - 차이점을 이해하면 더 나은 JavaScript 코드를 작성하고, C#/Java에서 바로 넘어온 프로그래머가 빠지기 쉬운 함정을 피하는 데 도움이 됨

### JavaScript 함께 배우기

- 이미 JavaScript에 익숙하나 주로 Java/C#을 쓰는 프로그래머인 경우: 이 소개 페이지에서 흔한 오해와 함정을 확인 가능
  - TypeScript의 타입 모델링 방식은 Java/C#과 상당히 다르므로 학습할 때 유의 필요
- Java/C# 프로그래머이면서 JavaScript를 처음 접하는 경우: 먼저 타입 없이 JavaScript를 배워 런타임 동작을 이해하는 것을 권장
  - TypeScript는 코드 실행 방식을 변경하지 않으므로, 실제 동작하는 코드를 작성하려면 JavaScript 동작 원리를 배워야 함
- TypeScript는 JavaScript와 동일한 런타임을 사용하므로, 특정 런타임 동작(문자열→숫자 변환, 알림 표시, 디스크 파일 쓰기 등) 관련 리소스는 TypeScript 프로그램에도 동일하게 적용
  - TypeScript 전용 리소스만 찾을 필요는 없음

### 클래스 다시 생각하기

- C#, Java: "필수 OOP" 언어
  - 클래스 = 코드 구성의 기본 단위 + 런타임의 모든 데이터, 동작의 기본 컨테이너
  - 모든 기능, 데이터를 클래스에 담는 것이 일부 문제에는 적합하나, 모든 도메인에 필요한 방식은 아님

#### 자유 함수와 데이터

- JavaScript: 함수는 어디에나 존재 가능, 데이터는 미리 정의된 `class`, `struct` 없이 자유롭게 전달 가능
  - 암시적 OOP 계층 구조 없이 데이터를 다루는 "자유" 함수(클래스와 무관한 함수)가 JavaScript에서 선호되는 프로그램 작성 모델

#### 정적 클래스

- C#, Java의 싱글톤, 정적 클래스 같은 특정 구조는 TypeScript에서 불필요

### TypeScript에서의 OOP

- 원한다면 여전히 클래스 사용 가능
  - 일부 문제는 전통적 OOP 계층 구조로 해결하기에 적합하며, TypeScript는 JavaScript 클래스를 지원해 이 모델을 보강
  - TypeScript가 지원하는 일반적 패턴: 인터페이스 구현, 상속, 정적 메서드
- 클래스에 대한 상세 내용은 이 가이드 뒷부분에서 다룸

### 타입 다시 생각하기

- TypeScript의 "타입" 개념은 C#, Java와 상당히 다름

#### 명목적 구체화 타입 시스템

- C#, Java: 값, 객체는 정확히 하나의 타입을 가짐(`null`, 원시 타입, 알려진 클래스 타입 중 하나)
  - 런타임에 정확한 타입 조회: `value.GetType()`, `value.getClass()` 등 호출
  - 타입 정의는 이름이 있는 클래스로 존재하므로, 명시적 상속 관계나 공통 구현 인터페이스가 없으면 모양이 유사한 두 클래스도 서로 대체 사용 불가
- 이는 구체화된, 명목적 타입 시스템의 특징
  - 코드에 작성한 타입이 런타임에 존재하고, 타입 간 관계는 구조가 아닌 선언으로 정해짐

#### 집합으로서의 타입

- C#, Java: 런타임 타입과 컴파일 타임 선언이 일대일로 대응한다고 생각함
- TypeScript: 타입을 공통점이 있는 값들의 집합으로 생각하는 것이 유용
  - 타입은 집합이므로 특정 값이 동시에 여러 집합에 속할 수 있음
- 타입을 집합으로 생각하면 특정 연산이 자연스러워짐
  - 예: C#에서 `string` 또는 `int`인 값을 전달하는 것은 어색함(이런 값을 나타내는 단일 타입이 없기 때문)
  - TypeScript에서는 `string` 집합 또는 `number` 집합에 속하는 값을 두 집합의 유니온 `string | number`로 표현
- TypeScript는 집합론적 방식으로 타입을 다루는 여러 메커니즘을 제공하며, 타입을 집합으로 생각하면 이를 더 직관적으로 이해 가능

#### 지워지는 구조적 타입

- TypeScript에서 객체는 하나의 정확한 타입이 아님
  - 예: 인터페이스를 만족하는 객체를 만들면, 둘의 관계를 선언하지 않아도 해당 인터페이스가 요구되는 곳에서 사용 가능

```ts
interface Pointlike {
  x: number;
  y: number;
}
interface Named {
  name: string;
}

function logPoint(point: Pointlike) {
  console.log("x = " + point.x + ", y = " + point.y);
}

function logName(x: Named) {
  console.log("Hello, " + x.name);
}

const obj = {
  x: 0,
  y: 0,
  name: "Origin",
};

logPoint(obj);
logName(obj);
```

`obj`는 숫자인 `x`, `y` 속성을 가지므로 `Pointlike`가 필요한 곳에 쓸 수 있다. `name`도 있으므로 `Named`가 필요한 곳에서도 쓸 수 있다. 타입 사이의 관계를 선언하지 않아도 포함하는 속성으로 호환성을 판단하는 구조적 타입 시스템이기 때문이다. 집합으로 보면 `obj`는 `Pointlike`와 `Named`의 값 집합에 모두 속한다.

이 관계는 컴파일할 때 검사한다. `Pointlike` 타입은 출력 코드에서 지워지므로 런타임에는 `obj`가 `Pointlike`라고 알려주는 정보가 없다.

#### 구조적 타이핑의 결과

- OOP 프로그래머가 구조적 타이핑에서 흔히 놀라는 두 가지 측면

- 빈 타입

  - 빈 타입은 예상과 다르게 동작하는 것처럼 보임

  ```ts
  class Empty {}

  function fn(arg: Empty) {
    // 무언가를 하나?
  }

  // 오류 없음, 하지만 이것은 'Empty'가 아니지 않나?
  fn({ k: 10 });
  ```

  - TypeScript는 `{ k: 10 }`과 `class Empty {}`의 구조를 비교해 인수가 유효한지 결정
    - `Empty`는 속성이 없으므로 `{ k: 10 }`이 `Empty`의 모든 속성을 가지며, 따라서 유효한 호출
  - 놀라울 수 있으나, 명목적 OOP 언어에서 강제하는 것과 매우 유사한 관계
    - 하위 클래스는 기본 클래스의 속성을 제거할 수 없음(제거하면 파생 클래스와 기본 클래스 간 자연스러운 하위 타입 관계가 깨짐)
    - 구조적 타입 시스템은 호환 가능한 속성이 있는지로 하위 타입을 정하므로 이 관계를 암묵적으로 식별

- 동일한 타입

  - 구조가 동일한 타입도 흔히 예상 밖의 결과를 냄

  ```ts
  class Car {
    drive() {
      // 액셀을 밟는다
    }
  }
  class Golfer {
    drive() {
      // 공을 멀리 친다
    }
  }
  // 오류 없음?
  let w: Car = new Golfer();
  ```

  - 이 클래스들의 구조가 같으므로 오류 아님
    - 혼란을 일으킬 것처럼 보일 수 있으나, 서로 관련이 없어야 하는 클래스의 구조가 똑같은 경우는 실제로 흔하지 않음
  - 클래스 간 관계는 클래스 챕터에서 상세히 다룸

#### 리플렉션

- OOP 프로그래머는 제네릭 타입을 포함해 모든 값의 타입을 조회하는 데 익숙

```csharp
// C#
static void LogType<T>() {
    Console.WriteLine(typeof(T).Name);
}
```

TypeScript의 타입 정보는 지워지므로 제네릭 타입 매개변수에 어떤 타입을 넣었는지 런타임에 조회할 수 없다. JavaScript의 `typeof`, `instanceof`로 제한적인 검사는 할 수 있지만, 이 연산자들이 검사하는 대상은 타입이 지워진 출력 코드에 남은 값이다. 예를 들어 `typeof (new Car())`의 결과는 `Car`나 `"Car"`가 아니라 `"object"`다.

## 함수형 프로그래머를 위한 TypeScript

> **원문:** https://www.typescriptlang.org/docs/handbook/typescript-in-5-minutes-func.html

- TypeScript는 Microsoft 프로그래머들이 전통적 OOP 프로그램을 웹에 가져올 수 있도록 JavaScript에 전통적인 객체 지향 타입을 도입하려는 시도로 시작
  - 발전 과정에서 타입 시스템은 네이티브 JavaScripter들이 작성하는 코드를 모델링하도록 진화했으며, 그 결과 강력하지만 복잡한 시스템이 됨
- 이 소개의 대상: TypeScript를 배우려는 Haskell, ML 프로그래머
  - 내용: TypeScript 타입 시스템과 Haskell 타입 시스템의 차이, JavaScript 코드를 모델링하면서 생긴 TypeScript 타입 시스템의 고유 특징
- 이 소개는 객체 지향 프로그래밍을 다루지 않음
  - TypeScript의 OOP 프로그램은 OO 기능을 가진 다른 인기 언어와 유사

- TypeScript는 C++과 달리 접미사 타입 문법을 사용함(예: `string x` 대신 `x: string`).

### Haskell에 없는 개념

#### 내장 타입

- JavaScript가 정의하는 8가지 내장 타입
  - `Number`: 배정밀도 IEEE 754 부동소수점
  - `String`: 불변 UTF-16 문자열
  - `BigInt`: 임의 정밀도 형식의 정수
  - `Boolean`: `true`와 `false`
  - `Symbol`: 주로 키로 사용되는 고유한 값
  - `Null`: 유닛 타입과 동등
  - `Undefined`: 역시 유닛 타입과 동등
  - `Object`: 레코드와 유사
  - 상세: [MDN 페이지 참조](https://developer.mozilla.org/docs/Web/JavaScript/Data_structures)
- TypeScript의 대응 원시 타입: `number`, `string`, `bigint`, `boolean`, `symbol`, `null`, `undefined`, `object`

- 다른 중요한 TypeScript 타입

  - `unknown`: 최상위 타입
  - `never`: 최하위 타입
  - 객체 리터럴: 예 `{ property: Type }`
  - `void`: 문서화된 반환 값이 없는 함수용
  - `T[]`: 가변 배열(`Array<T>`로도 작성)
  - `[T, T]`: 튜플, 고정 길이지만 가변
  - `(t: T) => U`: 함수
  - 참고
    - 함수 문법은 매개변수 이름을 포함하므로 익숙해지기 다소 어려움

  ```ts
  let fst: (a: any, b: any) => any = (a, b) => a;

  // 또는 더 정확하게:
  let fst: <T, U>(a: T, b: U) => T = (a, b) => a;
  ```

    - 객체 리터럴 타입 문법은 객체 리터럴 값 문법을 거의 그대로 반영

  ```ts
  let o: { n: number; xs: object[] } = { n: 1, xs: [] };
  ```

    - `[T, T]`는 `T[]`의 하위 타입이며, 이는 튜플이 리스트와 무관한 Haskell과 다른 점

- 박싱된 타입

  - JavaScript의 원시 타입에는 대응하는 박싱된 타입이 있으며, 프로그래머가 원시 타입의 메서드로 여기는 메서드는 박싱된 타입에 들어 있음
    - TypeScript도 이를 반영해 원시 타입 `number`와 박싱된 타입 `Number`를 구분
    - 박싱된 타입은 메서드가 원시 타입을 반환하므로 거의 필요 없음

  ```ts
  (1).toExponential();
  // 다음과 동등
  Number.prototype.toExponential.call(1);
  ```

    - 숫자 리터럴에서 메서드를 호출할 때는 파서가 해석할 수 있도록 괄호로 감싸야 함

#### 점진적 타이핑

- TypeScript는 표현식의 타입을 알 수 없을 때 `any` 타입 사용
  - `Dynamic`과 비교하면 `any`는 타입이라 부르기 어려우며, 나타나는 곳마다 타입 검사기를 끄는 것과 동일
  - 예: 값에 별도 표시를 하지 않고 `any[]`에 어떤 값이든 푸시 가능

```ts
// tsconfig.json에서 "noImplicitAny": false인 경우, anys: any[]
const anys = [];
anys.push(1);
anys.push("oh no");
anys.push({ anything: "goes" });
```

- `any` 타입 표현식은 어디서든 사용 가능

```ts
anys.map(anys[1]); // oh no, "oh no"는 함수가 아닙니다
```

- `any`는 전염성이 있어, `any` 타입 표현식으로 변수를 초기화하면 그 변수도 `any` 타입을 가짐

```ts
let sepsis = anys[0] + anys[1]; // 이것은 무엇이든 될 수 있습니다
```

- TypeScript가 `any`를 생성할 때 오류를 표시하게 하려면 `tsconfig.json`에서 `"noImplicitAny": true` 또는 `"strict": true` 설정

#### 구조적 타이핑

- 구조적 타이핑은 대부분의 함수형 프로그래머에게 익숙한 개념(단, Haskell, 대부분의 ML은 구조적으로 타이핑되지 않음)
  - 기본 형태는 단순

```ts
// 컴파일러 설정: strict: false
let o = { x: "hi", extra: 1 }; // ok
let o2: { x: string } = o; // ok
```

- 객체 리터럴 `{ x: "hi", extra: 1 }`은 일치하는 리터럴 타입 `{ x: string, extra: number }`를 가짐
  - 필요한 모든 속성이 있고 해당 속성의 타입이 할당 가능하므로 `{ x: string }`에 할당 가능
  - 추가 속성은 할당을 방해하지 않고, 이 타입을 `{ x: string }`의 하위 타입으로 만들 뿐
- 명명된 타입은 타입에 이름을 부여할 뿐이므로, 할당 가능성 측면에서 타입 별칭 `One`과 인터페이스 타입 `Two` 사이에 차이 없음(둘 다 `p: string` 속성)
  - 예외: 타입 별칭은 재귀적 정의, 타입 매개변수 관련해 인터페이스와 다르게 동작

```ts
type One = { p: string };
interface Two {
  p: string;
}
class Three {
  p = "Hello";
}

let x: One = { p: "hi" };
let two: Two = x;
two = new Three();
```

#### 유니온

- TypeScript의 유니온 타입은 태그가 없음(Haskell의 `data`처럼 판별 유니온이 아님)
  - 단, 종종 내장 태그나 다른 속성으로 유니온의 타입 구별 가능

```ts
function start(
  arg: string | string[] | (() => string) | { s: string }
): string {
  // 이것은 JavaScript에서 매우 일반적입니다
  if (typeof arg === "string") {
    return commonCase(arg);
  } else if (Array.isArray(arg)) {
    return arg.map(commonCase).join(",");
  } else if (typeof arg === "function") {
    return commonCase(arg());
  } else {
    return commonCase(arg.s);
  }

  function commonCase(s: string): string {
    // 마지막으로, 문자열을 다른 문자열로 변환
    return s;
  }
}
```

- `string`, `Array`, `Function`에는 내장 타입 조건자가 있으므로 `else` 분기에는 객체 타입만 남음
  - 단, 런타임에 구별하기 어려운 유니온이 만들어질 수도 있으므로 새 코드에서는 판별 유니온만 만드는 것이 최선
- 내장 조건자가 있는 타입
  - string: `typeof s === "string"`
  - number: `typeof n === "number"`
  - bigint: `typeof m === "bigint"`
  - boolean: `typeof b === "boolean"`
  - symbol: `typeof g === "symbol"`
  - undefined: `typeof undefined === "undefined"`
  - function: `typeof f === "function"`
  - array: `Array.isArray(a)`
  - object: `typeof o === "object"`
  - 참고: 함수, 배열은 런타임에 객체이지만 자체 조건자를 가짐

- 교차

  - 유니온 외에 TypeScript는 교차도 지원

  ```ts
  type Combined = { a: number } & { b: string };
  type Conflicting = { a: number } & { a: string };
  ```

  - `Combined`는 하나의 객체 리터럴 타입처럼 `a`, `b` 두 속성을 가짐
    - 교차, 유니온은 충돌 시 재귀적으로 처리 → `Conflicting.a: number & string`

#### 유닛 타입

- 유닛 타입: 정확히 하나의 원시 값을 포함하는 원시 타입의 하위 타입
  - 예: 문자열 `"foo"`는 `"foo"` 타입을 가짐
  - JavaScript에는 내장 열거형이 없으므로 잘 알려진 문자열 세트를 대신 사용하는 것이 일반적
  - TypeScript에서는 문자열 리터럴 타입의 유니온으로 이 패턴에 타입을 지정

```ts
declare function pad(s: string, n: number, direction: "left" | "right"): string;
pad("hi", 10, "left");
```

- 필요 시 컴파일러는 유닛 타입을 원시 타입으로 확장(예: `"foo"` → `string`)
  - 가변 변수를 사용할 때 발생하며, 이 때문에 가변 변수를 쓸 수 없는 곳이 생길 수 있음

```ts
let s = "right";
pad("hi", 10, s); // 오류: 'string'은 '"left" | "right"'에 할당할 수 없습니다
// Argument of type 'string' is not assignable to parameter of type '"left" | "right"'.
```

문자열 리터럴 `"right"`의 타입은 `"right"`지만, 가변 변수 `s`에 할당할 때는 `string`으로 확장된다. `string`에는 `"left" | "right"` 외의 값도 포함되므로 `pad`의 인수로 사용할 수 없다. 아래처럼 `s`에 타입 어노테이션을 붙이면 해결되지만, 그 뒤에는 `"left" | "right"`가 아닌 값을 할당할 수 없다.

```ts
let s: "left" | "right" = "right";
pad("hi", 10, s);
```

### Haskell과 유사한 개념

#### 문맥적 타이핑

- TypeScript는 변수 선언처럼 명백한 위치에서 타입을 추론

```ts
let s = "I'm a string!";
```

- 다른 C 문법 언어를 써 본 사람이 예상하지 못할 몇몇 위치에서도 타입을 추론

```ts
declare function map<T, U>(f: (t: T) => U, ts: T[]): U[];
let sns = map((n) => n.toString(), [1, 2, 3]);
```

위 코드에서는 `[1,2,3]`을 보고 `T=number`를 추론하므로 콜백의 `n`도 `number`가 된다. 이어서 `n => n.toString()`의 반환 타입으로부터 `U=string`을 추론해 `sns`의 타입을 `string[]`로 정한다.

- 추론은 순서와 무관하게 작동하나 intellisense는 왼쪽→오른쪽으로만 작동하므로, TypeScript는 배열을 먼저 두는 `map` 선언을 선호

```ts
declare function map<T, U>(ts: T[], f: (t: T) => U): U[];
```

- 문맥적 타이핑은 객체 리터럴 안에서 재귀적으로 작동하고, 그렇지 않으면 `string`, `number`로 추론될 유닛 타입에도 작동하며, 문맥에서 반환 타입도 추론 가능

```ts
declare function run<T>(thunk: (t: T) => void): T;
let i: { inference: string } = run((o) => {
  o.inference = "INSERT STATE HERE";
});
```

- `o`의 타입이 `{ inference: string }`으로 결정되는 과정
  - 선언 초기화자의 문맥적 타입은 선언의 타입인 `{ inference: string }`
  - 호출의 반환 타입은 이 문맥적 타입을 추론에 사용하므로 컴파일러가 `T={ inference: string }` 추론
  - 화살표 함수는 문맥적 타입으로 매개변수의 타입을 정하므로 컴파일러가 `o: { inference: string }` 제공
- 코드를 입력하는 도중에 이 과정이 수행되므로 `o.`을 입력하면 `inference` 속성 등의 자동 완성을 제공
  - 이 기능 때문에 TypeScript의 추론이 통합 타입 추론 엔진처럼 보일 수 있지만, 실제로는 그렇지 않음

#### 타입 별칭

- 타입 별칭: Haskell의 `type`처럼 단순한 별칭
  - 컴파일러는 소스 코드에서 별칭을 사용한 곳마다 별칭 이름을 표시하려 하지만 항상 성공하지는 않음

```ts
type Size = [number, number];
let x: Size = [101.1, 999.9];
```

- `newtype`에 가장 가까운 것: 태그된 교차

```ts
type FString = string & { __compileTimeOnly: any };
```

- `FString`은 일반 문자열과 같으나, 컴파일러는 `__compileTimeOnly` 속성이 있다고 간주(실제로는 존재하지 않음)
  - 따라서 `FString`은 여전히 `string`에 할당 가능하나 반대는 불가능

#### 판별 유니온

- `data`에 가장 가까운 것: 판별 속성을 가진 타입들의 유니온(TypeScript에서는 보통 판별 유니온이라고 부름)

```ts
type Shape =
  | { kind: "circle"; radius: number }
  | { kind: "square"; x: number }
  | { kind: "triangle"; x: number; y: number };
```

- Haskell과 차이: 태그(구별자)는 각 객체 타입의 단순한 속성
  - 변형마다 같은 이름의 속성이 있고 그 유닛 타입이 서로 다르며, 전체는 일반적인 유니온 타입
  - 맨 앞의 `|`는 유니온 타입 문법에서 생략 가능한 부분
  - 일반적인 JavaScript 코드로 유니온 구성원 구별 가능

```ts
type Shape =
  | { kind: "circle"; radius: number }
  | { kind: "square"; x: number }
  | { kind: "triangle"; x: number; y: number };

function area(s: Shape) {
  if (s.kind === "circle") {
    return Math.PI * s.radius * s.radius;
  } else if (s.kind === "square") {
    return s.x * s.x;
  } else {
    return (s.x * s.y) / 2;
  }
}
```

- `area`의 반환 타입은 `number`로 추론됨(이 함수가 전체 함수임을 TypeScript가 알기 때문)
  - 처리하지 않은 변형이 있으면 반환 타입은 `number | undefined`가 됨
- Haskell과 또 다른 차이: 공통 속성은 모든 유니온에 나타나므로 유니온의 여러 구성원을 한꺼번에 구별 가능

```ts
function height(s: Shape) {
  if (s.kind === "circle") {
    return 2 * s.radius;
  } else {
    // s.kind: "square" | "triangle"
    return s.x;
  }
}
```

#### 타입 매개변수

- 대부분의 C 계열 언어처럼 TypeScript에서도 타입 매개변수를 선언해야 함

```ts
function liftArray<T>(t: T): Array<T> {
  return [t];
}
```

- 대소문자 요구 사항은 없으나 타입 매개변수는 관례적으로 단일 대문자
  - 타입 매개변수를 특정 타입으로 제한할 수 있으며, 이는 타입 클래스 제약과 비슷하게 동작

```ts
function firstish<T extends { length: number }>(t1: T, t2: T): T {
  return t1.length > t2.length ? t1 : t2;
}
```

- TypeScript는 보통 인수의 타입을 기반으로 호출의 타입 인수를 추론하므로, 타입 인수를 명시할 필요는 보통 없음
- TypeScript는 구조적이므로 명목적 시스템만큼 타입 매개변수가 필요하지 않음
  - 함수를 다형적으로 만드는 데도 불필요
  - 타입 매개변수는 매개변수를 같은 타입으로 제한하는 등 타입 정보를 전파하는 용도로만 사용해야 함

```ts
function length<T extends ArrayLike<unknown>>(t: T): number {}

function length(t: ArrayLike<unknown>): number {}
```

- 첫 번째 `length`의 `T`는 불필요(한 번만 참조하며, 반환 값이나 다른 매개변수의 타입을 제한하는 데 사용하지 않음)

- 상위 종류 타입

  - TypeScript에는 상위 종류 타입이 없으므로 다음은 유효하지 않음

  ```ts
  function length<T extends ArrayLike<unknown>, U>(m: T<U>) {}
  ```

- 포인트-프리 프로그래밍

  - 포인트-프리 프로그래밍(커링과 함수 합성을 많이 쓰는 방식)은 JavaScript에서 가능하나 장황해질 수 있음
    - TypeScript에서는 포인트-프리 프로그램의 타입 추론이 종종 실패해 값 매개변수 대신 타입 매개변수를 지정하게 됨
    - 결과가 너무 장황해지므로 보통 포인트-프리 프로그래밍은 피하는 것을 권장

#### 모듈 시스템

- JavaScript 현대 모듈 문법은 Haskell과 약간 유사하나, `import`, `export`가 있는 모든 파일은 암묵적으로 모듈

```ts
import { value, Type } from "npm-package";
import { other, Types } from "./local-package";
import * as prefix from "../lib/third-package";
```

- commonjs 모듈(node.js 모듈 시스템)도 가져오기 가능

```ts
import f = require("single-function-package");
```

- export 목록으로 내보내기 가능

```ts
export { f };

function f() {
  return g();
}

function g() {} // g는 내보내지지 않음
```

- 또는 각 export를 개별 표시

```ts
export function f() { return g() }

function g() { }
```

- 후자 스타일이 더 일반적이나 둘 다 허용(같은 파일 내 혼용도 가능)

#### `readonly`와 `const`

JavaScript는 기본적으로 값의 변경을 허용한다. `const`로 선언하면 참조를 다시 할당할 수 없지만, 참조가 가리키는 배열이나 객체의 내용은 여전히 바꿀 수 있다.

```ts
const a = [1, 2, 3];
a.push(102); // ):
a[0] = 101; // D:
```

- TypeScript는 추가로 속성용 `readonly` 수정자 지원

```ts
interface Rx {
  readonly x: number;
}
let rx: Rx = { x: 1 };
rx.x = 12; // 오류
```

- 모든 속성을 `readonly`로 만드는 매핑된 타입 `Readonly<T>`도 제공

```ts
interface X {
  x: number;
}
let rx: Readonly<X> = { x: 1 };
rx.x = 12; // 오류
```

- 부작용이 있는 메서드를 제거하고 배열 인덱스 쓰기를 방지하는 `ReadonlyArray<T>` 타입과 전용 문법도 존재

```ts
let a: ReadonlyArray<number> = [1, 2, 3];
let b: readonly number[] = [1, 2, 3];
a.push(102); // 오류
b[0] = 101; // 오류
```

- 배열, 객체 리터럴에서 작동하는 const 단언도 사용 가능

```ts
let a = [1, 2, 3] as const;
a.push(102); // 오류
a[0] = 101; // 오류
```

- 단, 이러한 옵션은 모두 기본값이 아니므로 TypeScript 코드에서 일관되게 사용되지는 않음
