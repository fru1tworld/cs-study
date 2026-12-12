import Std

namespace LF.Rel

-- (** * Rel: Properties of Relations *)
-- * Rel: 관계의 성질
--
-- (** This short (and optional) chapter develops some basic definitions
--     and a few theorems about binary relations in Rocq.  The key
--     definitions are repeated where they are actually used (in the
--     [Smallstep] chapter of _Programming Language Foundations_),
--     so readers who are already comfortable with these ideas can safely
--     skim or skip this chapter.  However, relations are also a good
--     source of exercises for developing facility with Rocq's basic
--     reasoning facilities, so it may be useful to look at this material
--     just after the [IndProp] chapter. *)
-- 이 짧은 선택 장에서는 Rocq로 이항 관계의 기본 개념을 정의하고 몇 가지 정리를 증명한다. 핵심
-- 정의는 실제로 사용하는 _Programming Language Foundations_의 [Smallstep] 장에서도 다시 소개하므로
-- 이미 익숙한 독자는 훑어보거나 건너뛰어도 좋다. 한편 관계는 Rocq의 기본적인 추론 기법을
-- 익히기에도 좋은 연습 소재다. 연습을 원한다면 [IndProp] 직후에 이 장을 읽어 보자.
--
-- Set Warnings "-notation-overridden".
-- From LF Require Export IndProp.
--
-- (* ################################################################# *)
-- (** * Relations *)
-- * 관계
--
-- (** A binary _relation_ on a set [X] is a family of propositions
--     parameterized by two elements of [X] -- i.e., a proposition about
--     pairs of elements of [X].  *)
-- 집합 [X] 위의 이항 _관계_는 [X]의 원소 두 개를 매개변수로 받는 명제족이다. 다시 말해 [X]의 원소
-- 쌍에 대한 명제다.
--

abbrev Rel (α : Type u) := α → α → Prop

-- Definition relation (X: Type) := X -> X -> Prop.
--
-- (** Somewhat confusingly, the Rocq standard library hijacks the generic
--     term "relation" for this specific instance of the idea. To
--     maintain consistency with the library, we will do the same.  So,
--     henceforth, the Rocq identifier [relation] will always refer to a
--     binary relation _on_ some set (between the set and itself),
--     whereas in ordinary mathematical English the word "relation" can
--     refer either to this specific concept or the more general concept
--     of a relation between any number of possibly different sets.  The
--     context of the discussion should always make clear which is
--     meant. *)
-- 조금 헷갈릴 수 있지만 Rocq 표준 라이브러리는 더 넓은 뜻을 지닌 ‘relation’이라는 이름을 바로 이
-- 특수한 경우에 쓴다. 여기서도 표준 라이브러리의 용법을 따른다. 앞으로 Rocq 식별자 [relation]은
-- 항상 한 집합 _위의_ 이항 관계, 곧 그 집합과 자기 자신 사이의 관계를 뜻한다. 반면 보통의 수학
-- 용어에서 ‘관계’는 이 특수한 개념을 가리킬 때도 있고, 서로 다를 수도 있는 임의 개수의 집합 사이의
-- 관계를 가리킬 때도 있다. 어느 뜻인지는 문맥으로 구분할 수 있다.
--
-- (** An example relation on [nat] is [le], the less-than-or-equal-to
--     relation, which we usually write [n1 <= n2]. *)
-- [nat] 위의 관계로 ‘작거나 같다’를 뜻하는 [le]가 있다. 보통 [n1 <= n2]라고 쓴다.
--
#print Nat.le

-- Print le.
-- (* ====> Inductive le (n : nat) : nat -> Prop :=
--              le_n : n <= n
--            | le_S : forall m : nat, n <= m -> n <= S m *)
#check (Nat.le : Nat → Nat → Prop)

-- Check le : nat -> nat -> Prop.
#check (Nat.le : Rel Nat)

-- Check le : relation nat.
-- (** (Why did we write it this way instead of starting with [Inductive
--     le : relation nat...]?  Because we wanted to put the first [nat]
--     to the left of the [:], which makes Rocq generate a somewhat nicer
--     induction principle for reasoning about [<=].) *)
-- 왜 [Inductive le : relation nat...]로 시작하지 않고 이렇게 썼을까? 첫 번째 [nat]을 [:] 왼쪽에
-- 놓으면 Rocq가 [<=]에 관한 증명에 더 편리한 귀납 원리를 생성하기 때문이다.
--
-- (* ################################################################# *)
-- (** * Basic Properties *)
-- * 기본 성질
--
-- (** As anyone knows who has taken an undergraduate discrete math
--     course, there is a lot to be said about relations in general,
--     including ways of classifying relations (as reflexive, transitive,
--     etc.), theorems that can be proved generically about certain sorts
--     of relations, constructions that build one relation from another,
--     etc.  For example... *)
-- 학부 이산수학에서 배우듯 관계에는 살펴볼 내용이 많다. 반사성이나 추이성 같은 성질로 관계를
-- 분류할 수 있고, 특정 부류의 관계 전체에 대해 정리를 증명할 수 있으며, 한 관계에서 다른 관계를
-- 만들 수도 있다. 몇 가지 예를 보자.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Partial Functions *)
-- *** 부분 함수

/-! `PartialFunction r`은 입력 하나에 연결된 두 결과가 반드시 같다는 성질이다. 모든 입력이 결과를 가진다는 가정은 별도로 필요하다. -/

--
-- (** A relation [R] on a set [X] is a _partial function_ if, for every
--     [x], there is at most one [y] such that [R x y] -- i.e., [R x y1]
--     and [R x y2] together imply [y1 = y2]. *)
-- 집합 [X] 위의 관계 [R]에서 각 [x]에 대해 [R x y]를 만족하는 [y]가 많아야 하나라면 [R]을 _부분
-- 함수_라고 한다. 즉 [R x y1]과 [R x y2]가 모두 성립하면 [y1 = y2]이다.
--

def PartialFunction (r : Rel α) := ∀ {x y z}, r x y → r x z → y = z

-- Definition partial_function {X: Type} (R: relation X) :=
--   forall x y1 y2 : X, R x y1 -> R x y2 -> y1 = y2.
--
-- (** For example, the [next_nat] relation is a partial function. *)
-- 예를 들어 [next_nat] 관계는 부분 함수다.

inductive NextNat : Rel Nat where
  | nn (n : Nat) : NextNat n (n+1)

-- Inductive next_nat : nat -> nat -> Prop :=
--   | nn n : next_nat n (S n).
--
#check (NextNat : Rel Nat)

-- Check next_nat : relation nat.
--

theorem next_nat_partial_function : PartialFunction NextNat := by
  intro x y z h k
  cases h
  cases k
  rfl

-- Theorem next_nat_partial_function :
--   partial_function next_nat.
-- Proof.
--   unfold partial_function.
--   intros x y1 y2 H1 H2.
--   inversion H1. inversion H2.
--   reflexivity.  Qed.
--
-- (** However, the [<=] relation on numbers is not a partial
--     function.  (Assume, for a contradiction, that [<=] is a partial
--     function.  But then, since [0 <= 0] and [0 <= 1], it follows that
--     [0 = 1].  This is nonsense, so our assumption was
--     contradictory.) *)
-- 반면 자연수의 [<=] 관계는 부분 함수가 아니다. 귀류법으로 [<=]가 부분 함수라고 가정해 보자.
-- [0 <= 0]과 [0 <= 1]이 모두 성립하므로 [0 = 1]이어야 한다. 모순이므로 가정이 틀렸다.
--

theorem le_not_a_partial_function : ¬ PartialFunction (fun a b : Nat => a ≤ b) := by
  intro h
  have he : 0 = 1 := h (Nat.le_refl 0) (Nat.zero_le 1)
  contradiction

-- Theorem le_not_a_partial_function :
--   ~ (partial_function le).
-- Proof.
--   unfold not. unfold partial_function. intros Hc.
--   assert (0 = 1) as Nonsense. {
--     apply Hc with (x := 0).
--     - apply le_n.
--     - apply le_S. apply le_n. }
--   discriminate Nonsense.   Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (total_relation_not_partial_function)
-- **** 연습문제: 별 2개, 표준, 선택 (total_relation_not_partial_function)
--
--     Show that the [total_relation] defined in (an exercise in)
--     [IndProp] is not a partial function. *)
-- [IndProp]의 연습문제에서 정의한 [total_relation]이 부분 함수가 아님을 보여라.
--
-- (** Copy the definition of [total_relation] from your [IndProp]
--     here so that this file can be graded on its own.  *)
-- 이 파일만 따로 채점할 수 있도록 [IndProp]에서 작성한 [total_relation] 정의를 여기에 복사하라.

