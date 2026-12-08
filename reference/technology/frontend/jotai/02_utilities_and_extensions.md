# Jotai 유틸리티, 확장, 도구

`jotai/utils` 번들의 유틸리티와 공식 확장 패키지, 커뮤니티 패키지, 개발 도구를 정리한다. v3에서 유틸리티 구성이 일부 바뀌었으므로 먼저 현재 `jotai/utils`가 내보내는 API를 정리하면 다음과 같다.

| 구분 | API |
| --- | --- |
| atom 생성(`jotai/vanilla/utils`) | `atomWithStorage`, `createJSONStorage`, `unstable_withStorageValidator`, `atomWithObservable`, `unwrap`, `atomWithLazy`, `atomWithReset`, `RESET`, `atomWithDefault`, `atomWithRefresh`, `atomWithReducer`, `selectAtom`, `splitAtom`, `freezeAtom` |
| 훅(`jotai/react/utils`) | `useHydrateAtoms`, `useResetAtom`, `useAtomCallback` |
| v3에서 제거 | `atomFamily`(`jotai-family`로 이동), `loadable`(`unwrap`으로 대체), `useReducerAtom`(레시피로 대체), `freezeAtomCreator`, `jotai/babel`(`jotai-babel`로 이동) |

`selectAtom`, `splitAtom`, `atomWithReducer`, `useAtomCallback`과 Redux·Relay·Valtio·Zustand 확장 문서는 사이트 내비게이션에서 숨겨진(`published: false`) 상태지만 URL로는 접근할 수 있고 API도 그대로 제공된다.

## Storage

> 원문: https://jotai.org/docs/utilities/storage

### atomWithStorage

React에서는 `localStorage`나 `sessionStorage`, React Native에서는 `AsyncStorage`에 값을 영속화하는 atom을 만든다.

```tsx
import { useAtom } from 'jotai'
import { atomWithStorage } from 'jotai/utils'

const darkModeAtom = atomWithStorage('darkMode', false)

const Page = () => {
  const [darkMode, setDarkMode] = useAtom(darkModeAtom)

  return (
    <>
      <h1>Welcome to {darkMode ? 'dark' : 'light'} mode!</h1>
      <button onClick={() => setDarkMode(!darkMode)}>toggle theme</button>
    </>
  )
}
```

### 파라미터

| 파라미터 | 필수 | 설명 |
| --- | --- | --- |
| `key` | 필수 | 스토리지와 동기화할 때 쓰는 고유 문자열 키 |
| `initialValue` | 필수 | atom의 초기값 |
| `storage` | 선택 | 아래 메서드를 가진 객체 |
| `options` | 선택 | 아래 속성을 가진 객체 |

- `storage` 객체의 메서드
  - `getItem(key, initialValue)` (필수): 스토리지에서 값을 읽고, 없으면 `initialValue`로 폴백함
  - `setItem(key, value)` (필수): 스토리지에 값을 저장함
  - `removeItem(key)` (필수): 스토리지에서 항목을 삭제함
  - `subscribe(key, callback, initialValue)` (선택): 외부 스토리지 변경을 구독함
- `options` 객체의 속성
  - `getOnInit` (선택, 기본값 `false`): 초기화 시점에 스토리지에서 값을 읽을지 여부. SPA에서 `getOnInit`이 없거나 `false`면 초기화 시 저장된 값이 아니라 항상 초기값을 받음. 저장된 값이 우선이면 `true`로 설정함
- `storage`를 지정하지 않으면 기본 구현은 `localStorage`를 쓰고, `JSON.stringify()`/`JSON.parse()`로 직렬화하며, 탭 간 동기화를 위해 `storage` 이벤트를 구독함

### createJSONStorage

`JSON.stringify()`/`JSON.parse()`를 쓰는 커스텀 스토리지를 만드는 유틸이다.

```ts
const storage = createJSONStorage(
  // getStringStorage
  () => window.localStorage, // 또는 window.sessionStorage, asyncStorage 등
  // options (선택)
  {
    reviver, // JSON.parse의 reviver 옵션
    replacer, // JSON.stringify의 replacer 옵션
  },
)
```

- `JSON.parse`는 타입 안전하지 않으므로, 임의 타입을 받아들일 수 없다면 프로덕션 앱에서는 검증이 필요함

### 서버 사이드 렌더링

Next.js나 Waku처럼 서버에서 렌더링하는 환경에서는 atom이 쓰는 스토리지가 서버에서 안전하게 `undefined`를 반환해야 한다. 예를 들어 Next.js 정적 export에서 `sessionStorage`를 쓸 때는 가드가 있는 `createJSONStorage` getter를 쓴다.

```ts
import { atomWithStorage, createJSONStorage } from 'jotai/utils'

const storage = createJSONStorage(() =>
  typeof window !== 'undefined' ? window.sessionStorage : undefined,
)
const someAtom = atomWithStorage('some-key', someInitialValue, storage)
```

저장된 atom 값에 의존하는 JSX(예: `className`, `style` prop)는 서버에서 렌더링될 때 `initialValue`를 쓴다. 서버에는 `localStorage`와 `sessionStorage`가 없기 때문이다. 그래서 사용자의 저장값이 `initialValue`와 다르면 브라우저로 내려간 HTML과 React가 하이드레이션 중에 기대하는 결과가 어긋난다.

- 권장 해결책: 저장값에 의존하는 콘텐츠를 하이드레이션 이후에만 렌더링하는 `<ClientOnly>` 래퍼로 감싸 클라이언트에서만 렌더링함
- 다른 방법도 가능하지만 `initialValue`에서 저장값으로 바뀌며 잠깐 깜빡임(flicker)이 생겨 사용자 경험이 나빠짐

### 스토리지에서 항목 삭제

`atomWithStorage`로 만든 atom은 쓰기 시 `RESET` 심볼을 받으면 스토리지에서 항목을 삭제한다.

```tsx
import { useAtom } from 'jotai'
import { atomWithStorage, RESET } from 'jotai/utils'

const textAtom = atomWithStorage('text', 'hello')

const TextBox = () => {
  const [text, setText] = useAtom(textAtom)

  return (
    <>
      <input value={text} onChange={(e) => setText(e.target.value)} />
      <button onClick={() => setText(RESET)}>Reset (to 'hello')</button>
    </>
  )
}
```

이전 값에 따라 조건부로 초기화할 수도 있다. 아래 예는 이전 값이 `true`일 때 `visible` 키를 지운다.

```tsx
import { useAtom } from 'jotai'
import { atomWithStorage, RESET } from 'jotai/utils'

const isVisibleAtom = atomWithStorage('visible', false)

const TextBox = () => {
  const [isVisible, setIsVisible] = useAtom(isVisibleAtom)

  return (
    <>
      {isVisible && <h1>Header is visible!</h1>}
      <button onClick={() => setIsVisible((prev) => (prev ? RESET : true))}>
        Toggle visible
      </button>
    </>
  )
}
```

### React Native 구현

`getItem`, `setItem`, `removeItem`을 구현한 라이브러리면 무엇이든 쓸 수 있다. 커뮤니티의 AsyncStorage를 쓰는 예는 다음과 같다.

```ts
import { atomWithStorage, createJSONStorage } from 'jotai/utils'
import AsyncStorage from '@react-native-async-storage/async-storage'

const storage = createJSONStorage(() => AsyncStorage)
const content = {} // JSON 직렬화 가능한 무엇이든
const storedAtom = atomWithStorage('stored-key', content, storage)
```

초기화 시 기본값 대신 저장된 값을 바로 받고 싶으면 `getOnInit`을 `true`로 설정한다.

```tsx
// localStorage에 이미 { "symbol": "BTC_USDC" }가 있다고 가정

// getOnInit 없이(기본 동작)
const symbolAtom = atomWithStorage('symbol', 'SOL_USDC')
// 콘솔 출력:
// "symbol" SOL_USDC  (초기 렌더)
// "symbol" BTC_USDC  (스토리지 로드 후)

// getOnInit을 true로
const symbolAtom = atomWithStorage('symbol', 'SOL_USDC', undefined, {
  getOnInit: true,
})
// 콘솔 출력:
// "symbol" BTC_USDC  (저장값을 바로 받음)
```

#### AsyncStorage 사용 시 주의 (v2.2.0부터)

AsyncStorage처럼 비동기 스토리지를 쓰면 atom 값도 비동기가 된다. 현재 값을 참조해 갱신할 때는 `await`해야 한다.

```tsx
const countAtom = atomWithStorage('count-key', 0, anyAsyncStorage)

const Component = () => {
  const [count, setCount] = useAtom(countAtom)
  const increment = () => {
    setCount(async (promiseOrValue) => (await promiseOrValue) + 1)
  }
  // ...
}
```

### 저장값 검증

런타임 검증을 넣으려면 스토리지를 직접 구현해야 한다. 아래는 Zod로 `localStorage` 값을 검증하면서 탭 간 동기화도 유지하는 예다.

```ts
import { atomWithStorage } from 'jotai/utils'
import { z } from 'zod'

const myNumberSchema = z.number().int().nonnegative()

const storedNumberAtom = atomWithStorage('my-number', 0, {
  getItem(key, initialValue) {
    const storedValue = localStorage.getItem(key)
    try {
      return myNumberSchema.parse(JSON.parse(storedValue ?? ''))
    } catch {
      return initialValue
    }
  },
  setItem(key, value) {
    localStorage.setItem(key, JSON.stringify(value))
  },
  removeItem(key) {
    localStorage.removeItem(key)
  },
  subscribe(key, callback, initialValue) {
    if (
      typeof window === 'undefined' ||
      typeof window.addEventListener === 'undefined'
    ) {
      return
    }
    const handler = (e) => {
      if (e.storageArea === localStorage && e.key === key) {
        let newValue
        try {
          newValue = myNumberSchema.parse(JSON.parse(e.newValue ?? ''))
        } catch {
          newValue = initialValue
        }
        callback(newValue)
      }
    }
    window.addEventListener('storage', handler)
    return () => window.removeEventListener('storage', handler)
  },
})
```

`unstable_withStorageValidator`를 쓰면 같은 내용을 간단히 쓸 수 있다.

```ts
import {
  atomWithStorage,
  createJSONStorage,
  unstable_withStorageValidator as withStorageValidator,
} from 'jotai/utils'
import { z } from 'zod'

const myNumberSchema = z.number().int().nonnegative()
const isMyNumber = (v) => myNumberSchema.safeParse(v).success

const storedNumberAtom = atomWithStorage(
  'my-number',
  0,
  withStorageValidator(isMyNumber)(createJSONStorage()),
)
```

## SSR

> 원문: https://jotai.org/docs/utilities/ssr

### useHydrateAtoms

```tsx
import { atom, useAtom } from 'jotai'
import { useHydrateAtoms } from 'jotai/utils'

const countAtom = atom(0)
const CounterPage = ({ countFromServer }) => {
  useHydrateAtoms([[countAtom, countFromServer]])
  const [count] = useAtom(countAtom)
  // count는 0이 아니라 countFromServer 값임
}
```

주된 용도는 Next.js 같은 SSR 앱이다. 서버에서 가져온 초기값을 props로 컴포넌트에 넘겨 atom을 채운다. 이름 때문에 서버 전용으로 오해하기 쉽지만 이 훅은 클라이언트 코드용이며 `'use client'` 지시어와 함께 써야 한다.

```ts
// 정의
function useHydrateAtoms(
  values: Iterable<readonly [Atom<unknown>, unknown]>,
  options?: { store?: Store },
): void
```

- `[atom, value]` 튜플의 iterable과 선택적 옵션을 받음

```ts
// 배열로 넘기면서 store 지정
useHydrateAtoms(
  [
    [countAtom, 42],
    [frameworkAtom, 'Next.js'],
  ],
  { store: myStore },
)
// 또는 Map으로
useHydrateAtoms(new Map([[count, 42]]))
```

- atom은 스토어당 한 번만 하이드레이션됨. 리렌더링 중 초기값이 바뀌어도 atom 값은 갱신되지 않음
- 이미 하이드레이션된 atom을 다시 하이드레이션해야 하는 특수한 경우에는 `dangerouslyForceHydrate: true`를 넘김. 동시성 렌더링에서 잘못 동작할 수 있음

```ts
useHydrateAtoms(
  [
    [countAtom, 42],
    [frameworkAtom, 'Next.js'],
  ],
  {
    dangerouslyForceHydrate: true,
  },
)
```

- 여러 스토어에 하이드레이션하려면 `useHydrateAtoms`를 여러 번 호출함

```ts
useHydrateAtoms([
  [countAtom, 42],
  [frameworkAtom, 'Next.js'],
])
useHydrateAtoms(
  [
    [countAtom, 17],
    [frameworkAtom, 'Gatsby'],
  ],
  { store: myStore },
)
```

- TypeScript에서 target이 `ES5`면 튜플 타입을 유지하려고 배열에 `as const`가 필요할 수 있음

```ts
useHydrateAtoms([
  [countAtom, 42],
  [frameworkAtom, 'Next.js'],
] as const)
```

- 또는 `Map`으로 넘겨야 할 수 있음. 예제는 가이드의 "Initializing state on render"에 있음

## Async

> 원문: https://jotai.org/docs/utilities/async

모든 atom은 비동기 read와 비동기 write를 지원한다. 여기서는 비동기를 더 세밀하게 다루는 API를 설명한다.

### unwrap

비동기 atom을 동기 atom으로 바꿔, resolve된 값으로 다른 atom을 파생하기 쉽게 만든다. atom의 read 함수에서 `get`은 Promise를 resolve하지 않고 그대로 반환하므로 이 유틸이 유용하다.

- Promise가 pending인 동안 `undefined`나 지정한 fallback을 반환함. fallback은 이전에 resolve된 값을 쓸 수 있음
- 에러는 잡지 않고 atom을 읽을 때 던짐

```ts
function unwrap<Value, Args extends unknown[], Result>(
  anAtom: WritableAtom<Value, Args, Result>,
): WritableAtom<Awaited<Value> | undefined, Args, Result>

function unwrap<Value, Args extends unknown[], Result, PendingValue>(
  anAtom: WritableAtom<Value, Args, Result>,
  fallback: (prev?: Awaited<Value>) => PendingValue,
): WritableAtom<Awaited<Value> | PendingValue, Args, Result>

function unwrap<Value>(anAtom: Atom<Value>): Atom<Awaited<Value> | undefined>

function unwrap<Value, PendingValue>(
  anAtom: Atom<Value>,
  fallback: (prev?: Awaited<Value>) => PendingValue,
): Atom<Awaited<Value> | PendingValue>
```

