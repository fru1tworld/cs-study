# TanStack Query (React) 가이드와 개념

> 기준 버전: `@tanstack/react-query` 5.108.6

## 네트워크 모드 (Network Mode)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/network-mode

TanStack Query는 네트워크 연결이 없을 때 쿼리와 뮤테이션이 어떻게 동작할지를 세 가지 네트워크 모드로 구분한다. 모드는 쿼리/뮤테이션마다 개별로 설정하거나 쿼리/뮤테이션 기본값으로 전역 설정할 수 있다. TanStack Query는 대개 데이터 페칭 라이브러리와 함께 쓰이므로 기본 모드는 `online`이다.

### online 모드

네트워크 연결이 없으면 쿼리와 뮤테이션을 실행하지 않는다. 기본 모드다. 연결이 없어 페칭을 할 수 없으면 쿼리는 현재 `state`(`pending`, `error`, `success`)를 유지하고, 대신 `fetchStatus`가 추가로 노출된다.

- `fetching`: `queryFn`이 실제로 실행 중이며 요청이 진행 중임
- `paused`: 쿼리가 실행되지 않고 연결이 돌아올 때까지 일시 정지됨
- `idle`: 페칭 중도 아니고 일시 정지 상태도 아님
- `isFetching`, `isPaused` 플래그가 이 상태에서 파생되어 편의상 제공됨

로딩 스피너를 보여 주려고 `pending` 상태만 확인하는 것으로는 부족할 수 있다. 처음 마운트될 때 네트워크 연결이 없으면 `state: 'pending'`이면서 `fetchStatus: 'paused'`일 수 있기 때문이다.

- 온라인이라 쿼리가 실행되었는데 페칭 도중 오프라인이 되면 재시도 메커니즘도 일시 정지함
- 일시 정지된 쿼리는 연결이 돌아오면 이어서 실행됨. 이는 `refetch`가 아니라 `continue`이므로 `refetchOnReconnect`(이 모드에서 기본 `true`)와 무관함
- 그 사이 쿼리가 취소되었다면 이어서 실행하지 않음

### always 모드

온라인/오프라인 상태를 무시하고 항상 페칭한다. `AsyncStorage`에서만 읽거나 `queryFn`에서 `Promise.resolve(5)`를 반환하는 경우처럼 쿼리가 동작하는 데 네트워크 연결이 필요 없는 환경이라면 이 모드가 적합하다.

- 네트워크 연결이 없어도 쿼리가 `paused`가 되지 않음
- 재시도도 일시 정지하지 않아 실패하면 `error` 상태가 됨
- 네트워크가 다시 연결되었다는 사실이 stale 쿼리를 리페칭할 좋은 기준이 되지 못하므로 `refetchOnReconnect`의 기본값이 `false`임. 원하면 켤 수 있음

### offlineFirst 모드

앞의 두 모드의 중간으로, `queryFn`을 한 번 실행한 뒤 재시도를 일시 정지한다. 요청을 가로채 캐싱하는 서비스 워커가 있는 오프라인 우선 PWA나, `Cache-Control` 헤더를 통한 HTTP 캐싱을 쓰는 경우에 유용하다.

- 이런 환경에서는 첫 페칭이 오프라인 저장소나 캐시에서 성공할 수 있음
- 캐시 미스가 나면 네트워크 요청이 나가서 실패하고, 이때부터는 `online` 쿼리처럼 재시도를 일시 정지함

### Devtools

- 페칭해야 하지만 네트워크 연결이 없는 쿼리를 `paused` 상태로 표시함
- "Mock offline behavior" 토글 버튼이 있음. 실제 네트워크 연결을 건드리지 않고 `onlineManager`를 오프라인 상태로 설정함. 실제 연결은 브라우저 devtools에서 조작함

### 시그니처

- `networkMode: 'online' | 'always' | 'offlineFirst'`
  - 선택, 기본값 `'online'`

## 병렬 쿼리 (Parallel Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/parallel-queries

병렬 쿼리는 페칭 동시성을 최대화하기 위해 동시에 실행되는 쿼리다.

### 수동 병렬 쿼리

병렬 쿼리의 개수가 변하지 않으면 추가 작업이 필요 없다. `useQuery`, `useInfiniteQuery` 훅을 원하는 만큼 나란히 쓰면 된다.

```tsx
function App () {
  // 다음 쿼리들은 병렬로 실행됨
  const usersQuery = useQuery({ queryKey: ['users'], queryFn: fetchUsers })
  const teamsQuery = useQuery({ queryKey: ['teams'], queryFn: fetchTeams })
  const projectsQuery = useQuery({ queryKey: ['projects'], queryFn: fetchProjects })
  ...
}
```

- Suspense 모드에서는 이 패턴이 병렬로 동작하지 않음. 첫 쿼리가 내부적으로 Promise를 throw해 다른 쿼리가 실행되기 전에 컴포넌트를 suspend시키기 때문임
- 이 경우 `useSuspenseQueries` 훅을 쓰거나(권장), `useSuspenseQuery`마다 별도 컴포넌트로 나눠 병렬성을 직접 구성해야 함

### `useQueries`로 동적 병렬 쿼리

실행할 쿼리 수가 렌더마다 바뀐다면 훅 규칙을 어기게 되므로 수동 방식을 쓸 수 없다. 대신 `useQueries` 훅으로 원하는 만큼의 쿼리를 동적으로 병렬 실행한다.

`useQueries`는 `queries` 키에 쿼리 객체 배열을 담은 옵션 객체를 받고, 쿼리 결과 배열을 반환한다.

```tsx
function App({ users }) {
  const userQueries = useQueries({
    queries: users.map((user) => {
      return {
        queryKey: ['user', user.id],
        queryFn: () => fetchUserById(user.id),
      }
    }),
  })
}
```

- TypeScript에서 `useQueries`에 넘기는 쿼리 객체에 인라인 `select`를 쓰면, 같은 객체의 `queryFn`으로부터 `data` 인자를 추론하지 못하고 `unknown`이 됨
- `select` 파라미터에 타입을 명시하거나 `queryOptions` 헬퍼로 쿼리를 정의하면 추론을 유지할 수 있음

## 의존 쿼리 (Dependent Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/dependent-queries

### useQuery 의존 쿼리

의존(직렬) 쿼리는 이전 쿼리가 끝나야 실행할 수 있다. `enabled` 옵션으로 쿼리가 실행될 준비가 되었는지 알려 주면 된다.

```tsx
// 사용자 조회
const { data: user } = useQuery({
  queryKey: ['user', email],
  queryFn: getUserByEmail,
})

const userId = user?.id

// 이어서 사용자의 프로젝트 조회
const {
  status,
  fetchStatus,
  data: projects,
} = useQuery({
  queryKey: ['projects', userId],
  queryFn: getProjectsByUser,
  // userId가 생길 때까지 실행되지 않음
  enabled: !!userId,
})
```

`projects` 쿼리의 상태 전이는 다음과 같다.

| 시점 | `status` | `isPending` | `fetchStatus` |
| --- | --- | --- | --- |
| 시작 | `'pending'` | `true` | `'idle'` |
| `user`가 생겨 활성화됨 | `'pending'` | `true` | `'fetching'` |
| 프로젝트를 받아 옴 | `'success'` | `false` | `'idle'` |

### useQueries 의존 쿼리

동적 병렬 쿼리인 `useQueries`도 이전 쿼리에 의존할 수 있다.

```tsx
// 사용자 id 목록 조회
const { data: userIds } = useQuery({
  queryKey: ['users'],
  queryFn: getUsersData,
  select: (users) => users.map((user) => user.id),
})

// 이어서 사용자 메시지 조회
const usersMessages = useQueries({
  queries: userIds
    ? userIds.map((id) => {
        return {
          queryKey: ['messages', id],
          queryFn: () => getMessagesByUsers(id),
        }
      })
    : [], // userIds가 undefined면 빈 배열 반환
})
```

- `useQueries`는 쿼리 결과의 배열을 반환함

### 성능에 대한 참고

의존 쿼리는 정의상 요청 워터폴(request waterfall)의 한 형태이므로 성능을 해친다. 두 쿼리가 같은 시간이 걸린다고 하면 직렬로 실행하는 것은 병렬보다 항상 두 배 오래 걸리고, 지연 시간이 긴 클라이언트에서는 더 큰 손해다.

- 가능하면 두 쿼리를 병렬로 가져올 수 있게 백엔드 API를 재구성하는 편이 좋음 (현실적으로 항상 가능하지는 않음)
- 위 예시라면 `getUserByEmail` 후 `getProjectsByUser`를 호출하는 대신 `getProjectsByUserEmail` 쿼리를 새로 두어 워터폴을 평평하게 만들 수 있음

## 백그라운드 페칭 표시 (Background Fetching Indicators)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/background-fetching-indicators

`status === 'pending'` 상태는 쿼리의 초기 하드 로딩 상태를 보여 주기에 충분하다. 쿼리가 백그라운드에서 리페칭 중이라는 표시도 추가로 보여 주려면 `status`와 무관하게 페칭 중인지를 알려 주는 `isFetching`을 쓴다.

```tsx
function Todos() {
  const {
    status,
    data: todos,
    error,
    isFetching,
  } = useQuery({
    queryKey: ['todos'],
    queryFn: fetchTodos,
  })

  return status === 'pending' ? (
    <span>Loading...</span>
  ) : status === 'error' ? (
    <span>Error: {error.message}</span>
  ) : (
    <>
      {isFetching ? <div>Refreshing...</div> : null}

      <div>
        {todos.map((todo) => (
          <Todo todo={todo} />
        ))}
      </div>
    </>
  )
}
```

### 전역 백그라운드 페칭 로딩 상태

개별 쿼리 로딩 상태 외에, 백그라운드를 포함해 어떤 쿼리든 페칭 중일 때 전역 로딩 표시를 보여 주려면 `useIsFetching` 훅을 쓴다.

```tsx
import { useIsFetching } from '@tanstack/react-query'

function GlobalLoadingIndicator() {
  const isFetching = useIsFetching()

  return isFetching ? (
    <div>Queries are fetching in the background...</div>
  ) : null
}
```

## 윈도우 포커스 리페칭 (Window Focus Refetching)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/window-focus-refetching

사용자가 애플리케이션을 떠났다가 돌아왔을 때 쿼리 데이터가 stale이면 TanStack Query가 백그라운드에서 자동으로 새 데이터를 요청한다. `refetchOnWindowFocus` 옵션으로 전역 또는 쿼리별로 끌 수 있다.

```tsx
// 전역으로 끄기
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      refetchOnWindowFocus: false, // 기본값: true
    },
  },
})

function App() {
  return <QueryClientProvider client={queryClient}>...</QueryClientProvider>
}
```

```tsx
// 쿼리별로 끄기
useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodos,
  refetchOnWindowFocus: false,
})
```

### 커스텀 윈도우 포커스 이벤트

드물게 TanStack Query의 재검증을 트리거하는 윈도우 포커스 이벤트를 직접 관리해야 한다면 `focusManager.setEventListener`를 쓴다. 이 함수에 넘긴 핸들러는 윈도우가 포커스될 때 호출할 콜백을 인자로 받으므로, 원하는 이벤트에 이 콜백을 연결하면 된다. 새 핸들러를 설정하면 이전 핸들러(대부분 기본 핸들러)는 제거된다. 기본 핸들러는 다음과 같다.

```tsx
focusManager.setEventListener((handleFocus) => {
  // visibilitychange 이벤트 구독
  if (typeof window !== 'undefined' && window.addEventListener) {
    const visibilitychangeHandler = () => {
      handleFocus(document.visibilityState === 'visible')
    }
    window.addEventListener('visibilitychange', visibilitychangeHandler, false)
    return () => {
      // 새 핸들러가 설정되면 반드시 구독 해제
      window.removeEventListener('visibilitychange', visibilitychangeHandler)
    }
  }
})
```

### React Native에서 포커스 관리

React Native는 `window` 이벤트 대신 `AppState` 모듈로 포커스 정보를 제공한다. `AppState`의 `"change"` 이벤트에서 상태가 `"active"`가 되면 `focusManager.setFocused(true)`를 호출하는 방식이다(01 문서의 React Native 절 참고).

### 포커스 상태 직접 관리

```tsx
import { focusManager } from '@tanstack/react-query'

// 기본 포커스 상태 덮어쓰기
focusManager.setFocused(true)

// 기본 포커스 확인 방식으로 되돌리기
focusManager.setFocused(undefined)
```

### 문제 해결

탭으로 돌아왔는데 stale 쿼리가 리페칭되지 않는다면 Chrome DevTools의 "Emulate a focused page"가 켜져 있는지 확인한다. 이 설정은 `document.visibilityState`를 항상 `visible`로 유지하고 `visibilitychange` 이벤트를 막는데, TanStack Query의 기본 포커스 처리가 이 이벤트를 쓴다. DevTools의 Rendering 패널에서 끈 뒤 다른 탭으로 갔다가 돌아와 테스트한다.

## 폴링 (Polling)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/polling

`refetchInterval`은 타이머로 쿼리를 리페칭한다. 밀리초 단위 숫자를 넣으면 활성 옵저버가 하나 이상 있는 동안 N ms마다 쿼리가 실행된다.

```tsx
useQuery({
  queryKey: ['prices'],
  queryFn: fetchPrices,
  refetchInterval: 5 * 1000, // 5초마다
})
```

- 폴링은 `staleTime`과 독립적으로 자체 시계에 따라 동작함. 쿼리가 fresh여도 일정대로 폴링함

### 쿼리 상태에 따라 간격 조정

숫자 대신 함수를 넘기면 현재 쿼리로부터 간격을 계산할 수 있다. 함수는 `Query` 객체를 받고 ms 단위 숫자나, 폴링을 멈추려면 `false`를 반환한다.

```tsx
useQuery({
  queryKey: ['job', jobId],
  queryFn: () => fetchJobStatus(jobId),
  refetchInterval: (query) => {
    // 작업이 끝나면 폴링 중단
    if (query.state.data?.status === 'complete') return false
    return 2 * 1000
  },
})
```

- `false`를 반환하면 간격 타이머가 해제됨
- 쿼리 결과가 바뀌어 함수가 다시 양수를 반환하면 폴링이 자동으로 재개됨

### 백그라운드 폴링

기본적으로 브라우저 탭이 포커스를 잃으면 폴링이 멈춘다. 대시보드처럼 사용자가 다른 탭에 있어도 데이터를 최신으로 유지해야 한다면 이 동작을 끈다.

```tsx
useQuery({
  queryKey: ['portfolio'],
  queryFn: fetchPortfolio,
  refetchInterval: 30 * 1000,
  refetchIntervalInBackground: true,
})
```

### 폴링 일시 정지

`refetchInterval`에 함수를 넘기고 컴포넌트 상태를 클로저로 참조하면 폴링 실행 여부를 제어할 수 있다.

```tsx
useQuery({
  queryKey: ['prices', tokenAddress],
  queryFn: () => fetchPrice(tokenAddress),
  refetchInterval: () => {
    if (!tokenAddress || isPaused) return false
    return 15 * 1000
  },
})
```

### 오프라인 지원과 폴링

TanStack Query는 브라우저의 `online`, `offline` 이벤트로 연결 상태를 감지한다. Electron이나 일부 임베디드 WebView처럼 이 이벤트가 안정적으로 발생하지 않는 환경에서는 `networkMode: 'always'`로 연결 확인을 건너뛴다.

```tsx
useQuery({
  queryKey: ['chainStatus'],
  queryFn: fetchChainStatus,
  refetchInterval: 10 * 1000,
  networkMode: 'always',
})
```

### 중복 제거에 대한 참고

- `refetchInterval`을 쓰는 `useQuery` 컴포넌트, 즉 각 `QueryObserver`는 자기 타이머를 따로 돌림
- 같은 키를 `refetchInterval: 5 * 1000`으로 구독하는 컴포넌트가 둘이면 타이머 두 개가 각각 5초마다 동작함
- 중복 제거는 쿼리 단위로, 동시에 진행 중인 페칭에 적용됨. 두 타이머가 동시에 동작하면 네트워크 요청은 하나만 나감

### 리렌더링에 대한 참고

폴링 응답이 이전과 같은 데이터라면 `data`만 읽는 컴포넌트는 리렌더링되지 않는다. 구조적 공유가 `data` 참조를 유지하고, 추적 프로퍼티(tracked properties)가 컴포넌트가 쓰지 않는 프로퍼티 변경으로 인한 리렌더링을 막기 때문이다. 하지만 폴링 주기마다 바뀌는 `isFetching` 같은 프로퍼티를 읽으면 리렌더링된다.

- 그래서 렌더 중 현재 시각으로 계산한 값은 데이터가 바뀌지 않는 한 갱신되지 않음
- 예를 들어 30초 후에 보여야 할 "예상보다 오래 걸리고 있습니다" 같은 메시지가 영영 나타나지 않을 수 있음
- 시간에 의존하는 UI 상태는 별도 타이머로 갱신해야 함

### 브라우저가 아닌 환경

React Native 같은 런타임에는 표준 `online`/`offline` 및 포커스 이벤트가 없다. `focusManager`와 `onlineManager`를 네이티브 앱 상태 API에 연결하는 방법은 React Native 가이드에서 다룬다.

## 쿼리 비활성화/일시정지 (Disabling/Pausing Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/disabling-queries

쿼리가 자동으로 실행되지 않게 하려면 `enabled = false` 옵션을 쓴다. `enabled`에는 boolean을 반환하는 콜백도 넘길 수 있다.

`enabled`가 `false`이면 다음과 같이 동작한다.

- 캐시된 데이터가 있으면 `status === 'success'`(`isSuccess`) 상태로 초기화됨
- 캐시된 데이터가 없으면 `status === 'pending'`, `fetchStatus === 'idle'` 상태로 시작함
- 마운트 시 자동으로 페칭하지 않음
- 백그라운드에서 자동으로 리페칭하지 않음
- 원래라면 리페칭을 일으켰을 `invalidateQueries`, `refetchQueries` 호출을 무시함
- `useQuery`가 반환하는 `refetch`로 수동 페칭할 수 있음. 단 `skipToken`과는 함께 동작하지 않음

```tsx
function Todos() {
  const { isLoading, isError, data, error, refetch, isFetching } = useQuery({
    queryKey: ['todos'],
    queryFn: fetchTodoList,
    enabled: false,
  })

  return (
    <div>
      <button onClick={() => refetch()}>Fetch Todos</button>

      {data ? (
        <ul>
          {data.map((todo) => (
            <li key={todo.id}>{todo.title}</li>
          ))}
        </ul>
      ) : isError ? (
        <span>Error: {error.message}</span>
      ) : isLoading ? (
        <span>Loading...</span>
      ) : (
        <span>Not ready ...</span>
      )}

      <div>{isFetching ? 'Fetching...' : null}</div>
    </div>
  )
}
```

쿼리를 영구히 비활성화하면 백그라운드 리페칭 같은 많은 기능을 포기하게 되고 관용적인 방식도 아니다. 쿼리가 언제 실행될지 의존성을 정의하는 선언적 방식에서 "여기를 클릭하면 가져와라"라는 명령형 방식으로 바뀌기 때문이다. `refetch`에 파라미터를 넘길 수도 없다. 대부분은 최초 페칭만 미루는 지연 쿼리(lazy query)면 충분하다.

### 지연 쿼리 (Lazy Queries)

`enabled`는 쿼리를 영구히 끄는 것뿐 아니라 나중에 켜고 끄는 데도 쓸 수 있다. 사용자가 필터 값을 입력했을 때만 첫 요청을 보내는 필터 폼이 좋은 예다.

```tsx
function Todos() {
  const [filter, setFilter] = React.useState('')

  const { data } = useQuery({
    queryKey: ['todos', filter],
    queryFn: () => fetchTodos(filter),
    // 필터가 비어 있는 동안 비활성화
    enabled: !!filter,
  })

  return (
    <div>
      {/* 필터를 적용하면 쿼리가 활성화되어 실행됨 */}
      <FiltersForm onApply={setFilter} />
      {data && <TodosTable data={data} />}
    </div>
  )
}
```

### isLoading (이전 이름 `isInitialLoading`)

지연 쿼리는 아직 데이터가 없으므로 처음부터 `status: 'pending'`이다. 기술적으로는 맞지만, 쿼리가 활성화되지 않아 실제로 페칭하고 있지 않으므로 이 플래그로 로딩 스피너를 보여 주기는 어렵다.

비활성화 쿼리나 지연 쿼리에서는 `isLoading` 플래그를 쓴다. `isPending && isFetching`으로 계산되는 파생 플래그라서 쿼리가 처음 페칭 중일 때만 `true`다.

### `skipToken`으로 타입 안전하게 비활성화

TypeScript에서는 `skipToken`으로 쿼리를 비활성화할 수 있다. 조건에 따라 쿼리를 끄면서도 쿼리의 타입 안전성을 유지하고 싶을 때 유용하다.

```tsx
import { skipToken, useQuery } from '@tanstack/react-query'

function Todos() {
  const [filter, setFilter] = React.useState<string | undefined>()

  const { data } = useQuery({
    queryKey: ['todos', filter],
    // filter가 undefined이거나 비어 있는 동안 비활성화
    queryFn: filter ? () => fetchTodos(filter) : skipToken,
  })

  return (
    <div>
      {/* 필터를 적용하면 쿼리가 활성화되어 실행됨 */}
      <FiltersForm onApply={setFilter} />
      {data && <TodosTable data={data} />}
    </div>
  )
}
```

- 중요: `skipToken`을 쓰는 쿼리에서 `refetch()`를 호출하면 실행할 쿼리 함수가 없어 `Missing queryFn` 에러가 발생함
- 수동으로 쿼리를 실행해야 한다면 `refetch()`가 제대로 동작하는 `enabled: false`를 쓸 것
- 이 제약 외에는 `skipToken`과 `enabled: false`가 동일하게 동작함

