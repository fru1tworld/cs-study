# 갈루아/카운터 모드 (Galois/Counter Mode, GCM)

> 원문: https://en.wikipedia.org/wiki/Galois/Counter_Mode

## 개요

갈루아/카운터 모드(GCM)는 대칭 키 블록 암호의 운용 모드다. 고속 통신 채널에서 높은 처리량을 내도록 설계된 인증 암호화(authenticated encryption) 방식으로, 성능 때문에 널리 채택됐으며 특허가 없다.

GCM은 카운터 모드(CTR)의 암호화와 갈루아 모드(Galois mode)의 인증을 결합해 AEAD(Authenticated Encryption with Associated Data)를 제공한다. 인증 전용 변형인 GMAC(Galois Message Authentication Code)도 있으며, 증분 메시지 인증 코드(incremental MAC)로 사용할 수 있다.

GCM과 GMAC은 모두 블록 크기가 128비트인 블록 암호를 사용한다. 가장 일반적으로 사용하는 블록 암호가 AES(Advanced Encryption Standard)이므로, 이 조합을 AES-GCM이라고 부른다.

## 암호화와 인증

암호문을 만드는 과정과 변조 여부를 확인하는 과정은 각각 카운터 모드와 갈루아 모드가 담당한다.

### 카운터 모드 암호화

GCM은 카운터 값을 블록 암호로 암호화해 키스트림 블록을 만들고, 이를 평문 블록과 XOR해 암호문 블록을 얻는다. 다음 블록을 처리할 때는 카운터를 증가시킨다.

이 과정에서는 CBC 모드와 달리 이전 블록의 결과를 다음 블록의 입력으로 사용하지 않는다. 따라서 각 블록을 독립적으로 처리할 수 있어 병렬화가 가능하다.

### 갈루아 모드 인증

- 인증은 유한체 GF(2^128) 상의 산술 연산 기반
  - 1\. 인증 키 H는 블록 암호로 영 블록(all-zero block)을 암호화하여 도출: H = E(K, 0^128)
  - 2\. 암호문 블록과 연관 데이터(AAD) 블록을 GF(2^128) 상의 다항식으로 취급
  - 3\. 이 다항식을 인증 키 H에서 평가(호너 방법 사용) → 인증 태그 계산

## GCM 연산의 상세 동작

### 입력

- 키(K): 대칭 암호화 키
- 초기화 벡터(IV): 고유한 값 (96비트 권장)
- 평문(P): 암호화할 데이터
- 연관 인증 데이터(AAD): 암호화하지 않지만 인증할 추가 데이터

### 처리 과정

- 1\. 인증 키 생성: H = E(K, 0^128)
- 2\. 초기 카운터 블록 생성
  - IV가 96비트인 경우: J₀ = IV || 0³¹ || 1
  - IV가 96비트가 아닌 경우: J₀ = GHASH(H, {}, IV)
- 3\. 암호화: 카운터 값을 증가시키면서 각 평문 블록 암호화
  - CB₁ = inc₃₂(J₀), CB_i = inc₃₂(CB_{i-1})
  - C_i = P_i ⊕ E(K, CB_i)
- 4\. 인증 태그 계산
  - GHASH 함수로 AAD와 암호문에 대한 해시 계산
  - T = GHASH(H, A, C) ⊕ E(K, J₀)

### GHASH 함수

- GHASH: GCM의 인증 구성 요소, 다음과 같이 정의됨

```
GHASH(H, A, C) = X_m+n+1

여기서:
X₀ = 0^128
X_i = (X_{i-1} ⊕ A_i) × H     (i = 1, ..., m, AAD 블록)
X_i = (X_{i-1} ⊕ C_{i-m}) × H  (i = m+1, ..., m+n, 암호문 블록)
X_{m+n+1} = (X_{m+n} ⊕ (len(A) || len(C))) × H
```

- 곱셈(×)은 GF(2^128) 상에서 수행 → 기약 다항식 x^128 + x^7 + x^2 + x + 1 사용

### 출력

- 암호문(C): 암호화된 데이터
- 인증 태그(T): 인증 값 (최대 128비트, 일반적으로 128, 120, 112, 104, 96비트 중 선택)

## 수학적 기반

### 유한체 GF(2^128)

GCM의 인증은 이진 갈루아 체 GF(2^128) 상의 산술에 기반한다. 이 체의 원소는 GF(2) 계수를 가진 127차 이하의 다항식으로 표현하며, 덧셈과 곱셈은 다음과 같이 계산한다.

