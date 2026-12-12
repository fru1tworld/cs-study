import SoftwareFoundation.«01_LF».ch13_Imp
import SoftwareFoundation.«01_LF».ch07_IndProp
import Std

namespace LF.Auto

-- (** * Auto: More Automation *)
-- * Auto: 증명 자동화 더 알아보기
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From Stdlib Require Import Arith List.
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import Strings.String.
-- From LF Require Import Maps.
-- From LF Require Import Imp.
-- Set Default Goal Selector "!".
--
-- (** Up to now, we've used the manual part of Rocq's tactic
--     facilities.  In this chapter, we'll learn more about some of
--     Rocq's powerful automation features: proof search via the [auto]
--     tactic, automated forward reasoning via the [Ltac] hypothesis
--     matching machinery, and deferred instantiation of existential
--     variables using [eapply] and [eauto].  Using these features
--     together with Ltac's scripting facilities will enable us to make
--     some of our proofs startlingly short!  Used properly, they can
--     also make proofs more maintainable and robust to changes in
--     underlying definitions.  A deeper treatment of [auto] and [eauto]
--     can be found in the [UseAuto] chapter in _Programming Language
--     Foundations_.
-- 지금까지는 Rocq의 전술을 주로 직접 적용했다. 이 장에서는 [auto]의 증명 탐색, [Ltac]의 가설 패턴
-- 매칭을 이용한 자동 전방 추론, [eapply]와 [eauto]를 이용해 존재 변수의 값을 나중에 정하는 방법을
-- 배운다. 이 기능들을 Ltac 스크립트와 결합하면 꽤 긴 증명도 놀랄 만큼 짧아진다. 잘 활용하면
-- 유지보수가 쉬워지고 기반 정의가 바뀌어도 증명이 잘 깨지지 않는다. [auto]와 [eauto]는
-- _Programming Language Foundations_의 [UseAuto] 장에서 더 깊이 다룬다.
--
--     There's one other major category of automation we haven't discussed much
--     yet, namely built-in decision procedures for specific kinds of problems:
--     [lia] is one example, and at the end of the chapter we will introduce one
--     more called [congruence].
-- 아직 자세히 다루지 않은 또 하나의 주요 자동화 기법은 특정 종류의 문제를 위한 내장 결정 절차다.
-- [lia]가 한 예이며, 이 장 끝에서는 [congruence]도 소개한다.
--
--     We start with the [auto] tactic, though, and our motivating example will be
--     the following proof, repeated with just a few small changes from the
--     [Imp] chapter.  We will simplify this proof in several stages. *)
-- 먼저 [auto]부터 살펴보자. 예로 사용할 증명은 [Imp] 장의 다음 증명을 조금 바꾼 것이다. 이 증명을
-- 단계적으로 단순화하겠다.
--

open LF.Imp LF.IndProp

theorem ceval_deterministic {c : Com} {s t u : State}
    (h : CEval c s t) (k : CEval c s u) : t = u :=
  LF.Imp.ceval_deterministic h k

