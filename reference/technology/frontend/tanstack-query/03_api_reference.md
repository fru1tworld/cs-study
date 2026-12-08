# TanStack Query (React) API 레퍼런스

> 기준 버전: `@tanstack/react-query` 5.108.6

API 레퍼런스는 타입 주석에서 자동 생성된(typedoc) 문서로, Functions, Classes, Interfaces, Types, Variables로 나뉜다. 여기서는 실제로 자주 쓰는 훅, 컴포넌트, `QueryClient`/`QueryCache`/`MutationCache`, 옵션과 결과 타입을 중심으로 정리한다. 제네릭 파라미터는 대부분 생략하고 흐름만 남긴다.

- `TQueryFnData`: `queryFn`이 반환하는 데이터 타입
- `TError`: 에러 타입. 기본은 `DefaultError`(`Register`로 바꾸지 않았다면 `Error`)
- `TData`: `select`를 거친 뒤 컴포넌트가 받는 데이터 타입. 기본은 `TQueryFnData`
- `TQueryKey`: 쿼리 키 타입
- `TPageParam`: 무한 쿼리의 페이지 파라미터 타입
- `TVariables`, `TOnMutateResult`: 뮤테이션 변수 타입과 `onMutate` 반환 타입

## React 레퍼런스 개요

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/index

| 분류 | 주요 항목 |
| --- | --- |
| 훅 | `useQuery`, `useInfiniteQuery`, `useQueries`, `useSuspenseQuery`, `useSuspenseInfiniteQuery`, `useSuspenseQueries`, `useMutation`, `useMutationState`, `useIsFetching`, `useIsMutating`, `useQueryClient`, `usePrefetchQuery`, `usePrefetchInfiniteQuery`, `useQueryErrorResetBoundary`, `useIsRestoring` |
| 컴포넌트 | `QueryClientProvider`, `HydrationBoundary`, `QueryErrorResetBoundary` |
| 옵션 헬퍼 | `queryOptions`, `infiniteQueryOptions`, `mutationOptions` |
| 클래스 | `QueryClient`, `QueryCache`, `MutationCache`, `Query`, `Mutation`, `QueryObserver`, `InfiniteQueryObserver`, `QueriesObserver`, `MutationObserver`, `CancelledError` |
| hydration | `dehydrate`, `hydrate`, `dehydrateQuery`, `defaultShouldDehydrateQuery`, `defaultShouldDehydrateMutation` |
| 매니저 | `focusManager`, `onlineManager`, `notifyManager`, `timeoutManager`, `environmentManager` |
| 유틸리티 | `skipToken`, `keepPreviousData`, `hashKey`, `matchQuery`, `matchMutation`, `partialMatchKey`, `replaceEqualDeep`, `isCancelledError`, `shouldThrowError`, `noop`, `experimental_streamedQuery` |

## useQuery

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useQuery

```tsx
const result = useQuery(options, queryClient?)

const {
  data,
  dataUpdatedAt,
  error,
  errorUpdatedAt,
  errorUpdateCount,
  failureCount,
  failureReason,
  fetchStatus,
  isEnabled,
  isError,
  isFetched,
  isFetchedAfterMount,
  isFetching,
  isLoading,
  isLoadingError,
  isPaused,
  isPending,
  isPlaceholderData,
  isRefetchError,
  isRefetching,
  isStale,
  isSuccess,
  refetch,
  status,
} = useQuery({ queryKey, queryFn, ...options })
```

- 두 번째 인자로 커스텀 `QueryClient`를 넘길 수 있음. 생략하면 가장 가까운 컨텍스트의 클라이언트를 씀
- 오버로드가 세 개 있으며 `initialData` 유무에 따라 반환 타입이 결정됨
  - `DefinedInitialDataOptions` → `DefinedUseQueryResult`: `initialData`가 확실히 정의되어 있으면 `data`가 `undefined`가 아닌 타입이 됨 (`select`가 `undefined`를 포함하도록 바꾸지 않는 한). 단 런타임에 `select`가 첫 호출에서 throw하면 `data`는 여전히 `undefined`임
  - `UndefinedInitialDataOptions` → `UseQueryResult`: `initialData`가 없거나, `undefined`일 수 있거나, `undefined`를 반환할 수 있는 함수인 경우
  - `UseQueryOptions` → `UseQueryResult`: 객체 리터럴이 아니라 `UseQueryOptions` 타입 변수처럼 `initialData` 존재 여부를 정적으로 알 수 없을 때의 대비 오버로드

### 옵션 (`UseQueryOptions`)

`UseQueryOptions`는 `UseBaseQueryOptions`에서 `suspense`를 뺀 것이다. `suspense`는 옵션이 아니라 어떤 훅을 호출하느냐로 결정된다. `UseBaseQueryOptions`는 query-core의 `QueryObserverOptions`에 React 전용 `subscribed` 옵션을 더한 것이고, `QueryObserverOptions`는 쿼리 자체의 옵션인 `QueryOptions`에 옵저버 제어 옵션(`enabled`, `staleTime`, `refetchInterval`, `select`, `placeholderData` 등)을 더한 것이다.

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `queryKey` | (필수) | 쿼리 키. 안정적인 해시로 변환됨. 키가 바뀌면 (`enabled`가 `false`가 아닌 한) 쿼리가 자동으로 갱신됨 |
| `queryFn` | - | 데이터를 요청하는 함수. `QueryFunctionContext`를 받고, 데이터를 resolve하거나 에러를 throw하는 Promise를 반환해야 함. 데이터는 `undefined`일 수 없음. `setQueryDefaults`/`setDefaultOptions`로 기본 쿼리 함수를 설정했다면 생략 가능. `skipToken`을 넘길 수 있음 |
| `enabled` | `true` | `false` 또는 `false`를 반환하는 함수면 마운트나 키 변경 시 자동 페칭을 하지 않음. `refetch`로 수동 실행 가능 |
| `staleTime` | `0` | 데이터가 stale로 간주되기까지의 밀리초. `Infinity`나 `'static'`이면 stale이 되지 않음. 함수 `(query) => number \| 'static'`도 가능 |
| `gcTime` | `5 * 60 * 1000` (SSR 중 `Infinity`) | 사용되지 않거나 비활성인 캐시 데이터가 메모리에 남는 시간. 여러 값이 지정되면 가장 긴 값을 씀. `Infinity`면 가비지 컬렉션 비활성화. `setTimeout`의 32비트 정수 제한 때문에 최대 약 24일 |
| `queryKeyHashFn` | - | `queryKey`를 문자열로 해시하는 함수 |
| `queryHash` | - | `queryKeyHashFn`(또는 기본 해시)으로 계산한 `queryKey`의 해시 형태. 내부적으로 실제 캐시 키로 쓰임 |
| `refetchInterval` | `false` | 숫자면 그 주기(ms)로 계속 리페칭. 함수 `(query) => number \| false \| undefined`면 최신 데이터와 쿼리로 주기를 계산 |
| `refetchIntervalInBackground` | `false` | `true`면 탭/윈도우가 백그라운드에 있어도 리페칭을 계속함 |
| `refetchOnMount` | `true` | `true`면 마운트 시 stale일 때 리페칭. `false`면 추가 인스턴스가 백그라운드 리페칭을 트리거하지 않음. `'always'`면 항상 리페칭(`staleTime: 'static'` 제외). 함수도 가능 |
| `refetchOnWindowFocus` | `true` | `true`면 윈도우 포커스 시 stale일 때 리페칭. `'always'`면 항상 리페칭(`'static'` 제외). 함수도 가능 |
| `refetchOnReconnect` | `networkMode`가 `'always'`가 아니면 `true` | `true`면 재연결 시 stale일 때 리페칭. `'always'`면 항상 리페칭(`'static'` 제외). 함수도 가능 |
| `retry` | 클라이언트 `3`, 서버 `0` | `false`면 재시도 안 함, `true`면 무한 재시도, 숫자면 그 횟수까지, 함수 `(failureCount, error) => boolean`이면 `false`를 반환할 때까지 |
| `retryOnMount` | `true` | `false`면 에러가 있는 쿼리를 마운트 시 재시도하지 않음. 함수도 가능 |
| `retryDelay` | 지수 백오프(최대 30초) | 재시도 시도 횟수와 에러를 받아 다음 시도 전 지연(ms)을 반환. 예: `attempt => Math.min(attempt > 1 ? 2 ** attempt * 1000 : 1000, 30 * 1000)`은 지수 백오프, `attempt => attempt * 1000`은 선형 백오프 |
| `networkMode` | `'online'` | `'online' \| 'always' \| 'offlineFirst'` |
| `initialData` | - | 쿼리가 아직 생성/캐시되지 않았다면 캐시 초기 데이터로 쓰임. 함수면 공유/루트 쿼리 초기화 시 한 번 호출되어 동기적으로 초기 데이터를 반환해야 함. `staleTime`이 없으면 기본적으로 stale. 캐시에 저장됨 |
| `initialDataUpdatedAt` | - | `initialData`가 마지막으로 갱신된 시각(ms). 숫자나 함수 |
| `placeholderData` | - | 쿼리가 아직 pending이고 `initialData`가 없는 동안 이 옵저버에 쓰는 플레이스홀더. 값이나 `(previousData, previousQuery) => data` 함수. 캐시에 저장되지 않음 |
| `select` | - | 쿼리 함수가 반환한 데이터를 변환하거나 일부를 선택. 반환되는 `data`에만 영향을 주고 캐시 저장 값은 바꾸지 않음. `data`나 `select` 함수 참조가 바뀔 때만 실행되므로 함수 참조를 안정적으로 유지하는 것이 좋음 |
| `structuralSharing` | `true` | `false`면 쿼리 결과 간 구조적 공유를 끔. `(oldData, newData) => data` 함수로 커스텀 로직 구현 가능 |
| `notifyOnChangeProps` | `undefined` (자동 추적) | 나열한 프로퍼티가 바뀔 때만 리렌더링. `'all'`이면 쿼리가 갱신될 때마다 리렌더링. 함수로 목록을 계산할 수도 있음 |
| `throwOnError` | `false` | `true`이거나 `suspense`가 `true`면 에러를 에러 경계로 throw. 함수 `(error, query) => boolean`이면 에러 경계로 보낼지(`true`) 상태로 반환할지(`false`) 결정 |
| `meta` | - | 쿼리에 저장되는 추가 정보. 다른 곳(쿼리 함수 컨텍스트, QueryCache 콜백 등)에서 활용 |
| `maxPages` | - | 무한 쿼리 데이터에 저장할 최대 페이지 수 |
| `persister` | - | 쿼리 결과를 외부 저장소에 영속화해 실제 `queryFn` 호출을 건너뛸 수 있게 하는 함수. 서버/클라이언트 경계를 넘는 영속화 등에 유용 |
| `subscribed` | `true` | `false`면 이 옵저버가 쿼리 캐시 업데이트 구독을 해제함 (React 전용) |

