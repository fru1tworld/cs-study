# Vite+ 설정과 패키지 관리

## 설정 개요 (Configuring Vite+)

> 원문: https://viteplus.dev/config/

Vite+는 프로젝트 설정을 `vite.config.ts` 한 곳에 모은다. 여러 최상위 설정 파일로 흩어져 있던 내용을 하나로 합칠 수 있고, `server`나 `build` 같은 기존 Vite 설정은 그대로 쓰면서 나머지 워크플로를 위한 Vite+ 블록을 추가하는 방식이다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  server: {},
  build: {},
  preview: {},

  create: {},
  run: {},
  fmt: {},
  lint: {},
  check: {},
  test: {},
  pack: {},
  staged: {},
});
```

### Vite+ 전용 설정

기본 Vite 설정에 다음 항목이 추가됨

| 키 | 대상 |
| --- | --- |
| `create` | 프로젝트, 템플릿 스캐폴딩 기본값 |
| `run` | Vite Task |
| `fmt` | Oxfmt |
| `lint` | Oxlint |
| `check` | `vp check` 기본값 |
| `test` | Vitest |
| `pack` | tsdown |
| `staged` | 스테이지된 파일 검사 |
| `defaultPackage` | 워크스페이스 루트에서 인자 없이 실행한 앱 명령의 기본 대상 |

### defaultPackage

설정 파일이 있는 디렉터리에서 `vp dev`, `vp build`, `vp preview`, `vp pack`을 대상 없이 실행할 때 쓸 기본 디렉터리다. 암묵적으로 `vp -C <dir>`을 붙인 것과 같다.

```ts
// vite.config.ts
export default {
  defaultPackage: './frontend',
};
```

- `vp`는 설정을 실행하지 않고 값을 정적으로 읽음
  - 그래서 vite-plus 의존성이 없는 저장소 루트에서도 동작함(예: Vite 앱이 `frontend/`에 있고 vite-plus는 그 안에만 설치된 Laravel, Rails 저장소)
  - 정적으로 읽기 때문에 값은 표현식이 아닌 일반 문자열 리터럴이어야 함
- 명시적인 `-C`나 위치 인자로 준 대상이 항상 설정보다 우선함

### 도구에서 설정 읽기

`vite-plus/config`의 `loadUserConfig`로 프로젝트가 내보내는 값을 읽을 수 있다. 예를 들어 어떤 도구가 포매터와 린터 설정만 요청할 수 있다.

```ts
import { loadUserConfig } from 'vite-plus/config';

const loaded = await loadUserConfig({ fields: ['fmt', 'lint'] });
if (loaded) {
  console.log(loaded.path, loaded.config.fmt, loaded.config.lint);
}
```

- 기본적으로 현재 디렉터리에서만 설정 파일을 찾음
  - `cwd`로 탐색 디렉터리를 바꿀 수 있음
  - `configFile`로 절대 경로 또는 `cwd` 기준 상대 경로의 파일을 지정 가능함
- 탐색 중 파일을 못 찾으면 `undefined`를 반환하고, 명시한 파일이 없거나 로드에 실패하면 예외를 던짐
- `fields`를 지정하면 먼저 JavaScript를 실행하지 않고 리터럴을 읽으려 시도하고, 실패하면 Vite의 `loadConfigFromFile`을 호출함
- `fields`를 생략하면 설정 전체를 평가함
  - 평가 시 import, 최상위 코드, 설정 함수(async 포함)가 실행됨
  - Vite 플러그인 훅은 건너뛰고, 경로는 선언된 그대로 둠
- `configEnv`로 설정 함수에 다른 command, mode를 넘길 수 있음(기본값은 `build`, `development`)
- `loaded.dependencies`는 설정 변경 감시용 목록임
  - 설정 파일의 절대 경로와 Vite가 함께 번들한 로컬 파일을 중복 없이 담음
  - 정적 읽기에서는 설정 파일만 반환함
  - import 집합이 바뀔 수 있으므로 로드할 때마다 감시 목록을 갱신해야 함

## create 설정 (Create Config)

> 원문: https://viteplus.dev/config/create

`vp create`는 `vite.config.ts`의 `create` 블록에서 저장소별 기본값을 읽는다. `@org` 템플릿 워크플로 전체는 Creating a Project 가이드의 조직 템플릿 절에서 다룬다.

### create.defaultTemplate

`vp create`를 `TEMPLATE` 인자 없이 실행하면 이 값을 사용자가 입력한 것처럼 사용한다. 보통 `@scope/create` 패키지가 `createConfig.templates` 매니페스트를 배포하는 npm 스코프를 지정해, 인자 없는 `vp create`가 조직 템플릿 선택기로 바로 들어가게 한다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  create: {
    defaultTemplate: '@your-org',
  },
});
```

- `vp create`의 첫 인자로 받는 값이면 모두 사용 가능함
  - `@your-org`: 조직 선택기
  - `@your-org:web`: 매니페스트 항목 직접 지정
  - `vite:application`: 내장 템플릿
  - 로컬 `create.templates` 항목의 `name`

### create.templates

모노레포 안에서 `vp create`로 쓸 로컬 템플릿을 선언한다. 각 항목은 `vp create` 선택기에 표시되고, 선택하거나 `name`을 템플릿 인자로 넘기면 해석된 `template`을 실행한다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  create: {
    templates: [
      {
        name: 'component',
        description: 'Internal UI component',
        template: './tools/create-component',
      },
      { name: 'service', description: 'Backend service', template: 'service-generator' },
    ],
  },
});
```

| 필드 | 필수 | 설명 |
| --- | --- | --- |
| `name` | 예 | 선택기에 표시되고 `vp create <name>`으로 받는 식별자. 배열 안에서 고유해야 함. `vite:` 접두사는 내장 템플릿용으로 예약됨 |
| `description` | 예 | 선택기에 표시되는 한 줄 설명 |
| `template` | 예 | 워크스페이스 패키지 이름, 로컬 패키지 디렉터리의 상대 경로 `./path`(워크스페이스 루트 기준), `vite:*` 내장 템플릿, GitHub/GitLab 저장소, 전체 npm 패키지 이름(예: `create-foo`). 축약 확장 없이 그대로 실행됨 |

- 로컬 템플릿의 기준은 `create.templates`뿐임
  - 여기 나열한 항목만 선택기에 나오고, package.json 키워드로 템플릿을 추론하지 않음
- `template`이 어떤 워크스페이스 패키지와도 맞지 않거나 `bin`이 없는 로컬 패키지로 해석되면, 관계없는 npm 패키지로 넘어가지 않고 오류로 보고함
- `vp create vite:generator`는 이 목록에 항목을 자동으로 추가함(멱등적이며 `defaultTemplate`은 보존함). 손으로 편집해도 됨
- `create.defaultTemplate`에 로컬 항목 이름을 지정하면 인자 없는 `vp create`가 그 템플릿을 바로 염

### 우선순위

CLI 인자 > `create.defaultTemplate` > 표준 내장 선택기 순이다. 명시한 지정자가 항상 이기므로 스크립트와 CI는 설정된 기본값을 우회할 수 있다.

```bash
# create.defaultTemplate 사용
vp create

# 기본값을 명시적으로 무시
vp create vite:library
```

조직 선택기 맨 끝에는 "Vite+ built-in templates" 항목이 붙는다. 이를 고르면 `vite:monorepo` / `vite:application` / `vite:library` / `vite:generator` 흐름으로 이동하므로, 기본값이 설정돼 있어도 대화형으로 내장 템플릿에 접근할 수 있다.

## run 설정 (Run Config)

> 원문: https://viteplus.dev/config/run

Vite Task는 `vite.config.ts`의 `run` 필드에서 설정한다. `vp run`은 async 설정 함수가 반환한 설정을 포함해 내보낸 `run` 설정을 읽는다. Vite 플러그인 훅은 태스크를 추가하거나 바꿀 수 없으므로, 플러그인이 태스크를 정의하고 있다면 `run.tasks`로 옮겨야 한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  run: {
    enablePrePostScripts: true,
    cache: {/* ... */},
    tasks: {/* ... */},
  },
});
```

### run.enablePrePostScripts

- 타입: `boolean`
- 기본값: `true`

스크립트 `X`를 실행할 때 package.json의 `preX`/`postX` 스크립트를 라이프사이클 훅으로 자동 실행할지 정한다. 활성화(기본값)하면 `test`를 실행할 때 `package.json`에 `pretest`, `posttest`가 있으면 앞뒤로 함께 실행된다.

```ts
export default defineConfig({
  run: {
    enablePrePostScripts: false, // pre/post 라이프사이클 훅 비활성화
  },
});
```

> 주의: 워크스페이스 루트의 `vite.config.ts`에서만 설정할 수 있다. 패키지 설정에 넣으면 오류가 난다.

### run.cache

- 타입: `boolean | { scripts?: boolean, tasks?: boolean, remote?: { url?: string, headers?: Record<string, string | undefined> } }`
- 기본값: `{ scripts: false, tasks: true }`

태스크 결과를 캐시해 다음 실행에서 재생할지 정한다.

```ts
export default defineConfig({
  run: {
    cache: {
      scripts: true, // package.json 스크립트 캐시 (기본값: false)
      tasks: true, // 태스크 정의 캐시 (기본값: true)
      remote: {
        url: 'https://cache.example.com/projects/my-app',
      },
    },
  },
});
```

- `cache: true`는 태스크와 스크립트 캐시를 모두 켜고, `cache: false`는 모두 끔
- 캐시되는 `package.json` 스크립트는 기본 캐시 설정을 사용함
  - 스크립트는 `cache.env`, `cache.untrackedEnv`를 설정할 수 없으므로 기본 untracked 환경 변수만 상속받음
  - 협력적 추적(cooperative tracking)을 쓰는 도구는 스스로 보고하는 변수를 계속 추적함. 예를 들어 캐시된 `vp build` 스크립트는 `VITE_*`와 `NODE_ENV`를 추적하므로 `package.json`에 남겨 둬도 됨
  - 명령이 다른 변수를 직접 상속받아야 하면 `package.json`에서 명시적 `command`를 가진 태스크로 옮겨야 함

> 주의: `publish`, `deploy`처럼 부수 효과가 있는 `package.json` 스크립트는 캐시하지 않는다. 캐시 히트 시 Vite Task는 명령을 건너뛰고 터미널 출력만 재생한다. 이런 스크립트는 `vp run --no-cache <script>`로 실행하거나 `cache: false`인 태스크로 정의한다.

> 주의: 이 옵션도 워크스페이스 루트의 `vite.config.ts`에서만 설정할 수 있다.

### run.cache.remote

- 타입: `{ url?: string, headers?: Record<string, string | undefined> }`

> 실험적 기능: 원격 캐시는 현재 CI 실행 간 태스크 출력 공유용이며, 개발자 머신과의 공유는 아직 지원하지 않는다. 설정 옵션, 런타임 동작, HTTP API가 바뀔 수 있다.

`vp run`이 CI 실행 사이에 캐시된 태스크 출력을 공유하도록 원격 캐시를 설정한다.

- 원격 엔드포인트가 설정되면(`run.cache.remote.url` 또는 `VP_REMOTE_CACHE_URL`) `vp run`은 기본적으로 `read` 모드로 동작함(캐시 히트를 내려받기만 하고 업로드하지 않음)
- 신뢰할 수 있는 CI에서는 `VP_REMOTE_CACHE=read-write` 또는 `--remote-cache read-write`로 업로드를 켜고, `off`로 원격 캐시를 끌 수 있음
- 원격 캐시 오류는 치명적이지 않으며, 자세한 내용은 `vp run --last-details`로 확인함

```ts
export default defineConfig({
  run: {
    cache: {
      remote: {
        url: 'https://cache.example.com/projects/my-app',
        headers: {
          'CF-Access-Client-Id': process.env.CF_ACCESS_CLIENT_ID,
          'CF-Access-Client-Secret': process.env.CF_ACCESS_CLIENT_SECRET,
        },
      },
    },
  },
});
```

#### run.cache.remote.url

- 타입: `string`
- 원격 캐시의 HTTP/HTTPS 네임스페이스 엔드포인트(예: `https://cache.example.com/projects/my-app`)
- 환경에 `VP_REMOTE_CACHE_URL`이 있으면 생략 가능하고, 둘 다 있으면 `VP_REMOTE_CACHE_URL`이 우선함

#### run.cache.remote.headers

- 타입: `Record<string, string | undefined>`
- 모든 원격 캐시 요청(읽기, 쓰기)에 붙는 추가 HTTP 헤더
- 값이 `undefined`인 항목은 빠지고, 빈 문자열(`''`)은 유지됨

`vite.config.ts`에 비밀 값을 하드코딩하지 않는다. 자격 증명은 `VP_REMOTE_CACHE_HEADER_<NAME>` 환경 변수로 직접 넘기거나 `vite.config.ts`에서 `process.env`를 읽는다. 설정되지 않은 변수는 `undefined`가 되어 자동으로 빠진다.

