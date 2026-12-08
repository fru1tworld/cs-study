# Jotai 소개, Core API, 유틸리티

## 문서 개요 (Documentation)

> 원문: https://jotai.org/docs

Jotai는 React 전역 상태를 atom 단위로 관리하는 라이브러리다. 단순한 `useState` 대체재로 시작해 요구사항이 복잡한 엔터프라이즈 애플리케이션까지 같은 방식으로 확장할 수 있다. 이 노트는 2026년 12월 기준 공식 문서(Jotai v3, npm `latest` 3.1.0)를 바탕으로 한다. v2에서 올라오는 경우 [v3 마이그레이션 가이드](./03_guides_and_recipes.md)를 먼저 확인한다.

### 특징

- 최소한의 코어 API(약 2kb)
- 다양한 유틸리티와 확장 제공
- TypeScript 중심 설계
- Next.js, Waku, Remix, React Native에서 동작함

### 문서 구성

공식 문서는 아래 섹션으로 나뉜다. 이 노트는 Introduction·Basics·Core·Utilities를 이 파일에, Extensions·Third-party·Tools를 `02_extensions_and_tools.md`에, Guides와 Recipes를 `03_guides_and_recipes.md`에 정리한다.

| 섹션 | 내용 |
| --- | --- |
| Core | 메인 번들 `jotai`가 내보내는 최소 API(`atom`, `useAtom`, Store, Provider) |
| Utilities | `jotai/utils` 번들의 부가 함수(`atomWithStorage` 등) |
| Extensions | 공식 유지보수 확장(`atomWithQuery`, `atomWithMachine` 등) |
| Third-party | 커뮤니티 패키지 |
| Tools | React Fast Refresh, 디버그 라벨을 위한 SWC/Babel 플러그인과 DevTools |
| Basics | 기본 개념, 다른 라이브러리와의 비교, 예제 |
| Guides | TypeScript, React 프레임워크 연동, 기본 패턴 |
| Recipes | 고급 패턴 |

### 엔트리 포인트

v3 패키지의 `exports`는 아래 공개 엔트리 포인트만 노출한다. 패키지 내부 파일을 직접 import하는 방식은 더 이상 동작하지 않는다.

| 엔트리 | 내용 |
| --- | --- |
| `jotai` | `jotai/vanilla` + `jotai/react`를 합친 메인 번들 |
| `jotai/utils` | `jotai/vanilla/utils` + `jotai/react/utils` |
| `jotai/vanilla` | React에 의존하지 않는 `atom`, `createStore`, `getDefaultStore` |
| `jotai/vanilla/utils` | `atomWithStorage`, `unwrap`, `splitAtom` 등 atom 생성 유틸 |
| `jotai/vanilla/internals` | 스토어 내부 구현(라이브러리 작성자용) |
| `jotai/react` | `Provider`, `useStore`, `useAtom`, `useAtomValue`, `useSetAtom` 등 훅 |
| `jotai/react/utils` | `useResetAtom`, `useAtomCallback`, `useHydrateAtoms` |

### v3 기준 `jotai/utils` 구성

v3에서 유틸리티 구성이 일부 바뀌었다. 현재 `jotai/utils`가 내보내는 API와 제거된 API는 다음과 같다.

| 구분 | API |
| --- | --- |
| atom 생성(`jotai/vanilla/utils`) | `atomWithStorage`, `createJSONStorage`, `unstable_withStorageValidator`, `atomWithObservable`, `unwrap`, `atomWithLazy`, `atomWithReset`, `RESET`, `atomWithDefault`, `atomWithRefresh`, `atomWithReducer`, `selectAtom`, `splitAtom`, `freezeAtom` |
| 훅(`jotai/react/utils`) | `useHydrateAtoms`, `useResetAtom`, `useAtomCallback` |
| v3에서 제거 | `atomFamily`(`jotai-family`로 이동), `loadable`(`unwrap`으로 대체), `useReducerAtom`(레시피로 대체), `freezeAtomCreator`, `jotai/babel`(`jotai-babel`로 이동) |

`selectAtom`, `splitAtom`, `atomWithReducer`, `useAtomCallback` 문서와 일부 확장·가이드 문서는 사이트 내비게이션에서 숨겨진(`published: false`) 상태지만 URL로는 접근할 수 있고 API도 그대로 제공된다.

## 개념 (Concepts)

> 원문: https://jotai.org/docs/basics/concepts

Jotai는 React 개발의 기본으로 돌아가 모든 것을 단순하게 유지하도록 돕는 라이브러리를 지향한다.

### 처음부터 생각하기

React 세계는 컴포넌트라는 작은 엔티티의 집합이고, 각 컴포넌트는 자기 상태를 가진다. 컴포넌트를 서로 상호작용하도록 구성하면 앱이 된다. Jotai 세계에도 atom이라는 작은 엔티티가 있고 atom도 각자 상태를 가진다. atom을 조합하면 앱 상태가 된다.

