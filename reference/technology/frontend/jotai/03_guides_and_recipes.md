# Jotai 가이드와 레시피

## v3로 마이그레이션 (Migrating to v3)

> 원문: https://jotai.org/docs/guides/migrating-to-v3

Jotai v3는 패키지 현대화에 초점을 둔 메이저 버전이다. 핵심 React 훅인 `useAtom`, `useAtomValue`, `useSetAtom`은 대부분의 사용 사례에서 시그니처와 동작이 그대로다. v2에서 deprecation 경고 없이 돌아가던 앱이라면 v3에서도 그대로 돌아갈 가능성이 높다. 미묘하게 달라진 점은 `useAtomValue`의 마운트 타이밍 하나로, 구독 시점에 값을 확인하고 바뀐 경우에만 리렌더링한다(01 파일 참고). 로드맵은 GitHub discussion #2889에 있다.

### 요구사항 변경

| 항목 | v2 | v3 |
| --- | --- | --- |
| React | 17 이상 | 18 이상 |
| TypeScript | 3.8 이상 | 5.5 이상 |
| Node.js | 12.20 이상 | `>=22.12.0` |

### 패키징 변경

#### ESM 전용

CJS, UMD, SystemJS 빌드를 더 이상 제공하지 않는다. 최신 번들러는 ESM 빌드를 그대로 처리하고, 지원 대상 Node.js 버전은 CJS 코드에서 `require()`로도 ESM을 불러올 수 있다. 패키지 `exports`는 아래 공개 엔트리 포인트만 노출하므로 패키지 내부 파일을 직접 import하는 코드는 깨진다.

- `jotai`
- `jotai/utils`
- `jotai/vanilla`
- `jotai/vanilla/utils`
- `jotai/vanilla/internals`
- `jotai/react`
- `jotai/react/utils`

#### process.env.NODE_ENV 직접 사용

배포 파일이 `process.env.NODE_ENV`를 직접 읽어 프로덕션에서 개발 전용 검사를 제거한다. 번들러는 기본으로 처리하지만, import map처럼 번들러 없이 브라우저에서 불러오면 직접 정의해야 한다.

```js
globalThis.process ??= { env: { NODE_ENV: 'production' } }
```

#### ES2020 문법

배포 파일은 ES2020 target으로 컴파일된다. 더 오래된 브라우저를 지원하려면 빌드에서 패키지를 트랜스파일해야 한다.

### 제거된 기능

#### atomFamily

`jotai/utils`에서 `jotai-family` 패키지로 옮겨졌다. API는 같다.

```js
// v2
import { atomFamily } from 'jotai/utils'

// v3 (npm install jotai-family)
import { atomFamily } from 'jotai-family'
```

#### loadable

`jotai/utils`에서 제거되었고 `unwrap`으로 대체한다. 이전 동작은 사용자 코드로 구현할 수 있다.

```js
import { atom } from 'jotai'
import { unwrap } from 'jotai/utils'

function loadable(anAtom) {
  const LOADING = { state: 'loading' }
  const unwrappedAtom = unwrap(anAtom, () => LOADING)
  return atom((get) => {
    try {
      const data = get(unwrappedAtom)
      if (data === LOADING) {
        return LOADING
      }
      return { state: 'hasData', data }
    } catch (error) {
      return { state: 'hasError', error }
    }
  })
}
```

- `unwrap`의 fallback으로 `LOADING` 센티널을 반환하게 하고, `unwrap`이 던지는 에러를 `try/catch`로 잡아 `hasError`로 변환함

#### useReducerAtom

`jotai/utils`와 `jotai/react/utils`에서 제거되었다. 이 문서 뒤쪽의 `useReducerAtom` 레시피로 프로젝트에 직접 정의하거나, atom 수준에서 reducer를 적용하려면 `atomWithReducer`를 쓴다.

#### freezeAtomCreator

`jotai/utils`와 `jotai/vanilla/utils`에서 제거되었다. atom을 만들 때 `freezeAtom`을 쓰고, 팩토리가 필요하면 디버깅 가이드의 구현을 프로젝트에 둔다.

```js
import { atom } from 'jotai'
import { freezeAtom } from 'jotai/utils'

const objAtom = freezeAtom(atom({ count: 0 }))
```

#### jotai/babel

`jotai/babel`의 플러그인들은 `jotai-babel` 패키지로 옮겨졌다.

```js
// v2 babel 설정
plugins: ['jotai/babel/plugin-react-refresh']

// v3 (npm install jotai-babel)
plugins: ['jotai-babel/plugin-react-refresh']
```

#### setSelf

atom `read` 함수 옵션의 `setSelf`가 제거되었다. 직접적인 대체재는 없고, 용도에 따라 `onMount`나 `jotai-effect`로 처리한다.

```js
// v2
const anAtom = atom(async (get, { setSelf }) => {
  // ...
})
```

#### delay

`useAtom`과 `useAtomValue`의 `delay` 옵션이 제거되었다.

```js
// v2
const value = useAtomValue(anAtom, { delay: 100 })
```

v3에서는 커스텀 훅을 만든다.

```js
import { useEffect, useState } from 'react'
import { useStore } from 'jotai'

function useAtomValueWithDelay(anAtom, { delay }) {
  const store = useStore()
  const [value, setValue] = useState(() => store.get(anAtom))
  useEffect(() => {
    const unsub = store.sub(anAtom, () => {
      setTimeout(() => setValue(store.get(anAtom)), delay)
    })
    return unsub
  }, [store, anAtom, delay])
  return value
}
```

### 고급 사용자를 위한 새 훅

React 19의 `React.use()`는 렌더 중 Promise를 읽어 컴포넌트를 suspend시킨다. `useAtomValue`는 이것이 있으면 쓰고 React 18에서는 이전 동작으로 폴백한다. 이 로직을 분리하면서 저수준 훅 두 개가 생겼다.

- `useAtomValueRaw`: `useAtomValue`와 같지만 절대 suspend하지 않음. 비동기 atom 값을 `use()`로 소비하지 않고 그대로 반환함
- `useAtomValueRawSync`: 같은 아이디어를 `useSyncExternalStore`로 구현함. 동시성 렌더링을 포기하는 대신 tearing이 없음

마이그레이션에 두 훅이 필요하지는 않으며 기본 선택은 계속 `useAtomValue`다.

### Jotai 스킬로 마이그레이션 지원받기

코딩 에이전트에 Jotai 스킬을 설치하면 프로젝트를 검토하고 이 가이드의 변경을 적용하는 데 도움을 받을 수 있다.

```bash
npx skills add jotaijs/jotai-skills --skill jotai
```

```text
Use the Jotai skill to help migrate this project from Jotai v2 to v3.
```

- 생성된 변경을 검토하고 특히 비동기 로딩과 에러 처리 동작을 확인해야 함. 요구사항과 API 변경은 이 가이드가 기준임

## v2로 마이그레이션 (Migrating to v2)

> 원문: https://jotai.org/docs/guides/migrating-to-v2-api

RFC는 GitHub discussion #1514다. Jotai v1은 2022년 6월에 나왔고 여러 피드백이 있었다. React도 Promise를 일급으로 지원하려 하면서 v2는 새 API를 갖게 되었고, 새 기능과 함께 몇 가지 호환성이 깨지는 변경이 있다.

### 새 기능

- Vanilla 라이브러리: React에 의존하지 않는 함수와 React 함수를 분리해 `jotai/vanilla` 같은 별도 엔트리 포인트로 제공함
- Store API: 스토어 인터페이스를 노출해 atom 값을 직접 조작할 수 있음. 직접 만든 React Context로 스토어를 전달할 수도 있음

```js
import { createStore } from 'jotai' // 또는 'jotai/vanilla'

const store = createStore()
store.set(fooAtom, 'foo')

console.log(store.get(fooAtom)) // "foo"

const unsub = store.sub(fooAtom, () => {
  console.log('fooAtom value in store is changed')
})
// unsub()으로 구독 해제
```

- 더 유연한 write 함수: 여러 인자를 받고 값을 반환할 수 있음

```js
atom(
  (get) => get(...),
  (get, set, arg1, arg2, ...) => {
    ...
    return someValue
  }
)
```

### 깨지는 변경

- 비동기 atom이 더 이상 특별하지 않음: 비동기 atom은 Promise 값을 가진 평범한 atom임. atom getter 함수는 Promise를 resolve하지 않음. 반면 `useAtom` 훅은 계속 Promise를 resolve함
- `splitAtom` 같은 일부 유틸은 동기 atom을 기대하므로 비동기 atom과 동작하지 않음
- `WritableAtom` 타입 변경(TypeScript 전용)

```ts
// 이전
WritableAtom<Value, Arg, Result extends void | Promise<void>>

// 이후
WritableAtom<Value, Args extends unknown[], Result>
```

- 일반적으로 `WritableAtom` 타입을 직접 쓰는 것은 피해야 함
- 제거된 기능
  - Provider의 `initialValues` prop: `store`가 더 유연하므로 제거
  - Provider의 `scope` prop: 직접 컨텍스트를 만들 수 있으므로 제거
  - `abortableAtom` 유틸: 기본 기능에 포함되어 제거
  - `waitForAll` 유틸: `Promise.all`이 그대로 동작하므로 제거

### 마이그레이션 방법

#### 비동기 atom

비동기 atom read 함수의 `get`은 Promise를 resolve하지 않으므로 `await`나 `.then()`을 붙인다. TypeScript를 쓰면 타입이 고칠 곳을 알려 준다.

```js
// 이전
const asyncAtom = atom(async () => 'hello')
const derivedAtom = atom((get) => get(asyncAtom).toUppercase())

// 이후
const asyncAtom = atom(async () => 'hello')
const derivedAtom = atom(async (get) => (await get(asyncAtom)).toUppercase())
// 또는
const derivedAtom = atom((get) => get(asyncAtom).then((x) => x.toUppercase()))
```

#### Provider의 initialValues

```tsx
// 이전
const countAtom = atom(0)
// 컴포넌트에서
<Provider initialValues={[[countAtom, 1]]}>
  ...

// 이후
const countAtom = atom(0)
const HydrateAtoms = ({ initialValues, children }) => {
  useHydrateAtoms(initialValues)
  return children
}
// 컴포넌트에서
<Provider>
  <HydrateAtoms initialValues={[[countAtom, 1]]}>
    ...
```

#### Provider의 scope

```tsx
// 이전
const myScope = Symbol()
// 부모
<Provider scope={myScope}>...</Provider>
// 자식
useAtom(..., myScope)

// 이후
const MyContext = createContext()
const store = createStore()
// 부모
<MyContext.Provider value={store}>...</MyContext.Provider>
// 자식
const store = useContext(MyContext)
useAtom(..., { store })
```

#### abortableAtom과 waitForAll

```js
// 이전
const asyncAtom = abortableAtom(async (get, { signal }) => {
 ...
})
const allAtom = waitForAll([fooAtom, barAtom])

// 이후
const asyncAtom = atom(async (get, { signal }) => {
  ...
})
const allAtom = atom((get) => Promise.all([get(fooAtom), get(barAtom)]))
```

- 렌더 함수 안에서 atom을 만들면 무한 루프가 생길 수 있음에 주의

#### 비동기 atom과 splitAtom(등 일부 유틸)

`splitAtom`은 동기 atom만 받으므로 비동기 atom은 먼저 unwrap해서 넘긴다. `jotai-tanstack-query`의 `atomsWithQuery` 같은 일부 유틸도 마찬가지다.