```ts
headers: {
  'CF-Access-Client-Id': process.env.CF_ACCESS_CLIENT_ID,
  'CF-Access-Client-Secret': process.env.CF_ACCESS_CLIENT_SECRET,
  Authorization: process.env.REMOTE_CACHE_TOKEN
    ? `Bearer ${process.env.REMOTE_CACHE_TOKEN}`
    : undefined,
}
```

- `VP_REMOTE_CACHE_HEADER_<NAME>` 환경 변수로도 헤더를 설정하거나 덮어쓸 수 있음
  - 밑줄은 하이픈으로 바뀜(예: `VP_REMOTE_CACHE_HEADER_CF_ACCESS_CLIENT_ID` → `CF-Access-Client-Id`)
  - 환경 변수 헤더가 `run.cache.remote.headers`의 같은 항목보다 우선함
- `Authorization` 헤더를 설정하면 GitHub Actions OIDC 자동 인증이 꺼짐
- `Host`, `Content-Type`, `Content-Length`, `Transfer-Encoding` 같은 HTTP 전송/프레이밍 헤더는 HTTP 클라이언트가 관리하므로 설정하면 설정 오류가 남

### run.tasks

- 타입: `Record<string, Task | string | string[]>`

`vp run <task>`로 실행할 태스크를 정의한다. 축약형으로 명령 문자열이나 명령 문자열 배열을 바로 값으로 쓸 수 있다.

```ts
tasks: {
  build: 'vp build',
  check: ['vp lint', 'vp build'],
}
```

위는 `command`만 설정한 다음 형태와 같다. `cache`, `dependsOn`, `cwd` 같은 다른 필드가 필요하면 객체형을 쓴다.

```ts
tasks: {
  build: { command: 'vp build' },
  check: { command: ['vp lint', 'vp build'] },
}
```

#### command

- 타입: `string | string[]`
- 태스크가 실행할 명령

> 참고: Vite Task는 단순 명령과 `&&` 체인을 셸에 넘기지 않고 직접 파싱하므로 모든 플랫폼에서 똑같이 동작한다. 파이프나 리다이렉트 같은 다른 셸 문법은 플랫폼마다 다르게 동작할 수 있다.

배열은 각 항목을 별도 명령으로 순서대로 실행하며, `&&`로 이은 것과 같다. 한 명령을 argv 토큰으로 나누는 방법이 아니다. `['vp', 'build']`는 `vp build`가 아니라 인자 없는 `vp`를 실행한 뒤 `build`라는 명령을 실행하려 한다.

```ts
tasks: {
  check: {
    // 두 명령을 순서대로 실행
    command: ['vp lint', 'vp build'],
  },
  bad: {
    // 잘못된 예: `vp build`가 아니라 `vp` 다음에 `build`를 실행함
    command: ['vp', 'build'],
  },
}
```

- `vite.config.ts`에 정의한 태스크는 각자 `command`를 가져야 함
- 같은 이름의 태스크를 `vite.config.ts`와 `package.json`에 동시에 정의할 수 없음
- 배열 항목과 다른 셸 문법이 없는 `&&` 체인은 독립적으로 캐시되는 하위 태스크로 자동 분리됨(Compound Commands)

#### dependsOn

- 타입: `Array<string | { task: string, from: DependsOnFrom }>`
- 기본값: `[]`
- 이 태스크가 시작되기 전에 성공적으로 끝나야 하는 태스크 목록
- `from`은 `"dependencies"`, `"devDependencies"`, `"peerDependencies"` 또는 그 배열(예: `["dependencies", "devDependencies"]`)을 받음

```ts
tasks: {
  deploy: {
    command: 'deploy-script --prod',
    dependsOn: ['build', 'test'],
  },
}
```

다른 패키지의 태스크는 `package#task` 형식으로 참조한다.

```ts
dependsOn: ['@my/core#build', '@my/utils#lint'];
```

객체형 `{ task, from }`을 쓰면 모든 의존 패키지의 태스크를 참조할 수 있다.

```ts
tasks: {
  test: {
    command: 'vp test',
    dependsOn: [{ task: 'build', from: ['dependencies', 'devDependencies'] }],
  },
}
```

- 위 예에서 Vite Task는 선언한 패키지의 직접 `dependencies`, `devDependencies`를 읽고, `build` 태스크를 정의한 각 의존 패키지에서 이를 실행함
- `build`가 없는 패키지는 건너뜀
- 명시적 의존성과 토폴로지 의존성의 상호작용은 `vp run` 가이드의 Task Dependencies 참고

#### cache

- 타입: `boolean | { env?: string[], untrackedEnv?: string[], input?: Array<...>, output?: Array<...>, remote?: boolean }`
- 기본값: `true`
- `cache`를 생략하거나 `true`, `{}`이면 기본 설정으로 캐시함
- 객체로 `cache.env`, `cache.untrackedEnv`, `cache.input`, `cache.output`, `cache.remote`를 설정함

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      env: ['NODE_ENV'],
      input: [{ auto: true }, '!dist/**'],
    },
  },
}
```

개발 서버처럼 캐시하면 안 되는 태스크는 `cache: false`로 둔다.

```ts
tasks: {
  dev: {
    command: 'vp dev',
    cache: false,
  },
}
```

#### cache.env

- 타입: `string[]`
- 기본값: `[]`
- 캐시 지문(fingerprint)에 포함할 환경 변수. 나열한 변수 값이 바뀌면 캐시가 무효화됨
- 와일드카드와 `!` 제외 패턴을 지원함. `VITE_*`는 `VITE_`로 시작하는 모든 변수, `!VITE_SECRET`은 그중 `VITE_SECRET`을 제외함
- `vp build`는 Vite가 자동 추적(협력적 추적)으로 Vite 환경 변수를 보고함. 표준 Vite 빌드라면 Vite가 보고할 수 없는 추가 빌드 동작이 없는 한 `VITE_*`, `NODE_ENV`를 여기 넣지 않음

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      env: ['NODE_ENV'],
    },
  },
}
```

```bash
$ NODE_ENV=development vp run build    # 첫 실행
$ NODE_ENV=production vp run build     # 캐시 미스: env 'NODE_ENV' changed
```

#### cache.untrackedEnv

- 타입: `string[]`
- 태스크 프로세스에 전달하지만 캐시 지문에는 넣지 않는 환경 변수. 값이 바뀌어도 캐시가 무효화되지 않음
- `env`와 같은 와일드카드, `!` 제외 패턴을 받음

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      untrackedEnv: ['CI', 'GITHUB_ACTIONS'],
    },
  },
}
```

- 값이 태스크 결과를 바꾸는 변수는 `untrackedEnv`에 넣지 않음
- 캐시를 보고하는 도구가 자동 추적으로 다루는 변수는 `env`와 `untrackedEnv` 어디에도 넣지 않음
- 흔한 시스템, 도구, `VP_*` 환경 변수는 기본적으로 untracked로 전달됨(전체 목록은 vite-task의 `DEFAULT_UNTRACKED_ENV`와 vite-plus의 `vp_untracked_env_vars` 참고)
- 기본값에는 `GITHUB_*`, `VERCEL_*`, `NEXT_*`, `DOCKER_*`, `*_TOKEN` 같은 플랫폼, 컨테이너, 자격 증명 변수가 없음
  - 태스크가 읽는다면 결과를 바꾸는 변수는 `env`, 그렇지 않은 변수는 `untrackedEnv`에 각각 추가해야 함
- `FORCE_COLOR`, `NO_COLOR`, `COLORTERM`, `TERM`, `TERM_PROGRAM` 같은 색상 변수도 명시적으로 `env`나 `untrackedEnv`에 넣어야 함
  - `FORCE_COLOR`가 목록에 없으면 캐시된 로그 색상을 유지하려고 Vite Task가 `FORCE_COLOR=1`을 설정함
  - 터미널이 색을 표시할 수 없으면 출력 시 색상을 제거함

#### cache.input

- 타입: `Array<string | { auto: boolean } | { pattern: string, base: "workspace" | "package" }>`
- 기본값: `[{ auto: true }]`(자동 추론)

Vite Task는 명령이 사용하는 파일을 자동으로 감지한다. 자세한 내용과 수동 설정이 필요한 경우는 Automatic Data Tracking 문서에서 다룬다.

자동 추적에서 일부 파일을 제외하는 예:

```ts
tasks: {
  lint: {
    command: 'vp lint',
    cache: {
      // `{ auto: true }`로 자동 지문 사용(기본값)
      // build 태스크의 `dist` 폴더가 이 태스크에 영향을 주지 않게 함
      input: [{ auto: true }, '!dist/**'],
    },
  },
}
```

자동 추적 없이 명시한 파일만 지정하는 예:

```ts
tasks: {
  build: {
    command: 'vp build',
    cache: {
      input: ['src/**/*.ts', 'vite.config.ts'],
    },
  },
}
```

객체형으로 워크스페이스 루트 기준 패턴을 지정하는 예:

```ts
tasks: {
  build: {
    command: 'vp build',
    cache: {
      input: [
        { auto: true },
        { pattern: 'shared-config/**', base: 'workspace' },
      ],
    },
  },
}
```

- 객체형의 `base`는 필수이며 glob 해석 기준을 정함
  - `"package"`: 패키지 디렉터리 기준
  - `"workspace"`: 워크스페이스 루트 기준
- 문자열 glob 패턴은 기본적으로 패키지 디렉터리 기준으로 해석됨

파일 추적을 아예 끄고 명령, 환경 변수 변경만으로 캐시하려면 빈 배열을 준다.

```ts
tasks: {
  greet: {
    command: 'node greet.mjs',
    cache: {
      input: [],
    },
  },
}
```

#### cache.output

- 타입: `Array<string | { auto: boolean } | { pattern: string, base: "workspace" | "package" }>`
- 기본값: 자동 쓰기 추적

Vite Task는 성공한 태스크가 생성한 파일을 보관해 두었다가 캐시 히트 때 복원한다. `output`을 생략하면 자동 쓰기 추적으로 대상 파일을 고른다. `dist/**` 같은 출력 glob은 태스크가 끝난 시점에 존재하는 일치 파일을 담으며, 변경되지 않은 파일을 건너뛰는 생성기에는 glob을 쓰는 것이 좋다.

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      output: ['dist/**', '!dist/cache/**'],
    },
  },
}
```

`{ auto: true }`를 함께 쓰면 자동 쓰기 추적을 유지하면서 명시적 glob을 더할 수 있다. 디버그 로그처럼 캐시에서 복원하면 안 되는 파일을 빼는 데 유용하다.

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      output: [{ auto: true }, '!build.log'],
    },
  },
}
```

패키지 밖에 쓰는 태스크는 `base: "workspace"` 객체형을 쓴다.

```ts
tasks: {
  build: {
    command: 'node build.mjs',
    cache: {
      output: [
        'dist/**',
        { pattern: 'shared-artifacts/**', base: 'workspace' },
      ],
    },
  },
}
```

`output: []`는 캐시된 태스크의 출력 복원을 끈다.

```ts
tasks: {
  report: {
    command: 'node scripts/report.mjs',
    cache: {
      output: [],
    },
  },
}
```

- `cache: false`와 달리 `output: []`는 지문 계산은 계속함
- 캐시 히트 시 명령을 건너뛰고 터미널 출력만 재생함
- 출력 파일이 이미 그 자리에 있어 복원할 필요가 없는 로컬 캐시에 적합함

#### cache.remote

- 타입: `boolean`
- 기본값: `true`
- 원격 캐시가 설정됐을 때 이 태스크가 실험적 원격 캐시에 참여할지 정함
- `remote: false`면 로컬에만 캐시하고 원격 캐시를 읽거나 쓰지 않음

```ts
tasks: {
  'local-setup': {
    command: 'node scripts/local-setup.mjs',
    cache: {
      remote: false,
    },
  },
}
```

#### cwd

- 타입: `string`
- 기본값: 패키지 루트
- 패키지 루트 기준 상대 경로로 지정하는 태스크 작업 디렉터리

```ts
tasks: {
  'test-e2e': {
    command: 'vp test',
    cwd: 'tests/e2e',
  },
}
```

## check 설정 (Check Config)

> 원문: https://viteplus.dev/config/check

`vp check`는 포맷, 린트, 타입 검사를 함께 실행한다. `vite.config.ts`의 `check` 블록은 이 복합 명령의 기본값을 정하며, CLI의 `--no-fmt`, `--no-lint` 플래그에 대응한다. 실행 순서와 실패 후 포맷을 건너뛰는 방법은 Check 가이드에서 다룬다.

툴체인 대부분은 쓰되 한 단계만 기본으로 건너뛰고 싶을 때 유용하다. 예를 들어 린트는 하지만 포맷은 하지 않는 팀이라면 `check.fmt`를 꺼 두면, 에이전트와 기여자가 가장 자주 실행하는 `vp check`가 `--no-fmt`를 기억하지 않아도 린트만 실행한다.

- `check`, `lint`, `fmt`는 내보내는 설정에 선언하거나 설정 함수에서 반환해야 함
- `vp check`가 실행할 단계와 각 도구에 넘길 설정 파일을 정할 때 Vite 플러그인 훅의 변경은 무시함

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  check: {
    // `vp check`에서 포맷 단계를 건너뜀. 기본값 true
    fmt: false,
    // `vp check`에서 린트 규칙을 건너뜀. `lint.options.typeAware`와
    // `lint.options.typeCheck`가 모두 켜져 있으면 타입 검사는 계속 실행됨
    // 기본값 true
    lint: true,
  },
});
```

설정으로 단계를 끄면 `vp check`가 이유를 알 수 있게 짧은 `note:` 줄을 출력한다. 위처럼 `check.fmt: false`인 경우:

```bash
$ vp check
note: Format skipped (check.fmt: false in vite.config.ts)
pass: Found no warnings or lint errors in 1 file (12ms, 8 threads)
```

### 적용 범위와 우선순위

- 이 옵션은 복합 명령 `vp check`에만 영향을 줌
  - 단독 `vp fmt`, `vp lint`는 영향받지 않으므로 꺼 둔 도구도 필요할 때 직접 실행 가능함
  - pre-commit 훅에서 실행하는 경우를 포함해 모든 `vp check` 호출이 이 기본값을 따름. `staged` 태스크가 `vp check`를 호출하면 그 단계는 거기서도 건너뜀
- 설정에서 끄거나 대응 CLI 플래그를 주면 해당 단계를 건너뜀
- 설정에서 끈 단계를 다시 켜는 플래그는 없으므로 `vp fmt`나 `vp lint`를 직접 실행해야 함

## lint 설정 (Lint Config)

> 원문: https://viteplus.dev/config/lint

`vp lint`는 작업 디렉터리에서 Oxlint의 기본 설정 탐색을 사용한다. 다른 설정 파일은 `vp lint -c <path>` 또는 `vp lint --config <path>`로 지정한다. 세부 옵션은 Oxlint 설정 문서(https://oxc.rs/docs/guide/usage/linter/config.html)를 따른다.

- `vp check`는 워크스페이스 루트의 `lint` 블록이 있으면 패키지 디렉터리에서 실행하더라도 그것을 사용함
- 패키지 설정이 `vp check`의 lint 설정을 대체하지 않음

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
    rules: {
      'no-console': ['error', { allow: ['error'] }],
    },
  },
});
```

- `vp lint`와 `vp check`가 타입 인식 경로를 온전히 쓰도록 `options.typeAware`와 `options.typeCheck`를 모두 켜는 것을 권장함
- 파일, 패키지별 린트 규칙은 루트 `vite.config.ts`의 `lint.overrides`로 지정함
- Vite+ 모드에서는 Oxlint가 중첩 설정을 비활성화하므로, 중첩된 lint 설정이 개별 파일 설정을 덮어쓰지 않음(Troubleshooting 참고)

## fmt 설정 (Format Config)

> 원문: https://viteplus.dev/config/fmt

`vp fmt`는 작업 디렉터리에서 Oxfmt의 기본 설정 탐색을 사용한다. 다른 설정 파일은 `vp fmt -c <path>` 또는 `vp fmt --config <path>`로 지정한다. 세부 옵션은 Oxfmt 설정 문서(https://oxc.rs/docs/guide/usage/formatter/config.html)를 따른다.

- `vp check`는 워크스페이스 루트의 `fmt` 블록이 있으면 패키지 디렉터리에서 실행하더라도 그것을 사용하고, 패키지 설정이 이를 대체하지 않음

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  fmt: {
    ignorePatterns: ['dist/**'],
    singleQuote: true,
    semi: true,
    sortPackageJson: true,
  },
});
```

- 파일, 패키지별 포맷 설정은 루트 `vite.config.ts`의 `fmt.overrides`로 지정함
- Vite+ 모드에서는 Oxfmt가 중첩 설정을 비활성화하므로, 중첩된 format 설정이 개별 파일 설정을 덮어쓰지 않음

## test 설정 (Test Config)

> 원문: https://viteplus.dev/config/test

`vp test`는 `vite.config.ts`의 `test` 블록에서 Vitest 설정을 읽는다. 세부 옵션은 Vitest 설정 문서(https://vitest.dev/config/)를 따른다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  test: {
    include: ['src/**/*.test.ts'],
    coverage: {
      reporter: ['text', 'html'],
    },
  },
});
```

## build 설정 (Build Config)

> 원문: https://viteplus.dev/config/build

`vp dev`, `vp build`, `vp preview`는 표준 Vite 설정(https://vite.dev/config/)을 그대로 사용한다. 플러그인, alias, `server`, `build`, `preview` 필드가 모두 여기에 해당한다.

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  server: {
    port: 3000,
  },
  build: {
    sourcemap: true,
  },
  preview: {
    port: 4173,
  },
});
```

