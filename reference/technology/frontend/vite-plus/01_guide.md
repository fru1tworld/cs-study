# Vite+ 가이드: 설치, 프로젝트 설정, 환경 관리

## 시작하기 (Getting Started)

> 원문: https://viteplus.dev/guide/

### 개요

Vite+는 웹 개발을 위한 통합 툴체인이자 진입점이다. Vite, Vitest, Oxlint, Oxfmt, Rolldown, tsdown, Vite Task를 하나의 `vite-plus` 패키지로 묶어 빠른 프론트엔드 툴체인을 제공한다.

- `vite-plus` 패키지: 프로젝트 로컬 `vp` CLI와 통합 툴체인을 담은 npm 패키지
- 전역 `vp` CLI: Node.js와 패키지 매니저를 관리하고, 여러 프로젝트에서 Vite+를 쉽게 쓰게 해 주는 독립 바이너리
- 두 CLI는 각각 독립적으로 사용할 수 있지만 함께 쓰는 것을 권장함
- 기존 Vite 프로젝트는 `vp migrate`로 Vite+로 옮기거나, 코딩 에이전트에게 공식 마이그레이션 프롬프트를 주어 옮길 수 있음
- 문서 첫 페이지에서 새 프로젝트 생성, 기존 프로젝트 마이그레이션, Vite+ 업그레이드용 AI 프롬프트를 복사할 수 있음

### `vp` 전역 설치

아래 명령은 전역 `vp` CLI를 설치한다. 한 프로젝트에서 프론트엔드 툴체인만 필요하면 대신 프로젝트 로컬 CLI를 설치하면 된다.

- macOS / Linux:

```bash
curl -fsSL https://vite.plus | bash
```

- Windows:

```powershell
irm https://vite.plus/ps1 | iex
```

