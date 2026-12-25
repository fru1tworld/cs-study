import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.BagPerm

/-!
# BagPerm: 다중집합으로 살펴보는 삽입 정렬

지금까지 정렬처럼 여러 원소를 모아 처리하는 알고리즘의 명세를 순열(`List.Perm`)로 작성했다. `Lists`에서 소개한 백(bag),
즉 다중집합(multiset)으로도 같은 알고리즘을 명세할 수 있다. 집합은 순서를 무시하고 중복을 허용하지 않는 리스트와 같다.
다중집합도 순서를 무시하지만 중복을 허용한다. 그래서 집합에서는 어떤 원소가 들어 있는지를 묻고, 다중집합에서는 그
원소가 몇 번 들어 있는지를 묻는다.

`Multiset` 장에서는 다중집합을 값에서 중복도로 가는 함수로 나타냈다. 여기서는 백을 그냥 리스트로 두고 개수를 세어 두
백을 비교한다. 이 장만 읽어도 내용을 따라갈 수 있도록 `Lists`의 주요 정의를 다시 적는다.
-/

abbrev Bag := List Nat

def count (v : Nat) : Bag → Nat
  | [] => 0
  | x :: xs => (if x = v then 1 else 0) + count v xs

/-!
가능한 모든 원소에 대해 두 백에 들어 있는 개수가 각각 같으면 두 백이 동치라고 한다.
-/

def bag_eqv (a b : Bag) : Prop := ∀ n, count n a = count n b

/-!
`bag_eqv a b`는 ‘모든 n에 대해’라는 명제이므로 그 증명을 셀 값에 적용할 수 있다. 예를 들어 `h 3`은 3의 출현 횟수를
비교한다. 거꾸로 `bag_eqv a b`를 증명할 때는 `intro n`으로 시작한다.
-/

example (a b : Bag) (h : bag_eqv a b) : count 3 a = count 3 b := h 3

#eval count 3 [3, 1, 3, 4]
-- ==> 2

/-!
#### 연습문제: 별 2개, 표준 (bag_eqv_properties)

`bag_eqv`가 동치 관계임은 쉽게 증명할 수 있다.
-/

theorem bag_eqv_refl (b : Bag) : bag_eqv b b := by sorry

theorem bag_eqv_sym (a b : Bag) : bag_eqv a b → bag_eqv b a := by sorry

theorem bag_eqv_trans (a b c : Bag) : bag_eqv a b → bag_eqv b c → bag_eqv a c := by sorry

/-!
다음 보조정리는 몇 군데에서 유용하게 쓰인다.
-/

theorem bag_eqv_cons (x : Nat) (a b : Bag) : bag_eqv a b → bag_eqv (x :: a) (x :: b) := by sorry

/-!
## 정확성

정렬 알고리즘은 원소를 재배열해 전체가 순서대로 놓인 리스트를 만들어야 한다. 이를 다중집합으로 표현하면 결과 리스트의
값들이 입력과 같은 다중집합을 이루어야 하고, 그 리스트는 정렬되어 있어야 한다.
-/

def is_a_sorting_algorithm' (f : Bag → Bag) : Prop :=
  ∀ xs, bag_eqv xs (f xs) ∧ VFA.Sort.Sorted (f xs)

/-!
#### 연습문제: 별 3개, 표준 (insert_bag)

먼저 보조정리 `insert_bag`을 증명하자. 아래에서 `sort_bag`을 증명할 때 쓰인다. 귀납법으로 증명하게 된다.
-/

theorem insert_bag (x : Nat) (l : Bag) : bag_eqv (x :: l) (VFA.Sort.insert x l) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (sort_bag)

이제 정렬이 백의 내용을 보존함을 증명하자.
-/

theorem sort_bag (l : Bag) : bag_eqv l (VFA.Sort.sort l) := by sorry

/-!
지금까지 증명한 결과를 합쳐 보자.
-/

theorem insertion_sort_correct : is_a_sorting_algorithm' VFA.Sort.sort :=
  fun l => ⟨sort_bag l, VFA.Sort.sort_sorted l⟩

/-!
#### 연습문제: 별 1개, 표준 (permutations_vs_multiset)

`insert_perm`, `sort_perm`의 증명과 `insert_bag`, `sort_bag`의 증명을 비교해 보자. 어느 쪽이 더 간단한가?

  - [ ] 순열을 사용한 쪽이 더 쉽다.
  - [ ] 다중집합을 사용한 쪽이 더 쉽다.
  - [ ] 두 쪽이 비슷하다.

증명의 난이도와 별개로, 어느 쪽이 더 마음에 들거나 생각하기 편한가?

  - [ ] 순열
  - [ ] 다중집합

두 목록에서 각각 한 항목에 X를 표시하자.
-/

-- 다음 줄은 그대로 둔다.
def manual_grade_for_permutations_vs_multiset : Option (Nat × String) := none

/-!
## 순열과 다중집합

삽입 정렬의 두 명세는 동치다. 그 이유는 순열과 다중집합 사이에 밀접한 관계가 있기 때문이다. 이제 다음 명제를 증명한다.

```
al.Perm bl ↔ bag_eqv al bl
```

#### 연습문제: 별 3개, 표준 (perm_bag)

정방향은 `al.Perm bl`의 증거에 대한 귀납법으로 쉽게 증명할 수 있다.
-/

theorem perm_bag (al bl : Bag) : al.Perm bl → bag_eqv al bl := by sorry

/-!
역방향인 `bag_eqv al bl → al.Perm bl`은 의외로 어렵다. 아래 증명 방법은 Zhong Sheng Hu가 고안했다. 처음 세 보조정리를
이용해 네 번째 보조정리를 증명한다.

#### 연습문제: 별 2개, 심화 (bag_nil_inv)
-/

theorem bag_nil_inv (b : Bag) : bag_eqv [] b → b = [] := by sorry

/-!
#### 연습문제: 별 3개, 심화 (bag_cons_inv)
-/

theorem bag_cons_inv (b : Bag) (x n : Nat) : n+1 = count x b →
    ∃ l₁ l₂, b = l₁ ++ x :: l₂ ∧ count x (l₁ ++ l₂) = n := by sorry

/-!
#### 연습문제: 별 2개, 심화 (count_insert_other)
-/

theorem count_insert_other (l₁ l₂ : Bag) (x y : Nat) : y ≠ x →
    count y (l₁ ++ x :: l₂) = count y (l₁ ++ l₂) := by sorry

/-!
#### 연습문제: 별 3개, 심화 (bag_perm)
-/

theorem bag_perm (a b : Bag) : bag_eqv a b → a.Perm b := by sorry

/-!
## 주요 정리: 다중집합 동치와 순열
-/

theorem bag_eqv_iff_perm (a b : Bag) : bag_eqv a b ↔ a.Perm b := ⟨bag_perm a b, perm_bag a b⟩

/-!
따라서 정렬 알고리즘의 정확성은 순열로 증명해도 되고 다중집합으로 증명해도 된다.
-/

theorem sort_specifications_equivalent (f : Bag → Bag) :
    VFA.Sort.is_a_sorting_algorithm f ↔ is_a_sorting_algorithm' f :=
  ⟨fun h xs => ⟨perm_bag _ _ (h xs).1, (h xs).2⟩,
   fun h xs => ⟨bag_perm _ _ (h xs).1, (h xs).2⟩⟩

end VFA.BagPerm
