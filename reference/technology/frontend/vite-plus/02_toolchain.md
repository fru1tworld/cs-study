# Vite+ 툴체인: check, test, dev, build, pack, run과 캐싱

## 체크 (Check)

> 원문: https://viteplus.dev/guide/check

### 개요

`vp check`는 포맷, 린트, 타입 검사를 한 번에 실행하는 Vite+의 기본 정적 검사 명령이다. 포맷은 [Oxfmt](https://oxc.rs/docs/guide/usage/formatter.html), 린트는 [Oxlint](https://oxc.rs/docs/guide/usage/linter.html), TypeScript 타입 검사는 [tsrs](https://github.com/oxc-project/tsrs)가 담당한다. 세 작업을 별도 도구와 별도 명령으로 돌리는 것보다 하나의 명령으로 묶은 `vp check`가 더 빠르다.

- `vite.config.ts`의 `lint.options`에서 `typeAware`와 `typeCheck`를 모두 켜면 `tsrs-lint` 기반 Oxlint 타입 인식 경로로 타입 검사까지 실행함
- `vp create`와 `vp migrate`는 `typeAware`와 `typeCheck`를 기본으로 켬
- 개발 중 정적 검사를 `vp check` 하나로 끝내려면 두 옵션을 모두 켜는 것을 권장함

### 사용법

```bash
vp check
vp check --fix              # 포맷하고 자동 수정 적용
vp check --fix-dangerously  # 포맷하고, 위험한 수정과 제안까지 포함해 린트 수정 적용
vp check --continue-on-error # 포맷이 실패해도 활성화된 모든 검사를 보고
vp check --quiet            # 린트 경고 숨김, 오류는 보고하고 실패 처리
vp check --deny-warnings    # 린트 경고를 오류로 취급
vp check --no-fmt           # 포맷 생략, 린트(활성화 시 타입 검사 포함)만 실행
vp check --no-lint          # 린트 규칙 생략, 활성화 시 타입 검사는 유지
vp check --no-fmt --no-lint # 타입 검사만 실행 (typeAware와 typeCheck가 모두 켜져 있어야 함)
```

포맷 검사가 실패하면 `vp check`는 린트와 타입 검사를 실행하기 전에 멈춘다. 포맷을 고치고 가능한 린트 수정을 적용하려면 `vp check --fix`를 실행하며, 이 명령은 파일을 변경한다. 포맷을 건너뛰고 나머지 검사만 돌리려면 `vp check --no-fmt`를 쓴다.

`--fix-dangerously`의 동작:

- 위험한 린트 수정과 제안까지 적용함
- `--fix` 없이도 포맷 수정이 함께 적용됨
- 위험한 린트 수정은 프로그램 동작을 바꿀 수 있으므로 커밋 전에 변경 내용을 검토해야 함
- `--fix`와 함께 주면 린트 수정에 대해서는 `--fix-dangerously`가 우선함
- `--fix`처럼 `--no-fmt`, `--continue-on-error`와 함께 쓸 수 있음
- `--no-lint`나 `check.lint: false`로 린트 규칙을 끄면 린트 수정은 생략됨
- 타입 진단은 자동으로 수정되지 않음

`--continue-on-error`의 동작:

- 파일을 수정하지 않고 활성화된 모든 검사를 실행해 포맷, 린트, 타입 오류를 한 번에 보고함
- 타입 검사에는 여전히 `lint.options.typeAware`와 `lint.options.typeCheck` 설정이 필요함
- 뒤쪽 검사가 통과해도 하나라도 실패하면 0이 아닌 종료 코드로 끝남
- 이 플래그가 없으면 기존의 fail-fast 동작이 유지됨
- `--fix`와 함께 쓰면 도구가 실패를 보고해도 계속 진행하고, 린트 수정 후 포맷을 다시 실행함. 종료 코드는 처음 실패한 것을 유지함
- `--no-fmt`, `--no-lint`, `--quiet`, `--deny-warnings`는 평소와 같이 동작함
- 설정 로딩 오류나 명령 시작 오류는 여전히 명령을 중단시킴

`vp check`의 플래그는 파일 경로보다 앞에 둔다(예: `vp check --fix src/index.ts`). 첫 경로 이후의 인자는 `vp check`가 아니라 포맷·린트 도구로 전달된다.

### 설정

`vp check`는 린트와 포맷에 이미 정의한 설정을 그대로 쓴다.

- `vite.config.ts`의 `lint` 블록
- `vite.config.ts`의 `fmt` 블록
- 타입 인식 린트를 위한 TypeScript 프로젝트 구조와 tsconfig 파일

워크스페이스 패키지 안에서 실행해도 `vp check`는 워크스페이스 루트의 `lint`, `fmt` 블록을 사용한다. 패키지 설정은 루트의 포맷 설정, 린트 규칙, 타입 검사 옵션을 대체할 수 없다. 다만 파일 경로와 TypeScript 프로젝트는 패키지 작업 디렉터리 기준으로 해석된다.

권장하는 기본 `lint` 설정:

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  lint: {
    options: {
      typeAware: true,
      typeCheck: true,
    },
  },
});
```

### 기본으로 단계 끄기

매번 플래그를 넘기지 않고 `vp check`가 포맷이나 린트를 건너뛰게 하려면 `vite.config.ts`에 `check` 블록을 둔다. 나머지 툴체인은 쓰되 포맷만 빼고 싶은 프로젝트에 유용하다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  check: {
    fmt: false, // `vp check`는 린트(와 타입 검사)만 하고 포맷은 하지 않음
  },
});
```

- 이 옵션은 `vp check`에만 영향을 주며 단독 `vp fmt`, `vp lint`는 평소대로 동작함
- 설정에서 끄거나 대응하는 `--no-fmt` / `--no-lint` 플래그를 주면 해당 단계를 건너뜀
- 기본값이 모든 `vp check` 실행에 적용되므로 `vp check`를 호출하는 pre-commit 훅에서도 꺼진 단계는 건너뜀

### 설정 읽기

`vp check`는 가능하면 `vite.config.*`를 실행하지 않고 `lint`, `fmt`, `check` 블록을 정적으로 읽고, 그럴 수 없을 때만 Vite를 통해 설정을 로드한다. 설정이 반영되지 않는다면 `VP_SKIP_STATIC_CONFIG=1`로 항상 Vite를 통해 로드하게 할 수 있다.

```bash
VP_SKIP_STATIC_CONFIG=1 vp check
```

## 린트 (Lint)

> 원문: https://viteplus.dev/guide/lint

`vp lint`와 `vp check`는 Vite+에 포함된 Oxlint 버전을 사용한다. 프로젝트에 `oxlint`를 따로 설치해도 이 버전은 바뀌지 않는다.

### 개요

`vp lint`는 Oxc의 린터인 Oxlint 위에 만들어졌다. Oxlint는 대부분의 프론트엔드 프로젝트에서 ESLint를 대체할 빠른 린터로 설계됐고, 핵심 ESLint 규칙과 널리 쓰이는 커뮤니티 규칙을 내장하고 있다.

- 프로젝트 린트는 `vp lint`
- 포맷, 린트, 타입 검사를 한 번에 하려면 `vp check`

### 사용법

```bash
vp lint
vp lint --fix
vp lint --type-aware
```

### 설정

린트 설정은 루트 `vite.config.ts`의 `lint` 블록에 직접 넣어 모든 설정을 한곳에 둔다. Vite+에서는 `oxlint.config.ts`나 `.oxlintrc.json` 사용을 권장하지 않는다.

- `vp lint`는 작업 디렉터리에서 설정을 찾으므로 자체 `lint` 블록이 없는 패키지 디렉터리는 루트 설정을 사용함
- 상대 경로 파일 인자는 원래 의미를 유지함
- 파일·패키지별 규칙은 패키지 설정에 `lint` 블록을 추가하지 말고 `lint.overrides`로 지정함
- `vp check`는 루트 `lint` 블록이 있으면 패키지 디렉터리에서도 그것을 사용하며, 패키지 설정이 이를 대체할 수 없음
- `vp lint -c <path>` 또는 `vp lint --config <path>`로 다른 설정을 명시적으로 선택 가능함
- 명시하지 않으면 Oxlint가 `lint` 블록이 있는 가장 가까운 `vite.config.*`를 찾음
  - 지원 확장자: `.js`, `.mjs`, `.ts`, `.cjs`, `.mts`, `.cts`
- 중첩 설정은 개별 파일 단위로 설정을 덮어쓰지 않음

업스트림 규칙 목록, 옵션, 호환성은 [Oxlint 문서](https://oxc.rs/docs/guide/usage/linter.html)를 참고한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  lint: {
    ignorePatterns: ['dist/**'],
    options: {
      typeAware: true,
      typeCheck: true,
    },
  },
});
```

### 타입 인식 린트

`lint` 블록에서 `typeAware`와 `typeCheck`를 모두 켜는 것을 권장한다.

- `typeAware: true`: TypeScript 타입 정보가 필요한 규칙을 활성화함
- `typeCheck: true`: 린트 중 전체 타입 검사를 활성화함

Vite+는 TypeScript 7 컴파일러의 Rust 포팅인 tsrs를 사용한다. tsrs의 `tsrs-lint` 실행 파일이 Oxlint에 타입 정보를 제공하므로 `vp lint`와 `vp check`에서 바로 타입 검사가 가능하다.

### JS 플러그인

ESLint에서 옮겨 오는 중인데 꼭 필요한 JavaScript 기반 ESLint 플러그인이 몇 개 남아 있다면, Oxlint의 [JS 플러그인 지원](https://oxc.rs/docs/guide/usage/linter/js-plugins)으로 마이그레이션을 끝낼 때까지 그 플러그인을 계속 돌릴 수 있다. JS 플러그인으로 Oxlint용 [커스텀 규칙을 직접 작성](https://oxc.rs/docs/guide/usage/linter/writing-js-plugins.html)할 수도 있다.

### 직접 규칙 작성하기

플러그인 작성 API는 `vite-plus/lint/plugins`에서 가져온다.

```js
// lint/my-plugin.js
import { definePlugin, defineRule } from 'vite-plus/lint/plugins';

const noFoo = defineRule({
  meta: { messages: { noFoo: 'Do not name things "foo".' } },
  create(context) {
    return {
      Identifier(node) {
        if (node.name === 'foo') {
          context.report({ node, messageId: 'noFoo' });
        }
      },
    };
  },
});

export default definePlugin({
  meta: { name: 'my' },
  rules: { 'no-foo': noFoo },
});
```

`lint.jsPlugins`에 등록하고 규칙을 켠다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  lint: {
    jsPlugins: ['./lint/my-plugin.js'],
    rules: {
      'my/no-foo': 'error',
    },
  },
});
```

- 규칙 테스트용 `RuleTester`는 `vite-plus/lint/plugins-dev`에서 제공함
- 두 엔트리포인트 모두 Vite+에 포함된 사본을 재export하므로 API가 항상 번들된 Oxlint와 일치함
- `@oxlint/plugins`나 `oxlint`를 직접 의존성으로 추가하지 말고 이 엔트리포인트를 써야 함
  - 따로 고정한 사본은 플러그인을 로드하는 린터와 버전이 어긋날 수 있음
  - pnpm의 엄격한 레이아웃에서는 플러그인을 가진 모든 패키지가 선언하지 않는 한 플러그인 파일에서 해석되지 않음
- `vp migrate`가 기존 `oxlint`, `@oxlint/plugins` import를 자동으로 바꿔 줌
- 다시 생긴 import는 `vite-plus/prefer-vite-plus-imports` 규칙이 보고함

## 포맷 (Format)

> 원문: https://viteplus.dev/guide/fmt

`vp fmt`와 `vp check`는 Vite+에 포함된 Oxfmt 버전을 사용한다. 프로젝트에 `oxfmt`를 따로 설치해도 이 버전은 바뀌지 않는다.

### 개요

`vp fmt`는 Oxc의 포매터인 Oxfmt 위에 만들어졌다. Oxfmt는 Prettier와 완전히 호환되며 Prettier를 바로 대체하는 빠른 포매터로 설계됐다.

### 사용법

```bash
vp fmt
vp fmt --check
vp fmt . --write
```

### 설정

포맷 설정은 루트 `vite.config.ts`의 `fmt` 블록에 직접 넣는다. Vite+에서는 `.oxfmtrc.json` 사용을 권장하지 않는다.

- `vp fmt`는 작업 디렉터리에서 설정을 찾으므로 자체 `fmt` 블록이 없는 패키지는 루트 설정을 사용함
- 상대 경로 파일 인자는 원래 의미를 유지함
- 파일·패키지별 옵션은 패키지 설정에 `fmt` 블록을 추가하지 말고 `fmt.overrides`로 지정함
- `vp check`는 루트 `fmt` 블록이 있으면 패키지 디렉터리에서도 그것을 사용하며, 패키지 설정이 이를 대체할 수 없음
- `vp fmt -c <path>` 또는 `vp fmt --config <path>`로 다른 설정 선택 가능함
- 명시하지 않으면 Oxfmt가 `fmt` 블록이 있는 가장 가까운 `vite.config.*`를 찾음(확장자 `.js`, `.mjs`, `.ts`, `.cjs`, `.mts`, `.cts`)
- 중첩 설정은 개별 파일 단위로 설정을 덮어쓰지 않음

에디터에서는 파일별로 설정이 덮어써지지 않도록 중첩 포매터 설정을 끈다.

```json
// .vscode/settings.json
{
  "oxc.fmt.disableNestedConfig": true
}
```

업스트림 포매터 동작과 설정 레퍼런스는 [Oxfmt 문서](https://oxc.rs/docs/guide/usage/formatter.html)를 참고한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  fmt: {
    singleQuote: true,
  },
});
```

## 테스트 (Test)

> 원문: https://viteplus.dev/guide/test

`vp test`는 [Vitest](https://vitest.dev)로 테스트를 실행한다.

- Vite+는 Vitest `5.1.2`에 의존하며, 이 버전은 Node `^22.18.0 || ^24.11.0 || >=26.0.0`을 요구함
- 기존 프로젝트는 의존성을 올리기 전에 "Upgrade to Vitest 5" 가이드를 따라야 함
- `vp test`는 Vitest를 `vite-plus`의 의존성에서 먼저 찾고, 없으면 프로젝트에서 찾음

### 개요

`vp test`는 Vitest 기반이므로 Vite 설정과 플러그인을 재사용하는 Vite 네이티브 테스트 러너를 그대로 쓸 수 있다. Jest 스타일 expect, 스냅샷, 커버리지를 지원하고 최신 ESM, TypeScript, JSX 프로젝트도 처리한다.

Vitest API는 `vite-plus/test`에서 제공하므로 `vite-plus` 하나만 설치하면 되고 `vitest`를 직접 설치할 필요가 없다.

```ts
// src/example.test.ts
import { describe, expect, it, vi } from 'vite-plus/test';
```

- 브라우저 모드 서브패스(`vite-plus/test/browser*`)는 마이그레이션 가이드의 Vitest 항목을 참고함
- `vp test`는 항상 내장 Vitest 명령을 실행함. `package.json`에 `test` 스크립트가 있고 그것을 실행하려면 `vp run test`를 써야 함

### 사용법

```bash
vp test
vp test watch
vp test run --coverage
```

단독 Vitest와 달리 `vp test`는 기본으로 watch 모드에 머무르지 않는다. 일반 실행은 `vp test`, watch 모드는 `vp test watch`를 쓴다.

### 설정

테스트 설정은 `vite.config.ts`의 `test` 블록에 직접 넣는다. Vite+에서는 `vitest.config.ts` 사용을 권장하지 않는다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  test: {
    include: ['src/**/*.test.ts'],
  },
});
```

