import Std
import SoftwareFoundation.«03_VFA».ch02_Sort

namespace VFA.Decide

/-!
# 결정 절차로 프로그래밍하기

## `Reflect`로 결정 절차 표현하기

지금까지 《검증된 함수형 알고리즘》에서는 다음 두 가지를 사용했다.

  - `a < b`와 같은 명제(`Prop`)
  - `decide (a < b)`와 같은 불리언(`Bool`)
-/

#check (fun x y : Nat => x < y)
-- ==> fun x y => x < y : Nat → Nat → Prop

#check (fun x y : Nat => decide (x < y))
-- ==> fun x y => decide (x < y) : Nat → Nat → Bool

/-!
증명에서는 둘 사이를 끊임없이 오간다. 프로그램이 비교 결과에 따라 갈라지면, 각 가지에서 증명 상태의 구분선 위에
`x < y`나 `¬ x < y` 형태의 가설이 있어야 한다. `Perm` 장에서는 이 연결을 `Reflect` 타입과 `ltb_reflect` 함수로
나타냈다.
-/

#print VFA.Perm.Reflect
/- ==>
inductive VFA.Perm.Reflect : Prop → Bool → Type
number of parameters: 1
constructors:
VFA.Perm.Reflect.isTrue : {p : Prop} → p → Perm.Reflect p true
VFA.Perm.Reflect.isFalse : {p : Prop} → ¬p → Perm.Reflect p false
-/

#check VFA.Perm.ltb_reflect
-- ==> VFA.Perm.ltb_reflect (x y : Nat) : Perm.Reflect (x < y) (decide (x < y))

/-!
`Reflect`라는 이름은 논리학의 계산적 반영(computational reflection)에서 왔다. 먼저 논리식이나 명제, 술어의 구문을
논리 체계 안에서 다룰 수 있는 값으로 표현한다. 식을 논리 체계 안으로 다시 비추는 셈이다. 그러면 이 구문 값들을
다루는 계산도 같은 체계 안에서 정의할 수 있다. 마지막으로 계산이 수행하는 변환이 논리 체계의 유도나 동치 변환에
대응함을 증명한다.

계산적 반영을 처음 사용한 사람은 1931년의 괴델이다. 괴델은 논리식을 자연수로 부호화했는데, 이를 ‘괴델 번호
매기기’라 한다. 이어 1936년에는 처치와 튜링이 각각 람다식과 튜링 기계를 부호화했다.

Lean의 논리에서는 귀납적 자료형으로 구문 트리를 쉽게 표현할 수 있어 반영을 사용하기 편하다. 예를 들어 `∧`, `∨` 같은
명제 연산자를 나타내는 `inductive` 타입을 정의하면 불리언 식의 만족 가능성을 계산으로 추론하는 체계를 만들 수
있다.

이 장에서 다룰 예는 훨씬 간단하다. 자연수의 대소 관계를 추론할 때는 `Nat`이 이미 귀납적 타입이어서 어떤 의미에서는
반영을 마친 상태로 시작한다. `Int`, `List`, `Bool` 등도 마찬가지다.

`Reflect`가 명제 `x < y`와 불리언 `decide (x < y)`의 일치를 어떻게 나타내는지 보자. 타입이
`Reflect (3 < 7) (decide (3 < 7))`인 값 `v`가 있다면, `v`는 다음 둘 중 하나다.

  - `.isTrue p`. 여기서 `p`는 `3 < 7`의 증명이고 `decide (3 < 7)`은 `true`다.
  - `.isFalse q`. 여기서 `q`는 `¬ 3 < 7`의 증명이고 `decide (3 < 7)`은 `false`다.

그러나 `3`과 `7`을 대입하면 `decide (3 < 7)`이 `.isFalse`가 요구하는 `false`와 일치하지 않으므로 `.isTrue`를 써야
한다.
-/

example : decide (3 < 7) = true := rfl

/-!
어떤 `q`를 택하더라도 `.isFalse q`는 타입 검사를 통과하지 못하므로 `v`가 될 수 없다. 그렇다면 타입이
`Reflect (3 < 7) (decide (3 < 7))`인 값은 반드시 존재할까? 그렇다. `ltb_reflect`가 바로 그 값을 준다. 앞에서 본
`ltb_reflect`의 타입에 따르면 모든 `x`, `y`에 대해 `ltb_reflect x y`의 타입이 정확히
`Reflect (x < y) (decide (x < y))`다. 이 값을 살펴보자. 다음 증명에서는 먼저 불리언에 `b`라는 이름을 붙이고 등식
`hb`를 남겨 둔 뒤, `H`를 경우별로 나눈다.
-/

