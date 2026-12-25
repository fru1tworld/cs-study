import Std

/-!
# IndProp: 귀납적으로 정의한 명제
-/

namespace LF.IndProp

/-!
## 귀납적으로 정의한 명제

`Logic` 장에서는 논리곱, 논리합, 존재 한정 등 명제를 작성하는 여러 방법을 살펴봤다.

이 장에서는 여기에 귀납적으로 정의한 명제라는 도구를 더한다.

몇 가지 예부터 보자.

### 예: 콜라츠 추측

콜라츠 추측은 정수론의 유명한 미해결 문제다.

추측 자체는 간단하다. 먼저 수에 대한 함수 `csf`를 다음과 같이 정의한다. 이름 `csf`는 ‘콜라츠 한 단계
함수’(Collatz step function)를 뜻한다.
-/

def div2 : Nat → Nat
  | 0 | 1 => 0
  | n+2 => div2 n + 1
def csf (n : Nat) := if n % 2 = 0 then div2 n else 3*n+1

/-!
주어진 시작값에 `csf`를 반복해서 적용해 보자. 예를 들어 `csf 12`는 `6`이고 `csf 6`은 `3`이다. 같은
과정을 계속하면 수열 `12, 6, 3, 10, 5, 16, 8, 4, 2, 1`을 얻는다.
-/

example : csf 12 = 6 := rfl
example : csf 6 = 3 := rfl
example : csf 3 = 10 := rfl

/-!
`19`에서 시작하면 조금 더 긴 수열
`19, 58, 29, 88, 44, 22, 11, 34, 17, 52, 26, 13, 40, 20, 10, 5, 16, 8, 4, 2, 1`을 얻는다.

두 수열 모두 결국 `1`에 도달한다. 콜라츠의 질문은 이것이다. 어떤 양의 자연수에서 시작하든 수열이
결국 `1`에 도달할까?

이 질문을 Lean에서 형식화하려면 수열이 `1`에 도달할 때까지 걸리는 단계 수를 계산하는 재귀 함수부터
정의해 볼 수 있다.

```
def reaches1_in (n : Nat) : Nat :=
  if n = 1 then 0 else 1 + reaches1_in (csf n)
-- error: fail to show termination for reaches1_in
-- ...
-- ⊢ csf n < n
```

일반적인 프로그래밍 언어라면 이 정의를 작성할 수 있다. 하지만 Lean의 종료 검사기는 이를 거부한다.
재귀 호출의 인수 `csf n`이 `n`보다 작다는 것이 자명하지 않기 때문이다. 메시지의 마지막 줄이 Lean이
증명하려다 실패한 사실이다.

이 제약에는 이유가 있다. 논리적 일관성을 보장하려면, 증명에서 다룰 Lean 함수는 정의역의 모든 입력에
대해 결과를 내는 전함수여야 한다.

`partial def reaches1_in ...`이라고 쓰면 정의 자체는 받아들여지고 `#eval reaches1_in 12`는 `9`를
출력한다. 하지만 논리에서 `partial` 함수는 속을 볼 수 없는 상자다. 증명에서 정의 등식을 쓸 수
없으므로 `reaches1_in 1 = 0`조차 증명하지 못한다. 그래서 추측을 서술하는 데는 도움이 되지 않는다.

종료 검사기를 더 영리하게 만든다고 해결될 문제도 아니다. 이 함수가 양의 자연수 전체에서 종료하는지
판정하는 일은 콜라츠 추측을 해결하는 것과 같기 때문이다.

다른 방법으로 “콜라츠 수열이 결국 `1`에 도달한다”라는 조건을 `Nat → Prop` 타입의 재귀적 성질로
나타내 볼 수도 있다.

```
def CollatzRec (n : Nat) : Prop :=
  match n with
  | 0 => False
  | 1 => True
  | n => if n % 2 = 0 then CollatzRec (div2 n) else CollatzRec (3*n+1)
-- error: fail to show termination for CollatzRec
```

이 재귀 함수도 종료 검사기가 거부한다. `div2 n`이 `n`보다 작다는 사실은 조건에 따라 Lean에 증명해
보일 수 있지만, `3*n+1`이 `n`보다 작다는 사실은 증명할 수 없다.

다행히 다른 방법이 있다. “콜라츠 수열이 결국 `1`에 도달한다”를 수에 대한 귀납적 성질로 표현하는
것이다. 직관적으로 이 성질은 다음 규칙들로 정의한다.

```
                  ----------------- (one)
                  CollatzHoldsFor 1

      n % 2 = 0      CollatzHoldsFor (div2 n)
      --------------------------------------- (even)
                 CollatzHoldsFor n

      n % 2 ≠ 0      CollatzHoldsFor (3*n+1)
      -------------------------------------- (odd)
                 CollatzHoldsFor n
```

수 `n`에서 시작한 콜라츠 수열이 결국 1에 도달한다는 사실은 세 가지 방법으로 증명할 수 있다.

  - `n`이 1이다.
  - `n`이 짝수이고 `div2 n`에서 시작하면 결국 1에 도달한다.
  - `n`이 홀수이고 `3*n+1`에서 시작하면 결국 1에 도달한다.

이 규칙들로 유한한 유도를 구성하면 어떤 수가 1에 도달함을 증명할 수 있다. 예를 들어 다음은 12에서
시작해 1에 도달한다는 증명이다. 각 단계의 짝수·홀수 전제는 생략했다.

```
                    ------------------ (one)
                    CollatzHoldsFor 1
                    ------------------ (even)
                    CollatzHoldsFor 2
                    ------------------ (even)
                    CollatzHoldsFor 4
                    ------------------ (even)
                    CollatzHoldsFor 8
                    ------------------ (even)
                    CollatzHoldsFor 16
                    ------------------ (odd)
                    CollatzHoldsFor 5
                    ------------------ (even)
                    CollatzHoldsFor 10
                    ------------------ (odd)
                    CollatzHoldsFor 3
                    ------------------ (even)
                    CollatzHoldsFor 6
                    ------------------ (even)
                    CollatzHoldsFor 12
```

Lean에서는 `CollatzHoldsFor`를 다음과 같이 귀납적으로 정의한다.
-/

inductive CollatzHoldsFor : Nat → Prop where
  | one : CollatzHoldsFor 1
  | even : n % 2 = 0 → CollatzHoldsFor (div2 n) → CollatzHoldsFor n
  | odd : n % 2 ≠ 0 → CollatzHoldsFor (3*n+1) → CollatzHoldsFor n

/-!
Lean의 `inductive`를 이용해 어떤 수에서 콜라츠 수열이 1에 도달한다는 성질을 세 가지 규칙으로
정의했다. (1) `1`에서는 성립한다. (2) `div2 n`에서 성립하고 `n`이 짝수이면 `n`에서도 성립한다. (3)
`3*n+1`에서 성립하고 `n`이 홀수이면 `n`에서도 성립한다. 이 Lean 정의는 앞서 비형식적으로 적은 세
규칙과 그대로 대응한다.

`even`과 `odd`에는 변수 `n`을 따로 선언하지 않았다. Lean은 묶이지 않은 변수를 발견하면 암묵적 인수로
만든다. 그래서 `even`의 전체 타입은 `∀ {n : Nat}, ...`으로 시작한다. 이 장에서는 이런 선언을 자주
생략한다.

이제 구체적인 수 하나에 대해 콜라츠 수열이 `1`에 도달함을 증명할 수 있다. 이 증명이 작동하는 원리는
이 장의 뒤에서 더 자세히 살펴본다.
-/

example : CollatzHoldsFor 12 := by
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.odd (by decide)
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.odd (by decide)
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  apply CollatzHoldsFor.even rfl
  exact .one

/-!
각 단계에서는 짝수인지 홀수인지에 관한 전제도 증명해야 한다. `12 % 2 = 0` 같은 등식은 계산만으로
성립하므로 `rfl`이면 충분하다. 부정이 붙은 `3 % 2 ≠ 0`은 `decide`가 계산해서 증명하게 한다.

콜라츠 추측은 모든 양의 수에서 시작한 수열이 결국 `1`에 도달한다는 명제다. 증명할 수는 없으므로
명제에 이름만 붙여 둔다.
-/

def collatz : Prop := ∀ n, n ≠ 0 → CollatzHoldsFor n

/-!
이 추측을 증명한다면 정수론자로서 앞날이 밝을 것이다! 다만 너무 오래 매달리지는 말자. 1937년부터
풀리지 않은 문제다.

### 예: 수의 크기를 비교하는 이항 관계

타입 `α` 위의 이항 관계는 Lean에서 `α → α → Prop` 타입을 갖는다. `α`의 원소 두 개를 매개변수로 받는
명제족, 곧 `α`의 원소 쌍에 대한 명제다.

`Nat`에서 익숙한 이항 관계로 ‘작거나 같다’를 뜻하는 `Le : Nat → Nat → Prop`이 있다. 이 관계는 다음
두 규칙으로 귀납적으로 정의할 수 있다.

```
                           ------ (refl)
                           Le n n

                           Le n m
                         ---------- (step)
                         Le n (m+1)
```

두 규칙을 풀어 읽으면 다음과 같다. 한 수가 다른 수보다 작거나 같음을 보이려면 두 수가 같음을 보이면
된다. 또는 두 번째 수가 `m+1` 꼴일 때 첫 번째 수가 `m`보다 작거나 같다는 증거를 주어도 된다.

이를 Lean의 귀납적 정의로 옮기면 다음과 같다.
-/

inductive Le : Nat → Nat → Prop where
  | refl (n : Nat) : Le n n
  | step : Le n m → Le n (m+1)
example : Le 3 5 := .step (.step (.refl 3))

/-!
이 정의는 `Basics`에서 작성한 불리언 함수 `leb`보다 조금 더 간단하고 간결하다. 예상대로 관계와
불리언 검사는 동치다. 뒤에서 연습문제로 확인한다.

Lean에 내장된 `Nat`의 `n ≤ m`도 같은 방식으로 정의되어 있다. 그 귀납 명제의 이름은 `Nat.le`다.
-/

#print Nat.le
-- ==> protected inductive Nat.le : Nat → Nat → Prop
--     number of parameters: 1
--     constructors:
--     Nat.le.refl : ∀ {n : Nat}, n.le n
--     Nat.le.step : ∀ {n m : Nat}, n.le m → n.le m.succ

example : 3 ≤ 5 := .step (.step .refl)

/-!
### 예: 추이 폐쇄

또 다른 예로 관계 `R`의 추이 폐쇄는 `R`을 포함하면서 추이성을 갖는 가장 작은 관계다. 다음 두
규칙으로 정의할 수 있다.

```
                     R x y
                --------------- (single)
                ClosTrans R x y

       ClosTrans R x y    ClosTrans R y z
       ---------------------------------- (trans)
                ClosTrans R x z
```

Lean으로 쓰면 다음과 같다.
-/

inductive ClosTrans (R : α → α → Prop) : α → α → Prop where
  | single : R x y → ClosTrans R x y
  | trans : ClosTrans R x y → ClosTrans R y z → ClosTrans R x z

/-!
예를 들어 몇 사람 사이에 ‘…의 부모다’라는 관계를 정의한다고 하자.
-/

inductive Person where | sage | cleo | ridley | moss
inductive ParentOf : Person → Person → Prop where
  | sc : ParentOf .sage .cleo
  | sr : ParentOf .sage .ridley
  | cm : ParentOf .cleo .moss

/-!
이 예에서 `sage`는 `cleo`와 `ridley`의 부모이고 `cleo`는 `moss`의 부모다.

`ParentOf` 자체에는 추이성이 없지만, 그 추이 폐쇄로 ‘…의 조상이다’라는 관계를 정의할 수 있다.
-/

abbrev AncestorOf := ClosTrans ParentOf

/-!
다음은 Sage가 Moss의 조상임을 보이는 유도다.

```
 --------------------(sc)           --------------------(cm)
 ParentOf .sage .cleo               ParentOf .cleo .moss
----------------------(single)     ----------------------(single)
AncestorOf .sage .cleo             AncestorOf .cleo .moss
---------------------------------------------------------(trans)
                 AncestorOf .sage .moss
```
-/

example : AncestorOf .sage .moss := by
  apply ClosTrans.trans (y := .cleo)
  · apply ClosTrans.single
    apply ParentOf.sc
  · apply ClosTrans.single
    apply ParentOf.cm

/-!
목표에는 중간 사람 `y`가 나타나지 않으므로 직접 지정해야 한다. `(y := .cleo)`는 암묵적 인수의 이름을
써서 값을 정한다. 증명 전체를 항으로 쓰면 Lean이 증거에서 `y`를 알아낸다.
-/

example : AncestorOf .sage .moss := .trans (.single .sc) (.single .cm)

/-!
관계 R을 판정할 수 있어도 그 추이 폐쇄까지 판정할 수 있다는 보장은 없다. 아래의 `cms`가 한 예다.
따라서 일반적으로 추이 폐쇄를 불리언 함수로 정의하기는 어렵다. Lean에서는 이를 귀납적 관계로 정의할
수 있다.

일반적으로 이항 관계의 추이 폐쇄는 일차 논리로 표현할 수 없다. Lean의 논리는 표현력이 훨씬 강해 이런
귀납적 관계도 쉽게 정의할 수 있다.

### 예: 반사 추이 폐쇄

관계 `R`의 반사 추이 폐쇄는 `R`을 포함하면서 반사성과 추이성을 갖는 가장 작은 관계다. `ClosTrans`에
반사성 규칙을 더한 다음 세 규칙으로 정의한다.

```
                ------------------- (refl)
                ClosReflTrans R x x

                       R x y
                ------------------- (single)
                ClosReflTrans R x y

     ClosReflTrans R x y    ClosReflTrans R y z
     ------------------------------------------ (trans)
                ClosReflTrans R x z
```
-/

inductive ClosReflTrans (R : α → α → Prop) : α → α → Prop where
  | refl (x) : ClosReflTrans R x x
  | single : R x y → ClosReflTrans R x y
  | trans : ClosReflTrans R x y → ClosReflTrans R y z → ClosReflTrans R x z

/-!
이 관계를 쓰면 콜라츠 추측을 동치인 다른 방식으로 정의할 수 있다. 먼저 콜라츠 한 단계 함수 `csf`에
대응하는 이항 관계를 정의한다.
-/

def cs (n m : Nat) := csf n = m

/-!
이 한 단계 관계에 반사 추이 폐쇄를 취하면 콜라츠 여러 단계 관계 `cms`를 얻는다. 수 `n`에 콜라츠
단계를 0번 이상 적용해 다른 수 `m`에 도달할 수 있음을 나타낸다.
-/

abbrev cms := ClosReflTrans cs

def collatz' : Prop := ∀ n, n ≠ 0 → cms n 1

