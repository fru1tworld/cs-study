# OAuth 2.0 Mutual-TLS Client Authentication and Certificate-Bound Access Tokens

## RFC 8705 - OAuth 2.0 Mutual-TLS Client Authentication and Certificate-Bound Access Tokens

> 발행일: 2020년 2월
> 상태: Proposed Standard

### 1. 개요

[RFC 6749 OAuth2](./1_oauth2_core.md)의 기본 클라이언트 인증은 `client_secret` 같은 공유 비밀에 의존하고, [RFC 6750](./1_oauth2_core.md)의 Bearer 토큰은 "가진 사람이 곧 주인"이라서 유출되면 누구나 쓸 수 있다. RFC 8705는 이 두 약점을 X.509 클라이언트 인증서를 쓰는 상호 TLS(mutual TLS, mTLS)로 보완한다.

이 문서가 정의하는 메커니즘은 두 가지다.

- mTLS 클라이언트 인증: 클라이언트가 공유 비밀 대신 TLS 핸드셰이크에서 제시한 인증서로 인가 서버에 자신을 인증
- 인증서 바인딩 토큰(Certificate-Bound Access Token): 인가 서버가 발급한 액세스 토큰을 클라이언트 인증서에 묶어, 해당 인증서의 개인키를 가진 쪽만 토큰을 쓸 수 있게 함

두 메커니즘은 서로 보완적이지만 독립적이어서 하나만 따로 도입해도 된다. 인증서 바인딩 토큰은 Bearer 토큰과 달리 소유 증명(proof-of-possession, PoP), key confirmation, holder-of-key 토큰에 해당한다.

#### 용어: mutual TLS

일반 TLS에서는 서버만 인증서로 자신을 증명한다. mutual TLS에서는 클라이언트도 핸드셰이크 중 `Certificate`와 `CertificateVerify` 메시지를 보내 자신의 X.509 인증서와 대응 개인키 소유를 증명한다. 서버는 `CertificateVerify`와 `Finished` 메시지를 검증한다([RFC 8446 TLS 1.3](../Network/Transport/RFC8446-TLS1.3.md), RFC 5246 TLS 1.2).

---

### 2. 전체 흐름

```
+--------+                                     +---------------+
|        |>--(A)-- mTLS + 토큰 요청 ---------->| Authorization |
|        |         (client_id, grant)          |     Server    |
|        |<--(A)-- 인증서에 바인딩된 토큰 -----|               |
|        |         cnf.x5t#S256 = 인증서 해시  +---------------+
|        |                                             ^
| Client |                                             | (C) 인트로스펙션
|        |                                             |     (선택)
|        |                                             v
|        |>--(B)-- mTLS(같은 인증서) --------->+---------------+
|        |         + Access Token              |   Protected   |
|        |<--(B)-- 리소스 응답 ----------------|    Resource   |
+--------+                                     +---------------+
```

- (A): 클라이언트가 mTLS 연결로 토큰 엔드포인트에 요청 → 인가 서버가 인증서로 클라이언트를 인증하고, 인증서 해시를 담은 토큰 발급
- (B): 클라이언트가 같은 인증서로 mTLS 연결을 맺고 리소스 서버에 토큰 제시
- (C): 리소스 서버가 토큰 안의(JWT) 또는 인트로스펙션 응답의 인증서 해시와 TLS 계층에서 받은 인증서 해시를 비교 → 불일치 시 거부

---

### 3. mTLS 클라이언트 인증 (2절)

RFC 6749 2.3절(클라이언트 인증)의 확장으로 두 가지 방식을 정의한다. 어떤 클라이언트에 mTLS를 요구할지는 인가 서버의 정책/설정으로 결정한다.

#### 3.1 공통 규칙

- 클라이언트와 인가 서버 사이 TLS 연결은 반드시 클라이언트 인증서 기반 mTLS로 수립돼야 함(MUST)
- 클라이언트는 모든 요청에 `client_id` 파라미터를 포함해야 함(MUST) → 인가 서버는 인증서 내용과 무관하게 클라이언트를 찾고, 등록된 기대값과 인증서를 비교
- 인증서가 없거나 기대값과 다르면 RFC 6749 5.2절의 `invalid_client` 에러 반환
- 토큰 엔드포인트뿐 아니라 인트로스펙션(RFC 7662), 폐기(RFC 7009), CIBA 백채널 인증 엔드포인트 등 클라이언트 인증을 쓰는 다른 엔드포인트에도 적용 가능