theorem three_less_seven_1 : 3 < 7 := by
  have H := VFA.Perm.ltb_reflect 3 7
  generalize hb : decide (3 < 7) = b at H
  cases H with
  | isTrue p => exact p       -- `p : 3 < 7`
  | isFalse q => simp at hb   -- `hb : decide (3 < 7) = false`

/-!
이번에는 `cases`를 바로 적용한다. `decide (3 < 7)`이 `true`로 계산되어 `false`와 일치하지 않으므로 `isFalse`인 경우가
자동으로 제거된다.
-/

theorem three_less_seven_2 : 3 < 7 := by
  cases VFA.Perm.ltb_reflect 3 7 with
  | isTrue p => exact p

/-!
귀납적 자료형 `Reflect`는 결정 절차(`α`에서 `Bool`로 가는 함수)와 술어(`α`에서 `Prop`으로 가는 함수)를 연결한다.
덕분에 함수형 프로그램을 검증할 때 `ltb_reflect a b`를 경우별로 나누면 프로그램의 `decide (a < b)`와 증명의 `a < b`가
연결된다. 평소에 Lean에서는 `split`과 `by_cases h : a < b` 전술이 이 일을 해 준다. 조건에 따라 경우를 나누고 각
경우에 가설을 추가하는 전술이다.
-/

/-!
## `SumBool`로 결정 절차 표현하기

불리언을 빼고 증거만 남기는 방식으로 결정 절차를 표현할 수도 있다.

`Q`가 명제, 즉 `Q : Prop`이라고 하자. `Q` 또는 `¬ Q`의 증명을 계산하는 알고리즘이 있으면 `Q`는 결정 가능하다고 한다.
더 일반적으로 `P`가 어떤 타입 `T`에서 `Prop`으로 가는 술어라면, 모든 `x : T`에 대해 `P x`가 결정 가능할 때 `P`가 결정
가능하다고 한다.

이 개념을 귀납적 자료형으로 표현하자. Lean 라이브러리에는 뒤에서 볼 `Decidable`이 이미 있지만, 원리를 살펴보기 위해
먼저 직접 만들어 본다.
-/

inductive SumBool (a b : Prop) where
  | left : a → SumBool a b
  | right : b → SumBool a b

/-!
논리합 `a ∨ b`는 명제지만 `SumBool a b`는 데이터의 타입이다(`Type`에 속한다). 그래서 프로그램이 값을 보고 어느 생성자로
만들었는지 알 수 있다. 두 명제에 `SumBool`을 적용해 보자.
-/

abbrev t1 := SumBool (3 < 7) (3 > 2)

theorem less37 : 3 < 7 := by decide

theorem greater23 : 3 > 2 := by decide

def v1a : t1 := .left less37

def v1b : t1 := .right greater23

/-!
`SumBool (3 < 7) (3 > 2)` 타입의 값은 다음 둘 중 하나다.

  - `3 < 7`의 증명에 `.left`를 적용한 값
  - `3 > 2`의 증명에 `.right`를 적용한 값

이번에는 다음 경우를 보자.
-/

abbrev t2 := SumBool (3 < 7) (2 > 3)

def v2a : t2 := .left less37

/-!
`SumBool (3 < 7) (2 > 3)` 타입의 값도 다음 둘 중 하나다.

  - `3 < 7`의 증명에 `.left`를 적용한 값
  - `2 > 3`의 증명에 `.right`를 적용한 값

하지만 `2 > 3`의 증명은 없으므로 실제로 존재하는 값은 `v2a`처럼 `.left`로 만든 값뿐이다. 그래도 문제없다.

`SumBool`에는 이 파일 안에서만 쓸 중위 표기를 붙일 수 있다.
-/

local infixr:30 " ⊕ₚ " => SumBool
#check (3 < 7) ⊕ₚ (3 > 2)

/-!
`SumBool`의 두 인자로 어떤 명제와 그 부정을 쓰는 경우가 많다. 예를 들어 다음 식을 보자.
-/

abbrev t4 := ∀ a b : Nat, SumBool (a < b) (¬ a < b)

