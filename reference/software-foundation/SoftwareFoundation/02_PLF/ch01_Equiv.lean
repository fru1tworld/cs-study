import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses
import SoftwareFoundation.«02_PLF».Support.HL.Imp

import SoftwareFoundation.«02_PLF».Support.SFLCompat

-- Lean 학생판 출처 https://www.engineering.upenn.edu/~cis5000/current/sf-lean/hl/sf-hl-lean.zip

-- (** * Equiv: Program Equivalence *)
-- * Equiv: 프로그램 동치
--
-- Set Warnings "-notation-overridden".
-- From PLF Require Import Maps.
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import PeanoNat. Import Nat.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import List. Import ListNotations.
-- From Stdlib Require Import FunctionalExtensionality.
-- From PLF Require Export Imp.
--
-- (** *** Before You Get Started:
-- *** 시작하기 전에
--
--     - Create a fresh directory for this volume. Do not try to mix the
--       files from this volume with files from _Logical Foundations_ in
--       the same directory: the result will not make you happy.
-- - 이 권에서 쓸 디렉터리를 새로 만든다. _Logical Foundations_ 파일과 이 권의 파일을 같은
-- 디렉터리에 두면 문제가 생길 수 있다.
--
--       You can either start with an empty directory and populate it
--       with the files listed below (and others as you go along), or
--       else download the whole PLF zip file and unzip it.
-- 빈 디렉터리에 아래 파일을 넣고 공부하면서 필요한 파일을 추가해도 되고, PLF 전체 zip 파일을
-- 내려받아 압축을 풀어도 된다.
--
--     - The new directory should contain at least the following files:
-- - 새 디렉터리에는 적어도 다음 파일이 있어야 한다.
--          - [Imp.v] (make sure it is the one from the PLF distribution,
--            not the one from LF: they are slightly different);
-- - [Imp.v] (LF 배포본과 내용이 조금 다르므로 PLF 배포본의 파일을 쓴다.)
--          - [Maps.v] (ditto)
-- - [Maps.v] (이 파일도 PLF 배포본을 쓴다.)
--          - [Equiv.v] (this file)
-- - [Equiv.v] (지금 읽고 있는 파일)
--          - [_CoqProject], containing the following line:
-- - [_CoqProject] (다음 한 줄을 포함한다.)
--
--            -Q . PLF
--
--     - If you see errors like this...
-- - 다음과 같은 오류가 나타나면
--
--            Compiled library PLF.Maps (in file .../plf/Maps.vo)
--            makes inconsistent assumptions over library Rocq.Init.Logic
--
--       ... it may mean something went wrong with the above steps.
--       Doing "[make clean]" (or manually removing everything except
--       [.v] and [_CoqProject] files) may help.
-- 앞의 설정 과정에서 문제가 생겼을 수 있다. [make clean]을 실행하거나 [.v] 파일과 [_CoqProject]를
-- 제외한 파일을 직접 삭제하면 도움이 될 수 있다.
--
--     - If you are using VSCode with the VSCoq extension, you'll then
--       want to open a new window in VSCode, click [Open Folder > plf],
--       and run [make].  If you get an error like "Cannot find a
--       physical path..." error, it may be because you didn't open plf
--       directly (you instead opened a folder containing both lf and
--       plf, for example). *)
-- - VSCode에서 VSCoq 확장을 사용한다면 새 창을 열고 [Open Folder > plf]를 선택한 뒤 [make]를
-- 실행한다. "Cannot find a physical path..."라는 오류는 plf 디렉터리를 직접 열지 않았을 때 나타날
-- 수 있다. 예를 들어 lf와 plf를 모두 포함하는 상위 디렉터리를 열었는지 확인한다.
--
-- (** *** Advice for Working on Exercises:
-- *** 연습문제를 풀 때
--
--     - Most of the Rocq proofs we ask you to do in this chapter are
--       similar to proofs that we've provided.  Before starting to work
--       on exercises, take the time to work through our proofs (both
--       informally and in Rocq) and make sure you understand them in
--       detail.  This will save you a lot of effort.
-- - 이 장의 Rocq 연습문제는 대부분 앞서 보여 준 증명과 비슷하다. 문제를 풀기 전에 비형식적인
-- 설명과 Rocq 증명을 모두 한 단계씩 따라가며 이해해 두면 수고를 많이 덜 수 있다.
--
--     - The Rocq proofs we're doing now are sufficiently complicated that
--       it is more or less impossible to complete them by random
--       experimentation or following your nose.  You need to start with
--       an idea about why the property is true and how the proof is
--       going to go.  The best way to do this is to write out at least a
--       sketch of an informal proof on paper -- one that intuitively
--       convinces you of the truth of the theorem -- before starting to
--       work on the formal one.  Alternately, grab a friend and try to
--       convince them that the theorem is true; then try to formalize
--       your explanation.
-- - 이제는 전술을 무작정 시도하거나 감에만 의지해서 증명을 끝내기 어렵다. 먼저 명제가 왜 참인지,
-- 어떤 순서로 증명할지 생각해 보자. 형식 증명을 시작하기 전에 종이에 간략하게라도 증명을 써서
-- 스스로 납득하는 방법이 좋다. 친구에게 정리가 참인 이유를 설명하고, 그 설명을 형식화해도 된다.
--
--     - Use automation to save work!  The proofs in this chapter can get
--       pretty long if you try to write out all the cases explicitly. *)
-- - 자동화를 활용하자. 이 장에서는 모든 경우를 하나씩 적으면 증명이 상당히 길어진다.
--
-- (* ################################################################# *)

--  # Equiv: Program Equivalence
-- # Equiv: 프로그램 동치

open scoped HasEval MyGetElem Com

--  This chapter develops a notion of *behavioral equivalence* for Imp's
--  expressions and commands.
-- 이 장에서는 Imp의 식과 명령이 같은 동작을 한다는 것, 즉 행동 동치의 의미를 정의한다.
--
--  To illustrate its use, we verify that program transformations such as
--  constant folding preserve behavior. Along the way we also see
--  techniques for proving that two programs are *not* equivalent. Finally,
--  we close with an extended look at what equivalence means once Imp is
--  made nondeterministic.
-- 그 쓰임을 살펴보기 위해 상수 접기와 같은 프로그램 변환이 동작을 보존함을 검증한다. 두 프로그램이
-- 동치가 아님을 보이는 방법도 함께 살펴본다. 마지막으로 Imp에 비결정성을 도입하면 동치가 무엇을
-- 뜻하는지 자세히 알아본다.
--
--  **Advice for Working on Exercises:**
-- **연습문제 풀이 요령**
--  - Most of the Lean proofs we ask you to do in this chapter are similar
--    to proofs that we've provided. Before starting to work on exercises,
--    take the time to work through our proofs (both informally and in
--    Lean) and make sure you understand them in detail. This will save you
--    a lot of effort.
-- - 이 장의 Lean 연습문제는 대부분 앞서 보여 준 증명과 비슷하다. 문제를 풀기 전에 비형식적인
-- 설명과 Lean 증명을 모두 한 단계씩 따라가며 이해해 두면 수고를 많이 덜 수 있다.
--  - The Lean proofs we're doing now are sufficiently complicated that it
--    is more or less impossible to complete them by random experimentation
--    or following your nose. You need to start with an idea about why the
--    property is true and how the proof is going to go. The best way to do
--    this is to write out at least a sketch of an informal proof on paper
-- - 이제 Lean 증명은 되는 대로 전술을 바꾸어 가며 시도하는 것만으로는 완성하기 어려울 만큼
-- 복잡하다. 먼저 왜 성질이 참이며 어떻게 증명할지 생각해야 한다. 형식 증명에 들어가기 전에 적어도
-- 종이에 비형식 증명의 개요를 써 보자.
--    - one that intuitively convinces you of the truth of the theorem -
--    before starting to work on the formal one. Alternately, grab a friend
--    and try to convince them that the theorem is true; then try to
--    formalize your explanation.
-- - 개요를 읽고 스스로도 정리가 참이라고 납득할 수 있어야 한다. 친구에게 정리가 왜 참인지 설명해
-- 설득한 뒤 그 설명을 형식화해 보는 방법도 있다.
--  - Use automation to save work! The proofs in this chapter can get
--    pretty long if you try to write out all the cases explicitly.
-- - 자동화를 활용하자. 이 장에서는 모든 경우를 하나씩 적으면 증명이 상당히 길어진다.


-- (** * Behavioral Equivalence *)
-- * 동작 동치
--
-- (** In an earlier chapter, we investigated the correctness of a very
--     simple program transformation: the [optimize_0plus] function.  The
--     programming language we were considering was the first version of
--     the language of arithmetic expressions -- with no variables -- so
--     in that setting it was very easy to define what it means for a
--     program transformation to be correct: it should always yield a
--     program that evaluates to the same number as the original.
-- 앞 장에서는 간단한 프로그램 변환 함수 [optimize_0plus]가 올바른지 살펴보았다. 당시 언어는 변수가
-- 없는 첫 번째 산술식 언어였다. 따라서 변환이 올바르다는 말도 간단히 정의할 수 있었다. 변환한
-- 프로그램을 평가하면 언제나 원래 프로그램과 같은 수가 나와야 한다.
--
--     To talk about the correctness of program transformations for the
--     full Imp language -- in particular, assignment -- we need to
--     consider the role of mutable state and develop a more
--     sophisticated notion of correctness, which we'll call _behavioral
--     equivalence_. *)
-- 대입을 비롯해 Imp 언어 전체에서 프로그램 변환의 정확성을 다루려면 실행 중에 변하는 상태를
-- 고려해야 한다. 이를 위해 _동작 동치_라는 개념을 도입한다.
--
-- (** For example:
-- 예를 들면 다음과 같다.
--       - [X + 2] is behaviorally equivalent to [1 + X + 1]
-- - [X + 2]와 [1 + X + 1]은 동작 동치다.
--       - [X - X] is behaviorally equivalent to [0]
-- - [X - X]와 [0]은 동작 동치다.
--       - [(X - 1) + 1] is _not_ behaviorally equivalent to [X]   *)
-- - [(X - 1) + 1]과 [X]는 동작 동치가 _아니다_.
--
-- (* ================================================================= *)

--  ## Behavioral Equivalence
-- ## 동작 동치

--  In the Slang chapter, we investigated the correctness of a very simple
--  program transformation: the `optimize0plus` function. The programming
--  language we were considering was the first version of the language of
--  arithmetic expressions - with no variables - so in that setting it was
--  very easy to define what it means for a program transformation to be
--  correct: it should always yield a program that evaluates to the same
--  number as the original.
-- Slang 장에서는 `optimize0plus`라는 단순한 프로그램 변환의 정확성을 살펴보았다. 당시 언어는
-- 변수가 없는 산술식만으로 이루어져 있어 정확성의 뜻도 간단했다. 식을 변환한 뒤 평가한 수가
-- 변환하기 전과 언제나 같으면 된다.
--
--  To talk about the correctness of program transformations for the full
--  Imp language - in particular, assignment - we need to consider the role
--  of mutable state and develop a more sophisticated notion of
--  correctness, which we'll call *behavioral equivalence*.
-- 대입을 비롯해 Imp 언어 전체에서 프로그램 변환의 정확성을 다루려면 실행 중에 변하는 상태를
-- 고려해야 한다. 이를 위해 _동작 동치_라는 개념을 도입한다.
--
--  For example:
-- 예를 들면 다음과 같다.
--  - `X + 2` is behaviorally equivalent to `1 + X + 1`
-- - `X + 2`와 `1 + X + 1`은 동작 동치다.
--  - `X - X` is behaviorally equivalent to `0`
-- - `X - X`와 `0`은 동작 동치다.
--  - `(X - 1) + 1` is *not* behaviorally equivalent to `X`
-- - `(X - 1) + 1`과 `X`는 동작 동치가 _아니다_.


-- (** ** Definitions *)
-- ** 정의
--
-- (** For [aexp]s and [bexp]s with variables, the definition we want is
--     clear: Two [aexp]s or [bexp]s are "behaviorally equivalent" if
--     they evaluate to the same result in every state. *)
-- 변수를 포함하는 [aexp]와 [bexp]에서는 정의가 분명하다. 두 [aexp] 또는 두 [bexp]가 모든 상태에서
-- 같은 값으로 평가되면 두 식은 동작 동치다.
--
-- Definition aequiv (a1 a2 : aexp) : Prop :=
--   forall (st : state),
--     aeval st a1 = aeval st a2.
--
-- Definition bequiv (b1 b2 : bexp) : Prop :=
--   forall (st : state),
--     beval st b1 = beval st b2.
--
-- (** Here are some simple examples of equivalences of arithmetic
--     and boolean expressions. *)
-- 다음은 산술식과 불리언 식의 간단한 동치 예다.
--
-- Theorem aequiv_example:
--   aequiv
--     <{ X - X }>
--     <{ 0 }>.
-- Proof.
--   intros st. simpl. lia.
-- Qed.
--
-- Theorem bequiv_example:
--   bequiv
--     <{ X - X = 0 }>
--     <{ true }>.
-- Proof.
--   intros st. unfold beval.
--   rewrite aequiv_example. reflexivity.
-- Qed.
--
-- (** For commands, the situation is a little more subtle.  We
--     can't simply say "two commands are behaviorally equivalent if they
--     evaluate to the same ending state whenever they are started in the
--     same initial state," because some commands, when run in some
--     starting states, don't terminate in any final state at all!
-- 명령에서는 종료 여부도 고려해야 한다. “같은 초기 상태에서 시작하면 같은 최종 상태에 도달한다”는
-- 말만으로는 충분하지 않다. 어떤 명령은 특정 상태에서 시작하면 끝없이 실행되어 최종 상태에
-- 도달하지 않기 때문이다.
--
--     What we need instead is this: two commands are behaviorally
--     equivalent if, for any given starting state, they either (1) both
--     diverge or else (2) both terminate in the same final state.  A
--     compact way to express this is "if the first one terminates in a
--     particular state then so does the second, and vice versa." *)
-- 두 명령이 동작 동치라는 것은 어느 상태에서 시작하든 둘 다 (1) 발산하거나 (2) 같은 최종 상태에서
-- 종료한다는 뜻이다. 짧게 표현하면 “첫 번째 명령이 어떤 상태에서 종료하면 두 번째도 그 상태에서
-- 종료하고, 그 역도 성립한다.”
--
-- Definition cequiv (c1 c2 : com) : Prop :=
--   forall (st st' : state),
--     (st =[ c1 ]=> st') <-> (st =[ c2 ]=> st').
--
-- (* ================================================================= *)

--  ### Definitions
-- ### 정의

--  For `Aexp`s and `Bexp`s with variables, the definition we want is
--  clear: two `Aexp`s or `Bexp`s are "behaviorally equivalent" if they
--  evaluate to the same result in every state.
-- 변수를 포함하는 `Aexp`와 `Bexp`에서는 정의가 분명하다. 두 `Aexp` 또는 두 `Bexp`가 모든 상태에서
-- 같은 값으로 평가되면 두 식은 동작 동치다.
--
--  Instances of the type class `Equiv` express the meaning of behavioral
--  equivalence, and are written with the notation `≃`.
-- 타입 클래스 `Equiv`의 인스턴스로 행동 동치의 의미를 정의하고 기호 `≃`로 표기한다.

class Equiv (α : Type) where
  equiv : α → α → Prop

infix:70 " ≃ " => Equiv.equiv -- you can type `≃` as \simeq
-- `≃`는 \simeq로 입력한다.

instance : Equiv Aexp where
  equiv := fun a₁ a₂ =>
    ∀ (st : State), Aexp.eval st a₁ = Aexp.eval st a₂

instance : Equiv Bexp where
  equiv := fun b₁ b₂ =>
    ∀ (st : State), Bexp.eval st b₁ = Bexp.eval st b₂

@[simp]
theorem Aexp.equiv_def {a₁ a₂ : Aexp} :
    a₁ ≃ a₂ ↔ ∀ (st : State), a₁.eval st = a₂.eval st := by rfl

@[simp]
theorem Bexp.equiv_def {b₁ b₂ : Bexp} :
    b₁ ≃ b₂ ↔ ∀ (st : State), b₁.eval st = b₂.eval st := by rfl

--  Here are some simple examples of equivalences of arithmetic and boolean
--  expressions.
-- 다음은 산술식과 불리언 식의 간단한 동치 예다.

example : aexp { X - X } ≃ aexp { 0 } := by simp

example : bexp { X - X = 0 } ≃ bexp { true } := by simp

--  For commands, the situation is a little more subtle. We can't simply
--  say "two commands are behaviorally equivalent if they evaluate to the
--  same ending state whenever they are started in the same initial state,"
--  because some commands, when run in some starting states, don't
--  terminate in any final state at all!
-- 명령에서는 종료 여부도 고려해야 한다. “같은 초기 상태에서 시작하면 같은 최종 상태에 도달한다”는
-- 말만으로는 충분하지 않다. 어떤 명령은 특정 상태에서 시작하면 끝없이 실행되어 최종 상태에
-- 도달하지 않기 때문이다.
--
--  What we need instead is this: two commands are behaviorally equivalent
--  if, for any given starting state, they either (1) both *diverge* (fail
--  to terminate in any final state) or else (2) both terminate in the same
--  final state. A compact way to express this is "if the first one
--  terminates in a particular state then so does the second, and vice
--  versa."
-- 두 명령이 행동 동치라는 말은 같은 상태에서 시작하면 둘 다 발산해 어떤 최종 상태에도 도달하지
-- 않거나, 둘 다 같은 최종 상태에서 종료한다는 뜻이다. 짧게 쓰면 “첫 번째가 어떤 상태에서 종료하면
-- 두 번째도 그 상태에서 종료하며, 그 역도 성립한다”이다.

instance : Equiv Com where
  equiv := fun c₁ c₂ =>
    ∀ {st st' : State},
    (st =[ c₁ ]=> st') ↔ st =[ c₂ ]=> st'

@[simp]
theorem Com.equiv_def {c₁ c₂ : Com} : c₁ ≃ c₂ ↔
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st') := by rfl

--   ----------------------------------------

--  _Quiz:_

--  Are these two programs equivalent?
-- 이 두 프로그램은 동치일까?
--
--      X := 1;
--      Y := 2
--
--  and
-- 그리고
--
--      Y := 2;
--      X := 1
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  What about these?
-- 다음 두 프로그램은 어떨까?
--
--      X := 1;
--      Y := 2
--
--  and
-- 그리고
--
--      X := 2;
--      Y := 1
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  What about these?
-- 다음 두 프로그램은 어떨까?
--
--      while (1 ≤ X) {
--        X := X + 1
--      }
--
--  and
-- 그리고
--
--      while (2 ≤ X) {
--        X := X + 1
--      }
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  These?
-- 이 둘은 어떨까?
--
--      while (true) {
--        while (false) { X := X + 1 }
--      }
--
--  and
-- 그리고
--
--      while (false) {
--        while (true) { X := X + 1 }
--      }
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------


-- (** ** Simple Examples *)
-- ** 간단한 예
--
-- (** For examples of command equivalence, let's start by looking at
--     a trivial equivalence involving [skip]: *)
-- 명령의 동치를 보여 주는 첫 예로 [skip]이 들어간 간단한 동치를 살펴보자.
--
-- Theorem skip_left : forall c,
--   cequiv
--     <{ skip; c }>
--     c.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros c st st'.
--   split; intros H.
--   - (* -> *)
--     inversion H. subst.
--     inversion H2. subst.
--     assumption.
--   - (* <- *)
--     apply E_Seq with st.
--     + apply E_Skip.
--     + assumption.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (skip_right)
-- **** 연습문제: 별 2개, 표준 (skip_right)
--
--     Prove that adding a [skip] _after_ a command also results in an
--     equivalent program *)
-- 어떤 명령 _뒤에_ [skip]을 덧붙여도 원래 프로그램과 동치임을 증명하라.
--
-- Theorem skip_right : forall c,
--   cequiv
--     <{ c; skip }>
--     c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Similarly, here is a simple equivalence that optimizes [if]
--     commands: *)
-- 비슷한 방식으로 [if] 명령을 최적화하는 간단한 동치도 얻을 수 있다.
--
-- Theorem if_true_simple : forall c1 c2,
--   cequiv
--     <{ if true then c1 else c2 end }>
--     c1.
-- Proof.
--   intros c1 c2.
--   split; intros H.
--   - (* -> *)
--     inversion H; subst.
--     + assumption.
--     + discriminate.
--   - (* <- *)
--     apply E_IfTrue.
--     + reflexivity.
--     + assumption.  Qed.
--
-- (** Of course, no programmer would write a conditional whose condition
--     is literally [true].  (At least, no human programmer -- compilers
--     and macro preprocessors do this sort of thing internally all the
--     time!) But they might write one whose condition is _equivalent_ to
--     true: *)
-- 조건 자리에 문자 그대로 [true]를 쓰는 프로그래머는 드물다. 적어도 사람이 직접 쓸 일은 거의
-- 없지만, 컴파일러나 매크로 전처기는 내부에서 이런 코드를 자주 만든다. 사람이 작성한 조건도 true와
-- _동치_일 수 있다.
--
-- (** _Theorem_: If [b] is equivalent to [true], then [if b then c1
--     else c2 end] is equivalent to [c1].
--    _Proof_:
-- _정리_: [b]가 [true]와 동치라면 [if b then c1 else c2 end]와 [c1]도 동치다. _증명_:
--      - ([->]) We must show, for all [st] and [st'], that if [st =[
--        if b then c1 else c2 end ]=> st'] then [st =[ c1 ]=> st'].
-- - ([->]) 모든 [st]와 [st']에 대해 [st =[ if b then c1 else c2 end ]=> st']이면
-- [st =[ c1 ]=> st']임을 보인다.
--
--        Proceed by cases on the rules that could possibly have been
--        used to show [st =[ if b then c1 else c2 end ]=> st'], namely
--        [E_IfTrue] and [E_IfFalse].
-- [st =[ if b then c1 else c2 end ]=> st']를 유도할 때 마지막으로 쓸 수 있는 규칙은 [E_IfTrue]와
-- [E_IfFalse]뿐이다. 두 경우를 나누어 보자.
--
--        - Suppose the final rule in the derivation of [st =[ if b
--          then c1 else c2 end ]=> st'] was [E_IfTrue].  We then have,
--          by the premises of [E_IfTrue], that [st =[ c1 ]=> st'].
--          This is exactly what we set out to prove.
-- - [st =[ if b then c1 else c2 end ]=> st']의 마지막 규칙이 [E_IfTrue]라고 하자. 그러면
-- [E_IfTrue]의 전제에서 바로 [st =[ c1 ]=> st']를 얻는다. 이것이 보이려던 결론이다.
--
--        - On the other hand, suppose the final rule in the derivation
--          of [st =[ if b then c1 else c2 end ]=> st'] was [E_IfFalse].
--          We then know that [beval st b = false] and [st =[ c2 ]=> st'].
-- - 이제 [st =[ if b then c1 else c2 end ]=> st']의 마지막 규칙이 [E_IfFalse]라고 하자. 그러면
-- [beval st b = false]이고 [st =[ c2 ]=> st']다.
--
--          Recall that [b] is equivalent to [true], i.e., forall [st],
--          [beval st b = beval st <{true}> ].  In particular, this means
--          that [beval st b = true], since [beval st <{true}> = true].  But
--          this is a contradiction, since [E_IfFalse] requires that
--          [beval st b = false].  Thus, the final rule could not have
--          been [E_IfFalse].
-- [b]가 [true]와 동치이므로 모든 [st]에서 [beval st b = beval st <{true}> ]이다.
-- [beval st <{true}> = true]이므로 [beval st b = true]가 된다. 그런데 [E_IfFalse]의 전제는
-- [beval st b = false]이므로 모순이다. 따라서 마지막 규칙은 [E_IfFalse]일 수 없다.
--
--      - ([<-]) We must show, for all [st] and [st'], that if
--        [st =[ c1 ]=> st'] then
--        [st =[ if b then c1 else c2 end ]=> st'].
-- - ([<-]) 모든 [st]와 [st']에 대해 [st =[ c1 ]=> st']이면
-- [st =[ if b then c1 else c2 end ]=> st']임을 보인다.
--
--        Since [b] is equivalent to [true], we know that [beval st b] =
--        [beval st <{true}> ] = [true].  Together with the assumption that
--        [st =[ c1 ]=> st'], we can apply [E_IfTrue] to derive
--        [st =[ if b then c1 else c2 end ]=> st'].  []
-- [b]가 [true]와 동치이므로 [beval st b] = [beval st <{true}> ] = [true]다. 가정
-- [st =[ c1 ]=> st']와 함께 [E_IfTrue]를 적용하면 [st =[ if b then c1 else c2 end ]=> st']를
-- 얻는다. []
--
--    Here is the formal version of this proof: *)
-- 이를 형식적으로 증명하면 다음과 같다.
--
-- Theorem if_true: forall b c1 c2,
--   bequiv b <{true}>  ->
--   cequiv
--     <{ if b then c1 else c2 end }>
--     c1.
-- Proof.
--   intros b c1 c2 Hb.
--   split; intros H.
--   - (* -> *)
--     inversion H; subst.
--     + (* b evaluates to true *)
-- b가 true로 평가되는 경우
--       assumption.
--     + (* b evaluates to false (contradiction) *)
-- b가 false로 평가되는 경우(모순)
--       unfold bequiv in Hb. simpl in Hb.
--       rewrite Hb in H5.
--       discriminate.
--   - (* <- *)
--     apply E_IfTrue; try assumption.
--     unfold bequiv in Hb. simpl in Hb.
--     apply Hb. Qed.
--
-- (** **** Exercise: 2 stars, standard, especially useful (if_false) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (if_false)
-- Theorem if_false : forall b c1 c2,
--   bequiv b <{false}> ->
--   cequiv
--     <{ if b then c1 else c2 end }>
--     c2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (swap_if_branches)
-- **** 연습문제: 별 3개, 표준 (swap_if_branches)
--
--     Show that we can swap the branches of an [if] if we also negate its
--     condition. *)
-- [if]의 조건을 부정하면서 두 분기를 서로 바꾸면 원래 명령과 동치임을 보여라.
--
-- Theorem swap_if_branches : forall b c1 c2,
--   cequiv
--     <{ if b   then c1 else c2 end }>
--     <{ if ~ b then c2 else c1 end }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** For [while] loops, we can give a similar pair of theorems.  A loop
--     whose guard is equivalent to [false] is equivalent to [skip],
--     while a loop whose guard is equivalent to [true] is equivalent to
--     [while true do skip end] (or any other non-terminating program). *)
-- [while] 루프에도 비슷한 정리 두 개가 성립한다. 반복 조건이 [false]와 동치인 루프는 [skip]과
-- 동치다. 조건이 [true]와 동치인 루프는 [while true do skip end]와 동치이며, 종료하지 않는 다른
-- 어떤 프로그램과도 동치다.
--
-- (** The first of these facts is easy. *)
-- 첫 번째 사실은 쉽게 증명할 수 있다.
--
-- Theorem while_false : forall b c,
--   bequiv b <{false}> ->
--   cequiv
--     <{ while b do c end }>
--     <{ skip }>.
-- Proof.
--   intros b c Hb. split; intros H.
--   - (* -> *)
--     inversion H; subst.
--     + (* E_WhileFalse *)
--       apply E_Skip.
--     + (* E_WhileTrue *)
--       rewrite Hb in H2. discriminate.
--   - (* <- *)
--     inversion H. subst.
--     apply E_WhileFalse.
--     apply Hb.  Qed.
--
-- (** **** Exercise: 2 stars, advanced, optional (while_false_informal)
-- **** 연습문제: 별 2개, 심화, 선택 (while_false_informal)
--
--     Write an informal proof of [while_false].
-- [while_false]의 증명을 자연어로 써 보라.
--
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
--
-- (** To prove the second fact, we need an auxiliary lemma stating that
--     [while] loops whose guards are equivalent to [true] never
--     terminate. *)
-- 두 번째 사실을 증명하려면 먼저 반복 조건이 [true]와 동치인 [while] 루프는 결코 종료하지 않는다는
-- 보조정리가 필요하다.
--
-- (** _Lemma_: If [b] is equivalent to [true], then it cannot be
--     the case that [st =[ while b do c end ]=> st'].
-- _보조정리_: [b]가 [true]와 동치이면 [st =[ while b do c end ]=> st']는 성립할 수 없다.
--
--     _Proof_: Suppose that [st =[ while b do c end ]=> st'].  We show,
--     by induction on a derivation of [st =[ while b do c end ]=> st'],
--     that this assumption leads to a contradiction. The only two cases
--     to consider are [E_WhileFalse] and [E_WhileTrue]; the others
--     are contradictory.
-- _증명_: [st =[ while b do c end ]=> st']라고 가정하고, 그 유도에 대한 귀납법으로 모순을 보인다.
-- [E_WhileFalse]와 [E_WhileTrue]만 살펴보면 된다. 다른 규칙으로는 이 결론을 유도할 수 없다.
--
--     - Suppose [st =[ while b do c end ]=> st'] is proved using rule
--       [E_WhileFalse].  Then by assumption [beval st b = false].  But
--       this contradicts the assumption that [b] is equivalent to
--       [true].
-- - [E_WhileFalse]로 [st =[ while b do c end ]=> st']를 유도했다고 하자. 그러면 전제에 따라
-- [beval st b = false]다. 이는 [b]가 [true]와 동치라는 가정에 어긋난다.
--
--     - Suppose [st =[ while b do c end ]=> st'] is proved using rule
--       [E_WhileTrue].  We must have:
-- - [E_WhileTrue]로 [st =[ while b do c end ]=> st']를 유도했다면 다음이 성립한다.
--
--       1. [beval st b = true], and
-- 1. [beval st b = true]다.
--       2. there is some [st0] such that [st =[ c ]=> st0] and
--          [st0 =[ while b do c end ]=> st'].
-- 2. 어떤 [st0]에 대해 [st =[ c ]=> st0]이고 [st0 =[ while b do c end ]=> st']다.
--       3. Also, we are given an induction hypothesis saying that
--          [st0 =[ while b do c end ]=> st'] leads to a contradiction,
-- 3. 귀납 가정에 따르면 [st0 =[ while b do c end ]=> st']에서 모순이 따른다.
--
--       We obtain a contradiction by 2 and 3. [] *)
-- 2와 3으로부터 모순을 얻는다. []
--
-- Lemma while_true_nonterm : forall b c st st',
--   bequiv b <{true}> ->
--   ~( st =[ while b do c end ]=> st' ).
-- Proof.
--   (* WORKED IN CLASS *)
--   intros b c st st' Hb.
--   intros H.
--   remember <{ while b do c end }> as cw eqn:Heqcw.
--   induction H;
--   (* Most rules don't apply; we rule them out by inversion: *)
-- 대부분의 규칙은 적용할 수 없으므로 역전으로 배제한다.
--   inversion Heqcw; subst; clear Heqcw.
--   (* The two interesting cases are the ones for while loops: *)
-- 남은 두 경우는 while 루프의 실행 규칙에 해당한다.
--   - (* E_WhileFalse *) (* contradictory -- b is always true! *)
-- b는 항상 true이므로 모순이다.
--     unfold bequiv in Hb.
--     (* [rewrite] is able to instantiate the quantifier in [st] *)
-- [rewrite]가 [st]에 대한 전칭변수에 알맞은 값을 채운다.
--     rewrite Hb in H. discriminate.
--   - (* E_WhileTrue *) (* immediate from the IH *)
-- 귀납 가정에서 바로 따른다.
--     apply IHceval2. reflexivity.  Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (while_true_nonterm_informal)
-- **** 연습문제: 별 2개, 표준, 선택 (while_true_nonterm_informal)
--
--     Explain what the lemma [while_true_nonterm] means in English.
-- [while_true_nonterm] 보조정리의 뜻을 영어 문장으로 설명하라.
--
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (while_true)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (while_true)
--
--     Prove the following theorem. _Hint_: You'll want to use
--     [while_true_nonterm] here. *)
-- 다음 정리를 증명하라. _힌트_: [while_true_nonterm]을 이용하라.
--
-- Theorem while_true : forall b c,
--   bequiv b <{true}>  ->
--   cequiv
--     <{ while b do c end }>
--     <{ while true do skip end }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** A more interesting fact about [while] commands is that any number
--     of copies of the body can be "unrolled" without changing meaning.
-- [while] 명령에는 더 흥미로운 성질도 있다. 본문을 몇 번이든 미리 펼쳐 써도 프로그램의 의미가
-- 달라지지 않는다.
--
--     Loop unrolling is an important transformation in any real
--     compiler, so its correctness is of more than just academic
--     interest! *)
-- 실제 컴파일러에서도 루프 펼치기는 중요한 프로그램 변환이므로, 그 정확성은 이론적인 관심사에
-- 그치지 않는다.
--
-- Theorem loop_unrolling : forall b c,
--   cequiv
--     <{ while b do c end }>
--     <{ if b then c ; while b do c end else skip end }>.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros b c st st'.
--   split; intros Hce.
--   - (* -> *)
--     inversion Hce; subst.
--     + (* loop doesn't run *)
-- 루프가 한 번도 실행되지 않는 경우
--       apply E_IfFalse.
--       * assumption.
--       * apply E_Skip.
--     + (* loop runs *)
-- 루프 본문이 실행되는 경우
--       apply E_IfTrue.
--       * assumption.
--       * apply E_Seq with (st' := st'0).
--         -- assumption.
--         -- assumption.
--   - (* <- *)
--     inversion Hce; subst.
--     + (* loop runs *)
-- 루프 본문이 실행되는 경우
--       inversion H5; subst.
--       apply E_WhileTrue with (st' := st'0).
--       * assumption.
--       * assumption.
--       * assumption.
--     + (* loop doesn't run *)
-- 루프가 한 번도 실행되지 않는 경우
--       inversion H5; subst. apply E_WhileFalse. assumption.  Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (seq_assoc) *)
-- **** 연습문제: 별 2개, 표준, 선택 (seq_assoc)
-- Theorem seq_assoc : forall c1 c2 c3,
--   cequiv <{(c1;c2);c3}> <{c1;(c2;c3)}>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Proving program properties involving assignments is one place
--     where the fact that we are treating equality on program states
--     extensionally (e.g., [x !-> m x ; m] and [m] are equal maps) comes
--     in handy. *)
-- 대입이 포함된 프로그램의 성질을 증명할 때는 상태의 같음을 외연적으로 다룬다는 점이 유용하다.
-- 예를 들어 [x !-> m x ; m]과 [m]은 모든 키에서 같은 값을 돌려주므로 같은 맵이다.
--
-- Theorem identity_assignment : forall x,
--   cequiv
--     <{ x := x }>
--     <{ skip }>.
-- Proof.
--   intros.
--   split; intro H; inversion H; subst; clear H.
--   - (* -> *)
--     rewrite t_update_same.
--     apply E_Skip.
--   - (* <- *)
--     assert (Hx : st' =[ x := x ]=> (x !-> st' x ; st')).
--     { apply E_Asgn. reflexivity. }
--     rewrite t_update_same in Hx.
--     apply Hx.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard, especially useful (assign_aequiv) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (assign_aequiv)
-- Theorem assign_aequiv : forall (X : string) (a : aexp),
--   aequiv <{ X }> a ->
--   cequiv <{ skip }> <{ X := a }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (equiv_classes) *)
-- **** 연습문제: 별 2개, 표준, 선택 (equiv_classes)
--
-- (** Given the following programs, group together those that are
--     equivalent in Imp. Your answer should be given as a list of lists,
--     where each sub-list represents a group of equivalent programs. For
--     example, if you think programs (a) through (h) are all equivalent
--     to each other, but not to (i), your answer should look like this:
-- 다음 프로그램 중 Imp에서 동치인 것끼리 묶어라. 답은 리스트의 리스트로 쓰고, 각 하위 리스트에는
-- 서로 동치인 프로그램을 넣는다. 예를 들어 (a)부터 (h)까지가 서로 동치이고 (i)만 이들과 동치가
-- 아니라고 생각한다면 다음처럼 적는다.
--
--        [ [prog_a;prog_b;prog_c;prog_d;prog_e;prog_f;prog_g;prog_h] ;
--          [prog_i] ]
--
--     Write down your answer below in the definition of
--     [equiv_classes]. *)
-- 아래 [equiv_classes]의 정의에 답을 써라.
--
-- Definition prog_a : com :=
--   <{ while X > 0 do
--        X := X + 1
--      end }>.
--
-- Definition prog_b : com :=
--   <{ if (X = 0) then
--        X := X + 1;
--        Y := 1
--      else
--        Y := 0
--      end;
--      X := X - Y;
--      Y := 0 }>.
--
-- Definition prog_c : com :=
--   <{ skip }> .
--
-- Definition prog_d : com :=
--   <{ while X <> 0 do
--        X := (X * Y) + 1
--      end }>.
--
-- Definition prog_e : com :=
--   <{ Y := 0 }>.
--
-- Definition prog_f : com :=
--   <{ Y := X + 1;
--      while X <> Y do
--        Y := X + 1
--      end }>.
--
-- Definition prog_g : com :=
--   <{ while true do
--        skip
--      end }>.
--
-- Definition prog_h : com :=
--   <{ while X <> X do
--        X := X + 1
--      end }>.
--
-- Definition prog_i : com :=
--   <{ while X <> Y do
--        X := Y + 1
--      end }>.
--
-- Definition equiv_classes : list (list com)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_equiv_classes : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)

--  ### Simple Examples
-- ### 간단한 예

namespace Com

--  For examples of command equivalence, let's start by looking at a
--  trivial equivalence involving `skip`.
-- 명령의 동치를 보여 주는 첫 예로 `skip`이 들어간 간단한 동치를 살펴보자.

theorem skip_left {c : Com} : imp { skip; c } ≃ c := by
  rw [equiv_def]
  intro st st''
  constructor
  · intro h
    inversion h with
    | seq st' h1 h2 =>
      inversion h1
      exact h2
  · intro h
    exact EvalR.seq EvalR.skip h

--  ### Exercise (2 stars): skip_right ⭐⭐
-- ### 연습문제(별 2개): skip_right ⭐⭐

--  Prove that adding a `skip` *after* a command also results in an
--  equivalent program.
-- 어떤 명령 _뒤에_ `skip`을 덧붙여도 원래 프로그램과 동치임을 증명하라.

theorem skip_right {c : Com} : imp { c; skip } ≃ c := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Similarly, here is a simple equivalence that optimizes `if` commands.
-- 비슷한 방식으로 `if` 명령을 최적화하는 간단한 동치도 얻을 수 있다.

theorem if_true_simple {c₁ c₂ : Com} :
    imp {if (true) {c₁} else {c₂}} ≃ c₁ := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | ifTrue hb hc => exact hc
    | ifFalse hb hc => simp at hb
  · intro h
    apply EvalR.ifTrue _ h
    simp

--  Of course, no programmer would write a conditional whose condition is
--  literally `true`. (At least, no human programmer - compilers and macro
--  preprocessors do this sort of thing internally all the time!) But they
--  might write one whose condition is *equivalent* to `true`:
-- 개발자가 조건 자리에 문자 그대로 `true`를 써서 조건문을 만드는 일은 드물다. 적어도 사람이 직접
-- 그렇게 쓰지는 않지만 컴파일러나 매크로 전처리기는 내부적으로 이런 코드를 흔히 만든다. 한편
-- 사람이 쓴 조건식도 `true`와 동치일 수 있다.
--
--  *Theorem*: If `b` is equivalent to `true`, then `if (b) {c₁} else {c₂}`
--  is equivalent to `c₁`. *Proof*:
-- *정리*: `b`가 `true`와 동치이면 `if (b) {c₁} else {c₂}`는 `c₁`과 동치다. 이를 증명해 보자.
--  - (`→`) We must show, for all `st` and `st'`, that if
--    `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'` then `st =[ c₁ ]=> st'`.
-- - (`→`) 모든 `st`와 `st'`에 대해 `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`이면
-- `st =[ c₁ ]=> st'`임을 보인다.
--
--    Proceed by cases on the rules that could possibly have been used to
--    show `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`, namely
--    `Com.EvalR.ifTrue` and `Com.EvalR.ifFalse`.
-- `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`를 유도할 때 마지막으로 쓸 수 있는 규칙은
-- `Com.EvalR.ifTrue`와 `Com.EvalR.ifFalse`뿐이다. 두 경우를 나누어 보자.
--    - Suppose the final rule in the derivation of
--      `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'` was `Com.EvalR.ifTrue`.
--      We then have, by the premises of `Com.EvalR.ifTrue`, that
--      `st =[ c₁ ]=> st'`. This is exactly what we set out to prove.
-- - `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`의 마지막 규칙이 `Com.EvalR.ifTrue`라고 하자.
-- 그러면 `Com.EvalR.ifTrue`의 전제에서 바로 `st =[ c₁ ]=> st'`를 얻는다. 이것이 보이려던 결론이다.
--
--    - On the other hand, suppose the final rule in the derivation of
--      `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'` was
--      `Com.EvalR.ifFalse`. We then know that `b.eval st = false` and
--      `st =[ c₂ ]=> st'`.
-- - 이제 `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`의 마지막 규칙이 `Com.EvalR.ifFalse`라고 하자.
-- 그러면 `b.eval st = false`이고 `st =[ c₂ ]=> st'`다.
--
--      Recall that `b` is equivalent to `true`, i.e., for all `st`,
--      `b.eval st = (bexp {true}).eval st`. In particular, this means that
--      `b.eval st = true`, since `(bexp {true}).eval st = true`. But this
--      is a contradiction, since `Com.EvalR.ifFalse` requires that
--      `b.eval st = false`. Thus, the final rule could not have been
--      `Com.EvalR.ifFalse`.
-- `b`가 `true`와 동치이므로 모든 `st`에서 `b.eval st = (bexp {true}).eval st`이다.
-- `(bexp {true}).eval st = true`이므로 `b.eval st = true`가 된다. 그런데 `Com.EvalR.ifFalse`의
-- 전제는 `b.eval st = false`이므로 모순이다. 따라서 마지막 규칙은 `Com.EvalR.ifFalse`일 수 없다.
--
--  - (`←`) We must show, for all `st` and `st'`, that if
--    `st =[ c₁ ]=> st'` then `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`.
-- - (`←`) 모든 `st`와 `st'`에 대해 `st =[ c₁ ]=> st'`이면
-- `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`임을 보인다.
--
--    Since `b` is equivalent to `true`, we know that
--    `b.eval st = (bexp {true}).eval st = true`. Together with the
--    assumption that `st =[ c₁ ]=> st'`, we can apply `Com.EvalR.ifTrue`
--    to derive `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`.
-- `b`가 `true`와 동치이므로 `b.eval st = (bexp {true}).eval st = true`다. 여기에 가정
-- `st =[ c₁ ]=> st'`를 결합하고 `Com.EvalR.ifTrue`를 적용하면
-- `st =[ imp {if (b) {c₁} else {c₂}} ]=> st'`를 얻는다.
--
--  Here is the formal version of this proof:
-- 이를 형식적으로 증명하면 다음과 같다.

theorem if_true {b : Bexp} {c₁ c₂ : Com} (hb : bexp {true} ≃ b ) :
    imp {if (b) {c₁} else {c₂}} ≃ c₁ := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h <;> simp_all
  · intro h
    apply EvalR.ifTrue _ h
    simp_all

--  ### Exercise (2 stars): if_false_equiv ⭐⭐
-- ### 연습문제(별 2개): if_false_equiv ⭐⭐

theorem if_false {b : Bexp} {c₁ c₂ : Com} (hb : bexp {false} ≃ b) :
    imp {if (b) {c₁} else {c₂}} ≃ c₂ := by
  sorry

--  ### Exercise (3 stars): swap_if_branches ⭐⭐⭐
-- ### 연습문제(별 3개): swap_if_branches ⭐⭐⭐

--  Show that we can swap the branches of an `if` if we also negate its
--  condition.
-- `if`의 조건을 부정하면서 두 분기를 서로 바꾸면 원래 명령과 동치임을 보여라.

theorem swap_if_branches {b : Bexp} {c₁ c₂ : Com} :
    imp {if (b) {c₁} else {c₂}} ≃
    imp {if (¬ b) {c₂} else {c₁}} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  For `while` loops, we can give a similar pair of theorems. A loop whose
--  guard is equivalent to `false` is equivalent to `skip`, while a loop
--  whose guard is equivalent to `true` is equivalent to
--  `while (true) {skip}` (or any other non-terminating program).
-- `while` 루프에도 비슷한 정리 두 개가 성립한다. 반복 조건이 `false`와 동치인 루프는 `skip`과
-- 동치다. 조건이 `true`와 동치인 루프는 `while (true) {skip}`와 동치이며, 종료하지 않는 다른 어떤
-- 프로그램과도 동치다.
--
--  The first of these facts is easy.
-- 첫 번째 사실은 쉽게 증명할 수 있다.

theorem while_false {b : Bexp} {c : Com} (hb : b ≃ bexp {false}) :
    imp {while (b) {c}} ≃ imp {skip} := by
  rw [equiv_def]
  intro st st''
  constructor
  · intro h
    inversion h with
    | whileFalse => exact EvalR.skip
    | whileTrue st' hb' hc hloop =>
      simp_all
  · intro h
    inversion h
    apply EvalR.whileFalse
    simp_all

--  ### Exercise (2 stars): while_false_informal (Advanced, Optional) ⭐⭐
-- ### 연습문제(별 2개): while_false_informal (고급, 선택) ⭐⭐

--  Write an informal proof of `while_false`.
-- `while_false`의 증명을 자연어로 써 보라.

--  (End of exercise)
-- (연습문제 끝)

--  To prove the second fact, we need an auxiliary lemma stating that
--  `while` loops whose guards are equivalent to `true` never terminate.
-- 두 번째 사실을 증명하려면 먼저 반복 조건이 `true`와 동치인 `while` 루프는 결코 종료하지 않는다는
-- 보조정리가 필요하다.
--
--  *Lemma*: If `b` is equivalent to `true`, then it cannot be the case
--  that `st =[ while (b) {c} ]=> st'`.
-- *보조정리*: `b`가 `true`와 동치라면 `st =[ while (b) {c} ]=> st'`는 성립할 수 없다.
--
--  *Proof*: Suppose that `st =[ while (b) {c} ]=> st'`. We show, by
--  induction on a derivation of `st =[ while (b) {c} ]=> st'`, that this
--  assumption leads to a contradiction. The only two cases to consider are
--  `Com.EvalR.whileFalse` and `Com.EvalR.whileTrue`; the others are
--  contradictory.
-- *증명*: `st =[ while (b) {c} ]=> st'`라고 가정하자. `st =[ while (b) {c} ]=> st'`의 유도에 대한
-- 귀납법으로 모순을 보인다. 살펴볼 경우는 `Com.EvalR.whileFalse`와 `Com.EvalR.whileTrue`뿐이다.
-- 다른 경우는 명령의 형태부터 모순된다.
--  - Suppose `st =[ while (b) {c} ]=> st'` is proved using rule
--    `Com.EvalR.whileFalse`. Then by assumption `b.eval st = false`. But
--    this contradicts the assumption that `b` is equivalent to `true`.
-- - `Com.EvalR.whileFalse`로 `st =[ while (b) {c} ]=> st'`를 유도했다고 하자. 그러면 전제에 따라
-- `b.eval st = false`다. 이는 `b`가 `true`와 동치라는 가정에 어긋난다.
--
--  - Suppose `st =[ while (b) {c} ]=> st'` is proved using rule
--    `Com.EvalR.whileTrue`. We must have:
-- - `Com.EvalR.whileTrue`로 `st =[ while (b) {c} ]=> st'`를 유도했다면 다음이 성립한다.
--    1. `b.eval st = true`, and
-- 1. `b.eval st = true`다.
--    2. there is some `st₀` such that `st =[ c ]=> st₀` and
--       `st₀ =[ while (b) {c} ]=> st'`.
-- 2. 어떤 `st₀`에 대해 `st =[ c ]=> st₀`이고 `st₀ =[ while (b) {c} ]=> st'`다.
--    3. Also, we are given an induction hypothesis saying that
--       `st₀ =[ while (b) {c} ]=> st'` leads to a contradiction.
-- 3. 귀납 가정에 따르면 `st₀ =[ while (b) {c} ]=> st'`에서 모순이 따른다.
--
--    We obtain a contradiction by 2 and 3.
-- 2와 3으로부터 모순을 얻는다.

theorem while_true_nonterm {b : Bexp} {c : Com} {st st' : State}
    (hb : b ≃ bexp {true}) :
    ¬ st =[ while (b) {c} ]=> st' := by
  intro contra
  generalize heq : (imp {while (b) {c}}) = com at contra
  induction contra with
  | whileFalse hb' =>
    injection heq with hbeq hceq
    subst hbeq
    simp_all -- hb and hb' are contradictory
-- hb와 hb'는 서로 모순된다.
  | whileTrue hb' hc' hwhile ih1 ih2 =>
    exact ih2 heq
  | skip | asgn | seq | ifTrue | ifFalse =>
    -- `heq` says that different commands are equal
-- `heq`는 서로 다른 명령이 같다고 말한다.
    contradiction

--  ### Exercise (2 stars): while_true_nonterm_informal (Optional) ⭐⭐
-- ### 연습문제(별 2개): while_true_nonterm_informal (선택) ⭐⭐

--  Explain what the lemma `while_true_nonterm` means in English.
-- `while_true_nonterm` 보조정리의 뜻을 영어 문장으로 설명하라.

--  ### Exercise (2 stars): while_true ⭐⭐
-- ### 연습문제(별 2개): while_true ⭐⭐

--  Prove the following theorem. *Hint*: You'll want to use
--  `while_true_nonterm` here.
-- 다음 정리를 증명하라. _힌트_: `while_true_nonterm`을 이용하라.

theorem while_true {b : Bexp} {c : Com} (hb : b ≃ bexp {true}) :
    imp {while (b) {c}} ≃ imp {while (true) {skip}} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  A more interesting fact about `while` commands is that any number of
--  copies of the body can be "unrolled" without changing meaning.
-- `while` 명령에는 더 흥미로운 성질도 있다. 본문을 몇 번이든 미리 펼쳐 써도 프로그램의 의미가
-- 달라지지 않는다.
--
--  Loop unrolling is an important transformation in any real compiler, so
--  its correctness is of more than just academic interest!
-- 실제 컴파일러에서도 루프 펼치기는 중요한 프로그램 변환이므로, 그 정확성은 이론적인 관심사에
-- 그치지 않는다.

theorem loop_unrolling {b : Bexp} {c : Com} :
    imp { while (b) {c} } ≃
    imp {
      if (b) {c} else {skip};
      while (b) {c}
    } := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | whileFalse hb =>
      apply EvalR.seq (st' := st)
      · exact EvalR.ifFalse hb EvalR.skip
      · exact EvalR.whileFalse hb
    | whileTrue stmid hb hc hloop =>
      apply EvalR.seq _ hloop
      exact EvalR.ifTrue hb hc
  · intro h
    inversion h with
    | seq stmid h1 h2 =>
      inversion h1 with
      | ifTrue hb hc =>
        exact EvalR.whileTrue hb hc h2
      | ifFalse hb hc =>
        inversion hc
        exact h2

--  ### Exercise (2 stars): seq_assoc (Optional) ⭐⭐
-- ### 연습문제(별 2개): seq_assoc (선택) ⭐⭐

theorem seq_assoc {c₁ c₂ c₃ : Com} :
  imp {~(imp {c₁; c₂}); c₃} ≃ imp {c₁; c₂; c₃} := by
    sorry

--  (End of exercise)
-- (연습문제 끝)

--  Proving program properties involving assignments is one place where the
--  fact that we are treating equality on program states extensionally
--  (e.g., `x →ₜ m[x] ; m` and `m` are equal maps) comes in handy.
-- 대입이 포함된 프로그램의 성질을 증명할 때는 상태의 같음을 외연적으로 다룬다는 점이 유용하다.
-- 예를 들어 `x →ₜ m[x] ; m`과 `m`은 모든 키에서 같은 값을 돌려주므로 같은 맵이다.

theorem identity_assignment {x : Ident} :
    imp { x := ~(.id x) } ≃ imp { skip } := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    inversion h with
    | asgn n h =>
      subst h
      simp only [Aexp.eval_id, TotalMap.update_same]
      exact Com.EvalR.skip
  · intro h
    inversion h
    have h' : st =[ x := ~(.id x) ]=> x →ₜ st[x] ; st := by
      apply Com.EvalR.asgn
      simp
    simp_all [TotalMap.update_same]

--  ### Exercise (2 stars): assign_equiv ⭐⭐
-- ### 연습문제(별 2개): assign_equiv ⭐⭐

theorem assign_equiv {x : Ident} {a : Aexp} (ha : .id x ≃ a) :
    imp { skip } ≃ imp { x := a } := by
  sorry

--  ### Exercise (2 stars): equiv_classes (Optional) ⭐⭐
-- ### 연습문제(별 2개): equiv_classes (선택) ⭐⭐

--  Given the following programs, group together those that are equivalent
--  in Imp. Your answer should be given as a list of lists, where each
--  sub-list represents a group of equivalent programs. For example, if you
--  think programs (a) through (h) are all equivalent to each other, but
--  not to (i), your answer should look like this:
-- 다음 프로그램 중 Imp에서 동치인 것끼리 묶어라. 답은 리스트의 리스트로 쓰고, 각 하위 리스트에는
-- 서로 동치인 프로그램을 넣는다. 예를 들어 (a)부터 (h)까지가 서로 동치이고 (i)만 이들과 동치가
-- 아니라고 생각한다면 다음처럼 적는다.

--  [ [progA, progB, progC, progD, progE, progF, progG, progH], [progI] ]

--  Write down your answer below in the definition of `equiv_classes`.
-- 아래 `equiv_classes`의 정의에 답을 써라.

def progA : Com :=
  imp {
    while (X > 0) {
       X := X + 1
    }
  }

def progB : Com :=
  imp {
    if (X = 0) {
       X := X + 1;
       Y := 1
     } else {
       Y := 0
     };
     X := X - Y;
     Y := 0
  }

def progC : Com :=
  imp { skip }

def progD : Com :=
  imp {
    while (X ≠ 0) {
       X := (X * Y) + 1
    }
  }

def progE : Com :=
  imp { Y := 0 }

def progF : Com :=
  imp {
    Y := X + 1;
    while (X ≠ Y) {
      Y := X + 1
    }
  }

def progG : Com :=
  imp {
    while (true) {
      skip
    }
  }

def progH : Com :=
  imp {
    while (X ≠ X) {
      X := X + 1
    }
  }

def progI : Com :=
  imp {
    while (X ≠ Y) {
      X := Y + 1
    }
  }

def equiv_classes : List (List Com) := sorry


-- (** * Properties of Behavioral Equivalence *)
-- * 동작 동치의 성질
--
-- (** We next consider some fundamental properties of program
--     equivalence. *)
-- 이제 프로그램 동치의 기본 성질을 살펴보자.
--
-- (* ================================================================= *)

--  ## Properties of Behavioral Equivalence
-- ## 동작 동치의 성질

--  We next consider some fundamental properties of program equivalence.
-- 이제 프로그램 동치의 기본 성질을 살펴보자.


-- (** ** Behavioral Equivalence is an Equivalence *)
-- ** 동작 동치는 동치 관계다
--
-- (** First, let's verify that the equivalences on [aexps], [bexps], and
--     [com]s really are _equivalences_ -- i.e., that they are reflexive,
--     symmetric, and transitive.  The proofs are all easy. *)
-- 먼저 [aexps], [bexps], [com] 각각에 정의한 동치가 실제로 _동치 관계_인지 확인한다. 반사성,
-- 대칭성, 추이성을 각각 보이면 된다. 모두 쉽게 증명할 수 있다.
--
-- Lemma refl_aequiv : forall (a : aexp),
--   aequiv a a.
-- Proof.
--   intros a st. reflexivity.  Qed.
--
-- Lemma sym_aequiv : forall (a1 a2 : aexp),
--   aequiv a1 a2 -> aequiv a2 a1.
-- Proof.
--   intros a1 a2 H. intros st. symmetry. apply H.  Qed.
--
-- Lemma trans_aequiv : forall (a1 a2 a3 : aexp),
--   aequiv a1 a2 -> aequiv a2 a3 -> aequiv a1 a3.
-- Proof.
--   unfold aequiv. intros a1 a2 a3 H12 H23 st.
--   rewrite (H12 st). rewrite (H23 st). reflexivity.  Qed.
--
-- Lemma refl_bequiv : forall (b : bexp),
--   bequiv b b.
-- Proof.
--   unfold bequiv. intros b st. reflexivity.  Qed.
--
-- Lemma sym_bequiv : forall (b1 b2 : bexp),
--   bequiv b1 b2 -> bequiv b2 b1.
-- Proof.
--   unfold bequiv. intros b1 b2 H. intros st. symmetry. apply H.  Qed.
--
-- Lemma trans_bequiv : forall (b1 b2 b3 : bexp),
--   bequiv b1 b2 -> bequiv b2 b3 -> bequiv b1 b3.
-- Proof.
--   unfold bequiv. intros b1 b2 b3 H12 H23 st.
--   rewrite (H12 st). rewrite (H23 st). reflexivity.  Qed.
--
-- Lemma refl_cequiv : forall (c : com),
--   cequiv c c.
-- Proof.
--   unfold cequiv. intros c st st'. reflexivity.  Qed.
--
-- Lemma sym_cequiv : forall (c1 c2 : com),
--   cequiv c1 c2 -> cequiv c2 c1.
-- Proof.
--   unfold cequiv. intros c1 c2 H st st'.
--   rewrite H. reflexivity.
-- Qed.
--
-- Lemma trans_cequiv : forall (c1 c2 c3 : com),
--   cequiv c1 c2 -> cequiv c2 c3 -> cequiv c1 c3.
-- Proof.
--   unfold cequiv. intros c1 c2 c3 H12 H23 st st'.
--   rewrite H12. apply H23.
-- Qed.
--
-- (* ================================================================= *)

--  ### Behavioral Equivalence is an Equivalence
-- ### 동작 동치는 동치 관계다

--  First, let's verify that the equivalences on `Aexp`s, `Bexp`s, and
--  `Com`s really are *equivalences* - i.e., that they are reflexive,
--  symmetric, and transitive. These proofs are all easy.
-- 우선 `Aexp`, `Bexp`, `Com`에 정의한 동치가 실제로 동치 관계인지 확인하자. 즉 반사성, 대칭성,
-- 추이성을 확인하면 된다. 세 성질 모두 쉽게 증명할 수 있다.
--
--  We also tag each reflexivity lemma with the `@[refl]` attribute: this
--  lets the `rfl` tactic close a goal like `c ≃ c` directly, just as it
--  closes `c = c`. Likewise, we tag each symmetry lemma with the `@[symm]`
--  attribute, which lets the `symm` tactic swap the two sides of a goal or
--  hypothesis stated with `≃`, exactly as it does for `=`.
-- 각 반사성 보조정리에 `@[refl]`을 붙이면 `rfl`이 `c = c`를 닫듯이 `c ≃ c`도 바로 닫을 수 있다.
-- 마찬가지로 대칭성 보조정리에 `@[symm]`을 붙이면 `symm`이 `=`에서처럼 `≃`로 쓴 목표나 가설의
-- 양변을 바꾼다.

end Com

@[refl]
theorem Aexp.equiv_refl (a : Aexp) : a ≃ a := by simp_all
@[symm]
theorem Aexp.equiv_symm {a₁ a₂ : Aexp} (h : a₁ ≃ a₂) :
    a₂ ≃ a₁ := by simp_all
theorem Aexp.equiv_trans {a₁ a₂ a₃ : Aexp} (h₁ : a₁ ≃ a₂)
    (h₂ : a₂ ≃ a₃) : a₁ ≃ a₃ := by simp_all

@[refl]
theorem Bexp.equiv_refl {b : Bexp} : b ≃ b := by simp_all
@[symm]
theorem Bexp.equiv_symm {b₁ b₂ : Bexp} (h : b₁ ≃ b₂) :
    b₂ ≃ b₁ := by simp_all
theorem Bexp.equiv_trans {b₁ b₂ b₃ : Bexp} (h₁ : b₁ ≃ b₂)
    (h₂ : b₂ ≃ b₃) : b₁ ≃ b₃ := by simp_all

@[refl]
theorem Com.equiv_refl {c : Com} : c ≃ c := by simp_all
@[symm]
theorem Com.equiv_symm {c₁ c₂ : Com} (h : c₁ ≃ c₂) :
    c₂ ≃ c₁ := by simp_all
theorem Com.equiv_trans {c₁ c₂ c₃ : Com} (h₁ : c₁ ≃ c₂)
    (h₂ : c₂ ≃ c₃) : c₁ ≃ c₃ := by simp_all

--  Lean has a standard library definition for relations that are
--  equivalences, unsurprisingly called `Equivalence`. To show that a
--  relation is an `Equivalence`, one need only supply proofs of the three
--  properties above:
-- Lean 표준 라이브러리에는 동치 관계를 나타내는 `Equivalence`가 정의되어 있다. 어떤 관계가
-- `Equivalence`임을 보이려면 앞의 세 성질에 대한 증명만 주면 된다.

theorem Com.equiv_equivalence : Equivalence (Equiv.equiv (α := Com)) where
  refl := @Com.equiv_refl
  symm := Com.equiv_symm
  trans := Com.equiv_trans


-- (** ** Behavioral Equivalence Is a Congruence *)
-- ** 동작 동치는 합동 관계다
--
-- (** Less obviously, behavioral equivalence is also a _congruence_.
--     That is, the equivalence of two subprograms implies the
--     equivalence of the larger programs in which they are embedded:
-- 한 걸음 더 나아가면 동작 동치는 _합동 관계_이기도 하다. 두 부분 프로그램이 동치이면 이들을 같은
-- 자리에 넣어 만든 더 큰 프로그램도 동치다.
--
--                  aequiv a a'
--          -------------------------
--          cequiv (x := a) (x := a')
--
--               cequiv c1 c1'
--               cequiv c2 c2'
--          --------------------------
--          cequiv (c1;c2) (c1';c2')
--
--     ... and so on for the other forms of commands. *)
-- 다른 형태의 명령에도 같은 방식으로 적용할 수 있다.
--
-- (** (Note that we are using the inference rule notation here not
--     as part of an inductive definition, but simply to write down some
--     valid implications in a readable format. We prove these
--     implications below.) *)
-- 여기서 추론 규칙 표기는 성립하는 함의를 읽기 쉽게 나타내기 위해 썼다. 귀납적 정의를 새로 도입한
-- 것은 아니다. 이 함의들은 아래에서 증명한다.
--
-- (** We will see a concrete example of why these congruence
--     properties are important in the following section (in the proof of
--     [fold_constants_com_sound]), but the main idea is that they allow
--     us to replace a small part of a large program with an equivalent
--     small part and know that the whole large programs are equivalent
--     _without_ doing an explicit proof about the parts that didn't
--     change -- i.e., the "proof burden" of a small change to a large
--     program is proportional to the size of the change, not the
--     program! *)
-- 다음 절의 [fold_constants_com_sound] 증명에서 합동성이 왜 중요한지 볼 수 있다. 큰 프로그램의
-- 작은 부분을 그와 동치인 코드로 교체하면, 바뀌지 않은 부분을 다시 증명할 필요 _없이_ 전체
-- 프로그램의 동치를 알 수 있다. 작은 변경을 검증하는 데 드는 수고는 전체 프로그램의 크기가 아니라
-- 변경한 부분의 크기에 비례한다.
--
-- Theorem CAsgn_congruence : forall x a a',
--   aequiv a a' ->
--   cequiv <{x := a}> <{x := a'}>.
-- Proof.
--   intros x a a' Heqv st st'.
--   split; intros Hceval.
--   - (* -> *)
--     inversion Hceval. subst. apply E_Asgn.
--     rewrite Heqv. reflexivity.
--   - (* <- *)
--     inversion Hceval. subst. apply E_Asgn.
--     rewrite Heqv. reflexivity.  Qed.
--
-- (** The congruence property for loops is a little more interesting,
--     since it requires induction.
-- 루프의 합동성을 보일 때는 귀납법이 필요해 증명이 조금 더 흥미롭다.
--
--     _Theorem_: Equivalence is a congruence for [while] -- that is, if
--     [b] is equivalent to [b'] and [c] is equivalent to [c'], then
--     [while b do c end] is equivalent to [while b' do c' end].
-- _정리_: [while]은 동치를 보존한다. 즉 [b]와 [b']가 동치이고 [c]와 [c']가 동치이면
-- [while b do c end]와 [while b' do c' end]도 동치다.
--
--     _Proof_: Suppose [b] is equivalent to [b'] and [c] is
--     equivalent to [c'].  We must show, for every [st] and [st'], that
--     [st =[ while b do c end ]=> st'] iff [st =[ while b' do c'
--     end ]=> st'].  We consider the two directions separately.
-- _증명_: [b]와 [b']가 동치이고 [c]와 [c']가 동치라고 하자. 모든 [st]와 [st']에 대해
-- [st =[ while b do c end ]=> st']와 [st =[ while b' do c' end ]=> st']가 동치임을 보여야 한다. 두
-- 방향을 나누어 증명한다.
--
--       - ([->]) We show that [st =[ while b do c end ]=> st'] implies
--         [st =[ while b' do c' end ]=> st'], by induction on a
--         derivation of [st =[ while b do c end ]=> st'].  The only
--         nontrivial cases are when the final rule in the derivation is
--         [E_WhileFalse] or [E_WhileTrue].
-- - ([->]) [st =[ while b do c end ]=> st']의 유도에 대한 귀납법으로,
-- [st =[ while b do c end ]=> st']이면 [st =[ while b' do c' end ]=> st']임을 보인다. 마지막
-- 규칙이 [E_WhileFalse]나 [E_WhileTrue]인 경우만 살펴보면 된다.
--
--           - [E_WhileFalse]: In this case, the form of the rule gives us
--             [beval st b = false] and [st = st'].  But then, since
--             [b] and [b'] are equivalent, we have [beval st b' =
--             false], and [E_WhileFalse] applies, giving us
--             [st =[ while b' do c' end ]=> st'], as required.
-- - [E_WhileFalse]: 이 규칙에 따르면 [beval st b = false]이고 [st = st']다. [b]와 [b']가
-- 동치이므로 [beval st b' = false]다. 따라서 [E_WhileFalse]를 적용하면 원하는 결론
-- [st =[ while b' do c' end ]=> st']를 얻는다.
--
--           - [E_WhileTrue]: The form of the rule now gives us [beval st
--             b = true], with [st =[ c ]=> st'0] and [st'0 =[ while
--             b do c end ]=> st'] for some state [st'0], with the
-- - [E_WhileTrue]: 이 규칙에 따르면 [beval st b = true]이고, 어떤 상태 [st'0]에 대해
-- [st =[ c ]=> st'0]와 [st'0 =[ while b do c end ]=> st']가 성립한다. 이때 귀납 가정은 다음과
-- 같다.
--             induction hypothesis [st'0 =[ while b' do c' end ]=>
--             st'].
--
--             Since [c] and [c'] are equivalent, we know that [st =[
--             c' ]=> st'0].  And since [b] and [b'] are equivalent,
--             we have [beval st b' = true].  Now [E_WhileTrue] applies,
--             giving us [st =[ while b' do c' end ]=> st'], as
--             required.
-- [c]와 [c']가 동치이므로 [st =[ c' ]=> st'0]이고, [b]와 [b']가 동치이므로 [beval st b' = true]다.
-- 이제 [E_WhileTrue]를 적용하면 원하는 결론 [st =[ while b' do c' end ]=> st']를 얻는다.
--
--       - ([<-]) Similar. [] *)
--
-- Theorem CWhile_congruence : forall b b' c c',
--   bequiv b b' -> cequiv c c' ->
--   cequiv <{ while b do c end }> <{ while b' do c' end }>.
-- Proof.
--   (* WORKED IN CLASS *)
--
--   (* We will prove one direction in an "assert"
--      in order to reuse it for the converse. *)
-- 역방향에서도 재사용할 수 있도록 한 방향을 먼저 "assert"로 증명한다.
--   assert (A: forall (b b' : bexp) (c c' : com) (st st' : state),
--              bequiv b b' -> cequiv c c' ->
--              st =[ while b do c end ]=> st' ->
--              st =[ while b' do c' end ]=> st').
--   { unfold bequiv,cequiv.
--     intros b b' c c' st st' Hbe Hc1e Hce.
--     remember <{ while b do c end }> as cwhile
--       eqn:Heqcwhile.
--     induction Hce; inversion Heqcwhile; subst.
--     + (* E_WhileFalse *)
--       apply E_WhileFalse. rewrite <- Hbe. apply H.
--     + (* E_WhileTrue *)
--       apply E_WhileTrue with (st' := st').
--       * (* show loop runs *) rewrite <- Hbe. apply H.
-- 루프의 반복 조건이 참임을 보인다.
--       * (* body execution *)
-- 본문의 실행
--         apply (Hc1e st st').  apply Hce1.
--       * (* subsequent loop execution *)
-- 이어지는 루프의 실행
--         apply IHHce2. reflexivity. }
--
--   intros. split.
--   - apply A; assumption.
--   - apply A.
--     + apply sym_bequiv. assumption.
--     + apply sym_cequiv. assumption.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard, optional (CSeq_congruence) *)
-- **** 연습문제: 별 3개, 표준, 선택 (CSeq_congruence)
-- Theorem CSeq_congruence : forall c1 c1' c2 c2',
--   cequiv c1 c1' -> cequiv c2 c2' ->
--   cequiv <{ c1;c2 }> <{ c1';c2' }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (CIf_congruence) *)
-- **** 연습문제: 별 3개, 표준 (CIf_congruence)
-- Theorem CIf_congruence : forall b b' c1 c1' c2 c2',
--   bequiv b b' -> cequiv c1 c1' -> cequiv c2 c2' ->
--   cequiv <{ if b then c1 else c2 end }>
--          <{ if b' then c1' else c2' end }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** For example, here are two programs and a proof of their
--     equivalence using these congruence theorems... *)
-- 다음은 합동성 정리를 사용해 두 프로그램이 동치임을 증명하는 예다.
--
-- Example congruence_example:
--   cequiv
--     (* Program 1: *)
-- 첫 번째 프로그램
--     <{ X := 0;
--        if X = 0 then Y := 0
--        else Y := 42 end }>
--     (* Program 2: *)
-- 두 번째 프로그램
--     <{ X := 0;
--        if X = 0 then Y := X - X   (* <--- Changed here *)
--        else Y := 42 end }>.
-- Proof.
--   apply CSeq_congruence.
--   - apply refl_cequiv.
--   - apply CIf_congruence.
--     + apply refl_bequiv.
--     + apply CAsgn_congruence. unfold aequiv. simpl.
--       symmetry. apply sub_diag.
--     + apply refl_cequiv.
-- Qed.
--
-- (** **** Exercise: 3 stars, advanced (not_congr)
-- **** 연습문제: 별 3개, 심화 (not_congr)
--
--     We've shown that the [cequiv] relation is both an equivalence and
--     a congruence on commands.  Can you think of a relation on commands
--     that is an equivalence but _not_ a congruence?  Write down the
--     relation (formally), together with an informal sketch of a proof
--     that it is an equivalence and a counterexample showing it is not a
-- [cequiv]가 명령에 대한 동치 관계이자 합동 관계임을 보였다. 동치 관계이면서 합동 관계는 _아닌_
-- 명령 사이의 관계를 찾을 수 있는가? 그 관계를 형식적으로 정의하고 동치 관계임을 보이는 비형식적인
-- 증명의 개요와 합동성이 깨지는 반례를 써라.
--     congruence. *)
--
-- (* FILL IN HERE *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_not_congr : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)

--  ### Behavioral Equivalence is a Congruence
-- ### 동작 동치는 합동 관계다

--  Less obviously, behavioral equivalence is also a *congruence*. That is,
--  the equivalence of two subprograms implies the equivalence of the
--  larger programs in which they are embedded:
-- 한 걸음 더 나아가면 동작 동치는 _합동 관계_이기도 하다. 두 부분 프로그램이 동치이면 이들을 같은
-- 자리에 넣어 만든 더 큰 프로그램도 동치다.
--
--             a ≃ a'
--      ----------------------
--      (x := a) ≃ (x := a')
--
--            c₁ ≃ c₁'
--            c₂ ≃ c₂'
--      ----------------------
--      (c₁; c₂) ≃ (c₁'; c₂')
--
--  ... and so on for the other forms of commands.
-- 다른 형태의 명령에도 같은 방식으로 적용할 수 있다.
--
--  (Note that we are using the inference rule notation here not as part of
--  an inductive definition, but simply to write down some valid
--  implications in a readable format. We prove these implications below.)
-- 여기서 추론 규칙 표기는 성립하는 함의를 읽기 쉽게 나타내기 위해 썼다. 귀납적 정의를 새로 도입한
-- 것은 아니다. 이 함의들은 아래에서 증명한다.
--
--  We will see a concrete example of why these congruence properties are
--  important in the following section (in the proof of
--  `Com.foldConstants_sound`), but the main idea is that they allow us to
--  replace a small part of a large program with an equivalent small part
--  and know that the whole large programs are equivalent *without* doing
--  an explicit proof about the parts that didn't change - i.e., the "proof
--  burden" of a small change to a large program is proportional to the
--  size of the change, not the program!
-- 다음 절의 `Com.foldConstants_sound` 증명에서 합동성이 왜 중요한지 볼 수 있다. 큰 프로그램의 작은
-- 부분을 그와 동치인 코드로 교체하면, 바뀌지 않은 부분을 다시 증명할 필요 _없이_ 전체 프로그램의
-- 동치를 알 수 있다. 작은 변경을 검증하는 데 드는 수고는 전체 프로그램의 크기가 아니라 변경한
-- 부분의 크기에 비례한다.

theorem Com.congruence_asgn {x : Ident} {a a' : Aexp} (ha : a ≃ a') :
    imp {x := a} ≃ imp {x := a'} := by
  rw [equiv_def]
  intro st st'
  constructor <;>
  · intro h
    inversion h with
    | asgn n h =>
      subst h
      apply Com.EvalR.asgn
      simp_all

--  The congruence property for loops is a little more interesting, since
--  it requires induction.
-- 루프의 합동성을 보일 때는 귀납법이 필요해 증명이 조금 더 흥미롭다.
--
--  *Theorem*: Equivalence is a congruence for `while` - that is, if `b` is
--  equivalent to `b'` and `c` is equivalent to `c'`, then `while (b) {c}`
--  is equivalent to `while (b') {c'}`.
-- *정리*: 동치 관계는 `while`에 대해 합동이다. 즉 `b`가 `b'`와 동치이고 `c`가 `c'`와 동치이면
-- `while (b) {c}`는 `while (b') {c'}`와 동치다.
--
--  *Proof*: Suppose `b` is equivalent to `b'` and `c` is equivalent to
--  `c'`. We must show, for every `st` and `st'`, that
--  `st =[ while (b) {c} ]=> st'` iff `st =[ while (b') {c'} ]=> st'`. We
--  consider the two directions separately.
-- *증명*: `b`와 `b'`가 동치이고 `c`와 `c'`가 동치라고 가정하자. 임의의 `st`, `st'`에 대해
-- `st =[ while (b) {c} ]=> st'`와 `st =[ while (b') {c'} ]=> st'`가 서로를 함의함을 보여야 한다.
-- 두 방향을 따로 증명하자.
--  - (`→`) We show that `st =[ while (b) {c} ]=> st'` implies
--    `st =[ while (b') {c'} ]=> st'`, by induction on a derivation of
--    `st =[ while (b) {c} ]=> st'`. The only nontrivial cases are when the
--    final rule in the derivation is `Com.EvalR.whileFalse` or
--    `Com.EvalR.whileTrue`.
-- - (`→`) `st =[ while (b) {c} ]=> st'`의 유도에 대한 귀납법으로, `st =[ while (b) {c} ]=> st'`이면
-- `st =[ while (b') {c'} ]=> st'`임을 보인다. 마지막 규칙이 `Com.EvalR.whileFalse`나
-- `Com.EvalR.whileTrue`인 경우만 살펴보면 된다.
--    - `Com.EvalR.whileFalse`: In this case, the form of the rule gives us
--      `b.eval st = false` and `st = st'`. But then, since `b` and `b'`
--      are equivalent, we have `b'.eval st = false`, and
--      `Com.EvalR.whileFalse` applies, giving us
--      `st =[ while (b') {c'} ]=> st'`, as required.
-- - `Com.EvalR.whileFalse`: 이 규칙에 따르면 `b.eval st = false`이고 `st = st'`다. `b`와 `b'`가
-- 동치이므로 `b'.eval st = false`다. 따라서 `Com.EvalR.whileFalse`를 적용하면 원하는 결론
-- `st =[ while (b') {c'} ]=> st'`를 얻는다.
--
--    - `Com.EvalR.whileTrue`: The form of the rule now gives us
--      `b.eval st = true`, with `st =[ c ]=> st'₀` and
--      `st'₀ =[ while (b) {c} ]=> st'` for some state `st'₀`, with the
-- - `Com.EvalR.whileTrue`: 이 규칙에 따르면 `b.eval st = true`이고, 어떤 상태 `st'₀`에 대해
-- `st =[ c ]=> st'₀`와 `st'₀ =[ while (b) {c} ]=> st'`가 성립한다. 이때 귀납 가정은 다음과 같다.
--      induction hypothesis `st'₀ =[ while (b') {c'} ]=> st'`.
--
--      Since `c` and `c'` are equivalent, we know that
--      `st =[ c' ]=> st'₀`. And since `b` and `b'` are equivalent, we have
--      `b'.eval st = true`. Now `Com.EvalR.whileTrue` applies, giving us
--      `st =[ while (b') {c'} ]=> st'`, as required.
-- `c`와 `c'`가 동치이므로 `st =[ c' ]=> st'₀`이고, `b`와 `b'`가 동치이므로 `b'.eval st = true`다.
-- 이제 `Com.EvalR.whileTrue`를 적용하면 원하는 결론 `st =[ while (b') {c'} ]=> st'`를 얻는다.
--
--  - (`←`) Similar.

theorem Com.congruence_while {b b' : Bexp} {c c' : Com}
    (hb : b ≃ b') (hc : c ≃ c') :
    imp {while (b) {c}} ≃ imp {while (b') {c'}} := by
  rw [equiv_def]
  intro st st'
  constructor
  · intro h
    generalize heq : (imp {while (b) {c}}) = com at h
    induction h with
    | whileFalse hb' =>
      injection heq with hbeq hceq
      subst hbeq
      apply Com.EvalR.whileFalse
      rw [← hb]
      exact hb'
    | whileTrue hb' hc' hwhile _ ih2 =>
      injection heq with beq ceq
      subst beq ceq
      rw [hb] at hb'
      specialize ih2 (by rfl)
      apply Com.EvalR.whileTrue hb' _ ih2
      · rw [equiv_def] at hc
        exact hc.mp hc'
    | skip | asgn | seq | ifTrue | ifFalse =>
      contradiction
  · intro h
    generalize heq : (imp {while (b') {c'}}) = com at h
    induction h with
    | whileFalse hb' =>
      injection heq with hbeq hceq
      subst hbeq
      apply Com.EvalR.whileFalse
      rw [hb]
      exact hb'
    | whileTrue hb' hc' hwhile _ ih2 =>
      injection heq with beq ceq
      subst beq ceq
      rw [← hb] at hb'
      specialize ih2 (by rfl)
      apply Com.EvalR.whileTrue hb' _ ih2
      · rw [equiv_def] at hc
        exact hc.mpr hc'
    | skip | asgn | seq | ifTrue | ifFalse =>
      contradiction

--  ### Exercise (3 stars): Com.congruence_seq (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): Com.congruence_seq (선택) ⭐⭐⭐

theorem Com.congruence_seq {c₁ c₁' c₂ c₂' : Com}
    (hc₁ : c₁ ≃ c₁') (hc₂ : c₂ ≃ c₂') :
    imp {c₁ ; c₂} ≃ imp {c₁' ; c₂'} := by
  sorry

--  ### Exercise (3 stars): Com.congruence_if ⭐⭐⭐
-- ### 연습문제(별 3개): Com.congruence_if ⭐⭐⭐

theorem Com.congruence_if {b b' : Bexp} {c₁ c₁' c₂ c₂' : Com}
   (hb : b ≃ b') (hc₁ : c₁ ≃ c₁') (hc₂ : c₂ ≃ c₂') :
    imp {if (b) {c₁} else {c₂}} ≃
    imp {if (b') {c₁'} else {c₂'}} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  For example, here are two programs and a proof of their equivalence
--  using the congruence theorems.
-- 예를 들어 다음 두 프로그램의 동치는 합동성 정리로 증명할 수 있다.

example :
    imp {X := 0; if (X = 0) {Y := 0} else {Y := 42}} ≃
    imp {X := 0; if (X = 0) {Y := X - X} else {Y := 42}} := by
  apply Com.congruence_seq
  · apply Com.equiv_refl
  · apply Com.congruence_if
    · apply Bexp.equiv_refl
    · apply Com.congruence_asgn
      simp
    · apply Com.equiv_refl

--  ### Exercise (3 stars): not_congr (Advanced, Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): not_congr (고급, 선택, 수동 채점) ⭐⭐⭐

--  We've shown that the `Equiv` relation is both an equivalence and a
--  congruence on commands. Can you think of a relation on commands that is
--  an equivalence but *not* a congruence? Write down the relation
--  (formally), together with an informal sketch of a proof that it is an
--  equivalence and a counterexample showing it is not a congruence.
-- 명령에 대한 `Equiv`가 동치 관계이면서 합동 관계라는 것을 보였다. 명령 사이의 동치 관계이지만
-- 합동 관계는 아닌 예를 생각해 보라. 그 관계를 형식적으로 정의하고, 동치 관계인 이유를
-- 비형식적으로 설명한 뒤 합동성이 깨지는 반례를 들어라.


-- (** * Program Transformations *)
-- * 프로그램 변환
--
-- (** A _program transformation_ is a function that takes a program as
--     input and produces a modified program as output.  Compiler
--     optimizations such as constant folding are canonical examples,
--     but there are many others. *)
-- _프로그램 변환_은 프로그램을 입력받아 수정한 프로그램을 돌려주는 함수다. 상수 접기 같은 컴파일러
-- 최적화가 대표적인 예지만 그 밖에도 많은 변환이 있다.
--
-- (** A program transformation is _sound_ if it preserves the
--     behavior of the original program. *)
-- 원래 프로그램의 동작을 보존하는 프로그램 변환을 _건전하다_고 한다.
--
-- Definition atrans_sound (atrans : aexp -> aexp) : Prop :=
--   forall (a : aexp),
--     aequiv a (atrans a).
--
-- Definition btrans_sound (btrans : bexp -> bexp) : Prop :=
--   forall (b : bexp),
--     bequiv b (btrans b).
--
-- Definition ctrans_sound (ctrans : com -> com) : Prop :=
--   forall (c : com),
--     cequiv c (ctrans c).
--
-- (* ================================================================= *)

--  ## Program Transformation
-- ## 프로그램 변환

--  A *program transformation* is a function that takes a program as input
--  and produces a modified program as output. Compiler optimizations such
--  as constant folding are canonical examples, but there are many others.
-- *프로그램 변환*은 프로그램을 입력받아 수정한 프로그램을 돌려주는 함수다. 상수 접기 같은 컴파일러
-- 최적화가 대표적인 예이며, 이 밖에도 여러 종류의 변환이 있다.
--
--  A program transformation is *sound* if it preserves the behavior of the
--  original program. Since `Aexp`, `Bexp`, and `Com` all have
--  `≃`-equivalence via the `Equiv` class, we can state soundness once,
--  generically, instead of writing it out separately for each type of Imp
--  syntax.
-- 원래 프로그램의 동작을 보존하는 변환을 건전하다고 한다. `Aexp`, `Bexp`, `Com` 모두 `Equiv`
-- 클래스를 통해 `≃` 관계를 제공하므로, 구문 타입별로 같은 정의를 반복하지 않고 건전성을 한 번에
-- 정의할 수 있다.

def TransSound {T : Type} [Equiv T] (trans : T → T) : Prop :=
  ∀ (t : T), (trans t) ≃ t

@[simp]
theorem transSound_def {T : Type} [Equiv T] {trans : T → T} :
    TransSound trans ↔ ∀ (t : T), (trans t) ≃ t := by rfl


-- (** ** The Constant-Folding Transformation *)
-- ** 상수 접기 변환
--
-- (** An expression is _constant_ if it contains no variable references.
-- 변수를 참조하지 않는 식을 _상수식_이라고 한다.
--
--     Constant folding is an optimization that finds constant
--     expressions and replaces them by their values. *)
-- 상수 접기는 상수식을 찾아 미리 계산한 값으로 바꾸는 최적화다.
--
-- Fixpoint fold_constants_aexp (a : aexp) : aexp :=
--   match a with
--   | ANum n       => ANum n
--   | AId x        => AId x
--   | <{ a1 + a2 }>  =>
--     match (fold_constants_aexp a1,
--            fold_constants_aexp a2)
--     with
--     | (ANum n1, ANum n2) => ANum (n1 + n2)
--     | (a1', a2') => <{ a1' + a2' }>
--     end
--   | <{ a1 - a2 }> =>
--     match (fold_constants_aexp a1,
--            fold_constants_aexp a2)
--     with
--     | (ANum n1, ANum n2) => ANum (n1 - n2)
--     | (a1', a2') => <{ a1' - a2' }>
--     end
--   | <{ a1 * a2 }>  =>
--     match (fold_constants_aexp a1,
--            fold_constants_aexp a2)
--     with
--     | (ANum n1, ANum n2) => ANum (n1 * n2)
--     | (a1', a2') => <{ a1' * a2' }>
--     end
--   end.
--
-- Example fold_aexp_ex1 :
--     fold_constants_aexp <{ (1 + 2) * X }>
--   = <{ 3 * X }>.
-- Proof. reflexivity. Qed.
--
-- (** Note that this version of constant folding doesn't do other
--     "obvious" things like eliminating trivial additions (e.g.,
--     rewriting [0 + X] to just [X]).: we are focusing on a single
--     optimization for the sake of simplicity.
-- 여기서 구현하는 상수 접기는 [0 + X]를 [X]로 바꾸는 것처럼 자명한 덧셈을 없애는 최적화까지 하지는
-- 않는다. 설명을 단순하게 유지하기 위해 한 가지 최적화만 다룬다.
--
--     It is not hard to incorporate other ways of simplifying
--     expressions -- the definitions and proofs just get longer.  We'll
--     consider some in the exercises. *)
-- 식을 단순화하는 다른 방법도 어렵지 않게 추가할 수 있다. 그만큼 정의와 증명이 길어질 뿐이다. 그중
-- 일부는 연습문제에서 다룬다.
--
-- Example fold_aexp_ex2 :
--   fold_constants_aexp <{ X - ((0 * 6) + Y) }> = <{ X - (0 + Y) }>.
-- Proof. reflexivity. Qed.
--
-- (** Not only can we lift [fold_constants_aexp] to [bexp]s (in the
--     [BEq], [BNeq], and [BLe] cases); we can also look for constant
--     _boolean_ expressions and evaluate them in-place as well. *)
-- [BEq], [BNeq], [BLe]의 산술식에 [fold_constants_aexp]를 적용해 [bexp]까지 상수 접기를 확장할 수
-- 있다. 여기에 더해 상수인 _불리언_ 식 자체도 그 자리에서 계산할 수 있다.
--
-- Fixpoint fold_constants_bexp (b : bexp) : bexp :=
--   match b with
--   | <{true}>        => <{true}>
--   | <{false}>       => <{false}>
--   | <{ a1 = a2 }>  =>
--       match (fold_constants_aexp a1,
--              fold_constants_aexp a2) with
--       | (ANum n1, ANum n2) =>
--           if n1 =? n2 then <{true}> else <{false}>
--       | (a1', a2') =>
--           <{ a1' = a2' }>
--       end
--   | <{ a1 <> a2 }>  =>
--       match (fold_constants_aexp a1,
--              fold_constants_aexp a2) with
--       | (ANum n1, ANum n2) =>
--           if negb (n1 =? n2) then <{true}> else <{false}>
--       | (a1', a2') =>
--           <{ a1' <> a2' }>
--       end
--   | <{ a1 <= a2 }>  =>
--       match (fold_constants_aexp a1,
--              fold_constants_aexp a2) with
--       | (ANum n1, ANum n2) =>
--           if n1 <=? n2 then <{true}> else <{false}>
--       | (a1', a2') =>
--           <{ a1' <= a2' }>
--       end
--   | <{ a1 > a2 }>  =>
--       match (fold_constants_aexp a1,
--              fold_constants_aexp a2) with
--       | (ANum n1, ANum n2) =>
--           if n1 <=? n2 then <{false}> else <{true}>
--       | (a1', a2') =>
--           <{ a1' > a2' }>
--       end
--   | <{ ~ b1 }>  =>
--       match (fold_constants_bexp b1) with
--       | <{true}> => <{false}>
--       | <{false}> => <{true}>
--       | b1' => <{ ~ b1' }>
--       end
--   | <{ b1 && b2 }>  =>
--       match (fold_constants_bexp b1,
--              fold_constants_bexp b2) with
--       | (<{true}>, <{true}>) => <{true}>
--       | (<{true}>, <{false}>) => <{false}>
--       | (<{false}>, <{true}>) => <{false}>
--       | (<{false}>, <{false}>) => <{false}>
--       | (b1', b2') => <{ b1' && b2' }>
--       end
--   end.
--
-- Example fold_bexp_ex1 :
--   fold_constants_bexp <{ true && ~(false && true) }>
--   = <{ true }>.
-- Proof. reflexivity. Qed.
--
-- Example fold_bexp_ex2 :
--   fold_constants_bexp <{ (X = Y) && (0 = (2 - (1 + 1))) }>
--   = <{ (X = Y) && true }>.
-- Proof. reflexivity. Qed.
--
-- (** To fold constants in a command, we simply apply the
--     appropriate folding functions on all embedded expressions. *)
-- 명령 안의 상수를 접을 때는 그 안에 들어 있는 각 식에 알맞은 상수 접기 함수를 적용한다.
--
-- Fixpoint fold_constants_com (c : com) : com :=
--   match c with
--   | <{ skip }> =>
--       <{ skip }>
--   | <{ x := a }> =>
--       <{ x := (fold_constants_aexp a) }>
--   | <{ c1 ; c2 }>  =>
--       <{ fold_constants_com c1 ; fold_constants_com c2 }>
--   | <{ if b then c1 else c2 end }> =>
--       match fold_constants_bexp b with
--       | <{true}>  => fold_constants_com c1
--       | <{false}> => fold_constants_com c2
--       | b' => <{ if b' then fold_constants_com c1
--                        else fold_constants_com c2 end}>
--       end
--   | <{ while b do c1 end }> =>
--       match fold_constants_bexp b with
--       | <{true}> => <{ while true do skip end }>
--       | <{false}> => <{ skip }>
--       | b' => <{ while b' do (fold_constants_com c1) end }>
--       end
--   end.
--
-- Example fold_com_ex1 :
--   fold_constants_com
--     (* Original program: *)
-- 원래 프로그램
--     <{ X := 4 + 5;
--        Y := X - 3;
--        if (X - Y) = (2 + 4) then skip
--        else Y := 0 end;
--        if 0 <= (4 - (2 + 1)) then Y := 0
--        else skip end;
--        while Y = 0 do
--          X := X + 1
--        end }>
--   = (* After constant folding: *)
-- 상수를 접은 뒤의 프로그램
--     <{ X := 9;
--        Y := X - 3;
--        if (X - Y) = 6 then skip
--        else Y := 0 end;
--        Y := 0;
--        while Y = 0 do
--          X := X + 1
--        end }>.
-- Proof. reflexivity. Qed.
--
-- (* ================================================================= *)

--  ### The Constant-Folding Transformation
-- ### 상수 접기 변환

--  An expression is *constant* if it contains no variable references.
-- 변수를 참조하지 않는 식을 _상수식_이라고 한다.
--
--  Constant folding is an optimization that finds constant expressions and
--  replaces them by their values.
-- 상수 접기는 상수식을 찾아 미리 계산한 값으로 바꾸는 최적화다.

def Aexp.foldConstants (a : Aexp) : Aexp :=
  match a with
  | .num n => .num n
  | .id x => .id x
  | aexp { a₁ + a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ + n₂)
    | a₁', a₂' => aexp { a₁' + a₂' }
  | aexp { a₁ - a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ - n₂)
    | a₁', a₂' => aexp { a₁' - a₂' }
  | aexp { a₁ * a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ => .num (n₁ * n₂)
    | a₁', a₂' => aexp { a₁' * a₂' }

@[simp]
theorem Aexp.foldConstants_num (n : Nat) :
    (Aexp.num n).foldConstants = .num n := by rfl
@[simp]
theorem Aexp.foldConstants_id (x : Ident) :
    (Aexp.id x).foldConstants = .id x := by rfl

theorem Aexp.foldConstants_cases (a₁ a₂ : Aexp) :
    (∃ n₁ n₂, a₁.foldConstants = .num n₁ ∧
      a₂.foldConstants = .num n₂) ∨
    (aexp {a₁ + a₂}).foldConstants =
      (aexp {~a₁.foldConstants + ~a₂.foldConstants}) ∧
    (aexp {a₁ - a₂}).foldConstants =
      (aexp {~a₁.foldConstants - ~a₂.foldConstants}) ∧
    (aexp {a₁ * a₂}).foldConstants =
      (aexp {~a₁.foldConstants * ~a₂.foldConstants}) := by
  cases ha₁ : a₁.foldConstants with
  | num n₁ =>
    cases ha₂ : a₂.foldConstants with
    | num n₂ =>
      left
      exists n₁, n₂
    | _ =>
      simp [foldConstants, ha₁, ha₂]
  | _ =>
    simp [foldConstants, ha₁]

--  The `Aexp.foldConstants_cases` theorem is also a characterizing lemma,
--  but it's different from ones we've seen before, which have always been
--  equations. To keep that style, we might have written more lemmas like
--  the following:
-- `Aexp.foldConstants_cases`도 함수의 동작을 설명하는 보조정리지만, 지금까지 본 정리처럼 등식
-- 하나로 끝나지는 않는다. 그동안의 형식을 고수한다면 다음 같은 정리를 여러 개 쓸 수도 있다.

-- (don't want to actually add to simp set) @[simp]
-- 실제 simp 집합에는 추가하지 않으므로 @[simp]를 붙이지 않는다.
theorem Aexp.foldConstants_add_num
  (h₁ : a₁.foldConstants = .num n₁)
  (h₂ : a₂.foldConstants = .num n₂) :
  (aexp{a₁ + a₂}).foldConstants = .num (n₁ + n₂) := by
  simp only [Aexp.foldConstants]
  simp [h₁, h₂]
-- @[simp]
theorem Aexp.foldConstants_add_other
  (h : ¬∃ n₁ n₂,
    a₁.foldConstants = .num n₁ ∧ a₂.foldConstants = .num n₂) :
  (aexp{ a₁ + a₂ }).foldConstants =
    aexp { ~a₁.foldConstants + ~a₂.foldConstants} := by sorry
-- etc.

--  These are *conditional* `simp` lemmas — the equation in the conclusion
--  depends on one or more hypotheses. These hypotheses are themselves
--  about `Aexp.foldConstants`, which `simp` would have to recursively
--  simplify. But the hypotheses say things like "`a₁.foldConstants` equal
--  to a numeral" for an abstract `a₁`, and `simp` cannot further simplify
--  that. You can see that in the state in the proof of
--  `Aexp.foldConstants_add_num` just after the
--  `simp only [Aexp.foldConstants]` part — It leaves a `match` in the goal
--  that the proof must subsequently consider.
-- 이런 정리는 조건이 달린 `simp` 보조정리다. 결론의 등식이 성립하려면 먼저 가설을 증명해야 한다.
-- 그 가설 자체가 `Aexp.foldConstants`에 관한 것이어서 `simp`가 다시 단순화해야 하는데, 추상적인
-- `a₁`에 대해 “`a₁.foldConstants`가 수 리터럴과 같다”는 식은 더 줄일 수 없다.
-- `Aexp.foldConstants_add_num`의 증명에서 `simp only [Aexp.foldConstants]` 직후의 목표를 보면,
-- 따로 경우를 나눠야 하는 `match`가 그대로 남는다.

--  The `Aexp.foldConstants_cases` theorem helps with that, capturing a
--  common pattern of compound expressions: for any `a₁` and `a₂`, either
--  folding turns both of them into numerals — in which case folding
--  `a₁ + a₂` (and `-`, and `*`) collapses to a single numeral — or at
--  least one of them doesn't, in which case folding `a₁ + a₂` (etc.) just
--  rebuilds the operator around the already-folded operands. This theorem
--  is meant to be consumed with `cases` to split a proof into those two
--  scenarios; we will see its use when proving `Aexp.foldConstants_sound`
--  below.
-- `Aexp.foldConstants_cases`는 복합식에서 공통으로 나타나는 두 경우를 나눈다. 임의의 `a₁`, `a₂`를
-- 접어 둘 다 수 리터럴이 되면 `a₁ + a₂` 전체도 리터럴 하나로 줄어든다. `-`와 `*`도 마찬가지다.
-- 하나라도 리터럴이 아니면 이미 접은 피연산자들을 원래 연산자로 다시 연결한다. `cases`로 이 정리를
-- 사용하면 두 경우를 따로 증명할 수 있다. 잠시 뒤 `Aexp.foldConstants_sound`를 증명할 때 사용한다.
--
--  Note we could also show the following as a proof.
-- 다음과 같은 증명도 가능하다.

theorem Aexp.foldConstants_add_other_left (h : ¬∃ n₁, a₁.foldConstants = .num n₁) :
    aexp{ a₁ + a₂ }.foldConstants = aexp { ~a₁.foldConstants + ~a₂.foldConstants} := by
  rw [Aexp.foldConstants.eq_3]
  split
  next n₁ n₂ h₁ h₂ =>
    exfalso
    apply h
    exists n₁
  next h => rfl

example : (aexp { (1 + 2) * X }).foldConstants =
        (aexp { 3 * X }) := by rfl

--  Note that this version of constant folding doesn't do other "obvious"
--  things like eliminating trivial additions (e.g., rewriting `0 + X` to
--  just `X`): we are focusing on a single optimization for the sake of
--  simplicity.
-- 여기서 구현하는 상수 접기는 `0 + X`를 `X`로 바꾸는 것처럼 자명한 덧셈을 없애는 최적화까지 하지는
-- 않는다. 설명을 단순하게 유지하기 위해 한 가지 최적화만 다룬다.
--
--  It is not hard to incorporate other ways of simplifying expressions -
--  the definitions and proofs just get longer. We'll consider some in the
--  exercises.
-- 식을 단순화하는 다른 방법도 어렵지 않게 추가할 수 있다. 그만큼 정의와 증명이 길어질 뿐이다. 그중
-- 일부는 연습문제에서 다룬다.

example : (aexp { X - ((0 * 6) + Y) }).foldConstants =
      (aexp { X - (0 + Y) }) := by rfl

--  Not only can we lift `Aexp.foldConstants` to `Bexp` in the `Bexp.eq`,
--  `Bexp.neq`, `Bexp.le`, and `Bexp.gt` cases, we can also look for
--  constant *boolean* expressions and evaluate them in place as well.
-- `Bexp.eq`, `Bexp.neq`, `Bexp.le`, `Bexp.gt`에서 피연산자에 `Aexp.foldConstants`를 적용해 `Bexp`를
-- 단순화할 수 있다. 여기에 상수 불리언 식도 찾아 그 자리에서 평가할 수 있다.

def Bexp.foldConstants (b : Bexp) : Bexp :=
  match b with
  | bexp { true } => bexp { true }
  | bexp { false } => bexp { false }
  | bexp { a₁ = a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ = n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' = a₂' }
  | bexp { a₁ ≠ a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ ≠ n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' ≠ a₂' }
  | bexp { a₁ ≤ a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ ≤ n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' ≤ a₂' }
  | bexp { a₁ > a₂ } =>
    match a₁.foldConstants, a₂.foldConstants with
    | .num n₁, .num n₂ =>
      if n₁ > n₂ then bexp { true } else bexp { false }
    | a₁', a₂' => bexp { a₁' > a₂' }
  | bexp { ¬ b₁ } =>
    match b₁.foldConstants with
    | bexp { true } => bexp { false }
    | bexp { false } => bexp { true }
    | b₁' => bexp { ¬ b₁' }
  | bexp { b₁ ∧ b₂ } =>
    match b₁.foldConstants, b₂.foldConstants with
    | bexp { true }, bexp { true } => bexp { true }
    | bexp { true }, bexp { false } => bexp { false }
    | bexp { false }, bexp { true } => bexp { false }
    | bexp { false }, bexp { false } => bexp { false }
    | b₁', b₂' => bexp { b₁' ∧ b₂' }

@[simp]
theorem Bexp.foldConstants_true :
    (bexp { true }).foldConstants = (bexp { true }) := by rfl
@[simp]
theorem Bexp.foldConstants_false :
    (bexp { false }).foldConstants = (bexp { false }) := by rfl

theorem Bexp.foldConstants_comp (a₁ a₂ : Aexp) :
    (∃ n₁ n₂, a₁.foldConstants = .num n₁ ∧
      a₂.foldConstants = .num n₂) ∨
    (bexp {a₁ = a₂}).foldConstants =
      (bexp {~a₁.foldConstants = ~a₂.foldConstants}) ∧
    (bexp {a₁ ≠ a₂}).foldConstants =
      (bexp {~a₁.foldConstants ≠ ~a₂.foldConstants}) ∧
    (bexp {a₁ ≤ a₂}).foldConstants =
      (bexp {~a₁.foldConstants ≤ ~a₂.foldConstants}) ∧
    (bexp {a₁ > a₂}).foldConstants =
      (bexp {~a₁.foldConstants > ~a₂.foldConstants}) := by
  cases ha₁ : a₁.foldConstants with
  | num n₁ =>
    cases ha₂ : a₂.foldConstants with
    | num n₂ =>
      left
      exists n₁, n₂
    | _ =>
      simp [foldConstants, ha₁, ha₂]
  | _ => simp [foldConstants, ha₁]

theorem Bexp.foldConstants_unary (b : Bexp) :
    (b.foldConstants = (bexp { true }) ∨
      b.foldConstants = (bexp { false })) ∨
    (bexp { ¬b }).foldConstants =
      (bexp { ¬~(b.foldConstants)}) := by
  cases hb : b.foldConstants with
  | bool b' =>
    simp_all
  | _ =>
    simp [foldConstants, hb]

theorem Bexp.foldConstants_binary (b₁ : Bexp) (b₂ : Bexp) :
    ((b₁.foldConstants = (bexp { true }) ∨
        b₁.foldConstants = (bexp { false })) ∧
      (b₂.foldConstants = (bexp { true }) ∨
        b₂.foldConstants = (bexp { false }))) ∨
    (bexp {b₁ ∧ b₂}).foldConstants =
      (bexp {~b₁.foldConstants ∧ ~b₂.foldConstants}) := by
  cases hb₁ : b₁.foldConstants with
  | bool b₁' =>
    cases hb₂ : b₂.foldConstants with
    | bool b₂' => simp_all
    | _ => simp [foldConstants, hb₁, hb₂]
  | _ => simp [foldConstants, hb₁]

example : (bexp { true ∧ ¬( false ∧ true) }).foldConstants =
      (bexp { true }) := by
  rfl
example : (bexp { (X = Y) ∧ ( 0 = (2 - (1 + 1))) }).foldConstants =
      (bexp { (X = Y) ∧ true }) := by
  rfl

--  To fold constants in a command, we simply apply the appropriate folding
--  functions on all embedded expressions.
-- 명령 안의 상수를 접을 때는 그 안에 들어 있는 각 식에 알맞은 상수 접기 함수를 적용한다.

def Com.foldConstants (c : Com) : Com :=
  match c with
  | imp { skip } => imp { skip }
  | imp { x := a } => imp { x := ~a.foldConstants }
  | imp { c₁ ; c₂ } => imp { ~c₁.foldConstants ; ~c₂.foldConstants }
  | imp { if (b) { c₁ } else { c₂ }} =>
    match b.foldConstants with
    | bexp { true } => c₁.foldConstants
    | bexp { false } => c₂.foldConstants
    | b' =>
      imp { if (b') {~c₁.foldConstants} else { ~c₂.foldConstants} }
  | imp { while (b) {c}} =>
    match b.foldConstants with
    | bexp { true } => imp { while (true) { skip }}
    | bexp { false } => imp { skip }
    | b' => imp { while (b') {~c.foldConstants}}

example :
  (imp {
    X := 4 + 5;
    Y := X - 3;
    if ((X - Y) = (2 + 4)) {skip} else {Y := 0};
    if (0 ≤ (4 - (2 - 1))) {Y := 0} else {skip};
    while (Y = 0) {X := X+1}
  }).foldConstants =
  (imp {
    X := 9;
    Y := X - 3;
    if ((X - Y) = 6) {skip} else {Y := 0};
    Y := 0;
    while (Y = 0) {X := X+1}
  }) := by rfl


-- (** ** Soundness of Constant Folding *)
-- ** 상수 접기의 건전성
--
-- (** Now we need to show that what we've done is correct. *)
-- 이제 이 변환이 올바르다는 것을 보여야 한다.
--
-- (** Here's the proof for arithmetic expressions: *)
-- 산술식의 경우에는 다음과 같이 증명한다.
--
-- Theorem fold_constants_aexp_sound :
--   atrans_sound fold_constants_aexp.
-- Proof.
--   unfold atrans_sound. intros a. unfold aequiv. intros st.
--   induction a; simpl;
--     (* ANum and AId follow immediately *)
-- ANum과 AId인 경우는 바로 성립한다.
--     try reflexivity;
--     (* APlus, AMinus, and AMult follow from the IH
--        and the observation that
--               aeval st (<{ a1 + a2 }>)
--             = ANum ((aeval st a1) + (aeval st a2))
--             = aeval st (ANum ((aeval st a1) + (aeval st a2)))
--        (and similarly for AMinus/minus and AMult/mult) *)
-- APlus, AMinus, AMult인 경우에는 귀납 가정과 다음 관찰을 이용한다. aeval st (<{ a1 + a2 }>) =
-- ANum ((aeval st a1) + (aeval st a2)) = aeval st (ANum ((aeval st a1) + (aeval st a2))).
-- AMinus/minus와 AMult/mult도 같은 방식이다.
--     try (destruct (fold_constants_aexp a1);
--          destruct (fold_constants_aexp a2);
--          rewrite IHa1; rewrite IHa2; reflexivity). Qed.
--
-- (** **** Exercise: 3 stars, standard, optional (fold_bexp_Eq_informal)
-- **** 연습문제: 별 3개, 표준, 선택 (fold_bexp_Eq_informal)
--
--     Here is an informal proof of the [BEq] case of the soundness
--     argument for boolean expression constant folding.  Read it
--     carefully and compare it to the formal proof that follows.  Then
--     fill in the [BLe] case of the formal proof (without looking at the
--     [BEq] case, if possible).
-- 다음은 불리언 식의 상수 접기가 건전하다는 증명에서 [BEq]의 경우를 자연어로 설명한 것이다. 주의
-- 깊게 읽고 이어지는 형식 증명과 비교하라. 그런 다음 가능하면 [BEq]의 증명을 보지 않고 형식 증명의
-- [BLe] 부분을 채워라.
--
--    _Theorem_: The constant folding function for booleans,
--    [fold_constants_bexp], is sound.
-- _정리_: 불리언 식의 상수 접기 함수 [fold_constants_bexp]는 건전하다.
--
--    _Proof_: We must show that [b] is equivalent to [fold_constants_bexp b],
--    for all boolean expressions [b].  Proceed by induction on [b].  We
--    show just the case where [b] has the form [a1 = a2].
-- _증명_: 모든 불리언 식 [b]에 대해 [b]와 [fold_constants_bexp b]가 동치임을 보인다. [b]에 대한
-- 귀납법을 쓰되, 여기서는 [b]가 [a1 = a2] 꼴인 경우만 다룬다.
--
--    In this case, we must show
-- 이 경우에는 다음 등식을 보여야 한다.
--
--        beval st <{ a1 = a2 }>
--      = beval st (fold_constants_bexp <{ a1 = a2 }>).
--
--    There are two cases to consider:
-- 두 경우로 나누어 생각한다.
--
--      - First, suppose [fold_constants_aexp a1 = ANum n1] and
--        [fold_constants_aexp a2 = ANum n2] for some [n1] and [n2].
-- - 먼저 어떤 [n1]과 [n2]에 대해 [fold_constants_aexp a1 = ANum n1]이고
-- [fold_constants_aexp a2 = ANum n2]라고 하자.
--
--        In this case, we have
-- 그러면 다음 식이 성립한다.
--
--            fold_constants_bexp <{ a1 = a2 }>
--          = if n1 =? n2 then <{true}> else <{false}>
--
--        and
-- 그리고
--
--            beval st <{a1 = a2}>
--          = (aeval st a1) =? (aeval st a2).
--
--        By the soundness of constant folding for arithmetic
--        expressions (Lemma [fold_constants_aexp_sound]), we know
-- 산술식의 상수 접기가 건전하다는 보조정리 [fold_constants_aexp_sound]를 적용하면 다음을 얻는다.
--
--            aeval st a1
--          = aeval st (fold_constants_aexp a1)
--          = aeval st (ANum n1)
--          = n1
--
--        and
-- 그리고
--
--            aeval st a2
--          = aeval st (fold_constants_aexp a2)
--          = aeval st (ANum n2)
--          = n2,
--
--        so
-- 따라서 다음과 같다.
--
--            beval st <{a1 = a2}>
--          = (aeval a1) =? (aeval a2)
--          = n1 =? n2.
--
--        Also, it is easy to see (by considering the cases [n1 = n2] and
--        [n1 <> n2] separately) that
-- 또한 [n1 = n2]인 경우와 [n1 <> n2]인 경우를 나누어 보면 다음 등식이 성립한다.
--
--            beval st (if n1 =? n2 then <{true}> else <{false}>)
--          = if n1 =? n2 then beval st <{true}> else beval st <{false}>
--          = if n1 =? n2 then true else false
--          = n1 =? n2.
--
--        So
-- 따라서
--
--            beval st (<{ a1 = a2 }>)
--          = n1 =? n2.
--          = beval st (if n1 =? n2 then <{true}> else <{false}>),
--
--        as required.
-- 원하는 결론을 얻는다.
--
--      - Otherwise, one of [fold_constants_aexp a1] and
--        [fold_constants_aexp a2] is not a constant.  In this case, we
--        must show
-- - 나머지 경우에는 [fold_constants_aexp a1]과 [fold_constants_aexp a2] 가운데 적어도 하나가
-- 상수가 아니다. 이때 보일 식은 다음과 같다.
--
--            beval st <{a1 = a2}>
--          = beval st (<{ (fold_constants_aexp a1) =
--                          (fold_constants_aexp a2) }>),
--
--        which, by the definition of [beval], is the same as showing
-- [beval]의 정의를 펼치면 다음을 보이는 것과 같다.
--
--            (aeval st a1) =? (aeval st a2)
--          = (aeval st (fold_constants_aexp a1)) =?
--                    (aeval st (fold_constants_aexp a2)).
--
--        But the soundness of constant folding for arithmetic
--        expressions ([fold_constants_aexp_sound]) gives us
-- 그런데 산술식 상수 접기의 건전성([fold_constants_aexp_sound])에 따라 다음 두 등식이 성립한다.
--
--          aeval st a1 = aeval st (fold_constants_aexp a1)
--          aeval st a2 = aeval st (fold_constants_aexp a2),
--
--        completing the case.  [] *)
-- 이로써 이 경우의 증명이 끝난다. []
--
-- Theorem fold_constants_bexp_sound:
--   btrans_sound fold_constants_bexp.
-- Proof.
--   unfold btrans_sound. intros b. unfold bequiv. intros st.
--   induction b;
--     (* true and false are immediate *)
-- true와 false인 경우는 바로 성립한다.
--     try reflexivity.
--   - (* BEq *)
--     simpl.
--     remember (fold_constants_aexp a1) as a1' eqn:Heqa1'.
--     remember (fold_constants_aexp a2) as a2' eqn:Heqa2'.
--     replace (aeval st a1) with (aeval st a1') by
--        (subst a1'; rewrite <- fold_constants_aexp_sound; reflexivity).
--     replace (aeval st a2) with (aeval st a2') by
--        (subst a2'; rewrite <- fold_constants_aexp_sound; reflexivity).
--     destruct a1'; destruct a2'; try reflexivity.
--     (* The only interesting case is when both a1 and a2
--        become constants after folding *)
-- 살펴볼 경우는 a1과 a2가 상수 접기 후 모두 상수가 되는 경우뿐이다.
--       simpl. destruct (n =? n0); reflexivity.
--   - (* BNeq *)
--     simpl.
--     remember (fold_constants_aexp a1) as a1' eqn:Heqa1'.
--     remember (fold_constants_aexp a2) as a2' eqn:Heqa2'.
--     replace (aeval st a1) with (aeval st a1') by
--        (subst a1'; rewrite <- fold_constants_aexp_sound; reflexivity).
--     replace (aeval st a2) with (aeval st a2') by
--        (subst a2'; rewrite <- fold_constants_aexp_sound; reflexivity).
--     destruct a1'; destruct a2'; try reflexivity.
--     (* The only interesting case is when both a1 and a2
--        become constants after folding *)
-- 살펴볼 경우는 a1과 a2가 상수 접기 후 모두 상수가 되는 경우뿐이다.
--       simpl. destruct (n =? n0); reflexivity.
--   - (* BLe *)
--     (* FILL IN HERE *) admit.
--   - (* BGt *)
--     (* FILL IN HERE *) admit.
--   - (* BNot *)
--     simpl. remember (fold_constants_bexp b) as b' eqn:Heqb'.
--     rewrite IHb.
--     destruct b'; reflexivity.
--   - (* BAnd *)
--     simpl.
--     remember (fold_constants_bexp b1) as b1' eqn:Heqb1'.
--     remember (fold_constants_bexp b2) as b2' eqn:Heqb2'.
--     rewrite IHb1. rewrite IHb2.
--     destruct b1'; destruct b2'; reflexivity.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (fold_constants_com_sound)
-- **** 연습문제: 별 3개, 표준 (fold_constants_com_sound)
--
--     Complete the [while] case of the following proof. *)
-- 다음 증명에서 [while]의 경우를 완성하라.
--
-- Theorem fold_constants_com_sound :
--   ctrans_sound fold_constants_com.
-- Proof.
--   unfold ctrans_sound. intros c.
--   induction c; simpl.
--   - (* skip *) apply refl_cequiv.
--   - (* := *) apply CAsgn_congruence.
--               apply fold_constants_aexp_sound.
--   - (* ; *) apply CSeq_congruence; assumption.
--   - (* if *)
--     assert (bequiv b (fold_constants_bexp b)). {
--       apply fold_constants_bexp_sound. }
--     destruct (fold_constants_bexp b) eqn:Heqb;
--       try (apply CIf_congruence; assumption).
--       (* (If the optimization doesn't eliminate the if, then the
--           result is easy to prove from the IH and
--           [fold_constants_bexp_sound].) *)
-- (최적화 후에도 if가 남아 있다면 귀납 가정과 [fold_constants_bexp_sound]만으로 쉽게 증명할 수
-- 있다.)
--     + (* b always true *)
-- b가 항상 참인 경우
--       apply trans_cequiv with c1; try assumption.
--       apply if_true; assumption.
--     + (* b always false *)
-- b가 항상 거짓인 경우
--       apply trans_cequiv with c2; try assumption.
--       apply if_false; assumption.
--   - (* while *)
--     (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Soundness of Constant Folding
-- ### 상수 접기의 건전성

--  Now we need to show that what we've done is correct.
-- 이제 이 변환이 올바르다는 것을 보여야 한다.
--
--  Here's the proof for arithmetic expressions.
-- 산술식의 경우에는 다음과 같이 증명한다.

theorem Aexp.foldConstants_sound : TransSound Aexp.foldConstants := by
  intro a st
  induction a with
  | num n | id x => rfl
  | _ a₁ a₂ _ _ =>
    -- `plus`, `minus`, and `mult` follow from the IH and the
    -- observation that
    -- `(aexp {a₁ + a₂}).eval st = a₁.eval st + a₂.eval st`
    -- `  = (Aexp.num (a₁.eval st + a₂.eval st)).eval st`
    -- (and similarly for `minus`/`-` and `mult`/`*`).
-- `plus`, `minus`, `mult`의 경우에는 귀납 가설과 다음 등식을 쓴다.
-- `(aexp {a₁ + a₂}).eval st = a₁.eval st + a₂.eval st`이고, 이어서
-- ` = (Aexp.num (a₁.eval st + a₂.eval st)).eval st`이다. `minus`와 `-`, `mult`와 `*`도 마찬가지다.
    cases Aexp.foldConstants_cases a₁ a₂ with
    | inl h =>
      obtain ⟨n₁, n₂, h₁, h₂⟩ := h
      simp_all [foldConstants]
    | inr h =>
      simp_all

--  An equivalent version using the `fun_induction` tactic would look
--  simpler:
-- 같은 증명을 `fun_induction` 전술로 쓰면 더 간단하다.

theorem Aexp.foldConstants_sound' :
    TransSound Aexp.foldConstants := by
  intro a st
  fun_induction Aexp.foldConstants <;> simp_all

--  ### Exercise (3 stars): Bexp.fold_eq_informal (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): Bexp.fold_eq_informal (선택) ⭐⭐⭐

--  Here is an informal proof of the `eq` case of the soundness argument
--  for boolean expression constant folding. Read it carefully and compare
--  it to the formal proof that follows. Then fill in the `le` and `gt`
--  cases of the formal proof (without looking at the `eq` case, if
--  possible).
-- 다음은 불리언 식의 상수 접기가 건전하다는 증명에서 `eq`의 경우를 비형식적으로 설명한 것이다.
-- 뒤의 형식 증명과 비교하며 읽어 보라. 그런 다음 가능하면 `eq`의 경우를 다시 보지 않고 `le`와 `gt`의
-- 형식 증명을 채워라.
--
--  *Theorem*: The constant folding function for booleans,
--  `Bexp.foldConstants`, is sound.
-- *정리*: 불리언 식의 상수 접기 함수 `Bexp.foldConstants`는 건전하다.
--
--  *Proof*: We must show that `b` is equivalent to `b.foldConstants`, for
--  all boolean expressions `b`. Proceed by induction on `b`. We show just
--  the case where `b` has the form `a₁ = a₂`.
-- *증명*: 모든 불리언 식 `b`에 대해 `b`와 `b.foldConstants`가 동치임을 보여야 한다. `b`에 대한
-- 귀납법을 쓰며, 여기서는 `b`가 `a₁ = a₂` 형태인 경우만 보인다.
--
--  In this case, we must show
-- 이 경우에는 다음 등식을 보여야 한다.

--  (bexp { a₁ = a₂ }).eval st = (bexp { a₁ = a₂ }).foldConstants.eval st

--  There are two cases to consider.
-- 두 경우로 나누어 생각한다.
--
--  First, suppose `a₁.foldConstants = aexp { n₁ }` and
--  `a₂.foldConstants = aexp { n₂ }` for some `n₁` and `n₂`. In this case,
--  we have
-- 먼저 어떤 `n₁`, `n₂`에 대해 `a₁.foldConstants = aexp { n₁ }`, `a₂.foldConstants = aexp { n₂ }`라고
-- 하자. 그러면 다음 등식을 얻는다.

--  (bexp { a₁ = a₂ }).foldConstants = if (n₁ = n₂) then bexp { true } else bexp { false }

--  and
-- 그리고

--  (bexp {a₁ = a₂}).eval st = a₁.eval st = a₂.eval st.

--  By the soundness of constant folding for arithmetic expressions
--  (`Aexp.foldConstants_sound`), we know
-- 산술식 상수 접기의 건전성(`Aexp.foldConstants_sound`)에서 다음 등식이 따라온다.

--  a₁.eval st
--           = (a₁.foldConstants).eval st
--           = (aexp { n₁ }).eval st
--           = n₁

--  and
-- 그리고

--  a₂.eval st
--           = (a₂.foldConstants).eval st
--           = (aexp { n₂ }).eval st
--           = n₂

--  so
-- 따라서 다음과 같다.

--  (bexp { a₁ = a₂ }).eval st
--           = a₁.eval st = a₂.eval st
--           = n₁ = n₂

--  Also, it is easy to see (by considering the cases `n₁ = n₂` and
--  `n₁ ≠ n₂` separately) that
-- 또한 `n₁ = n₂`인 경우와 `n₁ ≠ n₂`인 경우를 나누어 보면 다음 등식이 성립한다.

--  (if n₁ = n₂ then (bexp { true }) else (bexp { false }) ).eval st
--           = if n₁ = n₂ then bexp { true }.eval st else bexp { false }.eval st
--           = if n₁ = n₂ then true else false
--           = n₁ = n₂

--  So
-- 따라서

--  (bexp { a₁ = a₂ }).eval st
--           = n₁ = n₂
--           = (if n₁ = n₂ then (bexp { true }) else (bexp { false }) ).eval st,

--  as required.
-- 원하는 결론을 얻는다.
--
--  Otherwise, one of `a₁.foldConstants` and `a₂.foldConstants` is not a
--  constant. In this case, we must show
-- - 나머지 경우에는 `a₁.foldConstants`과 `a₂.foldConstants` 가운데 적어도 하나가 상수가 아니다.
-- 이때 보일 식은 다음과 같다.

--  (bexp { a₁ = a₂ }).eval st
--           = (bexp { (a₁.foldConstants = a₂.foldConstants) }).eval st,

--  which, by the definition of `Bexp.eval`, is the same as showing
-- `Bexp.eval`의 정의를 펼치면 다음을 보이는 것과 같다.

--  a₁.eval st = a₂.eval st
--          = (a₁.foldConstants).eval st = (a₂.foldConstants).eval st

--  But the soundness of constant folding for arithmetic expressions
--  (`Aexp.foldConstants_sound`) gives us
-- 그런데 산술식 상수 접기의 건전성(`Aexp.foldConstants_sound`)에 따라 다음 두 등식이 성립한다.

--  a₁.eval st = (a₁.foldConstants).eval st
--           a₂.eval st = (a₂.foldConstants).eval st

--  completing the case.
-- 이로써 이 경우의 증명이 끝난다.

theorem Bexp.foldConstants_sound :
    TransSound Bexp.foldConstants := by
  intro b st
  induction b with
  | bool b => cases b <;> rfl
  | eq a₁ a₂ =>
    have h₁ : Aexp.eval st a₁.foldConstants = Aexp.eval st a₁ :=
      Aexp.foldConstants_sound a₁ st
    have h₂ : Aexp.eval st a₂.foldConstants = Aexp.eval st a₂ :=
      Aexp.foldConstants_sound a₂ st
    cases Bexp.foldConstants_comp a₁ a₂ with
    | inl h =>
      -- The only interesting case: both `a₁` and `a₂` fold to
      -- constants
-- 따로 살펴볼 경우는 `a₁`과 `a₂`가 모두 상수로 접힐 때다.
      obtain ⟨n₁, n₂, hn₁, hn₂⟩ := h
      by_cases n₁ = n₂ <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | neq a₁ a₂ =>
    have h₁ : Aexp.eval st a₁.foldConstants = Aexp.eval st a₁ :=
      Aexp.foldConstants_sound a₁ st
    have h₂ : Aexp.eval st a₂.foldConstants = Aexp.eval st a₂ :=
      Aexp.foldConstants_sound a₂ st
    cases Bexp.foldConstants_comp a₁ a₂ with
    | inl h =>
      obtain ⟨n₁, n₂, hn₁, hn₂⟩ := h
      by_cases n₁ = n₂ <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | le a₁ a₂ =>
    sorry
  | gt a₁ a₂ =>
    sorry
  | not b ih =>
    cases Bexp.foldConstants_unary b with
    | inl h =>
      rcases h with h | h <;> simp_all [foldConstants]
    | inr h =>
      simp_all
  | and b₁ b₂ ih₁ ih₂ =>
    cases Bexp.foldConstants_binary b₁ b₂ with
    | inl h =>
      obtain ⟨h₁ | h₁, h₂ | h₂⟩ := h <;> simp_all [foldConstants]
    | inr h =>
      simp_all

--  ### Exercise (3 stars): Com.foldConstants_sound ⭐⭐⭐
-- ### 연습문제(별 3개): Com.foldConstants_sound ⭐⭐⭐

--  Complete the `while` case of the following proof.
-- 다음 증명에서 `while`의 경우를 완성하라.

theorem Com.foldConstants_sound :
    TransSound Com.foldConstants := by
  intro c
  induction c with
  | skip =>
      simp [Com.foldConstants]
  | asgn x a =>
      apply Com.congruence_asgn
      apply Aexp.foldConstants_sound
  | seq c₁ c₂ ih₁ ih₂ =>
      apply Com.congruence_seq <;> assumption
  | cond b c₁ c₂ ih₁ ih₂ =>
      simp only [Com.foldConstants]
      have hb : b.foldConstants ≃ b := by
        apply Bexp.foldConstants_sound
      -- If the optimization doesn't eliminate the `if`, then the
      -- result is easy to prove from the `ih` and
      -- `Bexp.foldConstants_sound`
-- 최적화가 `if`를 없애지 않는 경우에는 `ih`와 `Bexp.foldConstants_sound`로 쉽게 증명할 수 있다.
      cases heq : b.foldConstants <;>
        try (apply Com.congruence_if <;> simp_all)
      · case cond.bool b =>
          cases b with
          | false =>
              apply Com.equiv_trans <;> try assumption
              symm; apply Com.if_false; simp_all
          | true =>
              apply Com.equiv_trans <;> try assumption
              symm; apply Com.if_true; simp_all
  | whileDo b c ih =>
      sorry


-- (** ** Soundness of (0 + n) Elimination, Redux *)
-- ** 0 + n 제거의 건전성 다시 보기
--
-- (** **** Exercise: 4 stars, standard, optional (optimize_0plus_var)
-- **** 연습문제: 별 4개, 표준, 선택 (optimize_0plus_var)
--
--     Recall the definition [optimize_0plus] from the [Imp] chapter
--     of _Logical Foundations_:
-- _Logical Foundations_의 [Imp] 장에서 정의한 [optimize_0plus]를 떠올려 보자.
--
--     Fixpoint optimize_0plus (a:aexp) : aexp :=
--       match a with
--       | ANum n =>
--           ANum n
--       | <{ 0 + a2 }> =>
--           optimize_0plus a2
--       | <{ a1 + a2 }> =>
--           <{ (optimize_0plus a1) + (optimize_0plus a2) }>
--       | <{ a1 - a2 }> =>
--           <{ (optimize_0plus a1) - (optimize_0plus a2) }>
--       | <{ a1 * a2 }> =>
--           <{ (optimize_0plus a1) * (optimize_0plus a2) }>
--       end.
--
--    Note that this function is defined over the old version of [aexp]s,
--    without states.
-- 이 함수는 상태를 사용하지 않는 이전 버전의 [aexp]를 대상으로 정의했다.
--
--    Write a new version of this function that deals with variables (by
--    leaving them alone), plus analogous ones for [bexp]s and commands:
-- 변수를 만나면 그대로 두도록 함수를 새로 작성하라. [bexp]와 명령에도 같은 방식으로 함수를
-- 작성하라.
--
--      optimize_0plus_aexp
--      optimize_0plus_bexp
--      optimize_0plus_com
-- *)
--
-- Fixpoint optimize_0plus_aexp (a : aexp) : aexp
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Fixpoint optimize_0plus_bexp (b : bexp) : bexp
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Fixpoint optimize_0plus_com (c : com) : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_optimize_0plus:
--     optimize_0plus_com
--        <{ while X <> 0 do X := 0 + X - 1 end }>
--   =    <{ while X <> 0 do X := X - 1 end }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Prove that these three functions are sound, as we did for
--     [fold_constants_*].  Make sure you use the congruence lemmas in the
--     proof of [optimize_0plus_com] -- otherwise it will be _long_! *)
-- [fold_constants_*]에서와 같이 세 함수가 건전함을 증명하라. [optimize_0plus_com]을 증명할 때는
-- 합동성 보조정리를 이용하라. 그렇지 않으면 증명이 _길어진다_.
--
-- Theorem optimize_0plus_aexp_sound:
--   atrans_sound optimize_0plus_aexp.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem optimize_0plus_bexp_sound :
--   btrans_sound optimize_0plus_bexp.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem optimize_0plus_com_sound :
--   ctrans_sound optimize_0plus_com.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Finally, let's define a compound optimizer on commands that first
--     folds constants (using [fold_constants_com]) and then eliminates
--     [0 + n] terms (using [optimize_0plus_com]). *)
-- 마지막으로 명령에 두 최적화를 차례로 적용하는 함수를 정의하자. 먼저 [fold_constants_com]으로
-- 상수를 접고, 이어서 [optimize_0plus_com]으로 [0 + n] 항을 없앤다.
--
-- Definition optimizer (c : com) := optimize_0plus_com (fold_constants_com c).
--
-- (** Prove that this optimizer is sound. *)
-- 이 최적화 함수가 건전함을 증명하라.
--
-- Theorem optimizer_sound :
--   ctrans_sound optimizer.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

--  ### Soundness of (0 + n) Elimination, Redux
-- ### 0 + n 제거의 건전성 다시 보기

--  ### Exercise (4 stars): optimize0plus_var (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): optimize0plus_var (선택) ⭐⭐⭐⭐

--  Recall the definition `optimize0plus` from the Slang chapter:
-- Slang 장에서 정의한 `optimize0plus`를 떠올려 보자.
--
--      def optimize0plus (a : Aexp) : Aexp :=
--        match a with
--        | num   n          => num n
--        | plus  (num 0) e₂ => optimize0plus e₂
--        | plus  e₁      e₂ => plus  (optimize0plus e₁) (optimize0plus e₂)
--        | minus e₁      e₂ => minus (optimize0plus e₁) (optimize0plus e₂)
--        | mult  e₁      e₂ => mult  (optimize0plus e₁) (optimize0plus e₂)
--
--  Note that this function is defined over the old version of `Aexp`s,
--  without states.
-- 이 함수는 상태를 사용하지 않는 이전 버전의 `Aexp`를 대상으로 정의했다.
--
--  Write a new version of this function that deals with variables (by
--  leaving them alone), plus analogous ones for `Bexp`s and commands:
-- 변수를 만나면 그대로 두도록 함수를 새로 작성하라. `Bexp`와 명령에도 같은 방식으로 함수를
-- 작성하라.

--  Aexp.optimize0plus
--  Bexp.optimize0plus
--  Com.optimize0plus

def Aexp.optimize0plus (a : Aexp) : Aexp := sorry

def Bexp.optimize0plus (b : Bexp) : Bexp := sorry

def Com.optimize0plus (c : Com) : Com := sorry

theorem test_optimize0plus :
    Com.optimize0plus
       (imp { while (X ≠ 0) { X := 0 + X - 1 } }) =
    (imp { while (X ≠ 0) { X := X - 1 } }) := by
  sorry

--  Prove that these three functions are sound, as we did for
--  `foldConstants`. Make sure you use the congruence lemmas in the proof
--  for `Com.optimize0plus` - otherwise it will be *long*! As with the
--  proofs for `foldConstants`, you may find the `fun_induction` tactic
--  helpful here.
-- `foldConstants`에서 했듯이 세 함수가 모두 건전함을 증명하라. `Com.optimize0plus`의 증명에서
-- 합동성 보조정리를 써라. 쓰지 않으면 증명이 길어진다. `foldConstants`의 증명처럼 `fun_induction`
-- 전술이 도움이 될 수 있다.

theorem Aexp.optimize0plus_sound :
    TransSound Aexp.optimize0plus := by
  sorry

theorem Bexp.optimize0plus_sound :
    TransSound Bexp.optimize0plus := by
  sorry

theorem Com.optimize0plus_sound :
    TransSound Com.optimize0plus := by
  sorry

--  Finally, let's define a compound optimizer on commands that first folds
--  constants (using `Com.foldConstants`) and then eliminates `0 + n` terms
--  (using `Com.optimize0plus`).
-- 마지막으로 명령에 두 최적화를 차례로 적용하는 함수를 정의하자. 먼저 `Com.foldConstants`으로
-- 상수를 접고, 이어서 `Com.optimize0plus`으로 `0 + n` 항을 없앤다.

def optimizer (c : Com) := Com.optimize0plus (Com.foldConstants c)

--  Prove that this optimizer is sound.
-- 이 최적화 함수가 건전함을 증명하라.

theorem optimizer_sound : TransSound optimizer := by
  sorry


-- (** * Proving Inequivalence *)
-- * 동치가 아님을 증명하기
--
-- (** Next, let's look at some programs that are _not_ equivalent. *)
-- 이번에는 서로 동치가 _아닌_ 프로그램을 살펴보자.
--
-- (** Suppose that [c1] is a command of the form
-- [c1]이 다음과 같은 명령이고
--
--        X := a1; Y := a2
--
--     and [c2] is the command
-- [c2]는 다음 명령이라고 하자.
--
--        X := a1; Y := a2'
--
--     where [a2'] is formed by substituting [a1] for all occurrences
--     of [X] in [a2].
-- 여기서 [a2']는 [a2]에 나타나는 [X]를 모두 [a1]으로 치환한 식이다.
--
--     For example, [c1] and [c2] might be:
-- 예를 들어 [c1]과 [c2]는 다음과 같을 수 있다.
--
--        c1  =  (X := 42 + 53;
--                Y := Y + X)
--        c2  =  (X := 42 + 53;
--                Y := Y + (42 + 53))
--
--     Clearly, this _particular_ [c1] and [c2] are equivalent.  Is this
--     true in general? *)
-- 이 _특정한_ [c1]과 [c2]가 동치라는 것은 분명하다. 항상 그럴까?
--
-- (** We will see in a moment that it is not, but it is worthwhile
--     to pause, now, and see if you can find a counter-example on your
--     own. *)
-- 곧 항상 그렇지는 않다는 것을 확인할 텐데, 그 전에 잠시 멈추고 직접 반례를 찾아보자.
--
-- (** More formally, here is the function that substitutes an arithmetic
--     expression [u] for each occurrence of a given variable [x] in
--     another expression [a]: *)
-- 이를 형식화하기 위해, 식 [a]에 나타나는 변수 [x]를 모두 산술식 [u]로 치환하는 함수를 정의한다.
--
-- Fixpoint subst_aexp (x : string) (u : aexp) (a : aexp) : aexp :=
--   match a with
--   | ANum n       =>
--       ANum n
--   | AId x'       =>
--       if String.eqb x x' then u else AId x'
--   | <{ a1 + a2 }>  =>
--       <{ (subst_aexp x u a1) + (subst_aexp x u a2) }>
--   | <{ a1 - a2 }> =>
--       <{ (subst_aexp x u a1) - (subst_aexp x u a2) }>
--   | <{ a1 * a2 }>  =>
--       <{ (subst_aexp x u a1) * (subst_aexp x u a2) }>
--   end.
--
-- Example subst_aexp_ex :
--   subst_aexp X <{42 + 53}> <{Y + X}>
--   = <{ Y + (42 + 53)}>.
-- Proof. simpl. reflexivity. Qed.
--
-- (** And here is the property we are interested in, expressing the
--     claim that commands [c1] and [c2] as described above are
--     always equivalent.  *)
-- 이제 앞에서 설명한 명령 [c1]과 [c2]가 언제나 동치라는 주장을 명제로 나타내 보자.
--
-- Definition subst_equiv_property : Prop := forall x1 x2 a1 a2,
--   cequiv <{ x1 := a1; x2 := a2 }>
--          <{ x1 := a1; x2 := subst_aexp x1 a1 a2 }>.
--
-- (** Sadly, the property does _not_ always hold.
-- 아쉽게도 이 성질이 항상 성립하는 것은 _아니다_.
--
--     Here is a counterexample:
-- 다음 프로그램이 반례다.
--
--        X := X + 1; Y := X
--
--     If we perform the substitution, we get
-- 치환하면 다음 프로그램을 얻는다.
--
--        X := X + 1; Y := X + 1
--
--     which clearly isn't equivalent. *)
-- 이 프로그램은 원래 프로그램과 동치가 아니다.
--
-- Theorem subst_inequiv :
--   ~ subst_equiv_property.
-- Proof.
--   unfold subst_equiv_property.
--   intros Contra.
--
--   (* Here is the counterexample: assuming that [subst_equiv_property]
--      holds allows us to prove that these two programs are
--      equivalent... *)
-- 반례를 살펴보자. [subst_equiv_property]가 성립한다고 가정하면 다음 두 프로그램이 동치라고 증명할
-- 수 있고,
--   remember <{ X := X + 1;
--               Y := X }>
--       as c1.
--   remember <{ X := X + 1;
--               Y := X + 1 }>
--       as c2.
--   assert (cequiv c1 c2) by (subst; apply Contra).
--   clear Contra.
--
--   (* ... allows us to show that the command [c2] can terminate
--      in two different final states:
--         st1 = (Y !-> 1 ; X !-> 1)
--         st2 = (Y !-> 2 ; X !-> 1). *)
-- 그 결과 명령 [c2]가 서로 다른 두 최종 상태 st1 = (Y !-> 1 ; X !-> 1)과 st2 = (Y !-> 2 ; X !->
-- 1)에서 종료할 수 있다는 결론이 나온다.
--   remember (Y !-> 1 ; X !-> 1) as st1.
--   remember (Y !-> 2 ; X !-> 1) as st2.
--   assert (H1 : empty_st =[ c1 ]=> st1);
--   assert (H2 : empty_st =[ c2 ]=> st2);
--   try (subst;
--        apply E_Seq with (st' := (X !-> 1));
--        apply E_Asgn; reflexivity).
--   clear Heqc1 Heqc2.
--
--   apply H in H1.
--   clear H.
--
--   (* Finally, we use the fact that evaluation is deterministic
--      to obtain a contradiction. *)
-- 그러나 평가는 결정적이므로 모순이다.
--   assert (Hcontra : st1 = st2)
--     by (apply (ceval_deterministic c2 empty_st); assumption).
--   clear H1 H2.
--
--   assert (Hcontra' : st1 Y = st2 Y)
--     by (rewrite Hcontra; reflexivity).
--   subst. discriminate. Qed.
--
-- (** **** Exercise: 4 stars, standard, optional (better_subst_equiv)
-- **** 연습문제: 별 4개, 표준, 선택 (better_subst_equiv)
--
--     The equivalence we had in mind above was not complete nonsense --
--     in fact, it was actually almost right.  To make it correct, we
--     just need to exclude the case where the variable [X] occurs in the
--     right-hand side of the first assignment statement. *)
-- 앞에서 생각한 동치는 거의 맞았다. 첫 번째 대입문의 오른쪽에 변수 [X]가 나타나는 경우만 제외하면
-- 올바른 명제를 얻을 수 있다.
--
-- Inductive var_not_used_in_aexp (x : string) : aexp -> Prop :=
--   | VNUNum : forall n, var_not_used_in_aexp x (ANum n)
--   | VNUId : forall y, x <> y -> var_not_used_in_aexp x (AId y)
--   | VNUPlus : forall a1 a2,
--       var_not_used_in_aexp x a1 ->
--       var_not_used_in_aexp x a2 ->
--       var_not_used_in_aexp x (<{ a1 + a2 }>)
--   | VNUMinus : forall a1 a2,
--       var_not_used_in_aexp x a1 ->
--       var_not_used_in_aexp x a2 ->
--       var_not_used_in_aexp x (<{ a1 - a2 }>)
--   | VNUMult : forall a1 a2,
--       var_not_used_in_aexp x a1 ->
--       var_not_used_in_aexp x a2 ->
--       var_not_used_in_aexp x (<{ a1 * a2 }>).
--
-- Lemma aeval_weakening : forall x st a ni,
--   var_not_used_in_aexp x a ->
--   aeval (x !-> ni ; st) a = aeval st a.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Using [var_not_used_in_aexp], formalize and prove a correct version
--     of [subst_equiv_property]. *)
-- [var_not_used_in_aexp]를 사용하여 [subst_equiv_property]를 올바르게 고쳐 형식화하고 증명하라.
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 3 stars, standard (inequiv_exercise)
-- **** 연습문제: 별 3개, 표준 (inequiv_exercise)
--
--     Prove that an infinite loop is not equivalent to [skip] *)
-- 무한 루프가 [skip]과 동치가 아님을 증명하라.
--
-- Theorem inequiv_exercise:
--   ~ cequiv <{ while true do skip end }> <{ skip }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

--  ## Proving Inequivalence
-- ## 동치가 아님을 증명하기

--  Next, let's look at some programs that are *not* equivalent.
-- 이번에는 서로 동치가 _아닌_ 프로그램을 살펴보자.
--
--  Suppose that `c₁` is a command of the form
-- `c₁`이 다음과 같은 명령이고

--  X := a₁; Y := a₂

--  and `c₂` is the command
-- `c₂`는 다음 명령이라고 하자.

--  X := a₁; Y := a₂'

--  where `a₂'` is formed by substituting `a₁` for all occurrences of `X`
--  in `a₂`.
-- 여기서 `a₂'`는 `a₂`에 나타나는 `X`를 모두 `a₁`으로 치환한 식이다.
--
--  For example, `c₁` and `c₂` might be:
-- 예를 들어 `c₁`과 `c₂`는 다음과 같을 수 있다.

--  c₁  =  (X := 42 + 53;
--                 Y := Y + X)
--         c₂  =  (X := 42 + 53;
--                 Y := Y + (42 + 53))

--  Clearly, these *particular* `c₁` and `c₂` are equivalent. Is this true
--  in general?
-- 이 예제의 `c₁`과 `c₂`는 분명 동치다. 일반적으로도 그럴까?
--
--  We will see in a moment that it is not, but it is worthwhile to pause,
--  now, and see if you can find a counterexample on your own.
-- 곧 항상 그렇지는 않다는 것을 확인할 텐데, 그 전에 잠시 멈추고 직접 반례를 찾아보자.
--
--  More formally, here is the function that substitutes an arithmetic
--  expression `u` for each occurrence of a given variable `x` in another
--  expression `a`:
-- 이를 형식화하기 위해, 식 `a`에 나타나는 변수 `x`를 모두 산술식 `u`로 치환하는 함수를 정의한다.

def Aexp.subst (x : Ident) (u : Aexp) (a : Aexp) : Aexp :=
  match a with
  | Aexp.num n       =>
      Aexp.num n
  | Aexp.id x'       =>
      if x = x' then u else Aexp.id x'
  | (aexp { a₁ + a₂ })  =>
      (aexp { ~(Aexp.subst x u a₁) + ~(Aexp.subst x u a₂) })
  | (aexp { a₁ - a₂ }) =>
      (aexp { ~(Aexp.subst x u a₁) - ~(Aexp.subst x u a₂) })
  | (aexp { a₁ * a₂ })  =>
      (aexp { ~(Aexp.subst x u a₁) * ~(Aexp.subst x u a₂) })

example :
  Aexp.subst X (aexp { 42 + 53 }) (aexp { Y + X })
  = (aexp { Y + (42 + 53) }) := by rfl

--  And here is the property we are interested in, expressing the claim
--  that commands `c₁` and `c₂` as described above are always equivalent.
-- 이제 앞에서 설명한 명령 `c₁`과 `c₂`가 언제나 동치라는 주장을 명제로 나타내 보자.

def SubstEquivProperty : Prop := ∀ (x₁ x₂ : Ident) (a₁ a₂ : Aexp),
  (imp { x₁ := a₁; x₂ := a₂ }) ≃
  (imp { x₁ := a₁; x₂ := ~(Aexp.subst x₁ a₁ a₂) })

--  Sadly, the property does *not* always hold.
-- 아쉽게도 이 성질이 항상 성립하는 것은 _아니다_.
--
--  Here is a counterexample:
-- 다음 프로그램이 반례다.

--  X := X + 1; Y := X

--  If we perform the substitution, we get
-- 치환하면 다음 프로그램을 얻는다.

--  X := X + 1; Y := X + 1

--  which clearly isn't equivalent.
-- 이 프로그램은 원래 프로그램과 동치가 아니다.

theorem subst_inequiv : ¬ SubstEquivProperty := by
  rw [SubstEquivProperty]
  intro contra

  /- Here is the counterexample: assuming that `SubstEquivProperty`
     holds allows us to prove that these two programs are
     equivalent... -/
-- 반례를 살펴보자. `SubstEquivProperty`가 성립한다고 가정하면 다음 두 프로그램이 동치라고 증명할
-- 수 있고,
  let c₁ := imp {X := X + 1; Y := X}
  let c₂ := imp {X := X + 1; Y := X + 1}
  have h : c₁ ≃ c₂ := by
    apply contra
  clear contra

  /- ... allows us to show that the command `c₂` can terminate
     in two different final states:
        st₁ = (Y →ₜ 1 ; X →ₜ 1)
        st₂ = (Y →ₜ 2 ; X →ₜ 1). -/
-- 이 가정으로 명령 `c₂`가 서로 다른 두 최종 상태 st₁ = (Y →ₜ 1 ; X →ₜ 1), st₂ = (Y →ₜ 2 ; X →ₜ
-- 1)에서 종료할 수 있음을 보일 수 있다.
  let st₁ := Y →ₜ 1 ; X →ₜ 1
  let st₂ := Y →ₜ 2 ; X →ₜ 1
  have h₁ : ∅ =[ c₁ ]=> st₁ := by
    constructor <;> constructor <;> rfl
  have h₂ : ∅ =[ c₂ ]=> st₂ := by
    constructor <;> constructor <;> rfl

  -- Finally, we use the fact that evaluation is deterministic to
  -- obtain a contradiction.
-- 그러나 평가는 결정적이므로 모순이다.
  apply h.mp at h₁
  apply ceval_deterministic h₁ at h₂
  have contra : st₁[Y] = st₂[Y] := by rw [h₂]
  rw [TotalMap.update_eq, TotalMap.update_eq] at contra
  contradiction

--  ### Exercise (4 stars): better_subst_equiv (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): better_subst_equiv (선택) ⭐⭐⭐⭐

--  The equivalence we had in mind above was not complete nonsense - in
--  fact, it was actually almost right. To make it correct, we just need to
--  exclude the case where the variable `X` occurs in the right-hand side
--  of the first assignment statement.
-- 앞에서 생각한 동치는 거의 맞았다. 첫 번째 대입문의 오른쪽에 변수 `X`가 나타나는 경우만 제외하면
-- 올바른 명제를 얻을 수 있다.

inductive VarNotUsedInAexp (x : Ident) : Aexp → Prop where
  | num {n : Nat} : VarNotUsedInAexp x (Aexp.num n)
  | id {y : Ident} (h : x ≠ y) : VarNotUsedInAexp x (Aexp.id y)
  | plus {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ + a₂ }))
  | minus {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ - a₂ }))
  | mult {a₁ a₂ : Aexp}
      (h₁ : VarNotUsedInAexp x a₁)
      (h₂ : VarNotUsedInAexp x a₂) :
      VarNotUsedInAexp x ((aexp { a₁ * a₂ }))

theorem Aexp.eval_weakening {x : Ident} {st : State} {a : Aexp}
  {ni : Nat}
  (h : VarNotUsedInAexp x a) :
  a.eval (x →ₜ ni ; st) = a.eval st := by

  induction a with
  | num n => rfl
  | id y =>
      inversion h; simp only [Aexp.eval]
      apply TotalMap.update_neq; assumption
  | plus a₁ a₂ ih₁ ih₂
  | minus a₁ a₂ ih₁ ih₂
  | mult a₁ a₂ ih₁ ih₂ =>
      simp only [Aexp.eval]; inversion h;
      rw [ih₁, ih₂] <;> assumption

--  Using `VarNotUsedInAexp`, formalize and prove a correct version of
--  `SubstEquivProperty`.
-- `VarNotUsedInAexp`를 사용하여 `SubstEquivProperty`를 올바르게 고쳐 형식화하고 증명하라.

--  ### Exercise (3 stars): inequiv_exercise ⭐⭐⭐
-- ### 연습문제(별 3개): inequiv_exercise ⭐⭐⭐

--  Prove that an infinite loop is not equivalent to `skip`.
-- 무한 루프가 `skip`과 동치가 아님을 증명하라.

theorem inequiv_exercise :
  ¬ (imp { while (true) {skip} } ≃ imp { skip }) := by

  sorry


-- (** * Extended Exercise: Nondeterministic Imp *)
-- * 확장 연습문제: 비결정적 Imp
--
-- (** As we have seen (in theorem [ceval_deterministic] in the [Imp]
--     chapter), Imp's evaluation relation is deterministic.  However,
--     _non_-determinism is an important part of the definition of many
--     real programming languages. For example, in many imperative
--     languages (such as C and its relatives), the order in which
--     function arguments are evaluated is unspecified: the program
--     fragment
-- [Imp] 장의 정리 [ceval_deterministic]에서 보았듯이 Imp의 평가 관계는 결정적이다. 하지만 실제
-- 프로그래밍 언어에서는 _비결정성_도 중요한 역할을 한다. 예를 들어 C와 그 계열을 비롯한 많은
-- 명령형 언어에서는 함수 인수의 평가 순서를 지정하지 않는다. 다음 코드를 보자.
--
--       x = 0;
--       f(++x, x)
--
--     might call [f] with arguments [(1, 0)] or [(1, 1)], depending how
--     the compiler chooses to order things.  This can be a little
--     confusing for programmers, but it gives compiler writers useful
--     freedom.
-- 컴파일러가 선택한 순서에 따라 [f]를 [(1, 0)] 또는 [(1, 1)]로 호출할 수도 있다. 프로그래머는 조금
-- 헷갈릴 수 있지만 컴파일러를 만드는 사람은 그만큼 자유롭게 구현할 수 있다.
--
--     In this exercise, we will extend Imp with a simple
--     nondeterministic command and study how this change affects
--     program equivalence.  The new command has the syntax [HAVOC X],
--     where [X] is an identifier. The effect of executing [HAVOC X] is
--     to assign an _arbitrary_ number to the variable [X],
--     nondeterministically. For example, after executing the program:
-- 이 연습문제에서는 Imp에 간단한 비결정적 명령을 추가하고, 이 변화가 프로그램 동치에 미치는 영향을
-- 살펴본다. 새 명령의 문법은 [HAVOC X]이며 [X]는 식별자다. [HAVOC X]를 실행하면 비결정적으로 정한
-- _임의의_ 수를 변수 [X]에 대입한다. 예를 들어 다음 프로그램을 실행해 보자.
--
--       HAVOC Y;
--       Z := Y * 2
--
--     the value of [Y] can be any number, while the value of [Z] is
--     twice that of [Y] (so [Z] is always even). Note that we are not
--     saying anything about the _probabilities_ of the outcomes -- just
--     that there are (infinitely) many different outcomes that can
--     possibly happen after executing this nondeterministic code.
-- [Y]에는 어떤 수든 들어갈 수 있지만 [Z]는 [Y]의 두 배이므로 항상 짝수다. 여기서는 각 결과가 나올
-- _확률_을 다루지 않는다. 이 비결정적 코드의 실행 결과로 무한히 많은 값이 가능하다는 뜻이다.
--
--     In a sense, a variable on which we do [HAVOC] roughly corresponds
--     to an uninitialized variable in a low-level language like C.  After
--     the [HAVOC], the variable holds a fixed but arbitrary number.  Most
--     sources of nondeterminism in language definitions are there
--     precisely because programmers don't care which choice is made (and
--     so it is good to leave it open to the compiler to choose whichever
--     will run faster).
-- [HAVOC]를 적용한 변수는 C 같은 저수준 언어의 초기화되지 않은 변수에 대략 비유할 수 있다. [HAVOC]를
-- 실행한 직후 변수에는 임의로 정해진 하나의 수가 들어 있다. 언어 정의에서 허용하는 비결정성은 대개
-- 어떤 선택을 해도 프로그래머에게 차이가 없어서 생긴다. 이때는 컴파일러가 더 빠른 쪽을 선택할 수
-- 있도록 여지를 남기는 편이 좋다.
--
--     We call this new language _Himp_ ("Imp extended with [HAVOC]"). *)
-- 이 언어를 _Himp_라고 부르자. “[HAVOC]로 확장한 Imp”라는 뜻이다.
--
-- Module Himp.
--
-- (** To formalize Himp, we first add a clause to the definition of
--     commands. *)
-- Himp를 형식화하려면 먼저 명령의 정의에 생성자 하나를 추가한다.
--
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CHavoc : string -> com.                (* <--- NEW *)
--
-- Notation "'havoc' l" := (CHavoc l)
--                           (in custom com at level 60, l constr at level 0).
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- (** **** Exercise: 2 stars, standard (himp_ceval)
-- **** 연습문제: 별 2개, 표준 (himp_ceval)
--
--     Now, we must extend the operational semantics. We have provided
--    a template for the [ceval] relation below, specifying the big-step
--    semantics. What rule(s) must be added to the definition of [ceval]
--    to formalize the behavior of the [HAVOC] command? *)
-- 이제 연산 의미론도 확장해야 한다. 아래에는 큰걸음 의미론을 나타내는 [ceval] 관계의 틀이 있다.
-- [HAVOC]의 동작을 형식화하려면 [ceval]의 정의에 어떤 규칙을 추가해야 하는가?
--
-- Reserved Notation
--          "st0 '=[' c ']=>' st1"
--          (at level 40, c custom com at level 99,
--           st0 constr, st1 constr at next level,
--           format "'[hv' st0  =[ '/  ' '[' c ']' '/' ]=>  st1 ']'").
--
-- Inductive ceval : com -> state -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a n x,
--       aeval st a = n ->
--       st =[ x := a ]=> (x !-> n ; st)
--   | E_Seq : forall c1 c2 st st' st'',
--       st  =[ c1 ]=> st'  ->
--       st' =[ c2 ]=> st'' ->
--       st  =[ c1 ; c2 ]=> st''
--   | E_IfTrue : forall st st' b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_IfFalse : forall st st' b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> st
--   | E_WhileTrue : forall st st' st'' b c,
--       beval st b = true ->
--       st  =[ c ]=> st' ->
--       st' =[ while b do c end ]=> st'' ->
--       st  =[ while b do c end ]=> st''
-- (* FILL IN HERE *)
--
--   where "st =[ c ]=> st'" := (ceval c st st').
--
-- (** As a sanity check, the following claims should be provable for
--     your definition: *)
-- 정의가 의도와 맞는지 확인하기 위해 다음 명제들을 증명해 보라.
--
-- Example havoc_example1 : empty_st =[ havoc X ]=> (X !-> 0).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example havoc_example2 :
--   empty_st =[ skip; havoc Z ]=> (Z !-> 42).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_Check_rule_for_HAVOC : option (nat*string) := None.
-- (** [] *)
--
-- (** Finally, we repeat the definition of command equivalence from above: *)
-- 마지막으로 앞에서 본 명령 동치의 정의를 다시 적는다.
--
-- Definition cequiv (c1 c2 : com) : Prop := forall st st' : state,
--   st =[ c1 ]=> st' <-> st =[ c2 ]=> st'.
--
-- (** Let's apply this definition to prove some nondeterministic
--     programs equivalent / inequivalent. *)
-- 이 정의를 적용해 비결정적 프로그램들이 동치인지 증명해 보자.
--
-- (** **** Exercise: 3 stars, standard (havoc_swap)
-- **** 연습문제: 별 3개, 표준 (havoc_swap)
--
--     Are the following two programs equivalent? *)
-- 다음 두 프로그램은 동치인가?
--
-- Definition pXY :=
--   <{ havoc X ; havoc Y }>.
--
-- Definition pYX :=
--   <{ havoc Y; havoc X }>.
--
-- (** If you think they are equivalent, prove it. If you think they are
--     not, prove that. *)
-- 동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라.
--
-- Theorem pXY_cequiv_pYX :
--   cequiv pXY pYX \/ ~cequiv pXY pYX.
-- Proof.
--   (* Hint: You may want to use [t_update_permute] at some point,
--      in which case you'll probably be left with [X <> Y] as a
--      hypothesis. You can use [discriminate] to discharge this. *)
-- 힌트: 증명 중에 [t_update_permute]가 유용할 수 있다. 그러면 [X <> Y]를 보여야 할 텐데, 이는
-- [discriminate]로 해결할 수 있다.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, standard, optional (havoc_copy)
-- **** 연습문제: 별 4개, 표준, 선택 (havoc_copy)
--
--     Are the following two programs equivalent? *)
-- 다음 두 프로그램은 동치인가?
--
-- Definition ptwice :=
--   <{ havoc X; havoc Y }>.
--
-- Definition pcopy :=
--   <{ havoc X; Y := X }>.
--
-- (** If you think they are equivalent, then prove it. If you think they
--     are not, then prove that.  (Hint: You may find the [assert] tactic
--     useful.) *)
-- 동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라. (힌트: [assert]
-- 전술이 유용할 수 있다.)
--
-- Theorem ptwice_cequiv_pcopy :
--   cequiv ptwice pcopy \/ ~cequiv ptwice pcopy.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The definition of program equivalence we are using here has some
--     subtle consequences on programs that may loop forever.  What
--     [cequiv] says is that the set of possible _terminating_ outcomes
--     of two equivalent programs is the same. However, in a language
--     with nondeterminism, like Himp, some programs always terminate,
--     some programs always diverge, and some programs can
--     nondeterministically terminate in some runs and diverge in
--     others. The final part of the following exercise illustrates this
--     phenomenon.
-- 여기서 사용하는 동치의 정의는 끝없이 반복할 수 있는 프로그램에서 다소 미묘한 결과를 낳는다.
-- [cequiv]는 두 프로그램에서 _종료하는_ 실행이 만들어 내는 결과의 집합이 같다고 말한다. 하지만
-- Himp 같은 비결정적 언어에는 항상 종료하는 프로그램, 항상 발산하는 프로그램, 그리고 같은
-- 프로그램인데도 어떤 실행은 종료하고 다른 실행은 발산하는 경우가 있다. 다음 연습문제의 마지막
-- 부분에서 이 현상을 살펴본다.
-- *)
--
-- (** **** Exercise: 4 stars, advanced (p1_p2_term)
-- **** 연습문제: 별 4개, 심화 (p1_p2_term)
--
--     Consider the following commands: *)
-- 다음 명령들을 살펴보자.
--
-- Definition p1 : com :=
--   <{ while ~ (X = 0) do
--        havoc Y;
--        X := X + 1
--      end }>.
--
-- Definition p2 : com :=
--   <{ while ~ (X = 0) do
--        skip
--      end }>.
--
-- (** Intuitively, [p1] and [p2] have the same termination behavior:
--     either they loop forever, or they terminate in the same state they
--     started in.  We can capture the termination behavior of [p1] and
--     [p2] individually with these lemmas: *)
-- 직관적으로 [p1]과 [p2]의 종료 동작은 같다. 끝없이 반복하거나, 시작한 상태 그대로 종료한다. 다음
-- 두 보조정리로 [p1]과 [p2] 각각의 종료 동작을 표현할 수 있다.
--
-- Lemma p1_may_diverge : forall st st', st X <> 0 ->
--   ~ st =[ p1 ]=> st'.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Lemma p2_may_diverge : forall st st', st X <> 0 ->
--   ~ st =[ p2 ]=> st'.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced (p1_p2_equiv)
-- **** 연습문제: 별 4개, 심화 (p1_p2_equiv)
--
--     Use these two lemmas to prove that [p1] and [p2] are actually
--     equivalent. *)
-- 두 보조정리를 이용해 [p1]과 [p2]가 동치임을 증명하라.
--
-- Theorem p1_p2_equiv : cequiv p1 p2.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced (p3_p4_inequiv)
-- **** 연습문제: 별 4개, 심화 (p3_p4_inequiv)
--
--     Prove that the following programs are _not_ equivalent.  (Hint:
--     What should the value of [Z] be when [p3] terminates?  What about
--     [p4]?) *)
-- 다음 프로그램이 동치가 _아님_을 증명하라. (힌트: [p3]가 종료하면 [Z]는 어떤 값이어야 하는가?
-- [p4]는 어떠한가?)
--
-- Definition p3 : com :=
--   <{ Z := 1;
--      while X <> 0 do
--        havoc X;
--        havoc Z
--      end }>.
--
-- Definition p4 : com :=
--   <{ X := 0;
--      Z := 1 }>.
--
-- Theorem p3_p4_inequiv : ~ cequiv p3 p4.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 5 stars, advanced, optional (p5_p6_equiv)
-- **** 연습문제: 별 5개, 심화, 선택 (p5_p6_equiv)
--
--     Prove that the following commands are equivalent.  (Hint: As
--     mentioned above, our definition of [cequiv] for Himp only takes
--     into account the sets of possible terminating configurations: two
--     programs are equivalent if and only if the set of possible terminating
--     states is the same for both programs when given a same starting state
--     [st].  If [p5] terminates, what should the final state be? Conversely,
--     is it always possible to make [p5] terminate?) *)
-- 다음 두 명령이 동치임을 증명하라. (힌트: Himp의 [cequiv]는 종료할 수 있는 상태들의 집합만
-- 고려한다. 같은 상태 [st]에서 시작할 때 두 프로그램의 가능한 최종 상태 집합이 같으면, 그리고
-- 그때에만 두 프로그램은 동치다. [p5]가 종료한다면 최종 상태는 어떠해야 하는가? 반대로 언제나 [p5]가
-- 종료하게 할 수 있는가?)
--
-- Definition p5 : com :=
--   <{ while X <> 1 do
--        havoc X
--      end }>.
--
-- Definition p6 : com :=
--   <{ X := 1 }>.
--
-- Theorem p5_p6_equiv : cequiv p5 p6.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- End Himp.
--
-- (* ################################################################# *)

--  ## Extended Exercise: Nondeterministic Imp
-- ## 확장 연습문제: 비결정적 Imp

--  As we have seen (in theorem `ceval_deterministic` in the Imp chapter),
--  Imp's evaluation relation is deterministic. However, *non*-determinism
--  is an important part of the definition of many real programming
--  languages. For example, in many imperative languages (such as C and its
--  relatives), the order in which function arguments are evaluated is
--  unspecified: the program fragment
-- Imp 장의 `ceval_deterministic` 정리에서 보았듯이 Imp의 평가 관계는 결정적이다. 하지만 실제
-- 프로그래밍 언어의 정의에서는 비결정성도 중요하다. 가령 C와 그 계열의 언어를 비롯한 여러 명령형
-- 언어는 함수 인자의 평가 순서를 정하지 않는다. 따라서 다음 코드 조각은

--  x = 0;
--    f(++x, x)

--  might call `f` with arguments `(1, 0)` or `(1, 1)`, depending on how
--  the compiler chooses to order things. This can be a little confusing
--  for programmers, but it gives compiler writers useful freedom.
-- 컴파일러가 정한 평가 순서에 따라 `f`를 `(1, 0)` 또는 `(1, 1)`로 호출할 수 있다. 프로그래머
-- 입장에서는 혼란스러울 수 있지만 컴파일러를 만드는 사람에게는 유용한 자유다.
--
--  In this exercise, we will extend Imp with a simple nondeterministic
--  command and study how this change affects program equivalence. The new
--  command has the syntax `havoc X`, where `X` is an identifier. The
--  effect of executing `havoc X` is to assign an *arbitrary* number to the
--  variable `X`, nondeterministically. For example, after executing the
--  program:
-- 이 연습문제에서는 Imp에 간단한 비결정적 명령을 추가하고, 이 변화가 프로그램 동치에 미치는 영향을
-- 살펴본다. 새 명령의 문법은 `havoc X`이며 `X`는 식별자다. `havoc X`를 실행하면 비결정적으로 정한
-- _임의의_ 수를 변수 `X`에 대입한다. 예를 들어 다음 프로그램을 실행해 보자.
--
--        havoc Y;
--        Z := Y * 2
--
--  the value of `Y` can be any number, while the value of `Z` is twice
--  that of `Y` (so `Z` is always even). Note that we are not saying
--  anything about the *probabilities* of the outcomes -- just that there
--  are (infinitely) many different outcomes that can possibly happen after
--  executing this nondeterministic code.
-- `Y`에는 어떤 수든 들어갈 수 있지만 `Z`는 `Y`의 두 배이므로 항상 짝수다. 여기서는 각 결과가 나올
-- _확률_을 다루지 않는다. 이 비결정적 코드의 실행 결과로 무한히 많은 값이 가능하다는 뜻이다.
--
--  In a sense, a variable on which we do `havoc` roughly corresponds to an
--  uninitialized variable in a low-level language like C. After the
--  `havoc`, the variable holds a fixed but arbitrary number. Most sources
--  of nondeterminism in language definitions are there precisely because
--  programmers don't care which choice is made (and so it is good to leave
--  it open to the compiler to choose whichever will run faster).
-- `havoc`를 적용한 변수는 C 같은 저수준 언어의 초기화되지 않은 변수에 대략 비유할 수 있다. `havoc`를
-- 실행한 직후 변수에는 임의로 정해진 하나의 수가 들어 있다. 언어 정의에서 허용하는 비결정성은 대개
-- 어떤 선택을 해도 프로그래머에게 차이가 없어서 생긴다. 이때는 컴파일러가 더 빠른 쪽을 선택할 수
-- 있도록 여지를 남기는 편이 좋다.
--
--  We call this new language *Himp* ("Imp extended with `havoc`").
-- 이 언어를 _Himp_라고 부르자. “`havoc`로 확장한 Imp”라는 뜻이다.

namespace Himp

--  To formalize Himp, we first add a clause to the definition of commands.
-- Himp를 형식화하려면 먼저 명령의 정의에 생성자 하나를 추가한다.

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | havoc : Ident → Com  --  <--- NEW

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
namespace Com

/-- Havoc -/
syntax:max "havoc" ppHardSpace ident : imp_com

open Lean

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| havoc $x:ident) => ``(Com.havoc $x)
      | `(imp_com| $x:ident) => ``(($x : Com))
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
        ``(Com.asgn $x (aexp {$a}))
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return Imp.Elab.withSourceInfoOf s stx

end Com

open scoped Com

namespace Delab
open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.havoc]
def unexpandComHavoc : Unexpander
  | `($_ $x:ident) => `(imp { havoc $x:ident })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-- info: imp {havoc X} : Com -/
#guard_msgs in
#check imp { havoc X }
--  END DETAILS
-- 세부 설명 끝

--  ### Exercise (2 stars): himp_eval ⭐⭐
-- ### 연습문제(별 2개): himp_eval ⭐⭐

--  Now, we must extend the operational semantics. We have provided a
--  template for the `Com.EvalR` relation below, specifying the big-step
--  semantics. What rule(s) must be added to the definition of `Com.EvalR`
--  to formalize the behavior of the `havoc` command?
-- 이제 연산 의미론도 확장해야 한다. 아래에는 큰걸음 의미론을 나타내는 `Com.EvalR` 관계의 틀이
-- 있다. `havoc`의 동작을 형식화하려면 `Com.EvalR`의 정의에 어떤 규칙을 추가해야 하는가?

inductive Com.EvalR : Com → State → State → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (x →ₜ n ; st)
  | seq {c₁ c₂ : Com} {st st' st'' : State}
      (h₁ : EvalR c₁ st st') (h₂ : EvalR c₂ st' st'') :
      EvalR (imp {c₁; c₂}) st st''
  | ifTrue {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st st') :
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c}}) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c}}) st' st'') :
      EvalR (imp {while (b) {c}}) st st''
--  FILL IN HERE

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands)
-- 다음 세부 사항은 건너뛰어도 좋다. 명령 표기법을 구현하는 부분이다.
open scoped HasEval

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl
--  END DETAILS
-- 세부 설명 끝

--  As a sanity check, the following claims should be provable for your
--  definition:
-- 정의가 의도와 맞는지 확인하기 위해 다음 명제들을 증명해 보라.

example : ∅ =[ havoc X ]=> (X →ₜ 0) := by
  sorry

example : ∅ =[ skip; havoc Z ]=> (Z →ₜ 42) := by
  sorry

--  Finally, we repeat the definition of command equivalence from above:
-- 마지막으로 앞에서 본 명령 동치의 정의를 다시 적는다.

def Com.Equiv (c₁ c₂ : Com) : Prop :=
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st')

instance : Equiv Com where
  equiv := Com.Equiv

@[simp]
theorem Com.equiv_notation {c₁ c₂ : Com} :
    c₁.Equiv c₂ ↔ c₁ ≃ c₂ := by rfl
@[simp]
theorem Com.equiv_def {c₁ c₂ : Com} : c₁ ≃ c₂ ↔
    ∀ {st st' : State},
      (st =[ c₁ ]=> st') ↔ (st =[ c₂ ]=> st') := by rfl

--  Let's apply this definition to prove some nondeterministic programs
--  equivalent / inequivalent.
-- 이 정의를 적용해 비결정적 프로그램들이 동치인지 증명해 보자.

--  ### Exercise (3 stars): havoc_swap ⭐⭐⭐
-- ### 연습문제(별 3개): havoc_swap ⭐⭐⭐

--  Are the following two programs equivalent?
-- 다음 두 프로그램은 동치인가?

def pXY := imp { havoc X; havoc Y }

def pYX := imp { havoc Y; havoc X }

--  If you think they are equivalent, prove it. If you think they are not,
--  prove that.
-- 동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라.

theorem pXY_cequiv_pYX :
  (pXY ≃ pYX) ∨ ¬ (pXY ≃ pYX) := by
/- Hint: You may want to use `TotalMap.update_permute` at some point,
     in which case you'll probably be left with `X ≠ Y` as a
     hypothesis. You can use `contradiction` to discharge this. -/
-- 힌트: 증명 중에 `TotalMap.update_permute`가 유용할 수 있다. 그러면 `X ≠ Y`를 보여야 할 텐데,
-- 이는 `contradiction`로 해결할 수 있다.
  sorry

--  ### Exercise (4 stars): havoc_copy (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): havoc_copy (선택) ⭐⭐⭐⭐

--  Are the following two programs equivalent?
-- 다음 두 프로그램은 동치인가?

def ptwice :=
  (imp { havoc X; havoc Y })

def pcopy :=
  (imp { havoc X; Y := X })

--  If you think they are equivalent, then prove it. If you think they are
--  not, then prove that. (Hint: You may find the `have` tactic useful.)
-- 동치라고 생각하면 동치임을, 그렇지 않다고 생각하면 동치가 아님을 증명하라. (힌트: `have` 전술이
-- 유용할 수 있다.)

theorem ptwice_equiv_pcopy :
  (ptwice ≃ pcopy) ∨ ¬(ptwice ≃ pcopy) := by

  sorry

--  (End of exercise)
-- (연습문제 끝)

--  The definition of program equivalence we are using here has some subtle
--  consequences for programs that may loop forever. What `Equiv` says is
--  that the set of possible *terminating* outcomes of two equivalent
--  programs is the same. However, in a language with nondeterminism, like
--  Himp, some programs always terminate, some programs always diverge, and
--  some programs can nondeterministically terminate in some runs and
--  diverge in others. The last of the following exercises, `p₅_p₆_equiv`,
--  illustrates this phenomenon.
-- 여기서 쓰는 프로그램 동치의 정의에는 무한히 반복할 수 있는 프로그램에 관해 주의할 점이 있다.
-- `Equiv`는 두 프로그램이 종료할 때 도달할 수 있는 상태들의 집합이 같다는 뜻이다. 하지만 Himp처럼
-- 비결정성이 있는 언어에서는 항상 종료하는 프로그램, 항상 발산하는 프로그램, 실행할 때마다
-- 종료하거나 발산할 수 있는 프로그램이 모두 존재한다. 마지막 연습문제 `p₅_p₆_equiv`에서 이 현상을
-- 확인한다.

--  ### Exercise (4 stars): p₁_p₂_term (Advanced) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): p₁_p₂_term (고급) ⭐⭐⭐⭐

--  Consider the following commands:
-- 다음 명령들을 살펴보자.

def p₁ : Com :=
  imp {
    while (¬ (X = 0)) {
       havoc Y;
       X := X + 1
    }
  }

def p₂ : Com :=
  imp {
    while (¬ (X = 0)) {
       skip
    }
  }

--  Intuitively, `p₁` and `p₂` have the same termination behavior: either
--  they loop forever, or they terminate in the same state they started in.
--  We can capture the termination behavior of `p₁` and `p₂` individually
--  with these lemmas:
-- 직관적으로 `p₁`과 `p₂`의 종료 동작은 같다. 끝없이 반복하거나, 시작한 상태 그대로 종료한다. 다음
-- 두 보조정리로 `p₁`과 `p₂` 각각의 종료 동작을 표현할 수 있다.

theorem p₁_may_diverge (st st' : State) (h : st[X] ≠ 0) :
  ¬ (st =[ p₁ ]=> st') := by
  sorry

theorem p₂_may_diverge (st st' : State) (h : st[X] ≠ 0) :
  ¬ (st =[ p₂ ]=> st') := by
  sorry

--  ### Exercise (4 stars): p₁_p₂_equiv (Advanced) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): p₁_p₂_equiv (고급) ⭐⭐⭐⭐

--  Use these two lemmas to prove that `p₁` and `p₂` are actually
--  equivalent.
-- 두 보조정리를 이용해 `p₁`과 `p₂`가 동치임을 증명하라.

theorem p₁_p₂_equiv : p₁ ≃ p₂ := by
  sorry

--  ### Exercise (4 stars): p₃_p₄_inequiv (Advanced) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): p₃_p₄_inequiv (고급) ⭐⭐⭐⭐

--  Prove that the following programs are *not* equivalent. (Hint: What
--  should the value of `Z` be when `p₃` terminates? What about `p₄`?)
-- 다음 프로그램이 동치가 _아님_을 증명하라. (힌트: `p₃`가 종료하면 `Z`는 어떤 값이어야 하는가?
-- `p₄`는 어떠한가?)

def p₃ : Com :=
  imp {
    Z := 1;
    while (X ≠ 0) {
      havoc X;
      havoc Z
    }
  }

def p₄ : Com :=
  imp {
    X := 0;
    Z := 1
  }

theorem p₃_p₄_inequiv : ¬ (p₃ ≃ p₄) := by
  sorry

--  ### Exercise (5 stars): p₅_p₆_equiv (Advanced, Optional) ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): p₅_p₆_equiv (고급, 선택) ⭐⭐⭐⭐⭐

--  Prove that the following commands are equivalent. (Hint: As mentioned
--  above, our definition of `Equiv` for Himp only takes into account the
--  sets of possible terminating configurations: two programs are
--  equivalent if and only if the set of possible terminating states is the
--  same for both programs when given the same starting state `st`. If `p₅`
--  terminates, what should the final state be? Conversely, is it always
--  possible to make `p₅` terminate?)
-- 다음 명령들이 동치임을 증명하라. 힌트: Himp의 `Equiv` 정의는 종료할 때 도달 가능한 상태들의
-- 집합만 본다. 즉 같은 초기 상태 `st`를 주었을 때 두 프로그램의 최종 상태 집합이 같아야 하고,
-- 그것만으로 충분하다. `p₅`가 종료하면 최종 상태는 어떠해야 할까? 반대로 `p₅`를 종료시키는 실행을
-- 언제나 선택할 수 있을까?

def p₅ : Com :=
  imp {
    while (X ≠ 1) {
      havoc X
    }
  }

def p₆ : Com := imp { X := 1 }

theorem p₅_p₆_equiv : p₅ ≃ p₆ := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end Himp


-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- (** **** Exercise: 3 stars, standard, optional (swap_noninterfering_assignments)
-- **** 연습문제: 별 3개, 표준, 선택 (swap_noninterfering_assignments)
--
--     (Hint: You may or may not -- depending how you approach it -- need
--     to use [functional_extensionality] explicitly for this one.) *)
-- (힌트: 접근 방법에 따라 [functional_extensionality]를 명시적으로 써야 할 수도, 그렇지 않을 수도
-- 있다.)
--
-- Theorem swap_noninterfering_assignments: forall l1 l2 a1 a2,
--   l1 <> l2 ->
--   var_not_used_in_aexp l1 a2 ->
--   var_not_used_in_aexp l2 a1 ->
--   cequiv
--     <{ l1 := a1; l2 := a2 }>
--     <{ l2 := a2; l1 := a1 }>.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, standard, optional (for_while_equiv)
-- **** 연습문제: 별 4개, 표준, 선택 (for_while_equiv)
--
--     This exercise extends the optional [add_for_loop] exercise from
--     the [Imp] chapter, where you were asked to extend the language
--     of commands with C-style [for] loops.  Prove that the command:
-- 이 문제는 [Imp] 장에서 명령 언어에 C 스타일 [for] 루프를 추가했던 선택 연습문제 [add_for_loop]의
-- 후속 문제다. 다음 명령이
--
--       for (c1; b; c2) {
--           c3
--       }
--
--     is equivalent to:
-- 아래 명령과 동치임을 증명하라.
--
--        c1;
--        while b do
--          c3;
--          c2
--        end
-- *)
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 4 stars, advanced, optional (capprox)
-- **** 연습문제: 별 4개, 심화, 선택 (capprox)
--
--     In this exercise we define an asymmetric variant of program
--     equivalence we call _program approximation_. We say that a
--     program [c1] _approximates_ a program [c2] when, for each of
--     the initial states for which [c1] terminates, [c2] also terminates
--     and produces the same final state. Formally, program approximation
--     is defined as follows: *)
-- 이 문제에서는 프로그램 동치의 비대칭 변형인 _프로그램 근사_를 정의한다. [c1]이 종료하는 모든
-- 초기 상태에서 [c2]도 종료하고 같은 최종 상태를 만들면 [c1]이 [c2]를 _근사한다_고 한다. 형식적인
-- 정의는 다음과 같다.
--
-- Definition capprox (c1 c2 : com) : Prop := forall (st st' : state),
--   st =[ c1 ]=> st' -> st =[ c2 ]=> st'.
--
-- (** For example, the program
-- 예를 들어 다음 프로그램은
--
--   c1 = while X <> 1 do
--          X := X - 1
--        end
--
--     approximates [c2 = X := 1], but [c2] does not approximate [c1]
--     since [c1] does not terminate when [X = 0] but [c2] does.  If two
--     programs approximate each other in both directions, then they are
--     equivalent. *)
-- [c2 = X := 1]을 근사하지만 [c2]는 [c1]을 근사하지 않는다. [X = 0]이면 [c2]는 종료하지만 [c1]은
-- 종료하지 않기 때문이다. 두 프로그램이 서로를 양방향으로 근사하면 둘은 동치다.
--
-- (** Find two programs [c3] and [c4] such that neither approximates
--     the other. *)
-- 어느 쪽도 다른 쪽을 근사하지 않는 두 프로그램 [c3]와 [c4]를 찾아라.
--
-- Definition c3 : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- Definition c4 : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem c3_c4_different : ~ capprox c3 c4 /\ ~ capprox c4 c3.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** Find a program [cmin] that approximates every other program. *)
-- 다른 모든 프로그램을 근사하는 프로그램 [cmin]을 찾아라.
--
-- Definition cmin : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem cmin_minimal : forall c, capprox cmin c.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** Finally, find a non-trivial property which is preserved by
--     program approximation (when going from left to right). *)
-- 마지막으로 프로그램 근사의 왼쪽에서 오른쪽으로 갈 때 보존되는, 자명하지 않은 성질을 찾아라.
--
-- Definition zprop (c : com) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem zprop_preserving : forall c c',
--   zprop c -> capprox c c' -> zprop c'.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* 2026-08-24 09:57 *)

--  ## Additional Exercises
-- ## 추가 연습문제

--  ### Exercise (3 stars): swap_noninterfering_assignments (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): swap_noninterfering_assignments (선택) ⭐⭐⭐

--  (Hint: You may or may not - depending on how you approach it - need to
--  use `ext` explicitly for this one.)
-- (힌트: 접근 방법에 따라 `ext`를 명시적으로 써야 할 수도, 그렇지 않을 수도 있다.)

theorem swap_noninterfering_assignments (l₁ l₂ : Ident) (a₁ a₂ : Aexp)
  (hl : l₁ ≠ l₂)
  (h₁ : VarNotUsedInAexp l₁ a₂)
  (h₂ : VarNotUsedInAexp l₂ a₁) :
  imp { l₁ := a₁; l₂ := a₂ } ≃ imp { l₂ := a₂; l₁ := a₁ } := by
    sorry

--  ### Exercise (4 stars): for_while_equiv (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): for_while_equiv (선택) ⭐⭐⭐⭐

--  This exercise extends the optional `add_for_loop` exercise from the Imp
--  chapter, where you were asked to extend the language of commands with
--  C-style `for` loops. Prove that the command:
-- 이 문제는 Imp 장에서 명령 언어에 C 스타일 `for` 루프를 추가했던 선택 연습문제 `add_for_loop`의
-- 후속 문제다. 다음 명령이 아래 명령과 동치임을 증명하라.

--  for (c₁; b; c₂) {
--    c₃
--  }

--  is equivalent to:
-- 아래 명령과 동치임을 증명하라.

--  c₁;
--  while (b) {
--    c₃;
--    c₂
--  }

--  ### Exercise (4 stars): cApprox (Advanced, Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): cApprox (심화, 선택) ⭐⭐⭐⭐

--  In this exercise, we define an asymmetric variant of program
--  equivalence we call *program approximation*. We say that a program `c₁`
--  *approximates* a program `c₂` when, for each of the initial states for
--  which `c₁` terminates, `c₂` also terminates and produces the same final
--  state. Formally, program approximation is defined as follows:
-- 이 문제에서는 프로그램 동치의 비대칭 변형인 *프로그램 근사*를 정의한다. `c₁`이 종료하는 모든
-- 초기 상태에서 `c₂`도 종료하고 같은 최종 상태를 만들면 `c₁`이 `c₂`를 *근사한다*고 한다. 형식적인
-- 정의는 다음과 같다.

def Approx (c₁ c₂ : Com) : Prop := forall (st st' : State),
  (st =[ c₁ ]=> st') → (st =[ c₂ ]=> st')

--  For example, the program `c₁`
-- 예를 들어 다음 프로그램 `c₁`은

--  while (X ≠ 1) {
--    X := X - 1
--  }

--  approximates `c₂`: `X := 1`, but `c₂` does not approximate `c₁` since
--  `c₁` does not terminate when `X = 0` but `c₂` does. If two programs
--  approximate each other in both directions, then they are equivalent.
-- `c₂`, 즉 `X := 1`을 근사하지만, `c₂`는 `c₁`을 근사하지 않는다. `X = 0`이면 `c₂`는 종료하지만
-- `c₁`은 종료하지 않기 때문이다. 두 프로그램이 서로를 양방향으로 근사하면 둘은 동치다.
--
--  Find two programs `c₃` and `c₄` such that neither approximates the
--  other.
-- 어느 쪽도 다른 쪽을 근사하지 않는 두 프로그램 `c₃`와 `c₄`를 찾아라.

def c₃ : Com := sorry
def c₄ : Com := sorry

theorem c₃_c₄_different : ¬ (Approx c₃ c₄) ∧ ¬ (Approx c₄ c₃) := by
  sorry

--  Find a program `cMin` that approximates every other program.
-- 다른 모든 프로그램을 근사하는 프로그램 `cMin`을 찾아라.

def cMin : Com := sorry

theorem cMin_minimal (c : Com) : Approx cMin c := by
  sorry

--  Finally, find a non-trivial property which is preserved by program
--  approximation (when going from left to right).
-- 마지막으로 프로그램 근사의 왼쪽에서 오른쪽으로 갈 때 보존되는, 자명하지 않은 성질을 찾아라.

def zprop (c : Com) : Prop :=
  sorry

theorem zprop_preserving (c c' : Com) (hc : zprop c)
    (ha : Approx c c') : zprop c' := by
  sorry

-- Source revision: 480044d, committed 2026-11-22 23:11 UTC
-- 원본 리비전: 480044d, 커밋 시각 2026-11-22 23:11 UTC

