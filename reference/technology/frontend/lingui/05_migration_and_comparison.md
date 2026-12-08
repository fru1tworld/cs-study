# Lingui v6 마이그레이션과 다른 라이브러리 비교

## 5.x에서 6.x로 (Migration guide from 5.x to 6.x)

> 원문: https://lingui.dev/releases/migration-6

v6의 주요 변경과 호환성이 깨지는 변경을 정리한다. 5.x 문서는 `v5.lingui.dev`에 남아 있다.

| 변경 | 요약 | 조치 |
| --- | --- | --- |
| Node.js 버전 | 최소 22.19 | Node.js 업그레이드 |
| ESM 전용 배포 | `@lingui/metro-transformer`를 뺀 모든 패키지가 ESM 전용 | 대부분 없음 |
| `format` 문자열과 `formatOptions` 제거 | 포매터 함수만 지원 | `format: formatter({...})`로 변경 |
| 메시지 ID가 URL-safe Base64로 | `+` → `-`, `/` → `_`, `=` 제거 | 재컴파일 또는 카탈로그 ID 치환 |
| `@lingui/macro` 유지보수 중단 | v5에서 deprecated된 패키지 | `@lingui/core/macro`, `@lingui/react/macro`로 이동 |
| `Intl` 래퍼 deprecated | `i18n.date`, `i18n.number` | `Intl.DateTimeFormat`, `Intl.NumberFormat` 직접 사용 |
| YAML 설정 제거 | `cosmiconfig`에서 `lilconfig`로 교체 | JS/TS 또는 JSON 설정으로 변환 |
| Vite 플러그인 최소 버전 | Vite 6.3+(`^6.3.0 \|\| ^7 \|\| ^8`) | Vite 업그레이드 |
| CRA 예제 제거 | CRA 공식 deprecated | Vite + Babel/SWC |
| `babel-plugin-macros` 연동 deprecated | 향후 제거 | 전용 Babel 또는 SWC 플러그인 |
| `extract`, `stripMessageField` 제거 | `descriptorFields`로 통합 | 옵션 매핑 |
| `extractorParserOptions` deprecated | 추출기에 직접 전달 | `createBabelExtractor({ parserOptions })` |
| `vueExtractor` deprecated | 팩토리 함수로 대체 | `createVueExtractor()` |
| `localeData` API 제거 | v4부터 효과 없던 API | 호출 삭제 |
| TypeScript 타입 변경 | `strictNullChecks` 적용 | `null` 검사를 `undefined`로 |

### ESM 전용 배포

예전에는 ESM과 CommonJS 이중 빌드를 배포했는데, 패키지 크기가 거의 두 배가 되고, 조건 분기와 우회 코드로 유지보수가 복잡해지며, 모듈 중복과 의존성 해석 문제로 미묘한 버그가 생겼다. ESM 전용으로 바꿔 더 작고 단순해졌고, Node.js의 `require(esm)` 덕분에 대부분 사용자에게 전환이 매끄럽다. Vite, Webpack, esbuild, Rollup 같은 최신 번들러와 ESM을 `require()`할 수 있는 Node.js(22.19+, 24+)는 ESM import를 투명하게 처리하므로 대개 할 일이 없다. `@lingui/metro-transformer`는 호환성 때문에 CommonJS로 남았지만 내부적으로 ESM 의존성을 쓰므로 일부 경계 사례에서 영향이 있을 수 있다.

### 포맷 설정

문자열 포맷과 별도 옵션 객체를 쓰는 방식은 더 이상 지원하지 않는다. `format: "po"`만 있고 `formatOptions`가 없다면 기본값이 PO이므로 그 줄을 지우면 된다.

```js
// 이전
export default {
  locales: ["en", "cs"],
  format: "po",
  formatOptions: { lineNumbers: true },
};

// 이후
import { defineConfig } from "@lingui/cli";
import { formatter } from "@lingui/format-po";

export default defineConfig({
  locales: ["en", "cs"],
  format: formatter({ lineNumbers: true }),
});
```

PO Gettext, JSON, CSV는 각각 `@lingui/format-po-gettext`, `@lingui/format-json`, `@lingui/format-csv`에서 `formatter`를 import한다.

### URL-safe 메시지 ID

생성된 메시지 ID가 RFC 4648 5절의 URL-safe Base64를 따른다(예: `a+b/c=` → `a-b_c`).