- Windows에서는 `vp-setup.exe`(https://setup.viteplus.dev)를 내려받아 실행할 수도 있음
  - `vp-setup.exe`는 아직 코드 서명이 되어 있지 않아 브라우저가 경고를 띄울 수 있음. "..." → "Keep" → "Keep anyway"로 진행하고, SmartScreen이 막으면 "More info" → "Run anyway"를 누름
- 설치 스크립트와 `vp-setup.exe`는 `VP_VERSION`, `VP_HOME` 같은 환경 변수를 읽음
- 커스텀 XDG 디렉터리를 쓰는 Nushell 사용자는 설치 전에 Nushell 시작 요구사항을 확인해야 함(전역 CLI 절 참고)

설치 후 새 셸을 열고 다음을 실행한다.

```bash
vp help
```

> 참고: Vite+는 전역 Node.js 런타임과 패키지 매니저를 관리한다. 이 동작을 끄려면 `vp env off`를 실행한다. Vite+가 맞지 않으면 `vp implode`로 제거할 수 있다.

### 지원 플랫폼

사전 빌드 바이너리는 Node.js v24 플랫폼 지원 티어 기준으로 다음 플랫폼에 배포된다.

| 티어 | 플랫폼 |
| --- | --- |
| Tier 1 | Linux x64 glibc(`x86_64-unknown-linux-gnu`), Linux arm64 glibc(`aarch64-unknown-linux-gnu`), Windows x64(`x86_64-pc-windows-msvc`), macOS x64(`x86_64-apple-darwin`), macOS arm64(`aarch64-apple-darwin`) |
| Tier 2 | Windows arm64(`aarch64-pc-windows-msvc`) |
| Experimental | Linux x64 musl(`x86_64-unknown-linux-musl`) |
| Other | Linux arm64 musl(`aarch64-unknown-linux-musl`) |

- 플랫폼에 맞는 사전 빌드 바이너리가 없으면 설치가 오류로 실패함
- Alpine Linux(musl)에서는 Vite+ 사용 전에 `libstdc++`를 설치해야 함. 관리형 unofficial-builds Node.js 런타임이 GNU C++ 표준 라이브러리에 의존하기 때문임

```sh
apk add libstdc++
```

### 빠른 시작

전역 CLI가 설치되어 있으면 프로젝트를 만들고 의존성을 설치한 뒤 기본 명령을 바로 쓸 수 있다.

```bash
vp create  # 새 프로젝트 생성
vp install # 의존성 설치
vp dev     # 개발 서버 시작
vp check   # 포맷, 린트, 타입 체크
vp test    # JavaScript 테스트 실행
vp build   # 프로덕션 빌드
```

- `vp`만 단독으로 실행하면 대화형 커맨드 라인이 열림
- 로컬 전용 설정에서는 `pnpm exec vp check`처럼 패키지 매니저를 거쳐 같은 명령을 실행함

### 핵심 명령

Vite+는 프로젝트 시작부터 개발, 검사, 테스트, 프로덕션 빌드까지 프론트엔드 개발 주기 전체를 다룬다. 대부분의 명령은 두 배포판(전역/로컬) 모두에서 쓸 수 있고, 머신 수준 환경 관리와 자기 관리 명령만 전역 CLI가 필요하다.

- 프로젝트 설정
  - `vp create`: 새 앱, 패키지, 모노레포 생성
  - `vp migrate`: 기존 프로젝트를 Vite+로 이전
  - `vp install`: 올바른 패키지 매니저로 의존성 설치
  - `vp add`, `vp remove`, `vp update`, `vp dedupe`, `vp outdated`, `vp list`, `vp why`, `vp info`: 나머지 패키지 관리 작업
  - `vp link`, `vp unlink`, `vp rebuild`, `vp pm <command>`: 저수준 패키지 매니저 작업
- 프로젝트 툴체인
  - `vp check`: 포맷, 린트, 타입 체크를 함께 실행함
  - `vp lint`, `vp fmt`: 개별 검사를 직접 실행함
  - `vp test`: Vitest로 테스트 실행
  - `vp dev`: Vite 기반 개발 서버 시작
  - `vp build`: 앱 빌드, `vp preview`: 프로덕션 빌드를 로컬에서 미리 보기
  - `vp pack`: 라이브러리나 독립 실행 산출물 빌드
  - `vp toolchain`: 활성 프로젝트 툴체인 표시, `--global`로 전역 설치를 확인함
  - `vp run`: 캐싱과 함께 워크스페이스 전반의 태스크 실행
  - `vp cache clean`: 태스크 캐시 항목 삭제
  - `vp exec`: 로컬 프로젝트 바이너리 실행, `vp dlx`와 `vpx`: 패키지 바이너리를 내려받아 실행
  - `vp config`: Git 훅 디스패처 설치와 에이전트 통합 설정
  - `vp hooks`: Git 훅 디스패처 관리, `vp staged`: 스테이지된 파일 검사
- 전역 CLI
  - `vp env`: Node.js와 패키지 매니저 환경 관리, `vp node`: 해석된 환경으로 스크립트 실행
  - `vp upgrade`: 전역 `vp` 설치 자체를 업데이트
  - `vp implode`: 전역 `vp` 설치와 관련 Vite+ 데이터를 머신에서 제거

> 참고: `vp build`, `vp test`, `vp dev` 같은 사전 정의 명령은 내장 명령이라 바꿀 수 없다. `package.json`의 `scripts`에 있는 명령을 실행하려면 `vp run <command>`나 `vpr <command>`를 쓴다.

## Vite+를 쓰는 이유 (Why Vite+)

> 원문: https://viteplus.dev/guide/why

오늘날 JavaScript 생태계에서 개발하려면 Node.js 같은 런타임, pnpm 같은 패키지 매니저, 개발 서버, 린터, 포매터, 테스트 러너, 번들러, 태스크 러너, 그리고 계속 늘어나는 설정 파일이 필요하다. Vite는 아키텍처를 새로 설계해 프론트엔드 도구의 속도를 크게 높였다. Vite+는 같은 발상을 로컬 개발 워크플로의 나머지 부분에도 적용해 하나의 패키지로 통합한다.

### Vite+가 해결하려는 문제

JavaScript 도구 생태계는 파편화와 잦은 교체를 겪어 왔다. 웹 앱이 커질수록 도구의 성능, 복잡도, 불일치가 실제 병목이 된다.

- 팀마다 다른 도구 스택을 쓰는 조직에서 병목이 더 커짐
- 의존성 관리, 빌드 인프라, 코드 품질의 책임이 팀별로 흩어지고, 누구도 우선순위를 두고 맡지 않는 경우가 많음
- 그 결과 의존성이 어긋나고, 빌드가 느려지고, 코드 품질이 떨어짐. 나중에 고치려면 훨씬 큰 비용이 듦

### Vite+에 포함된 것

| 도구 | 역할 |
| --- | --- |
| Vite, Rolldown | 개발과 애플리케이션 빌드 |
| Vitest | 테스트 |
| Oxlint, Oxfmt | 린트와 포맷 |
| tsdown | 라이브러리 빌드, 독립 실행 파일 |
| Vite Task | 태스크 오케스트레이션 |

개발자는 `vp dev`, `vp check`, `vp test`, `vp build`로 이어지는 하나의 워크플로만 다루면 된다. 설정 부담이 줄고 성능이 좋아지며, 여러 프로젝트에서 같은 도구를 유지하기 쉬워진다.

### 기본적으로 빠르고 확장 가능함

- Vite, Rolldown, Oxc, Vitest, Vite Task 같은 최신 도구 위에 구축됨
- Rust를 사용해 일반 작업을 10배, 때로는 100배까지 빠르게 함
- 많은 Rust 기반 툴체인은 기존 도구와 호환되지 않거나 JavaScript로 확장할 수 없지만, Vite+는 NAPI-RS로 Rust와 JavaScript를 연결해 익숙하고 설정하기 쉬우며 확장 가능한 JavaScript 인터페이스를 제공함
- 툴체인을 통합한 것만으로도 빨라지는 부분이 있음. 타입 인식(type-aware) 린트 규칙은 린트 단계에서 전체 타입 체크가 필요한데, `vp check`는 포맷, 린트, 타입 체크를 한 번에 처리해 타입 인식 린트와 타입 체크를 따로 돌릴 때보다 정적 검사가 2배 빠름

### 완전한 오픈 소스

Vite+는 새 프레임워크나 폐쇄형 플랫폼이 아니라 완전한 오픈 소스다. 기존 Vite 생태계와 그 위에 구축된 React, Vue, Svelte 등의 프레임워크와 통합되고, pnpm, npm, yarn, Bun을 패키지 매니저로 쓸 수 있으며 Node.js 런타임을 대신 관리한다.

## 전역 CLI (Global CLI)

> 원문: https://viteplus.dev/guide/global-cli

### 개요

전역 CLI는 머신 수준의 런타임과 패키지 관리를 위한 독립 `vp` 바이너리다. Vite+ 툴체인을 포함하고, Node.js를 미리 설치할 필요가 없으며, 프로젝트에 `vite-plus`를 추가하지 않고도 쓸 수 있다. 다음 작업을 여러 프로젝트에서 하나의 명령으로 하고 싶을 때 선택한다.

- Node.js와 패키지 매니저 버전 관리
- 패키지 매니저 선택과 다운로드
- 의존성 설치와 패키지 바이너리 실행
- `package.json` 스크립트와 캐시되는 워크스페이스 태스크 실행
- 프로젝트마다 고정하지 않고 Vite+ 프론트엔드 툴체인 사용

전역 CLI를 설치한다고 프로젝트 로컬 패키지를 써야 하는 것은 아니다. 런타임 관리, 패키지 관리, 태스크 러너만 필요하면 그것만 쓸 수 있다.

### 설치

```bash
# macOS / Linux
curl -fsSL https://vite.plus | bash
```

```powershell
# Windows
irm https://vite.plus/ps1 | iex
```

- Windows에서는 `vp-setup.exe`를 내려받아 실행해도 됨
- macOS와 Linux는 Homebrew tap으로도 설치 가능함
- 방화벽이 아웃바운드 연결을 제한하면 아래 "네트워크 호스트"를 참고함
- 설치 프로그램은 기본적으로 Vite+ 저장소의 `.node-version`에 고정된 Node.js 버전으로 JavaScript 의존성을 설치함. 각 릴리스는 빌드 시점에 이 버전을 내장하고, CI 통합은 `VP_SETUP_NODE_VERSION`으로 호환되는 다른 버전을 고를 수 있음
- 설치 중 환경 관리를 켜면 Vite+는 Node.js와 npm, pnpm, Yarn, Bun 심(shim)에 대해 관리 모드를 기록함
  - 시스템 도구를 우선하려면 `vp env off`, 범위를 좁히려면 `vp env off node` 또는 `vp env off pm`을 실행함

### 설치 변수 (Installation Variables)

설치 스크립트(`install.sh`, `install.ps1`)와 Windows 독립 설치 프로그램(`vp-setup.exe`)이 읽는 변수다.

| 변수 | 용도 | 기본값 | 비고 |
| --- | --- | --- | --- |
| `VP_VERSION` | 설치할 버전 | `latest` | CLI 대응 플래그 `--version` |
| `VP_SETUP_NODE_VERSION` | 전역 CLI의 JavaScript 의존성 설치에 쓸 Node.js 버전 | 비어 있음 | `22.23.1`, `22`, `^22.18.0`, `lts`, `latest` 등 |
| `VP_SETUP_NODE_VERSION_FILE` | `VP_SETUP_NODE_VERSION`에서 해석된 정확한 버전을 기록할 출력 파일 | 없음(파일 미작성) | `setup-vp`가 자동 관리함 |
| `VP_SETUP_SKIP_INSTALL_LOCKFILE` | `1`이면 설치 lockfile 없이 의존성 해석 | 비어 있음 | 일시적 복구용 |
| `VP_HOME` | 단일 루트 레이아웃 고정 경로(절대 경로) | 없음 | 런타임에도 적용 |
| `VP_BIN_DIR` / `VP_DATA_DIR` / `VP_CACHE_DIR` | 분할 설치 고정용 내부 디렉터리 재정의 | 없음 | 세 개를 함께 설정해야 함 |
| `NPM_CONFIG_REGISTRY` | 커스텀 npm 레지스트리 URL | `https://registry.npmjs.org` | CLI 대응 플래그 `--registry` |
| `VP_LEGACY_INSTALLER_URL` | 오래된 바이너리용 폴백 스크립트 URL | `https://viteplus.dev/install-legacy.sh`(Windows는 `.ps1`) | |
| `VP_NODE_MANAGER` | 설치 중 Node.js 버전 매니저 설정 여부(`yes`/`no`) | 자동 감지 | CLI 대응 플래그 `--no-node-manager`(반전) |
| `VP_PM_MANAGER` | npm, pnpm, Yarn, Bun 네 패밀리의 관리 선호(`yes`/`no`) | 없음 | |
| `VP_NPM_MANAGER` / `VP_PNPM_MANAGER` / `VP_YARN_MANAGER` / `VP_BUN_MANAGER` | 패밀리별 관리 선호 | 없음 | `VP_PM_MANAGER`보다 우선함 |
| `VP_PR_VERSION` | PR 번호나 커밋 SHA의 프리뷰 빌드 설치 | 없음 | |

#### `VP_VERSION`

- Vite+ 0.2.x 이하는 분할 디렉터리 레이아웃을 지원하지 않아, 설치 프로그램은 이 릴리스를 항상 모놀리식 루트(`VP_HOME` 또는 `~/.vite-plus`)에 설치함. 새 머신에서도 같으며, 내려받은 바이너리를 확인해 안내를 출력함

```bash
# Unix
curl -fsSL https://vite.plus | VP_VERSION=1.2.3 bash
```

```powershell
# PowerShell
$env:VP_VERSION = "1.2.3"; irm https://vite.plus/ps1 | iex
```

#### `VP_SETUP_NODE_VERSION`

- `setup-vp` 같은 CI 통합이 프로젝트 런타임을 재사용하려고 이 변수를 설정함
- 정확한 버전, 버전 범위, 별칭(`lts`, `latest`)을 받으며 설치 프로그램이 한 번 정확한 버전으로 해석함
- 비어 있으면 시스템 우선 모드의 Homebrew 설정은 호환되는 시스템 Node.js를 우선하고, 그 밖에는 내장 버전을 씀. 프로젝트 파일, `VP_NODE_VERSION`, 세션 오버라이드, 사용자 기본값은 이 선택에 영향을 주지 않음
- 해석된 버전은 전역 CLI와 고정된 `pnpm`의 Node.js 요구사항을 모두 만족해야 하며, 아니면 내장 기본값을 씀. 잘못되었거나 해석할 수 없는 값은 오류를 냄
- 초기 의존성 설치에만 적용되고, 프로젝트 고정, 세션 오버라이드, 전역 기본값을 설정하지 않음. `vp upgrade`는 이 변수를 쓰지 않음

#### `VP_SETUP_NODE_VERSION_FILE`

- 의존성 설치가 성공한 뒤 `22.23.1` 같은 해석된 버전을 기록함
- 호환성 때문에 내장 기본값으로 설치했더라도 파일에는 요청한 버전의 해석 결과가 들어감
- `VP_SETUP_NODE_VERSION`이 비어 있거나 의존성 설치를 건너뛰면 파일을 쓰지 않음

#### `VP_SETUP_SKIP_INSTALL_LOCKFILE`

전역 CLI 설치나 `vp upgrade` 중 lockfile 관련 오류에서 복구할 때 `1`로 설정한다. 다른 값은 모두 공개된 설치 lockfile을 그대로 사용한다.

- 경고를 출력하고 설치 lockfile을 읽거나 복구하지 않고 의존성을 해석함
- 요청한 CLI 버전은 고정되지만 의존성 버전은 릴리스 lockfile과 달라질 수 있음
- 레지스트리, 인증, 프록시 설정은 유지되며, `vp install` 같은 프로젝트 설치에는 영향이 없음

```bash
# 번들 lockfile 없이 설치 재시도
curl -fsSL https://vite.plus | VP_SETUP_SKIP_INSTALL_LOCKFILE=1 bash

# 현재 설치된 버전을 포함해 업그레이드 재시도
VP_SETUP_SKIP_INSTALL_LOCKFILE=1 vp upgrade --force
```

```powershell
$env:VP_SETUP_SKIP_INSTALL_LOCKFILE = "1"
try {
  irm https://vite.plus/ps1 | iex
} finally {
  Remove-Item Env:VP_SETUP_SKIP_INSTALL_LOCKFILE
}
```

- 이 오버라이드는 일시적으로만 사용함. 영향을 받은 버전을 lockfile과 함께 다시 설치하려면 변수를 해제하고 `vp upgrade <version> --force`를 실행함

#### `VP_HOME`과 디렉터리 레이아웃

`VP_HOME`을 절대 경로로 설정하면 bin, data, cache, config, state를 모두 그 디렉터리 아래에 둔다. 설정하지 않으면 Unix의 `~/.vite-plus`나 Windows의 `%USERPROFILE%\.vite-plus`에 `current` 링크를 가진 기존 설치가 있을 때 그것을 재사용하고, 아니면 새 설치는 분할 플랫폼 레이아웃을 쓴다.

```bash
# Unix
curl -fsSL https://vite.plus | VP_HOME=/opt/vite-plus bash
```

```powershell
# PowerShell
$env:VP_HOME = "D:\vite-plus"; irm https://vite.plus/ps1 | iex
```

새 분할 레이아웃 설치의 기본 경로는 다음과 같다.

| 디렉터리 | macOS, Linux | Windows |
| --- | --- | --- |
| Data | `~/.local/share/vite-plus` | `%LOCALAPPDATA%\vite-plus\data` |
| Bin | `<DATA>/bin` | `%LOCALAPPDATA%\vite-plus\bin` |
| Cache | `~/.cache/vite-plus` | `%LOCALAPPDATA%\vite-plus\cache` |
| Config | `~/.config/vite-plus` | `%APPDATA%\vite-plus` |
| State | `~/.local/state/vite-plus` | `%LOCALAPPDATA%\vite-plus\state` |

- macOS와 Linux에서는 절대 경로인 `XDG_DATA_HOME`, `XDG_CACHE_HOME`, `XDG_CONFIG_HOME`, `XDG_STATE_HOME`이 각 기준 디렉터리를 재정의함. bin은 data 디렉터리를 따름
- 우선순위가 낮은 관리형 심은 `<DATA>/fallback-bin`에 있음

#### `VP_BIN_DIR` / `VP_DATA_DIR` / `VP_CACHE_DIR`

- 분할 설치를 고정해야 하는 통합용 내부 재정의임. 세 변수를 함께 설정해야 하며 일부만 설정하면 설치 프로그램이 거부함
- `VP_HOME`이 설정되어 있거나 기존 `~/.vite-plus` 설치를 재사용하면 무시됨
- 생성된 환경 파일은 이 변수를 export하지 않으므로, 이를 쓰는 통합은 각 Vite+ 프로세스에 세 변수를 모두 넘겨야 함

```bash
export VP_DATA_DIR=$HOME/vite-plus-data
export VP_BIN_DIR=$VP_DATA_DIR/bin
export VP_CACHE_DIR=$HOME/.cache/vite-plus
curl -fsSL https://vite.plus | bash
```

#### `NPM_CONFIG_REGISTRY`

Vite+가 고정된 npm, pnpm, Yarn, Bun 버전을 내려받을 때는 워크스페이스 루트와 사용자 `.npmrc`도 읽는다. 패키지 스코프 레지스트리와 레지스트리 스코프 `_authToken`, `_auth`, `username`/`_password` 자격 증명을 그대로 적용한다. 비밀 값은 환경 변수에 두고 `.npmrc`에서 참조한다.

```ini
registry=https://npm.corp.example/repository/npm/
//npm.corp.example/repository/npm/:_authToken=${NPM_TOKEN}
```

```bash
curl -fsSL https://vite.plus | NPM_CONFIG_REGISTRY=https://registry.npmmirror.com bash
```

#### `VP_LEGACY_INSTALLER_URL`

자체 설정을 실행할 수 없는 오래된 바이너리용 폴백 스크립트 URL이다. 설치 프로그램 디렉터리에 해당 레거시 스크립트가 없을 때만 쓴다.

```bash
VP_LEGACY_INSTALLER_URL=file:///opt/vite-plus/install-legacy.sh bash ./install.sh
```

#### 관리 선호 변수

```bash
# CI에서 Node.js 매니저 설정 건너뛰기
curl -fsSL https://vite.plus | VP_NODE_MANAGER=no bash

# 시스템 Node.js와 패키지 매니저를 유지하되 pnpm만 Vite+가 관리
curl -fsSL https://vite.plus | VP_NODE_MANAGER=no VP_PM_MANAGER=no VP_PNPM_MANAGER=yes bash
```

- `VP_PM_MANAGER=yes`는 Vite+ 관리 사용, `no`는 시스템 도구를 우선하고 시스템 도구가 없을 때만 관리형 도구를 폴백으로 씀
- 스크립트 설치 프로그램에서 `VP_NODE_MANAGER`만 설정하면 기존 패키지 매니저 선호가 유지됨
- 이 변수들은 Vite+ 설정에 저장되는 설치 선택임. 대화형 프롬프트는 여전히 Node.js와 패키지 매니저를 함께 제어하고, 명시적 패키지 매니저 변수가 그 결합 선택을 재정의함
- `vp-setup` 설치 프로그램은 대화형과 무인 설치 모두에서 기존 결합 옵션을 두 변수의 기본값으로 씀
- 제자리 업그레이드는 저장된 선택을 보존하고, 인식할 수 없는 값은 무시됨
- 패키지 매니저 버전이 아니라 관리 방식을 고르는 것이며, 설치 프로그램의 심 생성을 막지 않음

#### 개발용 변수

`VP_LOCAL_TGZ`와 `VP_LOCAL_BINARY`는 Vite+ 자체를 개발할 때 로컬 `vite-plus.tgz`와 `vp` 바이너리를 공급한다. 공용 인터넷 없이 프로덕션 설치를 하려면 개발용 변수가 아니라 아래 "사설 미러에서 설치" 방법을 쓴다.

### 런타임 변수 (Runtime Variables)

설치된 Vite+ CLI를 설정하는 변수다. `VP_HOME`도 런타임에 적용된다.

| 변수 | 용도 | 기본값 |
| --- | --- | --- |
| `VP_NODE_DIST_MIRROR` | Node.js 배포 미러 URL | macOS, Windows, glibc Linux는 `https://nodejs.org/dist`, musl Linux는 `https://unofficial-builds.nodejs.org/download/release` |
| `VP_NODE_VERSION` | Node.js 버전 재정의(런타임 명령 범위) | 없음(자동 감지) |
| `VP_PACKAGE_MANAGER` | 패키지 매니저와 버전 재정의, 형식 `npm\|pnpm\|yarn\|bun@<version>` | 없음(프로젝트나 전역 기본값에서 해석) |
| `VP_NODE_SKIP_SIGNATURE_VERIFY` | Node.js 다운로드의 PGP 서명 검증 생략(비어 있지 않은 값) | 없음(검증 활성) |
| `VP_DOWNLOAD_TIMEOUT` | Node.js 런타임, 패키지 매니저 tarball 같은 큰 다운로드의 요청당 타임아웃(초) | `600`(10분), 최대 `86400` |
| `VP_SHELL` | 현재 셸 지정 | 자동 감지 |
| `VP_BYPASS` | Vite+ 심을 우회하고 시스템 도구 사용 | 없음 |

```bash
# 특정 Node.js 버전으로 명령 실행
VP_NODE_VERSION=22 vp env exec node -v

VP_PACKAGE_MANAGER=pnpm@10.18.0 vp install

# 느린 연결에서 다운로드당 최대 30분 허용
VP_DOWNLOAD_TIMEOUT=1800 vp env install 22

VP_SHELL=bash vp env print

# /usr/local/bin을 제외하고 PATH에서 시스템 Node.js 찾기
VP_BYPASS=/usr/local/bin node -v
```

- `VP_NODE_VERSION`은 런타임 명령에만 적용되고, 설치 프로그램의 의존성 설치에는 `VP_SETUP_NODE_VERSION`을 씀
- `VP_DOWNLOAD_TIMEOUT`에 잘못된 값을 주면 경고와 함께 무시됨
- `VP_BYPASS`는 빈 문자열을 포함해 설정만 하면 우회 모드가 켜짐. 값은 검색에서 추가로 제외할 디렉터리의 `PATH` 형식 목록이며, Vite+ bin 디렉터리와 심은 자동으로 제외됨
- Vite+는 심 디스패치와 셸 통합 중에 재귀 방지, 활성 버전 기록, 래퍼 플래그용 `VP_*` 변수를 추가로 설정하므로 직접 설정하지 않아야 함

### 자식 프로세스 변수

`vp`, `vpr`, `vpx`는 자식 프로세스에 `VP_USER_AGENT=vp/<version>`을 설정한다.

- 전역 CLI와 프로젝트 로컬 `vite-plus` 패키지 모두에서 동작함. 각 호출은 자기 버전을 보고하고, 전역 CLI가 로컬 CLI에 위임하면 로컬 버전이 이어받음
- 하위 패키지 매니저가 `npm_config_user_agent`를 교체해도 Vite+를 감지할 수 있음
- 이후 버전에서 필드가 추가될 수 있으므로 공백으로 구분된 첫 번째 토큰(`vp/<version>`)만 읽어야 함
- 값은 명령이나 인자가 아니라 CLI를 식별함. `node`, `npm`, `npx` 같은 일반 도구 심은 상속된 값을 보존할 뿐 새로 만들지 않음

### TLS/CA 설정

| 변수 | 용도 | 기본값 |
| --- | --- | --- |
| `SSL_CERT_FILE` / `NODE_EXTRA_CA_CERTS` | 추가 CA 인증서 PEM 번들 경로(`NODE_EXTRA_CA_CERTS`는 Node.js 관례) | 시스템 신뢰 저장소 |
| `VP_INSECURE_TLS` | HTTPS 인증서 검증 비활성화(`1`, `true`, `yes` 등 비어 있지 않은 값) | 없음(검증 활성) |

```bash
export SSL_CERT_FILE=/path/to/custom-ca.pem
VP_INSECURE_TLS=1 vp env install 22
```

- `VP_INSECURE_TLS`는 문제를 진단할 때만 쓰고 프로덕션에서는 쓰지 않아야 함

### 로깅과 디버깅

```bash
# tracing_subscriber용 로그 필터 문자열
VP_LOG=debug vp dev
VP_LOG=vt=trace vp build

# 심 디스패치 디버그 출력
VP_DEBUG_SHIM=1 node -v
```

### 표준 환경 변수

| 변수 | 효과 |
| --- | --- |
| `CI` | CI 환경임을 나타내며 설치 프로그램의 무인 모드(`--yes`)를 켬 |
| `NO_COLOR` | ANSI 색상 코드 비활성화 |
| `HOME` / `USERPROFILE` | 기존 설치 탐색(`~/.vite-plus`)과 분할 플랫폼 기본값의 기준 |

#### Nushell과 XDG 디렉터리

`XDG_DATA_HOME`이나 `XDG_CONFIG_HOME`을 바꾸려면 Nushell을 시작하기 전에 터미널 앱, OS, 부모 셸에서 설정해야 한다. 이는 Nushell의 시작 요구사항으로, `config.nu`나 `env.nu`에서만 설정하면 실행 중인 세션의 시작 디렉터리에 반영되지 않는다.

- 두 파일에서 설정한 값은 자식 프로세스에는 적용됨. 설치 프로그램은 벤더 autoload 디렉터리를 찾으려고 자식 Nushell을 띄우므로, 일반 새 세션이 읽지 않는 디렉터리에 `vite-plus.nu`를 쓸 수 있음. 이 경우 설치는 성공해도 새 세션에서 `vp`를 쓸 수 없음
- 해결하려면 `config nu`로 설정을 열고 설치된 Vite+ `env.nu`를 `source`함

```nu
source ~/.config/vite-plus/env.nu
```

- 커스텀 `XDG_CONFIG_HOME`이면 설치 시 해석된 `<XDG_CONFIG_HOME>/vite-plus/env.nu` 절대 경로를 씀
- `VP_HOME` 설치나 기존 `~/.vite-plus` 설치면 `<VP_HOME>/env.nu`나 `~/.vite-plus/env.nu`를 씀. 공백이 있는 경로는 따옴표로 감쌈
- 새 Nushell 세션에서 `vp help`로 확인함

#### Nushell 버전

- Nushell 0.112.1 이상을 사용함
- Nushell에서는 `def update []`처럼 내장 명령과 같은 이름의 커스텀 명령이나 별칭을 만들 수 있고, Vite+ `env.nu`는 사용자 설정 뒤에 읽히므로 내장 명령을 `%` 시길로 호출해야 함. 이 시길은 0.112.1에서 추가됨
- `vp env setup`은 `PATH`의 `nu`를 확인하고, 이전 버전이면 시길 없는 `env.nu`를 씀. 이 파일도 동작하지만 내장 명령 이름을 가진 커스텀 명령이 있으면 `nu::parser::extra_positional` 같은 파싱 오류로 시작이 멈출 수 있음. Nushell을 올린 뒤 `vp env setup`을 다시 실행함
- Nushell이 여러 개면 `vp env setup` 실행 시 `PATH`의 `nu`가 실제로 시작하는 Nushell인지 확인함. 0.112.1 미만 Nushell은 그 이후 버전용으로 쓴 `env.nu`를 파싱하지 못함

### 우선순위

1. CLI 플래그(가장 높음)
2. 환경 변수
3. 기본값(가장 낮음)

예를 들어 `VP_VERSION=1.0.0 vp-setup.exe --version 2.0.0`은 2.0.0을 설치한다.

### 사설 미러에서 설치

공용 인터넷 없이 전역 CLI를 설치하려면 사설 npm 레지스트리와 Node.js 미러 URL이 필요하다. Windows에서는 로컬 사본 `install.ps1`이나 `vp-setup.exe`, macOS와 Linux에서는 `install.sh`를 쓴다. Windows에서는 `VP_VERSION`을 레지스트리에 있는 정확한 Vite+ 버전으로 설정한다.

```powershell
$env:VP_VERSION = "<vite-plus-version>"
$env:NPM_CONFIG_REGISTRY = "https://npm.corp.example/"
$env:VP_NODE_DIST_MIRROR = "https://artifacts.corp.example/nodejs/dist"
.\install.ps1
```

미러에 필요한 파일은 다음과 같다.

- npm 레지스트리(`NPM_CONFIG_REGISTRY`)
  - 플랫폼별 전역 CLI 패키지(예: Windows x64는 `@voidzero-dev/vite-plus-cli-win32-x64-msvc`)를 읽음
  - 게시된 `dist.integrity`와 `dist.attestations.provenance.predicateType` 필드를 보존하고, 머신이 접근할 수 있는 URL로 tarball을 제공해야 함
  - 부트스트랩 스크립트가 `.npmrc` 자격 증명 없이 이 패키지를 읽을 수 있어야 함
  - 설치 프로그램이 고정한 pnpm과, 전역 CLI 패키지의 `vp-install-lock.yaml`에 있는 플랫폼별 의존성도 제공해야 함
- Node.js 미러(`VP_NODE_DIST_MIRROR`)
  - `index.json`, 플랫폼 아카이브, 체크섬 파일을 포함한 Node.js 배포 레이아웃이 필요함
  - 기본 Node.js 버전은 전역 CLI 패키지의 `vpNodeVersion` 필드가 지정함
- `vp-install-lock.yaml`은 해당 버전 릴리스 아카이브의 `vp` 바이너리 옆에도 있고, 설치 프로그램의 pnpm 버전은 같은 릴리스 태그의 `crates/vp_setup/src/install.rs`에 있는 `PINNED_PNPM_VERSION`으로 확인함
- `VP_LOCAL_TGZ`, `VP_LOCAL_BINARY`는 로컬 빌드만 공급하며, 설정에는 여전히 Node.js, pnpm, CLI 의존성이 필요함
- 프로젝트에서만 CLI가 필요하면 사설 레지스트리에서 `vite-plus`를 설치하는 방법(CI 절)을 씀

### Homebrew로 설치한 경우

공식 Homebrew tap은 네이티브 CLI를 설치한다. 첫 실행 시 설정이 데이터 디렉터리에 맞는 JavaScript 의존성을 설치하고 셸, 심, 환경 관리 선호를 설정한다. 설정 상태는 Homebrew prefix가 아니라 사용자 디렉터리에 저장된다.

- 설치된 바이너리가 바뀌지 않는 한 이후 명령은 그 설정을 재사용함
- 생성된 심은 Homebrew의 공개 `vp` 진입점을 따르므로 Homebrew가 버전을 교체해도 동작하며, 저장된 관리 선호도 보존됨
- 첫 실행에서 기존 Node.js와 패키지 매니저를 우선하려면 다음과 같이 실행함

```bash
VP_NODE_MANAGER=no VP_PM_MANAGER=no vp help
```

- CLI 의존성을 설치하기 전에 `vp env off`나 `vp env on`을 실행할 수도 있음. Node.js가 시스템 우선 모드면 `vp --version`과 `vp -V`는 설정을 건너뜀
- 이 모드에서 Homebrew 설정은 호환되는 시스템 Node.js로 고정 pnpm을 실행하고, 없으면 릴리스에 고정된 Node.js를 씀
- 업그레이드와 제거는 Homebrew로 함
- `vp env doctor`는 Homebrew 출처, formula 이름, 바이너리 경로를 식별하고 `vp` 명령과 사용자 심 디렉터리가 `PATH`에 있는지 따로 검사함

### 네트워크 호스트 (Network Hosts)

Linux에서는 연결된 머신에서 `install.sh`를 복사해 `bash ./install.sh`로 실행할 수 있다. 공개 레지스트리 패키지를 쓰는 npm이나 pnpm 안정 릴리스라면 npm 레지스트리와 플랫폼별 Node.js 호스트로의 아웃바운드 HTTPS만 허용하면 된다.

| 기본 호스트 | 필요한 경우 | 재정의 |
| --- | --- | --- |
| `registry.npmjs.org` | 설정과 `vp upgrade`가 CLI, pnpm, 의존성을 가져옴. `vp env`가 패키지 매니저를 내려받음. `vp install`, `vp dlx`, `vp create`가 npm 패키지를 가져올 수 있음 | `NPM_CONFIG_REGISTRY`, 관리형 패키지 매니저 다운로드는 `.npmrc`도 읽음 |
| `nodejs.org`(macOS, Windows, glibc Linux), `unofficial-builds.nodejs.org`(Alpine 같은 musl Linux) | 설정과 `vp env`가 `lts` 같은 버전을 해석하고 Node.js를 내려받음 | `VP_NODE_DIST_MIRROR` |

- `vp env list-remote`는 Node.js와 패키지 매니저 버전을 나열하고, `vp env list-remote node`는 Node.js 인덱스만 조회함
- Node.js 서명 검증은 번들된 키를 써서 키 서버가 필요 없음
- 대화형 `vp` 명령은 모든 도구가 설치되어 있어도 npm에서 업데이트를 확인할 수 있고 결과를 24시간 캐시함. `VP_NO_UPDATE_CHECK=1`로 끌 수 있음

특정 기능에 필요한 추가 호스트는 다음과 같다.

| 기능 | 추가 호스트 | 필요한 경우 |
| --- | --- | --- |
| 한 줄 설치 프로그램 | `vite.plus`, `viteplus.dev` | `vite.plus`는 `viteplus.dev`의 `install.sh`나 `install.ps1`로 리다이렉트함. 로컬 사본을 쓰면 생략됨 |
| Windows 독립 설치 프로그램 | `setup.viteplus.dev`, `github.com`, `release-assets.githubusercontent.com` | 설정 페이지가 GitHub Releases로 링크함 |
| 안정 Homebrew tap | `github.com`, `release-assets.githubusercontent.com` | 설치와 업그레이드 시 tap과 릴리스 아카이브를 가져옴 |
| 프리뷰 빌드 | `registry-bridge.viteplus.dev` | 브리지가 프리뷰 패키지를 제공함 |
| `vp create`의 GitHub 템플릿 | `github.com`, `codeload.github.com` | `vite:library` 같은 템플릿에서 `degit`이 리비전을 해석하고 아카이브를 내려받음 |
| `vp create`의 GitLab 템플릿 | `gitlab.com` | `degit`이 리비전 해석과 다운로드를 함 |
| Yarn 프로젝트 | `registry.yarnpkg.com` | 최신 Yarn은 `.yarnrc.yml`의 `npmRegistryServer`로 변경함 |

- 프로젝트 의존성, 생성기, 태스크는 다른 호스트에 접속할 수 있고, 생성기는 `api.github.com`을 호출할 수 있음. 워크스페이스 Bingo 생성기에는 Vite+가 `--skip-requests`로 이 조회를 끔

### 로컬 패키지 없이 사용하기

런타임, 패키지 매니저, 태스크 러너 워크플로에는 전역 설치만으로 충분하다.

```bash
vp env pin lts       # 이 프로젝트의 Node.js 고정 및 설치
vp install           # 프로젝트가 선언한 패키지 매니저 사용
vp run build         # package.json 스크립트나 설정된 태스크 실행
vp dlx create-vite   # 패키지 바이너리를 내려받아 실행
```

기존 `package.json` 스크립트를 실행하는 데 로컬 `vite-plus` 의존성은 필요 없다. 프론트엔드 툴체인 버전을 프로젝트 매니페스트와 lockfile에 기록하고 싶을 때 프로젝트 로컬 CLI를 추가한다.

### 다른 디렉터리에서 명령 실행

`vp -C <dir> <command>`로 다른 작업 디렉터리에서 어떤 `vp` 명령이든 실행할 수 있다(모노레포 가이드 참고).

### 두 CLI 함께 쓰기

전역 CLI와 프로젝트 로컬 `vite-plus` 패키지는 함께 동작한다. 같은 `vp` 명령을 쓰면서 프로젝트마다 툴체인 버전을 고를 수 있다. `vp dev`, `vp build`, `vp test`, `vp run` 같은 개발 명령은 프로젝트에 설치된 버전이 있으면 그 버전에 위임한다.

| 현재 프로젝트 | `vp`가 쓰는 툴체인 |
| --- | --- |
| `vite-plus`가 로컬에 설치됨 | 프로젝트에 설치된 툴체인 |
| `vite-plus`가 설치되지 않음 | 전역 설치된 툴체인 |

- 모노레포에서는 워크스페이스 루트의 로컬 설치를 공유할 수 있어 패키지마다 따로 설치할 필요가 없음
- 프로젝트에 버전 A, 전역에 버전 B가 있으면 `vp build`는 A를 씀. 전역을 업그레이드해도 프로젝트 툴체인은 바뀌지 않음
- `vp install`, `vp add` 같은 패키지 매니저 명령과 `vp env`, `vp upgrade`, `vp implode` 같은 환경, 전역 설치 관리 명령은 프로젝트 버전과 관계없이 전역 CLI가 처리함
- 현재 프로젝트에서 선택된 툴체인은 `vp toolchain`, 전역 설치는 `vp toolchain --global`로 확인함

## 프로젝트 로컬 CLI (Project-local CLI)

> 원문: https://viteplus.dev/guide/local-cli

### 개요

`vite-plus`는 프로젝트 로컬 `vp` CLI와 통합 프론트엔드 툴체인을 담은 npm 패키지다. 툴체인 버전을 프로젝트 매니페스트와 lockfile에 기록하고 싶거나 독립 전역 CLI를 설치하고 싶지 않을 때 개발 의존성으로 설치한다.

- Vite, Rolldown, Vitest, Oxlint, Oxfmt, tsdown, Vite+ 태스크 러너, 패키지 매니저 명령을 포함함
- 기존 Node.js 런타임과 패키지 매니저가 필요함

### 설치

대부분의 경우 Vite+ CLI로 프로젝트에 설치하거나 새 프로젝트를 만드는 것을 권장한다.

```bash
pnpm create vite-plus
npm create vite-plus@latest
yarn create vite-plus
bun create vite-plus
```

바이너리는 패키지 매니저를 통해 실행한다.

```bash
./node_modules/.bin/vp migrate --help
./node_modules/.bin/vp check
```

- 문서는 가독성을 위해 `vp` 명령을 그대로 쓰지만, 전역 CLI 없이 대화형 명령을 실행할 때는 `pnpm exec` 같은 로컬 바이너리 실행기를 앞에 붙임

### 수동 설치

수동으로 마이그레이션할 때는 `vite-plus`를 개발 의존성으로 설치한다.

```bash
npm install -D vite-plus
yarn add -D vite-plus
pnpm add -D vite-plus
bun add -D vite-plus
```

그다음 패키지 매니저에 오버라이드를 추가해 다른 패키지가 Vite+ 버전을 해석하게 한다.

- `vite`를 `@voidzero-dev/vite-plus-core`로 별칭 지정함. `<core-version>`은 `vp toolchain vite-plus-core`가 보여 주는 코어 버전
- `vitest`를 `vp toolchain vitest`가 보여 주는 번들 버전 `<vitest-version>`으로 고정해 프로젝트 전체가 `vp test`와 같은 Vitest 사본을 공유하게 함
- `vitest`를 고정하지 않으면 의존성이나 워크스페이스 패키지가 다른 Vitest를 끌어와 모킹, `expect`, 러너 상태 같은 Vitest 내부가 갈라질 수 있음

```yaml
# pnpm-workspace.yaml
overrides:
  vite@*: npm:@voidzero-dev/vite-plus-core@<core-version> # vp toolchain vite-plus-core 버전과 일치
  vitest@*: <vitest-version> # vp toolchain vitest 버전과 일치
```

```json
// npm / Bun: package.json
"overrides": {
  "vite": "npm:@voidzero-dev/vite-plus-core@<core-version>",
  "vitest": "<vitest-version>"
}
```

```json
// Yarn: package.json
"resolutions": {
  "vite": "npm:@voidzero-dev/vite-plus-core@<core-version>",
  "vitest": "<vitest-version>"
}
```

npm 프로젝트에서 `vite`가 이미 `dependencies`나 `devDependencies`에 있으면 그 항목도 `overrides.vite`와 같은 별칭으로 바꿔야 한다. npm은 직접 의존성과 오버라이드가 같은 명세를 쓰도록 요구하며, 다르면 `npm install`이 `EOVERRIDE`로 실패한다.

```json
{
  "devDependencies": {
    "vite": "npm:@voidzero-dev/vite-plus-core@<core-version>",
    "vite-plus": "<vite-plus-version>"
  },
  "overrides": {
    "vite": "npm:@voidzero-dev/vite-plus-core@<core-version>",
    "vitest": "<vitest-version>"
  }
}
```

- `vitest`를 직접 선언했다면 의존성 항목을 `overrides.vitest`와 같은 정확한 버전으로 맞추고 `npm install`로 lockfile을 갱신함

### 이 설정이 필요한 이유

사용자 코드가 `vite-plus`에서 import하더라도 의존성과 플러그인은 `vite`나 `vitest`를 직접 import할 수 있다. 오버라이드는 이들의 의존성을 Vite+가 쓰는 툴체인에 맞춘다.

- `vite` 별칭은 그 import를 Vite+ 코어 패키지로 보냄. Vite 인스턴스가 분리되면 런타임 동일성 검사가 깨질 수 있음(TanStack Start가 두 사본을 가로지르는 `instanceof` 검사 때문에 404를 반환한 사례가 있었음)
- 코어 버전으로 번들된 Vite 버전을 알 수 있음. major와 minor는 Vite의 major, minor이고 patch는 Vite patch × 1000 + 릴리스 카운터임. 예를 들어 코어 `8.3.5000`은 Vite `8.3.5`를 번들함
  - 패키지 매니저가 이 버전을 플러그인의 `vite` peer 범위와 비교하므로, 번들된 Vite를 지원하는 플러그인은 검사를 통과함
  - pnpm, Yarn은 지원하지 않는 플러그인에 peer 경고를 냄. npm은 `overrides.vite`를 peer 의존성에도 적용해 경고하지 않고, Bun은 peer 문제를 보고하지 않음
  - 예전 `1.x` 코어 버전은 모든 peer 검사에 실패했음
- 정확한 `vitest` 고정은 의존성과 `vp test`를 같은 Vitest 버전에 두어 모킹, `expect`, 러너 상태가 분리되지 않게 함
- 업그레이드할 때 코어 별칭과 Vitest 고정을 설치된 `vite-plus`에 맞춰 함께 갱신해야 함. 의존성 봇이 패키지를 따로 올리면 호환되지 않는 버전이 함께 설치될 수 있음

### 권장 사용법

전역 CLI와 프로젝트 로컬 CLI를 함께 쓰는 것을 권장한다. 전역 CLI는 터미널에서 `vp`를 바로 쓰게 해 주고, `vp dev`, `vp build`, `vp test` 같은 개발 명령은 프로젝트에 설치된 `vite-plus`에 위임하므로 버전은 프로젝트가 통제한다.

오픈 소스나 협업 프로젝트에서는 `vp`를 호출하는 `package.json` 스크립트를 추가하는 것을 권장한다. 스크립트 안에서 `vp`는 `node_modules/.bin`에서 자동으로 해석되므로, 기여자는 전역 CLI 없이 `pnpm run dev`, `npm run dev`처럼 실행할 수 있다.

```json
{
  "scripts": {
    "dev": "vp dev",
    "check": "vp check",
    "test": "vp test",
    "build": "vp build"
  }
}
```

### 포함 기능

프로젝트 로컬 CLI만으로 다음을 쓸 수 있다.

- Vite와 Rolldown 기반 `vp dev`, `vp build`, `vp preview`
- Oxc 기반 `vp check`, `vp lint`, `vp fmt`
- Vitest 기반 `vp test`
- tsdown 기반 `vp pack`
- 로컬 패키지에 번들된 버전을 보는 `vp toolchain`
- `vp run`과 워크스페이스 전반의 태스크 캐싱
- 셸에서 이미 활성화된 Node.js 런타임을 쓰는 패키지 매니저 명령
- `vp create`, `vp migrate`, 프로젝트 설정 명령

로컬 패키지는 머신 수준 Vite+ 설치를 관리할 수 없다. `vp env`, `vp upgrade`, `vp implode`는 전역 CLI가 필요하며, 로컬 전용 설치는 패키지 매니저로 업그레이드하거나 제거한다. 전역 CLI는 언제든 추가로 설치할 수 있고, 그 뒤에도 `vp dev`, `vp build`, `vp test`는 프로젝트에 설치된 `vite-plus` 버전을 계속 쓴다.

## 프로젝트 생성 (Creating a Project)

> 원문: https://viteplus.dev/guide/create

### 개요

`vp create`는 새 Vite+ 프로젝트, 모노레포, 기존 워크스페이스 안의 앱을 대화형으로 스캐폴딩한다. Vite+를 시작하는 가장 빠른 방법이다.

- 새 Vite+ 모노레포 시작
- 새 독립 애플리케이션이나 라이브러리 생성
- 기존 프로젝트 안에 새 앱이나 라이브러리 추가
- 내장 템플릿, 커뮤니티 템플릿, GitHub와 GitLab 원격 템플릿을 지원함

### 사용법

```bash
vp create
vp create <template>
vp create <template> -- <template-options>
```

### 전역 CLI 없이 사용하기

전역 `vp`를 설치하지 않았다면 패키지 매니저로 `vp create`를 실행하는 `create-vite-plus` 패키지를 쓴다.

```bash
pnpm create vite-plus
npm create vite-plus@latest
yarn create vite-plus
bun create vite-plus
```

- 새 프로젝트는 `--package-manager`를 주거나 기존 워크스페이스 안에서 만드는 경우가 아니면 명령을 실행한 패키지 매니저를 씀
- 인자는 그대로 `vp create`에 전달되므로 첫 인자는 대상 디렉터리가 아니라 템플릿임

```bash
pnpm create vite-plus vite:application --directory my-app
```

- npm은 `vp create` 옵션 앞에 `--`가 필요함. 예: `npm create vite-plus@latest -- vite:application --directory my-app`
- 생성 후에는 `pnpm exec vp run`처럼 패키지 매니저를 거쳐 `vp`를 실행함

### 내장 템플릿

| 템플릿 | 설명 |
| --- | --- |
| `vite:monorepo` | 새 모노레포 생성 |
| `vite:application` | `create-vite`로 새 애플리케이션 생성(React, Vue, Svelte 등 프레임워크 템플릿 제공) |
| `vite:library` | `vp pack`으로 빌드하는 새 TypeScript 패키지 생성, UI 프레임워크는 설정하지 않음 |
| `vite:generator` | 새 코드 생성기 생성(모노레포 전용) |

### 템플릿 소스

- `vite`, `@tanstack/start`, `svelte`, `next-app`, `nuxt`, `react-router`, `vue` 같은 축약 템플릿 사용 가능함
- `create-vite`, `create-next-app` 같은 전체 패키지 이름 사용 가능함
- `create.templates`에 선언한 로컬 모노레포 템플릿(내부 컴포넌트, 서비스 생성기 등) 사용 가능함
- GitHub(`github:user/repo`)나 GitLab(`gitlab:group/repo`) 원격 템플릿 사용 가능함. GitLab 템플릿은 `gitlab.com`의 공개 저장소여야 함
- `vp create --list`로 내장 템플릿과 Vite+가 인식하는 주요 축약 템플릿을 확인함
- 서드파티 템플릿이 실행된 뒤 `vp create`가 생성된 프로젝트를 Vite+로 마이그레이션함. 독립 프로젝트가 이미 `vite-plus`에 의존하면 마이그레이션을 건너뛰고 템플릿의 도구 선택을 유지함
- `svelte` 축약 템플릿은 `sv create`를 실행해 SvelteKit 프로젝트를 만듦. SvelteKit 없는 Svelte는 `vp create vite -- --template svelte-ts`를 씀
- 맞는 템플릿이 없으면 프레임워크 자체 초기화 도구로 만든 뒤 `vp migrate`로 옮김

### 옵션

| 옵션 | 설명 |
| --- | --- |
| `--directory <dir>` | 특정 대상 디렉터리에 생성. 내장 템플릿과 번들된 `@org` 템플릿만 지원함 |
| `--agent <name>` | 스캐폴딩 중 에이전트 지침 파일 생성 |
| `--no-agent` | 에이전트 지침 설정 건너뜀 |
| `--editor <name>` | 에디터 설정 파일 작성 |
| `--no-editor` | 에디터 설정 건너뜀 |
| `--git` | git 저장소 초기화 |
| `--no-git` | git 저장소 초기화 건너뜀 |
| `--package-manager <name>` | 지정한 패키지 매니저 사용(`pnpm`, `npm`, `yarn`, `bun`) |
| `--approve-builds` | 차단된 의존성 빌드 스크립트를 묻지 않고 승인하고 실행 |
| `--no-interactive` | 프롬프트 없이 실행 |
| `--verbose` | 상세 스캐폴딩 출력 |
| `--list` | 사용 가능한 내장 템플릿과 인기 템플릿 출력 |
| `--hooks` | pre-commit 훅 설정 활성화(디스패처, `.vite-hooks`, `staged` 설정) |
| `--no-hooks` | 훅 설정 건너뜀 |

- `--git`, `--no-git`은 기존 모노레포에 패키지를 추가할 때는 쓸 수 없음
- 생성 후 디스패처는 `vp hooks status`, `vp hooks disable`, `vp hooks enable`로 관리함

### 의존성 빌드 스크립트

보안을 위해 pnpm, bun, yarn(Berry), npm(v12+)은 의존성의 빌드 스크립트(`install`/`postinstall`, 예: `better-sqlite3` 같은 네이티브 빌드)를 승인 전까지 실행하지 않는다. 템플릿이 이런 의존성을 직접 추가하면 `vp create`는 프로젝트를 반쯤 빌드된 상태로 두지 않고 설치 후 알려 준다.

- 대화형: 승인하고 빌드할 의존성을 묻고, 기본 선택은 없음
- 비대화형: 목록을 안내하고 `vp pm approve-builds`를 가리킴
- `--approve-builds`: 자동으로 승인하고 빌드해 CI 같은 비대화형 실행에서도 바로 쓸 수 있는 프로젝트를 만듦
- 승인은 각 패키지 매니저 방식으로 기록됨: pnpm의 `allowBuilds`, bun의 `trustedDependencies`, npm의 `allowScripts`, yarn의 `dependenciesMeta.<pkg>.built`(워크스페이스 루트 매니페스트)
- 직접 고르지 않은 전이 의존성 빌드 스크립트(예: Vite가 끌어오는 `esbuild`)는 패키지 매니저 기본값에 맡기고 표시하지 않음
- npm 11 이하는 설치 중 빌드 스크립트를 실행하므로 승인할 것이 없음

### 템플릿 옵션

`vp create` 옵션은 `--` 앞에, 선택한 템플릿의 옵션은 뒤에 둔다. 예를 들어 `--template`은 `vp create`가 아니라 `create-vite`의 옵션이므로 구분자를 빼면 `unexpected argument '--template'` 오류가 난다.

```bash
vp create vite -- --template react-ts
```

`npm create`에서는 첫 번째 `--`가 인자를 `vp create`에 넘기고 두 번째 `--`가 `--template react-ts`를 `create-vite`에 넘긴다.

```bash
npm create vite-plus@latest -- vite -- --template react-ts
```

### 예시

```bash
# 대화형 모드
vp create

# Vite+ 모노레포, 애플리케이션, 라이브러리, 생성기
vp create vite:monorepo
vp create vite:application
vp create vite:library
vp create vite:generator

# 축약 커뮤니티 템플릿
vp create vite
vp create @tanstack/start
vp create svelte

# 전체 패키지 이름
vp create create-vite
vp create create-next-app

# 원격 템플릿
vp create github:user/repo
vp create https://github.com/user/template-repo
vp create gitlab:group/repo
vp create https://gitlab.com/group/subgroup/repo
```

### 코드 생성기 (Code Generators)

모노레포에서는 UI 컴포넌트, 서비스, 사내 규칙을 따르는 내부 패키지 같은 구성 요소를 직접 스캐폴딩해야 할 때가 많다. Vite+는 Bingo 템플릿 기반 생성기 패키지로 이를 지원한다.

#### 생성기 스캐폴딩

Vite+ 모노레포 안에서 실행한다. 모노레포가 없으면 먼저 `vp create vite:monorepo`로 만든다.

```bash
vp create vite:generator
```

- `src/template.ts`: `bingo`의 `createTemplate`으로 템플릿을 정의함. Zod로 만든 옵션 스키마와 생성할 파일을 반환하는 `produce()` 함수로 구성됨
- `bin/index.ts`: Bingo의 `runTemplateCli` 기반 CLI 진입점
- 모노레포에 `generators`나 `tools`와 일치하는 상위 디렉터리가 있으면 기본적으로 그 안에 패키지를 둠

#### 등록

로컬 생성기는 모노레포 `vite.config.ts`의 `create.templates`에 선언한다. 이것이 기준이며, 등록된 템플릿만 `vp create` 선택기에 나타난다. `vp create vite:generator`는 루트 `vite.config.ts`의 `create.templates`에 항목을 자동으로 추가한다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  create: {
    templates: [
      {
        name: 'my-generator',
        description: 'A starter for creating a Vite+ code generator.',
        template: './generators/my-generator',
      },
    ],
  },
});
```

- 다시 실행해도 멱등이라 중복 항목이 생기지 않고, 기존 `create.defaultTemplate`은 보존됨
- 항목을 직접 추가할 수도 있음. `template` 값은 생성기의 워크스페이스 패키지 이름이나 상대 경로 `./path`임

#### 생성기 실행

```bash
# 대화형 모드는 등록된 로컬 템플릿을 내장 템플릿과 함께 나열함
vp create

# 등록된 템플릿을 이름으로 실행
vp create component

# -- 뒤에 생성기 옵션 전달
vp create component -- --name @your-org/button
```

- 생성기가 `bingo`에 의존하면 Vite+가 `--skip-requests`를 자동으로 붙여 GitHub API 호출 같은 Bingo의 외부 네트워크 요청을 건너뜀
- 생성기 실행 후 만들어진 패키지는 워크스페이스 등록, 의존성 설치, 포맷팅 같은 일반 모노레포 통합 과정을 거침

#### 생성기 커스터마이징

`src/template.ts`에서 옵션과 생성할 파일을 정의한다.

```ts
import { createTemplate } from 'bingo';
import { z } from 'zod';