def TotalRelation : Rel Nat := by sorry

-- Inductive total_relation : nat -> nat -> Prop :=
--   (* FILL IN HERE *)
-- .
--

theorem total_relation_not_partial_function : ¬ PartialFunction TotalRelation := by sorry

-- Theorem total_relation_not_partial_function :
--   ~ (partial_function total_relation).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (empty_relation_partial_function)
-- **** 연습문제: 별 2개, 표준, 선택 (empty_relation_partial_function)
--
--     Show that the [empty_relation] defined in (an exercise in)
--     [IndProp] is a partial function. *)
-- [IndProp]의 연습문제에서 정의한 [empty_relation]이 부분 함수임을 보여라.
--
-- (** Copy the definition of [empty_relation] from your [IndProp]
--     here so that this file can be graded on its own.  *)
-- 이 파일만 따로 채점할 수 있도록 [IndProp]에서 작성한 [empty_relation] 정의를 여기에 복사하라.

def EmptyRelation : Rel Nat := by sorry

-- Inductive empty_relation : nat -> nat -> Prop :=
--   (* FILL IN HERE *)
-- .
--

theorem empty_relation_partial_function : PartialFunction EmptyRelation := by sorry

-- Theorem empty_relation_partial_function :
--   partial_function empty_relation.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Reflexive Relations *)
-- *** 반사 관계
--
-- (** A _reflexive_ relation on a set [X] is one for which every element
--     of [X] is related to itself. *)
-- 집합 [X]의 모든 원소가 자기 자신과 관계를 맺으면 그 관계를 _반사적_이라고 한다.
--

