import SoftwareFoundation.«01_LF».ch02_Induction
import SoftwareFoundation.«01_LF».ch04_Poly

/-!
# 06. Logic: Lean의 논리
-/

namespace LF.Logic

open LF.Basics (even odd eqb leb)
open LF.Induction (double)
open LF.Poly (rev app map)

/-!
## 들어가며

지금까지 수학적 주장을 담은 명제와 그 명제가 참이라는 근거인 증명을 여러 차례 살펴봤다. 특히 등식
(`e1 = e2`), 함의(`P → Q`), 한정사를 쓴 명제(`∀ x, P x`)를 자주 다뤘다. 이번 장에서는 그 밖의 익숙한 논리적
추론을 Lean으로 표현하고 증명해 보자.

먼저 Lean이 수학적 주장을 어떻게 다루는지 짚고 넘어가자. Lean은 타입이 있는 언어이므로 올바른 식에는 저마다
타입이 있다. 논리적 주장도 마찬가지다. Lean에서 증명하려는 문장의 타입은 명제의 타입인 `Prop`이다. `#check`
명령으로 확인해 보자.
-/

#check ∀ n m : Nat, n + m = m + n
-- ==> ∀ (n m : Nat), n + m = m + n : Prop

/-!
문법에 맞게 쓴 명제라면 참이든 거짓이든 Lean에서 그 타입은 `Prop`이다.

명제라는 사실과 그 명제를 증명할 수 있다는 사실은 별개다.
-/

#check (2 = 2 : Prop)
#check (3 = 2 : Prop)
#check (∀ n : Nat, n = 2 : Prop)

/-!
Lean에서 명제는 타입을 가질 뿐 아니라 다른 값처럼 다룰 수 있는 일급 객체다.

지금까지 명제를 주로 만난 곳은 `theorem`과 `example` 선언이었다.
-/

example : 2 + 2 = 4 := rfl

/-!
명제는 다른 곳에도 쓸 수 있다. 다른 식에 이름을 붙이듯 `def`로 명제에 이름을 붙일 수 있다.
-/

def plusClaim : Prop := 2 + 2 = 4

#check (plusClaim : Prop)

/-!
그러고 나면 명제가 필요한 곳에 이 이름을 쓸 수 있다. 예를 들어 `theorem`이나 `example` 선언에서 증명할 주장으로
쓸 수 있다.
-/

example : plusClaim := rfl

/-!
매개변수를 받는 명제도 정의할 수 있다. 어떤 타입의 인수를 받아 명제를 돌려주는 함수다.

예를 들어 다음 함수는 수를 받아 그 수가 3과 같다는 명제를 돌려준다.
-/

def isThree (n : Nat) : Prop := n = 3

#check (isThree : Nat → Prop)

/-!
Lean에서는 명제를 반환하는 함수가 인수의 성질을 정의한다고 말한다.

예를 들어 단사 함수라는 익숙한 개념도 다음과 같이 다형적인 성질로 정의할 수 있다.
-/

def Injective {α β : Type} (f : α → β) : Prop := ∀ x y, f x = f y → x = y

example : Injective Nat.succ := by
  intro x y h
  injection h

/-!
익숙한 등호 `=`도 인수 두 개를 받아 `Prop`을 반환하는 함수다.

`n = m`은 `Eq n m`을 읽기 쉽게 적은 표기다. `Eq`는 Lean의 핵심 라이브러리에 정의되어 있다.

`Eq`는 어떤 타입의 원소에도 적용할 수 있는 다형 함수다.
-/

#check @Eq
-- ==> @Eq : {α : Sort u_1} → α → α → Prop

/-!
여기서 `Eq` 대신 `@Eq`를 쓴 이유가 있다. `Eq`의 타입 인수 `α`는 암시적 인수다. `@`를 붙이면 암시적 인수까지
드러나서 `Eq`의 전체 타입을 볼 수 있다. `Sort u_1`은 `Prop`과 모든 `Type`을 아우른다.
-/

/-!
## 논리 연결사

### 논리곱

두 명제 `A`와 `B`의 논리곱(‘그리고’)은 `A ∧ B`라고 쓴다. `A`와 `B`가 모두 참이라는 뜻이다. `∧`는 `\and`로 입력한다.

논리곱을 증명하려면 먼저 `constructor` 전술을 적용한다. 그러면 각 명제에 하나씩 두 개의 하위 목표가 생긴다.
-/

theorem and_example : 3 + 4 = 7 ∧ 2 * 2 = 4 := by
  constructor
  · rfl  -- 3 + 4 = 7
  · rfl  -- 2 * 2 = 4

/-!
임의의 명제 `A`와 `B`가 각각 참이라고 가정하면 `A ∧ B`도 참이라고 결론 내릴 수 있다. Lean 라이브러리의
`And.intro`가 바로 이 역할을 하는 함수다.
-/

#check @And.intro
-- ==> @And.intro : ∀ {a b : Prop}, a → b → a ∧ b

/-!
전제가 있는 정리를 목표에 적용하면 전제 하나당 하위 목표가 하나씩 생긴다. 따라서 `And.intro`를 적용해도
`constructor`와 같은 효과를 얻는다.
-/

theorem and_example' : 3 + 4 = 7 ∧ 2 * 2 = 4 := by
  apply And.intro
  · rfl  -- 3 + 4 = 7
  · rfl  -- 2 * 2 = 4

/-!
양쪽 증명이 모두 짧다면 익명 생성자 괄호로 쌍을 바로 적어도 된다. 괄호는 `\<`와 `\>`로 입력한다. 논리곱이 필요한
자리에서 `⟨p, q⟩`는 `And.intro p q`를 뜻한다.
-/

example : 3 + 4 = 7 ∧ 2 * 2 = 4 := ⟨rfl, rfl⟩

/-!
#### 연습문제: 별 2개, 표준 (and_exercise)
-/

theorem and_exercise (n m : Nat) : n + m = 0 → n = 0 ∧ m = 0 := by
  sorry

/-!
같은 사실에 `plus_is_O`라는 이름도 붙여 둔다.
-/

theorem plus_is_O (n m : Nat) : n + m = 0 → n = 0 ∧ m = 0 := and_exercise n m

/-!
여기까지는 논리곱을 증명하는 방법이었다. 반대로 논리곱을 가정으로 삼아 다른 명제를 증명하려면 `obtain` 전술로
가정을 분해한다.

증명 문맥에 `A ∧ B` 형태의 가정 `h`가 있을 때 `obtain ⟨ha, hb⟩ := h`를 쓰면 `h` 자리에 새 가정 두 개가 생긴다. `ha`는
`A`가 참이라는 가정이고, `hb`는 `B`가 참이라는 가정이다.
-/

theorem and_example2 (n m : Nat) (h : n = 0 ∧ m = 0) : n+m = 0 := by
  obtain ⟨hn, hm⟩ := h
  rw [hn, hm]

/-!
`h`를 분해하지 않고 `h.1`과 `h.2`(또는 `h.left`와 `h.right`)로 두 부분을 꺼낼 수도 있다. `And`도 생성자가 `intro` 하나인
귀납 타입이므로 `cases` 전술도 쓸 수 있다.
-/

example (n m : Nat) (h : n = 0 ∧ m = 0) : n+m = 0 := by
  rw [h.1, h.2]

example (n m : Nat) (h : n = 0 ∧ m = 0) : n+m = 0 := by
  cases h with
  | intro hn hm => rw [hn, hm]

/-!
다른 경우와 마찬가지로 `h`를 도입한 뒤 따로 분해하는 대신, `rintro`에 패턴을 써서 도입하는 자리에서 바로 분해해도
된다.
-/

theorem and_example2' (n m : Nat) : n = 0 ∧ m = 0 → n+m = 0 := by
  rintro ⟨hn, hm⟩
  rw [hn, hm]

/-!
`n = 0`과 `m = 0`을 굳이 논리곱 하나로 묶을 필요가 있을까? 정리를 다음처럼 두 개의 독립된 전제로 쓸 수도 있다.
-/

theorem and_example2'' (n m : Nat) (hn : n = 0) (hm : m = 0) : n+m = 0 := by
  rw [hn, hm]

/-!
이 정리에서는 두 방식 모두 괜찮다. 하지만 긴 증명의 중간 단계에서 논리곱 형태의 가정이 자주 생기므로 이를 다루는
방법은 알아야 한다. 간단한 예를 보자. `and_exercise`를 가정에 적용하고 그 결과를 한 번에 분해한다.
-/

theorem and_example3 (n m : Nat) (h : n+m = 0) : n*m = 0 := by
  obtain ⟨hn, hm⟩ := and_exercise n m h
  rw [hn, Nat.zero_mul]

/-!
`A ∧ B`를 알고 있지만 당장은 `A` 또는 `B` 하나만 필요할 때도 흔하다. 이때 `obtain`이나 `rintro`에서 필요 없는 쪽에 밑줄
패턴 `_`을 쓰면 이름을 붙이지 않고 넘어간다.
-/

theorem proj1 (P Q : Prop) : P ∧ Q → P := by
  rintro ⟨hp, _⟩
  exact hp

/-!
이 정리와 다음 정리에 해당하는 라이브러리 정리는 `And.left`와 `And.right`다.

#### 연습문제: 별 1개, 표준, 선택 (proj2)
-/

theorem proj2 (P Q : Prop) : P ∧ Q → Q := by
  sorry

/-!
여러 명제를 논리곱으로 묶을 때는 순서나 괄호의 위치를 바꿔야 할 때도 있다. 다음 교환법칙과 결합법칙의 증명에서 그 예를
볼 수 있다.
-/

theorem and_commut (P Q : Prop) : P ∧ Q → Q ∧ P := by
  rintro ⟨hp, hq⟩
  constructor
  · exact hq  -- left
  · exact hp  -- right

/-!
#### 연습문제: 별 1개, 표준 (and_assoc)

결합법칙을 증명한다. 힌트: 패턴은 중첩할 수 있다. `rintro ⟨hp, ⟨hq, hr⟩⟩`로 시작하면 가정 `P ∧ (Q ∧ R)`이 `hp : P`,
`hq : Q`, `hr : R`로 분해된다. `∧`는 오른쪽으로 결합하므로 `⟨hp, hq, hr⟩`라고 써도 뜻이 같다.
-/