export default createTemplate({
  options: {
    name: z.string().describe('Package name'),
  },
  async produce({ options }) {
    return {
      files: {
        'package.json': JSON.stringify({ name: options.name, version: '0.0.0' }, null, 2),
        src: {
          'index.ts': `export const name = '${options.name}';\n`,
        },
      },
    };
  },
});
```

- `options`: Zod 스키마로 생성기의 프롬프트와 플래그를 정의함
- `produce()`: 생성할 파일과 함께, 생성 후 실행할 스크립트와 사용자에게 출력할 제안을 선택적으로 반환함

### 조직 템플릿 (Organization Templates)

조직은 `package.json`에 `createConfig.templates` 매니페스트를 담은 `@org/create` 패키지를 배포해 하나의 npm 스코프 아래 선별한 템플릿 세트를 제공할 수 있다. 배포한 뒤 `vp create @org`를 실행하면 그 템플릿을 고르는 대화형 선택기가 열린다.

```bash
# @your-org/create 매니페스트에 대한 대화형 선택기
vp create @your-org

# 특정 매니페스트 항목 바로 실행
vp create @your-org:web

# 정확한 버전이나 dist-tag 고정
vp create @your-org@1.2.3
vp create @your-org:web@next

# 저장소 기본값으로 지정한 경우(create.defaultTemplate)
vp create
```

- `vp create @org`는 기존 npm `create-*` 관례대로 `@org/create`에 매핑됨
- 패키지에 `createConfig.templates`가 없으면 패키지를 평소처럼 실행하므로, 이미 `@org/create`를 배포하는 조직도 위험 없이 도입 가능함
- 사설 레지스트리도 자동으로 동작함. 프로젝트 루트와 `~/`의 `.npmrc`를 읽어 `@your-org:registry=...` 스코프 매핑과 `//host/:_authToken=...` 자격 증명을 적용함

#### `@org/create` 작성

두 가지 일반적인 레이아웃이 있으며 템플릿 수와 릴리스 주기에 맞춰 고른다.

- 번들형(대부분의 조직에 권장): 모든 템플릿을 `@org/create`의 하위 디렉터리로 두고 매니페스트 항목은 상대 `./path` 값을 씀. 저장소 하나, 배포 하나, 버전 관리 하나로 `create-vite`, `create-next-app`과 같은 패턴임

```text
@your-org/create/
├── package.json              # "createConfig": { "templates": [{ "template": "./templates/web" }, ...] }
├── templates/
│   ├── web/
│   │   ├── package.json
│   │   └── src/...
│   └── library/...
└── README.md
```

- 매니페스트 전용: 조직이 이미 독립적인 `@org/template-*` 패키지를 배포하거나 GitHub, GitLab에 템플릿을 두는 경우 `@org/create`는 얇은 인덱스로 유지함

```text
@your-org/create/
├── package.json              # "createConfig": { "templates": [{ "template": "@your-org/template-web" }, ...] }
└── README.md
```

- 두 레이아웃은 섞어 쓸 수 있음
- 비 Vite+ 사용자를 위해 `npm create @org`(레거시 경로)가 계속 동작하도록 `bin` 스크립트를 선택적으로 제공할 수 있음. `vp create @org`는 매니페스트를 직접 읽고 `bin`을 실행하지 않음

#### 매니페스트 스키마

```json
{
  "name": "@your-org/create",
  "version": "1.0.0",
  "createConfig": {
    "templates": [
      {
        "name": "monorepo",
        "description": "Monorepo",
        "template": "@your-org/template-monorepo",
        "monorepo": true
      },
      {
        "name": "web",
        "description": "Web app template (Vite + React)",
        "template": "@your-org/template-web"
      },
      {
        "name": "demo",
        "description": "Bundled demo template",
        "template": "./templates/demo"
      }
    ]
  }
}
```

| 필드 | 필수 | 설명 |
| --- | --- | --- |
| `name` | 예 | kebab-case 식별자. `vp create @org:<name>`으로 직접 선택할 때 쓰며 배열 안에서 고유해야 함 |
| `description` | 예 | 선택기에 표시되는 한 줄 설명 |
| `template` | 예 | npm 지정자(`@org/template-foo`, 선택적으로 `@version`), GitHub/GitLab 저장소, `vite:*` 내장 템플릿, 로컬 워크스페이스 패키지 이름, `@org/create` 루트 기준 상대 경로(`./templates/foo`) |
| `monorepo` | 아니요 | `true`면 모노레포 생성 템플릿으로 표시함. 기존 모노레포 안에서 `vp create`를 실행하면 내장 `vite:monorepo`처럼 선택기에서 숨김 |

- 잘못된 매니페스트는 조용히 넘어가지 않고 오류로 처리됨. 예: `@your-org/create: createConfig.templates[2].template must be a non-empty string`

#### 번들된 하위 디렉터리 템플릿

- 상대 경로 `./...`는 사용자 cwd가 아니라 감싸는 `@org/create` 패키지 루트를 기준으로 해석됨
- 참조한 디렉터리는 템플릿 엔진 처리 없이 그대로 복사됨. 예외로 `_gitignore`, `_npmrc`, `_yarnrc.yml` 같은 밑줄 접두사 스캐폴드 파일은 점 파일 이름으로 바뀜
- 패키지 루트를 벗어나는 경로는 거부됨

#### 저장소 기본 템플릿으로 지정

프로젝트 루트의 `vite.config.ts`에 커밋하면 인자 없는 `vp create`가 바로 `@your-org` 선택기로 들어간다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  create: { defaultTemplate: '@your-org' },
});
```

- 선택기 끝에는 항상 "Vite+ built-in templates" 항목이 붙어 `vite:monorepo`, `vite:application`, `vite:library`, `vite:generator`에 접근할 수 있음
- 스크립트와 CI에서는 `vp create vite:library` 같은 명시적 지정자가 설정된 기본값을 우회함

#### 비대화형 확인

`vp create @org --no-interactive`는 매니페스트를 표로 출력하고 종료 코드 1로 끝난다.

```text
A template name is required when running `vp create @your-org` in non-interactive mode.

Available templates in @your-org/create:

  NAME     DESCRIPTION                          TEMPLATE
  web      Web app template (Vite + React)      @your-org/template-web
  library  TypeScript library template          @your-org/template-library
  demo     Bundled demo template                ./templates/demo

Examples:
  # Scaffold a specific template from the org
  vp create @your-org:web --no-interactive

  # Or use a Vite+ built-in template
  vp create vite:application --no-interactive
```

#### 배포 체크리스트

1. 없으면 스코프 npm 패키지 `@org/create`를 만듦
2. `package.json`에 `createConfig.templates` 배열을 추가함(템플릿을 `./templates/...` 아래 번들하거나 외부 패키지를 가리킴)
3. (선택) `npm create @org` 호환용 `bin` 런처를 제공함
4. 배포함
5. `vp create @org --no-interactive`가 매니페스트 표를 출력하고 `vp create @org`가 선택기를 여는지 확인함
6. (선택) 내부 템플릿 저장소에 `create: { defaultTemplate: '@org' }`를 커밋함

## Vite+로 마이그레이션 (Migrate to Vite+)

> 원문: https://viteplus.dev/guide/migrate

### 개요

`vp migrate`는 기존 프로젝트를 Vite+로 옮기는 명령이다. 따로 구성된 Vite, Vitest, Oxlint, Oxfmt, ESLint, Prettier, tsdown, tsup, tsx, oxnode, ts-node 설정을 Vite+로 통합하는 출발점이며, 도구를 하나씩 손으로 연결하는 대신 Vite+ 기본값으로 옮기고 싶을 때 쓴다.

```bash
vp migrate
vp migrate <path>
vp migrate --no-interactive
```

### 대상 경로

- 위치 인자 `PATH`는 선택 사항이며, 생략하면 현재 디렉터리를 마이그레이션함
- 모노레포에서는 대상이 워크스페이스 루트여야 함. 마이그레이션이 모든 멤버가 공유하는 패키지 매니저 설정, 카탈로그, lockfile을 갱신하므로 멤버 하나만 마이그레이션할 수 없음

```bash
vp migrate
vp migrate my-app
```

### 옵션

| 옵션 | 설명 |
| --- | --- |
| `--agent <name>` | 프로젝트에 에이전트 지침 작성 |
| `--no-agent` | 에이전트 지침 설정 건너뜀 |
| `--editor <name>` | 프로젝트에 에디터 설정 파일 작성 |
| `--no-editor` | 에디터 설정 건너뜀 |
| `--hooks` | pre-commit 훅 설정 |
| `--no-hooks` | 훅 설정 건너뜀 |
| `--no-interactive` | 프롬프트 없이 마이그레이션 실행 |

### 마이그레이션 흐름

- 프로젝트 의존성 갱신
- 필요한 곳의 import 재작성
- 도구별 설정을 `vite.config.ts`로 병합
- 스크립트를 Vite+ 명령 체계로 갱신
- 커밋 훅 설정 가능
- 에이전트와 에디터 설정 파일 작성 가능
- 마이그레이션된 프로젝트 포맷팅

대부분의 프로젝트는 `vp migrate` 후에도 추가 수동 조정이 필요하다. Vitest v5 업그레이드는 호환성 설정과 검토 체크리스트(아래 "Vitest 5로 업그레이드")와 업스트림 Vitest 마이그레이션 가이드를 함께 본다. 사전 점검(preflight)이 의존성 갱신 전에 원래 러너 버전과 Node 런타임을 확인하므로, 원래 lockfile을 남겨 두고 차단 항목을 해결한 뒤 재시도한다.

### 템플릿과 예제에서 업스트림 import 유지

루트 `vite.config.ts`에서 `vite-plus/prefer-vite-plus-imports`를 켰다면, 템플릿과 예제의 `vite`, `vitest` import를 유지하도록 `lint.overrides`에 다음 항목을 추가한다.

```json
{
  "files": ["templates/**", "examples/**"],
  "rules": { "vite-plus/prefer-vite-plus-imports": "off" }
}
```

- `vp migrate`, `vp lint --fix`, `vp check --fix` 모두 Vite와 Vitest import 재작성에 이 오버라이드를 사용함
- Oxlint는 파일 패턴을 루트 설정 디렉터리 기준으로 매칭하며, 뒤에 오는 일치 오버라이드가 규칙을 다시 켤 수 있음
- 보존된 `vitest`, `@vitest/browser`, `@vitest/browser-preview` import를 공급하는 의존성은 유지됨. 워크스페이스 밖 템플릿이 루트 프로젝트에서 `vitest`를 import하면 루트가 의존성을 유지함
- `tsdown` 개발 의존성을 제거할 때도 `tsdown` import는 `vite-plus/pack`으로 재작성됨

### 권장 워크플로

- 마이그레이션 전
  - 아직 Vite+를 쓰지 않는 프로젝트는 먼저 Vite 7+, Vitest 4+로 업그레이드함
  - 보존해야 할 기존 린트, 포맷, 테스트 설정을 파악함
- 마이그레이션 후
  - `vp install`, `vp check`, `vp test`, `vp build`(라이브러리면 `vp pack`)를 차례로 실행함
- 코딩 에이전트에게 붙여 넣을 마이그레이션 프롬프트를 문서에서 복사할 수 있음

### Vite+ 0.3에서 1.0으로 업그레이드

Vite+ 1.0에는 Vitest 5의 호환되지 않는 변경이 포함되고, 라이브러리 빌드는 tsdown 0.23을 쓴다. 마이그레이션이 이전 러너를 식별할 때까지 프로젝트의 원래 의존성과 lockfile을 유지해야 한다. 의존성을 먼저 갱신하면 v4 동작을 보존하지 못할 수 있다. 워크스페이스 루트에서 다음 중 하나를 따른다.

- 전역 CLI가 있는 경우: 전역 CLI를 목표 1.0 릴리스로 업그레이드한 뒤 `vp migrate --no-interactive`를 실행함. 프리뷰는 프리뷰 설치 방법을 따름
- 전역 CLI가 없는 경우: `^22.18.0 || ^24.11.0 || >=26.0.0`을 만족하는 Node.js로, 프로젝트에 먼저 추가하지 않고 목표 마이그레이터를 패키지 매니저로 실행함

```bash
# pnpm
pnpm dlx --package=vite-plus@1.9.0 vp migrate --no-interactive

# npm
npx --package=vite-plus@1.9.0 vp migrate --no-interactive
```

- `1.9.0`을 목표 릴리스로 바꿈. 프리뷰는 PR의 버전을 쓰고 `vp` 명령 앞에서 `pnpm`이나 `npx`에 `--registry=https://registry-bridge.viteplus.dev`를 넘김
- `--package`의 버전을 명시해 이전 로컬 CLI가 아닌 목표 마이그레이터를 실행해야 함

마이그레이션 후 의존성 설치를 마치고 갱신된 로컬 CLI로 검증한다.

```bash
# pnpm
pnpm install
pnpm exec vp check
pnpm exec vp test
pnpm exec vp build

# npm
npm install
npm exec -- vp check
npm exec -- vp test
npm exec -- vp build
```

- pack 명령을 쓰는 라이브러리는 `vp build` 대신 `vp pack`을 쓰고, 설정된 브라우저, 커버리지, 벤치마크 스위트도 실행함
- 기존 Vite+ 프로젝트에서는 기본 업그레이드 흐름을 쓰고, 프로젝트 설정까지 반복하려면 `--full`을 추가함. 커밋 전에 차단 항목을 해결하고 파일별 보고서를 검토함
- 검증을 통과하면 생성된 v4 호환성 설정을 코드 변경 없이 또는 작은 수정만으로 제거할 수 있는지 확인함. 대규모 테스트 변경이 필요하거나 검증할 수 없으면 당분간 유지함
- 라이브러리는 `vp pack` 성공 후 생성된 tsdown 호환성 설정을 검토하고, 새 기본값을 채택하기 전에 내보낸 import와 선언 파일을 소비자 쪽에서 확인함

### 도구별 마이그레이션: Vitest

Vitest는 `vp migrate`로 자동 마이그레이션된다. `vite-plus`는 업스트림 `vitest@5.1.2`를 `vite-plus/test*` 아래로 재export하므로, node 모드 테스트에는 `vite-plus` 설치 하나로 충분하고 `vitest`를 직접 설치할 필요가 없다.

- 브라우저 모드에서는 `vite-plus`에 포함된 기본 브라우저 런타임(`@vitest/browser`)과 Preview 프로바이더(`@vitest/browser-preview`)를 쓸 수 있음
- Playwright나 WebDriverIO를 쓰려면 opt-in 프로바이더(`@vitest/browser-playwright`, `@vitest/browser-webdriverio`)와 프레임워크 peer(`playwright`, `webdriverio`)가 추가로 필요함
- `vp migrate`는 번들된 Vitest 버전의 Playwright 프로바이더를 추가하고 프레임워크 peer를 보장함. `vite-plus/test/browser-playwright`에서 import 가능함
- WebDriverIO는 커뮤니티가 관리하는 `@vitest/browser-webdriverio`에서 import함. 마이그레이션은 레거시 Vite+ 프로바이더 import를 복원하고, 프로바이더 버전을 최소 `5.0.0`으로 맞추고, 번들 러너와 일치하는 `@vitest/browser` 오버라이드를 추가함. 이후 프로바이더 업그레이드와 프레임워크 peer는 직접 관리함

수동으로 마이그레이션하면 모든 import를 `vite-plus/test*`로 바꾼다.

```ts
// before
import { playwright } from '@vitest/browser-playwright';
import { describe, expect, it, vi } from 'vitest';
import { defineConfig } from 'vitest/config';

const { page } = await import('@vitest/browser/context');

// after
import { defineConfig } from 'vite-plus';
import { describe, expect, it, vi } from 'vite-plus/test';
import { playwright } from 'vite-plus/test/browser-playwright';

const { page } = await import('vite-plus/test/browser/context');
```

- `declare module 'vitest'`, `declare module '@vitest/browser*'` 타입 확장은 의도적으로 재작성하지 않음. `vite-plus/test*`는 업스트림 `vitest*`의 얇은 재export라 타입 확장이 업스트림 모듈 식별자를 대상으로 해야 올바르게 병합되기 때문임

### 도구별 마이그레이션: tsdown

`vp migrate`는 `pack` 블록과 `tsdown.config.*`의 지원되는 정적 옵션을 tsdown 0.23에 맞게 갱신한다. 기존 Vite+ 프로젝트와 워크스페이스 패키지에서도 `--full` 없이 실행된다.

- 프로젝트에 설치된 tsdown이 0.23보다 오래되었거나 버전을 알 수 없으면, 이전 기본값을 보존하려고 해당 설정이 없을 때 `deps.resolveDepSubpath: true`와(ATTW 검사가 켜져 있으면) `attw.profile: 'strict'`를 삽입함
- Vite+ pack 설정은 설치된 `vite-plus/dist/toolchain.json`을 읽음. 마이그레이션 전에 이미 `vite-plus/pack`을 import하는 `tsdown.config.*`도 포함됨. 독립 tsdown 설정은 설치된 tsdown 버전을 씀
- 이 매니페스트가 없는 오래된 Vite+ 설치는 레거시 기본값을 유지하고, 이미 tsdown 0.23 이상을 쓰는 프로젝트는 이 기본값을 받지 않음
- 삽입된 설정에는 문서 링크와 제거 안내가 담긴 `tsdown <0.23 compatibility` 주석이 붙고, 명시적 설정은 바뀌지 않음

첫 `vp pack` 실행까지는 이 설정을 유지하고, 검증 후 새 기본값을 채택할 수 있는지 검토한다.

- `deps.resolveDepSubpath: true`를 제거하면 외부 서브패스 import가 작성된 그대로 보존됨. 소비자가 내보낸 import를 해석할 수 있는지 확인해야 함
- 삽입된 `attw.profile: 'strict'`를 제거하면 `esm-only` 해석 프로필이 선택되어 `node10`과 CommonJS 해석 검사를 건너뜀. 그 검사가 필요하면 `strict`를 유지함
- 채택한 설정의 생성 주석도 함께 지우고, 변경마다 `vp pack`과 소비자 검사를 실행함

`tsdown.config.ts`를 쓰던 프로젝트는 옵션을 `vite.config.ts`의 `pack` 블록으로 옮기고 `tsdown.config.ts`를 삭제한다.

```ts
// tsdown.config.ts
import { defineConfig } from 'tsdown';

export default defineConfig({
  entry: ['src/index.ts'],
  dts: true,
  format: ['esm', 'cjs'],
});
```

```ts
// vite.config.ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    entry: ['src/index.ts'],
    dts: true,
    format: ['esm', 'cjs'],
  },
});
```

### 도구별 마이그레이션: lint-staged

Vite+는 lint-staged를 `vite.config.ts`의 자체 `staged` 블록으로 대체한다. `vp staged`는 독립 lint-staged 설정 파일이 아니라 `staged` 블록에서 설정을 읽는다. JSON이 아닌 형식의 독립 `.lintstagedrc`와 `lint-staged.config.*`는 자동으로 마이그레이션되지 않는다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  staged: {
    '*': 'vp check --fix',
  },
});
```

- 워크플로를 소유한 기존 훅 정책이 없으면 `vp migrate`가 지원되는 lint-staged 규칙을 옮기고 이전 설정과 의존성을 제거할 수 있음
- 기존 훅 도구가 보존되면 그 훅 정책을 수동으로 변환할 때까지 lint-staged를 그대로 둠

### 도구별 마이그레이션: Git 훅 도구

- `vp migrate`는 Husky 설정을 자동 변환하지 않음. Husky가 감지되면 훅, 라이프사이클 스크립트, 설정, 의존성을 그대로 두고 경고를 표시함
- 프로젝트가 소유한 기존 Vite+ 훅도 보존되며, 기존 훅 정책이 없을 때만 기본 staged 워크플로를 도입함
- `lefthook`, `simple-git-hooks`, `yorkie`를 쓰면 프롬프트에서 훅 설정을 고르거나 `--hooks`를 줘도 기존 설정을 그대로 두고 경고함

이런 도구를 수동으로 Vite+로 옮기는 순서는 다음과 같다.

1. staged 파일 명령을 `vite.config.ts`의 `staged` 블록으로 옮김
2. 라이프사이클 스크립트가 `vp config`를 실행하도록 갱신함
3. `vp staged`를 실행하는 Vite+ 훅을 `.vite-hooks/pre-commit`에 만듦
4. `vp hooks enable`(또는 `vp config`)로 디스패처를 설치하고 `core.hooksPath`를 설정함
5. Vite+ 훅이 동작하는 것을 확인한 뒤 이전 도구의 설정과 의존성을 제거함

- `vp hooks status`로 디스패처가 활성인지 확인하고, 이 클론에서 끄려면 `vp hooks disable`을 씀

### 예시

```bash
# 현재 프로젝트 마이그레이션
vp migrate

# 특정 디렉터리 마이그레이션
vp migrate my-app

# 프롬프트 없이 실행
vp migrate --no-interactive

# 마이그레이션 중 에이전트와 에디터 설정 작성
vp migrate --agent claude --editor zed
```

## 마이그레이션 규칙 (Migration Rules)

> 원문: https://viteplus.dev/guide/migrate-rules

`vp migrate`가 프로젝트에 정확히 무엇을 하는지(의존성 갱신, 소스 import와 패키지 스크립트 재작성, 패키지 매니저 설정 조정)를 설명하는 참고 문서다. "마이그레이션 전에 할 일"을 제외한 나머지는 모두 자동 동작이다.

### 마이그레이션 전에 할 일

1. `vp upgrade`로 전역 CLI가 최신 마이그레이션 규칙을 갖게 함. 프로젝트의 로컬 `vite-plus`가 더 오래되었으면 마이그레이션이 전역 CLI에 위임하므로 차단 요소가 아님
2. 필요하면 프로젝트를 Vite 7+, Vitest 4+로 올림
3. 워크스페이스 루트에서 `vp migrate`를 실행함. 자동화 환경에서는 `--no-interactive`를 씀
4. 변경된 매니페스트, 패키지 매니저 설정, 소스 재작성, 생성된 lockfile을 모두 검토함
5. `vp install`, `vp check`, `vp test`, `vp build`로 검증함

마이그레이션은 멱등이다. 성공한 뒤 다시 실행해도 diff가 생기지 않아야 한다.

### 업그레이드와 전체 설정

이미 `vite-plus`에 의존하는 프로젝트에서 `vp migrate`는 업그레이드만 한다. 의존성과 패키지 매니저 설정을 갱신하고 import를 마무리할 뿐 프로젝트 설정은 건드리지 않는다.

- `--full`: git 훅, 에디터 설정, 에이전트 파일, ESLint, Prettier, tsup, tsx 마이그레이션, 프레임워크 심, tsconfig `baseUrl` 수정, Volta에서 `.node-version`으로 변환 같은 설정 작업도 실행함
- `--full`은 기존 Renovate 설정에 `group:vitePlus` 프리셋이 있는지도 확인함
- `--hooks`, `--agent`, `--editor`는 `--full` 없이 해당 설정 작업 하나만 켬
- 기본 업그레이드가 적용 가능한 설정 작업을 건너뛰면 `vp migrate --full`을 실행하라는 힌트를 출력함. 타입 체크를 하는 ts-node 명령이나 `require('ts-node').register()` 호출처럼 `--full`을 써도 경고와 함께 그대로 남는 러너 사용에는 힌트를 출력하지 않음
- Vite+가 아닌 새 프로젝트는 항상 전체 마이그레이션을 실행함

### Oxlint JSON 상속

`.oxlintrc.json`이나 `.oxlintrc.jsonc`가 `extends`를 쓰면 `vp migrate`는 각 파일 경로를 그것을 선언한 설정 기준으로 해석한다. 공유 TypeScript 설정을 만들어 `lint.extends`로 import하며 중첩 상속도 포함한다. Oxlint는 기존 병합 순서, 규칙 심각도, 오버라이드를 그대로 적용하고, 일반 `vp lint`는 `-c` 플래그 없이 마이그레이션된 규칙을 쓴다.

- ESM 프로젝트를 가정함. 공유 설정은 형제 `.ts` 파일이 되고, JavaScript와 TypeScript 설정의 import는 `.js` 지정자를 씀(컴파일러 설정 변경 없이 생성된 소스로 해석됨)
- 파일 수준 TypeScript pragma는 생성된 import 앞에 유지됨
- 공유 설정을 소유한 워크스페이스를 포함해 워크스페이스 소비자는 같은 생성 모듈을 재사용하고, 마이그레이션 기본값은 각 워크스페이스의 로컬 `lint` 블록에 남음
- 공유 설정은 이 TypeScript 파일을 수정해 갱신함. 원본 JSON/JSONC는 다른 소비자를 위해 남지만, 원본을 수정해도 마이그레이션된 설정은 바뀌지 않음
- JS 플러그인 선언은 원래 설정이나 오버라이드에 남고, 상대 플러그인 경로는 런타임에 `fileURLToPath(new URL(..., import.meta.url))`로 절대 경로가 됨
- 명시적으로 상속된 `typeAware`, `typeCheck` 설정이 마이그레이션 기본값보다 우선함
- 공유 설정 소유자는 `env`, `globals`, `settings`, `ignorePatterns`를 공유 모듈 참조를 통해 자기 `lint` 블록 최상위에 유지함. 이 필드 수정은 소유자에만 적용되고 다른 소비자는 상속하지 않음
- 생성 모듈에는 소스 마커가 들어가 이후 재실행 시 사용자 수정을 덮어쓰지 않고 재사용함. 일치하는 마커가 없는 기존 모듈은 충돌로 남음
- 병합 실패나 기존 `lint` 블록은 Vite 설정에 보류 마커를 남겨, 충돌 해결 후 재시도할 수 있음. 성공하면 마커가 제거되고 완료 마커가 기록됨
- 공유 설정 import는 리터럴 경로를 써서 `#`, `%`가 든 파일 이름도 해석됨. `?`나 리터럴 백슬래시가 든 상대 경로는 수동 마이그레이션이 필요함(Vite는 `?`를 쿼리 구분자로, TypeScript는 백슬래시를 경로 구분자로 취급함)
- 파일 누락, 잘못된 JSON, 상속 순환, 출력 파일 충돌, Vite 설정 디렉터리 기준으로 다르게 해석되는 패키지 로컬 플러그인은 경고를 내고 원래 설정을 유지함
- 프로젝트나 워크스페이스 밖 설정, `node_modules` 안 설정, CommonJS Vite 설정, 기존 `lint` 블록은 수동 병합이 필요함
- `vp lint`는 여전히 `lint.extends`의 문자열 경로를 거부함. 경로 해석은 마이그레이션 중에만 일어남

### pack 설정

`vp migrate`는 `vite.config.*`의 정적 `pack` 객체와 `tsdown.config.*`에서 export된 객체를 tsdown 0.23에 맞게 갱신한다. `--full` 없이도 기존 Vite+ 프로젝트와 워크스페이스 패키지에 적용되며, 배열과 `defineConfig` 콜백이 직접 반환하는 객체도 지원한다. JSON tsdown 설정은 `vite.config.ts`로 병합된 뒤 같은 갱신을 받는다.

| 이전 옵션 | 갱신된 옵션 |
| --- | --- |
| `bundle: false` | `unbundle: true` |
| `bundle: true` | 제거(번들링이 기본값으로 유지됨) |
| `outExtension` | `outExtensions` |
| `publicDir` | `copy` |
| `removeNodeProtocol: true` | `nodeProtocol: 'strip'` |
| `injectStyle` | `css.inject` |
| `inlineOnly` / `deps.onlyAllowBundle` | `deps.onlyBundle` |
| `noExternal` | `deps.alwaysBundle` |
| `skipNodeModulesBundle: true` / `deps.skipNodeModulesBundle: true` | `deps.neverBundle: true` |
| `dts.tsgo` / `dts.oxc` | `dts.generator`로 선택, 생성기 옵션 객체는 유지하고 불리언 플래그는 제거 |
| `dts.cjsReexport` | 제거(tsdown이 CJS 선언을 따로 생성함) |
| `tsdown`이나 `vp pack` 스크립트의 `--public-dir` | `--copy` |

- 최종 의존성 설치 전에 설치된 tsdown 버전을 확인함. 0.23 이상이면 호환 기본값을 넣지 않고, 이전이거나 알 수 없으면 `deps.resolveDepSubpath`가 없을 때 `true`로, ATTW 검사가 켜져 있고 프로필이 없으면 `profile: 'strict'`로 설정함. `false`를 포함한 명시적 값은 바뀌지 않음
- `noExternal`은 매처 표현식, 참조, 콜백 메서드를 보존한 채 `deps.alwaysBundle`로 옮겨짐. 기존 `deps.alwaysBundle` 값은 그대로임
- `external`이 `skipNodeModulesBundle`과 함께 있으면 정적 매처와 로컬 상수 참조를 `inputOptions.external`로 옮긴 뒤 `deps.neverBundle`을 설정함. 지원하지 않는 매처, 충돌하는 `inputOptions`, 선언 전용 의존성 규칙은 pack 객체를 그대로 두고 수동 마이그레이션 경고를 냄
- 변환은 설정 코드를 평가하지 않음. 스프레드, 계산된 키, 중복 키, 구/신 옵션 충돌은 수동 검토가 필요하고 동적 불리언 선택자는 그대로 남음
- 마이그레이션 후 `vp pack`으로 결과를 확인함. Node.js 요구사항, TypeScript 모듈 해석, 프로그래밍 방식 `build()` 반환값은 따로 검토해야 함