- 덧셈: 계수별 XOR 연산 (캐리 없음)
- 곱셈: 다항식 곱셈 후 기약 다항식 p(x) = x^128 + x^7 + x^2 + x + 1로 나눈 나머지
  - 이 기약 다항식은 GF(2) 상의 128차 기약 다항식 중 비영(non-zero) 계수의 개수가 가장 적은 오항식(pentanomial)
  - 이 선택 → 효율적인 하드웨어, 소프트웨어 구현 가능

### 캐리 없는 곱셈 (Carry-less Multiplication)

- 최신 프로세서는 GF(2^128) 곱셈을 가속하기 위한 전용 명령어 제공
  - Intel/AMD: PCLMULQDQ 명령어 (CLMUL 명령어 세트)
  - ARM: PMULL/PMULL2 명령어 (ARMv8 Cryptography Extensions)
- 이러한 하드웨어 지원 → GCM의 성능 크게 향상

## GCM 및 GMAC 규격

### NIST 표준화

- NIST SP 800-38D (2007년 11월): GCM의 공식 NIST 권고안 → AES 블록 암호와 함께 사용하는 GCM 명시
- GCM에 대한 원래 제안서: 2004년 David A. McGrew, John Viega 제출

### IV 요구사항

- GCM의 IV에 대한 NIST 규정
  - 특정 키에 대해 각 IV는 고유해야 함
  - 96비트(12바이트) IV 권장 → 96비트 이외의 길이도 허용되나 추가적인 GHASH 연산 필요
  - 결정론적 방법(카운터)과 랜덤 방법 모두 허용되나, 랜덤 방법은 IV의 랜덤 필드가 96비트 이상이어야 함

### 인증 태그 길이

- 권장 태그 길이: 128, 120, 112, 104, 96비트
- 허용되지만 권장하지 않는 태그 길이: 64, 32비트
- 짧은 태그 → 위조 공격에 대한 보안 약화

## 사용 및 채택

- GCM은 다음 프로토콜, 표준에서 광범위하게 사용됨

### 네트워크 프로토콜

- TLS 1.2
  - 표준: RFC 5288
  - 용도: HTTPS 등 전송 계층 보안
- TLS 1.3
  - 표준: RFC 8446
  - 용도: TLS의 최신 버전, AEAD만 지원
- IPsec ESP
  - 표준: RFC 4106
  - 용도: VPN 등 네트워크 계층 보안
- IPsec AH
  - 표준: RFC 4543
  - 용도: GMAC을 이용한 인증 전용
- SSH
  - 표준: RFC 5647
  - 용도: 원격 접속 보안
- WPA3-Enterprise
  - 표준: IEEE 802.11ac
  - 용도: 무선 LAN 보안

### 스토리지 암호화

- IEEE 1619.1-2018
  - 조직: IEEE
  - 용도: 스토리지 데이터 인증 암호화
- ANSI/Fibre Channel Security
  - 조직: INCITS
  - 용도: 파이버 채널 보안

### 정부 및 군용 표준

- NSA Suite B Cryptography: AES-GCM이 기밀(SECRET) 및 일급기밀(TOP SECRET) 등급의 국가 보안 시스템 보호에 승인됨
- CNSS Policy 15: AES-GCM을 NSS(National Security Systems)의 기밀 정보 보호에 사용 승인

### AES-256-GCM의 주요 채택 사례

- Google: HTTPS 및 내부 통신에 기본 암호화 방식으로 사용
- Cloudflare: CDN 서비스의 TLS 기본 암호화 방식
- AWS: KMS 및 다양한 서비스의 봉투 암호화(envelope encryption)에 사용

## 성능

### 하드웨어 가속

하드웨어 가속은 GCM의 암호화와 인증 양쪽에 적용된다. AES-NI(AES New Instructions)는 AES 블록 암호 연산을, CLMUL은 GF(2^128) 곱셈(GHASH)을 가속한다. 두 명령어 세트를 함께 사용하면 소프트웨어 전용 구현보다 수십 배 빠를 수 있다.

### 병렬화

- GCM의 카운터 모드 특성상 여러 블록의 암호화를 동시에 수행 가능
  - 파이프라인 처리: AES-NI의 파이프라인 특성을 활용하여 여러 블록을 동시에 처리
  - SIMD 활용: 벡터 명령어를 사용한 병렬 GHASH 계산

### 처리량 비교 (Intel 최신 프로세서 기준)