Jotai는 모든 것을 atom으로 본다. 객체나 배열을 필터링·정렬해야 한다면 단순한 atom에서 파생된 또 다른 단순한 atom을 만들면 된다. 예를 들어 온라인 친구와 오프라인 친구 탭이 있는 페이지라면 공통 원천에서 파생된 atom 두 개를 둔다.

```ts
const dumbAtom = atom([{ name: 'Friend 1', online: false }])
const onlineAtom = atom((get) => get(dumbAtom).filter((item) => item.online))
const offlineAtom = atom((get) => get(dumbAtom).filter((item) => !item.online))
```

- 이런 파생은 원하는 만큼 계속 쌓을 수 있음
- 비동기 atom을 쓰면 내장된 Suspense 연동으로 컴포넌트를 일시 중단(suspend)할 수 있음

## 비교 (Comparison)

> 원문: https://jotai.org/docs/basics/comparison

Jotai는 React의 불필요한 리렌더링(extra re-render) 문제를 해결하려고 만들어졌다. 불필요한 리렌더링이란 렌더 결과가 같아서 사용자가 차이를 볼 수 없는데도 렌더 과정이 실행되는 것을 말한다.

React Context(`useContext` + `useState`)로 이 문제를 풀려면 컨텍스트가 많이 필요하고 다음 문제가 생긴다.

- Provider 지옥: 루트 컴포넌트에 컨텍스트 Provider가 잔뜩 쌓임. 기술적으로 문제는 없고 서브트리마다 다른 컨텍스트를 주고 싶을 때는 바람직하기도 함
- 동적 추가·삭제: 런타임에 새 컨텍스트를 추가하려면 Provider를 새로 넣어야 하고, 그러면 자식이 다시 마운트됨