### 결과 (`UseQueryResult`)

결과 타입은 상태별 결과(`QueryObserverPendingResult`, `QueryObserverLoadingErrorResult`, `QueryObserverRefetchErrorResult`, `QueryObserverSuccessResult`, `QueryObserverPlaceholderResult` 등)의 판별 유니언이며, 공통 프로퍼티는 `QueryObserverBaseResult`에 정의되어 있다.

| 프로퍼티 | 설명 |
| --- | --- |
| `status` | `'pending'`: 캐시 데이터도 플레이스홀더 데이터도 없고 에러도 없음. `'error'`: 재시도 후에도 실패했거나 `select`가 throw함. `'success'`: 캐시 데이터(`select`가 `undefined`를 반환해도)나 플레이스홀더 데이터가 있고 에러가 없음 |
| `isPending` / `isSuccess` / `isError` | `status`에서 파생된 boolean |
| `isLoadingError` | 에러가 있고 보여 줄 데이터가 없음 |
| `isRefetchError` | 에러가 있지만 보여 줄 데이터는 여전히 있음 (무한 쿼리에서는 페이지 페칭 실패 후가 아님) |
| `data` | 마지막으로 성공적으로 resolve된 데이터 |
| `dataUpdatedAt` | 가장 최근에 `status`가 `'success'`가 된 시각 |
| `error` | 에러 객체. 기본 `null` |
| `errorUpdatedAt` | 가장 최근에 `status`가 `'error'`가 된 시각 |
| `errorUpdateCount` | 모든 에러의 합계 |
| `failureCount` | 실패 횟수. 실패할 때마다 증가하고 성공하면 `0`으로 리셋 |
| `failureReason` | 재시도의 실패 원인. 성공하면 `null`로 리셋 |
| `fetchStatus` | `'fetching'`: `queryFn` 실행 중(초기 pending과 백그라운드 리페칭 포함). `'paused'`: 페칭하려 했지만 일시 정지. `'idle'`: 페칭 중 아님 |
| `isFetching` | `fetchStatus`에서 파생. `queryFn`이 실행 중이면 `true` |
| `isPaused` | `fetchStatus`에서 파생. 페칭하려 했지만 일시 정지됨 |
| `isLoading` | 쿼리의 첫 페칭이 진행 중이면 `true`. `isFetching && isPending`과 같음 |
| `isRefetching` | 백그라운드 리페칭이 진행 중이면 `true`(초기 pending 제외). `isFetching && !isPending`과 같음 |
| `isInitialLoading` | 지원 중단. `isLoading`을 쓸 것. 다음 메이저에서 제거 예정 |
| `isFetched` | 쿼리가 페칭된 적이 있으면 `true` |
| `isFetchedAfterMount` | 컴포넌트 마운트 후 페칭되었으면 `true`. 이전 캐시 데이터를 보여 주지 않을 때 활용 |
| `isPlaceholderData` | 보여 주는 데이터가 플레이스홀더 데이터면 `true` |
| `isStale` | 캐시 데이터가 무효화되었거나 `staleTime`보다 오래되었으면 `true` |
| `isEnabled` | 이 옵저버가 활성화되어 있으면 `true` |
| `refetch` | `(options?: RefetchOptions) => Promise<UseQueryResult>`. 수동 리페칭 |

`refetch` 옵션(`RefetchOptions`)은 다음과 같다.

- `cancelRefetch?: boolean` (기본 `true`): `true`면 진행 중인 요청을 취소하고 새 요청을 보냄. `false`면 이미 요청이 진행 중일 때 리페칭하지 않음
- `throwOnError?: boolean` (기본 `false`): `true`면 리페칭이 실패할 때 throw함. `false`면 실패를 삼키고 호출자에게 알리지 않음

## useInfiniteQuery

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useInfiniteQuery

```tsx
const {
  fetchNextPage,
  fetchPreviousPage,
  hasNextPage,
  hasPreviousPage,
  isFetchingNextPage,
  isFetchingPreviousPage,
  isFetchNextPageError,
  isFetchPreviousPageError,
  ...result
} = useInfiniteQuery({
  queryKey,
  queryFn: ({ pageParam }) => fetchPage(pageParam),
  initialPageParam: 1,
  ...options,
  getNextPageParam: (lastPage, allPages, lastPageParam, allPageParams) =>
    lastPage.nextCursor,
  getPreviousPageParam: (firstPage, allPages, firstPageParam, allPageParams) =>
    firstPage.prevCursor,
})
```

옵션은 `useQuery`와 같고 다음이 추가된다.

| 옵션 | 설명 |
| --- | --- |
| `initialPageParam` (필수) | 페이지가 아직 없을 때 시작할 페이지 파라미터. 첫 페이지의 `queryFn`에 `pageParam`으로 전달되고, 이후 페이지는 `getNextPageParam`/`getPreviousPageParam`의 반환값을 받음 |
| `getNextPageParam` (필수) | `(lastPage, allPages, lastPageParam, allPageParams) => TPageParam \| undefined \| null`. 다음 커서를 계산하며, 결과로 `hasNextPage`가 결정됨 |
| `getPreviousPageParam` | `(firstPage, allPages, firstPageParam, allPageParams) => TPageParam \| undefined \| null`. 이전 커서를 계산하며, 결과로 `hasPreviousPage`가 결정됨 |
| `maxPages` | 무한 쿼리 데이터에 저장할 최대 페이지 수 |