- 번들러 로더와 PO 포맷: 할 일 없음
- `lingui compile` 사용: 업그레이드 후 다시 컴파일함
- JSON, CSV, PO-Gettext 포맷: 카탈로그 파일에서 `+`를 `-`로, `/`를 `_`로 바꾸고 끝의 `=`를 지움

### @lingui/macro

v5에서 React 의존성 없이 Lingui를 쓸 수 있도록 매크로를 나눴다. JSX 매크로는 `@lingui/react/macro`로, JS 매크로는 `@lingui/core/macro`로 옮겼다. `@lingui/macro`는 v5에서 경고를 내며 동작했고, v6부터는 유지보수하지 않아 이후 릴리스와 호환되지 않는다. v5 마이그레이션 가이드의 codemod를 쓴다.

### Intl 래퍼

Lingui는 `Intl` API 중 날짜와 숫자 두 가지만 감쌌기 때문에 무엇이 지원되는지 불분명했고, `Intl.ListFormat` 같은 것은 다른 곳을 찾아야 했다. 클래스 메서드는 트리 셰이킹되지 않아 번들 크기도 늘렸다. Lingui는 메시지 추출과 카탈로그에 집중하고 날짜·숫자 포맷은 네이티브 `Intl`에 맡긴다. 래퍼는 다음 메이저에서 제거된다.

```ts
// i18n.date(date, options)
new Intl.DateTimeFormat(i18n.locale, options).format(date);

// i18n.number(n, options)
new Intl.NumberFormat(i18n.locale, options).format(n);
```

React에서는 로케일이 바뀔 때 갱신되도록 포매터를 `useMemo`로 메모이제이션한다.

```tsx
const { i18n } = useLingui();
const dateFormatter = useMemo(() => new Intl.DateTimeFormat(i18n.locale, { dateStyle: "medium" }), [i18n.locale]);
```

### 설정 파일

`.linguirc.yaml`, `.linguirc.yml`은 더 이상 지원하지 않는다. v6가 지원하는 설정 위치는 다음과 같고, 타입 안전성과 IDE 지원 때문에 `defineConfig`를 쓰는 TypeScript 설정을 권장한다.

- `lingui.config.js` 또는 `lingui.config.ts`(권장)
- JSON 형식의 `.linguirc`
- `package.json`의 `lingui` 섹션

### descriptorFields

메타데이터 변환 플래그 `extract`, `stripMessageField`가 `descriptorFields` 하나로 통합되었다. Babel 매크로 플러그인과 SWC 플러그인 모두 지원한다.

| 이전 | 이후 |
| --- | --- |
| `extract: true` | `descriptorFields: "all"` |
| `stripMessageField: true` | `descriptorFields: "id-only"` |

`"message"`를 쓰면 메시지 식별이 올바르게 유지되도록 `context`도 함께 남는다.

### 추출기 설정

최상위 `extractorParserOptions` 대신 기본 Babel 추출기에 파서 옵션을 넘긴다. Babel과 Vue처럼 추출기가 여럿이면 각각을 `extractors`에 넣고 파서 옵션은 Babel 추출기에만 준다.

```js
import { defineConfig } from "@lingui/cli";
import { createBabelExtractor } from "@lingui/cli/api/extractors/babel";

export default defineConfig({
  locales: ["en", "cs"],
  extractors: [
    createBabelExtractor({
      parserOptions: {
        tsExperimentalDecorators: true,
        flow: false,
      },
    }),
  ],
});
```

`@lingui/extractor-vue`의 `vueExtractor` export는 `createVueExtractor()` 팩토리로 대체되었다. Vue Reactivity Transform을 쓴다면 `createVueExtractor({ reactivityTransform: true })`로 켠다. 기존 구성을 깨지 않도록 이 팩토리에서는 기본값이 `false`다(`@lingui/vue/config`의 `defineConfig`가 `macro.jsxRuntime: "vue"`를 설정하면 기본으로 켜진다).

### localeData API 제거

v4에서 deprecated된 `LocaleData`, `AllLocaleData` 타입, `I18nProps.localeData`, `i18n.localeData` getter, `i18n.loadLocaleData()`가 `@lingui/core`에서 완전히 제거되었다. 원래 커스텀 복수 규칙을 넣는 API였지만 v4부터 복수 규칙을 `Intl.PluralRules`에서 자동으로 가져와 아무 효과가 없었다. `i18n.loadLocaleData()` 호출과 `setupI18n()`·`createI18n()`에 넘기던 `localeData`를 지우면 된다.

### TypeScript 타입