/-!
위 식은 임의의 자연수 `a`, `b`에 대해 `a < b` 또는 `¬ a < b`라는 뜻이다. 이 식은 그보다 더 많은 정보를 준다.
`SumBool`에는 두 생성자 `left`, `right`가 있으므로 `SumBool (3 < 7) (¬ 3 < 7)`의 값에 패턴 매칭하면 어느 쪽이 참인지
구성적으로 알 수 있다.
-/

def v3 : SumBool (3 < 7) (¬ 3 < 7) := .left less37

def is_3_less_7 : Bool := match v3 with
  | .left _ => true
  | .right _ => false

#eval is_3_less_7
-- ==> true

#print t4

/-!
`t4` 타입의 값이 있다면 자연수의 작다 관계를 판정하는 결정 절차가 된다. 임의의 자연수 `a`, `b`에 적용하면 `a < b`를
증명할 수 있는 경우 `.left ...`, `¬ a < b`를 증명할 수 있는 경우 `.right ...`를 얻는다.

이제 이런 결정 절차를 구현하자. `a`가 `b`보다 작은지 불리언으로 계산하는 `decide (a < b)`를 이용하면 된다. 이 불리언을
명제 `a < b`와 연결하는 함수 `ltb_reflect`는 이미 있다.

한 가지 걸림돌이 있다. `ltb_reflect a b`를 `cases`로 바로 나누면 실패한다.

```
Dependent elimination failed: Failed to solve equation
  a.succ.ble b = true
```

`ltb_reflect a b`의 타입에는 불리언 `decide (a < b)`가 나오는데, `a`와 `b`를 모르면 이 식이 `true`인지 `false`인지 Lean이
알 수 없기 때문이다. 해결책은 늘 그렇듯 일반화다. 아래 보조 함수는 임의의 명제 `p`와 임의의 불리언 `b`를 받으므로 한
경우에는 `b`가 `true`, 다른 경우에는 `false`가 될 수 있다. 첫 번째 함수는 패턴 매칭으로 작성했다.
-/

private def sumOfReflect {p : Prop} {b : Bool} : VFA.Perm.Reflect p b → SumBool p (¬ p)
  | .isTrue hp => .left hp
  | .isFalse hn => .right hn

/-!
전술로 정의해도 같은 결과를 얻는다.
-/

private def sumOfReflectByCases {p : Prop} {b : Bool} (w : VFA.Perm.Reflect p b) :
    SumBool p (¬ p) := by
  cases w with
  | isTrue hp => exact .left hp
  | isFalse hn => exact .right hn

/-!
이제 각 보조 함수로 결정 절차를 어렵지 않게 정의할 수 있다.
-/

def lt_dec_sum (a b : Nat) : SumBool (a < b) (¬ a < b) :=
  sumOfReflect (VFA.Perm.ltb_reflect a b)

def lt_dec' (a b : Nat) : SumBool (a < b) (¬ a < b) :=
  sumOfReflectByCases (VFA.Perm.ltb_reflect a b)

#print lt_dec_sum
#print lt_dec'

/-!
두 정의는 같은 결과를 낸다. 이번에도 임의의 `b`에 대한 일반적인 명제를 거쳐 증명한다.
-/

theorem lt_dec_equivalent (a b : Nat) : lt_dec_sum a b = lt_dec' a b := by
  have same {p : Prop} {b : Bool} (w : VFA.Perm.Reflect p b) :
      sumOfReflect w = sumOfReflectByCases w := by cases w <;> rfl
  exact same (VFA.Perm.ltb_reflect a b)

/-!
여기서 정의한 결정 절차는 증명 안에서 잘 계산되지 않는다는 점에서 Lean 라이브러리의 것만 못하다. 이유는 아래에서
살펴본다.
-/

/-!
### Lean 라이브러리의 `Decidable`

이 용도로 Lean이 제공하는 타입은 `Decidable p`다. 우리가 만든 것과 나란히 놓고 보자.
-/

#print SumBool

#print Decidable
/- ==>
class Decidable (p : Prop) : Type
number of parameters: 1
fields:
  Decidable.decide : Bool
  Decidable.reflects_decide : (decide p).Reflects p
constructor:
  Decidable.intro {p : Prop} (decide : Bool) (reflects_decide : decide.Reflects p) : Decidable p
-/

