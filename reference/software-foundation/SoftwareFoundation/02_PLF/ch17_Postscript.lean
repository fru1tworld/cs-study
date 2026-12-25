import SoftwareFoundation.«02_PLF».ch08_StlcProp

/-!
# 맺음말

끝까지 온 것을 축하한다!

## 돌아보기

《논리적 기초》의 처음부터 지금까지 어떤 내용을 배웠는지 돌아보자.

- 함수형 프로그래밍
  - 선언적 프로그래밍 방식. 가변 배열이나 포인터 구조에서 반복문을 돌리는 대신 불변 자료구조에 재귀를 적용한다.
  - 고차 함수
  - 다형성

- 소프트웨어 공학의 수학적 기초인 논리

  ```
         logic                        calculus
  --------------------   ~   ----------------------------
  software engineering       mechanical/civil engineering
  ```

  논리와 소프트웨어 공학의 관계는 미적분과 기계·토목 공학의 관계와 같다.

  - 귀납적으로 정의한 집합과 관계
  - 귀납 증명
  - 증명 객체

- 프로그래밍 언어이기도 한 증명 보조기 Lean
  - 함수형 핵심 언어
  - 기본 전술
  - 자동화

- 프로그래밍 언어의 기초
  - 다음 대상을 엄밀하게 명시하는 표기법과 정의 기법
    - 추상 구문
    - 연산 의미론
      - 큰 단계 의미론
      - 작은 단계 의미론
    - 타입 체계
  - 프로그램 동치
  - 호어 논리
  - 타입 체계의 기초 메타이론
    - 진행성과 타입 보존
  - 부분 타입 이론

예를 들어 `Stlc.progress`는 빈 문맥에서 타입을 가진 항이 값이거나 한 걸음 평가될 수 있다는 정리다.
`Stlc.preservation`은 평가 전의 타입이 한 걸음 뒤에도 유지된다는 정리다. 아래 명령에서 두 정리의 가정과 결론을 비교할
수 있다.
-/

#check Stlc.progress
#check Stlc.preservation

/-!
## 실제 활용 사례

지금까지 배운 주제는 연구와 실제 소프트웨어에서 널리 활용된다. 소프트웨어와 하드웨어의 동작을 형식화하고 기계로 검증한
사례를 몇 가지 살펴보자.

### CompCert

CompCert는 ISO C90/ANSI C의 거의 전부를 지원하는, 완전히 검증된 최적화 컴파일러다. x86, ARM, PowerPC용 코드를 생성한다.
CompCert 전체를 증명 보조기의 함수형 언어로 작성하고, 거기서 효율적인 OCaml 프로그램을 추출한다.

“CompCert 프로젝트는 중대한 임베디드 소프트웨어에 사용할 만한 현실적인 컴파일러를 어떻게 형식 검증할지 연구한다.
검증된 컴파일러에는 생성한 실행 코드가 원본 프로그램의 의미론에 부합하게 동작한다는 수학적 증명이 함께 제공되며 그
증명은 기계로 검사한다. 컴파일러에서 비롯되는 오류를 배제하면 소스 프로그램에 정형 기법을 적용해서 얻은 보장도 한층
강해진다.”

2011년에는 CSmith로 여러 실제 C 컴파일러를 퍼즈 테스트한 연구에 CompCert도 포함됐다. CSmith 저자들은 다음과 같이 썼다.

“CompCert에서 특히 눈에 띄는 점은, 조사한 다른 모든 컴파일러에서 발견한 중간 단계의 결함이 없었다는 것이다. 2011년 초
기준으로 개발 중이던 CompCert는 우리가 시험한 컴파일러 중 유일하게 Csmith가 잘못된 코드 생성 오류를 찾아내지 못한
컴파일러였다. 시도가 부족했던 것도 아니다. 이 작업에 들인 계산량은 CPU 한 개를 약 6년 동안 사용한 것과 같다.
CompCert가 이처럼 좀처럼 무너지지 않는다는 사실은, 안전 조건을 명시하고 기계로 검사하는 증명 체계 안에서 컴파일러
최적화를 개발하면 사용자에게 실질적인 이익이 돌아간다는 강력한 근거다.”

http://compcert.inria.fr

### seL4

