import Std
import SoftwareFoundation.«03_VFA».ch03_Multiset

namespace VFA.Selection

/-!
# Selection: 선택 정렬

선택 정렬이 잘 기억나지 않거나 접한 지 오래되었다면 위키백과나 일반적인 알고리즘 교재를 참고하자. `Sort`에도 추천 교재가
나와 있다.

`Sort`에서 만든 정렬 알고리즘의 명세는 선택 정렬을 검증할 때도 사용할 수 있다. 선택 정렬을 Lean으로 작성하다 보면 함수가
종료한다는 것을 Lean에 보여 주는 새로운 기법이 필요하다는 점에서도 흥미롭다.

효율에 관해 두 가지를 짚어 두자.

  - 선택 정렬은 삽입 정렬처럼 이차 시간이 걸린다. 보통 선택 정렬이 훨씬 많은 비교를 하므로 작은 입력에는 삽입 정렬이
    유리하다. 원소 교환 비용이 비교 비용보다 월등히 높으면 선택 정렬이 앞설 수 있지만 함수형 리스트에는 해당하지 않는다.
  - 정말 쓰지 말아야 할 것은 버블 정렬이다. “버블 정렬은 잘못된 선택일 겁니다.” 이 정도는 누구나 알아야 하지 않을까!
    단호한 대답은 위 영상에서 들어 보자.

## 선택 정렬 프로그램

리스트의 선택 정렬은 삽입 정렬보다 Lean으로 작성하기가 까다롭다. 우선 최솟값을 선택하는 보조 함수를 작성한다.
`select x l`의 결과를 `(y, l')`이라고 하자. `y`는 `x :: l`의 최솟값이고 `l'`에는 `x :: l`에서 선택한 원소를 제외한 나머지
원소가 모두 들어 있다.
-/

def select (x : Nat) : List Nat → Nat × List Nat
  | [] => (x, [])
  | h :: t =>
    if x ≤ h then
      let (y, rest) := select x t
      (y, h :: rest)
    else
      let (y, rest) := select h t
      (y, x :: rest)

#eval select 1 [0, 2]
-- ==> (0, [1, 2])

/-!
선택 정렬은 최솟값을 반복해서 꺼내 그 결과를 리스트로 만들면 된다. 하지만 아래와 같이 정의하면 실패한다.

```
def selsort : List Nat → List Nat
  | [] => []
  | x :: r =>
    let (y, r') := select x r
    y :: selsort r'
```

Lean은 "fail to show termination"이라는 오류를 내며 `selsort`를 거부한다. 재귀 호출의 인수 `r'`이 원래 입력의 더 작은
부분인지 알 수 없으므로 구조적 재귀가 아니다. 실제로 `select`가 그런 부분 리스트를 돌려준다는 보장도 없다.
`select 1 [0, 2]`는 `(0, [1, 2])`이고, `[1, 2]`는 `[0, 2]`의 일부가 아니다. 그다음 Lean은 인수의 크기가 줄어든다는 것을
보이려 하지만 증명할 수 없는 목표가 남는다. `r'`이 어디에서 나왔는지 알려 주는 정보가 없기 때문이다.

```
x : Nat
r r' : List Nat
⊢ sizeOf r' < 1 + x + sizeOf r
```

이를 해결하는 방법은 여러 가지다. 한 가지 방법은 연료(fuel)를 추가 인수로 받는 것이다. 이 인수는 재귀 횟수를 제한하는
용도로만 쓰인다. 아래에서 연료는 두 번째 인수다. 재귀 호출마다 `fuel + 1` 대신 `fuel`을 넘기므로 이 인수에 대한 구조적
재귀가 된다. 연료가 `0`이 되면 재귀가 끝난다.
-/

def selsort : List Nat → Nat → List Nat
  | _, 0 => []  -- 연료를 모두 소모했다.
  | [], _ + 1 => []
  | x :: xs, fuel + 1 =>
    let (y, rest) := select x xs
    y :: selsort rest fuel

/-!
연료가 먼저 떨어지면 잘못된 결과가 나온다.
-/

#eval selsort [3,1,4,1,5] 3
-- ==> [1, 1, 3]

theorem out_of_fuel : selsort [3,1,4,1,5] 3 ≠ [1,1,3,4,5] := by decide

/-!
연료가 남는 것은 문제가 되지 않는다.
-/

theorem extra_fuel : selsort [3,1,4,1,5] 10 = [1,1,3,4,5] := rfl