#### TypeScript Go 선언 빌드

TypeScript 5나 6을 쓰면서 선언 빌드에 `@typescript/native-preview`를 고른 패키지는 Vite+를 올릴 때 `vp migrate`를 실행한다.

- `pack.dts.generator: 'tsgo'`와 이전 문법 `dts.tsgo: true`를 인식함
- 컴파일러를 공급하는 패키지에 TypeScript 7.1 이상을 설치하고, 다른 사용처가 없으면 프리뷰 의존성을 제거함. 번들 선언 플러그인이 지원하는 안정 릴리스를, 그것이 없으면 베타나 RC를 고름. 같은 컴파일러를 공유하는 패키지는 새 `tsc` 명령을 받음
- 이미 `typescript@7.0`으로 선언을 빌드하는 프로젝트는 그대로 쓸 수 있음
- 고전 TypeScript API가 필요하면(그 API를 import하는 패키지, `typescript` peer 범위가 새 버전을 제외하는 패키지나 직접 의존성, 같은 컴파일러로 `generator: 'tsc'`를 고른 설정) TypeScript 6 이하를 유지하고 `generator: 'tsgo'`를 `generator: 'tsc'`로 바꾼 뒤 보고함
- 다른 패키지가 같은 설정을 TypeScript 7로 이미 빌드하면(TypeScript 7은 `tsc`를 실행할 수 없음) 설정과 `@typescript/native-preview`를 그대로 두고 충돌을 보고함
- 동적 컴파일러 선택이나 커스텀 `tsgo.path`가 있는 설정, 변수 선언과 마지막 `return` 외의 문장이 있는 설정 함수는 검토 대상으로 보고하고 컴파일러를 바꾸지 않음
- 선언에 소스 맵을 쓰면 tsconfig에 `compilerOptions.declarationMap: true`를 설정해야 TypeScript 7에서 `vp pack`이 TypeScript 소스를 가리키는 선언 맵을 씀

`vp migrate` 없이 Vite+를 올리면 `@typescript/native-preview`를 쓰는 패키지에서 `vp pack`이 다음과 같은 오류로 멈춘다.

```text
The selected TypeScript version does not support tsgo. Install `typescript@7.1.0-beta` or newer, or set `tsgo.moduleUrl` to a compatible version.
```

이때는 마이그레이션과 같은 변경을 직접 한다.

1. pack 설정에서 `dts.tsgo: true`를 `dts.generator: 'tsgo'`로 바꿈
2. `vp pack`이 로드하는 `typescript`를 찾음. 설치된 `@voidzero-dev/vite-plus-core`에서 해석되는 것으로, 보통 워크스페이스 루트 소유임. pnpm에서 자체 `vite-plus`와 `typescript`를 선언한 패키지는 `vp run`으로 시작해도 자기 컴파일러를 로드함
3. 고전 TypeScript API가 필요 없으면 그 패키지의 `typescript`를 7.1 이상으로 올리고 `generator: 'tsgo'`를 유지함
4. `typescript`를 import하는 코드, `knip`이나 TypeDoc 같은 도구, 라이브러리 peer 범위가 TypeScript 6 이하를 요구하면 그 버전을 유지하고 `generator: 'tsc'`로 바꿈
5. `tsgo`를 실행하는 스크립트와 이 패키지를 import하는 코드가 없으면 `@typescript/native-preview`를 제거함
6. `generator: 'tsgo'`로 소스 맵을 쓰면 tsconfig에 `compilerOptions.declarationMap: true`를 설정함

TypeScript 6을 유지하면서 `tsgo`로 선언을 빌드하려면 TypeScript 7.1 이상을 `npm:typescript` 별칭 `typescript-next` 같은 두 번째 이름으로 설치하고 `pack.dts.tsgo.moduleUrl`이 가리키게 한다.

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    dts: {
      generator: 'tsgo',
      tsgo: { moduleUrl: import.meta.resolve('typescript-next') },
    },
  },
});
```

- 두 패키지 모두 `tsc` 실행 파일을 설치해 패키지 매니저가 `typescript-next` 쪽을 링크할 수 있고, 그러면 기존 `tsc` 스크립트가 TypeScript 7을 실행함. 고전 컴파일러를 쓰려면 `node ./node_modules/typescript/bin/tsc --noEmit`처럼 경로로 실행함

### 태스크 캐시 설정

`vp migrate`는 각 태스크 최상위의 `env`, `untrackedEnv`, `input`, `output`을 태스크의 `cache` 객체로 옮긴다. `vite.config.*`의 정적 `run.tasks` 객체를 갱신하며, `--full` 없이 기존 Vite+ 프로젝트와 워크스페이스 패키지에도 적용된다.

| 이전 태스크 설정 | 갱신된 태스크 설정 |
| --- | --- |
| `cache` 없음 | 옮긴 설정으로 `cache` 추가 |
| `cache: true` | `true`를 옮긴 설정으로 교체 |
| `cache: { ... }` | 기존 객체에 옮긴 설정 추가 |

```ts
// Before
build: {
  command: 'vp build',
  env: ['NODE_ENV'],
  input: [{ auto: true }, '!dist/**'],
},

// After
build: {
  command: 'vp build',
  cache: {
    env: ['NODE_ENV'],
    input: [{ auto: true }, '!dist/**'],
  },
},
```

- 옮긴 설정은 텍스트와 들여쓰기를 유지하고, 이후 포맷팅 단계가 `cache` 안으로 들여씀. 설정 바로 위 줄의 주석과 같은 줄 뒤의 `//` 주석도 함께 옮겨짐
- 다음 경우에는 태스크를 그대로 두고 수동 마이그레이션 경고를 출력함
  - 스프레드, 또는 계산되거나 이스케이프되거나 중복된 키
  - `input() { ... }`처럼 메서드로 쓴 설정
  - 옮길 설정과 쉼표 사이, 또는 `cache`의 마지막 설정 뒤에 있는 주석
  - `cache`에 이미 같은 설정이 있음
  - `cache` 값이 `true`나 객체 리터럴이 아님
- export된 설정 자체가 아닌 객체(설정이 참조하는 변수, `mergeConfig`에 넘긴 객체)의 태스크도 경고함. 다른 모듈에서 만든 태스크는 감지하지 못하므로 직접 옮겨야 하며, `vp run`이 아직 옮겨야 할 태스크를 모두 나열함
- `cache: false`면 옮긴 설정이 효과가 없으므로 제거할지 캐싱을 켤지 결정해야 함
- 그 밖에 최신 상태인 프로젝트에서는 나머지 마이그레이션 없이 이 경고만 출력함

### 의존성 규칙

마이그레이션은 프로젝트의 패키지 매니저 선언 정책을 보존한다. 기존 `packageManager`나 `devEngines.packageManager`가 기준이 되고, lockfile에만 의존하는 프로젝트는 고정되지 않은 상태로 남는다. 마이그레이션이 설치에 쓴 패키지 매니저 버전이 기여자나 CI가 정확히 맞춰야 하는 새 요구사항이 되지는 않는다. 선언되지 않은 패키지 매니저를 추론하면 경고를 출력하고 명시적 고정을 원하는 프로젝트에 `vp env pin`을 안내한다.

| 의존성 | 처리 방식 |
| --- | --- |
| `vite-plus` | 마이그레이션하는 패키지에 추가. 일반 범위는 직접 또는 카탈로그를 통해 구체적 목표 버전으로 다시 고정 |
| `vite` | 기존 선언을 유지하고 코어 별칭을 가리키게 함. `vite-plus`만 쓰는 pnpm 패키지는 새 `vite` 항목이 필요 없음 |
| `vitest` | 일반적인 node 모드에서는 `vite-plus`가 전이적으로 제공하므로 제거. 직접 필요할 때만 유지하거나 추가 |
| `@vitest/*` | 직접 설치된 lockstep 패키지를 번들 Vitest 버전에 맞춤 |
| `@voidzero-dev/vite-plus-test` | 의존성, overrides, resolutions, 카탈로그 별칭 모두에서 제거하고 import를 `vite-plus/test*`로 재작성 |

- Vite+가 Oxlint, Oxfmt, tsdown, `@vitest/browser`, `@vitest/browser-preview`를 번들하므로 이들의 `devDependencies` 항목을 제거함
- 다만 `dependencies`, `optionalDependencies`, `peerDependencies`에도 나열한 패키지는 개발용 사본을 포함해 모든 선언을 유지함. 그 패키지는 도구를 배포하거나 실행하며 소비자가 Vite+를 쓰지 않을 수 있기 때문임. 예를 들어 tsdown 플러그인은 `tsdown`을 peer와 devDependency로 유지하고 `tsdown` import도 `vite-plus/pack`으로 바꾸지 않음
- 같은 규칙이 마이그레이션이 대체하는 도구(ESLint와 플러그인, Prettier와 `prettier-plugin-*`, lint-staged, tsup, tsx, oxnode, ts-node)에도 적용됨. tsup을 유지하는 패키지는 tsup 설정과 스크립트도 유지함

#### 버전 선택

- `vite-plus`는 `latest` dist-tag가 아니라 마이그레이션을 실행하는 CLI의 구체적 버전으로 고정함
- `vite` 별칭은 같은 Vite+ 릴리스의 `@voidzero-dev/vite-plus-core`를 가리킴
- `catalog:`나 이름 있는 카탈로그 참조는 유지하고, 참조된 카탈로그 값을 구체적 목표로 갱신함
- `workspace:`, `file:`, `link:`, `npm:`, `github:`, Git URL, HTTP URL 같은 의도적 프로토콜 고정은 보존함
- 루트 매니페스트뿐 아니라 모든 워크스페이스 패키지를 조정함. 공유 오버라이드와 카탈로그는 루트에, peer를 공급하는 의존성은 필요한 각 패키지에 둠

#### Vite와 오버라이드

- pnpm 패키지는 `vite`를 선언하지 않고도 `vite-plus`를 쓸 수 있음. `vite-plus`가 코어로 별칭된 `vite` 의존성을 포함해 Vitest의 필수 peer를 제공함. 워크스페이스 오버라이드는 다른 Vite 소비자를 위해 유지함
- 패키지가 Vite+ 관리 `vitest`를 직접 설치하면 pnpm 11.18.0 이상은 Vitest가 자동 설치하는 Vite peer에 워크스페이스 오버라이드를 적용함. 이전 pnpm에서는 `vite` 선언이 없을 때 `devDependencies.vite`에 코어 별칭을 추가해 `@cloudflare/vitest-plugin` 같은 플러그인이 `vp test`와 같은 Vitest 러너에 테스트를 등록하게 함
- 패키지의 공개 `peerDependencies.vite` 범위는 보존함. 이 범위가 유일한 Vite 선언이면 워크스페이스의 코어 별칭을 `devDependencies.vite`에 추가함. pnpm 8, 9에서 `auto-install-peers=false`일 때 Vitest의 Vite peer가 빠지거나 pnpm 8이 업스트림 Vite를 설치할 수 있기 때문임
- 루트 오버라이드가 있다는 이유만으로 직접 `vite` 선언을 제거하지 않음
- 일반 별칭이나 오래된 별칭은 정규화하고 이름 있는 카탈로그 참조는 유지함
- npm이나 Bun 오버라이드에서 패키지 자체 고정(`"."`)을 설정하거나 제거할 때 `overrides.vite.postcss` 같은 하위 항목은 유지함
- pnpm에서 관리 오버라이드 키는 `vite@*`, `vitest@*`처럼 명시적 `@*` 범위를 씀. 키만 쓰면 `catalog:`까지 매칭되어 `vp up`이 그 참조를 구체적 버전으로 바꿔 버리기 때문임. `@*`는 전이 의존성과 peer 선언의 semver 범위에만 적용되고 `catalog:` 참조는 카탈로그에 맡김. 키만 쓴 프로젝트는 마이그레이션이 이 형식의 키로 바꿈
- Bun은 peer 해석기를 위해 코어 별칭을 직접 의존성으로 미러링하고, npm 브라우저 프로바이더 레이아웃은 중첩 Vitest 패키지가 `vite`를 해석하도록 최상위 `vite` 엣지가 필요할 수 있음

#### Vitest가 직접 필요한 경우

다음 중 하나라도 해당하면 번들 버전과 정확히 같은 패키지 로컬 `vitest`를 유지하거나 추가한다.

- 설치된 의존성에 선택적이지 않은 `vitest` peer가 있음(정확한 버전이든 범위든)
- 패키지가 Vitest 브라우저 모드나 opt-in 브라우저 프로바이더를 씀
- 소스나 TypeScript 설정에 업스트림 `vitest` 참조가 남아 있음
- 패키지가 `@nuxt/test-utils`를 선언함
- 의존성 메타데이터를 얻을 수 없고 기존 직접 `vitest`가 알 수 없는 필수 peer를 만족시키고 있을 수 있음

- 설치된 peer 메타데이터를 읽어 감지하므로 이름에 `vitest`가 없는 `vite-plugin-gherkin` 같은 통합도 처리됨
- 해당 패키지에만 `vitest`를 추가하고, 지원되면 기존 카탈로그 참조를, 아니면 정확한 번들 버전을 씀. 그래프가 단일 Vitest 버전으로 해석되도록 일치하는 워크스페이스 오버라이드나 resolution을 유지함
- peer 선언만으로는 Vitest를 설치하지 않음. 남는 `peerDependencies.vitest`가 제거될 카탈로그 항목을 쓰면 먼저 공개 peer 범위로 해석함

#### Vitest 생태계 패키지

공식 `@vitest/*` 패키지는 대체로 Vitest와 함께 배포된다. `@vitest/coverage-v8`, `@vitest/coverage-istanbul`, `@vitest/ui`, `@vitest/web-worker`처럼 프로젝트가 직접 설치한 패키지를 맞춘다.

- 카탈로그를 지원하면 툴체인 카탈로그로 참조함. 기존 `catalog:`/`catalog:<name>` 참조는 보존하고, 없는 패키지에는 카탈로그 항목을 추가하고, 각 항목을 번들 Vitest 버전으로 갱신함
- 카탈로그를 지원하지 않으면(npm, 독립 bun 프로젝트, 카탈로그 이전 pnpm/Yarn) 구체적 번들 버전을 씀
- 맞추지 않는 패키지: 자체 버전 라인을 따르는 `@vitest/eslint-plugin`, 오래된 릴리스에서 멈춰 Vitest 4 버전이 없는 `@vitest/coverage-c8`, 자체 호환 버전을 유지하는 서드파티 `vitest-*` 통합
- 브라우저 모드에서는 보존된 import가 쓰면(예: `@vitest/browser/context`는 `@vitest/browser`가 필요함) `@vitest/browser`, `@vitest/browser-preview` 선언을 유지하고, 아니면 직접 의존성에서 제거함
- Playwright 프로바이더는 opt-in으로 남고, `@vitest/browser-playwright`에 번들 Vitest 버전을 쓰며 `playwright` peer를 함께 설치함. 레거시 `vitest/browser-playwright`, `vitest/browser/providers/playwright`, `vitest/plugins/browser-playwright` 별칭도 재작성 전에 감지함
- 제거된 Vite+ WebDriverIO 별칭은 `@vitest/browser-webdriverio`로 복원하고, 프로바이더가 없으면 `^5.0.0`을 추가함. 오래된 버전은 올리고 `5.0.0` 미만을 허용하는 범위는 좁히며, 오래된 프로바이더를 강제하는 오버라이드는 제거함. `webdriverio` peer와 번들 Vitest에 맞는 `@vitest/browser` 오버라이드(Yarn은 `resolutions`)를 추가함

### 소스 재작성 규칙

루트 린트 설정이 `vite-plus/prefer-vite-plus-imports`를 끈 파일에서는 Vite와 Vitest import 재작성을 건너뛴다.

#### `vite` import

`vite`와 `vite/*` import는 설정 진입 파일(`vite.config.*`, `vitest.config.*`, 마이그레이션이 해석한 설정 파일)에서만 `vite-plus`로 재작성한다. 나머지 파일은 `vite` import를 유지한다.

- `vite-plus`가 Vite의 공개 API를 모두 포함하지는 않음. 직접 소유한 것은 `defineConfig`, `defineProject`, `lazyPlugins`, `resolveConfigFromFile`뿐이라, `createBuilder`나 `loadConfigFromFile` 같은 통과 심볼(`typeof import('vite')` 타입 위치 포함)을 재작성하면 깨질 수 있음
- 재작성하지 않은 `vite` import도 Vite+ 프로젝트에서는 `@voidzero-dev/vite-plus-core` 별칭으로 해석됨
- 플러그인 패키지(`vite-plugin-`이나 `unplugin-`으로 시작하는 스코프 없는 이름, 또는 `peerDependencies`/`dependencies`에 `vite`가 있는 패키지)는 설정 파일에서도 재작성을 건너뜀
- `vite/rolldown`과 `vite/rolldown/*`은 `vite-plus`가 그 서브패스를 export하지 않으므로 재작성하지 않음
- `declare module 'vite'` 확장도 같은 규칙으로 설정 파일 밖에서는 보존됨. 코어 별칭을 통해 `vite-plus`의 `defineConfig`가 쓰는 `UserConfig`와 같은 모듈에 도달하므로 계속 동작함. `vite-plus`는 `UserConfig` 심볼을 export하지 않으므로 `declare module 'vite-plus'`로 바꾸면 병합 대상이 없음

#### `vitest`와 브라우저 import

- 일반 `vitest`, `vitest/*` import는 `vite-plus/test*`로 재작성함
- 레거시 Playwright, WebdriverIO 프로바이더 import는 재작성 전에 감지해 선택적 프로바이더 의존성을 잃지 않게 함
- 스코프 `@vitest/browser*` import는 대응하는 `vite-plus/test/browser*` export로 재작성하고 필요하면 opt-in 프로바이더를 준비함
- 기존 `vite-plus/test*` import는 그대로 둠

#### Oxlint JS 플러그인 import

Vite+가 Oxlint를 번들하므로 독립 `oxlint` 의존성은 제거된다. 그러면 사용자 Oxlint JS 플러그인의 작성 API import가 해석되지 않아 `vp lint`가 플러그인을 로드하지 못하므로, 마이그레이션이 import를 Vite+로 돌린다.

- `@oxlint/plugins` → `vite-plus/lint/plugins`
- `oxlint/plugins-dev` → `vite-plus/lint/plugins-dev`
- `defineRule`, `definePlugin`, `Context` 같은 작성 API 바인딩을 가져오는 `oxlint` → `vite-plus/lint/plugins`(예전 Oxlint는 이 API를 메인 진입점에서 노출했음)
- Vite+를 통한 import는 항상 번들된 Oxlint 버전과 일치함
- 그대로 두는 형태: `defineConfig`, `OxlintConfig`, `OxlintOverride` 같은 설정용 API만 가져오는 `oxlint` import, default와 namespace `oxlint` import, 부수 효과만 있는 `oxlint` import
- `oxlint`나 `@oxlint/plugins`를 `dependencies`, `optionalDependencies`, `peerDependencies`에 선언한 패키지는 건너뜀
- 소스, 패키지 import 별칭, 빌드된 플러그인(`dist`, `build`, `out` 같은 무시된 출력 포함)이 아직 참조하면 `@oxlint/plugins` 개발 의존성을 유지함

#### esbuild 압축

Vite 8은 esbuild를 설치하지 않으므로 `build.minify: 'esbuild'`, `build.cssMinify: 'esbuild'`는 업그레이드 후 빌드를 실패시킨다. 마이그레이션은 `vite.config.*`의 최상위와 `environments.<name>.build` 아래에서 이 값을 찾아 선택지를 묻는다.

- Switch(기본값, `--no-interactive`에서는 유일한 선택): 각 값을 `true`로 설정함. Vite 8은 JavaScript를 Oxc로, CSS를 Lightning CSS로 압축함
- Keep esbuild: `devDependencies`에 `esbuild`를 추가하고 설정을 그대로 둠

내장 압축기는 `esbuild` 옵션의 압축 설정을 읽지 않으므로, 이를 쓰던 빌드의 압축기를 바꾸면 해당 설정을 경고로 알린다.

- Oxc는 `esbuild.drop`, `esbuild.pure`를, Lightning CSS는 `esbuild.charset`, `esbuild.legalComments`를 무시함
- JavaScript 설정은 `build.rolldownOptions.output.minify`로 옮기거나, CSS 출력을 확인하거나, esbuild를 유지함
- `esbuild.supported` 대신 `build.target`을 설정함(Oxc는 target 기준으로 문법을 낮춤)
- `esbuild.banner`, `esbuild.footer` 대신 `build.rolldownOptions.output.postBanner`, `postFooter`를 씀
- 전환 후 Vite는 `esbuild.define`을 TypeScript와 JSX 모듈에만 적용하므로 최상위 `define`을 씀
- `legalComments: 'none'`처럼 Vite 기본값과 같은 값이어도 설정이나 플러그인이 제공하면 대상이 됨

- 자기 `package.json`이나 워크스페이스 루트에 `esbuild`를 선언한 프로젝트는 빌드가 여전히 동작하므로 수정하지 않음
- 설정을 실행하지 않고 읽을 수 있는 리터럴 값만 수정하며, 인라인 tsup 설정처럼 마이그레이션을 멈출 수 있는 단계 뒤에 수정해 재실행 시에도 값을 찾을 수 있게 함
- 전환 후 `vp build`처럼 프로덕션 모드로 설정을 해석해, `mode` 삼항 연산자나 빌드 옵션을 반환하는 헬퍼처럼 다른 경로로 여전히 esbuild를 고르면 경고하고 값을 남겨 둠
- `package.json` 스크립트가 `vite build --ssr`를 실행하면 그 빌드처럼 설정을 별도 프로세스로 해석해 SSR 환경도 확인함

#### 재작성하지 않는 것

- `declare module 'vitest'`, `declare module '@vitest/browser*'`: 모듈 확장은 업스트림 모듈 식별자를 유지해야 함
- `compilerOptions.types`, `require.resolve`, `import.meta.resolve`, `vitest/package.json` 같은 남는 참조는 패키지 로컬 Vitest가 필요함
- `@nuxt/test-utils`를 선언한 패키지는 패키지 전체에서 모든 `vitest`, `vitest/*` 모듈 지정자를 보존함. Nuxt 변환이 업스트림 식별자를 요구하고, 아니면 중복 `vi` import를 주입할 수 있음. 형제 패키지나 스코프 `@vitest/browser*` import에는 적용되지 않으며, `prefer-vite-plus-imports` 린트 규칙도 같은 예외를 따름

### 패키지 스크립트 재작성 규칙

`package.json` 스크립트에서 Vite+ 툴체인이 제공하는 명령을 인자를 유지한 채 재작성한다.

| 이전 | 이후 |
| --- | --- |
| `vite` | `vp dev` 또는 대응하는 `vp` 하위 명령 |
| `vitest` | `vp test` |
| `oxlint` | `vp lint` |
| `oxfmt` | `vp fmt` |
| `tsdown` | `vp pack` |
| `lint-staged` | `vp staged` |
| `eslint` | 선택적 마이그레이션 실행 시 `vp lint` |
| `prettier` | 선택적 마이그레이션 실행 시 `vp fmt` |
| `tsup` | 선택적 마이그레이션 실행 시 `vp pack` |
| `tsx` | 선택적 마이그레이션 실행 시 `vpx` |
| `oxnode` | 선택적 마이그레이션 실행 시 `vpx` |
| `ts-node` | 지원되는 transpile-only 명령에 한해 `vpx` |

`bunx`로 실행하는 명령은 `bunx`와 `--bun` 플래그를 보존하고 관리 대상 명령만 재작성한다. `run`이나 `--` 같은 실행기 구분자 뒤의 `bunx`에도 적용된다. 예외로 `bunx tsx`는 `vpx`가 되고 `bunx --bun tsx`는 tsx를 유지한다.

| 이전 | 이후 |
| --- | --- |
| `bunx --bun vite build` | `bunx --bun vp build` |
| `bunx --bun vitest run` | `bunx --bun vp test run` |
| `portless --tailscale run bunx --bun vite` | `portless --tailscale run bunx --bun vp dev` |
| `dotenv -e .env.test -- bunx --bun oxlint --type-aware` | `dotenv -e .env.test -- bunx --bun vp lint --type-aware` |

- tsx, oxnode, ts-node 사용처를 찾고 shebang을 재작성할 때 `.gitignore`가 제외하는 디렉터리는 건너뜀. 단 빌드 출력 같은 무시된 파일도 러너를 로드할 수 있으므로 러너의 devDependency를 제거하기 전에는 읽음

#### tsx에서 `vpx`로

`package.json` 스크립트, lint-staged 태스크, `#!/usr/bin/env tsx` shebang이 tsx를 실행하면 Vite+의 TypeScript 스크립트 러너인 `vpx`로 옮기자고 제안한다.

| 이전 | 이후 |
| --- | --- |
| `tsx src/seed.ts --rows 10` | `vpx src/seed.ts --rows 10` |
| `tsx watch --include "*.json" src/a.ts` | `vpx --watch --include "*.json" src/a.ts` |
| `npx tsx a.ts`, `pnpm exec tsx a.ts`, `pnpm dlx tsx a.ts`, `bunx tsx a.ts` | `vpx a.ts` |
| `node --import tsx ./a.ts` | `node --import vite-plus/register ./a.ts` |
| `node --import=tsx --test` | `node --import=vite-plus/register --test` |
| `NODE_OPTIONS='--import tsx' mocha` | `NODE_OPTIONS='--import vite-plus/register' mocha` |
| `cross-env NODE_ENV=dev tsx a.ts` | `cross-env NODE_ENV=dev vpx a.ts` |
| `concurrently "tsx watch a.ts" "vp dev"` | `concurrently "vpx --watch a.ts" "vp dev"` |

- `tsx watch`는 `vpx watch`(npm 패키지 `watch` 실행)가 아니라 항상 `vpx --watch`가 됨. Node.js 옵션과 tsx watch 옵션은 순서를 유지하고 `--no-cache`는 제거됨
- 따옴표로 감싼 명령은 `concurrently`, `nodemon --exec`, `sh -c`, `cross-env-shell`처럼 그것을 실행하는 프로그램에서만 재작성함. `echo "tsx a.ts"`의 인자는 데이터로 취급함
- `vpx`는 Vite+와 같은 Node.js 버전이 필요하며, 호환되지 않는 런타임 고정은 이 시점에 마이그레이션이 이미 올려 둔 상태임
- `node --import tsx` 형태는 Node.js와 옵션, 래퍼, 인자를 유지하고 `vite-plus/register`를 써서 eval, 테스트 탐색, 네이티브 watch 동작을 유지함. `vite-plus/register`와 `vpx`는 `TSX_TSCONFIG_PATH`를 폴백으로 받고, 명시적 `--tsconfig`가 우선함
- `--eval`, `--print`, `--check`, REPL, 파일 없는 `--test`나 watch 모드의 `--test`, 확장자 없는 진입 파일, `NODE_OPTIONS`로 tsx를 로드하는 명령, 파이프나 변수나 서브셸이 있는 명령은 경고와 함께 tsx를 유지함
- 명령이 지정한 스크립트(로컬 `--require`, `--import` 모듈 포함)를 읽어, 아직 없는 스크립트나 Vite+ 로더가 실패할 파일(tsx만 `a.ts`로 해석하는 `./a.js`의 `require()`, `import`/`export`가 있는 `.cts`, `"type": "module"`이 없는 패키지에서 `import`와 `__dirname`, `__filename`, `require()`, `module.exports`를 섞은 파일)이면 tsx를 유지함
- tsx devDependency는 남은 스크립트, `tsx`나 `tsx/esm/api` 같은 서브패스 import, shebang, `--import=tsx` 같은 도구 설정, CI 워크플로나 git 훅이나 셸 스크립트의 tsx 명령이 모두 없을 때만 제거함. 유지하면 경고가 사용처를 알려 줌
- 도구 설정과 소스 파일은 수동 수정이 필요함. 예를 들어 `nodeArguments: ['--import=tsx']`를 `nodeArguments: ['--import=vite-plus/register']`로, Mocha의 `"import": "tsx"`를 `"import": "vite-plus/register"`로 바꿈. tsx의 프로그래밍 방식 API를 쓰면 tsx를 유지함

#### oxnode에서 `vpx`로

`@oxc-node/cli`의 `oxnode` 명령을 `vpx`로 바꾸자고 제안한다. 기존 Vite+ 프로젝트에서는 `vp migrate --full`로 실행한다.

| 이전 | 이후 |
| --- | --- |
| `oxnode ./scripts/seed.ts` | `vpx ./scripts/seed.ts` |
| `oxnode -C dev ./build.ts` | `vpx -C dev ./build.ts` |
| `oxnode watch --include "config/*.json" ./server.ts` | `vpx --watch --include "config/*.json" ./server.ts` |
| `node --import @oxc-node/core/register ./scripts/seed.ts` | `node --import vite-plus/register ./scripts/seed.ts` |
| `NODE_OPTIONS='--import @oxc-node/core/register' mocha` | `NODE_OPTIONS='--import vite-plus/register' mocha` |