def Reflexive (r : Rel α) := ∀ x, r x x

-- Definition reflexive {X: Type} (R: relation X) :=
--   forall a : X, R a a.
--

theorem le_reflexive : Reflexive (fun a b : Nat => a ≤ b) := Nat.le_refl

-- Theorem le_reflexive :
--   reflexive le.
-- Proof.
--   unfold reflexive. intros n. apply le_n.  Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Transitive Relations *)
-- *** 추이 관계
--
-- (** A relation [R] is _transitive_ if [R a c] holds whenever [R a b]
--     and [R b c] do. *)
-- [R a b]와 [R b c]가 성립할 때마다 [R a c]도 성립하면 관계 [R]을 _추이적_이라고 한다.
--

def Transitive (r : Rel α) := ∀ {x y z}, r x y → r y z → r x z

-- Definition transitive {X: Type} (R: relation X) :=
--   forall a b c : X, (R a b) -> (R b c) -> (R a c).
--

theorem le_trans : Transitive (fun a b : Nat => a ≤ b) := Nat.le_trans

-- Theorem le_trans :
--   transitive le.
-- Proof.
--   intros n m o Hnm Hmo.
--   induction Hmo.
--   - (* le_n *) apply Hnm.
--   - (* le_S *) apply le_S. apply IHHmo.  Qed.
--

theorem lt_trans : Transitive (fun a b : Nat => a < b) := Nat.lt_trans