전체 설정 레퍼런스는 [Vitest 설정 문서](https://vitest.dev/config/)를 참고한다.

## 개발 서버 (Dev)

> 원문: https://viteplus.dev/guide/dev

### 개요

`vp dev`는 Vite 개발 서버를 시작한다. 표준 Vite 개발 서버를 Vite+를 통해 실행하므로 평소의 Vite 개발 경험을 유지하면서 툴체인의 나머지와 같은 CLI 진입점을 쓸 수 있다. 개발 서버 사용과 설정은 [Vite 가이드](https://vite.dev/guide/)를 참고한다.

- `vp dev`는 항상 내장 Vite 개발 서버를 실행함
- `package.json`의 `dev` 스크립트를 실행하려면 `vp run dev`를 써야 함

### 사용법

```bash
vp dev
```

### 설정

`vite.config.ts`에 표준 Vite 설정을 쓴다. 전체 레퍼런스는 [Vite 설정 문서](https://vite.dev/config/)를 참고한다. 주요 용도는 다음과 같다.

- 플러그인
- 별칭(`resolve.alias`)
- `server` 옵션
- 환경 모드

## 빌드 (Build)

> 원문: https://viteplus.dev/guide/build

### 개요

`vp build`는 Vite 애플리케이션을 프로덕션용으로 빌드한다. 표준 Vite 프로덕션 빌드를 Vite+를 통해 실행하므로 빌드 파이프라인과 설정 모델이 Vite와 같다. Vite+는 빌드에 Vite 8과 [Rolldown](https://rolldown.rs/)을 사용한다.

- `vp build`는 항상 내장 Vite 프로덕션 빌드를 실행함
- `package.json`의 `build` 스크립트를 실행하려면 `vp run build`를 써야 함

### 사용법

```bash
vp build
vp build --watch
vp build --sourcemap
```

### 설정

`vite.config.ts`에 표준 Vite 설정을 쓴다. 주요 용도는 다음과 같다.

- 플러그인
- 별칭
- `build` 옵션
- `preview` 옵션
- 환경 모드

### 프리뷰

`vp build` 후 `vp preview`로 프로덕션 빌드를 로컬에서 서빙한다.

```bash
vp build
vp preview
```

## 패키징 (Pack)

> 원문: https://viteplus.dev/guide/pack

### 개요

`vp pack`은 [tsdown](https://tsdown.dev/guide/)으로 라이브러리와 단독 실행 파일을 프로덕션용으로 빌드한다. 배포할 패키지와 바이너리 산출물에 쓰고, 웹 애플리케이션은 `vp build`로 빌드한다. 선언 파일 생성, 여러 출력 포맷, 소스맵, 압축(minification) 등 라이브러리 빌드에 필요한 기능을 바로 제공한다.

### 사용법

```bash
vp pack
vp pack src/index.ts --dts
vp pack --watch
```

### 설정

패키징 설정은 `vite.config.ts`의 `pack` 블록에 직접 넣는다. Vite+에서는 `tsdown.config.ts` 사용을 권장하지 않는다. 사용법과 옵션은 tsdown 가이드와 [tsdown 설정 파일 문서](https://tsdown.dev/options/config-file)를 참고한다. 주요 용도는 다음과 같다.

- 선언 파일(`dts`)
- 출력 포맷
- watch 모드
- 단독 실행 파일

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    dts: true,
    format: ['esm', 'cjs'],
    sourcemap: true,
  },
});
```

### 플러그인

[tsdown 플러그인](https://tsdown.dev/advanced/plugins#how-to-use-plugins)은 `vite.config.ts`의 `pack.plugins`에 추가한다. `vp dev`, `vp build`가 쓰는 최상위 `plugins` 배열도 함께 쓰려면 `vp pack --from-vite`로 실행한다.

```ts
// vite.config.ts
import SomePlugin from 'some-plugin';
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    plugins: [SomePlugin()],
  },
});
```

플러그인 생성을 미루려면 `pack.plugins`에 `lazyPlugins`를 쓴다. 예를 들어 `plugins: lazyPlugins(() => [SomePlugin()])`는 tsdown이 pack 플러그인을 로드할 때 플러그인을 만든다. `--from-vite` 여부와 관계없이 동작한다.

위 예제처럼 배열로 쓰면 어떤 명령이든 `vite.config.ts`를 로드할 때마다 `SomePlugin()`이 실행된다. 플러그인이 설정 단계에서 파일 스캔 같은 무거운 작업을 한다면, 게터로 감싸 `pack.plugins`를 읽을 때까지 그 작업을 미룰 수도 있다. 그러면 `vp lint` 같은 명령은 플러그인을 만들지 않고 설정을 로드한다.

```ts
// vite.config.ts
import SomePlugin from 'some-plugin';
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    get plugins() {
      return [SomePlugin()];
    },
  },
});
```

- 정적 import 자체는 설정과 함께 여전히 로드됨
- `pack.plugins`를 읽을 때마다 `SomePlugin()`이 다시 호출됨
- `mergeConfig`로 두 `pack` 블록을 합치면 병합 과정에서 설정이 일찍 실행될 수 있음

### 선언 파일

`dts`를 켜면 tsdown이 선언 파일 생성기를 고른다. 프로젝트의 `typescript`를 쓰거나, tsconfig에서 `isolatedDeclarations`를 켰다면 Oxc를 쓴다.

- `typescript`가 설치돼 있지 않으면 `vp pack`은 Vite+가 타입 인식 린트용으로 함께 제공하는 `tsrs` 컴파일러로 선언 파일을 생성함(실험적 지원)
- tsrs는 컴파일러 옵션을 tsconfig 파일에서만 읽으므로 `dts.compilerOptions`, `dts.tsconfigRaw`에는 `typescript`가 필요함
- `typescript`가 설치된 프로젝트에서도 tsrs를 쓰려면 생성기를 지정함. 이때 Vite+에 포함된 `tsrs`를 쓰고 같은 실험적 안내를 출력함
- 다른 `tsrs` 설치본을 쓰려면 `dts.tsrs.moduleUrl`을 지정함. 이 경우 선언 플러그인의 실험적 경고는 그대로 남음

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    dts: { generator: 'tsrs' },
  },
});
```

### 단독 실행 파일

`vp pack`은 tsdown의 실험적 [`exe` 옵션](https://tsdown.dev/options/exe#executable)으로 단독 실행 파일도 만들 수 있다. CLI나 Node 기반 도구를 네이티브 실행 파일로 배포해, Node.js를 따로 설치하지 않아도 실행되게 할 때 쓴다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    entry: ['src/cli.ts'],
    exe: true,
  },
});
```

- 실행 파일 지원이 Vite+에 번들돼 있어 `@tsdown/exe`를 따로 설치할 필요 없음
- Node의 [Single Executable Applications](https://nodejs.org/api/single-executable-applications.html)를 사용하며 Node.js 25.7.0 이상이 필요함
- `vp pack --exe`가 지원하지 않는 버전이라고 보고하면 `vp env use 26`으로 활성 런타임을 바꿀 수 있음
- 사용자 지정 파일 이름, 내장 에셋, 크로스 플랫폼 타깃은 tsdown 실행 파일 문서를 참고함

### CSS 번들링

`vp pack`은 엔트리 포인트의 CSS를 변환하고 번들링할 수 있다(CSS Modules와 [Lightning CSS](https://lightningcss.dev/) 최적화 포함). 이 지원은 Vite+에 번들돼 있어 `@tsdown/css`나 `lightningcss`를 따로 설치하지 않아도 바로 동작한다.

### 에셋 import

`vp pack`은 `?raw`, `?url` 같은 Vite의 에셋 import 쿼리를 처리하지 않으므로 `./icon.svg?raw` 같은 import는 빌드에 실패한다. CSS `?inline` import는 번들된 CSS 지원으로 동작한다.

파일을 문자열로 import하려면 [`unplugin-raw`](https://github.com/unplugin/unplugin-raw)를 `pack.plugins`에 추가한다.

```ts
// vite.config.ts
import Raw from 'unplugin-raw/rolldown';
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    plugins: [Raw()],
  },
});
```

## 실행 (Run)

> 원문: https://viteplus.dev/guide/run

`vp run`은 `package.json` 스크립트와 `vite.config.ts`에 정의한 태스크를 실행한다. `pnpm run`처럼 동작하면서 캐싱, 의존 순서, 워크스페이스 인식 실행이 내장돼 있다. 태스크 러너는 전역 CLI와 프로젝트 로컬 CLI 양쪽에서 쓸 수 있다.

- `vpr`은 `vp run`의 단독 축약 명령이며, 아래 예시는 모두 `vp run`과 `vpr` 양쪽에서 동작함
- Vite Task는 단순 명령과 `&&` 체인을 셸에 넘기지 않고 직접 파싱하므로 모든 플랫폼에서 똑같이 동작함
- 파이프나 리다이렉트 같은 그 밖의 셸 문법은 플랫폼마다 다르게 동작할 수 있음

### 개요

기존 `package.json` 스크립트와 함께 `vp run`을 쓴다.

```json
{
  "scripts": {
    "build": "node compile-legacy-app.js",
    "test": "jest"
  }
}
```

`vp run build`는 해당 build 스크립트를 실행한다.

```text
$ node compile-legacy-app.js

building legacy app for production...

✓ built in 69s
```

태스크 이름 없이 `vp run`을 실행하면 대화형 태스크 러너가 뜬다.

```text
Select a task (↑/↓, Enter to run, type to search):

  › build: node compile-legacy-app.js
    test: jest
```

셸 자동완성을 켜 두면 `vp run ` 또는 `vpr ` 뒤에서 Tab으로 프로젝트의 태스크 이름을 완성할 수 있다.

### 내장 명령과 스크립트

`vp dev`는 내장 명령이고 `vp run dev`는 사용자의 `dev` 스크립트다. 내장 명령은 덮어쓸 수 없으므로 `dev` 스크립트를 추가해도 `vp dev`의 동작은 바뀌지 않는다.

| 명령 | 실행하는 것 |
| --- | --- |
| `vp dev` | 내장 Vite 개발 서버 |
| `vp run dev` / `vpr dev` | `package.json`의 `dev` 스크립트 또는 `vite.config.ts`의 `dev` 태스크 |
| `vp test` | 내장 Vitest 명령 |
| `vp run test` / `vpr test` | `package.json`의 `test` 스크립트 또는 `vite.config.ts`의 `test` 태스크 |

- `build`, `preview`, `lint`, `fmt`, `check`, `pack`도 같은 방식으로 동작함
- 예: `"dev": "astro dev"` 스크립트가 있으면 `vp run dev`는 Astro를 시작하고, `vp dev`는 스크립트를 무시하고 Vite를 시작함

### 인자 전달

러너 옵션은 태스크 이름 앞에, 태스크 인자는 뒤에 둔다.

```bash
vp run --dry-run build    # 실행하지 않고 build 미리 보기
vp run test --runInBand   # 위 Jest 스크립트에 --runInBand 전달
```

`vp create`와 달리 `vp run`은 태스크 이름 뒤에 `--` 구분자가 필요 없다. `vp run test -- --runInBand`라고 쓰면 스크립트는 `--`와 `--runInBand`를 모두 받는다.

### 캐싱

`package.json` 스크립트는 기본으로 캐시되지 않으며 `--cache`로 캐싱을 켠다.

```bash
vp run --cache build
```

```text
$ node compile-legacy-app.js
✓ built in 69s
```

아무것도 바뀌지 않았다면 다음 실행에서 캐시된 출력을 재생한다.

```text
$ node compile-legacy-app.js ◉ cache hit, replaying
✓ built in 69s

---
vp run: cache hit, 69s saved.
```

입력이 바뀌면 태스크를 다시 실행한다.

```text
$ node compile-legacy-app.js ○ cache miss: 'legacy/index.js' modified, executing
```

### 태스크 정의

Vite Task는 각 태스크가 캐싱에 필요로 하는 것을 자동으로 추적한다. `vite.config.ts`에 태스크를 직접 정의하면 캐싱을 기본으로 켜거나, 캐시 동작에 영향을 주는 파일과 환경 변수를 제어할 수 있다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    tasks: {
      build: {
        command: 'vp build',
        dependsOn: ['lint'],
        cache: {
          env: ['NODE_ENV'],
        },
      },
      deploy: {
        command: 'deploy-script --prod',
        cache: false,
        dependsOn: ['build', 'test'],
      },
    },
  },
});
```

- 기존 `package.json` 스크립트를 그대로 실행하려면 `vp run <script>`를 씀
- 태스크 단위 캐싱, 의존성, 환경 변수·입력 제어가 필요하면 명시적 `command`를 가진 태스크를 정의함
- 태스크 이름은 `vite.config.ts`나 `package.json` 중 한쪽에서만 올 수 있으며 양쪽에 동시에 둘 수 없음
- `vite.config.ts` 태스크는 기본으로 캐시되고 `package.json` 스크립트는 캐시되지 않음
- `run` 블록의 전체 레퍼런스는 Run Config 문서에 있음

### 태스크 의존성

`dependsOn`으로 태스크를 올바른 순서로 실행한다. 위 설정에서 `vp run deploy`를 실행하면 `build`와 `test`가 먼저 실행된다. 문자열 태스크 이름은 현재 패키지나 다른 패키지의 태스크를 가리킨다.

```ts
dependsOn: [
  'build', // 같은 패키지
  '@my/core#build', // 다른 패키지
];
```

현재 패키지의 의존성에 있는 같은 이름의 태스크를 모두 가리키려면 객체 형태를 쓴다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    tasks: {
      test: {
        command: 'vp test',
        dependsOn: [{ task: 'build', from: 'dependencies' }],
      },
    },
  },
});
```

이 예에서 `vp run test`는 현재 패키지의 `dependencies`를 확인해, `build`를 정의한 직접 워크스페이스 의존성마다 그 `build` 태스크를 `test` 전에 실행한다. 의존성 필드가 둘 이상 필요하면 배열을 쓴다.

```ts
dependsOn: [{ task: 'build', from: ['dependencies', 'devDependencies'] }];
```

### 워크스페이스에서 실행

패키지 선택 플래그가 없으면 `vp run`은 현재 작업 디렉터리의 패키지에서 태스크를 실행한다.

```bash
cd packages/app
vp run build
```

어디서든 패키지를 명시적으로 지정할 수도 있다.

```bash
vp run @my/app#build
```

워크스페이스 패키지 순서는 태스크 러너 전용 그래프가 아니라, 각 패키지의 `package.json`에 선언된 일반적인 모노레포 의존성 그래프를 따른다. Vite+가 말하는 패키지 의존성은 워크스페이스 패키지 사이의 일반 `dependencies` 관계다.

#### 재귀 (`-r`)

모든 워크스페이스 패키지에서 의존 순서대로 태스크를 실행한다. 순서는 `package.json` 의존성으로 참조된 워크스페이스 패키지에서 정해진다.

```bash
vp run -r build
```

#### 전이 (`-t`)

한 패키지와 그 패키지의 모든 의존성에서 태스크를 실행한다. `@my/app`이 `@my/utils`에, `@my/utils`가 `@my/core`에 의존한다면 셋을 순서대로 실행한다.

```bash
vp run -t @my/app#build
```

#### 필터 (`--filter`)

이름, 디렉터리, glob 패턴으로 패키지를 고른다. 문법은 pnpm의 `--filter`와 같다.

```bash
# 이름으로
vp run --filter @my/app build

# glob으로
vp run --filter "@my/*" build

# 디렉터리로
vp run --filter ./packages/app build

# 의존성 포함
vp run --filter "@my/app..." build

# 의존하는 쪽(dependents) 포함
vp run --filter "...@my/core" build

# 패키지 제외
vp run --filter "@my/*" --filter "!@my/utils" build
```

- 여러 `--filter`는 합집합으로 결합됨
- 제외 필터는 모든 포함 필터를 적용한 뒤에 적용됨
- 일치하는 패키지가 없으면 경고를 출력하고 성공으로 종료함
- `--fail-if-no-match`를 주면 어떤 필터든 일치하는 패키지가 없을 때 실행을 중단함

#### 워크스페이스 루트 (`-w`)

워크스페이스 루트 패키지에서 태스크를 명시적으로 실행한다.

```bash
vp run -w build
```

### 복합 명령

`&&`로 연결된 명령은 다른 셸 문법을 함께 쓰지 않는 한 독립된 하위 태스크로 나뉜다. 캐싱이 켜져 있으면 하위 태스크마다 따로 캐시되며, `vite.config.ts` 태스크와 `package.json` 스크립트 모두에 적용된다.

```json
{
  "scripts": {
    "check": "vp lint && vp build"
  }
}
```

`vp run --cache check`를 실행한 결과:

```text
$ vp lint
Found 0 warnings and 0 errors.

