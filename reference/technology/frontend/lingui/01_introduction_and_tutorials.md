# Lingui 소개, 설치, 튜토리얼

## 문서 개요 (Documentation)

> 원문: https://lingui.dev/introduction

Lingui는 JavaScript와 TypeScript용 오픈소스 국제화(i18n) 라이브러리다. 코드에서 문장을 `Trans`나 `t` 같은 매크로로 감싸면 CLI가 이를 PO 카탈로그로 추출하고, 번역이 끝난 카탈로그는 작은 JS 모듈로 컴파일되어 런타임에 로드된다. React, React Native, Vue, SolidJS, Node.js를 공식 지원하고, Astro와 Svelte는 커뮤니티 패키지로 쓸 수 있다. 이 노트는 2026년 12월 기준 공식 문서(npm `latest` 6.12.0)를 바탕으로 한다.

### 문서 구성

공식 문서는 아래 섹션으로 나뉜다. 이 노트는 Getting Started와 Tutorials를 이 파일에, Guides를 `02_guides.md`에, API Reference를 `03_macro_and_runtime_reference.md`와 `04_cli_config_and_tooling.md`에, 릴리스 마이그레이션과 다른 라이브러리 비교를 `05_migration_and_comparison.md`에 정리한다.

| 섹션 | 내용 |
| --- | --- |
| Getting Started | 소개, 설치와 설정, AI 도구 연동 |
| Tutorials | React, RSC(Next.js App Router), React Native, Solid, Vue, 순수 JavaScript |
| Guides | 메시지 추출, ID 전략, 번역가 친화적 메시지, 지연 번역, 번들 최적화, 의사 현지화, 동적 로딩, 복수형, 테스트, 모노레포, ICU MessageFormat |
| API Reference | 설정, 매크로, `@lingui/core`, `@lingui/react`, `@lingui/vue`, `@lingui/solid`, CLI, 카탈로그 포맷, 각종 빌드 도구 플러그인 |
| Releases | 메이저 버전 마이그레이션 가이드 |

### 패키지 구성

| 패키지 | 역할 |
| --- | --- |
| `@lingui/core` | 프레임워크 독립 런타임. 카탈로그 로드, 활성 로케일 관리, 메시지 포맷팅 |
| `@lingui/react` | React 바인딩(`I18nProvider`, `Trans`, `useLingui`), RSC용 `@lingui/react/server` |
| `@lingui/vue`, `@lingui/solid` | Vue 3, SolidJS 바인딩 |
| `@lingui/cli` | `extract`, `compile` 등 카탈로그 관리 CLI |
| `@lingui/conf` | 설정 타입과 `defineConfig`, `getConfig` |
| `@lingui/babel-plugin-lingui-macro` | Babel 매크로 변환 플러그인 |
| `@lingui/swc-plugin` | SWC 매크로 변환 플러그인 |
| `@lingui/vite-plugin` | Vite에서 카탈로그를 즉석 컴파일하고 매크로를 네이티브로 변환 |
| `@lingui/loader` | webpack에서 카탈로그를 즉석 컴파일 |
| `@lingui/metro-transformer` | React Native Metro에서 `.po`를 즉석 컴파일 |
| `@lingui/native-tools` | SWC 기반 네이티브 매크로 변환과 추출기 |
| `@lingui/detect-locale` | 브라우저·URL·쿠키 등에서 로케일 감지 |
| `@lingui/message-utils` | 런타임 메시지 컴파일러(`compileMessage`) 등 |
| `eslint-plugin-lingui` | 흔한 i18n 실수를 잡는 ESLint 규칙 |

## 설계 원칙 (Design Decisions)

Lingui의 사용감은 세 가지 설계 결정에서 나온다.

첫째, 메시지는 Babel이나 SWC 플러그인이 빌드 타임에 컴파일한다. 대부분의 프레임워크가 둘 중 하나를 이미 쓰고 있어서 Next.js, Vite, Babel 설정에 한 줄을 추가하는 것으로 끝나는 경우가 많다. 덕분에 런타임은 약 2kB에 머물고 메시지 파서를 번들에 싣지 않는다.

둘째, 메시지 ID는 원문에서 생성한다. 개발자가 키 이름을 짓지 않아도 되고, 같은 문장은 자동으로 합쳐지며, UI 문자열을 검색하면 바로 그 문장을 쓴 코드로 이동한다. 대신 원문이 바뀌면 새 메시지로 취급되어 번역가에게 다시 넘어간다. 자주 바뀌는 문장에는 명시적 ID를 써서 ID를 고정할 수 있다.

셋째, 카탈로그 기본 포맷은 PO다. 거의 모든 번역 도구가 PO를 열 수 있고, 주석과 컨텍스트가 메시지와 함께 전달된다. 팀이 이미 JSON이나 CSV로 작업한다면 그 포맷도 쓸 수 있다.

### 주요 특징

- **깔끔한 코드**: 소스는 JSX처럼 읽히고, 내부적으로는 검증된 ICU MessageFormat을 사용함
- **가벼움**: 코어와 React 바인딩 모두 번들 크기가 작고, 프로덕션에서는 원문과 컴파일러를 제거함
- **범용성**: `@lingui/core`가 브라우저, Node 서버, 스크립트에서 동일하게 동작하고, 프레임워크별 바인딩이 그 위에 얹힘
- **리치 텍스트**: 메시지 안에 React 컴포넌트를 제약 없이 넣을 수 있음
- **도구**: CLI(추출·컴파일·검증), Vite 플러그인(즉석 컴파일), ESLint 플러그인(실수 방지)
- **비강제적**: 명시적 키와 자동 생성 ID를 모두 지원하고, PO 외에 CSV, JSON, 커스텀 포맷도 지원함
- **AI 친화**: 번역 품질에 중요한 컨텍스트를 주석과 `context`로 메시지에 붙일 수 있음

## 워크플로 (Workflow)

Lingui의 국제화 작업은 정의, 추출, 번역, 컴파일, 배포를 반복하는 사이클이다.

```mermaid
flowchart LR
  A[Define Messages] --> B[Extract]
  B --> C[Translate]
  C --> D[Compile]
  D --> E[Deploy]
```