-- Theorem lt_trans:
--   transitive lt.
-- Proof.
--   unfold lt. unfold transitive.
--   intros n m o Hnm Hmo.
--   apply le_S in Hnm.
--   apply le_trans with (a := (S n)) (b := (S m)) (c := o).
--   apply Hnm.
--   apply Hmo. Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (le_trans_hard_way)
-- **** 연습문제: 별 2개, 표준, 선택 (le_trans_hard_way)
--
--     We can also prove [lt_trans] more laboriously by induction,
--     without using [le_trans].  Do this. *)
-- [le_trans]를 사용하지 않고도 귀납법으로 [lt_trans]를 증명할 수 있다. 과정이 조금 길지만 직접 해
-- 보라.
--

theorem lt_trans' : Transitive (fun a b : Nat => a < b) := by
  intro x y z hxy hyz
  omega

-- Theorem lt_trans' :
--   transitive lt.
-- Proof.
--   (* Prove this by induction on evidence that [m] is less than [o]. *)
-- [m]이 [o]보다 작다는 증거에 대한 귀납법으로 증명하라.
--   unfold lt. unfold transitive.
--   intros n m o Hnm Hmo.
--   induction Hmo as [| m' Hm'o].
--     (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (lt_trans'')
-- **** 연습문제: 별 2개, 표준, 선택 (lt_trans'')
--
--     Prove the same thing again by induction on [o]. *)
-- 이번에는 [o]에 대한 귀납법으로 같은 내용을 다시 증명하라.
--

theorem lt_trans'' : Transitive (fun a b : Nat => a < b) := Nat.lt_trans

-- Theorem lt_trans'' :
--   transitive lt.
-- Proof.
--   unfold lt. unfold transitive.
--   intros n m o Hnm Hmo.
--   induction o as [| o'].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The transitivity of [le], in turn, can be used to prove some facts
--     that will be useful later (e.g., for the proof of antisymmetry
--     below)... *)
-- [le]의 추이성을 사용하면 뒤에서 필요한 몇 가지 사실을 증명할 수 있다. 아래의 반대칭성 증명에도
-- 이 사실들을 쓴다.
--

theorem le_Sn_le (n m : Nat) (h : n+1 ≤ m) : n ≤ m := Nat.le_trans (Nat.le_succ n) h

-- Theorem le_Sn_le : forall n m, S n <= m -> n <= m.
-- Proof.
--   intros n m H. apply le_trans with (S n).
--   - apply le_S. apply le_n.
--   - apply H.
-- Qed.
--
-- (** **** Exercise: 1 star, standard, optional (le_S_n) *)
-- **** 연습문제: 별 1개, 표준, 선택 (le_S_n)

theorem le_S_n (n m : Nat) : n+1 ≤ m+1 → n ≤ m := by sorry

-- Theorem le_S_n : forall n m,
--   (S n <= S m) -> (n <= m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (le_Sn_n_inf)
-- **** 연습문제: 별 2개, 표준, 선택 (le_Sn_n_inf)
--
--     Provide an informal proof of the following theorem:
-- 다음 정리를 비형식적으로 증명하라.
--
--     Theorem: For every [n], [~ (S n <= n)]
-- 정리: 모든 [n]에 대해 [~ (S n <= n)]이다.
--
--     A formal proof of this is an optional exercise below, but try
--     writing an informal proof without doing the formal proof first.
-- 아래 선택 연습문제에서 같은 내용을 형식적으로도 증명한다. 먼저 형식적 증명을 작성하지 않은
-- 상태에서 비형식적 증명을 써 보라.
--
--     Proof: *)
-- 증명.
--     (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 1 star, standard, optional (le_Sn_n) *)
-- **** 연습문제: 별 1개, 표준, 선택 (le_Sn_n)

theorem le_Sn_n (n : Nat) : ¬ n+1 ≤ n := by sorry