$ vp build
✓ built in 28ms

---
vp run: 0/2 cache hit (0%), 2/2 successful.
```

하위 태스크마다 캐시 항목이 따로 있으므로, 예를 들어 `index.html`처럼 빌드만 쓰는 파일이 바뀌면 다음 `vp run --cache check`에서는 빌드만 다시 실행된다.

```text
$ vp lint ◉ cache hit, replaying
$ vp build ○ cache miss: 'index.html' modified, executing
✓ built in 30ms

---
vp run: 1/2 cache hit (50%), 2/2 successful, 120ms saved.
```

#### 환경 변수 접두사

`FOO=bar command` 같은 환경 변수 접두사는 `cross-env` 같은 도구 없이 모든 플랫폼에서 동작한다.

```json
{
  "scripts": {
    "build": "NODE_ENV=production node build.js"
  }
}
```

- 접두사는 바로 뒤의 명령에만 적용됨. `FOO=1 a && b`에서 `FOO`는 `a`에만 설정되고 `b`에는 설정되지 않음
- 명령이 다른 셸 문법도 쓰면 접두사가 일부 플랫폼에서 동작하지 않을 수 있음

#### 중첩 `vp run`

명령에 `vp run`이 들어 있으면 Vite Task는 중첩 프로세스를 띄우지 않고 별도 태스크로 펼쳐 넣는다. 하위 태스크마다 독립적으로 캐시되고 출력도 중첩되지 않는다.

```json
{
  "scripts": {
    "ci": "vp run lint && vp run test && vp run build"
  }
}
```

`vp run ci`는 `lint → test → build` 세 태스크로 펼쳐진다. 중첩 스크립트 안의 플래그도 동작해서, 스크립트 안의 `vp run -r build`는 모든 패키지의 개별 build 태스크로 펼쳐진다.

모노레포에서는 루트에 다음과 같은 재귀 스크립트를 두는 경우가 흔하다.

```json
{
  "scripts": {
    "build": "vp run -r build"
  }
}
```

루트의 `build` → `vp run -r build` → 루트의 `build` 포함 → ... 형태의 자기 참조 재귀가 생길 수 있지만, Vite Task가 이를 감지해 자기 참조를 자동으로 잘라내므로 다른 패키지는 정상적으로 빌드된다.

### 실행 요약

`-v`로 자세한 실행 요약을 출력한다.

```bash
vp run -r -v build
```

```text
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    Vite+ Task Runner • Execution Summary
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Statistics:   3 tasks • 3 cache hits • 0 cache misses
Performance:  100% cache hit rate, 468ms saved in total

Task Details:
────────────────────────────────────────────────
  [1] @my/core#build: ~/packages/core$ vp build ✓
      → Cache hit - output replayed - 200ms saved
  ·······················································
  [2] @my/utils#build: ~/packages/utils$ vp build ✓
      → Cache hit - output replayed - 150ms saved
  ·······················································
  [3] @my/app#build: ~/packages/app$ vp build ✓
      → Cache hit - output replayed - 118ms saved
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

- 캐시 미스가 나면 요약에 미스를 일으킨 모든 변경을 나열함
- `-vv`(또는 `--verbose --verbose`)는 각 캐시 실행의 바뀌지 않은 입력을 `Unchanged:` 아래에, 캐시 히트가 복원하는 파일을 `Outputs:` 아래에 추가로 나열함
- 미스를 예상했는데 히트가 났다면 `-vv`로 편집한 파일이 애초에 입력인지 확인 가능함

`--last-details`는 태스크를 다시 실행하지 않고 마지막 실행의 요약을 보여 준다.

```bash
vp run --last-details
```

### 드라이 런과 JSON 출력

`--dry-run`은 아무것도 실행하지 않고 무엇을 할지 보여 준다. 각 명령과 캐시 상태, 요약을 출력하며, 실제 실행처럼 캐시를 확인하지만 아무것도 쓰지 않는다.

```bash
vp run --dry-run -r build
```

`--json`은 스크립트와 에이전트를 위해 텍스트 대신 JSON을 출력한다.

- `vp run --json`(태스크나 다른 플래그 없음): 워크스페이스의 모든 패키지와 태스크를 각 태스크의 `dependsOn`이 해석된 상태로 출력하고 아무것도 실행하지 않음(task graph 스키마)
- `vp run --dry-run --json build`: 실행 계획을 출력함. 실행할 각 태스크, 각 태스크가 기다리는 태스크, 각 단계의 명령, 각 단계의 캐시 히트 여부를 담음(run plan 스키마)
- 태스크를 지정할 때 `--json`은 `--dry-run`과 함께만 동작함

`-v`, `-vv`로 더 자세히 볼 수 있다.

- `--dry-run` 단독은 각 미스의 첫 번째 변경만 보여 주고, `-v`를 붙이면 요약에 모든 변경을 나열함
- `-vv`와 `--dry-run --json`을 함께 쓰면 각 단계의 `baseline.fingerprint`와 `baseline.outputs`(캐시 실행이 기록한 입력과 히트 시 복원할 출력)가 추가됨

이 플래그들은 태스크 이름 앞에 둔다. 태스크 이름 뒤의 것은 모두 태스크로 전달된다.

### DevTools에서 태스크 살펴보기

[Vite DevTools](https://devtools.vite.dev/vite-task/)는 태스크 그래프, 각 태스크의 실행 계획, 캐시 미스 이유를 보여 준다. `vp run --dry-run --json`으로 계획을 만들기 때문에 Vite 개발 서버가 필요 없다.

```bash
vp add -D @vitejs/devtools @vitejs/devtools-vite-task
vp exec vite-devtools
```

```text
⬢ Vite DevTools started at http://localhost:9999
```

- URL을 열고 dock에서 Vite Task를 선택함
- `@vitejs/devtools-oxc`를 추가하면 같은 DevTools에서 `vp lint`, `vp fmt` 결과도 살펴볼 수 있음
- 패키지는 프로젝트 의존성으로 설치해야 함. DevTools는 프로젝트 `node_modules`에서 통합을 로드하고 프로젝트 로컬 `vp`를 실행하므로 `vp dlx`로는 `@vitejs/devtools-vite-task`를 찾지 못함
- 모든 `@vitejs/devtools*` 패키지는 같은 버전을 써야 함

### 동시성

기본으로 최대 4개 태스크가 동시에 실행된다. `--concurrency-limit`으로 바꾼다.

```bash
# 최대 8개 동시 실행
vp run -r --concurrency-limit 8 build

# 한 번에 하나씩 실행
vp run -r --concurrency-limit 1 build
```

`VP_RUN_CONCURRENCY_LIMIT` 환경 변수로도 지정할 수 있으며, `--concurrency-limit` 플래그가 환경 변수보다 우선한다.

#### 병렬 모드

`--parallel`은 태스크 의존성을 무시하고 동시성 제한 없이 모든 태스크를 한꺼번에 실행한다. 태스크가 서로 독립적이고 처리량을 최대로 끌어올리고 싶을 때 유용하다.

```bash
vp run -r --parallel dev
```

`--concurrency-limit`과 함께 쓰면 의존 순서 없이 실행하되 동시 태스크 수는 제한할 수 있다.

```bash
vp run -r --parallel --concurrency-limit 4 dev
```

### 추가 인자

태스크 이름 뒤의 인자는 태스크 명령으로 그대로 전달된다.

```bash
vp run test --reporter verbose
```

## 태스크 캐싱 (Task Caching)

> 원문: https://viteplus.dev/guide/cache

Vite Task는 `vp run`으로 실행한 태스크의 의존성을 자동으로 추적하고 캐시한다.

### 개요

태스크가 성공하면(종료 코드 0) 터미널 출력(stdout/stderr)과 쓰인 모든 파일(출력 파일)을 저장한다. 다음 실행에서 Vite Task는 다음을 확인한다.

1. 인자: 태스크에 전달한 추가 인자가 바뀌었는가
2. 환경 변수: 핑거프린트에 포함된 환경 변수가 바뀌었는가
3. 입력: 명령이 읽는 입력 파일이 바뀌었는가

모두 일치하면 캐시된 터미널 출력을 재생하고 저장된 출력 파일을 복원한 뒤 명령을 건너뛴다. 캐시 미스가 나면 이유를 정확히 알려 준다.

```text
$ vp lint ○ cache miss: 'src/utils.ts' modified, executing
$ vp build ○ cache miss: env 'VITE_GREETING' changed, executing
$ vp test ○ cache miss: args changed, executing
```

### 캐싱은 언제 켜지는가

`vp run`이 실행하는 명령은 `vite.config.ts`에 정의한 태스크이거나 `package.json`에 정의한 스크립트다. 태스크 이름과 스크립트 이름은 겹칠 수 없으며, 기본으로 태스크는 캐시되고 스크립트는 캐시되지 않는다. 캐싱 제어는 세 종류이며 다음 순서로 적용된다.

1. 태스크별 `cache: false`: 태스크가 캐싱을 끔. 다른 어떤 캐시 제어 플래그로도 덮어쓸 수 없음
2. CLI 플래그: `--no-cache`는 그 실행의 모든 태스크와 스크립트 캐싱을 끔. `--cache`는 태스크와 스크립트 모두 캐싱을 켜며, 그 실행에 한해 `run.cache: true`를 설정한 것과 같음
3. 워크스페이스 설정: 루트 `vite.config.ts`의 `run.cache` 옵션이 범주별 기본값을 정함

| 설정 | 기본값 | 효과 |
| --- | --- | --- |
| `cache.tasks` | `true` | `vite.config.ts`에 정의한 태스크 캐시 |
| `cache.scripts` | `false` | `package.json` 스크립트 캐시 |

### 자동 데이터 추적

Vite Task는 자동 데이터 추적으로 각 태스크가 캐싱에 필요로 하는 것을 파악하므로 직접 설정할 필요가 없다. 두 단계가 있다.

- 파일 시스템 추적: 캐시가 켜진 모든 태스크에 대해 파일 읽기, 없는 파일 탐색, 디렉터리 나열, 쓰인 출력 파일을 기록함
- 협력 추적: 캐시 보고를 지원하는 도구가 파일 시스템 추적으로는 알 수 없는 메타데이터를 보고함. `vp build`와 `vp test`가 지원함

수동 추적 규칙이 필요하면 `cache.input`이나 `cache.output`을 쓴다. `input`은 무엇이 캐시를 무효화하는지, `output`은 캐시 히트 때 어떤 파일을 복원하는지 정한다.

```ts
// vite.config.ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      input: [{ auto: true }, '!dist/**'],
      output: ['dist/**'],
    },
  },
}
```

### 환경 변수

캐싱이 켜지면 태스크와 `package.json` 스크립트는 깨끗한 환경에서 실행된다. `PATH`, `HOME`, `CI` 같은 일부 공통 변수만 전달되며, 그 밖의 환경 변수는 태스크에 보이지도 않고 캐시 핑거프린트에도 포함되지 않는다. `--no-cache` 등으로 캐싱이 꺼진 태스크와 스크립트는 전체 환경을 받는다.

환경 변수를 캐시 키에 넣으려면 `cache.env`에 추가한다. 그러면 값이 바뀔 때 캐시가 무효화된다.

```ts
// vite.config.ts
tasks: {
  build: {
    command: 'webpack --mode production',
    cache: {
      env: ['NODE_ENV'],
    },
  },
}
```

- 캐시 동작에 영향을 주지 않고 변수만 전달하려면 `cache.untrackedEnv`를 씀. 태스크 안에서는 필요하지만 캐싱에는 영향이 없어야 하는 `CI`, `GITHUB_ACTIONS` 같은 변수에 유용함
- `package.json` 스크립트는 `cache.env`, `cache.untrackedEnv`를 설정할 수 없음
- `vp build`처럼 협력 추적을 쓰는 도구는 보고한 변수를 여전히 추적하므로, 캐시된 `vp build` 스크립트는 태스크로 옮길 필요가 없음
- 캐시된 스크립트의 명령이 다른 변수를 직접 상속해야 하면 명령을 `package.json`에서 명시적 `command`를 가진 태스크로 옮겨야 함
- 와일드카드 패턴과 자동 전달 변수 전체 목록은 Run Config의 `cache.env` 항목에 있음

### 캐시 공유

Vite Task의 캐시는 내용 기반이다. 두 태스크가 같은 입력으로 같은 명령을 실행하면 캐시 항목을 공유한다. 여러 태스크가 공통 단계를 단독 태스크나 복합 명령의 일부로 포함하면 이런 공유가 자연스럽게 일어난다.

```json
{
  "scripts": {
    "check": "vp lint && vp build",
    "release": "vp lint && vp run deploy"
  }
}
```

```ts
// vite.config.ts
tasks: {
  deploy: {
    command: 'deploy-script',
    cache: false,
  },
}
```

`--cache`나 `run.cache.scripts: true` 등으로 캐싱을 켠 상태에서 `check`를 먼저 실행하면, `release`의 `vp lint` 단계는 같은 파일에 같은 명령을 실행하므로 즉시 캐시 히트가 된다. `deploy` 태스크는 `cache: false`이므로 매번 실행된다.

### CI 실행 간 캐싱

Vite+는 CI 실행 사이에 `vp run` 태스크 결과를 재사용하는 실험적 옵션 두 가지를 제공한다.

| | GitHub Actions Cache | 원격 캐싱 |
| --- | --- | --- |
| 전송 방식 | 잡마다 `node_modules/.vite/task-cache` 폴더 전체를 한 번 저장·복원 | 개별 태스크 항목을 필요할 때 가져오고 업로드 |
| 인프라 | GitHub Actions 내장(`actions/cache`) | 셀프 호스팅 Cloudflare Worker(Workers + D1 + R2) 또는 커스텀 HTTP 서버 |
| CI 제공자 | GitHub Actions만 | 모든 CI 제공자(GitHub Actions는 설정 없는 OIDC, 그 밖에는 커스텀 헤더) |
| 증가와 범위 | 디렉터리가 계속 커짐. GitHub의 저장소당 10GB 제한과 브랜치 규칙 적용 | 항목별 보존, 키당 여러 항목 이력, PR·브랜치 간 공유 접근 |

- GitHub Actions Cache는 외부 서비스를 원하지 않는 GitHub Actions 워크플로에 맞음
- 원격 캐싱은 큰 캐시, 태스크 일부만 실행하는 잡, 다른 CI 제공자에 맞음
- 원격 캐시 항목을 개발자 머신과 공유하는 기능은 아직 지원되지 않음(작업 중)

### 캐시 명령

캐시된 태스크 결과를 지워야 하면 `vp cache clean`을 쓴다. 태스크 캐시는 프로젝트 루트의 `node_modules/.vite/task-cache`에 저장되며, `vp cache clean`은 이 디렉터리를 삭제한다.

```bash
vp cache clean
```

## 자동 데이터 추적 (Automatic Data Tracking)

> 원문: https://viteplus.dev/guide/automatic-data-tracking

자동 데이터 추적은 Vite Task가 명시적 설정 없이 태스크의 입력을 파악해 출력을 캐시하는 방식이다. 캐시가 켜진 태스크를 실행하면 Vite Task가 실행을 관찰해 어떤 파일을 읽고 썼는지, 태스크가 보고한 메타데이터가 무엇인지 기록한다. 다음 실행에서는 기록한 핑거프린트로 캐시를 재생할지 태스크를 실행할지 결정한다.

태스크에서 캐시 히트나 미스가 나는 이유를 파악하거나, `cache.input`, `cache.output`, `cache.env`, `cache.untrackedEnv`를 추가할지 판단할 때 이 내용을 참고한다.

### 추적 단계

| 단계 | 적용 대상 | 기록 내용 |
| --- | --- | --- |
| 파일 시스템 추적 | 캐시가 켜진 모든 태스크 | 명령이 읽은 파일, 없는 파일 탐색, 디렉터리 나열, 쓰인 출력 파일 |
| 협력 추적 | 캐시 보고 도구(`vp build`, `vp test`) | 도구가 보고한 환경 변수, `node_modules/.vite-temp`처럼 입력이나 출력이 되면 안 되는 도구 관리 경로 |

Vite Task는 어떤 명령이든 파일 시스템 추적으로 시작하고, 캐시 보고 도구는 실행 중에 자기만 아는 정보를 추가할 수 있다.

### 파일 시스템 추적

파일 시스템 추적은 캐시가 켜진 모든 태스크에 적용된다. `cache.input`을 생략하면 명령이 실행 중 읽는 파일을 추적한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    tasks: {
      build: {
        command: 'tsc',
      },
    },
  },
});
```

- 이 태스크에 대해 소스 파일, 설정 파일, 명령이 확인한 없는 파일, 스캔한 디렉터리를 기록함
- 이후 실행에서 추적한 입력 중 하나가 바뀌면 태스크를 다시 실행함
- 출력도 추적함. `cache.output`을 생략하면 성공한 실행 후 명령이 쓴 파일을 보관하고 캐시 히트 때 복원함

#### 변경 없는 파일을 건너뛰는 생성기

일부 생성기는 이미 최신인 파일을 건너뛴다. 캐시를 채우는 실행에서 생성 파일을 건너뛰면 자동 출력 추적이 그 파일을 캐시에서 빠뜨린다. 나중에 그 파일을 지우면 캐시 히트 후에도 없는 상태로 남을 수 있다.

- `cache.output`에 `{ auto: true }`를 유지해 생성기가 쓴 파일을 보관함
- 생성 파일용 glob을 추가해 생성기가 건너뛴 일치 파일도 보관함
- 생성기가 이전 출력을 확인한다면 `cache.input`에서 제외해, 그 파일을 지워도 캐시 키가 유지되게 함

```ts
// vite.config.ts
tasks: {
  codegen: {
    command: 'paraglide-js compile --project ./project.inlang --outdir ./src/paraglide',
    cache: {
      input: [{ auto: true }, '!src/paraglide/**'],
      output: [{ auto: true }, 'src/paraglide/**'],
    },
  },
}
```

#### 재생성 가능한 입력

어떤 도구는 자신이 쓰는 파일을 읽기도 한다.

- tsdown은 [`exports`](https://tsdown.dev/options/package-exports)를 켜면 `package.json`을 읽고 생성한 `exports` 필드를 다시 써 넣음
- 많은 빌드 도구가 새 빌드를 쓰기 전에 이전 빌드를 지우려고 `dist`를 나열함
- 자체 캐시가 있는 도구는 캐시를 읽고 다시 씀. `tsc --incremental`의 `tsconfig.tsbuildinfo`가 예임

Vite Task는 이런 파일과 폴더를 재생성 가능(rebuildable)하다고 부른다. 태스크가 직접 만들어 내므로 실행 전에 존재할 필요가 없다는 뜻이다. 태스크가 재생성할 수 있는 것은 다음과 같다.

- 태스크가 쓰는 파일(`dist/index.mjs`, tsdown이 갱신하는 `package.json` 등)
- 안의 모든 것을 태스크가 쓴 폴더(`dist` 등)

이 방식은 입력이 같으면 태스크가 출력을 계속 바꾸지 않는다고 가정한다. 예를 들어 실행마다 파일에 데이터를 덧붙이는 스크립트는 이 가정에 어긋나지만 Vite Task는 이를 감지하지 못한다. 스크립트가 남긴 상태로 파일을 캐시하므로, 다음 실행은 캐시 히트가 되어 아무것도 덧붙이지 않고 파일을 복원한다.

태스크가 끝나면 Vite Task는 태스크가 남긴 상태의 입력으로 핑거프린트를 만든다. 다음 실행에서는 다음과 같이 판단한다.

- 재생성 가능한 입력이 없을 수 있음(새로 클론했거나 삭제한 경우). 이때도 캐시는 히트하고 태스크 출력과 함께 복원됨
- 존재하는 재생성 가능한 파일은 태스크가 남긴 것과 같아야 함. 다른 무언가가 바꿨다면 캐시 미스
- 소스 파일처럼 재생성 가능하지 않은 입력은 여전히 엄격하게 확인하며, 삭제하거나 편집하면 캐시 미스

#### 예: 소스를 다시 쓰는 태스크

```ts
// vite.config.ts
tasks: {
  build: {
    // `--exports`는 tsdown이 생성한 `exports` 필드를 package.json에 쓰게 함
    command: 'tsdown --exports',
  },
}
```

```text
my-lib/
├── src/
│   └── index.ts             # 입력: tsdown이 읽음
└── package.json             # 재생성 가능: tsdown이 읽고 "exports"를 써 넣음
```

다음 실행에서 Vite Task는 `package.json`을 tsdown이 쓴 파일과 비교하므로, tsdown이 추가한 `exports` 필드로는 캐시 미스가 나지 않는다.

```bash
$ vp run build               # 첫 실행: tsdown이 package.json에 "exports" 추가
$ vp run build               # 캐시 히트
```

`package.json`을 직접 편집하면 tsdown이 바뀐 내용으로 다시 실행돼야 하므로 캐시 미스가 난다.

```bash
$ vp pm pkg set version=1.1.0
$ vp run build               # cache miss: 'package.json' modified
```

#### 예: 삭제를 위해 출력 폴더를 나열하는 태스크

```ts
// vite.config.ts
tasks: {
  build: {
    // `--clean`은 tsdown이 새 빌드를 쓰기 전에 `dist`의 이전 빌드를 지우게 함
    command: 'tsdown --clean',
  },
}
```

```text
my-lib/
├── src/
│   └── index.ts             # 입력
├── package.json             # 입력
└── dist/                    # 재생성 가능: 태스크가 안의 모든 것을 씀
    └── index.mjs            # 재생성 가능: 태스크가 씀