/-!
즉 `Decidable p` 타입의 값은 불리언과, 그 불리언이 `p`를 반영한다는 증명을 함께 담는다. 불리언이 `true`이면 `p`가,
`false`이면 `¬ p`가 성립한다는 증명이다. `Reflect p b`에 담긴 정보에 불리언까지 넣은 셈이다. 한편
`SumBool p (¬ p)`처럼 쓸 수도 있다. 라이브러리가 `isTrue h`(`h : p`)와 `isFalse h`(`h : ¬ p`)를 제공하며, 값을 만들 때도
`match`의 패턴으로도 쓸 수 있기 때문이다.
-/

#check @isTrue
-- ==> @isTrue : {p : Prop} → p → Decidable p

#check @isFalse
-- ==> @isFalse : {p : Prop} → ¬p → Decidable p

def reflectToDecidable {p : Prop} {b : Bool} : VFA.Perm.Reflect p b → Decidable p
  | .isTrue h => isTrue h
  | .isFalse h => isFalse h

def sumBoolToDecidable {p : Prop} : SumBool p (¬ p) → Decidable p
  | .left h => isTrue h
  | .right h => isFalse h

/-!
차이가 하나 더 있다. `Decidable`은 타입 클래스이므로 Lean이 결정 절차를 스스로 찾는다. `if a < b then x else y`의
조건은 명제다. 이 식은 `ite (a < b) x y`를 뜻하고, 여기에는 `Decidable (a < b)` 타입의 보이지 않는 인자가 있어서 인스턴스
탐색이 채워 준다. `if h : a < b then x else y`(`dite`) 형태를 쓰면 각 가지에서 증거 `h : a < b` 또는 `h : ¬ a < b`도
사용할 수 있다. `decide p`는 `p`의 인스턴스에 들어 있는 불리언이다.

`<`와 `≤`에 대한 라이브러리의 결정 절차는 `inferInstance`로 얻을 수 있다.
-/

def lt_dec (a b : Nat) : Decidable (a < b) := inferInstance

def le_dec (a b : Nat) : Decidable (a ≤ b) := inferInstance

/-!
이제 `le_dec`를 직접 사용해 삽입 정렬을 구현하자. 어떤 결정 절차를 쓰는지 드러나도록 `@ite`로 쓰고 인스턴스를 명시적으로
넘긴다. `if x ≤ h then ... else ...`라고 쓰면 Lean이 같은 결정 절차를 알아서 고른다.
-/

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | h :: t => @ite _ (x ≤ h) (le_dec x h) (x :: h :: t) (h :: insert x t)

def sort : List Nat → List Nat
  | [] => []
  | h :: t => insert h (sort t)

abbrev Sorted := VFA.Sort.Sorted

/-!
#### 연습문제: 별 2개, 표준 (insert_sorted_le_dec)

증거 `Sorted l`에 대한 귀납법으로 시작한다. 원소가 하나인 리스트의 경우 `unfold insert`에 이어 `split`을 쓰면 다음 두
목표가 남는다.

```
case one.isTrue
h✝ : a ≤ x
⊢ Sorted [a, x]

case one.isFalse
h✝ : ¬a ≤ x
⊢ Sorted (x :: insert a [])
```

가설을 살펴보자. `split`이 `ite`를 결정하는 `Decidable` 값을 살펴보고 자동으로 추가한 것이다. 경우의 이름도 두 생성자의
이름을 따른다. 이제 `Sort`에서와 같은 방식으로 증명을 이어가면 된다.
-/

theorem insert_sorted (a : Nat) (l : List Nat) : Sorted l → Sorted (insert a l) := by sorry

/-!
## 결정 가능성과 계산 가능성

아직 《Software Foundations》 1권의 `ProofObjects`를 공부하지 않았다면 나머지 내용을 읽기 전에 그 장을 살펴보면 좋다.

술어 `P : T → Prop`에 대해 계산 가능한 함수 `f : T → Bool`이 존재하고 모든 `x : T`에서 `f x = true ↔ P x`이면 `P`는 결정
가능하다. 결정 불가능한 술어의 두 번째이자 가장 유명한 예는 튜링의 정지 문제(1936년)다. 이때 `T`는 튜링 기계의 기술을
담은 타입이고, `P x`는 튜링 기계 `x`가 정지한다는 명제다. 첫 번째 예는 그보다 6개월 앞서 처치가 발표한 것으로,
람다식이 정규형을 갖는지 판정하는 문제다. 1936~37년 박사 과정 첫해에 튜링은 학위 논문에 착수하기 전 두 문제가 동치임을
증명했다.

