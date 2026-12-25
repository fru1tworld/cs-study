-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# 타입 클래스

Poly 장에서는 타입 변수를 아무 제약 없이 선언하는 **매개변수적 다형성**을 소개했다.

이 덕분에 `List α` 같은 타입에 대해 `List.reverse`, `List.length` 같은 함수와
`List.length_reverse` 같은 증명을 작성할 수 있다. 이들은 리스트의 구조만 사용하고 개별 원소
`a : α`의 값은 들여다보지 않는다.

하지만 때로는 `α`를 완전히 임의의 타입으로 두기보다 어떤 동작을 지원해야 하는지만 정하고 싶다.
Lean에서는 임시 다형성(ad hoc polymorphism)의 한 형태인 **타입 클래스**를 사용한다. Haskell에서
시작된 개념으로 Rust의 트레이트 등 다른 언어에서도 비슷한 기능을 볼 수 있다.

## 타입 클래스가 필요한 이유

다음 함수는 리스트 안에 특정 자연수가 있는지 검사한다.
-/

def List.elemNat (n : Nat) (ms : List Nat) : Bool :=
  match ms with
  | [] => false
  | m :: ms' => bif n == m then true else elemNat n ms'

theorem List.elem_nat_nil (n : Nat) : [].elemNat n = false := by rfl

theorem List.elem_nat_cons (n m : Nat) (ms : List Nat) :
    (m :: ms).elemNat n = bif n == m then true else elemNat n ms := by rfl

#eval [0, 1].elemNat 0
#eval [0, 1].elemNat 1
#eval [0, 1].elemNat 2

/-!
`Nat`에 한정하지 않고 어떤 원소 타입의 리스트에서도 이 함수를 쓰려면 어떻게 해야 할까?
매개변수적 다형성을 떠올리면 `Nat`을 타입 변수 `α`로 바꾸면 될 것 같지만 다음과 같은 오류가
발생한다. `sf_expect_failure_in`은 들여쓴 명령이 실패하는지 확인하고 메시지는 감추는 명령이라, 메시지를
주석으로 적어 두었다. 에디터에서 직접 보려면 `sf_expect_failure_in?`라고 쓴다.
-/

sf_expect_failure_in
  def List.elemPoly {α : Type} (x : α) (ys : List α) : Bool :=
    match ys with
    | [] => false
    | y :: ys' => bif x == y then true else elemPoly x ys'
-- ==> failed to synthesize instance of type class
--       BEq α
--
--     Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.

/-!
Lean은 타입 클래스에서 `α` 타입 값의 `==` 연산을 찾으려 한다. 이유는 잠시 뒤에 살펴보자. 우선
호출하는 쪽에서 동등성 검사 함수를 직접 넘겨 주면 문제를 피할 수 있다.
-/

def List.elemPolyEq {α : Type} (eq : α → α → Bool) (x : α) (ys : List α) : Bool :=
  match ys with
  | [] => false
  | y :: ys' => bif eq x y then true else elemPolyEq eq x ys'

#eval [0, 1].elemPolyEq Nat.beq 0

/-!
이 방식은 동작하지만 호출할 때마다 어떤 동등성 함수를 써야 하는지 알아야 하고 그 함수를 매번
전달해야 한다.

타입 클래스를 쓰면 Lean이 필요한 함수를 찾아 전달한다. 먼저 찾으려는 함수를 필드로 갖는 `class`를
선언한다. `class`는 Java의 인터페이스나 Rust의 트레이트와 비슷하다. 클래스의 구체적인 구현을
인스턴스라고 하며 타입마다 자신에게 맞는 인스턴스를 가질 수 있다. 다형 함수에서는 해당 타입
변수에 필요한 클래스 이름을 *인스턴스 암시적 인자*로 지정한다. 그러면 함수 본문은 그 클래스에
의존하고, 함수가 호출되는 시점에 Lean이 알맞은 인스턴스를 찾아 넣는다.

`List.elemPoly`에 적용하면 다음과 같다.
-/

def List.elemPoly {α : Type} [BEq α] (x : α) (ys : List α) : Bool :=
  match ys with
  | [] => false
  | y :: ys' => bif x == y then true else elemPoly x ys'

theorem List.elemPoly_nil {α : Type} [BEq α] (x : α) : [].elemPoly x = false := by rfl

theorem List.elemPoly_cons {α : Type} [BEq α] (x y : α) (ys : List α) :
    (y :: ys).elemPoly x = bif x == y then true else elemPoly x ys := by rfl

#eval [0, 1].elemPoly 0

/-!
`List.elemPolyEq`와 `List.elemPoly`를 비교하면 세 가지가 달라진다. 첫째, `List.elemPolyEq`는 명시적
매개변수 `eq`를 받지만 `List.elemPoly`는 인스턴스 암시적 인자 `[BEq α]`를 지정한다. 호출 시 실제
`α`에 맞는 `BEq` 인스턴스가 필요하다는 뜻이다. 둘째, `List.elemPolyEq`는 동등성을 검사할 때 매개변수
`eq`를 호출하고 `List.elemPoly`는 `==`를 쓴다. `==`는 `BEq` 타입 클래스가 제공하는 표기다. 셋째,
`[0, 1].elemPolyEq Nat.beq 0`에서는 `Nat.beq`를 직접 전달하지만 `[0, 1].elemPoly 0`에서는 Lean이
`List`의 원소 타입 `Nat`을 보고 인스턴스를 채운다. 이때 Lean이 `Nat.beq` 자체를 채울 것 같지만
실제로 어떤 `BEq`를 고르는지와 그 이유는 이 장의 ‘명제의 판정’에서 살펴본다.

인스턴스 암시적 인자가 없었던 처음의 `List.elemPoly`로 돌아가면 오류 메시지를 이해할 수 있다.
`α`에 아무 제약이 없으니 본문의 `==`는 가능한 모든 타입 `α`에서 동작해야 한다. 그런 `BEq`
인스턴스 하나를 찾을 수 없어서 탐색이 실패했다.

이제 타입 클래스를 직접 정의하는 일부터 시작해 `[BEq α]`가 실제로 어떻게 채워지는지 자세히
알아보자.

## 타입 클래스 직접 정의하기

`BEq`는 Lean 표준 라이브러리가 제공한다. 직접 타입 클래스를 정의하면서 위의 `==`를 자동으로
결정해 준 클래스, 인스턴스, 합성의 관계를 살펴보자.

리스트의 첫 원소를 반환하되 빈 리스트에서는 지정한 기본값을 돌려주는 함수를 만들자. 앞의
`List.elemPolyEq`처럼 기본값을 명시적인 매개변수로 받으면 다음과 같다.
-/

def List.headOrEx {α : Type} (defaultValue : α) (xs : List α) : α :=
  match xs with
  | [] => defaultValue
  | x :: _ => x

#eval [1, 2, 3].headOrEx 0
#eval ([] : List Nat).headOrEx 0

/-!
동작은 하지만 호출할 때마다 `α`의 원소 하나를 기본값으로 전달해야 한다. 리스트 원소가 `Nat`이면
`0`을 쓰는 것처럼 타입만 보면 기본값이 뻔한 경우에도 마찬가지다.

Lean이 `defaultValue`를 자동으로 채우게 하려면 두 가지가 필요하다. 호출자가 매번 직접 주는 대신
Lean이 검색할 매개변수라고 표시해야 하고, 무엇을 검색할지도 알려 줘야 한다.

둘째 문제부터 보자. 원하는 데이터, 곧 주어진 타입의 **기본값**에 이름을 붙이면 된다.
`structure`가 이 용도에 적합하다. 여기서는 필드 하나면 충분하지만, 여러 데이터를 한데
묶을 수 있다는 점도 나중에 유용하다.

첫째 문제를 해결하려면 Lean이 자동으로 검색할 구조체임을 따로 표시해야 한다. 모든 `structure`
타입의 인자를 자동으로 검색하는 것은 아니기 때문이다.

먼저 일반 `structure`로 이름을 붙이고, 이어서 이를 `class`로 바꿔 검색 대상으로 표시하자. 아래
클래스에서도 `DefaultValue`라는 이름을 쓸 수 있게 첫 구조체는 별도의 네임스페이스에 넣는다.
-/

namespace DefaultValueScratch

structure DefaultValue (α : Type) where
  value : α

/-!
`DefaultValue Nat`의 값은 기본값으로 사용할 `Nat` 하나를 지정한다. 다른 구조체처럼 `value`
필드에 `Nat` 값을 넣어 만들 수 있다.
-/

def natDefault : DefaultValue Nat where
  value := 0

/-!
이렇게 이름을 붙이면 `List.headOrEx`가 단순한 `α` 대신 `DefaultValue α`를 받게 할 수 있다.
호출자는 그저 `Nat` 값을 넘기는 대신 `natDefault`처럼 기본값임을 명시한 값을 전달한다.
-/

def List.headOrEx {α : Type} (defaultValue : DefaultValue α) (xs : List α) : α :=
  match xs with
  | [] => defaultValue.value
  | x :: _ => x

end DefaultValueScratch