| 단계 | 하는 일 |
| --- | --- |
| 정의 | UI 코드 안에서 `Trans`, `t` 같은 매크로로 문장을 감싸고, 필요하면 주석이나 컨텍스트를 붙임 |
| 추출 | CLI가 소스를 정적으로 훑어 카탈로그(기본 PO)를 갱신함. 새 메시지는 추가하고 사라진 메시지는 obsolete로 표시함 |
| 번역 | 직접 또는 번역 플랫폼에서 카탈로그를 번역함. 플레이스홀더와 ICU 문법은 보존해야 함 |
| 컴파일 | 카탈로그를 런타임용 JS 모듈로 컴파일함. 이 과정에서 문법을 검증하고 필요한 데이터만 남김 |
| 배포 | 컴파일된 카탈로그를 앱과 함께 배포하고, 사용자 설정에 맞는 로케일을 로드함 |

### 한눈에 보기

```jsx
import React from "react";
import { ph } from "@lingui/core/macro";
import { Trans, Plural, useLingui } from "@lingui/react/macro";

export default function Lingui({ numUsers, user }) {
  const { t } = useLingui();

  return (
    <div>
      <h1>
        {/* 번역할 문장은 <Trans>로 감싼다 */}
        <Trans>Internationalization in React</Trans>
      </h1>

      {/* 속성값은 t 매크로로 번역한다 */}
      <img src="./logo.png" alt={t`Logo of Lingui Project`} />

      <p>
        {/* ph()는 표현식 플레이스홀더에 이름을 붙여 번역가에게 맥락을 준다 */}
        <Trans>
          Hello {ph({ userName: user.name })}, Lingui is a readable, automated, and optimized i18n for JavaScript.
        </Trans>
      </p>

      {/* 메시지 안의 React 요소도 JSX와 똑같이 쓴다 */}
      <p>
        <Trans>
          Read the <a href="https://lingui.dev">documentation</a> for more info.
        </Trans>
      </p>

      {/* 복수형은 ICU plural 규칙으로 처리하고, 중첩도 가능하다 */}
      <Plural
        value={numUsers}
        one={
          <span>
            Only <strong>one</strong> user is using this library!
          </span>
        }
        other={
          <span>
            <strong>{numUsers}</strong> users are using this library!
          </span>
        }
      />
    </div>
  );
}
```

## 설치와 설정 (Installation and Setup)

> 원문: https://lingui.dev/installation

Lingui는 단일 패키지가 아니라 도구 모음이어서 프로젝트에 필요한 것만 골라 설치한다. Node.js 22.19 이상이 필요하고, 카탈로그 관리를 위해 [CLI](./04_cli_config_and_tooling.md)를 설치한다. 흔한 실수를 막아 주는 ESLint 플러그인도 함께 쓰기를 권한다.

### 트랜스파일러 선택

Lingui는 트랜스파일러가 있어야 동작한다. 트랜스파일러가 JS/JSX 매크로를 ICU MessageFormat으로 바꾸고 메시지 ID를 만든다. 프로젝트가 이미 쓰는 쪽에 맞춰 Babel이나 SWC를 설정하고, Vite를 쓴다면 Vite 플러그인의 네이티브 매크로 변환으로 이 단계를 건너뛸 수 있다.

#### Babel

`@lingui/babel-plugin-lingui-macro`를 쓴다. `babel-plugin-macros` 방식은 v6부터 deprecated다. Babel 설정을 바꿀 수 없는 프레임워크(CRA 2.0 이상 등)는 `babel-plugin-macros`를 기본 내장하고 있을 수 있다.

```bash
npm install --save-dev @lingui/babel-plugin-lingui-macro
```

```json
{
  "plugins": ["@lingui/babel-plugin-lingui-macro"]
}
```

- 플러그인은 `plugins` 맨 앞에 둠
- 프리셋이 이미 `macros` 플러그인을 포함하면(예: `react-scripts`) 따로 설치할 필요 없음
- React Compiler를 쓴다면 Lingui 매크로 플러그인이 React Compiler 플러그인보다 **먼저** 와야 함. 매크로가 먼저 전개되어야 컴파일러가 올바르게 처리함

#### SWC

전용 플러그인 `@lingui/swc-plugin`을 쓴다. Babel보다 훨씬 빨라 큰 프로젝트에 적합하다.

```bash
npm install --save-dev @lingui/swc-plugin
```

- SWC 플러그인 지원은 아직 실험적이며, `@swc/core` 버전 간 semver 호환이 보장되지 않음
- React Compiler와 함께 쓸 때도 Lingui 플러그인이 먼저 실행되어야 함. 다만 Next.js는 `reactCompiler: true` 플래그로 컴파일러를 켜서 순서를 제어할 수 없으므로, Next.js 같은 SWC 기반 환경에서는 React Compiler와 Lingui가 올바르게 동작하지 않을 수 있음

### 기본 설정 파일

프로젝트 루트(`package.json` 옆)에 설정 파일을 둔다. 소스 위치, 카탈로그 위치 등을 여기서 정한다.

```js
// lingui.config.js
import { defineConfig } from "@lingui/cli";

export default defineConfig({
  sourceLocale: "en",
  locales: ["cs", "en"],
  catalogs: [
    {
      path: "<rootDir>/src/locales/{locale}/messages",
      include: ["src"],
    },
  ],
});
```

이 설정은 원문 로케일을 영어로, 대상 로케일을 체코어와 영어로 둔다. `src` 아래 소스에서 메시지를 추출해 `src/locales/en/messages.po` 같은 경로에 카탈로그를 쓴다. PO가 기본이자 권장 포맷이다.

### Vite

`@lingui/vite-plugin`은 카탈로그를 즉석에서 컴파일하고, `macroTransform: true`를 주면 매크로까지 네이티브로 변환한다. Babel이나 SWC 플러그인이 필요 없고 `@vitejs/plugin-react`, `@vitejs/plugin-react-swc`, Rolldown 기반 Vite 8+ 모두에서 동작하므로 권장 구성이다.

```bash
npm install --save-dev @lingui/vite-plugin
npm install --save @lingui/react
```

```ts
// vite.config.ts
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { lingui } from "@lingui/vite-plugin";

export default defineConfig({
  plugins: [react(), lingui({ macroTransform: true })],
});
```

매크로 옵션은 Lingui 설정에서 읽는다. React Compiler를 `@rolldown/plugin-babel`로 돌린다면 Babel은 컴파일러 전용으로 두고 `lingui()`를 그 앞에 둔다.

```js
plugins: [
  react(),
  lingui({ macroTransform: true }),
  babel({ presets: [reactCompilerPreset()] }),
],
```

