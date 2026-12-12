import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.BagPerm

-- (** * BagPerm:  Insertion Sort With Bags *)
-- * BagPerm: 다중집합으로 살펴보는 삽입 정렬
-- 
-- (** We have seen how to specify algorithms on "collections", such as
--     sorting algorithms, using [Permutation]s.  Instead of using
--     permutations, another way to specify these algorithms is to use
--     _bags_ (also called _multisets_), which we introduced in [Lists].
--     A _set_ of values is like a list with no repeats where
--     the order does not matter.  A _multiset_ is like a list, possibly
--     with repeats, where the order does not matter.  Whereas the principal
--     query on a set is whether a given element appears in it, the
--     principal query on a bag is _how many_ times a given element appears
--     in it. *)
-- 지금까지 정렬처럼 여러 원소를 모아 처리하는 알고리즘의 명세를 [Permutation]으로 작성했다.
-- [Lists]에서 소개한 백(bag), 즉 다중집합(multiset)으로도 같은 알고리즘을 명세할 수 있다. 집합은
-- 순서를 무시하고 중복을 허용하지 않는 리스트와 같다. 다중집합도 순서를 무시하지만 중복을
-- 허용한다. 그래서 집합에서는 어떤 원소가 들어 있는지를 묻고, 다중집합에서는 그 원소가 몇 번 들어
-- 있는지를 묻는다.
-- 
-- From Stdlib Require Import Strings.String. (* for manual grading *)
-- 수동 채점용
-- From Stdlib Require Import Setoid Morphisms.
-- From VFA Require Import Perm.
-- From VFA Require Import Sort.
-- 
-- (** To keep this chapter more self-contained,
-- we restate the critical definitions from [Lists].  *)
-- 이 장만 읽어도 내용을 따라갈 수 있도록 [Lists]의 주요 정의를 다시 적는다.

abbrev Bag := List Nat

-- Definition bag := list nat.
-- 

def count (v : Nat) : Bag → Nat
  | [] => 0
  | x :: xs => (if x = v then 1 else 0) + count v xs

-- Fixpoint count (v:nat) (s:bag) : nat :=
--   match s with
--   | nil => 0
--   | h :: t =>
--       (if h =? v then 1 else 0) + count v t
--   end.
-- 
-- (** We will say two bags are _equivalent_ if they have the same number
--     of copies of every possible element. *)
-- 가능한 모든 원소에 대해 두 백에 들어 있는 개수가 각각 같으면 두 백이 동치라고 한다.
-- 

def bag_eqv (a b : Bag) : Prop := ∀ n, count n a = count n b

-- Definition bag_eqv (b1 b2: bag) : Prop :=
--   forall n, count n b1 = count n b2.
-- 
-- (** **** Exercise: 2 stars, standard (bag_eqv_properties) *)
-- **** 연습문제: 별 2개, 표준 (bag_eqv_properties)
-- 
-- (* It is easy to prove [bag_eqv] is an equivalence relation. *)
-- [bag_eqv]가 동치 관계임은 쉽게 증명할 수 있다.
-- 

theorem bag_eqv_refl (b : Bag) : bag_eqv b b := by sorry

-- `bag_eqv a b`의 인자 하나는 셀 값이다. 예를 들어 `h 3`은 3의 출현 횟수를 비교한다.
example (a b : Bag) (h : bag_eqv a b) : count 3 a = count 3 b := h 3
#eval count 3 [3, 1, 3, 4]

-- Lemma bag_eqv_refl : forall b, bag_eqv b b.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 

theorem bag_eqv_sym (a b : Bag) : bag_eqv a b → bag_eqv b a := by sorry

-- Lemma bag_eqv_sym: forall b1 b2, bag_eqv b1 b2 -> bag_eqv b2 b1.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 

theorem bag_eqv_trans (a b c : Bag) : bag_eqv a b → bag_eqv b c → bag_eqv a c := by sorry

-- Lemma bag_eqv_trans: forall b1 b2 b3, bag_eqv b1 b2 -> bag_eqv b2 b3 -> bag_eqv b1 b3.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- 
-- (** The following little lemma is handy in a couple of places. *)
-- 다음 보조정리는 몇 군데에서 유용하게 쓰인다.
-- 

theorem bag_eqv_cons (x : Nat) (a b : Bag) : bag_eqv a b → bag_eqv (x :: a) (x :: b) := by sorry