고전 논리에는 원리 `∀ P, P ∨ ¬ P`가 있다. 공리를 쓰지 않는 Lean의 순수한 타입 이론에서는 이를 증명할 수 없지만 그 부정도
증명할 수 없다. Lean에서는 이 원리를 정리 `Classical.em`으로 쓸 수 있다. 선택 공리를 비롯한 라이브러리의 표준 공리에서
유도한 정리다.
-/

#check @Classical.em
-- ==> Classical.em : ∀ (p : Prop), p ∨ ¬p

#print axioms Classical.em
-- ==> 'Classical.em' depends on axioms: [propext, Classical.choice, Quot.sound]

/-!
하지만 `P ∨ ¬ P`는 `Decidable P`나 `SumBool P (¬ P)`보다 약하다. `Decidable P`의 값에서는 실제로 `isTrue (h : P)`나
`isFalse (h : ¬ P)`를 계산할 수 있지만 `P ∨ ¬ P`로는 `P`가 참인지 계산할 수 없다. 증명 안에서 `cases`로 경우를 나누는
것과 값의 계산에 사용하는 것은 다르다.

대개는 `Classical.em`까지 동원할 필요가 없다. 개별 술어에는 `P ∨ ¬ P`를 증명하는 구체적인 방법이 있기 때문이다. 예컨대
자연수의 작다 관계는 결정 가능하고, `lt_dec`가 있다는 것이 그 증거다. 결정 절차가 있으면 공리 없이도 논리합을 얻는다.
-/

#check @Decidable.em
-- ==> Decidable.em : ∀ (p : Prop) [Decidable p], p ∨ ¬p

#print axioms Decidable.em
-- ==> 'Decidable.em' does not depend on any axioms

/-!
이 책의 관심사는 알고리즘이다. 정리 `P ∨ ¬ P`만으로는 `P`가 참인지 판정하는 알고리즘을 얻을 수 없다. 반면 앞의
`insert`에서 본 것처럼 결정 절차는 `x ≤ h` 또는 `¬ x ≤ h`라는 정리이면서 `x ≤ h`인지 계산하는 함수이기도 하다. 고전
논리의 논리합으로 계산하려 하면 어떻게 되는지 직접 보자.
-/

theorem lt_dec_axiom_1 (i j : Nat) : i < j ∨ ¬ i < j := Classical.em _

/-!
이 사실로 계산할 수 있을까? 다음을 실행해 보자.

```
def max (i j : Nat) : Nat :=
  if lt_dec_axiom_1 i j then j else i
```

이 정의는 동작하지 않는다. `if`의 조건은 `Decidable` 인스턴스가 있는 명제여야 하는데 `lt_dec_axiom_1 i j`는 명제가
아니라 증명이다. `if` 대신 이 증명에 `match`를 써도 소용없다.

```
def max (i j : Nat) : Nat :=
  match lt_dec_axiom_1 i j with
  | .inl _ => j
  | .inr _ => i
```

Lean은 ``recursor `Or.casesOn` can only eliminate into `Prop` ``이라고 답한다. 논리합의 증명은 다른 명제를 증명할 때만
분해할 수 있고, 수를 고르는 데에는 쓸 수 없다는 뜻이다. Lean에서는 한 명제의 증명이 모두 서로 같으므로 프로그램의 결과가
어떤 증명을 받았는지에 따라 달라져서는 안 된다.

다른 종류의 가정을 써 보자. 결정 절차가 있다는 것만 알고 어떻게 동작하는지는 모른다고 하자. `opaque` 키워드는 바로 그런
상수를 선언한다. Lean은 주어진 값을 검사한 뒤 모든 증명에서 그 값을 감춘다.
-/

opaque lt_dec_axiom_2 (i j : Nat) : Decidable (i < j) := inferInstance

def max_with_axiom (i j : Nat) := @ite Nat (i < j) (lt_dec_axiom_2 i j) j i

/-!
이번에는 타입 검사를 통과한다. `lt_dec_axiom_2 i j`의 타입은 데이터의 타입인 `Decidable (i < j)`다.

증명 안에서 `lt_dec_axiom_2`는 같은 타입의 공리와 똑같이 동작한다. 차이는 두 가지다. 첫째, `opaque`는 논리에 새 가정을
더하지 않는다. 둘째, 컴파일러는 감춰진 값을 여전히 알고 있으므로 `#eval`은 동작한다. `lt_dec_axiom_2`를 `axiom`으로
선언했다면 실행할 것이 없으므로, `max_with_axiom`에 `noncomputable`을 붙이지 않는 한 Lean이 정의를 거부한다.

