# Chrome 확장 프로그램: 권한(Permissions) 목록 개요

## 1. 개요

Chrome 확장 프로그램은 `manifest.json`의 `permissions`, `host_permissions`, `optional_permissions`에 필요한 브라우저 API와 사이트 접근 권한을 선언한다. 요청한 권한은 스토어 설치 화면과 `chrome://extensions`의 상세 정보에 표시되며, 심사에서도 최소 권한 원칙(least privilege)을 지키는지 검토한다.

## 2. 권한 분류

- API 권한(`permissions`)
  - 예시: `"storage"`, `"tabs"`, `"scripting"`, `"debugger"`, `"alarms"`, `"notifications"`
  - 특징: 특정 `chrome.*` 네임스페이스 API 사용 허가
- 호스트 권한(`host_permissions`)
  - 예시: `"https://*.example.com/*"`, `"<all_urls>"`
  - 특징: 지정 출처에 대한 Content Script 실행/네트워크 요청 허가
- 선택적 권한(`optional_permissions`)
  - 예시: 설치 시점이 아니라 런타임에 `chrome.permissions.request()`로 요청
  - 특징: 필요한 시점에만 사용자 동의를 받아 초기 설치 시 권한 부담을 줄임

## 3. 민감도가 높은 대표 권한

- `<all_urls>`: 위험도 매우 높음 → 모든 사이트의 콘텐츠 읽기/조작 가능
- `"debugger"`: 위험도 매우 높음 → CDP 전체 접근으로 사실상 브라우저 원격 제어 수준
- `"tabs"`: 위험도 중간 → 열려 있는 탭의 URL/제목 등 메타데이터 접근
- `"webRequest"`: 위험도 높음 → 호스트 권한이 있는 사이트의 네트워크 요청 관찰 가능 (Manifest V3에서도 사용 가능, 요청을 차단하는 `"webRequestBlocking"`은 정책으로 설치된 확장에만 허용)
- `"clipboardRead"` / `"clipboardWrite"`: 위험도 중간~높음 → 클립보드 내용 접근
- `"management"`: 위험도 높음 → 다른 확장 프로그램의 설치/활성화 상태 제어
- `"identity"`: 위험도 중간 → OAuth 로그인 플로우 개입

## 4. 권한 요청이 심사와 사용자 신뢰에 미치는 영향

- 광범위한 `host_permissions`: 스토어 심사 시 "왜 모든 사이트 접근이 필요한지" 소명을 요구받는 경우가 많음
- `activeTab` 대안: 사용자가 명시적으로 아이콘을 클릭한 탭에만 임시 권한을 부여받아, 광범위한 `host_permissions` 없이 동작 가능([scripting API](../chrome-extension/01_scripting_and_service_worker.md) 참고)
- 선택적 권한 분리: 핵심 기능에는 필요 최소 권한만 필수로 요청하고, 부가 기능(고급 설정 등)은 `optional_permissions`로 런타임에 요청
- 권한 변경 시 재승인: 업데이트로 권한이 추가되면 사용자가 다시 승인해야 하는 경우가 있어, 불필요한 권한 확장은 사용자 이탈로 이어짐

## 5. `chrome.permissions` API로 런타임 요청

다음 예제는 사용자가 고급 기능을 켜는 버튼을 클릭했을 때 권한을 요청한다. 사용자가 승인한 경우에만 다운로드 기능을 활성화한다.

```javascript
// 선택적 권한을 필요한 시점에만 요청
document.getElementById("enableAdvanced").addEventListener("click", async () => {
  const granted = await chrome.permissions.request({
    permissions: ["downloads"],
    origins: ["https://files.example.com/*"],
  });
  if (granted) enableDownloadFeature();
});
```

## 참고 자료

- [Chrome Extensions 권한 문서 (공식)](https://developer.chrome.com/docs/extensions/reference/permissions-list)
- [scripting API](../chrome-extension/01_scripting_and_service_worker.md)
- [debugger API](../chrome-extension/02_debugger_and_network.md)
