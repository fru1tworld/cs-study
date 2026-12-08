# Lingui CLI, 설정, 도구

## CLI

> 원문: https://lingui.dev/ref/cli

`@lingui/cli`는 `lingui` 명령을 제공한다. 소스에서 메시지를 추출해 카탈로그를 만들고, 카탈로그를 검증하고, 프로덕션용으로 컴파일한다.

```bash
npm install --save-dev @lingui/cli
```

```json
{
  "scripts": {
    "extract": "lingui extract",
    "compile": "lingui compile --typescript"
  }
}
```

`--typescript`는 TypeScript 타입이 붙은 컴파일 카탈로그를 만든다. 모든 명령은 전역 옵션 `--config <config>`로 설정 파일 경로를 받는다.

### extract

```shell
lingui extract [files...]
        [--clean]
        [--overwrite]
        [--format <format>]
        [--locale <locale, [...]>]
        [--convert-from <format>]
        [--verbose]
        [--watch [--debounce <delay>]]
        [--workers <n>]
```

소스 파일을 훑어 메시지를 찾고 언어마다 카탈로그를 만든다.

1. 설정 `catalogs`의 `include`, `exclude`에 따라 파일에서 메시지를 추출함
2. 새로 추출한 메시지를 기존 카탈로그와 병합함
3. 카탈로그를 갱신해 저장함
4. 언어별 전체 메시지 수와 누락된 번역 수를 출력함

| 옵션 | 설명 |
| --- | --- |
| `files` | 특정 경로에서만 추출함. `lingui extract src/components`. husky로 `lingui extract $(git diff --name-only --staged)`처럼 커밋할 파일만 추출할 수 있음 |
| `--clean` | 소스에서 사라진 obsolete 메시지를 카탈로그에서 제거함. 기본은 번역을 잃지 않도록 병합만 함 |
| `--overwrite` | `sourceLocale`의 번역을 소스로 덮어씀 |
| `--format <format>` | 지정한 포맷으로 카탈로그를 씀 |
| `--locale <locale>` | 지정한 로케일만 추출함 |
| `--convert-from <format>` | 이전 포맷의 카탈로그를 변환함 |
| `--watch` | 설정이나 명령에 지정한 경로의 변경을 감시함. obsolete 번역을 지우지 않으므로 개발용 |
| `--debounce <delay>` | 여러 파일 변경을 묶어 지정한 ms만큼 늦게 추출함 |
| `--workers <n>` | 워커 스레드 수. 기본은 CPU 수 - 1(최대 8), 1~2코어 머신은 모든 코어. `--workers 1`이면 단일 프로세스 |

워커 스레드는 큰 프로젝트에서 성능을 크게 높이지만, 작은 프로젝트에서는 스레드 시작 비용 때문에 효과가 적거나 오히려 느릴 수 있고, 풀이 클수록 메모리도 더 쓴다.

### extract-template

```shell
lingui extract-template [--verbose]
```

소스에서 메시지를 추출해 `.pot` 템플릿 파일을 만든다. 결과물은 버전 관리에서 무시해도 된다. 카탈로그가 소스와 동기화되지 않아 메시지가 빠져 있으면 앱이 템플릿 파일로 폴백하므로, 빌드 전에 실행해 모든 메시지를 포함시키는 것을 권한다.

### compile

```shell
lingui compile
    [--strict]
    [--format <format>]
    [--verbose]
    [--typescript]
    [--namespace <namespace>]
    [--watch [--debounce <delay>]]
    [--workers <n>]
    [--output-prefix <prefix>]
```

번역이 끝난 카탈로그를 압축된 JS/TS 파일로 컴파일한다. 결과는 `JSON.parse`로 일반 JS 객체가 되는 문자열이다.

```ts
export const messages = JSON.parse(`{
// 키(번역 ID)와 값(번역)으로 된 객체
}`);
```

컴파일 파일에 들어가는 메시지는 다음 순서로 결정된다.

1. 해당 로케일의 번역
2. 해당 로케일의 폴백 로케일 번역
3. 기본 폴백 로케일 번역
4. 메시지 키

`catalogsMergePath`를 설정하면 로케일마다 파일 하나로 병합할 수도 있다. 컴파일된 파일은 배포할 때마다 새로 만들어야 하므로 버전 관리에서 무시하고(`your_locale_folder/**/*.js`), CI의 배포 과정에서 생성하기를 권한다.

| 옵션 | 설명 |
| --- | --- |
| `--strict` | 폴백 로케일을 적용한 뒤에도 누락된 번역이 있거나 메시지 컴파일 에러가 나면 실패함. Lingui 6의 기본 검증 동작을 유지하는 옵션임. 컴파일 결과의 폴백 해석은 같지만 검증에 실패한 로케일의 카탈로그는 생성되지 않을 수 있음 |
| `--overwrite` | 원문 로케일 번역을 소스로 덮어씀 |
| `--format <format>` | 카탈로그 포맷 |
| `--namespace` | 컴파일 카탈로그의 네임스페이스. 전역 설정은 `compileNamespace` |
| `--typescript` | `compileNamespace: "ts"`와 같음. `{compiledFile}.ts`를 만들고 export 객체에 타입을 붙임 |
| `--watch` | 정의한 로케일 카탈로그 파일(`locales/en/messages.po` 등)의 변경만 감시함 |
| `--debounce <delay>` | 연속 변경 시 컴파일을 늦춤 |
| `--workers <n>` | `extract`와 같음 |
| `--output-prefix <prefix>` | 컴파일 파일 맨 앞에 붙일 헤더. 기본 `/*eslint-disable*/` |

```shell
# Oxlint
lingui compile --output-prefix "/*oxlint-disable*/"

# Biome
lingui compile --output-prefix "/*biome-ignore lint: auto-generated*/"

# 접두사 없음
lingui compile --output-prefix ""
```

### check