theorem and_assoc (P Q R : Prop) : P ∧ (Q ∧ R) → (P ∧ Q) ∧ R := by
  sorry

/-!
중위 표기 `∧`는 `And A B`를 읽기 쉽게 쓴 것이다. Lean 연산자 `And`는 명제 두 개를 받아 명제 하나를 돌려준다.
-/

#check (And : Prop → Prop → Prop)

/-!
### 논리합

또 하나의 중요한 연결사는 논리합(‘또는’)이다. 두 명제 중 `A`나 `B` 어느 하나라도 참이면 `A ∨ B`가 참이다. `\or`로
입력하는 이 중위 표기는 `Or A B`를 뜻하고 `Or`의 타입은 `Prop → Prop → Prop`이다.

논리합을 가정으로 사용하려면 경우를 나누어 증명한다. `Nat` 같은 데이터 타입에서처럼 `cases`나 `obtain`으로 직접 경우를
나누거나, `rintro` 패턴으로 도입하는 자리에서 나눌 수 있다.
-/

theorem factor_is_O (n m : Nat) : n = 0 ∨ m = 0 → n * m = 0 := by
  -- 이 패턴은 `n = 0 ∨ m = 0`을 두 경우로 나눈다.
  rintro (hn | hm)
  · -- 이 경우에는 `n = 0`이다.
    rw [hn, Nat.zero_mul]
  · -- 이 경우에는 `m = 0`이다.
    rw [hm]
    rfl

/-!
예제에서 보듯 `A ∨ B`를 경우에 따라 나누면 두 개의 목표를 각각 증명해야 한다. 첫 번째에서는 `A`를 가정하고, 두 번째에서는
`B`를 가정해 같은 결론을 보인다.

경우 분석 패턴 `(hn | hm)`으로 각 하위 목표에 새로 도입하는 가정의 이름을 정할 수 있다. `cases`를 쓸 때는 분기에 `Or`의
생성자 이름인 `inl`과 `inr`을 적는다.
-/

example (n m : Nat) (h : n = 0 ∨ m = 0) : n * m = 0 := by
  cases h with
  | inl hn => rw [hn, Nat.zero_mul]
  | inr hm => rw [hm]; rfl

/-!
반대로 논리합이 참임을 보이려면 어느 한쪽이 참임을 보이면 된다. `left`는 왼쪽 명제를, `right`는 오른쪽 명제를 새 증명
목표로 삼는다. 우선 간단한 예를 보자.
-/

theorem or_intro_l (P Q : Prop) : P → P ∨ Q := by
  intro hp
  left
  exact hp

/-!
이번에는 `left`와 `right`가 모두 필요한 예다.
-/

theorem zero_or_succ (n : Nat) : n = 0 ∨ n = Nat.succ (Nat.pred n) := by
  cases n with
  | zero => left; rfl
  | succ n => right; rfl

/-!
증명 항으로는 생성자가 `left`와 `right`에 대응한다. `p`가 `P`의 증명이면 `Or.inl p`는 `P ∨ Q`의 증명이고, `q`가 `Q`의
증명이면 `Or.inr q`가 `P ∨ Q`의 증명이다.

#### 연습문제: 별 2개, 표준 (mult_is_O)
-/

theorem mult_is_O (n m : Nat) : n * m = 0 → n = 0 ∨ m = 0 := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (or_commut)
-/

theorem or_commut (P Q : Prop) : P ∨ Q → Q ∨ P := by
  sorry

/-!
### 거짓과 부정

지금까지는 덧셈의 교환법칙이나 리스트 이어 붙이기의 결합법칙처럼 어떤 성질이 성립한다는 명제를 주로 증명했다. 때로는 어떤
명제가 참일 수 없음을 보이고 싶다. 이런 주장은 부정 연산자 `¬`로 표현한다. `¬`는 `\not`으로 입력한다.

부정이 어떻게 작동하는지 이해하려면 Tactics 장의 폭발 원리를 떠올려 보자. 모순을 가정하면 어떤 명제든 이끌어 낼 수 있다는
원리다.

이렇게 생각하면 `¬P`(‘`P`가 아니다’)를 `∀ Q, P → Q`로 정의할 수 있다.

Lean이 택한 정의는 이와 동치지만 모양이 조금 다르다. `¬P`는 `P → False`다. 여기서 `False`는 증명할 수 없는 특정한 명제로,
생성자가 하나도 없는 귀납 타입으로 정의되어 있다.
-/

#check (Not : Prop → Prop)

example (P : Prop) : (¬P) = (P → False) := rfl

/-!
`False`는 모순이므로 폭발 원리를 적용할 수 있다. 문맥에 `False`의 증명이 있다면 여기에 `cases`를 적용해 어떤 목표든 마칠 수
있다. 생성자가 없으니 증명할 경우도 남지 않기 때문이다.
-/

theorem ex_falso_quodlibet (P : Prop) (h : False) : P := by
  cases h

/-!
라틴어 _ex falso quodlibet_은 문자 그대로 ‘거짓으로부터 원하는 무엇이든 따라 나온다’는 뜻이다. 폭발 원리를 가리키는 또 다른
이름이다. 라이브러리에서는 `False.elim`이라고 한다. `h : False`일 때 `h.elim`은 어떤 명제든 증명하는 항이 된다.

#### 연습문제: 별 2개, 표준, 선택 (not_implies_our_not)

Lean의 부정 정의로부터 앞에서 제시한 직관적인 정의가 따라 나온다는 것을 보인다.

힌트: Lean의 `Not` 정의가 익숙해질 때까지는 증명 앞부분에서 `unfold Not`으로 정의를 펼쳐 보면 도움이 된다.
-/

theorem not_implies_our_not (P : Prop) : ¬P → ∀ (Q : Prop), P → Q := by
  sorry

/-!
두 값이 같지 않다는 명제는 자주 쓰는 부정이므로 별도 표기가 있다. `\ne`로 입력하는 `x ≠ y`는 `Ne x y`를 뜻하고, `Ne x y`는
`¬(x = y)`로 정의되어 있다. 예를 들면 다음과 같다.
-/

theorem zero_not_one : (0 : Nat) ≠ 1 := by
  -- `0 ≠ 1`은 `¬(0 = 1)`과 같은 명제이고, 정의를 펼치면 `0 = 1 → False`가 된다.
  -- 여기서는 이 점을 보여 주려고 정의를 펼쳤지만 보통은 생략해도 된다.
  unfold Ne Not
  -- 두 값이 같지 않음을 증명할 때는 우선 같다고 가정한 뒤
  intro contra
  -- 그 가정에서 모순을 이끌어 낸다. `0 = 1`은 서로 다른 생성자 `Nat.zero`와 `Nat.succ`로 만든 값이
  -- 같다는 뜻이므로 `contradiction`으로 마칠 수 있다.
  contradiction

/-!
Lean에서 부정을 다루는 데는 조금 연습이 필요하다. 왜 참인지 머릿속에 분명한 명제도 처음에는 Lean이 받아들이는 증명으로 어떻게
써야 할지 막막할 수 있다.

익숙한 성질 몇 가지의 증명으로 연습해 보자. 두 가지를 기억해 두면 좋다. `¬P`를 증명할 때는 `intro`로 `P`를 가정하고 `False`를 이끌어
낸다. `hn : ¬P`를 사용할 때는 함수처럼 `P`의 증명에 적용해 `False`의 증명을 얻는다.
-/

theorem not_False : ¬False := by
  intro h
  exact h

theorem contradiction_implies_anything (P Q : Prop) (h : P ∧ ¬P) : Q := by
  obtain ⟨hp, hnp⟩ := h
  cases hnp hp

theorem double_neg (P : Prop) (h : P) : ¬¬P := by
  intro hn
  apply hn
  exact h

/-!
문맥에 `hp : P`와 `hnp : ¬P`가 모두 있으면 `contradiction` 전술도 충돌을 알아채고 목표를 끝낸다.
-/

example (P Q : Prop) (hp : P) (hnp : ¬P) : Q := by
  contradiction

/-!
#### 연습문제: 별 2개, 심화, 선택 (double_neg_informal)

`double_neg`의 비형식적 증명을 작성한다.

정리: 임의의 명제 `P`에 대해 `P`이면 `¬¬P`이다.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (contrapositive)
-/

theorem contrapositive (P Q : Prop) : (P → Q) → (¬Q → ¬P) := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (not_both_true_and_false)
-/

theorem not_both_true_and_false (P : Prop) : ¬(P ∧ ¬P) := by
  sorry

/-!
#### 연습문제: 별 1개, 심화 (not_PNP_informal)

`∀ P : Prop, ¬(P ∧ ¬P)`의 비형식적 증명을 영어로 작성한다.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 2개, 표준 (de_morgan_not_or)

오거스터스 드모르간의 이름을 딴 드모르간 법칙은 부정이 논리곱·논리합과 어떤 관계를 맺는지 나타낸다. 아래 법칙은 ‘논리합의 부정은 각
명제를 부정한 뒤 논리곱으로 묶은 것과 같다’는 뜻이다. 이와 쌍대인 `DeMorganNotAndNot`은 이 장 끝에서 다시 다룬다.
-/

theorem de_morgan_not_or (P Q : Prop) : ¬(P ∨ Q) → ¬P ∧ ¬Q := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (not_S_inverse_pred)

지금 다루는 수는 자연수이므로 1을 더하는 연산과 1을 빼는 연산이 서로의 역함수라는 주장을 반박할 수 있다. `Nat`의 뺄셈은 0보다
내려가지 않아 `0 - 1`이 `0`임을 떠올리자.
-/

theorem not_S_pred_n : ¬(∀ n : Nat, (n - 1) + 1 = n) := by
  sorry

/-!
두 값이 같지 않음을 보일 때도 부정을 사용하므로 익숙해지려면 연습이 필요하다. 유용한 방법 하나를 살펴보자.

`true = false`처럼 성립할 리 없는 식이 목표로 남으면 `ex_falso_quodlibet`를 적용해 목표를 `False`로 바꾼다.