## 쿼리 재시도 (Query Retries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-retries

`useQuery` 쿼리가 실패하면(쿼리 함수가 에러를 throw하면), 연속 재시도 최대 횟수(기본 `3`)에 도달하지 않았거나 재시도 허용 여부를 판단하는 함수가 허용하는 경우 TanStack Query가 자동으로 재시도한다. 전역 또는 쿼리별로 설정할 수 있다.

| 설정 | 동작 |
| --- | --- |
| `retry = false` | 재시도 비활성화 |
| `retry = 6` | 함수가 던진 최종 에러를 보여 주기 전에 6번 재시도 |
| `retry = true` | 실패한 요청을 무한히 재시도 |
| `retry = (failureCount, error) => ...` | 실패 원인에 따른 커스텀 로직. 첫 재시도에서 `failureCount`는 `0`부터 시작 |

- 서버에서는 서버 렌더링을 최대한 빠르게 하기 위해 재시도 기본값이 `0`임

```tsx
import { useQuery } from '@tanstack/react-query'

// 특정 쿼리의 재시도 횟수 지정
const result = useQuery({
  queryKey: ['todos', 1],
  queryFn: fetchTodoListPage,
  retry: 10, // 에러를 표시하기 전에 10번 재시도
})
```

- 마지막 재시도 전까지 에러 내용은 `useQuery` 결과의 `failureReason` 프로퍼티에 담김
- 위 예시라면 처음 9번의 재시도(총 10번 시도) 동안은 `failureReason`에 담기고, 모든 재시도 후에도 에러가 계속되면 마지막 시도 후 `error`에 담김

### 재시도 지연 (Retry Delay)

기본적으로 재시도는 요청이 실패한 직후 바로 일어나지 않고, 표준적인 방식대로 재시도할수록 점점 길어지는 백오프 지연을 거친다. 기본 `retryDelay`는 `1000`ms에서 시작해 시도마다 두 배가 되며 30초를 넘지 않는다.

```tsx
// 모든 쿼리에 설정
import {
  QueryCache,
  QueryClient,
  QueryClientProvider,
} from '@tanstack/react-query'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retryDelay: (attemptIndex) => Math.min(1000 * 2 ** attemptIndex, 30000),
    },
  },
})

function App() {
  return <QueryClientProvider client={queryClient}>...</QueryClientProvider>
}
```

권장하지는 않지만 Provider와 개별 쿼리 옵션 모두에서 `retryDelay` 함수나 정수를 덮어쓸 수 있다. 함수 대신 정수로 설정하면 지연 시간이 항상 같다.

```tsx
const result = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodoList,
  retryDelay: 1000, // 재시도 횟수와 상관없이 항상 1000ms 대기
})
```

### 백그라운드 재시도 동작

`refetchInterval`과 `refetchIntervalInBackground: true`를 함께 써도 브라우저 탭이 비활성 상태면 재시도는 일시 정지한다. 재시도도 일반 리페칭과 같은 포커스 동작을 따르기 때문이다. 백그라운드에서 계속 재시도해야 한다면 재시도를 끄고 커스텀 리페칭 전략을 구현한다.

```tsx
const result = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodos,
  refetchInterval: (query) => {
    // 에러 상태일 때 더 자주 리페칭
    return query.state.status === 'error' ? 5000 : 30000
  },
  refetchIntervalInBackground: true,
  retry: false, // 내장 재시도 비활성화
})
```

## 페이지네이션 쿼리 (Paginated / Lagged Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/paginated-queries

페이지네이션 데이터 렌더링은 아주 흔한 UI 패턴이다. TanStack Query에서는 쿼리 키에 페이지 정보를 넣기만 하면 동작한다.

```tsx
const result = useQuery({
  queryKey: ['projects', page],
  queryFn: () => fetchProjects(page),
})
```

하지만 이 예제를 실행하면 각 페이지가 완전히 새로운 쿼리로 취급되어 UI가 `success`와 `pending` 상태를 오가며 깜빡인다. 이 문제는 `placeholderData`로 해결한다.

### `placeholderData`로 더 나은 페이지네이션

`placeholderData`를 `(previousData) => previousData`로 설정하거나, TanStack Query가 export하는 `keepPreviousData` 함수로 설정하면 다음이 가능해진다.

- 쿼리 키가 바뀌었어도 새 데이터를 요청하는 동안 마지막으로 성공한 페칭의 데이터를 쓸 수 있음
- 새 데이터가 도착하면 이전 `data`가 매끄럽게 새 데이터로 바뀜
- `isPlaceholderData`로 쿼리가 현재 어떤 데이터를 제공하는지 알 수 있음

```tsx
import { keepPreviousData, useQuery } from '@tanstack/react-query'
import React from 'react'

function Todos() {
  const [page, setPage] = React.useState(0)

  const fetchProjects = (page = 0) =>
    fetch('/api/projects?page=' + page).then((res) => res.json())

  const { isPending, isError, error, data, isFetching, isPlaceholderData } =
    useQuery({
      queryKey: ['projects', page],
      queryFn: () => fetchProjects(page),
      placeholderData: keepPreviousData,
    })

  return (
    <div>
      {isPending ? (
        <div>Loading...</div>
      ) : isError ? (
        <div>Error: {error.message}</div>
      ) : (
        <div>
          {data.projects.map((project) => (
            <p key={project.id}>{project.name}</p>
          ))}
        </div>
      )}
      <span>Current Page: {page + 1}</span>
      <button
        onClick={() => setPage((old) => Math.max(old - 1, 0))}
        disabled={page === 0}
      >
        Previous Page
      </button>
      <button
        onClick={() => {
          if (!isPlaceholderData && data.hasMore) {
            setPage((old) => old + 1)
          }
        }}
        // 다음 페이지가 있는지 알 때까지 Next Page 버튼 비활성화
        disabled={isPlaceholderData || !data?.hasMore}
      >
        Next Page
      </button>
      {isFetching ? <span> Loading...</span> : null}
    </div>
  )
}
```

### `placeholderData`로 무한 쿼리 결과 유지

흔하지는 않지만 `placeholderData`는 `useInfiniteQuery`에서도 잘 동작한다. 무한 쿼리의 키가 바뀌는 동안에도 사용자가 캐시된 데이터를 계속 볼 수 있다.

## 무한 쿼리 (Infinite Queries)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/infinite-queries

기존 데이터에 "더 보기"로 데이터를 덧붙이거나 "무한 스크롤"하는 목록도 흔한 UI 패턴이다. TanStack Query는 이런 목록을 위해 `useQuery`의 변형인 `useInfiniteQuery`를 제공한다. `useQuery`와 달라지는 점은 다음과 같다.

- `data`가 무한 쿼리 데이터를 담은 객체가 됨
  - `data.pages`: 가져온 페이지 배열
  - `data.pageParams`: 각 페이지를 가져오는 데 쓴 페이지 파라미터 배열
- `fetchNextPage`, `fetchPreviousPage` 함수가 생김 (`fetchNextPage`는 필수)
- 초기 페이지 파라미터를 지정하는 `initialPageParam` 옵션이 생김 (필수)
- `getNextPageParam`, `getPreviousPageParam` 옵션으로 더 불러올 데이터가 있는지와 불러올 정보를 결정함. 이 정보는 쿼리 함수에 추가 파라미터로 전달됨
- `hasNextPage`: `getNextPageParam`이 `null`이나 `undefined` 외의 값을 반환하면 `true`
- `hasPreviousPage`: `getPreviousPageParam`이 `null`이나 `undefined` 외의 값을 반환하면 `true`
- `isFetchingNextPage`, `isFetchingPreviousPage`로 백그라운드 새로고침 상태와 추가 로딩 상태를 구분함
- `initialData`나 `placeholderData`도 `data.pages`, `data.pageParams`를 가진 같은 구조를 따라야 함

### 예제

`cursor` 인덱스를 기준으로 `projects`를 3개씩 반환하고, 다음 묶음을 가져올 커서를 함께 주는 API가 있다고 하자.

```tsx
fetch('/api/projects?cursor=0')
// { data: [...], nextCursor: 3}
fetch('/api/projects?cursor=3')
// { data: [...], nextCursor: 6}
fetch('/api/projects?cursor=6')
// { data: [...], nextCursor: 9}
fetch('/api/projects?cursor=9')
// { data: [...] }
```

"Load More" UI는 다음 순서로 만든다.

- `useInfiniteQuery`가 기본으로 첫 데이터 묶음을 요청하기를 기다림
- `getNextPageParam`에서 다음 쿼리에 필요한 정보를 반환함
- `fetchNextPage` 함수를 호출함

```tsx
import { useInfiniteQuery } from '@tanstack/react-query'

function Projects() {
  const fetchProjects = async ({ pageParam }) => {
    const res = await fetch('/api/projects?cursor=' + pageParam)
    return res.json()
  }

  const {
    data,
    error,
    fetchNextPage,
    hasNextPage,
    isFetching,
    isFetchingNextPage,
    status,
  } = useInfiniteQuery({
    queryKey: ['projects'],
    queryFn: fetchProjects,
    initialPageParam: 0,
    getNextPageParam: (lastPage, pages) => lastPage.nextCursor,
  })

  return status === 'pending' ? (
    <p>Loading...</p>
  ) : status === 'error' ? (
    <p>Error: {error.message}</p>
  ) : (
    <>
      {data.pages.map((group, i) => (
        <React.Fragment key={i}>
          {group.data.map((project) => (
            <p key={project.id}>{project.name}</p>
          ))}
        </React.Fragment>
      ))}
      <div>
        <button
          onClick={() => fetchNextPage()}
          disabled={!hasNextPage || isFetching}
        >
          {isFetchingNextPage
            ? 'Loading more...'
            : hasNextPage
              ? 'Load More'
              : 'Nothing more to load'}
        </button>
      </div>
      <div>{isFetching && !isFetchingNextPage ? 'Fetching...' : null}</div>
    </>
  )
}
```

페칭이 진행 중일 때 `fetchNextPage`를 호출하면 백그라운드에서 진행 중인 데이터 새로고침을 덮어쓸 위험이 있다. 목록을 렌더링하면서 동시에 `fetchNextPage`를 트리거할 때 특히 문제가 된다.

- 무한 쿼리는 한 번에 하나의 페칭만 진행될 수 있음. 모든 페이지가 하나의 캐시 항목을 공유하므로 동시에 두 번 페칭하면 데이터가 덮어써질 수 있음
- 동시 페칭을 허용하려면 `fetchNextPage`에 `{ cancelRefetch: false }` 옵션(기본 `true`)을 씀
- 사용자가 직접 제어하지 않는 호출이라면 쿼리가 `isFetching` 상태가 아닌지 확인하는 것을 강력히 권장함

```jsx
<List onEndReached={() => hasNextPage && !isFetching && fetchNextPage()} />
```

### 무한 쿼리를 리페칭해야 하면 어떻게 되는가

무한 쿼리가 stale이 되어 리페칭해야 하면 첫 번째 그룹부터 각 그룹을 순차적으로 가져온다. 그래서 기반 데이터가 바뀌었더라도 오래된 커서를 써서 중복을 받거나 레코드를 건너뛰는 일이 없다. 무한 쿼리 결과가 queryCache에서 제거되면 페이지네이션은 초기 상태에서 다시 시작해 첫 그룹만 요청한다.

### 양방향 무한 목록

`getPreviousPageParam`, `fetchPreviousPage`, `hasPreviousPage`, `isFetchingPreviousPage`로 양방향 목록을 구현할 수 있다.

```tsx
useInfiniteQuery({
  queryKey: ['projects'],
  queryFn: fetchProjects,
  initialPageParam: 0,
  getNextPageParam: (lastPage, pages) => lastPage.nextCursor,
  getPreviousPageParam: (firstPage, pages) => firstPage.prevCursor,
})
```

### 페이지를 역순으로 보여 주기

`select` 옵션을 쓴다.

```tsx
useInfiniteQuery({
  queryKey: ['projects'],
  queryFn: fetchProjects,
  select: (data) => ({
    pages: [...data.pages].reverse(),
    pageParams: [...data.pageParams].reverse(),
  }),
})
```

### 무한 쿼리를 수동으로 갱신하기

```tsx
// 첫 페이지 제거
queryClient.setQueryData(['projects'], (data) => ({
  pages: data.pages.slice(1),
  pageParams: data.pageParams.slice(1),
}))
```

```tsx
// 개별 페이지에서 값 하나 제거
const newPagesArray =
  oldPagesArray?.pages.map((page) =>
    page.filter((val) => val.id !== updatedId),
  ) ?? []

queryClient.setQueryData(['projects'], (data) => ({
  pages: newPagesArray,
  pageParams: data.pageParams,
}))
```

```tsx
// 첫 페이지만 유지
queryClient.setQueryData(['projects'], (data) => ({
  pages: data.pages.slice(0, 1),
  pageParams: data.pageParams.slice(0, 1),
}))
```

- `pages`와 `pageParams`의 데이터 구조를 항상 똑같이 유지해야 함

### 페이지 수 제한

성능과 UX를 위해 쿼리 데이터에 저장되는 페이지 수를 제한하고 싶을 때가 있다.

- 사용자가 아주 많은 페이지를 불러올 수 있는 경우 (메모리 사용량)
- 수십 페이지를 담은 무한 쿼리를 리페칭해야 하는 경우 (네트워크 사용량: 모든 페이지를 순차로 가져옴)

이때는 "제한된 무한 쿼리(Limited Infinite Query)"를 쓴다. `maxPages` 옵션을 `getNextPageParam`, `getPreviousPageParam`과 함께 써서 필요할 때 양방향으로 페이지를 가져오게 한다. 다음 예에서는 pages 배열에 3페이지만 유지되며, 리페칭이 필요하면 3페이지만 순차로 다시 가져온다.

```tsx
useInfiniteQuery({
  queryKey: ['projects'],
  queryFn: fetchProjects,
  initialPageParam: 0,
  getNextPageParam: (lastPage, pages) => lastPage.nextCursor,
  getPreviousPageParam: (firstPage, pages) => firstPage.prevCursor,
  maxPages: 3,
})
```

### API가 커서를 반환하지 않을 때

`pageParam`을 커서처럼 쓴다. `getNextPageParam`과 `getPreviousPageParam`은 현재 페이지의 `pageParam`도 받으므로 이것으로 다음/이전 페이지 파라미터를 계산할 수 있다.

```tsx
return useInfiniteQuery({
  queryKey: ['projects'],
  queryFn: fetchProjects,
  initialPageParam: 0,
  getNextPageParam: (lastPage, allPages, lastPageParam) => {
    if (lastPage.length === 0) {
      return undefined
    }
    return lastPageParam + 1
  },
  getPreviousPageParam: (firstPage, allPages, firstPageParam) => {
    if (firstPageParam <= 1) {
      return undefined
    }
    return firstPageParam - 1
  },
})
```

- 내부 동작은 TkDodo의 "How Infinite Queries work" 글을 참고함

## 초기 쿼리 데이터 (Initial Query Data)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/initial-query-data

쿼리가 필요해지기 전에 캐시에 초기 데이터를 넣는 방법은 여러 가지다.

- 선언적: 쿼리에 `initialData`를 넘겨 캐시가 비어 있으면 미리 채움
- 명령적: `queryClient.query`로 프리페칭하거나, `queryClient.setQueryData`로 캐시에 직접 넣음

### `initialData`로 쿼리 미리 채우기

앱에 이미 쿼리의 초기 데이터가 있다면 쿼리에 바로 넘겨 초기 로딩 상태를 건너뛸 수 있다.

```tsx
const result = useQuery({
  queryKey: ['todos'],
  queryFn: () => fetch('/todos'),
  initialData: initialTodos,
})
```

- 중요: `initialData`는 캐시에 저장(persist)되므로 placeholder나 부분적·불완전한 데이터를 넣으면 안 됨. 그런 데이터에는 `placeholderData`를 씀

### `staleTime`과 `initialDataUpdatedAt`

기본적으로 `initialData`는 방금 가져온 것처럼 완전히 fresh한 데이터로 취급되며, 이는 `staleTime` 해석에도 영향을 준다.

- `initialData`만 있고 `staleTime`이 없으면(기본 `staleTime: 0`) 마운트 즉시 리페칭함

```tsx
// initialTodos를 바로 보여 주지만, 마운트 직후 todos를 다시 가져옴
const result = useQuery({
  queryKey: ['todos'],
  queryFn: () => fetch('/todos'),
  initialData: initialTodos,
})
```

- `initialData`와 `staleTime: 1000`을 함께 주면 쿼리 함수에서 방금 가져온 것처럼 그 시간 동안 fresh로 간주함

```tsx
// initialTodos를 바로 보여 주고, 1000ms가 지난 뒤 다른 상호작용 이벤트가 있기 전까지는 리페칭하지 않음
const result = useQuery({
  queryKey: ['todos'],
  queryFn: () => fetch('/todos'),
  initialData: initialTodos,
  staleTime: 1000,
})
```

- `initialData`가 완전히 fresh하지 않다면 가장 정확한 방법은 `initialDataUpdatedAt` 옵션을 쓰는 것임
  - `Date.now()`처럼 initialData가 마지막으로 갱신된 시점을 밀리초 JS 타임스탬프로 넘김
  - unix 타임스탬프라면 `1000`을 곱해 JS 타임스탬프로 변환해야 함

```tsx
const result = useQuery({
  queryKey: ['todos'],
  queryFn: () => fetch('/todos'),
  initialData: initialTodos,
  staleTime: 60 * 1000, // 1분
  // 10초 전일 수도, 10분 전일 수도 있음
  initialDataUpdatedAt: initialTodosUpdatedTimestamp, // 예: 1608412420052
})
```

이렇게 하면 `staleTime`을 원래 목적, 즉 데이터가 얼마나 fresh해야 하는지 정하는 데 쓰면서도 `initialData`가 `staleTime`보다 오래되었으면 마운트 시 리페칭하게 할 수 있다. 위 예에서 데이터는 1분 이내로 fresh해야 하고, initialData의 갱신 시점을 힌트로 주어 쿼리가 리페칭 여부를 스스로 판단한다.

- 데이터를 프리페칭된 데이터로 다루고 싶다면 `query` API로 캐시를 미리 채워 `staleTime`을 `initialData`와 독립적으로 설정하는 편을 권장함

### 초기 데이터 함수

쿼리의 초기 데이터를 구하는 과정이 무겁거나 매 렌더마다 하고 싶지 않다면 `initialData`에 함수를 넘긴다. 이 함수는 쿼리가 초기화될 때 한 번만 실행되어 메모리와 CPU를 아낀다.

```tsx
const result = useQuery({
  queryKey: ['todos'],
  queryFn: () => fetch('/todos'),
  initialData: () => getExpensiveTodos(),
})
```

### 캐시에서 초기 데이터 가져오기

다른 쿼리의 캐시된 결과로 초기 데이터를 줄 수도 있다. todo 목록 쿼리의 캐시에서 개별 todo를 찾아 개별 todo 쿼리의 초기 데이터로 쓰는 경우가 대표적이다.

```tsx
const result = useQuery({
  queryKey: ['todo', todoId],
  queryFn: () => fetch('/todos'),
  initialData: () => {
    // 'todos' 쿼리의 todo를 이 todo 쿼리의 초기 데이터로 사용
    return queryClient.getQueryData(['todos'])?.find((d) => d.id === todoId)
  },
})
```

### `initialDataUpdatedAt`과 함께 캐시에서 초기 데이터 가져오기

캐시에서 초기 데이터를 가져오면 원본 쿼리가 오래되었을 가능성이 있다. 인위적인 `staleTime`으로 즉시 리페칭을 막기보다 원본 쿼리의 `dataUpdatedAt`을 `initialDataUpdatedAt`에 넘기는 것을 권장한다. 그러면 초기 데이터 제공 여부와 관계없이 쿼리 인스턴스가 리페칭 여부와 시점을 판단할 정보를 모두 갖게 된다.

```tsx
const result = useQuery({
  queryKey: ['todos', todoId],
  queryFn: () => fetch(`/todos/${todoId}`),
  initialData: () =>
    queryClient.getQueryData(['todos'])?.find((d) => d.id === todoId),
  initialDataUpdatedAt: () =>
    queryClient.getQueryState(['todos'])?.dataUpdatedAt,
})
```

### 조건부로 캐시에서 초기 데이터 가져오기

원본 쿼리가 오래되었다면 캐시 데이터를 아예 쓰지 않고 서버에서 가져오고 싶을 수 있다. `queryClient.getQueryState`로 원본 쿼리의 `state.dataUpdatedAt`을 확인해 충분히 fresh한지 판단한다.

```tsx
const result = useQuery({
  queryKey: ['todo', todoId],
  queryFn: () => fetch(`/todos/${todoId}`),
  initialData: () => {
    // 쿼리 상태 조회
    const state = queryClient.getQueryState(['todos'])

    // 쿼리가 있고 데이터가 10초 이내라면
    if (state && Date.now() - state.dataUpdatedAt <= 10 * 1000) {
      // 개별 todo 반환
      return state.data.find((d) => d.id === todoId)
    }

    // 아니면 undefined를 반환해 하드 로딩 상태에서 페칭하게 함
  },
})
```

## 플레이스홀더 쿼리 데이터 (Placeholder Query Data)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/placeholder-query-data

### 플레이스홀더 데이터란

플레이스홀더 데이터는 `initialData`처럼 쿼리가 이미 데이터를 가진 것처럼 동작하게 하지만, 데이터가 캐시에 저장되지 않는다. 실제 데이터를 백그라운드에서 가져오는 동안 쿼리를 성공적으로 렌더링할 만큼의 부분(또는 가짜) 데이터가 있을 때 유용하다.