`lingui check`는 검증 하위 명령의 네임스페이스다. 하위 명령 없이 실행하면 도움말만 출력한다. 컴파일 결과물은 필요 없지만 오래된 카탈로그나 누락된 번역으로 CI를 빨리 실패시키고 싶을 때 쓴다.

```shell
lingui check sync
    [--locale <locale, [...]>]
    [--clean]
    [--overwrite]
    [--verbose]
    [--workers <n>]

lingui check missing
    [--locale <locale, [...]>]
    [--mode <resolved|catalog>]
    [--verbose]
    [--workers <n>]
```

| 하위 명령 | 검사 내용 |
| --- | --- |
| `sync` | 로케일 카탈로그가 현재 소스와 동기화되어 있는지 확인함. 기대하는 카탈로그와 기존 카탈로그가 다르면 실패함. `.pot` 템플릿은 검사하지 않음. `--clean`은 비교 전에 기대 카탈로그에서 obsolete 메시지를 빼지만, 기존 카탈로그의 obsolete 메시지는 여전히 동기화 안 됨으로 보고함. `--overwrite`는 `extract --overwrite`와 같은 결과를 기대함 |
| `missing` | 누락된 번역이 있는지 확인함. 컴파일하지 않고 검증만 함 |

`missing --mode`는 두 가지다.

- `resolved`(기본): `fallbackLocales`를 적용한 뒤에도 번역이 없을 때만 실패함. `lingui compile --strict`와 같음
- `catalog`: 폴백을 적용하기 전에 대상 로케일 카탈로그 자체에 누락이 있으면 실패함

### 원문 로케일과 CI

누락된 번역을 검사할 때 소스가 영어라면 영어 카탈로그는 번역이 필요 없는데도 누락으로 잡힌다. `sourceLocale`을 설정하면 해결된다. CI에서는 빌드 과정에 `compile`을 넣거나 webpack 로더, Vite 플러그인, Metro 트랜스포머를 쓴다. 현지화 구성에 따라 CI에서 `extract`를 실행하고 추출한 메시지를 번역 서비스에 업로드할 수도 있다.

## 설정 (Configuration)

> 원문: https://lingui.dev/ref/conf

Lingui는 `lingui.config.js`나 `lingui.config.ts`에서 설정 객체를 찾는다. 환경 변수 `LINGUI_CONFIG`로 설정 파일 경로를 지정할 수도 있고, TypeScript 설정은 ESM 형식의 `export default`를 쓸 수 있다.

### 카탈로그와 로케일

#### catalogs

메시지 카탈로그 위치와 `extract`가 훑을 파일을 정한다. 기본값은 다음과 같다.

```js
[
  {
    path: "<rootDir>/locale/{locale}/messages",
    include: ["<rootDir>"],
    exclude: ["**/node_modules/**"],
  },
];
```

- `path`: 카탈로그 위치. 슬래시로 끝나면 안 되고 확장자도 넣지 않음(확장자는 `format`이 정함). `{locale}`은 로케일로 치환됨
- `include`, `exclude`: 추출에 포함하거나 뺄 파일 패턴. minimatch로 매칭함
- `<rootDir>`: 프로젝트 루트. 기본은 설정 파일 위치
- `path`, `include`, `exclude`는 현재 프로세스의 작업 디렉터리 기준으로 해석함
- `path`의 `{name}`은 카탈로그 이름으로 치환됨. `{name}`은 `*` 글롭처럼 동작하므로 소스 경로에도 넣어야 함

`locales: ["en", "cs"]`, `format: "po"`일 때 구성 예는 다음과 같다.

| 구성 | 설정 | 결과 |
| --- | --- | --- |
| 한 디렉터리에 모두 | `{ path: "locales/{locale}" }` | `locales/en.po`, `locales/cs.po` |
| 로케일별 디렉터리 | `{ path: "locales/{locale}/messages" }` | `locales/en/messages.po`, `locales/cs/messages.po` |
| 컴포넌트 디렉터리 안에 컴포넌트별 | `{ path: "components/{name}/locale/{locale}", include: ["components/{name}/"] }` | `components/LoginForm/locale/en.po` 등 |
| 공유 디렉터리에 컴포넌트별 | `{ path: "locale/{locale}/{name}", include: ["components/{name}/"] }` | `locale/en/LoginForm.po` 등 |

#### locales, sourceLocale, fallbackLocales

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `locales` | `[]` | 프로젝트의 로케일 태그. `extract`와 `compile`이 로케일마다 카탈로그를 씀. 유효한 BCP-47 코드여야 함 |
| `sourceLocale` | `""` | 소스 파일 메시지 ID의 언어. 이 로케일의 카탈로그는 메시지 ID를 그대로 쓰므로 번역이 필요 없지만, 원하면 번역으로 덮어쓸 수 있음 |
| `fallbackLocales` | `{}` | 번역이 없을 때 쓸 로케일. 기본은 CLDR Parent Locales를 따르고, `false`면 기본 메시지나 ID를 씀 |

`sourceLocale`은 메시지 ID가 어떤 언어인지 정하고, `fallbackLocales`는 특정 로케일에 메시지가 없을 때 대신 쓸 번역을 정한다는 점이 다르다.

```json
{
  "fallbackLocales": {
    "en-US": ["en-GB", "en"],
    "es-MX": "es",
    "default": "en"
  }
}
```

`en-US`에 번역이 없으면 `en-GB`, 그다음 `en`을 찾고, `default`는 모든 로케일의 기본 폴백이다.

#### pseudoLocale

의사 현지화에 쓸 로케일이다. `locales`에 포함되어 있어야 한다. 문자열(deprecated), 내부 `pseudolocale` 라이브러리를 설정하는 객체, 여러 의사 로케일을 정의하는 객체 배열로 줄 수 있다. HTML 태그, ICU 매크로, 변수를 보존하기 위한 토큰 구분자는 Lingui가 내부에서 관리하므로 설정할 수 없다.

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `locale` | - | 의사 현지화 로케일(객체 형태에서 필수) |
| `prepend`, `append` | `""` | 모든 메시지 앞뒤에 붙일 문자열 |
| `extend` | `0` | 문자열 폭을 비율만큼 늘림. `0.3`이면 30% |
| `extendCharacter` | `" "` | `extend`로 늘릴 때 채울 문자 |
| `override` | `undefined` | 토큰이 아닌 모든 문자를 이 문자로 바꿈. 번역 안 된 문자열을 빨리 찾을 때 유용함 |
| `rightToLeft` | `false` | 유니코드 RTL 오버라이드 마크를 넣어 RTL 언어를 흉내 냄 |