/-!
호출자가 먼저 `DefaultValue` 값을 만들어야 하니 오히려 코드가 늘었다. 하지만 이제 `DefaultValue`를
검색 대상으로 표시하기만 하면 Lean이 이 인자를 채울 수 있다. `structure` 대신 `class`를 써서
`DefaultValue`를 자동으로 검색할 구조체로 선언하자.
-/

class DefaultValue (α : Type) where
  value : α

/-!
이 타입의 값을 제공하는 방식도 조금 다르다. `def` 대신 `instance`를 쓴다.
-/

instance instDefaultValueNat : DefaultValue Nat where
  value := 0

/-!
이제 Lean은 *타입 클래스 합성* 또는 *타입 클래스 추론*으로 이 인스턴스를 직접 찾을 수 있다.
앞에서 `BEq Nat`을 찾은 것과 같은 과정이다. 위에서 `List.elemPolyEq`를 `List.elemPoly`로
바꿨듯이 `List.headOrEx`의 명시적인 `defaultValue` 매개변수도 인스턴스 암시적 인자로 바꿀 수
있다.
-/

def List.headOr {α : Type} [DefaultValue α] (xs : List α) : α :=
  match xs with
  | [] => DefaultValue.value
  | x :: _ => x

#eval [1, 2, 3].headOr
#eval ([] : List Nat).headOr

example : DefaultValue.value = (0 : Nat) := by rfl

/-!
여기서는 인스턴스 이름 없이 `DefaultValue.value`만 썼다. 이 식이 `DefaultValue.value`와 `Nat` 값
`0`을 비교하므로 Lean은 `DefaultValue Nat`의 인스턴스 `instDefaultValueNat`을 고른다. 실제로
`DefaultValue.value`가 `0`과 같다고 증명할 수 있다.

이번에는 정수 `... -2, -1, 0, 1, 2, ...`의 타입 `Int`에 대해 두 번째 인스턴스를 선언하자.
-/

instance instDefaultValueInt : DefaultValue Int where
  value := -1

/-!
인스턴스 선언 자체에 매개변수를 두면 다형 타입의 인스턴스도 만들 수 있다. 예를 들어 `Option α`의
기본값은 `none`이다.
-/

instance instDefaultValueOption {α : Type} : DefaultValue (Option α) where
  value := none

/-!
이제 Lean이 `List.headOr` 안에서도 이 타입들의 인스턴스를 추론할 수 있다.
-/

example : DefaultValue.value = (0 : Nat) := by rfl
example : DefaultValue.value = (-1 : Int) := by rfl
example : DefaultValue.value = (none : Option Bool) := by rfl
example : DefaultValue.value = (none : Option (List Nat)) := by rfl
example : ([] : List Nat).headOr = 0 := by rfl
example : ([] : List Int).headOr = -1 := by rfl
example : ([] : List (Option Bool)).headOr = none := by rfl
example : ([] : List (Option Bool)).headOr = none := by rfl

/-!
합성은 직접 명시할 수도 있었던 인스턴스를 대신 추론한다.
-/

example : instDefaultValueNat.value = (0 : Nat) := by rfl
example : instDefaultValueInt.value = (-1 : Int) := by rfl
example : instDefaultValueOption.value = (none : Option Nat) := by rfl

/-!
`pp.all` 옵션을 켜면 Lean이 선택한 인스턴스가 보인다.
-/

set_option pp.all true in
#check (DefaultValue.value : Nat)
-- ==> @DefaultValue.value Nat instDefaultValueNat : Nat

set_option pp.all true in
#check (DefaultValue.value : Int)
-- ==> @DefaultValue.value Int instDefaultValueInt : Int

/-!
Lean이 각각 `instDefaultValueNat`과 `instDefaultValueInt`를 골랐음을 확인할 수 있다. `#synth`
명령으로 같은 탐색을 직접 실행해도 된다.
-/

#synth DefaultValue Nat
-- ==> instDefaultValueNat

/-!
`DefaultValue`처럼 데이터를 담는 타입 클래스는 타입별로 인스턴스가 많아야 하나라고 기대한다.
여기서 데이터란 아래에서 다룰 증명만이 아니라 위의 `0` 같은 항도 담는다는 뜻이다. 그러면 검색
결과가 하나로 결정된다.

이 장 뒤쪽에서 임의 타입의 기본값이 필요한 맵을 정의할 때 `DefaultValue`에 대응하는 표준
라이브러리의 `Inhabited`를 사용한다. 먼저 `List.elemPoly`로 돌아가 `[BEq α]` 인자가 어떻게
결정되는지 보자.

## 타입 클래스 사용하기

표기법 표시를 끄고 `List.elemNat`에 사용한 `==`의 뜻을 살펴보자.
-/

set_option pp.notation false in
#check 1 == 2
-- ==> BEq.beq 1 2 : Bool

/-!
`==`는 `Nat.beq` 자체가 아니라 `BEq.beq`의 표기법이다. 방금 배운 방식으로 정의한 타입 클래스의
필드다.
-/

sf_recall
  class BEq (α : Type) where
      beq : α → α → Bool

/-!
`x == y`라고 쓰면 Lean은 `x`와 `y`의 타입에 맞는 `BEq` 인스턴스를 찾는다. 앞서 `DefaultValue`
인스턴스를 찾았던 방식과 같다. `Nat`의 인스턴스는 다음처럼 직접 정의할 수 있다.
-/

instance (priority := low) instNatbeq : BEq Nat where
  beq := Nat.beq

/-!
이 인스턴스는 표준 라이브러리의 `BEq Nat`보다 우선순위를 낮게 지정했다. 뒤에서 보겠지만 표준
인스턴스는 `Nat.beq`를 직접 쓰지 않고 `Nat`의 판정 가능한 동등성에서 유도한다. 여기서 직접
작성한 이유는 앞의 `instDefaultValueNat`에서 `DefaultValue` 인스턴스를 보여 주었듯 `BEq`
인스턴스가 어떻게 생겼는지 보여 주기 위해서다.

특정 인스턴스를 쓰고 싶다면 `@`로 인스턴스 인자를 명시적으로 지정할 수 있다. 여기서는 직접
정의한 `instNatbeq`를 전달한다.
-/

#eval @List.elemPoly Nat instNatbeq 1 [1,2,3]
-- ==> true

/-!
#### 연습문제: 별 1개 (List.elemPoly_eq_elemNat)

자연수에 적용한 `List.elemPoly`가 `List.elemNat`과 같은 결과를 낸다는 것을 증명하라.
-/

theorem List.elemPoly_eq_elemNat (ms : List Nat) (n : Nat) : ms.elemPoly n = ms.elemNat n := by
  sorry

/-!
## 증명을 담는 타입 클래스

앞선 예제에서는 인스턴스가 담는 데이터의 타입만 맞으면 어떤 값이든 쓸 수 있었다. 때로는 데이터에
조건을 붙이는 편이 유용하다. 예를 들어 어떤 타입에 원소가 하나뿐 아니라 두 개 있다는 사실을
표현하려고 한다. 먼저 다음처럼 시도해 보자.
-/

sf_experiment
  class HasTwoIncomplete (α : Type) where
    one : α
    two : α

/-!
이 명세는 `one`과 `two`가 같은 항을 가리킬 수 있어 정확하지 않다. Lean의 타입 클래스에는
데이터와 증명을 함께 담을 수 있으므로 다음처럼 `one`과 `two`가 서로 다르다는 조건을 명시할 수
있다.
-/

class HasTwo (α : Type) where
  one : α
  two : α
  one_neq_two : one ≠ two

/-!
인스턴스는 앞서와 거의 같은 방법으로 선언한다. 이번에는 `HasTwo.one_neq_two` 필드에 증명이
필요하다.
-/

instance : HasTwo Nat where
  one := 1
  two := 2
  one_neq_two := by lia

/-!
타입 클래스나 트레이트를 지원하는 언어 대부분에서는 `one_neq_two` 같은 법칙을 형식적으로 강제할
수 없다. 필요한 불변식이 성립하는지 작성자가 직접 확인해야 하므로 실수가 버그로 이어질 수 있다.

#### 연습문제: 별 1개 (HasThree)

`DefaultValue`와 `HasTwo`를 참고해 서로 다른 원소가 적어도 세 개 있는 타입을 나타내는 클래스
`HasThree`를 정의하고, `Nat`의 인스턴스를 하나 작성하라.
-/

class HasThree (α : Type) where
  one : α
  two : α
  three : α
  one_neq_two : one ≠ two
  -- 여기에 작성한다.

instance : HasThree Nat where
  one := 1
  two := 2
  three := 3
  one_neq_two := sorry
  -- 여기에 작성한다.

namespace Algebra

/-!
Lean에서는 이 기능을 활용해 연산과 그 연산들이 만족하는 법칙을 함께 담은 수학 구조를 정의한다.
간단한 예로 다음 네 요소로 구성되는 대수 구조인 *모노이드*를 타입 클래스로 정의해 보자.

- 데이터의 바탕 집합을 나타내는 타입 `α`
- `α`의 두 원소를 하나로 결합하는 연산 `⊗`(입력은 `\otimes`)
- 항등원이라고 부르는 `α`의 원소 `id`
- `⊗`와 `id`가 따르는 다음 법칙들
  - `∀ x, id ⊗ x = x = x ⊗ id`
  - `∀ x y z, x ⊗ (y ⊗ z) = (x ⊗ y) ⊗ z`, 즉 `⊗`의 결합법칙

