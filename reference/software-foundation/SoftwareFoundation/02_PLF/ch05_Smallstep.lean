import SoftwareFoundation.«01_LF».ch13_Imp
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.TS.Slang
import SoftwareFoundation.«02_PLF».Support.TS.AttributeDecls

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Smallstep: 작은걸음 실행 의미론

## 큰걸음 평가와 작은걸음 평가

앞서 본 Slang의 평가기는 『논리적 기초』에서 본 Imp의 식과 명령 평가기처럼 ‘큰걸음’ 방식으로
정의했다. 주어진 식이 어떤 최종값으로 평가되는지, 또는 명령과 상태에서 어떤 최종 상태를 얻는지를
‘한 번의 큰 걸음’으로 나타낸다.

```
2 + 2 + 3 * 4 ⇓ 16
```

큰걸음 방식은 여러 경우에 간단하고 자연스럽다. 이 방식을 널리 알린 Gilles Kahn은 이를 *자연
의미론*이라 불렀다. 하지만 이 방식으로 다루기 까다로운 경우도 있다. 대표적으로 *동시성* 프로그래밍
언어에서는 어떤 입력 상태가 어떤 출력 상태로 이어졌는지만으로 프로그램의 동작을 설명할 수 없다.
도중에 어떤 상태들을 거쳤는지도 중요하다. 동시에 실행되는 다른 코드가 바로 그 중간 상태를 관찰할
수 있기 때문이다.

큰걸음 방식에는 좀 더 기술적이지만 마찬가지로 중요한 한계가 하나 더 있다. 식의 값이 *수일 수도
있고 수의 리스트일 수도 있는* 언어를 정의한다고 하자. 확장한 문법으로는 `2 + nil`처럼 이상한 식도
쓸 수 있으므로 산술식의 의미론은 이런 식이 어떻게 동작하는지도 설명해야 한다. 리스트를 어떤
방식으로든 수로 해석하면 모든 산술식이 수로 평가된다는 기존 규약을 유지할 수 있다. 예를 들어 수가
필요한 자리에 리스트가 오면 `0`으로 해석하도록 정할 수도 있다. 하지만 이런 규칙은 다소 임의적이다.

더 자연스러운 방법은 `2 + nil`의 동작이 *정의되지 않았다*고 하는 것이다. 즉 이 식을 평가해서 얻을
수 있는 결과가 없다. 그렇게 정의하기는 쉽다. 평가기 `Aexp.eval`과 `Bexp.eval`을 함수 대신 귀납적
명제로 서술하면 모든 입력에 결과가 있는 전함수가 아니라 일부 입력에서만 결과가 있는 부분함수로
다룰 수 있다.

그런데 반복문이 있는 프로그래밍 언어로 넘어가면 중요한 차이가 드러난다. 프로그램이 결과를 내지
못하는 데는 *서로 다른 두 가지 이유*가 있다. 실행이 무한 반복에 빠질 수도 있고, 수와 리스트를
더하는 등 의미 없는 연산을 시도해 어떤 평가 규칙도 적용할 수 없는 상태에 이를 수도 있다.

비종료와 오류 상태에서 막히는 일은 구분해야 한다. 일반적인 반복 구문을 편리하게 사용하는 대가로
무한 반복의 가능성은 *허용*하지만, 오류 상태에서 막히는 일은 *예방*하고 싶다. 예를 들어 언어에
*타입 검사*를 도입할 수 있다. 다음 장의 주제인 *타입*이 바로 이 문제를 다룬다. 우선 의미론에서
비종료와 잘못된 ‘막힌 상태’를 구별할 방법이 필요하다.

이런 이유로 프로그램의 동작을 더 세밀하게 정의하고 추론하는 방법을 이 장에서 살펴본다. 목표는
큰걸음 `Eval` 관계를 프로그램의 계산이 한 단계씩 어떻게 진행되는지 나타내는 작은걸음 관계로 바꾸는
것이다. *작은걸음* 방식에서는 계산 한 단계를 수행해 식을 더 단순한 형태로 ‘축약’하는 방법을
보인다.

```
2 + 2 + 3 * 4
⟶ 2 + 2 + 12
⟶ 4 + 12
⟶ 16
```

## 작은 예제 언어

설명을 간결하게 하려고 상수와 덧셈만 있는 아주 간단한 언어부터 시작한다. 생성자 이름도 Constant와
Plus의 첫 글자를 따서 `c`와 `p`로 줄여 쓴다. 여기서 쓰는 기법은 더 풍부한 언어에도 그대로 적용할
수 있다. 이 장의 뒤에서는 같은 기법을 Slang의 식과 전체 Imp 언어에 적용한다.
-/

inductive Tm where
  | c (n : Nat)          -- 상수
  | p (t₁ t₂ : Tm)       -- 덧셈

/-!
표준적인 큰걸음 평가기를 함수로 정의하면 다음과 같다.
-/

def evalF (t : Tm) : Nat :=
  match t with
  | .c n => n
  | .p t₁ t₂ => evalF t₁ + evalF t₂

/-!
같은 평가기를 앞과 똑같은 방식으로 쓰되, 이번에는 귀납적으로 정의한 관계로 서술한다. ‘`t`가
`n`으로 평가된다’를 `t ⇓ n`으로 표기한다.

아래의 `notation` 명령은 함께 정의한 관계 `Eval`에 중위 표기 `⇓`를 도입하고 이 연산자가 얼마나
강하게 결합하는지 우선순위를 지정한다. 관계 하나에 표기를 붙이는 간단한 방법이다. 이후 장에서
연산자 하나가 아니라 대상 언어 전체의 문법을 정의할 때는 `declare_syntax_cat`을 사용한다.

```
        -------                (const)
        c n ⇓ n

         t₁ ⇓ n₁
         t₂ ⇓ n₂
    -----------------          (plus)
    p t₁ t₂ ⇓ n₁ + n₂
```
-/

inductive Eval : Tm → Nat → Prop where
  | const (n : Nat) : Eval (.c n) n
  | plus (t₁ t₂ : Tm) (n₁ n₂ : Nat)
      (h₁ : Eval t₁ n₁) (h₂ : Eval t₂ n₂) :
      Eval (.p t₁ t₂) (n₁ + n₂)

notation:50 t " ⇓ " n => Eval t n

/-!
이에 대응하는 *작은걸음* 관계를 `t ⟶ t'`로 표기하며 다음과 같이 정의한다.

```
    -----------------------------   (plus)
    p (c n₁) (c n₂) ⟶ c (n₁ + n₂)

                 t₁ ⟶ t₁'
            ------------------      (plusLeft)
            p t₁ t₂ ⟶ p t₁' t₂

                 t₂ ⟶ t₂'
        --------------------------  (plusRight)
        p (c n₁) t₂ ⟶ p (c n₁) t₂'
```
-/