seL4는 완전히 검증된 마이크로커널이다. 구현의 정확성과 보안 정책의 집행을 처음부터 끝까지 증명한 세계 최초의 운영체제
커널로 알려져 있다. C와 ARM 어셈블리로 구현하고 Isabelle로 명세하고 검증했으며 코드는 오픈 소스로 공개했다.

“seL4의 포괄적인 형식 검증은 하드웨어에서 실행되는 코드가 명세가 허용하는 동작만을 구현한다는 수학적 증명을 엄밀하게
수립하는 과정이었다. 나아가 명세 자체가 원하는 안전성과 보안 속성(무결성과 기밀성)을 갖는다는 점도 증명했다. … 이
검증은 기존 고신뢰 개발 방식보다 훨씬 적은 비용으로 이루어졌으며, 기존 방식으로는 제공할 수 없는 보장까지 제공한다.”

https://sel4.systems

### CertiKOS

CertiKOS는 처음부터 새로 설계해 완전히 검증한 하이퍼바이저다. CompCert C로 작성하고 증명 보조기로 검증했다.

“CertiKOS에서는 대규모 인증 시스템 소프트웨어를 구축할 수 있는 새롭고 실용적인 프로그래밍 기반을 개발하고자 한다.
프로그래밍 언어, 운영체제, 정형 기법의 최근 성과를 결합해 다음 문제를 다룬다. (A) 어떤 운영체제 커널 구조가
확장성·보안·복원력을 가장 잘 뒷받침하는가? (B) 이러한 추상화를 가장 잘 나타내는 의미 모델과 프로그램 논리는 무엇인가?
(C) 인증된 커널 개발에는 어떤 언어와 환경이 적합한가? (D) 대규모 인증 소프트웨어 개발을 가능하게 할 자동화 도구를
어떻게 만들 수 있는가?”

http://flint.cs.yale.edu/certikos/

### Ironclad

Ironclad Apps는 완전히 검증된 웹 애플리케이션 모음이다. 진술에 안전하게 서명해 주는 ‘공증인’, 비밀번호 해시 도구,
여러 사용자를 위한 신뢰 카운터, 차등 프라이버시를 제공하는 데이터베이스가 포함된다.

검증을 염두에 두고 설계한 언어 Dafny로 시스템을 작성했으며, 호어 논리에 기반한 검증 도구 Boogie로 검증했다.

“Ironclad App을 사용하면 원격 컴퓨터에서 실행되는 모든 명령이 앱 동작의 형식적 추상 명세를 따른다는 보장 아래 데이터를
안전하게 전송할 수 있다. 이는 버퍼 오버플로, 파싱 오류, 데이터 유출 같은 구현 취약점을 제거하는 데 그치지 않고 언제든
앱이 어떻게 동작할지를 사용자에게 정확히 알려 준다. 이를 위해 소프트웨어 전체를 저수준에서 검증한다. 이어서 암호
기술과 보안 하드웨어를 사용해 검증된 소프트웨어와 원격 사용자 사이에 안전한 채널을 제공한다.”

https://github.com/Microsoft/Ironclad/tree/master/ironclad-apps

### Verdi

Verdi는 분산 시스템을 구현하고 형식 검증하는 프레임워크다. 증명 보조기 안에서 개발하며, 시스템을 OCaml로 추출해
실행한다.

“Verdi는 이상적인 모델부터 현실적인 모델까지 서로 다른 장애 모델을 지원한다. 검증된 시스템 변환기(VST)는 널리 쓰이는
내결함성 기법을 캡슐화한다. 개발자는 이상화한 장애 모델에서 애플리케이션을 검증한 뒤 VST를 적용해 더 가혹한
환경에서도 대응하는 속성을 보장받을 수 있다. … 내결함성 키-값 저장소를 비롯한 Verdi 시스템의 성능은 검증하지 않은 유사
시스템에 견줄 만하다.”

http://verdi.uwplse.org

### DeepSpec

The Science of Deep Specification은 미국 국립과학재단(NSF)의 Expedition 프로젝트로 2016년부터 2020년까지 진행됐다.
소프트웨어와 하드웨어의 완전한 기능 정확성을 명세하고 검증하는 데 주력했으며 워크숍과 여름학교도 지원했다.