#### Babel이나 SWC로 매크로를 변환하는 구성

기존 파이프라인을 유지하고 싶거나 네이티브 변환이 지원하지 않는 옵션이 필요하면 아래 중 하나를 쓴다.

| 구성 | 설정 |
| --- | --- |
| Babel(`@vitejs/plugin-react`) | `react({ babel: { plugins: ["@lingui/babel-plugin-lingui-macro"] } })`, `lingui()` |
| SWC(`@vitejs/plugin-react-swc`) | `react({ plugins: [linguiMacroSwcPlugin()] })`, `lingui()`. `linguiMacroSwcPlugin`은 `@lingui/swc-plugin/options`에서 가져옴 |
| Vite 8+ Rolldown | `lingui()`와 `babel({ presets: [linguiTransformerBabelPreset()] })`. `@rolldown/plugin-babel` 사용 |

- `@vitejs/plugin-react`는 기본적으로 프로젝트의 `.babelrc`를 읽지 않으므로 `vite.config.ts`에 Babel 옵션을 직접 주거나 따로 활성화해야 함
- Rolldown 구성에서 React Compiler를 함께 쓸 때는 프리셋이 역순으로 적용되므로 `presets: [reactCompilerPreset(), linguiTransformerBabelPreset()]`처럼 React Compiler 프리셋을 **앞에** 둠. 그래야 Lingui가 먼저 적용됨

### Next.js

Next.js는 기본적으로 SWC로 컴파일하므로 Next.js 설정에 `@lingui/swc-plugin`을 등록한다. 프로젝트에 Babel 설정 파일이 있으면 Next.js가 Babel을 쓰므로 Babel 구성을 따른다.

```js
// next.config.mjs
import { linguiMacroSwcPlugin } from "@lingui/swc-plugin/options";

/** @type {import('next').NextConfig} */
const nextConfig = {
  experimental: {
    swcPlugins: [linguiMacroSwcPlugin()],
  },
};

export default nextConfig;
```

로케일 라우팅, 서버·클라이언트 컴포넌트의 카탈로그 로드, 언어 전환은 [RSC 튜토리얼](#react-server-components-nextjs-app-router)에서 다룬다.

## AI 도구 연동 (i18n with AI)

> 원문: https://lingui.dev/ai-tools

대부분의 AI 모델은 Lingui API 지식이 부족하거나 오래되었다. 공식 문서는 AI 도구에 최신 지식을 주는 방법 세 가지를 안내한다.

### Agent Skills

[`lingui/skills`](https://github.com/lingui/skills)는 AI 코딩 에이전트용 절차 지식 패키지다. 모범 사례, 흔한 패턴, 문제 해결 가이드를 담아 잘못된 API 사용을 줄인다. Agent Skills 포맷을 따르므로 Claude Code, Cursor, Codex, Gemini CLI, GitHub Copilot 등에서 쓸 수 있다.

```shell
# Skills CLI
npx skills add lingui/skills

# 하나만 설치
npx skills add lingui/skills --skill lingui-best-practices

# 설치된 에이전트 도구를 자동 감지해 각 도구의 플러그인 시스템으로 설치
npx plugins add lingui/skills

# GitHub CLI v2.90+
gh skill install lingui/skills --all
```

Claude Code에서는 플러그인으로 설치하면 `/plugin marketplace update`로 최신 상태를 유지할 수 있다.

```text
/plugin marketplace add lingui/skills
/plugin install lingui@lingui-skills
```

### 컨텍스트 파일

Lingui는 llms.txt 사양을 따라 문서 색인인 `https://lingui.dev/llms.txt`와 전체 문서를 한 파일로 모은 `llms-full.txt`를 문서 빌드마다 새로 생성한다. `llms-full.txt`는 토큰을 많이 쓰고 레포에 복사해 두면 금방 낡으므로, 다른 방법이 없을 때의 대안으로 쓴다. 모든 문서 페이지는 URL 끝에 `.md`를 붙이면 순수 Markdown으로 받을 수 있어서(예: `https://lingui.dev/ref/macro.md`), 필요한 페이지를 알 때는 그 URL만 주는 편이 효율적이다.

### Context7 MCP

Context7은 최신 라이브러리 문서를 실시간으로 제공하는 MCP 서버다. 정적 파일과 달리 필요한 부분만 검색해 돌려주므로 토큰 사용량이 적어, 쓸 수 있다면 가장 권장되는 방법이다. 프롬프트에 `use context7`을 붙이면 Context7을 지원하는 에이전트가 관련 Lingui 문서를 가져온다.

```json
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp"]
    }
  }
}
```

## React 튜토리얼 (React)

> 원문: https://lingui.dev/tutorials/react

기존 React 앱에 국제화를 적용하는 과정을 받은편지함 예제로 따라간다. 설치 페이지의 초기 설정을 마친 뒤 `@lingui/core`와 `@lingui/react`를 설치한다.

### 예제 컴포넌트

```jsx
// src/Inbox.js
import React from "react";

export default function Inbox() {
  const messages = [{}, {}];
  const messagesCount = messages.length;
  const lastLogin = new Date();
  const markAsRead = () => {
    alert("Marked as read.");
  };

  return (
    <div>
      <h1>Message Inbox</h1>

      <p>
        See all <a href="/unread">unread messages</a>
        {" or "}
        <a onClick={markAsRead}>mark them</a> as read.
      </p>

      <p>
        {messagesCount === 1
          ? `There's ${messagesCount} message in your inbox.`
          : `There are ${messagesCount} messages in your inbox.`}
      </p>

      <footer>Last login on {lastLogin.toLocaleDateString()}.</footer>
    </div>
  );
}
```

제목, 링크와 버튼이 섞인 문단, 개수에 따라 바뀌는 문단, 날짜가 들어간 푸터로 구성된 단순한 화면이다.

### Provider 설정

컴포넌트는 현재 언어와 카탈로그 정보를 `i18n` 인스턴스에서 읽는다. `I18nProvider`가 이 인스턴스를 React 트리 아래로 전달한다.

```jsx
// src/index.js
import React from "react";
import ReactDOM from "react-dom/client";

import { i18n } from "@lingui/core";
import { I18nProvider } from "@lingui/react";
import { messages } from "./locales/en/messages";
import Inbox from "./Inbox";

i18n.load("en", messages);
i18n.activate("en");