여러 패키지가 `strictNullChecks`를 쓰게 되어, 커스텀 추출기·포매터·도구처럼 Lingui 내부 타입을 쓰는 통합에만 영향이 있다.

- 선택적 값에 `null` 대신 일관되게 `undefined`를 씀. Lingui API의 `null`을 검사하던 코드는 `undefined`로 바꿈
- `ExtractedMessageType`/`ExtractedCatalogType`은 추출기가 만드는 메시지로, 비어 있어도 항상 `placeholders`와 `comments`를 가짐
- `MessageType`/`CatalogType`은 디스크에서 로드한 카탈로그의 메시지로, `translation`, `obsolete`, `extra`를 가질 수 있지만 `placeholders`와 `comments`는 없을 수 있음

## Lingui와 i18next 비교 (Lingui vs i18next)

> 원문: https://lingui.dev/misc/i18next

i18next는 React, Vue, Angular, Svelte 등 많은 프레임워크와 플랫폼 바인딩을 가진, 가장 널리 쓰이는 JavaScript 국제화 프레임워크 중 하나다. 두 라이브러리는 같은 문제를 다른 출발점에서 푼다. i18next는 문자열마다 키를 만들고, 텍스트를 JSON 파일에 넣고, 런타임에 키로 찾는다. Lingui는 텍스트를 보여 주는 곳에 쓰고, ID는 그 텍스트에서 생성하며, 카탈로그는 빌드 타임에 컴파일한다. 이 차이가 메시지를 쓰는 방식, 번역가가 받는 것, 브라우저로 가는 것 모두에 영향을 준다.

| | Lingui | i18next |
| --- | --- | --- |
| 메시지 작성 | 텍스트가 코드에 남음(`` t`Hello ${name}` ``). 카탈로그는 코드에서 생성됨 | 키를 정하고 JSON에 텍스트를 넣고 키로 참조함(`t("greeting", { name })`) |
| 메시지 ID | 원문에서 생성되어 이름 지을 것이 없고 중복은 자동 병합. 원하면 명시적 ID | 직접 정하고 고유하게 관리하는 키. `keySeparator: false`로 자연어 키 가능 |
| 메시지 문법 | ICU MessageFormat. 플레이스홀더, 복수형, select가 한 메시지 안에 있음 | 자체 `{{name}}` 문법. 복수형마다 별도 키(`key_one`, `key_other`). ICU는 `i18next-icu` 플러그인 필요 |
| 추출 | 내장. `lingui extract`가 모든 메시지를 찾아 모든 카탈로그에 병합하고 사라진 것은 obsolete로 표시 | 별도 도구. `i18next-cli`(`i18next-parser`의 후속) 또는 `i18next-scanner` |
| 번역가 컨텍스트 | 소스 위치, 주석, 컨텍스트가 PO 파일의 각 메시지와 함께 전달됨 | JSON에는 주석이 없음. 키 위치는 `i18next-cli`의 커스텀 메타데이터 플러그인 필요 |
| 카탈로그 포맷 | 기본 PO. JSON, CSV, 커스텀 포매터 | JSON을 인라인 번들하거나 백엔드 플러그인으로 로드. `i18next-cli`로 YAML, JSON5 |
| 런타임 | 빌드 타임 컴파일로 메시지 파서를 싣지 않음. 코어 약 2kB(gzip) | 런타임에 보간. 코어 약 14kB(gzip) |
| React | `@lingui/react`와 매크로. RSC는 `@lingui/react/server` | `react-i18next`. RSC는 `next-i18next` v16의 `getT`, `useT` 또는 요청마다 인스턴스 생성 |
| TypeScript | TypeScript로 작성. 모듈 확장으로 타입 있는 메시지 ID(선택) | 타입 정의 제공. `CustomTypeOptions`로 타입 있는 키와 보간 값 |

번들 크기는 2026년 9월 bundlejs로 `@lingui/core` 6.6과 `i18next` 26.4를 측정한 값이다.

### 기본 사용과 보간

i18next에서는 `i18next.t("key")`가 무엇을 렌더링하는지 알려면 JSON 파일에서 `key`를 찾아봐야 한다. Lingui는 텍스트를 코드에 두고 CLI가 카탈로그를 생성한다. 명시적 ID를 원하면 `t({ id: "msg.greeting", message: "Hello World" })`로 쓴다.