```

`dist`를 나열하면 `dist`가 입력이 되지만, 태스크가 안의 모든 것을 썼으므로 폴더 전체가 재생성 가능하다.

```bash
$ vp run build               # 첫 실행: tsdown이 dist/ 작성
$ rm -rf dist                # 새로 클론한 상황
$ vp run build               # 캐시 히트: dist/ 복원
```

태스크가 이전 빌드를 지우려고 `dist`를 나열한 뒤 새로 쓰더라도, `dist`를 입력에서 빼려고 `cache.input`에 `'!dist/**'`를 넣을 필요는 없다.

#### 예: 자체 캐시를 읽고 쓰는 태스크

```ts
// vite.config.ts
tasks: {
  typecheck: {
    command: 'tsc --incremental --noEmit',
  },
}
```

```text
my-app/
├── src/
│   └── main.ts              # 입력: tsc가 읽음
├── tsconfig.json            # 입력: tsc가 읽음
└── tsconfig.tsbuildinfo     # 재생성 가능: tsc가 캐시를 읽고 다시 씀
```

Vite Task는 `tsconfig.tsbuildinfo`를 tsc가 쓴 파일과 비교하므로 tsc의 갱신으로는 캐시 미스가 나지 않는다. 파일이 없으면 캐시 히트가 파일을 복원한다.

```bash
$ vp run typecheck           # 첫 실행: tsc가 tsconfig.tsbuildinfo 작성
$ vp run typecheck           # 캐시 히트
$ rm tsconfig.tsbuildinfo    # 새로 클론한 상황
$ vp run typecheck           # 캐시 히트: tsconfig.tsbuildinfo 복원
```

#### 파일을 제자리에서 고치는 태스크는 캐시하지 않기

소스 파일을 다시 쓰는 태스크는 그 파일을 재생성 가능하게 만든다. 캐시된 `vp fmt`가 `src/utils`의 모든 파일을 다시 쓰면 폴더 전체가 재생성 가능해진다.

```text
src/
└── utils/                   # 재생성 가능: vp fmt가 안의 모든 것을 다시 씀
    ├── a.ts                 # 재생성 가능: vp fmt가 다시 씀
    └── b.ts                 # 재생성 가능: vp fmt가 다시 씀
```

그러면 `src/utils`를 지워도 캐시 히트가 폴더를 다시 써 넣는다. 캐시하는 린트와 포맷 태스크에서는 자동 수정을 끈다.

```ts
// vite.config.ts
tasks: {
  lint: 'vp lint', // `vp lint --fix` 대신
  format: 'vp fmt --check', // `vp fmt` 대신
}
```

### 한계

Vite Task는 환경 변수 읽기를 추적할 수 없고, 추적한 경로가 안정적인 입력인지, 생성된 출력인지, 입력·출력이 되면 안 되는 도구 관리 캐시 경로인지 항상 구분하지는 못한다.

- 파일 시스템 추적이 캐시에 영향을 주면 안 되는 파일을 포함하거나, 영향을 줘야 할 파일을 빠뜨리거나, 잘못된 출력을 복원하면 입력·출력 오버라이드를 씀
- 명령에 필요한 환경 변수의 값이 캐시에 영향을 줘야 하면 `cache.env`, 영향을 주면 안 되면 `cache.untrackedEnv`를 씀
- 이 한계는 `vp build`에는 해당하지 않음. Vite가 `VITE_*`, `NODE_ENV`, 입력·출력이 되면 안 되는 Vite 관리 캐시 경로를 협력 추적 메타데이터로 자동 보고하므로 표준 `vp build` 태스크에는 수동 `input`, `output`, `env`가 필요 없음

### 입력과 출력 오버라이드

`cache.input`은 캐시를 무효화하는 대상을, `cache.output`은 캐시 히트 때 복원할 파일을 정한다. 둘은 같은 문법을 쓰며 따로 설정할 수 있다.

- 옵션을 생략하면 자동 추적을 유지함
- `{ auto: true }`를 넣으면 자동 추적을 유지하면서 glob 규칙을 추가함
- 문자열 glob은 경로를 포함함
- `!` glob은 경로를 제외함
- `[]`는 자동 추적을 빈 목록으로 대체함

```ts
// vite.config.ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      // 자동 입력 추적은 유지하되 `dist`를 입력에서 제외
      input: [{ auto: true }, '!dist/**'],

      // 자동 출력 추적을 끄고 캐시 히트 때 `dist/**`만 복원
      output: ['dist/**'],
    },
  },
}
```

명시적 `input` glob은 명령의 입력 전체를 알 때만 쓴다. 다음 린트 태스크는 입력만 오버라이드하므로 출력 추적은 자동으로 유지된다.

```ts
// vite.config.ts
tasks: {
  lint: {
    command: 'vp lint',
    cache: {
      // 자동 입력 추적을 끄고 이 파일들만 핑거프린트에 포함
      input: ['src/**', 'vite.config.ts'],
    },
  },
}
```

어떤 파일도 핑거프린트에 영향을 주면 안 될 때는 `input: []`를 쓴다. 드물게 유용한데, 예를 들어 같은 URL이 항상 같은 파일을 주는 다운로드 태스크가 그렇다. 입력 파일은 핑거프린트에 넣지 않지만 URL이 바뀌면 여전히 캐시가 무효화된다.

```ts
// vite.config.ts
tasks: {
  downloadSchema: {
    command: 'curl -O https://example.com/schema.json',
    cache: {
      input: [],
    },
  },
}
```

캐시 히트 때 아무 파일도 복원하지 않으려면 `output: []`를 쓴다.

### 협력 추적

파일 시스템 추적은 접근을 기록할 뿐, 도구가 왜 그 경로를 썼는지는 알지 못한다. 반면 `vp build`는 Vite Task가 파일 접근만으로 추론할 수 없는 Vite 빌드 정보를 알고 있다. 캐시가 켜진 상태로 `vp build`가 실행되면 Vite가 그 메타데이터를 Vite Task에 보고하고, Vite Task는 이를 파일 시스템 추적과 합쳐 더 정확한 캐시 핑거프린트를 만든다.

표준 Vite 빌드라면 Vite가 런타임에 자동 보고하므로 다음 항목을 직접 넣을 필요가 없다.

- `env: ['VITE_*']` 또는 `env: ['NODE_ENV']`
- `node_modules/.vite-temp` 같은 임시 경로에 대한 입력·출력 제외

`dist` 같은 빌드 출력은 자동 파일 쓰기 추적으로 수집되고 캐시 히트 때 복원된다. 태스크는 `vp build`로만 정의하면 된다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    tasks: {
      frontendBuild: 'vp build',
    },
  },
});
```

- `vpr frontendBuild` 또는 `vp run frontendBuild`로 실행함
- 수동 설정이 보고된 메타데이터를 덮어씀. Vite가 보고할 수 없는 동작이 있으면 `cache.input`, `cache.output`, `cache.env`, `cache.untrackedEnv`를 추가함
- 협력 추적은 `vp build`와 `vp test`가 지원함
- `vp test`는 Vitest의 디스크 캐시 경로(`node_modules/.vitest-cache`와 Vite 캐시 디렉터리 아래 결과 캐시)를 보고해 태스크를 무효화하지도, 복원되지도 않게 함
- 앞으로 더 많은 1st-party 도구로 확장할 예정임
- 서드파티 도구는 `@voidzero-dev/vite-task-client`로 캐시 메타데이터를 보고할 수 있음

### 수동 설정이 필요한 경우

명령이나 도구가 알 수 없는 동작이 프로젝트에 있을 때 설정을 추가한다. 이 옵션들은 태스크의 `cache` 객체 아래에 둔다.

| 경우 | 예 |
| --- | --- |
| 출력 디렉터리를 입력에서 제외 | `input: [{ auto: true }, '!dist/**']` |
| 임시 생성 파일을 입력·출력 추적에서 제외 | `input: [{ auto: true }, '!.tmp/config.mjs']`, `output: [{ auto: true }, '!.tmp/config.mjs']` |
| 태스크의 자동 파일 추적 피하기 | `input: ['src/**']`, `output: ['dist/**']` |
| 태스크가 건너뛸 수 있는 생성 파일 복원 | `output: [{ auto: true }, 'src/paraglide/**']` |
| 환경 변수를 추적하고 전달 | `env: ['NODE_ENV']` |
| 핑거프린트 없이 환경 변수만 전달 | `untrackedEnv: ['GITHUB_ACTIONS']` |

## 원격 캐싱 (Remote Caching)

> 원문: https://viteplus.dev/guide/remote-caching

> 참고: 원격 캐싱은 실험적 기능이며 현재 CI 실행 간 태스크 출력 공유를 목적으로 한다(개발자 머신과의 공유는 작업 중). 옵션, CLI 플래그, 환경 변수, HTTP API가 바뀔 수 있다.

로컬 캐시는 같은 작업을 두 번 하지 않게 해 주지만 한 머신(`node_modules/.vite/task-cache`)에만 존재한다. 그래서 새 CI 잡은 태스크 입력이 모두 같아도 같은 린트, 빌드, 테스트를 반복한다. 원격 캐싱은 태스크 출력과 로그를 CI 실행 사이에 공유해, 이전 CI 잡에서 이미 실행한 작업을 반복하지 않고 재생한다.

### 동작 방식

- 로컬 캐시 미스가 나면 `vp run`이 태스크 핑거프린트, OS, CPU 아키텍처로 원격 서버를 확인함. 일치하면 저장된 출력 파일과 터미널 로그를 로컬 캐시로 내려받아 재생함(`◉ remote cache hit, replaying`)
- 신뢰할 수 있는 CI 잡(`main` 푸시 등)은 `read-write` 모드로 실행해 캐시 미스 때 새 항목을 업로드함
- 풀 리퀘스트는 기본으로 `read` 모드라 신뢰할 수 없는 브랜치도 공유 캐시에 쓰지 않고 캐시 결과를 재사용할 수 있음
- 원격 캐시 오류는 치명적이지 않음. 서버에 닿지 않거나 요청을 거부하면 로컬에서 태스크를 실행하고 상세 내용을 `vp run --last-details`에 기록함

공유하기 전에 확인할 점:

