/-
# 05. Tactics: More Basic Tactics

# 05. Tactics: 기본 전술 더 살펴보기

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Tactics.html
Coq 전술과 Lean 전술의 대응:
`apply` → `apply`/`exact`, `injection` → `injection`/`Nat.succ.inj`,
`discriminate` → `contradiction`/`nomatch`/`cases h`, `destruct ... eqn:` → `cases h : e`,
`generalize dependent` → `revert`/`induction ... generalizing`, `unfold` → `unfold`/`simp only [f]`.
-/
import SoftwareFoundation.«01_LF».ch02_Induction
import SoftwareFoundation.«01_LF».ch04_Poly

namespace LF.Tactics



open LF.Basics (even odd eqb leb)
open LF.Poly (rev app map filter combine nthError length)

-- (** * Tactics: More Basic Tactics *)
-- * Tactics: 기본 전술 더 살펴보기
--
-- (** This chapter introduces several additional proof strategies
--     and tactics that allow us to begin proving more interesting
--     properties of functional programs.
-- 이 장에서는 함수형 프로그램의 성질을 더 폭넓게 증명할 수 있도록 몇 가지 증명 전략과 전술을
-- 익힌다.
--
--     We will see:
-- 다음 내용을 살펴본다.
--     - how to use auxiliary lemmas in both "forward-" and
--       "backward-style" proofs;
-- - 전방 추론과 후방 추론에서 보조 정리를 사용하는 방법
--     - how to reason about data constructors -- in particular, how to
--       use the fact that they are injective and disjoint;
-- - 데이터 생성자의 성질, 특히 각 생성자가 단사이고 서로 다른 생성자의 상이 겹치지 않는다는 사실을
-- 이용하는 방법
--     - how to strengthen an induction hypothesis, and when such
--       strengthening is required; and
-- - 귀납 가설을 강화하는 방법과 강화가 필요한 경우
--     - more details on how to reason by case analysis. *)
-- - 경우 분석을 이용한 추론을 더 자세히 다루는 방법
--
-- Set Warnings "-notation-overridden".
-- From LF Require Export Poly.
--
-- (* ################################################################# *)
-- (** * The [apply] Tactic *)
-- * [apply] 전술
--
-- (** We often encounter situations where the goal to be proved is
--     _exactly_ the same as some hypothesis in the context or some
--     previously proved lemma. *)
-- 증명 목표가 문맥에 있는 가설이나 앞서 증명한 보조 정리와 _정확히_ 일치할 때가 자주 있다.
--
theorem silly1 (n m : Nat) (h : n = m) : n = m := h

-- Theorem silly1 : forall (n m : nat),
--   n = m ->
--   n = m.
-- Proof.
--   intros n m eq.
--
-- (** Here, we could finish with "[rewrite -> eq.  reflexivity.]" as we
--     have done several times before.  Or we can finish in a single step
--     by using [apply]: *)
-- 앞에서 여러 번 했듯이 “[rewrite -> eq. reflexivity.]”로 마쳐도 된다. [apply]를 쓰면 한 단계로
-- 끝난다.
--
--   apply eq.  Qed.
--
-- (** The [apply] tactic also works with _conditional_ hypotheses
--     and lemmas: if the statement being applied is an implication, then
--     the premises of this implication will be added to the list of
--     subgoals needing to be proved.
-- [apply]는 _조건이 붙은_ 가설이나 보조 정리에도 쓸 수 있다. 적용할 명제가 함의라면 그 전제들이
-- 새로 증명할 하위 목표가 된다.
--
--     [apply] also works with _conditional_ hypotheses: *)
-- [apply]는 _조건이 붙은_ 가설에도 쓸 수 있다.
--
theorem silly2 (n m o p : Nat) (h : n = m) (f : n = m → [n, o] = [m, p]) :
    [n, o] = [m, p] := f h

-- Theorem silly2 : forall (n m o p : nat),
--   n = m ->
--   (n = m -> [n;o] = [m;p]) ->
--   [n;o] = [m;p].
-- Proof.
--   intros n m o p eq1 eq2.
--   apply eq2. apply eq1.  Qed.
--
-- (** Typically, when we use [apply H], the statement [H] will
--     begin with a [forall] that introduces some _universally quantified
--     variables_.
-- 보통 [apply H]에서 명제 [H]는 [forall]로 시작하며, 여기에 _전칭 한정된 변수_가 도입된다.
--
--     When Rocq matches the current goal against the conclusion of [H],
--     it will try to find appropriate values for these variables.  For
--     example, when we do [apply eq2] in the following proof, the
--     universal variable [q] in [eq2] gets instantiated with [n], and
--     [r] gets instantiated with [m]. *)
-- Rocq는 현재 목표를 [H]의 결론에 맞추면서 이 변수들에 알맞은 값을 찾는다. 다음 증명에서
-- [apply eq2]를 실행하면 [eq2]의 전칭 변수 [q]에는 [n]이, [r]에는 [m]이 들어간다.
--
theorem silly2a (n m : Nat) (h : (n, n) = (m, m))
    (f : ∀ q r : Nat, (q, q) = (r, r) → [q] = [r]) : [n] = [m] := f n m h

-- Theorem silly2a : forall (n m : nat),
--   (n,n) = (m,m)  ->
--   (forall (q r : nat), (q,q) = (r,r) -> [q] = [r]) ->
--   [n] = [m].
-- Proof.
--   intros n m eq1 eq2.
--   apply eq2. apply eq1.  Qed.
--
-- (** **** Exercise: 2 stars, standard, optional (silly_ex)
-- **** 연습문제: 별 2개, 표준, 선택 (silly_ex)
--
--     Complete the following proof using only [intros] and [apply]. *)
-- [intros]와 [apply]만 사용해 다음 증명을 완성하라.

/-! ## `apply` -/

/-! ### Exercise: 2 stars, standard, optional (silly_ex) -/
-- ### 연습문제: 별 2개, 표준, 선택 (silly_ex)

theorem silly_ex (p : Nat)
    (h1 : ∀ n, even n = true → even (n + 1) = false)
    (h2 : ∀ n, even n = false → odd n = true)
    (h3 : even p = true) : odd (p + 1) = true := by
  sorry

-- Theorem silly_ex : forall p,
--   (forall n, even n = true -> even (S n) = false) ->
--   (forall n, even n = false -> odd n = true) ->
--   even p = true ->
--   odd (S p) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** To use the [apply] tactic, the (conclusion of the) fact
--     being applied must match the goal exactly (perhaps after
--     simplification) -- for example, [apply] will not work if the left
--     and right sides of the equality are swapped. *)
-- [apply]를 쓰려면 적용할 명제의 결론이 목표와 정확히 일치해야 한다. 단순화한 뒤 일치해도 된다.
-- 예를 들어 등식의 좌변과 우변이 뒤바뀌어 있으면 [apply]가 실패한다.
--
theorem silly3 (n m : Nat) (h : n = m) : m = n := h.symm

-- Theorem silly3 : forall (n m : nat),
--   n = m ->
--   m = n.
-- Proof.
--   intros n m H.
--
--   (** Here we cannot use [apply] directly... *)
-- 여기서는 [apply]를 바로 쓸 수 없다.
--
--   Fail apply H.
--
--   (** ...but we can use the [symmetry] tactic, which switches the left
--       and right sides of an equality in the goal. *)
-- 먼저 [symmetry]로 목표에 있는 등식의 좌변과 우변을 맞바꾸면 된다.
--
--   symmetry. apply H.  Qed.
--
-- (** **** Exercise: 2 stars, standard (apply_exercise1)
-- **** 연습문제: 별 2개, 표준 (apply_exercise1)
--
--     You can use [apply] with previously defined theorems, not
--     just hypotheses in the context.  Use [Search] to find a
--     previously-defined theorem about [rev] from [Lists].  Use
--     that theorem as part of your (relatively short) solution to this
--     exercise. You do not need [induction]. *)
-- [apply]로 문맥의 가설뿐 아니라 앞서 정의한 정리도 적용할 수 있다. [Search]를 써서 [Lists]에서
-- 정의한 [rev]에 관한 정리를 찾아라. 그 정리를 활용하면 비교적 짧게 풀 수 있다. [induction]은
-- 필요하지 않다.
--

/-! ### Exercise: 2 stars, standard (apply_exercise1) -/
-- ### 연습문제: 별 2개, 표준 (apply_exercise1)

theorem rev_exercise1 (l l' : List Nat) (h : l = rev l') : l' = rev l := by
  sorry

/-! ### Exercise: 3 stars, standard, optional (trans_eq_exercise) -/
-- ### 연습문제: 별 3개, 표준, 선택 (trans_eq_exercise)

def minustwo (n : Nat) : Nat := n - 2