namespace SimpleArith1

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) :
      Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (n₁ : Nat) (t₂ t₂' : Tm)
      (h : Step t₂ t₂') :
      Step (.p (.c n₁) t₂) (.p (.c n₁) t₂')

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'

/-!
다음 세 가지에 주목하자.

- 여기서 정의하는 것은 축약 한 단계다. 한 번에 `p` 노드 하나만 그 값으로 바뀐다.
- 각 단계에서는 두 피연산자가 모두 상수여서 계산할 준비가 된 `p` 노드 중 *가장 왼쪽*에 있는 것을
  찾아 그 자리에서 다시 쓴다. 첫 번째 규칙은 이 `p` 노드 자체를 바꾸는 방법을, 나머지 두 규칙은
  해당 노드를 찾아가는 방법을 나타낸다.
- 상수 하나뿐인 항은 더 진행할 단계가 없다.

이제 걸음 관계로 추론하는 예를 두 개 살펴보자.

`t₁`이 한 걸음에 `t₁'`이 되면 `p t₁ t₂`는 한 걸음에 `p t₁' t₂`가 된다.
-/

example :
    (.p
      (.p (.c 1) (.c 3))
      (.p (.c 2) (.c 4))) ⟶
    (.p
      (.c 4)
      (.p (.c 2) (.c 4))) := by
  apply Step.plusLeft; apply Step.plus

/-!
#### 연습문제: 별 1개, 표준 (test_step_2)

덧셈의 오른쪽은 왼쪽의 계산이 끝난 뒤에야 한 걸음 진행할 수 있다. `t₂`가 한 걸음에 `t₂'`이 되면
`p (c n) t₂`는 한 걸음에 `p (c n) t₂'`이 된다.
-/

theorem test_step_2 :
    (.p
      (.c 0)
      (.p
        (.c 2)
        (.p
          (.c 1)
          (.c 3))))
      ⟶
    (.p
      (.c 0)
      (.p
        (.c 2)
        (.c 4))) := by
  sorry

/-!
#### 퀴즈

다음 항은 한 걸음에 어떤 항으로 바뀌는가?

```
.p
  (.p
    (.c 1)
    (.c 2))
  (.p
    (.c 1)
    (.c 2))
```

- (A) `.c 6`
- (B) `.p (.c 3) (.p (.c 1) (.c 2))`
- (C) `.p (.p (.c 1) (.c 2)) (.c 3)`
- (D) `.p (.c 3) (.c 3)`
- (E) 해당 없음

#### 퀴즈

다음 항은 어떨까?

```
.c 1
```

- (A) `.c 1`
- (B) `.p (.c 0) (.c 1)`
- (C) 해당 없음
-/

end SimpleArith1

/-!
## 관계

이 장에서는 여러 종류의 한 걸음 관계를 다룬다. 먼저 일반적인 관계의 정의와 정리 몇 가지를 살펴보면
편리하다. *『논리적 기초』*의 선택 장 `Rel`에서는 이 개념들 중 일부를 더 자세히 다룬다. 이곳의
설명이 지나치게 짧게 느껴지면 그 장을 다시 살펴보자.

타입 `α` 위의 *이항 관계*는 `α`의 원소 두 개를 매개변수로 받는 명제들의 모음이다. 즉 `α`에 속하는
두 원소 사이에 어떤 관계가 성립하는지를 나타낸다. 타입 `α` 위의 이항 관계는 `α → α → Prop` 타입을
갖는다.
-/

def Relation (α : Type) := α → α → Prop

/-!
이 장에서 주로 다루는 예는 한 걸음 축약 관계 `⟶`와 아래에서 정의할 여러 걸음 관계 `⟶*`다. 다른
예로는 수 사이의 ‘같다’, ‘작다’, ‘작거나 같다’, ‘제곱이다’ 관계와 리스트나 문자열 사이의
‘접두부이다’ 관계가 있다.

관계가 가질 수 있는 간단한 성질 하나가 *결정성*이다. Slang의 큰걸음 평가처럼 각 원소에 대응하는
원소가 많아야 하나라는 뜻이다.

*정리*: 각 `t`에 대해 `t`가 한 걸음에 도달할 수 있는 `t'`는 많아야 하나다. 첫 번째 걸음의 유도에
대해 귀납해 증명한다.

*증명 개요*: `x`가 한 걸음에 `y₁`에도 `y₂`에도 도달할 수 있다면 `y₁`과 `y₂`가 같음을 보인다.
`x ⟶ y₁`의 유도에 대해 귀납하며, 이 유도에서 마지막으로 쓴 규칙과 주어진 `x ⟶ y₂`의 유도에서
마지막으로 쓴 규칙에 따라 경우를 나눈다.

- 둘 다 `plus`이면 결론이 바로 따라온다.
- 두 유도가 모두 `plusLeft`로 끝나거나 모두 `plusRight`로 끝나면 귀납 가설을 적용한다.
- 한쪽이 `plus`이고 다른 쪽이 `plusLeft` 또는 `plusRight`인 경우는 불가능하다. `plus` 규칙에
  따르면 `x`는 `p t₁ t₂` 꼴이고 `t₁`과 `t₂`는 모두 상수여야 한다. 그런데 다른 규칙에 따르면 `t₁`과
  `t₂` 중 하나가 동시에 `p _` 꼴이어야 한다.
- 마찬가지로 한쪽이 `plusLeft`이고 다른 쪽이 `plusRight`일 수 없다. `x`가 `p t₁ t₂` 꼴이고 `t₁`이
  동시에 `p t₁₁ t₁₂`와 `c n` 두 꼴이어야 하기 때문이다.

이를 형식적으로 쓰면 다음과 같다.
-/

def Deterministic {α : Type} (R : Relation α) : Prop :=
  ∀ x y₁ y₂ : α, R x y₁ → R x y₂ → y₁ = y₂

namespace SimpleArith2

theorem step_deterministic : Deterministic SimpleArith1.Step := by
  intro x y₁ y₂ h₁
  induction h₁ generalizing y₂ with
  | plus n₁ n₂ =>
      intro h₂
      cases h₂ <;> try contradiction
      rfl
  | plusLeft t₁ t₁' t₂ hs ih =>
      intro h₂
      cases h₂ <;> try contradiction
      case plusLeft.plusLeft h => rw [ih _ h]
  | plusRight n₁ t₂ t₂' hs ih =>
      intro h₂
      cases h₂ <;> try contradiction
      case plusRight.plusRight h => rw [ih _ h]

end SimpleArith2

/-!
이 증명에는 반복되는 부분이 있다. `cases h₂`를 쓸 때마다 하위 경우가 셋 생기는데, 그 가운데 `h₁`에
대한 귀납의 현재 경우와 일치하는 하나만 필요하다. 나머지 둘에는 불가능한 가설이 들어 있다. 예를
들어 상수에서 출발하는 걸음 `Step (.c n) t'`은 `Step`의 어떤 생성자로도 만들 수 없다.

이런 하위 경우는 `contradiction` 전술로 배제한다. 이 전술은 가설 가운데 그 자체로 모순인 것을 찾아
목표를 닫는다. 어떤 생성자로도 만들 수 없는 귀납 명제가 가설로 있는 경우도 여기에 포함된다. 그런
가설이 없으면 실패하므로, `try contradiction`이라고 쓰면 필요한 하위 경우는 그대로 남는다. `<;>`는
`cases`가 만든 모든 하위 경우에 이 전술을 적용한다.

귀납과 경우 분석까지 `<;>`로 이으면 불가능한 조합이 한꺼번에 사라지고, 직접 증명해야 하는 세
경우만 남는다.
-/

namespace SimpleArith3

theorem step_deterministic_alt : Deterministic SimpleArith1.Step := by
  intro x y₁ y₂ h₁
  induction h₁ generalizing y₂ <;> intro h₂ <;> cases h₂ <;> try contradiction
  case plus.plus => rfl
  case plusLeft.plusLeft ih _ h => rw [ih _ h]
  case plusRight.plusRight ih _ h => rw [ih _ h]

end SimpleArith3

/-!
### 값

이제 ‘값’이라는 개념을 사용해 한 걸음 축약의 정의를 조금 바꾸어 보자.

`⟶` 관계가 다음과 같은 *추상 기계*를 정의한다고 생각하면 편리하다.

- 어느 시점이든 기계의 *상태*는 하나의 항이다.
- 기계의 *한 걸음*은 계산의 원자적 단위다. 여기서는 덧셈 한 번에 해당한다.
- 기계의 *정지 상태*는 더 수행할 계산이 없는 상태다.

그러면 다음 방법으로 항 `t`를 *실행*할 수 있다.

- `t`를 기계의 초기 상태로 둔다.
- `⟶` 관계를 반복해서 사용해 `t`에서 시작하는 기계 상태열을 얻는다. 각 상태는 한 걸음에 다음
  상태로 간다.
- 더 축약할 수 없을 때 기계의 최종 상태를 읽어 실행 결과로 삼는다.

이 기계의 최종 상태가 항상 어떤 `n`에 대한 `c n` 꼴의 항이라는 점은 직관적으로 분명하다. 이런 항을
*값*이라고 부른다.
-/

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)

/-!
이제 `⟶` 관계의 정의에서 값 개념을 사용하면 `plusRight` 규칙을 좀 더 간결하게 쓸 수 있다.

```
    -----------------------------  (plus)
    p (c n₁) (c n₂) ⟶ c (n₁ + n₂)

                 t₁ ⟶ t₁'
            ------------------     (plusLeft)
            p t₁ t₂ ⟶ p t₁' t₂

                IsValue v₁
                 t₂ ⟶ t₂'
            ------------------     (plusRight)
            p v₁ t₂ ⟶ p v₁ t₂'
```

여기서도 비형식적인 규칙에 사용하는 변수 이름에는 의미가 있다. 관례상 `v₁`은 값만 가리키지만
`t₁`과 `t₂`는 임의의 항을 가리킨다.

이 관례대로라면 명시적인 `IsValue` 가설은 중복이라고 볼 수도 있다. 비형식 규칙을 Lean으로 옮길 때
변수 이름만 보고도 그 가설을 어디에 추가할지 알 수 있기 때문이다. 지금은 비형식 규칙과 Lean 규칙이
긴밀히 대응하도록 남겨 두고, 나중에는 간결하게 쓰기 위해 비형식 규칙에서 생략한다.

형식 규칙은 다음과 같다.
-/

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) :
      Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

notation:40 t:41 " ⟶ " t':41 => Step t t'

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (redo_determinism)

이 변경이 타당한지 확인하기 위해 결정성을 다시 증명해 보자. 먼저 비형식적인 증명을 보자.

*증명 개요*: `x`가 한 걸음에 `y₁`에도 `y₂`에도 도달할 수 있다면 `y₁`과 `y₂`가 같음을 보여야 한다.
`x ⟶ y₁`과 `x ⟶ y₂`의 유도에서 각각 마지막으로 사용한 규칙을 살펴보자.

- 둘 다 `plus`이면 결론이 바로 따라온다.
- 두 유도가 모두 `plusLeft`로 끝나거나 모두 `plusRight`로 끝나면 귀납 가설을 적용한다.
- 한쪽이 `plus`이고 다른 쪽이 `plusLeft` 또는 `plusRight`인 경우는 불가능하다. `plus` 규칙에
  따르면 `x`는 `p t₁ t₂` 꼴이고 `t₁`과 `t₂`는 모두 상수여야 한다. 그런데 다른 규칙에 따르면 `t₁`과
  `t₂` 중 하나가 동시에 `p _` 꼴이어야 한다.
- 한쪽이 `plusLeft`이고 다른 쪽이 `plusRight`인 경우도 불가능하다. 그 경우 `x`는 `p t₁ t₂` 꼴인데,
  `t₁`이 `p t₁₁ t₁₂` 꼴이면서 동시에 값이어야 한다. 값이라면 `c n` 꼴이어야 하므로 모순이다.

증명은 대부분 앞의 증명과 같다. 연습을 위해 형식적 증명은 처음부터 직접 작성해 보고 막힐 때만 앞의
증명을 참고하자. 이제 불가능한 규칙 조합을 배제할 때는 `IsValue`인 항, 곧 `c n`이 한 걸음도 진행할
수 없다는 사실도 사용한다.
-/

theorem step_deterministic : Deterministic Step := by
  sorry

/-!
### 강한 진행성과 정규형

이 작은 언어의 한 걸음 축약은 정의가 비교적 간단하다. 언어가 더 커지면 규칙 하나를 빠뜨려 어떤
항이 아직 값으로 다 축약되지 않았는데도 더는 진행할 수 없게 만들기 쉽다. 다음 정리는 이 언어에서는
그런 실수가 없음을 보여 준다.

*정리*(*강한 진행성*): 항 `t`는 값이거나, `t ⟶ t'`를 만족하는 항 `t'`이 존재한다.

*증명*: `t`에 대해 귀납한다.

- `t = c n`이라고 하자. 그러면 `t`는 값이다.
- `t = p t₁ t₂`라고 하자. 귀납 가설에 따르면 `t₁`은 값이거나 어떤 `t₁'`으로 한 걸음 진행할 수
  있다. `t₂`도 값이거나 어떤 `t₂'`으로 진행할 수 있다. 이제 `p t₁ t₂`가 값이거나 어떤 `t'`으로 한
  걸음 진행함을 보여야 한다.
  - `t₁`과 `t₂`가 모두 값이면 `plus` 규칙에 따라 `t`가 한 걸음 진행한다.
  - `t₁`이 값이고 `t₂`가 한 걸음 진행할 수 있으면 `plusRight`에 의해 `t`도 한 걸음 진행할 수 있다.
  - `t₁`이 한 걸음 진행할 수 있으면 `plusLeft`에 의해 `t`도 한 걸음 진행할 수 있다.

형식적 증명은 다음과 같다.
-/

theorem strong_progress (t : Tm) : IsValue t ∨ ∃ t', t ⟶ t' := by
  induction t with
  | c n => left; constructor
  | p t₁ t₂ ih₁ ih₂ =>
      right
      cases ih₁ with
      | inl hv₁ =>
          cases ih₂ with
          | inl hv₂ =>
              cases hv₁ with
              | const n₁ =>
                  cases hv₂ with
                  | const n₂ =>
                      exists .c (n₁ + n₂)
                      apply Step.plus
          | inr h₂ =>
              obtain ⟨t₂', ht₂⟩ := h₂
              exists .p t₁ t₂'
              apply Step.plusRight
              · exact hv₁
              · exact ht₂
      | inr h₁ =>
          obtain ⟨t₁', ht₁⟩ := h₁
          exists .p t₁' t₂
          apply Step.plusLeft
          exact ht₁

/-!
이 중요한 성질을 *강한 진행성*이라고 한다. 모든 항은 이미 값이거나 다른 항으로 한 걸음 ‘진행’할 수
있기 때문이다. ‘강한’이라는 말은 뒤의 장에서 간단히 *진행성*이라고 부를 더 정교한 형태와 구별하기
위해 붙였다.

‘진행한다’는 개념을 사용하면 이 언어의 값에 관해 흥미로운 사실을 말할 수 있다. 값은 정확히 이
의미로 진행할 수 *없는* 항들이다. ‘더 진행할 수 없는 항’에 *정규형*이라는 이름을 붙이자.
-/

def IsNormalForm {α : Type} (R : Relation α) (t : α) : Prop :=
  ¬ ∃ t', R t t'

/-!
이 정의는 지금 살펴보는 항의 한 걸음 축약 관계뿐 아니라 임의의 타입 `α` 위의 *임의의* 관계 `R`에
대해 정규형을 정의한다. 뒤에서 다른 관계를 다룰 때도 같은 용어를 쓸 것이다.

이 용어를 사용하면 강한 진행성 정리에서 관찰한 사실을 더 일반적인 말로 표현할 수 있다. 일반적인
언어에서 항상 그런 것은 아니지만 이 언어에서는 정규형과 값이 정확히 일치한다.
-/

theorem value_is_nf (v : Tm)
    (h : IsValue v) : IsNormalForm Step v := by
  intro hc
  obtain ⟨t', ht⟩ := hc
  cases h with
  | const n => cases ht

theorem nf_is_value (t : Tm)
    (h : IsNormalForm Step t) : IsValue t := by
  cases strong_progress t with
  | inl hv => exact hv
  | inr hstep => contradiction

theorem nf_same_as_value (t : Tm) :
    IsNormalForm Step t ↔ IsValue t := by
  constructor
  · apply nf_is_value
  · apply value_is_nf

/-!
이 일치가 왜 흥미로울까? `IsValue`는 항을 어떤 꼴로 썼는지에 따라 정의하는 *구문적* 개념이다. 반면
`IsNormalForm`은 항이 어떤 걸음을 취할 수 있는지에 따라 정의하는 *의미론적* 개념이다.

두 개념으로 골라낸 항의 집합이 같아야 한다는 것은 결코 자명하지 않다.

실제로 정의를 조금만 잘못 작성해도 두 개념은 쉽게 *어긋난다*.

예를 들어 아직 축약이 끝나지 않은 항을 값에 포함하도록 `IsValue`를 정의했다고 하자. 아래의
`value_not_same_as_normal_form1`을 비롯한 연습문제를 풀지 않더라도 그런 항의 예는 하나 생각해
보자.
-/

namespace Temp1

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)
  | funny (t₁ : Tm) (n : Nat) : IsValue (.p t₁ (.c n))     -- <---

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