이제 이 함수를 사용해 보자. `#reduce` 명령은 증명에서 쓰는 논리의 규칙으로 식을 계산한다.
-/

#eval max_with_axiom 3 7
-- ==> 7

#reduce max_with_axiom 3 7
/- ==>
Bool.rec (motive := fun x => x.Reflects (3 < 7) → Nat) (fun x => 3) (fun x => 7) (lt_dec_axiom_2 3 7).1 ⋯
-/

/-!
`#reduce`를 실행해도 계산이 거의 진행되지 않았다. `lt_dec_axiom_2 3 7` 안의 불리언에서 막혀 있다. 같은 이유로 다음
증명에서 `rfl`은 실패하고 `unfold lt_dec_axiom_2`도 실패한다. 그래도 등식을 증명할 수는 있다. 결정 절차가 내놓을 수 있는
두 답을 모두 살펴보고 잘못된 쪽을 반박하면 된다.
-/

theorem prove_with_max_axiom : max_with_axiom 3 7 = 7 := by
  unfold max_with_axiom
  fail_if_success rfl
  fail_if_success unfold lt_dec_axiom_2
  cases lt_dec_axiom_2 3 7 with
  | isTrue h => rfl
  | isFalse h => exact False.elim (h (by decide))

/-!
이 증명이 가능한 것은 결정 절차가 답을 마음대로 고를 수 없기 때문이다. `Decidable p` 타입의 두 값은 언제나 같다. `if`에
관한 보조정리와 이를 쓰는 `simp`가 어떤 결정 절차를 쓰든 적용되는 이유도 여기에 있다.
-/

example (i j : Nat) : lt_dec_axiom_2 i j = lt_dec i j := Subsingleton.elim _ _

example : max_with_axiom 3 7 = 7 := by simp [max_with_axiom]

/-!
Lean에 공리를 추가할 때는 주의해야 한다. 기존 체계와 모순되는 공리를 추가하면 `False`를 증명할 수 있고, 그러면 어떤
명제든 증명할 수 있다. 그런 증명에는 의미가 없다.

위의 두 사실 `lt_dec_axiom_1`과 `lt_dec_axiom_2`는 안전하다. 첫 번째는 정리이고 두 번째에는 실제 정의가 있다. 하지만
증명 안의 계산에는 도움이 되지 않으므로 여기서는 쓸모가 없다.
-/

/-!
## 결정 절차가 막히는 경우

`prove_with_max_axiom`은 증명할 수 있었지만 계산만으로는 증명할 수 없었다. 이번에는 정의를 끝까지 펼칠 수 있는 `lt_dec`를
써 보자.
-/

example : @ite Nat (3 < 7) (lt_dec 3 7) 7 3 = 7 := rfl

theorem compute_with_StdLib_lt_dec : (if 3 < 7 then 7 else 3) = 7 := rfl

/-!
우리가 만든 `lt_dec_sum`은 어떨까? `opaque` 상수를 쓰지 않았고 실행도 문제없이 된다.
-/

#eval match lt_dec_sum 3 7 with
  | .left _ => 7
  | .right _ => 3
-- ==> 7

/-!
그런데도 이 식이 `7`과 같다는 것을 `rfl`로 증명할 수 없다. 원인은 `ltb_reflect`의 바탕이 되는 `Perm` 장의
`reflect_decide`에 있다. 이 정의는 결과의 타입을 고쳐 쓰는 `simpa` 전술로 만들었다. 이런 고쳐 쓰기를 하면 등식의
증명을 따라가는 형 변환이 남는데, 증명은 계산되지 않으므로 평가가 거기서 멈춘다. 그래도 경우를 나누어 추론할 수는 있다.
-/

example : (match lt_dec_sum 3 7 with | .left _ => 7 | .right _ => 3) = 7 := by
  cases lt_dec_sum 3 7 with
  | left _ => rfl
  | right h => exact absurd less37 h

/-!
`Decidable` 인스턴스를 정의할 때도 같은 함정이 기다린다. 이미 결정 가능하다고 알려진 명제로 목표를 고쳐 쓰고 싶어지기
쉽다.
-/

def lt_dec_rw (i j : Nat) : Decidable (i < j) := by
  rw [← Nat.not_le]
  infer_instance