- 예: 개별 블로그 글 쿼리가 제목과 본문 일부만 담긴 상위 목록에서 "미리보기" 데이터를 가져오는 경우. 이 부분 데이터를 개별 쿼리 결과에 저장하고 싶지는 않지만, 실제 쿼리가 전체 객체를 가져오는 동안 레이아웃을 빨리 보여 주는 데는 유용함

제공 방법은 다음과 같다.

- 선언적: 쿼리에 `placeholderData`를 넘김
- 명령적: `queryClient`와 `placeholderData` 옵션으로 프리페칭하거나 페칭함

`placeholderData`를 쓰면 쿼리가 `pending` 상태가 아니라 `success` 상태로 시작한다. 보여 줄 `data`가 있기 때문이다. 실제 데이터와 구분하기 위해 쿼리 결과의 `isPlaceholderData` 플래그가 `true`가 된다.

### 값으로 쓰는 플레이스홀더 데이터

```tsx
function Todos() {
  const result = useQuery({
    queryKey: ['todos'],
    queryFn: () => fetch('/todos'),
    placeholderData: placeholderTodos,
  })
}
```

플레이스홀더 데이터를 구하는 과정이 무겁다면 값을 메모이즈한다.

```tsx
function Todos() {
  const placeholderData = useMemo(() => generateFakeTodos(), [])
  const result = useQuery({
    queryKey: ['todos'],
    queryFn: () => fetch('/todos'),
    placeholderData,
  })
}
```

### 함수로 쓰는 플레이스홀더 데이터

`placeholderData`를 함수로 넘기면 "이전" 성공 쿼리의 데이터와 쿼리 메타 정보에 접근할 수 있다. 한 쿼리의 데이터를 다른 쿼리의 플레이스홀더로 쓸 때 유용하다. 쿼리 키가 `['todos', 1]`에서 `['todos', 2]`로 바뀔 때 로딩 스피너 대신 "이전" 데이터를 계속 보여 줄 수 있다(페이지네이션 쿼리 참고).

```tsx
const result = useQuery({
  queryKey: ['todos', id],
  queryFn: () => fetch(`/todos/${id}`),
  placeholderData: (previousData, previousQuery) => previousData,
})
```

### 캐시에서 플레이스홀더 데이터 가져오기

블로그 글 목록 쿼리의 캐시에서 미리보기 버전을 찾아 개별 글 쿼리의 플레이스홀더로 쓰는 식이다.

```tsx
function BlogPost({ blogPostId }) {
  const queryClient = useQueryClient()
  const result = useQuery({
    queryKey: ['blogPost', blogPostId],
    queryFn: () => fetch(`/blogPosts/${blogPostId}`),
    placeholderData: () => {
      // 'blogPosts' 쿼리의 작은 미리보기 버전을
      // 이 blogPost 쿼리의 플레이스홀더로 사용
      return queryClient
        .getQueryData(['blogPosts'])
        ?.find((d) => d.id === blogPostId)
    },
  })
}
```

`initialData`와 `placeholderData`의 차이를 정리하면 다음과 같다.

| 구분 | `initialData` | `placeholderData` |
| --- | --- | --- |
| 캐시 저장 | 저장됨 | 저장되지 않음 |
| 적합한 데이터 | 완전하고 정확한 데이터 | 부분적이거나 가짜인 데이터 |
| 시작 상태 | `success` | `success` (`isPlaceholderData: true`) |
| 신선도 | `staleTime`, `initialDataUpdatedAt`에 따라 판단 | 항상 실제 페칭을 수행 |

- 둘의 비교는 TkDodo의 "Placeholder and Initial Data in React Query" 글을 참고함

## 뮤테이션 (Mutations)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/mutations

쿼리와 달리 뮤테이션은 보통 데이터를 생성/수정/삭제하거나 서버 사이드 이펙트를 수행하는 데 쓴다. 이를 위해 `useMutation` 훅을 제공한다. 다음은 서버에 새 todo를 추가하는 뮤테이션이다.

```tsx
function App() {
  const mutation = useMutation({
    mutationFn: (newTodo) => {
      return axios.post('/todos', newTodo)
    },
  })

  return (
    <div>
      {mutation.isPending ? (
        'Adding todo...'
      ) : (
        <>
          {mutation.isError ? (
            <div>An error occurred: {mutation.error.message}</div>
          ) : null}

          {mutation.isSuccess ? <div>Todo added!</div> : null}

          <button
            onClick={() => {
              mutation.mutate({ id: new Date(), title: 'Do Laundry' })
            }}
          >
            Create Todo
          </button>
        </>
      )}
    </div>
  )
}
```

### 뮤테이션 상태

뮤테이션은 한 시점에 다음 상태 중 하나에만 있을 수 있다.

- `isIdle` 또는 `status === 'idle'`: 유휴 상태이거나 새로/리셋된 상태
- `isPending` 또는 `status === 'pending'`: 실행 중
- `isError` 또는 `status === 'error'`: 에러 발생
- `isSuccess` 또는 `status === 'success'`: 성공했고 뮤테이션 데이터가 있음

추가 정보는 다음과 같다.

- `error`: `error` 상태일 때 에러에 접근 가능함
- `data`: `success` 상태일 때 데이터에 접근 가능함

`mutate` 함수에 변수 하나 또는 객체 하나를 넘겨 뮤테이션 함수에 전달할 수 있다. 이 변수는 `onSuccess` 옵션, QueryClient의 `invalidateQueries`, `setQueryData`와 함께 쓸 때 특히 유용하다.

- 중요: `mutate`는 비동기 함수라서 React 16 이하에서는 이벤트 콜백에 바로 쓸 수 없음. `onSubmit`에서 이벤트에 접근해야 한다면 `mutate`를 다른 함수로 감싸야 함. React의 이벤트 풀링(event pooling) 때문임

```tsx
// React 16 이하에서는 동작하지 않음
const CreateTodo = () => {
  const mutation = useMutation({
    mutationFn: (event) => {
      event.preventDefault()
      return fetch('/api', new FormData(event.target))
    },
  })

  return <form onSubmit={mutation.mutate}>...</form>
}

// 동작함
const CreateTodo = () => {
  const mutation = useMutation({
    mutationFn: (formData) => {
      return fetch('/api', formData)
    },
  })
  const onSubmit = (event) => {
    event.preventDefault()
    mutation.mutate(new FormData(event.target))
  }

  return <form onSubmit={onSubmit}>...</form>
}
```

### 뮤테이션 상태 리셋

뮤테이션 요청의 `error`나 `data`를 지워야 할 때는 `reset` 함수를 쓴다.

```tsx
const CreateTodo = () => {
  const [title, setTitle] = useState('')
  const mutation = useMutation({ mutationFn: createTodo })

  const onCreateTodo = (e) => {
    e.preventDefault()
    mutation.mutate({ title })
  }

  return (
    <form onSubmit={onCreateTodo}>
      {mutation.error && (
        <h5 onClick={() => mutation.reset()}>{mutation.error}</h5>
      )}
      <input
        type="text"
        value={title}
        onChange={(e) => setTitle(e.target.value)}
      />
      <br />
      <button type="submit">Create Todo</button>
    </form>
  )
}
```

### 뮤테이션 사이드 이펙트

`useMutation`은 뮤테이션 생명주기의 각 단계에서 사이드 이펙트를 실행할 수 있는 헬퍼 옵션을 제공한다. 뮤테이션 후 쿼리 무효화/리페칭이나 낙관적 업데이트에 유용하다.

```tsx
useMutation({
  mutationFn: addTodo,
  onMutate: (variables, context) => {
    // 뮤테이션이 곧 실행됨
    // 롤백 등에 쓸 데이터를 담은 결과를 선택적으로 반환
    return { id: 1 }
  },
  onError: (error, variables, onMutateResult, context) => {
    // 에러 발생
    console.log(`rolling back optimistic update with id ${onMutateResult.id}`)
  },
  onSuccess: (data, variables, onMutateResult, context) => {
    // 성공
  },
  onSettled: (data, error, variables, onMutateResult, context) => {
    // 성공이든 실패든 상관없음
  },
})
```

- `onMutateResult`: `onMutate`가 반환한 값
- `context`: `MutationFunctionContext`. `mutationFn`과 콜백에 전달되며 다음으로 구성됨
  - `client`: 뮤테이션이 실행되는 `QueryClient`
  - `meta`: 뮤테이션 옵션의 `meta`
  - `mutationKey`: 설정된 경우 뮤테이션 옵션의 `mutationKey`

콜백 함수에서 Promise를 반환하면 다음 콜백을 호출하기 전에 그 Promise를 먼저 기다린다.

```tsx
useMutation({
  mutationFn: addTodo,
  onSuccess: async () => {
    console.log("I'm first!")
  },
  onSettled: async () => {
    console.log("I'm second!")
  },
})
```

`mutate` 호출 시 `useMutation`에 정의한 콜백 외에 컴포넌트별 사이드 이펙트를 위한 추가 콜백을 넘길 수 있다. 뮤테이션 변수 뒤에 `onSuccess`, `onError`, `onSettled`를 넘긴다. 뮤테이션이 끝나기 전에 컴포넌트가 언마운트되면 이 추가 콜백은 실행되지 않는다.

```tsx
useMutation({
  mutationFn: addTodo,
  onSuccess: (data, variables, onMutateResult, context) => {
    // 먼저 실행됨
  },
  onError: (error, variables, onMutateResult, context) => {
    // 먼저 실행됨
  },
  onSettled: (data, error, variables, onMutateResult, context) => {
    // 먼저 실행됨
  },
})

mutate(todo, {
  onSuccess: (data, variables, onMutateResult, context) => {
    // 두 번째로 실행됨
  },
  onError: (error, variables, onMutateResult, context) => {
    // 두 번째로 실행됨
  },
  onSettled: (data, error, variables, onMutateResult, context) => {
    // 두 번째로 실행됨
  },
})
```

### 연속 뮤테이션

`mutate`를 연속으로 호출하면 콜백을 넘긴 위치에 따라 실행 횟수가 다르다.

- `mutate`에 넘긴 콜백은 컴포넌트가 마운트되어 있을 때 단 한 번만 실행됨. `mutate`를 호출할 때마다 뮤테이션 옵저버가 제거되고 다시 구독되기 때문임
- `useMutation`의 핸들러는 `mutate` 호출마다 실행됨
- `mutationFn`은 대개 비동기이므로 뮤테이션이 완료되는 순서가 `mutate` 호출 순서와 다를 수 있음

```tsx
useMutation({
  mutationFn: addTodo,
  onSuccess: (data, variables, onMutateResult, context) => {
    // 3번 호출됨
  },
})

const todos = ['Todo 1', 'Todo 2', 'Todo 3']
todos.forEach((todo) => {
  mutate(todo, {
    onSuccess: (data, variables, onMutateResult, context) => {
      // 어떤 뮤테이션이 먼저 끝나든
      // 마지막 뮤테이션(Todo 3)에 대해 한 번만 실행됨
    },
  })
})
```

### Promise

`mutate` 대신 `mutateAsync`를 쓰면 성공 시 resolve되고 에러 시 throw하는 Promise를 얻는다. 사이드 이펙트를 조합할 때 쓸 수 있다.

```tsx
const mutation = useMutation({ mutationFn: addTodo })

try {
  const todo = await mutation.mutateAsync(todo)
  console.log(todo)
} catch (error) {
  console.error(error)
} finally {
  console.log('done')
}
```

### 재시도

기본적으로 뮤테이션은 에러 시 재시도하지 않지만 `retry` 옵션으로 가능하다.

```tsx
const mutation = useMutation({
  mutationFn: addTodo,
  retry: 3,
})
```

- 기기가 오프라인이라 뮤테이션이 실패했다면 재연결 시 같은 순서로 재시도함

### 뮤테이션 영속화

필요하면 hydration 함수로 뮤테이션을 저장소에 저장했다가 나중에 재개할 수 있다.

```tsx
const queryClient = new QueryClient()

// "addTodo" 뮤테이션 정의
queryClient.setMutationDefaults(['addTodo'], {
  mutationFn: addTodo,
  onMutate: async (variables, context) => {
    // todos 목록에 대한 현재 쿼리 취소
    await context.client.cancelQueries({ queryKey: ['todos'] })

    // 낙관적 todo 생성
    const optimisticTodo = { id: uuid(), title: variables.title }

    // todos 목록에 낙관적 todo 추가
    context.client.setQueryData(['todos'], (old) => [...old, optimisticTodo])

    // 낙관적 todo를 담은 결과 반환
    return { optimisticTodo }
  },
  onSuccess: (result, variables, onMutateResult, context) => {
    // todos 목록의 낙관적 todo를 실제 결과로 교체
    context.client.setQueryData(['todos'], (old) =>
      old.map((todo) =>
        todo.id === onMutateResult.optimisticTodo.id ? result : todo,
      ),
    )
  },
  onError: (error, variables, onMutateResult, context) => {
    // todos 목록에서 낙관적 todo 제거
    context.client.setQueryData(['todos'], (old) =>
      old.filter((todo) => todo.id !== onMutateResult.optimisticTodo.id),
    )
  },
  retry: 3,
})

// 컴포넌트에서 뮤테이션 시작
const mutation = useMutation({ mutationKey: ['addTodo'] })
mutation.mutate({ title: 'title' })

// 기기가 오프라인이라 뮤테이션이 일시 정지되었다면
// 애플리케이션 종료 시 일시 정지된 뮤테이션을 dehydrate할 수 있음
const state = dehydrate(queryClient)

// 애플리케이션 시작 시 다시 hydrate
hydrate(queryClient, state)

// 일시 정지된 뮤테이션 재개
queryClient.resumePausedMutations()
```

### 오프라인 뮤테이션 영속화

`persistQueryClient` 플러그인으로 오프라인 뮤테이션을 영속화하는 경우, 기본 뮤테이션 함수를 제공하지 않으면 페이지를 새로고침한 뒤 뮤테이션을 재개할 수 없다.

- 기술적 한계임. 외부 저장소에 영속화할 때 함수는 직렬화할 수 없으므로 뮤테이션 상태만 저장됨
- hydration 후에는 뮤테이션을 트리거한 컴포넌트가 마운트되어 있지 않을 수 있어 `resumePausedMutations` 호출 시 `No mutationFn found` 에러가 날 수 있음

```tsx
const persister = createAsyncStoragePersister({
  storage: window.localStorage,
})
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      gcTime: 24 * 60 * 60 * 1000, // 24시간
    },
  },
})

// 새로고침 후 일시 정지된 뮤테이션이 재개될 수 있도록 기본 뮤테이션 함수가 필요함
queryClient.setMutationDefaults(['todos'], {
  mutationFn: ({ id, data }) => {
    return api.updateTodo(id, data)
  },
})

export default function App() {
  return (
    <PersistQueryClientProvider
      client={queryClient}
      persistOptions={{ persister }}
      onSuccess={() => {
        // localStorage에서 초기 복원이 성공하면 뮤테이션 재개
        queryClient.resumePausedMutations()
      }}
    >
      <RestOfTheApp />
    </PersistQueryClientProvider>
  )
}
```

### 뮤테이션 스코프 (Mutation Scopes)

기본적으로 모든 뮤테이션은 병렬로 실행된다. 같은 뮤테이션의 `.mutate()`를 여러 번 호출해도 마찬가지다. 이를 피하려면 뮤테이션에 `id`를 가진 `scope`를 준다.

- 같은 `scope.id`를 가진 뮤테이션은 직렬로 실행됨
- 해당 스코프에 진행 중인 뮤테이션이 있으면 새 뮤테이션은 `isPaused: true` 상태로 시작해 큐에 들어감
- 큐에서 차례가 오면 자동으로 재개됨

```tsx
const mutation = useMutation({
  mutationFn: addTodo,
  scope: {
    id: 'todo',
  },
})
```

- 참고 글: TkDodo의 "Mastering Mutations in React Query"

## 쿼리 무효화 (Query Invalidation)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-invalidation

쿼리가 stale이 될 때까지 기다렸다가 다시 가져오는 방식이 항상 통하지는 않는다. 사용자가 한 행동 때문에 쿼리 데이터가 오래되었다는 사실을 확실히 알 때가 특히 그렇다. 이를 위해 `QueryClient`는 쿼리를 stale로 표시하고 필요하면 리페칭까지 하는 `invalidateQueries` 메서드를 제공한다.

```tsx
// 캐시의 모든 쿼리 무효화
queryClient.invalidateQueries()
// 키가 `todos`로 시작하는 모든 쿼리 무효화
queryClient.invalidateQueries({ queryKey: ['todos'] })
```

- 정규화 캐시를 쓰는 다른 라이브러리는 명령적으로 또는 스키마 추론으로 로컬 쿼리를 새 데이터로 갱신하려 함
- TanStack Query는 정규화 캐시 유지에 드는 수작업을 피하고, 그 대신 대상을 지정한 무효화, 백그라운드 리페칭, 원자적 업데이트를 쓰도록 권장함

`invalidateQueries`로 쿼리를 무효화하면 두 가지 일이 일어난다.

- stale로 표시됨. 이 stale 상태는 `useQuery` 등에 설정된 `staleTime`보다 우선함
- 쿼리가 `useQuery` 등으로 현재 렌더링 중이면 백그라운드에서 리페칭됨

### `invalidateQueries`의 쿼리 매칭