- `#!/usr/bin/env -S node --import @oxc-node/core/register` 같은 Node.js preload shebang은 Node.js를 유지하고 `vite-plus/register`를 씀
- `oxnode --watch`는 Node.js 감시자를 시작하므로 그대로 두고, `oxnode watch`와 `vpx --watch`는 oxc-node 감시자를 씀
- `OXC_TRANSFORM_ALL`을 `typescript` 외의 값으로 명시한 명령, 비어 있지 않은 `VP_SCRIPT_TSCONFIG`, `TSX_TSCONFIG_PATH` 할당, 환경 파일을 읽는 명령은 그대로 둠
- 커스텀 비동기 `--loader`, `--experimental-loader` 훅은 원래 순서를 유지함
- `@oxc-node/cli`, `@oxc-node/core` 개발 의존성은 남은 사용처가 없을 때만 제거하고, `--env-file`, `--env-file-if-exists`로 지정한 파일도 확인함

#### ts-node에서 `vpx`로

타입 체크가 명시적으로 꺼진 경우에만 지원되는 ts-node 명령을 `vpx`로 바꾼다. 일반 `ts-node`는 실행 전에 타입 체크를 하지만 `vpx`는 하지 않기 때문이다. 여전히 타입 체크하는 명령은 경고와 함께 그대로 둔다.

| 이전 | 이후 |
| --- | --- |
| `ts-node --transpileOnly ./scripts/seed.ts` | `vpx ./scripts/seed.ts` |
| `ts-node -T -P tsconfig.scripts.json ./scripts/seed.ts` | `vpx --tsconfig=tsconfig.scripts.json ./scripts/seed.ts` |
| `ts-node-transpile-only ./scripts/seed.ts` | `vpx ./scripts/seed.ts` |
| `node -r ts-node/register/transpile-only ./scripts/seed.ts` | `node --import vite-plus/register ./scripts/seed.ts` |
| `node --loader ts-node/esm/transpile-only ./scripts/seed.ts` | `node --import vite-plus/register ./scripts/seed.ts` |
| `NODE_OPTIONS='--require ts-node/register/transpile-only' node ./scripts/seed.ts` | `NODE_OPTIONS='--import vite-plus/register' node ./scripts/seed.ts` |

- 로컬 JSONC tsconfig, 로컬 `extends` 체인, 리터럴 `TS_NODE_TRANSPILE_ONLY`/`TS_NODE_TYPE_CHECK` 할당에서 `transpileOnly`와 `typeCheck`를 읽음. `-P`, `--project`, `TS_NODE_PROJECT`가 설정을 고름
- ts-node가 설정을 암묵적으로 찾으면 `--tsconfig`로 그 파일을 고정함. 타입 체크가 꺼져 있으면 `ts-node-esm`과 `--esm`도 지원함
- 설정과 `extends` 체인에 `target`과 `useDefineForClassFields`가 모두 없으면 경고와 함께 그대로 둠. ts-node는 클래스 필드에 할당 의미론을, `vpx`는 define 의미론을 기본으로 쓰기 때문이며, `compilerOptions.useDefineForClassFields: false`를 설정한 뒤 마이그레이션함
- 커스텀 컴파일러, 트랜스파일러, SWC, 컴파일러 오버라이드, 지원하지 않는 설정 상속, eval, REPL, 환경 파일, Node.js 설정 파일, 추가 preload, CommonJS 값을 정적으로 import하거나 재export하는 진입 파일은 그대로 둠
- `ts-node` 개발 의존성은 남은 명령, 로더, API import, 설정 참조가 없을 때만 제거하고 `typescript`는 제거하지 않음

### CI 규칙

`.github` 아래 GitHub Actions 워크플로와 composite action에서 정확히 `voidzero-dev/setup-vp@v1`인 참조를 그 Vite+ 버전이 아는 최신 `setup-vp` 릴리스의 정확한 버전으로 바꾼다. 고정된 `v1` 태그는 새 릴리스를 받지 않는다. 기존의 정확한 버전과 커밋 SHA는 그대로 둔다.

### Node.js 버전 규칙

Vite+는 Volta를 읽지 않으므로 Volta의 `volta.node` 고정을 `.node-version`으로 변환한다. 이 변환은 전체 설정 작업에 속하므로 기존 Vite+ 프로젝트에서는 `vp migrate --full`로 실행되고, 새 마이그레이션에서는 무조건 실행된다. `.node-version`이나 `.nvmrc`가 있으면 그대로 두고 변환을 건너뛴다.

### 패키지 매니저 규칙

#### pnpm

- 루트 설정 위치: pnpm 10.6.2+는 `pnpm-workspace.yaml`을 지원되는 루트 설정의 단일 출처로 씀. overrides, peer 규칙, patch 설정, package extensions, 아키텍처와 빌드 정책, audit/update 설정, 설정 의존성 같은 인식된 `package.json#pnpm` 필드를 옮기고, 비게 된 `pnpm` 객체는 제거하며 다른 도구의 알 수 없는 키는 보존함
  - 두 파일에 같은 설정이 있으면 객체는 재귀 병합하고 배열은 고유 항목을 유지함. 스칼라 충돌은 `package.json#pnpm` 값이 이김
  - 10.6.2 이전에는 `package.json#pnpm`에 남김(10.5.0 일반, 10.5.1 overrides, 10.6.2 `peerDependencyRules` 지원). pnpm 11은 레거시 `package.json` 설정을 더 이상 읽지 않음
- 카탈로그: pnpm 9.5.0부터 지원되는 별개 기능임. 10.6.2 미만에서도 워크스페이스 카탈로그의 오래된 래퍼 별칭을 정리하고 `catalog:` 오버라이드를 참조로 유지함
  - 기본 카탈로그는 최상위 `catalog` 또는 `catalogs.default` 중 하나만 가능하며, 기존 형태를 유지하고 다른 형태를 옆에 만들지 않음
  - 이름 있는 카탈로그가 이미 `vite-plus`, `vite`, `vitest`를 소유하면 그 카탈로그를 재사용함
- peer 규칙: pnpm은 `vite` peer 범위를 `vite` 별칭(코어 버전에 번들 Vite 버전이 담겨 있음)과 비교하므로 번들 Vite를 지원하는 플러그인은 통과함
  - `peerDependencyRules.allowAny`나 `allowedVersions`에 `vite`를 추가하지 않고, `allowAny`의 `vite`와 값이 `'*'`인 `allowedVersions.vite`는 제거함(예전 `1.x` 코어 별칭을 허용하던 항목). `'7 || 8'` 같은 다른 범위는 유지함
  - 프리뷰 빌드(`0.0.0-commit.<sha>`)나 프리릴리스 코어(`8.4.0-vp.0` 등), pnpm 10.2.0 미만에서는 `vite` 규칙을 계속 씀. pnpm 10.0, 10.1은 `ERR_PNPM_INVALID_PEER_DEPENDENCY_SPECIFICATION`을 낼 수 있어 10.2.0 이상을 권장함
  - 마이그레이션 후 `vite` peer 범위가 번들 Vite를 제외하는 플러그인(예: `^7.0.0`)은 peer 경고를 내고, `strictPeerDependencies`면 설치가 실패함. 플러그인을 올리거나 그 플러그인만 범위를 넓힘. pnpm 12.17.0 이상은 오버라이드 `'vite-plugin-foo>vite:peer': '*'`(이 버전에서 `peerDependencyRules`가 deprecated됨), 이전 버전은 `allowedVersions: { 'vite-plugin-foo>vite': '*' }`를 씀
- Vitest peer 규칙: 제거된 `@voidzero-dev/vite-plus-test` 래퍼용이던 규칙이라 더 이상 필요 없음. `vitest`를 추가하지 않고 `allowAny`와 `'*'` 값을 제거함. Vitest를 직접 쓰는 워크스페이스는 `vitest@*` 오버라이드를 유지하는데, pnpm은 오버라이드를 peer에도 적용하므로 경고 없이 설치되어도 호환된다는 뜻은 아님. 각 Vitest 플러그인의 peer 범위를 확인해야 함
- 관련 없는 선택자 형태와 객체 값 오버라이드는 보존함

#### npm

- `EOVERRIDE`를 피하려고 일치하는 오버라이드를 추가하기 전에 직접 별칭을 정규화함
- 실제 Vite 설치가 코어 별칭으로 바뀌면 재설치 전에 오래된 설치와 lockfile 상태를 제거함
- opt-in 브라우저 프로바이더 레이아웃에 최상위 `vite` 엣지를 추가함

#### Yarn

- Vite+는 Plug'n'Play를 지원하지 않음. 명시적, 암묵적 PnP를 감지해 다른 `.yarnrc.yml` 설정을 보존한 채 `nodeLinker: node-modules`로 바꿈. `--no-interactive`는 변환을 수락하고, 프로세스 수준 `YARN_NODE_LINKER=pnp`는 호출자가 고쳐야 함
- 카탈로그 참조와 사용자 호이스팅 설정을 보존함
- 워크스페이스 호이스팅 격리로 Vitest 사본이 갈라지지 않게 패키지 수준 수정을 하고, 안전하게 바꿀 수 없으면 경고함

#### Bun

- Bun 카탈로그는 `workspaces` 필드(빈 값 포함)가 있는 워크스페이스 안에서만 해석됨. 독립 bun 프로젝트는 구체적 명세를 유지하고 카탈로그 필드를 받지 않음
- Bun 1.2.21 이전은 `workspaces` 아래 카탈로그만 읽으므로, 이미 그곳에 카탈로그가 있을 때만 카탈로그를 씀
- 이름 있는 카탈로그가 이미 툴체인을 소유하면 그 카탈로그에 항목을 추가함
- 오버라이드 적용 전에 Bun이 peer 공급자를 보도록 코어 별칭을 직접 `vite` 의존성으로 미러링함

### 마이그레이션 후

- 각 Vite 설정에서 `manualChunks` 같은 Rolldown 비호환 패턴을 검사해 경고로 보고하고, 설정은 바꾸지 않음
- lockfile을 갱신하려고 의존성을 한 번 다시 설치함. 설치가 실패하면 오류를 보고하고 0이 아닌 상태로 종료함
- 성공하면 마이그레이션 중 바뀐 파일에 `vp fmt`를 실행함. Git 워크트리에서 이미 변경되어 있던 경로는 제외하고, Git이 아닌 프로젝트는 전체를 포맷함. 아직 Prettier를 쓰면 포맷을 건너뛰고, 포매터 실패는 경고로만 보고함

## Vitest 5로 업그레이드 (Upgrade to Vitest 5)

> 원문: https://viteplus.dev/guide/vitest-v5

Vite+는 Vitest `5.1.2`를 번들한다. CLI와 테스트에는 Node `^22.18.0 || ^24.11.0 || >=26.0.0`을 쓴다.

### 마이그레이션 전에

의존성을 손으로 갱신하기 전에 워크스페이스 루트에서 `vp migrate`를 실행한다. 원래 lockfile과 설치된 패키지를 남겨 두어야 마이그레이션이 이전 `vite-plus` 설치 안의 러너까지 포함해 원본 Vitest 버전을 식별할 수 있다.

```bash
vp migrate
vp install
vp check
vp test
```

- Vitest 4보다 오래된 프로젝트는 먼저 v4로 올림. 원래 버전을 알 수 없으면 원래 lockfile을 복원하고 설치한 뒤 `vp migrate`를 다시 실행함
- 커밋 전에 파일별 검토 보고서를 읽음
- 충돌하는 `test.api`와 `test.browser.api` 설정이나, 지원되는 대체가 없는 제거된 런타임 API가 있으면 의존성 갱신 전에 멈춤. 차단 항목을 해결하고 다시 실행함. 검토 항목이 남아 있어도 안전한 수정은 성공 상태로 끝낼 수 있음
- 속성 순서나 따옴표만 다른 동등한 정적 `test.api`, `test.browser.api` 값은 유지할 수 있고, 중복된 `browser.api`는 제거됨. v5는 API 서버를 하나만 쓰므로 충돌 값이나 평가가 필요한 표현식은 하나를 골라야 함

### Node 런타임

- 의존성 설치 전에 호환되지 않는 런타임 고정을 가장 가까운 지원 최소 버전으로 올림. 예: `20.19.0` → `22.18.0`, `24.10.0` → `24.11.0`, `25.9.0` → `26.0.0`
- 지원되는 고정은 그대로 두고, 해석되지 않는 선택자는 검토가 필요함
- 라이브러리의 공개 `engines.node` 계약은 테스트 런타임과 분리해 유지하며 마이그레이션이 바꾸지 않음. `>=22.19.0`처럼 지원 최소를 가진 범위나 `24.x`처럼 지원 major 전체는 검토할 필요 없음
- 검사 대상은 `.node-version`, `.nvmrc`, `package.json`의 `engines.node`, `devEngines.runtime`, `volta.node`이고, CI 워크플로나 컨테이너 등의 Node 버전은 범위 밖임

### 기존 동작 보존

v4 설정에서 해당 옵션을 생략했다면 호환성 설정을 추가한다. 명시적 설정이 우선하며, 추가된 설정 옆에는 이유와 v5 동작 채택 안내, 정리 체크리스트와 Vitest 마이그레이션 가이드 링크가 담긴 주석이 붙는다.

```ts
test: {
  // Vitest v4 compatibility: preserve mock call history.
  // Remove after tests no longer rely on calls from setup or earlier tests.
  // https://viteplus.dev/guide/vitest-v5#remove-unneeded-compatibility-settings
  // https://vitest.dev/guide/migration/#clearmocks-is-enabled-by-default
  clearMocks: false,
}
```

| 추가되는 설정 | 제거 전에 확인할 동작 |
| --- | --- |
| `test.clearMocks: false` | setup, `beforeAll`, 이전 테스트의 모의 호출에 의존하는 단언. v5는 각 테스트 전에 그 기록을 지움 |
| `test.sharedViteServer: false` | 공유 서버에서의 플러그인과 설정 훅. v5는 적격한 인라인 프로젝트에서 이를 한 번만 초기화함 |
| 인라인 `extends: false` | 상속된 루트 옵션, 플러그인, setup 파일. v5는 배열을 병합하므로 중복 setup을 피해야 함 |
| `browser.locators.exact: false` | 대소문자를 구분하는 전체 일치로 로케이터를 고치거나 개별 로케이터에서 opt-out |
| glob 임계값 `perFile: true` | 파일별 커버리지 강제가 필요하면 유지, 제거하면 일치 파일을 그룹으로 검사 |
| `fakeTimers.toNotFake: ['Temporal']` | 가짜 타이머와 함께 전역 Temporal 폴리필을 쓰는 테스트. 모의 시간을 쓰려면 `Temporal`만 제거하고 다른 제외 항목은 유지 |

- 새 프로젝트는 v5 기본값을 씀. 생성된 호환성 설정 일부는 코드 변경 없이 또는 작은 수정만으로 제거할 수 있지만, 제거에 대규모 테스트 변경이 필요하면 유지함. 이 옵션들은 v5에서도 지원됨
- 기존 설정과 주석은 건드리지 않고, 이전 마이그레이션이 넣은 설정에는 주석을 추가하지 않음. 반복 실행해도 주석이 중복되거나 지운 주석이 복원되지 않음
- 테스트 설정이 없는 프로젝트는 검토 프롬프트나 새 호환성 설정 없이 v5 기본값을 씀. 단 린트 설정 병합 같은 다른 단계가 `vite.config.ts`를 만들면 같은 마이그레이션에서 v4 호환성 설정이 그 파일에 적용됨
- v5로 올린 뒤 `vp migrate`를 다시 실행해도 v4 호환 기본값을 다시 적용하지 않음. 재실행 전에 의존성 설치를 끝내야 함
- 이후 실행은 현재 Vitest 버전과 파일을 쓰므로 원래 v4 동작에 의존한 검토를 반복하지 않을 수 있음. 원래 의존성을 버리기 전에 첫 실행의 검토 보고서를 해결하거나 저장함

#### 불필요한 호환성 설정 제거

1. 호환성 설정을 그대로 둔 채 마이그레이션된 프로젝트를 검증함
2. 마이그레이션 diff와 `Vitest v4 compatibility` 주석으로 루트, 워크스페이스, 인라인 프로젝트 설정의 추가 항목을 찾음. 원래 있던 사용자 설정과 출처가 불분명한 설정은 건드리지 않음
3. 한 번에 하나씩 제거하고, 상속 옵션, 플러그인, setup 파일을 포함해 제거 후 실제 값이 무엇인지 확인함
4. 먼저 코드 변경 없이 영향받는 스위트를 실행함. 관련 있으면 브라우저와 커버리지 실행도 포함함(Node 스위트 통과가 브라우저 로케이터를 검증하지 않음)
5. 로케이터 수정이나 몇몇 테스트의 모의 설정 조정처럼 테스트 의도를 보존하는 작고 국소적인 수정은 가능함. 단언과 커버리지는 유지하고 스냅샷 변경은 검토함. 광범위한 수정이 필요하면 호환성을 유지하고 후속 작업으로 기록함
6. 새 skip 없이 테스트가 통과하고 제거 후의 동작이 테스트로 뒷받침되면 제거를 유지하고 생성 주석도 지움. 실패하거나 불확실하면 설정과 주석을 복원하되, 완료된 마이그레이션 수정과 무관한 작업은 보존함

- 테스트가 통과해도 커버리지 강제가 그대로 유지된다는 증거는 아님. 파일별 임계값에서 집계 검사로 바꿀 의도가 아니면 생성된 glob 임계값 `perFile: true`를 유지하며, 에이전트는 이 변경에 사용자 승인을 받아야 함
- 개별 검사 후 승인된 제거를 모두 적용한 상태로 전체 검증을 실행하고, 후보마다 설정 경로, 제거 결정, 코드 변경, 검증 명령과 결과, 남은 작업을 보고함. 프로젝트 선택으로 유지하는 옵션은 호환성 주석을 그 이유로 바꿈

### 소스 변경

마이그레이션은 문법과 import 바인딩을 기준으로 필요한 부분만 수정한다. 동적 옵션, 모호한 래퍼, `async`를 받을 수 없는 콜백은 검토 항목이 된다.

```ts
// Before
test.sequential('result', () => {
  expect(result).resolves.toBe(42);
});

// After
test('result', { concurrent: false }, async () => {
  await expect(result).resolves.toBe(42);
});
```

- 브라우저 테스트의 v4 문자열과 정규식 단언은 `toMatchTextContent`를 씀. v4 문자열 매처는 부분 텍스트를 허용했으므로 v5의 정확한 일치를 원하면 직접 `toHaveTextContent`를 고름
- Node의 `@testing-library/jest-dom` 단언은 그대로 둠. Node/브라우저 혼합 패키지에서는 정적 프로젝트 소속을 확인한 뒤 매처 이름을 바꾸므로, 공유 파일, 동적 설정, 커맨드 라인 브라우저 오버라이드는 직접 검토해야 함. `expect.element()` 호출은 브라우저 단언으로 명확히 식별됨
- `vitest-browser-vue`, `vitest-browser-svelte`의 `render`는 결과를 조회하기 전에 await함
- 빈 메시지 단언을 유지하려면 `toThrow('')`, `toThrowError('')`를 `/^$/`로 바꿈
- 프로그래밍 방식 설정 로딩에서는 `{ viteConfig, vitestConfig }` 구조 분해를 `resolveConfig()` 반환값과 `.test` 속성으로 바꿈
- 직접 마이그레이션된 `vitest list` 명령에는 `--no-static-parse`가, 지원되는 `Vitest.collect(filters, options)` 호출에는 `{ staticParse: false }`가 붙음. v5의 정적 수집을 원하면 명시적 선택을 유지함

### 벤치마크

인라인 무인자 콜백이나 변경되지 않은 로컬 함수 참조를 쓰는 직접 `bench` 호출을 변환한다. 작업 콜백을 보존하고 테스트 안의 v5 `bench` 픽스처로 실행한다.

```ts
// Before
import { bench } from 'vitest';
bench('parse', () => JSON.parse('{"value":1}'));

// After
import { test } from 'vitest';
test('parse', async ({ bench }) => {
  await bench('parse', () => JSON.parse('{"value":1}')).run();
});
```

- 동적 이름은 등록 시 한 번 캡처함. 단순 `bench.skip`, `bench.only`, `bench.todo`는 대응하는 테스트 수정자가 되고, 일반 `describe`, `suite` 안의 호출은 스코프를 유지함
- 벤치마크 파일은 `benchmark.include`에 계속 매칭되게 두며, `vitest bench`와 `vp test bench` 명령은 계속 지원됨
- 내장 `benchmark.reporters`(`default`, `verbose`)와 리터럴 `benchmark.outputFile`, `benchmark.outputJson` 경로를 최상위 reporters로 옮길 수 있음. 기존 리포터 대상이 우선하며, 충돌 경로, 터미널 리포터 선택, JSON stdout 소비자, 프로젝트별 설정, 커스텀이나 동적 리포터는 직접 처리함. v5에서는 일반 테스트와 벤치마크가 리포터를 공유함
- `vitest bench --outputJson=bench.json` 같은 리터럴 명령은 JSON 리포터를 고르고 파일 경로를 유지함. v5 JSON 보고서는 테스트별 벤치마크가 든 테스트 결과이므로 v4 형식을 기대하는 외부 리더는 갱신해야 함
- 벤치마크 옵션, import되거나 재할당된 콜백, 콜백 매개변수, 래퍼가 있는 호출은 검토 대상임. 기준선 `compare` 설정과 `--compare` 플래그는 차단 항목이며, 벤치마크별 결과 저장과 테스트 안의 명시적 비교로 바꿔야 함. 여러 작업의 비교 표가 필요하면 `bench.compare()`를 씀

### 진입점과 패키지

단언과 지원되는 러너 API에는 `vite-plus/test`를 쓴다. 커버리지 프로바이더와 `@vitest/ui`는 번들 러너와 같은 정확한 버전 `5.1.2`로 유지하고, `@vitest/web-worker`를 쓰면 함께 맞춘다.

| v4 import | v5 import 또는 조치 |
| --- | --- |
| `vitest/coverage`, `vitest/reporters` | `vite-plus/test/node` |
| `vitest/environments`, `vitest/snapshot` | `vite-plus/test/runtime` |
| `vitest/mocker` | `vite-plus/test/mocker` |
| `vitest/runners`, `vitest/suite` | `vite-plus/test`의 `TestRunner`와 정적 메서드 검토 |
| 루트 호환 `@vitest/expect` 심볼 | `vite-plus/test`, 지원하지 않는 헬퍼는 검토 |
| `@vitest/runner` | 지원 심볼은 루트 API로 옮기고 나머지 import 검토 |
| `vitest/internal/module-runner` | 공개 대체가 없으므로 통합 재설계 |
| `@vitest/ws-client` | 필요하면 유지, 업스트림은 v5 기능을 추가하지 않음 |

- Vite+ 1.0은 `vite-plus/test/coverage`, `/reporters`, `/environments`, `/snapshot`을 제거함. `vp migrate`가 위 표의 `node`, `runtime` 진입점으로 재작성함
- 독립 `@vitest/mocker` API용 `vite-plus/test/mocker`는 유지하지만, 부분적인 러너나 expect 플러그인 심은 제공하지 않음

### 커뮤니티 WebDriverIO 프로바이더

Vite+ 1.0은 `vite-plus/test/browser-webdriverio` export를 제거했다. 커뮤니티가 자체 일정으로 관리하는 `@vitest/browser-webdriverio`를 쓰고, 테스트를 지원하는 프로바이더 버전과 프레임워크 peer를 고른다.

- `vp migrate`는 레거시 프로바이더 import를 `@vitest/browser-webdriverio`로 바꾸고 프로바이더 버전을 최소 `5.0.0`으로 맞춤. 없으면 `^5.0.0`을 추가하고, 오래된 버전은 올리고, v4를 허용하는 범위는 좁히며, 참조된 카탈로그 항목을 갱신하고, 오래된 프로바이더를 강제하는 오버라이드를 제거함
- 기존 프레임워크 버전을 올리지 않고 필수 `webdriverio` peer가 설치되게 함
- 번들 Vitest와 일치하는 `@vitest/browser` 오버라이드(Yarn은 `resolutions`)를 추가해 lockfile에 오래된 브라우저 패키지가 남지 않게 함
- 이후 프로바이더 업그레이드는 직접 관리하며, Vite+는 커뮤니티 릴리스를 Vitest와 동기화하지 않음
- 레거시 Vite+ WebDriverIO `/context` import는 `vite-plus/test/browser/context`로 옮겨짐. 커뮤니티 프로바이더의 `/context` 진입점은 타입만 포함하므로 런타임 브라우저 API는 이 공유 진입점에 둠

### 보고서와 스크린샷

제목 포맷, 보고서 출력, 아티팩트 경로, 의존성 deprecation에만 영향을 주는 변경은 수정하거나 보고하지 않는다. 일반 리포터 설정은 그대로 두고 `stdout: true`를 추가하지 않는다. `.gitignore`에는 `.vitest/`를 추가하되 기존 항목은 지우지 않는다.

| 출력 | v4 기본값 | v5 기본값 |
| --- | --- | --- |
| Attachments | `.vitest-attachements/` | `.vitest/attachments/` |
| 실패 스크린샷 | `__screenshots__/` | `.vitest/attachments/failure-screenshots/` |
| Blob 보고서 | `.vitest-reports/blob-*.json` | `.vitest/blob/blob-*.json` |
| HTML | `html/index.html` | `.vitest/index.html` |
| JSON | stdout | `.vitest/json/output.json` |
| JUnit | stdout | `.vitest/junit/output.xml` |

- HTML 리포터 옵션은 파일 값 `outputFile` 대신 `outputDir`를 씀. 다른 리포터는 `outputFile`을 계속 지원함
- 커스텀 `browser.screenshotDirectory`는 `browser.expect.toMatchScreenshot.screenshotDirectory`로 복사함. v4가 의도치 않은 위치에 저장했을 수 있으므로 참조 이미지를 옮기거나 재생성하기 전에 검토함. 기본 참조 스크린샷 디렉터리는 여전히 `__screenshots__`임

### 마이그레이션 지적 사항 해결

- 각 Vitest v5 `BLOCK`, `REVIEW` 항목에는 `Docs` 링크가 있음. 차단 항목은 의존성 갱신을 멈추고, 검토 항목은 안전한 수정을 멈추지 않지만 결과를 확인해야 함
- 동적 설정이나 공유 파일은 편집 전에 유효한 Vitest 프로젝트 설정을 파악함. 설정 함수, 스프레드, 외부 상속을 해석하거나 호환성 변경을 직접 함. 혼합 러너 프로젝트에서는 import하지 않은 전역을 어떤 러너가 소유하는지 확인함
- 파서 실패나 수정 범위가 겹치면 원래 파일을 유지하고 문서화된 변경을 직접 적용한 뒤 `vp migrate`를 다시 실행함

### 검토 체크리스트

마이그레이션 보고서의 파일 위치로 다음 변경을 검토하고, Node 테스트뿐 아니라 브라우저와 커버리지 스위트도 실행한다.

- jest-dom 매처 타입은 `compilerOptions.types`에 `@testing-library/jest-dom/vitest`를 넣거나 `tsconfig.json`이 포함하는 TypeScript setup 파일에서 import함. 루트 `@testing-library/jest-dom` 타입 진입점은 Jest를 확장하며, `allowJs: false`로 제외된 JavaScript setup 파일은 타입 체크에서 Vitest 확장을 로드하지 않음
- `vitest@5.0.1`에서 브라우저 선언을 먼저 로드하면 TypeScript가 유효한 Node jest-dom 단언(`toHaveTextContent(/pattern/)`, `toHaveStyle()`의 CSS 커스텀 속성)을 거부할 수 있음. `@testing-library/jest-dom@6.9.1`, `7.0.1` 모두 재현되며, Node와 브라우저 매처 타입이 따로 통과할 때까지 영향받는 프로젝트는 v4 기반 릴리스에 둠