```ts
import { atom } from 'jotai'
import { unwrap } from 'jotai/utils'

const countAtom = atom(0)
const delayedCountAtom = atom(async (get) => {
  await new Promise((r) => setTimeout(r, 500))
  return get(countAtom)
})
const unwrapped1Atom = unwrap(delayedCountAtom)
// pending 동안 값은 undefined
const unwrapped2Atom = unwrap(delayedCountAtom, (prev) => prev ?? 0)
// 처음에는 0이고, 이후 갱신 중에는 이전 값을 유지함
```

### atomWithObservable

RxJS(또는 유사 라이브러리)의 subject나 observable로 atom을 만든다. 값은 스트림이 마지막으로 방출한 값이다. 이 atom을 쓰려면 컴포넌트를 `<Suspense>`로 감싸야 한다.

```tsx
import { useAtom } from 'jotai'
import { atomWithObservable } from 'jotai/utils'
import { interval } from 'rxjs'
import { map } from 'rxjs/operators'

const counterSubject = interval(1000).pipe(map((i) => `#${i}`))
const counterAtom = atomWithObservable(() => counterSubject)

const Counter = () => {
  const [counter] = useAtom(counterAtom)
  return <div>count: {counter}</div>
}
```

두 번째 인자로 `{ initialValue }`를 넘기면 첫 값을 받기 전까지 suspend하지 않고 초기값을 보여 준다. 값이나 값을 반환하는 함수를 넘길 수 있다.

```ts
const counterAtom = atomWithObservable(() => counterSubject, {
  initialValue: 10,
})

const counterAtom2 = atomWithObservable(() => counterSubject, {
  initialValue: () => Math.random(),
})
```

### 관련 API

- `atomWithRefresh`: read 함수를 다시 평가해 데이터를 새로 고치거나 요청을 재시도함
- `useAtomValueRaw`: Promise를 resolve하지 않고 suspend 없이 atom 값을 읽음
- `useAtomValueRawSync`: `useAtomValueRaw`와 같지만 `useSyncExternalStore`로 tearing을 피함

### loadable (v3에서 제거)

`loadable`은 v3에서 `jotai/utils`에서 제거되었다.

- 로딩 중 fallback을 갖는 동기 atom이 필요하면 `unwrap`을 씀. 에러는 여전히 던져짐
- 컴포넌트에서 suspend 없이 비동기 atom 값을 읽으려면 `useAtomValueRaw`나 `useAtomValueRawSync`를 씀
- 기존 `loading`/`hasData`/`hasError` 상태 형태가 필요하면 v3 마이그레이션 가이드의 `unwrap` 기반 사용자 구현을 씀(03 파일 참고)

## Lazy

> 원문: https://jotai.org/docs/utilities/lazy

primitive atom의 초기값은 정의 시점에 결정되어야 한다. 초기값을 만드는 비용이 크거나 정의 시점에 값에 접근할 수 없다면, 스토어에서 처음 쓰일 때까지 초기화를 미루는 편이 좋다.

```tsx
const imageDataAtom = atom(initializeExpensiveImage()) // 1) 여기서 계산해야 함

function Home() {
  ...
}

function ImageEditor() {
  // 2) 이 라우트에서만 사용함
  const [imageData, setImageData] = useAtom(imageDataAtom)
  ...
}

function App() {
  return (
    <Router>
      <Route path="/" component={Home} />
      <Route path="/edit" component={ImageEditor} />
    </Router>
  )
}
```

### atomWithLazy

초기값을 스토어에서 처음 쓰일 때 계산하는 primitive atom을 만든다. 초기화 이후에는 일반 primitive atom처럼 쓰기도 가능하다.

```tsx
import { atomWithLazy } from 'jotai/utils'

// 초기화 함수를 넘김
const imageDataAtom = atomWithLazy(initializeExpensiveImage)

function ImageEditor() {
  // 사용자가 /edit로 갈 때만 초기화됨
  const [imageData, setImageData] = useAtom(imageDataAtom)
  ...
}
```

### 여러 스토어에서 쓰기

스토어는 각자 독립된 세계이므로 초기값은 스토어마다 정확히 한 번 다시 만들어진다(`jotai-scope`처럼 스토어를 더 작은 세계로 쪼개는 도구를 쓰면 예외).

```ts
type RGB = [number, number, number]

function randomRGB(): RGB {
  ...
}

const lift = (value: number) => ([r, g, b]: RGB) => {
  return [r + value, g + value, b + value]
}

const colorAtom = atomWithLazy(randomRGB)

let store = createStore()

console.log(store.get(colorAtom)) // [0, 36, 128]
store.set(colorAtom, lift(8))
console.log(store.get(colorAtom)) // [8, 44, 136]

// 로그아웃이나 앱 초기화 때 스토어를 다시 만드는 경우
store = createStore()

console.log(store.get(colorAtom)) // [255, 12, 46] -- 새 랜덤 색
```

- 원문 예제는 `lazyAtom(randomRGB)`라고 적혀 있지만 실제 export 이름은 `atomWithLazy`임

## Resettable

> 원문: https://jotai.org/docs/utilities/resettable

Jotai 코어는 리셋 가능한 atom을 지원하지 않지만 `jotai/utils`의 헬퍼로 만들 수 있다.

### atomWithReset

```ts
function atomWithReset<Value>(
  initialValue: Value,
): WritableAtom<Value, SetStateAction<Value> | typeof RESET>
```

`useResetAtom` 훅으로 `initialValue`로 되돌릴 수 있는 atom을 만든다. primitive atom과 똑같이 동작하면서 특수 값 `RESET`으로 set할 수도 있다.

```ts
import { atomWithReset } from 'jotai/utils'

const dollarsAtom = atomWithReset(0)
const todoListAtom = atomWithReset([
  { description: 'Add a todo', checked: false },
])
```

### RESET

```ts
const RESET: unique symbol
```

리셋 가능한 atom이 받는 특수 값이다. `atomWithReset`, `atomWithDefault`로 만든 atom이나, `RESET`을 받도록 작성한 `atom` 기반 쓰기 가능 atom이 받는다.

```tsx
import { atom, useSetAtom } from 'jotai'
import { atomWithReset, useResetAtom, RESET } from 'jotai/utils'

const dollarsAtom = atomWithReset(0)
const centsAtom = atom(
  (get) => get(dollarsAtom) * 100,
  (get, set, newValue: number | typeof RESET) =>
    set(dollarsAtom, newValue === RESET ? newValue : newValue / 100),
)

const ResetExample = () => {
  const setDollars = useSetAtom(dollarsAtom)
  const resetCents = useResetAtom(centsAtom)

  return (
    <>
      <button onClick={() => setDollars(RESET)}>Reset dollars</button>
      <button onClick={resetCents}>Reset cents</button>
    </>
  )
}
```

### useResetAtom

```ts
function useResetAtom<Value>(
  anAtom: WritableAtom<Value, typeof RESET>,
): () => void | Promise<void>
```

리셋 가능한 atom을 초기값으로 되돌리는 함수를 반환한다.

```tsx
import { useResetAtom } from 'jotai/utils'
import { todoListAtom } from './store'

const TodoResetButton = () => {
  const resetTodoList = useResetAtom(todoListAtom)
  return <button onClick={resetTodoList}>Reset</button>
}
```

### atomWithDefault

리셋 가능한 primitive atom을 만들되, 기본값을 정적 초기값 대신 read 함수로 지정한다.

```ts
import { atomWithDefault } from 'jotai/utils'

const count1Atom = atom(1)
const count2Atom = atomWithDefault((get) => get(count1Atom) * 2)
```

`atomWithDefault` atom은 원래 기본값으로 리셋할 수 있다.

```tsx
import { useAtom } from 'jotai'
import { atomWithDefault, useResetAtom, RESET } from 'jotai/utils'

const count1Atom = atom(1)
const count2Atom = atomWithDefault((get) => get(count1Atom) * 2)

const Counter = () => {
  const [count1, setCount1] = useAtom(count1Atom)
  const [count2, setCount2] = useAtom(count2Atom)
  const resetCount2 = useResetAtom(count2Atom)

  return (
    <>
      <div>
        count1: {count1}, count2: {count2}
      </div>
      <button onClick={() => setCount1((c) => c + 1)}>increment count1</button>
      <button onClick={() => setCount2((c) => c + 1)}>increment count2</button>
      <button onClick={() => resetCount2()}>Reset with useResetAtom</button>
      <button onClick={() => setCount2(RESET)}>Reset with RESET const</button>
    </>
  )
}
```

- `set`으로 값을 덮어쓰면 그 뒤로는 getter 함수가 쓰이지 않아 의존 atom이 바뀌어도 갱신되지 않음
- 리셋하면 덮어쓴 값을 버리고 원래 기본값(getter 결과)으로 돌아감

### atomWithRefresh

```ts
function atomWithRefresh<Value>(
  read: Read<Value, [], void>,
): WritableAtom<Value, [], void>
```

새로 고칠 수 있는 atom, 즉 read 함수를 강제로 다시 평가할 수 있는 atom을 만든다. 비동기 데이터를 새로 고치거나 "당겨서 새로 고침"을 구현할 때 유용하다. v2.7.0부터 `jotai/utils`에 들어 있다.

```ts
function atomWithRefresh<Value, Args extends unknown[], Result>(
  read: Read<Value, Args, Result>,
  write: Write<Value, Args, Result>,
): WritableAtom<Value, Args | [], Result | void>
```

- 인자 없이 `set`하면 새로 고침함
- 인자를 하나 이상 넘기면 write 함수를 호출함

```tsx
import { atomWithRefresh } from 'jotai/utils'

const postsAtom = atomWithRefresh((get) =>
  fetch('https://jsonplaceholder.typicode.com/posts').then((r) => r.json()),
)

const PostsList = () => {
  const [posts, refreshPosts] = useAtom(postsAtom)

  return (
    <div>
      <ul>
        {posts.map((post) => (
          <li key={post.id}>{post.title}</li>
        ))}
      </ul>
      {/* 버튼을 누르면 posts를 다시 가져옴 */}
      <button type="button" onClick={() => refreshPosts()}>
        Refresh posts
      </button>
    </div>
  )
}
```

## Family

> 원문: https://jotai.org/docs/utilities/family

### atomFamily

v3에서 `atomFamily`는 `jotai/utils`에서 제거되고 [`jotai-family`](https://github.com/jotaijs/jotai-family) 패키지로 옮겨졌다. API는 같으므로 import만 바꾸면 된다. 이 패키지는 계층형 atom 컬렉션을 위한 `atomTree`도 제공한다.

```bash
npm install jotai-family
```

```ts
import { atomFamily } from 'jotai-family'
```

```ts
atomFamily(initializeAtom, areEqual): (param) => Atom
```

`param`을 받아 atom을 반환하는 함수를 만든다. 이미 만든 atom이면 캐시에서 반환한다.

- `initializeAtom`은 어떤 종류의 atom이든 반환할 수 있음(`atom()`, `atomWithDefault()` 등)
- `areEqual`은 선택 인자로, 두 param이 같은지 비교함(기본값 `Object.is`)
- Recoil의 `atomFamily`/`selectorFamily`와 비슷하게 쓰려면 `areEqual`에 deepEqual 함수를 지정함

```ts
import { atom } from 'jotai'
import { atomFamily } from 'jotai-family'
import deepEqual from 'fast-deep-equal'

const fooFamily = atomFamily((param) => atom(param), deepEqual)
```

### TypeScript

family 타입은 `initializeAtom`에서 추론된다.

```ts
import type { PrimitiveAtom } from 'jotai'

/**
 * atom(id)는 PrimitiveAtom<number>를 반환하고
 * PrimitiveAtom<number>는 WritableAtom<number, SetStateAction<number>>임
 */
const myFamily = atomFamily((id: number) => atom(id))
```

제네릭으로 param 타입과 atom 타입을 명시할 수도 있다.

```ts
atomFamily<Param, AtomType extends Atom<unknown>>(
  initializeAtom: (param: Param) => AtomType,
  areEqual?: (a: Param, b: Param) => boolean
): AtomFamily<Param, AtomType>
```

```ts
import { atom } from 'jotai'
import type { PrimitiveAtom } from 'jotai'
import { atomFamily } from 'jotai-family'

const myFamily = atomFamily<number, PrimitiveAtom<number>>((id: number) =>
  atom(id),
)
```

### API 메서드

| 메서드 | 설명 |
| --- | --- |
| `myFamily(param)` | param에 해당하는 atom을 반환. 이미 있으면 캐시에서 반환 |
| `myFamily.getParams()` | 캐시에 있는 모든 param의 iterable 반환 |
| `myFamily.remove(param)` | 특정 param을 캐시에서 제거 |
| `myFamily.setShouldRemove(shouldRemove)` | 제거 판정 함수 등록. 등록 즉시 실행되고, 캐시에서 atom을 꺼낼 때마다 실행됨 |
| `myFamily.unstable_listen(callback)` | atom 생성·제거 시 호출되는 리스너 등록. 정리 함수 반환(불안정 API) |

```ts
const todoFamily = atomFamily((name) => atom(name))

todoFamily('foo')
todoFamily('bar')
for (const param of todoFamily.getParams()) {
  console.log(param) // 'foo', 'bar'
}

todoFamily.remove('foo')

// 1시간보다 오래된 atom 제거
todoFamily.setShouldRemove((createdAt, param) => {
  return Date.now() - createdAt > 60 * 60 * 1000
})

const cleanup = todoFamily.unstable_listen((event) => {
  console.log(event.type) // 'CREATE' 또는 'REMOVE'
  console.log(event.param)
  console.log(event.atom)
})
cleanup()
```

- `shouldRemove`는 `createdAt`(밀리초)과 `param`을 받아 불리언을 반환함
- `setShouldRemove(null)`로 등록한 함수를 해제함

### 주의: 메모리 누수

내부적으로 atomFamily는 param을 키로, atom config를 값으로 갖는 Map일 뿐이다. 사용하지 않는 param을 명시적으로 제거하지 않으면 메모리 누수가 생기고, param 수가 무한하면 치명적이다. `remove`나 `setShouldRemove`로 메모리를 관리해야 한다.

### 예제

```ts
import { atom } from 'jotai'
import { atomFamily } from 'jotai-family'

const todoFamily = atomFamily((name) => atom(name))