/-!
#### 퀴즈

이 잘못된 `IsValue` 정의를 사용하면 다음 항은 0번 이상 축약해 서로 다른 값 몇 개에 도달할 수
있는가?

```
.p (.p (.c 1) (.c 2)) (.c 3)
```

#### 퀴즈

다음 항이 `Step` 한 걸음으로 도달할 수 있는 서로 다른 항은 몇 개인가?

```
.p (.p (.c 1) (.c 2)) (.p (.c 3) (.c 4))
```

#### 연습문제: 별 3개, 표준, 선택 (value_not_same_as_normal_form1)
-/

theorem value_not_same_as_normal_form :
    ∃ v, IsValue v ∧ ¬ IsNormalForm Step v := by
  exists .p (.c 0) (.c 0)
  constructor
  · apply IsValue.funny
  · sorry

end Temp1

/-!
#### 연습문제: 별 2개, 표준, 선택 (value_not_same_as_normal_form2)

또는 `Step`을 잘못 정의해 이미 값으로 지정한 항이 더 축약되게 할 수도 있다. 이 경우에도 값과
정규형이 같다는 성질이 깨진다.
-/

namespace Temp2

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)               -- 원래 정의

inductive Step : Tm → Tm → Prop where
  | funny (n : Nat) : Step (.c n) (.p (.c n) (.c 0))     -- <--- NEW
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

/-!
#### 퀴즈

이 정의에서 다음 항이 정확히 한 걸음으로 도달할 수 있는 서로 다른 항은 몇 개인가?

```
.p (.c 1) (.c 3)
```
-/

theorem value_not_same_as_normal_form :
    ∃ v, IsValue v ∧ ¬ IsNormalForm Step v := by
  exists .c 5
  constructor
  · apply IsValue.const
  · sorry

end Temp2

/-!
#### 연습문제: 별 3개, 표준, 선택 (value_not_same_as_normal_form3)

마지막으로 `IsValue`와 `Step`의 정의에 따라 값도 *아니고* 한 걸음도 진행할 수 *없는* 항이 생길 수
있다. 이런 항을 *막혔다*고 한다. 이 예에서는 의미론을 잘못 정의해 그런 항이 생겼지만, 뒤에서는
언어를 올바르게 정의했어도 일부 항이 막히도록 허용하는 것이 자연스러운 상황을 살펴본다. 아래
정의에서 `plusRight`가 빠졌다는 점에 주목하자.
-/

namespace Temp3

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)

/-!
#### 퀴즈

이 정의에서 다음 항이 한 걸음으로 도달할 수 있는 항은 몇 개인가?

```
.p (.c 1) (.p (.c 1) (.c 2))
```
-/

theorem value_not_same_as_normal_form :
    ∃ t, ¬ IsValue t ∧ IsNormalForm Step t := by
  exists .p (.c 1) (.p (.c 1) (.c 2))
  constructor
  · sorry
  · sorry

end Temp3

/-!
### 추가 연습문제

또 다른 간단한 언어를 보자. 이번에는 수와 덧셈식 대신 불리언 참과 거짓, 그리고 조건식만으로 항을
구성한다.
-/

namespace PLF.Smallstep.Temp4

inductive Term where
  | tru | fls
  | test (c yes no : Term)

inductive Value : Term → Prop where
  | tru : Value .tru
  | fls : Value .fls

inductive Step : Term → Term → Prop where
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)

/-!
#### 연습문제: 별 1개, 표준, 선택 (smallstep_bools)

다음 명제 중 어떤 것을 증명할 수 있는가? 생각만 해 보는 문제지만, 더 도전하고 싶다면 해당 명제나
그 부정을 정리로 서술해 Lean에서 직접 증명해도 좋다.
-/

def bool_step_prop1 := Step .fls .fls
def bool_step_prop2 := Step (.test .tru (.test .tru .tru .tru) (.test .fls .fls .fls)) .tru
def bool_step_prop3 := Step (.test (.test .tru .tru .tru) (.test .tru .tru .tru) .fls)
                            (.test .tru (.test .tru .tru .tru) .fls)

/-!
#### 연습문제: 별 3개, 표준, 선택 (strong_progress_bool)

덧셈식에 대한 진행성 정리를 증명했듯이 불리언 식에서도 같은 정리를 증명할 수 있다.
-/

theorem strong_progress_bool (t : Term) : Value t ∨ ∃ u, Step t u := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (step_deterministic)
-/

theorem step_deterministic : Deterministic Step := by sorry

namespace Temp5

/-!
#### 연습문제: 별 2개, 표준 (smallstep_bool_shortcut)

불리언 식의 걸음 관계에 ‘단락’ 규칙을 추가하고 싶다고 하자. 조건식의 두 분기가 같은 값(`tru` 또는
`fls`)이면 조건을 아직 값으로 축약하지 않았더라도 전체 조건식을 그 값으로 한 걸음에 축약한다. 예를
들어 다음 명제를 증명할 수 있기를 바란다.

```
.test (.test .tru .tru .tru) .fls .fls ⟶ .fls
```

이 동작을 구현하는 생성자를 걸음 관계에 추가하고 `bool_step_prop4_holds`를 증명해 보자.
-/

inductive Step : Term → Term → Prop where
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)
  -- 여기에 생성자를 추가하라.

def bool_step_prop4 := Step (.test (.test .tru .tru .tru) .fls .fls) .fls

theorem bool_step_prop4_holds : bool_step_prop4 := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (properties_of_altered_step)

불리언 식의 원래 `Step`에 대해서는 결정성과 강한 진행성 정리가 모두 성립함을 보일 수 있다(위의
연습문제). 이제 단락 생성자를 추가하면 어떻게 될까?

- `Step` 관계는 여전히 결정적인가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명하라. 선택: 답이
  옳음을 Lean으로 증명하라.
- 강한 진행성 정리는 성립하는가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명하라. 선택: 답이
  옳음을 Lean으로 증명하라.
- 일반적으로 원래 걸음 관계에서 생성자를 하나 이상 제거하면 강한 진행성이 성립하지 않게 할 수
  있는가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명하라.
-/

end Temp5
end PLF.Smallstep.Temp4

/-!
## 여러 걸음 축약

지금까지 다룬 *한 걸음 축약* 관계 `⟶`는 프로그램을 실행하는 추상 기계의 개별 계산 단계를
형식화한다. 같은 기계로 프로그램을 끝까지 축약해 최종 결과를 구할 수도 있다. 이를 다음과 같이
형식화한다.

- 먼저 *여러 걸음 축약 관계* `⟶*`를 정의한다. 항 `t`에서 한 걸음 축약을 0번 이상 반복해 항 `t'`에
  도달할 수 있으면 두 항은 이 관계에 있다.
- 그런 다음 항 `t`의 ‘결과’를 `t`에서 여러 걸음 축약해 도달할 수 있는 정규형으로 정의한다.

서로 다른 한 걸음 관계에서도 여러 걸음 축약을 반복해서 쓰게 되므로 이를 일반적으로 정의하자. 관계
`R`(예를 들어 걸음 관계 `⟶`)가 주어졌을 때 새 관계 `Multi R`를 다음과 같이 정의하고, 이를 *`R`의
여러 걸음 폐포*라고 한다. 『논리적 기초』의 `Rel` 장에서는 같은 관계를 `Steps`라고 불렀다.
-/

inductive Multi {α : Type} (R : Relation α) : α → α → Prop where
  | refl (x : α) : Multi R x x
  | step (x y z : α) (h₁ : R x y) (h₂ : Multi R y z) : Multi R x z

/-!
이 정의에 따르면 `Multi R`는 다음 중 하나를 만족하는 원소 `x`와 `y`를 연결한다.

- `x = y`이거나,
- `R x y`이거나,
- 다음 조건을 만족하는 비어 있지 않은 순서열 `z₁`, `z₂`, …, `zₙ`이 존재한다.

```
R x z₁
R z₁ z₂
...
R zₙ y
```

직관적으로 `R`이 계산 한 단계를 나타낸다면 `z₁ ... zₙ`은 `x`에서 `y`로 가는 도중의 중간
상태들이다.

항에 대한 `Multi Step` 관계를 `⟶*`로 쓴다.
-/

notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

/-!
`Multi R`에는 몇 가지 중요한 성질이 있다.

첫째, 항은 0걸음 만에 자기 자신에 도달할 수 있으므로 이 관계가 *반사적*임은 분명하다. `Multi.refl`
생성자가 바로 이 사실을 나타내므로 이런 목표는 언제나 `exact .refl _`로 해결할 수 있다. 이 경우는
자주 나오므로 `@[refl]` 속성을 붙여 생성자를 *반사성 보조정리*로 등록해 두자. 그러면 `rfl` 전술은
`x = x`를 증명하듯 0걸음 실행도 증명한다.
-/

attribute [refl] Multi.refl

example : (.c 5 : Tm) ⟶* .c 5 := by rfl

/-!
축약 순서열의 *끝*에서도 이 등록이 유용하다. 마지막 `Multi.step`을 적용하면 어떤 항과 자기 자신을
연결하는 목표가 남는데, `rfl`이 그 목표를 해결한다.
-/

example : (.p (.c 1) (.c 2)) ⟶* .c (1 + 2) := by
  apply Multi.step (y := .c (1 + 2))
  · exact .plus 1 2
  · rfl

/-!
둘째, 이 관계는 `R`를 *포함*한다. 한 걸음 축약은 여러 걸음 실행의 특수한 경우다. 그래서 ‘`R`의
여러 걸음 폐포’라는 표현에 ‘폐포’라는 말을 쓴다.
-/

