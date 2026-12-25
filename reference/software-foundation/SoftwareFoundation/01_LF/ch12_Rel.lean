import Std

/-!
# 관계의 성질
-/

namespace LF.Rel

/-!
이 짧은 선택 장에서는 Lean으로 이항 관계의 기본 개념을 정의하고 몇 가지 정리를 증명한다. 핵심 정의는 실제로 사용하는
_Programming Language Foundations_의 `Smallstep` 장에서도 다시 소개하므로 이미 익숙한 독자는 훑어보거나 건너뛰어도 좋다.
한편 관계는 Lean의 기본적인 추론 기법을 익히기에도 좋은 연습 소재다. 연습을 원한다면 `IndProp` 직후에 이 장을 읽어 보자.
-/

/-!
## 관계

타입 `α` 위의 이항 관계는 `α`의 원소 두 개를 매개변수로 받는 명제족이다. 다시 말해 `α`의 원소 쌍에 대한 명제다.
-/

abbrev Rel (α : Type u) := α → α → Prop

/-!
Lean 라이브러리는 이 타입에 따로 이름을 붙이지 않고 관계가 필요한 곳마다 `α → α → Prop`이라고 쓴다. `Rel`은 `abbrev`로
정의했으므로 Lean이 언제든 펼쳐 볼 수 있고, `Rel α`와 `α → α → Prop`은 서로 바꾸어 쓸 수 있다.

앞으로 ‘관계’는 항상 한 타입 위의 이항 관계, 곧 그 타입과 자기 자신 사이의 관계를 뜻한다. 반면 보통의 수학 용어에서 ‘관계’는
이 특수한 개념을 가리킬 때도 있고, 서로 다를 수도 있는 임의 개수의 집합 사이의 관계를 가리킬 때도 있다. 어느 뜻인지는 문맥으로
구분할 수 있다.

`Nat` 위의 관계로 ‘작거나 같다’를 뜻하는 `Nat.le`가 있다. 보통 `n₁ ≤ n₂`라고 쓴다.
-/

#print Nat.le
-- ==> protected inductive Nat.le : Nat → Nat → Prop
--     number of parameters: 1
--     constructors:
--     Nat.le.refl : ∀ {n : Nat}, n.le n
--     Nat.le.step : ∀ {n m : Nat}, n.le m → n.le m.succ

#check (Nat.le : Nat → Nat → Prop)
#check (Nat.le : Rel Nat)

/-!
라이브러리에서 이 정의는 `inductive Nat.le : Nat → Nat → Prop`이 아니라 `inductive Nat.le (n : Nat) : Nat → Prop`으로 시작한다.
첫 번째 `Nat`을 콜론 왼쪽에 놓으면 매개변수가 되어 정의 전체에서 고정되고, `≤`에 관한 증명에 쓸 귀납 원리도 더 간단해진다.
오른쪽에 두더라도 Lean이 스스로 이를 알아낸다. 둘의 차이는 `IndPrinciples` 장에서 살펴본다.

`a ≤ b`는 여러 타입에 두루 쓰는 표기다. 그래서 관계 자체를 가리킬 때는 `fun a b : Nat => a ≤ b`라는 함수로 쓴다.
-/

example : (fun a b : Nat => a ≤ b) = Nat.le := rfl

/-!
## 기본 성질

학부 이산수학에서 배우듯 관계에는 살펴볼 내용이 많다. 반사성이나 추이성 같은 성질로 관계를 분류할 수 있고, 특정 부류의 관계
전체에 대해 정리를 증명할 수 있으며, 한 관계에서 다른 관계를 만들 수도 있다. 몇 가지 예를 보자.

### 부분 함수

타입 `α` 위의 관계 `r`에서 각 `x`에 대해 `r x y`를 만족하는 `y`가 많아야 하나라면 `r`을 부분 함수라고 한다. 즉 `r x y`와 `r x z`가
모두 성립하면 `y = z`이다.
-/

def PartialFunction (r : Rel α) := ∀ {x y z}, r x y → r x z → y = z

/-!
예를 들어 `NextNat` 관계는 부분 함수다.
-/