- `data`는 `InfiniteData<TQueryFnData, TPageParam>`, 즉 `{ pages: TQueryFnData[]; pageParams: TPageParam[] }`임
- `initialData`, `placeholderData`, `select`의 입력도 이 구조를 따름

결과에는 `useQuery` 결과에 다음이 추가된다(`InfiniteQueryObserverBaseResult`).

| 프로퍼티 | 설명 |
| --- | --- |
| `fetchNextPage` | `(options?: FetchNextPageOptions) => Promise<...>`. 다음 페이지를 가져옴 |
| `fetchPreviousPage` | `(options?: FetchPreviousPageOptions) => Promise<...>`. 이전 페이지를 가져옴 |
| `hasNextPage` / `hasPreviousPage` | `getNextPageParam`/`getPreviousPageParam`으로 알 수 있는 다음/이전 페이지가 있으면 `true` |
| `isFetchingNextPage` / `isFetchingPreviousPage` | 해당 방향 페이지를 가져오는 중이면 `true` |
| `isFetchNextPageError` / `isFetchPreviousPageError` | 해당 방향 페이지를 가져오다 실패했으면 `true` |

`FetchNextPageOptions`/`FetchPreviousPageOptions`의 `cancelRefetch`(기본 `true`)는 `true`면 `fetchNextPage`를 반복 호출할 때마다 이전 호출의 완료 여부와 상관없이 `queryFn`을 호출하고 이전 결과는 무시한다. `false`면 첫 호출이 끝날 때까지 반복 호출이 효과가 없다. `throwOnError`도 받는다.

## useQueries

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useQueries

```tsx
const results = useQueries({
  queries: [
    { queryKey: ['post', 1], queryFn: fetchPost, staleTime: Infinity },
    { queryKey: ['post', 2], queryFn: fetchPost, staleTime: Infinity },
  ],
})
```

가변 개수의 쿼리를 가져온다.

- `queries`: `useQuery` 옵션과 거의 같은 객체의 배열
  - 쿼리별로 `queryClient`와 `subscribed`는 받지 않음. `subscribed`는 최상위 옵션이고, 커스텀 `QueryClient`는 `useQueries`의 두 번째 인자로 한 번만 넘김
  - `placeholderData`는 `QueriesPlaceholderDataFunction`을 받으며, `previousData`와 `previousQuery`가 항상 `undefined`로 호출됨
- `combine?: (result) => TCombinedResult`: 쿼리 결과들을 하나의 값으로 합침. 결과는 참조가 최대한 안정적이도록 구조적으로 공유됨
- `subscribed?: boolean` (기본 `true`): `false`면 쿼리 캐시 업데이트 구독 해제
- 반환값은 쿼리 결과 배열(또는 `combine`의 반환값)
- 같은 쿼리 키가 배열에 여러 번 있으면 일부 데이터가 공유될 수 있으므로 중복을 제거하고 결과를 원하는 구조로 다시 매핑하는 것이 좋음

```tsx
const ids = [1, 2, 3]
const combinedQueries = useQueries({
  queries: ids.map((id) => ({
    queryKey: ['post', id],
    queryFn: () => fetchPost(id),
  })),
  combine: (results) => {
    return {
      data: results.map((result) => result.data),
      pending: results.some((result) => result.isPending),
    }
  },
})
```

## Suspense 훅

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useSuspenseQuery

```tsx
const result = useSuspenseQuery(options, queryClient?)
const result = useSuspenseInfiniteQuery(options, queryClient?)
const results = useSuspenseQueries({ queries, combine }, queryClient?)
```

| 훅 | 옵션 차이 | 결과 |
| --- | --- | --- |
| `useSuspenseQuery` | `useQuery`와 같되 `throwOnError`, `enabled`, `placeholderData`가 없음. `queryFn`에 `skipToken`을 쓸 수 없음 | `UseSuspenseQueryResult`: `data`가 항상 정의됨 |
| `useSuspenseInfiniteQuery` | `useInfiniteQuery`와 같되 `throwOnError`, `enabled`, `placeholderData`가 없음 | `UseSuspenseInfiniteQueryResult` |
| `useSuspenseQueries` | `useQueries`와 같되 최상위 `subscribed`가 없고 쿼리별 `throwOnError`, `enabled`, `placeholderData`가 없음 | 결과 배열 또는 `combine` 결과 |

- Suspense 훅은 "비활성화" 상태를 렌더링할 수 없으므로 `enabled`와 `skipToken`을 지원하지 않음
- 주의: 취소(cancellation)가 동작하지 않음

## usePrefetchQuery / usePrefetchInfiniteQuery

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/usePrefetchQuery

```tsx
usePrefetchQuery(options, queryClient?)
usePrefetchInfiniteQuery(options, queryClient?)
```

- 반환값이 없음. `useSuspenseQuery`를 쓰는 컴포넌트를 감싼 suspense 경계보다 앞에서, 렌더 중에 프리페칭을 시작하는 용도
- `queryClient.query`에 넘길 수 있는 것은 모두 넘길 수 있음. `queryKey`는 항상 필수이고, 기본 쿼리 함수가 없으면 `queryFn`도 필수
- 무한 버전은 `queryClient.infiniteQuery`에 넘길 수 있는 옵션을 받음
- 쿼리에 이미 캐시 상태가 있으면(이전 시도에서 남은 `pending`/`error` 포함) 프리페칭을 건너뜀. 그래서 매 렌더마다 호출해도 비용이 적고, 이미 있거나 진행 중인 데이터를 다시 가져오지 않음

## useMutation

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useMutation

```tsx
const {
  data,
  error,
  failureCount,
  failureReason,
  isError,
  isIdle,
  isPaused,
  isPending,
  isSuccess,
  mutate,
  mutateAsync,
  reset,
  status,
  submittedAt,
  variables,
  context,
} = useMutation(
  {
    mutationFn,
    gcTime,
    meta,
    mutationKey,
    networkMode,
    onError,
    onMutate,
    onSettled,
    onSuccess,
    retry,
    retryDelay,
    scope,
    throwOnError,
  },
  queryClient,
)

mutate(variables, {
  onError,
  onSettled,
  onSuccess,
})
```

### 옵션 (`UseMutationOptions`)

| 옵션 | 기본값 | 설명 |
| --- | --- | --- |
| `mutationFn` | - | `(variables, context: MutationFunctionContext) => Promise<TData>`. 비동기 작업을 수행. `setMutationDefaults`로 해당 `mutationKey`의 기본 함수를 설정했다면 생략 가능 |
| `mutationKey` | - | 뮤테이션 키. 선택이지만 `setMutationDefaults`의 기본값을 상속받거나, `useMutationState`/`isMutating`으로 매칭하려면 필요 |
| `onMutate` | - | `(variables, context) => TOnMutateResult \| Promise<...>`. 뮤테이션 함수 실행 전에 같은 변수로 호출됨. 낙관적 업데이트에 유용. 반환값은 `onSuccess`, `onError`, `onSettled`에 `onMutateResult`로 전달됨 |
| `onSuccess` | - | `(data, variables, onMutateResult, context)`. 성공 시 호출. Promise를 반환하면 `onSettled` 전에 기다림 |
| `onError` | - | `(error, variables, onMutateResult, context)`. 에러 시 호출. Promise를 반환하면 `onSettled` 전에 기다림 |
| `onSettled` | - | `(data, error, variables, onMutateResult, context)`. 성공이든 실패든 호출. Promise를 반환하면 뮤테이션이 끝나기 전에 기다림 |
| `retry` | `0` | `false`, `true`(무한), 숫자, `(failureCount, error) => boolean` |
| `retryDelay` | 지수 백오프(최대 30초) | 다음 시도 전 지연(ms)을 반환하는 함수나 숫자 |
| `gcTime` | `5 * 60 * 1000` (SSR 중 `Infinity`) | 사용되지 않는 뮤테이션이 가비지 컬렉션되기 전까지 메모리에 남는 시간 |
| `networkMode` | `'online'` | 네트워크 연결 상태에 따른 실행 여부 |
| `scope` | - | `{ id: string }`. 같은 `scope.id`를 가진 뮤테이션은 시작 순서대로 직렬 실행됨. 없으면 트리거되자마자 실행 |
| `meta` | - | 뮤테이션 캐시 항목에 저장되는 추가 정보. `MutationCache`의 콜백 등 `mutation`을 쓸 수 있는 곳에서 읽을 수 있음 |
| `throwOnError` | `false` | `boolean \| (error) => boolean`. `true`면 에러를 가장 가까운 에러 경계로 throw |