이 조건들을 타입 클래스로 표현하면 다음과 같다.

먼저 연산 기호 `⊗`를 제공하는 타입 클래스를 정의한다.
-/

class OpSet (α : Type) where
  op : α → α → α

infixr:70 " ⊗ " => OpSet.op

class Monoid (α : Type) extends (OpSet α) where
  id : α
  left_id  (x : α)  : id ⊗ x = x
  right_id (x : α)  : x ⊗ id = x
  assoc (x y z : α) : x ⊗ (y ⊗ z) = (x ⊗ y) ⊗ z

/-!
`extends`는 `Monoid` 타입 클래스가 `OpSet`을 확장한다는 뜻이다. `OpSet`은 연산이 하나 있는
집합과 그 연산의 표기를 정의한다. `Monoid`는 객체 지향 언어의 클래스처럼 `OpSet`의 필드를
상속한다.

예상할 수 있듯 `Nat`의 `+`는 `0`을 항등원으로 하는 모노이드를 이룬다. `Nat`의 `OpSet` 인스턴스를
따로 정의할 필요도 없다. 인스턴스 하나로 두 클래스를 모두 구현할 수 있다.
-/

instance : Monoid Nat where
  op := Nat.add
  id := 0
  left_id := by lia
  right_id := by lia
  assoc := by lia

/-!
#### 연습문제: 별 1개 (NatMonoidMul)

`Nat`의 곱셈도 모노이드를 이룬다. 이때 항등원은 무엇일까?
-/

instance : Monoid Nat where
  op := Nat.mul
  id := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry

/-!
#### 연습문제: 별 1개 (ListMonoidAppend)

다른 타입에서도 많은 모노이드를 찾을 수 있다. 컴퓨터 과학에서 특히 유용한 예가 리스트다. 원소
타입에 관계없이 리스트는 `List.append`를 연산으로 하는 모노이드를 이룬다.
-/

instance {α : Type} : Monoid (List α) where
  op := List.append
  id := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry

/-!
`Monoid` 인스턴스를 하나씩 만드는 것 외에 타입 클래스의 법칙만 사용해 모든 모노이드의 성질을
증명할 수도 있다. 간단한 예로 모노이드의 항등원은 유일하다. 같은 집합에서 같은 연산을 쓰는 두
모노이드는 항등원까지 같아야 한다.
-/

theorem id_unique {α : Type} {m₁ m₂ : Monoid α} (h : m₁.op = m₂.op) :
  m₁.id = m₂.id := by
    obtain @⟨op₁, id₁, left_id₁, right_id₁, assoc₁⟩ := m₁
    obtain @⟨op₂, id₂, left_id₂, right_id₂, assoc₂⟩ := m₂
    have h' : id₁ = id₂ := by
      -- 여기서 m₁의 연산을 도입한다.
      rw [← left_id₁ id₂]
      -- 가정을 이용해 m₁의 연산을 m₂의 연산으로 바꾼다.
      rw [h]
      -- 그러면 m₂의 오른쪽 항등원 법칙을 쓸 수 있다.
      rw [right_id₂]
    -- 목표가 `Monoid.id = Monoid.id`로 표시되지만 실제 목표 `m₁.id = m₂.id`는 `id₁ = id₂`와 같다.
    exact h'

/-!
위 증명에서는 Logic 장에서 본 `obtain`으로 모노이드 인스턴스 `m₁`과 `m₂`를 분해한다. 튜플 앞에
`@`를 붙이면 `Monoid` 구조가 펼쳐져 `OpSet`의 필드 `op`와 `Monoid` 고유의 필드 `id`, `left_id`
등을 한꺼번에 볼 수 있다. 증명을 따라가다가 표기가 헷갈리면 `set_option pp.all true`나
`set_option pp.explicit true`를 켜 보자. 예를 들어 `m₁`과 `m₂`는 `Monoid.id`의 암시적 인자이므로
목표가 `Monoid.id = Monoid.id`로 표시된다. `pp.explicit true`를 설정하면
`@Eq α (@Monoid.id α m₁) (@Monoid.id α m₂)`로 표시된다.

*군*은 모노이드에 *역원* 연산 `inv`가 더해진 구조다. 이 연산은 `∀ x, inv x ⊗ x = id = x ⊗ inv x`를
만족한다. 이 성질을 표현하도록 `Monoid` 정의를 확장해 보자.
-/

class Group (α : Type) extends (Monoid α) where
  inv : α → α
  left_inv  (x : α) : inv x ⊗ x = id
  right_inv (x : α) : x ⊗ inv x = id

/-!
앞서 본 모노이드들은 군이 아니다. 예를 들어 자연수에는 `∀ x, x + inv x = 0 = inv x + x`를
만족하는 역원 연산이 없다. 하지만 정수의 덧셈은 군을 이룬다.

#### 연습문제: 별 1개 (IntGroupAdd)
-/

instance : Group Int where
  op := Int.add
  id := sorry
  inv := sorry
  left_id := sorry
  right_id := sorry
  assoc := sorry
  left_inv := sorry
  right_inv := sorry

/-!
수학에서 군을 연구하는 분야를 군론이라고 한다. 가장 간단한 결과 몇 가지를 증명해 보자.

#### 연습문제: 별 1개 (InverseUnique)

같은 집합에서 같은 연산으로 정의한 두 군은 역원도 같아야 한다.
-/

theorem inv_unique {α : Type} {g₁ g₂ : Group α} (h : g₁.op = g₂.op) :
  g₁.inv = g₂.inv := by
    sorry

/-!
#### 연습문제: 별 1개 (IdentityUnique)

모노이드의 원소가 항등원 법칙 중 하나만 만족해도(여기서는 왼쪽 법칙을 택한다) 그 원소는
모노이드의 항등원과 같아야 한다.
-/

theorem Monoid.id_unique_left {α : Type} [Monoid α] (x : α)
    (hₗ : ∀ y, x ⊗ y = y) : x = id := by
  sorry

/-!
#### 연습문제: 별 2개 (InverseInverse)

역원의 역원은 원래 원소다. 중간에 보조 정리를 하나 써서 증명한다.
-/

theorem inv_inv' {α : Type} {g : Group α} (x y z : α)
    (h₁ : g.inv x = y) (h₂ : g.inv y = z) : x = z := by
  sorry

theorem inv_inv {α : Type} {g : Group α} (x : α) :
  g.inv (g.inv x) = x := by
    sorry

end Algebra

/-!
## 맵

*맵*(또는 사전)은 일반적인 프로그래밍에서도, 프로그래밍 언어 이론에서도 널리 쓰이는 자료구조다.
이후의 여러 권에서도 자주 쓰게 된다.

맵은 이 장의 개념들이 한데 모이는 실용적인 예다. 여러 타입이 함께 쓰는 표기법, 타입 클래스가
제공하는 기본값, 자료 구조의 동작을 보장하는 증명을 담은 인스턴스가 모두 등장한다.

두 종류의 맵을 정의한다. *전체 맵*은 찾는 키가 없을 때 기본 원소를 반환한다. *부분 맵*은 조회의
성공 여부를 옵션으로 나타낸다. 부분 맵은 `none`을 기본값으로 하는 전체 맵을 이용해 정의한다.

### 전체 맵

Lists 장의 `PartialMap`은 키와 값의 쌍을 리스트처럼 차례로 이어 저장하고 `find`로 값을 찾는 부분
맵이었다. 여기서는 함수를 바탕으로 맵을 구현한다. Logic 장에서 함수를 다룰 때처럼 외연적으로 접근할
수 있다는 장점이 있다. 모든 조회에 같은 값을 반환하는 두 맵은 정확히 같은 함수로 표현된다. 덕분에
맵을 사용하는 증명이 간결해지는데, 아래에서 서로 다른 갱신을 비교할 때 그 이유를 볼 수 있다. 구현은
`TotalMap`이라는 `structure`에 감춘다. 전체 맵 안에는 키 타입 `α`에서 값 타입 `β`로 가는 함수
`inner` 하나가 들어 있다.
-/

structure TotalMap (α : Type) (β : Type) where
  inner : α → β

/-!
‘빈’ `TotalMap`은 어떤 `α`를 조회해도 같은 기본값 `β`를 돌려준다. 이 기본값을 표현하는
`Inhabited`는 앞서 만든 `DefaultValue` 클래스에 해당하는 표준 라이브러리 타입 클래스다.
`TotalMap.empty`는 주어진 기본 원소를 사용하는 빈 전체 맵을 만든다.
-/

namespace TotalMap

def empty {α β : Type} [Inhabited β] : TotalMap α β where
  inner := fun _ => default

/-!
앞에서 `BEq`/`DefaultValue`의 인스턴스를 선언해 `==`와 `DefaultValue.value`를 각 타입에 연결한
것처럼, 표준 라이브러리의 `EmptyCollection` 인스턴스를 선언해 `∅`를 이 빈 맵에 연결할 수 있다.
-/

instance {α β : Type} [Inhabited β] : EmptyCollection (TotalMap α β) where
  emptyCollection := TotalMap.empty