-- Theorem rev_exercise1 : forall (l l' : list nat),
--   l = rev l' ->
--   l' = rev l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
/- rw [h]는 목표에서 h의 왼쪽을 오른쪽으로 치환한다. apply f는 f의 결론을
목표와 맞춘 뒤 그 전제를 새 목표로 만든다. -/
example {α : Type} (x y : α) (h : x = y) (P : α → Prop) (hy : P y) : P x := by
  rw [h]
  exact hy

example (P Q : Prop) (f : P → Q) (hp : P) : Q := by
  apply f
  exact hp

-- (** **** Exercise: 1 star, standard, optional (apply_rewrite)
-- **** 연습문제: 별 1개, 표준, 선택 (apply_rewrite)
--
--     Briefly explain the difference between the tactics [apply] and
--     [rewrite].  What are the situations where both can usefully be
--     applied? *)
-- [apply]와 [rewrite]의 차이를 간략히 설명하라. 두 전술을 모두 유용하게 쓸 수 있는 상황은
-- 언제인가?
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ################################################################# *)
-- (** * The [apply with] Tactic *)
-- * [apply with] 전술
--
-- (** The following silly example uses two rewrites in a row to
--     get from [[a;b]] to [[e;f]]. *)
-- 다음 간단한 예에서는 두 번 연달아 다시 쓰기를 수행해 [[a;b]]에서 [[e;f]]로 간다.
--
theorem trans_eq_example (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := h.trans k

-- Example trans_eq_example : forall (a b c d e f : nat),
--      [a;b] = [c;d] ->
--      [c;d] = [e;f] ->
--      [a;b] = [e;f].
-- Proof.
--   intros a b c d e f eq1 eq2.
--   rewrite -> eq1. apply eq2. Qed.
--
-- (** Since this is a common pattern, we might like to pull it out as a
--     lemma that records, once and for all, the fact that equality is
--     transitive. *)
-- 자주 쓰는 패턴이므로 등식의 추이성을 보조 정리로 한 번 증명해 두면 편하다.
--
theorem trans_eq {α : Type} (x y z : α) (h : x = y) (k : y = z) : x = z := h.trans k

-- Theorem trans_eq : forall (X:Type) (x y z : X),
--   x = y -> y = z -> x = z.
-- Proof.
--   intros X x y z eq1 eq2. rewrite -> eq1. rewrite -> eq2.
--   reflexivity.  Qed.
--
-- (** Now, we should be able to use [trans_eq] to prove the above
--     example.  However, to do this we need a slight refinement of the
--     [apply] tactic. *)
-- 이제 [trans_eq]를 이용해 위 예를 증명할 수 있을 듯하다. 그러려면 [apply]를 조금 다르게 써야
-- 한다.
--
theorem trans_eq_example' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := h.trans k

-- Example trans_eq_example' : forall (a b c d e f : nat),
--      [a;b] = [c;d] ->
--      [c;d] = [e;f] ->
--      [a;b] = [e;f].
-- Proof.
--   intros a b c d e f eq1 eq2.
--
-- (** If we simply tell Rocq [apply trans_eq] at this point, it can
--     tell (by matching the goal against the conclusion of the lemma)
--     that it should instantiate [X] with [[nat]], [x] with [[a,b]], and
--     [z] with [[e,f]].  However, the matching process doesn't determine
--     an instantiation for [y]: we have to supply one explicitly by
--     adding "[with (y:=[c,d])]" to the invocation of [apply]. *)
-- 여기서 [apply trans_eq]만 실행하면 Rocq는 보조 정리의 결론과 목표를 맞추어 [X]에는 [[nat]], [x]에는
-- [[a,b]], [z]에는 [[e,f]]를 넣어야 한다는 것을 알아낸다. 그러나 [y]에 넣을 값은 결정되지 않는다.
-- [apply]를 호출할 때 “[with (y:=[c,d])]”를 덧붙여 직접 지정해야 한다.
--
--   apply trans_eq with (y:=[c;d]).
--   apply eq1. apply eq2.   Qed.
--
-- (** Actually, the name [y] in the [with] clause is not required,
--     since Rocq is often smart enough to figure out which variable we
--     are instantiating. We could instead simply write [apply trans_eq
--     with [c;d]]. *)
-- [with] 절의 이름 [y]는 생략해도 된다. Rocq는 값을 지정하는 대상 변수를 대개 알아낼 수 있어서
-- [apply trans_eq with [c;d]]라고만 써도 된다.
--
-- (** Rocq also has a built-in tactic [transitivity] that
--     accomplishes the same purpose as applying [trans_eq]. The tactic
--     requires us to state the instantiation we want, just like [apply
--     with] does. *)
-- Rocq에는 [trans_eq]를 적용하는 것과 같은 역할을 하는 내장 전술 [transitivity]도 있다.
-- [apply with]처럼 어떤 값을 중간에 둘지 지정해야 한다.
--
theorem trans_eq_example'' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := h.trans k

-- Example trans_eq_example'' : forall (a b c d e f : nat),
--      [a;b] = [c;d] ->
--      [c;d] = [e;f] ->
--      [a;b] = [e;f].
-- Proof.
--   intros a b c d e f eq1 eq2.
--   transitivity [c;d].
--   apply eq1. apply eq2.   Qed.
--
-- (** **** Exercise: 3 stars, standard, optional (trans_eq_exercise) *)
-- **** 연습문제: 별 3개, 표준, 선택 (trans_eq_exercise)

theorem trans_eq_exercise (n m o p : Nat) (h1 : m = minustwo o) (h2 : n + p = m) :
    n + p = minustwo o := by
  sorry

-- Example trans_eq_exercise : forall (n m o p : nat),
--      m = (minustwo o) ->
--      (n + p) = m ->
--      (n + p) = (minustwo o).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * The [injection] and [discriminate] Tactics *)
-- * [injection]과 [discriminate] 전술
--
-- (** Recall the definition of natural numbers:
-- 자연수의 정의를 떠올려 보자.
--
--      Inductive nat : Type :=
--        | O
--        | S (n : nat).
--
--     It is obvious from this definition that every number has one of
--     two forms: either it is the constructor [O] or it is built by
--     applying the constructor [S] to another number.  But there is more
--     here than meets the eye: implicit in the definition are two
--     additional facts:
-- 정의를 보면 모든 자연수는 생성자 [O]이거나 다른 자연수에 생성자 [S]를 적용한 꼴이다. 이 정의에는
-- 두 가지 사실이 더 들어 있다.
--
--     - The constructor [S] is _injective_ (or _one-to-one_).  That is,
--       if [S n = S m], it must also be that [n = m].
-- - 생성자 [S]는 _단사_ 함수, 즉 _일대일_ 함수다. 따라서 [S n = S m]이면 [n = m]이다.
--
--     - The constructors [O] and [S] are _disjoint_.  That is, [O] is not
--       equal to [S n] for any [n]. *)
-- - 생성자 [O]와 [S]의 상은 _서로소_다. 어떤 [n]에 대해서도 [O]와 [S n]은 같지 않다.
--
-- (** Similar principles apply to every inductively defined type:
--     all constructors are injective, and the values built from distinct
--     constructors are never equal.  For lists, the [cons] constructor
--     is injective and the empty list [nil] is different from every
--     non-empty list.  For booleans, [true] and [false] are different.
--     (Since [true] and [false] take no arguments, their injectivity is
--     neither here nor there.)  And so on. *)
-- 귀납적으로 정의한 모든 타입에도 비슷한 원리가 적용된다. 각 생성자는 단사이고 서로 다른 생성자로
-- 만든 값은 결코 같지 않다. 리스트에서는 [cons]가 단사이며 빈 리스트 [nil]은 어떤 비어 있지 않은
-- 리스트와도 다르다. 불리언에서도 [true]와 [false]는 다르다. (둘은 인자를 받지 않으므로 단사성
-- 자체는 문제 될 것이 없다.) 다른 귀납 타입도 마찬가지다.
--
-- (** We can _prove_ the injectivity of [S] by using the [pred] function
--     defined in [Basics.v]. *)
-- [Basics.v]에서 정의한 [pred] 함수를 사용해 [S]의 단사성을 _증명_할 수 있다.
--

/-! ## `injection`과 `discriminate` -/

theorem S_injective (n m : Nat) (h : n + 1 = m + 1) : n = m := by
  injection h

-- Theorem S_injective : forall (n m : nat),
--   S n = S m ->
--   n = m.
-- Proof.
--   intros n m H1.
--   assert (H2: n = pred (S n)). { reflexivity. }
--   rewrite H2. rewrite H1. simpl. reflexivity.
-- Qed.
--
-- (** Rocq's [assert] tactic, used above, adds the given hypothesis
--     to the context, but it first requires you to prove the hypothesis
--     as a new goal.
-- 위에서 쓴 Rocq 전술 [assert]는 주어진 가설을 문맥에 추가한다. 단, 그 가설을 새 목표로 먼저
-- 증명해야 한다.
--
--     This technique for injectivity can be generalized to any constructor
--     by writing the equivalent of [pred] -- i.e., writing a function that
--     "undoes" one application of the constructor.
-- 생성자를 한 번 적용한 결과를 원래대로 되돌리는 함수, 즉 [pred]에 해당하는 함수를 작성하면 어느
-- 생성자에나 이 단사성 증명 방법을 적용할 수 있다.
--
--     As a convenient alternative, Rocq provides a tactic called
--     [injection] that allows us to exploit the injectivity of any
--     constructor.  Here is an alternate proof of the above theorem
--     using [injection]: *)
-- 더 간편하게는 생성자의 단사성을 이용하는 Rocq 전술 [injection]을 쓰면 된다. 위 정리를
-- [injection]으로 다시 증명해 보자.
--
theorem S_injective' (n m : Nat) : Nat.succ n = Nat.succ m → n = m := Nat.succ.inj

-- Theorem S_injective' : forall (n m : nat),
--   S n = S m ->
--   n = m.
-- Proof.
--   intros n m H.
--
-- (** By writing [injection H as Hmn] at this point, we are asking Rocq
--     to generate all equations that it can infer from [H] using the
--     injectivity of constructors (in the present example, the equation
--     [n = m]). Each such equation is added as a hypothesis (called
--     [Hmn] in this case) into the context. *)
-- 여기서 [injection H as Hmn]이라고 쓰면 Rocq는 생성자의 단사성으로 [H]에서 이끌어 낼 수 있는
-- 등식을 모두 만든다. 이 예에서는 [n = m]이 생기고, [Hmn]이라는 가설로 문맥에 들어간다.
--
--   injection H as Hnm. apply Hnm.
-- Qed.
--
-- (** Here's a more interesting example that shows how [injection] can
--     derive multiple equations at once. *)
-- 다음 예에서는 [injection]이 여러 등식을 한꺼번에 이끌어 낸다.
--
theorem injection_ex1 (n m o : Nat) (h : [n,m] = [o,o]) : n = m := by
  obtain ⟨hn, ht⟩ := List.cons.inj h
  obtain ⟨hm, _⟩ := List.cons.inj ht
  exact hn.trans hm.symm

-- Theorem injection_ex1 : forall (n m o : nat),
--   [n;m] = [o;o] ->
--   n = m.
-- Proof.
--   intros n m o H.
--   (* WORKED IN CLASS *)
--   injection H as H1 H2.
--   rewrite H1. rewrite H2. reflexivity.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard (injection_ex3) *)
-- **** 연습문제: 별 3개, 표준 (injection_ex3)

/-! ### Exercise: 3 stars, standard (injection_ex3) -/
-- ### 연습문제: 별 3개, 표준 (injection_ex3)

theorem injection_ex3 {α : Type} (x y z : α) (l j : List α)
    (h1 : x :: y :: l = z :: j) (h2 : j = z :: l) : x = y := by
  sorry

-- Example injection_ex3 : forall (X : Type) (x y z : X) (l j : list X),
--   x :: y :: l = z :: j ->
--   j = z :: l ->
--   x = y.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** So much for injectivity of constructors.  What about disjointness? *)
-- 생성자의 단사성을 살펴보았다. 서로 다른 생성자의 상이 겹치지 않는다는 성질은 어떻게 쓸까?
--
-- (** The principle of disjointness says that two terms beginning
--     with different constructors (like [O] and [S], or [true] and [false])
--     can never be equal.  This means that, any time we find ourselves
--     in a context where we've _assumed_ that two such terms are equal,
--     we are justified in concluding anything we want, since the
-- 첫 생성자가 서로 다른 두 항은 같을 수 없다. [O]와 [S], [true]와 [false]가 그 예다. 따라서 그런
-- 두 항이 같다고 _가정_한 문맥에서는 모순이 생겨 어떤 결론이든 이끌어 낼 수 있다.
--     assumption is nonsensical. *)
--
-- (** The [discriminate] tactic embodies this principle: It is used
--     on a hypothesis involving an equality between different
--     constructors (e.g., [false = true]), and it solves the current
--     goal immediately.  Some examples: *)
-- [discriminate]는 이 원리를 이용한다. 서로 다른 생성자로 만든 두 값이 같다는 가설(예를 들어
-- [false = true])에 적용하면 현재 목표를 곧바로 해결한다. 몇 가지 예를 보자.
--
theorem discriminate_ex1 (n m : Nat) (h : false = true) : n = m := by contradiction

-- Theorem discriminate_ex1 : forall (n m : nat),
--   false = true ->
--   n = m.
-- Proof.
--   intros n m contra. discriminate contra. Qed.
--
theorem discriminate_ex2 (n : Nat) (h : Nat.succ n = 0) : 2 + 2 = 5 := by contradiction

-- Theorem discriminate_ex2 : forall (n : nat),
--   S n = O ->
--   2 + 2 = 5.
-- Proof.
--   intros n contra. discriminate contra. Qed.
--
-- (** These examples are instances of a logical principle known as the
--     _principle of explosion_, which asserts that a contradictory
--     hypothesis entails anything (even manifestly false things!). *)
-- 이 예들은 _폭발 원리_라는 논리 원리의 사례다. 모순되는 가설로부터는 무엇이든, 심지어 명백히
-- 거짓인 명제도 따라온다.
--
-- (** If you find the principle of explosion confusing, remember
--     that these proofs are _not_ showing that the conclusion of the
--     statement holds.  Rather, they are showing that, _if_ the
--     nonsensical situation described by the premise did somehow hold,
--     _then_ the nonsensical conclusion would too -- because we'd be
--     living in an inconsistent universe where every statement is true.
-- 폭발 원리가 낯설다면 이 증명이 주장하는 바를 살펴보자. 결론 자체가 성립한다고 말하는 것이
-- 아니다. 말이 되지 않는 전제가 _만약_ 성립한다면 그 결론 _역시_ 성립한다는 뜻이다. 그런 모순된
-- 세계에서는 모든 명제가 참이기 때문이다.
--
--     We'll explore the principle of explosion in more detail in the
--     next chapter. *)
-- 폭발 원리는 다음 장에서 더 자세히 다룬다.
--
-- (** **** Exercise: 1 star, standard (discriminate_ex3) *)
-- **** 연습문제: 별 1개, 표준 (discriminate_ex3)