## pack 설정 (Pack Config)

> 원문: https://viteplus.dev/config/pack

`vp pack`은 `vite.config.ts`의 `pack` 블록에서 tsdown 설정을 읽는다. 세부 옵션은 tsdown 설정 문서(https://tsdown.dev/options/config-file)를 따른다.

- `pack`은 내보내는 설정에 선언하거나 설정 함수에서 반환해야 함
- 최상위 Vite 플러그인이 `config` 훅에서 `pack`을 제공하거나 바꾼다면 그 설정을 내보내는 블록으로 옮겨야 함. 로더가 Vite config 훅을 건너뛰기 때문임
- 번들을 변환하는 플러그인은 `pack.plugins`에 넣음
- `--from-vite`를 주면 Vite 플러그인과 alias를 tsdown에서 재사용함
- watch 모드에서는 설정 파일이나 그 파일이 import하는 로컬 파일을 고치면 설정을 다시 불러옴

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

## staged 설정 (Staged Config)

> 원문: https://viteplus.dev/config/staged

`vp staged`는 `vite.config.ts`의 `staged` 블록에서 스테이지된 파일 규칙을 읽는다. 사용법은 Commit Hooks 가이드에서 다룬다.

- 규칙은 직접 선언하거나 설정 함수에서 반환할 수 있음
- 설정 함수와 태스크 함수 모두 비동기로 작성 가능함
- Vite 플러그인 훅은 태스크를 추가하거나 덮어쓸 수 없음
  - 플러그인만 규칙을 제공하면 `vp staged`는 `staged` 블록이 없다고 보고하고 종료 코드 `1`로 끝남

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  staged: {
    '*': 'vp check --fix',
  },
});
```

## 패키지 관리 개요 (Package Management)

> 원문: https://viteplus.dev/guide/package-management/

Vite+는 npm, pnpm, Yarn, Bun을 하나의 명령 인터페이스로 다룬다. `vp`가 워크스페이스의 패키지 매니저를 감지하고, 필요하면 선택된 버전을 내려받은 뒤 명령과 지원 옵션을 해당 매니저에 맞게 변환한다.

```bash
vp install
vp add react
vp add -D typescript
vp remove react
vp update
```

### 명령 구분

- 핵심 명령(Core Commands): `vp add`처럼 `vp` 바로 아래에서 실행함
  - `install`, `add`, `remove`, `update`, `dedupe`, `outdated`, `list`, `why`, `info`, `link`, `unlink`, `rebuild`, `dlx`
- 전달 명령(Forwarded Commands): `vp pm`을 앞에 붙여 감지된 매니저에 작업을 위임하며, 핵심 명령과 같이 명령과 지원 옵션을 변환함
  - `vp pm` 접두사 덕분에 `pack` 같은 이름을 Vite+ 명령용으로 남겨 둘 수 있음. `vp pm pack`은 패키지 tarball을 만들고, `vp pack`은 라이브러리를 빌드함

| 분류 | 명령 |
| --- | --- |
| 설치와 정리 | `pm ci`, `pm prune` |
| 조사와 진단 | `pm licenses`, `pm search`, `pm audit`, `pm fund`, `pm ping` |
| 로컬 개발 | `pm approve-builds`, `pm patch`, `pm patch-commit` |
| 배포 | `pm pack`, `pm version`, `pm publish`, `pm stage`, `pm dist-tag`, `pm deprecate` |
| 레지스트리와 계정 | `pm login`, `pm logout`, `pm whoami`, `pm token`, `pm owner`, `pm team` |
| 설정과 유지보수 | `pm config`, `pm pkg`, `pm cache` |

### 네이티브 인자

`--` 뒤에 둔 인자는 변환 없이 그대로 매니저에 전달된다. 각 명령 문서의 Native Options 절은 매니저별 원본 CLI 문서로 연결되며, 여기 나오지 않는 옵션은 이 방식으로 넘긴다.

```bash
vp install -- --registry=https://registry.npmjs.org
```

### 호환성 표 읽는 법

이후 명령별 호환성 표는 원문 표를 옮긴 것이다. "O"는 지원, "X"는 미지원, "8.1.0+"처럼 적힌 값은 해당 버전 이상에서 지원함을 뜻한다. 매니저 열의 Yarn Classic은 Yarn 1, Yarn Modern은 Yarn 2 이상이다.

## 패키지 매니저 선택 (Package Manager Selection)

> 원문: https://viteplus.dev/guide/package-management/package-manager-selection

`vp`는 워크스페이스 루트에서 다음 순서로 패키지 매니저를 감지한다.

1. `package.json`의 `packageManager`
2. `package.json`의 `devEngines.packageManager`
3. `pnpm-workspace.yaml`
4. `pnpm-lock.yaml`
5. `yarn.lock` 또는 `.yarnrc.yml`
6. `package-lock.json`
7. `bun.lock` 또는 `bun.lockb`
8. `.pnpmfile.cjs` 또는 `pnpmfile.cjs`
9. `bunfig.toml`
10. `yarn.config.cjs`

- 어느 선언이나 파일도 없으면 pnpm을 기본값으로 사용함
- 일치하는 패키지 매니저는 필요할 때 내려받으며, 감지 과정에서 `package.json`을 다시 쓰지 않음

### 버전 고정

`vp env pin`으로 정확한 패키지 매니저 버전을 선언한다.

```bash
vp env pin pnpm@11.3.0
```

- `packageManager` 고정 값에는 `yarn@4.17.1+sha512.…` 같은 무결성 해시를 넣을 수 있음
- Corepack 호환 무결성 해시를 지원하며, 검증에 실패하면 중단함

### 버전 범위

`devEngines.packageManager` 필드는 객체 또는 객체 배열을 받고, `version`에 semver 범위를 쓸 수 있다.

```json
{
  "devEngines": {
    "packageManager": {
      "name": "pnpm",
      "version": "^11.0.0",
      "onFail": "download"
    }
  }
}
```

- 범위를 만족하는 버전이 이미 내려받아져 있으면 그것을 쓰고, 없으면 npm 레지스트리에서 범위를 만족하는 최신 버전을 찾음
- 범위가 기준으로 유지되며, 정확한 `packageManager` 고정 값으로 바뀌지 않음
- 두 필드가 모두 있으면 `packageManager`로 선택함
  - `packageManager`가 `devEngines.packageManager` 제약을 만족하지 않으면 경고하며, 자세한 내용은 `vp env doctor`로 확인함

### 패키지 매니저 shim

명시적인 `packageManager`나 `devEngines.packageManager` 선언은 같은 매니저의 shim도 제어한다. 예를 들어 `packageManager: "npm@10.9.4"`이면 `npm`과 `npx`가 npm 10.9.4를 사용한다. 매니저별로 생성되는 별칭에도 같은 규칙이 적용된다.

- pnpm: `pnpm`, `pnpx`, `pn`, `pnx`
- Yarn: `yarn`, `yarnpkg`
- Bun: `bun`, `bunx`

다른 매니저의 명령은 변환되지 않는다. pnpm 프로젝트에서 `npm`을 실행하면 그대로 npm이 실행된다. 프로젝트 매니저에 맞춰 작업을 바꾸고 싶다면 `vp` 패키지 관리 명령을 쓴다.

## 전역 패키지 (Global Packages)

> 원문: https://viteplus.dev/guide/package-management/global-packages

전역 패키지 작업에는 전역 CLI가 필요하다. `-g`를 붙이면 프로젝트 의존성과 별개로 도구를 관리한다.

```bash
vp install -g typescript
vp install -g --node 22 typescript
vp uninstall -g typescript
vp update -g
vp list -g
vp outdated -g
```

### 저장 위치와 Node.js

- 전역 패키지는 하위 패키지 매니저의 전역 설치 디렉터리가 아니라 Vite+ 데이터 디렉터리 아래 `packages/`에 저장됨
- `--node`가 없으면 현재 디렉터리에 대해 해석된 Node.js 버전으로 설치함
  - 따라서 프로젝트의 고정 버전이 `vp env default`보다 우선함
- `vp link`는 패키지 매니저의 네이티브 링크를 사용함
  - Vite+ 전역 패키지 저장소를 건드리지 않으며, 이 링크는 `vp list -g`에 나오지 않음

### 패키지 업데이트

업데이트는 설치 때 기록한 버전 지정을 유지한다. `some-pkg@nightly`로 설치한 패키지는 그 태그의 최신 버전으로, 버전 범위로 설치한 패키지는 범위 안에서 업데이트된다.

```bash
vp update -g some-pkg
vp update -g some-pkg@latest
vp update -g --latest
```

`--latest`를 쓰면 이후 업데이트는 원래 태그나 범위 대신 `latest` 태그를 따른다.

## vp install

> 원문: https://viteplus.dev/guide/package-management/install

프로젝트에 선언된 의존성을 설치한다. 별칭은 `vp i`이며, 패키지 이름을 주면 `vp add` 동작으로 바뀐다.

```bash
vp install
vp install --frozen-lockfile
vp install --lockfile-only
vp install --filter web
vp install react
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `-P, --prod` | 프로덕션 의존성 선택, 또는 추가 패키지를 dependencies에 저장 | |
| `-D, --dev` | 개발 의존성 포함, 또는 추가 패키지를 devDependencies에 저장 | |
| `--no-optional` | optionalDependencies를 설치하지 않음 | |
| `--frozen-lockfile` | lockfile 변경 금지 | 앞선 `--no-frozen-lockfile`을 덮어씀 |
| `--no-frozen-lockfile` | lockfile 갱신을 명시적으로 허용 | 앞선 `--frozen-lockfile`을 덮어씀 |
| `--lockfile-only` | 전체 설치 없이 lockfile만 갱신 | |
| `--prefer-offline` | 가능하면 캐시된 패키지 사용 | |
| `--offline` | 캐시에 있는 패키지만 사용 | |
| `-f, --force` | 강제 재설치 요청 | |
| `--ignore-scripts` | 라이프사이클 스크립트를 실행하지 않음 | |
| `--no-lockfile` | lockfile을 읽거나 생성하지 않음 | |
| `--fix-lockfile` | lockfile 항목 복구 | 패키지 이름과 함께 못 씀 |
| `--shamefully-hoist` | 평평한 `node_modules` 구조 생성 | |
| `--resolution-only` | 분석용으로 의존성 해석만 다시 실행 | 패키지 이름과 함께 못 씀 |
| `--silent` | Vite+ 출력을 숨기고 네이티브 quiet 출력 요청 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트 선택 | |
| `-E, --save-exact` | 정확한 버전으로 저장 | 패키지 이름 필요 |
| `--save-peer` | 매니저의 peer 의존성 저장 동작 요청 | 패키지 이름 필요 |
| `-O, --save-optional` | optionalDependencies에 저장 | 패키지 이름 필요 |
| `--save-catalog` | 기본 catalog에 저장 | 패키지 이름 필요 |
| `-g, --global` | 전역 설치 | 전역 CLI 필요, 전역 패키지 저장소 사용, 패키지 이름 필요 |
| `--node <version>` | 전역 설치에 쓸 Node.js 버전 | `--global` 필요 |
| `--concurrency <number>` | 병렬로 실행할 전역 설치 수 | `--global` 필요, 양의 정수 |