/-!
컴파일러는 형 변환을 지우므로 `#eval`은 올바른 답을 낸다. 하지만 `rfl`과 `decide`는 막힌다. `decide`의 메시지는 원인까지
짚어 준다. `▸`(Eq.rec)에서 환원이 막혔으며, `Decidable` 인스턴스 가운데 하나가 `rw`나 `simp` 같은 전술로 정의된 듯하다는
내용이다.
-/

#eval lt_dec_rw 3 7
-- ==> isTrue _

example : @ite Nat (3 < 7) (lt_dec_rw 3 7) 7 3 = 7 := by
  fail_if_success rfl
  fail_if_success decide
  simp

/-!
해결책은 증명을 증명의 자리에만 두고 프로그램과 데이터 사이에 끼어들지 않게 하는 것이다. 라이브러리 함수
`decidable_of_iff`는 바로 이런 방식으로 동치인 명제의 결정 절차를 옮겨 온다. 동치는 증거를 만드는 데만 쓰고 불리언은
그대로 가져온다.
-/

def lt_dec_iff (i j : Nat) : Decidable (i < j) := decidable_of_iff (¬ j ≤ i) Nat.not_le

example : @ite Nat (3 < 7) (lt_dec_iff 3 7) 7 3 = 7 := rfl

/-!
막히는 경우를 세 가지 더 알아 두면 좋다.

  - `@[irreducible]`로 표시한 정의는 `rfl`이나 `decide`가 펼치지 않는다. 다만 `unfold`로는 펼칠 수 있다. `Merge` 장의
    `merge`에서 보았듯 정초 재귀로 정의한 함수는 기본적으로 이렇게 표시된다.
  - `Classical.propDecidable`은 선택 공리를 써서 모든 명제를 결정 가능하게 만든다. 정의를 서술할 때는 편리하지만 그 뒤에
    알고리즘이 없으므로, 이를 사용하는 정의에는 `noncomputable`을 붙여야 한다.
  - `theorem`은 데이터를 계산하기 위해 펼쳐지지 않는다. `Decidable p`는 명제가 아니므로 Lean은 이 타입의 값을
    `theorem`으로 선언하는 것 자체를 받아들이지 않는다. 결정 절차는 `def`나 `instance`로 정의해야 한다.
-/

@[irreducible] def lt_dec_irreducible (i j : Nat) : Decidable (i < j) := inferInstance

example : @ite Nat (3 < 7) (lt_dec_irreducible 3 7) 7 3 = 7 := by
  fail_if_success rfl
  fail_if_success decide
  unfold lt_dec_irreducible
  rfl

noncomputable def max_classical (i j : Nat) : Nat :=
  @ite Nat (i < j) (Classical.propDecidable _) j i

example : max_classical 3 7 = 7 := by
  fail_if_success rfl
  fail_if_success decide
  simp [max_classical]

/-!
## 결정 절차 찾아보기

Lean 라이브러리에는 결정 가능성 인스턴스가 많다. `#synth` 명령으로 주어진 명제에 Lean이 어떤 인스턴스를 쓰는지 물어볼 수
있다. `∀`를 쓰면 술어 전체에 대해 물어보게 된다.
-/

#synth Decidable (3 < 7)
-- ==> Nat.decLt 3 7

#synth ∀ n m : Nat, Decidable (n ≤ m)
-- ==> Nat.decLe

#synth ∀ n m : Int, Decidable (n < m)
-- ==> Int.decLt

#synth Decidable ([1, 2] = [2, 1])

#synth ∀ (a : Nat) (l : List Nat), Decidable (a ∈ l)
-- ==> fun a l => List.instDecidableMemOfLawfulBEq a l

/-!
모든 물음에 답이 있는 것은 아니다. 예를 들어 `#synth DecidableEq (Nat → Nat)`은 실패한다. 자연수에서 정의된 두 함수는
어떤 인자에서든 달라질 수 있고, 모든 인자를 확인하는 알고리즘은 없다.

리스트의 등식에 대한 인스턴스를 살펴보자. `DecidableEq α`는 `(a b : α) → Decidable (a = b)`의 줄임말이다. 원소 타입
`α`에서 두 값이 같은지 결정할 수 있으면 이 인스턴스는 `List α`에서도 두 값이 같은지 결정해 준다.
-/

#check @instDecidableEqList
-- ==> @instDecidableEqList : {α : Type u_1} → [DecidableEq α] → DecidableEq (List α)

