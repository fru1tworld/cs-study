# Lingui 매크로와 런타임 API

## 매크로 (Macros)

> 원문: https://lingui.dev/ref/macro

Lingui 매크로는 JavaScript 객체와 JSX 요소를 컴파일 타임에 ICU MessageFormat 메시지로 바꾼다. 매크로를 쓰면 다음과 같은 이점이 있다.

- ICU MessageFormat 문법을 몰라도 익숙한 JS와 JSX로 씀
- 컴포넌트와 함수가 타입 검사를 받음
- 메시지마다 짧은 ID가 생성됨
- 변환 중 복수형 규칙을 추가로 검증함
- 주석, 기본 메시지 같은 필수가 아닌 데이터를 프로덕션 빌드에서 제거함

매크로는 JS에서 쓰는 코어 매크로와 JSX에서 쓰는 React 매크로로 나뉜다. 매크로에는 컴파일러 플러그인이 필요하므로 빌드 단계가 없는 환경에서는 [런타임 매크로](#런타임-매크로-runtime-macro)를 쓴다.

| import 경로 | 매크로 |
| --- | --- |
| `@lingui/core/macro` | `t`, `plural`, `select`, `selectOrdinal`, `defineMessage`/`msg`, `ph` |
| `@lingui/react/macro` | `Trans`, `Plural`, `Select`, `SelectOrdinal`, `useLingui` |
| `@lingui/vue/macro`, `@lingui/solid/macro` | 각 프레임워크용 JSX/템플릿 매크로와 `useLingui` |

### 코어 매크로

코어 매크로는 JSX 밖을 포함한 모든 JS 문맥에서 쓸 수 있다. 모든 JS 매크로는 `i18n._` 호출로 감싼 메시지 디스크립터로 바뀐다.

```js
import { t } from "@lingui/core/macro";
t`Attachment ${name} saved`;

// ↓ ↓ ↓ ↓ ↓ ↓

import { i18n } from "@lingui/core";
i18n._(
  /** i18n */ {
    id: "nwR43V",
    message: "Attachment {name} saved",
    values: { name },
  }
);
```

출력의 `/** i18n */` 주석은 뒤따르는 객체를 카탈로그에 수집하라고 추출 플러그인에 알린다. 메시지 디스크립터는 ID, 기본 메시지 등을 담은 객체다.

```ts
type MessageDescriptor = {
  id: string;
  message?: string;
  values?: Record<string, any>;
  comment?: string;
};
```

필수 필드는 `id` 하나다. 카탈로그에는 `id`와 `message`가 추출되고, 런타임에는 `id`와 `values`만 쓰이며 나머지는 프로덕션 코드에서 제거된다. ID는 기본적으로 메시지에서 자동 생성되지만 직접 지정할 수도 있다.

#### t

가장 흔히 쓰는 매크로로, 태그드 템플릿 리터럴을 ICU 메시지로 바꾼다. 템플릿 안에는 어떤 표현식이든 쓸 수 있지만, 이름으로 참조되는 것은 단순 변수뿐이고 나머지는 숫자 인덱스로 참조된다.

```js
import { t } from "@lingui/core/macro";

t`My name is ${name}`;
// message: "My name is {name}", values: { name }

t`Today is ${new Date()}`;
// message: "Today is {0}", values: { 0: new Date() }
```

디스크립터 객체로 호출하면 ID와 번역가 주석을 직접 줄 수 있다. 이때 `message`는 기본 메시지로 쓰이고 `t`로 감싼 것처럼 변환되며, `plural` 같은 다른 매크로도 받는다.

```js
t({
  id: "msg.hello",
  comment: "Greetings at the homepage",
  message: `Hello ${name}`,
});

t({
  id: "msg.plural",
  message: plural(value, { one: "...", other: "..." }),
});
// message: "{value, plural, one {...} other {...}}"
```

기본적으로 `i18n` 객체는 `@lingui/core`에서 import한다. 커스텀 인스턴스를 쓴다면 `runtimeConfigModule`을 설정하거나 `` t(customI18n)`...` ``처럼 인스턴스를 직접 넘긴다.

#### plural

언어마다 다른 복수형 규칙을 처리한다. 첫 인자는 복수형을 결정할 수이고, 두 번째 인자는 복수형 범주별 메시지 객체다. 원문 로케일의 복수 규칙에 맞는 범주만 쓴다.

```js
import { plural } from "@lingui/core/macro";

plural(count, {
  one: "# Book",
  other: "# Books",
});
// "{count, plural, one {# Book} other {# Books}}"

// 템플릿 리터럴은 t 없이도 자동 변환된다
plural(count, {
  one: `${name} has # friend`,
  other: `${name} has # friends`,
});
// "{count, plural, one {{name} has # friend} other {{name} has # friends}}"
```

카운터 두 개처럼 중첩할 수도 있지만, 결국 길고 복잡한 문자열을 번역하는 것은 번역가이므로 단순할수록 좋다.

```js
plural(numBooks, {
  one: plural(numArticles, {
    one: `1 book and 1 article`,
    other: `1 book and ${numArticles} articles`,
  }),
  other: plural(numArticles, {
    one: `${numBooks} books and 1 article`,
    other: `${numBooks} books and ${numArticles} articles`,
  }),
});
```

`plural`, `select`, `selectOrdinal`에 커스텀 `id`, `context`, `comment`를 주려면 `t`나 `defineMessage` 안에 넣는다.

#### selectOrdinal

1st, 2nd, 3rd 같은 서수를 처리하는 `plural`의 변형이다.

```js
import { selectOrdinal } from "@lingui/core/macro";

selectOrdinal(count, {
  one: "#st",
  two: "#nd",
  few: "#rd",
  other: "#th",
});
// "{count, selectOrdinal, one {#st} two {#nd} few {#rd} other {#th}}"
```

#### select

값에 따라 메시지 형태를 고르는 switch 문 같은 매크로다.

```js
import { select } from "@lingui/core/macro";

select(gender, {
  male: "he",
  female: "she",
  other: "they",
});
// "{gender, select, male {he} female {she} other {they}}"
```

#### defineMessage, msg

`defineMessage`(별칭 `msg`)는 나중에 쓸 메시지를 정의한다. `t`와 시그니처가 같지만, `t`가 호출 시점에 번역된 문자열을 돌려주는 반면 `msg`는 나중에 번역할 수 있는 `MessageDescriptor`를 돌려준다. 지연 번역에 쓴다.

```ts
import { i18n } from "@lingui/core";
import { msg } from "@lingui/core/macro";