```js
// 이전
const splittedAtom = splitAtom(asyncArrayAtom)

// 이후
const splittedAtom = splitAtom(unwrap(asyncArrayAtom, () => []))
```

- 원문 작성 당시 `unwrap`은 불안정·미문서화 상태라 `loadable`을 대안으로 소개했지만, 현재 `unwrap`은 정식 API이고 `loadable`은 v3에서 제거됨
- `<Suspense>`가 필요하면 atoms-in-atom 패턴이 도움이 됨

### 그 밖의 변경

- `atomWithStorage`의 `delayInit`이 기본 동작이 되어 제거됨. 첫 렌더에는 항상 `initialValue`를, 이후 렌더에는 저장값을 렌더링함(v1과 다름)
- `useHydrateAtoms`는 쓰기 가능한 atom만 받음
- import 경로: 라이브러리 작성자와 비 React 사용자를 위한 엔트리 포인트가 제공됨

```js
// v1.11.0부터
import { atom } from 'jotai/vanilla'
import { useAtom } from 'jotai/react'

// v2.0.0부터
import { atom } from 'jotai' // 'jotai/vanilla'와 같음
import { useAtom } from 'jotai' // 'jotai/react'와 같음
```

## TypeScript

> 원문: https://jotai.org/docs/guides/typescript

### 버전 요구사항

Jotai v3는 TypeScript 5.5 이상이 필요하다. 타입 추론에 크게 의존하므로 `strictNullChecks`가 켜져 있어야 하며, tsconfig에 `"strict": true`를 두는 것이 좋다.

### primitive atom은 대부분 타입이 추론됨

```ts
const numAtom = atom(0) // number primitive atom
const strAtom = atom('') // string primitive atom
```

명시적으로 타입을 줄 수도 있다.

```ts
const numAtom = atom<number>(0)
const numAtom = atom<number | null>(0)
const arrAtom = atom<string[]>([])
```

### 파생 atom도 대부분 추론됨

파생 atom에 타입을 직접 다는 것은 처음에는 헷갈리기 쉬우므로 추론에 맡기는 방식을 권장한다.

```ts
// read-only 파생 atom
const readOnlyAtom = atom((get) => get(numAtom))
const asyncReadOnlyAtom = atom(async (get) => await get(someAsyncAtom))

// write-only atom
const writeOnlyAtom = atom(null, (_get, set, str: string) => set(fooAtom, str))
const multipleArgumentsAtom = atom(
  null,
  (_get, set, valueOne: number, valueTwo: number) =>
    set(fooAtom, Math.max(valueOne, valueTwo)),
)

// read/write atom
const readWriteAtom = atom(
  (get) => get(strAtom),
  (_get, set, num: number) => set(strAtom, String(num)),
)
const asyncReadWriteAtom = atom(
  async (get) => await get(asyncStrAtom),
  (_get, set, num: number) => set(strAtom, String(num)),
)
```

- write 함수의 인자에만 타입을 달면 나머지는 추론됨

### 파생 atom을 명시적으로 타입 지정하기

```ts
const asyncStrAtom = atom<Promise<string>>(async () => 'foo')

/**
 * write-only atom은 타입 파라미터 세 개가 필요함
 * 1. atom이 반환하는 값(여기서는 null)
 * 2. write 함수에 넘길 인자들. 인자가 하나여도 배열(튜플)이어야 함
 * 3. write 함수의 반환값. 보통 반환값이 없으므로 void
 */
const writeOnlyAtom = atom<null, [string, number], void>(
  null,
  (_get, set, stringValue, numberValue) => set(fooAtom, stringValue),
)

/**
 * read/write atom도 같은 타입 파라미터 세 개를 받음
 * 첫 번째 타입 파라미터로 비동기 atom을 표현할 수도 있음
 */
const readWriteAtom = atom<Promise<string>, [number], void>(
  async (get) => await get(asyncStrAtom),
  (_get, set, num) => set(strAtom, String(num)),
)
```

### useAtom은 atom 타입에 따라 타입이 정해짐

```ts
const [num, setNum] = useAtom(primitiveNumAtom)
const [num] = useAtom(readOnlyNumAtom)
const [, setNum] = useAtom(writeOnlyNumAtom)
```

### atom의 값 타입 꺼내기

`ExtractAtomValue`로 atom 값 타입을 얻는다. `jotai`는 `ExtractAtomArgs`, `ExtractAtomResult`, `Getter`, `Setter`, `SetStateAction` 타입도 내보낸다.

```ts
import { ExtractAtomValue, useAtomValue } from 'jotai'
import { userAtom } from 'state'

export default function WriteReview(hid) {
  const user = useAtomValue(userAtom)
  const res = useGetReviewQuery(user)
}

function useGetReviewQuery(user: ExtractAtomValue<typeof userAtom>) {
  return fetch('/api/user/' + user.id + '/review')
}
```

## Next.js

> 원문: https://jotai.org/docs/guides/nextjs

### 하이드레이션

`useHydrateAtoms`로 atom을 하이드레이션한다(01 파일의 SSR 절 참고).

### 브라우저 스토리지

Next.js는 정적 export 중에도 클라이언트 컴포넌트를 사전 렌더링하므로 서버 렌더 중에는 `localStorage`, `sessionStorage`를 쓸 수 없다. `createJSONStorage`와 `atomWithStorage`를 쓸 때는 브라우저 스토리지 전역을 직접 참조하지 말고 `window`를 서버 가드 뒤에서 쓴다.

```js
import { atomWithStorage, createJSONStorage } from 'jotai/utils'

const storage = createJSONStorage(() =>
  typeof window !== 'undefined' ? window.sessionStorage : undefined,
)
const someAtom = atomWithStorage('some-key', someInitialValue, storage)
```

렌더링 결과가 저장값에 의존한다면 하이드레이션 불일치를 피하려고 그 서브트리를 클라이언트에서만 렌더링한다.

```js
import dynamic from 'next/dynamic'

const StoredPreferences = dynamic(
  () => import('../components/StoredPreferences'),
  {
    ssr: false,
  },
)
```

### 라우터와 동기화

`atomWithHash`로 Jotai를 라우터와 동기화할 수 있다. 어떤 라우터 이벤트를 구독할지 완전히 제어할 수 있다.

```js
const pageAtom = atomWithHash('page', 1, {
  setHash: 'replaceState',
  subscribe: (callback) => {
    Router.events.on('routeChangeComplete', callback)
    window.addEventListener('hashchange', callback)
    return () => {
      Router.events.off('routeChangeComplete', callback)
      window.removeEventListener('hashchange', callback)
    }
  },
})
```

- Next.js 13부터 App Router의 `Router.events.on()`이 이벤트를 노출하지 않음. 이벤트 가로채기와 해시 처리는 로드맵에 있지만 일정이 정해지지 않음
- 그래서 지금은 라우터로 이동할 때 `atomWithHash` atom이 데이터를 불러오지 않고, 페이지를 새로 고치거나 컴포넌트가 다시 렌더링될 때만 반영됨
- Next.js가 내부적으로 `window.history`를 쓰는 것으로 보이므로 `setHash` 옵션을 `replaceState`로 두어 브라우저 뒤로 가기를 쓸 수 있게 하는 것을 권장함

### SSR에서는 Promise를 반환할 수 없음

SSR에서 Promise를 반환할 수는 없지만 atom 정의 안에서 막을 수 있다. 가능하면 `useHydrateAtoms`로 서버 값을 하이드레이션한다.

```js
const postData = atom((get) => {
  const id = get(postId)
  if (isSSR || prefetchedPostData[id]) {
    return prefetchedPostData[id] || EMPTY_POST_DATA
  }
  return fetchData(id) // Promise 반환
})
```

### Provider

기본적으로 Jotai는 암묵적인 전역 스토어(provider-less 모드)에 atom 값을 둔다. SSR에서는 이 전역 스토어가 계속 살아 있으면서 여러 요청 사이에 공유되므로 버그와 보안 위험이 생긴다. 스토어 수명을 요청 하나로 한정하려면 앱 루트(또는 Jotai를 쓰는 서브트리)에 Provider를 둔다.

```tsx
import { Provider } from 'jotai'

function App({ Component, pageProps }: AppProps) {
  return (
    <Provider>
      <Component {...pageProps} />
    </Provider>
  )
}
```

- Provider가 전역 스토어 대신 서브트리 atom 상태를 보관함
- Provider의 수명은 앱과 같고 앱은 SSR 요청마다 다시 만들어지므로, 결과적으로 스토어 수명이 요청 하나로 제한됨

### SWC 플러그인과 예제

- Next.js 개발 경험을 위한 SWC 플러그인이 있음(02 파일의 SWC 절 참고)
- 공식 예제로 Clock, HN Posts(Pages Router, App Router 데모)가 있음
- Next.js 저장소의 예제로 시작할 수 있음

```bash
npx create-next-app --example with-jotai with-jotai-app
```

## Waku, Remix

> 원문: https://jotai.org/docs/guides/waku, https://jotai.org/docs/guides/remix

두 문서 모두 초안(draft) 상태이며, `useHydrateAtoms`로 atom을 하이드레이션할 수 있다는 내용만 있다. 실제 적용은 Next.js 절의 Provider·스토리지 주의 사항을 같이 참고한다.

## React Native

> 원문: https://jotai.org/docs/guides/react-native

Jotai atom은 React Native에서 아무 변경 없이 쓸 수 있으며, React Native와 100% 호환을 목표로 한다.

- 영속화: React Native 전용 구현은 `atomWithStorage`의 AsyncStorage 사용법을 따름(01 파일의 Storage 절 참고)
- 성능: Jotai 사용에 따른 알려진 특별한 오버헤드는 없음. 일부 라이브러리는 저장 데이터에 속성과 메서드를 덧붙이지만 Jotai는 단순한 값만 다룸
- atom 단위 구조는 로직과 데이터를 나누도록 유도하므로, 각 렌더(정확히는 커밋)를 세밀하게 제어해 좋은 성능을 낼 수 있음
- 렌더는 빨라야 하므로 계산 로직은 비동기 액션으로 분리함

## 디버깅 (Debugging)

> 원문: https://jotai.org/docs/guides/debugging

작은 앱에서는 `console.log`로 충분하지만 앱이 커지고 atom이 많아지면 로그로 디버깅하기 어렵다. Jotai는 React DevTools와 Redux DevTools 두 방법을 제공한다. 값을 읽는 간단한 디버깅에는 React DevTools가, 타임 트래블이나 값 설정 같은 복잡한 작업에는 Redux DevTools가 낫다.

### 디버그 라벨

기본적으로 각 atom 상태는 내부에서 자동 부여되는 `key` 번호로 `1:<no debugLabel>` 같은 라벨을 가진다. `debugLabel`을 붙이면 더 쉽게 구별할 수 있다.

```js
const countAtom = atom(0)
// countAtom의 기본 debugLabel은 'atom1'
if (process.env.NODE_ENV !== 'production') {
  countAtom.debugLabel = 'count'
  // 이제 debugLabel은 'count'
}
```

- `jotai-babel`과 `@swc-jotai/debug-label` 플러그인이 모든 atom에 debugLabel을 자동으로 붙여 줌

### React DevTools 사용

커스텀 훅 안에서 `useDebugValue`를 써서 React DevTools로 Jotai 상태를 볼 수 있다. 개발 모드(`NODE_ENV === 'development'` 등)에서만 동작한다.

