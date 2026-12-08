# Jotai 소개와 Core API

## 문서 개요 (Documentation)

> 원문: https://jotai.org/docs

Jotai는 React 전역 상태를 atom 단위로 관리하는 라이브러리다. 단순한 `useState` 대체재로 시작해 요구사항이 복잡한 엔터프라이즈 애플리케이션까지 같은 방식으로 확장할 수 있다. 이 노트는 2026년 12월 기준 공식 문서(Jotai v3, npm `latest` 3.1.0)를 바탕으로 한다. v2에서 올라오는 경우 [v3 마이그레이션 가이드](./03_guides_and_recipes.md)를 먼저 확인한다.

### 특징

- 최소한의 코어 API(약 2kb)
- 다양한 유틸리티와 확장 제공
- TypeScript 중심 설계
- Next.js, Waku, Remix, React Native에서 동작함

### 문서 구성

공식 문서는 아래 섹션으로 나뉜다. 이 노트는 Introduction과 Basics, Core를 이 파일에, Utilities·Extensions·Third-party·Tools를 `02_utilities_and_extensions.md`에, Guides와 Recipes를 `03_guides_and_recipes.md`에 정리한다.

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