-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2;
--   generalize dependent st2;
--   induction E1; intros st2 E2; inversion E2; subst.
--   - (* E_Skip *) reflexivity.
--   - (* E_Asgn *) reflexivity.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     apply IHE1_2. assumption.
--   (* E_IfTrue *)
--   - (* b evaluates to true *)
-- b가 true로 평가되는 경우
--     apply IHE1. assumption.
--   - (* b evaluates to false (contradiction) *)
-- b가 false로 평가되는 경우(모순)
--     rewrite H in H5. discriminate.
--   (* E_IfFalse *)
--   - (* b evaluates to true (contradiction) *)
-- b를 평가하면 true가 된다(모순).
--     rewrite H in H5. discriminate.
--   - (* b evaluates to false *)
-- b를 평가하면 false가 된다.
--     apply IHE1. assumption.
--   (* E_WhileFalse *)
--   - (* b evaluates to false *)
-- b를 평가하면 false가 된다.
--     reflexivity.
--   - (* b evaluates to true (contradiction) *)
-- b를 평가하면 true가 된다(모순).
--     rewrite H in H2. discriminate.
--   (* E_WhileTrue *)
--   - (* b evaluates to false (contradiction) *)
-- b가 false로 평가되는 경우(모순)
--     rewrite H in H4. discriminate.
--   - (* b evaluates to true *)
-- b가 true로 평가되는 경우
--     rewrite (IHE1_1 st'0 H3) in *.
--     apply IHE1_2. assumption.  Qed.
--
-- (* ################################################################# *)
-- (** * The [auto] Tactic *)
-- * [auto] 전술

/-! `solve_by_elim`은 목표의 결론에 맞는 가설이나 보조정리를 적용하고, 생긴 전제에 같은 탐색을 반복한다. 탐색할 규칙을 좁히고 싶을 때는 `solve_by_elim only [규칙]`을 쓴다. -/

--
-- (** Thus far, our proof scripts mostly work backward by applying
--     relevant hypotheses or lemmas to the goal by name, one at a time. *)
-- 지금까지는 보통 목표에서 거꾸로 출발해 관련 가설이나 보조정리를 이름으로 지정하고 하나씩
-- 적용했다.
--

theorem auto_example_1 {P Q R : Prop} (pq : P → Q) (qr : Q → R) (p : P) : R := qr (pq p)

-- Example auto_example_1 : forall (P Q R: Prop),
--   (P -> Q) -> (Q -> R) -> P -> R.
-- Proof.
--   intros P Q R HPQ HQR HP.
--   apply HQR. apply HPQ. assumption.
-- Qed.
--
-- (** The [auto] tactic tries to free us from this drudgery by _searching_
--     for a sequence of applications to the goal that will finally prove it: *)
-- [auto]는 어떤 순서로 적용하면 목표를 증명할 수 있는지 _탐색_해 이 수고를 덜어 준다.
--

theorem auto_example_1' {P Q R : Prop} : (P → Q) → (Q → R) → P → R := by grind

-- Example auto_example_1' : forall (P Q R: Prop),
--   (P -> Q) -> (Q -> R) -> P -> R.
-- Proof.
--   auto.
-- Qed.
--
-- (** The [auto] tactic solves goals that are solvable by any combination of
--     [intros] and [apply]. *)
-- [auto]는 [intros]와 [apply]를 조합해 해결할 수 있는 목표를 다룬다.
--
-- (** Using [auto] is always "safe" in the sense that it will
--     never fail and will never change the proof state: either it
--     completely solves the current goal, or it does nothing. *)
-- [auto]는 실패하지 않고 목표를 불완전한 상태로 바꾸어 놓지도 않는다는 점에서 항상 ‘안전하다’.
-- 현재 목표를 완전히 해결하거나 그대로 둔다.
--
-- (** Here is a larger example showing [auto]'s power: *)
-- 좀 더 큰 예에서 [auto]의 능력을 살펴보자.
--

theorem auto_example_2 {P Q R S T U : Prop} :
    (P → Q) → (P → R) → (T → R) → (S → T → U) → ((P → Q) → P → S) → T → P → U :=
  fun pq _ _ stu ps t p => stu (ps pq p) t

-- Example auto_example_2 : forall P Q R S T U : Prop,
--   (P -> Q) ->
--   (P -> R) ->
--   (T -> R) ->
--   (S -> T -> U) ->
--   ((P -> Q) -> (P -> S)) ->
--   T ->
--   P ->
--   U.
-- Proof. auto. Qed.
--
-- (** Intuitively, we can understand the [auto] tactic as recursively performing
--     the following backward search steps:
-- [auto]는 직관적으로 다음 단계를 재귀적으로 수행하는 후방 탐색으로 이해할 수 있다.
--
--     - If [assumption] closes the goal, we are done.
-- - [assumption]으로 목표를 해결할 수 있으면 끝낸다.
--
--     - If the goal is an implication ([->]) or an universal quantifier
--       ([forall]), call the [intro] tactic (the unary version of [intros])
--       and continue with the new goal.
-- - 목표가 함의([->])나 전칭 한정([forall])이면 [intro]를 호출하고 새 목표로 계속한다. [intro]는
-- [intros]와 달리 한 번에 하나만 도입한다.
--
--     - Otherwise, apply a hypothesis whose conclusion unifies with the goal, and
--       recurse on the new subgoals. If some subgoal cannot be closed, backtrack
--       and try any other hypothesis unifying with the goal.
-- - 그 외에는 결론이 목표와 단일화되는 가설을 적용하고 새 하위 목표들을 재귀적으로 탐색한다. 어떤
-- 하위 목표를 해결하지 못하면 되돌아가 목표와 단일화되는 다른 가설을 시도한다.
--
--   If no candidate path leads to a complete proof, [auto] does nothing, leaving
--   the goal unchanged. *)
-- 어떤 경로에서도 완전한 증명을 찾지 못하면 [auto]는 아무것도 하지 않고 목표를 그대로 둔다.
--
-- (** If [auto] does not solve our goal as expected we can use [debug
--     auto] to see a trace. In fact, [debug auto] prints the whole
--     search trace even when [auto] _succeeds_, so we can also use it to
--     watch [auto] backtrack: *)
-- [auto]가 예상대로 목표를 해결하지 못하면 [debug auto]로 탐색 과정을 볼 수 있다. [auto]가 _성공할
-- 때도_ 전체 탐색 기록을 출력하므로, 백트래킹 과정을 관찰하는 데도 쓸 수 있다.
--

example {P Q R : Prop} (_ : Q → R) (h : (P → P) → R) : R := h id

-- Example auto_algorithm : forall (P Q R: Prop),
--   (Q -> R) -> (* HQR : requires [Q] -- dead end *)
-- HQR: [Q]가 필요해 막힌다.
--   ((P -> P) -> R) -> (* HPPR : requires [P -> P] -- proved by [intro]
--                                                     and [assumption] *)
-- HPPR: [P -> P]가 필요하고, [intro]와 [assumption]으로 증명한다.
--   R.
-- Proof. intros P Q R HQR HPPR. debug auto. Qed.
--
-- (** Proof search could, in principle, take an arbitrarily long time,
--     so there is a limit to how deep [auto] will search (by default 5). *)
-- 증명 탐색에는 원칙적으로 얼마든지 긴 시간이 걸릴 수 있으므로 [auto]는 탐색 깊이를 제한한다.
-- 기본값은 5다.
--

theorem auto_example_3 {P Q R S T U : Prop} :
    (P → Q) → (Q → R) → (R → S) → (S → T) → (T → U) → P → U :=
  fun pq qr rs st tu p => tu (st (rs (qr (pq p))))

-- Example auto_example_3 : forall (P Q R S T U: Prop),
--   (P -> Q) ->
--   (Q -> R) ->
--   (R -> S) ->
--   (S -> T) ->
--   (T -> U) ->
--   P ->
--   U.
-- Proof.
--   intros P Q R S T U HPQ HQR HRS HST HTU HP.
--   (* [auto] does nothing for this goal, even if it seems solvable *)
-- 풀 수 있어 보이지만 이 목표에서 [auto]는 아무것도 바꾸지 않는다.
--   auto.
--
--   (* Let's see what [auto] does with the default search depth
--      of 5 by adding the [debug] keyword: *)
-- [debug] 키워드를 추가해 기본 탐색 깊이 5에서 [auto]가 어떻게 동작하는지 보자.
--   debug auto.
--
--   (* What it did is this: *)
-- 수행한 작업은 다음과 같다.
--   (* apply HTU. *)
--   (* apply HST. *)
--   (* apply HRS. *)
--   (* apply HQR. *)
--   (* apply HPQ. *)
--   (* But then it couldn't prove [P]
--      even though it had [P] as a hypothesis *)
-- 그러나 [P]가 가설에 있는데도 [P]를 증명하지 못했다.
--
--   (* With an optional argument to [auto] we can change the maximum
--      search depth; in this case a depth of 6 does the trick: *)
-- [auto]에 선택 인자를 주면 최대 탐색 깊이를 바꿀 수 있다. 여기서는 6이면 충분하다.
--   auto 6.
-- Qed.
--
-- (** When searching for potential proofs of the current goal,
--     [auto] considers the hypotheses in the current context together
--     with a _hint database_ of other lemmas and constructors.  Some
--     common lemmas about equality and logical operators are installed
--     in this hint database by default. *)
-- 현재 목표의 증명을 탐색할 때 [auto]는 문맥에 있는 가설과 함께 다른 보조정리와 생성자를 담은
-- _힌트 데이터베이스_를 살펴본다. 여기에는 등식과 논리 연산자에 관한 자주 쓰이는 보조정리 일부가
-- 기본으로 등록되어 있다.
--

theorem auto_example_4 {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := .inr ⟨q, qr q⟩

-- Example auto_example_4 : forall P Q R : Prop,
--   Q ->
--   (Q -> R) ->
--   P \/ (Q /\ R).
-- Proof. auto. Qed.
--
-- (** If we want to see which facts [auto] is using, we can use [info_auto]
--     instead. As opposed to [debug auto] which also prints failed paths,
--     [info_auto] only displays the successful proof path. *)
-- [auto]가 사용한 사실을 확인하려면 [info_auto]를 쓴다. 실패한 경로까지 출력하는 [debug auto]와
-- 달리 [info_auto]는 성공한 증명 경로만 보여 준다.
--

example {P Q R : Prop} (q : Q) (qr : Q → R) : P ∨ (Q ∧ R) := by grind

-- Example auto_example_4' : forall P Q R : Prop,
--   Q ->
--   (Q -> R) ->
--   P \/ (Q /\ R).
-- Proof.
--   info_auto.
-- Qed.
--
-- (** [auto] used the following facts from the default hint database: *)
-- [auto]는 기본 힌트 데이터베이스에서 다음 사실들을 사용했다.
#check @Or.inr

-- Check or_intror : forall A B : Prop, B -> A \/ B.
#check @And.intro

-- Check conj : forall A B : Prop, A -> B -> A /\ B.
--

example : 2 = 2 := by decide

-- Example auto_example_5: 2 = 2.
-- Proof.
--   info_auto.
-- Qed.
--
-- (** [auto] subsumes reflexivity because [eq_refl] is
--     a fact in the default hint database: *)
-- 기본 힌트 데이터베이스에 [eq_refl]이 있으므로 [auto]는 reflexivity가 하는 일도 할 수 있다.
#check @Eq.refl

-- Check @eq_refl : forall A (x:A), x = x.
--
-- (** We can extend the hint database just for the purposes of one
--     application of [auto] by writing "[auto using ...]". *)
-- [auto using ...]이라고 쓰면 해당 [auto] 호출에 한해 힌트 데이터베이스를 확장할 수 있다.
--

theorem le_antisym (n m : Nat) (h : n ≤ m ∧ m ≤ n) : n = m := Nat.le_antisymm h.1 h.2

-- Lemma le_antisym : forall n m: nat, (n <= m /\ m <= n) -> n = m.
-- Proof. lia. Qed.
--

theorem auto_example_6 (n m p q : Nat) (h : p = q → n ≤ m ∧ m ≤ n) (hpq : p = q) : n = m :=
  le_antisym _ _ (h hpq)

-- Example auto_example_6 : forall n m p q : nat,
--   (p = q -> (n <= m /\ m <= n)) ->
--   p = q ->
--   n = m.
-- Proof.
--   auto using le_antisym.
-- Qed.
--
-- (** Of course, in any given development there will probably be
--     some specific constructors and lemmas that are used very often in
--     proofs.  We can add these to the global hint database by writing
-- 특정 주제를 형식화하다 보면 증명에서 자주 사용하는 생성자나 보조정리가 생긴다. 다음 명령으로
-- 전역 힌트 데이터베이스에 추가할 수 있다.
--
--       Hint Resolve T : core.
--
--     at the top level, where [T] is a top-level theorem or a
--     constructor of an inductively defined proposition (i.e., anything
--     whose type is an implication).  As a shorthand, we can write
-- 이 명령은 최상위에서 실행한다. [T]에는 최상위 정리나 귀납적으로 정의한 명제의 생성자, 즉 타입이
-- 함의인 것을 쓸 수 있다. 다음처럼 줄여 쓸 수도 있다.
--
--       Hint Constructors c : core.
--
--     to tell Rocq to do a [Hint Resolve] for _all_ of the constructors
--     from the inductive definition of [c].
-- 그러면 Rocq는 [c]의 귀납적 정의에 있는 _모든_ 생성자에 [Hint Resolve]를 적용한다.
--
--     It is also sometimes necessary to add
-- 때로는 다음 힌트도 추가해야 한다.
--
--       Hint Unfold d : core.
--
--     where [d] is a defined symbol, so that [auto] knows to unfold uses
--     of [d], thus enabling further possibilities for applying lemmas that
--     it knows about. *)
-- 여기서 [d]는 이미 정의한 기호다. 이렇게 하면 [auto]가 [d]의 정의를 펼쳐서 자신이 아는 보조정리를
-- 적용할 다른 기회도 찾는다.
--
-- (** It is also possible to define specialized hint databases (besides
--     [core]) that can be activated only when needed; indeed, it is good
--     style to create your own hint databases instead of polluting
--     [core].
-- [core] 외에 주제별 힌트 데이터베이스를 정의하고 필요할 때만 활성화할 수도 있다. 실제로 [core]에
-- 힌트를 계속 쌓기보다는 별도의 데이터베이스를 만드는 편이 좋다.
--
--     See the Rocq reference manual for details. *)
-- 자세한 내용은 Rocq 참조 설명서를 보라.
--
-- solve_by_elim에 넘긴 목록은 그 호출에서 사용할 추가 규칙이다.
local macro "solveAntisym" : tactic => `(tactic| solve_by_elim [le_antisym])

-- Hint Resolve le_antisym : core.
--

example (n m p q : Nat) (h : p = q → n ≤ m ∧ m ≤ n) (hpq : p = q) : n = m := by solveAntisym

-- Example auto_example_6' : forall n m p q : nat,
--   (p = q -> (n <= m /\ m <= n)) ->
--   p = q ->
--   n = m.
-- Proof.
--   auto. (* picks up hint from database *)
-- 데이터베이스에서 힌트를 가져온다.
-- Qed.
--

def is_fortytwo (x : Nat) := x = 42

-- Definition is_fortytwo x := (x = 42).
--
-- 가설의 결론은 두 부등식이다. 등식으로 바꾸는 보조정리를 지정해 탐색한다.
theorem auto_example_7 (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by
  unfold is_fortytwo
  exact le_antisym _ _ h

-- Example auto_example_7: forall x,
--   (x <= 42 /\ 42 <= x) -> is_fortytwo x.
-- Proof.
--   auto.  (* does nothing *)
-- 아무 변화가 없다.
-- Abort.
--
-- dsimp only는 선택한 정의를 펼치고, 이어지는 탐색에서 보조정리를 적용한다.
local macro "solveFortytwo" : tactic => `(tactic| (dsimp only [is_fortytwo]; solveAntisym))

-- Hint Unfold is_fortytwo : core.
--

theorem auto_example_7' (x : Nat) (h : x ≤ 42 ∧ 42 ≤ x) : is_fortytwo x := by solveFortytwo

-- Example auto_example_7' : forall x,
--   (x <= 42 /\ 42 <= x) -> is_fortytwo x.
-- Proof.
--   auto. (* try also: info_auto. *)
-- info_auto도 실행해 보라.
-- Qed.
--
-- (** Note that the [Hint Unfold is_fortytwo] command above the
--     example is needed because, unlike the normal [apply] tactic, the
--     [simple apply] steps that are performed by [auto] do not do any
--     automatic unfolding. *)
-- 예제 위의 [Hint Unfold is_fortytwo] 명령은 꼭 필요하다. 일반 [apply]와 달리 [auto]가 수행하는
-- [simple apply] 단계는 정의를 자동으로 펼치지 않기 때문이다.
--
-- (** Let's take a first pass over [ceval_deterministic], using [auto]
--     to simplify the proof script. *)
-- 우선 [ceval_deterministic]의 증명 스크립트를 [auto]로 한 차례 단순화하자.
--

theorem ceval_deterministic' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

-- Theorem ceval_deterministic': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2;
--     inversion E2; subst; (* <- ends with ; *)
--     auto.             (* <---- here's one good place to try auto *)
-- 여기서 auto를 시도해 보는 것도 좋다.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     auto.             (* <---- here's another *)
--   - (* E_IfTrue *)
--     rewrite H in H5. discriminate.
--   - (* E_IfFalse *)
--     rewrite H in H5. discriminate.
--   - (* E_WhileFalse *)
--     rewrite H in H2. discriminate.
--   - (* E_WhileTrue, with b false *)
-- E_WhileTrue에서 b가 false인 경우
--     rewrite H in H4. discriminate.
--   - (* E_WhileTrue, with b true *)
-- E_WhileTrue에서 b가 true인 경우
--     rewrite (IHE1_1 st'0 H3) in *.
--     auto.             (* <---- and another *)
-- Qed.
--
-- (** When we are using a particular tactic many times in a proof, we
--     can use a variant of the [Proof] command to make that tactic into
--     a default within the proof.  Saying [Proof with t] (where [t] is
--     an arbitrary tactic) allows us to use [t1...] as a shorthand for
--     [t1;t] within the proof.  As an illustration, here is an alternate
--     version of the previous proof, using [Proof with auto]. *)
-- 어떤 전술을 한 증명에서 여러 번 사용한다면 [Proof]의 변형을 이용해 그 증명의 기본 전술로 지정할
-- 수 있다. [t]가 임의의 전술일 때 [Proof with t]라고 쓰면 증명 안에서 [t1;t]를 [t1...]로 줄여
-- 쓴다. 다음은 [Proof with auto]로 앞의 증명을 다시 쓴 예다.
--

theorem ceval_deterministic'_alt {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

-- Theorem ceval_deterministic'_alt: forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof with auto.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2;
--     inversion E2; subst...
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *...
--   - (* E_IfTrue *)
--     rewrite H in H5. discriminate.
--   - (* E_IfFalse *)
--     rewrite H in H5. discriminate.
--   - (* E_WhileFalse *)
--     rewrite H in H2. discriminate.
--   - (* E_WhileTrue, with b false *)
-- E_WhileTrue에서 b가 false인 경우
--     rewrite H in H4. discriminate.
--   - (* E_WhileTrue, with b true *)
-- E_WhileTrue에서 b가 true인 경우
--     rewrite (IHE1_1 st'0 H3) in *...
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Exercises  *)
-- ** 연습문제
--
-- From LF Require IndProp.
--
-- Module Exercises.
--
-- Import IndProp. Import Pumping.
--
-- (** **** Exercise: 1 star, standard (pumping_constant_ge_1_redux)
-- **** 연습문제: 별 1개, 표준 (pumping_constant_ge_1_redux)
--
--     Use [auto], [lia], and [;] to reprove this lemma in a "single" line.
--     The "official" proof in [IndProp] takes about a dozen lines. *)
-- [auto], [lia], [;]를 사용해 이 보조정리를 ‘한’ 줄로 다시 증명하라. [IndProp]의 ‘공식’ 증명은
-- 열두 줄가량이다.
--

theorem pumping_constant_ge_1 (r : RegExp α) : 1 ≤ pumping_constant r := by sorry

-- Lemma pumping_constant_ge_1 :
--   forall T (re : reg_exp T),
--     pumping_constant re >= 1.
-- (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_pumping_constant_ge_1_redux : Option (Nat × String) := none

-- Definition manual_grade_for_pumping_constant_ge_1_redux : option (nat*string) := None.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Regular Expression Optimization Exercise  *)
-- *** 정규식 최적화 연습문제

/-! `re_opt`는 정규식 트리를 재귀적으로 줄인다. `re_opt_match`는 문자열의 길이가 아니라 `Matches` 증거에 대해 귀납한다. 그래서 연결과 합집합의 각 부분식에 대한 귀납 가설을 바로 사용할 수 있다. -/

--
-- (** **** Exercise: 3 stars, standard (re_opt_match_auto) *)
-- **** 연습문제: 별 3개, 표준 (re_opt_match_auto)
--
-- (** As a simple illustration of the benefits of automation,
--     let's consider another problem on regular expressions, which we
--     formalized in [IndProp].  A given set of strings can be
--     denoted by many different regular expressions.  For example, [App
--     EmptyString re] matches exactly the same strings as [re].  We can
--     write a function that "optimizes" any regular expression into a
--     potentially simpler one by applying this fact throughout the r.e.
--     (Note that, for simplicity, the function does not optimize
--     expressions that arise as the result of other optimizations.) *)
-- 자동화의 장점을 간단한 예로 살펴보자. [IndProp]에서 형식화한 정규식으로 돌아가 보자. 서로 다른
-- 정규식들이 같은 문자열 집합을 나타낼 수 있다. 예를 들어 [App EmptyString re]가 인식하는 문자열은
-- 정확히 [re]가 인식하는 문자열이다. 이 사실을 정규식 전체에 적용해 원래 식보다 간단한 식을 얻는
-- ‘최적화’ 함수를 작성할 수 있다. 편의상 한 번 최적화한 결과에 새로 나타난 식을 다시 최적화하지는
-- 않는다.
--

private def optApp (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | _, .emptySet => .emptySet
  | .eps, _ => b
  | _, .eps => a
  | _, _ => .app a b

private def optUnion (l r a b : RegExp α) : RegExp α :=
  match l, r with
  | .emptySet, _ => b
  | _, .emptySet => a
  | _, _ => .union a b

private def optStar (r a : RegExp α) : RegExp α :=
  match r with
  | .emptySet | .eps => .eps
  | _ => .star a

def re_opt : RegExp α → RegExp α
  | .app l r => optApp l r (re_opt l) (re_opt r)
  | .union l r => optUnion l r (re_opt l) (re_opt r)
  | .star r => optStar r (re_opt r)
  | .emptySet => .emptySet
  | .eps => .eps
  | .char x => .char x

-- Fixpoint re_opt {T:Type} (re: reg_exp T) : reg_exp T :=
--   match re with
--   | App _ EmptySet => EmptySet
--   | App EmptyStr re2 => re_opt re2
--   | App re1 EmptyStr => re_opt re1
--   | App re1 re2 => App (re_opt re1) (re_opt re2)
--   | Union EmptySet re2 => re_opt re2
--   | Union re1 EmptySet => re_opt re1
--   | Union re1 re2 => Union (re_opt re1) (re_opt re2)
--   | Star EmptySet => EmptyStr
--   | Star EmptyStr => EmptyStr
--   | Star re => Star (re_opt re)
--   | EmptySet => EmptySet
--   | EmptyStr => EmptyStr
--   | Char x => Char x
--   end.
--
-- (** We would like to show the equivalence of re's with their
--     "optimized" form.  Here is an incredibly tedious manual
--     proof of (one direction of) its correctness: *)
-- 정규식과 이를 ‘최적화한’ 식이 동치임을 보이고 싶다. 다음은 정확성의 한 방향을 수작업으로 증명한
-- 것으로, 같은 과정을 많이 반복한다.
--

private theorem optApp_sound {s t : List α} {l r a b : RegExp α}
    (hl : Matches s l) (hr : Matches t r) (ha : Matches s a) (hb : Matches t b) :
    Matches (s ++ t) (optApp l r a b) := by
  cases l <;> cases r <;> simp only [optApp] <;>
    first | exact Matches.app ha hb | (cases hr <;> simpa using ha) | (cases hl <;> simpa using hb)

private theorem optUnion_left {s : List α} {l a : RegExp α} (r b : RegExp α)
    (hl : Matches s l) (ha : Matches s a) : Matches s (optUnion l r a b) := by
  cases l <;> cases r <;> simp only [optUnion] <;>
    first | exact .unionL ha | exact ha | cases hl

private theorem optUnion_right {s : List α} {r b : RegExp α} (l a : RegExp α)
    (hr : Matches s r) (hb : Matches s b) : Matches s (optUnion l r a b) := by
  cases l <;> cases r <;> simp only [optUnion] <;>
    first | exact .unionR hb | exact hb | cases hr

private theorem optStar_zero (r a : RegExp α) : Matches [] (optStar r a) := by
  cases r <;> first | exact .eps | exact .star0 _

private theorem optStar_step {s t : List α} {r a : RegExp α} (hr : Matches s r)
    (ha : Matches s a) (ht : Matches t (optStar r a)) : Matches (s ++ t) (optStar r a) := by
  cases r <;> simp only [optStar] at ht ⊢ <;>
    first | exact .starApp ha ht | (cases hr <;> simpa using ht)

theorem re_opt_match {s : List α} {r : RegExp α} (h : Matches s r) : Matches s (re_opt r) := by
  induction h with
  | eps => exact .eps
  | char x => exact .char x
  | app hl hr il ir => exact optApp_sound hl hr il ir
  | unionL hl il => exact optUnion_left _ _ hl il
  | unionR hr ir => exact optUnion_right _ _ hr ir
  | star0 r => exact optStar_zero r _
  | starApp hr _ ir it => exact optStar_step hr ir it

-- Lemma re_opt_match : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt re.
-- Proof.
--   intros T re s M.
--   induction M
--     as [| x'
--        | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--        | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--        | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2].
--   - (* MEmpty *) simpl. apply MEmpty.
--   - (* MChar *) simpl. apply MChar.
--   - (* MApp *) simpl.
--     destruct re1.
--     + inversion IH1.
--     + inversion IH1. simpl. destruct re2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--       * apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r.  apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--     + destruct re2.
--       * inversion IH2.
--       * inversion IH2. rewrite app_nil_r. apply IH1.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--       * apply MApp.
--         -- apply IH1.
--         -- apply IH2.
--   - (* MUnionL *) simpl.
--     destruct re1.
--     + inversion IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--     + destruct re2.
--       * apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--       * apply MUnionL. apply IH.
--   - (* MUnionR *) simpl.
--     destruct re1.
--     + apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--     + destruct re2.
--       * inversion IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--       * apply MUnionR. apply IH.
--  - (* MStar0 *) simpl.
--     destruct re.
--     + apply MEmpty.
--     + apply MEmpty.
--     + apply MStar0.
--     + apply MStar0.
--     + apply MStar0.
--     + simpl.
--       destruct re.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--       * apply MStar0.
--  - (* MStarApp *) simpl.
--    destruct re.
--    + inversion IH1.
--    + inversion IH1. inversion IH2. apply MEmpty.
--    + apply star_app.
--      * apply MStar1. apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
--    + apply star_app.
--      * apply MStar1.  apply IH1.
--      * apply IH2.
-- Qed.
--
-- (** Use [auto] to shorten the proof. The proof above is about 200
--     lines. Reduce it to 50 or fewer lines of similar
--     density. Eliminate all uses of [apply], thus removing the need to
--     name specific constructors and lemmas about regular expressions.
-- [auto]로 증명을 줄여라. 위 증명은 약 200줄이다. 한 줄에 담는 내용의 양은 비슷하게 유지하면서
-- 50줄 이하로 줄여라. 모든 [apply]를 없애 정규식의 특정 생성자나 보조정리 이름을 지정할 필요가
-- 없게 하라.
--
--     Hint: You can use a bottom-up approach. First copy-paste the
--     entire proof below. Then automate the innermost bullets first,
--     proceeding outwards. Frequently double-check that the entire proof
--     still compiles. If it doesn't, undo the most recent changes you
--     made until you get back to a compiling proof. *)
-- 힌트: 안에서 밖으로 작업할 수 있다. 먼저 전체 증명을 아래에 복사하고, 가장 안쪽의 항목부터
-- 자동화한 뒤 바깥으로 나아가라. 전체 증명이 컴파일되는지 자주 확인하고, 실패하면 마지막으로
-- 컴파일되던 지점까지 최근 변경을 되돌려라.
--

theorem re_opt_match'' {s : List α} {r : RegExp α} : Matches s r → Matches s (re_opt r) := by sorry

-- Lemma re_opt_match'' : forall T (re: reg_exp T) s,
--   s =~ re -> s =~ re_opt re.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_re_opt_match'' : Option (Nat × String) := none

-- Definition manual_grade_for_re_opt_match'' : option (nat*string) := None.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Optional Pumping Exercise  *)
-- *** 선택 연습문제: 펌핑 보조정리
--
-- (** **** Exercise: 3 stars, advanced, optional (pumping_redux_strong)
-- **** 연습문제: 별 3개, 심화, 선택 (pumping_redux_strong)
--
--     Use [auto], [lia], [repeat], [;], [try], etc. to shorten the official proof
--     of the stronger Pumping Lemma optional exercise from [IndProp]. *)
-- [auto], [lia], [repeat], [;], [try] 등을 사용해 [IndProp]에 나온 더 강한 펌핑 보조정리 선택
-- 문제의 공식 증명을 줄여라.
--

theorem pumping {s : List α} {r : RegExp α} (h : Matches s r) (len : pumping_constant r ≤ s.length) :
    ∃ s₁ s₂ s₃, s = s₁ ++ s₂ ++ s₃ ∧ s₂ ≠ [] ∧ s₁.length + s₂.length ≤ pumping_constant r ∧
      ∀ m, Matches (s₁ ++ napp m s₂ ++ s₃) r := by sorry

-- Lemma pumping : forall T (re : reg_exp T) s,
--     s =~ re ->
--     pumping_constant re <= length s ->
--     exists s1 s2 s3,
--       s = s1 ++ s2 ++ s3 /\
--         s2 <> [] /\
--         length s1 + length s2 <= pumping_constant re /\
--         forall m, s1 ++ napp m s2 ++ s3 =~ re.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
def manual_grade_for_pumping_redux_strong : Option (Nat × String) := none

-- Definition manual_grade_for_pumping_redux_strong : option (nat*string) := None.
-- (** [] *)
--
-- End Exercises.
--
-- (* ################################################################# *)
-- (** * Searching For Hypotheses *)
-- * 가설 탐색
--
-- (** The proof has become simpler, but there is still an annoying
--     degree of repetition. Let's start by tackling the contradiction
--     cases. Each of them occurs in a situation where we have both
-- 증명이 간결해졌지만 여전히 반복이 많다. 먼저 모순인 경우들을 처리해 보자. 이 경우에는 공통으로
-- 다음 두 가설이 있다.
--
--       H1: beval st b = false
--
--     and
-- 그리고
--
--       H2: beval st b = true
--
--     as hypotheses.  The contradiction is evident, but demonstrating it
--     is a little complicated: we have to locate the two hypotheses [H1]
--     and [H2] and do a [rewrite] following by a [discriminate].  We'd
--     like to automate this process.
-- 두 가설이 모순인 것은 분명하지만 증명 과정은 조금 복잡하다. [H1]과 [H2]를 찾아 [rewrite]한 뒤
-- [discriminate]를 실행해야 한다. 이 과정을 자동화해 보자.
--
--     (In fact, Rocq has a built-in tactic [congruence] that will do the
--     job in this case.  We'll ignore this tactic for now, in order to
--     demonstrate how to build forward-search tactics by hand.)
-- (사실 이 경우 Rocq의 내장 전술 [congruence]를 쓰면 된다. 여기서는 전방 탐색 전술을 직접 만드는
-- 법을 보이기 위해 당분간 사용하지 않겠다.)
--
--     As a first step, we can abstract out the piece of script in
--     question by writing a little function in Ltac. *)
-- 먼저 해당 스크립트 조각을 Ltac의 짧은 함수로 분리하자.
--
-- 같은 식이 true와 false라는 두 가설을 연결하면 Bool 생성자의 모순을 얻는다.
private theorem mismatch {b : Bool} (ht : b = true) (hf : b = false) : False := by
  rw [ht] at hf
  contradiction

local macro "rwdBool " ht:term:max hf:term:max : tactic =>
  `(tactic| exact False.elim (mismatch $ht $hf))

example {b : Bool} (ht : b = true) (hf : b = false) : False := by
  rwdBool ht hf

-- Ltac rwd H1 H2 := rewrite H1 in H2; discriminate.
--

theorem ceval_deterministic'' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

-- Theorem ceval_deterministic'': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2;
--   induction E1; intros st2 E2; inversion E2; subst; auto.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     auto.
--   - (* E_IfTrue *)
--     rwd H H5.                 (* <----- *)
--   - (* E_IfFalse *)
--     rwd H H5.                 (* <----- *)
--   - (* E_WhileFalse *)
--     rwd H H2.                 (* <----- *)
--   - (* E_WhileTrue - b false *)
--     rwd H H4.                 (* <----- *)
--   - (* EWhileTrue - b true *)
--     rewrite (IHE1_1 st'0 H3) in *.
--     auto. Qed.
--
-- (** That's a bit better, but we really want Rocq to discover the
--     relevant hypotheses for us.  We can do this by using the [match
--     goal] facility of Ltac. *)
-- 조금 나아졌지만 원하는 것은 Rocq가 적절한 가설까지 찾아 주는 것이다. Ltac의 [match goal]을
-- 사용하면 된다.
--
-- 전술이 가설 이름 대신 두 증거의 타입으로 모순을 찾는다.
local macro "findRwd" : tactic =>
  `(tactic| (exfalso; solve_by_elim [mismatch]))

-- Ltac find_rwd :=
--   match goal with
--     H1: ?E = true, H2: ?E = false |- _
--        =>
--     rwd H1 H2
--   end.
--
-- (** This [match goal] looks for two distinct hypotheses that
--     have the form of equalities, with the same arbitrary expression
--     [E] on the left and with conflicting boolean values on the right.
--     If such hypotheses are found, it binds [H1] and [H2] to their
--     names and applies the [rwd] tactic to [H1] and [H2].
-- 이 [match goal]은 서로 다른 두 등식 가설을 찾는다. 왼쪽에는 같은 임의의 식 [E]가 있고 오른쪽에는
-- 서로 다른 불리언 값이 있어야 한다. 그런 가설을 찾으면 이름을 [H1]과 [H2]에 바인딩하고 둘에 [rwd]
-- 전술을 적용한다.
--
--     Adding this tactic to the ones that we invoke in each case of the
--     induction handles all of the contradictory cases. *)
-- 귀납법의 각 경우에 실행하는 전술 목록에 이 전술을 추가하면 모순인 경우가 모두 처리된다.
--

theorem ceval_deterministic''' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> first | findRwd | grind

-- Theorem ceval_deterministic''': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2;
--   induction E1; intros st2 E2; inversion E2; subst;
--        try find_rwd;                                  (* <------ *)
--        auto.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     auto.
--   - (* E_WhileTrue - b true *)
--     rewrite (IHE1_1 st'0 H3) in *.
--     auto. Qed.
--
-- (** Let's see about the remaining cases. Each of them involves
--     rewriting a hypothesis after feeding it with the required
--     condition. We can automate the task of finding the relevant
--     hypotheses to rewrite with. *)
-- 남은 경우를 보자. 모두 가설에 필요한 조건을 제공한 뒤 그 가설로 다시 쓴다. 이때 사용할 가설을
-- 찾는 과정도 자동화할 수 있다.
--
-- 귀납 가설에 두 번째 실행 유도를 적용하면 중간 상태가 같아진다.
private theorem intermediate_eq {α : Type u} {P : α → Prop} {a b : α}
    (ih : ∀ x, P x → a = x) (hb : P b) : a = b := ih b hb

local macro "findEqn" : tactic =>
  `(tactic| (have h := intermediate_eq (by assumption) (by assumption); subst_vars))

-- Ltac find_eqn :=
--   match goal with
--     H1: forall x, ?P x -> ?L = ?R,
--     H2: ?P ?X
--     |- _
--     => rewrite (H1 X H2) in *
--   end.
--
-- (** The pattern [forall x, ?P x -> ?L = ?R] matches any hypothesis of
--     the form "for all [x], _some property of [x]_ implies _some
--     equality_."  The property of [x] is bound to the pattern variable
--     [P], and the left- and right-hand sides of the equality are bound
--     to [L] and [R].  The name of this hypothesis is bound to [H1].
--     Then the pattern [?P ?X] matches any hypothesis that provides
--     evidence that [P] holds for some concrete [X].  If both patterns
--     succeed, we apply the [rewrite] tactic (instantiating the
--     quantified [x] with [X] and providing [H2] as the required
--     evidence for [P X]) in all hypotheses and the goal. *)
-- 패턴 [forall x, ?P x -> ?L = ?R]은 ‘모든 [x]에 대해 _[x]의 어떤 성질_이 _어떤 등식_을
-- 함의한다’는 형태의 가설과 일치한다. [x]의 성질은 패턴 변수 [P]에, 등식의 두 변은 [L]과 [R]에,
-- 가설의 이름은 [H1]에 바인딩된다. 다음 패턴 [?P ?X]는 구체적인 [X]에서 [P]가 성립한다는 증거를
-- 제공하는 가설을 찾는다. 둘 다 일치하면 한정된 [x]에 [X]를 대입하고 [P X]의 증거로 [H2]를 넘겨
-- 모든 가설과 목표에 [rewrite]를 적용한다.
--
--
--

theorem ceval_deterministic'''' {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> (try findEqn) <;> first | findRwd | grind

-- Theorem ceval_deterministic'''': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2;
--   induction E1; intros st2 E2; inversion E2; subst;
--     try find_rwd;
--     try find_eqn;    (* <------- *)
--     auto.
-- Qed.
--
-- (** The big payoff in this approach is that the new proof script is
--     more robust in the face of changes to our language.  To test this,
--     let's try adding a [REPEAT] command to the language. *)
-- 이 접근법의 큰 장점은 언어가 바뀌어도 새 증명 스크립트가 잘 견딘다는 것이다. 언어에 [REPEAT]
-- 명령을 추가해 확인해 보자.
--

namespace Repeat

-- Module Repeat.
--

inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (left right : Command)
  | ite (b : BExp) (yes no : Command)
  | whileDo (b : BExp) (body : Command)
  | repeatUntil (body : Command) (b : BExp)

-- Inductive com : Type :=
--   | CSkip
--   | CAsgn (x : string) (a : aexp)
--   | CSeq (c1 c2 : com)
--   | CIf (b : bexp) (c1 c2 : com)
--   | CWhile (b : bexp) (c : com)
--   | CRepeat (c : com) (b : bexp).
--
-- (** [REPEAT] behaves like [while], except that the loop guard is
--     checked _after_ each execution of the body, with the loop
--     repeating as long as the guard stays _false_.  Because of this,
--     the body will always execute at least once. *)
-- [REPEAT]는 [while]과 비슷하지만 본문을 실행한 _뒤에_ 가드를 검사하고, 가드가 _거짓_인 동안
-- 반복한다. 따라서 본문을 언제나 적어도 한 번은 실행한다.
--
-- Lean의 반복문 AST 표기는 종료 조건을 본문 실행 뒤에 평가한다.
local notation "repeatUntil![" c ", " b "]" => Command.repeatUntil c b
local notation "whileDo![" b ", " c "]" => Command.whileDo b c
local notation "ifThenElse![" b ", " c ", " d "]" => Command.ite b c d
local notation "seq![" c ", " d "]" => Command.seq c d
local notation "assign![" x ", " a "]" => Command.assign x a
local notation "skip![]" => Command.skip

-- Notation "'repeat' x 'until' y 'end'" :=
--          (CRepeat x y)
--             (in custom com at level 0,
--              x at level 99, y at level 99).
-- Notation "'skip'"  :=
--          CSkip (in custom com at level 0).
-- Notation "x := y"  :=
--          (CAsgn x y)
--             (in custom com at level 0, x constr at level 0,
--              y at level 85, no associativity).
-- Notation "x ; y" :=
--          (CSeq x y)
--            (in custom com at level 90, right associativity).
-- Notation "'if' x 'then' y 'else' z 'end'" :=
--          (CIf x y z)
--            (in custom com at level 89, x at level 99,
--             y at level 99, z at level 99).
-- Notation "'while' x 'do' y 'end'" :=
--          (CWhile x y)
--             (in custom com at level 89, x at level 99, y at level 99).
--
-- Reserved Notation "st '=[' c ']=>' st'"
--          (at level 40, c custom com at level 99, st' constr at next level).
--

inductive Eval : Command → State → State → Prop where
  | skip : Eval .skip s s
  | assign : Eval (.assign x a) s (update s x (aeval s a))
  | seq {c d : Command} : Eval c s t → Eval d t u → Eval (.seq c d) s u
  | ifTrue {c d : Command} : beval s b = true → Eval c s t → Eval (.ite b c d) s t
  | ifFalse {c d : Command} : beval s b = false → Eval d s t → Eval (.ite b c d) s t
  | whileFalse {c : Command} : beval s b = false → Eval (.whileDo b c) s s
  | whileTrue {c : Command} : beval s b = true → Eval c s t → Eval (.whileDo b c) t u → Eval (.whileDo b c) s u
  | repeatEnd {c : Command} : Eval c s t → beval t b = true → Eval (.repeatUntil c b) s t
  | repeatLoop {c : Command} : Eval c s t → beval t b = false → Eval (.repeatUntil c b) t u →
      Eval (.repeatUntil c b) s u

-- Inductive ceval : com -> state -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a1 n x,
--       aeval st a1 = n ->
--       st =[ x := a1 ]=> (x !-> n ; st)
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
--   | E_RepeatEnd : forall st st' b c,
--       st  =[ c ]=> st' ->
--       beval st' b = true ->
--       st  =[ repeat c until b end ]=> st'
--   | E_RepeatLoop : forall st st' st'' b c,
--       st  =[ c ]=> st' ->
--       beval st' b = false ->
--       st' =[ repeat c until b end ]=> st'' ->
--       st  =[ repeat c until b end ]=> st''
--
local notation "eval![" st ", " c ", " st' "]" => Eval c st st'
example (s : State) : eval![s, repeatUntil![skip![], BExp.tru], s] :=
  .repeatEnd .skip rfl

--   where "st =[ c ]=> st'" := (ceval c st st').
--
-- (** Our first attempt at the determinacy proof does not quite succeed:
--     the [E_RepeatEnd] and [E_RepeatLoop] cases are not handled by our
--     previous automation. *)
-- 결정성 증명은 첫 시도에 완성되지 않는다. 앞에서 만든 자동화가 [E_RepeatEnd]와 [E_RepeatLoop]
-- 경우를 처리하지 못한다.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2;
--   induction E1;
--     intros st2 E2; inversion E2; subst; try find_rwd; try find_eqn; auto.
--   - (* E_RepeatEnd *)
--     + (* b evaluates to false (contradiction) *)
-- b가 false로 평가되는 경우(모순)
--        find_rwd.
--        (* oops: why didn't [find_rwd] solve this for us already?
--           answer: we did things in the wrong order. *)
-- 왜 [find_rwd]로 이미 해결되지 않았을까? 실행 순서가 잘못되었다.
--   - (* E_RepeatLoop *)
--      + (* b evaluates to true (contradiction) *)
-- b를 평가하면 true가 된다(모순).
--         find_rwd.
-- Qed.
--
-- (** Fortunately, to fix this, we just have to swap the invocations of
--     [find_eqn] and [find_rwd]. *)
-- 다행히 [find_eqn]과 [find_rwd]의 호출 순서만 바꾸면 해결된다.
--
-- Theorem ceval_deterministic': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2;
--   induction E1;
--     intros st2 E2; inversion E2; subst; try find_eqn; try find_rwd; auto.
-- Qed.
--

theorem deterministic {c : Command} {s t u : State}
    (h : Eval c s t) (k : Eval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

theorem deterministic' {c : Command} {s t u : State}
    (h : Eval c s t) (k : Eval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> (try findEqn) <;> first | findRwd | grind

end Repeat

-- End Repeat.
--
-- (** These examples just give a flavor of what "hyper-automation"
--     can achieve in Rocq.  The details of [match goal] are a bit
--     tricky (and debugging scripts using it is, frankly, not very
--     pleasant).  But it is well worth adding at least simple uses to
--     your proofs, both to avoid tedium and to "future proof" them. *)
-- 이 예들은 Rocq의 ‘고도 자동화’로 할 수 있는 일을 조금 보여 준다. [match goal]의 세부 동작은 다소
-- 까다롭고, 솔직히 이를 쓰는 스크립트를 디버깅하는 일도 즐겁지만은 않다. 그래도 단순한 용례부터
-- 증명에 도입할 가치는 충분하다. 반복을 덜고 나중에 정의가 바뀌어도 증명을 유지하기 쉬워진다.
--
-- (* ################################################################# *)
-- (** * The [eapply] and [eauto] tactics *)
-- * [eapply]와 [eauto] 전술

/-! `apply CEval.seq`를 쓰면 두 명령을 잇는 중간 상태를 Lean이 메타변수로 남겨 둔다. 첫 번째 명령의 실행을 구성하면 중간 상태가 정해져 두 번째 목표에도 반영된다. -/

--
-- (** To close the chapter, let's look at one more convenience
--     feature of Rocq: its ability to delay instantiation of
--     quantifiers.  To motivate this feature, recall this example from
--     the [Imp] chapter: *)
-- 장을 마치기 전에 Rocq의 편의 기능을 하나 더 보자. 한정된 변수에 값을 정하는 시점을 늦출 수 있다.
-- 그 이유를 이해하기 위해 [Imp]의 다음 예를 떠올려 보자.
--

def branchExample : Com :=
  .seq (.assign X (.num 2)) (.ite (.le (.id X) (.num 1)) (.assign Y (.num 3)) (.assign Z (.num 4)))

theorem ceval_example1 : CEval branchExample emptyState (update (update emptyState X 2) Z 4) :=
  .seq .assign (.ifFalse rfl .assign)

-- Example ceval_example1:
--   empty_st =[
--     X := 2;
--     if (X <= 1)
--       then Y := 3
--       else Z := 4
--     end
--   ]=> (Z !-> 4 ; X !-> 2).
-- Proof.
--   (* We supply the intermediate state [st']... *)
-- 중간 상태 [st']를 지정한다.
--   apply E_Seq with (st' := X !-> 2).
--   - apply E_Asgn. reflexivity.
--   - apply E_IfFalse.
--     + reflexivity.
--     + apply E_Asgn. reflexivity.
-- Qed.
--
--
-- (** In the first step of the proof, we had to explicitly provide a
--     longish expression to help Rocq instantiate a "hidden" argument to
--     the [E_Seq] constructor.  This was needed because the definition
--     of [E_Seq]...
-- 증명의 첫 단계에서 [E_Seq] 생성자의 ‘숨은’ 인자 값을 Rocq가 정할 수 있도록 제법 긴 식을 명시해야
-- 했다. [E_Seq]의 정의를 보자.
--
--           E_Seq : forall c1 c2 st st' st'',
--             st  =[ c1 ]=> st'  ->
--             st' =[ c2 ]=> st'' ->
--             st  =[ c1 ; c2 ]=> st''
--
--    is quantified over a variable, [st'], that does not appear in its
--    conclusion, so unifying its conclusion with the goal state doesn't
--    help Rocq find a suitable value for this variable.  If we leave
--    out the [with], this step fails ("Error: Unable to find an
--    instance for the variable [st']").
-- 한정된 변수 [st']는 결론에 나타나지 않으므로 결론과 현재 목표를 단일화해도 Rocq는 이 변수의
-- 적당한 값을 찾지 못한다. [with]를 빼면 “Error: Unable to find an instance for the variable [st']”라는
-- 오류가 난다.
--
--    What's silly about this error is that the appropriate value for
--    [st'] will actually become obvious in the very next step, where we
--    apply [E_Asgn].  If Rocq could just wait until we get to this step,
--    there would be no need for us to give the value explicitly.  This
--    is exactly what the [eapply] tactic allows: *)
-- 그런데 바로 다음에 [E_Asgn]을 적용하면 [st']의 값이 분명해진다. Rocq가 이 단계까지 기다릴 수
-- 있다면 값을 직접 적을 필요가 없다. [eapply]가 바로 그 일을 한다.
--

example : CEval branchExample emptyState (update (update emptyState X 2) Z 4) := by
  apply CEval.seq
  · exact .assign
  · exact .ifFalse rfl .assign

-- Example ceval'_example1:
--   empty_st =[
--     X := 2;
--     if (X <= 1)
--       then Y := 3
--       else Z := 4
--     end
--   ]=> (Z !-> 4 ; X !-> 2).
-- Proof.
--   (* 1 *) eapply E_Seq. (* introduces [?st'] existential variable *)
-- 존재 변수 [?st']를 도입한다.
--   - (* 2 *) apply E_Asgn. (* instantiates [?st'] with [X !-> ?n];
--                        using a fresh existential variable [?n] *)
-- 새 존재 변수 [?n]을 사용해 [?st']의 값을 [X !-> ?n]으로 정한다.
--     (* 3 *) simpl. reflexivity. (* instantiates [?n] with [2] *)
-- [?n]의 값을 [2]로 정한다.
--   - (* 4 *) apply E_IfFalse.
--     + reflexivity.
--     + apply E_Asgn. reflexivity.
-- Qed.
--
-- (** The [eapply H] tactic behaves just like [apply H] except
--     that, after it finishes unifying the goal state with the
--     conclusion of [H], it skips checking whether all the variables
--     that were introduced in the process have been given concrete
--     values during unification.
-- [eapply H]는 [apply H]와 거의 같다. 다만 [H]의 결론과 목표를 단일화한 다음, 그 과정에서 도입한
-- 모든 변수에 구체적인 값이 주어졌는지 검사하지 않는다.
--
--     If you step through the proof above, you'll see that the goal
--     state at position [1] mentions the _existential variable_ [?st']
--     in both of the generated subgoals.  The next step (which gets us
--     to position [2]) replaces [?st'] with a concrete value.  This new
--     value contains a new existential variable [?n], which is
--     instantiated in its turn by the following [reflexivity] step,
--     position [3].  When we start working on the second subgoal
--     (position [4]), we observe that the occurrence of [?st'] in this
--     subgoal has been replaced by the value that it was given during
--     the first subgoal. *)
-- 위 증명을 한 단계씩 실행하면 위치 [1]에서 두 하위 목표에 모두 _존재 변수_ [?st']가 보인다. 다음
-- 단계인 위치 [2]에서는 [?st']를 구체적인 값으로 바꾼다. 그 값에는 새 존재 변수 [?n]이 들어 있고,
-- 위치 [3]의 [reflexivity]가 그 값을 정한다. 두 번째 하위 목표를 시작하는 위치 [4]에는 [?st'] 대신
-- 첫 번째 하위 목표에서 정한 값이 이미 들어 있다.
--
-- (** Several of the tactics that we've seen so far, including [exists],
--     [constructor], and [auto], have variants similar to [eapply]. *)
-- [exists], [constructor], [auto] 등 지금까지 본 여러 전술에도 [eapply]와 비슷한 변형이 있다.
--
-- (** For instance, in addition to [exists] Rocq also provides an
--     [eexists] tactic. To prove a goal of the form [exists x, P x], the
--     [exists t] tactic requires us to supply a concrete term [t],
--     changing the goal to [P t]. The [eexists] tactic instead
--     introduces a fresh existential variable [?x] in its place, leaving
--     us with the goal [P ?x]. The value of [?x] has to be determined by
--     unification in some later proof step. *)
-- 예를 들어 Rocq는 [exists] 외에 [eexists]도 제공한다. [exists x, P x] 형태의 목표에서 [exists t]를
-- 사용하려면 구체적인 항 [t]를 주어 목표를 [P t]로 바꿔야 한다. 반면 [eexists]는 그 자리에 새 존재
-- 변수 [?x]를 도입해 [P ?x]를 목표로 남긴다. 이후 증명 단계의 단일화 과정에서 [?x]의 값이 정해져야
-- 한다.
--

def compareExample : Com :=
  .ite (.le (.id X) (.id Y)) (.assign Z (.minus (.id Y) (.id X))) (.assign Y (.plus (.id X) (.id Z)))

theorem eexists_example : ∃ s, CEval compareExample (update (update emptyState X 2) Y 1) s :=
  ⟨_, .ifFalse rfl .assign⟩

-- Example eexists_example : exists s',
--   (Y !-> 1 ; X !-> 2) =[
--     if (X <= Y)
--       then Z := Y - X
--       else Y := X + Z
--     end
--   ]=> s'.
-- Proof.
--   eexists. eapply E_IfFalse.
--   - reflexivity.
--   - eapply E_Asgn. reflexivity.
-- Qed.
--
-- (** Similarly, [econstructor] is to [constructor] what [eapply] is to
--     [apply].  In the proof of [ceval'_example1], we could have written
--     [econstructor] in place of [eapply E_Seq]: Rocq would pick the
--     matching constructor ([E_Seq]) and leave the intermediate state as
--     an existential variable, to be determined by a later step. Here is
--     that proof again, using [econstructor]. *)
-- [econstructor]와 [constructor]의 관계도 [eapply]와 [apply]의 관계와 같다. [ceval'_example1]의
-- 증명에서 [eapply E_Seq] 대신 [econstructor]를 쓸 수 있었다. 그러면 Rocq가 일치하는 생성자
-- [E_Seq]를 선택하고 중간 상태를 다음 단계에서 정할 존재 변수로 남긴다. [econstructor]로 다시 쓴
-- 증명을 보자.
--

example : CEval branchExample emptyState (update (update emptyState X 2) Z 4) :=
  ceval_example1

-- Example econstructor_example :
--   empty_st =[
--     X := 2;
--     if (X <= 1)
--       then Y := 3
--       else Z := 4
--     end
--   ]=> (Z !-> 4 ; X !-> 2).
-- Proof.
--   econstructor.
--   - apply E_Asgn. reflexivity.
--   - apply E_IfFalse.
--     + reflexivity.
--     + apply E_Asgn. reflexivity.
-- Qed.
--
-- (** The [eauto] tactic works like [auto], except that it uses [eapply]
--     instead of [apply]. Before using it in an example, we give some
--     hints to [eauto] about using the constructors of [ceval] and the
--     definitions of [state] and [total_map] as part of its proof search. *)
-- [eauto]는 [apply] 대신 [eapply]를 사용한다는 점을 제외하면 [auto]처럼 동작한다. 예를 보기 전에
-- [ceval]의 생성자와 [state], [total_map]의 정의를 증명 탐색에 사용하도록 [eauto]에 힌트를 준다.
--
-- Hint Constructors ceval : core.
-- (* HIDE CH: I think better would be to choose another example that
--    doesn't need `Hint Transparent` *)
-- HIDE CH: 제 생각에는 `Hint Transparent`가 필요 없는 다른 예를 고르는 편이 낫겠습니다.
-- Hint Transparent state total_map : core.
--

example : ∃ s, CEval compareExample (update (update emptyState X 2) Y 1) s :=
  eexists_example

-- Example eauto_example : exists s',
--   (Y !-> 1 ; X !-> 2) =[
--     if (X <= Y)
--       then Z := Y - X
--       else Y := X + Z
--     end
--   ]=> s'.
-- Proof. info_eauto. Qed.
--
-- (** [info_eauto] shows us which facts [eauto] uses. *)
-- [info_eauto]는 [eauto]가 어떤 사실을 이용하는지 보여 준다.
--
-- (** Pro tip: One might think that, since [eapply] and [eauto]
--     are more powerful than [apply] and [auto], we should just use them
--     all the time.  Unfortunately, they are also significantly slower
--     -- especially [eauto].  Rocq experts tend to use [apply] and [auto]
--     most of the time, only switching to the [e] variants when the
--     ordinary variants don't do the job. *)
-- 한 가지 요령이 있다. [eapply]와 [eauto]가 [apply]와 [auto]보다 강력하니 항상 쓰고 싶을 수 있다.
-- 하지만 속도도 상당히 느리며 특히 [eauto]가 그렇다. Rocq에 익숙한 사람들은 일반적으로 [apply]와
-- [auto]를 먼저 쓰고, 안 될 때만 [e] 변형으로 바꾼다.
--
-- (* ################################################################# *)
-- (** * Constraints on Existential Variables *)
-- * 존재 변수의 제약
--
-- (** In order for [Qed] to succeed, all existential variables need to
--     be determined by the end of the proof. Otherwise Rocq
--     will (rightly) refuse to accept the proof. Remember that the Rocq
--     tactics build proof objects, and proof objects containing
--     existential variables are not complete. *)
-- [Qed]가 성공하려면 증명이 끝날 때 모든 존재 변수의 값이 정해져 있어야 한다. 그렇지 않으면 Rocq는
-- 당연히 증명을 받아들이지 않는다. 전술은 증명 객체를 구성하는데, 존재 변수가 남은 증명 객체는
-- 아직 미완성이기 때문이다.
--

theorem silly1 (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (p : ∀ x y, P x y) (q : ∀ x y, P x y → Q x) : Q 42 := q _ 0 (p _ _)

-- Lemma silly1 : forall (P : nat -> nat -> Prop) (Q : nat -> Prop),
--   (forall x y : nat, P x y) ->
--   (forall x y : nat, P x y -> Q x) ->
--   Q 42.
-- Proof.
--   intros P Q HP HQ. eapply HQ. apply HP. Unshelve. exact 0.
-- (** Rocq gives a warning after [apply HP]: "All the remaining goals
--     are on the shelf," means that we've finished all our top-level
--     proof obligations but along the way we've put some aside to be
--     done later, and we have not finished those.  Trying to close the
--     proof with [Qed] would yield an error. (Try it!) *)
-- [apply HP] 다음에 Rocq가 “All the remaining goals are on the shelf”라는 경고를 출력한다. 최상위
-- 증명 의무는 모두 해결했지만 도중에 나중으로 미뤄 둔 목표가 아직 남았다는 뜻이다. [Qed]로 증명을
-- 닫으려 하면 오류가 난다. 직접 해 보라.
-- Abort.
--
-- (** An additional constraint is that existential variables cannot be
--     instantiated with terms containing ordinary variables that did not
--     exist at the time the existential variable was created.  (The
--     reason for this technical restriction is that allowing such
--     instantiation would lead to inconsistency of Rocq's logic.) *)
-- 존재 변수에는 또 하나의 제약이 있다. 존재 변수를 만들 시점에 없던 일반 변수가 들어 있는 항으로는
-- 그 값을 정할 수 없다. 이런 대입을 허용하면 Rocq 논리의 일관성이 깨지기 때문이다.
--
-- 존재 양화사의 증인을 먼저 꺼내야 적용할 규칙에서 그 이름을 사용할 수 있다.
theorem silly2 (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (hp : ∃ y, P 42 y) (hq : ∀ x y, P x y → Q x) : Q 42 := by
  obtain ⟨y, hy⟩ := hp
  apply hq 42 y
  exact hy

-- Lemma silly2 :
--   forall (P : nat -> nat -> Prop) (Q : nat -> Prop),
--   (exists y, P 42 y) ->
--   (forall x y : nat, P x y -> Q x) ->
--   Q 42.
-- Proof.
--   intros P Q HP HQ. eapply HQ. destruct HP as [y HP'].
--   Fail apply HP'.
--
-- (** The error we get, with some details elided, is:
-- 일부 세부 사항을 생략하면 오류 메시지는 다음과 같다.
--
--       cannot instantiate "?y" because "y" is not in its scope
--
--     In this case there is an easy fix: doing [destruct HP] _before_
--     doing [eapply HQ]. *)
-- 이 경우 해결책은 간단하다. [eapply HQ] _전에_ [destruct HP]를 실행한다.
-- Abort.
--

theorem silly2_fixed (P : Nat → Nat → Prop) (Q : Nat → Prop)
    (p : ∃ y, P 42 y) (q : ∀ x y, P x y → Q x) : Q 42 := by
  obtain ⟨y, hy⟩ := p
  exact q 42 y hy

-- Lemma silly2_fixed :
--   forall (P : nat -> nat -> Prop) (Q : nat -> Prop),
--   (exists y, P 42 y) ->
--   (forall x y : nat, P x y -> Q x) ->
--   Q 42.
-- Proof.
--   intros P Q HP HQ. destruct HP as [y HP'].
--   eapply HQ. apply HP'.
-- Qed.
--
-- (** The [apply HP'] in the last step unifies the existential variable
--     in the goal with the variable [y].
-- 마지막 단계에서 [apply HP']는 목표에 있는 존재 변수를 [y]와 단일화한다.
--
--     Note that the [assumption] tactic doesn't work in this case, since
--     it cannot handle existential variables.  However, Rocq also
--     provides an [eassumption] tactic that solves the goal if one of
--     the premises matches the goal up to instantiations of existential
--     variables. We can use it instead of [apply HP'] if we like. *)
-- [assumption]은 존재 변수를 처리할 수 없으므로 이 경우 동작하지 않는다. 대신 [eassumption]은 존재
-- 변수의 값을 정해 어느 전제와 목표를 일치시킬 수 있다면 목표를 해결한다. 원하면 [apply HP'] 대신
-- 이 전술을 쓸 수 있다.
--

example (P : Nat → Nat → Prop) (Q : Nat → Prop) (p : ∃ y, P 42 y)
    (q : ∀ x y, P x y → Q x) : Q 42 := silly2_fixed _ _ p q

-- Lemma silly2_eassumption : forall (P : nat -> nat -> Prop) (Q : nat -> Prop),
--   (exists y, P 42 y) ->
--   (forall x y : nat, P x y -> Q x) ->
--   Q 42.
-- Proof.
--   intros P Q HP HQ. destruct HP as [y HP']. eapply HQ. eassumption.
-- Qed.
--
-- (** The [eauto] tactic will use [eapply] and [eassumption], streamlining
--     the proof even further. *)
-- [eauto]는 [eapply]와 [eassumption]을 사용하므로 증명을 더 줄일 수 있다.
--

example (P : Nat → Nat → Prop) (Q : Nat → Prop) (p : ∃ y, P 42 y)
    (q : ∀ x y, P x y → Q x) : Q 42 := by grind

-- Lemma silly2_eauto : forall (P : nat -> nat -> Prop) (Q : nat -> Prop),
--   (exists y, P 42 y) ->
--   (forall x y : nat, P x y -> Q x) ->
--   Q 42.
-- Proof.
--   intros P Q HP HQ. destruct HP as [y HP']. eauto.
-- Qed.
--
-- (* ################################################################# *)
-- (** * Solver for Equalities: The [congruence] Tactic *)
-- * 등식 해결기 [congruence]

/-! `congrArg g h`는 등식 `h : x = y`에서 `g x = g y`를 만든다. 서로 다른 생성자가 같다는 가설은 `cases`로 제거할 수 있다. `grind`는 문맥의 여러 등식을 연결할 때 유용하다. -/

--
-- (** Rocq has several special-purpose tactics that can solve certain
--     kinds of goals automatically, based on algorithms for specific
--     mathematical or logical domains. One of these tactics, [lia],
--     were already introduced in [Imp], and here we will
--     learn one more: [congruence].  *)
-- Rocq에는 수학이나 논리의 특정 영역을 위한 알고리즘을 사용해 일정한 종류의 목표를 자동으로
-- 해결하는 전용 전술이 있다. [Imp]에서 [lia]를 소개했고, 여기서는 [congruence]를 배운다.
--
-- (** The [lia] tactic makes use of facts about addition and
--     multiplication to prove equalities. A more basic way of treating
--     such formulas is to regard every function appearing in them as
--     a black box: nothing is known about the function's behavior.
--     Based on the properties of equality itself, it is still possible
--     to prove some formulas. For example, [y = f x -> g y = g (f x)],
--     even if we know nothing about [f] or [g]: *)
-- [lia]는 덧셈과 곱셈의 성질을 이용해 등식을 증명한다. 더 기초적인 접근법은 식에 나타나는 모든
-- 함수를 동작을 알 수 없는 블랙박스로 보는 것이다. 그래도 등호 자체의 성질만으로 증명할 수 있는
-- 식이 있다. 예를 들어 [f]와 [g]에 대해 아무것도 몰라도 [y = f x -> g y = g (f x)]가 성립한다.
--

theorem eq_example1 (f : α → β) (g : β → γ) (x : α) (y : β) (h : y = f x) : g y = g (f x) :=
  congrArg g h

-- Theorem eq_example1 :
--   forall (A B C : Type) (f : A -> B) (g : B -> C) (x : A) (y : B),
--     y = f x -> g y = g (f x).
-- Proof.
--   intros. rewrite H. reflexivity.
-- Qed.
--
-- (** The essential properties of equality are that it is:
-- 등호의 핵심 성질은 다음과 같다.
--
--     - reflexive
-- - 반사성
--
--     - symmetric
-- - 대칭성
--
--     - transitive
-- - 추이성
--
--     - a _congruence_: it respects function and predicate
--       application. *)
-- - _합동성_. 같은 값은 함수나 술어에 대입해도 같다.
--
-- (** It is that congruence property that we're using when we
--     [rewrite] in the proof above: if [a = b] then [f a = f b].  (The
--     [ProofObjects] chapter explores this idea further under the
--     name "Leibniz equality".) *)
-- 위 증명에서 [rewrite]가 이용한 것이 바로 합동성이다. [a = b]이면 [f a = f b]이다. [ProofObjects]
-- 장에서는 이 생각을 ‘라이프니츠 등식’이라는 이름으로 더 자세히 다룬다.
--
-- (** The [congruence] tactic is a decision procedure for equality with
--     uninterpreted functions and other symbols.  *)
-- [congruence] 전술은 해석을 부여하지 않은 함수와 다른 기호가 들어 있는 등식에 대한 결정 절차다.
--

theorem eq_example1' (f : α → β) (g : β → γ) (x : α) (y : β) : y = f x → g y = g (f x) := by grind

-- Theorem eq_example1' :
--   forall (A B C : Type) (f : A -> B) (g : B -> C) (x : A) (y : B),
--     y = f x -> g y = g (f x).
-- Proof.
--   congruence.
-- Qed.
--
-- (** The [congruence] tactic is able to work with constructors,
--     even taking advantage of their injectivity and distinctness. *)
-- [congruence]는 생성자도 처리할 수 있다. 각 생성자가 단사라는 점과 서로 다른 생성자가 구별된다는
-- 점도 이용한다.
--

theorem eq_example2 (n m o p : Nat) (h : (n,o) = (m,p)) : n = m := congrArg Prod.fst h

-- Theorem eq_example2 : forall (n m o p : nat),
--     (n, o) = (m, p) ->
--     n = m.
-- Proof.
--   congruence.
-- Qed.
--

theorem eq_example3 (h : α) (t : List α) : [] ≠ h :: t := by simp

-- Theorem eq_example3 : forall (X : Type) (h : X) (t : list X),
--     nil <> h :: t.
-- Proof.
--   congruence.
-- Qed.
--
-- (** This gives us another way to simplify our determinism proof,
--     which gets quite short even without using custom tactics: *)
-- [congruence]를 쓰면 직접 전술을 정의하지 않고도 결정성 증명을 상당히 짧게 만들 수 있다.
--

theorem ceval_deterministic_congruence {c : Com} {s t u : State} (h : CEval c s t) (k : CEval c s u) : t = u := by
  induction h generalizing u <;> cases k <;> grind

-- Theorem ceval_deterministic_congruence: forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2;
--     inversion E2; subst;
--     auto;
--     try congruence. (* <---- this solves 4 cases, previously proved
--                              by rewrite and discriminate *)
-- 다시 쓰기와 discriminate를 사용한다.
--   - (* E_Seq *)
--     rewrite (IHE1_1 st'0 H1) in *.
--     auto.
--   - (* E_WhileTrue, with b true *)
-- E_WhileTrue에서 b가 true인 경우
--     rewrite (IHE1_1 st'0 H3) in *.
--     auto.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (automatic_solvers)
-- **** 연습문제: 별 2개, 표준 (automatic_solvers)
--
--     The exercises below could be proved with (relatively) long manual
--     proof scripts, but each can be solved with just a single
--     invocation of an automatic solver we learned about ([congruence]
--     or [lia]). *)
-- 다음 문제들은 비교적 긴 수동 증명으로도 풀 수 있지만, 각각 앞에서 배운 자동 해결기 [congruence]나
-- [lia]를 한 번만 호출해 해결할 수 있다.
--

theorem cons_equal (n m : α) (l : List α) : n = m → n :: l = m :: l := by sorry

-- Theorem cons_equal : forall {X} (n m: X) (l: list X),
--     n = m -> n :: l = m :: l.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem plus_le_cancel_r (n m p : Nat) : n+p ≤ m+p → n ≤ m := by sorry

-- Theorem plus_le_cancel_r : forall n m p : nat,
--     n + p <= m + p -> n <= m.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem no_half (n : Nat) : 2*n ≠ 1 := by sorry

-- Theorem no_half : forall n,
--     2 * n <> 1.
-- Proof. (* FILL IN HERE *) Admitted.
--

theorem pair_equal (a b c d : α) (e : α × α) : (a,(b,c)) = (d,e) → e = (d,c) → b = d := by sorry

-- Theorem pair_equal : forall {X} (a b c d: X) (e: X * X),
--     (a, (b, c)) = (d, e) ->
--     e = (d, c) ->
--     b = d.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
--
-- (* 2026-08-24 10:03 *)

end LF.Auto