`invalidateQueries`, `removeQueries`처럼 부분 쿼리 매칭을 지원하는 API에서는 접두사로 여러 쿼리를 매칭하거나 정확한 쿼리 하나를 매칭할 수 있다. 사용 가능한 필터는 [필터](#필터-filters) 절에서 다룬다.

`todos` 접두사로 쿼리 키가 `todos`로 시작하는 모든 쿼리를 무효화하는 예다.

```tsx
import { useQuery, useQueryClient } from '@tanstack/react-query'

// 컨텍스트에서 QueryClient 가져오기
const queryClient = useQueryClient()

queryClient.invalidateQueries({ queryKey: ['todos'] })

// 아래 두 쿼리 모두 무효화됨
const todoListQuery = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodoList,
})
const todoListQuery = useQuery({
  queryKey: ['todos', { page: 1 }],
  queryFn: fetchTodoList,
})
```

더 구체적인 쿼리 키를 넘겨 특정 변수를 가진 쿼리만 무효화할 수 있다.

```tsx
queryClient.invalidateQueries({
  queryKey: ['todos', { type: 'done' }],
})

// 무효화됨
const todoListQuery = useQuery({
  queryKey: ['todos', { type: 'done' }],
  queryFn: fetchTodoList,
})

// 무효화되지 않음
const todoListQuery = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodoList,
})
```

변수나 하위 키가 없는 `todos` 쿼리만 무효화하려면 `exact: true` 옵션을 넘긴다.

```tsx
queryClient.invalidateQueries({
  queryKey: ['todos'],
  exact: true,
})

// 무효화됨
const todoListQuery = useQuery({
  queryKey: ['todos'],
  queryFn: fetchTodoList,
})

// 무효화되지 않음
const todoListQuery = useQuery({
  queryKey: ['todos', { type: 'done' }],
  queryFn: fetchTodoList,
})
```

더 세밀하게 제어하려면 `predicate` 함수를 넘긴다. 쿼리 캐시의 각 `Query` 인스턴스를 받아 무효화 여부를 `true`/`false`로 반환한다.

```tsx
queryClient.invalidateQueries({
  predicate: (query) =>
    query.queryKey[0] === 'todos' && query.queryKey[1]?.version >= 10,
})

// 무효화됨
const todoListQuery = useQuery({
  queryKey: ['todos', { version: 20 }],
  queryFn: fetchTodoList,
})

// 무효화됨
const todoListQuery = useQuery({
  queryKey: ['todos', { version: 10 }],
  queryFn: fetchTodoList,
})

// 무효화되지 않음
const todoListQuery = useQuery({
  queryKey: ['todos', { version: 5 }],
  queryFn: fetchTodoList,
})
```

## 뮤테이션에 따른 무효화 (Invalidations from Mutations)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/invalidations-from-mutations

쿼리를 무효화하는 방법만큼 언제 무효화할지도 중요하다. 앱에서 뮤테이션이 성공하면 그 변경을 반영하기 위해 무효화하고 리페칭해야 할 관련 쿼리가 있을 가능성이 매우 높다.

예를 들어 새 todo를 등록하는 뮤테이션이 성공했을 때 새 항목이 보이도록 모든 `todos` 쿼리를 무효화하려면 `useMutation`의 `onSuccess`와 `invalidateQueries`를 함께 쓴다.

```tsx
import { useMutation, useQueryClient } from '@tanstack/react-query'

const queryClient = useQueryClient()

// 성공하면 `todos`, `reminders` 키를 가진 쿼리 무효화
const mutation = useMutation({
  mutationFn: addTodo,
  onSuccess: async () => {
    // 쿼리 하나를 무효화하는 경우
    await queryClient.invalidateQueries({ queryKey: ['todos'] })

    // 여러 쿼리를 무효화하는 경우
    await Promise.all([
      queryClient.invalidateQueries({ queryKey: ['todos'] }),
      queryClient.invalidateQueries({ queryKey: ['reminders'] }),
    ])
  },
})
```

- `onSuccess`에서 Promise를 반환하면 뮤테이션이 완전히 끝나기 전에 데이터가 갱신됨. 즉 `onSuccess`가 끝날 때까지 `isPending`이 `true`로 유지됨
- `useMutation`의 다른 콜백에서도 무효화를 연결할 수 있음
- 뮤테이션 후 자동 무효화 기법은 TkDodo의 "Automatic Query Invalidation after Mutations" 글을 참고함

## 뮤테이션 응답으로 갱신 (Updates from Mutation Responses)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/updates-from-mutation-responses

서버의 객체를 수정하는 뮤테이션은 응답에 새 객체를 돌려주는 경우가 많다. 해당 항목의 쿼리를 리페칭해 이미 가진 데이터를 다시 받느라 네트워크 호출을 낭비하는 대신, 뮤테이션 함수가 반환한 객체로 `setQueryData`를 호출해 기존 쿼리를 즉시 갱신할 수 있다.

```tsx
const queryClient = useQueryClient()

const mutation = useMutation({
  mutationFn: editTodo,
  onSuccess: (data) => {
    queryClient.setQueryData(['todo', { id: 5 }], data)
  },
})

mutation.mutate({
  id: 5,
  name: 'Do the laundry',
})

// 아래 쿼리는 성공한 뮤테이션의 응답으로 갱신됨
const { status, data, error } = useQuery({
  queryKey: ['todo', { id: 5 }],
  queryFn: fetchTodoById,
})
```

`onSuccess` 로직을 재사용하려면 커스텀 훅으로 만든다.

```tsx
const useMutateTodo = () => {
  const queryClient = useQueryClient()

  return useMutation({
    mutationFn: editTodo,
    // 두 번째 인자는 `mutate` 함수가 받은 variables 객체
    onSuccess: (data, variables) => {
      queryClient.setQueryData(['todo', { id: variables.id }], data)
    },
  })
}
```

### 불변성

`setQueryData`로 갱신할 때는 반드시 불변(immutable) 방식이어야 한다. 캐시에서 가져온 데이터를 제자리에서 변경해 캐시에 직접 쓰면 처음에는 동작할 수 있어도 미묘한 버그로 이어진다.

```tsx
queryClient.setQueryData(['posts', { id }], (oldData) => {
  if (oldData) {
    // 하지 말 것
    oldData.title = 'my new post title'
  }
  return oldData
})

queryClient.setQueryData(
  ['posts', { id }],
  // 올바른 방법
  (oldData) =>
    oldData
      ? {
          ...oldData,
          title: 'my new post title',
        }
      : oldData,
)
```

## 낙관적 업데이트 (Optimistic Updates)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/optimistic-updates

뮤테이션이 끝나기 전에 UI를 낙관적으로 갱신하는 방법은 두 가지다. `onMutate` 옵션으로 캐시를 직접 갱신하거나, `useMutation` 결과로 반환되는 `variables`를 활용해 UI를 갱신한다.

### UI를 통한 방법

캐시와 직접 상호작용하지 않으므로 더 단순하다.

```tsx
const addTodoMutation = useMutation({
  mutationFn: (newTodo: string) => axios.post('/api/data', { text: newTodo }),
  // 리페칭이 끝날 때까지 뮤테이션이 `pending`에 머물도록
  // 쿼리 무효화의 Promise를 반드시 반환함
  onSettled: () => queryClient.invalidateQueries({ queryKey: ['todos'] }),
})

const { isPending, submittedAt, variables, mutate, isError } = addTodoMutation
```

`addTodoMutation.variables`에 추가한 todo가 담긴다. 쿼리를 렌더링하는 목록에서 뮤테이션이 `isPending`인 동안 항목을 하나 덧붙인다.

```tsx
<ul>
  {todoQuery.items.map((todo) => (
    <li key={todo.id}>{todo.text}</li>
  ))}
  {isPending && <li style={{ opacity: 0.5 }}>{variables}</li>}
</ul>
```

- 뮤테이션이 pending인 동안 다른 `opacity`로 임시 항목을 렌더링함
- 완료되면 임시 항목은 자동으로 사라지고, 리페칭이 성공했다면 목록에 "일반 항목"으로 보임
- 뮤테이션이 실패해도 항목이 사라짐. 원하면 `isError` 상태를 확인해 계속 보여 줄 수 있음
- 뮤테이션이 실패해도 `variables`는 지워지지 않으므로 재시도 버튼도 만들 수 있음

```tsx
{
  isError && (
    <li style={{ color: 'red' }}>
      {variables}
      <button onClick={() => mutate(variables)}>Retry</button>
    </li>
  )
}
```

#### 뮤테이션과 쿼리가 다른 컴포넌트에 있을 때

뮤테이션과 쿼리가 같은 컴포넌트에 있으면 위 방법이 잘 동작한다. 다른 컴포넌트의 뮤테이션에는 전용 훅 `useMutationState`로 접근할 수 있으며, `mutationKey`와 함께 쓰는 것이 가장 좋다.

```tsx
// 앱 어딘가
const { mutate } = useMutation({
  mutationFn: (newTodo: string) => axios.post('/api/data', { text: newTodo }),
  onSettled: () => queryClient.invalidateQueries({ queryKey: ['todos'] }),
  mutationKey: ['addTodo'],
})

// 다른 곳에서 variables 접근
const variables = useMutationState<string>({
  filters: { mutationKey: ['addTodo'], status: 'pending' },
  select: (mutation) => mutation.state.variables,
})
```

- 여러 뮤테이션이 동시에 실행될 수 있으므로 `variables`는 배열임
- 항목에 고유 키가 필요하면 `mutation.state.submittedAt`도 선택할 수 있음. 동시에 여러 낙관적 업데이트를 보여 주기도 쉬워짐

### 캐시를 통한 방법

뮤테이션 전에 상태를 낙관적으로 갱신해 두어도 뮤테이션은 실패할 수 있다. 대부분은 낙관적 쿼리를 리페칭해 실제 서버 상태로 되돌리면 되지만, 리페칭이 제대로 동작하지 않거나 뮤테이션 에러가 리페칭을 불가능하게 하는 서버 문제일 수도 있다. 이럴 때는 갱신을 롤백한다.

`useMutation`의 `onMutate` 핸들러가 반환한 값은 나중에 `onError`와 `onSettled` 핸들러에 `onMutateResult` 인자로 전달된다. 대부분은 롤백에 필요한 값을 넘기는 것이 가장 유용하다.

#### 새 todo 추가 시 todo 목록 갱신

```tsx
const queryClient = useQueryClient()

useMutation({
  mutationFn: updateTodo,
  // mutate가 호출되면
  onMutate: async (newTodo, context) => {
    // 진행 중인 리페칭 취소
    // (낙관적 업데이트를 덮어쓰지 않도록)
    await context.client.cancelQueries({ queryKey: ['todos'] })

    // 이전 값 스냅숏
    const previousTodos = context.client.getQueryData(['todos'])

    // 새 값으로 낙관적 업데이트
    context.client.setQueryData(['todos'], (old) => [...old, newTodo])

    // 스냅숏 값을 담은 결과 반환
    return { previousTodos }
  },
  // 뮤테이션이 실패하면
  // onMutate가 반환한 결과로 롤백
  onError: (err, newTodo, onMutateResult, context) => {
    context.client.setQueryData(['todos'], onMutateResult.previousTodos)
  },
  // 성공이든 실패든 항상 리페칭
  onSettled: (data, error, variables, onMutateResult, context) =>
    context.client.invalidateQueries({ queryKey: ['todos'] }),
})
```

#### 단일 todo 갱신

```tsx
useMutation({
  mutationFn: updateTodo,
  // mutate가 호출되면
  onMutate: async (newTodo, context) => {
    // 진행 중인 리페칭 취소
    await context.client.cancelQueries({ queryKey: ['todos', newTodo.id] })

    // 이전 값 스냅숏
    const previousTodo = context.client.getQueryData(['todos', newTodo.id])

    // 새 값으로 낙관적 업데이트
    context.client.setQueryData(['todos', newTodo.id], newTodo)

    // 이전 todo와 새 todo를 담은 결과 반환
    return { previousTodo, newTodo }
  },
  // 실패하면 위에서 반환한 결과 사용
  onError: (err, newTodo, onMutateResult, context) => {
    context.client.setQueryData(
      ['todos', onMutateResult.newTodo.id],
      onMutateResult.previousTodo,
    )
  },
  // 성공이든 실패든 항상 리페칭
  onSettled: (newTodo, error, variables, onMutateResult, context) =>
    context.client.invalidateQueries({ queryKey: ['todos', newTodo.id] }),
})
```

`onError`, `onSuccess`를 따로 두는 대신 `onSettled` 하나로 처리할 수도 있다.

```tsx
useMutation({
  mutationFn: updateTodo,
  // ...
  onSettled: async (newTodo, error, variables, onMutateResult, context) => {
    if (error) {
      // 처리
    }
  },
})
```

### 언제 무엇을 쓰는가

- 낙관적 결과를 보여 줄 곳이 한 군데뿐이라면 `variables`로 UI를 직접 갱신하는 방법이 코드가 적고 이해하기 쉬움. 롤백을 처리할 필요도 없음
- 화면의 여러 곳이 갱신을 알아야 한다면 캐시를 직접 조작하는 방법이 이를 자동으로 처리해 줌
- 참고 글: TkDodo의 "Concurrent Optimistic Updates in React Query"

## 쿼리 취소 (Query Cancellation)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/query-cancellation

TanStack Query는 각 쿼리 함수에 `AbortSignal` 인스턴스를 제공한다. 쿼리가 오래되었거나 비활성 상태가 되면 이 `signal`이 abort된다. 즉 모든 쿼리는 취소 가능하며, 원하면 쿼리 함수 안에서 취소에 대응할 수 있다. 일반적인 async/await 문법을 그대로 쓰면서 자동 취소의 이점을 모두 누릴 수 있다.

- `AbortController` API는 대부분의 런타임 환경에서 쓸 수 있으며, 지원하지 않는 환경이면 폴리필이 필요함

### 기본 동작

기본적으로 Promise가 resolve되기 전에 언마운트되거나 쓰이지 않게 된 쿼리는 취소되지 않으며, Promise가 resolve되면 결과 데이터가 캐시에 들어간다. 쿼리를 받기 시작했다가 끝나기 전에 컴포넌트를 언마운트한 경우에 유용하다. 컴포넌트를 다시 마운트했을 때 쿼리가 아직 가비지 컬렉션되지 않았다면 그 데이터를 쓸 수 있기 때문이다.

하지만 `AbortSignal`을 소비(consume)하면 Promise가 취소되고(예: fetch가 abort됨) 따라서 쿼리도 취소되어야 한다. 쿼리가 취소되면 상태가 이전 상태로 되돌아간다.

### `fetch` 사용

```tsx
const query = useQuery({
  queryKey: ['todos'],
  queryFn: async ({ signal }) => {
    const todosResponse = await fetch('/todos', {
      // fetch 하나에 signal 전달
      signal,
    })
    const todos = await todosResponse.json()

    const todoDetails = todos.map(async ({ details }) => {
      const response = await fetch(details, {
        // 여러 fetch에 전달해도 됨
        signal,
      })
      return response.json()
    })

    return Promise.all(todoDetails)
  },
})
```

### `axios` 사용 (v0.22.0+)

```tsx
import axios from 'axios'

const query = useQuery({
  queryKey: ['todos'],
  queryFn: ({ signal }) =>
    axios.get('/todos', {
      // `axios`에 signal 전달
      signal,
    }),
})
```

v0.22.0 미만이라면 `CancelToken`을 만들어 signal의 `abort` 이벤트에서 취소한다.

```tsx
import axios from 'axios'

const query = useQuery({
  queryKey: ['todos'],
  queryFn: ({ signal }) => {
    // 이 요청용 CancelToken source 생성
    const CancelToken = axios.CancelToken
    const source = CancelToken.source()

    const promise = axios.get('/todos', {
      // 요청에 source token 전달
      cancelToken: source.token,
    })

    // TanStack Query가 abort 신호를 보내면 요청 취소
    signal?.addEventListener('abort', () => {
      source.cancel('Query was cancelled by TanStack Query')
    })

    return promise
  },
})
```

### `XMLHttpRequest` 사용

```tsx
const query = useQuery({
  queryKey: ['todos'],
  queryFn: ({ signal }) => {
    return new Promise((resolve, reject) => {
      var oReq = new XMLHttpRequest()
      oReq.addEventListener('load', () => {
        resolve(JSON.parse(oReq.responseText))
      })
      signal?.addEventListener('abort', () => {
        oReq.abort()
        reject()
      })
      oReq.open('GET', '/todos')
      oReq.send()
    })
  },
})
```

### `graphql-request` 사용

클라이언트의 `request` 메서드에 `AbortSignal`을 설정한다. v4.0.0 미만이라면 `GraphQLClient` 생성자에 설정한다.

```tsx
const client = new GraphQLClient(endpoint)

const query = useQuery({
  queryKey: ['todos'],
  queryFn: ({ signal }) => {
    return client.request({ document: query, signal })
  },
})
```

```tsx
// graphql-request v4.0.0 미만
const query = useQuery({
  queryKey: ['todos'],
  queryFn: ({ signal }) => {
    const client = new GraphQLClient(endpoint, {
      signal,
    })
    return client.request(query, variables)
  },
})
```

### 수동 취소

요청이 오래 걸리면 사용자가 취소 버튼으로 요청을 멈추게 하고 싶을 수 있다. `queryClient.cancelQueries({ queryKey })`를 호출하면 쿼리가 취소되고 이전 상태로 되돌아간다. 쿼리 함수에 전달된 `signal`을 소비했다면 Promise도 함께 취소된다.

```tsx
const query = useQuery({
  queryKey: ['todos'],
  queryFn: async ({ signal }) => {
    const resp = await fetch('/todos', { signal })
    return resp.json()
  },
})

const queryClient = useQueryClient()

return (
  <button
    onClick={(e) => {
      e.preventDefault()
      queryClient.cancelQueries({ queryKey: ['todos'] })
    }}
  >
    Cancel
  </button>
)
```

### 취소 옵션 (Cancel Options)

취소 동작을 제어한다.

```tsx
// 특정 쿼리를 조용히 취소
await queryClient.cancelQueries({ queryKey: ['posts'] }, { silent: true })
```

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `silent?: boolean` | `false` | `true`면 `CancelledError`가 옵저버(예: `onError` 콜백)와 관련 알림으로 전파되지 않고, reject 대신 재시도 Promise를 반환함 |
| `revert?: boolean` | `true` | `true`면 진행 중이던 페칭 직전의 쿼리 상태(data, status)를 복원하고 `fetchStatus`를 `idle`로 되돌림. 이전 데이터가 없었을 때만 throw함 |

### 제한 사항

- Suspense 훅(`useSuspenseQuery`, `useSuspenseQueries`, `useSuspenseInfiniteQuery`)에서는 취소가 동작하지 않음

## 스크롤 복원 (Scroll Restoration)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/scroll-restoration

전통적으로 브라우저에서 이전에 방문한 페이지로 돌아가면 떠나기 전 스크롤 위치에 정확히 놓인다. 이를 스크롤 복원이라 하는데, 웹 애플리케이션이 클라이언트 측 데이터 페칭으로 옮겨 가면서 이 기능이 퇴보했다.

- TanStack Query가 스크롤 복원을 직접 구현하지는 않음
- 대신 SPA에서 복원이 깨지는 가장 큰 원인인 "리페칭으로 인한 UI 리셋"을 없앰
- 이전에 가져온 데이터를 캐시에 유지하고(필요하면 `placeholderData`도 사용) 페이지로 돌아올 때 안정된 레이아웃으로 즉시 렌더링하므로, 라우터가 처리하는 스크롤 복원(TanStack Router, React Router의 `ScrollRestoration`, 히스토리 기반 커스텀 구현 등)이 안정적으로 동작함
- 쿼리 결과가 캐시되어 쿼리 렌더링 시 동기적으로 가져올 수 있으므로, 페이지네이션/무한 쿼리를 포함한 모든 쿼리에서 스크롤 복원이 별도 작업 없이 동작함
- 쿼리가 충분히 오래 캐시되어 있고(기본 5분) 가비지 컬렉션되지 않았다면 항상 동작함

## 필터 (Filters)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/filters

TanStack Query의 일부 메서드는 `QueryFilters`나 `MutationFilters` 객체를 받는다.

### 쿼리 필터 (Query Filters)

쿼리를 매칭할 조건을 담은 객체다.

```tsx
// 모든 쿼리 취소
await queryClient.cancelQueries()

// 키가 `posts`로 시작하는 비활성 쿼리 모두 제거
queryClient.removeQueries({ queryKey: ['posts'], type: 'inactive' })

// 모든 활성 쿼리 리페칭
await queryClient.refetchQueries({ type: 'active' })

// 키가 `posts`로 시작하는 활성 쿼리 모두 리페칭
await queryClient.refetchQueries({ queryKey: ['posts'], type: 'active' })
```

| 프로퍼티 | 설명 |
| --- | --- |
| `queryKey?: QueryKey` | 매칭할 쿼리 키 |
| `exact?: boolean` | 쿼리 키로 포함 검색하지 않고, 넘긴 키와 정확히 같은 쿼리만 반환 |
| `type?: 'active' \| 'inactive' \| 'all'` | 기본 `all`. `active`면 활성 쿼리, `inactive`면 비활성 쿼리를 매칭 |
| `stale?: boolean` | `true`면 stale 쿼리, `false`면 fresh 쿼리를 매칭 |
| `fetchStatus?: FetchStatus` | `fetching`이면 페칭 중인 쿼리, `paused`면 페칭하려다 일시 정지된 쿼리, `idle`이면 페칭 중이 아닌 쿼리 |
| `predicate?: (query: Query) => boolean` | 매칭된 모든 쿼리에 적용하는 최종 필터. 다른 필터가 없으면 캐시의 모든 쿼리에 대해 평가됨 |

### 뮤테이션 필터 (Mutation Filters)

뮤테이션을 매칭할 조건을 담은 객체다.

```tsx
// 실행 중인 모든 뮤테이션 수
await queryClient.isMutating()

// mutationKey로 필터링
await queryClient.isMutating({ mutationKey: ['post'] })

// predicate 함수로 필터링
await queryClient.isMutating({
  predicate: (mutation) => mutation.state.variables?.id === 1,
})
```

| 프로퍼티 | 설명 |
| --- | --- |
| `mutationKey?: MutationKey` | 매칭할 뮤테이션 키 |
| `exact?: boolean` | 넘긴 키와 정확히 같은 뮤테이션만 반환 |
| `status?: MutationStatus` | 상태로 뮤테이션 필터링 |
| `predicate?: (mutation: Mutation) => boolean` | 매칭된 모든 뮤테이션에 적용하는 최종 필터. 다른 필터가 없으면 캐시의 모든 뮤테이션에 대해 평가됨 |

### 유틸리티

```tsx
// 쿼리가 주어진 쿼리 필터와 매칭되는지 boolean 반환
const isMatching = matchQuery(filters, query)

// 뮤테이션이 주어진 뮤테이션 필터와 매칭되는지 boolean 반환
const isMatching = matchMutation(filters, mutation)
```

## 성능과 요청 워터폴 (Performance & Request Waterfalls)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/request-waterfalls

React Query가 API 자체를 빠르게 만들 수는 없지만, 최고의 성능을 내려면 React Query를 쓰는 방식에도 주의해야 한다. 컴포넌트 안에서 데이터를 가져오는 라이브러리를 쓸 때 가장 큰 성능상 함정은 요청 워터폴이다. 다음 가이드는 이 내용을 바탕으로 한다.

- Prefetching & Router Integration: 애플리케이션이나 API를 재구성하기 어려울 때 데이터를 미리 가져오는 방법
- Server Rendering & Hydration: 서버에서 데이터를 미리 가져와 클라이언트로 넘겨 다시 가져오지 않게 하는 방법
- Advanced Server Rendering: 이 패턴을 Server Components와 스트리밍 서버 렌더링에 적용하는 방법

### 요청 워터폴이란

어떤 리소스(코드, CSS, 이미지, 데이터) 요청이 다른 리소스 요청이 끝난 뒤에야 시작되는 현상이다. 웹 페이지에서 브라우저는 CSS, JS 등을 불러오기 전에 마크업부터 불러와야 하므로 이것도 워터폴이다.

```
1. |-> Markup
2.   |-> CSS
2.   |-> JS
2.   |-> Image
```

JS 파일 안에서 CSS를 가져오면 이중 워터폴이 된다.

```
1. |-> Markup
2.   |-> JS
3.     |-> CSS
```

그 CSS가 배경 이미지를 쓰면 삼중 워터폴이다.

```
1. |-> Markup
2.   |-> JS
3.     |-> CSS
4.       |-> Image
```

- 워터폴을 찾고 분석하는 가장 좋은 방법은 브라우저 devtools의 Network 탭을 여는 것임
- 리소스가 로컬에 캐시되지 않았다면 워터폴의 각 단계는 최소 한 번의 서버 왕복(roundtrip)을 의미함
- 따라서 워터폴의 악영향은 사용자의 지연 시간에 크게 좌우됨. 삼중 워터폴은 실제로 4번의 왕복이므로, 3G나 나쁜 네트워크에서 흔한 250ms 지연이면 지연 시간만으로 4 × 250 = 1000ms가 걸림. 첫 예처럼 2번 왕복으로 평평하게 만들면 500ms로 줄어듦

### 요청 워터폴과 React Query

서버 렌더링이 없는 경우를 먼저 보면, 쿼리를 시작하기 전에 JS를 불러와야 하므로 데이터를 화면에 보여 주기까지 이중 워터폴이 있다.

```
1. |-> Markup
2.   |-> JS
3.     |-> Query
```

이를 바탕으로 React Query에서 워터폴을 만드는 패턴은 세 가지다.

- 단일 컴포넌트 워터폴 / 직렬 쿼리
- 중첩 컴포넌트 워터폴
- 코드 분할

### 단일 컴포넌트 워터폴 / 직렬 쿼리

한 컴포넌트가 쿼리 하나를 가져온 뒤 다른 쿼리를 가져오면 워터폴이다. 두 번째 쿼리가 첫 쿼리의 데이터에 의존하는 의존 쿼리일 때 생긴다(의존 쿼리 절의 `getUserByEmail` → `getProjectsByUser` 예시).

- 항상 가능하지는 않지만, 최적의 성능을 위해서는 두 데이터를 한 쿼리로 가져오도록 API를 재구성하는 편이 좋음 (예: `getProjectsByUserEmail`)
- API를 바꾸지 않고 의존 쿼리를 완화하는 다른 방법은 지연 시간이 낮은 서버로 워터폴을 옮기는 것. Server Components의 아이디어임

Suspense와 함께 쓸 때도 직렬 쿼리가 생긴다.

```tsx
function App () {
  // 다음 쿼리들은 직렬로 실행되어 서버 왕복이 따로따로 일어남
  const usersQuery = useSuspenseQuery({ queryKey: ['users'], queryFn: fetchUsers })
  const teamsQuery = useSuspenseQuery({ queryKey: ['teams'], queryFn: fetchTeams })
  const projectsQuery = useSuspenseQuery({ queryKey: ['projects'], queryFn: fetchProjects })

  // 위 쿼리들이 렌더링을 suspend하므로
  // 모든 쿼리가 끝날 때까지 아무 데이터도 렌더링되지 않음
  ...
}
```

일반 `useQuery`라면 병렬로 실행된다. 한 컴포넌트에 suspense 쿼리가 여러 개라면 항상 `useSuspenseQueries`를 쓰면 쉽게 해결된다.

```tsx
const [usersQuery, teamsQuery, projectsQuery] = useSuspenseQueries({
  queries: [
    { queryKey: ['users'], queryFn: fetchUsers },
    { queryKey: ['teams'], queryFn: fetchTeams },
    { queryKey: ['projects'], queryFn: fetchProjects },
  ],
})
```

### 중첩 컴포넌트 워터폴

부모와 자식 컴포넌트 모두에 쿼리가 있고, 부모가 자기 쿼리가 끝날 때까지 자식을 렌더링하지 않을 때 생긴다. `useQuery`와 `useSuspenseQuery` 모두에서 일어날 수 있다. 자식이 부모 데이터에 따라 조건부로 렌더링되거나 부모가 넘겨준 결과 일부로 쿼리를 만든다면 "의존적인" 중첩 컴포넌트 워터폴이다.

먼저 자식이 부모에 의존하지 않는 경우다.

```tsx
function Article({ id }) {
  const { data: articleData, isPending } = useQuery({
    queryKey: ['article', id],
    queryFn: getArticleById,
  })

  if (isPending) {
    return 'Loading article...'
  }

  return (
    <>
      <ArticleHeader articleData={articleData} />
      <ArticleBody articleData={articleData} />
      <Comments id={id} />
    </>
  )
}

function Comments({ id }) {
  const { data, isPending } = useQuery({
    queryKey: ['article-comments', id],
    queryFn: getArticleCommentsById,
  })

  ...
}
```

`<Comments>`가 받는 `id`는 `<Article>`이 렌더링될 때 이미 있으므로 글과 댓글을 동시에 가져오지 못할 이유가 없다. 실제 앱에서는 자식이 훨씬 깊이 중첩되어 찾기도 고치기도 어렵지만, 이 예에서는 댓글 쿼리를 부모로 끌어올리면 워터폴이 평평해진다.

```tsx
function Article({ id }) {
  const { data: articleData, isPending: articlePending } = useQuery({
    queryKey: ['article', id],
    queryFn: getArticleById,
  })

  const { data: commentsData, isPending: commentsPending } = useQuery({
    queryKey: ['article-comments', id],
    queryFn: getArticleCommentsById,
  })

  if (articlePending) {
    return 'Loading article...'
  }

  return (
    <>
      <ArticleHeader articleData={articleData} />
      <ArticleBody articleData={articleData} />
      {commentsPending ? (
        'Loading comments...'
      ) : (
        <Comments commentsData={commentsData} />
      )}
    </>
  )
}
```

- 이제 두 쿼리가 병렬로 실행됨. Suspense를 쓴다면 두 쿼리를 `useSuspenseQueries` 하나로 합침
- 다른 방법으로 `<Article>`에서 댓글을 프리페칭하거나, 페이지 로드/이동 시 라우터 수준에서 두 쿼리를 프리페칭할 수 있음

다음은 의존적인 중첩 컴포넌트 워터폴이다.

```tsx
function Feed() {
  const { data, isPending } = useQuery({
    queryKey: ['feed'],
    queryFn: getFeed,
  })

  if (isPending) {
    return 'Loading feed...'
  }

  return (
    <>
      {data.map((feedItem) => {
        if (feedItem.type === 'GRAPH') {
          return <GraphFeedItem key={feedItem.id} feedItem={feedItem} />
        }

        return <StandardFeedItem key={feedItem.id} feedItem={feedItem} />
      })}
    </>
  )
}

function GraphFeedItem({ feedItem }) {
  const { data, isPending } = useQuery({
    queryKey: ['graph', feedItem.id],
    queryFn: getGraphDataById,
  })

  ...
}
```

두 번째 쿼리 `getGraphDataById`는 두 가지 방식으로 부모에 의존한다. `feedItem`이 그래프일 때만 실행되고, 부모의 `id`가 필요하다.

```
1. |> getFeed()
2.   |> getGraphDataById()
```

- 쿼리를 부모로 끌어올리거나 프리페칭을 추가하는 것만으로는 쉽게 평평하게 만들 수 없음
- 한 가지 방법은 `getFeed` 쿼리가 그래프 데이터를 포함하도록 API를 리팩터링하는 것
- 더 고급 방법은 Server Components로 워터폴을 서버로 옮기는 것이지만 아키텍처상 큰 변화일 수 있음
- 워터폴이 여기저기 조금 있어도 좋은 성능을 낼 수 있음. 흔한 성능 문제라는 점을 알고 주의하면 됨

### 코드 분할

좋은 성능을 내려면 JS 코드를 작은 청크로 나눠 필요한 부분만 불러오는 것이 중요하지만, 이 방식은 워터폴을 만들기 쉽다. 분할된 코드 안에 쿼리까지 있으면 문제가 더 커진다. 위 Feed 예시에서 `GraphFeedItem`을 지연 로딩한다고 하자.

```tsx
// GraphFeedItem 컴포넌트를 지연 로딩하므로
// 무언가 렌더링하기 전까지 로딩이 시작되지 않음
const GraphFeedItem = React.lazy(() => import('./GraphFeedItem'))

function Feed() {
  // ... 앞의 예와 동일
}

// GraphFeedItem.tsx
function GraphFeedItem({ feedItem }) {
  const { data, isPending } = useQuery({
    queryKey: ['graph', feedItem.id],
    queryFn: getGraphDataById,
  })

  ...
}
```

이 예는 이중 워터폴이다.

```
1. |> getFeed()
2.   |> JS for <GraphFeedItem>
3.     |> getGraphDataById()
```

첫 페이지 로드까지 고려하면 그래프를 렌더링하기 전에 서버 왕복을 5번 해야 한다.

```
1. |> Markup
2.   |> JS for <Feed>
3.     |> getFeed()
4.       |> JS for <GraphFeedItem>
5.         |> getGraphDataById()
```

- 서버 렌더링에서는 모습이 조금 다름
- `<Feed>`를 담은 라우트도 코드 분할되는 경우가 흔해서 한 단계가 더 늘 수 있음

코드 분할의 경우 `getGraphDataById` 쿼리를 `<Feed>`로 끌어올려 조건부로 실행하거나 조건부 프리페칭을 추가하면 쿼리를 코드와 병렬로 가져올 수 있다.

```
1. |> getFeed()
2.   |> getGraphDataById()
2.   |> JS for <GraphFeedItem>
```

다만 이렇게 하면 `getGraphDataById`의 데이터 페칭 코드가 `<Feed>`와 같은 번들에 포함되므로 다음 둘 중 하나를 골라야 한다.

- 거의 쓰지 않더라도 모든 데이터 페칭 코드를 메인 번들에 넣을지
- 데이터 페칭 코드를 분할된 번들에 넣고 워터폴을 감수할지

둘 다 썩 좋은 선택지는 아니며, 이 점이 Server Components가 나온 동기 중 하나다. Server Components를 쓰면 둘 다 피할 수 있다.

### 정리

요청 워터폴은 트레이드오프가 많은, 흔하고 복잡한 성능 문제다. 실수로 만들기 쉬운 경로는 다음과 같다.

- 부모에 이미 쿼리가 있는 줄 모르고 자식에 쿼리 추가
- 자식에 이미 쿼리가 있는 줄 모르고 부모에 쿼리 추가
- 쿼리를 가진 자손이 있는 컴포넌트를, 쿼리를 가진 조상이 있는 새 부모로 이동

이런 우발적 복잡성 때문에 워터폴을 의식하고 정기적으로 점검하는 것이 좋다(가끔 Network 탭을 확인하는 것이 좋은 방법). 모두 평평하게 만들 필요는 없지만 영향이 큰 것은 주시해야 한다.

## 프리페칭과 라우터 통합 (Prefetching & Router Integration)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/prefetching

어떤 데이터가 필요할 것을 알거나 예상할 때 프리페칭으로 캐시를 미리 채우면 더 빠른 경험을 줄 수 있다. 프리페칭 패턴은 네 가지다.

1. 이벤트 핸들러에서
2. 컴포넌트에서
3. 라우터 통합으로
4. 서버 렌더링 중에 (라우터 통합의 다른 형태)

여기서는 앞의 세 가지를 다루고, 네 번째는 SSR 가이드에서 다룬다. 프리페칭의 특별한 용도 하나는 요청 워터폴을 피하는 것이다.

### `query`로 프리페칭

이 방법은 이제 지원 중단된 `prefetchQuery`, `ensureQueryData` 메서드를 대체한다. 두 메서드는 다음 메이저 버전에서 제거될 예정이다.

`query` 메서드는 기본적으로 다음과 같이 동작한다.

- 쿼리 함수 실행
- 결과 캐싱
- 쿼리 결과 반환
- 에러가 나면 throw

프리페칭에서는 이 기본값을 바꾸고 싶을 때가 많다.

- `query`는 캐시에 있는 데이터가 fresh한지 판단할 때 `queryClient`에 설정된 기본 `staleTime`을 씀
- `query({ queryKey: ['todos'], queryFn: fn, staleTime: 5 * 1000 })`처럼 특정 `staleTime`을 넘길 수 있음
  - 이 `staleTime`은 해당 페칭에만 쓰이므로 `useQuery` 호출에도 따로 설정해야 함
  - 기본 `staleTime`과 무관하게 캐시에 데이터가 있으면 항상 반환하려면 `staleTime`에 `"static"`을 넘김
  - 팁: 서버에서 프리페칭한다면 해당 `queryClient`의 기본 `staleTime`을 `0`보다 크게 설정해 호출마다 `staleTime`을 넘기지 않아도 되게 함
- 프리페칭한 쿼리를 쓰는 `useQuery` 인스턴스가 없으면 `gcTime` 이후 삭제되고 가비지 컬렉션됨
- 중요하지 않은 데이터의 프리페칭이라면 Promise를 `void`로 버리고 `.catch(noop)`으로 에러를 삼킬 수 있음. 쿼리는 보통 `useQuery`에서 다시 페칭을 시도하므로 프리페칭 실패에 대한 자연스러운 대비책이 됨

```tsx
import { noop } from '@tanstack/react-query'

const prefetchTodos = async () => {
  await queryClient
    .query({
      queryKey: ['todos'],
      queryFn: fetchTodos,
      // 보통 `useQuery`에서 다시 가져오므로 여기서는 에러를 삼킴
    })
    .catch(noop)
}
```

무한 쿼리를 프리페칭할 때는 `infiniteQuery`에 `getNextPageParam`을 넘긴다.

- 캐시가 비어 있으면 기본으로 첫 페이지만 가져오며, `pages`로 더 많은 페이지를 요청할 수 있음
- 캐시에 stale 페이지가 이미 있는데 `pages`를 생략하면 캐시된 페이지 수만큼 리페칭함

```tsx
import { noop } from '@tanstack/react-query'

const prefetchProjects = async () => {
  await queryClient
    .infiniteQuery({
      queryKey: ['projects'],
      queryFn: fetchProjects,
      initialPageParam: 0,
      getNextPageParam: (lastPage, pages) => lastPage.nextCursor,
      pages: 3, // 처음 3페이지 프리페칭
    })
    .catch(noop)
}
```

### 이벤트 핸들러에서 프리페칭

사용자가 무언가와 상호작용할 때 프리페칭하는 단순한 형태다. `onMouseEnter`나 `onFocus`에서 `queryClient.query`로 프리페칭을 시작한다.

```tsx
function ShowDetailsButton() {
  const queryClient = useQueryClient()

  const prefetch = () => {
    void queryClient.query({
      queryKey: ['details'],
      queryFn: getDetailsData,
      // 프리페칭은 데이터가 staleTime보다 오래되었을 때만 실행되므로
      // 이런 경우 반드시 staleTime을 설정해야 함
      staleTime: 60 * 1000,
    }).catch(noop)
  }

  return (
    <button onMouseEnter={prefetch} onFocus={prefetch} onClick={...}>
      Show Details
    </button>
  )
}
```

### 컴포넌트에서 프리페칭

자식이나 자손이 특정 데이터를 필요로 할 것을 알지만, 다른 쿼리가 로딩을 끝낼 때까지 렌더링할 수 없을 때 컴포넌트 생명주기 중 프리페칭이 유용하다. 워터폴 가이드의 `Article`/`Comments` 예시는 다음 워터폴을 만든다.

```
1. |> getArticleById()
2.   |> getArticleCommentsById()
```

댓글 쿼리를 부모로 끌어올려 prop으로 넘기는 방법도 있지만, 컴포넌트가 서로 관련 없고 사이에 여러 단계가 있다면 어렵거나 바람직하지 않다. 이때는 부모에서 쿼리를 프리페칭한다. 가장 간단한 방법은 쿼리를 쓰되 결과를 무시하는 것이다.

```tsx
function Article({ id }) {
  const { data: articleData, isPending } = useQuery({
    queryKey: ['article', id],
    queryFn: getArticleById,
  })

  // 프리페칭
  useQuery({
    queryKey: ['article-comments', id],
    queryFn: getArticleCommentsById,
    // 이 쿼리가 바뀔 때 리렌더링을 피하는 선택적 최적화
    notifyOnChangeProps: [],
  })

  if (isPending) {
    return 'Loading article...'
  }

  return (
    <>
      <ArticleHeader articleData={articleData} />
      <ArticleBody articleData={articleData} />
      <Comments id={id} />
    </>
  )
}
```

`'article-comments'`를 즉시 가져오기 시작해 워터폴이 평평해진다.

```
1. |> getArticleById()
1. |> getArticleCommentsById()
```

Suspense와 함께 프리페칭하려면 조금 다르게 해야 한다.

- `useSuspenseQueries`로 프리페칭하면 프리페칭이 컴포넌트 렌더링을 막으므로 쓸 수 없음
- `useQuery`로 프리페칭하면 suspense 쿼리가 resolve된 뒤에야 프리페칭이 시작되므로 역시 쓸 수 없음
- 이 경우 `usePrefetchQuery`나 `usePrefetchInfiniteQuery` 훅을 씀

실제로 데이터가 필요한 컴포넌트에서는 `useSuspenseQuery`를 쓴다. 프리페칭하는 "보조" 쿼리가 "주" 데이터의 렌더링을 막지 않도록 나중 컴포넌트를 별도 `<Suspense>` 경계로 감싸는 것도 고려한다.

```tsx
function ArticleLayout({ id }) {
  usePrefetchQuery({
    queryKey: ['article-comments', id],
    queryFn: getArticleCommentsById,
  })

  return (
    <Suspense fallback="Loading article">
      <Article id={id} />
    </Suspense>
  )
}

function Article({ id }) {
  const { data: articleData, isPending } = useSuspenseQuery({
    queryKey: ['article', id],
    queryFn: getArticleById,
  })

  ...
}
```

쿼리 함수 안에서 프리페칭하는 방법도 있다. 글을 가져올 때마다 댓글도 필요할 가능성이 높다면 합리적이다.

```tsx
const queryClient = useQueryClient()
const { data: articleData, isPending } = useQuery({
  queryKey: ['article', id],
  queryFn: (...args) => {
    void queryClient
      .query({
        queryKey: ['article-comments', id],
        queryFn: getArticleCommentsById,
      })
      .catch(noop)

    return getArticleById(...args)
  },
})
```

effect에서 프리페칭해도 되지만, 같은 컴포넌트에서 `useSuspenseQuery`를 쓰면 쿼리가 끝난 뒤에야 effect가 실행된다는 점에 주의한다.

```tsx
const queryClient = useQueryClient()

useEffect(() => {
  void queryClient
    .query({
      queryKey: ['article-comments', id],
      queryFn: getArticleCommentsById,
    })
    .catch(noop)
}, [queryClient, id])
```

컴포넌트 생명주기 중 프리페칭 방법을 정리하면 다음과 같다. 상황에 맞는 것을 고른다.

- suspense 경계 앞에서 `usePrefetchQuery`나 `usePrefetchInfiniteQuery`로 프리페칭
- `useQuery`나 `useSuspenseQueries`를 쓰고 결과 무시
- 쿼리 함수 안에서 프리페칭
- effect에서 프리페칭

#### 의존 쿼리와 코드 분할

다른 페칭 결과에 따라 조건부로 프리페칭하고 싶을 때가 있다. 워터폴 가이드의 지연 로딩 `GraphFeedItem` 예시는 다음 이중 워터폴을 만든다.

```
1. |> getFeed()
2.   |> JS for <GraphFeedItem>
3.     |> getGraphDataById()
```

`getFeed()`가 필요할 때 그래프 데이터도 반환하도록 API를 바꿀 수 없다면 `getFeed → getGraphDataById` 워터폴은 없앨 수 없다. 하지만 조건부 프리페칭으로 최소한 코드와 데이터를 병렬로 불러올 수 있다. 여기서는 쿼리 함수 안에서 처리한다.

```tsx
function Feed() {
  const queryClient = useQueryClient()
  const { data, isPending } = useQuery({
    queryKey: ['feed'],
    queryFn: async (...args) => {
      const feed = await getFeed(...args)

      for (const feedItem of feed) {
        if (feedItem.type === 'GRAPH') {
          void queryClient.query({
            queryKey: ['graph', feedItem.id],
            queryFn: getGraphDataById,
          }).catch(noop)
        }
      }

      return feed
    }
  })

  ...
}
```

```
1. |> getFeed()
2.   |> JS for <GraphFeedItem>
2.   |> getGraphDataById()
```

- `getGraphDataById` 코드가 `GraphFeedItem` 번들이 아니라 부모 번들에 포함되는 트레이드오프가 있음
- `GraphFeedItem`이 나올 가능성이 높으면 부모에 포함할 가치가 있고, 매우 드물다면 아닐 수 있음

### 라우터 통합

컴포넌트 트리 안에서의 데이터 페칭은 워터폴을 만들기 쉽고, 그 해결책들이 앱 전체에 쌓이면 번거로워진다. 그래서 라우터 수준에서 프리페칭을 통합하는 방법이 매력적이다.

- 각 라우트마다 해당 컴포넌트 트리에 필요한 데이터를 미리 명시적으로 선언함
- 서버 렌더링은 전통적으로 렌더링 전에 모든 데이터를 불러와야 했으므로 SSR 앱에서 오랫동안 지배적인 방식이었음
- 라우트 렌더링을 모든 데이터가 준비될 때까지 막을 수도, 프리페칭만 시작하고 결과를 기다리지 않을 수도, 둘을 섞어 중요한 데이터만 기다릴 수도 있음

다음은 TanStack Router 예시다. `/article` 라우트는 글 데이터가 로딩될 때까지 렌더링하지 않고, 댓글은 최대한 빨리 프리페칭하되 렌더링을 막지 않는다.

- 많은 라우트 로더가 에러 경계로 에러 폴백을 띄움
- 지금까지는 `useQuery`가 재시도할 데이터라서 `.catch(noop)`으로 에러를 무시했지만, 라우트가 동작하는 데 꼭 필요한 데이터라면 `noop` 없이 Promise를 `await`하고 `try` 블록이나 라우터의 에러 처리(TanStack Router의 `errorComponent` 등)로 에러를 다뤄야 함

```tsx
const queryClient = new QueryClient()
const routerContext = new RouterContext()
const rootRoute = routerContext.createRootRoute({
  component: () => { ... }
})

const articleRoute = new Route({
  getParentRoute: () => rootRoute,
  path: 'article',
  beforeLoad: () => {
    return {
      articleQueryOptions: { queryKey: ['article'], queryFn: fetchArticle },
      commentsQueryOptions: { queryKey: ['comments'], queryFn: fetchComments },
    }
  },
  loader: async ({
    context: { queryClient },
    routeContext: { articleQueryOptions, commentsQueryOptions },
  }) => {
    // 댓글은 최대한 빨리 가져오되 막거나 에러를 던지지 않음
    void queryClient.query(commentsQueryOptions).catch(noop)

    // 글을 가져올 때까지 라우트를 렌더링하지 않음
    // 중요한 데이터이므로 문제가 생기면 에러 컴포넌트가 바로 뜨게 함
    await queryClient.query({
      ...articleQueryOptions,
      // 글이 이미 로드되어 있다면 추가 프리페칭으로 막지 않고
      // 기본 useQuery 동작으로 데이터를 최신으로 유지
      staleTime: 'static'
    })
  },
  component: ({ useRouteContext }) => {
    const { articleQueryOptions, commentsQueryOptions } = useRouteContext()
    const articleQuery = useQuery(articleQueryOptions)
    const commentsQuery = useQuery(commentsQueryOptions)

    return (
      ...
    )
  },
  errorComponent: () => 'Oh crap!',
})
```

- 다른 라우터와의 통합도 가능함 (예: `contacts-react-router` 예제)

### 쿼리를 수동으로 채우기

쿼리 데이터를 이미 동기적으로 가지고 있다면 프리페칭할 필요가 없다. `setQueryData`로 키에 해당하는 캐시 결과를 직접 추가하거나 갱신한다.

```tsx
queryClient.setQueryData(['todos'], todos)
```

- 페칭 전에 쿼리 캐시에 데이터를 넣는 방법은 TkDodo의 "Seeding the Query Cache" 글을 참고함
- 서버 측 라우터/프레임워크와의 통합도 거의 같으며, 데이터를 서버에서 클라이언트로 넘겨 캐시에 hydrate하는 단계가 추가됨

## 서버 렌더링과 하이드레이션 (Server Rendering & Hydration)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/ssr

React Query를 서버 렌더링과 함께 쓰는 방법을 다룬다. TanStack Start를 쓴다면 요청 단위 QueryClient 설정과 뮤테이션 무효화 예시를 담은 Start 전용 가이드를 따른다. 스트리밍, Server Components, Next.js app router 같은 고급 패턴은 고급 서버 렌더링 절에서 다룬다.

### 서버 렌더링과 React Query

서버 렌더링은 초기 HTML을 서버에서 생성해 페이지가 로드되자마자 사용자가 볼 콘텐츠를 주는 것이다. 페이지 요청 시 즉석에서 할 수도 있고(SSR), 이전 요청이 캐시되었거나 빌드 시점에 미리 할 수도 있다(SSG).

클라이언트 렌더링 앱에서는 화면에 콘텐츠를 보여 주기까지 최소 3번의 서버 왕복이 필요하다.

```
1. |-> Markup (without content)
2.   |-> JS
3.     |-> Query
```

서버 렌더링은 이를 다음과 같이 바꾼다.

```
1. |-> Markup (with content AND initial data)
2.   |-> JS
```

1단계가 끝나면 사용자가 콘텐츠를 볼 수 있고, 2단계가 끝나면 페이지가 상호작용 가능해진다. 마크업에 필요한 초기 데이터가 들어 있으므로 데이터를 재검증하고 싶어지기 전까지 3단계는 클라이언트에서 실행할 필요가 없다.

서버와 클라이언트에서 해야 할 일은 세 단계다.

- 서버: 마크업을 생성/렌더링하기 전에 데이터를 프리페칭(prefetch)함
- 서버: 데이터를 마크업에 넣을 수 있는 직렬화 가능한 형식으로 dehydrate함
- 클라이언트: 그 데이터를 React Query 캐시로 hydrate해 클라이언트에서 다시 페칭하지 않게 함

### Suspense에 대한 참고

이 가이드는 일반 `useQuery` API를 쓴다. 권장하지는 않지만 항상 모든 쿼리를 프리페칭한다면 `useSuspenseQuery`로 바꿔 클라이언트에서 `<Suspense>`로 로딩 상태를 처리할 수 있다.

- `useSuspenseQuery`를 쓰면서 쿼리 프리페칭을 잊으면 결과는 프레임워크마다 다름
- 어떤 경우에는 서버에서 suspend되어 페칭되지만 클라이언트로 hydrate되지 않아 다시 페칭하게 되고, 서버와 클라이언트가 다른 것을 렌더링하려 해 마크업 hydration 불일치가 발생함

### 초기 설정

React Query를 쓰는 첫 단계는 언제나 `queryClient`를 만들고 앱을 `<QueryClientProvider>`로 감싸는 것이다. 서버 렌더링에서는 `queryClient` 인스턴스를 앱 안에서, React state(인스턴스 ref도 가능)로 만드는 것이 중요하다. 그래야 컴포넌트 생명주기당 한 번만 만들면서도 서로 다른 사용자와 요청 사이에 데이터가 공유되지 않는다.

```tsx
// _app.tsx (Next.js pages router)
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'

// 절대 이렇게 하지 말 것
// const queryClient = new QueryClient()
//
// 파일 최상위에서 queryClient를 만들면 모든 요청이 캐시를 공유해
// 모든 데이터가 모든 사용자에게 전달됨
// 성능에도 나쁘고 민감한 데이터가 유출됨

export default function MyApp({ Component, pageProps }) {
  // 대신 이렇게 해서 요청마다 고유한 캐시를 갖게 함
  const [queryClient] = React.useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: {
            // SSR에서는 클라이언트에서 즉시 리페칭하지 않도록
            // 보통 기본 staleTime을 0보다 크게 설정함
            staleTime: 60 * 1000,
          },
        },
      }),
  )

  return (
    <QueryClientProvider client={queryClient}>
      <Component {...pageProps} />
    </QueryClientProvider>
  )
}
```

- Remix에서도 `app/root.tsx`에서 같은 방식으로 `useState`로 만들고 `<Outlet />`을 감쌈

### `initialData`로 빠르게 시작하기

가장 빠른 방법은 프리페칭에 React Query를 아예 관여시키지 않고 `dehydrate`/`hydrate` API도 쓰지 않는 것이다. 원시 데이터를 `useQuery`의 `initialData` 옵션으로 넘긴다.

```tsx
// Next.js pages router
export async function getServerSideProps() {
  const posts = await getPosts()
  return { props: { posts } }
}

function Posts(props) {
  const { data } = useQuery({
    queryKey: ['posts'],
    queryFn: getPosts,
    initialData: props.posts,
  })

  // ...
}
```

```tsx
// Remix
export async function loader() {
  const posts = await getPosts()
  return json({ posts })
}

function Posts() {
  const { posts } = useLoaderData<typeof loader>()

  const { data } = useQuery({
    queryKey: ['posts'],
    queryFn: getPosts,
    initialData: posts,
  })

  // ...
}
```

- `getStaticProps`, `getInitialProps` 등 다른 프레임워크의 동등한 함수에도 같은 패턴을 적용할 수 있음

설정이 최소한이라 빠른 해결책이 될 수 있지만 전체 방식에 비해 트레이드오프가 있다.

- 트리 깊은 곳의 컴포넌트에서 `useQuery`를 호출한다면 `initialData`를 그곳까지 내려보내야 함
- 같은 쿼리를 여러 곳에서 호출할 때 한 곳에만 `initialData`를 주면 앱이 바뀔 때 깨지기 쉬움. 그 컴포넌트를 옮기거나 지우면 더 깊은 `useQuery`에 데이터가 없을 수 있음. 모든 곳에 넘기는 것도 번거로움
- 서버에서 언제 쿼리를 가져왔는지 알 수 없어 `dataUpdatedAt`과 리페칭 판단이 페이지 로드 시점을 기준으로 함
- 캐시에 이미 데이터가 있으면 새 데이터가 더 최신이라도 `initialData`가 덮어쓰지 않음
  - 예를 들어 페이지를 여러 번 오가면 `getServerSideProps`가 매번 새 데이터를 가져오지만 클라이언트 캐시는 갱신되지 않음

전체 hydration 방식은 설정이 간단하고 이런 단점이 없으므로 이후 내용은 이 방식에 집중한다.

### Hydration API 사용

약간의 설정만 더하면 `queryClient`로 사전 로딩 단계에서 쿼리를 프리페칭하고, 직렬화된 `queryClient`를 앱의 렌더링 부분에 넘겨 재사용할 수 있다.

- 프레임워크 로더 함수에서 `const queryClient = new QueryClient(options)`를 만듦
- 로더 함수에서 프리페칭할 쿼리마다 `await queryClient.query(...)`를 호출함
  - 가능하면 `await Promise.all(...)`로 병렬 페칭함
  - 프리페칭하지 않은 쿼리가 있어도 괜찮음. 서버 렌더링되지 않고 앱이 상호작용 가능해진 뒤 클라이언트에서 페칭됨. 사용자 상호작용 후에만 보이거나 페이지 아래쪽에 있는 콘텐츠에 좋음
- 로더에서 `dehydrate(queryClient)`를 반환함 (반환 문법은 프레임워크마다 다름)
- 트리를 `<HydrationBoundary state={dehydratedState}>`로 감쌈. `dehydratedState`는 프레임워크 로더에서 옴
  - 라우트마다 하거나, 보일러플레이트를 줄이려고 앱 최상위에서 할 수 있음

실제로는 `queryClient`가 세 개 관여한다.

- 프레임워크 로더는 렌더링 전 "사전 로딩" 단계이며, 프리페칭을 하는 자체 `queryClient`가 있음
- 이 단계의 dehydrate 결과는 서버 렌더링 과정과 클라이언트 렌더링 과정 모두에 전달되며, 각자 자체 `queryClient`를 가짐
- 그래서 둘 다 같은 데이터로 시작해 같은 마크업을 반환함
- Server Components도 React 컴포넌트 트리 일부를 사전 렌더링할 수 있는 또 다른 "사전 로딩" 단계임

#### Next.js pages router 전체 예제

초기 설정은 위 `_app.tsx`와 같다. 각 라우트는 다음과 같다.

```tsx
// pages/posts.tsx
import {
  dehydrate,
  HydrationBoundary,
  noop,
  QueryClient,
  useQuery,
} from '@tanstack/react-query'

// getServerSideProps여도 됨
export async function getStaticProps() {
  const queryClient = new QueryClient()

  await queryClient
    .query({
      queryKey: ['posts'],
      queryFn: getPosts,
    })
    .catch(noop)

  return {
    props: {
      dehydratedState: dehydrate(queryClient),
    },
  }
}

function Posts() {
  // 이 useQuery는 <PostsRoute>의 더 깊은 자식에 있어도 되며,
  // 어느 쪽이든 데이터를 즉시 쓸 수 있음
  const { data } = useQuery({ queryKey: ['posts'], queryFn: getPosts })

  // 이 쿼리는 서버에서 프리페칭하지 않았으므로 클라이언트에서
  // 페칭을 시작함. 두 패턴을 섞어 써도 괜찮음
  const { data: commentsData } = useQuery({
    queryKey: ['posts-comments'],
    queryFn: getComments,
  })

  // ...
}

export default function PostsRoute({ dehydratedState }) {
  return (
    <HydrationBoundary state={dehydratedState}>
      <Posts />
    </HydrationBoundary>
  )
}
```

#### Remix 전체 예제

중첩 라우트에서도 똑같이 할 수 있다.

```tsx
// app/routes/posts.tsx
import { json } from '@remix-run/node'
import {
  dehydrate,
  HydrationBoundary,
  noop,
  QueryClient,
  useQuery,
} from '@tanstack/react-query'

export async function loader() {
  const queryClient = new QueryClient()

  await queryClient
    .query({
      queryKey: ['posts'],
      queryFn: getPosts,
    })
    .catch(noop)

  return json({ dehydratedState: dehydrate(queryClient) })
}

function Posts() {
  const { data } = useQuery({ queryKey: ['posts'], queryFn: getPosts })
  // ...
}

export default function PostsRoute() {
  const { dehydratedState } = useLoaderData<typeof loader>()
  return (
    <HydrationBoundary state={dehydratedState}>
      <Posts />
    </HydrationBoundary>
  )
}
```

### 선택: 보일러플레이트 제거

라우트마다 `HydrationBoundary`로 감싸는 것이 번거롭다면 Next.js에서는 `_app.tsx`에서 한 번에 처리할 수 있다.

```tsx
// _app.tsx
import {
  HydrationBoundary,
  QueryClient,
  QueryClientProvider,
} from '@tanstack/react-query'

export default function MyApp({ Component, pageProps }) {
  const [queryClient] = React.useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: {
            staleTime: 60 * 1000,
          },
        },
      }),
  )

  return (
    <QueryClientProvider client={queryClient}>
      <HydrationBoundary state={pageProps.dehydratedState}>
        <Component {...pageProps} />
      </HydrationBoundary>
    </QueryClientProvider>
  )
}

// pages/posts.tsx
// HydrationBoundary를 가진 PostsRoute를 지우고 Posts를 바로 export
export default function Posts() { ... }
```

- Remix에서는 조금 더 복잡하므로 `use-dehydrated-state` 패키지를 권장함

### 의존 쿼리 프리페칭

의존 쿼리 절의 `user` → `projects` 예시를 서버 렌더링하려면 로더에서 다음과 같이 프리페칭한다.

```tsx
// Remix라면 loader로 이름을 바꿈
export async function getServerSideProps() {
  const queryClient = new QueryClient()

  const user = await queryClient.query({
    queryKey: ['user', email],
    queryFn: getUserByEmail,
  })

  if (user?.id) {
    await queryClient.query({
      queryKey: ['projects', user.id],
      queryFn: getProjectsByUser,
    })
  }

  // Remix:
  // return json({ dehydratedState: dehydrate(queryClient) })
  return { props: { dehydratedState: dehydrate(queryClient) } }
}
```

- 로더 함수는 그냥 JavaScript이므로 언어의 모든 기능으로 로직을 구성할 수 있음
- 서버 렌더링하고 싶은 쿼리는 모두 프리페칭해야 함

### 에러 처리

React Query의 기본 전략은 우아한 성능 저하(graceful degradation)다.

- `dehydrate(...)`는 성공한 쿼리만 포함하고 실패한 쿼리는 포함하지 않음
- `void queryClient.query(...)`의 Promise를 의도적으로 무시하고 `.catch(noop)`으로 에러를 삼키면 주변 로더 코드는 쿼리 에러를 보지 않음
- 그 결과 실패한 쿼리는 클라이언트에서 재시도되고, 서버 렌더링 결과에는 전체 콘텐츠 대신 로딩 상태가 들어감

중요한 콘텐츠가 없으면 상황에 따라 404나 500으로 응답하고 싶을 수 있다. 이때는 noop catch 없이 `await queryClient.query(...)`를 써서 실패 시 에러가 throw되게 한다.

```tsx
let result

try {
  result = await queryClient.query(...)
} catch (error) {
  // 에러 처리. 프레임워크 문서 참고
}

// 유효하지 않은 `result`도 여기서 확인하고 처리할 수 있음
```

재시도를 피하려고 실패한 쿼리도 dehydrate 상태에 넣고 싶다면 `shouldDehydrateQuery` 옵션으로 기본 함수를 덮어쓴다.

```tsx
dehydrate(queryClient, {
  shouldDehydrateQuery: (query) => {
    // 실패한 쿼리를 포함해 모든 쿼리를 넣음
    // `query`를 검사해 직접 로직을 구현할 수도 있음
    return true
  },
})
```

### 직렬화

Next.js의 `return { props: { dehydratedState: dehydrate(queryClient) } }`나 Remix의 `return json({ dehydratedState: dehydrate(queryClient) })`처럼 반환하면 프레임워크가 `dehydratedState`를 직렬화해 마크업에 넣고 클라이언트로 전송한다.

- 이런 프레임워크는 기본적으로 안전하게 직렬화/파싱할 수 있는 값만 지원하므로 `undefined`, `Error`, `Date`, `Map`, `Set`, `BigInt`, `Infinity`, `NaN`, `-0`, 정규식 등은 지원하지 않음
- 따라서 쿼리에서도 이런 값을 반환할 수 없음. 필요하면 superjson 같은 패키지를 씀
- 커스텀 SSR 설정이라면 직접 처리해야 함. `JSON.stringify(dehydratedState)`는 `<script>alert('Oh no..')</script>` 같은 것을 이스케이프하지 않아 XSS 취약점으로 이어지기 쉬움
- superjson도 값을 이스케이프하지 않으므로 별도 이스케이프 단계 없이 커스텀 SSR에 단독으로 쓰면 안전하지 않음
- 기본으로 XSS 주입에 안전한 Serialize JavaScript나 devalue 같은 라이브러리를 권장함

### 요청 워터폴에 대한 참고

워터폴 가이드의 코드 분할 예시(`<Feed>` 안의 `<GraphFeedItem>`)는 클라이언트 렌더링에서 다음 워터폴을 만든다.

```
1. |> Markup (without content)
2.   |> JS for <Feed>
3.     |> getFeed()
4.       |> JS for <GraphFeedItem>
5.         |> getGraphDataById()
```

서버 렌더링은 이를 다음과 같이 바꾼다.

```
1. |> Markup (with content AND initial data)
2.   |> JS for <Feed>
2.   |> JS for <GraphFeedItem>
```

- 쿼리는 더 이상 클라이언트에서 페칭되지 않고 데이터가 마크업에 포함됨
- `<GraphFeedItem>`이 서버에서 렌더링되었으므로 클라이언트에서도 이 JS가 필요함을 알고 마크업에 해당 청크의 script 태그를 넣을 수 있어 JS를 병렬로 불러옴
- 서버에서는 여전히 `getFeed()` → `getGraphDataById()` 워터폴이 있음. 피드를 가져오기 전에는 그래프 데이터가 필요한지 알 수 없는 의존 쿼리이기 때문임. 하지만 서버는 지연 시간이 낮고 안정적이라 대개 큰 문제가 아님

다만 주소창에 `/feed`를 직접 입력하면 서버 렌더링의 이점을 모두 얻지만, `/posts`에서 링크를 클릭해 `/feed`로 이동하면 다시 다음과 같아진다.

```
1. |> JS for <Feed>
2.   |> getFeed()
3.     |> JS for <GraphFeedItem>
4.       |> getGraphDataById()
```

SPA에서 서버 렌더링은 첫 페이지 로드에만 동작하고 이후 내비게이션에는 동작하지 않기 때문이다. 현대 프레임워크는 초기 코드와 데이터를 병렬로 가져와 이를 해결하려 하므로, 이 가이드의 프리페칭 패턴을 Next.js나 Remix에 적용하면 다음과 같다.

```
1. |> JS for <Feed>
1. |> getFeed() + getGraphDataById()
2.   |> JS for <GraphFeedItem>
```

Server Components를 쓰면 이를 단일 왕복으로 더 평평하게 만들 수 있다.

### 팁과 주의 사항

#### staleness는 서버에서 쿼리를 가져온 시점부터 측정함

- 쿼리가 stale인지는 `dataUpdatedAt` 기준으로 판단함. 서버 시간이 정확해야 하지만 UTC를 쓰므로 시간대는 영향이 없음
- `staleTime` 기본값이 `0`이라 기본적으로 페이지 로드 시 백그라운드 리페칭이 일어남. 마크업을 캐시하지 않는다면 이중 페칭을 피하기 위해 더 높은 `staleTime`을 쓰는 것이 좋음
- 이 리페칭은 CDN에서 마크업을 캐시할 때 오히려 잘 맞음. 페이지 캐시 시간은 길게 두어 서버 재렌더링을 피하고, 쿼리 `staleTime`은 짧게 두어 사용자가 방문하면 백그라운드에서 데이터를 리페칭하게 함 (예: 페이지는 일주일 캐시, 데이터는 하루보다 오래되면 페이지 로드 시 리페칭)

#### 서버의 높은 메모리 사용

- 서버에서 `gcTime` 기본값은 `Infinity`임. 이 경우 가비지 컬렉션 타이머를 예약하지 않으며, 요청이 끝나면 캐시가 `QueryClient`와 함께 메모리에서 해제됨
- 유한한 `gcTime`은 쿼리마다 타이머를 예약하고, 타이머가 실행될 때까지 쿼리를 메모리에 유지함
- Node.js에서 타이머는 자신이 생성된 `AsyncLocalStorage` 컨텍스트도 살려 두는데, Next.js 같은 프레임워크는 요청 전체를 이 컨텍스트에 저장함. 따라서 유한한 `gcTime`이면 응답을 보낸 뒤에도 타이머가 실행될 때까지 요청이 메모리에 남음
- `defaultOptions`의 `gcTime`은 서버에도 적용되므로 클라이언트용 값이 서버의 `Infinity`를 대체하기 쉬움

```tsx
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      // 서버에도 적용됨
      gcTime: 1000 * 60,
    },
  },
})
```

브라우저에서만 커스텀 `gcTime`을 쓰려면 서버에서는 `Infinity`를 유지한다.

```tsx
import { environmentManager, QueryClient } from '@tanstack/react-query'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      gcTime: environmentManager.isServer() ? Infinity : 1000 * 60,
    },
  },
})
```

- `gcTime`을 `0`으로 설정하면 hydration 에러가 날 수 있으므로 피함. `HydrationBoundary`가 렌더링에 필요한 데이터를 캐시에 넣는데, 렌더링이 끝나기 전에 가비지 컬렉터가 지우면 문제가 생김
- 짧은 유한 값도 같은 위험이 있음. 느린 쿼리를 프리페칭하는 동안 먼저 끝난 쿼리의 `gcTime`이 지나, `dehydrate`가 실행되기 전에 그 쿼리가 제거될 수 있음. 가능하면 서버에서는 `Infinity`를 유지함
- 서버에서 유한한 `gcTime`을 설정했다면 dehydrate나 렌더링을 마친 뒤처럼 클라이언트가 더 필요 없을 때 `queryClient.clear()`를 호출함. 캐시의 모든 쿼리를 제거하고 대기 중인 페칭과 가비지 컬렉션 타이머를 취소함

#### Next.js rewrites 주의 사항

Next.js의 rewrites 기능을 Automatic Static Optimization이나 `getStaticProps`와 함께 쓰면 React Query가 두 번째 hydration을 일으킨다. Next.js가 클라이언트에서 rewrites를 파싱하고 hydration 후 파라미터를 수집해 `router.query`에 제공해야 하기 때문이다. 그 결과 모든 hydration 데이터의 참조 동등성이 깨져, 데이터를 컴포넌트 props나 `useEffect`/`useMemo` 의존성 배열에 쓰는 곳마다 영향을 준다.

## 고급 서버 렌더링 (Advanced Server Rendering)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/advanced-ssr

스트리밍, Server Components, Next.js app router와 함께 React Query를 쓰는 방법을 다룬다. SSR 가이드의 `initialData` 방식도 Server Components에서 동작하지만 여기서는 hydration API에 집중한다.

### Server Components와 Next.js app router

Server Components는 초기 페이지 뷰뿐 아니라 페이지 전환에서도 서버에서만 실행이 보장되는 컴포넌트다. 항상 서버에서 실행된다는 점에서 Next.js의 `getServerSideProps`/`getStaticProps`나 Remix의 `loader`와 비슷하지만, 이들은 데이터만 반환할 수 있는 반면 Server Components는 훨씬 많은 일을 할 수 있다. 그중 React Query와 관련된 것은 데이터 부분이다.

SSR 가이드의 "프레임워크 로더에서 프리페칭한 데이터를 앱에 넘기는 방법"을 적용하려면 Server Components를 "또 하나의 프레임워크 로더"로 생각하면 된다.

#### 용어에 대한 참고

지금까지 말한 서버/클라이언트는 Server Components/Client Components와 1:1로 대응하지 않는다.

- Server Components는 서버에서만 실행이 보장됨
- Client Components는 초기 서버 렌더링 단계에서도 렌더링되므로 양쪽에서 실행될 수 있음
- Server Components도 렌더링을 하지만 항상 서버에서 일어나는 "로더 단계"에 속하고, Client Components는 "애플리케이션 단계"에 속한다고 보면 됨. 애플리케이션 단계는 SSR 중 서버와 브라우저 모두에서 실행될 수 있으며 프레임워크마다 다를 수 있음

### 초기 설정

`QueryClientProvider`는 내부적으로 `useContext`를 쓰므로 파일 상단에 `'use client'`를 둔다.

```tsx
// Next.js에서는 app/providers.tsx
'use client'

import {
  environmentManager,
  QueryClient,
  QueryClientProvider,
} from '@tanstack/react-query'

function makeQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        // SSR에서는 클라이언트에서 즉시 리페칭하지 않도록
        // 보통 기본 staleTime을 0보다 크게 설정함
        staleTime: 60 * 1000,
      },
    },
  })
}

let browserQueryClient: QueryClient | undefined = undefined

function getQueryClient() {
  if (environmentManager.isServer()) {
    // 서버: 항상 새 query client 생성
    return makeQueryClient()
  } else {
    // 브라우저: 아직 없을 때만 새로 생성
    // 초기 렌더링 중 React가 suspend해도 클라이언트를 다시 만들지 않도록 하는 것이 매우 중요함
    // query client 생성 위치 아래에 suspense 경계가 있다면 필요 없을 수도 있음
    if (!browserQueryClient) browserQueryClient = makeQueryClient()
    return browserQueryClient
  }
}

export default function Providers({ children }: { children: React.ReactNode }) {
  // 주의: 이 컴포넌트와 suspend할 수 있는 코드 사이에 suspense 경계가 없다면
  // query client 초기화에 useState를 쓰지 말 것
  // 초기 렌더링에서 suspend되고 경계가 없으면 React가 클라이언트를 버림
  const queryClient = getQueryClient()

  return (
    <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
  )
}
```

```tsx
// Next.js에서는 app/layout.tsx
import Providers from './providers'

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="en">
      <head />
      <body>
        <Providers>{children}</Providers>
      </body>
    </html>
  )
}
```

### 프리페칭과 dehydrate/hydrate

pages router에서 `getStaticProps`로 하던 일을 app router로 옮기면, 먼저 Server Component에서 프리페칭을 한다.

```tsx
// app/posts/page.tsx
import {
  dehydrate,
  HydrationBoundary,
  noop,
  QueryClient,
} from '@tanstack/react-query'
import Posts from './posts'

export default async function PostsPage() {
  const queryClient = new QueryClient()

  await queryClient
    .query({
      queryKey: ['posts'],
      queryFn: getPosts,
    })
    .catch(noop)

  return (
    // 이제 직렬화가 props 전달만큼 쉬움
    // HydrationBoundary는 Client Component이므로 hydration은 그곳에서 일어남
    <HydrationBoundary state={dehydrate(queryClient)}>
      <Posts />
    </HydrationBoundary>
  )
}
```

Client Component는 다음과 같다.

```tsx
// app/posts/posts.tsx
'use client'

export default function Posts() {
  // 이 useQuery는 <Posts>의 더 깊은 자식에 있어도 되며,
  // 어느 쪽이든 데이터를 즉시 쓸 수 있음
  const { data } = useQuery({
    queryKey: ['posts'],
    queryFn: () => getPosts(),
  })

  // 서버에서 프리페칭하지 않은 쿼리는 클라이언트에서 페칭을 시작함
  const { data: commentsData } = useQuery({
    queryKey: ['posts-comments'],
    queryFn: getComments,
  })

  // ...
}
```

- 여기서 `useSuspenseQuery` 대신 `useQuery`를 쓰는 이유: 데이터가 이미 프리페칭되어 컴포넌트에서 suspend할 필요가 없음. 프리페칭을 잊거나 지우면 `useQuery`는 클라이언트에서 페칭할 뿐이지만 `useSuspenseQuery`는 더 나쁜 부작용을 낳음
- Next.js에 특화된 부분은 파일 이름뿐이고, Server Components를 지원하는 다른 프레임워크에서도 같은 모습임
- SSR 가이드처럼 라우트마다 `<HydrationBoundary>`를 두는 보일러플레이트를 없애는 것은 Server Components에서는 불가능함
- TypeScript 5.1.3 미만, `@types/react` 18.2.8 미만에서 async Server Components 사용 시 타입 에러가 나면 둘 다 최신으로 올림. 임시로 `{/* @ts-expect-error Server Component */}`를 쓸 수도 있음

Next.js Server Actions로 `queryFn`에서 데이터를 가져오는 것은 권장하지 않는다.

- 클라이언트에서 호출한 Server Actions는 병렬이 아니라 직렬로 실행되어 React Query의 페칭/리페칭 방식과 충돌함
- 쿼리가 pending 상태에 갇히거나 액션이 아예 실행되지 않을 수 있음
- Server Action 참조를 `queryFn`에 그대로 넘기면 `Only plain objects, and a few built-ins, can be passed to Server Actions...` 에러가 날 수 있음. 참조로 넘기지 말고 액션을 호출해야 함
- 클라이언트 데이터 페칭에는 API 라우트에 `fetch`하거나 tRPC 같은 RPC 계층을 씀
- Server Actions는 뮤테이션(`useMutation`)에는 여전히 잘 맞음

### Server Components 중첩

Server Components는 React 트리의 여러 수준에 중첩될 수 있어서 앱 최상위가 아니라 실제로 쓰이는 곳 가까이에서 프리페칭할 수 있다(Remix loader와 비슷함).

```tsx
// app/posts/page.tsx
import {
  dehydrate,
  HydrationBoundary,
  noop,
  QueryClient,
} from '@tanstack/react-query'
import CommentsServerComponent from './comments-server'
import Posts from './posts'

export default async function PostsPage() {
  const queryClient = new QueryClient()

  await queryClient
    .query({
      queryKey: ['posts'],
      queryFn: getPosts,
    })
    .catch(noop)

  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      <Posts />
      <CommentsServerComponent />
    </HydrationBoundary>
  )
}

// app/posts/comments-server.tsx
import {
  dehydrate,
  HydrationBoundary,
  noop,
  QueryClient,
} from '@tanstack/react-query'
import Comments from './comments'

export default async function CommentsServerComponent() {
  const queryClient = new QueryClient()

  await queryClient
    .query({
      queryKey: ['posts-comments'],
      queryFn: getComments,
    })
    .catch(noop)

  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      <Comments />
    </HydrationBoundary>
  )
}
```

- `<HydrationBoundary>`를 여러 곳에 쓰고 프리페칭용 `queryClient`를 여러 개 만들어 dehydrate해도 괜찮음
- `CommentsServerComponent`를 렌더링하기 전에 `getPosts`를 기다리므로 서버 측 워터폴(`getPosts()` → `getComments()`)이 생김. 서버의 데이터 지연 시간이 낮다면 큰 문제가 아닐 수 있음
- Next.js에서는 `page.tsx`뿐 아니라 `layout.tsx`와 parallel routes에서도 프리페칭할 수 있고, 모두 라우팅의 일부이므로 Next.js가 병렬로 가져옴. 위 `CommentsServerComponent`를 parallel route로 표현하면 워터폴이 자동으로 평평해짐

### 대안: 프리페칭에 `queryClient` 하나만 쓰기

위 예에서는 데이터를 가져오는 Server Component마다 새 `queryClient`를 만들었고, 이것이 권장 방식이다. 원하면 모든 Server Components에서 재사용하는 클라이언트 하나를 만들 수도 있다.

```tsx
// app/getQueryClient.tsx
import { QueryClient } from '@tanstack/react-query'
import { cache } from 'react'

// cache()는 요청 단위로 스코프되므로 요청 사이에 데이터가 새지 않음
const getQueryClient = cache(() => new QueryClient())
export default getQueryClient
```

- 장점: 유틸리티 함수를 포함해 Server Component에서 호출되는 어디서든 `getQueryClient()`로 클라이언트를 얻을 수 있음
- 단점: `dehydrate(getQueryClient())`를 호출할 때마다 이미 직렬화했거나 현재 Server Component와 무관한 쿼리까지 `queryClient` 전체를 직렬화하는 불필요한 오버헤드가 생김
- Next.js는 `fetch()` 요청을 이미 중복 제거하지만, `queryFn`에서 다른 것을 쓰거나 자동 중복 제거가 없는 프레임워크라면 중복 직렬화를 감수하고 단일 `queryClient`를 쓰는 것이 합리적일 수 있음

### 데이터 소유권과 재검증

Server Components에서는 데이터 소유권과 재검증을 고려해야 한다.

```tsx
// app/posts/page.tsx
export default async function PostsPage() {
  const queryClient = new QueryClient()

  // query의 결과를 받아 옴
  const posts = await queryClient.query({
    queryKey: ['posts'],
    queryFn: getPosts,
  })

  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      {/* 새로 추가한 부분 */}
      <div>Nr of posts: {posts.length}</div>
      <Posts />
    </HydrationBoundary>
  )
}
```

`getPosts` 쿼리 데이터를 Server Component와 Client Component 양쪽에서 렌더링하고 있다. 초기 렌더링은 괜찮지만, `staleTime`이 지나 클라이언트에서 쿼리가 재검증되면 문제가 된다.

- React Query는 Server Component를 재검증하는 방법을 모름
- 클라이언트에서 리페칭해 게시글 목록이 다시 렌더링되면 `Nr of posts: {posts.length}`는 동기화가 어긋남
- `staleTime: Infinity`로 재검증을 막으면 괜찮지만, 그럴 거라면 React Query를 쓰는 의미가 적음

React Query와 Server Components를 함께 쓰는 것이 가장 합리적인 경우는 다음과 같다.

- React Query를 쓰는 앱을 데이터 페칭을 전부 다시 쓰지 않고 Server Components로 옮기고 싶을 때
- 익숙한 프로그래밍 패러다임을 유지하면서 가장 의미 있는 곳에만 Server Components의 이점을 더하고 싶을 때
- 선택한 프레임워크가 다루지 않는 사용 사례를 React Query가 다룰 때

새 Server Components 앱을 막 시작한다면 프레임워크가 제공하는 데이터 페칭 도구로 시작하고, 정말 필요해질 때까지 React Query를 들이지 않을 것을 권한다. 끝까지 필요 없을 수도 있으며 그래도 괜찮다.

- 쓴다면 `queryClient.query`의 결과를 서버에서 렌더링하거나 다른 컴포넌트(Client Component 포함)에 넘기지 않는 것이 좋은 경험칙임
- React Query 관점에서 Server Components는 데이터를 프리페칭하는 곳일 뿐임
- Server Components가 일부 데이터를, Client Components가 다른 데이터를 소유하는 것은 괜찮지만 둘이 어긋나지 않게 해야 함

### Server Components와 스트리밍

Next.js app router는 표시할 준비가 된 부분을 최대한 빨리 브라우저로 스트리밍해, 아직 대기 중인 콘텐츠를 기다리지 않고 완성된 콘텐츠를 즉시 보여 준다. `<Suspense>` 경계를 따라 동작하며, `loading.tsx` 파일을 만들면 내부적으로 `<Suspense>` 경계가 생긴다.

- 위 프리페칭 패턴은 이 스트리밍과 완벽히 호환됨. 각 Suspense 경계의 데이터가 resolve되면 Next.js가 완성된 콘텐츠를 렌더링해 스트리밍함
- 실제 suspend는 프리페칭을 `await`할 때 일어나므로 `useQuery`를 써도 동작함

v5.40.0부터는 모든 프리페칭을 `await`하지 않아도 된다. `pending` 쿼리도 dehydrate되어 클라이언트로 보낼 수 있기 때문이다. 프리페칭을 최대한 일찍 시작하되 Suspense 경계 전체를 막지 않고, 쿼리가 끝나면 데이터를 클라이언트로 스트리밍한다. 사용자 상호작용 후에만 보이는 콘텐츠를 프리페칭하거나, 무한 쿼리의 첫 페이지는 `await`해 렌더링하고 2페이지는 렌더링을 막지 않고 프리페칭하는 경우에 유용하다.

이를 위해 `queryClient`가 pending 쿼리도 dehydrate하도록 전역으로, 또는 `dehydrate`에 직접 옵션을 넘겨 설정한다. Server Component와 클라이언트 provider 양쪽에서 쓰도록 `getQueryClient()`를 별도 파일로 옮긴다.

```tsx
// app/get-query-client.ts
import {
  environmentManager,
  QueryClient,
  defaultShouldDehydrateQuery,
} from '@tanstack/react-query'

function makeQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 60 * 1000,
      },
      dehydrate: {
        // pending 쿼리도 dehydrate에 포함
        shouldDehydrateQuery: (query) =>
          defaultShouldDehydrateQuery(query) ||
          query.state.status === 'pending',
        shouldRedactErrors: (error) => {
          // Next.js는 서버 에러로 동적 페이지를 감지하므로
          // 이를 가로채 가리면 안 됨
          // Next.js가 더 나은 digest로 에러를 자동으로 가려 줌
          return false
        },
      },
    },
  })
}

let browserQueryClient: QueryClient | undefined = undefined

export function getQueryClient() {
  if (environmentManager.isServer()) {
    return makeQueryClient()
  } else {
    if (!browserQueryClient) browserQueryClient = makeQueryClient()
    return browserQueryClient
  }
}
```

- React가 Client Components로 Promise를 넘길 때 직렬화해 전송할 수 있으므로 Next.js와 Server Components에서 동작함

이제 `HydrationBoundary`만 두면 되고 프리페칭을 `await`할 필요가 없다.

```tsx
// app/posts/page.tsx
import { dehydrate, HydrationBoundary, noop } from '@tanstack/react-query'
import { getQueryClient } from './get-query-client'
import Posts from './posts'

// 아무것도 await하지 않으므로 async일 필요가 없음
export default function PostsPage() {
  const queryClient = getQueryClient()

  // await 없음
  void queryClient
    .query({
      queryKey: ['posts'],
      queryFn: getPosts,
    })
    .catch(noop)

  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      <Posts />
    </HydrationBoundary>
  )
}
```

클라이언트에서는 Promise가 QueryCache에 들어가므로, `Posts`에서 `useSuspenseQuery`로 서버에서 만든 Promise를 "사용"할 수 있다.

```tsx
// app/posts/posts.tsx
'use client'

export default function Posts() {
  const { data } = useSuspenseQuery({ queryKey: ['posts'], queryFn: getPosts })

  // ...
}
```

- `useSuspenseQuery` 대신 `useQuery`를 써도 Promise는 올바르게 인식됨. 하지만 Next.js가 suspend하지 않고 컴포넌트가 `pending` 상태로 렌더링되어 콘텐츠의 서버 렌더링을 포기하게 됨

JSON이 아닌 데이터 타입을 쓰고 서버에서 쿼리 결과를 직렬화한다면, `dehydrate.serializeData`와 `hydrate.deserializeData` 옵션으로 경계 양쪽에서 직렬화/역직렬화해 서버와 클라이언트 캐시의 데이터 형식을 맞춘다.

```tsx
// app/get-query-client.ts
import { QueryClient, defaultShouldDehydrateQuery } from '@tanstack/react-query'
import { deserialize, serialize } from './transformer'

function makeQueryClient() {
  return new QueryClient({
    defaultOptions: {
      // ...
      hydrate: {
        deserializeData: deserialize,
      },
      dehydrate: {
        serializeData: serialize,
      },
    },
  })
}
```

```tsx
// app/posts/page.tsx
export default function PostsPage() {
  const queryClient = getQueryClient()

  void queryClient
    .query({
      queryKey: ['posts'],
      queryFn: () => getPosts().then(serialize), // 서버에서 데이터 직렬화
    })
    .catch(noop)

  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      <Posts />
    </HydrationBoundary>
  )
}
```

- 트랜스포머가 지원한다면 `getPosts`가 `Temporal` 날짜시간 객체 등을 반환해도 클라이언트에서 직렬화/역직렬화됨

#### 스트리밍과 persist 어댑터

pending 쿼리가 dehydrate되어 클라이언트로 스트리밍될 수 있으므로, persist 어댑터를 함께 쓴다면 Promise를 저장소에 저장하지 않도록 성공한 쿼리만 영속화하게 설정한다.

```tsx
<PersistQueryClientProvider
  client={queryClient}
  persistOptions={{
    persister,
    // Promise를 저장소에 저장하지 않도록 성공한 쿼리만 영속화
    dehydrateOptions: { shouldDehydrateQuery: defaultShouldDehydrateQuery },
  }}
>
  {children}
</PersistQueryClientProvider>
```

### Next.js에서 프리페칭 없는 실험적 스트리밍

초기 페이지 로드와 이후 내비게이션 모두에서 워터폴을 평평하게 하는 위 프리페칭 방식을 권장하지만, 프리페칭 없이 스트리밍 SSR을 동작시키는 실험적 패키지 `@tanstack/react-query-next-experimental`도 있다.

- Client Component에서 `useSuspenseQuery`만 호출해도 서버에서 데이터를 가져오고, Suspense 경계가 resolve되는 대로 결과를 서버에서 클라이언트로 스트리밍함
- `<Suspense>` 경계 없이 `useSuspenseQuery`를 호출하면 페칭이 resolve될 때까지 HTML 응답이 시작되지 않음. 상황에 따라 원하는 동작일 수 있지만 TTFB가 나빠짐

앱을 `ReactQueryStreamedHydration`으로 감싼다. `getQueryClient()`는 앞의 초기 설정과 같다.

```tsx
// app/providers.tsx
'use client'

import { QueryClientProvider } from '@tanstack/react-query'
import { ReactQueryStreamedHydration } from '@tanstack/react-query-next-experimental'
import * as React from 'react'

export function Providers(props: { children: React.ReactNode }) {
  const queryClient = getQueryClient()

  return (
    <QueryClientProvider client={queryClient}>
      <ReactQueryStreamedHydration>
        {props.children}
      </ReactQueryStreamedHydration>
    </QueryClientProvider>
  )
}
```

- 장점: SSR을 위해 쿼리를 수동으로 프리페칭할 필요가 없고 결과도 스트리밍됨. 개발 경험이 좋고 코드 복잡도가 낮음
- 단점: 초기 페이지 로드의 워터폴만 평평하게 하고, 페이지 내비게이션에서는 원래 예시와 같은 깊은 워터폴이 생김

```
1. |> JS for <Feed>
2.   |> getFeed()
3.     |> JS for <GraphFeedItem>
4.       |> getGraphDataById()
```

- 데이터와 코드 페칭을 병렬화할 수 있는 `getServerSideProps`/`getStaticProps`보다도 나쁨
- 성능보다 개발 경험과 출시 속도를 중시하거나, 깊이 중첩된 쿼리가 없거나, `useSuspenseQueries` 등으로 병렬 페칭을 잘 관리하고 있다면 좋은 트레이드오프가 될 수 있음
- 두 방식을 결합하는 것도 가능할 수 있지만 아직 검증되지 않음

Server Components와 스트리밍은 아직 비교적 새로운 개념이라 React Query가 어떻게 맞물릴지, API를 어떻게 개선할지 계속 탐색 중이다. Server Components를 쓰면서도 React Query가 이득인지는 TkDodo의 "You Might Not Need React Query" 글을 참고한다.

## 캐싱 예시 (Caching Examples)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/caching

이 예시는 중요한 기본값 절을 먼저 읽었다는 전제로, 다음의 생명주기를 보여 준다.

- 캐시 데이터가 있거나 없는 쿼리 인스턴스
- 백그라운드 리페칭
- 비활성 쿼리
- 가비지 컬렉션

기본 `gcTime` 5분, 기본 `staleTime` `0`을 쓴다고 가정한다.

1. `useQuery({ queryKey: ['todos'], queryFn: fetchTodos })`의 새 인스턴스가 마운트됨
   - `['todos']` 키로 만든 다른 쿼리가 없으므로 하드 로딩 상태를 보여 주고 네트워크 요청을 보냄
   - 요청이 끝나면 반환된 데이터가 `['todos']` 키 아래에 캐시됨
   - 데이터는 설정된 `staleTime`(기본 `0`, 즉 즉시) 이후 stale로 표시됨
2. 다른 곳에서 같은 쿼리의 두 번째 인스턴스가 마운트됨
   - 캐시에 첫 쿼리의 `['todos']` 데이터가 이미 있으므로 캐시에서 즉시 반환됨
   - 새 인스턴스는 자신의 쿼리 함수로 새 네트워크 요청을 트리거함
   - 두 `fetchTodos` 쿼리 함수가 같든 다르든, 쿼리 키가 같으므로 두 쿼리의 `status`(`isFetching`, `isPending` 등 포함)가 모두 갱신됨
   - 요청이 성공하면 `['todos']` 키의 캐시 데이터가 새 데이터로 갱신되고 두 인스턴스 모두 새 데이터로 갱신됨
3. 두 인스턴스가 모두 언마운트되어 더는 쓰이지 않음
   - 활성 인스턴스가 없으므로 `gcTime`(기본 5분)으로 쿼리를 삭제하고 가비지 컬렉션할 타임아웃을 설정함
4. 캐시 타임아웃(gcTime)이 끝나기 전에 또 다른 인스턴스가 마운트됨
   - 백그라운드에서 `fetchTodos`가 실행되는 동안 쿼리는 캐시된 데이터를 즉시 반환함
   - 성공하면 fresh 데이터로 캐시를 채움
5. 마지막 인스턴스가 언마운트됨
6. 5분 안에 더 이상 인스턴스가 나타나지 않음
   - `['todos']` 키의 캐시 데이터가 삭제되고 가비지 컬렉션됨

## 렌더 최적화 (Render Optimizations)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/render-optimizations

React Query는 컴포넌트가 실제로 필요할 때만 리렌더링되도록 몇 가지 최적화를 자동으로 적용한다.

### 구조적 공유 (structural sharing)

리렌더링 사이에 가능한 한 많은 참조를 그대로 유지하는 기법이다. 네트워크로 데이터를 가져오면 보통 응답을 JSON 파싱하면서 완전히 새 참조가 생긴다. React Query는 데이터에 바뀐 것이 없으면 원래 참조를 유지하고, 일부만 바뀌었으면 바뀌지 않은 부분은 유지한 채 바뀐 부분만 교체한다.

- `queryFn`이 JSON 호환 데이터를 반환할 때만 동작함
- 전역이나 쿼리별로 `structuralSharing: false`를 설정해 끄거나, 함수를 넘겨 직접 구현할 수 있음

#### 참조 동일성 (referential identity)

- `useQuery`, `useInfiniteQuery`, `useMutation`이 반환하는 최상위 객체와 `useQueries`가 반환하는 배열은 참조가 안정적이지 않음. 렌더마다 새 참조임
- 반면 이 훅들이 반환하는 `data` 프로퍼티는 최대한 안정적으로 유지됨

### 추적 프로퍼티 (tracked properties)

React Query는 [Proxy 객체](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy)를 이용해 `useQuery`가 반환하는 프로퍼티 중 실제로 "사용된" 것이 바뀔 때만 리렌더링을 트리거한다. 그래서 `isFetching`이나 `isStale`처럼 자주 바뀌지만 컴포넌트에서 쓰지 않는 프로퍼티 때문에 생기는 불필요한 리렌더링을 많이 줄인다.

- 전역이나 쿼리별로 `notifyOnChangeProps`를 직접 설정해 조정할 수 있음
- 끄려면 `notifyOnChangeProps: 'all'`로 설정함
- Proxy의 get 트랩은 구조 분해든 직접 접근이든 프로퍼티에 접근할 때 호출됨. 객체 rest 구조 분해(`...rest`)를 쓰면 이 최적화가 꺼짐. ESLint의 `no-rest-destructuring` 규칙이 이를 막아 줌

### select

`select` 옵션으로 컴포넌트가 구독할 데이터의 일부만 고를 수 있다. 고도로 최적화된 데이터 변환이나 불필요한 리렌더링 방지에 유용하다.

```js
export const useTodos = (select) => {
  return useQuery({
    queryKey: ['todos'],
    queryFn: fetchTodos,
    select,
  })
}

export const useTodoCount = () => {
  return useTodos((data) => data.length)
}
```

- `useTodoCount`를 쓰는 컴포넌트는 todo 개수가 바뀔 때만 리렌더링되며, todo 이름이 바뀌는 등의 변경에는 리렌더링되지 않음
- `select`는 성공적으로 캐시된 데이터에 대해 동작하므로 에러를 던지기에 적절한 곳이 아님
  - 에러의 원천은 `queryFn`임. `select`가 에러를 반환하면 `data`는 `undefined`, `isSuccess`는 `true`가 됨
  - 잘못된 데이터에 대해 쿼리를 실패시키고 싶다면 `queryFn`에서, 캐싱과 무관한 에러라면 쿼리 훅 밖에서 처리할 것을 권장함

#### 메모이제이션

`select` 함수는 다음 경우에만 다시 실행된다.

- `select` 함수 자체의 참조가 바뀜
- `data`가 바뀜

위처럼 인라인으로 쓴 `select`는 매 렌더마다 실행된다. 이를 피하려면 `useCallback`으로 감싸거나, 의존성이 없다면 안정적인 함수 참조로 분리한다.

```js
// useCallback으로 감싸기
export const useTodoCount = () => {
  return useTodos(useCallback((data) => data.length, []))
}
```

```js
// 안정적인 함수 참조로 분리
const selectTodoCount = (data) => data.length

export const useTodoCount = () => {
  return useTodos(selectTodoCount)
}
```

- 참고 글: TkDodo의 "React Query Render Optimizations", "React Query Selectors, Supercharged"

## 기본 쿼리 함수 (Default Query Function)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/default-query-function

앱 전체에서 같은 쿼리 함수를 공유하고 쿼리 키만으로 무엇을 가져올지 식별하고 싶다면, TanStack Query에 기본 쿼리 함수를 제공한다.

```tsx
// 쿼리 키를 받는 기본 쿼리 함수 정의
const defaultQueryFn = async ({ queryKey }) => {
  const { data } = await axios.get(
    `https://jsonplaceholder.typicode.com${queryKey[0]}`,
  )
  return data
}