그러면 문맥에 있는 `¬P` 형태의 가정, 특히 `x ≠ y` 같은 가정을 이용하기가 쉬워진다.
-/

theorem not_true_is_false (b : Bool) (h : b ≠ true) : b = false := by
  cases b with
  | true =>
    apply ex_falso_quodlibet
    apply h
    rfl
  | false => rfl

/-!
`ex_falso_quodlibet`를 쓰는 추론이 흔해서 Lean에는 이를 적용하는 내장 전술 `exfalso`가 있다.
-/

example (b : Bool) (h : b ≠ true) : b = false := by
  cases b with
  | true =>
    exfalso  -- <===
    apply h
    rfl
  | false => rfl

/-!
#### 연습문제: 별 2개, 표준, 선택 (S_pred_not_zero)

0이 아닌 자연수에서는 앞의 수를 구한 뒤 다음 수를 구하면 원래 수로 돌아온다는 성질도 증명할 수 있다.
-/

theorem S_pred_not_zero (n : Nat) : n ≠ 0 → Nat.succ (Nat.pred n) = n := by sorry

/-!
### 참

Lean 라이브러리에는 `False`와 더불어 자명하게 참인 명제 `True`도 있다. 유일한 생성자 `True.intro : True`가 그 증명이다. `trivial`
전술을 써도 된다.
-/

theorem True_is_true : True := True.intro

/-!
자주 등장하는 `False`와 달리 `True` 자체는 쓸 일이 비교적 드물다. 목표로 나오면 증명이 자명하고, 가정에 있어도 쓸 만한 정보를 주지
않기 때문이다.

하지만 조건에 따라 복잡한 `Prop`을 정의하거나 고차 `Prop`에 인수를 넘길 때는 `True`가 유용하다. 뒤에서 다시 살펴보자.

지금은 `True`와 `False`를 이용해, 서로 다른 생성자 사이의 등식이 모순임을 `contradiction`이나 `cases` 없이 직접 보이는 방법을
살펴보자.

패턴 매칭을 쓰면 어떤 생성자로 만든 값인지에 따라 다른 결과를 낼 수 있다. 서로 다른 생성자로 만든 두 값이 같다고 가정하면, 한쪽에는
`False`처럼 증명할 수 없는 명제를, 다른 쪽에는 `True`처럼 증명할 수 있는 명제를 대응시켜 둘을 서로 바꿀 수 있게 된다.
-/

def discFn : Nat → Prop
  | 0 => True
  | _+1 => False

theorem disc_example (n : Nat) : (0 : Nat) ≠ Nat.succ n := by
  intro contra
  have h : discFn 0 := True.intro
  rw [contra] at h
  -- 이제 `h`의 타입은 `discFn (Nat.succ n)`이고, 계산하면 `False`가 된다.
  exact h

/-!
다른 생성자에 이 방법을 쓰려면 `discFn`만 알맞게 바꾸면 된다. 다른 결론을 증명할 때는 `exfalso`를 써서 목표를 `False`로 바꾸면 된다.

Lean은 귀납 타입을 정의할 때마다 `discFn`과 같은 역할을 하는 `noConfusion`을 만들어 둔다. 여기서는 `Nat.noConfusion`이다. 내장 전술
`contradiction`과 `cases`가 이 과정을 대신해 준다.

#### 연습문제: 별 2개, 심화, 선택 (nil_is_not_cons)

위와 같은 기법으로 `[] ≠ x :: xs`를 보인다. `contradiction`, `cases`, `simp`, `noConfusion`은 쓰지 않는다.
-/

theorem nil_is_not_cons {α : Type} (x : α) (xs : List α) : [] ≠ x :: xs := by sorry

/-!
### 논리적 동치

두 명제의 진릿값이 같다는 뜻의 ‘필요충분조건’ 연결사는 `P ↔ Q`라고 쓰고 `\iff`로 입력한다. `Iff P Q`를 뜻하며, 논리곱
`(P → Q) ∧ (Q → P)`처럼 두 방향의 함의를 하나로 묶은 것이다.
-/

#print Iff
-- ==> structure Iff (a b : Prop) : Prop
--     number of parameters: 2
--     fields:
--       Iff.mp : a → b
--       Iff.mpr : b → a
--     constructor:
--       Iff.intro {a b : Prop} (mp : a → b) (mpr : b → a) : a ↔ b

/-!
`h : P ↔ Q`일 때 두 방향은 `h.mp : P → Q`와 `h.mpr : Q → P`다. 이름은 전건 긍정(modus ponens)과 그 역방향(reverse)에서 왔다. 동치를
증명할 때는 `constructor`를 쓰고, 분해할 때는 `obtain`이나 `rintro`를 쓴다. `∧`를 다룰 때와 똑같다.
-/

theorem iff_sym (P Q : Prop) : (P ↔ Q) → (Q ↔ P) := by
  rintro ⟨hpq, hqp⟩
  constructor
  · exact hqp  -- →
  · exact hpq  -- ←

theorem not_true_iff_false (b : Bool) : b ≠ true ↔ b = false := by
  constructor
  · exact not_true_is_false b  -- →
  · intro h                    -- ←
    rw [h]
    intro h'
    contradiction

/-!
`apply`에 동치를 그대로 넘길 수는 없다. `h.mp`나 `h.mpr`이라고 써서 어느 방향인지 밝혀야 한다.
-/

theorem apply_iff_example1 (P Q R : Prop) (h : P ↔ Q) (f : Q → R) : P → R := by
  intro hp
  apply f
  fail_if_success apply h
  apply h.mp
  exact hp

theorem apply_iff_example2 (P Q R : Prop) (h : P ↔ Q) (f : P → R) : Q → R := by
  intro hq
  apply f
  apply h.mpr
  exact hq

/-!
#### 연습문제: 별 1개, 표준, 선택 (iff_properties)

위에서 `↔`의 대칭성을 증명한 `iff_sym`을 참고해 반사성과 추이성도 증명한다.
-/

theorem iff_refl (P : Prop) : P ↔ P := by
  sorry

theorem iff_trans (P Q R : Prop) : (P ↔ Q) → (Q ↔ R) → (P ↔ R) := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (or_distributes_over_and)
-/

theorem or_distributes_over_and (P Q R : Prop) : P ∨ (Q ∧ R) ↔ (P ∨ Q) ∧ (P ∨ R) := by
  sorry

/-!
### 논리적 동치로 다시 쓰기

지금까지 `rw`에는 등식을 넘겼다. 동치에도 똑같이 쓸 수 있다. `h : P ↔ Q`이면 `rw [h]`는 `P`를 `Q`로, `rw [← h]`는 `Q`를 `P`로
바꾼다.

이것이 가능한 근거는 명제 외연성이라는 원리다. 논리적으로 동치인 두 명제는 서로 같다는 뜻이다. Lean에서는 `propext`라는 이름의 표준
공리로 주어진다.
-/

#check propext
-- ==> propext {a b : Prop} : (a ↔ b) → a = b

example (P Q : Prop) (h : P ↔ Q) : P = Q := propext h

/-!
`rw`는 동치를 받으면 `propext`로 등식을 만든 뒤 평소처럼 다시 쓴다. 다시 쓴 뒤에는 반사성으로 목표를 끝낼 수 있는지 시도하는데, `x = x`뿐
아니라 `P ↔ P` 형태의 목표도 이렇게 끝난다.
-/

example (P Q : Prop) (h : P ↔ Q) : ¬P ↔ ¬Q := by
  rw [h]

/-!
이 방법을 쓰는 조금 더 흥미로운 예를 보자. 우선 기본적인 논리적 동치 두 개를 증명한다. 이 두 증명에서는 아직 동치로 다시 쓰지 않는다.
`mul_eq_0`은 라이브러리에 이미 있는 정리다.
-/

theorem mul_eq_0 (n m : Nat) : n*m = 0 ↔ n = 0 ∨ m = 0 := Nat.mul_eq_zero

/-!
앞에서 본 두 함의를 합쳐서 증명할 수도 있다. 다만 이 증명은 `mult_is_O`를 풀어야 비로소 완성된다.
-/

example (n m : Nat) : n*m = 0 ↔ n = 0 ∨ m = 0 := by
  constructor
  · exact mult_is_O n m
  · exact factor_is_O n m

theorem or_assoc (P Q R : Prop) : (P ∨ Q ∨ R) ↔ ((P ∨ Q) ∨ R) := by
  constructor
  · rintro (h | h | h)
    · left; left; exact h
    · left; right; exact h
    · right; exact h
  · rintro ((h | h) | h)
    · left; exact h
    · right; left; exact h
    · right; right; exact h

/-!
이제 이 성질들로 `rw`를 하면 바깥쪽 동치를 두 방향으로 나누지 않고도 앞의 `mul_eq_0`을 세 수의 곱에 대해 증명할 수 있다.
-/

theorem mul_eq_0_ternary (n m p : Nat) : n*m*p = 0 ↔ n = 0 ∨ m = 0 ∨ p = 0 := by
  rw [mul_eq_0]
  rw [mul_eq_0]
  rw [or_assoc]

/-!
`#print axioms` 명령으로 확인하면 `propext`가 쓰였음을 알 수 있다.
-/

#print axioms mul_eq_0_ternary
-- ==> 'LF.Logic.mul_eq_0_ternary' depends on axioms: [propext]

/-!
다른 관계는 어떨까? 반사성, 대칭성, 추이성을 갖는 관계를 동치 관계라고 하고, 동치 관계가 주어진 타입을 세토이드(setoid)라고 한다.
Lean 라이브러리에는 이런 타입을 위한 클래스 `Setoid`가 있고, 그 관계는 `x ≈ y`로 쓰며 `≈`는 `\approx`로 입력한다. `=`와 `↔`도 동치 관계지만
다른 동치 관계보다 유리한 점이 있다. 같은 것끼리는 어떤 문맥에서든 바꿔 쓸 수 있지만, 임의의 관계에서는 꼭 그렇지 않다. 그래서 `rw`는
`x ≈ y`의 증명을 받지 않는다.

Lean에서 이런 관계로 다시 쓰려면 관계가 있는 원소들을 같은 것으로 만든 몫 타입 `Quotient s`로 옮겨 간다. `Quotient.sound` 정리는
`x ≈ y`를 진짜 등식으로 바꿔 주고, 이 등식은 `rw`에 쓸 수 있다.
-/