- `useAtom`: atom 값에 `useDebugValue`를 호출하므로, atom을 쓰는 컴포넌트를 선택하면 atom마다 "Atom" 훅과 현재 값이 보임
- `useAtomsDebugValue`(`jotai-devtools/utils`): Provider 아래 컴포넌트 트리(provider-less면 전체 트리)의 모든 atom을 잡아 값을 `useDebugValue`로 보여 줌. 이 훅을 둔 컴포넌트에서 "AtomsDebugValue" 커스텀 훅으로 모든 atom 값과 dependents를 볼 수 있음

```tsx
const DebugAtoms = () => {
  useAtomsDebugValue()
  return null
}

const Root = () => (
  <Provider>
    <DebugAtoms />
    <App />
  </Provider>
)
```

### Redux DevTools 사용

Redux DevTools로 타임 트래블, 값 dispatch 같은 기능을 쓰며 atom을 살펴볼 수 있다.

#### useAtomDevtools

특정 atom 하나를 디버깅하고 싶을 때 쓴다.

```tsx
const countAtom = atom(0)
// atom이 많다면 countAtom.debugLabel 설정을 권장

function Counter() {
  const [count, setCount] = useAtom(countAtom)
  useAtomDevtools(countAtom)
}
```

- `setCount`를 호출하면 Redux DevTools에 변경이 즉시 기록됨
- 타임 트래블: 각 액션에 마우스를 올리면 Jump 옵션이 보이고, 누르면 그 시점 값으로 전환됨
- 일시정지(Pause): 변경 기록을 멈춤
- Dispatch: Show Dispatcher 버튼으로 atom 값을 직접 설정할 수 있음. 값은 `JSON.parse`로 파싱되므로 지원되는 값을 넣어야 함

#### useAtomsDevtools

모든 atom을 한곳에서 추적하는 전체 버전이다. 이 훅이 있는 컴포넌트보다 React 트리에서 아래에 있는 모든 atom의 액션이 Redux DevTools에 잡힌다. `useAtomDevtools`의 기능을 모두 지원하면서 atom의 dependents 정보도 보여 준다.

```json
{
  "values": {
    "atom1:count": 0,
    "atom2:doubleCount": 0,
    "atom3:half": 0,
    "atom4:sum": 0
  },
  "dependents": {
    "atom1:count": ["atom1:count", "atom2:doubleCount", "atom4:sum"],
    "atom2:doubleCount": ["atom3:half", "atom4:sum"],
    "atom3:half": ["atom4:sum"],
    "atom4:sum": []
  }
}
```

### 동결된 atom (Frozen Atoms)

`jotai/utils`의 `freezeAtom`으로 atom에 저장된 객체의 실수로 인한 변경(mutation)을 찾는다.

```ts
freezeAtom(anAtom): AtomType
```

- 기존 atom을 받아 "동결"하고 같은 atom을 반환함
- atom 값은 `Object.freeze`로 깊게 동결됨
- Typed array, `DataView`, `Buffer`는 그대로 둠. 비어 있지 않으면 동결할 수 없고, 동결해도 바이트 쓰기를 막지 못하기 때문임
- 의도치 않게 상태 객체를 변경하는 버그를 찾는 데 유용하며, 모든 atom에 적용해 이런 상황을 막을 수 있음

```js
import { atom } from 'jotai'
import { freezeAtom } from 'jotai/utils'

const objAtom = freezeAtom(atom({ count: 0 }))
```

#### freezeAtomCreator

v3는 더 이상 `freezeAtomCreator`를 내보내지 않는다. 팩토리가 필요하면 프로젝트에 정의한다.

```ts
import type { Atom } from 'jotai'
import { freezeAtom } from 'jotai/utils'

export function freezeAtomCreator<
  Args extends unknown[],
  AtomType extends Atom<unknown>,
>(createAtom: (...args: Args) => AtomType): (...args: Args) => AtomType {
  return (...args) => freezeAtom(createAtom(...args))
}
```

## 성능 (Performance)

> 원문: https://jotai.org/docs/guides/performance

원문은 개선할 여지가 있는 참고 자료라고 밝힌다. Jotai와 React는 앱 생명주기에서 일어나는 리렌더링을 관리할 도구를 여럿 제공한다. 먼저 render와 commit의 차이를 이해해야 한다.

### 가벼운 렌더

React 18 기본 동작 때문에(원래 좋은 관행이기도 함) 컴포넌트 함수는 멱등이어야 한다. 렌더 단계에서 마운트 시에도 여러 번 호출될 수 있으므로 렌더는 무조건 가벼워야 한다.

#### 무거운 계산

무거운 계산은 React 생명주기 밖(예: 액션)에서 한다.

```tsx
// 나쁜 예: 항목마다 무거운 계산
const selector = (s) => s.filter(heavyComputation)
const Profile = () => {
  const [computed] = useAtom(selectAtom(friendsAtom, selector))
}
```

```tsx
// 좋은 예
const friendsAtom = atom([])
const fetchFriendsAtom = atom(null, async (get, set, payload) => {
  // 친구 목록을 모두 가져옴
  const res = await fetch('https://jsonplaceholder.typicode.com/users')
  const data = await res.json()
  // 무거운 계산은 한 번만
  const computed = data.filter(heavyComputation)
  set(friendsAtom, computed)
})

// 컴포넌트에서 사용
const Profile = () => {
  const [friends] = useAtom(friendsAtom)
}
```

#### 작은 컴포넌트

관찰 중인 atom은 갱신이 필요한 앱의 작은 부분만 리렌더링해야 한다. React가 비교할 것이 적을수록 렌더 시간이 짧아진다.

```tsx
// 나쁜 예
const Profile = () => {
  const [name] = useAtom(nameAtom)
  const [age] = useAtom(ageAtom)
  return (
    <>
      <div>{name}</div>
      <div>{age}</div>
    </>
  )
}
```

```tsx
// 좋은 예
const NameComponent = () => {
  const [name] = useAtom(nameAtom)
  return <div>{name}</div>
}
const AgeComponent = () => {
  const [age] = useAtom(ageAtom)
  return <div>{age}</div>
}
const Profile = () => {
  return (
    <>
      <NameComponent />
      <AgeComponent />
    </>
  )
}
```

### 필요할 때만 렌더링

주된 성능 부담은 대개 리렌더링이 필요 없는 부분까지, 혹은 필요 이상으로 자주 리렌더링하는 데서 온다. React의 `useMemo`, `useCallback`과 함께 Jotai도 atom이 언제 리렌더링을 일으킬지 다루는 도구를 제공한다.

- 기본적으로 데이터를 atom 단위로 쪼개도록 권장함. 각 atom은 따로 저장되고 자기 값이 바뀔 때만 리렌더링을 일으킴
- `selectAtom`: 큰 객체의 특정 부분만 구독하고 값이 바뀔 때만 리렌더링함
- `focusAtom`: `selectAtom`과 같지만 해당 부분에 대한 atom을 만들어 그 부분만 갱신하는 setter도 제공함
- `splitAtom`: 동적 리스트에 대해 `selectAtom`/`focusAtom`의 역할을 함

이 방식은 추론하기 쉽게 만드는 것을 목표로 단순하게 설계되었으며, 단순하게 유지해야 빠르다.

#### 자주 바뀌는가, 드물게 바뀌는가

- 거의 매초 바뀌는 객체를 담은 atom이라면 `focusAtom`으로 속성마다 초점을 맞춰도 어차피 모두 동시에 리렌더링되므로, atom을 더 만들어 오버헤드를 늘리지 않는 편이 나음
- 속성이 드물게, 그리고 서로 독립적으로 바뀐다면 `focusAtom`이나 `selectAtom`으로 불필요한 렌더를 막을 수 있음

### 의존성 그래프 깊이

Jotai는 파생 atom을 계산할 때 read 함수를 실행하고, `get`한 각 의존성을 동기적으로 읽으며, 그 의존성은 다시 자기 의존성을 읽는다. 이 재귀가 JavaScript 호출 스택에서 일어나므로 의존성 체인의 깊이는 엔진의 스택 크기(엔진과 read 작업량에 따라 보통 수천 단계)로 제한된다.

- 실제 그래프는 깊기보다 넓으므로 거의 문제가 되지 않음. atom은 보통 몇 개의 다른 atom에만 의존함. 너비는 사실상 무제한이고 체인 길이만 중요함
- 컬렉션을 한 atom 안의 데이터가 아니라 "이전 atom에서 파생된 atom"의 체인으로 모델링하면 실수로 한계에 걸림
- 충분히 긴 체인의 끝을 읽으면 `RangeError: Maximum call stack size exceeded`(Firefox에서는 `too much recursion`)가 발생함
- v2부터 이 에러가 조용히 삼켜지지 않고 읽기를 일으킨 호출 위치에서 드러나므로 손상된 그래프 대신 즉시 문제를 알 수 있음

```js
// 나쁜 예: 각 atom이 이전 atom에 의존하는 선형 체인
// last를 읽으면 링크마다 한 번씩 재귀하므로 수천 개면 스택이 넘칠 수 있음
let prev = atom(0)
for (const value of veryLongList) {
  const node = prev
  prev = atom((get) => get(node) + value)
}
const last = prev
```

```js
// 좋은 예: 컬렉션을 한 atom에 두고 한 번의 read로 파생
// 리스트 길이와 무관하게 깊이는 1로 일정함
const listAtom = atom(veryLongList)
const totalAtom = atom((get) => get(listAtom).reduce((a, b) => a + b, 0))
```

- 항목마다 자기 atom이 필요한 동적 리스트(행을 독립적으로 렌더·갱신)라면 체인 대신 `splitAtom`을 씀. 모든 항목 atom이 원본 atom에서 직접 파생되어 그래프 깊이가 한 단계로 유지됨
- 정말 깊은 계산이 필요하면 여러 atom에 펼치지 말고 한 atom의 read(또는 write 액션) 안에서 평범한 reduce로 실행함

## 테스트 (Testing)

> 원문: https://jotai.org/docs/guides/testing

원문은 Testing Library의 원칙인 "테스트가 소프트웨어가 쓰이는 방식과 닮을수록 더 큰 확신을 준다"에 동의한다. 그래서 사용자가 atom, 컴포넌트와 상호작용하는 방식대로 테스트를 작성하고 Jotai는 구현 세부로 취급하기를 권장한다.

```tsx
// Counter.tsx
import { atom, useAtom } from 'jotai'

export const countAtom = atom(0)

export function Counter() {
  const [count, setCount] = useAtom(countAtom)
  return (
    <h1>
      <p>{count}</p>
      <button onClick={() => setCount((c) => c + 1)}>one up</button>
    </h1>
  )
}
```

```tsx
// Counter.test.tsx
import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { Counter } from './Counter'

test('should increment counter', async () => {
  // Arrange
  render(<Counter />)

  const counter = screen.getByText('0')
  const incrementButton = screen.getByText('one up')
  // Act
  await userEvent.click(incrementButton)
  // Assert
  expect(counter.textContent).toEqual('1')
})
```

- 원문 예제는 `test` 콜백에 `async`가 빠져 있지만 `await`를 쓰므로 `async`가 필요함

### 값 주입

테스트 전에 atom에 임의 값을 넣고 싶을 수 있다. 예를 들어 카운터가 100에서 멈춰야 한다면, Provider를 쓰고 atom을 export해 값을 채운다.

