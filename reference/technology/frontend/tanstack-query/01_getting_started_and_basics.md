# TanStack Query (React) 시작하기와 기본 개념

> 기준 버전: `@tanstack/react-query` 5.108.6 (TanStack/query 저장소 `docs/framework/react`, 2026-12-06 커밋 기준)

## 개요 (Overview)

> 원문: https://tanstack.com/query/latest/docs/framework/react/overview

TanStack Query(이전 이름 React Query)는 흔히 "웹 애플리케이션에 빠져 있던 데이터 페칭 라이브러리"라고 불린다. 좀 더 기술적으로 말하면, 웹 애플리케이션에서 서버 상태(server state)를 가져오고(fetching), 캐싱하고, 동기화하고, 갱신하는 일을 쉽게 만들어 주는 라이브러리다.

### 동기 (Motivation)

대부분의 웹 프레임워크는 데이터를 가져오거나 갱신하는 일에 대해 정해진 방식을 제공하지 않는다. 그래서 개발자는 데이터 페칭에 대한 강한 의견을 담은 메타 프레임워크를 만들거나, 컴포넌트 상태와 사이드 이펙트를 엮어 쓰거나, 범용 상태 관리 라이브러리에 비동기 데이터를 담아 앱 전체에 공급하는 방식을 직접 만들어 쓰게 된다.

전통적인 상태 관리 라이브러리는 클라이언트 상태에는 잘 맞지만 비동기 상태, 즉 서버 상태를 다루기에는 적합하지 않다. 서버 상태는 클라이언트 상태와 성격이 완전히 다르기 때문이다.

- 내가 통제하거나 소유하지 않을 수도 있는 원격 위치에 저장됨
- 가져오고 갱신하려면 비동기 API가 필요함
- 소유권이 공유되어 있어 다른 사람이 내가 모르는 사이에 바꿀 수 있음
- 주의하지 않으면 애플리케이션 안에서 "오래된(out of date)" 데이터가 될 수 있음

서버 상태의 성격을 이해하고 나면 더 많은 과제가 드러난다.

- 캐싱 (프로그래밍에서 가장 어려운 일 중 하나)
- 같은 데이터에 대한 여러 요청을 하나로 합치기(deduping)
- 오래된 데이터를 백그라운드에서 갱신하기
- 데이터가 언제 오래되었는지 판단하기
- 데이터 변경을 가능한 한 빠르게 반영하기
- 페이지네이션, 지연 로딩 같은 성능 최적화
- 서버 상태의 메모리 관리와 가비지 컬렉션
- 구조적 공유(structural sharing)를 이용한 쿼리 결과 메모이제이션

TanStack Query는 설정 없이(zero-config) 바로 잘 동작하면서도 애플리케이션이 커짐에 따라 원하는 대로 커스터마이즈할 수 있다. 기술적으로는 다음과 같은 효과를 기대할 수 있다.

- 복잡하고 오해하기 쉬운 코드를 대량으로 제거하고 몇 줄의 TanStack Query 로직으로 대체함
- 새 서버 상태 데이터 소스를 연결하는 수고 없이 기능을 추가할 수 있어 유지보수성이 좋아짐
- 앱이 더 빠르고 반응성 있게 느껴져 최종 사용자에게 직접 영향을 줌
- 대역폭을 절약하고 메모리 성능을 높이는 데 도움이 될 수 있음

### 기본 예제

TanStack Query GitHub 저장소의 통계를 가져오는 가장 단순한 형태의 예제다.

```tsx
import {
  QueryClient,
  QueryClientProvider,
  useQuery,
} from '@tanstack/react-query'

const queryClient = new QueryClient()

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <Example />
    </QueryClientProvider>
  )
}

function Example() {
  const { isPending, error, data } = useQuery({
    queryKey: ['repoData'],
    queryFn: async () => {
      const response = await fetch(
        'https://api.github.com/repos/TanStack/query',
      )
      if (!response.ok) throw new Error('Failed to fetch repo data')
      return response.json()
    },
  })

  if (isPending) return 'Loading...'

  if (error) return 'An error has occurred: ' + error.message

  return (
    <div>
      <h1>{data.name}</h1>
      <p>{data.description}</p>
      <strong>{data.subscribers_count}</strong>{' '}
      <strong>{data.stargazers_count}</strong>{' '}
      <strong>{data.forks_count}</strong>
    </div>
  )
}
```