theorem empty_def {α β : Type} [Inhabited β] :
    (∅ : TotalMap α β) = { inner := fun _ => default } := by rfl

/-!
예를 들어 다음은 `Nat` 키에서 `Nat` 값을 찾는 빈 맵이다.
-/

def emptyNatMap : TotalMap Nat Nat := ∅

/-!
#### 원소 조회

`TotalMap`을 내부적으로 함수로 구현했다는 사실은 공개 인터페이스에 드러내지 않는 편이 좋다.
사용자가 `TotalMap`의 `inner`를 직접 호출하게 하는 대신 조회 전용 함수를 정의한다. 키에 대응하는
값을 찾는 `get`은 Lists 장의 리스트 기반 맵에서 `find`가 했던 역할을 한다.
-/

def get {α β : Type} (m : TotalMap α β) (a : α) := m.inner a

theorem get_def {α β : Type} {m : TotalMap α β} {a : α} :
  m.get a = m.inner a := by rfl

example : emptyNatMap.get 2 = 0 := by rfl

/-!
`get`은 공개 API이고 `inner`는 `TotalMap`의 구현 세부 사항이다. `get_def`는 추상화 너머의 구현을
들여다보므로 `TotalMap` 네임스페이스 안에서만 꼭 필요할 때 사용한다.

다음은 API 보조 정리 `empty_def`와 `get_def`를 사용한 예다.
-/

example {n : Nat} : emptyNatMap.get n = 0 := by
  rewrite [get_def, emptyNatMap, empty_def, Nat.default_eq_zero]
  rfl

/-!
이 예제에서 평소의 `rw` 대신 `rewrite`와 `rfl`을 따로 쓴 이유는 치환 직후의 목표를 보여 주기
위해서다. 목표는 `{ inner := fun x => 0 }.inner n = 0`과 같은 꼴이 되어 `rfl`로 풀린다.
`{ inner := x }` 꼴의 구조체에서 `.inner`를 꺼내면 정의적으로 `x`와 같기 때문이다.

원소를 편하게 조회하려고 `emptyNatMap.get 2`를 `emptyNatMap[2]`로 쓰는 표기를 정의하자. 아래의
`update`처럼 `get`에 직접 표기를 붙일 수도 있지만, 여기서는 ‘원소 조회’ 자체를 `MyGetElem`이라는
타입 클래스로 만들고 여기에 표기를 붙인다. 그러면 `TotalMap`뿐 아니라 `MyGetElem` 인스턴스가
있는 모든 타입에서 `m[a]`를 `MyGetElem.getElem m a`로 해석한다.

여러 타입에서 같은 표기가 유용할 때 Lean에서는 흔히 타입 클래스로 표기를 정의한다. 앞서 본 `==`가
그 예다. `x == y`는 `BEq.beq`의 표기로, Lean이 `x`와 `y`의 타입에 맞는 인스턴스를 찾는다. 방금
본 `EmptyCollection`의 `∅`도 `EmptyCollection.emptyCollection`의 표기다. 여기서 만들 `MyGetElem`은
`Array`, `List`, `Vector` 등 많은 인스턴스를 가진 표준 `GetElem`의 간소화된 버전이다. 직접
만들어 보면서 타입 클래스로 표기를 정의하는 방식을 익히자.
-/

end TotalMap

/-!
`MyGetElem`은 컬렉션 구현 타입, 키 타입, 값 타입의 세 매개변수를 받는다.
-/

class MyGetElem (coll : Type) (idx : Type) (elem : outParam Type) where
  getElem (xs : coll) (i : idx) : elem

/-!
`outParam` 한정자는 타입 클래스 추론을 돕는 힌트다. 지금은 자세히 알 필요가 없다.

우리 `TotalMap`에 맞는 `MyGetElem` 인스턴스는 다음과 같다.
-/

instance {α β : Type} : MyGetElem (TotalMap α β) α β where
  getElem m a := m.get a

/-!
이제 대괄호 구문을 `MyGetElem.getElem`에 연결하자. 사용자 표기를 정의할 때 주로 쓰는
`infixl`/`infixr`/`notation` 명령보다 더 일반적인 `macro_rules`를 쓴다.

#### 건너뛰어도 되는 세부 사항: `MyGetElem`의 대괄호 표기