```ts
export default defineConfig({
  locales: ["en", "pseudo-en", "pseudo-ar"],
  sourceLocale: "en",
  pseudoLocale: [
    { locale: "pseudo-en", prepend: "⟦ ", append: " ⟧", extend: 0.4 },
    { locale: "pseudo-ar", rightToLeft: true },
  ],
  catalogs: [],
});
```

### 컴파일 출력

#### catalogsMergePath

`compile` 중 번역된 카탈로그를 로케일마다 파일 하나로 병합할 경로다. 컴포넌트별로 나눈 카탈로그(`locale/en/LoginForm.po` 등)에 `"catalogsMergePath": "locales/{locale}"`를 주면 컴포넌트별 `.js` 대신 `locales/en.js`, `locales/cs.js`가 생긴다.

#### compileNamespace

컴파일된 메시지를 export하는 방식이다. 기본값은 `cjs`다.

| 값 | 출력 |
| --- | --- |
| `cjs` | `module.exports={messages: {...}}` |
| `es` | `export const messages = {...}` |
| `ts` | ES named export와 `Messages` 타입 선언 |
| `json` | `{"messages": {...}}` |
| `window.<name>`, `global.<name>` | `window.i18n={messages: {...}}`처럼 전역 객체에 할당 |

#### compilerBabelOptions

메시지를 컴파일해 파일을 생성할 때 쓰는 추가 Babel 옵션이다. 내부적으로 `@babel/generator`를 쓰며, 기본값은 `{ minified: true, jsescOption: { minimal: true } }`다. `jsescOption.minimal: false`면 ASCII가 아닌 문자를 이스케이프한다.

### 추출과 포맷

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `format` | `po` | 카탈로그 포맷. 다른 포매터는 별도 패키지. `format: formatter({ lineNumbers: false })` |
| `orderBy` | `message` | 카탈로그 메시지 정렬. `message`(원문), `messageId`(ID, 커스텀 ID가 없으면 `js-lingui-id`), `origin`(`App.js:3` 같은 출처), 커스텀 비교 함수 |
| `rootDir` | 설정 파일이나 `package.json`이 있는 디렉터리 | 추출 시 메시지를 찾는 디렉터리. 다른 경로 설정의 `<rootDir>` 토큰이 이 값을 가리킴 |
| `extractors` | `[babel]` | 코드베이스에 쓸 추출기 목록 |
| `extractorParserOptions` | - | deprecated. `createBabelExtractor({ parserOptions: { tsExperimentalDecorators: true } })`처럼 추출기에 직접 넘김. `tsExperimentalDecorators`(TS 실험적 데코레이터), `flow`(Flow 문법)를 받음 |

```ts
export default defineConfig({
  orderBy: (a, b) => {
    // a, b는 { messageId: string, entry: ExtractedMessageType }
    const aIsGlobal = a.messageId.startsWith("global.");
    const bIsGlobal = b.messageId.startsWith("global.");

    // global.* 항목을 앞에 둔다
    if (aIsGlobal && !bIsGlobal) return -1;
    if (!aIsGlobal && bIsGlobal) return 1;

    return a.messageId.localeCompare(b.messageId);
  },
});
```

### 런타임 모듈과 매크로

#### runtimeConfigModule

기본값은 `["@lingui/core", "i18n"]`이다. 매크로가 참조할 `i18n` 객체를 export하는 모듈 경로와 import 이름이다. `setupI18n`으로 만든 커스텀 객체를 쓸 때만 설정한다.

```json
{
  "runtimeConfigModule": ["./custom-i18n-config", "myI18n"]
}
```

`Trans`나 `useLingui` 매크로가 import될 모듈을 바꾸려면 객체 형태로 준다. Vue와 Solid의 `defineConfig`가 이 형태를 쓴다.

```json
{
  "runtimeConfigModule": {
    "Trans": ["./custom-config", "Trans"],
    "useLingui": ["./custom-config", "useLingui"]
  }
}
```

#### descriptorFields

기본값은 `auto`다. 매크로 컴파일러가 변환된 코드에 남길 디스크립터 필드를 정한다. 매크로 플러그인에 자체 `descriptorFields` 옵션이 없으면 이 값을 읽으므로, 여기 한 번만 설정하면 모든 트랜스파일러에 적용된다.

| 값 | 동작 |
| --- | --- |
| `auto` | 프로덕션(`NODE_ENV === "production"`)에서는 `id`만, 그 외에는 `all`처럼 동작 |
| `all` | `id`, `message`, `context`, `comment`를 모두 남김. 추출 시 CLI가 씀 |
| `id-only` | `id`만 남김. 프로덕션에 가장 최적화됨 |
| `message` | `id`, `message`, `context`를 남기고 `comment`는 뺌. 런타임에 메시지와 컨텍스트가 필요할 때 |

#### macro 옵션

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `macro.corePackage` | `["@lingui/macro", "@lingui/core/macro"]` | 코어 매크로로 인식할 패키지 이름. 외부 프레임워크 통합용 |
| `macro.jsxPackage` | `["@lingui/macro", "@lingui/react/macro"]` | JSX 매크로로 인식할 패키지 이름 |
| `macro.jsxPlaceholderAttribute` | `undefined` | `<Trans>` 안 JSX 요소에 플레이스홀더 이름을 주는 속성. 출력에서 제거됨 |
| `macro.jsxPlaceholderDefaults` | `undefined` | 태그 이름과 기본 플레이스홀더 이름의 매핑. 명시적 속성이 우선함 |
| `macro.idPrefixLeader` | `undefined` | 지정하면 `lingui-set idPrefix`가 이 문자열로 시작하는 명시적 ID에만 접두사를 붙임. 리더 문자열은 최종 ID에 남음 |
| `macro.jsxRuntime` | `undefined` | JSX 매크로가 생성할 런타임 의미. `"react"`, `"solid"`, `"vue"` |
| `experimental.runtimeMacro` | `false` | `@lingui/core/runtime-macro`로 정의한 메시지를 추출함. 실험적 |