/-!
`ClosReflTrans`로 정의한 `cms`에서는 `CollatzHoldsFor`를 직접 정의했을 때처럼 일렬로 이어지는 유도
외에도 다음과 같은 유도를 구성할 수 있다.

```
csf 16 = 8        csf 8 = 4        csf 4 = 2        csf 2 = 1
----------(single) --------(single) --------(single) --------(single)
cms 16 8          cms 8 4          cms 4 2          cms 2 1
-------------------------(trans)   ----------------------(trans)
        cms 16 4                           cms 4 1
        ------------------------------------------(trans)
                         cms 16 1
```
-/

example : cms 16 1 := by
  apply ClosReflTrans.trans (y := 4)
  · apply ClosReflTrans.trans (y := 8)
    · exact .single rfl
    · exact .single rfl
  · apply ClosReflTrans.trans (y := 2)
    · exact .single rfl
    · exact .single rfl

/-!
#### 연습문제: 별 1개, 표준, 선택 (clos_refl_trans_sym)

반사성, 대칭성, 추이성을 모두 갖는 폐쇄를 정의하려면 위의 `ClosReflTrans`를 어떻게 바꾸면 될까?
-/

-- 여기에 작성한다.

/-!
### 예: 순열

수학에서 익숙한 순열도 귀납적 관계로 간결하게 표현할 수 있다. 여기서는 간단히 원소가 정확히 세 개인
리스트의 순열만 살펴보자.

이런 순열은 다음 규칙으로 정의할 수 있다.

```
               --------------------- (swap12)
               Perm3 [a,b,c] [b,a,c]

               --------------------- (swap23)
               Perm3 [a,b,c] [a,c,b]

            Perm3 l1 l2       Perm3 l2 l3
            ----------------------------- (trans)
                     Perm3 l1 l3
```

예를 들어 `Perm3 [1,2,3] [3,2,1]`은 다음과 같이 유도한다.

```
    ---------------------(swap12)  ---------------------(swap23)
    Perm3 [1,2,3] [2,1,3]          Perm3 [2,1,3] [2,3,1]
    ----------------------------------------------------(trans)  ---------------------(swap12)
        Perm3 [1,2,3] [2,3,1]                                    Perm3 [2,3,1] [3,2,1]
        ------------------------------------------------------------------------------(trans)
                              Perm3 [1,2,3] [3,2,1]
```

이 정의의 뜻은 다음과 같다.

  - `l1`의 첫 번째 원소와 두 번째 원소를 바꿔 `l2`를 얻을 수 있으면 `l2`는 `l1`의 순열이다.
  - `l1`의 두 번째 원소와 세 번째 원소를 바꿔 `l2`를 얻을 수 있으면 `l2`는 `l1`의 순열이다.
  - `l2`가 `l1`의 순열이고 `l3`가 `l2`의 순열이면 `l3`는 `l1`의 순열이다.

Lean에서 `Perm3`의 귀납적 정의는 다음과 같다.
-/

inductive Perm3 {α : Type} : List α → List α → Prop where
  | swap12 (a b c) : Perm3 [a,b,c] [b,a,c]
  | swap23 (a b c) : Perm3 [a,b,c] [a,c,b]
  | trans : Perm3 a b → Perm3 b c → Perm3 a c

/-!
#### 연습문제: 별 1개, 표준, 선택 (perm)

이 정의에 따르면 `[1,2,3]`은 자기 자신의 순열인가?
-/

-- 여기에 작성한다.

/-!
### 예: 다시 보는 짝수

지금까지 수 `n`이 짝수라는 명제를 두 가지 방식으로 표현했다.

  1. `Basics`의 재귀적인 불리언 함수 `even`을 써서 `even n = true`라고 한다.
  2. 존재 한정자를 써서 `∃ k, n = k + k`라고 한다.

세 번째 방법은 다음 두 규칙으로 짝수임을 입증할 수 있는 수를 짝수로 정의하는 것이다. 이 간단한 예를
장 전체에서 사용한다.

```
                          ---- (zero)
                          Ev 0

                          Ev n
                       ---------- (step)
                       Ev (n + 2)
```

이 규칙을 말로 풀면 다음과 같다.

  - 수 `0`은 짝수다.
  - `n`이 짝수이면 `n + 2`도 짝수다.

이미 잘 작동하는 정의를 두 개나 보았으니 또 정의하는 것이 혼란스러울 수 있다. 하지만 이 정의는
간단하고 짧아서 계속 꺼내 쓰기 좋다. 곧 앞에서 본 더 흥미로운 예들로도 돌아간다.

새 정의로 `4`가 짝수임을 보이는 과정을 생각해 보자.

```
                           ---- (zero)
                           Ev 0
                        ---------- (step)
                        Ev (0 + 2)
                    ---------------- (step)
                    Ev ((0 + 2) + 2)
```

`step` 규칙에 따르면 `4`가 짝수임을 보이려면 `2`가 짝수임을 보이면 된다. 다시 `step`을 적용하면
`0`이 짝수임을 보이는 것으로 충분하다. 마지막 사실은 `zero` 규칙에서 바로 따른다.

이 비형식적 정의를 `inductive` 선언으로 옮기면 수가 짝수임을 보이는 각 방법이 서로 다른 생성자
하나에 대응한다.
-/

inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : Ev n → Ev (n+2)

/-!
이는 `Nat`이나 `List` 같은 귀납 자료형을 정의할 때의 `inductive` 사용법과 차이가 있다. 이번에
정의하는 것은 `Nat` 같은 `Type`이나 `List`처럼 `Type`을 반환하는 함수가 아니라 `Nat`에서 `Prop`으로
가는 함수, 곧 수의 성질이다. 특히 `Ev`의 `Nat` 인수가 첫 줄 콜론의 오른쪽에 있으므로 생성자마다 결과
타입에서 이 인수의 값이 달라질 수 있다. `zero`에서는 `0`이고 `step`에서는 `n+2`다. 따라서 각
생성자의 타입을 콜론 뒤에 명시해야 하며, 그 결과는 어떤 자연수 `n`에 대한 `Ev n` 꼴이어야 한다.

비교를 위해 `List`의 정의를 떠올려 보자.

```
inductive List (α : Type u) where
  | nil
  | cons (head : α) (tail : List α)
```

같은 정의를 좀 더 명시적으로 쓰면 다음과 같다.

```
inductive List (α : Type u) : Type u where
  | nil                               : List α
  | cons (head : α) (tail : List α)   : List α
```

이 정의에서는 매개변수 `α`를 콜론의 왼쪽에 두어 정의 전체에 도입한다. 따라서 `nil`과 `cons`의 결과
타입은 모두 같은 `List α`여야 한다. `Ev`의 정의에서도 `Nat` 인수를 콜론 왼쪽으로 옮기려고 하면
오류가 난다.

```
inductive WrongEv (n : Nat) : Prop where
  | zero : WrongEv 0
  | step (h : WrongEv n) : WrongEv (n+2)
-- error: Mismatched inductive type parameter in
--   WrongEv 0
-- The provided argument
--   0
-- is not definitionally equal to the expected parameter
--   n
--
-- Note: The value of parameter `n` must be fixed throughout the inductive declaration.
-- Consider making this parameter an index if it must vary.
```

`inductive` 정의에서 타입 생성자가 받는 인수 중 콜론 왼쪽에 있는 것을 매개변수, 오른쪽에 있는 것을
인덱스라고 한다. 예를 들어 `inductive List (α : Type u) ...`의 `α`는 매개변수이고,
`inductive Ev : Nat → Prop ...`에서 이름을 붙이지 않은 `Nat` 인수는 인덱스다.

Lean에서 매개변수는 선언 전체에서 똑같아야 한다. 각 생성자의 결과 타입뿐 아니라 생성자 인수에
재귀적으로 나타나는 곳에서도 바꿀 수 없다. 반대로 콜론 오른쪽에 있어도 한 번도 바뀌지 않는 인수라면
Lean이 알아서 매개변수로 올린다. 앞에서 `#print Nat.le`가 `number of parameters: 1`이라고 출력한
이유가 여기에 있다. 두 생성자에서 첫 번째 수 `n`은 줄곧 같고 두 번째 수만 달라진다. 우리가 정의한
`Le`도 마찬가지다. 반면 `Ev`에는 매개변수가 없다.
-/

#print Ev
-- ==> inductive LF.IndProp.Ev : Nat → Prop
--     number of parameters: 0
--     constructors:
--     LF.IndProp.Ev.zero : Ev 0
--     LF.IndProp.Ev.step : ∀ {n : Nat}, Ev n → Ev (n + 2)

/-!
`Ev`의 귀납적 정의는 Lean의 성질 `Ev : Nat → Prop`과 함께 두 개의 ‘증거 생성자’를 정의한다고 볼 수
있다.
-/

#check (Ev.zero : Ev 0)
#check (@Ev.step : ∀ {n : Nat}, Ev n → Ev (n + 2))

/-!
`n`에 대한 한정사를 직접 적은 다음 정의도 쓸 수 있다. 차이는 `n`이 `step`의 명시적 인수가 된다는 것뿐이다.
-/

namespace EvPlayground

inductive Ev : Nat → Prop where
  | zero : Ev 0
  | step : ∀ n, Ev n → Ev (n + 2)

end EvPlayground

/-!
이 두 생성자는 짝수임을 보이는 기본적인 증거로 볼 수 있다. 이미 증명한 정리처럼 사용할 수 있으므로,
Lean의 `apply` 전술에 생성자 이름을 주어 특정 수가 `Ev`를 만족한다는 증거를 얻을 수 있다.
-/

theorem ev_4 : Ev 4 := by
  apply Ev.step
  apply Ev.step
  apply Ev.zero

/-!
또는 함수 적용 구문으로 생성자를 여러 개 조합해도 된다.
-/

theorem ev_4' : Ev 4 := Ev.step (Ev.step Ev.zero)

/-!
목표가 `Ev _` 꼴임을 알 수 있으므로 `.step (.step .zero)`라고만 써도 된다. 전술 `constructor`도
편리하다. 목표에 맞는 결론을 가진 첫 번째 생성자를 찾아 적용한다.
-/

example : Ev 4 := by
  constructor
  constructor
  constructor

/-!
같은 방식으로 가정에 `Ev`가 들어 있는 정리도 증명할 수 있다. 다만 다음 정리에서는 조금 조심해야
한다. `Ev.step`은 `Ev (n + 2)` 꼴의 목표를 증명하는데, 덧셈은 두 번째 인수로 재귀하므로 `4 + n`은
계산해도 그런 꼴이 되지 않는다. 그래서 먼저 `rw`로 `n + 4`로 바꾼다. 그러면 Lean은 이를
`(n + 2) + 2`로 볼 수 있다.
-/

theorem ev_plus4 {n : Nat} (h : Ev n) : Ev (4+n) := by
  rw [Nat.add_comm 4 n]
  exact Ev.step (Ev.step h)

/-!
#### 연습문제: 별 1개, 표준 (ev_double)
-/

theorem ev_double (n : Nat) : Ev (n+n) := by sorry

/-!
### 순열의 증거 구성하기

마찬가지로 증거 생성자들을 적용해 `Perm3 [1,2,3] [3,2,1]`의 증거를 얻을 수 있다.
-/

theorem Perm3_rev : Perm3 [1,2,3] [3,2,1] := by
  apply Perm3.trans (b := [2,3,1])
  · apply Perm3.trans (b := [2,1,3])
    · apply Perm3.swap12
    · apply Perm3.swap23
  · apply Perm3.swap12

/-!
여기서도 함수 적용 구문으로 생성자들을 조합해 같은 증명을 작성할 수 있다. Lean은 문맥에서 분명한
경우에는 타입뿐 아니라 자연수와 리스트까지 추론한다. 아래의 `_`는 값을 찾아 달라는 표시이고, 암묵적
인수인 중간 리스트는 아예 적지 않았다.
-/

theorem Perm3_rev' : Perm3 [1,2,3] [3,2,1] :=
  .trans
    (.trans (.swap12 _ _ _) (.swap23 _ _ _))
    (.swap12 _ _ _)

/-!
따라서 앞서 비형식적으로 그린 유도 트리는 실제 형식화와 매우 가깝다. 형식적 증명에서는 증거 생성자로
증거 트리를 구성한다. `Nat`, `List`, 이진 트리 같은 자료형의 생성자로 유한한 트리를 구성했던 것과
비슷하다.

#### 연습문제: 별 1개, 표준 (Perm3)
-/

theorem Perm3_ex1 : Perm3 [1,2,3] [2,3,1] := by sorry
theorem Perm3_refl (a b c : α) : Perm3 [a,b,c] [a,b,c] := by sorry

/-!
## 증명에서 증거 사용하기

수가 짝수라는 증거를 구성할 수도 있고, 반대로 증거가 어떻게 만들어졌는지 추론하며 분해할 수도 있다.

`inductive`로 `Ev`를 정의하면 `zero`와 `step`이 어떤 수의 `Ev` 증거를 만드는 올바른 방법임을 Lean에
알려 준다. 동시에 이 두 생성자가 증거를 만드는 유일한 방법이라는 점도 알려 준다.

따라서 명제 `Ev n`의 증거 `h`가 주어지면 다음 두 경우 중 하나임을 안다.

  - `h = Ev.zero`이고 `n = 0`이다.
  - `h = Ev.step h'`이고 `n = n' + 2`이며, `h'`는 `Ev n'`의 증거다.

따라서 귀납적으로 정의한 자료 구조처럼 `Ev n` 꼴의 가정도 분석할 수 있을 것이다. 특히 증거 자체에
대한 경우 분석이나 귀납법을 사용할 수 있다. 몇 가지 예에서 실제로 어떻게 쓰이는지 살펴보자.

### 증거에 대한 경우 분석과 역전

수 `n`에 관한 사실을 증명하면서 `Ev n`을 가정으로 받았다고 하자. `cases`나 `induction`으로 `n`
자체를 분석하는 방법은 이미 안다. 그러면 `n = 0`인 경우와 어떤 `n'`에 대해 `n = n' + 1`인 경우로
하위 목표가 나뉜다. 하지만 어떤 증명에서는 `Ev n`의 증거를 직접 분석하는 편이 낫다.

앞에서 직관적으로 설명한 `Ev n` 증거의 형태를 `cases`를 이용해 형식화하면 이런 증명의 도구로 쓸 수
있다. 분기의 이름은 `Ev`의 생성자에서 온다. 각 분기에서 `n`은 그 생성자가 다루는 수로 바뀐다. 첫
분기에서는 `0`, 두 번째 분기에서는 `k+2`가 된다.
-/

theorem ev_inversion {n : Nat} (h : Ev n) : n = 0 ∨ ∃ k, n = k+2 ∧ Ev k := by
  cases h with
  | zero => exact .inl rfl
  | step hk => exact .inr ⟨_,rfl,hk⟩

