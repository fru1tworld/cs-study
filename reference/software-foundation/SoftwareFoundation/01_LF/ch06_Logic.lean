/-
# 06. Logic: Logic in Lean

# 06. Logic: Lean에서 다루는 논리

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Logic.html
Coq `/\` `\/` `~` `<->` `exists`는 Lean에서 `∧` `∨` `¬` `↔` `∃`이고,
`split` → `constructor`, `destruct H as [H1 H2]` → `obtain ⟨h1, h2⟩ := h`,
`left`/`right` → `left`/`right`(또는 `Or.inl`/`Or.inr`), `exists x` → `exists x`/`⟨x, _⟩`다.
-/
import SoftwareFoundation.«01_LF».ch02_Induction
import SoftwareFoundation.«01_LF».ch04_Poly

namespace LF.Logic



open LF.Basics (even odd eqb leb)
open LF.Induction (double)
open LF.Poly (rev app map)

-- (** * Logic: Logic in Rocq *)
-- * Logic: Rocq에서 다루는 논리
--
-- Set Warnings "-notation-overridden".
-- Require Nat.
-- From LF Require Export Tactics.
--
-- (** We have now seen many examples of mathematical statements (i.e.,
--     _propositions_) and ways of presenting evidence of their truth
--     (_proofs_).  In particular, we have worked extensively with
--     equality propositions ([e1 = e2]), implications ([P -> Q]), and
--     quantified propositions ([forall x, P]).  In this chapter, we will
--     see how Rocq can be used to carry out other familiar forms of
--     logical reasoning.
-- 지금까지 수학적 주장이 담긴 명제와 그 명제가 참이라는 근거인 증명을 여러 차례 살펴봤다. 특히
-- 등식([e1 = e2]), 함의([P -> Q]), 한정사를 쓴 명제([forall x, P])를 자주 다뤘다. 이번 장에서는 그
-- 밖의 익숙한 논리적 추론을 Rocq로 표현하고 증명해 보자.
--
--     Before diving into details, we should talk a bit about the status
--     of mathematical statements in Rocq. Rocq is a _typed_ language,
--     which means that every sensible expression has an associated type.
--     Logical claims are no exception: any statement we might try to
--     prove in Rocq has a type, namely [Prop], the type of
--     _propositions_.  We can see this with the [Check] command: *)
-- 먼저 Rocq가 수학적 주장을 어떻게 다루는지 짚고 넘어가자. Rocq는 타입이 있는 언어이므로 올바른
-- 식에는 저마다 타입이 있다. 논리적 주장도 마찬가지다. Rocq에서 증명하려는 문장의 타입은 명제의
-- 타입인 [Prop]이다. [Check] 명령으로 확인해 보자.
--
#check (∀ n m : Nat, n + m = m + n)

-- Check (forall n m : nat, n + m = m + n) : Prop.
--
-- (** Note that _all_ syntactically well-formed propositions have type
--     [Prop] in Rocq, regardless of whether they are true or not.
-- 문법에 맞게 쓴 명제라면 참이든 거짓이든 Rocq에서 그 타입은 [Prop]이다.
--
--     Simply _being_ a proposition is one thing; being _provable_ is
--     a different thing! *)
-- 명제라는 사실과 그 명제를 증명할 수 있다는 사실은 별개다.
--
#check (2 = 2 : Prop)
#check (3 = 2 : Prop)
#check (∀ n : Nat, n = 2)

-- Check 2 = 2 : Prop.
--
-- Check 3 = 2 : Prop.
--
-- Check forall n : nat, n = 2 : Prop.
--
-- (** Indeed, propositions don't just have types -- they are
--     _first-class_ entities that can be manipulated in all the same ways as
--     any of the other things in Rocq's world. *)
-- Rocq에서 명제는 타입을 가질 뿐 아니라 다른 값처럼 다룰 수 있는 일급 객체다.
--
-- (** So far, we've seen one primary place where propositions can appear:
--     in [Theorem] (and [Lemma] and [Example]) declarations. *)
-- 지금까지 명제를 주로 만난 곳은 [Theorem], [Lemma], [Example] 선언이었다.
--
theorem plus_2_2_is_4 : 2 + 2 = 4 := rfl

-- Theorem plus_2_2_is_4 :
--   2 + 2 = 4.
-- Proof. reflexivity.  Qed.
--
-- (** But propositions can be used in other ways.  For example, we
--     can give a name to a proposition using a [Definition], just as we
--     give names to other kinds of expressions. *)
-- 명제는 다른 곳에도 쓸 수 있다. 다른 식에 이름을 붙이듯 [Definition]으로 명제에 이름을 붙일 수
-- 있다.
--
def plusClaim : Prop := 2 + 2 = 4

-- Definition plus_claim : Prop := 2 + 2 = 4.
#check (plusClaim : Prop)

-- Check plus_claim : Prop.
--
-- (** We can later use this name in any situation where a proposition is
--     expected -- for example, as the claim in a [Theorem] declaration. *)
-- 그러고 나면 명제가 필요한 곳에 이 이름을 쓸 수 있다. 예를 들어 [Theorem] 선언에서 증명할
-- 주장으로 쓸 수 있다.
--
theorem plus_claim_is_true : plusClaim := rfl

-- Theorem plus_claim_is_true :
--   plus_claim.
-- Proof. reflexivity.  Qed.
--
-- (** We can also write _parameterized_ propositions -- that is,
--     functions that take arguments of some type and return a
--     proposition. *)
-- 매개변수를 받는 명제도 정의할 수 있다. 어떤 타입의 인자를 받아 명제를 돌려주는 함수다.
--
-- (** For instance, the following function takes a number
--     and returns a proposition asserting that this number is equal to
--     three: *)
-- 예를 들어 다음 함수는 수를 받아 그 수가 3과 같다는 명제를 돌려준다.
--
def isThree (n : Nat) : Prop := n = 3

-- Definition is_three (n : nat) : Prop :=
--   n = 3.
#check (isThree : Nat → Prop)

-- Check is_three : nat -> Prop.
--
-- (** In Rocq, functions that return propositions are said to define
--     _properties_ of their arguments.
-- Rocq에서는 명제를 반환하는 함수가 인자의 성질을 정의한다고 말한다.
--
--     For instance, here's a (polymorphic) property defining the
--     familiar notion of an _injective function_. *)
-- 예를 들어 단사 함수라는 익숙한 개념도 다음과 같이 다형적인 성질로 정의할 수 있다.
--
def Injective {α β : Type} (f : α → β) : Prop := ∀ x y, f x = f y → x = y

-- Definition injective {A B} (f : A -> B) : Prop :=
--   forall x y : A, f x = f y -> x = y.
--
theorem succ_inj : Injective Nat.succ := fun _ _ h => Nat.succ.inj h

-- Lemma succ_inj : injective S.
-- Proof.
--   intros x y H. injection H as H1. apply H1.
-- Qed.
--
-- (** The familiar equality operator [=] is a (binary) function that returns
--     a [Prop].
-- 익숙한 등호 [=]도 인자 두 개를 받아 [Prop]을 반환하는 함수다.
--
--     The expression [n = m] is syntactic sugar for [eq n m] (defined in
--     Rocq's standard library using the [Notation] mechanism).
-- [n = m]은 [eq n m]을 읽기 쉽게 적은 표기다. Rocq 표준 라이브러리에서 [Notation]으로 정의한다.
--
--     Because [eq] can be used with elements of any type, it is also
--     polymorphic: *)
-- [eq]는 어떤 타입의 원소에도 적용할 수 있는 다형 함수다.
--
#check @Eq

-- Check @eq : forall A : Type, A -> A -> Prop.
--
-- (** (Notice that we wrote [@eq] instead of [eq]: The type
--     argument [A] to [eq] is declared as implicit, and we need to turn
--     off the inference of this implicit argument to see the full type
--     of [eq].) *)
-- 여기서 [eq] 대신 [@eq]를 쓴 이유가 있다. [eq]의 타입 인자 [A]는 암시적 인자이므로 [eq]의 전체
-- 타입을 보려면 인자 추론을 꺼야 한다.
--
-- (* ################################################################# *)
-- (** * Logical Connectives *)
-- * 논리 연결사
--
-- (* ================================================================= *)
-- (** ** Conjunction *)
-- ** 논리곱
--
-- (** The _conjunction_, or _logical and_, of propositions [A] and [B] is
--     written [A /\ B]; it represents the claim that both [A] and [B] are
--     true. *)
-- 두 명제 [A]와 [B]의 논리곱(‘그리고’)은 [A /\ B]라고 쓴다. [A]와 [B]가 모두 참이라는 뜻이다.
--
theorem and_example : 3 + 4 = 7 ∧ 2 * 2 = 4 := ⟨rfl, rfl⟩

-- Example and_example : 3 + 4 = 7 /\ 2 * 2 = 4.
--
-- (** To prove a conjunction, start with the [split] tactic.  This will
--     generate two subgoals, one for each part of the statement: *)
-- 논리곱을 증명하려면 먼저 [split] 전술을 적용한다. 그러면 각 명제에 하나씩 두 개의 하위 목표가
-- 생긴다.
--
-- Proof.
--   split.
--   - (* 3 + 4 = 7 *) reflexivity.
--   - (* 2 * 2 = 4 *) reflexivity.
-- Qed.
--
-- (** For any propositions [A] and [B], if we assume that [A] and [B]
--     are each true individually, we can conclude that [A /\ B] is also
--     true.  The Rocq library provides a function [conj] that does this. *)
-- 임의의 명제 [A]와 [B]가 각각 참이라고 가정하면 [A /\ B]도 참이라고 결론 내릴 수 있다. Rocq
-- 라이브러리의 [conj]가 바로 이 역할을 하는 함수다.
--
#check @And.intro

-- Check @conj : forall A B : Prop, A -> B -> A /\ B.
--
-- (** Since applying a theorem with hypotheses to some goal has the
--     effect of generating as many subgoals as there are hypotheses for
--     that theorem, we can apply [conj] to achieve the same effect as
--     [split]. *)
-- 전제가 있는 정리를 목표에 적용하면 전제 하나당 하위 목표가 하나씩 생긴다. 따라서 [conj]를
-- 적용해도 [split]과 같은 효과를 얻는다.
--
theorem and_example' : 3 + 4 = 7 ∧ 2 * 2 = 4 := by constructor <;> rfl

-- Example and_example' : 3 + 4 = 7 /\ 2 * 2 = 4.
-- Proof.
--   apply conj.
--   - (* 3 + 4 = 7 *) reflexivity.
--   - (* 2 + 2 = 4 *) reflexivity.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (plus_is_O) *)
-- **** 연습문제: 별 2개, 표준 (plus_is_O)
--
/-! ## 논리곱 -/

/-! ### Exercise: 2 stars, standard (and_exercise) -/
-- ### 연습문제: 별 2개, 표준 (and_exercise)

theorem and_exercise (n m : Nat) : n + m = 0 → n = 0 ∧ m = 0 := by
  sorry

theorem plus_is_O (n m : Nat) : n + m = 0 → n = 0 ∧ m = 0 := and_exercise n m

-- Example plus_is_O :
--   forall n m : nat, n + m = 0 -> n = 0 /\ m = 0.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** So much for proving conjunctive statements.  To go in the other
--     direction -- i.e., to _use_ a conjunctive hypothesis to help prove
--     something else -- we can use our good old [destruct] tactic. *)
-- 여기까지는 논리곱을 증명하는 방법이었다. 반대로 논리곱을 가정으로 삼아 다른 명제를 증명하려면
-- 익숙한 [destruct] 전술을 쓸 수 있다.
--
-- (** When the current proof context contains a hypothesis [H] of the
--     form [A /\ B], writing [destruct H as [HA HB]] will remove [H]
--     from the context and replace it with two new hypotheses: [HA],
--     stating that [A] is true, and [HB], stating that [B] is true.  *)
-- 증명 문맥에 [A /\ B] 형태의 가정 [H]가 있을 때 [destruct H as [HA HB]]를 쓰면 [H] 자리에 새 가정
-- 두 개가 생긴다. [HA]는 [A]가 참이라는 가정이고, [HB]는 [B]가 참이라는 가정이다.
--
theorem and_example2 (n m : Nat) (h : n = 0 ∧ m = 0) : n+m = 0 := by rw [h.1, h.2]

-- Lemma and_example2 :
--   forall n m : nat, n = 0 /\ m = 0 -> n + m = 0.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros n m H.
--   destruct H as [Hn Hm].
--   rewrite Hn. rewrite Hm.
--   reflexivity.
-- Qed.
--
-- (** As usual, we can also destruct [H] right at the point where we
--     introduce it, instead of introducing and then destructing it: *)
-- 다른 경우와 마찬가지로 [H]를 도입한 뒤 따로 분해하는 대신, 도입하는 자리에서 바로 분해해도 된다.
--
theorem and_example2' (n m : Nat) : n = 0 ∧ m = 0 → n+m = 0 := and_example2 n m

-- Lemma and_example2' :
--   forall n m : nat, n = 0 /\ m = 0 -> n + m = 0.
-- Proof.
--   intros n m [Hn Hm].
--   rewrite Hn. rewrite Hm.
--   reflexivity.
-- Qed.
--
-- (** You may wonder why we bothered packing the two hypotheses [n = 0] and
--     [m = 0] into a single conjunction, since we could also have stated the
--     theorem with two separate premises: *)
-- [n = 0]과 [m = 0]을 굳이 논리곱 하나로 묶을 필요가 있을까? 정리를 다음처럼 두 개의 독립된 전제로
-- 쓸 수도 있다.
--
theorem and_example2'' (n m : Nat) (hn : n = 0) (hm : m = 0) : n+m = 0 := and_example2 n m ⟨hn, hm⟩

-- Lemma and_example2'' :
--   forall n m : nat, n = 0 -> m = 0 -> n + m = 0.
-- Proof.
--   intros n m Hn Hm.
--   rewrite Hn. rewrite Hm.
--   reflexivity.
-- Qed.
--
-- (** For this specific theorem, both formulations are fine.  But
--     it's important to understand how to work with conjunctive
--     hypotheses because conjunctions often arise from intermediate
--     steps in proofs, especially in larger developments.  Here's a
--     simple example: *)
-- 이 정리에서는 두 방식 모두 괜찮다. 하지만 긴 증명의 중간 단계에서 논리곱 형태의 가정이 자주
-- 생기므로 이를 다루는 방법은 알아야 한다. 간단한 예를 보자.
--
theorem and_example3 (n m : Nat) (h : n+m = 0) : n*m = 0 := by
  rw [(and_exercise n m h).1, Nat.zero_mul]

-- Lemma and_example3 :
--   forall n m : nat, n + m = 0 -> n * m = 0.
-- Proof.
--   intros n m H.
--   apply plus_is_O in H.
--   destruct H as [Hn Hm].
--   rewrite Hn. reflexivity.
-- Qed.
--
-- (** Another common situation is that we know [A /\ B] but in some
--     context we need just [A] or just [B].  In such cases we can do a
--     [destruct] (possibly implicitly, as part of an [intros]) and use
--     an underscore pattern [_] to indicate that the unneeded conjunct
--     should just be thrown away. *)
-- [A /\ B]를 알고 있지만 당장은 [A] 또는 [B] 하나만 필요할 때도 흔하다. 이때 [destruct]로 가정을
-- 나누면서 필요 없는 쪽에 밑줄 패턴 [_]을 쓰면 그 가정은 버린다. [intros] 안에서 가정을 도입하며
-- 분해할 때도 같은 패턴을 쓸 수 있다.
--
theorem proj1 (P Q : Prop) : P ∧ Q → P := And.left

-- Lemma proj1 : forall P Q : Prop,
--   P /\ Q -> P.
-- Proof.
--   intros P Q HPQ.
--   destruct HPQ as [HP _].
--   apply HP.  Qed.
--
-- (** **** Exercise: 1 star, standard, optional (proj2) *)
-- **** 연습문제: 별 1개, 표준, 선택 (proj2)

/-! ### Exercise: 1 star, standard, optional (proj2) -/
-- ### 연습문제: 별 1개, 표준, 선택 (proj2)

theorem proj2 (P Q : Prop) : P ∧ Q → Q := by
  sorry

-- Lemma proj2 : forall P Q : Prop,
--   P /\ Q -> Q.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Finally, we sometimes need to rearrange the order of conjunctions
--     and/or the grouping of multi-way conjunctions. We can see this
--     at work in the proofs of the following commutativity and
--     associativity theorems *)
-- 여러 명제를 논리곱으로 묶을 때는 순서나 괄호의 위치를 바꿔야 할 때도 있다. 다음 교환법칙과
-- 결합법칙의 증명에서 그 예를 볼 수 있다.
--
theorem and_commut (P Q : Prop) : P ∧ Q → Q ∧ P := fun h => ⟨h.2, h.1⟩

-- Theorem and_commut : forall P Q : Prop,
--   P /\ Q -> Q /\ P.
-- Proof.
--   intros P Q [HP HQ].
--   split.
--     - (* left *) apply HQ.
--     - (* right *) apply HP.  Qed.
--
-- (** **** Exercise: 1 star, standard (and_assoc)
-- **** 연습문제: 별 1개, 표준 (and_assoc)
--
--     In the following proof of associativity, notice how the _nested_
--     [intros] pattern breaks the hypothesis [H : P /\ (Q /\ R)] down into
--     [HP : P], [HQ : Q], and [HR : R].  Finish the proof. *)
-- 다음 결합법칙 증명을 보자. 중첩된 [intros] 패턴이 가정 [H : P /\ (Q /\ R)]을 [HP : P], [HQ : Q],
-- [HR : R]로 분해한다. 나머지 증명을 완성하라.
--

/-! ### Exercise: 2 stars, standard (and_assoc) -/
-- ### 연습문제: 별 2개, 표준 (and_assoc)

theorem and_assoc (P Q R : Prop) : P ∧ (Q ∧ R) → (P ∧ Q) ∧ R := by
  sorry

-- Theorem and_assoc : forall P Q R : Prop,
--   P /\ (Q /\ R) -> (P /\ Q) /\ R.
-- Proof.
--   intros P Q R [HP [HQ HR]].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The infix notation [/\] is actually just syntactic sugar for
--     [and A B].  That is, [and] is a Rocq operator that takes two
--     propositions as arguments and yields a proposition. *)
-- 중위 표기 [/\]는 [and A B]를 읽기 쉽게 쓴 것이다. Rocq 연산자 [and]는 명제 두 개를 받아 명제
-- 하나를 돌려준다.
--
#check And

-- Check and : Prop -> Prop -> Prop.
--
-- (* ================================================================= *)
-- (** ** Disjunction *)
-- ** 논리합
--
-- (** Another important connective is the _disjunction_, or _logical or_,
--     of two propositions: [A \/ B] is true when either [A] or [B] is.
--     This infix notation stands for [or A B], where
--     [or : Prop -> Prop -> Prop]. *)
-- 또 하나의 중요한 연결사는 논리합(‘또는’)이다. 두 명제 중 [A]나 [B] 어느 하나라도 참이면 [A \/ B]가
-- 참이다. 이 중위 표기는 [or A B]를 뜻하고 [or]의 타입은 [or : Prop -> Prop -> Prop]이다.
--
-- (** To use a disjunctive hypothesis in a proof, we proceed by case
--     analysis -- which, as with other data types like [nat], can be done
--     explicitly with [destruct] or implicitly with an [intros]
--     pattern: *)
-- 논리합을 가정으로 사용하려면 경우를 나누어 증명한다. [nat] 같은 자료형에서처럼 [destruct]로 직접
-- 경우를 나누거나 [intros] 패턴 안에서 나눌 수 있다.
--
theorem factor_is_O (n m : Nat) : n = 0 ∨ m = 0 → n * m = 0 := Nat.mul_eq_zero.mpr

-- Lemma factor_is_O:
--   forall n m : nat, n = 0 \/ m = 0 -> n * m = 0.
-- Proof.
--   (* This intro pattern implicitly does case analysis on
--      [n = 0 \/ m = 0]... *)
-- 이 도입 패턴은 [n = 0 \/ m = 0]에 대한 경우 분석까지 함께 수행한다.
--   intros n m [Hn | Hm].
--   - (* Here, [n = 0] *)
-- 이 경우에는 [n = 0]이다.
--     rewrite Hn. reflexivity.
--   - (* Here, [m = 0] *)
-- 이 경우에는 [m = 0]이다.
--     rewrite Hm. rewrite <- mult_n_O.
--     reflexivity.
-- Qed.
--
-- (** We can see in this example that, when we perform case
--     analysis on a disjunction [A \/ B], we must separately discharge
--     two proof obligations, each showing that the conclusion holds
--     under a different assumption -- [A] in the first subgoal and [B]
--     in the second.
-- 예제에서 보듯 [A \/ B]를 경우에 따라 나누면 두 개의 목표를 각각 증명해야 한다. 첫 번째에서는 [A]를
-- 가정하고, 두 번째에서는 [B]를 가정해 같은 결론을 보인다.
--
--     The case analysis pattern [[Hn | Hm]] allows us to name the
--     hypotheses that are generated for the subgoals. *)
-- 경우 분석 패턴 [[Hn | Hm]]으로 각 하위 목표에 새로 도입하는 가정의 이름을 정할 수 있다.
--
-- (** Conversely, to show that a disjunction holds, it suffices to show
--     that one of its sides holds. This can be done via the tactics
--     [left] and [right].  As their names imply, the first one requires
--     proving the left side of the disjunction, while the second
--     requires proving the right side.  Here is a trivial use... *)
-- 반대로 논리합이 참임을 보이려면 어느 한쪽이 참임을 보이면 된다. [left]는 왼쪽 명제를, [right]는
-- 오른쪽 명제를 새 증명 목표로 삼는다. 우선 간단한 예를 보자.
--
theorem or_intro_l (P Q : Prop) : P → P ∨ Q := Or.inl

-- Lemma or_intro_l : forall A B : Prop, A -> A \/ B.
-- Proof.
--   intros A B HA.
--   left.
--   apply HA.
-- Qed.
--
-- (** ... and here is a slightly more interesting example requiring both
--     [left] and [right]: *)
-- 이번에는 [left]와 [right]가 모두 필요한 예다.
--
theorem zero_or_succ (n : Nat) : n = 0 ∨ n = Nat.succ (Nat.pred n) := by
  cases n with
  | zero => exact Or.inl rfl
  | succ n => exact Or.inr rfl

-- Lemma zero_or_succ :
--   forall n : nat, n = 0 \/ n = S (pred n).
-- Proof.
--   (* WORKED IN CLASS *)
--   intros [|n'].
--   - left. reflexivity.
--   - right. reflexivity.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (mult_is_O) *)
-- **** 연습문제: 별 2개, 표준 (mult_is_O)

/-! ## 논리합 -/

/-! ### Exercise: 2 stars, standard (mult_is_O) -/
-- ### 연습문제: 별 2개, 표준 (mult_is_O)

theorem mult_is_O (n m : Nat) : n * m = 0 → n = 0 ∨ m = 0 := by
  sorry

-- Lemma mult_is_O :
--   forall n m, n * m = 0 -> n = 0 \/ m = 0.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (or_commut) *)
-- **** 연습문제: 별 1개, 표준 (or_commut)

/-! ### Exercise: 1 star, standard (or_commut) -/
-- ### 연습문제: 별 1개, 표준 (or_commut)

theorem or_commut (P Q : Prop) : P ∨ Q → Q ∨ P := by
  sorry

-- Theorem or_commut : forall P Q : Prop,
--   P \/ Q  -> Q \/ P.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Falsehood and Negation *)
-- ** 거짓과 부정
--
-- (** Up to this point, we have mostly been concerned with proving
--     "positive" statements -- addition is commutative, appending lists
--     is associative, etc.  We are sometimes also interested in negative
--     results, demonstrating that some proposition is _not_ true. Such
--     statements are expressed with the logical negation operator [~]. *)
-- 지금까지는 덧셈의 교환법칙이나 리스트 이어 붙이기의 결합법칙처럼 어떤 성질이 성립한다는 명제를
-- 주로 증명했다. 때로는 어떤 명제가 참일 수 없음을 보이고 싶다. 이런 주장은 부정 연산자 [~]로
-- 표현한다.
--
-- (** To see how negation works, recall the _principle of explosion_
--     from the [Tactics] chapter, which asserts that, if we assume a
--     contradiction, then any other proposition can be derived.
-- 부정이 어떻게 작동하는지 이해하려면 [Tactics] 장의 폭발 원리를 떠올려 보자. 모순을 가정하면 어떤
-- 명제든 이끌어 낼 수 있다는 원리다.
--
--     Following this intuition, we could define [~ P] ("not [P]") as
--     [forall Q, P -> Q]. *)
-- 이렇게 생각하면 [~ P](‘[P]가 아니다’)를 [forall Q, P -> Q]로 정의할 수 있다.
--
-- (** Rocq actually makes an equivalent but slightly different choice,
--     defining [~ P] as [P -> False], where [False] is a specific
--     un-provable proposition defined in the standard library. *)
-- Rocq가 택한 정의는 이와 동치지만 모양이 조금 다르다. [~ P]는 [P -> False]다. 여기서 [False]는
-- 표준 라이브러리에 정의된, 증명할 수 없는 특정한 명제다.
--
-- Module NotPlayground.
--
def NotPlayground.neg (P : Prop) : Prop := P → False

#check NotPlayground.neg

-- Definition not (P:Prop) := P -> False.
--
-- Check not : Prop -> Prop.
--
-- Notation "~ x" := (not x) : type_scope.
--
-- End NotPlayground.
--
-- (** Since [False] is a contradictory proposition, the principle of
--     explosion also applies to it. If we can get [False] into the context,
--     we can use [destruct] on it to complete any goal: *)
-- [False]는 모순이므로 폭발 원리를 적용할 수 있다. 문맥에 [False]의 증명이 있다면 여기에
-- [destruct]를 적용해 어떤 목표든 마칠 수 있다.
--
theorem ex_falso_quodlibet (P : Prop) (h : False) : P := h.elim

-- Theorem ex_falso_quodlibet : forall (P:Prop),
--   False -> P.
-- Proof.
--   intros P contra.
--   destruct contra.  Qed.
--
-- (** The Latin _ex falso quodlibet_ means, literally, "from falsehood
--     follows whatever you like"; this is another common name for the
--     principle of explosion. *)
-- 라틴어 _ex falso quodlibet_은 문자 그대로 ‘거짓으로부터 원하는 무엇이든 따라 나온다’는 뜻이다.
-- 폭발 원리를 가리키는 또 다른 이름이다.
--
-- (** **** Exercise: 2 stars, standard, optional (not_implies_our_not)
-- **** 연습문제: 별 2개, 표준, 선택 (not_implies_our_not)
--
--     Show that Rocq's definition of negation implies the intuitive one
--     mentioned above.
-- Rocq의 부정 정의로부터 앞에서 제시한 직관적인 정의가 따라 나온다는 것을 보여라.
--
--     Hint: While getting accustomed to Rocq's definition of [not], you might
--     find it helpful to [unfold not] near the beginning of proofs. *)
-- 힌트: Rocq의 [not] 정의가 익숙해질 때까지는 증명 앞부분에서 [unfold not]으로 정의를 펼쳐 보면
-- 도움이 된다.
--

/-! ## 부정 -/

/-! ### Exercise: 2 stars, standard, optional (not_implies_our_not) -/
-- ### 연습문제: 별 2개, 표준, 선택 (not_implies_our_not)

theorem not_implies_our_not (P : Prop) : ¬P → ∀ (Q : Prop), P → Q := by
  sorry

-- Theorem not_implies_our_not : forall (P:Prop),
--   ~ P -> (forall (Q:Prop), P -> Q).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Inequality is a very common form of negated statement, so there is a
--     special notation for it: *)
-- 두 값이 같지 않다는 명제는 자주 쓰는 부정이므로 별도 표기가 있다.
--
-- Notation "x <> y" := (~(x = y)) : type_scope.
--
-- (** For example: *)
-- 예를 들면 다음과 같다.
--
theorem zero_not_one : (0 : Nat) ≠ 1 := by decide

-- Theorem zero_not_one : 0 <> 1.
-- Proof.
--   (** The proposition [0 <> 1] is exactly the same as
--       [~(0 = 1)] -- that is, [not (0 = 1)] -- which unfolds to
--       [(0 = 1) -> False]. (We use [unfold not] explicitly here,
--       to illustrate that point, but generally it can be omitted.) *)
-- [0 <> 1]은 [~(0 = 1)], 즉 [not (0 = 1)]과 같은 명제다. 정의를 펼치면 [(0 = 1) -> False]가 된다.
-- 여기서는 이 점을 보여 주려고 [unfold not]을 명시했지만 보통은 생략해도 된다.
--   unfold not.
--   (** To prove an inequality, we may assume the opposite
--       equality... *)
-- 두 값이 같지 않음을 증명할 때는 우선 같다고 가정한 뒤
--   intros contra.
--   (** ... and deduce a contradiction from it. Here, the
--       equality [O = S O] contradicts the disjointness of
--       constructors [O] and [S], so [discriminate] takes care
--       of it. *)
-- 그 가정에서 모순을 이끌어 낸다. 여기서 [O = S O]는 서로 다른 생성자 [O]와 [S]로 만든 값이 같다는
-- 뜻이므로 [discriminate]로 모순을 보일 수 있다.
--   discriminate contra.
-- Qed.
--
-- (** It takes a little practice to get used to working with negation in Rocq.
--     Even though _you_ may see perfectly well why a claim involving
--     negation holds, it can be a little tricky at first to see how to make
--     Rocq understand it!
-- Rocq에서 부정을 다루는 데는 조금 연습이 필요하다. 왜 참인지 머릿속에 분명한 명제도 처음에는
-- Rocq가 받아들이는 증명으로 어떻게 써야 할지 막막할 수 있다.
--
--     Here are proofs of a few familiar facts to help get you warmed up. *)
-- 익숙한 성질 몇 가지의 증명으로 연습해 보자.
--
theorem not_False : ¬False := fun h => h

-- Theorem not_False :
--   ~ False.
-- Proof.
--   unfold not. intros H. destruct H. Qed.
--
theorem contradiction_implies_anything (P Q : Prop) (h : P ∧ ¬P) : Q := (h.2 h.1).elim

-- Theorem contradiction_implies_anything : forall P Q : Prop,
--   (P /\ ~P) -> Q.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros P Q [HP HNP]. unfold not in HNP.
--   apply HNP in HP. destruct HP.  Qed.
--
theorem double_neg (P : Prop) (h : P) : ¬¬P := fun hn => hn h

-- Theorem double_neg : forall P : Prop,
--   P -> ~~P.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros P H. unfold not. intros G. apply G. apply H.  Qed.
--
-- (** **** Exercise: 2 stars, advanced, optional (double_neg_informal)
-- **** 연습문제: 별 2개, 심화, 선택 (double_neg_informal)
--
--     Write an _informal_ proof of [double_neg]:
-- [double_neg]의 비형식적 증명을 작성하라.
--
--    _Theorem_: [P] implies [~~P], for any proposition [P]. *)
-- 정리: 임의의 명제 [P]에 대해 [P]이면 [~~P]이다.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_double_neg_informal : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, especially useful (contrapositive) *)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (contrapositive)

/-! ### Exercise: 2 stars, standard, especially useful (contrapositive) -/
-- ### 연습문제: 별 2개, 표준, 특히 유용 (contrapositive)

theorem contrapositive (P Q : Prop) : (P → Q) → (¬Q → ¬P) := by
  sorry

-- Theorem contrapositive : forall (P Q : Prop),
--   (P -> Q) -> (~Q -> ~P).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (not_both_true_and_false) *)
-- **** 연습문제: 별 1개, 표준 (not_both_true_and_false)

/-! ### Exercise: 1 star, standard (not_both_true_and_false) -/
-- ### 연습문제: 별 1개, 표준 (not_both_true_and_false)

theorem not_both_true_and_false (P : Prop) : ¬(P ∧ ¬P) := by
  sorry

-- Theorem not_both_true_and_false : forall P : Prop,
--   ~ (P /\ ~P).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, advanced (not_PNP_informal)
-- **** 연습문제: 별 1개, 심화 (not_PNP_informal)
--
--     Write an informal proof (in English) of the proposition [forall P
--     : Prop, ~(P /\ ~P)]. *)
-- [forall P : Prop, ~(P /\ ~P)]의 비형식적 증명을 영어로 작성하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_not_PNP_informal : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (de_morgan_not_or)
-- **** 연습문제: 별 2개, 표준 (de_morgan_not_or)
--
--     _De Morgan's Laws_, named for Augustus De Morgan, describe how
--     negation interacts with conjunction and disjunction.  The
--     following law says that "the negation of a disjunction is the
--     conjunction of the negations." There is a dual law
--     [de_morgan_not_and_not] to which we will return at the end of this
--     chapter. *)
-- 오거스터스 드모르간의 이름을 딴 드모르간 법칙은 부정이 논리곱·논리합과 어떤 관계를 맺는지
-- 나타낸다. 아래 법칙은 ‘논리합의 부정은 각 명제를 부정한 뒤 논리곱으로 묶은 것과 같다’는 뜻이다.
-- 이와 쌍대인 [de_morgan_not_and_not]은 이 장 끝에서 다시 다룬다.

/-! ### Exercise: 1 star, advanced (not_PNP_informal)

### 연습문제: 별 1개, 심화 (not_PNP_informal)
`¬(P ∧ ¬P)`의 비형식 증명을 주석으로 써 본다. -/

/-! ### Exercise: 2 stars, standard (de_morgan_not_or) -/
-- ### 연습문제: 별 2개, 표준 (de_morgan_not_or)

theorem de_morgan_not_or (P Q : Prop) : ¬(P ∨ Q) → ¬P ∧ ¬Q := by
  sorry

-- Theorem de_morgan_not_or : forall (P Q : Prop),
--     ~ (P \/ Q) -> ~P /\ ~Q.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, optional (not_S_inverse_pred)
-- **** 연습문제: 별 1개, 표준, 선택 (not_S_inverse_pred)
--
--     Since we are working with natural numbers, we can disprove that
--     [S] and [pred] are inverses of each other: *)
-- 지금 다루는 수는 자연수이므로 [S]와 [pred]가 서로의 역함수라는 주장을 반박할 수 있다.

/-! ### Exercise: 1 star, standard, optional (not_S_inverse_pred) -/
-- ### 연습문제: 별 1개, 표준, 선택 (not_S_inverse_pred)

theorem not_S_pred_n : ¬(∀ n : Nat, (n - 1) + 1 = n) := by
  sorry

-- Lemma not_S_pred_n : ~(forall n : nat, S (pred n) = n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Since inequality involves a negation, it also requires a little
--     practice to be able to work with it fluently.  Here is one useful
--     trick.
-- 두 값이 같지 않음을 보일 때도 부정을 사용하므로 익숙해지려면 연습이 필요하다. 유용한 방법 하나를
-- 살펴보자.
--
--     If you are trying to prove a goal that is nonsensical (e.g., the
--     goal state is [false = true]), apply [ex_falso_quodlibet] to
--     change the goal to [False].
-- [false = true]처럼 성립할 리 없는 식이 목표로 남으면 [ex_falso_quodlibet]를 적용해 목표를
-- [False]로 바꿔라.
--
--     This makes it easier to use assumptions of the form [~P] that may
--     be available in the context -- in particular, assumptions of the
--     form [x<>y]. *)
-- 그러면 문맥에 있는 [~P] 형태의 가정, 특히 [x<>y] 같은 가정을 이용하기가 쉬워진다.
--
theorem not_true_is_false (b : Bool) (h : b ≠ true) : b = false := by
  cases b <;> simp_all

-- Theorem not_true_is_false : forall b : bool,
--   b <> true -> b = false.
-- Proof.
--   intros b H. destruct b eqn:HE.
--   - (* b = true *)
--     unfold not in H.
--     apply ex_falso_quodlibet.
--     apply H. reflexivity.
--   - (* b = false *)
--     reflexivity.
-- Qed.
--
-- (** Since reasoning with [ex_falso_quodlibet] is quite common, Rocq
--     provides a built-in tactic, [exfalso], for applying it. *)
-- [ex_falso_quodlibet]를 쓰는 추론이 흔해서 Rocq에는 이를 적용하는 내장 전술 [exfalso]가 있다.
--
-- Theorem not_true_is_false' : forall b : bool,
--   b <> true -> b = false.
-- Proof.
--   intros [] H.             (* note implicit [destruct b] here! *)
-- 여기서 [destruct b]까지 암묵적으로 수행한다는 데 주목하라.
--   - (* b = true *)
--     unfold not in H.
--     exfalso.               (* <=== *)
--     apply H. reflexivity.
--   - (* b = false *) reflexivity.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (S_pred_not_zero)
-- **** 연습문제: 별 2개, 표준, 선택 (S_pred_not_zero)
--
--     We can also prove that for non-negative natural numbers
--     the successor function is the inverse of predecessor. *)
-- 음수가 아닌 자연수에 대해 후속자 함수가 선행자 함수의 역방향 연산이 되는 성질도 증명할 수 있다.

/-! ## 동치 -/

theorem S_pred_not_zero (n : Nat) : n ≠ 0 → Nat.succ (Nat.pred n) = n := by sorry

-- Lemma S_pred_not_zero : forall n, n<>0 -> S (pred n) = n.
-- Proof.
--    (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Truth *)
-- ** 참
--
-- (** Besides [False], Rocq's standard library also defines [True], a
--     proposition that is trivially true. To prove it, we use the
--     constant [I : True], which is also defined in the standard
--     library: *)
-- Rocq 표준 라이브러리에는 [False]와 더불어 자명하게 참인 명제 [True]도 있다. 역시 표준
-- 라이브러리에 정의된 상수 [I : True]가 그 증명이다.
--
theorem True_is_true : True := True.intro

-- Lemma True_is_true : True.
-- Proof. apply I. Qed.
--
-- (** Unlike [False], which is used extensively, [True] is used
--     relatively rarely: it is trivial (and therefore uninteresting) to
--     prove as a goal, and it provides no useful information when it
--     appears as a hypothesis. *)
-- 자주 등장하는 [False]와 달리 [True] 자체는 쓸 일이 비교적 드물다. 목표로 나오면 증명이 자명하고,
-- 가정에 있어도 쓸 만한 정보를 주지 않기 때문이다.
--
-- (** However, [True] can be quite useful when defining complex [Prop]s using
--     conditionals or as a parameter to higher-order [Prop]s. We'll come back
--     to this later.
-- 하지만 조건에 따라 복잡한 [Prop]을 정의하거나 고차 [Prop]에 인자를 넘길 때는 [True]가 유용하다.
-- 뒤에서 다시 살펴보자.
--
--     For now, let's take a look at how we can use [True] and [False] to
--     achieve an effect similar to that of the [discriminate] tactic, without
--     literally using [discriminate]. *)
-- 지금은 [True]와 [False]로 [discriminate] 전술과 비슷한 효과를 내는 방법을 살펴보자. 이번에는
-- [discriminate] 자체를 쓰지 않는다.
--
-- (** Pattern-matching lets us do different things for different
--     constructors.  If the result of applying two different
--     constructors were hypothetically equal, then we could use [match]
--     to convert an unprovable statement (like [False]) to one that is
--     provable (like [True]). *)
-- 패턴 매칭을 쓰면 어떤 생성자로 만든 값인지에 따라 다른 결과를 낼 수 있다. 서로 다른 생성자로
-- 만든 두 값이 같다고 가정하면, 한쪽에는 [False]처럼 증명할 수 없는 명제를, 다른 쪽에는 [True]처럼
-- 증명할 수 있는 명제를 대응시키는 [match]를 써서 둘을 서로 바꿀 수 있게 된다.
--
def discFn : Nat → Prop
  | 0 => True
  | _+1 => False

-- Definition disc_fn (n: nat) : Prop :=
--   match n with
--   | O => True
--   | S _ => False
--   end.
--
theorem disc_example (n : Nat) : (0 : Nat) ≠ Nat.succ n := by intro h; cases h

-- Theorem disc_example : forall n, ~ (O = S n).
-- Proof.
--   intros n contra.
--   assert (H : disc_fn O). { simpl. apply I. }
--   rewrite contra in H. simpl in H. apply H.
-- Qed.
--
-- (** To generalize this to other constructors, we simply have to provide an
--     appropriate variant of [disc_fn]. To generalize it to other
--     conclusions, we can use [exfalso] to replace them with [False].
-- 다른 생성자에 이 방법을 쓰려면 [disc_fn]만 알맞게 바꾸면 된다. 다른 결론을 증명할 때는 [exfalso]를
-- 써서 목표를 [False]로 바꾸면 된다.
--
--     The built-in [discriminate] tactic takes care of all this for us. *)
-- 내장 전술 [discriminate]가 이 과정을 대신해 준다.
--
-- (** **** Exercise: 2 stars, advanced, optional (nil_is_not_cons) *)
-- **** 연습문제: 별 2개, 심화, 선택 (nil_is_not_cons)
--
-- (** Use the same technique as above to show that [nil <> x :: xs].
--     Do not use the [discriminate] tactic. *)
-- 위와 같은 기법으로 [nil <> x :: xs]를 보여라. [discriminate] 전술은 쓰지 마라.
--

theorem nil_is_not_cons {α : Type} (x : α) (xs : List α) : [] ≠ x :: xs := by sorry

-- Theorem nil_is_not_cons : forall X (x : X) (xs : list X), ~ (nil = x :: xs).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Logical Equivalence *)
-- ** 논리적 동치
#print Iff

-- Print "<->".
-- (** The handy "if and only if" connective, which asserts that two
--     propositions have the same truth value, is simply the conjunction
--     of two implications.
-- 두 명제의 진릿값이 같다는 뜻의 ‘필요충분조건’ 연결사는 두 방향의 함의를 논리곱으로 묶은 것이다.
--
--       Print "<->".
-- *)
-- (* ===>
--      Notation "A <-> B" := (iff A B)
--
--      iff = fun A B : Prop => (A -> B) /\ (B -> A)
--          : Prop -> Prop -> Prop
--
--      Arguments iff (A B)%type_scope  *)
--
theorem iff_sym (P Q : Prop) : (P ↔ Q) → (Q ↔ P) := Iff.symm

-- Theorem iff_sym : forall P Q : Prop,
--   (P <-> Q) -> (Q <-> P).
-- Proof.
--   (* WORKED IN CLASS *)
--   intros P Q [HAB HBA].
--   split.
--   - (* -> *) apply HBA.
--   - (* <- *) apply HAB.  Qed.
--
theorem not_true_iff_false (b : Bool) : b ≠ true ↔ b = false := by
  cases b <;> decide

-- Lemma not_true_iff_false : forall b,
--   b <> true <-> b = false.
-- Proof.
--   intros b. split.
--   - (* -> *) apply not_true_is_false.
--   - (* <- *)
--     intros H. rewrite H. intros H'. discriminate H'.
-- Qed.
--
-- (** We can also use [apply] with an [<->] in either direction,
--     without explicitly thinking about the fact that it is really an
--     [and] underneath. *)
-- [<->]에도 양방향으로 [apply]를 쓸 수 있다. 내부 정의가 [and]라는 사실을 매번 의식할 필요는 없다.
--
theorem apply_iff_example1 (P Q R : Prop) (h : P ↔ Q) (f : Q → R) : P → R := f ∘ h.mp

-- Lemma apply_iff_example1:
--   forall P Q R : Prop, (P <-> Q) -> (Q -> R) -> (P -> R).
-- Proof.
--   intros P Q R Hiff H HP. apply H. apply Hiff (* P -> Q *). apply HP.
-- Qed.
--
theorem apply_iff_example2 (P Q R : Prop) (h : P ↔ Q) (f : P → R) : Q → R := f ∘ h.mpr

-- Lemma apply_iff_example2:
--   forall P Q R : Prop, (P <-> Q) -> (P -> R) -> (Q -> R).
-- Proof.
--   intros P Q R Hiff H HQ. apply H. apply Hiff (* Q -> P *). apply HQ.
-- Qed.
--
-- (** **** Exercise: 1 star, standard, optional (iff_properties)
-- **** 연습문제: 별 1개, 표준, 선택 (iff_properties)
--
--     Using the above proof that [<->] is symmetric ([iff_sym]) as
--     a guide, prove that it is also reflexive and transitive. *)
-- 위에서 [<->]의 대칭성을 증명한 [iff_sym]을 참고해 반사성과 추이성도 증명하라.
--

/-! ### Exercise: 1 star, standard, optional (iff_properties) -/
-- ### 연습문제: 별 1개, 표준, 선택 (iff_properties)

theorem iff_refl (P : Prop) : P ↔ P := by
  sorry

-- Theorem iff_refl : forall P : Prop,
--   P <-> P.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem iff_trans (P Q R : Prop) : (P ↔ Q) → (Q ↔ R) → (P ↔ R) := by
  sorry

-- Theorem iff_trans : forall P Q R : Prop,
--   (P <-> Q) -> (Q <-> R) -> (P <-> R).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (or_distributes_over_and) *)
-- **** 연습문제: 별 3개, 표준 (or_distributes_over_and)

/-! ### Exercise: 3 stars, standard (or_distributes_over_and) -/
-- ### 연습문제: 별 3개, 표준 (or_distributes_over_and)

theorem or_distributes_over_and (P Q R : Prop) : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by
  sorry

-- Theorem or_distributes_over_and : forall P Q R : Prop,
--   P \/ (Q /\ R) <-> (P \/ Q) /\ (P \/ R).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Setoids and Logical Equivalence *)
-- ** 세토이드와 논리적 동치
--
-- (** Some of Rocq's tactics treat [iff] statements specially, avoiding some
--     low-level proof-state manipulation.  In particular, [rewrite] and
--     [reflexivity] can be used with [iff] statements, not just equalities.
--     To enable this behavior, we have to import the Rocq library that
--     supports it: *)
-- Rocq의 몇몇 전술은 [iff]를 별도로 처리하므로 증명 상태를 일일이 조작할 필요가 없다. 특히
-- [rewrite]와 [reflexivity]는 등식뿐 아니라 [iff] 명제에도 적용할 수 있다. 이 기능을 쓰려면 다음
-- Rocq 라이브러리를 불러와야 한다.
-- From Stdlib Require Import Setoids.Setoid.
--
-- (** A "setoid" is a set equipped with an equivalence relation -- that
--     is, a relation that is reflexive, symmetric, and transitive.  When two
--     elements of a set are equivalent according to the relation, [rewrite]
--     can be used to replace one by the other.
-- 세토이드(setoid)는 반사성, 대칭성, 추이성을 갖는 동치 관계가 주어진 집합이다. 두 원소가 그
-- 관계에서 동치라면 [rewrite]로 한쪽을 다른 쪽으로 바꿔 쓸 수 있다.
--
--     We've seen this already with the equality relation [=] in Rocq: when
--     [x = y], we can use [rewrite] to replace [x] with [y] or vice-versa.
-- Rocq의 등호 [=]에서도 같은 원리를 보았다. [x = y]이면 [rewrite]로 [x]를 [y]로 바꾸거나 반대
-- 방향으로 바꿀 수 있다.
--
--     Similarly, the logical equivalence relation [<->] is reflexive,
--     symmetric, and transitive, so we can use it to replace one part of a
--     proposition with another: if [P <-> Q], then we can use [rewrite] to
--     replace [P] with [Q], or vice-versa. *)
-- 논리적 동치 관계 [<->]도 반사적이고 대칭적이며 추이적이다. 따라서 [P <-> Q]이면 [rewrite]로 명제
-- 안의 [P]를 [Q]로 바꾸거나 반대로 바꿀 수 있다.
--
-- (** Here is a simple example demonstrating how these tactics work with
--     [iff].
-- 이 전술들이 [iff]에서 어떻게 동작하는지 간단한 예를 보자.
--
--     First, let's prove a couple of basic iff equivalences. (For these
--     proofs we are not using setoids yet.) *)
-- 우선 기본적인 논리적 동치 두 개를 증명하자. 이 두 증명에서는 아직 세토이드를 사용하지 않는다.
--
theorem mul_eq_0 (n m : Nat) : n*m = 0 ↔ n = 0 ∨ m = 0 := Nat.mul_eq_zero

-- Lemma mul_eq_0 : forall n m, n * m = 0 <-> n = 0 \/ m = 0.
-- Proof.
--   split.
--   - apply mult_is_O.
--   - apply factor_is_O.
-- Qed.
--
theorem or_assoc (P Q R : Prop) : (P ∨ Q ∨ R) ↔ ((P ∨ Q) ∨ R) := _root_.or_assoc.symm

-- Theorem or_assoc :
--   forall P Q R : Prop, P \/ (Q \/ R) <-> (P \/ Q) \/ R.
-- Proof.
--   intros P Q R. split.
--   - intros [H | [H | H]].
--     + left. left. apply H.
--     + left. right. apply H.
--     + right. apply H.
--   - intros [[H | H] | H].
--     + left. apply H.
--     + right. left. apply H.
--     + right. right. apply H.
-- Qed.
--
-- (** We can now use these facts with [rewrite] and [reflexivity] to
--     prove a ternary version of the [mult_eq_0] fact above _without_
--     splitting the top-level iff: *)
-- 이제 이 성질들과 [rewrite], [reflexivity]를 사용하면 바깥쪽 동치를 두 방향으로 나누지 않고도
-- 앞의 [mult_eq_0]를 세 인자의 곱에 대해 증명할 수 있다.
--
theorem mul_eq_0_ternary (n m p : Nat) : n*m*p = 0 ↔ n = 0 ∨ m = 0 ∨ p = 0 := by
  rw [mul_eq_0, mul_eq_0, _root_.or_assoc]

-- Lemma mul_eq_0_ternary :
--   forall n m p, n * m * p = 0 <-> n = 0 \/ m = 0 \/ p = 0.
-- Proof.
--   intros n m p.
--   rewrite mul_eq_0. rewrite mul_eq_0. rewrite or_assoc.
--   reflexivity.
-- Qed.
--
-- (* ================================================================= *)
-- (** ** Existential Quantification *)
-- ** 존재 양화
--
-- (** Another fundamental logical connective is _existential
--     quantification_. To say that there is some [x] of type [T] such
--     that some property [P] holds of [x], we write [exists x : T, P].
--     As with [forall], the type annotation [: T] can be omitted if Rocq
--     is able to infer from the context what the type of [x] should be. *)
-- 또 하나의 기본 논리 표현은 존재 한정이다. 타입 [T]의 어떤 [x]가 성질 [P]를 만족한다는 명제를
-- [exists x : T, P]라고 쓴다. [forall]에서와 마찬가지로 문맥에서 [x]의 타입을 추론할 수 있으면
-- 타입 표기 [: T]는 생략해도 된다.
--
-- (** To prove a statement of the form [exists x, P], we must show that [P]
--     holds for some specific choice for [x], known as the _witness_ of the
--     existential.  This is done in two steps: First, we explicitly tell Rocq
--     which witness [t] we have in mind by invoking the tactic [exists t].
--     Then we prove that [P] holds after all occurrences of [x] are replaced
--     by [t]. *)
-- [exists x, P]를 증명하려면 어떤 구체적인 [x]에 대해 [P]가 성립함을 보여야 한다. 이 값을 존재
-- 명제의 증인(witness)이라고 한다. 먼저 [exists t] 전술로 증인 [t]를 지정한 뒤, [P]에서 [x]를 모두
-- [t]로 바꾼 명제를 증명한다.
--
def Even (x : Nat) : Prop := ∃ n, x = double n

-- Definition Even x := exists n : nat, x = double n.
#check Even

-- Check Even : nat -> Prop.
--
theorem four_is_Even : Even 4 := ⟨2, rfl⟩

-- Lemma four_is_Even : Even 4.
-- Proof.
--   unfold Even. exists 2. reflexivity.
-- Qed.
--
-- (** Conversely, if we have an existential hypothesis [exists x, P] in
--     the context, we can destruct it to obtain a witness [x] and a
--     hypothesis stating that [P] holds of [x]. *)
-- 반대로 문맥에 [exists x, P]라는 가정이 있다면 이를 분해해 증인 [x]와 그 [x]에 대해 [P]가
-- 성립한다는 가정을 얻을 수 있다.
--
theorem exists_example_2 (n : Nat) (h : ∃ m : Nat, n = 4 + m) : ∃ o : Nat, n = 2 + o := by
  obtain ⟨m, rfl⟩ := h
  exact ⟨2 + m, by omega⟩

-- Theorem exists_example_2 : forall n,
--   (exists m, n = 4 + m) ->
--   (exists o, n = 2 + o).
-- Proof.
--   (* WORKED IN CLASS *)
--   intros n [m Hm]. (* note the implicit [destruct] here *)
-- 여기서도 암묵적으로 [destruct]가 적용된다.
--   exists (2 + m).
--   apply Hm.  Qed.
--
-- (** **** Exercise: 1 star, standard, especially useful (dist_not_exists)
-- **** 연습문제: 별 1개, 표준, 특히 유용 (dist_not_exists)
--
--     Prove that "[P] holds for all [x]" implies "there is no [x] for
--     which [P] does not hold."  (Hint: [destruct H as [x E]] works on
--     existential assumptions!)  *)
-- “모든 [x]에 대해 [P]가 성립한다”에서 “[P]가 성립하지 않는 [x]는 없다”가 따라옴을 증명하라. 힌트:
-- 존재 명제인 가정에는 [destruct H as [x E]]를 적용할 수 있다.
--

/-! ## 존재 양화 -/

/-! ### Exercise: 1 star, standard, especially useful (dist_not_exists) -/
-- ### 연습문제: 별 1개, 표준, 특히 유용 (dist_not_exists)

theorem dist_not_exists {α : Type} (P : α → Prop) : (∀ x, P x) → ¬(∃ x, ¬P x) := by
  sorry

-- Theorem dist_not_exists : forall (X:Type) (P : X -> Prop),
--   (forall x, P x) -> ~ (exists x, ~ P x).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (dist_exists_or)
-- **** 연습문제: 별 2개, 표준 (dist_exists_or)
--
--     Prove that existential quantification distributes over
--     disjunction. *)
-- 존재 한정이 논리합에 대해 분배된다는 것을 증명하라.
--

/-! ### Exercise: 2 stars, standard (dist_exists_or) -/
-- ### 연습문제: 별 2개, 표준 (dist_exists_or)

theorem dist_exists_or {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x) := by
  sorry

-- Theorem dist_exists_or : forall (X:Type) (P Q : X -> Prop),
--   (exists x, P x \/ Q x) <-> (exists x, P x) \/ (exists x, Q x).
-- Proof.
--    (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (leb_plus_exists) *)
-- **** 연습문제: 별 3개, 표준, 선택 (leb_plus_exists)

/-! ### Exercise: 3 stars, standard, optional (leb_plus_exists) -/
-- ### 연습문제: 별 3개, 표준, 선택 (leb_plus_exists)

theorem leb_plus_exists (n m : Nat) : leb n m = true → ∃ x, m = n + x := by
  sorry

-- Theorem leb_plus_exists : forall n m, n <=? m = true -> exists x, m = n+x.
-- Proof.
-- (* FILL IN HERE *) Admitted.
--

theorem plus_exists_leb (n m : Nat) : (∃ x, m = n + x) → leb n m = true := by
  sorry

-- Theorem plus_exists_leb : forall n m, (exists x, m = n+x) -> n <=? m = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Recap -- Logical connectives in Rocq *)
-- * 돌아보기: Rocq의 논리 연결사
--
-- (** Here is a summary of the logical connectives in Rocq: *)
-- 지금까지 살펴본 Rocq 논리 연결사를 정리하면 다음과 같다.
--
-- (** **** Basic connectives:
-- **** 기본 연결사
--        - [and : Prop -> Prop -> Prop] (conjunction):
-- - [and : Prop -> Prop -> Prop] (논리곱)
--          - introduced with the [split] tactic
-- - 도입할 때는 [split]을 쓴다.
--          - eliminated with [destruct H as [H1 H2]]
-- - 제거할 때는 [destruct H as [H1 H2]]를 쓴다.
--        - [or : Prop -> Prop -> Prop] (disjunction):
-- - [or : Prop -> Prop -> Prop] (논리합)
--          - introduced with [left] and [right] tactics
-- - 도입할 때는 [left]나 [right]를 쓴다.
--          - eliminated with [destruct H as [H1 | H2]]
-- - 제거할 때는 [destruct H as [H1 | H2]]를 쓴다.
--        - [False : Prop]
--          - eliminated with [destruct H as []]
-- - 제거할 때는 [destruct H as []]를 쓴다.
--        - [True : Prop]
--          - introduced with [apply I], but not as useful
-- - [apply I]로 도입할 수 있지만 활용할 곳은 많지 않다.
--        - [ex : forall A:Type, (A -> Prop) -> Prop] (existential)
-- - [ex : forall A:Type, (A -> Prop) -> Prop] (존재 한정)
--          - introduced with [exists w]
-- - 도입할 때는 [exists w]를 쓴다.
--          - eliminated with [destruct H as [x H]]
-- - 제거할 때는 [destruct H as [x H]]를 쓴다.
-- *)
-- (** **** Derived connectives:
-- **** 기본 연결사에서 유도한 연결사
--        - [not : Prop -> Prop] (negation):
-- - [not : Prop -> Prop] (부정)
--          - [not P] defined as [P -> False]
-- - [not P]는 [P -> False]로 정의한다.
--        - [iff : Prop -> Prop -> Prop] (logical equivalence):
-- - [iff : Prop -> Prop -> Prop] (논리적 동치)
--          - [iff P Q] defined as [(P -> Q) /\ (Q -> P)]
-- - [iff P Q]는 [(P -> Q) /\ (Q -> P)]로 정의한다.
--
--     **** Fundamental connectives we've been using since the beginning:
-- **** 처음부터 사용해 온 기본 연결사
--        - equality ([e1 = e2])
-- - 등식 ([e1 = e2])
--        - implication ([P -> Q])
-- - 함의 ([P -> Q])
--        - universal quantification ([forall x, P]) *)
-- - 전칭 한정 ([forall x, P])
--
-- (* ################################################################# *)
-- (** * Programming with Propositions *)
-- * 명제로 프로그래밍하기
--
-- (** The logical connectives that we have seen provide a rich
--     vocabulary for defining complex propositions from simpler ones.
--     To illustrate, let's look at how to express the claim that an
--     element [x] occurs in a list [l].  Notice that this property has a
--     simple recursive structure:
-- 지금까지 본 논리 연결사들을 조합하면 간단한 명제로 더 복잡한 명제를 정의할 수 있다. 예를 들어
-- 원소 [x]가 리스트 [l]에 들어 있다는 주장을 표현해 보자. 이 성질은 다음처럼 간단한 재귀 구조를
-- 갖는다.
--
--        - If [l] is the empty list, then [x] cannot occur in it, so the
--          property "[x] appears in [l]" is simply false.
-- - [l]이 빈 리스트라면 [x]가 들어 있을 수 없다. 따라서 “[x]가 [l]에 들어 있다”는 거짓이다.
--
--        - Otherwise, [l] has the form [x' :: l'].  In this case, [x]
--          occurs in [l] if it is equal to [x'] or it occurs in [l']. *)
-- - 그렇지 않으면 [l]은 [x' :: l']의 형태다. [x]가 첫 원소 [x']와 같거나 나머지 리스트 [l']에 들어
-- 있으면 [l]에 들어 있다.
--
-- (** We can translate this directly into a straightforward recursive
--     function taking an element and a list and returning... a proposition! *)
-- 그대로 재귀 함수를 쓰면 된다. 원소와 리스트를 받아 반환하는 것은 바로 명제다.
--

/-! ## 명제로 프로그래밍하기 -/

def In {α : Type} (x : α) : List α → Prop
  | [] => False
  | x' :: l' => x' = x ∨ In x l'

-- Fixpoint In {A : Type} (x : A) (l : list A) : Prop :=
--   match l with
--   | [] => False
--   | x' :: l' => x' = x \/ In x l'
--   end.
--
-- (** When [In] is applied to a concrete list, it expands into a
--     concrete sequence of nested disjunctions. *)
-- 구체적인 리스트에 [In]을 적용해 펼치면 각 원소에 관한 논리합이 중첩된 식이 나온다.
--
theorem In_example_1 : In 4 [1,2,3,4,5] :=
  Or.inr (Or.inr (Or.inr (Or.inl rfl)))

-- Example In_example_1 : In 4 [1; 2; 3; 4; 5].
-- Proof.
--   (* WORKED IN CLASS *)
--   simpl. right. right. right. left. reflexivity.
-- Qed.
--
theorem In_example_2 (n : Nat) (h : In n [2,4]) : Even n := by
  change 2 = n ∨ 4 = n ∨ False at h
  rcases h with h | h | h
  · exact ⟨1, h.symm⟩
  · exact ⟨2, h.symm⟩
  · exact h.elim

-- Example In_example_2 :
--   forall n, In n [2; 4] -> Even n.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros n H. unfold Even. simpl in H.
--   destruct H as [H | [H | []]].
--   - rewrite <- H. exists 1. reflexivity.
--   - rewrite <- H. exists 2. reflexivity.
-- Qed.
-- (** (Notice the use of the empty pattern to discharge the last case
--     _en passant_.) *)
-- 빈 패턴을 써서 마지막 경우까지 그 자리에서 마치는 방법에 주목하라.
--
-- (** We can also reason about more generic statements involving [In]. *)
-- [In]이 포함된 일반적인 명제도 증명할 수 있다.
--
theorem In_map {α β : Type} (f : α → β) (l : List α) (x : α) :
    In x l → In (f x) (map f l) := by
  induction l with
  | nil => exact False.elim
  | cons y ys ih =>
    intro h
    cases h with
    | inl h => exact Or.inl (congrArg f h)
    | inr h => exact Or.inr (ih h)

-- Theorem In_map :
--   forall (A B : Type) (f : A -> B) (l : list A) (x : A),
--          In x l ->
--          In (f x) (map f l).
-- Proof.
--   intros A B f l x H.
--   induction l as [|x' l' IHl'].
--   - (* l = nil, contradiction *)
--     simpl. simpl in H. destruct H as [].
--   - (* l = x' :: l' *)
--     simpl. simpl in H. destruct H as [H | H].
--     + rewrite H. left. reflexivity.
--     + right. apply IHl'. apply H.
-- Qed.
--
-- (** (Note here how [In] starts out applied to a variable and only
--     gets expanded when we do case analysis on this variable.) *)
-- 여기서는 처음에 [In]이 변수에 적용되어 있다. 그 변수에 대해 경우를 나누어 형태가 드러나야 [In]의
-- 정의도 펼쳐진다.
--
-- (** This way of defining propositions recursively is very convenient in
--     some cases, less so in others.  In particular, it is subject to Rocq's
--     usual restrictions regarding definitions of recursive functions,
--     e.g., the requirement that they be "obviously terminating."
-- 이렇게 재귀적으로 명제를 정의하는 방법은 경우에 따라 편리하지만 늘 그런 것은 아니다. 다른 재귀
-- 함수와 마찬가지로 Rocq의 제약을 받는다. 예를 들어 정의만 보고도 재귀 호출이 종료됨을 알 수
-- 있어야 한다.
--
--     In the next chapter, we will see how to define propositions
--     _inductively_ -- a different technique with its own strengths and
--     limitations. *)
-- 다음 장에서는 명제를 귀납적으로 정의하는 방법을 살펴본다. 이 방법에도 나름의 강점과 한계가 있다.
--
-- (** **** Exercise: 2 stars, standard (In_map_iff) *)
-- **** 연습문제: 별 2개, 표준 (In_map_iff)

/-! ### Exercise: 3 stars, standard (In_map_iff) -/
-- ### 연습문제: 별 3개, 표준 (In_map_iff)

theorem In_map_iff {α β : Type} (f : α → β) (l : List α) (y : β) :
    In y (map f l) ↔ ∃ x, f x = y ∧ In x l := by
  sorry

-- Theorem In_map_iff :
--   forall (A B : Type) (f : A -> B) (l : list A) (y : B),
--          In y (map f l) <->
--          exists x, f x = y /\ In x l.
-- Proof.
--   intros A B f l y. split.
--   - induction l as [|x l' IHl'].
--     (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (In_app_iff) *)
-- **** 연습문제: 별 2개, 표준 (In_app_iff)

/-! ### Exercise: 2 stars, standard (In_app_iff) -/
-- ### 연습문제: 별 2개, 표준 (In_app_iff)

theorem In_app_iff {α : Type} (l l' : List α) (a : α) :
    In a (app l l') ↔ In a l ∨ In a l' := by
  sorry

-- Theorem In_app_iff : forall A l l' (a:A),
--   In a (l++l') <-> In a l \/ In a l'.
-- Proof.
--   intros A l. induction l as [|a' l' IH].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, especially useful (All)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (All)
--
--     We noted above that functions returning propositions can be seen as
--     _properties_ of their arguments. For instance, if [P] has type
--     [nat -> Prop], then [P n] says that property [P] holds of [n].
-- 명제를 반환하는 함수는 인자의 성질로 볼 수 있다고 했다. 예를 들어 [P]의 타입이 [nat -> Prop]이면
-- [P n]은 [n]이 성질 [P]를 만족한다는 뜻이다.
--
--     Drawing inspiration from [In], write a recursive function [All]
--     stating that some property [P] holds of all elements of a list
--     [l]. To make sure your definition is correct, prove the [All_In]
--     lemma below.  (Of course, your definition should _not_ just
--     restate the left-hand side of [All_In].) *)
-- [In]을 참고해 리스트 [l]의 모든 원소가 성질 [P]를 만족한다는 뜻의 재귀 함수 [All]을 작성하라.
-- 정의가 맞는지 확인하기 위해 아래의 [All_In]을 증명하라. [All_In]의 왼쪽 식을 그대로 옮겨 [All]을
-- 정의해서는 안 된다.
--

/-! ### Exercise: 3 stars, standard, especially useful (All) -/
-- ### 연습문제: 별 3개, 표준, 특히 유용 (All)

def All {α : Type} (P : α → Prop) (l : List α) : Prop := sorry

-- Fixpoint All {T : Type} (P : T -> Prop) (l : list T) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

theorem All_In {α : Type} (P : α → Prop) (l : List α) :
    (∀ x, In x l → P x) ↔ All P l := by
  sorry

-- Theorem All_In :
--   forall T (P : T -> Prop) (l : list T),
--     (forall x, In x l -> P x) <->
--     All P l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (combine_odd_even)
-- **** 연습문제: 별 2개, 표준, 선택 (combine_odd_even)
--
--     Complete the definition of [combine_odd_even] below.  It takes as
--     arguments two properties of numbers, [Podd] and [Peven], and it should
--     return a property [P] such that [P n] is equivalent to [Podd n] when
--     [n] is [odd] and equivalent to [Peven n] otherwise. *)
-- 아래 [combine_odd_even]의 정의를 완성하라. 수의 성질 [Podd]와 [Peven]을 받아 새로운 성질 [P]를
-- 돌려준다. [n]이 [odd]이면 [P n]은 [Podd n]과 동치이고, 그렇지 않으면 [Peven n]과 동치여야 한다.
--

/-! ### Exercise: 2 stars, standard, optional (combine_odd_even) -/
-- ### 연습문제: 별 2개, 표준, 선택 (combine_odd_even)

def combineOddEven (Podd Peven : Nat → Prop) : Nat → Prop := sorry

-- Definition combine_odd_even (Podd Peven : nat -> Prop) : nat -> Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** To test your definition, prove the following facts: *)
-- 다음 성질을 증명해 정의를 확인하라.
--

theorem combine_odd_even_intro (Podd Peven : Nat → Prop) (n : Nat) :
    (odd n = true → Podd n) → (odd n = false → Peven n) → combineOddEven Podd Peven n := by
  sorry

-- Theorem combine_odd_even_intro :
--   forall (Podd Peven : nat -> Prop) (n : nat),
--     (odd n = true -> Podd n) ->
--     (odd n = false -> Peven n) ->
--     combine_odd_even Podd Peven n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem combine_odd_even_elim_odd (Podd Peven : Nat → Prop) (n : Nat) :
    combineOddEven Podd Peven n → odd n = true → Podd n := by
  sorry

-- Theorem combine_odd_even_elim_odd :
--   forall (Podd Peven : nat -> Prop) (n : nat),
--     combine_odd_even Podd Peven n ->
--     odd n = true ->
--     Podd n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

theorem combine_odd_even_elim_even (Podd Peven : Nat → Prop) (n : Nat) :
    combineOddEven Podd Peven n → odd n = false → Peven n := by
  sorry

-- Theorem combine_odd_even_elim_even :
--   forall (Podd Peven : nat -> Prop) (n : nat),
--     combine_odd_even Podd Peven n ->
--     odd n = false ->
--     Peven n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Applying Theorems to Arguments *)
-- * 정리에 인수 적용하기
--
-- (** One feature that distinguishes Rocq from some other popular proof
--     assistants (e.g., ACL2 and Isabelle) is that it treats _proofs_ as
--     first-class objects.
-- Rocq가 ACL2나 Isabelle 같은 다른 증명 보조기와 구별되는 특징 중 하나는 증명을 일급 객체로
-- 다룬다는 점이다.
--
--     There is a great deal to be said about this, but it is not necessary to
--     understand it all in order to use Rocq.  This section gives just a
--     taste, leaving a deeper exploration for the optional chapters
--     [ProofObjects] and [IndPrinciples]. *)
-- 이 주제에는 할 이야기가 많지만 Rocq를 사용하는 데 전부 알 필요는 없다. 여기서는 간단히 맛보고,
-- 더 깊은 내용은 선택 장인 [ProofObjects]와 [IndPrinciples]에서 다룬다.
--
-- (** We have seen that we can use [Check] to ask Rocq to check whether
--     an expression has a given type: *)
-- 어떤 식이 특정 타입을 갖는지 [Check]로 Rocq에 확인할 수 있다는 것을 이미 보았다.
--
#check Nat.add

-- Check plus : nat -> nat -> nat.
#check @LF.Poly.rev

-- Check @rev : forall X, list X -> list X.
--
-- (** We can also use it to check what theorem a particular identifier
--     refers to: *)
-- 같은 명령으로 특정 식별자가 어떤 정리를 가리키는지도 확인할 수 있다.
--
#check Nat.add_comm
#check LF.Basics.plus_id_example

-- Check add_comm        : forall n m : nat, n + m = m + n.
-- Check plus_id_example : forall n m : nat, n = m -> n + n = m + m.
--
-- (** Rocq checks the _statements_ of the [add_comm] and
--     [plus_id_example] theorems in the same way that it checks the
--     _type_ of any term (e.g., plus). If we leave off the colon and
--     type, Rocq will print these types for us.
-- Rocq가 [add_comm]과 [plus_id_example]의 명제를 확인하는 방식은 일반 항(예를 들어 plus)의 타입을
-- 확인하는 방식과 같다. 콜론과 타입을 생략하면 Rocq가 해당 타입을 출력한다.
--
--     Why? *)
-- 왜 그럴까?
--
-- (** The reason is that the identifier [add_comm] actually refers to a
--     _proof object_ -- a logical derivation establishing the truth of the
--     statement [forall n m : nat, n + m = m + n].  The type of this object
--     is the proposition that it is a proof of.
-- [add_comm]이 실제로 가리키는 것은 증명 객체, 즉 [forall n m : nat, n + m = m + n]이 참임을
-- 보이는 논리적 유도이기 때문이다. 증명 객체의 타입은 그 객체가 증명하는 명제다.
--
--     The type of an ordinary function tells us what we can do with it.
-- 일반 함수의 타입을 보면 그 함수를 어떻게 사용할 수 있는지 알 수 있다.
--        - If we have a term of type [nat -> nat -> nat], we can give it two
--          [nat]s as arguments and get a [nat] back.
-- - 타입이 [nat -> nat -> nat]인 항에는 [nat] 두 개를 인자로 주고 [nat] 하나를 돌려받을 수 있다.
--
--     Similarly, the statement of a theorem tells us what we can use that
-- 마찬가지로 정리의 명제를 보면 그 정리를 어떻게 활용할 수 있는지 알 수 있다.
--     theorem for.
--        - If we have a term of type [forall n m, n = m -> n + n = m + m] and we
--          provide it two numbers [n] and [m] and a third "argument" of type
--          [n = m], we get back a proof object of type [n + n = m + m]. *)
-- - 타입이 [forall n m, n = m -> n + n = m + m]인 항에 두 수 [n], [m]과 타입이 [n = m]인 세 번째
-- ‘인자’를 주면 타입이 [n + n = m + m]인 증명 객체가 돌아온다.
--
-- (** Operationally, this analogy goes even further: by applying a
--     theorem as if it were a function, i.e., applying it to values and
--     hypotheses with matching types, we can specialize its result
--     without having to resort to intermediate assertions.  For example,
--     suppose we wanted to prove the following result: *)
-- 이 비유는 실제 사용 방식에도 그대로 적용된다. 정리를 함수처럼 타입이 맞는 값과 가정에 적용하면
-- 중간 명제를 따로 선언하지 않고도 원하는 경우의 결과를 얻을 수 있다. 예를 들어 다음 명제를
-- 증명한다고 하자.
--
theorem add_comm3 (x y z : Nat) : x + (y + z) = (z + y) + x := by omega

-- Lemma add_comm3 :
--   forall x y z, x + (y + z) = (z + y) + x.
--
-- (** It appears at first sight that we ought to be able to prove this by
--     rewriting with [add_comm] twice to make the two sides match.  The
--     problem is that the second [rewrite] will undo the effect of the
--     first. *)
-- 얼핏 보면 [add_comm]으로 두 번 재작성해 양변을 일치시키면 될 것 같다. 하지만 두 번째 [rewrite]가
-- 첫 번째 재작성을 되돌려 버린다.
--
-- Proof.
--   intros x y z.
--   rewrite add_comm.
--   rewrite add_comm.
--   (* We are back where we started... *)
-- 결국 처음 상태로 돌아왔다.
-- Abort.
--
-- (** We encountered similar issues back in [Induction], and we saw
--     one way to work around them by using [assert] to derive a specialized
--     version of [add_comm] that can be used to rewrite exactly where we
--     want. *)
-- [Induction]에서도 비슷한 상황을 보았다. 그때는 [assert]로 [add_comm]을 원하는 경우에 한정한
-- 정리를 만들어 정확히 필요한 위치에만 재작성을 적용했다.
--
theorem add_comm3_take2 (x y z : Nat) : x + (y + z) = (z + y) + x := by
  rw [Nat.add_comm x, Nat.add_comm y z]

-- Lemma add_comm3_take2 :
--   forall x y z, x + (y + z) = (z + y) + x.
-- Proof.
--   intros x y z.
--   rewrite add_comm.
--   assert (H : y + z = z + y).
--     { rewrite add_comm. reflexivity. }
--   rewrite H.
--   reflexivity.
-- Qed.
--
-- (** A more elegant alternative is to apply [add_comm] directly
--     to the arguments we want to instantiate it with, in much the same
--     way as we apply a polymorphic function to a type argument. *)
-- 더 간결한 방법은 [add_comm]에 원하는 인자를 직접 주는 것이다. 다형 함수에 타입 인자를 적용하는
-- 것과 거의 같다.
--
theorem add_comm3_take3 (x y z : Nat) : x + (y + z) = (z + y) + x := by
  calc
    x + (y + z) = (y + z) + x := Nat.add_comm _ _
    _ = (z + y) + x := congrArg (· + x) (Nat.add_comm y z)

-- Lemma add_comm3_take3 :
--   forall x y z, x + (y + z) = (z + y) + x.
-- Proof.
--   intros x y z.
--   rewrite add_comm.
--   rewrite (add_comm y z).
--   reflexivity.
-- Qed.
--
-- (** If we really wanted, we could in fact do it for both rewrites. *)
-- 원한다면 두 번의 재작성 모두에서 이렇게 인자를 지정할 수 있다.
--
theorem add_comm3_take4 (x y z : Nat) : x + (y + z) = (z + y) + x := by ac_rfl

-- Lemma add_comm3_take4 :
--   forall x y z, x + (y + z) = (z + y) + x.
-- Proof.
--   intros x y z.
--   rewrite (add_comm x (y + z)).
--   rewrite (add_comm y z).
--   reflexivity.
-- Qed.
--
-- (** Here's another example of using a theorem about lists like
--     a function.  Suppose we have proved the following simple fact
--     about lists... *)
-- 리스트에 관한 정리를 함수처럼 사용하는 예를 하나 더 보자. 다음 성질을 이미 증명했다고 하자.
--
theorem in_not_nil {α : Type} (x : α) (l : List α) (h : In x l) : l ≠ [] := by
  intro he
  subst l
  exact h

-- Theorem in_not_nil :
--   forall A (x : A) (l : list A), In x l -> l <> [].
-- Proof.
--   intros A x l H. unfold not. intro Hl.
--   rewrite Hl in H.
--   simpl in H.
--   apply H.
-- Qed.
--
-- (** (I.e., if a list [l] contains some element [x], then [l]
--     must be nonempty.) *)
-- 즉, 리스트 [l]에 어떤 원소 [x]가 들어 있다면 [l]은 빈 리스트일 수 없다는 뜻이다.
--
-- (** Note that one quantified variable ([x]) does not appear in
--     the conclusion ([l <> []]). *)
-- 한정된 변수 중 [x]는 결론 [l <> []]에 나오지 않는다는 데 주목하라.
--
-- (** Intuitively, we should be able to use this theorem to prove the special
--     case where [x] is [42]. However, simply invoking the tactic [apply
--     in_not_nil] on the goal will fail because it cannot infer the value of [x]. *)
-- 이 정리는 [x]가 [42]인 경우에도 적용할 수 있을 것이다. 하지만 목표에 바로 [apply in_not_nil]을
-- 쓰면 실패한다. 결론만 보고는 [x]가 어떤 값인지 추론할 수 없기 때문이다.
--
/- in_not_nil의 결론에는 원소가 나타나지 않는다. 전제 h 또는 이름 붙인 인수
(x := 42)를 전달하면 Lean이 어떤 원소를 사용할지 결정할 수 있다. -/
theorem in_not_nil_42 (l : List Nat) (h : In 42 l) : l ≠ [] := in_not_nil 42 l h

-- Lemma in_not_nil_42 :
--   forall l : list nat, In 42 l -> l <> [].
-- Proof.
--   intros l H.
--   Fail apply in_not_nil.
-- Abort.
--
-- (** There are several ways to work around this: *)
-- 이 문제를 해결하는 방법은 몇 가지가 있다.
--
-- (** We can use [apply ... in ...] to do a forward proof instead: *)
-- [apply ... in ...]으로 가정에서 결론으로 나아가는 전방 증명을 할 수 있다.
theorem in_not_nil_42_take2 (l : List Nat) (h : In 42 l) : l ≠ [] := by
  have hn := in_not_nil _ _ h
  exact hn

-- Lemma in_not_nil_42_take2 :
--   forall l : list nat, In 42 l -> l <> [].
-- Proof.
--   intros l H.
--   apply in_not_nil in H.
--   apply H.
-- Qed.
--
-- (** Or we can stick with a backward proof and use [apply ... with ...]: *)
-- 또는 목표에서 거꾸로 진행하되 [apply ... with ...]로 인자를 지정할 수도 있다.
theorem in_not_nil_42_take3 (l : List Nat) (h : In 42 l) : l ≠ [] := by
  apply in_not_nil (x := 42)
  exact h

-- Lemma in_not_nil_42_take3 :
--   forall l : list nat, In 42 l -> l <> [].
-- Proof.
--   intros l H.
--   apply in_not_nil with (x := 42).
--   apply H.
-- Qed.
--
-- (** Or -- this is the new one -- we can explicitly
--     apply the lemma to the value [42] for [x]: *)
-- 이번에 새로 볼 방법은 보조정리에 [x] 값인 [42]를 직접 적용하는 것이다.
theorem in_not_nil_42_take4 (l : List Nat) : In 42 l → l ≠ [] := in_not_nil 42 l

-- Lemma in_not_nil_42_take4 :
--   forall l : list nat, In 42 l -> l <> [].
-- Proof.
--   intros l H.
--   apply (in_not_nil nat 42).
--   apply H.
-- Qed.
--
-- (** We can also explicitly apply the lemma to a hypothesis,
--     causing the values of the other parameters to be inferred: *)
-- 보조정리에 가정을 직접 인자로 주면 나머지 매개변수의 값도 추론된다.
theorem in_not_nil_42_take5 (l : List Nat) (h : In 42 l) : l ≠ [] := in_not_nil _ _ h

-- Lemma in_not_nil_42_take5 :
--   forall l : list nat, In 42 l -> l <> [].
-- Proof.
--   intros l H.
--   apply (in_not_nil _ _ _ H).
-- Qed.
--
-- (** You can "use a theorem as a function" in this way with almost any
--     tactic that can take a theorem's name as an argument.
-- 정리 이름을 인자로 받는 전술이라면 거의 어디서든 이런 식으로 정리를 함수처럼 사용할 수 있다.
--
--     Note, also, that theorem application uses the same inference
--     mechanisms as function application; thus, it is possible, for
--     example, to supply wildcards as arguments to be inferred, or to
--     declare some hypotheses to a theorem as implicit by default.
--     These features are illustrated in the proof below. (The details of
--     how this proof works are not critical -- the goal here is just to
--     illustrate applying theorems to arguments.) *)
-- 정리에 인자를 적용할 때도 함수에 인자를 적용할 때와 같은 추론 방식이 쓰인다. 추론할 인자 자리에
-- 와일드카드를 두거나 정리의 일부 가정을 처음부터 암시적 인자로 선언할 수 있다. 아래 증명에서 두
-- 기능을 살펴보자. 여기서 중요한 것은 증명의 세부 단계보다 정리에 인자를 적용하는 방식이다.
--
theorem lemma_application_ex {n : Nat} {xs : List Nat}
    (h : In n (map (fun m => m * 0) xs)) : n = 0 := by
  obtain ⟨x, hx, _⟩ := (In_map_iff (fun m : Nat => m * 0) xs n).mp h
  simpa using hx.symm

-- Example lemma_application_ex :
--   forall {n : nat} {ns : list nat},
--     In n (map (fun m => m * 0) ns) ->
--     n = 0.
-- Proof.
--   intros n ns H.
--   destruct (proj1 _ _ (In_map_iff _ _ _ _ _) H)
--            as [m [Hm _]].
--   rewrite mul_0_r in Hm. rewrite <- Hm. reflexivity.
-- Qed.
--
-- (** We will see many more examples in later chapters. *)
-- 뒤의 장에서 이런 예를 더 많이 보게 될 것이다.
--
-- (* ################################################################# *)
-- (** * Working with Decidable Properties *)
-- * 판정 가능한 성질 다루기
--
-- (** We've seen two different ways of expressing logical claims in Rocq:
--     with _booleans_ (of type [bool]), and with _propositions_ (of type
--     [Prop]).
-- Rocq에서 논리적 주장을 표현하는 방법을 두 가지 보았다. 하나는 [bool] 타입의 불리언을 쓰고, 다른
-- 하나는 [Prop] 타입의 명제를 쓴다.
--
--     Here are the key differences between [bool] and [Prop]:
-- [bool]과 [Prop]의 주요 차이는 다음과 같다.
--
--                                            bool     Prop
--                                            ====     ====
--            decidable?                      yes       no
--            useable with match?             yes       no
--            works with rewrite tactic?      no        yes
-- 판정할 수 있는가? 예 / 일반적으로 불가. match의 조건으로 쓸 수 있는가? 예 / 아니요. rewrite의
-- 근거로 직접 쓸 수 있는가? 아니요 / 예.
-- *)
--
-- (** The crucial difference between the two worlds is _decidability_.
--     Every (closed) Rocq expression of type [bool] can be simplified in a
--     finite number of steps to either [true] or [false] -- i.e., there is a
--     terminating mechanical procedure for deciding whether or not it is
--     [true].
-- 가장 중요한 차이는 판정 가능성이다. 자유 변수가 없는 [bool] 타입의 Rocq 식은 유한 번의 계산으로
-- [true]나 [false]까지 단순화할 수 있다. 즉 식이 [true]인지 판정하고 반드시 종료하는 기계적 절차가
-- 있다.
--
--     This means that, for example, the type [nat -> bool] is inhabited only
--     by functions that, given a [nat], always yield either [true] or [false]
--     in finite time; and this, in turn, means (by a standard computability
--     argument) that there is _no_ function in [nat -> bool] that checks
--     whether a given number is the code of a terminating Turing machine.
-- 예컨대 [nat -> bool] 타입의 함수는 어떤 [nat]를 받더라도 유한한 시간 안에 [true]나 [false]를
-- 돌려줘야 한다. 따라서 계산 가능성 이론의 표준 결과에 따라, 주어진 수가 종료하는 튜링 기계의
-- 코드인지 판별하는 함수는 [nat -> bool] 타입으로 작성할 수 없다.
--
--     By contrast, the type [Prop] includes both decidable and undecidable
--     mathematical propositions; in particular, the type [nat -> Prop] does
--     contain functions representing properties like "the nth Turing machine
--     halts."
-- 반면 [Prop]에는 판정 가능한 명제와 판정 불가능한 명제가 모두 들어간다. 특히 [nat -> Prop]
-- 타입으로는 ‘n번째 튜링 기계가 종료한다’는 성질도 나타낼 수 있다.
--
--     The second row in the table follows directly from this essential
--     difference.  To evaluate a pattern match (or conditional) on a boolean,
--     we need to know whether the scrutinee evaluates to [true] or [false];
--     this only works for [bool], not [Prop].
-- 표의 두 번째 행은 이 차이에서 바로 나온다. 불리언에 대한 패턴 매칭이나 조건문을 계산하려면 검사
-- 대상이 [true]인지 [false]인지 알아야 한다. [bool]에서는 가능하지만 임의의 [Prop]에서는 그렇지
-- 않다.
--
--     The third row highlights an important practical difference:
--     equality functions like [eqb_nat] that return a boolean cannot be
--     used directly to justify rewriting with the [rewrite] tactic;
--     propositional equality is required for this. *)
-- 세 번째 행은 실제 증명에서 중요한 차이를 보여 준다. [eqb_nat]처럼 불리언을 반환하는 동등성 검사
-- 함수를 그대로 [rewrite]의 근거로 쓸 수는 없다. 재작성에는 두 값이 같다는 명제의 증명이 필요하다.
--
--
--
-- (** Since [Prop] includes _both_ decidable and undecidable properties,
--     when we want to formalize a property that happens to be decidable
--     we have two options: we can express it as a boolean computation
--     _or_ as a function into [Prop]. *)
-- [Prop]에는 판정 가능한 성질도 포함된다. 따라서 판정 가능한 성질은 불리언 계산으로 표현할 수도
-- 있고 [Prop]을 반환하는 함수로 표현할 수도 있다.
--
example : even 42 = true := rfl

-- Example even_42_bool : even 42 = true.
-- Proof. reflexivity. Qed.
--
-- (** ... or that there exists some [k] such that [n = double k]. *)
-- 또는 [n = double k]를 만족하는 어떤 [k]가 존재한다고 말할 수 있다.
example : Even 42 := ⟨21, rfl⟩

-- Example even_42_prop : Even 42.
-- Proof. unfold Even. exists 21. reflexivity. Qed.
--
-- (** Of course, it would be deeply strange if these two
--     characterizations of evenness did not describe the same set of
--     natural numbers!
-- 짝수라는 같은 성질을 나타낸 두 표현이 서로 다른 자연수 집합을 가리킨다면 이상할 것이다.
--
--     Fortunately, they do! *)
-- 다행히 두 표현은 같은 자연수들을 가리킨다.
--
-- (** To prove this, we first need two helper lemmas. *)
-- 이를 증명하려면 먼저 두 개의 보조정리가 필요하다.
--
theorem even_double (k : Nat) : even (double k) = true := by
  induction k with
  | zero => rfl
  | succ k ih => exact ih

-- Lemma even_double : forall k, even (double k) = true.
-- Proof.
--   intros k. induction k as [|k' IHk'].
--   - reflexivity.
--   - simpl. apply IHk'.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard (even_double_conv) *)
-- **** 연습문제: 별 3개, 표준 (even_double_conv)
/-! ## 명제와 불리언 -/

/-! ### Exercise: 3 stars, standard (even_double_conv) -/
-- ### 연습문제: 별 3개, 표준 (even_double_conv)

theorem even_double_conv (n : Nat) :
    ∃ k, n = if even n then double k else double k + 1 := by
  sorry

-- Lemma even_double_conv : forall n, exists k,
--   n = if even n then double k else S (double k).
-- Proof.
--   (* Hint: Use the [even_S] lemma from [Induction.v]. *)
-- 힌트: [Induction.v]의 [even_S]를 이용하라.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Now the main theorem: *)
-- 이제 본 정리를 증명하자.
--
theorem even_bool_prop (n : Nat) : even n = true ↔ Even n := by
  constructor
  · intro h
    obtain ⟨k, hk⟩ := even_double_conv n
    exact ⟨k, by simpa [h] using hk⟩
  · rintro ⟨k, rfl⟩
    exact even_double k

-- Theorem even_bool_prop : forall n,
--   even n = true <-> Even n.
-- Proof.
--   intros n. split.
--   - intros H. destruct (even_double_conv n) as [k Hk].
--     rewrite Hk. rewrite H. exists k. reflexivity.
--   - intros [k Hk]. rewrite Hk. apply even_double.
-- Qed.
--
-- (** In view of this theorem, we can say that the boolean computation
--     [even n] is _reflected_ in the truth of the proposition
--     [exists k, n = double k]. *)
-- 이 정리를 두고 불리언 계산 [even n]의 결과가 명제 [exists k, n = double k]의 참·거짓에
-- 반영된다고 말한다.
--
-- (** Similarly, to state that two numbers [n] and [m] are equal, we can
--     say either
-- 마찬가지로 두 수 [n]과 [m]이 같다는 주장도 두 가지로 표현할 수 있다.
--       - (1) that [n =? m] returns [true], or
-- - (1) [n =? m]이 [true]를 반환한다.
--       - (2) that [n = m].
--     Again, these two notions are equivalent: *)
-- - (2) [n = m]이다. 이 두 표현 역시 동치다.
--
theorem eqb_eq (n m : Nat) : eqb n m = true ↔ n = m := by
  induction n generalizing m with
  | zero => cases m <;> simp [eqb]
  | succ n ih => cases m <;> simp [eqb, ih]

-- Theorem eqb_eq : forall n1 n2 : nat,
--   n1 =? n2 = true <-> n1 = n2.
-- Proof.
--   intros n1 n2. split.
--   - apply eqb_true.
--   - intros H. rewrite H. rewrite eqb_refl. reflexivity.
-- Qed.
--
-- (** So what should we do in situations where some claim could be
--     formalized as either a proposition or a boolean computation? Which
--     should we choose?
-- 그러면 어떤 주장을 명제로도, 불리언 계산으로도 형식화할 수 있을 때는 어느 쪽을 골라야 할까?
--
--     In general, _both_ can be useful. *)
-- 일반적으로 두 방식 모두 쓸모가 있다.
--
-- (** For example, booleans are more useful for defining computations.
--     There is no effective way to _test_ whether or not a [Prop] is
--     true, so we cannot use [Prop]s in conditional expressions. The
--     following definition is rejected: *)
-- 계산을 정의할 때는 불리언이 더 유용하다. 임의의 [Prop]이 참인지 검사하는 효과적인 절차는
-- 없으므로 [Prop]을 그대로 조건식에 넣을 수 없다. 다음 정의는 거부된다.
--
-- Fail
def isEvenPrime (n : Nat) : Bool := eqb n 2

-- Definition is_even_prime n :=
--   if n = 2 then true
--   else false.
--
-- (** Rocq complains that [n = 2] has type [Prop], while it expects an
--     element of [bool] (or some other inductive type with two constructors).
--     This has to do with the _computational_ nature of Rocq's core language,
--     which is designed so that every function it can express is computable
--     and total. (One reason for this is to allow the extraction of
--     executable programs from Rocq developments.) As a consequence, [Prop] in
--     Rocq does _not_ have a universal case analysis operation telling whether
--     any given proposition is true or false, since such an operation would
--     allow us to write non-computable functions.  *)
-- Rocq가 조건으로 기대하는 것은 [bool] 값(또는 생성자가 둘인 다른 귀납 타입의 값)인데 [n = 2]의
-- 타입은 [Prop]이라는 오류다. 이는 Rocq의 핵심 언어가 계산 가능한 전함수만 표현하도록 설계된 것과
-- 관련이 있다. 이런 설계 덕분에 Rocq로 작성한 정의에서 실행할 프로그램을 추출할 수 있다. 만약
-- 임의의 명제가 참인지 거짓인지 경우를 나누는 연산이 [Prop]에 있다면 계산 불가능한 함수도 작성할
-- 수 있으므로 Rocq는 그런 연산을 제공하지 않는다.
--
-- (** Rather, we have to state this definition using a boolean equality
--     test. *)
-- 따라서 이 정의에서는 두 값이 같은지 불리언 연산으로 검사해야 한다.
--
-- Definition is_even_prime n :=
--   if n =? 2 then true
--   else false.
--
-- (** Beyond the fact that non-computable properties are impossible in
--     general to phrase as boolean computations, even many _computable_
--     properties are easier to express using [Prop] than [bool], since
--     recursive function definitions in Rocq are subject to significant
--     restrictions.  For instance, the next chapter shows how to define the
--     property that a regular expression matches a given string using [Prop].
--     Doing the same with [bool] would amount to writing a regular expression
--     matching algorithm, which would be more complicated, harder to
--     understand, and harder to reason about than a simple (non-algorithmic)
--     definition of this property.
-- 계산 불가능한 성질은 일반적으로 불리언 계산으로 표현할 수 없다. 계산 가능한 성질 중에도 [bool]보다
-- [Prop]으로 쓰기 쉬운 것이 많다. Rocq의 재귀 함수 정의에는 상당한 제약이 있기 때문이다. 다음
-- 장에서는 정규 표현식이 주어진 문자열과 일치한다는 성질을 [Prop]으로 간단히 정의한다. 같은 일을
-- [bool]로 하려면 정규 표현식 매칭 알고리즘을 구현해야 한다. 그 구현은 알고리즘을 지정하지 않는
-- 성질의 정의보다 복잡하고, 이해하거나 증명하기도 어렵다.
--
--     Conversely, an important side benefit of stating facts using booleans
--     is enabling some proof automation through computation with Rocq terms, a
--     technique known as _proof by reflection_.
-- 반대로 불리언으로 사실을 표현하면 Rocq 항을 계산하는 것만으로 증명의 일부를 자동화할 수 있다. 이
-- 기법을 반영에 의한 증명(proof by reflection)이라고 한다.
--
--     Consider the following statement: *)
-- 다음 명제를 살펴보자.
--
set_option maxRecDepth 4096 in
example : Even 1000 := ⟨500, rfl⟩

-- Example even_1000 : Even 1000.
--
-- (** The most direct way to prove this is to give the value of [k]
--     explicitly. *)
-- 가장 직접적인 증명은 [k]의 값을 명시하는 것이다.
--
-- Proof. unfold Even. exists 500. reflexivity. Qed.
--
-- (** The proof of the corresponding boolean statement is simpler, because we
--     don't have to invent the witness [500]: Rocq's computation mechanism
--     does it for us! *)
-- 이에 대응하는 불리언 명제의 증명은 더 간단하다. 증인 [500]을 우리가 찾아내지 않아도 Rocq가
-- 계산으로 처리해 준다.
--
set_option maxRecDepth 4096 in
example : even 1000 = true := rfl

-- Example even_1000' : even 1000 = true.
-- Proof. reflexivity. Qed.
--
-- (** Now, the useful observation is that, since the two notions are
--     equivalent, we can use the boolean formulation to prove the other one
--     without mentioning the value 500 explicitly: *)
-- 두 표현은 동치이므로, 불리언으로 쓴 명제를 이용하면 500을 직접 언급하지 않고도 다른 쪽 명제를
-- 증명할 수 있다.
--
set_option maxRecDepth 4096 in
example : Even 1000 := (even_bool_prop 1000).mp rfl

-- Example even_1000'' : Even 1000.
-- Proof. apply even_bool_prop. reflexivity. Qed.
--
-- (** Although we haven't gained much in terms of proof-script
--     line count in this case, larger proofs can often be made considerably
--     simpler by the use of reflection.  As an extreme example, a famous
--     Rocq proof of the even more famous _4-color theorem_ uses
--     reflection to reduce the analysis of hundreds of different cases
--     to a boolean computation. *)
-- 이 예에서는 증명 줄 수가 크게 줄지 않지만 규모가 큰 증명은 반영을 이용해 훨씬 단순하게 만들 수
-- 있다. 유명한 4색 정리의 Rocq 증명이 대표적인 예다. 수백 가지 경우의 분석을 불리언 계산으로
-- 바꿨다.
--
-- (** Another advantage of booleans is that the _negation_ of a claim
--     about booleans is straightforward to state and (when true) prove:
--     simply flip the expected boolean result. *)
-- 불리언의 또 다른 장점은 주장의 부정을 쓰고, 그것이 참이면 증명하기도 쉽다는 것이다. 기대하는
-- 불리언 결과를 반대로 바꾸면 된다.
--
set_option maxRecDepth 4096 in
example : even 1001 = false := rfl

-- Example not_even_1001 : even 1001 = false.
-- Proof.
--   reflexivity.
-- Qed.
--
-- (** In contrast, propositional negation can be difficult to work with
--     directly.
-- 한편 명제의 부정은 직접 다루기 까다로울 수 있다.
--
--     For example, suppose we state the non-evenness of [1001]
--     propositionally: *)
-- 예를 들어 [1001]이 짝수가 아니라는 사실을 다음과 같은 명제로 적었다고 하자.
--
set_option maxRecDepth 4096 in
example : ¬Even 1001 := by
  intro h
  have he := (even_bool_prop 1001).mpr h
  change false = true at he
  cases he

-- Example not_even_1001' : ~(Even 1001).
--
-- (** Proving this directly -- by assuming that there is some [n] such that
--     [1001 = double n] and then somehow reasoning to a contradiction --
--     would be rather complicated.
-- [1001 = double n]을 만족하는 [n]이 있다고 가정한 뒤 모순을 이끌어 내는 직접 증명은 제법 복잡할
-- 것이다.
--
--     But if we convert it to a claim about the boolean [even] function, we
--     can let Rocq do the work for us. *)
-- 하지만 이 주장을 불리언 함수 [even]에 대한 식으로 바꾸면 Rocq가 계산해 줄 수 있다.
--
-- Proof.
--   (* WORKED IN CLASS *)
--   rewrite <- even_bool_prop.
--   unfold not.
--   simpl.
--   intro H.
--   discriminate H.
-- Qed.
--
-- (** Conversely, there are situations where it can be easier to work
--     with propositions rather than booleans.
-- 반대로 불리언보다 명제가 다루기 쉬운 상황도 있다.
--
--     In particular, knowing that [(n =? m) = true] is generally of
--     little direct help in the middle of a proof involving [n] and [m].
--     But if we convert the statement to the equivalent form [n = m],
--     then we can easily [rewrite] with it. *)
-- 예를 들어 [n]과 [m]에 관한 증명 도중 [(n =? m) = true]를 알아도 그 자체로는 활용하기 어려울 때가
-- 많다. 이를 동치인 [n = m]으로 바꾸면 바로 [rewrite]에 쓸 수 있다.
--
theorem plus_eqb_example (n m p : Nat) (h : eqb n m = true) : eqb (n + p) (m + p) = true := by
  exact (eqb_eq _ _).mpr (congrArg (fun x => x + p) ((eqb_eq n m).mp h))

-- Lemma plus_eqb_example : forall n m p : nat,
--   n =? m = true -> n + p =? m + p = true.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros n m p H.
--   rewrite eqb_eq in H.
--   rewrite H.
--   rewrite eqb_eq.
--   reflexivity.
-- Qed.
--
-- (** We won't discuss reflection any further for the moment, but
--     it serves as a good example showing the different strengths of
--     booleans and general propositions. *)
-- 당장은 반영을 더 깊이 다루지 않는다. 지금까지의 예만으로도 불리언과 일반 명제가 각각 어디에
-- 유용한지 볼 수 있다.
--
-- (** Being able to cross back and forth between the boolean and
--     propositional worlds will often be convenient in later chapters. *)
-- 뒤의 장에서는 불리언 표현과 명제 표현을 오갈 수 있다는 점이 자주 유용할 것이다.
--
-- (** **** Exercise: 2 stars, standard (logical_connectives)
-- **** 연습문제: 별 2개, 표준 (logical_connectives)
--
--     The following theorems relate the propositional connectives studied
--     in this chapter to the corresponding boolean operations. *)
-- 다음 정리들은 이 장에서 다룬 논리 연결사를 대응하는 불리언 연산과 연결한다.
--
/-! ### Exercise: 2 stars, standard (logical_connectives) -/
-- ### 연습문제: 별 2개, 표준 (logical_connectives)

theorem andb_true_iff (b1 b2 : Bool) : (b1 && b2) = true ↔ b1 = true ∧ b2 = true := by
  sorry

-- Theorem andb_true_iff : forall b1 b2:bool,
--   b1 && b2 = true <-> b1 = true /\ b2 = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
theorem orb_true_iff (b1 b2 : Bool) : (b1 || b2) = true ↔ b1 = true ∨ b2 = true := by
  sorry

-- Theorem orb_true_iff : forall b1 b2,
--   b1 || b2 = true <-> b1 = true \/ b2 = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (eqb_neq)
-- **** 연습문제: 별 1개, 표준 (eqb_neq)
--
--     The following theorem is an alternate "negative" formulation of
--     [eqb_eq] that is more convenient in certain situations.  (We'll see
--     examples in later chapters.)  Hint: [not_true_iff_false]. *)
-- 다음 정리는 [eqb_eq]를 부정의 형태로 바꿔 쓴 것이다. 뒤에서 보겠지만 이런 형태가 더 편리한
-- 경우가 있다. 힌트: [not_true_iff_false].
--
/-! ### Exercise: 1 star, standard (eqb_neq) -/
-- ### 연습문제: 별 1개, 표준 (eqb_neq)

theorem eqb_neq (x y : Nat) : eqb x y = false ↔ x ≠ y := by
  sorry

-- Theorem eqb_neq : forall x y : nat,
--   x =? y = false <-> x <> y.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (eqb_list)
-- **** 연습문제: 별 3개, 표준 (eqb_list)
--
--     Given a boolean operator [eqb] for testing equality of elements of
--     some type [A], we can define a function [eqb_list] for testing
--     equality of lists with elements in [A].  Complete the definition
--     of the [eqb_list] function below.  To make sure that your
--     definition is correct, prove the lemma [eqb_list_true_iff]. *)
-- 타입 [A]의 두 원소가 같은지 검사하는 불리언 연산 [eqb]가 주어졌다고 하자. 이를 이용해 [A]의
-- 원소로 이루어진 리스트 두 개가 같은지 검사하는 [eqb_list]를 정의할 수 있다. 아래 [eqb_list]
-- 정의를 완성하고 [eqb_list_true_iff]를 증명해 정의가 맞는지 확인하라.
--
/-! ### Exercise: 3 stars, standard (eqb_list) -/
-- ### 연습문제: 별 3개, 표준 (eqb_list)

def eqbList {α : Type} (eqbA : α → α → Bool) (l1 l2 : List α) : Bool := sorry

-- Fixpoint eqb_list {A : Type} (eqb : A -> A -> bool)
--                   (l1 l2 : list A) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
theorem eqb_list_true_iff {α : Type} (eqbA : α → α → Bool)
    (h : ∀ a1 a2, eqbA a1 a2 = true ↔ a1 = a2) (l1 l2 : List α) :
    eqbList eqbA l1 l2 = true ↔ l1 = l2 := by
  sorry

-- Theorem eqb_list_true_iff :
--   forall A (eqb : A -> A -> bool),
--     (forall a1 a2, eqb a1 a2 = true <-> a1 = a2) ->
--     forall l1 l2, eqb_list eqb l1 l2 = true <-> l1 = l2.
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (All_forallb)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (All_forallb)
--
--     Prove the theorem below, which relates [forallb], from the
--     exercise [forall_exists_challenge] in chapter [Tactics], to
--     the [All] property defined above. *)
-- [Tactics] 장의 [forall_exists_challenge] 문제에 나온 [forallb]와 앞에서 정의한 [All]의 관계를
-- 나타내는 다음 정리를 증명하라.
--
-- (** Copy the definition of [forallb] from your [Tactics] here
--     so that this file can be graded on its own. *)
-- 이 파일만으로도 채점할 수 있도록 [Tactics]에서 작성한 [forallb]의 정의를 이곳에 옮겨라.
/-! ### Exercise: 2 stars, standard, especially useful (All_forallb) -/
-- ### 연습문제: 별 2개, 표준, 특히 유용 (All_forallb)

def forallb {α : Type} (test : α → Bool) : List α → Bool
  | [] => true
  | x :: l' => test x && forallb test l'

-- Fixpoint forallb {X : Type} (test : X -> bool) (l : list X) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
theorem forallb_true_iff {α : Type} (test : α → Bool) (l : List α) :
    forallb test l = true ↔ All (fun x => test x = true) l := by
  sorry

-- Theorem forallb_true_iff : forall X test (l : list X),
--   forallb test l = true <-> All (fun x => test x = true) l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** (Ungraded thought question) Are there any important properties of
--     the function [forallb] which are not captured by this
--     specification? *)
-- 생각해 볼 문제(채점하지 않음): [forallb]의 중요한 성질 중 이 명세가 담지 못한 것이 있을까?
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ################################################################# *)
-- (** * The Logic of Rocq *)
-- * Rocq의 논리
--
-- (** Rocq's logical core, the _Calculus of Inductive
--     Constructions_, differs in some important ways from other formal
--     systems that are used by mathematicians to write down precise and
--     rigorous definitions and proofs -- in particular from
--     Zermelo-Fraenkel Set Theory (ZFC), the most popular foundation for
--     paper-and-pencil mathematics.
-- Rocq 논리의 핵심인 귀납 구성 계산(Calculus of Inductive Constructions)은 수학자들이 엄밀한
-- 정의와 증명을 작성하는 데 쓰는 다른 형식 체계와 몇 가지 중요한 점에서 다르다. 특히 종이 위에서
-- 전개하는 수학의 기초로 널리 쓰이는 선택 공리를 포함한 체르멜로–프렝켈 집합론(ZFC)과 차이가 있다.
--
--     We conclude this chapter with a brief discussion of some of the
--     most significant differences between these two worlds. *)
-- 이 장의 마지막에서는 두 체계의 중요한 차이 몇 가지를 간단히 살펴본다.
--
-- (* ================================================================= *)
-- (** ** Functional Extensionality *)
-- ** 함수의 외연성
--
-- (** Rocq's logic is quite minimalistic.  This means that one occasionally
--     encounters cases where translating standard mathematical reasoning into
--     Rocq is cumbersome -- or even impossible -- unless we enrich its core
--     logic with additional axioms. *)
-- Rocq의 논리는 비교적 적은 원리를 바탕으로 한다. 그래서 핵심 논리에 공리를 추가하지 않으면,
-- 통상적인 수학적 추론을 Rocq로 옮기기가 번거롭거나 아예 불가능한 경우도 있다.
--
-- (** For example, the equality assertions that we have seen so far
--     mostly have concerned elements of inductive types ([nat], [bool],
--     etc.).  But, since Rocq's equality operator is polymorphic, we can use
--     it at _any_ type -- in particular, we can write propositions claiming
--     that two _functions_ are equal to each other:
-- 지금까지 본 등식은 주로 귀납 타입([nat], [bool] 등)의 원소에 관한 것이었다. 하지만 Rocq의 등호는
-- 다형적이므로 어느 타입에도 쓸 수 있다. 특히 두 함수 자체가 같다는 명제도 쓸 수 있다.
--
--     In certain cases Rocq can successfully prove equality propositions stating
--     that two _functions_ are equal to each other: **)
-- 경우에 따라서는 두 함수가 같다는 명제를 Rocq가 바로 증명할 수 있다.
--
example : (fun x : Nat => 3 + x) = (fun x => Nat.pred 4 + x) := rfl

-- Example function_equality_ex1 :
--   (fun x => 3 + x) = (fun x => (pred 4) + x).
-- Proof. reflexivity. Qed.
--
-- (** These two functions are equal just by simplification, but in general
--     functions can be equal for more interesting reasons. *)
-- 위 두 함수는 정의를 단순화하는 것만으로 같아지지만, 일반적으로는 더 흥미로운 이유로 두 함수가
-- 같을 수도 있다.
--
-- (** In common mathematical practice, two functions [f] and [g] are
--     considered equal if they produce the same output on every input:
-- 보통 수학에서는 함수 [f]와 [g]가 모든 입력에 대해 같은 출력을 내면 두 함수가 같다고 본다.
--
--     (forall x, f x = g x) -> f = g
--
--     This is known as the principle of _functional extensionality_. *)
-- 이를 함수 외연성의 원리라고 한다.
--
-- (** (Informally, an "extensional" property is one that pertains to an
--     object's observable behavior.  Thus, functional extensionality
--     simply means that a function's identity is completely determined
--     by what we can observe from it -- i.e., the results we obtain
--     after applying it.) *)
-- 비형식적으로 말하면 ‘외연적’ 성질이란 대상에서 관찰할 수 있는 동작에 관한 것이다. 함수 외연성은
-- 함수를 인자에 적용해 관찰한 결과들이 그 함수가 무엇인지를 완전히 결정한다는 뜻이다.
--
-- (** However, functional extensionality is not part of Rocq's built-in logic.
--     This means that some intuitively obvious propositions are not
--     provable. *)
-- 하지만 함수 외연성은 Rocq의 기본 논리에 포함되지 않는다. 그래서 직관적으로는 명백해 보이는
-- 명제도 증명할 수 없는 경우가 있다.
--
example : (fun x : Nat => x + 1) = (fun x => 1 + x) := funext fun x => Nat.add_comm x 1

-- Example function_equality_ex2 :
--   (fun x => plus x 1) = (fun x => plus 1 x).
-- Proof.
--   Fail reflexivity. Fail rewrite add_comm.
--   (* Stuck *)
-- 여기서 증명이 막힌다.
-- Abort.
--
-- (** However, if we like, we can add functional extensionality to Rocq
--     using the [Axiom] command. *)
-- 원한다면 [Axiom] 명령을 사용해 Rocq에 함수 외연성을 추가할 수 있다.
--
/- Lean의 funext는 모든 입력에서 결과가 같다는 증거를 받아 함수 전체의 등식을 만든다. -/
theorem functional_extensionality {α β : Type} (f g : α → β)
    (h : ∀ x, f x = g x) : f = g := funext h

-- Axiom functional_extensionality : forall {X Y: Type}
--                                     {f g : X -> Y},
--   (forall (x:X), f x = g x) -> f = g.
--
-- (** Defining something as an [Axiom] has the same effect as stating a
--     theorem and skipping its proof using [Admitted], but it alerts the
--     reader that this isn't just something we're going to come back and
--     fill in later! *)
-- [Axiom]으로 선언하는 것은 정리를 쓰고 [Admitted]로 증명을 건너뛰는 것과 같은 효과가 있다. 다만
-- 공리라고 명시해 두면 나중에 돌아와 증명을 채울 빈칸이 아니라는 점이 독자에게 분명해진다.
--
-- (** We can now invoke functional extensionality in proofs: *)
-- 이제 증명에서 함수 외연성을 사용할 수 있다.
--
-- Example function_equality_ex2 :
--   (fun x => plus x 1) = (fun x => plus 1 x).
-- Proof.
--   apply functional_extensionality. intros x.
--   apply add_comm.
-- Qed.
--
-- (** Naturally, we need to be quite careful when adding new axioms into
--     Rocq's logic, as this can render it _inconsistent_ -- that is, it may
--     become possible to prove every proposition, including [False], [2+2=5],
--     etc.!
-- Rocq의 논리에 새 공리를 추가할 때는 신중해야 한다. 잘못 추가하면 논리 체계의 일관성이 무너져
-- [False]나 [2+2=5]를 비롯한 모든 명제를 증명할 수 있게 되기 때문이다.
--
--     In general, there is no simple way of telling whether an axiom is safe
--     to add: hard work by highly trained mathematicians is often required to
--     establish the consistency of any particular combination of axioms.
-- 어떤 공리를 추가해도 안전한지 판별하는 간단한 일반 해법은 없다. 공리들을 특정한 조합으로 함께
-- 써도 일관적인지 보이는 데에는 숙련된 수학자들의 어려운 작업이 필요한 경우가 많다.
--
--     Fortunately, it is known that adding functional extensionality, in
--     particular, _is_ consistent. *)
-- 다행히 함수 외연성을 추가하는 것은 일관성을 해치지 않는다고 알려져 있다.
--
-- (** To check whether a particular proof relies on any additional
--     axioms, use the [Print Assumptions] command:
-- 어떤 증명이 추가 공리에 의존하는지 확인하려면 [Print Assumptions] 명령을 사용하라.
--
--       Print Assumptions function_equality_ex2.
-- *)
-- (* ===>
--      Axioms:
--      functional_extensionality :
--          forall (X Y : Type) (f g : X -> Y),
--                 (forall x : X, f x = g x) -> f = g
--
--     (If you try this yourself, you may also see [add_comm] listed as
--     an assumption, depending on whether the copy of [Tactics.v] in the
--     local directory has the proof of [add_comm] filled in.) *)
-- 직접 실행해 보면 [add_comm]도 가정 목록에 나올 수 있다. 로컬 디렉터리의 [Tactics.v]에서
-- [add_comm]의 증명을 작성했는지에 따라 결과가 달라진다.
--
-- (** **** Exercise: 4 stars, standard (tr_rev_correct)
-- **** 연습문제: 별 4개, 표준 (tr_rev_correct)
--
--     One problem with the definition of the list-reversing function [rev]
--     that we have is that it performs a call to [app] on each step.  Running
--     [app] takes time asymptotically linear in the size of the list, which
--     means that [rev] is asymptotically quadratic.
-- 앞에서 정의한 리스트 뒤집기 함수 [rev]에는 매 단계 [app]을 호출한다는 문제가 있다. [app]의 실행
-- 시간은 리스트 길이에 비례하므로 [rev]의 전체 실행 시간은 점근적으로 제곱 시간이 된다.
--
--     We can improve this with the following two-argument definition: *)
-- 인자를 두 개 받는 다음 정의로 개선할 수 있다.
--

/-! ## 함수 외연성 -/

/-! ### Exercise: 4 stars, standard (tr_rev_correct) -/
-- ### 연습문제: 별 4개, 표준 (tr_rev_correct)

def revAppend {α : Type} : List α → List α → List α
  | [], l2 => l2
  | x :: l1, l2 => revAppend l1 (x :: l2)

-- Fixpoint rev_append {X} (l1 l2 : list X) : list X :=
--   match l1 with
--   | [] => l2
--   | x :: l1' => rev_append l1' (x :: l2)
--   end.
--

def trRev {α : Type} (l : List α) : List α := revAppend l []

-- Definition tr_rev {X} (l : list X) : list X :=
--   rev_append l [].
--
-- (** This version of [rev] is said to be _tail recursive_, because the
--     recursive call to the function is the last operation that needs to be
--     performed (i.e., we don't have to execute [++] after the recursive
--     call); a decent compiler will generate very efficient code in this
--     case.
-- 이 [rev]는 꼬리 재귀 함수다. 재귀 호출이 마지막 연산이므로 호출이 돌아온 뒤 [++]를 실행할 필요가
-- 없다. 꼬리 호출을 잘 처리하는 컴파일러는 이 경우 매우 효율적인 코드를 생성한다.
--
--     Prove that the two definitions are indeed equivalent. *)
-- 두 정의가 실제로 같은 함수를 나타낸다는 것을 증명하라.
--

theorem tr_rev_correct {α : Type} : @trRev α = @rev α := by
  sorry

-- Theorem tr_rev_correct : forall X, @tr_rev X = @rev X.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Classical vs. Constructive Logic *)
-- ** 고전 논리와 구성 논리
--
-- (** We have seen that it is not possible to test whether or not a
--     proposition [P] holds while defining a Rocq function.  You may be
--     surprised to learn that a similar restriction applies in _proofs_!
--     In other words, the following intuitive reasoning principle is not
--     derivable in Rocq: *)
-- Rocq 함수를 정의할 때 임의의 명제 [P]가 성립하는지 검사할 수 없다는 것을 보았다. 어쩌면
-- 놀랍겠지만 증명에도 비슷한 제약이 있다. 직관적으로 당연해 보이는 다음 추론 원리를 Rocq에서는
-- 유도할 수 없다.
--

/-! ## 고전 논리 -/

def ExcludedMiddle : Prop := ∀ P : Prop, P ∨ ¬P

-- Definition excluded_middle := forall P : Prop,
--   P \/ ~ P.
--
-- (** To understand operationally why this is the case, recall
--     that, to prove a statement of the form [P \/ Q], we use the [left]
--     and [right] tactics, which effectively require knowing which side
--     of the disjunction holds.  But the universally quantified [P] in
--     [excluded_middle] is an _arbitrary_ proposition, which we know
--     nothing about.  We don't have enough information to choose which
--     of [left] or [right] to apply. *)
-- 이유를 증명 과정에서 생각해 보자. [P \/ Q]를 증명할 때는 [left]나 [right]를 쓰므로 어느 쪽이
-- 성립하는지 알아야 한다. 그런데 [excluded_middle]에서 전칭 한정된 [P]는 우리가 아무것도 모르는
-- 임의의 명제다. [left]와 [right] 중 어느 쪽을 골라야 할지 정할 정보가 없다.
--
-- (** However, in the special case where we happen to know that [P] is
--     reflected in some boolean term [b], knowing whether it holds or
--     not is trivial: we just have to check the value of [b]. *)
-- 다만 [P]의 참·거짓이 어떤 불리언 식 [b]에 반영된다는 것을 알고 있다면 판정은 간단하다. [b]의
-- 값을 확인하면 된다.
--
theorem restricted_excluded_middle (P : Prop) (b : Bool) (h : P ↔ b = true) : P ∨ ¬P := by
  rw [h]
  exact Decidable.em _

-- Theorem restricted_excluded_middle : forall P b,
--   (P <-> b = true) -> P \/ ~ P.
-- Proof.
--   intros P [] H.
--   - left. rewrite H. reflexivity.
--   - right. rewrite H. intros contra. discriminate contra.
-- Qed.
--
-- (** In particular, the excluded middle is valid for equations [n = m],
--     between natural numbers [n] and [m]. *)
-- 특히 자연수 [n]과 [m]이 같다는 등식 [n = m]에 대해서는 배중률이 성립한다.
--
theorem restricted_excluded_middle_eq (n m : Nat) : n = m ∨ n ≠ m := Decidable.em _

-- Theorem restricted_excluded_middle_eq : forall (n m : nat),
--   n = m \/ n <> m.
-- Proof.
--   intros n m.
--   apply (restricted_excluded_middle (n = m) (n =? m)).
--   symmetry.
--   apply eqb_eq.
-- Qed.
--
-- (** Sadly, this trick only works for decidable propositions. *)
-- 아쉽게도 이 방법은 판정 가능한 명제에만 쓸 수 있다.
--
-- (** It may seem strange that the general excluded middle is not
--     available by default in Rocq, since it is a standard feature of familiar
--     logics like ZFC.  But there is a distinct advantage in _not_ assuming
--     the excluded middle: statements in Rocq make stronger claims than the
--     analogous statements in standard mathematics.  Notably, a Rocq proof of
--     [exists x, P x] always includes a particular value of [x] for which we
--     can prove [P x] -- in other words, every proof of existence is
--     _constructive_. *)
-- ZFC 같은 익숙한 체계에서는 배중률을 기본적으로 쓰므로 Rocq에 일반적인 배중률이 없다는 점이
-- 이상하게 느껴질 수 있다. 하지만 이를 가정하지 않는 데에는 뚜렷한 장점이 있다. Rocq의 명제는
-- 통상적인 수학에서 비슷한 형태의 명제보다 강한 주장을 담는다. 특히 [exists x, P x]의 증명에는
-- [P x]를 증명할 수 있는 구체적인 [x]가 들어 있다. 다시 말해 모든 존재 증명이 구성적이다.
--
-- (** Logics like Rocq's, which do not assume the excluded middle, are
--     referred to as _constructive logics_.
-- Rocq처럼 배중률을 가정하지 않는 논리를 구성 논리라고 한다.
--
--     Logical systems such as ZFC, in which the excluded middle does
--     hold for arbitrary propositions, are referred to as _classical_. *)
-- ZFC처럼 임의의 명제에 배중률이 성립하는 논리 체계를 고전 논리라고 한다.
--
-- (** The following example illustrates why assuming the excluded middle may
--     lead to non-constructive proofs:
-- 배중률을 가정하면 어떻게 비구성적 증명이 나오는지 다음 예에서 보자.
--
--     _Claim_: There exist irrational numbers [a] and [b] such that [a ^
--     b] ([a] to the power [b]) is rational.
-- 주장: 무리수 [a]와 [b] 중에는 [a ^ b]([a]의 [b]제곱)가 유리수가 되는 쌍이 있다.
--
--     _Proof_: It is not difficult to show that [sqrt 2] is irrational.  So if
--     [sqrt 2 ^ sqrt 2] is rational, it suffices to take [a = b = sqrt 2] and
--     we are done.  Otherwise, [sqrt 2 ^ sqrt 2] is irrational.  In this
--     case, we can take [a = sqrt 2 ^ sqrt 2] and [b = sqrt 2], since [a ^ b
--     = sqrt 2 ^ (sqrt 2 * sqrt 2) = sqrt 2 ^ 2 = 2].  []
-- 증명: [sqrt 2]가 무리수임은 어렵지 않게 보일 수 있다. [sqrt 2 ^ sqrt 2]가 유리수라면
-- [a = b = sqrt 2]로 놓으면 된다. 그렇지 않으면 [sqrt 2 ^ sqrt 2]는 무리수다. 이 경우
-- [a = sqrt 2 ^ sqrt 2], [b = sqrt 2]로 놓으면
-- [a ^ b = sqrt 2 ^ (sqrt 2 * sqrt 2) = sqrt 2 ^ 2 = 2]이다. []
--
--     Do you see what happened here?  We used the excluded middle to
--     consider separately the cases where [sqrt 2 ^ sqrt 2] is rational
--     and where it is not, without knowing which one actually holds!
--     Because of this, we finish the proof knowing that such [a] and [b]
--     exist, but not being sure of their actual values.
-- 방금 증명을 돌아보자. [sqrt 2 ^ sqrt 2]가 유리수인지 실제로 판정하지 않고도 배중률에 기대어 두
-- 경우를 각각 다뤘다. 그래서 조건을 만족하는 [a], [b]가 존재한다는 사실은 알지만, 이 증명만으로는
-- 제시한 두 쌍 중 정확히 어느 쌍을 써야 할지 알 수 없다.
--
--     As useful as constructive logic is, it does have its limitations:
--     There are many statements that can easily be proven in classical
--     logic but that have only much more complicated constructive
--     proofs, and there are some that are known to have no constructive
--     proof at all!  Fortunately, like functional extensionality, the
--     excluded middle is known to be compatible with Rocq's logic,
--     allowing us to add it safely as an axiom. However, we will not
--     need to do so here: the results that we cover in Software
--     Foundations can be developed entirely within constructive logic at
--     negligible extra cost.
-- 구성 논리는 유용하지만 한계도 있다. 고전 논리에서는 쉽게 증명되는 명제가 구성 논리에서는 훨씬
-- 복잡한 증명을 필요로 하기도 하고, 아예 구성적 증명이 없다고 알려진 명제도 있다. 다행히 배중률도
-- 함수 외연성처럼 Rocq 논리와 양립하므로 공리로 추가할 수 있다. 하지만 이 책에서는 그럴 필요가
-- 없다. Software Foundations에서 다루는 결과는 별다른 추가 부담 없이 구성 논리 안에서 전개할 수
-- 있다.
--
--     It takes some practice to understand which proof techniques must
--     be avoided in constructive reasoning, but arguments by
--     contradiction, in particular, are infamous for leading to
--     non-constructive proofs. Here's a typical example: suppose that we
--     want to show that there exists [x] with some property [P], i.e.,
--     such that [P x].  We start by assuming that our conclusion is
--     false; that is, [~ exists x, P x]. From this premise, it is not
--     hard to derive [forall x, ~ P x].  If we manage to show that this
--     results in a contradiction, we arrive at an existence proof
--     without ever exhibiting a value of [x] for which [P x] holds!
-- 구성적 추론에서 어떤 증명 기법을 조심해야 하는지 익히려면 연습이 필요하다. 특히 귀류법을 쓰다
-- 보면 비구성적 증명으로 넘어가기 쉽다. 성질 [P]를 만족하는 [x], 즉 [P x]인 값이 존재함을 보이려
-- 한다고 하자. 결론이 거짓이라는 [~ exists x, P x]를 가정하면 [forall x, ~ P x]는 쉽게 얻는다.
-- 여기서 모순을 이끌어 낸 뒤 존재를 결론 내린다면, [P x]가 성립하는 [x] 값을 하나도 제시하지 않고
-- 증명을 끝낸 셈이다.
--
--     The technical flaw here, from a constructive standpoint, is that we
--     claimed to prove [exists x, P x] using a proof of [~ ~ (exists x, P x)].
--     Allowing ourselves to remove double negations from arbitrary
--     statements is equivalent to assuming the excluded middle law, as shown
--     in one of the exercises below.  Thus, this line of reasoning cannot be
--     encoded in Rocq without assuming additional axioms. *)
-- 구성적 관점에서 문제가 되는 단계는 [~ ~ (exists x, P x)]의 증명을 가지고 [exists x, P x]까지
-- 증명했다고 하는 것이다. 아래 연습문제에서 보듯 임의의 명제에서 이중 부정을 제거할 수 있다는
-- 원리는 배중률과 동치다. 따라서 추가 공리 없이는 이 추론을 Rocq로 옮길 수 없다.
--
-- (** **** Exercise: 3 stars, standard (excluded_middle_irrefutable)
-- **** 연습문제: 별 3개, 표준 (excluded_middle_irrefutable)
--
--     Proving the consistency of Rocq with the general excluded middle
--     axiom requires complicated reasoning that cannot be carried out
--     within Rocq itself.  However, the following theorem implies that it
--     is always safe to assume a decidability axiom (i.e., an instance
--     of excluded middle) for any _particular_ Prop [P].  Why?  Because
--     the negation of such an axiom leads to a contradiction.  If [~ (P
--     \/ ~P)] were provable, then by [de_morgan_not_or] as proved above,
--     [P /\ ~P] would be provable, which would be a contradiction. So, it
--     is safe to add [P \/ ~P] as an axiom for any particular [P].
-- 일반적인 배중률 공리와 Rocq의 논리를 함께 써도 일관적인지 증명하려면 Rocq 자체 안에서 수행할 수
-- 없는 복잡한 논증이 필요하다. 하지만 아래 정리에 따르면 특정한 명제 [P] 하나에 대한 판정 가능성,
-- 즉 그 [P]에 한정한 배중률을 공리로 가정하는 것은 언제나 안전하다. 그 공리를 부정하면 모순이 되기
-- 때문이다. 만약 [~ (P \/ ~P)]를 증명할 수 있다면 앞서 증명한 [de_morgan_not_or]를 통해 [P /\ ~P]도
-- 증명할 수 있어 모순이다. 그러므로 각 특정 [P]에 대해 [P \/ ~P]를 공리로 추가하는 것은 안전하다.
--
--     Succinctly: for any proposition P,
--         [Rocq is consistent ==> Rocq + (P \/ ~P) is consistent]. *)
-- 간단히 말해 임의의 개별 명제 P에 대해 [Rocq is consistent ==> Rocq + (P \/ ~P) is consistent]가
-- 성립한다.
--

/-! ### Exercise: 3 stars, standard (excluded_middle_irrefutable)

### 연습문제: 별 3개, 표준 (excluded_middle_irrefutable)
Lean은 `Classical.em`을 제공하지만 여기서는 쓰지 않고 증명한다. -/

theorem excluded_middle_irrefutable (P : Prop) : ¬¬(P ∨ ¬P) := by
  sorry

-- Theorem excluded_middle_irrefutable: forall (P : Prop),
--   ~ ~ (P \/ ~ P).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (not_exists_dist)
-- **** 연습문제: 별 3개, 심화 (not_exists_dist)
--
--     It is a theorem of classical logic that the following two
--     assertions are equivalent:
-- 고전 논리에서는 다음 두 주장이 동치라는 정리가 성립한다.
--
--     ~ (exists x, ~ P x)
--     forall x, P x
--
--     The [dist_not_exists] theorem above proves one side of this
--     equivalence. Interestingly, the other direction cannot be proved
--     in constructive logic. Your job is to show that it is implied by
--     the excluded middle. *)
-- 앞에서 [dist_not_exists]로 이 동치의 한 방향을 증명했다. 흥미롭게도 반대 방향은 구성 논리에서
-- 증명할 수 없다. 배중률을 가정하면 반대 방향도 따라 나온다는 것을 보여라.
--

/-! ### Exercise: 3 stars, advanced (not_exists_dist) -/
-- ### 연습문제: 별 3개, 심화 (not_exists_dist)

theorem not_exists_dist (em : ExcludedMiddle) {α : Type} (P : α → Prop) :
    ¬(∃ x, ¬P x) → (∀ x, P x) := by
  sorry

-- Theorem not_exists_dist :
--   excluded_middle ->
--   forall (X:Type) (P : X -> Prop),
--     ~ (exists x, ~ P x) -> (forall x, P x).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 5 stars, standard, optional (classical_axioms)
-- **** 연습문제: 별 5개, 표준, 선택 (classical_axioms)
--
--     For those who like a challenge, here is an exercise adapted from the
--     Coq'Art book by Bertot and Casteran (p. 123).  Each of the
--     following five statements, together with [excluded_middle], can be
--     considered as characterizing classical logic.  We can't prove any
--     of them in Rocq, but we can consistently add any _one_ of them as an
--     axiom if we wish to work in classical logic.
-- 도전적인 문제를 원하는 독자를 위해 Bertot와 Casteran의 _Coq'Art_ 123쪽에서 가져와 변형한 문제를
-- 소개한다. 다음 다섯 명제와 [excluded_middle]은 각각 고전 논리의 특징을 나타낸다. 어느 것도
-- Rocq의 기본 논리에서 증명할 수는 없지만 고전 논리를 사용하고 싶다면 이 중 어느 하나를 골라
-- 일관성 있게 공리로 추가할 수 있다.
--
--     To see this, prove that all six propositions (these five plus
--     [excluded_middle]) are equivalent.
-- 이를 확인하려면 여섯 명제, 곧 아래 다섯 명제와 [excluded_middle]이 모두 동치임을 증명하라.
--
--     Hint: Rather than considering all pairs of statements pairwise,
--     prove a single circular chain of implications that connects them
--     all. *)
-- 힌트: 모든 명제 쌍을 일일이 비교할 필요는 없다. 여섯 명제를 한 바퀴 도는 함의의 사슬을 증명하라.
--

/-! ### Exercise: 5 stars, standard, optional (classical_axioms)

### 연습문제: 별 5개, 표준, 선택 (classical_axioms)
아래 다섯 명제와 ExcludedMiddle이 서로 동치임을 보인다. -/

def PeirceLaw : Prop := ∀ P Q : Prop, ((P → Q) → P) → P

-- Definition peirce := forall P Q: Prop,
--   ((P -> Q) -> P) -> P.
--

def DoubleNegationElimination : Prop := ∀ P : Prop, ¬¬P → P

-- Definition double_negation_elimination := forall P:Prop,
--   ~~P -> P.
--

def DeMorganNotAndNot : Prop := ∀ P Q : Prop, ¬(¬P ∧ ¬Q) → P ∨ Q

-- Definition de_morgan_not_and_not := forall P Q:Prop,
--   ~(~P /\ ~Q) -> P \/ Q.
--

def ImpliesToOr : Prop := ∀ P Q : Prop, (P → Q) → (¬P ∨ Q)

-- Definition implies_to_or := forall P Q:Prop,
--   (P -> Q) -> (~P \/ Q).
--

def ConsequentiaMirabilis : Prop := ∀ P : Prop, (¬P → P) → P

-- Definition consequentia_mirabilis := forall P:Prop,
--   (~P -> P) -> P.
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* 2026-08-24 10:03 *)

/- 아래 함의들을 차례로 증명하면 어떤 명제에서 출발해도 다른 다섯 명제를 얻는다.
Lean에는 Classical.em이 있으므로 이 연습에서는 그 상수를 호출하지 않고 각 화살표의 전제를 사용한다. -/
theorem classical_axioms :
    (ExcludedMiddle → PeirceLaw) ∧
    (PeirceLaw → DoubleNegationElimination) ∧
    (DoubleNegationElimination → DeMorganNotAndNot) ∧
    (DeMorganNotAndNot → ImpliesToOr) ∧
    (ImpliesToOr → ConsequentiaMirabilis) ∧
    (ConsequentiaMirabilis → ExcludedMiddle) := by
  sorry

end LF.Logic