### 호환성

아래는 프로젝트 작업 기준이며, 전역 모드는 옵션 표를 따른다.

- npm: `npm install`. 패키지 이름 없이 `--frozen-lockfile`이면 `npm ci`
  - 여기에 `--lockfile-only`를 더하면 `npm ci --dry-run --ignore-scripts`를 실행해 `node_modules`를 바꾸지 않고 lockfile만 검사함
  - 패키지 이름이 있으면 `npm install`
- pnpm: `pnpm install`, 패키지 이름이 있으면 `pnpm add`
- Yarn Classic, Yarn Modern: `yarn install`, 패키지 이름이 있으면 `yarn add`
- Bun: `bun install`, 패키지 이름이 있으면 `bun add`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `-P, --prod` | O | O | O | 패키지 이름 있을 때 | O | Yarn Modern은 install 모드에서 경고만 함 |
| `-D, --dev` | O | O | O | 패키지 이름 있을 때 | O | |
| `--no-optional` | O | O | O | X | O | |
| `--frozen-lockfile` | 패키지 이름 없을 때 | 패키지 이름 없을 때 | O | 패키지 이름 없을 때 | O | |
| `--no-frozen-lockfile` | 패키지 이름 없을 때 | 패키지 이름 없을 때 | 패키지 이름 없을 때 | 패키지 이름 없을 때 | O | |
| `--lockfile-only` | O | O | X | 3+ | O | `--frozen-lockfile`과 함께면 npm 11.16.0+ |
| `--prefer-offline` | O | O | O | X | 1.4.1+ | |
| `--offline` | O | O | O | X | 1.4.1+ | |
| `-f, --force` | `--frozen-lockfile` 없을 때 | O | O | X | O | npm은 CI 모드에서 무시 |
| `--ignore-scripts` | O | O | O | 2.4+ | O | Yarn Modern에서는 lockfile-only 모드가 우선 |
| `--no-lockfile` | `--frozen-lockfile` 없을 때 | O | O | X | X | npm은 CI 모드에서 무시 |
| `--fix-lockfile` | X | O | X | 4+ | X | |
| `--shamefully-hoist` | X | O | X | X | X | |
| `--resolution-only` | X | O | X | X | X | |
| `--silent` | O | O | O | X | O | |
| `--filter <pattern>` | 7.14.0+ | O | X | O | install은 O, add는 1.4+ | |
| `-w, --workspace-root` | 8.1.0+ | O | 패키지 이름 있을 때 | X | X | |
| `-E, --save-exact` | O | O | O | O | O | |
| `--save-peer` | O | O | O | O | O | |
| `-O, --save-optional` | O | O | O | O | O | |
| `--save-catalog` | X | 10.12.0+ | X | X | 1.4+ | |
| `-g, --global` | O | O | O | O | O | |
| `--node <version>` | O | O | O | O | O | |
| `--concurrency <number>` | O | O | O | O | O | |

- 패키지 이름을 주면 `vp add`의 호환성 규칙이 적용됨
- npm 12는 git 의존성과 원격 tarball URL을 기본적으로 막음
  - 설치가 `EALLOWGIT`, `EALLOWREMOTE`로 실패할 수 있음
  - 의도한 소스일 때만 npm 프로젝트 설정의 `allow-git`, `allow-remote`로 허용함
- 의존성 빌드 스크립트 승인은 `vp pm approve-builds` 참고

## vp add

> 원문: https://viteplus.dev/guide/package-management/add

패키지를 프로젝트에 추가하고 매니페스트와 lockfile을 갱신한다.

```bash
vp add react
vp add -D typescript
vp add --save-peer react
vp add --filter web react
```

### 옵션

의존성 대상(prod, dev, peer, optional)은 한 번에 하나만 고른다. peer 의존성은 개발 의존성도 함께 기록하는지를 포함해 네이티브 매니저의 동작을 따른다.

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `-P, --save-prod` | dependencies에 저장(기본 대상) | 대상 하나만 선택 |
| `-D, --save-dev` | devDependencies에 저장 | 대상 하나만 선택 |
| `--save-peer` | 매니저의 peer 의존성 저장 동작 요청 | 대상 하나만 선택 |
| `-O, --save-optional` | optionalDependencies에 저장 | 대상 하나만 선택 |
| `-E, --save-exact` | 정확한 버전으로 저장 | |
| `--save-catalog-name <name>` | 이름 있는 catalog에 저장 | |
| `--save-catalog` | 기본 catalog에 저장 | |
| `--allow-build <names>` | 지정한 패키지의 postinstall 스크립트 실행 허용 | |
| `--ignore-scripts` | 라이프사이클 스크립트를 실행하지 않음 | |
| `--no-optional` | optionalDependencies를 설치하지 않음 | `--global`과 함께 못 씀 |
| `--frozen-lockfile` | lockfile 변경 금지 | `--global`과 함께 못 씀, 앞선 `--no-frozen-lockfile`을 덮어씀 |
| `--no-frozen-lockfile` | lockfile 갱신을 명시적으로 허용 | `--global`과 함께 못 씀, 앞선 `--frozen-lockfile`을 덮어씀 |
| `--lockfile-only` | 전체 설치 없이 lockfile만 갱신 | `--global`과 함께 못 씀 |
| `--prefer-offline` | 가능하면 캐시된 패키지 사용 | `--global`과 함께 못 씀 |
| `--offline` | 캐시에 있는 패키지만 사용 | `--global`과 함께 못 씀 |
| `-f, --force` | 강제 재설치 요청 | `--global`과 함께 못 씀 |
| `--no-lockfile` | lockfile을 읽거나 생성하지 않음 | `--global`과 함께 못 씀 |
| `--shamefully-hoist` | 평평한 `node_modules` 구조 생성 | `--global`과 함께 못 씀 |
| `--silent` | Vite+ 출력을 숨기고 네이티브 quiet 출력 요청 | `--global`과 함께 못 씀 |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트에 추가 | |
| `--workspace` | 의존성이 워크스페이스 안에 있어야 함 | |
| `-g, --global` | 전역 설치 | 전역 CLI 필요, 전역 패키지 저장소 사용 |
| `--node <version>` | 전역 설치에 쓸 Node.js 버전 | `--global` 필요 |
| `--concurrency <number>` | 병렬로 실행할 전역 설치 수 | `--global` 필요, 양의 정수 |

### 호환성

프로젝트 작업은 npm `npm install`, pnpm `pnpm add`, Yarn Classic과 Yarn Modern `yarn add`, Bun `bun add`로 변환된다.

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `-P, --save-prod` | O | O | O | O | O | Yarn과 Bun은 기존 항목을 그대로 둠 |
| `-D, --save-dev` | O | O | O | O | O | |
| `--save-peer` | O | O | O | O | O | |
| `-O, --save-optional` | O | O | O | O | O | |
| `-E, --save-exact` | O | O | O | O | O | |
| `--save-catalog-name <name>` | X | 10.12.0+ | X | X | 1.4+ | |
| `--save-catalog` | X | 10.12.0+ | X | X | 1.4+ | |
| `--allow-build <names>` | X | 10.4.0+ | X | X | X | |
| `--ignore-scripts` | O | O | O | 3+ | O | Yarn Modern에서는 lockfile-only 모드가 우선 |
| `--no-optional` | O | O | O | X | O | |
| `--frozen-lockfile` | X | X | O | X | O | |
| `--no-frozen-lockfile` | X | X | X | X | O | |
| `--lockfile-only` | O | O | X | 3+ | O | |
| `--prefer-offline` | O | O | O | X | 1.4.1+ | |
| `--offline` | O | O | O | X | 1.4.1+ | |
| `-f, --force` | O | O | O | X | O | |
| `--no-lockfile` | O | O | O | X | X | |
| `--shamefully-hoist` | X | O | X | X | X | |
| `--silent` | O | O | O | X | O | |
| `--filter <pattern>` | 7.14.0+ | O | X | O | 1.4+ | |
| `-w, --workspace-root` | 8.1.0+ | O | O | X | X | |
| `--workspace` | X | O | X | X | X | |
| `-g, --global` | O | O | O | O | O | |
| `--node <version>` | O | O | O | O | O | |
| `--concurrency <number>` | O | O | O | O | O | |

## vp remove

> 원문: https://viteplus.dev/guide/package-management/remove

프로젝트에서 의존성을 제거한다. 별칭은 `vp rm`, `vp un`, `vp uninstall`이다.

