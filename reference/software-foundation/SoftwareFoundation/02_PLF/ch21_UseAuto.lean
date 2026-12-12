import SoftwareFoundation.«02_PLF».ch01_Equiv
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».ch13_References
import SoftwareFoundation.«02_PLF».ch10_Sub

namespace PLF.UseAuto

-- (** * UseAuto: Theory and Practice of Automation in Rocq Proofs *)
-- * UseAuto: Rocq 증명 자동화의 이론과 실제
-- (* Chapter written and maintained by Arthur Chargueraud *)
-- 이 장은 Arthur Chargueraud가 집필하고 관리한다.
--
-- (** In a machine-checked proof, every single detail has to be
--     justified.  This can result in huge proof scripts. Fortunately,
--     Rocq comes with a proof-search mechanism and with several decision
--     procedures that enable the system to automatically synthesize
--     simple pieces of proof. Automation is very powerful when set up
--     appropriately. The purpose of this chapter is to explain the
--     basics of how automation works in Rocq.
-- 기계로 증명을 검사하려면 아무리 작은 단계라도 정당화해야 하므로 증명 스크립트가 길어질 수 있다.
-- 다행히 Rocq에는 증명 탐색과 여러 판정 절차가 있어 간단한 증명 조각은 자동으로 만들 수 있다. 잘
-- 설정하면 강력한 도구가 되는 자동화가 Rocq에서 어떻게 동작하는지 알아보자.
--
--     The chapter is organized in two parts. The first part focuses on a
--     general mechanism called "proof search." In short, proof search
--     consists in naively trying to apply lemmas and assumptions in all
--     possible ways. The second part describes "decision procedures",
--     which are tactics that are very good at solving proof obligations
--     that fall in some particular fragments of the logic of Rocq.
-- 전반부에서는 일반적인 증명 탐색을 다룬다. 보조정리와 가정을 가능한 방식으로 하나씩 적용해 보는
-- 방법이다. 후반부의 판정 절차는 Rocq 논리 중 특정 영역에 속한 증명 의무를 효과적으로 처리하는
-- 전술이다.
--
--     Many of the examples used in this chapter consist of small lemmas
--     that have been made up to illustrate particular aspects of automation.
--     These examples are completely independent from the rest of the Software
--     Foundations course. This chapter also contains some bigger examples
--     which are used to explain how to use automation in realistic proofs.
--     These examples are taken from other chapters of the course (mostly
--     from STLC), and the proofs that we present make use of the tactics
--     from the library [LibTactics.v], which is presented in the chapter
--     [UseTactics]. *)
-- 예제 대부분은 자동화의 한 가지 성질을 보여 주려고 만든 작은 보조정리로, 교재의 다른 장에
-- 의존하지 않는다. 실제 규모의 증명에서 자동화를 어떻게 쓰는지도 몇 가지 큰 예제로 살펴본다. 주로
-- STLC를 비롯한 다른 장에서 가져온 예제이며, [UseTactics] 장에서 소개하는 [LibTactics.v]
-- 라이브러리의 전술로 증명한다.
--
-- From Stdlib Require Import Arith.
--
-- Set Warnings "-parsing".
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- From PLF Require Import LibTactics.
-- From PLF Require Stlc.
-- From PLF Require Imp.
--
-- From Stdlib Require Import List.
--
--
-- (* ################################################################# *)
-- (** * Basic Features of Proof Search *)
-- * 증명 탐색의 기본 기능
--
-- (** The idea of proof search is to replace a sequence of tactics
--     applying lemmas and assumptions with a call to a single tactic,
--     for example [auto]. This form of proof automation saves a lot of
--     effort. It typically leads to much shorter proof scripts, and to
--     scripts that are typically more robust to change.  If one makes a
--     little change to a definition, a proof that exploits automation
--     probably won't need to be modified at all. Of course, using too
--     much automation is a bad idea.  When a proof script no longer
--     records the main arguments of a proof, it becomes difficult to fix
--     it when it gets broken after a change in a definition. Overall, a
--     reasonable use of automation is generally a big win, as it saves a
--     lot of time both in building proof scripts and in subsequently
--     maintaining those proof scripts. *)
-- 증명 탐색을 쓰면 보조정리와 가정을 차례로 적용하는 전술 여러 줄을 [auto] 같은 호출 하나로 바꿀
-- 수 있다. 스크립트를 짧게 쓰고 수정에 드는 수고도 덜 수 있다. 정의가 조금 바뀌어도 자동화를
-- 활용한 증명은 손볼 필요가 없을 수 있다. 다만 증명의 주요 논거까지 스크립트에서 사라지면 정의가
-- 바뀌어 증명이 깨졌을 때 고치기가 어렵다. 적당히 활용하면 증명을 처음 작성할 때와 유지할 때 모두
-- 시간을 크게 절약한다.
--
-- (* ================================================================= *)
-- (** ** Strength of Proof Search *)
-- ** 증명 탐색 전술의 능력
--
-- (** We are going to study four proof-search tactics: [auto], [eauto],
--     [iauto] and [jauto]. The tactics [auto] and [eauto] are builtin
--     in Rocq. The tactic [iauto] is a shorthand for the builtin tactic
--     [try solve [intuition eauto]]. The tactic [jauto] is defined in
--     the library [LibTactics], and simply performs some preprocessing
--     of the goal before calling [eauto]. The goal of this chapter is
--     to explain the general principles of proof search and to give
--     rule of thumbs for guessing which of the four tactics mentioned
--     above is best suited for solving a given goal.
-- 네 전술 [auto], [eauto], [iauto], [jauto]을 살펴본다. [auto]와 [eauto]는 Rocq의 내장 전술이고
-- [iauto]은 내장 전술 [try solve [intuition eauto]]의 약자다. [jauto]은 [LibTactics]
-- 라이브러리에서 정의하며 목표를 전처리한 뒤 [eauto]을 호출한다. 증명 탐색의 원리를 이해하고
-- 주어진 목표에 네 전술 중 무엇이 적합한지 가늠해 보자.
--
--     Proof search is a compromise between efficiency and
--     expressiveness, that is, a tradeoff between how complex goals the
--     tactic can solve and how much time the tactic requires for
--     terminating. The tactic [auto] builds proofs only by using the
--     basic tactics [reflexivity], [assumption], and [apply]. The tactic
--     [eauto] can also exploit [eapply]. The tactic [jauto] extends
--     [eauto] by being able to open conjunctions and existentials that
--     occur in the context.  The tactic [iauto] is able to deal with
--     conjunctions, disjunctions, and negation in a quite clever way;
--     however it is not able to open existentials from the context.
--     Also, [iauto] usually becomes very slow when the goal involves
--     several disjunctions.
-- 복잡한 목표를 해결하는 능력과 탐색을 마치는 데 걸리는 시간 사이에는 절충이 필요하다. [auto]은
-- 기본 전술 [reflexivity], [assumption], [apply]만으로 증명을 구성하지만 [eauto]는 [eapply]도 쓸
-- 수 있다. [jauto]은 [eauto]을 확장해 문맥의 논리곱과 존재 명제를 분해한다. [iauto]은
-- 논리곱·논리합·부정을 영리하게 다루지만 문맥의 존재 명제를 열지는 못하며, 목표에 논리합이 여럿
-- 있으면 [iauto]가 대개 매우 느려진다.
--
--     Note that proof search tactics never perform any rewriting
--     step (tactics [rewrite], [subst]), nor any case analysis on an
--     arbitrary data structure or property (tactics [destruct] and
--     [inversion]), nor any proof by induction (tactic [induction]). So,
--     proof search is really intended to automate the final steps from
--     the various branches of a proof. It is not able to discover the
--     overall structure of a proof. *)
-- 증명 탐색 전술은 [rewrite]이나 [subst]처럼 다시 쓰지 않으며, 임의의 자료구조나 성질을 [destruct]나
-- [inversion]으로 경우 분석하거나 [induction]로 귀납 증명하지도 않는다. 여러 증명 갈래의 마지막
-- 단계를 자동화하는 것이 목적이므로 증명의 전체 구조까지 스스로 찾아내지는 못한다.
--
-- (* ================================================================= *)
-- (** ** Basics *)
-- ** 기초
--
-- (** The tactic [auto] is able to solve a goal that can be proved
--     using a sequence of [intros], [apply], [assumption], and [reflexivity].
--     Two examples follow. The first one shows the ability for
--     [auto] to call [reflexivity] at any time. In fact, calling
--     [reflexivity] is always the first thing that [auto] tries to do. *)
-- [auto]은 [intros], [apply], [assumption], [reflexivity]를 차례로 써서 증명할 수 있는 목표를
-- 해결한다. 다음 두 예제 중 첫 번째는 [auto]가 어느 단계에서든 [reflexivity]을 호출할 수 있음을
-- 보여 준다. 실제로 [auto]이 맨 먼저 시도하는 일은 언제나 [reflexivity] 호출이다.
--
-- Lemma solving_by_reflexivity :
--   2 + 3 = 5.
-- Proof. auto. Qed.

theorem solving_by_reflexivity : 2 + 3 = 5 := rfl

--
-- (** The second example illustrates a proof where a sequence of
--     two calls to [apply] are needed. The goal is to prove that
--     if [Q n] implies [P n] for any [n] and if [Q n] holds for any [n],
--     then [P 2] holds. *)
-- 두 번째 예제에서는 [apply]을 두 번 연이어 호출해야 한다. 모든 [n]에 대해 [Q n]이면 [P n]이고
-- 모든 [n]에 대해 [Q n]가 성립한다는 가정에서 [P 2]을 증명하는 문제다.
--
-- Lemma solving_by_apply : forall (P Q : nat->Prop),
--   (forall n, Q n -> P n) ->
--   (forall n, Q n) ->
--   P 2.
-- Proof. auto. (* [info_auto] *) Qed.

theorem solving_by_apply (P Q : Nat → Prop)
    (h : ∀ n, Q n → P n) (q : ∀ n, Q n) : P 2 := h 2 (q 2)

--
-- (** If we are interested to see which proof [auto] came up with,
--     one possibility is to look at the generated proof-term,
--     using the command:
-- [auto]이 어떤 증명을 찾았는지 알아보려면 다음 명령으로 생성된 증명 항을 살펴볼 수 있다.
--
--        [Print solving_by_apply.]
--
--    The proof term is:
-- 생성된 증명 항은 다음과 같다.
--
--    [fun (P Q : nat -> Prop) (H : forall n : nat, Q n -> P n) (H0 : forall n : nat, Q n)
--      => H 2 (H0 2)]
--
--    This essentially means that [auto] applied the hypothesis [H]
--    (the first one), and then applied the hypothesis [H0] (the
--    second one).
-- [auto]이 첫 번째 가정 [H]을 적용하고 이어서 두 번째 가정 [H0]를 적용했다는 뜻이다.
--
--    A more practical approach is to invoke the tactic [info_auto], which
--    reveals the proof script that [auto] used to complete the proof. *)
-- 실제로는 [info_auto]을 호출하는 편이 편하다. [auto]이 증명을 끝내기 위해 사용한 스크립트를 보여
-- 준다.
--
-- (** The tactic [auto] can invoke [apply] but not [eapply]. So, [auto]
--     cannot exploit lemmas whose instantiation cannot be directly
--     deduced from the proof goal. To exploit such lemmas, one needs to
--     invoke the tactic [eauto], which is able to call [eapply].
-- [auto]은 [apply]을 호출할 수 있지만 [eapply]는 호출할 수 없다. 따라서 [auto]은 인자의 값을
-- 목표에서 바로 결정할 수 없는 보조정리를 활용하지 못한다. 그런 경우에는 [eapply]를 호출할 수 있는
-- [eauto]를 사용한다.
--
--     In the following example, the first hypothesis asserts that [P n]
--     is true when [Q m] is true for some [m], and the goal is to prove
--     that [Q 1] implies [P 2].  This implication follows directly from
--     the hypothesis by instantiating [m] as the value [1].  The
--     following proof script shows that [eauto] successfully solves the
--     goal, whereas [auto] is not able to do so. *)
-- 다음 예제의 첫 가정은 어떤 [m]에 대해 [Q m]이 참이면 [P n]도 참이라는 뜻이다. 목표는 [Q 1]이면
-- [P 2]임을 보이는 것이다. 가정에서 [m]를 [1]으로 구체화하면 이 함의가 바로 나온다. 아래
-- 스크립트에서는 [eauto]이 목표를 해결하지만 [auto]은 해결하지 못한다.
--
-- Lemma solving_by_eapply : forall (P Q : nat->Prop),
--   (forall n m, Q m -> P n) ->
--   Q 1 ->
--   P 2.
-- Proof. auto. eauto. Qed.

theorem solving_by_eapply (P Q : Nat → Prop)
    (h : ∀ n m, Q m → P n) (q : Q 1) : P 2 := h 2 1 q

--
--
-- (* ================================================================= *)
-- (** ** Conjunctions *)
-- ** 논리곱
--
-- (** So far, we've seen that [eauto] is stronger than [auto] in the
--     sense that it can deal with [eapply]. In the same way, we are going
--     to see how [jauto] and [iauto] are stronger than [auto] and [eauto]
--     in the sense that they provide better support for conjunctions. *)
-- 지금까지 [eapply]를 처리한다는 점에서 [eauto]이 [auto]보다 강함을 보았다. 이번에는 논리곱을 더
-- 잘 지원한다는 점에서 [jauto]과 [iauto]가 [auto]와 [eauto]보다 강함을 보자.
--
-- (** The tactics [auto] and [eauto] can prove a goal of the form
--     [F /\ F'], where [F] and [F'] are two propositions, as soon as
--     both [F] and [F'] can be proved in the current context.
--     An example follows. *)
-- [F]과 [F']가 명제일 때, 현재 문맥에서 [F]와 [F']를 각각 증명할 수 있으면 [auto]과 [eauto]은 목표
-- [F /\ F']를 증명할 수 있다. 다음이 그 예다.
--
-- Lemma solving_conj_goal : forall (P : nat->Prop) (F : Prop),
--   (forall n, P n) ->
--   F ->
--   F /\ P 2.
-- Proof. auto. Qed.

theorem solving_conj_goal (P : Nat → Prop) (F : Prop)
    (p : ∀ n, P n) (f : F) : F ∧ P 2 := ⟨f, p 2⟩

--
-- (** However, when an assumption is a conjunction, [auto] and [eauto]
--     are not able to exploit this conjunction. It can be quite
--     surprising at first that [eauto] can prove very complex goals but
--     that it fails to prove that [F /\ F'] implies [F]. The tactics
--     [iauto] and [jauto] are able to decompose conjunctions from the context.
--     Here is an example. *)
-- 반면 가정이 논리곱이면 [auto]과 [eauto]은 이를 활용하지 못한다. [eauto]가 복잡한 목표를 풀면서도
-- [F /\ F']에서 [F]가 따라온다는 간단한 명제를 풀지 못하는 점이 처음에는 뜻밖일 수 있다. [iauto]와
-- [jauto]은 다음처럼 문맥의 논리곱을 분해할 수 있다.
--
-- Lemma solving_conj_hyp : forall (F F' : Prop),
--   F /\ F' ->
--   F.
-- Proof. auto. eauto. jauto. (* or [iauto] *) Qed.
-- 또는 [iauto]

theorem solving_conj_hyp {F G : Prop} (h : F ∧ G) : F := h.1

--
-- (** The tactic [jauto] is implemented by first calling a
--     pre-processing tactic called [jauto_set], and then calling
--     [eauto]. So, to understand how [jauto] works, one can directly
--     call the tactic [jauto_set]. *)
-- [jauto]은 먼저 전처리 전술 [jauto_set]을 호출한 뒤 [eauto]를 호출하도록 구현되어 있다. 따라서
-- [jauto]의 동작을 이해하려면 [jauto_set]를 직접 호출해 보면 된다.
--
-- Lemma solving_conj_hyp' : forall (F F' : Prop),
--   F /\ F' ->
--   F.
-- Proof. intros. jauto_set. eauto. Qed.

theorem solving_conj_hyp' {F G : Prop} (h : F ∧ G) : F := by grind

--
-- (** Next is a more involved goal that can be solved by [iauto] and
--     [jauto]. *)
-- 다음은 [iauto]과 [jauto]이 해결할 수 있는 조금 더 복잡한 목표다.
--
-- Lemma solving_conj_more : forall (P Q R : nat->Prop) (F : Prop),
--   (F /\ (forall n m, (Q m /\ R n) -> P n)) ->
--   (F -> R 2) ->
--   Q 1 ->
--   P 2 /\ F.
-- Proof. jauto. (* or [iauto] *) Qed.
-- 또는 [iauto]

theorem solving_conj_more (P Q R : Nat → Prop) (F : Prop)
    (h : F ∧ ∀ n m, Q m ∧ R n → P n) (r : F → R 2) (q : Q 1) : P 2 ∧ F :=
  ⟨h.2 2 1 ⟨q, r h.1⟩, h.1⟩

--
-- (** The strategy of [iauto] and [jauto] is to run a global analysis of
--     the top-level conjunctions, and then call [eauto].  For this
--     reason, those tactics are not good at dealing with conjunctions
--     that occur as the conclusion of some universally quantified
--     hypothesis. The following example illustrates a general weakness
--     of Rocq proof search mechanisms. *)
-- [iauto]과 [jauto]은 최상위의 논리곱들을 먼저 전체적으로 분석하고 [eauto]를 호출한다. 그래서 전칭
-- 양화된 가정의 결론에 놓인 논리곱은 잘 다루지 못한다. 다음 예제는 Rocq 증명 탐색에 널리 나타나는
-- 약점을 보여 준다.
--
-- Lemma solving_conj_hyp_forall : forall (P Q : nat->Prop),
--   (forall n, P n /\ Q n) ->
--   P 2.
-- Proof.
--   auto. eauto. iauto. jauto.
--   (* Nothing works, so we have to do some of the work by hand *)
-- 어느 전술도 통하지 않아 일부 단계를 직접 수행해야 한다.
--   intros. destruct (H 2). auto.
-- Qed.

theorem solving_conj_hyp_forall (P Q : Nat → Prop)
    (h : ∀ n, P n ∧ Q n) : P 2 := (h 2).1

--
-- (** This situation is slightly disappointing, since automation is
--     able to prove the following goal, which is very similar. The
--     only difference is that the universal quantification has been
--     distributed over the conjunction. *)
-- 조금 아쉬운 점은 아주 비슷한 다음 목표는 자동화가 증명한다는 것이다. 전칭 양화를 논리곱의 각
-- 성분에 분배했다는 점만 다르다.
--
-- Lemma solved_by_jauto : forall (P Q : nat->Prop) (F : Prop),
--   (forall n, P n) /\ (forall n, Q n) ->
--   P 2.
-- Proof. jauto. (* or [iauto] *) Qed.
-- 또는 [iauto]

theorem solved_by_jauto (P Q : Nat → Prop) (_F : Prop)
    (h : (∀ n, P n) ∧ (∀ n, Q n)) : P 2 := h.1 2

--
-- (* ================================================================= *)
-- (** ** Disjunctions *)
-- ** 논리합
--
-- (** The tactics [auto] and [eauto] can handle disjunctions that
--     occur in the goal. *)
-- [auto]과 [eauto]은 목표에 나오는 논리합을 처리할 수 있다.
--
-- Lemma solving_disj_goal : forall (F F' : Prop),
--   F ->
--   F \/ F'.
-- Proof. auto. Qed.

theorem solving_disj_goal {F G : Prop} (h : F) : F ∨ G := Or.inl h

--
-- (** However, only [iauto] is able to automate reasoning on the
--     disjunctions that appear in the context. For example, [iauto] can
--     prove that [F \/ F'] entails [F' \/ F]. *)
-- 하지만 문맥에 있는 논리합을 대상으로 자동으로 추론할 수 있는 것은 [iauto]뿐이다. 예를 들어
-- [iauto]은 [F \/ F']로부터 [F' \/ F]이 따라옴을 증명한다.
--
-- Lemma solving_disj_hyp : forall (F F' : Prop),
--   F \/ F' ->
--   F' \/ F.
-- Proof. auto. eauto. jauto. iauto. Qed.

theorem solving_disj_hyp {F G : Prop} (h : F ∨ G) : G ∨ F :=
  h.elim Or.inr Or.inl

--
-- (** More generally, [iauto] can deal with complex combinations of
--     conjunctions, disjunctions, and negations. Here is an example. *)
-- 더 일반적으로 [iauto]은 논리곱, 논리합, 부정이 복잡하게 얽힌 식도 처리한다. 다음 예제를 보자.
--
-- Lemma solving_tauto : forall (F1 F2 F3 : Prop),
--   ((~F1 /\ F3) \/ (F2 /\ ~F3)) ->
--   (F2 -> F1) ->
--   (F2 -> F3) ->
--   ~F2.
-- Proof. iauto. Qed.

theorem solving_tauto (A B C : Prop) (h : (¬ A ∧ C) ∨ (B ∧ ¬ C))
    (ba : B → A) (bc : B → C) : ¬ B := by grind

--
-- (** However, the ability of [iauto] to automatically perform a case
--     analysis on disjunctions comes with a downside: [iauto] may be
--     very slow. If the context involves several hypotheses with
--     disjunctions, [iauto] typically generates an exponential number of
--     subgoals on which [eauto] is called. One major advantage of [jauto]
--     compared with [iauto] is that it never spends time performing this
--     kind of case analyses. *)
-- [iauto]이 논리합을 자동으로 경우 분석하는 데에는 대가가 따른다. [iauto]이 매우 느려질 수 있다.
-- 문맥의 여러 가정에 논리합이 있으면 [iauto]는 대개 지수적으로 늘어나는 하위 목표를 만들고 각각에
-- [eauto]을 호출한다. [jauto]가 [iauto]에 비해 갖는 큰 장점은 이런 분석에 시간을 쓰지 않는다는
-- 점이다.
--
-- (* ================================================================= *)
-- (** ** Existentials *)
-- ** 존재 명제
--
-- (** The tactics [eauto], [iauto], and [jauto] can prove goals whose
--     conclusion is an existential. For example, if the goal is [exists
--     x, f x], the tactic [eauto] introduces an existential variable,
--     say [?25], in place of [x]. The remaining goal is [f ?25], and
--     [eauto] tries to solve this goal, allowing itself to instantiate
--     [?25] with any appropriate value. For example, if an assumption
--     [f 2] is available, then the variable [?25] gets instantiated with
--     [2] and the goal is solved, as shown below. *)
-- [eauto], [iauto], [jauto]는 결론이 존재 명제인 목표를 증명할 수 있다. 예를 들어 목표가
-- [exists x, f x]이면 [eauto]가 [x] 자리에 [?25] 같은 존재변수를 도입한다. 남은 목표 [f ?25]을
-- 해결하면서 [eauto]은 [?25]에 적절한 값을 대입할 수 있다. 아래처럼 가정 [f 2]이 있으면 [?25]을
-- [2]로 정해 목표를 닫는다.
--
-- Lemma solving_exists_goal : forall (f : nat->Prop),
--   f 2 ->
--   exists x, f x.
-- Proof.
--   auto. (* observe that [auto] does not deal with existentials, *)
-- [auto]은 존재 명제를 다루지 못한다.
--   eauto. (* whereas [eauto], [iauto] and [jauto] solve the goal *)
-- 반면 [eauto], [iauto], [jauto]는 이 목표를 푼다.
-- Qed.

theorem solving_exists_goal (f : Nat → Prop) (h : f 2) : ∃ x, f x := ⟨2, h⟩

--
-- (** A major strength of [jauto] over the other proof search tactics is
--     that it is able to exploit the existentially-quantified
--     hypotheses, i.e., those of the form [exists x, P]. *)
-- [jauto]이 다른 탐색 전술보다 특히 잘하는 일은 [exists x, P] 꼴로 존재 양화된 가정을 활용하는
-- 것이다.
--
-- Lemma solving_exists_hyp : forall (f g : nat->Prop),
--   (forall x, f x -> g x) ->
--   (exists a, f a) ->
--   (exists a, g a).
-- Proof.
--   auto. eauto. iauto. (* All of these tactics fail, *)
-- 이 전술들은 모두 실패한다.
--   jauto.              (* whereas [jauto] succeeds. *)
-- 반면 [jauto]은 성공한다.
--   (* For the details, run [intros. jauto_set. eauto] *)
-- 자세한 동작은 [intros. jauto_set. eauto]을 실행해 살펴보자.
-- Qed.

theorem solving_exists_hyp (f g : Nat → Prop) (h : ∀ x, f x → g x)
    (w : ∃ x, f x) : ∃ x, g x := by
  obtain ⟨x, hx⟩ := w
  exact ⟨x, h x hx⟩

--
-- (* ================================================================= *)
-- (** ** Negation *)
-- ** 부정
--
-- (** The tactics [auto] and [eauto] suffer from some limitations with
--     respect to the manipulation of negations, mostly related to the
--     fact that negation, written [~ P], is defined as [P -> False] but
--     that the unfolding of this definition is not performed
--     automatically. Consider the following example. *)
-- [auto]과 [eauto]은 부정을 처리할 때 제약이 있다. 주된 이유는 [~ P]로 쓴 부정의 정의가
-- [P -> False]인데도 자동으로 펼치지 않기 때문이다. 다음 예제를 보자.
--
-- Lemma negation_study_1 : forall (P : nat->Prop),
--   P 0 ->
--   (forall x, ~ P x) ->
--   False.
-- Proof.
--   intros P H0 HX.
--   eauto. (* It fails to see that [HX] applies *)
-- [HX]을 적용할 수 있다는 것을 알아채지 못한다.
--   unfold not in *. eauto.
-- Qed.

theorem negation_study_1 (P : Nat → Prop) (h : P 0) (n : ∀ x, ¬ P x) : False :=
  n 0 h

--
-- (** For this reason, the tactics [iauto] and [jauto] systematically
--     invoke [unfold not in *] as part of their pre-processing. So,
--     they are able to solve the previous goal right away. *)
-- 이 때문에 [iauto]과 [jauto]은 전처리 과정에서 항상 [unfold not in *]를 호출한다. 덕분에 앞의
-- 목표를 곧바로 해결한다.
--
-- Lemma negation_study_2 : forall (P : nat->Prop),
--   P 0 ->
--   (forall x, ~ P x) ->
--   False.
-- Proof. jauto. (* or [iauto] *) Qed.
-- 또는 [iauto]

theorem negation_study_2 (P : Nat → Prop) (p : P 0) (h : ∀ x, ¬ P x) : False := h 0 p

--
-- (** We will come back later on to the behavior of proof search with
--     respect to the unfolding of definitions. *)
-- 증명 탐색이 정의를 펼치는 방식은 뒤에서 다시 살펴보자.
--
-- (* ================================================================= *)
-- (** ** Equalities *)
-- ** 등식
--
-- (** Rocq's proof-search feature is not good at exploiting equalities.
--     It can do very basic operations, like exploiting reflexivity
--     and symmetry, but that's about it. Here is a simple example
--     that [auto] can solve, by first calling [symmetry] and then
--     applying the hypothesis. *)
-- Rocq의 증명 탐색은 등식 추론에 강하지 않다. 반사성과 대칭성을 활용하는 정도의 기본 연산을
-- 처리한다. 다음 간단한 예제에서 [auto]은 먼저 [symmetry]을 호출한 뒤 가정을 적용한다.
--
-- Lemma equality_by_auto : forall (f g : nat->Prop),
--   (forall x, f x = g x) ->
--   g 2 = f 2.
-- Proof. auto. Qed.

theorem equality_by_auto (f g : Nat → Prop) (h : ∀ x, f x = g x) : g 2 = f 2 := (h 2).symm

--
-- (** To automate more advanced reasoning on equalities, one should
--     rather try to use the tactic [congruence], which is presented at
--     the end of this chapter in the "Decision Procedures" section. *)
-- 등식에 관한 더 복잡한 추론을 자동화하려면 이 장 끝의 판정 절차 절에서 소개하는 [congruence]을
-- 사용해 보자.
--
-- (* ################################################################# *)
-- (** * How Proof Search Works *)
-- * 증명 탐색의 동작 원리
--
-- (* ================================================================= *)
-- (** ** Search Depth *)
-- ** 탐색 깊이
--
-- (** The tactic [auto] works as follows.  It first tries to call
--     [reflexivity] and [assumption]. If one of these calls solves the
--     goal, the job is done. Otherwise [auto] tries to apply the most
--     recently introduced assumption that can be applied to the goal
--     without producing an error. This application produces
--     subgoals. There are two possible cases. If the sugboals produced
--     can be solved by a recursive call to [auto], then the job is done.
--     Otherwise, if this application produces at least one subgoal that
--     [auto] cannot solve, then [auto] starts over by trying to apply
--     the second most recently introduced assumption. It continues in a
--     similar fashion until it finds a proof or until no assumption
--     remains to be tried.
-- [auto]은 먼저 [reflexivity]과 [assumption]를 호출해 본다. 어느 쪽이든 목표를 닫으면 끝난다.
-- 아니면 [auto]은 오류 없이 적용할 수 있는 가정 중 가장 최근에 도입한 것을 현재 목표에 적용한다.
-- 여기서 생성된 하위 목표가 [auto]의 재귀 호출로 모두 풀리면 성공이다. [auto]가 풀지 못하는 하위
-- 목표가 하나라도 생기면 [auto]은 되돌아가 두 번째로 최근의 가정을 시도한다. 증명을 찾거나 더
-- 시도할 가정이 없을 때까지 이 과정을 반복한다.
--
--     It is very important to have a clear idea of the backtracking
--     process involved in the execution of the [auto] tactic; otherwise
--     its behavior can be quite puzzling. For example, [auto] is not
--     able to solve the following triviality. *)
-- [auto] 실행 중 일어나는 되추적을 이해해야 그 동작을 설명할 수 있다. 가령 [auto]은 다음처럼
-- 자명해 보이는 명제도 해결하지 못한다.
--
-- Lemma search_depth_0 :
--   True /\ True /\ True /\ True /\ True /\ True.
-- Proof.
--   auto.
-- Abort.

-- 탐색에 사용할 규칙을 두 개로 고정하면 깊이 제한의 효과를 따로 관찰할 수 있다.
theorem search_depth_0 : True ∧ True ∧ True ∧ True ∧ True ∧ True := by
  fail_if_success solve_by_elim (maxDepth := 2) only [And.intro, True.intro]
  solve_by_elim (maxDepth := 12) only [And.intro, True.intro]

--
-- (** The reason [auto] fails to solve the goal is because there are
--     too many conjunctions. If there had been only five of them, [auto]
--     would have successfully solved the proof, but six is too many.
--     The tactic [auto] limits the number of lemmas and hypotheses
--     that can be applied in a proof, so as to ensure that the proof
--     search eventually terminates. By default, the maximal number
--     of steps is five. One can specify a different bound, writing
--     for example [auto 6] to search for a proof involving at most
--     six steps. For example, [auto 6] would solve the previous lemma.
--     (Similarly, one can invoke [eauto 6] or [intuition eauto 6].)
--     The argument [n] of [auto n] is called the "search depth."
--     The tactic [auto] is simply defined as a shorthand for [auto 5].
-- [auto]이 실패한 이유는 논리곱이 너무 많아서다. 다섯 개면 [auto]이 성공하지만 여섯 개는 한도를
-- 넘는다. [auto]는 종료를 보장하기 위해 증명에서 적용할 수 있는 보조정리와 가정의 단계 수를
-- 제한한다. 기본 최댓값은 5다. 예를 들어 [auto 6]으로 최대 여섯 단계까지 탐색하게 할 수 있고, 앞의
-- 보조정리는 [auto 6]로 풀린다. [eauto 6]나 [intuition eauto 6]도 마찬가지로 호출할 수 있다.
-- [auto n]의 인자 [n]을 ‘탐색 깊이’라고 한다. [auto]는 [auto 5]의 약자다.
--
--     The behavior of [auto n] can be summarized as follows. It first
--     tries to solve the goal using [reflexivity] and [assumption]. If
--     this fails, it tries to apply a hypothesis (or a lemma that has
--     been registered in the hint database), and this application
--     produces a number of sugoals. The tactic [auto (n-1)] is then
--     called on each of those subgoals. If all the subgoals are solved,
--     the job is completed, otherwise [auto n] tries to apply a
--     different hypothesis.
-- [auto n]은 먼저 [reflexivity]과 [assumption]로 목표를 해결하려 한다. 실패하면 가정 또는 힌트
-- 데이터베이스에 등록된 보조정리를 적용해 하위 목표를 얻고 각각에 [auto (n-1)]을 호출한다. 모두
-- 풀리면 끝나고, 아니면 [auto n]가 다른 가정을 시도한다.
--
--     During the process, [auto n] calls [auto (n-1)], which in turn
--     might call [auto (n-2)], and so on. The tactic [auto 0] only
--     tries [reflexivity] and [assumption], and does not try to apply
--     any lemma. Overall, this means that when the maximal number of
--     steps allowed has been exceeded, the [auto] tactic stops searching
--     and backtracks to try and investigate other paths. *)
-- 이 과정에서 [auto n]은 [auto (n-1)]을, [auto (n-1)]은 다시 [auto (n-2)]를 호출하는 식으로 깊이를
-- 줄인다. [auto 0]은 [reflexivity]와 [assumption]만 시도하고 어떤 보조정리도 적용하지 않는다.
-- 허용된 최대 단계 수를 넘기면 [auto]은 이 경로의 탐색을 중단하고 되돌아가 다른 경로를 살핀다.
--
-- (** The following lemma admits a unique proof that involves exactly
--     three steps. So, [auto n] proves this goal iff [n] is greater than
--     three. *)
-- 다음 보조정리에는 정확히 세 단계를 거치는 유일한 증명이 있다. 따라서 [auto n]은 [n]이 3보다 클
-- 때, 그리고 그때에만 목표를 증명한다.
--
-- Lemma search_depth_1 : forall (P : nat->Prop),
--   P 0 ->
--   (P 0 -> P 1) ->
--   (P 1 -> P 2) ->
--   (P 2).
-- Proof.
--   auto 0. (* does not find the proof *)
-- 증명을 찾지 못한다.
--   auto 1. (* does not find the proof *)
-- 증명을 찾지 못한다.
--   auto 2. (* does not find the proof *)
-- 증명을 찾지 못한다.
--   auto 3. (* finds the proof *)
-- 증명을 찾는다.
--           (* more generally, [auto n] solves the goal if [n >= 3] *)
-- 더 일반적으로 [n >= 3]이면 [auto n]이 목표를 해결한다.
-- Qed.

theorem search_depth_1 (P : Nat → Prop) (p : P 0) (h₁ : P 0 → P 1)
    (h₂ : P 1 → P 2) : P 2 := h₂ (h₁ p)

--
-- (** We can generalize the example by introducing an assumption
--     asserting that [P k] is derivable from [P (k-1)] for all [k],
--     and keep the assumption [P 0]. The tactic [auto], which is the
--     same as [auto 5], is able to derive [P k] for all values of [k]
--     less than 5. For example, it can prove [P 4]. *)
-- 모든 [k]에 대해 [P (k-1)]로부터 [P k]을 유도할 수 있다는 가정을 추가하고 가정 [P 0]을 유지해
-- 예제를 일반화해 보자. [auto 5]와 같은 [auto]는 [k]이 5 미만이면 모든 [k]에 대해 [P k]을 유도할
-- 수 있다. 예를 들어 [P 4]을 증명한다.
--
-- Lemma search_depth_3 : forall (P : nat->Prop),
--   (* Hypothesis H1: *) (P 0) ->
--   (* Hypothesis H2: *) (forall k, P (k - 1) -> P k) ->
--   (* Goal:          *) (P 4).
-- 목표
-- Proof. auto. Qed.

theorem search_depth_3 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 4 := step 4 (step 3 (step 2 (step 1 p)))

--
-- (** However, to prove [P 5], one needs to call at least [auto 6]. *)
-- 하지만 [P 5]을 증명하려면 적어도 [auto 6]은 호출해야 한다.
--
-- Lemma search_depth_4 : forall (P : nat->Prop),
--   (* Hypothesis H1: *) (P 0) ->
--   (* Hypothesis H2: *) (forall k, P (k - 1) -> P k) ->
--   (* Goal:          *) (P 5).
-- 목표
-- Proof. auto. auto 6. Qed.

theorem search_depth_4 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 5 := step 5 (search_depth_3 P p step)

--
-- (** Because [auto] looks for proofs at a limited depth, there are
--     cases where [auto] can prove a goal [F] and can prove a goal
--     [F'] but cannot prove [F /\ F']. In the following example,
--     [auto] can prove [P 4] but it is not able to prove [P 4 /\ P 4],
--     because the splitting of the conjunction consumes one proof step.
--     To prove the conjunction, one needs to increase the search depth,
--     using at least [auto 6]. *)
-- [auto]은 제한된 깊이만 탐색한다. 그래서 [auto]이 [F]와 [F']을 각각 증명하면서도 [F /\ F']는
-- 증명하지 못할 수 있다. 다음 예제에서 [auto]는 [P 4]을 증명하지만 [P 4 /\ P 4]은 증명하지 못한다.
-- 논리곱을 나누는 데 한 단계를 쓰기 때문이다. 이 논리곱을 증명하려면 적어도 [auto 6]까지 탐색
-- 깊이를 늘려야 한다.
--
-- Lemma search_depth_5 : forall (P : nat->Prop),
--   (* Hypothesis H1: *) (P 0) ->
--   (* Hypothesis H2: *) (forall k, P (k - 1) -> P k) ->
--   (* Goal:          *) (P 4 /\ P 4).
-- 목표
-- Proof. auto. auto 6. Qed.

theorem search_depth_5 (P : Nat → Prop) (p : P 0) (step : ∀ k, P (k - 1) → P k) :
    P 4 ∧ P 4 := let h := search_depth_3 P p step; ⟨h, h⟩

--
-- (* ================================================================= *)
-- (** ** Backtracking *)
-- ** 되추적
--
-- (** In the previous section, we have considered proofs where
--     at each step there was a unique assumption that [auto]
--     could apply. In general, [auto] can have several choices
--     at every step. The strategy of [auto] consists of trying all
--     of the possibilities (using a depth-first search exploration).
-- 앞 절의 증명에서는 각 단계마다 [auto]이 적용할 수 있는 가정이 하나뿐이었다. 보통은 각 단계에서
-- [auto]에 여러 선택지가 있다. [auto]는 깊이 우선 탐색으로 가능한 선택을 모두 시도한다.
--
--     To illustrate how automation works, we are going to extend the
--     previous example with an additional assumption asserting that
--     [P k] is also derivable from [P (k + 1)]. Adding this hypothesis
--     offers a new possibility that [auto] could consider at every step.
-- 앞의 예제에 [P (k + 1)]로부터도 [P k]을 유도할 수 있다는 가정을 추가해 자동화가 어떻게
-- 작동하는지 보자. 가정을 하나 더 넣으면 [auto]가 각 단계에서 살필 선택지가 하나씩 늘어난다.
--
--     There exists a special commands, named [info_auto] and [info_eauto],
--     that one can use to see what tactics [auto] uses to solve a goal.
--     There also exists more verbose commands, named [debug auto] and
--     [debug eauto], that one can use for tracing all the steps that
--     considered during a proof-search. *)
-- [auto]가 목표를 해결하는 데 사용한 전술은 [info_auto]과 [info_eauto] 명령으로 볼 수 있다. 증명
-- 탐색이 고려한 단계 전체를 자세히 추적하려면 [debug auto]과 [debug eauto]를 쓴다.
--
-- Lemma working_of_auto_1 : forall (P : nat->Prop),
--   (* Hypothesis H1: *) (P 0) ->
--   (* Hypothesis H2: *) (forall k, P (k - 1) -> P k) ->
--   (* Hypothesis H3: *) (forall k, P (k + 1) -> P k) ->
--   (* Goal:          *) (P 2).
-- 목표
-- (* Uncomment "debug" in the following line to see the debug trace: *)
-- 실행 흔적을 보려면 다음 줄의 "debug"에서 주석을 풀자.
-- Proof. intros P H1 H2 H3. (* debug *) auto. Qed.

theorem working_of_auto_1 (P : Nat → Prop) (p : P 0) (up : ∀ k, P (k - 1) → P k)
    (_down : ∀ k, P (k + 1) → P k) : P 2 := up 2 (up 1 p)

--
-- (** The output message produced by [debug eauto] is as follows.
-- [debug eauto]이 출력한 메시지는 다음과 같다.
--
--   1 depth=5
--   1.1 depth=4 simple apply H2
--   1.1.1 depth=3 simple apply H2
--   1.1.1.1 depth=3 exact H1
--
--     The depth indicates the value of [n] with which [eauto n] is
--     called. The tactics shown in the message indicate that the first
--     thing that [eauto] has tried to do is to apply [H2]. The effect of
--     applying [H2] is to replace the goal [P 2] with the goal [P 1].
--     Then, again, [H2] has been applied, changing the goal [P 1] into
--     [P 0]. At that point, the goal was exactly the hypothesis [H1].
-- depth는 [eauto n]을 호출할 때의 [n] 값이다. 출력된 전술을 보면 [eauto]는 처음에 [H2]을 적용해
-- 보았다. [H2]를 적용하자 목표가 [P 2]에서 [P 1]으로 바뀌었고, 다시 [H2]을 적용하자 [P 1]에서
-- [P 0]가 되었다. 이때 목표는 가정 [H1]과 정확히 일치했다.
--
--     It seems that [eauto] was quite lucky there, as it never even
--     tried to use the hypothesis [H3] at any time. The reason is that
--     [auto] always tried to use the [H2] first. So, let's permute
--     the hypotheses [H2] and [H3] and see what happens. *)
-- [eauto]은 [H3]을 한 번도 시도하지 않고 성공했으니 운이 좋았던 것처럼 보인다. 실제로는 [auto]가
-- 항상 [H2]을 먼저 시도하기 때문이다. 가정 [H2]와 [H3]의 순서를 바꿔 보자.
--
-- Lemma working_of_auto_2 : forall (P : nat->Prop),
--   (* Hypothesis H1: *) (P 0) ->
--   (* Hypothesis H3: *) (forall k, P (k + 1) -> P k) ->
--   (* Hypothesis H2: *) (forall k, P (k - 1) -> P k) ->
--   (* Goal:          *) (P 2).
-- 목표
-- Proof. intros P H1 H3 H2. (* debug *) auto. Qed.

theorem working_of_auto_2 (P : Nat → Prop) (p : P 0) (_down : ∀ k, P (k + 1) → P k)
    (up : ∀ k, P (k - 1) → P k) : P 2 := up 2 (up 1 p)

--
-- (** This time, the output message suggests that the proof search
--     investigates many possibilities. If we print the proof term:
-- 이번 출력에서는 많은 가능성을 탐색한 것으로 보인다. 증명 항을 출력하면 다음과 같다.
--
--       [Print working_of_auto_2.]
--
--     we observe that the proof term refers to [H3]. Thus the proof
--     is not the simplest one, since only [H2] and [H1] are needed.
-- 증명 항이 [H3]을 참조한다. [H2]과 [H1]만으로 충분하므로 가장 단순한 증명은 아니다.
--
--     In turns out that the proof goes through the proof obligation [P 3],
--     even though it is not required to do so. The following tree drawing
--     describes all the goals that [eauto] has been going through.
-- 실제로는 불필요한 증명 의무 [P 3]까지 거쳤다. 다음 트리는 [eauto]이 방문한 목표 전부를 보여
-- 준다.
--
--     |5||4||3||2||1||0| -- below, tabulation indicates the depth
--
--     [P 2]
--     -> [P 3]
--        -> [P 4]
--           -> [P 5]
--              -> [P 6]
--                 -> [P 7]
--                 -> [P 5]
--              -> [P 4]
--                 -> [P 5]
--                 -> [P 3]
--           --> [P 3]
--              -> [P 4]
--                 -> [P 5]
--                 -> [P 3]
--              -> [P 2]
--                 -> [P 3]
--                 -> [P 1]
--        -> [P 2]
--           -> [P 3]
--              -> [P 4]
--                 -> [P 5]
--                 -> [P 3]
--              -> [P 2]
--                 -> [P 3]
--                 -> [P 1]
--           -> [P 1]
--              -> [P 2]
--                 -> [P 3]
--                 -> [P 1]
--              -> [P 0]
--                 -> !! Done !!
--
--     The first few lines read as follows. To prove [P 2], [eauto 5]
--     has first tried to apply [H3], producing the subgoal [P 3].
--     To solve it, [eauto 4] has tried again to apply [H3], producing
--     the goal [P 4]. Similarly, the search goes through [P 5], [P 6]
--     and [P 7]. When reaching [P 7], the tactic [eauto 0] is called
--     but as it is not allowed to try and apply any lemma, it fails.
--     So, we come back to the goal [P 6], and try this time to apply
--     hypothesis [H2], producing the subgoal [P 5]. Here again,
--     [eauto 0] fails to solve this goal.
-- 첫 줄들은 다음과 같이 읽는다. [P 2]을 증명하기 위해 [eauto 5]이 먼저 [H3]를 적용해 하위 목표
-- [P 3]을 얻었다. [eauto 4]는 다시 [H3]를 적용해 목표 [P 4]을 얻는다. 같은 방식으로 [P 5], [P 6],
-- [P 7]를 지난다. [P 7]에서 [eauto 0]을 호출하지만 더는 보조정리를 적용할 수 없으므로 실패한다.
-- [P 6]로 돌아와 이번에는 [H2]을 적용해 하위 목표 [P 5]를 얻지만 [eauto 0]가 또다시 실패한다.
--
--     The process goes on and on, until backtracking to [P 3] and trying
--     to apply [H3] three times in a row, going through [P 2] and [P 1]
--     and [P 0]. This search tree explains why [eauto] came up with a
--     proof term starting with an application of [H3]. *)
-- 탐색이 이어지다 [P 3]까지 되돌아온 뒤 [H3]을 연속 세 번 적용해 [P 2], [P 1], [P 0]를 거친다. 이
-- 탐색 트리를 보면 [eauto]가 왜 [H3]을 적용하는 것으로 시작하는 증명 항을 만들었는지 알 수 있다.
--
-- (* ================================================================= *)
-- (** ** Adding Hints *)
-- ** 힌트 추가
--
-- (** By default, [auto] (and [eauto]) only tries to apply the
--     hypotheses that appear in the proof context. There are three
--     possibilities for telling [auto] to exploit a lemma that have
--     been proved previously: either add the lemma as a on-the-fly
--     hint with [auto using lemma]; or add the lemma as an assumption
--     just before calling [auto]; or add the lemma as a hint, so
--     that it can be used by every calls to [auto].
-- 기본적으로 [auto]과 [eauto]은 증명 문맥의 가정만 적용하려고 한다. 앞에서 증명한 보조정리를
-- [auto]가 활용하게 하는 방법은 세 가지다. [auto using lemma]으로 그 자리에서 힌트를 주거나,
-- [auto] 호출 직전에 가정으로 추가하거나, 이후 모든 [auto] 호출이 쓸 수 있게 힌트로 등록한다.
--
--     The first and second possibilities are useful to have [auto] exploit a
--     lemma that only serves at this particular point. Note: to add a lemma
--     as an hypothesis, one can type [generalize mylemma; intro], or simply
--     [lets: mylemma], if using [LibTactics.v].
-- 처음 두 방법은 그 자리에서만 쓸 보조정리를 [auto]에 알려 줄 때 적합하다. 가정으로 추가하려면
-- [generalize mylemma; intro]을 쓰거나 [LibTactics.v]을 사용할 때는 간단히 [lets: mylemma]를 쓴다.
--
--     The third possibility is useful for lemmas that need to be exploited
--     accross several lemmas. The syntax for adding a lemma as a hint is
--     [Hint Resolve mylemma]. For example: *)
-- 세 번째 방법은 여러 보조정리를 증명할 때 두루 사용하는 결과에 유용하다. 보조정리를 힌트로
-- 등록하는 문법은 [Hint Resolve mylemma]이다. 예를 들어 보자.
--
-- Lemma nat_le_refl : forall (x:nat), x <= x.
-- Proof. apply le_n. Qed.

theorem nat_le_refl (x : Nat) : x ≤ x := Nat.le_refl x

--
-- Local Hint Resolve nat_le_refl : core.
--
-- (** The standard library adds a few lemmas in the hint database.
--     For example, the [eq_sym] lemma, which characterizes symmetry of equality,
--     is registered in module [Rocq.Init.Logic] via the line
--     [Hint Immediate eq_sym not_eq_sym: core.]. There [Hint Immediate] is used
--     instead of [Hint Resolve] to limit the search depth after symmetry is
--     exploited. In practice, [auto] is able to prove a result such as the
--     following one. *)
-- 표준 라이브러리에도 미리 등록한 힌트가 몇 개 있다. 등식의 대칭성을 나타내는 [eq_sym]은 모듈
-- [Rocq.Init.Logic]에서 [Hint Immediate eq_sym not_eq_sym: core.]로 등록한다. 대칭성을 쓴 뒤 탐색
-- 깊이를 제한하기 위해 [Hint Resolve] 대신 [Hint Immediate]을 사용한다. 실제로 [auto]는 다음과
-- 같은 결과를 증명할 수 있다.
--
-- Lemma solving_by_symmetry : forall n,
--   n = 5 ->
--   5 = n.
-- Proof. info_auto. Qed.

theorem solving_by_symmetry (n : Nat) (h : n = 5) : 5 = n := h.symm

--
-- (** A convenient shorthand for adding all the constructors of an
--     inductive datatype as hints is the command [Hint Constructors
--     mydatatype].
-- 귀납 자료형의 생성자를 모두 힌트로 등록할 때는 [Hint Constructors mydatatype] 명령을 쓰면
-- 간단하다.
--
--     Warning: some lemmas, such as transitivity results, should
--     not be added as hints as they would very badly affect the
--     performance of proof search. The description of this problem
--     and the presentation of a general work-around for transitivity
--     lemmas appear further on. *)
-- 추이성 정리처럼 힌트로 등록하면 탐색 성능을 크게 떨어뜨리는 보조정리도 있다. 뒤에서 그 이유와
-- 추이성 정리를 다루는 일반적인 우회 방법을 살펴본다.
--
-- (* ================================================================= *)
-- (** ** Integration of Automation in Tactics *)
-- ** 전술에 자동화 연결하기
--
-- (** The library "LibTactics" introduces a convenient feature for
--     invoking automation after calling a tactic. In short, it suffices
--     to add the symbol star ([*]) to the name of a tactic. For example,
--     [apply* H] is equivalent to [apply H; auto_star], where [auto_star]
--     is a tactic that can be defined as needed.
-- LibTactics 라이브러리는 전술 직후 자동화를 호출하는 간편한 문법을 제공한다. 전술 이름 뒤에 별표([*])를
-- 붙이면 된다. 예를 들어 [apply* H]은 [apply H; auto_star]와 같고, [auto_star]은 필요에 맞게
-- 정의할 수 있다.
--
--     The definition of [auto_star], which determines the meaning of the
--     star symbol, can be modified whenever needed. Simply write:
-- 별표의 동작을 정하는 [auto_star]은 필요할 때마다 다음처럼 다시 정의할 수 있다.
--
--        Ltac auto_star ::= a_new_definition.
--
--     Observe the use of [::=] instead of [:=], which indicates that the
--     tactic is being rebound to a new definition. So, the default
--     definition is as follows. *)
-- [:=] 대신 [::=]을 썼다는 점에 주목하자. 기존 전술 이름에 새 정의를 연결한다는 표시다. 기본
-- 정의는 다음과 같다.
--
-- Ltac auto_star ::= try solve [ jauto ].
--
-- (** Nearly all standard Rocq tactics and all the tactics from
--     "LibTactics" can be called with a star symbol. For example, one
--     can invoke [subst*], [destruct* H], [inverts* H], [lets* I: H x],
--     [specializes* H x], and so on... There are two notable exceptions.
--     The tactic [auto*] is just another name for the tactic
--     [auto_star].  And the tactic [apply* H] calls [eapply H] (or the
--     more powerful [applys H] if needed), and then calls [auto_star].
--     Note that there is no [eapply* H] tactic, use [apply* H]
--     instead. *)
-- 대부분의 Rocq 표준 전술과 LibTactics의 모든 전술에 별표를 붙일 수 있다. [subst*], [destruct* H],
-- [inverts* H], [lets* I: H x], [specializes* H x] 등이 예다. 두 가지 눈여겨볼 예외가 있다.
-- [auto*]는 [auto_star]의 다른 이름이며, [apply* H]은 [eapply H](필요하면 더 강한 [applys H])을
-- 실행한 뒤 [auto_star]을 호출한다. [eapply* H]라는 전술은 없으므로 [apply* H]를 쓰자.
--
-- (** In large developments, it can be convenient to use two degrees of
--     automation. Typically, one would use a fast tactic, like [auto],
--     and a slower but more powerful tactic, like [jauto]. To allow for
--     a smooth coexistence of the two form of automation, [LibTactics.v]
--     also defines a "tilde" version of tactics, like [apply~ H],
--     [destruct~ H], [subst~], [auto~] and so on. The meaning of the
--     tilde symbol is described by the [auto_tilde] tactic, whose
--     default implementation is [auto]. *)
-- 대규모 증명에서는 두 단계의 자동화가 편리하다. 예를 들어 빠른 [auto]과 조금 느리지만 강한
-- [jauto]을 함께 사용할 수 있다. 이를 위해 [LibTactics.v]는 [apply~ H], [destruct~ H], [subst~],
-- [auto~]처럼 물결표를 붙인 전술도 정의한다. 물결표의 의미를 정하는 전술은 [auto_tilde]이고 기본
-- 구현은 [auto]이다.
--
-- Ltac auto_tilde ::= auto.
--
-- (** In the examples that follow, only [auto_star] is needed. *)
-- 아래 예제에서는 [auto_star]만 있으면 된다.
--
-- `<;>`는 앞 전술이 만들어 낸 모든 목표에 다음 전술을 적용한다.
-- `first`는 나열한 전술 중 처음 성공하는 것을 선택한다.
example (P Q R : Prop) (hp : P) (pq : P → Q) (qr : Q → R) : P ∧ R := by
  constructor <;> first | assumption | solve_by_elim

-- (** An alternative, possibly more efficient version of auto_star is the
--     following:
-- auto_star를 더 효율적으로 구현할 수 있는 또 다른 방법은 다음과 같다.
--
--     Ltac auto_star ::= try solve [ eassumption | auto | jauto ].
--
--     With the above definition, [auto_star] first tries to solve the
--     goal using the assumptions; if it fails, it tries using [auto],
--     and if this still fails, then it calls [jauto]. Even though
--     [jauto] is strictly stronger than [eassumption] and [auto], it
--     makes sense to call these tactics first, because, when the
--     succeed, they save a lot of time, and when they fail to prove
--     the goal, they fail very quickly..
-- 이렇게 정의하면 [auto_star]은 먼저 가정으로 목표를 풀고, 실패하면 [auto]을 시도한 다음 그것도
-- 실패할 때 [jauto]를 호출한다. [jauto]이 [eassumption]와 [auto]보다 엄밀히 강하지만 빠른 전술을
-- 먼저 시도하는 편이 좋다. 성공하면 시간을 크게 줄이고 실패하더라도 곧바로 실패하기 때문이다.
--
-- *)
--
-- (* ################################################################# *)
-- (** * Example Proofs using Automation *)
-- * 자동화를 이용한 증명 예제
--
-- (** Let's see how to use proof search in practice on the main theorems
--     of the "Software Foundations" course, proving in particular
--     results such as determinism, preservation and progress. *)
-- Software Foundations의 주요 정리에서 탐색을 어떻게 쓰는지 보자. 특히 결정성, 타입 보존, 진행성을
-- 증명한다.
--
-- (* ================================================================= *)
-- (** ** Determinism *)
-- ** 결정성
--
-- Module DeterministicImp.
--   Import Imp.
-- (** Recall the original proof of the determinism lemma for the IMP
--     language, shown below. *)
-- 아래에 제시한 IMP 언어 결정성 보조정리의 원래 증명을 떠올려 보자.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2; inversion E2; subst.
--   - (* E_Skip *) reflexivity.
--   - (* E_Asgn *) reflexivity.
--   - (* E_Seq *)
--     assert (st' = st'0) as EQ1.
--     { (* Proof of assertion *) apply IHE1_1; assumption. }
-- 중간 명제의 증명
--     subst st'0.
--     apply IHE1_2. assumption.
--   (* E_IfTrue *)
--   - (* b1 reduces to true *)
-- b1이 true로 평가된다.
--     apply IHE1. assumption.
--   - (* b1 reduces to false (contradiction) *)
-- b1이 false로 평가되어 모순이다.
--     rewrite H in H5. inversion H5.
--   (* E_IfFalse *)
--   - (* b1 reduces to true (contradiction) *)
-- b1이 true로 평가되어 모순이다.
--     rewrite H in H5. inversion H5.
--   - (* b1 reduces to false *)
-- b1이 false로 평가된다.
--       apply IHE1. assumption.
--   (* E_WhileFalse *)
--   - (* b1 reduces to true *)
-- b1이 true로 평가된다.
--     reflexivity.
--   - (* b1 reduces to false (contradiction) *)
-- b1이 false로 평가되어 모순이다.
--     rewrite H in H2. inversion H2.
--   (* E_WhileTrue *)
--   - (* b1 reduces to true (contradiction) *)
-- b1이 true로 평가되어 모순이다.
--     rewrite H in H4. inversion H4.
--   - (* b1 reduces to false *)
-- b1이 false로 평가된다.
--     assert (st' = st'0) as EQ1.
--     { (* Proof of assertion *) apply IHE1_1; assumption. }
-- 중간 명제의 증명
--     subst st'0.
--     apply IHE1_2. assumption.
-- Qed.

theorem DeterministicImp.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u :=
  _root_.ceval_deterministic h k

--
-- (** Exercise: rewrite this proof using [auto] whenever possible.
-- 연습문제: 가능한 곳마다 [auto]을 사용해 이 증명을 다시 써 보자.
--     (The solution uses [auto] 9 times.) *)
-- (풀이에서는 [auto]을 9번 사용한다.)
--
-- Theorem ceval_deterministic': forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem DeterministicImp.ceval_deterministic' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by sorry

--
-- (** In fact, using automation is not just a matter of calling [auto]
--     in place of one or two other tactics. Using automation is about
--     rethinking the organization of sequences of tactics so as to
--     minimize the effort involved in writing and maintaining the proof.
--     This process is eased by the use of the tactics from
--     [LibTactics.v].  So, before trying to optimize the way automation
--     is used, let's first rewrite the proof of determinism:
-- 자동화는 단지 기존 전술 한두 개를 [auto]으로 바꾸는 작업이 아니다. 증명을 작성하고 유지하는 데
-- 드는 수고를 줄이려면 전술의 배열 자체를 다시 생각해야 한다. [LibTactics.v]의 전술을 사용하면 이
-- 과정이 한결 쉽다. 자동화 호출을 최적화하기에 앞서 다음과 같이 결정성 증명을 다시 써 보자.
--       - use [introv H] instead of [intros x H],
-- - [intros x H] 대신 [introv H]을 쓴다.
--       - use [gen x] instead of [generalize dependent x],
-- - [generalize dependent x] 대신 [gen x]을 쓴다.
--       - use [inverts H] instead of [inversion H; subst],
-- - [inversion H; subst] 대신 [inverts H]을 쓴다.
--       - use [tryfalse] to handle contradictions, and get rid of
--         the cases where [beval st b1 = true] and [beval st b1 = false]
--         both appear in the context. *)
-- - [tryfalse]으로 모순을 처리해 [beval st b1 = true]과 [beval st b1 = false]가 문맥에 동시에
-- 나타나는 경우를 없앤다.
--
-- Theorem ceval_deterministic'': forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. gen st2.
--   induction E1; intros; inverts E2; tryfalse.
--   - auto.
--   - auto.
--   - assert (st' = st'0). auto. subst. auto.
--   - auto.
--   - auto.
--   - auto.
--   - assert (st' = st'0). auto. subst. auto.
-- Qed.

theorem DeterministicImp.ceval_deterministic'' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  apply _root_.ceval_deterministic h k

--
-- (** To obtain a nice clean proof script, we have to remove the calls
--     [assert (st' = st'0)]. Such a tactic call is not nice
--     because it refers to some variables whose name has been
--     automatically generated. This kind of tactics tend to be very
--     brittle.  The tactic [assert (st' = st'0)] is used to assert the
--     conclusion that we want to derive from the induction
--     hypothesis. So, rather than stating this conclusion explicitly, we
--     are going to ask Rocq to instantiate the induction hypothesis,
--     using automation to figure out how to instantiate it. The tactic
--     [forwards], described in [LibTactics.v] precisely helps with
--     instantiating a fact. So, let's see how it works out on our
-- 스크립트를 정돈하려면 [assert (st' = st'0)] 호출을 제거해야 한다. 자동 생성된 변수 이름에
-- 의존하는 전술은 증명을 조금만 고쳐도 깨지기 쉽다. [assert (st' = st'0)]은 귀납 가정으로부터 얻고
-- 싶은 결론을 중간 명제로 선언한다. 그 결론을 직접 쓰는 대신 귀납 가정의 구체화 방법을 Rocq가
-- 자동으로 찾도록 하자. [LibTactics.v]에서 설명하는 [forwards]가 바로 이런 구체화에 쓰인다.
-- 예제에서 어떻게 작동하는지 보자.
--     example. *)
--
-- Theorem ceval_deterministic''': forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   (* Let's replay the proof up to the [assert] tactic. *)
-- [assert] 전술에 이르기까지 증명을 다시 실행해 보자.
--   introv E1 E2. gen st2.
--   induction E1; intros; inverts E2; tryfalse.
--   - auto.
--   - auto.
--   (* We duplicate the goal for comparing different proofs. *)
-- 증명 방법을 비교하기 위해 목표를 복제한다.
--   - dup 4.
--
--   (* The old proof: *)
-- 기존 증명
--   + assert (st' = st'0). apply IHE1_1. apply H1.
--     (* produces [H: st' = st'0]. *) skip.
-- [H: st' = st'0]을 얻는다.
--
--   (* The new proof, without automation: *)
-- 자동화 없이 쓴 새 증명
--   + forwards: IHE1_1. apply H1.
--     (* produces [H: st' = st'0]. *) skip.
-- [H: st' = st'0]을 얻는다.
--
--   (* The new proof, with automation: *)
-- 자동화를 사용한 새 증명
--   + forwards: IHE1_1. eauto.
--     (* produces [H: st' = st'0]. *) skip.
-- [H: st' = st'0]을 얻는다.
--
--   (* The new proof, with integrated automation: *)
-- 전술에 자동화를 결합한 새 증명
--   + forwards*: IHE1_1.
--     (* produces [H: st' = st'0]. *) skip.
-- [H: st' = st'0]을 얻는다.
--
-- Abort.
--
-- 순차 실행과 반복 실행에서 두 중간 상태가 같음을 먼저 얻은 후 나머지 실행을 비교한다.
theorem DeterministicImp.ceval_deterministic''' {c : Com} {st st1 st2 : State}
    (e₁ : Com.EvalR c st st1) (e₂ : Com.EvalR c st st2) : st1 = st2 := by
  induction e₁ generalizing st2 with
  | skip => inversion e₂; rfl
  | asgn =>
    inversion e₂ with
    | asgn h => subst_vars; rfl
  | seq _ _ ih₁ ih₂ =>
    inversion e₂ with
    | seq _ h₁ h₂ =>
      have sameMiddle := ih₁ h₁
      subst sameMiddle
      exact ih₂ h₂
  | ifTrue _ _ ih =>
    inversion e₂ with
    | ifTrue _ h => exact ih h
    | ifFalse => simp_all
  | ifFalse _ _ ih =>
    inversion e₂ with
    | ifTrue => simp_all
    | ifFalse _ h => exact ih h
  | whileFalse =>
    inversion e₂ with
    | whileFalse => rfl
    | whileTrue => simp_all
  | whileTrue _ _ _ ih₁ ih₂ =>
    inversion e₂ with
    | whileFalse => simp_all
    | whileTrue _ _ h₁ h₂ =>
      have sameMiddle := ih₁ h₁
      subst sameMiddle
      exact ih₂ h₂

-- (** To polish the proof script, it remains to factorize the calls
--     to [auto], using the star symbol. The proof of determinism can then
--     be rewritten in just 4 lines, including no more than 10 tactics. *)
-- 마지막으로 별표를 사용해 반복된 [auto] 호출을 묶자. 그러면 전술을 10개 이하로 사용해 결정성
-- 증명을 네 줄로 쓸 수 있다.
--
-- Theorem ceval_deterministic'''': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. gen st2.
--   induction E1; intros; inverts* E2; tryfalse.
--   - forwards*: IHE1_1. subst*.
--   - forwards*: IHE1_1. subst*.
-- Qed.

theorem DeterministicImp.ceval_deterministic'''' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := by
  solve_by_elim [_root_.ceval_deterministic]

--
-- End DeterministicImp.
--
-- (* ================================================================= *)
-- (** ** Preservation for STLC *)
-- ** STLC의 타입 보존
--
-- (** To investigate how to automate the proof of the lemma [preservation],
--     let us first import the definitions required to state that lemma. *)
-- 보조정리 [preservation]을 자동으로 증명하는 방법을 살펴보기 전에 명제를 쓰는 데 필요한 정의부터
-- 불러오자.
--
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From PLF Require StlcProp.
-- Module PreservationProgressStlc.
-- Import Stlc.
-- Import StlcProp.
-- Import STLC.
-- Import STLCProp.
--
-- (** Consider the proof of perservation of STLC, shown below.
--     This proof already uses [eauto] through the triple-dot
--     mechanism. *)
-- 아래의 STLC 타입 보존 증명을 보자. 이 증명은 이미 점 세 개 표기로 [eauto]을 사용한다.
--
-- Theorem preservation : forall t t' T,
--   <{ empty |-- t \in T }> ->
--   t --> t'  ->
--   <{ empty |-- t' \in T }>.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--        intros t' HE; subst;
--        try solve [inversion HE; subst; auto].
--   - (* T_App *)
--     inversion HE; subst...
--     (* Most of the cases are immediate by induction,
--        and [eauto] takes care of them *)
-- 대부분의 경우는 귀납 가설에서 곧바로 따라오므로 [eauto]가 처리한다.
--     + (* ST_AppAbs *)
--       apply substitution_preserves_typing with T2...
--       inversion HT1...
-- Qed.

theorem PreservationProgressStlc.preservation (t t' : Stlc.Tm) (τ : Stlc.Ty)
    (h : Stlc.HasType ∅ t τ) (hs : Stlc.Step t t') : Stlc.HasType ∅ t' τ :=
  Stlc.preservation t t' τ h hs

--
-- (** Exercise: rewrite this proof using tactics from [LibTactics]
-- 연습문제: [LibTactics]의 전술을 사용해 이 증명을 다시 쓰자.
--     and calling automation using the star symbol rather than the
--     triple-dot notation. More precisely, make use of the tactics
--     [inverts*] and [applys*] to call [auto*] after a call to
--     [inverts] or to [applys]. *)
-- 자동화는 점 세 개 대신 별표로 호출하자. 구체적으로 [inverts] 또는 [applys] 실행 후 [auto*]가
-- 호출되도록 [inverts*]과 [applys*]을 사용한다.
--
-- Theorem preservation' : forall t t' T,
--   <{ empty |-- t \in T }>  ->
--   t --> t'  ->
--   <{ empty |-- t' \in T }>.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem PreservationProgressStlc.preservation' (t t' : Stlc.Tm) (τ : Stlc.Ty)
    (h : Stlc.HasType ∅ t τ) (hs : Stlc.Step t t') : Stlc.HasType ∅ t' τ := by sorry

--
-- (* ================================================================= *)
-- (** ** Progress for STLC *)
-- ** STLC의 진행성
--
-- (** Consider the proof of the progress theorem. *)
-- 진행성 정리의 증명을 살펴보자.
--
-- Theorem progress : forall t T,
--   <{ empty |-- t \in T }> ->
--   value t \/ exists t', t --> t'.
-- Proof with eauto.
--   intros t T Ht.
--   remember empty as Gamma.
--   induction Ht; subst Gamma; auto.
--   (* auto solves all three cases in which t is a value *)
-- t가 값인 세 경우는 모두 auto로 푼다.
--   - (* T_Var *)
--     (* contradictory: variables cannot be typed in an
--        empty context *)
-- 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 모순이다.
--     discriminate H.
--
--   - (* T_App *)
--     (* [t] = [t1 t2].  Proceed by cases on whether [t1] is a
--        value or steps... *)
-- 값이거나 한 걸음 평가될 수 있다.
--     right. destruct IHHt1...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2...
--       * (* t2 is also a value *)
-- t2도 값이다.
--         eapply canonical_forms_fun in Ht1; [|assumption].
--         destruct Ht1 as [x [t0 H1]]. subst.
--         exists (<{ [x:=t2]t0 }>)...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct H0 as [t2' Hstp]. exists (<{t1 t2'}>)...
--
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp]. exists (<{t1' t2}>)...
--
--   - (* T_If *)
--     right. destruct IHHt1...
--
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct (canonical_forms_bool t1); subst; eauto.
--
--     + (* t1 also steps *)
-- t1도 한 걸음 평가된다.
--       destruct H as [t1' Hstp]. exists <{if t1' then t2 else t3}>...
-- Qed.

theorem PreservationProgressStlc.progress (t : Stlc.Tm) (τ : Stlc.Ty) (h : Stlc.HasType ∅ t τ) :
    t.IsValue ∨ ∃ t', Stlc.Step t t' := Stlc.progress t τ h

--
-- (** Exercise: optimize the above proof.
-- 연습문제: 위 증명을 더 간결하게 써 보자.
--     Hint: make use of [destruct*] and [inverts*].
--     The solution fits on 10 short lines. *)
-- 힌트: [destruct*]과 [inverts*]을 사용한다. 풀이를 짧은 10줄에 쓸 수 있다.
--
-- Theorem progress' : forall t T,
--   <{ empty |-- t \in T }> ->
--   value t \/ exists t', t --> t'.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem PreservationProgressStlc.progress' (t : Stlc.Tm) (τ : Stlc.Ty) (h : Stlc.HasType ∅ t τ) :
    t.IsValue ∨ ∃ t', Stlc.Step t t' := by sorry

--
-- End PreservationProgressStlc.
--
-- (* ================================================================= *)
-- (** ** BigStep and SmallStep *)
-- ** 큰 단계와 작은 단계 의미론
--
-- From PLF Require Import Smallstep.
-- From Stdlib Require Import Program.
-- Module Semantics.
--
-- (** Consider the proof relating a small-step reduction judgment
--     to a big-step reduction judgment. *)
-- 작은 단계 축약 판단과 큰 단계 축약 판단의 관계를 보이는 증명을 살펴보자.
--
-- Theorem multistep__eval : forall t v,
--   normal_form_of step t v -> exists n, v = C n /\ t ==> n.
-- Proof.
--   intros t v Hnorm.
--   unfold normal_form_of in Hnorm.
--   inversion Hnorm as [Hs Hnf]; clear Hnorm.
--   rewrite nf_same_as_value in Hnf. inversion Hnf. clear Hnf.
--   exists n. split. reflexivity.
--   induction Hs; subst.
--   - (* multi_refl *)
--     apply E_C.
--   - (* multi_step *)
--     eapply step__eval. eassumption. apply IHHs. reflexivity.
-- Qed.

theorem Semantics.multistep__eval (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := eval_of_multistep t v h

--
-- (** Our goal is to optimize the above proof. It is generally
--     easier to isolate inductions into separate lemmas. So,
--     we are going to first prove an intermediate result
--     that consists of the judgment over which the induction
--     is being performed. *)
-- 위 증명을 다듬어 보자. 귀납법을 별개의 보조정리로 분리하면 대개 증명하기 더 쉽다. 먼저 귀납법을
-- 적용할 판단에 관한 중간 결과를 증명하자.
--
-- (** Exercise: prove the following result, using tactics
-- 연습문제: 다음 결과를 증명할 때 쓸 전술은
--     [introv], [induction] and [subst], and [apply*].
--     The solution fits on 3 short lines. *)
-- [introv], [induction], [subst], [apply*]이다. 풀이를 짧은 세 줄로 쓸 수 있다.
--
-- Theorem multistep_eval_ind : forall t v,
--   t -->* v -> forall n, C n = v -> t ==> n.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem Semantics.multistep_eval_ind {t v : Tm} (h : Multi Step t v) (n : Nat)
    (hv : Tm.c n = v) : Eval t n := by sorry

--
-- (** Exercise: using the lemma above, simplify the proof of
-- 연습문제: 위 보조정리를 이용해 다음 결과의 증명을 간단히 하자.
--     the result [multistep__eval]. You should use the tactics
--     [introv], [inverts], [split*] and [apply*].
--     The solution fits on 2 lines. *)
-- 결과는 [multistep__eval]이고 사용할 전술은 [introv], [inverts], [split*], [apply*]다. 풀이를 두
-- 줄로 쓸 수 있다.
--
-- Theorem multistep__eval' : forall t v,
--   normal_form_of step t v -> exists n, v = C n /\ t ==> n.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem Semantics.multistep__eval' (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := by sorry

--
-- (** If we try to combine the two proofs into a single one,
--     we will likely fail, because of a limitation of the
--     [induction] tactic. Indeed, this tactic loses
--     information when applied to a property whose arguments
--     are not reduced to variables, such as [t -->* (C n)].
--     You will thus need to use the more powerful tactic called
--     [dependent induction]. (This tactic is available only after
--     importing the [Program] library, as we did above.) *)
-- 두 증명을 하나로 합치려고 하면 [induction] 전술의 한계 때문에 실패하기 쉽다. [t -->* (C n)]처럼
-- 인자가 변수 자체로 단순화되지 않은 성질에 귀납법을 적용하면 정보가 사라지기 때문이다. 그래서 더
-- 강한 [dependent induction] 전술이 필요하다. (앞에서처럼 [Program] 라이브러리를 불러와야 쓸 수
-- 있다.)
--
-- (** Exercise: prove the lemma [multistep__eval] without invoking
-- 연습문제: 보조정리 [multistep__eval]을 증명하되
--     the lemma [multistep_eval_ind], that is, by inlining the proof
--     by induction involved in [multistep_eval_ind], using the
--     tactic [dependent induction] instead of [induction].
--     The solution fits on 6 lines. *)
-- [multistep_eval_ind]을 호출하지 말고 [multistep_eval_ind] 안의 귀납 증명을 직접 넣자.
-- [induction] 대신 [dependent induction]를 사용하면 풀이를 여섯 줄로 쓸 수 있다.
--
-- Theorem multistep__eval'' : forall t v,
--   normal_form_of step t v -> exists n, v = C n /\ t ==> n.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem Semantics.multistep__eval'' (t v : Tm) (h : IsNormalFormOf Step t v) :
    ∃ n, v = .c n ∧ Eval t n := by sorry

--
-- End Semantics.
--
-- (* ================================================================= *)
-- (** ** Preservation for STLCRef *)
-- ** STLCRef의 타입 보존
--
-- From Stdlib Require Import Lia.
-- From PLF Require Import References.
-- From Stdlib Require Import Program.
-- Module PreservationProgressReferences.
-- Import STLCRef.
-- Hint Resolve store_weakening extends_refl : core.
--
-- (** The proof of preservation for [STLCRef] can be found in chapter
--     [References].  The optimized proof script is more than twice
--     shorter.  The following material explains how to build the
--     optimized proof script.  The resulting optimized proof script for
--     the preservation theorem appears afterwards. *)
-- [STLCRef]의 타입 보존 증명은 [References] 장에 있다. 최적화한 스크립트는 길이가 절반도 되지
-- 않는다. 아래에서 이 스크립트를 만드는 과정을 살펴본 뒤 완성된 증명을 제시한다.
--
-- Theorem preservation : forall ST t t' T st st',
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   t / st --> t' / st' ->
--   exists ST',
--      extends ST' ST /\
--      <{ empty / ST' |-- t' \in T }> /\
--      store_well_typed ST' st'.
-- Proof.
--   (* old: [Proof with eauto using store_weakening, extends_refl.]
--      new: [Proof.], and the two lemmas are registered as hints
--      before the proof of the lemma, possibly inside a section in
--      order to restrict the scope of the hints. *)
-- 기존: [Proof with eauto using store_weakening, extends_refl.]. 변경: [Proof.]. 두 보조정리를
-- 증명 시작 전에 힌트로 등록한다. 힌트의 범위를 제한하려면 section 안에서 등록하면 된다.
--
--   remember empty as Gamma.
--   introv Ht. gen t'.
--   induction Ht; introv HST Hstep;
--
--   (* old: [subst; try solve_by_invert; inversion Hstep; subst;
--            try (eauto using store_weakening, extends_refl)]
--      new: [subst Gamma; inverts Hstep; eauto.]
--      We want to be more precise on what exactly we substitute,
--      and we do not want to call [try solve_by_invert] which
--      is way too slow. *)
-- 기존:
-- [subst; try solve_by_invert; inversion Hstep; subst; try (eauto using store_weakening, extends_refl)].
-- 변경: [subst Gamma; inverts Hstep; eauto.]. 무엇을 치환할지 더 정확히 지정하고 너무 느린
-- [try solve_by_invert] 호출을 피한다.
--    subst Gamma; inverts Hstep; eauto.
--
--   (* T_App *)
--   - (* ST_AppAbs *)
--   (* old:
-- 기존 증명
--       exists ST.
--       inversion Ht1; subst.
--       split; try split... eapply substitution_preserves_typing... *)
--   (* new: we use [inverts] in place of [inversion] and [splits] to
--      split the conjunction, and [applys*] in place of [eapply...] *)
-- 변경: [inversion]과 [splits] 대신 [inverts]으로 논리곱을 나누고 [eapply...] 대신 [applys*]을
-- 사용한다.
--   exists ST. inverts Ht1. splits*. applys* substitution_preserves_typing.
--
--   - (* ST_App1 *)
--   (* old:
-- 기존 증명
--       eapply IHHt1 in H0...
--       destruct H0 as [ST' [Hext [Hty Hsty]]].
--       exists ST'... *)
--   (* new: The tactic [eapply IHHt1 in H0...] applies [IHHt1] to [H0].
--      But [H0] is only thing that [IHHt1] could be applied to, so
--      there [eauto] can figure this out on its own. The tactic
--      [forwards] is used to instantiate all the arguments of [IHHt1],
--      producing existential variables and subgoals when needed. *)
-- 변경: [eapply IHHt1 in H0...]은 [IHHt1]을 [H0]에 적용한다. [IHHt1]를 적용할 수 있는 대상은 [H0]뿐이어서
-- [eauto]가 스스로 찾는다. [forwards]은 [IHHt1]의 모든 인자를 구체화하고 필요하면 존재변수와 하위
-- 목표를 만든다.
--   forwards: IHHt1. eauto. eauto. eauto.
--   (* At this point, we need to decompose the hypothesis [H] that has
--      just been created by [forwards]. This is done by the first part
--      of the preprocessing phase of [jauto]. *)
-- 이제 [forwards]이 방금 만든 가정 [H]을 분해해야 한다. [jauto]의 전처리 첫 부분에서 이 일을 한다.
--   jauto_set_hyps; intros.
--   (* It remains to decompose the goal, which is done by the second
--      part of the preprocessing phase of [jauto]. *)
-- 다음으로 목표를 분해해야 한다. [jauto]의 전처리 두 번째 부분이 이 일을 맡는다.
--   jauto_set_goal; intros.
--   (* All the subgoals produced can then be solved by [eauto]. *)
-- 이렇게 생긴 하위 목표는 모두 [eauto]으로 해결할 수 있다.
--   eauto. eauto. eauto.
--
--   - (* ST_App2 *)
--   (* old:
-- 기존 증명
--       eapply IHHt2 in H5...
--       destruct H5 as [ST' [Hext [Hty Hsty]]].
--       exists ST'... *)
--   (* new: this time, we need to call [forwards] on [IHHt2],
--      and we call [jauto] right away, by writing [forwards*],
--      proving the goal in a single tactic! *)
-- 변경: 이번에는 [IHHt2]에 [forwards]을 적용한 뒤 바로 [jauto]를 호출한다. [forwards*]으로 쓰면
-- 전술 한 번에 목표를 증명한다!
--   forwards*: IHHt2.
--
--   (* The same trick works for many of the other subgoals. *)
-- 다른 여러 하위 목표에도 같은 방법을 쓸 수 있다.
--   - forwards*: IHHt.
--   - forwards*: IHHt.
--   - forwards*: IHHt1.
--   - forwards*: IHHt2.
--   - forwards*: IHHt1.
--
--   - (* T_Ref *)
--   + (* ST_RefValue *)
--     (* old:
-- 기존 증명
--         exists (ST ++ T1::nil).
--         inversion HST; subst.
--         split.
--         { apply extends_app. }
--         split.
--         { replace <{ Ref T1 }>
--             with <{ Ref {store_Tlookup (length st) (ST ++ T1::nil)} }>.
--           { apply T_Loc.
--             rewrite <- H. rewrite length_app, add_comm. simpl. lia. }
--           unfold store_Tlookup. rewrite <- H. rewrite nth_eq_last.
--           reflexivity. }
--         apply store_well_typed_app; assumption. *)
--     (* new: In this proof case, we need to perform an inversion
--        without removing the hypothesis. The tactic [inverts keep]
--        serves exactly this purpose. *)
-- 변경: 이 경우에는 가정을 지우지 않고 역전을 수행해야 한다. [inverts keep]이 바로 그 일을 한다.
--     exists (ST ++ T1::nil). inverts keep HST. splits.
--     (* The proof of the first subgoal needs no change *)
-- 첫 번째 하위 목표의 증명은 그대로 쓸 수 있다.
--       apply extends_app.
--     (* For the second subgoal, we use the tactic [applys_eq] to avoid
--        a manual [replace] before [T_loc] can be applied. *)
-- 두 번째 하위 목표에서는 [applys_eq]을 이용하면 [T_loc]를 적용하기 전에 [replace]을 직접 호출하지
-- 않아도 된다.
--       applys_eq T_Loc.
--     (* The next proof case is hard to polish because it relies on the
--        lemma [app_nth2] whose statement is not automation-friendly.
--        We'll come back to this proof case further on. *)
-- 다음 경우는 [app_nth2]의 명제가 자동화에 적합하지 않은 형태여서 다듬기가 어렵다. 뒤에서 다시
-- 살펴보자.
--         unfold store_Tlookup. rewrite <- H. rewrite* app_nth2.
--     (* Last, we replace [apply ..; assumption] with [apply* ..] *)
-- 마지막으로 [apply ..; assumption]을 [apply* ..]로 바꾼다.
--         rewrite Nat.sub_diag. simpl. reflexivity.
--     (* To justify the inequality, there is no need to call [rewrite <- H],
--        because the tactic [lia] is able to exploit [H] on its own.
--        So, only the rewriting of [length_app] and the call to the
--        tactic [lia] remain, with a call to [simpl] to unfold the
--        definition of [app]. *)
-- 부등식을 보일 때 [lia]이 [H]를 스스로 활용할 수 있으므로 [rewrite <- H]을 호출할 필요가 없다.
-- [length_app]으로 다시 쓰고 [lia]를 호출하는 단계, [app]의 정의를 펼치기 위한 [simpl] 호출만
-- 남는다.
--         rewrite length_app. simpl. lia.
--       apply* store_well_typed_app.
--   - forwards*: IHHt.
--
--   - (* T_Deref *)
--   + (* ST_DerefLoc *)
--   (* old:
-- 기존 증명
--       exists ST. split; try split...
--       destruct HST as [_ Hsty].
--       replace T1 with (store_Tlookup l ST).
--       apply Hsty...
--       inversion Ht; subst... *)
--   (* new: we start by calling [exists ST] and [splits*]. *)
-- 변경: [exists ST]과 [splits*]을 먼저 호출한다.
--   exists ST. splits*.
--   (* new: we replace [destruct HST as [_ Hsty]] by the following *)
-- 변경: [destruct HST as [_ Hsty]]을 다음 코드로 바꾼다.
--   lets [_ Hsty]: HST.
--   (* new: then we use the tactic [applys_eq] to avoid the need to
--      perform a manual [replace] before applying [Hsty]. *)
-- 변경: 이어서 [applys_eq]으로 [Hsty]를 적용하기 전에 [replace]을 수동으로 호출하는 일을 피한다.
--   applys_eq* Hsty.
--   (* new: we then can call [inverts] in place of [inversion;subst] *)
-- 변경: 이제 [inversion;subst] 대신 [inverts]을 호출할 수 있다.
--   inverts* Ht.
--
--   - forwards*: IHHt.
--
--   - (* T_Assign *)
--   + (* ST_Assign *)
--   (* old:
-- 기존 증명
--       exists ST. split; try split...
--       eapply assign_pres_store_typing...
--       inversion Ht1; subst... *)
--   (* new: simply using nicer tactics *)
-- 변경: 같은 일을 하는 더 간결한 전술을 사용한다.
--   exists ST. splits*. applys* assign_pres_store_typing. inverts* Ht1.
--
--   - forwards*: IHHt1.
--   - forwards*: IHHt2.
-- Qed.

theorem PreservationProgressReferences.preservation {δ : STLCRef.StoreTy} {t t' : STLCRef.Tm}
    {τ : STLCRef.Ty} {ρ ρ' : STLCRef.Store} :
    @STLCRef.preservation_theorem δ t t' τ ρ ρ' := @STLCRef.preservation δ t t' τ ρ ρ'

--
-- (** Let's come back to the proof case that was hard to optimize.
--     The difficulty comes from the statement of [nth_eq_last], which
--     takes the form [nth (length l) (l ++ x::nil) d = x]. This lemma is
--     hard to exploit because its first argument, [length l], mentions
--     a list [l] that has to be exactly the same as the [l] occurring in
--     [l ++ x::nil]. In practice, the first argument is often a natural
--     number [n] that is provably equal to [length l] yet that is not
--     syntactically equal to [length l]. There is a simple fix for
--     making [nth_eq_last] easy to apply: introduce the intermediate
--     variable [n] explicitly, so that the goal becomes
--     [nth n (l ++ x::nil) d = x], with a premise asserting [n = length l]. *)
-- 최적화하기 어려웠던 경우로 돌아가자. 문제는 [nth_eq_last]의 명제가
-- [nth (length l) (l ++ x::nil) d = x] 꼴이라는 데 있다. 첫 인자 [length l]에 있는 리스트 [l]이
-- [l ++ x::nil]에 나오는 [l]와 정확히 일치해야 해서 적용하기 어렵다. 실제로 첫 인자는 [length l]과
-- 같음을 증명할 수 있지만 [length l]과 구문적으로 일치하지 않는 자연수 [n]인 경우가 많다.
-- [nth_eq_last]를 쉽게 적용하려면 중간 변수 [n]을 명시적으로 도입하자. 목표는
-- [nth n (l ++ x::nil) d = x]이 되고 [n = length l]가 전제가 된다.
--
-- Lemma nth_eq_last' : forall (A : Type) (l : list A) (x d : A) (n : nat),
--   n = length l -> nth n (l ++ x::nil) d = x.
-- Proof. intros. subst. apply nth_eq_last. Qed.

theorem PreservationProgressReferences.nth_eq_last' {α : Type} (l : List α) (x d : α)
    (n : Nat) (h : n = l.length) : (l ++ [x]).getD n d = x := by
  subst n
  induction l with
  | nil => rfl
  | cons a l ih => exact ih

--
-- (** The proof case for [ref] from the preservation theorem then
--     becomes much easier to prove, because [rewrite nth_eq_last']
--     now succeeds. *)
-- 이제 [rewrite nth_eq_last']이 성공하므로 타입 보존 정리에서 [ref]을 다루는 경우가 훨씬
-- 간단해진다.
--
-- Lemma preservation_ref : forall (st:store) (ST : store_ty) T1,
--   length ST = length st ->
--   <{{ Ref T1 }}> = <{{ Ref $(store_Tlookup (length st) (ST ++ T1::nil)) }}>.
-- Proof.
--   intros. dup.
--
--   (* A first proof, with an explicit [unfold] *)
-- [unfold]을 명시적으로 사용하는 첫 번째 증명
--   unfold store_Tlookup. rewrite* nth_eq_last'.
--
--   (* A second proof, with a call to [fequal] *)
-- [fequal]을 호출하는 두 번째 증명
--   fequal. symmetry. apply* nth_eq_last'.
-- Qed.

theorem PreservationProgressReferences.preservation_ref (st : STLCRef.Store)
    (δ : STLCRef.StoreTy) (τ : STLCRef.Ty) (h : δ.length = st.length) :
    STLCRef.Ty.ref τ = .ref ((δ ++ [τ]).getD st.length .unit) := by
  rw [PreservationProgressReferences.nth_eq_last' δ τ .unit st.length h.symm]

--
-- (** The optimized proof of preservation is summarized next. *)
-- 이렇게 다듬은 타입 보존 증명의 전체 코드는 다음과 같다.
--
-- Theorem preservation' : forall ST t t' T st st',
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   t / st --> t' / st' ->
--   exists ST',
--      extends ST' ST /\
--      <{ empty / ST' |-- t' \in T }> /\
--      store_well_typed ST' st'.
-- Proof.
--   remember empty as Gamma.
--   introv Ht. gen t'.
--   induction Ht; introv HST Hstep; subst Gamma; inverts Hstep; eauto.
--   - exists ST. inverts Ht1. splits*. applys* substitution_preserves_typing.
--   - forwards*: IHHt1.
--   - forwards*: IHHt2.
--   - forwards*: IHHt.
--   - forwards*: IHHt.
--   - forwards*: IHHt1.
--   - forwards*: IHHt2.
--   - forwards*: IHHt1.
--   - exists (ST ++ T1::nil). inverts keep HST. splits.
--     apply extends_app.
--     applys_eq T_Loc.
--       unfold store_Tlookup. rewrite* nth_eq_last'.
--       rewrite length_app. simpl. lia.
--     apply* store_well_typed_app.
--   - forwards*: IHHt.
--   - exists ST. splits*. lets [_ Hsty]: HST.
--     applys_eq* Hsty. inverts* Ht.
--   - forwards*: IHHt.
--   - exists ST. splits*. applys* assign_pres_store_typing. inverts* Ht1.
--   - forwards*: IHHt1.
--   - forwards*: IHHt2.
-- Qed.

theorem PreservationProgressReferences.preservation' {δ : STLCRef.StoreTy} {t t' : STLCRef.Tm}
    {τ : STLCRef.Ty} {ρ ρ' : STLCRef.Store} :
    @STLCRef.preservation_theorem δ t t' τ ρ ρ' :=
  @STLCRef.preservation_shorter δ t t' τ ρ ρ'

--
-- (* ================================================================= *)
-- (** ** Progress for STLCRef *)
-- ** STLCRef의 진행성
--
-- (** The proof of progress for [STLCRef] can be found in chapter
--     [References]. The optimized proof script is, here again, about
--     half the length. *)
-- [STLCRef]의 진행성 증명은 [References] 장에 있다. 여기서도 최적화한 스크립트의 길이는 원래의
-- 절반 정도다.
--
-- Theorem progress : forall ST t T st,
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   (value t \/ exists t' st', t / st --> t' / st').
-- Proof.
--   introv Ht HST. remember empty as Gamma.
--   induction Ht; subst Gamma; tryfalse; try solve [left*].
--   - right. destruct* IHHt1 as [K|].
--     inverts K; inverts Ht1.
--      destruct* IHHt2.
--   - right. destruct* IHHt as [K|].
--     inverts K; try solve [inverts Ht]. eauto.
--   - right. destruct* IHHt as [K|].
--     inverts K; try solve [inverts Ht]. eauto.
--   - right. destruct* IHHt1 as [K|].
--     inverts K; try solve [inverts Ht1].
--      destruct* IHHt2 as [M|].
--       inverts M; try solve [inverts Ht2]. eauto.
--   - right. destruct* IHHt1 as [K|].
--     inverts K; try solve [inverts Ht1]. destruct* n.
--   - right. destruct* IHHt.
--   - right. destruct* IHHt as [K|].
--     inverts K; inverts Ht as M.
--       inverts HST as N. rewrite* N in M.
--   - right. destruct* IHHt1 as [K|].
--     destruct* IHHt2.
--      inverts K; inverts Ht1 as M.
--      inverts HST as N. rewrite* N in M.
-- Qed.

theorem PreservationProgressReferences.progress : ∀ (δ : STLCRef.StoreTy) (t : STLCRef.Tm)
    (τ : STLCRef.Ty) (ρ : STLCRef.Store), STLCRef.HasType δ ∅ t τ → STLCRef.StoreWellTyped δ ρ →
    t.IsValue ∨ ∃ t' ρ', STLCRef.Step (t, ρ) (t', ρ') := STLCRef.progress_shorter

--
-- End PreservationProgressReferences.
--
-- (* ================================================================= *)
-- (** ** Subtyping *)
-- ** 부분 타입
--
-- From PLF Require Sub.
-- Module SubtypingInversion.
-- Import Sub.STLCSub.
--
-- (** Consider the inversion lemma for typing judgment
--     of abstractions in a type system with subtyping. *)
-- 부분 타입을 지원하는 타입 체계에서 람다 추상화의 타입 판단에 관한 역전 보조정리를 살펴보자.
-- Lemma abs_arrow : forall x S1 s2 T1 T2,
--   <{ empty |-- \x:S1,s2 \in T1->T2 }> ->
--      T1 <: S1
--   /\ <{ x |-> S1 |-- s2 \in T2 }>.
-- Proof with eauto.
--   intros x S1 s2 T1 T2 Hty.
--   apply typing_inversion_abs in Hty.
--   destruct Hty as [S2 [Hsub Hty1]].
--   apply sub_inversion_arrow in Hsub.
--   destruct Hsub as [U1 [U2 [Heq [Hsub1 Hsub2]]]].
--   injection Heq as Heq; subst...
-- Qed.

theorem SubtypingInversion.abs_arrow {x : String} {t : StlcSub.Tm} {σ τ₁ τ₂ : StlcSub.Ty}
    (h : StlcSub.HasType ∅ (.abs x σ t) (.arrow τ₁ τ₂)) :
    StlcSub.Subtype τ₁ σ ∧ StlcSub.HasType (PartialMap.update ∅ x σ) t τ₂ :=
  StlcSub.abs_arrow h

--
-- (** Exercise: optimize the proof script, using
-- 연습문제: 다음 전술로 증명 스크립트를 최적화하자.
--     [introv], [lets] and [inverts*]. In particular,
--     you will find it useful to replace the pattern
--     [apply K in H. destruct H as I] with [lets I: K H].
--     The solution fits on 3 lines. *)
-- [introv], [lets], [inverts*]를 사용한다. 특히 [apply K in H. destruct H as I] 꼴을 [lets I: K H]로
-- 바꾸면 유용하다. 풀이는 세 줄로 쓸 수 있다.
--
-- Lemma abs_arrow' : forall x S1 s2 T1 T2,
--   <{ empty |-- \x:S1,s2 \in T1->T2 }> ->
--      T1 <: S1
--   /\ <{ x |-> S1 |-- s2 \in T2 }>.
-- Proof.
--   (* FILL IN HERE *) admit.
-- Admitted.

theorem SubtypingInversion.abs_arrow' {x : String} {t : StlcSub.Tm} {σ τ₁ τ₂ : StlcSub.Ty}
    (h : StlcSub.HasType ∅ (.abs x σ t) (.arrow τ₁ τ₂)) :
    StlcSub.Subtype τ₁ σ ∧ StlcSub.HasType (PartialMap.update ∅ x σ) t τ₂ := by sorry

--
-- End SubtypingInversion.
--
-- (* ################################################################# *)
-- (** * Advanced Topics in Proof Search *)
-- * 증명 탐색 심화
--
-- (* ================================================================= *)
-- (** ** Stating Lemmas in the Right Way *)
-- ** 탐색에 알맞은 보조정리 작성하기
--
-- (** Due to its depth-first strategy, [eauto] can get exponentially
--     slower as the depth search increases, even when a short proof
--     exists. In general, to make proof search run reasonably fast, one
--     should avoid using a depth search greater than 5 or 6. Moreover,
--     one should try to minimize the number of applicable lemmas, and
--     usually put first the hypotheses whose proof usefully instantiates
--     the existential variables.
-- [eauto]은 깊이 우선으로 탐색하기 때문에 짧은 증명이 있어도 탐색 깊이를 늘리면 지수적으로 느려질
-- 수 있다. 실용적인 속도를 내려면 대개 깊이를 5나 6 이하로 두는 편이 좋다. 적용 가능한 보조정리의
-- 수도 줄이고, 존재변수를 알맞게 구체화해 주는 가정을 먼저 배치하자.
--
--     In fact, the ability for [eauto] to solve certain goals actually
--     depends on the order in which the hypotheses are stated. This point
--     is illustrated through the following example, in which [P] is
--     a property of natural numbers. This property is such that
--     [P n] holds for any [n] as soon as [P m] holds for at least one [m]
--     different from zero. The goal is to prove that [P 2] implies [P 1].
--     When the hypothesis about [P] is stated in the form
--     [forall n m, P m -> m <> 0 -> P n], then [eauto] works. However, with
--     [forall n m, m <> 0 -> P m -> P n], the tactic [eauto] fails. *)
-- 같은 목표도 가정의 순서에 따라 [eauto]이 해결할 수도, 못 할 수도 있다. 다음 예제에서 자연수의
-- 성질 [P]은 0이 아닌 어떤 [m]에 대해 [P m]가 성립하면 모든 [n]에 대해 [P n]가 성립한다는
-- 성질이다. 목표는 [P 2]에서 [P 1]이 따라옴을 보이는 것이다. [P]에 관한 가정을
-- [forall n m, P m -> m <> 0 -> P n] 꼴로 주면 [eauto]이 성공하지만
-- [forall n m, m <> 0 -> P m -> P n] 꼴이면 [eauto]가 실패한다.
--
-- Lemma order_matters_1 : forall (P : nat->Prop),
--   (forall n m, P m -> m <> 0 -> P n) ->
--   P 5 ->
--   P 1.
-- Proof.
--   eauto. (* Success *)
-- 성공
--   (* The proof: [intros P H K. eapply H. apply K. auto.] *)
-- 증명: [intros P H K. eapply H. apply K. auto.]
-- Qed.

theorem order_matters_1 (P : Nat → Prop) (step : ∀ n m, P m → m ≠ 0 → P n) (h : P 5) :
    P 1 := step 1 5 h (by decide)

--
-- Lemma order_matters_2 : forall (P : nat->Prop),
--   (forall n m, m <> 0 -> P m -> P n) ->
--   P 5 ->
--   P 1.
-- Proof.
--   eauto. (* Failure *)
-- 실패
--
--   (* To understand why, let us replay the previous proof *)
-- 이유를 알아보기 위해 앞의 증명을 다시 실행해 보자.
--   intros P H K.
--   eapply H.
--   (* The application of [eapply] has left two subgoals,
--      [?X <> 0] and [P ?X], where [?X] is an existential variable. *)
-- [eapply]을 적용하면 하위 목표 [?X <> 0]과 [P ?X]가 남는다. 여기서 [?X]은 존재변수다.
--   (* Solving the first subgoal is easy for [eauto]: it suffices
--      to instantiate [?X] as the value [1], which is the simplest
--      value that satisfies [?X <> 0]. *)
-- 첫 하위 목표는 [eauto]이 쉽게 해결한다. [?X <> 0]을 만족하는 가장 단순한 값 [1]를 [?X]에
-- 대입하면 된다.
--   eauto.
--   (* But then the second goal becomes [P 1], which is where we
--      started from. So, [eauto] gets stuck at this point. *)
-- 하지만 그러면 두 번째 목표는 처음과 같은 [P 1]이 된다. [eauto]은 여기서 막힌다.
-- Abort.

theorem order_matters_2 (P : Nat → Prop) (step : ∀ n m, m ≠ 0 → P m → P n) (h : P 5) :
    P 1 := step 1 5 (by decide) h

--
-- (** It is very important to understand that the hypothesis [forall n
--     m, P m -> m <> 0 -> P n] is eauto-friendly, whereas [forall n m, m
--     <> 0 -> P m -> P n] really isn't.  Guessing a value of [m] for
--     which [P m] holds and then checking that [m <> 0] holds works well
--     because there are few values of [m] for which [P m] holds. So, it
--     is likely that [eauto] comes up with the right one. On the other
--     hand, guessing a value of [m] for which [m <> 0] and then checking
--     that [P m] holds does not work well, because there are many values
--     of [m] that satisfy [m <> 0] but not [P m]. *)
-- 가정 [forall n m, P m -> m <> 0 -> P n]은 eauto가 잘 활용할 수 있지만
-- [forall n m, m <> 0 -> P m -> P n]은 그렇지 않다는 점이 중요하다. [P m]이 성립하는 [m]를 추측한
-- 뒤 [m <> 0]를 확인하는 방식은 잘 작동한다. [P m]을 만족하는 [m]가 적어 [eauto]이 바른 값을 찾을
-- 가능성이 크기 때문이다. 반대로 [m <> 0]를 만족하는 [m]을 추측한 뒤 [P m]을 확인하면 잘 되지
-- 않는다. [m <> 0]는 만족하지만 [P m]은 만족하지 않는 [m]이 많기 때문이다.
--
-- (* ================================================================= *)
-- (** ** Unfolding of Definitions During Proof-Search *)
-- ** 증명 탐색 중 정의 펼치기
--
-- (** The use of intermediate definitions is generally encouraged in a
--     formal development as it usually leads to more concise and more
--     readable statements. Yet, definitions can make it a little harder
--     to automate proofs. The problem is that it is not obvious for a
--     proof search mechanism to know when definitions need to be
--     unfolded. Note that a naive strategy that consists in unfolding
--     all definitions before calling proof search does not scale up to
--     large proofs, so we avoid it. This section introduces a few
--     techniques for avoiding to manually unfold definitions before
--     calling proof search. *)
-- 형식화에서 중간 정의는 명제를 간결하고 읽기 쉽게 만들지만 증명 자동화를 조금 어렵게 할 수도
-- 있다. 탐색 전술은 언제 정의를 펼쳐야 하는지 쉽게 알 수 없기 때문이다. 탐색 전에 모든 정의를
-- 펼치는 단순한 전략은 큰 증명에 적합하지 않다. 이 절에서는 탐색 전에 일일이 정의를 펼치지 않아도
-- 되는 기법을 알아본다.
--
-- (** To illustrate the treatment of definitions, let [P] be an abstract
--     property on natural numbers, and let [myFact] be a definition
--     denoting the proposition [P x] holds for any [x] less than or
--     equal to 3. *)
-- 예를 들어 [P]을 자연수에 대한 추상적인 성질로 두고, ‘3 이하인 모든 [x]에 대해 [P x]가
-- 성립한다’는 명제를 [myFact]로 정의하자.
--
-- Axiom P : nat -> Prop.
--
-- Definition myFact := forall x, x <= 3 -> P x.

def myFact (P : Nat → Prop) := ∀ x, x ≤ 3 → P x

--
-- (** Proving that [myFact] under the assumption that [P x] holds for
--     any [x] should be trivial. Yet, [auto] fails to prove it unless we
--     unfold the definition of [myFact] explicitly. *)
-- 모든 [x]에 대해 [P x]이라는 가정으로부터 [myFact]을 증명하는 일은 자명해 보인다. 하지만 [myFact]의
-- 정의를 명시적으로 펼쳐 주지 않으면 [auto]은 실패한다.
--
-- Lemma demo_hint_unfold_goal_1 :
--   (forall x, P x) ->
--   myFact.
-- Proof.
--   auto.                (* Proof search doesn't know what to do, *)
-- 증명 탐색은 어떻게 진행할지 알아내지 못한다.
--   unfold myFact. auto. (* unless we unfold the definition. *)
-- 정의를 펼쳐 주면 성공한다.
-- Qed.

theorem demo_hint_unfold_goal_1 (P : Nat → Prop) (h : ∀ x, P x) : myFact P := fun x _ => h x

--
-- (** To automate the unfolding of definitions that appear as proof
--     obligation, one can use the command [Hint Unfold myFact] to tell
--     Rocq that it should always try to unfold [myFact] when [myFact]
--     appears in the goal. *)
-- 증명 의무에 들어 있는 정의를 자동으로 펼치려면 [Hint Unfold myFact]으로 Rocq에 지시한다. 목표에
-- [myFact]가 나타날 때마다 [myFact]을 펼쳐 보라는 뜻이다.
--
-- Hint Unfold myFact : core.
--
-- (** This time, automation is able to see through the definition
--     of [myFact]. *)
-- 이번에는 자동화가 [myFact]의 정의 안을 들여다볼 수 있다.
--
-- Lemma demo_hint_unfold_goal_2 :
--   (forall x, P x) ->
--   myFact.
-- Proof. auto. Qed.

theorem demo_hint_unfold_goal_2 (P : Nat → Prop) (h : ∀ x, P x) : myFact P := by
  unfold myFact
  exact fun x _ => h x

--
-- (** However, the [Hint Unfold] mechanism only works for unfolding
--     definitions that appear in the goal. In general, proof search does
--     not unfold definitions from the context. For example, assume we
--     want to prove that [P 3] holds under the assumption that [True ->
--     myFact]. *)
-- 그러나 [Hint Unfold]은 목표에 등장한 정의를 펼칠 때만 작동한다. 일반적으로 탐색은 문맥에 있는
-- 정의를 펼치지 않는다. 예를 들어 [True -> myFact]라는 가정 아래 [P 3]을 증명하려 한다고 하자.
--
-- Lemma demo_hint_unfold_context_1 :
--   (True -> myFact) ->
--   P 3.
-- Proof.
--   intros.
--   auto.                      (* fails *)
-- 실패한다.
--   unfold myFact in *. auto.  (* succeeds *)
-- 성공한다.
-- Qed.

theorem demo_hint_unfold_context_1 (P : Nat → Prop) (h : True → myFact P) : P 3 := h trivial 3 (by decide)

--
-- (** There is actually one exception to the previous rule: a constant
--     occurring in an hypothesis is automatically unfolded if the
--     hypothesis can be directly applied to the current goal. For example,
--     [auto] can prove [myFact -> P 3], as illustrated below. *)
-- 한 가지 예외가 있다. 가정을 현재 목표에 바로 적용할 수 있으면 그 가정에 들어 있는 상수를
-- 자동으로 펼친다. 아래에서처럼 [auto]은 [myFact -> P 3]을 증명할 수 있다.
--
-- Lemma demo_hint_unfold_context_2 :
--   myFact ->
--   P 3.
-- Proof. auto. Qed.

theorem demo_hint_unfold_context_2 (P : Nat → Prop) (h : myFact P) : P 3 := h 3 (by decide)

--
-- (* ================================================================= *)
-- (** ** Automation for Proving Absurd Goals *)
-- ** 모순을 이용하는 증명의 자동화
--
-- (** In this section, we'll see that lemmas concluding on a negation
--     are generally not useful as hints, and that lemmas whose
--     conclusion is [False] can be useful hints but having too many of
--     them makes proof search inefficient. We'll also see a practical
--     work-around to the efficiency issue. *)
-- 결론이 부정인 보조정리는 보통 힌트로 유용하지 않다. 결론이 [False]인 보조정리는 유용할 수 있지만
-- 너무 많이 등록하면 탐색이 느려진다. 왜 그런지와 실용적인 해결책을 살펴보자.
--
-- (** Consider the following lemma, which asserts that a number
--     less than or equal to 3 is not greater than 3. *)
-- 다음 보조정리는 3 이하인 수가 3보다 클 수 없다는 뜻이다.
--
-- Parameter le_not_gt : forall x,
--   (x <= 3) ->
--   ~ (x > 3).

theorem le_not_gt (x : Nat) (h : x ≤ 3) : ¬ x > 3 := by omega

--
-- (** Equivalently, one could state that a number greater than three is
--     not less than or equal to 3. *)
-- 3보다 큰 수는 3 이하일 수 없다는 동치인 명제로 써도 된다.
--
-- Parameter gt_not_le : forall x,
--   (x > 3) ->
--   ~ (x <= 3).

theorem gt_not_le (x : Nat) (h : x > 3) : ¬ x ≤ 3 := by omega

--
-- (** In fact, both statements are equivalent to a third one stating
--     that [x <= 3] and [x > 3] are contradictory, in the sense that
--     they imply [False]. *)
-- 두 명제는 [x <= 3]과 [x > 3]이 함께 성립하면 [False]가 따라오므로 서로 모순이라는 세 번째
-- 명제와도 동치다.
--
-- Parameter le_gt_false : forall x,
--   (x <= 3) ->
--   (x > 3) ->
--   False.

theorem le_gt_false (x : Nat) (h : x ≤ 3) (j : x > 3) : False := by omega

--
-- (** The following investigation aim at figuring out which of the three
--     statments is the most convenient with respect to proof
--     automation. The following material is enclosed inside a [Section],
--     so as to restrict the scope of the hints that we are adding. In
--     other words, after the end of the section, the hints added within
--     the section will no longer be active. *)
-- 세 가지 표현 중 자동화에 가장 편한 것을 알아보자. 아래 내용을 [Section] 안에 넣어 새 힌트의
-- 범위를 제한한다. 절이 끝나면 여기서 등록한 힌트의 효력도 사라진다.
--
-- Section DemoAbsurd1.
--
-- (** Let's try to add the first lemma, [le_not_gt], as hint,
--     and see whether we can prove that the proposition
--     [exists x, x <= 3 /\ x > 3] is absurd. *)
-- 먼저 첫 번째 보조정리 [le_not_gt]을 힌트로 추가한 뒤 명제 [exists x, x <= 3 /\ x > 3]이 모순임을
-- 증명할 수 있는지 보자.
--
-- Hint Resolve le_not_gt : core.
--
-- Lemma demo_auto_absurd_1 :
--   (exists x, x <= 3 /\ x > 3) ->
--   False.
-- Proof.
--   intros. jauto_set. (* decomposes the assumption *)
-- 가정을 분해한다.
--   (* debug *) eauto. (* does not see that [le_not_gt] could apply *)
-- [le_not_gt]을 적용할 수 있음을 알아채지 못한다.
--   eapply le_not_gt. eauto. eauto.
-- Qed.

theorem demo_auto_absurd_1 (h : ∃ x : Nat, x ≤ 3 ∧ x > 3) : False := by
  obtain ⟨x, le, gt⟩ := h
  exact le_gt_false x le gt

--
-- (** The lemma [gt_not_le] is symmetric to [le_not_gt], so it will not
--     be any better. The third lemma, [le_gt_false], is a more useful
--     hint, because it concludes on [False], so proof search will try to
--     apply it when the current goal is [False]. *)
-- [gt_not_le]은 [le_not_gt]의 대칭적인 표현이므로 결과가 나아지지 않는다. 세 번째 보조정리
-- [le_gt_false]는 결론이 [False]이어서 현재 목표가 [False]이면 탐색이 적용을 시도한다. 이 때문에
-- 더 좋은 힌트가 된다.
--
-- Hint Resolve le_gt_false : core.
--
-- Lemma demo_auto_absurd_2 :
--   (exists x, x <= 3 /\ x > 3) ->
--   False.
-- Proof.
--   dup.
--
--   (* detailed version: *)
-- 자세히 쓴 형태
--   intros. jauto_set. (* debug *) eauto.
--
--   (* short version: *)
-- 줄여 쓴 형태
--   jauto.
-- Qed.

theorem demo_auto_absurd_2 (h : ∃ x : Nat, x ≤ 3 ∧ x > 3) : False := by
  obtain ⟨x, le, gt⟩ := h
  omega

--
-- (** In summary, a lemma of the form [H1 -> H2 -> False] is a much more
--     effective hint than [H1 -> ~ H2], even though the two statments
--     are equivalent up to the definition of the negation symbol [~]. *)
-- 부정 기호 [~]의 정의를 펼치면 두 명제는 동치지만, [H1 -> H2 -> False] 꼴의 보조정리가
-- [H1 -> ~ H2]보다 훨씬 효과적인 힌트가 된다.
--
-- (** That said, one should be careful with adding lemmas whose
--     conclusion is [False] as hint. The reason is that whenever
--     reaching the goal [False], the proof search mechanism will
--     potentially try to apply all the hints whose conclusion is [False]
--     before applying the appropriate one.  *)
-- 다만 결론이 [False]인 보조정리를 힌트로 추가할 때는 주의해야 한다. 목표 [False]에 도달할 때마다
-- 적합한 힌트를 찾기 전까지 결론이 [False]인 힌트를 모조리 시도할 수 있기 때문이다.
--
-- End DemoAbsurd1.
--
-- (** Adding lemmas whose conclusion is [False] as hint can be, locally,
--     a very effective solution. However, this approach does not scale
--     up for global hints.  For most practical applications, it is
--     reasonable to give the name of the lemmas to be exploited for
--     deriving a contradiction. The tactic [false H], provided by
--     [LibTactics] serves that purpose: [false H] replaces the goal
--     with [False] and calls [eapply H]. Its behavior is described next.
--     Observe that any of the three statements [le_not_gt], [gt_not_le]
--     or [le_gt_false] can be used. *)
-- 결론이 [False]인 힌트를 지역적으로 등록하는 방식은 매우 유용하지만 전역 힌트로 늘려 가기에는
-- 적합하지 않다. 실제로는 모순을 얻는 데 쓸 보조정리 이름을 지정하는 것이 합리적이다. [LibTactics]가
-- 제공하는 [false H]이 이를 위한 전술로, [false H]은 목표를 [False]로 바꾸고 [eapply H]를
-- 호출한다. 아래에서 동작을 살펴보자. [le_not_gt], [gt_not_le], [le_gt_false] 중 어느 형태를
-- 사용해도 된다.
--
-- Lemma demo_false : forall x,
--   (x <= 3) ->
--   (x > 3) ->
--   4 = 5.
-- Proof.
--   intros. dup 4.
--
--   (* A failed proof: *)
-- 실패하는 증명
--   - false. eapply le_gt_false.
--     + auto. (* here, [auto] does not prove [?x <= 3] by using [H] but
--              by using the lemma [le_refl : forall x, x <= x]. *)
-- 여기서 [auto]은 [H] 대신 보조정리 [le_refl : forall x, x <= x]을 써서 [?x <= 3]을 증명한다.
--     (* The second subgoal becomes [3 > 3], which is not provable. *)
-- 두 번째 하위 목표가 [3 > 3]이 되어 증명할 수 없다.
--     + skip.
--
--   (* A correct proof: *)
-- 올바른 증명
--   - false. eapply le_gt_false.
--     + eauto. (* here, [eauto] uses [H], as expected, to prove [?x <= 3] *)
-- 여기서는 예상한 대로 [eauto]이 [H]로 [?x <= 3]를 증명한다.
--     + eauto. (* so the second subgoal becomes [x > 3] *)
-- 따라서 두 번째 하위 목표는 [x > 3]이 된다.
--
--   (* The same proof using [false]: *)
-- [false]으로 쓴 같은 증명
--   - false le_gt_false. eauto. eauto.
--
--   (* The lemmas [le_not_gt] and [gt_not_le] work as well *)
-- [le_not_gt]과 [gt_not_le]을 써도 된다.
--   - false le_not_gt. eauto. eauto.
--
-- Abort.

theorem demo_false (x : Nat) (le : x ≤ 3) (gt : x > 3) : (4 : Nat) = 5 := (le_gt_false x le gt).elim

--
-- (** In the above example, [false le_gt_false; eauto] proves the goal,
--     but [false le_gt_false; auto] does not, because [auto] does not
--     correctly instantiate the existential variable. Note that [false*
--     le_gt_false] would not work either, because the star symbol tries
--     to call [auto] first. So, there are two possibilities for
--     completing the proof: either call [false le_gt_false; eauto], or
--     call [false* (le_gt_false 3)]. *)
-- 위 예제에서 [false le_gt_false; eauto]은 목표를 해결하지만 [false le_gt_false; auto]은 그렇지
-- 못하다. [auto]가 존재변수를 올바르게 구체화하지 못하기 때문이다. [false* le_gt_false]도 별표가
-- 먼저 [auto]를 호출하므로 성공하지 못한다. 증명을 끝내려면 [false le_gt_false; eauto]를
-- 호출하거나 [false* (le_gt_false 3)]을 호출하면 된다.
--
-- (* ================================================================= *)
-- (** ** Automation for Transitivity Lemmas *)
-- ** 추이성 보조정리의 자동화
--
-- (** Some lemmas should never be added as hints, because they would
--     very badly slow down proof search. The typical example is that of
--     transitivity results. This section describes the problem and
--     presents a general workaround.
-- 탐색을 크게 늦추는 보조정리는 힌트로 추가하지 말아야 한다. 추이성 정리가 대표적이다. 문제가
-- 무엇인지 살펴보고 일반적인 우회 방법을 알아보자.
--
--     Consider a subtyping relation, written [subtype S T], that relates
--     two object [S] and [T] of type [typ]. Assume that this relation
--     has been proved reflexive and transitive. The corresponding lemmas
--     are named [subtype_refl] and [subtype_trans]. *)
-- [typ] 타입의 두 대상 [S], [T] 사이의 부분 타입 관계를 [subtype S T]이라 쓰자. 이 관계의 반사성과
-- 추이성을 이미 증명했다고 하고, 해당 보조정리를 [subtype_refl]와 [subtype_trans]라고 하자.
--
-- Parameter typ : Type.
--
-- Parameter subtype : typ -> typ -> Prop.
--
-- Parameter subtype_refl : forall T,
--   subtype T T.
--
-- Parameter subtype_trans : forall S T U,
--   subtype S T -> subtype T U -> subtype S U.
--
-- (** Adding reflexivity as hint is generally a good idea,
--     so let's add reflexivity of subtyping as hint. *)
-- 반사성은 일반적으로 좋은 힌트다. 부분 타입 관계의 반사성을 힌트로 추가하자.
--
-- Hint Resolve subtype_refl : core.
--
-- (** Adding transitivity as hint is generally a bad idea.  To
--     understand why, let's add it as hint and see what happens.
--     Because we cannot remove hints once we've added them, we are going
--     to open a "Section," so as to restrict the scope of the
--     transitivity hint to that section. *)
-- 추이성은 보통 좋은 힌트가 아니다. 이유를 보기 위해 직접 추가해 보자. 일단 추가한 힌트를 제거할
-- 수 없으므로 새 Section을 열어 추이성 힌트가 이 절 안에서만 적용되도록 한다.
--
-- Section HintsTransitivity.
--
-- Hint Resolve subtype_trans : core.
--
-- (** Now, consider the goal [forall S T, subtype S T], which clearly has
--     no hope of being solved. Let's call [eauto] on this goal. *)
-- 도저히 증명할 수 없어 보이는 목표 [forall S T, subtype S T]에 [eauto]을 호출해 보자.
--
-- Lemma transitivity_bad_hint_1 : forall S T,
--   subtype S T.
-- Proof.
--   intros. (* debug *) eauto. (* Investigates 106 applications... *)
-- 적용 가능성을 106개나 살펴본다.
-- Abort.
--
-- 반사성과 추이성만으로 서로 다른 임의의 두 원소가 관계에 있다고 추론할 수 없다.
-- 마지막 가정은 제한된 탐색의 실패를 확인한 후에만 사용한다.
theorem transitivity_bad_hint_1 {α : Type} (sub : α → α → Prop)
    (refl : ∀ x, sub x x) (trans : ∀ {a b c}, sub a b → sub b c → sub a c)
    (a b : α) (given : sub a b) : sub a b := by
  fail_if_success solve_by_elim (maxDepth := 3) only [refl, trans]
  exact given

-- (** Note that after closing the section, the hint [subtype_trans]
--     is no longer active. *)
-- 절을 닫으면 힌트 [subtype_trans]은 더 이상 활성화되지 않는다.
--
-- End HintsTransitivity.
--
-- (** In the previous example, the proof search has spent a lot of time
--     trying to apply transitivity and reflexivity in every possible
--     way.  Its process can be summarized as follows. The first goal is
--     [subtype S T]. Since reflexivity does not apply, [eauto] invokes
--     transitivity, which produces two subgoals, [subtype S ?X] and
--     [subtype ?X T]. Solving the first subgoal, [subtype S ?X], is
--     straightforward, it suffices to apply reflexivity. This unifies
--     [?X] with [S]. So, the second sugoal, [subtype ?X T],
--     becomes [subtype S T], which is exactly what we started from...
-- 앞의 예에서 탐색은 추이성과 반사성을 온갖 방식으로 적용하느라 많은 시간을 썼다. 첫 목표는
-- [subtype S T]이다. 반사성이 적용되지 않아 [eauto]이 추이성을 적용하면 하위 목표 [subtype S ?X]와
-- [subtype ?X T]이 생긴다. 첫 목표 [subtype S ?X]는 반사성을 적용해 쉽게 풀지만 이로써 [?X]와 [S]이
-- 단일화된다. 결국 둘째 하위 목표 [subtype ?X T]은 출발점이었던 [subtype S T]이 된다.
--
--     The problem with the transitivity lemma is that it is applicable
--     to any goal concluding on a subtyping relation. Because of this,
--     [eauto] keeps trying to apply it even though it most often doesn't
--     help to solve the goal. So, one should never add a transitivity
--     lemma as a hint for proof search. *)
-- 추이성 보조정리는 결론이 부분 타입 관계인 모든 목표에 적용할 수 있다. 그래서 대부분 도움이 되지
-- 않는데도 [eauto]은 계속 적용하려고 한다. 추이성 보조정리를 일반 증명 탐색 힌트로 등록하면 안
-- 되는 이유다.
--
-- (** There is a general workaround for having automation to exploit
--     transitivity lemmas without giving up on efficiency. This workaround
--     relies on a powerful mechanism called "external hint." This
--     mechanism allows to manually describe the condition under which
--     a particular lemma should be tried out during proof search.
-- 효율을 유지하면서 자동화가 추이성 보조정리를 쓰도록 하려면 ‘외부 힌트’를 활용할 수 있다. 이
-- 기능을 쓰면 탐색 중 특정 보조정리를 시도할 조건을 직접 지정할 수 있다.
--
--     For the case of transitivity of subtyping, we are going to tell
--     Rocq to try and apply the transitivity lemma on a goal of the form
--     [subtype S U] only when the proof context already contains an
--     assumption either of the form [subtype S T] or of the form
--     [subtype T U]. In other words, we only apply the transitivity
--     lemma when there is some evidence that this application might
--     help.  To set up this "external hint," one has to write the
--     following. *)
-- 부분 타입 추이성의 경우에는 목표가 [subtype S U] 꼴이고 증명 문맥에 [subtype S T]이나
-- [subtype T U] 꼴의 가정이 이미 있을 때만 추이성 보조정리를 시도하게 하자. 적용이 도움 될 단서가
-- 있을 때만 시도하는 것이다. 외부 힌트를 다음과 같이 작성한다.
--
-- Hint Extern 1 (subtype ?S ?U) =>
--   match goal with
--   | H: subtype S ?T |- _ => apply (@subtype_trans S T U)
--   | H: subtype ?T U |- _ => apply (@subtype_trans S T U)
--   end : core.
--
-- (** This hint declaration can be understood as follows.
-- 힌트 선언을 차례로 읽어 보자.
--     - "Hint Extern" introduces the hint.
-- - "Hint Extern"으로 힌트를 등록한다.
--     - The number "1" corresponds to a priority for proof search.
--       It doesn't matter so much what priority is used in practice.
-- - 숫자 "1"은 탐색 우선순위다. 실제로는 어느 순위로 정하든 크게 중요하지 않다.
--     - The pattern [subtype ?S ?U] describes the kind of goal on
--       which the pattern should apply. The question marks are used
--       to indicate that the variables [?S] and [?U] should be bound
--       to some value in the rest of the hint description.
-- - 패턴 [subtype ?S ?U]은 힌트가 적용될 목표의 형태를 나타낸다. 물음표는 나머지 힌트 선언에서 쓸
-- 변수 [?S], [?U]를 일치하는 값에 묶으라는 표시다.
--     - The construction [match goal with ... end] tries to recognize
--       patterns in the goal, or in the proof context, or both.
-- - [match goal with ... end] 구문은 목표나 증명 문맥, 또는 양쪽에서 패턴을 찾는다.
--     - The first pattern is [H: subtype S ?T |- _]. It indices that
--       the context should contain an hypothesis [H] of type
--       [subtype S ?T], where [S] has to be the same as in the goal,
--       and where [?T] can have any value.
-- - 첫 번째 패턴 [H: subtype S ?T |- _]은 문맥에 타입이 [subtype S ?T]인 가정 [H]이 있어야 한다는
-- 뜻이다. [S]은 목표의 값과 같아야 하고 [?T]는 어떤 값이든 된다.
--     - The symbol [|- _] at the end of [H: subtype S ?T |- _] indicates
--       that we do not impose further condition on how the proof
--       obligation has to look like.
-- - [H: subtype S ?T |- _] 끝의 [|- _]은 증명 의무의 모양에 더 이상의 조건을 걸지 않는다는 뜻이다.
--     - The branch [=> apply (@subtype_trans S T U)] that follows
--       indicates that if the goal has the form [subtype S U] and if
--       there exists an hypothesis of the form [subtype S T], then
--       we should try and apply transitivity lemma instantiated on
--       the arguments [S], [T] and [U]. (Note: the symbol [@] in front of
--       [subtype_trans] is only actually needed when the "Implicit Arguments"
--       feature is activated.)
-- - 다음 분기 [=> apply (@subtype_trans S T U)]은 목표가 [subtype S U] 꼴이고 [subtype S T] 꼴의
-- 가정이 있으면 인자 [S], [T], [U]로 추이성 보조정리를 구체화해 적용하라는 뜻이다. ([subtype_trans]
-- 앞의 [@]은 "Implicit Arguments"를 활성화했을 때만 필요하다.)
--     - The other branch, which corresponds to an hypothesis of the form
--       [H: subtype ?T U] is symmetrical.
-- - [H: subtype ?T U] 꼴의 가정에 해당하는 다른 분기도 대칭적으로 해석한다.
--
--     Note: the same external hint can be reused for any other transitive
--     relation, simply by renaming [subtype] into the name of that relation. *)
-- [subtype]을 다른 추이적 관계의 이름으로 바꾸면 같은 외부 힌트를 그 관계에 재사용할 수 있다.
--
-- (** Let us see an example illustrating how the hint works. *)
-- 힌트가 작동하는 예제를 보자.
--
-- Lemma transitivity_workaround_1 : forall T1 T2 T3 T4,
--   subtype T1 T2 ->
--   subtype T2 T3 ->
--   subtype T3 T4 ->
--   subtype T1 T4.
-- Proof.
--   intros. (* debug *) eauto. (* The trace shows the external hint being used *)
-- 실행 흔적에 외부 힌트를 사용한 단계가 보인다.
-- Qed.

theorem transitivity_workaround_1 {α : Type} (sub : α → α → Prop)
    (trans : ∀ {a b c}, sub a b → sub b c → sub a c) {a b c d : α}
    (ab : sub a b) (bc : sub b c) (cd : sub c d) : sub a d := by
  -- 중간점을 새로 추측하는 대신 문맥에서 시작점이 맞는 증거를 선택한다.
  apply trans ab
  apply trans bc
  exact cd

--
-- (** We may also check that the new external hint does not suffer from the
--     complexity blow up. *)
-- 새 외부 힌트가 탐색량을 폭발적으로 늘리지 않는지도 확인할 수 있다.
--
-- Lemma transitivity_workaround_2 : forall S T,
--   subtype S T.
-- Proof.
--   intros. (* debug *) eauto. (* Investigates 0 applications *)
-- 적용 시도 횟수는 0이다.
-- Abort.
--
-- (* ################################################################# *)
-- 연결할 증거가 없으면 추이성을 적용하지 않는다. 자연수의 등호가 반례다.
theorem transitivity_workaround_2 : ¬ (∀ a b : Nat, a = b) := by
  intro allEqual
  have impossible : (0 : Nat) = 1 := allEqual 0 1
  cases impossible

-- (** * Decision Procedures *)
-- * 판정 절차
--
-- (** A decision procedure is able to solve proof obligations whose
--     statement admits a particular form. This section describes three
--     useful decision procedures. The tactic [lia] handles goals
--     involving arithmetic and inequalities, but not general
--     multiplications.  The tactic [ring] handles goals involving
--     arithmetic, including multiplications, but does not support
--     inequalities. The tactic [congruence] is able to prove equalities
--     and inequalities by exploiting equalities available in the proof
--     context. *)
-- 판정 절차는 특정한 꼴의 명제를 증명하는 문제를 해결한다. 여기서는 세 가지를 다룬다. [lia]은
-- 산술식과 부등식을 처리하지만 일반적인 곱셈은 처리하지 않는다. [ring]은 곱셈을 포함한 산술식을
-- 처리하지만 부등식은 지원하지 않는다. [congruence]는 문맥의 등식으로 등식이나 두 값이 같지 않음을
-- 증명할 수 있다.
--
-- (* ================================================================= *)
-- (** ** Lia *)
-- ** lia 전술
--
-- (** The tactic [lia] supports natural numbers (type [nat]) as well as
--     integers (type [Z], available by including the module [ZArith]).
--     It supports addition, substraction, equalities and inequalities.
--     Before using [lia], one needs to import the module [Lia],
--     as follows. *)
-- [lia]은 자연수(타입 [nat])와 정수(모듈 [ZArith]을 불러오면 쓸 수 있는 타입 [Z])를 모두 다룬다.
-- 덧셈, 뺄셈, 등식, 부등식을 지원한다. [lia]를 쓰기 전에 다음처럼 모듈 [Lia]를 불러와야 한다.
--
-- From Stdlib Require Import Lia.
--
-- (** Here is an example. Let [x] and [y] be two natural numbers
--     (they cannot be negative). Assume [y] is less than 4, assume
--     [x+x+1] is less than [y], and assume [x] is not zero. Then,
--     it must be the case that [x] is equal to one. *)
-- 음수가 될 수 없는 두 자연수 [x]과 [y]을 생각하자. [y]가 4보다 작고 [x+x+1]이 [y]보다 작으며 [x]가
-- 0이 아니라고 가정하면 [x]은 1이어야 한다.
--
-- Lemma lia_demo_1 : forall (x y : nat),
--   (y <= 4) ->
--   (x + x + 1 <= y) ->
--   (x <> 0) ->
--   (x = 1).
-- Proof. intros. lia. Qed.

theorem lia_demo_1 (x y : Nat) (h : y ≤ 4) (i : x+x+1 ≤ y) (j : x ≠ 0) :
    x = 1 := by omega

--
-- (** Another example: if [z] is the mean of [x] and [y], and if the
--     difference between [x] and [y] is at most [4], then the difference
--     between [x] and [z] is at most 2. *)
-- 또 다른 예로 [z]이 [x]과 [y]의 평균이고 [x]과 [y]의 차이가 [4] 이하이면 [x]과 [z]의 차이는 2
-- 이하이다.
--
-- Lemma lia_demo_2 : forall (x y z : nat),
--   (x + y = z + z) ->
--   (x - y <= 4) ->
--   (x - z <= 2).
-- Proof. intros. lia. Qed.

theorem lia_demo_2 (x y z : Nat) (h : x+y = z+z) (i : x-y ≤ 4) :
    x-z ≤ 2 := by omega

--
-- (** One can proof [False] using [lia] if the mathematical facts
--     from the context are contradictory. In the following example,
--     the constraints on the values [x] and [y] cannot be all
--     satisfied in the same time. *)
-- 문맥의 수학적 사실들이 모순이면 [lia]을 사용해 [False]을 증명할 수 있다. 아래에서는 [x]와 [y]에
-- 대한 조건을 동시에 만족시킬 수 없다.
--
-- Lemma lia_demo_3 : forall (x y : nat),
--   (x + 5 <= y) ->
--   (y - x < 3) ->
--   False.
-- Proof. intros. lia. Qed.

theorem lia_demo_3 (x y : Nat) (h : x+5 ≤ y) (i : y-x < 3) : False := by omega

--
-- (** Note: [lia] can prove a goal by contradiction only if its
--     conclusion reduces to [False]. The tactic [lia] always fails
--     when the conclusion is an arbitrary proposition [P], even though
--     [False] implies any proposition [P] (by [ex_falso_quodlibet]). *)
-- [lia]이 모순을 이용해 목표를 증명하려면 결론이 [False]로 축약되어야 한다. [False]에서 임의의 [P]가
-- 따라오지만([ex_falso_quodlibet]에 의한다), 결론이 임의의 명제 [P]이면 [lia]는 항상 실패한다.
--
-- Lemma lia_demo_4 : forall (x y : nat) (P : Prop),
--   (x + 5 <= y) ->
--   (y - x < 3) ->
--   P.
-- Proof.
--   intros.
--   (* The [lia] tactic can solve non arithmetic goals
--      provided there is a contradiction that it can derive
--      from arithmetic hypotheses *)
-- [lia]은 산술 가정에서 모순을 도출할 수 있으면 산술식이 아닌 목표도 해결할 수 있다.
--   lia.
-- Qed.

theorem lia_demo_4 (x y : Nat) (P : Prop) (h : x+5 ≤ y) (i : y-x < 3) : P :=
  False.elim (lia_demo_3 x y h i)

--
-- (* ================================================================= *)
-- (** ** Ring *)
-- ** ring 전술
--
-- (** Compared with [lia], the tactic [ring] adds support for
--     multiplications, however it gives up the ability to reason on
--     inequations. Moreover, it supports only integers (type [Z]) and
--     not natural numbers (type [nat]). Here is an example showing how
--     to use [ring]. *)
-- [ring]은 [lia]과 달리 곱셈을 처리하지만 부등식은 추론하지 못한다. 또한 정수(타입 [Z])에서만
-- 동작하고 자연수(타입 [nat])는 지원하지 않는다. [ring]의 사용 예를 보자.
--
-- From Stdlib Require Import ZArith.
-- Module RingDemo.
--   Open Scope Z_scope.
--   (* Arithmetic symbols are now interpreted in [Z] *)
-- 이제 산술 기호는 [Z]에서 해석한다.
--
-- Lemma ring_demo : forall (x y z : Z),
--     x * (y + z) - z * 3 * x
--   = x * y - 2 * x * z.
-- Proof. intros. ring. Qed.

theorem ring_demo (x y z : Int) : x * (y + z) - z * 3 * x = x * y - 2 * x * z := by grind

--
-- End RingDemo.
--
-- (* ================================================================= *)
-- (** ** Congruence *)
-- ** 합동성
--
-- (** The tactic [congruence] is able to exploit equalities from the
--     proof context in order to automatically perform the rewriting
--     operations necessary to establish a goal. It is slightly more
--     powerful than the tactic [subst], which can only handle equalities
--     of the form [x = e] where [x] is a variable and [e] an
--     expression. *)
-- [congruence]은 증명 문맥의 등식을 이용해 목표에 필요한 다시 쓰기를 자동으로 수행한다. [subst]은
-- [x]이 변수이고 [e]가 식인 [x = e] 꼴의 등식만 처리할 수 있으므로 [congruence]이 조금 더 강하다.
--
-- Lemma congruence_demo_1 :
--    forall (f : nat->nat->nat) (g h : nat->nat) (x y z : nat),
--    f (g x) (g y) = z ->
--    2 = g x ->
--    g y = h z ->
--    f 2 (h z) = z.
-- Proof. intros. congruence. Qed.

theorem congruence_demo_1 (f : Nat → Nat → Nat) (g h : Nat → Nat) (x y z : Nat)
    (hz : f (g x) (g y) = z) (hx : 2 = g x) (hy : g y = h z) : f 2 (h z) = z := by
  rw [hx, ← hy, hz]

--
-- (** Moreover, [congruence] is able to exploit universally quantified
--     equalities, for example [forall a, g a = h a]. *)
-- 게다가 [congruence]은 [forall a, g a = h a] 같은 전칭 양화된 등식도 활용할 수 있다.
--
-- Lemma congruence_demo_2 :
--    forall (f : nat->nat->nat) (g h : nat->nat) (x y z : nat),
--    (forall a, g a = h a) ->
--    f (g x) (g y) = z ->
--    g x = 2 ->
--    f 2 (h y) = z.
-- Proof. congruence. Qed.

theorem congruence_demo_2 (f : Nat → Nat → Nat) (g h : Nat → Nat) (x y z : Nat)
    (hg : ∀ a, g a = h a) (hz : f (g x) (g y) = z) (hx : g x = 2) : f 2 (h y) = z := by
  rw [← hx, ← hg y, hz]

--
-- (** Next is an example where [congruence] is very useful. *)
-- 다음은 [congruence]이 특히 유용한 예다.
--
-- Lemma congruence_demo_4 : forall (f g : nat->nat),
--   (forall a, f a = g a) ->
--   f (g (g 2)) = g (f (f 2)).
-- Proof. congruence. Qed.

theorem congruence_demo_4 (f g : Nat → Nat) (h : ∀ a, f a = g a) :
    f (g (g 2)) = g (f (f 2)) := by simp only [h]

--
-- (** The tactic [congruence] is able to prove a contradiction if the
--     goal entails an equality that contradicts an inequality available
--     in the proof context. *)
-- [congruence]은 목표에서 따라오는 등식이 증명 문맥에 있는 비동등 가정과 충돌하면 모순을 증명할 수
-- 있다.
--
-- Lemma congruence_demo_3 :
--    forall (f g h : nat->nat) (x : nat),
--    (forall a, f a = h a) ->
--    g x = f x ->
--    g x <> h x ->
--    False.
-- Proof. congruence. Qed.

theorem congruence_demo_3 (f g h : Nat → Nat) (x : Nat) (hf : ∀ a, f a = h a)
    (he : g x = f x) (hne : g x ≠ h x) : False := hne (he.trans (hf x))

--
-- (** One of the strengths of [congruence] is that it is a very fast
--     tactic. So, one should not hesitate to invoke it wherever it might
--     help. *)
-- [congruence]의 강점은 실행 속도가 매우 빠르다는 것이다. 도움이 될 만한 곳에서는 부담 없이 호출해
-- 보자.
--
-- (* ################################################################# *)
-- (** * Summary *)
-- * 요약
--
-- (** Let us summarize the main automation tactics available.
-- 사용할 수 있는 주요 자동화 전술을 정리해 보자.
--
--     - [auto] automatically applies [reflexivity], [assumption], and [apply].
-- - [auto]은 [reflexivity], [assumption], [apply]을 자동으로 적용한다.
--
--     - [eauto] moreover tries [eapply], and in particular can instantiate
--       existentials in the conclusion.
-- - [eauto]은 [eapply]도 시도하며, 특히 결론의 존재변수를 구체화할 수 있다.
--
--     - [info_auto], [info_eauto], [debug auto] and [debug eauto] can be used
--       to obtain details on the proof search process.
-- - [info_auto], [info_eauto], [debug auto], [debug eauto]으로 증명 탐색 과정을 자세히 살펴볼 수
-- 있다.
--
--     - [iauto] extends [eauto] with support for negation, conjunctions, and
--       disjunctions. However, its support for disjunction can make it
--       exponentially slow.
-- - [iauto]은 [eauto]을 확장해 부정, 논리곱, 논리합을 지원한다. 단, 논리합을 처리하다가 탐색
-- 시간이 지수적으로 늘 수 있다.
--
--     - [jauto] extends [eauto] with support for negation, conjunctions, and
--       existential at the head of hypothesis.
-- - [jauto]은 [eauto]을 확장해 부정, 논리곱, 가정 맨 앞의 존재 양화를 처리한다.
--
--     - [congruence] helps reasoning about equalities and inequalities.
-- - [congruence]은 등식과 비동등을 추론하는 데 유용하다.
--
--     - [lia] proves arithmetic goals with equalities and inequalities,
--       but it does not support multiplication.
-- - [lia]은 등식과 부등식이 있는 산술 목표를 증명하지만 곱셈을 지원하지 않는다.
--
--     - [ring] proves arithmetic goals with multiplications, but does not
--       support inequalities.
-- - [ring]은 곱셈이 있는 산술 목표를 증명하지만 부등식은 지원하지 않는다.
--
--     In order to set up automation appropriately, keep in mind the following
--     rule of thumbs:
-- 자동화를 설정할 때는 다음 원칙을 참고하자.
--
--     - automation is all about balance: not enough automation makes proofs
--       not very robust on change, whereas too much automation makes proofs
--       very hard to fix when they break.
-- - 자동화에는 균형이 필요하다. 너무 적으면 수정에 쉽게 깨지는 증명이 되고, 너무 많으면 일단 깨진
-- 증명을 고치기가 매우 어렵다.
--
--     - if a lemma is not goal directed (i.e., some of its variables do not
--       occur in its conclusion), then the premises need to be ordered in
--       such a way that proving the first premises maximizes the chances of
--       correctly instantiating the variables that do not occur in the conclusion.
-- - 보조정리가 목표 지향적이지 않으면 일부 변수는 결론만 보고 값을 정할 수 없다. 이때는 앞에 놓인
-- 전제들을 증명하는 과정에서 그 변수들의 값도 올바르게 정해지도록 전제 순서를 잡는다.
--
--     - a lemma whose conclusion is [False] should only be added as a local
--       hint, i.e., as a hint within the current section.
-- - 결론이 [False]인 보조정리는 현재 절 안에서만 유효한 지역 힌트로 추가한다.
--
--     - a transitivity lemma should never be considered as hint; if automation
--       of transitivity reasoning is really necessary, an [Extern Hint] needs
--       to be set up.
-- - 추이성 보조정리는 일반 힌트로 등록하지 않는다. 추이성 추론을 꼭 자동화해야 한다면
-- [Extern Hint]을 설정한다.
--
--     - a definition usually needs to be accompanied with a [Hint Unfold].
-- - 정의에는 대개 [Hint Unfold]을 함께 등록해야 한다.
--
--     Becoming a master in the black art of automation certainly requires
--     some investment, however this investment will pay off very quickly.
-- 증명 자동화의 묘미를 익히려면 시간과 노력이 들지만 그 효과도 금세 체감할 수 있다.
-- *)
--
-- (* 2026-08-24 09:57 *)

end PLF.UseAuto