- 웹사이트: https://deepspec.org/
- 개요 발표 자료
  - https://deepspec.org/page/About/
  - https://www.youtube.com/watch?v=IPNdsnRWBkk

### REMS

REMS는 널리 쓰이는 시스템을 엄밀하게 엔지니어링하기 위한 유럽 프로젝트다. C 언어, ELF 링커 형식,
ARM·Power·MIPS·CHERI·RISC-V 명령어 집합, ARM과 Power 프로세서의 약한 메모리 모델, POSIX 파일 시스템을 비롯해 실제
시스템의 핵심 인터페이스·프로토콜·API를 상세하게 형식 명세했다.

“이 프로젝트는 가벼우면서도 엄밀한 방법에 중점을 둔다. 설계 중이나 사후에 정확한 명세를 작성하고 이를 기준으로
시험하며, 일부 경우에는 완전한 검증까지 수행한다. 유용하고 재사용할 수 있는 의미론과 도구를 만드는 것을 중요하게
여긴다. 프로세서 구조, 프로그래밍 언어, 운영체제의 동시성 인터페이스, 네트워크 프로토콜 등 핵심 계산 추상화를 정확하고
실물 규모로 모델링하면서 모델을 만드는 방법과 이를 새로운 검증 및 시스템 연구에 이용하는 방법을 함께 연구한다. 이를
뒷받침할 새로운 명세 도구와 그 기초 이론도 개발하고 있다.”

https://www.cl.cam.ac.uk/~pes20/rems/

### 그 밖의 프로젝트

더 살펴볼 만한 프로젝트는 다음과 같다.

- Vellvm. LLVM 최적화 패스를 형식 명세하고 검증한다.
- Zach Tatlock의 형식 검증된 브라우저
- Tobias Nipkow가 수행한 Java 언어 대부분의 형식화
- 검증된 ML 컴파일러 CakeML
- Greg Morrisett의 x86 명령어 집합 형식 명세와 소프트웨어 장애 격리 도구 RockSalt. Google Native Client를 개선해 속도와
  보안을 높였다.
- 증명 보조기에 내장된 검증 웹 애플리케이션용 프로그래밍 언어 Ur/Web
- 프린스턴 대학교의 Verified Software Toolchain

## 다음 단계

더 공부하려면 다음 자료를 참고하자.

- 이 책의 선택 장에서는 유용한 추가 주제를 다룬다. `SoftwareFoundation/02_PLF.lean`의 `import` 목록이 목차 역할을 한다.

- 호어 논리와 프로그램 검증을 더 공부하려면
  - Glynn Winskel의 _The Formal Semantics of Programming Languages: An Introduction_ [Winskel 1993] (`Bib` 참고)
  - Microsoft의 Boogie, Java Extended Static Checking 등 실용적인 검증 도구

- 프로그래밍 언어의 기초를 더 공부하려면
  - Tobias Nipkow와 Gerwin Klein의 _Concrete Semantics with Isabelle/HOL_ [Nipkow 2014] (`Bib` 참고)
  - Benjamin C. Pierce의 _Types and Programming Languages_ [Pierce 2002] (`Bib` 참고)
  - Robert Harper의 _Practical Foundations for Programming Languages_ [Harper 2015] (`Bib` 참고)
  - John C. Mitchell의 _Foundations for Programming Languages_ [Mitchell 1996] (`Bib` 참고)

- Iron Lambda(http://iron.ouroborus.net/)는 점차 복잡해지는 함수형 언어들을 다른 증명 보조기로 형식화한 모음이다. Software
  Foundations 과정을 마친 뒤 최신 연구 논문을 읽기까지의 간극을 일부 메워 준다. 여러 STLC 변형과 다형 람다
  계산(System F)에 대해 적어도 진행성과 타입 보존 정리를 제공한다.

- 프로그래밍 언어와 형식 검증을 다루는 주요 학술대회는 다음과 같다.
  - Principles of Programming Languages (POPL)
  - Programming Language Design and Implementation (PLDI)
  - International Conference on Functional Programming (ICFP)
  - Computer Aided Verification (CAV)
  - Interactive Theorem Proving (ITP)
  - Certified Programs and Proofs (CPP)
  - SPLASH/OOPSLA conferences
  - Principles in Practice workshop (PiP)
-/