-- Theorem le_Sn_n : forall n,
--   ~ (S n <= n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Reflexivity and transitivity are the main concepts we'll need for
--     later chapters, but, for a bit of additional practice working with
--     relations in Rocq, let's look at a few other common ones... *)
-- 뒤의 장에 주로 필요한 개념은 반사성과 추이성이다. Rocq에서 관계를 다루는 연습을 조금 더 하기
-- 위해 자주 쓰는 다른 성질도 살펴보자.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Symmetric and Antisymmetric Relations *)
-- *** 대칭 관계와 반대칭 관계
--
-- (** A relation [R] is _symmetric_ if [R a b] implies [R b a]. *)
-- [R a b]가 성립하면 [R b a]도 성립할 때 관계 [R]을 _대칭적_이라고 한다.
--

def Symmetric (r : Rel α) := ∀ {x y}, r x y → r y x

-- Definition symmetric {X: Type} (R: relation X) :=
--   forall a b : X, (R a b) -> (R b a).
--
-- (** **** Exercise: 2 stars, standard, optional (le_not_symmetric) *)
-- **** 연습문제: 별 2개, 표준, 선택 (le_not_symmetric)

theorem le_not_symmetric : ¬ Symmetric (fun a b : Nat => a ≤ b) := by sorry

-- Theorem le_not_symmetric :
--   ~ (symmetric le).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** A relation [R] is _antisymmetric_ if [R a b] and [R b a] together
--     imply [a = b] -- that is, if the only "cycles" in [R] are trivial
--     ones. *)
-- [R a b]와 [R b a]가 모두 성립하면 [a = b]일 때 관계 [R]을 _반대칭적_이라고 한다. 즉 [R]을
-- 양방향으로 오갈 수 있는 경우는 두 원소가 같은 자명한 경우뿐이다.
--

def Antisymmetric (r : Rel α) := ∀ {x y}, r x y → r y x → x = y

-- Definition antisymmetric {X: Type} (R: relation X) :=
--   forall a b : X, (R a b) -> (R b a) -> a = b.
--
-- (** **** Exercise: 2 stars, standard, optional (le_antisymmetric) *)
-- **** 연습문제: 별 2개, 표준, 선택 (le_antisymmetric)

theorem le_antisymmetric : Antisymmetric (fun a b : Nat => a ≤ b) := by sorry

-- Theorem le_antisymmetric :
--   antisymmetric le.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (le_step) *)
-- **** 연습문제: 별 2개, 표준, 선택 (le_step)

theorem le_step (n m p : Nat) : n < m → m ≤ p+1 → n ≤ p := by omega

-- Theorem le_step : forall n m p,
--   n < m ->
--   m <= S p ->
--   n <= p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Equivalence Relations *)
-- *** 동치 관계
--
-- (** A relation is an _equivalence_ if it's reflexive, symmetric, and
--     transitive.  *)
-- 반사성, 대칭성, 추이성을 모두 갖춘 관계를 _동치 관계_라고 한다.
--

def Equivalence (r : Rel α) := Reflexive r ∧ Symmetric r ∧ Transitive r

