import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Multiset

/-!
# Multiset: 다중집합으로 삽입 정렬 검증하기

`Sort`에서 정렬 명세를 작성할 때 `Sorted`와 함께 순열도 사용했다. 덕분에 정렬이 리스트의 원소를 재배열할 뿐 원소를
추가하거나 제거하지 않는다는 성질을 표현할 수 있었다.

같은 성질을 백(bag)이라고도 하는 다중집합으로 표현할 수 있다. 집합은 순서를 무시하고 중복을 허용하지 않는 리스트와
같다. 원소가 집합에 속하거나 속하지 않을 수는 있지만 여러 번 속할 수는 없다. 다중집합은 이 제약을 풀어 한 원소가 여러
번 들어갈 수 있게 한다. 각 원소가 등장하는 횟수를 그 원소의 중복도(multiplicity)라고 한다.

예를 들면 다음과 같다. 여기서 중괄호는 Lean 문법이 아니라 수학 표기다.

  - `{1, 2}`는 집합이며 집합 `{2, 1}`과 같다.
  - `[1, 1, 2]`는 리스트이며 리스트 `[2, 1, 1]`과 다르다.
  - `{1, 1, 2}`는 다중집합이며 다중집합 `{2, 1, 1}`과 같다.

이 장에서는 다중집합으로 정렬의 명세를 작성한다.

## 다중집합

다중집합을 함수로 나타내자. 다중집합 `m`에 대해 `m n`은 `m`에서 `n`의 중복도다. 자연수 리스트를 정렬하므로 다중집합은
`Nat → Nat` 타입이 된다. 입력은 원소의 값이고 출력은 그 중복도다. 이 두 `Nat`의 역할을 구별하기 쉽게 입력 타입의 별칭
`Value`를 도입한다.
-/

abbrev Value := Nat

abbrev Multiset := Value → Nat

/-!
빈 다중집합 `empty`에서는 모든 값의 중복도가 `0`이다.
-/

def empty : Multiset := fun _ => 0

/-!
다중집합 `singleton v`에는 `v` 하나만 정확히 한 번 들어 있다.
-/

def singleton (v : Value) : Multiset := fun x => if x = v then 1 else 0

/-!
두 다중집합의 합집합은 각 원소의 중복도를 더한 것이다.
-/

def union (a b : Multiset) : Multiset := fun x => a x + b x

/-!
두 다중집합의 등식은 `Logic`에서 소개한 함수 외연성으로 증명한다. 모든 인수에서 값이 같은 두 함수는 같다는 원리다.
Lean에서는 라이브러리에 있는 정리이고, `funext x` 전술이 이를 적용한다. 그러면 값 `x` 하나의 중복도만 비교하면 된다.
-/

example (a b : Multiset) : union a b = (fun x => a x + b x) := by
  funext x
  rfl

/-!
#### 연습문제: 별 1개, 표준 (union_assoc)

다중집합의 합집합이 결합법칙을 만족함을 증명하자. `funext x`로 시작한다.
-/

theorem union_assoc (a b c : Multiset) : union a (union b c) = union (union a b) c := by sorry

/-!
#### 연습문제: 별 1개, 표준 (union_comm)

다중집합의 합집합이 교환법칙을 만족함을 증명하자.
-/

theorem union_comm (a b : Multiset) : union a b = union b a := by sorry

/-!
#### 연습문제: 별 2개, 표준 (union_swap)

중첩된 합집합에서 다중집합의 위치를 서로 바꿀 수 있음을 증명하자. 앞의 두 보조정리를 사용하면 `funext`는 필요 없다.
-/

theorem union_swap (a b c : Multiset) : union a (union b c) = union b (union a c) := by sorry

/-!
이 다중집합 구현은 효율적이지 않아 고성능이 필요한 프로그램에는 적합하지 않다. 하지만 여기서는 명세를 작성하는 데
사용한다. 큰 다중집합을 실제로 만들 계획이 없고 삽입 정렬 같은 알고리즘을 검증하는 데만 사용하므로 효율은 문제가 되지
않는다.

## 정렬 명세

정렬 알고리즘은 원소를 재배열해 순서대로 놓인 리스트를 만들어야 한다. 다중집합으로 표현하면 출력 리스트는 입력과 같은
다중집합의 값을 담아야 하고, 그 원소가 순서대로 놓여야 한다. 이제 이를 형식화하자.

리스트의 내용(contents)은 순서를 무시하고 보았을 때 그 안에 있는 원소들이다. `contents` 함수는 리스트의 내용을
다중집합으로 추출한다.
-/

def contents : List Value → Multiset
  | [] => empty
  | x :: xs => union (singleton x) (contents xs)

#eval contents [1, 1, 2] 1
-- ==> 2
#eval contents [1, 1, 2] 5
-- ==> 0

/-!
`Sort`의 삽입 정렬 함수 `sort`는 리스트의 내용을 보존한다. 다음 예를 보자. 계산만으로는 양변이 서로 다른 함수이므로
`rfl`은 실패한다. `funext x` 다음에 `change`로 정렬된 리스트를 계산하게 하고 정의들을 펼친다.
-/

example : contents (VFA.Sort.sort [3,1,4,1,5,9,2,6,5,3,5]) =
    contents [3,1,4,1,5,9,2,6,5,3,5] := by
  fail_if_success rfl
  funext x
  change contents [1,1,2,3,3,4,5,5,5,6,9] x = _
  simp only [contents, union, singleton, empty]
  omega

/-!
왜 이 증명이 통할까? `simp only` 줄 뒤에 커서를 두고 `omega`가 해결하기 직전의 목표를 살펴보자.

정렬 알고리즘은 리스트의 내용을 보존하고 원소를 순서대로 배치해야 한다.
-/