// defaultOptions로 앱에 기본 쿼리 함수 제공
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      queryFn: defaultQueryFn,
    },
  },
})

function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <YourApp />
    </QueryClientProvider>
  )
}

// 이제 키만 넘기면 됨
function Posts() {
  const { status, data, error, isFetching } = useQuery({ queryKey: ['/posts'] })

  // ...
}

// queryFn을 생략하고 바로 옵션을 넘길 수도 있음
function Post({ postId }) {
  const { status, data, error, isFetching } = useQuery({
    queryKey: [`/posts/${postId}`],
    enabled: !!postId,
  })

  // ...
}
```

- 기본 queryFn을 덮어쓰려면 평소처럼 직접 `queryFn`을 넘기면 됨

## Suspense

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/suspense

React Query는 React의 데이터 페칭용 Suspense API와 함께 쓸 수 있으며, 이를 위한 전용 훅이 있다.

- `useSuspenseQuery`
- `useSuspenseInfiniteQuery`
- `useSuspenseQueries`

suspense 모드에서는 `status` 상태와 `error` 객체가 필요 없고, `React.Suspense` 컴포넌트(`fallback` prop 포함)와 에러를 잡는 React 에러 경계가 그 역할을 대신한다. 뮤테이션도 쿼리처럼 가장 가까운 에러 경계로 에러를 전파하려면 `throwOnError` 옵션을 `true`로 설정한다.

```tsx
import { useSuspenseQuery } from '@tanstack/react-query'