| 영역 | 필요한 검토 |
| --- | --- |
| 테스트 선택 | 전체 이름이 `>` 구분자를 씀. 스위트 경계를 넘는 이름 필터를 확인함 |
| 호이스팅된 mock | 캡처 변수를 확인한 뒤 중첩된 `vi.mock`, `vi.unmock`, `vi.hoisted`를 최상위로 옮김 |
| 브라우저 automock | 팩토리 없는 mock은 mock 기본값을 유지함. 실제 구현이 필요하면 `{ spy: true }` |
| 생성자 mock | `vi.fn`, `vi.spyOn`, `mockImplementation`의 프로토타입, 메서드, `instanceof` 확인 |
| 벤치마크 | 변환되지 않은 호출, 비교 그룹, 제거된 리포팅 옵션 검토. `benchmark.enabled`, `benchmark.include` 같은 지원 옵션은 유지 |
| 비동기 단언 | `resolves`, `rejects`, 파일 스냅샷, poll, 브라우저 단언을 await하거나 return함. 실패를 숨기려고 `expect.poll` 타임아웃을 늘리지 않음 |
| 매처 타입 | 이전 `Assertion<T>`, `Matchers<T>`, `jest.Matchers` 선언을 반환/수신 타입 매개변수에 맞게 갱신 |
| 브라우저 명령 | 선택자 문자열 대신 `SerializedLocator` 객체를 받음 |
| 브라우저 UI | UI 토큰과 오케스트레이터 `sessionId`가 포함된 Vitest 출력 URL을 씀. 고정 뷰포트에서 headed/headless 스크린샷 확인 |
| 프로젝트 설정 | 동적 프로젝트, 루트 설정 병합, 중첩 프로젝트, 프로젝트당 서버나 설정 실행이 하나라고 가정하는 훅 확인 |
| 테스트 수집 | 동적 명령 래퍼와 static-parse 옵션 수동 수정이 필요한 `collect()` 호출 검토 |
| 커버리지 | `coverage.include`, `coverage.exclude`의 v4/v5 해석 파일 집합 비교(상대 경로 매칭이 바뀔 수 있음) |
| 워커 ID | `VITEST_POOL_ID`, `VITEST_WORKER_ID` 기반 산술과 인덱싱 검토. ID는 1부터 시작함 |
| 커스텀 환경 | `populateGlobal().originals` 항목은 디스크립터를 담으므로 `Object.defineProperty`로 복원 |
| DOM 전역 | jsdom/happy-dom 테스트의 할당 확인. 전역 할당이 window도 갱신함 |
| Temporal | Temporal과 `vi.setSystemTime()`을 쓰는 스코프 검토. `toNotFake`는 가짜 타이머 없이 동작을 보존하지 않음 |
| 제거된 API | 패키지 갱신 전에 지원되지 않는 러너와 내부 import를 교체. 타입 전용 참조도 검토와 타입 체크 필요 |

### 설정 디렉터리 아래에서 실행

Vitest v5는 더 이상 상위 디렉터리에서 설정을 찾지 않는다. 하위 디렉터리에서는 상위 설정과 테스트 디렉터리를 모두 넘긴다.

```bash
vp test --config ../vite.config.ts --dir .
```

## 프로젝트의 Vite+ 업데이트 (Update Vite+)

> 원문: https://viteplus.dev/guide/upgrade-project

프로젝트의 `vite-plus`와 관련 의존성을 갱신하는 방법이다. 전역 `vp` 바이너리 업그레이드는 아래 "Vite+ 업그레이드"에서 다룬다.

### migrate로 업데이트

툴체인 의존성을 맞춰 주는 `vp migrate`가 권장 방법이다. 프로젝트 의존성을 갱신하기 전에 목표 마이그레이터를 패키지 매니저로 실행한다. 전역 CLI가 프로젝트 버전보다 새로우면 `vp migrate`는 프로젝트를 그 전역 버전으로 올린다.

```bash
vp migrate
```

- 이미 Vite+인 프로젝트에서는 툴체인 버전만 올림. 모든 워크스페이스 패키지에서 `vite-plus`, `vite` → `@voidzero-dev/vite-plus-core` 별칭, `vitest` 고정을 마이그레이션을 실행하는 CLI의 번들 버전으로 다시 고정함
- git 훅, 에디터와 에이전트 파일, 린트 마이그레이션 같은 최초 설정 단계는 건너뛰므로 버전 업이 이미 설정한 것을 다시 건드리지 않음. 그 설정까지 실행하려면 `--full`을 줌

### 수동 업데이트

`vite-plus`와 `vite` 별칭(`@voidzero-dev/vite-plus-core`)을 함께 갱신한다. 두 패키지는 버전이 다르며, 코어 버전에는 번들 Vite 버전이 담겨 있다(Vite `8.3.5`는 `8.3.5000`). 설치 전에 그 `vite-plus` 버전이 쓰는 별칭을 확인한다.

```bash
npm view vite-plus@<version> dependencies.vite
# npm:@voidzero-dev/vite-plus-core@<core-version>
```

- `vite` 별칭을 그 값으로 설정함. overrides나 카탈로그를 포함해 워크스페이스에서 선언된 모든 곳을 갱신하고 의존성을 설치해 lockfile을 갱신함
- Vitest 고정도 번들 버전에 맞춤. 설치 후 `vp toolchain vite-plus-core`가 같은 코어 버전을 보여 줘야 함

### 의존성 봇

Dependabot과 Renovate는 `vite-plus`와 `vite` 별칭을 버전이 다른 별개 의존성으로 보므로 하나만 갱신할 수 있다. 그러면 Vite+는 Vite 명령을 실행하기 전에 멈추고 `vp migrate`를 실행하라고 안내한다.

- Renovate는 적격한 Vite+와 Vitest 업데이트를 PR 하나로 묶을 수 있음
- 첫 마이그레이션에서 `vp migrate`가 기존 JSON, JSONC, JSON5 Renovate 설정을 확인함. 이미 Vite+인 프로젝트는 `vp migrate --full`로 다시 확인함
- `group:vitePlus`가 없으면 대화형 실행은 `extends`에 추가할지 묻고(기본값 Yes), 비대화형 실행은 자동으로 추가함. `.json5`에서는 주석, 따옴표, 포맷을 보존함
- 설정이 단일 프리셋 문자열이면 새 `extends` 목록에서 그것을 맨 앞에 둠. 수동으로 켜려면 기존 프리셋 뒤에 `group:vitePlus`를 추가함

```json
{
  "extends": ["config:recommended", "group:vitePlus"]
}
```

- Renovate가 Vite+가 번들하기 전의 Vitest 릴리스를 제안할 수도 있음. 봇 업데이트를 병합하기 전에 `vite` 별칭이 `npm view vite-plus@<version> dependencies.vite` 출력과 같은지, Vitest 고정이 번들 버전과 같은지 확인하고, 다르면 봇 브랜치에서 `vp migrate`를 실행함
- 전역 CLI가 없으면 `pnpm exec vp toolchain vitest`처럼 패키지 매니저로 실행함

### Vitest 고정 업데이트

`vp migrate`로 마이그레이션한 프로젝트는 전체가 번들 `vp test` 러너와 같은 Vitest 사본을 쓰도록 `vitest`를 정확한 버전으로 고정한다.

| 패키지 매니저 | 고정 위치 |
| --- | --- |
| npm / Bun | `package.json`의 `overrides` 아래 `vitest` |
| Yarn | `package.json`의 `resolutions` 아래 `vitest` |
| pnpm | `pnpm-workspace.yaml`의 `overrides` 아래 `vitest@*`. `package.json`에 이미 `pnpm` 필드가 있으면 `package.json`의 `pnpm.overrides` 아래(이때 pnpm은 `pnpm-workspace.yaml` overrides를 무시함) |

- Vite+ 릴리스가 번들 Vitest를 올릴 수 있음. 이 고정은 `vite-plus` 자신의 `vitest` 의존성에도 적용되므로, 오래된 고정은 `vite-plus`를 올린 뒤에도 이전 러너를 계속 설치해 모킹, `expect`, 러너 상태가 갈라짐
- `vite-plus`를 올린 뒤 `vp toolchain vitest`로 번들 버전을 확인하고 `vitest` 오버라이드를 그 정확한 버전으로 바꾼 뒤 재설치함

```bash
vp toolchain vitest
```

- pnpm 관리 키가 `vite@*`, `vitest@*`처럼 `@*`를 쓰는 이유: 키만 쓰면 `catalog:`를 포함한 모든 명세에 매칭되지만, `@*`는 전이 의존성과 peer 선언의 semver 범위에만 적용되고 `catalog:` 참조를 그대로 두므로 `vp up`이 이를 구체적 버전으로 바꾸지 않음

### 프리뷰 빌드

전역 CLI의 프리뷰 빌드를 설치한 뒤 프로젝트에서 migrate를 실행하면 로컬 `vite-plus`도 같은 빌드로 옮겨진다.

```bash
vp migrate
```

- 브리지 레지스트리를 `.npmrc`(Yarn Berry는 `.yarnrc.yml`)에 쓰고, `vite-plus`와 `vite` 별칭을 일치하는 `0.0.0-commit.<sha>` 버전으로 고정함. 프로젝트 CI에서 프리뷰를 테스트해야 하면 레지스트리 줄을 커밋함
- 설치 후 `vp toolchain`으로 선택된 버전을 확인함
- 테스트 후에는 `vite-plus`를 `latest`로, `vite` 별칭을 `npm:@voidzero-dev/vite-plus-core@latest`로 되돌리고, `.npmrc`나 `.yarnrc.yml`의 브리지 설정을 제거해 이전 레지스트리를 복원한 뒤 `vp install`을 실행함

## Homebrew tap

> 원문: https://viteplus.dev/guide/homebrew

공식 tap은 ARM64와 x64의 macOS, glibc Linux를 지원한다. Homebrew는 네이티브 `vp` 실행 파일을 관리하고, `vp`는 JavaScript 의존성, 내려받은 Node.js 버전, 패키지 매니저, 설정을 사용자 디렉터리에서 관리한다. 안정 설치는 실행 파일과 의존성 lockfile을 GitHub Releases에서 내려받으므로 기존 Node.js, 패키지 매니저, npm 레지스트리 접근이 필요 없다.

### 설치

```bash
brew tap voidzero-dev/vite-plus https://github.com/voidzero-dev/vite-plus
brew install voidzero-dev/vite-plus/vp
vp
```

- formula가 Vite+ 저장소의 일부이므로 저장소 URL을 명시해야 함

### 첫 사용

첫 사용 시 `vp`는 보통 일치하는 CLI 의존성을 설치하고 셸과 도구 관리 선호를 설정한다. 이 설정에는 npm 레지스트리 접근이 필요하고 Node.js를 내려받을 수도 있다. 의존성은 `<DATA>/cli-packages/<version>/<platform>`에 저장된다.

`PATH`에 Node.js가 이미 있으면 CLI 의존성 설치 전에 그것을 선택할 수 있다.

```bash
vp env off node
vp --version
vp --help
```

- `vp env off node`는 선호를 로컬에 저장함. 시스템 우선 모드에서 `vp --version`과 `vp -V`는 설정을 건너뛰고 시스템 Node.js 버전이나 `Not found`를 보고함. `vp --help`는 의존성 설치를 시작함
- `vp env on`, `vp env off`는 관리 프롬프트를 건너뜀. 도구를 지정하면 다른 도구는 저장된 설정을 유지함
- 첫 사용 시 명시적 선호가 없는 각 도구를 `PATH`에서 확인해, 시스템 도구가 있으면 우선하고 나머지는 관리함
- 설정은 릴리스에 고정된 pnpm을 실행함. 시스템 우선 모드에서는 CLI와 pnpm을 모두 지원하는 시스템 Node.js를 쓰고, 아니면 릴리스에 고정된 Node.js를 씀. 명시적 `VP_SETUP_NODE_VERSION`이 우선함
- 설정 후 새 터미널을 열어야 심이 `PATH`에 잡힘. 의존성 설치가 실패해도 `vp env on`, `vp env off`로 관리 도구를 바꿀 수 있음

### 커스텀 npm 레지스트리

첫 실행 설정은 npm 호환 인증을 포함한 `~/.npmrc`를 읽는다.

```ini
registry=https://registry.example.com/repository/npm/
//registry.example.com/repository/npm/:_authToken=${NPM_TOKEN}
```

- `vp` 실행 전에 `NPM_TOKEN`을 export함. 네이티브 pnpm 다운로더와 pnpm 의존성 설치 모두 이 설정을 씀
- `NPM_CONFIG_USERCONFIG`로 다른 파일을 고르거나 `NPM_CONFIG_REGISTRY`로 레지스트리를 재정의할 수 있음. 상대 경로는 현재 디렉터리 기준이며 Homebrew 전용 npm 변수는 필요 없음
- 인증에 실패하면 설정이 멈춤. 레지스트리 설정을 고친 뒤 `vp`를 다시 실행하면 관리 선택은 보존됨

### 실패한 설정 복구

- `vp env doctor`로 실행 파일, 의존성 디렉터리, 심을 검사함. CLI 의존성 검사는 로컬 파일만 읽고 설치나 복구를 하지 않으며, 다른 검사는 Node.js 버전 메타데이터를 가져올 수 있음
- 보고된 설정, 접근, 디스크 공간 문제를 고친 뒤 `vp --help`로 설정을 재시도함
- lockfile 오류에는 설치 프로그램 복구 옵션도 동작함

```bash
VP_SETUP_SKIP_INSTALL_LOCKFILE=1 vp --help
```

- 이후 오버라이드 없이 실행하면 일반 lockfile 검사가 복원되고 의존성을 다시 설치할 수 있음
- pnpm이 실패하면 로그에 원시 패키지 매니저 출력 없이 종료 코드와 인식된 오류 코드가 담김
- 설정된 도구 심은 CLI 의존성 복구와 별개로 캐시된 Node.js, 패키지 매니저, 전역 패키지를 실행할 수 있음

### 기존 설치에서 전환

기존 디렉터리 설정을 유지한다. 전환은 선호, 런타임, 전역 패키지를 보존하고 심이 Homebrew의 공개 `vp` 명령을 가리키도록 갱신한다. `vp implode`는 사용자 데이터를 지우므로 실행하지 않는다. 전환 후 새 터미널을 연다.

```bash
# 스크립트 설치 프로그램에서 전환: brew tap, brew install 후 Homebrew 실행 파일을 직접 호출
"$(brew --prefix)/bin/vp" env setup --refresh
```

```bash
# Homebrew Core의 vite-plus formula에서 전환(같은 명령을 제공하므로 먼저 제거해야 함)
brew tap voidzero-dev/vite-plus https://github.com/voidzero-dev/vite-plus
brew uninstall vite-plus
brew install voidzero-dev/vite-plus/vp
"$(brew --prefix)/bin/vp" env setup --refresh
```

### 업그레이드와 제거

```bash
brew upgrade voidzero-dev/vite-plus/vp
```

- 업그레이드 후 `vp`를 실행해 일치하는 의존성을 준비하며 선호는 보존됨
- `vp upgrade`는 공식 tap을 식별해 `brew upgrade voidzero-dev/vite-plus/vp`를 안내함
- 완전히 제거하려면 실행 파일을 제거하기 전에 사용자 데이터를 지움. `brew uninstall`만 하면 사용자 데이터가 남고, 공유 머신에서는 OS 계정마다 `vp implode`로 자기 데이터를 지움

```bash
vp implode
brew uninstall voidzero-dev/vite-plus/vp
```

### 프리뷰 빌드 테스트

`HOMEBREW_VP_PR_VERSION`을 PR 번호나 전체 커밋 SHA로 설정한다. PR에 Homebrew tap 지원을 포함한 `preview-build`가 게시되어 있어야 하며, 설치와 검증을 같은 커밋에서 하려면 전체 SHA를 쓴다.

```bash
brew tap voidzero-dev/vite-plus https://github.com/voidzero-dev/vite-plus
HOMEBREW_VP_PR_VERSION="<full-commit-sha>" brew install voidzero-dev/vite-plus/vp
HOMEBREW_VP_PR_VERSION="<full-commit-sha>" brew test voidzero-dev/vite-plus/vp
```

- 설치된 tap 빌드를 교체하려면 `brew install` 대신 `brew reinstall`을 씀. `vite-plus` formula가 설치되어 있으면 먼저 `brew uninstall vite-plus`를 실행함(사용자 데이터는 유지됨)
- `brew test`는 임시 사용자 데이터를 쓰고 셸 설정을 바꾸지 않음. 이후 `vp`를 실행해 계정에 프리뷰를 설정함
- Homebrew는 레지스트리 브리지에서 네이티브 프리뷰 패키지만 내려받아 체크섬을 검증함. PR 번호는 최신 게시 커밋으로 해석되어 현재 PR head와 다를 수 있음
- 첫 실행 시 일치하는 의존성을 브리지에서 설치하므로, 명시적 `NPM_CONFIG_REGISTRY`는 프리뷰 패키지도 제공하는 레지스트리를 가리켜야 함
- 이 선택자는 이 tap 전용이라 다른 formula에 영향을 주지 않음. formula 자체 변경을 테스트하려면 tap 저장소에서 PR을 체크아웃하고 `HOMEBREW_NO_AUTO_UPDATE=1`을 설정함

안정 릴리스로 돌아가려면 오버라이드를 지우고 tap의 `main` 브랜치를 복원한 뒤 업데이트하고 재설치한다.

```bash
unset HOMEBREW_VP_PR_VERSION HOMEBREW_NO_AUTO_UPDATE
git -C "$(brew --repository voidzero-dev/vite-plus)" switch main
brew update
brew reinstall voidzero-dev/vite-plus/vp
```

## 환경 관리 (Environment)

> 원문: https://viteplus.dev/guide/env

`vp env`는 Node.js 런타임 하나와 선택된 패키지 매니저 하나로 이루어진 JavaScript 환경 전체를 관리한다. npm, pnpm, Yarn, Bun은 대등한 패키지 매니저 패밀리다. 전역 CLI에 속하며 프로젝트 로컬 `vite-plus` 패키지에는 포함되지 않는다.

### 개요

프로젝트 환경은 독립적으로 선택되는 두 구성 요소로 본다.

- Node.js: JavaScript 도구와 스크립트를 실행하는 런타임. 프로젝트마다 필요한 버전을 선언할 수 있음
- 패키지 매니저: 의존성을 설치하고 관리함. 프로젝트마다 npm, pnpm, Yarn, Bun 중 하나와 그 버전을 선언할 수 있음

예를 들어 Node.js 24와 pnpm 10을 쓰는 프로젝트에서 Node.js 버전을 바꿔도 패키지 매니저 선택은 바뀌지 않고, 그 반대도 마찬가지다. Vite+는 명령을 실행할 때 두 구성 요소를 모두 해석하므로 도구를 직접 전환하지 않고 프로젝트를 오갈 수 있다.

- Vite+는 심(shim)으로 이 선택을 셸에 연결함. 심은 `node`, `npm`, `pnpm`, `yarn`, `bun`과 그 별칭 이름의 작은 런처임
- 관리 모드에서 심은 현재 프로젝트에 맞는 도구를 해석해 실행함
- `vp install` 같은 명령은 프로젝트가 선택한 패키지 매니저를 쓰지만, `pnpm`을 직접 호출하면 다른 매니저를 선택한 프로젝트에서도 항상 pnpm을 실행함
- 관리 모드가 기본이며, 새 설치 프로그램은 사용자가 환경 관리를 켜면 npm, pnpm, Yarn, Bun에 관리 모드를 기록함
- 대부분의 명령은 선택자가 없으면 두 구성 요소 모두에 작동하고, `node`, `pm`, `npm`, `pnpm`, `yarn`, `bun`을 붙여 범위를 좁힘. `pm`은 목록과 정리에서는 네 패밀리 전체, 프로젝트 작업에서는 선택된 단일 패키지 매니저를 뜻함

호환성을 위해 한정자 없는 버전은 Node.js 버전으로 해석된다.

```bash
vp env pin 22.0.0               # Node.js만
vp env pin pnpm@10.18.0         # pnpm만
vp env pin node@24 pnpm@12      # 두 구성 요소 모두
vp env pin 22.0.0 pnpm@10.18.0  # 역시 두 구성 요소 모두
```

- 프로젝트 버전 저장은 `vp env pin`, 폴백 버전 설정은 `vp env default`, 현재 셸 재정의는 `vp env use`, 해석된 환경 확인은 `vp env current`를 씀

### Node.js 선택

현재 디렉터리부터 상위로 올라가며 지원되는 선언이 있는 가장 가까운 디렉터리를 쓴다. 각 디렉터리 안에서는 다음 순서로 확인한다.

1. `.node-version` 파일
2. `package.json`의 `devEngines.runtime`(devEngines 표준)
3. `package.json`의 `engines.node`
4. `.nvmrc` 파일

어느 디렉터리도 버전을 선언하지 않으면 전역 기본값(`vp env default`), 그다음 최신 LTS를 쓴다.

- `lts` 별칭은 최신 LTS, `latest` 별칭은 LTS 여부와 관계없이 최신 안정 릴리스를 고르며 `27.0.0-alpha.0.0.0` 같은 프리릴리스는 건너뜀. 프리릴리스는 정확한 버전으로 지정해야 함
- `devEngines.runtime`은 개발 환경 요구사항을 선언하고 `engines.node`는 소비자 대상 지원 범위이므로 `devEngines.runtime`이 우선함. 선언 출처가 충돌하면 `vp env doctor`가 경고함
- `devEngines.runtime.version`은 npm, pnpm처럼 semver 버전과 범위만 받음. `lts/*`, `latest` 같은 별칭은 `.node-version`, `.nvmrc`, CLI 인자에서만 동작함
  - 이 필드가 버전을 고를 때 별칭이 있으면 기본 `onFail`(`error`)이나 `download`에서는 명령이 실패하고, `warn`이나 `ignore`에서는 그 항목을 건너뛰고 다음 출처를 확인함
  - 같은 디렉터리의 유효한 `.node-version`이 버전을 고르면 이 필드의 별칭은 경고만 내고, `onFail`이 `ignore`면 경고도 없음
  - 여기에 현재 LTS를 고정하려면 `vp env pin lts`를 실행함

pnpm도 `devEngines.runtime`에 선언된 런타임을 관리할 수 있다. pnpm과 Vite+가 모두 Node.js를 관리하면 같은 버전을 따로 내려받거나 다른 버전을 골라 명령마다 동작이 달라질 수 있다. Vite+로 Node.js와 pnpm 버전을 관리한다면 프로젝트의 `pnpm-workspace.yaml`(pnpm 11+)에 다음을 추가하고 커밋한다.

```yaml
runtimeOnFail: ignore
pmOnFail: ignore
```

- `runtimeOnFail`은 선언된 런타임에 대한 pnpm의 자동 관리를 끄고, `pmOnFail`은 pnpm이 `package.json`에 선언된 패키지 매니저 버전으로 전환하는 것을 막음
- `runtimeOnFail: ignore`는 Bun, Deno 같은 다른 선언 런타임에도 영향을 줌. 기존 프로젝트를 이 정책으로 바꾸면 다음 설치에서 `pnpm-lock.yaml`의 런타임 항목이 바뀔 수 있으므로 함께 검토하고 커밋함

### 패키지 매니저 선택

패키지 매니저 선택 우선순위는 다음과 같다.

1. 명시적 명령 오버라이드
2. `VP_PACKAGE_MANAGER`
3. 최상위 `packageManager`
4. `devEngines.packageManager`
5. lockfile이나 매니저별 설정
6. 해당 패키지 매니저의 전역 기본 버전
7. 해당 심의 최신 릴리스(`npm`은 Node.js 번들 버전)

`VP_PACKAGE_MANAGER`는 `vp install` 같은 명령의 매니저와 버전을 고른다. 패키지 매니저 심을 직접 호출하면 이 변수를 무시하고 별도의 버전 오버라이드를 쓴다.

| 변수 | 심 |
| --- | --- |
| `VP_NPM_VERSION` | `npm`, `npx` |
| `VP_PNPM_VERSION` | `pnpm`, `pnpx`, `pn`, `pnx` |
| `VP_YARN_VERSION` | `yarn`, `yarnpkg` |
| `VP_BUN_VERSION` | `bun`, `bunx` |

```bash
VP_PACKAGE_MANAGER=pnpm@10.18.0 vp install
VP_PNPM_VERSION=10.20.0 pnpm --version
```

- 이 변수들은 `10.18.0`, `10`, `latest`, `latest-10` 같은 버전, 범위, npm dist-tag를 받고, 해당 심에 적용되는 프로젝트 버전과 기본 버전을 재정의함. `vp install`이 고르는 매니저나 버전은 바꾸지 않음
- `vp env use pnpm@10.20.0`은 `vp env use node@22`가 `VP_NODE_VERSION`을 설정하듯 현재 셸에 `VP_PNPM_VERSION`을 설정함. 매니저마다 오버라이드가 따로라 Yarn을 바꿔도 pnpm 오버라이드는 남고, `vp env use`는 `VP_PACKAGE_MANAGER`를 건드리지 않음
- 직접 심은 해당 환경 변수 → (셸 래퍼가 없을 때) 해당 세션 파일 → 프로젝트 설정 → 패밀리 기본값 순으로 버전을 해석함. `vp env current pnpm`, `vp env which pnpm`은 이 심 선택을, `vp env current pm`은 vp 명령에 선택된 매니저를 보여 줌
- 오버라이드는 관리 모드에서 적용됨. 패키지 매니저는 Vite+가 실행한 뒤 스스로 버전을 바꿀 수도 있음. 예를 들어 pnpm 11+의 `pmOnFail` 기본값은 `download`라 `package.json`의 버전으로 되돌아갈 수 있으므로 `pmOnFail: ignore`를 설정함. pnpm 10의 대응 설정은 `managePackageManagerVersions`임
- 프로젝트 선택은 일치하는 심에만 적용됨. pnpm은 `pnpm`, `pnpx`, `pn`, `pnx`를 제어하고 `npm`은 독립적으로 해석됨. 일치하는 프로젝트 선택이 없으면 설정된 기본 버전, 없으면 프롬프트 없이 최신 릴리스를 씀. npm 심은 Node 번들 npm으로 폴백하며, `vp env use npm`은 프로젝트 버전이나 전역 기본값이 없을 때 독립 npm의 최신 릴리스를 현재 셸에 선택함
- 패키지 매니저 명세는 npm 순서대로 정확한 버전, semver 범위, dist-tag로 해석함. `default`는 `latest`의 별칭이지만 npm에서는 `PATH`의 npm을 고름
- `latest`, `latest-10` 같은 dist-tag 해석 결과는 1시간 캐시되고, 레지스트리에 접근할 수 없으면 만료된 캐시도 씀. `.npmrc`에 자격 증명이 있는 `https://registry.npmjs.org` 외 레지스트리는 사용자마다 응답이 다를 수 있어 매번 조회함
- `pn`은 `pnpm`과, `pnx`는 `pnpx`(`pnpm dlx`)와 같은 관리 바이너리를 실행하며 v11 미만 관리 pnpm에서도 동작함

### 환경 모드

관리 모드가 기본이다. Node.js와 설정된 패키지 매니저 심이 Vite+를 통해 해석되어 현재 프로젝트에 맞는 버전을 고른다.

```bash
vp env on       # 두 구성 요소 모두 관리 모드

vp env on node  # 구성 요소나 패밀리 단위로도 변경 가능
vp env off pm
vp env off pnpm
vp env on bun

vp env off      # 두 구성 요소 모두 시스템 우선 모드
```

- 시스템 우선 모드에서는 시스템 도구를 우선하고 관리형 설치로 폴백함
- 혼합 구성도 가능함. `PATH`로 Node.js를 찾는 패키지 매니저 런처는 Node 모드가 고른 런타임을 받음
- `pm`은 현재 지원되는 모든 패키지 매니저에 모드를 기록해 개별 선택을 대체하고, 범위 없는 `on`/`off`는 Node.js까지 함께 바꿈

### 명령: 설정 (Setup)

| 명령 | 설명 |
| --- | --- |
| `vp env setup` | 도구 심을 만들고 셸 설정 스크립트를 씀 |
| `vp env setup --refresh` | 저장된 선호로 Vite+ 심을 다시 만들고 셸 설정 스크립트를 재생성함 |
| `vp env on` / `vp env off` | 관리 모드와 시스템 우선 모드 전환. `node`, `pm`, `npm`, `pnpm`, `yarn`, `bun`으로 범위를 좁힘 |
| `vp env print` | 두 구성 요소의 PATH 설정을 출력함. 선택자로 하나만 출력 가능함 |

- 업그레이드는 설정을 자동으로 갱신하므로 이후 새 터미널을 열거나 셸 설정 스크립트를 다시 로드함
- PowerShell에서 `vp env use`가 현재 셸 세션에만 작용하려면 생성된 설정 스크립트를 현재 셸에서 dot-source해야 함. 이전 Vite+ 설치가 `%USERPROFILE%\.vite-plus`를 쓰면 그 디렉터리의 `env.ps1`을 씀

```powershell
. "$env:APPDATA\vite-plus\env.ps1"
```

- 이 줄을 PowerShell `$PROFILE` 끝에 추가하면 새 셸에 자동 적용되며 관리자 권한은 필요 없음

```powershell
# 프로필 파일이 없으면 생성
if (-not (Test-Path $PROFILE)) { New-Item $PROFILE -Force }

# 프로필 파일 편집
Invoke-Item $PROFILE
```

- Windows 명령 프롬프트(`cmd.exe`)는 `vp env use`에 필요한 래퍼 함수를 정의할 수 없으므로 생성된 `vp-use.cmd`를 씀. 이 대체 명령은 `vp env use`에만 필요하며, `vp env setup`이 Windows bin 디렉터리에 만듦

```batch
vp-use 20
node --version
vp-use --unset
```

- CI에서는 셸 초기화 없이 `vp env use`를 실행할 수 있음. 해석된 state 디렉터리에 런타임이나 패키지 매니저별 임시 세션 파일(`.session-node-version`, `.session-pnpm-version` 등)을 쓰고, 같은 작업의 이후 심 호출이 이 파일로 같은 환경을 해석함