```bash
vp remove react
vp remove --filter web react
vp remove -g --dry-run typescript
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `-D, --save-dev` | pnpm에서 `devDependencies` 대상 | |
| `-O, --save-optional` | pnpm에서 `optionalDependencies` 대상 | |
| `-P, --save-prod` | pnpm에서 `dependencies` 대상 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트에서 제거 | |
| `-r, --recursive` | 모든 워크스페이스 패키지에서 재귀적으로 제거 | |
| `-g, --global` | 전역 패키지 제거 | 전역 CLI 필요, 전역 패키지 저장소 사용 |
| `--dry-run` | 실제로 제거하지 않고 미리보기 | `--global` 필요 |

### 호환성

프로젝트 작업은 npm `npm uninstall`, pnpm `pnpm remove`, Yarn Classic과 Yarn Modern `yarn remove`, Bun `bun remove`로 변환된다.

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `-D, --save-dev` | O | O | X | X | X | npm은 `dependencies`도 포함 |
| `-O, --save-optional` | O | O | X | X | X | npm은 `dependencies`도 포함 |
| `-P, --save-prod` | O | O | X | X | X | npm은 `devDependencies`도 포함 |
| `--filter <pattern>` | 7.14.0+ | O | 필터 하나만 | O | 1.4+ | |
| `-w, --workspace-root` | 8.1.0+ | O | X | X | X | |
| `-r, --recursive` | 8.1.0+ | O | X | O | X | npm은 워크스페이스 루트도 포함 |
| `-g, --global` | O | O | O | O | O | |
| `--dry-run` | O | O | O | O | O | |

## vp update

> 원문: https://viteplus.dev/guide/package-management/update

선택된 매니저의 업데이트 규칙으로 프로젝트 의존성을 업데이트한다. 별칭은 `vp up`이다.

```bash
vp update
vp update react
vp update --latest
vp update -g
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `-L, --latest` | semver 범위를 무시하고 최신 버전으로 업데이트 | 전역 모드에서는 기록된 버전 범위를 지움 |
| `-g, --global` | 전역 패키지 업데이트 | 전역 CLI 필요, 전역 패키지 저장소 사용 |
| `--concurrency <number>` | 병렬로 실행할 전역 업데이트 수 | `--global` 필요, 양의 정수 |
| `--reinstall-node-mismatch` | 다른 Node.js 버전으로 설치된 최신 전역 패키지를 재설치 | `--global` 필요 |
| `--ignore-node-mismatch` | 다른 Node.js 버전으로 설치된 최신 전역 패키지를 건너뜀 | `--global` 필요 |
| `-r, --recursive` | 모든 워크스페이스 패키지에서 재귀적으로 업데이트 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트 포함 | |
| `-D, --dev` | 개발 의존성 선택 | |
| `-P, --prod` | 프로덕션 의존성 선택 | |
| `-i, --interactive` | 대화형 모드 | |
| `--no-optional` | optionalDependencies 제외 | |
| `--no-save` | `package.json`의 의존성 범위를 갱신하지 않음 | |
| `--workspace` | 워크스페이스에 있는 의존성만 업데이트 | |

### 호환성

프로젝트 작업은 npm `npm update`, pnpm `pnpm update`, Yarn Classic `yarn upgrade` 또는 `yarn upgrade-interactive`, Yarn Modern `yarn up`, Bun `bun update`로 변환된다.

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `-L, --latest` | 전역 모드만 | O | O | O | O |
| `-g, --global` | O | O | O | O | O |
| `--concurrency <number>` | O | O | O | O | O |
| `--reinstall-node-mismatch` | O | O | O | O | O |
| `--ignore-node-mismatch` | O | O | O | O | O |
| `-r, --recursive` | 8.1.0+ | O | X | O | 1.4+ |
| `--filter <pattern>` | 7.14.0+ | O | 필터 하나만 | X | 1.4+ |
| `-w, --workspace-root` | 8.1.0+ | O | X | X | X |
| `-D, --dev` | O | O | X | X | 1.4+ |
| `-P, --prod` | 7+ | O | O | X | 1.4+ |
| `-i, --interactive` | X | O | O | O | O |
| `--no-optional` | O | O | O | X | 1.4+ |
| `--no-save` | O | O | X | `--latest` 없는 `--recursive` | O |
| `--workspace` | X | O | X | X | X |

- npm에서 의존성의 선언 범위를 바꾸려면 새 버전 지정과 함께 `vp add`를 사용함
- Yarn Modern은 프로젝트 전체 업데이트 방식을 따름
  - `--latest` 없는 재귀 모드는 매니페스트를 다시 쓰지 않고 기존 범위를 재해석함
  - `--latest`와 함께 쓰면 일반 `yarn up`을 사용함
- Yarn 3 이상에서 인자 없는 `vp update`는 `vp update -r`과 같음. `--` 뒤에 네이티브 인자를 넘기면 이 기본 동작이 꺼짐

## vp dedupe

> 원문: https://viteplus.dev/guide/package-management/dedupe

선택된 패키지 매니저로 중복된 의존성 항목을 줄인다.

```bash
vp dedupe
vp dedupe --check
```

| 옵션 | 설명 |
| --- | --- |
| `--check` | 중복 제거 시 변경이 생기는지 검사 |

- npm: `npm dedupe`
- pnpm: `pnpm dedupe`
- Yarn Classic: 대체 동작으로 `yarn install`
- Yarn Modern: `yarn dedupe`
- Bun: 1.4 이상은 `bun dedupe`, 이전 버전은 대체 동작으로 `bun install`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `--check` | O | O | X | O | 1.4+ |

대체 동작으로 실행하는 install은 읽기 전용 검사가 아니다. 지원하지 않는 `--check` 요청은 대체 동작이 실행되기 전에 실패한다.

## vp outdated

> 원문: https://viteplus.dev/guide/package-management/outdated

새 버전이 나온 의존성을 확인한다.

```bash
vp outdated
vp outdated react
vp outdated --format json
vp outdated -g
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `--long` | 확장 정보 표시 | |
| `--format <table\|list\|json>` | 출력 형식 선택 | |
| `-r, --recursive` | 모든 워크스페이스에서 재귀적으로 검사 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트 포함 | |
| `-P, --prod` | 프로덕션, optional 의존성만 | |
| `-D, --dev` | 개발 의존성 포함 | |
| `--no-optional` | optional 의존성 제외 | |
| `--compatible` | 호환 범위 안의 버전만 표시 | |
| `--sort-by <field>` | 필드 기준 정렬 | |
| `-g, --global` | 전역 설치 패키지 검사 | 전역 CLI 필요, 전역 패키지 저장소 사용 |
| `--concurrency <number>` | 병렬로 실행할 전역 검사 수 | `--global` 필요, 양의 정수 |

### 호환성

프로젝트 작업은 npm `npm outdated`, pnpm `pnpm outdated`, Yarn Classic `yarn outdated`, Bun `bun outdated`로 변환된다. Yarn Modern은 대안으로 `yarn upgrade-interactive`를 실행한다.

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `--long` | O | O | X | X | X | |
| `--format <table\|list\|json>` | table, list, json | table, list, json | table, json | X | X | |
| `-r, --recursive` | 7.14.0+ | O | X | X | O | npm은 `--workspaces`로 워크스페이스를 검사하며, 전이 의존성 검사가 아님 |
| `--filter <pattern>` | 7.14.0+ | O | X | X | O | |
| `-w, --workspace-root` | 8.1.0+ | O | X | X | X | |
| `-P, --prod` | 7+ | O | X | X | O | |
| `-D, --dev` | O | O | X | X | X | |
| `--no-optional` | 7+ | O | X | X | O | |
| `--compatible` | X | O | X | X | X | |
| `--sort-by <field>` | X | O | X | X | X | |
| `-g, --global` | O | O | O | O | O | |
| `--concurrency <number>` | O | O | O | O | O | |

- Yarn Modern은 위치 인자로 준 패키지 이름을 전달하지 않음
  - 대화형 업데이터는 읽기 전용 조회와 달리 의존성을 바꿀 수 있음
- 네이티브 출력과 종료 코드는 매니저마다 다름. 0이 아닌 종료 코드는 레지스트리 조회 실패가 아니라 오래된 의존성이 있다는 뜻일 수 있음

## vp list

> 원문: https://viteplus.dev/guide/package-management/list

설치된 의존성을 나열한다. 별칭은 `vp ls`다. 이 최상위 명령은 전역 CLI가 필요하며, 전역 CLI와 프로젝트 로컬 CLI 모두 `vp pm list`, `vp pm ls`는 받는다.

```bash
vp list
vp list react --depth 2
vp list --json
vp list -g
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `--depth <depth>` | 의존성 트리 최대 깊이 | |
| `--json` | 네이티브 JSON 출력 요청 | 네이티브 스키마 유지 |
| `--long` | 확장 정보 표시 | |
| `--parseable` | 파싱 가능한 출력 형식 | |
| `-P, --prod` | 프로덕션 의존성만 | |
| `-D, --dev` | 개발 의존성 포함 | |
| `--no-optional` | optional 의존성 제외 | |
| `--exclude-peers` | peer 의존성 제외 | |
| `--only-projects` | 프로젝트 패키지만 표시 | |
| `--find-by <finder_name>` | finder 함수 사용 | |
| `-r, --recursive` | 모든 워크스페이스에 걸쳐 나열 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-g, --global` | 전역 패키지 나열 | 전역 CLI 필요, 전역 패키지 저장소 사용 |

### 호환성

- npm: `npm list`
- pnpm: `pnpm list`
- Yarn Classic: `yarn list`
- Yarn Modern: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
- Bun: `bun pm ls`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `--depth <depth>` | O | O | O | X | X | |
| `--json` | O | O | O | X | X | |
| `--long` | O | O | X | X | X | |
| `--parseable` | O | O | X | X | X | |
| `-P, --prod` | O | O | O | X | X | npm 6은 `--production`을 쓰며 peer 의존성도 제외함 |
| `-D, --dev` | O | O | O | X | X | |
| `--no-optional` | 7+ | O | X | X | X | |
| `--exclude-peers` | 7+ | O | X | X | X | |
| `--only-projects` | X | O | X | X | X | |
| `--find-by <finder_name>` | X | 10.16.0+ | X | X | X | |
| `-r, --recursive` | 7.14.0+ | O | X | X | X | |
| `--filter <pattern>` | 7.14.0+ | O | X | X | X | |
| `-g, --global` | O | O | O | O | O | |

결과는 설치된 패키지를 보여 줄 뿐 Vite+에 번들된 도구는 포함하지 않는다. 번들된 Vite, Rolldown, Oxc 등 도구 버전은 `vp toolchain [tool]`로 확인한다.

## vp why

> 원문: https://viteplus.dev/guide/package-management/why

의존성이 설치된 이유를 설명한다. 별칭은 `vp explain`이다.

```bash
vp why react
vp why react --json
vp why react --filter web
```

### 옵션

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `--json` | 네이티브 JSON 출력 요청 | 네이티브 스키마 유지 |
| `--long` | 확장 정보 표시 | |
| `--parseable` | 파싱 가능한 출력 | |
| `-r, --recursive` | 모든 워크스페이스에서 재귀적으로 검사 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |
| `-w, --workspace-root` | 워크스페이스 루트에서 검사 | |
| `-P, --prod` | 프로덕션 의존성만 | |
| `-D, --dev` | 개발 의존성만 | |
| `--depth <depth>` | 트리 깊이 제한 | |
| `--no-optional` | optional 의존성 제외 | |
| `--exclude-peers` | peer 의존성 제외 | |
| `--find-by <finder_name>` | `.pnpmfile.cjs`에 정의한 finder 함수 사용 | |

### 호환성

- npm: `npm explain`
- pnpm: `pnpm why`
- Yarn Classic, Yarn Modern: `yarn why`. 패키지 이름이 여럿이면 경고하고 첫 번째만 검사함
- Bun: `bun why`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `--json` | O | O | O | O | X | |
| `--long` | X | O | X | X | X | |
| `--parseable` | X | O | X | X | X | |
| `-r, --recursive` | 7.14.0+ | O | X | O | X | |
| `--filter <pattern>` | 7.14.0+ | O | X | X | X | |
| `-w, --workspace-root` | X | O | X | X | X | |
| `-P, --prod` | X | O | X | X | X | |
| `-D, --dev` | X | O | X | X | X | |
| `--depth <depth>` | X | O | X | X | O | |
| `--no-optional` | X | O | X | X | X | |
| `--exclude-peers` | X | O | X | O | X | Yarn Modern은 기본적으로 peer 포함 |
| `--find-by <finder_name>` | X | 10.16.0+ | X | X | X | |

의존성 그래프에는 Vite+가 번들하거나 컴파일한 도구가 없다. 요청한 패키지를 Vite+도 제공하면 읽기 쉽도록 힌트를 함께 보여 주며, 번들된 도구는 `vp toolchain [tool]`로 확인한다.

## vp info

> 원문: https://viteplus.dev/guide/package-management/info

레지스트리에서 패키지 메타데이터를 읽는다. 별칭은 `vp view`, `vp show`, `vp pm view`, `vp pm info`, `vp pm show`다.

```bash
vp info react
vp info react versions --json
vp info react@19 dist.tarball
```

- 패키지 이름(버전은 선택)과 그 뒤에 선택적으로 필드 이름을 줌
- 옵션은 `--json`(네이티브 JSON 출력 요청, 네이티브 스키마 유지) 하나이며 모든 매니저가 지원함
- 변환 대상
  - npm: `npm view`
  - pnpm: `pnpm view`
  - Yarn Classic: `yarn info`
  - Yarn Modern: `yarn npm info`. 요청한 필드는 `--fields`로 전달함
  - Bun: `bun info`
- 로컬 의존성 트리가 아니라 레지스트리 메타데이터를 조회함. 설치된 패키지는 `vp list`나 `vp why`로 확인함

## vp link

> 원문: https://viteplus.dev/guide/package-management/link

선택된 패키지 매니저로 로컬 개발용 링크를 만든다. 별칭은 `vp ln`이다.

```bash
vp link ../my-library
```

- 선택적인 패키지 이름이나 디렉터리를 매니저에 그대로 넘기며, 명령 전용 옵션은 없음
- 변환 대상: npm `npm link`, pnpm `pnpm link`, Yarn Classic과 Yarn Modern `yarn link`, Bun `bun link`
- 디렉터리, 패키지 이름, 인자 생략의 의미는 각 매니저의 네이티브 링크 방식을 따름
  - 특히 Yarn 2 이상은 Yarn Classic의 패키지 등록 방식과 다르게 프로젝트를 링크함
- 이 링크는 Vite+ 전역 패키지 저장소를 쓰지 않으며 `vp list -g`에 나오지 않음. 제거는 `vp unlink`로 함

## vp unlink

> 원문: https://viteplus.dev/guide/package-management/unlink

로컬 개발용으로 만든 네이티브 패키지 매니저 링크를 제거한다.

```bash
vp unlink my-library
```

| 옵션 | 설명 |
| --- | --- |
| `-r, --recursive` | 모든 워크스페이스 패키지에서 링크 해제 |

- 선택적인 패키지 이름이나 디렉터리를 매니저에 넘김
- 변환 대상
  - npm: `npm unlink`
  - pnpm: `pnpm unlink`
  - Yarn Classic: `yarn unlink`
  - Yarn Modern: 3 이상은 `yarn unlink`, 이전 버전은 경고 후 건너뜀
  - Bun: `bun unlink`

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- |
| `-r, --recursive` | 8.1.0+ | O | X | 3+ | X | npm은 워크스페이스 루트도 포함 |

인자 처리와 매니페스트 갱신 동작은 네이티브 매니저를 따른다. Vite+ 전역 저장소의 패키지는 제거하지 않는다.

## vp rebuild

> 원문: https://viteplus.dev/guide/package-management/rebuild

설치된 패키지를 다시 빌드한다. Node.js 버전을 바꾼 뒤나 네이티브 애드온을 다시 컴파일해야 할 때 쓴다. 이 최상위 명령은 전역 CLI가 필요하며, 전역 CLI와 프로젝트 로컬 CLI 모두 `vp pm rebuild`와 별칭 `vp pm rb`는 받는다.

```bash
vp rebuild
vp rebuild better-sqlite3 sharp
vp rebuild -- --update-binary
```

- 패키지 이름을 주면 그 패키지만, 생략하면 전체를 다시 빌드함. 추가 Vite+ 옵션은 없음
- 변환 대상
  - npm: `npm rebuild`
  - pnpm: `pnpm rebuild`
  - Yarn Modern: `yarn rebuild`
  - Yarn Classic, Bun: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
- pnpm 10 이상에서 인자 없는 rebuild는 빌드 스크립트 승인을 따름
  - 패키지 이름을 명시하면 승인 단계를 우회하므로, 스크립트를 신뢰하는 패키지만 지정해야 함
- npm 12에서는 의존성 스크립트를 승인해도 정책만 기록되고, 이전 설치에서 건너뛴 스크립트는 실행되지 않음. 승인 후 해당 패키지를 rebuild해야 함

## 전달 명령: 설치와 정리

### vp pm ci

> 원문: https://viteplus.dev/guide/package-management/ci

CI용으로 frozen lockfile 설치를 한다. 추가 Vite+ 옵션은 없으며, 변환되는 Vite+ 옵션이 필요하면 `vp install --frozen-lockfile`을 쓴다.

```bash
vp pm ci
vp pm ci -- --ignore-scripts
```

| 매니저 | 실행 명령 |
| --- | --- |
| npm | `npm ci` |
| pnpm | `pnpm install --frozen-lockfile` |
| Yarn Classic | `yarn install --frozen-lockfile` |
| Yarn Modern | `yarn install --immutable` |
| Bun | `bun install --frozen-lockfile` |

설치 정리와 lockfile 검증은 네이티브 매니저가 결정한다. frozen lockfile 요청 외에 모든 매니저를 `npm ci`처럼 동작하게 만들지는 않는다.

### vp pm prune

> 원문: https://viteplus.dev/guide/package-management/prune

불필요하게 설치된 패키지를 제거한다.

```bash
vp pm prune
vp pm prune --prod
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- | --- |
| `--prod` | devDependencies 제거 | O | O | X | X | 1.4+ |
| `--no-optional` | optional 의존성 제거 | 7+ | O | X | X | 1.4+ |