const App = () => (
  <I18nProvider i18n={i18n}>
    <Inbox />
  </I18nProvider>
);

const root = ReactDOM.createRoot(document.getElementById("root"));
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
```

`i18n.load`와 `i18n.activate`로 언어를 바꾸지만, 번역된 카탈로그가 있어야 바꿀 수 있고 카탈로그를 얻으려면 먼저 소스에서 메시지를 추출해야 한다.

### 정적 메시지와 Trans 매크로

변수나 태그가 없는 문장은 `Trans` 매크로로 감싸기만 하면 된다. 지금 하는 일은 번역(localization)이 아니라 번역할 수 있게 준비하는 국제화(internationalization)다.

```jsx
import { Trans } from "@lingui/react/macro";

<h1>
  <Trans>Message Inbox</Trans>
</h1>;
```

### 매크로와 컴포넌트의 차이

매크로는 컴파일 타임에 실행되어 소스 코드를 변환한다. JSX 매크로는 모두 `@lingui/react`의 런타임 `Trans` 컴포넌트로 바뀐다.

```jsx
import { Trans } from "@lingui/react/macro";

<Trans>Hello {name}</Trans>;

// ↓ ↓ ↓ ↓ ↓ ↓

import { Trans } from "@lingui/react";

<Trans id="OVaF9k" message="Hello {name}" values={{ name }} />;
```

런타임 `Trans`는 ICU MessageFormat 문법의 `id`와 `message`를 받는다. 직접 써도 되지만 JSX로 쓰고 매크로가 생성하게 하는 편이 짧고 쉽다. 또 프로덕션 빌드에서는 필수가 아닌 속성이 빠지므로 번들이 크게 줄어든다.

```jsx
// NODE_ENV=production
import { Trans } from "@lingui/react";

<Trans id="OVaF9k" values={{ name }} />;
```

### 메시지 추출

소스의 메시지는 모두 외부 카탈로그로 추출해야 한다. 카탈로그는 개발자와 번역가가 주고받는 파일로, 언어마다 하나씩 둔다.

```bash
> lingui extract

Catalog statistics:
┌──────────┬─────────────┬─────────┐
│ Language │ Total count │ Missing │
├──────────┼─────────────┼─────────┤
│ cs       │      1      │    1    │
│ en       │      1      │    1    │
└──────────┴─────────────┴─────────┘
```

`locales/en/messages.po`와 `locales/cs/messages.po`가 생긴다. 체코어 카탈로그에 번역을 채운다.

```po
#: src/Inbox.js:12
msgid "Message Inbox"
msgstr "Příchozí zprávy"
```

다시 `extract`를 실행하면 `cs`의 Missing이 0으로 바뀐다.

### 카탈로그 컴파일과 로드

앱에 로드하기 전에 카탈로그를 컴파일해야 한다. `lingui compile`을 실행하면 로케일마다 `messages.js`가 생긴다. TypeScript라면 `--typescript` 플래그로 타입이 포함된 카탈로그를 만들 수 있다.

```jsx
import { messages as enMessages } from "./locales/en/messages";
import { messages as csMessages } from "./locales/cs/messages";

i18n.load({
  en: enMessages,
  cs: csMessages,
});
i18n.activate("cs");
```

컴파일된 파일을 직접 import하는 대신 `@lingui/loader`나 `@lingui/vite-plugin`으로 카탈로그를 동적으로 로드할 수도 있다.

### 기본 워크플로 정리

1. `I18nProvider`를 추가해 활성 언어와 카탈로그를 하위 컴포넌트에 제공함
2. 메시지를 `Trans` 매크로로 감쌈
3. `extract`로 카탈로그를 생성함
4. 카탈로그를 번역함(보통 번역가에게 전달)
5. `compile`로 런타임 카탈로그를 만듦
6. 런타임 카탈로그를 로드함

메시지를 하나씩 추출하고 번역할 필요는 없다. 작업이나 PR을 마칠 때 `extract`로 카탈로그를 갱신하고, 프로덕션 빌드 전에 `compile`을 실행하는 식으로 묶어서 처리한다.

### 변수와 컴포넌트가 섞인 메시지

복잡해 보이는 문단도 내용 전체를 `Trans`로 감싸면 된다.

```jsx
<p>
  <Trans>
    See all <a href="/unread">unread messages</a>
    {" or "}
    <a onClick={markAsRead}>mark them</a> as read.
  </Trans>
</p>
```

추출 결과는 다음과 같다.

```po
#: src/Inbox.js:20
msgid "See all <0>unread messages</0> or <1>mark them</1> as read."
msgstr ""
```

컴포넌트와 HTML 태그는 `<0>`, `<1>` 같은 인덱스 태그로 바뀐다. 리치 텍스트를 위해 ICU MessageFormat을 조금 확장한 문법이다. 컴포넌트와 props는 소스에 남으므로 번역가가 신경 쓸 필요가 없고, `className`을 바꿔도 카탈로그를 고칠 필요가 없다.

### JSX가 MessageFormat으로 바뀌는 규칙

| JSX | 추출된 메시지 |
| --- | --- |
| `<Trans>Hello {name}</Trans>` | `Hello {name}` |
| `<Trans>Hello {user.name}</Trans>` | `Hello {0}` |
| `<Trans>The random number is {Math.rand()}</Trans>` | `The random number is {0}` |
| `<Trans>Read <a href="/more">more</a>.</Trans>` | `Read <0>more</0>.` |
| `<Trans>Dear Watson,<br />it's not exactly what I had in my mind.</Trans>` | `Dear Watson,<0/>it's not exactly what I had in my mind.` |

- 단순 변수는 이름이 그대로 플레이스홀더가 됨
- 멤버 접근, 객체, 배열, 함수 호출 같은 표현식은 `{0}` 같은 위치 인자가 되어 번역가가 맥락을 잃음
- 표현식을 피할 수 없으면 `ph` 매크로로 이름을 붙임. `` t`Hello ${ph({ name: user.name })}` ``는 `Hello {name}`으로 추출됨
- ESLint 규칙 `no-expression-in-message`가 이런 경우를 잡음
- 태그도 `<0>` 대신 이름 있는 플레이스홀더를 쓸 수 있고, `no-unnamed-tag-placeholders`로 강제할 수 있음(자세한 내용은 `02_guides.md`의 번역가 친화적 메시지 참고)

### 날짜와 숫자

날짜와 숫자는 언어마다 형식이 다르지만 `Intl` 객체가 처리해 준다. `useLingui` 훅으로 `i18n`을 얻어 현재 로케일로 포매터를 만든다.

```jsx
import { useLingui, Trans } from "@lingui/react/macro";
import { useMemo } from "react";