todoFamily('foo')
// 새 atom('foo')를 만들거나, 이미 있으면 그것을 반환
```

```ts
const todoFamily = atomFamily((name) =>
  atom(
    (get) => get(todosAtom)[name],
    (get, set, arg) => {
      const prev = get(todosAtom)
      set(todosAtom, { ...prev, [name]: { ...prev[name], ...arg } })
    },
  ),
)
```

```ts
const todoFamily = atomFamily(
  ({ id, name }) => atom({ name }),
  (a, b) => a.id === b.id,
)
```

## Select

> 원문: https://jotai.org/docs/utilities/select

### selectAtom

이름과 달리 `selectAtom`은 탈출구(escape hatch)로 제공된다. 이것을 쓰면 100% 순수한 atom 모델이 아니게 되므로, 파생 atom을 우선 쓰고 `equalityFn`이나 `prevSlice`가 꼭 필요할 때만 쓴다.

```ts
function selectAtom<Value, Slice>(
  anAtom: Atom<Value>,
  selector: (v: Value, prevSlice?: Slice) => Slice,
  equalityFn: (a: Slice, b: Slice) => boolean = Object.is,
): Atom<Slice>
```

- 원본 atom 값에 `selector`를 적용한 파생 atom을 만듦
- 원본 atom이 바뀔 때마다 selector가 실행되고, `equalityFn`이 값이 바뀌었다고 판단할 때만 파생 atom이 갱신됨
- 기본 `equalityFn`은 참조 동일성이며, 필요하면 deep-equal 함수로 파생값을 안정화함

```ts
const defaultPerson = {
  name: {
    first: 'Jane',
    last: 'Doe',
  },
  birth: {
    year: 2000,
    month: 'Jan',
    day: 1,
    time: {
      hour: 1,
      minute: 1,
    },
  },
}

// 원본 atom
const personAtom = atom(defaultPerson)

// person.name을 추적. name.first나 name.last가 실제로 바뀌지 않아도
// person.name 객체가 바뀌면 갱신됨
const nameAtom = selectAtom(personAtom, (person) => person.name)

// person.birth를 추적. year, month, day, hour, minute이 바뀔 때 갱신됨
// deepEquals를 쓰므로 같은 데이터를 가진 새 객체로 교체되어도(예: DB에서 다시 읽은 경우) 갱신되지 않음
const birthAtom = selectAtom(personAtom, (person) => person.birth, deepEquals)
```

### 안정적인 참조 유지

렌더 사이클에서 `useAtom`을 쓸 때 무한 루프를 막으려면 atom 참조가 안정적이어야 한다. `selectAtom`은 기반 atom과 selector 둘 다 안정적이어야 한다.

```tsx
const [value] = useAtom(selectAtom(atom(0), (val) => val)) // 무한 루프 발생
```

```tsx
const baseAtom = atom(0) // 안정적
const baseSelector = (v) => v // 안정적

const Component = () => {
  // 해법 1: 결과 atom 전체를 useMemo로 메모이제이션
  const [value] = useAtom(useMemo(() => selectAtom(baseAtom, (v) => v), []))

  // 해법 2: 인라인 콜백을 useCallback으로 메모이제이션
  const [value] = useAtom(
    selectAtom(
      baseAtom,
      useCallback((v) => v, []),
    ),
  )

  // 해법 3: 이미 모든 조건을 만족함
  const [value] = useAtom(selectAtom(baseAtom, baseSelector))
}
```

## Split

> 원문: https://jotai.org/docs/utilities/split

### splitAtom

리스트의 각 요소마다 atom이 필요할 때 쓴다. 리스트를 담은 읽기·쓰기 atom을 받아, 원래 리스트의 각 항목에 대응하는 atom들의 리스트를 담은 atom을 반환한다.

```ts
type SplitAtom = <Item, Key>(
  arrayAtom: PrimitiveAtom<Array<Item>>,
  keyExtractor?: (item: Item) => Key
): Atom<Array<PrimitiveAtom<Item>>>
```

- 반환된 atom은 write 방향으로 dispatch 함수를 가짐(v1.6.4부터). `remove`, `insert`, `move` 같은 액션으로 원본 atom을 수정할 수 있음
- 두 번째 인자로 `keyExtractor`를 넘겨 안정성과 성능을 높일 수 있음
- 원본 배열 atom이 쓰기 가능하면 반환된 항목 atom도 쓰기 가능하고, 읽기 전용이면 항목 atom도 읽기 전용임
- 동기 atom만 받으므로 비동기 배열 atom은 `unwrap`한 뒤 넘겨야 함

```ts
export function splitAtom<Item, Key>(
  arrAtom: WritableAtom<Item[], [Item[]], void> | Atom<Item[]>,
  keyExtractor?: (item: Item) => Key,
)
```

`keyExtractor` 고려 사항은 다음과 같다.

- React 렌더 루프 안에서 `splitAtom`을 쓰면 `keyExtractor`는 객체 동일성(얕은 동일성)을 유지하는 안정적인 함수여야 함. 렌더 루프 밖에서는 해당 없음
- `keyExtractor`를 주면 출력 atom이 더 안정적이 되어 메모이제이션 캐시 적중률이 높아지고, 원본 배열의 인덱스 이동 때문에 하위 atom이 다시 만들어지는 것을 막음
- 추출한 키가 배열 항목마다 고유함이 보장될 때만 쓰는 선택적 최적화임

```tsx
import { Provider, atom, useAtom, PrimitiveAtom } from 'jotai'
import { splitAtom } from 'jotai/utils'

const initialState = [
  {
    task: 'help the town',
    done: false,
  },
  {
    task: 'feed the dragon',
    done: false,
  },
]

const todosAtom = atom(initialState)
const todoAtomsAtom = splitAtom(todosAtom)

type TodoType = (typeof initialState)[number]

const TodoItem = ({
  todoAtom,
  remove,
}: {
  todoAtom: PrimitiveAtom<TodoType>
  remove: () => void
}) => {
  const [todo, setTodo] = useAtom(todoAtom)
  return (
    <div>
      <input
        value={todo.task}
        onChange={(e) => {
          setTodo((oldValue) => ({ ...oldValue, task: e.target.value }))
        }}
      />
      <input
        type="checkbox"
        checked={todo.done}
        onChange={() => {
          setTodo((oldValue) => ({ ...oldValue, done: !oldValue.done }))
        }}
      />
      <button onClick={remove}>remove</button>
    </div>
  )
}

const TodoList = () => {
  const [todoAtoms, dispatch] = useAtom(todoAtomsAtom)
  return (
    <ul>
      {todoAtoms.map((todoAtom) => (
        <TodoItem
          todoAtom={todoAtom}
          remove={() => dispatch({ type: 'remove', atom: todoAtom })}
        />
      ))}
    </ul>
  )
}

const App = () => (
  <Provider>
    <TodoList />
  </Provider>
)

export default App
```

- 각 항목을 개별적으로 수정하면서도 전체 리스트 atom을 유지할 수 있음

## Reducer

> 원문: https://jotai.org/docs/utilities/reducer

### atomWithReducer

reducer로 갱신하는 atom을 만든다. setter에 넘긴 값이 action이 되어 reducer를 거친다.

```ts
import { atomWithReducer } from 'jotai/utils'

const countReducer = (prev, action) => {
  if (action.type === 'inc') return prev + 1
  if (action.type === 'dec') return prev - 1
  throw new Error('unknown action type')
}

const countReducerAtom = atomWithReducer(0, countReducer)
```

- 컴포넌트에서 reducer를 적용하려면 `useReducerAtom` 레시피로 커스텀 훅을 정의함. `useReducerAtom` 훅은 v3에서 `jotai/utils`에서 제거됨

## Callback

> 원문: https://jotai.org/docs/utilities/callback

### useAtomCallback

```ts
useAtomCallback<Result, Args extends unknown[]>(
  callback: (get: Getter, set: Setter, ...arg: Args) => Result,
  options?: Options
): (...args: Args) => Result
```

atom과 명령형으로 상호작용하기 위한 훅이다. atom의 write 함수처럼 동작하는 콜백을 받아, 호출하면 그 결과를 반환하는 함수를 돌려준다. 넘기는 콜백은 안정적이어야 하므로 `useCallback`으로 감싼다.

```tsx
import { useEffect, useState, useCallback } from 'react'
import { Provider, atom, useAtom } from 'jotai'
import { useAtomCallback } from 'jotai/utils'

const countAtom = atom(0)

const Counter = () => {
  const [count, setCount] = useAtom(countAtom)
  return (
    <>
      {count} <button onClick={() => setCount((c) => c + 1)}>+1</button>
    </>
  )
}

const Monitor = () => {
  const [count, setCount] = useState(0)
  const readCount = useAtomCallback(
    useCallback((get) => {
      const currCount = get(countAtom)
      setCount(currCount)
      return currCount
    }, []),
  )
  useEffect(() => {
    const timer = setInterval(async () => {
      console.log(readCount())
    }, 1000)
    return () => {
      clearInterval(timer)
    }
  }, [readCount])
  return <div>current count: {count}</div>
}
```

- `useAtomCallback`은 atom을 구독하지 않으므로 `countAtom`이 바뀌어도 `Monitor`가 리렌더링되지 않고, `onMount`도 호출되지 않음

## Query (TanStack Query)

> 원문: https://jotai.org/docs/extensions/query

[TanStack Query](https://tanstack.com/query/)는 비동기 상태(주로 외부 데이터)를 관리하는 함수 모음이다. 공식 소개에 따르면 React 애플리케이션에서 서버 상태를 가져오고, 캐시하고, 동기화하고, 갱신하는 일을 쉽게 만든다. [jotai-tanstack-query](https://github.com/jotai-labs/jotai-tanstack-query)는 TanStack Query의 모든 기능을 기존 Jotai 상태와 함께 쓸 수 있게 해 주는 확장이며, TanStack Query v5를 지원한다.

```bash
npm install jotai-tanstack-query @tanstack/query-core
```

### 점진적 도입

전부 바꿀 필요 없이 점진적으로 도입할 수 있다. 같은 `QueryClient` 인스턴스를 쓰도록 보장하기만 하면 된다.

```tsx
// 기존 useQuery 훅
const { data, isPending, isError } = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodoList,
})

// jotai-tanstack-query
const todosAtom = atomWithQuery(() => ({
  queryKey: ['todos'],
}))

const [{ data, isPending, isError }] = useAtom(todosAtom)
```

### 제공 함수

| 함수 | 대응하는 TanStack Query 훅 |
| --- | --- |
| `atomWithQuery` | `useQuery` |
| `atomWithInfiniteQuery` | `useInfiniteQuery` |
| `atomWithMutation` | `useMutation` |
| `atomWithSuspenseQuery` | `useSuspenseQuery` |
| `atomWithSuspenseInfiniteQuery` | `useSuspenseInfiniteQuery` |
| `atomWithMutationState` | `useMutationState` |

모든 함수의 시그니처는 같다.

```ts
const dataAtom = atomWithSomething(getOptions, getQueryClient)
```

- `getOptions`: observer에 넘길 입력을 반환하는 함수. `get`을 받아 다른 atom 값을 읽을 수 있음
- `getQueryClient`(선택): `QueryClient`를 반환하는 함수

### atomWithQuery

TanStack Query의 표준 Query를 구현하는 atom을 만든다.

```tsx
import { atom, useAtom } from 'jotai'
import { atomWithQuery } from 'jotai-tanstack-query'

const idAtom = atom(1)
const userAtom = atomWithQuery((get) => ({
  queryKey: ['users', get(idAtom)],
  queryFn: async ({ queryKey: [, id] }) => {
    const res = await fetch(`https://jsonplaceholder.typicode.com/users/${id}`)
    return res.json()
  },
}))

const UserData = () => {
  const [{ data, isPending, isError }] = useAtom(userAtom)

  if (isPending) return <div>Loading...</div>
  if (isError) return <div>Error</div>

  return <div>{JSON.stringify(data)}</div>
}
```

### atomWithInfiniteQuery

페이지네이션 데이터를 위한 InfiniteQuery용이다. "더 보기"나 무한 스크롤처럼 기존 데이터에 데이터를 덧붙이는 UI에 쓴다. 일반 query atom과 달리 다음·이전 페이지를 어떻게 가져올지 알려 주는 `getNextPageParam`, `getPreviousPageParam` 옵션이 있다.

```tsx
import { atom, useAtom } from 'jotai'
import { atomWithInfiniteQuery } from 'jotai-tanstack-query'

const postsAtom = atomWithInfiniteQuery(() => ({
  queryKey: ['posts'],
  queryFn: async ({ pageParam }) => {
    const res = await fetch(`https://jsonplaceholder.typicode.com/posts?_page=${pageParam}`)
    return res.json()
  },
  getNextPageParam: (lastPage, allPages, lastPageParam) => lastPageParam + 1,
  initialPageParam: 1,
}))

const Posts = () => {
  const [{ data, fetchNextPage, isPending, isError, isFetching }] =
    useAtom(postsAtom)

  if (isPending) return <div>Loading...</div>
  if (isError) return <div>Error</div>

  return (
    <>
      {data.pages.map((page, index) => (
        <div key={index}>
          {page.map((post: any) => (
            <div key={post.id}>{post.title}</div>
          ))}
        </div>
      ))}
      <button onClick={() => fetchNextPage()}>Next</button>
    </>
  )
}
```

### atomWithMutation

TanStack Query의 Mutation을 구현한다. 쿼리와 달리 데이터 생성·수정·삭제나 서버 사이드 이펙트에 쓴다.

```tsx
const postAtom = atomWithMutation(() => ({
  mutationKey: ['posts'],
  mutationFn: async ({ title }: { title: string }) => {
    const res = await fetch(`https://jsonplaceholder.typicode.com/posts`, {
      method: 'POST',
      body: JSON.stringify({
        title,
        body: 'body',
        userId: 1,
      }),
      headers: {
        'Content-type': 'application/json; charset=UTF-8',
      },
    })
    const data = await res.json()
    return data
  },
}))

const Posts = () => {
  const [{ mutate, status }] = useAtom(postAtom)
  return (
    <div>
      <button onClick={() => mutate({ title: 'foo' })}>Click me</button>
      <pre>{JSON.stringify(status, null, 2)}</pre>
    </div>
  )
}
```

### atomWithMutationState

`MutationCache`의 모든 mutation에 접근하는 atom을 만든다.

```ts
const mutationStateAtom = atomWithMutationState((get) => ({
  filters: {
    mutationKey: ['posts'],
  },
}))
```

### Suspense

React Suspense와 함께 쓰는 버전도 있다. 컴포넌트에서 로딩 분기를 할 필요가 없다.

```tsx
import { atom, useAtom } from 'jotai'
import { atomWithSuspenseQuery } from 'jotai-tanstack-query'

const idAtom = atom(1)
const userAtom = atomWithSuspenseQuery((get) => ({
  queryKey: ['users', get(idAtom)],
  queryFn: async ({ queryKey: [, id] }) => {
    const res = await fetch(`https://jsonplaceholder.typicode.com/users/${id}`)
    return res.json()
  },
}))

const UserData = () => {
  const [{ data }] = useAtom(userAtom)
  return <div>{JSON.stringify(data)}</div>
}
```

```tsx
import { atom, useAtom } from 'jotai'
import { atomWithSuspenseInfiniteQuery } from 'jotai-tanstack-query'