const message = msg`Hello World`;
// const message = /** i18n */ { id: "mY42CM", message: "Hello World" };

i18n.t(message);
```

`MacroMessageDescriptor` 객체도 받는다. `id`와 `message` 중 하나는 있어야 하고, `id`가 없으면 `message`(와 `context`)로 ID를 생성한다.

```ts
type MacroMessageDescriptor = {
  id?: string;
  message?: string;
  comment?: string;
  context?: string;
};
```

- `message`는 기본 메시지이고 어떤 JS 매크로든 쓸 수 있음. 템플릿 리터럴에 `t`를 붙일 필요 없음
- `comment`는 번역가를 위한 주석으로 카탈로그에 추출되고 프로덕션 코드에서 제거됨
- 프로덕션 빌드에서는 `message`, `comment`, `context`가 모두 제거되고 `{ id }`만 남음. `message`와 `comment`는 카탈로그에서만 쓰이고, `context`는 ID 생성에만 쓰임

#### ph

플레이스홀더에 명시적 이름을 붙인다. 단순 변수가 아닌 표현식은 `{0}`, `{1}`로 참조되어 번역가에게 맥락을 거의 주지 못하는데, `ph`는 속성이 하나인 객체를 받아 키를 플레이스홀더 이름으로, 값을 표현식으로 쓴다. `plural`, `select`, `Trans` 등 표현식을 받는 모든 매크로에서 쓸 수 있다.

```js
import { t, ph } from "@lingui/core/macro";

t`Hello ${getUserName()}`; // "Hello {0}"
t`Hello ${ph({ name: getUserName() })}`; // "Hello {name}", values: { name: getUserName() }
```

```jsx
<Trans>Welcome back, {ph({ username: getUser().name })}!</Trans>;
// <Trans id={"Z5GF+g"} message="Welcome back, {username}!" values={{ username: getUser().name }} />
```

### lingui-set, lingui-reset 주석 지시자

매크로마다 `context`나 `comment`를 넘기는 대신, 지시자로 같은 파일에서 뒤따르는 모든 매크로에 값을 설정한다.

- `lingui-set`: 이후 매크로에 파라미터를 설정함. 파라미터가 하나 이상 필요함
- `lingui-reset`: 이전에 설정한 파라미터를 모두 지움. `lingui-set`처럼 새 파라미터를 함께 줄 수 있음

| 파라미터 | 예 | 설명 |
| --- | --- | --- |
| `context` | `context="homepage"` | ID 생성에 쓰는 컨텍스트 |
| `comment` | `comment="translator note"` | 번역가 주석 |
| `idPrefix` | `idPrefix="module."` | 명시적 `id`에 접두사를 붙임(생성 ID에는 영향 없음). `macro.idPrefixLeader`가 설정되어 있으면 그 문자로 시작하는 ID에만 붙임 |

줄 주석과 블록 주석을 모두 지원하고, 값은 `key="value"` 형식으로 큰따옴표로 감싼다.

```js
// lingui-set context="homepage"
/* lingui-set context="homepage" comment="note" */
// lingui-reset
/* lingui-reset context="new context" */
```

지시자는 파일 범위이며 이전 지시자 값에 병합된다.

```js
// lingui-set context="settings" comment="note"
const msg1 = t`Save`; // context="settings", comment="note"

// lingui-set comment="Updated note"
const msg2 = t`Cancel`; // context="settings", comment="Updated note"

// lingui-set context=""
const msg3 = t`Close`; // comment="Updated note" (빈 문자열은 그 값만 해제)

// lingui-reset
const msg4 = t`Back`; // 값 없음

// lingui-reset context="new section"
const msg5 = t`Delete`; // context="new section"

// lingui-set context="directive ctx"
const msg6 = t({ message: "Hello", context: "explicit ctx" }); // 매크로에 직접 준 값이 우선
```

JSX 매크로에서도 동작한다.

```jsx
{/* lingui-set idPrefix="homepage." context="homepage" */}
<Trans>Welcome</Trans>
<Trans id="copyright">Copyright</Trans>
```

### React 매크로

JSX 매크로는 `@lingui/react`의 런타임 `Trans` 컴포넌트로 바뀐다.

#### Trans

정적 메시지, 변수가 있는 메시지, 인라인 마크업이 있는 메시지를 번역한다.

| prop | 타입 | 설명 |
| --- | --- | --- |
| `id` | string | 커스텀 메시지 ID |
| `comment` | string | 번역가 주석. TMS와 카탈로그에 보이고 프로덕션 코드에서 제거됨 |
| `context` | string | 같은 메시지를 다른 ID로 추출함. 카탈로그에 추가되고 프로덕션 코드에서 제거됨 |
| `render` | func | 번역을 렌더링할 커스텀 콜백. 런타임 `Trans`에 그대로 전달됨 |

```jsx
import { Trans } from "@lingui/react/macro";

<Trans id="message.attachment_saved">Attachment {name} saved.</Trans>;
// <Trans id="message.attachment_saved" message="Attachment {name} saved." />

<Trans>
  Read the <a href="/docs">docs</a>.
</Trans>;
// <Trans id={"mk8bSG"} message="Read the <0>docs</0>." components={{ 0: <a href="/docs" /> }} />
```

컴포넌트와 HTML 태그를 `<0></0>` 같은 인덱스 태그로 바꾸는 방식에는 장점이 있다.

- 커스텀 React 컴포넌트와 내장 HTML 태그를 모두 지원함
- 컴포넌트 props를 바꿔도 번역이 깨지지 않음
- 메시지가 문장 전체로 추출됨. 당연해 보이지만 대부분의 i18n 라이브러리는 태그 기준으로 메시지를 쪼개 따로 번역함

숫자 대신 `<link>docs</link>`처럼 의미 있는 이름을 쓰려면 `macro.jsxPlaceholderAttribute`나 `macro.jsxPlaceholderDefaults`를 설정한다.

#### Plural

`plural` 코어 매크로의 JSX 버전이다.

```jsx
import { Plural } from "@lingui/react/macro";