전통적인 하향식(top-down) 해법은 selector 함수다. [use-context-selector](https://github.com/dai-shi/use-context-selector)가 그 예인데, selector가 리렌더링을 막으려면 참조가 같은 값을 반환해야 하므로 보통 메모이제이션이 필요하다.

Jotai는 Recoil에서 영감을 받은 atom 모델로 상향식(bottom-up) 접근을 택한다. atom을 조합해 상태를 만들고 atom 의존성을 기준으로 렌더링을 최적화하므로 메모이제이션이 필요 없다. 원칙은 두 가지다.

- Primitive: 기본 API가 `useState`처럼 단순함
- Flexible: atom이 다른 atom을 파생해 그래프를 이루고, 임의의 다른 atom이 atom을 갱신할 수도 있음. 복잡한 상태 모델을 추상화할 수 있음

### React의 useContext와 무엇이 다른가

Jotai 코어 API는 최소한이라 그 위에 유틸리티를 만들기 쉽다. Jotai를 `useContext`의 드롭인 대체재로 볼 수 있지만, 단순함과 최소 API를 지향하면서 `useContext`와 `useState`보다 훨씬 많은 일을 할 수 있다.

컨텍스트로 자식에게 데이터를 공유하던 방식은 상태가 늘어날수록 아래처럼 컨텍스트와 Provider가 같이 늘어난다.

```tsx
// 1. useState 로컬 상태
const Component = () => {
  const [state, setState] = useState(0)
}

// 2. 로컬 상태를 끌어올려 컨텍스트로 공유
const StateContext = createContext()
const Parent = ({ children }) => {
  return (
    <StateContext.Provider value={useState(0)}>
      {children}
    </StateContext.Provider>
  )
}
const Component = () => {
  const [state, setState] = useContext(StateContext)
}

// 3. 상태와 컨텍스트가 여러 개
const State1Context = createContext()
const State2Context = createContext()
const Parent = ({ children }) => (
  <State1Context.Provider value={useState(0)}>
    <State2Context.Provider value={useState(0)}>
      {children}
    </State2Context.Provider>
  </State1Context.Provider>
)
const Component1 = () => {
  const [state, setState] = useContext(State1Context)
}
const Component2 = () => {
  const [state, setState] = useContext(State2Context)
}
```

Jotai에서는 여러 컨텍스트 대신 atom을 쓴다.

```tsx
import { Provider, atom, useAtom } from 'jotai'

const atom1 = atom(0)
const atom2 = atom(0)

// 선택 사항: useContext처럼 Provider를 쓸 수 있지만,
// 하나만 필요하면 생략해도 되고 그때는 기본 스토어를 씀(provider-less 모드)
const Parent = ({ children }) => {
  return <Provider>{children}</Provider>
}
const Component1 = () => {
  const [state, setState] = useAtom(atom1)
}
const Component2 = () => {
  const [state, setState] = useAtom(atom2)
}
```

### Zustand와 무엇이 다른가

| 항목 | Jotai | Zustand |
| --- | --- | --- |
| 이름 | 일본어로 "상태" | 독일어로 "상태" |
| 비유 | Recoil과 비슷함 | Redux와 비슷함 |
| 상태 위치 | 컨텍스트 우선, 모듈 차선 | 모듈 우선, 컨텍스트 차선 |
| 상태 구조 | atom의 조합(상향식) | 하나의 객체(하향식) |

- 둘 다 모듈 수준이나 컨텍스트 수준에 존재할 수 있는 스토어를 가짐
- 핵심 차이는 상태 모델임. Zustand는 단일 스토어(여러 스토어를 만들 수는 있음)이고, Jotai는 primitive atom을 조합함. 결국 프로그래밍 멘탈 모델의 문제임
- 선택 기준
  - `useState` + `useContext` 대체재가 필요하면 Jotai가 잘 맞음
  - 단순한 모듈 상태를 원하면 Zustand가 잘 맞음
  - 코드 스플리팅이 중요하면 Jotai가 유리함
  - Redux DevTools를 선호하면 Zustand가 좋음
  - Suspense를 활용하려면 Jotai를 씀

### Recoil과 무엇이 다른가

원문은 저자가 Recoil에 익숙하지 않아 편향되거나 부정확할 수 있다는 단서를 달고 있다.

- 개발 주체: Jotai는 Poimandres(구 react-spring) 조직의 몇몇 개발자가 공동 개발하고, Recoil은 Facebook 팀이 개발함
- 기반 철학: Jotai는 배우기 쉬운 primitive API에 집중하고 의견을 강요하지 않음(Zustand와 같은 철학). Recoil은 다양한 캐시 전략을 갖춘 올인원임
- 기술 차이: Jotai는 atom 객체의 참조 동일성에 의존하고, Recoil은 atom의 문자열 키에 의존함
- 선택 기준
  - 새로운 것을 배우고 싶다면 어느 쪽이든 괜찮음
  - Zustand를 좋아한다면 Jotai도 편할 것임
  - React Context 대안이 필요하면 Jotai로 충분함
  - React 밖에서 atom을 읽고 써야 하면 Jotai의 store API를 쓰면 됨
  - 새 라이브러리를 만들려 한다면 Jotai가 좋은 primitive를 제공함
  - 그 외에는 목표와 기본 기법이 비슷하므로 둘 다 써 보기를 권함

## 쇼케이스 (Showcase)

> 원문: https://jotai.org/docs/basics/showcase

공식 문서가 소개하는 예제 목록이다. 저장소 `examples/` 디렉터리나 CodeSandbox에서 열 수 있다.

| 예제 | 내용 |
| --- | --- |
| Text Length | 입력한 텍스트의 길이와 대문자 변환을 보여 줌 |
| Hacker News | 뉴스 기사를 보여 주고 Next로 다음 기사를 불러옴 |
| Todos | 할 일을 추가하고 완료 체크, Completed/Incompleted 필터 전환 |
| Todos with atomFamily and localStorage | `atomFamily`와 localStorage로 할 일 목록을 저장·복원 |
| Clock with Next.js | Next.js와 Jotai로 만든 UTC 전자시계 |
| Tic Tac Toe | Jotai로 구현한 틱택토 게임 |
| React Three Fiber demo | react-three-fiber와 Jotai를 함께 쓰는 간단한 데모 |

## 함수형 프로그래밍과 Jotai (Functional programming and Jotai)

> 원문: https://jotai.org/docs/basics/functional-programming-and-jotai

### 예상 밖의 유사성

getter 함수를 오래 보고 있으면 JavaScript의 어떤 문법과 닮았다는 것을 알 수 있다.

```tsx
const nameAtom = atom('Visitor')
const countAtom = atom(1)
const greetingAtom = atom((get) => {
  const name = get(nameAtom)
  const count = get(countAtom)
  return (
    <div>
      Hello, {name}! You have visited this page {count} times.
    </div>
  )
})
```

`async`–`await`와 비교하면 구조가 거의 같다.

```tsx
const namePromise = Promise.resolve('Visitor')
const countPromise = Promise.resolve(1)
const greetingPromise = (async function () {
  const name = await namePromise
  const count = await countPromise
  return (
    <div>
      Hello, {name}! You have visited this page {count} times.
    </div>
  )
})()
```

우연이 아니다. atom과 Promise는 모두 함수형 프로그래밍의 모나드(Monad)이고, `greetingAtom`과 `greetingPromise`에 쓰인 문법은 더 평범한 모나드 인터페이스에 대한 문법 설탕인 do-notation에 해당한다.

### 모나드에 대해

모나드 인터페이스 덕분에 `greetingAtom`을 `nameAtom`과 `countAtom`으로, `greetingPromise`를 `namePromise`와 `countPromise`로 정의할 수 있다. 어떤 구조(`Atom`, `Promise` 등)가 아래 함수를 구현할 수 있으면 모나드다. 배열에 대해 `of`, `map`, `join`을 구현해 보는 것도 좋은 연습이다.

```ts
type SomeMonad<T> = /* 예를 들어... */ Array<T>
declare function of<T>(plainValue: T): SomeMonad<T>
declare function map<T, V>(
  anInstance: SomeMonad<T>,
  transformContents: (contents: T) => V,
): SomeMonad<V>
declare function join<T>(nestedInstances: SomeMonad<SomeMonad<T>>): SomeMonad<T>
```

Promise와 atom이 같은 뿌리를 공유하므로 많은 패턴과 모범 사례를 서로 재사용할 수 있다.

### 시퀀싱 (Sequencing)

콜백 지옥의 문제는 보일러플레이트와 들여쓰기만이 아니었다. 네트워크 호출 네 개를 기다려야 한다면 아래 같은 코드가 흔했다.

```ts
const nPending = 4
const results: string[]
function callback(err, data) {
  if (err) throw err
  results.push(data)
  if (results.length === nPending) {
    // results로 무언가 처리...
  }
}
```

결과 타입이 서로 다르거나 순서가 중요하면 일이 훨씬 많아지고, 이 로직이 사용처마다 중복되어 실수하기 쉽다. ES6부터는 `Promise.all`을 쓰면 된다.

```ts
declare function promiseAll<T>(promises: Array<Promise<T>>): Promise<Array<T>>
```

`Promise.all`은 `Array`와 `Promise`의 위치를 "재배열"한다. 이 개념(sequencing)은 모든 모나드–Traversable 쌍에 구현할 수 있고, 배열을 포함한 많은 컬렉션이 Traversable이다. atom과 배열에 특화하면 다음과 같다.

```ts
function sequenceAtomArray<T>(atoms: Array<Atom<T>>): Atom<Array<T>> {
  return atom((get) => atoms.map(get))
}
```

### 정리

모나드는 수학자들에게는 60년, 프로그래머들에게는 40년 동안 관심 대상이었다. 원문은 참고 자료로 Stepan Parunashvili의 *Inventing Monads*, ThatsNoMoon의 *How Monads Solve Problems*, Haskell 위키의 모나드 튜토리얼 목록과 Typeclassopedia를 소개한다. Promise로 익힌 요령이 `Promise.all`과 `sequenceAtomArray`처럼 atom에도 그대로 옮겨질 수 있다.

- 각주: ES6 Promise는 다른 Promise를 중첩할 수 없어(`Promise<Promise<number>>`가 `Promise<number>`와 의미상 같음) 완전한 모나드는 아님. 그래서 `.map`과 `.flatMap` 대신 `.then` 하나만 있고, "모나딕(monadic)"하다고 표현하는 편이 정확함
- 반면 ES6 Array는 법칙을 모두 만족하는 모나드임

## atom

> 원문: https://jotai.org/docs/core/atom

`atom` 함수는 atom config를 만든다. "config"라고 부르는 이유는 이것이 정의일 뿐 아직 값을 갖지 않기 때문이다. 문맥이 분명하면 그냥 "atom"이라고도 부른다.

- atom config는 불변(immutable) 객체임
- atom config는 값을 들고 있지 않고, atom 값은 스토어에 존재함

### primitive atom

primitive atom(config)을 만들려면 초기값만 주면 된다.

```ts
import { atom } from 'jotai'

const priceAtom = atom(10)
const messageAtom = atom('hello')
const productAtom = atom({ id: 12, name: 'good stuff' })
```

### 파생 atom

파생 atom(derived atom)은 세 가지 패턴이 있다. read 함수와 선택적인 write 함수를 넘겨 만든다.

- Read-only atom
- Write-only atom
- Read-Write atom

```ts
const readOnlyAtom = atom((get) => get(priceAtom) * 2)
const writeOnlyAtom = atom(
  null, // 첫 번째 인자로 null을 넘기는 것이 관례
  (get, set, update) => {
    // update는 이 atom을 갱신할 때 받는 단일 값
    set(priceAtom, get(priceAtom) - update.discount)
    // 두 번째 인자로 함수를 넘길 수도 있음
    // 함수는 atom의 현재 값을 첫 번째 인자로 받아 호출됨
    set(priceAtom, (price) => price - update.discount)
  },
)
const readWriteAtom = atom(
  (get) => get(priceAtom) * 2,
  (get, set, newPrice) => {
    set(priceAtom, newPrice / 2)
    // 동시에 원하는 만큼 많은 atom을 set할 수 있음
  },
)
```

- read 함수의 `get`: atom 값을 읽음. 반응형이며 읽은 의존성이 추적됨
- write 함수의 `get`: atom 값을 읽지만 추적되지 않음. Jotai v1 API에서는 아직 resolve되지 않은 비동기 값을 읽을 수 없었음
- write 함수의 `set`: atom 값을 씀. 대상 atom의 write 함수를 호출함
- write 함수 안에서 스토어 메서드(`store.get`, `store.set`, `store.sub`)를 쓰는 것은 권장하지 않음. 지원하지 않는 사용법이고 동작이 바뀔 수 있으므로 `get`과 `set`을 써야 함

### 렌더 함수 안에서 atom을 만들 때의 주의점

atom config는 어디서든, 동적으로도 만들 수 있지만 참조 동일성이 중요하다. 렌더 함수 안에서 atom을 만들려면 `useMemo`나 `useRef`로 안정적인 참조를 확보해야 한다. 둘 중 무엇을 쓸지 애매하면 `useMemo`를 쓴다. 그렇지 않으면 `useAtom`과 함께 무한 루프가 생길 수 있다.

```tsx
const Component = ({ value }) => {
  const valueAtom = useMemo(() => atom({ value }), [value])
  // ...
}
```

### 시그니처

```ts
// primitive atom
function atom<Value>(initialValue: Value): PrimitiveAtom<Value>

// read-only atom
function atom<Value>(read: (get: Getter) => Value): Atom<Value>

// 쓰기 가능한 파생 atom
function atom<Value, Args extends unknown[], Result>(
  read: (get: Getter) => Value,
  write: (get: Getter, set: Setter, ...args: Args) => Result,
): WritableAtom<Value, Args, Result>

// write-only 파생 atom
function atom<Value, Args extends unknown[], Result>(
  read: Value,
  write: (get: Getter, set: Setter, ...args: Args) => Result,
): WritableAtom<Value, Args, Result>
```

- `initialValue`: 값이 바뀌기 전까지 atom이 반환하는 초기값
- `read`: atom을 읽을 때마다 평가되는 함수. 시그니처는 `(get) => Value`이고, `get`은 atom config를 받아 Provider(스토어)에 저장된 값을 반환함. 의존성이 추적되므로 `get`으로 한 번이라도 읽은 atom의 값이 바뀌면 `read`가 다시 평가됨
- `write`: 주로 atom 값을 변경하는 함수. `useAtom`이 반환하는 쌍의 두 번째 값(`useAtom()[1]`)을 호출할 때마다 실행됨. primitive atom의 기본 write는 해당 atom 값을 바꾸는 것임. 시그니처는 `(get, set, ...args) => Result`
  - `get`은 위와 비슷하지만 의존성을 추적하지 않음
  - `set`은 atom config와 새 값을 받아 Provider의 atom 값을 갱신함
  - `...args`는 `useAtom()[1]`을 호출할 때 넘긴 인자들임
  - `Result`는 write 함수의 반환값임

```ts
const primitiveAtom = atom(initialValue)
const derivedAtomWithRead = atom(read)
const derivedAtomWithReadWrite = atom(read, write)
const derivedAtomWithWriteOnly = atom(null, write)
```

atom은 쓰기 가능한 atom과 읽기 전용 atom 두 종류로 나뉜다. primitive atom은 항상 쓰기 가능하고, 파생 atom은 `write`를 지정했을 때만 쓰기 가능하다. primitive atom의 `write`는 `React.useState`의 `setState`와 같다.

### `debugLabel` 속성

생성된 atom config에는 선택적으로 `debugLabel` 속성을 붙일 수 있다. 디버깅할 때 atom을 표시하는 이름으로 쓰인다. 라벨이 유일할 필요는 없지만 서로 구별되게 짓는 것이 좋다. 자세한 내용은 디버깅 가이드에서 다룬다.

### `onMount` 속성

atom config에는 선택적으로 `onMount` 속성을 붙일 수 있다. `onMount`는 `setAtom` 함수를 받고, 선택적으로 `onUnmount` 함수를 반환한다.

- `onMount`는 atom이 Provider에서 처음 구독될 때 호출됨
- `onUnmount`는 더 이상 구독되지 않을 때 호출됨
- React Strict Mode 같은 경우에는 atom이 언마운트된 직후 바로 다시 마운트될 수 있음

```tsx
const anAtom = atom(1)
anAtom.onMount = (setAtom) => {
  console.log('atom is mounted in provider')
  setAtom((c) => c + 1) // 마운트 시 카운트 증가
  return () => { ... } // 선택적으로 onUnmount 함수 반환
}

const Component = () => {
  // 아래 경우에는 컴포넌트가 마운트될 때 onMount가 호출됨
  useAtom(anAtom)
  useAtomValue(anAtom)

  // 아래 경우에는 atom을 구독하지 않으므로 onMount가 호출되지 않음
  useSetAtom(anAtom)
  useAtomCallback(
    useCallback((get) => get(anAtom), []),
  )
  // ...
}
```

`setAtom`을 호출하면 atom의 `write`가 실행된다. 따라서 `write`를 직접 정의하면 마운트 시 동작을 바꿀 수 있다.

```ts
const countAtom = atom(1)
const derivedAtom = atom(
  (get) => get(countAtom),
  (get, set, action) => {
    if (action.type === 'init') {
      set(countAtom, 10)
    } else if (action.type === 'inc') {
      set(countAtom, (c) => c + 1)
    }
  },
)
derivedAtom.onMount = (setAtom) => {
  setAtom({ type: 'init' })
}
```

### 고급 API: read 함수의 `options`

Jotai v2부터 `read` 함수는 두 번째 인자로 `options`를 받는다.

#### `options.signal`

[AbortController](https://developer.mozilla.org/en-US/docs/Web/API/AbortController)를 이용해 비동기 함수를 중단할 수 있다. 새 계산(`read` 함수 호출)이 시작되기 전에 abort가 발생한다.

```ts
const readOnlyDerivedAtom = atom(async (get, { signal }) => {
  // signal로 함수를 중단
})

const writableDerivedAtom = atom(
  async (get, { signal }) => {
    // signal로 함수를 중단
  },
  (get, set, arg) => {
    // ...
  },
)
```

- `signal`은 `AbortSignal`임
- `signal.aborted` 불리언을 확인하거나 `addEventListener`로 `abort` 이벤트를 받을 수 있음
- `fetch`에는 `signal`을 그대로 넘기면 됨

#### `options.setSelf`

v2에만 있던 내부 기능이고 v3에서 제거되었다. 직접적인 대체재는 없으며 용도에 따라 `onMount`나 `jotai-effect`로 대신한다.

### 예제: signal을 쓰는 비동기 atom

```tsx
import { Suspense } from 'react'
import { atom, useAtom } from 'jotai'

const userIdAtom = atom(1)
const userAtom = atom(async (get, { signal }) => {
  const userId = get(userIdAtom)
  const response = await fetch(
    `https://jsonplaceholder.typicode.com/users/${userId}?_delay=2000`,
    { signal },
  )
  return response.json()
})

