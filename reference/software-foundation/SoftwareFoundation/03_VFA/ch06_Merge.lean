import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Merge

/-!
# 병합 정렬의 명세와 정확성 증명

병합 정렬은 일반적으로 배열을 대상으로 한 명령형 알고리즘으로 소개된다. 최악의 경우에도 실행 시간은
O(n log n)이고, 보조 공간은 O(n)이 필요하다.

아이디어는 간단하다. 데이터를 반으로 나누고 각각 재귀적으로 정렬한 뒤, 정렬된 두 결과를 하나로 병합한다.

```
mergesort xs =
  split xs into ys,zs;
  ys' = mergesort ys;
  zs' = mergesort zs;
  return (merge ys' zs')
```

병합 정렬이 낯설다면 위키백과나 익숙한 알고리즘 교재를 참고하자.

리스트에서도 원리는 같다. 입력 리스트를 둘로 나누고 각 부분 리스트를 재귀적으로 정렬한 다음 두 결과를
병합한다. 배열에서는 분할에 O(1) 시간이 들지만 리스트에서는 O(n)이 걸린다. 그래도 병합 단계에 이미 O(n)이
필요하므로 전체의 점근적 비용은 달라지지 않는다.
-/

/-!
## 리스트 분할과 그 성질

Lean으로 병합 정렬을 작성해 보자. 우선 리스트를 둘로 나누는 함수가 필요하다. 분할 후 두 리스트의 길이가 대략
같기만 하면 되므로 방법은 여러 가지다. 리스트 길이를 안다면 중간 지점에서 나눌 수 있다. 여기서는 더 간단하게
원소를 왼쪽과 오른쪽 리스트에 번갈아 넣는다.
-/

def split : List α → List α × List α
  | [] => ([], [])
  | [x] => ([x], [])
  | x :: y :: xs =>
    let p := split xs
    (x :: p.1, y :: p.2)

/-!
분할 과정은 원소 타입과 무관하므로 여러 타입에 쓸 수 있도록 함수를 다형적으로 정의했다.

함수 정의는 간단하지만 성질을 증명하기는 조금 까다롭다. `split l = (l₁, l₂)`이면 `l₁`도 `l₂`도 `l`보다 길지
않다는, 보기에는 당연한 사실을 증명한다고 하자. `induction l generalizing l₁ l₂`로 시작한 뒤 꼬리를 `cases`로
나누면 길이가 2 이상인 리스트의 경우는 다음과 같은 모습이 된다.

```
ih : ∀ (l₁ l₂ : List A), split (b :: l) = (l₁, l₂) →
       l₁.length ≤ (b :: l).length ∧ l₂.length ≤ (b :: l).length
h : split (a :: b :: l) = (l₁, l₂)
⊢ l₁.length ≤ (a :: b :: l).length ∧ l₂.length ≤ (a :: b :: l).length
```

여기서 막힌다. 귀납 가설은 `split (b :: l)`에 관한 것인데, `split (a :: b :: l)`을 펼쳐서 얻는 것은 `split l`에
관한 사실뿐이다.

표준 리스트 귀납법에서는 비어 있지 않은 리스트의 꼬리에 성질이 성립한다고 가정하고 전체 리스트에서도 성립함을
보여야 한다. 지금 필요한 것은 두 칸씩 진행하는 귀납법이다. 길이가 2 이상인 리스트에서는 앞의 두 원소를 제거한
리스트에 성질이 성립한다고 가정해야 한다. 이를 형식화하면 다음과 같다.
-/

def list_ind2_principle : Prop :=
  ∀ (A : Type) (P : List A → Prop), P [] → (∀ a, P [a]) →
    (∀ a b l, P l → P (a :: b :: l)) → ∀ l, P l

/-!
이 비표준 귀납 원리가 옳다고 가정하면 `split_len`은 쉽게 증명할 수 있다. 귀납 원리는 결론이 `P l`인 명제일
뿐이므로 가정 `ind`를 `apply`로 적용하고 남은 세 목표를 증명하면 된다. 사용할 귀납 원리를 직접 지정하는 형태인
`induction l using ind`를 써도 같은 세 목표가 나온다.
-/