example {α : Type} [s : Setoid α] (x y : α) (h : x ≈ y) (p : Quotient s → Prop)
    (hy : p (Quotient.mk s y)) : p (Quotient.mk s x) := by
  fail_if_success rw [h]
  rw [Quotient.sound h]
  exact hy

/-!
### 존재 양화

또 하나의 기본 논리 표현은 존재 한정이다. 타입 `T`의 어떤 `x`가 성질 `P`를 만족한다는 명제를 `∃ x : T, P x`라고 쓴다. `∃`는 `\ex`로
입력한다. `∀`에서와 마찬가지로 문맥에서 `x`의 타입을 추론할 수 있으면 타입 표기 `: T`는 생략해도 된다.

`∃ x, P x`를 증명하려면 어떤 구체적인 `x`에 대해 `P`가 성립함을 보여야 한다. 이 값을 존재 명제의 증인(witness)이라고 한다. 먼저
`exists t` 전술로 증인 `t`를 지정한 뒤, `P`에서 `x`를 모두 `t`로 바꾼 명제를 증명한다. `exists` 전술은 두 번째 단계도 스스로 시도하므로
간단한 계산만 남았다면 대개 거기서 증명이 끝난다.
-/

def Even (x : Nat) : Prop := ∃ n, x = double n

#check (Even : Nat → Prop)

theorem four_is_Even : Even 4 := by
  unfold Even
  exists 2

/-!
여기에도 익명 생성자 괄호를 쓸 수 있다. `p`가 `P t`의 증명이면 `⟨t, p⟩`는 `∃ x, P x`의 증명이다.
-/

example : Even 4 := ⟨2, rfl⟩

/-!
반대로 문맥에 `∃ x, P x`라는 가정이 있다면 이를 분해해 증인 `x`와 그 `x`에 대해 `P`가 성립한다는 가정을 얻을 수 있다.
-/

theorem exists_example_2 (n : Nat) (h : ∃ m : Nat, n = 4 + m) : ∃ o : Nat, n = 2 + o := by
  obtain ⟨m, hm⟩ := h
  exists 2 + m
  rw [hm]
  omega

/-!
#### 연습문제: 별 1개, 표준, 특히 유용 (dist_not_exists)

“모든 `x`에 대해 `P`가 성립한다”에서 “`P`가 성립하지 않는 `x`는 없다”가 따라옴을 증명한다. 힌트: 존재 명제인 가정에는
`obtain ⟨x, e⟩ := h`를 적용할 수 있다.
-/

theorem dist_not_exists {α : Type} (P : α → Prop) : (∀ x, P x) → ¬(∃ x, ¬P x) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (dist_exists_or)

존재 한정이 논리합에 대해 분배된다는 것을 증명한다.
-/

theorem dist_exists_or {α : Type} (P Q : α → Prop) :
    (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x) := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (leb_plus_exists)
-/

theorem leb_plus_exists (n m : Nat) : leb n m = true → ∃ x, m = n + x := by
  sorry

theorem plus_exists_leb (n m : Nat) : (∃ x, m = n + x) → leb n m = true := by
  sorry

/-!
## 돌아보기: Lean의 논리 연결사

지금까지 살펴본 Lean 논리 연결사를 정리하면 다음과 같다.

기본 연결사

  - `And : Prop → Prop → Prop` (논리곱, `∧`)
      - 도입할 때는 `constructor`나 `⟨h1, h2⟩`를 쓴다.
      - 제거할 때는 `obtain ⟨h1, h2⟩ := h`나 `h.1`, `h.2`를 쓴다.
  - `Or : Prop → Prop → Prop` (논리합, `∨`)
      - 도입할 때는 `left`나 `right`를 쓴다.
      - 제거할 때는 `obtain h1 | h2 := h`나 `cases h with`를 쓴다.
  - `False : Prop`
      - 제거할 때는 `cases h`, `h.elim`, `contradiction`을 쓴다.
  - `True : Prop`
      - `True.intro`나 `trivial`로 도입할 수 있지만 활용할 곳은 많지 않다.
  - `Exists : (α → Prop) → Prop` (존재 한정, `∃`). `α`는 임의의 타입이다.
      - 도입할 때는 `exists w`나 `⟨w, h⟩`를 쓴다.
      - 제거할 때는 `obtain ⟨x, h⟩ := h`를 쓴다.
  - `Iff : Prop → Prop → Prop` (논리적 동치, `↔`)
      - 도입할 때는 `constructor`를 쓴다.
      - 사용할 때는 `h.mp`와 `h.mpr`을 쓰거나 `rw [h]`를 쓴다.

기본 연결사에서 유도한 연결사

  - `Not : Prop → Prop` (부정, `¬`)
      - `¬P`는 `P → False`로 정의한다.

처음부터 사용해 온 기본 연결사

  - 등식 (`e1 = e2`)
  - 함의 (`P → Q`)
  - 전칭 한정 (`∀ x, P x`)
-/

/-!
## 명제로 프로그래밍하기

지금까지 본 논리 연결사들을 조합하면 간단한 명제로 더 복잡한 명제를 정의할 수 있다. 예를 들어 원소 `x`가 리스트 `l`에 들어 있다는 주장을
표현해 보자. 이 성질은 다음처럼 간단한 재귀 구조를 갖는다.

  - `l`이 빈 리스트라면 `x`가 들어 있을 수 없다. 따라서 “`x`가 `l`에 들어 있다”는 거짓이다.
  - 그렇지 않으면 `l`은 `x' :: l'`의 형태다. `x`가 첫 원소 `x'`와 같거나 나머지 리스트 `l'`에 들어 있으면 `l`에 들어 있다.

그대로 재귀 함수를 쓰면 된다. 원소와 리스트를 받아 반환하는 것은 바로 명제다.
-/

def In {α : Type} (x : α) : List α → Prop
  | [] => False
  | x' :: l' => x' = x ∨ In x l'

/-!
구체적인 리스트에 `In`을 적용해 펼치면 각 원소에 관한 논리합이 중첩된 식이 나온다. 아래에서 `unfold In`은 정의를 한 단계씩 펼치고,
`repeat`는 더 펼칠 것이 없을 때까지 이를 반복한다.
-/

example : In 4 [1, 2, 3, 4, 5] := by
  repeat unfold In
  -- ⊢ 1 = 4 ∨ 2 = 4 ∨ 3 = 4 ∨ 4 = 4 ∨ 5 = 4 ∨ False
  right; right; right; left; rfl

example (n : Nat) (h : In n [2, 4]) : Even n := by
  repeat unfold In at h
  -- h : 2 = n ∨ 4 = n ∨ False
  obtain h | h | h := h
  · rw [← h]
    exists 1
  · rw [← h]
    exists 2
  · contradiction

/-!
마지막 경우에 주목하자. 리스트가 거기서 끝나므로 남은 가정은 `False`뿐이다.

정의를 펼친 것은 무슨 일이 일어나는지 보기 위해서다. 펼치지 않아도 전술이 정의를 계산할 수 있고, 첫 번째 예제는 `simp [In]`으로 한 번에
증명된다.
-/

example : In 4 [1, 2, 3, 4, 5] := by simp [In]

/-!
`In`이 포함된 일반적인 명제도 증명할 수 있다.
-/

theorem In_map {α β : Type} (f : α → β) (l : List α) (x : α) :
    In x l → In (f x) (map f l) := by
  intro h
  induction l with
  | nil =>
    -- 모순
    contradiction
  | cons x' l' ih =>
    unfold In at h
    unfold map In
    obtain h | h := h
    · left
      rw [h]
    · right
      exact ih h

/-!
여기서는 처음에 `In`이 변수에 적용되어 있다. 그 변수에 대해 경우를 나누어 형태가 드러나야 `In`의 정의도 펼쳐진다.

이렇게 재귀적으로 명제를 정의하는 방법은 경우에 따라 편리하지만 늘 그런 것은 아니다. 다른 재귀 함수와 마찬가지로 Lean의 제약을 받는다.
곧 재귀 호출이 종료한다는 것을 Lean이 확인할 수 있어야 한다.

다음 장에서는 명제를 귀납적으로 정의하는 방법을 살펴본다. 이 방법에도 나름의 강점과 한계가 있다.

Lean 라이브러리에도 리스트의 원소임을 나타내는 명제가 있다. `x ∈ l`이라고 쓰며, 실제로 귀납적으로 정의되어 있다.

#### 연습문제: 별 2개, 표준 (In_map_iff)

힌트: `constructor`로 시작하고, 왼쪽에서 오른쪽으로 가는 방향은 `l`에 대한 `induction`으로 증명한다.
-/

theorem In_map_iff {α β : Type} (f : α → β) (l : List α) (y : β) :
    In y (map f l) ↔ ∃ x, f x = y ∧ In x l := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (In_app_iff)

힌트: 동치를 나누기 전에 먼저 `l`에 대한 `induction`을 쓴다.
-/