const postsAtom = atomWithSuspenseInfiniteQuery(() => ({
  queryKey: ['posts'],
  queryFn: async ({ pageParam }) => {
    const res = await fetch(`https://jsonplaceholder.typicode.com/posts?_page=${pageParam}`)
    return res.json()
  },
  getNextPageParam: (lastPage, allPages, lastPageParam) => lastPageParam + 1,
  initialPageParam: 1,
}))

const Posts = () => {
  const [{ data, fetchNextPage }] = useAtom(postsAtom)

  return (
    <>
      {data.pages.map((page, index) => (
        <div key={index}>
          {page.map((post: any) => (
            <div key={post.id}>{post.title}</div>
          ))}
        </div>
      ))}
      <button onClick={() => fetchNextPage()}>Next</button>
    </>
  )
}
```

### 프로젝트 전체에서 같은 QueryClient 참조하기

`useQueryClient()`로 `QueryClient`를 얻는 커스텀 훅이 있다면, 같은 객체를 참조하도록 루트를 `<Provider>`로 감싸고 `QueryClientProvider`에 준 것과 같은 `queryClient`로 `queryClientAtom`을 초기화해야 한다. 그렇지 않으면 atom 쪽과 `useQueryClient()` 쪽이 서로 다른 `QueryClient`를 참조한다. 대안으로 `getQueryClient` 파라미터에 `queryClient`를 지정할 수도 있다.

아래 예에서 `useTodoMutation`의 `onSuccess` 무효화는 같은 `'todos'` 키를 쓰더라도 Provider 초기화 단계가 없으면 `todosAtom`에 반영되지 않아 오래된 데이터가 보인다. TypeScript에서는 `useHydrateAtoms`에 `Map`으로 넘기기를 권장한다.

```tsx
import { Provider } from 'jotai/react'
import { useHydrateAtoms } from 'jotai/react/utils'
import {
  useMutation,
  useQueryClient,
  QueryClient,
  QueryClientProvider,
} from '@tanstack/react-query'
import { atomWithQuery, queryClientAtom } from 'jotai-tanstack-query'

const queryClient = new QueryClient()

const HydrateAtoms = ({ children }) => {
  useHydrateAtoms([[queryClientAtom, queryClient]])
  return children
}

export const App = () => {
  return (
    <QueryClientProvider client={queryClient}>
      <Provider>
        {/* atomWithQuery와 앱의 다른 부분이 같은 queryClient를 참조하도록 하는 초기화 단계 */}
        <HydrateAtoms>
          <App />
        </HydrateAtoms>
      </Provider>
    </QueryClientProvider>
  )
}

export const todosAtom = atomWithQuery((get) => {
  return {
    queryKey: ['todos'],
    queryFn: () => fetch('/todos'),
  }
})

export const useTodoMutation = () => {
  const queryClient = useQueryClient()

  return useMutation(
    async (body: todo) => {
      await fetch('/todo', { Method: 'POST', Body: body })
    },
    {
      onSuccess: () => {
        void queryClient.invalidateQueries(['todos'])
      },
      onError,
    },
  )
}
```

### SSR, 에러 처리, Devtools

- SSR: 모든 atom을 Next.js나 Gatsby 같은 SSR 앱에서 쓸 수 있음. React Query가 지원하는 하이드레이션 API와 `initialData` 두 방식 모두 사용 가능함
- 에러 처리: fetch 에러는 throw되어 ErrorBoundary에서 잡을 수 있음. 재요청으로 일시적 에러에서 회복할 수 있음
- Devtools: `@tanstack/react-query-devtools`를 추가 설치하고 `<QueryClientProvider />` 안에 `<ReactQueryDevtools />`를 둠

```bash
npm install @tanstack/react-query-devtools
```

```tsx
import {
  QueryClientProvider,
  QueryClient,
  QueryCache,
} from '@tanstack/react-query'
import { ReactQueryDevtools } from '@tanstack/react-query-devtools'
import { queryClientAtom } from 'jotai-tanstack-query'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: Infinity,
    },
  },
})

const HydrateAtoms = ({ children }) => {
  useHydrateAtoms([[queryClientAtom, queryClient]])
  return children
}

export const App = () => {
  return (
    <QueryClientProvider client={queryClient}>
      <Provider>
        <HydrateAtoms>
          <App />
        </HydrateAtoms>
      </Provider>
      <ReactQueryDevtools />
    </QueryClientProvider>
  )
}
```

### v0.8.0으로 마이그레이션

모든 atom 시그니처가 TanStack Query와 더 일관되게 바뀌었다. 튜플 대신 atom 하나를 반환하므로 이름도 `atomsWithSomething`에서 `atomWithSomething`으로 바뀌었다.

```diff
- const [dataAtom, statusAtom] = atomsWithSomething(getOptions, getQueryClient)
+ const dataAtom = atomWithSomething(getOptions, getQueryClient)
```

- 이전 버전의 `atomsWithQuery`/`atomsWithInfiniteQuery`는 `[dataAtom, statusAtom]`을 반환해 데이터(`TData`)와 상태 객체(`QueryObserverResult<TData, TError>`)를 분리했음
- v0.8.0의 `atomWithQuery`/`atomWithInfiniteQuery`는 `QueryObserverResult<TData, TError>`를 바로 제공하는 atom 하나를 반환해 TanStack Query 바인딩과 동작을 맞춤

```diff
- const [dataAtom, statusAtom] = atomsWithQuery(/* ... */);
- const [data] = useAtom(dataAtom);
- const [status] = useAtom(statusAtom);
+ const dataAtom = atomWithQuery(/* ... */);
+ const [{ data, isPending, isError }] = useAtom(dataAtom);
```

- `atomWithMutation`도 atom 하나를 반환하고, 값 타입은 `MutationObserverResult<TData, TError, TVariables, TContext>`임

```diff
- const [, postAtom] = atomsWithMutation(/* ... */);
- const [post, mutate] = useAtom(postAtom);
+ const postAtom = atomWithMutation(/* ... */);
+ const [{ data, error, mutate }] = useAtom(postAtom);
```

## tRPC

> 원문: https://jotai.org/docs/extensions/trpc

[tRPC](https://trpc.io)와 함께 쓰는 확장이다.

```bash
npm install jotai-trpc @trpc/client @trpc/server
```

```ts
import { createTRPCJotai } from 'jotai-trpc'

const trpc = createTRPCJotai<MyRouter>({
  links: [
    httpLink({
      url: myUrl,
    }),
  ],
})

const idAtom = atom('foo')
const queryAtom = trpc.bar.baz.atomWithQuery((get) => get(idAtom))
```

| 함수 | 내부 동작 |
| --- | --- |
| `...atomWithQuery` | Vanilla Client의 `...query` 프로시저 사용 |
| `...atomWithMutation` | Vanilla Client의 `...mutate` 프로시저 사용 |
| `...atomWithSubscription` | Vanilla Client의 `...subscribe` 프로시저 사용 |

```tsx
import { atom, useAtom } from 'jotai'
import { httpLink } from '@trpc/client'
import { createTRPCJotai } from 'jotai-trpc'
import { trpcPokemonUrl } from 'trpc-pokemon'
import type { PokemonRouter } from 'trpc-pokemon'

const trpc = createTRPCJotai<PokemonRouter>({
  links: [
    httpLink({
      url: trpcPokemonUrl,
    }),
  ],
})

const NAMES = ['bulbasaur', 'ivysaur', 'venusaur', 'charmander', 'charmeleon']

const nameAtom = atom(NAMES[0])

const pokemonAtom = trpc.pokemon.byId.atomWithQuery((get) => get(nameAtom))

const Pokemon = () => {
  const [data, refresh] = useAtom(pokemonAtom)
  return (
    <div>
      <div>ID: {data.id}</div>
      <div>Height: {data.height}</div>
      <div>Weight: {data.weight}</div>
      <button onClick={refresh}>Refresh</button>
    </div>
  )
}
```

- `atomWithMutation`, `atomWithSubscription`은 원문에 아직 예제가 없음(FIXME 상태)

## URQL

> 원문: https://jotai.org/docs/extensions/urql

[urql](https://formidable.com/open-source/urql/)은 GraphQL 질의, 캐싱, 상태 관리를 위한 툴킷이다. 정규화 캐시 같은 기능을 필요할 때 붙일 수 있는 맞춤형 GraphQL 클라이언트로, 사용성과 적응성을 우선한다. [jotai-urql](https://github.com/jotaijs/jotai-urql)은 URQL의 GraphQL 기능을 Jotai 상태와 함께 쓰게 해 준다.

```bash
npm install jotai-urql @urql/core wonka
```

| 함수 | 대응 |
| --- | --- |
| `atomWithQuery` | `client.query` |
| `atomWithMutation` | `client.mutation` |
| `atomWithSubscription` | `client.subscription` |

### 기본 사용

```tsx
import { useAtom } from 'jotai'

const countQueryAtom = atomWithQuery<{ count: number }>({
  query: 'query Count { count }',
  getClient: () => client, // useHydrateAtoms([[clientAtom, client]])를 전역에서 쓰면 생략 가능
})

const Counter = () => {
  // 첫 operation 결과(에러, 부분 데이터, 데이터)가 resolve될 때까지 suspend
  const [operationResult, reexecute] = useAtom(countQueryAtom)

  if (operationResult.error) {
    // 상위 ErrorBoundary에서 처리
    throw operationResult.error
  }

  // 에러인 경우에만 data가 undefined일 수 있으므로 옵셔널 체이닝 사용
  return <>{operationResult.data?.count}</>
}
```

```tsx
import { useAtom } from 'jotai'

const incrementMutationAtom = atomWithMutation<{ increment: number }>({
  query: 'mutation Increment { increment }',
})

const Counter = () => {
  const [operationResult, executeMutation] = useAtom(incrementMutationAtom)
  return (
    <div>
      <button
        onClick={() =>
          executeMutation().then((it) => console.log(it.data?.increment))
        }
      >
        Increment
      </button>
      <div>{operationResult.data?.increment}</div>
    </div>
  )
}
```

### 옵션 타입(단순화)

```ts
type AtomWithQueryOptions<
  Data = unknown,
  Variables extends AnyVariables = AnyVariables,
> = {
  // 문자열 쿼리, typed-document-node, document node 등 지원
  query: DocumentInput<Data, Variables>
  // 제네릭/typed-document-node 타입에 따라 동적으로 강제됨
  getVariables?: (get: Getter) => Variables
  getContext?: (get: Getter) => Partial<OperationContext>
  getPause?: (get: Getter) => boolean
  getClient?: (get: Getter) => Client
}

type AtomWithMutationOptions<
  Data = unknown,
  Variables extends AnyVariables = AnyVariables,
> = {
  query: DocumentInput<Data, Variables>
  getClient?: (get: Getter) => Client
}

// Subscription 옵션 타입은 AtomWithQueryOptions와 같음
```

### Suspense 끄기

`suspenseAtom`을 `false`로 설정하면 같은 스토어의 `jotai-urql` atom이 suspend하지 않는다. 이때 `data`가 `undefined`인 초기 결과를 컴포넌트에서 처리해야 한다.

```tsx
import { useHydrateAtoms } from 'jotai/utils'
import { suspenseAtom } from 'jotai-urql'

export const App = () => {
  // 이 스토어의 jotai-urql atom에 대해 suspense 비활성화
  useHydrateAtoms([[suspenseAtom, false]])
  return <Counter />
}
```

### 헬퍼 훅 useQueryAtomData

`@tanstack/react-query`의 기본 동작처럼 에러(Promise reject)를 에러로 취급해 가까운 ErrorBoundary에서 처리하도록 만드는 헬퍼다. suspend 버전에서만 유효하다. resolve 후 `data`를 깔끔하게 반환하고 에러 throw, 재실행 등 코너 케이스를 처리한다. 반환 타입은 `data`가 `undefined`나 `null`이 아니도록 재정의된다(쿼리 자체가 그런 타입을 반환하는 경우는 제외).

```tsx
import type { AnyVariables, OperationResult } from '@urql/core'
import { useAtom } from 'jotai'
import type { AtomWithQuery } from 'jotai-urql'

export const useQueryAtomData = <
  Data = unknown,
  Variables extends AnyVariables = AnyVariables,
>(
  queryAtom: AtomWithQuery<Data, Variables>,
) => {
  const [opResult, dispatch] = useAtom(queryAtom)

  if (opResult.error && opResult.stale) {
    use(
      // ErrorBoundary 재시도 로직에서 network-only로 다시 요청하면 트리가 suspend하지 않아
      // "throw - 재시도 - throw"가 반복될 수 있으므로 여기서 트리를 suspend시킴
      new Promise((resolve) => {
        setTimeout(resolve, 10000)
      }),
    )
  }

  if (opResult.error) {
    throw opResult.error
  }

  if (!opResult.data) {
    throw Error(
      'Query data is undefined. Probably you paused the query? In that case use `useQueryAtom` instead.',
    )
  }
  return [opResult.data, dispatch, opResult] as [
    Exclude<typeof opResult.data, undefined>,
    typeof dispatch,
    typeof opResult,
  ]
}

// Promise가 resolve되는 동안 트리를 suspend(차기 React 버전에서는 불필요)
function use(promise: Promise<any> | any) {
  if (promise.status === 'fulfilled') {
    return promise.value
  }
  if (promise.status === 'rejected') {
    throw promise.reason
  } else if (promise.status === 'pending') {
    throw promise
  } else {
    promise.status = 'pending'
    ;(promise as Promise<any>).then(
      (result: any) => {
        promise.status = 'fulfilled'
        promise.value = result
      },
      (reason: any) => {
        promise.status = 'rejected'
        promise.reason = reason
      },
    )
    throw promise
  }
}
```

### atom과 urql Provider가 같은 클라이언트 참조하기

루트를 `<Provider>`로 감싸고 `UrqlProvider`에 준 것과 같은 `urqlClient`로 `clientAtom`을 초기화한다. 그러면 `atomWithQuery`마다 `getClient`를 지정할 필요 없이 컨텍스트의 클라이언트를 쓴다.

```tsx
import { Suspense } from 'react'
import { Provider } from 'jotai/react'
import { useHydrateAtoms } from 'jotai/react/utils'
import { clientAtom } from 'jotai-urql'
import {
  createClient,
  cacheExchange,
  fetchExchange,
  Provider as UrqlProvider,
} from 'urql'

const urqlClient = createClient({
  url: 'https://countries.trevorblades.com/',
  exchanges: [cacheExchange, fetchExchange],
  fetchOptions: () => {
    return { headers: {} }
  },
})

const HydrateAtoms = ({ children }) => {
  useHydrateAtoms([[clientAtom, urqlClient]])
  return children
}