-- Definition equivalence {X:Type} (R: relation X) :=
--   (reflexive R) /\ (symmetric R) /\ (transitive R).
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Partial Orders and Preorders *)
-- *** 부분 순서와 준순서
--
-- (** A relation is a _partial order_ when it's reflexive,
--     _anti_-symmetric, and transitive.  In the Rocq standard library
--     it's called just "order" for short. *)
-- 반사성, _반대칭성_, 추이성을 모두 갖춘 관계를 _부분 순서_라고 한다. Rocq 표준 라이브러리에서는
-- 간단히 “order”라고 부른다.
--

def Order (r : Rel α) := Reflexive r ∧ Antisymmetric r ∧ Transitive r

-- Definition order {X:Type} (R: relation X) :=
--   (reflexive R) /\ (antisymmetric R) /\ (transitive R).
--
-- (** A preorder is almost like a partial order, but doesn't have to be
--     antisymmetric. *)
-- 준순서(preorder)는 부분 순서와 비슷하지만 반대칭성을 요구하지 않는다.
--

def Preorder (r : Rel α) := Reflexive r ∧ Transitive r

-- Definition preorder {X:Type} (R: relation X) :=
--   (reflexive R) /\ (transitive R).
--

theorem le_order : Order (fun a b : Nat => a ≤ b) := ⟨le_reflexive, le_antisymmetric, le_trans⟩

-- Theorem le_order :
--   order le.
-- Proof.
--   unfold order. split.
--     - (* refl *) apply le_reflexive.
--     - split.
--       + (* antisym *) apply le_antisymmetric.
--       + (* transitive. *) apply le_trans.  Qed.
--
-- (* ################################################################# *)
-- (** * Reflexive, Transitive Closure *)
-- * 반사 추이 폐쇄

/-! `Closure`는 임의의 두 경로를 잇는 생성자를 갖는다. `Steps`는 첫 한 걸음과 나머지 경로만 이어 붙인다. 두 관계의 표현력은 같지만 `Steps`에 대한 귀납에서는 첫 간선이 바로 드러난다. -/

--
-- (** The _reflexive, transitive closure_ of a relation [R] is the
--     smallest relation that contains [R] and that is both reflexive and
--     transitive.  Formally, it is defined like this in the Relations
--     module of the Rocq standard library: *)
-- 관계 [R]의 _반사 추이 폐쇄_는 [R]을 포함하면서 반사성과 추이성을 모두 갖는 가장 작은 관계다.
-- Rocq 표준 라이브러리의 Relations 모듈에서는 다음과 같이 형식화한다.
--

inductive Closure (r : Rel α) : Rel α where
  | step : r x y → Closure r x y
  | refl (x : α) : Closure r x x
  | trans : Closure r x y → Closure r y z → Closure r x z

-- Inductive clos_refl_trans {A: Type} (R: relation A) : relation A :=
--   | rt_step x y (H : R x y) : clos_refl_trans R x y
--   | rt_refl x : clos_refl_trans R x x
--   | rt_trans x y z
--         (Hxy : clos_refl_trans R x y)
--         (Hyz : clos_refl_trans R y z) :
--         clos_refl_trans R x z.
--
-- (** For example, the reflexive and transitive closure of the
--     [next_nat] relation coincides with the [le] relation. *)
-- 예를 들어 [next_nat] 관계의 반사 추이 폐쇄는 [le] 관계와 일치한다.
--

theorem next_nat_closure_is_le (n m : Nat) : n ≤ m ↔ Closure NextNat n m := by
  constructor
  · intro h
    induction h with
    | refl => exact .refl _
    | step h ih => exact .trans ih (.step (.nn _))
  · intro h
    induction h with
    | step h => cases h; exact Nat.le_succ _
    | refl => exact Nat.le_refl _
    | trans _ _ ih₁ ih₂ => exact Nat.le_trans ih₁ ih₂

-- Theorem next_nat_closure_is_le : forall n m,
--   (n <= m) <-> ((clos_refl_trans next_nat) n m).
-- Proof.
--   intros n m. split.
--   - (* -> *)
--     intro H. induction H.
--     + (* le_n *) apply rt_refl.
--     + (* le_S *)
--       apply rt_trans with m. apply IHle. apply rt_step.
--       apply nn.
--   - (* <- *)
--     intro H. induction H.
--     + (* rt_step *) inversion H. apply le_S. apply le_n.
--     + (* rt_refl *) apply le_n.
--     + (* rt_trans *)
--       apply le_trans with y.
--       apply IHclos_refl_trans1.
--       apply IHclos_refl_trans2. Qed.
--
-- (** The above definition of reflexive, transitive closure is natural:
--     it says, explicitly, that the reflexive and transitive closure of
--     [R] is the least relation that includes [R] and that is closed
--     under rules of reflexivity and transitivity.  But it turns out
--     that this definition is not very convenient for doing proofs,
--     since the "nondeterminism" of the [rt_trans] rule can sometimes
--     lead to tricky inductions.  Here is a more useful definition: *)
-- 위 정의는 자연스럽다. [R]을 포함하며 반사성과 추이성 규칙에 대해 닫혀 있는 가장 작은 관계가 [R]의
-- 반사 추이 폐쇄임을 명시하기 때문이다. 그러나 증명에는 그리 편리하지 않다. [rt_trans] 규칙에서
-- 중간점을 선택하는 데 ‘비결정성’이 있어서 귀납 증명이 까다로워질 수 있다. 다음 정의가 증명할 때
-- 더 유용하다.
--

inductive Steps (r : Rel α) : Rel α where
  | refl (x : α) : Steps r x x
  | cons : r x y → Steps r y z → Steps r x z

-- Inductive clos_refl_trans_1n {A : Type}
--                              (R : relation A) (x : A)
--                              : A -> Prop :=
--   | rt1n_refl : clos_refl_trans_1n R x x
--   | rt1n_trans (y z : A)
--       (Hxy : R x y) (Hrest : clos_refl_trans_1n R y z) :
--       clos_refl_trans_1n R x z.
--
-- (** Our new definition of reflexive, transitive closure "bundles"
--     the [rt_step] and [rt_trans] rules into the single rule step.
--     The left-hand premise of this step is a single use of [R],
--     leading to a much simpler induction principle.
-- 새 정의에서는 [rt_step]과 [rt_trans] 규칙을 한 단계 규칙으로 묶었다. 이 규칙의 왼쪽 전제는 [R]을
-- 단 한 번 적용한 것이므로 훨씬 간단한 귀납 원리를 얻는다.
--
--     Before we go on, we should check that the two definitions do
--     indeed define the same relation...
-- 다음으로 넘어가기 전에 두 정의가 정말 같은 관계를 나타내는지 확인하자.
--
--     First, we prove two lemmas showing that [clos_refl_trans_1n] mimics
--     the behavior of the two "missing" [clos_refl_trans]
--     constructors.  *)
-- 먼저 [clos_refl_trans_1n]이 이전 [clos_refl_trans]의 두 ‘빠진’ 생성자처럼 동작한다는 보조정리 두
-- 개를 증명한다.
--

theorem rsc_R {r : Rel α} {x y} (h : r x y) : Steps r x y := .cons h (.refl _)

-- Lemma rsc_R : forall (X:Type) (R:relation X) (x y : X),
--   R x y -> clos_refl_trans_1n R x y.
-- Proof.
--   intros X R x y H.
--   apply rt1n_trans with y. apply H. apply rt1n_refl.   Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (rsc_trans) *)
-- **** 연습문제: 별 2개, 표준, 선택 (rsc_trans)

theorem rsc_trans {r : Rel α} {x y z} (h : Steps r x y) (k : Steps r y z) : Steps r x z := by
  induction h with
  | refl => exact k
  | cons h _ ih => exact .cons h (ih k)

-- Lemma rsc_trans :
--   forall (X:Type) (R: relation X) (x y z : X),
--       clos_refl_trans_1n R x y  ->
--       clos_refl_trans_1n R y z ->
--       clos_refl_trans_1n R x z.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Then we use these facts to prove that the two definitions of
--     reflexive, transitive closure do indeed define the same
--     relation. *)
-- 그런 다음 이 사실들로 두 반사 추이 폐쇄 정의가 실제로 같은 관계를 정의한다는 것을 증명한다.
--
-- (** **** Exercise: 3 stars, standard, optional (rtc_rsc_coincide) *)
-- **** 연습문제: 별 3개, 표준, 선택 (rtc_rsc_coincide)

theorem rtc_rsc_coincide {r : Rel α} {x y} : Closure r x y ↔ Steps r x y := by sorry

-- Theorem rtc_rsc_coincide :
--   forall (X:Type) (R: relation X) (x y : X),
--     clos_refl_trans R x y <-> clos_refl_trans_1n R x y.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* 2026-08-24 09:55 *)

end LF.Rel