```tsx
import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { useHydrateAtoms } from 'jotai/utils'
import { countAtom, Counter } from './Counter'
import { Provider } from 'jotai'

const HydrateAtoms = ({ initialValues, children }) => {
  useHydrateAtoms(initialValues)
  return children
}

const TestProvider = ({ initialValues, children }) => (
  <Provider>
    <HydrateAtoms initialValues={initialValues}>{children}</HydrateAtoms>
  </Provider>
)

const CounterProvider = () => {
  return (
    <TestProvider initialValues={[[countAtom, 100]]}>
      <Counter />
    </TestProvider>
  )
}

test('should not increment on max (100)', async () => {
  render(<CounterProvider />)

  const counter = screen.getByText('100')
  const incrementButton = screen.getByText('one up')

  await userEvent.click(incrementButton)

  expect(counter.textContent).toEqual('100')
})
```

- 테스트마다 `<Provider>`로 감싸면 provider-less 기본 스토어를 공유하지 않아 테스트 간 상태가 격리됨

### 커스텀 훅

복잡한 atom은 따로 떼어 테스트하고 싶을 때가 있다. React Hooks Testing Library를 쓴 예는 다음과 같다.

```ts
// countAtom.ts
import { useAtom } from 'jotai'
import { atomWithReducer } from 'jotai/utils'

const reducer = (state: number, action?: 'INCREASE' | 'DECREASE') => {
  switch (action) {
    case 'INCREASE':
      return state + 1
    case 'DECREASE':
      return state - 1
    case undefined:
      return state
  }
}
export const countAtom = atomWithReducer(0, reducer)
```

```ts
// countAtom.test.ts
import { renderHook, act } from '@testing-library/react-hooks'
import { useAtom } from 'jotai'
import { countAtom } from './countAtom'

test('should increment counter', () => {
  const { result } = renderHook(() => useAtom(countAtom))
  act(() => {
    result.current[1]('INCREASE')
  })
  expect(result.current[0]).toBe(1)
})
```

- `@testing-library/react-hooks`는 현재 `@testing-library/react`의 `renderHook`으로 통합되어 있으므로 최신 프로젝트에서는 그쪽을 씀

### React Native 예제

React Native 컴포넌트도 Provider 유무와 관계없이 같은 방식으로 테스트한다.

```tsx
import React from 'react'
import { render, fireEvent } from '@testing-library/react-native'
import { Counter } from './counter'

test('should increment counter', () => {
  // Arrange
  const { getByText } = render(<Counter />)

  const counter = getByText('0')
  const incrementButton = getByText('one up')
  // Act
  fireEvent.press(incrementButton)
  // Assert
  expect(counter.props.children.toString()).toEqual('1')
})
```

## 코어 내부 구현 (Core internals)

> 원문: https://jotai.org/docs/guides/core-internals

Jotai 코어 구현을 이해하려는 사람을 위한 가이드로, 완전한 구현이 아니라 단순화한 버전이다. Daishi Kato의 트윗 연재에서 영감을 받았다.

### 첫 번째 버전

atom은 설정 객체를 반환하는 함수일 뿐이다. atom과 상태를 매핑하는 데 WeakMap을 쓴다. WeakMap은 키를 메모리에 붙잡아 두지 않으므로 atom이 가비지 컬렉션되면 상태도 함께 수거되어 메모리 누수를 피한다.

```js
import { useState, useEffect } from 'react'

// atom 함수는 초기값을 담은 config 객체를 반환함
export const atom = (initialValue) => ({ init: initialValue })

// atom 상태를 추적해야 함
// 메모리 누수를 피하려고 WeakMap을 씀
const atomStateMap = new WeakMap()
const getAtomState = (atom) => {
  let atomState = atomStateMap.get(atom)
  if (!atomState) {
    atomState = { value: atom.init, listeners: new Set() }
    atomStateMap.set(atom, atomState)
  }
  return atomState
}

// useAtom 훅은 현재 값과 atom 값을 갱신하는 함수의 튜플을 반환함
export const useAtom = (atom) => {
  const atomState = getAtomState(atom)
  const [value, setValue] = useState(atomState.value)

  useEffect(() => {
    const callback = () => setValue(atomState.value)

    // 같은 atom을 여러 컴포넌트에서 쓸 수 있으므로
    // 컴포넌트가 언마운트될 때까지 atom 상태 변화를 계속 들어야 함
    atomState.listeners.add(callback)
    callback()
    return () => atomState.listeners.delete(callback)
  }, [atomState])

  const setAtom = (nextValue) => {
    atomState.value = nextValue

    // 구독 중인 모든 컴포넌트에 상태 변화를 알림
    atomState.listeners.forEach((l) => l())
  }

  return [value, setAtom]
}
```

### 두 번째 버전

Jotai에서는 다른 atom에 의존하는 파생 atom을 만들 수 있다.

```js
const priceAtom = atom(10)
const readOnlyAtom = atom((get) => get(priceAtom) * 2)
const writeOnlyAtom = atom(
  null, // 첫 번째 인자로 null을 넘기는 것이 관례
  (get, set, args) => {
    set(priceAtom, get(priceAtom) - args)
  },
)
const readWriteAtom = atom(
  (get) => get(priceAtom) * 2,
  (get, set, newPrice) => {
    set(priceAtom, newPrice / 2)
  },
)
```

모든 dependents를 추적하려면 atom 상태에 속성을 하나 더 둔다. atom X가 atom Y에 의존하면 Y를 갱신할 때 X도 갱신해야 하며, 이를 의존성 추적이라고 한다.

```js
const atomState = {
  value: atom.init,
  listeners: new Set(),
  dependents: new Set(),
}
```

dependents 상태까지 갱신하는 읽기·쓰기 함수는 다음과 같다.

```js
import { useState, useEffect } from 'react'

export const atom = (read, write) => {
  if (typeof read === 'function') {
    return { read, write }
  }
  const config = {
    init: read,
    // read 함수의 get은 atom 값을 읽음. 반응형이고 의존성이 추적됨
    read: (get) => get(config),
    // write 함수의 get도 atom 값을 읽지만 추적되지 않음
    // set은 atom 값을 쓰며 대상 atom의 write 함수를 호출함
    write:
      write ||
      ((get, set, arg) => {
        if (typeof arg === 'function') {
          set(config, arg(get(config)))
        } else {
          set(config, arg)
        }
      }),
  }
  return config
}

// 위와 같지만 상태에 dependents 속성이 추가됨
const atomStateMap = new WeakMap()
const getAtomState = (atom) => {
  let atomState = atomStateMap.get(atom)
  if (!atomState) {
    atomState = {
      value: atom.init,
      listeners: new Set(),
      dependents: new Set(),
    }
    atomStateMap.set(atom, atomState)
  }
  return atomState
}

// primitive atom이면 값을 반환함
// 파생 atom이면 부모 atom 값을 읽고
// 현재 atom을 부모의 dependents에 추가함(재귀적으로)
const readAtom = (atom) => {
  const atomState = getAtomState(atom)
  const get = (a) => {
    if (a === atom) {
      return atomState.value
    }
    const aState = getAtomState(a)
    aState.dependents.add(atom) // XXX 추가만 함
    return readAtom(a) // XXX 캐싱 없음
  }
  const value = atom.read(get)
  atomState.value = value
  return value
}

// atomState가 바뀌면 모든 dependent atom에 알림(재귀적으로)
// 그다음 이 atom에 의존하는 컴포넌트의 콜백을 모두 실행함
const notify = (atom) => {
  const atomState = getAtomState(atom)
  atomState.dependents.forEach((d) => {
    if (d !== atom) notify(d)
  })
  atomState.listeners.forEach((l) => l())
}

// writeAtom은 필요한 인자로 atom.write를 호출하고 notify를 실행함
const writeAtom = (atom, value) => {
  const atomState = getAtomState(atom)

  // 'a'는 atomStateMap의 어떤 atom
  const get = (a) => {
    const aState = getAtomState(a)
    return aState.value
  }

  // 'a'가 현재 atom이면 값을 갱신하고 알린 뒤 반환
  // 아니면 'a'에 대해 writeAtom을 호출(재귀적으로)
  const set = (a, v) => {
    if (a === atom) {
      atomState.value = v
      notify(atom)
      return
    }
    writeAtom(a, v)
  }

  atom.write(get, set, value)
}

export const useAtom = (atom) => {
  const [value, setValue] = useState()
  useEffect(() => {
    const callback = () => setValue(readAtom(atom))
    const atomState = getAtomState(atom)
    atomState.listeners.add(callback)
    callback()

    return () => atomState.listeners.delete(callback)
  }, [atom])

  const setAtom = (nextValue) => {
    writeAtom(atom, nextValue)
  }

  return [value, setAtom]
}
```

- 이 단순화 버전은 dependents를 추가만 하고 정리하지 않으며(`XXX 추가만 함`), 읽을 때마다 캐시 없이 재계산함(`XXX 캐싱 없음`). 실제 구현은 의존성을 매 read마다 갱신하고 값을 캐싱함

## atom 조합하기 (Composing atoms)

> 원문: https://jotai.org/docs/guides/composing-atoms

`atom` 함수는 매우 원시적이지만 여러 atom을 조합해 기능을 구현할 수 있을 만큼 유연하다. `atom()`이 만드는 것은 atom의 동작을 정의하는 config 객체다.

### 기본 파생 atom

```js
export const textAtom = atom('hello')
export const textLenAtom = atom((get) => get(textAtom).length)
```

- `textLenAtom`은 write 함수가 없으므로 read-only atom임

```js
const textAtom = atom('hello')
export const textUpperCaseAtom = atom(
  (get) => get(textAtom).toUpperCase(),
  (_get, set, newText) => set(textAtom, newText),
)
```

- `textUpperCaseAtom`이 원본 `textAtom`을 set할 수 있으므로 `textUpperCaseAtom`만 export하고 `textAtom`은 더 좁은 스코프에 숨길 수 있음

### 기본값 덮어쓰기

read-only atom은 쓸 수 없지만 두 atom을 조합하면 그 값을 덮어쓸 수 있다.

```js
const rawNumberAtom = atom(10.1) // export 가능
const roundNumberAtom = atom((get) => Math.round(get(rawNumberAtom)))
const overwrittenAtom = atom(null)
export const numberAtom = atom(
  (get) => get(overwrittenAtom) ?? get(roundNumberAtom),
  (get, set, newValue) => {
    const nextValue =
      typeof newValue === 'function' ? newValue(get(numberAtom)) : newValue
    set(overwrittenAtom, nextValue)
  },
)
```

- `numberAtom`은 `atom(10)` 같은 일반 primitive atom처럼 동작함
- 숫자를 set하면 `overwrittenAtom`을 덮어쓰고, `null`을 set하면 `roundNumberAtom` 값으로 돌아감
- 재사용 가능한 구현이 `jotai/utils`의 `atomWithDefault`임

### 외부 값과 동기화

`localStorage`나 `window.title`처럼 다뤄야 할 외부 값이 있다. `localStorage`와 동기화되는 atom은 다음과 같다.

```js
const baseAtom = atom(localStorage.getItem('mykey') || '')
export const persistedAtom = atom(
  (get) => get(baseAtom),
  (get, set, newValue) => {
    const nextValue =
      typeof newValue === 'function' ? newValue(get(baseAtom)) : newValue
    set(baseAtom, nextValue)
    localStorage.setItem('mykey', nextValue)
  },
)
```

- 재사용 가능한 구현이 `atomWithStorage`임
- 주의: atom config는 값을 갖지 않지만 외부 값은 싱글턴임. 이 atom을 서로 다른 두 Provider에서 쓰면 두 `persistedAtom` 값이 어긋남
- 외부 값에 구독 메커니즘이 있으면 해결됨. 예를 들어 `jotai-valtio`의 `atomWithProxy`는 구독을 지원하므로 서로 다른 Provider의 값이 동기화됨

### atomWith* 유틸로 확장하기