export default function MyApp({ Component, pageProps }) {
  return (
    <UrqlProvider value={urqlClient}>
      <Provider>
        <HydrateAtoms>
          <Suspense fallback="Loading...">
            <Component {...pageProps} />
          </Suspense>
        </HydrateAtoms>
      </Provider>
    </UrqlProvider>
  )
}
```

## Effect

> 원문: https://jotai.org/docs/extensions/effect

[jotai-effect](https://github.com/jotaijs/jotai-effect)는 Jotai의 반응형 사이드 이펙트를 위한 유틸리티 패키지다. v3에서 제거된 `setSelf`의 대안 중 하나이기도 하다.

```bash
npm install jotai-effect
```

### observe

Jotai 스토어에 이펙트를 마운트해 상태 변화를 감시한다. 전역 사이드 이펙트나 스토어 수준 로직에 유용하다. 스토어 객체에 접근할 수 없고 기본 스토어를 쓰지 않는다면 `atomEffect`나 `withAtomEffect`를 쓴다.

```ts
type Cleanup = () => void
type Effect = (
  get: Getter & { peek: Getter }
  set: Setter & { recurse: Setter }
) => Cleanup | void
type Unobserve = () => void

function observe(effect: Effect, store?: Store): Unobserve
```

- `effect`: atom 상태 변화를 관찰하고 반응하는 함수
- `store`: 이펙트를 마운트할 스토어. 생략하면 전역(기본) 스토어
- 반환값: 스토어에서 이펙트를 제거하고 내부 참조를 정리하는 안정적인 함수

```ts
import { observe } from 'jotai-effect'

const unobserve = observe((get, set) => {
  set(logAtom, `someAtom changed: ${get(someAtom)}`)
})

unobserve()
```

React 생명주기 밖에서 상태 기반 로직을 실행하므로 애플리케이션 전역 이펙트에 적합하다. React와 함께 쓸 때는 같은 스토어를 `observe`와 `Provider` 양쪽에 넘긴다.

```tsx
const store = createStore()
const unobserve = observe((get, set) => {
  set(logAtom, `someAtom changed: ${get(someAtom)}`)
}, store)

<Provider store={store}>...</Provider>
```

### atomEffect

마운트되어 있는 동안 상태 변화에 반응하는 사이드 이펙트를 선언하는 atom을 만든다.

```ts
function atomEffect(effect: Effect): Atom<void>
```

```ts
import { atomEffect } from 'jotai-effect'

const logEffect = atomEffect((get, set) => {
  set(logAtom, get(someAtom)) // 마운트 시와 someAtom이 바뀔 때 실행
  return () => {
    set(logAtom, 'unmounting') // 언마운트 시 정리
  }
})

// Component가 마운트되어 있는 동안 atomEffect 활성화
function Component() {
  useAtom(logEffect)
}
```

### withAtomEffect

대상 atom의 복제본에 이펙트를 묶는다. 복제된 atom이 마운트되어 있는 동안 이펙트가 활성화된다. 반환값은 대상 atom과 동등하지만 이펙트가 묶인 atom이다.

```ts
function withAtomEffect<T>(targetAtom: Atom<T>, effect: Effect): Atom<T>
```

```ts
import { withAtomEffect } from 'jotai-effect'

const valuesAtom = withAtomEffect(atom(null), (get, set) => {
  set(valuesAtom, get(countAtom))
  return () => {
    // 정리
  }
})
```

### 의존성 관리

마운트 이벤트 외에도 이펙트는 의존성 값이 바뀔 때마다 실행된다.

- 동기: 이펙트 안에서 `get`으로 읽은 atom은 모두 의존성에 추가됨
- 비동기: 비동기로 호출한 `get`(예: `setTimeout` 콜백 안)은 의존성을 추가하지 않음
- 정리 함수: 정리 함수 안의 `get`은 의존성을 추가하지 않음
- 의존성 맵 재계산: 매 실행마다 의존성을 다시 계산함

```ts
atomEffect((get, set) => {
  if (get(isEnabledAtom)) {
    // isEnabledAtom과 anAtom이 의존성
    const aValue = get(anAtom)
  } else {
    // isEnabledAtom과 anotherAtom이 의존성
    const anotherValue = get(anotherAtom)
  }
})
```

### 이펙트 동작

- 동기 실행: 동기 평가가 끝난 뒤 현재 태스크 안에서 동기적으로 실행됨

```ts
const logCounts = atomEffect((get, set) => {
  set(logAtom, `count is ${get(countAtom)}`)
})
const actionAtom = atom(null, (get, set) => {
  get(logAtom) // 'count is 0'
  set(countAtom, (value) => value + 1)
  get(logAtom) // 'count is 0' - 이펙트는 write 함수가 끝난 뒤 실행됨
})
store.sub(logCounts, () => {})
store.set(actionAtom)
store.get(logAtom) // 'count is 1' - store.set이 반환되기 전에 이펙트가 실행됨
```

- 배치 업데이트: 여러 동기 업데이트가 하나의 원자적 트랜잭션으로 묶임

```ts
const tensAtom = atom(0)
const onesAtom = atom(0)
const updateTensAndOnes = atom(null, (get, set) => {
  set(tensAtom, (value) => value + 1)
  set(onesAtom, (value) => value + 1)
})
const combos = atom([])
const effectAtom = atomEffect((get, set) => {
  const value = get(tensAtom) * 10 + get(onesAtom)
  set(combos, (arr) => [...arr, value])
})
store.sub(effectAtom, () => {})
store.set(updateTensAndOnes)
store.get(combos) // [00, 11]
```

- 무한 루프 방지: 감시 중인 값을 이펙트가 갱신해도 다시 실행되지 않음

```ts
atomEffect((get, set) => {
  get(countAtom)
  set(countAtom, (value) => value + 1) // 루프 없음
})
```

- 정리 함수: 언마운트 시나 재평가 직전에 호출됨

```ts
atomEffect((get, set) => {
  const intervalId = setInterval(() => set(clockAtom, Date.now()))
  return () => clearInterval(intervalId)
})
```

- 멱등성: 몇 번 참조되든 상태 변화당 한 번만 실행됨

```ts
let i = 0
const effectAtom = atomEffect(() => {
  get(countAtom)
  i++
})
store.sub(effectAtom, () => {})
store.sub(effectAtom, () => {})
store.set(countAtom, (value) => value + 1)
console.log(i) // 1
```

- 조건부 실행: 마운트된 경우에만 실행되므로 다른 atom 안에서 조건부로 `get`해 켜고 끌 수 있음

```ts
atom((get) => {
  if (get(isEnabledAtom)) {
    get(effectAtom)
  }
})
```

- peek 지원: `get.peek`으로 구독 없이 atom 데이터를 읽음

```ts
const countAtom = atom(0)
atomEffect((get, set) => {
  const count = get.peek(countAtom) // countAtom을 의존성에 추가하지 않음
})
```

- 재귀 지원: `set.recurse`로 재귀 가능함. 정리 함수 안에서는 불가함

```ts
atomEffect((get, set) => {
  const count = get(countAtom)
  if (count % 10 === 0) {
    return
  }
  set.recurse(countAtom, (value) => value + 1)
})
```

## Immer

> 원문: https://jotai.org/docs/extensions/immer

```bash
npm install immer jotai-immer
```

### atomWithImmer

일반 `atom`과 비슷하지만 write 함수가 다른 atom을 만든다. 이 번들의 목적이 immer의 `produce`(가변 스타일 갱신)이므로 읽기 전용 atom은 없다. write 함수 시그니처는 `(get, set, update: (draft: Draft<Value>) => void) => void`다.

```tsx
import { useAtom } from 'jotai'
import { atomWithImmer } from 'jotai-immer'

const countAtom = atomWithImmer({ value: 0 })

const Counter = () => {
  const [count] = useAtom(countAtom)
  return <div>count: {count.value}</div>
}

const Controls = () => {
  const [, setCount] = useAtom(countAtom)
  // setCount === update : (draft: Draft<Value>) => void
  const inc = () =>
    setCount((draft) => {
      ++draft.value
    })
  return <button onClick={inc}>+1</button>
}
```

### withImmer

atom을 받아 파생 atom을 반환한다. `atomWithImmer`처럼 immer 스타일 write 함수를 가진다.

```tsx
import { useAtom, atom } from 'jotai'
import { withImmer } from 'jotai-immer'

const primitiveAtom = atom({ value: 0 })
const countAtom = withImmer(primitiveAtom)

const Controls = () => {
  const [, setCount] = useAtom(countAtom)
  const inc = () =>
    setCount((draft) => {
      ++draft.value
    })
  return <button onClick={inc}>+1</button>
}
```

### useImmerAtom

atom을 받아 write 함수를 immer 스타일로 바꿔 쓰는 훅이다.

```tsx
import { atom } from 'jotai'
import { useImmerAtom } from 'jotai-immer'

const primitiveAtom = atom({ value: 0 })

const Counter = () => {
  const [count] = useImmerAtom(primitiveAtom)
  return <div>count: {count.value}</div>
}

const Controls = () => {
  const [, setCount] = useImmerAtom(primitiveAtom)
  const inc = () =>
    setCount((draft) => {
      ++draft.value
    })
  return <button onClick={inc}>+1</button>
}
```

- `withImmer`나 `atomWithImmer`로 만든 atom에는 `useImmerAtom`을 쓰지 않는 것이 좋음. 이미 immer 스타일 write 함수가 있어 새로 만들 필요가 없음
- setter만 필요하면 `useSetImmerAtom`을 씀

## XState

> 원문: https://jotai.org/docs/extensions/xstate

Jotai의 상태 관리는 원시적이고 유연하지만, 그만큼 지나치게 자유로울 때가 있다. XState는 더 안전한 추상화를 제공하는 정교한 상태 관리 라이브러리다.

```bash
npm install xstate jotai-xstate
```

### atomWithMachine

XState 머신으로 atom을 만든다. 새 머신을 만드는 `getMachine` 함수를 받으며, `getMachine`은 처음 사용될 때 `get` 인자와 함께 호출되므로 다른 atom 값을 읽을 수 있다.

```tsx
import { useAtom } from 'jotai'
import { atomWithMachine } from 'jotai-xstate'
import { assign, createMachine } from 'xstate'

const createEditableMachine = (value: string) =>
  createMachine<{ value: string }>({
    id: 'editable',
    initial: 'reading',
    context: {
      value,
    },
    states: {
      reading: {
        on: {
          dblclick: 'editing',
        },
      },
      editing: {
        on: {
          cancel: 'reading',
          commit: {
            target: 'reading',
            actions: assign({
              value: (_, { value }) => value,
            }),
          },
        },
      },
    },
  })

const defaultTextAtom = atom('edit me')
const editableMachineAtom = atomWithMachine((get) =>
  // get은 머신 초기화에만 쓸 수 있음
  createEditableMachine(get(defaultTextAtom)),
)

const Toggle = () => {
  const [state, send] = useAtom(editableMachineAtom)

  return (
    <div>
      {state.matches('reading') && (
        <strong onDoubleClick={send}>{state.context.value}</strong>
      )}
      {state.matches('editing') && (
        <input
          autoFocus
          defaultValue={state.context.value}
          onBlur={(e) => send({ type: 'commit', value: e.target.value })}
          onKeyDown={(e) => {
            if (e.key === 'Enter') {
              send({ type: 'commit', value: e.target.value })
            }
            if (e.key === 'Escape') {
              send('cancel')
            }
          }}
        />
      )}
    </div>
  )
}
```

### provider-less 모드에서 재시작 가능한 머신

머신이 최종 상태에 도달하면 더 이상 이벤트를 받지 못한다. `atomWithMachine`이 전역 스토어(provider-less 모드)에서 초기화되었다면 `RESTART` 이벤트를 보내야 재시작할 수 있다.

```tsx
import { RESTART } from 'jotai-xstate'

const YourComponent = () => {
  const [current, send] = useAtom(yourMachineAtom)

  const isFinalState = current.matches('myFinalState')

  useEffect(() => {
    // 컴포넌트 언마운트 시 전역으로 초기화된 머신 재시작
    return () => {
      if (isFinalState) send(RESTART)
    }
  }, [isFinalState])
}
```

- egghead 강의 "Complex State Management in React with Jotai and XState"가 있음. 강의에서 쓰는 `jotai/xstate`는 `jotai-xstate`로 대체되었음

## Location

> 원문: https://jotai.org/docs/extensions/location

`window.location`을 다루는 atom 생성 함수들이다.

```bash
npm install jotai-location
```

### atomWithLocation

```ts
atomWithLocation(options): PrimitiveAtom
```

`window.location`과 연결된 atom을 만든다. 보통 애플리케이션당 한 번만 인스턴스화해야 한다. 한 인스턴스의 변경이 다른 인스턴스에 반영되지 않을 수 있어 여러 인스턴스를 쓰면 예측할 수 없게 동작한다.

| 옵션 | 설명 |
| --- | --- |
| `preloaded` | 초기화 시 location을 읽지 않도록 미리 로드한 값 |
| `replace` | `pushState` 대신 `replaceState`를 쓸지 여부 |
| `getLocation` | location 값을 얻는 커스텀 함수 |
| `applyLocation` | location 값을 적용하는 커스텀 함수 |
| `subscribe` | location 변경을 구독하는 커스텀 함수 |

```tsx
import { useAtom } from 'jotai'
import { atomWithLocation } from 'jotai-location'

const locationAtom = atomWithLocation()

const App = () => {
  const [loc, setLoc] = useAtom(locationAtom)
  return (
    <ul>
      <li>
        <button
          style={{
            fontWeight: loc.pathname === '/' ? 'bold' : 'normal',
          }}
          onClick={() => setLoc((prev) => ({ ...prev, pathname: '/' }))}
        >
          Home
        </button>
      </li>
      <li>
        <button
          style={{
            fontWeight:
              loc.pathname === '/foo' && loc.searchParams?.get('bar') === '1'
                ? 'bold'
                : 'normal',
          }}
          onClick={() =>
            setLoc((prev) => ({
              ...prev,
              pathname: '/foo',
              searchParams: new URLSearchParams([['bar', '1']]),
            }))
          }
        >
          Foo?bar=1
        </button>
      </li>
    </ul>
  )
}
```

### atomWithHash

```ts
atomWithHash(key, initialValue, options): PrimitiveAtom
```

URL 해시와 연결된 atom을 만든다. 해시는 URLSearchParams 형식이어야 한다. 양방향 바인딩이라 atom을 바꾸면 해시가 바뀌고 해시를 바꾸면 atom 값이 바뀐다. DOM 환경에서만 동작한다.

| 옵션 | 설명 |
| --- | --- |
| `serialize` | atom 값을 해시로 직렬화하는 함수(기본 `JSON.stringify`) |
| `deserialize` | 해시를 atom 값으로 역직렬화하는 함수(기본 `JSON.parse`) |
| `subscribe` | 해시 변경 구독 함수 |
| `setHash` | `'replaceState'` 또는 브라우저 해시 갱신 방식을 정의하는 커스텀 함수. 기본은 `window.location.hash = searchParams`로 history에 새 항목을 push함 |

```tsx
import { useAtom } from 'jotai'
import { atomWithHash } from 'jotai-location'