-- Lemma bag_eqv_cons : forall x b1 b2, bag_eqv b1 b2 -> bag_eqv (x::b1) (x::b2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Correctness *)
-- * 정확성
-- 
-- (** A sorting algorithm must rearrange the elements into a list that
--     is totally ordered.  But let's say that a different way: the
--     algorithm must produce a list _with the same multiset of values_,
--     and this list must be totally ordered. *)
-- 정렬 알고리즘은 원소를 재배열해 전체가 순서대로 놓인 리스트를 만들어야 한다. 이를 다중집합으로
-- 표현하면 결과 리스트의 값들이 입력과 같은 다중집합을 이루어야 하고, 그 리스트는 정렬되어 있어야
-- 한다.
-- 

def is_a_sorting_algorithm' (f : Bag → Bag) : Prop :=
  ∀ xs, bag_eqv xs (f xs) ∧ VFA.Sort.Sorted (f xs)

-- Definition is_a_sorting_algorithm' (f: list nat -> list nat) :=
--   forall al, bag_eqv al (f al) /\ sorted (f al).
-- 
-- (** **** Exercise: 3 stars, standard (insert_bag)
-- **** 연습문제: 별 3개, 표준 (insert_bag)
-- 
--     First, prove the auxiliary lemma [insert_bag], which will be
--     useful for proving [sort_bag] below.  Your proof will be by
-- 먼저 보조정리 [insert_bag]을 증명하자. 아래에서 [sort_bag]을 증명할 때 쓰인다. 다음 방식으로
-- 증명하게 된다.
--     induction.  *)
-- 

theorem insert_bag (x : Nat) (l : Bag) : bag_eqv (x :: l) (VFA.Sort.insert x l) := by sorry

-- Lemma insert_bag: forall x l, bag_eqv (x::l) (insert x l).
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (sort_bag)
-- **** 연습문제: 별 2개, 표준 (sort_bag)
-- 
--     Now prove that sort preserves bag contents. *)
-- 이제 정렬이 백의 내용을 보존함을 증명하자.

theorem sort_bag (l : Bag) : bag_eqv l (VFA.Sort.sort l) := by sorry

-- Theorem sort_bag: forall l, bag_eqv l (sort l).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Now we wrap it all up.  *)
-- 지금까지 증명한 결과를 합쳐 보자.
-- 

theorem insertion_sort_correct : is_a_sorting_algorithm' VFA.Sort.sort :=
  fun l => ⟨sort_bag l, VFA.Sort.sort_sorted l⟩

-- Theorem insertion_sort_correct:
--   is_a_sorting_algorithm' sort.
-- Proof.
-- split. apply sort_bag. apply sort_sorted.
-- Qed.
-- 
-- (** **** Exercise: 1 star, standard (permutations_vs_multiset)
-- **** 연습문제: 별 1개, 표준 (permutations_vs_multiset)
-- 
--     Compare your proofs of [insert_perm, sort_perm] with your proofs
--     of [insert_bag, sort_bag].  Which proofs are simpler?
-- [insert_perm, sort_perm]의 증명과 [insert_bag, sort_bag]의 증명을 비교해 보자. 어느 쪽이 더
-- 간단한가?
-- 
--       - [ ] easier with permutations,
-- - [ ] 순열을 사용한 쪽이 더 쉽다.
--       - [ ] easier with multisets
-- - [ ] 다중집합을 사용한 쪽이 더 쉽다.
--       - [ ] about the same.
-- - [ ] 두 쪽이 비슷하다.
-- 
--    Regardless of "difficulty", which do you prefer / find easier to
--    think about?
-- 증명의 난이도와 별개로, 어느 쪽이 더 마음에 들거나 생각하기 편한가?
--       - [ ] permutations or
-- - [ ] 순열
--       - [ ] multisets
-- - [ ] 다중집합
-- 
--    Put an X in one box in each list. *)
-- 두 목록에서 각각 한 항목에 X를 표시하자.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.

def manual_grade_for_permutations_vs_multiset : Option (Nat × String) := none

-- Definition manual_grade_for_permutations_vs_multiset : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Permutations and Multisets *)
-- * 순열과 다중집합
-- 
-- (** The two specifications of insertion sort are equivalent.  One
--     reason is that permutations and multisets are closely related.
--     We're going to prove:
-- 삽입 정렬의 두 명세는 동치다. 그 이유는 순열과 다중집합 사이에 밀접한 관계가 있기 때문이다. 이제
-- 다음 명제를 증명한다.
-- 
--        [Permutation al bl <-> bag_eqv al bl.] *)
-- 
-- (** **** Exercise: 3 stars, standard (perm_bag)
-- **** 연습문제: 별 3개, 표준 (perm_bag)
-- 
--     The forward direction is straighforward, by induction on the evidence for
--     [Permutation]: *)
-- 정방향은 [Permutation]의 증거에 대한 귀납법으로 쉽게 증명할 수 있다.