Lists 장에서는 `syntax`로 리스트의 대괄호 표기를 선언하고 `macro_rules`로 그 뜻을 정했다. 여기서 쓸
`x[i]` 구문은 표준 라이브러리가 `GetElem`을 위해 이미 선언해 두었으므로, 새 뜻을 주는
`macro_rules`만 있으면 된다. `open scoped MyGetElem`이 적용되는 곳에서만 기본 `GetElem`의 해석을
바꾸도록 `scoped`로 범위를 제한했다. `@[app_unexpander getElem]`이 붙은 함수는 반대 방향을 맡아
`getElem xs i`를 `xs[i]`로 출력하게 한다. 자세한 원리는 [Metaprogramming in Lean
4](https://leanprover-community.github.io/lean4-metaprogramming-book/) 5장과 6장에서 다룬다.
-/

namespace MyGetElem

scoped macro_rules | `($xs[$i]) => ``(getElem $xs $i)

@[app_unexpander getElem]
def unexpandGetElem : Lean.PrettyPrinter.Unexpander
  | `($_ $xs $i) => `($xs[$i])
  | _ => throw ()
end MyGetElem

open scoped MyGetElem

/-!
(세부 사항 끝)

`TotalMap`에 `MyGetElem` 인스턴스를 제공했으므로 이제 `m[a]`로 맵 `m`의 원소를 조회할 수 있다.
-/

namespace TotalMap

theorem getElem_def {α β : Type} (m : TotalMap α β) (a : α) :
  m[a] = m.get a := by rfl

example : emptyNatMap[1] = default := by rfl

example {n : Nat} : emptyNatMap[n] = 0 := by
  rw [getElem_def, get_def, emptyNatMap]
  rw [empty_def, Nat.default_eq_zero]

/-!
`TotalMap`의 공개 API에서는 `m.get a`보다 `m[a]`를 쓰고 싶으므로 `getElem_def`의 역방향을 `simp`
보조 정리로 제공한다. `m[a]`가 `TotalMap` API의 `simp` 정규형이다.
-/

@[simp]
theorem get_eq_getElem {α β : Type} (m : TotalMap α β) (a : α) :
  m.get a = m[a] := by rfl

example {n : Nat} : emptyNatMap.get n = emptyNatMap[n] := by
  simp

/-!
이 설계 덕분에 대부분 `rfl`로 풀리는 구체적인 예제 이외에는 `getElem_def`를 직접 쓸 일이 거의
없다.

#### 원소 갱신

`update`는 맵 `m`, 키 `a`, 값 `b`를 받아 새 맵을 반환한다. 새 맵은 `a`에서 `b`를 반환하고, 다른
모든 키에서는 `m`과 같은 값을 반환한다. 기존 맵 함수를 새 함수로 감싸서 구현한다.
-/

def update {α β : Type} (m : TotalMap α β) [BEq α] (a : α) (b : β) :
  TotalMap α β where
    inner := fun a' => bif a == a' then b else m[a']

/-!
예를 들어 `String`에서 `Bool`로 가는 맵 중 `"foo"`와 `"bar"`에서만 `true`이고 나머지 키에서는
모두 `false`인 맵을 다음과 같이 만들 수 있다.
-/

def exampleMap :=
  (∅ : TotalMap String Bool)
    |>.update "foo" true
    |>.update "bar" true

/-!
여기서 `|>`는 Lean의 **파이프** 표기다. `x |>.f y`는 `x.f y`라는 뜻이며, 괄호를 중첩하지 않고
함수나 메서드를 왼쪽부터 차례로 호출할 수 있다.

맵을 갱신하는 표기도 도입하자. `MyGetElem`에서는 타입 클래스와 그에 대응하는 `macro_rules`를
거쳤지만 이번에는 `TotalMap.update`를 직접 가리키는 `notation`을 정의한다. 인덱싱과 달리
`update`는 여러 컨테이너 타입에서 공통으로 동작할 필요가 없다. 여기서 본뜰 `GetElem` 같은 표준
라이브러리 연산도 없으므로 직접 연결하는 것으로 충분하다.
-/

notation a:55 " →ₜ " b:55 " ; " m:55 => TotalMap.update m a b

theorem update_apply {α β : Type} [BEq α] (m : TotalMap α β)
  (a a' : α) (b : β) : (a →ₜ b ; m)[a'] =
  bif a == a' then b else m[a'] := by rfl

/-!
빈 맵에서 시작할 때는 표기에서 맵을 생략할 수 있다.
-/

notation a:55 " →ₜ " b:55 => TotalMap.update ∅ a b

/-!
앞의 `exampleMap`은 이제 다음처럼 정의할 수 있다.
-/

def exampleMap' : TotalMap String Bool := "bar" →ₜ true ; "foo" →ₜ true ; ∅
def exampleMap'' : TotalMap String Bool := "bar" →ₜ true ; "foo" →ₜ true

example : exampleMap = exampleMap' := by rfl
example : exampleMap' = exampleMap'' := by rfl

example : exampleMap'["bar"] = true := by rfl
example : exampleMap'["foo"] = true := by rfl
example : exampleMap'["quux"] = false := by rfl

/-!
치환을 이용해 갱신한 맵을 다루는 예도 두 가지 살펴보자.
-/

example : exampleMap'["bar"] = true := by
  rw [exampleMap', update_apply, BEq.rfl, Bool.cond_true]

example : exampleMap'["foo"] = true := by
  have h : ("bar" == "foo") = false := by simp
  rw [exampleMap', update_apply, h, Bool.cond_false]
  rw [update_apply, BEq.rfl, Bool.cond_true]

example : exampleMap'["quux"] = false := by
  have h₁ : ("bar" == "quux") = false := by simp
  have h₂ : ("foo" == "quux") = false := by rfl
  rw [exampleMap', update_apply, h₁, Bool.cond_false]
  rw [update_apply, h₂, Bool.cond_false]
  rw [empty_def, getElem_def, get_def, Bool.default_bool]

/-!
위의 `have`는 모두 구체적인 두 문자열을 비교하므로 Lean이 답을 계산할 수 있고, `by simp`와 `by rfl`
어느 쪽을 써도 된다. `String`의 `BEq` 인스턴스는 궁극적으로 `DecidableEq` 인스턴스에서 나온다. 이
장의 ‘명제의 판정’에서 `Nat`을 예로 그 과정을 자세히 설명한다. 두 인스턴스의 관계는 다른 타입에서도
같다.

### 전체 맵의 성질 증명하기

다음 권들에서 맵을 사용하려면 그 동작에 관한 몇 가지 기본 성질이 필요하다. 그중 일부는 맵이 `α`
타입의 키를 비교하는 데 사용하는 `BEq`에 의존한다.
-/

sf_recall
  class ReflBEq (α : Type) [BEq α] : Prop where
      rfl {a : α} : (a == a) = true

sf_recall
  class LawfulBEq (α : Type) [BEq α] : Prop extends ReflBEq α where
      eq_of_beq : {a b : α} → (a == b) = true → a = b

/-!
이 클래스들은 `BEq`에 조건을 더한다. `==`가 반사적이고 명제적 동등성 `=`와 일치해야 한다. `BEq`는
증명 없이 `Bool` 하나만 반환하면 되므로 아무 `BEq` 인스턴스에서나 이 조건들이 성립하지는 않는다.
실제로 `=`와 관계없이 어떤 계산을 해도 된다. 방금 갱신한 키를 조회하면 새 값이 나온다는 증명에는
반사성이 필요하다. 한 키를 갱신해도 다른 키의 조회 결과는 바뀌지 않는다는 증명에는 `=`와
일치한다는 사실이 필요하다. `BEq`와 증명 가능한 동등성의 차이는 아래의 ‘명제의 판정’에서 다시
다룬다.

다음 연습문제를 풀지 않더라도 각 보조 정리가 무엇을 말하는지는 꼭 이해하자. 일부 증명에는
`ext` 전술이 필요하다. Logic 장에서 다룬 함수 외연성 같은 외연성 원리를 적용하는 전술이다.

첫 번째 성질은 빈 맵에서 어느 키를 조회해도 기본 원소를 얻는다는 것이다.
-/

@[simp]
theorem getElem_empty {α β : Type} [BEq α] [Inhabited β] (a : α) :
  (∅ : TotalMap α β)[a] = default := by
    rw [empty_def, getElem_def, get_def]

/-!
맵 `m`에서 키 `a`에 새 값 `b`를 저장하고 그 `update` 결과에서 `a`를 조회하면 `b`가 나온다.
-/

@[simp]
theorem update_eq {α β : Type} [BEq α] [ReflBEq α] (m : TotalMap α β)
  (a : α) (b : β) : (a →ₜ b ; m)[a] = b := by
    rw [update_apply, BEq.rfl, Bool.cond_true]

/-!
반대로 맵 `m`의 키 `a₁`을 갱신한 뒤 *다른* 키 `a₂`를 조회하면 원래의 `m`에서와 같은 값이 나온다.

#### 연습문제: 별 2개 (update_neq)
-/

@[simp]
theorem update_neq {α β : Type} [BEq α] [LawfulBEq α]
  {m : TotalMap α β} {a₁ a₂ : α} (h : a₁ ≠ a₂) (b : β) :
  (a₁ →ₜ b ; m)[a₂] = m[a₂] := by
  sorry

/-!
남은 두 성질은 *맵끼리* 같다는 명제이므로 먼저 두 맵이 언제 같은지 정해야 한다. 전체 맵은 함수로
구현하므로 Logic 장에서 본 함수 외연성 원리(`funext`)를 쓸 수 있다. 모든 키에서 같은 값을
반환하면 두 맵은 같다. 이 원리를 맵에 대한 정리로 한 번 등록하고 `@[ext]`를 붙여 두면 다음
증명에서 `ext`가 목표 `m₁ = m₂`를 키별 동등성으로 바꾼다.

`TotalMap`이 구조체라서 단계가 하나 더 필요하다. Lean이 생성자 `mk`에 대해 자동으로 제공하는
단사성 정리 `mk.injEq`를 쓰면 `m₁.inner = m₂.inner`에서 `m₁ = m₂`를 보이거나 역으로 추론할 수
있다.
-/

@[ext]
theorem ext {α β : Type} {m₁ m₂ : TotalMap α β}
  (h : ∀ a : α, m₁[a] = m₂[a]) : m₁ = m₂ := by
    rw [TotalMap.mk.injEq]
    ext a; specialize h a
    rw [getElem_def, get_def, getElem_def, get_def] at h
    exact h

/-!
증명에서는 `mk.injEq`로 바깥의 `TotalMap` 구조체를 벗겨 내고 내부의 `.inner` 함수들이 같다는
목표를 얻는다. 그다음 안쪽의 `ext`가 모든 함수 타입에 성립하는 표준 라이브러리의 외연성 원리
`funext`를 적용해 끝낸다. `TotalMap`에 대해서만 별도로 증명할 부분이 남지 않는 것이 맵을 함수로
표현하는 이점이다.

이 외연성 원리를 예제에 적용해 보자.
-/

example : "bar" →ₜ true ; "foo" →ₜ true = "foo" →ₜ true ; "bar" →ₜ true := by
  ext a
  by_cases h : "bar" = a
  · subst h
    have h' : "foo" ≠ "bar" := by simp
    rw [update_eq, update_neq h', update_eq]
  · simp only [update_apply]
    rw [beq_false_of_ne h]
    simp

/-!
두 키 `a₁`, `a₂`에 대해 `by_cases h : a₁ = a₂`는 키가 같은 경우와 다른 경우로 증명을 나눈다.
같다면 `subst h`로 하나를 다른 하나로 바꾸고, 다르다면 `update_neq`의 가정을 얻는다. 이를 이용해
맵 `m`의 키 `a`에 이미 저장된 값을 다시 넣으면 결과가 `m`과 같음을 증명하라.

#### 연습문제: 별 2개 (update_same)
-/

@[simp]
theorem update_same {α β : Type} [BEq α] [LawfulBEq α] (m : TotalMap α β)
  (a : α) : (a →ₜ m[a] ; m) = m := by
    sorry

/-!
마찬가지로 맵 `m`의 키 `a`를 `b₁`으로 갱신하고 같은 키 `a`를 다시 `b₂`로 갱신하면, `m`에 두 번째
`update`만 적용한 맵과 동작이 같다. 즉 어떤 키를 조회해도 결과가 같다.

#### 연습문제: 별 2개, 선택 (update_shadow)
-/

@[simp]
theorem update_shadow {α β : Type} [BEq α] [LawfulBEq α] (m : TotalMap α β)
  (a : α) (b₁ b₂ : β) : (a →ₜ b₂ ; a →ₜ b₁ ; m) = (a →ₜ b₂ ; m) := by
  sorry

/-!
마지막으로 맵 `m`의 서로 다른 두 키를 갱신할 때는 순서가 상관없다는 `update`의 성질을 증명하라.

#### 연습문제: 별 3개 (update_permute)
-/

theorem update_permute {α β : Type} [BEq α] [LawfulBEq α]
  {m : TotalMap α β} {a₁ a₂ : α} {b₁ b₂ : β} (h : a₁ ≠ a₂) :
  (a₁ →ₜ b₁ ; a₂ →ₜ b₂ ; m) = (a₂ →ₜ b₂ ; a₁ →ₜ b₁ ; m) := by
  sorry

end TotalMap

/-!
### 구체적인 맵의 표기법

구체적인 맵을 `{ "bar" ↦ true, "foo" ↦ true }`처럼 자연스럽게 적어 보자. 이를 위해 키와 값으로
이루어진 간단한 구조체를 정의하고 그 구조체의 표기로 `↦`를 쓴다.
-/

@[ext]
structure KVPair (K : Type) (V : Type) where
  key : K
  value : V

namespace KVPair
scoped notation k " ↦ " v => KVPair.mk k v
end KVPair

open scoped KVPair

/-!
이어서 `Insert`와 `Singleton` 인스턴스를 선언한다. 이 표준 라이브러리 타입 클래스들은
`Std.HashSet` 등에서 쓰는 컬렉션 리터럴 `{x, y, ...}`와 `{x}`를 제공한다. 이제 `TotalMap`에도 같은
표기를 쓸 수 있다.
-/

namespace TotalMap

instance {α β : Type} [BEq α] : Insert (KVPair α β) (TotalMap α β) where
  insert kv m := kv.key →ₜ kv.value ; m

instance {α β : Type} [BEq α] [Inhabited β] : Singleton (KVPair α β) (TotalMap α β) where
  singleton kv := insert kv ∅

instance {α β : Type} [BEq α] [Inhabited β] : LawfulSingleton (KVPair α β) (TotalMap α β) where
  insert_empty_eq _ := by rfl

end TotalMap

/-!
새 표기법을 사용하는 예를 몇 가지 보자.
-/

example : ({ "bar" ↦ true, "foo" ↦ true }) = "bar" →ₜ true ; "foo" →ₜ true := by rfl

example : ({ "foo" ↦ true } : TotalMap String Bool)["foo"] = true := by rfl

example : ({ 1 ↦ 2, 1 ↦ 3 } : TotalMap Nat Nat)[1] = 2 := by rfl

/-!
맵의 타입을 직접 지정해야 하는 이유는 타입 힌트 없이는 `{ "foo" ↦ true }`가 어떤 컬렉션인지
Lean이 알 수 없기 때문이다. `#check`로 확인해 보자.
-/

#check { "foo" ↦ true }
-- ==> {"foo" ↦ true} : ?m.2

/-!
타입에 나타난 `?m.2`는 Lean이 타입을 추론하지 못했다는 뜻이다. 타입이 정해져야 타입 클래스
인스턴스도 찾을 수 있으므로 다음 예제에서는 인스턴스 탐색이 막힌다.
-/

sf_expect_failure_in
  example : ({ "foo" ↦ true })["foo"] = true := by rfl

/-!
### 부분 맵

마지막으로 전체 맵을 바탕으로 *부분 맵*을 정의한다. 값 타입이 `β`인 부분 맵은 값 타입이
`Option β`이고 기본값이 `none`인 전체 맵이다.
-/

structure PartialMap (α : Type) (β : Type) where
  inner : TotalMap α (Option β)

instance {α β : Type} : EmptyCollection (PartialMap α β) where
  emptyCollection := { inner := ∅ }

/-!
여기서 `EmptyCollection`의 정의에는 `TotalMap` 때와 달리 `β`의 `Inhabited` 인스턴스가 필요 없다.
어떤 `Option` 타입이든 `none`이 있으므로 `Option β` 자체에 `Inhabited` 인스턴스가 있기 때문이다.

이제 `PartialMap.toTotal`을 통해 `TotalMap`의 연산을 사용해 `PartialMap`의 연산을 정의하자.
-/

namespace PartialMap

def toTotal {α β : Type} (m : PartialMap α β) : TotalMap α (Option β) := m.inner

theorem toTotal_def {α β : Type} (m : PartialMap α β) : m.toTotal = m.inner := by rfl

/-!
`toTotal_def`는 `PartialMap`의 구현 세부 사항을 노출하므로 `PartialMap` 네임스페이스 밖에서는
사용을 피하자. 이제 `getElem`을 정의할 수 있다.
-/

instance {α β : Type} : MyGetElem (PartialMap α β) α (Option β) where
  getElem m a := m.toTotal[a]

theorem getElem_def {α β : Type} (m : PartialMap α β) (a : α) : m[a] = m.toTotal[a] := by rfl

/-!
예를 몇 가지 보자.
-/

def emptyNatMap : PartialMap Nat Nat where
  inner := ∅

example : emptyNatMap[1] = default := by rfl

example {n : Nat} : emptyNatMap[n] = none := by
  rw [getElem_def, toTotal_def, emptyNatMap]
  dsimp only
  rw [TotalMap.getElem_def, TotalMap.get_def]
  rw [TotalMap.empty_def, Option.default_eq_none]

/-!
공개 API에서 `m.toTotal[a]` 대신 `m[a]`를 쓰도록 여기서도 `getElem_def`의 역방향을 `simp` 보조
정리로 제공한다. 따라서 `simp` 정규형은 `m[a]`다.
-/

@[simp]
theorem toTotal_eq_getElem {α β : Type} (m : PartialMap α β) (a : α) :
    m.toTotal[a] = m[a] := by rfl

/-!
다음은 `update`다. 부분 맵에서 키에 값을 저장하려면 `some`으로 감싸야 한다.
`a →ₜ some b ; m.toTotal`을 꺾쇠괄호로 감싸는 익명 생성자 구문으로 새 부분 맵을 만든다. 이는
`{ inner := a →ₜ some b ; m.toTotal }`과 같다. 전체 맵과 유사한 표기도 도입한다.
-/

def update {α β : Type} [BEq α] (m : PartialMap α β) (a : α) (b : β) : PartialMap α β :=
  ⟨a →ₜ some b ; m.toTotal⟩

notation a:55 " →ₚ " b:55 " ; " m:55 => PartialMap.update m a b

notation a:55 " →ₚ " b:55 => PartialMap.update ∅ a b

def examplePmap : PartialMap String Bool := "Church" →ₚ true ; "Turing" →ₚ false

/-!
이제 `toTotal`의 기본 성질 몇 가지를 정리할 수 있다.
-/

@[simp]
theorem toTotal_empty {α β : Type} : (∅ : PartialMap α β).toTotal =
  (∅ : TotalMap α (Option β)) := by rfl

@[simp]
theorem toTotal_update {α β : Type} [BEq α] (m : PartialMap α β)
  (a : α) (b : β) : (a →ₚ b ; m).toTotal = a →ₜ some b ; m.toTotal := by rfl

/-!
구체적인 맵에 이 성질들을 적용한 예다.
-/

example : (2 →ₚ 3)[2] = some 3 := by
  rw [getElem_def, toTotal_update, toTotal_empty, TotalMap.update_eq]

/-!
위 증명에서 한 줄씩 치환한 과정은 곧 계산 과정이므로 정의에 따라 `rfl`로도 성립한다.
-/

example : (2 →ₚ 3)[2] = some 3 := by rfl

/-!
이제 전체 맵의 기본 보조 정리를 모두 부분 맵으로 옮기자. 먼저 부분 맵의 외연성 보조 정리를 증명해야
한다. 여기에는 `PartialMap`의 생성자 `mk`가 단사라는 정리 `mk.injEq`를 이용한다.
-/

theorem toTotal_eq_iff {α β : Type} (m₁ m₂ : PartialMap α β) :
  m₁.toTotal = m₂.toTotal ↔ m₁ = m₂ := by
    rw [mk.injEq]
    rfl

@[ext]
theorem ext {α β : Type} {m₁ m₂ : PartialMap α β}
  (h : ∀ a : α, m₁[a] = m₂[a]) : m₁ = m₂ := by
    rw [← toTotal_eq_iff]
    exact TotalMap.ext h

/-!
이제 `TotalMap`의 보조 정리를 옮겨 보자.
-/

@[simp]
theorem getElem_empty {α β : Type} [BEq α] (a : α) :
  (∅ : PartialMap α β)[a] = none := by
    rw [getElem_def, toTotal_empty, TotalMap.getElem_empty, Option.default_eq_none]

@[simp]
theorem update_eq {α β : Type} [BEq α] [ReflBEq α]
  (m : PartialMap α β) (a : α) (b : β) : (a →ₚ b ; m)[a] = some b := by
    rw [getElem_def, toTotal_update, TotalMap.update_eq]

@[simp]
theorem update_neq {α β : Type} [BEq α] [LawfulBEq α]
  {m : PartialMap α β} {a₁ a₂ : α} (h : a₁ ≠ a₂) (b : β) :
  (a₁ →ₚ b ; m)[a₂] = m[a₂] := by
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_neq h]