- 변환 대상: npm `npm prune`, pnpm `pnpm prune`, Bun 1.4 이상 `bun prune`(이전 버전은 경고 후 건너뜀)
- Yarn Classic, Yarn Modern은 해당 명령이 없어 경고 후 작업 없이 성공 종료함
- npm 7 이상은 선택 플래그를 `--omit=dev`, `--omit=optional`로 변환함
- npm 6은 `--prod`를 `--production`으로 바꾸고 `--no-optional`은 지원하지 않음
- Bun은 `--prod`를 `--production`으로 변환함
- Yarn과 이전 Bun은 네이티브 prune 명령 대신 설치 과정에서 불필요한 패키지를 제거함

## 전달 명령: 조사와 진단

### vp pm licenses

> 원문: https://viteplus.dev/guide/package-management/licenses

설치된 의존성의 라이선스를 나열한다.

```bash
vp pm licenses list
vp pm licenses list --json
```

- 지원하는 하위 명령은 `list`(별칭 `ls`)뿐임
- `--json`은 매니저의 네이티브 JSON 출력을 요청하며, Vite+가 공통 스키마로 정규화하지 않음
- 변환 대상
  - pnpm: 7.17.0 이상은 `pnpm licenses list`, 이전 버전은 경고 후 건너뜀
  - Yarn Classic: `yarn licenses list`
  - Bun: 1.4.0 이상은 `bun pm licenses`, 이전 버전은 경고 후 건너뜀
  - npm, Yarn Modern: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
- `--json` 지원: pnpm 7.17.0+, Yarn Classic, Bun 1.4.0+

pnpm 프로젝트에서는 네이티브 옵션을 다음처럼 넘길 수 있다.

```bash
vp pm licenses list -- --prod --long
```

### vp pm search

> 원문: https://viteplus.dev/guide/package-management/search

패키지 레지스트리를 검색한다. 검색어가 하나 이상 필요하다.

```bash
vp pm search vite plugin
vp pm search typescript --json
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- | --- |
| `--json` | 네이티브 JSON 출력 요청(네이티브 스키마 유지) | O | O | O | O | O |
| `--long` | 확장 정보 표시 | O | 11 미만 | O | O | O |
| `--registry <url>` | 레지스트리 선택 | O | O | O | O | O |

- npm은 `npm search`, pnpm 11 이상은 `pnpm search`(이전 버전은 `npm search`로 대체)
- Yarn Classic, Yarn Modern, Bun은 `npm search`로 대체함
- 레지스트리 설정과 출력은 실제로 실행되는 명령을 따름

### vp pm audit

> 원문: https://viteplus.dev/guide/package-management/audit

알려진 취약점이 있는지 의존성을 감사한다.

```bash
vp pm audit
vp pm audit --json
vp pm audit --production --level high
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- | --- |
| `--fix` | 취약점 자동 수정 요청 | O | O | X | X | 1.4+ |
| `--json` | 네이티브 JSON 출력 요청(네이티브 스키마 유지) | O | O | O | O | O |
| `--level <level>` | 보고할 최소 취약점 수준 | O | O | O | O | O |
| `--production` | 프로덕션 의존성만 감사 | O | O | O | O | 1.2.21+ |

- 변환 대상
  - npm: `npm audit` 또는 `npm audit fix`
  - pnpm: `pnpm audit`
  - Yarn Classic: `yarn audit`
  - Yarn Modern: 2.4 이상은 `yarn npm audit`, 이전 버전은 경고 후 건너뜀
  - Bun: `bun audit` 또는 `bun audit fix`
- 취약점 출력과 실패 기준은 네이티브 매니저의 의미를 유지함

### vp pm fund

> 원문: https://viteplus.dev/guide/package-management/fund

설치된 의존성의 후원 정보를 보여 준다.

```bash
vp pm fund
vp pm fund --json
```

- 옵션은 `--json`(네이티브 JSON 출력 요청) 하나이며 모든 매니저에서 지원함
- npm은 `npm fund`를 실행하고, pnpm, Yarn Classic, Yarn Modern, Bun은 `npm fund`로 대체함
- Bun은 대체 실행 경고를 출력하며, 결과는 npm이 보는 설치 의존성 기준임

### vp pm ping

> 원문: https://viteplus.dev/guide/package-management/ping

패키지 레지스트리와의 연결을 확인한다.

```bash
vp pm ping
vp pm ping --registry https://registry.npmjs.org
```

- 옵션은 `--registry <url>`(레지스트리 선택) 하나이며 모든 매니저에서 지원함
- npm은 `npm ping`, pnpm 11 이상은 `pnpm ping`(이전 버전은 `npm ping`으로 대체), Yarn Classic, Yarn Modern, Bun은 `npm ping`으로 대체함
- 레지스트리 설정, 출력, 종료 코드는 실제로 실행되는 명령을 따름
- 연결이 아니라 인증된 계정을 확인하려면 `vp pm whoami`를 사용함

## 전달 명령: 로컬 개발

### vp pm approve-builds

> 원문: https://viteplus.dev/guide/package-management/approve-builds

선택된 매니저의 신뢰 정책에 따라 의존성 라이프사이클 스크립트를 승인한다. install 스크립트를 실제로 실행할 의도가 있는 패키지만 승인해야 한다.

```bash
vp pm approve-builds
vp pm approve-builds sharp
vp pm approve-builds '!untrusted-package'
vp pm approve-builds --all
```

- 승인할 패키지를 나열하고, 지원되는 경우 이름 앞에 `!`를 붙이면 거부를 요청함
- 셸 히스토리 확장을 피하려면 거부 인자를 따옴표로 감쌈

| 옵션 | 설명 | 비고 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `--all` | 빌드 스크립트 승인을 기다리는 모든 패키지 승인 | 패키지 이름(`--` 뒤 포함)과 함께 못 씀 | 11.16.0+ | 10.32.0+ | X | X | O |

- 변환 대상
  - npm: 11.16 이상은 `npm approve-scripts`, 거부는 `npm deny-scripts`. 이전 버전은 경고 후 건너뜀
  - pnpm: 10.1 이상은 `pnpm approve-builds`, 이전 버전은 경고 후 건너뜀
  - Yarn Classic, Yarn Modern: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
  - Bun: 이름을 지정했거나 `--all`이면 `bun pm trust`
- 패키지 이름이 없을 때
  - pnpm은 대화형 흐름을 엶
  - npm은 `--allow-scripts-pending`으로 대기 중인 패키지를 나열함
  - Bun은 대화형 선택기를 열지 않으므로 `bun pm untrusted`로 대기 패키지를 확인한 뒤 신뢰할 패키지를 지정함
- `!` 거부 인자는 pnpm 11 이상 또는 npm 11.16 이상이 필요함
  - npm은 승인과 거부를 따로 호출해야 함
  - Bun은 거부 목록 대신 `trustedDependencies`를 쓰므로 거부 항목을 경고와 함께 건너뜀
- Yarn Modern은 `enableScripts: false`를 설정하고 `dependenciesMeta`로 신뢰할 패키지를 명시적으로 허용함

#### npm 빌드 스크립트 정책

- npm 12는 `package.json`의 `allowScripts`를 강제함
  - 정책에 포함되지 않은 의존성 install 스크립트는 암묵적 네이티브 빌드를 포함해 건너뜀
  - 승인은 정책만 갱신하고 이전에 건너뛴 스크립트를 실행하지 않으므로, 이어서 `vp pm rebuild <package>`를 실행해야 함
- npm 11.16부터 11.x까지는 정책이 권고 수준이라 스크립트는 그대로 실행되고, 검토되지 않은 패키지에 대해 경고만 함

### vp pm patch

> 원문: https://viteplus.dev/guide/package-management/patch

설치된 의존성을 로컬에서 패치할 수 있게 준비한다. 네이티브 매니저가 알려 준 위치에서 패키지를 고친 뒤 `vp pm patch-commit`으로 패치를 저장한다.

```bash
vp pm patch my-dependency@1.0.0
```

- 패키지 지정이 필수이며 추가 Vite+ 옵션은 없음
- 변환 대상
  - npm: 12 이상은 `npm patch add`, 이전 버전은 경고 후 건너뜀
  - pnpm: 7.4 이상은 `pnpm patch`, 이전 버전은 경고 후 건너뜀
  - Yarn Classic: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
  - Yarn Modern: `yarn patch`
  - Bun: `bun patch`
- 편집 위치와 패치 저장 형식은 네이티브 매니저 세부 사항이며, Vite+가 매니저 간 패치를 변환하지 않음

### vp pm patch-commit

> 원문: https://viteplus.dev/guide/package-management/patch-commit

`vp pm patch`로 준비해 수정한 내용을 의존성 패치로 저장한다.

```bash
vp pm patch-commit /path/to/edited-package
```