theorem multi_single {α : Type} (R : Relation α) (x y : α)
    (h : R x y) : Multi R x y := by
  apply Multi.step (y := y)
  · exact h
  · rfl

/-!
셋째, `Multi R`는 *추이적*이다.
-/

theorem multi_trans {α : Type} (R : Relation α) (x y z : α)
    (g : Multi R x y) (h : Multi R y z) : Multi R x z := by
  induction g with
  | refl a => exact h
  | step a b c h₁ h₂ ih =>
      apply Multi.step (y := b)
      · exact h₁
      · exact ih h

/-!
특히 항에 대한 `Multi Step` 관계에서는 `t₁ ⟶* t₂`이고 `t₂ ⟶* t₃`이면 `t₁ ⟶* t₃`이다.

#### 퀴즈

다음 수 사이의 관계 중 어떤 `R`을 택해도 `Multi R`로 표현할 수 *없는* 것은 무엇인가?

- (A) 작거나 같다
- (B) 엄밀히 작다
- (C) 같다
- (D) 해당 없음

### 예제

다음은 `Multi Step` 관계가 성립하는 구체적인 예다.
-/

example :
    (.p (.p (.c 0) (.c 3)) (.p (.c 2) (.c 4)))
      ⟶* .c ((0 + 3) + (2 + 4)) := by
  apply Multi.step (y := .p (.c (0 + 3)) (.p (.c 2) (.c 4)))
  · apply Step.plusLeft
    apply Step.plus
  apply Multi.step (y := .p (.c (0 + 3)) (.c (2 + 4)))
  · apply Step.plusRight
    · apply IsValue.const
    · apply Step.plus
  · apply multi_single
    apply Step.plus

/-!
중간 항을 일일이 적을 필요는 없다. 인자 `y`를 생략하면 `apply Multi.step`이 그 자리에 메타변수를
두고, 첫 번째 하위 목표인 한 걸음을 증명하는 과정에서 그 값이 정해진다.
-/

example :
    (.p (.p (.c 0) (.c 3)) (.p (.c 2) (.c 4)))
      ⟶* .c ((0 + 3) + (2 + 4)) := by
  apply Multi.step
  · apply Step.plusLeft
    apply Step.plus
  apply Multi.step
  · apply Step.plusRight
    · apply IsValue.const
    · apply Step.plus
  apply Multi.step
  · apply Step.plus
  apply Multi.refl

/-!
#### 연습문제: 별 1개, 표준, 선택 (test_multistep_2)
-/

example : (.c 3 : Tm) ⟶* .c 3 := sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (test_multistep_3)
-/

example : (.p (.c 0) (.c 3)) ⟶* .p (.c 0) (.c 3) := sorry

/-!
#### 연습문제: 별 2개, 표준 (test_multistep_4)
-/

theorem test_multistep_4 :
    (.p (.c 0) (.p (.c 2) (.p (.c 0) (.c 3))))
      ⟶* (.p (.c 0) (.c (2 + (0 + 3)))) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (test_multistep_rfl)

다음 축약을 증명하라. 마지막 단계에서는 `multi_single` 대신 `rfl`을 사용하라.
-/

theorem test_multistep_rfl :
    (.p (.p (.c 1) (.c 2)) (.c 4)) ⟶* .c ((1 + 2) + 4) := by
  sorry

/-!
### 정규형 다시 보기

`t`가 0걸음 이상을 거쳐 `t'`으로 축약되고 `t'`이 정규형이면 ‘`t'`은 *`t`의 정규형 중 하나*’라고
한다.
-/