```js
// i18next
i18next.init({
  lng: "en",
  resources: { en: { translation: { key: "Hello world" } } },
});
i18next.t("key");
i18next.t("My name is {{name}}", { name: "Tom" });

// Lingui
import { t } from "@lingui/core/macro";

t`Hello world`;
const name = "Tom";
t`My name is ${name}`;
t({ id: "msg.name", message: `My name is ${name}` });
```

Lingui는 플레이스홀더 이름을 변수 이름에서 가져오므로 메시지와 코드가 어긋날 수 없다. i18next에서는 JSON의 `{{name}}`과 호출의 `{ name }`을 손으로 맞춘다.

### 포맷팅, 복수형, 컨텍스트

두 라이브러리의 포맷 기능은 모두 `Intl` API를 기반으로 한다. i18next는 `i18next.t("intlNumber", { val: 1000 })`처럼 메시지 안에서 포맷하고 `formatParams`로 옵션을 주며, Lingui v6는 `new Intl.NumberFormat(i18n.locale).format(...)`처럼 `Intl`을 직접 쓴다.

복수형은 차이가 크다. Lingui는 ICU 문법으로 모든 형태를 한 문자열에 두어 번역가가 전체를 본다. i18next는 `Intl.PluralRules`가 돌려주는 CLDR 범주를 접미사로 붙여 형태마다 키를 따로 둔다. 영어는 `_one`, `_other`, 아랍어는 `_zero`, `_two`, `_few`, `_many`가 더해진다.

```json
{
  "key_one": "item",
  "key_other": "items"
}
```

카탈로그에서 `item`과 `items`는 별개의 항목이고, 둘을 묶거나 번역가에게 어떤 문장에 쓰이는지 보여 주는 장치가 없다. `i18next-icu` 플러그인으로 ICU 복수형을 쓸 수 있지만, 그러면 i18next 고유의 보간과 복수형 키는 쓸 수 없다.

컨텍스트는 둘 다 지원한다. i18next는 `i18next.t("Right", { context: "direction" })`, Lingui는 `msg({ message: "Right", context: "direction" })`다. Lingui는 `.po` 파일에 `msgctxt`와 함께 소스 위치를 기록하지만, JSON에는 주석 문법이 없어 i18next 카탈로그에는 기본적으로 이 정보가 없다.

### React 통합

`react-i18next`의 `<Trans i18nKey="welcome">Hello World!</Trans>`에서 번역은 JSON의 `welcome`에 있고, children은 키가 없을 때의 폴백이다. Lingui의 `<Trans>Hello World!</Trans>`에서는 children이 곧 메시지이고, ID는 children에서 만들어지며, `lingui extract`가 카탈로그에 항목을 쓴다.

### 정리

두 라이브러리는 포맷용 `Intl` API, CLDR 복수 규칙, 로케일별 카탈로그라는 같은 기반 위에 있고, 관리 작업을 누가 얼마나 떠안느냐가 다르다.

- **Lingui**: 매크로로 소스에 메시지를 쓰므로 지을 키도, 동기화할 JSON도 없음. 복수형, select, 리치 텍스트가 한 메시지에 있고 메시지 안의 React 요소도 한 문자열로 번역됨. PO 카탈로그가 소스 위치와 주석을 담음. 미리 컴파일해 파서 없이 약 2kB로 동작함
- **i18next**: 키로 메시지를 찾고, 리소스는 일반 JSON이라 파일 시스템, HTTP, 번역 플랫폼에서 백엔드 플러그인으로 로드함. 10년 넘게 쓰여 거의 모든 i18n 시나리오를 다루고, 추출·타입 생성·린트용 공식 CLI가 있음. 언어 감지기, 백엔드, 후처리기, ICU와 Fluent 같은 대체 메시지 포맷까지 플러그인 생태계가 크고, Vue, Angular, Svelte, .NET, Go, iOS, Android 등 바인딩과 포트가 많음

조직이 이미 여러 스택에서 i18next를 쓰고 있다면 그 연속성이 중요하다. JavaScript·TypeScript 코드베이스라면 Lingui가 같은 범위를 더 적은 수작업으로 다룬다는 것이 공식 문서의 결론이다.

## Lingui와 react-intl 비교 (Lingui vs react-intl)

> 원문: https://lingui.dev/misc/react-intl

react-intl은 FormatJS의 React 바인딩이다. FormatJS는 Vue 바인딩, CLI, `Intl` 폴리필도 제공하는 오래된 i18n 프로젝트다. 두 라이브러리 모두 ICU MessageFormat을 쓰고 저수준 API도 거의 같다. 차이는 메시지 문법을 직접 얼마나 써야 하는지, 도구가 얼마나 대신해 주는지, 브라우저에 무엇을 보내는지에 있다.