```jsx
// macro: { idPrefixLeader: "." }

// lingui-set idPrefix="myPrefix"
<Trans id=".withPrefix">With prefix</Trans> // id="myPrefix.withPrefix"
<Trans id="unprefixed">Unprefixed</Trans> // id="unprefixed"
```

## 카탈로그 포맷 (Catalog Formats)

> 원문: https://lingui.dev/ref/catalog-formats

카탈로그 포맷은 오프라인 카탈로그 파일의 형식이다. 프로덕션에서는 쓰이지 않고 JS 모듈로 컴파일된다. 포맷 선택은 팀의 국제화 워크플로에 달렸지만, 런타임 카탈로그는 추가 오버헤드 없이 빠르게 파싱되도록 최대한 단순해야 하기 때문에 컴파일 단계를 둔다.

### PO

gettext 국제화 시스템의 번역 파일 형식으로, Lingui의 **기본이자 권장** 포맷이다. 긴 메시지도 읽기 쉽고, 번역가 주석, 메타데이터(출처, 플래그), 컨텍스트를 지원하며, 많은 현지화 도구가 지원하는 표준 형식이다. 패키지는 `@lingui/format-po`다.

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `origins` | `true` | 메시지가 쓰인 소스 위치를 주석으로 넣음 |
| `lineNumbers` | `true` | 출처 주석에 줄 번호를 넣음 |
| `printLinguiId` | `false` | 각 메시지에 Lingui가 생성한 `js-lingui-id: hash` 주석을 넣음 |
| `explicitIdAsDefault` | `false` | 명시적 ID 메시지는 `msgid`를 그대로 쓰고 `js-lingui-explicit-id` 플래그를 붙임 |
| `customHeaderAttributes` | `{}` | PO 헤더에 추가할 키-값 |
| `printPlaceholdersInComments` | `true` | 이름 없는 플레이스홀더의 값을 주석으로 출력함. 기본은 앞의 3개, `{ limit }`으로 조절 |
| `foldLength` | `0` | 긴 문자열을 접을 최대 줄 폭. `0`이면 실제 줄바꿈에서만 나눔 |
| `compactMultiline` | `true` | 여러 줄 문자열을 첫 줄부터 내용으로 시작함. `false`면 첫 줄을 비우는 GNU gettext 전통 형식. 빈 첫 줄을 지우는 번역 플랫폼과 호환되므로 compact를 권장함 |

```po
#: src/App.js:3
#. Comment for translators
msgid "messageId"
msgstr "Translated Message"

#: src/App.js:3
#, obsolete
msgid "obsoleteId"
msgstr "Obsolete Message"

#: src/Inbox.js:12
msgctxt "my context"
msgid "msg.inbox"
msgstr "Message Inbox"

msgid "{count, plural, one {Message} other {Messages}}"
msgstr "{count, plural, one {Message} other {Messages}}"

#. placeholder {0}: user.name
msgid "Hello {0} {value}"
msgstr "Hello {0} {value}"
```

### PO with gettext Plurals

기본 PO 포매터가 내보내는 ICU 복수형 문법을 이해하지 못하는 현지화 백엔드라면 `@lingui/format-po-gettext`로 gettext 고유의 복수형으로 읽고 쓴다.

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `origins`, `lineNumbers` | `true` | PO와 같음 |
| `disableSelectWarning` | `false` | 지원하지 않는 `Select` 기능 경고를 끔 |
| `customICUPrefix` | `"js-lingui:"` | ICU·복수형 주석의 접두사 |
| `mergePlurals` | `false` | 내용은 같고 변수만 다른 복수형 항목을 PO 항목 하나로 합침 |
| `foldLength`, `compactMultiline` | `0`, `true` | PO와 같음 |

복수형 메시지는 명시적 ID 유무에 따라 다르게 내보낸다.

```po
# 커스텀 ID "my_message", someCount 기준 복수형. msgid_plural은 _plural 접미사를 붙여 만듦
#. js-lingui:pluralize_on=someCount
msgid "my_message"
msgid_plural "my_message_plural"
msgstr[0] "Singular case"
msgstr[1] "Case number {someCount}"

# 커스텀 ID 없음. 역직렬화할 때 카탈로그 항목과 맞추려고 원래 ICU 메시지를 주석에 저장함
#. js-lingui:icu=%7BanotherCount%2C+plural%2C+one+%7BSingular+case%7D+other+%7BCase+number+%7BanotherCount%7D%7D%7D&pluralize_on=anotherCount
msgid "Singular case"
msgid_plural "Case number {anotherCount}"
msgstr[0] "Singular case"
msgstr[1] "Case number {anotherCount}"
```

일부 TMS는 주석을 80자 이하로 줄바꿈하거나 `js-lingui:` 접두사를 잘 읽지 못하므로 `customICUPrefix`로 접두사를 바꾼다. 같은 문자열의 `plural` 호출 두 개가 서로 다른 변수로 복수형을 만들면 `msgid`가 같은 PO 항목이 둘 생기는데, 중복 `msgid`를 허용하지 않는 TMS라면 `mergePlurals`로 추출 시 하나로 합친다. 컴파일할 때 다시 여러 단위로 펼쳐진다.

이 포맷은 PO에서 ICU 복수형을 쓸 수 없을 때만 쓴다. 제약이 많다.