```http
POST /token HTTP/1.1
Host: mtls.example.com
Content-Type: application/x-www-form-urlencoded

grant_type=authorization_code
&code=SplxlOBeZQQYbYS6WxSbIA
&redirect_uri=https%3A%2F%2Fclient.example.com%2Fcb
&client_id=s6BhdRkqt3
```

`client_secret`이나 `Authorization: Basic` 헤더 없이, TLS 계층의 클라이언트 인증서가 자격 증명 역할을 한다.

#### 3.2 PKI 방식: `tls_client_auth`

전통적인 X.509 인증 방식이다.

- 신뢰하는 CA까지 인증서 체인 검증(RFC 5280)
- 인증서의 subject DN 또는 SAN 중 하나만 클라이언트별로 등록하고, 인증서 값과 일치하면 인증 성공
- DN 비교 시 RFC 4517의 `distinguishedNameMatch` 같은 예측 가능한 비교 규칙 필요
- 폐기 확인(CRL/OCSP) 여부와 방법은 인가 서버 재량
- 신뢰하는 CA에서 같은 subject로 새 인증서를 받으면, 인가 서버 쪽 설정 변경 없이 인증서 교체 가능

클라이언트 등록 메타데이터(RFC 7591): 아래 중 정확히 하나만 사용(MUST)

- `tls_client_auth_subject_dn`: 기대하는 subject DN 문자열(RFC 4514 표기)
- `tls_client_auth_san_dns`: 기대하는 dNSName SAN 값
- `tls_client_auth_san_uri`: 기대하는 uniformResourceIdentifier SAN 값
- `tls_client_auth_san_ip`: 기대하는 iPAddress SAN 값, IPv4 점 표기/IPv6 콜론 표기([RFC 5952](../Network/Internet/2_ipv6.md)), 비교는 바이너리 형태로 수행
- `tls_client_auth_san_email`: 기대하는 rfc822Name SAN 값

```json
{
  "client_id": "s6BhdRkqt3",
  "token_endpoint_auth_method": "tls_client_auth",
  "tls_client_auth_subject_dn": "CN=client.example.com,O=Example Corp,C=KR"
}
```

#### 3.3 자체 서명 인증서 방식: `self_signed_tls_client_auth`

PKI를 운영하지 않고도 mTLS를 쓰기 위한 방식이다.

- 클라이언트가 자기 인증서를 `jwks`(JWK Set 직접 등록) 또는 `jwks_uri`(JWK Set URL)로 미리 등록
- 인증서는 각 JWK의 `x5c` 파라미터로 표현
- 서버는 인증서 체인을 검증하지 않음 → 핸드셰이크에서 받은 인증서가 등록된 인증서 중 하나와 일치하면 인증 성공
- `jwks_uri`를 쓰면 인가 서버 설정 변경 없이 인증서 교체 가능
- 참고: JWK의 공개키 멤버(RSA의 `n`/`e`, EC의 `x`/`y`)는 RFC 7518상 필수라서 여기서 쓰지 않더라도 포함되며, `x5c` 첫 인증서의 키와 일치해야 함(RFC 7517 4.7절)

#### 3.4 두 방식 비교

| 구분 | `tls_client_auth` (PKI) | `self_signed_tls_client_auth` |
|---|---|---|
| 체인 검증 | 신뢰 CA까지 검증 | 하지 않음 |
| 클라이언트 식별 | subject DN 또는 SAN 하나 | 등록된 인증서 자체와 일치 |
| 등록 메타데이터 | `tls_client_auth_*` 중 하나 | `jwks` 또는 `jwks_uri` |
| 인증서 교체 | 같은 subject로 재발급 | `jwks_uri` 갱신 |
| 운영 전제 | CA/PKI 필요 | PKI 불필요 |

---

### 4. 인증서 바인딩 액세스 토큰 (3절)

토큰 엔드포인트에서 mTLS가 사용되면 인가 서버는 발급하는 액세스 토큰을 해당 클라이언트 인증서에 바인딩할 수 있다. 바인딩을 클라이언트 인증 방식과 분리했기 때문에, 리소스 접근 시 mTLS는 순수하게 소유 증명 수단으로만 쓰인다.

#### 4.1 리소스 서버 측 규칙

