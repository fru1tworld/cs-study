import SoftwareFoundation.«01_LF».ch01_Basics

/-!
# 다형성과 고차 함수
-/

namespace LF.Poly

open LF.Basics (even odd eqb leb)

/-!
## 다형성

이 장에서는 함수형 프로그래밍의 기본 개념을 더 살펴본다. 새로 배울 두 가지는 다형성, 즉 함수가 다루는
데이터의 타입을 추상화하는 방법과 고차 함수, 즉 함수를 데이터처럼 다루는 방법이다. 다형성부터 시작하자.
-/

/-!
### 다형 리스트

지난 장에서는 수만 담은 리스트를 다뤘다. 실제 프로그램에서는 불리언의 리스트, 리스트의 리스트처럼 다른
타입의 원소도 다룰 수 있어야 한다. 종류마다 새로운 귀납적 데이터 타입을 정의할 수도 있다. 예를 들면
다음과 같다.
-/

inductive BoolList where
  | nil
  | cons (b : Bool) (l : BoolList)

/-!
하지만 금방 일이 번거로워진다. 리스트를 다루는 함수(`length`, `app`, `rev` 등)와 그 성질(`rev_length`,
`app_assoc` 등)을 새 타입마다 다시 정의해야 하기 때문이다.

이런 반복을 피하려고 Lean은 다형적인 귀납적 타입 정의를 지원한다. 다음은 다형 리스트 타입이다. Lean 내장
`List`와 구분하려고 `MyList`라고 부른다.
-/

inductive MyList (α : Type) where
  | nil
  | cons (x : α) (l : MyList α)
  deriving Repr

/-!
지난 장의 `NatList` 정의와 거의 같다. `cons`가 받던 `Nat`을 임의의 타입 `α`로 바꾸고 첫 줄의 선언부에
`α`를 매개변수로 추가했다. 생성자의 타입에 있던 `NatList`도 `MyList α`로 바꿨다. 이제 `NatList` 대신
`MyList Nat`이라고 쓸 수 있다. Lean에서는 관례적으로 타입 변수에 그리스 문자를 쓴다. `α`는 `\a`로
입력한다.

그렇다면 `MyList` 자체는 무엇일까? `MyList`의 정의는 타입을 받아 귀납적 정의를 돌려주는 함수로 볼 수
있다. 간단히 말하면 `MyList`는 `Type`에서 `Type`으로 가는 함수다. 특정 타입 `α`에 대해 `MyList α`는
원소의 타입이 `α`인 리스트들을 귀납적으로 정의한 집합이다.
-/

#check (MyList : Type → Type)

/-!
`MyList` 정의의 `α`는 자동으로 생성자 `nil`과 `cons`의 매개변수가 된다. 이제 두 생성자도 다형적이다.
사용할 때는 원소의 타입이 어떻게든 정해져야 한다. 곧 보겠지만 보통은 Lean이 스스로 알아낸다. 여기서는
우선 생성자 앞에 `@`를 붙이자. 모든 인수를 직접 주겠다는 뜻이다. 예를 들어 `@MyList.nil Nat`은 `Nat`을
원소 타입으로 하는 빈 리스트다.
-/

#check (@MyList.nil Nat : MyList Nat)

/-!
마찬가지로 `@MyList.cons Nat`은 `MyList Nat` 타입의 리스트에 `Nat` 타입의 원소 하나를 추가한다. 자연수
3만 담은 리스트를 만드는 예를 보자.
-/

#check (@MyList.cons Nat 3 (@MyList.nil Nat) : MyList Nat)

/-!
`nil`의 타입은 무엇일까? 정의에서 `MyList α`라는 타입을 읽어 낼 수 있지만 이것만으로는 `MyList`의
매개변수 `α`가 어디서 오는지 알 수 없다. `Type → MyList α` 역시 `α`가 무엇인지 설명하지 못한다. 인수에
이름이 있어서 결과 타입에서 그 이름을 가리킬 수 있는 함수 타입이 필요하다. Lean에서는
`(α : Type) → MyList α`라고 쓰며, 이런 타입을 의존 함수 타입이라고 한다. `∀ α : Type, MyList α`라고
써도 같은 뜻이다. 관례상 `∀`는 결과가 명제일 때 쓴다.
-/

#check (@MyList.nil : (α : Type) → MyList α)
#check (@MyList.nil : ∀ α : Type, MyList α)

/-!
마찬가지로 정의에 적힌 `cons`의 타입은 `α → MyList α → MyList α`처럼 보이지만, `α`가 매개변수임을
드러내면 `(α : Type) → α → MyList α → MyList α`이다.
-/

#check (@MyList.cons : (α : Type) → α → MyList α → MyList α)

/-!
타입을 제시하지 않고 물어보면 Lean은 `α : Type`을 중괄호로 감싸서 출력한다. 보통은 생략하는 인수라는
표시다. 아래의 암시적 인수 절에서 설명한다.
-/

#check @MyList.nil
-- ==> @MyList.nil : {α : Type} → MyList α

/-!
리스트 생성자를 쓸 때마다 타입 인수를 적으면 번거롭다. 2와 1을 담은 다음 리스트만 봐도 그렇다. 잠시 뒤
이 부담을 줄이는 방법을 살펴본다.
-/

#check (@MyList.cons Nat 2 (@MyList.cons Nat 1 (@MyList.nil Nat)) : MyList Nat)

/-!
#### `Type`과 우주 수준

질문이 하나 더 있다. `Nat`이 `Type` 타입의 값이라면 `Type`의 타입은 무엇일까? `Type` 자신일 수는 없다.
그러면 논리에 모순이 생기기 때문이다. 대신 Lean에는 우주(universe)가 끝없이 늘어서 있다. `Nat : Type`,
`Type : Type 1`, `Type 1 : Type 2`와 같은 식이다. 그냥 `Type`은 `Type 0`의 줄임말이다.
-/

#check Nat
-- ==> Nat : Type

#check Type
-- ==> Type : Type 1

/-!
앞에서 `α : Type`이라고 선언했으므로 `MyList`는 가장 낮은 우주에 속한 타입만 받는다. Lean 내장 `List`는
더 일반적이다. 임의의 수준을 나타내는 `u`를 써서 `α : Type u`로 선언되어 있다. 이런 수준 변수가 있는
정의를 우주 다형적이라고 하며, 어느 수준에서든 쓸 수 있다.
-/

#check List
-- ==> List.{u} (α : Type u) : Type u