- 메시지 안에 복수형을 중첩하거나 여러 개 쓰면 gettext 복수형으로 표현할 수 없어 올바르게 출력되지 않음
- `<Trans>You have <Plural … /></Trans>`처럼 `Trans` 안의 `Plural`은 `msgid`/`msgid_plural`이 아니라 ICU 메시지 하나로 내보냄. 복수형을 최상위 번역 단위로 두고 ESLint 규칙 `no-plural-inside-trans`로 잡음
- `select`와 `selectOrdinal`은 gettext로 표현할 수 없어 원래 ICU 형식을 `msgid`/`msgstr`에 저장함
- 복수형이 셋 이상인 원문 언어는 커스텀 ID 없이는 어려움. gettext는 항목을 식별하는 복수형이 `msgid`, `msgid_plural` 두 개뿐임
- gettext는 언어별 음수·소수 복수형 규칙을 지원하지 않음

### JSON

`@lingui/format-json`은 `style` 옵션으로 두 형태를 지원한다. `origins`, `lineNumbers`, `indentation`(기본 2) 옵션도 받는다.

| 스타일 | 특징 |
| --- | --- |
| `minimal` | 메시지 ID를 키로, 번역을 값으로 둔 평평한 JSON. 오프라인 전용이라 중첩 키로 공간을 아낄 이유가 없음. 기본 메시지, 출처, 플래그(obsolete, fuzzy 등) 같은 메타데이터를 모두 잃음 |
| `lingui`(기본) | Lingui 내부 데이터를 그대로 JSON으로 출력함. 여러 포맷을 지원하기 전 Lingui의 원래 포맷이고, CLI 위에서 카탈로그를 더 처리하는 도구에 유용함 |

```json
{
  "messageId": {
    "translation": "Translated message",
    "message": "Default message",
    "description": "Comment for translators",
    "origin": [["src/App.js", 3]]
  },
  "obsoleteId": {
    "translation": "Obsolete message",
    "origin": [["src/App.js", 3]],
    "obsolete": true
  }
}
```

### CSV

`@lingui/format-csv`는 스프레드시트 같은 도구와 주고받기 위한 단순한 형식이다. 메시지 ID와 메시지(원문 또는 번역) 두 열이며 설정 옵션이 없다.

```csv
messageId,Message
msg.common,String for translation
```

## 빌드 도구 플러그인

### Vite 플러그인

> 원문: https://lingui.dev/ref/vite-plugin

`@lingui/vite-plugin`은 카탈로그를 즉석에서 컴파일하고, 매크로를 네이티브로 변환하며, Vite 통합에 필요한 설정을 제공한다. 코드에서는 동적 import로 필요한 카탈로그만 로드한다. 확장자는 반드시 써야 하고, `.po`가 아닌 포맷이면 `?lingui` 접미사를 붙인다.

```ts
export async function dynamicActivate(locale: string) {
  const { messages } = await import(`./locales/${locale}.po`);
  // JSON 카탈로그: await import(`./locales/${locale}.json?lingui`)

  i18n.load(locale, messages);
  i18n.activate(locale);
}
```

| 옵션 | 설명 |
| --- | --- |
| `failOnMissing` | 누락된 번역이 있으면 빌드를 실패시킴. `true`/`"resolved"`는 폴백 적용 후 기준, `"catalog"`는 폴백 적용 전 대상 카탈로그 기준 |
| `failOnCompileError` | 메시지 컴파일 에러가 나면 빌드를 실패시킴 |
| `macroTransform` | 네이티브 매크로 변환. `true` 또는 `macro`, `parser` 덮어쓰기 객체. 기본 `false` |

#### 네이티브 매크로 변환

Rust와 SWC 기반 툴체인인 `@lingui/native-tools`로 `t`, `msg`, `<Trans>` 등을 변환한다. 켜면 Lingui 매크로를 위한 `@rolldown/plugin-babel`과 `linguiTransformerBabelPreset`, `@lingui/babel-plugin-lingui-macro`, `@lingui/swc-plugin`이 필요 없다. SWC와 Lingui 플러그인 조합보다 최대 2.5배, Babel보다 최대 29배 빠르다. 지금은 기본으로 꺼져 있고 다음 메이저에서 기본값이 된다.

- `@vitejs/plugin-react`, `@vitejs/plugin-react-swc`, Rolldown 기반 Vite 8+에서 동작함
- `pre` 단계에서 실행되고 Lingui 매크로를 import하는 파일만 건드림
- `macro.jsxRuntime: "vue"`는 아직 지원하지 않아 설정하면 에러가 남. Vue는 Babel 매크로 플러그인을 계속 씀
- `macro.corePackage`, `macro.jsxPackage`, `macro.jsxPlaceholderAttribute`, `macro.jsxPlaceholderDefaults`, `macro.jsxRuntime`, `macro.idPrefixLeader`, `runtimeConfigModule`은 Lingui 설정에서 읽으므로 대개 `true`면 충분함
- 프로덕션 빌드는 `id`만 남은 디스크립터를, 개발 빌드는 `message`도 남긴 디스크립터를 생성함. Babel, SWC 플러그인과 같은 동작이며 `macro` 덮어쓰기의 `descriptorFields`로 바꿀 수 있음
- macOS, Linux, Windows, Android용 사전 빌드 바이너리만 있고 WASM 폴백이 없음. 바이너리는 `macroTransform`을 켰을 때만 지연 로드됨
- `lingui extract`는 여전히 기본으로 Babel을 씀. Babel 없이 추출하려면 네이티브 추출기를 씀

```ts
lingui({
  macroTransform: {
    // lingui.config의 매크로 옵션 덮어쓰기. 명시한 값이 우선함
    macro: {
      jsxPlaceholderAttribute: "_t",
    },
    // .swcrc의 jsc.parser와 같은 SWC 파서 옵션. 지정하면 기본값을 대체함
    parser: {
      syntax: "typescript",
      decorators: true,
    },
  },
});
```

#### linguiTransformerBabelPreset에서 옮기기

