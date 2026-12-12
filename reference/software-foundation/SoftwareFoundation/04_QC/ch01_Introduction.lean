import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

namespace SoftwareFoundation.QC.Introduction

/-
(** * Introduction *)

* 들어가며

Set Warnings "-extraction-opaque-accessed,-extraction".
Set Warnings "-notation-overridden,-parsing".

From QuickChick Require Import QuickChick.
From Stdlib Require Import List ZArith. Import ListNotations.

(* ################################################################# *)
(** * A First Taste of Testing *)

* 테스트 맛보기

(** Consider the following definition of a function [remove], which
    takes a natural number [x] and a list of nats [l] and removes [x]
    from the list. *)

자연수 [x]와 자연수 리스트 [l]을 받아 리스트에서 [x]를 지우는 함수 [remove]를 다음과 같이 정의해
보자.

Fixpoint remove (x : nat) (l : list nat) : list nat :=
  match l with
    | []   => []
    | h::t => if h =? x then t else h :: remove x t
  end.
-/

def remove (x : Nat) : List Nat → List Nat
  | [] => []
  | h :: t => if h = x then t else h :: remove x t

/-

(** One possible specification for [remove] might be this property... *)

[remove]의 명세로 다음 성질을 생각해 볼 수 있다.

Conjecture removeP : forall x l,  ~ (In x (remove x l)).
-/

def removeP (x : Nat) (l : List Nat) : Prop := x ∉ remove x l

example : ¬ removeP 0 [0, 0] := by
  unfold removeP
  decide

/-

(** ...which says that [x] never occurs in the result of [remove x l]
    for any [x] and [l].  ([Conjecture foo...] means the same as
    [Theorem foo... Admitted.]  Formally, [foo] is treated as an
    axiom.) *)

어떤 [x]와 [l]을 주더라도 [remove x l]의 결과에는 [x]가 없다는 뜻이다. [Conjecture foo...]는
[Theorem foo... Admitted.]와 같다. 형식적으로 [foo]는 공리로 취급한다.

(** Sadly, this property is false, as we would (eventually) discover
    if we were to try to prove it. *)

안타깝게도 이 성질은 거짓이다. 증명을 시도하다 보면 결국 그 사실을 알게 된다.

(** A different -- perhaps much more efficient -- way to discover
    the discrepancy between the definition and specification is
    to _test_ it: *)

정의와 명세가 어긋난다는 사실을 훨씬 빨리 알아낼 수 있는 방법도 있다. 직접 테스트해 보자.

(* QuickChick removeP. *)

(** (Try uncommenting and evaluating the previous line.) *)

앞줄의 주석을 풀고 실행해 보자.

(** The [QuickChick] command takes an "executable" property (we'll see
    later exactly what this means) and attempts to falsify it by
    running it on many randomly generated inputs, resulting in output
    like this:

[QuickChick] 명령은 ‘실행할 수 있는’ 성질을 받아 무작위로 생성한 수많은 입력에 적용하고 반례를
찾는다. 실행할 수 있다는 말의 정확한 뜻은 뒤에서 살펴본다. 실행하면 다음과 같은 결과가 나온다.

       0
       [0, 0]
       Failed! After 17 tests and 12 shrinks

    This means that, if we run [remove] with [x] being [0] and [l]
    being the two-element list containing two zeros, then the property
    [removeP] fails. *)

[x]에 [0]을, [l]에 0이 두 개 든 리스트를 넣어 [remove]를 실행하면 [removeP]가 성립하지 않는다는
뜻이다.

(** With this example in hand, we can see that the [then] branch
    of [remove] fails to make a recursive call, which means that only
    one occurence of [x] will be deleted. The last line of the output
    records that it took 17 tests to identify some fault-inducing
    input and 12 "shrinks" to reduce it to a minimal
    counterexample. *)

반례를 보면 [remove]의 [then] 분기에서 재귀 호출을 하지 않아 [x]가 한 번만 지워진다는 사실을 알
수 있다. 출력의 마지막 줄을 보면 오류를 일으키는 입력을 찾기까지 테스트를 17회 실행했고, 이를
최소 반례로 줄이기까지 12번 축소했다.

(** **** Exercise: 1 star, standard (insertP)

**** 연습문제: 별 1개, 표준 (insertP)

    Here is a somewhat mangled definition of a function for inserting a
    new element into a sorted list of numbers: *)

다음은 정렬된 수의 리스트에 새 원소를 삽입하는 함수다. 정의에 일부러 잘못된 부분을 넣었다.

Fixpoint insert x l :=
  match l with
  | [] => [x]
  | y::t => if y <? x then insert x t else y::t
  end.
-/

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: t => if y < x then insert x t else y :: t

/-

(** Write a property that says "inserting a number [x] into a list [l]
    always yields a list containing [x]."  Make sure QuickChick finds
    a counterexample. *)

“리스트 [l]에 수 [x]를 삽입하면 결과에 항상 [x]가 들어 있다”라는 성질을 작성하고 QuickChick이
반례를 찾는지 확인해 보자.

(* FILL IN HERE

    [] *)

-/

def insertP (x : Nat) (l : List Nat) : Prop := by sorry

/-
(** **** Exercise: 2 stars, standard (insertP2)

**** 연습문제: 별 2개, 표준 (insertP2)

    Translate the following claim into a [Conjecture] (using [In] for
    list membership): "For all numbers [x] and [y] and lists [l], if
    [y] is in [l] then it is also in the list that results from
    inserting [x] into [l]" (i.e., [insert] preserves all the elements
    already in [l]). Make sure QuickChick finds a counterexample. *)