- 매니저의 patch 흐름에서 받은 편집 디렉터리를 넘기며, 추가 Vite+ 옵션은 없음
- 변환 대상
  - npm: 12 이상은 `npm patch commit`, 이전 버전은 경고 후 건너뜀
  - pnpm: 7.4 이상은 `pnpm patch-commit`, 이전 버전은 경고 후 건너뜀
  - Yarn Classic: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
  - Yarn Modern: 3 이상은 `yarn patch-commit --save`, 이전 버전은 경고 후 건너뜀
  - Bun: `bun patch --commit`
- 생성된 패치와 매니저가 바꾼 매니페스트, lockfile 변경을 검토하고 커밋해야 함

## 전달 명령: 배포

### vp pm pack

> 원문: https://viteplus.dev/guide/package-management/pack

프로젝트에서 패키지 tarball을 만든다. tsdown으로 라이브러리를 빌드하는 `vp pack`과는 다른 명령이다.

```bash
vp pm pack
vp pm pack --pack-destination ./artifacts
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `-r, --recursive` | 모든 워크스페이스 패키지 pack | 7.9.0+ | 10.11.0+ | X | O | X | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택(반복 가능) | 7.9.0+ | 10.11.0+ | X | O | X | |
| `--out <out>` | tarball 출력 경로 | X | 10.0.0+ | O | O | O | |
| `--pack-destination <pack-destination>` | tarball 출력 디렉터리 | 7.18.0+ | O | X | X | O | npm에서는 Vite+가 디렉터리를 만들어 줌 |
| `--pack-gzip-level <pack-gzip-level>` | gzip 압축 수준(0~9) | X | 8.3.0+ | X | X | O | |
| `--json` | 네이티브 JSON 출력 요청 | O | 9.14.0+ | O | O | X | |

변환 대상은 npm `npm pack`, pnpm `pnpm pack`, Yarn Classic과 Yarn Modern `yarn pack`, Bun `bun pm pack`이다.

### vp pm version

> 원문: https://viteplus.dev/guide/package-management/version

패키지 매니저의 version 명령을 실행한다. `vp --version`이 보여 주는 Vite+ 버전이 아니라 패키지 버전을 관리한다.

```bash
vp pm version patch
vp pm version 2.0.0
```

- 버전 또는 `major`, `minor`, `patch` 같은 증가 방식을 넘김
  - 생략하면 매니저 기본 동작(정보 표시, 프롬프트, 방식 요구 등)을 그대로 따름
- 옵션은 `--json`(네이티브 JSON 출력 요청)이며 npm, pnpm, Yarn Classic만 지원함
- 변환 대상
  - npm `npm version`, pnpm `pnpm version`, Yarn Classic과 Yarn Modern `yarn version`
  - Bun: 1.2.18 이상은 `bun pm version`, 이전 버전은 명령 호출 전에 경고함
- Yarn Classic은 증가 방식을 `--patch` 같은 플래그로, 명시한 버전을 `--new-version <version>`으로 변환함. 다른 매니저는 네이티브 인자 문법을 유지함
- version 명령은 매니페스트와 lockfile을 수정하고 Git 커밋이나 태그를 만들 수 있으며, Vite+는 선택된 매니저의 동작을 그대로 둠

### vp pm publish

> 원문: https://viteplus.dev/guide/package-management/publish

패키지를 레지스트리에 배포한다. 지원하는 대상과 미리보기 옵션은 패키지 매니저에 따라 다르다.

```bash
vp pm publish --dry-run
vp pm publish --access public --tag next
vp pm publish ./package.tgz
```

| 옵션 | 설명 | 비고 |
| --- | --- | --- |
| `--dry-run` | 배포하지 않고 미리보기 | |
| `--tag <tag>` | 배포 태그 선택 | |
| `--access <public\|restricted>` | public 또는 restricted 접근 요청 | |
| `--otp <otp>` | 일회용 비밀번호 전달 | |
| `--no-git-checks` | git 검사 생략 | |
| `--publish-branch <branch>` | 배포할 브랜치 이름 지정 | |
| `--report-summary` | 배포 요약 저장 | |
| `--provenance` | provenance와 함께 배포 | 호환되는 배포 환경 필요 |
| `--force` | 네이티브 강제 배포 요청 | |
| `--json` | 네이티브 JSON 출력 요청 | 네이티브 스키마 유지 |
| `-r, --recursive` | 모든 워크스페이스 패키지 배포 | |
| `--filter <pattern>` | 패턴으로 워크스페이스 선택 | 반복 가능 |

- 변환 대상
  - npm `npm publish`, pnpm `pnpm publish`, Yarn Classic `yarn publish`, Bun `bun publish`
  - Yarn Modern: 활성 워크스페이스에 대해 `yarn npm publish`. tarball이나 폴더를 명시한 대상은 거부함

| 옵션 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `--dry-run` | 5.10.0+ | O | X | 4.9.3+ | O |
| `--tag <tag>` | O | O | O | O | O |
| `--access <public\|restricted>` | O | O | O | O | O |
| `--otp <otp>` | O | O | 1.12.1+ | 3.2.0+ | O |
| `--no-git-checks` | X | O | X | X | X |
| `--publish-branch <branch>` | X | O | X | X | X |
| `--report-summary` | X | O | X | X | X |
| `--provenance` | 9.5.0+ | O | X | 4.9.0+ | X |
| `--force` | O | O | X | X | X |
| `--json` | O | 11.0.0 미만 또는 11.0.7+ | O | 4.9.3+ | X |
| `-r, --recursive` | 7.13.0+ | O | X | X | X |
| `--filter <pattern>` | 7.13.0+ | O | X | X | X |

- Yarn 배포는 Yarn의 레지스트리 설정과 자격 증명을 사용함
  - 지원하지 않는 대상이나 워크스페이스 선택은 npm으로 넘어가지 않고 오류가 남
  - 네이티브 배포 실패를 npm으로 재시도하지 않음
- Vite+는 지원하지 않는 옵션을 네이티브 publish 실행 전에 거부함
  - Yarn Classic은 `--dry-run`을 무시하고 실제로 배포하거나, `--provenance`를 받고도 증명을 만들지 않을 수 있어 Yarn Classic에서는 두 옵션을 모두 거부함
- `--` 뒤 인자는 이 검사 없이 그대로 전달됨. 지원하지 않는 안전 옵션을 이렇게 넘기면 실제 배포나 provenance 없는 배포가 될 수 있음
- CI 업로드와 메인테이너 승인을 분리하려면 `vp pm stage`를 사용함

### vp pm stage

> 원문: https://viteplus.dev/guide/package-management/stage

스테이지 배포(staged publishing)로 패키지 업로드와 릴리스를 분리한다. CI 작업은 2FA 없이 스테이지 버전을 올리고, 메인테이너가 2FA가 있는 신뢰할 수 있는 기기에서 이를 승인하거나 거부한다.

```bash
vp pm stage publish --dry-run
vp pm stage publish
vp pm stage list
vp pm stage view <stage-id>
vp pm stage download <stage-id>
vp pm stage approve <stage-id>
vp pm stage reject <stage-id>
```

| 하위 명령 | 동작 | 옵션 |
| --- | --- | --- |
| `publish` | 패키지 업로드. tarball이나 폴더 대상을 선택적으로 받음 | `--tag <tag>`, `--access <public\|restricted>`, `--otp <otp>`, `--dry-run`, `--json`, `-r, --recursive`(배포 가능한 모든 워크스페이스 패키지), `--filter <pattern>`(반복 가능), `--provenance`(호환 배포 환경 필요), `--registry <url>` |
| `list` (별칭 `ls`) | 스테이지 버전 나열. 패키지 지정을 선택적으로 받음 | `--json`, `--registry <url>` |
| `view` | 스테이지 버전 조회. stage ID 필요 | `--json`, `--registry <url>` |
| `download` | 스테이지 tarball 다운로드. stage ID 필요 | `--registry <url>` |
| `approve` | 스테이지 버전을 실제 레지스트리로 승격. stage ID 필요 | `--otp <otp>`, `--registry <url>` |
| `reject` | 스테이지 버전 폐기. stage ID 필요 | `--otp <otp>`, `--registry <url>` |

호환성:

- 대체 경로를 포함한 모든 npm 경로는 npm 11.15 이상과 Node.js 22.14 이상이 필요함
- 하위 명령별 변환 대상

| 하위 명령 | npm (11.15+) | pnpm (11.3+) | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `publish` | `npm stage publish` | `pnpm stage publish` | npm 대체 | 4.16.0+ `yarn npm publish --staged`, 이전은 npm 대체. 명시 대상은 npm 대체 | npm 대체 |
| `list` | `npm stage list` | `pnpm stage list` | npm 대체 | 4.16.0+ `yarn npm stage list`, 이전은 npm 대체 | npm 대체 |
| `view` | `npm stage view` | `pnpm stage view` | npm 대체 | npm 대체 | npm 대체 |
| `download` | `npm stage download` | `pnpm stage download` | npm 대체 | npm 대체 | npm 대체 |
| `approve` | `npm stage approve` | `pnpm stage approve` | npm 대체 | 4.16.0+ `yarn npm stage approve`, 이전은 npm 대체 | npm 대체 |
| `reject` | `npm stage reject` | `pnpm stage reject` | npm 대체 | 4.16.0+ `yarn npm stage reject`, 이전은 npm 대체 | npm 대체 |

- npm, pnpm이 요구 버전보다 낮으면 경고 후 건너뜀
- 옵션은 대부분 모든 매니저에서 지원되며, 예외는 다음과 같음
  - `publish`의 `-r, --recursive`, `--filter`: npm, Yarn Classic, Bun은 대상이 없거나 `.`일 때만, Yarn Modern은 4.16 미만에서 대상이 없거나 `.`일 때만 지원함
  - `publish`의 `--registry`: Yarn Modern은 4.16 미만이거나 명시 대상이 있을 때만 지원함
  - `list`, `approve`, `reject`의 `--registry`: Yarn Modern은 4.16.0 미만에서만 지원함
  - 네이티브 Yarn 경로에서는 Yarn 레지스트리 설정을 사용함
- Yarn 대체 경로와 Bun은 npm을 호출하기 전에 경고함
- 이 명령은 Yarn의 버전 관리 staging 명령이나 Vite+의 스테이지 파일 검사(`vp staged`)와 관계없음
- 레지스트리 측 흐름은 npm staged publishing 문서(https://docs.npmjs.com/staged-publishing) 참고

### vp pm dist-tag

> 원문: https://viteplus.dev/guide/package-management/dist-tag

`my-package@next` 같은 이름을 배포된 버전에 연결하는 태그를 관리한다.

```bash
vp pm dist-tag list my-package
vp pm dist-tag add my-package@2.0.0 next
vp pm dist-tag rm my-package next
```

- `list [package]`: 태그 나열(별칭 `ls`)
- `add <package@version> <tag>`: 태그 지정
- `rm <package> <tag>`: 태그 제거
- 하위 명령에 추가 Vite+ 옵션이나 네이티브 전달 인자는 없음
- 태그를 바꾸면 이후 그 태그로 설치할 때 해석되는 버전이 바뀔 뿐, 배포된 버전이 삭제되지는 않음

| 하위 명령 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `list` | `npm dist-tag list` | 11+ `pnpm dist-tag list`, 이전은 npm 대체 | `yarn tag list` | `yarn npm tag list` | npm 대체 |
| `add` | `npm dist-tag add` | 11+ `pnpm dist-tag add`, 이전은 npm 대체 | `yarn tag add` | `yarn npm tag add` | npm 대체 |
| `rm` | `npm dist-tag rm` | 11+ `pnpm dist-tag rm`, 이전은 npm 대체 | `yarn tag rm` | `yarn npm tag rm` | npm 대체 |

네이티브 pnpm 경로에서는 `list`의 누락된 패키지를 채우거나, `add`의 버전 범위를 해석하거나, `latest` 제거 제한을 우회하지 않는다. pnpm이 요청을 검증하고 자체 오류를 반환한다.

### vp pm deprecate

> 원문: https://viteplus.dev/guide/package-management/deprecate

배포된 패키지 버전이나 버전 범위에 deprecation 메시지를 설정한다.

```bash
vp pm deprecate 'my-package@<2.0.0' 'Upgrade to version 2 or later'
```

- 패키지 지정과 메시지가 필수임
- deprecation은 사용자에게 경고할 뿐 패키지를 unpublish하지 않음
- 옵션: `--otp <otp>`(일회용 비밀번호), `--registry <url>`(레지스트리 선택). 모든 매니저에서 지원함
- npm은 `npm deprecate`, pnpm 11 이상은 `pnpm deprecate`(이전 버전은 npm 대체), Yarn Classic, Yarn Modern, Bun은 `npm deprecate`로 대체함
- Bun은 대체 실행 경고를 출력하며, 레지스트리 설정과 인증은 실제 실행 명령을 따름
- 빈 메시지는 그대로 전달됨. 네이티브 pnpm은 이를 거부하며, Vite+가 `undeprecate`로 바꾸지 않음

## 전달 명령: 레지스트리와 계정

### vp pm login

> 원문: https://viteplus.dev/guide/package-management/login

패키지 레지스트리에 인증한다. 별칭은 `vp pm adduser`다.

```bash
vp pm login
vp pm login --scope @my-org
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `--registry <url>` | 레지스트리 선택 | O | O | X | X | O | Yarn은 Yarn 설정에서 레지스트리 지정 |
| `--scope <scope>` | 로그인 스코프 | O | 11 미만 또는 11.2+ | X | O | O | |