/-!
이런 사실을 흔히 ‘역전 보조정리’라고 한다. 주어진 정보를 거꾸로 따라가서 그 정보를 유도할 수 있었던
모든 경우를 알아내기 때문이다.

여기서는 `Ev n`을 증명할 수 있는 방법이 두 가지라는 사실을 역전 보조정리가 명시적으로 드러낸다.

한 가지 제한이 있다. 증거는 `Prop`에 속하고, Lean은 같은 명제의 두 증명을 항상 같은 것으로 본다.
그래서 다른 명제를 증명할 때는 `Ev n`의 증거를 분해할 수 있지만 데이터를 계산할 때는 분해할 수 없다.
목표가 `Nat`이라면 `cases h`는 거부된다.

#### 연습문제: 별 1개, 표준 (le_inversion)

`Le`에 대해서도 비슷한 역전 보조정리를 증명해 보자.
-/

theorem le_inversion {n m : Nat} (h : Le n m) : n = m ∨ ∃ k, m = k+1 ∧ Le n k := by sorry

/-!
앞에서 증명한 역전 보조정리를 활용해 증명을 다음과 같이 구성할 수 있다.
-/

example (n : Nat) (h : Ev (n+2)) : Ev n := by
  cases ev_inversion h with
  | inl h0 => contradiction
  | inr h1 =>
    obtain ⟨k, hk, h'⟩ := h1
    injection hk with hk
    injection hk with hk
    rw [hk]
    exact h'

/-!
역전 보조정리를 적용하면 `Ev`를 증명하는 두 방법에 대응해 하위 목표가 두 개 생긴다. 첫 번째 목표에는
불가능한 가정 `n + 2 = 0`이 있으므로 `contradiction`으로 닫는다. 두 번째 목표에는 `injection`과
`rw`를 사용한다. `n + 2 = k + 2`에는 `succ`가 두 겹이므로 `injection`도 두 번 쓴다.

`cases` 전술은 이처럼 자주 반복되는 패턴을 처리한다. 따라서 `inductive` 정의마다 직접 역전
보조정리를 서술하고 증명할 필요가 없다.

여기서 `h : Ev (n+2)`에 `cases`를 직접 적용하면 (1) `n + 2`는 `0`일 수 없으므로 `zero`인 경우가
적용되지 않고 (2) `step`의 경우에 등장하는 수가 `n`과 같아야 한다는 점을 알아낸다. 그래서 남은 분기
하나만 적으면 된다.
-/

theorem evSS_ev (n : Nat) (h : Ev (n+2)) : Ev n := by
  cases h with
  | step hk => exact hk

/-!
`cases`는 귀납적으로 정의한 성질에 관한 가정이 명백히 모순이면 폭발 원리를 적용할 수 있다. 직접
증명한 역전 보조정리로 같은 일을 하려면 몇 단계가 더 필요하다. 두 증명을 비교해 보자.
-/

example : ¬ Ev 1 := by
  intro h
  cases ev_inversion h with
  | inl h0 => contradiction
  | inr h1 =>
    obtain ⟨k, hk, _⟩ := h1
    injection hk with hk
    contradiction

theorem one_not_even : ¬ Ev 1 := by
  intro h
  cases h

/-!
두 번째 증명에서는 `Ev`의 어떤 생성자로도 `Ev 1`의 증거를 만들 수 없으므로 `cases h` 뒤에 하위
목표가 남지 않는다. 분기가 하나도 없는 패턴 매칭 `nomatch`를 쓰면 같은 논증을 항으로 적을 수 있다.
-/

example : ¬ Ev 1 := fun h => nomatch h

/-!
#### 연습문제: 별 1개, 표준 (inversion_practice)

`cases`로 다음 결과를 증명하라. 더 연습하고 싶다면 역전 보조정리로도 증명해 보라.
-/

theorem SSSSev__even (n : Nat) : Ev (n+4) → Ev n := by sorry

/-!
#### 연습문제: 별 1개, 표준 (ev5_nonsense)

`cases`로 다음 결과를 증명하라.
-/

theorem ev5_nonsense : Ev 5 → 2+2=9 := by sorry

/-!
`cases`는 여러 단계를 한꺼번에 처리한다. 등식 가정에 적용하면 `contradiction`과 `injection`의 역할을
하고, `injection` 뒤에 흔히 필요한 다시 쓰기도 수행한다. 등식만 특별히 취급하는 것은 아니다. 등식도
귀납적으로 정의한 명제이며, `cases`는 그런 명제의 증거라면 무엇이든 분석할 수 있다. 예를 들어
`Tactics` 장의 정리 몇 개를 다시 증명해 보자.
-/

theorem inversion_ex1 (n m o : Nat) (h : [n,m] = [o,o]) : [n] = [m] := by
  cases h
  rfl

theorem inversion_ex2 (n : Nat) (h : n+1 = 0) : 2+2=5 := by
  cases h

/-!
일반적으로 `cases`는 다음과 같이 작동한다.

  - 현재 문맥의 가정 `P a`에 `h`라는 이름이 붙어 있다고 하자. `P`는 `inductive` 선언으로 정의했고
    `a`는 그 인덱스다.
  - `cases h`는 `P`의 각 생성자에 대해 생성자의 결론에 있는 인덱스를 `a`와 비교하고, 여기서 나온
    등식들을 풀어 본다. 이 과정을 통합(unification)이라고 한다. `evSS_ev`의 증명에서는 `zero`에서
    `n + 2 = 0`, `step`에서 `n + 2 = k + 2`라는 등식이 나온다.
  - `n + 2 = 0`처럼 서로 다른 생성자가 같다고 하는 모순된 등식이 나오면 그 경우를 통째로 버린다.
  - 남은 경우들은 원래 목표를 증명하기 위해 다뤄야 한다. 이때 `n + 2 = k + 2` 같은 등식은 `n = k`로
    단순해지고, 목표와 문맥 전체에서 변수가 치환된다. 생성자의 인수는 새 가정이 된다.

통합은 변수와 생성자만 이해한다. 인덱스가 계산이 막힌 함수 호출 같은 다른 식이면 `cases`는 등식에
해가 있는지 알 수 없어 포기한다.

```
example (n : Nat) (h : Ev (1+n)) : n ≠ 0 := by
  cases h
-- error: Dependent elimination failed: Failed to solve equation
--   Nat.add 1 n = 0
```

이럴 때는 먼저 인덱스를 일반화한다. `generalize e : 1+n = k at h`는 `h`의 `1+n`을 새 변수 `k`로
바꾸고, 둘의 관계를 등식 `e : 1+n = k`로 남긴다. 이제 `h`의 인덱스가 변수이므로 `cases`가 성공한다.
불가능한 경우를 대신 버려 주지는 않지만 각 경우에 등식 `e`가 남으므로, `e`에 관해 직접 추론해
마무리할 수 있다.
-/

example (n : Nat) (h : Ev (1+n)) : n ≠ 0 := by
  fail_if_success cases h
  generalize e : 1+n = k at h
  cases h with
  | zero => omega     -- e : 1 + n = 0
  | step _ => omega   -- e : 1 + n = k + 2

/-!
앞선 `ev_double` 연습문제를 이용하면 이전 두 정의 중 어느 하나가 성립할 때 새 짝수 명제도 성립함을
쉽게 보일 수 있다. `Logic`의 `even_bool_prop`에서 이전 두 정의가 동치임을 이미 보였다. 세 정의가
모두 일치함을 보이려면 이제 `Ev n`이면 `∃ k, n = k + k`라는 보조정리만 있으면 된다.

먼저 존재 명제의 증인으로 `div2 n`을 택한다.

```
example (n : Nat) (h : Ev n) : ∃ k, n = k + k := by
  exists div2 n
```

이제 `h : Ev n`이 주어진 상태에서 `n = div2 n + div2 n`을 보여야 한다.

`n`에 대한 경우 분석이나 귀납법을 시도할 수 있다. 그러나 `h`는 `Ev`에 관한 증거인데 `n`에 귀납법을
적용하면 귀납 가설은 짝수가 아닌 `n-1`에 관한 것이므로 도움이 될 것 같지 않다. 먼저 증거 `h`에
`cases`를 시도하는 편이 나아 보인다. 실제로 첫 번째 경우는 바로 해결된다.

```
  cases h with
  | zero => rfl
  | @step k h' =>
    simp only [div2]
    -- h' : Ev k
    -- ⊢ k + 2 = div2 k + 1 + (div2 k + 1)
```

`@step`이라고 쓰면 암묵적 인수 `k`에도 이름을 붙일 수 있다.

두 번째 경우는 더 어렵다. `k = div2 k + div2 k`를 보여야 하는데, 이는 앞서 `div2`에 대해 증명하려던
사실에서 `n`을 `k`로 바꾼 것뿐이다.

`h' : Ev k`라는 증거는 있지만, 이 증거에 대응하는 귀납 가설이 없다.

여기서 증명이 막힌다.

### 증거에 대한 귀납법

낯익은 상황이다. `Induction` 장에서도 귀납법이 필요한 결과를 경우 분석만으로 증명하려다가 비슷한
문제를 만났다. 이번에도 해결책은 귀납법이다.

증거에 `induction`을 적용할 때의 동작은 데이터에 적용할 때와 같다. Lean은 그 증거를 만들 수 있는
생성자마다 하위 목표를 하나씩 만들고, 생성자에 해당 성질이 재귀적으로 나타날 때마다 귀납 가설을
하나씩 준다.

모든 짝수 `n`, 즉 `Ev n`이 성립하는 수에서 어떤 성질이 성립함을 보이려면 `Ev n`의 증거에 귀납법을
적용할 수 있다. 증거를 구성하는 방법이 둘이므로 두 경우를 증명한다. `zero`로 만들었다면
`n = 0`이므로 `0`에서 성질이 성립함을 보인다. `step`으로 만들었다면 증거는 `Ev.step h'`이고
`n = n' + 2`이며 `h'`는 `Ev n'`의 증거다. 이때 귀납 가설은 증명할 성질이 `n'`에서 성립한다고 말한다.

이 방법으로 보조정리를 다시 증명해 보자.
-/

theorem ev_Even {n : Nat} (h : Ev n) : ∃ k : Nat, n = k+k := by
  exists div2 n
  induction h with
  | zero => rfl
  | @step k h' ih =>
    -- ih : k = div2 k + div2 k
    simp only [div2]
    omega

/-!
Lean이 만든 귀납 가설 `ih`는 `Ev`의 정의에서 `Ev`가 재귀적으로 한 번 나타나는 부분의 증거 `h'`에
대응한다. `h'`가 다루는 수가 `k`이므로 귀납 가설도 `n`이나 다른 수가 아닌 `k`에 관한 것이다.

이제 짝수의 두 번째 정의와 세 번째 정의가 동치라는 사실이 따른다.
-/

theorem ev_Even_iff (n : Nat) : Ev n ↔ ∃ k, n = k+k := by
  constructor
  · exact ev_Even
  · rintro ⟨k,rfl⟩
    exact ev_double k

/-!
증거에 대한 귀납법은 뒤에서도 여러 분야에 걸쳐 반복해서 쓰인다. 특히 프로그래밍 언어의 의미를
형식화할 때 자주 만난다.

다음 연습문제에서는 조금 더 간단한 예로 이 기법을 연습한다.

#### 연습문제: 별 2개, 표준 (ev_sum)
-/

theorem ev_sum {n m : Nat} : Ev n → Ev m → Ev (n+m) := by sorry

/-!
#### 연습문제: 별 3개, 심화, 특히 유용 (ev_ev__ev)

힌트: 귀납 대상으로 삼을 수 있는 증거가 두 개다. 하나로 잘 풀리지 않으면 다른 하나를 시도하라.
-/

theorem ev_ev__ev {n m : Nat} : Ev (n+m) → Ev n → Ev m := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (ev_plus_plus)

귀납법이나 경우 분석 없이도 풀 수 있다. 대신 중간에 영리한 명제를 `have`로 하나 세우고 등식으로 다시
써야 한다. 필요한 등식은 `omega`로 증명할 수 있다. 힌트: `(n+m) + (n+p)`는 짝수인가?
-/

theorem ev_plus_plus {n m p : Nat} : Ev (n+m) → Ev (n+p) → Ev (m+p) := by sorry

/-!
### 귀납 가설이 여러 개인 경우

관계의 반사 추이 폐쇄 정의를 떠올려 보자.

```
inductive ClosReflTrans (R : α → α → Prop) : α → α → Prop where
  | refl (x) : ClosReflTrans R x x
  | single : R x y → ClosReflTrans R x y
  | trans : ClosReflTrans R x y → ClosReflTrans R y z → ClosReflTrans R x z
```

타입 `α` 위의 관계 `R`에서 `R x y`이면 항상 `x = y`일 때, 즉 `R`이 항등 관계에 포함될 때 `R`을 대각
관계라고 부르자.
-/

def isDiagonal (R : α → α → Prop) := ∀ x y, R x y → x = y

/-!
대각 관계에 관한 다음 보조정리를 살펴보자. `ClosReflTrans R x y`의 증거에 귀납법을 적용해 증명한다.

```
  intro hR x y h
  induction h with
  | refl x => ...
  | single h => ...
  | trans h₁ h₂ ih₁ ih₂ => ...
```

처음 두 경우는 예상한 대로 진행된다. `refl`의 목표는 `x = x`이고 `single`에서는 가정
`hR : isDiagonal R`을 적용한다. 그런데 `trans`의 경우에는 흥미로운 일이 생긴다. 변수 이름을 간단히
고치면 Lean은 다음 상태를 보여 준다.

```
h₁ : ClosReflTrans R x y
h₂ : ClosReflTrans R y z
ih₁ : x = y
ih₂ : y = z
⊢ x = z
```

귀납 가설 `ih₁`과 `ih₂`가 둘 다 생긴다. 이유는 간단하다. 생성자 `trans`에는 `x`와 `y`를 잇는 `h₁`,
`y`와 `z`를 잇는 `h₂`라는 두 재귀 성분이 있다. 따라서 각각에 대한 귀납 가설이 생기며 실제로 둘 다
필요하다. 일반적으로 Lean은 생성자의 재귀 인수마다 귀납 가설을 하나씩 생성한다.

이 개요를 따라 증명을 완성해 보자.
-/

theorem closure_of_diagonal_is_diagonal (R : α → α → Prop) :
    isDiagonal R → isDiagonal (ClosReflTrans R) := by
  intro hd x y h
  induction h with
  | single h => exact hd _ _ h
  | refl => rfl
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

/-!
#### 연습문제: 별 4개, 심화, 선택 (ev'_ev)

하나의 성질을 귀납적으로 정의하는 방법은 여러 가지일 수 있다. 예를 들어 `Ev`를 다음처럼 조금
인위적으로 정의해 보자.
-/