#### 셸 자동 완성

전역 CLI는 Bash, Zsh, Fish, Nushell, PowerShell에서 Tab 자동 완성을 지원한다. `vp env setup` 후 출력된 셸 설정 안내를 따르면 켜지며, 명령과 `vp run`, `vpr` 뒤의 프로젝트 태스크 이름을 완성한다.

- Zsh: 셸이 자동 완성을 초기화하지 않았다면 설정 스크립트를 로드하기 전에 `autoload -Uz compinit; compinit`을 실행함
- Nushell: `PATH`에 `fish`가 필요하고 Nushell 0.112.1 이상을 씀

### 명령: 관리 (Manage)

- `vp env default`
  - 전역 Node.js 기본값과 설정된 각 패키지 매니저 버전을 보여 줌
  - 한정자 없는 버전은 Node.js를, `pnpm@10.18.0` 같은 한정 명세는 Bun, Yarn, npm 기본값을 바꾸지 않고 해당 패키지 매니저 심 기본값을 설정함
  - `--unset`은 범위를 지정하지 않으면 모든 기본값을 지움
  - `vp env default <lts|latest>`와 `pnpm@latest`, `pnpm@latest-10` 같은 dist-tag는 사용할 때마다 다시 해석되어 `latest`는 새 major까지 따라감. `24`, `pnpm@10` 같은 다른 버전과 범위는 설정 시점에 정확한 버전으로 해석됨
- `vp env pin`
  - 프로젝트 고정을 보여 주거나 씀. Node.js 고정은 현재 디렉터리를, 패키지 매니저 고정은 워크스페이스 루트 `package.json`(워크스페이스 밖이면 현재 프로젝트 `package.json`)을 씀. 둘 다 고정하면 서로 다른 두 파일이 바뀔 수 있음
  - 호환성을 위해 기존 `.node-version`과 최상위 `packageManager` 필드는 계속 갱신함. 기존 `.nvmrc`는 현재 디렉터리의 유효 Node 출처일 때 갱신하며 주석과 기타 내용은 보존함. 그 밖에는 해당 `devEngines` 항목을 씀
  - `--target node-version`, `--target nvmrc`, `--target dev-engines`, `--target package-manager`로 고정 출처를 명시할 수 있음(프로젝트 디렉터리는 바뀌지 않음)
  - 하위 디렉터리에서 고정해도 상속된 `.nvmrc`는 수정하지 않음
- `vp env unpin`(`vp env pin --unpin`의 별칭)
  - 기본적으로 두 유효 고정을 모두 제거하고, 선택자로 하나만 제거함. 범위 규칙은 `pin`과 같고 `--target`으로 출처를 고름
  - 출력은 제거된 패키지 매니저 필드나, 일치하는 고정이 없을 때 확인한 필드를 알려 줌. 우선순위가 낮은 선언은 지우지 않음
- `vp env use`: 프로젝트 환경 전체를 활성화함. 명시적 명세는 선택된 구성 요소를 재정의하고, `--unset`은 범위가 없으면 둘 다 지움
- `vp env install`: 해석된 환경 전체, 선택한 구성 요소, 또는 명시적 명세를 설치함
- `vp env uninstall`: `22`나 `lts` 같은 버전이나 선택자로 해석된 Node.js 버전을 제거함. 패키지 매니저는 `pnpm@10.18.0`처럼 한정된 정확한 버전이 필요함
- `vp env clean`: 사용하지 않는 설치를 제거함. `clean node`, `clean pm`, 구체적 매니저로 범위를 지정함. 현재 버전과 설정된 기본 버전은 보존되고, Node.js 정리는 중단된 설치의 부분 다운로드도 제거함
- `vp env exec`: 해석된 환경에서 명령을 실행함. `--node`, `--package-manager`를 쓰며 `--npm`은 `--package-manager npm@…`의 별칭임
- `vp node`: 해석된 Node.js 런타임을 쓰고 선택된 패키지 매니저 경로를 자식 프로세스에 노출함. Node.js를 그대로 실행하므로 TypeScript 파일은 Node.js 타입 제거만 받음. 완전한 TypeScript 지원은 `vpx <file>`을 씀

### 명령: 확인 (Inspect)

| 명령 | 설명 |
| --- | --- |
| `vp env current` | 현재 해석된 환경 표시 |
| `vp env doctor` | 환경 진단. `node`, `pm`(모든 패키지 매니저), `npm`, `pnpm`, `yarn`, `bun`으로 범위를 좁힘 |
| `vp env which` | 사용될 도구 경로 표시 |
| `vp env list` | Node.js, npm, pnpm, Yarn, Bun 섹션을 따로 표시, 선택자로 좁힘 |
| `vp env list-remote` | Node.js와 네 PM 레지스트리를 동시에 조회, 선택자로 네트워크 작업을 줄임. `--lts`는 암묵적으로 Node.js를 선택함 |

프로젝트를 설정할 때는 `vp env pin`으로 버전을 고정한다. 이후 `vp install`, `vp dev`, `vp build`를 평소처럼 쓰면 Vite+가 프로젝트에 맞는 런타임을 고른다.

### 예시

```bash
# 설정
vp env setup                  # Node.js와 패키지 매니저 심 생성
vp env on                     # Node.js와 패키지 매니저 관리
vp env off pm                 # 패키지 매니저만 시스템 우선
vp env off pnpm               # pnpm만 시스템 우선
vp env print                  # 두 구성 요소의 PATH 설정 출력

# 관리
vp env pin lts                # Node.js만 정확한 버전으로 고정
vp env pin node@26            # Node.js 26을 정확한 버전으로 고정
vp env pin lts pnpm@10        # 두 구성 요소를 정확한 버전으로 고정
vp env pin pnpm@latest-10     # pnpm을 latest-10 dist-tag 버전으로 고정
vp env install                # 해석된 환경 전체 설치
vp env use 20 pnpm@10         # 이 셸에서 두 구성 요소 재정의
vp env use --unset pnpm       # pnpm 세션 버전만 제거
vp env use --unset pm         # 모든 패키지 매니저 세션 버전 제거

# 관리(전역)
vp env default lts            # 새 major를 포함해 항상 최신 LTS 사용
vp env default node@24        # Node.js 기본값을 정확한 버전으로 고정
vp env default pnpm@10        # pnpm 기본값을 정확한 버전으로 고정
vp env clean                  # 쓰지 않는 관리형 Node.js, 패키지 매니저 버전 제거

# 확인
vp env current                # 현재 해석된 환경
vp env current --json         # 자동화용 JSON 출력
vp env which node             # 사용될 node 바이너리
vp env which npx              # packageManager가 일치하면 고정된 패키지 매니저 별칭 표시
vp env list                   # 로컬에 설치된 모든 구성 요소
vp env list node              # Node.js 설치만
vp env list-remote --lts      # Node.js LTS 버전만

# 실행
vp env exec --node lts --package-manager pnpm@10 pnpm install
vp env exec node -v           # 자동 버전 해석을 쓰는 심 모드
vp node script.js             # 해석된 버전으로 Node.js 스크립트 실행
vp node -e "console.log(1+1)" # node 플래그나 인자를 그대로 전달
```

### JSON 출력

`current`, `list`, `list-remote`의 JSON 출력은 구성 요소별로 구성된다. `current --json`은 형제 객체 `node`와 `package_manager`를 반환한다.

```json
{
  "node": {
    "version": "22.0.0",
    "source": "devEngines.runtime",
    "source_path": "/project/package.json",
    "project_root": "/project",
    "bin_path": "/home/.local/share/vite-plus/js_runtime/node/22.0.0/bin/node",
    "installed": true,
    "mode": "managed"
  },
  "package_manager": {
    "name": "pnpm",
    "version": "10.18.0",
    "source": "packageManager",
    "source_path": "/project/package.json",
    "project_root": "/project",
    "bin_paths": {
      "pnpm": "/home/.local/share/vite-plus/package_manager/pnpm/10.18.0/pnpm/bin/pnpm",
      "pnpx": "/home/.local/share/vite-plus/package_manager/pnpm/10.18.0/pnpm/bin/pnpx"
    },
    "installed": true,
    "mode": "managed"
  }
}
```

`list --json`과 `list-remote --json`은 구성 요소 배열을 묶는다.

```json
{
  "node": [],
  "package_managers": {
    "npm": [],
    "pnpm": [],
    "yarn": [],
    "bun": []
  }
}
```

- 선택자를 주면 선택하지 않은 최상위 필드나 PM 패밀리를 생략함
- 선택한 레지스트리 요청이 하나라도 실패하면 부분 결과를 출력하지 않고 오류를 냄

### 커스텀 Node.js 미러

`VP_NODE_DIST_MIRROR`로 Node.js 버전 조회와 다운로드에 미러를 쓴다. 기본 URL은 macOS, Windows, glibc Linux에서 `https://nodejs.org/dist`, musl Linux에서 `https://unofficial-builds.nodejs.org/download/release`다.

```bash
# 커스텀 미러에서 특정 버전 설치
VP_NODE_DIST_MIRROR=https://my-mirror.example.com/nodejs/dist vp env install 22

# 커스텀 미러로 전역 기본 버전 설정
VP_NODE_DIST_MIRROR=https://my-mirror.example.com/nodejs/dist vp env default lts

# 셸 프로필에 영구 설정
echo 'export VP_NODE_DIST_MIRROR=https://my-mirror.example.com/nodejs/dist' >> ~/.zshrc
```

### Node.js 서명 검증

공식 `nodejs.org` 배포에서 Node.js를 설치할 때는 PGP 서명된 `SHASUMS256.txt.asc`를 내려받아 번들된 Node.js 릴리스 키로 검증한 뒤에야 체크섬을 신뢰한다. 변조된 `SHASUMS256.txt`와 그에 맞춘 악성 아카이브 조합을 막기 위해서다. 이후 내려받은 아카이브의 SHA-256 체크섬은 항상 검증한다.

- 프록시 차단 등으로 `SHASUMS256.txt.asc` 다운로드가 실패하면 같은 릴리스 디렉터리의 `SHASUMS256.txt`와 분리 서명 `SHASUMS256.txt.sig`를 받아 같은 키로 검증함
- 두 서명 파일 모두 받지 못하면 설치를 멈추고 실패한 파일별 HTTP 상태나 네트워크 오류를 나열함. 프록시 규칙에서 이 파일을 허용하거나 신뢰할 수 있는 미러를 `VP_NODE_DIST_MIRROR`로 지정함
- 잘못된 서명은 즉시 설치를 멈추며, 다른 파일을 시도하거나 체크섬 전용 검증으로 폴백하지 않음
- 일반 `SHASUMS256.txt`만 게시하는 커스텀 미러는 체크섬 전용 검증으로 폴백함. `.asc`를 게시하는 미러는 서명을 검증하고 잘못된 서명은 치명적 오류임
- 향후 키링이나 인증서 문제로 다운로드가 막히면 `VP_NODE_SKIP_SIGNATURE_VERIFY`로 PGP 검증을 일시적으로 우회할 수 있음. SHA-256 체크섬은 여전히 검증되고 경고가 출력됨

```bash
VP_NODE_SKIP_SIGNATURE_VERIFY=1 vp env install 22
```

### nvm, fnm 대체

`vp env`는 Node.js 버전 관리에서 nvm과 fnm을 대체할 수 있다. 그 도구들이 쓰는 버전 파일을 읽으므로 기존 프로젝트를 바꿀 필요가 없다. `vp env` 명령은 Node.js를 직접 실행하지 않으므로 Node.js 16, 18 같은 이전 릴리스를 쓰는 프로젝트도 동작한다.

- `.nvmrc`, `.node-version`이 그대로 동작하고, `package.json`의 `engines.node`, `devEngines.runtime`도 읽음
- `.nvmrc`에는 `18.20.8`/`v18.20.8` 같은 정확한 버전, `18` 같은 major, `lts/*`/`lts/hydrogen` 같은 LTS 별칭, 최신 릴리스를 뜻하는 `node`를 쓸 수 있음. `system`, `default`, `iojs`는 무시하고 다음 출처를 확인함
- `fnm env --use-on-cd`나 nvm auto-use 스크립트 같은 디렉터리 변경 훅이 필요 없음. `node`, `npm`, `npx` 심이 실행될 때마다 현재 디렉터리의 버전을 고르므로, 심 디렉터리가 `PATH`에 있으면 에디터나 스크립트도 같은 버전을 씀
- 심이 설치되지 않은 버전을 필요로 하면 Vite+가 설치함. 미리 설치하려면 `vp env install`을 씀

| 작업 | nvm | fnm | Vite+ |
| --- | --- | --- | --- |
| 버전 설치 | `nvm install 18` | `fnm install 18` | `vp env install 18` |
| 현재 셸에서 버전 사용 | `nvm use 18` | `fnm use 18` | `vp env use 18` |
| 기본 버전 설정 | `nvm alias default 18` | `fnm default 18` | `vp env default 18` |
| 프로젝트 버전 고정 | `.nvmrc` 편집 | `.node-version` 편집 | `vp env pin 18` |
| 현재 버전 표시 | `nvm current` | `fnm current` | `vp env current` |
| 설치된 버전 목록 | `nvm ls` | `fnm list` | `vp env list node` |
| 설치 가능한 버전 목록 | `nvm ls-remote` | `fnm list-remote` | `vp env list-remote node` |
| 특정 버전으로 명령 실행 | `nvm exec 18 node app.js` | `fnm exec --using=18 node app.js` | `vp env exec --node 18 node app.js` |
| `node` 경로 표시 | `nvm which current` | | `vp env which node` |
| 버전 제거 | `nvm uninstall 16.20.2` | `fnm uninstall 16.20.2` | `vp env uninstall 16.20.2` |

- `vp env use`는 현재 셸만 바꾸며 `vp env setup`의 셸 설정이 필요함. 명령 프롬프트에서는 `vp-use`를 씀
- `vp env pin`은 기존 `.nvmrc`나 `.node-version` 파일을 갱신함

#### nvm, fnm에서 이전하기

1. Vite+ 전역 CLI를 설치함
2. Vite+가 Node.js를 관리하게 함

```bash
vp env on node
```

3. `~/.zshrc`, `~/.bashrc`, PowerShell `$PROFILE` 같은 셸 프로필에서 nvm이나 fnm을 로드하는 줄을 제거함. 이 줄들이 `PATH`에서 nvm, fnm의 `node`를 Vite+ 심보다 앞에 둠

```bash
# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# fnm
eval "$(fnm env --use-on-cd)"
```

4. 새 터미널에서 `vp env doctor node`를 실행함. `PATH` 섹션의 `node` 줄이 Vite+ 심이어야 하며, `node ~/.nvm/... (not vp shim)` 같은 경고는 다른 `node`가 아직 앞에 있다는 뜻임
5. 각 프로젝트에서 `node -v`로 선택된 버전을 확인함
6. 필요한 전역 명령줄 도구를 `vp install -g`로 다시 설치함. nvm, fnm 아래에서 `npm install -g`로 설치한 패키지는 그 도구의 디렉터리에 남음
7. 프로젝트를 확인한 뒤 nvm이나 fnm을 제거함

- `vp env`는 Node.js 프로젝트가 해당 OS와 CPU 아키텍처용 바이너리를 게시한 릴리스라면 오래된 버전도 설치할 수 있음. 다만 실행하는 패키지 매니저와 다른 도구에는 각자의 Node.js 요구사항이 있음

## Vite+ 업그레이드 (Upgrading Vite+)

> 원문: https://viteplus.dev/guide/upgrade

전역 `vp` 바이너리는 `vp upgrade`로, Homebrew가 소유한 설치는 Homebrew로 업데이트한다. 업그레이드 대상은 머신에 설치된 전역 `vp` 명령과 개별 프로젝트가 쓰는 로컬 `vite-plus` 패키지 두 가지이며 서로 독립적으로 올릴 수 있다.

### 툴체인 확인

`vp toolchain`은 현재 디렉터리의 구성 요소를 보여 준다. 프로젝트에 로컬 `vite-plus`가 있으면 그것을 기준으로 하고, `--global`이나 `-g`를 주면 전역 `vp`의 릴리스를 보여 준다.

```bash
vp toolchain
vp toolchain vite
vp toolchain vite rolldown oxc
vp toolchain --json
vp toolchain --global
```

- `vp why <package>`는 패키지 매니저의 의존성 그래프를 보여 줄 뿐, `@voidzero-dev/vite-plus-core`에 번들된 코드나 Vite+에 컴파일된 엔진은 보여 주지 못함. 그 버전과 관계는 `vp toolchain`으로 확인함

### 전역 `vp`

```bash
vp upgrade                        # 최신 버전으로 업그레이드
vp upgrade --check                # 설치하지 않고 업데이트 확인
vp upgrade <version>              # 특정 버전 설치
vp upgrade --registry <registry>  # 커스텀 npm 레지스트리 사용
```

#### 자동 업데이트 확인

- 전역 CLI는 일반 터미널 사용 중 백그라운드로 업데이트를 확인하고 결과를 24시간 캐시함
- 새 버전이 있으면 설치하지 않고 stderr에 안내만 출력함
- `VP_NO_UPDATE_CHECK=1`로 끌 수 있고, CI와 Homebrew 설치에서는 꺼져 있음

#### 기존 설치를 분할 디렉터리 레이아웃으로 옮기기

Vite+ 0.3.0이 분할 디렉터리 레이아웃을 지원하는 첫 릴리스다. 0.2.x 이하는 새 설치와 업그레이드 모두 단일 루트 레이아웃을 쓴다.

- `vp upgrade`는 Unix의 `~/.vite-plus`, Windows의 `%USERPROFILE%\.vite-plus`에 있는 기존 기본 설치를 그 자리에서 업그레이드할 뿐 분할 플랫폼 디렉터리로 옮기지 않으며, 기존 레이아웃을 계속 써도 됨
- 분할 레이아웃을 쓰려면 기존 설치를 제거하고 다시 설치함. 현재 설치를 쓰는 셸에서 `vp implode`를 실행하면 생성된 환경 파일과 셸 프로필 항목이 제거되지만 현재 셸의 디렉터리 변수는 해제되지 않으므로, 설치 전에 Vite+ 디렉터리 변수를 모두 해제하거나 새 셸에서 설치함
- `vp implode`는 Vite+가 관리하는 Node.js 런타임, 전역 패키지, 설정, 캐시를 모두 지우므로, 그 데이터를 다시 만들고 싶지 않으면 기존 레이아웃을 유지함

```bash
vp implode
unset VP_HOME VP_DATA_DIR VP_BIN_DIR VP_CACHE_DIR
curl -fsSL https://vite.plus | bash
```

```powershell
vp implode
Remove-Item Env:\VP_HOME, Env:\VP_DATA_DIR, Env:\VP_BIN_DIR, Env:\VP_CACHE_DIR -ErrorAction SilentlyContinue
irm https://vite.plus/ps1 | iex
```

- 셸 프로필이나 시스템 환경의 `VP_HOME`, `VP_DATA_DIR`, `VP_BIN_DIR`, `VP_CACHE_DIR` 영구 정의도 제거함. 새 설치는 남아 있는 `VP_HOME`이나 완전한 `VP_*_DIR` 그룹을 쓰고, `VP_HOME`은 단일 루트 레이아웃을 선택함

#### 롤백

Vite+는 최근 3개 버전을 설치해 두어 빠르게 되돌릴 수 있다.

```bash
vp upgrade --rollback
```

- 업그레이드마다 더 오래된 버전은 자동으로 정리되지만, 활성 버전과 직전 버전은 항상 유지되어 롤백 대상이 지워지지 않음

#### Homebrew

```bash
brew upgrade voidzero-dev/vite-plus/vp
```

- `vp upgrade`는 설치된 formula를 감지하고 다른 버전을 내려받지 않고 Homebrew 업그레이드 명령을 보여 줌. `--force`, 특정 버전, `--rollback`도 마찬가지이며 스크립트 설치의 롤백과 자동 정리는 Homebrew 설치에 적용되지 않음
- 업그레이드 후 `vp`를 실행해 새 버전의 의존성을 사용자 데이터 디렉터리에 설치함
- tap 설치에서 `vp upgrade --check`는 `brew outdated voidzero-dev/vite-plus/vp`를 안내함

### 프리뷰 빌드

일부 Vite+ PR은 npm 릴리스 전에 테스트용 임시 패키지를 게시한다. 특정 수정이나 업스트림 의존성 업데이트를 검증할 때 쓰는 nightly 성격의 빌드이며, 평소에는 게시된 `latest` 릴리스를 쓰는 것이 좋다.

