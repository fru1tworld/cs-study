/-!
# 맺음말

축하한다. _Logical Foundations_의 마지막까지 왔다!

## 돌아보기

지금까지 꽤 많은 내용을 다뤘다. 간단히 되짚어 보자.

  - _함수형 프로그래밍_
      - 선언적 프로그래밍 방식. 가변 배열이나 포인터 구조에서 반복문을 돌리는 대신 불변 자료구조에 재귀를
        적용한다.
      - 고차 함수
      - 다형성

  - 소프트웨어 공학의 수학적 기초인 _논리_

```
       logic                        calculus
--------------------   ~   ----------------------------
software engineering       mechanical/civil engineering
```

  - 귀납적으로 정의한 집합과 관계
  - 귀납 증명
  - 증명 객체

  - 실무 규모의 검증에도 쓰이는 증명 보조기 _Lean_
      - 함수형 핵심 언어
      - 기본 전술
      - 자동화

## 다음 단계

지금까지의 내용에 흥미를 느꼈다면 _Software Foundations_ 시리즈의 후속 권에서 이어 읽을 책을 고를 수 있다.
일부는 _Logical Foundations_를 마치자마자 읽을 수 있고, 다른 일부는 2권 _Programming Language Foundations_의
몇 장을 먼저 읽어야 한다. 각 권의 서문에 선수 지식이 자세히 나와 있다.

## 학습 자료

다음 자료에서도 더 배울 수 있다.

  - 이 책에는 유용할 만한 주제를 다룬 선택 장이 여럿 있다. 목차 역할을 하는 `SoftwareFoundation/01_LF.lean`의 `import` 목록에서
    찾아보라.

  - Lean에 관해 궁금한 점이 있으면 Zulip의 Lean 커뮤니티 채팅(https://leanprover.zulipchat.com)에서 도움을
    받을 수 있다.

  - 함수형 프로그래밍에 관한 좋은 책도 몇 권 소개한다.
      - David Thrane Christiansen의 Functional Programming in Lean. `Bib`의 [Christiansen]을 참고하라.
      - Miran Lipovaca의 Learn You a Haskell for Great Good. `Bib`의 [Lipovaca 2011]을 참고하라.
      - Bryan O'Sullivan, John Goerzen, Don Stewart의 Real World Haskell. `Bib`의 [O'Sullivan 2008]을
        참고하라.
      - 이 밖에도 Haskell, OCaml, Scheme, Racket, Scala, F sharp 등을 다룬 훌륭한 책이 많다.

  - Lean에 관해서는 다음 자료도 참고할 수 있다.
      - Jeremy Avigad, Leonardo de Moura, Soonho Kong, Sebastian Ullrich의 Theorem Proving in Lean 4. Lean의
        바탕이 되는 논리를 더 깊이 설명한다. `Bib`의 [Avigad et al.]을 참고하라.
      - Jeremy Avigad와 Patrick Massot의 Mathematics in Lean. 수학 라이브러리 Mathlib을 소개한다. `Bib`의
        [Avigad and Massot]을 참고하라.
      - Lean Language Reference(https://lean-lang.org/doc/reference/latest/). 명령이나 전술의 세부 사항을
        찾아볼 때 쓴다.

  - 중요한 소프트웨어에 형식 검증을 실제로 적용한 사례가 궁금하면 _Programming Language Foundations_의
    Postscript 장을 보라. Lean을 활용한 사례는 https://lean-lang.org/use-cases/ 에 모여 있다.
-/