inductive Ev' : Nat → Prop where
  | zero : Ev' 0
  | two : Ev' 2
  | sum : Ev' n → Ev' m → Ev' (n+m)

/-!
이 정의가 기존 정의와 논리적으로 동치임을 증명하라. `Logic` 장에서 배운 대로 정리를 인수에 직접
적용하면 증명을 간결하게 쓸 수 있다. 귀납 명제의 생성자에도 같은 기법을 쓸 수 있다.
-/

theorem ev'_ev (n : Nat) : Ev' n ↔ Ev n := by sorry

/-!
앞에서 다음과 같이 정의한 `Perm3` 관계에도 비슷하게 귀납법을 적용할 수 있다.

```
inductive Perm3 {α : Type} : List α → List α → Prop where
  | swap12 (a b c) : Perm3 [a,b,c] [b,a,c]
  | swap23 (a b c) : Perm3 [a,b,c] [a,c,b]
  | trans : Perm3 a b → Perm3 b c → Perm3 a c
```
-/

theorem Perm3_symm {a b : List α} (h : Perm3 a b) : Perm3 b a := by
  induction h with
  | swap12 a b c => exact .swap12 b a c
  | swap23 a b c => exact .swap23 a c b
  | trans _ _ ih₁ ih₂ => exact .trans ih₂ ih₁

/-!
#### 연습문제: 별 2개, 표준 (Perm3_In)

여기서는 Lean의 `x ∈ l`을 쓴다. `Logic` 장의 `In x l`과 같은 역할을 한다.
-/

theorem Perm3_In {a b : List α} {x : α} : Perm3 a b → x ∈ a → x ∈ b := by sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (Perm3_NotIn)
-/

theorem Perm3_NotIn {a b : List α} {x : α} : Perm3 a b → x ∉ a → x ∉ b := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (NotPerm3)

어떤 리스트가 다른 리스트의 순열이 아님을 증명하는 일은 꽤 까다롭다. 앞의 `Perm3_In` 같은 보조정리를
활용해 보라.
-/

example : ¬Perm3 [1,2,3] [1,2,4] := by sorry

/-!
## 귀납적 관계 연습

`Ev`처럼 수 하나를 매개변수로 받는 명제는 성질로 볼 수 있다. 그 명제를 증명할 수 있는 수들로
이루어진 `Nat`의 부분집합을 정의하는 셈이다. 같은 방식으로 인수가 두 개인 명제는 관계로 볼 수 있다.
그 명제를 증명할 수 있는 원소 쌍들의 집합을 정의하기 때문이다.

성질과 마찬가지로 관계도 귀납적으로 정의할 수 있다. 앞에서 잠시 살펴본, 수 사이의 ‘작거나 같다’
관계가 유용한 예다.

```
inductive Le : Nat → Nat → Prop where
  | refl (n : Nat) : Le n n
  | step : Le n m → Le n (m+1)
```

생성자 `refl`과 `step`을 이용해 `Le`의 성질을 증명하는 과정은 앞서 `Ev`를 다룬 방식과 같다. 생성자를
`apply`해 `Le 3 3`이나 `Le 3 6` 같은 목표를 증명할 수 있다. 반대로 문맥에 주어진 `Le` 가정에서
`cases` 등으로 정보를 얻을 수도 있다. 예를 들어 `Le 2 1 → 2 + 2 = 5`를 이렇게 증명한다.

다음은 정의가 의도대로 동작하는지 확인하는 간단한 예다. 처음 몇 장에서 판정 함수를 작성한 뒤 살펴본
‘단위 테스트’와 비슷하지만, 여기서는 증거를 직접 구성해야 한다. 계산을 단순화하는 것만으로는
충분하지 않아 `simp`와 `rfl`만으로 끝낼 수 없다.
-/

theorem test_le1 : Le 3 3 := by
  apply Le.refl

theorem test_le2 : Le 3 6 := by
  apply Le.step
  apply Le.step
  apply Le.step
  apply Le.refl

theorem test_le3 (h : Le 2 1) : 2 + 2 = 5 := by
  cases h with | step h => cases h

/-!
‘보다 작다’와 ‘크거나 같다’도 `Le`로 정의할 수 있다.
-/

def lt (n m : Nat) := Le (n+1) m
def ge (n m : Nat) := Le m n

/-!
Lean에 내장된 `Nat`의 `<`와 `≥`도 `≤`로부터 똑같이 정의되어 있다.
-/

example (n m : Nat) : (n < m) = (n + 1 ≤ m) := rfl
example (n m : Nat) : (n ≥ m) = (m ≤ n) := rfl

/-!
`Le`의 정의를 보면 `m`이 변수일 때 `Le n m`의 증거인 `h`에 각 전술을 적용한 결과를 짐작할 수 있다.
`cases h`는 두 경우를 만든다. 첫째는 `n = m`인 경우로, 목표와 문맥에서 `m`을 `n`으로 바꾼다. 둘째는
어떤 `m'`에 대해 `Le n m'`가 성립하고 `m = m' + 1`인 경우로, `m`을 `m' + 1`로 바꾼다.
`induction h`는 둘째 경우에 `m`을 `m'`로 바꿨을 때 목표가 성립한다는 귀납 가설을 추가한다.

`Le 2 1`이나 `Le n (m+1)`처럼 두 번째 수가 생성자로 만들어져 있어도 `cases h`를 쓸 수 있으며,
불가능한 경우는 버려진다. `m + k`처럼 계산이 막힌 식이라면 먼저 `generalize`해야 한다.

앞으로 필요할 `≤`와 `<`의 성질들을 모아 보았다. 직접 증명해 보면 좋은 연습이 된다.

이제부터는 Lean에 내장된 `≤`를 쓴다. `≤`는 생성자 `Nat.le.refl`과 `Nat.le.step`으로 정의되어
있으므로 `Le`에 관해 말한 것이 그대로 적용된다. 증거는 `.refl`과 `.step`으로 만들고, `cases`와
`induction`에는 `refl`과 `step` 분기가 생긴다. 이 사실들은 대부분 `omega`로 한 번에 증명되지만,
연습이 되려면 먼저 `omega` 없이 시도해 보자.

#### 연습문제: 별 3개, 표준, 특히 유용 (le_facts)
-/

theorem le_trans (m n o : Nat) : m ≤ n → n ≤ o → m ≤ o := by sorry
theorem O_le_n (n : Nat) : 0 ≤ n := by sorry
theorem n_le_m__Sn_le_Sm (n m : Nat) : n ≤ m → n+1 ≤ m+1 := by sorry
theorem Sn_le_Sm__n_le_m (n m : Nat) : n+1 ≤ m+1 → n ≤ m := by sorry
theorem le_plus_l (a b : Nat) : a ≤ a+b := by sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (plus_le_facts1)

힌트: `plus_le_cases`는 `n`에 귀납법을 적용하는 편이 가장 쉬울 수 있다. 모든 변수가 처음부터 문맥에
들어 있으므로 `generalizing`이 필요한지도 생각해 보자.
-/

theorem plus_le (a b m : Nat) : a+b ≤ m → a ≤ m ∧ b ≤ m := by sorry
theorem plus_le_cases (n m p q : Nat) : n+m ≤ p+q → n ≤ p ∨ m ≤ q := by sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (plus_le_facts2)
-/

theorem plus_le_compat_l (n m p : Nat) : n ≤ m → p+n ≤ p+m := by sorry
theorem plus_le_compat_r (n m p : Nat) : n ≤ m → n+p ≤ m+p := by sorry
theorem le_plus_trans (n m p : Nat) : n ≤ m → n ≤ m+p := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (lt_facts)
-/

theorem lt_ge_cases (n m : Nat) : n < m ∨ n ≥ m := by sorry
theorem n_lt_m__n_le_m (n m : Nat) : n < m → n ≤ m := by sorry
theorem plus_lt (a b m : Nat) : a+b < m → a < m ∧ b < m := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (leb_le)

이제 `≤`와 이를 판정하는 불리언 검사를 연결한다. `Basics`에서 직접 정의한 `leb` 대신
`decide (n ≤ m)`을 쓴다. 판정할 수 있는 명제 `n ≤ m`에 대해 Lean이 계산하는 불리언이다. 라이브러리의
`of_decide_eq_true`와 `decide_eq_true`로 명제와 불리언 사이를 오갈 수 있다.
-/

theorem leb_sound (n m : Nat) : decide (n ≤ m) = true → n ≤ m := by sorry
theorem leb_complete (n m : Nat) : n ≤ m → decide (n ≤ m) = true := by sorry

/-!
힌트: 다음 두 명제는 `induction` 없이도 쉽게 증명할 수 있다.
-/

theorem leb_iff (n m : Nat) : decide (n ≤ m) = true ↔ n ≤ m := by sorry
theorem leb_true_trans (n m o : Nat) :
    decide (n ≤ m) = true → decide (m ≤ o) = true → decide (n ≤ o) = true := by sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (R_provability)

이항 관계와 똑같은 방법으로 삼항, 사항 또는 그 이상의 관계도 정의할 수 있다. 예를 들어 수에 관한
다음 삼항 관계를 보자.
-/

inductive R : Nat → Nat → Nat → Prop where
  | c1 : R 0 0 0
  | c2 : R m n o → R (m+1) n (o+1)
  | c3 : R m n o → R m (n+1) (o+1)
  | c4 : R (m+1) (n+1) (o+2) → R m n o
  | c5 : R m n o → R n m o

/-!
다음 물음에 답하라.

  - 다음 명제 중 어느 것을 증명할 수 있는가?
      - `R 1 1 2`
      - `R 2 2 6`
  - `R`의 정의에서 생성자 `c5`를 제거하면 증명 가능한 명제의 집합이 달라지는가? 이유를 한 문장으로
    간단히 설명하라.
  - `R`의 정의에서 생성자 `c4`를 제거하면 증명 가능한 명제의 집합이 달라지는가? 이유를 한 문장으로
    간단히 설명하라.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 3개, 표준, 선택 (R_fact)

위의 관계 `R`은 사실 익숙한 함수 하나를 표현한다. 어느 함수인지 알아낸 뒤 `fR`로 정의하고, 그
함수와의 동치성을 Lean에서 증명하라.
-/

def fR : Nat → Nat → Nat := by sorry
theorem R_equiv_fR (m n o : Nat) : R m n o ↔ fR m n = o := by sorry

/-!
#### 연습문제: 별 4개, 심화 (subsequence)

첫 번째 리스트의 모든 원소가 두 번째 리스트에도 같은 순서로 나타나면 첫 번째 리스트를 두 번째
리스트의 부분 수열이라고 한다. 두 번째 리스트에서는 그 원소들 사이에 다른 원소가 끼어 있어도 된다.
예를 들어

```
[1,2,3]
```

위 리스트는 다음 리스트들 각각의 부분 수열이다.

```
[1,2,3]
[1,1,1,2,2,3]
[1,2,7,3]
[5,6,1,9,9,2,7,3,8]
```

반면 다음 리스트 중 어느 것의 부분 수열도 아니다.

```
[1,2]
[1,3]
[5,6,2,1,7,3,8]
```

할 일은 다음과 같다.

  - `List Nat`에서 부분 수열을 나타내는 귀납 명제 `Subseq`를 정의하라. 올바른 답은 여러 가지다. 위에
    든 성립하는 예와 성립하지 않는 예에 모두 맞는지 확인하되, 각 예를 형식적으로 증명할 필요는 없다.
    아래 선언에 `where`와 생성자를 덧붙이면 된다.
  - 부분 수열 관계가 반사적이라는 `subseq_refl`을 증명하라. 즉 모든 리스트는 자기 자신의 부분
    수열이다.
  - 임의의 리스트 `l`, `m`, `k`에 대해 `l`이 `m`의 부분 수열이면 `m ++ k`의 부분 수열이기도 하다는
    `subseq_app`을 증명하라.
  - (더 어려움) 부분 수열 관계가 추이적이라는 `subseq_trans`를 증명하라. 즉 `l`이 `m`의 부분
    수열이고 `m`이 `k`의 부분 수열이면 `l`은 `k`의 부분 수열이다.

`subseq_trans`의 힌트: 무엇에 귀납법을 적용할지, 그 밖에 어떤 대상을 일반화해 두어야 할지 주의하라.
일반화할 때는 `induction h generalizing ...`을 쓴다.
-/

inductive Subseq : List Nat → List Nat → Prop
-- 여기에 작성한다.

theorem subseq_refl (l : List Nat) : Subseq l l := by sorry
theorem subseq_app (l m k : List Nat) : Subseq l m → Subseq l (m++k) := by sorry
theorem subseq_trans (l m k : List Nat) : Subseq l m → Subseq m k → Subseq l k := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (R_provability2)

Lean에 다음 정의가 주어졌다고 하자.
-/

namespace RProvability2

inductive R : Nat → List Nat → Prop where
  | c1 : R 0 []
  | c2 : R n l → R (n+1) (n :: l)
  | c3 : R (n+1) l → R n l

-- 세 식 모두 형태가 올바른 명제다.
#check R 2 [1,0]
#check R 1 [1,2,1,0]
#check R 6 [3,2,1,0]

end RProvability2

/-!
다음 명제 중 어느 것을 증명할 수 있는가?

  - `R 2 [1,0]`
  - `R 1 [1,2,1,0]`
  - `R 6 [3,2,1,0]`
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 2개, 표준, 선택 (total_relation)

모든 자연수 쌍에서 성립하는 귀납적 이항 관계 `TotalRelation`을 정의하라.
-/

inductive TotalRelation : Nat → Nat → Prop
-- 여기에 작성한다.

theorem total_relation_is_total (n m : Nat) : TotalRelation n m := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (empty_relation)

어떤 자연수 쌍에서도 성립하지 않는 귀납적 이항 관계 `EmptyRelation`을 정의하라.
-/

inductive EmptyRelation : Nat → Nat → Prop
-- 여기에 작성한다.

theorem empty_relation_is_empty (n m : Nat) : ¬EmptyRelation n m := by sorry

/-!
## 사례 연구: 정규 표현식

지금까지의 예는 대체로 간단했고, `Ev`처럼 조금 인위적인 예도 있었다. 귀납적으로 정의한 명제가 얼마나
유용한지 더 잘 보여 주기 위해 이번에는 컴퓨터 과학의 고전적 개념인 정규 표현식을 모델링해 보자.

### 정의

정규 표현식은 문자열 집합을 기술하기 좋은 언어다. 구문을 다음과 같이 정의한다.
-/

inductive RegExp (α : Type) where
  | emptySet
  | eps
  | char (x : α)
  | app (l r : RegExp α)
  | union (l r : RegExp α)
  | star (r : RegExp α)

