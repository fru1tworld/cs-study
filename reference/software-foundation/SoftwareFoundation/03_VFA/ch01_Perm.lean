import Std

namespace VFA.Perm

/-!
# Perm: 비교와 순열 증명의 기초

다음 알고리즘과 자료구조를 생각해 보자.

  - 수열 정렬
  - 수를 키로 삼고 임의 타입의 데이터를 값으로 담는 유한 맵
  - 순서가 있는 임의 타입의 키에 임의 타입의 값을 대응시키는 유한 맵
  - 집합에서 가장 큰 수를 찾거나 제거하는 우선순위 큐

이런 프로그램의 정확성을 증명하려면 값의 비교를 다루고 두 컬렉션의 내용이 같은지 판단해야 한다. 이 장에서는 다음 두
주제를 추론하는 기법을 소개한다.

  - 자연수의 작다 관계
  - 순열, 즉 리스트 원소의 재배열

이후 장에서는 이러한 증명 기법을 알고리즘과 자료구조에 적용한다.

## Lean 표준 라이브러리

이 권에서는 필요한 정의와 정리를 1권에서 가져오는 대신 Lean에 들어 있는 라이브러리에서 직접 가져다 쓴다. 자연수와
리스트, 순열은 `import` 없이도 쓸 수 있고, 파일 맨 위의 `import Std`는 표준 라이브러리의 나머지를 불러온다. 1권에서는
타입이나 함수를 먼저 직접 정의한 뒤 라이브러리의 것과 비교할 때가 많았다. 여기서는 처음부터 라이브러리의 것을 쓴다.

## 자연수의 작다 관계

탐색과 정렬 알고리즘을 증명할 때는 자연수의 대소 관계를 자주 다룬다. 여기에는 명제와 계산이라는 두 면이 있다. `x`가
`y`보다 작다는 명제는 `x < y`라고 쓴다.
-/

#check (fun x y : Nat => x < y)
-- ==> fun x y => x < y : Nat → Nat → Prop

/-!
`x`가 `y`보다 작은지 계산해 `true`나 `false`를 돌려주는 식은 `decide (x < y)`라고 쓴다.
-/

#check (fun x y : Nat => decide (x < y))
-- ==> fun x y => decide (x < y) : Nat → Nat → Bool

#eval decide (3 < 5)
-- ==> true

/-!
`Logic`과 `IndProp`에서 살펴봤듯이 불리언 `decide (x < y)`는 명제 `x < y`를 반영한다. 두 식의 관계는 라이브러리 정리
`decide_eq_true_iff`에 나타나 있으며 `simp`도 이 정리를 사용한다.
-/

#check @decide_eq_true_iff
-- ==> @decide_eq_true_iff : ∀ {p : Prop} [inst : Decidable p], decide p = true ↔ p

example (n m : Nat) : decide (n < m) = true ↔ n < m := by simp

/-!
자연수에서 `n < m`이라는 표기가 가리키는 것은 `Nat.lt n m`이고, 이는 다시 `n + 1 ≤ m`이라는 뜻으로 정의되어 있다.
-/

#print Nat.lt
-- ==> @[implicit_reducible] protected def Nat.lt : Nat → Nat → Prop :=
--     fun n m => n.succ.le m

/-!
‘크거나 같다’와 ‘크다’의 불리언 버전에도 이름이 있으면 편할 때가 있다. 이 파일에서만 쓰는 중위 표기와 함께 여기서
정의하자.
-/

def geb (n m : Nat) := decide (m ≤ n)

local infix:50 " ≥? " => geb
#eval 4 ≥? 3
-- ==> true

def gtb (n m : Nat) := decide (m < n)

local infix:50 " >? " => gtb
#eval 3 >? 4
-- ==> false

/-!
### `omega` 전술

부등식을 하나하나 손으로 증명하려면 번거롭다. Lean에서는 이럴 때 `omega` 전술의 도움을 받을 수 있다. 다음을
증명한다고 하자.

```
i < j → ¬ (k - 3 ≤ j) → k > i
```