def IsNormalFormOf {α : Type} (R : Relation α) (t t' : α) : Prop :=
  Multi R t t' ∧ IsNormalForm R t'

/-!
이 언어에서 한 걸음 축약이 결정적임은 이미 보았다. 주어진 항이 한 걸음을 취하는 방법은 많아야
하나다. 따라서 `t`가 정규형에 도달할 수 있다면 그 정규형은 유일하다.

즉 `IsNormalFormOf Step t t'`은 ‘`t'`은 `t`의 *유일한* 정규형이다’라고 읽어도 된다.

#### 연습문제: 별 3개, 표준, 선택 (normal_forms_unique)
-/

theorem normal_forms_unique :
    Deterministic (IsNormalFormOf Step) := by
  -- 증명은 다음에 주어진 설정을 그대로 사용해 시작하기를 권한다.
  intro x y₁ y₂ p₁ p₂
  obtain ⟨p₁₁, p₁₂⟩ := p₁
  obtain ⟨p₂₁, p₂₂⟩ := p₂
  sorry

/-!
이 언어에서는 더 강한 성질도 성립한다. *모든* 항 `t`가 유한한 걸음 안에 정규형에 도달한다. 따라서
`IsNormalFormOf`는 *전함수*에 해당한다. 이런 `Step` 관계를 *정규화하는* 관계라고 한다. 뒤에서 만날
모든 언어가 이 성질을 만족하는 것은 아니다. 증명을 위해 합동성 보조정리 두 개를 준비하자. `t`가
여러 걸음에 걸쳐 `t'`으로 축약된다면 `t`가 `p`의 첫 번째 인자에 놓여도 `t` 안에서 같은 순서로
축약할 수 있다. `t`가 두 번째 인자일 때도 첫 번째 인자가 값이라면 마찬가지다.
-/

def Normalizing {α : Type} (R : Relation α) : Prop :=
  ∀ t, ∃ t', IsNormalFormOf R t t'

theorem multistep_congr_1 (t₁ t₁' t₂ : Tm) (h : t₁ ⟶* t₁') :
    (.p t₁ t₂) ⟶* (.p t₁' t₂) := by
  induction h with
  | refl x => exact .refl _
  | step x y z h₁ h₂ ih =>
      apply Multi.step (y := .p y t₂)
      · apply Step.plusLeft
        exact h₁
      · exact ih

/-!
#### 연습문제: 별 2개, 표준 (multistep_congr_2)
-/

theorem multistep_congr_2 (v₁ t₂ t₂' : Tm) (hv : IsValue v₁)
    (h : t₂ ⟶* t₂') :
    (.p v₁ t₂) ⟶* (.p v₁ t₂') := by
  sorry

/-!
이 보조정리들을 사용하면 본 정리는 간단한 귀납으로 증명할 수 있다.

*정리*: `Step` 관계는 정규화하는 관계다. 즉 모든 `t`에 대해 `t`가 `t'`으로 축약되고 `t'`이
정규형인 어떤 `t'`이 존재한다.

*증명 개요*: 항에 대해 귀납한다. 경우는 두 가지다.

- 어떤 `n`에 대해 `t = c n`인 경우다. 여기서는 `t`가 한 걸음도 진행하지 않으므로 `t' = t`로
  잡는다. 왼쪽 조건은 반사성으로 증명한다. 오른쪽 조건은 (a) `nf_same_as_value`에 따라 값은
  정규형이며 (b) `const`에 따라 `t`가 값이라는 사실에서 따라온다.
- 어떤 `t₁`과 `t₂`에 대해 `t = p t₁ t₂`인 경우다. 귀납 가설에 따라 `t₁`과 `t₂`는 각각 정규형
  `t₁'`과 `t₂'`으로 축약된다. `nf_same_as_value`에 의해 정규형은 값이므로 어떤 `n₁`과 `n₂`에 대해
  `t₁' = c n₁`, `t₂' = c n₂`이다. 이제 `multistep_congr_1`과 `multistep_congr_2`로 `t₁`과 `t₂`의
  `⟶*` 유도를 조합하면 `p t₁ t₂`가 여러 걸음에 걸쳐 `t' = c (n₁ + n₂)`로 축약됨을 보일 수 있다.
  마지막으로 `c (n₁ + n₂)`는 값이므로 정규형이다.

형식적 증명에서 `rw`는 등식뿐 아니라 ‘필요충분조건’ 명제에도 쓸 수 있다는 점을 눈여겨보자.
`rw [nf_same_as_value]`는 목표 `IsNormalForm Step t`를 `IsValue t`로 바꾼다. 논리적으로 동치인
명제를 같은 명제로 만드는 Lean의 공리 `propext`가 그 바탕에 있다. 반대로
`(nf_same_as_value _).mp`는 동치의 한 방향을 가설에 적용한다.
-/

theorem step_normalizing : Normalizing Step := by
  intro t
  induction t with
  | c n =>
      exists .c n
      constructor
      · apply Multi.refl
      · rw [nf_same_as_value]
        apply IsValue.const
  | p t₁ t₂ ih₁ ih₂ =>
      obtain ⟨t₁', hs₁, hnf₁⟩ := ih₁
      obtain ⟨t₂', hs₂, hnf₂⟩ := ih₂
      obtain ⟨n₁⟩ := (nf_same_as_value _).mp hnf₁
      obtain ⟨n₂⟩ := (nf_same_as_value _).mp hnf₂
      exists .c (n₁ + n₂)
      constructor
      · apply multi_trans _ _ _ _ (multistep_congr_1 t₁ (.c n₁) t₂ hs₁)
        apply multi_trans _ _ _ _ (multistep_congr_2 (.c n₁) t₂ (.c n₂) (.const n₁) hs₂)
        apply multi_single
        apply Step.plus
      · rw [nf_same_as_value]
        apply IsValue.const

/-!
### 큰걸음 평가와 작은걸음 평가의 동치

이 작은 프로그래밍 언어의 실행 의미론을 큰걸음과 작은걸음 두 방식으로 정의했다. 두 정의가 실제로
같은 동작을 나타낼까?

답은 그렇다. 증명에는 몇 단계가 필요하며 세부 사항은 연습문제로 남긴다. 두 방향을 나누어 살펴보자.
먼저 큰걸음 평가가 성립하면 여러 걸음 축약으로 값에 도달함을 보인다.

#### 연습문제: 별 3개, 표준 (multistep_of_eval)
-/

theorem multistep_of_eval (t : Tm) (n : Nat) (h : t ⇓ n) :
    t ⟶* .c n := by
  sorry

/-!
다음 그림에서 증명의 핵심을 볼 수 있다.

```
p t₁ t₂ ⟶            (by plusLeft)
p t₁' t₂ ⟶           (by plusLeft)
p t₁'' t₂ ⟶          (by plusLeft)
...
p (c n₁) t₂ ⟶        (by plusRight)
p (c n₁) t₂' ⟶       (by plusRight)
p (c n₁) t₂'' ⟶      (by plusRight)
...
p (c n₁) (c n₂) ⟶    (by plus)
c (n₁ + n₂)
```

즉 `p t₁ t₂` 꼴의 항을 여러 걸음 축약할 때는 세 단계를 거친다.

- 먼저 `plusLeft`를 필요한 만큼 사용해 `t₁`을 정규형으로 축약한다. `nf_same_as_value`에 따라 그
  정규형은 어떤 `n₁`에 대한 `c n₁` 꼴이다.
- 다음으로 `plusRight`를 필요한 만큼 사용해 `t₂`를 정규형으로 축약한다. 이 정규형 역시 어떤 `n₂`에
  대한 `c n₂` 꼴이다.
- 마지막으로 `plus`를 한 번 사용해 `p (c n₁) (c n₂)`를 `c (n₁ + n₂)`로 축약한다.

이 과정을 형식화할 때는 앞서 증명한 합동성 보조정리들과 `⟶*`의 기본 성질을 사용한다. 이 관계는
반사적이고 추이적이며 `⟶`를 포함한다.

#### 연습문제: 별 3개, 표준, 선택 (multistep_of_eval_inf)

`multistep_of_eval`의 증명을 자세한 비형식적 증명으로 작성하라. 필기 문제이므로 여기에 채워 넣을
Lean 증명은 없다.

역방향에는 한 걸음 축약과 큰걸음 평가의 관계를 나타내는 보조정리 하나가 필요하다. 작은 한 걸음은
큰걸음으로 평가한 값을 보존한다. 걸음 유도에 대해 귀납할 때는 `induction hs generalizing n`처럼
`n`을 일반화해 두어야 한다. 부분항을 평가한 수와 전체 항을 평가한 수는 서로 다르기 때문이다.

#### 연습문제: 별 3개, 표준 (eval_of_step)
-/

theorem eval_of_step (t t' : Tm) (n : Nat) (hs : t ⟶ t')
    (he : t' ⇓ n) : t ⇓ n := by
  sorry

/-!
모든 정규형은 값이라는 사실을 별도로 정리하고 나면, 작은걸음 축약에서 큰걸음 평가가 따라온다는
것을 쉽게 증명할 수 있다. 가설 `IsNormalFormOf t t'` 안에 있는 여러 걸음 축약 순서열에 대해
귀납하면 된다. 증명을 시작하기 전에 명제의 의미부터 분명히 이해하자.

#### 연습문제: 별 3개, 표준 (eval_of_multistep)
-/

theorem eval_of_multistep (t t' : Tm) (h : IsNormalFormOf Step t t') :
    ∃ n, t' = .c n ∧ t ⇓ n := by
  sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (interp_tm)

항의 큰걸음 평가를 함수 `evalF`로도 정의했다는 점을 떠올려 보자. 이 함수가 관계로 정의한 의미론과
동치임을 증명하라. 힌트: 방금 `Eval`과 정규형까지의 여러 걸음 축약이 동치임을 증명했으므로
논리적으로는 어느 쪽을 골라도 된다. 다만 한쪽이 증명하기 더 쉽다.
-/

theorem evalF_eval (t : Tm) (n : Nat) : evalF t = n ↔ t ⇓ n := by
  sorry

/-!
### 수와 불리언 합치기

지금까지 산술식과 조건식을 따로 다뤘다. 다음 연습문제에서는 둘이 어떻게 상호작용하는지 살펴본다.
-/

namespace PLF.Smallstep.Combined

inductive Term where
  | const (n : Nat)
  | plus (a b : Term)
  | tru | fls
  | test (c yes no : Term)

inductive Value : Term → Prop where
  | const : Value (.const n)
  | tru : Value .tru
  | fls : Value .fls

inductive Step : Term → Term → Prop where
  | add : Step (.plus (.const m) (.const n)) (.const (m + n))
  | plus₁ : Step a b → Step (.plus a t) (.plus b t)
  | plus₂ : Value v → Step a b → Step (.plus v a) (.plus v b)
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)

/-!
앞에서 덧셈식과 조건식 각각에 대해 다음 두 성질을 살펴보았다.

- 걸음 관계가 결정적이다.
- 모든 항은 값이거나 한 걸음 진행할 수 있다는 강한 진행성 보조정리가 성립한다.

두 문법을 합친 언어에서도 이 두 성질이 성립하는지 각각 형식적으로 증명하거나 반증해 보자. 아래의
두 명제는 어느 쪽이든 골라 증명할 수 있도록 논리합(`∨`)으로 서술했다. 고전 논리를 쓰면 아무것도
알려 주지 않은 채 논리합 전체를 증명할 수도 있지만, 이 문제의 목적은 `left`와 `right` 중 하나를
골라 증명하는 것이다.

#### 연습문제: 별 3개, 표준 (combined_step_deterministic)
-/

theorem combined_step_deterministic : Deterministic Step ∨ ¬ Deterministic Step := by sorry

/-!
#### 연습문제: 별 3개, 표준 (combined_strong_progress)
-/

theorem combined_strong_progress :
    (∀ t, Value t ∨ ∃ u, Step t u) ∨ ¬ (∀ t, Value t ∨ ∃ u, Step t u) := by sorry

end PLF.Smallstep.Combined

/-!
## Slang의 작은걸음 의미론

이제 좀 더 본격적인 예로 넘어가자. 지금까지 쓴 생성자가 두 개뿐인 언어 대신 Slang 장에서 본
산술식과 불리언 식의 작은걸음 의미론을 다룬다. 여기에는 뺄셈, 곱셈, 불리언 연산자도 있다.

이 식들의 작은걸음 축약 관계는 지금까지 다룬 언어를 자연스럽게 확장한 것이다. 규칙을 읽기 쉽도록
산술식과 불리언 식의 걸음 관계에 각각 `⟶a`와 `⟶b`라는 기호를 붙인다.

`Slang` 이름공간에서 작업하며 `Slang` 장(이 권의 `Support/TS/Slang.lean` 파일)에서 정의한 산술식과
불리언 식의 구문(`Aexp`, `Bexp`)과 큰걸음 평가기 `Aexp.eval`을 재사용한다.
-/

namespace Slang

/-!
### 산술식

산술식의 *값*, 곧 아래에서 정의할 작은걸음 관계의 정규형은 숫자 리터럴뿐이다.
-/

inductive IsAValue : Aexp → Prop where
  | num (n : Nat) : IsAValue (.num n)

/-!
산술식의 작은걸음 관계는 다음과 같다. 복합식에서는 왼쪽 피연산자를 먼저 축약한다. 그 피연산자가
값이 되면 오른쪽 피연산자를 축약하고, 둘 다 값이 되면 연산 결과를 계산한다. `+`의 규칙은 모두
보이지만 `−`와 `×`의 규칙도 모양은 정확히 같다.

```
         a₁ ⟶a a₁'
    -------------------       (plusLeft)
    a₁ + a₂ ⟶a a₁' + a₂

        IsAValue v₁
         a₂ ⟶a a₂'
    -------------------       (plusRight)
    v₁ + a₂ ⟶a v₁ + a₂'

    ------------------------  (plus)
    n₁ + n₂ ⟶a num (n₁ + n₂)
```
-/

inductive AStep : Aexp → Aexp → Prop where
  | plusLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.plus a₁ a₂) (.plus a₁' a₂)
  | plusRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.plus v₁ a₂) (.plus v₁ a₂')
  | plus (n₁ n₂ : Nat) :
      AStep (.plus (.num n₁) (.num n₂)) (.num (n₁ + n₂))
  | minusLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.minus a₁ a₂) (.minus a₁' a₂)
  | minusRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.minus v₁ a₂) (.minus v₁ a₂')
  | minus (n₁ n₂ : Nat) :
      AStep (.minus (.num n₁) (.num n₂)) (.num (n₁ - n₂))
  | multLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.mult a₁ a₂) (.mult a₁' a₂)
  | multRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.mult v₁ a₂) (.mult v₁ a₂')
  | mult (n₁ n₂ : Nat) :
      AStep (.mult (.num n₁) (.num n₂)) (.num (n₁ * n₂))

scoped notation:40 a:41 " ⟶a " a':41 => AStep a a'

/-!
`AStep`의 타입은 정확히 `Aexp → Aexp → Prop`이다. 즉 위의 *관계* 절에서 정의한 `Relation Aexp`에
해당한다. 따라서 그 절의 일반 개념인 `Deterministic`, `IsNormalForm`, 여러 걸음 폐포 `Multi` 등을
그대로 적용할 수 있다.

다음은 한 걸음 축약의 예다. 왼쪽 피연산자 `3`이 이미 값이므로 한 걸음 진행하는 것은 오른쪽
피연산자다.
-/

example :
    (Aexp.plus (.num 3) (.plus (.num 2) (.num 1)))
      ⟶a (.plus (.num 3) (.num 3)) := by
  apply AStep.plusRight
  · apply IsAValue.num
  · apply AStep.plus

/-!
#### 연습문제: 별 2개, 표준 (strong_progress_arith)

모든 산술식은 값이거나 한 걸음 진행할 수 있다. 작은 예제 언어에서 증명한 *강한 진행성*을 더 풍부한
`Slang` 산술식에 대해서도 증명하라.
-/

theorem strong_progress_arith (a : Aexp) :
    IsAValue a ∨ ∃ a', a ⟶a a' := by
  sorry

/-!
### 불리언 식

불리언 식의 작은걸음 관계는 비교식 안의 산술 부분식을 `⟶a`로 축약한 뒤 비교 연산을 수행한다.
불리언 리터럴에 적용된 `¬`와 `∧`는 결과가 정해지는 대로 단락 평가한다.

여기서는 아래 `⟶b`의 정의에 불리언 값이 따로 필요하지 않아서 정의하지 않는다. 왜 필요하지 않을까?
언어가 조금 더 복잡하다면 필요할 수도 있는데 왜 그럴까?

이번에도 대표적인 규칙만 보인다. `neq`, `le`, `gt`는 `eq`와 같은 형태다.

```
            a₁ ⟶a a₁'
       -------------------   (eqLeft)
       a₁ = a₂ ⟶b a₁' = a₂

           IsAValue v₁
            a₂ ⟶a a₂'
       -------------------   (eqRight)
       v₁ = a₂ ⟶b v₁ = a₂'

       --------------------  (eq)
       n₁ = n₂ ⟶b (n₁ = n₂)

            b₁ ⟶b b₁'
          -------------      (notStep)
          ¬ b₁ ⟶b ¬ b₁'

        ---------------      (notTrue)
        ¬ true ⟶b false

    -------------------      (andFalse)
    false ∧ b₂ ⟶b false
```

형식 규칙은 다음과 같다.
-/

inductive BStep : Bexp → Bexp → Prop where
  | eqLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.eq a₁ a₂) (.eq a₁' a₂)
  | eqRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.eq v₁ a₂) (.eq v₁ a₂')
  | eq (n₁ n₂ : Nat) :
      BStep (.eq (.num n₁) (.num n₂)) (.bool (decide (n₁ = n₂)))
  | neqLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.neq a₁ a₂) (.neq a₁' a₂)
  | neqRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.neq v₁ a₂) (.neq v₁ a₂')
  | neq (n₁ n₂ : Nat) :
      BStep (.neq (.num n₁) (.num n₂)) (.bool (decide (n₁ ≠ n₂)))
  | leLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.le a₁ a₂) (.le a₁' a₂)
  | leRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.le v₁ a₂) (.le v₁ a₂')
  | le (n₁ n₂ : Nat) :
      BStep (.le (.num n₁) (.num n₂)) (.bool (decide (n₁ ≤ n₂)))
  | gtLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.gt a₁ a₂) (.gt a₁' a₂)
  | gtRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.gt v₁ a₂) (.gt v₁ a₂')
  | gt (n₁ n₂ : Nat) :
      BStep (.gt (.num n₁) (.num n₂)) (.bool (decide (n₁ > n₂)))
  | notStep {b₁ b₁' : Bexp}
      (h : BStep b₁ b₁') :
      BStep (.not b₁) (.not b₁')
  | notTrue : BStep (.not (.bool true)) (.bool false)
  | notFalse : BStep (.not (.bool false)) (.bool true)
  | andStep {b₁ b₁' b₂ : Bexp}
      (h : BStep b₁ b₁') :
      BStep (.and b₁ b₂) (.and b₁' b₂)
  | andTrueStep {b₂ b₂' : Bexp} (h : BStep b₂ b₂') :
      BStep (.and (.bool true) b₂) (.and (.bool true) b₂')
  | andFalse (b₂ : Bexp) : BStep (.and (.bool false) b₂) (.bool false)
  | andTrueTrue : BStep (.and (.bool true) (.bool true)) (.bool true)
  | andTrueFalse :
      BStep (.and (.bool true) (.bool false)) (.bool false)

scoped notation:40 b:41 " ⟶b " b':41 => BStep b b'

/-!
불리언 식의 예를 보자. 비교 연산의 왼쪽 피연산자가 먼저 축약된다.
-/

example :
    (Bexp.le (.plus (.num 1) (.num 1)) (.num 3))
      ⟶b (.le (.num 2) (.num 3)) := by
  apply BStep.leLeft
  apply AStep.plus

/-!
#### 퀴즈

`Slang` 식의 작은걸음 의미론은 다음 성질 중 어떤 것을 만족하는가? 각각 예 또는 아니요로 답하라.

- 결정성
- 강한 진행성(값이 아닌 항은 모두 한 걸음 진행할 수 있다)
- 값과 정규형의 일치(‘막힌’ 항이 없다)
- 걸음 관계의 정규화 성질(평가가 항상 종료한다)

첫 번째 답을 증명해 보자. 두 걸음 관계는 모두 *결정적*이다. ‘오른쪽 피연산자를 한 걸음 진행하는’
규칙에 왼쪽 피연산자가 값이어야 한다는 조건이 있으므로 어떤 항에든 적용할 수 있는 규칙은 많아야
하나다.

#### 연습문제: 별 3개, 표준 (astep_deterministic)

산술식의 걸음 관계는 결정적이다. 증명 구조는 작은 예제 언어에서 값 개념을 사용해 결정성을 증명할
때와 같다. 이를 `+`, `−`, `×`에 대해 반복한다. 규칙이 엇갈려 적용되는 불가능한 경우에는 값
`num n`이 한 걸음도 진행할 수 없다는 사실을 사용한다.
-/

theorem astep_deterministic : Deterministic AStep := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (bstep_deterministic)

불리언 식의 걸음 관계도 결정적이다. 비교 연산인 `eq`, `neq`, `le`, `gt`는 `⟶a`로 피연산자를
축약하므로 `astep_deterministic`의 결정성을 그대로 이용할 수 있다. `¬`와 단락 평가되는 `∧`에서는
몇 가지 기초 경우와 불리언 부분식 안에서 한 걸음 진행하는 경우가 추가되며, 뒤의 경우에는 귀납
가설을 적용한다.
-/

theorem bstep_deterministic : Deterministic BStep := by
  sorry

/-!
### 비결정적 평가

위의 `⟶a` 관계에는 *왼쪽에서 오른쪽으로* 평가하는 순서가 들어 있다. `plusRight` 규칙은 왼쪽
피연산자가 이미 값일 때(`IsAValue v₁`)만 적용할 수 있다. 하지만 `+`의 *의미*에서 그 순서가
필연적으로 나오는 것은 아니다. 오른쪽을 먼저 축약해도 되고 양쪽의 계산을 번갈아 진행할 수도 있다.
동시 실행이나 최적화를 지원하는 구현에서는 실제로 다른 순서를 선택할 수 있으므로, 그 선택이 최종
결과에 영향을 미치는지 물어볼 만하다.

이를 확인하려고 두 번째 작은걸음 관계 `⟶n`을 정의한다. `⟶a`에서 보조 조건 `IsAValue`를 *제거*한
것만 다르다. 어느 쪽 피연산자든 언제든지 한 걸음 진행할 수 있다.
-/

inductive ANStep : Aexp → Aexp → Prop where
  | plusLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.plus a₁ a₂) (.plus a₁' a₂)
  | plusRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.plus a₁ a₂) (.plus a₁ a₂')
  | plus (n₁ n₂ : Nat) :
      ANStep (.plus (.num n₁) (.num n₂)) (.num (n₁ + n₂))
  | minusLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.minus a₁ a₂) (.minus a₁' a₂)
  | minusRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.minus a₁ a₂) (.minus a₁ a₂')
  | minus (n₁ n₂ : Nat) :
      ANStep (.minus (.num n₁) (.num n₂)) (.num (n₁ - n₂))
  | multLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.mult a₁ a₂) (.mult a₁' a₂)
  | multRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.mult a₁ a₂) (.mult a₁ a₂')
  | mult (n₁ n₂ : Nat) :
      ANStep (.mult (.num n₁) (.num n₂)) (.num (n₁ * n₂))

scoped notation:40 a:41 " ⟶n " a':41 => ANStep a a'

/-!
`⟶a`와 달리 이 관계는 실제로 비결정적이다. 같은 항이라도 어느 피연산자를 먼저 진행시키느냐에 따라
서로 다른 두 걸음을 취할 수 있다.
-/

theorem anstep_not_deterministic : ¬ Deterministic ANStep := by
  intro hd
  have s₁ : ANStep (.plus (.plus (.num 1) (.num 1)) (.plus (.num 2) (.num 2)))
      (.plus (.num 2) (.plus (.num 2) (.num 2))) := by
    exact .plusLeft (.plus 1 1)
  have s₂ : ANStep (.plus (.plus (.num 1) (.num 1)) (.plus (.num 2) (.num 2)))
      (.plus (.plus (.num 1) (.num 1)) (.num 4)) := by
    exact .plusRight (.plus 2 2)
  have heq := hd _ _ _ s₁ s₂
  simp at heq

/-!
흥미롭게도 이 비결정성은 최종 결과를 바꾸지 *않는다*. 어느 피연산자를 진행시키든 작은 한 걸음은
식의 큰걸음 평가 *값*을 바꾸지 않는다는 점이 핵심이다. 즉 `eval`이 보존된다.

#### 연습문제: 별 2개, 표준 (anstep_preserves_eval)

비결정적 한 걸음이 큰걸음 평가 값을 보존함을 증명하라. *힌트:* 걸음 유도에 대해 귀납하라. 각
경우는 `eval`의 정의와, 해당하는 경우에는 귀납 가설에서 바로 따라온다.
-/

theorem anstep_preserves_eval (a a' : Aexp) (h : a ⟶n a') :
    a.eval = a'.eval := by
  sorry

/-!
여러 걸음 유도에 대한 간단한 귀납을 사용하면 같은 결과를 임의의 걸음 수로 확장할 수 있다.
-/

theorem multi_anstep_preserves_eval (a a' : Aexp)
    (h : Multi ANStep a a') : a.eval = a'.eval := by
  induction h with
  | refl x => rfl
  | step x y z h₁ _ ih => rw [anstep_preserves_eval x y h₁]; exact ih

/-!
이제 두 의미론을 비교할 수 있다. 결정적 관계 `⟶a`는 `⟶n`의 *특수한 경우*다. 모든 `⟶a` 걸음은 `⟶n`
걸음이기도 하다. 여기에 `IsAValue` 조건까지 만족한다는 점만 다르다.
-/

theorem astep_imp_anstep (a a' : Aexp) (h : a ⟶a a') : a ⟶n a' := by
  induction h with
  | plusLeft _ ih => exact .plusLeft ih
  | plusRight _ _ ih => exact .plusRight ih
  | plus n₁ n₂ => exact .plus n₁ n₂
  | minusLeft _ ih => exact .minusLeft ih
  | minusRight _ _ ih => exact .minusRight ih
  | minus n₁ n₂ => exact .minus n₁ n₂
  | multLeft _ ih => exact .multLeft ih
  | multRight _ _ ih => exact .multRight ih
  | mult n₁ n₂ => exact .mult n₁ n₂

theorem multi_astep_imp_anstep (a a' : Aexp)
    (h : Multi AStep a a') : Multi ANStep a a' := by
  induction h with
  | refl x => exact .refl x
  | step x y z h₁ _ ih =>
      apply Multi.step (y := y)
      · apply astep_imp_anstep
        exact h₁
      · exact ih

/-!
#### 연습문제: 별 3개, 표준 (astep_anstep_agree)

앞의 결과를 조합해 결정적 의미론과 비결정적 의미론이 언제나 *같은* 최종 결과를 계산함을 증명하라.
즉 `a`가 `⟶a` 아래에서 `.num n₁`로 완전히 축약되고 `⟶n` 아래에서 `.num n₂`로 완전히 축약되면
`n₁ = n₂`임을 보여라.

*힌트:* `⟶n`을 사용하면 `.num n₁`과 `.num n₂` 모두에 도달할 수 있다. 첫 번째에는
`multi_astep_imp_anstep`을 사용하라. 또한 `⟶n`은 `eval`을 보존한다.
-/

theorem astep_anstep_agree (a : Aexp) (n₁ n₂ : Nat)
    (hd : Multi AStep a (.num n₁)) (hn : Multi ANStep a (.num n₂)) :
    n₁ = n₂ := by
  sorry

/-!
따라서 `⟶n`의 계산 과정은 실제로 비결정적이지만 마지막에 얻는 값은 완전히 정해져 있다. 그 값은
결정적 기계와 큰걸음 평가기가 계산하는 값과 같다. 이처럼 *유일한 결과로 합류하는 성질*이야말로
순수한 식의 평가 순서를 바꾸거나 병렬화할 때 필요한 성질이다.

### 작은걸음 스택 기계

Slang의 마지막 예로 산술식을 평가하는 *스택 기계*의 작은걸음 의미론을 살펴본다. 기계의 명령어는
상수를 스택에 넣거나 스택 맨 위의 두 항목을 조합한다. 이 기계의 동작은 앞에서 정의한 큰걸음 평가
함수 `Aexp.eval`과 일치해야 한다.

*프로그램*은 명령어들의 리스트이고, *스택*은 수들의 리스트다.
-/

inductive SInstr where
  | push (n : Nat)
  | plus
  | minus
  | mult

abbrev Stack := List Nat
abbrev Prog := List SInstr

/-!
컴파일러는 후위 표기 순서로 코드를 생성한다. 두 피연산자의 코드가 먼저 나오고 두 값을 조합하는
명령어가 뒤따른다.
-/

def compile : Aexp → Prog
  | .num n => [.push n]
  | .plus a₁ a₂ => compile a₁ ++ compile a₂ ++ [.plus]
  | .minus a₁ a₂ => compile a₁ ++ compile a₂ ++ [.minus]
  | .mult a₁ a₂ => compile a₁ ++ compile a₂ ++ [.mult]

example :
    compile (.plus (.num 2) (.num 3)) =
      [.push 2, .push 3, .plus] := by
  rfl

/-!
이제 작은걸음 기계 자체를 정의한다. 각 걸음은 다음 명령어 하나를 소비하고 스택을 갱신한다.
-/

inductive StackStep : Prog × Stack → Prog × Stack → Prop where
  | push (p : Prog) (stk : Stack) (n : Nat) :
      StackStep (.push n :: p, stk) (p, n :: stk)
  | plus (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.plus :: p, n :: m :: stk) (p, (m + n) :: stk)
  | minus (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.minus :: p, n :: m :: stk) (p, (m - n) :: stk)
  | mult (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.mult :: p, n :: m :: stk) (p, (m * n) :: stk)

/-!
이 기계는 결정적이다.
-/

theorem stack_step_deterministic : Deterministic StackStep := by
  intro x y₁ y₂ h₁ h₂
  cases h₁ <;> cases h₂ <;> rfl

/-!
#### 연습문제: 별 3개, 심화 (compiler_is_correct)

컴파일러가 정확함을 증명하라. 빈 스택에서 컴파일된 프로그램을 시작해 몇 걸음 실행하면 식의 값
하나만 들어 있는 스택에 도달한다는 것을 보여라.

*힌트:* 곧바로 귀납하면 귀납 가설이 너무 약해 증명이 진행되지 않는다. 먼저 *임의의* 스택 `stk`에서
시작해 `compile a` 뒤에 *임의의* 나머지 프로그램 `p`를 붙여 실행하는 더 일반적인 명제를 증명하라.
`List.append_assoc`로 `++`의 결합 순서를 바꾸고 `multi_trans`와 `multi_single`로 걸음들을 연결하면
된다.
-/

theorem compiler_is_correct (a : Aexp) :
    Multi StackStep (compile a, []) ([], [a.eval]) := by
  sorry

end Slang

/-!
## Imp의 작은걸음 의미론

이제 좀 더 본격적인 예로 Imp의 실행 의미론을 작은걸음 방식으로 정의해 보자. 구문은 『논리적
기초』의 `Imp` 장에서 정의한 것을 쓴다. Imp의 식에는 변수가 나올 수 있으므로 산술식과 불리언 식의
걸음 관계는 현재 상태 `st`를 매개변수로 받는다.

그 밖에는 지금까지 다룬 관계를 그대로 확장하면 된다. 산술식에 새로 생긴 규칙은 상태에서 변수의
값을 찾는 `id`뿐이다. Slang에서처럼 불리언 값은 따로 정의하지 않는다. 여기의 `BStep`은 `BExp`의
생성자 가운데 `eq`, `le`, `not`, `and`를 다룬다. `ne`와 `gt`의 규칙은 넣지 않았으므로 이 둘로 만든
식은 진행하지 않는다. 규칙을 넣는다면 `eq`, `le`와 같은 형태가 된다.
-/

namespace PLF.Smallstep.Imp
open LF.Imp

inductive AValue : AExp → Prop where
  | num : AValue (.num n)

inductive AStep (st : State) : AExp → AExp → Prop where
  | id : AStep st (.id i) (.num (st i))
  | plus₁ : AStep st a b → AStep st (.plus a t) (.plus b t)
  | plus₂ : AValue v → AStep st a b → AStep st (.plus v a) (.plus v b)
  | plus : AStep st (.plus (.num m) (.num n)) (.num (m + n))
  | minus₁ : AStep st a b → AStep st (.minus a t) (.minus b t)
  | minus₂ : AValue v → AStep st a b → AStep st (.minus v a) (.minus v b)
  | minus : AStep st (.minus (.num m) (.num n)) (.num (m - n))
  | mult₁ : AStep st a b → AStep st (.mult a t) (.mult b t)
  | mult₂ : AValue v → AStep st a b → AStep st (.mult v a) (.mult v b)
  | mult : AStep st (.mult (.num m) (.num n)) (.num (m * n))

inductive BStep (st : State) : BExp → BExp → Prop where
  | eq₁ : AStep st a b → BStep st (.eq a t) (.eq b t)
  | eq₂ : AValue v → AStep st a b → BStep st (.eq v a) (.eq v b)
  | eq : BStep st (.eq (.num m) (.num n)) (if m = n then .tru else .fls)
  | le₁ : AStep st a b → BStep st (.le a t) (.le b t)
  | le₂ : AValue v → AStep st a b → BStep st (.le v a) (.le v b)
  | le : BStep st (.le (.num m) (.num n)) (if m ≤ n then .tru else .fls)
  | notStep : BStep st a b → BStep st (.not a) (.not b)
  | notTrue : BStep st (.not .tru) .fls
  | notFalse : BStep st (.not .fls) .tru
  | andStep : BStep st a b → BStep st (.and a t) (.and b t)
  | andTrueStep : BStep st a b → BStep st (.and .tru a) (.and .tru b)
  | andFalse : BStep st (.and .fls t) .fls
  | andTrueTrue : BStep st (.and .tru .tru) .tru
  | andTrueFalse : BStep st (.and .tru .fls) .fls

/-!
눈여겨볼 부분은 명령의 의미론이다. 한 걸음은 명령과 상태의 쌍을 새 명령과 새 상태의 쌍에 연결한다.
이를 정의하는 데 작은 요령 두 가지를 쓴다.

- `skip`을 ‘명령의 값’, 즉 정규형에 도달한 명령으로 사용한다.
  - 대입 명령은 상태를 갱신하고 `skip`으로 축약된다.
  - 순차 실행 명령은 왼쪽 명령이 `skip`으로 축약될 때까지 기다렸다가 이를 버리고 오른쪽 명령을
    계속 축약한다.
- `while` 명령은 조건문으로 바꾸어 한 걸음 축약한다. 이 조건문의 첫 번째 분기는 본문을 실행한 뒤
  같은 `while`을 이어서 실행한다.

두 번째 요령과 같은 효과를 내는 방법은 여럿이다. 어느 방법이든 반복문 본문 한 벌을 축약하는 동안
원래 `while` 명령을 어딘가에 보관한다는 점은 같다.
-/

inductive CStep : Com × State → Com × State → Prop where
  | assignStep : AStep st a b → CStep (.assign x a, st) (.assign x b, st)
  | assign : CStep (.assign x (.num n), st) (.skip, update st x n)
  | seqStep : CStep (c, st) (c', st') → CStep (.seq c d, st) (.seq c' d, st')
  | seqFinish : CStep (.seq .skip c, st) (c, st)
  | ifStep : BStep st a b → CStep (.ite a c d, st) (.ite b c d, st)
  | ifTrue : CStep (.ite .tru c d, st) (c, st)
  | ifFalse : CStep (.ite .fls c d, st) (d, st)
  | loop : CStep (.whileDo b c, st) (.ite b (.seq c (.whileDo b c)) .skip, st)

end PLF.Smallstep.Imp

/-!
## 동시 실행을 지원하는 Imp

이 정의 방식의 표현력을 보기 위해 두 하위 명령을 병렬로 실행하고 둘 다 종료하면 끝나는 명령을
Imp에 추가하자. 스케줄링 순서를 예측할 수 없으므로 두 명령의 동작은 어떤 순서로든 섞일 수 있다. 두
명령은 메모리를 공유하므로 같은 변수를 읽고 쓰면서 통신할 수 있다.

병렬 합성을 `||`로 쓰면 예는 다음과 같다.

- 이 프로그램은 한 스레드에서 `X`에 `0`을, 다른 스레드에서 `1`을 대입한다. 끝났을 때 `X`는 `0`
  또는 `1`이다.

  `X := 0 || X := 1`

- 다음 프로그램이 끝나면 `X`에는 `0`, `1`, `2`, `3` 중 하나가 남는다.

  `X := 0; (X := X + 2 || X := X + 1 || X := 0)`

형식적 구문에서 새 생성자의 이름은 `par`다. 식과 식의 걸음 관계는 이미 정의한 것을 그대로 쓴다.
-/

namespace PLF.Smallstep.Imp.CImp

open LF.Imp

inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Command)
  | ite (c : BExp) (yes no : Command)
  | whileDo (c : BExp) (body : Command)
  | par (left right : Command)

/-!
처음 여덟 규칙은 앞과 같고 마지막 세 규칙이 새로 추가한 것이다. 병렬 합성의 어느 쪽이든 언제나 한
걸음 진행할 수 있고, 양쪽이 모두 `skip`에 도달하면 전체 명령도 `skip`이 된다.
-/

inductive CStep : Command × State → Command × State → Prop where
  | assignStep : AStep st a b → CStep (.assign x a, st) (.assign x b, st)
  | assign : CStep (.assign x (.num n), st) (.skip, update st x n)
  | seqStep : CStep (c, st) (c', st') → CStep (.seq c d, st) (.seq c' d, st')
  | seqFinish : CStep (.seq .skip c, st) (c, st)
  | ifStep : BStep st a b → CStep (.ite a c d, st) (.ite b c d, st)
  | ifTrue : CStep (.ite .tru c d, st) (c, st)
  | ifFalse : CStep (.ite .fls c d, st) (d, st)
  | loop : CStep (.whileDo b c, st) (.ite b (.seq c (.whileDo b c)) .skip, st)
  | par₁ : CStep (c, st) (c', st') → CStep (.par c d, st) (.par c' d, st')
  | par₂ : CStep (d, st) (d', st') → CStep (.par c d, st) (.par c d', st')
  | parDone : CStep (.par .skip .skip, st) (.skip, st)

/-!
이 언어에는 흥미로운 성질이 많다. 예를 들어 다음 프로그램은 종료될 때 변수 `X`에 임의의 값을 남길
수 있다.

```
Y := 1  ||  while Y = 0 do X := X + 1 end
```
-/

def par_loop : Command :=
  .par (.assign Y (.num 1)) (.whileDo (.eq (.id Y) (.num 0)) (.assign X (.plus (.id X) (.num 1))))

/-!
앞으로 살펴볼 실행은 모두 같은 방식으로 끝난다. 첫 번째 스레드가 `Y`를 `1`로 만들면 반복문의
조건이 거짓이 되고 두 번째 스레드도 멈춘다. 이 부분을 임의의 상태에서 한 번만 증명해 두자. 한
걸음씩 적용할 때마다 어느 스레드가 움직일지는 `par₁`이나 `par₂`로 고른다.
-/

private theorem stop (st : State) :
    Multi CStep (par_loop, st) (.skip, update st Y 1) := by
  apply Multi.step _ _ _ (CStep.par₁ CStep.assign)
  apply Multi.step _ _ _ (CStep.par₂ CStep.loop)
  apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep (BStep.eq₁ AStep.id)))
  apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep BStep.eq))
  apply Multi.step _ _ _ (CStep.par₂ CStep.ifFalse)
  exact multi_single _ _ _ CStep.parDone

/-!
특히 첫 번째 스레드가 먼저 움직이면 프로그램은 `X`에 `0`을 남기고 종료할 수 있다.
-/

theorem par_loop_example_0 :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = 0 :=
  ⟨update emptyState Y 1, stop emptyState, rfl⟩

/-!
첫 번째 스레드가 움직이기 전에 반복문 본문이 두 번 실행되면 `X`에 `2`를 남기고 종료할 수도 있다.
`iterate 2` 다음의 여덟 걸음이 반복문을 한 바퀴 도는 과정이다.
-/

theorem par_loop_example_2 :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = 2 := by
  refine ⟨update (update (update emptyState X 1) X 2) Y 1, ?_, rfl⟩
  iterate 2
    apply Multi.step _ _ _ (CStep.par₂ CStep.loop)
    apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep (BStep.eq₁ AStep.id)))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep BStep.eq))
    apply Multi.step _ _ _ (CStep.par₂ CStep.ifTrue)
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep (CStep.assignStep (AStep.plus₁ AStep.id))))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep (CStep.assignStep AStep.plus)))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep CStep.assign))
    apply Multi.step _ _ _ (CStep.par₂ CStep.seqFinish)
  exact stop _

/-!
이런 증명은 원하는 동작을 보이기 위해 특정한 스케줄 하나를 따라 작은걸음 의미론을 적용한다.
작은걸음 의미론에서 평가의 증거는 실제 걸음 수에 비례하는 크기를 갖는다. `iterate`와 보조정리
`stop`은 우리가 쓰는 글을 줄여 줄 뿐 유도 자체를 줄이지는 않는다. 이런 증명을 자동으로 구성하는
전술을 만들어 보는 것도 흥미로운 연습이다. 다만 거의 모든 지점에서 어느 스레드든 움직일 수
있으므로, 그 전술은 많은 가능성 가운데 적절한 경로를 ‘탐색’해야 한다.

더 일반적으로 보자.

#### 연습문제: 별 3개, 표준, 선택 (par_body_n__Sn)
-/

theorem par_body_n__Sn (h : st X = n ∧ st Y = 0) :
    Multi CStep (par_loop, st) (par_loop, update st X (n+1)) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (par_body_n)
-/

theorem par_body_n (n : Nat) (h : st X = 0 ∧ st Y = 0) :
    ∃ st', Multi CStep (par_loop, st) (par_loop, st') ∧ st' X = n ∧ st' Y = 0 := by sorry

