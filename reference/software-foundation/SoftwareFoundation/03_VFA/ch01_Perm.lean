import Std

namespace VFA.Perm

-- (** * Perm: Basic Techniques for Comparisons and Permutations *)
-- * Perm: 비교와 순열 증명의 기초
-- 
-- (** Consider these algorithms and data structures:
-- 다음 알고리즘과 자료구조를 생각해 보자.
--     - sort a sequence of numbers
-- - 수열 정렬
--     - finite maps from numbers to (arbitrary-type) data
-- - 수를 키로 삼고 임의 타입의 데이터를 값으로 담는 유한 맵
--     - finite maps from any ordered type to (arbitrary-type) data
-- - 순서가 있는 임의 타입의 키에 임의 타입의 값을 대응시키는 유한 맵
--     - priority queues: finding/deleting the highest number in a set
-- - 집합에서 가장 큰 수를 찾거나 제거하는 우선순위 큐
-- 
--     To prove the correctness of such programs, we need to reason about
--     comparisons, and about whether two collections have the same
--     contents.  In this chapter, we introduce some techniques for
--     reasoning about:
-- 이런 프로그램의 정확성을 증명하려면 값의 비교를 다루고 두 컬렉션의 내용이 같은지 판단해야 한다.
-- 이 장에서는 다음 두 주제를 추론하는 기법을 소개한다.
-- 
--     - less-than comparisons on natural numbers, and
-- - 자연수의 작다 관계
--     - permutations (rearrangements of lists).
-- - 순열, 즉 리스트 원소의 재배열
-- 
--     In later chapters, we'll apply these proof techniques to reasoning
--     about algorithms and data structures. *)
-- 이후 장에서는 이러한 증명 기법을 알고리즘과 자료구조에 적용한다.
-- 
-- (* ################################################################# *)
-- (** * The Coq Standard Library *)
-- * Coq 표준 라이브러리
-- 
-- (** In this volume, we're going to import the definitions and theorems
--     we need directly from Rocq's standard library, rather than from
--     chapters in Volume 1.  You should not notice much difference,
--     though, because we've been careful to name our own definitions and
--     theorems the same as their counterparts in the standard
--     library. *)
-- 이 권에서는 필요한 정의와 정리를 1권에서 가져오는 대신 Rocq 표준 라이브러리에서 직접 불러온다.
-- 1권의 정의와 정리도 표준 라이브러리의 이름에 맞췄으므로 큰 차이는 느끼지 못할 것이다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.  (* for manual grading *)
-- 수동 채점용
-- From Stdlib Require Export Bool.
-- From Stdlib Require Export Arith.Arith.
-- From Stdlib Require Export PeanoNat.
-- From Stdlib Require Export Arith.EqNat.
-- From Stdlib Require Export Lia.
-- From Stdlib Require Export List.
-- Export ListNotations.
-- From Stdlib Require Export Permutation.
-- 
-- (* ################################################################# *)
-- (** * The Less-Than Order on the Natural Numbers *)
-- * 자연수의 작다 관계
-- 
-- (** In our proofs about searching and sorting algorithms, we
--     often have to reason about the less-than order on natural numbers.
--     Recall that the Coq standard library contains both propositional
--     and Boolean less-than operators on natural numbers.  We write [x <
--     y] for the proposition that [x] is less than [y]: *)
-- 탐색과 정렬 알고리즘을 증명할 때는 자연수의 대소 관계를 자주 다룬다. Coq 표준 라이브러리에는
-- 이를 위한 명제 연산자와 불리언 연산자가 모두 있다. [x]가 [y]보다 작다는 명제는 [x < y]라고 쓴다.
-- 
-- Locate "_ < _". (* "x < y" := lt x y *)
#check (fun x y : Nat => x < y)

-- Check lt : nat -> nat -> Prop.
-- 
-- (** And we write [x <? y] for the computation that returns [true] or
--     [false] depending on whether [x] is less than [y]: *)
-- [x]가 [y]보다 작은지 계산해 [true]나 [false]를 돌려주는 식은 [x <? y]라고 쓴다.
-- 
-- Locate "_ <? _". (* x <? y  := Nat.ltb x y *)
#check (fun x y : Nat => decide (x < y))

-- Check Nat.ltb : nat -> nat -> bool.
-- 
-- (** Operation [<] is a reflection of [<?], as discussed in
--     [Logic] and [IndProp]. The [Nat] module has a
--     theorem showing how they relate: *)
-- [Logic]과 [IndProp]에서 살펴봤듯이 [<]는 [<?]를 반영한다. [Nat] 모듈에서 두 연산자의 관계를
-- 나타내는 정리를 찾을 수 있다.
-- 
example (n m : Nat) : decide (n < m) = true ↔ n < m := by simp

-- Check Nat.ltb_lt : forall n m : nat, (n <? m) = true <-> n < m.
-- 
-- (** The [Nat] module contains a synonym for [lt]. *)
-- [Nat] 모듈에는 [lt]의 다른 이름도 있다.
-- 
#print Nat.lt

-- Print Nat.lt. (* Nat.lt = lt *)
-- 
-- (** For unknown reasons, [Nat] does not define [>=?] or [>?].  So we
--     define them here: *)
-- 이유는 알 수 없지만 [Nat]에는 [>=?]와 [>?]가 없다. 여기서 직접 정의하자.
-- 

def geb (n m : Nat) := decide (m ≤ n)

-- Definition geb (n m : nat) := m <=? n.
-- Hint Unfold geb : core.
local infix:50 " ≥? " => geb
#eval 4 ≥? 3

-- Infix ">=?" := geb (at level 70) : nat_scope.
-- 

def gtb (n m : Nat) := decide (m < n)

-- Definition gtb (n m : nat) := m <? n.
-- Hint Unfold gtb : core.
local infix:50 " >? " => gtb
#eval 3 >? 4

-- Infix ">?" := gtb (at level 70) : nat_scope.
-- 
-- (* ================================================================= *)
-- (** ** The Lia Tactic *)
-- ** lia 전술
-- 
-- (** Reasoning about inequalities by hand can be a little painful. Luckily, Coq
--     provides a tactic called [lia] that is quite helpful. *)
-- 부등식을 하나하나 손으로 증명하려면 번거롭다. Coq에서는 이럴 때 [lia] 전술의 도움을 받을 수
-- 있다.
-- 
-- Theorem lia_example1:
--  forall i j k,
--     i < j ->
--     ~ (k - 3 <= j) ->
--    k > i.
-- Proof.
--   intros.
-- 
-- 전이성을 직접 적용할 때는 `#check`로 가설의 순서를 확인한다.
#check Nat.lt_trans
#check Nat.lt_of_not_ge

example (i j k : Nat) (hij : i < j) (hk : ¬ k - 3 ≤ j) : k > i := by
  have hjk : j < k - 3 := Nat.lt_of_not_ge hk
  exact Nat.lt_of_lt_of_le (Nat.lt_trans hij hjk) (Nat.sub_le k 3)

-- (** The hard way to prove this is by hand. *)
-- 먼저 손으로 증명하는 어려운 방법부터 시도해 보자.
-- 
--   (* try to remember the name of the lemma about negation and [<=] *)
-- 부정과 [<=]의 관계를 나타내는 보조정리의 이름을 떠올려 보자.
--   Search (~ _ <= _ -> _).
--   apply not_le in H0.
--   (* [>] is defined using [<]. Let's convert all inequalities to [<]. *)
-- [>]는 [<]로 정의된다. 부등식을 모두 [<] 형태로 바꾸자.
--   unfold gt in H0.
--   unfold gt.
--   (* try to remember the name of the transitivity lemma about [>] *)
-- [>]의 추이성을 나타내는 보조정리의 이름을 떠올려 보자.
--   Search (_ < _ -> _ < _ -> _ < _).
--   apply Nat.lt_trans with j.
--   apply H.
--   apply Nat.lt_trans with (k-3).
--   apply H0.
--   (* Is [k] greater than [k-3]? On the integers, sure. But we're working
--      with natural numbers, which truncate subtraction at zero. *)
-- [k]는 [k-3]보다 큰가? 정수라면 그렇다. 하지만 여기서 다루는 자연수 뺄셈은 결과가 음수가 되면
-- 0에서 멈춘다.
-- Abort.
-- 

theorem truncated_subtraction : ¬ (∀ k : Nat, k > k - 3) := fun h => (Nat.lt_irrefl 0) (h 0)

-- Theorem truncated_subtraction: ~ (forall k:nat, k > k - 3).
-- Proof.
--   intros contra.
--   (* [specialize] applies a hypothesis to an argument *)
-- [specialize]는 가설에 인자를 적용한다.
--   specialize (contra 0).
--   simpl in contra.
--   inversion contra.
-- Qed.
-- 
-- (** Since subtraction is truncated, does [lia_example1] actually hold?
--     It does. Let's try again, the hard way, to find the proof. *)
-- 뺄셈의 결과가 0에서 멈춘다면 [lia_example1]은 정말 성립할까? 그렇다. 다시 손으로 증명을
-- 찾아보자.
-- 

theorem lia_example1 (i j k : Nat) (h : i < j) (h' : ¬ k - 3 ≤ j) : k > i := by omega

-- Theorem lia_example1:
--  forall i j k,
--     i < j ->
--     ~ (k - 3 <= j) ->
--    k > i.
-- Proof. (* try again! *)
-- 다시 시도해 보자!
--   intros.
--   apply not_le in H0.
--   unfold gt in H0.
--   unfold gt.
--   (* try to remember the name ... *)
-- 이름이 무엇이었는지 떠올려 보자.
--   Search (_ < _ -> _ <= _ -> _ < _).
--   apply Nat.lt_le_trans with j.
--   apply H.
--   apply Nat.le_trans with (k-3).
--   Search (_ < _ -> _ <= _).
--   apply Nat.lt_le_incl.
--   auto.
--   apply Nat.le_sub_l.
-- Qed.
-- 
-- (** That was tedious.  Here's a much easier way: *)
-- 꽤 번거로운 증명이었다. 훨씬 쉬운 방법이 있다.
-- 

theorem lia_example2 (i j k : Nat) (h : i < j) (h' : ¬ k - 3 ≤ j) : k > i :=
  lia_example1 i j k h h'

-- Theorem lia_example2:
--  forall i j k,
--     i < j ->
--     ~ (k - 3 <= j) ->
--    k > i.
-- Proof.
--   intros.
--   lia.
-- Qed.
-- 
-- (** Lia is a decision procedure for integer linear arithemetic.
--     The [lia] tactic was made available by importing [Lia] at the
--     beginning of the file.  The tactic
--     works with Coq types [Z] and [nat], and these operators: [<] [=] [>]
--     [<=] [>=] [+] [-] [~], as well as multiplication by small integer
--     literals (such as 0,1,2,3...), and some uses of [\/], [/\], and [<->].
-- Lia는 정수 선형 산술의 결정 절차다. 파일 앞부분에서 [Lia]를 불러왔으므로 [lia] 전술을 사용할 수
-- 있다. [lia]는 Coq의 [Z]와 [nat] 타입에서 [<], [=], [>], [<=], [>=], [+], [-], [~]를 다룬다. 0,
-- 1, 2, 3 같은 작은 정수 리터럴에 의한 곱셈도 처리하고, [\/], [/\], [<->]도 일부 형태에서는
-- 처리한다.
-- 
--     Lia does not "understand" other operators.  It treats
--     expressions such as [f x y] as variables.  That is, it
--     can prove [f x y > a * b -> f x y + 3 >= a * b], in the same way it
--     would prove [u > v -> u + 3 >= v].
-- Lia는 그 밖의 연산자의 의미까지 해석하지는 않는다. 예를 들어 [f x y] 같은 식은 변수처럼
-- 취급한다. 그래서 [u > v -> u + 3 >= v]를 증명하는 방식 그대로
-- [f x y > a * b -> f x y + 3 >= a * b]도 증명할 수 있다.
-- *)
-- 

theorem lia_example_3 (f : Nat → Nat → Nat) (a b x y : Nat) (h : f x y > a*b) :
    f x y + 3 ≥ a*b := by omega

-- Theorem lia_example_3 : forall (f : nat -> nat -> nat) a b x y,
--     f x y > a * b -> f x y + 3 >= a * b.
-- Proof.
--   intros. lia.
-- Qed.
-- 
-- 
-- 
-- (* ################################################################# *)
-- (** * Swapping *)
-- * 원소 교환
-- 
-- (** Consider trying to sort a list of natural numbers.  As a small piece of
--     a sorting algorithm, we might need to swap the first two elements of a list
--     if they are out of order. *)
-- 자연수 리스트를 정렬한다고 하자. 정렬의 한 단계로 맨 앞 두 원소의 순서가 뒤집혀 있으면 둘을
-- 교환해야 할 수 있다.
-- 

def maybe_swap : List Nat → List Nat
  | a :: b :: rest => if a > b then b :: a :: rest else a :: b :: rest
  | l => l

-- Definition maybe_swap (al: list nat) : list nat :=
--   match al with
--   | a :: b :: ar => if a >? b then b :: a :: ar else a :: b :: ar
--   | _ => al
--   end.
-- 

theorem maybe_swap_123 : maybe_swap [1,2,3] = [1,2,3] := rfl

-- Example maybe_swap_123:
--   maybe_swap [1; 2; 3] = [1; 2; 3].
-- Proof. reflexivity. Qed.
-- 

theorem maybe_swap_321 : maybe_swap [3,2,1] = [2,3,1] := rfl

-- Example maybe_swap_321:
--   maybe_swap [3; 2; 1] = [2; 3; 1].
-- Proof. reflexivity. Qed.
-- 
-- (** Applying [maybe_swap] twice should give the same result as applying it once.
--     That is, [maybe_swap] is _idempotent_. *)
-- [maybe_swap]을 두 번 적용해도 한 번 적용한 것과 결과가 같아야 한다. 이런 성질을 멱등성이라고
-- 한다.
-- 
-- Theorem maybe_swap_idempotent: forall al,
--     maybe_swap (maybe_swap al) = maybe_swap al.
-- Proof.
--   intros [ | a [ | b al]]; simpl; try reflexivity.
--   destruct (a >? b) eqn:H1; simpl.
--   - destruct (b >? a) eqn:H2; simpl.
--     + (** Now what?  We have a contradiction in the hypotheses: it
--           cannot hold that [a] is less than [b] and [b] is less than
--           [a].  Unfortunately, [lia] cannot immediately show that
--           for us, because it reasons about comparisons in [Prop] not
--           [bool]. *)
-- 이제 어떻게 해야 할까? 가설은 서로 모순이다. [a]가 [b]보다 작으면서 동시에 [b]가 [a]보다 작을
-- 수는 없다. 그러나 [lia]는 [bool]이 아니라 [Prop]의 비교를 다루므로 이 모순을 바로 찾아내지
-- 못한다.
--       Fail lia.
-- Abort.
-- 
-- (** Of course we could finish the proof by reasoning directly about
--     inequalities in [bool].  But this situation is going to occur
--     repeatedly in our study of sorting. *)
-- 물론 [bool]의 비교를 직접 따져 증명을 끝낼 수도 있다. 하지만 정렬을 다루다 보면 같은 상황이
-- 반복된다.
-- 
-- (** Let's set up some machinery to enable using [lia] on boolean
--     tests. *)
-- 불리언 비교에도 [lia]를 사용할 수 있도록 준비해 두자.
-- 
-- (* ================================================================= *)
-- (** ** Reflection *)
-- ** 반영
-- 
-- (** The [reflect] type, defined in the standard library (and presented
--     in [IndProp]), relates a proposition to a Boolean. That is,
--     a value of type [reflect P b] contains a proof of [P] if [b] is
--     [true], or a proof of [~ P] if [b] is [false]. *)
-- 표준 라이브러리에 정의되어 있고 [IndProp]에서 소개한 [reflect]는 명제와 불리언을 연결한다.
-- [reflect P b] 타입의 값은 [b]가 [true]이면 [P]의 증명을, [false]이면 [~ P]의 증명을 담는다.
-- 
-- Print reflect.
-- 
-- (*

inductive Reflect (p : Prop) : Bool → Type where
  | isTrue : p → Reflect p true
  | isFalse : (¬ p) → Reflect p false

def reflect_decide (p : Prop) [Decidable p] : Reflect p (decide p) :=
  if h : p then
    by simpa [h] using Reflect.isTrue h
  else
    by simpa [h] using Reflect.isFalse h

-- Inductive reflect (P : Prop) : bool -> Set :=
--   | ReflectT :   P -> reflect P true
--   | ReflectF : ~ P -> reflect P false
--  *)
-- 
-- (** The standard library proves a theorem that says if [P] is provable
--     whenever [b = true] is provable, then [P] reflects [b]. *)
-- 표준 라이브러리에는 [b = true]를 증명할 수 있을 때마다 [P]도 증명할 수 있는 관계를 이용해 [P]가
-- [b]를 반영함을 보이는 정리가 있다.
-- 
def iff_reflect (p : Prop) (b : Bool) (h : p ↔ b = true) : Reflect p b := by
  cases b with
  | true => exact .isTrue (h.mpr rfl)
  | false => exact .isFalse (fun hp => Bool.noConfusion (h.mp hp))

#print Reflect
#check iff_reflect

-- Check iff_reflect : forall (P : Prop) (b : bool),
--     P <-> b = true -> reflect P b.
-- 
-- (** Using that theorem, we can quickly prove that the propositional
--     (in)equality operators are reflections of the Boolean
--     operators. *)
-- 이 정리를 쓰면 명제 형태의 등식·부등식 연산자가 대응하는 불리언 연산자를 반영한다는 사실을 쉽게
-- 증명할 수 있다.
-- 

def eqb_reflect (x y : Nat) := reflect_decide (x = y)

-- Lemma eqb_reflect : forall x y, reflect (x = y) (x =? y).
-- Proof.
--   intros x y. apply iff_reflect. symmetry.
--   apply Nat.eqb_eq.
-- Qed.
-- 

def ltb_reflect (x y : Nat) := reflect_decide (x < y)

-- Lemma ltb_reflect : forall x y, reflect (x < y) (x <? y).
-- Proof.
--   intros x y. apply iff_reflect. symmetry.
--   apply Nat.ltb_lt.
-- Qed.
-- 

def leb_reflect (x y : Nat) := reflect_decide (x ≤ y)

-- Lemma leb_reflect : forall x y, reflect (x <= y) (x <=? y).
-- Proof.
--   intros x y. apply iff_reflect. symmetry.
--   apply Nat.leb_le.
-- Qed.
-- 

def gtb_reflect (x y : Nat) := reflect_decide (x > y)

-- Lemma gtb_reflect : forall x y, reflect (x > y) (x >? y).
-- Proof.
--   intros x y. apply iff_reflect. symmetry.
--   apply Nat.ltb_lt.
-- Qed.
-- 

def geb_reflect (x y : Nat) := reflect_decide (x ≥ y)

-- Lemma geb_reflect : forall x y, reflect (x >= y) (x >=? y).
-- Proof.
--   intros x y. apply iff_reflect. symmetry.
--   apply Nat.leb_le.
-- Qed.
-- 
-- (** Here's an example of how you could use these lemmas.  Suppose you
--     have this simple program, [(if a <? 5 then a else 2)], and you
--     want to prove that it evaluates to a number smaller than 6.  You
--     can use [ltb_reflect] "by hand": *)
-- 이 보조정리들을 사용하는 예를 보자. [(if a <? 5 then a else 2)]의 계산 결과가 6보다 작음을
-- 증명하려면 [ltb_reflect]를 직접 사용할 수 있다.
-- 

theorem reflect_example1 (a : Nat) : (if a < 5 then a else 2) < 6 := by split <;> omega

-- Example reflect_example1: forall a,
--     (if a <? 5 then a else 2) < 6.
-- Proof.
--   intros a.
--   (* The next two lines aren't strictly necessary, but they
--      help make it clear what [destruct] does. *)
-- 다음 두 줄은 꼭 필요하지 않지만 [destruct]가 하는 일을 드러내 준다.
--   assert (R: reflect (a < 5) (a <? 5)) by apply ltb_reflect.
--   remember (a <? 5) as guard.
--   destruct R as [H|H] eqn:HR.
--   * (* ReflectT *) lia.
--   * (* ReflectF *) lia.
-- Qed.
-- 
-- (** For the [ReflectT] constructor, the guard [a <? 5] must be equal
--     to [true]. The [if] expression in the goal has already been
--     simplified to take advantage of that fact. Also, for [ReflectT] to
--     have been used, there must be evidence [H] that [a < 5] holds.
--     From there, all that remains is to show [a < 5] entails [a < 6].
--     The [lia] tactic, which is capable of automatically proving some
--     theorems about inequalities, succeeds.
-- 생성자가 [ReflectT]이면 조건 [a <? 5]는 [true]여야 한다. 목표의 [if] 식은 이미 그 사실에 따라
-- 단순화되었다. [ReflectT]를 만들려면 [a < 5]의 증거 [H]도 있어야 한다. 이제 [a < 5]에서 [a < 6]을
-- 보이기만 하면 된다. 부등식 증명을 자동화하는 [lia]가 이 목표를 해결한다.
-- 
--     For the [ReflectF] constructor, the guard [a <? 5] must be equal
--     to [false]. So the [if] expression simplifies to [2 < 6], which is
--     immediately provable by [lia]. *)
-- 생성자가 [ReflectF]이면 조건 [a <? 5]는 [false]여야 한다. 목표의 [if] 식은 [2 < 6]으로 줄어들어
-- [lia]가 곧바로 증명한다.
-- 
-- (** A less didactic version of the above proof wouldn't do the
--     [assert] and [remember]: we can directly skip to [destruct]. *)
-- 위 증명에서 설명을 위한 단계를 생략하면 [assert]와 [remember]를 거치지 않고 바로 [destruct]를 쓸
-- 수 있다.
-- 

theorem reflect_example1' (a : Nat) : (if a < 5 then a else 2) < 6 := reflect_example1 a

-- Example reflect_example1': forall a,
--     (if a <? 5 then a else 2) < 6.
-- Proof.
--   intros a. destruct (ltb_reflect a 5); lia.
-- Qed.
-- 
-- (** But even that proof is a little unsatisfactory. The original expression,
--     [a <? 5], is not perfectly apparent from the expression [ltb_reflect a 5]
--     that we pass to [destruct]. *)
-- 하지만 이 증명도 조금 아쉽다. [destruct]에 넘긴 [ltb_reflect a 5]만 보고는 원래의 조건식
-- [a <? 5]가 바로 눈에 들어오지 않는다.
-- 
-- (** It would be nice to be able to just say something like [destruct
--     (a <? 5)] and get the reflection "for free."  That's what we'll
--     engineer, next. *)
-- [destruct (a <? 5)]처럼 조건식을 그대로 쓰면서 반영까지 자동으로 처리할 수 있으면 좋겠다.
-- 다음으로 그 전술을 만들어 보자.
-- 
-- (* ================================================================= *)
-- (** ** A Tactic for Boolean Destruction *)
-- ** 불리언의 경우를 나누는 전술
-- 
-- (** We're now going to build a tactic that you'll want to _use_, but
--     you won't need to understand the details of how to _build_ it
--     yourself.
-- 앞으로 자주 쓸 전술을 하나 만들자. 전술을 쓰기 위해 구현의 세세한 부분까지 이해할 필요는 없다.
-- 
--     Let's put several of these [reflect] lemmas into a Hint database.
--     We call it [bdestruct], because we'll use it in our
--     boolean-destruction tactic: *)
-- 먼저 [reflect]에 관한 보조정리들을 힌트 데이터베이스에 넣는다. 불리언의 경우를 나누는 전술에서
-- 사용할 것이므로 이름을 [bdestruct]로 정한다.
-- 
-- Hint Resolve ltb_reflect leb_reflect gtb_reflect geb_reflect eqb_reflect : bdestruct.
-- 
-- (** Here is the tactic, the body of which you do not need to
--     understand.  Invoking [bdestruct] on Boolean expression [b] does
--     the same kind of reasoning we did above: reflection and
--     destruction.  It also attempts to simplify negations involving
--     inequalities in hypotheses. *)
-- 전술의 내부 구현은 지금 모두 이해하지 않아도 된다. 불리언 식 [b]에 [bdestruct]를 적용하면 위에서
-- 했던 반영과 경우 나누기를 함께 수행한다. 가설에 있는 부정된 부등식도 단순화하려고 시도한다.
-- 
-- Lean의 `if`는 결정 가능한 명제를 직접 받는다. 조건으로 경우를 나누면
-- 각 가지에서 같은 가설을 사용해 조건식을 단순화할 수 있다.
local macro "bdestruct " p:term : tactic =>
  `(tactic| by_cases guard : $p <;> simp [guard])

-- Ltac bdestruct X :=
--   let H := fresh in let e := fresh "e" in
--    evar (e: Prop);
--    assert (H: reflect e X); subst e;
--     [ auto with bdestruct
--     | destruct H as [H|H];
--        [ | try first [apply not_lt in H | apply not_le in H]]].
-- 
-- (** This tactic makes quick, easy-to-read work of our running example. *)
-- 이 전술을 쓰면 앞서 보았던 예제의 증명이 짧고 읽기 쉬워진다.
-- 

theorem reflect_example2 (a : Nat) : (if a < 5 then a else 2) < 6 := by
  bdestruct (a < 5) <;> omega

-- Example reflect_example2: forall a,
--     (if a <? 5 then a else 2) < 6.
-- Proof.
--   intros.
--   bdestruct (a <? 5);  (* instead of: [destruct (ltb_reflect a 5)]. *)
-- [destruct (ltb_reflect a 5)]를 대신한다.
--   lia.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Finishing the [maybe_swap] Proof *)
-- ** [maybe_swap] 증명 마무리하기
-- 
-- (** Now that we have [bdestruct], we can finish the proof of [maybe_swap]'s
--     idempotence. *)
-- 이제 [bdestruct]로 [maybe_swap]의 멱등성 증명을 끝낼 수 있다.
-- 

theorem maybe_swap_idempotent : ∀ l, maybe_swap (maybe_swap l) = maybe_swap l
  | [] => rfl
  | [_] => rfl
  | a :: b :: t => by
    by_cases h : a > b
    · simp [maybe_swap, h, Nat.not_lt_of_ge (Nat.le_of_lt h)]
    · simp [maybe_swap, h]

-- Theorem maybe_swap_idempotent: forall al,
--     maybe_swap (maybe_swap al) = maybe_swap al.
-- Proof.
--   intros [ | a [ | b al]]; simpl; try reflexivity.
--   bdestruct (a >? b); simpl.
--   (** Note how [a > b] is a hypothesis, rather than [a >? b = true]. *)
-- 가설에 [a >? b = true]가 아니라 [a > b]가 들어온다는 점에 주목하자.
--   - bdestruct (b >? a); simpl.
--     + (** [lia] can take care of the contradictory propositional inequalities. *)
-- 명제 형태의 부등식들이 서로 모순이면 [lia]가 처리할 수 있다.
--       lia.
--     + reflexivity.
--   - bdestruct (a >? b); simpl.
--     + lia.
--     + reflexivity.
-- Qed.
-- 
-- (** When proving theorems about a program that uses Boolean
--     comparisons, use [bdestruct] followed by [lia], rather than
--     [destruct] followed by application of various theorems about
--     Boolean operators. *)
-- 불리언 비교를 사용하는 프로그램을 증명할 때는 [destruct] 후에 여러 불리언 정리를 일일이 적용하는
-- 대신 [bdestruct] 다음에 [lia]를 사용하자.
-- 
-- (* ################################################################# *)
-- (** * Permutations *)
-- * 순열
-- 
-- (** Another useful fact about [maybe_swap] is that it doesn't add or
--     remove elements from the list: it only reorders them.  That is,
--     the output list is a permutation of the input.  List [al] is a
--     _permutation_ of list [bl] if the elements of [al] can be
--     reordered to get the list [bl].  Note that reordering does not
--     permit adding or removing duplicate elements. *)
-- [maybe_swap]에는 또 다른 성질이 있다. 리스트에 원소를 추가하거나 제거하지 않고 순서만 바꾼다. 즉
-- 출력은 입력의 순열이다. [al]의 원소를 재배열해 [bl]을 얻을 수 있으면 [al]을 [bl]의 순열이라고
-- 한다. 같은 원소가 여러 번 등장하더라도 재배열 과정에서 그 개수를 바꿀 수는 없다.
-- 
-- (** Coq's [Permutation] library has an inductive definition of
--     permutations. *)
-- Coq의 [Permutation] 라이브러리는 순열을 귀납적으로 정의한다.
-- 
#print List.Perm

-- Print Permutation.
-- 
-- (*
--  Inductive Permutation {A : Type} : list A -> list A -> Prop :=
--   | perm_nil : Permutation [] []
--   | perm_skip : forall (x : A) (l l' : list A),
--                 Permutation l l' ->
--                 Permutation (x :: l) (x :: l')
--   | perm_swap : forall (x y : A) (l : list A),
--                 Permutation (y :: x :: l) (x :: y :: l)
--   | perm_trans : forall l l' l'' : list A,
--                  Permutation l l' ->
--                  Permutation l' l'' ->
--                  Permutation l l''.
--  *)
-- 
-- (** You might wonder, "is that really the right definition?"  And
--     indeed, it's important that we get a right definition, because
--     [Permutation] is going to be used in our specifications of
--     searching and sorting algorithms.  If we have the wrong
--     specification, then all our proofs of "correctness" will be
--     useless.
-- “이게 정말 올바른 정의일까?”라는 의문이 들 수 있다. [Permutation]은 탐색과 정렬 알고리즘의
-- 명세에 사용되므로 이 질문은 중요하다. 명세가 틀렸다면 아무리 ‘정확성’을 증명해도 소용없다.
-- 
--     It's not obvious that this is indeed the right specification of
--     permutations. (It happens to be, but that's not obvious.) To gain
--     confidence that we have the right specification, let's use it
--     prove some properties that permutations ought to have. *)
-- 이 정의가 올바른 순열 명세라는 사실은 한눈에 보이지 않는다. 실제로 올바르기는 하다. 확신을 얻기
-- 위해 순열이라면 마땅히 가져야 할 성질을 이 정의로 증명해 보자.
-- 
-- (** **** Exercise: 2 stars, standard (Permutation_properties)
-- **** 연습문제: 별 2개, 표준 (Permutation_properties)
-- 
--     Think of some desirable properties of the [Permutation] relation
--     and write them down informally in English, or a mix of Coq and
--     English.  Here are four to get you started:
-- [Permutation] 관계가 갖기를 바라는 성질을 몇 가지 떠올려 영어로, 또는 Coq 표기와 영어를 섞어
-- 비형식적으로 적어 보자. 다음 네 가지를 출발점으로 삼으면 된다.
-- 
--      - 1. If [Permutation al bl], then [length al = length bl].
-- - 1. [Permutation al bl]이면 [length al = length bl]이다.
--      - 2. If [Permutation al bl], then [Permutation bl al].
-- - 2. [Permutation al bl]이면 [Permutation bl al]이다.
--      - 3. [[1;1]] is NOT a permutation of [[1;2]].
-- - 3. [[1;1]]은 [[1;2]]의 순열이 아니다.
--      - 4. [[1;2;3;4]] IS a permutation of [[3;4;2;1]].
-- - 4. [[1;2;3;4]]는 [[3;4;2;1]]의 순열이다.
-- 
--    YOUR TASK: Add three more properties. Write them here: *)
-- 할 일: 성질 세 가지를 더 찾아 아래에 적자.
-- 
-- (** Now, let's examine all the theorems in the Coq library about
--     permutations: *)
-- 이제 Coq 라이브러리에 들어 있는 순열 관련 정리들을 살펴보자.
-- 
#check List.Perm.swap
#check List.Perm.append
#check List.Perm.symm

-- Search Permutation.  (* Browse through the results of this query! *)
-- 이 검색 결과를 훑어보자!
-- 
-- (** Which of the properties that you wrote down above have already
--     been proved as theorems by the Coq library developers?  Answer
--     here:
-- 위에 적은 성질 중 Coq 라이브러리 개발자들이 이미 정리로 증명한 것은 무엇인가? 여기에 답을 적자.
-- 
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.

def manual_grade_for_Permutation_properties : Option (Nat × String) := none

-- Definition manual_grade_for_Permutation_properties : option (nat*string) := None.
-- (** [] *)
-- 
-- (** Let's use the permutation theorems in the library to prove the
--     following theorem. *)
-- 라이브러리의 순열 정리를 이용해 다음 정리를 증명해 보자.
-- 

theorem butterfly (b u t e r f l y : Nat) :
    ([b,u,t,t,e,r] ++ [f,l,y]).Perm ([f,l,u,t,t,e,r] ++ [b,y]) := by
  have h₁ := List.perm_middle (a := f) (l₁ := [b,u,t,t,e,r]) (l₂ := [l,y])
  have h₂ := List.perm_middle (a := l) (l₁ := [b,u,t,t,e,r]) (l₂ := [y])
  have h₃ := List.perm_middle (a := b) (l₁ := [u,t,t,e,r]) (l₂ := [y])
  exact h₁.trans ((h₂.cons f).trans ((h₃.symm.cons l).cons f))

-- Example butterfly: forall b u t e r f l y : nat,
--   Permutation ([b;u;t;t;e;r]++[f;l;y]) ([f;l;u;t;t;e;r]++[b;y]).
-- Proof.
--   intros.
--   (** Let's group [[u;t;t;e;r]] together on both sides.  Tactic
--       [change t with u] replaces [t] with [u].  Terms [t] and [u] must
--       be _convertible_, here meaning that they evaluate to the same
--       term. *)
-- 양변에서 [[u;t;t;e;r]]를 하나로 묶자. 전술 [change t with u]는 [t]를 [u]로 바꾼다. 이때 [t]와
-- [u]는 변환 가능해야 한다. 여기서는 계산하면 같은 항이 된다는 뜻이다.
--   change [b;u;t;t;e;r] with ([b]++[u;t;t;e;r]).
--   change [f;l;u;t;t;e;r] with ([f;l]++[u;t;t;e;r]).
-- 
--   (** We don't actually need to know the list elements in
--       [[u;t;t;e;r]].  Let's forget about them and just remember them
--       as a variable named [utter]. *)
-- [[u;t;t;e;r]]의 원소가 무엇인지는 알 필요가 없다. 개별 원소는 잊고 리스트 전체를 [utter]라는
-- 변수로 기억하자.
--   remember [u;t;t;e;r] as utter. clear Hequtter.
-- 
--   (** Likewise, let's group [[f;l]] and remember it as a variable. *)
-- 마찬가지로 [[f;l]]도 묶어 변수로 기억하자.
--   change [f;l;y] with ([f;l]++[y]).
--   remember [f;l] as fl. clear Heqfl.
-- 
--   (** Next, let's cancel [fl] from both sides.  In order to do that,
--       we need to bring it to the beginning of each list. For the right
--       list, that follows easily from the associativity of [++].  *)
-- 이제 양변에서 [fl]을 소거하려면 각 리스트의 맨 앞으로 옮겨야 한다. 오른쪽에서는 [++]의
-- 결합법칙만으로 가능하다.
--   replace ((fl ++ utter) ++ [b;y]) with (fl ++ utter ++ [b;y])
--     by apply app_assoc.
-- 
--   (** But for the left list, we can't just use associativity.
--       Instead, we need to reason about permutations and use some
--       library theorems. *)
-- 왼쪽에서는 결합법칙만으로 부족하다. 순열의 성질과 라이브러리 정리를 활용해야 한다.
--   apply perm_trans with (fl ++ [y] ++ ([b] ++ utter)).
--   - replace (fl ++ [y] ++ [b] ++ utter) with ((fl ++ [y]) ++ [b] ++ utter).
--     + apply Permutation_app_comm.
--     + rewrite <- app_assoc. reflexivity.
-- 
--   - (** A library theorem will now help us cancel [fl]. *)
-- 이제 라이브러리 정리로 [fl]을 소거할 수 있다.
--     apply Permutation_app_head.
-- 
--   (** Next let's cancel [utter]. *)
-- 다음으로 [utter]를 소거하자.
--     apply perm_trans with (utter ++ [y] ++ [b]).
--     + replace ([y] ++ [b] ++ utter) with (([y] ++ [b]) ++ utter).
--       * apply Permutation_app_comm.
--       * rewrite app_assoc. reflexivity.
--     + apply Permutation_app_head.
-- 
--       (** Finally we're left with just [y] and [b]. *)
-- 마지막에는 [y]와 [b]만 남는다.
--       apply perm_swap.
-- Qed.
-- 
-- (** That example illustrates a general method for proving permutations
--     involving cons [::] and append [++]:
-- 이 예는 cons [::]와 이어 붙이기 [++]가 들어간 순열을 증명하는 일반적인 방법을 보여 준다.
-- 
--     - Identify some portion appearing in both sides.
-- - 양변에 공통으로 나타나는 부분을 찾는다.
--     - Bring that portion to the front on each side using lemmas such
--       as [Permutation_app_comm] and [perm_swap], with generous use of
--       [perm_trans].
-- - [Permutation_app_comm], [perm_swap] 같은 보조정리로 공통 부분을 양쪽 리스트의 맨 앞으로
-- 옮긴다. 여러 단계를 연결할 때는 [perm_trans]를 활용한다.
--     - Use [Permutation_app_head] to cancel an appended head.  You can
--       also use [perm_skip] to cancel a single element. *)
-- - [Permutation_app_head]로 앞에 붙은 공통 리스트를 소거한다. 원소 하나만 소거하려면 [perm_skip]을
-- 써도 된다.
-- 
-- (** **** Exercise: 3 stars, standard (permut_example)
-- **** 연습문제: 별 3개, 표준 (permut_example)
-- 
--     Use the permutation rules in the library to prove the following
--     theorem.  The following [Check] commands are a hint about useful
--     lemmas.  You don't need all of them, and depending on your
--     approach you will find some lemmas to be more useful than others.
--     Use [Search] to find others, if you like. *)
-- 라이브러리의 순열 규칙을 사용해 다음 정리를 증명하자. [Check] 명령들이 쓸 만한 보조정리를 알려
-- 준다. 전부 사용할 필요는 없고, 어떤 보조정리가 유용한지는 증명 방법에 따라 달라진다. 필요하면
-- [Search]로 더 찾아보자.
-- 
#check List.Perm.cons
#check List.Perm.trans
#check List.Perm.refl
#check List.perm_append_comm
#check List.append_assoc
#check List.append_nil
#check List.cons_append

-- Check perm_skip.
-- Check perm_trans.
-- Check Permutation_refl.
-- Check Permutation_app_comm.
-- Check app_assoc.
-- Check app_nil_r.
-- Check app_comm_cons.
-- 

theorem permut_example (a b : List Nat) :
    (5 :: 6 :: a ++ b).Perm ((5 :: b) ++ (6 :: a ++ [])) := by sorry

-- Example permut_example: forall (a b: list nat),
--   Permutation (5 :: 6 :: a ++ b) ((5 :: b) ++ (6 :: a ++ [])).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (not_a_permutation)
-- **** 연습문제: 별 2개, 표준 (not_a_permutation)
-- 
--     Prove that [[1;1]] is not a permutation of [[1;2]].
--     Hints are given as [Check] commands. *)
-- [[1;1]]이 [[1;2]]의 순열이 아님을 증명하자. [Check] 명령들에 힌트가 있다.
-- 
#check List.perm_cons
#check List.perm_singleton

-- Check Permutation_cons_inv.
-- Check Permutation_length_1_inv.
-- 

theorem not_a_permutation : ¬ ([1,1] : List Nat).Perm [1,2] := by sorry

-- Example not_a_permutation:
--   ~ Permutation [1;1] [1;2].
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Correctness of [maybe_swap] *)
-- ** [maybe_swap]의 정확성
-- 
-- (** Now we can prove that [maybe_swap] is a permutation: it reorders
--     elements but does not add or remove any. *)
-- 이제 [maybe_swap]의 결과가 입력의 순열임을 증명할 수 있다. 이 함수는 원소의 순서만 바꾸고 원소를
-- 추가하거나 제거하지 않는다.
-- 

theorem maybe_swap_perm : ∀ l : List Nat, l.Perm (maybe_swap l)
  | [] => .refl _
  | [_] => .refl _
  | a :: b :: t => by
    by_cases h : a > b
    · simpa [maybe_swap, h] using List.Perm.swap b a t
    · simp [maybe_swap, h]

-- Theorem maybe_swap_perm: forall al,
--   Permutation al (maybe_swap al).
-- Proof.
--   (* WORKED IN CLASS *)
--   unfold maybe_swap.
--   destruct al as [ | a [ | b al]].
--   - apply perm_nil.
--   - apply Permutation_refl.
--   - bdestruct (a >? b).
--     + apply perm_swap.
--     + apply Permutation_refl.
-- Qed.
-- 
-- (** And, we can prove that [maybe_swap] permutes elements such that
--     the first is less than or equal to the second. *)
-- 또한 [maybe_swap]이 순서를 바꾼 결과에서 첫 원소가 두 번째 원소보다 작거나 같다는 것도 증명할 수
-- 있다.
-- 

def first_le_second : List Nat → Prop
  | a :: b :: _ => a ≤ b
  | _ => True

-- Definition first_le_second (al: list nat) : Prop :=
--   match al with
--   | a :: b :: _ => a <= b
--   | _ => True
--   end.
-- 

theorem maybe_swap_correct (l : List Nat) :
    l.Perm (maybe_swap l) ∧ first_le_second (maybe_swap l) := by
  refine ⟨maybe_swap_perm l, ?_⟩
  match l with
  | [] | [_] => trivial
  | a :: b :: t =>
    by_cases h : a > b
    · simpa [maybe_swap, h, first_le_second] using Nat.le_of_lt h
    · simpa [maybe_swap, h, first_le_second] using Nat.le_of_not_gt h

-- Theorem maybe_swap_correct: forall al,
--     Permutation al (maybe_swap al)
--     /\ first_le_second (maybe_swap al).
-- Proof.
--   intros. split.
--   - apply maybe_swap_perm.
--   - (* WORKED IN CLASS *)
--     unfold maybe_swap.
--     destruct al as [ | a [ | b al]]; simpl; auto.
--     bdestruct (a >? b); simpl; lia.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * An Inversion Tactic *)
-- * 역전 전술
-- 
-- (** Coq's [inversion H] tactic is so good at extracting
--     information from the hypothesis [H] that [H] sometimes becomes
--     completely redundant, and one might as well [clear] it from the
--     goal.  Then, since the [inversion] typically creates some equality
--     facts, why not [subst]?  Tactic [inv] does just that. *)
-- Coq의 [inversion H]는 가설 [H]에서 정보를 충분히 끌어내므로 [H] 자체가 더는 필요하지 않을 때가
-- 있다. 이때는 [clear]로 지우면 된다. 또 [inversion]이 만들어 낸 등식은 [subst]로 대입할 수 있다.
-- [inv]는 이 과정을 묶은 전술이다.
-- 
-- 인덱스가 맞지 않는 생성자는 `cases`가 배제한다. 남은 등식은 `subst_vars`로 대입한다.
local macro "vfa_inv " h:Lean.Parser.Tactic.elimTarget : tactic =>
  `(tactic| cases $h <;> subst_vars)

example (x : Nat) (h : (some x : Option Nat) = none) : False := by
  vfa_inv h

-- Ltac inv H := inversion H; clear H; subst.
-- 
-- (** **** Exercise: 3 stars, standard (Forall_perm) *)
-- **** 연습문제: 별 3개, 표준 (Forall_perm)
-- 
-- (** [Forall] is Coq library's version of the [All] proposition defined
--     in [Logic], but defined as an inductive proposition rather
--     than a fixpoint.  Prove this lemma by induction.  You will need to
--     decide what to induct on: [al], [bl], [Permutation al bl], and
--     [Forall f al] are possibilities. *)
-- [Forall]은 [Logic]에서 정의한 명제 [All]에 대응하는 Coq 라이브러리의 정의다. 다만 고정점 대신
-- 귀납적 명제로 정의한다. 이 보조정리를 귀납법으로 증명하자. [al], [bl], [Permutation al bl],
-- [Forall f al] 중 무엇에 귀납법을 적용할지는 직접 결정해야 한다.
-- 

theorem Forall_perm (f : α → Prop) (al bl : List α) (h : al.Perm bl)
    (ha : ∀ a ∈ al, f a) : ∀ b ∈ bl, f b := by sorry

-- Theorem Forall_perm: forall {A} (f: A -> Prop) al bl,
--   Permutation al bl ->
--   Forall f al -> Forall f bl.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Summary: Comparisons and Permutations *)
-- * 비교와 순열 돌아보기
-- 
-- (** To prove correctness of algorithms for sorting and searching,
--     we'll reason about comparisons and permutations using the tools
--     developed in this chapter.  The [maybe_swap] program is a tiny
--     little example of a sorting program.  The proof style in
--     [maybe_swap_correct] will be applied (at a larger scale) in
--     the next few chapters. *)
-- 정렬과 탐색 알고리즘의 정확성을 증명할 때는 이 장의 도구로 비교와 순열을 다룬다. [maybe_swap]은
-- 아주 작은 정렬 프로그램이다. 다음 몇 장에서는 [maybe_swap_correct]의 증명 방식을 더 큰 예제에
-- 적용한다.
-- 
-- (* 2026-08-24 10:11 *)

end VFA.Perm