이름이 `atomWith`로 시작하는 유틸들은 특정 기능을 가진 atom을 만들지만, 두 유틸을 결합할 수는 없다. 예를 들어 `atomWithStorage`와 `atomWithReducer`로 하나의 atom을 정의할 수 없으므로 직접 파생해야 한다. `atomWithStorage`에 reducer 기능을 붙이면 다음과 같다.

```js
const reducer = ...

const baseAtom = atomWithStorage('mykey', '')
export const derivedAtom = atom(
  (get) => get(baseAtom),
  (get, set, action) => {
    set(baseAtom, reducer(get(baseAtom), action))
  },
)
```

- `atomWithReducer`가 `atomWithStorage`보다 단순한 구현이라 쉬운 경우임. 더 복잡한 조합은 쉽지 않고 아직 열린 연구 분야라고 원문은 말함

### 액션 atom

하나씩만 증감할 수 있는 카운터를 만든다고 하자. `atomWithReducer`로도 가능하다.

```js
const countAtom = atomWithReducer(0, (prev, action) => {
  if (action === 'INC') {
    return prev + 1
  }
  if (action === 'DEC') {
    return prev - 1
  }
  throw new Error('unknown action')
})
```

하지만 그다지 atom답지 않다. 코드 스플리팅과 지연 로딩의 이점을 얻으려면 write-only atom, 즉 액션 atom을 만든다.

```js
const baseAtom = atom(0) // export하지 않음
export const countAtom = atom((get) => get(baseAtom)) // 읽기 전용
export const incAtom = atom(null, (_get, set) => {
  set(baseAtom, (prev) => prev + 1)
})
export const decAtom = atom(null, (_get, set) => {
  set(baseAtom, (prev) => prev - 1)
})
```

액션 atom이 다른 액션 atom을 호출하게 할 수도 있다.

```js
export const dispatchAtom = atom(null, (_get, set, action) => {
  if (action === 'INC') {
    set(incAtom)
  } else if (action === 'DEC') {
    set(decAtom)
  } else {
    throw new Error('unknown action')
  }
})
```

- 필요할 때만 쓰이므로 코드 스플리팅과 데드 코드 제거가 가능함

### 정리

다른 atom을 기반으로 atom을 조합하면 복잡한 로직을 구현할 수 있고, 이는 읽기 파생 atom뿐 아니라 쓰기 액션 atom에도 해당한다. atom은 함수와 비슷해서 atom 조합은 함수 합성과 같다.

- 조합할 때는 깊은 그래프보다 넓은 그래프를 선호함. 이전 atom에서 파생되는 긴 체인은 호출 스택 한계에 걸릴 수 있음(성능 가이드의 의존성 그래프 깊이 참고)
- atom에는 문자열, Blob, Observer 등 무엇이든 담을 수 있지만 예외가 하나 있음. 파생 atom을 함수로 정의하므로 순수 getter가 아닌 함수를 값으로 넘기면 Jotai가 구분하지 못함. 함수는 객체로 감싸서 저장함

```js
const doublerAtom = atom({ callback: (n) => n * 2 })

// 사용
const [doubler] = useAtom(doublerAtom)
const doubledValue = doubler.callback(50) // 100
```

## atom 안의 atom (Atoms in atom)

> 원문: https://jotai.org/docs/guides/atoms-in-atom

`atom()`이 만드는 atom config는 객체지만 값을 갖지 않는다. 문자열 키가 없고 참조 동일성으로 식별되므로 atom config 자체를 키처럼 쓸 수 있다.

### useState에 atom config 저장하기

```tsx
const Component = ({ atom1, atom2 }) => {
  const [selectedAtom, setSelectedAtom] = useState(atom1)
  const [value] = useAtom(selectedAtom)
  return (
    <div>
      Selected value: {value}
      <button onClick={() => setSelectedAtom(atom1)}>Select an atom</button>
      <button onClick={() => setSelectedAtom(atom2)}>
        Select another atom
      </button>
    </div>
  )
}
```

- atom config를 props로 넘길 수 있음
- 필요할 때 atom config를 새로 만들 수도 있음

```tsx
const Component = () => {
  const [currentAtom, setCurrentAtom] = useState(() => atom(0))
  const [count, setCount] = useAtom(currentAtom)
  return (
    <div>
      Count: {count} <button onClick={() => setCount((c) => c + 1)}>+1</button>
      <button onClick={() => setCurrentAtom(atom(0))}>Create new</button>
    </div>
  )
}
```

### atom에 atom config 저장하기

```tsx
const firstNameAtom = atom('Tanjiro')
const lastNameAtom = atom('Kamado')

const showingNameAtom = atom(firstNameAtom)

const Component = () => {
  const [nameAtom, setNameAtom] = useAtom(showingNameAtom)
  const [name] = useAtom(nameAtom)
  return (
    <div>
      Name: {name}
      <button onClick={() => setNameAtom(firstNameAtom)}>
        Show First Name
      </button>
      <button onClick={() => setNameAtom(lastNameAtom)}>Show Last Name</button>
    </div>
  )
}
```

파생 atom도 만들 수 있다.

```js
const derivedNameAtom = atom((get) => {
  const nameAtom = get(showingNameAtom)
  return get(nameAtom)
})

// 짧게
const derivedNameAtom = atom((get) => get(get(showingNameAtom)))
```

- atom 안에 무엇이 들었는지 헷갈리지 않도록 이름을 명확히 짓는 것이 중요하고, TypeScript 타입 정보도 도움이 됨

### atom에 atom config 배열 저장하기

```tsx
const countsAtom = atom([atom(1), atom(2), atom(3)])

const Counter = ({ countAtom }) => {
  const [count, setCount] = useAtom(countAtom)
  return (
    <div>
      {count} <button onClick={() => setCount((c) => c + 1)}>+1</button>
    </div>
  )
}

const Parent = () => {
  const [counts, setCounts] = useAtom(countsAtom)
  const addNewCount = () => {
    const newAtom = atom(0)
    setCounts((prev) => [...prev, newAtom])
  }
  return (
    <div>
      {counts.map((countAtom) => (
        <Counter countAtom={countAtom} key={`${countAtom}`} />
      ))}
      <button onClick={addNewCount}>Add</button>
    </div>
  )
}
```

- 카운트 하나를 증가시키면 해당 `Counter`만 리렌더링되고 다른 컴포넌트는 리렌더링되지 않음
- `anAtom.toString()`은 고유 id를 반환하므로 Map의 키나 React `key`로 쓸 수 있음. TypeScript에서는 `` key={`${countAtom}`} ``처럼 문자열로 바꿔 넘김

### atom에 atom config 맵 저장하기

```tsx
const pricesAtom = atom({
  apple: atom(15),
  orange: atom(12),
  pineapple: atom(25),
})

const Fruit = ({ name, priceAtom }) => {
  const [price] = useAtom(priceAtom)
  return (
    <div>
      {name}: {price}
    </div>
  )
}

const Parent = () => {
  const [prices] = useAtom(pricesAtom)
  return (
    <div>
      {Object.keys(prices).map((name) => (
        <Fruit name={name} priceAtom={prices[name]} key={name} />
      ))}
    </div>
  )
}
```

## 렌더 시 atom 초기화하기 (Initializing state on render)

> 원문: https://jotai.org/docs/guides/initialize-atom-on-render

atom을 쓰는 재사용 컴포넌트를 만들 때, atom 초기 상태가 컴포넌트 props로 결정되어야 하는 경우가 있다. Provider와 `useHydrateAtoms`로 해결한다.

### 기본 예제

`TextDisplay`는 텍스트를 보여 주고 수정하는 재사용 컴포넌트이며 자식으로 `PrettyText`(텍스트를 파란색으로 표시)와 `UpdateTextInput`(텍스트 입력 필드)을 둔다. `text`를 두 자식에 prop으로 넘기는 대신 atom으로 공유하고, 재사용을 위해 `initialTextValue` prop으로 초기값을 받는다. 자식을 새 스토어를 가진 Provider로 감싸고 그 안에서 하이드레이션한다.

```tsx
const textAtom = atom('')

const PrettyText = () => {
  const [text] = useAtom(textAtom)
  return <span style={{ color: 'blue' }}>{text}</span>
}

const UpdateTextInput = () => {
  const [text, setText] = useAtom(textAtom)
  const handleInputChange = (e) => {
    setText(e.target.value)
  }
  return <input onChange={handleInputChange} value={text} />
}

const HydrateAtoms = ({ initialValues, children }) => {
  // 렌더 시 prop으로 상태 초기화
  useHydrateAtoms(initialValues)
  return children
}

export const TextDisplay = ({ initialTextValue }) => (
  <Provider>
    <HydrateAtoms initialValues={[[textAtom, initialTextValue]]}>
      <PrettyText />
      <br />
      <UpdateTextInput />
    </HydrateAtoms>
  </Provider>
)
```

이제 "같은" atom을 참조하면서도 초기값이 다른 `TextDisplay`를 여러 개 쓸 수 있다.

```tsx
export default function App() {
  return (
    <div className="App">
      <TextDisplay initialTextValue="initial text value 1" />
      <TextDisplay initialTextValue="initial text value 2" />
    </div>
  )
}
```

- 자식 컴포넌트는 가장 가까운 공통 Provider 조상에서 값을 가져오기 때문에 이렇게 동작함
- 더 복잡한 경우는 Scope 확장(`jotai-scope`)을 참고함

### TypeScript에서 쓰기

`useHydrateAtoms`는 오버로드된 타입을 갖는데 TypeScript는 오버로드 함수에서 타입을 추출하지 못한다. 그래서 초기 atom 값을 `Map`으로 넘기기를 권장한다.

```tsx
import type { ReactNode } from 'react'
import { Provider, atom, useAtomValue } from 'jotai'
import type { WritableAtom } from 'jotai'
import { useHydrateAtoms } from 'jotai/utils'

const testAtom = atom('')

export default function App() {
  return (
    <Provider>
      <AtomsHydrator atomValues={[[testAtom, 'hello']]}>
        <Component />
      </AtomsHydrator>
    </Provider>
  )
}

// 상태와 로직을 담은 컴포넌트
function Component() {
  const testAtomValue = useAtomValue(testAtom)
  return <div>{testAtomValue}</div>
}

function AtomsHydrator({
  atomValues,
  children,
}: {
  atomValues: Iterable<
    readonly [WritableAtom<unknown, [any], unknown>, unknown]
  >
  children: ReactNode
}) {
  useHydrateAtoms(new Map(atomValues))
  return children
}
```

## 영속화 (Persistence)

> 원문: https://jotai.org/docs/guides/persistence

`jotai/utils`의 `atomWithStorage`가 `sessionStorage`, `localStorage`, `AsyncStorage`, URL 해시 영속화를 지원한다. 원문은 이 가이드가 다소 오래되어 다시 써야 한다고 밝히며, 아래 대안 구현들을 소개한다.

### localStorage를 쓰는 단순한 패턴

```js
const strAtom = atom(localStorage.getItem('myKey') ?? 'foo')

const strAtomWithPersistence = atom(
  (get) => get(strAtom),
  (get, set, newStr) => {
    set(strAtom, newStr)
    localStorage.setItem('myKey', newStr)
  },
)
```

### localStorage와 JSON 파싱을 쓰는 헬퍼