theorem In_app_iff {α : Type} (l l' : List α) (a : α) :
    In a (app l l') ↔ In a l ∨ In a l' := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (All)

명제를 반환하는 함수는 인수의 성질로 볼 수 있다고 했다. 예를 들어 `P`의 타입이 `Nat → Prop`이면 `P n`은 `n`이 성질 `P`를 만족한다는
뜻이다.

`In`을 참고해 리스트 `l`의 모든 원소가 성질 `P`를 만족한다는 뜻의 재귀 함수 `All`을 작성한다. 정의가 맞는지 확인하기 위해 아래의
`All_In`을 증명한다. `All_In`의 왼쪽 식을 그대로 옮겨 `All`을 정의해서는 안 된다.

힌트: 패턴 매칭으로 정의하려면 `In`의 정의처럼 `l`을 콜론 오른쪽으로 옮겨도 된다.
-/

def All {α : Type} (P : α → Prop) (l : List α) : Prop := sorry

theorem All_In {α : Type} (P : α → Prop) (l : List α) :
    (∀ x, In x l → P x) ↔ All P l := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (combine_odd_even)

아래 `combineOddEven`의 정의를 완성한다. 수의 성질 `Podd`와 `Peven`을 받아 새로운 성질 `P`를 돌려준다. `n`이 `odd`이면 `P n`은 `Podd n`과
동치이고, 그렇지 않으면 `Peven n`과 동치여야 한다.
-/

def combineOddEven (Podd Peven : Nat → Prop) : Nat → Prop := sorry

/-!
다음 성질을 증명해 정의를 확인한다.
-/

theorem combine_odd_even_intro (Podd Peven : Nat → Prop) (n : Nat) :
    (odd n = true → Podd n) → (odd n = false → Peven n) → combineOddEven Podd Peven n := by
  sorry

theorem combine_odd_even_elim_odd (Podd Peven : Nat → Prop) (n : Nat) :
    combineOddEven Podd Peven n → odd n = true → Podd n := by
  sorry

theorem combine_odd_even_elim_even (Podd Peven : Nat → Prop) (n : Nat) :
    combineOddEven Podd Peven n → odd n = false → Peven n := by
  sorry

/-!
## 정리에 인수 적용하기

Lean이 ACL2나 Isabelle 같은 다른 증명 보조기와 구별되는 특징 중 하나는 증명을 일급 객체로 다룬다는 점이다.

이 주제에는 할 이야기가 많지만 Lean을 사용하는 데 전부 알 필요는 없다. 여기서는 간단히 맛보고, 더 깊은 내용은 선택 장인 ProofObjects와
IndPrinciples에서 다룬다.

어떤 식이 특정 타입을 갖는지 `#check`로 Lean에 확인할 수 있다는 것을 이미 보았다.
-/

#check (Nat.add : Nat → Nat → Nat)
#check (rev : List Nat → List Nat)

/-!
같은 명령으로 특정 식별자가 어떤 정리를 가리키는지도 확인할 수 있다.
-/

#check (Nat.add_comm : ∀ n m : Nat, n + m = m + n)
#check (LF.Basics.plus_id_example : ∀ n m : Nat, n = m → n + n = m + m)

/-!
Lean이 `Nat.add_comm`과 `plus_id_example`의 명제를 확인하는 방식은 일반 항(예를 들어 `Nat.add`)의 타입을 확인하는 방식과 같다. 콜론과
타입을 생략하면 Lean이 해당 타입을 출력한다.

왜 그럴까?

`Nat.add_comm`이 실제로 가리키는 것은 증명 객체, 즉 `∀ n m : Nat, n + m = m + n`이 참임을 보이는 논리적 유도이기 때문이다. 증명 객체의
타입은 그 객체가 증명하는 명제다.

일반 함수의 타입을 보면 그 함수를 어떻게 사용할 수 있는지 알 수 있다.

  - 타입이 `Nat → Nat → Nat`인 항에는 `Nat` 두 개를 인수로 주고 `Nat` 하나를 돌려받을 수 있다.

마찬가지로 정리의 명제를 보면 그 정리를 어떻게 활용할 수 있는지 알 수 있다.

  - 타입이 `∀ n m, n = m → n + n = m + m`인 항에 두 수 `n`, `m`과 타입이 `n = m`인 세 번째 ‘인수’를 주면 타입이 `n + n = m + m`인 증명 객체가
    돌아온다.
-/

example (h : 3 = 1 + 2) : 3 + 3 = (1 + 2) + (1 + 2) := LF.Basics.plus_id_example 3 (1 + 2) h

/-!
이 비유는 실제 사용 방식에도 그대로 적용된다. 정리를 함수처럼 타입이 맞는 값과 가정에 적용하면 중간 명제를 따로 선언하지 않고도 원하는
경우의 결과를 얻을 수 있다. 예를 들어 다음 명제를 증명한다고 하자.

```
x + (y + z) = (z + y) + x
```

얼핏 보면 `Nat.add_comm`으로 두 번 다시 써서 양변을 일치시키면 될 것 같다. 하지만 두 번째 `rw`가 첫 번째 결과를 되돌려 버린다.
-/

example (x y z : Nat) : x + (y + z) = (z + y) + x := by
  rw [Nat.add_comm]
  -- ⊢ y + z + x = z + y + x
  rw [Nat.add_comm]
  -- ⊢ x + (y + z) = z + y + x
  -- 결국 처음 상태로 돌아왔다.
  omega

/-!
여기서는 선형 산술에 관한 명제를 판정하는 `omega`로 증명을 마쳤다. 이제 다시 쓰기만으로 증명하는 방법을 보자.

Induction 장에서도 비슷한 상황을 보았다. 그때는 `have`로 `Nat.add_comm`을 원하는 경우에 한정한 명제를 만들어 정확히 필요한 위치에만 다시
쓰기를 적용했다.
-/

example (x y z : Nat) : x + (y + z) = (z + y) + x := by
  rw [Nat.add_comm]
  have h : y + z = z + y := by rw [Nat.add_comm]
  rw [h]

/-!
더 간결한 방법은 `Nat.add_comm`에 원하는 인수를 직접 주는 것이다. 다형 함수에 타입 인수를 적용하는 것과 거의 같다.
-/

theorem add_comm3 (x y z : Nat) : x + (y + z) = (z + y) + x := by
  rw [Nat.add_comm]
  rw [Nat.add_comm y z]

/-!
원한다면 두 번의 다시 쓰기 모두에서 이렇게 인수를 지정할 수 있다.
-/

example (x y z : Nat) : x + (y + z) = (z + y) + x := by
  rw [Nat.add_comm x (y + z)]
  rw [Nat.add_comm y z]

/-!
리스트에 관한 정리를 함수처럼 사용하는 예를 하나 더 보자. 다음 성질을 이미 증명했다고 하자.
-/

theorem in_not_nil {α : Type} (x : α) (l : List α) (h : In x l) : l ≠ [] := by
  intro hl
  rw [hl] at h
  exact h

/-!
즉, 리스트 `l`에 어떤 원소 `x`가 들어 있다면 `l`은 빈 리스트일 수 없다는 뜻이다.

한정된 변수 중 `x`는 결론 `l ≠ []`에 나오지 않는다는 데 주목하자.

이 정리는 `x`가 `42`인 경우에도 적용할 수 있을 것이다. 그런데 목표에 바로 `apply in_not_nil`을 쓰면 Lean은 결론만 보고 `x`가 어떤 값인지
추론할 수 없다. 실패하지는 않지만 `x`를 정해지지 않은 메타변수 `?x`로 남겨 두고 나중에 채우게 한다.
-/

example (l : List Nat) (h : In 42 l) : l ≠ [] := by
  apply in_not_nil
  -- 목표가 두 개다. `⊢ In ?x l`과, `?x`의 값을 요구하는 `⊢ Nat`이다.
  exact h

/-!
여기서는 `exact h`를 쓰는 순간 `?x`가 `42`로 정해져 두 목표가 모두 사라진다. 하지만 긴 증명에서는 이런 빈칸을 열어 두지 않는 편이 낫다. 처음부터
뜻을 분명히 밝히는 방법은 몇 가지가 있다.

`have`로 가정에서 새 사실을 이끌어 내는 전방 증명을 할 수 있다.
-/

example (l : List Nat) (h : In 42 l) : l ≠ [] := by
  have h' := in_not_nil 42 l h
  exact h'

/-!
또는 목표에서 거꾸로 진행하되 지정할 인수를 이름으로 밝힐 수도 있다.
-/

example (l : List Nat) (h : In 42 l) : l ≠ [] := by
  apply in_not_nil (x := 42)
  exact h

/-!
또는 보조정리에 `x`의 값인 `42`를 직접 적용할 수도 있다.
-/

example (l : List Nat) (h : In 42 l) : l ≠ [] := by
  apply in_not_nil 42
  exact h

/-!
보조정리에 가정을 직접 인수로 주면 나머지 매개변수의 값도 추론된다.
-/

example (l : List Nat) (h : In 42 l) : l ≠ [] := by
  exact in_not_nil _ _ h

/-!
정리 이름을 인수로 받는 전술이라면 거의 어디서든 이런 식으로 정리를 함수처럼 사용할 수 있다.

정리에 인수를 적용할 때도 함수에 인수를 적용할 때와 같은 추론 방식이 쓰인다. 추론할 인수 자리에 와일드카드를 두거나, 중괄호를 써서 정리의
일부 인수를 처음부터 암시적 인수로 선언할 수 있다. 아래 증명에서 두 기능을 살펴보자. 여기서 중요한 것은 증명의 세부 단계보다 정리에 인수를
적용하는 방식이다.
-/

example {n : Nat} {ns : List Nat} (h : In n (map (fun m => m * 0) ns)) : n = 0 := by
  obtain ⟨m, hm, _⟩ := (In_map_iff _ _ _).mp h
  rw [Nat.mul_zero] at hm
  exact hm.symm

/-!
뒤의 장에서 이런 예를 더 많이 보게 될 것이다.
-/

/-!
## 판정 가능한 성질 다루기

Lean에서 논리적 주장을 표현하는 방법을 두 가지 보았다. 하나는 `Bool` 타입의 불리언을 쓰고, 다른 하나는 `Prop` 타입의 명제를 쓴다.

`Bool`과 `Prop`의 주요 차이는 다음과 같다.

| | `Bool` | `Prop` |
| --- | --- | --- |
| 판정할 수 있는가? | 예 | 일반적으로는 아니다 |
| `match`와 `if`에 쓸 수 있는가? | 예 | `Decidable` 인스턴스가 있을 때 `if`에만 |
| `n`과 `m`이 같다는 주장으로 `rw`를 하면 `n`이 `m`으로 바뀌는가? | 아니다 | 예 |

가장 중요한 차이는 판정 가능성이다. 자유 변수가 없고 공리를 쓰지 않은 `Bool` 타입의 Lean 식은 유한 번의 계산으로 `true`나 `false`까지 단순화할 수
있다. 즉 식이 `true`인지 판정하고 반드시 종료하는 기계적 절차가 있다.

예컨대 Lean이 컴파일할 수 있는 평범한 `Nat → Bool` 정의는 어떤 `Nat`을 받더라도 유한한 시간 안에 `true`나 `false`를 돌려준다. 따라서 계산 가능성
이론의 표준 결과에 따라, 주어진 수가 종료하는 튜링 기계의 코드인지 판별하는 정의는 이렇게 작성할 수 없다. 이 장 끝에서 다룰 고전 논리의 공리를
쓰면 그런 함수를 수학적으로 기술할 수는 있다. 다만 `noncomputable`이라고 표시해야 하고 실행할 수는 없다.

반면 `Prop`에는 판정 가능한 명제와 판정 불가능한 명제가 모두 들어간다. 특히 `Nat → Prop` 타입으로는 ‘n번째 튜링 기계가 종료한다’는 성질도 나타낼
수 있다.

표의 두 번째 행은 이 차이에서 바로 나온다. 불리언에 대한 패턴 매칭이나 조건문을 계산하려면 검사 대상이 `true`인지 `false`인지 알아야 한다. 임의의
`Prop`에는 이를 알아낼 절차가 없다. 하지만 절차가 있는 명제도 있고, Lean은 그런 명제를 타입 클래스 `Decidable`로 관리한다. 아래에서 살펴보자.

세 번째 행은 실제 증명에서 중요한 차이를 보여 준다. `eqb n m = true`처럼 불리언 동등성 검사에 관한 사실로 `rw`를 하면 식 `eqb n m`이 `true`로 바뀔
뿐이다. `n`을 `m`으로 바꾸려면 두 값이 같다는 명제 `n = m`이 필요하다.

`Prop`에는 판정 가능한 성질도 포함된다. 따라서 판정 가능한 성질은 불리언 계산으로 표현할 수도 있고 `Prop`을 반환하는 함수로 표현할 수도 있다. 예를
들어 `n`이 짝수라는 주장은 `even n`을 계산하면 `true`가 된다고 말할 수 있다.
-/

example : even 42 = true := rfl

/-!
또는 `n = double k`를 만족하는 어떤 `k`가 존재한다고 말할 수 있다.
-/

example : Even 42 := ⟨21, rfl⟩

/-!
짝수라는 같은 성질을 나타낸 두 표현이 서로 다른 자연수 집합을 가리킨다면 이상할 것이다.

다행히 두 표현은 같은 자연수들을 가리킨다.

이를 증명하려면 먼저 두 개의 보조정리가 필요하다.
-/

theorem even_double (k : Nat) : even (double k) = true := by
  induction k with
  | zero => rfl
  | succ k ih => exact ih

/-!
#### 연습문제: 별 3개, 표준 (even_double_conv)

힌트: Induction 장의 `even_S`를 이용한다. 전체 이름은 `LF.Induction.even_S`다.
-/

theorem even_double_conv (n : Nat) :
    ∃ k, n = if even n then double k else double k + 1 := by
  sorry

/-!
이제 본 정리를 증명하자.
-/

theorem even_bool_prop (n : Nat) : even n = true ↔ Even n := by
  constructor
  · intro h
    obtain ⟨k, hk⟩ := even_double_conv n
    exact ⟨k, by simpa [h] using hk⟩
  · rintro ⟨k, rfl⟩
    exact even_double k

/-!
`rintro ⟨k, rfl⟩`에서 패턴 `rfl`은 등식 `n = double k`를 바로 사용해 모든 곳의 `n`을 `double k`로 바꾼다.

이 정리를 두고 불리언 계산 `even n`의 결과가 명제 `∃ k, n = double k`의 참·거짓에 반영된다고 말한다.

마찬가지로 두 수 `n`과 `m`이 같다는 주장도 두 가지로 표현할 수 있다.

  - (1) `eqb n m`이 `true`를 반환한다.
  - (2) `n = m`이다.

이 두 표현 역시 동치다.
-/

theorem eqb_eq (n m : Nat) : eqb n m = true ↔ n = m := by
  induction n generalizing m with
  | zero => cases m <;> simp [eqb]
  | succ n ih => cases m <;> simp [eqb, ih]

/-!
그러면 어떤 주장을 명제로도, 불리언 계산으로도 형식화할 수 있을 때는 어느 쪽을 골라야 할까?

일반적으로 두 방식 모두 쓸모가 있다.

계산을 정의할 때는 불리언이 더 유용하다. 임의의 `Prop`이 참인지 검사하는 효과적인 절차는 없으므로 아무 `Prop`이나 조건식에 넣을 수는 없다. 다음 식은
거부된다. `#check_failure`는 식이 타입 검사를 통과하지 못한다는 것을 확인하는 명령이다.
-/

#check_failure (fun P : Prop => if P then true else false)
-- ==> failed to synthesize instance of type class
--       Decidable P

/-!
Lean은 `Decidable P`의 인스턴스가 없다고 알린다. `Decidable P` 타입의 값에는 불리언 검사의 결과와, 그 결과가 `P`의 참·거짓을 반영한다는 증명이 함께 들어
있다. 두 자연수가 같다는 등식에는 라이브러리가 이런 인스턴스를 제공한다. 그래서 `n = 2`가 `Prop`인데도 다음 조건식은 받아들여진다.
-/

example : Nat → Bool := fun n => if n = 2 then true else false

/-!
불리언 동등성 검사를 직접 써서 정의할 수도 있다.
-/

def isEvenPrime (n : Nat) : Bool := eqb n 2

/-!
`decide` 함수는 판정 가능한 명제를 불리언으로 바꾼다. 둘이 서로 대응한다는 것은 `decide_eq_true_iff` 정리가 말해 준다. `eqb`에 대한 `eqb_eq`와 같은
역할이다.
-/

#eval decide (2 + 2 = 4)
-- ==> true

example (n m : Nat) : decide (n = m) = true ↔ n = m := decide_eq_true_iff

/-!
왜 Lean은 임의의 명제가 참인지 거짓인지 경우를 나누는 연산을 기본으로 제공하지 않을까? 정의가 프로그램이기도 하기 때문이다. 그런 연산이 있으면 어떤
프로그램으로도 계산할 수 없는 함수를 작성하게 된다. 고전 논리의 공리를 쓰면 모든 `P`에 대해 `Decidable P`를 얻을 수는 있다. 대신 정의에
`noncomputable`을 붙여야 하고, 실행할 코드는 만들어지지 않는다.
-/

noncomputable example (P : Prop) : Bool := open Classical in if P then true else false

/-!
계산 불가능한 성질은 일반적으로 불리언 계산으로 표현할 수 없다. 계산 가능한 성질 중에도 `Bool`보다 `Prop`으로 쓰기 쉬운 것이 많다. Lean의 재귀 함수는
종료한다는 것을 보여야 하기 때문이다. 다음 장에서는 정규 표현식이 주어진 문자열과 일치한다는 성질을 `Prop`으로 간단히 정의한다. 같은 일을 `Bool`로 하려면
정규 표현식 매칭 알고리즘을 구현해야 한다. 그 구현은 알고리즘을 지정하지 않는 성질의 정의보다 복잡하고, 이해하거나 증명하기도 어렵다.

반대로 불리언으로 사실을 표현하면 Lean 항을 계산하는 것만으로 증명의 일부를 자동화할 수 있다. 이 기법을 반영에 의한 증명(proof by reflection)이라고 한다.

`Even 1000`이라는 명제를 살펴보자. 가장 직접적인 증명은 `k`의 값을 명시하는 것이다.
이때 남는 등식 `1000 = double 500`은 그냥 `rfl`로 증명하기에는 커서 Lean의 재귀 깊이 제한에 걸린다. 그래서 `decide +kernel`로
커널에 계산을 맡긴다.
-/

example : Even 1000 := ⟨500, by decide +kernel⟩

/-!
이에 대응하는 불리언 명제의 증명은 더 간단하다. 증인 `500`을 우리가 찾아내지 않아도 Lean이 계산으로 처리해 준다.
-/

example : even 1000 = true := rfl

/-!
두 표현은 동치이므로, 불리언으로 쓴 명제를 이용하면 500을 직접 언급하지 않고도 다른 쪽 명제를 증명할 수 있다.
-/

example : Even 1000 := by
  apply (even_bool_prop 1000).mp
  rfl

/-!
Lean에는 이 기법이 내장되어 있다. `even_bool_prop`을 이용해 `Even n`이 판정 가능하다고 Lean에 알려 주면, `decide` 전술이 판정 절차를 계산하고 답이 `true`인지
확인해 `Even 1000`을 증명한다. `decidable_of_iff`는 동치인 명제로 판정 가능성을 옮기고, `local`은 인스턴스의 효력을 이 섹션 안으로 한정한다.
-/

section

local instance (n : Nat) : Decidable (Even n) :=
  decidable_of_iff (even n = true) (even_bool_prop n)

example : Even 1000 := by decide
example : ¬Even 101 := by decide

end

/-!
이 예에서는 증명 줄 수가 크게 줄지 않지만 규모가 큰 증명은 반영을 이용해 훨씬 단순하게 만들 수 있다. 컴퓨터로 검증한 유명한 4색 정리 증명이 대표적인 예다. 수백
가지 경우의 분석을 불리언 계산으로 바꿨다.

불리언의 또 다른 장점은 주장의 부정을 쓰고, 그것이 참이면 증명하기도 쉽다는 것이다. 기대하는 불리언 결과를 반대로 바꾸면 된다.
-/

example : even 1001 = false := rfl

/-!
한편 명제의 부정은 직접 다루기 까다로울 수 있다.

예를 들어 `1001`이 짝수가 아니라는 사실을 `¬Even 1001`이라는 명제로 적었다고 하자. `1001 = double n`을 만족하는 `n`이 있다고 가정한 뒤 모순을 이끌어 내는 직접
증명은 제법 복잡할 것이다.

하지만 이 주장을 불리언 함수 `even`에 대한 식으로 바꾸면 Lean이 계산해 줄 수 있다.
-/

example : ¬Even 1001 := by
  rw [← even_bool_prop]
  -- ⊢ ¬even 1001 = true
  intro h
  contradiction

/-!
반대로 불리언보다 명제가 다루기 쉬운 상황도 있다.

예를 들어 `n`과 `m`에 관한 증명 도중 `eqb n m = true`를 알아도 그 자체로는 활용하기 어려울 때가 많다. 이를 동치인 `n = m`으로 바꾸면 바로 `rw`에 쓸 수 있다.
-/

theorem plus_eqb_example (n m p : Nat) (h : eqb n m = true) : eqb (n + p) (m + p) = true := by
  rw [eqb_eq] at h
  rw [h]
  rw [eqb_eq]

/-!
당장은 반영을 더 깊이 다루지 않는다. 지금까지의 예만으로도 불리언과 일반 명제가 각각 어디에 유용한지 볼 수 있다.

뒤의 장에서는 불리언 표현과 명제 표현을 오갈 수 있다는 점이 자주 유용할 것이다.

#### 연습문제: 별 2개, 표준 (logical_connectives)

다음 정리들은 이 장에서 다룬 논리 연결사를 대응하는 불리언 연산과 연결한다.
-/

theorem andb_true_iff (b1 b2 : Bool) : (b1 && b2) = true ↔ b1 = true ∧ b2 = true := by
  sorry

theorem orb_true_iff (b1 b2 : Bool) : (b1 || b2) = true ↔ b1 = true ∨ b2 = true := by
  sorry

/-!
#### 연습문제: 별 1개, 표준 (eqb_neq)

다음 정리는 `eqb_eq`를 부정의 형태로 바꿔 쓴 것이다. 뒤에서 보겠지만 이런 형태가 더 편리한 경우가 있다. 힌트: `not_true_iff_false`.
-/

theorem eqb_neq (x y : Nat) : eqb x y = false ↔ x ≠ y := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (eqb_list)

타입 `α`의 두 원소가 같은지 검사하는 불리언 연산 `eqbA`가 주어졌다고 하자. 이를 이용해 `α`의 원소로 이루어진 리스트 두 개가 같은지 검사하는 `eqbList`를 정의할
수 있다. 아래 `eqbList`의 정의를 완성하고 `eqb_list_true_iff`를 증명해 정의가 맞는지 확인한다.
-/

def eqbList {α : Type} (eqbA : α → α → Bool) (l1 l2 : List α) : Bool := sorry

theorem eqb_list_true_iff {α : Type} (eqbA : α → α → Bool)
    (h : ∀ a1 a2, eqbA a1 a2 = true ↔ a1 = a2) (l1 l2 : List α) :
    eqbList eqbA l1 l2 = true ↔ l1 = l2 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (All_forallb)

Tactics 장의 `forall_exists_challenge` 문제에 나온 `forallb`와 앞에서 정의한 `All`의 관계를 나타내는 다음 정리를 증명한다. 이 파일이 그 문제의 풀이에 의존하지 않도록
`forallb`의 정의를 여기에 다시 적었다.
-/

def forallb {α : Type} (test : α → Bool) : List α → Bool
  | [] => true
  | x :: l' => test x && forallb test l'

theorem forallb_true_iff {α : Type} (test : α → Bool) (l : List α) :
    forallb test l = true ↔ All (fun x => test x = true) l := by
  sorry

/-!
생각해 볼 문제: `forallb`의 중요한 성질 중 이 명세가 담지 못한 것이 있을까?
-/

-- 여기에 작성한다.

/-!
## Lean의 논리

Lean 논리의 핵심은 귀납 구성 계산(Calculus of Inductive Constructions)의 한 갈래다. 수학자들이 엄밀한 정의와 증명을 작성하는 데 쓰는 다른 형식 체계와 몇 가지 중요한
점에서 다르다. 특히 종이 위에서 전개하는 수학의 기초로 널리 쓰이는 선택 공리를 포함한 체르멜로–프렝켈 집합론(ZFC)과 차이가 있다.

이 핵심 위에 Lean 라이브러리는 표준 공리 세 개를 더한다.

  - `propext`: 논리적으로 동치인 명제는 서로 같다. 앞에서 이미 보았다.
  - `Quot.sound`: 관계가 있는 두 원소는 몫 타입에서 같아진다.
  - `Classical.choice`: 타입이 비어 있지 않다는 사실만으로 그 원소 하나를 고를 수 있다.

이 장의 마지막에서는 이 공리들로 무엇을 할 수 있는지 간단히 살펴본다.

### 함수의 외연성

지금까지 본 등식은 주로 귀납 타입(`Nat`, `Bool` 등)의 원소에 관한 것이었다. 하지만 Lean의 등호는 다형적이므로 어느 타입에도 쓸 수 있다. 특히 두 함수 자체가 같다는
명제도 쓸 수 있다. 경우에 따라서는 이런 명제를 Lean이 계산만으로 증명할 수 있다.
-/

example : (fun x : Nat => 3 + x) = (fun x => Nat.pred 4 + x) := rfl

/-!
위 두 함수는 정의를 단순화하는 것만으로 같아지지만, 일반적으로는 더 흥미로운 이유로 두 함수가 같을 수도 있다.

보통 수학에서는 함수 `f`와 `g`가 모든 입력에 대해 같은 출력을 내면 두 함수가 같다고 본다.

```
(∀ x, f x = g x) → f = g
```

이를 함수 외연성의 원리라고 한다.

비형식적으로 말하면 ‘외연적’ 성질이란 대상에서 관찰할 수 있는 동작에 관한 것이다. 함수 외연성은 함수를 인수에 적용해 관찰한 결과들이 그 함수가 무엇인지를 완전히
결정한다는 뜻이다.

Lean에서 함수 외연성은 라이브러리에 있는 정리이며 이름은 `funext`다. 계산만으로 증명되는 것은 아니고, 몫 타입과 공리 `Quot.sound`를 이용해 증명한다.
-/

#check @funext
-- ==> @funext : ∀ {α : Sort u_1} {β : α → Sort u_2} {f g : (x : α) → β x}, (∀ (x : α), f x = g x) → f = g

#print axioms funext
-- ==> 'funext' depends on axioms: [Quot.sound]

/-!
`funext x` 전술은 이 정리를 적용하고 변수 `x`를 도입한다. 이것이 없으면 다음 예에서 막힌다. `x + 1`과 `1 + x`는 계산해도 같은 식이 되지 않으므로 `rfl`은 실패한다. `rw`도
`fun`이 묶은 변수가 들어 있는 식은 다시 쓸 수 없어서 실패한다.
-/

example : (fun x : Nat => x + 1) = (fun x => 1 + x) := by
  fail_if_success rfl
  fail_if_success rw [Nat.add_comm]
  funext x
  rw [Nat.add_comm]

/-!
Lean에 없는 원리가 필요하면 `axiom` 명령으로 추가할 수 있다. `axiom`으로 선언하는 것은 정리를 쓰고 `sorry`로 증명을 건너뛰는 것과 같은 효과가 있다. 다만 공리라고 명시해 두면
나중에 돌아와 증명을 채울 빈칸이 아니라는 점이 독자에게 분명해진다.

Lean의 논리에 새 공리를 추가할 때는 신중해야 한다. 잘못 추가하면 논리 체계의 일관성이 무너져 `False`나 `2 + 2 = 5`를 비롯한 모든 명제를 증명할 수 있게 되기 때문이다. 예를 들어
Lean은 다음 선언을 아무 불평 없이 모두 받아들인다. 그래서 주석 안에만 적어 둔다.

```
axiom two_plus_two : 2 + 2 = 5

theorem oops : False := by
  have h := two_plus_two
  contradiction
```

어떤 공리를 추가해도 안전한지 판별하는 간단한 일반 해법은 없다. 공리들을 특정한 조합으로 함께 써도 일관적인지 보이는 데에는 숙련된 수학자들의 어려운 작업이 필요한 경우가 많다.

다행히 Lean의 표준 공리 세 개는 이런 방식으로 연구되었다. ZFC를 조금 강화한 체계가 일관적이라면 이 공리들도 일관적이라고 알려져 있다.

어떤 증명이 공리에 의존하는지 확인하려면 위에서 `funext`에 했듯이 `#print axioms` 명령을 쓴다. `oops`에 쓰면 `'oops' depends on axioms: [two_plus_two]`라고 출력한다.

#### 연습문제: 별 4개, 표준 (tr_rev_correct)

앞에서 정의한 리스트 뒤집기 함수 `rev`에는 매 단계 `app`을 호출한다는 문제가 있다. `app`의 실행 시간은 리스트 길이에 비례하므로 `rev`의 전체 실행 시간은 점근적으로 제곱 시간이
된다.

인수를 두 개 받는 다음 정의로 개선할 수 있다.
-/

def revAppend {α : Type} : List α → List α → List α
  | [], l2 => l2
  | x :: l1, l2 => revAppend l1 (x :: l2)

def trRev {α : Type} (l : List α) : List α := revAppend l []

/-!
이 `rev`는 꼬리 재귀 함수다. 재귀 호출이 마지막 연산이므로 호출이 돌아온 뒤 `app`을 실행할 필요가 없다. 꼬리 호출을 잘 처리하는 컴파일러는 이 경우 매우 효율적인 코드를
생성한다.

두 정의가 실제로 같은 함수를 나타낸다는 것을 증명한다.
-/

theorem tr_rev_correct {α : Type} : @trRev α = @rev α := by
  sorry

/-!
### 고전 논리와 구성 논리

계산 가능한 함수를 정의할 때 임의의 명제 `P`가 성립하는지 검사할 수 없다는 것을 보았다. 공리 `Classical.choice`를 쓰지 않는다면 증명에도 비슷한 제약이 있다. 직관적으로 당연해
보이는 다음 추론 원리, 곧 배중률은 Lean 논리의 나머지 부분만으로는 유도할 수 없다.
-/

def ExcludedMiddle : Prop := ∀ P : Prop, P ∨ ¬P

/-!
이유를 증명 과정에서 생각해 보자. `P ∨ Q`를 증명할 때는 `left`나 `right`를 쓰므로 어느 쪽이 성립하는지 알아야 한다. 그런데 `ExcludedMiddle`에서 전칭 한정된 `P`는 우리가 아무것도
모르는 임의의 명제다. `left`와 `right` 중 어느 쪽을 골라야 할지 정할 정보가 없다.

다만 `P`의 참·거짓이 어떤 불리언 식 `b`에 반영된다는 것을 알고 있다면 판정은 간단하다. `b`의 값을 확인하면 된다.
-/

theorem restricted_excluded_middle (P : Prop) (b : Bool) (h : P ↔ b = true) : P ∨ ¬P := by
  cases b with
  | true =>
    left
    rw [h]
  | false =>
    right
    rw [h]
    intro contra
    contradiction

/-!
특히 자연수 `n`과 `m`이 같다는 등식 `n = m`에 대해서는 배중률이 성립한다.
-/

theorem restricted_excluded_middle_eq (n m : Nat) : n = m ∨ n ≠ m := by
  apply restricted_excluded_middle (n = m) (eqb n m)
  symm
  exact eqb_eq n m

/-!
이 방법은 바로 판정 가능한 명제에 쓸 수 있다. 라이브러리에는 `Decidable`을 이용한 정리로 들어 있다.
-/

#check @Decidable.em
-- ==> Decidable.em : ∀ (p : Prop) [Decidable p], p ∨ ¬p

example (n m : Nat) : n = m ∨ n ≠ m := Decidable.em _

/-!
그 밖의 명제에는 공리가 필요하다. `Classical.choice`를 `propext`, `funext`와 함께 쓰면 모든 명제에 대해 배중률을 증명할 수 있다. 라이브러리에는 이 정리가 `Classical.em`이라는
이름으로 들어 있다.
-/

#check Classical.em
-- ==> Classical.em (p : Prop) : p ∨ ¬p

#print axioms Classical.em
-- ==> 'Classical.em' depends on axioms: [propext, Classical.choice, Quot.sound]

example : ExcludedMiddle := Classical.em

/-!
`by_cases h : P` 전술은 증명을 `h : P`인 경우와 `h : ¬P`인 경우로 나눈다. `Decidable` 인스턴스가 있으면 그것을 쓰고, 없으면 고전 논리를 쓴다. 이 전술로 이중 부정을 제거할 수
있다는 원리를 증명하면 다음과 같다.
-/

example (P : Prop) (hnn : ¬¬P) : P := by
  by_cases h : P
  · exact h
  · contradiction

/-!
배중률을 가정하지 않는 논리를 구성 논리라고 한다. `Classical.choice`를 뺀 Lean의 논리가 여기에 속한다.

ZFC처럼 임의의 명제에 배중률이 성립하는 논리 체계를 고전 논리라고 한다. 표준 공리를 모두 갖춘 Lean도 고전 논리다.

이렇게 익숙한 원리를 쓰지 않으려는 이유는 무엇일까? 구성적으로 증명한 명제는 고전 논리의 비슷한 명제보다 강한 주장을 담기 때문이다. 특히 공리를 쓰지 않은 `∃ x, P x`의 증명에는
`P x`를 증명할 수 있는 구체적인 `x`가 들어 있다. 다시 말해 그런 존재 증명은 구성적이다.

배중률을 가정하면 어떻게 비구성적 증명이 나오는지 다음 예에서 보자.

주장: 무리수 `a`와 `b` 중에는 `a ^ b`(`a`의 `b`제곱)가 유리수가 되는 쌍이 있다.

증명: `sqrt 2`가 무리수임은 어렵지 않게 보일 수 있다. `sqrt 2 ^ sqrt 2`가 유리수라면 `a = b = sqrt 2`로 놓으면 된다. 그렇지 않으면 `sqrt 2 ^ sqrt 2`는 무리수다. 이 경우
`a = sqrt 2 ^ sqrt 2`, `b = sqrt 2`로 놓으면 `a ^ b = sqrt 2 ^ (sqrt 2 * sqrt 2) = sqrt 2 ^ 2 = 2`이다. ∎

방금 증명을 돌아보자. `sqrt 2 ^ sqrt 2`가 유리수인지 실제로 판정하지 않고도 배중률에 기대어 두 경우를 각각 다뤘다. 그래서 조건을 만족하는 `a`, `b`가 존재한다는 사실은 알지만, 이
증명만으로는 제시한 두 쌍 중 정확히 어느 쌍을 써야 할지 알 수 없다.

구성 논리는 유용하지만 한계도 있다. 고전 논리에서는 쉽게 증명되는 명제가 구성 논리에서는 훨씬 복잡한 증명을 필요로 하기도 하고, 아예 구성적 증명이 없다고 알려진 명제도 있다. 그래서
Lean은 처음부터 고전 논리의 추론을 쓸 수 있게 해 둔다. `simp`, `omega`, `by_cases` 같은 전술은 고전 논리를 사용할 수 있으며, 실제로 사용했는지는 `#print axioms`로 알 수 있다. 이 책에서
다루는 결과는 큰 추가 부담 없이 구성 논리 안에서 전개할 수도 있지만, 여기서 이를 고집하지는 않는다.

구성적 추론에서 어떤 증명 기법을 조심해야 하는지 익히려면 연습이 필요하다. 특히 귀류법을 쓰다 보면 비구성적 증명으로 넘어가기 쉽다. 성질 `P`를 만족하는 `x`, 즉 `P x`인 값이 존재함을
보이려 한다고 하자. 결론이 거짓이라는 `¬∃ x, P x`를 가정하면 `∀ x, ¬P x`는 쉽게 얻는다. 여기서 모순을 이끌어 낸 뒤 존재를 결론 내린다면, `P x`가 성립하는 `x` 값을 하나도 제시하지
않고 증명을 끝낸 셈이다.

구성적 관점에서 문제가 되는 단계는 `¬¬(∃ x, P x)`의 증명을 가지고 `∃ x, P x`까지 증명했다고 하는 것이다. 아래 연습문제에서 보듯 임의의 명제에서 이중 부정을 제거할 수 있다는 원리는
배중률과 동치다. 따라서 `Classical.choice` 없이는 이 추론을 Lean에서 할 수 없다. 라이브러리에는 `Classical.byContradiction` 정리로 들어 있다.
-/

#check @Classical.byContradiction
-- ==> @Classical.byContradiction : ∀ {p : Prop}, (¬p → False) → p

/-!
#### 연습문제: 별 3개, 표준 (excluded_middle_irrefutable)

남은 연습문제에서는 구성 논리의 관점에서 고전 논리의 원리들이 어떤 관계인지 살펴본다. 그러니 `Classical` 이름 공간에 있는 것은 쓰지 않는다. 이를 대신 쓸 수 있는 `by_cases`, `simp`,
`omega`, `grind` 같은 전술도 피한다. 증명을 마친 뒤 `#print axioms`로 확인했을 때 `Classical.choice`가 나오지 않아야 한다.

일반적인 배중률이 Lean 논리의 구성적인 부분과 함께 써도 일관적인지 증명하려면 그 논리 안에서는 수행할 수 없는 복잡한 논증이 필요하다. 하지만 아래 정리에 따르면 특정한 명제 `P` 하나에
대한 판정 가능성, 즉 그 `P`에 한정한 배중률을 공리로 가정하는 것은 언제나 안전하다. 그 공리를 부정하면 모순이 되기 때문이다. 만약 `¬(P ∨ ¬P)`를 증명할 수 있다면 앞서 증명한
`de_morgan_not_or`를 통해 `¬P ∧ ¬¬P`도 증명할 수 있어 모순이다. 그러므로 각 특정 `P`에 대해 `P ∨ ¬P`를 공리로 추가하는 것은 안전하다.

간단히 말해 임의의 개별 명제 `P`에 대해, 구성적인 Lean이 일관적이면 여기에 `P ∨ ¬P`를 더한 체계도 일관적이다.
-/

theorem excluded_middle_irrefutable (P : Prop) : ¬¬(P ∨ ¬P) := by
  sorry

/-!
#### 연습문제: 별 3개, 심화 (not_exists_dist)

고전 논리에서는 다음 두 주장이 동치라는 정리가 성립한다.

```
¬(∃ x, ¬P x)
∀ x, P x
```

앞에서 `dist_not_exists`로 이 동치의 한 방향을 증명했다. 흥미롭게도 반대 방향은 구성 논리에서 증명할 수 없다. 배중률을 가정하면 반대 방향도 따라 나온다는 것을 보인다. 여기서 배중률은
가정 `em`으로 주어진다.
-/

theorem not_exists_dist (em : ExcludedMiddle) {α : Type} (P : α → Prop) :
    ¬(∃ x, ¬P x) → (∀ x, P x) := by
  sorry

/-!
#### 연습문제: 별 5개, 표준, 선택 (classical_axioms)

도전적인 문제를 원하는 독자를 위해 Bertot와 Castéran의 _Coq'Art_ 123쪽에서 가져와 변형한 문제를 소개한다. 다음 다섯 명제와 `ExcludedMiddle`은 각각 고전 논리의 특징을 나타낸다. 어느 것도
`Classical.choice` 없이는 Lean에서 증명할 수 없지만, 이 중 어느 하나만 구성 논리에 더해도 고전 논리를 사용할 수 있다.

이를 확인하려면 여섯 명제, 곧 아래 다섯 명제와 `ExcludedMiddle`이 모두 동치임을 증명한다.

힌트: 모든 명제 쌍을 일일이 비교할 필요는 없다. 여섯 명제를 한 바퀴 도는 함의의 사슬을 증명한다.
-/

def PeirceLaw : Prop := ∀ P Q : Prop, ((P → Q) → P) → P

def DoubleNegationElimination : Prop := ∀ P : Prop, ¬¬P → P

def DeMorganNotAndNot : Prop := ∀ P Q : Prop, ¬(¬P ∧ ¬Q) → P ∨ Q

def ImpliesToOr : Prop := ∀ P Q : Prop, (P → Q) → (¬P ∨ Q)

def ConsequentiaMirabilis : Prop := ∀ P : Prop, (¬P → P) → P

/-!
함의의 사슬은 다음과 같이 쓸 수 있다. 다른 순서로 증명하고 싶다면 명제를 바꿔도 된다.
-/

theorem classical_axioms :
    (ExcludedMiddle → PeirceLaw) ∧
    (PeirceLaw → DoubleNegationElimination) ∧
    (DoubleNegationElimination → DeMorganNotAndNot) ∧
    (DeMorganNotAndNot → ImpliesToOr) ∧
    (ImpliesToOr → ConsequentiaMirabilis) ∧
    (ConsequentiaMirabilis → ExcludedMiddle) := by
  sorry

end LF.Logic