| | Lingui | react-intl(FormatJS) |
| --- | --- | --- |
| 메시지 작성 | 매크로가 JSX나 템플릿 리터럴에서 ICU 메시지를 생성함(`<Trans>Hello {name}</Trans>`) | ICU 문자열을 직접 씀(`<FormattedMessage defaultMessage="Hello {name}" values={{ name }} />`) |
| 리치 텍스트 | 메시지 안의 컴포넌트를 그냥 JSX로 씀. 번역가는 `Read the <0>documentation</0>`을 봄 | 태그마다 `values`에 렌더 함수를 매핑함(`link: (chunks) => <a href="/docs">{chunks}</a>`) |
| 메시지 ID | 매크로가 원문에서 생성, 명시적 ID는 선택 | 명시적 `id` 또는 Babel·SWC 플러그인·TS 트랜스포머로 생성한 해시 |
| 추출 | `lingui extract`가 모든 로케일 카탈로그에 새 메시지를 병합하고 기존 번역을 유지하며 사라진 것은 obsolete로 표시 | `formatjs extract`가 원문 메시지를 JSON 파일 하나에 씀. 번역 파일은 따로 관리하고 Crowdin, Lokalise, Smartling, Transifex용 포매터 제공 |
| 카탈로그 포맷 | 기본 PO. JSON, CSV, 커스텀 | FormatJS 형식 또는 번역 플랫폼 형식의 JSON |
| 런타임 | 빌드 타임 컴파일, 파서 없음. 코어와 React 바인딩 합쳐 약 4kB(gzip) | `formatjs compile --ast`로 미리 컴파일하지 않으면 런타임에 파싱. 약 15kB(gzip) |
| 서버 컴포넌트 | `@lingui/react/server`. `Trans`가 서버·클라이언트 컴포넌트 모두에서 동작 | `react-intl/server`의 `createIntl`. `FormattedMessage`와 `useIntl`은 클라이언트 전용 |
| React 밖 | Node.js·순수 JS용 `@lingui/core`, SolidJS용 `@lingui/solid`. 같은 코어와 CLI가 React Native, Vue, Astro, Svelte 지원 | 순수 JS용 `@formatjs/intl`, Vue용 `vue-intl` |
| TypeScript | 모듈 확장으로 타입 있는 메시지 ID | `FormatjsIntl` 전역 네임스페이스로 타입 있는 메시지 ID |

번들 크기는 2026년 9월 bundlejs로 `@lingui/core`, `@lingui/react` 6.6과 `react-intl` 10.1을 `react`를 빼고 측정한 값이다.

### 저수준 API

같은 메시지 문법 위에 있으므로 저수준 API는 바퀴를 다시 발명하지 않았다.

```jsx
// react-intl
<FormattedMessage
  id="welcome"
  defaultMessage={`Hello {name}, you have {unreadCount, number} {unreadCount, plural,
     one {message}
     other {messages}
   }`}
  values={{ name: <b>{name}</b>, unreadCount }}
/>

// Lingui 저수준 API
<Trans
  id="welcome"
  message={`Hello {name}, you have {unreadCount, number} {unreadCount, plural,
     one {message}
     other {messages}
   }`}
  values={{ name: <b>{name}</b>, unreadCount }}
/>
```

### 리치 텍스트와 매크로

react-intl에서는 태그마다 번역된 조각을 받아 감싸는 함수가 필요하다. Lingui는 ICU MessageFormat에 태그를 추가로 지원해서 요소를 감싸는 함수 없이 그대로 넘기고, 번역가는 메시지를 한 덩어리로 받는다.

```jsx
// react-intl
<FormattedMessage
  id="msg.docs"
  defaultMessage="Read the <link>documentation</link>."
  values={{
    link: (chunks) => <a href="/docs">{chunks}</a>,
  }}
/>

// Lingui 저수준 API
<Trans id="msg.docs" message="Read the <link>documentation</link>." components={{ link: <a href="/docs" /> }} />

// Lingui 매크로
<Trans id="msg.docs">Read the <a href="/docs">documentation</a>.</Trans>
```