const Controls = () => {
  const [userId, setUserId] = useAtom(userIdAtom)
  return (
    <div>
      User Id: {userId}
      <button onClick={() => setUserId((c) => c - 1)}>Prev</button>
      <button onClick={() => setUserId((c) => c + 1)}>Next</button>
    </div>
  )
}

const UserName = () => {
  const [user] = useAtom(userAtom)
  return <div>User name: {user.name}</div>
}

const App = () => (
  <>
    <Controls />
    <Suspense fallback="Loading...">
      <UserName />
    </Suspense>
  </>
)

export default App
```

- `userIdAtom`이 바뀌면 이전 요청의 signal이 abort되고 새 요청이 시작됨

## useAtom

> 원문: https://jotai.org/docs/core/use-atom

### 훅 선택하기

| 상황 | 훅 |
| --- | --- |
| atom을 읽고 씀 | `useAtom` |
| atom 값만 읽음 | `useAtomValue` |
| 읽지 않고 쓰기만 함(리렌더링 회피) | `useSetAtom` |
| 비동기 atom에서 suspend하지 않고 읽음 | `useAtomValueRaw` (v3) |
| 위와 같되 tearing이 없음(대신 동시성 렌더링 포기) | `useAtomValueRawSync` (v3) |

### useAtom

`useAtom`은 상태에서 atom을 읽는 훅이다. 상태는 atom config를 키로, atom 값을 값으로 갖는 WeakMap이라고 볼 수 있다. React의 `useState`처럼 atom 값과 업데이트 함수를 튜플로 반환하며, `atom()`으로 만든 atom config를 인자로 받는다.

- atom config를 만든 시점에는 연결된 값이 없음
- `useAtom`으로 처음 사용될 때 비로소 초기값이 상태에 저장됨
- 파생 atom이면 read 함수를 호출해 초기값을 계산함
- atom이 더 이상 쓰이지 않으면(사용하던 컴포넌트가 모두 언마운트되고 atom config도 사라지면) 상태의 값은 가비지 컬렉션됨

```ts
const [value, setValue] = useAtom(anAtom)
```

`setValue`는 인자 하나를 받아 atom의 write 함수에 세 번째 인자로 넘긴다. 결과는 write 함수 구현에 따라 달라진다. write 함수를 따로 지정하지 않았으면 넘긴 값이 그대로 atom 값이 된다.

atom 절에서 말했듯 atom을 만들 때는 참조 동일성이 중요하다. 제대로 다루지 않으면 무한 루프가 생긴다.

```tsx
const stableAtom = atom(0)
const Component = () => {
  const [atomValue] = useAtom(atom(0)) // 렌더마다 atom 인스턴스가 새로 만들어져 무한 루프 발생
  const [atomValue] = useAtom(stableAtom) // 문제없음
  const [derivedAtomValue] = useAtom(
    useMemo(
      // 이것도 문제없음
      () => atom((get) => get(stableAtom) * 2),
      [],
    ),
  )
}
```

컴포넌트 호출은 React가 책임지므로 컴포넌트는 여러 번 호출되어도 괜찮도록 멱등이어야 한다. props나 atom이 바뀌지 않았는데도 추가 리렌더링이 보이는 경우가 많은데, 커밋 없는 추가 리렌더링은 React 18 `useReducer`의 기본 동작이므로 예상된 것이다.

### 시그니처

```ts
// primitive 또는 쓰기 가능한 파생 atom
function useAtom<Value, Update>(
  atom: WritableAtom<Value, Update>,
  options?: { store?: Store },
): [Value, SetAtom<Update>]