/-!
정확히 필요한 연료는 입력 리스트의 길이다. 그래서 `selection_sort`를 다음처럼 정의한다.
-/

def selection_sort (l : List Nat) := selsort l l.length

theorem sort_pi : selection_sort [3,1,4,1,5,9,2,6,5,3,5] = [1,1,2,3,3,4,5,5,5,6,9] := rfl

/-!
## 정확성 증명

먼저 `Sort`에서 본 올바른 정렬 알고리즘의 명세를 다시 적자. 입력 원소를 재배열해 순서대로 놓인 리스트를 만들어야 한다.
-/

inductive Sorted : List Nat → Prop where
  | nil : Sorted []
  | one (x : Nat) : Sorted [x]
  | cons : x ≤ y → Sorted (y :: xs) → Sorted (x :: y :: xs)

example (x : Nat) : Sorted [x] := .one x

def is_a_sorting_algorithm (f : List Nat → List Nat) : Prop :=
  ∀ xs, xs.Perm (f xs) ∧ Sorted (f xs)

/-!
다음 연습문제에서는 선택 정렬이 올바른 정렬 알고리즘임을 증명한다. 나중에 어떤 보조정리를 쓸 수 있는지 알아보기 쉽도록
증명한 보조정리를 기록해 두면 좋다.

《Software Foundations》를 어떤 순서로 읽어 왔느냐에 따라 쌍을 다룬 지 오래되었을 수 있다. `cases`로 쌍을 두 성분으로
분해하는 법을 간단히 복습하자. `cases e : t with`라고 쓰면 항 `t`가 그 쌍과 같다는 사실도 가설 `e`에 남는다. 그러면 다른
가설에서 `e`로 다시쓰기를 할 수 있다. 다음 증명에서도 자주 사용하는 기법이다.
-/

theorem pairs_example (a x : Nat) (b l : List Nat) :
    (a,b) = (let (c,d) := select x l; (c,d)) → (a,b) = select x l := by
  intro h
  cases e : select x l with
  | mk c' d' =>
    rw [e] at h
    exact h

/-!
#### 연습문제: 별 2개, 표준 (select_perm)

`select`가 입력의 순열을 반환함을 증명하자. `l`에 귀납법을 적용한다. 재귀 호출에서는 다른 값을 쓰므로
`generalizing x y r`로 `x`, `y`, `r`을 일반적인 상태로 유지한다. `Perm` 끝에서처럼 `(a, b) = (y, r)` 같은 쌍의 등식에
`cases`를 적용하면 도움이 된다. `List.Perm.trans`의 중간 리스트는 그것이 이어 주는 두 증명을 넘기면 적지 않아도 된다.
`h₁.trans h₂`에서 Lean이 스스로 찾아낸다.
-/

#check List.Perm.cons
#check List.Perm.swap

theorem select_perm (x : Nat) (l : List Nat) (y : Nat) (r : List Nat) :
    select x l = (y,r) → (x :: l).Perm (y :: r) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (select_rest_length)

`select`가 올바른 길이의 리스트를 반환함을 증명하자. `select_perm`을 이용하면 귀납법 없이도 가능하다.
-/

theorem select_rest_length (x : Nat) (l : List Nat) (y : Nat) (r : List Nat) :
    select x l = (y,r) → l.length = r.length := by sorry

/-!
#### 연습문제: 별 3개, 표준 (selsort_perm)

충분한 연료를 주면 `selsort`가 입력의 순열을 만든다는 것을 증명하자. `n`에 귀납법을 적용한다.
-/

theorem selsort_perm (n : Nat) (l : List Nat) : l.length = n → l.Perm (selsort l n) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (selection_sort_perm)

`selection_sort`가 입력의 순열을 만든다는 것을 증명하자.
-/

theorem selection_sort_perm (l : List Nat) : l.Perm (selection_sort l) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (select_fst_leq)

`select x _`가 돌려주는 쌍의 첫 번째 성분이 `x`보다 크지 않음을 증명하자. `al`에 귀납법을 적용한다.
-/

theorem select_fst_leq (al bl : List Nat) (x y : Nat) : select x al = (y,bl) → y ≤ x := by sorry

/-!
수 하나와 리스트의 원소들을 비교하는 관계를 나타내기 위해 이 파일에서만 쓰는 새 표기를 도입한다.
-/

def le_all (x : Nat) (xs : List Nat) : Prop := ∀ y ∈ xs, x ≤ y