`@rolldown/plugin-babel`을 쓴다면 `@lingui/vite-plugin`이 export하는 `linguiTransformerBabelPreset`으로 매크로를 변환할 수 있다. 이 프리셋은 deprecated가 아니지만 네이티브 변환을 권하는 안내를 출력하고, `LINGUI_SUPPRESS_BABEL_WARNING=1`로 숨길 수 있다. 네이티브 변환으로 옮기는 절차는 다음과 같다.

1. `lingui({ macroTransform: true })`로 네이티브 변환을 켬
2. `@rolldown/plugin-babel` 프리셋에서 `linguiTransformerBabelPreset`을 뺌. Babel을 Lingui에만 썼다면 `@rolldown/plugin-babel`과 `@lingui/babel-plugin-lingui-macro`를 함께 제거함
3. React Compiler 같은 다른 프리셋 때문에 `@rolldown/plugin-babel`을 남긴다면 `plugins`에서 `lingui()`를 `babel()` 앞에 둬 매크로가 먼저 변환되게 함

### SWC 플러그인

> 원문: https://lingui.dev/ref/swc-plugin

`@lingui/swc-plugin`은 Lingui 매크로의 Rust 버전이다. SWC 플러그인 지원은 아직 실험적이고 `@swc/core` 버전 간 semver 호환이 보장되지 않으므로, 호환되는 `@swc/core` 버전에 맞는 플러그인 버전을 골라야 한다. plugins.swc.rs에서 호환 버전을 확인하고, Yarn의 `resolutions`나 npm 8.3 이상의 `overrides`로 `@swc/core` 버전을 고정할 수 있다.

```json
{
  "jsc": {
    "experimental": {
      "plugins": [
        [
          "@lingui/swc-plugin",
          {
            "runtimeModules": {
              "i18n": ["@lingui/core", "i18n"],
              "trans": ["@lingui/react", "Trans"]
            },
            "jsxPlaceholderAttribute": "_t",
            "jsxPlaceholderDefaults": { "a": "link", "strong": "bold" },
            "descriptorFields": "message"
          }
        ]
      ]
    }
  }
}
```

Next.js에서는 `next.config.js`의 `experimental.swcPlugins`에 같은 배열을 넣는다.

| 옵션 | 설명 |
| --- | --- |
| `runtimeModules` | 런타임 모듈 이름과 모듈 경로·export 이름의 매핑. 전역 `i18n`을 참조하는 매크로에 필수이며 `runtimeConfigModule`에 대응함 |
| `jsxPlaceholderAttribute`, `jsxPlaceholderDefaults` | `<Trans>` 안 요소의 이름 있는 플레이스홀더 |
| `descriptorFields` | `"auto"`(기본), `"all"`, `"id-only"`, `"message"`. 설정 파일의 `descriptorFields`와 의미가 같음 |

SWC 플러그인은 `lingui.config`를 읽지 않으므로 설정의 `runtimeConfigModule` 등을 바꿨다면 여기에도 반영해야 한다.

### webpack 호환 로더

> 원문: https://lingui.dev/ref/loader

`@lingui/loader`는 Webpack, Rspack, Rsbuild에서 쓰는 카탈로그 로더다. `lingui compile`을 실행하고 결과 JS/TS 파일을 import하는 대신, `.po` 파일을 직접 import해 즉석에서 컴파일한다. 번들러 설정에 규칙을 넣고 인라인 로더 문법 없이 import하는 방식을 권한다.

```js
module: {
  rules: [
    {
      test: /\.po$/,
      use: [
        {
          loader: "@lingui/loader",
          options: {
            failOnCompileError: true,
          },
        },
      ],
    },
  ],
}
```

```ts
export async function dynamicActivate(locale: string) {
  const { messages } = await import(`../locales/${locale}/messages.po`);
  // 인라인 문법: await import(`@lingui/loader!./locales/${locale}/messages.po`)
  i18n.loadAndActivate({ locale, messages });
}
```

옵션 `failOnMissing`, `failOnCompileError`는 Vite 플러그인과 같다. 확장자는 반드시 쓴다. `.json` 카탈로그는 webpack 호환 번들러가 default export ES 모듈로 로드하므로 `(await import(...)).default`에서 `messages`를 꺼낸다.

### Metro 트랜스포머

> 원문: https://lingui.dev/ref/metro-transformer

`@lingui/metro-transformer`는 React Native의 Metro 번들러가 `.po`를 즉석 컴파일하게 하는 트랜스포머다. Expo SDK 50, React Native 0.73 이상만 지원하고, `po`와 `pot` 카탈로그만 다루며, 아직 베타다. `metro.config.js`에 `babelTransformerPath`를 지정하고 `sourceExts`를 갱신한다.

```js
// Expo
const { getDefaultConfig } = require("expo/metro-config");

const config = getDefaultConfig(__dirname);
const { transformer, resolver } = config;

config.transformer = {
  ...transformer,
  babelTransformerPath: require.resolve("@lingui/metro-transformer/expo"),
};
config.resolver = {
  ...resolver,
  sourceExts: [...resolver.sourceExts, "po", "pot"],
};

module.exports = config;
```

순수 React Native는 `@lingui/metro-transformer/react-native`를 쓰고 `@react-native/metro-config`의 `mergeConfig`로 합친다. 그다음 `.po`를 직접 import하고, TypeScript라면 `.po` 모듈 선언을 추가한다. 트랜스포머 캐시를 비우려고 `expo start -c`나 `yarn start --reset-cache`로 Metro를 재시작하고, Lingui 설정 파일을 바꿀 때도 재시작한다.

```ts
// src/po-types.d.ts
declare module "*.po" {
  import type { Messages } from "@lingui/core";
  export const messages: Messages;
}
```

### Vue 추출기

> 원문: https://lingui.dev/ref/extractor-vue

