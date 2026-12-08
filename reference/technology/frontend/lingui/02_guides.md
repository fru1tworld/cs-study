# Lingui 가이드

## 메시지 추출 (Message Extraction)

> 원문: https://lingui.dev/guides/message-extraction

메시지 추출은 코드베이스를 훑어 정의된 메시지를 모두 찾아 카탈로그에 모으는 과정이다. 개발자는 소스 코드에 바로 메시지를 정의하고, 추출 도구가 이를 자동으로 수집해 카탈로그를 소스와 동기화한다. 추출기는 코드를 실행하지 않고 정적으로 분석하므로 정적으로 정의된 단순한 메시지만 수집한다.

### 매크로 사용

매크로는 빌드 타임에 실행되는 JavaScript 변환기로, 원래 함수 호출 대신 매크로가 돌려준 값이 번들에 인라인된다. 추출기는 모든 매크로 사용을 지원한다.

```tsx
import { t } from "@lingui/core/macro";
import { Trans } from "@lingui/react/macro";

t`Message`;

t({
  id: "custom.id",
  message: "Message with custom ID",
});

const jsx = <Trans>Hi, my name is {name}</Trans>;
```

### 매크로 없이 사용

흔하지는 않지만 매크로 없이도 쓸 수 있다. 추출기는 `i18n._`, `i18n.t` 호출과 `ctx.i18n.t()`처럼 다른 멤버 표현식을 거친 호출을 찾는다. 이름으로만 매칭하고 실제로 Lingui 패키지에서 import했는지는 확인하지 않는다.

```ts
i18n.t("message.id");
i18n.t({ id: "message.id" });
ctx.i18n._("message.id");
ctx.request.i18n.t("message.id");
```

특정 호출을 추출에서 빼려면 `lingui-extract-ignore` 주석을 붙인다.

```ts
/* lingui-extract-ignore */
ctx.i18n.t("Message");
```

### lingui-set 주석 지시자

`lingui-set` 지시자는 이후 나오는 매크로 호출에 `context`나 `comment`를 일괄 적용한다. 값은 다른 지시자로 덮어쓰거나 `lingui-reset`으로 지울 때까지 유지된다.

```ts
import { t } from "@lingui/core/macro";

// lingui-set context="settings" comment="Settings page"
const msg1 = t`Save`;
const msg2 = t`Cancel`;
```

### 명시적 표시

호출식 외에도 `/** i18n */`(또는 `/* i18n */`) 주석을 앞에 붙인 문자열 리터럴과 메시지 디스크립터를 추출한다.

```ts
const messageDescriptor: MessageDescriptor = /** i18n */ { id: "Description", comment: "description" };
const stringLiteral = /** i18n */ "Message";
```

### 지원하지 않는 패턴

추출기는 변수나 함수 호출에서 메시지를 꺼내지 못하고, 다른 곳에 정의된 변수 값을 따라가지도 못한다. 메시지는 호출 위치에 직접 써야 한다.

```ts
// ❌ 추출되지 않음
const message = "Message";
i18n.t(message);

// ✅ 추출됨
i18n.t("Message");
```

### 소스 파일 찾기

추출기가 소스 파일을 찾는 방법은 글롭 패턴과 의존성 트리 탐색 두 가지다.

기본은 글롭 패턴이다. 설정 파일의 `catalogs` 속성에 지정한 패턴으로 메시지가 들어 있는 파일을 찾는다. 대부분의 프로젝트에는 이 방식으로 충분하지만, Next.js 같은 멀티 페이지 앱에서는 모든 페이지의 메시지가 카탈로그 하나에 모여 페이지를 이동할 때마다 쓰지도 않는 메시지까지 로드하게 된다.

이 문제를 위해 실험적 추출기(`experimental-extractor`)가 있다. 글롭 대신 파일의 의존성 트리를 따라 import를 탐색하므로 페이지마다 필요한 메시지만 담은 카탈로그를 만든다. 공통 컴포넌트의 메시지는 여러 카탈로그에 중복되지만 기존 방식보다 훨씬 낫다. 실험적 기능이라 semver 적용 대상이 아니다.

```ts
module.exports = {
  // catalogs는 비워 둔다
  catalogs: [],
  experimental: {
    extractor: {
      // 엔트리 포인트 글롭. Next.js 페이지를 모두 찾는다
      entries: ["<rootDir>/src/pages/**/*.tsx"],
      // src/pages/faq.tsx -> src/pages/locales/faq/en.po
      output: "<rootDir>/{entryDir}/locales/{entryName}/{locale}",
    },
  },
};
```

```bash
lingui extract-experimental
```

#### 번들러 설정

실험적 추출기는 내부적으로 번들러를 써서 의존성을 해석하고 트리 셰이킹한다. 기본은 esbuild이고 rolldown이나 직접 구현한 번들러도 쓸 수 있다.

Vite 기반 도구를 쓴다면 rolldown을 권한다. Vite가 rolldown(또는 rollup)으로 동작하므로 추출 결과가 실제 빌드와 더 비슷해지고, Vite 설정 일부를 재사용할 수도 있다. 트리 셰이킹도 더 강력해서 카탈로그가 더 작고 정확하다. 번들러는 런타임 코드를 만들지 않고 추출에만 쓰이므로, 공격적인 `smallest` 프리셋을 써도 보통 사이드 이펙트 걱정이 없다.

```ts
import { defineConfig } from "@lingui/conf";
import { createRolldownBundler } from "@lingui/cli/bundlers/rolldown";

export default defineConfig({
  locales: ["en", "fr"],
  catalogs: [],
  experimental: {
    extractor: {
      entries: ["<rootDir>/src/pages/**/*.tsx"],
      output: "<rootDir>/{entryDir}/locales/{entryName}/{locale}",
      bundler: createRolldownBundler({
        // tsconfig의 @/ 별칭을 쓴다면 includeDeps에 접두사를 넣고 tsconfig 해석을 켠다
        includeDeps: ["@/"],
        resolveRolldownOptions: (options) => ({
          ...options,
          tsconfig: true,
          treeshake: "smallest",
        }),
      }),
    },
  },
});
```

별칭을 `includeDeps`에 넣어야 하는 이유는 추출기의 외부 모듈 필터가 rolldown이 tsconfig 경로 매핑을 해석하기 전에 실행되기 때문이다.

| 옵션 | 설명 |
| --- | --- |
| `includeDeps` | external로 두지 않고 번들에 포함할 패키지. 메시지를 담은 내부 패키지에 씀 |
| `excludeExtensions` | external로 둘 확장자(`css`, `svg` 등). 적절한 기본값이 있음 |
| `macroTransform` | 번들링 중 적용할 네이티브 매크로 변환 옵션 |
| `resolveEsbuildOptions`, `resolveRolldownOptions` | 번들러별 옵션을 완전히 제어하는 resolver 함수 |

두 내장 번들러는 `@lingui/native-tools`로 번들링 중에 매크로를 네이티브로 변환한다. 매크로 옵션은 Lingui 설정에서 읽으므로 대개 설정할 것이 없다. `macroTransform.macro`로 `corePackage`, `jsxPackage`, `jsxPlaceholderAttribute` 등을 덮어쓸 수 있지만 `descriptorFields`는 추출 중 항상 `"all"`이다. `macroTransform.parser`는 `.swcrc`의 `jsc.parser`와 같은 SWC 파서 옵션이고, 직접 지정하면 기본값을 대체하므로 데코레이터가 필요하면 `decorators: true`를 직접 넣는다.