const countAtom = atomWithHash('count', 1)

const Counter = () => {
  const [count, setCount] = useAtom(countAtom)
  return (
    <div>
      <div>count: {count}</div>
      <button onClick={() => setCount((c) => c + 1)}>+1</button>
    </div>
  )
}
```

- 항목 삭제는 `atomWithStorage`와 같이 `RESET`을 씀

## Cache

> 원문: https://jotai.org/docs/extensions/cache

Jotai는 리렌더링 최적화를 위한 primitive를 제공하며 "현재" atom 값만 보관하고 이전 값은 캐시하지 않는다. 비동기 atom이 네트워크 요청을 보낸다면 응답을 캐시하고 싶을 수 있는데, [jotai-cache](https://github.com/jotai-labs/jotai-cache)가 이런 경우를 돕는다.

```bash
npm install jotai-cache
```

### atomWithCache

```ts
atomWithCache(read, options): Atom
```

캐시를 가진 읽기 전용 atom을 만든다.

| 옵션 | 설명 |
| --- | --- |
| `size` | 캐시 항목 최대 개수 |
| `shouldRemove` | 캐시 항목을 제거할지 판정하는 함수 |
| `areEqual` | atom 값을 비교하는 함수 |

```tsx
import { atom, useAtom } from 'jotai'
import { atomWithCache } from 'jotai-cache'

const idAtom = atom(1)

const normalAtom = atom(async (get) => {
  const id = get(idAtom)
  const response = await fetch(`https://reqres.in/api/users/${id}?delay=1`)
  return response.json()
})

const cachedAtom = atomWithCache(async (get) => {
  const id = get(idAtom)
  const response = await fetch(`https://reqres.in/api/users/${id}?delay=1`)
  return response.json()
})

const CachedUser = () => {
  const [{ data }] = useAtom(cachedAtom)
  return (
    <div>
      <h1>User (cached atom)</h1>
      <ul>
        <li>ID: {data.id}</li>
        <li>First name: {data.first_name}</li>
        <li>Last name: {data.last_name}</li>
      </ul>
    </div>
  )
}

const App = () => {
  const [id, setId] = useAtom(idAtom)
  return (
    <div>
      ID: {id}{' '}
      <button type="button" onClick={() => setId((c) => c - 1)}>
        Prev
      </button>{' '}
      <button type="button" onClick={() => setId((c) => c + 1)}>
        Next
      </button>
      <hr />
      <Suspense fallback="Loading...">
        <CachedUser />
      </Suspense>
    </div>
  )
}
```

- 이미 본 id로 돌아가면 `cachedAtom`은 캐시된 응답을 바로 쓰고, `normalAtom`은 다시 요청하며 suspend함

## Scope

> 원문: https://jotai.org/docs/extensions/scope

React에서 Jotai의 쓰임을 넓혀 주는 라이브러리들이다.

### jotai-scope

Provider는 스토어를 서브트리로 한정하지만, 서브트리 안에서 그 위 트리의 스토어를 쓸 수 없다. 우회책은 훅에 `store` 옵션을 넘기는 것이다. `<ScopeProvider>`는 `store` 옵션 없이도 같은 atom을 React 트리의 여러 곳에서 상태를 공유하지 않고 재사용하면서, 부모 스토어의 다른 atom은 계속 읽을 수 있게 한다.

```bash
npm install jotai-scope
```

```tsx
import { atom, useAtom } from 'jotai'
import { ScopeProvider } from 'jotai-scope'

const countAtom = atom(0)
const anotherCountAtom = atom(0)

function Counter() {
  const [count, setCount] = useAtom(countAtom)
  const [anotherCount, setAnotherCount] = useAtom(anotherCountAtom)
  return (
    <>
      <div>
        <span>count: {count}</span>
        <button type="button" onClick={() => setCount((v) => v + 1)}>
          increment
        </button>
      </div>
      <div>
        <span>another count: {anotherCount}</span>
        <button type="button" onClick={() => setAnotherCount((v) => v + 1)}>
          increment
        </button>
      </div>
    </>
  )
}

function App() {
  return (
    <div>
      <Counter />
      <ScopeProvider atoms={[countAtom]}>
        <Counter />
      </ScopeProvider>
    </div>
  )
}
```

- 두 번째 `Counter`의 `countAtom`은 스코프 안에서 별도 상태를 갖고, `anotherCountAtom`은 바깥과 공유함

### createIsolation

Jotai의 Provider와 `jotai-scope`의 스코프 Provider는 여전히 전역 컨텍스트를 쓴다. Jotai에 의존하는 라이브러리를 만들고 라이브러리 사용자도 앱에서 Jotai를 따로 쓰면 같은 컨텍스트를 공유해 엉뚱한 스토어를 가리킬 수 있다. 이런 충돌을 피하려고 `jotai-scope`가 `createIsolation`을 제공한다.

```tsx
import { createIsolation } from 'jotai-scope'

const { Provider, useStore, useAtom, useAtomValue, useSetAtom } =
  createIsolation()

function Library() {
  return (
    <Provider>
      <LibraryComponent />
    </Provider>
  )
}
```

### bunshi (구 jotai-molecules)

전역으로 정의한 atom은 다른 atom에 의존할 수 있지만 컴포넌트 트리의 props나 상태에는 의존할 수 없다. 트리 안에서 atom을 정의할 수는 있지만 그러면 atoms-in-atom 같은 방법으로 atom을 전달해야 한다. [bunshi](https://github.com/saasquatch/bunshi)는 이런 경우를 돕는 서드파티 라이브러리다.

```bash
npm install bunshi
```

```tsx
import { atom, useAtom } from 'jotai'
import { molecule, useMolecule, createScope, ScopeProvider } from 'bunshi/react'

const InitialCountScope = createScope({ initialCount: 0 })
const countMolecule = molecule((getMol, getScope) => {
  const { initialCount } = getScope(InitialCountScope)
  return atom(initialCount)
})

function Counter() {
  const countAtom = useMolecule(countMolecule)
  const [count, setCount] = useAtom(countAtom)
  return (
    <div>
      {count} <button onClick={() => setCount((v) => v + 1)}>+1</button>
    </div>
  )
}

function App() {
  return (
    <div>
      <h1>With initial value 1</h1>
      <ScopeProvider scope={InitialCountScope} value={{ initialCount: 1 }}>
        <Counter />
        <Counter />
      </ScopeProvider>
      <h1>With initial value 2</h1>
      <ScopeProvider scope={InitialCountScope} value={{ initialCount: 2 }}>
        <Counter />
        <Counter />
      </ScopeProvider>
      <h1>Default</h1>
      <Counter />
      <Counter />
    </div>
  )
}
```

## Optics

> 원문: https://jotai.org/docs/extensions/optics

```bash
npm install optics-ts jotai-optics
```

### focusAtom

넘긴 focus(optic)를 바탕으로 새 atom을 만든다. 지정한 부분에 초점을 맞춘 파생 atom이며, 파생 atom을 갱신하면 원본(derivee)에도 그에 상응하는 갱신이 적용된다.

```ts
const baseAtom = atom({ a: 5 }) // PrimitiveAtom<{a: number}>
const derivedAtom = focusAtom(baseAtom, (optic) => optic.prop('a')) // PrimitiveAtom<number>
```

- getter와 setter를 가진 `PrimitiveAtom<{a: number}>`에서 `a` 속성에 초점을 맞춰 `PrimitiveAtom<number>`를 얻음
- `derivedAtom`은 getter이자 setter이며, 갱신하면 `baseAtom`에도 같은 갱신이 일어남
- `Lens`, `Prism`, `Isomorphism` 등 여러 optic을 지원함

```tsx
import { atom } from 'jotai'
import { focusAtom } from 'jotai-optics'

const objectAtom = atom({ a: 5, b: 10 })
const aAtom = focusAtom(objectAtom, (optic) => optic.prop('a'))
const bAtom = focusAtom(objectAtom, (optic) => optic.prop('b'))

const Controls = () => {
  const [a, setA] = useAtom(aAtom)
  const [b, setB] = useAtom(bAtom)
  return (
    <div>
      <span>Value of a: {a}</span>
      <span>Value of b: {b}</span>
      <button onClick={() => setA((oldA) => oldA + 1)}>Increment a</button>
      <button onClick={() => setB((oldB) => oldB + 1)}>Increment b</button>
    </div>
  )
}
```

## 외부 스토어 연동 확장 (Redux, Valtio, Zustand, Relay)

> 원문: https://jotai.org/docs/extensions/redux, https://jotai.org/docs/extensions/valtio, https://jotai.org/docs/extensions/zustand, https://jotai.org/docs/extensions/relay

Jotai 상태는 React 안에 있지만 React 밖 세계와 상호작용하고 싶을 때가 있다. 아래 확장은 외부 스토어와 atom을 동기화한다. 사이트 내비게이션에서는 숨겨진 문서들이다.

### Redux: atomWithStore

```bash
npm install redux jotai-redux
```

Redux 스토어로 atom을 만든다. 양방향 바인딩이라 양쪽 어디서든 값을 바꿀 수 있다.

```tsx
import { useAtom } from 'jotai'
import { atomWithStore } from 'jotai-redux'
import { createStore } from 'redux'

const initialState = { count: 0 }
const reducer = (state = initialState, action: { type: 'INC' }) => {
  if (action.type === 'INC') {
    return { ...state, count: state.count + 1 }
  }
  return state
}
const store = createStore(reducer)
const storeAtom = atomWithStore(store)

const Counter = () => {
  const [state, dispatch] = useAtom(storeAtom)

  return (
    <>
      count: {state.count}
      <button onClick={() => dispatch({ type: 'INC' })}>button</button>
    </>
  )
}
```

### Valtio: atomWithProxy, mutableAtom

```bash
npm install valtio jotai-valtio
```

Valtio의 vanilla API만 쓴다. `atomWithProxy`는 Valtio proxy로 atom을 만들며 양방향 바인딩이다.

```tsx
import { useAtom } from 'jotai'
import { atomWithProxy } from 'jotai-valtio'
import { proxy } from 'valtio/vanilla'

const proxyState = proxy({ count: 0 })
const stateAtom = atomWithProxy(proxyState)

const Counter = () => {
  const [state, setState] = useAtom(stateAtom)

  return (
    <>
      count: {state.count}
      <button
        onClick={() => setState((prev) => ({ ...prev, count: prev.count + 1 }))}
      >
        inc atom
      </button>
      <button
        onClick={() => {
          ++proxyState.count
        }}
      >
        inc proxy
      </button>
    </>
  )
}
```

- `atomWithProxy(proxyObject, options?)`
  - `proxyObject`(필수): atom을 파생할 Valtio proxy 객체
  - `options.sync`(선택): 배치 갱신을 기다리지 않고 동기적으로 갱신함. 렌더링은 늘지만 다른 Jotai atom과의 동기화가 더 확실해짐

`mutableAtom`은 값을 스스로 인지하는 Valtio proxy로 감싸 일반 JS 객체처럼 변경할 수 있게 한다. 값은 `value` 속성에 저장된다.

```tsx
const countProxyAtom = mutableAtom(0)

function IncrementButton() {
  const countProxy = useAtomValue(countProxyAtom)
  return <button onClick={() => ++countProxy.value}>+</button>
}
```

- `mutableAtom(value, options?)`: `options.proxyFn`으로 커스텀 proxy 함수를 지정할 수 있음(기본 `proxy`)
- atom의 read 함수나 렌더 중에 proxy를 직접 변경하면 무한 렌더 루프가 생길 수 있음. write 함수 안에서는 괜찮음

```ts
const countProxyAtom = mutableAtom(0)

atom(
  (get) => {
    const countProxy = get(countProxyAtom)
    ++countProxy.value // 무한 루프 발생
  },
  (get, set) => {
    const countProxy = get(countProxyAtom)
    ++countProxy.value // 문제없음
  },
)
```

### Zustand: atomWithStore

```bash
npm install zustand jotai-zustand
```

Zustand의 vanilla API로 만든 스토어와 양방향 바인딩되는 atom을 만든다.

```tsx
import { useAtom } from 'jotai'
import { atomWithStore } from 'jotai-zustand'
import create from 'zustand/vanilla'

const store = create(() => ({ count: 0 }))
const stateAtom = atomWithStore(store)

const Counter = () => {
  const [state, setState] = useAtom(stateAtom)

  return (
    <>
      count: {state.count}
      <button
        onClick={() => setState((prev) => ({ ...prev, count: prev.count + 1 }))}
      >
        button
      </button>
    </>
  )
}
```

### Relay

```bash
npm install jotai-relay relay-runtime
```

Relay 컴파일러 사용법은 Relay 문서를 먼저 익혀야 한다.

| 함수 | 내부 동작 |
| --- | --- |
| `atomWithQuery` | `fetchQuery` |
| `atomWithMutation` | `commitMutation` |
| `atomWithSubscription` | `requestSubscription` |

```tsx
import React, { Suspense } from 'react'
import { Provider, useAtom } from 'jotai'
import { useHydrateAtoms } from 'jotai/utils'
import { environmentAtom, atomWithQuery } from 'jotai-relay'
import { Environment, Network, RecordSource, Store } from 'relay-runtime'
import graphql from 'babel-plugin-relay/macro'

const myEnvironment = new Environment({
  network: Network.create(async (params, variables) => {
    const response = await fetch('https://countries.trevorblades.com/', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        query: params.text,
        variables,
      }),
    })
    return response.json()
  }),
  store: new Store(new RecordSource()),
})

const countriesAtom = atomWithQuery(
  graphql`
    query AppCountriesQuery {
      countries {
        name
      }
    }
  `,
  () => ({}),
)

const Main = () => {
  const [data] = useAtom(countriesAtom)
  return (
    <ul>
      {data.countries.map(({ name }) => (
        <li key={name}>{name}</li>
      ))}
    </ul>
  )
}

const HydrateAtoms = ({ children }) => {
  useHydrateAtoms([[environmentAtom, myEnvironment]])
  return children
}

