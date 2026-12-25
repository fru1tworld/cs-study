# Kafka를 이용한 에이전트 간 비동기 통신

## 실시간 금융 사기 탐지와 대응

> **원문:** [Confluent: The Real-Time Backbone for Agentic Systems](https://www.confluent.io/blog/real-time-agentic-ai-google-cloud/)
>
> **저자:** Dustin Shammo (시니어 솔루션 엔지니어 - Google Cloud 파트너십, Confluent), Merlin Yamssi (생성형 AI 리드, Google)
>
> **게시일:** 2025년 10월 16일

---

거래를 실시간으로 감시하는 에이전트가 고객 이력 조회와 계정 잠금까지 맡으면, 조사에 시간이 걸리는 동안 다음 거래를 확인하기 어렵습니다. 이 사례에서는 탐지, 조사, 대응을 서로 다른 에이전트에 맡기고 두 개의 Kafka 토픽으로 작업을 전달합니다.

### 에이전트와 외부 도구의 역할

- **A2A(Agent-to-Agent)** 는 에이전트가 다른 에이전트에 작업을 맡기고 정보를 주고받는 프로토콜입니다. 거래 모니터가 조사 에이전트에 의심 거래를 넘기는 과정이 그 예입니다.
- **MCP(Model Context Protocol)** 는 에이전트가 외부 도구와 데이터에 접근하는 방식을 정의합니다. 조사 에이전트는 도구를 호출해 CRM의 고객 이력과 사기 기록을 조회합니다.

이 사례의 MCP/A2A 프록시는 레지스트리에서 에이전트와 도구를 찾고, 요청을 Kafka 토픽에 게시할 메시지로 변환합니다. 기존 마이크로서비스나 Flink 작업도 프록시를 통해 도구나 에이전트로 제공할 수 있습니다. Kafka는 이 구성에서 메시지 전달을 담당합니다.

### 거래 이벤트 처리 흐름

커넥터가 여러 시스템의 거래 데이터를 Kafka로 전송합니다. 데이터의 출처와 변환 이력을 기록하면 나중에 어떤 정보로 거래를 판정했는지 추적할 수 있습니다.

| 단계 | 처리 | 결과 |
|---|---|---|
| 탐지 | Google ADK로 구현한 모니터가 거래 스트림을 읽고 Flink SQL로 의심 패턴을 찾습니다. | `fraud-alerts` 토픽에 조사 요청을 보냅니다. |
| 조사 | LangGraph로 구현한 에이전트가 조사 요청을 읽고 고객 이력과 알려진 사기 기록을 대조합니다. | 사기로 확인한 경우에만 `remediation-tasks` 토픽에 계정 잠금을 요청합니다. |
| 대응 | 대응 에이전트가 잠금 요청을 읽고 은행의 계정 관리 시스템을 호출합니다. | 해당 계정을 잠급니다. |

원문에서 예로 든 두 작업의 내용을 간략히 표현하면 다음과 같습니다.

```text
fraud-alerts       {"task_id": "123", "request": "Investigate suspicious transaction for user X"}
remediation-tasks  {"task_id": "456", "request": "Block account for user X immediately"}
```

### 처리를 분리한 효과

거래 모니터는 경고를 발행한 뒤 조사 결과를 기다리지 않고 다음 거래를 읽을 수 있습니다. 조사 요청이 쌓이면 해당 토픽을 읽는 조사 에이전트의 처리 용량을 따로 늘릴 수 있습니다. Kafka가 메시지를 보관하는 동안에는 각 단계의 요청을 다시 읽어 처리 경로를 조사할 수도 있습니다.

---

*Apache(R), Apache Kafka(R), Kafka(R), Apache Flink(R), Flink(R)는 Apache Software Foundation의 등록 상표입니다. 이러한 마크의 사용이 Apache Software Foundation의 보증을 의미하지 않습니다.*