def is_a_sorting_algorithm' (f : List Nat → List Nat) : Prop :=
  ∀ l, contents l = contents (f l) ∧ VFA.Sort.Sorted (f l)

/-!
`Sort`의 `is_a_sorting_algorithm`과 비슷한 정의다. 여기서는 `List.Perm`을 쓰던 자리에 `contents`를 사용한다.

## 삽입 정렬 검증하기

다음 연습문제를 차례로 풀면서 다중집합으로 삽입 정렬을 검증해 보자.

#### 연습문제: 별 3개, 표준 (insert_contents)

삽입 정렬의 `insert`를 사용한 결과와 해당 원소를 리스트 맨 앞에 붙인 결과의 내용이 같음을 증명하자.

귀납법으로 진행하자. 위의 `union` 보조정리를 활용하면 `funext`는 필요 없다.
-/

theorem insert_contents (x : Nat) (l : List Nat) :
    contents (VFA.Sort.insert x l) = contents (x :: l) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (sort_contents)

삽입 정렬이 리스트의 내용을 보존함을 증명하자. 귀납법을 적용하고 `insert_contents`를 활용하자.
-/

theorem sort_contents (l : List Nat) : contents l = contents (VFA.Sort.sort l) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (insertion_sort_correct)

정확성 증명을 마무리하자!
-/

theorem insertion_sort_correct : is_a_sorting_algorithm' VFA.Sort.sort := by sorry

/-!
#### 연습문제: 별 1개, 표준 (permutations_vs_multiset)

`insert_perm`, `sort_perm`의 증명과 `insert_contents`, `sort_contents`의 증명을 비교하자. 어느 쪽이 더 간단한가?

  - [ ] 순열을 사용한 쪽이 더 쉽다.
  - [ ] 다중집합을 사용한 쪽이 더 쉽다.
  - [ ] 두 쪽이 비슷하다.

난이도와 별개로 어느 쪽이 더 마음에 들거나 생각하기 편한가?

  - [ ] 순열
  - [ ] 다중집합

두 목록에서 각각 한 항목에 X를 표시하자.
-/

-- 다음 줄은 그대로 둔다.
def manual_grade_for_permutations_vs_multiset : Option (Nat × String) := none

/-!
## 순열 명세와 다중집합 명세의 동치

지금까지 순열을 사용한 정렬 명세 `is_a_sorting_algorithm`과 다중집합을 사용한 명세 `is_a_sorting_algorithm'`를
작성했다. 두 명세가 동치라는 사실이 이 장의 마지막 정리다.

두 명세가 동치인 이유는 순열과 다중집합의 관계에서 찾을 수 있다. 먼저 다음 명제를 증명한다.

```
al.Perm bl ↔ contents al = contents bl
```

정방향은 비교적 쉽지만 역방향은 의외로 까다롭다.

### 정방향

#### 연습문제: 별 3개, 표준 (perm_contents)

더 쉬운 정방향부터 시작하자. `al.Perm bl`의 증거에 귀납법을 적용한다.
-/

theorem perm_contents (al bl : List Nat) : al.Perm bl → contents al = contents bl := by sorry

/-!
### 역방향 (심화)

역방향은 의외로 어렵다. 아래 증명 방법은 Zhong Sheng Hu가 고안했다. 처음 세 보조정리를 이용해 네 번째 보조정리를
증명한다. `union`, `singleton`, `empty`의 정의를 사용하려면 `simp [contents, union, singleton]`이나 `unfold` 등으로
명시적으로 펼쳐야 한다는 점도 기억하자.

#### 연습문제: 별 2개, 심화 (contents_nil_inv)
-/

theorem contents_nil_inv (l : List Nat) : (∀ x, 0 = contents l x) → l = [] := by sorry

/-!
#### 연습문제: 별 3개, 심화 (contents_cons_inv)
-/

theorem contents_cons_inv (l : List Nat) (x n : Nat) : n + 1 = contents l x →
    ∃ l₁ l₂, l = l₁ ++ x :: l₂ ∧ contents (l₁ ++ l₂) x = n := by sorry

/-!
#### 연습문제: 별 2개, 심화 (contents_insert_other)
-/

theorem contents_insert_other (l₁ l₂ : List Nat) (x y : Nat) : y ≠ x →
    contents (l₁ ++ x :: l₂) y = contents (l₁ ++ l₂) y := by sorry

/-!
#### 연습문제: 별 3개, 심화 (contents_perm)

가설 `contents al = contents bl`을 값마다 비교하는 형태 `∀ x, contents al x = contents bl x`로 바꾸고, 귀납법에서
`generalizing bl`로 `bl`을 일반적인 상태로 유지하며 시작하는 것이 좋다.
-/

theorem contents_perm (al bl : List Nat) : contents al = contents bl → al.Perm bl := by sorry

/-!
### 주요 정리

양방향을 모두 증명했으므로 다중집합과 순열의 대응 관계를 확립할 수 있다.

#### 연습문제: 별 1개, 표준 (same_contents_iff_perm)

`contents_perm`을 아직 증명하지 않았더라도 이를 `perm_contents`와 함께 사용하면 다음 정리를 쉽게 증명할 수 있다.
-/

theorem same_contents_iff_perm (al bl : List Nat) : contents al = contents bl ↔ al.Perm bl := by sorry

/-!
따라서 두 명세는 동치다.

#### 연습문제: 별 2개, 표준 (sort_specifications_equivalent)
-/

theorem sort_specifications_equivalent (f : List Nat → List Nat) :
    VFA.Sort.is_a_sorting_algorithm f ↔ is_a_sorting_algorithm' f := by sorry

/-!
정렬 알고리즘을 검증할 때는 순열이나 다중집합 중 더 편한 쪽을 선택하면 된다.
-/

end VFA.Multiset