다음 주장을 [Conjecture]로 옮겨 보자. 리스트의 원소라는 조건은 [In]으로 표현한다. “모든 수 [x],
[y]와 리스트 [l]에 대해, [y]가 [l]에 들어 있으면 [x]를 [l]에 삽입한 결과에도 [y]가 들어 있다.”
즉, [insert]가 [l]에 있던 원소를 모두 보존한다는 주장이다. QuickChick이 반례를 찾는지 확인해
보자.

(* FILL IN HERE

    [] *)

(* ################################################################# *)
-/

def insertP2 (x y : Nat) (l : List Nat) : Prop := by sorry

/-
(** * Overview *)

* 개요

(** Property-based random testing involves four basic ingredients:

속성 기반 무작위 테스트에는 네 가지 요소가 필요하다.

    - an _executable property_ like [removeP],

- [removeP]처럼 실행할 수 있는 속성
    - _generators_ for random elements of the types of the inputs to
      the property (here, numbers and lists of numbers),

- 속성이 입력으로 받는 타입의 값을 무작위로 만드는 생성기. 이 예에서는 수와 수의 리스트를
만든다.
    - _printers_ for converting data structures like numbers and lists
      to strings when reporting counterexamples, and

- 반례를 보고할 때 수나 리스트 같은 자료를 문자열로 바꾸는 출력기
    - _shrinkers_, which are used to minimize counterexamples. *)

- 반례를 최소화하는 축소기

(** We will delve into each of these in detail later on, but first we
    need to make a digression to explain Rocq's support for
    _typeclasses_, which QuickChick uses extensively both internally
    and in its programmatic interface to users.  This is the
    [Typeclasses] chapter.

각 요소는 뒤에서 자세히 살펴본다. 먼저 [Typeclasses] 장에서 Rocq의 타입클래스를 알아보자.
QuickChick은 내부 구현과 사용자가 호출하는 프로그래밍 인터페이스 양쪽에서 타입클래스를 널리
쓴다.

    In the [QC] chapter we'll cover the core concepts and
    features of QuickChick itself.

[QC] 장에서는 QuickChick 자체의 핵심 개념과 기능을 다룬다.

    The [TImp] chapter develops a small case study around a typed
    variant of the Imp language.

[TImp] 장에서는 Imp 언어에 타입을 추가한 작은 사례를 살펴본다.

    The [QuickChickTool] chapter presents a command line tool,
    _quickChick_, that supports larger-scale projects and mutation
    testing.

[QuickChickTool] 장에서는 규모가 큰 프로젝트와 변이 테스트를 지원하는 명령줄 도구 _quickChick_을
소개한다.

    The [QuickChickInterface] chapter is a complete reference
    manual for QuickChick.

[QuickChickInterface] 장에는 QuickChick의 전체 인터페이스를 정리했다.

    Finally, the [Postscript] chapter gives some suggestions for
    further reading. *)

마지막으로 [Postscript] 장에서는 더 읽어 볼 자료를 소개한다.

(* 2026-08-24 10:31 *)
-/

open SoftwareFoundation.QC.QuickChickInterface

def removeChecker (x : Nat) : Checker :=
  forAll (listOf (choose 0 10)) fun xs => decide (x ∉ remove x xs)

end SoftwareFoundation.QC.Introduction