`MutationFunctionContext`는 `mutationFn`과 콜백에 전달되는 객체로 `client`(뮤테이션이 실행되는 `QueryClient`), `meta`, `mutationKey`(설정된 경우)를 담는다.

### 결과 (`UseMutationResult`)

| 프로퍼티 | 설명 |
| --- | --- |
| `mutate` | `(variables, options?) => void`. 뮤테이션을 트리거함. 두 번째 인자로 `onSuccess`, `onError`, `onSettled`를 넘길 수 있으며 옵션의 콜백 뒤에 실행됨 |
| `mutateAsync` | `(variables, options?) => Promise<TData>`. `mutate`와 같지만 await할 수 있는 Promise를 반환 |
| `status` | `'idle'`(실행 전 초기 상태), `'pending'`(실행 중), `'error'`(마지막 시도가 실패), `'success'`(마지막 시도가 성공) |
| `isIdle` / `isPending` / `isError` / `isSuccess` | `status`에서 파생된 boolean |
| `isPaused` | 네트워크 모드 때문에 일시 정지되었거나, 같은 `scope`의 다른 뮤테이션이 끝나길 기다리는 중 |
| `data` | 마지막으로 성공적으로 resolve된 데이터 |
| `error` | 에러 객체. 기본 `null` |
| `variables` | `mutationFn`에 전달된 변수 |
| `context` | `onMutate`가 반환한 값 |
| `failureCount` | 현재 시도에서 뮤테이션 함수가 실패한 횟수 |
| `failureReason` | 현재 시도의 실패 원인 |
| `submittedAt` | 뮤테이션이 제출된 시각 |
| `reset` | 뮤테이션 내부 상태를 초기 상태로 되돌림 |

`mutate`에 넘기는 콜백(`MutateOptions`)은 그 호출에만 적용되며, 뮤테이션 옵션의 같은 콜백이 실행된 뒤 호출된다.

## useMutationState

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useMutationState

```tsx
const result = useMutationState({ filters, select }, queryClient?)
```

`MutationCache`의 모든 뮤테이션에 접근하는 훅이다. `filters`(`MutationFilters`)로 대상을 좁히고, `select`로 뮤테이션 상태를 변환한다. 기본으로 각 뮤테이션의 `MutationState` 배열을 반환한다.

```tsx
import { useMutationState } from '@tanstack/react-query'

// 진행 중인 모든 뮤테이션의 variables
function PendingPosts() {
  const pendingVariables = useMutationState({
    filters: { status: 'pending' },
    select: (mutation) => mutation.state.variables,
  })

  return <>{pendingVariables.length} posts saving...</>
}
```

```tsx
// mutationKey로 특정 뮤테이션의 데이터 모두 가져오기
const mutationKey = ['posts']

function Posts() {
  const mutation = useMutation({
    mutationKey,
    mutationFn: createPosts,
  })

  const savedPosts = useMutationState({
    // 위 뮤테이션의 mutationKey와 일치해야 함
    filters: { mutationKey, status: 'success' },
    select: (mutation) => mutation.state.data,
  })
}
```

- `mutate`를 호출할 때마다 뮤테이션 캐시에 `gcTime` 동안 새 항목이 추가됨. `status: 'success'` 필터와 함께 반환 배열의 마지막 항목을 보면 가장 최근에 성공한 호출의 결과를 얻을 수 있음

`MutationState`의 필드는 `context`, `data`, `error`, `failureCount`, `failureReason`, `isPaused`, `status`, `submittedAt`, `variables`다.

## useIsFetching / useIsMutating

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useIsFetching

```tsx
const isFetching = useIsFetching(filters?, queryClient?)
const isMutating = useIsMutating(filters?, queryClient?)

// 예
const isFetchingPosts = useIsFetching({ queryKey: ['posts'] })
const isMutatingPosts = useIsMutating({ mutationKey: ['posts'] })
```

- `useIsFetching`: 앱이 로딩 중이거나 백그라운드에서 페칭 중인 쿼리의 수를 반환함. 앱 전체 로딩 표시에 유용. 필터는 `fetchStatus`를 제외한 `QueryFilters`
- `useIsMutating`: 현재 `pending`인 뮤테이션 수를 반환함. 필터는 `status`를 제외한 `MutationFilters`

## useQueryClient / QueryClientProvider

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/QueryClientProvider

```tsx
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'

const queryClient = new QueryClient()

function App() {
  return <QueryClientProvider client={queryClient}>...</QueryClientProvider>
}
```

```tsx
const queryClient = useQueryClient(queryClient?)
```

- `QueryClientProvider`는 `QueryClient`를 앱에 연결하고 제공함
  - `client`(필수): 제공할 `QueryClient`
  - `children`: 제공된 클라이언트에 접근할 컴포넌트
  - 마운트/언마운트 시 `client.mount()`/`client.unmount()`를 호출해 포커스/온라인 이벤트를 구독함. 앱이 다시 포커스되거나 온라인이 되면 일시 정지된 뮤테이션을 재개하고 필요에 따라 리페칭함
- `useQueryClient`는 현재 `QueryClient` 인스턴스를 반환함. 인자로 클라이언트를 넘기면 그것을 그대로 씀

## QueryErrorResetBoundary / useQueryErrorResetBoundary

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/QueryErrorResetBoundary

```tsx
<QueryErrorResetBoundary>
  {({ reset }) => (
    <ErrorBoundary onReset={reset} fallbackRender={...}>
      <Page />
    </ErrorBoundary>
  )}
</QueryErrorResetBoundary>

const { reset } = useQueryErrorResetBoundary()
```

- suspense나 `throwOnError`를 쓸 때, 에러 후 다시 렌더링하면서 재시도하도록 쿼리에 알리는 수단
- 컴포넌트는 경계 안의 쿼리 에러를 리셋함. `children`은 일반 노드이거나, `reset` 등을 담은 경계 값을 받아 노드를 반환하는 함수
- 훅은 가장 가까운 `QueryErrorResetBoundary` 안의 쿼리 에러를 리셋하고, 경계가 없으면 전역으로 리셋함

## useIsRestoring

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/useIsRestoring

```tsx
const isRestoring = useIsRestoring()
```

- `PersistQueryClientProvider`와 함께 쓰며, 복원이 진행 중인지 확인함
- `useQuery` 등도 내부적으로 이를 확인해 복원과 쿼리 마운트 사이의 경쟁 상태를 피함

## queryOptions / infiniteQueryOptions / mutationOptions

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/queryOptions

```tsx
queryOptions({ queryKey, ...options })
infiniteQueryOptions({ queryKey, ...options })
mutationOptions({ mutationKey, ...options })
```

- `queryOptions`: `useQuery`에 넘길 수 있는 것은 대부분 넘길 수 있음. 훅과 `queryClient.query` 같은 명령형 API에서 옵션을 공유함. `queryKey`는 필수
  - 반환되는 `queryKey`에는 데이터 타입 태그(`DataTag`)가 붙어 `getQueryData` 등에서 타입이 추론됨
  - 오버로드는 `DefinedInitialDataOptions`, `UnusedSkipTokenOptions`, `UndefinedInitialDataOptions` 세 가지
- `infiniteQueryOptions`: `useInfiniteQuery`에 넘길 수 있는 옵션을 받고 `queryClient.infiniteQuery` 등과 공유함
- `mutationOptions`: `useMutation`에 넘길 수 있는 옵션을 받음
  - `mutationKey`가 필수인 오버로드: 나중에 `useMutationState` 등으로 키를 통해 찾을 때 사용
  - `mutationKey`가 필요 없는 오버로드: 키 필터가 필요 없을 때 사용. `status` 같은 다른 필터로는 여전히 관찰 가능