// read-only atom
function useAtom<Value>(
  atom: Atom<Value>,
  options?: { store?: Store },
): [Value, never]
```

- `options.store`로 Provider 컨텍스트 대신 특정 스토어를 지정할 수 있음
- v2에 있던 `delay` 옵션은 v3에서 제거됨

### atom 의존성이 동작하는 방식

read 함수를 호출할 때마다 의존성(dependencies)과 피의존성(dependents)을 새로 고친다. B가 A에 의존하면 A는 B의 dependency이고 B는 A의 dependent다.

```ts
const uppercaseAtom = atom((get) => get(textAtom).toUpperCase())
```

- atom을 만든 시점에는 의존성이 없음
- 처음 사용될 때 read 함수를 실행해 `uppercaseAtom`이 `textAtom`에 의존한다고 판단하고, `uppercaseAtom`을 `textAtom`의 dependents에 추가함
- `textAtom`이 바뀌어 `uppercaseAtom`의 read 함수를 다시 실행하면 의존성을 다시 만들고(이 예에서는 같음), `textAtom`의 낡은 dependents를 지우고 최신 것으로 교체함

### atom은 필요할 때 만들 수 있음

예제들은 atom을 컴포넌트 밖 전역에 정의하지만, 언제 어디서 atom을 만드는지에 제약은 없다. atom은 객체 참조 동일성으로 식별된다는 점만 기억하면 된다.

- 렌더 함수 안에서 만들면 `useRef`나 `useMemo`로 메모이제이션해야 함. 그렇지 않으면 렌더마다 atom이 새로 만들어짐
- atom을 `useState`나 다른 atom 안에 저장할 수도 있음(atoms in atom 패턴)
- atom을 전역 어딘가에 캐시할 수도 있음
- 파라미터화된 atom에는 `jotai-family`의 `atomFamily`를 씀

### useAtomValue

```tsx
const countAtom = atom(0)

