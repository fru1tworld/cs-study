import SoftwareFoundation.«02_PLF».ch01_Equiv
import SoftwareFoundation.«02_PLF».ch08_StlcProp
import SoftwareFoundation.«02_PLF».ch10_Sub

namespace PLF.UseTactics

-- (** * UseTactics: Tactic Library for Rocq: A Gentle Introduction *)
-- * UseTactics: 예제로 익히는 Rocq 전술 라이브러리
--
-- (* Chapter written and maintained by Arthur Chargueraud *)
-- 이 장은 Arthur Chargueraud가 집필하고 관리한다.
--
-- (** Rocq comes with a set of builtin tactics, such as [reflexivity],
--     [intros], [inversion] and so on. While it is possible to conduct
--     proofs using only those tactics, you can significantly increase
--     your productivity by working with a set of more powerful tactics.
--     This chapter describes a number of such useful tactics, which, for
--     various reasons, are not yet available by default in Rocq.  These
--     tactics are defined in the [LibTactics.v] file. *)
-- Rocq에는 [reflexivity], [intros], [inversion] 등의 내장 전술이 있다. 이것만으로도 증명할 수
-- 있지만 좀 더 강한 전술을 함께 쓰면 생산성을 크게 높일 수 있다. 이 장에서는 여러 이유로 Rocq의
-- 기본 배포판에 아직 들어 있지 않은 유용한 전술들을 소개한다. 각 전술은 [LibTactics.v] 파일에
-- 정의되어 있다.
--
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
--
-- From Stdlib Require Import Arith.
--
-- From PLF Require Maps.
-- From PLF Require Stlc.
-- From PLF Require Types.
-- From PLF Require Smallstep.
-- From PLF Require LibTactics.
-- From PLF Require Equiv.
-- From PLF Require References.
-- From PLF Require Hoare.
-- From PLF Require Sub.
--
-- Import LibTactics.
--
-- (** Remark: SSReflect is another package providing powerful tactics.
--     The library "LibTactics" differs from "SSReflect" in two respects:
-- 강력한 전술을 제공하는 패키지로 SSReflect도 있다. LibTactics와 SSReflect에는 두 가지 차이가
-- 있다.
--         - "SSReflect" was primarily developed for proving mathematical
--           theorems, whereas "LibTactics" was primarily developed for proving
--           theorems on programming languages. In particular, "LibTactics"
--           provides a number of useful tactics that have no counterpart in the
--           "SSReflect" package.
-- - SSReflect는 주로 수학 정리 증명을 위해, LibTactics는 주로 프로그래밍 언어에 관한 정리 증명을
-- 위해 개발했다. 특히 LibTactics에는 SSReflect에서 대응하는 기능을 찾기 어려운 유용한 전술이 여럿
-- 있다.
--         - "SSReflect" entirely rethinks the presentation of tactics,
--           whereas "LibTactics" mostly stick to the traditional
--           presentation of Rocq tactics, simply providing a number of
--           additional tactics.  For this reason, "LibTactics" is
--           probably easier to get started with than "SSReflect". *)
-- - SSReflect는 전술을 표현하는 방식 전체를 새로 설계했다. LibTactics는 대체로 전통적인 Rocq
-- 전술의 표현 방식을 유지하면서 전술을 추가한다. 이 때문에 LibTactics가 처음 접하기에는 아마 더
-- 수월할 것이다.
--
-- (** This chapter is a tutorial focusing on the most useful features
--     from the "LibTactics" library. It does not aim at presenting all
--     the features of "LibTactics". The detailed specification of tactics
--     can be found in the source file [LibTactics.v]. Further documentation
--     as well as demos can be found at {https://www.chargueraud.org/softs/tlc/}. *)
-- 이 장은 LibTactics에서 가장 유용한 기능을 익히는 입문서다. 모든 기능을 다루지는 않는다. 상세
-- 명세는 소스 파일 [LibTactics.v]에 있으며 추가 문서와 시연은 {https://www.chargueraud.org/softs/tlc/}에서
-- 볼 수 있다.
--
-- (** In this tutorial, tactics are presented using examples taken from
--     the core chapters of the "Software Foundations" course. To illustrate
--     the various ways in which a given tactic can be used, we use a
--     tactic that duplicates a given goal. More precisely, [dup] produces
--     two copies of the current goal, and [dup n] produces [n] copies of it. *)
-- Software Foundations 핵심 장에서 가져온 예제로 전술을 소개한다. 한 전술을 여러 방식으로 사용하는
-- 모습을 비교하고자 목표를 복제하는 전술을 쓴다. [dup]은 현재 목표의 사본 두 개를 만들고 [dup n]은
-- [n]개를 만든다.
--
-- (* ################################################################# *)
-- (** * Tactics for Naming and Performing Inversion *)
-- * 가정에 이름 붙이기와 역전
--
-- (** This section presents the following tactics:
-- 이 절에서 다룰 전술은 다음과 같다.
--     - [introv], for naming hypotheses more efficiently,
-- - [introv]은 가정 이름을 효율적으로 붙인다.
--     - [inverts], for improving the [inversion] tactic. *)
-- - [inverts]은 [inversion]을 개선한다.
--
-- (* ================================================================= *)
-- (** ** The Tactic [introv] *)
-- ** [introv] 전술
--
-- Module IntrovExamples.
--
-- Import Maps.
-- Import Imp.
-- Import Equiv.
-- Import Stlc.
-- (** The tactic [introv] allows to automatically introduce the
--     variables of a theorem and explicitly name the hypotheses
--     involved. In the example shown next, the variables [c],
--     [st], [st1] and [st2] involved in the statement of determinism
--     need not be named explicitly, because their names were already
--     given in the statement of the lemma. On the contrary, it is
--     useful to provide names for the two hypotheses, which we
--     name [E1] and [E2], respectively. *)
-- [introv]은 정리의 변수는 자동으로 도입하고 필요한 가정에는 직접 이름을 붙이게 해 준다. 다음
-- 결정성 예제의 변수 [c], [st], [st1], [st2]는 보조정리의 명제에서 이미 이름을 정했으므로 다시
-- 지정할 필요가 없다. 반면 두 가정에는 [E1]와 [E2]처럼 이름을 붙이는 것이 유용하다.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. (* was [intros c st st1 st2 E1 E2] *)
-- 기존: [intros c st st1 st2 E1 E2]
-- Abort.

theorem IntrovExamples.ceval_deterministic {c : Com} {s t u : State}
    (e₁ : Com.EvalR c s t) (e₂ : Com.EvalR c s u) : t = u := _root_.ceval_deterministic e₁ e₂

--
-- (** When there is no hypothesis to be named, one can call
--     [introv] without any argument. *)
-- 이름 붙일 가정이 없으면 [introv]을 인자 없이 호출하면 된다.
--
-- Theorem dist_exists_or : forall (X:Type) (P Q : X -> Prop),
--   (exists x, P x \/ Q x) <-> (exists x, P x) \/ (exists x, Q x).
-- Proof.
--   introv. (* was [intros X P Q] *)
-- 기존: [intros X P Q]
-- Abort.

theorem dist_exists_or {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x) := by
  constructor
  · rintro ⟨x, hx | hx⟩
    · exact Or.inl ⟨x, hx⟩
    · exact Or.inr ⟨x, hx⟩
  · rintro (⟨x, hx⟩ | ⟨x, hx⟩)
    · exact ⟨x, Or.inl hx⟩
    · exact ⟨x, Or.inr hx⟩

--
-- (** The tactic [introv] also applies to statements in which
--     [forall] and [->] are interleaved. *)
-- [introv]은 [forall]과 [->]가 번갈아 나오는 명제에도 적용할 수 있다.
--
-- Theorem ceval_deterministic': forall c st st1,
--   (st =[ c ]=> st1) ->
--   forall st2,
--   (st =[ c ]=> st2) ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. (* was [intros c st st1 E1 st2 E2] *)
-- 기존: [intros c st st1 E1 st2 E2]
-- Abort.

theorem IntrovExamples.ceval_deterministic' {c : Com} {s t : State} (e₁ : Com.EvalR c s t) :
    ∀ u, Com.EvalR c s u → t = u := fun _ e₂ => _root_.ceval_deterministic e₁ e₂

--
-- (** Like the arguments of [intros], the arguments of [introv]
--     can be structured patterns. *)
-- [intros]에서처럼 [introv]의 인자에도 구조화된 패턴을 쓸 수 있다.
--
-- Theorem exists_impl: forall X (P : X -> Prop) (Q : Prop) (R : Prop),
--   (forall x, P x -> Q) ->
--   ((exists x, P x) -> Q).
-- Proof.
--   introv [x H2]. eauto.
--   (* same as [intros X P Q R H1 [x H2].], which is itself short
--      for [intros X P Q R H1 H2. destruct H2 as [x H2].] *)
-- [intros X P Q R H1 [x H2].]과 같다. [intros X P Q R H1 [x H2].] 자체는
-- [intros X P Q R H1 H2. destruct H2 as [x H2].]의 축약 표기다.
-- Qed.

theorem exists_impl {α : Type} (P : α → Prop) (Q : Prop)
    (h : ∀ x, P x → Q) : (∃ x, P x) → Q := by
  rintro ⟨x, hx⟩
  exact h x hx

--
-- (** Remark: the tactic [introv] works even when definitions
--     need to be unfolded in order to reveal hypotheses. *)
-- 가정을 드러내기 위해 정의를 펼쳐야 하는 경우에도 [introv]이 작동한다.
--
-- End IntrovExamples.
--
-- (* ================================================================= *)
-- (** ** The Tactic [inverts] *)
-- ** [inverts] 전술
--
-- Module InvertsExamples.
-- Import Maps.
-- Import Imp.
-- Import Equiv.
--
-- (** The [inversion] tactic of Rocq is not very satisfying for
--     three reasons. First, it produces a bunch of equalities
--     which one typically wants to substitute away, using [subst].
--     Second, it introduces meaningless names for hypotheses.
--     Third, a call to [inversion H] does not remove [H] from the
--     context, even though in most cases an hypothesis is no longer
--     needed after being inverted. The tactic [inverts] address all
--     of these three issues. It is intented to be used in place of
--     the tactic [inversion]. *)
-- Rocq의 [inversion]에는 아쉬운 점이 세 가지 있다. 첫째, 대개 [subst]로 곧바로 치환해 없앨 등식을
-- 여럿 만든다. 둘째, 가정에 뜻을 알아보기 어려운 이름을 붙인다. 셋째, 역전한 가정은 대개 다시
-- 필요하지 않은데 [inversion H]를 호출해도 [H]이 문맥에 남는다. [inverts]는 이 세 문제를 해결하며
-- [inversion]를 대신해 쓰도록 만든 전술이다.
--
-- (** The following example illustrates how the tactic [inverts H]
--     behaves mostly like [inversion H] except that it performs
--     some substitutions in order to eliminate the trivial equalities
--     that are being produced by [inversion]. *)
-- 아래에서 [inverts H]은 대체로 [inversion H]처럼 동작하면서 [inversion]가 만든 자명한 등식을
-- 치환으로 없앤다.
--
-- Theorem skip_left: forall c,
--   cequiv <{skip; c}> c.
-- Proof.
--   introv. split; intros H.
--   dup. (* duplicate the goal for comparison *)
-- 비교를 위해 목표를 복제한다.
--   (* was... *)
--   - inversion H. subst. inversion H2. subst. assumption.
--   (* now... *)
--   - inverts H. inverts H2. assumption.
-- Abort.

theorem InvertsExamples.skip_left (c : Com) : Equiv.equiv (.seq .skip c) c := Com.skip_left

--
-- (** A slightly more interesting example appears next. *)
-- 다음은 조금 더 흥미로운 예제다.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. generalize dependent st2.
--   induction E1; intros st2 E2.
--   admit. admit. (* skip some basic cases *)
-- 몇 가지 기본적인 경우는 건너뛴다.
--   dup. (* duplicate the goal for comparison *)
-- 비교를 위해 목표를 복제한다.
--   (* was: *)
-- 기존 형태
--   - inversion E2. subst. admit.
--   (* now: *)
-- 새 형태
--   - inverts E2. admit.
-- Abort.

theorem InvertsExamples.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := _root_.ceval_deterministic h k

--
-- (** The tactic [inverts H as.] is like [inverts H] except that the
--     variables and hypotheses being produced are placed in the goal
--     rather than in the context. This strategy allows naming those
--     new variables and hypotheses explicitly, using either [intros]
--     or [introv]. *)
-- [inverts H as.]은 [inverts H]처럼 동작하되 생성한 변수와 가정을 문맥에 곧바로 넣지 않고 목표
-- 안에 둔다. 따라서 [intros]나 [introv]을 사용해 새 변수와 가정에 직접 이름을 붙일 수 있다.
--
-- Theorem ceval_deterministic': forall c st st1 st2,
--   st =[ c ]=> st1  ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   introv E1 E2. generalize dependent st2.
--   induction E1; intros st2 E2;
--     inverts E2 as.
--   - (* E_Skip *) reflexivity.
--   - (* E_Asgn *)
--     (* Observe that the variable [n] is not automatically
--        substituted because, contrary to [inversion E2; subst],
--        the tactic [inverts E2] does not substitute the equalities
--        that exist before running the inversion. *)
-- 변수 [n]이 자동으로 치환되지 않는 점에 주목하자. [inverts E2]는 [inversion E2; subst]과 달리
-- 역전 전에 이미 있던 등식으로는 치환하지 않기 때문이다.
--     (* new: *) subst n.
-- 새로운 형태
--     reflexivity.
--   - (* E_Seq *)
--     (* Here, the newly created variables can be introduced
--        using intros, so they can be assigned meaningful names,
--        for example [st3] instead of [st'0]. *)
-- 여기서는 intros로 새 변수를 도입할 수 있으므로 [st'0] 대신 [st3]처럼 의미 있는 이름을 붙일 수
-- 있다.
--     (* new: *) intros st3 Red1 Red2.
-- 새로운 형태
--     assert (st' = st3) as EQ1.
--     { (* Proof of assertion *) apply IHE1_1; assumption. }
-- 중간 명제의 증명
--     subst st3.
--     apply IHE1_2. assumption.
--   (* E_IfTrue *)
--   - (* b1 reduces to true *)
-- b1이 true로 평가된다.
--     (* In an easy case like this one, there is no need to
--        provide meaningful names, so we can just use [intros] *)
-- 이렇게 간단한 경우에는 이름을 정성껏 지을 필요 없이 [intros]을 써도 된다.
--     (* new: *) intros.
-- 새로운 형태
--     apply IHE1. assumption.
--   - (* b1 reduces to false (contradiction) *)
-- b1이 false로 평가되어 모순이다.
--     (* new: *) intros.
-- 새로운 형태
--     rewrite H in H5. inversion H5.
--   (* The other cases are similiar *)
-- 다른 경우도 비슷하다.
-- Abort.

theorem InvertsExamples.ceval_deterministic' {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := _root_.ceval_deterministic h k

--
-- (** In the particular case where a call to [inversion] produces
--     a single subgoal, one can use the syntax [inverts H as H1 H2 H3]
--     for calling [inverts] and naming the new hypotheses [H1], [H2]
--     and [H3]. In other words, the tactic [inverts H as H1 H2 H3] is
--     equivalent to [inverts H as; introv H1 H2 H3]. An example follows. *)
-- [inversion] 호출로 생기는 하위 목표가 하나뿐이면 [inverts H as H1 H2 H3] 형식으로 [inverts]를
-- 실행하면서 새 가정들에 [H1], [H2], [H3]라는 이름을 붙일 수 있다. 다시 말해
-- [inverts H as H1 H2 H3]은 [inverts H as; introv H1 H2 H3]과 같다. 예를 보자.
--
-- Theorem skip_left': forall c,
--   cequiv <{ skip ; c}> c.
-- Proof.
--   introv. split; intros H.
--   inverts H as U V. (* new hypotheses are named [U] and [V] *)
-- 새 가정에 [U]과 [V]이라는 이름을 붙인다.
--   inverts U. assumption.
-- Abort.

theorem InvertsExamples.skip_left' (c : Com) : Equiv.equiv (.seq .skip c) c := Com.skip_left

--
-- End InvertsExamples.
--
-- (** A more involved example appears next. In particular, this example
--     shows that the name of the hypothesis being inverted can be reused. *)
-- 아래의 조금 더 복잡한 예제에서는 역전할 가정의 이름을 새 가정에 다시 쓸 수 있다는 점도 확인할 수
-- 있다.
--
-- Module InvertsExamples1.
-- Import Types.
-- Import Stlc.
-- Import STLC.
-- Import Maps.
--
-- Example typing_nonexample_1 :
--   ~ exists T,
--      <{ empty |--
--         \x:Bool,
--             \y:Bool,
--                (x y) \in
--         T }>.
-- Proof.
--   dup 3.
--
--   (* The old proof: *)
-- 기존 증명
--   -  intros Hc. destruct Hc as [T Hc].
--   inversion Hc; subst; clear Hc.
--   inversion H4; subst; clear H4.
--   inversion H5; subst; clear H5 H4.
--   inversion H2; subst; clear H2.
--   discriminate H1.
--
--   (* The new proof: *)
-- 새 증명
--   - intros C. destruct C.
--   inverts H as H1.
--   inverts H1 as H2.
--   inverts H2 as H3 H4.
--   inverts H3 as H5.
--   inverts H5.
--
--   (* The new proof, alternative: *)
-- 새 증명을 쓰는 또 다른 방법
--   - intros C. destruct C.
--   inverts H as H.
--   inverts H as H.
--   inverts H as H1 H2.
--   inverts H1 as H1.
--   inverts H1.
-- Qed.
--
theorem InvertsExamples1.typing_nonexample_1 :
    ¬ ∃ τ, Stlc.HasType ∅ (.abs "X" .bool (.abs "Y" .bool (.app (.var "X") (.var "Y")))) τ := by
  intro ⟨τ, hc⟩
  inversion hc with
  | abs h₁ =>
    inversion h₁ with
    | abs h₂ =>
      inversion h₂ with
      | app _ hf =>
        inversion hf with
        | var hx => injections

-- End InvertsExamples1.
--
-- (** Note: in the rare cases where one needs to perform an inversion
--     on an hypothesis [H] without clearing [H] from the context,
--     one can use the tactic [inverts keep H], where the keyword [keep]
--     indicates that the hypothesis should be kept in the context. *)
-- 가정 [H]을 역전한 뒤에도 [H]을 문맥에 남겨야 하는 드문 경우에는 [inverts keep H]를 사용할 수
-- 있다. 키워드 [keep]은 가정을 문맥에 유지하라는 뜻이다.
--
-- (* ################################################################# *)
-- (** * Tactics for N-ary Connectives *)
-- * 여러 항의 논리 연결사를 다루는 전술
--
-- (** Because Rocq encodes conjunctions and disjunctions using binary
--     constructors [/\] and [\/], working with a conjunction or a
--     disjunction of [N] facts can sometimes be quite cumbursome.
--     For this reason, "LibTactics" provides tactics offering direct
--     support for n-ary conjunctions and disjunctions. It also provides
--     direct support for n-ary existententials. *)
-- Rocq는 이항 생성자 [/\]과 [\/]로 논리곱과 논리합을 표현하므로 [N]개의 사실을 묶은 논리곱이나
-- 논리합을 다루기가 번거로울 수 있다. LibTactics는 이런 n항 논리곱과 논리합을 직접 처리하는 전술을
-- 제공하며 여러 변수가 묶인 존재 명제도 지원한다.
--
-- (** This section presents the following tactics:
-- 이 절에서 다룰 전술은 다음과 같다.
--     - [splits] for decomposing n-ary conjunctions,
-- - [splits]은 n항 논리곱을 분해한다.
--     - [branch] for decomposing n-ary disjunctions *)
-- - [branch]은 n항 논리합을 분해한다.
--
-- Module NaryExamples.
--   Import References.
--   Import Smallstep.
--   Import STLCRef.
--
-- (* ================================================================= *)
-- (** ** The Tactic [splits] *)
-- ** [splits] 전술
--
-- (** The tactic [splits] applies to a goal made of a conjunction
--     of [n] propositions and it produces [n] subgoals. For example,
--     it decomposes the goal [G1 /\ G2 /\ G3] into the three subgoals
--     [G1], [G2] and [G3]. *)
-- [splits]은 [n]개 명제의 논리곱인 목표에 적용해 [n]개의 하위 목표를 만든다. 예를 들어
-- [G1 /\ G2 /\ G3]을 [G1], [G2], [G3] 세 하위 목표로 나눈다.
--
-- Lemma demo_splits : forall n m,
--   n > 0 /\ n < m /\ m < n+10 /\ m <> 3.
-- Proof.
--   intros. splits.
-- Abort.
--
-- 네 조건을 각각 가정으로 두면 `refine`이 만든 네 목표를 차례로 확인할 수 있다.
theorem NaryExamples.demo_splits (n m : Nat)
    (hn : 0 < n) (hnm : n < m) (hm : m < n + 10) (hne : m ≠ 3) :
    0 < n ∧ n < m ∧ m < n + 10 ∧ m ≠ 3 := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact hn
  · exact hnm
  · exact hm
  · exact hne

-- (** Note that [splits] is less agressive than [repeat split],
--     which might unfold predicates unexpectedly. *)
-- [splits]은 술어의 정의까지 뜻밖에 펼칠 수 있는 [repeat split]보다 적용 범위를 좁게 잡는다.
--
-- (* ================================================================= *)
-- (** ** The Tactic [branch] *)
-- ** [branch] 전술
--
-- (** The tactic [branch k] can be used to prove a n-ary disjunction.
--     For example, if the goal takes the form [G1 \/ G2 \/ G3],
--     the tactic [branch 2] leaves only [G2] as subgoal. The following
--     example illustrates the behavior of the [branch] tactic. *)
-- [branch k]으로 n항 논리합을 증명할 수 있다. 목표가 [G1 \/ G2 \/ G3] 꼴이면 [branch 2] 실행 후
-- 하위 목표로 [G2]만 남는다. 아래에서 [branch]의 동작을 확인하자.
--
-- Lemma demo_branch : forall n m,
--   n < m \/ n = m \/ m < n.
-- Proof.
--   intros.
--   destruct (lt_eq_lt_dec n m) as [ [H1|H2]|H3].
--   - branch 1. apply H1.
--   - branch 2. apply H2.
--   - branch 3. apply H3.
-- Qed.

theorem demo_branch (n m : Nat) : n < m ∨ n = m ∨ m < n := by
  by_cases hlt : n < m
  · exact Or.inl hlt
  · by_cases heq : n = m
    · exact Or.inr (Or.inl heq)
    · exact Or.inr (Or.inr (by omega))

--
-- End NaryExamples.
--
-- (* ################################################################# *)
-- (** * Tactics for Working with Equality *)
-- * 등식을 다루는 전술
--
-- (** One of the major weaknesses of Rocq compared with other interactive
--     proof assistants is its relatively poor support for reasoning
--     with equalities. The tactics described next aims at simplifying
--     pieces of proof scripts manipulating equalities. *)
-- 다른 대화형 증명 보조기에 비해 Rocq가 상대적으로 약한 부분 중 하나가 등식 추론이다. 다음
-- 전술들은 등식을 다루는 증명 스크립트를 간결하게 만드는 데 쓰인다.
--
-- (** This section presents the following tactics:
-- 이 절에서 다룰 전술은 다음과 같다.
--     - [asserts_rewrite] for introducing an equality to rewrite with,
-- - [asserts_rewrite]은 다시 쓰기에 이용할 등식을 도입한다.
--     - [fequals] for improving the [f_equal] tactic,
-- - [fequals]은 [f_equal]을 개선한다.
--     - [applys_eq] for proving [P x y] using an hypothesis [P x z],
--       automatically producing an equality [y = z] as subgoal. *)
-- - [applys_eq]은 가정 [P x z]로 [P x y]을 증명하면서 등식 [y = z]을 하위 목표로 자동 생성한다.
--
-- Module EqualityExamples.
--
-- (* ================================================================= *)
-- (** ** The Tactic [asserts_rewrite] *)
-- ** [asserts_rewrite] 전술
--
-- (** The tactic [asserts_rewrite] is an enhanced version of [replace].
--     A call to [asserts_rewrite (E1 = E2)] first produces the
--     goal [E1 = E2], then replaces [E1] with [E2] in the goal. *)
-- [asserts_rewrite]은 [replace]을 확장한 전술이다. [asserts_rewrite (E1 = E2)]를 호출하면 먼저
-- 목표 [E1 = E2]을 만들고 원래 목표 속 [E1]를 [E2]로 바꾼다.
--
-- Theorem mult_0_plus : forall n m : nat,
--   (0 + n) * m = n * m.
-- Proof.
--   dup.
--   (* The old proof: *)
-- 기존 증명
--   intros n m.
--   assert (H: 0 + n = n). reflexivity. rewrite -> H.
--   reflexivity.
--
--   (* The new proof: *)
-- 새 증명
--   intros n m.
--   asserts_rewrite (0 + n = n).
--     reflexivity. (* subgoal [0+n = n] *)
-- 하위 목표 [0+n = n]
--     reflexivity. (* subgoal [n*m = n*m] *)
-- 하위 목표 [n*m = n*m]
-- Qed.

theorem mult_0_plus (n m : Nat) : (0 + n) * m = n * m := by simp

--
-- (** Unlike [replace], the tactic [asserts_rewrite] can be provided
--     a lemma statement as argument. For example, one can write
--     [asserts_rewrite (forall a b, a*(S b) = a*b+a)].
--     This formulation is useful when [a] and [b] are big terms,
--     since there is no need to repeat their statements. *)
-- [asserts_rewrite]은 [replace]과 달리 보조정리의 명제를 인자로 받을 수 있다. 예를 들어
-- [asserts_rewrite (forall a b, a*(S b) = a*b+a)]로 쓸 수 있다. [a]과 [b]가 큰 항이면 내용을
-- 반복해서 적지 않아도 되므로 유용하다.
--
-- Theorem mult_0_plus'' : forall u v w x y z: nat,
--   (u + v) * (S (w * x + y)) = z.
-- Proof.
--   intros. asserts_rewrite (forall a b, a*(S b) = a*b+a).
--     (* first subgoal:  [forall a b, a*(S b) = a*b+a] *)
-- 첫 번째 하위 목표: [forall a b, a*(S b) = a*b+a]
--     (* second subgoal: [(u + v) * (w * x + y) + (u + v) = z] *)
-- 두 번째 하위 목표: [(u + v) * (w * x + y) + (u + v) = z]
-- Abort.
--
-- 원문에서 남은 두 번째 목표를 `residual`로 받아 치환 전후의 목표를 비교한다.
theorem EqualityExamples.mult_0_plus'' (u v w x y z : Nat)
    (residual : (u + v) * (w * x + y) + (u + v) = z) :
    (u + v) * (w * x + y).succ = z := by
  have expand (a b : Nat) : a * b.succ = a * b + a := Nat.mul_succ a b
  rw [expand]
  exact residual

-- (** The syntax [asserts_rewrite (E1 = E2) in H] allows rewriting in an
--     hypothesis [H] rather than in the goal. The tactic [cuts_rewrite]
--     is similar to [asserts_write] except that it the two subgoals
--     produced are swapped. *)
-- [asserts_rewrite (E1 = E2) in H] 형식으로 목표 대신 가정 [H] 안에서 다시 쓸 수 있다.
-- [cuts_rewrite]는 [asserts_write]과 비슷하되 생성되는 두 하위 목표의 순서가 반대다.
--
-- (* ================================================================= *)
-- (** ** The Tactic [fequals] *)
-- ** [fequals] 전술
--
-- (** The tactic [fequals] is similar to [f_equal] except that it
--     directly discharges all the trivial subgoals produced. Moreover,
--     the tactic [fequals] features an enhanced treatment of equalities
--     between tuples. *)
-- [fequals]은 [f_equal]과 비슷하지만 생성된 자명한 하위 목표를 바로 해결한다. 또 [fequals]에는
-- 튜플 사이의 등식을 더 잘 처리하는 기능이 있다.
--
-- Lemma demo_fequals : forall (a b c d e : nat) (f : nat->nat->nat->nat->nat),
--   a = 1 ->
--   b = e ->
--   e = 2 ->
--   f a b c d = f 1 2 c 4.
-- Proof.
--   intros. fequals.
--   (* subgoals [a = 1], [b = 2] and [c = c] are proved, [d = 4] remains *)
-- 하위 목표 [a = 1], [b = 2], [c = c]는 증명되고 [d = 4]이 남는다.
-- Abort.
--
-- (* ================================================================= *)
-- 처음 세 인수를 맞춰도 마지막 인수 사이의 등식은 따로 주어져야 한다.
theorem EqualityExamples.demo_fequals (a b c d e : Nat)
    (f : Nat → Nat → Nat → Nat → Nat) (ha : a = 1) (hb : b = e)
    (he : e = 2) (hd : d = 4) : f a b c d = f 1 2 c 4 := by
  rw [ha, hb, he]
  exact congrArg (f 1 2 c) hd

-- (** ** The Tactic [applys_eq] *)
-- ** [applys_eq] 전술
--
-- (** The tactic [applys_eq] is a variant of [eapply] that introduces
--     equalities for subterms that do not unify. For example, assume
--     the goal is the proposition [P x y] and assume we have the
--     assumption [H] asserting that [P x z] holds. We know that we can
--     prove [y] to be equal to [z]. So, we could call the tactic
--     [assert_rewrite (y = z)] and change the goal to [P x z], but
--     this would require copy-pasting the values of [y] and [z].
--     With the tactic [applys_eq], we can call [applys_eq H], which
--     proves the goal and leaves only the subgoal [y = z]. *)
-- [applys_eq]은 단일화되지 않는 부분항 사이의 등식을 도입하는 [eapply]의 변형이다. 가령 목표가
-- 명제 [P x y]이고 가정 [H]은 [P x z]가 성립한다고 하자. [y]와 [z]이 같음을 증명할 수 있다면
-- [assert_rewrite (y = z)]을 호출해 목표를 [P x z]로 바꿔도 되지만 [y]와 [z]을 다시 적어야 한다.
-- 대신 [applys_eq]을 이용해 [applys_eq H]를 실행하면 원래 목표는 증명되고 하위 목표 [y = z]만
-- 남는다.
--
-- Axiom big_expression_using : nat->nat. (* Used in the example *)
-- 예제에서 사용한다.
--
-- Lemma demo_applys_eq_1 : forall (P:nat->nat->Prop) x y z,
--   P x (big_expression_using z) ->
--   P x (big_expression_using y).
-- Proof.
--   introv H. dup.
--
--   (* The old proof: *)
-- 기존 증명
--   assert (Eq: big_expression_using y = big_expression_using z).
--     admit. (* Assume we can prove this equality somehow. *)
-- 이 등식을 어떤 방법으로든 증명할 수 있다고 가정하자.
--   rewrite Eq. apply H.
--
--   (* The new proof: *)
-- 새 증명
--   applys_eq H.
--     admit. (* Assume we can prove this equality somehow. *)
-- 이 등식을 어떤 방법으로든 증명할 수 있다고 가정하자.
-- Abort.
--
-- 증명하지 않은 등식은 매개변수로 받아야 `rw`로 가설을 적용할 수 있다.
theorem EqualityExamples.demo_applys_eq_1 (f : Nat → Nat) (P : Nat → Nat → Prop)
    (x y z : Nat) (hz : P x (f z)) (hyz : f y = f z) : P x (f y) := by
  rw [hyz]
  exact hz

-- (** When we have a mismatch on two arguments, the tactic [applys_eq]
--     produces two equalities. Consider the following example. *)
-- 인자 두 곳이 일치하지 않으면 [applys_eq]이 두 등식을 생성한다. 다음 예를 보자.
--
-- Lemma demo_applys_eq_2 : forall (P:nat->nat->Prop) x1 x2 y1 y2,
--   P (big_expression_using x2) (big_expression_using y2) ->
--   P (big_expression_using x1) (big_expression_using y1).
-- Proof.
--   introv H. applys_eq H.
--   (* produces two subgoals:
--      [big_expression_using x1 = big_expression_using x2]
--      [big_expression_using y1 = big_expression_using y2] *)
-- 하위 목표 두 개가 생긴다. [big_expression_using x1 = big_expression_using x2],
-- [big_expression_using y1 = big_expression_using y2]
-- Abort.
--
theorem EqualityExamples.demo_applys_eq_2 (f : Nat → Nat) (P : Nat → Nat → Prop)
    (x₁ x₂ y₁ y₂ : Nat) (h : P (f x₂) (f y₂))
    (hx : f x₁ = f x₂) (hy : f y₁ = f y₂) : P (f x₁) (f y₁) := by
  rw [hx, hy]
  exact h

-- End EqualityExamples.
--
-- (* ################################################################# *)
-- (** * Some Convenient Shorthands *)
-- * 자주 쓰는 축약 표기
--
-- (** This section of the tutorial introduces a few tactics
--     that help make proof scripts shorter and more readable:
-- 이 절에서는 증명 스크립트를 짧고 읽기 쉽게 만드는 전술을 몇 가지 소개한다.
--     - [unfolds] (without argument) for unfolding the head definition,
-- - 인자 없는 [unfolds]은 머리 정의를 펼친다.
--     - [false] for replacing the goal with [False],
-- - [false]은 목표를 [False]로 바꾼다.
--     - [gen] as a shorthand for [generalize dependent],
-- - [gen]은 [generalize dependent]의 약자다.
--     - [admits] for naming an admitted fact,
-- - [admits]은 증명 없이 인정한 사실에 이름을 붙인다.
--     - [admit_rewrite] for rewriting using an admitted equality,
-- - [admit_rewrite]은 증명 없이 인정한 등식으로 다시 쓴다.
--     - [admit_goal] to set up a proof by induction by skipping the
--       justification that some order decreases,
-- - [admit_goal]은 순서가 감소한다는 정당화를 건너뛰고 귀납 증명의 구조부터 잡게 해 준다.
--     - [sort] for re-ordering the proof context by moving all
--       propositions at the bottom. *)
-- - [sort]은 모든 명제를 아래쪽으로 모아 증명 문맥을 정리한다.
--
-- (* ================================================================= *)
-- (** ** The Tactic [unfolds] *)
-- ** [unfolds] 전술
--
-- Module UnfoldsExample.
--   Import Hoare.
--
-- (** The tactic [unfolds] (without any argument) unfolds the
--     head constant of the goal. This tactic saves the need to
--     name the constant explicitly. *)
-- 인자 없는 [unfolds]은 목표의 머리 상수를 펼친다. 상수 이름을 직접 지정할 필요가 없다.
--
-- Lemma bexp_eval_true : forall b st,
--   beval st b = true ->
--   (bassertion b) st.
-- Proof.
--   intros b st Hbe. dup.
--
--   (* The old proof: *)
-- 기존 증명
--   unfold bassertion. assumption.
--
--   (* The new proof: *)
-- 새 증명
--   unfolds. assumption.
-- Qed.

def bassertion (b : Bexp) (st : State) : Prop := b.eval st = true

theorem bexp_eval_true (b : Bexp) (st : State) (h : b.eval st = true) : bassertion b st := by
  unfold bassertion
  assumption

--
-- (** Remark: contrary to the tactic [hnf], which may unfold several
--     constants, [unfolds] performs only a single step of unfolding. *)
-- 여러 상수를 펼칠 수 있는 [hnf]과 달리 [unfolds]은 한 단계만 펼친다.
--
-- (** Remark: the tactic [unfolds in H] can be used to unfold the
--     head definition of the hypothesis [H]. *)
-- 가정 [H]의 머리 정의를 펼치려면 [unfolds in H]을 쓸 수 있다.
--
-- End UnfoldsExample.
--
-- (* ================================================================= *)
-- (** ** The Tactics [false] and [tryfalse] *)
-- ** [false]과 [tryfalse] 전술
--
-- (** The tactic [false] can be used to replace any goal with [False].
--     In short, it is a shorthand for [exfalso].
--     Moreover, [false] proves the goal if it contains an absurd
--     assumption, such as [False] or [0 = S n], or if it contains
--     contradictory assumptions, such as [x = true] and [x = false]. *)
-- [false]은 임의의 목표를 [False]로 바꿀 때 쓴다. 간단히 말하면 [exfalso]의 약자다. 게다가 [false]은
-- [False]나 [0 = S n]처럼 불가능한 가정이 있거나 [x = true]과 [x = false]처럼 서로 모순되는 가정이
-- 있으면 목표를 증명한다.
--
-- Lemma demo_false : forall n,
--   S n = 1 ->
--   n = 0.
-- Proof.
--   intros. destruct n. reflexivity. false.
-- Qed.

theorem demo_false (n : Nat) (h : n.succ = 1) : n = 0 := Nat.succ.inj h

--
-- (** The tactic [false] can be given an argument: [false H] replace
--     the goals with [False] and then applies [H]. *)
-- [false]에는 인자를 줄 수 있다. [false H]은 목표를 [False]로 바꾼 뒤 [H]을 적용한다.
--
-- Lemma demo_false_arg :
--   (forall n, n < 0 -> False) ->
--   3 < 0 ->
--   4 < 0.
-- Proof.
--   intros H L. false H. apply L.
-- Qed.

theorem demo_false_arg (h : ∀ n : Nat, n < 0 → False) (hn : 3 < (0 : Nat)) :
    4 < (0 : Nat) := (h 3 hn).elim

--
-- (** The tactic [tryfalse] is a shorthand for [try solve [false]]:
--     it tries to find a contradiction in the goal. The tactic
--     [tryfalse] is generally called after a case analysis. *)
-- [tryfalse]은 [try solve [false]]의 약자로, 모순을 찾아 목표를 해결하려고 시도한다. [tryfalse]는
-- 대개 경우 분석 후에 호출한다.
--
-- Lemma demo_tryfalse : forall n,
--   S n = 1 ->
--   n = 0.
-- Proof.
--   intros. destruct n; tryfalse. reflexivity.
-- Qed.

theorem demo_tryfalse (n : Nat) (h : n.succ = 1) : n = 0 := by omega

--
-- (* ================================================================= *)
-- (** ** The Tactic [gen] *)
-- ** [gen] 전술
--
-- (** The tactic [gen] is a shortand for [generalize dependent]
--     that accepts several arguments at once. An invocation of
--     this tactic takes the form [gen x y z]. *)
-- [gen]은 [generalize dependent]의 축약 표기로 여러 인자를 한꺼번에 받는다. 호출 형식은
-- [gen x y z]다.
--
-- Module GenExample.
--   Import Stlc.
--   Import STLC.
--   Import Maps.
--
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--   <{ x |-> U ; Gamma |-- t \in T }> ->
--   <{ empty |-- v \in U }>  ->
--   <{ Gamma |-- [x:=v]t \in T }>.
-- Proof.
--   dup.
--
--   (* The old proof: *)
-- 기존 증명
--   - intros Gamma x U t v T Ht Hv.
--   generalize dependent Gamma. generalize dependent T.
--   induction t; intros T Gamma H;
--     inversion H; clear H; subst; simpl; eauto.
--   admit. admit.
--
--   (* The new proof: *)
-- 새 증명
--   - introv Ht Hv. gen Gamma T.
--   induction t; intros S Gamma H;
--     inversion H; clear H; subst; simpl; eauto.
--   admit. admit.
-- Abort.

theorem GenExample.substitution_preserves_typing (Γ : Stlc.Context) (x : String)
    (σ : Stlc.Ty) (t v : Stlc.Tm) (τ : Stlc.Ty)
    (ht : Stlc.HasType (PartialMap.update Γ x σ) t τ) (hv : Stlc.HasType ∅ v σ) :
    Stlc.HasType Γ (Stlc.subst x v t) τ := Stlc.substitution_preserves_typing Γ x σ t v τ ht hv

--
-- End GenExample.
--
-- (* ================================================================= *)
-- (** ** The Tactics [admits], [admit_rewrite] and [admit_goal] *)
-- ** [admits], [admit_rewrite], [admit_goal] 전술
--
-- (** Temporarily admitting a given subgoal is very useful when
--     constructing proofs. Several tactics are provided as
--     useful wrappers around the builtin [admit] tactic. *)
-- 증명을 구성할 때 특정 하위 목표를 잠시 증명 없이 인정해 두면 유용하다. 내장 전술 [admit]을 감싼
-- 전술 몇 가지가 이 일을 돕는다.
--
-- Module SkipExample.
--
-- (** The tactic [admits H: P] adds the hypothesis [H: P] to the context,
--     without checking whether the proposition [P] is true.
--     It is useful for exploiting a fact and postponing its proof.
--     Note: [admits H: P] is simply a shorthand for [assert (H:P). admit.] *)
-- [admits H: P]은 명제 [P]의 참 여부를 검사하지 않고 가정 [H: P]을 문맥에 추가한다. 어떤 사실을
-- 먼저 활용하고 그 증명은 미루고 싶을 때 쓴다. [admits H: P]은 [assert (H:P). admit.]의 약자다.
--
-- Theorem demo_admits : True.
-- Proof.
--   admits H: (forall n m : nat, (0 + n) * m = n * m).
-- Abort.

theorem SkipExample.demo_admits : True := trivial

--
-- (** The tactic [admit_rewrite (E1 = E2)] replaces [E1] with [E2] in
--     the goal, without checking that [E1] is actually equal to [E2]. *)
-- [admit_rewrite (E1 = E2)]은 [E1]과 [E2]가 실제로 같은지 검사하지 않고 목표에서 [E1]을 [E2]로
-- 바꾼다.
--
-- Theorem mult_plus_0 : forall n m : nat,
--   (n + 0) * m = n * m.
-- Proof.
--   dup 3.
--
--   (* The old proof: *)
-- 기존 증명
--   intros n m.
--   assert (H: n + 0 = n). admit. rewrite -> H. clear H.
--   reflexivity.
--
--   (* The new proof: *)
-- 새 증명
--   intros n m.
--   admit_rewrite (n + 0 = n).
--   reflexivity.
--
--   (* Remark: [admit_rewrite] can be given a lemma statement as argument,
--    like [asserts_rewrite]. For example: *)
-- [admit_rewrite]에는 [asserts_rewrite]처럼 보조정리의 명제를 인자로 줄 수 있다. 예를 들어 보자.
--   intros n m.
--   admit_rewrite (forall a, a + 0 = a).
--   reflexivity.
-- Admitted.

theorem mult_plus_0 (n m : Nat) : (n + 0) * m = n * m := by simp

--
-- (** The tactic [admit_goal] adds the current goal as hypothesis.
--     This cheat is useful to set up the structure of a proof by
--     induction without having to worry about the induction hypothesis
--     being applied only to smaller arguments. Using [skip_goal], one
--     can construct a proof in two steps: first, check that the main
--     arguments go through without waisting time on fixing the details
--     of the induction hypotheses; then, focus on fixing the invokations
--     of the induction hypothesis. *)
-- [admit_goal]은 현재 목표를 가정으로 추가한다. 이 임시 편법을 쓰면 귀납 가정을 더 작은 인자에만
-- 적용하는 조건을 잠시 미루고 귀납 증명의 구조부터 세울 수 있다. [skip_goal]로 증명을 두 단계에
-- 나눠 보자. 먼저 귀납 가정의 세부 사항을 고치느라 시간을 쓰지 않고 핵심 논거가 통하는지 확인한
-- 다음, 귀납 가정을 호출하는 부분을 바르게 고친다.
--
-- Import Imp.
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   (* The tactic [admit_goal] creates an hypothesis called [IH]
--      asserting that the statment of [ceval_deterministic] is true. *)
-- [admit_goal]은 [ceval_deterministic]의 명제가 참이라는 가정을 만들고 이름을 [IH]로 붙인다.
--   admit_goal.
--   (* Of course, if we call [assumption] here, then the goal is solved
--      right away, but the point is to do the proof and use [IH]
--      only at the places where we need an induction hypothesis. *)
-- 물론 여기서 [assumption]을 호출하면 목표는 즉시 닫힌다. 하지만 목적은 증명을 실제로 진행하면서
-- 귀납 가정이 필요한 곳에서만 [IH]을 쓰는 것이다.
--   introv E1 E2. gen st2.
--   induction E1; introv E2; inverts E2 as.
--   - (* E_Skip *) reflexivity.
--   - (* E_Asgn *)
--     subst n.
--     reflexivity.
--   - (* E_Seq *)
--     intros st3 Red1 Red2.
--     assert (st' = st3) as EQ1.
--     { (* Proof of assertion *)
-- 중간 명제의 증명
--       (* was: [apply IHE1_1; assumption.] *)
-- 기존: [apply IHE1_1; assumption.]
--       (* new: *) eapply IH. eapply E1_1. eapply Red1. }
-- 새로운 형태
--     subst st3.
--     (* was: [apply IHE1_2. assumption.] *)
-- 기존: [apply IHE1_2. assumption.]
--     (* new: *) eapply IH. eapply E1_2. eapply Red2.
-- 새로운 형태
--   (* The other cases are similiar. *)
-- 나머지 경우도 비슷하다.
-- Abort.

theorem SkipExample.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := _root_.ceval_deterministic h k

--
-- End SkipExample.
--
-- (* ================================================================= *)
-- (** ** The Tactic [sort] *)
-- ** [sort] 전술
--
-- Module SortExamples.
--   Import Imp.
-- (** The tactic [sort] reorganizes the proof context by placing
--     all the variables at the top and all the hypotheses at the
--     bottom, thereby making the proof context more readable. *)
-- [sort] 전술은 변수를 위쪽에, 가정을 아래쪽에 모아 증명 문맥을 읽기 좋게 정리한다.
--
-- Theorem ceval_deterministic: forall c st st1 st2,
--   st =[ c ]=> st1 ->
--   st =[ c ]=> st2 ->
--   st1 = st2.
-- Proof.
--   intros c st st1 st2 E1 E2.
--   generalize dependent st2.
--   induction E1; intros st2 E2; inverts E2.
--   admit. admit. (* Skipping some trivial cases *)
-- 자명한 몇 가지 경우는 건너뛴다.
--   sort. (* Observe how the context is reorganized *)
-- 문맥의 순서가 어떻게 바뀌는지 살펴보자.
-- Abort.

theorem SortExamples.ceval_deterministic {c : Com} {s t u : State}
    (h : Com.EvalR c s t) (k : Com.EvalR c s u) : t = u := _root_.ceval_deterministic h k

--
-- End SortExamples.
--
-- (* ################################################################# *)
-- (** * Tactics for Advanced Lemma Instantiation *)
-- * 보조정리의 인자를 구체화하는 심화 전술
--
-- (** This last section describes a mechanism for instantiating a lemma
--     by providing some of its arguments and leaving others implicit.
--     Variables whose instantiation is not provided are turned into
--     existentential variables, and facts whose instantiation is not
--     provided are turned into subgoals.
-- 마지막으로 일부 인자만 넘기고 나머지는 암묵적으로 남겨 보조정리를 구체화하는 방법을 알아본다.
-- 값을 주지 않은 변수는 존재변수로 바꾸고 증명을 주지 않은 사실은 하위 목표로 만든다.
--
--     Remark: this instantion mechanism goes far beyond the abilities of
--     the "Implicit Arguments" mechanism. The point of the instantiation
--     mechanism described in this section is that you will no longer need
--     to spend time figuring out how many underscore symbols you need to
--     write. *)
-- 이 방식은 "Implicit Arguments" 기능이 제공하는 것보다 훨씬 많은 일을 한다. 여기서 다룰 방법을
-- 쓰면 밑줄 기호를 몇 개 적어야 할지 세는 일을 피할 수 있다.
--
-- (** In this section, we'll use a useful feature of Rocq for decomposing
--     conjunctions and existentials. In short, a tactic like [intros] or
--     [destruct] can be provided with a pattern [(H1 & H2 & H3 & H4 & H5)],
--     which is a shorthand for [ [H1 [H2 [H3 [H4 H5] ] ] ] ]. For example,
--     [destruct (H _ _ _ Htypt) as [T [Hctx Hsub]].] can be rewritten in
--     the form [destruct (H _ _ _ Htypt) as (T & Hctx & Hsub).] *)
-- 이 절에서는 논리곱과 존재 명제를 분해하는 Rocq의 기능도 사용한다. [intros]이나 [destruct] 같은
-- 전술에 패턴 [(H1 & H2 & H3 & H4 & H5)]를 줄 수 있는데, 이는 [ [H1 [H2 [H3 [H4 H5] ] ] ] ]의
-- 약자다. 예를 들어 [destruct (H _ _ _ Htypt) as [T [Hctx Hsub]].]를
-- [destruct (H _ _ _ Htypt) as (T & Hctx & Hsub).]로 쓸 수 있다.
--
-- (* ================================================================= *)
-- (** ** Working of [lets] *)
-- ** [lets]의 동작 원리
--
-- (** When we have a lemma (or an assumption) that we want to exploit,
--     we often need to explicitly provide arguments to this lemma,
--     writing something like:
--     [destruct (typing_inversion_var _ _ _ Htypt) as (T & Hctx & Hsub).]
--     The need to write several times the "underscore" symbol is tedious.
--     Not only we need to figure out how many of them to write down, but
--     it also makes the proof scripts look prettly ugly. With the tactic
--     [lets], one can simply write:
--     [lets (T & Hctx & Hsub): typing_inversion_var Htypt.]
-- 보조정리 또는 가정을 쓸 때 [destruct (typing_inversion_var _ _ _ Htypt) as (T & Hctx & Hsub).]처럼
-- 인자를 명시적으로 넘기는 일이 흔하다. 밑줄을 여러 번 적는 일은 번거롭다. 몇 개를 써야 할지
-- 알아내야 하고 스크립트도 읽기 어려워진다. [lets] 전술을 쓰면
-- [lets (T & Hctx & Hsub): typing_inversion_var Htypt.]만 적으면 된다.
--
--     In short, this tactic [lets] allows to specialize a lemma on a bunch
--     of variables and hypotheses. The syntax is [lets I: E0 E1 .. EN],
--     for building an hypothesis named [I] by applying the fact [E0] to the
--     arguments [E1] to [EN]. Not all the arguments need to be provided,
--     however the arguments that are provided need to be provided in the
--     correct order. The tactic relies on a first-match algorithm based on
--     types in order to figure out how the to instantiate the lemma with
--     the arguments provided. *)
-- [lets]은 보조정리에 여러 변수와 가정을 넘겨 구체화한다. 문법 [lets I: E0 E1 .. EN]은 사실 [E0]에
-- [E1]부터 [EN]까지의 인자를 적용하고 결과 가정의 이름을 [I]로 짓는다는 뜻이다. 모든 인자를 줄
-- 필요는 없지만 주는 인자는 원래 순서를 따라야 한다. 전술은 타입이 맞는 첫 자리를 찾는 방식으로
-- 인자를 어디에 대입할지 결정한다.
--
-- Module ExamplesLets.
--
-- (* To illustrate the working of [lets], assume that we want to
--    exploit the following lemma. *)
-- [lets]의 동작을 보기 위해 다음 보조정리를 사용하려 한다고 하자.
--
-- Import Maps.
-- Import Sub.STLCSub.
-- Import String.
--
-- Axiom typing_inversion_var : forall Gamma (x:string) T,
--   <{ Gamma |-- x \in T }> ->
--   exists S,
--     Gamma x = Some S /\ S <: T.
--
-- (** First, assume we have an assumption [H] with the type of the form
--     [has_type G (var x) T]. We can obtain the conclusion of the
--     lemma [typing_inversion_var] by invoking the tactics
--     [lets K: typing_inversion_var H], as shown next. *)
-- 먼저 [has_type G (var x) T] 꼴의 타입인 가정 [H]이 있다고 하자. 아래처럼
-- [lets K: typing_inversion_var H]을 호출하면 보조정리 [typing_inversion_var]의 결론을 얻을 수
-- 있다.
--
-- Lemma demo_lets_1 : forall (G:context) (x:string) (T:ty),
--   <{ G |-- x \in T }> ->
--   True.
-- Proof.
--   intros G x T H. dup.
--
--   (* step-by-step: *)
-- 단계별로 실행
--   lets K: typing_inversion_var H.
--   destruct K as (S & Eq & Sub).
--   admit.
--
--   (* all-at-once: *)
-- 한 번에 실행
--   lets (S & Eq & Sub): typing_inversion_var H.
--   admit.
-- Abort.

theorem ExamplesLets.demo_lets_1 (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty)
    (h : StlcSub.HasType Γ (.var x) τ) : True := by
  obtain ⟨σ, binding, subtype⟩ := StlcSub.typing_inversion_var h
  trivial

--
-- (** Assume now that we know the values of [G], [x] and [T] and we
--     want to obtain [S], and have [has_type G (var x) T] be produced
--     as a subgoal. To indicate that we want all the remaining arguments
--     of [typing_inversion_var] to be produced as subgoals, we use a
--     triple-underscore symbol [___]. (We'll later introduce a shorthand
--     tactic called [forwards] to avoid writing triple underscores.) *)
-- 이제 [G], [x], [T]의 값을 알고 있어 [S]을 얻되 [has_type G (var x) T]는 하위 목표로 남기고
-- 싶다고 하자. [typing_inversion_var]에 남은 인자를 모두 하위 목표로 만들 때는 밑줄 세 개 [___]을
-- 쓴다. 뒤에서 이 밑줄들을 생략하게 해 주는 축약 전술 [forwards]도 소개한다.
--
-- Lemma demo_lets_2 : forall (G:context) (x:string) (T:ty), True.
-- Proof.
--   intros G x T.
--   lets (S & Eq & Sub): typing_inversion_var G x T ___.
-- Abort.

theorem ExamplesLets.demo_lets_2 (Γ : StlcSub.Context) (x : String) (τ : StlcSub.Ty) : True := by
  have inversion := @StlcSub.typing_inversion_var Γ x τ
  trivial

--
-- (** Usually, there is only one context [G] and one type [T] that are
--     going to be suitable for proving [has_type G (tm_var x) T], so
--     we don't really need to bother giving [G] and [T] explicitly.
--     It suffices to call [lets (S & Eq & Sub): typing_inversion_var x].
--     The variables [G] and [T] are then instantiated using existential
--     variables. *)
-- 대개 [has_type G (tm_var x) T]를 증명하는 데 알맞은 문맥 [G]과 타입 [T]은 각각 하나뿐이다.
-- 그래서 [G]과 [T]를 직접 줄 필요 없이 [lets (S & Eq & Sub): typing_inversion_var x]만 호출하면
-- 된다. 이때 변수 [G]과 [T]에는 존재변수가 대입된다.
--
-- Lemma demo_lets_3 : forall (x:string), True.
-- Proof.
--   intros x.
--   lets (S & Eq & Sub): typing_inversion_var x ___.
-- Abort.

theorem ExamplesLets.demo_lets_3 (x : String) : True := by
  have inversion := fun (Γ : StlcSub.Context) (τ : StlcSub.Ty) => @StlcSub.typing_inversion_var Γ x τ
  trivial

--
-- (** We may go even further by not giving any argument to instantiate
--     [typing_inversion_var]. In this case, three unification variables
--     are introduced. *)
-- 한 걸음 더 나아가 [typing_inversion_var]을 구체화할 인자를 하나도 주지 않을 수 있다. 이 경우
-- 단일화 변수 세 개가 생긴다.
--
-- Lemma demo_lets_4 : True.
-- Proof.
--   lets (S & Eq & Sub): typing_inversion_var ___.
-- Abort.

theorem ExamplesLets.demo_lets_4 : True := by have inversion := @StlcSub.typing_inversion_var; trivial

--
-- (** Note: if we provide [lets] with only the name of the lemma as
--     argument, it simply adds this lemma in the proof context, without
--     trying to instantiate any of its arguments. *)
-- [lets]에 보조정리 이름만 인자로 주면 그 보조정리를 문맥에 추가할 뿐 인자를 구체화하려고 하지는
-- 않는다.
--
-- Lemma demo_lets_5 : True.
-- Proof.
--   lets H: typing_inversion_var.
-- Abort.

theorem ExamplesLets.demo_lets_5 : True := by have h := @StlcSub.typing_inversion_var; trivial

--
-- (** A last useful feature of [lets] is the double-underscore symbol,
--     which allows skipping an argument when several arguments have
--     the same type. In the following example, our assumption quantifies
--     over two variables [n] and [m], both of type [nat]. We would like
--     [m] to be instantiated as the value [3], but without specifying a
--     value for [n]. This can be achieved by writting [lets K: H __ 3]. *)
-- [lets]에는 같은 타입의 인자가 여러 개일 때 하나를 건너뛸 수 있는 밑줄 두 개 표기도 있다. 다음
-- 가정은 타입이 모두 [nat]인 변수 [n]과 [m]에 대해 전칭 양화되어 있다. [n]의 값은 지정하지 않고
-- [m]만 [3]로 구체화하려면 [lets K: H __ 3]로 쓰면 된다.
--
-- Lemma demo_lets_underscore :
--   (forall n m, n <= m -> n < m+1) ->
--   True.
-- Proof.
--   intros H.
--
--   (* If we do not use a double underscore, the first argument,
--      which is [n], gets instantiated as 3. *)
-- 밑줄 두 개를 쓰지 않으면 첫 번째 인자 [n]이 3으로 구체화된다.
--   lets K: H 3. (* gives [K] of type [forall m, 3 <= m -> 3 < m+1] *)
-- 타입이 [forall m, 3 <= m -> 3 < m+1]인 [K]을 얻는다.
--     clear K.
--
--   (* The double underscore preceeding [3] indicates that we want
--      to skip a value that has the type [nat] (because [3] has
--      the type [nat]). So, the variable [m] gets instiated as [3]. *)
-- [3] 앞의 밑줄 두 개는 [nat] 타입 값 하나를 건너뛰라는 뜻이다. [3]의 타입이 [nat]이기 때문이다.
-- 따라서 변수 [m]가 [3]로 구체화된다.
--   lets K: H __ 3. (* gives [K] of type [?X <= 3 -> ?X < 3+1] *)
-- 타입이 [?X <= 3 -> ?X < 3+1]인 [K]을 얻는다.
--     clear K.
-- Abort.

theorem ExamplesLets.demo_lets_underscore (h : ∀ n m : Nat, n ≤ m → n < m + 1) : True := by
  have firstFixed : ∀ m : Nat, 3 ≤ m → 3 < m + 1 := h 3
  have secondFixed : ∀ n : Nat, n ≤ 3 → n < 3 + 1 := fun n => h n 3
  trivial

--
-- (** Note: one can write [lets: E0 E1 E2] in place of [lets H: E0 E1 E2].
--     In this case, the name [H] is chosen arbitrarily.
-- [lets H: E0 E1 E2] 대신 [lets: E0 E1 E2]으로 쓸 수도 있다. 그러면 이름 [H]는 임의로 정해진다.
--
--     Note: the tactics [lets] accepts up to five arguments. Another
--     syntax is available for providing more than five arguments.
--     It consists in using a list introduced with the special symbol [>>],
--     for example [lets H: (>> E0 E1 E2 E3 E4 E5 E6 E7 E8 E9 10)]. *)
-- [lets]은 인자를 다섯 개까지 받는다. 그보다 많으면 [>>] 기호로 시작하는 목록을 쓰는 별도의 문법이
-- 있다. 예를 들어 [lets H: (>> E0 E1 E2 E3 E4 E5 E6 E7 E8 E9 10)]와 같이 쓴다.
--
-- End ExamplesLets.
--
-- (* ================================================================= *)
-- (** ** Working of [applys], [forwards] and [specializes] *)
-- ** [applys], [forwards], [specializes]의 동작 원리
--
-- (** The tactics [applys], [forwards] and [specializes] are
--     shorthand that may be used in place of [lets] to perform
--     specific tasks.
-- [applys], [forwards], [specializes]는 특정 작업에서 [lets]을 대신해 쓸 수 있는 축약 전술이다.
--
--     - [forwards] is a shorthand for instantiating all the arguments
--     of a lemma. More precisely, [forwards H: E0 E1 E2 E3] is the
--     same as [lets H: E0 E1 E2 E3 ___], where the triple-underscore
--     has the same meaning as explained earlier on.
-- - [forwards]은 보조정리의 인자를 전부 구체화하는 축약 전술이다. 구체적으로
-- [forwards H: E0 E1 E2 E3]은 [lets H: E0 E1 E2 E3 ___]와 같으며 밑줄 세 개의 의미는 앞에서 설명한
-- 대로다.
--
--     - [applys] allows building a lemma using the advanced instantion
--     mode of [lets], and then apply that lemma right away. So,
--     [applys E0 E1 E2 E3] is the same as [lets H: E0 E1 E2 E3]
--     followed with [eapply H] and then [clear H].
-- - [applys]은 [lets]의 구체화 방식으로 보조정리를 구성해 곧바로 적용한다. [applys E0 E1 E2 E3]는
-- [lets H: E0 E1 E2 E3], [eapply H], [clear H]를 차례로 수행하는 것과 같다.
--
--     - [specializes] is a shorthand for instantiating in-place
--     an assumption from the context with particular arguments.
--     More precisely, [specializes H E0 E1] is the same as
--     [lets H': H E0 E1] followed with [clear H] and [rename H' into H].
-- - [specializes]은 문맥에 있는 가정에 특정 인자를 대입해 그 자리에서 갱신하는 축약 전술이다.
-- [specializes H E0 E1]은 [lets H': H E0 E1], [clear H], [rename H' into H]를 순서대로 실행하는
-- 것과 같다.
--
--     Examples of use of [applys] appear further on. Several examples of
--     use of [forwards] can be found in the tutorial chapter [UseAuto]. *)
-- [applys]을 쓰는 예는 뒤에서 살펴본다. [forwards]의 활용 예제는 입문 장 [UseAuto]에도 여러 개
-- 있다.
-- (* ################################################################# *)
-- `have`로 가설을 순방향으로 적용하고, `apply`로 결론에서 필요한 전제를 찾는다.
example (P Q R : Nat → Prop) (pq : ∀ n, P n → Q n) (qr : ∀ n, Q n → R n)
    (hp : P 3) : R 3 := by
  have hq := pq 3 hp
  apply qr 3
  exact hq

-- `specialize`는 문맥의 가설을 선택한 인수에 대한 결론으로 바꾼다.
example (P : Nat → Prop) (h : ∀ n, P n) : P 3 := by
  specialize h 3
  exact h

-- (** * Summary *)
-- * 요약
--
-- (** In this chapter we have presented a number of tactics that help make
--     proof script more concise and more robust on change.
-- 이 장에서는 증명 스크립트를 짧게 만들고 변경에도 잘 견디게 하는 전술들을 살펴보았다.
--
--     - [introv] and [inverts] improve naming and inversions.
-- - [introv]과 [inverts]은 이름 붙이기와 역전을 개선한다.
--
--     - [false] and [tryfalse] help discarding absurd goals.
-- - [false]과 [tryfalse]은 모순이 있는 하위 목표를 닫는 데 유용하다.
--
--     - [unfolds] automatically calls [unfold] on the head definition.
-- - [unfolds]은 머리 정의에 [unfold]을 자동으로 호출한다.
--
--     - [gen] helps setting up goals for induction.
-- - [gen]은 귀납 증명의 목표를 구성하는 데 유용하다.
--
--     - [splits] and [branch], to deal with n-ary constructs.
-- - [splits]과 [branch]은 여러 항을 묶은 논리식을 다룬다.
--
--     - [asserts_rewrite], [cuts_rewrite], and [fequals] help working
--       with equalities.
-- - [asserts_rewrite], [cuts_rewrite], [fequals]는 등식 추론에 쓰인다.
--
--     - [lets], [forwards], [specializes] and [applys] provide means
--       of very conveniently instantiating lemmas.
-- - [lets], [forwards], [specializes], [applys]을 쓰면 보조정리의 인자를 편리하게 구체화할 수
-- 있다.
--
--     - [applys_eq] can save the need to perform manual rewriting steps
--       before being able to apply a lemma.
-- - [applys_eq]은 보조정리를 적용하기 전에 일일이 식을 다시 쓰는 일을 줄인다.
--
--     - [admits], [admit_rewrite] and [admit_goal] give the flexibility to
--       choose which subgoals to try and discharge first.
-- - [admits], [admit_rewrite], [admit_goal]를 사용하면 어떤 하위 목표를 먼저 해결할지 선택할 수
-- 있다.
--
--     Making use of these tactics can boost one's productivity in Rocq proofs.
-- 이 전술들을 활용하면 Rocq 증명 작성의 생산성을 높일 수 있다.
--
--     If you are interested in using [LibTactics.v] in your own developments,
--     make sure you get the lastest version from:
-- 직접 진행하는 형식화에 [LibTactics.v]을 쓰고 싶다면 다음 위치에서 최신 버전을 받자.
--     {https://www.chargueraud.org/softs/tlc/}.
--
-- *)
--
-- (* 2026-08-24 09:57 *)

end PLF.UseTactics
