import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Multiset

-- (** * Multiset:  Insertion Sort Verified With Multisets *)
-- * Multiset: 다중집합으로 삽입 정렬 검증하기
-- 
-- (** Our specification of [sorted] in [Sort] was based in
--     part on permutations, which enabled us to express the idea that
--     sorting rearranges list elements but does not add or remove any.
-- [Sort]에서 [sorted]를 사용해 정렬 명세를 작성할 때 순열도 함께 사용했다. 덕분에 정렬이 리스트의
-- 원소를 재배열할 뿐 원소를 추가하거나 제거하지 않는다는 성질을 표현할 수 있었다.
-- 
--     Another way to express that idea is to use multisets, aka bags.  A
--     _set_ is like a list in which element order is irrelevant, and in
--     which no duplicate elements are permitted. That is, an element can
--     either be _in_ the set or not in the set, but it can't be in the
--     set multiple times.  A _multiset_ relaxes that restriction: an
--     element can be in the multiset multiple times.  The number of
--     times the element occurs in the multiset is the element's
--     _multiplicity_. *)
-- 같은 성질을 백(bag)이라고도 하는 다중집합으로 표현할 수 있다. 집합은 순서를 무시하고 중복을
-- 허용하지 않는 리스트와 같다. 원소가 집합에 속하거나 속하지 않을 수는 있지만 여러 번 속할 수는
-- 없다. 다중집합은 이 제약을 풀어 한 원소가 여러 번 들어갈 수 있게 한다. 각 원소가 등장하는 횟수를
-- 그 원소의 중복도(multiplicity)라고 한다.
-- 
-- (** For example:
-- 예를 들면 다음과 같다.
-- 
--     - [{1, 2}] is a set, and is the same as set [{2, 1}].
-- - [{1, 2}]는 집합이며 집합 [{2, 1}]과 같다.
-- 
--     - [[1; 1; 2]] is a list, and is different than list [[2; 1; 1]].
-- - [[1; 1; 2]]는 리스트이며 리스트 [[2; 1; 1]]과 다르다.
-- 
--     - [{1, 1, 2}] is a multiset and the same as multiset [{2, 1, 1}].
-- - [{1, 1, 2}]는 다중집합이며 다중집합 [{2, 1, 1}]과 같다.
-- 
--     In this chapter we'll explore using multisets to specify
--     sortedness. *)
-- 이 장에서는 다중집합으로 정렬의 명세를 작성한다.
-- 
-- From Stdlib Require Import Strings.String.  (* for manual grading *)
-- 수동 채점용
-- From Stdlib Require Import FunctionalExtensionality.
-- From VFA Require Import Perm.
-- From VFA Require Import Sort.
-- 
-- (* ################################################################# *)
-- (** * Multisets *)
-- * 다중집합
-- 
-- (** We will represent multisets as functions: if [m] is a
--     multiset, then [m n] will be the multiplicity of [n] in [m].
--     Since we are sorting lists of natural numbers, the type of
--     multisets would be [nat -> nat]. The input is the value, the output is
--     its multiplicity.  To help avoid confusion between those two uses
--     of [nat], we'll introduce a synonym, [value]. *)
-- 다중집합을 함수로 나타내자. 다중집합 [m]에 대해 [m n]은 [m]에서 [n]의 중복도다. 자연수 리스트를
-- 정렬하므로 다중집합은 [nat -> nat] 타입이 된다. 입력은 원소의 값이고 출력은 그 중복도다. 이 두
-- [nat]의 역할을 구별하기 쉽게 입력 타입의 별칭 [value]를 도입한다.
-- 

abbrev Value := Nat

-- Definition value := nat.
-- 

abbrev Multiset := Value → Nat

-- Definition multiset := value -> nat.
-- 
-- (** The [empty] multiset has multiplicity [0] for every value. *)
-- 빈 다중집합 [empty]에서는 모든 값의 중복도가 [0]이다.
-- 

def empty : Multiset := fun _ => 0

-- Definition empty : multiset :=
--   fun x => 0.
-- 
-- (** Multiset [singleton v] contains only [v], and exactly once. *)
-- 다중집합 [singleton v]에는 [v] 하나만 정확히 한 번 들어 있다.
-- 

def singleton (v : Value) : Multiset := fun x => if x = v then 1 else 0

-- Definition singleton (v: value) : multiset :=
--   fun x => if x =? v then 1 else 0.
-- 
-- (** The union of two multisets is their _pointwise_ sum. *)
-- 두 다중집합의 합집합은 각 원소의 중복도를 더한 것이다.
-- 

def union (a b : Multiset) : Multiset := fun x => a x + b x

-- Definition union (a b : multiset) : multiset :=
--   fun x => a x + b x.
-- 
-- (** **** Exercise: 1 star, standard (union_assoc) *)
-- **** 연습문제: 별 1개, 표준 (union_assoc)
-- 
-- (** Prove that multiset union is associative.
-- 다중집합의 합집합이 결합법칙을 만족함을 증명하자.
-- 
--     To prove that one multiset equals another we use the axiom of
--     functional extensionality, which was introduced in
--     [Logic]. We begin the proof below by using Coq's tactic
--     [extensionality], which applies that axiom.*)
-- 두 다중집합의 등식은 [Logic]에서 소개한 함수 외연성 공리로 증명한다. 아래 증명은 이 공리를
-- 적용하는 Coq 전술 [extensionality]로 시작한다.
-- 

theorem union_assoc (a b c : Multiset) : union a (union b c) = union (union a b) c := by sorry

-- `union a b`는 함수다. `funext x`를 적용하면 한 값의 출현 횟수만 비교하면 된다.
example (a b : Multiset) : union a b = (fun x => a x + b x) := by
  funext x
  rfl

-- Lemma union_assoc: forall a b c : multiset,
--    union a (union b c) = union (union a b) c.
-- Proof.
--   intros.
--   extensionality x.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (union_comm) *)
-- **** 연습문제: 별 1개, 표준 (union_comm)
-- 
-- (** Prove that multiset union is commutative. *)
-- 다중집합의 합집합이 교환법칙을 만족함을 증명하자.
-- 

theorem union_comm (a b : Multiset) : union a b = union b a := by sorry

-- Lemma union_comm: forall a b : multiset,
--    union a b = union b a.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (union_swap) *)
-- **** 연습문제: 별 2개, 표준 (union_swap)
-- 
-- (** Prove that the multisets in a nested union can be swapped.
--     You do not need [extensionality] if you use the previous
--     two lemmas. *)
-- 중첩된 합집합에서 다중집합의 위치를 서로 바꿀 수 있음을 증명하자. 앞의 두 보조정리를 사용하면
-- [extensionality]는 필요 없다.
-- 