const { data } = useSuspenseQuery({ queryKey, queryFn })
```

- 에러와 로딩 상태를 Suspense와 에러 경계가 처리하므로 `data`가 항상 정의되어 있음이 보장되어 TypeScript와 잘 맞음
- 반대로 쿼리를 조건부로 활성화/비활성화할 수 없음. suspense에서는 한 컴포넌트 안의 쿼리가 모두 직렬로 페칭되므로 의존 쿼리에도 보통 필요 없음
- `placeholderData`도 없음. 업데이트 중 UI가 fallback으로 바뀌지 않게 하려면 쿼리 키를 바꾸는 업데이트를 `startTransition`으로 감쌈

### throwOnError 기본값

기본적으로 모든 에러를 가장 가까운 에러 경계로 던지지는 않는다. 보여 줄 다른 데이터가 없을 때만 던진다. 즉 쿼리가 한 번이라도 캐시에 데이터를 받았다면 데이터가 stale이어도 컴포넌트가 렌더링된다. 그래서 기본값은 다음과 같다.

```
throwOnError: (error, query) => typeof query.state.data === 'undefined'
```

`throwOnError`를 바꾸면 `data`가 `undefined`가 될 수 있으므로 바꿀 수 없다. 모든 에러를 에러 경계에서 처리하려면 직접 throw한다.

```tsx
import { useSuspenseQuery } from '@tanstack/react-query'