```js
const atomWithLocalStorage = (key, initialValue) => {
  const getInitialValue = () => {
    const item = localStorage.getItem(key)
    if (item !== null) {
      return JSON.parse(item)
    }
    return initialValue
  }
  const baseAtom = atom(getInitialValue())
  const derivedAtom = atom(
    (get) => get(baseAtom),
    (get, set, update) => {
      const nextValue =
        typeof update === 'function' ? update(get(baseAtom)) : update
      set(baseAtom, nextValue)
      localStorage.setItem(key, JSON.stringify(nextValue))
    },
  )
  return derivedAtom
}
```

- 에러 처리를 추가해야 함

### AsyncStorage와 JSON 파싱을 쓰는 헬퍼

`onMount`를 이용한다.

```js
const atomWithAsyncStorage = (key, initialValue) => {
  const baseAtom = atom(initialValue)
  baseAtom.onMount = (setValue) => {
    ;(async () => {
      const item = await AsyncStorage.getItem(key)
      setValue(JSON.parse(item))
    })()
  }
  const derivedAtom = atom(
    (get) => get(baseAtom),
    (get, set, update) => {
      const nextValue =
        typeof update === 'function' ? update(get(baseAtom)) : update
      set(baseAtom, nextValue)
      AsyncStorage.setItem(key, JSON.stringify(nextValue))
    },
  )
  return derivedAtom
}
```

### sessionStorage 예제

AsyncStorage와 마찬가지로 `atomWithStorage`의 기본 스토리지를 `sessionStorage`로 바꾼다.

```js
import { atomWithStorage, createJSONStorage } from 'jotai/utils'

const storage = createJSONStorage(() =>
  typeof window !== 'undefined' ? window.sessionStorage : undefined,
)
const someAtom = atomWithStorage('some-key', someInitialValue, storage)
```

### 직렬화 atom 패턴

atoms-in-atom 구조(`todosAtom`이 todo atom 배열을 담음)를 통째로 직렬화·역직렬화하는 액션 atom이다.

```tsx
type Actions =
  | { type: 'serialize'; callback: (value: string) => void }
  | { type: 'deserialize'; value: string }

const serializeAtom = atom(null, (get, set, action: Actions) => {
  if (action.type === 'serialize') {
    const obj = {
      todos: get(todosAtom).map(get),
    }
    action.callback(JSON.stringify(obj))
  } else if (action.type === 'deserialize') {
    const obj = JSON.parse(action.value)
    // 에러 처리와 타입 검사가 필요함
    set(
      todosAtom,
      obj.todos.map((todo: Todo) => atom(todo)),
    )
  }
})

const Persist = () => {
  const [, dispatch] = useAtom(serializeAtom)
  const save = () => {
    dispatch({
      type: 'serialize',
      callback: (value) => {
        localStorage.setItem('serializedTodos', value)
      },
    })
  }
  const load = () => {
    const value = localStorage.getItem('serializedTodos')
    if (value) {
      dispatch({ type: 'deserialize', value })
    }
  }
  return (
    <div>
      <button onClick={save}>Save to localStorage</button>
      <button onClick={load}>Load from localStorage</button>
    </div>
  )
}
```

### atomFamily를 쓰는 패턴

`todosAtom`이 id 배열을 담고 각 todo는 `todoAtomFamily({ id })`로 관리하는 구조다. `Persist` 컴포넌트는 위와 같다.

```tsx
const serializeAtom = atom(null, (get, set, action: Actions) => {
  if (action.type === 'serialize') {
    const todos = get(todosAtom)
    const todoMap: Record<string, { title: string; completed: boolean }> = {}
    todos.forEach((id) => {
      todoMap[id] = get(todoAtomFamily({ id }))
    })
    const obj = {
      todos,
      todoMap,
      filter: get(filterAtom),
    }
    action.callback(JSON.stringify(obj))
  } else if (action.type === 'deserialize') {
    const obj = JSON.parse(action.value)
    // 에러 처리와 타입 검사가 필요함
    set(filterAtom, obj.filter)
    obj.todos.forEach((id: string) => {
      const todo = obj.todoMap[id]
      set(todoAtomFamily({ id, ...todo }), todo)
    })
    set(todosAtom, obj.todos)
  }
})
```

## 비동기 (Async)

> 원문: https://jotai.org/docs/guides/async

사이트 내비게이션에서는 숨겨진 문서다. 비동기 atom을 쓰면 실제 데이터에 접근하면서도 그 데이터를 atom에서 직접 쉽게 관리할 수 있다. 비동기 atom은 크게 두 범주로 나뉜다.

- 비동기 read atom: 값을 얻으려 하는 순간 비동기 요청이 시작됨. "똑똑한 getter"라고 볼 수 있음
- 비동기 write atom: 특정 시점에 비동기 요청이 시작됨. "액션"이라고 볼 수 있음

### 비동기 read atom

atom의 `read` 함수는 Promise를 반환할 수 있다.

```js
const countAtom = atom(1)
const asyncAtom = atom(async (get) => get(countAtom) * 2)
```

Jotai는 본질적으로 Suspense로 비동기 흐름을 처리한다.

```tsx
const ComponentUsingAsyncAtoms = () => {
  const [num] = useAtom(asyncAtom)
  // asyncAtom이 Promise를 반환해도 num은 항상 number임
}

const App = () => {
  return (
    <Suspense fallback={/* suspend 중에 보여 줄 것 */}>
      <ComponentUsingAsyncAtoms />
    </Suspense>
  )
}
```

- pending 중 suspend를 피하려면 `unwrap`으로 동기 fallback을 줌. 에러는 여전히 던져짐
- 또는 `useAtomValueRaw`나 `useAtomValueRawSync`로 Promise를 직접 읽고 로딩·에러 상태를 컴포넌트에서 관리함

다른 atom이 비동기 atom을 쓰면 `get`은 Promise를 반환하므로 그 atom도 비동기로 만들어야 한다. write 함수도 마찬가지다.

```js
const anotherAtom = atom(async (get) => (await get(asyncAtom)) / 2)

const writeAtom = atom(null, async (get, set, payload) => {
  await get(asyncAtom)
  // ...
})
```

### 비동기 write atom

`write` 함수가 Promise를 반환하는 atom이다.

```tsx
const countAtom = atom(1)
const asyncIncrementAtom = atom(null, async (get, set) => {
  // 무언가를 await
  set(countAtom, get(countAtom) + 1)
})

const Component = () => {
  const [, increment] = useAtom(asyncIncrementAtom)
  const handleClick = () => {
    increment()
  }
  // ...
}
```

### 때때로 비동기 (Async sometimes)

원할 때만 suspend하도록 동기와 비동기를 전환하는 패턴이다.

```tsx
const request = async () =>
  fetch('https://jsonplaceholder.typicode.com/todos/1').then((res) =>
    res.json(),
  )
const baseAtom = atom(0)

const Component = () => {
  const [value, setValue] = useAtom(baseAtom)
  const handleClick = () => {
    setValue(request()) // 요청이 resolve될 때까지 suspend
  }
  // ...
}
```

- TypeScript에서 `atom(0)`은 `PrimitiveAtom<number>`로 추론되어 `Promise<number>`를 받지 못하므로 타입을 명시해야 함

```ts
const baseAtom = atom<number | Promise<number>>(0) // 동기·비동기 값 모두 허용
```

### 영원히 비동기 (Async forever)

정해지지 않은 시점까지(또는 영원히) suspend하고 싶을 때 쓴다.

```js
const baseAtom = atom(new Promise(() => {})) // 다른 값으로 set할 때까지 suspend
```

### Suspense

Jotai는 비동기를 일급 기능으로 지원하며 코어에서 React Suspense를 활용한다. `useAtom`이나 `useAtomValue`로 비동기 atom을 읽으면 pending Promise를 처리하도록 컴포넌트 트리를 `<Suspense>`로 감싼다.

- `<Provider>`가 있다면 그 안에 적어도 하나의 `<Suspense>`를 둬야 함. 그렇지 않으면 렌더링 중 무한 루프가 생길 수 있음

```tsx
const App = () => (
  <Provider>
    <Suspense fallback="Loading...">
      <Layout />
    </Suspense>
  </Provider>
)
```

- 트리에 `<Suspense>`를 더 두는 것도 가능하며, Jotai의 처리를 최대한 활용하려면 배치를 고려해야 함

## 그 밖의 숨겨진 가이드 (Resettable, Vite, Using store outside React)

> 원문: https://jotai.org/docs/guides/resettable, https://jotai.org/docs/guides/vite, https://jotai.org/docs/guides/using-store-outside-react

사이트 내비게이션에서 숨겨진 가이드들이다.

### Resettable

`atomWithReset`/`useResetAtom`과 `RESET` 심볼을 쓰는 파생 atom 예제로, 내용은 01 파일의 Resettable 절과 같다. 할 일 목록에 항목을 추가하다가 Reset 버튼으로 초기 목록으로 되돌리는 예와, `centsAtom`을 통해 `dollarsAtom`을 리셋하는 예가 있다.

### Vite

`jotai-babel`의 플러그인으로 Vite + Jotai 개발 경험을 높인다.

```ts
// vite.config.ts
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import babel from '@rolldown/plugin-babel'
import jotaiDebugLabel from 'jotai-babel/plugin-debug-label'
import jotaiReactRefresh from 'jotai-babel/plugin-react-refresh'

export default defineConfig({
  plugins: [
    react(),
    babel({
      plugins: [jotaiDebugLabel, jotaiReactRefresh],
    }),
  ],
})
```

- 실험적인 `jotai-rolldown` 플러그인을 Vite 설정에 바로 넣는 방법도 있음(02 파일의 Rolldown 절 참고)

### React 밖에서 스토어 쓰기

Jotai 상태는 React 안에 있지만 `createStore`로 만든 스토어를 쓰면 React 밖에서도 atom 상태에 접근하고 변경할 수 있다.

```tsx
import { atom, useAtomValue, createStore, Provider } from 'jotai'

const timeAtom = atom(0)
const store = createStore()

store.set(timeAtom, (prev) => prev + 1) // atom 값 갱신
store.get(timeAtom) // atom 값 읽기

function Component() {
  const time = useAtomValue(timeAtom) // React 안에서
  return (
    <div className="App">
      <h1>{time}</h1>
    </div>
  )
}

export default function App() {
  return (
    <Provider store={store}>
      <Component />
    </Provider>
  )
}
```

## 레시피: 큰 객체 다루기 (Large objects)

> 원문: https://jotai.org/docs/recipes/large-objects

중첩된 데이터를 atom에 담고, 여러 수준에서 데이터를 바꾸거나 일부만 쓰면서 모든 변경을 구독하지는 않아야 할 때가 있다.

```js
const initialData = {
  people: [
    {
      name: 'Luke Skywalker',
      information: { height: 172 },
      siblings: ['John Skywalker', 'Doe Skywalker'],
    },
    {
      name: 'C-3PO',
      information: { height: 167 },
      siblings: ['John Doe', 'Doe John'],
    },
  ],
  films: [
    {
      title: 'A New Hope',
      planets: ['Tatooine', 'Alderaan'],
    },
    {
      title: 'The Empire Strikes Back',
      planets: ['Hoth'],
    },
  ],
  info: {
    tags: ['People', 'Films', 'Planets', 'Titles'],
  },
}
```

### focusAtom

데이터의 특정 부분에 초점을 맞춘 atom을 만든다.

```js
import { atom } from 'jotai'
import { focusAtom } from 'jotai-optics'

const dataAtom = atom(initialData)

const peopleAtom = focusAtom(dataAtom, (optic) => optic.prop('people'))
```

- `focusAtom`은 `WritableAtom`을 반환하므로 `peopleAtom` 데이터를 바꿀 수 있음
- `films` 속성이 바뀌어도 `peopleAtom`은 리렌더링을 일으키지 않음

