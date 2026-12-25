# chrome.debugger와 Service Worker Keepalive

## 1. 배경

Manifest V3의 [Service Worker Lifecycle](../chrome-extension/01_scripting_and_service_worker.md)은 이벤트 기반으로 SW를 시작하고 종료하는 것이 원칙이다. 하지만 [chrome.debugger](../chrome-extension/02_debugger_and_network.md)로 CDP 세션이 열려 있는 동안 SW가 예고 없이 종료되면, 진행 중인 자동화 작업(네비게이션 대기, 이벤트 리스너)이 끊겨 상태가 어긋날 수 있다. 이 때문에 Chrome은 118부터 활성 디버거 세션이 있는 동안 SW를 살아 있게 유지한다.

## 2. Chrome 118 전후 동작 변화

Chrome 118부터 `chrome.debugger.attach()`로 맺은 활성 디버거 세션은 SW를 살아 있게 유지하므로, 이 API를 쓰는 도중에 SW가 유휴 시간 초과로 종료되지 않는다. 그 이전 버전에서는 디버거 세션만으로 SW가 유지되지 않는다. 세션이 끊긴 뒤에는 일반적인 유휴 종료 규칙이 다시 적용되므로, 다음 수단으로 작업을 이어갈 수 있게 한다.

- `chrome.alarms`로 주기적 웨이크업 등록: SW 종료 후에도 다음 알람에서 재시작 가능
- `chrome.storage.session`에 진행 상태 저장: 재시작 후 상태 복원

## 3. 실무 대응 패턴

자동화나 디버깅용 확장 프로그램을 만들 때는 디버거 세션이 끊기거나 Chrome 118 미만에서 실행되는 경우를 고려해, SW가 재시작되더라도 작업을 이어갈 수 있도록 설계해야 한다.

```javascript
// SW 재시작에도 진행 상태를 복원할 수 있도록 세션 정보를 storage에 기록
async function attachDebugger(tabId) {
  await chrome.debugger.attach({ tabId }, "1.3");
  await chrome.storage.session.set({ debuggingTabId: tabId });
}

// 최상위 스코프의 코드는 SW가 시작될 때마다 실행되므로 여기서 상태를 복원
async function restoreDebugger() {
  const { debuggingTabId } = await chrome.storage.session.get("debuggingTabId");
  if (debuggingTabId) {
    // 세션이 여전히 유효한지 확인 후 필요시 재부착
  }
}
restoreDebugger();
```

- 긴 폴링/대기 루프를 SW 안에서 직접 돌리지 않기: 디버거 세션이 없으면 유휴 판정으로 종료될 수 있음
- 상태를 `chrome.storage.session`에 주기적으로 반영: SW 재시작 후 복원 가능하게 함
- `onDetach` 이벤트 처리: 디버거 세션이 예기치 않게 끊긴 경우를 감지하고 재연결 로직 실행

## 4. 브라우저 자동화 도구(예: chrome-devtools-mcp)에 대한 함의

[chrome-devtools-mcp](./06_chrome-devtools-mcp.md)처럼 확장 프로그램이 아닌 별도 프로세스(Node.js 등)에서 `--remote-debugging-port`로 브라우저에 직접 연결하는 도구는 이 SW keepalive 이슈의 영향을 받지 않는다. 이 문제는 "확장 프로그램 내부에서 `chrome.debugger` API로 자기 자신의 SW를 디버깅하는 경우"에 국한된다.

## 참고 자료

- [Service Worker Lifecycle](../chrome-extension/01_scripting_and_service_worker.md)
- [chrome.debugger API](../chrome-extension/02_debugger_and_network.md)
- [chrome-devtools-mcp](./06_chrome-devtools-mcp.md)