먼저 손으로 증명하는 어려운 방법부터 시도해 보자. 우선 부정과 `≤`의 관계를 나타내는 보조정리의 이름이 필요하다.
기억나지 않으면 원하는 명제의 증명 자리에 `by exact?`라고 쓴다. 그러면 Lean이 라이브러리를 검색해 증명을 제안한다.
여기서는 `Nat.lt_of_not_le`를 찾아 주며, 같은 사실이 `Nat.lt_of_not_ge`라는 이름으로도 들어 있다. 추이성을 나타내는
보조정리의 이름도 필요하다.
-/

#check Nat.lt_of_not_ge
#check Nat.lt_trans
-- ==> Nat.lt_trans {n m k : Nat} (h₁ : n < m) : m < k → n < k

/-!
`k > i`를 `i < k`로 바꿀 필요는 없다. `>`는 양변을 바꾼 `<`의 줄임말일 뿐이라 `exact`와 `apply`가 알아서 처리한다.

`Nat.lt_trans`로 `i < j`와 `j < k - 3`을 이어 붙이면 목표 `k - 3 < k`가 남는다. `k`는 `k - 3`보다 큰가? 정수라면
그렇다. 하지만 여기서 다루는 자연수 뺄셈은 결과가 음수가 되면 0에서 멈춘다.
-/

theorem truncated_subtraction : ¬ (∀ k : Nat, k > k - 3) := by
  intro contra
  -- `specialize`는 가설에 인수를 적용한다.
  specialize contra 0
  -- 이제 `contra`는 `0 > 0 - 3`, 곧 `0 > 0`이다.
  exact Nat.lt_irrefl 0 contra

/-!
뺄셈의 결과가 0에서 멈춘다면 원래 명제는 정말 성립할까? 그렇다. 다시 손으로 증명을 찾아보자. 이번에는 `k - 3 ≤ k`와,
`<`와 `≤`를 섞어 쓰는 추이성 보조정리를 사용한다.
-/

#check Nat.lt_of_lt_of_le
-- ==> Nat.lt_of_lt_of_le {n m k : Nat} : n < m → m ≤ k → n < k
#check Nat.sub_le
-- ==> Nat.sub_le (n m : Nat) : n - m ≤ n

example (i j k : Nat) (hij : i < j) (hk : ¬ k - 3 ≤ j) : k > i := by
  have hjk : j < k - 3 := Nat.lt_of_not_ge hk
  exact Nat.lt_of_lt_of_le (Nat.lt_trans hij hjk) (Nat.sub_le k 3)

/-!
같은 증명을 목표에서 출발해 한 단계씩 줄여 가는 방식으로도 쓸 수 있다.
-/