<Plural value={numBooks} one="Book" other="Books" />;
// <Trans id={"is7n96"} message="{numBooks, plural, one {Book} other {Books}}" values={{ numBooks }} />
```

| prop | 설명 |
| --- | --- |
| `value` | (필수) 복수형을 결정할 값 |
| `other` | (필수) 일반 복수형 |
| `offset` | 복수형 계산 시 값에서 뺄 수 |
| `zero`, `one`, `two`, `few`, `many` | 각 복수형 범주 |
| `_<number>` | 정확한 값 매칭. `=N` 규칙에 대응 |
| `id`, `comment`, `context`, `render` | `Trans`와 같음 |

형태 안의 `#`는 `value - offset`으로 치환되며, 활성 로케일의 `Intl.NumberFormat`으로 포맷된다. `1234.5`는 `en`에서 `1,234.5`, `de`에서 `1.234,5`가 된다. React prop 이름은 `=`로 시작할 수 없어서 `=0`을 `_0`으로 쓴다. `offset`은 복수형 범주에만 적용되고 정확한 값 매칭에는 적용되지 않는다.

```jsx
<Plural
  value={count}
  offset={1}
  // value == 0
  _0="Nobody arrived"
  // value == 1
  _1="Only you arrived"
  // value == 2 → value - offset = 1 → one
  one="You and # other guest arrived"
  // value >= 3
  other="You and # other guests arrived"
/>
```

#### SelectOrdinal, Select

`SelectOrdinal`은 `selectOrdinal`의, `Select`는 `select`의 JSX 버전이다. `SelectOrdinal`의 props는 `Plural`과 같다. `Select`는 `other`를 뺀 모든 경우에 밑줄 접두사를 붙인다.

```jsx
import { Select, SelectOrdinal } from "@lingui/react/macro";

// 1 -> 1st, 2 -> 2nd, 3 -> 3rd, 4 -> 4th
<SelectOrdinal value={count} one="#st" two="#nd" few="#rd" other="#th" />;

// "female" -> Her book, "male" -> His book, "non-binary" -> Their book
<Select value={gender} _male="His book" _female="Her book" other="Their book" />;
```

#### useLingui 매크로

React context로 전달된 로컬 `i18n` 객체에 바인딩된 `t` 매크로를 준다. 반환 객체에는 `i18n`, `t`, `defaultComponent`가 있다. 내부적으로는 런타임 `useLingui`의 `_`를 호출하는 코드로 바뀐다.

```jsx
import { useLingui } from "@lingui/react/macro";

function MyComponent() {
  const { t } = useLingui();
  const a = t`Text`;
}

// ↓ ↓ ↓ ↓ ↓ ↓

import { useLingui } from "@lingui/react";

function MyComponent() {
  const { _ } = useLingui();
  const a = _(/** i18n */ { id: "xeiujy", message: "Text" });
}
```

### 주의 사항

#### 모듈 최상위에서 코어 매크로 금지

`t` 매크로는 문자열을 돌려주므로 모듈 최상위에서 할당하면 로케일이 바뀌어도 반응하지 않는다. 함수 안에서 호출하면 실행될 때마다 다시 번역된다. ESLint 규칙 `t-call-in-function`이 이 실수를 잡고, 더 좋은 방법은 지연 번역 패턴이다.

```jsx
import { t } from "@lingui/core/macro";

// ❌ 모듈 최상위. 로케일이 바뀌어도 갱신되지 않음
const colors = [t`Red`, t`Orange`, t`Yellow`, t`Green`];

// ✅ 실행할 때마다 번역됨
function getColors() {
  return [t`Red`, t`Orange`, t`Yellow`, t`Green`];
}
```

#### 전역 i18n 인스턴스

`t`, `plural`, `select`, `selectOrdinal` 매크로는 전역 `i18n` 인스턴스를 쓴다. 대체로 잘 동작하지만 SSR 같은 상황에서는 최선이 아니다. 전역 인스턴스를 피하고 필요한 인스턴스를 명시적으로 넘기는 편이 제어하기 쉽다.

```js
import { msg } from "@lingui/core/macro";
import { useLingui } from "@lingui/react/macro";

export function showAlert(i18n) {
  alert(i18n.t(msg`...`));
}

function MyComponent() {
  const { i18n } = useLingui(); // React context의 인스턴스
  showAlert(i18n);
}
```

## @lingui/core

> 원문: https://lingui.dev/ref/core

`@lingui/core`는 메시지 카탈로그, 활성 로케일, 메시지 번역과 포맷팅을 관리하는 `i18n` 객체를 제공한다. 패키지가 export하는 전역 인스턴스를 바로 import해 쓸 수 있다. 메시지를 로드하는 방법은 REST API, 파일, 캐시 등 다양해서 로드 함수는 Lingui에 포함되어 있지 않다.

```ts
import { i18n } from "@lingui/core";

async function activate(locale: string) {
  const { messages } = await import(`${locale}/messages.js`);
  i18n.loadAndActivate({ locale, messages });
}

activate("cs");

// "Hello World"의 체코어 번역
const translation = i18n.t("Hello World");
```

전역 인스턴스 대신 직접 만들려면 `setupI18n`을 쓰고, 매크로가 동작하도록 `runtimeConfigModule`도 설정한다.

### 카탈로그 로드와 활성화

| 메서드 | 설명 |
| --- | --- |
| `i18n.loadAndActivate({ locale, locales?, messages })` | 로케일의 카탈로그를 설정(덮어쓰기)하고 활성화함. `messages`는 **컴파일된** 카탈로그, `locales`는 숫자·날짜 포맷에 쓸 대체 로케일 목록 |
| `i18n.load(locale, messages)` | 한 로케일의 메시지를 로드함. 이미 로드된 메시지가 있으면 `Object.assign`으로 병합함 |
| `i18n.load(allMessages)` | 여러 로케일을 한 번에 로드함. `i18n.load({ en: messagesEn, cs: messagesCs })` |
| `i18n.activate(locale[, locales])` | 로케일과 대체 로케일을 활성화함. 이후 `i18n.t`는 그 로케일로 번역함 |
| `i18n.setMessagesCompiler(compiler)` | 컴파일하지 않은 카탈로그를 런타임에 쓰도록 메시지 컴파일러를 등록함 |