const Counter = () => {
  const setCount = useSetAtom(countAtom)
  const count = useAtomValue(countAtom)

  return (
    <>
      <div>count: {count}</div>
      <button onClick={() => setCount(count + 1)}>+1</button>
    </>
  )
}
```

`useSetAtom`과 짝을 이루는 훅으로, 읽기 전용 atom에 접근할 때 쓰지만 읽기·쓰기 atom의 값을 읽는 데도 쓸 수 있다. 내부적으로 `useAtomValue`는 `useAtomValueRaw`에 React의 `use()`를 더한 것이다. 즉 Promise를 그대로 돌려주지 않고 resolve하면서 suspend한다. React 19에서는 `React.use()`를 쓰고, React 18에서는 이전 방식으로 폴백한다.

#### v3의 미묘한 마운트 타이밍 변화

- v2: `useAtomValue`가 값이 바뀌지 않았어도 마운트 직후 항상 한 번 리렌더링했음. 초기 렌더와 구독 사이에 일어난 업데이트(예: 부모보다 먼저 실행되는 자식의 `useEffect`가 쓴 값)를 잡기 위해서였음
- v3: 구독하는 시점에 값을 확인하고, 바뀐 경우에만 리렌더링함. 그런 업데이트를 여전히 잡으면서도 변화가 없으면 추가 렌더링이 없음

### useAtomValueRaw

v3부터 제공되는 고급 사용자용 훅이다.

```tsx
const countAtom = atom(0)