- 로컬 캐싱부터 검증함. 원격 캐싱은 로컬 캐싱과 같은 핑거프린트를 쓰므로, 원격 캐싱을 켜기 전에 각 태스크가 바로 이어지는 두 번째 실행에서 로컬 히트를 내는지 확인해야 함
- 태스크가 출력하고 쓰는 것을 살핌. 터미널 로그가 출력 파일과 함께 캐시되고 기본 Cloudflare 배포는 공개 캐시 읽기를 허용함. `read-write`는 신뢰할 수 있는 브랜치로 제한하고, 민감한 태스크는 `cache: { remote: false }`로 제외함

### 빠른 시작

Cloudflare 레퍼런스 백엔드를 배포하기 전에 필요한 것:

- 이미 만들어 둔 공개 GitHub.com 저장소. 설정 과정이 기본 브랜치를 읽어 GitHub Actions OIDC 업로드를 인가하며, 캐시 읽기가 공개이므로 레퍼런스 백엔드는 비공개 저장소를 지원하지 않음
- R2가 활성화되고 `workers.dev` 서브도메인이 설정된 Cloudflare 계정
- 계정 범위의 Cloudflare API 토큰. Workers(Admin 또는 레거시 Workers Scripts: Edit), D1: Edit, Workers R2 Storage: Edit 권한 필요. CLI 배포 시 `pnpm operator`가 `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN`을 직접 읽음

#### 1. 원격 캐시 서버 배포

셀프 호스팅 레퍼런스 백엔드인 [`voidzero-dev/vite-plus-remote-cache-cloudflare`](https://github.com/voidzero-dev/vite-plus-remote-cache-cloudflare)를 Cloudflare Workers, D1, R2에 배포한다.

- 원클릭 배포: 셀프 호스팅 가이드의 Deploy to Cloudflare 버튼을 쓰고 `CACHE_REPOSITORY`를 공개 GitHub 저장소(예: `your-org/my-app`)로 설정함
- CLI 배포: 저장소를 클론하고 문서대로 `pnpm operator setup`을 실행함

배포가 끝나면 출력된 네임스페이스 엔드포인트 URL을 끝의 슬래시 없이 복사한다.

```text
https://my-cache.<your-subdomain>.workers.dev/projects/my-app
```

서비스를 커스텀 도메인 뒤에 두거나, 원격 캐시 HTTP API 프로토콜(`POST /fetch`, `GET /blob/{blob_id}`, `POST /store`)을 구현해 자체 서버를 운영할 수도 있다.

#### 2. 엔드포인트 설정

워크스페이스 루트 `vite.config.ts`에 `run.cache.remote.url`을 추가한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    cache: {
      remote: {
        url: 'https://cache.example.com/projects/my-app',
      },
    },
    tasks: {
      lint: 'vp lint',
      build: 'vp build',
      test: 'vp test run',
    },
  },
});
```

`url`을 설정하면 `vp run`은 기본으로 `read` 모드가 된다. 로컬 실행을 완전히 오프라인으로 두고 싶다면 `vite.config.ts`에서 `url`을 빼고 CI에서 `VP_REMOTE_CACHE_URL`을 설정한다.

#### 3. 신뢰할 수 있는 CI에서 업로드 켜기

GitHub Actions에서 `id-token: write`를 부여하고, 신뢰할 수 있는 빌드(`main` 푸시 등)에 `VP_REMOTE_CACHE: read-write`를 설정한다. 풀 리퀘스트는 `read` 모드로 남는다. 아래 `<setup-vp-version>`은 `setup-vp` 릴리스 페이지의 정확한 버전(또는 커밋 SHA)으로 바꾼다.

```yaml
# .github/workflows/ci.yml
name: CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      # 업로드를 위한 GitHub Actions OIDC 자동 인증 활성화
      id-token: write
    env:
      VP_REMOTE_CACHE: ${{ github.event_name == 'push' && github.ref == 'refs/heads/main' && 'read-write' || 'read' }}
    steps:
      - uses: actions/checkout@v4

      - uses: voidzero-dev/setup-vp@<setup-vp-version>
        with:
          node-version: '24'
          cache: true

      - run: vp run lint
      - run: vp run build
      - run: vp run test
```

- 정적 업로드 시크릿이 필요 없음. `vp run`이 엔드포인트 URL과 audience가 일치하는 단기 GitHub OIDC 토큰을 자동으로 발급함
- 풀 리퀘스트 실행에 `id-token: write`를 아예 주고 싶지 않다면 `push`와 `pull_request`를 별도 잡이나 워크플로로 나눔

#### 4. 확인

```bash
# 명령 실행이나 업로드 없이 태스크와 캐시 상태 미리 보기
vp run --dry-run build

# 실행 중 히트/미스 상세 보기
vp run -v build

# 마지막 실행 요약과 치명적이지 않은 원격 캐시 경고 확인
vp run --last-details
```

### 모드와 오버라이드

원격 캐시 엔드포인트가 설정되면 `vp run`은 기본으로 `read` 모드이고, 엔드포인트가 없으면 `off`다. CLI나 환경 변수로 모드와 설정을 바꿀 수 있다.

- `--remote-cache <mode>`(태스크 이름 앞): 한 번의 실행에 대해 `VP_REMOTE_CACHE`를 덮어씀(예: `vp run --remote-cache off build`)
- `VP_REMOTE_CACHE`: 모드를 `off`, `read`, `read-write` 중 하나로 설정함
- `VP_REMOTE_CACHE_URL`: `run.cache.remote.url`을 설정하거나 덮어씀
- `VP_REMOTE_CACHE_HEADER_<NAME>`: 추가 HTTP 헤더를 보냄(`_`는 `-`로 변환). `run.cache.remote.headers`의 같은 항목을 덮어씀

| 모드 | 동작 | 일반적인 용도 |
| --- | --- | --- |
| `off` | 원격 캐시 읽기·쓰기 끔(로컬은 유지) | 엔드포인트가 없을 때 기본값, 로컬 개발이나 디버깅 |
| `read` | 원격 히트를 내려받고 업로드는 하지 않음 | 엔드포인트가 있을 때 기본값, 풀 리퀘스트나 신뢰할 수 없는 CI |
| `read-write` | 원격 히트를 내려받고 미스 때 항목 업로드 | 신뢰할 수 있는 CI 빌드(`main` 푸시 등) |

### 인증과 커스텀 헤더

`id-token: write`가 있는 GitHub Actions에서는 업로드가 GitHub OIDC로 자동 인증된다. 접근 프록시(Cloudflare Access 등) 뒤의 서버나 다른 CI 제공자에서의 토큰 인증에는 `VP_REMOTE_CACHE_HEADER_<NAME>` 환경 변수(예: `VP_REMOTE_CACHE_HEADER_CF_ACCESS_CLIENT_ID`, `VP_REMOTE_CACHE_HEADER_AUTHORIZATION`)로 커스텀 헤더를 넘기거나, `run.cache.remote.headers`에서 `process.env`를 읽는다.

```ts
// vite.config.ts
export default defineConfig({
  run: {
    cache: {
      remote: {
        url: 'https://cache.example.com/projects/my-app',
        headers: {
          // 설정되지 않은 환경 변수는 undefined로 평가돼 자동으로 생략됨
          'CF-Access-Client-Id': process.env.CF_ACCESS_CLIENT_ID,
          'CF-Access-Client-Secret': process.env.CF_ACCESS_CLIENT_SECRET,
          Authorization: process.env.REMOTE_CACHE_TOKEN
            ? `Bearer ${process.env.REMOTE_CACHE_TOKEN}`
            : undefined,
        },
      },
    },
  },
});
```

- `vite.config.ts`에 시크릿을 하드코딩하면 안 됨
- 커스텀 헤더는 읽기와 업로드를 포함한 모든 원격 캐시 요청에 전송됨
- 자동 GitHub OIDC는 업로드(`read-write` 모드)에만 추가됨
- `headers`나 `VP_REMOTE_CACHE_HEADER_AUTHORIZATION`으로 직접 `Authorization` 헤더를 설정하면 모든 요청에 전송되고 자동 GitHub OIDC는 꺼짐

### 특정 태스크 제외

태스크를 로컬에서는 캐시하되 원격 캐시에서 읽거나 쓰지 않게 하려면 `cache.remote: false`를 설정한다.

```ts
// vite.config.ts
export default defineConfig({
  run: {
    tasks: {
      'local-setup': {
        command: 'node scripts/local-setup.mjs',
        cache: {
          remote: false,
        },
      },
    },
  },
});
```

## GitHub Actions 캐시 (GitHub Actions Cache)

> 원문: https://viteplus.dev/guide/github-actions-cache

> 참고: GitHub Actions 실행 간 Vite Task 캐시 재사용은 실험적 기능이다. CI에서 의존하기 전에 프로젝트에서 테스트하고 측정해야 한다.

이 방식은 `actions/cache`로 `node_modules/.vite/task-cache` 디렉터리 전체를 잡마다 한 번 스냅숏하므로 외부 서버가 필요 없다. 아카이브가 커지거나, 잡이 캐시된 태스크 일부만 필요하거나, GitHub Actions 밖에서 실행한다면 개별 태스크 항목을 HTTP로 주고받는 원격 캐싱을 쓴다.

Vite Task는 워크스페이스 루트의 `node_modules/.vite/task-cache`에 태스크 결과를 저장한다. 이 디렉터리를 이후 GitHub Actions 실행에서 복원하면 이전 태스크 결과를 재사용할 수 있다. GitHub Actions 캐시와 Vite Task는 복원과 재생 여부를 각자 결정한다.

1. `actions/cache`가 워크플로의 키를 기준으로 캐시 디렉터리를 복원하고 저장함
2. Vite Task가 복원된 캐시 디렉터리를 쓰고, 핑거프린트가 여전히 일치하는 태스크만 재생함

### 시작하기 전에

다음 조건을 모두 만족할 때 이 워크플로를 쓴다.

- 명령을 `vp run`으로 실행함
- 바로 이어지는 두 번째 실행에서 태스크가 캐시 히트를 냄
- CI에서 태스크의 입력·출력이 안정적으로 추적됨
- 워크플로가 `node_modules/.vite/task-cache`를 복원하기 전에 의존성을 설치함

바로 이어지는 두 번째 실행이 미스라면 GitHub Actions 캐시를 추가하기 전에 태스크의 추적 설정부터 고친다.

### 캐싱 전에 측정하기

다음 경우에는 실행 간 캐시 복원이 필요 없을 수 있다.

- 태스크가 이미 충분히 빠름. 복원·저장 단계에 오버헤드가 있어 짧은 태스크는 이 워크플로 없이 더 빨리 끝날 수 있음
- 캐시 전송이 태스크 재실행보다 오래 걸림. 같은 워크플로 실행 안에서 같은 태스크를 여러 번 돌리면 Vite Task가 여전히 시간을 아껴 주지만, 실행 간에는 전송 시간도 비용임

복원·저장 단계가 있을 때와 없을 때의 워크플로 소요 시간을 비교하고, GitHub 캐시 단계 시간과 `vp run` 시간을 모두 확인한다.

### 1. 캐시 가능한 CI 태스크 정의

`vp run`으로 실행한 명령만 Vite Task 캐싱을 쓴다. `vp build` 같은 직접 명령은 태스크 캐시를 쓰지 않는다. CI에서 캐시하려는 명령마다 `vite.config.ts`에 태스크를 정의한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    tasks: {
      build: 'vp build',
      lint: 'vp lint',
    },
  },
});
```

각 태스크를 두 번씩 실행해 로컬에서 히트하는지 확인한다.

```bash
vp run build
vp run build # "cache hit"이 출력돼야 함
vp run lint
vp run lint  # "cache hit"이 출력돼야 함
```

### 2. 설치 후 캐시 복원

패키지 설치가 `node_modules`를 다시 만들거나 바꿀 수 있으므로 `node_modules/.vite/task-cache`는 `setup-vp` 단계 뒤에 복원한다. `<setup-vp-version>`은 `setup-vp` 릴리스 페이지의 정확한 버전이나 커밋 SHA로 바꾸며, Dependabot이나 Renovate 설정은 CI 가이드의 자동 버전 업데이트 항목을 참고한다.

```yaml
# .github/workflows/ci.yml
name: CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  ci:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: voidzero-dev/setup-vp@<setup-vp-version>
        with:
          node-version: '24'
          cache: true

      - name: Restore Vite Task cache
        id: vite-task-cache
        uses: actions/cache/restore@v6
        with:
          path: node_modules/.vite/task-cache
          key: vite-task-${{ runner.os }}-${{ runner.arch }}-${{ github.run_id }}-${{ github.run_attempt }}
          restore-keys: |
            vite-task-${{ runner.os }}-${{ runner.arch }}-

      - run: vp run lint
      - run: vp run build

      - name: Save Vite Task cache
        if: success()
        uses: actions/cache/save@v6
        with:
          path: node_modules/.vite/task-cache
          key: ${{ steps.vite-task-cache.outputs.cache-primary-key }}
```

- 기본 키에 `github.run_id`와 `github.run_attempt`를 넣어 성공한 실행마다 새 불변 캐시 항목을 저장함
- 복원 접두사로 같은 OS와 아키텍처의 최신 캐시를 복원함
- 소스 파일, 락파일 같은 태스크 입력은 GitHub Actions 키에서 뺌. Vite Task가 핑거프린트로 처리하며, 이것들이 Actions 키를 바꾸면 Vite Task가 히트를 판단하기도 전에 GitHub이 유용한 복원을 건너뛸 수 있음
- 모노레포는 워크스페이스 루트에서 태스크 캐시를 복원하고, 로컬과 같은 `vp run` 명령(예: `vp run -t @my/app#build`)을 실행함. 요청한 패키지와 그 의존 패키지의 결과를 재사용할 수 있음

### 3. 로그에서 확인

- 첫 실행에서는 복원 단계가 캐시를 찾지 못했다고 하고, 저장 단계가 캐시를 만듦
- 포크에서 온 풀 리퀘스트는 GitHub이 캐시 토큰에 읽기 전용 권한을 줄 수 있어 복원만 될 수 있음. 이때 저장 단계는 경고를 내고 캐시 항목을 쓰지 않은 채 성공으로 끝남

이후 실행에서는 두 계층의 로그를 모두 확인한다.

```text
Cache restored from key: vite-task-Linux-X64-...
$ vp build ◉ cache hit, replaying
vp run: cache hit, 1.10s saved.
```

GitHub이 캐시를 복원했는데 Vite Task가 캐시 미스를 출력한다면, 캐시 디렉터리는 복원됐지만 태스크 핑거프린트가 바뀐 것이다. 이때는 Actions 캐시 키를 바꾸기 전에 태스크 핑거프린트부터 고친다.

### 캐시 키 고르기

실행마다 바뀌는 기본 키와 복원 접두사를 함께 쓴다.

```yaml
key: vite-task-${{ runner.os }}-${{ runner.arch }}-${{ github.run_id }}-${{ github.run_attempt }}
restore-keys: |
  vite-task-${{ runner.os }}-${{ runner.arch }}-
```

기본 키는 `github.run_id`와 `github.run_attempt`를 포함해 실행마다 고유하고, GitHub은 복원 접두사로 검색해 가장 최근에 일치하는 캐시를 복원한다. 키에 넣을 것은 다음과 같다.

- `runner.os`, `runner.arch`: 출력과 네이티브 도구가 플랫폼에 따라 달라질 수 있음
- `github.run_id`, `github.run_attempt` 같은 실행별 값: GitHub 캐시 항목은 불변임

의존성 파일이 태스크 결과에 영향을 준다면 GitHub Actions 키가 아니라 태스크 핑거프린트에서 추적한다.

### 캐시 축출과 범위 관리

GitHub은 캐시 보존 기간과 저장소 저장 용량 규칙에 따라 캐시를 축출한다. 캐시 범위는 브랜치에 따라 나뉜다. 워크플로 실행은 현재 브랜치와 기본 브랜치의 캐시를 복원할 수 있고 풀 리퀘스트 merge-ref 캐시는 범위가 제한된다.

Vite Task는 태스크 캐시 전체를 지울 수는 있지만 현재 개별 항목을 나이나 크기로 축출하지 않는다. 새 태스크 항목과 출력 아카이브가 쌓이면서 `node_modules/.vite/task-cache`가 계속 커질 수 있으므로 GitHub Actions 캐시 계층에서 크기를 관리한다.