const App = () => {
  return (
    <Provider>
      <HydrateAtoms>
        <Suspense fallback="Loading...">
          <Main />
        </Suspense>
      </HydrateAtoms>
    </Provider>
  )
}
```

- `atomWithMutation`, `atomWithSubscription` 예제는 원문에 아직 없음

## Eager (Third-party)

> 원문: https://jotai.org/docs/third-party/eager

Jōtai Eager는 값이 준비되는 즉시(기다리거나 동기적으로) 처리하는 비동기 데이터 그래프를 만드는 primitive를 제공한다.

- 유용한 경우
  - 캐시의 로컬 갱신이 미세한 suspend(micro-suspension)를 일으킬 때
  - 불필요한 재계산이 성능 문제를 일으킬 때

```bash
npm install jotai-eager
```

### 동기

Jotai는 React 같은 프레임워크 밖에서 비동기 데이터를 다루는 강력한 primitive를 제공한다. 많은 데이터 페칭 통합이 atom으로 클라이언트 캐시를 들여다볼 수 있게 하는데, 캐시가 비어 있으면 atom은 Promise로 resolve되어야 한다. 그런데 값이 이미 캐시에 있고 낙관적 업데이트를 했다면 그 값을 하류에서 즉시 쓸 수 있다. 이렇게 때로는 비동기, 때로는 동기인 atom을 기반으로 그래프를 만들면 주의하지 않을 경우 불필요한 리렌더링, 오래된 값, 미세한 suspend가 생긴다.

### eagerAtom

```ts
const petsAtom = atom<Promise<string[]>>(...)
const filterAtom = atom('cat')

// vanilla atom: 항상 Promise를 반환함
const filteredPetsAtom = atom(async (get) => {
  const filter = get(filterAtom)
  const pets = await get(petsAtom)
  return pets.filter((name) => name.includes(filter))
}) // => Atom<Promise<string[]>>
```

`filterAtom`만 바뀌었다면 결과를 즉시 계산할 수 있는데도 vanilla atom은 항상 Promise를 반환한다. `eagerAtom`으로 고칠 수 있다.

```ts
import { eagerAtom } from 'jotai-eager'

const filteredPetsAtom = eagerAtom((get) => {
  const filter = get(filterAtom)
  const pets = get(petsAtom) // await 없음
  return pets.filter((name) => name.includes(filter))
}) // => Atom<Promise<string[]> | string[]>
```

- 필터만 바뀌었으면 값은 `string[]`, 그 외에는 `Promise<string[]>`이며 타입도 이를 반영함

### 요청 워터폴 피하기

비동기 의존성이 여럿이면 순차적으로 기다리지 말고 동시에 시작해야 한다. vanilla 비동기 atom에서는 `Promise.all`을, eager atom에서는 `get.all()`을 쓴다.

```ts
const myMessages = eagerAtom((get) => {
  const [user, messages] = get.all([userAtom, messagesAtom])
  return messages.filter((msg) => msg.authorId === user.id)
}) // => Atom<Message[] | Promise<Message[]>>
```

### 다른 atom 값이 아닌 Promise 기다리기

`get.await`로 일반 Promise를 기다릴 수 있다. 단 read 함수 호출마다 같은 Promise가 넘어가야 한다.

```ts
const statusAtom = eagerAtom((get) => {
  const statusPromise = get(currentInvoiceAtom).getStatus() // => Promise<InvoiceStatus>
  const status = get.await(statusPromise)
  //    ^? InvoiceStatus
  return status
})
```

### loadable, withPending

`loadable`은 일관된 로딩 상태 표현을 제공하며, 모든 jotai-eager API가 Promise 캐시를 공유해 suspend를 최소화한다. v3에서 코어의 `loadable`이 제거되었으므로 대안이 될 수 있다.

```tsx
import { atom } from 'jotai'
import { loadable } from 'jotai-eager'

const asyncAtom = atom(async () => 'data')
const loadableAtom = loadable(asyncAtom)

// 컴포넌트에서
const state = useAtom(loadableAtom)
if (state.state === 'loading') return <div>Loading...</div>
if (state.state === 'hasError') return <div>Error: {state.error}</div>
return <div>{state.data}</div>
```

`withPending`은 resolve되지 않은 값 대신 fallback을 반환한다. Jotai `unwrap`의 대안으로 pending 상태 관리가 강화되어 있다.

```ts
import { atom } from 'jotai'
import { withPending } from 'jotai-eager'

const asyncAtom = atom(Promise.resolve('data'))
const wrappedAtom = withPending(asyncAtom, () => 'Loading...')
// pending 동안 'Loading...', 이후 'data'
```

### eager atom 안에서 try/catch

eager atom은 비동기 의존성이 이행될 때까지 계산을 중단하려고 내부적으로 예외를 쓴다(React Suspense와 비슷하지만 React가 필요 없음). 그래서 예외 처리를 쓸 때 `isEagerError`로 확인해 다시 던져야 한다.

```ts
import { eagerAtom, isEagerError } from 'jotai-eager'

const fooAtom = eagerAtom((get) => {
  try {
    // ...
  } catch (e) {
    if (isEagerError(e)) {
      // jotai-eager가 처리하도록 다시 던짐
      throw e
    }
    // ...
  }
})
```

### atom 안에서 만든 Promise 기다리기

read 함수는 기다린 Promise가 이행된 뒤 재시도되므로 두 번째 실행에도 같은 Promise가 `get.await`에 넘어가야 한다. read 함수 안에서 Promise를 만들면 매번 다른 Promise라 무한 루프에 빠진다.

```ts
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms))

// 무한 루프에 빠짐
const deferredNumberAtom = eagerAtom((get) => {
  get.await(sleep(1000))
  return 123
})
```

- 이처럼 항상 지연되는 경우라면 eagerAtom 대신 vanilla 비동기 atom을 쓰면 됨

### soon / soonAll

조건부 의존성처럼 더 세밀한 제어가 필요하면 `soon`과 `soonAll`로 동기·비동기 변환을 eager하게 수행한다.

```ts
import { soon, soonAll } from 'jotai-eager'

// 주어진 정의:
//   const queryAtom: Atom<RestrictedItem | Promise<RestrictedItem>>;
//   const isAdminAtom: Atom<boolean | Promise<boolean>>;
//   const enabledAtom: Atom<boolean | Promise<boolean>>;

// 조건 하나
const restrictedItemAtom = atom((get) => {
  const isAdmin = get(isAdminAtom)
  return soon(isAdmin, (isAdmin) => (isAdmin ? get(queryAtom) : null))
})

// 조건 여러 개
const restrictedItemAtom2 = atom((get) => {
  return soon(
    soonAll(get(isAdminAtom), get(enabledAtom)),
    ([isAdmin, enabled]) => (isAdmin && enabled ? get(queryAtom) : null),
  )
})
```

## History (Third-party)

> 원문: https://jotai.org/docs/third-party/history

[jotai-history](https://github.com/jotaijs/jotai-history)는 상태 이력을 추적하는 유틸리티 패키지다.

```bash
npm install jotai-history
```

### withHistory

대상 atom의 상태 이력을 추적하는 atom을 만든다. 최근 `limit`개의 상태를 유지한다.

```tsx
import { withHistory } from 'jotai-history'

const targetAtom = atom(0)
const limit = 2
const historyAtom = withHistory(targetAtom, limit)

function Component() {
  const [current, previous] = useAtomValue(historyAtom)
  ...
}
```

| 액션 심볼 | 동작 |
| --- | --- |
| `RESET` | undo/redo 스택을 포함한 전체 이력을 지움 |
| `UNDO` | 대상 atom을 이력에서 한 단계 뒤로 |
| `REDO` | 대상 atom을 이력에서 한 단계 앞으로 |

```tsx
import { RESET, REDO, UNDO } from 'jotai-history'

function Component() {
  const setHistoryAtom = useSetAtom(historyAtom)
  const history = useAtomValue(historyAtom)
  return (
    <>
      <button disabled={!history.canUndo} onClick={() => setHistoryAtom(UNDO)}>
        Undo
      </button>
      <button disabled={!history.canRedo} onClick={() => setHistoryAtom(REDO)}>
        Redo
      </button>
      <button onClick={() => setHistoryAtom(RESET)}>Clear</button>
    </>
  )
}
```

- `canUndo`, `canRedo`: undo/redo가 가능한지 나타내는 불리언. 버튼 비활성화 등에 씀
- 메모리 관리: 이전 상태 목록을 유지하므로 `limit`을 적절히 정해야 함. 자주 갱신되는 앱은 메모리 사용량이 크게 늘 수 있음

## Bunja (Third-party)

> 원문: https://jotai.org/docs/third-party/bunja

[Bunja](https://github.com/disjukr/bunja)는 가벼운 상태 수명 관리자(State Lifetime Manager)로, jōtai atom에 대한 RAII 래퍼를 제공한다.

```bash
npm install bunja
```

### bunja 정의

`bunja` 함수로 정의하고 `useBunja` 훅으로 접근하면 bunja 인스턴스가 만들어진다. 렌더 트리에서 그 bunja를 참조하는 컴포넌트가 모두 사라지면 인스턴스는 자동으로 파괴된다. 수명 시작과 끝에 이펙트를 걸려면 `bunja.effect`를 쓴다.

```tsx
import { bunja } from 'bunja'
import { useBunja } from 'bunja/react'

const countBunja = bunja(() => {
  const countAtom = atom(0)

  bunja.effect(() => {
    console.log('mounted')
    return () => console.log('unmounted')
  })

  return { countAtom }
})

function MyComponent() {
  const { countAtom } = useBunja(countBunja)
  const [count, setCount] = useAtom(countAtom)
  // 컴포넌트 로직
}
```

#### 첫 인스턴스에 seed 주기

생성 시점 데이터가 필요하면 `bunja.withSeed`를 쓴다.

- 선언할 때 기본 seed가 필요하므로 호출하는 쪽은 seed를 생략할 수 있음
- seed는 일치하는 인스턴스가 처음 만들어질 때만 쓰이고 인스턴스 식별에는 포함되지 않음
- 이미 인스턴스가 있으면 이후 seed는 무시됨

```ts
const formBunja = bunja.withSeed({ title: '' }, (seed) => {
  const titleAtom = atom(seed.title)
  return { titleAtom }
})

useBunja({ bunja: formBunja, seed: { title: 'Draft' } })
```

### 다른 bunja에 의존하는 bunja

수명이 긴 상태와 짧은 상태를 함께 관리하려면 좁은 bunja가 넓은 bunja에 의존하게 만든다. 예를 들어 페이지 상태는 모달 상태보다 오래 살고, 모달 상태는 모달이 열릴 때부터 닫힐 때까지만 존재해야 한다.

```tsx
const pageBunja = bunja(() => {
  const pageStateAtom = atom({})
  return { pageStateAtom }
})

const childBunja = bunja(() => {
  const { pageStateAtom } = bunja.use(pageBunja)
  const childStateAtom = atom((get) => ({
    ...get(pageStateAtom),
    child: 'state',
  }))
  return { childStateAtom }
})

const modalBunja = bunja(() => {
  const { pageStateAtom } = bunja.use(pageBunja)
  const modalStateAtom = atom((get) => ({
    ...get(pageStateAtom),
    modal: 'state',
  }))
  bunja.effect(() => {
    console.log('modal opened')
    return () => console.log('modal closed')
  })
  return { modalStateAtom }
})

function Page() {
  const [modalOpen, setModalOpen] = useState(false)
  return (
    <>
      <Child />
      {modalOpen && <Modal />}
    </>
  )
}

function Child() {
  const { childStateAtom } = useBunja(childBunja)
  const childState = useAtomValue(childStateAtom)
  // ...
}

function Modal() {
  const { modalStateAtom } = useBunja(modalBunja)
  const modalState = useAtomValue(modalStateAtom)
  // ...
}
```

- `pageBunja`를 직접 `useBunja`하지 않아도 이를 의존하는 `childBunja`나 `modalBunja`를 쓰면 `pageBunja`도 쓰는 것과 같은 효과임
- 모달이 언마운트되면 `useBunja(modalBunja)`를 쓰는 곳이 없어져 `modalBunja` 인스턴스가 자동 파괴됨

### Scope를 이용한 의존성 주입

bunja의 의존성으로 scope를 지정하면 scope에 주입된 값마다 별도의 bunja 인스턴스가 만들어진다.

```ts
import { bunja, createScope } from 'bunja'

const UrlScope = createScope()

const fetchBunja = bunja(() => {
  const url = bunja.use(UrlScope)

  const queryAtom = atomWithQuery((get) => ({
    queryKey: [url],
    queryFn: async () => (await fetch(url)).json(),
  }))

  return { queryAtom }
})
```

scope를 React 컨텍스트에 바인딩하면 컨텍스트 값을 가져온다. 아래에서 두 `<ChildComponent />`는 같은 `fetchBunja`를 쓰지만 서로 다른 컨텍스트 값을 보므로 bunja 인스턴스도 두 개 만들어진다.

```tsx
import { createContext } from 'react'
import { bunja, createScope } from 'bunja'
import { bindScope } from 'bunja/react'

const UrlContext = createContext('https://example.com/')
const UrlScope = createScope()
bindScope(UrlScope, UrlContext)

function ParentComponent() {
  return (
    <>
      <UrlContext value="https://example.com/foo">
        <ChildComponent />
      </UrlContext>
      <UrlContext value="https://example.com/bar">
        <ChildComponent />
      </UrlContext>
    </>
  )
}

function ChildComponent() {
  const { queryAtom } = useBunja(fetchBunja)
  const { data, isPending, isError } = useAtomValue(queryAtom)
  // ...
}
```

- `createScopeFromContext(UrlContext)`로 scope 생성과 컨텍스트 바인딩을 한 번에 할 수 있음
- 컨텍스트로 감싸지 않고 `useBunja`의 두 번째 인자로 scope 값을 직접 주입할 수 있음

```tsx
function MyComponent() {
  const { queryAtom } = useBunja(fetchBunja, [
    UrlScope.bind('https://example.com/'),
  ])
  const { data, isPending, isError } = useAtomValue(queryAtom)
}
```

- bunja 초기화 함수 안에서도 `bunja.use`의 두 번째 인자로 scope 값을 덮어쓸 수 있음

```ts
const myBunja = bunja(() => {
  const fooData = bunja.use(fetchBunja, [
    UrlScope.bind('https://example.com/foo'),
  ])
  const barData = bunja.use(fetchBunja, [
    UrlScope.bind('https://example.com/bar'),
  ])
  return { fooData, barData }
})
```

## SWC

> 원문: https://jotai.org/docs/tools/swc

실험적 플러그인이며 이슈는 `jotai`가 아닌 [swc-jotai](https://github.com/pmndrs/swc-jotai) 저장소에 올린다.

### @swc-jotai/react-refresh

Jotai atom에 React Refresh 지원을 추가해, React Refresh로 개발할 때 상태가 초기화되지 않게 한다.

```bash
npm install --save-dev @swc-jotai/react-refresh
```

```json
{
  "jsc": {
    "experimental": {
      "plugins": [["@swc-jotai/react-refresh", {}]]
    }
  }
}
```

Next.js의 실험적 SWC 플러그인 기능으로도 쓸 수 있다.

```js
module.exports = {
  experimental: {
    swcPlugins: [['@swc-jotai/react-refresh', {}]],
  },
}
```

### @swc-jotai/debug-label

Jotai는 키(Recoil처럼)가 아니라 객체 참조 기반이라 atom에 식별자가 없다. `debugLabel`을 붙이면 React DevTools에서 atom을 식별할 수 있지만 모든 atom에 붙이기는 번거롭다. 이 플러그인은 식별자 이름으로 모든 atom에 `debugLabel`을 붙인다.

```ts
// 변환 전
export const countAtom = atom(0)