inductive NextNat : Rel Nat where
  | nn (n : Nat) : NextNat n (n+1)

#check (NextNat : Rel Nat)

/-!
아래 증명에서 목표는 `PartialFunction NextNat`으로 표시되지만, `intro`는 정의를 펼쳐 그 안의 변수 `x y z`를 찾아 도입한다. 펼친
목표를 직접 보려면 맨 앞에 `unfold PartialFunction`을 넣는다. 그다음 `cases h`를 적용하면 `y`가 `x + 1`인 경우만 남고, `cases k`는
`z`에 대해 같은 일을 한다.
-/

theorem next_nat_partial_function : PartialFunction NextNat := by
  intro x y z h k
  cases h
  cases k
  rfl

/-!
반면 자연수의 `≤` 관계는 부분 함수가 아니다. 귀류법으로 `≤`가 부분 함수라고 가정해 보자. `0 ≤ 0`과 `0 ≤ 1`이 모두 성립하므로
`0 = 1`이어야 한다. 모순이므로 가정이 틀렸다.
-/

theorem le_not_a_partial_function : ¬ PartialFunction (fun a b : Nat => a ≤ b) := by
  intro h
  have he : 0 = 1 := h (Nat.le_refl 0) (Nat.zero_le 1)
  contradiction

/-!
#### 연습문제: 별 2개, 표준, 선택 (total_relation_not_partial_function)

`IndProp`의 연습문제에서 정의한 `TotalRelation`이 부분 함수가 아님을 보인다.

이 파일만 따로 확인할 수 있도록 `IndProp`에서 작성한 `TotalRelation` 정의를 여기에 복사해 아래의 `def`와 바꾼다.
-/

def TotalRelation : Rel Nat := by sorry

theorem total_relation_not_partial_function : ¬ PartialFunction TotalRelation := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (empty_relation_partial_function)

`IndProp`의 연습문제에서 정의한 `EmptyRelation`이 부분 함수임을 보인다.

이 파일만 따로 확인할 수 있도록 `IndProp`에서 작성한 `EmptyRelation` 정의를 여기에 복사해 아래의 `def`와 바꾼다.
-/

def EmptyRelation : Rel Nat := by sorry

theorem empty_relation_partial_function : PartialFunction EmptyRelation := by sorry

/-!
### 반사 관계

타입 `α`의 모든 원소가 자기 자신과 관계를 맺으면 그 관계를 반사적이라고 한다.
-/

def Reflexive (r : Rel α) := ∀ x, r x x

theorem le_reflexive : Reflexive (fun a b : Nat => a ≤ b) := by
  intro n
  exact Nat.le.refl

/-!
### 추이 관계

`r x y`와 `r y z`가 성립할 때마다 `r x z`도 성립하면 관계 `r`을 추이적이라고 한다.
-/

def Transitive (r : Rel α) := ∀ {x y z}, r x y → r y z → r x z

/-!
`≤`가 추이적이라는 증명은 이미 라이브러리에 `Nat.le_trans`라는 이름으로 있다. 직접 증명하려면 `m ≤ o`의 증거에 대한 귀납법을
쓴다.
-/

theorem le_trans : Transitive (fun a b : Nat => a ≤ b) := by
  intro n m o hnm hmo
  induction hmo with
  | refl => exact hnm
  | step _ ih => exact Nat.le.step ih

/-!
`Nat`에서 `n < m`은 `n + 1 ≤ m`으로 정의되어 있다. 그래서 `≤`의 추이성을 이용해 `<`의 추이성도 보일 수 있다. 가정 `hnm : n < m`은
`n + 1 ≤ m`의 증명이 필요한 자리에 그대로 쓸 수 있다.
-/

theorem lt_trans : Transitive (fun a b : Nat => a < b) := by
  intro n m o hnm hmo
  have h : n + 1 ≤ m + 1 := Nat.le.step hnm
  exact le_trans h hmo

/-!
#### 연습문제: 별 2개, 표준, 선택 (le_trans_hard_way)