/-!
이 정의는 다형적이다. `RegExp α`에 속하는 정규 표현식은 `α`에서 문자를 가져온 문자열을 기술한다. 이
연습에서는 문자열을 `α`의 원소들로 이루어진 리스트로 나타낸다. 생성자에서 타입 `α`는 암묵적
인수이므로 `RegExp.char 1`이라고 쓴다. 어떤 타입이 올지 알려져 있으면 `.char 1`로 충분하다.

(기술적으로는 보통의 관례와 조금 다르다. 타입 `α`가 유한하다고 가정하지 않으므로 정규 표현식
이론에도 약간의 차이가 생기지만, 여기서 다루는 내용에는 큰 영향을 주지 않는다.)

어떤 정규 표현식이 어떤 문자열과 일치하는지를 정의해 둘을 연결한다.

비형식적으로 설명하면 다음과 같다.

  - 정규 표현식 `emptySet`은 어떤 문자열과도 일치하지 않는다.
  - `eps`는 빈 문자열 `[]`과 일치한다.
  - `char x`는 한 글자짜리 문자열 `[x]`와 일치한다.
  - `l`이 `s`와, `r`이 `t`와 일치하면 `app l r`은 `s ++ t`와 일치한다.
  - `l`과 `r` 중 적어도 하나가 `s`와 일치하면 `union l r`도 `s`와 일치한다.
  - 마지막으로 문자열 `s`를 여러 문자열을 이은 `s = s_1 ++ ... ++ s_k`로 쓸 수 있고 `r`이 각각의
    `s_i`와 일치하면 `star r`은 `s`와 일치한다. 이어 붙일 문자열이 하나도 없어도 된다. 따라서 `r`이
    무엇이든 `star r`은 빈 문자열 `[]`과 항상 일치한다.

이 설명을 규칙으로 옮겨 보자. `r`이 `s`와 일치한다는 뜻으로 `Matches s r`이라고 쓴다.

```
                        -------------- (eps)
                        Matches [] eps

                     -------------------- (char)
                     Matches [x] (char x)

                 Matches s l     Matches t r
                ---------------------------- (app)
                Matches (s ++ t) (app l r)

                          Matches s l
                    --------------------- (unionL)
                    Matches s (union l r)

                          Matches s r
                    --------------------- (unionR)
                    Matches s (union l r)

                     ------------------- (star0)
                     Matches [] (star r)

               Matches s r     Matches t (star r)
               ---------------------------------- (starApp)
                   Matches (s ++ t) (star r)
```

이 규칙들은 다음 `inductive` 정의와 바로 대응한다.
-/

inductive Matches {α : Type} : List α → RegExp α → Prop where
  | eps : Matches [] .eps
  | char (x) : Matches [x] (.char x)
  | app : Matches s l → Matches t r → Matches (s++t) (.app l r)
  | unionL : Matches s l → Matches s (.union l r)
  | unionR : Matches s r → Matches s (.union l r)
  | star0 (r) : Matches [] (.star r)
  | starApp : Matches s r → Matches t (.star r) → Matches (s++t) (.star r)

/-!
중위 표기도 도입할 수 있다. `local`을 붙이면 이 파일 안에서만 쓸 수 있다.
-/

local infix:50 " =~ " => Matches

#check ([1] =~ RegExp.char 1)
-- ==> [1] =~ RegExp.char 1 : Prop

/-!
이 규칙들은 절 앞부분의 설명을 그대로 옮긴 것과는 약간 다르다. 먼저 어떤 문자열도 `emptySet`과
일치하지 않는다고 명시하는 규칙은 필요 없다. 실제로 귀납적 정의 구문에서는 그런 ‘부정 규칙’을 쓸
수도 없다. `emptySet`과 문자열이 일치한다는 결론을 내는 규칙을 하나도 두지 않으면 된다.

둘째, `union`과 `star`의 직관적 설명은 각각 두 생성자에 나누어 담았다. `union`에는 `unionL`과
`unionR`, `star`에는 `star0`과 `starApp`이 대응한다. 결과는 처음의 설명과 논리적으로 동치이고
Lean에서 다루기는 더 편하다. `Matches`가 재귀적으로 나타나는 부분이 생성자의 직접 인수가 되어 증거에
귀납법을 적용하기 쉽기 때문이다. 아래의 `exp_match_ex1`과 `exp_match_ex2`에서 이 정의의 생성자들이
직관을 문자 그대로 옮긴 규칙들과 동치임을 직접 증명한다.

몇 가지 예로 규칙의 쓰임을 보자.

### 예제
-/

example : Matches [1] (.char 1) := by
  apply Matches.char

example : Matches [1,2] (.app (.char 1) (.char 2)) := by
  apply Matches.app (s := [1])
  · apply Matches.char
  · apply Matches.char

/-!
(마지막 예제에서 `Matches.app`에 문자열 `[1]`을 직접 지정한 이유를 살펴보자. 목표에는 `[1] ++ [2]`가
아니라 `[1,2]`가 나타나므로, `apply Matches.app`만으로는 문자열을 어디서 나눌지 알아낼 수 없다.)

증거 전체를 항으로 쓰면 두 조각에서 나누는 위치가 정해지므로 지정하지 않아도 된다.
-/

example : Matches [1,2] (.app (.char 1) (.char 2)) := .app (.char 1) (.char 2)

/-!
`cases`를 사용하면 어떤 문자열이 정규 표현식과 일치하지 않음도 보일 수 있다. 그런데 바로 적용하면
앞에서 살펴본, 계산이 막힌 인덱스 문제를 만난다.

```
example : ¬Matches [1,2] (.char 1) := by
  intro h
  cases h
-- error: Dependent elimination failed: Failed to solve equation
--   [1, 2] = s✝.append t✝
```

인덱스는 왼쪽부터 차례로 통합한다. 그래서 생성자 `app`을 살펴볼 때 먼저 `[1,2] = s ++ t`라는 등식을
만나는데, `s`와 `t`는 모르는 값이다. Lean은 `.char 1`이 `.app l r` 꼴이 아니라는 사실을 알아채기도
전에 포기한다. 해결책은 앞과 같다. 문자열을 변수로 만들면 된다. 다음 작은 보조정리가 그렇게 한다.
-/

private theorem matches_char_eq {s : List α} {a : α} (h : Matches s (.char a)) :
    s = [a] := by
  cases h
  rfl

example : ¬Matches [1,2] (.char 1) := by
  intro h
  have impossible := matches_char_eq h
  contradiction

/-!
보조정리 대신 `generalize`를 써도 된다.
-/

example : ¬Matches [1,2] (.char 1) := by
  intro h
  generalize e : [1,2] = s at h
  cases h
  contradiction     -- e : [1,2] = [1]

/-!
정규 표현식을 작성하기 위한 보조 함수를 정의할 수 있다. `reg_exp_of_list`는 인수로 받은 문자열하고만
일치하는 정규 표현식을 만든다.
-/

def reg_exp_of_list : List α → RegExp α
  | [] => .eps
  | x::xs => .app (.char x) (reg_exp_of_list xs)

example : Matches [1,2,3] (reg_exp_of_list [1,2,3]) := by
  apply Matches.app (s := [1])
  · apply Matches.char
  apply Matches.app (s := [2])
  · apply Matches.char
  apply Matches.app (s := [3])
  · apply Matches.char
  apply Matches.eps

/-!
`Matches`에 관한 일반적인 사실도 증명할 수 있다. 예를 들어 다음 보조정리는 `r`과 일치하는 모든
문자열 `s`가 `star r`과도 일치함을 보인다.
-/

theorem MStar1 {r : RegExp α} (h : Matches s r) : Matches s (.star r) := by
  rw [← List.append_nil s]
  apply Matches.starApp
  · exact h
  · apply Matches.star0

/-!
`List.append_nil : as ++ [] = as`를 사용해 정리의 목표를 `Matches.starApp`이 요구하는 정확한 형태로
바꾸는 부분을 살펴보자.

#### 연습문제: 별 3개, 표준 (exp_match_ex1)

다음 보조정리들은 절 앞부분에서 설명한 일치의 직관적인 성질이 형식적 귀납 정의에서 따라온다는 것을
보여 준다.
-/

theorem EmptySet_is_empty (s : List α) : ¬ Matches s .emptySet := by sorry
theorem MUnion' {s : List α} {r t : RegExp α} : Matches s r ∨ Matches s t → Matches s (.union r t) := by sorry

/-!
다음 보조정리는 라이브러리 함수 `List.flatten`으로 서술한다. `ss : List (List α)`가 문자열 열
`[s1, ..., sn]`을 나타낼 때 `ss.flatten`은 이 문자열을 순서대로 모두 이은 결과다. 계산하면
`[].flatten`은 `[]`이고 `(s :: ss).flatten`은 `s ++ ss.flatten`이다.
-/

example : [[1],[2,3],[4]].flatten = [1,2,3,4] := rfl

theorem MStar' (ss : List (List α)) (r : RegExp α) :
    (∀ s ∈ ss, Matches s r) → Matches ss.flatten (.star r) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (EmptyStr_not_needed)

빈 문자열과 일치하는 정규 표현식은 `star`와 `emptySet`만으로도 정의할 수 있다. 따라서 `eps` 생성자는
사실 필수가 아니다.
-/

def EmptyStr' : RegExp α := .star .emptySet

/-!
이렇게 정의한 `EmptyStr'`가 `eps` 생성자와 정확히 같은 문자열들에 일치한다는 사실을 증명하라.
-/

theorem EmptyStr'_equiv (s : List α) : Matches s EmptyStr' ↔ Matches s .eps := by sorry

/-!
`Matches`는 재귀적 구조로 정의되므로 정규 표현식에 관한 증명에는 증거에 대한 귀납법이 자주 필요할
것으로 예상할 수 있다.

예를 들어 지금의 간단한 설정에서는 다음 직관적 사실이 성립한다. 문자열 `s`가 정규 표현식 `r`과
일치하면 `s`의 모든 원소는 `r` 어딘가에 문자 리터럴로 나타난다.

이를 정리로 서술하기 위해 먼저 정규 표현식에 등장하는 모든 문자를 나열하는 함수 `re_chars`를
정의한다.
-/

def re_chars : RegExp α → List α
  | .emptySet | .eps => []
  | .char x => [x]
  | .app l r | .union l r => re_chars l ++ re_chars r
  | .star r => re_chars r

/-!
이제 증명할 정리는 다음과 같다. `app`의 경우에는 귀납 가설이 두 개 생긴다. 하나는 `x`가 첫 번째
표현식과 일치하는 앞쪽 문자열에 들어 있을 때 사용하고, 다른 하나는 `x`가 두 번째 표현식과 일치하는
뒤쪽 문자열에 들어 있을 때 사용한다.
-/

theorem in_re_match {s : List α} {r : RegExp α} (h : Matches s r) (x : α) :
    x ∈ s → x ∈ re_chars r := by
  intro hx
  induction h with
  | eps => contradiction
  | char => exact hx
  | app _ _ ih₁ ih₂ =>
    rw [re_chars, List.mem_append]
    rw [List.mem_append] at hx
    cases hx with
    | inl hx => exact .inl (ih₁ hx)    -- x가 앞부분에 있다
    | inr hx => exact .inr (ih₂ hx)    -- x가 뒷부분에 있다
  | unionL _ ih =>
    rw [re_chars, List.mem_append]
    exact .inl (ih hx)
  | unionR _ ih =>
    rw [re_chars, List.mem_append]
    exact .inr (ih hx)
  | star0 => contradiction
  | starApp _ _ ih₁ ih₂ =>
    rw [List.mem_append] at hx
    cases hx with
    | inl hx => exact ih₁ hx
    | inr hx => exact ih₂ hx

/-!
`starApp`의 경우에도 귀납 가설이 두 개 생긴다. 이 경우를 보면 왜 정규 표현식 `r` 대신 `Matches`의
증거에 귀납법을 적용해야 하는지 알 수 있다. `r`에 귀납법을 쓰면 `r`과 일치하는 문자열에 대한 가설만
얻는다. 그러면 뒤쪽 문자열 `t`에 `x`가 들어 있는 경우를 다룰 수 없다. `t`는 `r` 자체가 아니라
`star r`과 일치할 뿐이기 때문이다.

#### 연습문제: 별 4개, 표준 (re_not_empty)

정규 표현식과 일치하는 문자열이 하나라도 있는지 판정하는 재귀 함수 `re_not_empty`를 작성하고
올바름을 증명하라.
-/

def re_not_empty : RegExp α → Bool := by sorry
theorem re_not_empty_correct (r : RegExp α) : (∃ s, Matches s r) ↔ re_not_empty r = true := by sorry

/-!
### 귀납법을 쓰기 전에 일반화하기

`induction`은 충분히 일반적인 증거에만 적용할 수 있어서 처음에는 헷갈리기 쉽다. 다음 예를 보자.
`s`와 `t`가 모두 `star r`과 일치하면 `s ++ t`도 `star r`과 일치함을 보이려고 한다.

```
theorem star_app {s t : List α} {r : RegExp α}
    (hs : Matches s (.star r)) (ht : Matches t (.star r)) : Matches (s++t) (.star r) := by
  ...
```

재귀적인 경우까지 처리하려면 `cases hs`만으로는 부족하다. 직접 시도해 보자. 증거에 대한 귀납법이
필요한데, 우선 가장 단순한 방법으로 접근해 보자.

```
  induction hs
-- error: Invalid target: Index in target's type is not a variable
-- (consider using the `cases` tactic instead)
--   r.star
```

Lean이 거부한다. 증거에 대한 `induction`은 ‘충분히 일반적인’ 가정에서만 작동하기 때문이다. 가정의
인덱스가 `star r` 같은 구체적인 식이 아니라 모두 변수여야 한다.

이유를 살펴보자. `Matches s u`에 귀납법을 적용하면 일곱 생성자를 모두 거치면서, 일치하는 모든 문자열
`s`와 표현식 `u`에 관한 명제를 증명하게 된다. 만약 Lean이 `star r`을 모두 변수 `u`로 바꾸고 `u`가
어디서 왔는지는 잊어버린다면, 예를 들어 `char`의 경우에는 다음을 보여야 한다.

```
Matches t (.char x) → Matches ([x] ++ t) (.char x)
```

이는 불가능하다. 게다가 일곱 경우 중 `star0`과 `starApp`을 뺀 나머지는 애초에 모순이어야 한다.
그러므로 `u = star r`이라는 정보를 잃지 않아야 한다.

다소 번거롭지만 문제를 해결하는 한 방법은 보조정리에 등식 가정을 명시적으로 추가해 문제의 식을 직접
일반화하는 것이다. 다음 보조정리에서 증거는 임의의 표현식 `u`에 관한 것이고, 전제 `u = .star r`이
`u`가 무엇인지 알려 준다.
-/