`@lingui/extractor-vue`는 `.vue` 파일의 `<script>`, `<script setup>`, `<template>` 블록에서 메시지를 추출한다. 템플릿 매크로(`<Trans>`, `<Plural>`, `<Select>`, `<SelectOrdinal>`, `` t`...` ``)를 추출하려면 `@lingui/vue`와 Vue 3.4 이상이 필요하다. `@lingui/vue`는 선택적 peer 의존성이라 없으면 `<script>`의 메시지와 `<template>`의 `i18n._()` 호출만 추출한다. Lingui 설정은 JS나 TS여야 한다.

| 옵션 | 설명 |
| --- | --- |
| `template` | 템플릿 변환 옵션(예: `{ tags: { Trans: "T" } }`). 템플릿 매크로는 추출 전에 컴파일되어 빌드 타임과 같은 ID가 나옴. `false`면 템플릿에서 `i18n._()`만 추출함 |
| `compilerOptions` | `@vue/compiler-sfc` 옵션. `whitespace`가 남길 줄바꿈과 공백을, `delimiters`가 보간 기준을 정하므로 메시지 텍스트와 생성 ID가 이에 의존함. 빌드에서 `@vitejs/plugin-vue`에 준 값과 맞춰야 함 |
| `reactivityTransform` | Reactive Props Destructure를 쓰면 컴파일러가 구조 분해된 props를 `__props.name`으로 바꿔 `` t`Hello ${name}` ``의 메시지와 ID가 달라짐. 이 옵션은 추출 전에 `<script setup>`을 컴파일해 ID를 맞춤. `macro.jsxRuntime`이 `"vue"`면(`@lingui/vue/config`가 설정) 기본으로 켜짐 |
| `extractor` | 블록을 JS로 컴파일한 뒤 넘길 추출기. 기본은 Babel 추출기 |

SWC 네이티브 추출기와 함께 쓰려면 같은 인스턴스를 `extractors`와 `createVueExtractor({ extractor: swc })`에 모두 넘긴다. `.vue` 파일을 가리키는 출처를 얻으려면 Vue 추출기가 넘기는 소스맵을 읽는 `@lingui/native-tools` 0.2.0 이상을 쓴다.

```js
import { createVueExtractor } from "@lingui/extractor-vue";
import { createSwcExtractor } from "@lingui/native-tools";

const swc = createSwcExtractor();

export default defineConfig({
  extractors: [swc, createVueExtractor({ extractor: swc })],
});
```

## 로케일 감지 (Locale Detection)

> 원문: https://lingui.dev/ref/locale-detector

`@lingui/detect-locale`은 약 1kB(gzip)의 가벼운 패키지로, 여러 전략으로 사용자 로케일을 판단한다. 대부분의 감지기는 document, location, window 객체를 인자로 받으므로 테스트나 서버 측 감지에 쓰기 좋다.

| 함수 | 동작 |
| --- | --- |
| `detect(...detectors)` | 감지기를 순서대로 실행해 처음 찾은 유효한 로케일을 돌려줌 |
| `multipleDetect(...detectors)` | 각 감지기가 찾은 로케일을 모두 배열로 돌려줌 |
| `fromCookie(key)` | 쿠키에서 키로 로케일을 읽음 |
| `fromHtmlTag(tag)` | HTML 문서의 속성(보통 `lang`, `xml:lang`)을 읽음 |
| `fromNavigator()` | 브라우저 언어 설정을 읽음. IE11 같은 구형 브라우저와도 호환됨 |
| `fromPath(index)` | `location.pathname`을 나눠 지정한 위치의 값을 씀 |
| `fromStorage(key, { useSessionStorage })` | 기본은 `localStorage`, 옵션을 주면 `sessionStorage`에서 읽음 |
| `fromSubdomain(index)` | `location.href`의 서브도메인 조각에서 지정한 위치의 값을 씀 |
| `fromUrl(parameter)` | 쿼리 문자열에서 파라미터를 읽음 |

```jsx
import { detect, multipleDetect, fromUrl, fromStorage, fromNavigator } from "@lingui/detect-locale";

// 문자열이나 커스텀 로직 함수 모두 가능
const DEFAULT_FALLBACK = () => "en";

detect(fromUrl("lang"), fromStorage("lang"), fromNavigator(), DEFAULT_FALLBACK); // "en"
multipleDetect(fromUrl("lang"), fromStorage("lang"), fromNavigator(), DEFAULT_FALLBACK); // ["en", "es"]
```

## ESLint 플러그인 (ESLint Plugin)

> 원문: https://lingui.dev/ref/eslint-plugin

`eslint-plugin-lingui`는 Lingui 사용 실수를 찾아 준다. ESLint를 전역 설치했다면 플러그인도 전역 설치해야 한다.

```js
// eslint.config.js (Flat Config)
import pluginLingui from "eslint-plugin-lingui";

export default [
  pluginLingui.configs["flat/recommended"],
  // 또는 필요한 규칙만
  {
    plugins: { lingui: pluginLingui },
    rules: { "lingui/t-call-in-function": "error" },
  },
];
```

레거시 `.eslintrc`에서는 `"extends": ["plugin:lingui/recommended"]`를 쓰거나 `"plugins": ["lingui"]`와 개별 규칙을 설정한다. Oxlint JS 플러그인으로도 그대로 동작한다. Oxlint는 플러그인의 `configs`를 읽지 않으므로 recommended 규칙을 직접 나열한다. 알려진 유일한 제약은 `no-unlocalized-strings`의 `useTsTypes` 옵션으로, Oxlint가 제공하지 않는 `@typescript-eslint/parser` 타입 정보가 필요하다.

```json
{
  "jsPlugins": ["eslint-plugin-lingui"],
  "rules": {
    "lingui/t-call-in-function": "error",
    "lingui/no-single-tag-to-translate": "warn",
    "lingui/no-single-variables-to-translate": "warn",
    "lingui/no-trans-inside-trans": "warn",
    "lingui/no-expression-in-message": "warn"
  }
}
```

문서에 언급된 주요 규칙은 다음과 같다.