## QueryClient

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/classes/QueryClient

`QueryClient`는 쿼리와 뮤테이션 캐시와 상호작용하는 데 쓴다. `QueryCache`와 `MutationCache`를 소유하며(넘기지 않으면 기본 인스턴스를 생성), 이 클라이언트로 만든 쿼리와 뮤테이션에 적용되는 기본 옵션을 갖는다.

```tsx
import { QueryClient } from '@tanstack/react-query'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: Infinity,
    },
  },
})

await queryClient.query({ queryKey: ['posts'], queryFn: fetchPosts })
```

### 생성 옵션 (`QueryClientConfig`)

| 옵션 | 설명 |
| --- | --- |
| `queryCache?` | 연결할 쿼리 캐시. 없으면 새로 생성 |
| `mutationCache?` | 연결할 뮤테이션 캐시. 없으면 새로 생성 |
| `defaultOptions?` | 이 클라이언트로 만드는 모든 쿼리와 뮤테이션의 기본 옵션 (`DefaultOptions`) |

`DefaultOptions`는 다음 네 가지 키를 가진다.

- `queries`: 모든 쿼리에 적용되는 기본 옵션 (`QueryObserverOptions` 기반)
- `mutations`: 모든 뮤테이션에 적용되는 기본 옵션 (`MutationObserverOptions`)
- `hydrate`: 쿼리와 뮤테이션을 hydrate할 때의 기본 옵션 (`HydrateOptions`)
- `dehydrate`: 캐시를 dehydrate할 때의 기본 옵션 (`DehydrateOptions`)

### 페칭 메서드

| 메서드 | 시그니처 | 설명 |
| --- | --- | --- |
| `query` | `query(options: QueryExecuteOptions): Promise<TData>` | 쿼리를 가져와 캐시하고 데이터로 resolve하거나 에러로 throw함 |
| `infiniteQuery` | `infiniteQuery(options: InfiniteQueryExecuteOptions): Promise<InfiniteData>` | 무한 쿼리를 가져와 캐시함. `initialPageParam`, `getNextPageParam` 필요. `pages`로 가져올 페이지 수 지정 |
| `fetchQuery` (지원 중단) | `fetchQuery(options): Promise<TData>` | 쿼리를 가져와 캐시하거나, stale이 아니면 캐시 데이터를 반환함 |
| `prefetchQuery` (지원 중단) | `prefetchQuery(options): Promise<void>` | `fetchQuery`처럼 동작하지만 결과와 에러를 무시함 |
| `ensureQueryData` (지원 중단) | `ensureQueryData(options): Promise<TData>` | 캐시 데이터가 있으면 반환하고 없으면 가져옴. `revalidateIfStale`이면 stale 데이터를 백그라운드에서 리페칭 |
| `fetchInfiniteQuery` / `prefetchInfiniteQuery` / `ensureInfiniteQueryData` (지원 중단) | - | 위 메서드들의 무한 쿼리 버전 |

`query`의 동작은 다음과 같다.

- 캐시에 쿼리가 있고 데이터가 (주어진 `staleTime` 기준으로) stale이 아니면 페칭 없이 캐시 데이터를 반환함
- 그렇지 않으면 쿼리를 가져오고 페칭이 끝나면 resolve함
- `select`가 있으면 캐시 데이터든 새로 가져온 데이터든 반환 전에 적용함. `select`는 반환값에만 영향을 주고 캐시 저장 값은 바꾸지 않음
- 반응형 옵저버와 달리 컴포넌트가 에러를 잡아 리렌더링으로 재시도할 수 없으므로, 명시하지 않으면 재시도가 꺼져 있음(`retry: false`)
- 옵션은 `QueryObserverOptions`에서 반응형 옵저버에만 의미 있는 필드(`enabled`, `refetchInterval`, `refetchIntervalInBackground`, `refetchOnWindowFocus`, `refetchOnReconnect`, `refetchOnMount`, `retryOnMount`, `notifyOnChangeProps`, `throwOnError`, `suspense`, `placeholderData`)를 뺀 것
- `initialPageParam`은 무한 쿼리 전용이므로 넘길 수 없음
- 지원 중단된 `fetchQuery`를 대체하며, `{ staleTime: 'static' }`과 함께 쓰면 `ensureQueryData`도 대체함

`infiniteQuery`에서 `pages`를 생략하면 캐시된 페이지 수만큼(캐시가 비어 있으면 첫 페이지만) 가져온다.

### 캐시 읽기/쓰기 메서드

| 메서드 | 시그니처 | 설명 |
| --- | --- | --- |
| `getQueryData` | `getQueryData(queryKey): TData \| undefined` | 쿼리 키의 데이터를 명령적으로(비반응형) 읽음. 낙관적 업데이트처럼 최신 데이터가 필요한 콜백이나 함수에서만 사용. 컴포넌트 안에서는 업데이트를 받지 못하므로 쓰지 말 것 |
| `getQueriesData` | `getQueriesData(filters): [QueryKey, TData \| undefined][]` | 필터와 매칭되는 여러 쿼리의 캐시 데이터를 한 번에 읽음. 매칭이 없으면 빈 배열 |
| `setQueryData` | `setQueryData(queryKey, updater, options?): TData \| undefined` | 쿼리의 캐시 데이터를 동기적으로 즉시 갱신. 쿼리가 없으면 생성함. updater(또는 값)가 `undefined`로 resolve되면 캐시를 건드리지 않고 쿼리도 만들지 않음 |
| `setQueriesData` | `setQueriesData(filters, updater, options?)` | 필터나 부분 쿼리 키 매칭으로 여러 쿼리의 캐시 데이터를 갱신. 이미 존재하고 매칭되는 쿼리만 갱신하며 새 캐시 항목은 만들지 않음 |
| `getQueryState` | `getQueryState(queryKey): QueryState \| undefined` | 기존 쿼리의 상태를 명령적으로 읽음. 없으면 `undefined` |

- `updater`는 새 데이터 값이거나 `(oldData) => newData` 함수임. 불변 방식으로 갱신해야 함
- `SetDataOptions`의 `updatedAt`으로 데이터가 기록되는 시각을 지정할 수 있으며 staleness는 이 시각부터 측정함. 생략하면 현재 시각
- `getQueryData`와 `getQueryState`는 v5부터 필터가 아닌 queryKey만 인자로 받음

### 무효화/리페칭/취소/제거 메서드

| 메서드 | 시그니처 | 설명 |
| --- | --- | --- |
| `invalidateQueries` | `invalidateQueries(filters?, options?): Promise<void>` | 매칭되는 쿼리를 무효화함. `removeQueries`와 달리 캐시에 남음. `refetchType`이 `'none'`이 아니면 이어서 `refetchQueries`로 리페칭 |
| `refetchQueries` | `refetchQueries(filters?, options?): Promise<void>` | stale 여부와 무관하게 매칭되는 쿼리를 리페칭. 필터가 없으면 캐시의 모든 쿼리. 비활성화되었거나 static(`staleTime: 'static'` 옵저버만 있는) 쿼리는 리페칭하지 않음 |
| `cancelQueries` | `cancelQueries(filters?, cancelOptions?): Promise<void>` | 매칭되는 쿼리의 진행 중인 페칭을 취소. 이후 resolve되는 리페칭이 낙관적 업데이트를 덮어쓰지 않게 할 때 가장 유용. 기본(`revert: true`)으로 취소된 쿼리의 데이터를 페칭 전 상태로 되돌림 |
| `removeQueries` | `removeQueries(filters?): void` | 매칭되는 쿼리를 리페칭 대신 캐시에서 제거. 필터가 없으면 모든 쿼리 제거 |
| `resetQueries` | `resetQueries(filters?, options?): Promise<void>` | 매칭되는 쿼리를 초기 상태(`initialData` 등)로 되돌리고 구독자에게 알림(제거가 아님). 그중 활성 쿼리는 리페칭하며, 반환된 Promise는 그 리페칭이 끝나면 resolve |
| `isFetching` | `isFetching(filters?): number` | 현재 페칭 중인 쿼리 수. 백그라운드 페칭, 새 페이지 로딩, 무한 쿼리 추가 로딩 포함 |
| `isMutating` | `isMutating(filters?): number` | 현재 pending인 뮤테이션 수 |