private theorem star_append_aux {u : RegExp α} {s : List α} (h : Matches s u) :
    ∀ r, u = .star r → ∀ t, Matches t (.star r) → Matches (s++t) (.star r) := by
  induction h with
  | eps | char | app | unionL | unionR => intro r e; cases e
  | star0 => intro r e t ht; cases e; exact ht
  | starApp hs _ _ ih =>
    intro r e t ht
    cases e
    simpa [List.append_assoc] using Matches.starApp hs (ih _ rfl t ht)

example {s t : List α} {r : RegExp α}
    (hs : Matches s (.star r)) (ht : Matches t (.star r)) : Matches (s++t) (.star r) :=
  star_append_aux hs r rfl t ht

/-!
이제 인덱스가 충분히 일반적이므로 증거에 곧바로 귀납법을 적용할 수 있다. 등식 `u = .star r`에
`cases`를 적용하면 대부분의 경우는 모순으로 해결된다.

이 방법도 작동하지만 보조정리의 서술이 다소 복잡해진다. 다행히 더 나은 방법이 있다.

앞에서 본 전술 `generalize h : e = x at hs`는 (1) `hs`에서 식 `e`가 나타나는 모든 곳을 변수 `x`로
바꾸고, (2) 등식 `h : e = x`를 문맥에 추가한다. `at`을 생략하면 목표에서 `e`를 바꾼다. 위의 결과를
증명할 때는 다음과 같이 사용한다.
-/

theorem star_app {s t : List α} {r : RegExp α}
    (hs : Matches s (.star r)) (ht : Matches t (.star r)) : Matches (s++t) (.star r) := by
  generalize hu : RegExp.star r = u at hs
  -- hu : r.star = u,  hs : Matches s u
  induction hs with
  | eps | char | app | unionL | unionR => contradiction
  | star0 =>
    cases hu
    exact ht
  | starApp h₁ h₂ ih₁ ih₂ =>
    cases hu
    rw [List.append_assoc]
    apply Matches.starApp
    · exact h₁
    · exact ih₂ rfl

/-!
대부분의 경우에는 `hu` 자체가 모순이므로 `contradiction`으로 즉시 끝낼 수 있다. 남아서 살펴볼 만한
경우는 `star`에 해당하는 경우들이다. 두 경우 모두 `hu`는 `r.star = r'.star` 꼴이고, `cases hu`는
`r'`를 `r`로 바꾼다.

`starApp`의 귀납 가설 `ih₂`에 전제 `r.star = r'.star`가 추가되었다. 이는 `generalize`가 생성한
등식에서 온 것이다. `cases hu` 뒤에는 `rfl`로 증명할 수 있다.

#### 연습문제: 별 4개, 표준, 선택 (exp_match_ex2)

아래의 `MStar''`와 그 역방향인 앞의 연습문제 `MStar'`를 합치면 `star`에 대한 `Matches`의 정의가 앞서
비형식적으로 설명한 것과 동치임을 알 수 있다.
-/

theorem MStar'' {s : List α} {r : RegExp α} :
    Matches s (.star r) → ∃ ss : List (List α), s = ss.flatten ∧ ∀ t ∈ ss, Matches t r := by sorry

/-!
### 약한 펌핑 보조정리

정규 표현식 이론에서 처음 만나는 흥미로운 정리 중 하나가 펌핑 보조정리다. 비형식적으로 말하면, 정규
표현식 `r`과 일치하는 충분히 긴 문자열 `s`에는 중간의 한 부분을 몇 번이든 반복해도 여전히 `r`과
일치하게 되는 부분이 있다. 이를 문자열을 ‘펌핑한다’고 한다. 이 연습문제에서는 간단히 하기 위해
오토마타 이론 수업에서 흔히 다루는 정리보다 조금 약한 형태를 먼저 다룬다. 그래서 이름이
`weak_pumping`이다. 더 강한 형태는 아래에 나온다.

먼저 ‘충분히 길다’는 말부터 정의해야 한다. 각 정규 표현식 `r`에 대해 문자열 `s`의 펌핑 가능성을
보장하는 최소 길이 기준을 실제로 계산할 수 있도록 평범한 재귀 함수로 정의한다.
-/

def pumping_constant : RegExp α → Nat
  | .emptySet | .eps => 1
  | .char _ => 2
  | .app l r | .union l r => pumping_constant l + pumping_constant r
  | .star r => pumping_constant r

/-!
아래에서 펌핑 보조정리를 증명할 때 펌핑 상수에 관한 다음 보조정리들이 유용할 수 있다.
-/

theorem pumping_constant_ge_1 (r : RegExp α) : 1 ≤ pumping_constant r := by
  induction r with
  | emptySet | eps => exact .refl
  | char => exact .step .refl
  | app l r ihl _ | union l r ihl _ =>
    rw [pumping_constant]
    exact Nat.le_trans ihl (Nat.le_add_right _ _)
  | star r ih => exact ih

theorem pumping_constant_0_false (r : RegExp α) : pumping_constant r = 0 → False := by
  intro h
  have h1 := pumping_constant_ge_1 r
  rw [h] at h1
  contradiction

/-!
이제 문자열을 지정한 횟수만큼 반복해 이어 붙이는 보조 함수를 정의해 두면 편리하다.
-/

def napp (n : Nat) (s : List α) : List α :=
  match n with
  | 0 => []
  | k+1 => s ++ napp k s

/-!
다음 보조정리들도 펌핑 보조정리의 증명에 도움이 될 수 있다.
-/

theorem napp_plus (n m : Nat) (s : List α) : napp (n+m) s = napp n s ++ napp m s := by
  induction n with
  | zero => simp [napp]
  | succ k ih => simp [Nat.succ_add,napp,ih,List.append_assoc]

theorem napp_star {r : RegExp α} (m : Nat) (h : Matches s r) (hs : Matches t (.star r)) :
    Matches (napp m s ++ t) (.star r) := by
  induction m with
  | zero => exact hs
  | succ _ ih => simpa [napp,List.append_assoc] using Matches.starApp h ih

/-!
약한 펌핑 보조정리의 내용은 다음과 같다. `Matches s r`이고 `s`의 길이가 `r`의 펌핑 상수 이상이면,
`s`를 `a ++ b ++ c`라는 세 부분으로 나눌 수 있다. 이때 `b`를 몇 번이든 반복해 `a`와 `c` 사이에
넣어도 결과는 여전히 `r`과 일치한다. 또한 `b`가 빈 문자열이 아님이 보장되므로 `r`과 일치하면서
원하는 만큼 긴 문자열을 만들어 낼 수 있다.

같은 명제가 여러 보조정리에 나오므로 이름을 붙여 둔다.
-/

def Pumpable (s : List α) (r : RegExp α) : Prop :=
  pumping_constant r ≤ s.length → ∃ a b c, s = a ++ b ++ c ∧ b ≠ [] ∧
    ∀ m, Matches (a ++ napp m b ++ c) r

/-!
`++`는 왼쪽으로 결합하므로 `a ++ b ++ c`는 `(a ++ b) ++ c`다. 다르게 묶어야 하면
`List.append_assoc`를 쓴다. `Pumpable s r`은 정의상 함의이므로 이런 목표에는 `intro hlen`을 쓸 수
있고, 가정 `ih : Pumpable s r`은 길이 조건의 증명에 적용할 수 있다.

증명이 꽤 길어서 여러 개의 작은 증명으로 나누었다. 마지막에 이들을 모아 본래의 보조정리를 증명한다.

할 일은 본래의 정리가 의존하는 각 보조정리의 증명을 완성하는 것이다. 앞선 연습문제에서 다룬 `≤`의
성질 중 특히 `lt_ge_cases`와 `plus_le`가 도움이 될 수 있다.

#### 연습문제: 별 2개, 표준 (weak_pumping_char)
-/

theorem weak_pumping_char (x : α) : Pumpable [x] (.char x) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (weak_pumping_app)

힌트: 가정들을 도입하고 길이 조건을 `hlen`이라고 하자.
`rw [pumping_constant, List.length_append] at hlen`으로 이를 펼친 다음, 두 문자열 중 어느 쪽이
충분히 긴지부터 밝힌다.

```
have h : pumping_constant r ≤ s.length ∨ pumping_constant u ≤ t.length := ...
```
-/

theorem weak_pumping_app {s t : List α} {r u : RegExp α} : Matches s r → Matches t u →
    Pumpable s r → Pumpable t u → Pumpable (s++t) (.app r u) := by
  intro hs ht ih₁ ih₂ hlen
  have henough : pumping_constant r ≤ s.length ∨ pumping_constant u ≤ t.length := by
    sorry
  sorry

/-!
#### 연습문제: 별 3개, 표준 (weak_pumping_union_l)

힌트: `pumping_constant r ≤ s.length`부터 밝힌다. 두 번째 보조정리는 첫 번째와 대칭이다.
-/

theorem weak_pumping_union_l {s : List α} {r u : RegExp α} :
    Matches s r → Pumpable s r → Pumpable s (.union r u) := by
  intro hs ih hlen
  have henough : pumping_constant r ≤ s.length := by
    sorry
  sorry

theorem weak_pumping_union_r {s : List α} {r u : RegExp α} :
    Matches s u → Pumpable s u → Pumpable s (.union r u) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (weak_pumping_star_zero)
-/

theorem weak_pumping_star_zero (r : RegExp α) : Pumpable [] (.star r) := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (weak_pumping_star_app)

여기서는 `plus_le_cases` 보조정리도 유용할 수 있다.

힌트: 먼저 `s`의 길이를 세 경우로 나눈다.

```
have h : s.length = 0
    ∨ (s.length ≠ 0 ∧ s.length < pumping_constant r)
    ∨ pumping_constant r ≤ s.length := ...
```
-/

theorem weak_pumping_star_app {s t : List α} {r : RegExp α} : Matches s r → Matches t (.star r) →
    Pumpable s r → Pumpable t (.star r) → Pumpable (s++t) (.star r) := by
  intro hs ht ih₁ ih₂ hlen
  rw [List.length_append] at hlen
  have lengths : s.length = 0 ∨
      (s.length ≠ 0 ∧ s.length < pumping_constant r) ∨ pumping_constant r ≤ s.length := by
    cases s with
    | nil => sorry
    | cons x xs => sorry
  sorry

/-!
이 보조정리들이 있으면 본 증명은 증거에 대한 단순한 귀납법이다.
-/

theorem weak_pumping {s : List α} {r : RegExp α} (h : Matches s r) : Pumpable s r := by
  induction h with
  | eps => intro h; simp [pumping_constant] at h
  | char x => exact weak_pumping_char x
  | app h k ih ik => exact weak_pumping_app h k ih ik
  | unionL h ih => exact weak_pumping_union_l h ih
  | unionR h ih => exact weak_pumping_union_r h ih
  | star0 r => exact weak_pumping_star_zero r
  | starApp h k ih ik => exact weak_pumping_star_app h k ih ik

/-!
### 강한 펌핑 보조정리

#### 연습문제: 별 5개, 심화, 선택 (pumping)

다음은 보통 쓰이는 형태의 펌핑 보조정리다. `b ≠ []`에 더해
`a.length + b.length ≤ pumping_constant r`까지 보장하는 더 강한 결론이다.

아래에 `weak_pumping`의 증명을 복사해 시작해도 좋다. 증명은 다음과 같이 시작할 수 있다.

```
  intro h
  induction h with
  | eps => intro contra; contradiction
  ...
```
-/

theorem pumping (r : RegExp α) (s : List α) : Matches s r → pumping_constant r ≤ s.length →
    ∃ a b c, s = a ++ b ++ c ∧ b ≠ [] ∧ a.length + b.length ≤ pumping_constant r ∧
      ∀ m, Matches (a ++ napp m b ++ c) r := by
  intro h
  induction h with
  | eps => simp [pumping_constant]
  | char x => sorry
  | app h₁ h₂ ih₁ ih₂ => sorry
  | unionL h ih => sorry
  | unionR h ih => sorry
  | star0 r => sorry
  | starApp h₁ h₂ ih₁ ih₂ => sorry

/-!
## 사례 연구: 반영을 더 편리하게 사용하기

`Logic` 장에서 불리언 계산과 `Prop`의 명제를 연결해야 하는 경우를 보았다. 그러나 거기서처럼 매번
변환하면 증명 스크립트가 번거로워진다. 다음 정리의 증명을 살펴보자.
-/

theorem filter_not_empty_In (n : Nat) (l : List Nat) :
    l.filter (fun x => decide (n = x)) ≠ [] → n ∈ l := by
  induction l with
  | nil => intro h; contradiction
  | cons a l ih =>
    rw [List.filter_cons]
    cases hb : decide (n = a) with
    | true =>
      -- hb : decide (n = a) = true
      intro _
      have h := of_decide_eq_true hb
      rw [h]
      exact .head l
    | false =>
      intro h
      exact .tail a (ih h)

/-!
`cases` 뒤 `true` 분기에서는 `decide (n = a)`로 경우를 나눠 얻은 등식에 라이브러리 보조정리
`of_decide_eq_true`를 명시적으로 적용한다. 가정 `decide (n = a) = true`를 `n = a`로 바꾼 뒤에야 그
등식으로 `rw`해 이 경우를 마무리할 수 있었다.

`decide (n = a)`에 더 알맞은 경우 분석 원리를 제공하는 귀납 명제를 정의하면 이 과정을 줄일 수 있다.
이 원리를 사용하면 추가로 가공해야 하는 `decide (n = a) = true` 대신 실제로 필요한 가정 `n = a`를
바로 얻는다.

`Logic`에서 도입한 용어로 이를 ‘자연수 동등성의 반영 원리’라고 부른다. 불리언 `decide (n = a)`가
명제 `n = a`에 반영된다고 말한다.
-/

inductive Reflect (P : Prop) : Bool → Prop where
  | yes : P → Reflect P true
  | no : ¬P → Reflect P false

/-!
`Reflect`는 명제 `P`와 불리언 `b`를 인수로 받는다. `P`가 `b`를 반영한다, 곧 직관적으로 둘이 동치라는
뜻이다. 정확히는 `b = true`일 때, 그리고 그때에만 `P`가 성립한다. 여기서 `P`는 매개변수이고, 두
생성자에서 값이 다른 `b`는 인덱스다.

정의에 따르면 `Reflect P true`의 증거를 만드는 유일한 방법은 `P`를 보인 뒤 `yes` 생성자를 적용하는
것이다. 이를 거꾸로 읽으면 `Reflect P true`의 증명에서 `P`의 증거를 꺼낼 수 있다.

마찬가지로 `Reflect P false`를 보이는 유일한 방법은 `¬P`의 증거에 `no` 생성자를 붙이는 것이다.

이 관찰을 활용하기 위해 먼저 `P ↔ b = true`와 `Reflect P b`가 실제로 동치임을 증명하자. 먼저
왼쪽에서 오른쪽으로의 함의를 보인다.
-/

