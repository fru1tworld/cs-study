import SoftwareFoundation.«01_LF».ch13_Imp

namespace LF.ImpCEvalFun

-- (** * ImpCEvalFun: An Evaluation Function for Imp *)
-- * ImpCEvalFun: Imp의 평가 함수
--
-- (** We saw in the [Imp] chapter how a naive approach to defining a
--     function representing evaluation for Imp runs into difficulties.
--     There, we adopted the solution of changing from a functional to a
--     relational definition of evaluation.  In this optional chapter, we
--     consider strategies for getting the functional approach to
--     work. *)
-- [Imp] 장에서는 Imp의 평가를 함수로 정의하려는 단순한 시도가 어디서 막히는지 살펴보았다. 그때는
-- 평가를 함수 대신 관계로 정의해 문제를 해결했다. 이 선택 장에서는 함수로 정의하는 접근법을 어떻게
-- 살릴 수 있는지 살펴본다.
--
-- (* ################################################################# *)
-- (** * A Broken Evaluator *)
-- * 동작하지 않는 평가기
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import PeanoNat.
-- Import Nat.
-- From Stdlib Require Import EqNat.
-- From LF Require Import Imp Maps.
-- Local Open Scope com_scope.
--
open LF.Imp

-- (** Here was our first try at an evaluation function for commands,
-- 처음 시도한 명령 평가 함수는 다음과 같다.


--     omitting [while]. *)
-- [while]은 생략했다.
--
-- Fixpoint ceval_step1 (st : state) (c : com) : state :=
--   match c with
--     | <{ skip }> =>
--         st
--     | <{ l := a1 }> =>
--         (l !-> aeval st a1 ; st)
--     | <{ c1 ; c2 }> =>
--         let st' := ceval_step1 st c1 in
--         ceval_step1 st' c2
--     | <{ if b then c1 else c2 end }> =>
--         if (beval st b)
--           then ceval_step1 st c1
--           else ceval_step1 st c2
--     | <{ while b1 do c1 end }> =>
--         st  (* bogus *)
-- 임시로 넣은 잘못된 값
--   end.
--
/- 이 평가기는 while을 만나는 즉시 입력 상태를 돌려주는 첫 시도다. -/
abbrev cevalStep1 := cevalFunNoWhile

-- (** As we remarked in chapter [Imp], in a traditional functional
--     programming language like ML or Haskell we could write the while
--     case as follows:
-- [Imp] 장에서 언급했듯이 ML이나 Haskell 같은 전통적인 함수형 언어에서는 while의 경우를 다음과
-- 같이 작성할 수 있다.
--

--     | while b1 do c1 end =>
--         if (beval st b1) then
--           ceval_step1 st <{ c1; while b1 do c1 end }>
--         else st
--
--     Rocq doesn't accept such a definition ([Error: Cannot guess
--     decreasing argument of fix]) because the function we want to
--     define is not guaranteed to terminate. Indeed, the changed
--     [ceval_step1] function applied to the [loop] program from [Imp.v]
--     would never terminate. Since Rocq is not just a functional
--     programming language, but also a consistent logic, any potentially
--     non-terminating function needs to be rejected. Here is an
--     invalid(!) Rocq program showing what would go wrong if Rocq allowed
--     non-terminating recursive functions:
-- Rocq는 이 함수가 종료한다는 보장이 없으므로 정의를 받아들이지 않는다([Error: Cannot guess decreasing argument of fix]).
-- 실제로 수정한 [ceval_step1]을 [Imp.v]의 [loop] 프로그램에 적용하면 영원히 종료하지 않는다.
-- Rocq는 함수형 프로그래밍 언어이면서 일관된 논리 체계이므로 종료하지 않을 수 있는 함수는 거부해야
-- 한다. 다음은 종료하지 않는 재귀 함수를 허용할 때 무엇이 잘못되는지 보여 주는 유효하지 않은(!)
-- Rocq 프로그램이다.
--
--      Fixpoint loop_false (n : nat) : False := loop_false n.
--
--     That is, propositions like [False] would become
--     provable (e.g., [loop_false 0] would be a proof of [False]), which
--     would be a disaster for Rocq's logical consistency.
-- 이렇게 하면 [False] 같은 명제도 증명할 수 있다. 예를 들어 [loop_false 0]이 [False]의 증명이 되어
-- Rocq 논리의 일관성이 무너진다.
--
--     Thus, because it doesn't terminate on all inputs, the full version
--     of [ceval_step1] cannot be written in Rocq -- at least not without
--     one additional trick... *)
-- 따라서 모든 입력에서 종료하지 않는 완전한 버전의 [ceval_step1]은 그대로 Rocq에 작성할 수 없다.
-- 한 가지 장치를 더 써야 한다.
--
-- (* ################################################################# *)
-- (** * A Step-Indexed Evaluator *)
-- * 단계 인덱스를 사용하는 평가기
--
-- (** The trick we need is to pass an _additional_ parameter to the
--     evaluation function that tells it how long to run.  Informally, we
--     start the evaluator with a certain amount of "gas" in its tank,
--     and we allow it to run until either it terminates in the usual way
--     _or_ it runs out of gas, at which point we simply stop evaluating
--     and say that the final result is the empty memory.  (We could also
--     say that the result is the current state at the point where the
--     evaluator runs out of gas -- it doesn't really matter because the
--     result is going to be wrong in either case!) *)
-- 필요한 장치는 평가 함수에 얼마나 오래 실행할지 알려 주는 매개변수를 _하나 더_ 주는 것이다.
-- 비유하자면 평가기에 일정량의 ‘연료’를 넣고, 정상적으로 종료하거나 연료가 바닥날 때까지 실행한다.
-- 연료가 다 떨어지면 평가를 멈추고 빈 메모리를 최종 결과로 반환한다. 그 대신 연료가 떨어진 시점의
-- 상태를 반환해도 된다. 어느 쪽도 올바른 결과가 아니므로 여기서는 큰 차이가 없다.
--
-- Fixpoint ceval_step2 (st : state) (c : com) (i : nat) : state :=
--   match i with
--   | O => empty_st
--   | S i' =>
--     match c with
--       | <{ skip }> =>
--           st
--       | <{ l := a1 }> =>
--           (l !-> aeval st a1 ; st)
--       | <{ c1 ; c2 }> =>
--           let st' := ceval_step2 st c1 i' in
--           ceval_step2 st' c2 i'
--       | <{ if b then c1 else c2 end }> =>
--           if (beval st b)
--             then ceval_step2 st c1 i'
--             else ceval_step2 st c2 i'
--       | <{ while b1 do c1 end }> =>
--           if (beval st b1)
--           then let st' := ceval_step2 st c1 i' in
--                ceval_step2 st' c i'
--           else st
--     end
--   end.
--
-- (** _Note_: It is tempting to think that the index [i] here is
--     counting the "number of steps of evaluation."  But if you look
--     closely you'll see that this is not the case: for example, in the
--     rule for sequencing, the same [i] is passed to both recursive
--     calls.  Understanding the exact way that [i] is treated will be
--     important in the proof of [ceval__ceval_step], which is given as
--     an exercise below.
-- _참고_: 인덱스 [i]가 ‘평가 단계 수’를 센다고 생각하기 쉽지만 자세히 보면 그렇지 않다. 예를 들어
-- 순차 실행 규칙에서는 두 재귀 호출에 같은 [i]를 넘긴다. 아래 연습문제의 [ceval__ceval_step]을
-- 증명할 때 [i]가 정확히 어떻게 쓰이는지 아는 것이 중요하다.
--

def cevalStep2 (st : State) (c : Com) : Nat → State
  | 0 => emptyState
  | fuel + 1 =>
    match c with
    | .skip => st
    | .assign x a => update st x (aeval st a)
    | .seq p q => cevalStep2 (cevalStep2 st p fuel) q fuel
    | .ite b p q => cevalStep2 st (if beval st b then p else q) fuel
    | .whileDo b p =>
      if beval st b then cevalStep2 (cevalStep2 st p fuel) (.whileDo b p) fuel else st

--     One thing that is not so nice about this evaluator is that we
--     can't tell, from its result, whether it stopped because the
--     program terminated normally or because it ran out of gas.  Our
--     next version returns an [option state] instead of just a [state],
--     so that we can distinguish between normal and abnormal
--     termination. *)
-- 이 평가기는 결과만 보고는 프로그램이 정상적으로 종료했는지 아니면 연료가 떨어졌는지 구분할 수
-- 없다는 단점이 있다. 다음 버전은 [state] 대신 [option state]를 반환해 정상 종료와 비정상 종료를
-- 구별한다.
--
-- Fixpoint ceval_step3 (st : state) (c : com) (i : nat)
--                     : option state :=
--   match i with
--   | O => None
--   | S i' =>
--     match c with
--       | <{ skip }> =>
--           Some st
--       | <{ l := a1 }> =>
--           Some (l !-> aeval st a1 ; st)
--       | <{ c1 ; c2 }> =>
--           match (ceval_step3 st c1 i') with
--           | Some st' => ceval_step3 st' c2 i'
--           | None => None
--           end
--       | <{ if b then c1 else c2 end }> =>
--           if (beval st b)
--             then ceval_step3 st c1 i'
--             else ceval_step3 st c2 i'
--       | <{ while b1 do c1 end }> =>
--           if (beval st b1)
--           then match (ceval_step3 st c1 i') with
--                | Some st' => ceval_step3 st' c i'
--                | None => None
--                end
--           else Some st
--     end
--   end.
--
-- (** We can improve the readability of this version by introducing a
--     bit of auxiliary notation to hide the plumbing involved in
--     repeatedly matching against optional states. *)
-- 선택적 상태에 대해 패턴 매칭을 반복하는 부분에 보조 표기를 도입하면 이 버전을 읽기 쉽게 만들 수
-- 있다.

def cevalStep3 (st : State) (c : Com) : Nat → Option State
  | 0 => none
  | fuel + 1 =>
    match c with
    | .skip => some st
    | .assign x a => some (update st x (aeval st a))
    | .seq p q =>
      match cevalStep3 st p fuel with
      | some mid => cevalStep3 mid q fuel
      | none => none
    | .ite b p q => cevalStep3 st (if beval st b then p else q) fuel
    | .whileDo b p =>
      if beval st b then
        match cevalStep3 st p fuel with
        | some mid => cevalStep3 mid (.whileDo b p) fuel
        | none => none
      else some st

--
-- Notation "'LETOPT' x <== e1 'IN' e2"
--    := (match e1 with
--          | Some x => e2
--          | None => None
--        end)
--    (right associativity, at level 60).
--
-- Fixpoint ceval_step (st : state) (c : com) (i : nat)
--                     : option state :=
--   match i with
--   | O => None
--   | S i' =>
--     match c with
--       | <{ skip }> =>
--           Some st
--       | <{ l := a1 }> =>
--           Some (l !-> aeval st a1 ; st)
--       | <{ c1 ; c2 }> =>
--           LETOPT st' <== ceval_step st c1 i' IN
--           ceval_step st' c2 i'
--       | <{ if b then c1 else c2 end }> =>
--           if (beval st b)
--             then ceval_step st c1 i'
--             else ceval_step st c2 i'
--       | <{ while b1 do c1 end }> =>
--           if (beval st b1)
--           then LETOPT st' <== ceval_step st c1 i' IN
--                ceval_step st' c i'
--           else Some st
--     end
--   end.
--

def cevalStep (st : State) (c : Com) : Nat → Option State
  | 0 => none
  | fuel + 1 =>
    match c with
    | .skip => some st
    | .assign x a => some (update st x (aeval st a))
    | .seq p q => (cevalStep st p fuel).bind (fun mid => cevalStep mid q fuel)
    | .ite b p q => if beval st b then cevalStep st p fuel else cevalStep st q fuel
    | .whileDo b p =>
      if beval st b then (cevalStep st p fuel).bind (fun mid => cevalStep mid (.whileDo b p) fuel)
      else some st

/- 원문의 `LETOPT`는 `Option.bind`에 해당한다. `do`에서 `←`로 받은 값이
   `none`이면 이후 계산도 `none`으로 끝난다. -/
example (st : State) (p q : Com) (fuel : Nat) :
    cevalStep st (.seq p q) (fuel+1) =
      (do let mid ← cevalStep st p fuel; cevalStep mid q fuel) := rfl

-- Definition test_ceval (st:state) (c:com) :=
--   match ceval_step st c 500 with
--   | None    => None
--   | Some st => Some (st X, st Y, st Z)
--   end.
--

def testCeval (st : State) (c : Com) : Option (Nat × Nat × Nat) :=
  (cevalStep st c 500).map fun out => (out X, out Y, out Z)

-- Example example_test_ceval :
--      test_ceval empty_st
--
--      <{ X := 2;
--         if (X <= 1)
--         then Y := 3
--         else Z := 4
--         end }>
--
--      = Some (2, 0, 4).
-- Proof. reflexivity. Qed.
--

example : testCeval emptyState (.seq (.assign X (.num 2))
    (.ite (.le (.id X) (.num 1)) (.assign Y (.num 3)) (.assign Z (.num 4)))) = some (2,0,4) := rfl

-- (** **** Exercise: 1 star, standard, optional (pup_to_n)
-- **** 연습문제: 별 1개, 표준, 선택 (pup_to_n)
--
--     Write an Imp program that sums the numbers from [1] to
--    [X] (inclusive -- i.e., [1 + 2 + ... + X]) in the variable [Y].  Make
--    sure your solution satisfies the test that follows. *)
-- [1]부터 [X]까지 양 끝을 포함한 수의 합 [1 + 2 + ... + X]를 변수 [Y]에 저장하는 Imp 프로그램을
-- 작성하라. 바로 뒤의 테스트를 만족하는지 확인하라.
--
-- Definition pup_to_n : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example pup_to_n_1 :
--   test_ceval (X !-> 5) pup_to_n
--   = Some (0, 15, 0).
-- (* FILL IN HERE *) Admitted.

abbrev pupToN := LF.Imp.pupToN

theorem pupToN_1 : testCeval (update emptyState X 5) pupToN = some (0,15,0) := by sorry

-- (*
-- Proof. reflexivity. Qed.
-- *)
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (peven)
-- **** 연습문제: 별 2개, 표준, 선택 (peven)
--
--     Write an [Imp] program that sets [Z] to [0] if [X] is even and
--     sets [Z] to [1] otherwise.  Use [test_ceval] to test your
--     program. *)
-- [X]가 짝수면 [Z]에 [0]을, 아니면 [1]을 저장하는 [Imp] 프로그램을 작성하라. [test_ceval]로
-- 프로그램을 시험하라.
--
-- (* FILL IN HERE

def peven : Com := by sorry

--
--     [] *)
--
-- (* ################################################################# *)
-- (** * Relational vs. Step-Indexed Evaluation *)
-- * 관계로 정의한 평가와 단계 인덱스로 정의한 평가
--
-- (** As for arithmetic and boolean expressions, we'd hope that
--     the two alternative definitions of evaluation would actually
--     amount to the same thing in the end.  This section shows that this
--     is the case. *)
-- 산술식과 불리언 식 때처럼 평가에 대한 두 정의가 결국 같은 것을 나타내기를 기대할 수 있다. 이
-- 절에서는 실제로 그렇다는 것을 보인다.
--
-- Theorem ceval_step__ceval: forall c st st',
--       (exists i, ceval_step st c i = Some st') ->
--       st =[ c ]=> st'.
-- Proof.
--   intros c st st' H.
--   inversion H as [i E].
--   clear H.
--   generalize dependent st'.
--   generalize dependent st.
--   generalize dependent c.
--   induction i as [| i' ].
--
--   - (* i = 0 -- contradictory *)
--     intros c st st' H. discriminate H.
--
--   - (* i = S i' *)
--     intros c st st' H.
--     destruct c;
--            simpl in H; inversion H; subst; clear H.
--       + (* skip *) apply E_Skip.
--       + (* := *) apply E_Asgn. reflexivity.
--
--       + (* ; *)
--         destruct (ceval_step st c1 i') eqn:Heqr1.
--         * (* Evaluation of r1 terminates normally *)
-- r1의 평가가 정상적으로 종료한다.
--           apply E_Seq with s.
--             apply IHi'. rewrite Heqr1. reflexivity.
--             apply IHi'. assumption.
--         * (* Otherwise -- contradiction *)
-- 그렇지 않으면 모순이다.
--           discriminate H1.
--
--       + (* if *)
--         destruct (beval st b) eqn:Heqr.
--         * (* r = true *)
--           apply E_IfTrue. rewrite Heqr. reflexivity.
--           apply IHi'. assumption.
--         * (* r = false *)
--           apply E_IfFalse. rewrite Heqr. reflexivity.
--           apply IHi'. assumption.
--
--       + (* while *) destruct (beval st b) eqn :Heqr.
--         * (* r = true *)
--          destruct (ceval_step st c i') eqn:Heqr1.
--          { (* r1 = Some s *)
--            apply E_WhileTrue with s. rewrite Heqr.
--            reflexivity.
--            apply IHi'. rewrite Heqr1. reflexivity.
--            apply IHi'. assumption. }
--          { (* r1 = None *) discriminate H1. }

theorem cevalStep_sound {c : Com} {st out : State} {fuel : Nat}
    (h : cevalStep st c fuel = some out) : CEval c st out := by
  induction fuel generalizing c st out with
  | zero => simp [cevalStep] at h
  | succ fuel ih =>
    cases c with
    | skip =>
      simp [cevalStep] at h
      cases h
      exact .skip
    | assign x a =>
      simp [cevalStep] at h
      cases h
      exact .assign
    | seq p q =>
      cases he : cevalStep st p fuel with
      | none => simp [cevalStep, he] at h
      | some mid => exact .seq (ih he) (ih (by simpa [cevalStep, he] using h))
    | ite b p q =>
      cases hb : beval st b with
      | false => exact .ifFalse hb (ih (by simpa [cevalStep, hb] using h))
      | true => exact .ifTrue hb (ih (by simpa [cevalStep, hb] using h))
    | whileDo b p =>
      cases hb : beval st b with
      | false =>
        simp [cevalStep, hb] at h
        cases h
        exact .whileFalse hb
      | true =>
        cases he : cevalStep st p fuel with
        | none => simp [cevalStep, hb, he] at h
        | some mid => exact .whileTrue hb (ih he) (ih (by simpa [cevalStep, hb, he] using h))

--         * (* r = false *)
--           injection H1 as H2. rewrite <- H2.
--           apply E_WhileFalse. apply Heqr. Qed.
--
-- (** **** Exercise: 4 stars, advanced (ceval_step__ceval_inf)
-- **** 연습문제: 별 4개, 심화 (ceval_step__ceval_inf)
--
--     Write an informal proof of [ceval_step__ceval], following the
--     usual template.  (The template for case analysis on an inductively
--     defined value should look the same as for induction, except that
--     there is no induction hypothesis.)  Make your proof communicate
--     the main ideas to a human reader; do not simply transcribe the
--     steps of the formal proof. *)
-- 일반적인 증명 형식을 따라 [ceval_step__ceval]의 비형식적 증명을 작성하라. 귀납적으로 정의한 값에
-- 대한 경우 분석은 귀납 가설이 없다는 점만 빼면 귀납 증명과 같은 형식을 사용한다. 형식적 증명의
-- 단계를 그대로 옮겨 적지 말고, 읽는 사람에게 핵심 아이디어가 전달되도록 작성하라.
--
-- (* FILL IN HERE *)
--
/- 비형식적 증명 연습의 채점란. -/
def manualGradeForCevalStepInf : Option (Nat × String) := none

-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_ceval_step__ceval_inf : option (nat*string) := None.
-- (** [] *)
--
-- Theorem ceval_step_more: forall i1 i2 st st' c,
--   i1 <= i2 ->
--   ceval_step st c i1 = Some st' ->
--   ceval_step st c i2 = Some st'.
-- Proof.
-- induction i1 as [|i1']; intros i2 st st' c Hle Hceval.
--   - (* i1 = 0 *)
--     simpl in Hceval. discriminate Hceval.
--   - (* i1 = S i1' *)
--     destruct i2 as [|i2']. inversion Hle.
--     assert (Hle': i1' <= i2') by lia.
--     destruct c.
--     + (* skip *)
--       simpl in Hceval. inversion Hceval.
--       reflexivity.
--     + (* := *)
--       simpl in Hceval. inversion Hceval.
--       reflexivity.
--     + (* ; *)
--       simpl in Hceval. simpl.
--       destruct (ceval_step st c1 i1') eqn:Heqst1'o.
--       * (* st1'o = Some *)
--         apply (IHi1' i2') in Heqst1'o; try assumption.
--         rewrite Heqst1'o.
--         apply (IHi1' i2') in Hceval; try assumption.
--       * (* st1'o = None *)
--         discriminate Hceval.
--
--     + (* if *)
--       simpl in Hceval. simpl.
--       destruct (beval st b); apply (IHi1' i2') in Hceval;
--         assumption.
--
--     + (* while *)
--       simpl in Hceval. simpl.
--       destruct (beval st b); try assumption.
--       destruct (ceval_step st c i1') eqn: Heqst1'o.
--       * (* st1'o = Some *)
--         apply (IHi1' i2') in Heqst1'o; try assumption.
--         rewrite -> Heqst1'o.
--         apply (IHi1' i2') in Hceval; try assumption.
--       * (* i1'o = None *)
--         discriminate Hceval.  Qed.
--
-- (** **** Exercise: 3 stars, standard, especially useful (ceval__ceval_step)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (ceval__ceval_step)

theorem cevalStep_more {i j : Nat} (hle : i ≤ j) {st out : State} {c : Com}
    (h : cevalStep st c i = some out) : cevalStep st c j = some out := by
  induction i generalizing j st c out with
  | zero => simp [cevalStep] at h
  | succ i ih =>
    cases j with
    | zero => omega
    | succ j =>
      have hle' : i ≤ j := by omega
      cases c with
      | skip => exact h
      | assign => exact h
      | seq p q =>
        cases he : cevalStep st p i with
        | none => simp [cevalStep, he] at h
        | some mid =>
          have hq : cevalStep mid q i = some out := by simpa [cevalStep, he] using h
          have hp : cevalStep st p j = some mid := ih hle' he
          simpa [cevalStep, hp] using ih hle' hq
      | ite b p q =>
        cases hb : beval st b with
        | false =>
          simp [cevalStep, hb] at h ⊢
          exact ih hle' h
        | true =>
          simp [cevalStep, hb] at h ⊢
          exact ih hle' h
      | whileDo b p =>
        cases hb : beval st b with
        | false => simpa [cevalStep, hb] using h
        | true =>
          cases he : cevalStep st p i with
          | none => simp [cevalStep, hb, he] at h
          | some mid =>
            have hw : cevalStep mid (.whileDo b p) i = some out := by simpa [cevalStep, hb, he] using h
            have hp : cevalStep st p j = some mid := ih hle' he
            simpa [cevalStep, hb, hp] using ih hle' hw

--
--     Finish the following proof.  You'll need [ceval_step_more] in a
--     few places, as well as some basic facts about [<=] and [plus]. *)
-- 다음 증명을 완성하라. 몇 군데에서 [ceval_step_more]가 필요하며 [<=]와 [plus]의 기본 성질도
-- 사용한다.
--
-- Theorem ceval__ceval_step: forall c st st',
--       st =[ c ]=> st' ->
--       exists i, ceval_step st c i = Some st'.
-- Proof.
--   intros c st st' Hce.
--   induction Hce.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem cevalStep_complete {c : Com} {st out : State} (h : CEval c st out) :
    ∃ fuel, cevalStep st c fuel = some out := by sorry

--
-- Theorem ceval_and_ceval_step_coincide: forall c st st',
--       st =[ c ]=> st'
--   <-> exists i, ceval_step st c i = Some st'.
-- Proof.
--   intros c st st'.
--   split. apply ceval__ceval_step. apply ceval_step__ceval.
-- Qed.
--
-- (* ################################################################# *)
-- (** * Determinism of Evaluation Again *)
-- * 평가의 결정성 다시 보기
--
-- (** Using the fact that the relational and step-indexed definition of
--     evaluation are the same, we can give a slicker proof that the
-- 관계로 정의한 평가가 단계 인덱스로 정의한 평가와 같다는 사실을 이용하면

theorem ceval_and_cevalStep_coincide {c : Com} {st out : State} :
    CEval c st out ↔ ∃ fuel, cevalStep st c fuel = some out :=
  ⟨cevalStep_complete, fun ⟨_, h⟩ => cevalStep_sound h⟩

--     evaluation _relation_ is deterministic. *)
-- 평가 _관계_의 결정성을 더 간결하게 증명할 수 있다.
--
-- Theorem ceval_deterministic' : forall c st st1 st2,
--      st =[ c ]=> st1 ->
--      st =[ c ]=> st2 ->
--      st1 = st2.
-- Proof.
--   intros c st st1 st2 He1 He2.
--   apply ceval__ceval_step in He1.
--   apply ceval__ceval_step in He2.
--   inversion He1 as [i1 E1].
--   inversion He2 as [i2 E2].
--   apply ceval_step_more with (i2 := i1 + i2) in E1.
--   apply ceval_step_more with (i2 := i1 + i2) in E2.
--   rewrite E1 in E2. inversion E2. reflexivity.
--   lia. lia.  Qed.
--
-- (* 2026-08-24 09:55 *)

/- 두 실행의 연료를 같은 값으로 늘리면 하나의 함수 호출이 된다. -/
theorem deterministic {c : Com} {st a b : State} (h : CEval c st a) (k : CEval c st b) : a = b := by
  obtain ⟨i, hi⟩ := cevalStep_complete h
  obtain ⟨j, hj⟩ := cevalStep_complete k
  have ha : cevalStep st c (i+j) = some a := cevalStep_more (by omega) hi
  have hb : cevalStep st c (i+j) = some b := cevalStep_more (by omega) hj
  exact Option.some.inj (ha.symm.trans hb)


end LF.ImpCEvalFun