- 공식 강의 [TanStack Query Course](https://query.gg), 단계별 가이드, API 레퍼런스, TkDodo의 글 "Why You Want React Query"를 다음 학습 자료로 권장함

## 설치 (Installation)

> 원문: https://tanstack.com/query/latest/docs/framework/react/installation

### NPM

```sh
npm i @tanstack/react-query
pnpm add @tanstack/react-query
yarn add @tanstack/react-query
bun add @tanstack/react-query
deno add @tanstack/react-query
```

- React v18 이상과 호환되며 ReactDOM, React Native 모두에서 동작함

### CDN

모듈 번들러나 패키지 매니저 없이 ESM.sh 같은 ESM 호환 CDN으로도 쓸 수 있다. HTML 파일 하단에 `<script type="module">` 태그를 추가한다.

```html
<script type="module">
  import { QueryClient } from 'https://esm.sh/@tanstack/react-query'
  import ReactDOM from 'https://esm.sh/react-dom@18.2.0'
  import React from 'https://esm.sh/react@18.2.0'
</script>
```

- JSX 없이 React를 쓰는 방법은 React 문서의 `createElement` 항목을 참고함

### 요구 사항

모던 브라우저에 최적화되어 있으며 다음 브라우저 설정과 호환된다.

```
Chrome >= 91
Firefox >= 90
Edge >= 91
Safari >= 15
iOS >= 15
Opera >= 77
```

- 환경에 따라 폴리필이 필요할 수 있음
- 더 오래된 브라우저를 지원하려면 `node_modules`의 라이브러리를 직접 트랜스파일해야 함

### 권장 사항

코드를 작성하면서 버그와 불일치를 잡아 주는 ESLint 플러그인 사용을 권장한다.

```sh
npm i -D @tanstack/eslint-plugin-query
```

## 빠른 시작 (Quick Start)

> 원문: https://tanstack.com/query/latest/docs/framework/react/quick-start

React Query의 세 가지 핵심 개념인 쿼리(Queries), 뮤테이션(Mutations), 쿼리 무효화(Query Invalidation)를 한 번에 보여 주는 코드다.

```tsx
import {
  useQuery,
  useMutation,
  useQueryClient,
  QueryClient,
  QueryClientProvider,
} from '@tanstack/react-query'
import { createRoot } from 'react-dom/client'
import { getTodos, postTodo } from '../my-api'

// 클라이언트 생성
const queryClient = new QueryClient()

function App() {
  return (
    // 앱에 클라이언트 제공
    <QueryClientProvider client={queryClient}>
      <Todos />
    </QueryClientProvider>
  )
}

function Todos() {
  // 클라이언트 접근
  const queryClient = useQueryClient()

  // 쿼리
  const query = useQuery({ queryKey: ['todos'], queryFn: getTodos })

  // 뮤테이션
  const mutation = useMutation({
    mutationFn: postTodo,
    onSuccess: () => {
      // 무효화 후 다시 가져옴
      queryClient.invalidateQueries({ queryKey: ['todos'] })
    },
  })

  return (
    <div>
      <ul>
        {query.data?.map((todo) => (
          <li key={todo.id}>{todo.title}</li>
        ))}
      </ul>

      <button
        onClick={() => {
          mutation.mutate({
            id: Date.now(),
            title: 'Do Laundry',
          })
        }}
      >
        Add Todo
      </button>
    </div>
  )
}

createRoot(document.getElementById('root')).render(<App />)
```

- `QueryClient`를 만들고 `QueryClientProvider`로 앱에 공급함
- 컴포넌트 안에서는 `useQueryClient()`로 같은 클라이언트에 접근함
- 뮤테이션 성공 시 `invalidateQueries`로 `['todos']` 쿼리를 무효화하면 해당 쿼리가 다시 페칭됨

## 개발자 도구 (Devtools)

> 원문: https://tanstack.com/query/latest/docs/framework/react/devtools

React Query의 내부 동작을 시각화해 주는 전용 개발자 도구가 있다. v5부터는 쿼리뿐 아니라 뮤테이션도 관찰할 수 있다.

- Chrome, Firefox, Edge용 서드파티 브라우저 확장이 있으며 프레임워크별 devtools 패키지와 같은 기능을 제공함
- React Native 사용자는 서드파티 macOS 앱 `rn-better-dev-tools`로 여러 기기의 쿼리를 실시간으로 모니터링할 수 있음

### 설치와 임포트

devtools는 별도 패키지다.

```sh
npm i @tanstack/react-query-devtools
```

```tsx
import { ReactQueryDevtools } from '@tanstack/react-query-devtools'
```

- Next 13+ App Dir에서는 dev dependency로 설치해야 동작함
- 기본적으로 `process.env.NODE_ENV === 'development'`일 때만 번들에 포함되므로 프로덕션 빌드에서 따로 제외할 필요가 없음

### 플로팅 모드 (Floating Mode)

devtools를 고정된 플로팅 요소로 마운트하고 화면 모서리에 열기/닫기 토글을 둔다. 토글 상태는 localStorage에 저장되어 새로고침 후에도 유지된다. React 앱에서 가능한 한 루트에 가깝게 배치할수록 잘 동작한다.

```tsx
import { ReactQueryDevtools } from '@tanstack/react-query-devtools'

function App() {
  return (
    <QueryClientProvider client={queryClient}>
      {/* 나머지 애플리케이션 */}
      <ReactQueryDevtools initialIsOpen={false} />
    </QueryClientProvider>
  )
}
```

| 옵션 | 타입 | 설명 |
| --- | --- | --- |
| `initialIsOpen` | `boolean` | `true`면 기본으로 열린 상태 |
| `buttonPosition` | `"top-left" \| "top-right" \| "bottom-left" \| "bottom-right" \| "relative"` | 기본 `bottom-right`. 패널을 여닫는 로고 버튼 위치. `relative`면 devtools를 렌더링한 위치에 놓임 |
| `position` | `"top" \| "bottom" \| "left" \| "right"` | 기본 `bottom`. 패널 위치 |
| `client` | `QueryClient` | 커스텀 QueryClient. 생략하면 가장 가까운 컨텍스트의 것을 사용 |
| `errorTypes` | `{ name: string; initializer: (query: Query) => TError }[]` | UI에서 쿼리에 발생시킬 수 있는 에러를 미리 정의. 토글하면 해당 쿼리로 `initializer`가 호출되며 Error를 반환해야 함 |
| `styleNonce` | `string` | 지원 중단(deprecated). devtools가 더 이상 `<style>` 요소를 추가하지 않으므로 아무 효과 없음 |
| `shadowDOMTarget` | `ShadowRoot` | 스타일을 추가할 shadow root. 기본은 devtools가 렌더링된 shadow root, 없으면 document |
| `trustedTypesPolicy` | `{ createHTML: (html: string) => unknown }` | HTML 템플릿 생성에 쓸 Trusted Types 정책. 페이지가 `require-trusted-types-for 'script'`를 강제할 때 전달. 입력을 그대로 반환하는 정책이면 충분함 |
| `hideDisabledQueries` | `boolean` | 기본 `false`. `true`면 비활성화된 쿼리를 패널에서 숨김 |
| `theme` | `"light" \| "dark" \| "system"` | 기본은 Settings 메뉴에서 고른 테마, 없으면 `system`. 지정하면 Settings 선택을 덮어씀 |

### 임베디드 모드 (Embedded Mode)

devtools를 애플리케이션 안의 고정 요소로 보여 주므로, 패널을 자체 개발 도구 안에 넣어 쓸 수 있다.

```tsx
import { ReactQueryDevtoolsPanel } from '@tanstack/react-query-devtools'

function App() {
  const [isOpen, setIsOpen] = React.useState(false)

  return (
    <QueryClientProvider client={queryClient}>
      {/* 나머지 애플리케이션 */}
      <button
        onClick={() => setIsOpen(!isOpen)}
      >{`${isOpen ? 'Close' : 'Open'} the devtools panel`}</button>
      {isOpen && <ReactQueryDevtoolsPanel onClose={() => setIsOpen(false)} />}
    </QueryClientProvider>
  )
}
```

- `style?: React.CSSProperties`: 패널 커스텀 스타일
  - 기본값 `{ height: '100%', display: 'flex', flexDirection: 'column' }`
  - 컨테이너 높이를 채우며, 컨테이너에 높이가 없으면 `500px`
- `onClose?: () => void`: 패널이 닫힐 때 호출되는 콜백
- `client`, `errorTypes`, `styleNonce`, `shadowDOMTarget`, `trustedTypesPolicy`, `hideDisabledQueries`, `theme`는 플로팅 모드와 같음

### 쿼리와 뮤테이션 필터링

쿼리/뮤테이션 목록 위의 Filter 입력은 기본으로 Key 범위를 쓴다. 입력 안의 범위 버튼으로 Key, Data, All을 전환할 수 있다.

- Key: 쿼리 해시, 또는 뮤테이션 키와 제출 시각과 매칭
- Data: 쿼리 데이터, 또는 뮤테이션 변수나 데이터와 매칭 (아래 Search data와 같은 방식)
- All: 둘 중 하나라도 매칭
- 선택한 범위는 다른 필터 설정처럼 새로고침 후에도 기억됨

### 쿼리/뮤테이션 데이터 검색

쿼리나 뮤테이션을 선택하고 Data Explorer의 Search data로 중첩된 프로퍼티 이름과 원시 값을 검색할 수 있다.

- 대소문자를 구분하지 않는 텍스트 매칭이며 특수 문자는 일반 텍스트로 취급함
- 매칭된 텍스트를 강조하고, 매칭된 편집 가능 값은 입력란을 강조함
- 매칭된 가지와 페이지네이션된 컬렉션의 첫 매칭 페이지를 자동으로 펼침. 다른 매칭 페이지는 강조만 하므로 직접 열 수 있음
- 한 번에 최대 1,000개 매칭까지 강조함
- Clear를 누르거나 Escape를 누르면 수동으로 펼쳐 둔 상태로 복원됨
- 다른 쿼리/뮤테이션을 선택하면 검색이 지워지지만, 필터 범위가 Data나 All이면 필터 텍스트로 검색이 시작됨

### 프로덕션에서 devtools 사용

devtools는 프로덕션 빌드에서 제외되지만, 프로덕션에서 지연 로딩하고 싶을 수도 있다.

```tsx
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { ReactQueryDevtools } from '@tanstack/react-query-devtools'
import * as React from 'react'
import { Example } from './Example'

const queryClient = new QueryClient()

const ReactQueryDevtoolsProduction = React.lazy(() =>
  import('@tanstack/react-query-devtools/build/modern/production.js').then(
    (d) => ({
      default: d.ReactQueryDevtools,
    }),
  ),
)

function App() {
  const [showDevtools, setShowDevtools] = React.useState(false)

  React.useEffect(() => {
    Object.assign(window, {
      toggleDevtools: () => setShowDevtools((old) => !old),
    })
  }, [])

  return (
    <QueryClientProvider client={queryClient}>
      <Example />
      <ReactQueryDevtools initialIsOpen />
      {showDevtools && (
        <React.Suspense fallback={null}>
          <ReactQueryDevtoolsProduction />
        </React.Suspense>
      )}
    </QueryClientProvider>
  )
}
```

- `window.toggleDevtools()`를 호출하면 devtools 번들을 내려받아 표시함
- 번들러가 package exports를 지원하면 `@tanstack/react-query-devtools/production` 경로로 임포트할 수 있음
  - TypeScript에서는 tsconfig에 `moduleResolution: 'nodenext'`가 필요하며 TypeScript v4.7 이상이 필요함

```tsx
const ReactQueryDevtoolsProduction = React.lazy(() =>
  import('@tanstack/react-query-devtools/production').then((d) => ({
    default: d.ReactQueryDevtools,
  })),
)
```

## 비교 (Comparison)

> 원문: https://tanstack.com/query/latest/docs/framework/react/comparison

React Query, SWR, Apollo Client, RTK Query, React Router를 기능별로 비교한 표다. 주요 차이만 정리한다.

| 항목 | React Query | SWR | Apollo Client | RTK Query | React Router |
| --- | --- | --- | --- | --- | --- |
| 플랫폼 요구 | React | React | React, GraphQL | Redux | React |
| 캐싱 전략 | 계층형 Key -> Value | 고유 Key -> Value | 정규화 스키마 | 고유 Key -> Value | 중첩 Route -> value |
| 캐시 키 전략 | JSON | JSON | GraphQL Query | JSON | Route Path |
| 캐시 변경 감지 | 키 깊은 비교(안정적 직렬화) | 키 깊은 비교(안정적 직렬화) | 키 깊은 비교(불안정 직렬화) | 키 참조 동등성(`===`) | Route 변경 |
| 데이터 변경 감지 | 깊은 비교 + 구조적 공유 | 깊은 비교(`stable-hash`) | 깊은 비교(불안정 직렬화) | 키 참조 동등성 | Loader 실행 |
| 데이터 메모이제이션 | 완전한 구조적 공유 | 동일성(`===`) | 정규화된 동일성 | 동일성(`===`) | 동일성(`===`) |
| API 정의 위치 | 컴포넌트, 외부 설정 | 컴포넌트 | GraphQL 스키마 | 외부 설정 | Route 트리 설정 |

React Query는 쿼리, 캐시 영속화, devtools, 폴링, 병렬/의존 쿼리, 페이지네이션, 양방향 무한 쿼리, 무한 쿼리 리페칭, 지연 데이터(lagged query data), 셀렉터, 초기 데이터, 스크롤 복원, 캐시 조작, 오래된 쿼리 무시, 렌더 배칭/최적화, 자동 가비지 컬렉션, 뮤테이션 훅, 오프라인 뮤테이션, 프리페칭 API, 쿼리 취소, 부분 쿼리 매칭, stale-while-revalidate, staleTime 설정, 사전 설정, 윈도우 포커스/네트워크 상태 리페칭, 캐시 dehydration/rehydration, 오프라인 캐싱, Suspense, 프레임워크 독립 코어를 기본 제공한다. 뮤테이션 후 자동 리페칭은 추가 코드가 필요하고, 정규화 캐싱은 지원하지 않는다.

표의 각주에 담긴 개념 설명은 다음과 같다.

- 지연 데이터(Lagged Query Data): 다음 쿼리를 불러오는 동안 기존 쿼리의 데이터를 계속 보여 주는 기능. 페이지네이션이나 무한 로딩 UI에서 매번 하드 로딩 상태를 보여 주지 않게 해 줌
- 렌더 최적화: 접근한 필드를 자동으로 추적해 그 필드가 바뀔 때만 리렌더링함. `notifyOnChangeProps: 'all'`로 끌 수 있고, `['data', 'error']`처럼 지정해 렌더 수를 더 줄일 수 있음. 여러 컴포넌트가 같은 쿼리를 쓸 때 업데이트를 배칭해 한 번만 리렌더링함
- 부분 쿼리 매칭: 결정적인 쿼리 키 직렬화 덕분에 개별 키를 몰라도 `todos`로 시작하는 모든 쿼리처럼 쿼리 그룹을 조작할 수 있고, 필터 함수로 조건을 걸 수도 있음
- 사전 설정(Pre-usage Query Configuration): 쿼리와 뮤테이션의 동작을 사용 전에 미리 설정해 두고 사용 시에는 `useQuery({ queryKey })`만 쓰는 기능. SWR은 전역 fetcher만 미리 설정 가능함
- 정규화 캐싱: React Query, SWR, RTK Query는 엔티티를 평평한 구조로 저장해 중복을 줄이는 자동 정규화 캐싱을 지원하지 않음
- SWR의 immutable 모드는 캐시 수명 동안 한 번만 페칭하지만 stale time이나 조건부 자동 재검증 개념은 없음
- React Router는 현재 매칭된 라우트 외의 데이터를 캐싱하지 않아 라우트를 벗어나면 데이터가 사라짐

## TypeScript

> 원문: https://tanstack.com/query/latest/docs/framework/react/typescript

React Query는 TypeScript로 작성되어 라이브러리와 프로젝트의 타입 안전성을 보장한다.

- DefinitelyTyped의 지원 기간 정책을 따라 최근 2년 안에 릴리스된 TypeScript를 지원함. 현재는 TypeScript 5.7 이상
- 타입 변경은 breaking change로 보지 않으며 보통 patch 버전으로 릴리스됨
- 따라서 react-query 패키지 버전을 특정 patch 릴리스로 고정하고, 업그레이드할 때 타입이 바뀔 수 있음을 전제하는 것을 강력히 권장함
- 타입과 무관한 공개 API는 semver를 엄격하게 따름

### 타입 추론

타입이 대부분 자연스럽게 흘러가므로 직접 타입을 적을 일이 거의 없다.

```tsx
const { data } = useQuery({
  //    ^? const data: number | undefined
  queryKey: ['test'],
  queryFn: () => Promise.resolve(5),
})
```

```tsx
const { data } = useQuery({
  //      ^? const data: string | undefined
  queryKey: ['test'],
  queryFn: () => Promise.resolve(5),
  select: (data) => data.toString(),
})
```

`queryFn`의 반환 타입이 잘 정의되어 있을 때 가장 잘 동작한다. 대부분의 데이터 페칭 라이브러리는 기본으로 `any`를 반환하므로 타입이 지정된 함수로 분리하는 것이 좋다.

```tsx
const fetchGroups = (): Promise<Group[]> =>
  axios.get('/groups').then((response) => response.data)

const { data } = useQuery({ queryKey: ['groups'], queryFn: fetchGroups })
//      ^? const data: Group[] | undefined
```

### 타입 좁히기 (Type Narrowing)

쿼리 결과는 `status` 필드와 그로부터 파생된 boolean 플래그로 구분되는 판별 유니언(discriminated union) 타입이다. 예를 들어 `success` 상태를 확인하면 `data`가 정의된 타입으로 좁혀진다.

```tsx
const { data, isSuccess } = useQuery({
  queryKey: ['test'],
  queryFn: () => Promise.resolve(5),
})

if (isSuccess) {
  data
  //  ^? const data: number
}
```

### error 필드 타이핑

error의 기본 타입은 대부분의 사용자가 기대하는 `Error`다.

```tsx
const { error } = useQuery({ queryKey: ['groups'], queryFn: fetchGroups })
//      ^? const error: Error
```

커스텀 에러나 `Error`가 아닌 값을 throw한다면 제네릭으로 에러 타입을 지정할 수 있다.

```tsx
const { error } = useQuery<Group[], string>(['groups'], fetchGroups)
//      ^? const error: string | null
```

- 이렇게 하면 `useQuery`의 다른 제네릭에 대한 타입 추론이 동작하지 않게 되는 단점이 있음
- `Error`가 아닌 값을 throw하는 것은 일반적으로 좋은 관행이 아님. `AxiosError` 같은 하위 클래스라면 타입 좁히기를 쓰는 편이 나음

```tsx
import axios from 'axios'

const { error } = useQuery({ queryKey: ['groups'], queryFn: fetchGroups })
//      ^? const error: Error | null

if (axios.isAxiosError(error)) {
  error
  // ^? const error: AxiosError
}
```

#### 전역 Error 타입 등록

v5에서는 `Register` 인터페이스를 보강(module augmentation)해 호출 지점마다 제네릭을 지정하지 않고 전역 에러 타입을 정할 수 있다. 추론은 그대로 동작하면서 error 필드만 지정한 타입이 된다. 호출 지점에서 명시적으로 타입을 좁히도록 강제하려면 `defaultError`를 `unknown`으로 둔다.

```tsx
import '@tanstack/react-query'

declare module '@tanstack/react-query' {
  interface Register {
    // 호출 지점에서 명시적으로 좁히도록 unknown 사용
    defaultError: unknown
  }
}

const { error } = useQuery({ queryKey: ['groups'], queryFn: fetchGroups })
//      ^? const error: unknown | null
```

### meta 타이핑

전역 에러 타입처럼 전역 `Meta` 타입도 등록할 수 있다. 쿼리와 뮤테이션의 선택적 `meta` 필드가 일관되고 타입 안전하게 유지된다. 등록하는 타입은 `meta`가 객체로 남도록 `Record<string, unknown>`을 확장해야 한다.

```ts
import '@tanstack/react-query'

interface MyMeta extends Record<string, unknown> {
  // meta 타입 정의
}

declare module '@tanstack/react-query' {
  interface Register {
    queryMeta: MyMeta
    mutationMeta: MyMeta
  }
}
```

### 쿼리 키와 뮤테이션 키 타이핑

전역 `QueryKey`, `MutationKey` 타입도 등록할 수 있다. 키에 애플리케이션 계층 구조에 맞는 구조를 부여하고 라이브러리 전반에서 타입이 적용된다. 등록하는 타입은 키가 배열로 남도록 `Array` 타입을 확장해야 한다.

```ts
import '@tanstack/react-query'

type QueryKey = ['dashboard' | 'marketing', ...ReadonlyArray<unknown>]

declare module '@tanstack/react-query' {
  interface Register {
    queryKey: QueryKey
    mutationKey: QueryKey
  }
}
```

### 쿼리 옵션 타이핑

`useQuery`에 옵션을 인라인으로 넣으면 타입이 자동 추론되지만, `useQuery`와 `queryClient.query` 등에서 공유하려고 옵션을 별도 함수로 빼면 추론을 잃는다. `queryOptions` 헬퍼를 쓰면 되찾을 수 있다.

```ts
import { queryOptions } from '@tanstack/react-query'

function groupOptions() {
  return queryOptions({
    queryKey: ['groups'],
    queryFn: fetchGroups,
    staleTime: 5 * 1000,
  })
}

useQuery(groupOptions())
queryClient.query(groupOptions())
```

`queryOptions`가 반환하는 `queryKey`는 연결된 `queryFn`의 타입 정보를 알고 있어서 `queryClient.getQueryData` 같은 함수도 타입을 인식한다.

```ts
const data = queryClient.getQueryData(groupOptions().queryKey)
//     ^? const data: Group[] | undefined
```

`queryOptions` 없이는 제네릭을 넘기지 않는 한 `data`의 타입이 `unknown`이 된다.

```ts
const data = queryClient.getQueryData<Group[]>(['groups'])
```

- `queryClient.getQueriesData`에는 `queryOptions`를 통한 추론이 동작하지 않음. 이질적인 `unknown` 데이터를 가진 튜플 배열을 반환하기 때문임
- 데이터 타입을 확신한다면 명시적으로 지정함

```ts
const entries = queryClient.getQueriesData<Group[]>(groupOptions().queryKey)
//     ^? const entries: Array<[QueryKey, Group[] | undefined]>
```

### 뮤테이션 옵션 타이핑

`queryOptions`처럼 `mutationOptions`로 뮤테이션 옵션을 별도 함수로 분리할 수 있다.

```ts
function groupMutationOptions() {
  return mutationOptions({
    mutationKey: ['addGroup'],
    mutationFn: addGroup,
  })
}

useMutation({
  ...groupMutationOptions(),
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['groups'] }),
})
useIsMutating(groupMutationOptions())
queryClient.isMutating(groupMutationOptions())
```

### `skipToken`으로 타입 안전하게 쿼리 비활성화

TypeScript를 쓴다면 `skipToken`으로 쿼리를 비활성화할 수 있다. 조건에 따라 쿼리를 끄면서도 타입 안전성을 유지하고 싶을 때 유용하다. 자세한 내용은 [Disabling Queries](./02_guides_and_concepts.md#쿼리-비활성화일시정지-disablingpausing-queries) 절에서 다룬다.

- 참고 글: TkDodo의 "React Query and TypeScript", "Type-safe React Query", "The Query Options API"

## GraphQL

> 원문: https://tanstack.com/query/latest/docs/framework/react/graphql

React Query의 페칭 메커니즘은 Promise 기반으로 독립적으로 만들어졌으므로 GraphQL을 포함한 어떤 비동기 데이터 페칭 클라이언트와도 함께 쓸 수 있다.

- React Query는 정규화 캐싱(normalized caching)을 지원하지 않음
- 대다수 사용자는 생각만큼 정규화 캐시가 필요하지 않거나 그 이점이 크지 않음. 정말 필요한지 먼저 확인할 것을 권함

### 타입 안전성과 코드 생성

`graphql-request^5`와 GraphQL Code Generator를 함께 쓰면 GraphQL 연산 전체가 타입화된다.

```tsx
import { useQuery } from '@tanstack/react-query'
import request from 'graphql-request'
import { graphql } from './gql/gql'

const allFilmsWithVariablesQueryDocument = graphql(/* GraphQL */ `
  query allFilmsWithVariablesQuery($first: Int!) {
    allFilms(first: $first) {
      edges {
        node {
          id
          title
        }
      }
    }
  }
`)

function App() {
  // `data`가 완전히 타입화됨
  const { data } = useQuery({
    queryKey: ['films'],
    queryFn: async () =>
      request(
        'https://swapi-graphql.netlify.app/.netlify/functions/index',
        allFilmsWithVariablesQueryDocument,
        // 변수도 타입 검사됨
        { first: 10 },
      ),
  })
  // ...
}
```

## React Native

> 원문: https://tanstack.com/query/latest/docs/framework/react/react-native

React Query는 React Native에서 별도 설정 없이 동작하도록 설계되었다.

### DevTools 지원

- Rozenite Plugin: React Native DevTools 사용자를 위한 서드파티 플러그인
- Native macOS App(`rn-better-dev-tools`): JS 기반 애플리케이션 디버깅용 서드파티 앱
- Flipper Plugin(`react-query-native-devtools`)
- Reactotron Plugin(`reactotron-react-query`)

### 온라인 상태 관리

웹 브라우저에서는 재연결 시 자동 리페칭을 이미 지원한다. React Native에서 같은 동작을 하려면 `onlineManager`를 설정한다.

```tsx
import NetInfo from '@react-native-community/netinfo'
import { onlineManager } from '@tanstack/react-query'

onlineManager.setEventListener((setOnline) => {
  return NetInfo.addEventListener((state) => {
    setOnline(!!state.isConnected)
  })
})
```

Expo를 쓴다면 `expo-network`로도 구현할 수 있다.

```tsx
import { onlineManager } from '@tanstack/react-query'
import * as Network from 'expo-network'

onlineManager.setEventListener((setOnline) => {
  let initialized = false

  const eventSubscription = Network.addNetworkStateListener((state) => {
    initialized = true
    setOnline(!!state.isConnected)
  })

  Network.getNetworkStateAsync()
    .then((state) => {
      if (!initialized) {
        setOnline(!!state.isConnected)
      }
    })
    .catch(() => {
      // 일부 플랫폼/SDK 버전에서는 getNetworkStateAsync가 reject될 수 있음
    })

  return eventSubscription.remove
})
```

### 앱 포커스 시 리페칭

React Native는 `window` 이벤트 대신 `AppState` 모듈로 포커스 정보를 제공한다. 앱 상태가 `"active"`로 바뀔 때 `focusManager`를 갱신한다.

```tsx
import { focusManager } from '@tanstack/react-query'
import { useEffect } from 'react'
import { AppState, Platform } from 'react-native'
import type { AppStateStatus } from 'react-native'

function onAppStateChange(status: AppStateStatus) {
  if (Platform.OS !== 'web') {
    focusManager.setFocused(status === 'active')
  }
}

useEffect(() => {
  const subscription = AppState.addEventListener('change', onAppStateChange)

  return () => subscription.remove()
}, [])
```

### 화면 포커스 시 새로고침

화면에 다시 포커스될 때 쿼리를 리페칭하고 싶다면 다음 커스텀 훅을 쓴다. 화면이 다시 포커스되면 활성 상태이면서 stale한 쿼리를 모두 리페칭한다.

```tsx
import { useFocusEffect } from '@react-navigation/native'
import { useQueryClient } from '@tanstack/react-query'
import React from 'react'

export function useRefreshOnFocus() {
  const queryClient = useQueryClient()
  const firstTimeRef = React.useRef(true)

  useFocusEffect(
    React.useCallback(() => {
      if (firstTimeRef.current) {
        firstTimeRef.current = false
        return
      }

      // stale한 활성 쿼리를 모두 리페칭
      queryClient.refetchQueries({
        queryKey: ['posts'],
        stale: true,
        type: 'active',
      })
    }, [queryClient]),
  )
}
```

- `useFocusEffect`는 화면 포커스뿐 아니라 마운트 시에도 콜백을 호출하므로 첫 포커스는 건너뜀

### 포커스 밖 화면의 쿼리 비활성화

화면이 포커스를 잃었을 때 특정 쿼리가 계속 "살아 있지" 않게 하려면 `useQuery`의 `subscribed` 옵션을 쓴다. React Navigation의 `useIsFocused`와 함께 쓰면 화면이 포커스 밖일 때 구독을 해제할 수 있다.

```tsx
import React from 'react'
import { useIsFocused } from '@react-navigation/native'
import { useQuery } from '@tanstack/react-query'
import { Text } from 'react-native'

function MyComponent() {
  const isFocused = useIsFocused()

  const { dataUpdatedAt } = useQuery({
    queryKey: ['key'],
    queryFn: () => fetch(...),
    subscribed: isFocused,
  })

  return <Text>DataUpdatedAt: {dataUpdatedAt}</Text>
}
```

- `subscribed`가 `false`면 쿼리가 업데이트 구독을 해제해 해당 화면에서 리렌더링이나 새 데이터 페칭을 일으키지 않음
- 다시 `true`가 되면 재구독해 최신 상태를 유지함

## 중요한 기본값 (Important Defaults)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/important-defaults

TanStack Query는 공격적이지만 합리적인(aggressive but sane) 기본값으로 설정되어 있다. 이 기본값을 모르면 처음 쓰는 사람이 당황하거나 학습과 디버깅이 어려워질 수 있으므로 염두에 두어야 한다.

### staleTime과 fresh/stale

- `useQuery`나 `useInfiniteQuery`로 만든 쿼리 인스턴스는 기본적으로 캐시된 데이터를 stale(오래된 것)로 간주함
  - 전역이나 쿼리별로 `staleTime` 옵션을 설정해 바꿀 수 있음. `staleTime`이 길수록 리페칭 빈도가 줄어듦
- `staleTime`이 설정된 쿼리는 그 시간이 지날 때까지 fresh 상태임
  - `2 * 60 * 1000`으로 설정하면 2분 동안 또는 수동으로 무효화될 때까지 리페칭 없이 캐시에서 읽음
  - `Infinity`로 설정하면 수동으로 무효화하기 전까지 리페칭하지 않음
  - `'static'`으로 설정하면 수동 무효화를 해도 리페칭하지 않음

`'static'`과 `Infinity`는 둘 다 staleness 기반 리페칭을 막지만 `'static'`이 더 엄격하다.

| 동작 | `staleTime: Infinity` | `staleTime: 'static'` |
| --- | --- | --- |
| staleness 기반 자동 리페칭 | 없음 | 없음 |
| `queryClient.invalidateQueries()` | 무효화됨 | 효과 없음 |
| `refetchOnMount` / `refetchOnWindowFocus` / `refetchOnReconnect`를 `"always"`로 설정 | 리페칭함 | 막힘 |
| 적합한 데이터 | 수동 무효화는 계속 필요한 데이터 | 부팅 시 가져온 feature flag, 로그인 시 로드한 사용자 권한, 정적 참조 테이블처럼 앱 실행 중 바뀔 수 없는 데이터 |

### 자동 백그라운드 리페칭

stale한 쿼리는 다음 시점에 백그라운드에서 자동으로 리페칭된다.

- 쿼리의 새 인스턴스가 마운트될 때
- 윈도우에 다시 포커스될 때
- 네트워크가 다시 연결될 때

과도한 리페칭을 피하는 권장 방법은 `staleTime` 설정이지만, `refetchOnMount`, `refetchOnWindowFocus`, `refetchOnReconnect` 옵션으로 리페칭 시점을 직접 조정할 수도 있다. `refetchInterval`을 설정하면 `staleTime`과 무관하게 주기적으로 리페칭한다(폴링).

### 비활성 쿼리와 가비지 컬렉션

- `useQuery`, `useInfiniteQuery`, 쿼리 옵저버의 활성 인스턴스가 더 이상 없는 쿼리 결과는 "inactive"로 표시되고, 다시 쓰일 경우를 위해 캐시에 남음
- inactive 쿼리는 기본적으로 5분 후 가비지 컬렉션됨
  - 기본 `gcTime`(`5 * 60 * 1000` 밀리초)을 바꿔 조정할 수 있음

### 재시도

- 실패한 쿼리는 에러를 UI에 표시하기 전에 지수 백오프(exponential backoff) 지연으로 조용히 3번 재시도함
  - `retry`와 `retryDelay` 옵션으로 바꿀 수 있음

### 구조적 공유

- 쿼리 결과는 기본적으로 구조적으로 공유되어 데이터가 실제로 바뀌었는지 감지하고, 바뀌지 않았다면 데이터 참조가 그대로 유지됨
  - `useMemo`, `useCallback`과 함께 값을 안정화하는 데 도움이 됨
  - 99.9%의 경우 끌 필요가 없으며 비용 없이 앱 성능을 높여 줌
- 구조적 공유는 JSON 호환 값에만 동작하며, 그 외 타입은 항상 변경된 것으로 간주함
  - 큰 응답 때문에 성능 문제가 있다면 `structuralSharing` 플래그로 끌 수 있음
  - JSON 호환이 아닌 값에서도 변경 감지를 하고 싶다면 `structuralSharing`에 이전/새 응답으로 값을 계산해 참조를 유지하는 커스텀 함수를 넘길 수 있음

- 참고 글: "Practical React Query", "React Query as a State Manager", "Thinking in React Query" (TkDodo)

## 쿼리 (Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/queries

### 쿼리 기초

쿼리는 고유한 키에 묶인 비동기 데이터 소스에 대한 선언적 의존성이다. GET과 POST를 포함한 어떤 Promise 기반 메서드로도 서버에서 데이터를 가져올 수 있다. 다만 서버의 데이터를 변경하는 메서드라면 뮤테이션을 쓰는 것을 권장한다.

컴포넌트나 커스텀 훅에서 쿼리를 구독하려면 최소한 다음 두 가지로 `useQuery`를 호출한다.

- 쿼리의 고유 키
- Promise를 반환하는 함수. 이 Promise는 데이터를 resolve하거나 에러를 throw함

```tsx
import { useQuery } from '@tanstack/react-query'

function App() {
  const info = useQuery({ queryKey: ['todos'], queryFn: fetchTodoList })
}
```

고유 키는 내부적으로 리페칭, 캐싱, 애플리케이션 전체의 쿼리 공유에 쓰인다. `useQuery`가 반환하는 결과 객체에는 템플릿 작성 등에 필요한 쿼리 정보가 모두 담겨 있다.

### 쿼리 상태

쿼리는 한 시점에 다음 상태 중 하나에만 있을 수 있다.

- `isPending` 또는 `status === 'pending'`: 아직 데이터가 없음
- `isError` 또는 `status === 'error'`: 쿼리에서 에러가 발생함
- `isSuccess` 또는 `status === 'success'`: 쿼리가 성공했고 데이터가 있음

주요 상태 외에 쿼리 상태에 따라 추가 정보가 있다.

- `error`: `isError` 상태일 때 `error` 프로퍼티로 에러에 접근 가능함
- `data`: `isSuccess` 상태일 때 `data` 프로퍼티로 데이터에 접근 가능함
- `isFetching`: 어떤 상태에서든 (백그라운드 리페칭 포함) 페칭 중이면 `true`

대부분의 쿼리는 `isPending`, `isError` 순으로 확인한 뒤 데이터가 있다고 가정하고 성공 상태를 렌더링하면 충분하다.

```tsx
function Todos() {
  const { isPending, isError, data, error } = useQuery({
    queryKey: ['todos'],
    queryFn: fetchTodoList,
  })

  if (isPending) {
    return <span>Loading...</span>
  }

  if (isError) {
    return <span>Error: {error.message}</span>
  }

  // 이 시점에서는 `isSuccess === true`라고 가정할 수 있음
  return (
    <ul>
      {data.map((todo) => (
        <li key={todo.id}>{todo.title}</li>
      ))}
    </ul>
  )
}
```

boolean 대신 `status`를 써도 된다.

```tsx
function Todos() {
  const { status, data, error } = useQuery({
    queryKey: ['todos'],
    queryFn: fetchTodoList,
  })

  if (status === 'pending') {
    return <span>Loading...</span>
  }

  if (status === 'error') {
    return <span>Error: {error.message}</span>
  }

  // status === 'success'이지만 else 로직으로도 충분함
  return (
    <ul>
      {data.map((todo) => (
        <li key={todo.id}>{todo.title}</li>
      ))}
    </ul>
  )
}
```

- `pending`과 `error`를 먼저 확인했다면 TypeScript가 `data` 타입을 올바르게 좁혀 줌

### FetchStatus

`status` 외에 `fetchStatus` 프로퍼티도 있다.

- `fetchStatus === 'fetching'`: 현재 페칭 중
- `fetchStatus === 'paused'`: 페칭하려 했지만 일시 정지됨 (Network Mode 참고)
- `fetchStatus === 'idle'`: 현재 아무것도 하지 않음

### 왜 상태가 두 가지인가

백그라운드 리페칭과 stale-while-revalidate 로직 때문에 `status`와 `fetchStatus`의 모든 조합이 가능하다.

- `success` 상태의 쿼리는 보통 `idle`이지만 백그라운드 리페칭 중이면 `fetching`일 수 있음
- 데이터 없이 마운트된 쿼리는 보통 `pending`이면서 `fetching`이지만, 네트워크 연결이 없으면 `paused`일 수 있음

즉 쿼리가 `pending` 상태여도 실제로 데이터를 가져오고 있지 않을 수 있다. 경험적으로 다음과 같이 구분한다.

- `status`는 `data`에 대한 정보: 데이터가 있는가 없는가
- `fetchStatus`는 `queryFn`에 대한 정보: 실행 중인가 아닌가

## 쿼리 키 (Query Keys)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-keys

TanStack Query는 쿼리 키를 기준으로 쿼리 캐싱을 관리한다. 쿼리 키는 최상위가 배열이어야 하며, 문자열 하나만 든 배열부터 여러 문자열과 중첩 객체를 담은 배열까지 가능하다. `JSON.stringify`로 직렬화할 수 있고 쿼리 데이터에 대해 고유하기만 하면 된다.

### 단순한 쿼리 키

상수 값만 담은 배열이 가장 단순한 형태다. 다음 경우에 유용하다.

- 일반적인 목록/인덱스 리소스
- 계층이 없는 리소스

```tsx
// todo 목록
useQuery({ queryKey: ['todos'], ... })

// 그 밖의 무엇이든
useQuery({ queryKey: ['something', 'special'], ... })
```

### 변수를 포함한 배열 키

데이터를 고유하게 설명하는 데 더 많은 정보가 필요하면 문자열 뒤에 직렬화 가능한 값을 원하는 만큼 붙인다.

- 계층형 또는 중첩 리소스: 항목을 식별하는 ID, 인덱스 등 원시 값을 넘기는 경우가 많음
- 추가 파라미터가 있는 쿼리: 추가 옵션 객체를 넘기는 경우가 많음

```tsx
// 개별 todo
useQuery({ queryKey: ['todo', 5], ... })

// "preview" 형식의 개별 todo
useQuery({ queryKey: ['todo', 5, { preview: true }], ...})

// "done" 상태인 todo 목록
useQuery({ queryKey: ['todos', { type: 'done' }], ... })
```

### 쿼리 키는 결정적으로 해시됨

객체 안의 키 순서와 상관없이 다음 쿼리들은 모두 같은 것으로 간주된다.

```tsx
useQuery({ queryKey: ['todos', { status, page }], ... })
useQuery({ queryKey: ['todos', { page, status }], ...})
useQuery({ queryKey: ['todos', { page, status, other: undefined }], ... })
```

반면 배열 항목의 순서는 중요하므로 다음 쿼리 키들은 서로 다르다.

```tsx
useQuery({ queryKey: ['todos', status, page], ... })
useQuery({ queryKey: ['todos', page, status], ...})
useQuery({ queryKey: ['todos', undefined, page, status], ...})
```

### 쿼리 함수가 변수에 의존하면 쿼리 키에 포함함

쿼리 키는 가져오는 데이터를 고유하게 설명하므로, 쿼리 함수에서 쓰는 값 중 바뀌는 변수는 모두 키에 포함해야 한다.

```tsx
function Todos({ todoId }) {
  const result = useQuery({
    queryKey: ['todos', todoId],
    queryFn: () => fetchTodoById(todoId),
  })
}
```

- 쿼리 키는 쿼리 함수의 의존성 역할을 함
- 의존 변수를 키에 넣으면 쿼리가 독립적으로 캐싱되고, 변수가 바뀔 때마다 (`staleTime` 설정에 따라) 자동으로 리페칭됨
- ESLint 플러그인의 `exhaustive-deps` 규칙이 이를 검사함
- 큰 애플리케이션에서 키를 조직하는 방법은 "Effective React Query Keys" 글과 Query Key Factory 패키지를 참고함

## 쿼리 함수 (Query Functions)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-functions

쿼리 함수는 Promise를 반환하는 함수라면 무엇이든 될 수 있다. 반환된 Promise는 데이터를 resolve하거나 에러를 throw해야 한다.

- 성공 시 resolve하는 값은 `undefined`만 아니면 무엇이든 가능함
- `undefined`로 resolve한 쿼리는 실패로 처리됨
- "아무것도 없음"을 성공 결과로 캐시에 저장하려면 `null`을 resolve함

```tsx
useQuery({ queryKey: ['todos'], queryFn: fetchAllTodos })
useQuery({ queryKey: ['todos', todoId], queryFn: () => fetchTodoById(todoId) })
useQuery({
  queryKey: ['todos', todoId],
  queryFn: async () => {
    const data = await fetchTodoById(todoId)
    return data
  },
})
useQuery({
  queryKey: ['todos', todoId],
  queryFn: ({ queryKey }) => fetchTodoById(queryKey[1]),
})
```

### 에러 처리와 throw

쿼리가 실패했다고 판단하려면 쿼리 함수가 throw하거나 reject된 Promise를 반환해야 한다. 쿼리 함수에서 throw된 에러는 쿼리의 `error` 상태에 저장된다.

```tsx
const { error } = useQuery({
  queryKey: ['todos', todoId],
  queryFn: async () => {
    if (somethingGoesWrong) {
      throw new Error('Oh no!')
    }
    if (somethingElseGoesWrong) {
      return Promise.reject(new Error('Oh no!'))
    }

    return data
  },
})
```

### 기본적으로 throw하지 않는 `fetch` 등과 함께 쓰기

`axios`나 `graphql-request`는 실패한 HTTP 호출에 대해 자동으로 throw하지만 `fetch`는 기본적으로 throw하지 않는다. 이런 경우 직접 throw해야 한다.

```tsx
useQuery({
  queryKey: ['todos', todoId],
  queryFn: async () => {
    const response = await fetch('/todos/' + todoId)
    if (!response.ok) {
      throw new Error('Network response was not ok')
    }
    return response.json()
  },
})
```

### 쿼리 함수 변수

쿼리 키는 데이터를 식별할 뿐 아니라 `QueryFunctionContext`의 일부로 쿼리 함수에 전달된다. 덕분에 필요하면 쿼리 함수를 밖으로 분리할 수 있다.

```tsx
function Todos({ status, page }) {
  const result = useQuery({
    queryKey: ['todos', { status, page }],
    queryFn: fetchTodoList,
  })
}

// 쿼리 함수에서 key, status, page 변수에 접근
function fetchTodoList({ queryKey }) {
  const [_key, { status, page }] = queryKey
  return new Promise()
}
```

### QueryFunctionContext

각 쿼리 함수에 전달되는 객체로 다음으로 구성된다.

| 필드 | 타입 | 설명 |
| --- | --- | --- |
| `queryKey` | `QueryKey` | 쿼리 키 |
| `client` | `QueryClient` | 쿼리를 실행하는 QueryClient |
| `signal` | `AbortSignal` (선택) | TanStack Query가 제공하는 AbortSignal. 쿼리 취소에 사용 |
| `meta` | `Record<string, unknown> \| undefined` | 쿼리에 대한 추가 정보를 담을 수 있는 선택 필드 |

무한 쿼리는 다음이 추가로 전달된다.

- `pageParam: TPageParam`: 현재 페이지를 가져오는 데 쓰이는 페이지 파라미터
- `direction: 'forward' | 'backward'`: 지원 중단(deprecated). 현재 페이지 페칭 방향
  - 방향이 필요하면 `getNextPageParam`, `getPreviousPageParam`에서 `pageParam`에 방향을 담아 반환할 것을 권장함

## 쿼리 옵션 (Query Options)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-options

`queryKey`와 `queryFn`을 여러 곳에서 공유하면서도 둘을 한곳에 모아 두는 가장 좋은 방법은 `queryOptions` 헬퍼다. 런타임에는 넘긴 값을 그대로 반환할 뿐이지만 TypeScript와 함께 쓸 때 장점이 크다. 쿼리에 가능한 모든 옵션을 한곳에서 정의하고, 모든 옵션에 대해 타입 추론과 타입 안전성을 얻는다.

```ts
import { queryOptions } from '@tanstack/react-query'

function groupOptions(id: number) {
  return queryOptions({
    queryKey: ['groups', id],
    queryFn: () => fetchGroups(id),
    staleTime: 5 * 1000,
  })
}

// 사용
useQuery(groupOptions(1))
useSuspenseQuery(groupOptions(5))
useQueries({
  queries: [groupOptions(1), groupOptions(2)],
})
queryClient.query(groupOptions(23))
queryClient.setQueryData(groupOptions(42).queryKey, newGroups)
```

- 무한 쿼리용으로는 별도의 `infiniteQueryOptions` 헬퍼가 있음
- 컴포넌트 수준에서 일부 옵션을 덮어쓸 수 있음. 컴포넌트별 `select` 함수를 두는 패턴이 흔하고 유용함

```ts
// 타입 추론이 유지되므로 query.data는 queryFn이 아니라 select의 반환 타입이 됨
const query = useQuery({
  ...groupOptions(1),
  select: (data) => data.groupName,
})
```

## TanStack Query가 Redux, MobX 같은 전역 상태 관리자를 대체하는가

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/does-this-replace-client-state

먼저 짚어 둘 점이 있다.

- TanStack Query는 서버와 클라이언트 사이의 비동기 작업을 관리하는 서버 상태 라이브러리임
- Redux, MobX, Zustand 등은 클라이언트 상태 라이브러리로, 비동기 데이터를 저장할 수는 있지만 TanStack Query 같은 도구에 비하면 비효율적임

짧게 답하면, TanStack Query는 클라이언트 상태에서 캐시 데이터를 관리하던 보일러플레이트와 연결 코드를 몇 줄의 코드로 대체한다. 대부분의 애플리케이션에서 비동기 코드를 TanStack Query로 옮기고 나면 남는 전역 클라이언트 상태는 아주 작다.

- 시각 디자인 도구나 음악 제작 앱처럼 동기적인 클라이언트 전용 상태가 매우 많은 경우에는 여전히 클라이언트 상태 관리자가 필요할 수 있음
- TanStack Query는 로컬/클라이언트 상태 관리를 대체하지 않으며, 대부분의 클라이언트 상태 관리자와 문제없이 함께 쓸 수 있음

### 예시

전역 상태 라이브러리가 다음 상태를 관리한다고 하자.

```tsx
const globalState = {
  projects,
  teams,
  tasks,
  users,
  themeMode,
  sidebarStatus,
}
```

`projects`, `teams`, `tasks`, `users` 네 가지는 서버 상태를 캐싱하고 있다. 이를 TanStack Query로 옮기면 남는 전역 상태는 다음과 같다.

```tsx
const globalState = {
  themeMode,
  sidebarStatus,
}
```

`useQuery`와 `useMutation` 몇 번 호출로 서버 상태 관리에 쓰던 다음 보일러플레이트도 사라진다.

- Connectors
- Action Creators
- Middlewares
- Reducers
- Loading/Error/Result 상태
- Contexts

이렇게 줄어든 작은 전역 상태를 위해 클라이언트 상태 관리자를 계속 쓸지는 선택의 문제다. TanStack Query의 역할은 비동기 연결 코드와 보일러플레이트를 제거하는 것으로 분명하다.