| 규칙 | 잡아내는 것 | recommended |
| --- | --- | --- |
| `t-call-in-function` | 모듈 최상위의 `t` 호출 | O |
| `no-single-variables-to-translate` | `` t`${value}` ``, `<Trans>{value}</Trans>` | O |
| `no-single-tag-to-translate` | `<Trans><b>{value}</b></Trans>` | O |
| `no-trans-inside-trans` | 중첩된 `Trans`로 쪼개진 문장 | O |
| `no-expression-in-message` | 메시지 안의 멤버 표현식, 함수 호출 | O |
| `no-unnamed-tag-placeholders` | 숫자 태그로 추출될 `Trans` 안 요소 | X |
| `no-unlocalized-strings` | 번역되지 않은 문자열 | X |
| `require-comment` | 주석 없는 메시지 | X |
| `require-directive-reset` | 닫지 않은 `lingui-set` | X |
| `require-implicit-id`, `require-explicit-id` | 생성 ID 또는 명시적 ID 강제 | X |
| `no-plural-inside-trans` | `Trans` 안의 `Plural` | X |

## 동기화와 협업 도구 (Sync & Collaboration Tools)

> 원문: https://lingui.dev/tools/introduction

Lingui는 번역 API는 강력하지만 번역가와의 동기화·협업 솔루션은 제공하지 않는다. TMS(Translation Management System)나 CAT(Computer Aided Translation) 도구가 이 역할을 한다.

가장 쉬운 방법은 텍스트 에디터나 Poedit으로 카탈로그를 직접 번역하고, `.po` 파일을 이메일로 번역가에게 보냈다가 받아서 수동으로 반영하는 것이다. 앱이 작고 자주 바뀌지 않으면 충분하지만, 번역할 문장과 대상 언어가 늘수록 번역가와 주고받으며 끊임없이 바뀌는 코드베이스에 카탈로그를 맞추기가 점점 어려워진다. 이때 동기화·협업 도구를 쓰면 `sync` 명령 하나로 `.po`와 `.js`가 최신 번역으로 갱신되고 번역가에게는 새 번역 거리가 알림으로 간다.

| 이점 | 내용 |
| --- | --- |
| 동기화 | `npm run sync` 하나로 모든 번역가와 프로젝트를 동기화함 |
| 번역 인터페이스 | 번역가에게 전문적이고 유연한 UI를 제공함 |
| 번역 메모리 | 이전에 번역한 비슷한 문장을 제안함 |
| 기계 번역 | Google Translate, DeepL 등으로 자동 번역하고 나중에 사람이 교정함 |
| 복수형 관리 | `{count, plural, one {Message} other {Messages}}` 대신 `Message`, `Messages`를 번역하게 함 |
| 일관성 | `{variable}` 보간과 HTML 포맷을 보조함 |

### Crowdin

Crowdin CLI를 레포에 연결하면 소스 파일 업로드, 번역 다운로드와 올바른 위치 저장, 기존 번역 일괄 업로드를 자동화할 수 있다. `crowdin.yml`에 프로젝트 ID와 파일 경로를 적고, `CROWDIN_PERSONAL_TOKEN` 환경 변수로 인증한다.

```yaml
project_id: "123456"
api_token_env: CROWDIN_PERSONAL_TOKEN

preserve_hierarchy: true

files:
  - source: /**/locales/en/*
    translation: /**/locales/%two_letters_code%/%original_file_name%
```

```json
{
  "scripts": {
    "crowdin": "crowdin",
    "sync": "crowdin push && crowdin pull",
    "sync:sources": "crowdin push",
    "sync:translations": "crowdin pull"
  }
}
```

Crowdin의 OTA(Over-The-Air) 콘텐츠 배포를 쓰면 새 릴리스 없이 소스와 번역을 즉시 갱신할 수 있다. Crowdin Marketplace의 Lingui String Exporter 플러그인이 번역을 최적화된 JSON 번들로 컴파일하고, 앱은 Crowdin OTA JS Client로 런타임에 받아 컴파일 단계를 건너뛴다. GitHub·GitLab·Bitbucket 연동, API와 Webhook도 제공한다.

### Translation.io

Translation.io에서 Lingui 프로젝트를 만들면 `format: "po"`와 `service: { name: "TranslationIO", apiKey }`가 들어간 설정 파일을 생성해 주고, 동기화가 `extract` 명령에 포함된다. 팀 관리, 구문 강조, 복수형 관리, 검색, 태그 기반 워크플로를 제공한다.

```json
{
  "scripts": {
    "sync": "lingui extract --overwrite && lingui compile",
    "sync_and_purge": "lingui extract --overwrite --clean && lingui compile"
  }
}
```

`sync`는 새 문자열을 보내고 새 번역을 받으면서 컴파일 카탈로그를 만든다. `sync_and_purge`는 현재 브랜치를 기준으로 쓰이지 않는 문자열을 지우는데, 로컬 브랜치에 없는 문자열은 Translation.io에서 **영구 삭제**되므로 주의한다.

### 서드파티 모듈

| 모듈 | 내용 |
| --- | --- |
| `lingui-for` | Svelte와 Astro 파일에서 `t`, `msg`, `Trans`, `Plural` 매크로를 쓰게 하는 커뮤니티 프로젝트. 공식 Core·React 의미와 추출·컴파일 워크플로를 그대로 따름 |
| `svelte-i18n-lingui` | 원문 텍스트를 카탈로그 ID로 쓰는 gettext 방식의 Svelte/SvelteKit 통합. 커스텀 추출기와 store 기반 반응성 제공 |
| `lingui-rr` | React Router v8 프레임워크 모드 통합. URL 접두사·쿠키 로케일 감지, SSR 번역 상태 동기화, 타입 있는 loader 제공 |
| `@graphcommerce/lingui-next` | GraphCommerce(Next.js) 프로젝트용 통합 |
| `bun-plugin-lingui-macro` | Bun을 런타임·번들러로 쓰는 프로젝트에서 빌드 타임에 매크로를 컴파일함 |
| `linguito` | AI 기능을 더한 카탈로그 관리·검증 CLI |