/-!
위 반복문은 `X`에 어떤 값이든 남기고 종료할 수 있다. 이 정리의 증명에서 아직 채우지 않은 부분은
연습문제 `par_body_n`뿐이다.
-/

theorem par_loop_any_X (n : Nat) :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = n := by
  obtain ⟨st, steps, hx, _⟩ := par_body_n n (st := emptyState) ⟨rfl, rfl⟩
  exact ⟨update st Y 1, multi_trans _ _ _ _ steps (stop st), by simpa [update, X, Y] using hx⟩

end PLF.Smallstep.Imp.CImp

/-!
## 변수를 읽는 스택 기계

『논리적 기초』의 `Imp` 장에서 본 스택 기계에는 앞에서 Slang에 맞춰 정의한 기계보다 명령어가 하나
더 있다. `load x`는 변수 `x`의 값을 스택에 넣는다. 그래서 작은걸음 의미론도 상태를 매개변수로
받는다.
-/

namespace PLF.Smallstep.Imp
open LF.Imp

abbrev Stack := List Nat
abbrev Program := List SInstr

inductive StackStep (st : State) : Program × Stack → Program × Stack → Prop where
  | push : StackStep st (.push n :: p, s) (p, n :: s)
  | load : StackStep st (.load x :: p, s) (p, st x :: s)
  | plus : StackStep st (.plus :: p, n :: m :: s) (p, (m+n) :: s)
  | minus : StackStep st (.minus :: p, n :: m :: s) (p, (m-n) :: s)
  | mult : StackStep st (.mult :: p, n :: m :: s) (p, (m*n) :: s)