카탈로그를 직접 작성하지 않는다. 실제 앱에서는 `compile` 명령이나 Vite 플러그인, webpack 로더, Metro 트랜스포머가 만든 카탈로그를 로드한다. `"My name is {name}"` 같은 문자열 메시지를 포맷하는 것은 메시지를 즉석에서 파싱하는 개발 환경에서만 동작하고, 프로덕션에서는 반드시 컴파일해야 한다. 프로덕션에서 런타임 컴파일이 필요하면 컴파일러를 등록한다.

```ts
import { compileMessage } from "@lingui/message-utils/compileMessage";

i18n.setMessagesCompiler(compileMessage);
```

### 번역

`i18n.t(messageId[, values[, options]])`가 메시지를 번역하고 포맷하는 핵심 메서드다. `i18n._`이 정식 메서드이고 `i18n.t`는 그 별칭이다.

- `messageId`: 카탈로그의 메시지를 식별하는 ID
- `values`: 메시지에 들어갈 변수
- `options.message`: 기본 번역. `msg.id`나 `Component.title`처럼 자연어가 아닌 ID를 쓸 때 주로 씀
- `options.formats`: 날짜·시간의 커스텀 포맷 정의. 키는 포맷 이름, 값은 `Intl.DateTimeFormatOptions` 또는 `Intl.NumberFormatOptions`

```ts
i18n.t("Hello");
i18n.t("My name is {name}", { name: "Tom" });
i18n.t("msg.id", { name: "Tom" }, { message: "My name is {name}" });

const date = new Date("2014-12-06");
const time = new Date("2014-12-06T17:40:00Z");

i18n.t("It starts on {someDate, date, short}", { someDate: date });
i18n.t("It starts on {someTime, time, short}", { someTime: time });
i18n.t("It starts on {someDate, date, ::GrMMMdd}", { someDate: date }); // 스켈레톤
i18n.t("It starts on {someDate, date, myStyle}", { someDate: date }, { formats: { myStyle: { day: "numeric" } } });
```

메시지 디스크립터도 받는다.

```ts
i18n.t({ id: "Hello" });
i18n.t({ id: "msg.hello", message: "Hello" });
i18n.t({ id: "My name is {name}", values: { name: "Tom" } });
i18n.t({
  id: "msg.name",
  message: "My name is {name}",
  comment: "Message showing the passed in name",
  values: { name: "Tom" },
});
```

### 기본 변수

`i18n.setVariables(variables)`는 `i18n.t`에 값을 넘기지 않았을 때 쓸 기본 변수를 설정한다. 정적 값, 지연 함수, `(prev) => next` 업데이터를 받는다. `i18n.setVariable(name, value)`는 하나를 설정하거나 갱신하고, `undefined`를 주면 제거한다.

```ts
i18n.setVariables({
  appName: "ExampleApp",
  version: "1.2.3",
});

i18n.t("Powered by {appName} v{version}");
// "Powered by ExampleApp v1.2.3"

i18n.setVariable("currentYear", () => new Date().getFullYear());
i18n.setVariable("appName", undefined);
```

기본 변수는 원문에는 없고 번역에만 있는 `{gender, select, ...}` 같은 플레이스홀더에도 동작한다. 원문에 없으므로 그 변수가 있다는 것을 아는 번역 파이프라인이나 번역가가 `select`를 추가해야 한다.

### 커스텀 포매터

`i18n.setFormatters(formatters)`는 `{value, name}`, `{value, name, param}` 같은 인자에 쓰이는 커스텀 ICU 포매터를 설정한다. 객체나 업데이터를 받고, 이전에 설정한 포매터를 모두 대체한다. 어떤 언어에서만 문장 첫머리라 대문자로 바꿔야 하는 경우처럼 번역가가 제어해야 하는 변환에 쓴다. `i18n.setFormatter(name, formatter)`는 하나만 설정하거나 `undefined`로 제거한다.

```ts
i18n.setFormatters({
  capitalize: (value, { locale }) => {
    const [first = "", ...rest] = String(value ?? "");
    return first.toLocaleUpperCase(locale) + rest.join("");
  },
});

// "Your {type} has been removed"의 독일어 번역: "{type, capitalize} wurde entfernt"
i18n.t("Your {type} has been removed", { type: "album" });
// 독일어 카탈로그가 활성이면 "Album wurde entfernt"
```

```ts
type Formatter = (value: unknown, ctx: FormatterContext) => unknown;

type FormatterContext = {
  locale: string; // 활성 로케일
  locales?: string | string[]; // 설정된 경우 포맷에 쓰는 로케일
  param?: string; // 두 번째 쉼표 뒤의 원문 텍스트. {value, fn, abc}면 "abc"
};
```

- 결과는 문자열로 변환되고, `null`이나 `undefined`는 아무것도 렌더링하지 않음
- `plural`, `select`, `selectordinal`, `number`, `date`, `time`은 내장 포매터 이름이라 등록하면 에러가 남
- 등록되지 않은 포매터를 쓰면 값이 포맷 없이 렌더링되고, 개발 빌드에서 경고가 남
- ICU에는 파라미터 여러 개를 쓰는 문법이 없으므로 값이 여러 개 필요하면 포매터가 `param`을 직접 파싱함
- 일부 TMS는 커스텀 포매터를 인식하지 못해 원문에 `{type}`만 있을 때 번역의 `{type, capitalize}`를 누락된 플레이스홀더로 보고할 수 있음
- `<Trans>`에서 React 요소인 값은 포매터가 실행될 때 이미 `<0/>` 같은 플레이스홀더로 바뀌어 있음
- `param`은 첫 토큰만 유지되어 `{value, fn, {other}}`의 중첩 인자는 사라짐

### 날짜와 숫자 포맷(deprecated)

`i18n.date(value, format)`와 `i18n.number(value, format)`는 활성 언어의 관례에 맞게 날짜와 숫자를 포맷하지만 제거될 예정이다. `Intl`을 직접 쓴다.

```ts
new Intl.DateTimeFormat(i18n.locale, format).format(d);
new Intl.NumberFormat(i18n.locale, format).format(value);
```

