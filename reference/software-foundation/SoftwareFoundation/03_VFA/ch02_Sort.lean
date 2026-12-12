import Std
import SoftwareFoundation.«03_VFA».ch01_Perm

namespace VFA.Sort

-- (** * Sort: Insertion Sort *)
-- * Sort: 삽입 정렬
-- 
-- (** Sorting can be done in expected O(N log N) time by various
--     algorithms (quicksort, mergesort, heapsort, etc.).  But for
--     smallish inputs, a simple quadratic-time algorithm such as
--     insertion sort can actually be faster.  It's certainly easier to
--     implement -- and to verify. *)
-- 퀵 정렬, 병합 정렬, 힙 정렬 등 여러 알고리즘으로 기대 시간 O(N log N)에 정렬할 수 있다. 하지만
-- 입력이 작을 때는 삽입 정렬처럼 간단한 이차 시간 알고리즘이 실제로 더 빠를 수 있다. 구현과 검증이
-- 더 쉽다는 것은 분명하다.
-- 
-- (** If you don't recall insertion sort or haven't seen it in
--     a while, see Wikipedia or read any standard textbook; for example:
-- 삽입 정렬이 잘 기억나지 않거나 접한 지 오래되었다면 위키백과나 일반적인 알고리즘 교재를
-- 참고하자. 예를 들면 다음과 같다.
-- 
--     - Sections 2.0 and 2.1 of _Algorithms, Fourth Edition_, by
--       Sedgewick and Wayne, Addison Wesley 2011; or
-- - Sedgewick과 Wayne, 《Algorithms》 제4판, Addison Wesley, 2011년, 2.0절과 2.1절.
-- 
--     - Section 2.1 of _Introduction to Algorithms, 3rd Edition_, by
--       Cormen, Leiserson, and Rivest, MIT Press 2009. *)
-- - Cormen, Leiserson, Rivest, 《Introduction to Algorithms》 제3판, MIT Press, 2009년, 2.1절.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From VFA Require Import Perm.
-- 
-- (* ################################################################# *)
-- (** * The Insertion-Sort Program *)
-- * 삽입 정렬 프로그램
-- 
-- (** Insertion sort is usually presented as an imperative program
--     operating on arrays.  But it works just as well as a functional
--     program operating on linked lists. *)
-- 삽입 정렬은 보통 배열을 다루는 명령형 프로그램으로 소개하지만 연결 리스트를 다루는 함수형
-- 프로그램으로도 잘 동작한다.
-- 
-- (* [insert i l] inserts [i] into its sorted place in list [l].
--    Precondition: [l] is sorted. *)
-- [insert i l]은 정렬된 리스트 [l]의 올바른 위치에 [i]를 삽입한다. 사전 조건은 [l]이 이미 정렬되어
-- 있다는 것이다.

def insert (i : Nat) : List Nat → List Nat
  | [] => [i]
  | x :: xs => if i ≤ x then i :: x :: xs else x :: insert i xs

-- Fixpoint insert (i : nat) (l : list nat) :=
--   match l with
--   | [] => [i]
--   | h :: t => if i <=? h then i :: h :: t else h :: insert i t
--   end.
-- 

def sort : List Nat → List Nat
  | [] => []
  | x :: xs => insert x (sort xs)

-- Fixpoint sort (l : list nat) : list nat :=
--   match l with
--   | [] => []
--   | h :: t => insert h (sort t)
--   end.
-- 

example : sort [3,1,4,1,5,9,2,6,5,3,5] = [1,1,2,3,3,4,5,5,5,6,9] := rfl

-- Example sort_pi :
--   sort [3;1;4;1;5;9;2;6;5;3;5]
--   = [1;1;2;3;3;4;5;5;5;6;9].
-- Proof. simpl. reflexivity. Qed.
-- 
-- (** What Sedgewick/Wayne and Cormen/Leiserson/Rivest don't acknowlege
--     is that the arrays-and-swaps model of sorting is not the only one
--     in the world.  We are writing _functional programs_, where our
--     sequences are (typically) represented as linked lists, and where
--     we do _not_ destructively splice elements into those lists. *)
-- Sedgewick과 Wayne, 그리고 Cormen, Leiserson, Rivest가 짚지 않는 점이 있다. 정렬 방법에는
-- 배열에서 원소를 교환하는 모델만 있는 것이 아니다. 여기서는 함수형 프로그램을 작성하므로 보통
-- 수열을 연결 리스트로 표현하고, 기존 리스트의 연결을 직접 바꾸어 원소를 끼워 넣지 않는다.
-- 
-- (** As usual with functional lists, the output of [sort] may share
--     memory with the input.  For example: *)
-- 함수형 리스트가 그렇듯 [sort]의 출력은 입력과 일부 메모리를 공유할 수 있다. 다음 예를 보자.
-- 
#eval insert 7 [1, 3, 4, 8, 12, 14, 18]

-- Compute insert 7 [1; 3; 4; 8; 12; 14; 18].
-- (* = [1; 3; 4; 7; 8; 12; 14; 18] *)
-- 
-- (** The tail of this list, [12 :: 14 :: 18 :: []], is not disturbed or
--     rebuilt by the [insert] algorithm.  The head [1 :: 3 :: 4 :: 7 :: ...]
--     contains new nodes constructed by [insert].  The first three nodes
--     of the old list, [1 :: 3 :: 4 :: ...], will likely be
--     garbage-collected if no other data structure is still pointing at
--     them.  Thus, in this typical case,
-- 이 리스트의 꼬리 [12 :: 14 :: 18 :: []]는 [insert]가 변경하거나 다시 만들지 않는다. 반면 앞부분
-- [1 :: 3 :: 4 :: 7 :: ...]은 [insert]가 새로 만든 노드들이다. 원래 리스트의 처음 세 노드
-- [1 :: 3 :: 4 :: ...]는 다른 자료구조에서 참조하지 않는다면 가비지 컬렉터가 회수할 수 있다.
-- 따라서 이와 같은 전형적인 경우의 비용은 다음과 같다.
-- 
--      - Time cost = 4X
-- 
--      - Space cost = (4-3)Y = Y
-- 
--     where X and Y are constants, independent of the length of the
--     tail.  The value Y is the number of bytes in one list node: 2 to 4
--     words, depending on how the implementation handles
--     constructor-tags.  We write (4-3) to indicate that four list nodes
--     are constructed, while three list nodes become eligible for
--     garbage collection.
-- X와 Y는 꼬리 길이에 무관한 상수다. Y는 리스트 노드 하나의 바이트 수로, 구현에서 생성자 태그를
-- 처리하는 방식에 따라 2~4워드에 해당한다. (4-3)은 새 노드 네 개가 만들어지고 기존 노드 세 개는
-- 가비지 컬렉션 대상이 된다는 뜻이다.
-- 
--     We will not prove such things about the time and space cost, but
--     they are true anyway, and we should keep them in consideration. *)
-- 여기서 시간·공간 비용까지 증명하지는 않지만 실제로 성립하는 성질이므로 염두에 두자.
-- 
-- (* ################################################################# *)
-- (** * Specification of Correctness *)
-- * 정확성 명세
-- 
-- (** A sorting algorithm must rearrange the elements into a list
--     that is totally ordered. There are many ways we might express that
--     idea formally in Coq.  One is with an inductively-defined
--     relation that says: *)
-- 정렬 알고리즘은 원소를 재배열해 순서대로 놓인 리스트를 만들어야 한다. Coq에서 이를 형식화하는
-- 방법은 여러 가지다. 한 가지는 다음 조건을 표현하는 귀납적 관계를 정의하는 것이다.
-- 
-- (**
--     - The empty list is sorted.
-- - 빈 리스트는 정렬되어 있다.
-- 
--     - Any single-element list is sorted.
-- - 원소가 하나인 리스트는 정렬되어 있다.
-- 
--     - For any two adjacent elements, they must be in the proper order. *)
-- - 인접한 두 원소는 항상 올바른 순서로 놓여야 한다.
-- 

inductive Sorted : List Nat → Prop where
  | nil : Sorted []
  | one (x : Nat) : Sorted [x]
  | cons : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

-- Inductive sorted : list nat -> Prop :=
-- | sorted_nil :
--     sorted []
-- | sorted_1 : forall x,
--     sorted [x]
-- | sorted_cons : forall x y l,
--     x <= y -> sorted (y :: l) -> sorted (x :: y :: l).
-- 
example : Sorted [1, 3, 4] :=
  .cons (by decide) (.cons (by decide) (.one 4))

-- Hint Constructors sorted : core.
-- 
-- (** This definition might not be the most obvious. Another
--     definition, perhaps more familiar, might be: for any two elements
--     of the list (regardless of whether they are adjacent), they should
--     be in the proper order.  Let's try formalizing that.
-- 이 정의가 가장 먼저 떠오르지는 않을 수 있다. 인접 여부에 관계없이 리스트의 임의의 두 원소가
-- 올바른 순서로 놓여야 한다는 정의가 더 익숙할지도 모른다. 이 아이디어도 형식화해 보자.
-- 
--     We can think in terms of indices into a list [lst], and say: for
--     any valid indices [i] and [j], if [i < j] then [index lst i <=
--     index lst j], where [index lst n] means the element of [lst] at
--     index [n].  Unfortunately, formalizing this idea becomes messy,
--     because any Coq function implementing [index] must be total: it
--     must return some result even if the index is out of range for the
--     list.  The Coq standard library contains two such functions: *)
-- 리스트 [lst]의 인덱스로 표현해 보자. 유효한 두 인덱스 [i], [j]에 대해 [i < j]이면
-- [index lst i <= index lst j]여야 한다. 이때 [index lst n]은 [lst]의 인덱스 [n]에 있는 원소다.
-- 그런데 Coq에서 [index]를 구현하는 함수는 모든 입력에 대해 정의되어야 한다. 범위를 벗어난
-- 인덱스에서도 결과를 반환해야 하므로 형식화가 조금 복잡해진다. Coq 표준 라이브러리에는 이런
-- 함수가 두 개 있다.
-- 
-- `getD`는 범위 밖에서 기본값을 돌려주고, `xs[i]?`는 `none`을 돌려준다.
#check List.getD
#check (fun (xs : List Nat) (i : Nat) => xs[i]?)
#eval [1, 3, 4].getD 3 0
#eval ([1, 3, 4] : List Nat)[3]?

-- Check nth : forall A : Type, nat -> list A -> A -> A.
-- Check nth_error : forall A : Type, list A -> nat -> option A.
-- 
-- (** These two functions ensure totality in different ways:
-- 두 함수는 서로 다른 방식으로 모든 입력을 처리한다.
-- 
--     - [nth] takes an additional argument of type [A] --a _default_
--       value-- to be returned if the index is out of range, whereas
-- - [nth]는 타입 [A]의 기본값을 인자로 하나 더 받아 인덱스가 범위를 벗어나면 그 값을 반환한다.
-- 
--     - [nth_error] returns [Some v] if the index is in range and
--       [None] --an error-- otherwise.
-- - [nth_error]는 인덱스가 범위 안이면 [Some v]를, 범위를 벗어나면 오류를 뜻하는 [None]을
-- 반환한다.
-- 
--     If we use [nth], we must ensure that indices are in range: *)
-- [nth]를 사용하려면 인덱스가 범위 안에 있다는 조건을 명시해야 한다.
-- 

def sorted'' (xs : List Nat) : Prop :=
  ∀ i j : Nat, i < j → j < xs.length → xs.getD i 0 ≤ xs.getD j 0

-- Definition sorted'' (al : list nat) := forall i j,
--     i < j < length al ->
--     nth i al 0 <= nth j al 0.
-- 
-- (** The choice of default value, here 0, is unimportant, because it
--     will never be returned for the [i] and [j] we pass.
-- 여기서는 기본값을 0으로 정했지만 어떤 값을 골라도 상관없다. 우리가 넘기는 [i]와 [j]에 대해서는
-- 기본값이 반환될 일이 없기 때문이다.
-- 
--     If we use [nth_error], we must add additional antecedents: *)
-- [nth_error]를 사용하면 전제 조건을 더 추가해야 한다.
-- 

def sorted' (xs : List Nat) : Prop :=
  ∀ i j a b : Nat, i < j → xs[i]? = some a → xs[j]? = some b → a ≤ b

-- Definition sorted' (al : list nat) := forall i j iv jv,
--     i < j ->
--     nth_error al i = Some iv ->
--     nth_error al j = Some jv ->
--     iv <= jv.
-- 
-- (** Here, the validity of [i] and [j] are implicit in the fact
--     that we get [Some] results back from each call to [nth_error]. *)
-- 각각의 [nth_error] 호출이 [Some]을 반환한다는 사실에 [i]와 [j]가 유효하다는 조건이 이미 들어
-- 있다.
-- 
-- (** All three definitions of sortedness are reasonable.  In practice,
--     [sorted'] is easier to work with than [sorted''] because it
--     doesn't need to mention the [length] function. And [sorted] is
--     easiest, because it doesn't need to mention indices. *)
-- 정렬 상태를 표현하는 세 정의 모두 타당하다. 실제 증명에서는 [length]를 언급할 필요가 없는
-- [sorted']가 [sorted'']보다 다루기 쉽다. 인덱스조차 필요 없는 [sorted]가 그중 가장 쉽다.
-- 
-- (** Using [sorted], we specify what it means to be a correct sorting
--     algorthm: *)
-- [sorted]를 사용해 올바른 정렬 알고리즘의 의미를 명세하자.
-- 

def is_a_sorting_algorithm (f : List Nat → List Nat) : Prop :=
  ∀ xs, xs.Perm (f xs) ∧ Sorted (f xs)

-- Definition is_a_sorting_algorithm (f: list nat -> list nat) := forall al,
--     Permutation al (f al) /\ sorted (f al).
-- 
-- (** Function [f] is a correct sorting algorithm if [f al] is
--     [sorted] and is a permutation of its input. *)
-- 함수 [f]의 결과 [f al]이 [sorted]를 만족하고 입력의 순열이면 [f]는 올바른 정렬 알고리즘이다.
-- 
-- (* ################################################################# *)
-- (** * Proof of Correctness *)
-- * 정확성 증명
-- 
-- (** In the following exercises, you will prove the correctness of
--     insertion sort. *)
-- 다음 연습문제들에서 삽입 정렬의 정확성을 증명하자.
-- 
-- (** **** Exercise: 3 stars, standard (insert_sorted) *)
-- **** 연습문제: 별 3개, 표준 (insert_sorted)
-- 
-- (* Prove that insertion maintains sortedness. Make use of tactic
--    [bdestruct], defined in [Perm]. *)
-- 원소를 삽입해도 정렬 상태가 유지됨을 증명하자. [Perm]에서 정의한 [bdestruct] 전술을 활용하자.
-- 

theorem insert_sorted (a : Nat) (l : List Nat) : Sorted l → Sorted (insert a l) := by sorry

-- Lemma insert_sorted:
--   forall a l, sorted l -> sorted (insert a l).
-- Proof.
--   intros a l S. induction S; simpl.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (sort_sorted) *)
-- **** 연습문제: 별 2개, 표준 (sort_sorted)
-- 
-- (** Using [insert_sorted], prove that insertion sort makes a list
--     sorted. *)
-- [insert_sorted]를 사용해 삽입 정렬이 정렬된 리스트를 만든다는 것을 증명하자.
-- 

theorem sort_sorted (l : List Nat) : Sorted (sort l) := by sorry

-- Theorem sort_sorted: forall l, sorted (sort l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (insert_perm) *)
-- **** 연습문제: 별 3개, 표준 (insert_perm)
-- 
-- (** The following lemma will be useful soon as a helper. Take
--     advantage of helpful theorems from the [Permutation] library. *)
-- 다음 보조정리는 곧 쓰게 된다. [Permutation] 라이브러리에서 도움이 되는 정리를 찾아 활용하자.
-- 

theorem insert_perm (x : Nat) (l : List Nat) : (x :: l).Perm (insert x l) := by sorry

-- Lemma insert_perm: forall x l,
--     Permutation (x :: l) (insert x l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (sort_perm) *)
-- **** 연습문제: 별 3개, 표준 (sort_perm)
-- 
-- (** Prove that [sort] is a permutation, using [insert_perm]. *)
-- [insert_perm]을 사용해 [sort]의 결과가 입력의 순열임을 증명하자.
-- 

theorem sort_perm (l : List Nat) : l.Perm (sort l) := by sorry

-- Theorem sort_perm: forall l, Permutation l (sort l).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (insertion_sort_correct) *)
-- **** 연습문제: 별 1개, 표준 (insertion_sort_correct)
-- 
-- (** Finish the proof of correctness! *)
-- 정확성 증명을 마무리하자!
-- 

theorem insertion_sort_correct : is_a_sorting_algorithm sort := by sorry

-- Theorem insertion_sort_correct:
--     is_a_sorting_algorithm sort.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Validating the Specification (Advanced) *)
-- * 명세 자체의 타당성 확인하기 (심화)
-- 
-- (** You can prove that a program satisfies a specification, but how
--     can you prove you have the right specification?  Actually, you
--     cannot.  The specification is an informal requirement in your
--     mind.  As Alan Perlis quipped, "One can't proceed from the
--     informal to the formal by formal means."
-- 프로그램이 주어진 명세를 만족한다는 것은 증명할 수 있다. 그렇다면 그 명세가 우리가 원하던
-- 것이라는 사실도 증명할 수 있을까? 그럴 수는 없다. 출발점은 우리 머릿속의 비형식적인 요구
-- 사항이기 때문이다. 앨런 펄리스의 말처럼 “비형식적인 것에서 형식적인 것으로 형식적 수단만을 써서
-- 나아갈 수는 없다.”
-- 
--     But one way to build confidence in a specification is to state it
--     in two different ways, then prove they are equivalent. *)
-- 다만 같은 명세를 서로 다른 두 방식으로 적고 두 표현이 동치임을 증명하면 명세를 더 신뢰할 수
-- 있다.
-- 
-- (** **** Exercise: 4 stars, advanced (sorted_sorted') *)
-- **** 연습문제: 별 4개, 심화 (sorted_sorted')

theorem sorted_sorted' (al : List Nat) : Sorted al → sorted' al := by sorry

-- Lemma sorted_sorted': forall al, sorted al -> sorted' al.
-- 
-- (** Hint: Instead of doing induction on the list [al], do induction on
--     the sortedness of [al]. This proof is a bit tricky, so you may
--     have to think about how to approach it, and try out one or two
--     different ideas.*)
-- 힌트: 리스트 [al] 대신 [al]이 정렬되어 있다는 증거에 귀납법을 적용하자. 조금 까다로운 증명이므로
-- 접근 방법을 고민하고 한두 가지 다른 아이디어도 시도해 보자.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (sorted'_sorted) *)
-- **** 연습문제: 별 3개, 심화 (sorted'_sorted)

theorem sorted'_sorted (al : List Nat) : sorted' al → Sorted al := by sorry

-- Lemma sorted'_sorted : forall al, sorted' al -> sorted al.
-- Proof.
-- (** Here, you can't do induction on the sortedness of the list,
--     because [sorted'] is not an inductive predicate. But the proof
--     is less tricky than the previous. *)
-- 여기서는 [sorted']가 귀납적 술어가 아니므로 리스트의 정렬 상태에 대한 증거에 귀납법을 적용할 수
-- 없다. 그래도 앞의 증명보다는 수월하다.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Proving Correctness from the Alternative Spec (Optional) *)
-- * 다른 명세에서 출발해 정확성 증명하기 (선택)
-- 
-- (** Depending on how you write the specification of a program, it can
--     be harder or easier to prove correctness.  We saw that predicates
--     [sorted] and [sorted'] are equivalent.  It is significantly
--     harder, though, to prove correctness of insertion sort directly
--     from [sorted'].
-- 프로그램 명세를 어떻게 작성하느냐에 따라 정확성 증명이 더 쉽거나 어려워질 수 있다. [sorted]와
-- [sorted']가 동치임을 보았지만 [sorted']에서 직접 삽입 정렬의 정확성을 증명하는 일은 훨씬 어렵다.
-- 
--     Give it a try!  The best proof we know of makes essential use of
--     the auxiliary lemma [nth_error_insert], so you may want to prove
--     that first.  And some other auxiliary lemmas may be needed too.
--     But maybe you will find a simpler appraoch!
-- 직접 시도해 보자. 저자들이 아는 가장 좋은 증명에서는 보조정리 [nth_error_insert]가 꼭 필요하므로
-- 먼저 증명하는 편이 좋다. 다른 보조정리도 필요할 수 있다. 어쩌면 더 간단한 방법을 찾을지도
-- 모른다!
-- 
--     DO NOT USE [sorted_sorted'], [sorted'_sorted], [insert_sorted], or
--     [sort_sorted] in these proofs.  That would defeat the purpose! *)
-- 이 증명에서는 [sorted_sorted'], [sorted'_sorted], [insert_sorted], [sort_sorted]를 사용하지
-- 말자. 그렇게 하면 연습의 취지가 사라진다.
-- 
-- (** **** Exercise: 5 stars, standard, optional (insert_sorted') *)
-- **** 연습문제: 별 5개, 표준, 선택 (insert_sorted')
-- 

theorem nth_error_insert (l : List Nat) (a i iv : Nat) :
    (insert a l)[i]? = some iv → a = iv ∨ ∃ j : Nat, l[j]? = some iv := by sorry

-- Lemma nth_error_insert : forall l a i iv,
--     nth_error (insert a l) i = Some iv ->
--     a = iv \/ exists i', nth_error l i' = Some iv.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 

theorem insert_sorted' (a : Nat) (l : List Nat) : sorted' l → sorted' (insert a l) := by sorry

-- Lemma insert_sorted':
--   forall a l, sorted' l -> sorted' (insert a l).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 

theorem sort_sorted' (l : List Nat) : sorted' (sort l) := sorted_sorted' _ (sort_sorted _)

-- Theorem sort_sorted': forall l, sorted' (sort l).
-- Proof.
--   induction l.
--   - unfold sorted'. intros. destruct i; inv H0.
--   - simpl. apply insert_sorted'. auto.
-- Qed.
-- 
-- (** If you complete the proofs above, you will note that the proof of
--     [insert_sorted] is relatively easy compared to the proof of
--     [insert_sorted'], even though [sorted al <-> sorted' al].  So,
--     suppose someone asked you to prove [sort_sorted'].  Instead of
--     proving it directly, it would be much easier to design predicate
--     [sorted], then prove [sort_sorted] and [sorted_sorted'].
-- 위 증명을 마쳤다면 [sorted al <-> sorted' al]인데도 [insert_sorted]가 [insert_sorted']보다 훨씬
-- 쉽게 증명된다는 점을 확인했을 것이다. 누군가 [sort_sorted']를 증명해 달라고 한다면 직접 증명하는
-- 것보다 술어 [sorted]를 설계하고 [sort_sorted]와 [sorted_sorted']를 증명하는 편이 훨씬 쉽다.
-- 
--     The moral of the story is therefore: _Different formulations of
--     the functional specification can lead to great differences in the
--     difficulty of the correctness proofs_. *)
-- 이처럼 함수 명세가 나타내는 내용이 같아도 어떤 표현을 택하느냐에 따라 정확성 증명의 난이도는
-- 크게 달라질 수 있다.
-- 
-- 
-- (* 2026-08-24 10:11 *)

end VFA.Sort