theorem stack_step_deterministic (st : State) : Deterministic (StackStep st) := by
  intro x y z h₁ h₂
  cases h₁ <;> cases h₂ <;> rfl

abbrev stackMultistep (st : State) := Multi (StackStep st)

/-!
#### 연습문제: 별 3개, 심화 (compiler_is_correct)

『논리적 기초』의 `Imp` 장에서 `AExp`를 컴파일하는 함수 `sCompile`을 떠올려 보자. 이 함수의 정의는
그 장의 연습문제이므로 먼저 완성해 두어야 한다. 이제 스택 기계를 기준으로 `sCompile`이 정확하다는
것을 증명하려 한다. 스택 기계의 작은걸음 의미론에서 컴파일러가 정확하다는 것이 무엇을 뜻하는지
명제로 쓰고 증명해 보자.
-/

def compiler_is_correct_statement : Prop := by sorry
theorem compiler_is_correct : compiler_is_correct_statement := by sorry

end PLF.Smallstep.Imp

/-!
## `solve_by_elim`을 사용한 자동화

Lean에서 프로그래밍 언어의 정의를 실험하다 보면 특정 항이 어떤 항으로 축약되는지 알고 싶을 때가
많다. 즉 `t ⟶* t'` 형태의 목표를 증명하려는 것이다. 예를 들어 처음에 본 작은 예제 언어의 항을
작은걸음 관계 `Step`으로 축약하는 경우를 생각해 보자.
-/

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  apply Multi.step (y := .p (.c 3) (.c 7))
  · apply Step.plusRight
    · apply IsValue.const
    · apply Step.plus
  · apply Multi.step (y := .c 10)
    · apply Step.plus
    · apply Multi.refl