- 클라이언트는 토큰 엔드포인트에서 사용한 것과 같은 인증서로 mTLS 연결을 맺고 리소스를 요청해야 함(MUST)
- 리소스 서버는 TLS 계층에서 클라이언트 인증서를 얻어 토큰에 연결된 인증서와 일치하는지 검증해야 함(MUST)
- 불일치 시 HTTP 401 + `invalid_token` 에러로 거부(MUST, RFC 6750 형식)
- 액세스 토큰은 TLS 관점에서 핸드셰이크 이후의 Application Data → 토큰을 보고 mTLS 요청 여부를 결정할 수 없음
- 따라서 리소스 서버는 mTLS 사용 여부를 미리 알고 있어야 함 → 모든 리소스에 mTLS를 요구하거나, mTLS 리소스를 별도 호스트/포트로 분리하는 구성이 일반적
- TLS 1.2 재협상, TLS 1.3 post-handshake 인증은 이 문서에서 다루지 않음

#### 4.2 JWT 표현: `cnf` + `x5t#S256` (3.1절)

액세스 토큰이 [JWT](./4_jwt.md)이면 인증서 해시를 RFC 7800의 `cnf`(confirmation) 클레임 안에 `x5t#S256` 멤버로 표현해야 함(SHOULD).

- 값: X.509 인증서 DER 인코딩의 SHA-256 해시를 base64url 인코딩한 문자열
- 끝의 패딩 `=` 제거(MUST), 줄바꿈·공백 등 추가 문자 금지(MUST NOT)

```json
{
  "iss": "https://server.example.com",
  "sub": "ty.webb@example.com",
  "exp": 1493726400,
  "nbf": 1493722800,
  "cnf": {
    "x5t#S256": "bwcK0esc3ACC3DB2Y5_lESsXE8o9ltc05O89jdN-dg2"
  }
}
```

해시 계산 예시:

```bash
openssl x509 -in client.pem -outform DER \
  | openssl dgst -sha256 -binary \
  | base64 | tr '+/' '-_' | tr -d '='
```

#### 4.3 토큰 인트로스펙션 표현 (3.2절)