export default function Inbox() {
  const { i18n } = useLingui();
  const dateFormatter = useMemo(() => new Intl.DateTimeFormat(i18n.locale), [i18n.locale]);

  return (
    <div>
      <footer>
        <Trans>Last login on {dateFormatter.format(lastLogin)}.</Trans>
      </footer>
    </div>
  );
}
```

숫자는 `Intl.NumberFormat`을 같은 방식으로 쓴다.

### 메시지 ID

번역가가 다루는 카탈로그는 포맷과 관계없이 메시지 ID와 번역을 잇는 매핑이다. 체코어 카탈로그의 `Monday → Pondělí`와 프랑스어 카탈로그의 `Monday → Lundi`에서 공통인 `Monday`가 메시지 ID다. ID는 원문(과 컨텍스트)에서 자동 생성하거나, 개발자가 `days.monday`처럼 직접 지정할 수 있다. 두 방식의 장단점은 `02_guides.md`에 정리했다.

### 복수형

개수에 따라 문장이 바뀌는 경우를 복수형(pluralization)이라 한다. 언어마다 복수형 개수가 달라서 영어는 두 가지, 체코어는 세 가지(소수 포함 네 가지)이고, 여섯 가지인 언어도, 복수형이 없는 언어도 있다. Lingui는 모든 최신 브라우저가 지원하는 `Intl.PluralRules`를 쓰므로 따로 설정할 것이 없다.

개발자는 원문 언어의 복수형만 알면 된다. 영어는 `one`(단수)과 `other`(복수)만 쓴다. `Plural` 컴포넌트가 `value`와 활성 언어에 따라 형태를 고르고, `#`는 `value`로 치환된다.

```jsx
import { Plural } from "@lingui/react/macro";

<p>
  <Plural value={messagesCount} one="There's # message in your inbox" other="There are # messages in your inbox" />
</p>;
```

```icu-message-format
{messagesCount, plural,
  one {There's # message in your inbox}
  other {There are # messages in your inbox}
}
```

#### 0에 주의하기

영어에는 `zero` 복수형이 없다. 그래서 `zero="There are no messages"`를 줘도 `messagesCount = 0`일 때 `There are 0 messages in your inbox`가 렌더링된다. 영어 규칙에서 0은 `other`, 1은 `one`, 나머지는 `other`이고, `1.0` 같은 소수는 항상 `other`다.

#### 정확한 값 지정

특정 값에만 다른 문장을 쓰려면 정확한 형태(exact form)를 쓴다. MessageFormat의 `=0`을 React prop으로 쓸 수 없어서 `_0`처럼 쓴다. 정확한 값은 복수형 범주보다 항상 우선한다.

```jsx
<Plural
  value={messagesCount}
  _0="There are no messages"
  _1="There's one message in your inbox"
  _2="There are two messages in your inbox, that's not much!"
  other="There are # messages in your inbox"
/>
```

#### 복수형 안의 변수와 컴포넌트

각 형태에 템플릿 리터럴이나 `Trans`를 넣을 수 있다. 매크로, 컴포넌트, 변수, 표현식을 모두 중첩할 수 있다.

```jsx
<Plural
  value={messagesCount}
  one={`There's # message in your inbox, ${name}`}
  other={
    <Trans>
      There are <strong>#</strong> messages in your inbox, {name}
    </Trans>
  }
/>
```

### JSX 밖의 문자열

`alert` 인자나 다른 컴포넌트에 넘길 prop처럼 JSX 밖의 문자열은 `useLingui` 매크로 훅이 주는 `t`로 번역한다. `img`의 `alt` 같은 속성도 같은 방식이다.

```jsx
import { useLingui } from "@lingui/react/macro";

const { t } = useLingui();

const markAsRead = () => {
  const userName = "User1234";
  alert(t`Hello ${userName}, your messages marked as read!`);
};

<img src="..." alt={t`Image caption`} />;
```

코어 매크로는 모듈 최상위에서 쓸 수 없고 컴포넌트나 함수 안에서만 써야 한다.

### 최종 컴포넌트

```jsx
import React, { useMemo } from "react";
import { Trans, Plural, useLingui } from "@lingui/react/macro";

export default function Inbox() {
  const { i18n, t } = useLingui();
  const messages = [{}, {}];
  const messagesCount = messages.length;
  const lastLogin = new Date();
  const markAsRead = () => {
    alert(t`Marked as read.`);
  };

  const dateFormatter = useMemo(() => new Intl.DateTimeFormat(i18n.locale), [i18n.locale]);

  return (
    <div>
      <h1>
        <Trans>Message Inbox</Trans>
      </h1>

      <p>
        <Trans>
          See all <a href="/unread">unread messages</a>
          {" or "}
          <a onClick={markAsRead}>mark them</a> as read.
        </Trans>
      </p>

      <p>
        <Plural
          value={messagesCount}
          one="There's # message in your inbox"
          other="There are # messages in your inbox"
        />
      </p>

      <footer>
        <Trans>Last login on {dateFormatter.format(lastLogin)}.</Trans>
      </footer>
    </div>
  );
}
```

## React Server Components (Next.js App Router)

> 원문: https://lingui.dev/tutorials/react-rsc

Lingui는 RSC를 지원한다. 튜토리얼은 Next.js App Router를 예로 들지만 같은 원리가 다른 RSC 기반 환경에도 적용된다. 공식 레포의 `examples/nextjs-swc`가 더 완전한 예제다.

### 라우팅 준비

먼저 앱이 언어별로 라우팅하고 렌더링할 수 있어야 한다. Next.js 16부터 proxy(이전 이름은 middleware)에서 처리하고, 페이지와 라우트 파일을 `app`에서 `app/[lang]`으로 옮긴다. `[lang]`은 루트 레이아웃보다 위에 있으므로 루트 파라미터가 되고, Next.js 16.3부터는 어느 서버 컴포넌트에서든 `next/root-params`로 읽을 수 있어 레이아웃과 페이지에서 `params`를 내려줄 필요가 없다. Next.js 설정에는 SWC 플러그인을 등록한다.

### 서버 컴포넌트 설정

Lingui에서는 클라이언트와 서버 컴포넌트 모두에서 `Trans`와 `useLingui`를 똑같이 쓴다. 내부 구현은 둘이다. 클라이언트에서는 `i18n` 인스턴스를 React context로 전달하지만, 서버 컴포넌트에는 context가 없으므로 React `cache`로 요청마다 인스턴스를 유지한다.

그래서 현재 요청의 `lang`으로 `i18n` 인스턴스를 얻어 두 곳에 제공한다.

1. 서버에서 쓰도록 `cache`에 저장함(`setI18n`)
2. 클라이언트 컴포넌트에 `I18nProvider`로 제공함

1단계는 작은 헬퍼로 만든다. `next/root-params`로 `lang`을 읽으므로 인자가 필요 없다.

```ts
// src/initLingui.ts
import { lang } from "next/root-params";
import { setI18n } from "@lingui/react/server";
import { getI18nInstance } from "./appRouterI18n";