| 호출 | `en` | `cs` |
| --- | --- | --- |
| `i18n.date(new Date("2021-07-23T16:23:00"))` | `7/23/2021` | `23. 7. 2021` |
| `i18n.number(12345.678)` | `12,345.678` | `12 345,678` |
| `i18n.number(12345.678, { style: "currency", currency: "USD" })` | `$12,345.68` | - |

### setupI18n

새 `I18n` 인스턴스를 만들어 돌려준다. 보통 한 번만 호출하고 돌려받은 객체를 코드베이스 전체에서 쓴다. 대부분은 전역 `i18n`으로 충분하고, 직접 만든다면 `runtimeConfigModule`도 설정한다.

| 옵션 | 설명 |
| --- | --- |
| `locale` | 초기 활성 로케일. `i18n.activate(locale)`의 단축 |
| `locales` | 숫자·날짜 포맷에 쓸 대체 로케일(BCP-47). 없으면 활성 로케일을 씀 |
| `messages` | 초기 메시지. `i18n.load(messages)`의 단축 |
| `missing` | 번역이 없을 때 돌려줄 문자열(예: `"🚨"`)이나 `(locale, id) => string` 함수. 디버깅에 유용함 |
| `variables` | 초기 기본 변수 |
| `formatters` | 초기 커스텀 포매터 |

```ts
import { setupI18n } from "@lingui/core";

const i18n = setupI18n({
  locale: "ar",
  locales: ["en-UK", "ar-AS"],
  missing: (locale, id) => {
    console.warn(`Translation in ${locale} for ${id} is missing!`);
    return id;
  },
});
```

### 런타임 매크로 (Runtime Macro)

실험적 기능으로, minor 릴리스에서 API와 import 경로가 바뀔 수 있다. `@lingui/core/runtime-macro`는 `msg`(별칭 `defineMessage`), `plural`, `select`, `selectOrdinal`을 일반 함수로 export한다. Babel이나 SWC 플러그인 없이 동작하므로 Node.js 스크립트, 서버리스 함수, CLI 도구, 테스트 러너처럼 빌드 단계가 없는 곳에서 쓴다. 코어 매크로와 같은 ID의 메시지 디스크립터를 돌려주고, 설정에서 `experimental.runtimeMacro`를 켜면 추출기가 이를 수집한다.

```ts
import { i18n } from "@lingui/core";
import { msg, plural } from "@lingui/core/runtime-macro";

const greeting = msg`Hello ${{ name }}`;
i18n._(greeting);

const inbox = msg`You have ${plural({ count }, { one: "# message", other: "# messages" })}`;
i18n._(inbox);

const welcome = msg({ message: "Welcome back", context: "homepage" });
i18n._(welcome);
```

코어 매크로의 일부만 지원하고 몇 가지 차이가 있다.

- **플레이스홀더에 이름이 필요함**: 런타임에는 변수 이름을 읽을 수 없으므로 `${name}` 대신 `${{ name }}`으로 씀. 일반 값을 넣으면 에러가 남
- **옵션 값에 템플릿 리터럴을 쓸 수 없음**: ``select({ gender }, { female: msg`She is ${{ name }}`, other: msg`They are ${{ name }}` })``처럼 중첩 `msg`를 씀
- **정확한 값은 오름차순으로 먼저 씀**: JS 객체는 정수 키를 다른 키보다 앞에 두므로, `{ one: "...", 0: "...", other: "..." }`는 코어 매크로와 다른 메시지, 다른 ID를 만듦. `{ 0: "...", 1: "...", one: "...", other: "..." }`로 씀
- **`t`와 JSX가 없음**: `msg`로 정의하고 `i18n._`로 번역함. `const t = i18n.t`로 줄여 써도 됨
- **`plural`, `select`, `selectOrdinal`은 `msg` 안에서 씀**: 단독으로는 런타임에 디스크립터를 돌려주지만 빌드 단계가 컴파일하면 코어 매크로처럼 번역된 문자열이 됨. `msg` 안에서는 두 경우 결과가 같음
- **컴파일하지 않으면 원문이 번들에 남음**: 컴파일 타임 매크로는 프로덕션에서 원문을 제거할 수 있음

`experimental.runtimeMacro`가 켜져 있으면 Babel 매크로 플러그인과 Vite 네이티브 변환이 이 import도 빌드 타임에 코어 매크로처럼 컴파일한다. SWC 플러그인은 Lingui 설정을 읽지 않으므로 `corePackage` 옵션에 `@lingui/core/runtime-macro`를 추가한다. 컴파일하지 않아도 코드는 그대로 동작한다.

### 타입과 이벤트

```ts
type AllMessages = { [locale: string]: CompiledMessage };

// 메시지 ID와 번역의 매핑. 컴파일된 메시지는 함수일 수 있음
type Messages = { [messageId: string]: string | Function };
```

| 이벤트 | 발생 시점 |
| --- | --- |
| `change` | 로케일 변경, 카탈로그 로드, 기본 변수나 포매터 갱신 **후**. 인자 없음 |
| `missing` | 활성 로케일에 없는 번역을 `i18n.t`로 요청했을 때. `event.locale`과 `event.id`를 줌 |

```ts
i18n.on("missing", (event) => {
  alert(`Translation in ${event.locale} for ${event.id} is missing!`);
});
```

## @lingui/react

> 원문: https://lingui.dev/ref/react

`@lingui/react`는 Lingui 코어를 React에 통합해, 활성 언어나 보간 변수가 바뀌면 UI를 자동으로 갱신하는 컴포넌트를 제공한다.

### 번역 렌더링

모든 i18n 컴포넌트는 기본적으로 감싸는 태그 없이 순수 텍스트로 번역을 렌더링한다. 전역으로는 `I18nProvider`의 `defaultComponent`로, 개별 컴포넌트에서는 `render`나 `component` prop으로 바꾼다.

| prop | 타입 | 설명 |
| --- | --- | --- |
| `className` | string | `<span>`에 붙일 클래스. `render`를 문자열로 줄 때 내장 컴포넌트에만 적용됨 |
| `render` | `(props) => Element \| null` | 번역을 렌더링할 커스텀 콜백 |
| `component` | `Component \| null` | 번역을 감쌀 React 컴포넌트 |
| `comment` | string | 추출기가 수집하는 번역가 주석 |