theorem split_len' (ind : list_ind2_principle) {A : Type} (l l₁ l₂ : List A)
    (h : split l = (l₁,l₂)) : l₁.length ≤ l.length ∧ l₂.length ≤ l.length := by
  have bounds : ∀ s : List A, (split s).1.length ≤ s.length ∧ (split s).2.length ≤ s.length := by
    apply ind
    · simp [split]
    · intro a; simp [split]
    · intro a b s ih
      simp only [split, List.length_cons]
      omega
  simpa [h] using bounds l

/-!
아직 `list_ind2_principle` 자체를 증명해야 한다. 방법은 여러 가지지만, 증명을 결과로 돌려주는 재귀 함수를 직접
작성하는 방법이 간단하다.
-/

theorem list_ind2 : list_ind2_principle := by
  intro A P nil one two
  let rec go : (l : List A) → P l
    | [] => nil
    | [x] => one x
    | a :: b :: l => two a b l (go l)
  exact go

/-!
여기서 `let rec`은 `(l : List A) → P l` 타입의 지역 재귀 함수 `go`를 정의한다. 이 타입이 바로 증명할 명제다.
Lean은 이 함수가 종료하는지 확인하는데, 재귀 호출의 인자가 원래 인자 `a :: b :: l`의 부분 리스트 `l`이므로
조건을 충족한다. 패턴도 가능한 모든 리스트의 형태를 빠짐없이 다룬다.

이제 귀납 원리를 증명했으니 가정 없이 `split_len`을 증명할 수 있다.
-/

theorem split_len {A : Type} (l l₁ l₂ : List A) (h : split l = (l₁,l₂)) :
    l₁.length ≤ l.length ∧ l₂.length ≤ l.length := split_len' list_ind2 l l₁ l₂ h

/-!
### 함수를 따라가는 귀납법

`list_ind2`를 직접 작성해 보면 이런 원리가 어디에서 나오는지 알 수 있다. 하지만 Lean에서는 손수 만들 일이
드물다. Lean은 재귀 함수 `f`에서 귀납 원리 `f.induct`를 끌어낼 수 있다. 이 원리에는 `f`의 분기마다 경우가
하나씩 있고, 재귀 호출마다 귀납 가설이 하나씩 있다. `split`에서 얻는 원리는 앞의 두 칸짜리 귀납법과 같다.
-/

#check @split.induct
/- ==>
@split.induct : ∀ {α : Type u_1} (motive : List α → Prop),
  motive [] →
    (∀ (x : α), motive [x]) →
      (∀ (x y : α) (xs : List α), motive xs → motive (x :: y :: xs)) → ∀ (a : List α), motive a
-/

/-!
`fun_induction split l` 전술은 목표에 나타난 호출 `split l`에 이 원리를 적용하고, 호출을 해당 분기의 우변으로
바꿔 준다. 아래 마지막 경우의 `p`는 `split` 본문에 있던 지역 정의이므로 `simp only`로 펼친다.
-/

theorem split_len_functional {A : Type} (l : List A) :
    (split l).1.length ≤ l.length ∧ (split l).2.length ≤ l.length := by
  fun_induction split l with
  | case1 => simp
  | case2 x => simp
  | case3 x y xs p ih =>
    simp only [List.length_cons, p]
    omega

/-!
#### 연습문제: 별 3개, 표준 (split_perm)

`split`에 대해 나중에 유용하게 쓸 성질을 하나 더 증명하자.

힌트: 앞에서 본 두 형태 가운데 하나로 두 칸씩 진행하는 귀납 원리를 사용한다.
-/

theorem split_perm (l l₁ l₂ : List α) : split l = (l₁,l₂) → l.Perm (l₁ ++ l₂) := by sorry

/-!
## 병합 함수 정의하기

다음으로 정렬된 두 자연수 리스트를 받아 정렬된 하나의 리스트를 반환하는 `merge`가 필요하다. 다음처럼 쉽게 작성할
수 있을 듯하다.

```
def merge : List Nat → List Nat → List Nat
  | [], ys => ys
  | x :: xs, [] => x :: xs
  | x :: xs, y :: ys =>
    if x ≤ y then x :: merge xs (y :: ys) else y :: merge (x :: xs) ys
```