`invalidateQueries`의 필터(`InvalidateQueryFilters`)는 `QueryFilters`에 `refetchType`을 더한 것이다.

- `refetchType?: 'active' | 'inactive' | 'all' | 'none'` (기본 `'active'`)
  - `'active'`: 활성 옵저버가 하나 이상 있는 쿼리만 리페칭
  - `'inactive'`: 활성 옵저버가 없는 쿼리만 리페칭
  - `'all'`: 매칭된 모든 쿼리를 리페칭
  - `'none'`: 리페칭하지 않고 무효화만 함
- 리페칭 대상 판단은 `refetchType`, 없으면 `type`, 그것도 없으면 `'active'` 순
- `InvalidateOptions`, `ResetOptions`는 `RefetchOptions`(`cancelRefetch`, `throwOnError`)와 같음

```tsx
await queryClient.invalidateQueries(
  {
    queryKey: ['posts'],
    exact: true,
    refetchType: 'active',
  },
  { throwOnError: false, cancelRefetch: true },
)
```

### 기본값과 기타 메서드

| 메서드 | 설명 |
| --- | --- |
| `getDefaultOptions()` | 생성 시 또는 `setDefaultOptions`로 설정한 기본 옵션 반환 |
| `setDefaultOptions(options)` | 이 클라이언트의 기본 옵션을 동적으로 설정(덮어씀) |
| `getQueryDefaults(queryKey)` | `setQueryDefaults`로 등록한 기본값 중 쿼리 키가 부분 매칭되는 것을 반환. 여러 개면 등록 순서대로 병합 |
| `setQueryDefaults(queryKey, options)` | 쿼리 키가 부분 매칭되는 쿼리의 기본 옵션 설정. 여러 등록이 병합되므로 일반적인 키에서 구체적인 키 순으로 등록 |
| `getMutationDefaults(mutationKey)` | `setMutationDefaults`로 등록한 기본값 중 매칭되는 것을 병합해 반환 |
| `setMutationDefaults(mutationKey, options)` | 뮤테이션 키가 부분 매칭되는 뮤테이션의 기본 옵션 설정. 등록 순서가 중요함 |
| `defaultQueryOptions(options)` | 프레임워크 어댑터가(`useQuery` 내부 등) 옵션을 최종 형태로 해석할 때 호출. 클라이언트 `defaultOptions.queries`, `setQueryDefaults`, 호출자 옵션 순으로 병합 |
| `defaultMutationOptions(options)` | 뮤테이션용 대응 메서드 |
| `getQueryCache()` / `getMutationCache()` | 연결된 캐시 반환 |
| `resumePausedMutations()` | 네트워크 연결이 없어 일시 정지된 뮤테이션을 재개. 현재 오프라인이면 아무것도 하지 않고 즉시 resolve |
| `clear()` | 연결된 쿼리 캐시와 뮤테이션 캐시를 모두 비움. 가비지 컬렉션 타이머를 정리하고 진행 중인 쿼리 페칭을 취소. 실행 중인 뮤테이션은 계속 실행됨 |
| `mount()` / `unmount()` | `QueryClientProvider` 등 어댑터가 호출. 포커스/온라인 이벤트 구독과 일시 정지된 뮤테이션 재개를 시작/종료. 마운트 횟수를 세어 여러 provider가 같은 클라이언트를 공유해도 안전함 |

```tsx
queryClient.setQueryDefaults(['posts'], { queryFn: fetchPosts })

function Component() {
  const { data } = useQuery({ queryKey: ['posts'] })
}
```

## QueryCache

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/classes/QueryCache

`QueryCache`는 TanStack Query의 저장 메커니즘이다. 모든 데이터, 메타 정보, 쿼리 상태를 담는다. 보통 직접 다루지 않고 `QueryClient`를 쓴다.

```tsx
import { QueryCache } from '@tanstack/react-query'

const queryCache = new QueryCache({
  onError: (error) => {
    console.log(error)
  },
  onSuccess: (data) => {
    console.log(data)
  },
  onSettled: (data, error) => {
    console.log(data, error)
  },
})

const query = queryCache.find({ queryKey: ['posts'] })
```

### 설정 (`QueryCacheConfig`)

어떤 컴포넌트나 옵저버가 트리거했는지와 무관하게 캐시가 다루는 모든 쿼리에 대해 호출되는 전역 콜백이다. 쿼리가 덮어쓸 수 있는 `defaultOptions`와 달리 항상 호출되며, `MutationCacheConfig`와 달리 반환값을 기다리지 않는다(fire-and-forget).

- `onError?: (error, query) => void`: 캐시의 어떤 쿼리든 에러가 나면 호출
- `onSuccess?: (data, query) => void`: 캐시의 어떤 쿼리든 성공하면 호출
- `onSettled?: (data, error, query) => void`: 성공이든 실패든 쿼리가 끝나면 호출

### 메서드

| 메서드 | 설명 |
| --- | --- |
| `find(filters)` | 캐시에서 기존 쿼리 인스턴스를 가져옴. 쿼리 상태뿐 아니라 모든 인스턴스와 내부 구현까지 담음. 없으면 `undefined`. `queryKey` 필터 필수 |
| `findAll(filters?)` | 쿼리 키가 부분 매칭되는 기존 쿼리 인스턴스 배열. 없으면 빈 배열 |
| `get(queryHash)` | 이미 계산된 해시로 `Query` 인스턴스를 찾음. 플러그인(broadcast, hydration 등)용 |
| `getAll()` | 캐시의 모든 쿼리 |
| `build(client, options, state?)` | `queryKey`/`queryHash`에 해당하는 `Query`를 반환하거나 없으면 만들어 추가. 어댑터와 플러그인용 |
| `remove(query)` | 쿼리를 파괴하고 캐시에서 제거하며 `'removed'` 이벤트로 구독자에게 알림 |
| `subscribe(listener)` | 캐시 업데이트마다 호출될 리스너 등록. 해제 함수를 반환 |
| `clear()` | 캐시를 완전히 비움 |
| `hasListeners()` | 리스너가 하나 이상 있으면 `true` |

```tsx
const callback = (event) => {
  console.log(event.type, event.query)
}

const unsubscribe = queryCache.subscribe(callback)
```

## MutationCache

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/classes/MutationCache

`MutationCache`는 뮤테이션의 저장소다. 보통 직접 다루지 않고 `QueryClient`를 쓴다.

```tsx
import { MutationCache } from '@tanstack/react-query'

const mutationCache = new MutationCache({
  onError: (error) => {
    console.log(error)
  },
  onSuccess: (data) => {
    console.log(data)
  },
})
```

### 설정 (`MutationCacheConfig`)

모든 뮤테이션에 대해 호출되는 전역 콜백이다. `QueryClient`의 `defaultOptions`와는 두 가지가 다르다. `defaultOptions`는 뮤테이션마다 덮어쓸 수 있지만 이 콜백은 항상 호출되고, 여기의 `onMutate`는 결과를 반환할 수 없다. 콜백이 Promise를 반환하면 뮤테이션이 계속되기 전에 기다린다.

- `onMutate?: (variables, mutation, context) => ...`: 캐시의 어떤 뮤테이션이든 실행 전 호출
- `onError?: (error, variables, onMutateResult, mutation, context) => ...`: 에러 시 호출
- `onSuccess?: (data, variables, onMutateResult, mutation, context) => ...`: 성공 시 호출
- `onSettled?: (data, error, variables, onMutateResult, mutation, context) => ...`: 끝나면 호출

### 메서드

