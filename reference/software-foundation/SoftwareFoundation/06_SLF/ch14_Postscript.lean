namespace SLF.Postscript

/-!
# 맺음말과 전망

## 이 강의에서 다루지 않은 주제

이 강의에서는 순차 프로그램을 위한 분리 논리의 기초에 집중하고, 최약 사전조건을 계산하는 도구를 구성하는 방법을
살펴보았다.

분리 논리에는 이 강의에서 다루지 않은 주제도 많다. 몇 가지 예를 들면 다음과 같다.

  - 동시 프로그램을 추론하기 위한 동시성 분리 논리
  - 분리 논리를 이용한 자동 추론. 보통은 분리 논리의 제한된 일부분을 대상으로 한다.
  - 저수준 프로그램을 위한 분리 논리. 바이트 단위의 메모리와 연속 전달 방식으로 작성한 어셈블리 형태의 코드를 다룬다.
  - 객체 지향 프로그램을 위한 분리 논리
  - 입출력, 정수 오버플로, 부동소수점 연산 등에 대한 추론

## 분리 논리를 사용하는 도구

분리 논리의 아이디어는 프로그래밍 언어 분야에 여러 방면으로 큰 영향을 주었다. 분리 논리 전반을 조망하려면 Peter
O'Hearn의 CACM 논문 [2019]를 참고하라. https://dl.acm.org/doi/10.1145/3211968 페이지 아래쪽의 ‘supplementary material’
링크에서 보충 자료도 꼭 내려받아 보자.

다음은 분리 논리를 활용해 개발 중인 프로젝트의 일부다.

    Infer는 분리 논리를 정적 분석에 활용한다. 프로그램을 완전히 자동으로 분석해 잠재적인 버그 목록을 제공한다.

    프로그래밍 언어 Rust의 타입 체계에는 분리 논리에서 직접 영감을 얻은 ‘대여(borrow)’라는 개념이 있다.

    VeriFast는 C와 Java 프로그램을 대상으로 한다.

    VST 프로젝트의 Verifiable C는 분리 논리에 기반한 증명 보조기의 대화형 증명으로 C 코드를 검증한다. 《Software
    Foundations》 5권도 참고하라.

    Viper는 분리 논리의 한 변형을 사용한다. 프런트엔드는 여러 언어를 지원하고 백엔드는 SMT 솔버 Z3를 사용한다. 증명을
    안내하는 주석을 코드에 직접 달 수도 있다.

    Isabelle Refinement Framework는 모나드 형태로 작성한 고차 논리 정의를 효율적인 명령형 코드로 구체화할 때 분리
    논리를 활용한다. 이 도구로 검증된 ML 코드와 LLVM IR 코드를 생성할 수 있다.

    CFML은 OCaml 프로그램을 검증하는 도구다. 첫 버전은 이 권에 나오는 것보다 조금 더 복잡한 특성 논리식을 사용한다. 새
    버전인 CFML 2.0은 이 강의에서 다룬 아이디어를 모두 직접 활용하며, 특히 최약 사전조건 방식의 `wpgen` 함수를
    사용한다.

    검증된 컴파일러 CakeML은 CFML과 비슷한 기술을 구현해 표준 라이브러리와 런타임의 구성 요소를 검증한다.

    Iris 프로젝트는 분리 논리를 이용해 동시 프로그램을 추론하는 고급 논리를 개발한다.

## 관련 강의

다음 강의들은 프로그램에 대한 추론을 중심으로 다루므로 관심 있는 독자에게 권한다.

    Andrew Appel의 《Verifiable C》. 《Software Foundations》 5권이다.

    Adam Chlipala의 《Formal Reasoning About Programs》.

    Birkedal과 Bizjak의 Iris 튜토리얼. Iris가 사용하는 동시성 분리 논리의 핵심 아이디어를 소개한다.

이 강의들의 자료는 Lean이 아닌 다른 증명 보조기를 쓸 수 있다. 그래도 아이디어는 그대로 통한다.

## 감사의 글

원서에 실린 감사의 글이다. 원서의 주 저자 Arthur Charguéraud는 다음 분들께 감사를 전한다.

    Benjamin Pierce는 증명 보조기를 이용한 교육의 장점을 보여 주고 《Software Foundations》 시리즈를 이끌었으며, 내게
    이 권을 쓰도록 격려해 주었다.

    Software Foundations(SF) 공동체는 강의 자료와 도구를 다듬고, 이 자료를 활용한 교육이 좋은 성과를 내는 데 기여했다.

    François Pottier와 함께 분리 논리를 여러 방향으로 확장하면서 이 논리를 더 깊이 이해하게 되었다.

    Jacques-Henri Jourdan은 Iris 프로젝트의 여러 기법을 소개하고 `mkstruct`의 정의에 기여했다.

    Xavier Leroy와는 의미론의 기계화에 대해 여러 차례 토론했다.

    Jean-Christophe Filliâtre와는 프로그램 검증에 관해 수많은 대화를 나눴다.

    Andrew Appel, Lars Birkedal, Adam Chlipala, Magnus Myreen, Gerwin Klein, Peter Lammich, Zhong Shao는 관련 연구에
    대한 질문에 친절히 답해 주었다.

    오자를 바로잡는 데 도움을 준 많은 독자에게도 감사한다.
-/

end SLF.Postscript