### splitAtom

배열을 값으로 갖는 atom에서 항목마다 atom을 얻는다. 배열 atom이 쓰기 가능하면 반환된 atom도 쓰기 가능하고, 읽기 전용이면 읽기 전용이다.

```tsx
import { splitAtom } from 'jotai/utils'

const peopleAtomsAtom = splitAtom(peopleAtom)

const People = () => {
  const [peopleAtoms] = useAtom(peopleAtomsAtom)
  return (
    <div>
      {peopleAtoms.map((personAtom) => (
        <Person personAtom={personAtom} key={`${personAtom}`} />
      ))}
    </div>
  )
}
```

### selectAtom

`focusAtom`과 비슷하지만 항상 읽기 전용 atom을 반환한다. 변하지 않는 `info` 데이터를 소비한다고 하자.

```tsx
import { atom, useAtom } from 'jotai'
import { selectAtom, splitAtom } from 'jotai/utils'

// initialData.info 기반 파생 atom
const infoAtom = atom((get) => get(dataAtom).info)

const tagsSelector = (s) => s.tags
const Tags = () => {
  const tagsAtom = selectAtom(infoAtom, tagsSelector)
  const tagsAtomsAtom = splitAtom(tagsAtom)
  const [tagAtoms] = useAtom(tagsAtomsAtom)
  return (
    <div>
      {tagAtoms.map((tagAtom) => (
        <Tag key={`${tagAtom}`} tagAtom={tagAtom} />
      ))}
    </div>
  )
}
```

- 원문 예제는 렌더 안에서 `selectAtom`과 `splitAtom`을 호출하는데, 렌더마다 새 atom이 만들어지므로 실제 코드에서는 `useMemo`로 감싸거나 컴포넌트 밖으로 빼야 함(01 파일 Select 절의 안정적 참조 참고)

## 레시피: 커스텀 useAtom 훅 (Custom useAtom hooks)

> 원문: https://jotai.org/docs/recipes/custom-useatom-hooks

유틸리티 함수를 훅으로 감싸 코딩 시간을 줄이고 기반 atom은 다른 용도로 그대로 둘 수 있다.

### utils 기반

```js
import { useAtomValue, useAtom } from 'jotai'
import { selectAtom, freezeAtom, splitAtom } from 'jotai/utils'

export function useSelectAtom(anAtom, selector) {
  const selectorAtom = selectAtom(
    anAtom,
    selector,
    // equalityFn을 지정해 리렌더링 시점을 조절할 수도 있음
  )
  return useAtomValue(selectorAtom)
}

// 사용
function useN(n) {
  const selector = useCallback((v) => v[n], [n])
  return useSelectAtom(arrayAtom, selector)
}

export function useFreezeAtom(anAtom) {
  return useAtom(freezeAtom(anAtom))
}

export function useSplitAtom(anAtom) {
  return useAtom(splitAtom(anAtom))
}
```

- selector(`keyFn`)는 안정적이어야 하므로 렌더 밖에서 정의하거나 `useCallback`으로 감쌈

### extensions 기반

```js
import { useAtom } from 'jotai'
import { focusAtom } from 'jotai-optics'

/* 여기서 atom을 만든다면 useMemo(() => atom(initValue), [initValue])를 써야 함 */
export function useFocusAtom(anAtom, keyFn) {
  return useAtom(focusAtom(anAtom, keyFn))
}

// 사용
useFocusAtom(
  useMemo(() => atom(initValue), [initValue]),
  useCallback((optic) => optic.prop('key'), []),
)
```

## 레시피: useAtomEffect

> 원문: https://jotai.org/docs/recipes/use-atom-effect

`atomEffect`를 이용해 atom이나 props 변화에 반응하는 사이드 이펙트를 실행하는 훅이다. effectFn은 의존하는 atom이 바뀌거나 effectFn 자체가 바뀔 때마다 다시 실행되므로, 컴포넌트 안에서 정의한 함수라면 메모이제이션해야 한다.

- 추가 atomEffect 재계산을 피하려면 안정적인 버전의 `useMemo`/`useCallback`(`use-memo-one`)을 쓰는 것이 좋음. React의 `useMemo`는 성능 최적화일 뿐 의미상 보장이 아니며, 미래에 오프스크린 컴포넌트의 메모리 확보 등을 위해 메모값을 "잊을" 수 있음

```ts
import { useMemoOne as useStableMemo } from 'use-memo-one'
import { useAtomValue } from 'jotai/react'
import { atomEffect } from 'jotai-effect'

type EffectFn = Parameters<typeof atomEffect>[0]

export function useAtomEffect(effectFn: EffectFn) {
  useAtomValue(useStableMemo(() => atomEffect(effectFn), [effectFn]))
}
```

```tsx
import { useCallbackOne as useStableCallback } from 'use-memo-one'
import { atom, useAtom } from 'jotai'
import { atomFamily } from 'jotai-family'
import { useAtomEffect } from './useAtomEffect'

const channelSubscriptionAtomFamily = atomFamily((channelId: string) => {
  return atom(new Channel(channelId))
})
const messagesAtom = atom<Message[]>([])

function Messages({ channelId }: { channelId: string }) {
  const [messages] = useAtom(messagesAtom)
  useAtomEffect(
    useStableCallback(
      (get, set) => {
        const channel = get(channelSubscriptionAtomFamily(channelId))
        const unsubscribe = channel.subscribe((message) => {
          set(messagesAtom, (prev) => [...prev, message])
        })
        return unsubscribe
      },
      [channelId],
    ),
  )
  return (
    <>
      <h1>You have {messages.length} messages</h1>
      <hr />
      {messages.map((message) => (
        <div key={message.id}>{message.text}</div>
      ))}
    </>
  )
}
```

## 레시피: atomWithToggle

> 원문: https://jotai.org/docs/recipes/atom-with-toggle

불리언 초기 상태와 이를 토글하는 setter를 가진 atom을 만든다. 첫 atom을 갱신하려고 atom을 하나 더 만드는 보일러플레이트를 피한다.

```ts
import { WritableAtom, atom } from 'jotai'

export function atomWithToggle(
  initialValue?: boolean,
): WritableAtom<boolean, [boolean?], void> {
  const anAtom = atom(initialValue, (get, set, nextValue?: boolean) => {
    const update = nextValue ?? !get(anAtom)
    set(anAtom, update)
  })

  return anAtom as WritableAtom<boolean, [boolean?], void>
}
```

- 첫 인자로 초기 상태를 줄 수 있음
- setter에 인자를 넘기면 특정 상태로 강제할 수 있음(예: `setActive` 함수 만들기)
- primitive atom의 write를 직접 정의하는 형태이며, write 안에서 `set(anAtom, ...)`은 자기 자신의 값을 씀

```tsx
const isActiveAtom = atomWithToggle(true)

const Toggle = () => {
  const [isActive, toggle] = useAtom(isActiveAtom)

  return (
    <>
      <button onClick={() => toggle()}>
        isActive: {isActive ? 'yes' : 'no'}
      </button>
      <button onClick={() => toggle(true)}>force true</button>
      <button onClick={() => toggle(false)}>force false</button>
    </>
  )
}
```

## 레시피: atomWithToggleAndStorage

> 원문: https://jotai.org/docs/recipes/atom-with-toggle-and-storage

`atomWithToggle`과 같지만 상태가 바뀔 때마다 `atomWithStorage`로 스토리지에 영속화한다.

```ts
import { WritableAtom, atom } from 'jotai'
import { atomWithStorage } from 'jotai/utils'

export function atomWithToggleAndStorage(
  key: string,
  initialValue?: boolean,
  storage?: any,
): WritableAtom<boolean, [boolean?], void> {
  const anAtom = atomWithStorage(key, initialValue, storage)
  const derivedAtom = atom(
    (get) => get(anAtom),
    (get, set, nextValue?: boolean) => {
      const update = nextValue ?? !get(anAtom)
      void set(anAtom, update)
    },
  )

  return derivedAtom as WritableAtom<boolean, [boolean?], void>
}
```

```ts
// 초기값 false, localStorage의 "isActive" 키에 저장됨
const isActiveAtom = atomWithToggleAndStorage('isActive')
```

- 컴포넌트에서 쓰는 방법은 `atomWithToggle`과 같음

## 레시피: atomWithCompare

> 원문: https://jotai.org/docs/recipes/atom-with-compare

커스텀 비교 함수 `areEqual(prev, next)`가 `false`일 때만 갱신을 일으키는 atom이다. 앱에 의미 없는 상태 변화를 무시해 원치 않는 리렌더링을 피한다.

- Jotai는 내부적으로 `Object.is`로 값 변화를 비교함. `areEqual(a, b)`가 `false`여도 `Object.is(a, b)`가 `true`면 갱신이 일어나지 않음

```ts
import { atomWithReducer } from 'jotai/utils'

export function atomWithCompare<Value>(
  initialValue: Value,
  areEqual: (prev: Value, next: Value) => boolean,
) {
  return atomWithReducer(initialValue, (prev: Value, next: Value) => {
    if (areEqual(prev, next)) {
      return prev
    }

    return next
  })
}
```

얕은 비교로 같은 갱신을 무시하는 atom 예다.

```tsx
import { CSSProperties } from 'react'

const styleAtom = atomWithCompare<CSSProperties>(
  { backgroundColor: 'blue' },
  shallowEquals,
)

const StylePreview = () => {
  const [styles, setStyles] = useAtom(styleAtom)

  return (
    <div>
      <div style={styles}>Style preview</div>

      {/* 두 번 눌러도 렌더는 한 번만 일어남 */}
      <button onClick={() => setStyles({ ...styles, backgroundColor: 'red' })}>
        Set background to red
      </button>

      {/* 두 번 눌러도 렌더는 한 번만 일어남 */}
      <button onClick={() => setStyles({ ...styles, fontSize: 32 })}>
        Enlarge font
      </button>
    </div>
  )
}
```

## 레시피: atomWithRefresh

> 원문: https://jotai.org/docs/recipes/atom-with-refresh

`atomWithRefresh`는 v2.7.0부터 `jotai/utils`에서 제공된다. 내용은 01 파일의 Resettable 절에 있다.

## 레시피: atomWithRefreshAndDefault

> 원문: https://jotai.org/docs/recipes/atom-with-refresh-and-default

`atomWithDefault`의 또 다른 구현이다.

### atomWithDefault 동작 되짚기

`count2Atom = atomWithDefault((get) => get(count1Atom) * 2)`에서 생성된 atom을 갱신하면 두 atom의 관계가 끊어진다.

1. "increment count1"을 누르면 count1은 2, count2는 4
2. "increment count2"를 누르면 count1은 2, count2는 5(관계가 끊어짐)

- 이후 "increment count1"을 눌러도 count1만 증가함
- `count2Atom`을 리셋해도 이 의존 관계는 다시 돌아오지 않음(원문 서술 기준)

### 동기

- 관계가 끊긴 뒤 리셋하면 관계가 회복되어야 하는 경우
- 원본 atom 갱신을 기준으로 파생 atom이 리셋되어야 하는 경우
- 모든 파생 atom을 리셋하되 최대한 단순하게 조작하고 싶은 경우

이런 경우 `atomWithDefault` 대신 새로 고칠 수 있는 atom을 선언적으로 만드는 함수를 쓴다.