`render` 콜백과 `component`는 `TransRenderProps`를 받는다.

```ts
type TransRenderProps = {
  id: string; // 메시지 ID
  translation: React.ReactNode; // 번역된 메시지
  children: React.ReactNode; // translation과 같음. children을 기대하는 컴포넌트 호환용
  message?: string | null; // 컴파일된 메시지(보통 필요 없음)
};
```

- `render`와 `component`는 동시에 쓸 수 없음
- 둘 다 `null`로 주면 전역 `defaultComponent`를 무시하고 감싸지 않은 문자열을 렌더링함
- `component`는 `asChild` 패턴으로 중첩 요소를 지원함

```jsx
import { Text } from "react-native";

<Trans component={Text}>Link to docs</Trans>;
// <Text>Link to docs</Text>

<Trans render={({ translation }) => <Icon label={translation} />}>Sign in</Trans>;
// <Icon label="Sign in" />
```

### I18nProvider

하위 트리의 모든 컴포넌트에 Lingui context를 제공하며 앱 최상위에 렌더링한다. 로케일이 활성화된 뒤에만 자식을 렌더링하므로 `i18n`에 의존하는 컴포넌트는 항상 번역에 접근할 수 있다. 또 `i18n` 객체의 change 이벤트를 구독해서 메시지가 갱신되거나 새 로케일이 활성화되면 Lingui context를 쓰는 모든 컴포넌트를 다시 렌더링한다. `LinguiContext` 객체도 export하지만 기본 동작이 맞지 않는 고급 상황에서만 쓴다.

| prop | 타입 | 설명 |
| --- | --- | --- |
| `i18n` | `I18n` | `I18n` 인스턴스(보통 `@lingui/core`에서 import한 것) |
| `children` | `React.ReactNode` | 자식 노드 |
| `defaultComponent` | `React.ComponentType` | 번역 문자열을 감쌀 컴포넌트(선택) |

### useLingui

Lingui context에 접근하는 훅이다.

| 키 | 타입 | 설명 |
| --- | --- | --- |
| `i18n` | `I18n` | `I18nProvider`에 넘긴 인스턴스 |
| `_` | `I18n[_]` | `i18n._`와 같지만 참조가 context 갱신마다 바뀜 |
| `defaultComponent` | `React.ComponentType` | `I18nProvider`에 넘긴 `defaultComponent` |

`useLingui`를 쓰는 컴포넌트는 로케일이나 카탈로그가 바뀌면 다시 렌더링되지만, `i18n` 객체 참조는 바뀌지 않아 메모이제이션과 함께 쓰면 예상치 못한 동작이 생긴다. `_`는 context가 갱신될 때마다 참조가 바뀌므로 훅 의존성으로 안전하게 쓸 수 있다. 매크로 버전 `useLingui`의 `t`도 마찬가지다.

```jsx
import { msg } from "@lingui/core/macro";
import { useLingui } from "@lingui/react";

const CurrentLocale = () => {
  const { _, i18n } = useLingui();

  return (
    <span>
      {_(msg`Current locale`)}: {i18n.locale}
    </span>
  );
};
```

### 런타임 Trans

매크로를 쓰는 편이 훨씬 편하지만, 저수준 `Trans` 컴포넌트를 직접 쓸 수도 있다. 이때 `id`가 번역할 메시지를 식별한다.

| prop | 설명 |
| --- | --- |
| `id` | 메시지 ID |
| `message` | 기본 메시지 |
| `values` | 메시지에 보간할 변수 |
| `components` | 포맷에 쓸 컴포넌트 |
| `comment` | 번역가 주석 |

```jsx
import { Trans } from "@lingui/react";

<Trans id="my.message" message="Hello World" />
<Trans id="greeting" message="Hello {name}" values={{ name: "Arthur" }} />
<Trans id="hello.world" message="Hello world" comment="A message that greets the user" />
<Trans
  id="link"
  message="Read <link>Description</link> below."
  components={{ link: <a href="/docs">Documentation</a> }}
/>

// 매크로를 못 쓸 때의 복수형
<Trans
  id="application.pages.carsList"
  message="{count, plural, =1 {# car} other {# cars}}"
  values={{ count: cars.length }}
/>
```

## @lingui/solid

> 원문: https://lingui.dev/ref/solid

`@lingui/solid`는 React 바인딩과 구조가 같고, Solid의 반응성에 맞춰 몇 가지가 다르다.

- `I18nProvider`는 change 이벤트를 구독해 컴포넌트를 다시 렌더링하는 대신 Lingui context를 쓰는 계산(computation)을 갱신함
- `useLingui`가 주는 `i18n`은 Solid 시그널(`Accessor<I18n>`)이므로 반응해야 하는 JSX나 계산 안에서 `i18n()`으로 호출함. `defaultComponent`도 accessor임
- `_`는 현재 Lingui context에 바인딩된 `i18n._`로, Solid 계산 안에서 안전하게 호출할 수 있음
- `render`는 `JSXElement`를 돌려주고, `TransRenderProps`의 `translation`과 `children`도 `JSXElement`임
- 런타임 `Trans`의 `components`에는 `(props) => <a href="/docs">{props.children}</a>`처럼 컴포넌트 함수를 줌

```jsx
import { msg } from "@lingui/core/macro";
import { useLingui } from "@lingui/solid";

const CurrentLocale = () => {
  const { _, i18n } = useLingui();

  return (
    <span>
      {_(msg`Current locale`)}: {i18n().locale}
    </span>
  );
};
```

## @lingui/vue

> 원문: https://lingui.dev/ref/vue

`@lingui/vue`는 Vue 3(3.4 이상)용 바인딩이다. 컴포넌트와 composable에 더해, 단일 파일 컴포넌트의 템플릿에서 Lingui 매크로를 쓸 수 있게 하는 템플릿 컴파일러 변환을 제공한다.

### Vite 통합

`@lingui/vue/vite`의 `linguiVue` 플러그인이 두 가지를 연결한다. `vue()` 뒤에 둔다.

1. `@vitejs/plugin-vue`에 템플릿 변환을 등록해 `<template>` 안에서 매크로가 동작하게 함
2. `@lingui/core/macro`나 `@lingui/vue/macro`를 import하는 `.vue`, `.js`, `.ts`, `.jsx`, `.tsx` 모듈에 Babel 매크로 플러그인을 실행함