`le_trans`를 사용하지 않고도 귀납법으로 `lt_trans`를 증명할 수 있다. 과정이 조금 길지만 `y`가 `z`보다 작다는 증거에 대한
귀납법으로 직접 증명해 본다. 아래 증명은 `omega`에 모든 일을 맡긴다. 이를 `induction hyz with`로 시작하는 증명으로 바꾼다.
`le_trans`에서처럼 경우는 `refl`과 `step` 두 가지다.
-/

theorem lt_trans' : Transitive (fun a b : Nat => a < b) := by
  intro x y z hxy hyz
  omega

/-!
#### 연습문제: 별 2개, 표준, 선택 (lt_trans'')

아래에서 쓴 라이브러리 보조정리 대신, 이번에는 세 번째 수 `z`에 대한 귀납법으로 같은 내용을 다시 증명한다.
-/

theorem lt_trans'' : Transitive (fun a b : Nat => a < b) := Nat.lt_trans

/-!
`≤`의 추이성을 사용하면 뒤에서 필요한 몇 가지 사실을 증명할 수 있다. 아래의 반대칭성 증명에도 이 사실들을 쓴다.
-/

theorem le_Sn_le (n m : Nat) (h : n+1 ≤ m) : n ≤ m := Nat.le_trans (Nat.le_succ n) h

/-!
#### 연습문제: 별 1개, 표준, 선택 (le_S_n)
-/

theorem le_S_n (n m : Nat) : n+1 ≤ m+1 → n ≤ m := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (le_Sn_n_inf)

다음 정리를 비형식적으로 증명한다.

정리: 모든 `n`에 대해 `¬ (n + 1 ≤ n)`이다.

아래 선택 연습문제에서 같은 내용을 형식적으로도 증명한다. 먼저 형식적 증명을 작성하지 않은 상태에서 비형식적 증명을 써 본다.

증명:
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 1개, 표준, 선택 (le_Sn_n)
-/

theorem le_Sn_n (n : Nat) : ¬ n+1 ≤ n := by sorry

/-!
뒤의 장에 주로 필요한 개념은 반사성과 추이성이다. Lean에서 관계를 다루는 연습을 조금 더 하기 위해 자주 쓰는 다른 성질도
살펴보자.

### 대칭 관계와 반대칭 관계

`r x y`가 성립하면 `r y x`도 성립할 때 관계 `r`을 대칭적이라고 한다.
-/

def Symmetric (r : Rel α) := ∀ {x y}, r x y → r y x

/-!
#### 연습문제: 별 2개, 표준, 선택 (le_not_symmetric)
-/

theorem le_not_symmetric : ¬ Symmetric (fun a b : Nat => a ≤ b) := by sorry

/-!
`r x y`와 `r y x`가 모두 성립하면 `x = y`일 때 관계 `r`을 반대칭적이라고 한다. 즉 `r`을 양방향으로 오갈 수 있는 경우는 두 원소가
같은 자명한 경우뿐이다.
-/

def Antisymmetric (r : Rel α) := ∀ {x y}, r x y → r y x → x = y

/-!
#### 연습문제: 별 2개, 표준, 선택 (le_antisymmetric)
-/

theorem le_antisymmetric : Antisymmetric (fun a b : Nat => a ≤ b) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (le_step)

아래 증명은 `omega`를 쓴다. 연습 삼아 앞에서 증명한 `≤`에 관한 보조정리만 사용하는 증명으로 바꾸어 본다.
-/

theorem le_step (n m p : Nat) : n < m → m ≤ p+1 → n ≤ p := by omega

/-!
### 동치 관계

반사성, 대칭성, 추이성을 모두 갖춘 관계를 동치 관계라고 한다.
-/

def Equivalence (r : Rel α) := Reflexive r ∧ Symmetric r ∧ Transitive r

/-!
Lean 라이브러리에도 `Equivalence`가 있다. 같은 내용을 담은 세 필드 `refl`, `symm`, `trans`로 이루어진 구조체다. 지금은 이름 공간
`LF.Rel` 안이므로 `Equivalence`라고만 쓰면 방금 정의한 것을 가리킨다. 라이브러리의 정의는 `_root_.Equivalence`로 쓴다.
-/