local infix:50 " ≤* " => le_all
#check (fun (x : Nat) (xs : List Nat) => x ≤* xs)

/-!
#### 연습문제: 별 1개, 표준 (le_all__le_one)

`y`가 `xs`의 모든 원소보다 작거나 같고 `n`이 `xs`에 속하면 `y`는 `n`보다 작거나 같음을 증명하자. 힌트: `le_all`의 정의를
보자. ‘모든 ~에 대해’라는 명제의 증명은 함수처럼 적용할 수 있다.
-/

theorem le_all__le_one (xs : List Nat) (y n : Nat) : le_all y xs → n ∈ xs → y ≤ n := by sorry

/-!
#### 연습문제: 별 2개, 표준 (select_smallest)

`select _ _`의 첫 번째 성분이 두 번째 성분에 있는 모든 원소보다 작거나 같음을 증명하자. `al`에 귀납법을 적용한다.
-/

theorem select_smallest (al bl : List Nat) (x y : Nat) :
    select x al = (y,bl) → le_all y bl := by sorry

/-!
#### 연습문제: 별 2개, 표준 (select_in)

`select`가 반환하는 원소는 반드시 입력에 있던 원소임을 증명하자. `al`에 귀납법을 적용한다.
-/

theorem select_in (al bl : List Nat) (x y : Nat) : select x al = (y,bl) → y ∈ x :: al := by sorry

/-!
#### 연습문제: 별 3개, 표준 (cons_of_small_maintains_sort)

연료가 충분하고 새 원소가 충분히 작다면 선택 정렬 결과의 맨 앞에 그 원소를 붙여도 정렬 상태가 유지됨을 증명하자. 귀납법은
필요 없다.
-/

theorem cons_of_small_maintains_sort (bl : List Nat) (y n : Nat) : n = bl.length →
    le_all y bl → Sorted (selsort bl n) → Sorted (y :: selsort bl n) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (selsort_sorted)

충분한 연료가 주어지면 `selsort`가 정렬된 리스트를 만든다는 것을 증명하자. `n`에 귀납법을 적용하고 앞서 증명한 몇 가지
보조정리를 사용한다.
-/

theorem selsort_sorted (n : Nat) (al : List Nat) : al.length = n → Sorted (selsort al n) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (selection_sort_sorted)

`selection_sort`가 정렬된 리스트를 만든다는 것을 증명하자.
-/

theorem selection_sort_sorted (al : List Nat) : Sorted (selection_sort al) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (selection_sort_is_correct)

정확성 증명을 마무리하자!
-/

theorem selection_sort_is_correct : is_a_sorting_algorithm selection_sort := by sorry

/-!
## 구조 재귀가 아닌 재귀 함수

앞에서는 Lean이 종료를 확인할 수 있도록 연료를 이용해 `selsort`를 구조 재귀로 작성했다. 호출할 때마다 연료가 구조적으로
감소해 결국 0이 되므로 Lean은 정의를 받아들였다. 하지만 연료 때문에 `selsort`의 구현과 증명이 복잡해졌다.

Lean에서는 연료와 비슷한 아이디어를 쓰면서도 함수 자체가 구조 재귀로 작성되어야 한다는 제약을 없앨 수 있다. 대신 각
재귀 호출에서 감소하는 척도(measure)를 명시한다. `termination_by l => l.length`라는 절은 인수 `l`의 길이를 척도로 삼는다는
뜻이다. 척도의 타입에는 `Nat`처럼 정초 순서가 있어야 한다. 그러면 Lean이 모든 재귀 호출에서 척도가 실제로 감소하는지
증명하라고 한다. Lean이 그 증명을 자동으로 찾지 못하면 `decreasing_by` 뒤에 직접 적는다.

아래 정의에서 `decreasing_by` 다음의 목표는 다음과 같다.

```
x : Nat
xs : List Nat
⊢ (select x xs).snd.length < (x :: xs).length
```

이 목표는 `select_rest_length`에서 따라 나온다. 두 성분을 `(select x xs).1`과 `(select x xs).2`로 쓴 점에 주목하자.
`let (y, r) := select x xs`를 썼다면 목표가 `r.length < (x :: xs).length`뿐이고 `r`에 관한 정보는 없었을 것이다.
-/

#check select_rest_length

def selsort' : (l : List Nat) → List Nat
  | [] => []
  | x :: xs =>
    (select x xs).1 :: selsort' (select x xs).2