theorem lia_example1 (i j k : Nat) (h : i < j) (h' : ¬ k - 3 ≤ j) : k > i := by
  rw [Nat.not_le] at h'
  apply Nat.lt_trans h
  apply Nat.lt_of_lt_of_le h'
  apply Nat.sub_le

/-!
꽤 번거로운 증명이었다. 훨씬 쉬운 방법이 있다.
-/

theorem lia_example2 (i j k : Nat) (h : i < j) (h' : ¬ k - 3 ≤ j) : k > i := by
  omega

/-!
`omega`는 정수와 자연수의 선형 산술에 속하는 목표를 증명한다. 따로 불러올 것은 없다. `Int`와 `Nat` 타입에서 `=`, `<`,
`≤`, `>`, `≥`, `+`, `-`를 다루고(`Nat`의 0에서 멈추는 뺄셈도 포함한다), 리터럴을 곱하는 곱셈과 리터럴로 나누는 `/`,
`%`도 처리한다. 이런 사실들을 잇는 `¬`, `∧`, `∨`, `→`, `↔`도 이해하며, 문맥에 있는 가설을 자동으로 사용한다.

`omega`는 그 밖의 연산자의 의미까지 해석하지는 않는다. 예를 들어 `f x y` 같은 식은 변수처럼 취급한다. 그래서
`u > v → u + 3 ≥ v`를 증명하는 방식 그대로 `f x y > a * b → f x y + 3 ≥ a * b`도 증명할 수 있다.
-/

theorem lia_example_3 (f : Nat → Nat → Nat) (a b x y : Nat) (h : f x y > a*b) :
    f x y + 3 ≥ a*b := by omega

/-!
## 원소 교환

자연수 리스트를 정렬한다고 하자. 정렬의 한 단계로 맨 앞 두 원소의 순서가 뒤집혀 있으면 둘을 교환해야 할 수 있다.
-/

def maybe_swap : List Nat → List Nat
  | a :: b :: rest => if a > b then b :: a :: rest else a :: b :: rest
  | l => l

theorem maybe_swap_123 : maybe_swap [1,2,3] = [1,2,3] := rfl

theorem maybe_swap_321 : maybe_swap [3,2,1] = [2,3,1] := rfl

/-!
`maybe_swap`을 두 번 적용해도 한 번 적용한 것과 결과가 같아야 한다. 이런 성질을 멱등성이라고 한다.

이를 증명하려면 비교 결과에 따라 경우를 나누어야 하는데, 그중 한 경우에는 가설이 서로 모순이다. `a`가 `b`보다
작으면서 동시에 `b`가 `a`보다 작을 수는 없다. 이 모순을 `omega`가 찾아 주면 좋겠다. 가설이 `Prop`의 비교라면
찾아낸다. 하지만 `Bool`을 검사하는 프로그램에서처럼 가설이 불리언 등식이면 `omega`는 그 안을 들여다보지 않는다.
-/

example (a b : Nat) (h₁ : a > b) (h₂ : b > a) : False := by omega

example (a b : Nat) (h₁ : (a >? b) = true) (h₂ : (b >? a) = true) : False := by
  fail_if_success omega
  simp only [gtb, decide_eq_true_eq] at h₁ h₂
  omega

/-!
`fail_if_success tac`은 `tac`이 실패할 때, 그리고 그때에만 성공한다. 이처럼 `omega`를 쓰기 전에 불리언 검사를 명제로
바꾸어야 한다. 정렬을 다루다 보면 같은 상황이 반복되므로 일반적으로 어떻게 처리하는지 살펴보자.

### 반영

`IndProp`에서 비슷한 형태로 소개한 `Reflect`는 명제와 불리언을 연결한다. `Reflect p b` 타입의 값은 `b`가 `true`이면
`p`의 증명을, `false`이면 `¬ p`의 증명을 담는다.
-/

inductive Reflect (p : Prop) : Bool → Type where
  | isTrue : p → Reflect p true
  | isFalse : (¬ p) → Reflect p false

/-!
`b = true`일 때, 그리고 그때에만 `p`가 성립한다면 `b`는 `p`를 반영한다.
-/

def iff_reflect (p : Prop) (b : Bool) (h : p ↔ b = true) : Reflect p b := by
  cases b with
  | true => exact .isTrue (h.mpr rfl)
  | false => exact .isFalse (fun hp => Bool.noConfusion (h.mp hp))

#print Reflect
#check iff_reflect

/-!
Lean 라이브러리에서는 같은 아이디어를 타입 클래스 `Decidable`에 담았다. `Decidable p`의 인스턴스는 불리언 `decide p`와
그 불리언이 `p`를 반영한다는 증명으로 이루어진다. `if a > b then ... else ...`처럼 조건 자리에 명제를 쓸 수 있는 것도
이 덕분이다. 따라서 결정 가능한 명제라면 모두 `decide`가 그 명제를 반영한다.
-/

def reflect_decide (p : Prop) [Decidable p] : Reflect p (decide p) :=
  if h : p then
    by simpa [h] using Reflect.isTrue h
  else
    by simpa [h] using Reflect.isFalse h

/-!
이 사실을 쓰면 명제 형태의 등식과 부등식을 대응하는 불리언 검사가 반영한다는 결과를 바로 얻는다.
-/

def eqb_reflect (x y : Nat) := reflect_decide (x = y)

def ltb_reflect (x y : Nat) := reflect_decide (x < y)

def leb_reflect (x y : Nat) := reflect_decide (x ≤ y)

def gtb_reflect (x y : Nat) := reflect_decide (x > y)

def geb_reflect (x y : Nat) := reflect_decide (x ≥ y)

/-!
이 정의들을 사용하는 예를 보자. `if a < 5 then a else 2`의 계산 결과가 6보다 작음을 증명하려면 `ltb_reflect`를 직접
사용할 수 있다. `R`의 인덱스가 계산이 막힌 식이면 `cases`를 쓸 수 없으므로 `IndProp`에서처럼 먼저 불리언
`decide (a < 5)`를 변수로 일반화한다.
-/

theorem reflect_example1 (a : Nat) : (if a < 5 then a else 2) < 6 := by
  have R := ltb_reflect a 5
  generalize decide (a < 5) = guard at R
  cases R with
  | isTrue h => rw [ite_eq_left h]; omega
  | isFalse h => rw [ite_eq_right h]; omega

/-!
생성자가 `isTrue`이면 `a < 5`의 증거 `h`가 있어야 한다. 보조정리 `ite_eq_left`는 이 증거를 이용해 목표의 `if` 식을 첫
번째 가지로 바꾼다. 이제 `a < 5`에서 `a < 6`을 보이기만 하면 되고 `omega`가 이 목표를 해결한다.

생성자가 `isFalse`이면 `h`는 `¬ a < 5`의 증명이다. `ite_eq_right`가 `if` 식을 두 번째 가지로 바꾸면 목표는 `2 < 6`이
되어 `omega`가 곧바로 증명한다.

위 증명에서 설명을 위한 단계를 생략하면 `Reflect`를 언급할 필요도 없다. `by_cases h : p` 전술은 명제 자체에 대해 바로
경우를 나눈다. 한 목표에는 `h : p`가, 다른 목표에는 `h : ¬ p`가 주어진다.
-/

theorem reflect_example1' (a : Nat) : (if a < 5 then a else 2) < 6 := by
  by_cases h : a < 5
  · rw [ite_eq_left h]; omega
  · rw [ite_eq_right h]; omega

/-!
### 검사 결과로 경우를 나누는 전술

`by_cases` 다음에는 거의 언제나 새 가설을 이용해 그 조건을 검사하는 `if` 식을 단순화하게 된다. 이 조합을 짧은 매크로
`bdestruct`로 묶어 이 파일 안에서만 쓰자. 사용법만 알면 되고 구현의 세세한 부분까지 이해할 필요는 없다. `bdestruct p`는
`p`인 경우와 `¬ p`인 경우로 나눈 뒤 각 경우에 새 가설을 넘겨 `simp`를 호출한다.
-/

local macro "bdestruct " p:term : tactic =>
  `(tactic| by_cases guard : $p <;> simp [guard])

/-!
이 전술을 쓰면 앞서 보았던 예제의 증명이 짧고 읽기 쉬워진다.
-/

theorem reflect_example2 (a : Nat) : (if a < 5 then a else 2) < 6 := by
  bdestruct (a < 5) <;> omega

/-!
Lean에는 이런 용도로 쓸 수 있는 내장 전술도 있다. `split`은 목표에서 `if`나 `match`를 스스로 찾아 가지마다 목표를
하나씩 만들고, 조건이나 그 부정을 가설로 넣어 준다. 조건을 직접 쓸 필요도 없다.
-/

example (a : Nat) : (if a < 5 then a else 2) < 6 := by
  split <;> omega

/-!
조건이 거짓인 경우에는 `¬ a < 5` 같은 가설이 생긴다. `omega`는 부정된 비교도 이해하므로 이를 `a ≥ 5`로 바꿀 필요는
없다.

### `maybe_swap` 증명 마무리하기

이제 `maybe_swap`의 멱등성을 증명할 수 있다. 가설 `h`와 `h'`이 불리언 등식이 아니라 명제 `a > b`와 `b > a`라는 점에
주목하자. 그래서 서로 모순인 경우를 `omega`가 처리할 수 있다.
-/

theorem maybe_swap_idempotent : ∀ l, maybe_swap (maybe_swap l) = maybe_swap l
  | [] => rfl
  | [_] => rfl
  | a :: b :: t => by
    by_cases h : a > b
    · by_cases h' : b > a
      · omega
      · simp [maybe_swap, h, h']
    · simp [maybe_swap, h]

/-!
비교를 사용하는 프로그램을 증명할 때는 불리언 연산자에 관한 정리를 일일이 적용하는 대신 `by_cases`나 `split` 다음에
`omega`를 사용하자.

## 순열

`maybe_swap`에는 또 다른 성질이 있다. 리스트에 원소를 추가하거나 제거하지 않고 순서만 바꾼다. 즉 출력은 입력의
순열이다. `al`의 원소를 재배열해 `bl`을 얻을 수 있으면 `al`을 `bl`의 순열이라고 한다. 같은 원소가 여러 번 등장하더라도
재배열 과정에서 그 개수를 바꿀 수는 없다.

Lean 라이브러리에는 순열을 귀납적으로 정의한 `List.Perm`이 있다. 암묵적 타입 매개변수를 생략하면 다음과 같다.

```
inductive List.Perm : List α → List α → Prop where
  | nil : [].Perm []
  | cons (x : α) : l₁.Perm l₂ → (x :: l₁).Perm (x :: l₂)
  | swap (x y : α) (l : List α) : (y :: x :: l).Perm (x :: y :: l)
  | trans : l₁.Perm l₂ → l₂.Perm l₃ → l₁.Perm l₃
```

Lean의 점 표기 덕분에 `List.Perm al bl`을 `al.Perm bl`이라고 쓸 수 있다. `open List`를 하면 라이브러리의 중위 표기
`al ~ bl`도 쓸 수 있다.
-/

#print List.Perm

/-!
“이게 정말 올바른 정의일까?”라는 의문이 들 수 있다. `List.Perm`은 탐색과 정렬 알고리즘의 명세에 사용되므로 이 질문은
중요하다. 명세가 틀렸다면 아무리 ‘정확성’을 증명해도 소용없다.

이 정의가 올바른 순열 명세라는 사실은 한눈에 보이지 않는다. 실제로 올바르기는 하다. 확신을 얻기 위해 순열이라면 마땅히
가져야 할 성질을 이 정의로 증명해 보자.

#### 연습문제: 별 2개, 표준 (Permutation_properties)

`List.Perm` 관계가 갖기를 바라는 성질을 몇 가지 떠올려 우리말로, 또는 Lean 표기를 섞어 비형식적으로 적어 보자. 다음 네
가지를 출발점으로 삼으면 된다.

  1. `al.Perm bl`이면 `al.length = bl.length`이다.
  2. `al.Perm bl`이면 `bl.Perm al`이다.
  3. `[1,1]`은 `[1,2]`의 순열이 아니다.
  4. `[1,2,3,4]`는 `[3,4,2,1]`의 순열이다.

할 일: 성질 세 가지를 더 찾아 아래에 적자.
-/

-- 여기에 작성한다.

/-!
이제 Lean 라이브러리에 들어 있는 순열 관련 정리들을 살펴보자. 이름이 대부분 `List.Perm.`이나 `List.perm_`으로
시작한다. 에디터에서 `#check List.Perm.`까지 입력하면 자동 완성 목록에 후보가 나온다. 죽 훑어보자! 몇 가지를 예로 들면
다음과 같다.
-/

#check List.Perm.swap
#check List.Perm.append
#check List.Perm.symm

/-!
위에 적은 성질 중 Lean 라이브러리 개발자들이 이미 정리로 증명한 것은 무엇인가? 여기에 답을 적자.
-/

-- 여기에 작성한다.

-- 다음 줄은 그대로 둔다.
def manual_grade_for_Permutation_properties : Option (Nat × String) := none

/-!
라이브러리의 순열 정리를 이용해 다음 정리 `butterfly`를 증명해 보자. 원소 하나하나가 아니라 큰 덩어리를 옮기는 것이
계획이다.

  - 양변에서 `[u,t,t,e,r]`와 `[f,l]`을 각각 하나로 묶는다. `change` 전술은 목표를 정의상 같은 다른 목표로 바꾼다.
    여기서는 계산하면 같은 항이 된다는 뜻이다.
  - 이 리스트들의 원소가 무엇인지는 알 필요가 없다. `generalize [u,t,t,e,r] = utter`를 쓰면 개별 원소는 잊고 리스트
    전체를 `utter`라는 변수로 기억한다.
  - 양변에서 `fl`을 소거한다. 그러려면 각 리스트의 맨 앞으로 옮겨야 한다. 오른쪽에서는 `++`의 결합법칙만으로
    가능하다. 왼쪽에서는 결합법칙만으로 부족하고 순열의 성질을 활용해야 한다. `List.Perm.trans`로 중간 리스트를 거치되
    그 리스트를 `(l₂ := ...)`로 지정하고, `List.perm_append_comm`으로 두 리스트의 자리를 바꾼다. 그러면
    `List.Perm.append_left`로 `fl`을 소거할 수 있다.
  - 같은 방법으로 `utter`를 소거한다. 마지막에는 `y`와 `b`만 남는다.
-/

theorem butterfly (b u t e r f l y : Nat) :
    ([b,u,t,t,e,r] ++ [f,l,y]).Perm ([f,l,u,t,t,e,r] ++ [b,y]) := by
  change ([b] ++ [u,t,t,e,r] ++ ([f,l] ++ [y])).Perm ([f,l] ++ [u,t,t,e,r] ++ [b,y])
  generalize [u,t,t,e,r] = utter
  generalize [f,l] = fl
  -- 오른쪽에서 `fl`을 맨 앞으로 옮긴다.
  rw [List.append_assoc fl]
  -- 왼쪽에서도 옮긴다.
  apply List.Perm.trans (l₂ := fl ++ [y] ++ ([b] ++ utter))
  · exact List.perm_append_comm
  · -- `fl`을 소거한다.
    rw [List.append_assoc]
    apply List.Perm.append_left
    -- `utter`를 맨 앞으로 옮겨 소거한다.
    apply List.Perm.trans (l₂ := utter ++ ([y] ++ [b]))
    · rw [← List.append_assoc]
      exact List.perm_append_comm
    · apply List.Perm.append_left
      -- `y`와 `b`만 남았다.
      apply List.Perm.swap

/-!
이 예는 cons `::`와 이어 붙이기 `++`가 들어간 순열을 증명하는 일반적인 방법을 보여 준다.

  - 양변에 공통으로 나타나는 부분을 찾는다.
  - `List.perm_append_comm`, `List.Perm.swap` 같은 보조정리로 공통 부분을 양쪽 리스트의 맨 앞으로 옮긴다. 여러 단계를
    연결할 때는 `List.Perm.trans`를 활용한다.
  - `List.Perm.append_left`로 앞에 붙은 공통 리스트를 소거한다. 원소 하나만 소거하려면 `List.Perm.cons`를 써도 된다.

#### 연습문제: 별 3개, 표준 (permut_example)

라이브러리의 순열 규칙을 사용해 다음 정리를 증명하자. `#check` 명령들이 쓸 만한 보조정리를 알려 준다. 전부 사용할 필요는
없고, 어떤 보조정리가 유용한지는 증명 방법에 따라 달라진다. 필요하면 `exact?`나 자동 완성으로 더 찾아보자.
-/

#check List.Perm.cons
#check List.Perm.trans
#check List.Perm.refl
#check List.perm_append_comm
#check List.append_assoc
#check List.append_nil
#check List.cons_append

theorem permut_example (a b : List Nat) :
    (5 :: 6 :: a ++ b).Perm ((5 :: b) ++ (6 :: a ++ [])) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (not_a_permutation)

`[1,1]`이 `[1,2]`의 순열이 아님을 증명하자. `#check` 명령들에 힌트가 있다. 수로 이루어진 구체적인 두 리스트가 서로
순열인지는 Lean이 계산으로 판정할 수도 있다. 하지만 여기서는 변수가 든 리스트에도 통하는 보조정리를 써서 증명하자.
-/

#check List.perm_cons
#check List.perm_singleton

theorem not_a_permutation : ¬ ([1,1] : List Nat).Perm [1,2] := by sorry

/-!
### `maybe_swap`의 정확성

이제 `maybe_swap`의 결과가 입력의 순열임을 증명할 수 있다. 이 함수는 원소의 순서만 바꾸고 원소를 추가하거나 제거하지
않는다. 첫 번째 `split`은 `maybe_swap`에 있는 `match`의 두 가지를 나누고, 두 번째 `split`은 `if`의 가지를 나눈다.
-/

theorem maybe_swap_perm (l : List Nat) : l.Perm (maybe_swap l) := by
  unfold maybe_swap
  split
  · split
    · apply List.Perm.swap
    · apply List.Perm.refl
  · apply List.Perm.refl

/-!
또한 `maybe_swap`이 순서를 바꾼 결과에서 첫 원소가 두 번째 원소보다 작거나 같다는 것도 증명할 수 있다.
-/

def first_le_second : List Nat → Prop
  | a :: b :: _ => a ≤ b
  | _ => True

theorem maybe_swap_correct (l : List Nat) :
    l.Perm (maybe_swap l) ∧ first_le_second (maybe_swap l) := by
  constructor
  · exact maybe_swap_perm l
  · match l with
    | [] | [_] => trivial
    | a :: b :: t =>
      simp only [maybe_swap]
      split <;> simp only [first_le_second] <;> omega

/-!
## `cases`로 하는 역전

가설 `h`가 귀납적으로 정의한 명제에 속하면 Lean의 `cases h` 전술은 거기에서 얻을 수 있는 정보를 모두 끌어낸다. `h`를
만들 수 있었던 생성자마다 목표를 하나씩 만들고, 그럴 수 없었던 생성자는 제외한다. 이때 `h`는 생성자의 인수들로
대체되므로 따로 지울 필요가 없고, 그 과정에서 생기는 변수 사이의 등식도 대입된다.

다른 이유로 등식이 문맥에 남아 있을 때도 있다. `subst_vars` 전술은 `x`가 변수일 때 `x = e`나 `e = x` 꼴의 등식을 모두
대입한다. 이 파일 안에서만 쓰는 매크로 `vfa_inv`는 이 둘을 묶은 것이다.
-/

local macro "vfa_inv " h:Lean.Parser.Tactic.elimTarget : tactic =>
  `(tactic| cases $h <;> subst_vars)

example (x : Nat) (h : (some x : Option Nat) = none) : False := by
  vfa_inv h

example (a b c d : Nat) (h : (a, b) = (c, d)) : a = c ∧ b = d := by
  vfa_inv h
  exact ⟨rfl, rfl⟩

/-!
#### 연습문제: 별 3개, 표준 (Forall_perm)

리스트의 모든 원소가 `f`를 만족한다는 것은 `∀ a ∈ al, f a`로 쓴다. `Logic`에서 정의한 명제 `All`과 같은 역할을 한다. 이
보조정리를 귀납법으로 증명하자. `al`, `bl`, `h : al.Perm bl` 중 무엇에 귀납법을 적용할지는 직접 결정해야 한다. 가설
`ha`는 귀납적으로 정의한 명제가 아니라 함의이므로 여기에는 귀납법을 쓸 수 없다. `x :: l` 꼴의 리스트에서 이 명제가 어떻게
풀리는지는 아래의 라이브러리 정리가 알려 준다.
-/

#check @List.forall_mem_cons

theorem Forall_perm (f : α → Prop) (al bl : List α) (h : al.Perm bl)
    (ha : ∀ a ∈ al, f a) : ∀ b ∈ bl, f b := by sorry

/-!
## 비교와 순열 돌아보기

정렬과 탐색 알고리즘의 정확성을 증명할 때는 이 장의 도구로 비교와 순열을 다룬다. `maybe_swap`은 아주 작은 정렬
프로그램이다. 다음 몇 장에서는 `maybe_swap_correct`의 증명 방식을 더 큰 예제에 적용한다.
-/

end VFA.Perm