/-!
한 항이 다른 정규형으로 축약됨을 보이려면 정규형에 도달할 때까지 `Multi.step`을 반복해서 적용하고
중간의 간단한 목표들을 해결해야 한다. 이 과정은 새 전술 `solve_by_elim`으로 자동화할 수 있다.
생성자 목록을 넘긴 `solve_by_elim [c₁, c₂, c₃, ...]`은 그 생성자들을 목표에 반복 적용해 본다. 어떤
선택으로 증명이 막히면 되돌아가 다른 선택을 시도하고, 정해진 깊이(기본값은 6이고 `maxDepth`로 바꿀
수 있다)를 넘으면 포기한다. 목록에 넣은 생성자뿐 아니라 문맥에 있는 가설과 보조정리 `rfl`,
`trivial`, `congrFun`, `congrArg`도 시도한다. 따라서 앞의 증명도 다음과 같이 쓸 수 있다.
-/

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  repeat apply Multi.step <;>
    try solve_by_elim [Step.plusRight, Step.plusLeft, Step.plus, IsValue.const]

/-!
이 간단한 언어의 구체적인 축약 순서열 대부분은 이 스크립트 하나로 증명할 수 있다. 다른 언어에
쓰려면 해당 언어의 생성자를 `solve_by_elim`에 전달해야 한다. 이 책에서 다룰 언어의 `Step` 관계는
생성자가 많아질 수 있으므로 이를 `solve_by_elim`에 한꺼번에 전달하는 방법이 있으면 편리하다.
Lean에서는 `attribute` 명령으로 생성자나 보조정리를 `solve_by_elim`에 사용할 수 있도록 등록할 수
있다.

(여기부터는 속성에 관한 세부 설명이므로 건너뛰어도 된다.) 아래 명령은 생성자 모두에 `SimpleArith`
속성을 붙인다. 그러면 `solve_by_elim`을 사용할 때 이 속성이 있는 모든 생성자를 자동으로 가져올 수
있다. 다만 Lean에서는 이 속성을 다른 파일에 미리 선언해야 한다. 여기서 생성하자마자 곧바로 사용할
수는 없다.

이 책에서는 Mathlib 같은 라이브러리에서 흔히 사용하는 방식에 따라 필요한 모든 속성을
`AttributeDecls.lean` 파일에 미리 선언해 두었다.
-/

attribute [SimpleArith]
  Step.plusRight Step.plusLeft Step.plus IsValue.const

/-!
이제 `using` 옵션을 주면 `solve_by_elim`은 지정한 속성으로 등록된 생성자를 모두 시도한다.
-/

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  repeat apply Multi.step <;>
    try solve_by_elim using SimpleArith

/-!
이 과정을 축약 순서열을 증명하는 전용 전술로 묶어 `normalize`라고 부르자.
-/

syntax "normalize" " using " ident,+ : tactic

macro_rules
  | `(tactic| normalize using $xs,*) =>
    `(tactic|
      first
      | apply Multi.refl
      | (apply Multi.step
         · solve_by_elim (maxDepth := 15) (constructor := false) only using $xs,*
         · normalize using $xs,*))

/-!
`syntax` 명령은 전술 문법에 새 형태를 추가하고, `macro_rules`는 이를 무엇으로 펼칠지 정한다. 이
전술은 먼저 0걸음(`Multi.refl`)으로 끝낼 수 있는지 시도한다. 그럴 수 없으면 `Multi.step`을
적용하고, 등록된 보조정리만 사용하는(`only using`) `solve_by_elim`으로 한 걸음을 증명한 다음, 그
결과로 나온 항에 자기 자신을 다시 적용한다.

이제 다음처럼 쓸 수 있다.
-/

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  normalize using SimpleArith

/-!
항이 축약되는 과정을 따라가고 싶으면 한 걸음씩 진행하면서 그때마다 `trace_state`로 목표를 출력해
보자. 여기서는 다음 두 목표가 출력된다.

```
(Tm.c 3).p (Tm.c (3 + 4)) ⟶* Tm.c 10
Tm.c (3 + (3 + 4)) ⟶* Tm.c 10
```

생성자 `Step.plus`는 `.c (n₁ + n₂)` 꼴의 항을 만들므로 덧셈은 계산되지 않은 채로 보인다. 그래도
`3 + (3 + 4)`를 계산하면 `10`이므로 `Multi.refl`로 마지막 목표를 닫을 수 있다.
-/

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  apply Multi.step
  · solve_by_elim using SimpleArith
  trace_state
  apply Multi.step
  · solve_by_elim using SimpleArith
  trace_state
  apply Multi.refl

/-!
최종 항이 존재 한정자로 묶여 있으면 그 항을 직접 제시해야 한다. 비워 두면 `normalize`가 곧바로
`Multi.refl`로 성공하면서 출발한 항 자체를 결과로 고른다. 0걸음도 여러 걸음 축약이므로 틀린 답은
아니지만 쓸모가 없다. 어떤 정규형을 제시해야 하는지는 함수 `evalF`로 알 수 있다.
-/

#eval evalF (.p (.c 3) (.p (.c 3) (.c 4)))
-- ==> 10

namespace PLF.Smallstep

theorem step_example1_exists :
    ∃ u, Multi _root_.Step (.p (.c 3) (.p (.c 3) (.c 4))) u := by
  exists .c 10
  normalize using SimpleArith

end PLF.Smallstep

/-!
#### 연습문제: 별 1개, 표준 (normalize_ex)

`normalize` 전술로 다음 명제를 증명하라. 항 `e'`은 직접 제시해야 한다.
-/

theorem normalize_ex :
    exists e', (.p (.c 3) (.p (.c 2) (.c 1))) ⟶* e' ∧ IsValue e' := by
  sorry

/-!
#### 연습문제: 별 1개, 표준, 선택 (normalize_ex')

비교를 위해 `normalize`를 쓰지 않고 `Multi.step (y := ...)`로 중간 항을 직접 지정해 다시 증명해
보자.
-/

namespace PLF.Smallstep

theorem normalize_ex' :
    ∃ u, Multi _root_.Step (.p (.c 3) (.p (.c 2) (.c 1))) u ∧ IsValue u := by
  sorry

end PLF.Smallstep

/-!
원본: 『Software Foundations in Lean』 학생용 판 리비전 57ee1a8
(https://github.com/plclub/sf-in-lean).
-/