export async function initLingui() {
  const i18n = getI18nInstance(await lang()); // 현재 로케일용 i18n 인스턴스
  setI18n(i18n); // 현재 요청의 서버 측에서 쓸 수 있게 등록
  return i18n;
}
```

루트 레이아웃과 `generateMetadata`에서 호출한다.

```tsx
// src/app/[lang]/layout.tsx
import { msg } from "@lingui/core/macro";
import { initLingui } from "../../initLingui";
import { LinguiClientProvider } from "./LinguiClientProvider";

export async function generateMetadata() {
  const i18n = await initLingui();

  return {
    title: i18n._(msg`Translation Demo`),
  };
}

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const i18n = await initLingui();

  return (
    <html lang={i18n.locale}>
      <body>
        <LinguiClientProvider initialLocale={i18n.locale} initialMessages={i18n.messages}>
          {children}
        </LinguiClientProvider>
      </body>
    </html>
  );
}
```

- Next.js 16.3 미만에는 `next/root-params`가 없으므로 레이아웃·페이지의 `params`에서 `lang`을 꺼내 헬퍼에 인자로 넘김. Next.js 14 이하에서 `params`는 Promise가 아닌 일반 객체임
- `lang()` 같은 루트 파라미터 getter는 서버 컴포넌트와 그것이 호출하는 서버 코드에서만 동작함. 클라이언트 컴포넌트, Server Action, Route Handler에서는 로케일을 명시적으로 넘겨야 함
- `"use cache"` 함수 안에서 루트 파라미터를 읽으면 Next.js가 그 값을 캐시 키에 넣으므로 로케일마다 캐시 항목이 하나씩 생김. `unstable_cache` 안에서 `lang()`을 호출하면 에러가 남

2단계는 클라이언트 컴포넌트 `LinguiClientProvider`가 맡는다.

```tsx
"use client";

import { I18nProvider } from "@lingui/react";
import { type Messages, setupI18n } from "@lingui/core";
import { useState } from "react";

export function LinguiClientProvider({
  children,
  initialLocale,
  initialMessages,
}: {
  children: React.ReactNode;
  initialLocale: string;
  initialMessages: Messages;
}) {
  const [i18n] = useState(() => {
    return setupI18n({
      locale: initialLocale,
      messages: { [initialLocale]: initialMessages },
    });
  });
  return <I18nProvider i18n={i18n}>{children}</I18nProvider>;
}
```

`i18n` 인스턴스를 직접 넘기지 않고 로케일과 메시지를 넘기는 이유는 인스턴스가 직렬화되지 않아 서버에서 클라이언트로 전달할 수 없기 때문이다. 서버 전용 `appRouterI18n.ts`는 로케일마다 `i18n` 인스턴스를 하나씩 보관한다.

### 서버와 클라이언트 양쪽에서 렌더링

아래 컴포넌트는 RSC로도, 클라이언트에서도 렌더링된다. Pages Router에서 App Router로 옮길 때 같은 컴포넌트를 그대로 쓸 수 있고, HTML 태그만 바꾸면 React Native에서도 쓸 수 있다.

```tsx
import { Trans, useLingui } from "@lingui/react/macro";

export function SomeComponent() {
  const { t } = useLingui();
  return (
    <div>
      <p>
        <Trans>Some Item</Trans>
      </p>
      <p>{t`Other Item`}</p>
    </div>
  );
}
```

RSC는 훅을 지원하지 않는데도 동작하는 이유는 RSC에서 `useLingui`가 훅이 아니라 앞서 말한 `cache`를 읽는 일반 함수이기 때문이다. RSC 구현은 서버에서 인스턴스를 얻는 또 다른 방법인 `getI18n`을 쓴다.

### 페이지와 레이아웃마다 초기화

App Router 구조상 중첩된 레이아웃·페이지가 부모 레이아웃보다 먼저 렌더링될 수 있고, 내비게이션 시 레이아웃은 다시 렌더링되지 않는다. 그래서 `setI18n` 호출이 레이아웃뿐 아니라 페이지에도 필요하다. 서버 측 `Trans`와 `useLingui`는 `cache`에서 인스턴스를 동기적으로 읽으므로 렌더링 전에 모든 페이지와 레이아웃에서 설정되어 있어야 한다. `next/root-params`가 이 요구를 없애지는 않지만, `params`를 넘길 필요가 없어 호출이 인자 없는 한 줄이 된다.

```tsx
// src/app/[lang]/some-page/page.tsx
import { initLingui } from "../../../initLingui";
import { SomeComponent } from "../components/SomeComponent";

export default async function Page() {
  await initLingui();
  return <SomeComponent />;
}
```

### 언어 전환

사용자는 대개 proxy가 `accept-language` 헤더로 고른 언어나 폴백 언어로 앱을 보게 되므로 언어를 바꿀 일이 많지 않다. 바꿔야 한다면 새 로케일이 들어간 URL로 리다이렉트한다. 서버에서 렌더링된 로케일 의존 콘텐츠가 낡은 채로 남으므로 클라이언트에서 동적으로 전환하는 방식은 권하지 않는다.

### 정적 렌더링 함정

Next.js는 빌드 타임에 한 번만 렌더링해 모든 사용자에게 같은 결과를 주는 정적 렌더링을 쓸 수 있다. 지원 로케일을 모두 반영하려면 `generateStaticParams`를 구현한다. 또 빌드 타임에 로케일이 제대로 초기화되지 않을 수 있는 위치에서 로케일 의존 문자열을 만들면 한 로케일로만 생성될 수 있으므로, 이런 곳에서 전역 `i18n` 객체를 쓰지 않는다.

```tsx
import { i18n } from "@lingui/core";
import { t } from "@lingui/core/macro";
// 😰 빌드 타임에 실행되면 그 시점 전역 i18n의 로케일로 고정됨
const immutableGreeting = t(i18n)`Hello World`;