/-!
인스턴스 탐색은 이것을 `Nat`의 인스턴스와 조합한다. 직접 실행해 보자.
-/

def list_nat_eq_dec (al bl : List Nat) : Decidable (al = bl) := inferInstance

#eval @decide _ (list_nat_eq_dec [1, 3, 4] [1, 4, 3])
-- ==> false

#eval @decide _ (list_nat_eq_dec [1, 3, 4] [1, 3, 4])
-- ==> true

/-!
#### 연습문제: 별 2개, 표준 (list_nat_in)

리스트의 원소인지 판정하는 라이브러리의 결정 절차를 사용해 이 함수를 작성하자. 그런 다음 아래 테스트가 계산으로
증명되는지 확인한다.
-/

def list_nat_in (i : Nat) (al : List Nat) : Decidable (i ∈ al) := by sorry

example : @decide _ (list_nat_in 4 [3,1,4,1,5,9,2,6]) = true := by sorry

/-!
리스트의 등식과 원소 관계를 넘어, 이런 인스턴스들로 여러 결정 절차를 조합하는 계산 체계 전체를 만들 수 있다. 예를 들어
두 명제가 모두 결정 가능하면 논리곱도 결정 가능하다.
-/

#check @instDecidableAnd
-- ==> @instDecidableAnd : {p q : Prop} → [dp : Decidable p] → [dq : Decidable q] → Decidable (p ∧ q)

example : 4 ∈ [3, 1, 4] ∧ ¬ [1, 3, 4] = [1, 4, 3] := by decide

/-!
`decide` 전술이 바로 이 체계 위에서 동작한다. 목표에 맞는 인스턴스를 찾아 계산하고, 답이 `true`이면 이를 증명으로 바꾼다.
계산적 반영을 실제로 활용하는 예다.

그렇다면 우리 프로그램도 이런 방식으로 작성하는 것이 좋을까? 다음 절에서 살펴보자.
-/

/-!
## 두 방식의 장단점

결정 절차를 프로그래밍하는 두 가지 방법을 살펴봤다. 하나는 불리언 함수를 따로 두고 `Reflect`로 연결하는 방법이고, 다른
하나는 `SumBool`이나 Lean의 `Decidable`처럼 증거를 담은 타입을 사용하는 방법이다.

  - 증거를 담은 타입을 쓰면 두 가지를 정의한다. 하나는 `Nat`의 `<`처럼 `Prop`을 반환하는 연산자이고, 다른 하나는
    `lt_dec : (i j : Nat) → Decidable (i < j)`처럼 결정 가능성을 나타내는 ‘정리’다. 따옴표를 붙인 이유는 그 안에
    계산을 막는 것이 없다면 계산 가능한 함수이기도 하기 때문이다.
  - `Reflect`를 쓰면 세 가지를 정의한다. `Prop`을 반환하는 연산자, `fun i j => decide (i < j)`나 라이브러리의
    `Nat.blt`처럼 `Bool`을 반환하는 연산자, 그리고 둘을 연결하는 `ltb_reflect` 같은 정리다.

세 가지를 정의하는 쪽이 두 가지보다 손이 많이 갈 듯하지만 오히려 더 쉽고 효율적일 수 있다. `Bool`로 프로그래밍하면
함수의 구현 방식을 직접 제어하기 좋고, 의존 타입 때문에 정의가 복잡해지거나 계산이 막혀 문제가 생기는 경우도 줄어든다.

Lean에서는 두 방식이 만난다. `Decidable p`에는 불리언과, 그것을 `p`와 연결하는 증명이 함께 들어 있다. 그래서 알고리즘은
`Bool`로 작성하고 정확성을 증명한 뒤, 불리언 함수만큼 잘 계산되는 인스턴스를 얻을 수 있다.
-/

def lt_dec_bool (i j : Nat) : Decidable (i < j) :=
  decidable_of_iff (Nat.blt i j = true) (by rw [Nat.blt_eq])

example : @ite Nat (3 < 7) (lt_dec_bool 3 7) 7 3 = 7 := rfl

/-!
`Decidable`은 Lean 곳곳에서 쓰인다. 명제를 조건으로 하는 모든 `if`가 `Decidable`을 거치고 라이브러리의 지원도 충실하다.
그러니 증명을 곁들인 프로그램을 작성할 때 두 방식 가운데 어느 쪽을 고르든, 어떻게 동작하는지 알아 두면 좋다.
-/

end VFA.Decide