| 메서드 | 설명 |
| --- | --- |
| `find(filters)` | 캐시에서 기존 뮤테이션 인스턴스를 가져옴. 없으면 `undefined` |
| `findAll(filters?)` | 필터와 매칭되는 뮤테이션 인스턴스 배열. 없으면 빈 배열 |
| `getAll()` | 캐시의 모든 뮤테이션 |
| `subscribe(listener)` | 캐시 업데이트 리스너 등록. 해제 함수를 반환 |
| `clear()` | 모든 뮤테이션을 제거하고 가비지 컬렉션 타이머를 정리. 실행 중인 뮤테이션은 계속 실행됨 |
| `hasListeners()` | 리스너가 하나 이상 있으면 `true` |

## Query 상태 (`QueryState`)

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/interfaces/QueryState

`Query` 인스턴스에 저장된 원시 상태로, 옵저버 결과는 이로부터 파생된다. `getQueryState`의 반환값이기도 하다.

| 필드 | 설명 |
| --- | --- |
| `data` | 마지막으로 성공한 데이터 |
| `dataUpdateCount` | 성공적으로 resolve된 횟수 |
| `dataUpdatedAt` | 가장 최근 `success` 시각 |
| `error` | 마지막 시도의 에러. 기본 `null` |
| `errorUpdateCount` | 에러 횟수의 합 |
| `errorUpdatedAt` | 가장 최근 `error` 시각 |
| `fetchFailureCount` | 현재 페칭의 실패 횟수. 성공하면 `0` |
| `fetchFailureReason` | 현재 페칭의 실패 원인. 성공하면 `null` |
| `fetchMeta` | 진행 중이거나 최근 페칭에 전달된 메타데이터 (무한 쿼리의 `fetchMore` 방향 등) |
| `fetchStatus` | `'fetching' \| 'paused' \| 'idle'` |
| `isInvalidated` | `invalidate()`로 무효화되었는지. 성공하면 `false`로 리셋 |
| `status` | `'pending'`: 캐시 데이터가 없고 완료된 시도도 없음. `'error'`: 마지막 시도가 에러. `'success'`: 데이터가 있음 |

## Hydration

### dehydrate

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/dehydrate

```tsx
import { dehydrate } from '@tanstack/react-query'

const dehydratedState = dehydrate(queryClient, {
  shouldDehydrateQuery,
  shouldDehydrateMutation,
  shouldRedactErrors,
  serializeData,
})
```

`QueryClient`의 캐시(쿼리와 뮤테이션)를 직렬화 가능한 평범한 `DehydratedState`로 만든다. 보통 서버 렌더링 마크업에 넣었다가 클라이언트의 `QueryClient`에 `hydrate`로 복원한다. 포함 대상과 변환 방식은 `options`, 없으면 클라이언트의 `dehydrate` 기본 옵션, 그것도 없으면 `defaultShouldDehydrateQuery`/`defaultShouldDehydrateMutation`으로 정한다.

| 옵션 | 설명 |
| --- | --- |
| `shouldDehydrateQuery?: (query) => boolean` | 쿼리를 dehydrate할지 결정. 기본 `defaultShouldDehydrateQuery`는 `status`가 `'success'`인 쿼리만 포함 |
| `shouldDehydrateMutation?: (mutation) => boolean` | 뮤테이션을 dehydrate할지 결정. 기본 `defaultShouldDehydrateMutation` (일시 정지된 뮤테이션) |
| `shouldRedactErrors?: (error) => boolean` | 쿼리 에러를 dehydrate 전에 가릴지 결정. 이 함수가 있고 `false`를 반환할 때만 원래 에러를 유지하고, 그 외에는 일반 `Error('redacted')`로 대체 |
| `serializeData?` | dehydrate 전에 쿼리 `data`를 변환. JSON 직렬화가 안 되는 데이터에 유용 |

- 기본 동작이 성공한 쿼리만 포함하므로, pending 쿼리까지 스트리밍하려면 `defaultShouldDehydrateQuery(query) || query.state.status === 'pending'` 같은 조건을 씀 (02 문서의 고급 서버 렌더링 참고)

### hydrate

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/hydrate

```tsx
import { hydrate } from '@tanstack/react-query'

hydrate(queryClient, dehydratedState, options)
```

`dehydrate`가 만든 `DehydratedState`를 `QueryClient` 캐시로 복원한다. 서버에서 이미 가져온 데이터로 클라이언트를 채울 때 쓴다.

- `dehydratedState`의 `mutations`와 `queries`는 각각 선택
- 캐시에 없는 쿼리는 dehydrate 스냅숏으로 새로 만듦
- 이미 있는 쿼리는 dehydrate된 데이터가 캐시보다 최신일 때만 갱신함
- 새로 만든 쿼리는 `fetchStatus`를 `'idle'`로 리셋해 fetching 상태로 굳지 않게 함
- dehydrate된 쿼리에 진행 중인 Promise가 있었다면 `queryFn`을 다시 호출하지 않고 그 Promise를 `initialPromise`로 재사용해 `query.fetch()`로 이어 감
- `options.defaultOptions`로 복원되는 쿼리와 뮤테이션에 적용할 옵션을 지정하고, `deserializeData`로 `serializeData`의 변환을 되돌림

### HydrationBoundary

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/HydrationBoundary

```tsx
import { HydrationBoundary } from '@tanstack/react-query'

function App() {
  return <HydrationBoundary state={dehydratedState}>...</HydrationBoundary>
}
```

`useQueryClient()`가 반환할 `queryClient`에 이전에 dehydrate한 상태를 추가한다. 클라이언트에 이미 데이터가 있으면 갱신 시각을 기준으로 새 쿼리를 똑똑하게 병합한다. 쿼리만 dehydrate할 수 있다.

| prop | 설명 |
| --- | --- |
| `state` | hydrate할 상태 (`DehydratedState \| null \| undefined`) |
| `options?` | `HydrateOptions`에서 `defaultOptions`를 뺀 것. `hydrate`와 달리 `mutations`는 설정할 수 없음 |
| `children?` | 렌더링할 컴포넌트. hydration 여부와 무관하게 항상 렌더링됨. 새 쿼리는 렌더 중에 캐시로 hydrate되고, 이미 있는 쿼리는 더 최신 데이터만 렌더 후 effect에서 hydrate됨 |
| `queryClient?` | 커스텀 `QueryClient`. 생략하면 가장 가까운 컨텍스트의 것을 씀 |

## 매니저

### focusManager

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/focusManager

TanStack Query의 포커스 상태를 관리한다.

| 메서드 | 설명 |
| --- | --- |
| `setEventListener(setup)` | 포커스 상태를 판단할 커스텀 이벤트 리스너 설정. `setup`은 `setFocused` 콜백을 받아 boolean으로 호출하며, 해제 함수를 반환해야 함 |
| `setFocused(focused?)` | 포커스 상태를 수동 설정. `undefined`면 기본 포커스 확인으로 돌아감 |
| `isFocused()` | 현재 포커스 상태. `setFocused`로 설정한 값, 없으면 문서가 보이는지 여부 |
| `onFocus()` | 현재 포커스 상태로 구독된 리스너에 알림 |
| `subscribe(listener)` | 리스너 등록. 해제 함수를 반환 |

```tsx
import { focusManager } from '@tanstack/react-query'

// 기본 핸들러와 같은 형태의 커스텀 리스너
focusManager.setEventListener((handleFocus) => {
  if (typeof window !== 'undefined' && window.addEventListener) {
    const visibilitychangeHandler = () => {
      handleFocus(document.visibilityState === 'visible')
    }
    window.addEventListener('visibilitychange', visibilitychangeHandler, false)
    return () => {
      window.removeEventListener('visibilitychange', visibilitychangeHandler)
    }
  }
})

// 포커스 상태 덮어쓰기
focusManager.setFocused(true)

// 기본 포커스 확인으로 되돌리기
focusManager.setFocused(undefined)
```

### onlineManager

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/onlineManager

TanStack Query의 온라인 상태를 관리한다.

| 메서드 | 설명 |
| --- | --- |
| `setEventListener(setup)` | 온라인 상태를 판단할 커스텀 이벤트 리스너 설정. `setup`은 `setOnline` 콜백을 받아 boolean으로 호출 |
| `setOnline(online)` | 온라인 상태를 수동 설정 |
| `isOnline()` | 현재 온라인 상태 |
| `subscribe(listener)` | 리스너 등록. 해제 함수를 반환 |