- 캐시하는 `path`를 Vite Task 캐시 디렉터리로 제한함
- 복원 접두사를 같은 OS와 아키텍처처럼 호환되는 러너로 한정함
- 큰 캐시 때문에 축출이 잦으면 오래된 GitHub Actions 캐시 항목을 지우거나, 캐시를 저장하는 워크플로 수를 줄이거나, 저장소 캐시 한도를 조정함

## 바이너리 실행 (Running Binaries)

> 원문: https://viteplus.dev/guide/vpx

`vpx`, `vp exec`, `vp dlx`로 로컬 설치, 내려받은 패키지, 프로젝트 전용 도구 사이를 오가지 않고 패키지 바이너리와 스크립트를 실행한다.

### 개요

`vpx`는 첫 인자에 따라 두 가지 중 하나를 한다.

- `vpx <package>`: `npx`처럼 로컬이나 원격 npm 패키지의 바이너리를 실행함
- `vpx <file>`: `tsx`처럼 TypeScript나 JavaScript 파일을 실행함. `vpx --watch <file>`은 `tsx watch`처럼 사용하는 파일이 바뀌면 다시 실행함

다른 명령은 바이너리 출처를 더 엄격하게 제어한다.

- `vp exec`: 로컬 `node_modules/.bin` 디렉터리의 명령을 실행하고, 없으면 `PATH`로 대체함
- `vp dlx`: 패키지를 의존성에 추가하지 않고 바이너리를 실행함

`vpx -v` 또는 `vpx --version`은 `vp --version`처럼 Vite+ 버전을 출력한다. `package.json` 스크립트 안에서는 프로젝트의 `vite-plus` 패키지 버전을 출력한다.

### 패키지 바이너리 실행

```bash
vpx [options] <pkg[@version]> [args...]
```

`vpx`는 로컬 `node_modules/.bin` 디렉터리, Vite+가 관리하는 전역 패키지, 시스템 `PATH` 순서로 바이너리를 찾는다. 어디에도 없으면 `vp dlx`로 패키지를 내려받아 실행한다. `pkg@version`, `--package/-p`, `--shell-mode`를 쓰면 바로 `vp dlx`로 실행한다.

옵션:

- `-p, --package <name>`: 명령 실행 전에 추가 패키지를 하나 이상 설치함
- `-c, --shell-mode`: 셸 안에서 명령을 실행함
- `-s, --silent`: Vite+ 출력을 숨기고 명령 출력만 보여 줌

```bash
vpx eslint .
vpx create-vue my-app
vpx oxlint@1.85.0 --version
vpx -p cowsay -c 'echo "hi" | cowsay'
```

패키지 매니저와 `vp run`은 `node_modules/.bin`을 `PATH` 맨 앞에 두므로 `package.json` 스크립트는 프로젝트 `vite-plus` 패키지의 `vpx` bin을 실행한다.

- 이 bin은 전역 CLI가 필요 없고 로컬 `node_modules/.bin` 디렉터리만 찾음
- 설치된 바이너리는 전역 `vpx`처럼 직접 실행하고, `pkg@version`, `--package/-p`, `--shell-mode`는 `vp dlx`로 실행함
- 설치되지 않은 바이너리는 오류가 되므로 스크립트가 실수로 패키지를 내려받는 일이 없음

```text
error: vpx: 'eslint' is not installed in node_modules
note: Add it to devDependencies, or run `vp dlx eslint` to download and run it.
```

### 스크립트 실행

```bash
vpx [--tsconfig <path>] [node options] <file> [args...]
```