그런데 이 함수가 종료한다는 것을 Lean은 어떻게 알까? 가장 단순한 재귀는 정해진 한 인자에 대한 구조 재귀다. 즉,
재귀 호출 때마다 그 자리에 호출자가 받은 값의 부분 항을 넘기는 방식이다. 위 함수는 그렇지 않다.
`termination_by structural l => l`을 붙여 구조 재귀를 강제하면 Lean은 다음과 같이 답한다.

```
failed to infer structural recursion:
Cannot use parameter #1:
  failed to eliminate recursive application
    merge (x :: xs) ys
```

실제로는 호출할 때마다 첫째 인자나 둘째 인자가 꼬리로 줄어들기 때문에 종료가 분명하다. 그러나 구조 재귀에서는
모든 호출에서 같은 인자가 줄어야 하는데, 두 인자 모두 항상 줄지는 않는다.

구조 재귀가 되지 않으면 Lean은 정초 재귀(well-founded recursion)를 시도한다. 인자에 정초 순서를 갖는 척도를
부여하고 재귀 호출마다 척도가 작아짐을 보이는 방식이다. Lean은 척도를 스스로 추측하기도 해서, 위 정의는 아무
표시 없이도 받아들여진다. 정의 끝에 `termination_by?`를 쓰면 Lean이 찾은 척도를 알려 준다. 두 리스트의 순서쌍을
크기에 따라 사전식으로 비교하는 척도다. 여기서는 척도를 직접 적는다. 두 리스트 길이의 합은 호출할 때마다
줄어든다.
-/

def merge : List Nat → List Nat → List Nat
  | [], ys => ys
  | x :: xs, [] => x :: xs
  | x :: xs, y :: ys =>
    if x ≤ y then x :: merge xs (y :: ys) else y :: merge (x :: xs) ys
termination_by xs ys => xs.length + ys.length
decreasing_by all_goals simp only [List.length_cons] <;> omega

#eval merge [1, 4] [2, 3]
-- ==> [1, 2, 3, 4]

/-!
`termination_by`에는 척도를, `decreasing_by`에는 척도가 줄어든다는 전술 증명을 적는다. 재귀 호출마다 증명할 목표가
하나씩 생긴다.

### 정초 재귀의 대가

정초 재귀로 정의한 함수도 컴파일하면 여느 함수처럼 실행된다. 위의 `#eval`이 그 예다. 하지만 증명 안에서는
다르게 동작한다. Lean은 이런 함수를 환원할 수 없는(irreducible) 정의로 표시한다. 그래서
`merge [1, 3] [2, 4] = [1, 2, 3, 4]`는 `rfl`로 증명되지 않고, `decide`도 환원이 막혔다고 알린다. 대신 함수의
등식을 이용해 펼친다.
-/

example : merge [1, 3] [2, 4] = [1, 2, 3, 4] := by
  fail_if_success rfl
  fail_if_success decide
  simp [merge]

/-!
이 등식들은 정의에서 자동으로 생성된다. 분기마다 `merge.eq_1`, `merge.eq_2` 등이 하나씩 있고, 본문 전체에 대한
등식도 있다.
-/

#check @merge.eq_3
/- ==>
merge.eq_3 : ∀ (x_2 : Nat) (xs : List Nat) (y : Nat) (ys : List Nat),
  merge (x_2 :: xs) (y :: ys) = if x_2 ≤ y then x_2 :: merge xs (y :: ys) else y :: merge (x_2 :: xs) ys
-/

#check @merge.eq_def

#print merge

/-!
### 구조 재귀로 쓴 병합

조금 다르게 생각하면 재귀 두 개를 중첩해 구조 재귀만으로 `merge`를 작성할 수도 있다. 바깥 함수는 첫 번째
리스트를, 안쪽 함수는 두 번째 리스트를 분해한다. 바깥 함수가 ‘꼬리 `xs`와 병합하는 함수’를 안쪽 함수에 넘겨주므로
안쪽 함수에서 바깥 함수를 언급하지 않아도 된다는 점이 요령이다.
-/

private def consumeRight (x : Nat) (xs : List Nat) (mergeTail : List Nat → List Nat) :
    List Nat → List Nat
  | [] => x :: xs
  | y :: ys =>
    if x ≤ y then x :: mergeTail (y :: ys) else y :: consumeRight x xs mergeTail ys

