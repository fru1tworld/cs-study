# TypeScript 선언 파일과 타입 시스템 레퍼런스

## 선언 파일 (Declaration Files)

## 타입 선언

> **원문:** https://www.typescriptlang.org/docs/handbook/2/type-declarations.html

지금까지는 JavaScript 런타임의 내장 함수로 TypeScript의 기본 개념을 설명했다. 실제 애플리케이션에서는 여러 외부 라이브러리도 사용한다. 이 라이브러리들의 타입 정보가 있으면 직접 작성하지 않은 코드에도 TypeScript의 타입 검사와 개발 도구 지원을 활용할 수 있다.

### 타입 선언은 어떻게 생겼나요?

- 다음과 같은 코드를 작성한다고 가정

```ts
// 오류: Math에는 mix 속성이 없다.
const k = Math.max(5, 6);
const j = Math.mix(7, 8);
```

작성한 코드에 `Math`의 구현이 없어도 TypeScript는 `max`가 있고 `mix`는 없다는 것을 안다. 내장 객체의 형태를 설명하는 선언 파일이 있기 때문이다. 선언 파일은 구현을 제공하지 않고 어떤 타입과 값이 존재하는지 알려준다.

### `.d.ts` 파일

- TypeScript 파일은 크게 두 종류
  - `.ts` 파일: 타입과 실행 가능한 코드를 포함하는 구현 파일 → `.js` 출력을 생성 → 일반적으로 코드를 작성하는 곳
  - `.d.ts` 파일: 타입 정보만 포함하는 선언 파일 → `.js` 출력을 생성하지 않음 → 타입 검사에만 사용
- 자체 선언 파일을 작성하는 방법은 뒤에서 설명

### 내장 타입 정의

- TypeScript는 JavaScript 런타임에서 사용 가능한 모든 표준화된 내장 API의 선언 파일을 포함
  - `string`이나 `function`과 같은 내장 타입의 메서드와 속성
  - `Math`와 `Object`와 같은 최상위 이름 및 관련 타입
  - 브라우저에서 실행할 때 사용 가능한 `window`, `document` 등의 타입도 기본으로 포함 → 통칭 DOM API
- TypeScript는 이러한 선언 파일을 `lib.[something].d.ts` 패턴으로 명명
  - 이런 이름의 파일로 이동했다면 → 사용자 코드가 아니라 플랫폼에 내장된 부분을 보고 있는 것

#### `target` 설정