직접 번들러를 구현하려면 `ExperimentalExtractorBundler` 인터페이스를 따른다. `bundle(entryPoints, outDir, linguiConfig)`가 청크 그래프(`{ chunks: BundleChunk[] }`)를 돌려주면 CLI가 이를 순회해 공유 청크가 어느 엔트리에 속하는지 판단한다. 구현 시 두 가지를 지켜야 한다.

- 매크로 변환은 번들링이 끝난 뒤가 아니라 번들링 **중에** 각 파일에 적용해야 함. 매크로 변환은 작성된 원본 코드를 대상으로 설계되어 합쳐진 번들에서는 제대로 동작하지 않음
- 출력 파일에 **인라인 소스맵**을 넣어야 함. 없으면 카탈로그의 `#:` 출처가 원본이 아닌 번들 결과를 가리킴

#### 트리 셰이킹 주의점

카탈로그의 정확도는 트리 셰이킹에 크게 좌우된다. 코드가 트리 셰이킹 가능하다고 생각해도 실제로는 예상과 다르게 동작해 원치 않는 문자열이 카탈로그에 들어갈 수 있다.

```ts
import { msg } from "@lingui/core/macro";

export const species = {
  Cardano: [
    { startsAt: 0, name: msg`Ghost`, icon: "Ghost" },
    { startsAt: 0.000001, name: msg`Plankton`, icon: "Plankton" },
  ],
};
```

`species`를 쓰지 않으면 제거될 것 같지만, `msg` 호출에 사이드 이펙트가 있을 수 있다고 보고 번들러가 객체 전체를 남길 수 있다. 객체를 IIFE로 감싸고 `/* @__PURE__ */` 주석을 붙이면 쓰이지 않을 때 안전하게 제거해도 된다고 번들러에 알릴 수 있다.

### 지원 소스 타입

추출기는 TypeScript, Flow, JavaScript(Stage 3)를 기본 지원한다. Stage 0~2 실험적 문법이나 Vue, Svelte 같은 커스텀 문법은 커스텀 추출기를 만들어 처리한다.

## 명시적 ID와 생성 ID (Explicit vs Generated IDs)

> 원문: https://lingui.dev/guides/explicit-vs-generated-ids

명시적 ID는 개발자가 `index.header.title`, `modal.buttons.cancel`처럼 직접 붙이는 식별자다. 생성 ID는 라이브러리가 원문과 컨텍스트로 자동 생성하는 짧은 해시다.

```jsx
<Trans id="index.header.title">Lingui example</Trans>
// { id: "index.header.title", message: "Lingui example" }

<Trans>Lingui example</Trans>
// { id: "MbT6FE", message: "Lingui example" }
```

### 생성 ID의 장점

- **이름 짓기 문제가 없음**: 앱의 모든 문장에 이름을 붙일 필요 없이 Lingui가 원문에서 짧은 해시를 생성함
- **개발 경험**: ID를 고민하지 않고 코드에 집중할 수 있음. UI 문자열을 검색하면 번역 JSON 파일이 아니라 그 문자열을 쓰는 코드로 바로 이동함
- **중복 제거**: 같은 메시지는 자동으로 합쳐져 번역가가 같은 문장을 반복해서 번역하지 않음. 단어 수로 과금하는 번역이라면 비용이 줄어듦
- **작은 번들**: `MbT6FE` 같은 ID는 `index.header.title`보다 짧음
- **충돌 방지**: 앱이 커져도 명시적 ID처럼 서로 충돌하지 않음
- **가독성 문제 없음**: 번역가는 카탈로그에서 원문을 보고, ID는 뒤에 숨어 있어 사람이 볼 일이 거의 없음

### 명시적 ID의 장점