const { data, error, isFetching } = useSuspenseQuery({ queryKey, queryFn })

if (error && !isFetching) {
  throw error
}

// data 렌더링 계속
```

### 에러 경계 리셋

suspense를 쓰든 `throwOnError`를 쓰든, 에러가 난 뒤 다시 렌더링할 때 쿼리가 재시도하도록 알려 줄 방법이 필요하다. `QueryErrorResetBoundary` 컴포넌트나 `useQueryErrorResetBoundary` 훅으로 쿼리 에러를 리셋한다.

컴포넌트를 쓰면 컴포넌트 경계 안의 모든 쿼리 에러를 리셋한다.

```tsx
import { QueryErrorResetBoundary } from '@tanstack/react-query'
import { ErrorBoundary } from 'react-error-boundary'

const App = () => (
  <QueryErrorResetBoundary>
    {({ reset }) => (
      <ErrorBoundary
        onReset={reset}
        fallbackRender={({ resetErrorBoundary }) => (
          <div>
            There was an error!
            <button onClick={() => resetErrorBoundary()}>Try again</button>
          </div>
        )}
      >
        <Page />
      </ErrorBoundary>
    )}
  </QueryErrorResetBoundary>
)
```

훅을 쓰면 가장 가까운 `QueryErrorResetBoundary` 안의 쿼리 에러를 리셋하며, 경계가 없으면 전역으로 리셋한다.

```tsx
import { useQueryErrorResetBoundary } from '@tanstack/react-query'
import { ErrorBoundary } from 'react-error-boundary'