- 하드웨어 가속이 있는 경우 AES-256-GCM은 사이클당 약 1바이트(cycle per byte) 수준의 처리량 달성 → 10Gbps 이상의 라인 속도(line rate) 암호화 가능

## 특허 및 설계

- GCM은 명시적으로 특허 없이 설계됨
  - 특허로 보호되는 다른 인증 암호화 모드(예: OCB)와 비교했을 때 GCM의 주요 이점
- GCM의 설계자인 David A. McGrew(Cisco Systems)와 John Viega가 2004년에 이 모드 제안

## 보안

### 강점

- 증명 가능한 보안(provable security): 사용된 블록 암호가 의사랜덤 순열(pseudorandom permutation)을 제공한다는 가정 하에 보안 증명 존재
- 증분 MAC: GMAC은 증분 계산을 지원 → 메시지의 일부가 변경되었을 때 전체를 재계산하지 않고 태그 업데이트 가능

### IV/논스 재사용 문제

- GCM의 보안에서 가장 심각한 위협: IV 재사용
  - 동일한 키에서 IV를 재사용하면 인증 키 H 노출
  - H가 노출되면 공격자가 인증 태그를 위조 가능
  - 키스트림이 동일해지므로 평문의 XOR도 노출됨
  - 이 공격은 실용적(practical) → Joux가 2006년에 시연

### 짧은 태그의 위험

- 태그 길이 t비트에서 태그를 무작위로 추측할 때의 위조 확률은 2^(-t)
- GCM에서는 공격자가 암호문과 AAD의 총 길이에 비례해 이 확률을 높일 수 있음 → 총 n블록이면 약 n/2^t
- 또한 GCM에서는 짧은 태그가 추가적인 취약성을 만듦 → 태그 길이가 128비트 미만이면 GCM의 보안 증명에서 일부 보장 약화
- NIST는 64비트 이하의 태그 사용을 권장하지 않음

### 데이터 크기 제한

- 단일 키-IV 쌍으로 암호화 가능한 데이터의 최대 크기
  - 평문: 최대 2^39 - 256비트 (약 64 GiB)
  - AAD: 최대 2^64비트
- 이 한계 초과 시 보안 증명 불성립

### 키 노출 공격 (Key Commitment)

GCM은 키 커밋먼트(key commitment) 속성을 제공하지 않는다. 즉, 공격자는 같은 암호문과 태그가 서로 다른 키에서 서로 다른 평문으로 복호화되도록 만들 수 있다. 이 속성이 필요한 프로토콜에서는 문제가 될 수 있다.

### Ferguson의 비판

- Niels Ferguson이 2005년에 GCM의 보안 증명에 대해 비판 제기
  - 보안 증명의 바운드가 너무 약해 실용적으로 의미 있는 보안을 보장하지 못함
  - 특히 짧은 태그 길이에서 보안 바운드가 현저히 약화됨
  - 2^32개 이상의 호출이 있을 때 보안 마진이 충분하지 않을 수 있음

## 구현

### 소프트웨어 라이브러리

- 주요 암호화 라이브러리에서 GCM 지원
  - OpenSSL: AES-GCM의 표준 구현, AES-NI 및 CLMUL 가속 지원
  - BoringSSL: Google의 OpenSSL 포크, TLS에서 AES-GCM 우선 사용
  - libsodium: `crypto_aead_aes256gcm_*` API 제공
  - Bouncy Castle: Java/C# 구현
  - wolfSSL: 임베디드 시스템용 구현
  - GnuTLS: AES-GCM 지원
  - NSS: Mozilla의 암호화 라이브러리

### 하드웨어 지원

- Intel AES-NI + CLMUL: Westmere 아키텍처(2010) 이후 지원
- ARM Cryptography Extensions: ARMv8-A 이후 지원
- POWER8: AES 및 GHASH 가속 명령어
- RISC-V Crypto Extensions: Zkn(AES) 및 Zkg(GHASH) 확장

### 최적화 기법

- 고성능 GCM 구현을 위한 주요 최적화 기법
  - 1\. Karatsuba 곱셈: GF(2^128) 곱셈의 부분곱 수를 줄이는 기법
  - 2\. 4비트/8비트 테이블: GHASH 연산을 사전 계산된 테이블로 가속하는 기법
  - 3\. 집계 감소(aggregated reduction): 여러 블록의 감소 연산을 한 번에 수행하는 기법
  - 4\. 파이프라인 인터리빙: AES와 GHASH 연산을 인터리빙하여 파이프라인 지연을 숨기는 기법