// 변환 후
export const countAtom = atom(0)
countAtom.debugLabel = 'countAtom'
```

default export는 파일 이름을 기준으로 처리한다.

```ts
// countAtom.ts 변환 전
export default atom(0)

// 변환 후
const countAtom = atom(0)
countAtom.debugLabel = 'countAtom'
export default countAtom
```

```bash
npm install --save-dev @swc-jotai/debug-label
```

```json
{
  "jsc": {
    "experimental": {
      "plugins": [["@swc-jotai/debug-label", {}]]
    }
  }
}
```

```js
module.exports = {
  experimental: {
    swcPlugins: [['@swc-jotai/debug-label', {}]],
  },
}
```

### 커스텀 atom 이름

직접 만든 atom 생성 함수도 플러그인이 인식하도록 `atomNames`로 넘길 수 있다.

```js
module.exports = {
  experimental: {
    swcPlugins: [
      ['@swc-jotai/debug-label', { atomNames: ['customAtom'] }],
      ['@swc-jotai/react-refresh', { atomNames: ['customAtom'] }],
    ],
  },
}
```

## Babel

> 원문: https://jotai.org/docs/tools/babel

[`jotai-babel`](https://github.com/jotaijs/jotai-babel) 패키지가 Jotai용 Babel 플러그인과 프리셋을 제공한다. `jotai/babel` 번들은 v3에서 제거되었으므로 기존 설정의 경로를 바꿔야 한다.

```bash
npm install -D jotai-babel
```

### jotai-babel/plugin-react-refresh

React Refresh 지원을 추가해 개발 중 상태가 초기화되지 않게 한다.

```json
{
  "plugins": ["jotai-babel/plugin-react-refresh"]
}
```

- 미리 정의된 atom 함수 이름 목록(`atom`, `atomFamily`, `atomWithDefault` 등)을 인식함
- 커스텀 atom 함수 이름은 `customAtomNames`로 지정함

```json
{
  "plugins": [
    ["jotai-babel/plugin-react-refresh", { "customAtomNames": ["customAtom"] }]
  ]
}
```

### jotai-babel/plugin-debug-label

SWC의 debug-label 플러그인과 같은 변환을 한다. 즉 식별자 이름으로 `debugLabel`을 붙이고, default export는 파일 이름을 기준으로 처리한다. 프로덕션 빌드에서는 불필요한 오버헤드를 피하려고 환경에 따라 조건부로 포함하기를 권장한다.

```json
{
  "plugins": ["jotai-babel/plugin-debug-label"]
}
```

```json
{
  "plugins": [
    ["jotai-babel/plugin-debug-label", { "customAtomNames": ["customAtom"] }]
  ]
}
```

### jotai-babel/preset

두 플러그인을 모두 담은 프리셋이다.

```json
{
  "presets": ["jotai-babel/preset"]
}
```

```json
{
  "presets": [["jotai-babel/preset", { "customAtomNames": ["customAtom"] }]]
}
```

## Rolldown

> 원문: https://jotai.org/docs/tools/rolldown

실험적 플러그인이며 이슈는 [jotai-rolldown](https://github.com/jotaijs/jotai-rolldown) 저장소에 올린다. React Refresh 지원과 DevTools 지원(debugLabel)을 추가한다.

```bash
npm install --save-dev jotai-rolldown
```

```ts
// rolldown.config.ts
import jotai from 'jotai-rolldown'
import { defineConfig } from 'rolldown'

export default defineConfig({
  plugins: [jotai()],
})
```

```ts
// vite.config.ts
import jotai from 'jotai-rolldown'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [jotai()],
})
```

| 옵션 | 타입 | 기본값 | 설명 |
| --- | --- | --- | --- |
| `reactRefresh` | `boolean` | 개발 환경에서 `true` | React Refresh 지원 |
| `debugLabel` | `boolean` | 개발 환경에서 `true` | 식별자 기반 `debugLabel` 자동 추가(SWC/Babel 플러그인과 같은 변환) |
| `atomNames` | `string[]` | `[]` | 플러그인이 인식할 커스텀 atom 함수 이름 |

## Devtools

> 원문: https://jotai.org/docs/tools/devtools

```bash
npm install jotai-devtools
```

- `<DevTools/>`는 프로덕션 빌드에서 tree-shaking되도록 최적화되어 있고 비프로덕션 환경에서만 동작함
- 훅도 개발 전용이며 비프로덕션 환경에서 동작하도록 설계됨
- `@emotion/react`에서 네이티브 CSS로 옮겨 간 마이그레이션 가이드가 저장소에 있음

### UI DevTools

UI 기반 DevTools를 쓰려면 `jotai-babel` 플러그인을 함께 쓰는 것이 강력히 권장된다(선택 사항). 프리셋에는 atom 핫 리로드를 위한 `plugin-react-refresh`와 debugLabel 자동 추가를 위한 `plugin-debug-label`이 들어 있다.

```ts
{
  "presets": [
    'jotai-babel/preset'
  ]
}
```

Vite + React 프로젝트 예시는 다음과 같다.

```ts
// vite.config.ts
export default defineConfig({
  plugins: [
    react({
      babel: {
        presets: ['jotai-babel/preset'],
      },
    }),
  ],
})
```

Vite 8에서는 `@rolldown/plugin-babel`과 `@babel/core`를 추가로 설치하고 아래처럼 쓴다.

```bash
npm install -D @rolldown/plugin-babel @babel/core
```

```ts
// vite.config.ts
import babel from '@rolldown/plugin-babel'

export default defineConfig({
  plugins: [
    react(),
    babel({
      presets: ['jotai-babel/preset'],
    }),
  ],
})
```

Next.js에서는 UI CSS와 컴포넌트가 제대로 트랜스파일되도록 `transpilePackages`를 켠다.

```ts
// next.config.ts
const nextConfig = {
  transpilePackages: ['jotai-devtools'],
}

module.exports = nextConfig
```

### props

```ts
type DevToolsProps = {
  // 기본값 false
  isInitialOpen?: boolean
  // 커스텀 스토어 전달
  store?: Store
  // 기본값 light
  theme?: 'dark' | 'light'
  // 트리거 버튼 위치, 기본값 bottom-left
  position?: 'top-right' | 'top-left' | 'bottom-right' | 'bottom-left'
  // CSP에서 jotai-devtools 인라인 스타일을 허용하기 위한 nonce
  nonce?: string
  options?: {
    // atomWithStorage, atomWithLocation 등 atom 생성기가 내부 상태 관리에 쓰는 private atom 표시 여부
    // 기본값 false
    shouldShowPrivateAtoms?: boolean
    // Atom Viewer, Timeline 탭 등에서 JSON 트리를 처음부터 펼칠지 여부
    // 기본값 false
    shouldExpandJsonTreeViewInitially?: boolean
    // 타임 트래블 재생 단계 간격(ms), 기본값 750
    timeTravelPlaybackInterval?: number
    // 이력에 보관할 스냅샷 최대 개수. 클수록 메모리를 더 씀
    // 기본값 Infinity, 권장 ~30
    snapshotHistoryLimit?: number
  }
}
```

### 사용

```tsx
// provider-less
import { DevTools } from 'jotai-devtools'
import 'jotai-devtools/styles.css'

const App = () => {
  return (
    <>
      <DevTools />
      {/* 앱 */}
    </>
  )
}
```

```tsx
// Provider와 함께
import { createStore } from 'jotai'
import { DevTools } from 'jotai-devtools'
import 'jotai-devtools/styles.css'

const customStore = createStore()

const App = () => {
  return (
    <Provider store={customStore}>
      <DevTools store={customStore} />
      {/* 앱 */}
    </Provider>
  )
}
```

### useAtomsDebugValue

모든 atom 값을 React DevTools에 보여 주는 훅이다. 내부적으로 DEV 모드에서만 효과가 있는 `useDebugValue`를 쓰며, 훅이 있는 위치에서 접근 가능한 모든 atom을 잡는다.

```ts
function useAtomsDebugValue(options?: {
  store?: Store
  enabled?: boolean
}): void
```

```tsx
import { useAtomsDebugValue } from 'jotai-devtools/utils'

const textAtom = atom('hello')
textAtom.debugLabel = 'textAtom'

const lenAtom = atom((get) => get(textAtom).length)
lenAtom.debugLabel = 'lenAtom'

const TextBox = () => {
  const [text, setText] = useAtom(textAtom)
  const [len] = useAtom(lenAtom)
  return (
    <span>
      <input value={text} onChange={(e) => setText(e.target.value)} />({len})
    </span>
  )
}

const DebugAtoms = () => {
  useAtomsDebugValue()
  return null
}

const App = () => (
  <Provider>
    <DebugAtoms />
    <TextBox />
  </Provider>
)
```

### useAtomDevtools

특정 atom을 Redux DevTools 확장에 연결하는 훅이다.

```ts
function useAtomDevtools<Value>(
  anAtom: WritableAtom<Value, Value>,
  options?: {
    store?: Store
    name?: string
    enabled?: boolean
  },
): void
```

- 제네릭 타입 파라미터로 atom에 저장된 타입을 받음
- `anAtom`은 DevTools 인스턴스에 연결할 atom, `name`은 인스턴스의 디버그 라벨이며 없으면 `atom.debugLabel`을 씀

```ts
import { useAtomDevtools } from 'jotai-devtools/utils'

export interface Task {
  label: string
  complete: boolean
}

export const tasksAtom = atom<Task[]>([])

// name 파라미터가 없으면 이 값을 씀
tasksAtom.debugLabel = 'Tasks'

export const useTasksDevtools = () => {
  // atom만 넘겨 호출
  useAtomDevtools(tasksAtom)

  // 타입 파라미터 지정
  useAtomDevtools<Task[]>(tasksAtom)

  // 같은 atom에 DevTools 인스턴스 두 개를 이름으로 구분해 연결
  useAtomDevtools(tasksAtom, 'Tasks (Instance 1)')
  useAtomDevtools(tasksAtom, 'Tasks (Instance 2)')
}
```

### useAtomsDevtools

실험적 훅이며 `process.env.NODE_ENV !== 'production'`에서만 동작한다. `useAtomDevtools`의 전체 버전으로, 특정 atom 대신 스토어의 모든 atom을 보여 준다.

```ts
function useAtomsDevtools(
  name: string,
  options?: {
    store?: Store
    enabled?: boolean
  },
): void
```

- `name`은 Redux DevTools 인스턴스 이름임
- 한계: 소비되는 atom은 React 트리에서 `useAtomsDevtools`를 쓰는 컴포넌트보다 아래에 있어야 함. 아래 `AtomsDevtools` 컴포넌트 형태가 모범 사례임

```tsx
const countAtom = atom(0)
const doubleCountAtom = atom((get) => get(countAtom) * 2)

function Counter() {
  const [count, setCount] = useAtom(countAtom)
  const [doubleCount] = useAtom(doubleCountAtom)
  ...
}

const AtomsDevtools = ({ children }) => {
  useAtomsDevtools('demo')
  return children
}

export default function App() {
  return (
    <AtomsDevtools>
      <Counter />
    </AtomsDevtools>
  )
}
```

### useAtomsSnapshot

`process.env.NODE_ENV !== 'production'`에서만 동작하고 프로덕션에서는 정적인 빈 값을 반환한다. 현재 마운트된 atom과 그 상태의 스냅샷을 찍는다.

```ts
function useAtomsSnapshot(options?: { store?: Store }): AtomsSnapshot
```

- 반환값 `AtomsSnapshot`은 사실상 `Map<AnyAtom, unknown>`이라 Map API로 순회할 수 있음
- 디버깅과 DevTools 용도이며, 모든 상태 변화에 리렌더링하므로 주의해서 씀

```tsx
import { Provider } from 'jotai'
import { useAtomsSnapshot } from 'jotai-devtools/utils'

const RegisteredAtoms = () => {
  const atoms = useAtomsSnapshot()

  return (
    <div>
      <p>Atom count: {atoms.size}</p>
      <div>
        {Array.from(atoms).map(([atom, atomValue]) => (
          <p key={`${atom}`}>{`${atom.debugLabel}: ${atomValue}`}</p>
        ))}
      </div>
    </div>
  )
}
```

### useGotoAtomsSnapshot

`process.env.NODE_ENV !== 'production'`에서만 동작하고 프로덕션에서는 빈 함수처럼 동작한다. 넘긴 스냅샷에 맞춰 현재 Jotai 상태를 갱신하는 콜백을 반환한다.

```ts
function useGotoAtomsSnapshot(options?: {
  store?: Store
}): (values: Iterable<readonly [AnyAtom, unknown]>) => void
```

```tsx
import { Provider } from 'jotai'
import { useAtomsSnapshot, useGotoAtomsSnapshot } from 'jotai-devtools/utils'

const petAtom = atom('cat')
const colorAtom = atom('blue')

const UpdateSnapshot = () => {
  const snapshot = useAtomsSnapshot()
  const goToSnapshot = useGotoAtomsSnapshot()
  return (
    <button
      onClick={() => {
        const newSnapshot = new Map(snapshot)
        newSnapshot.set(petAtom, 'dog')
        newSnapshot.set(colorAtom, 'green')
        goToSnapshot(newSnapshot)
      }}
    >
      Go to snapshot
    </button>
  )
}
```

## Skill

> 원문: https://jotai.org/docs/tools/skill

코딩 에이전트가 atom 기반 코드를 작성·리뷰하도록 돕는 스킬이다. atom 설계, 파생 atom, write-only 액션 atom, 비동기 atom, Provider/store 사용, 렌더 성능, TypeScript, 테스트, 유틸리티와 확장을 안내한다. 피드백과 이슈는 [jotai-skills](https://github.com/jotaijs/jotai-skills) 저장소에 올린다.

```bash
npx skills add jotaijs/jotai-skills --skill jotai

# 특정 에이전트에 설치
npx skills add jotaijs/jotai-skills --skill jotai --agent codex
npx skills add jotaijs/jotai-skills --skill jotai --agent claude-code

# 전역 설치
npx skills add jotaijs/jotai-skills --skill jotai --global
```

설치 후에는 아래처럼 Jotai 관련 요청을 하면 된다.

```text
Review the form atom design.
Refactor React Context state into atoms.
Reduce unrelated atom rerenders.
Use the Jotai skill to help migrate this project from Jotai v2 to v3.
```
