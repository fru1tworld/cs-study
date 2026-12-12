import Std

namespace SoftwareFoundation.QC.Postscript

/-
(** * Postscript *)

* 맺음말

(* ################################################################# *)
(** * Future Directions *)

* 앞으로의 과제

(** We have lots of plans for future directions:

앞으로 해 보고 싶은 일도 많다.
       - Automatic derivation of generators and shrinkers for data
         satisfying Inductive relations

- 귀납적 관계를 만족하는 데이터의 생성기와 축소기 자동 유도
       - Vellum2 testing

- Vellum2 테스트
       - DeepSpec Web Server

- DeepSpec 웹 서버
       - Testing-only variant of _Software Foundations_?

- _Software Foundations_에서 테스트만 다루는 판은 어떨까?
*)

(* ################################################################# *)
(** * Recommended Reading

* 추천 자료

    The material presented in this short course serves as an
    introduction to property based random testing using
    QuickChick. For the interested reader, we provide a few more
    references for additional reading:

이 짧은 과정에서는 QuickChick을 이용한 속성 기반 무작위 테스트의 기초를 다뤘다. 더 살펴보고 싶은
독자를 위해 다음 자료를 소개한다.

    - The original QuickCheck paper by Koen Claessen and John Hughes
      from ICFP 2000.

- Koen Claessen과 John Hughes가 ICFP 2000에서 발표한 최초의 QuickCheck 논문.
      {https://www.cs.tufts.edu/~nr/cs257/archive/john-hughes/quick.pdf}

    - The original QuickChick paper that focuses on a framework for
      proving the correctness of QuickChick generators.

- QuickChick 생성기의 정확성을 증명하는 방법에 초점을 맞춘 최초의 QuickChick 논문.
      {https://hal.inria.fr/hal-01162898/document}

    - A case study that uses QuickCheck to test non-interference for
      information-flow-control abstract machines.

- 정보 흐름을 제어하는 추상 기계의 비간섭성을 QuickCheck로 검사한 사례 연구.
      {https://arxiv.org/abs/1409.0393v2}

    - Code for that case study exists under the QuickChick
      organization of github ({https://github.com/QuickChick}) for
      both Haskell ("Testing Noninterference") and Coq ("IFC").

- 이 연구의 Haskell 코드(“Testing Noninterference”)와 Coq 코드(“IFC”)는 GitHub의 QuickChick
조직에서 볼 수 있다. ({https://github.com/QuickChick})

    - A paper on deriving QuickChick generators for a large class of

- 폭넓은 종류의 관계에 대해 QuickChick 생성기를 유도하는 방법을 다룬 논문.
      inductive relations.
      {https://lemonidas.github.io/pdf/GeneratingGoodGenerators.pdf}

    - Leo's PhD dissertation.

- Leo의 박사 학위 논문.
      {https://lemonidas.github.io/pdf/Leo-PhD-Thesis.pdf}
 *)

(* 2026-08-24 10:31 *)
-/

end SoftwareFoundation.QC.Postscript
