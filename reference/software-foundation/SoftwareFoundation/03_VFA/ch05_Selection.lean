import Std
import SoftwareFoundation.«03_VFA».ch03_Multiset

namespace VFA.Selection

-- (** * Selection:  Selection Sort *)
-- * Selection: 선택 정렬
-- 
-- (** If you don't recall selection sort or haven't seen it in
--     a while, see Wikipedia or read any standard textbook; some
--     suggestions can be found in [Sort]. *)
-- 선택 정렬이 잘 기억나지 않거나 접한 지 오래되었다면 위키백과나 일반적인 알고리즘 교재를
-- 참고하자. [Sort]에도 추천 교재가 나와 있다.
-- 
-- (** The specification for sorting algorithms we developed in
--     [Sort] can also be used to verify selection sort.  The
--     selection-sort program itself is interesting, because writing it
--     in Coq will cause us to explore a new technique for convincing Coq
--     that a function terminates. *)
-- [Sort]에서 만든 정렬 알고리즘의 명세는 선택 정렬을 검증할 때도 사용할 수 있다. 선택 정렬을 Coq로
-- 작성하다 보면 함수가 종료한다는 것을 Coq에 보여 주는 새로운 기법이 필요하다는 점에서도 흥미롭다.
-- 
-- (** A couple of notes on efficiency:
-- 효율에 관해 두 가지를 짚어 두자.
-- 
--     - Selection sort, like insertion sort, runs in quadratic time.
--       But selection sort typically makes many more comparisons than
--       insertion sort, so insertion sort is usually preferable for
--       sorting small inputs.  Selection sort can beat insertion sort if
--       the cost of swapping elements is vastly higher than the cost of
--       comparing them, but that doesn't apply to functional lists.
-- - 선택 정렬은 삽입 정렬처럼 이차 시간이 걸린다. 보통 선택 정렬이 훨씬 많은 비교를 하므로 작은
-- 입력에는 삽입 정렬이 유리하다. 원소 교환 비용이 비교 비용보다 월등히 높으면 선택 정렬이 앞설 수
-- 있지만 함수형 리스트에는 해당하지 않는다.
-- 
--     - What you should really never use is bubble sort.  "Bubble sort
--       would be the wrong way to go."  Everybody should know that!  See
--       this video for a definitive statement:
-- - 정말 쓰지 말아야 할 것은 버블 정렬이다. “버블 정렬은 잘못된 선택일 겁니다.” 이 정도는 누구나
-- 알아야 하지 않을까! 단호한 대답은 다음 영상에서 들어 보자.
--         {https://www.youtube.com/watch?v=k4RRi_ntQc8&t=34} *)
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From VFA Require Import Perm.
#check List.Perm.cons
#check List.Perm.swap

-- Hint Constructors Permutation : core.
-- From Stdlib Require Export List.  (* for exercises involving [List.length] *)
-- [List.length]가 필요한 연습문제용
-- 
-- (* ################################################################# *)
-- (** * The Selection-Sort Program  *)
-- * 선택 정렬 프로그램
-- 
-- (** Selection sort on lists is more challenging to code in Coq
--     than insertion sort was. First, we write a helper function
--     to select the smallest element. *)
-- 리스트의 선택 정렬은 삽입 정렬보다 Coq로 작성하기가 까다롭다. 우선 최솟값을 선택하는 보조 함수를
-- 작성한다.
-- 
-- (* [select x l] is [(y, l')], where [y] is the smallest element
--    of [x :: l], and [l'] is all the remaining elements of [x :: l]. *)
-- [select x l]의 결과를 [(y, l')]라고 하자. [y]는 [x :: l]의 최솟값이고 [l']에는 [x :: l]에서
-- 선택한 원소를 제외한 나머지 원소가 모두 들어 있다.

def select (x : Nat) : List Nat → Nat × List Nat
  | [] => (x, [])
  | h :: t =>
    if x ≤ h then
      let (y, rest) := select x t
      (y, h :: rest)
    else
      let (y, rest) := select h t
      (y, x :: rest)

-- Fixpoint select (x: nat) (l: list nat) : nat * list nat :=
--   match l with
--   | [] => (x, [])
--   | h :: t =>
--     if x <=? h
--     then let (j, l') := select x t
--          in (j, h :: l')
--     else let (j, l') := select h t
--          in (j, x :: l')
--   end.
-- 
-- (** Selection sort should repeatedly extract the smallest element and
--     make a list of the results. But the following attempted definition
--     fails: *)
-- 선택 정렬은 최솟값을 반복해서 꺼내 그 결과를 리스트로 만들면 된다. 하지만 아래와 같이 정의하면
-- 실패한다.
-- 
/-! `select x xs`가 돌려준 나머지는 문법상 `xs`의 부분식이 아니다.
아래의 `selsort`는 인자 `fuel`이 줄어드는 구조 재귀를 사용한다. 뒤의
`selsort'`는 `select_rest_length`로 나머지의 길이가 줄어듦을 증명한다. -/

-- Fail Fixpoint selsort (l : list nat) : list nat :=
--   match l with
--   | [] => []
--   | x :: r => let (y, r') := select x r
--             in y :: selsort r'
--   end.
-- 
-- (** Coq rejects [selsort] because it doesn't satisfy Coq's
--     requirements for termination.  The problem is that the recursive
--     call in [selsort] is not _structurally decreasing_: the argument
--     [r'] at the call site is not known to be a smaller part of the
--     original input [l]. Indeed, [select] might not return such a list.
--     For example, [select 1 [0; 2]] is [(0, [1; 2])], but [[1; 2]] is
--     not a part of [[0; 2]]. *)
-- [selsort]는 Coq의 종료 조건을 만족하지 않아서 거부된다. 재귀 호출의 인자 [r']이 원래 입력 [l]의
-- 더 작은 부분인지 알 수 없으므로 구조적으로 감소하지 않는다. 실제로 [select]가 그런 부분 리스트를
-- 돌려준다는 보장도 없다. [select 1 [0; 2]]는 [(0, [1; 2])]이고, [[1; 2]]는 [[0; 2]]의 일부가
-- 아니다.
-- 
-- (** There are several ways to fix this problem. One programming
--     pattern is to provide _fuel_: an extra argument that has no use in
--     the algorithm except to bound the amount of recursion.  The [n]
--     argument, below, is the fuel. When it reaches [0], the recursion
--     terminates. *)
-- 이를 해결하는 방법은 여러 가지다. 한 가지 방법은 연료(fuel)를 추가 인자로 받는 것이다. 이 인자는
-- 재귀 횟수를 제한하는 용도로만 쓰인다. 아래에서 연료는 [n]이며, [0]이 되면 재귀가 끝난다.
-- 

def selsort : List Nat → Nat → List Nat
  | _, 0 => []
  | [], _ + 1 => []
  | x :: xs, fuel + 1 =>
    let (y, rest) := select x xs
    y :: selsort rest fuel

-- Fixpoint selsort (l : list nat) (n : nat) : list nat :=
--   match l, n with
--   | _, O => []  (* ran out of fuel *)
-- 연료를 모두 소모했다.
--   | [], _ => []
--   | x :: r, S n' => let (y, r') := select x r
--                   in y :: selsort r' n'
-- end.
-- 
-- (** If fuel runs out, we get the wrong output. *)
-- 연료가 먼저 떨어지면 잘못된 결과가 나온다.
-- 

theorem out_of_fuel : selsort [3,1,4,1,5] 3 ≠ [1,1,3,4,5] := by decide

-- Example out_of_fuel: selsort [3;1;4;1;5] 3 <> [1;1;3;4;5].
-- Proof.
--   simpl. intro. discriminate.
-- Qed.
-- 
-- (** Extra fuel isn't a problem though. *)
-- 연료가 남는 것은 문제가 되지 않는다.
-- 

theorem extra_fuel : selsort [3,1,4,1,5] 10 = [1,1,3,4,5] := rfl

-- Example extra_fuel: selsort [3;1;4;1;5] 10 = [1;1;3;4;5].
-- Proof.
--   simpl. reflexivity.
-- Qed.
-- 
-- (** The exact amount of fuel needed is the length of the input list.
--     So that's how we define [selection_sort]: *)
-- 정확히 필요한 연료는 입력 리스트의 길이다. 그래서 [selection_sort]를 다음처럼 정의한다.
-- 

def selection_sort (l : List Nat) := selsort l l.length

-- Definition selection_sort (l : list nat) : list nat :=
--   selsort l (length l).
-- 

theorem sort_pi : selection_sort [3,1,4,1,5,9,2,6,5,3,5] = [1,1,2,3,3,4,5,5,5,6,9] := rfl

-- Example sort_pi :
--   selection_sort [3;1;4;1;5;9;2;6;5;3;5] = [1;1;2;3;3;4;5;5;5;6;9].
-- Proof.
--   unfold selection_sort.
--   simpl. reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Proof of Correctness *)
-- * 정확성 증명
-- 
-- (** We begin by repeating from [Sort] the specification of a
--     correct sorting algorithm: it rearranges the elements into a list
--     that is totally ordered. *)
-- 먼저 [Sort]에서 본 올바른 정렬 알고리즘의 명세를 다시 적자. 입력 원소를 재배열해 순서대로 놓인
-- 리스트를 만들어야 한다.
-- 

inductive Sorted : List Nat → Prop where
  | nil : Sorted []
  | one (x : Nat) : Sorted [x]
  | cons : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

-- Inductive sorted: list nat -> Prop :=
--  | sorted_nil: sorted []
--  | sorted_1: forall i, sorted [i]
--  | sorted_cons: forall i j l, i <= j -> sorted (j :: l) -> sorted (i :: j :: l).
-- 
example (x : Nat) : Sorted [x] := .one x

-- Hint Constructors sorted : core.
-- 

def is_a_sorting_algorithm (f : List Nat → List Nat) : Prop :=
  ∀ xs, xs.Perm (f xs) ∧ Sorted (f xs)

-- Definition is_a_sorting_algorithm (f: list nat -> list nat) := forall al,
--     Permutation al (f al) /\ sorted (f al).
-- 
-- (** In the following exercises, you will prove that selection sort
--     is a correct sorting algorithm.  You might wish to keep track
--     of the lemmas you have proved, so that you can spot places to
--     use them later. *)
-- 다음 연습문제에서는 선택 정렬이 올바른 정렬 알고리즘임을 증명한다. 나중에 어떤 보조정리를 쓸 수
-- 있는지 알아보기 쉽도록 증명한 보조정리를 기록해 두면 좋다.
-- 
-- (** Depending on the path you have followed through _Software
--     Foundations_ it might have been a while since you have worked with
--     pairs.  Here's a brief reminder of how [destruct] can be used to
--     break a pair apart into its components.  A similar technique
--     will be needed in many of the following proofs. *)
-- 《Software Foundations》를 어떤 순서로 읽어 왔느냐에 따라 쌍을 다룬 지 오래되었을 수 있다.
-- [destruct]로 쌍을 두 성분으로 분해하는 법을 간단히 복습하자. 다음 증명에서도 자주 사용하는
-- 기법이다.

theorem pairs_example (a x : Nat) (b l : List Nat) :
    (a,b) = (let (c,d) := select x l; (c,d)) → (a,b) = select x l := by
  cases select x l
  exact id

-- Example pairs_example : forall (a c x : nat) (b d l : list nat),
--     (a, b) = (let (c, d) := select x l in (c, d)) ->
--     (a, b) = select x l.
-- Proof.
--   intros. destruct (select x l) as [c' d'] eqn:E. auto.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (select_perm) *)
-- **** 연습문제: 별 2개, 표준 (select_perm)
-- 
-- (** Prove that [select] returns a permutation of its input. Proceed by
--     induction on [l].  The [inv] tactic defined at the end of
--     [Perm] will be helpful. The [eauto] tactic] will be helpful
--     at finding instantiations for [perm_trans]. *)
-- [select]가 입력의 순열을 반환함을 증명하자. [l]에 귀납법을 적용한다. [Perm] 끝에서 정의한 [inv]
-- 전술이 도움이 된다. [perm_trans]에 들어갈 인자를 찾을 때는 [eauto]를 써 보자.
-- 

theorem select_perm (x : Nat) (l : List Nat) (y : Nat) (r : List Nat) :
    select x l = (y,r) → (x :: l).Perm (y :: r) := by sorry

-- Lemma select_perm: forall x l y r,
--     select x l = (y, r) -> Permutation (x :: l) (y :: r).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (select_rest_length) *)
-- **** 연습문제: 별 1개, 표준 (select_rest_length)
-- 
-- (** Prove that [select] returns a list that has the correct
--     length. You can do this without induction if you make use of
--     [select_perm]. *)
-- [select]가 올바른 길이의 리스트를 반환함을 증명하자. [select_perm]을 이용하면 귀납법 없이도
-- 가능하다.
-- 

theorem select_rest_length (x : Nat) (l : List Nat) (y : Nat) (r : List Nat) :
    select x l = (y,r) → l.length = r.length := by sorry

-- Lemma select_rest_length : forall x l y r,
--     select x l = (y, r) -> length l = length r.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (selsort_perm) *)
-- **** 연습문제: 별 3개, 표준 (selsort_perm)
-- 
-- (** Prove that if you provide sufficient fuel, [selsort] produces a
--     permutation.  Proceed by induction on [n]. *)
-- 충분한 연료를 주면 [selsort]가 입력의 순열을 만든다는 것을 증명하자. [n]에 귀납법을 적용한다.
-- 

theorem selsort_perm (n : Nat) (l : List Nat) : l.length = n → l.Perm (selsort l n) := by sorry

-- Lemma selsort_perm: forall n l,
--     length l = n -> Permutation l (selsort l n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (selection_sort_perm) *)
-- **** 연습문제: 별 1개, 표준 (selection_sort_perm)
-- 
-- (** Prove that [selection_sort] produces a permutation. *)
-- [selection_sort]가 입력의 순열을 만든다는 것을 증명하자.
-- 

theorem selection_sort_perm (l : List Nat) : l.Perm (selection_sort l) := by sorry

-- Lemma selection_sort_perm: forall l,
--     Permutation l (selection_sort l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (select_fst_leq) *)
-- **** 연습문제: 별 2개, 표준 (select_fst_leq)
-- 
-- (** Prove that the first component of [select x _] is no bigger than
--     [x]. Proceed by induction on [al]. *)
-- [select x _]가 돌려주는 쌍의 첫 번째 성분이 [x]보다 크지 않음을 증명하자. [al]에 귀납법을
-- 적용한다.
-- 

theorem select_fst_leq (al bl : List Nat) (x y : Nat) : select x al = (y,bl) → y ≤ x := by sorry

-- Lemma select_fst_leq: forall al bl x y,
--     select x al = (y, bl) ->
--     y <= x.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** To represent the concept of comparing a number to a list, we
--     introduce a new notation: *)
-- 수 하나와 리스트의 원소들을 비교하는 관계를 나타내기 위해 새 표기를 도입한다.
-- 

def le_all (x : Nat) (xs : List Nat) : Prop := ∀ y ∈ xs, x ≤ y

-- Definition le_all x xs := Forall (fun y => x <= y) xs.
-- Hint Unfold le_all : core.
local infix:50 " ≤* " => le_all
#check (fun (x : Nat) (xs : List Nat) => x ≤* xs)

-- Infix "<=*" := le_all (at level 70, no associativity).
-- 
-- (** **** Exercise: 1 star, standard (le_all__le_one) *)
-- **** 연습문제: 별 1개, 표준 (le_all__le_one)
-- 
-- (** Prove that if [y] is no more than any of the elements of [lst],
--     and if [n] is in [lst], then [y] is no more than [n]. Hint: a
--     library theorem about [Forall] and [In] will make this easy. *)
-- [y]가 [lst]의 모든 원소보다 작거나 같고 [n]이 [lst]에 속하면 [y]는 [n]보다 작거나 같음을
-- 증명하자. 힌트: [Forall]과 [In]을 연결하는 라이브러리 정리를 쓰면 쉽다.
-- 

theorem le_all__le_one (xs : List Nat) (y n : Nat) : le_all y xs → n ∈ xs → y ≤ n := by sorry

-- Lemma le_all__le_one : forall lst y n,
--     y <=* lst -> In n lst -> y <= n.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (select_smallest) *)
-- **** 연습문제: 별 2개, 표준 (select_smallest)
-- 
-- (** Prove that the first component of [select _ _] is no bigger than
--     any of the elements in the second component. Proceed by induction
--     on [al]. *)
-- [select _ _]의 첫 번째 성분이 두 번째 성분에 있는 모든 원소보다 작거나 같음을 증명하자. [al]에
-- 귀납법을 적용한다.
-- 

theorem select_smallest (al bl : List Nat) (x y : Nat) :
    select x al = (y,bl) → le_all y bl := by sorry

-- Lemma select_smallest: forall al bl x y,
--     select x al = (y, bl) ->
--     y <=* bl.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (select_in) *)
-- **** 연습문제: 별 2개, 표준 (select_in)
-- 
-- (** Prove that the element returned by [select] must be one of the
--     elements in its input. Proceed by induction on [al]. *)
-- [select]가 반환하는 원소는 반드시 입력에 있던 원소임을 증명하자. [al]에 귀납법을 적용한다.
-- 

theorem select_in (al bl : List Nat) (x y : Nat) : select x al = (y,bl) → y ∈ x :: al := by sorry

-- Lemma select_in : forall al bl x y,
--     select x al = (y, bl) ->
--     In y (x :: al).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (cons_of_small_maintains_sort) *)
-- **** 연습문제: 별 3개, 표준 (cons_of_small_maintains_sort)
-- 
-- (** Prove that adding an element to the beginning of a
--     selection-sorted list maintains sortedness, as long as the element
--     is small enough and enough fuel is provided. No induction is
--     needed. *)
-- 연료가 충분하고 새 원소가 충분히 작다면 선택 정렬 결과의 맨 앞에 그 원소를 붙여도 정렬 상태가
-- 유지됨을 증명하자. 귀납법은 필요 없다.
-- 

theorem cons_of_small_maintains_sort (bl : List Nat) (y n : Nat) : n = bl.length →
    le_all y bl → Sorted (selsort bl n) → Sorted (y :: selsort bl n) := by sorry

-- Lemma cons_of_small_maintains_sort: forall bl y n,
--     n = length bl ->
--     y <=* bl ->
--     sorted (selsort bl n) ->
--     sorted (y :: selsort bl n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (selsort_sorted) *)
-- **** 연습문제: 별 2개, 표준 (selsort_sorted)
-- 
-- (** Prove that [selsort] produces a sorted list when given
--     sufficient fuel.  Proceed by induction on [n].  This proof
--     will make use of a few previous lemmas. *)
-- 충분한 연료가 주어지면 [selsort]가 정렬된 리스트를 만든다는 것을 증명하자. [n]에 귀납법을
-- 적용하고 앞서 증명한 몇 가지 보조정리를 사용한다.
-- 

theorem selsort_sorted (n : Nat) (al : List Nat) : al.length = n → Sorted (selsort al n) := by sorry

-- Lemma selsort_sorted : forall n al,
--     length al = n -> sorted (selsort al n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (selection_sort_sorted) *)
-- **** 연습문제: 별 1개, 표준 (selection_sort_sorted)
-- 
-- (** Prove that [selection_sort] produces a sorted list. *)
-- [selection_sort]가 정렬된 리스트를 만든다는 것을 증명하자.
-- 

theorem selection_sort_sorted (al : List Nat) : Sorted (selection_sort al) := by sorry

-- Lemma selection_sort_sorted : forall al,
--     sorted (selection_sort al).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (selection_sort_is_correct) *)
-- **** 연습문제: 별 1개, 표준 (selection_sort_is_correct)
-- 
-- (** Finish the proof of correctness! *)
-- 정확성 증명을 마무리하자!
-- 

theorem selection_sort_is_correct : is_a_sorting_algorithm selection_sort := by sorry

-- Theorem selection_sort_is_correct :
--   is_a_sorting_algorithm selection_sort.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Recursive Functions That are Not Structurally Recursive *)
-- * 구조 재귀가 아닌 재귀 함수
-- 
-- (** We used fuel above to create a structurally recursive
--     version of [selsort] that Coq would accept as terminating.  The
--     amount of fuel decreased at each call, until it reached zero.
--     Since the fuel argument was structurally decreasing, Coq accepted
--     the definition.  But it complicated the implementation of
--     [selsort] and the proofs about it.
-- 앞에서는 Coq가 종료를 확인할 수 있도록 연료를 이용해 [selsort]를 구조 재귀로 작성했다. 호출할
-- 때마다 연료가 구조적으로 감소해 결국 0이 되므로 Coq는 정의를 받아들였다. 하지만 연료 때문에
-- [selsort]의 구현과 증명이 복잡해졌다.
-- 
--     Coq provides a command [Function] that implements a similar idea
--     as fuel, but without requiring the function definition to be
--     structurally recursive.  Instead, the function is annotated with a
--     _measure_ that is decreasing at each recursive call. To activate
--     such annotations, we need to load a library. *)
-- Coq의 [Function] 명령은 연료와 비슷한 방법을 사용하면서 함수 자체가 구조 재귀로 작성되어야
-- 한다는 제약을 없앤다. 대신 각 재귀 호출에서 감소하는 척도(measure)를 명시한다. 이 표기를
-- 사용하려면 라이브러리 하나를 불러와야 한다.
-- 
-- From Stdlib Require Import Recdef.  (* needed for [measure] feature *)
-- [measure] 기능에 필요하다.
-- 
-- (** Now we can add a [measure] annotation on the definition of
--     [selsort] to tell Coq that each recursive call decreases the
--     length of [l]: *)
-- 이제 [selsort] 정의에 [measure]를 붙여 재귀 호출마다 [l]의 길이가 줄어든다고 Coq에 알려 줄 수
-- 있다.
-- 

def selsort' : (l : List Nat) → List Nat
  | [] => []
  | x :: xs =>
    (select x xs).1 :: selsort' (select x xs).2
termination_by l => l.length
decreasing_by
  have h := select_rest_length x xs (select x xs).1 (select x xs).2 rfl
  simpa only [List.length_cons, ← h] using Nat.lt_succ_self xs.length

-- Function selsort' l {measure length l} :=
--   match l with
--   | [] => []
--   | x :: r => let (y, r') := select x r
--             in y :: selsort' r'
-- end.
-- 
-- (** The [measure] annotation takes two parameters, a measure
--     function and an argument name.  Above, the function is [length]
--     and the argument is [l].  The function must return a [nat] when
--     applied to the argument.  Coq then challenges us to prove that
--     [length] applied to [l] is actually decreasing at every recursive
--     call. *)
-- [measure]는 척도 함수와 인자 이름을 받는다. 위에서는 함수가 [length]이고 인자가 [l]이다. 이
-- 함수에 인자를 적용한 결과는 [nat]여야 한다. 그러면 Coq가 모든 재귀 호출에서 [l]에 [length]를
-- 적용한 값이 실제로 감소하는지 증명하라고 한다.
-- 
-- Proof.
--   intros l x r HL y r' Hsel.
--   apply select_rest_length in Hsel. inv Hsel. simpl. lia.
-- Defined.
-- 
-- (** The proof must end with [Defined] instead of [Qed].  That
--     ensures the function's body can be used in computation.  For
--     example, the following unit test succeeds, but try changing
--     [Defined] to [Qed] and see how it gets stuck. *)
-- 증명은 [Qed] 대신 [Defined]로 끝내야 함수 본문으로 계산할 수 있다. 아래 단위 테스트는 성공하지만
-- [Defined]를 [Qed]로 바꾸면 어디에서 멈추는지 확인할 수 있다.
-- 

theorem selsort'_example : selsort' [3,1,4,1,5,9,2,6,5] = [1,1,2,3,4,5,5,6,9] := by
  simp [selsort', select]

-- Example selsort'_example : selsort' [3;1;4;1;5;9;2;6;5] = [1;1;2;3;4;5;5;6;9].
-- Proof. reflexivity. Qed.
-- 
-- (** The definition of [selsort'] is completed by the [Function]
--     command using a helper function that it generates,
--     [selsort'_terminate].  Neither of them is going to be useful to
--     unfold in proofs: *)
-- [Function] 명령은 보조 함수 [selsort'_terminate]를 생성한 다음 이를 이용해 [selsort']의 정의를
-- 완성한다. 증명 중에 이 두 정의를 직접 펼쳐 보는 것은 별 도움이 되지 않는다.
-- 
#print selsort'
#check select_rest_length
#check selsort'.induct

-- Print selsort'.
-- Print selsort'_terminate.
-- 
-- (** Instead, anywhere you want to unfold or simplify [selsort'], you
--     should now rewrite with [selsort'_equation], which was
--     automatically defined by the [Function] command: *)
-- 대신 [selsort']를 펼치거나 단순화할 자리에서는 [Function]이 자동으로 만든 [selsort'_equation]으로
-- 다시 쓰자.
-- 
example (x : Nat) (xs : List Nat) : selsort' (x :: xs) =
    (select x xs).1 :: selsort' (select x xs).2 := by rw [selsort']

-- Check selsort'_equation.
-- 
-- (** **** Exercise: 1 star, standard (selsort'_perm) *)
-- **** 연습문제: 별 1개, 표준 (selsort'_perm)
-- 
-- (** Hint: Follow the same strategy as [selsort_perm]. In our solution,
--     there was only a one-line change. *)
-- 힌트: [selsort_perm]과 같은 전략을 사용하자. 저자들의 풀이에서는 한 줄만 바꾸면 되었다.
-- 

theorem selsort'_perm (n : Nat) (l : List Nat) : l.length = n → l.Perm (selsort' l) := by sorry

-- Lemma selsort'_perm : forall n l,
--     length l = n -> Permutation l (selsort' l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (cons_of_small_maintains_sort') *)
-- **** 연습문제: 별 1개, 표준 (cons_of_small_maintains_sort')
-- 
-- (** Hint: Follow the same strategy as
--     [cons_of_small_maintains_sort']. In our solution, there was only a
--     one-line change. *)
-- 힌트: [cons_of_small_maintains_sort']와 같은 전략을 사용하자. 저자들의 풀이에서는 한 줄만 바꾸면
-- 되었다.
-- 

theorem cons_of_small_maintains_sort' (bl : List Nat) (y : Nat) :
    le_all y bl → Sorted (selsort' bl) → Sorted (y :: selsort' bl) := by sorry

-- Lemma cons_of_small_maintains_sort': forall bl y,
--     y <=* bl ->
--     sorted (selsort' bl) ->
--     sorted (y :: selsort' bl).
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (selsort'_sorted) *)
-- **** 연습문제: 별 1개, 표준 (selsort'_sorted)
-- 
-- (** Hint: Follow the same strategy as [selsort_sorted]. In our
--     solution, there were only three small changes. *)
-- 힌트: [selsort_sorted]와 같은 전략을 사용하자. 저자들의 풀이에서는 세 곳만 조금씩 바꾸면 되었다.
-- 

theorem selsort'_sorted (n : Nat) (al : List Nat) : al.length = n → Sorted (selsort' al) := by sorry

-- Lemma selsort'_sorted : forall n al,
--     length al = n -> sorted (selsort' al).
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (selsort'_is_correct) *)
-- **** 연습문제: 별 1개, 표준 (selsort'_is_correct)
-- 
-- (** Finish the proof of correctness! *)
-- 정확성 증명을 마무리하자!
-- 

theorem selsort'_is_correct : is_a_sorting_algorithm selsort' := by sorry

-- Theorem selsort'_is_correct :
--   is_a_sorting_algorithm selsort'.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- 
-- (* ################################################################# *)
-- (** * Selection Sort with Multisets (Optional) *)
-- * 다중집합을 사용한 선택 정렬 (선택)
-- 
-- (** This section relies on [Multiset]. *)
-- 이 절은 [Multiset]의 내용을 사용한다.
-- 
-- From VFA Require Import Multiset.
-- 
-- (** Let's prove the correctness of [selection_sort] using multisets
--     instead of permutations. These exercises and their proofs were
--     contributed by William Ma. *)
-- 순열 대신 다중집합을 사용해 [selection_sort]의 정확성을 증명하자. 이 연습문제와 풀이는 William
-- Ma가 기여했다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (select_contents) *)
-- **** 연습문제: 별 3개, 표준, 선택 (select_contents)
-- 

open VFA.Multiset
theorem select_contents (al bl : List Nat) (x y : Nat) :
    select x al = (y,bl) → union (singleton x) (contents al) = union (singleton y) (contents bl) := by sorry

-- Lemma select_contents : forall al bl x y,
--   select x al = (y, bl) ->
--   union (singleton x) (contents al) = union (singleton y) (contents bl).
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (selection_sort_contents) *)
-- **** 연습문제: 별 3개, 표준, 선택 (selection_sort_contents)
-- 

theorem selection_sort_contents (n : Nat) (l : List Nat) :
    l.length = n → contents l = contents (selection_sort l) := by sorry

-- Lemma selection_sort_contents : forall n l,
--   length l = n ->
--   contents l = contents (selection_sort l).
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (sorted_iff_sorted) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sorted_iff_sorted)
-- 

theorem sorted_iff_sorted (l : List Nat) : Sorted l ↔ VFA.Sort.Sorted l := by sorry

-- Lemma sorted_iff_sorted : forall l, sorted l <-> Sort.sorted l.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (selection_sort_correct') *)
-- **** 연습문제: 별 1개, 표준, 선택 (selection_sort_correct')
-- 

theorem selection_sort_correct' : is_a_sorting_algorithm' selection_sort := by sorry

-- Theorem selection_sort_correct' :
--   is_a_sorting_algorithm' selection_sort.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Selection