```tsx
import NetInfo from '@react-native-community/netinfo'
import { onlineManager } from '@tanstack/react-query'

onlineManager.setEventListener((setOnline) => {
  return NetInfo.addEventListener((state) => {
    setOnline(!!state.isConnected)
  })
})
```

### notifyManager

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/notifyManager

TanStack Query의 콜백 스케줄링과 배칭을 담당한다.

| 메서드 | 설명 |
| --- | --- |
| `batch(callback)` | 콜백 안에서 예약된 모든 업데이트를 배칭. 주로 내부에서 QueryClient 업데이트를 최적화하는 데 쓰임. 중첩 가능하며 가장 바깥 `batch`가 끝날 때 한 번만 큐를 비움. 콜백의 반환값을 그대로 돌려줌 |
| `batchCalls(callback)` | 콜백을 감싸 배칭된 호출로 만드는 고차 함수 |
| `schedule(callback)` | 다음 배치에 실행될 함수를 예약 |
| `setNotifyFunction(fn)` | 커스텀 알림 함수 설정 |
| `setBatchNotifyFunction(fn)` | 알림을 한 틱으로 묶는 커스텀 배칭 함수 설정 |
| `setScheduler(fn)` | 다음 배치를 언제 실행할지 예약하는 커스텀 콜백 설정 |

### timeoutManager

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/timeoutManager

TanStack Query 전체에서 타이머를 예약하고 취소하는 데 쓰는 `TimeoutManager` 싱글턴이다.

- `setTimeout(callback, delay)` / `clearTimeout(id)`: 전역 함수와 같은 방식
- `setInterval(callback, delay)` / `clearInterval(id)`: 전역 함수와 같은 방식. 타이머 ID는 숫자이거나 다른 타입일 수 있음
- `setTimeoutProvider(provider)`: `setTimeout`, `clearTimeout`, `setInterval`, `clearInterval`의 커스텀 구현(`TimeoutProvider`)을 설정. `gcTime`이 `setTimeout`의 32비트 제한(약 24일)을 넘어야 할 때의 우회책으로 쓰임

### environmentManager

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/environmentManager

현재 런타임을 서버로 취급할지 판단하는 방식을 관리한다. 서버로 판단되면 리페칭 타이머를 예약하지 않고 기본 `retry` 횟수와 `gcTime`이 달라진다. 기본적으로 `window`가 없거나 `Deno` 전역이 있으면 서버로 본다.

- `isServer()`: 현재 런타임을 서버로 취급하는지 반환
- `setIsServer(value)`: 서버 판단을 전역으로 덮어씀. `window`가 없지만 클라이언트처럼 동작해야 하는 Service Worker 같은 런타임에 사용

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

## 유틸리티

### skipToken

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/variables/skipToken

```tsx
import { skipToken, useQuery } from '@tanstack/react-query'

const { data } = useQuery({
  queryKey: ['todos', filter],
  queryFn: filter ? () => fetchTodos(filter) : skipToken,
})
```

- 쿼리의 `queryFn`에 넘겨 조건부로 쿼리를 비활성화하는 센티널 값. `enabled: false`와 같지만 데이터 타입 추론이 완전히 유지됨
- `enabled: false`와 달리 `skipToken`으로 비활성화한 쿼리는 `refetch`로 트리거할 수 없음

### keepPreviousData

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/keepPreviousData

```tsx
useQuery({
  queryKey: ['projects', page],
  queryFn: () => fetchProjects(page),
  placeholderData: keepPreviousData,
})
```

- `placeholderData` 옵션에 넘기도록 만든 함수
- 새 쿼리 키를 가져오는 동안 데이터를 `undefined`로 리셋하지 않고, 새 데이터가 올 때까지 이전에 가져온 데이터를 계속 보여 줌

### experimental_streamedQuery

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/functions/experimental_streamedQuery

```tsx
import { experimental_streamedQuery as streamedQuery } from '@tanstack/react-query'

await queryClient.query({
  queryKey: ['data'],
  queryFn: streamedQuery({
    streamFn: fetchDataInChunks,
  }),
})
```

AsyncIterable에서 데이터를 스트리밍하는 쿼리 함수를 만드는 헬퍼다.

- 데이터는 받은 청크 전체의 배열임
- 첫 청크를 받기 전까지 `'pending'`이고, 그 뒤로 `'success'`가 됨
- 스트림이 끝날 때까지 `fetchStatus`는 `'fetching'`으로 유지됨
- 명시적으로 취소하면 `streamFn`이 `signal`을 읽지 않더라도 더 이상 캐시를 갱신하지 않음
- `streamFn`이 `signal`을 읽지 않으면 마지막 옵저버가 구독을 해제한 뒤에도 스트림이 계속됨
- 옵션: 필수 `streamFn`(AsyncIterable 반환), 선택 `refetchMode`, `reducer`, `initialValue`

### 키와 매칭 유틸리티

| 함수 | 설명 |
| --- | --- |
| `hashKey(queryKey): string` | 쿼리/뮤테이션 키의 기본 해시 함수. 값을 안정적인 해시로 만듦 (v5에서 `hashQueryKey`에서 이름 변경) |
| `matchQuery(filters, query): boolean` | 쿼리가 쿼리 필터와 매칭되는지 |
| `matchMutation(filters, mutation): boolean` | 뮤테이션이 뮤테이션 필터와 매칭되는지 |
| `partialMatchKey(a, b): boolean` | 키 `b`가 키 `a`의 부분(접두) 매칭인지 |
| `replaceEqualDeep(a, b, depth?)` | `b`가 `a`와 깊게 같으면 `a`를 반환하고, 아니면 `b`의 자식 중 깊게 같은 것을 `a`의 것으로 바꿈. JSON 값 사이의 구조적 공유에 사용 |
| `isCancelledError(value): boolean` | 값이 `CancelledError`인지 |
| `shouldThrowError(throwOnError, params): boolean` | `throwOnError` 옵션이 함수면 `params`로 호출하고, boolean이면 그대로 반환 |
| `noop()` | 아무것도 하지 않는 함수. 프리페칭에서 `.catch(noop)`로 에러를 삼킬 때 사용 |

## 주요 타입

> 원문: https://tanstack.com/query/latest/docs/framework/react/reference/index

| 타입 | 설명 |
| --- | --- |
| `QueryKey` | `ReadonlyArray<unknown>`. `Register`로 전역 타입을 바꿀 수 있음 |
| `MutationKey` | 뮤테이션 키 타입. `Register`로 바꿀 수 있음 |
| `QueryFunction` | `(context: QueryFunctionContext) => T \| Promise<T>` |
| `QueryFunctionContext` | `queryKey`, `client`, `signal`, `meta`, 무한 쿼리라면 `pageParam`과 지원 중단된 `direction` |
| `MutationFunction` | `(variables, context: MutationFunctionContext) => Promise<TData>` |
| `QueryStatus` | `'pending' \| 'error' \| 'success'` |
| `FetchStatus` | `'fetching' \| 'paused' \| 'idle'` |
| `MutationStatus` | `'idle' \| 'pending' \| 'success' \| 'error'` |
| `NetworkMode` | `'online' \| 'always' \| 'offlineFirst'` |
| `StaleTime` | `number \| 'static'` 또는 쿼리로 계산하는 함수 |
| `InfiniteData` | `{ pages: TData[]; pageParams: TPageParam[] }` |
| `DefaultError` | 기본 에러 타입. `Register`의 `defaultError`로 바꿀 수 있음 |
| `DataTag` | 쿼리 키에 데이터/에러 타입을 태깅하는 타입. `queryOptions`가 반환하는 키에 붙음 |
| `Register` | `defaultError`, `queryMeta`, `mutationMeta`, `queryKey`, `mutationKey`를 전역 등록하는 보강용 인터페이스 |
| `Updater` | 새 값 또는 `(old) => new` 함수 |
| `NotifyOnChangeProps` | `'all'`, 결과 프로퍼티 이름 배열, 또는 이를 반환하는 함수 |