const Counter = () => {
  const count = useAtomValueRaw(countAtom)
  // ...
}
```

- `useAtomValue`와 같지만 Promise를 resolve하지 않음. 비동기 atom의 값이 Promise 그대로 반환되고 컴포넌트는 절대 suspend하지 않음
- 이펙트 안에서 스토어를 구독하므로 초기 마운트 때 추가 리렌더링이 없음
- 초기 렌더와 구독 사이에 값이 바뀌었으면 구독 시점에 한 번 리렌더링함
- "Raw"는 Promise를 React의 `use()`로 소비하지 않고 그대로 반환한다는 뜻임

### useAtomValueRawSync

역시 v3부터 제공되는 고급 사용자용 훅이다.

```tsx
const countAtom = atom(0)

const Counter = () => {
  const count = useAtomValueRawSync(countAtom)
  // ...
}
```

- 시그니처는 `useAtomValueRaw`와 같고 Promise를 resolve하지 않는 것도 같음
- `useSyncExternalStore`로 구현되어 tearing을 피함
- 대가로 업데이트가 항상 동기적으로 렌더링되어 동시성 렌더링 기능을 활용하지 못함
- "Sync"는 `useSyncExternalStore`를 뜻함

### useSetAtom

atom 값을 읽지 않고 갱신만 해야 할 때 쓴다. `const [, setValue] = useAtom(valueAtom)`은 `valueAtom`이 바뀔 때마다 불필요하게 리렌더링하므로, 성능이 중요하면 `useSetAtom`이 특히 유용하다.

```tsx
const switchAtom = atom(false)