theorem update_shadow {α β : Type} [BEq α] [LawfulBEq α]
  (m : PartialMap α β) (a : α) (b₁ b₂ : β) :
  (a →ₚ b₂ ; a →ₚ b₁ ; m) = (a →ₚ b₂ ; m) := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_shadow]

theorem update_same {α β : Type} [BEq α] [LawfulBEq α] {m : PartialMap α β}
  {a : α} {b : β} (h : m[a] = some b) : (a →ₚ b ; m) = m := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [← h, getElem_def, TotalMap.update_same]

theorem update_permute {α β : Type} [BEq α] [LawfulBEq α]
  {m : PartialMap α β} {a₁ a₂ : α} {b₁ b₂ : β} (h : a₁ ≠ a₂) :
  (a₁ →ₚ b₁ ; a₂ →ₚ b₂ ; m) = (a₂ →ₚ b₂ ; a₁ →ₚ b₁ ; m) := by
    apply ext
    intro x
    simp only [getElem_def, toTotal_update]
    rw [TotalMap.update_permute h]

example : (2 →ₚ 3)[2] = some 3 := by
  simp

example : examplePmap["Post"] = none := by
  rw [examplePmap]
  simp

/-!
부분 맵에도 `{}` 표기를 추가하자.
-/

instance {α β : Type} [BEq α] : Insert (KVPair α β) (PartialMap α β) where
  insert kv m := kv.key →ₚ kv.value ; m