theorem union_swap (a b c : Multiset) : union a (union b c) = union b (union a c) := by sorry

-- Lemma union_swap : forall a b c : multiset,
--     union a (union b c) = union b (union a c).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Note that this is not an efficient implementation of multisets.
--     We wouldn't want to use it for programs with high performance
--     requirements.  But we are using multisets for specifications, not
--     for programs.  We don't intend to build large multisets, only to
--     use them in verifying algorithms such as insertion sort.  So this
--     inefficiency is not a problem. *)
-- 이 다중집합 구현은 효율적이지 않아 고성능이 필요한 프로그램에는 적합하지 않다. 하지만 여기서는
-- 명세를 작성하는 데 사용한다. 큰 다중집합을 실제로 만들 계획이 없고 삽입 정렬 같은 알고리즘을
-- 검증하는 데만 사용하므로 효율은 문제가 되지 않는다.
-- 
-- (* ################################################################# *)
-- (** * Specification of Sorting *)
-- * 정렬 명세
-- 
-- (** A sorting algorithm must rearrange the elements into a list
--     that is totally ordered.  Using multisets, we can restate that as:
--     the algorithm must produce a list _with the same multiset of
--     values_, and this list must be totally ordered. Let's formalize
--     that idea. *)
-- 정렬 알고리즘은 원소를 재배열해 순서대로 놓인 리스트를 만들어야 한다. 다중집합으로 표현하면 출력
-- 리스트는 입력과 같은 다중집합의 값을 담아야 하고, 그 원소가 순서대로 놓여야 한다. 이제 이를
-- 형식화하자.
-- 
-- (** The _contents_ of a list are the elements it contains, without
--     any notion of order. Function [contents] extracts the contents
--     of a list as a multiset. *)
-- 리스트의 내용(contents)은 순서를 무시하고 보았을 때 그 안에 있는 원소들이다. [contents] 함수는
-- 리스트의 내용을 다중집합으로 추출한다.
-- 

def contents : List Value → Multiset
  | [] => empty
  | x :: xs => union (singleton x) (contents xs)

-- Fixpoint contents (al: list value) : multiset :=
--   match al with
--   | [] => empty
--   | a :: bl => union (singleton a) (contents bl)
--   end.
-- 
-- (** The insertion-sort program [sort] from [Sort] preserves
--     the contents of a list.  Here's an example of that: *)
-- [Sort]의 삽입 정렬 함수 [sort]는 리스트의 내용을 보존한다. 다음 예를 보자.
-- 

example : contents (VFA.Sort.sort [3,1,4,1,5,9,2,6,5,3,5]) =
    contents [3,1,4,1,5,9,2,6,5,3,5] := by
  funext x
  change contents [1,1,2,3,3,4,5,5,5,6,9] x = _
  simp only [contents, union, singleton, empty]
  omega

-- Example sort_pi_same_contents:
--   contents (sort [3;1;4;1;5;9;2;6;5;3;5]) = contents [3;1;4;1;5;9;2;6;5;3;5].
-- Proof.
--   extensionality x.
--   repeat (destruct x; try reflexivity).
--   (* Why does this work? Try it step by step, without [repeat]. *)
-- 왜 이 증명이 통할까? [repeat] 없이 한 단계씩 실행해 보자.
-- Qed.
-- 
-- (** A sorting algorithm must preserve contents and totally order the
--     list. *)
-- 정렬 알고리즘은 리스트의 내용을 보존하고 원소를 순서대로 배치해야 한다.
-- 

def is_a_sorting_algorithm' (f : List Nat → List Nat) : Prop :=
  ∀ l, contents l = contents (f l) ∧ VFA.Sort.Sorted (f l)

-- Definition is_a_sorting_algorithm' (f: list nat -> list nat) := forall al,
--     contents al = contents (f al) /\ sorted (f al).
-- 
-- (** That definition is similar to [is_a_sorting_algorithm] from [Sort],
--     except that we're now using [contents] instead of [Permutation]. *)
-- [Sort]의 [is_a_sorting_algorithm]과 비슷한 정의다. 여기서는 [Permutation]을 쓰던 자리에
-- [contents]를 사용한다.
-- 
-- (* ################################################################# *)
-- (** * Verification of Insertion Sort *)
-- * 삽입 정렬 검증하기
-- 
-- (** The following series of exercises will take you through a
--     verification of insertion sort using multisets. *)
-- 다음 연습문제를 차례로 풀면서 다중집합으로 삽입 정렬을 검증해 보자.
-- 
-- (** **** Exercise: 3 stars, standard (insert_contents) *)
-- **** 연습문제: 별 3개, 표준 (insert_contents)
-- 
-- (** Prove that insertion sort's [insert] function produces the same
--     contents as merely prepending the inserted element to the front of
--     the list.
-- 삽입 정렬의 [insert]를 사용한 결과와 해당 원소를 리스트 맨 앞에 붙인 결과의 내용이 같음을
-- 증명하자.
-- 
--     Proceed by induction.  You do not need [extensionality] if you
--     make use of the above lemmas about [union]. *)
-- 귀납법으로 진행하자. 위의 [union] 보조정리를 활용하면 [extensionality]는 필요 없다.
-- 

theorem insert_contents (x : Nat) (l : List Nat) :
    contents (VFA.Sort.insert x l) = contents (x :: l) := by sorry

-- Lemma insert_contents: forall x l,
--      contents (insert x l) = contents (x :: l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (sort_contents) *)
-- **** 연습문제: 별 2개, 표준 (sort_contents)
-- 
-- (** Prove that insertion sort preserves contents. Proceed by
--     induction.  Make use of [insert_contents]. *)
-- 삽입 정렬이 리스트의 내용을 보존함을 증명하자. 귀납법을 적용하고 [insert_contents]를 활용하자.
-- 

theorem sort_contents (l : List Nat) : contents l = contents (VFA.Sort.sort l) := by sorry

-- Theorem sort_contents: forall l,
--     contents l = contents (sort l).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (insertion_sort_correct) *)
-- **** 연습문제: 별 1개, 표준 (insertion_sort_correct)
-- 
-- (** Finish the proof of correctness! *)
-- 정확성 증명을 마무리하자!
-- 

theorem insertion_sort_correct : is_a_sorting_algorithm' VFA.Sort.sort := by sorry

-- Theorem insertion_sort_correct :
--   is_a_sorting_algorithm' sort.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (permutations_vs_multiset)
-- **** 연습문제: 별 1개, 표준 (permutations_vs_multiset)
-- 
--     Compare your proofs of [insert_perm, sort_perm] with your proofs
--     of [insert_contents, sort_contents].  Which proofs are simpler?
-- [insert_perm, sort_perm]의 증명과 [insert_contents, sort_contents]의 증명을 비교하자. 어느 쪽이
-- 더 간단한가?
-- 
--       - [ ] easier with permutations
-- - [ ] 순열을 사용한 쪽이 더 쉽다.
--       - [ ] easier with multisets
-- - [ ] 다중집합을 사용한 쪽이 더 쉽다.
--       - [ ] about the same
-- - [ ] 두 쪽이 비슷하다.
-- 
--    Regardless of "difficulty", which do you prefer or find easier to
--    think about?
-- 난이도와 별개로 어느 쪽이 더 마음에 들거나 생각하기 편한가?
--       - [ ] permutations
-- - [ ] 순열
--       - [ ] multisets
-- - [ ] 다중집합
-- 
--    Put an X in one box in each list. *)
-- 두 목록에서 각각 한 항목에 X를 표시하자.
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.

def manual_grade_for_permutations_vs_multiset : Option (Nat × String) := none

-- Definition manual_grade_for_permutations_vs_multiset : option (nat*string) := None.
-- 
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Equivalence of Permutation and Multiset Specifications *)
-- * 순열 명세와 다중집합 명세의 동치
-- 
-- (** We have developed two specifications of sorting, one based
--     on permutations ([is_a_sorting_algorithm]) and one based on
--     multisets ([is_a_sorting_algorithm']).  These two specifications
--     are actually equivalent, which will be the final theorem in this
--     chapter.
-- 지금까지 순열을 사용한 정렬 명세 [is_a_sorting_algorithm]과 다중집합을 사용한 명세
-- [is_a_sorting_algorithm']를 작성했다. 두 명세가 동치라는 사실이 이 장의 마지막 정리다.
-- 
--     One reason for that equivalence is that permutations and multisets
--     are closely related.  We'll begin by proving:
-- 두 명세가 동치인 이유는 순열과 다중집합의 관계에서 찾을 수 있다. 먼저 다음 명제를 증명한다.
-- 
--         Permutation al bl <-> contents al = contents bl
-- 
--     The forward direction is relatively easy, but the backward
--     direction is surprisingly difficult.
-- 정방향은 비교적 쉽지만 역방향은 의외로 까다롭다.
--  *)
-- 
-- (* ================================================================= *)
-- (** ** The Forward Direction *)
-- ** 정방향
-- 
-- (** **** Exercise: 3 stars, standard (perm_contents) *)
-- **** 연습문제: 별 3개, 표준 (perm_contents)
-- 
-- (** The forward direction is the easier one. Proceed by induction on
--     the evidence for [Permutation al bl]: *)
-- 더 쉬운 정방향부터 시작하자. [Permutation al bl]의 증거에 귀납법을 적용한다.
-- 

theorem perm_contents (al bl : List Nat) : al.Perm bl → contents al = contents bl := by sorry

-- Lemma perm_contents: forall al bl : list nat,
--     Permutation al bl -> contents al = contents bl.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Backward Direction (Advanced) *)
-- ** 역방향 (심화)
-- 
-- (** The backward direction is surprisingly difficult.  This proof
--     approach is due to Zhong Sheng Hu.  The first three lemmas are
--     used to prove the fourth one.  Don't forget that [union],
--     [singleton], and [empty] must be explicitly unfolded to access
--     their definitions. *)
-- 역방향은 의외로 어렵다. 아래 증명 방법은 Zhong Sheng Hu가 고안했다. 처음 세 보조정리를 이용해 네
-- 번째 보조정리를 증명한다. [union], [singleton], [empty]의 정의를 사용하려면 명시적으로 펼쳐야
-- 한다는 점도 기억하자.
-- 
-- (** **** Exercise: 2 stars, advanced (contents_nil_inv) *)
-- **** 연습문제: 별 2개, 심화 (contents_nil_inv)

theorem contents_nil_inv (l : List Nat) : (∀ x, 0 = contents l x) → l = [] := by sorry

-- Lemma contents_nil_inv : forall l, (forall x, 0 = contents l x) -> l = nil.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (contents_cons_inv) *)
-- **** 연습문제: 별 3개, 심화 (contents_cons_inv)

theorem contents_cons_inv (l : List Nat) (x n : Nat) : n + 1 = contents l x →
    ∃ l₁ l₂, l = l₁ ++ x :: l₂ ∧ contents (l₁ ++ l₂) x = n := by sorry

-- Lemma contents_cons_inv : forall l x n,
--     S n = contents l x ->
--     exists l1 l2,
--       l = l1 ++ x :: l2
--       /\ contents (l1 ++ l2) x = n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, advanced (contents_insert_other) *)
-- **** 연습문제: 별 2개, 심화 (contents_insert_other)

theorem contents_insert_other (l₁ l₂ : List Nat) (x y : Nat) : y ≠ x →
    contents (l₁ ++ x :: l₂) y = contents (l₁ ++ l₂) y := by sorry

-- Lemma contents_insert_other : forall l1 l2 x y,
--     y <> x -> contents (l1 ++ x :: l2) y = contents (l1 ++ l2) y.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (contents_perm) *)
-- **** 연습문제: 별 3개, 심화 (contents_perm)

