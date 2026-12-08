# 게이트웨이와 분산 쿼리 실행

## 여러 서비스를 하나의 API로 제공하기

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway.html

Caliban Gateway는 여러 서비스를 하나의 GraphQL 엔드포인트로 제공한다. Scala에서 서비스를 등록해 조합하려면 `Gateway.compose`, 이미 만들어진 슈퍼그래프(supergraph)를 읽으려면 `Gateway.fromSupergraph`를 사용한다. 조합한 API는 QuickAdapter로 제공할 수 있다.

## 서브그래프 등록하기(Subgraphs)

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway/subgraphs.html

### 1. 서비스의 스키마 가져오기

일반 서비스는 `Subgraph.graphql`로 등록한다. 기본적으로 인트로스펙션(introspection)으로 스키마를 읽으며 SDL을 직접 지정할 수도 있다. 페더레이션 서비스는 `Subgraph.federation`으로 등록하면 게이트웨이가 `_service`에서 스키마를 가져온다. 각 서브그래프의 이름은 서로 달라야 한다.

```scala
import caliban.gateway.{Gateway, Subgraph}
import zio.http.*

val catalog = Subgraph.federation("catalog", url"http://catalog:8080/graphql")
val reviews = Subgraph.federation("reviews", url"http://reviews:8080/graphql")
val gateway = Gateway.compose(catalog, reviews)
```

## 쿼리 계획 읽기(Query Planning)

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway/planning.html

### 1. 서비스 호출 순서와 숨은 키 필드

클라이언트가 책의 제목과 리뷰를 함께 요청했다고 하자. 게이트웨이는 상품 서비스에서 제목과 ISBN을 읽고, ISBN으로 리뷰 서비스에 해당 책의 리뷰를 요청한다. ISBN은 후속 조회에 필요하므로 내부 요청에 포함되지만 클라이언트가 선택한 필드만 최종 응답에 나타난다.

`interpreter.explain`에 쿼리를 전달하면 실제로 서비스를 호출하기 전에 계획을 볼 수 있다. 계획에는 호출 대상, 응답에서 결과가 들어갈 위치, 선행 호출과 키가 표시된다. 일반 GraphQL 서비스끼리 객체를 연결할 때는 `Lookup`으로 어떤 키를 어느 조회 필드에 넘길지 지정한다.

## 구독 이벤트 전달하기(Subscriptions)

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway/subscriptions.html

구독 루트 필드마다 이벤트를 발행하는 서브그래프 하나가 있어야 한다. 게이트웨이는 각 이벤트에 다른 서비스의 필드를 채워 원래 순서대로 전달한다. QuickAdapter에서 WebSocket을 사용하려면 `webSocketPath`를 지정한다. SSE로 구독하는 클라이언트는 HTTP 경로에 POST 요청을 보내고 `Accept` 헤더에 `text/event-stream`을 포함한다.

## 요청 단계에 훅 연결하기(Hooks)

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway/hooks.html

`PhaseHooks`를 사용하면 실행 전 권한을 검사하거나 개별 서브그래프 호출 결과를 기록할 수 있다. `gateway.withPhaseHooks`로 등록한 진입 핸들러는 등록 순서대로, 종료 핸들러는 역순으로 실행된다. 전체 요청 지연을 측정하려면 `operation`, 어느 원격 서비스가 느린지 보려면 `subgraphCall` 단계를 관찰한다.

## 원격 호출 설정하기(Configuration)

> 원본: https://ghostdogpr.github.io/caliban/docs/gateway/configuration.html

`RemoteGraphQLConfig`는 개별 서비스의 스키마 취득과 요청 실행 설정을 구분한다. 실행 재시도는 기본적으로 꺼져 있다. 활성화하면 조회 중 전송 오류나 HTTP 502, 503, 504가 발생했을 때 재시도할 수 있다. 변경 작업(mutation)은 재시도 대상에서 제외된다. 실행 타임아웃에는 최초 호출과 재시도 사이의 대기 시간도 포함된다.