// ✅ generateStaticParams에 지정한 로케일마다 정적 렌더링됨
export default function SomePage() {
  return (
    <>
      <Trans>Hello world</Trans>
    </>
  );
}
```

모듈 최상위에서 정의하는 메시지는 지연 번역(`02_guides.md`)으로 처리한다.

## React Native 튜토리얼 (React Native)

> 원문: https://lingui.dev/tutorials/react-native

React 튜토리얼과 대부분 같으므로 React Native에 특화된 부분만 다룬다. React Native 0.76 이상 또는 Expo 52 이상, Hermes 엔진을 전제로 한다.

### 설치

1. 설치 페이지를 따라 Babel로 초기 설정함
2. `@lingui/core`와 `@lingui/react`를 설치함
3. (선택) `@lingui/metro-transformer`를 설치하면 Metro가 `.po`를 즉석 컴파일함

설치 후 앱을 실행하기 전에 `npx expo start -c` 또는 `npx react-native start --reset-cache`로 Metro 캐시를 비운다.

### Intl 폴리필

`@lingui/core`는 `Intl` 객체의 여러 API에 의존하는데, React Native와 OS 버전에 따라 지원이 다르다. 2024년 8월 기준으로 `Intl.Locale`은 `@formatjs/intl-locale`, `Intl.PluralRules`는 `@formatjs/intl-pluralrules`로 폴리필해야 한다. 폴리필은 앱이 로드해야 할 JS를 크게 늘릴 수 있고, 저사양 기기에서 초기화가 느려지는 문제를 피하려면 `/polyfill-force`에서 import한다.

### Provider와 번역

`I18nProvider`로 앱을 감싸고 `Trans` 매크로로 문장을 번역한다. 로케일이 바뀌거나 메시지가 새로 로드되면 Lingui context를 쓰는 컴포넌트가 모두 다시 렌더링된다.

```tsx
import { I18nProvider, TransRenderProps } from "@lingui/react";
import { Trans } from "@lingui/react/macro";
import { i18n } from "@lingui/core";
import { Text } from "react-native";

i18n.loadAndActivate({ locale: "en", messages });

const DefaultComponent = (props: TransRenderProps) => {
  return <Text>{props.children}</Text>;
};

<I18nProvider i18n={i18n} defaultComponent={DefaultComponent}>
  <AppRoot />
</I18nProvider>;
```

`Button`의 `title`처럼 문자열만 받는 prop에는 `Trans`를 쓸 수 없으므로 `useLingui`의 `t`를 쓴다.

```tsx
import { useLingui } from "@lingui/react/macro";

const { t } = useLingui();

<Button onPress={markAsRead} title={t`Mark messages as read`} />;
```

### React 밖에서 번역

비즈니스 로직에서 Alert를 띄우는 경우처럼 React 밖에서도 `i18n`이 필요하다. 컴포넌트에서 넘겨받을 필요 없이 `@lingui/core`의 기본 `i18n` 인스턴스를 import하면 되고, 이 인스턴스가 활성 로케일의 기준이다. 런타임에 번역할 문자열 상수는 `msg` 매크로로 정의한다.

```ts
import { i18n } from "@lingui/core";
import { msg } from "@lingui/core/macro";

const deleteTitle = msg`Are you sure to delete this?`;

const showDeleteConfirmation = () => {
  Alert.alert(i18n.t(deleteTitle));
};
```

### 로케일 변경과 기본 로케일

`i18n.loadAndActivate()`를 호출하면 `I18nProvider`가 번역을 다시 렌더링한다. 다만 모바일 앱에서는 앱 UI의 현지화 방식과 충돌할 수 있어 이렇게 전환하는 것을 권하지 않는다. Lingui에는 기본 로케일을 고르는 기능이 없으므로 Expo localization이나 `react-native-localize`로 사용자가 선호하는 로케일을 얻고, 앱이 지원하는 로케일과 맞춰 고른다.

### 렌더링과 스타일

번역 컴포넌트는 기본적으로 감싸는 태그 없이 텍스트만 렌더링하는데, React Native에서는 모든 텍스트가 `Text` 안에 있어야 한다. 매번 `<Text><Trans>...</Trans></Text>`로 쓰는 대신 `I18nProvider`의 `defaultComponent`에 `Text`를 주면 `<Trans>Message Inbox</Trans>`만 써도 된다. 개별 컴포넌트에서는 `render`나 `component` prop으로 기본값을 덮어쓰고 스타일을 줄 수 있다.

React Native는 중첩된 `Text`를 지원하므로 `Trans` 안에 스타일이 다른 `Text`를 넣어도 된다.

```tsx
<Trans>
  <Text style={{ fontSize: 20 }}>
    <Text>Concert of </Text>
    <Text style={{ color: "green" }}>Green Day</Text>
    <Text style={{ fontWeight: "bold" }}> tonight!</Text>
  </Text>
</Trans>
```

추출된 문자열은 `"<0><1>Concert of </1><2>Green Day</2><3> tonight!</3></0>"`이다. 문장이 조각나지 않고 한 덩어리로 남아 번역가가 품질 좋은 번역을 할 수 있다.

## JavaScript 튜토리얼 (JavaScript)

> 원문: https://lingui.dev/tutorials/javascript

프레임워크 없이 `@lingui/core`만으로 국제화하는 방법이다. 전역 `i18n` 싱글턴에 CLI가 생성한 카탈로그를 로드하고 활성화한다.

```js
import { i18n } from "@lingui/core";
import { messages } from "path-to-locale/en/messages.js";

i18n.load("en", messages);
i18n.activate("en");
```

문장은 코어 매크로로 감싼다. 코어 매크로는 태그드 템플릿 리터럴을 변환하며 어떤 JS 문맥에서도 쓸 수 있다. 매크로에는 Babel이나 SWC 같은 컴파일러 플러그인이 필요하고, 빌드 단계 없이 실행되는 코드에는 실험적인 런타임 매크로를 쓸 수 있다.

```js
import { t, plural } from "@lingui/core/macro";