theorem contents_perm (al bl : List Nat) : contents al = contents bl → al.Perm bl := by sorry

-- Lemma contents_perm: forall al bl,
--     contents al = contents bl -> Permutation al bl.
-- Proof.
--   intros al bl H0.
--   assert (H: forall x, contents al x = contents bl x).
--   { rewrite H0. auto. }
--   clear H0.
--   generalize dependent bl.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Main Theorem *)
-- ** 주요 정리
-- 
-- (** With both directions proved, we can establish the correspondence
--     between multisets and permutations. *)
-- 양방향을 모두 증명했으므로 다중집합과 순열의 대응 관계를 확립할 수 있다.
-- 
-- (** **** Exercise: 1 star, standard (same_contents_iff_perm) *)
-- **** 연습문제: 별 1개, 표준 (same_contents_iff_perm)
-- 
-- (** Use [contents_perm] (even if you haven't proved it) and
--     [perm_contents] to quickly prove the next theorem. *)
-- [contents_perm]을 아직 증명하지 않았더라도 이를 [perm_contents]와 함께 사용하면 다음 정리를 쉽게
-- 증명할 수 있다.
-- 

theorem same_contents_iff_perm (al bl : List Nat) : contents al = contents bl ↔ al.Perm bl := by sorry

-- Theorem same_contents_iff_perm: forall al bl,
--     contents al = contents bl <-> Permutation al bl.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** Therefore the two specifications are equivalent. *)
-- 따라서 두 명세는 동치다.
-- 
-- (** **** Exercise: 2 stars, standard (sort_specifications_equivalent) *)
-- **** 연습문제: 별 2개, 표준 (sort_specifications_equivalent)
-- 

theorem sort_specifications_equivalent (f : List Nat → List Nat) :
    VFA.Sort.is_a_sorting_algorithm f ↔ is_a_sorting_algorithm' f := by sorry

-- Theorem sort_specifications_equivalent: forall sort,
--     is_a_sorting_algorithm sort <-> is_a_sorting_algorithm' sort.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** That means we can verify sorting algorithms using either
--     permutations or multisets, whichever we find more convenient. *)
-- 정렬 알고리즘을 검증할 때는 순열이나 다중집합 중 더 편한 쪽을 선택하면 된다.
-- 
-- (* 2026-08-24 09:43 *)

end VFA.Multiset