```js
const refreshCountAtom = atom(0)

const baseDataAtom = atom(1) // 원본 데이터, 예: count1Atom

const dataAtom = atom(
  (get) => {
    get(refreshCountAtom) // atomWithRefresh에서 도입한 방식
    return get(baseDataAtom)
  },
  (get, set, update) => {
    set(baseDataAtom, update)
  },
)

const atomWithRefreshAndDefault = (refreshAtom, getDefault) => {
  const overwrittenAtom = atom(null)
  return atom(
    (get) => {
      const lastState = get(overwrittenAtom)
      if (lastState && lastState.refresh === get(refreshAtom)) {
        return lastState.value
      }
      return getDefault(get)
    },
    (get, set, update) => {
      set(overwrittenAtom, { refresh: get(refreshAtom), value: update })
    },
  )
}

// atomWithDefault((get) => get(count1Atom) * 2)의 대안
const refreshableAtom = atomWithRefreshAndDefault(
  refreshCountAtom,
  (get) => get(dataAtom) * 2,
)

// atom 하나만 갱신해서 리셋할 수 있음
const resetRootAtom = atom(null, (get, set) => {
  set(refreshCountAtom, get(refreshCountAtom) + 1)
})
```

- 덮어쓴 값을 그때의 refresh 카운트와 함께 저장하고, 카운트가 바뀌면 덮어쓴 값을 버리고 기본값 계산으로 돌아감

## 레시피: atomWithListeners

> 원문: https://jotai.org/docs/recipes/atom-with-listeners

atom과 훅을 함께 만든다. 훅에 콜백을 넘겨 리스너를 추가하면 atom 값이 set될 때마다 콜백이 호출된다. 컴포넌트가 상태 변화마다 리렌더링하지 않으면서 atom 변화를 들을 수 있다.

```ts
import { useEffect } from 'react'
import {
  atom,
  useAtom,
  useSetAtom,
  Getter,
  Setter,
  SetStateAction,
} from 'jotai'

type Callback<Value> = (
  get: Getter,
  set: Setter,
  newVal: Value,
  prevVal: Value,
) => void

export function atomWithListeners<Value>(initialValue: Value) {
  const baseAtom = atom(initialValue)
  const listenersAtom = atom<Callback<Value>[]>([])
  const anAtom = atom(
    (get) => get(baseAtom),
    (get, set, arg: SetStateAction<Value>) => {
      const prevVal = get(baseAtom)
      set(baseAtom, arg)
      const newVal = get(baseAtom)
      get(listenersAtom).forEach((callback) => {
        callback(get, set, newVal, prevVal)
      })
    },
  )
  const useListener = (callback: Callback<Value>) => {
    const setListeners = useSetAtom(listenersAtom)
    useEffect(() => {
      setListeners((prev) => [...prev, callback])
      return () =>
        setListeners((prev) => {
          const index = prev.indexOf(callback)
          return [...prev.slice(0, index), ...prev.slice(index + 1)]
        })
    }, [setListeners, callback])
  }
  return [anAtom, useListener] as const
}
```

```tsx
const [countAtom, useCountListener] = atomWithListeners(0)

function EvenCounter() {
  const [evenCount, setEvenCount] = useAtom(countAtom)

  useCountListener(
    useCallback(
      (get, set, newVal, prevVal) => {
        // countAtom이 set될 때마다 새 값이 짝수인지 확인하고, 짝수면 evenCount를 증가시킴
        if (newVal % 2 === 0) {
          setEvenCount((c) => c + 1)
        }
      },
      [setEvenCount],
    ),
  )

  return <>Count was set to an even number {evenCount} times.</>
}
```

## 레시피: atomWithBroadcast

> 원문: https://jotai.org/docs/recipes/atom-with-broadcast

브라우저 탭과 프레임 사이에 공유되는 atom을 만든다. `atomWithStorage`와 비슷하지만 초기화에 제약이 있다. localStorage 없이 상태끼리 상호작용하게 할 때 유용하다.

- BroadcastChannel API로 같은 origin의 창, 탭, 프레임, 컴포넌트, iframe, 워커 사이에 기본 통신을 할 수 있음
- MDN 문서에 따르면 BroadcastChannel은 초기화 중 메시지 수신을 지원하지 않음. 이 기능이 필요하면 localStorage 같은 옵션을 추가해야 함

```tsx
import { atom, SetStateAction } from 'jotai'

export function atomWithBroadcast<Value>(key: string, initialValue: Value) {
  const baseAtom = atom(initialValue)
  const listeners = new Set<(event: MessageEvent<any>) => void>()
  const channel = new BroadcastChannel(key)
  channel.onmessage = (event) => {
    listeners.forEach((l) => l(event))
  }

  const broadcastAtom = atom(
    (get) => get(baseAtom),
    (get, set, update: { isEvent: boolean; value: SetStateAction<Value> }) => {
      set(baseAtom, update.value)

      if (!update.isEvent) {
        channel.postMessage(get(baseAtom))
      }
    },
  )
  broadcastAtom.onMount = (setAtom) => {
    const listener = (event: MessageEvent<any>) => {
      setAtom({ isEvent: true, value: event.data })
    }
    listeners.add(listener)
    return () => {
      listeners.delete(listener)
    }
  }
  const returnedAtom = atom(
    (get) => get(broadcastAtom),
    (_get, set, update: SetStateAction<Value>) => {
      set(broadcastAtom, { isEvent: false, value: update })
    },
  )
  return returnedAtom
}

const broadAtom = atomWithBroadcast('count', 0)

const ListOfThings = () => {
  const [count, setCount] = useAtom(broadAtom)

  return (
    <div>
      {count}
      <button onClick={() => setCount(count + 1)}>+1</button>
    </div>
  )
}
```

- `isEvent` 플래그로 다른 탭에서 온 메시지(`true`)와 로컬 갱신(`false`)을 구분해, 받은 메시지를 다시 방송하는 루프를 막음

## 레시피: atomWithDebounce

> 원문: https://jotai.org/docs/recipes/atom-with-debounce

상태 set을 디바운스하는 atom을 만든다. 검색 입력처럼 키 입력마다 액션을 실행하지 않고, 일정 시간 기다린 뒤 파생 atom의 함수를 한 번만 호출하고 싶을 때 유용하다.

```tsx
import { atom, SetStateAction } from 'jotai'

export default function atomWithDebounce<T>(
  initialValue: T,
  delayMilliseconds = 500,
  shouldDebounceOnReset = false,
) {
  const prevTimeoutAtom = atom<ReturnType<typeof setTimeout> | undefined>(
    undefined,
  )

  // currentValueAtom으로 직접 set하면 currentValueAtom과 debouncedValueAtom 사이에
  // 불일치가 생길 수 있으므로 export하지 않음
  const _currentValueAtom = atom(initialValue)
  const isDebouncingAtom = atom(false)

  const debouncedValueAtom = atom(
    initialValue,
    (get, set, update: SetStateAction<T>) => {
      clearTimeout(get(prevTimeoutAtom))

      const prevValue = get(_currentValueAtom)
      const nextValue =
        typeof update === 'function'
          ? (update as (prev: T) => T)(prevValue)
          : update

      const onDebounceStart = () => {
        set(_currentValueAtom, nextValue)
        set(isDebouncingAtom, true)
      }

      const onDebounceEnd = () => {
        set(debouncedValueAtom, nextValue)
        set(isDebouncingAtom, false)
      }

      onDebounceStart()

      if (!shouldDebounceOnReset && nextValue === initialValue) {
        onDebounceEnd()
        return
      }

      const nextTimeoutId = setTimeout(() => {
        onDebounceEnd()
      }, delayMilliseconds)

      // 필요할 때 지울 수 있도록 이전 timeout 저장
      set(prevTimeoutAtom, nextTimeoutId)
    },
  )

  // 필요할 때 timeout을 지우는 setter
  const clearTimeoutAtom = atom(null, (get, set, _arg) => {
    clearTimeout(get(prevTimeoutAtom))
    set(isDebouncingAtom, false)
  })

  return {
    currentValueAtom: atom((get) => get(_currentValueAtom)),
    isDebouncingAtom,
    clearTimeoutAtom,
    debouncedValueAtom,
  }
}
```

| 반환 atom | 역할 |
| --- | --- |
| `currentValueAtom` | 입력 즉시 반영되는 현재 값(읽기 전용) |
| `debouncedValueAtom` | 지연 후 반영되는 값. 입력은 이 atom에 set함 |
| `isDebouncingAtom` | 디바운스 대기 중인지 여부 |
| `clearTimeoutAtom` | 예약된 반영을 취소 |

- `shouldDebounceOnReset`이 `false`(기본)면 초기값으로 되돌리는 갱신은 지연 없이 즉시 반영됨

### 디바운스와 비동기 작업

`clearTimeoutAtom`으로 timeout을 지우면 `debouncedValueAtom`으로의 예약된 반영은 취소되지만 이미 시작된 비동기 작업은 취소되지 않는다.

- 비동기 파생 atom은 `options.signal`을 `fetch`에 넘겨, 그 atom이 재계산될 때 요청이 abort되게 함
- 그 atom이 `debouncedValueAtom`만 읽는다면 새 키 입력이 곧바로 atom을 무효화하지는 않음. 의존성은 디바운스된 값이 반영될 때(또는 리셋으로 즉시 반영될 때) 바뀜
- 텍스트가 바뀌는 즉시 결과가 무효가 되어야 한다면 현재 입력과 디바운스된 요청 값을 따로 추적해야 함

### 주의

이 atom은 React 18의 `useTransition`, `useDeferredValue` 같은 동시성 기능과 목적이 다르다. 그 기능들의 주목적은 비싼 갱신 때문에 페이지 상호작용이 막히지 않게 하는 것이다. 자세한 차이는 reactwg/react-18 discussion #41의 "How is it different from setTimeout?" 절에 있다.

- 원문 예제는 `<SearchInput>`에서 포켓몬 이름을 입력할 때 글자마다 요청하지 않고 `delayMilliseconds`가 지난 뒤에만 `debouncedValueAtom` 기반 파생 atom으로 요청해 백엔드 요청 수를 줄임

## 레시피: useReducerAtom

> 원문: https://jotai.org/docs/recipes/use-reducer-atom

primitive atom에 reducer를 적용하는 커스텀 훅이다. 갱신 동작을 일시적으로 바꾸고 싶을 때 유용하다. atom 수준의 해법은 `atomWithReducer`다. v3에서 `jotai/utils`의 `useReducerAtom`이 제거되었으므로 이 레시피를 프로젝트에 둔다.

```ts
import { useCallback } from 'react'
import { useAtom } from 'jotai'
import type { PrimitiveAtom } from 'jotai'

export function useReducerAtom<Value, Action>(
  anAtom: PrimitiveAtom<Value>,
  reducer: (v: Value, a: Action) => Value,
) {
  const [state, setState] = useAtom(anAtom)
  const dispatch = useCallback(
    (action: Action) => setState((prev) => reducer(prev, action)),
    [setState, reducer],
  )
  return [state, dispatch] as const
}
```

```tsx
import { atom } from 'jotai'

const countReducer = (prev, action) => {
  if (action.type === 'inc') return prev + 1
  if (action.type === 'dec') return prev - 1
  throw new Error('unknown action type')
}

const countAtom = atom(0)

const Counter = () => {
  const [count, dispatch] = useReducerAtom(countAtom, countReducer)
  return (
    <div>
      {count}
      <button onClick={() => dispatch({ type: 'inc' })}>+1</button>
      <button onClick={() => dispatch({ type: 'dec' })}>-1</button>
    </div>
  )
}
```

- `reducer`가 렌더마다 새로 만들어지면 `dispatch`도 매번 바뀌므로 reducer는 컴포넌트 밖에 정의함