불투명(opaque) 토큰이면 리소스 서버가 [RFC 7662](https://www.rfc-editor.org/rfc/rfc7662) 인트로스펙션으로 같은 정보를 받는다. 응답 JSON 최상위에 `cnf.x5t#S256`이 포함되고, 리소스 서버는 이 값과 mTLS 인증서 해시를 비교해 다르면 거부한다.

```http
HTTP/1.1 200 OK
Content-Type: application/json

{
  "active": true,
  "iss": "https://server.example.com",
  "sub": "ty.webb@example.com",
  "exp": 1493726400,
  "nbf": 1493722800,
  "cnf": {
    "x5t#S256": "bwcK0esc3ACC3DB2Y5_lESsXE8o9ltc05O89jdN-dg2"
  }
}
```

#### 4.4 메타데이터 (3.3, 3.4절)

- 인가 서버 메타데이터(RFC 8414) `tls_client_certificate_bound_access_tokens`: 인증서 바인딩 토큰 발급 지원 여부, boolean, 기본값 `false`
- 클라이언트 등록 메타데이터(RFC 7591) `tls_client_certificate_bound_access_tokens`: 클라이언트가 인증서 바인딩 토큰을 쓰려는 의도, boolean, 기본값 `false`
- 바인딩을 원한다고 등록한 클라이언트가 mTLS 없이 토큰을 요청하면, 에러를 낼지 바인딩되지 않은 토큰을 줄지는 인가 서버 재량

---

### 5. 공개 클라이언트와 인증서 바인딩 토큰 (4절)

mTLS 클라이언트 인증과 인증서 바인딩 토큰은 독립적이므로, 자격 증명이 없는 공개 클라이언트(public client)도 바인딩 토큰을 쓸 수 있다.

- 각 클라이언트 인스턴스가 자체 서명 인증서를 만들어 인가 서버와 리소스 서버 모두에 mTLS로 제시
- 인가 서버는 자체 서명 방식처럼 CA 검증을 하지 않도록 TLS를 설정
- OAuth 계층에서 클라이언트를 인증하는 데는 쓰지 않고, 개인키 소유가 증명된 인증서에 토큰만 바인딩
- 리프레시 토큰도 같은 인증서에 바인딩하고 갱신 시 확인해야 함(SHOULD), 구현 방식은 인가 서버 재량

---

### 6. mTLS 엔드포인트 별칭 (5절)

TLS 서버가 클라이언트 인증서를 요청하면, 특히 브라우저는 사용자에게 인증서 선택 창을 띄우는 등 원치 않는 동작을 한다. mTLS 클라이언트와 일반 클라이언트를 함께 지원하는 인가 서버는 mTLS 전용 엔드포인트를 분리할 수 있다(MAY).

- 인가 서버 메타데이터 `mtls_endpoint_aliases`: `token_endpoint`, `revocation_endpoint`, `introspection_endpoint` 등의 mTLS 전용 대체 URL을 담은 JSON 객체
- mTLS를 쓰려는 클라이언트는 별칭이 있으면 최상위 엔드포인트보다 별칭을 우선 사용해야 함(MUST)
- 별칭에 없는 엔드포인트는 최상위 URL 사용
- 클라이언트가 직접 호출하지 않는 엔드포인트(예: `authorization_endpoint`)가 별칭에 있으면 의미가 없으므로 무시(SHOULD)
- 별도 호스트를 쓰면 TLS SNI(`server_name`, RFC 6066)나 실제 분리된 호스트로 TLS 동작을 다르게 설정 가능

```json
{
  "issuer": "https://server.example.com",
  "authorization_endpoint": "https://server.example.com/authz",
  "token_endpoint": "https://server.example.com/token",
  "introspection_endpoint": "https://server.example.com/introspect",
  "revocation_endpoint": "https://server.example.com/revo",
  "jwks_uri": "https://server.example.com/jwks",
  "token_endpoint_auth_methods_supported":
    ["tls_client_auth", "client_secret_basic", "none"],
  "tls_client_certificate_bound_access_tokens": true,
  "mtls_endpoint_aliases": {
    "token_endpoint": "https://mtls.example.com/token",
    "revocation_endpoint": "https://mtls.example.com/revo",
    "introspection_endpoint": "https://mtls.example.com/introspect"
  }
}
```

---

### 7. 구현 고려사항 (6절)

#### 7.1 인가 서버

- mTLS와 다른 인증 방식/공개 클라이언트를 함께 지원하면 클라이언트 인증서를 선택 사항으로 설정(인증서를 요청하되 없어도 핸드셰이크 계속)
- 자체 서명 방식만 지원하면 CA 서명 검증을 하지 않도록 TLS 설정
- 개인키 소유가 증명된 인증서에 대해서만 바인딩 토큰 발급
- 클라이언트 인증이 필요한 엔드포인트를 별도 호스트/포트로 분리해 인가 엔드포인트 등 다른 엔드포인트의 TLS 동작에 영향이 가지 않게 할 수 있음

#### 7.2 리소스 서버

- 리소스 서버는 클라이언트를 직접 인증하지 않고 토큰으로 인가 판단 → mTLS는 순수 소유 증명 수단
- 따라서 어떤 방식이든 클라이언트 인증서의 신뢰 체인을 검증할 필요가 없음 → CA 서명 검증 없이 TLS 설정 가능

#### 7.3 인증서 만료와 바인딩 토큰

- 클라이언트가 인증서를 교체하면 기존 바인딩 토큰은 사용할 수 없음
- 토큰 만료와 같은 방식으로 처리: 리프레시 토큰 등으로 새 토큰을 받고 요청 재시도

#### 7.4 Implicit Grant 미지원

- 바인딩은 토큰 엔드포인트로의 TLS 연결 기준 → 인가 엔드포인트에서 바로 토큰을 주는 Implicit Grant는 범위 밖
- 브라우저에서 클라이언트 인증서를 쓰는 것은 운영·사용성 문제가 큼
- Authorization Code, Refresh Token처럼 클라이언트가 토큰 엔드포인트를 직접 호출하는 Grant 사용 권장

#### 7.5 TLS 종료(Termination)

- 로드 밸런서, 리버스 프록시 등 중간 장비에서 TLS를 종료해도 됨(MAY)
- 이때 클라이언트 인증서 정보를 애플리케이션 서버로 안전하게 전달하는 방법은 이 문서 범위 밖
- 실무에서는 `X-Client-Cert`, `X-SSL-Client-Cert` 같은 헤더로 전달하는 경우가 많음 → 외부에서 같은 헤더를 주입하지 못하도록 프록시가 반드시 덮어써야 함

---

### 8. 보안 고려사항 (7절)

- 리프레시 토큰: RFC 6749는 리프레시 토큰을 발급 대상 클라이언트에 바인딩하고 기밀 클라이언트가 인증하도록 요구 → mTLS 인증 클라이언트의 리프레시 토큰은 `client_id`와 인증서 기반 인증을 통해 간접적으로 인증서에 바인딩됨
- 인증서 해시: SHA-256의 제2역상 저항성(second-preimage resistance)에 의존. 다른 해시가 필요해지면 `cnf`용 새 멤버를 정의해 IANA "JWT Confirmation Methods" 레지스트리에 등록
- TLS 버전: 인증서 기반 클라이언트 인증을 지원하는 모든 TLS 버전에 적용 가능, 일반 권고는 BCP 195 참고. 신뢰할 CA 선정은 범위 밖
- 인증서 위조(spoofing): PKI 방식에서 공격자가 인가 서버가 신뢰하는 다른 CA로부터 같은 subject의 인증서를 받아 클라이언트를 사칭할 수 있음 → 발급 정책이 보안 요구를 만족하는 소수의 CA만 신뢰 앵커로 허용(SHOULD)
- X.509 파싱/검증 복잡성: 기본/확장 키 용도, 유효 기간, critical 확장, ASN.1 문자열 내 NUL 바이트, 비정규 subject 표현, 와일드카드, 재귀적 체인 검증, 폐기 확인 등이 복잡함 → 검증된 X.509 라이브러리를 사용하고(SHOULD) 직접 구현하지 말 것(SHOULD NOT)

---

### 9. 프라이버시 고려사항 (8절)

- TLS 1.3 이전 버전은 핸드셰이크에서 클라이언트 인증서를 평문으로 전송 → 제3자가 클라이언트 활동을 추적·연관 분석 가능
- 다수 사용자를 대신하는 서버형 클라이언트는 문제가 작지만, 모바일 네이티브 앱처럼 한 사용자를 대신하는 클라이언트는 가능하면 TLS 1.3을 사용

---

### 10. IANA 등록 (9절)

| 레지스트리 | 등록 값 |
|---|---|
| JWT Confirmation Methods | `x5t#S256` |
| OAuth Authorization Server Metadata | `tls_client_certificate_bound_access_tokens`, `mtls_endpoint_aliases` |
| OAuth Token Endpoint Authentication Methods | `tls_client_auth`, `self_signed_tls_client_auth` |
| OAuth Token Introspection Response | `cnf` |
| OAuth Dynamic Client Registration Metadata | `tls_client_certificate_bound_access_tokens`, `tls_client_auth_subject_dn`, `tls_client_auth_san_dns`, `tls_client_auth_san_uri`, `tls_client_auth_san_ip`, `tls_client_auth_san_email` |

---

### 11. 관련 방식과의 관계

- Token Binding(부록 B): 원래 토큰을 TLS 계층에 바인딩하는 일반 메커니즘으로 기대됐지만 브라우저 지원이 사라지며 사실상 쓰이지 않음. mTLS는 이미 널리 지원돼 당장 쓸 수 있는 대안
- DPoP(RFC 9449): 애플리케이션 계층에서 JWT 서명으로 소유를 증명하는 방식. TLS 종료 구조나 브라우저 환경처럼 mTLS가 어려운 곳에 적합
- [RFC 9700 OAuth 2.0 Security BCP](./2_oauth2_security.md): 토큰 재사용 방지를 위해 mTLS나 DPoP 같은 sender-constrained 토큰 사용을 권장
- FAPI(Financial-grade API): 오픈뱅킹 등 고보안 API 프로파일에서 mTLS 인증서 바인딩 토큰을 핵심 요구사항으로 채택

---

### 12. 요약

- mTLS 클라이언트 인증: 공유 비밀 대신 TLS 클라이언트 인증서로 인가 서버에 인증
  - `tls_client_auth`: CA 체인 검증 + subject DN/SAN 일치
  - `self_signed_tls_client_auth`: 체인 검증 없이 등록된 인증서(`jwks`/`jwks_uri`)와 일치
- 인증서 바인딩 토큰: `cnf.x5t#S256`(인증서 DER의 SHA-256 해시)로 토큰을 인증서에 묶음 → 토큰이 유출돼도 개인키 없이는 사용 불가
- 리소스 서버는 TLS 계층 인증서 해시와 토큰의 해시를 비교, 불일치 시 401 `invalid_token`
- 두 메커니즘은 독립적 → 공개 클라이언트도 자체 서명 인증서로 바인딩 토큰 사용 가능
- `mtls_endpoint_aliases`로 mTLS 전용 엔드포인트를 분리해 일반 클라이언트(브라우저) 영향 최소화

---

### 참고 자료

- [RFC 8705 원문](https://www.rfc-editor.org/rfc/rfc8705)
- [RFC 6749 OAuth2](./1_oauth2_core.md)
- [RFC 7519 JWT](./4_jwt.md)
- [RFC 8446 TLS 1.3](../Network/Transport/RFC8446-TLS1.3.md)
- [RFC 7800 Proof-of-Possession Key Semantics for JWTs](https://www.rfc-editor.org/rfc/rfc7800)
- [RFC 7662 OAuth 2.0 Token Introspection](https://www.rfc-editor.org/rfc/rfc7662)
- [RFC 9449 DPoP](https://www.rfc-editor.org/rfc/rfc9449)