def mergeStructural : List Nat → List Nat → List Nat
  | [] => fun ys => ys
  | x :: xs => consumeRight x xs (mergeStructural xs)

/-!
바깥 정의는 첫 번째 리스트에 대해, 안쪽 정의는 두 번째 리스트에 대해 구조적으로 감소하므로 Lean이 둘 다
받아들인다. 이번에는 `rfl`로도 계산할 수 있다.
-/

example : mergeStructural [1, 3] [2, 4] = [1, 2, 3, 4] := rfl

example (l : List Nat) : mergeStructural [] l = l := rfl

/-!
대신 보조 함수 `consumeRight`가 증명 상태에 드러난다. `mergeStructural (x :: xs) (y :: ys)`를
`simp [mergeStructural]`로 고쳐 쓰면 안쪽 루프를 특수화한 `consumeRight x xs (mergeStructural xs) (y :: ys)`가
남고, 이것도 따로 펼쳐야 한다. 그래서 이 장에서는 `merge`를 사용한다. 두 함수가 같다는 것은 `merge`를 따라가는
귀납법으로 증명할 수 있다. `if`가 두 분기로 나뉘므로 귀납 원리 `merge.induct`에는 경우가 네 개 있다.
-/

#check @merge.induct
/- ==>
merge.induct : ∀ (motive : List Nat → List Nat → Prop),
  (∀ (ys : List Nat), motive [] ys) →
    (∀ (x : Nat) (xs : List Nat), motive (x :: xs) []) →
      (∀ (x : Nat) (xs : List Nat) (y : Nat) (ys : List Nat),
          x ≤ y → motive xs (y :: ys) → motive (x :: xs) (y :: ys)) →
        (∀ (x : Nat) (xs : List Nat) (y : Nat) (ys : List Nat),
            ¬x ≤ y → motive (x :: xs) ys → motive (x :: xs) (y :: ys)) →
          ∀ (a a_1 : List Nat), motive a a_1
-/

theorem mergeStructural_eq_merge (l₁ l₂ : List Nat) :
    mergeStructural l₁ l₂ = merge l₁ l₂ := by
  fun_induction merge l₁ l₂ with
  | case1 ys => rfl
  | case2 x xs => rfl
  | case3 x xs y ys h ih => simp [mergeStructural, consumeRight, h, ih]
  | case4 x xs y ys h ih => simp [mergeStructural, consumeRight, h, ← ih]

/-!
### 증명에서 `merge` 펼치기

`merge`에 대한 다음 간단한 보조정리를 증명해 보자.

첫 번째 보조정리에서는 두 인자가 모두 비어 있지 않은 것이 보이므로 `rw [merge]`가 세 번째 등식으로 고쳐 쓴다.
목표는 다음과 같이 바뀐다.

```
⊢ (if x ≤ y then x :: merge xs (y :: ys) else y :: merge (x :: xs) ys) = x :: merge xs (y :: ys)
```

이어서 `ite_eq_left h`가 `if`의 첫 번째 가지를 고른다. `simp [merge, h]`는 두 단계를 한꺼번에 처리한다. 반면
`unfold merge`는 여기에 어울리지 않는다. 우변의 `merge xs (y :: ys)`까지 펼쳐서 더 진행할 수 없는 `match`를
만들기 때문이다.
-/

theorem merge2 (x y : Nat) (xs ys : List Nat) (h : x ≤ y) :
    merge (x :: xs) (y :: ys) = x :: merge xs (y :: ys) := by
  rw [merge, ite_eq_left h]

theorem merge_nil_l (l : List Nat) : merge [] l = l := by rw [merge]

/-!
`merge_nil_l`의 좌우를 바꾼 명제는 조금 더 까다롭다. 정의가 첫 번째 리스트부터 살펴보므로 `l`이 변수인 동안에는
`merge l []`과 맞는 등식이 없다. 이때 `rw [merge]`는 실패하고 `simp [merge]`도 진전이 없다. `l`을 경우별로 나누면
각 경우에 맞는 등식이 생긴다.
-/

theorem merge_nil_r (l : List Nat) : merge l [] = l := by
  cases l <;> rw [merge]