#check (List Type : Type 1)

-- `MyList Type`은 받아들여지지 않는다.
#check_failure (MyList Type)

/-!
`#check_failure` 명령은 뒤에 오는 식의 타입 검사가 실패할 때만 성공한다. 해당 오류 메시지를 출력하고
파일의 나머지 부분을 계속 처리한다.

이 책에서 리스트에 담는 원소는 늘 평범한 데이터이므로, 정의를 단순하게 유지하려고 `Type`이라고만 쓴다.
-/

/-!
#### 다형 함수

앞에서 작성한 리스트 처리 함수도 이제 다형 함수로 다시 만들 수 있다. `repeat`를 예로 들어 보자. `repeat`는
Lean의 예약어이므로 이름에 번호를 붙인다. 연습용 정의를 최종 정의와 구분하려고 이름 공간에 넣었다.
-/

namespace ExplicitTypes

def repeat1 (α : Type) (x : α) (count : Nat) : MyList α :=
  match count with
  | 0 => @MyList.nil α
  | count' + 1 => @MyList.cons α x (repeat1 α x count')

/-!
`nil`, `cons`와 마찬가지로 `repeat1`에도 먼저 타입을 주고 이어서 그 타입의 원소와 수 하나를 준다.
-/

example : repeat1 Nat 4 2 = @MyList.cons Nat 4 (@MyList.cons Nat 4 (@MyList.nil Nat)) := rfl

/-!
`repeat1`로 다른 종류의 리스트를 만들려면 원하는 원소 타입을 타입 매개변수에 넣으면 된다.
-/

example : repeat1 Bool false 1 = @MyList.cons Bool false (@MyList.nil Bool) := rfl

end ExplicitTypes

/-!
#### 연습문제: 별 2개, 표준, 선택 (mumble_grumble)

다음 두 귀납적 타입 정의를 살펴보자.
-/

namespace MumbleGrumble

inductive Mumble where
  | a
  | b (x : Mumble) (y : Nat)
  | c

inductive Grumble (X : Type) where
  | d (m : Mumble)
  | e (x : X)

/-!
다음 중 어떤 식이 적당한 타입 `X`에 대해 `Grumble X`의 올바른 원소가 되는가? 각 줄에 YES 또는 NO를 적은 뒤
`#check` 앞의 `--`를 지워 Lean의 답과 비교한다. 타입이 올바른 식이라도 `Grumble`이 아닐 수 있으니 출력된 타입도
확인한다. `(X := Bool)`은 타입 인수 `X`를 이름으로 지정하는 표기다.
답에 `?m`이 보이면 Lean이 아직 정하지 못한 타입이라는 뜻이다.
-/

-- #check (Grumble.d (Mumble.b Mumble.a 5))
-- #check (Grumble.d (X := Mumble) (Mumble.b Mumble.a 5))
-- #check (Grumble.d (X := Bool) (Mumble.b Mumble.a 5))
-- #check (Grumble.e (X := Bool) true)
-- #check (Grumble.e (X := Mumble) (Mumble.b Mumble.c 0))
-- #check (Grumble.e (X := Bool) (Mumble.b Mumble.c 0))
-- #check Mumble.c

-- 여기에 작성한다.

end MumbleGrumble

/-!
#### 타입 표기 추론

`repeat`의 정의를 다시 적어 보자. 이번에는 `α`의 타입을 적지 않는다. Lean이 이 정의를 받아들일까?
-/

namespace ExplicitTypes

def repeat2 α (x : α) (count : Nat) : MyList α :=
  match count with
  | 0 => @MyList.nil α
  | count' + 1 => @MyList.cons α x (repeat2 α x count')

/-!
그렇다. Lean이 `repeat2`에 어떤 타입을 부여했는지 보자.
-/

#check (repeat1 : (α : Type) → α → Nat → MyList α)
#check (repeat2 : (α : Type) → α → Nat → MyList α)

/-!
`repeat1`과 타입이 정확히 같다. Lean은 `α`가 어디에 쓰였는지 보고 타입 추론으로 그 타입을 알아냈다.
`MyList`의 인수로 쓰인 `α`는 `Type`이어야 한다.

그렇다면 `x`와 `count`의 타입까지 생략할 수 있을까? 결과 타입을 적은 `def`에서는 안 된다. Lean은 본문을
보기 전에 선언부의 타입을 먼저 확정하므로, 본문에서 `x`와 `count`를 어떻게 쓰는지는 도움이 되지 않는다.
생략하면 ``Failed to infer type of binder `count` ``라는 오류가 난다. 반면 익명 함수에는 따로 분리된
선언부가 없어서 모든 인수의 타입을 쓰임새로부터 알아낼 수 있다. 다음 예에서 `α`는 `repeat1`의 첫 인수이므로
`Type`이고, `x`는 둘째 인수이므로 `α`이며, `count`는 셋째 인수이므로 `Nat`이다.
-/

#check fun α x count => repeat1 α x count
-- ==> fun α x count => repeat1 α x count : (α : Type) → α → Nat → MyList α

/-!
덕분에 모든 곳에 타입을 명시하지 않아도 된다. 다만 타입을 적어 두면 정의를 읽는 사람에게 정보가 되고,
의도한 타입과 일치하는지 점검할 수도 있으므로 이 책에서는 앞으로도 자주 명시한다.
-/

/-!
#### 타입 인수 추론

다형 함수를 쓰려면 보통 인수와 함께 타입도 하나 이상 넘겨야 한다. 예를 들어 위 `repeat1`의 본문에서 재귀
호출을 할 때 타입 `α`도 넘겨야 한다. 하지만 둘째 인수가 `α`의 원소라면 첫 인수는 당연히 `α`다. 굳이 다시
적어야 할까?

Lean에서는 타입 인수 자리에 구멍 `_`을 써서 중복을 피할 수 있다. “여기에 무엇이 들어갈지 알아내 달라”는
뜻이다. 정확히 말해 Lean은 `_`를 만나면 함수의 타입, 다른 인수들의 타입, 함수를 적용한 자리에 문맥이
요구하는 타입을 모아 통일(unification)한다. 그 결과로 `_`를 채울 구체적인 타입을 알아낸다.

타입 표기를 추론하는 방식과 비슷하게 들릴 것이다. 실제로 두 절차는 같은 원리를 쓴다. 다음처럼 함수의 인수
타입을 통째로 생략할 수도 있고,

```
def repeat2 α (x : α) (count : Nat) : MyList α :=
```