t`Hello World!`;
// "Salut le monde!"

const name = "Fred";
t`My name is ${name}`;
// "Je m'appelle Fred"

const count = 42;
plural(count, {
  one: "# book",
  other: "# books",
});
// "42 livres"
```

메시지 포맷은 중첩할 수 있다. `i18n`의 각 포맷 메서드에는 번역하지 않고 메시지만 돌려주는 독립 함수가 짝으로 있다.

```js
import { t, select, plural } from "@lingui/core/macro";

select(gender, {
  offset: 1,
  female: plural(numOfGuests, {
    offset: 1,
    0: t`${host} does not give a party.`,
    1: t`${host} invites ${guest} to her party.`,
    2: t`${host} invites ${guest} and one other person to her party.`,
    other: t`${host} invites ${guest} and # other people to her party.`,
  }),
  male: plural(value, {...}),
  other: plural(value, {...}),
});
```

코어 매크로는 모듈 최상위에서 쓸 수 없다.

## Vue와 Solid 튜토리얼 (Vue, Solid)

> 원문: https://lingui.dev/tutorials/vue, https://lingui.dev/tutorials/solid

React 튜토리얼과 같은 받은편지함 예제를 쓰고, 프레임워크별로 설정이 조금 다르다. 두 프레임워크 모두 전용 `defineConfig`가 필요한 매크로·런타임 옵션을 채워 준다.

### Vue 설정

`@lingui/core`, `@lingui/vue`를 런타임 의존성으로, `@lingui/cli`, `@lingui/vite-plugin`, `@lingui/extractor-vue`를 개발 의존성으로 설치한다. `.vue` 파일에서 메시지를 추출하려면 Vue 추출기를 등록한다.

```ts
// lingui.config.ts
import { defineConfig } from "@lingui/vue/config";
import { createVueExtractor } from "@lingui/extractor-vue";
import babel from "@lingui/cli/api/extractors/babel";

export default defineConfig({
  locales: ["en", "cs"],
  sourceLocale: "en",
  catalogs: [
    {
      path: "src/locales/{locale}/messages",
      include: ["src"],
    },
  ],
  extractors: [babel, createVueExtractor()],
});
```

`@lingui/vue/config`의 `defineConfig`는 아래 옵션을 대신 채운다.

```ts
macro: {
  jsxPackage: ["@lingui/vue/macro"],
  jsxRuntime: "vue",
},
runtimeConfigModule: {
  Trans: ["@lingui/vue", "Trans"],
  useLingui: ["@lingui/vue", "useLingui"],
},
```

Vite에는 두 플러그인을 쓴다. `linguiVue`는 Vue 템플릿 컴파일러에 Lingui 매크로를 알려 주고 `<script setup>`과 일반 모듈에 Babel 매크로를 적용하며, `lingui`는 카탈로그를 로드한다. Vite 플러그인의 네이티브 매크로 변환은 아직 Vue를 지원하지 않으므로 `macroTransform`은 켜지 않는다.

```ts
// vite.config.ts
import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { lingui } from "@lingui/vite-plugin";
import { linguiVue } from "@lingui/vue/vite";

export default defineConfig({
  plugins: [vue(), linguiVue(), lingui()],
});
```

`I18nProvider` 컴포넌트로 앱을 감싸거나, Vue 플러그인 방식을 선호하면 `app.use(createLingui({ i18n }))`로 앱 전체에 같은 context를 제공한다. 템플릿에서는 `@lingui/vue/macro`의 `Trans`를 쓴다.

```vue
<script setup lang="ts">
import { Trans } from "@lingui/vue/macro";
</script>

<template>
  <h1>
    <Trans>Message Inbox</Trans>
  </h1>
</template>
```

템플릿 보간도 JSX와 같은 규칙으로 바뀐다. `{{ name }}`은 `{name}`, `{{ user.name }}`이나 `{{ Math.random() }}`은 `{0}`이 되고, `{{ ph({ name: user.name }) }}`로 이름을 붙일 수 있다. Vue와 React의 차이는 아래 정도다.

- `Plural`의 값은 `:value="messagesCount"`처럼 바인딩함. 정확한 값은 속성이 `=`로 시작할 수 없어서 `_0`, `_1`로 씀
- 복수형 안에 변수나 요소를 넣으려면 속성 대신 이름 있는 슬롯(`<template #one>`, `<template #other>`)으로 씀
- 템플릿 밖에서는 `@lingui/vue/macro`의 `useLingui`가 주는 `t`를 쓰고, 이 `t`는 템플릿 안에서도 `` :alt="t`Image caption`" ``처럼 속성 번역에 쓸 수 있음

```html
<Plural :value="messagesCount">
  <template #one>There's # message in your inbox, {{ name }}</template>
  <template #other>There are <strong>#</strong> messages in your inbox, {{ name }}</template>
</Plural>
```

### Solid 설정

`@lingui/core`와 `@lingui/solid`를 설치하고 `@lingui/solid/config`의 `defineConfig`를 쓴다. 이 함수는 `macro.jsxPackage`를 `["@lingui/solid/macro"]`, `macro.jsxRuntime`을 `"solid"`로 두고, `runtimeConfigModule`이 `@lingui/solid`의 `Trans`와 `useLingui`를 가리키게 한다.

```ts
// vite.config.ts
import { defineConfig } from "vite";
import solid from "vite-plugin-solid";
import { lingui } from "@lingui/vite-plugin";

export default defineConfig({
  plugins: [
    solid({
      babel: {
        plugins: ["@lingui/babel-plugin-lingui-macro"],
      },
    }),
    lingui(),
  ],
});
```

더 빠른 네이티브 매크로 변환을 쓰려면 `solid()` 옵션에서 Babel 플러그인을 빼고 `lingui()`를 `solid()` **앞에** 둔다. Solid가 JSX를 컴파일하기 전에 매크로가 변환되어야 하기 때문이다.

```ts
export default defineConfig({
  plugins: [lingui({ macroTransform: true }), solid()],
});
```

나머지 흐름은 React와 같다. `@lingui/solid`의 `I18nProvider`로 앱을 감싸고, JSX에서는 `@lingui/solid/macro`의 `Trans`, `Plural`을, JSX 밖에서는 `useLingui`의 `t`를 쓴다. Solid 바인딩의 반응성 동작은 `03_macro_and_runtime_reference.md`에 정리했다.
