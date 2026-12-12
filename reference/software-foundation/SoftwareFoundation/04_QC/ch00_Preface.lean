import Std

namespace SoftwareFoundation.QC.Preface

/-
(** * Preface *)

* 서문

(** This volume of _Software Foundations_ introduces QuickChick, a
    property-based random testing tool for Rocq. *)

_Software Foundations_ 4권에서는 Rocq의 속성 기반 무작위 테스트 도구인 QuickChick을 소개한다.

(* ################################################################# *)
(** * Setup *)

* 설치

(** For working with this material, you will need to install
    QuickChick. This version of the book requires QuickChick 2.2 or
    later, which can be installed by simply running:

이 책의 예제를 따라 하려면 QuickChick을 설치해야 한다. 이 판에는 QuickChick 2.2 이상이 필요하며,
다음 명령으로 설치할 수 있다.

    [ opam install coq-quickchick ]

    If you already have an earlier version, upgrade it with

이전 버전을 설치했다면 다음 명령으로 업그레이드한다.

    [ opam upgrade coq-quickchick ]

    (QuickChick 2.2 renamed the command for automatic instance
    derivation from [Derive] to [QCDerive], so the examples here will
    not compile against older versions.)

QuickChick 2.2에서 인스턴스를 자동 유도하는 명령의 이름이 [Derive]에서 [QCDerive]로 바뀌었다.
따라서 이 책의 예제는 이전 버전에서 컴파일되지 않는다.

    The [QuickChickInterface] chapter serves as a reference
    manual for QuickChick.  The rest of the book explains its features
    more gently. *)

[QuickChickInterface] 장은 필요한 기능을 찾아볼 수 있는 참조 설명서다. 나머지 장에서는 예제를
따라가며 기능을 차근차근 익힌다.

(* ################################################################# *)
(** * Practicalities *)

* 학습 안내
(* ================================================================= *)
(** ** Recommended Citation Format *)

** 권장 인용 형식

(** If you want to refer to this volume in your own writing, please
    do so as follows:

이 책을 인용할 때는 다음 형식을 사용한다.

    @book            {Lampropoulos:SF4,
    author       =   {Leonidas Lampropoulos and Benjamin C. Pierce},
    editor       =   {Benjamin C. Pierce},
    title        =   "QuickChick: Property-Based Testing in Rocq",
    series       =   "Software Foundations",
    volume       =   "4",
    year         =   "2026",
    publisher    =   "Electronic textbook",
    note         =   {Version 2.1, \URL{http://softwarefoundations.cis.upenn.edu} },
    }
*)

(* ################################################################# *)
(** * Thanks *)

* 감사의 말

(** Development of the _Software Foundations_ series has been
    supported, in part, by the National Science Foundation under the
    NSF Expeditions grant 1521523, _The Science of Deep
    Specification_.  Work on this volume was also supported by NSF
    grant 1421243, _Random Testing for Language Design_. *)

_Software Foundations_ 시리즈 개발은 미국 국립과학재단(NSF)의 Expeditions 연구비 1521523호 _The
Science of Deep Specification_의 지원을 일부 받았다. 이 책의 집필에는 NSF 연구비 1421243호
_Random Testing for Language Design_의 지원도 받았다.

(* 2026-08-24 10:31 *)
-/

end SoftwareFoundation.QC.Preface