다음처럼 타입 자리에 구멍을 써도 된다.

```
def repeat2 (α : _) (x : α) (count : Nat) : MyList α :=
```

두 방법 모두 빠진 정보를 추론하도록 Lean에 맡긴다.

구멍을 사용하면 `repeat`를 다음처럼 쓸 수 있다.
-/

def repeat3 (α : Type) (x : α) (count : Nat) : MyList α :=
  match count with
  | 0 => @MyList.nil _
  | count' + 1 => @MyList.cons _ x (repeat3 _ x count')

end ExplicitTypes

/-!
이번에는 `α` 대신 `_`를 적어도 별 차이가 없다. 하지만 입력할 양이나 가독성이 크게 달라지는 경우도 많다. 수
`1`, `2`, `3`을 담은 리스트를 적는다고 하자. 다음처럼 적는 대신,
-/

example : MyList Nat :=
  @MyList.cons Nat 1 (@MyList.cons Nat 2 (@MyList.cons Nat 3 (@MyList.nil Nat)))

/-!
구멍을 써서 이렇게 적을 수 있다.
-/

example : MyList Nat :=
  @MyList.cons _ 1 (@MyList.cons _ 2 (@MyList.cons _ 3 (@MyList.nil _)))

/-!
#### 암시적 인수

한 걸음 더 나아가 특정 함수의 타입 인수를 항상 추론하도록 Lean에 알려 주면 대부분 `_`조차 쓸 필요가 없다.
이런 인수를 암시적 인수라고 한다. 생성자에는 따로 할 일이 없다. Lean은 귀납적 타입의 매개변수를 모든
생성자에서 암시적 인수로 만든다. 지금까지 `@`를 붙여야 했던 이유가 이것이다. `@`를 떼면 타입 인수를
하나도 적지 않는다.
-/

example : MyList Nat := MyList.cons 1 (MyList.cons 2 (MyList.cons 3 MyList.nil))

/-!
그 자리에 올 타입이 `MyList`임을 알고 있으므로, 첫 장에서 본 맨 앞의 점을 쓰면 더 줄일 수 있다.
-/

example : MyList Nat := .cons 1 (.cons 2 (.cons 3 .nil))

/-!
함수에서는 정의할 때 매개변수를 소괄호 대신 중괄호로 감싸 암시적 인수로 선언한다. 예를 들어 다음과 같다.
-/