`vpx`는 `tsx`나 `ts-node` 의존성 없이 TypeScript와 JavaScript 파일을 직접 실행한다. 스크립트는 `vp node`가 고르는 것과 같은 프로젝트 Node.js 버전에서, Vite+에 포함된 [oxc-node](https://github.com/oxc-project/oxc-node) 로더로 실행된다.

```bash
vpx ./scripts/seed.ts --dry-run
vpx scripts/build.mts
vpx --watch ./server.ts
vpx --env-file=.env ./scripts/migrate.ts
vpx --tsconfig tsconfig.scripts.json ./tools/gen.ts
```

#### 파일과 패키지 이름

`vpx`는 인자가 다음 중 하나이면 파일로 실행한다.

- `./`, `../`, `/`로 시작하는(Windows에서는 `.\`, `..\`, `C:\` 같은 드라이브, `\\`도 포함) 경로이면서 `.ts`, `.mts`, `.cts`, `.tsx`, `.js`, `.mjs`, `.cjs`, `.jsx`로 끝나는 것
- 위 확장자를 가진 이름으로 실제 파일이 존재하는 것(예: `scripts/seed.ts`)
- shebang이 `vpx`를 실행하는 파일의 경로

동작 세부:

- 없는 경로나 TypeScript 확장자를 가진 없는 이름은 오류이며, `vpx`는 이때 절대 패키지를 내려받지 않음
- `vpx --inspect seed.ts`처럼 Node.js 옵션이 앞에 있으면 `vpx`는 없는 경로만 보고하고, 없는 이름은 Node.js가 직접 보고함
- `highlight.js`처럼 JavaScript 확장자를 가졌지만 파일이 아닌 이름은 그 이름의 패키지를 실행함

#### 지원 문법

- Node.js 타입 스트리핑이 거부하는 TypeScript 문법: enum, namespace, 매개변수 프로퍼티, JSX
- `"experimentalDecorators": true`일 때의 데코레이터(`emitDecoratorMetadata` 포함). 표준 데코레이터와 `accessor` 필드는 아직 지원하지 않음
- `import`에 대한 tsconfig `paths`, `.ts` 파일을 가리키는 `.js` import, 확장자 없는 import
- ESM과 CommonJS(`.ts` 파일의 `require()` 포함). `.cts`는 CommonJS이므로 `import x = require('...')`, `export =`를 쓰며, 그 안의 `import`/`export` 선언은 `.mts`로 이름을 바꾸라는 오류를 냄
- `node_modules`에 배포된 TypeScript
- tsconfig의 `jsx`, `jsxImportSource`, `jsxFactory`, `jsxFragmentFactory`, `useDefineForClassFields`, `verbatimModuleSyntax`

`vpx`는 타입 검사를 하지 않으므로 타입 검사는 `vp check`로 한다.

#### 옵션

- `--tsconfig <path>`: 모든 파일에 하나의 tsconfig를 적용함
- `--watch`: 사용하는 파일이 바뀌면 파일을 다시 실행함
- 파일 앞의 Node.js 옵션(`--inspect`, `--test`, `--env-file`, `--require`, `--import` 등)은 Node.js로 전달됨. `--require`, `--import`로 로드하는 모듈도 TypeScript일 수 있음
- 파일 뒤의 모든 것(`--` 포함)은 스크립트로 전달됨

#### Shebang 스크립트

스크립트의 인터프리터로 `vpx`를 쓸 수 있다. 파일을 실행 가능하게 만들고 확장자는 유지한다.

```ts
#!/usr/bin/env vpx
// scripts/release.ts
```

#### `package.json` 스크립트에서

`vite-plus` 패키지의 `vpx` bin은 자체적으로 스크립트를 실행하므로 `"seed": "vpx ./scripts/seed.ts"`가 전역 CLI 없이도 `package.json` 스크립트에서 동작한다. 스크립트는 이 bin을 시작한 Node.js에서 실행되며, `vp run`과 패키지 매니저 스크립트 안에서는 프로젝트의 Node.js 버전이 된다.

#### Node.js로 직접 실행

`node`로 TypeScript를 실행하려면 `--import vite-plus/register`를 쓴다. 스크립트 실행 전에 Vite+ TypeScript 로더를 등록한다.

```bash
node --import=vite-plus/register ./scripts/seed.ts
node --import vite-plus/register --test ./test/example.test.ts
NODE_OPTIONS='--import=vite-plus/register' node ./scripts/seed.ts
```

- 먼저 프로젝트에 `vite-plus`를 설치해야 하며, Node.js가 `vite-plus/register`를 프로젝트에서 해석함
- 로더는 `vpx`와 같은 TypeScript 변환, tsconfig 해석, 소스맵을 제공하고 Vite+와 같은 Node.js 버전을 요구함
- 도구가 Node.js를 직접 띄운다면 그 도구의 Node.js 인자나 `NODE_OPTIONS`에 `--import vite-plus/register`를 추가함. 기존 `--import tsx`는 `--import vite-plus/register`로 바꿈

예를 들어 AVA 설정은 다음과 같이 쓸 수 있다.

```json
{
  "ava": {
    "nodeArguments": ["--import=vite-plus/register"]
  }
}
```

- 도구의 기존 TypeScript 파일 패턴과 다른 설정은 그대로 유지함
- JavaScript 런처에서 TypeScript 파일을 동적 import하기 전에 `await import('vite-plus/register')`를 실행할 수도 있음. 런처 안의 정적 TypeScript import는 등록 전에 해석되므로 정적 import에는 `--import`를 써야 함
- `fork()`와 worker는 Node.js 인자를 통해 `--import` 옵션을 상속하고, `NODE_OPTIONS`도 생성된 Node.js 프로세스로 옵션을 전달함. 자식의 인자나 환경을 바꾸면 Node.js의 일반 상속 규칙을 따름
- tsconfig를 고르려면 `VP_SCRIPT_TSCONFIG=tsconfig.scripts.json`을 설정함. 기존 `TSX_TSCONFIG_PATH`도 동작하며 `VP_SCRIPT_TSCONFIG`가 우선함. 지정하지 않으면 일반 tsconfig 탐색을 따름
- 각 worker는 자기 환경에서 설정을 고르므로 부모를 바꾸지 않고도 worker마다 다른 설정을 쓸 수 있음
- 플래그, 테스트 탐색, 네이티브 watch 모드는 Node.js가 담당함
- eval과 stdin은 TypeScript 파일을 import할 수 있지만 입력 텍스트 자체는 변환되지 않음
- `--require`로 로드한 모듈이 `--import`로 로드한 모듈보다 먼저 실행됨. TypeScript 설정 파일을 로드하려면 `--import vite-plus/register` 뒤에 `--import ./setup.ts`를 둠
- `vite-plus/register`를 여러 번 import해도 무해하며, 이미 `vpx` 아래에서 실행 중인 도구에서도 마찬가지임
- 아래 "tsx에서 옮겨 오기"의 컴파일러 차이는 `vite-plus/register`에도 적용됨

#### watch 모드

```bash
vpx --watch [watch options] [node options] <file> [args...]
```

`vpx --watch`는 파일을 실행하고, 사용하는 파일이 바뀌면 `tsx watch`처럼 다시 실행한다. Node.js 자체 watch 모드가 아니라 oxc-node의 watcher(`oxnode watch`)가 `vpx` 로더로 파일을 실행한다.

```bash
vpx --watch ./src/server.ts --port 3000
vpx --watch --include "./config/*.json" --exclude "src/**/*.test.ts" ./src/server.ts
vpx --watch --inspect --clear-screen=false ./src/index.ts
```

감시 대상:

- 스크립트가 import하거나 require하는 모든 파일(Node.js 24 이상에서는 worker thread 안의 것도 포함)
- `vpx`가 읽은 tsconfig 파일과 그것이 `extends`하는 파일
- 실패한 import가 찾던 파일(그 파일이 생기면 스크립트를 다시 실행함)
- `--env-file` 파일
- `node_modules`는 `--include`로 지정하지 않으면 감시하지 않음

Return을 누르면 즉시 다시 실행하고, Ctrl+C는 스크립트와 watcher를 멈추며 한 번 더 누르면 강제 종료한다. `vpx --watch --help`가 나열하는 옵션은 다음과 같다.

- `--include <glob>`: 일치하는 파일도 감시함. `--exclude <glob>`: 일치하는 파일은 절대 감시하지 않음
- `--clear-screen=false`(또는 `--no-clear-screen`): 이전 실행의 출력을 유지함. 화면은 터미널에서만 지워짐
- `--kill-signal <signal>`: 다시 실행하기 전에 스크립트를 멈추는 시그널(기본 `SIGTERM`). `--kill-timeout <ms>`: 그 시간이 지나면 강제 종료(기본 5000)
- `--rerun-on-enter=false`(또는 `--no-rerun-on-enter`): stdin을 스크립트에 맡김
- `--poll[=<ms>]`: 파일 시스템 이벤트 대신 폴링함. Docker, WSL, 네트워크 드라이브용
- `--tsconfig <path>`: `vpx <file>`과 같이 모든 파일에 하나의 tsconfig를 적용함

호환성:

- `tsx watch`의 `--ignore`, `--no-cache`, `CHOKIDAR_USEPOLLING` 변수도 동작함(`vpx`에는 변환 캐시가 없어서 `--no-cache`는 아무 일도 하지 않음)
- Node.js watch 모드 옵션 `--watch-preserve-output`, `--watch-kill-signal`도 동작하므로 `tsx watch`나 `node --watch`용 스크립트를 옮겨 올 수 있음
- Node.js watch 모드를 시작하는 `--watch-path`는 `--include`를 안내하는 오류가 됨. `--test`, `--eval` 등 파일을 실행하지 않는 옵션도 마찬가지임
- 그 밖의 Node.js 옵션은 파일 앞에 둠

#### tsconfig

`vpx`는 tsconfig에서 컴파일러 옵션을 읽지만 타입 검사는 하지 않는다.

- 각 파일은 `tsc`처럼 `files`, `include`, `exclude`, 프로젝트 `references`로 자신을 포함하는, 위쪽에서 가장 가까운 `tsconfig.json`을 쓰며 `extends`도 따라감
- `node_modules` 안의 파일과 어떤 tsconfig에도 포함되지 않는 파일은 tsconfig 없이 아래 기본값을 씀
- 그런 파일도 tsx처럼 위쪽에서 가장 가까운 `tsconfig.json`으로 `paths` 별칭을 해석함. 루트 tsconfig의 `include`가 `["src"]`여도 `scripts/`의 스크립트가 `src/`와 같은 별칭을 import할 수 있음
- 설정은 작업 디렉터리가 아니라 파일 위치에 따라 정해지므로 어디서 실행해도 같은 방식으로 컴파일됨
- `--tsconfig <path>`는 대신 모든 파일(그 설정이 포함하지 않는 파일까지)에 하나의 설정을 적용함
- `--tsconfig`가 없으면 `TSX_TSCONFIG_PATH`, `TS_NODE_PROJECT`, `OXC_TSCONFIG_PATH` 순서로 설정을 고를 수 있음
- 지정한 파일이 없거나 tsconfig 파싱에 실패하면 경고를 출력하고 그 설정 없이 실행함

tsconfig가 적용되지 않는 파일은 `compilerOptions`가 비어 있는 것처럼 실행된다.

| 옵션 | tsconfig가 없을 때 |
| --- | --- |
| `module` | 모듈 포맷은 `package.json`의 `"type"`을 따름(`"module"`이면 ESM, 아니면 CommonJS). `.mts`는 항상 ESM, `.cts`는 항상 CommonJS. tsconfig `module`이 `node16`, `node18`, `nodenext`, `es2015` 이상이면 `.ts`, `.tsx`는 `"type"`과 관계없이 ESM으로 실행됨(`node*` 값에 대해 `tsc`와 tsx는 `"type"`을 따름) |
| `paths`, `baseUrl` | 없음. Node.js처럼 해석하되 `.js`→`.ts`/`.tsx`, `.mjs`→`.mts`, `.cjs`→`.cts`, 확장자 없는 import를 추가로 처리함 |
| `useDefineForClassFields` | `true`. 클래스 필드가 `[[Define]]` 의미로 네이티브 실행됨(`target`이 `ES2022` 이상일 때와 같음). 더 낮은 `target`은 `tsc`처럼 `[[Set]]` 의미로 바뀜 |
| `experimentalDecorators` | `false`. 데코레이터는 이 옵션을 요구하는 오류를 냄 |
| `emitDecoratorMetadata` | `false` |
| `jsx`, `jsxImportSource` | `react/jsx-runtime`을 import하는 자동 런타임 |
| `verbatimModuleSyntax` | `false`. 런타임에 바인딩이 쓰이지 않는 import는 부수 효과와 함께 제거됨 |
| `rewriteRelativeImportExtensions` | `false`. `./file.ts` import는 어느 쪽이든 동작함 |

tsconfig 내용과 관계없이 타입은 제거되고 enum, namespace, 매개변수 프로퍼티는 컴파일된다. `strict`, `lib` 같은 타입 검사 옵션은 효과가 없고, `target`은 클래스 필드 기본값만 바꾼다.

#### JSX

`.jsx`, `.tsx` 파일은 JSX 런타임 호출로 컴파일되며 기본은 React 런타임이다. 사용하는 런타임(`react` 또는 `jsxImportSource`가 지정한 패키지)은 직접 설치해야 하며 Vite+는 런타임을 포함하지 않는다. tsconfig 옵션이 런타임을 고른다.

| tsconfig `jsx` | 출력 |
| --- | --- |
| 미설정 또는 `"react-jsx"` | 자동 런타임: `<jsxImportSource>/jsx-runtime`의 `jsx()`, `jsxs()`. `jsxImportSource` 기본값은 `react` |
| `"react-jsxdev"` | 개발 런타임: `<jsxImportSource>/jsx-dev-runtime`의 `jsxDEV()`, 각 요소의 파일 이름·줄·열 포함 |
| `"react"` | 클래식 런타임: `React.createElement()` 또는 `jsxFactory`, 프래그먼트는 `React.Fragment` 또는 `jsxFragmentFactory` |
| `"preserve"`, `"react-native"` | Node.js가 JSX를 실행할 수 없으므로 자동 런타임 |

- `import { h, Fragment } from 'my-jsx'`처럼 파일이 import한 클래식 팩토리는 JSX에서만 쓰여도 유지됨
- 프래그마 주석은 그 파일에 한해 tsconfig를 덮어씀

```tsx
/** @jsxImportSource my-jsx */
```

```tsx
/** @jsxRuntime classic */
/** @jsx h */
/** @jsxFrag Fragment */
import { h, Fragment } from 'my-jsx';
```

- `@jsx`와 `@jsxImportSource`가 함께 있으면 `@jsxImportSource`가 자동 런타임을 고르고 `@jsx`는 무시됨
- 프래그마는 파일의 모든 주석에서 읽으므로 `// @jsxImportSource is set above` 같은 일반 주석 문장도 런타임을 바꿈
- `.jsx` 파일은 tsconfig가 `"allowJs": true`를 설정할 때만 그 tsconfig의 JSX 옵션을 받음(`tsc`, tsx와 같음). 아니면 위 기본값을 씀
- 컴파일러 플러그인에 의존하는 JSX는 지원하지 않음. `vpx`는 JSX를 런타임의 `jsx()`, `jsxs()`, `jsxDEV()` export나 클래식 팩토리 호출로만 컴파일하므로, 보통 `"jsx": "preserve"`와 함께 Babel이나 번들러 플러그인으로 JSX를 변환하는 설정은 런타임에 실패하거나 플러그인이 추가하던 것을 잃음

#### tsx에서 옮겨 오기

`vp migrate`는 `package.json` 스크립트의 tsx 명령을 `vpx`로 바꾸고, 더 이상 쓰이지 않으면 `tsx` devDependency를 제거한다. tsx로 돌던 스크립트 대부분은 그대로 `vpx`로 실행되지만 다음 차이는 수정이 필요할 수 있다.

- JSX 기본값: tsconfig `jsx` 옵션이 없으면 tsx는 `React`가 스코프에 있어야 하는 `React.createElement()`로 컴파일하지만 `vpx`는 자동 런타임을 씀. 클래식 출력을 유지하려면 `"jsx": "react"`를 설정함. 이 기본값 때문에 tsx는 파일에 `/** @jsxRuntime automatic */`이 있거나 tsconfig가 `"jsx": "react-jsx"`를 설정하지 않으면 단독 `/** @jsxImportSource … */` 주석을 무시하지만, `vpx`는 그 주석만으로 적용함
- `import`나 `export`가 있는 `.cts` 파일: tsx는 CommonJS로 컴파일하고 `vpx`는 오류를 냄. `.mts`로 이름을 바꾸거나 `import x = require()`, `export =`로 작성함
- CommonJS 패키지의 `import`: `"type": "module"`이 없는 패키지에서 tsx는 `import`, `export`, `import.meta`를 쓰는 `.ts`, `.js` 파일을 CommonJS로 컴파일해 `__filename`, `__dirname`, `require`가 계속 동작함. `vpx`는 Node.js처럼 그런 파일을 ES 모듈로 실행하므로 이것들이 정의되지 않고, ES 모듈에서의 default import는 모듈 전체가 아니라 default export를 받음. `import.meta.filename`, `import.meta.dirname`, `createRequire(import.meta.url)`을 씀
- `require()` 해석: tsx는 `require('./a.js')`를 `a.ts`로 매핑하고 `require()`에 tsconfig `paths`를 적용함. `vpx`는 Node.js처럼 해석하므로 `.ts` 확장자를 쓰고 `paths` 별칭은 `import`에서만 씀
- 시그널: tsx는 `SIGINT`, `SIGTERM`을 종료 코드 130, 143으로 바꾸고 먼저 `process.on('exit')` 핸들러를 실행함. `vpx`에서는 Node.js처럼 시그널이 스크립트를 끝내므로 정리 작업은 `process.on('SIGINT')`나 `process.on('SIGTERM')` 핸들러에서 함
- Node.js 버전: `vpx`는 Node.js `^22.18.0 || ^24.11.0 || >=26.0.0`이 필요하지만 tsx는 더 오래된 릴리스에서도 동작함
- watch 모드: `tsx watch`는 tsx watch의 옵션을 받는 `vpx --watch`가 됨. tsconfig 편집 때와 실패한 import가 찾던 파일이 생겼을 때도 다시 실행하는데, 이는 tsx watch가 놓치는 부분임
- eval, REPL, `--check`: `vpx --eval`, REPL, `vpx --check`는 TypeScript를 변환하지 않음
- `node --import tsx`: 도구 설정과 `NODE_OPTIONS`를 포함해 `node --import vite-plus/register`로 바꿈
- 다른 로더: `--import tsx`를 `--import vite-plus/register`로 바꿈. 두 TypeScript 로더를 함께 등록하면 같은 파일을 서로 처리하려고 경쟁함

#### oxnode에서 옮겨 오기

`vp migrate`는 `oxnode <file>`을 `vpx <file>`로, `oxnode watch <file>`을 `vpx --watch <file>`로 바꿀 수 있다. 둘 다 oxc-node의 변환기와 watcher를 쓴다. `@oxc-node/core/register`를 로드하는 Node.js 명령과 리터럴 `NODE_OPTIONS` 할당은 `vite-plus/register`를 쓰도록 바뀐다. 남은 명령이나 import가 필요로 하지 않을 때만 단독 개발 의존성을 제거한다.

#### ts-node에서 옮겨 오기

`vp migrate`는 지원되는 transpile-only ts-node 명령을 `vpx`로 바꿀 수 있고, 지원되는 Node.js preload와 리터럴 `NODE_OPTIONS` 할당은 `vite-plus/register`를 쓰게 된다. 두 대체 수단 모두 타입 검사를 하지 않으므로 타입 검사를 하는 명령은 유지한다. 커스텀 컴파일러 설정이나 남은 로더·API 사용이 있으면 `ts-node`가 설치된 채로 남을 수 있다.

### `vp exec`

프로젝트에 이미 설치됐거나 환경에서 쓸 수 있는 도구를 실행한다.

```bash
vp exec <command> [args...]
```

```bash
vp exec eslint .
vp exec tsc --noEmit
```

### `vp dlx`

패키지를 프로젝트 의존성에 추가하지 않고 일회성으로 실행한다. 옵션과 패키지 매니저 호환성은 아래 dlx 명령 레퍼런스를 참고한다.

```bash
vp dlx <package> [args...]
```

```bash
vp dlx create-vite
vp dlx oxlint@1.85.0 --version
```

## vp dlx

> 원문: https://viteplus.dev/guide/package-management/dlx

패키지를 프로젝트 의존성에 추가하지 않고 내려받아 실행한다.

```bash
vp dlx create-vite my-app
vp dlx --silent create-vite my-app
```

### 옵션

Vite+ 옵션은 패키지나 명령 앞에 둔다. 명령 뒤의 인자는 Vite+ 옵션으로 파싱되지 않고 실행하는 프로그램으로 전달된다. 셸 모드는 셸 문법을 해석하므로 신뢰할 수 있는 명령 문자열에만 쓴다.

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `-p, --package <name>` | 선택한 패키지를 실행할 명령에서 쓸 수 있게 함 | 반복 가능 |
| `-c, --shell-mode` | 셸 환경 안에서 실행함 | |
| `-s, --silent` | Vite+ 출력을 숨기고, 가능하면 네이티브 quiet 출력을 요청함 | |

### 호환성

패키지 매니저별로 다음 명령에 대응한다.

- npm: `npm exec --yes`. npm 6에는 `npm exec`가 없으므로 Vite+가 `npx`를 실행함
- pnpm: `pnpm dlx`
- Yarn Classic: 대체로 `npx --yes`
- Yarn Modern: `yarn dlx`
- Bun: `bun x`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `-p, --package <name>` | Yes | Yes | Yes | Yes | Yes | |
| `-c, --shell-mode` | Yes | 7.21.0 이상 | Yes | No | No | |
| `-s, --silent` | Yes | Yes | Yes | Yes | Yes | Bun은 Vite+ 출력만 숨김 |

- 설치된 프로젝트 바이너리는 `vp exec`나 `vpx`를 씀
- 네이티브 옵션은 npm exec, pnpm dlx, Yarn dlx, Bun x 문서를, Yarn Classic 대체 실행은 npx 문서를 참고함

## 커밋 훅 (Commit Hooks)

> 원문: https://viteplus.dev/guide/commit-hooks

`vp hooks`로 Git 훅 디스패처를 관리하고, `vp config`로 프로젝트 설정(훅과 에이전트 통합)을 하고, `vp staged`로 스테이지된 파일을 검사한다.

### 개요

Vite+는 추가 도구 없이 커밋 훅과 스테이지 파일 검사를 지원한다.

- `vp hooks enable` / `disable` / `status`: 생성된 훅 디스패처 관리
- `vp config`: (꺼져 있지 않으면) 디스패처 설치와 에이전트 통합 갱신
- `vp staged`: 현재 Git에 스테이지된 파일 검사

`vp create`나 `vp migrate`를 쓰면 Vite+가 이 설정을 자동으로 할지 묻는다. `prepare`와 `postinstall` 어느 쪽도 이미 `vp config`를 실행하지 않는다면, 비공개 Yarn 2+ 프로젝트에서는 `postinstall`에 `vp config || true`를, 그 밖에는 `prepare`에 `vp config`를 추가한다.

#### 빠른 시작

```bash
# 디스패처 설치 또는 갱신
vp hooks enable

# 이 클론에서 활성화된 것 확인
vp hooks status

# 이 클론에서 훅 끄기 (의존성 설치 후에도 유지됨)
vp hooks disable

# 다시 켜기
vp hooks enable
```

### `vp hooks`

현재 저장소의 Vite+ Git 훅 디스패처를 관리한다.

```bash
vp hooks enable
vp hooks enable --hooks-dir .custom-hooks
vp hooks disable
vp hooks status
```

| 명령 | 동작 |
| --- | --- |
| `enable` | `<hooks-dir>/_` 아래에 생성된 디스패처를 설치하거나 갱신하고 `core.hooksPath`를 설정함. 이전의 disable 선호를 지움 |
| `disable` | 디스패처를 해체함(`core.hooksPath`가 Vite+를 가리키면 해제, `<hooks-dir>/_` 제거). 끄기 결정을 로컬 git config에 저장해 `vp config`나 라이프사이클 스크립트가 다시 설치하지 않게 함 |
| `status` | 선호 설정, `core.hooksPath`, 디스패처 존재 여부, 프로젝트 소유 훅 스크립트를 보여 줌 |

- 프로젝트 훅은 기본으로 `.vite-hooks`에 둠. `--hooks-dir`로 다른 하위 디렉터리를 쓸 수 있음
- 처음 enable에 성공하면 디렉터리가 로컬 git config에 기억돼 이 클론의 이후 `enable` / `disable` / `status` / `vp config` 호출에 쓰임

`status`가 보고하는 선호 값:

- `not set`: disable 선호가 없고 이 클론에서 enable한 적도 없음
- `enabled`: enable을 실행했거나 디스패처를 현재 소유하고 있음
- `disabled (local)`: `vp hooks disable` 이후

훅이 실제로 활성인지는 `Dispatcher`와 `core.hooksPath` 줄로 확인한다. `disable` / `enable`은 프로젝트 소유 훅 스크립트(예: `.vite-hooks/pre-commit`), `vite.config.ts`의 `staged` 블록, `vp config`를 호출하는 라이프사이클 스크립트를 지우지 않는다.

### `vp config`

`vp config`는 현재 프로젝트에 Vite+를 설정한다. 생성된 Git 훅 디스패처를 설치하고(`vp hooks disable`로 끄지 않은 경우), 에이전트 설정 같은 관련 프로젝트 통합도 처리할 수 있다. 훅 디렉터리는 기본으로 `.vite-hooks`이거나, 이 클론에서 `vp hooks` / `vp config`가 마지막으로 쓴 디렉터리다.

```bash
vp config
vp config --hooks-dir .vite-hooks
vp config --no-hooks
vp config --no-agent
```

- `--no-hooks`: Git 훅 디스패처를 건드리지 않음
- `--no-agent`: 기존 코딩 에이전트 지침 파일 갱신을 건너뜀
- 두 플래그를 함께 주면 두 설정 단계를 모두 건너뜀
- `vp hooks disable` 이후에는 디스패처 재설치를 건너뛰고, 다시 묻는 대신 `vp hooks enable`을 안내함
- `core.hooksPath`가 다른 훅 디렉터리를 가리키면 기존 설정을 지키려고 디스패처 설치를 건너뜀. `vp hooks status`로 현재 설정 확인 가능함

#### Husky에서 옮겨 온 경우

Husky에서 마이그레이션한 뒤에도 기존 클론에는 로컬 `core.hooksPath`가 `.husky`나 `.husky/_`로 남아 있을 수 있다. `vp config`와 `vp hooks enable`은 다음 조건을 모두 만족할 때만 이 오래된 설정을 자동으로 바꾼다.

- 이전 디렉터리가 없거나 비어 있음
- Husky 훅 파일이 남아 있지 않음
- Vite+ 훅 디렉터리에 훅 스크립트가 있음
- 저장소와 상위 패키지 매니페스트가 더 이상 Husky 의존성, 설정, 스크립트를 선언하지 않음

이전 파일이 남아 있으면(마이그레이션 커밋을 pull한 뒤 기존 클론에 남은, 수정하지 않은 Husky 생성 파일 포함) 두 명령 모두 설정을 유지하고 마이그레이션된 Vite+ 훅이 활성화되지 않았다고 보고한다. 유지할 커스텀 검사를 먼저 옮기고 Husky 의존성과 라이프사이클 명령을 제거한 뒤, 이 클론을 명시적으로 전환한다.

```bash
vp hooks enable --replace-husky
# 마이그레이션한 훅이 커스텀 디렉터리를 쓰는 경우:
vp hooks enable --replace-husky --hooks-dir .custom-hooks
```

- 이 옵션은 `core.hooksPath`를 바꾸고 이전 파일은 보존함
- 전환 후에는 이전 디렉터리의 훅이 더 이상 실행되지 않으며, 교체 안내 문구가 이를 설명함
- `--replace-husky`는 현재 클론에 대한 일회성 선택이므로 `prepare` 등 라이프사이클 스크립트에 넣으면 안 됨
- 자동·명시적 교체 모두 전역 및 worktree 범위 훅 설정을 보존하고 안전하지 않은 경로는 거부함
- 로컬 Git 설정이 공유되고 다른 체크아웃이 아직 Husky를 쓸 수 있으므로, 여러 worktree가 등록돼 있으면 교체를 건너뜀
- `VP_GIT_HOOKS=0`, `HUSKY=0` 같은 환경 변수 옵트아웃은 `--replace-husky`를 줘도 유효함

`prepare`나 `postinstall` 같은 라이프사이클 스크립트에서 훅 설치를 막으려면 `VP_GIT_HOOKS=0`을 설정한다.

`.vite-hooks/pre-commit` 같은 프로젝트 소유 훅 스크립트는 저장소에 커밋한다. `.vite-hooks/_` 아래의 생성된 디스패처와 shim은 무시 대상이며 `vp config`나 `vp hooks enable`이 다시 만든다. 두 명령 모두 프로젝트 훅 스크립트나 스테이지 파일 설정을 만들거나 수정하지 않는다.

### `vp staged`

`vp staged`는 `vite.config.ts`의 `staged` 설정으로 스테이지 파일 검사를 실행한다. `lint-staged` 17을 번들하며 다음이 필요하다.

- Node.js `22.x` 라인에서는 `22.22.1` 이상, 또는 `24.11.0` 이상
- Git `2.32.0` 이상

Node.js `20.x`는 스테이지 검사에서 더 이상 지원하지 않는다. 이 요구 사항은 pre-commit 훅이 `vp staged`를 실행할 때도 적용되므로, 명령을 쓰기 전에 프로젝트의 Node.js 런타임과 개발자 머신·CI 러너의 Git을 올려야 한다.

매 커밋 전에 실행하려면 프로젝트 소유 pre-commit 훅에 추가한다.

```bash
vp staged
vp staged --verbose
vp staged --fail-on-changes
```

```sh
# .vite-hooks/pre-commit
vp staged
```

### 설정

스테이지 파일 검사는 `vite.config.ts`의 `staged` 블록에 정의한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  staged: {
    '*': 'vp check --fix',
  },
});
```

- Vite+의 기본 방식이며 대부분의 프로젝트에서 별도 `lint-staged` 설정을 대체함
- `vp create`에서 훅을 선택하면 이 설정과 대응하는 pre-commit 훅을 함께 스캐폴딩함
- `vp migrate`는 기존 훅 정책을 유지하고, 기존 정책이 없을 때만 기본값을 도입함
- `vp staged`가 `vite.config.ts`를 읽으므로 스테이지 검사가 린트, 포맷, 테스트, 빌드, 태스크 러너 설정과 같은 곳에 있음
- 가능하면 설정을 평가하지 않고 리터럴 명령을 읽음. 동적 규칙이 있으면 설정 함수를 실행해 태스크 함수를 `lint-staged`로 넘김
- 두 경우 모두 Vite 플러그인 훅은 건너뜀. 플러그인이 규칙을 제공한다면 export한 `staged` 블록으로 옮겨야 함
- `VP_SKIP_STATIC_CONFIG=1`은 설정 평가를 강제하지만 플러그인 훅을 켜지는 않음

### 특정 환경에서 훅 끄기

설치된 훅은 실행할 때마다 환경을 확인하므로, 아무것도 제거하지 않고 머신이나 프로세스 단위로 끌 수 있다. flat file CMS나 다른 프로세스처럼 개발 외의 곳에서 커밋이 일어날 때 유용하다.

#### 환경 변수

`git commit`을 실행하는 프로세스의 환경에 `VP_GIT_HOOKS=0`을 설정하면 모든 Vite+ 훅이 실행하지 않고 바로 종료한다.

```bash
VP_GIT_HOOKS=0 git commit -m "content update"
```

- 생태계 도구 호환을 위해 `HUSKY=0`도 같은 방식으로 인정함
- 환경에 `VP_GIT_HOOKS=0`을 설정하면 `prepare` 같은 라이프사이클 스크립트가 실행될 때 `vp config` / `vp hooks enable`이 훅을 다시 설치하지도 않음

#### 초기화 스크립트

각 훅은 환경 변수를 확인하기 전에 초기화 스크립트가 있으면 source한다.

1. `$XDG_CONFIG_HOME/vite-plus/hooks-init.sh`(기본 `~/.config/vite-plus/hooks-init.sh`)
2. 대체 경로로 `$XDG_CONFIG_HOME/husky/init.sh`

머신 전체에서 훅을 끄려면 초기화 스크립트를 만들고 그 안에서 변수를 export한다.

```sh
# ~/.config/vite-plus/hooks-init.sh
export VP_GIT_HOOKS=0
```

훅 자체가 이 파일을 읽으므로 데몬이나 웹 서버처럼 커밋하는 프로세스가 셸 환경을 상속하지 않아도 동작한다.

### 커밋 훅 제거

이 클론에서 Vite+ 훅 디스패처 사용을 멈추고 `vp config`가 다시 설치하지 않게 하려면 다음을 실행한다.

```bash
vp hooks disable
# 커스텀 디렉터리를 썼다면:
vp hooks disable --hooks-dir .custom-hooks
```

이 명령은 다음을 수행한다.

1. `core.hooksPath`가 Vite+ 디스패처를 가리키면 해제함
2. 생성된 `<hooks-dir>/_` 디렉터리를 제거함
3. 로컬 disable 선호를 기록해 `vp hooks enable`을 다시 실행할 때까지 라이프사이클 스크립트가 재설치를 건너뛰게 함

다시 켜려면 `vp hooks enable`을 실행한다. 팀원과 공유하는 프로젝트 전체에서 훅을 아예 쓰지 않으려면 `package.json`의 `prepare`나 `postinstall` 스크립트에서 `vp config`도 제거한다.

#### 수동으로 하기

```bash
git config --unset core.hooksPath
rm -rf .vite-hooks/_
# 선택: 이 클론에서 vp config가 재설치하지 않게 함
git config --local vp.hooks.disabled true
# 선택: 기억된 훅 디렉터리 (enable/disable이 설정함)
# git config --local vp.hooks.dir .vite-hooks
```

`.vite-hooks/pre-commit` 같은 프로젝트 소유 스크립트와 `vite.config.ts`의 `staged` 블록은 나중을 위해 남겨 두거나, 더 이상 필요 없으면 따로 제거한다. `vp hooks disable`은 이런 프로젝트 소유 파일을 지우지 않는다.

## 모노레포 (Monorepo)

> 원문: https://viteplus.dev/guide/monorepo

Vite+는 루트에 `vite.config.ts`를 둔 모노레포를 지원한다. `lint`, `fmt` 등의 기본값을 루트에 정의하고, 패키지별 린트·포맷 설정은 `overrides`로 적용한다.

`vite.config.ts`는 일반 JavaScript 코드이므로 설정 전체를 이 파일에 넣거나 일반 JavaScript import로 조합할 수 있다. Vite, Vitest, 프레임워크, 런타임 설정을 위한 별도 `vite.config.ts`를 각 패키지에 둘 수도 있다.

### 루트 설정과 오버라이드

워크스페이스 루트에서 `vp lint`, `vp fmt`, `vp check`를 실행하면 루트의 린트·포맷 설정이 모든 패키지에 적용된다. 이 명령들은 개별 파일에 중첩 설정을 적용하지 않으므로, 파일·패키지별 설정은 루트 `vite.config.ts`의 오버라이드로 정의한다.

- 패키지 디렉터리에서 실행해도 `vp lint`, `vp fmt`는 패키지 설정이 자체 `lint`나 `fmt` 블록을 정의하지 않는 한 루트 설정을 씀
- 패키지 수준 블록은 권장하지 않으며 루트 설정의 오버라이드를 씀
- 파일 인자는 패키지 작업 디렉터리 기준 상대 경로로 유지됨
- `vp check`는 루트 `lint`, `fmt` 블록이 있으면 그것을 쓰며, 패키지 설정이 루트 포맷 설정, 린트 규칙, 타입 검사 옵션을 대체할 수 없음
- `vp lint`, `vp fmt`에 `-c <path>` 또는 `--config <path>`로 다른 설정을 명시적으로 고를 수 있음

일부 패키지에만 적용할 Oxlint 규칙은 `lint.overrides`를 쓴다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  lint: {
    plugins: ['typescript'],
    options: {
      typeAware: true,
      typeCheck: true,
    },
    rules: {
      'no-console': ['error', { allow: ['warn', 'error'] }],
    },
    overrides: [
      {
        files: ['apps/web/**', 'packages/ui/**'],
        plugins: ['react'],
        rules: {
          'react/self-closing-comp': 'error',
        },
      },
      {
        files: ['apps/api/**'],
        env: {
          node: true,
        },
        rules: {
          'no-console': 'off',
        },
      },
      {
        files: ['**/*.test.ts', '**/*.spec.ts'],
        plugins: ['vitest'],
        rules: {
          'typescript/no-explicit-any': 'off',
          'vitest/no-disabled-tests': 'error',
        },
      },
    ],
  },
});
```

