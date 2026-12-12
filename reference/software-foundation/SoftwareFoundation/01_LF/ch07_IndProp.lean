import Std

namespace LF.IndProp

-- (** * IndProp: Inductively Defined Propositions *)
-- * IndProp: 귀납적으로 정의한 명제
--
-- Set Warnings "-notation-overridden".
-- From LF Require Export Logic.
--
-- (* ################################################################# *)
-- (** * Inductively Defined Propositions *)
-- * 귀납적으로 정의한 명제
--
-- (** In the [Logic] chapter, we looked at several ways of writing
--     propositions, including conjunction, disjunction, and existential
--     quantification.
-- [Logic] 장에서는 논리곱, 논리합, 존재 한정 등 명제를 작성하는 여러 방법을 살펴봤다.
--
--     In this chapter, we bring yet another new tool into the mix:
--     _inductively defined propositions_.
-- 이 장에서는 여기에 _귀납적으로 정의한 명제_라는 도구를 더한다.
--
--     To begin, some examples... *)
-- 몇 가지 예부터 보자.
--
-- (* ================================================================= *)
-- (** ** Example: The Collatz Conjecture *)
-- ** 예: 콜라츠 추측
--
-- (** The _Collatz Conjecture_ is a famous open problem in number
--     theory.
-- _콜라츠 추측_은 정수론의 유명한 미해결 문제다.
--
--     Its statement is quite simple.  First, we define a function [csf]
--     on numbers, as follows (where [csf] stands for "Collatz step function"): *)
-- 추측 자체는 간단하다. 먼저 수에 대한 함수 [csf]를 다음과 같이 정의한다. 이름 [csf]는 ‘콜라츠 한
-- 단계 함수’(Collatz step function)를 뜻한다.
--
-- Fixpoint div2 (n : nat) : nat :=
--   match n with
--     0 => 0
--   | 1 => 0
--   | S (S n) => S (div2 n)
--   end.
--
-- Definition csf (n : nat) : nat :=
--   if even n then div2 n
--   else (3 * n) + 1.
--

def div2 : Nat → Nat
  | 0 | 1 => 0
  | n+2 => div2 n + 1
def csf (n : Nat) := if n % 2 = 0 then div2 n else 3*n+1

-- (** Next, we look at what happens when we repeatedly apply [csf] to
--     some given starting number.  For example, [csf 12] is [6], and
--     [csf 6] is [3], so by repeatedly applying [csf] we get the
--     sequence [12, 6, 3, 10, 5, 16, 8, 4, 2, 1].
-- 주어진 시작값에 [csf]를 반복해서 적용해 보자. 예를 들어 [csf 12]는 [6]이고 [csf 6]은 [3]이다.
-- 같은 과정을 계속하면 수열 [12, 6, 3, 10, 5, 16, 8, 4, 2, 1]을 얻는다.
--
--     Similarly, if we start with [19], we get the longer sequence [19,
--     58, 29, 88, 44, 22, 11, 34, 17, 52, 26, 13, 40, 20, 10, 5, 16, 8,
--     4, 2, 1].
-- [19]에서 시작하면 조금 더 긴 수열
-- [19, 58, 29, 88, 44, 22, 11, 34, 17, 52, 26, 13, 40, 20, 10, 5, 16, 8, 4, 2, 1]을 얻는다.
--
--     Both of these sequences eventually reach [1].  The question posed
--     by Collatz was: Is the sequence starting from _any_ positive
--     natural number guaranteed to reach [1] eventually? *)
-- 두 수열 모두 결국 [1]에 도달한다. 콜라츠의 질문은 이것이다. _어떤_ 양의 자연수에서 시작하든
-- 수열이 결국 [1]에 도달할까?
--
-- (** To formalize this question in Rocq, we might try to define a
--     recursive _function_ that calculates the total number of steps
--     that it takes for such a sequence to reach [1]. *)
-- 이 질문을 Rocq에서 형식화하려면 수열이 [1]에 도달할 때까지 걸리는 단계 수를 계산하는 재귀
-- _함수_부터 정의해 볼 수 있다.
--
-- Fail Fixpoint reaches1_in (n : nat) : nat :=
--   if n =? 1 then 0
--   else 1 + reaches1_in (csf n).
--

-- Lean도 재귀 호출마다 인자가 작아진다는 증거를 요구한다. 3에서는 다음 값이 10이다.
/-- fail to show termination -/
#guard_msgs (substring := true) in
example : Nat :=
  let rec reaches1In (n : Nat) : Nat :=
      if n = 1 then 0 else 1 + reaches1In (csf n)
  reaches1In 12

-- (** You can write this definition in a standard programming language.
--     This definition is, however, rejected by Rocq's termination
--     checker, since the argument to the recursive call, [csf n], is not
--     "obviously smaller" than [n].
-- 일반적인 프로그래밍 언어라면 이 정의를 작성할 수 있다. 하지만 Rocq의 종료 검사기는 이를
-- 거부한다. 재귀 호출의 인자 [csf n]이 [n]보다 작다는 것이 자명하지 않기 때문이다.
--
--     Indeed, this isn't just a pointless limitation: functions in Rocq
--     are required to be total, to ensure logical consistency.
-- 이 제약에는 이유가 있다. 논리적 일관성을 보장하려면 Rocq의 함수는 정의역의 모든 입력에 대해
-- 결과를 내는 전함수여야 한다.
--
--     Moreover, we can't fix it by devising a more clever termination
--     checker: deciding whether this particular function is total
--     would be equivalent to settling the Collatz conjecture! *)
-- 종료 검사기를 더 영리하게 만든다고 해결될 문제도 아니다. 이 함수가 양의 자연수 전체에서
-- 종료하는지 판정하는 일은 콜라츠 추측을 해결하는 것과 같기 때문이다.
--
-- (** Another idea could be to express the concept of "eventually
--     reaches [1] in the Collatz sequence" as an _recursively defined
--     property_ of numbers [Collatz_holds_for : nat -> Prop]. *)
-- 다른 방법으로 “콜라츠 수열이 결국 [1]에 도달한다”라는 조건을 수에 대한 _재귀적 성질_
-- [Collatz_holds_for : nat -> Prop]로 나타내 볼 수도 있다.
--
-- Fail Fixpoint Collatz_holds_for (n : nat) : Prop :=
--   match n with
--   | 0 => False
--   | 1 => True
--   | _ => if even n then Collatz_holds_for (div2 n)
--                    else Collatz_holds_for ((3 * n) + 1)
--   end.
--

/-- fail to show termination -/
#guard_msgs (substring := true) in
example : Prop :=
  let rec holds (n : Nat) : Prop :=
      match n with
      | 0 => False
      | 1 => True
      | k+2 => if (k+2) % 2 = 0 then holds (div2 (k+2)) else holds (3*(k+2)+1)
  holds 12

-- (** This recursive function is also rejected by the termination
--     checker, since, while we could in principle convince Rocq that
--     [div2 n] is smaller than [n], we certainly can't convince it that
--     [(3 * n) + 1] is smaller than [n]! *)
-- 이 재귀 함수도 종료 검사기가 거부한다. [div2 n]이 [n]보다 작다는 사실은 조건에 따라 Rocq에
-- 증명할 수 있지만, [(3 * n) + 1]이 [n]보다 작다는 사실은 증명할 수 없다.
--
-- (** Fortunately, there is another way to do it: We can express the
--     concept "reaches [1] eventually in the Collatz sequence" as an
--     _inductively defined property_ of numbers. Intuitively, this
--     property is defined by a set of rules:
-- 다행히 다른 방법이 있다. “콜라츠 수열이 결국 [1]에 도달한다”를 수에 대한 _귀납적 성질_로
-- 표현하는 것이다. 직관적으로 이 성질은 다음 규칙들로 정의한다.
--
--                   ------------------- (Chf_one)
--                   Collatz_holds_for 1
--
--      even n = true      Collatz_holds_for (div2 n)
--      --------------------------------------------- (Chf_even)
--                      Collatz_holds_for n
--
--      even n = false    Collatz_holds_for ((3 * n) + 1)
--      ------------------------------------------------- (Chf_odd)
--                     Collatz_holds_for n
--
--     So there are three ways to prove that a number [n] eventually
--     reaches 1 in the Collatz sequence:
-- 수 [n]에서 시작한 콜라츠 수열이 결국 1에 도달한다는 사실은 세 가지 방법으로 증명할 수 있다.
--         - [n] is 1;
-- - [n]이 1이다.
--         - [n] is even and [div2 n] eventually reaches 1;
-- - [n]이 짝수이고 [div2 n]에서 시작하면 결국 1에 도달한다.
--         - [n] is odd and [(3 * n) + 1] eventually reaches 1.
-- - [n]이 홀수이고 [(3 * n) + 1]에서 시작하면 결국 1에 도달한다.
-- *)
-- (** We can prove that a number reaches 1 by constructing a (finite)
--     derivation using these rules. For instance, here is the derivation
--     proving that 12 reaches 1 (where we left out the evenness/oddness
--     premises):
-- 이 규칙들로 유한한 유도를 구성하면 어떤 수가 1에 도달함을 증명할 수 있다. 예를 들어 다음은
-- 12에서 시작해 1에 도달한다는 증명이다. 각 단계의 짝수·홀수 전제는 생략했다.
--
--                     -------------------- (Chf_one)
--                     Collatz_holds_for 1
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 2
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 4
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 8
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 16
--                     -------------------- (Chf_odd)
--                     Collatz_holds_for 5
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 10
--                     -------------------- (Chf_odd)
--                     Collatz_holds_for 3
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 6
--                     -------------------- (Chf_even)
--                     Collatz_holds_for 12
-- *)
--
-- (** Formally in Rocq, the [Collatz_holds_for] property is
--     _inductively defined_: *)
-- Rocq에서는 [Collatz_holds_for]를 다음과 같이 _귀납적으로 정의_한다.
--
-- Inductive Collatz_holds_for : nat -> Prop :=
--   | Chf_one : Collatz_holds_for 1
--   | Chf_even (n : nat) : even n = true ->
--                          Collatz_holds_for (div2 n) ->
--                          Collatz_holds_for n
--   | Chf_odd (n : nat) :  even n = false ->
--                          Collatz_holds_for ((3 * n) + 1) ->
--                          Collatz_holds_for n.
--

inductive CollatzHoldsFor : Nat → Prop where
  | one : CollatzHoldsFor 1
  | even : n % 2 = 0 → CollatzHoldsFor (div2 n) → CollatzHoldsFor n
  | odd : n % 2 ≠ 0 → CollatzHoldsFor (3*n+1) → CollatzHoldsFor n

-- (** What we've done here is to use Rocq's [Inductive] definition
--     mechanism to characterize the property "Collatz holds for..." by
--     stating three different ways in which it can hold: (1) Collatz
--     holds for [1], (2) if Collatz holds for [div2 n] and [n] is even
--     then Collatz holds for [n], and (3) if Collatz holds for [(3 * n)
--     + 1] and [n] is odd then Collatz holds for [n]. This Rocq definition
--     directly corresponds to the three rules we wrote informally above. *)
-- Rocq의 [Inductive]를 이용해 어떤 수에서 콜라츠 수열이 1에 도달한다는 성질을 세 가지 규칙으로
-- 정의했다. (1) [1]에서는 성립한다. (2) [div2 n]에서 성립하고 [n]이 짝수이면 [n]에서도 성립한다.
-- (3) [(3 * n) + 1]에서 성립하고 [n]이 홀수이면 [n]에서도 성립한다. 이 Rocq 정의는 앞서
-- 비형식적으로 적은 세 규칙과 그대로 대응한다.
--
-- (** For particular numbers, we can now prove that the Collatz sequence
--     reaches [1] (we'll look more closely at how it works a bit later
--     in the chapter): *)
-- 이제 구체적인 수 하나에 대해 콜라츠 수열이 [1]에 도달함을 증명할 수 있다. 이 증명이 작동하는
-- 원리는 이 장의 뒤에서 더 자세히 살펴본다.
--
-- Example Collatz_holds_for_12 : Collatz_holds_for 12.
-- Proof.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_odd. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_odd. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_even. reflexivity. simpl.
--   apply Chf_one.
-- Qed.
--
-- (** The Collatz conjecture then states that the sequence beginning
--     from _any_ positive number reaches [1]: *)
-- 콜라츠 추측은 _모든_ 양의 수에서 시작한 수열이 결국 [1]에 도달한다는 명제다.
--
-- Conjecture collatz : forall n, n <> 0 -> Collatz_holds_for n.
--

theorem Collatz_holds_for_12 : CollatzHoldsFor 12 := by
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.odd (by decide)
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.odd (by decide)
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  exact .one


def collatz : Prop := ∀ n, n ≠ 0 → CollatzHoldsFor n

-- (** If you succeed in proving this conjecture, you've got a bright
--     future as a number theorist!  But don't spend too long on it --
--     it's been open since 1937. *)
-- 이 추측을 증명한다면 정수론자로서 앞날이 밝을 것이다! 다만 너무 오래 매달리지는 말자. 1937년부터
-- 풀리지 않은 문제다.
--
-- (* ================================================================= *)
-- (** ** Example: Binary relation for comparing numbers *)
-- ** 예: 수의 크기를 비교하는 이항 관계
--
-- (** A binary _relation_ on a set [X] has Rocq type [X -> X -> Prop].
--     This is a family of propositions parameterized by two elements of
--     [X] -- i.e., a proposition about pairs of elements of [X]. *)
-- 집합 [X] 위의 이항 _관계_는 Rocq에서 [X -> X -> Prop] 타입을 갖는다. [X]의 원소 두 개를
-- 매개변수로 받는 명제족, 곧 [X]의 원소 쌍에 대한 명제다.
--
-- (** For example, one familiar binary relation on [nat] is [le : nat ->
--     nat -> Prop], the less-than-or-equal-to relation, which can be
--     inductively defined by the following two rules: *)
-- [nat]에서 익숙한 이항 관계로 ‘작거나 같다’를 뜻하는 [le : nat -> nat -> Prop]이 있다. 이 관계는
-- 다음 두 규칙으로 귀납적으로 정의할 수 있다.
--
-- (**
--
--                            ------ (le_n)
--                            le n n
--
--                            le n m
--                          ---------- (le_S)
--                          le n (S m)
-- *)
-- (** These rules say that there are two ways to show that a
--     number is less than or equal to another: either observe that they
--     are the same number, or, if the second has the form [S m], give
--     evidence that the first is less than or equal to [m]. *)
-- 두 규칙을 풀어 읽으면 다음과 같다. 한 수가 다른 수보다 작거나 같음을 보이려면 두 수가 같음을
-- 보이면 된다. 또는 두 번째 수가 [S m] 꼴일 때 첫 번째 수가 [m]보다 작거나 같다는 증거를 주어도
-- 된다.
--
-- (** This corresponds to the following inductive definition in Rocq: *)
-- 이를 Rocq의 귀납적 정의로 옮기면 다음과 같다.
--
-- Module LePlayground.
--
-- Inductive le : nat -> nat -> Prop :=
--   | le_n (n : nat)   : le n n
--   | le_S (n m : nat) : le n m -> le n (S m).
--
-- Notation "n <= m" := (le n m) (at level 70).
--
-- (** This definition is a bit simpler and more elegant than the Boolean function
--     [leb] we defined in [Basics]. As usual, [le] and [leb] are
--     equivalent, and there is an exercise about that later. *)
-- 이 정의는 [Basics]에서 작성한 불리언 함수 [leb]보다 조금 더 간단하고 간결하다. 예상대로 [le]와
-- [leb]는 같은 관계를 나타낸다. 뒤에서 연습문제로 확인한다.
--
-- Example le_3_5 : 3 <= 5.
-- Proof.
--   apply le_S. apply le_S. apply le_n. Qed.
--
-- End LePlayground.

inductive Le : Nat → Nat → Prop where
  | refl (n : Nat) : Le n n
  | step : Le n m → Le n (m+1)
theorem le_3_5 : Le 3 5 := .step (.step (.refl 3))

--
-- (* ================================================================= *)
-- (** ** Example: Transitive Closure *)
-- ** 예: 추이 폐쇄
--
-- (** Another example: The _transitive closure_ of a relation [R] is the smallest
--     relation that contains [R] and that is transitive. This can be defined by
--     the following two rules:
-- 또 다른 예로 관계 [R]의 _추이 폐쇄_는 [R]을 포함하면서 추이성을 갖는 가장 작은 관계다. 다음 두
-- 규칙으로 정의할 수 있다.
--
--                      R x y
--                 ---------------- (t_step)
--                 clos_trans R x y
--
--        clos_trans R x y    clos_trans R y z
--        ------------------------------------ (t_trans)
--                 clos_trans R x z
--
--     In Rocq this looks as follows:
-- Rocq로 쓰면 다음과 같다.
-- *)
--
-- Inductive clos_trans {X: Type} (R: X->X->Prop) : X->X->Prop :=
--   | t_step (x y : X) :
--       R x y ->
--       clos_trans R x y
--   | t_trans (x y z : X) :
--       clos_trans R x y ->
--       clos_trans R y z ->
--       clos_trans R x z.

inductive ClosTrans (R : α → α → Prop) : α → α → Prop where
  | single : R x y → ClosTrans R x y
  | trans : ClosTrans R x y → ClosTrans R y z → ClosTrans R x z

--
-- (** For example, suppose we define a "parent of" relation on a group
--     of people... *)
-- 예를 들어 몇 사람 사이에 ‘…의 부모다’라는 관계를 정의한다고 하자.
--
-- Inductive Person : Type := Sage | Cleo | Ridley | Moss.
--
-- Inductive parent_of : Person -> Person -> Prop :=
--   po_SC : parent_of Sage Cleo
-- | po_SR : parent_of Sage Ridley
-- | po_CM : parent_of Cleo Moss.
--
-- (** In this example, [Sage] is a parent of both [Cleo] and
--     [Ridley]; and [Cleo] is a parent of [Moss]. *)
-- 이 예에서 [Sage]는 [Cleo]와 [Ridley]의 부모이고 [Cleo]는 [Moss]의 부모다.
--
-- (** The [parent_of] relation is not transitive, but we can define
--    an "ancestor of" relation as its transitive closure: *)
-- [parent_of] 자체에는 추이성이 없지만, 그 추이 폐쇄로 ‘…의 조상이다’라는 관계를 정의할 수 있다.
--
-- Definition ancestor_of : Person -> Person -> Prop :=
--   clos_trans parent_of.
--

inductive Person where | sage | cleo | ridley | moss
inductive ParentOf : Person → Person → Prop where
  | sc : ParentOf .sage .cleo
  | sr : ParentOf .sage .ridley
  | cm : ParentOf .cleo .moss
abbrev AncestorOf := ClosTrans ParentOf

-- (** Here is a derivation showing that Sage is an ancestor of Moss:
-- 다음은 Sage가 Moss의 조상임을 보이는 유도다.
--
--  -------------------(po_SC)     -------------------(po_CM)
--  parent_of Sage Cleo            parent_of Cleo Moss
-- ---------------------(t_step)  ---------------------(t_step)
-- ancestor_of Sage Cleo          ancestor_of Cleo Moss
-- ----------------------------------------------------(t_trans)
--                 ancestor_of Sage Moss
-- *)
--
-- Example ancestor_of_ex : ancestor_of Sage Moss.
-- Proof.
--   unfold ancestor_of. apply t_trans with Cleo.
--   - apply t_step. apply po_SC.
--   - apply t_step. apply po_CM. Qed.
--
-- (** Computing the transitive closure can be undecidable even for
--     a relation R that is decidable (e.g., the [cms] relation below), so in
--     general we can't expect to define transitive closure as a boolean
--     function. Fortunately, Rocq allows us to define transitive closure
--     as an inductive relation.
-- 관계 R을 판정할 수 있어도 그 추이 폐쇄까지 판정할 수 있다는 보장은 없다. 아래의 [cms]가 한 예다.
-- 따라서 일반적으로 추이 폐쇄를 불리언 함수로 정의하기는 어렵다. Rocq에서는 이를 귀납적 관계로
-- 정의할 수 있다.
--
--     The transitive closure of a binary relation cannot, in general, be
--     expressed in first-order logic. The logic of Rocq is, however, much
--     more powerful, and can easily define such inductive relations. *)
-- 일반적으로 이항 관계의 추이 폐쇄는 일차 논리로 표현할 수 없다. Rocq의 논리는 표현력이 훨씬 강해
-- 이런 귀납적 관계도 쉽게 정의할 수 있다.

theorem ancestor_of_ex : AncestorOf .sage .moss := .trans (.single .sc) (.single .cm)

--
-- (* ================================================================= *)
-- (** ** Example: Reflexive and Transitive Closure *)
-- ** 예: 반사 추이 폐쇄
--
-- (** As another example, the _reflexive and transitive closure_
--     of a relation [R] is the
--     smallest relation that contains [R] and that is reflexive and
--     transitive. This can be defined by the following three rules
--     (where we added a reflexivity rule to [clos_trans]):
-- 관계 [R]의 _반사 추이 폐쇄_는 [R]을 포함하면서 반사성과 추이성을 갖는 가장 작은 관계다.
-- [clos_trans]에 반사성 규칙을 더한 다음 세 규칙으로 정의한다.
--
--                         R x y
--                 --------------------- (rt_step)
--                 clos_refl_trans R x y
--
--                 --------------------- (rt_refl)
--                 clos_refl_trans R x x
--
--      clos_refl_trans R x y    clos_refl_trans R y z
--      ---------------------------------------------- (rt_trans)
--                 clos_refl_trans R x z
-- *)
--
-- Inductive clos_refl_trans {X: Type} (R: X->X->Prop) : X->X->Prop :=
--   | rt_step (x y : X) :
--       R x y ->
--       clos_refl_trans R x y
--   | rt_refl (x : X) :
--       clos_refl_trans R x x
--   | rt_trans (x y z : X) :
--       clos_refl_trans R x y ->
--       clos_refl_trans R y z ->
--       clos_refl_trans R x z.
--
-- (** For instance, this enables an equivalent definition of the Collatz
--     conjecture.  First we define a binary relation corresponding to
--     the "Collatz step function" [csf]: *)
-- 이 관계를 쓰면 콜라츠 추측을 동치인 다른 방식으로 정의할 수 있다. 먼저 콜라츠 한 단계 함수 [csf]에
-- 대응하는 이항 관계를 정의한다.
--
-- Definition cs (n m : nat) : Prop := csf n = m.
--
-- (** This Collatz step relation can be used in conjunction with the
--     reflexive and transitive closure operation to define a _Collatz
--     multi-step_ ([cms]) relation, expressing that a number [n]
--     reaches another number [m] in zero or more Collatz steps: *)
-- 이 한 단계 관계에 반사 추이 폐쇄를 취하면 _콜라츠 여러 단계_ 관계 [cms]를 얻는다. 수 [n]에
-- 콜라츠 단계를 0번 이상 적용해 다른 수 [m]에 도달할 수 있음을 나타낸다.
--
-- Definition cms n m := clos_refl_trans cs n m.
-- Conjecture collatz' : forall n, n <> 0 -> cms n 1.

inductive ClosReflTrans (R : α → α → Prop) : α → α → Prop where
  | refl (x) : ClosReflTrans R x x
  | single : R x y → ClosReflTrans R x y
  | trans : ClosReflTrans R x y → ClosReflTrans R y z → ClosReflTrans R x z
def cs (n m : Nat) := csf n = m
abbrev cms := ClosReflTrans cs

--

def collatz' : Prop := ∀ n, n ≠ 0 → cms n 1

-- (** This [cms] relation defined in terms of
--     [clos_refl_trans] allows for more interesting derivations than the
--     linear ones of the directly-defined [Collatz_holds_for] relation:
-- [clos_refl_trans]로 정의한 [cms]에서는 [Collatz_holds_for]를 직접 정의했을 때처럼 일렬로
-- 이어지는 유도 외에도 다음과 같은 유도를 구성할 수 있다.
--
-- csf 16 = 8         csf 8 = 4         csf 4 = 2         csf 2 = 1
-- --------(rt_step)  -------(rt_step)  -------(rt_step)  -------(rt_step)
-- cms 16 8           cms 8 4           cms 4 2           cms 2 1
-- -------------------------(rt_trans)  ------------------------(rt_trans)
--         cms 16 4                              cms 4 1
--         ---------------------------------------------(rt_trans)
--                            cms 16 1
-- *)
--
-- (** **** Exercise: 1 star, standard, optional (clos_refl_trans_sym)
-- **** 연습문제: 별 1개, 표준, 선택 (clos_refl_trans_sym)
--
--     How would you modify the [clos_refl_trans] definition above so as
--     to define the reflexive, symmetric, and transitive closure? *)
-- 반사성, 대칭성, 추이성을 모두 갖는 폐쇄를 정의하려면 위의 [clos_refl_trans]를 어떻게 바꾸면
-- 될까?
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ================================================================= *)
-- (** ** Example: Permutations *)
-- ** 예: 순열
--
-- (** The familiar mathematical concept of _permutation_ also has an
--     elegant formulation as an inductive relation.  For simplicity,
--     let's focus on permutations of lists with exactly three
--     elements.
-- 수학에서 익숙한 _순열_도 귀납적 관계로 간결하게 표현할 수 있다. 여기서는 간단히 원소가 정확히 세
-- 개인 리스트의 순열만 살펴보자.
--
--     We can define such permulations by the following rules:
-- 이런 순열은 다음 규칙으로 정의할 수 있다.
--
--                --------------------- (perm3_swap12)
--                Perm3 [a;b;c] [b;a;c]
--
--                --------------------- (perm3_swap23)
--                Perm3 [a;b;c] [a;c;b]
--
--             Perm3 l1 l2       Perm3 l2 l3
--             ----------------------------- (perm3_trans)
--                      Perm3 l1 l3
--
--     For instance we can derive [Perm3 [1;2;3] [3;2;1]] as follows:
-- 예를 들어 [Perm3 [1;2;3] [3;2;1]]은 다음과 같이 유도한다.
--
--     --------(perm_swap12)  ---------------------(perm_swap23)
--     Perm3 [1;2;3] [2;1;3]  Perm3 [2;1;3] [2;3;1]
--     ------------------------------(perm_trans)  ------------(perm_swap12)
--         Perm3 [1;2;3] [2;3;1]                   Perm [2;3;1] [3;2;1]
--         -----------------------------------------------------(perm_trans)
--                           Perm3 [1;2;3] [3;2;1]
-- *)
--
-- (** This definition says:
-- 이 정의의 뜻은 다음과 같다.
--       - If [l2] can be obtained from [l1] by swapping the first and
--         second elements, then [l2] is a permutation of [l1].
-- - [l1]의 첫 번째 원소와 두 번째 원소를 바꿔 [l2]를 얻을 수 있으면 [l2]는 [l1]의 순열이다.
--       - If [l2] can be obtained from [l1] by swapping the second and
--         third elements, then [l2] is a permutation of [l1].
-- - [l1]의 두 번째 원소와 세 번째 원소를 바꿔 [l2]를 얻을 수 있으면 [l2]는 [l1]의 순열이다.
--       - If [l2] is a permutation of [l1] and [l3] is a permutation of
--         [l2], then [l3] is a permutation of [l1]. *)
-- - [l2]가 [l1]의 순열이고 [l3]가 [l2]의 순열이면 [l3]는 [l1]의 순열이다.
--
-- (** In Rocq [Perm3] is given the following inductive definition: *)
-- Rocq에서 [Perm3]의 귀납적 정의는 다음과 같다.
--
-- Inductive Perm3 {X : Type} : list X -> list X -> Prop :=
--   | perm3_swap12 (a b c : X) :
--       Perm3 [a;b;c] [b;a;c]
--   | perm3_swap23 (a b c : X) :
--       Perm3 [a;b;c] [a;c;b]
--   | perm3_trans (l1 l2 l3 : list X) :
--       Perm3 l1 l2 -> Perm3 l2 l3 -> Perm3 l1 l3.
--

inductive Perm3 {α : Type} : List α → List α → Prop where
  | swap12 (a b c) : Perm3 [a,b,c] [b,a,c]
  | swap23 (a b c) : Perm3 [a,b,c] [a,c,b]
  | trans : Perm3 a b → Perm3 b c → Perm3 a c

-- (** **** Exercise: 1 star, standard, optional (perm)
-- **** 연습문제: 별 1개, 표준, 선택 (perm)
--
--     According to this definition, is [[1;2;3]] a permutation of
--     itself? *)
-- 이 정의에 따르면 [[1;2;3]]은 자기 자신의 순열인가?
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ================================================================= *)
-- (** ** Example: Evenness (yet again) *)
-- ** 예: 다시 보는 짝수
--
-- (** We've already seen two ways of stating a proposition that a number
--     [n] is even: We can say
-- 지금까지 수 [n]이 짝수라는 명제를 두 가지 방식으로 표현했다.
--
--       (1) [even n = true] (using the recursive boolean function [even]), or
-- (1) 재귀적인 불리언 함수 [even]을 써서 [even n = true]라고 하거나,
--
--       (2) [exists k, n = double k] (using an existential quantifier). *)
-- (2) 존재 한정자를 써서 [exists k, n = double k]라고 한다.
--
-- (** A third possibility, which we'll use as a simple running example
--     in this chapter, is to say that a number is even if we can
--     _establish_ its evenness from the following two rules:
-- 세 번째 방법은 다음 두 규칙으로 짝수임을 _입증_할 수 있는 수를 짝수로 정의하는 것이다. 이 간단한
-- 예를 장 전체에서 사용한다.
--
--                           ---- (ev_0)
--                           ev 0
--
--                           ev n
--                       ------------ (ev_SS)
--                       ev (S (S n))
-- *)
--
-- (** Intuitively these rules say that:
-- 이 규칙을 말로 풀면 다음과 같다.
--        - The number [0] is even.
-- - 수 [0]은 짝수다.
--        - If [n] is even, then [S (S n)] is even. *)
-- - [n]이 짝수이면 [S (S n)]도 짝수다.
--
-- (** (Defining evenness in this way may seem a bit confusing,
--     since we have already seen two perfectly good ways of doing
--     it. It makes a convenient running example because it is
--     simple and compact, but we will soon return to the more compelling
--     examples above.) *)
-- 이미 잘 작동하는 정의를 두 개나 보았으니 또 정의하는 것이 혼란스러울 수 있다. 하지만 이 정의는
-- 간단하고 짧아서 계속 꺼내 쓰기 좋다. 곧 앞에서 본 더 흥미로운 예들로도 돌아간다.
--
-- (** To illustrate how this new definition of evenness works, let's
--     imagine using it to show that [4] is even:
-- 새 정의로 [4]가 짝수임을 보이는 과정을 생각해 보자.
--
--                            ---- (ev_0)
--                            ev 0
--                        ------------ (ev_SS)
--                        ev (S (S 0))
--                    -------------------- (ev_SS)
--                    ev (S (S (S (S 0))))
-- *)
--
-- (** In words, to show that [4] is even, by rule [ev_SS], it
--    suffices to show that [2] is even. This, in turn, is again
--    guaranteed by rule [ev_SS], as long as we can show that [0] is
--    even. But this last fact follows directly from the [ev_0] rule. *)
-- [ev_SS] 규칙에 따르면 [4]가 짝수임을 보이려면 [2]가 짝수임을 보이면 된다. 다시 [ev_SS]를
-- 적용하면 [0]이 짝수임을 보이는 것으로 충분하다. 마지막 사실은 [ev_0] 규칙에서 바로 따른다.
--
-- (** We can translate the informal definition of evenness from above
--     into a formal [Inductive] declaration, where each "way that a
--     number can be even" corresponds to a separate constructor: *)
-- 이 비형식적 정의를 [Inductive] 선언으로 옮기면 수가 짝수임을 보이는 각 방법이 서로 다른 생성자
-- 하나에 대응한다.
--
-- Inductive ev : nat -> Prop :=
--   | ev_0                       : ev 0
--   | ev_SS (n : nat) (H : ev n) : ev (S (S n)).
--

inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : Ev n → Ev (n+2)

-- (** Such definitions are interestingly different from previous uses of
--     [Inductive] for defining inductive datatypes like [nat] or [list].
--     For one thing, we are defining not a [Type] (like [nat]) or a
--     function yielding a [Type] (like [list]), but rather a function
--     from [nat] to [Prop] -- that is, a property of numbers. But what
--     is really new is that, because the [nat] argument of [ev] appears
--     to the _right_ of the colon on the first line, it is allowed to
--     take _different_ values in the types of different constructors:
--     [0] in the type of [ev_0] and [S (S n)] in the type of [ev_SS].
--     Accordingly, the type of each constructor must be specified
--     explicitly (after a colon), and each constructor's type must have
--     the form [ev n] for some natural number [n].
-- 이는 [nat]이나 [list] 같은 귀납 자료형을 정의할 때의 [Inductive] 사용법과 차이가 있다. 이번에
-- 정의하는 것은 [nat] 같은 [Type]이나 [list]처럼 [Type]을 반환하는 함수가 아니라 [nat]에서 [Prop]으로
-- 가는 함수, 곧 수의 성질이다. 특히 [ev]의 [nat] 인자가 첫 줄 콜론의 _오른쪽_에 있으므로
-- 생성자마다 결과 타입에서 이 인자의 값이 _달라질_ 수 있다. [ev_0]에서는 [0]이고 [ev_SS]에서는
-- [S (S n)]이다. 따라서 각 생성자의 타입을 콜론 뒤에 명시해야 하며, 그 결과는 어떤 자연수 [n]에
-- 대한 [ev n] 꼴이어야 한다.
--
--     In contrast, recall the definition of [list]:
-- 비교를 위해 [list]의 정의를 떠올려 보자.
--
--     Inductive list (X:Type) : Type :=
--       | nil
--       | cons (x : X) (l : list X).
--
--     or (equivalently but more explicitly):
-- 같은 정의를 좀 더 명시적으로 쓰면 다음과 같다.
--
--     Inductive list (X:Type) : Type :=
--       | nil                       : list X
--       | cons (x : X) (l : list X) : list X.
--
--    This definition introduces the [X] parameter _globally_, to the
--    _left_ of the colon, forcing the result of [nil] and [cons] to be
--    the same type (i.e., [list X]).  But if we had tried to bring [nat]
--    to the left of the colon in defining [ev], we would have seen an
--    error: *)
-- 이 정의에서는 매개변수 [X]를 콜론의 _왼쪽_에 두어 정의 _전체_에 도입한다. 따라서 [nil]과 [cons]의
-- 결과 타입은 모두 같은 [list X]여야 한다. [ev]의 정의에서도 [nat] 인자를 콜론 왼쪽으로 옮기려고
-- 하면 오류가 난다.
--
-- Fail Inductive wrong_ev (n : nat) : Prop :=
--   | wrong_ev_0 : wrong_ev 0
--   | wrong_ev_SS (H: wrong_ev n) : wrong_ev (S (S n)).
-- (* ===> Error: Last occurrence of "[wrong_ev]" must have "[n]" as 1st
--         argument in "[wrong_ev 0]". *)
-- "[wrong_ev 0]"의 첫 번째 인자는 [n]이어야 한다.
--

-- 매개변수 n은 모든 생성자의 결과에서 같은 값이어야 한다.
#guard_msgs (drop error) in
inductive WrongEv (n : Nat) : Prop where
  | zero : WrongEv 0
  | step : WrongEv n → WrongEv (n+2)

-- (** In an [Inductive] definition, an argument to the type constructor
--     on the left of the colon is called a "parameter", whereas an
--     argument on the right is called an "index" or "annotation."
-- [Inductive] 정의에서 타입 생성자가 받는 인자 중 콜론 왼쪽에 있는 것을 ‘매개변수’, 오른쪽에 있는
-- 것을 ‘인덱스’ 또는 ‘주석(annotation)’이라고 한다.
--
--     For example, in [Inductive list (X : Type) := ...], the [X] is a
--     parameter, while in [Inductive ev : nat -> Prop := ...], the
--     unnamed [nat] argument is an index. *)
-- 예를 들어 [Inductive list (X : Type) := ...]의 [X]는 매개변수이고,
-- [Inductive ev : nat -> Prop := ...]에서 이름을 붙이지 않은 [nat] 인자는 인덱스다.
--
-- (** We can think of the inductive definition of [ev] as defining a
--     Rocq property [ev : nat -> Prop], together with two "evidence
--     constructors": *)
-- [ev]의 귀납적 정의는 Rocq의 성질 [ev : nat -> Prop]과 함께 두 개의 ‘증거 생성자’를 정의한다고 볼
-- 수 있다.
--
-- Check ev_0 : ev 0.
-- Check ev_SS : forall (n : nat), ev n -> ev (S (S n)).

#check Ev.zero
#check @Ev.step

--
-- (** Indeed, Rocq also accepts the following equivalent definition of [ev]: *)
-- Rocq는 다음과 같이 동치인 형태로 적은 [ev] 정의도 받아들인다.
--
-- Module EvPlayground.
--
-- Inductive ev : nat -> Prop :=
--   | ev_0  : ev 0
--   | ev_SS : forall (n : nat), ev n -> ev (S (S n)).
--
-- End EvPlayground.

namespace EvPlayground
inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : ∀ n, Ev n → Ev (n+2)
end EvPlayground

--
-- (** These evidence constructors can be thought of as "primitive
--     evidence of evenness", and they can be used later on just like proven
--     theorems.  In particular, we can use Rocq's [apply] tactic with the
--     constructor names to obtain evidence for [ev] of particular
--     numbers... *)
-- 이 두 생성자는 짝수임을 보이는 기본적인 증거로 볼 수 있다. 이미 증명한 정리처럼 사용할 수
-- 있으므로, Rocq의 [apply] 전술에 생성자 이름을 주어 특정 수가 [ev]를 만족한다는 증거를 얻을 수
-- 있다.
--
-- Theorem ev_4 : ev 4.
-- Proof. apply ev_SS. apply ev_SS. apply ev_0. Qed.
--
-- (** ... or we can use function application syntax to combine several
--     constructors: *)
-- 또는 함수 적용 구문으로 생성자를 여러 개 조합해도 된다.
--
-- Theorem ev_4' : ev 4.
-- Proof. apply (ev_SS 2 (ev_SS 0 ev_0)). Qed.
--
-- (** In this way, we can also prove theorems that have hypotheses
--     involving [ev]. *)
-- 같은 방식으로 가정에 [ev]가 들어 있는 정리도 증명할 수 있다.
--
-- Theorem ev_plus4 : forall n, ev n -> ev (4 + n).
-- Proof.
--   intros n. simpl. intros Hn.  apply ev_SS. apply ev_SS. apply Hn.
-- Qed.
--
-- (** **** Exercise: 1 star, standard (ev_double) *)
-- **** 연습문제: 별 1개, 표준 (ev_double)
-- Theorem ev_double : forall n,
--   ev (double n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem ev_4 : Ev 4 := by
  apply Ev.step
  apply Ev.step
  exact Ev.zero

theorem ev_4' : Ev 4 := Ev.step (Ev.step Ev.zero)
theorem ev_plus4 {n : Nat} (h : Ev n) : Ev (4+n) := by
  rw [Nat.add_comm 4 n]
  exact Ev.step (Ev.step h)
theorem ev_double (n : Nat) : Ev (n+n) := by sorry

-- (* ================================================================= *)
-- (** ** Constructing Evidence for Permutations *)
-- ** 순열의 증거 구성하기
--
-- (** Similarly we can apply the evidence constructors to obtain
--     evidence of [Perm3 [1;2;3] [3;2;1]]: *)
-- 마찬가지로 증거 생성자들을 적용해 [Perm3 [1;2;3] [3;2;1]]의 증거를 얻을 수 있다.
--
-- Lemma Perm3_rev : Perm3 [1;2;3] [3;2;1].
-- Proof.
--   apply perm3_trans with (l2:=[2;3;1]).
--   - apply perm3_trans with (l2:=[2;1;3]).
--     + apply perm3_swap12.
--     + apply perm3_swap23.
--   - apply perm3_swap12.
-- Qed.
--
-- (** And again we can equivalently use function application syntax to
--     combine several constructors. (Note that the Rocq type checker can
--     infer not only types, but also nats and lists, when they are clear
--     from the context.) *)
-- 여기서도 함수 적용 구문으로 생성자들을 조합해 같은 증명을 작성할 수 있다. Rocq의 타입 검사기는
-- 문맥으로부터 타입뿐 아니라 자연수와 리스트까지 분명한 경우에는 추론한다.
--
-- Lemma Perm3_rev' : Perm3 [1;2;3] [3;2;1].
-- Proof.
--   apply (perm3_trans _ [2;3;1] _
--           (perm3_trans _ [2;1;3] _
--             (perm3_swap12 _ _ _)
--             (perm3_swap23 _ _ _))
--           (perm3_swap12 _ _ _)).
-- Qed.
--
-- (** So the informal derivation trees we drew above are not too far
--     from what's happening formally.  Formally we're using the evidence
--     constructors to build _evidence trees_, similar to the finite trees we
--     built using the constructors of data types such as nat, list,
--     binary trees, etc. *)
-- 따라서 앞서 비형식적으로 그린 유도 트리는 실제 형식화와 매우 가깝다. 형식적 증명에서는 증거
-- 생성자로 _증거 트리_를 구성한다. 자연수, 리스트, 이진 트리 같은 자료형의 생성자로 유한한 트리를
-- 구성했던 것과 비슷하다.
--
-- (** **** Exercise: 1 star, standard (Perm3) *)
-- **** 연습문제: 별 1개, 표준 (Perm3)
-- Lemma Perm3_ex1 : Perm3 [1;2;3] [2;3;1].
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Lemma Perm3_refl : forall (X : Type) (a b c : X),
--   Perm3 [a;b;c] [a;b;c].
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

theorem Perm3_rev : Perm3 [1,2,3] [3,2,1] :=
  .trans (.swap12 1 2 3) (.trans (.swap23 2 1 3) (.swap12 2 3 1))
theorem Perm3_rev' : Perm3 [1,2,3] [3,2,1] :=
  .trans (.trans (.swap12 1 2 3) (.swap23 2 1 3)) (.swap12 2 3 1)
theorem Perm3_ex1 : Perm3 [1,2,3] [2,3,1] := by sorry
theorem Perm3_refl (a b c : α) : Perm3 [a,b,c] [a,b,c] := by sorry

-- (** * Using Evidence in Proofs *)
-- * 증명에서 증거 사용하기
--
-- (** Besides _constructing_ evidence that numbers are even, we can also
--     _destruct_ such evidence, reasoning about how it could have been
--     built.
-- 수가 짝수라는 증거를 _구성_할 수도 있고, 반대로 증거가 어떻게 만들어졌는지 추론하며 _분해_할
-- 수도 있다.
--
--     Defining [ev] with an [Inductive] declaration tells Rocq not
--     only that the constructors [ev_0] and [ev_SS] are valid ways to
--     build evidence that some number is [ev], but also that these two
--     constructors are the _only_ ways to build evidence that numbers
--     are [ev]. *)
-- [Inductive]로 [ev]를 정의하면 [ev_0]과 [ev_SS]가 어떤 수의 [ev] 증거를 만드는 올바른 방법임을
-- Rocq에 알려 준다. 동시에 이 두 생성자가 증거를 만드는 _유일한_ 방법이라는 점도 알려 준다.
--
-- (** In other words, if someone gives us evidence [E] for the proposition
--     [ev n], then we know that [E] must be one of two things:
-- 따라서 명제 [ev n]의 증거 [E]가 주어지면 다음 두 경우 중 하나임을 안다.
--
--       - [E = ev_0] and [n = O], or
-- - [E = ev_0]이고 [n = O]이다.
--       - [E = ev_SS n' E'] and [n = S (S n')], where [E'] is
--         evidence for [ev n']. *)
-- - [E = ev_SS n' E']이고 [n = S (S n')]이며, [E']는 [ev n']의 증거다.
--
-- (** This suggests that it should be possible to analyze a
--     hypothesis of the form [ev n] much as we do inductively defined
--     data structures; in particular, it should be possible to argue either by
--     _case analysis_ or by _induction_ on such evidence.  Let's look at a
--     few examples to see what this means in practice. *)
-- 따라서 귀납적으로 정의한 자료 구조처럼 [ev n] 꼴의 가정도 분석할 수 있을 것이다. 특히 증거
-- 자체에 대한 _경우 분석_이나 _귀납법_을 사용할 수 있다. 몇 가지 예에서 실제로 어떻게 쓰이는지
-- 살펴보자.
--
-- (* ================================================================= *)
-- (** ** Destructing and Inverting Evidence *)
-- ** 증거 분해와 역전
--
-- (** Suppose we are proving some fact involving a number [n], and
--     we are given [ev n] as a hypothesis.  We already know how to
--     perform case analysis on [n] using [destruct] or [induction],
--     generating separate subgoals for the case where [n = O] and the
--     case where [n = S n'] for some [n'].  But for some proofs we may
--     instead want to analyze the evidence for [ev n] _directly_.
-- 수 [n]에 관한 사실을 증명하면서 [ev n]을 가정으로 받았다고 하자. [destruct]나 [induction]으로
-- [n] 자체를 분석하는 방법은 이미 안다. 그러면 [n = O]인 경우와 어떤 [n']에 대해 [n = S n']인
-- 경우로 하위 목표가 나뉜다. 하지만 어떤 증명에서는 [ev n]의 증거를 _직접_ 분석하는 편이 낫다.
--
--     As a tool for such proofs, we can formalize the intuitive
--     characterization that we gave above for evidence of [ev n], using
--     [destruct]. *)
-- 앞에서 직관적으로 설명한 [ev n] 증거의 형태를 [destruct]를 이용해 형식화하면 이런 증명의 도구로
-- 쓸 수 있다.
--
-- Lemma ev_inversion : forall (n : nat),
--     ev n ->
--     (n = 0) \/ (exists n', n = S (S n') /\ ev n').
-- Proof.
--   intros n E.  destruct E as [ | n' E'] eqn:EE.
--   - (* E = ev_0 : ev 0 *)
--     left. reflexivity.
--   - (* E = ev_SS n' E' : ev (S (S n')) *)
--     right. exists n'. split. reflexivity. apply E'.
-- Qed.
--

theorem ev_inversion {n : Nat} (h : Ev n) : n = 0 ∨ ∃ k, n = k+2 ∧ Ev k := by
  cases h with
  | zero => exact .inl rfl
  | step hk => exact .inr ⟨_,rfl,hk⟩

-- (** Facts like this are often called "inversion lemmas" because they
--     allow us to "invert" some given information to reason about all
--     the different ways it could have been derived.
-- 이런 사실을 흔히 ‘역전 보조정리’라고 한다. 주어진 정보를 거꾸로 따라가서 그 정보를 유도할 수
-- 있었던 모든 경우를 알아내기 때문이다.
--
--     Here there are two ways to prove [ev n], and the inversion
--     lemma makes this explicit. *)
-- 여기서는 [ev n]을 증명할 수 있는 방법이 두 가지라는 사실을 역전 보조정리가 명시적으로 드러낸다.
--
-- (** **** Exercise: 1 star, standard (le_inversion)
-- **** 연습문제: 별 1개, 표준 (le_inversion)
--
--     Let's prove a similar inversion lemma for [le]. *)
-- [le]에 대해서도 비슷한 역전 보조정리를 증명해 보자.
-- Lemma le_inversion : forall (n m : nat),
--   le n m ->
--   (n = m) \/ (exists m', m = S m' /\ le n m').
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** We can use the inversion lemma that we proved above to help
--     structure proofs: *)
-- 앞에서 증명한 역전 보조정리를 활용해 증명을 다음과 같이 구성할 수 있다.
--
-- Theorem evSS_ev : forall n, ev (S (S n)) -> ev n.

theorem le_inversion {n m : Nat} (h : Le n m) : n = m ∨ ∃ k, m = k+1 ∧ Le n k := by sorry

-- Proof.
--   intros n E. apply ev_inversion in E. destruct E as [H0|H1].
--   - discriminate H0.
--   - destruct H1 as [n' [Hnn' E']]. injection Hnn' as Hnn'.
--     rewrite Hnn'. apply E'.
-- Qed.
--
-- (** Note how the inversion lemma produces two subgoals, which
--     correspond to the two ways of proving [ev].  The first subgoal is
--     a contradiction that is discharged with [discriminate].  The
--     second subgoal makes use of [injection] and [rewrite].
-- 역전 보조정리를 적용하면 [ev]를 증명하는 두 방법에 대응해 하위 목표가 두 개 생긴다. 첫 번째
-- 목표는 모순이므로 [discriminate]로 닫는다. 두 번째 목표에는 [injection]과 [rewrite]를 사용한다.
--
--     Rocq provides a handy tactic called [inversion] that factors out
--     this common pattern, saving us the trouble of explicitly stating
--     and proving an inversion lemma for every [Inductive] definition we
--     make.
-- Rocq의 [inversion] 전술은 이처럼 자주 반복되는 패턴을 처리한다. 따라서 [Inductive] 정의마다 직접
-- 역전 보조정리를 서술하고 증명할 필요가 없다.
--
--     Here, the [inversion] tactic can detect (1) that the first case,
--     where [n = 0], does not apply and (2) that the [n'] that appears
--     in the [ev_SS] case must be the same as [n].  It includes an
--     "[as]" annotation similar to [destruct], allowing us to assign
--     names rather than have Rocq choose them. *)
-- 여기서 [inversion]은 (1) [n = 0]인 첫 번째 경우가 적용되지 않고 (2) [ev_SS]의 경우에 등장하는
-- [n']가 [n]과 같아야 한다는 점을 알아낸다. [destruct]처럼 [as] 표기를 쓸 수 있으므로 Rocq가
-- 이름을 고르게 두지 않고 직접 이름을 지정할 수도 있다.
--
-- Theorem evSS_ev' : forall n,
--   ev (S (S n)) -> ev n.
-- Proof.
--   intros n E.  inversion E as [| n' E' Hnn'].
--   (* We are in the [E = ev_SS n' E'] case now. *)
-- 지금은 [E = ev_SS n' E']인 경우다.
--   apply E'.
-- Qed.
--
-- (** The [inversion] tactic can apply the principle of explosion to
--     "obviously contradictory" hypotheses involving inductively defined
--     properties, something that takes a bit more work using our
--     inversion lemma. Compare: *)
-- [inversion]은 귀납적으로 정의한 성질에 관한 가정이 명백히 모순이면 폭발 원리를 적용할 수 있다.
-- 직접 증명한 역전 보조정리로 같은 일을 하려면 몇 단계가 더 필요하다. 두 증명을 비교해 보자.
--
-- Theorem one_not_even : ~ ev 1.
-- Proof.
--   intros H. apply ev_inversion in H.  destruct H as [ | [m [Hm _]]].
--   - discriminate H.
--   - discriminate Hm.
-- Qed.
--
-- Theorem one_not_even' : ~ ev 1.
-- Proof. intros H. inversion H. Qed.
--
-- (** **** Exercise: 1 star, standard (inversion_practice)
-- **** 연습문제: 별 1개, 표준 (inversion_practice)
--
--     Prove the following result using [inversion].  (For extra
--     practice, you can also prove it using the inversion lemma.) *)
-- [inversion]으로 다음 결과를 증명하라. 더 연습하고 싶다면 역전 보조정리로도 증명해 보라.

theorem evSS_ev (n : Nat) (h : Ev (n+2)) : Ev n := by
  rcases ev_inversion h with he | ⟨k, he, hk⟩
  · omega
  · have heq : n = k := by omega
    exact heq.symm ▸ hk

theorem evSS_ev' (n : Nat) (h : Ev (n+2)) : Ev n := by
  cases h with | step hk => exact hk

theorem one_not_even (h : Ev 1) : False := by
  rcases ev_inversion h with he | ⟨k, he, _⟩ <;> omega

theorem one_not_even' : ¬ Ev 1 := fun h => nomatch h

--
-- Theorem SSSSev__even : forall n,
--   ev (S (S (S (S n)))) -> ev n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (ev5_nonsense)
-- **** 연습문제: 별 1개, 표준 (ev5_nonsense)
--
--     Prove the following result using [inversion]. *)
-- [inversion]으로 다음 결과를 증명하라.
--
-- Theorem ev5_nonsense :
--   ev 5 -> 2 + 2 = 9.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The [inversion] tactic does quite a bit of work. For
--     example, when applied to an equality assumption, it does the work
--     of both [discriminate] and [injection]. In addition, it carries
--     out the [intros] and [rewrite]s that are typically necessary in
--     the case of [injection]. It can also be applied to analyze
--     evidence for arbitrary inductively defined propositions, not just
--     equality.  As examples, we'll use it to re-prove some theorems
--     from chapter [Tactics].  (Here we are being a bit lazy by
--     omitting the [as] clause from [inversion], thereby asking Rocq to
--     choose names for the variables and hypotheses that it introduces.) *)
-- [inversion]은 여러 단계를 한꺼번에 처리한다. 등식 가정에 적용하면 [discriminate]와 [injection]의
-- 역할을 하고, [injection] 뒤에 흔히 필요한 [intros]와 [rewrite]도 수행한다. 등식 외에 임의의 귀납
-- 명제에 대한 증거도 분석할 수 있다. 예를 들어 [Tactics] 장의 정리 몇 개를 다시 증명해 보자.
-- 여기서는 간단히 [inversion]의 [as] 절을 생략해 새 변수와 가정의 이름은 Rocq가 선택하게 한다.
--
-- Theorem inversion_ex1 : forall (n m o : nat),
--   [n; m] = [o; o] -> [n] = [m].
-- Proof.
--   intros n m o H. inversion H. reflexivity. Qed.
--
-- Theorem inversion_ex2 : forall (n : nat),
--   S n = O -> 2 + 2 = 5.
-- Proof.
--   intros n contra. inversion contra. Qed.

theorem SSSSev__even (n : Nat) : Ev (n+4) → Ev n := by sorry
theorem ev5_nonsense : Ev 5 → 2+2=9 := by sorry
theorem inversion_ex1 (n m o : Nat) (h : [n,m] = [o,o]) : [n] = [m] := by
  simp at h
  simp [h.1, h.2]
theorem inversion_ex2 (n : Nat) (h : n+1 = 0) : 2+2=5 := by omega

--
-- (** Here's how [inversion] works in general.
-- 일반적으로 [inversion]은 다음과 같이 작동한다.
--       - Suppose the name [H] refers to an assumption [P] in the
--         current context, where [P] has been defined by an [Inductive]
--         declaration.
-- - 현재 문맥의 가정 [P]에 [H]라는 이름이 붙어 있고 [P]는 [Inductive] 선언으로 정의되었다고 하자.
--       - Then, for each of the constructors of [P], [inversion H]
--         generates a subgoal in which [H] has been replaced by the
--         specific conditions under which this constructor could have
--         been used to prove [P].
-- - [inversion H]는 [P]의 각 생성자에 대해 하위 목표를 만든다. 각 목표에서 [H] 대신 그 생성자로
-- [P]를 증명할 수 있었던 구체적인 조건들이 주어진다.
--       - Some of these subgoals will be self-contradictory; [inversion]
--         throws these away.
-- - 그 자체로 모순인 하위 목표는 [inversion]이 제거한다.
--       - The ones that are left represent the cases that must be proved
--         to establish the original goal.  For those, [inversion] adds
--         to the proof context all equations that must hold of the
--         arguments given to [P] -- e.g., [n' = n] in the proof of
--         [evSS_ev]). *)
-- - 남은 하위 목표들은 원래 목표를 증명하기 위해 다뤄야 하는 경우다. [inversion]은 각 경우에 [P]의
-- 인자들이 만족해야 할 등식을 모두 문맥에 추가한다. [evSS_ev]의 증명에서 [n' = n]이 생긴 것이 그
-- 예다.
--
-- (** The [ev_double] exercise above allows us to easily show that
--     our new notion of evenness is implied by the two earlier ones
--     (since, by [even_bool_prop] in chapter [Logic], we already
--     know that those are equivalent to each other). To show that all
--     three coincide, we just need the following lemma. *)
-- 앞선 [ev_double] 연습문제를 이용하면 이전 두 정의 중 어느 하나가 성립할 때 새 짝수 명제도
-- 성립함을 쉽게 보일 수 있다. [Logic]의 [even_bool_prop]에서 이전 두 정의가 동치임을 이미 보였다.
-- 세 정의가 모두 일치함을 보이려면 이제 다음 보조정리만 있으면 된다.
--
-- Lemma ev_Even_firsttry : forall n,
--   ev n -> Even n.
-- Proof.
--   (* WORKED IN CLASS *) unfold Even. intros n E.
--
-- (** We start by instantiating the existential with [div2 n]: *)
-- 먼저 존재 명제의 증인으로 [div2 n]을 택한다.
--
--   exists (div2 n).
--
-- (** We are left to prove that [n = double (div2 n)] knowing [E : ev n].
-- 이제 [E : ev n]이 주어진 상태에서 [n = double (div2 n)]을 보여야 한다.
--
--     We could try to proceed by case analysis or induction on [n].  But
--     since [ev] is mentioned in [E], this strategy seems
--     unpromising, because (as we've noted before) the induction
--     hypothesis will talk about [n-1] (which is _not_ even!).  Thus, it
--     seems better to first try [inversion] on the evidence [E].
--     Indeed, the first case can be solved trivially. *)
-- [n]에 대한 경우 분석이나 귀납법을 시도할 수 있다. 그러나 [E]는 [ev]에 관한 증거인데 [n]에
-- 귀납법을 적용하면 귀납 가설은 짝수가 _아닌_ [n-1]에 관한 것이므로 도움이 될 것 같지 않다. 먼저
-- 증거 [E]에 [inversion]을 시도하는 편이 나아 보인다. 실제로 첫 번째 경우는 바로 해결된다.
--
--   inversion E as [EQ' | n' E' EQ'].
--   - (* E = ev_0 *) reflexivity.
--
--   - (* E = ev_SS n' E' *)
--     simpl. f_equal. f_equal.
--

-- cases는 바로 아래의 짝수 증거만 남긴다. 이 증거에 대한 귀납 가설은 주어지지 않는다.
#check_failure (show ∀ n, Ev n → ∃ k : Nat, n = k+k from by
  intro n h
  refine ⟨div2 n, ?_⟩
  cases h with
  | zero => rfl
  | step _ => rfl)

-- (** Unfortunately, the second case is harder.  We need to show
--     that [n' = double (div2 n')], but this is another instance
--     of the fact about [double] and [div2] we were trying to prove
--     before, just for [n'] instead of [n].
-- 두 번째 경우는 더 어렵다. [n' = double (div2 n')]를 보여야 하는데, 이는 앞서 [double]과 [div2]에
-- 대해 증명하려던 사실에서 [n]을 [n']로 바꾼 것뿐이다.
--
--     We do have evidence [E' : ev n'], but what we are missing
--     is an induction hypothesis corresponding to this evidence.
-- [E' : ev n']이라는 증거는 있지만, 이 증거에 대응하는 귀납 가설이 없다.
--
--     So we are stuck! *)
-- 여기서 증명이 막힌다.
-- Abort.
--
-- (* ================================================================= *)
-- (** ** Induction on Evidence *)
-- ** 증거에 대한 귀납법
--
-- (** If this story feels familiar, it is no coincidence: We
--     encountered similar problems in the [Induction] chapter, when
--     trying to use case analysis to prove results that required
--     induction.  And once again the solution is... induction! *)
-- 낯익은 상황이다. [Induction] 장에서도 귀납법이 필요한 결과를 경우 분석만으로 증명하려다가 비슷한
-- 문제를 만났다. 이번에도 해결책은 귀납법이다.
--
-- (** The behavior of [induction] on evidence is the same as its
--     behavior on data: It causes Rocq to generate one subgoal for each
--     constructor that could have been used to build that evidence, while
--     providing an induction hypothesis for each recursive occurrence of
--     the property in question.
-- 증거에 [induction]을 적용할 때의 동작은 데이터에 적용할 때와 같다. Rocq는 그 증거를 만들 수 있는
-- 생성자마다 하위 목표를 하나씩 만들고, 생성자에 해당 성질이 재귀적으로 나타날 때마다 귀납 가설을
-- 하나씩 준다.
--
--     To prove that a property of [n] holds for all even numbers (i.e.,
--     those for which [ev n] holds), we can use induction on [ev
--     n]. This requires us to prove two things, corresponding to the two
--     ways in which [ev n] could have been constructed. If it was
--     constructed by [ev_0], then [n=0] and the property must hold of
--     [0]. If it was constructed by [ev_SS], then the evidence of [ev n]
--     is of the form [ev_SS n' E'], where [n = S (S n')] and [E'] is
--     evidence for [ev n']. In this case, the inductive hypothesis says
--     that the property we are trying to prove holds for [n']. *)
-- 모든 짝수 [n], 즉 [ev n]이 성립하는 수에서 어떤 성질이 성립함을 보이려면 [ev n]의 증거에
-- 귀납법을 적용할 수 있다. 증거를 구성하는 방법이 둘이므로 두 경우를 증명한다. [ev_0]으로
-- 만들었다면 [n=0]이므로 [0]에서 성질이 성립함을 보인다. [ev_SS]로 만들었다면 증거는 [ev_SS n' E']이고
-- [n = S (S n')]이며 [E']는 [ev n']의 증거다. 이때 귀납 가설은 증명할 성질이 [n']에서 성립한다고
-- 말한다.
--
-- (** Let's try proving that lemma again: *)
-- 이 방법으로 보조정리를 다시 증명해 보자.
--
-- Lemma ev_Even : forall n,
--   ev n -> Even n.
-- Proof.
--   unfold Even. intros n E. exists (div2 n).
--   induction E as [|n' E' IH].
--   - (* E = ev_0 *)
--     reflexivity.
--   - (* E = ev_SS n' E',  with IH : n' = double (div2 n') *)
--     simpl. f_equal. f_equal. apply IH.
-- Qed.
--
-- (** Here, we can see that Rocq produced an [IH] that corresponds
--     to [E'], the single recursive occurrence of [ev] in its own
--     definition.  Since [E'] mentions [n'], the induction hypothesis
--     talks about [n'], as opposed to [n] or some other number. *)
-- Rocq가 만든 귀납 가설 [IH]는 [ev]의 정의에서 [ev]가 재귀적으로 한 번 나타나는 부분의 증거 [E']에
-- 대응한다. [E']가 다루는 수가 [n']이므로 귀납 가설도 [n]이나 다른 수가 아닌 [n']에 관한 것이다.
--
-- (** The equivalence between the second and third definitions of
--     evenness now follows. *)
-- 이제 짝수의 두 번째 정의와 세 번째 정의가 동치라는 사실이 따른다.
--
-- Theorem ev_Even_iff : forall n,
--   ev n <-> Even n.
-- Proof.
--   intros n. split.
--   - (* -> *) apply ev_Even.
--   - (* <- *) unfold Even. intros [k Hk]. rewrite Hk. apply ev_double.

theorem ev_Even {n : Nat} (h : Ev n) : ∃ k : Nat, n = k+k := by
  induction h with
  | zero => exact ⟨0,rfl⟩
  | step _ ih =>
    obtain ⟨k,hk⟩ := ih
    exact ⟨k+1,by omega⟩
theorem ev_Even_iff (n : Nat) : Ev n ↔ ∃ k, n = k+k := by
  constructor
  · exact ev_Even
  · rintro ⟨k,rfl⟩
    exact ev_double k

-- Qed.
--
-- (** As we will see in later chapters, induction on evidence is a
--     recurring technique across many areas -- in particular for
--     formalizing the semantics of programming languages. *)
-- 증거에 대한 귀납법은 뒤에서도 여러 분야에 걸쳐 반복해서 쓰인다. 특히 프로그래밍 언어의 의미를
-- 형식화할 때 자주 만난다.
--
-- (** The following exercises provide simpler examples of this
--     technique, to help you familiarize yourself with it. *)
-- 다음 연습문제에서는 조금 더 간단한 예로 이 기법을 연습한다.
--
-- (** **** Exercise: 2 stars, standard (ev_sum) *)
-- **** 연습문제: 별 2개, 표준 (ev_sum)
-- Theorem ev_sum : forall n m, ev n -> ev m -> ev (n + m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced, especially useful (ev_ev__ev) *)
-- **** 연습문제: 별 3개, 심화, 특히 유용 (ev_ev__ev)
-- Theorem ev_ev__ev : forall n m,
--   ev (n+m) -> ev n -> ev m.
--   (* Hint: There are two pieces of evidence you could attempt to induct upon
--       here. If one doesn't work, try the other. *)
-- 힌트: 귀납 대상으로 삼을 수 있는 증거가 두 개다. 하나로 잘 풀리지 않으면 다른 하나를 시도하라.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (ev_plus_plus)
-- **** 연습문제: 별 3개, 표준, 선택 (ev_plus_plus)
--
--     This exercise can be completed without induction or case analysis.
--     But, you will need a clever assertion and some tedious rewriting.
--     Hint: Is [(n+m) + (n+p)] even? *)
-- 귀납법이나 경우 분석 없이도 풀 수 있다. 대신 중간에 영리한 명제를 하나 세우고 등식으로 여러 번
-- 다시 써야 한다. 힌트: [(n+m) + (n+p)]는 짝수인가?
--
-- Theorem ev_plus_plus : forall n m p,
--   ev (n+m) -> ev (n+p) -> ev (m+p).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem ev_sum {n m : Nat} : Ev n → Ev m → Ev (n+m) := by sorry
theorem ev_ev__ev {n m : Nat} : Ev (n+m) → Ev n → Ev m := by sorry
theorem ev_plus_plus {n m p : Nat} : Ev (n+m) → Ev (n+p) → Ev (m+p) := by sorry

--
-- (* ================================================================= *)
-- (** ** Multiple Induction Hypotheses *)
-- ** 귀납 가설이 여러 개인 경우
--
-- (** Recall the definition of the reflexive, transitive, closure of a
--     relation: *)
-- 관계의 반사 추이 폐쇄 정의를 떠올려 보자.
--
-- Module clos_refl_trans_remainder.
-- Inductive clos_refl_trans {X: Type} (R: X->X->Prop) : X->X->Prop :=
--   | rt_step (x y : X) :
--       R x y ->
--       clos_refl_trans R x y
--   | rt_refl (x : X) :
--       clos_refl_trans R x x
--   | rt_trans (x y z : X) :
--       clos_refl_trans R x y ->
--       clos_refl_trans R y z ->
--       clos_refl_trans R x z.

#print ClosReflTrans

-- End clos_refl_trans_remainder.
--
-- (** Let's say that a relation on a type [X] is _diagonal_ if it
--     refines the identity relation -- i.e., if [R x y] implies [x = y]. *)
-- 타입 [X] 위의 관계 [R]에서 [R x y]이면 항상 [x = y]일 때, 즉 [R]이 항등 관계에 포함될 때 [R]을
-- _대각 관계_라고 부르자.
--
-- Definition isDiagonal {X : Type} (R: X -> X -> Prop) :=
--   forall x y, R x y -> x = y.
--
-- (** Now consider the following lemma about diagonal relations: *)
-- 대각 관계에 관한 다음 보조정리를 살펴보자.
--
-- Lemma closure_of_diagonal_is_diagonal: forall X (R: X -> X -> Prop),
--   isDiagonal R ->
--   isDiagonal (clos_refl_trans R).
-- Proof.
--   intros X R IsDiag x y H.
--   induction H as [ x y H | x | x y z H IH H' IH' ].
--   (* The two first cases go as you'd expect... *)
-- 처음 두 경우는 예상한 대로 진행된다.

def isDiagonal (R : α → α → Prop) := ∀ x y, R x y → x = y
theorem closure_of_diagonal_is_diagonal (R : α → α → Prop) :
    isDiagonal R → isDiagonal (ClosReflTrans R) := by
  intro hd x y h
  induction h with
  | single h => exact hd _ _ h
  | refl => rfl
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

--   - specialize (IsDiag x y H). rewrite -> IsDiag. reflexivity.
--   - reflexivity.
--   - (* ...  but something interesting happens here: there are two
--        induction hypotheses, [IH] and [IH']! If you think about it, it
--        is not that weird: we are in the case [srt_trans], which has
--        two recursive components, [H], relating [x] to [y] and [H'],
--        relating [y] to [z]. Hence we may want (and will actually need)
--        an induction hypothesis for [H] and one for [H'] -- they are
--        called [IH] and [IH'] here. In general, Rocq will always
--        generate one induction hypothesis per recursive constructor of
--        the type being inducted over. *)
-- 그런데 이 경우에는 귀납 가설 [IH]와 [IH']가 둘 다 생긴다. 이유는 간단하다. 지금 다루는
-- [srt_trans]에는 [x]와 [y]를 잇는 [H], [y]와 [z]를 잇는 [H']라는 두 재귀 성분이 있다. 따라서
-- 각각에 대한 귀납 가설이 생기며 실제로 둘 다 필요하다. 여기서 그 이름이 [IH]와 [IH']다.
-- 일반적으로 Rocq는 귀납 대상의 생성자 안에 있는 재귀 성분마다 귀납 가설을 하나씩 생성한다.
--    rewrite -> IH, <- IH'. reflexivity.
-- Qed.
--
-- (** **** Exercise: 4 stars, advanced, optional (ev'_ev)
-- **** 연습문제: 별 4개, 심화, 선택 (ev'_ev)
--
--     In general, there may be multiple ways of defining a
--     property inductively.  For example, here's a (slightly contrived)
--     alternative definition for [ev]: *)
-- 하나의 성질을 귀납적으로 정의하는 방법은 여러 가지일 수 있다. 예를 들어 [ev]를 다음처럼 조금
-- 인위적으로 정의해 보자.
--
-- Inductive ev' : nat -> Prop :=
--   | ev'_0 : ev' 0
--   | ev'_2 : ev' 2
--   | ev'_sum n m (Hn : ev' n) (Hm : ev' m) : ev' (n + m).
--
-- (** Prove that this definition is logically equivalent to the old one.
--     To streamline the proof, use the technique (from the [Logic]
--     chapter) of applying theorems to arguments, and note that the same
--     technique works with constructors of inductively defined
--     propositions. *)
-- 이 정의가 기존 정의와 논리적으로 동치임을 증명하라. [Logic] 장에서 배운 대로 정리를 인자에 직접
-- 적용하면 증명을 간결하게 쓸 수 있다. 귀납 명제의 생성자에도 같은 기법을 쓸 수 있다.
--
-- Theorem ev'_ev : forall n, ev' n <-> ev n.
-- Proof.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** We can do similar inductive proofs on the [Perm3] relation,
--     which we defined earlier as follows: *)
-- 앞에서 다음과 같이 정의한 [Perm3] 관계에도 비슷하게 귀납법을 적용할 수 있다.

inductive Ev' : Nat → Prop where
  | zero : Ev' 0
  | two : Ev' 2
  | sum : Ev' n → Ev' m → Ev' (n+m)
theorem ev'_ev (n : Nat) : Ev' n ↔ Ev n := by sorry

--
-- Module Perm3Reminder.
--
-- Inductive Perm3 {X : Type} : list X -> list X -> Prop :=
--   | perm3_swap12 (a b c : X) :
--       Perm3 [a;b;c] [b;a;c]
--   | perm3_swap23 (a b c : X) :
--       Perm3 [a;b;c] [a;c;b]
--   | perm3_trans (l1 l2 l3 : list X) :
--       Perm3 l1 l2 -> Perm3 l2 l3 -> Perm3 l1 l3.
--

#print Perm3

-- End Perm3Reminder.
--
-- Lemma Perm3_symm : forall (X : Type) (l1 l2 : list X),
--   Perm3 l1 l2 -> Perm3 l2 l1.
-- Proof.
--   intros X l1 l2 E.
--   induction E as [a b c | a b c | l1 l2 l3 E12 IH12 E23 IH23].
--   - apply perm3_swap12.
--   - apply perm3_swap23.
--   - apply (perm3_trans _ l2 _).
--     * apply IH23.
--     * apply IH12.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (Perm3_In) *)
-- **** 연습문제: 별 2개, 표준 (Perm3_In)
-- Lemma Perm3_In : forall (X : Type) (x : X) (l1 l2 : list X),
--     Perm3 l1 l2 -> In x l1 -> In x l2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, optional (Perm3_NotIn) *)
-- **** 연습문제: 별 1개, 표준, 선택 (Perm3_NotIn)
-- Lemma Perm3_NotIn : forall (X : Type) (x : X) (l1 l2 : list X),
--     Perm3 l1 l2 -> ~In x l1 -> ~In x l2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (NotPerm3)
-- **** 연습문제: 별 2개, 표준, 선택 (NotPerm3)
--
--     Proving that something is NOT a permutation is quite tricky. Some
--     of the lemmas above, like [Perm3_In] can be useful for this. *)
-- 어떤 리스트가 다른 리스트의 순열이 _아님_을 증명하는 일은 꽤 까다롭다. 앞의 [Perm3_In] 같은
-- 보조정리를 활용해 보라.
-- Example Perm3_example2 : ~ Perm3 [1;2;3] [1;2;4].
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem Perm3_symm {a b : List α} (h : Perm3 a b) : Perm3 b a := by
  induction h with
  | swap12 a b c => exact .swap12 b a c
  | swap23 a b c => exact .swap23 a c b
  | trans _ _ ih₁ ih₂ => exact .trans ih₂ ih₁
theorem Perm3_In {a b : List α} {x : α} : Perm3 a b → x ∈ a → x ∈ b := by sorry
theorem Perm3_NotIn {a b : List α} {x : α} : Perm3 a b → x ∉ a → x ∉ b := by sorry
theorem Perm3_example2 : ¬Perm3 [1,2,3] [1,2,4] := by sorry

--
-- (* ################################################################# *)
-- (** * Exercising with Inductive Relations *)
-- * 귀납적 관계 연습
--
-- (** A proposition parameterized by a number (such as [ev])
--     can be thought of as a _property_ -- i.e., it defines
--     a subset of [nat], namely those numbers for which the proposition
--     is provable.  In the same way, a two-argument proposition can be
--     thought of as a _relation_ -- i.e., it defines a set of pairs for
--     which the proposition is provable. *)
-- [ev]처럼 수 하나를 매개변수로 받는 명제는 _성질_로 볼 수 있다. 그 명제를 증명할 수 있는 수들로
-- 이루어진 [nat]의 부분집합을 정의하는 셈이다. 같은 방식으로 인자가 두 개인 명제는 _관계_로 볼 수
-- 있다. 그 명제를 증명할 수 있는 원소 쌍들의 집합을 정의하기 때문이다.
--
-- Module Playground.
--
-- (** Just like properties, relations can be defined inductively.  One
--     useful example is the "less than or equal to" relation on numbers
--     that we briefly saw above. *)
-- 성질과 마찬가지로 관계도 귀납적으로 정의할 수 있다. 앞에서 잠시 살펴본, 수 사이의 ‘작거나 같다’
-- 관계가 유용한 예다.
--
-- Inductive le : nat -> nat -> Prop :=
--   | le_n (n : nat)                : le n n
--   | le_S (n m : nat) (H : le n m) : le n (S m).
--
-- Notation "n <= m" := (le n m).
--
-- (** (We've written the definition a bit differently this time,
--     giving explicit names to the arguments to the constructors and
--     moving them to the left of the colons.) *)
-- 이번에는 생성자 인자의 이름을 명시하고 인자를 콜론 왼쪽으로 옮겨 조금 다르게 적었다.
--
-- (** Proofs of facts about [<=] using the constructors [le_n] and
--     [le_S] follow the same patterns as proofs about properties, like
--     [ev] above. We can [apply] the constructors to prove [<=]
--     goals (e.g., to show that [3<=3] or [3<=6]), and we can use
--     tactics like [inversion] to extract information from [<=]
--     hypotheses in the context (e.g., to prove that [(2 <= 1) ->
--     2+2=5].) *)
-- [le_n]과 [le_S]를 이용해 [<=]의 성질을 증명하는 과정은 앞서 [ev]를 다룬 방식과 같다. 생성자를
-- [apply]해 [3<=3]이나 [3<=6] 같은 [<=] 목표를 증명할 수 있다. 반대로 문맥에 주어진 [<=] 가정에서
-- [inversion] 등으로 정보를 얻을 수도 있다. 예를 들어 [(2 <= 1) -> 2+2=5]를 이렇게 증명한다.
--
-- (** Here are some sanity checks on the definition.  (Notice that,
--     although these are the same kind of simple "unit tests" as we gave
--     for the testing functions we wrote in the first few lectures, we
--     must construct their proofs explicitly -- [simpl] and
--     [reflexivity] don't do the job, because the proofs aren't just a
--     matter of simplifying computations.) *)
-- 다음은 정의가 의도대로 동작하는지 확인하는 간단한 예다. 첫 몇 강에서 판정 함수를 작성한 뒤
-- 살펴본 ‘단위 테스트’와 비슷하지만, 여기서는 증거를 직접 구성해야 한다. 계산을 단순화하는
-- 것만으로는 충분하지 않아 [simpl]과 [reflexivity]만으로 끝낼 수 없다.
--
-- Theorem test_le1 :
--   3 <= 3.
-- Proof.
--   (* WORKED IN CLASS *)
--   apply le_n.  Qed.
--
-- Theorem test_le2 :
--   3 <= 6.
-- Proof.
--   (* WORKED IN CLASS *)
--   apply le_S. apply le_S. apply le_S. apply le_n.  Qed.
--
-- Theorem test_le3 :
--   (2 <= 1) -> 2 + 2 = 5.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros H. inversion H. inversion H2.  Qed.
--
-- (** The "strictly less than" relation [n < m] can now be defined
--     in terms of [le]. *)
-- 엄격한 부등호 [n < m]도 [le]로 정의할 수 있다.
--
-- Definition lt (n m : nat) := le (S n) m.
--
-- Notation "n < m" := (lt n m).
--
-- (** The [>=] operation is defined in terms of [<=]. *)
-- [>=]는 [<=]로 정의한다.
--
-- Definition ge (m n : nat) : Prop := le n m.
-- Notation "m >= n" := (ge m n).
--
-- End Playground.

theorem test_le1 : Le 3 3 := .refl 3
theorem test_le2 : Le 3 6 := .step (.step (.step (.refl 3)))
theorem test_le3 (h : Le 2 1) : 2 + 2 = 5 := by
  cases h with | step h => cases h
def lt (n m : Nat) := Le (n+1) m
def ge (n m : Nat) := Le m n

--
-- (** From the definition of [le], we can sketch the behaviors of
--     [destruct], [inversion], and [induction] on a hypothesis [H]
--     providing evidence of the form [le e1 e2].  Doing [destruct H]
--     will generate two cases. In the first case, [e1 = e2], and it
--     will replace instances of [e2] with [e1] in the goal and context.
--     In the second case, [e2 = S n'] for some [n'] for which [le e1 n']
--     holds, and it will replace instances of [e2] with [S n'].
--     Doing [inversion H] will remove impossible cases and add generated
--     equalities to the context for further use. Doing [induction H]
--     will, in the second case, add the induction hypothesis that the
--     goal holds when [e2] is replaced with [n']. *)
-- [le]의 정의를 보면 [le e1 e2]의 증거인 [H]에 각 전술을 적용한 결과를 짐작할 수 있다.
-- [destruct H]는 두 경우를 만든다. 첫째는 [e1 = e2]인 경우로, 목표와 문맥에서 [e2]를 [e1]으로
-- 바꾼다. 둘째는 어떤 [n']에 대해 [le e1 n']가 성립하고 [e2 = S n']인 경우로, [e2]를 [S n']로
-- 바꾼다. [inversion H]는 불가능한 경우를 버리고 새로 얻은 등식을 문맥에 남긴다. [induction H]는
-- 둘째 경우에 [e2]를 [n']로 바꿨을 때 목표가 성립한다는 귀납 가설을 추가한다.
--
-- (** Here are a number of facts about the [<=] and [<] relations that
--     we are going to need later in the course.  The proofs make good
--     practice exercises. *)
-- 앞으로 필요할 [<=]와 [<]의 성질들을 모아 보았다. 직접 증명해 보면 좋은 연습이 된다.
--
-- (** **** Exercise: 3 stars, standard, especially useful (le_facts) *)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (le_facts)
-- Lemma le_trans : forall m n o, m <= n -> n <= o -> m <= o.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem O_le_n : forall n,
--   0 <= n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem n_le_m__Sn_le_Sm : forall n m,
--   n <= m -> S n <= S m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem Sn_le_Sm__n_le_m : forall n m,
--   S n <= S m -> n <= m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem le_plus_l : forall a b,
--   a <= a + b.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (plus_le_facts1) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (plus_le_facts1)
--
-- Theorem plus_le : forall n1 n2 m,
--   n1 + n2 <= m ->
--   n1 <= m /\ n2 <= m.
-- Proof.
--  (* FILL IN HERE *) Admitted.
--
-- Theorem plus_le_cases : forall n m p q,
--   n + m <= p + q -> n <= p \/ m <= q.
--   (** Hint: May be easiest to prove by induction on [n]. *)
-- 힌트: [n]에 귀납법을 적용하는 편이 가장 쉬울 수 있다.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (plus_le_facts2) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (plus_le_facts2)
--
-- Theorem plus_le_compat_l : forall n m p,
--   n <= m ->
--   p + n <= p + m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem plus_le_compat_r : forall n m p,
--   n <= m ->
--   n + p <= m + p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem le_plus_trans : forall n m p,
--   n <= m ->
--   n <= m + p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (lt_facts) *)
-- **** 연습문제: 별 3개, 표준, 선택 (lt_facts)
-- Theorem lt_ge_cases : forall n m,
--   n < m \/ n >= m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem n_lt_m__n_le_m : forall n m,
--   n < m ->
--   n <= m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem plus_lt : forall n1 n2 m,
--   n1 + n2 < m ->
--   n1 < m /\ n2 < m.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, standard, optional (leb_le) *)
-- **** 연습문제: 별 4개, 표준, 선택 (leb_le)
-- Theorem leb_sound : forall n m,
--   n <=? m = true -> n <= m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem leb_complete : forall n m,
--   n <= m ->
--   n <=? m = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Hint: The next two can easily be proved without using [induction]. *)
-- 힌트: 다음 두 명제는 [induction] 없이도 쉽게 증명할 수 있다.
--
-- Theorem leb_iff : forall n m,
--   n <=? m = true <-> n <= m.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem leb_true_trans : forall n m o,
--   n <=? m = true -> m <=? o = true -> n <=? o = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem le_trans (m n o : Nat) : m ≤ n → n ≤ o → m ≤ o := by sorry
theorem O_le_n (n : Nat) : 0 ≤ n := by sorry
theorem n_le_m__Sn_le_Sm (n m : Nat) : n ≤ m → n+1 ≤ m+1 := by sorry
theorem Sn_le_Sm__n_le_m (n m : Nat) : n+1 ≤ m+1 → n ≤ m := by sorry
theorem le_plus_l (a b : Nat) : a ≤ a+b := by sorry
theorem plus_le (a b m : Nat) : a+b ≤ m → a ≤ m ∧ b ≤ m := by sorry
theorem plus_le_cases (n m p q : Nat) : n+m ≤ p+q → n ≤ p ∨ m ≤ q := by sorry
theorem plus_le_compat_l (n m p : Nat) : n ≤ m → p+n ≤ p+m := by sorry
theorem plus_le_compat_r (n m p : Nat) : n ≤ m → n+p ≤ m+p := by sorry
theorem le_plus_trans (n m p : Nat) : n ≤ m → n ≤ m+p := by sorry
theorem lt_ge_cases (n m : Nat) : n < m ∨ n ≥ m := by sorry
theorem n_lt_m__n_le_m (n m : Nat) : n < m → n ≤ m := by sorry
theorem plus_lt (a b m : Nat) : a+b < m → a < m ∧ b < m := by sorry
theorem leb_sound (n m : Nat) : decide (n ≤ m) = true → n ≤ m := by sorry
theorem leb_complete (n m : Nat) : n ≤ m → decide (n ≤ m) = true := by sorry
theorem leb_iff (n m : Nat) : decide (n ≤ m) = true ↔ n ≤ m := by sorry
theorem leb_true_trans (n m o : Nat) :
    decide (n ≤ m) = true → decide (m ≤ o) = true → decide (n ≤ o) = true := by sorry

--
-- Module R.
--
-- (** **** Exercise: 3 stars, standard, especially useful (R_provability)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (R_provability)
--
--     We can define three-place relations, four-place relations,
--     etc., in just the same way as binary relations.  For example,
--     consider the following three-place relation on numbers: *)
-- 이항 관계와 똑같은 방법으로 삼항, 사항 또는 그 이상의 관계도 정의할 수 있다. 예를 들어 수에 관한
-- 다음 삼항 관계를 보자.
--
-- Inductive R : nat -> nat -> nat -> Prop :=
--   | c1                                     : R 0     0     0
--   | c2 m n o (H : R m     n     o        ) : R (S m) n     (S o)
--   | c3 m n o (H : R m     n     o        ) : R m     (S n) (S o)
--   | c4 m n o (H : R (S m) (S n) (S (S o))) : R m     n     o
--   | c5 m n o (H : R m     n     o        ) : R n     m     o.
--
-- (** - Which of the following propositions are provable?
-- - 다음 명제 중 어느 것을 증명할 수 있는가?
--       - [R 1 1 2]
--       - [R 2 2 6]
--
--     - If we dropped constructor [c5] from the definition of [R],
--       would the set of provable propositions change?  Briefly (1
--       sentence) explain your answer.
-- - [R]의 정의에서 생성자 [c5]를 제거하면 증명 가능한 명제의 집합이 달라지는가? 이유를 한 문장으로
-- 간단히 설명하라.
--
--     - If we dropped constructor [c4] from the definition of [R],
--       would the set of provable propositions change?  Briefly (1
--       sentence) explain your answer. *)
-- - [R]의 정의에서 생성자 [c4]를 제거하면 증명 가능한 명제의 집합이 달라지는가? 이유를 한 문장으로
-- 간단히 설명하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_R_provability : option (nat*string) := None.

def manual_grade_for_R_provability : Option (Nat × String) := none

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (R_fact)
-- **** 연습문제: 별 3개, 표준, 선택 (R_fact)
--
--     The relation [R] above actually encodes a familiar function.
--     Figure out which function; then state and prove this equivalence
--     in Rocq. *)
-- 위의 관계 [R]은 사실 익숙한 함수 하나를 표현한다. 어느 함수인지 알아낸 뒤 그 함수와의 동치성을
-- Rocq에서 서술하고 증명하라.
--
-- Definition fR : nat -> nat -> nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem R_equiv_fR : forall m n o, R m n o <-> fR m n = o.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- End R.

inductive R : Nat → Nat → Nat → Prop where
  | c1 : R 0 0 0
  | c2 : R m n o → R (m+1) n (o+1)
  | c3 : R m n o → R m (n+1) (o+1)
  | c4 : R (m+1) (n+1) (o+2) → R m n o
  | c5 : R m n o → R n m o
def fR : Nat → Nat → Nat := by sorry
theorem R_equiv_fR (m n o : Nat) : R m n o ↔ fR m n = o := by sorry

--
-- (** **** Exercise: 4 stars, advanced (subsequence)
-- **** 연습문제: 별 4개, 심화 (subsequence)
--
--     A list is a _subsequence_ of another list if all of the elements
--     in the first list occur in the same order in the second list,
--     possibly with some extra elements in between. For example,
-- 첫 번째 리스트의 모든 원소가 두 번째 리스트에도 같은 순서로 나타나면 첫 번째 리스트를 두 번째
-- 리스트의 _부분 수열_이라고 한다. 두 번째 리스트에서는 그 원소들 사이에 다른 원소가 끼어 있어도
-- 된다. 예를 들어
--
--       [1;2;3]
--
--     is a subsequence of each of the lists
-- 위 리스트는 다음 리스트들 각각의 부분 수열이다.
--
--       [1;2;3]
--       [1;1;1;2;2;3]
--       [1;2;7;3]
--       [5;6;1;9;9;2;7;3;8]
--
--     but it is _not_ a subsequence of any of the lists
-- 반면 다음 리스트 중 어느 것의 부분 수열도 _아니다_.
--
--       [1;2]
--       [1;3]
--       [5;6;2;1;7;3;8].
--
--     - Define an inductive proposition [subseq] on [list nat] that
--       captures what it means to be a subsequence.  There are a number
--       of correct ways to do this. You should make sure that your
--       definition behaves correctly on all the positive and negative
--       examples above, but you do not need to prove this formally.
-- - [list nat]에서 부분 수열을 나타내는 귀납 명제 [subseq]를 정의하라. 올바른 답은 여러 가지다.
-- 위에 든 성립하는 예와 성립하지 않는 예에 모두 맞는지 확인하되, 각 예를 형식적으로 증명할 필요는
-- 없다.
--
--     - Prove [subseq_refl] that subsequence is reflexive, that is,
--       any list is a subsequence of itself.
-- - 부분 수열 관계가 반사적이라는 [subseq_refl]을 증명하라. 즉 모든 리스트는 자기 자신의 부분
-- 수열이다.
--
--     - Prove [subseq_app] that for any lists [l1], [l2], and [l3],
--       if [l1] is a subsequence of [l2], then [l1] is also a subsequence
--       of [l2 ++ l3].
-- - 임의의 리스트 [l1], [l2], [l3]에 대해 [l1]이 [l2]의 부분 수열이면 [l2 ++ l3]의 부분 수열이기도
-- 하다는 [subseq_app]을 증명하라.
--
--     - (Harder) Prove [subseq_trans] that subsequence is transitive --
--       that is, if [l1] is a subsequence of [l2] and [l2] is a
--       subsequence of [l3], then [l1] is a subsequence of [l3]. *)
-- - (더 어려움) 부분 수열 관계가 추이적이라는 [subseq_trans]를 증명하라. 즉 [l1]이 [l2]의 부분
-- 수열이고 [l2]가 [l3]의 부분 수열이면 [l1]은 [l3]의 부분 수열이다.
--
-- Inductive subseq : list nat -> list nat -> Prop :=
-- (* FILL IN HERE *)
-- .
--
-- Theorem subseq_refl : forall (l : list nat), subseq l l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem subseq_app : forall (l1 l2 l3 : list nat),
--   subseq l1 l2 ->
--   subseq l1 (l2 ++ l3).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem subseq_trans : forall (l1 l2 l3 : list nat),
--   subseq l1 l2 ->
--   subseq l2 l3 ->
--   subseq l1 l3.
-- Proof.
--   (* Hint: be careful about what you are doing induction on and which
--      other things need to be generalized... *)
-- 힌트: 무엇에 귀납법을 적용할지, 그 밖에 어떤 대상을 일반화해 두어야 할지 주의하라.
--   (* FILL IN HERE *) Admitted.

inductive Subseq : List Nat → List Nat → Prop
theorem subseq_refl (l : List Nat) : Subseq l l := by sorry
theorem subseq_app (l m k : List Nat) : Subseq l m → Subseq l (m++k) := by sorry
theorem subseq_trans (l m k : List Nat) : Subseq l m → Subseq m k → Subseq l k := by sorry

-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (R_provability2)
-- **** 연습문제: 별 2개, 표준, 선택 (R_provability2)
--
--     Suppose we give Rocq the following definition:
-- Rocq에 다음 정의가 주어졌다고 하자.
--
--     Inductive R : nat -> list nat -> Prop :=
--       | c1                    : R 0     []
--       | c2 n l (H: R n     l) : R (S n) (n :: l)
--       | c3 n l (H: R (S n) l) : R n     l.
--
--     Which of the following propositions are provable?
-- 다음 명제 중 어느 것을 증명할 수 있는가?
--
--     - [R 2 [1;0]]
--     - [R 1 [1;2;1;0]]
--     - [R 6 [3;2;1;0]]  *)
--
-- (* FILL IN HERE
--
--     [] *)
--

namespace RProvability2
inductive R : Nat → List Nat → Prop where
  | c1 : R 0 []
  | c2 : R n l → R (n+1) (n::l)
  | c3 : R (n+1) l → R n l
#check R 2 [1,0]
#check R 1 [1,2,1,0]
#check R 6 [3,2,1,0]
end RProvability2

-- (** **** Exercise: 2 stars, standard, optional (total_relation)
-- **** 연습문제: 별 2개, 표준, 선택 (total_relation)
--
--     Define an inductive binary relation [total_relation] that holds
--     between every pair of natural numbers. *)
-- 모든 자연수 쌍에서 성립하는 귀납적 이항 관계 [total_relation]을 정의하라.
--
-- Inductive total_relation : nat -> nat -> Prop :=
--   (* FILL IN HERE *)
-- .
--
-- Theorem total_relation_is_total : forall n m, total_relation n m.
--   Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (empty_relation)
-- **** 연습문제: 별 2개, 표준, 선택 (empty_relation)
--
--     Define an inductive binary relation [empty_relation] (on numbers)
--     that never holds. *)
-- 어떤 자연수 쌍에서도 성립하지 않는 귀납적 이항 관계 [empty_relation]을 정의하라.
--
-- Inductive empty_relation : nat -> nat -> Prop :=
--   (* FILL IN HERE *)
-- .
--
-- Theorem empty_relation_is_empty : forall n m, ~ empty_relation n m.
--   Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

inductive TotalRelation : Nat → Nat → Prop
inductive EmptyRelation : Nat → Nat → Prop
theorem total_relation_is_total (n m : Nat) : TotalRelation n m := by sorry
theorem empty_relation_is_empty (n m : Nat) : ¬EmptyRelation n m := by sorry

-- (** * Case Study: Regular Expressions *)
-- * 사례 연구: 정규 표현식
--
-- (** Many of the examples above were simple and -- in the case of
--     the [ev] property -- even a bit artificial. To give a better sense
--     of the power of inductively defined propositions, we now show how
--     to use them to model a classic concept in computer science:
--     _regular expressions_. *)
-- 지금까지의 예는 대체로 간단했고, [ev]처럼 조금 인위적인 예도 있었다. 귀납적으로 정의한 명제가
-- 얼마나 유용한지 더 잘 보여 주기 위해 이번에는 컴퓨터 과학의 고전적 개념인 _정규 표현식_을
-- 모델링해 보자.
--
-- (* ================================================================= *)
-- (** ** Definitions *)
-- ** 정의
--
-- (** Regular expressions are a natural language for describing sets of
--     strings.  Their syntax is defined as follows: *)
-- 정규 표현식은 문자열 집합을 기술하기 좋은 언어다. 구문을 다음과 같이 정의한다.
--
-- Inductive reg_exp (T : Type) : Type :=
--   | EmptySet
--   | EmptyStr
--   | Char (t : T)
--   | App (r1 r2 : reg_exp T)
--   | Union (r1 r2 : reg_exp T)
--   | Star (r : reg_exp T).
--
-- Arguments EmptySet {T}.

inductive RegExp (α : Type) where
  | emptySet
  | eps
  | char (x : α)
  | app (l r : RegExp α)
  | union (l r : RegExp α)
  | star (r : RegExp α)

-- Arguments EmptyStr {T}.
-- Arguments Char {T} _.
-- Arguments App {T} _ _.
-- Arguments Union {T} _ _.
-- Arguments Star {T} _.
--
-- (** Note that this definition is _polymorphic_: Regular
--     expressions in [reg_exp T] describe strings with characters drawn
--     from [T] -- which in this exercise we represent as _lists_ with
--     elements from [T]. *)
-- 이 정의는 _다형적_이다. [reg_exp T]에 속하는 정규 표현식은 [T]에서 문자를 가져온 문자열을
-- 기술한다. 이 연습에서는 문자열을 [T]의 원소들로 이루어진 _리스트_로 나타낸다.
--
-- (** (Technical aside: We depart slightly from standard practice in
--     that we do not require the type [T] to be finite.  This results in
--     a somewhat different theory of regular expressions, but the
--     difference is not significant for present purposes.) *)
-- (기술적으로는 보통의 관례와 조금 다르다. 타입 [T]가 유한하다고 가정하지 않으므로 정규 표현식
-- 이론에도 약간의 차이가 생기지만, 여기서 다루는 내용에는 큰 영향을 주지 않는다.)
--
-- (** We connect regular expressions and strings by defining when a
--     regular expression _matches_ some string.
-- 어떤 정규 표현식이 어떤 문자열과 _일치_하는지를 정의해 둘을 연결한다.
--
--     Informally this looks as follows:
-- 비형식적으로 설명하면 다음과 같다.
--
--       - The regular expression [EmptySet] does not match any string.
-- - 정규 표현식 [EmptySet]은 어떤 문자열과도 일치하지 않는다.
--
--       - [EmptyStr] matches the empty string [[]].
-- - [EmptyStr]은 빈 문자열 [[]]과 일치한다.
--
--       - [Char x] matches the one-character string [[x]].
-- - [Char x]는 한 글자짜리 문자열 [[x]]와 일치한다.
--
--       - If [re1] matches [s1], and [re2] matches [s2],
--         then [App re1 re2] matches [s1 ++ s2].
-- - [re1]이 [s1]과, [re2]가 [s2]와 일치하면 [App re1 re2]는 [s1 ++ s2]와 일치한다.
--
--       - If at least one of [re1] and [re2] matches [s],
--         then [Union re1 re2] matches [s].
-- - [re1]과 [re2] 중 적어도 하나가 [s]와 일치하면 [Union re1 re2]도 [s]와 일치한다.
--
--       - Finally, if we can write some string [s] as the concatenation
--         of a sequence of strings [s = s_1 ++ ... ++ s_k], and the
--         expression [re] matches each one of the strings [s_i],
--         then [Star re] matches [s].
-- - 마지막으로 문자열 [s]를 여러 문자열을 이은 [s = s_1 ++ ... ++ s_k]로 쓸 수 있고 [re]가 각각의
-- [s_i]와 일치하면 [Star re]는 [s]와 일치한다.
--
--         In particular, the sequence of strings may be empty, so
--         [Star re] always matches the empty string [[]] no matter what
--         [re] is. *)
-- 이어 붙일 문자열이 하나도 없어도 된다. 따라서 [re]가 무엇이든 [Star re]는 빈 문자열 [[]]과 항상
-- 일치한다.
--
-- (** We can easily translate this intuition into a set of rules,
--     where we write [s =~ re] to say that [re] matches [s]:
-- 이 설명을 규칙으로 옮겨 보자. [re]가 [s]와 일치한다는 뜻으로 [s =~ re]라고 쓴다.
--
--                         -------------- (MEmpty)
--                         [] =~ EmptyStr
--
--                         --------------- (MChar)
--                         [x] =~ (Char x)
--
--                     s1 =~ re1     s2 =~ re2
--                   --------------------------- (MApp)
--                   (s1 ++ s2) =~ (App re1 re2)
--
--                            s1 =~ re1
--                      --------------------- (MUnionL)
--                      s1 =~ (Union re1 re2)
--
--                            s2 =~ re2
--                      --------------------- (MUnionR)
--                      s2 =~ (Union re1 re2)
--
--                         --------------- (MStar0)
--                         [] =~ (Star re)
--
--                            s1 =~ re
--                         s2 =~ (Star re)
--                     ----------------------- (MStarApp)
--                     (s1 ++ s2) =~ (Star re)
-- *)
--
-- (** This directly corresponds to the following [Inductive] definition.
--     We use the notation [s =~ re] in  place of [exp_match s re].
--     (By "reserving" the notation before defining the [Inductive],
--     we can use it in the definition.) *)
-- 이 규칙들은 다음 [Inductive] 정의와 바로 대응한다. [exp_match s re] 대신 [s =~ re]로 표기한다.
-- [Inductive] 선언 전에 표기를 미리 예약해 두면 정의 안에서도 사용할 수 있다.
--
-- Reserved Notation "s =~ re" (at level 80).
--
-- Inductive exp_match {T} : list T -> reg_exp T -> Prop :=
--   | MEmpty : [] =~ EmptyStr
--   | MChar x : [x] =~ (Char x)
--   | MApp s1 re1 s2 re2
--              (H1 : s1 =~ re1)
--              (H2 : s2 =~ re2)
--            : (s1 ++ s2) =~ (App re1 re2)
--   | MUnionL s1 re1 re2
--                 (H1 : s1 =~ re1)
--               : s1 =~ (Union re1 re2)
--   | MUnionR s2 re1 re2
--                 (H2 : s2 =~ re2)
--               : s2 =~ (Union re1 re2)
--   | MStar0 re : [] =~ (Star re)
--   | MStarApp s1 s2 re
--                  (H1 : s1 =~ re)
--                  (H2 : s2 =~ (Star re))
--                : (s1 ++ s2) =~ (Star re)
--
--   where "s =~ re" := (exp_match s re).
--

inductive Matches {α : Type} : List α → RegExp α → Prop where
  | eps : Matches [] .eps
  | char (x) : Matches [x] (.char x)
  | app : Matches s l → Matches t r → Matches (s++t) (.app l r)
  | unionL : Matches s l → Matches s (.union l r)
  | unionR : Matches s r → Matches s (.union l r)
  | star0 (r) : Matches [] (.star r)
  | starApp : Matches s r → Matches t (.star r) → Matches (s++t) (.star r)

local infix:50 " =~ " => Matches

-- (** Notice that these rules are not _quite_ the same as the
--     intuition that we gave at the beginning of the section. First, we
--     don't need to include a rule explicitly stating that no string is
--     matched by [EmptySet]; indeed, the syntax of inductive definitions
--     doesn't even _allow_ us to give such a "negative rule." We just
--     don't happen to include any rule that would have the effect of
--     [EmptySet] matching some string.
-- 이 규칙들은 절 앞부분의 설명을 그대로 옮긴 것과는 약간 다르다. 먼저 어떤 문자열도 [EmptySet]과
-- 일치하지 않는다고 명시하는 규칙은 필요 없다. 실제로 귀납적 정의 구문에서는 그런 ‘부정 규칙’을 쓸
-- 수도 없다. [EmptySet]과 문자열이 일치한다는 결론을 내는 규칙을 하나도 두지 않으면 된다.
--
--     Second, the intuition we gave for [Union] and [Star] correspond
--     to two constructors each: [MUnionL] / [MUnionR], and [MStar0] /
--     [MStarApp].  The result is logically equivalent to the original
--     intuition but more convenient to use in Rocq, since the recursive
--     occurrences of [exp_match] are given as direct arguments to the
--     constructors, making it easier to perform induction on evidence.
--     (The [exp_match_ex1] and [exp_match_ex2] exercises below ask you
--     to prove that the constructors given in the inductive declaration
--     and the ones that would arise from a more literal transcription of
--     the intuition is indeed equivalent.)
-- 둘째, [Union]과 [Star]의 직관적 설명은 각각 두 생성자에 나누어 담았다. [Union]에는 [MUnionL]과
-- [MUnionR], [Star]에는 [MStar0]과 [MStarApp]이 대응한다. 결과는 처음의 설명과 논리적으로 동치이고
-- Rocq에서 다루기는 더 편하다. [exp_match]가 재귀적으로 나타나는 부분이 생성자의 직접 인자가 되어
-- 증거에 귀납법을 적용하기 쉽기 때문이다. 아래의 [exp_match_ex1]과 [exp_match_ex2]에서 이 정의의
-- 생성자들이 직관을 문자 그대로 옮긴 규칙들과 동치임을 직접 증명한다.
--
--     Let's illustrate these rules with a few examples. *)
-- 몇 가지 예로 규칙의 쓰임을 보자.
--
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
--
-- Example reg_exp_ex1 : [1] =~ Char 1.
-- Proof.
--   apply MChar.
-- Qed.
--
-- Example reg_exp_ex2 : [1; 2] =~ App (Char 1) (Char 2).
-- Proof.
--   apply (MApp [1]).
--   - apply MChar.
--   - apply MChar.
-- Qed.
--
-- (** (Notice how the last example applies [MApp] to the string
--     [[1]] directly.  Since the goal mentions [[1; 2]] instead of
--     [[1] ++ [2]], Rocq wouldn't be able to figure out how to split
--     the string on its own.)
-- (마지막 예제에서 [MApp]에 문자열 [[1]]을 직접 지정한 이유를 살펴보자. 목표에는 [[1] ++ [2]]가
-- 아니라 [[1; 2]]가 나타나므로, Rocq는 문자열을 어디서 나눌지 스스로 알아낼 수 없다.)
--
--     Using [inversion], we can also show that certain strings do _not_
--     match a regular expression: *)
-- [inversion]을 사용하면 어떤 문자열이 정규 표현식과 일치하지 _않음_도 보일 수 있다.
--
-- Example reg_exp_ex3 : ~ ([1; 2] =~ Char 1).
-- Proof.
--   intros H. inversion H.
-- Qed.
--
-- (** We can define helper functions for writing down regular
--     expressions. The [reg_exp_of_list] function constructs a regular
--     expression that matches exactly the string that it receives as an
--     argument: *)
-- 정규 표현식을 작성하기 위한 보조 함수를 정의할 수 있다. [reg_exp_of_list]는 인자로 받은
-- 문자열하고만 일치하는 정규 표현식을 만든다.
--
-- Fixpoint reg_exp_of_list {T} (l : list T) :=
--   match l with
--   | [] => EmptyStr
--   | x :: l' => App (Char x) (reg_exp_of_list l')
--   end.
--
-- Example reg_exp_ex4 : [1; 2; 3] =~ reg_exp_of_list [1; 2; 3].
-- Proof.
--   simpl. apply (MApp [1]).
--   { apply MChar. }
--   apply (MApp [2]).
--   { apply MChar. }
--   apply (MApp [3]).
--   { apply MChar. }
--   apply MEmpty.
-- Qed.
--
-- (** We can also prove general facts about [exp_match].  For instance,
--     the following lemma shows that every string [s] matched by [re]
--     is also matched by [Star re]. *)
-- [exp_match]에 관한 일반적인 사실도 증명할 수 있다. 예를 들어 다음 보조정리는 [re]와 일치하는
-- 모든 문자열 [s]가 [Star re]와도 일치함을 보인다.

theorem reg_exp_ex1 : Matches [1] (.char 1) := .char 1

#check ([1] =~ RegExp.char 1)
theorem reg_exp_ex2 : Matches [1,2] (.app (.char 1) (.char 2)) := .app (.char 1) (.char 2)
private theorem matches_char_eq {s : List α} {a : α} (h : Matches s (.char a)) :
    s = [a] := by
  cases h
  rfl

theorem reg_exp_ex3 : ¬Matches [1,2] (.char 1) := by
  intro h
  have impossible := matches_char_eq h
  simp at impossible
def reg_exp_of_list : List α → RegExp α
  | [] => .eps
  | x::xs => .app (.char x) (reg_exp_of_list xs)
theorem reg_exp_ex4 : Matches [1,2,3] (reg_exp_of_list [1,2,3]) := .app (.char 1) (.app (.char 2) (.app (.char 3) .eps))

--
-- Lemma MStar1 :
--   forall T s (re : reg_exp T) ,
--     s =~ re ->
--     s =~ Star re.
-- Proof.
--   intros T s re H.
--   rewrite <- (app_nil_r _ s).
--   apply MStarApp.
--   - apply H.
--   - apply MStar0.
-- Qed.
--

theorem MStar1 {r : RegExp α} (h : Matches s r) : Matches s (.star r) := by
  simpa using (Matches.starApp h (.star0 r))

-- (** (Note the use of [app_nil_r] to change the goal of the theorem to
--     exactly the shape expected by [MStarApp].) *)
-- [app_nil_r]를 사용해 정리의 목표를 [MStarApp]이 요구하는 정확한 형태로 바꾸는 부분을 살펴보자.
--
-- (** **** Exercise: 3 stars, standard (exp_match_ex1)
-- **** 연습문제: 별 3개, 표준 (exp_match_ex1)
--
--     The following lemmas show that the intuition about matching given
--     at the beginning of the chapter can be obtained from the formal
-- 다음 보조정리들은 장 앞부분에서 설명한 일치의 직관적인 성질이 형식적 귀납 정의에서 따라온다는
-- 것을 보여 준다.
--     inductive definition. *)
--
-- Lemma EmptySet_is_empty : forall T (s : list T),
--   ~ (s =~ EmptySet).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Lemma MUnion' : forall T (s : list T) (re1 re2 : reg_exp T),
--   s =~ re1 \/ s =~ re2 ->
--   s =~ Union re1 re2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** The next lemma is stated in terms of the [fold] function from the
--     [Poly] chapter: If [ss : list (list T)] represents a sequence of
--     strings [s1, ..., sn], then [fold app ss []] is the result of
--     concatenating them all together. *)
-- 다음 보조정리는 [Poly] 장의 [fold]로 서술한다. [ss : list (list T)]가 문자열 열 [s1, ..., sn]을
-- 나타낼 때 [fold app ss []]는 이 문자열을 순서대로 모두 이은 결과다.
--
-- Lemma MStar' : forall T (ss : list (list T)) (re : reg_exp T),
--   (forall s, In s ss -> s =~ re) ->
--   fold app ss [] =~ Star re.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (EmptyStr_not_needed)
-- **** 연습문제: 별 2개, 표준, 선택 (EmptyStr_not_needed)
--
--     It turns out that the [EmptyStr] constructor is actually not
--    needed, since the regular expression matching the empty string can
--    also be defined from [Star] and [EmptySet]: *)
-- 빈 문자열과 일치하는 정규 표현식은 [Star]와 [EmptySet]만으로도 정의할 수 있다. 따라서 [EmptyStr]
-- 생성자는 사실 필수가 아니다.
-- Definition EmptyStr' {T:Type} := @Star T (EmptySet).
--

theorem EmptySet_is_empty (s : List α) : ¬ Matches s .emptySet := by sorry
theorem MUnion' {s : List α} {r t : RegExp α} : Matches s r ∨ Matches s t → Matches s (.union r t) := by sorry
theorem MStar' (ss : List (List α)) (r : RegExp α) :
    (∀ s ∈ ss, Matches s r) → Matches ss.flatten (.star r) := by sorry
def EmptyStr' : RegExp α := .star .emptySet

-- (** State and prove that this [EmptyStr'] definition matches exactly
--    the same strings as the [EmptyStr] constructor. *)
-- 이렇게 정의한 [EmptyStr']가 [EmptyStr] 생성자와 정확히 같은 문자열들에 일치한다는 사실을
-- 서술하고 증명하라.
--
-- (* FILL IN HERE
--
--     [] *)

theorem EmptyStr'_equiv (s : List α) : Matches s EmptyStr' ↔ Matches s .eps := by sorry

--
-- (** Since the definition of [exp_match] has a recursive
--     structure, we might expect that proofs involving regular
--     expressions will often require induction on evidence. *)
-- [exp_match]는 재귀적 구조로 정의되므로 정규 표현식에 관한 증명에는 증거에 대한 귀납법이 자주
-- 필요할 것으로 예상할 수 있다.
--
-- (** For example, suppose we want to prove the following intuitive
--     fact that is true in our simple setting: If a string [s] is matched
--     by a regular expression [re], then all elements of [s] must occur
--     as character literals somewhere in [re].
-- 예를 들어 지금의 간단한 설정에서는 다음 직관적 사실이 성립한다. 문자열 [s]가 정규 표현식 [re]와
-- 일치하면 [s]의 모든 원소는 [re] 어딘가에 문자 리터럴로 나타난다.
--
--     To state this as a theorem, we first define a function [re_chars]
--     that lists all characters that occur in a regular expression: *)
-- 이를 정리로 서술하기 위해 먼저 정규 표현식에 등장하는 모든 문자를 나열하는 함수 [re_chars]를
-- 정의한다.
--
-- Fixpoint re_chars {T} (re : reg_exp T) : list T :=
--   match re with
--   | EmptySet => []
--   | EmptyStr => []
--   | Char x => [x]
--   | App re1 re2 => re_chars re1 ++ re_chars re2
--   | Union re1 re2 => re_chars re1 ++ re_chars re2
--   | Star re => re_chars re
--   end.
--
-- (** Now, the main theorem: *)
-- 이제 증명할 정리는 다음과 같다.
--

def re_chars : RegExp α → List α
  | .emptySet | .eps => []
  | .char x => [x]
  | .app l r | .union l r => re_chars l ++ re_chars r
  | .star r => re_chars r

-- Theorem in_re_match : forall T (s : list T) (re : reg_exp T) (x : T),
--   s =~ re ->
--   In x s ->
--   In x (re_chars re).
-- Proof.
--   intros T s re x Hmatch Hin.
--   induction Hmatch
--     as [| x'
--         | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--         | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--         | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2].
--   (* WORKED IN CLASS *)
--   - (* MEmpty *)
--     simpl in Hin. destruct Hin.
--   - (* MChar *)
--     simpl. simpl in Hin.
--     apply Hin.
--   - (* MApp *)
--     simpl.
--
-- (** Something interesting happens in the [MApp] case.  We obtain
--     _two_ induction hypotheses: One that applies when [x] occurs in
--     [s1] (which is matched by [re1]), and a second one that applies when [x]
--     occurs in [s2] (matched by [re2]). *)
-- [MApp]의 경우에는 귀납 가설이 _두 개_ 생긴다. 하나는 [x]가 [re1]과 일치하는 문자열 [s1]에 들어
-- 있을 때 사용하고, 다른 하나는 [x]가 [re2]와 일치하는 [s2]에 들어 있을 때 사용한다.
--
--     rewrite In_app_iff in *.
--     destruct Hin as [Hin | Hin].
--     + (* In x s1 *)
--       left. apply (IH1 Hin).
--     + (* In x s2 *)
--       right. apply (IH2 Hin).
--   - (* MUnionL *)
--     simpl. rewrite In_app_iff.
--     left. apply (IH Hin).
--   - (* MUnionR *)
--     simpl. rewrite In_app_iff.
--     right. apply (IH Hin).
--   - (* MStar0 *)
--     destruct Hin.
--   - (* MStarApp *)
--     simpl.
--
-- (** Here again we get two induction hypotheses, and they illustrate
--     why we need induction on evidence for [exp_match], rather than
--     induction on the regular expression [re]: The latter would only
--     provide an induction hypothesis for strings that match [re], which
--     would not allow us to reason about the case [In x s2], where [s2]
--     only matches [Star re] not [re]. *)
-- 여기서도 귀납 가설이 두 개 생긴다. 이 경우를 보면 왜 정규 표현식 [re] 대신 [exp_match]의 증거에
-- 귀납법을 적용해야 하는지 알 수 있다. [re]에 귀납법을 쓰면 [re]와 일치하는 문자열에 대한 가설만
-- 얻는다. 그러면 [s2]가 [re] 자체가 아닌 [Star re]와만 일치할 수 있는 [In x s2]의 경우를 다룰 수
-- 없다.
--
--     rewrite In_app_iff in Hin.
--     destruct Hin as [Hin | Hin].
--     + (* In x s1 *)
--       apply (IH1 Hin).
--     + (* In x s2 *)
--       apply (IH2 Hin).
-- Qed.
--

theorem in_re_match {s : List α} {r : RegExp α} (h : Matches s r) (x : α) :
    x ∈ s → x ∈ re_chars r := by
  induction h with
  | eps | star0 => simp
  | char => exact id
  | app _ _ ih₁ ih₂ =>
    simp only [re_chars, List.mem_append]
    exact Or.imp ih₁ ih₂
  | unionL _ ih =>
    simp only [re_chars, List.mem_append]
    exact fun hx => Or.inl (ih hx)
  | unionR _ ih =>
    simp only [re_chars, List.mem_append]
    exact fun hx => Or.inr (ih hx)
  | starApp _ _ ih₁ ih₂ =>
    simp only [re_chars, List.mem_append] at *
    exact fun hx => hx.elim ih₁ ih₂

-- (** **** Exercise: 4 stars, standard (re_not_empty)
-- **** 연습문제: 별 4개, 표준 (re_not_empty)
--
--     Write a recursive function [re_not_empty] that tests whether a
--     regular expression matches some string. Prove that your function
--     is correct. *)
-- 정규 표현식과 일치하는 문자열이 하나라도 있는지 판정하는 재귀 함수 [re_not_empty]를 작성하고
-- 올바름을 증명하라.
--
-- Fixpoint re_not_empty {T : Type} (re : reg_exp T) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Lemma re_not_empty_correct : forall T (re : reg_exp T),
--   (exists s, s =~ re) <-> re_not_empty re = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

def re_not_empty : RegExp α → Bool := by sorry
theorem re_not_empty_correct (r : RegExp α) : (∃ s, Matches s r) ↔ re_not_empty r = true := by sorry

--
-- (* ================================================================= *)
-- (** ** The [remember] Tactic *)
-- ** [remember] 전술
--
-- (** One potentially confusing feature of the [induction] tactic is
--     that it will let you try to perform an induction over a term that
--     isn't sufficiently general.  The effect of this is to lose
--     information (much as [destruct] without an [eqn:] clause can do),
--     and leave you unable to complete the proof.  Here's an example: *)
-- [induction]은 귀납 대상이 충분히 일반적이지 않아도 적용을 시도할 수 있어서 주의가 필요하다. 이때
-- [eqn:] 없는 [destruct]에서처럼 정보를 잃어 증명을 끝내지 못할 수 있다. 다음 예를 보자.
--
-- Lemma star_app: forall T (s1 s2 : list T) (re : reg_exp T),
--   s1 =~ Star re ->
--   s2 =~ Star re ->
--   s1 ++ s2 =~ Star re.
-- Proof.
--   intros T s1 s2 re H1.
--
-- (** Now, just doing an [inversion] on [H1] won't get us very far in
--     the recursive cases. (Try it!). So we need induction (on
--     evidence). Here is a naive first attempt. *)
-- 재귀적인 경우까지 처리하려면 [H1]에 [inversion]만 적용해서는 부족하다. 직접 시도해 보자. 증거에
-- 대한 귀납법이 필요한데, 우선 가장 단순한 방법으로 접근해 보자.
--
--   induction H1
--     as [|x'|s1 re1 s2' re2 Hmatch1 IH1 Hmatch2 IH2
--         |s1 re1 re2 Hmatch IH|re1 s2' re2 Hmatch IH
--         |re''|s1 s2' re'' Hmatch1 IH1 Hmatch2 IH2].
--
-- (** But now, although we get seven cases (as we would expect
--     from the definition of [exp_match]), we have lost a very important
--     bit of information from [H1]: the fact that [s1] matched something
--     of the form [Star re].  This means that we have to give proofs for
--     _all_ seven constructors of this definition, even though all but
--     two of them ([MStar0] and [MStarApp]) are contradictory.  We can
--     still get the proof to go through for a few constructors, such as
--     [MEmpty]... *)
-- [exp_match]의 정의에서 예상한 대로 일곱 경우가 생겼지만, [H1]의 중요한 정보 하나가 사라졌다.
-- [s1]이 [Star re] 꼴의 표현식과 일치했다는 사실이다. 실제로 가능한 생성자는 [MStar0]과 [MStarApp]뿐인데도
-- 이제 _일곱_ 생성자 모두에 대해 증명을 해야 한다. [MEmpty]처럼 그 상태에서도 진행할 수 있는
-- 경우가 있기는 하다.
--
--   - (* MEmpty *)
--     simpl. intros H. apply H.
--
-- (** ... but most cases get stuck.  For [MChar], for instance, we
--     must show
-- 하지만 대부분은 막힌다. 예를 들어 [MChar]의 경우에는 다음을 보여야 한다.
--
--       s2     =~ Char x' ->
--       x'::s2 =~ Char x'
--
--     which is clearly impossible. *)
-- 이는 불가능하다.
--
--   - (* MChar. *) intros H. simpl. (* Stuck... *)
-- Abort.
--
-- Star라는 인덱스를 일반화하면서 등식을 버리면 char 생성자에서 이 결론이 필요하다.
#check_failure (show ∀ (x : Nat) (t : List Nat),
    Matches t (.char x) → Matches (x::t) (.char x) from by
  intro x t ht
  cases ht
  constructor)

-- (** The problem here is that [induction] over a Prop hypothesis only
--     works properly with hypotheses that are "fully general," i.e.,
--     ones in which all the arguments are just variables, as opposed to more
--     specific expressions like [Star re].
-- 문제는 [Prop] 가정에 대한 [induction]이 ‘충분히 일반적인’ 가정에서만 제대로 작동한다는 데 있다.
-- 가정의 인자들이 [Star re] 같은 구체적인 식이 아니라 모두 변수여야 한다.
--
--     (In this respect, [induction] on evidence behaves more like
--     [destruct]-without-[eqn:] than like [inversion].)
-- 이 점에서 증거에 대한 [induction]은 [inversion]보다는 [eqn:] 없는 [destruct]와 비슷하다.
--
--     A possible, but awkward, way to solve this problem is "manually
--     generalizing" over the problematic expressions by adding
--     explicit equality hypotheses to the lemma: *)
-- 다소 번거롭지만 문제를 해결하는 한 방법은 보조정리에 등식 가정을 명시적으로 추가해 문제의 식을
-- 직접 일반화하는 것이다.
--
-- Lemma star_app: forall T (s1 s2 : list T) (re re' : reg_exp T),
--   re' = Star re ->
--   s1 =~ re' ->
--   s2 =~ Star re ->
--   s1 ++ s2 =~ Star re.
--
-- (** We can now proceed by performing induction over evidence
--     directly, because the argument to the first hypothesis is
--     sufficiently general, which means that we can discharge most cases
--     by inverting the [re' = Star re] equality in the context.
-- 이제 첫 번째 가정의 인자가 충분히 일반적이므로 증거에 곧바로 귀납법을 적용할 수 있다. 문맥의
-- 등식 [re' = Star re]에 역전을 적용하면 대부분의 경우가 해결된다.
--
--     This works, but it makes the statement of the lemma a bit ugly.
--     Fortunately, there is a better way... *)
-- 이 방법도 작동하지만 보조정리의 서술이 다소 복잡해진다. 다행히 더 나은 방법이 있다.
-- Abort.
--
-- (** The tactic [remember e as x eqn:Eq] causes Rocq to (1) replace all
--     occurrences of the expression [e] by the variable [x], and (2) add
--     an equation [Eq : x = e] to the context.  Here's how we can use it
--     to show the above result: *)
-- [remember e as x eqn:Eq] 전술을 쓰면 Rocq는 (1) 식 [e]가 나타나는 모든 곳을 변수 [x]로 바꾸고,
-- (2) 등식 [Eq : x = e]를 문맥에 추가한다. 위의 결과를 증명할 때는 다음과 같이 사용한다.
--
-- Lemma star_app: forall T (s1 s2 : list T) (re : reg_exp T),
--   s1 =~ Star re ->
--   s2 =~ Star re ->
--   s1 ++ s2 =~ Star re.
-- Proof.
--   intros T s1 s2 re H1.
--   remember (Star re) as re' eqn:Eq.
--
-- (** We now have [Eq : re' = Star re]. *)
-- 이제 문맥에 [Eq : re' = Star re]가 있다.
--
--   induction H1
--     as [|x'|s1 re1 s2' re2 Hmatch1 IH1 Hmatch2 IH2
--         |s1 re1 re2 Hmatch IH|re1 s2' re2 Hmatch IH
--         |re''|s1 s2' re'' Hmatch1 IH1 Hmatch2 IH2].
--
-- (** The [Eq] is contradictory in most cases, allowing us to
--     conclude immediately. *)
-- 대부분의 경우에는 [Eq] 자체가 모순이므로 즉시 끝낼 수 있다.
--
--   - (* MEmpty *)  discriminate.
--   - (* MChar *)   discriminate.
--   - (* MApp *)    discriminate.
--   - (* MUnionL *) discriminate.
--   - (* MUnionR *) discriminate.
--
-- (** The interesting cases are those that correspond to [Star]. *)
-- 남아서 살펴볼 만한 경우는 [Star]에 해당하는 경우들이다.
--
--   - (* MStar0 *)
--     intros H. apply H.
--
--   - (* MStarApp *)
--     intros H1. rewrite <- app_assoc.
--     apply MStarApp.
--     + apply Hmatch1.
--     + apply IH2.
--       * apply Eq.
--       * apply H1.
--
-- (** Note that the induction hypothesis [IH2] on the [MStarApp] case
--     mentions an additional premise [Star re'' = Star re], which
--     results from the equality generated by [remember]. *)
-- [MStarApp]의 귀납 가설 [IH2]에 전제 [Star re'' = Star re]가 추가되었다. 이는 [remember]가 생성한
-- 등식에서 온 것이다.

private theorem star_append_aux {u : RegExp α} {s : List α} (h : Matches s u) :
    ∀ r, u = .star r → ∀ t, Matches t (.star r) → Matches (s++t) (.star r) := by
  induction h with
  | eps | char | app | unionL | unionR => intro r e; cases e
  | star0 => intro r e t ht; cases e; exact ht
  | starApp hs _ _ ih =>
    intro r e t ht
    cases e
    simpa [List.append_assoc] using Matches.starApp hs (ih _ rfl t ht)

theorem star_app {s t : List α} {r : RegExp α}
    (hs : Matches s (.star r)) (ht : Matches t (.star r)) : Matches (s++t) (.star r) :=
  star_append_aux hs r rfl t ht

-- Qed.
--
-- (** **** Exercise: 4 stars, standard, optional (exp_match_ex2) *)
-- **** 연습문제: 별 4개, 표준, 선택 (exp_match_ex2)
--
-- (** The [MStar''] lemma below (combined with its converse, the
--     [MStar'] exercise above), shows that our definition of [exp_match]
--     for [Star] is equivalent to the informal one given previously. *)
-- 아래의 [MStar'']와 그 역방향인 앞의 연습문제 [MStar']를 합치면 [Star]에 대한 [exp_match]의
-- 정의가 앞서 비형식적으로 설명한 것과 동치임을 알 수 있다.
--
-- Lemma MStar'' : forall T (s : list T) (re : reg_exp T),
--   s =~ Star re ->
--   exists ss : list (list T),
--     s = fold app ss []
--     /\ forall s', In s' ss -> s' =~ re.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem MStar'' {s : List α} {r : RegExp α} :
    Matches s (.star r) → ∃ ss : List (List α), s = ss.flatten ∧ ∀ t ∈ ss, Matches t r := by sorry

-- (* ================================================================= *)
-- (** ** The "Weak" Pumping Lemma *)
-- ** 약한 펌핑 보조정리
--
-- (** One of the first really interesting theorems in the theory of
--     regular expressions is the so-called _pumping lemma_, which
--     states, informally, that any sufficiently long string [s] matching
--     a regular expression [re] can be "pumped" by repeating some middle
--     section of [s] an arbitrary number of times to produce a new
--     string also matching [re].  For the sake of simplicity, this
--     exercise considers a slightly weaker theorem than is usually
--     stated in courses on automata theory -- hence the name
--     [weak_pumping].  The stronger one can be found below.
-- 정규 표현식 이론에서 처음 만나는 흥미로운 정리 중 하나가 _펌핑 보조정리_다. 비형식적으로 말하면,
-- 정규 표현식 [re]와 일치하는 충분히 긴 문자열 [s]에는 중간의 한 부분을 몇 번이든 반복해도 여전히
-- [re]와 일치하게 되는 부분이 있다. 이를 문자열을 ‘펌핑한다’고 한다. 이 연습문제에서는 간단히 하기
-- 위해 오토마타 이론 수업에서 흔히 다루는 정리보다 조금 약한 형태를 먼저 다룬다. 그래서 이름이
-- [weak_pumping]이다. 더 강한 형태는 아래에 나온다.
--
--     To get started, we need to define "sufficiently long."  Since we
--     are working in a constructive logic, we actually need to be able
--     to _calculate_, for each regular expression [re], a minimum length
--     for strings [s] to guarantee "pumpability." *)
-- 먼저 ‘충분히 길다’는 말부터 정의해야 한다. 구성적 논리에서 작업하고 있으므로 각 정규 표현식 [re]에
-- 대해 문자열 [s]의 펌핑 가능성을 보장하는 최소 길이 기준을 실제로 _계산_할 수 있어야 한다.
--
-- Module Pumping.
--
-- Fixpoint pumping_constant {T} (re : reg_exp T) : nat :=
--   match re with
--   | EmptySet => 1
--   | EmptyStr => 1
--   | Char _ => 2
--   | App re1 re2 =>
--       pumping_constant re1 + pumping_constant re2
--   | Union re1 re2 =>
--       pumping_constant re1 + pumping_constant re2
--   | Star r => pumping_constant r
--   end.
--

def pumping_constant : RegExp α → Nat
  | .emptySet | .eps => 1
  | .char _ => 2
  | .app l r | .union l r => pumping_constant l + pumping_constant r
  | .star r => pumping_constant r

-- (** You may find these lemmas about the pumping constant useful when
--     proving the pumping lemma below. *)
-- 아래에서 펌핑 보조정리를 증명할 때 펌핑 상수에 관한 다음 보조정리들이 유용할 수 있다.
--
-- Lemma pumping_constant_ge_1 :
--   forall T (re : reg_exp T),
--     pumping_constant re >= 1.
-- Proof.
--   intros T re. induction re.
--   - (* EmptySet *)
--     apply le_n.
--   - (* EmptyStr *)
--     apply le_n.
--   - (* Char *)
--     apply le_S. apply le_n.
--   - (* App *)
--     simpl.
--     apply le_trans with (n:=pumping_constant re1).
--     apply IHre1. apply le_plus_l.
--   - (* Union *)
--     simpl.
--     apply le_trans with (n:=pumping_constant re1).
--     apply IHre1. apply le_plus_l.
--   - (* Star *)
--     simpl. apply IHre.
-- Qed.
--
-- Lemma pumping_constant_0_false :
--   forall T (re : reg_exp T),
--     pumping_constant re = 0 -> False.
-- Proof.
--   intros T re H.
--   assert (Hp1 : pumping_constant re >= 1).
--   { apply pumping_constant_ge_1. }
--   rewrite H in Hp1. inversion Hp1.
-- Qed.
--
-- (** Next, it is useful to define an auxiliary function that repeats a
--     string (appends it to itself) some number of times. *)
-- 이제 문자열을 지정한 횟수만큼 반복해 이어 붙이는 보조 함수를 정의해 두면 편리하다.

theorem pumping_constant_ge_1 (r : RegExp α) : 1 ≤ pumping_constant r := by
  induction r <;> simp_all [pumping_constant] <;> omega
theorem pumping_constant_0_false (r : RegExp α) : pumping_constant r = 0 → False := by
  have h := pumping_constant_ge_1 r
  omega

--
-- Fixpoint napp {T} (n : nat) (l : list T) : list T :=
--   match n with
--   | 0 => []
--   | S n' => l ++ napp n' l
--   end.
--
-- (** This auxiliary lemma might also be useful in your proof of the
--     pumping lemma. *)
-- 다음 보조정리도 펌핑 보조정리의 증명에 도움이 될 수 있다.
--
-- Lemma napp_plus: forall T (n m : nat) (l : list T),
--   napp (n + m) l = napp n l ++ napp m l.
-- Proof.
--   intros T n m l.
--   induction n as [|n IHn].
--   - reflexivity.
--   - simpl. rewrite IHn, app_assoc. reflexivity.
-- Qed.

def napp (n : Nat) (s : List α) : List α :=
  match n with
  | 0 => []
  | k+1 => s ++ napp k s
theorem napp_plus (n m : Nat) (s : List α) : napp (n+m) s = napp n s ++ napp m s := by
  induction n with
  | zero => simp [napp]
  | succ k ih => simp [Nat.succ_add,napp,ih,List.append_assoc]

--
-- Lemma napp_star :
--   forall T m s1 s2 (re : reg_exp T),
--     s1 =~ re -> s2 =~ Star re ->
--     napp m s1 ++ s2 =~ Star re.
-- Proof.
--   intros T m s1 s2 re Hs1 Hs2.
--   induction m.
--   - simpl. apply Hs2.
--   - simpl. rewrite <- app_assoc.
--     apply MStarApp.
--     + apply Hs1.
--     + apply IHm.
-- Qed.
--

theorem napp_star {r : RegExp α} (m : Nat) (h : Matches s r) (hs : Matches t (.star r)) :
    Matches (napp m s ++ t) (.star r) := by
  induction m with
  | zero => exact hs
  | succ _ ih => simpa [napp,List.append_assoc] using Matches.starApp h ih

-- (** The (weak) pumping lemma itself says that, if [s =~ re] and if the
--     length of [s] is at least the pumping constant of [re], then [s]
--     can be split into three substrings [s1 ++ s2 ++ s3] in such a way
--     that [s2] can be repeated any number of times and the result, when
--     combined with [s1] and [s3], will still match [re].  Since [s2] is
--     also guaranteed not to be the empty string, this gives us
--     a (constructive!) way to generate strings matching [re] that are
--     as long as we like. *)
-- 약한 펌핑 보조정리의 내용은 다음과 같다. [s =~ re]이고 [s]의 길이가 [re]의 펌핑 상수 이상이면,
-- [s]를 [s1 ++ s2 ++ s3]라는 세 부분으로 나눌 수 있다. 이때 [s2]를 몇 번이든 반복해 [s1]과 [s3]
-- 사이에 넣어도 결과는 여전히 [re]와 일치한다. 또한 [s2]가 빈 문자열이 아님이 보장되므로 [re]와
-- 일치하면서 원하는 만큼 긴 문자열을 실제로 만들어 낼 수 있다. 즉 구성적인 방법을 얻는다.
--
-- (** This proof is quite long, so to make it more tractable we've
--     broken it up into a number of sub-proofs, which we then assemble
--     to prove the main lemma.
-- 증명이 꽤 길어서 여러 개의 작은 증명으로 나누었다. 마지막에 이들을 모아 본래의 보조정리를
-- 증명한다.
--
--     Your job is to complete the proofs of the helper lemmas; the main
--     lemma relies on these. Several of the lemmas about [le] that were
--     in an optional exercise earlier in this chapter may be useful here
--     -- in particular, [lt_ge_cases] and [plus_le]. *)
-- 할 일은 본래의 정리가 의존하는 각 보조정리의 증명을 완성하는 것이다. 앞선 선택 연습문제에서 다룬
-- [le]의 성질 중 특히 [lt_ge_cases]와 [plus_le]가 도움이 될 수 있다.
--
-- (** **** Exercise: 2 stars, standard (weak_pumping_char) *)
-- **** 연습문제: 별 2개, 표준 (weak_pumping_char)
-- Lemma weak_pumping_char : forall (T : Type) (x : T),
--   pumping_constant (Char x) <= length [x] ->
--   exists s1 s2 s3 : list T,
--     [x] = s1 ++ s2 ++ s3 /\
--     s2 <> [ ] /\
--     (forall m : nat, s1 ++ napp m s2 ++ s3 =~ Char x).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

def Pumpable (s : List α) (r : RegExp α) : Prop :=
  pumping_constant r ≤ s.length → ∃ a b c, s = a ++ b ++ c ∧ b ≠ [] ∧
    ∀ m, Matches (a ++ napp m b ++ c) r
theorem weak_pumping_char (x : α) : Pumpable [x] (.char x) := by sorry

--
-- (** **** Exercise: 3 stars, standard (weak_pumping_app) *)
-- **** 연습문제: 별 3개, 표준 (weak_pumping_app)
-- Lemma weak_pumping_app : forall (T : Type)
--                          (s1 s2 : list T) (re1 re2 : reg_exp T),
--   s1 =~ re1 ->
--   s2 =~ re2 ->
--   (pumping_constant re1 <= length s1 ->
--   exists s2 s3 s4 : list T,
--     s1 = s2 ++ s3 ++ s4 /\
--     s3 <> [ ] /\
--     (forall m : nat, s2 ++ napp m s3 ++ s4 =~ re1)) ->
--   (pumping_constant re2 <= length s2 ->
--     exists s1 s3 s4 : list T,
--       s2 = s1 ++ s3 ++ s4 /\
--       s3 <> [ ] /\
--       (forall m : nat, s1 ++ napp m s3 ++ s4 =~ re2)) ->
--   pumping_constant (App re1 re2) <= length (s1 ++ s2) ->
--   exists s0 s3 s4 : list T,
--     s1 ++ s2 = s0 ++ s3 ++ s4 /\
--     s3 <> [ ] /\
--     (forall m : nat, s0 ++ napp m s3 ++ s4 =~ App re1 re2).
-- Proof.
--   simpl. intros T s1 s2 re1 re2 Hmatch1 Hmatch2 IH1 IH2 Hlen.
--   assert (H : pumping_constant re1 <= length s1 \/
--               pumping_constant re2 <= length s2).
--   {
--     (* FILL IN HERE *) admit.
--   }
--   (* FILL IN HERE *) Admitted.

theorem weak_pumping_app {s t : List α} {r u : RegExp α} : Matches s r → Matches t u →
    Pumpable s r → Pumpable t u → Pumpable (s++t) (.app r u) := by
  intro hs ht ih₁ ih₂ hlen
  have henough : pumping_constant r ≤ s.length ∨ pumping_constant u ≤ t.length := by
    sorry
  sorry

-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (weak_pumping_union_l) *)
-- **** 연습문제: 별 3개, 표준 (weak_pumping_union_l)
-- Lemma weak_pumping_union_l : forall T (s1 : list T) (re1 re2 : reg_exp T),
--   s1 =~ re1 ->
--   (pumping_constant re1 <= length s1 ->
--     exists s2 s3 s4 : list T,
--       s1 = s2 ++ s3 ++ s4 /\
--       s3 <> [ ] /\
--       (forall m : nat, s2 ++ napp m s3 ++ s4 =~ re1)) ->
--   pumping_constant (Union re1 re2) <= length s1 ->
--   exists s0 s2 s3 : list T,
--     s1 = s0 ++ s2 ++ s3 /\
--     s2 <> [ ] /\
--     (forall m : nat, s0 ++ napp m s2 ++ s3 =~ Union re1 re2).
-- Proof.
--   simpl. intros T s1 re1 re2 Hmatch IH Hlen.
--   assert (H : pumping_constant re1 <= length s1).
--   {
--     (* FILL IN HERE *) admit.
--   }
--   (* FILL IN HERE *) Admitted.

theorem weak_pumping_union_l {s : List α} {r u : RegExp α} :
    Matches s r → Pumpable s r → Pumpable s (.union r u) := by
  intro hs ih hlen
  have henough : pumping_constant r ≤ s.length := by
    sorry
  sorry

-- (** [] *)
--
-- Lemma weak_pumping_union_r : forall T (s2 : list T) (re1 re2 : reg_exp T),
--   s2 =~ re2 ->
--   (pumping_constant re2 <= length s2 ->
--     exists s1 s3 s4 : list T,
--       s2 = s1 ++ s3 ++ s4 /\
--       s3 <> [ ] /\
--       (forall m : nat, s1 ++ napp m s3 ++ s4 =~ re2)) ->
--   pumping_constant (Union re1 re2) <= length s2 ->
--   exists s1 s0 s3 : list T,
--     s2 = s1 ++ s0 ++ s3 /\
--     s0 <> [ ] /\
--     (forall m : nat, s1 ++ napp m s0 ++ s3 =~ Union re1 re2).
-- Proof.
--   (* Symmetric to the previous... *)
-- 앞의 경우와 대칭이다.
--   (* FILL IN HERE *) Admitted.
--

theorem weak_pumping_union_r {s : List α} {r u : RegExp α} :
    Matches s u → Pumpable s u → Pumpable s (.union r u) := by sorry

-- (** **** Exercise: 2 stars, standard, optional (weak_pumping_star_zero) *)
-- **** 연습문제: 별 2개, 표준, 선택 (weak_pumping_star_zero)
-- Lemma weak_pumping_star_zero : forall T (re : reg_exp T),
--   pumping_constant (Star re) <= @length T [] ->
--   exists s1 s2 s3 : list T,
--     [ ] = s1 ++ s2 ++ s3 /\
--     s2 <> [ ] /\
--     (forall m : nat, s1 ++ napp m s2 ++ s3 =~ Star re).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem weak_pumping_star_zero (r : RegExp α) : Pumpable [] (.star r) := by sorry

-- (** **** Exercise: 4 stars, standard, optional (weak_pumping_star_app)
-- **** 연습문제: 별 4개, 표준, 선택 (weak_pumping_star_app)
--
--     (You may also want the [plus_le_cases] lemma here.) *)
-- 여기서는 [plus_le_cases] 보조정리도 유용할 수 있다.
--
-- Lemma weak_pumping_star_app : forall T (s1 s2 : list T) (re : reg_exp T),
--   s1 =~ re ->
--   s2 =~ Star re ->
--   (pumping_constant re <= length s1 ->
--     exists s2 s3 s4 : list T,
--       s1 = s2 ++ s3 ++ s4
--       /\ s3 <> [ ] /\
--       (forall m : nat, s2 ++ napp m s3 ++ s4 =~ re)) ->
--   (pumping_constant (Star re) <= length s2 ->
--     exists s1 s3 s4 : list T,
--       s2 = s1 ++ s3 ++ s4 /\
--       s3 <> [ ] /\
--       (forall m : nat, s1 ++ napp m s3 ++ s4 =~ Star re)) ->
--   pumping_constant (Star re) <= length (s1 ++ s2) ->
--   exists s0 s3 s4 : list T,
--     s1 ++ s2 = s0 ++ s3 ++ s4 /\
--     s3 <> [ ] /\
--     (forall m : nat, s0 ++ napp m s3 ++ s4 =~ Star re).
-- Proof.
--   simpl. intros T s1 s2 re Hmatch1 Hmatch2 IH1 IH2 Hlen.
--   rewrite app_length in *.
--   assert (Hs1re1 : length s1 = 0
--                 \/ (length s1 <> 0 /\ length s1 < pumping_constant re)
--                 \/ pumping_constant re <= length s1).
--   {
--     destruct s1 as [| h s1'].
--     - (* FILL IN HERE *) admit.
--     - (* FILL IN HERE *) admit.
--   }
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem weak_pumping_star_app {s t : List α} {r : RegExp α} : Matches s r → Matches t (.star r) →
    Pumpable s r → Pumpable t (.star r) → Pumpable (s++t) (.star r) := by
  intro hs ht ih₁ ih₂ hlen
  rw [List.length_append] at hlen
  have lengths : s.length = 0 ∨
      (s.length ≠ 0 ∧ s.length < pumping_constant r) ∨ pumping_constant r ≤ s.length := by
    cases s with
    | nil => sorry
    | cons x xs => sorry
  sorry

--
-- Lemma weak_pumping : forall T (re : reg_exp T) s,
--   s =~ re ->
--   pumping_constant re <= length s ->
--   exists s1 s2 s3,
--     s = s1 ++ s2 ++ s3 /\
--     s2 <> [] /\
--     forall m, s1 ++ napp m s2 ++ s3 =~ re.
-- Proof.
--   intros T re s Hmatch.
--   induction Hmatch
--     as [ | x | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--        | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--        | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2 ].
--   - (* MEmpty *)
--     simpl. intros contra. inversion contra.
--   - apply weak_pumping_char.
--   - apply weak_pumping_app; assumption.
--   - apply weak_pumping_union_l; assumption.
--   - apply weak_pumping_union_r; assumption.
--   - apply weak_pumping_star_zero.
--   - apply weak_pumping_star_app; assumption.
-- Qed.
--

theorem weak_pumping {s : List α} {r : RegExp α} (h : Matches s r) : Pumpable s r := by
  induction h with
  | eps => intro h; simp [pumping_constant] at h
  | char x => exact weak_pumping_char x
  | app h k ih ik => exact weak_pumping_app h k ih ik
  | unionL h ih => exact weak_pumping_union_l h ih
  | unionR h ih => exact weak_pumping_union_r h ih
  | star0 r => exact weak_pumping_star_zero r
  | starApp h k ih ik => exact weak_pumping_star_app h k ih ik

-- (* ================================================================= *)
-- (** ** The (Strong) Pumping Lemma *)
-- ** 강한 펌핑 보조정리
--
-- (** **** Exercise: 5 stars, advanced, optional (pumping)
-- **** 연습문제: 별 5개, 심화, 선택 (pumping)
--
--     Now here is the usual version of the pumping lemma. In addition to
--     requiring that [s2 <> []], it also strengthens the result to
--     include the claim that [length s1 + length s2 <= pumping_constant
--     re]. *)
-- 다음은 보통 쓰이는 형태의 펌핑 보조정리다. [s2 <> []]에 더해
-- [length s1 + length s2 <= pumping_constant re]까지 보장하는 더 강한 결론이다.
--
-- Lemma pumping : forall T (re : reg_exp T) s,
--   s =~ re ->
--   pumping_constant re <= length s ->
--   exists s1 s2 s3,
--     s = s1 ++ s2 ++ s3 /\
--     s2 <> [] /\
--     length s1 + length s2 <= pumping_constant re /\
--     forall m, s1 ++ napp m s2 ++ s3 =~ re.
--
-- (** You may want to copy your proof of weak_pumping below. *)
-- 아래에 weak_pumping의 증명을 복사해 시작해도 좋다.
-- Proof.
--   intros T re s Hmatch.
--   induction Hmatch
--     as [ | x | s1 re1 s2 re2 Hmatch1 IH1 Hmatch2 IH2
--        | s1 re1 re2 Hmatch IH | s2 re1 re2 Hmatch IH
--        | re | s1 s2 re Hmatch1 IH1 Hmatch2 IH2 ].
--   - (* MEmpty *)
--     simpl. intros contra. inversion contra.
--   (* FILL IN HERE *) Admitted.
--
-- End Pumping.

theorem pumping (r : RegExp α) (s : List α) : Matches s r → pumping_constant r ≤ s.length →
    ∃ a b c, s = a ++ b ++ c ∧ b ≠ [] ∧ a.length + b.length ≤ pumping_constant r ∧
      ∀ m, Matches (a ++ napp m b ++ c) r := by
  intro h
  induction h with
  | eps => simp [pumping_constant]
  | char x => sorry
  | app h₁ h₂ ih₁ ih₂ => sorry
  | unionL h ih => sorry
  | unionR h ih => sorry
  | star0 r => sorry
  | starApp h₁ h₂ ih₁ ih₂ => sorry

-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Case Study: Improving Reflection *)
-- * 사례 연구: 반영을 더 편리하게 사용하기
--
-- (** We've seen in the [Logic] chapter that we sometimes
--     need to relate boolean computations to statements in [Prop].  But
--     performing this conversion as we did there can result in tedious
--     proof scripts.  Consider the proof of the following theorem: *)
-- [Logic] 장에서 불리언 계산과 [Prop]의 명제를 연결해야 하는 경우를 보았다. 그러나 거기서처럼 매번
-- 변환하면 증명 스크립트가 번거로워진다. 다음 정리의 증명을 살펴보자.
--
-- Theorem filter_not_empty_In : forall n l,
--   filter (fun x => n =? x) l <> [] -> In n l.
-- Proof.
--   intros n l. induction l as [|m l' IHl'].
--   - (* l = nil *)
--     simpl. intros H. apply H. reflexivity.
--   - (* l = m :: l' *)
--     simpl. destruct (n =? m) eqn:H.
--     + (* n =? m = true *)
--       intros _. rewrite eqb_eq in H.
--       rewrite H. left. reflexivity.
--     + (* n =? m = false *)
--       intros H'. right. apply IHl'. apply H'.
-- Qed.
--
-- (** In the first branch after [destruct], we explicitly apply the
--     [eqb_eq] lemma to the equation generated by destructing [n =? m],
--     to convert the assumption [n =? m = true] into the assumption [n = m];
--     only then could we [rewrite] using this assumption to complete the case. *)
-- [destruct] 뒤 첫 번째 분기에서는 [n =? m]을 분해해 얻은 등식에 [eqb_eq]를 명시적으로 적용한다.
-- 가정 [n =? m = true]를 [n = m]으로 바꾼 뒤에야 그 등식으로 [rewrite]해 이 경우를 마무리할 수
-- 있었다.

theorem filter_not_empty_In (n : Nat) (l : List Nat) :
    l.filter (fun x => decide (n = x)) ≠ [] → n ∈ l := by
  induction l with
  | nil => simp
  | cons a l ih =>
    by_cases h : n = a
    · simp [h]
    · simpa [List.filter_cons, h] using ih

--
-- (** We can streamline this sort of reasoning by defining an inductive
--     proposition that yields a better case-analysis principle for [n =?
--     m].  Instead of generating the assumption [(n =? m) = true], which
--     usually requires some massaging before we can use it, this
--     principle gives us right away the assumption we really need: [n =
--     m].
-- [n =? m]에 더 알맞은 경우 분석 원리를 제공하는 귀납 명제를 정의하면 이 과정을 줄일 수 있다. 이
-- 원리를 사용하면 추가로 가공해야 하는 [(n =? m) = true] 대신 실제로 필요한 가정 [n = m]을 바로
-- 얻는다.
--
--     Following the terminology introduced in [Logic], we call this
--     the "reflection principle for equality on numbers," and we say
--     that the boolean [n =? m] is _reflected in_ the proposition
--     [n = m]. *)
-- [Logic]에서 도입한 용어로 이를 ‘자연수 동등성의 반영 원리’라고 부른다. 불리언 [n =? m]이 명제
-- [n = m]에 _반영된다_고 말한다.
--
-- Inductive reflect (P : Prop) : bool -> Prop :=
--   | ReflectT (H :   P) : reflect P true
--   | ReflectF (H : ~ P) : reflect P false.
--
-- (** The [reflect] property takes two arguments: a proposition
--     [P] and a boolean [b].  It states that the property [P]
--     _reflects_ (intuitively, is equivalent to) the boolean [b]: that
--     is, [P] holds if and only if [b = true].
-- [reflect]는 명제 [P]와 불리언 [b]를 인자로 받는다. [P]가 [b]를 _반영한다_, 곧 직관적으로 두 값이
-- 동치라는 뜻이다. 정확히는 [b = true]일 때, 그리고 그때에만 [P]가 성립한다.
--
--     To see this, notice that, by definition, the only way we can
--     produce evidence for [reflect P true] is by showing [P] and then
--     using the [ReflectT] constructor.  If we invert this statement,
--     this means that we can extract evidence for [P] from a proof of
--     [reflect P true].
-- 정의에 따르면 [reflect P true]의 증거를 만드는 유일한 방법은 [P]를 보인 뒤 [ReflectT] 생성자를
-- 적용하는 것이다. 이를 거꾸로 읽으면 [reflect P true]의 증명에서 [P]의 증거를 꺼낼 수 있다.
--
--     Similarly, the only way to show [reflect P false] is by tagging
--     evidence for [~ P] with the [ReflectF] constructor. *)
-- 마찬가지로 [reflect P false]를 보이는 유일한 방법은 [~ P]의 증거에 [ReflectF] 생성자를 붙이는
-- 것이다.
--
-- (** To put these observations to work, we first prove that the
--     statements [P <-> b = true] and [reflect P b] are indeed
--     equivalent.  First, the left-to-right implication: *)
-- 이 관찰을 활용하기 위해 먼저 [P <-> b = true]와 [reflect P b]가 실제로 동치임을 증명하자. 먼저
-- 왼쪽에서 오른쪽으로의 함의를 보인다.
--
-- Theorem iff_reflect : forall P b, (P <-> b = true) -> reflect P b.
-- Proof.
--   (* WORKED IN CLASS *)
--   intros P b H. destruct b eqn:Eb.
--   - apply ReflectT. rewrite H. reflexivity.
--   - apply ReflectF. rewrite H. intros H'. discriminate.
-- Qed.
--
-- (** Now you prove the right-to-left implication: *)
-- 오른쪽에서 왼쪽으로의 함의는 직접 증명하라.
--
-- (** **** Exercise: 2 stars, standard, especially useful (reflect_iff) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (reflect_iff)
-- Theorem reflect_iff : forall P b, reflect P b -> (P <-> b = true).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

inductive Reflect (P : Prop) : Bool → Prop where
  | yes : P → Reflect P true
  | no : ¬P → Reflect P false
theorem iff_reflect (P : Prop) (b : Bool) (h : P ↔ b = true) : Reflect P b := by
  cases b with
  | false => exact .no (fun p => Bool.noConfusion (h.mp p))
  | true => exact .yes (h.mpr rfl)
theorem reflect_iff (P : Prop) (b : Bool) : Reflect P b → (P ↔ b = true) := by sorry

-- (** So we can think of [reflect] as a variant of the usual "if and only
--     if" connective. The advantage of [reflect] is that, by destructing
--     a hypothesis or lemma of the form [reflect P b], we can perform
--     case analysis on [b] while _at the same time_ generating
--     appropriate hypothesis in the two branches ([P] in the first
--     subgoal and [~ P] in the second). *)
-- 따라서 [reflect]는 보통의 ‘필요충분조건’ 연결자의 변형으로 볼 수 있다. [reflect P b] 꼴의
-- 가정이나 보조정리를 분해하면 [b]에 대한 경우 분석과 _동시에_ 각 분기에 필요한 가정이 생긴다는
-- 것이 장점이다. 첫 하위 목표에는 [P], 두 번째 하위 목표에는 [~ P]가 주어진다.
--
-- (** Let's use [reflect] to produce a smoother proof of
--     [filter_not_empty_In].
-- [reflect]로 [filter_not_empty_In]의 증명을 더 간결하게 작성해 보자.
--
--     We begin by recasting the [eqb_eq] lemma in terms of [reflect]: *)
-- 먼저 [eqb_eq]를 [reflect]로 다시 서술한다.
--
-- Lemma eqb_spec : forall n m, reflect (n = m) (n =? m).
-- Proof.
--   intros n m. apply iff_reflect. rewrite eqb_eq. reflexivity.
-- Qed.
--
theorem eqb_spec (m n : Nat) : Reflect (m=n) (decide (m=n)) := iff_reflect _ _ (by simp)

-- (** The proof of [filter_not_empty_In] now goes as follows.  Notice
--     how the calls to [destruct] and [rewrite] in the earlier proof of
--     this theorem are combined here into a single call to
--     [destruct]. *)
-- 이제 [filter_not_empty_In]의 증명은 다음과 같다. 앞선 증명에서 따로 사용한 [destruct]와
-- [rewrite]가 여기서는 한 번의 [destruct]로 합쳐진다.
--
-- (** (To see this clearly, execute the two proofs of
--     [filter_not_empty_In] with Rocq and observe the differences in
--     proof state at the beginning of the first case of the
--     [destruct].) *)
-- 차이를 직접 보려면 Rocq에서 [filter_not_empty_In]의 두 증명을 실행하고 [destruct]의 첫 경우가
-- 시작되는 시점의 증명 상태를 비교해 보자.
--
-- Theorem filter_not_empty_In' : forall n l,
--   filter (fun x => n =? x) l <> [] ->
--   In n l.
-- Proof.
--   intros n l. induction l as [|m l' IHl'].
--   - (* l = [] *)
--     simpl. intros H. apply H. reflexivity.
--   - (* l = m :: l' *)
--     simpl. destruct (eqb_spec n m) as [EQnm | NEQnm].
--     + (* n = m *)
--       intros _. rewrite EQnm. left. reflexivity.
--     + (* n <> m *)
--       intros H'. right. apply IHl'. apply H'.
-- Qed.
--
-- (** **** Exercise: 3 stars, standard, especially useful (eqb_spec_practice)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (eqb_spec_practice)
--
--     Use [eqb_spec] as above to prove the following: *)
-- 위에서처럼 [eqb_spec]를 사용해 다음을 증명하라.

theorem filter_not_empty_In' (n : Nat) (l : List Nat) :
    l.filter (fun x => decide (n = x)) ≠ [] → n ∈ l := by
  induction l with
  | nil => simp
  | cons x xs ih =>
    have hcases : ∀ {b : Bool}, Reflect (n = x) b → n = x ∨ n ≠ x
      | _, .yes h => .inl h
      | _, .no h => .inr h
    rcases hcases (eqb_spec n x) with he | hn
    · simp [he]
    · simpa [List.filter_cons, hn] using ih

--
-- Fixpoint count n l :=
--   match l with
--   | [] => 0
--   | m :: l' => (if n =? m then 1 else 0) + count n l'
--   end.
--
-- Theorem eqb_spec_practice : forall n l,
--   count n l = 0 -> ~(In n l).
-- Proof.
--   intros n l Hcount. induction l as [| m l' IHl'].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

def count (n : Nat) : List Nat → Nat
  | [] => 0
  | x::xs => (if n=x then 1 else 0) + count n xs
theorem eqb_spec_practice (n : Nat) (xs : List Nat) : count n xs = 0 → n ∉ xs := by
  intro hcount
  induction xs with
  | nil => sorry
  | cons x xs ih => sorry

-- (** This small example shows reflection giving us a small gain in
--     convenience; in larger developments, using [reflect] consistently
--     can often lead to noticeably shorter and clearer proof scripts.
--     We'll see many more examples in later chapters and in _Programming
--     Language Foundations_.
-- 이 작은 예에서는 반영이 약간의 수고를 덜어 주었을 뿐이지만, 더 큰 개발에서 [reflect]를 일관되게
-- 사용하면 증명 스크립트가 눈에 띄게 짧고 명료해질 수 있다. 이후 장과 _Programming Language
-- Foundations_에서 더 많은 예를 본다.
--
--     This way of using [reflect] was popularized by _SSReflect_, a Rocq
--     library that has been used to formalize important results in
--     mathematics, including the 4-color theorem and the Feit-Thompson
--     theorem.  The name SSReflect stands for _small-scale reflection_,
--     i.e., the pervasive use of reflection to streamline small proof
--     steps by turning them into boolean computations. *)
-- [reflect]를 이렇게 사용하는 방식은 Rocq 라이브러리 _SSReflect_를 통해 널리 알려졌다. 이
-- 라이브러리는 4색 정리와 파이트-톰프슨 정리 등 중요한 수학적 결과를 형식화하는 데 쓰였다.
-- SSReflect는 _소규모 반영_(small-scale reflection)의 약자다. 작은 증명 단계를 불리언 계산으로
-- 바꾸어 단순화하는 데 반영을 두루 사용한다는 뜻이다.
--
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- (** **** Exercise: 3 stars, standard, especially useful (nostutter_defn)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (nostutter_defn)
--
--     Formulating inductive definitions of properties is an important
--     skill you'll need in this course.  Try to solve this exercise
--     without any help.
-- 성질을 귀납적으로 정의하는 능력은 이 과정에서 계속 필요하다. 이번 문제는 도움 없이 풀어 보자.
--
--     We say that a list "stutters" if it repeats the same element
--     consecutively.  (This is different from not containing duplicates:
--     the sequence [[1;4;1]] has two occurrences of the element [1] but
--     does not stutter.)  The property "[nostutter mylist]" means that
--     [mylist] does not stutter.  Formulate an inductive definition for
--     [nostutter]. *)
-- 같은 원소가 연이어 나타나는 리스트를 ‘더듬는다’고 하자. 이는 중복 원소가 있다는 것과 다르다.
-- 예를 들어 [[1;4;1]]에는 [1]이 두 번 있지만 연속하지 않으므로 더듬지 않는다. [nostutter mylist]는
-- [mylist]가 더듬지 않는다는 뜻이다. [nostutter]를 귀납적으로 정의하라.
--
-- Inductive nostutter {X:Type} : list X -> Prop :=
--  (* FILL IN HERE *)
-- .
-- (** Make sure each of these tests succeeds, but feel free to change
--     the suggested proof (in comments) if the given one doesn't work
--     for you.  Your definition might be different from ours and still
--     be correct, in which case the examples might need a different
--     proof.  (You'll notice that the suggested proofs use a number of
--     tactics we haven't talked about, to make them more robust to
--     different possible ways of defining [nostutter].  You can probably
--     just uncomment and use them as-is, but you can also prove each
--     example with more basic tactics.)  *)
-- 아래의 각 테스트가 통과하는지 확인하라. 주석으로 제시한 증명이 자신의 정의에 맞지 않으면 바꿔도
-- 된다. 다른 정의도 올바를 수 있으며, 그에 따라 예제의 증명도 달라질 수 있다. 제시한 증명에는 여러
-- 형태의 [nostutter] 정의에 대응하기 위해 아직 다루지 않은 전술이 쓰였다. 보통은 주석을 해제해
-- 그대로 쓸 수 있지만, 좀 더 기본적인 전술로 직접 증명해도 된다.
--
-- Example test_nostutter_1: nostutter [3;1;4;1;5;6].
-- (* FILL IN HERE *) Admitted.
-- (*
--   Proof. repeat constructor; apply eqb_neq; auto.
--   Qed.
-- *)
--
-- Example test_nostutter_2:  nostutter (@nil nat).
-- (* FILL IN HERE *) Admitted.
-- (*
--   Proof. repeat constructor; apply eqb_neq; auto.
--   Qed.
-- *)
--
-- Example test_nostutter_3:  nostutter [5].
-- (* FILL IN HERE *) Admitted.
-- (*
--   Proof. repeat constructor; auto. Qed.
-- *)
--
-- Example test_nostutter_4:      not (nostutter [3;1;1;4]).
-- (* FILL IN HERE *) Admitted.
-- (*
--   Proof. intro.
--   repeat match goal with
--     h: nostutter _ |- _ => inversion h; clear h; subst
--   end.
--   contradiction; auto. Qed.
-- *)

inductive NoStutter : List α → Prop
theorem test_nostutter_1 : NoStutter [3,1,4,1,5,6] := by sorry
theorem test_nostutter_2 : NoStutter ([] : List Nat) := by sorry
theorem test_nostutter_3 : NoStutter [5] := by sorry
theorem test_nostutter_4 : ¬NoStutter [3,1,1,4] := by sorry

--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_nostutter : option (nat*string) := None.

def manual_grade_for_nostutter : Option (Nat × String) := none

-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced (filter_challenge)
-- **** 연습문제: 별 4개, 심화 (filter_challenge)
--
--     Let's prove that our definition of [filter] from the [Poly]
--     chapter matches an abstract specification.  Here is the
--     specification, written out informally in English:
-- [Poly] 장에서 정의한 [filter]가 추상적인 명세를 만족함을 증명하자. 명세를 말로 풀면 다음과 같다.
--
--     A list [l] is an "in-order merge" of [l1] and [l2] if it contains
--     all the same elements as [l1] and [l2], in the same order as [l1]
--     and [l2], but possibly interleaved.  For example,
-- 리스트 [l]이 [l1]과 [l2]의 원소를 빠짐없이 담고, 두 리스트 각각에서의 순서를 보존하면서 원소들이
-- 서로 섞여 나타날 수 있을 때 [l]을 두 리스트의 ‘순서를 보존하는 병합’이라고 한다. 예를 들어
--
--     [1;4;6;2;3]
--
--     is an in-order merge of
-- 위 리스트는 다음 두 리스트를 순서대로 병합한 결과다.
--
--     [1;6;2]
--
--     and
-- 그리고
--
--     [4;3].
--
--     Now, suppose we have a set [X], a function [test: X->bool], and a
--     list [l] of type [list X].  Suppose further that [l] is an
--     in-order merge of two lists, [l1] and [l2], such that every item
--     in [l1] satisfies [test] and no item in [l2] satisfies test.  Then
--     [filter test l = l1].
-- 집합 [X], 함수 [test: X->bool], [list X] 타입의 리스트 [l]이 있다고 하자. [l]은 [l1]과 [l2]의
-- 순서를 보존하는 병합이고, [l1]의 모든 원소는 [test]를 만족하며 [l2]의 어떤 원소도 만족하지
-- 않는다고 하자. 그러면 [filter test l = l1]이다.
--
--     First define what it means for one list to be a merge of two
--     others.  Do this with an inductive relation, not a [Fixpoint].  *)
-- 먼저 한 리스트가 두 리스트의 병합이라는 관계부터 정의하라. [Fixpoint] 대신 귀납적 관계로
-- 정의해야 한다.
--
-- Inductive merge {X:Type} : list X -> list X -> list X -> Prop :=
-- (* FILL IN HERE *)
-- .
--
-- Theorem merge_filter : forall (X : Set) (test: X->bool) (l l1 l2 : list X),
--   merge l1 l2 l ->
--   All (fun n => test n = true) l1 ->
--   All (fun n => test n = false) l2 ->
--   filter test l = l1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (* FILL IN HERE *)

inductive Merge : List α → List α → List α → Prop
theorem merge_filter (test : α → Bool) (l a b : List α) :
    Merge a b l → (∀ x ∈ a, test x = true) → (∀ x ∈ b, test x = false) → l.filter test = a := by sorry

--
-- (** [] *)
--
-- (** **** Exercise: 5 stars, advanced, optional (filter_challenge_2)
-- **** 연습문제: 별 5개, 심화, 선택 (filter_challenge_2)
--
--     A different way to characterize the behavior of [filter] goes like
--     this: Among all subsequences of [l] with the property that [test]
--     evaluates to [true] on all their members, [filter test l] is the
--     longest.  Formalize this claim and prove it. *)
-- [filter]의 동작은 이렇게도 설명할 수 있다. [l]의 부분 수열 중 모든 원소에서 [test]가 [true]가
-- 되는 것만 살펴보면, [filter test l]은 그중 가장 길다. 이 주장을 형식화하고 증명하라.
--
-- (* FILL IN HERE
--
--     [] *)
--
def LongestPassingSubsequence (test : α → Bool) (l candidate : List α) : Prop := by sorry
theorem filter_challenge_2 (test : α → Bool) (l : List α) :
    LongestPassingSubsequence test l (l.filter test) := by sorry

-- (** **** Exercise: 4 stars, standard, optional (palindromes)
-- **** 연습문제: 별 4개, 표준, 선택 (palindromes)
--
--     A palindrome is a sequence that reads the same backwards as
--     forwards.
-- 회문은 앞에서 읽으나 뒤에서 읽으나 같은 수열이다.
--
--     - Define an inductive proposition [pal] on [list X] that
--       captures what it means to be a palindrome. (Hint: You'll need
--       three cases.
-- - [list X] 위에서 회문을 나타내는 귀납 명제 [pal]을 정의하라. 힌트: 세 가지 경우가 필요하다.
--
--     - Prove ([pal_app_rev]) that
-- - 다음 명제를 증명하라([pal_app_rev]).
--
--        forall l, pal (l ++ rev l).
--
--     - Prove ([pal_rev] that)
-- - 다음 명제를 증명하라([pal_rev]).
--
--        forall l, pal l -> l = rev l.
--
--     For extra credit, try proving the same theorems with an alternate
--     definition with a _single_ constructor of this type:
-- 추가로, 다음 타입의 _생성자 하나_만 갖는 다른 정의를 사용해 같은 정리들을 증명해 보라.
--
--         forall l, l = rev l -> pal l
-- *)
--
-- Inductive pal {X:Type} : list X -> Prop :=
-- (* FILL IN HERE *)
-- .
--
-- Theorem pal_app_rev : forall (X:Type) (l : list X),
--   pal (l ++ (rev l)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Theorem pal_rev : forall (X:Type) (l: list X) , pal l -> l = rev l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 5 stars, standard, optional (palindrome_converse)
-- **** 연습문제: 별 5개, 표준, 선택 (palindrome_converse)
--
--     Again, the converse direction is significantly more difficult, due
--     to the lack of evidence.  Using your definition of [pal] from the
--     previous exercise, prove that
-- 여기서도 역방향은 출발점으로 삼을 증거가 부족해 훨씬 어렵다. 앞 문제에서 작성한 [pal] 정의를
-- 사용해 다음을 증명하라.
--
--      forall l, l = rev l -> pal l.
-- *)
--
-- Theorem palindrome_converse: forall {X: Type} (l: list X),
--     l = rev l -> pal l.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

inductive Pal : List α → Prop
theorem pal_app_rev (l : List α) : Pal (l++l.reverse) := by sorry
theorem pal_rev (l : List α) : Pal l → l = l.reverse := by sorry
theorem palindrome_converse (l : List α) : l = l.reverse → Pal l := by sorry

-- (** **** Exercise: 4 stars, advanced, optional (NoDup)
-- **** 연습문제: 별 4개, 심화, 선택 (NoDup)
--
--     Recall the definition of the [In] property from the [Logic]
--     chapter, which asserts that a value [x] appears at least once in a
--     list [l]: *)
-- [Logic] 장에서 정의한 [In]을 떠올려 보자. [In]은 값 [x]가 리스트 [l]에 적어도 한 번 나타난다는
-- 성질이다.
--
-- Module RecallIn.
--    Fixpoint In (A : Type) (x : A) (l : list A) : Prop :=
--      match l with
--      | [] => False
--      | x' :: l' => x' = x \/ In A x l'
--      end.
-- End RecallIn.
--
-- (** Your first task is to use [In] to define a proposition [disjoint X
--     l1 l2], which should be provable exactly when [l1] and [l2] are
--     lists (with elements of type X) that have no elements in
--     common. *)
-- 먼저 [In]을 이용해 [disjoint X l1 l2]를 정의하라. [l1]과 [l2]가 타입 X의 원소를 담은 리스트이고
-- 두 리스트에 공통 원소가 없을 때, 그리고 그때에만 증명할 수 있어야 한다.
--
-- (* FILL IN HERE *)
--

def recIn (x : α) : List α → Prop
  | [] => False
  | h::t => h = x ∨ recIn x t
def disjoint (xs ys : List α) : Prop := by sorry

-- (** Next, use [In] to define an inductive proposition [NoDup X
--     l], which should be provable exactly when [l] is a list (with
--     elements of type [X]) where every member is different from every
--     other.  For example, [NoDup nat [1;2;3;4]] and [NoDup
--     bool []] should be provable, while [NoDup nat [1;2;1]] and
--     [NoDup bool [true;true]] should not be.  *)
-- 다음으로 [In]을 이용해 귀납 명제 [NoDup X l]을 정의하라. 타입 [X]의 원소를 담은 리스트 [l]에서
-- 서로 다른 위치의 원소들이 모두 다를 때, 그리고 그때에만 성립해야 한다. 예를 들어
-- [NoDup nat [1;2;3;4]]와 [NoDup bool []]는 증명할 수 있어야 하고, [NoDup nat [1;2;1]]과
-- [NoDup bool [true;true]]는 증명할 수 없어야 한다.
--
-- (* FILL IN HERE *)
--

inductive NoDup : List α → Prop

-- (** Finally, state and prove one or more interesting theorems relating
--     [disjoint], [NoDup] and [++] (list append).  *)
-- 마지막으로 [disjoint], [NoDup], 리스트 연결 연산 [++] 사이의 관계를 나타내는 흥미로운 정리를
-- 하나 이상 서술하고 증명하라.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_NoDup_disjoint_etc : option (nat*string) := None.

def manual_grade_for_NoDup_disjoint_etc : Option (Nat × String) := none

-- (** [] *)
--
-- (** **** Exercise: 5 stars, advanced, optional (pigeonhole_principle)
-- **** 연습문제: 별 5개, 심화, 선택 (pigeonhole_principle)
--
--     The _pigeonhole principle_ states a basic fact about counting: if
--     we distribute more than [n] items into [n] pigeonholes, some
--     pigeonhole must contain at least two items.  As often happens, this
--     apparently trivial fact about numbers requires non-trivial
--     machinery to prove, but we now have enough... *)
-- _비둘기집 원리_는 셈에 관한 기초적인 사실이다. [n]개의 비둘기집에 [n]개보다 많은 물건을 나눠
-- 넣으면 적어도 한 집에는 두 개 이상이 들어간다. 종종 그렇듯 이 자명해 보이는 사실을 증명하려면
-- 상당한 도구가 필요하다. 이제 우리에게는 그 도구가 있다.
--
-- (** First prove an easy and useful lemma. *)
-- 먼저 쉽고 유용한 보조정리를 하나 증명하라.
--
-- Lemma in_split : forall (X:Type) (x:X) (l:list X),
--   In x l ->
--   exists l1 l2, l = l1 ++ x :: l2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Now define a property [repeats] such that [repeats X l] asserts
--     that [l] contains at least one repeated element (of type [X]).  *)
-- 이제 [repeats X l]이 [l]에 두 번 이상 등장하는 타입 [X]의 원소가 하나 이상 있다는 뜻이 되도록
-- 성질 [repeats]를 정의하라.

theorem in_split (x : α) (l : List α) : x ∈ l → ∃ a b, l = a ++ x :: b := by sorry

--
-- Inductive repeats {X:Type} : list X -> Prop :=
--   (* FILL IN HERE *)
-- .
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_check_repeats : option (nat*string) := None.

def manual_grade_for_check_repeats : Option (Nat × String) := none

--
-- (** Now, here's a way to formalize the pigeonhole principle.  Suppose
--     list [l2] represents a list of pigeonhole labels, and list [l1]
--     represents the labels assigned to a list of items.  If there are
--     more items than labels, at least two items must have the same
--     label -- i.e., list [l1] must contain repeats.
-- 비둘기집 원리를 다음과 같이 형식화할 수 있다. [l2]는 비둘기집에 붙인 표지들의 리스트이고 [l1]은
-- 물건마다 배정한 표지들의 리스트라고 하자. 물건이 표지보다 많으면 적어도 두 물건이 같은 표지를
-- 배정받는다. 즉 [l1]에 중복이 있어야 한다.
--
--     This proof is much easier if you use the [excluded_middle]
--     hypothesis to show that [In] is decidable, i.e., [forall x l, (In x
--     l) \/ ~ (In x l)].  However, it is also possible to make the proof
--     go through _without_ assuming that [In] is decidable; if you
--     manage to do this, you will not need the [excluded_middle]
--     hypothesis. *)
-- [excluded_middle] 가정에서 [In]의 판정 가능성, 즉 [forall x l, (In x l) \/ ~ (In x l)]을 얻어
-- 쓰면 훨씬 쉽게 증명할 수 있다. 하지만 [In]의 판정 가능성을 _가정하지 않고도_ 증명할 수 있다.
-- 그렇게 증명하면 [excluded_middle] 가정도 필요 없다.
-- Theorem pigeonhole_principle: excluded_middle ->
--   forall (X:Type) (l1  l2:list X),
--   (forall x, In x l1 -> In x l2) ->
--   length l2 < length l1 ->
--   repeats l1.
-- Proof.
--   intros EM X l1. induction l1 as [|x l1' IHl1'].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

inductive Repeats : List α → Prop
theorem pigeonhole_principle (em : ∀ P : Prop, P ∨ ¬P) (a b : List α) :
    (∀ x ∈ a, x ∈ b) → b.length < a.length → Repeats a := by
  induction a generalizing b with
  | nil => sorry
  | cons x xs ih => sorry

-- (** ** Extended Exercise: A Verified Regular-Expression Matcher *)
-- ** 종합 연습문제: 검증된 정규 표현식 매처
--
-- (** We have now defined a match relation over regular expressions and
--     polymorphic lists. We can use such a definition to manually prove that
--     a given regex matches a given string, but it does not give us a
--     program that we can run to determine a match automatically.
-- 이제 정규 표현식과 다형 리스트 사이의 일치 관계가 정의되어 있다. 이를 써서 주어진 문자열이 정규
-- 표현식과 일치함을 직접 증명할 수 있지만, 일치 여부를 실행해서 자동으로 판정하는 프로그램은 아직
-- 없다.
--
--     It would be reasonable to hope that we can translate the definitions
--     of the inductive rules for constructing evidence of the match relation
--     into cases of a recursive function that reflects the relation by recursing
--     on a given regex. However, it does not seem straightforward to define
--     such a function in which the given regex is a recursion variable
--     recognized by Rocq. As a result, Rocq will not accept that the function
--     always terminates.
-- 일치 증거를 만드는 귀납 규칙 하나하나를, 정규 표현식에 재귀하면서 그 관계를 반영하는 함수의 각
-- 경우로 옮기면 될 것 같다. 문제는 주어진 정규 표현식을 Rocq가 인정하는 재귀 인자로 삼도록 함수를
-- 작성하는 일이 단순하지 않다는 것이다. 그러면 Rocq는 함수가 항상 종료한다는 것을 받아들이지
-- 않는다.
--
--     Heavily-optimized regex matchers match a regex by translating a given
--     regex into a state machine and determining if the state machine
--     accepts a given string. However, regex matching can also be
--     implemented using an algorithm that operates purely on strings and
--     regexes without defining and maintaining additional datatypes, such as
--     state machines. We'll implement such an algorithm, and verify that
--     its value reflects the match relation. *)
-- 고도로 최적화한 매처는 흔히 정규 표현식을 상태 기계로 변환한 뒤 기계가 문자열을 받아들이는지
-- 판정한다. 하지만 상태 기계 같은 별도의 자료형을 정의하고 관리하지 않고도 문자열과 정규
-- 표현식만으로 일치를 판정할 수 있다. 여기서는 그런 알고리즘을 구현하고 그 결과가 일치 관계를
-- 반영함을 검증한다.
--
-- (** We will implement a regex matcher that matches strings represented
--     as lists of ASCII characters: *)
-- 구현할 매처는 ASCII 문자 리스트로 표현한 문자열을 다룬다.
-- From Stdlib Require Import Strings.Ascii.
--
-- Definition string := list ascii.
--
-- (** The Rocq standard library contains a distinct inductive definition
--     of strings of ASCII characters. However, we will use the above
--     definition of strings as lists as ASCII characters in order to apply
--     the existing definition of the match relation.
-- Rocq 표준 라이브러리는 ASCII 문자열을 별도의 귀납 타입으로 정의한다. 여기서는 기존 일치 관계를
-- 그대로 적용하기 위해 위에서처럼 ASCII 문자 리스트로 문자열을 나타낸다.
--
--     We could also define a regex matcher over polymorphic lists, not lists
--     of ASCII characters specifically. The matching algorithm that we will
--     implement needs to be able to test equality of elements in a given
--     list, and thus needs to be given an equality-testing
--     function. Generalizing the definitions, theorems, and proofs that we
--     define for such a setting is a bit tedious, but workable. *)
-- ASCII 문자 리스트에만 국한하지 않고 다형 리스트용 매처를 정의할 수도 있다. 이 알고리즘은 리스트
-- 원소의 동등성을 검사해야 하므로, 그런 경우에는 동등성 검사 함수를 함께 받아야 한다. 이후의
-- 정의와 정리, 증명을 그 설정으로 일반화하는 것은 다소 번거롭지만 가능하다.
--
-- (** The proof of correctness of the regex matcher will combine
--     properties of the regex-matching function with properties of the
--     [match] relation that do not depend on the matching function. We'll go
--     ahead and prove the latter class of properties now. Most of them have
--     straightforward proofs, which have been given to you, although there
--     are a few key lemmas that are left for you to prove. *)
-- 매처의 올바름을 증명할 때는 매칭 함수 자체의 성질과 그 함수에 의존하지 않는 [match] 관계의
-- 성질을 함께 사용한다. 후자부터 증명해 두자. 대부분은 간단해서 증명을 제시했고, 몇 가지 핵심
-- 보조정리는 직접 풀도록 남겨 두었다.
--
-- (** Each provable [Prop] is equivalent to [True]. *)
-- 증명할 수 있는 모든 [Prop]은 [True]와 동치다.
-- Lemma provable_equiv_true : forall (P : Prop), P -> (P <-> True).
-- Proof.
--   intros.
--   split.
--   - intros. constructor.
--   - intros _. apply H.
-- Qed.
--
-- (** Each [Prop] whose negation is provable is equivalent to [False]. *)
-- 부정을 증명할 수 있는 모든 [Prop]은 [False]와 동치다.

theorem provable_equiv_true (h : P) : P ↔ True := ⟨fun _ => trivial, fun _ => h⟩

-- Lemma not_equiv_false : forall (P : Prop), ~P -> (P <-> False).
-- Proof.
--   intros.
--   split.
--   - apply H.
--   - intros. destruct H0.
-- Qed.
--
-- (** [EmptySet] matches no string. *)
-- [EmptySet]은 어떤 문자열과도 일치하지 않는다.

theorem not_equiv_false (h : ¬P) : P ↔ False := ⟨h,False.elim⟩

-- Lemma null_matches_none : forall (s : string), (s =~ EmptySet) <-> False.
-- Proof.
--   intros.
--   apply not_equiv_false.
--   unfold not. intros. inversion H.
-- Qed.
--
-- (** [EmptyStr] only matches the empty string. *)
-- [EmptyStr]은 빈 문자열하고만 일치한다.

theorem null_matches_none (s : List UInt8) : Matches s .emptySet ↔ False :=
  not_equiv_false (fun h => nomatch h)

-- Lemma empty_matches_eps : forall (s : string), s =~ EmptyStr <-> s = [ ].
-- Proof.
--   split.
--   - intros. inversion H. reflexivity.
--   - intros. rewrite H. apply MEmpty.
-- Qed.
--
-- (** [EmptyStr] matches no non-empty string. *)
-- [EmptyStr]은 비어 있지 않은 어떤 문자열과도 일치하지 않는다.

theorem empty_matches_eps (s : List UInt8) : Matches s .eps ↔ s = [] := by
  constructor
  · intro h; cases h; rfl
  · rintro rfl; exact .eps

-- Lemma empty_nomatch_ne : forall (a : ascii) s, (a :: s =~ EmptyStr) <-> False.
-- Proof.
--   intros.
--   apply not_equiv_false.
--   unfold not. intros. inversion H.
-- Qed.
--
-- (** [Char a] matches no string that starts with a non-[a] character. *)
-- [Char a]는 [a]와 다른 문자로 시작하는 문자열과 일치하지 않는다.

theorem empty_nomatch_ne (a : UInt8) (s : List UInt8) : Matches (a::s) .eps ↔ False := by
  rw [empty_matches_eps]
  simp

-- Lemma char_nomatch_char :
--   forall (a b : ascii) s, b <> a -> (b :: s =~ Char a <-> False).
-- Proof.
--   intros.
--   apply not_equiv_false.
--   unfold not.
--   intros.
--   apply H.
--   inversion H0.
--   reflexivity.
-- Qed.
--

theorem char_nomatch_char (a b : UInt8) (s : List UInt8) (hne : b ≠ a) : Matches (b::s) (.char a) ↔ False :=
  not_equiv_false (fun h => hne (List.cons.inj (matches_char_eq h)).1)

-- (** If [Char a] matches a non-empty string, then the string's tail is empty. *)
-- [Char a]가 비어 있지 않은 문자열과 일치하면 그 문자열의 꼬리는 비어 있다.
-- Lemma char_eps_suffix : forall (a : ascii) s, a :: s =~ Char a <-> s = [ ].
-- Proof.
--   split.
--   - intros. inversion H. reflexivity.
--   - intros. rewrite H. apply MChar.
-- Qed.
--
-- (** [App re0 re1] matches string [s] iff [s = s0 ++ s1], where [s0]
--     matches [re0] and [s1] matches [re1]. *)
-- [App re0 re1]이 문자열 [s]와 일치할 필요충분조건은 [s = s0 ++ s1]이면서 [s0]가 [re0]와, [s1]이
-- [re1]과 일치하는 분할이 존재하는 것이다.

theorem char_eps_suffix (a : UInt8) (s : List UInt8) : Matches (a::s) (.char a) ↔ s = [] := by
  constructor
  · intro h
    exact (List.cons.inj (matches_char_eq h)).2
  · rintro rfl; exact .char _

-- Lemma app_exists : forall (s : string) re0 re1,
--   s =~ App re0 re1 <->
--   exists s0 s1, s = s0 ++ s1 /\ s0 =~ re0 /\ s1 =~ re1.
-- Proof.
--   intros.
--   split.
--   - intros. inversion H. exists s1, s2. split.
--     * reflexivity.
--     * split. apply H3. apply H4.
--   - intros [ s0 [ s1 [ Happ [ Hmat0 Hmat1 ] ] ] ].
--     rewrite Happ. apply (MApp s0 _ s1 _ Hmat0 Hmat1).
-- Qed.
--

theorem app_exists {r u : RegExp α} {s : List α} :
    Matches s (.app r u) ↔ ∃ x y, s = x++y ∧ Matches x r ∧ Matches y u := by
  constructor
  · intro h; cases h with | app hx hy => exact ⟨_,_,rfl,hx,hy⟩
  · rintro ⟨x,y,rfl,hx,hy⟩; exact .app hx hy

-- (** **** Exercise: 3 stars, standard, optional (app_ne)
-- **** 연습문제: 별 3개, 표준, 선택 (app_ne)
--
--     [App re0 re1] matches [a::s] iff [re0] matches the empty string
--     and [a::s] matches [re1] or [s=s0++s1], where [a::s0] matches [re0]
--     and [s1] matches [re1].
-- [App re0 re1]이 [a::s]와 일치할 필요충분조건은 다음 두 경우 중 하나다. [re0]가 빈 문자열과
-- 일치하고 [a::s]가 [re1]과 일치하거나, [s=s0++s1]로 나누어 [a::s0]가 [re0]와, [s1]이 [re1]과
-- 일치한다.
--
--     Even though this is a property of purely the match relation, it is a
--     critical observation behind the design of our regex matcher. So (1)
--     take time to understand it, (2) prove it, and (3) look for how you'll
--     use it later. *)
-- 매칭 함수와 무관한 관계 자체의 성질이지만 매처 설계의 핵심이다. 시간을 들여 이해한 다음
-- 증명하고, 뒤에서 어떻게 쓰이는지 살펴보자.
-- Lemma app_ne : forall (a : ascii) s re0 re1,
--   a :: s =~ (App re0 re1) <->
--   ([ ] =~ re0 /\ a :: s =~ re1) \/
--   exists s0 s1, s = s0 ++ s1 /\ a :: s0 =~ re0 /\ s1 =~ re1.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem app_ne (a : UInt8) (s : List UInt8) (r u : RegExp UInt8) :
    Matches (a::s) (.app r u) ↔ (Matches [] r ∧ Matches (a::s) u) ∨
      ∃ x y, s = x++y ∧ Matches (a::x) r ∧ Matches y u := by sorry

-- (** [s] is matched by [Union re0 re1] iff [s] matched by
--     [re0] or [s] matched by [re1]. *)
-- [s]가 [Union re0 re1]과 일치할 필요충분조건은 [s]가 [re0] 또는 [re1]과 일치하는 것이다.
-- Lemma union_disj : forall (s : string) re0 re1,
--   s =~ Union re0 re1 <-> s =~ re0 \/ s =~ re1.
-- Proof.
--   intros. split.
--   - intros. inversion H.
--     + left. apply H2.
--     + right. apply H1.
--   - intros [ H | H ].
--     + apply MUnionL. apply H.
--     + apply MUnionR. apply H.
-- Qed.
--

theorem union_disj (s : List α) (r u : RegExp α) :
    Matches s (.union r u) ↔ Matches s r ∨ Matches s u := by
  constructor
  · intro h
    cases h with
    | unionL h => exact .inl h
    | unionR h => exact .inr h
  · intro h
    exact h.elim Matches.unionL Matches.unionR

-- (** **** Exercise: 3 stars, standard, optional (star_ne)
-- **** 연습문제: 별 3개, 표준, 선택 (star_ne)
--
--     [a::s] is matched by [Star re] iff [s = s0 ++ s1], where [a::s0] is matched by
--     [re] and [s1] is matched by [Star re]. Like [app_ne], this observation is
--     critical, so understand it, prove it, and keep it in mind.
-- [a::s]가 [Star re]와 일치할 필요충분조건은 [s = s0 ++ s1]로 나누어 [a::s0]가 [re]와, [s1]이
-- [Star re]와 일치하는 것이다. [app_ne]만큼 중요한 성질이므로 이해하고 증명한 뒤 기억해 두자.
--
--     Hint: you'll need to perform induction. There are quite a few
--     reasonable candidates for [Prop]'s to prove by induction. The only one
--     that will work is splitting the [iff] into two implications and
--     proving one by induction on the evidence for [a :: s =~ Star re]. The
--     other implication can be proved without induction.
-- 힌트: 귀납법이 필요하다. 귀납적으로 증명할 [Prop]의 후보가 많아 보이지만, 여기서는 [iff]를 두
-- 함의로 나누고 한 방향을 [a :: s =~ Star re]의 증거에 대한 귀납법으로 증명해야 한다. 반대 방향은
-- 귀납법 없이 증명할 수 있다.
--
--     In order to prove the right property by induction, you'll need to
--     rephrase [a :: s =~ Star re] to be a [Prop] over general variables,
--     using the [remember] tactic.  *)
-- 필요한 성질에 귀납법을 적용하려면 [remember]를 사용해 [a :: s =~ Star re]를 일반 변수에 관한
-- [Prop]으로 다시 표현해야 한다.
--
-- Lemma star_ne : forall (a : ascii) s re,
--   a :: s =~ Star re <->
--   exists s0 s1, s = s0 ++ s1 /\ a :: s0 =~ re /\ s1 =~ Star re.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)

theorem star_ne (a : UInt8) (s : List UInt8) (r : RegExp UInt8) :
    Matches (a::s) (.star r) ↔ ∃ x y, s = x++y ∧ Matches (a::x) r ∧ Matches y (.star r) := by sorry

--
-- (** The definition of our regex matcher will include two fixpoint
--     functions. The first function, given regex [re], will evaluate to a
--     value that reflects whether [re] matches the empty string. The
--     function will satisfy the following property: *)
-- 매처의 정의에는 재귀 함수 두 개가 들어간다. 첫 번째 함수는 정규 표현식 [re]를 받아 [re]가 빈
-- 문자열과 일치하는지를 반영하는 값을 계산한다. 이 함수는 다음 성질을 만족한다.
-- Definition refl_matches_eps m :=
--   forall re : reg_exp ascii, reflect ([ ] =~ re) (m re).
--
-- (** **** Exercise: 2 stars, standard, optional (match_eps)
-- **** 연습문제: 별 2개, 표준, 선택 (match_eps)
--
--     Complete the definition of [match_eps] so that it tests if a given
--     regex matches the empty string: *)
-- 주어진 정규 표현식이 빈 문자열과 일치하는지 검사하도록 [match_eps]의 정의를 완성하라.
-- Fixpoint match_eps (re: reg_exp ascii) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (match_eps_refl)
-- **** 연습문제: 별 3개, 표준, 선택 (match_eps_refl)
--
--     Now, prove that [match_eps] indeed tests if a given regex matches
--     the empty string.  (Hint: You'll want to use the reflection lemmas
--     [ReflectT] and [ReflectF].) *)
-- 이제 [match_eps]가 정규 표현식과 빈 문자열의 일치 여부를 올바르게 검사함을 증명하라. 힌트:
-- 반영의 생성자 [ReflectT]와 [ReflectF]를 사용하라.

abbrev Input := List UInt8
def refl_matches_eps (m : RegExp UInt8 → Bool) := ∀ r, Reflect (Matches [] r) (m r)
def match_eps : RegExp UInt8 → Bool := by sorry
theorem match_eps_refl : refl_matches_eps match_eps := by sorry

-- Lemma match_eps_refl : refl_matches_eps match_eps.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** We'll define other functions that use [match_eps]. However, the
--     only property of [match_eps] that you'll need to use in all proofs
--     over these functions is [match_eps_refl]. *)
-- 이후 정의할 함수들은 [match_eps]를 사용한다. 그러나 그 함수들의 성질을 증명할 때 [match_eps]에
-- 대해 필요한 사실은 [match_eps_refl]뿐이다.
--
-- (** The key operation that will be performed by our regex matcher will
--     be to iteratively construct a sequence of regex derivatives. For each
--     character [a] and regex [re], the derivative of [re] on [a] is a regex
--     that matches all suffixes of strings matched by [re] that start with
--     [a]. I.e., [re'] is a derivative of [re] on [a] if they satisfy the
--     following relation: *)
-- 매처의 핵심 연산은 정규 표현식의 도함수를 차례로 만드는 것이다. 문자 [a]에 대한 정규 표현식 [re]의
-- 도함수는 [a]로 시작하면서 [re]와 일치하는 각 문자열에서 맨 앞의 [a]를 떼어 낸 나머지 문자열들과
-- 정확히 일치하는 정규 표현식이다. 즉 다음 관계를 만족하면 [re']를 [a]에 대한 [re]의 도함수라고
-- 한다.
--
-- Definition is_der re (a : ascii) re' :=
--   forall s, a :: s =~ re <-> s =~ re'.
--
-- (** A function [d] derives strings if, given character [a] and regex
--     [re], it evaluates to the derivative of [re] on [a]. I.e., [d]
--     satisfies the following property: *)
-- 함수 [d]가 문자 [a]와 정규 표현식 [re]를 받아 [a]에 대한 [re]의 도함수를 계산하면, [d]가
-- 문자열에 대한 도함수를 구한다고 말한다. 다시 말해 [d]는 다음 성질을 만족한다.
-- Definition derives d := forall a re, is_der re a (d a re).
--
-- (** **** Exercise: 3 stars, standard, optional (derive)
-- **** 연습문제: 별 3개, 표준, 선택 (derive)
--
--     Define [derive] so that it derives strings. One natural
--     implementation uses [match_eps] in some cases to determine if key
--     regex's match the empty string. *)
-- 도함수를 구하는 [derive]를 정의하라. 자연스러운 구현 방법은 특정 경우에 [match_eps]를 사용해
-- 필요한 부분 정규 표현식이 빈 문자열과 일치하는지 검사하는 것이다.
-- Fixpoint derive (a : ascii) (re : reg_exp ascii) : reg_exp ascii
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--

def is_der (r : RegExp UInt8) (a : UInt8) (r' : RegExp UInt8) := ∀ s, Matches (a::s) r ↔ Matches s r'
def derives (d : UInt8 → RegExp UInt8 → RegExp UInt8) := ∀ a r, is_der r a (d a r)
def derive : UInt8 → RegExp UInt8 → RegExp UInt8 := by sorry

-- (** The [derive] function should pass the following tests. Each test
--     establishes an equality between an expression that will be
--     evaluated by our regex matcher and the final value that must be
--     returned by the regex matcher. Each test is annotated with the
--     match fact that it reflects. *)
-- [derive]는 다음 테스트를 통과해야 한다. 각 테스트는 매처가 계산할 식과 반환해야 하는 최종 값이
-- 같음을 서술한다. 각 테스트의 주석에는 해당 계산이 반영하는 일치 관계를 적어 두었다.
-- Example c := ascii_of_nat 99.
-- Example d := ascii_of_nat 100.
--
-- (** "c" =~ EmptySet: *)
-- Example test_der0 : match_eps (derive c (EmptySet)) = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "c" =~ Char c: *)
-- Example test_der1 : match_eps (derive c (Char c)) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "c" =~ Char d: *)
-- Example test_der2 : match_eps (derive c (Char d)) = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "c" =~ App (Char c) EmptyStr: *)
-- Example test_der3 : match_eps (derive c (App (Char c) EmptyStr)) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "c" =~ App EmptyStr (Char c): *)
-- Example test_der4 : match_eps (derive c (App EmptyStr (Char c))) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "c" =~ Star c: *)
-- Example test_der5 : match_eps (derive c (Star (Char c))) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "cd" =~ App (Char c) (Char d): *)
-- Example test_der6 :
--   match_eps (derive d (derive c (App (Char c) (Char d)))) = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** "cd" =~ App (Char d) (Char c): *)
-- Example test_der7 :
--   match_eps (derive d (derive c (App (Char d) (Char c)))) = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--

def c : UInt8 := 99
def d : UInt8 := 100
theorem test_der0 : match_eps (derive c .emptySet) = false := by sorry
theorem test_der1 : match_eps (derive c (.char c)) = true := by sorry
theorem test_der2 : match_eps (derive c (.char d)) = false := by sorry
theorem test_der3 : match_eps (derive c (.app (.char c) .eps)) = true := by sorry
theorem test_der4 : match_eps (derive c (.app .eps (.char c))) = true := by sorry
theorem test_der5 : match_eps (derive c (.star (.char c))) = true := by sorry
theorem test_der6 : match_eps (derive d (derive c (.app (.char c) (.char d)))) = true := by sorry
theorem test_der7 : match_eps (derive d (derive c (.app (.char d) (.char c)))) = false := by sorry

-- (** **** Exercise: 4 stars, standard, optional (derive_corr)
-- **** 연습문제: 별 4개, 표준, 선택 (derive_corr)
--
--     Prove that [derive] in fact always derives strings.
-- [derive]가 항상 올바른 도함수를 구한다는 것을 증명하라.
--
--     Hint: one proof performs induction on [re], although you'll need
--     to carefully choose the property that you prove by induction by
--     generalizing the appropriate terms.
-- 힌트: 한 가지 방법은 [re]에 귀납법을 적용하는 것이다. 적절한 항을 일반화해 어떤 성질에 귀납법을
-- 적용할지 신중하게 골라야 한다.
--
--     Hint: if your definition of [derive] applies [match_eps] to a
--     particular regex [re], then a natural proof will apply
--     [match_eps_refl] to [re] and destruct the result to generate cases
--     with assumptions that the [re] does or does not match the empty
--     string.
-- 힌트: [derive]의 정의에서 특정 정규 표현식 [re]에 [match_eps]를 적용했다면, [re]에
-- [match_eps_refl]을 적용하고 결과를 분해해 보라. 그러면 [re]가 빈 문자열과 일치한다는 가정과
-- 일치하지 않는다는 가정을 각 경우에 얻는다.
--
--     Hint: You can save quite a bit of work by using lemmas proved
--     above. In particular, to prove many cases of the induction, you
--     can rewrite a [Prop] over a complicated regex (e.g., [s =~ Union
--     re0 re1]) to a Boolean combination of [Prop]'s over simple
--     regex's (e.g., [s =~ re0 \/ s =~ re1]) using lemmas given above
--     that are logical equivalences. You can then reason about these
--     [Prop]'s naturally using [intro] and [destruct]. *)
-- 힌트: 위의 보조정리를 활용하면 작업을 크게 줄일 수 있다. 특히 논리적 동치인 보조정리로 복잡한
-- 정규 표현식에 대한 [Prop], 예를 들어 [s =~ Union re0 re1]을 단순한 정규 표현식들에 관한 명제의
-- 논리 조합 [s =~ re0 \/ s =~ re1]로 바꿔 쓸 수 있다. 그러면 많은 귀납 단계에서 [intro]와
-- [destruct]로 자연스럽게 추론할 수 있다.
-- Lemma derive_corr : derives derive.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

theorem derive_corr : derives derive := by sorry

-- (** We'll define the regex matcher using [derive]. However, the only
--     property of [derive] that you'll need to use in all proofs of
--     properties of the matcher is [derive_corr]. *)
-- 매처는 [derive]를 사용해 정의한다. 하지만 매처의 성질을 증명할 때 [derive]에 대해 쓸 성질은
-- [derive_corr]뿐이다.
--
-- (** A function [m] _matches regexes_ if, given string [s] and regex [re],
--     it evaluates to a value that reflects whether [re] matches
--     [s]. I.e., [m] holds the following property: *)
-- 함수 [m]이 문자열 [s]와 정규 표현식 [re]를 받아 [re]가 [s]와 일치하는지를 반영하는 값을 계산하면
-- _정규 표현식의 일치를 판정한다_고 한다. 곧 [m]은 다음 성질을 만족한다.
-- Definition matches_regex m : Prop :=
--   forall (s : string) re, reflect (s =~ re) (m s re).
--
-- (** **** Exercise: 2 stars, standard, optional (regex_match)
-- **** 연습문제: 별 2개, 표준, 선택 (regex_match)
--
--     Complete the definition of [regex_match] so that it matches
--     regexes. *)
-- 정규 표현식의 일치를 판정하도록 [regex_match]의 정의를 완성하라.
-- Fixpoint regex_match (s : string) (re : reg_exp ascii) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (regex_match_correct)
-- **** 연습문제: 별 3개, 표준, 선택 (regex_match_correct)
--
--     Finally, prove that [regex_match] in fact matches regexes.
-- 마지막으로 [regex_match]가 실제로 정규 표현식의 일치를 판정함을 증명하라.
--
--     Hint: if your definition of [regex_match] applies [match_eps] to
--     regex [re], then a natural proof applies [match_eps_refl] to [re]
--     and destructs the result to generate cases in which you may assume
--     that [re] does or does not match the empty string.
-- 힌트: [regex_match]의 정의에서 [re]에 [match_eps]를 적용했다면, [re]에 [match_eps_refl]을
-- 적용하고 결과를 분해하라. 각 경우에 [re]가 빈 문자열과 일치하거나 일치하지 않는다고 가정할 수
-- 있다.
--
--     Hint: if your definition of [regex_match] applies [derive] to
--     character [x] and regex [re], then a natural proof applies
--     [derive_corr] to [x] and [re] to prove that [x :: s =~ re] given
--     [s =~ derive x re], and vice versa. *)
-- 힌트: [regex_match]의 정의에서 문자 [x]와 정규 표현식 [re]에 [derive]를 적용했다면, [x]와 [re]에
-- [derive_corr]를 적용하라. [s =~ derive x re]에서 [x :: s =~ re]를 얻을 수 있고 반대 방향도 얻을
-- 수 있다.
-- Theorem regex_match_correct : matches_regex regex_match.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--

def matches_regex (m : Input → RegExp UInt8 → Bool) := ∀ s r, Reflect (Matches s r) (m s r)
def regex_match : Input → RegExp UInt8 → Bool := by sorry
theorem regex_match_correct : matches_regex regex_match := by sorry

-- (* 2026-08-24 10:03 *)

end LF.IndProp