| 옵션 | 설명 |
| --- | --- |
| `descriptorFields` | 컴파일된 코드에 남길 디스크립터 필드(`"auto"`, `"all"`, `"id-only"`, `"message"`). 프로덕션은 `"id-only"`, 그 외는 `"all"`이 기본 |
| `template` | 템플릿 변환 옵션. `linguiTemplateTransform`을 직접 등록할 때는 `false` |
| `macro` | `false`면 Babel 매크로 변환을 건너뜀. `@rolldown/plugin-babel`과 `linguiTransformerBabelPreset`을 쓸 때 |
| `cwd`, `configPath`, `skipValidation` | Lingui 설정 탐색 옵션. `@lingui/vite-plugin`과 같음 |

Vue JSX는 `@vitejs/plugin-vue-jsx`가 컴파일한다. `.jsx`/`.tsx`에서 `@lingui/vue/macro`를 import하면 플러그인 순서와 관계없이 `linguiVue()`가 `vueJsx()`보다 먼저 매크로를 변환한다.

Nuxt는 `@vitejs/plugin-vue`와 `@vitejs/plugin-vue-jsx`를 직접 등록하므로 Lingui 플러그인만 Vite 옵션에 추가한다. `i18n` 인스턴스는 Nuxt 플러그인에서 만든다. Nuxt 플러그인은 서버에서는 요청마다, 클라이언트에서는 페이지 로드마다 한 번 실행되므로 SSR에 꼭 맞는다. Lingui 설정의 `catalogs[].include`는 `app` 디렉터리를 가리키게 하고 `extractors`에 Vue 추출기를 넣는다.

```ts
// nuxt.config.ts
export default defineNuxtConfig({
  vite: {
    plugins: [linguiVue(), lingui()],
  },
});
```

```ts
// app/plugins/lingui.ts
import { setupI18n } from "@lingui/core";
import { createLingui } from "@lingui/vue";
import { messages as en } from "../../locales/en.po";
import { messages as fr } from "../../locales/fr.po";

export default defineNuxtPlugin((nuxtApp) => {
  const locale = useRequestURL().searchParams.get("lang") === "fr" ? "fr" : "en";
  const i18n = setupI18n({ locale, messages: { en, fr } });

  nuxtApp.vueApp.use(createLingui({ i18n }));
});
```

### 템플릿 변환

Vue 템플릿은 Babel이 아니라 Vue 컴파일러가 컴파일하므로 Babel 매크로가 볼 수 없다. `@lingui/vue/compiler`의 `linguiTemplateTransform()`은 Vue 컴파일러 노드 변환으로, `<template>` 안의 매크로를 컴파일한다.

- `<Trans>`, `<Plural>`, `<Select>`, `<SelectOrdinal>` 요소
- 보간, 바인딩된 속성, `v-on` 핸들러, `v-for` 소스 안의 `` t`...` `` 태그드 템플릿과 `t({ ... })` 디스크립터 호출

`linguiVue()`가 자동으로 등록하며, `vue({ template: { compilerOptions: { nodeTransforms: [linguiTemplateTransform()] } } })`로 직접 등록할 수도 있다.

| 옵션 | 설명 |
| --- | --- |
| `descriptorFields` | 템플릿에 남길 디스크립터 필드. `"auto"`는 프로덕션에서 `id`만 남김 |
| `tags` | 매크로 컴포넌트 태그 이름. 대소문자 무시, kebab-case 허용 |
| `macroNames` | 템플릿 표현식에서 인식할 매크로 이름(`t`, `plural`, `select`, `selectOrdinal`, `ph`) |
| `placeholderAttribute`, `placeholderDefaults` | `macro.jsxPlaceholderAttribute`, `macro.jsxPlaceholderDefaults`와 같음 |

변환은 JSX 매크로와 같은 메시지 디스크립터를 만든다. 인라인 요소는 인덱스가 붙은 이름 있는 슬롯으로 옮겨져 속성, 바인딩, 이벤트 리스너가 모두 템플릿에 남는다.

```vue
<template>
  <Trans>Hello <b>{{ name }}</b>, read the <a :href="url" @click="track">docs</a>.</Trans>
</template>

<!-- ↓ ↓ ↓ ↓ ↓ ↓ -->

<template>
  <Trans v-bind="{ id: 'YFoG-s', message: 'Hello <0>{name}</0>, read the <1>docs</1>.', values: { name } }">
    <template #0><b /></template>
    <template #1><a :href="url" @click="track" /></template>
  </Trans>
</template>
```

표현식 안의 `` t`...` ``는 `useLingui`가 돌려준 `t` 함수 호출로 컴파일된다. `<script setup>`에서는 `Trans`, `Plural`, `Select`, `SelectOrdinal`, `useLingui`를 `@lingui/vue/macro`에서 import하면 Babel 매크로가 컴파일된 템플릿의 참조를 `@lingui/vue` 런타임 컴포넌트로 바꾼다. Babel 단계가 없으면 `@lingui/vue`에서 직접 import한다.

```vue
<script setup>
import { useLingui } from "@lingui/vue/macro";

const { t } = useLingui();
</script>

<template>
  <input :placeholder="t`Search`" />
  <p>{{ t`Hello ${name}` }}</p>
</template>

<!-- ↓ ↓ ↓ ↓ ↓ ↓ -->

<template>
  <input :placeholder="t({ id: 'A1taO8', message: 'Search' })" />
  <p>{{ t({ id: "OVaF9k", message: "Hello {name}", values: { name } }) }}</p>
</template>
```

#### 제약