termination_by l => l.length
decreasing_by
  have h := select_rest_length x xs (select x xs).1 (select x xs).2 rfl
  simpa only [List.length_cons, ← h] using Nat.lt_succ_self xs.length

/-!
이렇게 정의한 함수에는 _irreducible_이라는 표시가 붙는다. `rfl`과 `decide`는 이 함수를 펼치지 않으므로 아래 단위 테스트를
확인하지 못한다. 하지만 `simp`는 Lean이 이 함수에 대해 증명해 둔 등식으로 다시쓰기를 하므로 확인할 수 있다.
-/

theorem selsort'_example : selsort' [3,1,4,1,5,9,2,6,5] = [1,1,2,3,4,5,5,6,9] := by
  fail_if_success rfl
  fail_if_success decide
  simp [selsort', select]

/-!
`select_rest_length`를 아직 증명하지 않았다면 `selsort'`도 그 `sorry`에 의존하므로 `#eval selsort' [3, 1, 4]`는 실행을
거부한다. `select_perm`과 `select_rest_length`를 증명하고 나면 실행된다.

Lean은 척도에 대한 정초 재귀로 `selsort'`의 정의를 완성한다. 증명 중에 그렇게 만들어진 항을 직접 들여다보는 것은 별
도움이 되지 않는다.
-/

#print selsort'

/-!
대신 `selsort'`를 펼치거나 단순화할 자리에서는 `rw [selsort']`, `unfold selsort'`, `simp only [selsort']`를 쓰자. 이들은
정의에서 자동으로 만들어진 등식을 사용한다.
-/

#check selsort'.eq_def

example (x : Nat) (xs : List Nat) : selsort' (x :: xs) =
    (select x xs).1 :: selsort' (select x xs).2 := by rw [selsort']

/-!
Lean은 함수의 재귀 구조를 따르는 귀납 원리도 만들어 준다. `x :: xs`의 성질을 증명할 때 재귀 호출의 인수에 대해서는 그 성질을
가정할 수 있다. `induction l using selsort'.induct`로 사용한다. 아래 연습문제에 꼭 필요하지는 않다.
-/

#check selsort'.induct

/-!
#### 연습문제: 별 1개, 표준 (selsort'_perm)

힌트: `selsort_perm`과 같은 전략을 사용하자. 조금만 바꾸면 되며, 주로 방금 설명한 방법으로 `selsort'`를 펼치는 부분이
달라진다.
-/

theorem selsort'_perm (n : Nat) (l : List Nat) : l.length = n → l.Perm (selsort' l) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (cons_of_small_maintains_sort')

힌트: `cons_of_small_maintains_sort`와 같은 전략을 사용하자. 조금만 바꾸면 된다.
-/

theorem cons_of_small_maintains_sort' (bl : List Nat) (y : Nat) :
    le_all y bl → Sorted (selsort' bl) → Sorted (y :: selsort' bl) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (selsort'_sorted)

힌트: `selsort_sorted`와 같은 전략을 사용하자. 몇 군데만 조금씩 바꾸면 된다.
-/

theorem selsort'_sorted (n : Nat) (al : List Nat) : al.length = n → Sorted (selsort' al) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (selsort'_is_correct)

정확성 증명을 마무리하자!
-/

theorem selsort'_is_correct : is_a_sorting_algorithm selsort' := by sorry

/-!
## 다중집합을 사용한 선택 정렬 (선택)

이 절은 `Multiset`의 내용을 사용한다.

순열 대신 다중집합을 사용해 `selection_sort`의 정확성을 증명하자. 이 연습문제와 풀이는 William Ma가 기여했다.

#### 연습문제: 별 3개, 표준, 선택 (select_contents)
-/

open VFA.Multiset
theorem select_contents (al bl : List Nat) (x y : Nat) :
    select x al = (y,bl) → union (singleton x) (contents al) = union (singleton y) (contents bl) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (selection_sort_contents)
-/

theorem selection_sort_contents (n : Nat) (l : List Nat) :
    l.length = n → contents l = contents (selection_sort l) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (sorted_iff_sorted)

이 장의 `Sorted`와 `Sort`의 `Sorted`는 생성자가 같지만 서로 다른 귀납적 정의이므로 동치임을 따로 증명해야 한다.
-/

theorem sorted_iff_sorted (l : List Nat) : Sorted l ↔ VFA.Sort.Sorted l := by sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (selection_sort_correct')
-/

theorem selection_sort_correct' : is_a_sorting_algorithm' selection_sort := by sorry

end VFA.Selection