/-!
여기서 기억할 점은 두 가지다.

  1. 보조 함수나 펼쳐진 재귀 정의가 있는 증명 상태는 읽기 어려워도 차근차근 따라가자.
  2. 뻔해 보이는 함수 적용이 단순화되지 않으면 인자를 경우별로 분해해 보자.

`merge`의 나머지 성질과 증명은 뒤에서 다룬다.
-/

/-!
## 병합 정렬 정의하기

이제 병합 정렬의 본체를 정의할 차례다. 이번에도 다음처럼 간결하게 쓰고 싶을 것이다.

```
def mergesort (l : List Nat) : List Nat :=
  merge (mergesort (split l).1) (mergesort (split l).2)
```

이번에는 구조 재귀도, Lean이 척도를 자동으로 찾는 방법도 통하지 않는다. Lean은 정의를 거부하면서 증명하지 못한
목표를 보여 준다.

```
failed to prove termination, possible solutions:
  - Use `have`-expressions to prove the remaining goals
  - Use `termination_by` to specify a different well-founded relation
  - Use `decreasing_by` to specify your own tactic for discharging this kind of goal
l : List Nat
⊢ sizeOf (split l).fst < sizeOf l
```

다시 말해 Lean은 나뉜 두 리스트가 `l`보다 작다는 사실을 알 수 없다. 이번에는 Lean 탓으로 돌리기도 어렵다.
`split`이 입력보다 작은 리스트를 돌려준다는 것은 자명한 사실이 아니다.

사실 항상 참인 것도 아니다. 빈 리스트나 원소 하나짜리 리스트에 `split`을 적용해 보자. 함수의 전역성을 요구하는
Lean 덕분에 정의에서 빠진 부분을 발견한 셈이다.
-/

example : split ([] : List Nat) = ([], []) := rfl
example (x : Nat) : split [x] = ([x], []) := rfl

#eval split [1, 2, 3, 4, 5]
-- ==> ([1, 3, 5], [2, 4])

/-!
따라서 두 기저 사례를 따로 처리해야 한다. 원소가 둘 이상이면 `split (x :: y :: xs)`는 정의에 따라
`x :: (split xs).1`과 `y :: (split xs).2`의 순서쌍이므로, 재귀 호출을 이 두 리스트에 대해 쓴다. 그러면 종료를
설명하기 쉽다. 척도는 리스트의 길이다. `simp only [List.length_cons]`를 거치면 목표는 `(split xs).1.length + 1`과
`(split xs).2.length + 1`이 `xs.length + 1 + 1`보다 작다는 것이 된다. 여기에 필요한 사실은 앞에서 `split_len`으로
이미 증명했다.
-/

def mergesort : (l : List Nat) → List Nat
  | [] => []
  | [x] => [x]
  | x :: y :: xs =>
    merge (mergesort (x :: (split xs).1)) (mergesort (y :: (split xs).2))
termination_by l => l.length
decreasing_by
  all_goals
    have bounds := split_len xs (split xs).1 (split xs).2 rfl
    simp only [List.length_cons]
    omega

#eval mergesort [3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5]
-- ==> [1, 1, 2, 3, 3, 4, 5, 5, 5, 6, 9]

/-!
`decreasing_by`에 쓴 증명은 정의가 타당하다는 것을 Lean에 납득시키는 역할만 하며 프로그램의 실행에는 영향을 주지
않는다. 다만 `merge`와 마찬가지로 증명 안에서는 환원할 수 없는 정의여서 `decide`로 `mergesort`를 계산할 수 없다.

이번에도 Lean은 이후 증명에 필요한 보조 사실을 자동으로 생성한다. 첫 번째는 함수를 한 단계 펼치는 등식이다.
`mergesort`의 호출을 단순화할 때는 `rw [mergesort]`나 `simp only [mergesort]`를 사용하자. 그러면 Lean이 인자의
형태에 맞는 등식을 고른다.
-/

#check @mergesort.eq_def
/- ==>
mergesort.eq_def : ∀ (x : List Nat),
  mergesort x =
    match x with
    | [] => []
    | [x] => [x]
    | x :: y :: xs => merge (mergesort (x :: (split xs).fst)) (mergesort (y :: (split xs).snd))