- 매크로를 이름으로 매칭하고 `<script setup>`의 import는 보지 않음. 내용이 있는 모든 `<Trans>`, `other`가 있는 모든 `<Plural>`·`<Select>`·`<SelectOrdinal>`, 모든 `` t`...` ``·`t({ id, message })`가 컴파일되므로, 다른 컴포넌트나 함수와 이름이 겹치면 `tags`, `macroNames`로 이름을 바꿈
- `v-if`, `v-else`, `v-for`, `v-slot`은 매크로 요소 자체에는 쓸 수 있지만 메시지 안의 요소에는 쓸 수 없음. 조건이나 반복은 `<Trans>` 밖으로 뺌
- 메시지 안에 `<slot>` 아웃렛을 둘 수 없음
- `{{ }}` 보간 안에는 `${{ name: value }}`를 쓸 수 없음. 닫는 중괄호가 보간을 끝내므로 `${ph({ name: value })}`를 씀
- 메시지 안 요소의 템플릿 ref와 커스텀 디렉티브는 보존되지 않음. 요소가 번역된 내용으로 다시 만들어지기 때문임
- 공백은 Vue 컴파일러의 `whitespace` 전략을 따름. 기본 `condense`에서는 메시지 경계의 공백을 자르고 연속 공백을 합침. 메시지 ID가 이 옵션에 의존하므로 빌드에서 `whitespace`, `delimiters` 같은 `compilerOptions`를 바꿨다면 추출기에도 같은 값을 줌

#### 서버 사이드 렌더링

템플릿 변환은 서버 빌드에도 적용되고(Vue SSR 컴파일러가 사용자 노드 변환을 유지함), `Trans`는 `renderToString`으로 렌더링한 뒤 불일치 없이 하이드레이션된다. SSR 앱에는 두 규칙이 적용된다.

- 동시 요청끼리 로케일이 새지 않도록 `@lingui/core`의 공유 싱글턴 대신 요청마다 `setupI18n()`으로 인스턴스를 만듦
- 서버에서는 렌더링 전에, 클라이언트에서는 마운트 전에 로케일을 활성화함. `I18nProvider`는 로케일이 활성화될 때까지 아무것도 렌더링하지 않아 하이드레이션 불일치가 생김

`render`, `component`, `defaultComponent`가 없으면 `Trans`는 프래그먼트를 렌더링하고, 서버 HTML에 `<!--[-->`, `<!--]-->` 마커가 생긴다. 다른 텍스트 옆의 번역을 하이드레이션하려면 Vue에 이 마커가 필요하다.

```ts
// src/entry-server.ts
import { createSSRApp, h } from "vue";
import { renderToString } from "vue/server-renderer";
import { setupI18n } from "@lingui/core";
import { I18nProvider } from "@lingui/vue";
import App from "./App.vue";

export async function render(locale: string, messages: Messages) {
  const i18n = setupI18n({ locale, messages: { [locale]: messages } });

  const app = createSSRApp({
    render: () => h(I18nProvider, { i18n }, { default: () => h(App) }),
  });

  return renderToString(app);
}
```

### 컨텍스트와 렌더링

렌더링 규칙은 React와 같고, `render`는 `VNodeChild`를 돌려주며 `component`에는 컴포넌트 대신 `"p"` 같은 태그 이름도 줄 수 있다. `component`로 준 컴포넌트는 `TransRenderProps`를 props로, 번역을 기본 슬롯으로 받는다. 컴포넌트에 `id`, `message`, `translation` props를 선언하지 않으면(또는 `inheritAttrs: false`가 아니면) Vue가 이들을 루트 요소의 속성으로 렌더링한다.

context는 Vue의 provide/inject로 전달하고, 고급 상황을 위해 `LinguiInjectionKey` 심벌을 export한다. 제공 방법은 두 가지다.

| 방법 | 특징 |
| --- | --- |
| `I18nProvider` 컴포넌트 | `:i18n`, `:default-component` prop. 로케일이 활성화된 뒤에만 자식을 렌더링함 |
| `createLingui({ i18n, defaultComponent })` 플러그인 | `createApp(App).use(createLingui({ i18n }))`. 앱 전체에 context를 제공하지만 `i18n.activate()`를 기다리지 않고 렌더링함 |

`useLingui` composable의 반환값은 다음과 같다.

| 키 | 타입 | 설명 |
| --- | --- | --- |
| `i18n` | `ShallowRef<I18n>` | 로케일이나 카탈로그가 바뀔 때마다 트리거되는 shallow ref |
| `_` | `I18n["_"]` | 현재 context에 바인딩된 `i18n._`. `computed` 안에서 안전하게 호출할 수 있음 |
| `t` | `I18n["_"]` | `_`의 별칭. 템플릿 변환이 컴파일한 템플릿이 호출함 |
| `defaultComponent` | `Component` | `I18nProvider`에 넘긴 값 |

`computed`나 렌더 함수에서 `i18n.value.locale`을 읽으면 갱신에 반응한다. 템플릿과 `<script setup>`에서는 ref가 자동으로 풀리므로 `{{ i18n.locale }}`로 쓰면 된다. 매크로 버전 `useLingui`의 `t`는 스크립트와 템플릿 모두에서 쓰이므로 `<script setup>`에서 `useLingui()`를 한 번만 호출하면 된다.

```vue
<script setup>
import { computed } from "vue";
import { msg } from "@lingui/core/macro";
import { useLingui } from "@lingui/vue";

const { _, i18n } = useLingui();
const label = computed(() => _(msg`Current locale`));
</script>

<template>
  <span>{{ label }}: {{ i18n.locale }}</span>
</template>
```

### 런타임 Trans

`Plural`, `Select`, `SelectOrdinal`은 `Trans`의 별칭으로 export된다. 템플릿 변환이 이들을 `Trans` 디스크립터로 컴파일하므로, 별칭은 Babel 단계 없이 템플릿이 이름을 해석하게 해 줄 뿐이다. 런타임 `Trans`는 `id`, `message`, `values`, `components`(인라인 요소에 쓸 VNode, 컴포넌트, 태그 이름) prop을 받고, `components` 대신 이름 있는 슬롯을 쓸 수 있다. `0`(또는 `link`) 슬롯이 `<0>`(또는 `<link>`) 플레이스홀더의 요소가 된다.

```vue
<template>
  <Trans id="link" message="Read <link>Description</link> below.">
    <template #link><a href="/docs" /></template>
  </Trans>

  <Trans id="link" message="Read <link>Description</link> below." :components="{ link: h('a', { href: '/docs' }) }" />
</template>
```

정적 `id`, `message`, `comment`, `context` 속성은 매크로처럼 추출되고 프로덕션에서 제거된다. `:message`처럼 바인딩한 속성은 런타임에만 알 수 있어 추출되지 않으므로, 동적으로 고르는 메시지에는 `msg` 매크로를 쓴다.