사용할 수 있는 API는 코드를 실행할 JavaScript 버전에 따라 달라진다. 예를 들어 문자열의 `startsWith`는 ECMAScript 6부터 제공되므로 배포할 플랫폼이 이를 지원하는지 알아야 한다. TypeScript는 [`target`](https://www.typescriptlang.org/tsconfig#target)에 따라 기본으로 포함할 `lib` 파일을 바꿔 지원 범위를 검사한다. `target`이 `ES5`일 때 `startsWith`를 사용하면 오류를 표시하는 것도 이 때문이다.

#### `lib` 설정

- [`lib`](https://www.typescriptlang.org/tsconfig#lib) 설정 → 프로그램에서 사용 가능하다고 간주되는 내장 선언 파일을 더 세밀하게 제어 가능
- 자세한 내용은 [`lib`](https://www.typescriptlang.org/tsconfig#lib) 문서 페이지 참조

### 외부 정의

외부 라이브러리의 타입은 패키지에 함께 제공되기도 하고, 별도의 `@types` 패키지로 배포되기도 한다. 둘 다 없다면 선언 파일을 직접 작성해야 한다.

#### 번들된 타입

- 사용 중인 라이브러리가 npm 패키지로 게시된 경우 → 배포물에 이미 타입 선언 파일이 포함되어 있을 수 있음
  - 프로젝트 문서를 읽거나, 패키지를 가져와서 TypeScript가 자동으로 타입을 찾는지 확인
- 패키지에 타입 정의를 번들하려는 작성자는 [타입 정의 번들하기](https://www.typescriptlang.org/docs/handbook/declaration-files/publishing.html#including-declarations-in-your-npm-package) 가이드 참고

#### DefinitelyTyped / `@types`

- [DefinitelyTyped 저장소](https://github.com/DefinitelyTyped/DefinitelyTyped/): 라이브러리 수천 개의 선언 파일을 모아 둔 중앙 저장소
  - 널리 사용되는 라이브러리는 대부분 DefinitelyTyped에서 선언 파일 제공
- DefinitelyTyped의 정의는 npm의 `@types` 범위 아래에 자동으로 게시됨
  - 타입 패키지 이름 = 항상 기본 패키지 자체의 이름과 동일
  - 예: `react` npm 패키지를 설치했다면 다음을 실행하여 해당 타입 설치 가능

```sh
npm install --save-dev @types/react
```

- TypeScript는 `node_modules/@types` 아래의 타입 정의를 자동으로 탐색 → 설치 외에 다른 단계 불필요

#### 자체 정의

- 드물지만 라이브러리가 자체 타입을 번들하지 않았고 DefinitelyTyped에도 정의가 없는 경우 → 선언 파일을 직접 작성 가능
  - 가이드는 부록 [선언 파일 작성하기](https://www.typescriptlang.org/docs/handbook/declaration-files/introduction.html) 참조
- 선언 파일을 작성하지 않고 특정 모듈의 경고를 끄고 싶다면 → 프로젝트의 `.d.ts` 파일에 빈 선언을 넣어 모듈을 타입 `any`로 빠르게 선언 가능
  - 예: `some-untyped-module`이라는 모듈을 정의 없이 사용하고 싶다면 다음을 작성

```ts
declare module "some-untyped-module";
```

## 소개

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/introduction.html

- 선언 파일 섹션: 고품질의 TypeScript 선언 파일(Declaration File)을 작성하는 방법을 안내
  - 시작 전제조건: TypeScript 언어에 대한 기본적인 친숙함
- 아직 읽지 않았다면 [TypeScript 핸드북](https://www.typescriptlang.org/docs/handbook/2/basic-types.html)을 읽고 기본 개념, 특히 타입과 모듈에 익숙해질 것
- .d.ts 파일의 작동 방식을 배우는 가장 흔한 이유는 타입이 없는 npm 패키지에 타입을 추가하기 위해서임 → 이 경우 [모듈 .d.ts](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-d-ts.html)로 바로 이동 가능

- 선언 파일 섹션은 다음 섹션들로 구성됨

### [선언 참조](https://www.typescriptlang.org/docs/handbook/declaration-files/by-example.html)

- 대상 라이브러리의 예제만 참고해 선언 파일을 작성해야 하는 상황이 흔함
- [선언 참조](https://www.typescriptlang.org/docs/handbook/declaration-files/by-example.html) 섹션: 여러 일반적인 API 패턴과 각 패턴의 선언 작성법을 제시
  - 대상: TypeScript의 모든 언어 구조에 아직 익숙하지 않을 수 있는 초보자

### [라이브러리 구조](https://www.typescriptlang.org/docs/handbook/declaration-files/library-structures.html)

- [라이브러리 구조](https://www.typescriptlang.org/docs/handbook/declaration-files/library-structures.html) 가이드: 일반적인 라이브러리 형식을 이해하고 형식별로 적절한 선언 파일을 작성하는 방법을 안내
  - 기존 파일을 편집하는 경우에는 읽을 필요 없음
  - 새 선언 파일을 작성한다면 라이브러리 형식이 선언 파일 작성에 미치는 영향을 이해하기 위해 읽는 것을 강력히 권장
- 템플릿 섹션에서 새 파일을 작성할 때 출발점으로 쓸 수 있는 여러 선언 파일 확인 가능 → 구조를 이미 안다면 사이드바의 d.ts 템플릿 섹션 참조

### [해야 할 것과 하지 말아야 할 것](https://www.typescriptlang.org/docs/handbook/declaration-files/do-s-and-don-ts.html)

- 선언 파일에서 흔히 하는 실수 중 상당수는 쉽게 피할 수 있음
- [해야 할 것과 하지 말아야 할 것](https://www.typescriptlang.org/docs/handbook/declaration-files/do-s-and-don-ts.html) 섹션: 일반적인 오류를 식별하고 감지, 수정 방법을 설명
  - 일반적인 실수를 피하기 위해 모든 사람이 읽어야 함

### [심층 분석](https://www.typescriptlang.org/docs/handbook/declaration-files/deep-dive.html)

- 선언 파일이 내부적으로 작동하는 방식에 관심 있는 숙련된 작성자를 위한 섹션
- [심층 분석](https://www.typescriptlang.org/docs/handbook/declaration-files/deep-dive.html): 선언 작성의 고급 개념을 설명하고 이를 활용해 더 깔끔하고 직관적인 선언 파일을 만드는 방법을 제시

### [npm에 배포하기](https://www.typescriptlang.org/docs/handbook/declaration-files/publishing.html)

- [배포](https://www.typescriptlang.org/docs/handbook/declaration-files/publishing.html) 섹션: 선언 파일을 npm 패키지에 배포하는 방법과 종속 패키지 관리 방법을 설명

### [선언 파일 찾기 및 설치하기](https://www.typescriptlang.org/docs/handbook/declaration-files/consumption.html)

- JavaScript 라이브러리 사용자 대상
- [사용](https://www.typescriptlang.org/docs/handbook/declaration-files/consumption.html) 섹션: 해당 선언 파일을 찾고 설치하는 간단한 절차 제공

## 선언 참조

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/by-example.html

다음 예제는 API 문서와 사용 코드를 먼저 보여 주고, 그 형태를 선언 파일로 표현하는 방법을 설명한다. 객체의 속성부터 시작해 점차 복잡한 API를 다룬다.

### 속성을 가진 객체

- 문서

> 전역 변수 `myLib`는 인사말을 생성하는 `makeGreeting` 함수와 지금까지 만들어진 인사말의 수를 나타내는 `numberOfGreetings` 속성이 있습니다.

- 코드

```ts
let result = myLib.makeGreeting("hello, world");
console.log("The computed greeting is:" + result);

let count = myLib.numberOfGreetings;
```

- 선언

- `declare namespace`를 사용하여 점 표기법으로 접근하는 타입이나 값을 설명

```ts
declare namespace myLib {
  function makeGreeting(s: string): string;
  let numberOfGreetings: number;
}
```

### 오버로드된 함수

- 문서

- `getWidget` 함수: 숫자를 받아 Widget을 반환하거나, 문자열을 받아 Widget 배열을 반환

- 코드

```ts
let x: Widget = getWidget(43);

let arr: Widget[] = getWidget("all of them");
```

- 선언

```ts
declare function getWidget(n: number): Widget;
declare function getWidget(s: string): Widget[];
```

### 재사용 가능한 타입 (인터페이스)

- 문서

> 인사말을 지정할 때, `GreetingSettings` 객체를 전달해야 합니다.

> 이 객체는 다음 속성을 가집니다:

>

> 1 - greeting: 필수 문자열

>

> 2 - duration: 선택적 시간 길이 (밀리초)

>

> 3 - color: 선택적 문자열, 예: '#ff00ff'

- 코드

```ts
greet({
  greeting: "hello world",
  duration: 4000
});
```

- 선언

- `interface`를 사용하여 속성을 가진 타입을 정의

```ts
interface GreetingSettings {
  greeting: string;
  duration?: number;
  color?: string;
}

declare function greet(setting: GreetingSettings): void;
```

### 재사용 가능한 타입 (타입 별칭)

- 문서

> 인사말이 예상되는 곳 어디서나, `string`, `string`을 반환하는 함수, 또는 `Greeter` 인스턴스를 제공할 수 있습니다.

- 코드

```ts
function getGreeting() {
  return "howdy";
}
class MyGreeter extends Greeter {}

greet("hello");
greet(getGreeting);
greet(new MyGreeter());
```

- 선언

- 타입 별칭을 사용하여 타입에 대한 약어를 만들 수 있음

```ts
type GreetingLike = string | (() => string) | MyGreeter;

declare function greet(g: GreetingLike): void;
```

### 타입 구성하기

- 문서

> `greeter` 객체는 파일에 로그를 남기거나 알림을 표시할 수 있습니다.

> `.log(...)`에 LogOptions을 제공하고 `.alert(...)`에 alert 옵션을 제공할 수 있습니다.

- 코드

```ts
const g = new Greeter("Hello");
g.log({ verbose: true });
g.alert({ modal: false, title: "Current Greeting" });
```

- 선언

- 네임스페이스를 사용하여 타입을 구성

```ts
declare namespace GreetingLib {
  interface LogOptions {
    verbose?: boolean;
  }
  interface AlertOptions {
    modal: boolean;
    title?: string;
    color?: string;
  }
}
```

- 하나의 선언에서 중첩된 네임스페이스도 만들 수 있음

```ts
declare namespace GreetingLib.Options {
  // GreetingLib.Options.Log를 통해 참조
  interface Log {
    verbose?: boolean;
  }
  interface Alert {
    modal: boolean;
    title?: string;
    color?: string;
  }
}
```

### 클래스

- 문서

> `Greeter` 객체를 인스턴스화하여 greeter를 만들거나, 이를 확장하여 커스텀 greeter를 만들 수 있습니다.

- 코드

```ts
const myGreeter = new Greeter("hello, world");
myGreeter.greeting = "howdy";
myGreeter.showGreeting();

class SpecialGreeter extends Greeter {
  constructor() {
    super("Very special greetings");
  }
}
```

- 선언

- `declare class`를 사용하여 클래스 또는 클래스와 유사한 객체를 설명
  - 클래스는 생성자뿐만 아니라 속성과 메서드를 가질 수 있음

```ts
declare class Greeter {
  constructor(greeting: string);

  greeting: string;
  showGreeting(): void;
}
```

### 전역 변수

- 문서

> 전역 변수 `foo`는 현재 존재하는 위젯의 수를 포함합니다.

- 코드

```ts
console.log("Half the number of widgets is " + foo / 2);
```

- 선언

- `declare var`를 사용하여 변수를 선언
  - 변수가 읽기 전용인 경우 `declare const` 사용 가능
  - 변수가 블록 스코프인 경우 `declare let` 사용 가능

```ts
/** 현재 존재하는 위젯의 수 */
declare var foo: number;
```

### 전역 함수

- 문서

> 사용자에게 인사말을 표시하기 위해 문자열과 함께 `greet` 함수를 호출할 수 있습니다.

- 코드

```ts
greet("hello, world");
```

- 선언

- `declare function`을 사용하여 함수를 선언

```ts
declare function greet(greeting: string): void;
```

## 라이브러리 구조

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/library-structures.html

- 선언 파일의 구조는 라이브러리를 사용하는 방식에 따라 달라짐
  - JavaScript에서 라이브러리를 제공하는 방법이 다양 → 그에 맞게 선언 파일을 작성해야 함
- 이 가이드는 일반적인 라이브러리 패턴을 식별하는 방법과 해당 패턴에 대응하는 선언 파일 작성법을 다룸
- 주요 라이브러리 구조 패턴마다 [템플릿](https://www.typescriptlang.org/docs/handbook/declaration-files/templates.html) 섹션에 해당 파일이 있음 → 이 템플릿으로 시작하면 더 빠르게 진행 가능

### 라이브러리 종류 식별하기

- TypeScript 선언 파일이 나타낼 수 있는 라이브러리의 종류별로 사용법과 작성 방식, 실제 라이브러리 예시를 간략히 제시
- 라이브러리의 구조를 식별하는 것이 선언 파일 작성의 첫 번째 단계
  - 사용법과 코드를 각각 기준으로 구조를 식별하는 힌트 제공
  - 라이브러리의 문서와 구성에 따라 둘 중 하나가 더 쉬울 수 있음 → 더 편한 쪽을 사용 권장

#### 무엇을 찾아야 하나요?

- 타입을 작성하려는 라이브러리를 살펴볼 때 자문할 질문
  - 1\. 라이브러리를 어떻게 얻는가 → 예: npm을 통해서만 얻을 수 있는지, CDN에서만 얻을 수 있는지
  - 2\. 어떻게 가져오는가 → 전역 객체를 추가하는지, `require` 또는 `import`/`export` 문을 사용하는지

#### 다양한 유형의 라이브러리를 위한 작은 샘플

#### 모듈 라이브러리

- 거의 모든 최신 Node.js 라이브러리는 모듈 계열에 속함
  - 이러한 유형의 라이브러리는 모듈 로더가 있는 JS 환경에서만 작동
  - 예: `express`는 Node.js에서만 작동하며 CommonJS `require` 함수로 로드해야 함
- ECMAScript 2015(ES2015, ECMAScript 6, ES6으로도 알려짐), CommonJS, RequireJS는 모듈을 가져오는 개념이 유사
  - 예: JavaScript CommonJS(Node.js)에서는 다음과 같이 작성

```js
var fs = require("fs");
```

- TypeScript나 ES6에서는 `import` 키워드가 같은 목적을 수행

```ts
import * as fs from "fs";
```

- 모듈 라이브러리의 문서에는 일반적으로 다음 중 하나가 나옴

```js
var someLib = require("someLib");
```

- 또는

```js
define(..., ['someLib'], function(someLib) {

});
```

- 전역 모듈과 마찬가지로 [UMD](#umd) 모듈의 문서에서도 이러한 예제를 볼 수 있음 → 코드나 문서 확인 필요

- 코드에서 모듈 라이브러리 식별하기

  - 모듈 라이브러리는 일반적으로 다음 중 적어도 일부를 포함
    - `require` 또는 `define`을 조건 없이 호출
    - `import * as a from 'b';` 또는 `export c;`와 같은 선언
    - `exports` 또는 `module.exports`에 할당
  - 드물게 다음을 포함
    - `window` 또는 `global`의 속성에 할당

- 모듈을 위한 템플릿

  - 모듈을 위해 네 가지 템플릿 사용 가능: [`module.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-d-ts.html), [`module-class.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-class-d-ts.html), [`module-function.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-function-d-ts.html), [`module-plugin.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-plugin-d-ts.html)
  - 먼저 [`module.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-d-ts.html)를 읽고 전체 작동 개요를 파악
  - 모듈이 함수처럼 호출될 수 있는 경우 [`module-function.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-function-d-ts.html) 템플릿 사용

  ```js
  const x = require("foo");
  // 참고: 'x'를 함수로 호출
  const y = x(42);
  ```

  - 모듈을 `new`로 생성할 수 있는 경우 [`module-class.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-class-d-ts.html) 템플릿 사용

  ```js
  const x = require("bar");
  // 참고: 가져온 변수에 'new' 연산자 사용
  const y = new x("hello");
  ```

  - 가져올 때 다른 모듈을 변경하는 모듈인 경우 [`module-plugin.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-plugin-d-ts.html) 템플릿 사용

  ```js
  const jest = require("jest");
  require("jest-matchers-files");
  ```

#### 전역 라이브러리

- 전역 라이브러리: 전역 스코프에서 접근할 수 있는 라이브러리 (어떤 형태의 `import`도 사용하지 않음)
  - 많은 라이브러리가 하나 이상의 전역 변수를 노출
  - 예: [jQuery](https://jquery.com/)는 `$` 변수를 참조하기만 하면 사용 가능

```ts
$(() => {
  console.log("hello!");
});
```

- 전역 라이브러리의 문서에는 일반적으로 HTML script 태그로 라이브러리를 사용하는 방법이 나옴

```html
<script src="http://a.great.cdn.for/someLib.js"></script>
```

전역으로 접근하는 인기 라이브러리 중 상당수는 아래에서 다룰 UMD 방식으로 작성되어 있다. 사용 문서만으로는 순수 전역 라이브러리와 구분하기 어려우므로, 전역 선언 파일을 작성하기 전에 UMD 지원 여부를 확인해야 한다.

- 코드에서 전역 라이브러리 식별하기

  - 전역 라이브러리 코드는 일반적으로 매우 간단함
    - 전역 "Hello, world" 라이브러리 예시

  ```js
  function createGreeting(s) {
    return "Hello, " + s;
  }
  ```

  - 또는

  ```js
  // 웹
  window.createGreeting = function (s) {
    return "Hello, " + s;
  };

  // Node
  global.createGreeting = function (s) {
    return "Hello, " + s;
  };

  // 잠재적으로 모든 런타임
  globalThis.createGreeting = function (s) {
    return "Hello, " + s;
  };
  ```

  - 전역 라이브러리의 코드를 볼 때 일반적으로 다음을 확인 가능
    - 최상위 `var` 문 또는 `function` 선언
    - `window.someName`에 하나 이상 할당
    - `document`나 `window`와 같은 DOM 프리미티브가 존재한다고 가정하는 코드
  - 다음은 볼 수 없음
    - `require`나 `define`과 같은 모듈 로더의 확인 또는 사용
    - `var fs = require("fs");` 형태의 CommonJS/Node.js 스타일 가져오기
    - `define(...)` 호출
    - 라이브러리를 `require`하거나 import하는 방법을 설명하는 문서

- 전역 라이브러리 예시

  - 전역 라이브러리는 대개 UMD 라이브러리로 쉽게 전환 가능 → 인기 있는 라이브러리 중 전역 스타일로 작성된 것은 거의 없음
  - 다만 작으면서 DOM이 필요한(또는 종속성이 없는) 라이브러리는 여전히 전역일 수 있음

- 전역 라이브러리 템플릿

  - 템플릿 파일 [`global.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/global-d-ts.html)는 예시 라이브러리 `myLib`를 정의
    - ["이름 충돌 방지" 각주](#이름-충돌-방지) 필독

<a id="umd"></a>

#### UMD

- UMD 모듈: import로 가져와 모듈로 사용하거나, 모듈 로더가 없는 환경에서는 전역으로 사용할 수 있는 모듈
  - [Moment.js](https://momentjs.com/)와 같은 많은 인기 있는 라이브러리가 이 방식으로 작성
  - 예: Node.js에서 또는 RequireJS를 사용할 때 다음과 같이 작성

```ts
import moment = require("moment");
console.log(moment.format());
```

- 반면 바닐라 브라우저 환경에서는 다음과 같이 작성

```js
console.log(moment.format());
```

- UMD 라이브러리 식별하기

  - [UMD 모듈](https://github.com/umdjs/umd)은 모듈 로더 환경의 존재를 확인 → 쉽게 발견할 수 있는 패턴

  ```js
  (function (root, factory) {
      if (typeof define === "function" && define.amd) {
          define(["libName"], factory);
      } else if (typeof module === "object" && module.exports) {
          module.exports = factory(require("libName"));
      } else {
          root.returnExports = factory(root.libName);
      }
  }(this, function (b) {
  ```

  - 라이브러리 코드에서, 특히 파일 상단에서 `typeof define`, `typeof window`, `typeof module`을 검사한다면 → 거의 항상 UMD 라이브러리
  - UMD 라이브러리의 문서는 흔히 `require`를 보여주는 "Node.js에서 사용하기" 예제와 `<script>` 태그를 사용하는 "브라우저에서 사용하기" 예제를 함께 제시

- UMD 라이브러리 예시

  - 대부분의 인기 있는 라이브러리는 이제 UMD 패키지로 제공 (예: [jQuery](https://jquery.com/), [Moment.js](https://momentjs.com/), [lodash](https://lodash.com/))

- 템플릿

  - [`module-plugin.d.ts`](https://www.typescriptlang.org/docs/handbook/declaration-files/templates/module-plugin-d-ts.html) 템플릿 사용

### 종속성 사용하기

- 선언 파일에서 종속성을 가져오는 방법은 라이브러리가 종속된 대상의 종류에 따라 다름

#### 전역 라이브러리에 대한 종속성

- 라이브러리가 전역 라이브러리에 종속된 경우 → `/// <reference types="..." />` 지시문 사용

```ts
/// <reference types="someLib" />

function getThing(): someLib.thing;
```

#### 모듈에 대한 종속성

- 라이브러리가 모듈에 종속된 경우 → `import` 문 사용

```ts
import * as moment from "moment";

function getThing(): moment;
```

#### UMD 라이브러리에 대한 종속성

- 전역 라이브러리에서

  - 전역 라이브러리가 UMD 모듈에 종속된 경우 → `/// <reference types` 지시문 사용

  ```ts
  /// <reference types="moment" />

  function getThing(): moment;
  ```

- 모듈 또는 UMD 라이브러리에서

  - 모듈 또는 UMD 라이브러리가 UMD 라이브러리에 종속된 경우 → `import` 문 사용

  ```ts
  import * as someLib from "someLib";
  ```

  - UMD 라이브러리에 대한 종속성을 선언하기 위해 `/// <reference` 지시문 사용 금지

### 각주

<a id="이름-충돌-방지"></a>

#### 이름 충돌 방지

전역 선언 파일에서 여러 타입을 전역 스코프에 바로 정의하면 다른 선언 파일의 이름과 충돌할 수 있다. 이를 피하려면 라이브러리의 전역 변수 이름을 네임스페이스로 사용해 타입을 묶는다. 예를 들어 전역 값 `cats`를 제공하는 라이브러리는 다음처럼 선언한다.

```ts
declare namespace cats {
  interface KittySettings {}
}
```

- 다음처럼 작성 금지

```ts
// 최상위 레벨에서
interface CatsKittySettings {}
```

- 이 지침을 따르면 선언 파일 사용자의 코드를 깨뜨리지 않고 라이브러리를 UMD로 전환 가능

#### 모듈 호출 시그니처에 대한 ES6의 영향

- Express 등 인기 있는 라이브러리 다수는 가져온 값을 함수로 바로 호출할 수 있게 제공
  - 예: 일반적인 Express 사용법

```ts
import exp = require("express");
var app = exp();
```

- ES6 호환 모듈 로더에서 최상위 객체(여기서는 `exp`로 가져온 객체)는 속성만 가질 수 있음 → 최상위 모듈 객체는 절대로 호출할 수 없음
- 가장 일반적인 해결책: 호출 가능/생성 가능 객체를 `default` 내보내기로 정의
  - 모듈 로더는 일반적으로 이 상황을 자동으로 감지하고 최상위 객체를 `default` 내보내기로 대체
  - tsconfig.json에 [`"esModuleInterop": true`](https://www.typescriptlang.org/tsconfig/#esModuleInterop)가 있으면 TypeScript가 이를 처리

## 해야 할 것과 하지 말아야 할 것

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/do-s-and-don-ts.html

### 일반 타입

#### `Number`, `String`, `Boolean`, `Symbol`, `Object`

- 하지 말 것: `Number`, `String`, `Boolean`, `Symbol`, `Object` 타입을 절대 사용하지 않음
  - 이 타입들은 JavaScript 코드에서 제대로 쓰이는 일이 거의 없는 비원시 박스 객체를 나타냄

```ts
/* 잘못됨 */
function reverse(s: String): String;
```

- 권장: `number`, `string`, `boolean`, `symbol` 타입을 사용

```ts
/* 올바름 */
function reverse(s: string): string;
```

- `Object` 대신 비원시 `object` 타입([TypeScript 2.2에서 추가됨](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-2.html#object-type)) 사용

#### 제네릭

- 하지 말 것: 타입 매개변수를 사용하지 않는 제네릭 타입을 만들지 않음
  - 자세한 내용은 [TypeScript FAQ 페이지](https://github.com/Microsoft/TypeScript/wiki/FAQ#why-doesnt-type-inference-work-on-this-interface-interface-foot--) 참조

#### any

- 하지 말 것: JavaScript 프로젝트를 TypeScript로 마이그레이션하는 과정이 아니라면 `any`를 타입으로 사용하지 않음
  - 컴파일러는 사실상 `any`를 "이것의 타입 검사를 꺼주세요"로 취급 → 변수를 사용하는 모든 곳에 `@ts-ignore` 주석을 넣는 것과 비슷
  - JavaScript 프로젝트를 TypeScript로 처음 마이그레이션할 때 아직 마이그레이션하지 않은 것들의 타입을 `any`로 설정하면 유용
  - 하지만 전체가 TypeScript인 프로젝트에서는 `any`를 사용하는 모든 부분의 타입 검사를 끄는 것과 같음
- 어떤 타입을 받아야 하는지 모르거나, 값을 다루지 않고 그대로 전달하기만 해서 무엇이든 받고 싶은 경우 → [`unknown`](https://www.typescriptlang.org/play/#example/unknown-and-never) 사용

### 콜백 타입

#### 콜백의 반환 타입

- 하지 말 것: 값이 무시될 콜백에 대해 반환 타입 `any` 사용 금지

```ts
/* 잘못됨 */
function fn(x: () => any) {
  x();
}
```

- 권장: 값이 무시될 콜백에 대해 반환 타입 `void` 사용

```ts
/* 올바름 */
function fn(x: () => void) {
  x();
}
```

- 이유: `void`가 더 안전 → `x`의 반환 값을 검사 없이 실수로 사용하는 것을 방지

```ts
function fn(x: () => void) {
  var k = x(); // 다른 것을 하려고 했지만 실수!
  k.doSomething(); // 오류, 하지만 반환 타입이 'any'였다면 괜찮았을 것
}
```

#### 콜백의 선택적 매개변수

- 하지 말 것: 정말로 의도한 것이 아니라면 콜백에서 선택적 매개변수 사용 금지

```ts
/* 잘못됨 */
interface Fetcher {
  getObject(done: (data: unknown, elapsedTime?: number) => void): void;
}
```

위 선언은 `done`이 인수 1개 또는 2개로 호출될 수 있다는 뜻이다. 콜백에서 `elapsedTime`을 사용하지 않아도 된다는 의도였다면 매개변수를 선택적으로 만들 필요가 없다. 매개변수가 더 적은 콜백을 전달하는 것은 이미 허용되기 때문이다.

- 권장: 콜백 매개변수를 비선택적으로 작성

```ts
/* 올바름 */
interface Fetcher {
  getObject(done: (data: unknown, elapsedTime: number) => void): void;
}
```

#### 오버로드와 콜백

- 하지 말 것: 콜백 매개변수 개수만 다른 별도의 오버로드 작성 금지

```ts
/* 잘못됨 */
declare function beforeAll(action: () => void, timeout?: number): void;
declare function beforeAll(
  action: (done: DoneFn) => void,
  timeout?: number
): void;
```

- 권장: 최대 매개변수 개수를 사용하는 단일 오버로드 작성

```ts
/* 올바름 */
declare function beforeAll(
  action: (done: DoneFn) => void,
  timeout?: number
): void;
```

- 이유: 콜백은 언제나 매개변수를 무시할 수 있음 → 더 짧은 오버로드가 불필요
  - 더 짧은 콜백을 먼저 제공하면 타입이 잘못 지정된 함수도 첫 번째 오버로드와 일치해 전달될 수 있음

### 함수 오버로드

#### 순서

- 하지 말 것: 더 구체적인 오버로드보다 더 일반적인 오버로드를 앞에 두지 않음

```ts
/* 잘못됨 */
declare function fn(x: unknown): unknown;
declare function fn(x: HTMLElement): number;
declare function fn(x: HTMLDivElement): string;

var myElem: HTMLDivElement;
var x = fn(myElem); // x: unknown, 뭐라고?
```

- 권장: 더 구체적인 시그니처를 더 일반적인 시그니처 앞에 두어 오버로드를 정렬

```ts
/* 올바름 */
declare function fn(x: HTMLDivElement): string;
declare function fn(x: HTMLElement): number;
declare function fn(x: unknown): unknown;

var myElem: HTMLDivElement;
var x = fn(myElem); // x: string, :)
```

TypeScript는 함수 호출과 처음 일치하는 오버로드를 선택한다. 따라서 더 일반적인 시그니처를 앞에 두면 뒤의 구체적인 시그니처에 도달하기 전에 선택이 끝나, 의도한 반환 타입을 얻을 수 없다.

#### 선택적 매개변수 사용

- 하지 말 것: 후행 매개변수만 다른 여러 오버로드 작성 금지

```ts
/* 잘못됨 */
interface Example {
  diff(one: string): number;
  diff(one: string, two: string): number;
  diff(one: string, two: string, three: boolean): number;
}
```

- 권장: 가능한 경우 선택적 매개변수 사용

```ts
/* 올바름 */
interface Example {
  diff(one: string, two?: string, three?: boolean): number;
}
```

- 모든 오버로드의 반환 타입이 같을 때만 이렇게 합칠 수 있음
- 이유는 두 가지
  - TypeScript는 대상의 시그니처 중 소스의 인수로 호출할 수 있는 것이 있는지 확인해 시그니처 호환성을 판단 → 추가 인수는 허용됨
    - 예: 이 코드의 버그는 시그니처를 선택적 매개변수로 올바르게 작성한 경우에만 드러남

```ts
function fn(x: (a: string, b: number, c: number) => void) {}
var x: Example;
// 오버로드로 작성된 경우, OK -- 첫 번째 오버로드 사용
// 선택적으로 작성된 경우, 올바르게 오류
fn(x.diff);
```

  - 두 번째 이유는 사용자가 TypeScript의 "엄격한 null 검사" 기능을 사용할 때
    - 지정되지 않은 매개변수는 JavaScript에서 `undefined`로 나타남 → 일반적으로 선택적 인수가 있는 함수에 명시적 `undefined`를 전달해도 무방
    - 예: 이 코드는 엄격한 null에서 OK여야 함

```ts
var x: Example;
// 오버로드로 작성된 경우, 'string'에 'undefined'를 전달하므로 잘못된 오류
// 선택적으로 작성된 경우, 올바르게 OK
x.diff("something", true ? undefined : "hour");
```

#### 유니온 타입 사용

- 하지 말 것: 하나의 인수 위치에서만 타입이 다른 오버로드 작성 금지

```ts
/* 잘못됨 */
interface Moment {
  utcOffset(): number;
  utcOffset(b: number): Moment;
  utcOffset(b: string): Moment;
}
```

- 권장: 가능한 경우 유니온 타입 사용

```ts
/* 올바름 */
interface Moment {
  utcOffset(): number;
  utcOffset(b: number | string): Moment;
}
```

- 여기서 `b`를 선택적으로 만들지 않은 것은 시그니처의 반환 타입이 다르기 때문
- 이유: 받은 값을 이 함수에 그대로 "통과"시키는 코드에 필요

```ts
function fn(x: string): Moment;
function fn(x: number): Moment;
function fn(x: number | string) {
  // 별도의 오버로드로 작성된 경우, 잘못된 오류
  // 유니온 타입으로 작성된 경우, 올바르게 OK
  return moment().utcOffset(x);
}
```

## 심층 분석

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/deep-dive.html

### 선언 파일 이론: 심층 분석

- 원하는 API 형태를 정확히 제공하도록 모듈을 구조화하는 것은 까다로울 수 있음
  - 예: `new`를 붙여 호출할 때와 그냥 호출할 때 다른 타입을 생성하고, 여러 명명된 타입을 계층 구조로 노출하며, 모듈 객체에 속성도 있는 모듈
- 이 가이드는 사용하기 편한 API를 노출하는 복잡한 선언 파일의 작성법을 설명
  - 옵션이 더 다양한 모듈(또는 UMD) 라이브러리에 초점

### 핵심 개념

- 아래의 핵심 개념을 이해하면 어떤 형태의 선언이든 만들 수 있음

#### 타입

- 타입을 만드는 선언
  - 타입 별칭 선언 (`type sn = number | string;`)
  - 인터페이스 선언 (`interface I { x: number[]; }`)
  - 클래스 선언 (`class C { }`)
  - 열거형 선언 (`enum E { A, B, C }`)
  - 타입을 참조하는 `import` 선언
- 이러한 선언 형식 각각은 새로운 타입 이름을 만듦

#### 값

- 값 = 표현식에서 참조할 수 있는 런타임 이름 (예: `let x = 5;`는 `x`라는 값을 만듦)
- 다음은 값을 만듦
  - `let`, `const`, `var` 선언
  - 값을 포함하는 `namespace` 또는 `module` 선언
  - `enum` 선언
  - `class` 선언
  - 값을 참조하는 `import` 선언
  - `function` 선언

#### 네임스페이스

- 타입은 네임스페이스에 존재할 수 있음
  - 예: `let x: A.B.C` 선언이 있다면 타입 `C`가 `A.B` 네임스페이스에서 온다고 표현
- 이 구별은 미묘하지만 중요 → 여기서 `A.B`가 반드시 타입이나 값은 아님

### 간단한 조합: 하나의 이름, 여러 의미

같은 이름 `A`도 사용 위치에 따라 타입, 값, 네임스페이스로 해석된다. 예를 들어 `let m: A.A = A;`에서 첫 번째 `A`는 네임스페이스, 두 번째는 그 안의 타입, 마지막은 값이다. 세 이름이 서로 다른 선언을 가리킬 수도 있다. 이 구분을 이용하면 관련된 타입과 값을 같은 이름으로 제공할 수 있다.

#### 내장 조합

- 예: `class`가 타입과 값 목록 모두에 나타남
  - `class C { }` 선언은 두 가지를 만듦: 클래스의 인스턴스 형태를 참조하는 타입 `C`와 클래스의 생성자 함수를 참조하는 값 `C`
  - 열거형 선언도 비슷하게 동작

#### 사용자 조합

- 모듈 파일 `foo.d.ts`를 작성했다고 가정

```ts
export var SomeVar: { a: SomeType };
export interface SomeType {
  count: number;
}
```

- 이를 사용

```ts
import * as foo from "./foo";
let x: foo.SomeType = foo.SomeVar.a;
console.log(x.count);
```

- 이 코드도 잘 작동하지만, `SomeType`과 `SomeVar`가 밀접하게 관련되어 있어 같은 이름을 붙이고 싶을 수 있음
  - 조합을 사용하면 서로 다른 두 객체(값과 타입)를 같은 이름 `Bar`로 표현 가능

```ts
export var Bar: { a: Bar };
export interface Bar {
  count: number;
}
```

- 사용하는 쪽에서는 구조 분해로 가져오기 좋음

```ts
import { Bar } from "./foo";
let x: Bar = Bar.a;
console.log(x.count);
```

- 여기서 `Bar`를 타입과 값 모두로 사용 → `Bar` 값을 `Bar` 타입으로 선언할 필요는 없었음 (이들은 독립적)

### 고급 조합

- 일부 종류의 선언은 여러 선언에 걸쳐 조합 가능
  - 예: `class C { }`와 `interface C { }`가 공존 가능 → 둘 다 `C` 타입에 속성을 추가
- 충돌을 만들지 않는 한 허용됨
  - 일반적인 경험 법칙: 값은 `namespace`로 선언되지 않는 한 같은 이름의 다른 값과 항상 충돌, 타입은 타입 별칭(`type s = string`)으로 선언된 경우 충돌, 네임스페이스는 절대 충돌하지 않음

#### `interface`를 사용한 추가

- 다른 `interface` 선언으로 `interface`에 멤버를 추가 가능

```ts
interface Foo {
  x: number;
}
// ... 다른 곳에서 ...
interface Foo {
  y: number;
}
let a: Foo = ...;
console.log(a.x + a.y); // OK
```

- 이것은 클래스에서도 작동

```ts
class Foo {
  x: number;
}
// ... 다른 곳에서 ...
interface Foo {
  y: number;
}
let a: Foo = ...;
console.log(a.x + a.y); // OK
```

- 인터페이스를 사용하여 타입 별칭(`type s = string;`)에 추가하는 것은 불가

#### `namespace`를 사용한 추가

- `namespace` 선언은 충돌을 만들지 않는 방식으로 새 타입, 값, 네임스페이스를 추가하는 데 사용 가능
- 예: 클래스에 정적 멤버를 추가

```ts
class C {}
// ... 다른 곳에서 ...
namespace C {
  export let x: number;
}
let y = C.x; // OK
```

- 위 예제에서 `C`의 정적 측면(생성자 함수)에 값을 추가
  - 값을 추가한 이유: 모든 값의 컨테이너는 또 다른 값이기 때문 (타입은 네임스페이스에 포함되고, 네임스페이스는 다른 네임스페이스에 포함됨)
- 클래스에 네임스페이스화된 타입을 추가할 수도 있음

```ts
class C {}
// ... 다른 곳에서 ...
namespace C {
  export interface D {}
}
let y: C.D; // OK
```

- 위 예제에서는 `namespace` 선언을 작성할 때까지 네임스페이스 `C`가 없었음
  - 네임스페이스 `C`는 클래스가 만든 값 `C`나 타입 `C`와 충돌하지 않음
- `namespace` 선언을 사용하여 다양한 병합을 수행 가능
  - 아래 예제는 그다지 현실적이지 않지만 여러 병합 동작을 보여줌

```ts
namespace X {
  export interface Y {}
  export class Z {}
}

// ... 다른 곳에서 ...
namespace X {
  export var Y: number;
  export namespace Z {
    export class C {}
  }
}
type X = string;
```

- 이 예제에서 첫 번째 블록은 다음 이름 의미를 만듦
  - 값 `X` (`namespace` 선언이 값 `Z`를 포함하므로)
  - 네임스페이스 `X` (`namespace` 선언이 타입 `Y`를 포함하므로)
  - `X` 네임스페이스 내의 타입 `Y`
  - `X` 네임스페이스 내의 타입 `Z` (클래스의 인스턴스 형태)
  - `X` 값의 속성인 값 `Z` (클래스의 생성자 함수)
- 두 번째 블록은 다음 이름 의미를 만듦
  - `X` 값의 속성인 값 `Y` (`number` 타입)
  - 네임스페이스 `Z`
  - `X` 값의 속성인 값 `Z`
  - `X.Z` 네임스페이스 내의 타입 `C`
  - `X.Z` 값의 속성인 값 `C`
  - 타입 `X`

## 배포하기

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/publishing.html

- 작성한 선언 파일을 npm에 배포하는 두 가지 주요 방법
  - 1\. npm 패키지와 함께 번들링
  - 2\. npm의 [@types 조직](https://www.npmjs.com/~types)에 배포
- 타입이 소스 코드에서 생성되는 경우 → 소스 코드와 함께 타입을 배포
  - TypeScript와 JavaScript 프로젝트 모두 [`declaration`](https://www.typescriptlang.org/tsconfig#declaration)을 통해 타입 생성 가능
- 그렇지 않으면 DefinitelyTyped에 타입을 제출하는 것을 권장
  - 이렇게 하면 npm의 `@types` 조직에 배포됨

### npm 패키지에 선언 포함하기

- 패키지에 메인 `.js` 파일이 있는 경우 → `package.json` 파일에 메인 선언 파일도 표시해야 함
  - `types` 속성이 번들된 선언 파일을 가리키도록 설정

```json
{
  "name": "awesome",
  "author": "Vandelay Industries",
  "version": "1.0.0",
  "main": "./lib/main.js",
  "types": "./lib/main.d.ts"
}
```

- `"typings"` 필드는 `types`와 동의어이며 사용 가능

### 의존성

- 모든 의존성은 npm이 관리
  - 의존하는 모든 선언 패키지가 `package.json`의 `"dependencies"` 섹션에 제대로 표시되어 있는지 확인 필요
- 예: Browserify와 TypeScript를 사용하는 패키지를 작성했다고 가정

```json
{
  "name": "browserify-typescript-extension",
  "author": "Vandelay Industries",
  "version": "1.0.0",
  "main": "./lib/main.js",
  "types": "./lib/main.d.ts",
  "dependencies": {
    "browserify": "latest",
    "@types/browserify": "latest",
    "typescript": "next"
  }
}
```

이 패키지는 `browserify`와 `typescript`에 의존한다. `browserify`는 선언 파일을 포함하지 않아 `@types/browserify`도 필요하지만, `typescript`는 선언 파일을 제공하므로 별도 타입 패키지가 필요 없다.

`browserify-typescript-extension`이 이 선언들을 노출하므로 패키지 사용자에게도 해당 의존성이 필요하다. 그래서 `"devDependencies"` 대신 `"dependencies"`에 넣어 함께 설치되도록 한다. 라이브러리로 사용되지 않을 명령줄 애플리케이션만 작성한다면 `devDependencies`를 사용한다.

### 주의 사항

#### `/// <reference path="..." />`

- 선언 파일에서 `/// <reference path="..." />` 사용 금지

```ts
/// <reference path="../typescript/lib/typescriptServices.d.ts" />
....
```

- 대신 `/// <reference types="..." />` 사용

```ts
/// <reference types="typescript" />
....
```

- 자세한 내용은 [의존성 사용하기](https://www.typescriptlang.org/docs/handbook/declaration-files/library-structures.html#consuming-dependencies) 섹션 다시 참조

#### 의존 선언 패키징

- 타입 정의가 다른 패키지에 의존하는 경우
  - 자신의 타입 정의와 합치지 말고 각각 별도 파일로 유지
  - 패키지에 선언을 복사하는 것도 금지
  - 의존하는 패키지가 선언 파일을 포함하지 않는다면 npm 타입 선언 패키지에 의존해야 함

### `typesVersions`를 사용한 버전 선택

- TypeScript는 읽을 파일을 찾으려고 `package.json`을 열 때 `typesVersions` 필드를 먼저 확인

- 폴더 리디렉션 (`*` 사용)

  - `typesVersions` 필드가 있는 `package.json` 예시

  ```json
  {
    "name": "package-name",
    "version": "1.0.0",
    "types": "./index.d.ts",
    "typesVersions": {
      ">=3.1": { "*": ["ts3.1/*"] }
    }
  }
  ```

  - 이 `package.json`을 읽은 TypeScript는 먼저 현재 TypeScript 버전을 확인
    - 3.1 이상이면 패키지를 기준으로 가져온 경로를 파악하고 패키지의 `ts3.1` 폴더에서 읽음
  - `{ "*": ["ts3.1/*"] }`는 [경로 매핑](https://www.typescriptlang.org/tsconfig#paths)과 똑같이 작동
  - 위의 예제에서 `"package-name"`을 가져오면 TypeScript 3.1은 `[...]/node_modules/package-name/ts3.1/index.d.ts`(및 다른 관련 경로)를 탐색
    - `package-name/foo`에서 가져오면 `[...]/node_modules/package-name/ts3.1/foo.d.ts` 및 `[...]/node_modules/package-name/ts3.1/foo/index.d.ts`를 탐색
  - `typesVersions`의 필드 중 현재 버전과 일치하는 것이 없으면 TypeScript는 `types` 필드로 폴백
    - 여기서 TypeScript 3.0 이하는 `[...]/node_modules/package-name/index.d.ts`로 리디렉션됨

- 파일 리디렉션

  - 한 번에 파일 하나의 해석 경로만 바꾸려면 → 정확한 파일 이름을 지정

  ```json
  {
    "name": "package-name",
    "version": "1.0.0",
    "types": "./index.d.ts",
    "typesVersions": {
      "<4.0": { "index.d.ts": ["index.v3.d.ts"] }
    }
  }
  ```

  - TypeScript 4.0 이상에서 `"package-name"`의 import는 `./index.d.ts`로 해결되고, 3.9 이하에서는 `"./index.v3.d.ts`로 해결됨
  - 리디렉션은 패키지의 외부 API에만 영향을 미침
    - 프로젝트 내의 import 해석은 `typesVersions`의 영향을 받지 않음
    - 예: 이전 예제에서 `import * as foo from "./index"`를 포함하는 `d.ts` 파일은 `index.v3.d.ts`가 아니라 여전히 `index.d.ts`에 매핑됨
    - 반면 다른 패키지에서 `import * as foo from "package-name"`를 사용하면 `index.v3.d.ts`를 가져옴

### 일치 동작

- TypeScript는 컴파일러와 언어의 버전이 일치하는지를 Node의 [semver 범위](https://github.com/npm/node-semver#ranges)로 판단

### 다중 필드

- `typesVersions`에는 필드를 여러 개 지정 가능
  - 각 필드 이름은 일치시킬 범위로 지정

```json
{
  "name": "package-name",
  "version": "1.0",
  "types": "./index.d.ts",
  "typesVersions": {
    ">=3.2": { "*": ["ts3.2/*"] },
    ">=3.1": { "*": ["ts3.1/*"] }
  }
}
```

버전 범위가 겹치면 선언 순서에 따라 적용되는 리디렉션이 달라진다. TypeScript 3.2 이상은 `>=3.2`와 `>=3.1`에 모두 해당하므로, 아래처럼 `>=3.1`을 먼저 두면 위 예제와 다른 경로를 선택한다.

```jsonc
{
  "name": "package-name",
  "version": "1.0",
  "types": "./index.d.ts",
  "typesVersions": {
    // 참고: 이것은 작동하지 않습니다!
    ">=3.1": { "*": ["ts3.1/*"] },
    ">=3.2": { "*": ["ts3.2/*"] }
  }
}
```

### [@types](https://www.npmjs.com/~types)에 배포하기

- [@types](https://www.npmjs.com/~types) 조직의 패키지는 [types-publisher 도구](https://github.com/microsoft/DefinitelyTyped-tools/tree/master/packages/publisher)를 사용하여 [DefinitelyTyped](https://github.com/DefinitelyTyped/DefinitelyTyped)에서 자동으로 배포됨
  - 선언을 @types 패키지로 배포하려면 [DefinitelyTyped](https://github.com/DefinitelyTyped/DefinitelyTyped)에 풀 리퀘스트 제출
  - [기여 가이드라인 페이지](https://definitelytyped.github.io/guides/contributing.html)에서 자세한 내용 확인 가능

## 사용하기

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-files/consumption.html

### 다운로드

- 타입 선언을 가져오는 데는 npm 외에 다른 도구 불필요
- 예: lodash와 같은 라이브러리의 선언을 가져오려면 다음 명령만 필요

```cmd
npm install --save-dev @types/lodash
```

- npm 패키지가 이미 [배포하기](https://www.typescriptlang.org/docs/handbook/declaration-files/publishing.html)에서 설명한 대로 선언 파일을 포함하고 있다면 → 해당 `@types` 패키지를 다운로드할 필요 없음

### 사용하기

- 이후 TypeScript 코드에서 lodash를 문제없이 사용 가능 (모듈과 전역 코드 모두에서 작동)
- 예: 타입 선언을 `npm install`한 후에는 import를 사용하여 작성 가능

```ts
import * as _ from "lodash";
_.padStart("Hello TypeScript!", 20, " ");
```

- 또는 모듈을 사용하지 않는 경우, 전역 변수 `_`를 그냥 사용 가능

```ts
_.padStart("Hello TypeScript!", 20, " ");
```

### 검색

- 대부분의 경우 타입 선언 패키지의 이름은 `npm`의 패키지 이름에 `@types/` 접두사를 붙인 것
  - 필요한 경우 [Yarn 패키지 검색](https://yarnpkg.com/)을 사용하여 원하는 라이브러리의 패키지를 찾을 수 있음

> 참고: 찾고 있는 선언 파일이 없는 경우, 언제든지 하나를 기여하고 다음에 찾는 개발자를 도울 수 있습니다. 자세한 내용은 DefinitelyTyped [기여 가이드라인 페이지](https://definitelytyped.org/guides/contributing.html)를 참조하세요.

## 타입 시스템 레퍼런스: 추론, 호환성, 유틸리티 타입, 선언 병합, 트리플 슬래시

## 타입 추론 (Type Inference)

> **원문:** https://www.typescriptlang.org/docs/handbook/type-inference.html

- TypeScript는 명시적인 타입 주석이 없는 여러 위치에서 타입 추론으로 타입 정보를 제공
  - 예: 다음 코드에서

```ts
let x = 3;
// 타입: x: number
```

- `x` 변수의 타입은 `number`로 추론됨
  - 이러한 종류의 추론은 변수와 멤버를 초기화하고, 매개변수 기본값을 설정하고, 함수 반환 타입을 결정할 때 발생
- 대부분의 경우 타입 추론은 간단하며, 다음 섹션에서는 주의할 만한 세부 동작을 다룸

### 최적 공통 타입

- 여러 표현식에서 타입을 추론할 때 → 해당 표현식들의 타입으로 "최적 공통 타입"을 계산

```ts
let x = [0, 1, null];
// 타입: x: (number | null)[]
```

- 위 예제에서 `x`의 타입을 추론하려면 각 배열 요소의 타입을 고려해야 함
  - 배열 타입의 후보는 `number`와 `null` 두 가지
  - 최적 공통 타입 알고리즘은 각 후보 타입을 고려하고 다른 모든 후보와 호환되는 타입을 선택
- 최적 공통 타입은 제공된 후보 타입에서만 선택하므로, 후보들이 공통 구조를 공유해도 그중에 모든 후보의 슈퍼 타입이 없는 경우가 있음

```ts
// 컴파일러 설정: strict: false
class Animal {}
class Rhino extends Animal {
  hasHorn: true;
}
class Elephant extends Animal {
  hasTrunk: true;
}
class Snake extends Animal {
  hasLegs: false;
}
let zoo = [new Rhino(), new Elephant(), new Snake()];
// 타입: zoo: (Rhino | Elephant | Snake)[]
```

`zoo`를 `Animal[]`로 사용하고 싶어도, 배열에 `Animal` 타입의 객체가 직접 들어 있지 않아 공통 타입 후보로 선택되지 않는다. 모든 후보를 포함하는 타입을 사용하려면 아래처럼 명시적으로 지정한다.

```ts
// 컴파일러 설정: strict: false
class Animal {}
class Rhino extends Animal {
  hasHorn: true;
}
class Elephant extends Animal {
  hasTrunk: true;
}
class Snake extends Animal {
  hasLegs: false;
}
let zoo: Animal[] = [new Rhino(), new Elephant(), new Snake()];
// 타입: zoo: Animal[]
```

- 최적 공통 타입을 찾을 수 없으면 유니온 배열 타입 `(Rhino | Elephant | Snake)[]`로 추론

### 컨텍스트적 타이핑

- TypeScript의 타입 추론은 일부 경우에 "반대 방향"으로도 작동 → "컨텍스트적 타이핑"
  - 표현식이 놓인 위치에서 그 타입을 알 수 있을 때 발생

```ts
// 오류: mouseEvent에 kangaroo 속성이 없다.
window.onmousedown = function (mouseEvent) {
  console.log(mouseEvent.button);
  console.log(mouseEvent.kangaroo);
};
```

`window`의 타입에는 이미 `onmousedown`이 선언되어 있다. TypeScript는 그 선언을 기준으로 할당되는 함수 표현식과 매개변수 `mouseEvent`의 [타입](https://developer.mozilla.org/docs/Web/API/MouseEvent)을 추론한다. 그 결과 `button`은 사용할 수 있지만 `kangaroo`는 없다는 것을 알 수 있다.

```ts
// 'window'라는 전역 변수가 있음을 선언합니다
declare var window: Window & typeof globalThis;

// 이것은 (단순화되어) 다음과 같이 선언됩니다:
interface Window extends GlobalEventHandlers {
  // ...
}

// 많은 알려진 핸들러 이벤트를 정의합니다
interface GlobalEventHandlers {
  onmousedown: ((this: GlobalEventHandlers, ev: MouseEvent) => any) | null;
  // ...
}
```

- TypeScript는 다른 컨텍스트에서도 타입을 추론

```ts
// 오류: uiEvent에 button 속성이 없다.
window.onscroll = function (uiEvent) {
  console.log(uiEvent.button);
};
```

- 위의 함수가 `Window.onscroll`에 할당되므로 TypeScript는 `uiEvent`가 이전 예제의 [MouseEvent](https://developer.mozilla.org/docs/Web/API/MouseEvent)가 아닌 [UIEvent](https://developer.mozilla.org/docs/Web/API/UIEvent)임을 인지
  - `UIEvent` 객체에는 `button` 속성이 없으므로 TypeScript가 오류를 발생
- 이 함수가 컨텍스트적으로 타입이 지정된 위치에 없었다면, 함수의 인수는 암시적으로 `any` 타입을 가지며 오류 미발생 ([`noImplicitAny`](https://www.typescriptlang.org/tsconfig#noImplicitAny) 옵션을 사용하지 않는 한)

```ts
// 컴파일러 설정: noImplicitAny: false
const handler = function (uiEvent) {
  console.log(uiEvent.button); // <- OK
};
```

- 함수의 인수에 명시적으로 타입 정보를 제공하여 컨텍스트적 타입을 재정의할 수도 있음

```ts
window.onscroll = function (uiEvent: any) {
  console.log(uiEvent.button); // <- 이제 오류가 없습니다
};
```

- 다만 `uiEvent`에 `button`이라는 속성이 없으므로 이 코드는 `undefined`를 로깅
- 컨텍스트적 타이핑은 많은 경우에 적용
  - 일반적인 경우: 함수 호출에 대한 인수, 할당의 오른쪽, 타입 단언, 객체 및 배열 리터럴의 멤버, 반환 문
  - 컨텍스트적 타입은 최적 공통 타입에서 후보 타입으로도 작동

```ts
// 컴파일러 설정: strict: false
class Animal {}
class Rhino extends Animal {
  hasHorn: true;
}
class Elephant extends Animal {
  hasTrunk: true;
}
class Snake extends Animal {
  hasLegs: false;
}
function createZoo(): Animal[] {
  return [new Rhino(), new Elephant(), new Snake()];
}
```

- 이 예제에서 최적 공통 타입의 후보는 네 가지: `Animal`, `Rhino`, `Elephant`, `Snake`
  - 최적 공통 타입 알고리즘은 이 중 `Animal`을 선택

## 타입 호환성 (Type Compatibility)

> **원문:** https://www.typescriptlang.org/docs/handbook/type-compatibility.html

- TypeScript의 타입 호환성은 구조적 서브타이핑에 기반
  - 구조적 타이핑: 멤버만 보고 타입 사이의 관계를 정하는 방법 (명목적 타이핑과 대조)

```ts
interface Pet {
  name: string;
}

class Dog {
  name: string;
}

let pet: Pet;
// 구조적 타이핑 때문에 OK
pet = new Dog();
```

- C#이나 Java와 같은 명목적 타입 언어에서는 `Dog` 클래스가 `Pet` 인터페이스를 구현한다고 명시하지 않았기 때문에 같은 코드가 오류가 됨
- TypeScript의 구조적 타입 시스템은 JavaScript 코드를 일반적으로 작성하는 방식에 맞춰 설계됨
  - JavaScript는 함수 표현식과 객체 리터럴과 같은 익명 객체를 널리 사용 → JavaScript 라이브러리에서 나타나는 관계는 명목적 타입 시스템보다 구조적 타입 시스템으로 표현하는 것이 훨씬 더 자연스러움

### 건전성에 대한 참고

- TypeScript의 타입 시스템은 컴파일 시간에 안전한지 알 수 없는 특정 연산을 허용
  - 이러한 특성이 있는 타입 시스템을 "건전"하지 않다고 표현
- TypeScript가 건전하지 않은 동작을 허용하는 곳은 신중하게 정한 것 → 이 문서 전체에서 그런 곳과 허용하는 이유가 된 시나리오를 설명

### 시작하기

- TypeScript의 구조적 타입 시스템의 기본 규칙: `y`에 최소한 `x`와 같은 멤버가 있으면 `x`가 `y`와 호환
  - 예: `name` 속성을 가진 `Pet`이라는 인터페이스가 있는 다음 코드

```ts
interface Pet {
  name: string;
}

let pet: Pet;
// dog의 추론된 타입은 { name: string; owner: string; }입니다
let dog = { name: "Lassie", owner: "Rudd Weatherwax" };
pet = dog;
```

- 컴파일러는 `dog`를 `pet`에 할당할 수 있는지 확인하기 위해 `pet`의 각 속성과 호환되는 속성을 `dog`에서 찾음
  - 이 경우 `dog`에 문자열 멤버 `name`이 있어야 함 → 있으므로 할당을 허용
- 함수 호출 인수를 확인할 때도 동일한 할당 규칙을 사용

```ts
interface Pet {
  name: string;
}

let dog = { name: "Lassie", owner: "Rudd Weatherwax" };

function greet(pet: Pet) {
  console.log("Hello, " + pet.name);
}
greet(dog); // OK
```

- `dog`에 추가 `owner` 속성이 있어도 오류가 아님
  - 호환성을 확인할 때는 대상 타입(이 경우 `Pet`)의 멤버만 고려 → 각 멤버와 하위 멤버의 타입을 탐색하며 재귀적으로 비교
- 그러나 객체 리터럴은 [알려진 속성만 지정할 수 있음](https://www.typescriptlang.org/docs/handbook/2/objects.html#excess-property-checks)
  - 예: `dog`의 타입이 명시적으로 `Pet`으로 지정되었기 때문에 다음 코드는 유효하지 않음

```ts
let dog: Pet = { name: "Lassie", owner: "Rudd Weatherwax" }; // 오류
```

### 두 함수 비교

- 원시 타입과 객체 타입은 비교적 간단하게 비교할 수 있지만, 어떤 함수를 호환 가능한 것으로 볼지는 조금 더 복잡
- 매개변수 목록만 다른 두 함수의 기본 예제

```ts
let x = (a: number) => 0;
let y = (b: number, s: string) => 0;

y = x; // OK
x = y; // 오류
```

- `x`가 `y`에 할당 가능한지 확인하기 위해 먼저 매개변수 목록을 확인
  - `x`의 매개변수마다 호환되는 타입의 매개변수가 `y`에 있어야 함
  - 매개변수의 이름은 고려하지 않고 타입만 고려
  - 이 경우 `x`의 모든 매개변수에 해당하는 호환 가능한 매개변수가 `y`에 있으므로 할당을 허용
- 두 번째 할당은 `x`에 없는 필수 두 번째 매개변수가 `y`에 있으므로 오류
- 예제 `y = x`처럼 매개변수를 '버리는' 것이 허용되는 이유
  - JavaScript에서는 추가 함수 매개변수를 무시하는 일이 매우 흔하기 때문
  - 예: `Array#forEach`는 콜백 함수에 배열 요소, 인덱스, 포함하는 배열의 세 가지 매개변수를 제공하지만, 첫 번째 매개변수만 사용하는 콜백도 매우 유용함

```ts
let items = [1, 2, 3];

// 이러한 추가 매개변수를 강제하지 마세요
items.forEach((item, index, array) => console.log(item));

// 괜찮아야 합니다!
items.forEach((item) => console.log(item));
```

- 반환 타입만 다른 두 함수의 예제

```ts
let x = () => ({ name: "Alice" });
let y = () => ({ name: "Alice", location: "Seattle" });

x = y; // OK
y = x; // 오류, x()에 location 속성가 없습니다
```

- 소스 함수의 반환 타입은 대상 타입이 반환하는 타입의 하위 타입이어야 함

#### 함수 매개변수 이변성

- 함수 매개변수의 타입을 비교할 때, 소스 매개변수가 대상 매개변수에 할당 가능하거나 그 반대인 경우 할당이 성공
  - 이것은 건전하지 않음: 호출자가 더 특수화된 타입을 받는 함수를 넘겨받고도 덜 특수화된 타입으로 호출할 수 있기 때문
  - 실제로 이러한 종류의 오류는 드물며, 이를 허용하면 많은 일반적인 JavaScript 패턴이 가능해짐

```ts
enum EventType {
  Mouse,
  Keyboard,
}

interface Event {
  timestamp: number;
}
interface MyMouseEvent extends Event {
  x: number;
  y: number;
}
interface MyKeyEvent extends Event {
  keyCode: number;
}

function listenEvent(eventType: EventType, handler: (n: Event) => void) {
  /* ... */
}

// 건전하지 않지만, 유용하고 일반적
listenEvent(EventType.Mouse, (e: MyMouseEvent) => console.log(e.x + "," + e.y));

// 건전성이 있을 때 바람직하지 않은 대안
listenEvent(EventType.Mouse, (e: Event) =>
  console.log((e as MyMouseEvent).x + "," + (e as MyMouseEvent).y)
);
listenEvent(EventType.Mouse, ((e: MyMouseEvent) =>
  console.log(e.x + "," + e.y)) as (e: Event) => void);

// 여전히 허용되지 않음 (명확한 오류). 완전히 호환되지 않는 타입에 대해 타입 안전성 강제
listenEvent(EventType.Mouse, (e: number) => console.log(e));
```

- 컴파일러 플래그 [`strictFunctionTypes`](https://www.typescriptlang.org/tsconfig#strictFunctionTypes)를 켜면 이런 경우 TypeScript가 오류를 발생시킴

#### 선택적 매개변수와 나머지 매개변수

- 호환성을 위해 함수를 비교할 때, 선택적 매개변수와 필수 매개변수는 상호 교환 가능
  - 소스 타입의 추가 선택적 매개변수는 오류가 아니며, 소스 타입에 해당 매개변수가 없는 대상 타입의 선택적 매개변수도 오류가 아님
- 함수에 나머지 매개변수가 있으면 선택적 매개변수가 무한히 이어지는 것처럼 처리
- 이것은 타입 시스템 관점에서 건전하지 않지만, 런타임 관점에서 선택적 매개변수라는 개념은 일반적으로 엄격히 적용되지 않음
  - 이유: 대부분의 함수에서는 해당 위치에 `undefined`를 전달하는 것과 같기 때문
- 이를 허용하는 이유를 보여주는 예: 콜백을 받아, 프로그래머는 예측할 수 있지만 타입 시스템은 알 수 없는 개수의 인수로 호출하는 흔한 패턴

```ts
function invokeLater(args: any[], callback: (...args: any[]) => void) {
  /* ... 'args'로 callback 호출 ... */
}

// 건전하지 않음 - invokeLater가 임의의 수의 인수를 제공"할 수 있음"
invokeLater([1, 2], (x, y) => console.log(x + ", " + y));

// 혼란스러움 (x와 y는 실제로 필수임) 그리고 발견하기 어려움
invokeLater([1, 2], (x?, y?) => console.log(x + ", " + y));
```

#### 오버로드가 있는 함수

- 함수에 오버로드가 있으면, 대상 타입의 각 오버로드는 소스 타입의 호환 가능한 시그니처와 매치돼야 함
  - 이로써 대상 함수를 호출할 수 있는 모든 경우에 소스 함수도 호출할 수 있음을 보장

### 열거형

- 열거형은 숫자와 호환되고 숫자는 열거형과 호환됨
  - 다른 열거형 타입의 열거형 값은 호환되지 않는 것으로 간주

```ts
enum Status {
  Ready,
  Waiting,
}
enum Color {
  Red,
  Blue,
  Green,
}

let status = Status.Ready;
status = Color.Green; // 오류
```

### 클래스

- 클래스는 객체 리터럴 타입 및 인터페이스와 유사하게 작동하지만, 정적 타입과 인스턴스 타입이 모두 있다는 점이 다름
  - 클래스 타입의 두 객체를 비교할 때 인스턴스의 멤버만 비교 → 정적 멤버와 생성자는 호환성에 영향을 미치지 않음

```ts
class Animal {
  feet: number;
  constructor(name: string, numFeet: number) {}
}

class Size {
  feet: number;
  constructor(numFeet: number) {}
}

let a: Animal;
let s: Size;

a = s; // OK
s = a; // OK
```

#### 클래스의 private 및 protected 멤버

- 클래스의 private 및 protected 멤버는 호환성에 영향을 미침
  - 클래스 인스턴스의 호환성을 확인할 때, 대상 타입에 private 멤버가 있는 경우 → 소스 타입에도 동일한 클래스에서 유래한 private 멤버가 있어야 함
  - protected 멤버가 있는 인스턴스에도 동일하게 적용
- 따라서 클래스는 슈퍼 클래스와 할당 호환되지만, 상속 계층이 다른 클래스와는 형태가 같더라도 호환되지 않음

### 제네릭

- TypeScript는 구조적 타입 시스템이므로, 타입 매개변수는 멤버 타입의 일부로 사용될 때만 결과 타입에 영향을 미침

```ts
interface Empty<T> {}
let x: Empty<number>;
let y: Empty<string>;

x = y; // OK, y가 x의 구조와 일치하기 때문
```

- 위에서 `x`와 `y`는 타입 인수에 따라 구조가 달라지지 않기 때문에 호환됨
- `Empty<T>`에 `T`를 사용하는 멤버를 추가하면 결과가 달라짐

```ts
interface NotEmpty<T> {
  data: T;
}
let x: NotEmpty<number>;
let y: NotEmpty<string>;

x = y; // 오류, x와 y가 호환되지 않기 때문
```

- 이처럼 타입 인수가 지정된 제네릭 타입은 비제네릭 타입처럼 동작
- 타입 인수가 지정되지 않은 제네릭 타입은, 지정되지 않은 모든 타입 인수 자리에 `any`를 넣은 뒤 그 결과 타입을 비제네릭 타입과 같은 방식으로 비교하여 호환성을 확인

```ts
let identity = function <T>(x: T): T {
  // ...
};

let reverse = function <U>(y: U): U {
  // ...
};

identity = reverse; // OK, (x: any) => any가 (y: any) => any와 일치하기 때문
```

### 고급 주제

#### 서브타입 vs 할당

- 지금까지 사용한 "호환"은 언어 명세에 정의된 용어가 아님
- TypeScript에는 두 종류의 호환성이 있음: 서브타입과 할당
  - 할당 호환성은 서브타입 호환성에 `any`와의 상호 할당, 그리고 같은 숫자 값을 가진 `enum`과의 할당을 허용하는 규칙만 더한 것
- 언어의 위치와 상황에 따라 두 호환성 메커니즘 중 하나를 사용
  - 실질적으로 타입 호환성은 `implements` 및 `extends` 절에서도 할당 호환성을 따름

### `any`, `unknown`, `object`, `void`, `undefined`, `null`, `never` 할당 가능성

- 일부 추상 타입 간의 할당 가능성 (행 = 출발 타입, 열 = 도착 타입 기준 할당 가능 여부)
  - `any` ->: unknown 가능, object 가능, void 가능, undefined 가능, null 가능, never 불가
  - `unknown` ->: any 가능, object 불가, void 불가, undefined 불가, null 불가, never 불가
  - `object` ->: any 가능, unknown 가능, void 불가, undefined 불가, null 불가, never 불가
  - `void` ->: any 가능, unknown 가능, object 불가, undefined 불가, null 불가, never 불가
  - `undefined` ->: any 가능, unknown 가능, object 가능(단, [`strictNullChecks`](https://www.typescriptlang.org/tsconfig#strictNullChecks) 꺼져 있을 때만), void 가능, null 가능(단, strictNullChecks 꺼져 있을 때만), never 불가
  - `null` ->: any 가능, unknown 가능, object 가능(단, strictNullChecks 꺼져 있을 때만), void 가능(단, strictNullChecks 꺼져 있을 때만), undefined 가능(단, strictNullChecks 꺼져 있을 때만), never 불가
  - `never` ->: any 가능, unknown 가능, object 가능, void 가능, undefined 가능, null 가능 (never는 모든 것에 할당 가능)

각 타입은 자기 자신에게도 할당할 수 있다. 기본 타입 설명은 [기초](https://www.typescriptlang.org/docs/handbook/2/basic-types.html)를 참고한다.

## 유틸리티 타입 (Utility Types)

> **원문:** https://www.typescriptlang.org/docs/handbook/utility-types.html

- TypeScript는 일반적인 타입 변환을 돕는 유틸리티 타입을 전역으로 제공

### `Awaited<Type>`

> 릴리스: [4.5](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-4-5.html#the-awaited-type-and-promise-improvements)

- `async` 함수의 `await`나 `Promise`의 `.then()` 메서드와 같은 연산을 모델링하기 위한 타입
  - 특히 `Promise`를 재귀적으로 언래핑하는 동작을 표현

- 예제

  ```ts
  type A = Awaited<Promise<string>>;
  // 결과 타입: A = string

  type B = Awaited<Promise<Promise<number>>>;
  // 결과 타입: B = number

  type C = Awaited<boolean | Promise<number>>;
  // 결과 타입: C = number | boolean
  ```

<a id="partialtype"></a>

### `Partial<Type>`

> 릴리스: [2.1](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-1.html#partial-readonly-record-and-pick)

- `Type`의 모든 속성을 선택적으로 설정한 타입을 생성
  - 주어진 타입의 모든 하위 집합을 나타내는 타입을 반환

- 예제

  ```ts
  interface Todo {
    title: string;
    description: string;
  }

  function updateTodo(todo: Todo, fieldsToUpdate: Partial<Todo>) {
    return { ...todo, ...fieldsToUpdate };
  }

  const todo1 = {
    title: "organize desk",
    description: "clear clutter",
  };

  const todo2 = updateTodo(todo1, {
    description: "throw out trash",
  });
  ```

### `Required<Type>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#improved-control-over-mapped-type-modifiers)

- `Type`의 모든 속성을 필수로 설정한 타입을 생성
  - [`Partial`](#partialtype)의 반대

- 예제

  ```ts
  // 오류: Required<Props>에 필요한 b 속성이 빠져 있다.
  interface Props {
    a?: number;
    b?: string;
  }

  const obj: Props = { a: 5 };

  const obj2: Required<Props> = { a: 5 };
  ```

### `Readonly<Type>`

> 릴리스: [2.1](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-1.html#partial-readonly-record-and-pick)

- `Type`의 모든 속성을 `readonly`로 설정한 타입을 생성
  - 생성된 타입의 속성은 재할당할 수 없음

- 예제

  ```ts
  // 오류: 읽기 전용 속성 todo.title에는 다시 할당할 수 없다.
  interface Todo {
    title: string;
  }

  const todo: Readonly<Todo> = {
    title: "Delete inactive users",
  };

  todo.title = "Hello";
  ```

  - 이 유틸리티는 런타임에 실패할 할당 표현식을 표현하는 데 유용 (예: [동결된 객체](https://developer.mozilla.org/docs/Web/JavaScript/Reference/Global_Objects/Object/freeze)의 속성을 재할당하려고 할 때)

- `Object.freeze`

  ```ts
  function freeze<Type>(obj: Type): Readonly<Type>;
  ```

### `Record<Keys, Type>`

> 릴리스: [2.1](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-1.html#partial-readonly-record-and-pick)

- 속성 키가 `Keys`이고 속성 값이 `Type`인 객체 타입을 생성
  - 타입의 속성을 다른 타입으로 매핑하는 데 사용 가능

- 예제

  ```ts
  type CatName = "miffy" | "boris" | "mordred";

  interface CatInfo {
    age: number;
    breed: string;
  }

  const cats: Record<CatName, CatInfo> = {
    miffy: { age: 10, breed: "Persian" },
    boris: { age: 5, breed: "Maine Coon" },
    mordred: { age: 16, breed: "British Shorthair" },
  };

  cats.boris;
  // 타입: cats.boris: CatInfo
  ```

<a id="picktype-keys"></a>

### `Pick<Type, Keys>`

> 릴리스: [2.1](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-1.html#partial-readonly-record-and-pick)

- `Type`에서 속성 `Keys`의 집합(문자열 리터럴 또는 문자열 리터럴의 유니온)을 선택하여 타입을 생성

- 예제

  ```ts
  interface Todo {
    title: string;
    description: string;
    completed: boolean;
  }

  type TodoPreview = Pick<Todo, "title" | "completed">;

  const todo: TodoPreview = {
    title: "Clean room",
    completed: false,
  };

  todo;
  // 타입: todo: TodoPreview
  ```

### `Omit<Type, Keys>`

> 릴리스: [3.5](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-3-5.html#the-omit-helper-type)

- `Type`에서 모든 속성을 선택한 다음 `Keys`(문자열 리터럴 또는 문자열 리터럴의 유니온)를 제거하여 타입을 생성
  - [`Pick`](#picktype-keys)의 반대

- 예제

  ```ts
  interface Todo {
    title: string;
    description: string;
    completed: boolean;
    createdAt: number;
  }

  type TodoPreview = Omit<Todo, "description">;

  const todo: TodoPreview = {
    title: "Clean room",
    completed: false,
    createdAt: 1615544252770,
  };

  todo;
  // 타입: todo: TodoPreview

  type TodoInfo = Omit<Todo, "completed" | "createdAt">;

  const todoInfo: TodoInfo = {
    title: "Pick up kids",
    description: "Kindergarten closes at 5pm",
  };

  todoInfo;
  // 타입: todoInfo: TodoInfo
  ```

### `Exclude<UnionType, ExcludedMembers>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#predefined-conditional-types)

- `UnionType`에서 `ExcludedMembers`에 할당 가능한 모든 유니온 멤버를 제외하여 타입을 생성

- 예제

  ```ts
  type T0 = Exclude<"a" | "b" | "c", "a">;
  // 결과 타입: T0 = "b" | "c"
  type T1 = Exclude<"a" | "b" | "c", "a" | "b">;
  // 결과 타입: T1 = "c"
  type T2 = Exclude<string | number | (() => void), Function>;
  // 결과 타입: T2 = string | number

  type Shape =
    | { kind: "circle"; radius: number }
    | { kind: "square"; x: number }
    | { kind: "triangle"; x: number; y: number };

  type T3 = Exclude<Shape, { kind: "circle" }>
  // 결과 타입: T3 = { kind: "square"; x: number } | { kind: "triangle"; x: number; y: number }
  ```

### `Extract<Type, Union>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#predefined-conditional-types)

- `Type`에서 `Union`에 할당 가능한 모든 유니온 멤버를 추출하여 타입을 생성

- 예제

  ```ts
  type T0 = Extract<"a" | "b" | "c", "a" | "f">;
  // 결과 타입: T0 = "a"
  type T1 = Extract<string | number | (() => void), Function>;
  // 결과 타입: T1 = () => void

  type Shape =
    | { kind: "circle"; radius: number }
    | { kind: "square"; x: number }
    | { kind: "triangle"; x: number; y: number };

  type T2 = Extract<Shape, { kind: "circle" }>
  // 결과 타입: T2 = { kind: "circle"; radius: number }
  ```

### `NonNullable<Type>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#predefined-conditional-types)

- `Type`에서 `null`과 `undefined`를 제외하여 타입을 생성

- 예제

  ```ts
  type T0 = NonNullable<string | number | undefined>;
  // 결과 타입: T0 = string | number
  type T1 = NonNullable<string[] | null | undefined>;
  // 결과 타입: T1 = string[]
  ```

### `Parameters<Type>`

> 릴리스: [3.1](https://github.com/microsoft/TypeScript/pull/26243)

- 함수 타입 `Type`의 매개변수에 사용된 타입들로 튜플 타입을 생성
- 오버로드된 함수에서는 마지막 시그니처의 매개변수를 사용
  - [조건부 타입 내에서 추론하기](https://www.typescriptlang.org/docs/handbook/2/conditional-types.html#inferring-within-conditional-types) 참조

- 예제

  ```ts
  // 오류: Parameters의 string과 Function은 호출 시그니처 제약을 만족하지 않는다.
  declare function f1(arg: { a: number; b: string }): void;

  type T0 = Parameters<() => string>;
  // 결과 타입: T0 = []
  type T1 = Parameters<(s: string) => void>;
  // 결과 타입: T1 = [s: string]
  type T2 = Parameters<<T>(arg: T) => T>;
  // 결과 타입: T2 = [arg: unknown]
  type T3 = Parameters<typeof f1>;
  // 결과 타입: T3 = [arg: { a: number; b: string }]
  type T4 = Parameters<any>;
  // 결과 타입: T4 = unknown[]
  type T5 = Parameters<never>;
  // 결과 타입: T5 = never
  type T6 = Parameters<string>;
  // 오류: string은 Parameters에 필요한 호출 시그니처를 만족하지 않는다.
  type T7 = Parameters<Function>;
  // 오류: Function은 Parameters에 필요한 호출 시그니처를 만족하지 않는다.
  ```

### `ConstructorParameters<Type>`

> 릴리스: [3.1](https://github.com/microsoft/TypeScript/pull/26243)

- 생성자 함수 타입의 매개변수 타입으로 튜플 또는 배열 타입을 생성
  - 결과는 모든 매개변수 타입을 가진 튜플 타입 (`Type`이 함수가 아닌 경우 `never` 타입)

- 예제

  ```ts
  // 오류: ConstructorParameters의 Function은 생성자 시그니처 제약을 만족하지 않는다.
  // 컴파일러 설정: strict: false
  type T0 = ConstructorParameters<ErrorConstructor>;
  // 결과 타입: T0 = [message?: string]
  type T1 = ConstructorParameters<FunctionConstructor>;
  // 결과 타입: T1 = string[]
  type T2 = ConstructorParameters<RegExpConstructor>;
  // 결과 타입: T2 = [pattern: string | RegExp, flags?: string]
  class C {
    constructor(a: number, b: string) {}
  }
  type T3 = ConstructorParameters<typeof C>;
  // 결과 타입: T3 = [a: number, b: string]
  type T4 = ConstructorParameters<any>;
  // 결과 타입: T4 = unknown[]

  type T5 = ConstructorParameters<Function>;
  // 오류: Function은 ConstructorParameters에 필요한 생성자 시그니처를 만족하지 않는다.
  ```

### `ReturnType<Type>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#predefined-conditional-types)

- 함수 `Type`의 반환 타입으로 구성된 타입을 생성
- 오버로드된 함수에서는 마지막 시그니처의 반환 타입을 사용
  - [조건부 타입 내에서 추론하기](https://www.typescriptlang.org/docs/handbook/2/conditional-types.html#inferring-within-conditional-types) 참조

- 예제

  ```ts
  // 오류: ReturnType의 string과 Function은 호출 시그니처 제약을 만족하지 않는다.
  declare function f1(): { a: number; b: string };

  type T0 = ReturnType<() => string>;
  // 결과 타입: T0 = string
  type T1 = ReturnType<(s: string) => void>;
  // 결과 타입: T1 = void
  type T2 = ReturnType<<T>() => T>;
  // 결과 타입: T2 = unknown
  type T3 = ReturnType<<T extends U, U extends number[]>() => T>;
  // 결과 타입: T3 = number[]
  type T4 = ReturnType<typeof f1>;
  // 결과 타입: T4 = { a: number; b: string }
  type T5 = ReturnType<any>;
  // 결과 타입: T5 = any
  type T6 = ReturnType<never>;
  // 결과 타입: T6 = never
  type T7 = ReturnType<string>;
  // 오류: string은 ReturnType이 요구하는 호출 시그니처를 만족하지 않는다.
  type T8 = ReturnType<Function>;
  // 오류: Function은 ReturnType이 요구하는 호출 시그니처를 만족하지 않는다.
  ```

### `InstanceType<Type>`

> 릴리스: [2.8](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-2-8.html#predefined-conditional-types)

- `Type`에서 생성자 함수의 인스턴스 타입으로 구성된 타입을 생성

- 예제

  ```ts
  // 오류: InstanceType의 string과 Function은 생성자 시그니처 제약을 만족하지 않는다.
  // 컴파일러 설정: strict: false
  class C {
    x = 0;
    y = 0;
  }

  type T0 = InstanceType<typeof C>;
  // 결과 타입: T0 = C
  type T1 = InstanceType<any>;
  // 결과 타입: T1 = any
  type T2 = InstanceType<never>;
  // 결과 타입: T2 = never
  type T3 = InstanceType<string>;
  // 오류: string은 InstanceType이 요구하는 생성자 시그니처를 만족하지 않는다.
  type T4 = InstanceType<Function>;
  // 오류: Function은 InstanceType이 요구하는 생성자 시그니처를 만족하지 않는다.
  ```

### `NoInfer<Type>`

> 릴리스: [5.4](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-4.html#the-noinfer-utility-type)

- 포함된 타입에 대한 추론을 차단
  - 추론을 차단하는 것 외에 `NoInfer<Type>`은 `Type`과 동일

- 예제

  ```ts
  function createStreetLight<C extends string>(
    colors: C[],
    defaultColor?: NoInfer<C>,
  ) {
    // ...
  }

  createStreetLight(["red", "yellow", "green"], "red");  // OK
  createStreetLight(["red", "yellow", "green"], "blue");  // 오류
  ```

### `ThisParameterType<Type>`

> 릴리스: [3.3](https://github.com/microsoft/TypeScript/pull/28920)

- 함수 타입의 [this](https://www.typescriptlang.org/docs/handbook/functions.html#this-parameters) 매개변수 타입을 추출
  - 함수 타입에 `this` 매개변수가 없는 경우 [unknown](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-3-0.html#new-unknown-top-type)을 반환

- 예제

  ```ts
  function toHex(this: Number) {
    return this.toString(16);
  }

  function numberToString(n: ThisParameterType<typeof toHex>) {
    return toHex.apply(n);
  }
  ```

### `OmitThisParameter<Type>`

> 릴리스: [3.3](https://github.com/microsoft/TypeScript/pull/28920)

- `Type`에서 [`this`](https://www.typescriptlang.org/docs/handbook/functions.html#this-parameters) 매개변수를 제거
  - `Type`에 명시적으로 선언된 `this` 매개변수가 없는 경우, 결과는 `Type` 그대로
  - 그렇지 않으면 `Type`에서 `this` 매개변수가 없는 새로운 함수 타입이 생성됨
  - 제네릭은 지워지고 마지막 오버로드 시그니처만 새로운 함수 타입으로 전파됨

- 예제

  ```ts
  function toHex(this: Number) {
    return this.toString(16);
  }

  const fiveToHex: OmitThisParameter<typeof toHex> = toHex.bind(5);

  console.log(fiveToHex());
  ```

### `ThisType<Type>`

> 릴리스: [2.3](https://github.com/microsoft/TypeScript/pull/14141)

- 이 유틸리티는 변환된 타입을 반환하지 않음
  - 대신 컨텍스트적 [`this`](https://www.typescriptlang.org/docs/handbook/functions.html#this) 타입의 마커 역할
  - 이 유틸리티를 사용하려면 [`noImplicitThis`](https://www.typescriptlang.org/tsconfig#noImplicitThis) 플래그가 활성화돼야 함

- 예제

  ```ts
  // 컴파일러 설정: noImplicitThis: true
  type ObjectDescriptor<D, M> = {
    data?: D;
    methods?: M & ThisType<D & M>; // methods에서 'this'의 타입은 D & M입니다
  };

  function makeObject<D, M>(desc: ObjectDescriptor<D, M>): D & M {
    let data: object = desc.data || {};
    let methods: object = desc.methods || {};
    return { ...data, ...methods } as D & M;
  }

  let obj = makeObject({
    data: { x: 0, y: 0 },
    methods: {
      moveBy(dx: number, dy: number) {
        this.x += dx; // 강력하게 타입이 지정된 this
        this.y += dy; // 강력하게 타입이 지정된 this
      },
    },
  });

  obj.x = 10;
  obj.y = 20;
  obj.moveBy(5, 5);
  ```

  - 위의 예제에서 `makeObject`에 넘긴 인수의 `methods` 객체는 `ThisType<D & M>`을 포함하는 컨텍스트적 타입을 가짐
    - 따라서 `methods` 객체 내의 메서드에서 [this](https://www.typescriptlang.org/docs/handbook/functions.html#this)의 타입은 `{ x: number, y: number } & { moveBy(dx: number, dy: number): void }`
    - `methods` 속성의 타입은 추론 대상인 동시에 메서드 내 `this` 타입의 소스
  - `ThisType<T>` 마커 인터페이스는 `lib.d.ts`에 선언된 빈 인터페이스
    - 객체 리터럴의 컨텍스트적 타입에서 인식되는 것 외에, 이 인터페이스는 다른 빈 인터페이스처럼 동작

### 내장 문자열 조작 타입

#### `Uppercase<StringType>`

#### `Lowercase<StringType>`

#### `Capitalize<StringType>`

#### `Uncapitalize<StringType>`

- TypeScript는 템플릿 문자열 리터럴과 관련된 문자열 조작을 돕기 위해, 타입 시스템 안에서 문자열을 조작하는 타입 집합을 포함
  - 이러한 타입은 [템플릿 리터럴 타입](https://www.typescriptlang.org/docs/handbook/2/template-literal-types.html#uppercasestringtype) 문서에서 확인 가능

## 선언 병합 (Declaration Merging)

> **원문:** https://www.typescriptlang.org/docs/handbook/declaration-merging.html

### 소개

- TypeScript의 독특한 개념 중 일부는 타입 수준에서 JavaScript 객체의 형태를 설명
  - 그중 TypeScript에 특히 고유한 것이 '선언 병합'
  - 이 개념을 이해하면 기존 JavaScript로 작업할 때 도움이 되고, 더 고급 추상화 개념도 활용 가능
- "선언 병합"은 컴파일러가 동일한 이름으로 선언된 두 개의 별도 선언을 단일 정의로 병합한다는 의미
  - 병합된 정의에는 원래 두 선언의 기능이 모두 있음
  - 병합할 수 있는 선언의 수에는 제한이 없음

### 기본 개념

- TypeScript에서 선언은 네임스페이스, 타입, 값의 세 그룹 중 하나 이상에 엔티티를 생성
  - 네임스페이스 생성 선언: 점 표기법을 사용하여 접근하는 이름을 포함하는 네임스페이스를 생성
  - 타입 생성 선언: 선언한 형태를 가지며 주어진 이름에 바인딩된 타입을 생성
  - 값 생성 선언: 출력 JavaScript에서 볼 수 있는 값을 생성
- 선언 종류별로 만드는 것은 다음과 같음
  - Namespace: 네임스페이스 생성, 값 생성
  - Class: 타입 생성, 값 생성
  - Enum: 타입 생성, 값 생성
  - Interface: 타입 생성
  - Type Alias: 타입 생성
  - Function: 값 생성
  - Variable: 값 생성
- 각 선언이 무엇을 만드는지 알면 선언 병합 시 무엇이 병합되는지 이해하기 쉬움

### 인터페이스 병합

- 가장 단순하고 아마도 가장 일반적인 선언 병합 유형은 인터페이스 병합
  - 기본적으로 두 선언의 멤버를 동일한 이름의 단일 인터페이스로 기계적으로 결합

```ts
interface Box {
  height: number;
  width: number;
}

interface Box {
  scale: number;
}

let box: Box = { height: 5, width: 6, scale: 10 };
```

- 인터페이스의 비함수 멤버는 고유해야 함
  - 고유하지 않은 경우 동일한 타입이어야 함
  - 두 인터페이스가 이름은 같고 타입은 다른 비함수 멤버를 선언하면 컴파일러가 오류를 발생
- 이름이 같은 함수 멤버는 동일한 함수의 오버로드로 처리
  - 인터페이스 `A`가 나중의 인터페이스 `A`와 병합되는 경우, 두 번째 인터페이스가 첫 번째 인터페이스보다 더 높은 우선순위를 가짐

```ts
interface Cloner {
  clone(animal: Animal): Animal;
}

interface Cloner {
  clone(animal: Sheep): Sheep;
}

interface Cloner {
  clone(animal: Dog): Dog;
  clone(animal: Cat): Cat;
}
```

- 세 인터페이스가 병합되어 다음과 같은 단일 선언이 생성됨

```ts
interface Cloner {
  clone(animal: Dog): Dog;
  clone(animal: Cat): Cat;
  clone(animal: Sheep): Sheep;
  clone(animal: Animal): Animal;
}
```

- 각 그룹 안의 순서는 유지되지만, 그룹끼리는 나중에 선언한 오버로드 세트가 앞에 옴
- 이 규칙의 한 가지 예외는 특수화된 시그니처
  - 시그니처에 단일 문자열 리터럴 타입(문자열 리터럴의 유니온은 제외)인 매개변수가 있으면 병합된 오버로드 목록의 맨 위로 올라감
- 예: 다음 인터페이스들이 함께 병합됨

```ts
interface Document {
  createElement(tagName: any): Element;
}
interface Document {
  createElement(tagName: "div"): HTMLDivElement;
  createElement(tagName: "span"): HTMLSpanElement;
}
interface Document {
  createElement(tagName: string): HTMLElement;
  createElement(tagName: "canvas"): HTMLCanvasElement;
}
```

결과적으로 `Document`의 병합된 선언은 다음과 같다.

```ts
interface Document {
  createElement(tagName: "canvas"): HTMLCanvasElement;
  createElement(tagName: "div"): HTMLDivElement;
  createElement(tagName: "span"): HTMLSpanElement;
  createElement(tagName: string): HTMLElement;
  createElement(tagName: any): Element;
}
```

### 네임스페이스 병합

- 인터페이스와 마찬가지로 동일한 이름의 네임스페이스도 멤버를 병합
  - 네임스페이스 선언은 네임스페이스와 값을 모두 생성하므로 둘 다 어떻게 병합되는지 이해 필요
- 네임스페이스 병합: 각 네임스페이스에서 내보낸 인터페이스의 타입 정의끼리 병합 → 병합된 인터페이스 정의를 담은 단일 네임스페이스를 형성
- 네임스페이스 값 병합: 각 선언 위치에서 같은 이름의 네임스페이스가 이미 존재하면, 두 번째 네임스페이스의 내보낸 멤버를 기존의 첫 번째 네임스페이스에 추가하여 확장
- 예: `Animals`의 선언 병합

```ts
namespace Animals {
  export class Zebra {}
}

namespace Animals {
  export interface Legged {
    numberOfLegs: number;
  }
  export class Dog {}
}
```

- 위 선언은 다음과 같음

```ts
namespace Animals {
  export interface Legged {
    numberOfLegs: number;
  }

  export class Zebra {}
  export class Dog {}
}
```

네임스페이스가 병합되어도 내보내지 않은 멤버의 접근 범위는 넓어지지 않는다. 해당 멤버를 선언한 원래 네임스페이스 블록에서만 접근할 수 있으며, 다른 블록에서 선언한 멤버에는 보이지 않는다. 아래 예제의 `haveMuscles`가 이 경우다.

```ts
namespace Animal {
  let haveMuscles = true;

  export function animalsHaveMuscles() {
    return haveMuscles;
  }
}

namespace Animal {
  export function doAnimalsHaveMuscles() {
    return haveMuscles; // 오류, haveMuscles는 여기서 접근할 수 없습니다
  }
}
```

### 네임스페이스와 클래스, 함수, 열거형 병합

- 네임스페이스는 다른 유형의 선언과도 병합 가능
  - 그렇게 하려면 네임스페이스 선언이 병합할 선언 뒤에 와야 함
  - 결과 선언은 두 선언 타입의 속성을 모두 가짐
- TypeScript는 이 기능을 사용하여 JavaScript와 다른 프로그래밍 언어의 일부 패턴을 모델링

#### 네임스페이스와 클래스 병합

- 네임스페이스와 클래스를 병합하면 내부 클래스를 표현 가능

```ts
class Album {
  label: Album.AlbumLabel;
}
namespace Album {
  export class AlbumLabel {}
}
```

- 병합된 멤버의 가시성 규칙은 [네임스페이스 병합](https://www.typescriptlang.org/docs/handbook/declaration-merging.html#merging-namespaces) 섹션에 설명된 것과 동일
  - 병합된 클래스가 볼 수 있도록 `AlbumLabel` 클래스를 내보내야 함
  - 최종 결과는 다른 클래스 내부에서 관리되는 클래스
  - 네임스페이스를 사용하여 기존 클래스에 정적 멤버를 추가할 수도 있음
- 내부 클래스 패턴 외에도, 함수를 만든 다음 속성을 추가하여 확장하는 JavaScript 관행이 있음
  - TypeScript는 선언 병합으로 이와 같은 정의를 타입 안전하게 작성

```ts
function buildLabel(name: string): string {
  return buildLabel.prefix + name + buildLabel.suffix;
}

namespace buildLabel {
  export let suffix = "";
  export let prefix = "Hello, ";
}

console.log(buildLabel("Sam Smith"));
```

- 마찬가지로 네임스페이스로 열거형에 정적 멤버를 추가 가능

```ts
enum Color {
  red = 1,
  green = 2,
  blue = 4,
}

namespace Color {
  export function mixColor(colorName: string) {
    if (colorName == "yellow") {
      return Color.red + Color.green;
    } else if (colorName == "white") {
      return Color.red + Color.green + Color.blue;
    } else if (colorName == "magenta") {
      return Color.red + Color.blue;
    } else if (colorName == "cyan") {
      return Color.green + Color.blue;
    }
  }
}
```

### 허용되지 않는 병합

- TypeScript에서 모든 병합이 허용되는 것은 아님
  - 현재 클래스는 다른 클래스나 변수와 병합할 수 없음
  - 클래스 병합을 모방하는 방법은 [TypeScript의 믹스인](https://www.typescriptlang.org/docs/handbook/mixins.html) 섹션 참조

### 모듈 확장

JavaScript 모듈 자체는 병합하지 못하지만, 모듈에서 가져온 객체에는 멤버를 추가할 수 있다. 다음은 `Observable`의 프로토타입에 `map`을 추가하는 간단한 예제다.

```ts
// observable.ts
export class Observable<T> {
  // ... 구현은 독자를 위한 연습으로 남깁니다 ...
}

// map.ts
import { Observable } from "./observable";
Observable.prototype.map = function (f) {
  // ... 독자를 위한 또 다른 연습
};
```

- 이 코드는 TypeScript에서도 잘 작동하지만, 컴파일러는 `Observable.prototype.map`의 존재를 알지 못함
  - 모듈 확장을 사용하면 컴파일러에 이를 알릴 수 있음

```ts
// observable.ts
export class Observable<T> {
  // ... 구현은 독자를 위한 연습으로 남깁니다 ...
}

// map.ts
import { Observable } from "./observable";
declare module "./observable" {
  interface Observable<T> {
    map<U>(f: (x: T) => U): Observable<U>;
  }
}
Observable.prototype.map = function (f) {
  // ... 독자를 위한 또 다른 연습
};

// consumer.ts
import { Observable } from "./observable";
import "./map";
let o: Observable<number>;
o.map((x) => x.toFixed());
```

- 모듈 이름은 `import`/`export`의 모듈 지정자와 동일한 방식으로 해석됨
  - 자세한 내용은 [모듈](https://www.typescriptlang.org/docs/handbook/modules.html) 참조
- 확장의 선언은 원본 파일에서 선언된 것처럼 병합됨
- 다만 두 가지 제한 사항이 있음
  - 1\. 확장에서 새 최상위 선언을 추가할 수 없음 (기존 선언의 패치만 가능)
  - 2\. 기본 내보내기도 확장할 수 없음
    - 내보낸 이름을 사용해 확장해야 하므로 명명된 내보내기만 가능하다. `default`는 예약어여서 사용할 수 없다. 자세한 내용은 [#14080](https://github.com/Microsoft/TypeScript/issues/14080)을 참조한다.

#### 전역 확장

- 모듈 내부에서 전역 범위에 선언을 추가할 수도 있음

```ts
// observable.ts
export class Observable<T> {
  // ... 아직 구현이 없습니다 ...
}

declare global {
  interface Array<T> {
    toObservable(): Observable<T>;
  }
}

Array.prototype.toObservable = function () {
  // ...
};
```

- 전역 확장은 모듈 확장과 동일한 동작 및 제한을 가짐

## 삼중 슬래시 지시어 (Triple-Slash Directives)

> **원문:** https://www.typescriptlang.org/docs/handbook/triple-slash-directives.html

- 삼중 슬래시 지시어는 단일 XML 태그를 포함하는 한 줄 주석
  - 주석의 내용은 컴파일러 지시어로 사용됨
- 삼중 슬래시 지시어는 해당 파일의 맨 위에서만 유효
  - 다른 삼중 슬래시 지시어를 포함한 한 줄 또는 여러 줄 주석만 앞에 올 수 있음
  - 문이나 선언 뒤에 나오면 일반적인 한 줄 주석으로 처리되며 특별한 의미를 갖지 않음
- TypeScript 5.5부터, 컴파일러는 참조 지시어를 생성하지 않으며, 해당 지시어가 [`preserve="true"`](#preservetrue)로 표시되지 않는 한 직접 작성한 삼중 슬래시 지시어도 출력 파일에 내보내지 않음

### `/// <reference path="..." />`

- `/// <reference path="..." />` 지시어가 이 그룹에서 가장 일반적
  - 파일 간의 종속성 선언 역할
- 삼중 슬래시 참조는 컴파일 과정에 추가 파일을 포함하도록 컴파일러에 지시
- [`out`](https://www.typescriptlang.org/tsconfig#out) 또는 [`outFile`](https://www.typescriptlang.org/tsconfig#outFile)을 사용할 때는 출력 순서를 정하는 역할도 수행
  - 파일은 전처리 단계 후 입력과 동일한 순서로 출력 파일 위치에 출력됨

#### 입력 파일 전처리

- 컴파일러는 모든 삼중 슬래시 참조 지시어를 해석하기 위해 입력 파일을 전처리
  - 이 과정에서 추가 파일이 컴파일에 포함됨
- 전처리는 루트 파일 집합으로 시작
  - 루트 파일은 커맨드 라인이나 `tsconfig.json` 파일의 [`files`](https://www.typescriptlang.org/tsconfig#files) 목록에 지정된 파일 이름
  - 이러한 루트 파일은 지정된 순서대로 전처리됨
  - 파일을 목록에 추가하기 전에, 파일의 모든 삼중 슬래시 참조를 처리하고 해당 대상을 포함
  - 삼중 슬래시 참조는 파일에 나온 순서대로 깊이 우선 방식으로 해석됨
- 삼중 슬래시 참조에 상대 경로를 사용하면 참조가 들어 있는 파일을 기준으로 해석됨

#### 오류

- 존재하지 않는 파일을 참조하면 오류
- 파일이 삼중 슬래시 참조로 자기 자신을 참조하면 오류

#### `--noResolve` 사용하기

- 컴파일러 플래그 [`noResolve`](https://www.typescriptlang.org/tsconfig#noResolve)가 지정되면 삼중 슬래시 참조가 무시됨
  - 새 파일을 추가하거나 제공된 파일의 순서를 변경하지 않음

### `/// <reference types="..." />`

- 종속성 선언 역할을 하는 `/// <reference path="..." />` 지시어와 마찬가지로, `/// <reference types="..." />` 지시어는 패키지 종속성을 선언
- 이러한 패키지 이름을 해석하는 과정은 `import` 문에서 모듈 이름을 해석하는 과정과 유사
  - 삼중 슬래시 참조 타입 지시어를 선언 패키지의 `import`로 생각하면 이해하기 쉬움
- 예: 선언 파일에 `/// <reference types="node" />`를 포함하면 이 파일이 `@types/node/index.d.ts`에 선언된 이름을 사용함을 선언
  - 따라서 이 패키지는 선언 파일과 함께 컴파일에 포함돼야 함
- `.ts` 파일에서 `@types` 패키지에 대한 종속성을 선언하려면, 커맨드 라인이나 `tsconfig.json`에서 [`types`](https://www.typescriptlang.org/tsconfig#types)를 대신 사용
  - 자세한 내용은 [`tsconfig.json` 파일에서 `@types`, `typeRoots` 및 `types` 사용하기](https://www.typescriptlang.org/docs/handbook/tsconfig-json.html#types-typeroots-and-types) 참조

### `/// <reference lib="..." />`

- 이 지시어를 사용하면 파일이 기존 내장 lib 파일을 명시적으로 포함할 수 있음
- 내장 lib 파일은 tsconfig.json의 [`lib`](https://www.typescriptlang.org/tsconfig#lib) 컴파일러 옵션과 동일한 방식으로 참조됨 (예: `lib="lib.es2015.d.ts"`가 아닌 `lib="es2015"` 사용)
- DOM API나 내장 JS 런타임 생성자(`Symbol`, `Iterable` 등) 같은 내장 타입에 의존하는 선언 파일을 작성할 때는 삼중 슬래시 참조 lib 지시어를 권장
  - 이전에는 이러한 .d.ts 파일이 해당 타입의 순방향/중복 선언을 추가해야 했음
- 예: 컴파일의 파일 중 하나에 `/// <reference lib="es2017.string" />`을 추가하는 것은 `--lib es2017.string`으로 컴파일하는 것과 동일

```ts
/// <reference lib="es2017.string" />

"foo".padStart(4);
```

### `/// <reference no-default-lib="true"/>`

- 이 지시어는 파일을 기본 라이브러리로 표시
  - `lib.d.ts` 및 다양한 변형의 맨 위에서 이 주석을 확인 가능
- 이 지시어는 기본 라이브러리(즉, `lib.d.ts`)를 컴파일에 포함하지 않도록 컴파일러에 지시
  - 커맨드 라인에서 [`noLib`](https://www.typescriptlang.org/tsconfig#noLib)를 전달하는 것과 효과가 유사
- [`skipDefaultLibCheck`](https://www.typescriptlang.org/tsconfig#skipDefaultLibCheck)를 전달할 때, 컴파일러는 `/// <reference no-default-lib="true"/>`가 있는 파일의 검사만 건너뜀

### `/// <amd-module />`

- 기본적으로 AMD 모듈은 익명으로 생성됨
  - 이로 인해 번들러(예: `r.js`) 등 다른 도구로 결과 모듈을 처리할 때 문제가 발생할 수 있음
- `amd-module` 지시어를 사용하면 컴파일러에 선택적 모듈 이름을 전달 가능

- amdModule.ts

  ```ts
  /// <amd-module name="NamedModule"/>
  export class C {}
  ```

  - AMD `define`을 호출할 때 모듈에 `NamedModule` 이름이 할당됨

- amdModule.js

  ```js
  define("NamedModule", ["require", "exports"], function (require, exports) {
    var C = (function () {
      function C() {}
      return C;
    })();
    exports.C = C;
  });
  ```

### `/// <amd-dependency />`

> **참고**: 이 지시어는 사용되지 않습니다. 대신 `import "moduleName";` 문을 사용하세요.

- `/// <amd-dependency path="x" />`는 결과 모듈의 require 호출에 주입해야 하는 비TS 모듈 종속성을 컴파일러에 알림
- `amd-dependency` 지시어의 선택적 `name` 속성으로 amd-dependency의 이름도 전달 가능

```ts
/// <amd-dependency path="legacy/moduleA" name="moduleA"/>
declare var moduleA: MyType;
moduleA.callStuff();
```

- 생성된 JS 코드

```js
define(["require", "exports", "legacy/moduleA"], function (
  require,
  exports,
  moduleA
) {
  moduleA.callStuff();
});
```

<a id="preservetrue"></a>

### `preserve="true"`

- 삼중 슬래시 지시어는 컴파일러가 출력에서 제거하지 못하도록 `preserve="true"`로 표시 가능
- 예: 다음은 출력에서 지워짐

```ts
/// <reference path="..." />
/// <reference types="..." />
/// <reference lib="..." />
```

- 반면 다음은 유지됨

```ts
/// <reference path="..." preserve="true" />
/// <reference types="..." preserve="true" />
/// <reference lib="..." preserve="true" />
```