- glob은 루트 `vite.config.ts` 기준으로 해석되므로 `apps/web/**`, `apps/api/**`, `packages/ui/**` 같은 워크스페이스 경로를 씀
- `lint.overrides` 항목이 `plugins`를 설정하면 일치하는 파일에 대해 기본 `lint.plugins` 목록과 병합됨
- 오버라이드가 기본 목록을 그대로 상속해야 할 때만 `plugins`를 생략함

### 포맷 오버라이드

파일·패키지별 Oxfmt 옵션은 `fmt.overrides`를 쓴다. 포매터 오버라이드는 설정을 `options` 아래에 둔다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  fmt: {
    singleQuote: true,
    semi: true,
    overrides: [
      {
        files: ['apps/api/**'],
        options: {
          printWidth: 120,
        },
      },
      {
        files: ['**/*.md'],
        options: {
          proseWrap: 'always',
        },
      },
    ],
  },
});
```

### 설정 파일 조합

설정을 저장소 곳곳에 나눠 두고 JavaScript import로 조합할 수 있다. 가까운 파일이나 패키지에서 JavaScript 객체를 export하고, 루트 설정에서 import해 해당 오버라이드에 병합한다.

```ts
// tooling/lint/react.ts
import type { OxlintOverride } from 'vite-plus/lint';

export const reactLint = {
  plugins: ['typescript', 'react'],
  rules: {
    'react/self-closing-comp': 'error',
  },
} satisfies Omit<OxlintOverride, 'files'>;
```

```ts
// tooling/lint/node.ts
import type { OxlintOverride } from 'vite-plus/lint';

export const nodeLint = {
  env: {
    node: true,
  },
  rules: {
    'no-console': 'off',
  },
} satisfies Omit<OxlintOverride, 'files'>;
```

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

import { nodeLint } from './tooling/lint/node';
import { reactLint } from './tooling/lint/react';

export default defineConfig({
  lint: {
    plugins: ['typescript'],
    options: {
      typeAware: true,
      typeCheck: true,
    },
    overrides: [
      {
        files: ['apps/web/**', 'packages/ui/**'],
        ...reactLint,
      },
      {
        files: ['apps/api/**'],
        ...nodeLint,
      },
    ],
  },
});
```

이렇게 하면 동작을 정하는 곳은 하나로 유지하면서, 각 팀이나 패키지가 필요한 설정 조각을 직접 관리할 수 있다.

### 앱 명령

루트 `vite.config.ts`는 공유 린트, 포맷, 스테이지 검사, 태스크 정의에 가장 유용하다. 개발, 빌드, 프리뷰, 패키징은 여전히 단일 앱을 대상으로 한다. 대신 내장 명령이 모노레포를 인식하므로 패키지 사이를 `cd`로 오갈 필요가 없다.

#### 워크스페이스 루트에서 실행

`vp dev`, `vp build`, `vp preview`, `vp pack`은 보통 자체 앱이 없는 워크스페이스 루트를 알림 없이 대상으로 삼지 않는다. 모노레포 최상단에서 실행하면 Vite+가 대상 앱을 찾는다.

앱처럼 보이는 패키지가 정확히 하나면 그것을 실행하고, 다음번을 위한 직접 명령을 알려 준다.

```text
$ vp dev
Selected package: web (apps/web)
Tip: run this directly with `vp -C apps/web dev`

  VITE+ v0.2.2

  ➜  Local:   http://localhost:5173/
  ➜  Network: use --host to expose
```

후보가 여럿이면 `vp run`과 같은 퍼지 패키지 선택기를 연다. 입력하면 필터링되고 Enter로 실행한다.

```text
$ vp build
Select a package to build (↑/↓, Enter to run, type to search):

  › admin apps/admin
    web   apps/web
    ui    packages/ui
```

```text
Selected package: web (apps/web)
Tip: run this directly with `vp -C apps/web build`

  ✓ built in 187ms
```

비대화형 셸(CI, 파이프, 리다이렉션)에서는 같은 패키지를 바로 복사할 수 있는 명령과 함께 일반 목록으로 출력하고 종료 코드 1로 끝난다.

```text
$ vp build | cat
error: `vp build` at the workspace root needs a target package.

  Packages in this workspace:
    admin     apps/admin
    web       apps/web
    @shop/ui  packages/ui

  Pass a directory:  vp -C apps/admin build
  Or run every package's build script:  vp run -r build
```

선택기와 목록 모두 해당 명령으로 실행할 수 있어 보이는 패키지를 먼저 보여 준다.

- `dev` / `build` / `preview`: `vite.config.*`나 루트 `index.html`이 있는 패키지
- `pack`: `pack` 설정 블록이나 tsdown 기본 엔트리 `src/index.ts`가 있는 패키지

#### `-C`로 패키지 지정

전역 `-C` 플래그는 패키지로 먼저 `cd`한 것처럼 어떤 vp 명령이든 실행하며, `cd <dir> && vp <command>`와 같다.

```bash
vp -C apps/web dev
vp -C apps/web build
vp -C packages/ui pack
```

- 폴더를 위치 인자로 넘기는 방식(`vp dev apps/web`)도 여전히 동작하지만 업스트림 Vite 의미를 따름
- 이 방식은 작업 디렉터리를 바꾸지 않고 Vite의 `root` 옵션만 설정하므로, 설정과 플러그인의 `process.cwd()`는 vp를 실행한 위치 기준으로 해석됨
- 패키지가 `cd`한 것처럼 동작해야 하면 `-C`를 권장함
- 디렉터리 위치 인자를 쓰면 vp가 `-C` 형태를 안내하는 한 줄 메모를 출력함

#### `defaultPackage`로 기본 대상 고정

위 해석 과정을 건너뛰고 항상 한 디렉터리를 대상으로 하려면 루트 설정에 `defaultPackage`를 지정한다.

```ts
// vite.config.ts
export default {
  defaultPackage: './apps/web',
};
```

```text
$ vp dev
note: vp dev: using ./apps/web (defaultPackage in vite.config.ts)

  VITE+ v0.2.2

  ➜  Local:   http://localhost:5173/
```

- `frontend/` 디렉터리를 가진 Laravel이나 Rails 앱처럼 JavaScript 워크스페이스가 아닌 프레임워크 모노레포에 맞음. 해석할 패키지 목록이 없으므로 vp가 `defaultPackage`에 지정한 앱을 바로 대상으로 삼음
- vp가 설정을 실행하지 않고 읽으므로 `vite-plus`가 그 하위 디렉터리에만 설치돼 있어도 동작함

객체 형태로 명령마다 따로 매핑할 수 있다. 예를 들어 `vp pack`은 라이브러리를, `vp dev`는 앱을 대상으로 할 수 있으며, 객체에 없는 명령은 위의 해석 과정으로 넘어간다.

```ts
// vite.config.ts
export default {
  defaultPackage: { dev: './apps/web', pack: './packages/ui' },
};
```

#### 패키지 스크립트와 워크스페이스 전체 태스크

앱마다 명령이 다르면 패키지별 스크립트를 각 패키지에 둔다.

```json
{
  "scripts": {
    "dev": "tsx watch src/index.ts",
    "build": "tsc -p tsconfig.json"
  }
}
```

워크스페이스 전체 스크립트는 `vp run`으로 실행한다. 재귀, 병렬, 필터, 캐시된 워크스페이스 태스크는 위의 실행(Run) 절을 참고한다.

```bash
vp run -r build
vp run -r --parallel dev
vp run --filter ./apps/web build
```