/-! ### Exercise: 1 star, standard (discriminate_ex3) -/
-- ### 연습문제: 별 1개, 표준 (discriminate_ex3)

theorem discriminate_ex3 {α : Type} (x y z : α) (l : List α)
    (h : x :: y :: l = []) : x = z := by
  sorry

-- Example discriminate_ex3 :
--   forall (X : Type) (x y z : X) (l j : list X),
--     x :: y :: l = [] ->
--     x = z.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** For a more useful example, we can use [discriminate] to make a
--     connection between the two different notions of equality ([=] and
--     [=?]) that we have seen for natural numbers. *)
-- [discriminate]가 더 유용하게 쓰이는 예로, 앞에서 본 두 가지 자연수 동등성([=]와 [=?]) 사이의
-- 관계를 밝혀 보자.
theorem eqb_0_l (n : Nat) (h : eqb 0 n = true) : n = 0 := by
  cases n <;> simp_all [eqb]

-- Theorem eqb_0_l : forall n,
--    0 =? n = true -> n = 0.
-- Proof.
--   intros n.
--
-- (** We can proceed by case analysis on [n]. The first case is
--     trivial. *)
-- [n]의 경우를 나누면 된다. 첫 번째 경우는 간단하다.
--
--   destruct n as [| n'] eqn:E.
--   - (* n = 0 *)
--     intros H. reflexivity.
--
-- (** However, the second one doesn't look so simple: assuming
--     [0 =? (S n') = true], we must show [S n' = 0]!  The way forward
--     is to observe that the assumption itself is nonsensical: *)
-- 두 번째 경우는 덜 명확해 보인다. [0 =? (S n') = true]를 가정하고 [S n' = 0]을 보여야 한다.
-- 여기서는 가정 자체가 모순이라는 점에 주목하자.
--
--   - (* n = S n' *)
--     simpl.
--
-- (** If we use [discriminate] on this hypothesis, Rocq confirms
--     that the subgoal we are working on is impossible and removes it
--     from further consideration. *)
-- 이 가설에 [discriminate]를 적용하면 Rocq가 해당 경우가 불가능함을 확인하고 하위 목표를 닫는다.
--
--     intros H. discriminate H.
-- Qed.
--
-- (** The injectivity of constructors allows us to reason that [forall
--     (n m : nat), S n = S m -> n = m].  The converse of this
--     implication is an instance of a more general fact about both
--     constructors and functions, which we will find useful below: *)
-- 생성자의 단사성으로 [forall (n m : nat), S n = S m -> n = m]을 이끌어 낼 수 있다. 이 함의의 역은
-- 생성자와 일반 함수에 두루 성립하는 다음 성질의 한 사례다. 이 성질은 아래에서 쓰인다.
--
theorem f_equal {α β : Type} (f : α → β) (x y : α) (h : x = y) : f x = f y := congrArg f h

-- Theorem f_equal : forall (A B : Type) (f: A -> B) (x y: A),
--   x = y -> f x = f y.
-- Proof. intros A B f x y eq. rewrite eq.  reflexivity.  Qed.
--
theorem eq_implies_succ_equal (n m : Nat) (h : n = m) : Nat.succ n = Nat.succ m := congrArg Nat.succ h

-- Theorem eq_implies_succ_equal : forall (n m : nat),
--   n = m -> S n = S m.
-- Proof. intros n m H. apply f_equal. apply H. Qed.
--
-- (** Indeed, there is also a tactic named `f_equal` that can
--     prove such theorems directly.  Given a goal of the form [f a1
--     ... an = g b1 ... bn], the tactic [f_equal] will produce subgoals
--     of the form [f = g], [a1 = b1], ..., [an = bn]. At the same time,
--     any of these subgoals that are simple enough (e.g., immediately
--     provable by [reflexivity]) will be automatically discharged. *)
-- 이런 정리를 직접 증명하는 전술 `f_equal`도 있다. 목표가 [f a1 ... an = g b1 ... bn] 꼴이면
-- [f_equal]은 [f = g], [a1 = b1], …, [an = bn]을 하위 목표로 만든다. 이 중 [reflexivity]로 바로
-- 증명할 수 있는 등 충분히 간단한 것은 자동으로 해결한다.
--
theorem eq_implies_succ_equal' (n m : Nat) (h : n = m) : Nat.succ n = Nat.succ m := by rw [h]

-- Theorem eq_implies_succ_equal' : forall (n m : nat),
--   n = m -> S n = S m.
-- Proof. intros n m H. f_equal. apply H. Qed.
--
-- (* ################################################################# *)
-- (** * Using Tactics on Hypotheses *)
-- * 가설에 전술 적용하기
--
-- (** By default, most tactics work on the goal formula and leave
--     the context unchanged.  However, most tactics also have a variant
--     that performs a similar operation on a statement in the context.
-- 대부분의 전술은 기본적으로 목표에 작용하며 문맥은 그대로 둔다. 다만 문맥에 있는 명제에 비슷한
-- 연산을 수행하는 형태도 대개 제공한다.
--
--     For example, the tactic "[simpl in H]" performs simplification on
--     the hypothesis [H] in the context. *)
-- 예를 들어 “[simpl in H]”는 문맥에 있는 가설 [H]를 단순화한다.
--
theorem S_inj (n m : Nat) (b : Bool) (h : eqb (n+1) (m+1) = b) : eqb n m = b := h

-- Theorem S_inj : forall (n m : nat) (b : bool),
--   ((S n) =? (S m)) = b  ->
--   (n =? m) = b.
-- Proof.
--   intros n m b H. simpl in H. apply H.  Qed.
--
-- (** Similarly, [apply L in H] matches some conditional statement
--     [L] (of the form [X -> Y], say) against a hypothesis [H] in the
--     context.  However, unlike ordinary [apply] (which rewrites a goal
--     matching [Y] into a subgoal [X]), [apply L in H] matches [H]
--     against [X] and, if successful, replaces it with [Y].
-- 마찬가지로 [apply L in H]는 조건이 붙은 명제 [L](가령 [X -> Y] 꼴)를 문맥의 가설 [H]와 대조한다.
-- 일반 [apply]는 [Y]에 일치하는 목표를 하위 목표 [X]로 바꾼다. [apply L in H]는 [H]를 [X]와
-- 대조해서 일치하면 [Y]로 바꾼다.
--
--     In other words, [apply L in H] gives us a form of "forward
--     reasoning": given [X -> Y] and a hypothesis matching [X], it
--     produces a hypothesis matching [Y].
-- 다시 말해 [apply L in H]로 ‘전방 추론’을 할 수 있다. [X -> Y]와 [X]에 들어맞는 가설이 주어지면
-- [Y]에 들어맞는 가설을 얻는다.
--
--     By contrast, [apply L] is "backward reasoning": it says that if we
--     know [X -> Y] and we are trying to prove [Y], it suffices to prove
--     [X].
-- 한편 [apply L]은 ‘후방 추론’이다. [X -> Y]를 알고 [Y]를 증명하려 할 때 [X]를 증명하면 충분하다는
-- 뜻이다.
--
--     Here is a variant of a proof from above, using forward reasoning
--     throughout instead of backward reasoning. *)
-- 아래에서는 앞의 증명을 처음부터 끝까지 전방 추론으로 다시 써 본다.
--
theorem silly4 (n m p q : Nat) (f : n = m → p = q) (h : m = n) : q = p := (f h.symm).symm

-- Theorem silly4 : forall (n m p q : nat),
--   (n = m -> p = q) ->
--   m = n ->
--   q = p.
-- Proof.
--   intros n m p q EQ H.
--   symmetry in H. apply EQ in H. symmetry in H.
--   apply H.  Qed.
--
-- (** Forward reasoning starts from what is _given_ (premises,
--     previously proven theorems) and iteratively draws conclusions from
--     them until the goal is reached.  Backward reasoning starts from
--     the _goal_ and iteratively reasons about what would imply the
--     goal, until premises or previously proven theorems are reached.
-- 전방 추론은 전제나 이미 증명한 정리처럼 _주어진 것_에서 출발해 결론을 하나씩 이끌어 내며 목표에
-- 도달한다. 후방 추론은 _목표_에서 출발해 무엇이 성립하면 그 목표가 따라오는지를 거슬러 올라가
-- 전제나 이미 증명한 정리에 도달한다.
--
--     The informal proofs seen in math or computer science classes tend
--     to use forward reasoning.  By contrast, idiomatic use of Rocq
--     generally favors backward reasoning, though in some situations the
--     forward style can be easier to think about. *)
-- 수학이나 컴퓨터 과학 수업의 비형식적 증명은 대체로 전방 추론을 따른다. Rocq 증명에서는 흔히 후방
-- 추론을 쓰지만, 상황에 따라 전방 추론이 더 생각하기 쉬울 수도 있다.
--
-- (* ################################################################# *)
-- (** * Specializing Hypotheses *)
-- * 가설을 특정 값에 적용하기
--
-- (** Another handy tactic for manipulating hypotheses is [specialize].
--     It is essentially just a combination of [assert] and [apply], but
--     it often provides a pleasingly smooth way to nail down overly
--     general assumptions.  It works like this:
-- 가설을 다루는 또 다른 유용한 전술은 [specialize]다. 본질적으로 [assert]와 [apply]를 조합한
-- 것이지만 지나치게 일반적인 가설을 필요한 경우로 간단히 좁힐 수 있다. 동작 방식은 다음과 같다.
--
--     If [H] is a quantified hypothesis in the current context -- i.e.,
--     [H : forall (x:T), P] -- then [specialize H with (x := e)] will
--     change [H] so that it looks like [P] with [x] replaced by [e].
-- 문맥에 한정된 변수를 가진 가설 [H], 즉 [H : forall (x:T), P]가 있을 때
-- [specialize H with (x := e)]를 쓰면 [H]의 내용이 [P]에서 [x]를 [e]로 바꾼 명제가 된다.
--
--     For example: *)
-- 예를 들면 다음과 같다.
--
theorem specialize_example (n : Nat) (h : ∀ m : Nat, m*n = 0) : n = 0 := by
  simpa using h 1

-- Theorem specialize_example: forall n,
--      (forall m, m*n = 0)
--   -> n = 0.
-- Proof.
--   intros n H.
--   specialize H with (m := 1).
--   rewrite mult_1_l in H.
--   apply H. Qed.
--
-- (** **** Exercise: 3 stars, standard (nth_error_always_none) *)
-- **** 연습문제: 별 3개, 표준 (nth_error_always_none)
--
-- (** Use [specialize] to prove the the following lemma, following the
--     model of [specialize_example] above. Do not use [induction]. *)
-- 위의 [specialize_example]을 참고해 [specialize]로 다음 보조 정리를 증명하라. [induction]은
-- 사용하지 말라.

/-! ## 가정에 전술 쓰기, 귀납 가설 다루기 -/

theorem nth_error_always_none (l : List Nat) : (∀ i, LF.Poly.nthError l i = none) → l = [] := by
  sorry

-- Lemma nth_error_always_none: forall (l : list nat),
--   (forall i, nth_error l i = None) ->
--   l = [].
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Using [specialize] before [apply] gives us yet another way to
--     control where [apply] does its work. *)
-- [apply] 전에 [specialize]를 쓰면 [apply]를 어느 부분에 적용할지 조절할 수도 있다.
theorem trans_eq_example''' (a b c d e f : Nat) (h : [a, b] = [c, d]) (k : [c, d] = [e, f]) :
    [a, b] = [e, f] := h.trans k

-- Example trans_eq_example''' : forall (a b c d e f : nat),
--      [a;b] = [c;d] ->
--      [c;d] = [e;f] ->
--      [a;b] = [e;f].
-- Proof.
--   intros a b c d e f eq1 eq2.
--   specialize trans_eq with (y:=[c;d]) as H.
--   apply H.
--   apply eq1.
--   apply eq2. Qed.
-- (** Things to note:
-- 다음 두 가지를 눈여겨보자.
--     - We can [specialize] facts in the global context, not just
--       local hypotheses.
-- - [specialize]는 지역 가설뿐 아니라 전역 문맥에 있는 명제에도 적용할 수 있다.
--     - The [as...] clause at the end tells [specialize] how to name
--       the new hypothesis in this case. *)
-- - 끝에 붙인 [as...] 절은 이 경우 [specialize]가 만들 가설의 이름을 지정한다.
--
-- (* ################################################################# *)
-- (** * Varying the Induction Hypothesis *)
-- * 귀납 가설에서 변수를 일반화하기
--
-- (** Sometimes it is important to control the exact form of the
--     induction hypothesis when carrying out inductive proofs in Rocq.
--     In particular, we may need to be careful about which of the
--     assumptions we move (using [intros]) from the goal to the context
--     before invoking the [induction] tactic.
-- Rocq로 귀납 증명을 할 때는 귀납 가설이 정확히 어떤 꼴인지가 중요할 때가 있다. 특히 [induction]을
-- 호출하기 전에 [intros]로 목표의 어느 가정까지 문맥으로 옮길지 주의해야 한다.
--
--     For example, suppose we want to show that [double] is injective --
--     i.e., that it maps different arguments to different results:
-- 예를 들어 [double]이 단사라는 것, 즉 서로 다른 인자에 서로 다른 결과를 준다는 것을 보이고 싶다고
-- 하자.
--
--        Theorem double_injective: forall n m,
--          double n = double m ->
--          n = m.
--
--     The way we start this proof is a bit delicate: if we begin it with
-- 이 증명은 시작할 때 조금 주의해야 한다. 다음처럼 시작하면
--
--        intros n. induction n.
--
--     then all will be well.  But if we begin it with introducing _both_
--     variables
-- 증명이 잘 진행된다. 하지만 변수 _두 개를 모두_ 도입하고 시작하면
--
--        intros n m. induction n.
--
--     we get stuck in the middle of the inductive case... *)
-- 귀납 단계 도중에 막힌다.
--
/- 두 변수를 고정한 채 귀납하면 귀납 가설도 같은 m에 묶인다. 두 번째
자연수를 바꿔 대입할 수 있게 Lean에서는 induction n generalizing m을 쓴다. -/

-- Theorem double_injective_FAILED : forall n m,
--   double n = double m ->
--   n = m.
-- Proof.
--   intros n m. induction n as [| n' IHn'].
--   - (* n = O *) simpl. intros eq. destruct m as [| m'] eqn:E.
--     + (* m = O *) reflexivity.
--     + (* m = S m' *) discriminate eq.
--   - (* n = S n' *) intros eq. destruct m as [| m'] eqn:E.
--     + (* m = O *) discriminate eq.
--     + (* m = S m' *) f_equal.
--
-- (** At this point, the induction hypothesis ([IHn']) does _not_ give us
--     [n' = m'] -- there is an extra [S] in the way -- so the goal is
--     not provable. *)
-- 이때 귀납 가설 [IHn']에서는 [n' = m']를 얻을 수 없다. [S]가 하나 더 끼어 있어 이 가설로는 목표를
-- 증명할 수 없다.
--
-- Abort.
--
-- (** What went wrong? *)
-- 어디에서 문제가 생겼을까?
--
-- (** The problem is that, at the point where we invoke the
--     induction hypothesis, we have already introduced [m] into the
--     context -- intuitively, we have told Rocq, "Let's consider some
--     particular [n] and [m]..." and we now have to prove that, if
--     [double n = double m] for _these particular_ [n] and [m], then
--     [n = m].
-- 귀납 가설을 쓸 때에는 이미 [m]을 문맥에 도입한 뒤다. 직관적으로는 Rocq에 “특정한 [n]과 [m]을
-- 생각하자”라고 말한 셈이다. 이제 _그 특정한_ [n]과 [m]에 대해 [double n = double m]이면 [n = m]임을
-- 보여야 한다.
--
--     The next tactic, [induction n] says to Rocq: We are going to show
--     the goal by induction on [n].  That is, we are going to prove, for
--     _all_ [n], that the proposition
-- 이어지는 [induction n]은 목표를 [n]에 대한 귀납법으로 보이라는 뜻이다. 즉 _모든_ [n]에 대해 다음
-- 명제가
--
--       - [P n] = "if [double n = double m], then [n = m]"
-- - [P n] = “[double n = double m]이면 [n = m]이다.”
--
--     holds, by showing
-- 성립한다는 사실을 다음 두 단계로 보인다.
--
--       - [P O]
--
--          (i.e., "if [double O = double m] then [O = m]") and
-- (즉 “[double O = double m]이면 [O = m]이다”)를 보이고,
--
--       - [P n -> P (S n)]
--
--         (i.e., "if [double n = double m] then [n = m]" implies "if
--         [double (S n) = double m] then [S n = m]").
-- (즉 “[double n = double m]이면 [n = m]이다”에서 “[double (S n) = double m]이면 [S n = m]이다”가
-- 따라옴)을 보인다.
--
--     If we look closely at the second statement, it is saying something
--     rather strange: that, for a _particular_ [m], if we know
-- 두 번째 명제를 자세히 보면 묘한 점이 있다. _특정한_ [m]에 대해 다음을 안다면
--
--       - "if [double n = double m] then [n = m]"
-- - “[double n = double m]이면 [n = m]이다.”
--
--     then we can prove
-- 다음을 증명할 수 있어야 한다는 뜻이다.
--
--        - "if [double (S n) = double m] then [S n = m]".
-- - “[double (S n) = double m]이면 [S n = m]이다.”
--
--     To see why this is strange, let's think of a particular [m] --
--     say, [5].  The statement is then saying that, if we know
-- 어디가 이상한지 보려고 [m]을 하나 골라 보자. 예를 들어 [5]로 잡으면, 다음 명제를 알고 있을 때
--
--       - [Q] = "if [double n = 10] then [n = 5]"
-- - [Q] = “[double n = 10]이면 [n = 5]이다.”
--
--     then we can prove
-- 다음을 증명할 수 있어야 한다는 뜻이다.
--
--       - [R] = "if [double (S n) = 10] then [S n = 5]".
-- - [R] = “[double (S n) = 10]이면 [S n = 5]이다.”
--
--     But knowing [Q] doesn't give us any help at all with proving [R]!
--     If we tried to prove [R] from [Q], we would start with something
--     like "Suppose [double (S n) = 10]..." but then we'd be stuck:
--     knowing that [double (S n)] is [10] tells us nothing helpful about
--     whether [double n] is [10] (indeed, it strongly suggests that
--     [double n] is _not_ [10]!!), so [Q] is useless. *)
-- 그런데 [Q]는 [R]의 증명에 전혀 도움이 되지 않는다. [Q]로 [R]을 증명하려면 “[double (S n) = 10]이라고
-- 하자”로 시작하겠지만 거기서 막힌다. [double (S n)]이 [10]이라는 사실은 [double n]이 [10]이라는
-- 근거가 되지 않는다. 오히려 [double n]이 [10]이 _아니라는_ 쪽에 가깝다. 따라서 [Q]를 쓸 수 없다.
--
-- (** Trying to carry out this proof by induction on [n] when [m] is
--     already in the context doesn't work because we are then trying to
--     prove a statement involving _every_ [n] but just a _particular_
--     [m]. *)
-- [m]을 문맥에 도입한 뒤 [n]에 대한 귀납법을 쓰면 _모든_ [n]에 대해 증명하려 하면서도 [m]은
-- _특정한 하나_로 고정해 놓은 셈이라 증명이 진행되지 않는다.
--
-- (** A successful proof of [double_injective] keeps [m] universally
--     quantified in the goal statement at the point where the
--     [induction] tactic is invoked on [n]: *)
-- [double_injective]를 증명하려면 [n]에 [induction]을 적용하는 시점까지 [m]을 목표 안에서 전칭
-- 한정된 변수로 남겨 둔다.
--
-- Theorem double_injective : forall n m,
--   double n = double m ->
--   n = m.
-- Proof.
--   intros n. induction n as [| n' IHn'].
--   - (* n = O *) simpl. intros m eq. destruct m as [| m'] eqn:E.
--     + (* m = O *) reflexivity.
--     + (* m = S m' *) discriminate eq.
--   - (* n = S n' *)
--
-- (** Notice that both the goal and the induction hypothesis are
--     different this time: the goal asks us to prove something more
--     general (i.e., we must prove the statement for _every_ [m]), but
--     the induction hypothesis [IH'] is correspondingly more flexible,
--     allowing us to choose any [m] we like when we apply it. *)
-- 이번에는 목표와 귀납 가설이 모두 달라졌다. 목표는 더 일반적이어서 _모든_ [m]에 대해 명제를
-- 증명해야 한다. 그만큼 귀납 가설 [IH']도 유연해져, 적용할 때 원하는 [m]을 골라 쓸 수 있다.
--
--     intros m eq.
--
-- (** Now we've chosen a particular [m] and introduced the assumption
--     that [double n = double m].  Since we are doing a case analysis on
--     [n], we also need a case analysis on [m] to keep the two in sync. *)
-- 이제 특정한 [m]을 고르고 [double n = double m]이라는 가정을 도입했다. [n]에 대해 경우를
-- 나누었으므로 양쪽을 맞추려면 [m]에 대해서도 경우를 나누어야 한다.
--
--     destruct m as [| m'] eqn:E.
--     + (* m = O *)
--
-- (** The 0 case is trivial: *)
-- 0인 경우는 간단하다.
--
--     discriminate eq.
--     + (* m = S m' *)
--       f_equal.
--
-- (** Since we are now in the second branch of the [destruct m], the
--     [m'] mentioned in the context is the predecessor of the [m] we
--     started out talking about.  Since we are also in the [S] branch of
--     the induction, this is perfect: if we instantiate the generic [m]
--     in the IH with the current [m'] (this instantiation is performed
--     automatically by the [apply] in the next step), then [IHn'] gives
--     us exactly what we need to finish the proof. *)
-- 지금은 [destruct m]의 두 번째 경우이므로 문맥의 [m']은 처음에 고른 [m]의 바로 앞 자연수다.
-- 귀납에서도 [S]인 경우를 다루고 있어 정확히 맞아떨어진다. 귀납 가설의 일반적인 [m] 자리에 지금의
-- [m']을 넣으면 [IHn']이 증명을 마무리하는 데 필요한 명제를 준다. 다음 단계의 [apply]가 이 대입을
-- 자동으로 수행한다.
--
--       apply IHn'. simpl in eq. injection eq as goal. apply goal. Qed.
--
-- (** The thing to take away from all this is that you need to be
--     careful, when using induction, that you are not trying to prove
--     something too specific: When proving a property quantified over
--     variables [n] and [m] by induction on [n], it is sometimes crucial
--     to leave [m] "generic." *)
-- 귀납법을 쓸 때는 증명하려는 명제가 지나치게 특수해지지 않도록 주의하자. [n]과 [m]에 대해 양화된
-- 성질을 [n]에 대한 귀납법으로 증명할 때, [m]을 임의의 값으로 남겨 두는 것이 결정적일 수 있다.
--
-- (** The following exercise, which further strengthens the link between
--     [=?] and [=], follows the same pattern. *)
-- 다음 연습문제도 같은 방식으로 풀 수 있다. [=?]와 [=] 사이의 관계를 한 단계 더 밝혀 주는 문제다.
-- (** **** Exercise: 2 stars, standard (eqb_true) *)
-- **** 연습문제: 별 2개, 표준 (eqb_true)

/-! ### Exercise: 2 stars, standard (eqb_true) -/
-- ### 연습문제: 별 2개, 표준 (eqb_true)

theorem eqb_true (n m : Nat) : eqb n m = true → n = m := by
  sorry

-- Theorem eqb_true : forall n m,
--   n =? m = true -> n = m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
/- 서술형 연습. eqb n m = true인 경우에만 두 수의 최상위 생성자가 같아질 수
있다는 사실을 먼저 적고, 후속자 분기에서 어느 수에 귀납 가설을 적용하는지 설명한다. -/

-- (** **** Exercise: 2 stars, advanced, optional (eqb_true_informal)
-- **** 연습문제: 별 2개, 심화, 선택 (eqb_true_informal)
--
--     Give a careful informal proof of [eqb_true], stating the induction
--     hypothesis explicitly and being as explicit as possible about
--     quantifiers, everywhere. *)
-- [eqb_true]의 비형식적 증명을 꼼꼼히 작성하라. 귀납 가설을 명시하고, 모든 단계에서 양화사의
-- 범위가 최대한 분명하게 드러나도록 하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_informal_proof : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, especially useful (plus_n_n_injective)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (plus_n_n_injective)
--
--     In addition to being careful about how you use [intros], practice
--     using "in" variants in this proof.  (Hint: use [plus_n_Sm].) *)
-- 이번 증명에서는 [intros]를 어느 시점에 쓰는지 주의하면서 전술의 "in" 변형도 연습해 보자. (힌트:
-- [plus_n_Sm]을 사용하라.)

/-! ### Exercise: 3 stars, standard, especially useful (plus_n_n_injective) -/
-- ### 연습문제: 별 3개, 표준, 특히 유용 (plus_n_n_injective)

theorem plus_n_n_injective (n m : Nat) : n + n = m + m → n = m := by
  sorry

/-! ### Exercise: 3 stars, standard, especially useful (double_injective) -/
-- ### 연습문제: 별 3개, 표준, 특히 유용 (double_injective)

theorem double_injective (n m : Nat) : LF.Induction.double n = LF.Induction.double m → n = m := by
  induction n generalizing m with
  | zero =>
    cases m with
    | zero => intro _; rfl
    | succ m => intro h; simp [LF.Induction.double] at h
  | succ n ih =>
    cases m with
    | zero => intro h; simp [LF.Induction.double] at h
    | succ m =>
      intro h
      exact congrArg Nat.succ (ih m (Nat.succ.inj (Nat.succ.inj h)))

-- Theorem plus_n_n_injective : forall n m,
--   n + n = m + m ->
--   n = m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The strategy of doing fewer [intros] before an [induction] to
--     obtain a more general IH doesn't always work; sometimes some
--     _rearrangement_ of quantified variables is needed.  Suppose, for
--     example, that we wanted to prove [double_injective] by induction
--     on [m] instead of [n]. *)
-- [induction] 전에 [intros]로 도입하는 변수를 줄여 귀납 가설을 더 일반적으로 만드는 전략이 항상
-- 통하는 것은 아니다. 가끔은 양화된 변수의 *순서를 바꿔야* 한다. 예를 들어 [double_injective]를
-- [n] 대신 [m]에 대한 귀납법으로 증명한다고 하자.
--
/- 원문의 generalize dependent m에 해당하는 Lean 전술은 revert m이다.
revert m 뒤에 induction n을 하면 각 분기에서 m을 다시 도입할 수 있다. -/

-- Theorem double_injective_take2_FAILED : forall n m,
--   double n = double m ->
--   n = m.
-- Proof.
--   intros n m. induction m as [| m' IHm'].
--   - (* m = O *) simpl. intros eq. destruct n as [| n'] eqn:E.
--     + (* n = O *) reflexivity.
--     + (* n = S n' *) discriminate eq.
--   - (* m = S m' *) intros eq. destruct n as [| n'] eqn:E.
--     + (* n = O *) discriminate eq.
--     + (* n = S n' *) f_equal.
--         (* We are stuck here, just like before. *)
-- 이번에도 앞에서처럼 증명이 막힌다.
-- Abort.
--
-- (** The problem is that, to do induction on [m], we must first
--     introduce [n].  (If we simply say [induction m] without
--     introducing anything first, Rocq will automatically introduce [n]
--     for us!)  *)
-- [m]에 귀납법을 적용하려면 먼저 [n]을 도입해야 하기 때문이다. (아무것도 도입하지 않고
-- [induction m]을 쓰더라도 Rocq이 자동으로 [n]을 도입한다!)
--
-- (** What can we do about this?  One possibility is to rewrite the
--     statement of the lemma so that [m] is quantified before [n].  This
--     works, but it's not nice: We don't want to have to twist the
--     statements of lemmas to fit the needs of a particular strategy for
--     proving them!  Rather we want to state them in the clearest and
--     most natural way. *)
-- 어떻게 해결할까? 보조정리의 명제에서 [m]이 [n]보다 먼저 양화되도록 고쳐 써도 된다. 하지만 특정
-- 증명 전략에 맞추려고 보조정리의 진술을 바꾸는 것은 바람직하지 않다. 정리는 가장 분명하고
-- 자연스러운 형태로 서술하고 싶다.
--
-- (** What we can do instead is to first introduce all the quantified
--     variables and then _re-generalize_ one or more of them,
--     selectively taking variables out of the context and putting them
--     back at the beginning of the goal.  The [generalize dependent]
--     tactic does this. *)
-- 그 대신 양화된 변수를 모두 도입한 다음, 필요한 변수만 문맥에서 빼내 목표 맨 앞으로 돌려보내
-- _다시 일반화_할 수 있다. [generalize dependent]가 바로 이 일을 한다.
--
theorem double_injective_take2 (n m : Nat) : LF.Induction.double n = LF.Induction.double m → n = m :=
  double_injective n m

-- Theorem double_injective_take2 : forall n m,
--   double n = double m ->
--   n = m.
-- Proof.
--   intros n m.
--   (* [n] and [m] are both in the context *)
-- [n]과 [m]이 모두 문맥에 있다.
--   generalize dependent n.
--   (* Now [n] is back in the goal and we can do induction on
--      [m] and get a sufficiently general IH. *)
-- 이제 [n]이 다시 목표 안에 있으므로 [m]에 귀납법을 적용해 충분히 일반적인 귀납 가설을 얻을 수
-- 있다.
--   induction m as [| m' IHm'].
--   - (* m = O *) simpl. intros n eq. destruct n as [| n'] eqn:E.
--     + (* n = O *) reflexivity.
--     + (* n = S n' *) discriminate eq.
--   - (* m = S m' *) intros n eq. destruct n as [| n'] eqn:E.
--     + (* n = O *) discriminate eq.
--     + (* n = S n' *) f_equal.
--       apply IHm'. injection eq as goal. apply goal. Qed.
--
-- (** Let's look at an informal proof of this theorem.  Note that
--     the proposition we prove by induction leaves [n] quantified,
--     corresponding to the use of generalize dependent in our formal
--     proof.
-- 이 정리의 비형식적 증명을 살펴보자. 형식적 증명에서 generalize dependent를 쓴 것과 마찬가지로,
-- 귀납법으로 증명할 명제 안에서 [n]을 양화된 채로 남겨 둔다.
--
--     _Theorem_: For any nats [n] and [m], if [double n = double m], then
--       [n = m].
-- _정리_: 임의의 자연수 [n], [m]에 대해 [double n = double m]이면 [n = m]이다.
--
--     _Proof_: Let [m] be a [nat]. We prove by induction on [m] that, for
--       any [n], if [double n = double m] then [n = m].
-- _증명_: [m]을 [nat] 타입의 수라 하자. 임의의 [n]에 대해 [double n = double m]이면 [n = m]임을
-- [m]에 대한 귀납법으로 증명한다.
--
--       - First, suppose [m = 0], and suppose [n] is a number such
--         that [double n = double m].  We must show that [n = 0].
-- - 먼저 [m = 0]이고 [n]이 [double n = double m]을 만족하는 수라고 하자. [n = 0]임을 보여야 한다.
--
--         Since [m = 0], by the definition of [double] we have [double n =
--         0].  There are two cases to consider for [n].  If [n = 0] we are
--         done, since [m = 0 = n], as required.  Otherwise, if [n = S n']
--         for some [n'], we derive a contradiction: by the definition of
--         [double], we can calculate [double n = S (S (double n'))], but
--         this contradicts the assumption that [double n = 0].
-- [m = 0]이므로 [double]의 정의에 따라 [double n = 0]이다. [n]에 대해 두 경우가 있다. [n = 0]이면
-- 원하는 대로 [m = 0 = n]이므로 끝난다. 어떤 [n']에 대해 [n = S n']이면 모순이다. [double]의
-- 정의에 따라 [double n = S (S (double n'))]이므로 [double n = 0]이라는 가정에 어긋난다.
--
--       - Second, suppose [m = S m'] and that [n] is again a number such
--         that [double n = double m].  We must show that [n = S m'], with
--         the induction hypothesis that for every number [s], if [double s =
--         double m'] then [s = m'].
-- - 다음으로 [m = S m']이고 [n]이 [double n = double m]을 만족하는 수라고 하자. 목표는 [n = S m']이다.
-- 귀납 가설은 모든 수 [s]에 대해 [double s = double m']이면 [s = m']이라는 것이다.
--
--         By the fact that [m = S m'] and the definition of [double], we
--         have [double n = S (S (double m'))].  There are two cases to
--         consider for [n].
-- [m = S m']이고 [double]의 정의에 따라 [double n = S (S (double m'))]이다. [n]에 대해 두 경우를
-- 살펴보자.
--
--         If [n = 0], then by definition [double n = 0], a contradiction.
-- [n = 0]이면 정의에 따라 [double n = 0]이므로 모순이다.
--
--         Thus, we may assume that [n = S n'] for some [n'], and again by
--         the definition of [double] we have [S (S (double n')) =
--         S (S (double m'))], which implies by injectivity that [double n' =
--         double m'].  Instantiating the induction hypothesis with [n'] thus
--         allows us to conclude that [n' = m'], and it follows immediately
--         that [S n' = S m'].  Since [S n' = n] and [S m' = m], this is just
--         what we wanted to show. [] *)
-- 따라서 어떤 [n']에 대해 [n = S n']이라고 가정할 수 있다. 다시 [double]의 정의를 쓰면
-- [S (S (double n')) = S (S (double m'))]이고, 단사성에 따라 [double n' = double m']이다. 귀납
-- 가설에 [n']을 대입하면 [n' = m']을 얻고, 곧바로 [S n' = S m']가 따라온다. [S n' = n]이고
-- [S m' = m]이므로 원하는 결론이다. []
--
-- (* ################################################################# *)
-- (** * Rewriting with conditional statements *)
-- * 전제가 있는 명제로 다시 쓰기
--
-- (** Suppose that we want to show that [plus] is the inverse of
--     [minus].  Since we are working with natural numbers, we need an
--     assumption to prevent [minus] from truncating its result. With
--     this assumption, the induction hypothesis becomes [forall m, n'
--     <=? m = true -> (m - n') + n' = m].  The beginning of the proof
--     uses techniques we have already seen -- in particular, notice how
--     we induct on [n] before introducing [m], so that the induction
--     hypothesis becomes sufficiently general. *)
-- [plus]가 [minus]의 역연산임을 보이려 한다고 하자. 자연수에서는 [minus]의 결과가 0으로 잘리지
-- 않는다는 가정이 필요하다. 이를 추가하면 귀납 가설은
-- [forall m, n' <=? m = true -> (m - n') + n' = m]이 된다. 증명은 이미 배운 기법으로 시작한다.
-- 특히 [m]을 도입하기 전에 [n]에 귀납법을 적용해 충분히 일반적인 귀납 가설을 얻는 순서에 주목하자.
--
theorem sub_add_leb (n m : Nat) (h : leb n m = true) : m - n + n = m := by
  have le : n ≤ m := by
    induction n generalizing m with
    | zero => exact Nat.zero_le _
    | succ n ih =>
      cases m with
      | zero => contradiction
      | succ m => exact Nat.succ_le_succ (ih m h)
  exact Nat.sub_add_cancel le

-- Lemma sub_add_leb : forall n m, n <=? m = true -> (m - n) + n = m.
-- Proof.
--   intros n.
--   induction n as [| n' IHn'].
--   - (* n = 0 *)
--     intros m H. rewrite add_0_r. destruct m as [| m'].
--     + (* m = 0 *)
--       reflexivity.
--     + (* m = S m' *)
--       reflexivity.
--   - (* n = S n' *)
--     intros m H. destruct m as [| m'].
--     + (* m = 0 *)
--       discriminate.
--     + (* m = S m' *)
--       simpl in H. simpl. rewrite <- plus_n_Sm.
--
-- (** At this point, we need to show [S ((m' - n') + n') = S m'] from
--     the assumption [(n' <=? m') = true].  We could use the [assert]
--     tactic to prove [(m' - n') + n' = m'] from the induction
--     hypothesis. However, we can also just use [rewrite] directly: if
--     we rewrite with a conditional statement of the form [P -> a = b],
--     then Rocq tries to rewrite with [a = b], and then asks us to prove
--     [P] in a new subgoal.  If the statement has more than one
--     assumption, then we get one subgoal for each assumption. *)
-- 이제 [(n' <=? m') = true]라는 가정에서 [S ((m' - n') + n') = S m']을 보여야 한다. [assert]를
-- 사용해 귀납 가설로부터 [(m' - n') + n' = m']을 먼저 증명할 수 있다. 또는 [rewrite]를 바로 써도
-- 된다. [P -> a = b] 형태의 조건부 명제로 다시 쓰면 Rocq은 [a = b]로 식을 바꾸고 새 하위 목표에서
-- [P]를 증명하라고 한다. 가정이 여러 개라면 가정마다 하위 목표가 하나씩 생긴다.
--
--       rewrite IHn'.
--       * reflexivity.
--       * apply H.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard, especially useful (gen_dep_practice)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (gen_dep_practice)
--
--     Prove this by induction on [l]. *)
-- [l]에 대한 귀납법으로 증명하라.
--

/-! ### Exercise: 3 stars, standard, especially useful (gen_dep_practice) -/
-- ### 연습문제: 별 3개, 표준, 특히 유용 (gen_dep_practice)

theorem nth_error_after_last {α : Type} (n : Nat) (l : List α) :
    length l = n → nthError l n = none := by
  sorry

-- Theorem nth_error_after_last: forall (n : nat) (X : Type) (l : list X),
--   length l = n ->
--   nth_error l n = None.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Unfolding Definitions *)
-- * 정의 펼치기
--
-- (** It sometimes happens that we need to manually unfold a name that
--     has been introduced by a [Definition] so that we can manipulate
--     the expression it stands for.
-- 때로는 [Definition]으로 도입한 이름을 직접 펼쳐야 그 이름이 나타내는 식을 다룰 수 있다.
--
--     For example, if we define... *)
-- 예를 들어 다음과 같이 정의하고
--
def square (n : Nat) : Nat := n * n

-- Definition square n := n * n.
--
-- (** ...and try to prove a simple fact about [square]... *)
-- [square]에 관한 간단한 사실을 증명해 보면
--
theorem square_mult (n m : Nat) : square (n * m) = square n * square m := by
  unfold square
  ac_rfl

-- Lemma square_mult : forall n m, square (n * m) = square n * square m.
-- Proof.
--   intros n m.
--   simpl.
--
-- (** ...we appear to be stuck: [simpl] doesn't simplify anything, and
--     since we haven't proved any other facts about [square], there is
--     nothing we can [apply] or [rewrite] with. *)
-- 증명이 막힌 것처럼 보인다. [simpl]은 아무것도 줄여 주지 않고, [square]에 관한 다른 사실을 아직
-- 증명하지 않았으므로 [apply]나 [rewrite]에 쓸 정리도 없다.
--
-- (** To make progress, we can manually [unfold] the definition of
--     [square]: *)
-- 이럴 때는 [unfold]로 [square]의 정의를 직접 펼쳐 보자.
--
--   unfold square.
--
-- (** Now we have plenty to work with: both sides of the equality are
--     expressions involving multiplication, and we have lots of facts
--     about multiplication at our disposal.  In particular, we know that
--     it is commutative and associative, and from these it is not hard
--     to finish the proof. *)
-- 이제 양변이 곱셈을 사용한 식이 되었으므로 이미 알고 있는 곱셈의 여러 성질을 이용할 수 있다. 특히
-- 곱셈의 교환법칙과 결합법칙만으로 어렵지 않게 증명을 마칠 수 있다.
--
--   rewrite mult_assoc.
--   assert (H : n * m * n = n * n * m).
--     { rewrite mul_comm. apply mult_assoc. }
--   rewrite H. rewrite mult_assoc. reflexivity.
-- Qed.
--
-- (** At this point, a bit deeper discussion of unfolding and
--     simplification is in order.
-- 여기서 정의 펼치기와 단순화의 관계를 조금 더 자세히 살펴보자.
--
--     We already have observed that tactics like [simpl], [reflexivity],
--     and [apply] will often unfold the definitions of functions
--     automatically when this allows them to make progress.  For
--     example, if we define [foo m] to be the constant [5]... *)
-- [simpl], [reflexivity], [apply] 같은 전술은 함수 정의를 펼치면 증명을 진행할 수 있을 때 종종
-- 자동으로 펼친다. 예를 들어 [foo m]을 상수 [5]로 정의하면
--
def foo (_x : Nat) : Nat := 5

-- Definition foo (x: nat) := 5.
--
-- (** .... then the [simpl] in the following proof (or the
--     [reflexivity], if we omit the [simpl]) will unfold [foo m] to
--     [(fun x => 5) m] and further simplify this expression to just
--     [5]. *)
-- 아래 증명에서 [simpl]은 [foo m]을 [(fun x => 5) m]으로 펼치고 다시 [5]로 줄인다. [simpl]을
-- 생략해도 [reflexivity]가 같은 일을 한다.
--
theorem silly_fact_1 (m : Nat) : foo m + 1 = foo (m+1) + 1 := rfl

-- Fact silly_fact_1 : forall m, foo m + 1 = foo (m + 1) + 1.
-- Proof.
--   intros m.
--   simpl.
--   reflexivity.
-- Qed.
--
-- (** But this automatic unfolding is somewhat conservative.  For
--     example, if we define a slightly more complicated function
--     involving a pattern match... *)
-- 하지만 자동으로 정의를 펼치는 데는 제약이 있다. 예를 들어 패턴 매칭을 포함한 조금 더 복잡한
-- 함수를 정의하면
--
def bar : Nat → Nat
  | 0 => 5
  | _+1 => 5

-- Definition bar x :=
--   match x with
--   | O => 5
--   | S _ => 5
--   end.
--
-- (** ...then the analogous proof will get stuck: *)
-- 같은 방식의 증명이 막힌다.
--
/- bar m의 분기는 m을 알아야 정해진다. 두 생성자로 나누면 두 식의 값이 계산된다. -/
example (m : Nat) : bar m + 1 = bar (m + 1) + 1 := by
  cases m <;> rfl

-- Fact silly_fact_2_FAILED : forall m, bar m + 1 = bar (m + 1) + 1.
-- Proof.
--   intros m.
--   simpl. (* Does nothing! *)
-- 아무 변화가 없다!
-- Abort.
--
-- (** The reason that [simpl] doesn't make progress here is that it
--     notices that, after tentatively unfolding [bar m], it is left with
--     a match whose scrutinee, [m], is a variable, so the [match] cannot
--     be simplified further.  It is not smart enough to notice that the
--     two branches of the [match] are identical, so it gives up on
--     unfolding [bar m] and leaves it alone.
-- [simpl]이 [bar m]을 시험 삼아 펼쳐 보면 패턴 매칭의 대상 [m]이 변수여서 [match]를 더 줄일 수
-- 없다. 두 분기의 본문이 같다는 점까지 알아내지는 못하므로 [bar m]을 펼치지 않고 그대로 둔다.
--
--     Similarly, tentatively unfolding [bar (m+1)] leaves a [match]
--     whose scrutinee is a function application (that cannot itself be
--     simplified, even after unfolding the definition of [+]), so
--     [simpl] leaves it alone. *)
-- [bar (m+1)]을 펼쳐 보아도 마찬가지다. 남은 [match]의 대상이 함수 적용이고 [+]의 정의까지 펼쳐도
-- 그 적용을 줄일 수 없어 [simpl]은 식을 그대로 둔다.
--
-- (** At this point, there are two ways to make progress.  One is to use
--     [destruct m] to break the proof into two cases, each focusing on a
--     more concrete choice of [m] ([O] vs [S _]).  In each case, the
--     [match] inside of [bar] can now make progress, and the proof is
--     easy to complete. *)
-- 여기서 증명을 진행하는 방법은 두 가지다. 하나는 [destruct m]으로 증명을 둘로 나누어 [m]의
-- 구체적인 두 형태인 [O]와 [S _]를 각각 다루는 것이다. 두 경우 모두 [bar] 안의 [match]를 줄일 수
-- 있으므로 증명을 쉽게 마칠 수 있다.
--
theorem silly_fact_2 (m : Nat) : bar m + 1 = bar (m+1) + 1 := by cases m <;> rfl

-- Fact silly_fact_2 : forall m, bar m + 1 = bar (m + 1) + 1.
-- Proof.
--   intros m.
--   destruct m eqn:E.
--   - simpl. reflexivity.
--   - simpl. reflexivity.
-- Qed.
--
-- (** This approach works, but it depends on our recognizing that the
--     [match] hidden inside [bar] is what was preventing us from making
--     progress. *)
-- 이 방법은 통하지만, 증명이 막힌 이유가 [bar] 안에 숨어 있는 [match]라는 것을 먼저 알아차려야
-- 한다.
--
-- (** A more straightforward way forward is to explicitly tell Rocq to
-- 좀 더 직접적인 방법은 Rocq에 다음 명령을 명시적으로 내리는 것이다.
--     unfold [bar]. *)
--
theorem silly_fact_2' (m : Nat) : bar m + 1 = bar (m+1) + 1 := silly_fact_2 m

-- Fact silly_fact_2' : forall m, bar m + 1 = bar (m + 1) + 1.
-- Proof.
--   intros m.
--   unfold bar.
--
-- (** Now it is apparent that we are stuck on the [match] expressions on
--     both sides of the [=], and we can use [destruct] to finish the
--     proof without thinking so hard. *)
-- 이제 [=]의 양변에 있는 [match] 식 때문에 막혔음을 눈으로 확인할 수 있다. 어렵게 원인을 추측할
-- 필요 없이 [destruct]로 증명을 마치면 된다.
--
--   destruct m eqn:E.
--   - reflexivity.
--   - reflexivity.
-- Qed.
--
-- (* ################################################################# *)
-- (** * Using [destruct] on Compound Expressions *)
-- * 복합식에 [destruct] 적용하기
--
-- (** We have seen many examples where [destruct] is used to
--     perform case analysis of the value of some variable.  Sometimes we
--     need to reason by cases on the result of some _expression_.  We
--     can also do this with [destruct].
-- 변수의 값에 따라 경우를 나눌 때 [destruct]를 쓰는 예를 많이 살펴보았다. 때로는 변수 대신 어떤
-- _식_의 결과에 따라 경우를 나누어야 한다. 그때도 [destruct]를 쓸 수 있다.
--
--     Here are some examples: *)
-- 몇 가지 예를 보자.
--
def sillyfun (n : Nat) : Bool :=
  if eqb n 3 then false else if eqb n 5 then false else false

-- Definition sillyfun (n : nat) : bool :=
--   if n =? 3 then false
--   else if n =? 5 then false
--   else false.
--
theorem sillyfun_false (n : Nat) : sillyfun n = false := by simp [sillyfun]

-- Theorem sillyfun_false : forall (n : nat),
--   sillyfun n = false.
-- Proof.
--   intros n. unfold sillyfun.
--   destruct (n =? 3) eqn:E1.
--     - (* n =? 3 = true *) reflexivity.
--     - (* n =? 3 = false *) destruct (n =? 5) eqn:E2.
--       + (* n =? 5 = true *) reflexivity.
--       + (* n =? 5 = false *) reflexivity.  Qed.
--
-- (** After unfolding [sillyfun] in the above proof, we find that
--     we are stuck on [if (n =? 3) then ... else ...].  But either
--     [n] is equal to [3] or it isn't, so we can use [destruct (eqb
--     n 3)] to let us reason about the two cases.
-- 위 증명에서 [sillyfun]을 펼치면 [if (n =? 3) then ... else ...]에서 막힌다. 하지만 [n]은 [3]과
-- 같거나 다르므로 [destruct (eqb n 3)]으로 두 경우를 나누어 추론할 수 있다.
--
--     In general, the [destruct] tactic can be used to perform case
--     analysis of the results of arbitrary computations.  If [e] is an
--     expression whose type is some inductively defined type [T], then,
--     for each constructor [c] of [T], [destruct e] generates a subgoal
--     in which all occurrences of [e] (in the goal and in the context)
--     are replaced by [c]. *)
-- 일반적으로 [destruct]는 임의의 계산 결과에 따라 경우를 나누는 데 쓸 수 있다. 식 [e]의 타입이
-- 귀납적으로 정의된 [T]라면 [destruct e]는 [T]의 생성자 [c]마다 하위 목표를 하나씩 만든다. 각 하위
-- 목표에서는 목표와 문맥에 나타나는 모든 [e]가 해당 생성자 [c]로 만든 값으로 바뀐다.
--
-- (** **** Exercise: 3 stars, standard (combine_split)
-- **** 연습문제: 별 3개, 표준 (combine_split)
--
--     Here is an implementation of the [split] function mentioned in
--     chapter [Poly]: *)
-- 다음은 [Poly] 장에서 언급한 [split] 함수의 구현이다.
--
/- 이 장은 앞 장의 split 연습문제에 사용한 구현을 공개한다. 재귀 호출에서
얻은 두 리스트에 각각 왼쪽 원소와 오른쪽 원소를 붙인다. -/
def splitPairs {α β : Type} : List (α × β) → List α × List β
  | [] => ([], [])
  | (x, y) :: rest =>
    let (xs, ys) := splitPairs rest
    (x :: xs, y :: ys)

-- Fixpoint split {X Y : Type} (l : list (X*Y))
--                : (list X) * (list Y) :=
--   match l with
--   | [] => ([], [])
--   | (x, y) :: t =>
--       match split t with
--       | (lx, ly) => (x :: lx, y :: ly)
--       end
--   end.
--
-- (** Prove that [split] and [combine] are inverses in the following
--     sense: *)
-- 다음 의미에서 [split]과 [combine]이 서로 역함수임을 증명하라.
--

/-! ## `cases h : e`로 경우 나누기 -/

/-! ### Exercise: 3 stars, standard (combine_split) -/
-- ### 연습문제: 별 3개, 표준 (combine_split)

theorem combine_split {α β : Type} (l : List (α × β)) (l1 : List α) (l2 : List β) :
    splitPairs l = (l1, l2) → combine l1 l2 = l := by
  sorry

-- Theorem combine_split : forall X Y (l : list (X * Y)) l1 l2,
--   split l = (l1, l2) ->
--   combine l1 l2 = l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The [eqn:] part of the [destruct] tactic is optional; although
--     we've chosen to include it most of the time, for the sake of
--     documentation, it can often be omitted without harm.
-- [destruct] 전술에서 [eqn:]은 선택 사항이다. 지금까지는 각 경우를 기록해 두려고 대부분
-- 명시했지만, 생략해도 문제가 없는 경우가 많다.
--
--     One example where it _cannot_ be omitted is when we are
--     [destruct]ing compound expressions; here, the information recorded
--     by the [eqn:] can actually be critical, and, if we leave it out,
--     then [destruct] can erase information we need to complete a proof. *)
-- 반면 복합식에 [destruct]를 적용할 때는 [eqn:]을 _생략할 수 없는_ 경우가 있다. [eqn:]에 기록되는
-- 정보가 결정적일 수 있어서, 이를 빼면 [destruct]가 증명을 마치는 데 필요한 정보까지 지워버릴 수
-- 있다.
--     (** For example, suppose we define a function [sillyfun1] like
--     this: *)
-- 예를 들어 [sillyfun1]이라는 함수를 다음과 같이 정의했다고 하자.
--
def sillyfun1 (n : Nat) : Bool :=
  if eqb n 3 then true else if eqb n 5 then true else false

-- Definition sillyfun1 (n : nat) : bool :=
--   if n =? 3 then true
--   else if n =? 5 then true
--   else false.
--
-- (** Now suppose that we want to convince Rocq that [sillyfun1 n]
--     yields [true] only when [n] is odd.  If we start the proof like
--     this (with no [eqn:] on the [destruct])... *)
-- 이제 [sillyfun1 n]이 [true]가 되려면 [n]이 홀수여야 함을 Rocq에서 증명하려 한다. [destruct]에
-- [eqn:]을 붙이지 않고 다음처럼 시작하면
--
/- cases h₃ : eqb n 3처럼 판정 결과에 이름을 붙이면, true인 분기에서
eqb_true n 3 h₃를 적용해 n을 3으로 바꿀 수 있다. -/

-- Theorem sillyfun1_odd_FAILED : forall (n : nat),
--   sillyfun1 n = true ->
--   odd n = true.
-- Proof.
--   intros n eq. unfold sillyfun1 in eq.
--   destruct (n =? 3).
--   (* stuck... *)
-- Abort.
--
-- (** ... then we are stuck at this point because the context does
--     not contain enough information to prove the goal!  The problem is
--     that the substitution performed by [destruct] is quite brutal --
--     in this case, it throws away every occurrence of [n =? 3], but we
--     need to keep some memory of this expression and how it was
--     destructed, because we need to be able to reason that, since we
--     are assuming [n =? 3 = true] in this branch of the case analysis,
--     it must be that [n = 3], from which it follows that [n] is odd.
-- 문맥에 목표를 증명할 정보가 부족해 여기서 막힌다. [destruct]는 [n =? 3]이 나타나는 곳을 모두
-- 치환해 원래 식을 없애 버린다. 하지만 이 분기에서는 [n =? 3 = true]를 가정했으므로 [n = 3]이고,
-- 따라서 [n]이 홀수라고 추론해야 한다. 그러려면 어떤 식을 어느 경우로 나눴는지 기억할 정보가
-- 필요하다.
--
--     What we want here is to substitute away all existing occurrences
--     of [n =? 3], but at the same time add an equation to the context
--     that records which case we are in.  This is precisely what the
--     [eqn:] qualifier does. *)
-- 여기서 원하는 것은 [n =? 3]이 나타나는 모든 곳을 치환하되, 동시에 현재 어느 경우를 다루는지
-- 문맥에 등식으로 남기는 것이다. [eqn:]을 붙이는 이유가 바로 이것이다.
--
theorem sillyfun1_odd (n : Nat) (h : sillyfun1 n = true) : odd n = true := by
  by_cases h₃ : eqb n 3 = true
  · have e := eqb_true n 3 h₃
    subst n
    rfl
  · by_cases h₅ : eqb n 5 = true
    · have e := eqb_true n 5 h₅
      subst n
      rfl
    · simp [sillyfun1, h₃, h₅] at h

-- Theorem sillyfun1_odd : forall (n : nat),
--   sillyfun1 n = true ->
--   odd n = true.
-- Proof.
--   intros n eq. unfold sillyfun1 in eq.
--   destruct (n =? 3) eqn:Heqe3.
--   (** Now we have the same state as at the point where we got
--       stuck above, except that the context contains an extra
--       equality assumption, which is exactly what we need to
--       make progress. *)
-- 앞에서 막혔던 시점과 같은 증명 상태지만 이번에는 문맥에 등식 가설 하나가 더 있다. 이 등식이
-- 증명을 계속하는 데 필요한 정보다.
--     - (* e3 = true *) apply eqb_true in Heqe3.
--       rewrite -> Heqe3. reflexivity.
--     - (* e3 = false *)
--      (** When we come to the second equality test in the body
--          of the function we are reasoning about, we can use
--          [eqn:] again in the same way, allowing us to finish the
--          proof. *)
-- 함수 본문의 두 번째 등식 검사에 이르렀을 때도 같은 방식으로 [eqn:]을 사용하면 증명을 마칠 수
-- 있다.
--       destruct (n =? 5) eqn:Heqe5.
--         + (* e5 = true *)
--           apply eqb_true in Heqe5.
--           rewrite -> Heqe5. reflexivity.
--         + (* e5 = false *) discriminate eq.  Qed.
--
-- (** **** Exercise: 2 stars, standard (destruct_eqn_practice) *)
-- **** 연습문제: 별 2개, 표준 (destruct_eqn_practice)

/-! ### Exercise: 2 stars, standard (destruct_eqn_practice) -/
-- ### 연습문제: 별 2개, 표준 (destruct_eqn_practice)

theorem bool_fn_applied_thrice (f : Bool → Bool) (b : Bool) : f (f (f b)) = f b := by
  sorry

-- Theorem bool_fn_applied_thrice :
--   forall (f : bool -> bool) (b : bool),
--   f (f (f b)) = f b.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Review *)
-- * 복습
--
-- (** We've now talked about many of Rocq's most fundamental tactics.
--     We'll introduce a few more in the coming chapters, and later on
--     we'll see some more powerful _automation_ tactics that make Rocq
--     help us with low-level details.  But basically we've got what we
--     need to get work done.
-- 지금까지 Rocq의 기본 전술을 상당수 살펴보았다. 다음 장들에서 몇 가지를 더 소개하고, 뒤에서는
-- Rocq이 증명의 세부 단계를 처리해 주는 더 강력한 _자동화_ 전술도 살펴본다. 그래도 실질적인 작업을
-- 시작할 도구는 이미 갖췄다.
--
--     Here are the ones we've seen:
-- 지금까지 배운 전술은 다음과 같다.
--
--       - [intros]: move hypotheses/variables from goal to context
-- - [intros]: 목표에 있는 가설이나 변수를 문맥으로 옮긴다.
--
--       - [reflexivity]: finish the proof (when the goal looks like [e =
--         e])
-- - [reflexivity]: 목표가 [e = e] 꼴이면 증명을 끝낸다.
--
--       - [apply]: prove goal using a hypothesis, lemma, or constructor
-- - [apply]: 가설, 보조정리 또는 생성자를 사용해 목표를 증명한다.
--
--       - [apply... in H]: apply a hypothesis, lemma, or constructor to
--         a hypothesis in the context (forward reasoning)
-- - [apply... in H]: 문맥의 가설에 다른 가설, 보조정리 또는 생성자를 적용한다(순방향 추론).
--
--       - [apply... with...]: explicitly specify values for variables
--         that cannot be determined by pattern matching
-- - [apply... with...]: 패턴 매칭으로 정할 수 없는 변수의 값을 명시한다.
--
--       - [specialize (H ...)]: refine a hypothesis by fixing some of
--         its variables
-- - [specialize (H ...)]: 가설의 변수 일부에 특정 값을 대입해 가설을 구체화한다.
--
--       - [simpl]: simplify computations in the goal
-- - [simpl]: 목표 안의 계산식을 단순화한다.
--
--       - [simpl in H]: ... or a hypothesis
-- - [simpl in H]: 가설 안의 계산식을 단순화한다.
--
--       - [rewrite]: use an equality hypothesis (or lemma) to rewrite
--         the goal
-- - [rewrite]: 등식 가설이나 보조정리를 사용해 목표를 다시 쓴다.
--
--       - [rewrite ... in H]: ... or a hypothesis
-- - [rewrite ... in H]: 같은 방식으로 가설을 다시 쓴다.
--
--       - [symmetry]: changes a goal of the form [t=u] into [u=t]
-- - [symmetry]: [t=u] 꼴의 목표를 [u=t]로 바꾼다.
--
--       - [symmetry in H]: changes a hypothesis of the form [t=u] into
--         [u=t]
-- - [symmetry in H]: [t=u] 꼴의 가설을 [u=t]로 바꾼다.
--
--       - [transitivity y]: prove a goal [x=z] by proving two new subgoals,
--         [x=y] and [y=z]
-- - [transitivity y]: 목표 [x=z]를 두 하위 목표 [x=y]와 [y=z]로 나누어 증명한다.
--
--       - [unfold]: replace a defined constant by its right-hand side in
--         the goal
-- - [unfold]: 목표에서 정의된 상수를 그 정의의 우변으로 바꾼다.
--
--       - [unfold... in H]: ... or a hypothesis
-- - [unfold... in H]: 가설에서 정의된 상수를 그 정의의 우변으로 바꾼다.
--
--       - [destruct... as...]: case analysis on values of inductively
--         defined types
-- - [destruct... as...]: 귀납적으로 정의된 타입의 값을 생성자별로 나누어 살펴본다.
--
--       - [destruct... eqn:...]: specify the name of an equation to be
--         added to the context, recording the result of the case
--         analysis
-- - [destruct... eqn:...]: 경우를 나눈 결과를 문맥에 등식으로 기록하고 그 등식의 이름을 지정한다.
--
--       - [induction... as...]: induction on values of inductively
--         defined types
-- - [induction... as...]: 귀납적으로 정의된 타입의 값에 귀납법을 적용한다.
--
--       - [injection... as...]: reason by injectivity on equalities
--         between values of inductively defined types
-- - [injection... as...]: 귀납적으로 정의된 타입의 두 값이 같을 때 생성자의 단사성으로부터 인수
-- 사이의 등식을 얻는다.
--
--       - [discriminate]: reason by disjointness of constructors on
--         equalities between values of inductively defined types
-- - [discriminate]: 귀납적으로 정의된 타입에서 서로 다른 생성자가 만든 값은 같을 수 없음을
-- 이용한다.
--
--       - [replace x with y]: replaces [x] with [y] everywhere for the
--         current goal, creating a subgoal that [x = y].
-- - [replace x with y]: 현재 목표의 모든 [x]를 [y]로 바꾸고, [x = y]를 증명할 하위 목표를 만든다.
--
--       - [assert (H: e)] (or [assert (e) as H]): introduce a "local
--         lemma" [e] and call it [H]
-- - [assert (H: e)] 또는 [assert (e) as H]: [e]를 ‘지역 보조정리’로 도입하고 [H]라고 이름 짓는다.
--
--       - [generalize dependent x]: move the variable [x] (and anything
--         else that depends on it) from the context back to an explicit
--         hypothesis in the goal formula
-- - [generalize dependent x]: 변수 [x]와 그 변수에 의존하는 항목들을 문맥에서 빼내 다시 목표 식
-- 안의 명시적인 전제로 옮긴다.
--
--       - [f_equal]: change a goal of the form [f x = f y] into [x = y] *)
-- - [f_equal]: [f x = f y] 꼴의 목표를 [x = y]로 바꾼다.
--
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- (** **** Exercise: 3 stars, standard (eqb_sym) *)
-- **** 연습문제: 별 3개, 표준 (eqb_sym)

/-! ## 추가 연습 -/

/-! ### Exercise: 3 stars, standard (eqb_sym) -/
-- ### 연습문제: 별 3개, 표준 (eqb_sym)

theorem eqb_sym (n m : Nat) : eqb n m = eqb m n := by
  sorry

-- Theorem eqb_sym : forall (n m : nat),
--   (n =? m) = (m =? n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
/- 서술형 연습. eqb의 정의를 기준으로 0과 후속자의 경우를 구분하고,
두 인수가 모두 후속자일 때 더 작은 비교식으로 넘어가는 과정을 적는다. -/

-- (** **** Exercise: 3 stars, advanced, optional (eqb_sym_informal)
-- **** 연습문제: 별 3개, 심화, 선택 (eqb_sym_informal)
--
--     Give an informal proof of this lemma that corresponds to your
--     formal proof above:
-- 위에서 작성한 형식적 증명에 대응하는 이 보조정리의 비형식적 증명을 작성하라.
--
--    Theorem: For any [nat]s [n] [m], [(n =? m) = (m =? n)].
--
--    Proof: *)
-- 증명.
--    (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (eqb_trans) *)
-- **** 연습문제: 별 3개, 표준, 선택 (eqb_trans)

/-! ### Exercise: 3 stars, standard, optional (eqb_trans) -/
-- ### 연습문제: 별 3개, 표준, 선택 (eqb_trans)

theorem eqb_trans (n m p : Nat) : eqb n m = true → eqb m p = true → eqb n p = true := by
  sorry

-- Theorem eqb_trans : forall n m p,
--   n =? m = true ->
--   m =? p = true ->
--   n =? p = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (split_combine)
-- **** 연습문제: 별 3개, 심화 (split_combine)
--
--     We proved, in an exercise above, that [combine] is the inverse of
--     [split].  Complete the definition of [split_combine_statement]
--     below with a property that states that [split] is the inverse of
--     [combine]. Then, prove that the property holds.
-- 앞의 연습문제에서는 [combine]이 [split]의 역함수임을 증명했다. 이번에는 [split]이 [combine]의
-- 역함수라는 성질을 나타내도록 아래 [split_combine_statement]의 정의를 완성하고, 그 성질이
-- 성립함을 증명하라.
--
--     Hint: Take a look at the definition of [combine] in [Poly].
--     Your property will need to account for the behavior of [combine]
--     in its base cases, which possibly drop some list elements. *)
-- 힌트: [Poly]에서 [combine]의 정의를 다시 살펴보라. 서술할 성질은 기저 경우에 [combine]이 리스트
-- 원소 일부를 버릴 수 있다는 점까지 반영해야 한다.
--

/-! ### Exercise: 3 stars, advanced (split_combine)

### 연습문제: 별 3개, 심화 (split_combine)
`combine l1 l2`를 `split`하면 원래 쌍이 나오는 조건을 찾아 `sorry`를 채운다. -/

def splitCombineStatement : Prop := sorry

-- Definition split_combine_statement : Prop
--   (* ("[: Prop]" means that we are giving a name to a
--      logical proposition here.) *)
-- (여기서 "[: Prop]"은 논리 명제에 이름을 붙인다는 뜻이다.)
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

theorem split_combine : splitCombineStatement := by
  sorry

-- Theorem split_combine : split_combine_statement.
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_split_combine : option (nat*string) := None.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (filter_exercise) *)
-- **** 연습문제: 별 3개, 심화 (filter_exercise)

/-! ### Exercise: 3 stars, advanced (filter_exercise) -/
-- ### 연습문제: 별 3개, 심화 (filter_exercise)

theorem filter_exercise {α : Type} (test : α → Bool) (x : α) (l lf : List α) :
    filter test l = x :: lf → test x = true := by
  sorry

-- Theorem filter_exercise : forall (X : Type) (test : X -> bool)
--                                  (x : X) (l lf : list X),
--   filter test l = x :: lf ->
--   test x = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced, especially useful (forall_exists_challenge)
-- **** 연습문제: 별 4개, 심화, 특히 유용 (forall_exists_challenge)
--
--     Define two recursive [Fixpoints], [forallb] and [existsb].  The
--     first checks whether every element in a list satisfies a given
--     predicate:
-- 재귀 함수 두 개를 [Fixpoints]로 정의하라. 이름은 [forallb]와 [existsb]다. 첫 번째 함수는
-- 리스트의 모든 원소가 주어진 술어를 만족하는지 검사한다.
--
--       forallb odd [1;3;5;7;9] = true
--       forallb negb [false;false] = true
--       forallb even [0;2;4;5] = false
--       forallb (eqb 5) [] = true
--
--     The second checks whether there exists an element in the list that
--     satisfies a given predicate:
-- 두 번째 함수는 주어진 술어를 만족하는 원소가 리스트에 하나라도 있는지 검사한다.
--
--       existsb (eqb 5) [0;2;3;6] = false
--       existsb (andb true) [true;true;false] = true
--       existsb odd [1;0;0;0;0;3] = true
--       existsb even [] = false
--
--     Next, define a _nonrecursive_ version of [existsb] -- call it
--     [existsb'] -- using [forallb] and [negb].
-- 그다음 [forallb]와 [negb]를 사용해 [existsb]의 _비재귀_ 버전을 정의하고 [existsb']라고 이름
-- 짓는다.
--
--     Finally, prove a theorem [existsb_existsb'] stating that
--     [existsb'] and [existsb] have the same behavior.
-- 마지막으로 [existsb']와 [existsb]가 같은 동작을 한다는 정리 [existsb_existsb']를 증명하라.
-- *)
--

/-! ### Exercise: 4 stars, advanced, especially useful (forall_exists_challenge) -/
-- ### 연습문제: 별 4개, 심화, 특히 유용 (forall_exists_challenge)

def forallb {α : Type} (test : α → Bool) (l : List α) : Bool := sorry

example : forallb odd [1, 3, 5, 7, 9] = true := by sorry
example : forallb not [false, false] = true := by sorry
example : forallb even [0, 2, 4, 5] = false := by sorry
example : forallb (eqb 5) [] = true := by sorry

-- Fixpoint forallb {X : Type} (test : X -> bool) (l : list X) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_forallb_1 : forallb odd [1;3;5;7;9] = true.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_forallb_2 : forallb negb [false;false] = true.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_forallb_3 : forallb even [0;2;4;5] = false.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_forallb_4 : forallb (eqb 5) [] = true.
-- Proof. (* FILL IN HERE *) Admitted.
--

def existsb {α : Type} (test : α → Bool) (l : List α) : Bool := sorry

example : existsb (eqb 5) [0, 2, 3, 6] = false := by sorry
example : existsb (fun b => b && true) [true, true, false] = true := by sorry
example : existsb odd [1, 0, 0, 0, 0, 3] = true := by sorry
example : existsb even [] = false := by sorry

-- Fixpoint existsb {X : Type} (test : X -> bool) (l : list X) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_existsb_1 : existsb (eqb 5) [0;2;3;6] = false.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_existsb_2 : existsb (andb true) [true;true;false] = true.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_existsb_3 : existsb odd [1;0;0;0;0;3] = true.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example test_existsb_4 : existsb even [] = false.
-- Proof. (* FILL IN HERE *) Admitted.
--

def existsb' {α : Type} (test : α → Bool) (l : List α) : Bool :=
  !(forallb (fun x => !(test x)) l)

-- Definition existsb' {X : Type} (test : X -> bool) (l : list X) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

theorem existsb_existsb' {α : Type} (test : α → Bool) (l : List α) :
    existsb test l = existsb' test l := by
  sorry

-- Theorem existsb_existsb' : forall (X : Type) (test : X -> bool) (l : list X),
--   existsb test l = existsb' test l.
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* 2026-08-24 10:03 *)

end LF.Tactics