-/

example (x y : Nat) (xs : List Nat) : mergesort (x :: y :: xs) =
    merge (mergesort (x :: (split xs).1)) (mergesort (y :: (split xs).2)) := by
  rw [mergesort]

/-!
두 번째로 귀납 원리 `mergesort.induct`도 얻는다. 인자 `l`에 표준 리스트 귀납법을 적용하는 것보다 이 원리를 쓰는
편이 훨씬 쉬울 수 있다.
-/

#check mergesort.induct
/- ==>
mergesort.induct (motive : List Nat → Prop) (case1 : motive []) (case2 : ∀ (x : Nat), motive [x])
  (case3 :
    ∀ (x y : Nat) (xs : List Nat),
      motive (x :: (split xs).fst) → motive (y :: (split xs).snd) → motive (x :: y :: xs))
  (l : List Nat) : motive l
-/

/-!
## 정확성: 정렬 상태

삽입 정렬에서와 마찬가지로, 병합 정렬의 결과가 정렬되어 있고 원래 리스트의 순열임을 증명하는 것이 목표다. 즉
다음을 증명한다.

```
is_a_sorting_algorithm mergesort
```

먼저 `mergesort`의 결과가 정렬되어 있음을 보이자. 핵심은 정렬된 두 리스트를 `merge`로 병합하면 결과도 정렬되어
있다는 보조정리다. 다음 보조정리를 먼저 분리하면 증명이 한결 쉽다.

#### 연습문제: 별 2개, 표준 (sorted_merge1)
-/

theorem sorted_merge1 (x a : Nat) (as' : List Nat) (b : Nat) (bs : List Nat) :
    x ≤ a → x ≤ b → VFA.Sort.Sorted (merge (a :: as') (b :: bs)) →
    VFA.Sort.Sorted (x :: merge (a :: as') (b :: bs)) := by sorry

/-!
#### 연습문제: 별 4개, 표준 (sorted_merge)

힌트: 이번에는 드물게 증거 `Sorted l₁`보다 리스트 `l₁` 자체에 귀납법을 적용하는 편이 훨씬 쉽다. 그 안에서 `l₂`에
대해서도 다시 귀납법을 사용해야 한다. `merge l₁ l₂`를 따라가는 귀납법을 쓰면 두 귀납법이 하나로 합쳐진다.
-/

theorem sorted_merge (l₁ : List Nat) : VFA.Sort.Sorted l₁ →
    ∀ l₂, VFA.Sort.Sorted l₂ → VFA.Sort.Sorted (merge l₁ l₂) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (mergesort_sorts)

힌트: `fun_induction mergesort l`로 시작해 `mergesort` 전용 귀납 원리를 사용한다.
-/

theorem mergesort_sorts (l : List Nat) : VFA.Sort.Sorted (mergesort l) := by sorry

/-!
## 정확성: 순열

마지막으로 `mergesort`가 입력의 순열을 반환함을 보여야 한다. 여기서도 핵심은 `merge`에 대한 보조정리다.

더 쉬울 것 같다면 `Multiset`이나 `BagPerm`에서 다룬 다중집합에 의한 순열의 특성화를 가져와 `List.Perm` 대신
사용해도 좋다. (실제로 더 쉬운지는 나도 모르겠다!)

#### 연습문제: 별 3개, 심화 (merge_perm)

힌트: `sorted_merge`에서처럼 귀납법 안에서 `l₂`에 다시 귀납법을 적용하거나 함수를 따라가는 귀납법을 써야 한다.
-/

theorem merge_perm (l₁ l₂ : List Nat) : (l₁ ++ l₂).Perm (merge l₁ l₂) := by sorry

/-!
#### 연습문제: 별 3개, 심화 (mergesort_perm)
-/

theorem mergesort_perm (l : List Nat) : l.Perm (mergesort l) := by sorry

/-!
지금까지의 결과를 모아 보자. 이 정리는 위 연습문제를 모두 풀어야 비로소 완성된다.
-/

theorem mergesort_correct : VFA.Sort.is_a_sorting_algorithm mergesort :=
  fun l => ⟨mergesort_perm l, mergesort_sorts l⟩

end VFA.Merge