def MyList.repeat' {α : Type} (x : α) : Nat → MyList α
  | 0 => .nil
  | count + 1 => .cons x (MyList.repeat' x count)

example : MyList.repeat' 4 2 = .cons 4 (.cons 4 .nil) := rfl

/-!
`MyList.repeat'`를 재귀 호출할 때도 타입 인수를 줄 필요가 없다. 오히려 Lean이 이 자리에서 타입 인수를
받지 않으므로 명시하면 오류가 난다.

가능하면 이 방식을 쓴다. Lean 코드에서는 더 짧은 방식도 볼 수 있다. 선언부에 나온 `α` 같은 변수가 어디에도
선언되어 있지 않으면 Lean이 알아서 암시적 인수로 추가한다. 그래서 선언부를
`def MyList.repeat' (x : α) : Nat → MyList α`라고만 써도 된다. 이 장에서는 `{α : Type}`을 직접 적는다.

Lean이 귀납적 타입의 매개변수를 다루는 방식에 주목하자. 생성자에서는 암시적이지만 타입 자체에서는 명시적
인수로 남는다. 거의 언제나 이것이 우리가 원하는 바다. `inductive` 선언에 중괄호를 쓰면 타입 자체에서도
암시적이 된다. 다음과 같이 정의한 경우를 보자.
-/

inductive MyList' {α : Type} where
  | nil
  | cons (x : α) (l : MyList' (α := α))

#check @MyList'.cons
-- ==> @MyList'.cons : {α : Type} → α → MyList' → MyList'

/-!
타입 `MyList'` 자체에서 `α`를 암시적으로 선언했다. 그러면 수의 리스트인지 불리언의 리스트인지에 상관없이
`MyList' Nat`이나 `MyList' Bool`처럼 쓰지 못하고 그저 `MyList'`라고 적어야 한다. 여기까지 생략하는 것은
바람직하지 않다. 정의 안에서조차 어떤 리스트인지 밝히려고 `MyList' (α := α)`라고 써야 했다.
-/

/-!
#### 내장 `List` 위의 리스트 함수

이제 다형 리스트 위에 표준 리스트 함수 몇 개를 다시 구현해 보자. 여기부터는 Lean 내장 `List`를 쓴다. 정의는
`MyList`와 같은 모양이고 생성자는 `List.nil`과 `List.cons`다. 편리한 표기도 갖추고 있으며 패턴에서도 쓸 수
있다. 빈 리스트는 `[]`, `List.cons h t`는 `h :: t`, 원소를 나열한 리스트는 `[1, 2, 3]`으로 쓴다. 아래
함수들은 라이브러리에도 있지만, 모든 성질을 처음부터 증명해 보려고 직접 정의한다.
-/

def app {α : Type} : List α → List α → List α
  | [], l2 => l2
  | h :: t, l2 => h :: app t l2

def rev {α : Type} : List α → List α
  | [] => []
  | h :: t => app (rev t) [h]

def length {α : Type} : List α → Nat
  | [] => 0
  | _ :: t => length t + 1

example : rev [1, 2] = [2, 1] := rfl
example : rev [true] = [true] := rfl
example : length [1, 2, 3] = 3 := rfl

/-!
#### 타입 인수 명시하기

인수를 암시적으로 선언하면 간혹 Lean이 주변 정보만으로 타입 인수를 결정하지 못한다. 이럴 때는 이번만 인수를
명시하겠다고 알려 줘야 한다. 다음처럼 적었다고 하자.

```
def mynil := MyList.nil
```

여기서는 Lean이 `nil`에 어떤 타입 인수를 줄지 몰라 ``don't know how to synthesize implicit argument `α` ``라는
오류를 낸다. 타입을 명시해 주면 Lean이 `nil`의 적용을 처리할 때 참고할 정보가 늘어난다.
-/

example : MyList Nat := MyList.nil

/-!
또는 앞에서처럼 함수 이름 앞에 `@`를 붙여 `nil`의 암시적 인수 처리를 끌 수 있다. 그러면 원하는 타입에
`@MyList.nil`을 명시적으로 적용할 수 있다. 나머지는 암시적으로 둔 채 특정 암시적 인수 하나만 이름으로 줄 수도
있다.
-/

example := @MyList.nil Nat
example := MyList.nil (α := Nat)

/-!
여기서 `@` 없이 `MyList.nil Nat`이라고만 쓸 수는 없다. Lean은 이를 `@MyList.nil ?α Nat`으로 해석한다. `?α`는
암시적 인수 합성으로 채워야 할 미지의 타입이다. 그러고는 리스트는 `Nat`에 적용할 수 있는 함수가 아니라는
오류를 낸다.
-/

#check_failure (MyList.nil Nat)

/-!
리스트 표기가 편리한 것도 인수 합성과 암시적 인수 덕분이다. 라이브러리는 중위 기호를 다음처럼 선언한다.

```
infixr:67 " :: " => List.cons
```

생성자의 타입 인수가 암시적이므로 이 표기를 쓸 때마다 Lean이 알아서 타입을 추론한다. 그래서 리스트를 기대한
모양 그대로 쓸 수 있다.
-/

example : [1, 2, 3] = 1 :: 2 :: 3 :: [] := rfl
example : [1, 2, 3] = @List.cons Nat 1 (@List.cons Nat 2 (@List.cons Nat 3 (@List.nil Nat))) := rfl

/-!
라이브러리에는 두 리스트를 이어 붙이는 표기 `l ++ m`도 있지만 이는 라이브러리의 함수를 가리킨다. 우리가 정의한
함수는 `app l m`으로 쓴다.
-/

/-!
#### 연습문제

#### 연습문제: 별 2개, 표준 (poly_exercises)

Lists 장에서 본 것과 비슷한 간단한 문제로 다형성을 연습해 보자. 아래 증명을 완성한다.
-/

theorem app_nil_r {α : Type} (l : List α) : app l [] = l := by
  sorry

theorem app_assoc {α : Type} (l m n : List α) : app l (app m n) = app (app l m) n := by
  sorry

theorem app_length {α : Type} (l1 l2 : List α) :
    length (app l1 l2) = length l1 + length l2 := by
  sorry

/-!
#### 연습문제: 별 2개, 표준 (more_poly_exercises)

이번에는 조금 더 흥미로운 문제를 풀어 보자.
-/

theorem rev_app_distr {α : Type} (l1 l2 : List α) :
    rev (app l1 l2) = app (rev l2) (rev l1) := by
  sorry

theorem rev_involutive {α : Type} (l : List α) : rev (rev l) = l := by
  sorry

/-!
### 다형 순서쌍

같은 방식으로 지난 장에서 정의했던 수의 쌍을 다형 쌍으로 일반화할 수 있다. 이를 흔히 곱이라고 부른다. Lean
라이브러리의 정의는 다음과 같다. 원래는 임의의 우주 수준에 대해 정의되어 있지만 여기서는 생략했다.

```
structure Prod (α β : Type) where
  fst : α
  snd : β
```

생성자가 `Prod.mk` 하나뿐인 `structure`다. 리스트에서처럼 생성자의 타입 인수는 암시적이고 익숙한 표기도
있다. `(x, y)`는 `Prod.mk x y`를 뜻한다.

곱 타입, 즉 쌍의 타입에도 표준 표기가 있다. `α × β`는 `Prod α β`를 뜻한다. `×`는 `\times`나 `\x`로 입력한다.
곱셈 기호 `*`와는 다른 글자이므로 둘이 충돌하지 않는다.
-/

#check ((3, true) : Nat × Bool)
#check (Nat × Bool : Type)

/-!
처음에는 `(x, y)`와 `α × β`가 헷갈리기 쉽다. `(x, y)`는 두 값으로 만든 값이고 `α × β`는 두 타입으로 만든
타입이다. `x`의 타입이 `α`이고 `y`의 타입이 `β`이면 `(x, y)`의 타입은 `α × β`다.

첫째 성분과 둘째 성분을 꺼내는 사영 함수도 다른 함수형 언어에서 쓰는 모양과 거의 같다. 라이브러리에 이미
있으며 쌍 `p`에 대해 `p.fst`와 `p.snd`, 또는 `p.1`과 `p.2`라고 쓴다. 직접 정의한다면 패턴 매칭을 쓴다.
-/

example {α β : Type} : α × β → α
  | (x, _) => x

example {α β : Type} : α × β → β
  | (_, y) => y

example : (3, true).fst = 3 := rfl
example : (3, true).2 = true := rfl

/-!
순서쌍의 타입도 생성자가 하나인 귀납적 타입으로 처음부터 정의할 수 있다.
-/

inductive Product (α β : Type) where
  | pair (x : α) (y : β)

def Product.fst {α β : Type} : Product α β → α
  | .pair x _ => x

def Product.snd {α β : Type} : Product α β → β
  | .pair _ y => y

example : Product.fst (.pair 3 true) = 3 := rfl
example : Product.snd (.pair 3 true) = true := rfl

/-!
다음 함수는 두 리스트를 받아 쌍의 리스트 하나로 합친다. 다른 함수형 언어와 Lean 라이브러리에서는 `zip`이라
부르지만 여기서는 `combine`이라 부른다.
-/

def combine {α β : Type} : List α → List β → List (α × β)
  | [], _ => []
  | _, [] => []
  | x :: tx, y :: ty => (x, y) :: combine tx ty

/-!
#### 연습문제: 별 1개, 표준, 선택 (combine_checks)

다음 질문의 답을 종이에 적어 보고 Lean에서 확인한다.

  - `combine`의 타입은 무엇인가? 즉 `#check @combine`은 무엇을 출력하는가?
  - `#eval combine [1, 2] [false, false, true, true]`는 무엇을 출력하는가?
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (split)

`split`은 `combine`의 오른쪽 역함수다. 쌍의 리스트를 받아 리스트의 쌍을 반환한다. Lean을 비롯한 많은 함수형
언어에서는 `unzip`이라고 부른다.

아래 `split`의 정의를 완성하고 주어진 단위 테스트를 통과하는지 확인한다.
-/

def split {α β : Type} (l : List (α × β)) : List α × List β := sorry

example : split [(1, false), (2, false)] = ([1, 2], [false, false]) := by sorry

/-!
### 다형 옵션

이번에 살펴볼 마지막 다형 타입은 지난 장의 `NatOption`을 일반화한 다형 옵션이다. 표준 라이브러리에 이미
`Option`이 있고 아래에서는 표준 라이브러리의 정의를 쓸 것이므로 여기서 만드는 정의는 이름 공간 안에 둔다.
-/

namespace OptionPlayground

inductive Option (α : Type) where
  | some (x : α)
  | none

end OptionPlayground

/-!
이제 `nthError`가 어떤 원소 타입의 리스트에도 동작하도록 다시 쓸 수 있다. 라이브러리의 `some`과 `none`은 접두사
`Option.` 없이 쓸 수 있다.
-/

def nthError {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: l', n + 1 => nthError l' n

example : nthError [4,5,6,7] 0 = some 4 := rfl
example : nthError [[1],[2]] 1 = some [2] := rfl
example : nthError [true] 2 = none := rfl

/-!
#### 연습문제: 별 1개, 표준, 선택 (hd_error_poly)

지난 장에서 작성한 `hdError` 함수의 다형 버전을 완성한다. 아래 단위 테스트를 통과해야 한다.
-/

def hdError {α : Type} (l : List α) : Option α := sorry

/-!
앞에서처럼 암시적 인수를 명시적으로 다루려면 함수 이름 앞에 `@`를 붙이면 된다.
-/

#check (@hdError : (α : Type) → List α → Option α)

example : hdError [1, 2] = some 1 := by sorry
example : hdError [[1], [2]] = some [1] := by sorry

/-!
## 데이터로서의 함수

Lean은 대부분의 현대 프로그래밍 언어, 특히 OCaml, Haskell, Racket, Scala, Clojure 같은 함수형 언어처럼
함수를 일급 값으로 다룬다. 함수를 다른 함수에 인수로 넘기거나 결과로 반환할 수 있고 자료구조에 저장할 수도
있다.

### 고차 함수

다른 함수를 다루는 함수를 보통 고차 함수라고 한다. 간단한 예를 보자.
-/

def doit3times {α : Type} (f : α → α) (x : α) : α := f (f (f x))

/-!
여기서 인수 `f`는 `α`에서 `α`로 가는 함수다. `doit3times`의 본문은 어떤 값 `x`에 `f`를 세 번 적용한다.
-/

#check (@doit3times : (α : Type) → (α → α) → α → α)

example : doit3times LF.Basics.minustwo 9 = 3 := rfl
example : doit3times Bool.not true = false := rfl

/-!
### 조건에 맞는 원소 걸러내기

좀 더 쓸모 있는 고차 함수를 보자. `α`의 리스트와 `α`에 대한 술어(`α`에서 `Bool`로 가는 함수)를 받아, 술어가
`true`를 반환하는 원소만 골라 새 리스트로 반환한다.
-/

def filter {α : Type} (test : α → Bool) : List α → List α
  | [] => []
  | h :: t => if test h then h :: filter test t else filter test t

/-!
예를 들어 술어 `even`과 수의 리스트 `l`에 `filter`를 적용하면 `l`에서 짝수만 골라낸 리스트를 얻는다.
-/

example : filter even [1,2,3,4] = [2,4] := rfl

def lengthIs1 {α : Type} (l : List α) : Bool := eqb (length l) 1

example : filter lengthIs1 [[1, 2], [3], [4], [5, 6, 7], [], [8]] = [[3], [4], [8]] := rfl

/-!
`filter`를 쓰면 Lists 장의 `countoddmembers` 함수를 간결하게 정의할 수 있다.
-/

def countoddmembers' (l : List Nat) : Nat := length (filter odd l)

example : countoddmembers' [1, 0, 3, 1, 4, 5] = 4 := rfl
example : countoddmembers' [0, 2, 4] = 0 := rfl
example : countoddmembers' [] = 0 := rfl

/-!
### 익명 함수

위 예에서는 `filter`에 한 번 넘기려고 굳이 `lengthIs1` 함수를 정의하고 이름까지 지어야 했다. 다시 쓸 일도
거의 없는데 말이다. 고차 함수를 사용하다 보면 이렇게 한 번만 쓸 함수를 인수로 넘기는 경우가 자주 있다. 매번
이름을 붙이려면 번거롭다.

다행히 더 좋은 방법이 있다. 최상위에 선언하거나 이름을 붙이지 않고 필요한 자리에서 바로 함수를 만들 수 있다.
-/

example : doit3times (fun n => n * n) 2 = 256 := rfl

/-!
`fun n => n * n`은 “수 `n`을 받아 `n * n`을 돌려주는 함수”라고 읽는다.

익명 함수를 사용해 `filter` 예제를 다시 써 보자.
-/

example : filter (fun l => eqb (length l) 1) [[1, 2], [3], [4], [5, 6, 7], [], [8]]
    = [[3], [4], [8]] := rfl

/-!
이렇게 짧은 함수에는 더 간결한 표기도 있다. 괄호로 감싼 식에서 가운뎃점 `·`(`\.`로 입력)은 인수가 들어갈
자리를 나타낸다. `(· - 2)`는 `fun n => n - 2`이고, `(· && ·)`는 `fun a b => a && b`다.
-/

example : doit3times (fun n : Nat => n - 2) 9 = 3 := rfl
example : doit3times (· - 2) 9 = 3 := rfl

/-!
#### 연습문제: 별 2개, 표준 (filter_even_gt7)

재귀 대신 `filter`를 써서 Lean 함수 `filterEvenGt7`을 작성한다. 자연수 리스트를 입력받아 짝수이면서 7보다 큰
수만 담은 리스트를 반환해야 한다.
-/

def filterEvenGt7 (l : List Nat) : List Nat := sorry

example : filterEvenGt7 [1, 2, 6, 9, 10, 3, 12, 8] = [10, 12, 8] := by sorry
example : filterEvenGt7 [5, 2, 6, 19, 129] = [] := by sorry

/-!
#### 연습문제: 별 3개, 표준 (partition)

`filter`로 Lean 함수 `partition`을 작성한다. 타입 `α`, 타입이 `α → Bool`인 술어, `List α`를 받아 두 리스트의
쌍을 반환해야 한다. 첫 리스트에는 검사를 통과한 원소를, 둘째 리스트에는 통과하지 못한 원소를 담는다. 두
리스트 모두 원소가 원래 리스트에 나타난 순서를 유지해야 한다.
-/

def partition {α : Type} (test : α → Bool) (l : List α) : List α × List α := sorry

example : partition odd [1, 2, 3, 4, 5] = ([1, 3, 5], [2, 4]) := by sorry
example : partition (fun _ => false) [5, 9, 0] = ([], [5, 9, 0]) := by sorry

/-!
### 리스트의 각 원소에 함수 적용하기

자주 쓰이는 또 다른 고차 함수로 `map`이 있다.
-/

def map {α β : Type} (f : α → β) : List α → List β
  | [] => []
  | h :: t => f h :: map f t

/-!
함수 `f`와 리스트 `l = [n1, n2, n3, ...]`를 받아 `l`의 각 원소에 차례로 `f`를 적용한 리스트
`[f n1, f n2, f n3, ...]`를 반환한다. 예를 들어 다음과 같다.
-/

example : map (fun x => 3 + x) [2,0,2] = [5,3,5] := rfl

/-!
`map`은 타입 인수 `α`와 `β` 두 개를 받으므로 입력 리스트와 출력 리스트의 원소 타입이 달라도 된다. 수의
리스트와 수를 불리언으로 바꾸는 함수를 넘기면 불리언의 리스트를 얻는다.
-/

example : map odd [2,1,2,5] = [false,true,false,true] := rfl

/-!
수의 리스트와 수를 불리언의 리스트로 바꾸는 함수를 넘기면 불리언 리스트들의 리스트까지 만들 수 있다.
-/

example : map (fun n => [even n,odd n]) [2,1,2,5] =
    [[true,false],[false,true],[true,false],[false,true]] := rfl

/-!
#### 연습문제

#### 연습문제: 별 3개, 표준 (map_rev)

`map`과 `rev`의 적용 순서를 바꿔도 결과가 같음을 보인다. 힌트: 보조정리를 따로 정의해야 할 수도 있다.
-/

theorem map_rev {α β : Type} (f : α → β) (l : List α) : map f (rev l) = rev (map f l) := by
  sorry

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (flat_map)

`map`은 `α → β` 타입의 함수로 `List α`를 `List β`로 바꾼다. 이와 비슷하게 `α → List β` 타입의 함수 `f`로
`List α`를 `List β`로 바꾸는 `flatMap`을 정의할 수 있다. 다음처럼 `f`가 반환한 리스트들을 하나로 이어
붙이도록 정의한다.

```
flatMap (fun n => [n, n+1, n+2]) [1, 5, 10]
  = [1, 2, 3, 5, 6, 7, 10, 11, 12]
```
-/

def flatMap {α β : Type} (f : α → List β) (l : List α) : List β := sorry

example : flatMap (fun n => [n, n, n]) [1, 5, 4] = [1, 1, 1, 5, 5, 5, 4, 4, 4] := by sorry

/-!
`map`을 정의할 수 있는 귀납적 타입은 리스트만이 아니다. `Option` 타입의 `map`은 다음과 같다.
-/

def optionMap {α β : Type} (f : α → β) : Option α → Option β
  | some x => some (f x)
  | none => none

/-!
#### 연습문제: 별 2개, 표준, 선택 (implicit_args)

`filter`와 `map`은 정의하거나 호출하는 곳마다 암시적 인수를 많이 쓴다. 암시적 인수를 감싼 중괄호를 소괄호로
바꾸고 필요한 자리에 타입 매개변수를 명시한 다음 Lean으로 올바르게 썼는지 확인한다. 이 파일의 사본에서
연습하고 나중에 사본을 버리는 방법이 편하다.

원래 정의에서도 `@`를 쓰면 타입 인수를 직접 줄 수 있다. 비교해 보자.
-/

#check @filter Nat even
#check @map Nat Bool odd

/-!
### 리스트 접기

한층 더 강력한 고차 함수로 `fold`가 있다. 구글의 분산 프로그래밍 프레임워크 map/reduce에서 핵심 역할을 하는
`reduce` 연산도 이 함수에서 아이디어를 얻었다.
-/

def fold {α β : Type} (f : α → β → β) : List α → β → β
  | [], b => b
  | h :: t, b => f h (fold f t b)

/-!
`fold`의 동작은 직관적으로 보면 리스트의 원소들 사이사이에 주어진 이항 연산자 `f`를 넣는 것이다. 예를 들어
`fold Nat.add [1, 2, 3, 4]`는 대략 `1+2+3+4`를 뜻한다. 엄밀하게 정의하려면 `f`의 최초 두 번째 인수가 될 “시작
원소”도 필요하다. 예를 들어

```
fold Nat.add [1, 2, 3, 4] 0
```

의 결과는 다음과 같다.

```
1 + (2 + (3 + (4 + 0)))
```

Lean 라이브러리에서 이 함수에 해당하는 것은 `List.foldr`이며, 시작 원소를 리스트보다 먼저 받는다.
-/

example (f : Nat → Nat → Nat) : fold f [1, 2, 3, 4] 0 = f 1 (f 2 (f 3 (f 4 0))) := rfl
example : fold (· && ·) [true,true,false,true] true = false := rfl
example : fold Nat.mul [1,2,3,4] 1 = 24 := rfl
example : fold app [[1],[],[2,3],[4]] [] = [1,2,3,4] := rfl
example : fold (fun l n => length l + n) [[1],[],[2,3,2],[4]] 0 = 5 := rfl

/-!
#### 연습문제: 별 1개, 표준, 선택 (fold_types_different)

`fold`의 타입에는 타입 변수 `α`와 `β` 둘이 있다. 매개변수 `f`는 `α` 하나와 `β` 하나를 받아 `β`를 반환하는 이항
연산자다. 여러 리스트의 길이를 더한 위의 마지막 예에서는 `α`와 `β`를 다르게 두는 것이 유용했다. 다른 예도 떠올릴
수 있는가?
-/

-- 여기에 작성한다.

/-!
### 함수를 만드는 함수

지금까지 본 고차 함수는 대부분 함수를 인수로 받았다. 이번에는 함수를 결과로 반환하는 예를 살펴보자. 다음 함수는
타입 `α`의 값 `x`를 받아 `Nat`에서 `α`로 가는 함수를 반환한다. 반환된 함수는 호출될 때마다 `Nat` 인수를 무시하고
`x`를 돌려준다.
-/

def constfun {α : Type} (x : α) : Nat → α := fun _ => x

def ftrue := constfun true

example : ftrue 0 = true := rfl
example : constfun 5 99 = 5 := rfl

/-!
사실 앞서 본 인수가 여러 개인 함수도 함수를 데이터처럼 주고받는 예다. 이유를 알아보려면 `Nat.add`의 타입을 떠올려
보자.
-/

#check (Nat.add : Nat → Nat → Nat)

def plus3 : Nat → Nat := Nat.add 3

#check plus3

example : plus3 4 = 7 := rfl
example : doit3times plus3 0 = 9 := rfl
example : doit3times (Nat.add 3) 0 = 9 := rfl

/-!
마찬가지로 다음처럼 쓸 수 있다.
-/

def foldPlus : List Nat → Nat → Nat := fold Nat.add

#check foldPlus

/-!
이를 부분 적용이라 한다. Lean에서 타입 생성자 `→`는 오른쪽으로 결합한다. 따라서 `α → β → γ`는 `α → (β → γ)`, 즉
“`α`를 받아 `β`에서 `γ`로 가는 함수를 돌려주는 함수”로 해석된다.

`fold`를 다음처럼 인수 하나를 받는 함수로 볼 수 있다.

  1. `α → β → β` 타입의 인수 `f`를 받는다.
  2. `f`를 기억하는 `List α → β → β` 타입의 함수를 반환한다.

`fold Nat.add`라고 쓰면 `fold`에 첫 인수 `Nat.add`만 넘겨 임의의 수 리스트의 원소를 더할 수 있는 전용 함수를 얻는다.
이 새 함수는 리스트와 시작값 두 인수를 더 기다린다.
-/

example : foldPlus [1, 2, 3, 4] 0 = 10 := rfl

/-!
## 추가 연습문제

#### 연습문제: 별 2개, 표준 (fold_length)

리스트에서 흔히 쓰는 함수는 상당수가 `fold`로 구현된다. 예를 들어 `length`를 다음처럼 정의할 수 있다.
-/

def foldLength {α : Type} (l : List α) : Nat := fold (fun _ n => n + 1) l 0

example : foldLength [4,7,0] = 3 := rfl

/-!
`foldLength`가 올바름을 증명한다.

힌트: `simp`가 `foldLength`를 단순화할 것 같은데 더 나아가지 못하고 실패할 수 있다. `simp`는 따로 알려 주지 않으면
우리가 만든 정의의 내용을 들여다보지 않는다. `simp [foldLength, fold]`처럼 펼칠 정의를 나열하거나, 먼저
`unfold foldLength`처럼 `unfold` 전술로 함수 이름을 그 정의로 펼친다. 그런 다음 목표를 자세히 보자. 귀납 가설에
아직 `foldLength`가 남아 있다면 펼친 목표와 모양이 맞지 않는다. `at ih`를 붙여 가설에서도 정의를 펼치거나, 귀납법을
시작하기 전에 미리 펼치면 된다. 다음 장에서 이 전술들을 더 자세히 다룬다.
-/

theorem fold_length_correct {α : Type} (l : List α) : foldLength l = length l := by
  sorry

/-!
#### 연습문제: 별 3개, 표준 (fold_map)

`map`도 `fold`로 정의할 수 있다. 아래의 `foldMap`을 완성한다.
-/

def foldMap {α β : Type} (f : α → β) (l : List α) : List β := sorry

/-!
정리 `fold_map_correct`는 `foldMap`이 올바르다는 내용이다. Lean에서 증명한다. 힌트: 이번에도 `simp`에 어떤 정의를
펼칠지 알려 줘야 한다는 점을 기억하자.
-/

theorem fold_map_correct {α β : Type} (f : α → β) (l : List α) : foldMap f l = map f l := by
  sorry

/-!
#### 연습문제: 별 2개, 심화 (currying)

`α → β → γ`는 `α` 타입의 인수와 `β` 타입의 인수를 받아 `γ` 타입의 결과를 반환하는 함수의 타입으로 읽을 수 있다.
부분 적용을 다룰 때 보았듯 괄호를 전부 쓰면 `α → (β → γ)`다. `f : α → β → γ`에 `α` 타입의 값을 주면 `β → γ`
타입의 함수가 나오고, 그 함수에 `β` 타입의 값을 주면 `γ` 타입의 결과를 얻는다. 이처럼 Lean의 모든 함수는 입력을
하나만 받으며 그중 일부가 함수를 출력으로 반환한다. 앞의 `plus3`처럼 부분 적용이 가능한 이유다.

`α × β → γ`는 괄호를 모두 넣으면 `(α × β) → γ`다. 이 타입의 함수는 입력 하나가 쌍이어야 한다. 두 값을 한꺼번에
넘겨야 하므로 이 두 값 가운데 하나만 부분 적용할 수 없다.

함수를 이 두 타입 사이에서 변환할 수 있다. `α × β → γ`를 `α → β → γ`로 바꾸는 것을 논리학자 해스켈 커리(Haskell
Curry)의 이름을 따서 커링이라 하고, `α → β → γ`를 `α × β → γ`로 바꾸는 것을 언커링이라 한다.

커링은 다음과 같이 정의할 수 있다.
-/

def prodCurry {α β γ : Type} (f : α × β → γ) (x : α) (y : β) : γ := f (x, y)

/-!
연습으로 그 역함수 `prodUncurry`를 정의한다. 이어서 아래 정리들을 증명해 두 함수가 실제로 서로의 역함수임을 보인다.
-/

def prodUncurry {α β γ : Type} (f : α → β → γ) (p : α × β) : γ := sorry

/-!
커링을 사용하는 간단한 예로 앞의 예제 하나를 더 짧게 써 보자.
-/

example : map (Nat.add 3) [2,0,2] = [5,3,5] := rfl

/-!
생각해 볼 문제다. 다음 명령을 실행하기 전에 `prodCurry`와 `prodUncurry`의 타입을 직접 구할 수 있는가?
-/

#check @prodCurry
#check @prodUncurry

theorem uncurry_curry {α β γ : Type} (f : α → β → γ) (x : α) (y : β) :
    prodCurry (prodUncurry f) x y = f x y := by
  sorry

theorem curry_uncurry {α β γ : Type} (f : α × β → γ) (p : α × β) :
    prodUncurry (prodCurry f) p = f p := by
  sorry

/-!
#### 연습문제: 별 2개, 심화, 선택 (nth_error_informal)

`nthError` 함수의 정의를 떠올려 보자.

```
def nthError {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: l', n + 1 => nthError l' n
```

다음 정리의 비형식적 증명을 단계마다 빠짐없이 작성한다.

```
∀ (α : Type) (l : List α) (n : Nat), length l = n → nthError l n = none
```

귀납 가설이 무엇인지 반드시 명시한다.
-/

-- 여기에 작성한다.

/-!
### 처치 수 (심화)

다음 연습문제에서는 수학자 알론조 처치(Alonzo Church)가 고안한 처치 수로 자연수를 정의하는 또 다른 방법을 살펴본다.
자연수 `n`은 함수 `f`를 인수로 받아 `f`를 `n`번 반복하는 함수를 반환하는 함수로 나타낼 수 있다.
-/

namespace Church

def CNat := (α : Type) → (α → α) → α → α

/-!
이 표기로 몇 가지 수를 써 보자. `zero`는 조금 생각해야 한다. “함수를 0번 적용”하려면 어떻게 할까? 답은 간단하다.
인수를 그대로 돌려주면 된다. 함수를 한 번 반복한다는 것은 그 함수를 한 번 적용한다는 뜻이고, 마찬가지로 `two`는
인수에 `f`를 두 번 적용해야 한다. 따라서 다음과 같다.
-/

def zero : CNat := fun _ _ x => x
def one : CNat := fun _ f x => f x
def two : CNat := fun _ f x => f (f x)

/-!
첫 인수는 타입 `α`다. 우변에서 쓰지 않으므로 와일드카드 `_`로 적었다. `one`을 모두 풀어 쓰면
`fun (α : Type) (f : α → α) (x : α) => f x`다.

일반적으로 수 `n`은 `f`가 `n`번 나오는 `fun α f x => f (f ... (f x) ...)`로 쓸 수 있다. 이를 편의상
`fun α f x => f^n x`라고 쓰고 `f^0 x`는 `x` 자체로 정하자. 앞서 정의한 `doit3times`가 바로 `3`의 처치 표현이다.
-/

def three : CNat := fun _ f x => f (f (f x))

example : three = @doit3times := rfl

/-!
따라서 `n α f x`는 “`n`번 하라”는 뜻이다. 여기서 `n`은 처치 수이고 반복할 일은 `x`에서 시작해 `f`를 적용하는 것이다.

처치 표현을 다르게 볼 수도 있다. 함수 `f`가 `α`에서 다음 원소를 구하는 연산을 나타내고 `x`는 `α`의 영 원소를
나타낸다고 보자. 역할이 더 잘 드러나도록 이름을 바꾸면 다음과 같다. `z`는 영(zero)을 뜻한다.
-/

def zero' : CNat := fun _ _ z => z
def one' : CNat := fun _ succ z => succ z
def two' : CNat := fun _ succ z => succ (succ z)

/-!
`succ`에 `Nat.succ`를, `z`에 `0`을 넘기면 결과로 보통의 자연수를 얻는다.
-/

example : zero Nat Nat.succ 0 = 0 := rfl
example : one Nat Nat.succ 0 = 1 := rfl
example : two Nat Nat.succ 0 = 2 := rfl

/-!
처치 수에서 알 수 있는 흥미로운 사실이 있다. 함수형 프로그래밍 언어에 자연수가 내장되어 있을 필요도, 자연수를 귀납적
데이터 타입으로 정의할 수 있어야 할 필요도 없다. 효율은 별개지만 함수만으로도 자연수를 표현할 수 있다.

물론 수를 표현하는 데서 끝나면 부족하다. 그 표현으로 산술 연산도 할 수 있어야 한다. 다음 함수들의 정의를 완성해 이를
보이고, 각 단위 테스트를 `rfl`로 증명해 통과하는지 확인한다.

#### 연습문제: 별 2개, 심화 (church_scc)

처치 수의 다음 수를 구하는 함수를 정의한다. 처치 수 `n`이 주어지면 `scc n`은 인수로 받은 함수를 `n`보다 한 번 더
적용해야 한다. 즉 `scc`는 `fun α f x => f^n x`를 받아 `fun α f x => f^(n+1) x`를 반환해야 한다. `n`번 한 뒤 한 번 더
하면 된다.
-/

def scc (n : CNat) : CNat := sorry

example : scc zero = one := by sorry
example : scc one = two := by sorry
example : scc two = three := by sorry

/-!
#### 연습문제: 별 3개, 심화 (church_plus)

두 처치 수의 합을 계산하는 함수를 정의한다. `plus`는 `fun α f x => f^n x`와 `fun α f x => f^m x`를 받아
`fun α f x => f^(n + m) x`를 반환해야 한다. `n`번 한 뒤 `m`번 더 하면 된다.

힌트: 처치 수에 주는 “영” 인수는 꼭 `x`일 필요가 없다.
-/

def plus (n m : CNat) : CNat := sorry

example : plus zero one = one := by sorry
example : plus two three = plus three two := by sorry
example : plus (plus two two) three = plus one (plus three three) := by sorry

/-!
#### 연습문제: 별 3개, 심화 (church_mult)

두 처치 수의 곱을 계산하는 함수를 정의한다.

힌트: 처치 수에 주는 “다음 수” 인수는 꼭 `f`일 필요가 없다.

주의: Lean에서는 처치 수의 타입 인수 `α`에 `CNat` 자체를 넘길 수 없다. `CNat`은 `Type`에 속한 모든 타입을 받는
함수다. `CNat`도 그런 타입 가운데 하나라면 `CNat`의 정의가 자기 자신을 포함한 모임 전체를 가리키게 되고, 데이터
타입에서 이런 자기 참조를 허용하면 역설이 생긴다. 그래서 Lean은 `CNat`을 한 단계 높은 우주인 `Type 1`에 둔다.
`Type`을 요구하는 자리에 넘기면 타입이 맞지 않는다는 오류가 난다. 그러므로 타입 인수는 그대로 둔다.
-/

#check CNat
-- ==> LF.Poly.Church.CNat : Type 1

#check_failure (two CNat)

def mult (n m : CNat) : CNat := sorry

example : mult one one = one := by sorry
example : mult zero (plus three three) = zero := by sorry
example : mult two three = plus three three := by sorry

/-!
#### 연습문제: 별 3개, 심화 (church_exp)

거듭제곱

두 처치 수의 거듭제곱을 계산하는 함수를 정의한다.

힌트: 처치 수의 타입 인수는 꼭 `α`일 필요가 없다. 다만 이번에도 `CNat` 자체를 타입 인수로 넘길 수 없다. 어떤 타입이
알맞을지 찾는 데 생각이 필요하다.
-/

def exp (n m : CNat) : CNat := sorry

example : exp two two = plus two two := by sorry
example : exp three zero = one := by sorry
example : exp three two = plus (mult two (mult two two)) one := by sorry

end Church

end LF.Poly