- **제어**: 개발자가 이름과 할당을 완전히 통제할 수 있음
- **느슨한 결합**: ID가 메시지와 분리되어 원문이 바뀌어도 ID는 그대로임. TMS를 쓰는 팀에서는 비개발자도 문자열을 쉽게 고칠 수 있음
- **가독성**: 의미 있는 이름이어서 개발자, 번역가, 콘텐츠 작성자가 용도를 파악하기 쉬움
- **예측 가능성**: 버전이 바뀌어도 ID가 안정적으로 유지됨
- 명시적 ID를 쓴다면 [타입 있는 메시지 ID](#타입-있는-메시지-id-typed-message-ids)로 자동 완성과 컴파일 타임 검증을 받을 수 있음

어느 쪽을 고를지는 프로젝트 요구에 달렸지만, Lingui의 장점은 생성 ID에서 가장 잘 드러난다.

### 컨텍스트

생성 ID를 쓰면 같은 텍스트는 같은 ID로 추출되어 한 번만 번역된다. 그런데 "right"가 "you are right"의 "옳은"과 "turn right"의 "오른쪽"처럼 같은 텍스트가 다른 뜻일 수 있다. `context`를 붙이면 텍스트가 같아도 다른 ID로 추출되어 따로 번역된다. ID 방식과 관계없이 컨텍스트는 번역가가 원문을 정확히 해석하는 데 도움이 된다.

```jsx
import { Trans } from "@lingui/react/macro";

<Trans context="direction">right</Trans>;
<Trans context="correctness">right</Trans>;

// ↓ ↓ ↓ ↓ ↓ ↓

import { Trans } from "@lingui/react";

<Trans id={"d1wX4r"} message="right" />;
<Trans id={"16eaSK"} message="right" />;
```

JSX가 아닌 매크로에서는 `msg({ message: "right", context: "direction" })`처럼 디스크립터로 준다.

### 사용법 요약

| 방식 | JSX 매크로 | 코어 매크로 |
| --- | --- | --- |
| 생성 ID | `<Trans>Lingui example</Trans>` | `` msg`Hello World` `` |
| 명시적 ID | `<Trans id="msg.header">Lingui example</Trans>` | `` msg({ id: "msg.greeting", message: `Hello World` }) `` |

`plural`, `select`, `selectOrdinal`에 명시적 ID를 주려면 `msg` 안에 넣는다.

```jsx
import { msg, plural } from "@lingui/core/macro";

msg({
  id: "msg.caption",
  message: plural(count, {
    one: "# image caption",
    other: "# image captions",
  }),
});
```

ESLint 규칙 `require-implicit-id`로 생성 ID를, `require-explicit-id`로 명시적 ID를 강제할 수 있다.

## 번역가 친화적 메시지 (Translator-friendly Messages)

> 원문: https://lingui.dev/guides/translator-friendly-messages

번역가는 UI를 거의 보지 못한다. 화면 없이 카탈로그의 메시지를 순서도 없이 하나씩 볼 뿐이고, AI 번역 도구도 마찬가지다. 메시지만으로 알 수 없는 정보는 모두 추측이 되고, 추측은 출시 후에야 발견되는 버그가 된다. 이 가이드는 그 빠진 정보를 메시지에 담는 방법과 이를 ESLint 플러그인으로 강제하는 방법을 다룬다.

### 문장을 쪼개지 않기

가장 흔한 맥락 손실은 문장을 조각내는 것이다. 언어마다 어순, 문법, 일치가 달라서 번역가는 문장 전체가 있어야 올바른 문장을 만들 수 있다.

```jsx
// ❌ 서로 관계없는 메시지 세 개. 번역에서 순서를 바꿀 수 없음
<Trans>You have</Trans> {count} <Trans>unread messages</Trans>

// ✅ 플레이스홀더가 있는 메시지 하나와 ICU 복수형
<Plural value={count} one="You have # unread message" other="You have # unread messages" />
```

마크업도 같다. `Trans`는 인라인 요소가 섞인 문장을 문자열 하나로 추출하므로, 번역가가 링크를 자기 언어에 맞는 위치로 옮길 수 있다. 성별 같은 문법적 변형도 코드에서 분기하지 말고 `select`로 처리해 모든 변형을 한 메시지에 둔다.

| ESLint 규칙 | 잡아내는 패턴 |
| --- | --- |
| `no-single-variables-to-translate` | `` t`${value}` ``, `<Trans>{value}</Trans>` |
| `no-single-tag-to-translate` | `<Trans><b>{value}</b></Trans>` |
| `no-trans-inside-trans` | 중첩된 `Trans`로 쪼개진 문장 |

세 규칙 모두 recommended 설정에 포함된다.

### 플레이스홀더에 이름 붙이기

단순 변수는 자동으로 이름 있는 플레이스홀더가 되지만, 다른 표현식은 위치 플레이스홀더가 된다.

```js
t`Hello ${name}`; // Hello {name}
t`Hello ${user.name}`; // Hello {0}
t`Hello ${getUserName()}`; // Hello {0}
```

`{0}`만 보고는 이름인지 숫자인지 날짜인지, 관사나 격이 필요한지 알 수 없다. `ph` 매크로로 표현식에 이름을 붙인다. `plural`, `select`, JSX 매크로 등 표현식을 받는 곳이면 어디서나 쓸 수 있다. 표현식을 이름 좋은 변수로 먼저 빼도 결과는 같다.

```js
import { t, ph } from "@lingui/core/macro";

t`Hello ${ph({ name: user.name })}`; // Hello {name}
t`Due ${ph({ dueDate: formatDate(task.due) })}`; // Due {dueDate}
```

변수 이름이 곧 플레이스홀더 이름이므로 변수 이름을 바꾸면 메시지와 생성 ID도 바뀐다. `ph`는 둘을 분리해서 주변 코드를 리팩터링해도 레이블이 유지되게 한다.

남아 있는 위치 플레이스홀더는 PO 카탈로그에 원래 표현식을 주석으로 남긴다(`printPlaceholdersInComments`, 기본 켜짐). 다만 주석은 놓치기 쉽고 모든 번역 도구가 보여 주지도 않으므로 이름 붙이기를 대신할 수는 없다.

```po
#. placeholder {0}: user.name
msgid "Hello {0}"
msgstr ""
```

ESLint 규칙 `no-expression-in-message`(recommended)는 메시지 안의 멤버 표현식과 함수 호출을 보고한다. 단순 식별자, `ph()`, 중첩된 `plural`, `select`, `selectOrdinal`은 허용한다.

### 태그에 이름 붙이기

`Trans` 안의 인라인 요소는 기본적으로 `<0>`, `<1>`로 번호가 붙는다. 요소가 두세 개면 번역가는 어느 번호가 링크인지 추측해야 하고, 코드에서 요소 순서를 바꾸면 메시지가 조용히 바뀐다. 설정에서 의미 있는 이름을 한 번에 정할 수 있다.

```ts
// lingui.config.ts
export default defineConfig({
  macro: {
    jsxPlaceholderAttribute: "_t",
    jsxPlaceholderDefaults: {
      a: "link",
      strong: "bold",
      em: "emphasis",
      br: "br",
    },
  },
});
```

`jsxPlaceholderDefaults`는 태그 이름을 플레이스홀더 이름에 매핑하고, `jsxPlaceholderAttribute`는 개별 요소에 인라인으로 이름을 준다. 이 속성은 컴파일 결과에서 제거된다. 우선순위는 명시적 속성, 기본값, 숫자 인덱스 순이다.

```jsx
<Trans>
  Click <a href="/">here</a> and <em>read carefully</em>.
</Trans>;
// Click <link>here</link> and <emphasis>read carefully</emphasis>.

<Trans>
  Read the <a _t="docs" href="/docs">docs</a> or the <a _t="faq" href="/faq">FAQ</a>.
</Trans>;
// Read the <docs>docs</docs> or the <faq>FAQ</faq>.
```

- 플레이스홀더 이름은 메시지 하나에서 한 번만 쓸 수 있음. props가 다른 `<a>` 두 개는 둘 다 `link`가 되어 매크로가 번호를 매기는 대신 에러를 던지므로, 적어도 하나에 `_t`를 줘야 함. props가 없는 `<br />` 두 개처럼 완전히 같은 요소는 플레이스홀더 하나를 에러 없이 공유함
- TypeScript에서는 `declare module "react" { interface Attributes { _t?: string } }`로 속성을 선언함
- Babel 매크로와 SWC 플러그인 모두 지원함
- ESLint 규칙 `no-unnamed-tag-placeholders`는 여전히 숫자 태그로 추출될 요소를 보고함. recommended에는 없으므로 위 설정을 마친 뒤 켬

### 메시지의 의미 설명하기

플레이스홀더와 태그가 문장에 무엇이 들어가는지 알려 준다면, 주석과 컨텍스트는 문장이 무엇을 위한 것인지 알려 준다.

`comment`는 번역가를 위한 자유 형식 메모로, 카탈로그와 TMS에 남고 프로덕션 코드에서는 제거된다. UI 요소가 무엇인지, 어디에 나오는지, 길이 제한이 있는지, 명사인지 동사인지를 적는다. "Back", "Post", "Save", "Open" 같은 짧은 문자열일수록 꼭 필요하다.

```jsx
t({
  message: "Post",
  comment: "Verb: button that publishes the article. Keep it short, max 8 characters.",
});

<Trans comment="Shown in the empty state of the inbox, next to an illustration">No mail yet</Trans>;
```

`context`는 같은 원문을 구분한다. 텍스트가 명확한데 정보를 더하고 싶으면 `comment`를, 같은 텍스트에 번역이 두 개 필요하면 `context`를 쓴다. 컨텍스트는 생성 ID를 바꾸므로 이미 번역된 메시지에 추가하면 카탈로그에 새 항목이 생긴다. ESLint 규칙 `require-comment`는 모든 메시지에 직접 또는 `lingui-set`으로 주석을 요구한다. 의도적으로 엄격하므로 새 코드에 쓰거나 잘 알려진 문자열은 예외로 둔다.

### 파일 단위로 컨텍스트 설정하기

컴포넌트의 모든 매크로에 `comment`와 `context`를 넘기면 금방 지저분해지고, `` t`Save` `` 같은 태그드 템플릿에는 넘길 자리도 없다. `lingui-set`과 `lingui-reset` 지시자는 같은 파일에서 뒤따르는 모든 매크로에 값을 적용한다.

```jsx
// lingui-set context="settings" comment="Account settings page"
const title = t`Account`;
const save = t`Save`;

function Page() {
  return <Trans>Delete account</Trans>;
}
// lingui-reset
```

세 메시지 모두 `context="settings"`와 주석을 갖고 추출된다. 뒤에 오는 `lingui-set`은 현재 값에 병합되므로 파일 맨 위에 기본 컨텍스트를 두고 섹션마다 세분할 수 있고, 매크로에 직접 준 값은 항상 지시자보다 우선한다. 모든 호출을 감싸기 어려운 레거시 파일에 컨텍스트를 더하는 가장 싼 방법이자, 태그드 템플릿에 주석을 다는 유일한 방법이다. 리셋하지 않은 `lingui-set`은 나중에 파일에 추가되는 메시지에도 적용되므로 `require-directive-reset` 규칙으로 닫기를 강제한다.

### 소스 위치 알려 주기

PO 포매터는 메시지가 쓰인 위치를 기록한다.

```po
#: src/pages/Settings.tsx:42
#. Account settings page
msgctxt "settings"
msgid "Save"
msgstr ""
```

출처 주석은 `origins`와 `lineNumbers` 옵션으로 기본 활성화된다. 소스 참조를 보여 주는 TMS라면 번역가가 파일을 열어 주변 코드를 보고 모호함을 스스로 해소할 수 있다. 관계없는 편집마다 카탈로그가 바뀌는 것이 싫다면 `origins`는 켜 두고 `lineNumbers: false`로 둔다.

### 체크리스트

| 실천 | 강제 수단 |
| --- | --- |
| 메시지 하나에 문장 하나, 복수형은 ICU로 | `no-single-variables-to-translate`, `no-single-tag-to-translate`, `no-trans-inside-trans` |
| 이름 있는 플레이스홀더, `{0}` 금지 | `no-expression-in-message` |
| 이름 있는 태그, `<0>` 금지 | `no-unnamed-tag-placeholders`와 `macro.jsxPlaceholderAttribute`, `macro.jsxPlaceholderDefaults` |
| 짧거나 모호한 메시지에 주석 | `require-comment` 또는 `lingui-set comment` |
| 같은 문자열에 컨텍스트 | 리뷰, 파일별 `lingui-set context` |
| 지시자 닫기 | `require-directive-reset` |
| 카탈로그에 소스 참조 | `origins` 포매터 옵션(기본 켜짐) |

## 지연 번역 (Lazy Translations)

> 원문: https://lingui.dev/guides/lazy-translations

지연 번역은 메시지 번역을 렌더링 시점까지 미룬다. `msg` 매크로로 문자열을 표시하면 메시지 디스크립터가 만들어지고, 이를 변수에 저장하거나 넘겨 두었다가 나중에 렌더링한다. 모듈 최상위처럼 아직 로케일이 정해지지 않은 곳에서 메시지를 정의할 때 쓴다.

문자열로 번역하려면 디스크립터를 `i18n.t()`에 넘긴다.

```jsx
import { msg } from "@lingui/core/macro";
import { i18n } from "@lingui/core";

const favoriteColors = [msg`Red`, msg`Orange`, msg`Yellow`, msg`Green`];

export function getTranslatedColorNames() {
  return favoriteColors.map((color) => i18n.t(color));
}
```

React에서는 디스크립터의 `id`를 런타임 `Trans`에 넘긴다. 메시지가 이미 정의되어 있으므로 매크로가 아니라 `@lingui/react`의 런타임 `Trans`를 import한다.

```jsx
import { msg } from "@lingui/core/macro";
import { Trans } from "@lingui/react";

const favoriteColors = [msg`Red`, msg`Orange`, msg`Yellow`, msg`Green`];

export default function ColorList() {
  return (
    <ul>
      {favoriteColors.map((color) => (
        <li>
          <Trans id={color.id} />
        </li>
      ))}
    </ul>
  );
}
```

### 변수 값에 따라 메시지 고르기

API가 주는 상태 코드처럼 값에 따라 다른 메시지를 보여 줘야 할 때는 값과 디스크립터를 잇는 객체를 만든다.

```jsx
import { msg } from "@lingui/core/macro";
import { useLingui } from "@lingui/react";

const statusMessages = {
  ["STATUS_OPEN"]: msg`Open`,
  ["STATUS_CLOSED"]: msg`Closed`,
  ["STATUS_CANCELLED"]: msg`Cancelled`,
  ["STATUS_COMPLETED"]: msg`Completed`,
};

export default function StatusDisplay({ statusCode }) {
  const { _ } = useLingui();
  return <div>{_(statusMessages[statusCode])}</div>;
}
```

### 메모이제이션 함정

`useMemo` 의존성의 동작 때문에 로케일이 바뀌어도 번역이 갱신되지 않을 수 있다. `useLingui` 매크로가 주는 `t`는 Lingui context가 갱신될 때마다 참조가 바뀌므로 메모이제이션과 함께 써도 안전하다. 애초에 `useMemo`는 성능 최적화 도구라 번역을 메모이제이션할 필요가 없는 경우가 많고, 가능하면 이 문제가 없는 `Trans` 컴포넌트를 쓰기를 권한다.

```jsx
const welcomeMessage = msg`Welcome!`;

// ❌ 의존성이 비어 있어 갱신되지 않음
const buggyWelcome = useMemo(() => i18n.t(welcomeMessage), []);

// ❌ i18n 참조는 바뀌지 않으므로 역시 갱신되지 않음
const { i18n } = useLingui();
const buggyWelcome2 = useMemo(() => i18n.t(welcomeMessage), [i18n]);

// ✅ useLingui 매크로의 t를 의존성으로 씀
const { t } = useLingui();
const welcome = useMemo(() => t(welcomeMessage), [t]);
```

## 번들 크기 최적화 (Optimizing Bundle Size)

> 원문: https://lingui.dev/guides/optimizing-bundle-size

`<Trans>Hello world</Trans>`를 그대로 둔다면 같은 문자열이 소스 코드, 카탈로그의 키, 기본 언어 카탈로그의 값에 세 번 들어간다. 메시지 수백 개와 언어 몇 개를 곱하면 번들이 빠르게 커진다. Lingui는 두 가지로 이를 줄인다.

1. **메시지를 짧은 ID로 바꿈**: 빌드 시 `<Trans>Hello world</Trans>`가 `<Trans id="zfhb1" />` 같은 형태가 됨. 원문이 번들에서 빠져 공간을 아끼고, 번역만 있으면 되므로 중복도 사라짐
2. **프로덕션에서 메시지 컴파일러를 제거함**: `{count, plural, one {# item} other {# items}}` 같은 ICU 메시지는 런타임이 실행할 수 있는 형태로 컴파일해야 하는데, 컴파일러가 작지 않음. Lingui는 카탈로그를 컴파일할 때 미리 메시지를 컴파일해서 프로덕션에는 컴파일러를 보내지 않음

그래서 카탈로그가 JSON이어도 반드시 컴파일해야 한다. 컴파일은 파일 포맷 변환이 아니라 런타임이 실행할 수 있는 형태로 메시지를 바꾸는 과정이다. `@lingui/vite-plugin`, `@lingui/loader`, `@lingui/metro-transformer`는 카탈로그를 import할 때 자동으로 컴파일하므로 `lingui compile`을 따로 실행할 필요가 없다.

### 개발과 프로덕션의 차이

| 환경 | 동작 |
| --- | --- |
| 개발 | 원문을 번들에 남기고 메시지 컴파일러를 포함함. 추출이나 컴파일 없이 새 `<Trans>`가 바로 화면에 보임 |
| 프로덕션 | 원문을 모두 제거하고 컴파일러도 뺌. 모든 메시지를 미리 추출하고 컴파일해야 함 |

### 프로덕션에서 이상한 ID가 보이는 문제

로컬에서는 잘 보이던 새 메시지가 배포 후 `z3fd2` 같은 문자열로 보인다면, 빌드 전에 메시지를 추출하지 않은 것이다. 카탈로그를 컴파일할 때 ID에 대응하는 원문이 없으면 폴백할 것이 없어 ID가 그대로 UI에 나온다. 빌드 스크립트에서 항상 먼저 추출한다.

```json
"build": "lingui extract-template && vite build"
```

### 동적 번역과 런타임 컴파일러

CMS에서 번역을 가져오거나, OTA로 카탈로그를 배포하거나, 런타임에 새 메시지를 주입하려면 미리 컴파일한 카탈로그만으로는 부족하고 런타임 메시지 컴파일러가 다시 필요하다. 번들은 그만큼 커진다.

```ts
import { compileMessage } from "@lingui/message-utils/compileMessage";

i18n.setMessagesCompiler(compileMessage);
```

| 목표 | 매크로 설정 | 런타임 설정 |
| --- | --- | --- |
| 프로덕션도 개발처럼 동작(디버깅, 동적 카탈로그) | `descriptorFields: "message"` | `i18n.setMessagesCompiler(compileMessage)` |
| 개발과 프로덕션을 똑같이 엄격하게(문제 조기 발견) | `descriptorFields: "id-only"` | `i18n.setMessagesCompiler(null)` |
| 기본 동작 | `descriptorFields: "auto"` | 변경 없음 |

`"message"`는 `id`, `message`, `context`를 남긴다. `context`는 올바른 ID 생성에 필요하기 때문이다. 기본 동작을 쓸 때도 빌드 전에 `extract-template`을 실행해야 한다.

## 의사 현지화 (Pseudolocalization)

> 원문: https://lingui.dev/guides/pseudolocalization

의사 현지화는 번역 후 UI가 어떻게 보일지 미리 확인해 소프트웨어가 현지화할 준비가 되었는지 점검하는 방법이다. 번역 전에 원문을 고쳐야 할지 판단해 재작업을 줄이고, 하드코딩된 문자열이나 잘못 이어 붙인 문자열을 쉽게 찾게 해 준다. 예: `Ţĥĩś ţēxţ ĩś ƥśēũďōĺōćàĺĩźēď`

```ts
export default defineConfig({
  locales: ["en", "pseudo-LOCALE", "pseudo-RTL"],
  pseudoLocale: [{ locale: "pseudo-LOCALE" }, { locale: "pseudo-RTL", rightToLeft: true }],
  fallbackLocales: {
    "pseudo-LOCALE": "en",
    "pseudo-RTL": "en",
  },
});
```

- `pseudoLocale.locale`은 `locales`에 있는 값이어야 함. 그렇지 않으면 폴더도 의사 현지화도 생성되지 않음
- 배열로 주면 LTR과 RTL처럼 여러 의사 로케일을 한 번에 만들 수 있음
- `pseudoLocale: "pseudo-LOCALE"` 같은 문자열 형태는 deprecated이고 다음 메이저에서 제거됨
- 객체 형태로 마커, 문자열 길이 등 내부 의사 현지화 라이브러리 옵션을 줄 수 있음
- `fallbackLocales`가 있으면 폴백 로케일의 번역본에서 생성함

`extract` 후 의사 로케일 폴더가 생겼는지 확인하면, `compile` 과정에서 자동으로 의사 현지화가 생성된다. 브라우저를 의사 로케일로 전환할 때 브라우저 설정은 BCP 47 언어 태그만 받으므로, 앱이 쓰지 않는 실제 로케일(예: `zu-ZA`)을 의사 로케일로 쓰거나 Firefox의 Quick Accept-Language Switcher처럼 임의 문자열을 허용하는 확장을 쓴다.

## 카탈로그 동적 로딩 (Dynamic Loading)

> 원문: https://lingui.dev/guides/dynamic-loading-catalogs

초기 번들을 키우지 않으려면 필요한 카탈로그만 그때그때 로드한다. `I18nProvider`는 앱 구조에 아무 가정도 하지 않으므로 선택된 언어의 메시지만 로드하도록 자유롭게 구성할 수 있다.

```tsx
// i18n.ts
import { i18n } from "@lingui/core";

export const locales = {
  en: "English",
  cs: "Česky",
};
export const defaultLocale = "en";

export async function dynamicActivate(locale: string) {
  const { messages } = await import(`./locales/${locale}/messages`);
  i18n.load(locale, messages);
  i18n.activate(locale);
}
```

```jsx
const I18nApp = () => {
  useEffect(() => {
    dynamicActivate(defaultLocale);
  }, []);

  return (
    <I18nProvider i18n={i18n}>
      <App />
    </I18nProvider>
  );
};
```

기본 로케일도 카탈로그를 로드해야 한다. 프로덕션 빌드에서 기본 메시지를 빼기 때문이다. 그렇지 않으면 EN에서 FR로 바꿀 때 두 카탈로그를 모두 로드해야 하지만, 이 방식에서는 한 번에 한 언어의 메시지만 로드한다. 빌드 결과에는 언어마다 별도 청크가 생기고, 첫 로드에는 메인 번들과 첫 언어 청크만, 언어를 바꾸면 그 언어 청크만 추가로 받는다. 페이지 단위로 더 잘게 나누려면 [실험적 추출기](#소스-파일-찾기)를 쓴다.

## 복수형 (Pluralization)

> 원문: https://lingui.dev/guides/plurals

Lingui는 CLDR 복수 규칙으로 언어별 복수형을 고른다. 복수형 범주는 최대 여섯 가지다.

| 범주 | 의미 |
| --- | --- |
| `zero` | 0 |
| `one` | 단수 |
| `two` | 쌍수 |
| `few` | 소수(paucal) |
| `many` | 다수, 별도 범주가 있으면 분수에도 씀 |
| `other` | 일반 복수형. 형태가 하나뿐인 언어도 이것을 씀. 유일한 필수 범주 |

나머지 범주는 언어마다 다르다. 영어는 `one`, `other` 두 가지이고, 체코어는 `one`, `few`, `many`, `other` 네 가지(1 kniha, 2 knihy, 1,5 knihy, 5 knih)이며, 아랍어처럼 더 많은 언어도 있다.

개발자는 원문 언어의 복수형만 알면 된다.

```js
plural(numBooks, {
  one: "# book",
  other: "# books",
});
```

`numBooks`가 1이면 `1 book`, 2면 `2 books`가 되고, -1도 `one`에 속해 `-1 book`이 된다. 복수형 범주는 숫자 자체가 아니라 숫자의 **범주**를 뜻한다. 프로덕션에서 `plural` 매크로는 저수준 `i18n._` 호출로 바뀌고 원문은 제거된다.

```js
i18n._({
  id: "d1wX4r",
  // 프로덕션에서 제거됨
  // message: '{numBooks, plural, one {# book} other {# books}}',
  values: { numBooks },
});
```

체코어 번역가는 추출된 `{numBooks, plural, one {# book} other {# books}}`를 `{numBooks, plural, one {# kniha} few {# knihy} many {# knihy} other {# knih}}`로 번역한다. 복수 규칙이 다른 언어를 지원하려고 코드를 바꿀 필요가 없다. 원문이 영어가 아니라면 그 언어의 복수형을 쓰면 된다. 복수형과 숫자·날짜 포맷팅은 모든 언어에 해당하므로 번역하지 않는 단일 언어 프로젝트에서도 Lingui가 쓸모 있다.

## 테스트 (Testing)

> 원문: https://lingui.dev/guides/testing

`Trans`나 `useLingui`를 쓰는 컴포넌트는 `I18nProvider`의 context가 필요하다. React Testing Library에서는 `wrapper` 옵션으로 감싼다.

```tsx
import { render, act, getByText } from "@testing-library/react";
import { i18n } from "@lingui/core";
import { I18nProvider } from "@lingui/react";
import { messages } from "./locales/en/messages";
import { messages as csMessages } from "./locales/cs/messages";
import App from "./App";

i18n.load({ en: messages, cs: csMessages });

const TestingProvider = ({ children }: any) => <I18nProvider i18n={i18n}>{children}</I18nProvider>;

test("Content should be translated correctly in Czech", () => {
  act(() => {
    i18n.activate("cs");
  });
  const { container } = render(<App />, { wrapper: TestingProvider });
  expect(getByText(container, "Příklad přepínače jazyků:")).toBeDefined();
});
```

테스트마다 `TestingProvider` 설정을 반복하지 않으려면 커스텀 render 함수를 만든다.

## 모노레포 (Monorepo)

> 원문: https://lingui.dev/guides/monorepo

Lingui에는 모노레포 전용 모드가 없다. 모두 일반 설정이고, 모노레포에서 달라지는 것은 설정을 어디에 두느냐다. 정할 것은 세 가지다.

1. 카탈로그 위치: 앱마다 하나 또는 패키지마다 하나
2. 추출 위치: 어떤 `lingui.config`가 어떤 소스를 훑는지
3. 런타임 공유: `I18nProvider` 하나, `@lingui/react` 사본 하나

예시는 `apps/web`, `apps/admin`과 `<Trans>`를 렌더링하는 공유 컴포넌트 `packages/ui` 구조다. pnpm, Yarn, npm 워크스페이스 모두, Turborepo나 Nx 유무와 관계없이 같다.

| 상황 | 전략 |
| --- | --- |
| 배포하지 않는 내부 패키지, 앱이 하나 또는 몇 개 | 앱마다 카탈로그 하나. 여기서 시작함 |
| 여러 앱이 많은 문자열을 공유하고 한 번만 번역하고 싶음 | 패키지마다 카탈로그, 앱에서 병합 |
| 앱 카탈로그에 실제로 쓰는 것만 담고 싶음 | 의존성 기반 추출(실험적) |
| npm에 배포해 모노레포 밖에서 쓰는 패키지 | 배포 패키지 전략 |

### 앱마다 카탈로그 하나

앱마다 `lingui.config.ts`, 카탈로그, `extract`·`compile` 스크립트를 둔다. 공유 패키지에는 Lingui 설정이 없고, 앱이 패키지 소스 디렉터리를 `include`에 넣으므로 그 메시지가 패키지를 쓰는 모든 앱의 카탈로그에 들어간다.

```ts
// apps/web/lingui.config.ts
export default defineConfig({
  sourceLocale: "en",
  locales: ["en", "cs"],
  catalogs: [
    {
      path: "<rootDir>/src/locales/{locale}",
      include: ["<rootDir>/src", "<rootDir>/../../packages/ui/src"],
    },
  ],
});
```

스크립트는 패키지 디렉터리를 작업 디렉터리로 실행하므로 CLI가 앱 설정을 찾는다. 다른 위치에서 실행하려면 `--config apps/web/lingui.config.ts`를 준다. 각 카탈로그에는 그 앱이 렌더링하는 것만 들어가고 번들러 플러그인도 그대로 쓸 수 있다. 대신 `packages/ui`의 문자열을 앱마다 번역해야 하는데, 번역 메모리가 있는 TMS가 그 비용을 대부분 없앤다. 패키지 목록을 손으로 관리하는 대신 앱 `package.json`의 워크스페이스 의존성(예: `@acme/` 접두사)에서 `include` 목록을 만들면 카탈로그가 의존성 그래프를 자동으로 따라간다.

### 패키지마다 카탈로그, 앱에서 병합

메시지가 있는 패키지마다 소스 옆에 카탈로그를 두고 한 번만 번역한다. 앱은 자기 카탈로그와 쓰는 패키지의 카탈로그를 나열하고, 컴파일할 때 `catalogsMergePath`로 병합한다.

```ts
// apps/admin/lingui.config.ts
export default defineConfig({
  sourceLocale: "en",
  locales: ["en", "cs"],
  catalogs: [
    { path: "<rootDir>/locales/{locale}", include: ["<rootDir>/src"] },
    {
      path: "<rootDir>/../../packages/ui/locales/{locale}",
      include: ["<rootDir>/../../packages/ui/src"],
    },
  ],
  catalogsMergePath: "<rootDir>/src/i18n/{locale}",
  compileNamespace: "ts",
});
```

`apps/admin`에서 `lingui extract`를 실행하면 앱과 `packages/ui`의 `.po`가 모두 갱신되고, `lingui compile`은 둘을 병합해 로케일마다 파일 하나를 `apps/admin/src/i18n/`에 만든다. `catalogsMergePath`는 `lingui compile`에만 적용된다. Vite 플러그인과 webpack 로더는 import한 `.po`를 하나씩 컴파일하고 병합하지 않으므로, 앱 카탈로그와 패키지 카탈로그마다 `i18n.load`를 호출한다. `i18n.load`는 같은 로케일의 메시지를 병합한다.

```ts
export async function activate(locale: string) {
  const app = await import(`../locales/${locale}.po`);
  const ui = await import(`../../../packages/ui/locales/${locale}.po`);
  i18n.load(locale, app.messages);
  i18n.load(locale, ui.messages);
  i18n.activate(locale);
}
```

### 의존성 기반 추출

앞의 두 전략은 훑을 디렉터리를 알려 주는 방식이다. 실험적 추출기는 앱의 엔트리 포인트에서 시작해 번들링하며 워크스페이스 패키지를 포함한 모든 import를 따라간다. 관리할 `include` 목록이 없고, 쓰지 않는 export는 트리 셰이킹되어 각 카탈로그에 앱이 렌더링하는 메시지만 남는다.

```ts
export default defineConfig({
  sourceLocale: "en",
  locales: ["en", "cs"],
  catalogs: [],
  experimental: {
    extractor: {
      entries: ["<rootDir>/src/main.tsx"],
      output: "<rootDir>/src/locales/{locale}",
      bundler: createEsbuildBundler({ includeDeps: ["@acme"] }),
    },
  },
});
```

`includeDeps`에 따라갈 패키지 스코프를 적고, 나머지 패키지 import는 external로 건너뛴다. 앱에서 `lingui extract-experimental`을 실행하면 되고 공유 패키지에는 설정이 필요 없다.

### npm에 배포하는 패키지

패키지 사용자는 기본적으로 패키지 소스를 볼 수 없으므로 패키지가 번역을 함께 가져오거나 번역을 사용자에게 맡긴다. 단순한 것부터 순서대로 세 가지 패턴이 있다.

- 번역을 패키지 밖에 둠: `label`, `placeholder`, `aria-label`처럼 이미 번역된 텍스트를 props로 받고 앱이 자기 카탈로그로 번역함. 컴포넌트가 몇 개일 때 적합함
- 라이브러리 전체 카탈로그를 컴파일해 배포: 라이브러리 패키지를 카탈로그 하나로 추출해 빌드에서 컴파일하고, 라이브러리 안이나 `@acme/translations` 같은 별도 패키지로 배포함. 앱은 자기 카탈로그와 라이브러리 카탈로그를 `i18n.load`로 둘 다 로드함. 앱이 쓰지 않는 컴포넌트의 메시지도 들어가지만 보통 비용이 작음
- 소스를 함께 배포: `dist/` 옆에 `src/`를 배포하고, 앱이 `<rootDir>/node_modules/@acme/ui/src`를 `include`에 넣어 자기 메시지처럼 번역함. `@acme/*/src` 같은 와일드카드는 패키지 매니저가 만든 심볼릭 링크 안으로 내려가지 않으므로 패키지 디렉터리를 하나씩 나열함

어느 경우든 `@lingui/react`와 `@lingui/core`를 `peerDependencies`로 선언해 사용자의 사본과 `I18nProvider`를 쓰게 한다.

### 런타임 공유

- **Provider는 앱이 하나만 소유함**: 공유 패키지는 `<Trans>`를 렌더링하고 `useLingui`를 호출하지만 provider를 만들거나 카탈로그를 로드하지 않음. 컴포넌트에서는 `@lingui/core/macro`의 전역 `t` 대신 `useLingui()`의 `t`를 씀. 전역 `t`는 provider가 내려준 인스턴스가 아니라 전역 `i18n`을 써서 앱의 다른 부분은 멀쩡한데 번역되지 않은 텍스트를 렌더링할 수 있음
- **매크로는 각 패키지에서 직접 import함**: 공유 패키지에서 재export한다면 그 패키지를 `macro.corePackage`, `macro.jsxPackage`에 추가해야 함. 그렇지 않으면 재export를 거친 메시지가 추출에서 조용히 빠짐
- **`@lingui/react`와 `@lingui/core`는 정확히 한 사본만**: 쓰는 패키지마다 같은 버전으로 선언함. pnpm `catalog:` 프로토콜이나 루트 override로 버전을 맞춤. 사본이 둘이면 React context도 둘이 되어 공유 컴포넌트가 `I18nProvider`가 없다는 에러를 던짐
- **공유 `i18n` 인스턴스(선택)**: 기본적으로 모든 패키지가 `@lingui/core`의 같은 싱글턴을 import하므로 할 일이 없음. `setupI18n`으로 직접 만든다면 `@acme/i18n` 같은 워크스페이스 패키지에서 export하고 `runtimeConfigModule`을 `["@acme/i18n", "i18n"]`으로 둠. 이 값은 변환된 모든 파일의 import가 되므로 `./i18n` 같은 상대 경로는 한 디렉터리에서만 해석됨

### 빌드 도구

- **Babel**: `@lingui/babel-plugin-lingui-macro`는 컴파일하는 파일이 아니라 빌드의 작업 디렉터리에서 위로 `lingui.config`를 찾음. 그래서 형제 패키지 파일도 앱 설정을 쓰게 되는데, 이것이 원하는 동작임. 일부 Nx executor처럼 레포 루트에서 빌드한다면 `LINGUI_CONFIG` 환경 변수로 앱 설정을 가리키거나 `@lingui/conf`의 `getConfig`로 만든 `linguiConfig` 옵션을 플러그인에 넘김
- **SWC**: `@lingui/swc-plugin`은 `lingui.config`를 전혀 읽지 않음. `runtimeConfigModule`을 바꿨다면 앱마다 SWC 설정의 `runtimeModules`에 똑같이 반영함
- **Turborepo**: 앱의 `extract` 태스크는 패키지 밖 소스를 읽으므로 `$TURBO_ROOT$`로 입력을 선언해야 공유 패키지가 바뀔 때 캐시된 태스크가 다시 실행됨. Nx는 타깃 `inputs`로 같은 의존성을 표현함

```json
{
  "tasks": {
    "extract": {
      "inputs": ["$TURBO_DEFAULT$", "$TURBO_ROOT$/packages/*/src/**"],
      "outputs": ["src/locales/*.po"]
    }
  }
}
```

### 문제 해결

| 증상 | 원인과 해결 |
| --- | --- |
| 앱이 provider를 렌더링하는데도 공유 컴포넌트에서 `Trans component was rendered without I18nProvider` 에러 | `@lingui/react` 사본이 둘임. `pnpm why @lingui/react`로 확인하고 `@lingui/*`, React, TypeScript 버전을 패키지 전체에서 맞춤 |
| 앱은 번역되는데 공유 컴포넌트만 원문이나 ID를 렌더링함 | 공유 컴포넌트가 전역 `t`를 쓰는데 앱은 다른 `i18n` 인스턴스에 카탈로그를 로드함. 컴포넌트에서 `useLingui()`를 씀 |
| 공유 패키지 메시지가 빠지거나 obsolete로 표시됨 | 앱 설정의 `include`에 패키지 소스가 없음 |
| 레포 루트와 앱에서 경로가 다르게 해석됨 | 모든 경로에 `<rootDir>`를 붙이고, `extract`는 항상 같은 디렉터리에서 실행함. `.po`의 소스 참조가 그 디렉터리 기준임 |
| 중첩된 `node_modules`나 `dist`가 추출됨 | 앱 밖 패키지 디렉터리 전체를 `include`했음. 기본 `node_modules` 패턴을 포함한 상대 `exclude`는 작업 디렉터리 밖 파일에 매칭되지 않으므로 패키지의 `src`만 넣거나 `exclude`에도 `<rootDir>`를 붙임 |

## ICU MessageFormat

> 원문: https://lingui.dev/guides/message-format

ICU MessageFormat은 언어별 문법 차이를 표현하는 문법이다. Lingui 매크로가 생성하고 카탈로그에 저장되는 메시지가 이 형식이다.

| 종류 | 예 |
| --- | --- |
| 단순 텍스트 | `Refresh inbox` |
| 변수 | `Attachment {name} saved` |
| 복수형 | `{count, plural, one {Message} other {Messages}}` |
| 정확한 값 | `{count, plural, =0 {No messages} one {# message} other {# messages}}` |
| select | `{gender, select, male {He replied} female {She replied} other {They replied}}` |
| 서수 | `{count, selectOrdinal, one {#st message} two {#nd message} few {#rd message} other {#th message}}` |

`offset`은 복수형 계산에서 값을 뺀다. 아래에서 `#`는 `count - 1`이다.

```icu-message-format
{count, plural, offset:1
                =0 {Nobody read this message}
                =1 {Only you read this message}
                one {You and # friend read this message}
                other {You and # friends read this message}}
```

`i18n.setFormatters`로 등록한 커스텀 포매터도 인자에 쓸 수 있다. 아래 `list` 포매터는 `Intl.ListFormat`으로 배열을 포맷하고 목록 종류를 파라미터로 받는다. `genres`가 `["Rock", "Jazz", "Pop"]`이면 "Genres: Rock, Jazz, and Pop"과 "Genres: Rock, Jazz, or Pop"이 된다.

```icu-message-format
Genres: {genres, list}
Genres: {genres, list, disjunction}
```

```ts
i18n.setFormatters({
  list: (value, { locale, param }) =>
    new Intl.ListFormat(locale, {
      type: param === "disjunction" || param === "unit" ? param : "conjunction",
    }).format(value as string[]),
});
```

## 타입 있는 메시지 ID (Typed Message IDs)

> 원문: https://lingui.dev/guides/typed-message-ids

TypeScript 모듈 확장으로 메시지 ID에 타입을 줄 수 있다. 켜면 `i18n._()`, `i18n.t()`, `<Trans>`처럼 `id`를 받는 모든 곳이 알려진 ID 집합으로 좁혀져 자동 완성과 컴파일 타임 에러를 얻는다. 켜지 않으면 `id`는 `string`으로 남는다.

```ts
// src/lingui.d.ts
import type enMessages from "./locales/en/messages.json";

declare module "@lingui/core" {
  interface Register {
    messageIds: keyof typeof enMessages;
  }
}
```

```tsx
// ✅ 카탈로그에 있는 ID
const msg = t({ id: "welcome.title", message: "Welcome!" });

// ❌ 타입 에러
const bad = t({ id: "welcme.title", message: "Welcome!" });
```

- `messageIds`는 문자열 리터럴 유니언이어야 함. `Register`가 비어 있으면 `MessageId`는 `string`으로 폴백함
- 완전히 선택 사항이고 런타임 영향이 없음
- 컴파일된 카탈로그 JSON, 직접 관리하는 유니언 타입, 생성한 `.d.ts` 등 문자열 유니언을 만드는 어떤 소스든 쓸 수 있음

## 커스텀 추출기와 포매터 (Custom Extractor, Custom Formatter)

> 원문: https://lingui.dev/guides/custom-extractor, https://lingui.dev/guides/custom-formatter

### 추출기

기본 추출기는 Babel 기반이며 JavaScript(Stage 3), TypeScript, Flow를 지원한다. 프로젝트의 Babel 설정은 쓰지 않는다. 설정의 플러그인이 변환을 정의하는데 일부는 추출을 방해하거나 느리게 만들 수 있고, 추출기는 코드를 변환하지 않고 분석만 하기 때문이다.

Babel 없이 추출하려면 `@lingui/native-tools`의 SWC 기반 추출기를 쓴다. `.js`, `.jsx`, `.ts`, `.tsx`와 `.mjs`, `.cjs`, `.mts`, `.cts` 변형을 처리하고 매크로 옵션은 Lingui 설정에서 읽는다. `extractorParserOptions` 대신 SWC `parser` 옵션을 쓰고 Flow는 지원하지 않는다. `@lingui/cli`가 기본 추출기와 `lingui compile`에 여전히 Babel을 쓰므로 다음 메이저 전까지 Babel은 의존성 트리에 남는다.

```ts
import { defineConfig } from "@lingui/cli";
import { createSwcExtractor } from "@lingui/native-tools";

export default defineConfig({
  extractors: [createSwcExtractor()],
});
```

Stage 0~2 실험적 문법을 쓴다면 `extractFromFileWithBabel()`로 기본 추출기를 덮어쓰고 Babel 파서 플러그인 목록을 직접 준다.

```ts
import { extractFromFileWithBabel, defineConfig } from "@lingui/cli/api";

export default defineConfig({
  extractors: [
    {
      match(filename: string) {
        return filename.match(/\.[cm][tj]sx?$/);
      },
      async extract(filename, code, onMessageExtracted, ctx) {
        return extractFromFileWithBabel(filename, code, onMessageExtracted, ctx, {
          plugins: getBabelParserOptions(filename), // ["importAttributes", "typescript", "jsx", ...]
        });
      },
    },
  ],
});
```

유효한 JavaScript가 아닌 파일은 JS와 소스맵으로 변환한 뒤 기본 추출기에 넘긴다.

```ts
import { extractor as defaultExtractor } from "@lingui/cli/api";

export const extractor: ExtractorType = {
  match(filename: string) {
    return filename.endsWith(".custom");
  },
  extract(filename: string, code: string, onMessageExtracted, ctx: ExtractorCtx) {
    const { code: transformedCode, sourcemaps } = transformMyCustomFileToJs(filename, code);
    // ctx.linguiConfig로 Lingui 설정에 접근할 수 있다
    return defaultExtractor.extract(filename, transformedCode, onMessageExtracted, {
      sourcemaps,
      ...ctx,
    });
  },
};
```

### 포매터

Lingui가 기본 지원하지 않는 카탈로그 포맷은 커스텀 포매터로 처리한다. 포매터는 카탈로그를 읽는 `parse`와 쓰는 `serialize`를 가진 객체이고, 별도 패키지 없이 설정 파일에 바로 넣을 수 있다.

```ts
export default defineConfig({
  format: {
    catalogExtension: "json",
    parse: (content: string): CatalogType => JSON.parse(content),
    serialize: (catalog: CatalogType): string => JSON.stringify(catalog),
  },
});
```

```ts
export type CatalogFormatter = {
  catalogExtension: string;
  // 템플릿으로 추출할 때의 확장자. catalogExtension과 같으면 생략
  templateExtension?: string;
  parse(
    content: string,
    ctx: { locale: string | null; sourceLocale: string; filename: string }
  ): Promise<CatalogType> | CatalogType;
  serialize(
    catalog: CatalogType,
    ctx: { locale: string | null; sourceLocale: string; filename: string; existing: string | null }
  ): Promise<string> | string;
};

export type CatalogType = {
  [msgId: string]: MessageType;
};

export type MessageType<Extra = Record<string, unknown>> = {
  message?: string;
  origin?: MessageOrigin[];
  comments?: string[];
  obsolete?: boolean;
  context?: string;
  translation?: string;
  // 포매터가 추가 데이터를 담는 범용 필드
  extra?: Extra;
};
```

TypeScript로 추출기나 포매터를 작성한다면 Lingui 설정 파일도 `.ts` 확장자를 써야 한다.