example (r : Rel α) (h : Equivalence r) : _root_.Equivalence r := ⟨h.1, h.2.1, h.2.2⟩

/-!
### 부분 순서와 준순서

반사성, 반대칭성, 추이성을 모두 갖춘 관계를 부분 순서라고 한다. 여기서는 간단히 `Order`라고 부른다.
-/

def Order (r : Rel α) := Reflexive r ∧ Antisymmetric r ∧ Transitive r

/-!
준순서(preorder)는 부분 순서와 비슷하지만 반대칭성을 요구하지 않는다.
-/

def Preorder (r : Rel α) := Reflexive r ∧ Transitive r

/-!
`Order`는 세 성질의 논리곱이므로 증명 세 개를 묶은 튜플로 증명할 수 있다.
-/

theorem le_order : Order (fun a b : Nat => a ≤ b) := ⟨le_reflexive, le_antisymmetric, le_trans⟩

/-!
## 반사 추이 폐쇄

관계 `r`의 반사 추이 폐쇄는 `r`을 포함하면서 반사성과 추이성을 모두 갖는 가장 작은 관계다. 각 요구 사항마다 생성자를 하나씩 두면
다음과 같이 형식화할 수 있다.
-/

inductive Closure (r : Rel α) : Rel α where
  | step : r x y → Closure r x y
  | refl (x : α) : Closure r x x
  | trans : Closure r x y → Closure r y z → Closure r x z

/-!
예를 들어 `NextNat` 관계의 반사 추이 폐쇄는 `≤` 관계와 일치한다.
-/

theorem next_nat_closure_is_le (n m : Nat) : n ≤ m ↔ Closure NextNat n m := by
  constructor
  · intro h
    induction h with
    | refl => exact .refl _
    | step h ih => exact .trans ih (.step (.nn _))
  · intro h
    induction h with
    | step h => cases h; exact Nat.le_succ _
    | refl => exact Nat.le_refl _
    | trans _ _ ih₁ ih₂ => exact Nat.le_trans ih₁ ih₂

/-!
위 정의는 자연스럽다. `r`을 포함하며 반사성과 추이성 규칙에 대해 닫혀 있는 가장 작은 관계가 `r`의 반사 추이 폐쇄임을 명시하기
때문이다. 그러나 증명에는 그리 편리하지 않다. `trans` 규칙에서 중간점을 선택하는 데 ‘비결정성’이 있어서 귀납 증명이 까다로워질 수
있다. 다음 정의가 증명할 때 더 유용하다.
-/

inductive Steps (r : Rel α) : Rel α where
  | refl (x : α) : Steps r x x
  | cons : r x y → Steps r y z → Steps r x z

/-!
새 정의에서는 `Closure.step`과 `Closure.trans` 규칙을 `cons` 규칙 하나로 묶었다. 이 규칙의 왼쪽 전제는 `r`을 단 한 번 적용한 것이므로
훨씬 간단한 귀납 원리를 얻는다.

다음으로 넘어가기 전에 두 정의가 정말 같은 관계를 나타내는지 확인하자.

먼저 `Steps`에는 없는 `Closure`의 두 생성자를 `Steps`로도 흉내 낼 수 있다는 보조정리 두 개를 증명한다.
-/

theorem rsc_R {r : Rel α} {x y} (h : r x y) : Steps r x y := .cons h (.refl _)

/-!
#### 연습문제: 별 2개, 표준, 선택 (rsc_trans)
-/

theorem rsc_trans {r : Rel α} {x y z} (h : Steps r x y) (k : Steps r y z) : Steps r x z := by
  induction h with
  | refl => exact k
  | cons h _ ih => exact .cons h (ih k)

/-!
그런 다음 이 사실들로 두 반사 추이 폐쇄 정의가 실제로 같은 관계를 정의한다는 것을 증명한다.

#### 연습문제: 별 3개, 표준, 선택 (rtc_rsc_coincide)
-/

theorem rtc_rsc_coincide {r : Rel α} {x y} : Closure r x y ↔ Steps r x y := by sorry

end LF.Rel