const SetTrueButton = () => {
  const setCount = useSetAtom(switchAtom)
  const setTrue = () => setCount(true)

  return (
    <div>
      <button onClick={setTrue}>Set True</button>
    </div>
  )
}

const SetFalseButton = () => {
  const setCount = useSetAtom(switchAtom)
  const setFalse = () => setCount(false)

  return (
    <div>
      <button onClick={setFalse}>Set False</button>
    </div>
  )
}

export default function App() {
  const state = useAtomValue(switchAtom)

  return (
    <div>
      State: <b>{state.toString()}</b>
      <SetTrueButton />
      <SetFalseButton />
    </div>
  )
}
```

- `SetTrueButton`, `SetFalseButton`은 `switchAtom`이 바뀌어도 리렌더링되지 않음

## Store

> 원문: https://jotai.org/docs/core/store

### createStore

새 빈 스토어를 만드는 함수다. 만든 스토어는 `Provider`에 넘길 수 있다. 스토어에는 세 가지 메서드가 있다.

| 메서드 | 역할 |
| --- | --- |
| `get(atom)` | atom 값을 읽음 |
| `set(atom, ...args)` | atom 값을 씀(atom의 write 호출) |
| `sub(atom, listener)` | atom 변경을 구독하고 구독 해제 함수를 반환 |

이 메서드들을 atom의 write 함수 안에서 쓰는 것은 권장하지 않는다. 지원하지 않는 사용법이고 동작이 바뀔 수 있다.

```tsx
const myStore = createStore()

const countAtom = atom(0)
myStore.set(countAtom, 1)
const unsub = myStore.sub(countAtom, () => {
  console.log('countAtom value is changed to', myStore.get(countAtom))
})
// unsub()으로 구독 해제

const Root = () => (
  <Provider store={myStore}>
    <App />
  </Provider>
)
```

### getDefaultStore

provider-less 모드에서 쓰이는 기본 스토어를 반환한다.

```ts
const defaultStore = getDefaultStore()
```

- React 밖(모듈 코드, 이벤트 리스너 등)에서 provider-less 앱의 상태를 읽고 쓸 때 쓸 수 있음

## Provider

> 원문: https://jotai.org/docs/core/provider

`Provider` 컴포넌트는 컴포넌트 서브트리에 상태를 제공한다. 여러 서브트리에 여러 Provider를 쓸 수 있고 중첩도 가능하다. React Context와 똑같이 동작한다. Provider 없이 atom을 쓰면 기본 상태를 쓰는데, 이것을 provider-less 모드라고 한다.

Provider가 유용한 이유는 세 가지다.

1. 서브트리마다 다른 상태를 제공할 수 있음
2. atom의 초기값을 받을 수 있음(v2부터는 `useHydrateAtoms`나 `store` prop으로 처리)
3. 다시 마운트해서 모든 atom을 초기화할 수 있음

```tsx
const SubTree = () => (
  <Provider>
    <Child />
  </Provider>
)
```

### 시그니처

```ts
const Provider: React.FC<{
  store?: Store
}>
```

atom config는 값을 갖지 않고 atom 값은 별도의 스토어에 있다. Provider는 스토어를 담고 그 아래 컴포넌트 트리에 atom 값을 제공하는 컴포넌트로, React 컨텍스트 Provider처럼 동작한다. Provider를 쓰지 않으면 기본 스토어를 쓰는 provider-less 모드로 동작한다. 컴포넌트 트리마다 다른 atom 값을 가져야 하면 Provider가 필요하다.

```tsx
const Root = () => (
  <Provider>
    <App />
  </Provider>
)
```

### `store` prop

Provider는 서브트리에서 쓸 스토어를 `store` prop으로 받을 수 있다. 지정하지 않으면 Provider가 내부에서 새 스토어를 만든다.

```tsx
const myStore = createStore()

const Root = () => (
  <Provider store={myStore}>
    <App />
  </Provider>
)
```

### useStore

컴포넌트 트리에서 현재 스토어를 반환하는 훅이다. 가장 가까운 Provider의 스토어를, Provider가 없으면 기본 스토어를 반환한다.

```tsx
const Component = () => {
  const store = useStore()
  // ...
}
```

- Provider는 서브트리의 스토어를 가리므로, 서브트리 안에서 바깥 스토어를 쓰려면 훅에 `store` 옵션을 넘기거나 `jotai-scope`를 씀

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