theorem iff_reflect (P : Prop) (b : Bool) (h : P ↔ b = true) : Reflect P b := by
  cases b with
  | true =>
    apply Reflect.yes
    rw [h]
  | false =>
    apply Reflect.no
    rw [h]
    intro h'
    contradiction

/-!
오른쪽에서 왼쪽으로의 함의는 직접 증명하라.

#### 연습문제: 별 2개, 표준, 특히 유용 (reflect_iff)
-/

theorem reflect_iff (P : Prop) (b : Bool) : Reflect P b → (P ↔ b = true) := by sorry

/-!
따라서 `Reflect`는 보통의 ‘필요충분조건’ 연결자의 변형으로 볼 수 있다. `Reflect P b` 꼴의 가정이나
보조정리에 `cases`를 적용하면 `b`에 대한 경우 분석과 동시에 각 분기에 필요한 가정이 생긴다는 것이
장점이다. 첫 하위 목표에는 `P`, 두 번째 하위 목표에는 `¬P`가 주어진다.

`Reflect`로 `filter_not_empty_In`의 증명을 더 간결하게 작성해 보자.

먼저 라이브러리의 `decide_eq_true_iff : decide p = true ↔ p`를 `Reflect`로 다시 서술한다.
-/

theorem eqb_spec (m n : Nat) : Reflect (m=n) (decide (m=n)) := by
  apply iff_reflect
  rw [decide_eq_true_iff]

/-!
이제 `filter_not_empty_In`의 증명은 다음과 같다. `eqb_spec n a`의 인덱스 `decide (n = a)`는 계산이
막힌 식이므로 `cases eqb_spec n a`라고 바로 쓸 수는 없다. 그래서 먼저 증거와 목표 양쪽에서 이
불리언을 변수 `b`로 일반화한다. 목표는 `⊢`로 가리키며 `\|-`로 입력한다.
-/