theorem perm_bag (al bl : Bag) : al.Perm bl → bag_eqv al bl := by sorry

-- Lemma perm_bag:
--   forall al bl : list nat,
--    Permutation al bl -> bag_eqv al bl.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The other direction,
--     [bag_eqv al bl -> Permutation al bl],
--     is surprisingly difficult.
--     This proof approach is due to Zhong Sheng Hu.
--     The first three lemmas are used to prove the fourth one. *)
-- 역방향인 [bag_eqv al bl -> Permutation al bl]은 의외로 어렵다. 아래 증명 방법은 Zhong Sheng Hu가
-- 고안했다. 처음 세 보조정리를 이용해 네 번째 보조정리를 증명한다.
-- 
-- (** **** Exercise: 2 stars, advanced (bag_nil_inv) *)
-- **** 연습문제: 별 2개, 심화 (bag_nil_inv)

theorem bag_nil_inv (b : Bag) : bag_eqv [] b → b = [] := by sorry

-- Lemma bag_nil_inv : forall b, bag_eqv [] b -> b = [].
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (bag_cons_inv) *)
-- **** 연습문제: 별 3개, 심화 (bag_cons_inv)

theorem bag_cons_inv (b : Bag) (x n : Nat) : n+1 = count x b →
    ∃ l₁ l₂, b = l₁ ++ x :: l₂ ∧ count x (l₁ ++ l₂) = n := by sorry

-- Lemma bag_cons_inv : forall l x n,
--     S n = count x l ->
--     exists l1 l2,
--       l = l1 ++ x :: l2
--       /\ count x (l1 ++ l2) = n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, advanced (count_insert_other) *)
-- **** 연습문제: 별 2개, 심화 (count_insert_other)

theorem count_insert_other (l₁ l₂ : Bag) (x y : Nat) : y ≠ x →
    count y (l₁ ++ x :: l₂) = count y (l₁ ++ l₂) := by sorry

-- Lemma count_insert_other : forall l1 l2 x y,
--     y <> x -> count y (l1 ++ x :: l2) = count y (l1 ++ l2).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced (bag_perm) *)
-- **** 연습문제: 별 3개, 심화 (bag_perm)

theorem bag_perm (a b : Bag) : bag_eqv a b → a.Perm b := by sorry

-- Lemma bag_perm:
--   forall al bl, bag_eqv al bl -> Permutation al bl.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * The Main Theorem: Equivalence of Multisets and Permutations *)
-- * 주요 정리: 다중집합 동치와 순열

theorem bag_eqv_iff_perm (a b : Bag) : bag_eqv a b ↔ a.Perm b := ⟨bag_perm a b, perm_bag a b⟩

-- Theorem bag_eqv_iff_perm:
--   forall al bl, bag_eqv al bl <-> Permutation al bl.
-- Proof.
--   intros. split. apply bag_perm. apply perm_bag.
-- Qed.
-- 
-- (** Therefore, it doesn't matter whether you prove your sorting
--     algorithm using the Permutations method or the multiset method. *)
-- 따라서 정렬 알고리즘의 정확성은 순열로 증명해도 되고 다중집합으로 증명해도 된다.
-- 

theorem sort_specifications_equivalent (f : Bag → Bag) :
    VFA.Sort.is_a_sorting_algorithm f ↔ is_a_sorting_algorithm' f :=
  ⟨fun h xs => ⟨perm_bag _ _ (h xs).1, (h xs).2⟩,
   fun h xs => ⟨bag_perm _ _ (h xs).1, (h xs).2⟩⟩

-- Corollary sort_specifications_equivalent:
--     forall sort, is_a_sorting_algorithm sort <->  is_a_sorting_algorithm' sort.
-- Proof.
--   unfold is_a_sorting_algorithm, is_a_sorting_algorithm'.
--   split; intros;
--   destruct (H al); split; auto;
--   apply bag_eqv_iff_perm; auto.
-- Qed.
-- 
-- (** $Date$ *)
-- 
-- (* 2026-08-24 09:43 *)

end VFA.BagPerm
