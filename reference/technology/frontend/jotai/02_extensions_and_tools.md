# Jotai 확장과 도구

공식 확장 패키지(Extensions), 커뮤니티 패키지(Third-party), 개발 도구(Tools)를 정리한다. 확장은 대부분 `jotai-*` 별도 패키지로 설치하며, `atomWith*` 형태의 atom 생성 함수를 제공한다. Redux·Relay·Valtio·Zustand 확장 문서는 사이트 내비게이션에서 숨겨져 있지만 URL로 접근할 수 있다.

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