- 적격 PR의 각 커밋이 레지스트리 브리지(https://registry-bridge.viteplus.dev/)에 게시됨. 브리지는 이 빌드를 `0.0.0-commit.<sha>` 형식의 일반 npm 버전으로 제공하고 나머지 패키지는 npm 레지스트리로 프록시함. 변경 가능한 URL 대신 일반 버전 명세로 설치하므로 CI에서도 같은 버전이 해석됨
- `vite-plus`와 `@voidzero-dev/vite-plus-core`가 같은 `0.0.0-commit.<sha>` 버전으로 게시되고, 각 PR에 최신 커밋의 정확한 버전과 설치 방법이 댓글로 달림
- 업스트림 의존성을 자동 업데이트하는 PR에서도 프리뷰 빌드를 찾을 수 있음
- PR 번호나 커밋 SHA로 지정하는 것이지 안정 버전 범위가 아니므로, 메인테이너가 요청하지 않는 한 오래 유지하는 브랜치에 남겨 두지 않음

#### 전역 `vp` 프리뷰

Homebrew 설치는 tap 프리뷰 방법을 따른다. 그 밖에는 설치 프로그램에 `VP_PR_VERSION`으로 PR 번호나 커밋 SHA를 넘긴다.

```bash
curl -fsSL https://vite.plus | VP_PR_VERSION=<pr-or-sha> bash
```

```powershell
$env:VP_PR_VERSION = "<pr-or-sha>"
irm https://vite.plus/ps1 | iex
Remove-Item Env:\VP_PR_VERSION
```

- 설치 프로그램이 레지스트리 브리지로 참조를 `0.0.0-commit.<sha>` 빌드로 해석해 일반 버전처럼 설치함
- `vp toolchain --global`로 활성 빌드와 도구 버전을 확인하고, 테스트 후 `vp upgrade --force`나 `VP_PR_VERSION` 없는 설치 프로그램으로 게시 릴리스를 복원함
- 프로젝트에서 같은 프리뷰를 쓰려면 앞의 "프로젝트의 Vite+ 업데이트 > 프리뷰 빌드"를 따름

## Vite+ 제거 (Removing Vite+)

> 원문: https://viteplus.dev/guide/implode

`vp implode`는 Vite+가 관리하는 전역 `vp` 설치와 관련 사용자 데이터를 머신에서 제거한다. Vite+가 런타임, 패키지 매니저, 관련 로컬 도구 상태를 더 이상 관리하지 않기를 원할 때 쓴다. 프로젝트의 `vite-plus` 의존성이나 Homebrew가 소유한 패키지는 제거하지 않는다.

```bash
vp implode
```

- 명령이 나열하는 디렉터리와 셸 프로필을 검토한 뒤 `boom`을 입력해야 제거됨. 다른 입력은 취소함
- 확인 프롬프트는 `vp implode --yes`로 건너뜀

공식 Homebrew tap 설치는 먼저 `vp implode`로 Vite+가 관리하는 런타임, 전역 패키지, 설정, 심, 셸 항목을 지운 뒤 Homebrew 패키지를 제거한다.

```bash
vp implode
brew uninstall voidzero-dev/vite-plus/vp
```

- 확인 프롬프트는 Homebrew 패키지가 남는다는 점을 설명하고, 정리 후 소유 formula의 제거 명령을 보여 줌
- 설치 방식을 바꾸면서 데이터를 유지하려면 `vp implode` 대신 Homebrew 전환 절차를 따름
- `vp`를 다시 실행하기 전에 터미널을 재시작함. Bash에서는 `hash -r`로 캐시된 명령 경로를 지울 수 있음. Homebrew 패키지가 남아 있으면 다음 `vp` 명령이 첫 실행 설정을 다시 시작함

## IDE 통합 (IDE Integration)

> 원문: https://viteplus.dev/guide/ide-integration

Vite+는 VS Code, Zed, JetBrains IDE를 지원한다. `vp create`와 `vp migrate`가 에디터별 설정을 프로젝트에 자동으로 써 줄 수 있으며, 생성이나 마이그레이션 중에 어떤 에디터 설정을 쓸지 묻는다.

### VS Code

Vite Plus Extension Pack(`VoidZero.vite-plus-extension-pack`)을 설치한다. 현재 포함된 확장은 다음과 같다.

- `Oxc`: `vp check`로 포맷과 린트
- `Vitest`: `vp test`로 테스트 실행

수동으로 설정하려면 다음 파일을 만든다.

```json
// .vscode/extensions.json
{
  "recommendations": ["VoidZero.vite-plus-extension-pack"]
}
```

```json
// .vscode/settings.json
{
  "editor.defaultFormatter": "oxc.oxc-vscode",
  "[javascript]": { "editor.defaultFormatter": "oxc.oxc-vscode" },
  "[javascriptreact]": { "editor.defaultFormatter": "oxc.oxc-vscode" },
  "[typescript]": { "editor.defaultFormatter": "oxc.oxc-vscode" },
  "[typescriptreact]": { "editor.defaultFormatter": "oxc.oxc-vscode" },
  "oxc.disableNestedConfig": true,
  "oxc.fmt.disableNestedConfig": true,
  "editor.formatOnSave": true,
  "editor.formatOnSaveMode": "file",
  "editor.codeActionsOnSave": {
    "source.fixAll.oxc": "explicit"
  }
}
```

- 프로젝트가 공유하는 기본 포매터를 지정하고 저장 시 Oxc 기반 수정 액션을 켬
- `[javascript]`, `[typescript]` 같은 언어별 블록이 필요한 이유: VS Code는 사용자 수준 `[language]` 설정을 워크스페이스 수준 `editor.defaultFormatter`보다 우선하므로, 없으면 전역 Prettier 설정이 별다른 알림 없이 적용됨
- `oxc.disableNestedConfig`, `oxc.fmt.disableNestedConfig`는 중첩된 Oxlint, Oxfmt 설정이 루트 Vite+ 설정과 어긋나지 않게 함
- Oxfmt가 부분 포맷을 지원하지 않으므로 `formatOnSaveMode: "file"`을 씀

`vp`가 `PATH`에 있고 VS Code의 NPM Scripts 패널이 `vp run`을 쓰게 하려면 사용자 설정이나 `.vscode/settings.json`에 스크립트 러너를 지정한다.

```json
{
  "npm.scriptRunner": "vp"
}
```

### Zed

Zed 확장 마켓플레이스에서 `oxc-zed` 확장을 설치하면 `vp check`로 포맷과 린트를 제공한다. 수동 설정은 다음과 같다.

```json
// .zed/settings.json
{
  "lsp": {
    "oxlint": {
      "initialization_options": {
        "settings": {
          "run": "onType",
          "fixKind": "safe_fix"
        }
      }
    },
    "oxfmt": {
      "initialization_options": {
        "settings": {
          "fmt.configPath": "./vite.config.ts",
          "run": "onSave"
        }
      }
    }
  },
  "languages": {
    "JavaScript": {
      "format_on_save": "on",
      "prettier": { "allowed": false },
      "formatter": [
        { "language_server": { "name": "oxfmt" } },
        { "code_action": "source.fixAll.oxc" }
      ]
    },
    "JSX": {
      "format_on_save": "on",
      "prettier": { "allowed": false },
      "formatter": [{ "language_server": { "name": "oxfmt" } }]
    },
    "TypeScript": {
      "format_on_save": "on",
      "prettier": { "allowed": false },
      "formatter": [{ "language_server": { "name": "oxfmt" } }]
    },
    "TSX": {
      "format_on_save": "on",
      "prettier": { "allowed": false },
      "formatter": [{ "language_server": { "name": "oxfmt" } }]
    },
    "Vue.js": {
      "format_on_save": "on",
      "prettier": { "allowed": false },
      "formatter": [{ "language_server": { "name": "oxfmt" } }]
    }
  }
}
```

- `oxfmt`의 `fmt.configPath`를 `./vite.config.ts`로 두면 에디터의 저장 시 포맷이 Vite+ 설정의 `fmt` 블록과 일치함
- 자동 생성되는 전체 설정은 CSS, HTML, JSON, Markdown 등 추가 언어도 포함하므로 `vp create`나 `vp migrate`로 받는 것이 좋음

### JetBrains (IntelliJ, WebStorm 등)

JetBrains 마켓플레이스에서 Oxc 플러그인을 설치한다. XML 파일 병합이 복잡해서, 파일이 이미 있으면 Vite+는 병합하지 않고 교체할지 묻는다. 수동 설정은 다음과 같다.

```xml
<!-- .idea/externalDependencies.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<project version="4">
  <component name="ExternalDependencies">
    <plugin id="com.github.oxc.project.oxcintellijplugin" />
  </component>
</project>
```

```xml
<!-- .idea/workspace.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<project version="4">
  <!-- other settings... -->
  <component name="PropertiesComponent">
    <![CDATA[{
      "keyToString": {
        // other settings
        "javascript.nodejs.core.library.configured.version": "24.18.0", // 선택한 Node.js 버전으로 교체
        "javascript.nodejs.core.library.typings.version": "24.13.3", // 런타임에 맞는 @types/node 버전(원하지 않으면 생략)
        "javascript.preferred.runtime.type.id": "node",
        "nodejs_package_manager_path": "pnpm" // 사용할 패키지 매니저로 교체
      }
    }]]>
  </component>
</project>
```

```xml
<!-- .idea/OxfmtSettings.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<project version="4">
  <component name="OxfmtSettings">
    <option name="preferOxfmtCodeStyleSettings" value="true" />
  </component>
</project>
```

`.idea` 폴더는 보통 gitignore되므로, 워크스페이스에 쓸 플러그인을 알려 주는 `externalDependencies.xml`이 포함되도록 메인 `.gitignore`에 다음 줄을 추가한다.

```gitignore
!.idea/externalDependencies.xml
```

## CI (Continuous Integration)

> 원문: https://viteplus.dev/guide/ci

### 개요

`voidzero-dev/setup-vp`로 CI 환경에서 Vite+를 쓴다. GitHub Actions, GitLab CI/CD, Azure Pipelines 통합을 제공한다.

- 세 통합 모두 Vite+를 설치하고, 프로젝트의 Node.js 버전을 고르고, 프로젝트 의존성을 설치할 수 있음
- GitHub Action과 Azure Pipelines 템플릿은 패키지 매니저 데이터를 자동으로 캐시할 수 있음
- GitLab CI/CD는 작업의 네이티브 캐시 설정을 쓰고, 설정 런타임을 시작하려면 Node.js가 필요함

### setup-vp 버전 관리

- 예시의 `<setup-vp-version>`은 `setup-vp` 릴리스 페이지의 정확한 버전이나 커밋 SHA로 설정함
- `v1` 태그는 더 이상 업데이트되지 않으므로 쓰지 않음
- `vp migrate`는 `.github` 아래 워크플로와 composite action의 정확한 `voidzero-dev/setup-vp@v1` 참조를 해당 Vite+ 버전이 아는 최신 릴리스의 정확한 버전으로 바꾸고, 기존 정확한 버전과 커밋 SHA는 그대로 둠

### 설치 중 Node.js

설치 프로그램은 기본적으로 Vite+ 저장소의 `.node-version`에 고정된 Node.js 버전을 쓴다. `VP_SETUP_NODE_VERSION`을 지원하는 버전에서는 `setup-vp`가 설치에도 프로젝트 버전을 쓰게 해, 그 버전이 전역 CLI와 고정 `pnpm`을 모두 지원하면 두 번째 Node.js 다운로드를 피한다.

- `setup-vp`는 설치 프로그램을 시작하기 전에 버전을 고름. 명시적 Node.js 버전이 버전 파일 입력보다 우선하고, 둘 다 없으면 프로젝트 선언 순서로 작업 디렉터리와 상위를 확인함
- 선택한 값은 `VP_SETUP_NODE_VERSION`으로 넘기며, 설치 프로그램 자체는 프로젝트 선언을 읽지 않음
- 선택이 없거나, Node.js 관리가 꺼져 있거나, 선택한 버전이 호환되지 않으면 내장 기본값을 씀. 이전 설치 프로그램은 기존 동작을 유지함
- 자동 프로젝트 탐색은 세션 오버라이드를 만들지 않으므로 이후 명령은 일반 디렉터리 기반 선택을 유지함
- GitHub Actions와 GitLab CI/CD는 `node-version`이나 `node-version-file`, Azure Pipelines는 `nodeVersion`이나 `nodeVersionFile`로 설정함

### GitHub Actions

GitHub Action이 Vite+, 필요한 Node.js 버전, 패키지 매니저를 설정하므로 보통 `setup-node`, 패키지 매니저 설정, 의존성 설치, 수동 의존성 캐싱 단계가 따로 필요 없다.

```yaml
# .github/workflows/ci.yml
- uses: voidzero-dev/setup-vp@<setup-vp-version>
  with:
    node-version: '24'
    cache: true
- run: vp check
- run: vp test
- run: vp build
```

- `setup-vp`는 기본적으로 `vp install`을 실행함. `run-install: false`로 끄면 다른 명령 전에 `vp install` 단계를 추가해야 함
- `cache: true`면 의존성 캐싱을 자동으로 처리함
- `setup-vp`가 캐시하는 것은 패키지 매니저 데이터이고, CI 실행 간 Vite Task 결과를 재사용하려면 GitHub Actions Cache나 원격 캐싱을 씀

### GitLab CI/CD

재사용 가능한 `setup-vp` 원격 템플릿을 쓴다. 원격 URL과 `setup-ref`는 같은 릴리스 태그나 커밋 SHA로 설정한다.

```yaml
# .gitlab-ci.yml
include:
  - remote: 'https://raw.githubusercontent.com/voidzero-dev/setup-vp/<setup-vp-version>/gitlab/setup-vp.yml'
    inputs:
      setup-ref: '<setup-vp-version>'

test:
  extends: .setup-vp
  image: node:24
  script:
    - vp check
    - vp test
    - vp build
```

- 템플릿은 설정 런타임을 시작하려고 Node.js가 필요하므로 Node.js 이미지를 쓰거나 작업에 Node.js를 제공함. `node-version`이나 `node-version-file`로 `vp env use`를 통해 관리형 프로젝트 런타임을 고름
- 의존성 캐싱은 작업의 GitLab `cache` 키워드로 설정함
- Bash와 `curl` 또는 `wget`이 있는 Unix 계열 러너 환경이 필요함

### Azure Pipelines

GitHub 서비스 연결을 `github`라는 이름으로 만들고 `setup-vp` 저장소의 스텝 템플릿을 참조한다.

```yaml
# azure-pipelines.yml
resources:
  repositories:
    - repository: setupVp
      type: github
      endpoint: github
      name: voidzero-dev/setup-vp
      ref: refs/tags/<setup-vp-version>

pool:
  vmImage: ubuntu-latest

steps:
  - checkout: self
  - template: azure/setup-vp.yml@setupVp
    parameters:
      setupRef: '<setup-vp-version>'
      nodeVersion: 24.x
      cache: true
      runInstall: true
  - script: vp check
  - script: vp test
  - script: vp build
```

- 엄격한 재현성을 위해 `ref`와 `setupRef`를 같은 태그나 커밋 SHA로 고정함
- Microsoft 호스팅 Linux, macOS, Windows 에이전트를 지원함
- `UseNode@1`이 `bootstrapNodeVersion`으로 설정 런타임용 Node.js를 제공하고, `nodeVersion`, `nodeVersionFile`이 `vp env use`로 관리형 프로젝트 런타임을 고르며, `Cache@2`가 패키지 매니저 데이터를 캐시함

### 자동 버전 업데이트

Dependabot과 Renovate는 GitHub Actions 워크플로의 정확한 버전을 업데이트할 수 있다.

```yaml
# .github/dependabot.yml
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
```

- Dependabot은 매주 `.github/workflows`의 `uses:` 항목을 확인함
- Renovate의 GitHub Actions 매니저는 기본적으로 `uses:` 항목을 감지하므로 `setup-vp`용 패키지 규칙이 필요 없음
- 커밋 SHA를 쓰면 정확한 릴리스 태그를 주석으로 남겨야 Renovate가 업데이트를 찾음

```yaml
- uses: voidzero-dev/setup-vp@<commit-sha> # <setup-vp-version>
```

- 이 설정은 GitHub Actions에만 적용되며, GitLab CI/CD와 Azure Pipelines에서는 두 버전 값을 함께 갱신해야 함

### 기존 워크플로 단순화

기존 GitHub Actions 워크플로를 옮길 때는 Node, 패키지 매니저, 캐시 설정 블록을 `setup-vp` 단계 하나로 대체할 수 있는 경우가 많다.

```yaml
# Before
- uses: pnpm/action-setup@v6
  with:
    version: 11

- uses: actions/setup-node@v6
  with:
    node-version: '24'
    cache: pnpm

- run: pnpm ci && pnpm dev:setup
- run: pnpm check
- run: pnpm test
```

```yaml
# After
- uses: voidzero-dev/setup-vp@<setup-vp-version>
  with:
    node-version: '24'
    cache: true

- run: vp run dev:setup
- run: vp check
- run: vp test
```

### 사설 레지스트리를 쓰는 오프라인 CI

공용 인터넷 없이 Verdaccio 같은 사설 npm 레지스트리에서 프로젝트 로컬 CLI를 설치할 수 있다. Node.js가 이미 설치되어 있으면 Node.js 다운로드 미러가 필요 없고, `vp env`도 필요하면 전역 CLI의 사설 미러 설치를 따른다.

```ini
# .npmrc
registry=https://npm.corp.example/
```

- 패키지를 직접 미러링하면 `pnpm list --lockfile-only --depth Infinity --json`으로 잠긴 의존성을 나열함. 개발 의존성을 포함하고, `pnpm-lock.yaml`의 `os`, `cpu`, `libc` 필드로 플랫폼별 선택적 네이티브 패키지를 고름
- `vite-plus` `1.6.x`, `1.7.x`에서는 `vp` 실행 전에 `VP_ENV_FORBIDDEN=1`을 설정해 고정된 패키지 매니저 다운로드를 막음. 이 설정은 Node.js와 패키지 매니저 관리를 끄며, 이 릴리스의 `vp install`은 관리형 패키지 매니저가 필요하므로 `pnpm install`을 직접 실행함
- `1.8.0`부터는 프로젝트 로컬 CLI만 쓰면 이 변수를 생략할 수 있고, `PATH`의 패키지 매니저를 씀

```powershell
$env:VP_ENV_FORBIDDEN = '1'
```

Windows에서는 `vite-plus`를 선언한 패키지에서, 프로젝트에 고정된 pnpm이 `PATH`에 있고 `pnpm-lock.yaml`이 커밋된 상태로 실행한다.

```powershell
pnpm install --frozen-lockfile
.\node_modules\.bin\vp.cmd check
.\node_modules\.bin\vp.cmd test
```

### 네트워크를 쓸 수 있는 명령

- `vp lint`, `vp fmt --check`, `vp check`, `vp test`는 설치된 도구를 씀. 테스트 환경, 커버리지 프로바이더, 브라우저 바이너리는 미리 설치해야 하며, 프로젝트 설정, 플러그인, 테스트가 자체 요청을 보낼 수 있음
- `vp run`은 로컬 캐시에서 태스크를 재생할 수 있음. 캐시 미스면 태스크 자체 명령이 실행되어 네트워크를 쓸 수 있고, 원격 캐시를 설정했다면 네트워크가 필요함
- `vp install`, `vp add`, `vp dlx`는 패키지를 가져올 수 있고 `vp migrate`는 의존성을 설치할 수 있음. `vp create`는 템플릿에 따라 다름. 예를 들어 `vite:application`은 레지스트리의 `create-vite@latest`를 쓰고 `vite:library`는 GitHub에서 템플릿을 내려받음

## Docker

> 원문: https://viteplus.dev/guide/docker

Vite+는 `vp` CLI가 미리 설치된 공식 Docker 이미지 `ghcr.io/voidzero-dev/vite-plus`를 게시한다. 빌드, CI, devcontainer용이며 프로덕션 런타임 이미지로 쓰는 용도는 아니다.

- `vp`가 프로젝트의 `.node-version`, `devEngines.runtime`, `engines.node`에서 Node.js 버전을 해석해 install/build 중 그 정확한 버전을 내려받으므로 Node 버전별 태그가 필요 없음
- 프로덕션에는 멀티 스테이지 빌드를 씀. Vite+ 이미지로 빌드한 뒤 해석된 Node.js 바이너리, 빌드 출력, 프로덕션 의존성만 더 작은 런타임 이미지로 복사함

### 이미지 태그

| 태그 | 의미 |
| --- | --- |
| `ghcr.io/voidzero-dev/vite-plus:latest` | 최신 릴리스 |
| `ghcr.io/voidzero-dev/vite-plus:<major>` | 최신 major |
| `ghcr.io/voidzero-dev/vite-plus:<major>.<minor>` | 최신 minor |
| `ghcr.io/voidzero-dev/vite-plus:<major>.<minor>.<patch>` | 정확한 버전 |

- 예시는 `:latest`를 쓰지만 재현 가능한 빌드가 필요하면 정확한 태그나 digest로 고정함
- `linux/amd64`, `linux/arm64`로 게시되고 기본적으로 root가 아닌 `vp` 사용자로 실행됨. 이 사용자는 비밀번호 없는 `sudo`가 있어 추가 apt 패키지나 `playwright install --with-deps`처럼 root가 필요한 빌드/CI 단계도 이미지 사용자를 바꾸지 않고 동작함

### 프로덕션: SSR / Node.js 서버 앱

SvelteKit, Nuxt, 커스텀 Vite SSR 서버처럼 프로덕션에서 Node.js를 실행하는 앱은 툴체인 이미지로 빌드하고, 해석된 Node.js와 빌드된 앱을 슬림 런타임 스테이지로 복사한다.

```dockerfile
# syntax=docker/dockerfile:1

# --- build stage: the official Vite+ toolchain image ---
FROM ghcr.io/voidzero-dev/vite-plus:latest AS build
WORKDIR /app

# Install dependencies first so this layer is cached across source changes.
COPY --chown=vp:vp package.json pnpm-lock.yaml pnpm-workspace.yaml .node-version* ./
RUN vp install --frozen-lockfile

# Build. vp reads .node-version and provisions that exact Node.js automatically.
COPY --chown=vp:vp . .
RUN vp build

# Export the exact resolved Node.js binary for the runtime stage.
RUN cp "$(vp env which node | head -1)" /tmp/node

# --- deps stage: production-only dependencies ---
FROM ghcr.io/voidzero-dev/vite-plus:latest AS deps
WORKDIR /app
COPY --chown=vp:vp package.json pnpm-lock.yaml pnpm-workspace.yaml .node-version* ./
RUN vp install --frozen-lockfile --prod

# --- runtime stage: small, glibc, no vp ---
FROM debian:bookworm-slim AS runtime
WORKDIR /app
ENV NODE_ENV=production

# Official Node.js Linux builds started loading libatomic.so.1 in 25.0.0,
# and Debian slim images do not include it. Harmless for Node.js 24 and older.
RUN apt-get update \
  && apt-get install -y --no-install-recommends libatomic1 \
  && rm -rf /var/lib/apt/lists/*

# The exact Node.js from .node-version (official, signature-verified build).
COPY --from=build /tmp/node /usr/local/bin/node
# Fail the build if this image cannot start Node.js (a missing shared library).
RUN node --version

COPY --from=build /app/dist ./dist
COPY --from=deps /app/node_modules ./node_modules
COPY --from=build /app/package.json ./

USER nobody
EXPOSE 3000
CMD ["node", "dist/server.js"]
```

- 배포 이미지에는 `.node-version`과 정확히 일치하는 Node.js, 앱, 프로덕션 의존성만 들어가 기본 `node:*` 이미지보다 훨씬 작음
- 프로덕션 의존성은 반드시 별도 `deps` 스테이지에서 새로 `--prod` 설치함. 같은 스테이지에서 전체 `vp install` 후 `vp install --prod`를 실행하면 이미 설치된 devDependencies가 지워지지 않아 `vite-plus` 툴체인이 런타임 이미지로 복사됨
- 서버 번들이 완전히 자체 포함(번들되지 않은 런타임 의존성이 없음)이면 `node_modules` 복사를 생략할 수 있음

셸 없고 CVE가 최소인 런타임을 원하면 distroless(`gcr.io/distroless/cc-debian13`)를 런타임 베이스로 쓴다. glibc 기반이라 복사한 Node.js 바이너리와 호환되지만 셸과 패키지 매니저가 없어 `apt-get` 단계를 실행할 수 없다. 런타임 스테이지의 `FROM`부터 `node --version` 검사까지를 다음으로 바꾸고 나머지는 유지한다.

```dockerfile
FROM gcr.io/distroless/cc-debian13 AS runtime
WORKDIR /app
ENV NODE_ENV=production

# distroless has no apt-get, so take libatomic.so.1 from the build stage.
# The wildcard matches the x86_64 or aarch64 library directory.
COPY --from=build /usr/lib/*-linux-gnu/libatomic.so.1 /usr/lib/

# The exact Node.js from .node-version (official, signature-verified build).
COPY --from=build /tmp/node /usr/local/bin/node
# Exec form, because the image has no shell.
RUN ["/usr/local/bin/node", "--version"]
```

- 툴체인 이미지에 `libatomic.so.1`이 있어 빌드 스테이지가 공급할 수 있고, `CMD`는 이미 셸 없는 이미지에 필요한 exec 형식임

### 프로덕션: 정적 SPA / SSG

정적 사이트는 런타임에 Node.js가 필요 없으므로 아무 정적 서버로 빌드 출력을 제공한다.

```dockerfile
FROM ghcr.io/voidzero-dev/vite-plus:latest AS build
WORKDIR /app
COPY --chown=vp:vp package.json pnpm-lock.yaml pnpm-workspace.yaml .node-version* ./
RUN vp install --frozen-lockfile
COPY --chown=vp:vp . .
RUN vp build

FROM nginx:alpine AS runtime
COPY --from=build /app/dist /usr/share/nginx/html
```

### CI

GitLab CI, Buildkite, CircleCI, Jenkins 같은 컨테이너 기반 CI에서 이미지를 바로 쓴다. GitHub Actions에서는 이미지보다 `setup-vp`를 권장한다.

```yaml
# .gitlab-ci.yml
build:
  image: ghcr.io/voidzero-dev/vite-plus:latest
  script:
    - vp install --frozen-lockfile
    - vp check
    - vp test
    - vp build
```

### 브라우저 모드 테스트 (Vitest / Playwright)

브라우저는 root가 아닌 `vp` 사용자로 실행하는 것이 맞다. root로 실행하면 Chromium 샌드박스가 꺼지기 때문이다. 브라우저와 시스템 라이브러리는 작업에서 설치하며, `playwright install --with-deps`는 `apt-get install`에 root가 필요하므로 `vp` 사용자의 비밀번호 없는 `sudo`를 쓴다.

```yaml
# .gitlab-ci.yml
test:
  image: ghcr.io/voidzero-dev/vite-plus:latest
  script:
    - vp install --frozen-lockfile
    - vp exec playwright install --with-deps chromium
    - vp test
```

- `vp exec`는 lockfile에 있는 프로젝트 자체 Playwright를 실행해 테스트가 기대하는 브라우저 리비전을 설치함. `vpx playwright install`은 최신 Playwright를 내려받아 다른 브라우저 리비전을 가져올 수 있으므로 피함
- 매번 설치하지 않고 파생 이미지에 굽고 싶으면 먼저 프로젝트 의존성을 설치해 lockfile과 맞춘 뒤 프로젝트의 Playwright로 설치함

```dockerfile
FROM ghcr.io/voidzero-dev/vite-plus:latest
WORKDIR /app
COPY --chown=vp:vp package.json pnpm-lock.yaml pnpm-workspace.yaml .node-version* ./
RUN vp install --frozen-lockfile
RUN vp exec playwright install --with-deps chromium
```

- CI에서 부하로 Chromium이 충돌하면 `--ipc=host`로 컨테이너 공유 메모리를 늘림

### Devcontainer와 일회성 사용

```jsonc
// .devcontainer/devcontainer.json
{
  "image": "ghcr.io/voidzero-dev/vite-plus:latest",
}
```

머신에 vp를 설치하지 않고 프로젝트에 대해 아무 `vp` 명령이나 실행할 수 있다.

```bash
docker run --rm -it -v "$PWD:/app" -w /app ghcr.io/voidzero-dev/vite-plus vp build
```

### 참고 사항

- Node.js 버전: 빌드 시 `.node-version`, `engines.node`, `devEngines.runtime`에서 준비되므로 Node.js 전용 이미지 태그가 없음. 의존성 `COPY`가 `.node-version*` glob을 써서 파일이 선택 사항이 됨
- root가 아닌 사용자: 소스는 `COPY --chown=vp:vp ...`로 복사함. 그렇지 않으면 `COPY`가 root 소유 파일을 써서 `vp install`이 갱신하지 못함(permission denied). 프로덕션 런타임 스테이지는 vp 없는 별도 베이스 이미지라 `sudo` 편의는 배포 이미지에 들어가지 않음
- 네이티브 애드온: C/C++ 빌드 툴체인(`build-essential`, `python3`)이 포함되어 `better-sqlite3` 같은 네이티브 의존성이 `vp install` 중 컴파일됨
- glibc: 공식 서명 검증 Node.js 빌드를 쓰려고 glibc 기반임
- libatomic: 공식 Node.js Linux 빌드는 25.0.0부터 `libatomic.so.1`을 로드함. 없는 베이스 이미지에서는 `node`가 `error while loading shared libraries: libatomic.so.1`로 종료됨. 툴체인 이미지는 포함하고 런타임 스테이지는 설치하며, Node.js 24 이하는 로드하지 않음. 필요 여부는 해당 단계를 빼 보면 `node --version` 검사가 알려 줌
- 커스텀 베이스 이미지: 자체 베이스 이미지에 `vp`를 추가하려면 `curl -fsSL https://vite.plus | bash`를 실행함(`VP_VERSION`으로 버전 고정). `libatomic`이 없으면 Debian, Ubuntu는 `libatomic1`, Fedora, RHEL은 `libatomic`도 설치함. 설치 프로그램은 없어도 완료되지만 Node.js 25 이상은 시작하지 못함

## 문제 해결 (Troubleshooting)

> 원문: https://viteplus.dev/guide/troubleshooting

Vite+가 기대와 다르게 동작할 때 확인할 항목이다. Vite+ 1.0이 출시되었고 계속 개선 중이다.

### 지원 도구 버전

자동 마이그레이션은 기존 Vite와 Vitest 의존성에 다음 최소 버전을 요구한다. 더 오래된 버전에 의존하면 Vite+를 도입하기 전에 먼저 올린다.

- Vite 7 이상
- Vitest 4 이상

로컬 Vite+ 패키지의 버전은 `vp toolchain`, 전역 Vite+ 릴리스의 버전은 `vp toolchain --global`로 확인한다.

### `vp check`가 타입 인식 린트 규칙이나 타입 체크를 실행하지 않음

- `vite.config.ts`에서 `lint.options.typeAware`와 `lint.options.typeCheck`가 켜져 있는지 확인함
- `tsconfig.json`이 아직 `compilerOptions.baseUrl`을 쓰는지 확인함
- Oxlint가 쓰는 `tsrs` 타입 체커는 `baseUrl`을 지원하지 않음. `vp migrate`와 `vp lint --init`은 타입 인식 린트를 켜기 전에 `vp dlx @andrewbranch/ts5to6 --fixBaseUrl <tsconfig path>` 수정을 시도하고, 실패하거나 거절하면 `typeAware`와 `typeCheck`를 건너뜀

### 중첩된 lint, format 설정이 적용되지 않음

`vp lint`, `vp fmt`, `vp check`를 실행할 때 하위 디렉터리의 설정은 개별 파일 설정을 재정의하지 않는다.

- `vp lint`와 `vp fmt`는 Oxlint와 Oxfmt가 작업 디렉터리에서 설정을 찾게 하므로, 패키지 설정의 `lint`나 `fmt` 블록은 그 패키지에서 실행할 때 적용됨(권장하지 않음)
- `vp check`는 워크스페이스 루트의 `lint`, `fmt` 블록이 있으면 그것을 고름
- `vp lint`나 `vp fmt`에 `-c <path>` 또는 `--config <path>`로 다른 설정을 명시할 수 있음
- lint와 format 설정은 루트 `vite.config.ts`에 두고, 파일이나 패키지별 설정은 `lint.overrides`, `fmt.overrides`를 씀. 설정 객체를 루트 설정에 import해 파일을 나눌 수도 있음
- 에디터의 린트와 포맷도 워크스페이스 루트 `vite.config.ts`를 쓰도록 설정함

개별 파일에 중첩 설정을 적용하는 기능은 보류 중이다. 암묵적 설정 탐색이 린트와 포맷의 예측 가능성에 주는 영향, AI 에이전트가 적용되는 설정을 이해하는 데 필요한 맥락, 여러 설정을 찾고 로드하는 성능 비용을 고려하고 있으며, 패키지별 맥락을 코드 가까이 두는 이점도 인정한다. 지금까지의 사용 사례가 그 의미론을 확정할 만큼 강하지 않아 기다리는 중이며, 루트 수준 오버라이드로 부족한 경우의 사용 사례를 GitHub Discussions에서 받고 있다.

### VS Code 확장이 `vite.config.ts`를 읽지 않음

VS Code에 여러 폴더가 열려 있으면 공유 Oxc 언어 서버가 예상과 다른 워크스페이스를 고를 수 있어 `vite.config.ts` 지원이 없는 것처럼 보일 수 있다. 확장이 의도한 워크스페이스를 쓰는지 확인한다.

### `vp dev`나 `vp build`가 내 스크립트를 실행하지 않음

패키지 매니저와 달리 내장 명령은 덮어쓸 수 없다. `package.json` 스크립트를 실행하려면 `vp run <script>`를 쓴다.

- `vp dev`는 항상 내장 Vite 개발 서버를 시작함
- `vp build`는 항상 내장 Vite 빌드를 실행함
- `vp test`는 항상 내장 Vitest 명령을 실행함
- `vp run dev`, `vp run build`, `vp run test`는 대응하는 `package.json` 스크립트를 실행함
- `vite.config.ts`에 정의한 커스텀 태스크를 실행해 `package.json` 스크립트에서 완전히 벗어날 수도 있음

### staged 검사와 커밋 훅

`vp staged`가 실패하거나 pre-commit 훅이 실행되지 않으면 다음을 확인한다.

- `vite.config.ts`에 `staged` 블록이 있는지 확인함
- 프로젝트 소유 pre-commit 훅(예: `.vite-hooks/pre-commit`)이 `vp staged`를 실행하는지 확인함
- `vp hooks status`로 선호, `core.hooksPath`, 디스패처 설치 여부를 확인함
- `vp hooks enable`(또는 `vp config`)로 훅 디스패처를 설치함
- 상태가 `Preference: disabled (local)`이면 `vp hooks enable`로 다시 켬
- `VP_GIT_HOOKS=0`으로 의도적으로 훅을 건너뛰었는지 확인함
- 프로젝트 정책 파일을 지우지 않고 이 클론에서만 훅을 멈추려면 `vp hooks disable`을 실행함

```ts
import { defineConfig } from 'vite-plus';

export default defineConfig({
  staged: {
    '*': 'vp check --fix',
  },
});
```

### 무거운 플러그인 때문에 설정 로딩이 느림

`vite.config.ts`가 최상위에서 플러그인을 import하면 `vp lint`, `vp fmt`, 에디터 통합, 오래 사는 백그라운드 프로세스를 포함한 모든 명령에서 플러그인이 평가된다. 설정 로딩이 느려지고 파일 읽기, 감시자 시작, 서비스 연결 같은 플러그인 설정 부수 효과가 생길 수 있다.

최상위 `plugins` 배열에 `lazyPlugins`를 쓰면 설정 파일에서 설정만 읽는 명령에서는 플러그인 설정을 건너뛴다. `vp dev`, `vp build`, `vp test`, `vp preview` 같은 명령은 여전히 플러그인을 로드한다.

```ts
import myPlugin from 'vite-plugin-foo';
import { defineConfig, lazyPlugins } from 'vite-plus';

export default defineConfig({
  plugins: lazyPlugins(() => [myPlugin()]),
});
```

- `vp pack`은 기본적으로 이 최상위 플러그인을 건너뛰지만 `pack.plugins`의 lazy 플러그인은 로드함. 두 집합을 모두 로드하려면 `vp pack --from-vite`를 씀
- import 자체를 미루려면 콜백 안에서 동적 `import()`를 씀

```ts
import { defineConfig, lazyPlugins } from 'vite-plus';

export default defineConfig({
  plugins: lazyPlugins(async () => {
    const { default: heavyPlugin } = await import('vite-plugin-heavy');
    return [heavyPlugin()];
  }),
});
```

- 콜백 안에서는 플러그인 패키지를 직접 import해야 함. `await import('./vite.plugins.ts')`처럼 로컬 모듈을 동적 import하면 Vite가 설정을 로드하기 전에 번들하면서 로컬 파일의 동적 import를 따라가므로, 콜백이 실행되지 않아도 그 모듈과 그 모듈이 import하는 패키지가 매 명령마다 처리됨

### 도움 요청

- Discord: 실시간 토론과 문제 해결
- GitHub(voidzero-dev/vite-plus): 이슈, 토론, 버그 보고
- 문제를 보고할 때는 `vp env current`, `vp --version`, `vp toolchain`의 전체 출력, 프로젝트가 쓰는 패키지 매니저, 정확한 재현 단계와 `vite.config.ts`, 최소 재현 저장소나 실행 가능한 샌드박스를 포함함