instance {α β : Type} [BEq α] : Singleton (KVPair α β) (PartialMap α β) where
  singleton kv := insert kv ∅

instance {α β : Type} [BEq α] : LawfulSingleton (KVPair α β) (PartialMap α β) where
  insert_empty_eq _ := by rfl

example : { 1 ↦ 2, 2 ↦ 3 } = 1 →ₚ 2 ; 2 →ₚ 3 := by rfl

/-!
부분 맵에서는 한 맵의 모든 항목이 다른 맵에도 있다는 포함 관계가 유용하다. Lean에는 이미
`m₁ ⊆ m₂` 표기가 있으므로 `HasSubset` 인스턴스를 제공하면 된다.
-/

def Subset {α β : Type} (m₁ m₂ : PartialMap α β) : Prop :=
  ∀ {a : α} {b : β}, m₁[a] = some b → m₂[a] = some b

instance {α β : Type} : HasSubset (PartialMap α β) where
  Subset := PartialMap.Subset

theorem subset_def {α β : Type} (m₁ m₂ : PartialMap α β) :
    m₁ ⊆ m₂ ↔ (∀ {a : α} {b : β}, m₁[a] = some b → m₂[a] = some b) := by rfl

/-!
그러면 맵 갱신이 포함 관계를 보존한다는 다음 성질을 증명할 수 있다.
-/

theorem update_subset {α β : Type} [BEq α] [LawfulBEq α] (m₁ m₂ : PartialMap α β) (a : α) (b : β)
    (h : m₁ ⊆ m₂) : (a →ₚ b ; m₁) ⊆ (a →ₚ b ; m₂) := by
  rw [subset_def] at h ⊢
  intro a' b' hb
  by_cases ha : a = a'
  · subst ha
    rw [update_eq] at hb ⊢
    exact hb
  · rw [update_neq ha] at hb ⊢
    exact h hb

end PartialMap

/-!
이 성질은 변수 바인딩이 있는 언어를 다룰 때 유용하다. 예를 들어 `Stlc` 장에서 배울 단순
타입 람다 계산에서는 맵을 사용해 특정 스코프에 어떤 프로그램 변수가 정의되어 있는지 기록한다.

## 명제의 판정

Logic 장의 ‘판정 가능한 성질 다루기’에서는 주장을 불 값(`Bool`)과 명제(`Prop`)로 나타낼 때
각각의 장단점을 살펴봤다. 여기서는 이 장의 첫머리에 남긴 질문을 해결하면서 *판정 가능성* 자체를
타입 클래스로 형식화한다.

### `Decidable`과 동등성

‘타입 클래스가 필요한 이유’에서 본 `[0, 1].elemPolyEq Nat.beq 0`에는 `Nat.beq`를 직접 전달했지만
`[0, 1].elemPoly 0`의 `==`는 Lean이 자동으로 채웠다. 이때도 Lean이 바로 그 `Nat.beq`를 `BEq`
인스턴스로 넣을 것 같지만 그렇지 않다. Lean에게 인스턴스를 직접 합성하도록 해 보자.
-/

#synth BEq Nat
-- ==> instBEqOfDecidableEq

/-!
이 결과는 무슨 뜻일까? `BEq`의 유일한 필드는 `beq : α → α → Bool`이다. `instBEqOfDecidableEq`는
`beq a b := decide (a = b)`로 두어 `BEq α` 인스턴스를 만든다. 그렇다면 `decide`는 무엇일까?
-/

#check @decide
-- ==> decide : (p : Prop) → [self : Decidable p] → Bool

/-!
`decide`는 `a = b` 같은 명제와 그 판정 가능성을 보이는 값(여기서는 `Decidable (a = b)`)을 받아
참과 거짓에 대응하는 `Bool`을 반환한다. 명제가 `Decidable`이라는 뜻은 다음 정의에 담겨 있다.
-/

#print Decidable
-- ==> class Decidable (p : Prop) : Type
--     number of parameters: 1
--     fields:
--       Decidable.decide : Bool
--       Decidable.reflects_decide : (decide p).Reflects p
--     constructor:
--       Decidable.intro {p : Prop} (decide : Bool) (reflects_decide : decide.Reflects p) : Decidable p

#check @Decidable.isFalse
-- ==> @isFalse : {p : Prop} → ¬p → Decidable p

#check @Decidable.isTrue
-- ==> @isTrue : {p : Prop} → p → Decidable p

/-!
`#print`의 결과를 보면 `Decidable p`의 인스턴스는 불 값 `decide`와 그 값이 `p`를 *반영*한다는
증명을 함께 담는다. 불 값이 `true`이면 `p`의 증명을, `false`이면 `¬p`의 증명을 담는다는 뜻이다.
함수 `Decidable.isTrue`와 `Decidable.isFalse`는 각각 `p`의 증명과 `¬p`의 증명을 받아 이런 값을
만든다. 둘 다 `match`의 패턴으로도 쓸 수 있으므로, 실제로는 `Decidable p`를 만드는 두 가지 방법이
`isTrue`와 `isFalse`라고 생각해도 된다.

다시 말해 `Decidable p`는 명제 `p` 하나의 참과 거짓을 계산으로 판정할 수 있다는 뜻이다. 다만
뒤에서 볼 고전 공리를 쓰면 실제로 계산하지 않는 `Decidable p` 인스턴스도 구성할 수 있다.
`one_neq_two` 필드에 증명을 넣었던 이 장 앞부분의 `HasTwo`처럼 `Decidable`도 증명을 담는
클래스다. `instBEqOfDecidableEq`가 사용하는 `DecidableEq α`는 `∀ a b : α, Decidable (a = b)`의
약칭이다. 즉 `α`에서 가능한 모든 동등성 명제 `a = b`마다 이런 증명 달린 값을 얻을 수 있다.

`decide (a = b)`는 실제로 `a = b`가 성립하는지 계산한다. 따라서 `DecidableEq`에서 유도한 `BEq`는
`LawfulBEq` 조건을 만족한다. 그 `beq`가 반드시 `=`와 일치한다는 뜻이다. 다만 이는 이 인스턴스의
성질이다. 맵을 다룰 때 보았듯이 일반적인 `BEq`는 `beq`가 어떤 `Bool` 값이든 반환하기만 하면
되고, 증명은 요구하지 않는다. 증명을 담는 것이 목적인 `Decidable` 인스턴스와 다르다. 따라서
`List.elemPoly`의 `[BEq α]`는 계산으로 원소를 찾는 데 충분한 가장 약한 가정이다. 호출자에게 판정
가능한 동등성도, 심지어 `=`에 일치하는 비교 함수도 요구하지 않는다.

앞서 `Nat.beq`로 직접 만든 낮은 우선순위의 `BEq Nat` 인스턴스가 단지 중복일 뿐 아니라 더 나쁜 선택인
이유도 여기 있다. `Nat.beq`와 `=`가 실제로 일치하지만 인스턴스 자체에는 그런 정보가 없다. 직접 만든
`BEq`의 `LawfulBEq`는 누군가가 따로 증명해야 하는 사실이며, 여기서는 `Nat.beq`의 재귀 정의에 맞춘
귀납 증명이 필요하다. (`Nat.beq`에 대해서는 표준 라이브러리가 이미 증명해 두었다.)
`DecidableEq Nat`에서 `BEq Nat`을 유도하면 `Decidable` 인스턴스가 이미 일치한다는 증명을 담고 있어
이 작업이 사라진다.

`Decidable` 인스턴스가 있으면 명제의 참과 거짓에 따라 분기하는 계산도 가능하다. `p`가 `Prop`이고
`a`, `b`가 같은 타입 `α`의 식일 때 `if p then a else b`라고 쓸 수 있다. 예를 들어 다음과 같다.
-/

#eval if 2 = 3 then "wrong" else "ok"
-- ==> "ok"

/-!
여기서 Lean은 명제 `2 = 3`의 `Decidable` 인스턴스를 합성한다. `if`(내부적으로는 `ite`)는 이
인스턴스가 명제를 참으로 판정하면 `then` 분기의 결과를, 거짓으로 판정하면 `else` 분기의 결과를
반환한다. 분기 조건인 명제의 인스턴스를 직접 합성해 보면 무엇이 쓰였는지 알 수 있다.
-/

#synth Decidable (2 = 3)
-- ==> instDecidableEqNat 2 3

/-!
무엇인지 살펴보자.
-/

#print instDecidableEqNat
-- ==> @[instance_reducible] def instDecidableEqNat : DecidableEq Nat :=
--     Nat.decEq

/-!
한 단계 더 들여다보자.
-/

#print Nat.decEq
-- ==> @[reducible] protected def Nat.decEq : (n m : Nat) → Decidable (n = m) :=
--     fun n m => { decide := n.beq m, reflects_decide := ⋯ }

/-!
결국 다시 `Nat.beq`에 도달했다! `Nat.beq`가 결과를 `Bool`로 계산하면 `Nat.decEq`가 그 값과, 그 값이
`n = m`을 반영한다는 증명(`⋯`로 출력된다)을 `Decidable` 인스턴스에 함께 담는다. 앞에서 합성한
`Decidable`은 특정한 동등식에 대한 인스턴스였지만, `instDecidableEqNat`을 두 `Nat` 값에 적용했을
뿐이다. 일반적인 자연수 비교에도 똑같이 `instDecidableEqNat`이 쓰인다.
-/