- 변환 대상: npm `npm login`, pnpm 11 이상 `pnpm login`(이전 버전은 npm 대체), Yarn Classic `yarn login`, Yarn Modern `yarn npm login`, Bun은 npm 대체
- 인증 프롬프트와 자격 증명 저장은 네이티브 명령이 담당함
- pnpm login은 자격 증명을 npm에 복사하지 않으므로, 여전히 npm을 쓰는 명령은 별도 로그인이 필요할 수 있음

### vp pm logout

> 원문: https://viteplus.dev/guide/package-management/logout

패키지 레지스트리에서 로그아웃한다.

```bash
vp pm logout
vp pm logout --scope @my-org
```

| 옵션 | 설명 | npm | pnpm | Yarn Classic | Yarn Modern | Bun | 비고 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `--registry <url>` | 레지스트리 선택 | O | O | X | X | O | Yarn은 Yarn 설정에서 레지스트리 지정 |
| `--scope <scope>` | 로그아웃 스코프 | O | 11 미만 | X | O | O | |

- 변환 대상: npm `npm logout`, pnpm 11 이상 `pnpm logout`(이전 버전은 npm 대체), Yarn Classic `yarn logout`, Yarn Modern `yarn npm logout`, Bun은 npm 대체
- 자격 증명 제거와 토큰 무효화는 네이티브 매니저와 레지스트리를 따름
- 네이티브 pnpm logout은 npm logout을 실행하거나 추가 자격 증명 정리를 하지 않음

### vp pm whoami

> 원문: https://viteplus.dev/guide/package-management/whoami

레지스트리에 인증된 계정을 보여 준다.

```bash
vp pm whoami
vp pm whoami --registry https://registry.npmjs.org
```

- 옵션은 `--registry <url>`이며 npm, pnpm, Bun에서 지원함(Yarn Modern은 Yarn Modern 설정에서 레지스트리 지정)
- 변환 대상
  - npm: `npm whoami`
  - pnpm: 11 이상은 `pnpm whoami`, 이전 버전은 npm 대체
  - Yarn Classic: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
  - Yarn Modern: `yarn npm whoami`
  - Bun: `bun pm whoami`

### vp pm token

> 원문: https://viteplus.dev/guide/package-management/token

레지스트리 인증 토큰을 관리한다.

```bash
vp pm token list
vp pm token list --json
vp pm token revoke <token-id>
```

| 하위 명령 | 동작 | 옵션 |
| --- | --- | --- |
| `list` (별칭 `ls`) | 토큰 나열 | `--json`, `--registry <url>` |
| `create` | 새 토큰 생성 요청 | `--json`, `--registry <url>`, `--readonly`(읽기 전용 토큰), `--cidr <cidr>`(토큰을 제한할 CIDR 범위, 반복 가능) |
| `revoke <token-or-id>` | 토큰 폐기 | `--registry <url>` |

- 토큰은 비밀 값으로 다뤄야 함. 원본 토큰을 셸 히스토리에 남기지 않도록 폐기할 때는 토큰 ID를 쓰는 편이 좋음
- 토큰 생성과 지원 토큰 종류는 레지스트리의 현재 정책과 네이티브 매니저 버전에 달려 있음. `create`가 노출돼 있다고 레지스트리가 CLI 토큰 생성을 허용한다는 보장은 없음
- 모든 하위 명령은 npm에서 `npm token list/create/revoke`, pnpm 12.13 이상에서 `pnpm token list/create/revoke`(이전 버전은 npm 대체)로 실행되고, Yarn Classic, Yarn Modern, Bun은 npm으로 대체함. 옵션은 모든 매니저에서 지원함
- `revoke`는 토큰이나 ID 하나만 받음
- 인증, 비밀번호 프롬프트, 토큰 해석은 네이티브 명령을 따르며, Vite+가 토큰 종류나 출력 스키마를 정규화하지 않음

### vp pm owner

> 원문: https://viteplus.dev/guide/package-management/owner

패키지 소유자를 관리한다. 별칭은 `vp pm author`다.

```bash
vp pm owner list my-package
vp pm owner add alice my-package
vp pm owner rm alice my-package
```

- `list <package>`: 소유자 나열(별칭 `ls`)
- `add <user> <package>`: 소유권 부여
- `rm <user> <package>`: 소유권 제거
- 각 하위 명령은 `--otp <code>`를 받으며, `--` 뒤 추가 네이티브 인자는 받지 않음
- 소유권 변경은 레지스트리 권한에 영향을 줄 뿐, 로컬 매니페스트의 author 필드와는 무관함

| 하위 명령 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `list` | `npm owner list` | 11.1+ `pnpm owner list`, 이전은 npm 대체 | `yarn owner list` | npm 대체 | npm 대체 |
| `add` | `npm owner add` | 11.1+ `pnpm owner add`, 이전은 npm 대체 | `yarn owner add` | npm 대체 | npm 대체 |
| `rm` | `npm owner rm` | 11.1+ `pnpm owner rm`, 이전은 npm 대체 | `yarn owner remove` | npm 대체 | npm 대체 |

- `--otp`는 모든 매니저에서 지원하며 Yarn Classic은 1.12.1 이상이 필요함
- 네이티브 pnpm은 user보다 package를 먼저 받고, Yarn Classic은 user를 package 앞에 유지함
- Yarn Classic 1.22.22에서는 업스트림 버그로 제거가 실패할 수 있으며, Vite+는 npm으로 재시도하지 않음
- 레지스트리 자격 증명과 권한은 실제 실행 명령을 따름. 위에 노출되지 않은 옵션은 네이티브 명령을 직접 써야 함

### vp pm team

> 원문: https://viteplus.dev/guide/package-management/team

레지스트리 조직의 팀과 팀원을 관리한다.

```bash
vp pm team list my-org
vp pm team list my-org:developers --json
vp pm team create my-org:developers
vp pm team add my-org:developers alice
vp pm team rm my-org:developers alice
vp pm team destroy my-org:developers
```

- `create <scope:team>`: 팀 생성
- `destroy <scope:team>`: 팀 삭제
- `add <scope:team> <user>`: 팀원 추가
- `rm <scope:team> <user>`: 팀원 제거(별칭 `remove`)
- `list <scope[:team]>`: 조직의 팀 또는 팀의 팀원 나열(별칭 `ls`)
- 모든 하위 명령이 `--registry <url>`, `--otp <code>`, `--json`을 받음. JSON 출력은 네이티브 스키마를 유지하고, 인증된 계정이 할 수 있는 변경은 레지스트리 권한이 정함

호환성은 다섯 하위 명령이 같은 패턴을 따른다.

- npm: `npm team create/destroy/add/rm/ls`
- pnpm: 11.13.0 이상은 `pnpm team create/destroy/add/rm/ls`, 이전 버전은 npm 대체
- Yarn Classic: `yarn team create/destroy/add/remove/list`
  - `--otp`는 1.12.1 이상에서 지원하며, 이전 Yarn Classic은 `--otp`를 무시할 수 있으나 Vite+가 여기서 버전을 검사하지 않음
- Yarn Modern: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
- Bun: npm 대체
- npm으로 대체할 때는 경고를 출력함

## 전달 명령: 설정과 유지보수

### vp pm config

> 원문: https://viteplus.dev/guide/package-management/config

패키지 매니저 설정을 읽고 쓴다. 별칭은 `vp pm c`이며, 프로젝트 도구를 설정하는 `vp config`와는 다른 명령이다.

```bash
vp pm config list
vp pm config get registry
vp pm config set registry https://registry.npmjs.org --location project
vp pm config delete registry --location project
```

- 설정 키는 매니저마다 다름. 위 registry 예시는 npm, pnpm 키이며 Yarn 2 설정 키가 아님
- 하위 명령: `list`(설정 표시), `get <key>`(값 읽기), `set <key> <value>`(값 쓰기), `delete <key>`(값 제거)
- 여기서 `--global`은 설정 범위를 고르는 것이며 Vite+ 전역 패키지 저장소와 무관함
- `--` 뒤 추가 네이티브 인자는 받지 않음

| 옵션 | 설명 | 비고 | 적용 하위 명령 |
| --- | --- | --- | --- |
| `--json` | 네이티브 JSON 출력 요청 | 네이티브 스키마 유지 | `list`, `get`, `set` |
| `-g, --global` | 전역 설정 사용 | `--location`보다 우선 | 전체 |
| `--location <project\|user\|global>` | 설정 범위 선택 | | 전체 |

| 하위 명령 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `list` | `npm config list` | `pnpm config list` | `yarn config list` | `yarn config` | npm 대체 |
| `get` | `npm config get` | `pnpm config get` | `yarn config get` | `yarn config get` | npm 대체 |
| `set` | `npm config set` | `pnpm config set` | `yarn config set` | `yarn config set` | npm 대체 |
| `delete` | `npm config delete` | `pnpm config delete` | `yarn config delete` | `yarn config unset` | npm 대체 |

- `--json`, `-g`는 모든 매니저에서 지원함
- `--location`은 Yarn Classic만 `user`, `global`을 지원하고 나머지는 `project`, `user`, `global`을 모두 지원함
- `list`, `get` 같은 읽기는 병합된 설정을 유지함
- Bun은 `bunfig.toml`이 아니라 npm 설정을 사용함
- Yarn Classic의 user 쓰기는 네이티브 기본값을 따름

### vp pm pkg

> 원문: https://viteplus.dev/guide/package-management/pkg

매니페스트를 손으로 고치지 않고 `package.json` 필드를 읽고 수정한다.

```bash
vp pm pkg get name version
vp pm pkg set scripts.check='vp check'
vp pm pkg set private=true --json
vp pm pkg delete scripts.old
vp pm pkg fix
```

| 하위 명령 | 동작 | 옵션 |
| --- | --- | --- |
| `get [key...]` | 필드 읽기. 키가 없으면 매니페스트 전체 | `--json`: JSON 형식 출력(네이티브 스키마 유지) |
| `set <key=value...>` | 필드 쓰기 | `--json`: 값을 JSON으로 파싱해 boolean, 숫자, 배열, 객체를 문자열이 아닌 값으로 저장 |
| `delete <key...>` | 필드 제거 | 없음 |
| `fix` | 매니저에게 흔한 매니페스트 오류 수정을 요청 | 없음 |

- 필드 경로와 정규화는 네이티브 매니저를 따르며, 대괄호나 셸 특수 문자가 있는 경로는 따옴표로 감쌈
- 변환 대상
  - npm: 7.20.0 이상에서 `npm pkg get/set/delete`, `fix`는 9.8.0 이상에서 `npm pkg fix`
  - pnpm: 11.3.0 이상에서 `pnpm pkg get/set/delete/fix`
  - Bun: 1.2.19 이상에서 `bun pm pkg get/set/delete/fix`
  - Yarn Classic, Yarn Modern: 해당 명령이 없음. 경고 후 작업 없이 성공 종료함
- `--json`도 같은 버전 조건(npm 7.20.0+, pnpm 11.3.0+, Bun 1.2.19+)에서만 지원함
- 요구 버전보다 낮으면 경고 후 작업 없이 성공 종료하며, 지원하지 않는 매니저나 버전에 대한 npm 대체는 없음

### vp pm cache

> 원문: https://viteplus.dev/guide/package-management/cache

패키지 매니저의 다운로드 캐시나 저장소를 조회하거나 정리한다. 태스크 결과를 관리하는 `vp cache`와는 다른 명령이다.

```bash
vp pm cache dir
vp pm cache clean
```

- `dir`(별칭 `path`): 캐시나 저장소 위치 출력
- `clean`: 네이티브 캐시 정리 요청
- 다른 하위 명령은 경고 후 명령을 실행하지 않고 성공 종료하며, 추가 Vite+ 옵션은 없음

| 하위 명령 | npm | pnpm | Yarn Classic | Yarn Modern | Bun |
| --- | --- | --- | --- | --- | --- |
| `dir` | `npm config get cache` | `pnpm store path` | `yarn cache dir` | `yarn config get cacheFolder` | `bun pm cache` |
| `clean` | `npm cache clean` | `pnpm store prune` | `yarn cache clean` | `yarn cache clean` | `bun pm cache rm` |

- pnpm의 `clean`은 모든 내용을 지우지 않고 저장소를 prune함
- npm은 캐시 삭제에 보통 명시적인 네이티브 `--force`가 필요함. 이 예시는 npm 전용임

```bash
vp pm cache clean -- --force
```

Vite+는 별도의 `vp pm store` 명령을 제공하지 않는다.