매크로는 `Trans`의 children을 분석해 `message`와 `components`를 자동으로 만든다. 기존 프로젝트에 i18n을 넣을 때 메시지를 `Trans`로 감싸기만 하면 되므로 특히 유용하다. FormatJS에도 Babel·SWC 플러그인이 있지만 ID 생성과 사전 컴파일만 하고, `defaultMessage`의 ICU 문자열은 여전히 손으로 쓴다. Lingui에서 ID는 완전히 선택이라 `<Trans>Read the <a href="/docs">documentation</a>.</Trans>`처럼 쓰면 메시지 자체가 ID 역할을 한다.

### 복수형과 속성

`Trans`와 `Plural`을 조합하면 react-intl과 거의 같은 메시지가 나온다. 차이는 변수와 메시지 안 모두에서 컴포넌트를 다룰 수 있어 `<0>` 태그가 생긴다는 점이다.

```jsx
<Trans id="welcome">
  Hello <b>{name}</b>, you have {unreadCount} <Plural value={unreadCount} one="message" other="messages" />
</Trans>
```

다만 이것은 좋은 복수형 예가 아니다. ICU에서는 둘 다 유효하지만, 복수형을 메시지 최상위로 올려 형태마다 완전한 문장을 두는 편이 번역가에게 쉽다.

```jsx
<Plural
  id="welcome"
  value={unreadMessages}
  one={
    <>
      Hello <b>{name}</b>, you have {unreadMessages} message.
    </>
  }
  other={
    <>
      Hello <b>{name}</b>, you have {unreadMessages} messages.
    </>
  }
/>
```

텍스트 속성처럼 컴포넌트를 쓸 수 없는 곳에는 react-intl이 `useIntl`의 `formatMessage`를, Lingui가 `useLingui` 매크로에 바인딩된 `t`를 제공한다.

```jsx
const { t } = useLingui();

<a title={t`The title of ${name}`}>{name}</a>
<img alt={t`${plural(count, { one: "flag", other: "flags" })}`} src="..." />
<a title={t({ id: "link.title", message: `The title of ${name}` })}>{name}</a>
```

### 카탈로그와 컴파일

FormatJS CLI는 `formatjs extract`로 원문 메시지를 JSON 파일 하나에 모으고, `formatjs compile`로 돌려받은 번역 파일을 react-intl용 형식으로 바꾸며 ICU 문법을 검증한다. 번역 파일을 원문과 맞추고 낡은 번역을 찾는 일은 CLI 밖, 보통 번역 플랫폼에서 한다. Lingui CLI는 이 고리를 스스로 닫는다. `lingui extract`가 모든 로케일 카탈로그에 새 메시지를 병합하고 기존 번역을 유지하며 사라진 메시지를 obsolete로 표시하므로, 각 PO 파일이 항상 현재 소스를 반영하고 낡은 항목이 한눈에 보인다.

ICU 메시지 파싱과 포맷은 i18n 런타임에서 가장 큰 부분이다. Lingui는 빌드 타임에 메시지마다 런타임이 값만 채우면 되는 작은 구조로 컴파일하므로 파서도 MessageFormat 컴파일러도 브라우저에 가지 않는다. 별도로 켤 것 없이 `lingui compile`의 기본 동작이고, 복수 규칙은 `Intl.PluralRules`에서 가져와 로케일 데이터를 따로 로드할 필요도 없다. react-intl은 기본적으로 런타임에 파싱한다. `formatjs compile --ast`로 AST를 미리 만들고 파서 없는 `@formatjs/icu-messageformat-parser` 빌드와 함께 쓰면 FormatJS 문서 기준으로 번들이 약 40% 줄지만 포매터는 번들에 남는다.

### 정리

- **Lingui**: 매크로가 JSX와 템플릿 리터럴에서 메시지 문법을 생성해 ICU 문자열을 손으로 쓰거나 코드와 맞출 필요가 없음. 추출과 컴파일이 핵심 도구에 포함되어 CLI가 모든 카탈로그를 소스와 맞춤. 미리 컴파일해 코어와 React 바인딩이 약 4kB임
- **react-intl**: React에서 가장 오래된 i18n 라이브러리 중 하나로 많은 프로덕션 사이트가 씀. FormatJS의 일부로 `@formatjs/intl` 코어가 `vue-intl`도 받치고, 폴리필이 `Intl`의 빈틈을 채움. 온라인 자료가 많음

메시지 문법이 같으므로 react-intl 코드베이스는 메시지를 다시 쓰지 않고 Lingui로 옮길 수 있다. `FormattedMessage`를 같은 메시지의 `Trans`로 바꾸면 그 뒤로는 ICU 문자열을 매크로가 생성한다.