def nat_eq (m n : Nat) : Bool := if m = n then true else false

/-!
하지만 이 함수를 조금만 일반화해도 실패한다.
-/

sf_expect_failure_in
  def eq {α : Type} (x y : α) : Bool := if x = y then true else false
-- ==> failed to synthesize instance of type class
--       Decidable (x = y)
--
--     Hint: Type class instance resolution failures can be inspected with the `set_option trace.Meta.synthInstance true` command.

/-!
임의의 타입에 대해 Lean이 판정 가능한 동등성 인스턴스를 합성할 수는 없다. 이 장의 첫머리에서
`List.elemPoly`를 정의할 때와 비슷한 오류가 난다. 해결책도 같다. 인스턴스 암시적 인자를
추가하자.
-/

def eq_dec {α : Type} [DecidableEq α] (x y : α) : Bool :=
  if x = y then true else false

/-!
Lean의 `decide` 전술은 `Decidable`인 명제의 증명을 자동화한다. 앞에서 본 `decide` *함수*는
`Decidable` 인스턴스로부터 `Bool`을 계산하기만 한다. 반면 전술은 `decide p`가 `true`로 축약됨을
계산하고 아래에서 설명할 둘 사이의 관계를 이용해 목표 `p`를 닫는다.
-/

example : 3 = 3 := by decide
example : 2 ≠ 3 := by decide

/-!
`decide` 전술의 근거는 `Decidable` 인스턴스에서 얻은 불 값과 판정 대상 명제를 연결하는 두
정리다. `decide_eq_true_iff`는 `decide p = true ↔ p`를, `decide_eq_false_iff_not`은
`decide p = false ↔ ¬p`를 말한다. `decide`는 목표 `p`를 `decide p`가 `true`로 계산되는지
확인하는 문제로 바꾸고 첫째 정리를 적용한다.

### 동등성 밖의 `Decidable`

`instDecidableEqNat`은 Lean 핵심 라이브러리가 제공하므로 자동으로 작동하지만 `decide`하고 싶은
모든 명제에 인스턴스가 준비되어 있지는 않다. 직접 만드는 방법을 알아보기 위해 Logic 장의 짝수
예제로 돌아가자. 그 장에서는 같은 성질을 `even`이라는 `Bool` 계산과 `Even`이라는 `Prop`으로
나타내고, 반영 정리 `even_bool_prop`으로 둘을 연결했다. 여기서는 그 장을 import하지 않아도
되도록 관련 부분을 별도 네임스페이스에 옮긴다.
-/

namespace Reflection

def even (n : Nat) :=
  match n with
  | 0     => true
  | 1     => false
  | n + 2 => even n

theorem even_zero : even 0 = true := by rfl

theorem even_succ (n : Nat) :
    even (n + 1) = !(even n) := by
  induction n with
  | zero =>
    rfl
  | succ n' ih =>
    rw [even, ih, Bool.not_not]

def double (n : Nat) : Nat :=
  match n with
  | 0    => 0
  | n' + 1 => double n' + 2

theorem double_zero : double 0 = 0 := by rfl

theorem double_succ (n : Nat) : double (n + 1) = double n + 2 := by rfl

def Even x := ∃ n : Nat, x = double n

theorem even_double (k : Nat) : even (double k) = true := by
  induction k with
  | zero =>
    rw [double_zero, even_zero]
  | succ n ih =>
    rw [double_succ, even_succ, even_succ, Bool.not_not]
    exact ih

theorem even_double_exists (n : Nat) :
    ∃ (k : Nat), n = bif even n then double k else double k + 1 := by
  induction n with
  | zero =>
    exists 0
  | succ n ih =>
    obtain ⟨k, ih⟩ := ih
    rewrite [even_succ]
    by_cases h : even n
    · exists k
      rw [h] at ih ⊢
      subst ih
      rfl
    · exists k + 1
      rw [Bool.not_eq_true] at h
      rw [h] at ih ⊢
      subst ih
      rw [Bool.cond_false, Bool.not_false, Bool.cond_true]
      rfl

theorem even_iff_Even {n : Nat} : even n = true ↔ Even n where
  mp h := by
    have ⟨k, hk⟩ := even_double_exists n
    rw [h, Bool.cond_true] at hk
    subst hk
    exists k
  mpr h := by
    obtain ⟨k, hk⟩ := h
    subst hk
    exact even_double k

/-!
Logic의 `even_bool_prop`을 옮긴 `even_iff_Even`은 필요한 동치 형태의 반영 정리다. 표준
라이브러리의 `decidable_of_decidable_of_iff`는 `p ↔ q`가 주어지면 `Decidable p`를 `Decidable q`로
옮겨 준다. 동치 양쪽에서 `Decidable` 인스턴스를 연결하는 셈이다. 이를 적용하기만 하면 원하는
`Decidable (Even n)` 인스턴스가 만들어진다.
-/

instance (n : Nat) : Decidable (Even n) :=
  decidable_of_decidable_of_iff even_iff_Even

/-!
타입을 보면 필요한 입력과 결과가 정확히 드러난다.
-/

#check @decidable_of_decidable_of_iff
-- ==> @decidable_of_decidable_of_iff : {p q : Prop} → [dp : Decidable p] → (p ↔ q) → Decidable q

/-!
`Decidable p` 인스턴스와 `p ↔ q`의 증명을 주면 `Decidable q`를 얻는다. 여기서 `p`는
`even n = true`다. `Bool`의 동등성은 언제나 판정 가능하다. `q`는 `Even n`이고 `even_iff_Even`이
`p ↔ q`를 제공한다. 내부에서는 주어진 `Decidable p`로 `p`를 판정하고 동치를 이용해 `p` 또는 `¬p`의
증명을 `q` 또는 `¬q`의 증명으로 바꾼 뒤 `Decidable.isTrue`/`Decidable.isFalse`에 담는다.

이제 `decide` 전술로 계산을 통해 이런 증명을 끝내고 `if` 식의 조건에 `Even`을 쓸 수 있다.
-/

#check if Even 2 then "is even" else "is odd"
def odd (n : Nat) : Bool :=
  if Even n then false else true
example : Even 2 := by decide
example : Even 4 := by decide
example : Even 6 := by decide
example : Even 100 := by decide
example : ¬ Even 101 := by decide
example : ∀ n < 10, Even (2 * n) := by decide
example : ∀ n < 10, Even (2 * n) ∧ ¬ Even (2 * n + 1) := by decide

/-!
### `Decidable`과 고전 논리

`instDecidableEqNat`이나 직접 만든 `Even` 인스턴스처럼 계산 가능한 경우만 있는 것은 아니다. 순수
수학처럼 계산 가능성이 중요하지 않은 분야에서도 Lean은 자주 쓰인다. Logic 장의 ‘고전 논리와
구성적 논리’에서 보았듯이 `Classical.choice`를 사용하면 임의의 명제 `p`에 대해 `Classical.em`으로
`p ∨ ¬ p`를 증명할 수 있다. 일반적으로 계산 절차로 할 수 없는 일이다. 같은 공리로 임의의 `p`에
대한 `Decidable p` 인스턴스를 만들면 어떤 판정 절차로도 실제로 계산할 수 없는 임의 타입의 동등성
함수까지 작성할 수 있다.
-/

sf_experiment
  open scoped Classical in
  noncomputable def eq {α : Type} (x y : α) := if x = y then true else false
  
  set_option pp.all true in
  #print eq
-- ==> def Reflection.eq : {α : Type} → (x y : α) → Bool :=
--     fun {α : Type} (x y : α) => @ite.{1} Bool (@Eq.{1} α x y) (Classical.propDecidable (@Eq.{1} α x y)) Bool.true Bool.false

/-!
여기서는 `noncomputable` 키워드와 `Classical` 네임스페이스로 계산이 목적이 아님을 표시했다. 덕분에
타입 클래스 합성이 범위가 지정된 인스턴스 `Classical.propDecidable`을 찾는다. 이는 선택 공리로 모든
명제에 인스턴스를 제공한다. 모든 명제가 *고전적으로* 판정 가능하다는 뜻이다. 이런 정의는 증명에
사용할 수 있지만 Lean의 계산 기능인 `decide` 전술이나 `#eval` 명령에는 쓸 수 없다.

맵 절의 `TotalMap.update_same` 연습문제로 확인해 보자. 이 문제는 `[BEq α] [LawfulBEq α]`만 가정한
임의의 `α`에서 맵에 기존 값을 다시 저장해도 바뀌지 않음을 보인다. 증명에 `by_cases h : a = a'`를
쓰고 `#print axioms update_same`을 실행하면 `Classical.choice`가 나온다. 반면 `[BEq α]`와
`[LawfulBEq α]` 외에 `[DecidableEq α]`까지 요구하면 실제 동등성 판정 절차가 있으므로 `by_cases`가
배중률을 쓰지 않고 그 절차의 결과로 분기한다. 직접 확인해 보자.
-/

end Reflection

/-!
원본 리비전: 57ee1a8
-/