const App = () => {
  const { reset } = useQueryErrorResetBoundary()
  return (
    <ErrorBoundary
      onReset={reset}
      fallbackRender={({ resetErrorBoundary }) => (
        <div>
          There was an error!
          <button onClick={() => resetErrorBoundary()}>Try again</button>
        </div>
      )}
    >
      <Page />
    </ErrorBoundary>
  )
}
```

### Fetch-on-render와 Render-as-you-fetch

- suspense 모드의 React Query는 추가 설정 없이 Fetch-on-render 방식으로 잘 동작함. 컴포넌트를 임포트하고 마운트하려 할 때 쿼리 페칭을 트리거하고 suspend함
- Render-as-you-fetch 모델로 가려면 라우팅 콜백이나 사용자 상호작용 이벤트에서 프리페칭을 구현해, 마운트 전에, 가능하면 부모 컴포넌트를 임포트하거나 마운트하기 전에 쿼리 로딩을 시작할 것을 권장함

### 서버에서 스트리밍과 함께 쓰는 Suspense

Next.js라면 실험적 통합 패키지 `@tanstack/react-query-next-experimental`로 컴포넌트에서 `useSuspenseQuery`만 호출해 서버(Client Component 안)에서 데이터를 가져오고, Suspense 경계가 resolve되는 대로 결과를 클라이언트로 스트리밍할 수 있다. 앱을 `ReactQueryStreamedHydration`으로 감싸는 설정은 고급 서버 렌더링 절과 같다.

## 테스트 (Testing)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/testing

React Query는 제공되는 훅이나 이를 감싼 커스텀 훅으로 동작한다. 커스텀 훅 단위 테스트는 `renderHook`을 제공하고 `waitFor` 같은 `@testing-library/dom` 헬퍼를 재export하는 React Testing Library로 작성할 수 있다.

```sh
npm install @testing-library/react @testing-library/dom --save-dev
```

### 첫 테스트

```tsx
export function useCustomHook() {
  return useQuery({ queryKey: ['customHook'], queryFn: () => 'Hello' })
}
```

```tsx
import { renderHook, waitFor } from '@testing-library/react'

const queryClient = new QueryClient()
const wrapper = ({ children }) => (
  <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
)

const { result } = renderHook(() => useCustomHook(), { wrapper })

await waitFor(() => expect(result.current.isSuccess).toBe(true))

expect(result.current.data).toEqual('Hello')
```

- `QueryClient`와 `QueryClientProvider`를 만드는 커스텀 wrapper를 넘겨 테스트를 다른 테스트와 완전히 격리함
- wrapper를 한 번만 작성할 수도 있지만, 그러면 테스트마다 `QueryClient`를 비우고 테스트를 병렬로 실행하지 않아야 서로 영향을 주지 않음

### 재시도 끄기

기본값이 지수 백오프로 3번 재시도이므로 에러 쿼리를 테스트하면 타임아웃이 나기 쉽다. QueryClientProvider에서 끄는 것이 가장 쉽다.

```tsx
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      // 재시도 끄기
      retry: false,
    },
  },
})
const wrapper = ({ children }) => (
  <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
)
```

- 컴포넌트 트리의 모든 쿼리 기본값이 "재시도 없음"이 됨
- 실제 `useQuery`에 재시도가 명시되어 있지 않을 때만 동작함. 5번 재시도를 명시한 쿼리라면 그 설정이 우선함. 기본값은 대비책으로만 쓰이기 때문임

### Jest에서 gcTime을 Infinity로

- Jest를 쓴다면 "Jest did not exit one second after the test run completed" 에러를 막기 위해 `gcTime`을 `Infinity`로 설정할 수 있음
- 서버에서의 기본 동작이며, `gcTime`을 명시적으로 설정한 경우에만 필요함

### 네트워크 호출 테스트

React Query의 주 용도는 네트워크 요청 캐싱이므로 코드가 올바른 네트워크 요청을 보내는지 테스트하는 것이 중요하다. 여기서는 nock을 쓴다.

```tsx
function useFetchData() {
  return useQuery({
    queryKey: ['fetchData'],
    queryFn: () => request('/api/data'),
  })
}
```

```tsx
const queryClient = new QueryClient()
const wrapper = ({ children }) => (
  <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
)

const expectation = nock('http://example.com').get('/api/data').reply(200, {
  answer: 42,
})

const { result } = renderHook(() => useFetchData(), { wrapper })

await waitFor(() => expect(result.current.isSuccess).toBe(true))

expect(result.current.data).toEqual({ answer: 42 })
```

- `waitFor`로 쿼리 상태가 요청 성공을 나타낼 때까지 기다리면 훅이 끝나고 올바른 데이터를 가졌음을 알 수 있음

### 더 보기 / 무한 스크롤 테스트

먼저 API 응답을 모킹하고, nock 설정에서 `uri`(`/api/data?page=1` 등)로 페이지별 응답을 구분한다. 엔드포인트를 여러 번 호출하므로 `.persist()`를 붙인다.

```tsx
function generateMockedResponse(page) {
  return {
    page: page,
    items: [...]
  }
}

const expectation = nock('http://example.com')
  .persist()
  .get('/api/data')
  .query(true)
  .reply(200, (uri) => {
    const url = new URL(`http://example.com${uri}`)
    const { page } = Object.fromEntries(url.searchParams)
    return generateMockedResponse(Number(page))
  })
```

테스트에서는 데이터 단언이 통과할 때까지 `waitFor`로 기다린다.

```tsx
const { result } = renderHook(() => useInfiniteQueryCustomHook(), {
  wrapper,
})

await waitFor(() => expect(result.current.isSuccess).toBe(true))

expect(result.current.data.pages).toStrictEqual([generateMockedResponse(1)])

result.current.fetchNextPage()

await waitFor(() =>
  expect(result.current.data.pages).toStrictEqual([
    generateMockedResponse(1),
    generateMockedResponse(2),
  ]),
)

expectation.done()
```

- mock-service-worker를 쓰는 대안 설정과 추가 팁은 TkDodo의 "Testing React Query" 글을 참고함

## v5 마이그레이션 요점 (Migrating to TanStack Query v5)

> 원문: https://tanstack.com/query/latest/docs/framework/react/guides/migrating-to-v5

v3, v4 마이그레이션 가이드도 있지만 현재 API를 이해하는 데 필요한 v5 변경 사항만 정리한다.

### 주요 breaking change

| 변경 | 내용 |
| --- | --- |
| 단일 시그니처 | `useQuery(key, fn, options)` 같은 오버로드를 없애고 객체 하나만 받음 |
| 명령형 QueryClient 메서드 | `fetchQuery`, `prefetchQuery`, `ensureQueryData`와 infinite 버전은 `query`/`infiniteQuery` 도입으로 지원 중단되었고 v6에서 제거 예정 |
| `getQueryData`, `getQueryState` | 인자로 queryKey만 받음 (필터 객체 불가) |
| 쿼리 콜백 제거 | `useQuery`(와 `QueryObserver`)의 `onSuccess`, `onError`, `onSettled` 제거. 뮤테이션은 그대로 |
| `refetchInterval` 콜백 | `query`만 인자로 받음 |
| `remove` 제거 | `useQuery`의 `remove` 메서드 제거 |
| `isDataEqual` 제거 | `structuralSharing` 함수로 대체 |
| `cacheTime` → `gcTime` | 이름 변경 |
| `useErrorBoundary` → `throwOnError` | 이름 변경 |
| 기본 에러 타입 | `unknown` 대신 `Error` |
| `keepPreviousData` 옵션 제거 | `placeholderData`에 identity 함수 또는 `keepPreviousData` 헬퍼 사용 |
| 윈도우 포커스 | `focus` 이벤트 대신 `visibilitychange` 이벤트만 사용 |
| 네트워크 상태 | Chromium에서 오탐이 많은 `navigator.onLine`을 쓰지 않고 항상 `online: true`로 시작해 `online`/`offline` 이벤트로만 갱신. 서비스 워커로 오프라인에서도 동작하는 앱에서는 오히려 온라인으로 잘못 볼 수 있음 |
| `context` prop 제거 | 커스텀 `queryClient` 인스턴스를 넘김 |
| `refetchPage` 제거 | `maxPages`로 대체 |
| 무한 쿼리 | `initialPageParam` 필수, 수동 모드 제거, `getNextPageParam`/`getPreviousPageParam`이 `null`을 반환해도 다음 페이지 없음을 뜻함 |
| 서버 재시도 | 서버에서는 재시도 기본 0 |
| 상태 이름 | `status: 'loading'` → `'pending'`, `isLoading` → `isPending`, `isInitialLoading` → `isLoading` |
| `hashQueryKey` → `hashKey` | 이름 변경 |
| 최소 버전 | React 18.0 |
| `contextSharing` 제거 | QueryClientProvider에서 제거 |
| 배칭 | React/React Native에서 `unstable_batchedUpdates`를 배칭 함수로 쓰지 않음 |

명령형 메서드는 다음과 같이 바꾼다.

```tsx
queryClient.fetchQuery(key, fn, options) // 이전
queryClient.query({ queryKey: key, queryFn: fn, ...options }) // 이후

queryClient.prefetchQuery(key, fn, options) // 이전
queryClient.query({ queryKey: key, queryFn: fn, ...options }).catch(noop) // 이후

queryClient.ensureQueryData(key, options) // 이전
queryClient.query({ queryKey: key, ...options, staleTime: 'static' }) // 이후

queryClient.ensureInfiniteQueryData(key, options) // 이전
queryClient.infiniteQuery({ queryKey: key, ...options, staleTime: 'static' }) // 이후
```

### Hydration API 변경

- `Hydrate` 컴포넌트가 `HydrationBoundary`로 이름이 바뀌고 `useHydrate` 훅은 제거됨
- `HydrationBoundary`는 쿼리만 hydrate하고 뮤테이션은 hydrate하지 않음. 뮤테이션은 저수준 `hydrate` API나 `persistQueryClient` 플러그인을 씀
- 새 쿼리는 SSR이 평소대로 동작하도록 여전히 렌더 단계에서 hydrate되지만, 캐시에 이미 있는 쿼리는 (데이터가 캐시보다 최신일 때) effect에서 hydrate됨. 페이지 전환이 완전히 커밋되기 전에 기존 페이지 콘텐츠를 미리 바꾸지 않기 위함이며, Server Components로 페이지 이동 시 새 데이터를 넘기면 옛 데이터가 잠깐 보였다가 바로 다시 렌더링될 수 있음

```tsx
import { HydrationBoundary } from '@tanstack/react-query'

<HydrationBoundary state={dehydratedState}>
  <App />
</HydrationBoundary>
```

### 쿼리 기본값 변경

`getQueryDefaults`가 첫 번째로 매칭된 등록만 반환하지 않고 매칭되는 모든 등록을 병합한다. 따라서 `setQueryDefaults`는 가장 일반적인 키에서 가장 구체적인 키 순서로 호출해야 한다.

```ts
queryClient.setQueryDefaults(['todo'], {
  retry: false,
  staleTime: 60 * 1000,
})
queryClient.setQueryDefaults(['todo', 'detail'], {
  // 일반 등록의 retry: false를 상속하지 않도록 명시
  retry: true,
  retryDelay: 1000,
  staleTime: 10 * 1000,
})
```

### 새 기능

- 단순화된 낙관적 업데이트: `useMutation`의 `variables`로 UI 갱신
- `maxPages`로 제한된 무한 쿼리
- 무한 쿼리에서 여러 페이지 프리페칭 (`pages` 옵션)
- `useQueries`의 `combine` 옵션
- 실험적 세밀한 저장소 persister (`experimental_createQueryPersister`)
- 타입 안전한 쿼리 옵션 생성 (`queryOptions`)
- suspense 전용 훅 (`useSuspenseQuery`, `useSuspenseInfiniteQuery`, `useSuspenseQueries`)