theorem filter_not_empty_In' (n : Nat) (l : List Nat) :
    l.filter (fun x => decide (n = x)) ≠ [] → n ∈ l := by
  induction l with
  | nil => intro h; contradiction
  | cons a l ih =>
    rw [List.filter_cons]
    have hr := eqb_spec n a
    generalize decide (n = a) = b at hr ⊢
    cases hr with
    | yes h =>
      -- h : n = a
      intro _
      rw [h]
      exact .head l
    | no _ =>
      intro h'
      exact .tail a (ih h')

/-!
앞선 증명에서 따로 했던 불리언의 경우 분석과 `of_decide_eq_true`를 통한 변환이 여기서는 한 번의
`cases`로 합쳐진다. 차이를 직접 보려면 두 증명에서 커서를 옮겨 가며 `cases`의 첫 경우가 시작되는
시점의 증명 상태를 Infoview에서 비교해 보자.

이 발상은 Lean에 내장되어 있다. Lean이 판정할 수 있는 명제에는 타입 클래스 `Decidable`의 인스턴스가
있다. 이 인스턴스가 담고 있는 것이 바로 불리언 하나와, 그 불리언이 명제를 반영한다는 증명이다.
`decide P`가 그 불리언이다. 전술 `by_cases h : P`는 `P`로 경우를 나누어 한 분기에는 `h : P`, 다른
분기에는 `h : ¬P`를 준다. 불리언은 드러나지 않는다.
-/

example (n : Nat) (l : List Nat) :
    l.filter (fun x => decide (n = x)) ≠ [] → n ∈ l := by
  induction l with
  | nil => simp
  | cons a l ih =>
    by_cases h : n = a
    · simp [h]
    · simp [h]

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (eqb_spec_practice)

위에서처럼 `eqb_spec`를 사용하거나 `by_cases`를 사용해 다음을 증명하라. `xs`에 대한 귀납법으로
시작하면 좋다. `rw [count] at h`는 가정 `h`에서 `count`를 한 단계 펼친다.
-/

def count (n : Nat) : List Nat → Nat
  | [] => 0
  | x::xs => (if n=x then 1 else 0) + count n xs

theorem eqb_spec_practice (n : Nat) (xs : List Nat) : count n xs = 0 → n ∉ xs := by
  intro hcount
  induction xs with
  | nil => sorry
  | cons x xs ih => sorry

/-!
이 작은 예에서는 반영이 약간의 수고를 덜어 주었을 뿐이지만, 더 큰 개발에서 반영을 일관되게 사용하면
증명 스크립트가 눈에 띄게 짧고 명료해질 수 있다. 이후 장과 _Programming Language Foundations_에서 더
많은 예를 본다.

반영을 이렇게 사용하는 방식은 증명 언어이자 라이브러리인 _SSReflect_를 통해 널리 알려졌다. 이
라이브러리는 4색 정리와 파이트-톰프슨 정리 등 중요한 수학적 결과를 형식화하는 데 쓰였다. SSReflect는
소규모 반영(small-scale reflection)의 약자다. 작은 증명 단계를 불리언 계산으로 바꾸어 단순화하는 데
반영을 두루 사용한다는 뜻이다.
-/

/-!
## 추가 연습문제

#### 연습문제: 별 3개, 표준, 특히 유용 (nostutter_defn)

성질을 귀납적으로 정의하는 능력은 이 과정에서 계속 필요하다. 이번 문제는 도움 없이 풀어 보자.

같은 원소가 연이어 나타나는 리스트를 ‘더듬는다’고 하자. 이는 중복 원소가 있다는 것과 다르다. 예를
들어 `[1,4,1]`에는 `1`이 두 번 있지만 연속하지 않으므로 더듬지 않는다. `NoStutter mylist`는
`mylist`가 더듬지 않는다는 뜻이다. `NoStutter`를 귀납적으로 정의하라.
-/

inductive NoStutter : List α → Prop
-- 여기에 작성한다.

/-!
아래의 각 테스트가 통과하는지 확인하라. 제시한 증명이 자신의 정의에 맞지 않으면 바꿔도 된다. 다른
정의도 올바를 수 있으며, 그에 따라 예제의 증명도 달라질 수 있다. 제시한 증명에는 여러 형태의
`NoStutter` 정의에 대응하기 위해 전술을 조합하는 표기가 쓰였다. 보통은 그대로 쓸 수 있지만, 좀 더
기본적인 전술로 직접 증명해도 된다.

앞의 세 테스트에는 다음을 쓴다.

```
by repeat first | constructor | decide
```

마지막 테스트에는 다음을 쓴다.

```
by
  intro h
  repeat first | contradiction | cases ‹NoStutter _›
```

`first | t₁ | t₂`는 `t₁`을 시도하고 실패하면 `t₂`를 시도한다. `repeat`는 더 적용할 수 없을 때까지
되풀이한다. `‹NoStutter _›`는 문맥에서 이런 꼴의 가정을 찾아 가리키며, 괄호는 `\f<`와 `\f>`로
입력한다.
-/

example : NoStutter [3,1,4,1,5,6] := by sorry
example : NoStutter ([] : List Nat) := by sorry
example : NoStutter [5] := by sorry
example : ¬NoStutter [3,1,1,4] := by sorry

/-!
#### 연습문제: 별 4개, 심화 (filter_challenge)

`Poly` 장에서 정의했고 Lean에는 `List.filter`로 들어 있는 `filter`가 추상적인 명세를 만족함을
증명하자. 명세를 말로 풀면 다음과 같다.

리스트 `l`이 `a`와 `b`의 원소를 빠짐없이 담고, 두 리스트 각각에서의 순서를 보존하면서 원소들이 서로
섞여 나타날 수 있을 때 `l`을 두 리스트의 ‘순서를 보존하는 병합’이라고 한다. 예를 들어

```
[1,4,6,2,3]
```

위 리스트는 다음 두 리스트를 순서대로 병합한 결과다.

```
[1,6,2]
```

그리고

```
[4,3]
```

타입 `α`, 함수 `test : α → Bool`, `List α` 타입의 리스트 `l`이 있다고 하자. `l`은 `a`와 `b`의 순서를
보존하는 병합이고, `a`의 모든 원소는 `test`를 만족하며 `b`의 어떤 원소도 만족하지 않는다고 하자.
그러면 `l.filter test = a`다.

먼저 한 리스트가 두 리스트의 병합이라는 관계부터 정의하라. `Merge a b l`이 `l`은 `a`와 `b`의
병합이라는 뜻이 되어야 한다. 재귀 함수 대신 귀납적 관계로 정의해야 한다.
-/

inductive Merge : List α → List α → List α → Prop
-- 여기에 작성한다.

theorem merge_filter (test : α → Bool) (l a b : List α) :
    Merge a b l → (∀ x ∈ a, test x = true) → (∀ x ∈ b, test x = false) → l.filter test = a := by sorry

/-!
#### 연습문제: 별 5개, 심화, 선택 (filter_challenge_2)

`filter`의 동작은 이렇게도 설명할 수 있다. `l`의 부분 수열 중 모든 원소에서 `test`가 `true`가 되는
것만 살펴보면, `l.filter test`는 그중 가장 길다. 이 주장을 형식화하고 증명하라.

먼저 `candidate`가 `l`의 그런 부분 수열 중 가장 길다는 말의 뜻을 정의한다.
-/

def LongestPassingSubsequence (test : α → Bool) (l candidate : List α) : Prop := by sorry

theorem filter_challenge_2 (test : α → Bool) (l : List α) :
    LongestPassingSubsequence test l (l.filter test) := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (palindromes)

회문은 앞에서 읽으나 뒤에서 읽으나 같은 수열이다.

할 일은 다음과 같다.

  - `List α` 위에서 회문을 나타내는 귀납 명제 `Pal`을 정의하라. 힌트: 세 가지 경우가 필요하다.
  - `pal_app_rev`를 증명하라. `∀ l, Pal (l ++ l.reverse)`라는 명제다.
  - `pal_rev`를 증명하라. `∀ l, Pal l → l = l.reverse`라는 명제다.

추가로, 다음 타입의 생성자 하나만 갖는 다른 정의를 사용해 같은 정리들을 증명해 보라.

```
∀ l, l = l.reverse → Pal l
```
-/

inductive Pal : List α → Prop
-- 여기에 작성한다.

theorem pal_app_rev (l : List α) : Pal (l++l.reverse) := by sorry
theorem pal_rev (l : List α) : Pal l → l = l.reverse := by sorry

/-!
#### 연습문제: 별 5개, 표준, 선택 (palindrome_converse)

여기서도 역방향은 출발점으로 삼을 증거가 부족해 훨씬 어렵다. 앞 문제에서 작성한 `Pal` 정의를 사용해
`∀ l, l = l.reverse → Pal l`을 증명하라.
-/

theorem palindrome_converse (l : List α) : l = l.reverse → Pal l := by sorry

/-!
#### 연습문제: 별 4개, 심화, 선택 (NoDup)

`Logic` 장에서 정의한 `In`을 떠올려 보자. `In`은 값 `x`가 리스트 `l`에 적어도 한 번 나타난다는
성질이다. 여기서는 `recIn`이라는 이름으로 다시 적는다.
-/

def recIn (x : α) : List α → Prop
  | [] => False
  | h::t => h = x ∨ recIn x t

/-!
먼저 `recIn`이나 Lean의 `x ∈ l`을 이용해 `disjoint xs ys`를 정의하라. `xs`와 `ys`가 타입 `α`의
원소를 담은 리스트이고 두 리스트에 공통 원소가 없을 때, 그리고 그때에만 증명할 수 있어야 한다.
-/

def disjoint (xs ys : List α) : Prop := by sorry

/-!
다음으로 같은 성질을 이용해 귀납 명제 `NoDup l`을 정의하라. 타입 `α`의 원소를 담은 리스트 `l`에서
서로 다른 위치의 원소들이 모두 다를 때, 그리고 그때에만 성립해야 한다. 예를 들어 `NoDup [1,2,3,4]`와
`NoDup ([] : List Bool)`은 증명할 수 있어야 하고, `NoDup [1,2,1]`과 `NoDup [true,true]`는 증명할 수
없어야 한다.
-/

inductive NoDup : List α → Prop
-- 여기에 작성한다.

/-!
마지막으로 `disjoint`, `NoDup`, 리스트 연결 연산 `++` 사이의 관계를 나타내는 흥미로운 정리를 하나
이상 서술하고 증명하라.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 5개, 심화, 선택 (pigeonhole_principle)

비둘기집 원리는 셈에 관한 기초적인 사실이다. `n`개의 비둘기집에 `n`개보다 많은 물건을 나눠 넣으면
적어도 한 집에는 두 개 이상이 들어간다. 종종 그렇듯 이 자명해 보이는 사실을 증명하려면 상당한 도구가
필요하다. 이제 우리에게는 그 도구가 있다.

먼저 쉽고 유용한 보조정리를 하나 증명하라.
-/

theorem in_split (x : α) (l : List α) : x ∈ l → ∃ a b, l = a ++ x :: b := by sorry

/-!
이제 `Repeats l`이 `l`에 두 번 이상 등장하는 타입 `α`의 원소가 하나 이상 있다는 뜻이 되도록 성질
`Repeats`를 정의하라.
-/

inductive Repeats : List α → Prop
-- 여기에 작성한다.

/-!
비둘기집 원리를 다음과 같이 형식화할 수 있다. `b`는 비둘기집에 붙인 표지들의 리스트이고 `a`는
물건마다 배정한 표지들의 리스트라고 하자. 물건이 표지보다 많으면 적어도 두 물건이 같은 표지를
배정받는다. 즉 `a`에 중복이 있어야 한다.

배중률 가정 `em`에서 원소 포함 여부의 판정 가능성, 즉 `∀ x l, x ∈ l ∨ x ∉ l`을 얻어 쓰면 훨씬 쉽게
증명할 수 있다. 하지만 판정 가능성을 가정하지 않고도 증명할 수 있다. 그렇게 증명하면 `em` 가정도
필요 없다. Lean 라이브러리에는 배중률이 `Classical.em`이라는 정리로 들어 있다. 여기서는 증명의
어디에서 배중률을 쓰는지 드러나도록 가정으로 따로 두었다. 증명은 `a`에 대한 귀납법으로 시작하면
좋다. 무엇을 일반화해야 할지 생각해 보자.
-/

theorem pigeonhole_principle (em : ∀ P : Prop, P ∨ ¬P) (a b : List α) :
    (∀ x ∈ a, x ∈ b) → b.length < a.length → Repeats a := by
  induction a generalizing b with
  | nil => sorry
  | cons x xs ih => sorry

/-!
### 종합 연습문제: 검증된 정규 표현식 매처

이제 정규 표현식과 다형 리스트 사이의 일치 관계가 정의되어 있다. 이를 써서 주어진 문자열이 정규
표현식과 일치함을 직접 증명할 수 있지만, 일치 여부를 실행해서 자동으로 판정하는 프로그램은 아직
없다.

일치 증거를 만드는 귀납 규칙 하나하나를, 정규 표현식에 재귀하면서 그 관계를 반영하는 함수의 각
경우로 옮기면 될 것 같다. 문제는 그런 함수를 정규 표현식에 대한 구조적 재귀로 작성하는 일이 단순하지
않다는 것이다. 규칙 `starApp`의 전제에 똑같은 표현식 `star r`이 다시 나오기 때문이다. 그러면 Lean은
함수가 항상 종료한다는 것을 받아들이지 않는다.

고도로 최적화한 매처는 흔히 정규 표현식을 상태 기계로 변환한 뒤 기계가 문자열을 받아들이는지
판정한다. 하지만 상태 기계 같은 별도의 자료형을 정의하고 관리하지 않고도 문자열과 정규 표현식만으로
일치를 판정할 수 있다. 여기서는 그런 알고리즘을 구현하고 그 결과가 일치 관계를 반영함을 검증한다.

구현할 매처는 `UInt8` 타입의 바이트 리스트로 표현한 문자열을 다룬다. ASCII 문자의 바이트 값은 그
문자의 코드와 같다.
-/

abbrev Input := List UInt8

example : 'c'.toUInt8 = 99 := rfl

/-!
Lean에 내장된 `String` 타입은 리스트가 아니다. 텍스트의 UTF-8 바이트를 배열에 담아 둔다. 여기서는
기존 일치 관계를 그대로 적용하기 위해 바이트 리스트로 문자열을 나타낸다.

바이트 리스트에만 국한하지 않고 다형 리스트용 매처를 정의할 수도 있다. 이 알고리즘은 리스트 원소의
동등성을 검사해야 하므로, 그런 경우에는 `DecidableEq α` 인스턴스를 함께 받아야 한다. 이후의 정의와
정리, 증명을 그 설정으로 일반화하는 것은 다소 번거롭지만 가능하다.

매처의 올바름을 증명할 때는 매칭 함수 자체의 성질과 그 함수에 의존하지 않는 `Matches` 관계의 성질을
함께 사용한다. 후자부터 증명해 두자. 대부분은 간단해서 증명을 제시했고, 몇 가지 핵심 보조정리는 직접
풀도록 남겨 두었다.

증명할 수 있는 모든 `Prop`은 `True`와 동치다.
-/

theorem provable_equiv_true (h : P) : P ↔ True := ⟨fun _ => trivial, fun _ => h⟩

/-!
부정을 증명할 수 있는 모든 `Prop`은 `False`와 동치다.
-/

theorem not_equiv_false (h : ¬P) : P ↔ False := ⟨h,False.elim⟩

/-!
`emptySet`은 어떤 문자열과도 일치하지 않는다.
-/

theorem null_matches_none (s : List UInt8) : Matches s .emptySet ↔ False :=
  not_equiv_false (fun h => nomatch h)

/-!
`eps`는 빈 문자열하고만 일치한다.
-/

theorem empty_matches_eps (s : List UInt8) : Matches s .eps ↔ s = [] := by
  constructor
  · intro h; cases h; rfl
  · rintro rfl; exact .eps

/-!
`eps`는 비어 있지 않은 어떤 문자열과도 일치하지 않는다. 여기서는 문자열 `a::s`가 변수가 아니므로
`cases` 대신 앞의 보조정리를 쓴다.
-/

theorem empty_nomatch_ne (a : UInt8) (s : List UInt8) : Matches (a::s) .eps ↔ False := by
  rw [empty_matches_eps]
  simp

/-!
`char a`는 `a`와 다른 문자로 시작하는 문자열과 일치하지 않는다.
-/

theorem char_nomatch_char (a b : UInt8) (s : List UInt8) (hne : b ≠ a) : Matches (b::s) (.char a) ↔ False :=
  not_equiv_false (fun h => hne (List.cons.inj (matches_char_eq h)).1)

/-!
`char a`가 비어 있지 않은 문자열과 일치하면 그 문자열의 꼬리는 비어 있다.
-/

theorem char_eps_suffix (a : UInt8) (s : List UInt8) : Matches (a::s) (.char a) ↔ s = [] := by
  constructor
  · intro h
    exact (List.cons.inj (matches_char_eq h)).2
  · rintro rfl; exact .char _

/-!
`app r u`가 문자열 `s`와 일치할 필요충분조건은 `s = x ++ y`이면서 `x`가 `r`과, `y`가 `u`와 일치하는
분할이 존재하는 것이다.
-/

theorem app_exists {r u : RegExp α} {s : List α} :
    Matches s (.app r u) ↔ ∃ x y, s = x++y ∧ Matches x r ∧ Matches y u := by
  constructor
  · intro h; cases h with | app hx hy => exact ⟨_,_,rfl,hx,hy⟩
  · rintro ⟨x,y,rfl,hx,hy⟩; exact .app hx hy

/-!
#### 연습문제: 별 3개, 표준, 선택 (app_ne)

`app r u`가 `a::s`와 일치할 필요충분조건은 다음 두 경우 중 하나다. `r`이 빈 문자열과 일치하고
`a::s`가 `u`와 일치하거나, `s = x ++ y`로 나누어 `a::x`가 `r`과, `y`가 `u`와 일치한다.

매칭 함수와 무관한 관계 자체의 성질이지만 매처 설계의 핵심이다. 시간을 들여 이해한 다음 증명하고,
뒤에서 어떻게 쓰이는지 살펴보자.
-/

theorem app_ne (a : UInt8) (s : List UInt8) (r u : RegExp UInt8) :
    Matches (a::s) (.app r u) ↔ (Matches [] r ∧ Matches (a::s) u) ∨
      ∃ x y, s = x++y ∧ Matches (a::x) r ∧ Matches y u := by sorry

/-!
`s`가 `union r u`와 일치할 필요충분조건은 `s`가 `r` 또는 `u`와 일치하는 것이다.
-/

theorem union_disj (s : List α) (r u : RegExp α) :
    Matches s (.union r u) ↔ Matches s r ∨ Matches s u := by
  constructor
  · intro h
    cases h with
    | unionL h => exact .inl h
    | unionR h => exact .inr h
  · intro h
    exact h.elim Matches.unionL Matches.unionR

/-!
#### 연습문제: 별 3개, 표준, 선택 (star_ne)

`a::s`가 `star r`과 일치할 필요충분조건은 `s = x ++ y`로 나누어 `a::x`가 `r`과, `y`가 `star r`과
일치하는 것이다. `app_ne`만큼 중요한 성질이므로 이해하고 증명한 뒤 기억해 두자.

힌트: 귀납법이 필요하다. 귀납적으로 증명할 `Prop`의 후보가 많아 보이지만, 여기서는 `↔`를 두 함의로
나누고 한 방향을 `Matches (a::s) (.star r)`의 증거에 대한 귀납법으로 증명해야 한다. 반대 방향은
귀납법 없이 증명할 수 있다.

필요한 성질에 귀납법을 적용하려면 `generalize`를 사용해 `Matches (a::s) (.star r)`를 일반 변수에
관한 `Prop`으로 다시 표현해야 한다. 이번에는 두 인덱스를 모두 일반화해야 한다.
`generalize e₁ : ... = s', e₂ : ... = u at h`처럼 등식을 쉼표로 이어 한 번에 할 수 있다.
-/

theorem star_ne (a : UInt8) (s : List UInt8) (r : RegExp UInt8) :
    Matches (a::s) (.star r) ↔ ∃ x y, s = x++y ∧ Matches (a::x) r ∧ Matches y (.star r) := by sorry

/-!
매처의 정의에는 재귀 함수 두 개가 들어간다. 첫 번째 함수는 정규 표현식 `r`을 받아 `r`이 빈 문자열과
일치하는지를 반영하는 값을 계산한다. 이 함수는 다음 성질을 만족한다.
-/

def refl_matches_eps (m : RegExp UInt8 → Bool) := ∀ r, Reflect (Matches [] r) (m r)

/-!
#### 연습문제: 별 2개, 표준, 선택 (match_eps)

주어진 정규 표현식이 빈 문자열과 일치하는지 검사하도록 `match_eps`의 정의를 완성하라.
-/

def match_eps : RegExp UInt8 → Bool := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (match_eps_refl)

이제 `match_eps`가 정규 표현식과 빈 문자열의 일치 여부를 올바르게 검사함을 증명하라. 힌트: 생성자
`Reflect.yes`와 `Reflect.no`를 사용하라. `Matches [] r` 같은 가정을 반박할 때 `cases`는 문자열
`[]`에서 막힐 수 있다. 그럴 때는 위의 보조정리들이나 `generalize`가 도움이 된다.
-/

theorem match_eps_refl : refl_matches_eps match_eps := by sorry

/-!
이후 정의할 함수들은 `match_eps`를 사용한다. 그러나 그 함수들의 성질을 증명할 때 `match_eps`에 대해
필요한 사실은 `match_eps_refl`뿐이다.

매처의 핵심 연산은 정규 표현식의 도함수를 차례로 만드는 것이다. 문자 `a`에 대한 정규 표현식 `r`의
도함수는 `a`로 시작하면서 `r`과 일치하는 각 문자열에서 맨 앞의 `a`를 떼어 낸 나머지 문자열들과
정확히 일치하는 정규 표현식이다. 즉 다음 관계를 만족하면 `r'`를 `a`에 대한 `r`의 도함수라고 한다.
-/

def is_der (r : RegExp UInt8) (a : UInt8) (r' : RegExp UInt8) := ∀ s, Matches (a::s) r ↔ Matches s r'

/-!
함수 `d`가 문자 `a`와 정규 표현식 `r`을 받아 `a`에 대한 `r`의 도함수를 계산하면, `d`가 문자열에 대한
도함수를 구한다고 말한다. 다시 말해 `d`는 다음 성질을 만족한다.
-/

def derives (d : UInt8 → RegExp UInt8 → RegExp UInt8) := ∀ a r, is_der r a (d a r)

/-!
#### 연습문제: 별 3개, 표준, 선택 (derive)

도함수를 구하는 `derive`를 정의하라. 자연스러운 구현 방법은 특정 경우에 `match_eps`를 사용해 필요한
부분 정규 표현식이 빈 문자열과 일치하는지 검사하는 것이다.
-/

def derive : UInt8 → RegExp UInt8 → RegExp UInt8 := by sorry

/-!
`derive`는 다음 테스트를 통과해야 한다. 각 테스트는 매처가 계산할 식과 반환해야 하는 최종 값이
같음을 서술한다. 각 테스트의 주석에는 해당 계산이 반영하는 일치 관계를 적어 두었다. `match_eps`와
`derive`를 정의하고 나면 모두 `rfl`로 증명될 것이다.
-/

def c : UInt8 := 99
def d : UInt8 := 100

-- "c"가 emptySet에 매칭되는가?
example : match_eps (derive c .emptySet) = false := by sorry
-- "c"가 char c에 매칭되는가?
example : match_eps (derive c (.char c)) = true := by sorry
-- "c"가 char d에 매칭되는가?
example : match_eps (derive c (.char d)) = false := by sorry
-- "c"가 app (char c) eps에 매칭되는가?
example : match_eps (derive c (.app (.char c) .eps)) = true := by sorry
-- "c"가 app eps (char c)에 매칭되는가?
example : match_eps (derive c (.app .eps (.char c))) = true := by sorry
-- "c"가 star (char c)에 매칭되는가?
example : match_eps (derive c (.star (.char c))) = true := by sorry
-- "cd"가 app (char c) (char d)에 매칭되는가?
example : match_eps (derive d (derive c (.app (.char c) (.char d)))) = true := by sorry
-- "cd"가 app (char d) (char c)에 매칭되는가?
example : match_eps (derive d (derive c (.app (.char d) (.char c)))) = false := by sorry

/-!
#### 연습문제: 별 4개, 표준, 선택 (derive_corr)

`derive`가 항상 올바른 도함수를 구한다는 것을 증명하라.

힌트: 한 가지 방법은 `r`에 귀납법을 적용하는 것이다. 적절한 항을 일반화해 어떤 성질에 귀납법을
적용할지 신중하게 골라야 한다. `is_der` 자체가 모든 `s`에 관한 명제이므로 `s`를 너무 일찍 도입하지
않는다.

힌트: `derive`의 정의에서 특정 정규 표현식 `r`에 `match_eps`를 적용했다면, `r`에 `match_eps_refl`을
적용하고 결과에 `cases`를 써 보라. 그러면 `r`이 빈 문자열과 일치한다는 가정과 일치하지 않는다는
가정을 각 경우에 얻는다. `filter_not_empty_In'`에서처럼 먼저 불리언을 일반화한다.
`have hr := match_eps_refl r` 다음에 `generalize match_eps r = b at hr ⊢`를 쓰면 된다.

힌트: 위의 보조정리를 활용하면 작업을 크게 줄일 수 있다. 특히 논리적 동치인 보조정리로 `rw`하면
복잡한 정규 표현식에 대한 `Prop`, 예를 들어 `Matches s (.union r u)`를 단순한 정규 표현식들에 관한
명제의 조합 `Matches s r ∨ Matches s u`로 바꿀 수 있다. `rw`에는 `=`뿐 아니라 `↔`도 쓸 수 있다.
그러면 많은 귀납 단계에서 `intro`, `cases`, `obtain`으로 자연스럽게 추론할 수 있다.
-/

theorem derive_corr : derives derive := by sorry

/-!
매처는 `derive`를 사용해 정의한다. 하지만 매처의 성질을 증명할 때 `derive`에 대해 쓸 성질은
`derive_corr`뿐이다.

함수 `m`이 문자열 `s`와 정규 표현식 `r`을 받아 `r`이 `s`와 일치하는지를 반영하는 값을 계산하면 정규
표현식의 일치를 판정한다고 한다. 곧 `m`은 다음 성질을 만족한다.
-/

def matches_regex (m : Input → RegExp UInt8 → Bool) := ∀ s r, Reflect (Matches s r) (m s r)

/-!
#### 연습문제: 별 2개, 표준, 선택 (regex_match)

정규 표현식의 일치를 판정하도록 `regex_match`의 정의를 완성하라.
-/

def regex_match : Input → RegExp UInt8 → Bool := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (regex_match_correct)

마지막으로 `regex_match`가 실제로 정규 표현식의 일치를 판정함을 증명하라.

힌트: `regex_match`의 정의에서 `r`에 `match_eps`를 적용했다면, `r`에 `match_eps_refl`을 적용하라. 그
결과가 `r`과 빈 문자열의 일치 여부를 반영한다는 사실을 얻는다.

힌트: `regex_match`의 정의에서 문자 `x`와 정규 표현식 `r`에 `derive`를 적용했다면, `x`와 `r`에
`derive_corr`를 적용하라. `Matches s (derive x r)`에서 `Matches (x::s) r`을 얻을 수 있고 반대 방향도
얻을 수 있다.
-/

theorem regex_match_correct : matches_regex regex_match := by sorry

end LF.IndProp
