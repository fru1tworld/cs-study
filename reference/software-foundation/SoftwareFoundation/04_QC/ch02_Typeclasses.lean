import Std

/-!
# 타입클래스 입문

실제 프로그램에서는 자료구조를 출력하거나 파일에 쓰거나 네트워크로 전송할 형태로 직렬화하기 위해 문자열로 바꿀 때가
많다. 기본 타입마다 문자열 변환 함수를 작성하고

`List`나 쌍처럼 구조가 있는 타입에는

  - `showList : {α : Type} → (α → String) → List α → String`
  - `showPair : {α β : Type} → (α → String) → (β → String) → α × β → String`

원소 타입의 문자열 변환 함수를 인자로 받는 조합기를 두면 된다. 이렇게 준비한 조각을 조립하면 더 복잡한 자료구조를
위한 문자열 변환 함수도 만들 수 있다.

  - `showListOfPairsOfNats = showList (showPair showNat showNat)`

이 방식으로도 목적은 달성하지만 적어도 두 가지가 번거롭다. 우선 변환 함수마다 이름을 지어 나중에 기억해야 한다. 관련
타입만 알아도 일관된 방식으로 이름을 정할 수 있을 듯하다. 또 `showListOfPairsOfNats` 같은 변환 함수의 정의는 그
타입과 몇 가지 기본 변환 함수 및 조합기에서 기계적으로 얻을 수 있다.

Haskell 설계자들은 타입클래스로 이 불편을 해결했다. 타입 검사기가 타입을 따라 함수를 자동으로 구성하도록 하는
방식이다(`Bib`의 [Wadler and Blott 1989]). 처음 접한다면 ‘클래스’라는 말 때문에 객체 지향 프로그래밍을 떠올릴 수
있지만 오해하기 쉽다. 굳이 비유하면 Java 같은 언어의 인터페이스가 더 가깝다. 가장 좋은 방법은 객체 지향에 관한
선입견을 잠시 내려놓는 것이다.

오늘날 많은 언어가 Haskell의 뒤를 따랐고 Lean도 마찬가지다. Lean에서는 `+`와 `==`, 숫자 리터럴, `if`, `do`까지 모두
타입클래스를 거친다. 하지만 Lean의 타입 시스템은 Haskell보다 훨씬 풍부하고 타입클래스로 프로그램 외에 증명도 자동
구성한다. 그래서 제대로 활용하려면 구현 방식을 제법 자세히 알아야 한다. 잘 쓰면 복잡한 코드를 간결하게 관리할 수
있지만, 일이 어긋나면 원인을 찾느라 애를 먹기도 한다.

이 장에서는 Lean 타입클래스의 핵심 기능과 구현 원리를 설명한다. Lean 라이브러리의 유용한 타입클래스를 살펴보고 실제
사용에 관한 조언도 소개한다.

살펴볼 만한 메시지는 파일에 함께 적어 두었다. `#eval`이나 `#check` 뒤의 `-- ==>` 주석은 출력을 나타낸다. 일부러
실패시키는 명령이나 추적을 출력하는 명령 앞에는 `#guard_msgs`를 붙였다. 그러면 바로 위 주석의 메시지가 정말로
나오는지 Lean이 검사한다. `substring := true`가 있으면 주석이 메시지의 일부이기만 하면 된다. 에디터에서 메시지를 직접
보려면 `#guard_msgs` 줄을 지우면 된다.
-/

namespace SoftwareFoundation.QC.Typeclasses

/-!
## 기초

### 클래스와 인스턴스

여러 종류의 데이터를 문자열로 바꾸는 작업을 자동화하기 위해 먼저 `Show` 타입클래스를 정의한다. `show`는 Lean의
키워드이므로 메서드 이름은 `render`로 정했다.
-/

class Show (α : Type) where
  render : α → String

/-!
`Show`는 값을 문자열로 변환할 수 있는 타입을 모아 둔 클래스라고 볼 수 있다. 즉, `α → String` 타입의 `render` 함수를
정의할 수 있는 타입 `α`가 이 클래스에 속한다.

`Bool`에도 그런 함수가 있음을 `instance` 선언으로 보일 수 있다.
-/

instance : Show Bool := ⟨fun b => if b then "true" else "false"⟩

#eval Show.render true
-- ==> "true"

/-!
인스턴스에 이름을 붙이지 않아도 된다. Lean이 클래스와 타입에서 이름을 만들어 준다.
-/

#check instShowBool
-- ==> SoftwareFoundation.QC.Typeclasses.instShowBool : Show Bool

/-!
기본적으로 인스턴스는 이 모듈을 가져오는 모든 곳에서 쓸 수 있다. 범위를 좁히는 수식어는 두 가지다. `local instance`는
현재 섹션이나 이름 공간, 파일이 끝나면 사라진다. `scoped instance`는 해당 이름 공간 안에서, 또는 `open`으로 그 이름
공간을 연 뒤에만 동작한다.
-/

namespace ShowUnit
scoped instance : Show Unit := ⟨fun _ => "()"⟩
end ShowUnit

/-- error: failed to synthesize instance of type class
  Show Unit -/
#guard_msgs (substring := true) in
#eval Show.render ()

open ShowUnit in
#eval Show.render ()
-- ==> "()"

/-!
이와 같이 다른 타입에도 `Show` 인스턴스를 줄 수 있다. 직접 정의한 새 타입도 마찬가지다. 메서드는 `⟨`와 `⟩` 사이에
적어도 되고 `where` 뒤에 이름을 써서 적어도 된다.
-/

inductive Primary where
  | red | green | blue
  deriving DecidableEq

instance : Show Primary where
  render
    | .red => "Red"
    | .green => "Green"
    | .blue => "Blue"

#eval Show.render Primary.green
-- ==> "Green"

/-!
`render`는 여러 타입의 인자를 받고 인자 타입에 따라 전혀 다르게 동작하기도 하므로 ‘오버로딩된’ 함수라고 한다.

자연수를 문자열로 바꾸는 방법도 개념은 같지만 이번에는 코드를 조금 작성해야 한다. `stringOfNatAux`의 첫 인자는
‘연료’다. 재귀 호출 횟수를 제한해 함수가 종료함을 Lean이 알 수 있게 한다. 첫 자리 이후의 자릿수는 그 수의 값을 넘지
않으므로 `n`만큼의 연료면 충분하다. 라이브러리 함수 `toString`만으로도 전체를 처리할 수 있지만 여기서는 숫자 한
자리를 바꾸는 데만 쓴다.
-/

def stringOfNatAux : Nat → Nat → String → String
  | 0, n, acc => toString (n % 10) ++ acc
  | fuel+1, n, acc =>
    let acc' := toString (n % 10) ++ acc
    if n / 10 = 0 then acc' else stringOfNatAux fuel (n / 10) acc'

def stringOfNat (n : Nat) := stringOfNatAux n n ""

instance : Show Nat := ⟨stringOfNat⟩

#eval Show.render 42
-- ==> "42"

/-!
#### 연습문제: 별 1개, 표준

`Nat`와 `Bool`의 쌍을 위한 `Show` 인스턴스를 작성해 보자.

인스턴스는 평범한 값이라 `def`로도 정의할 수 있다. `def`로 정의한 것은 따로 요청하지 않으면 아래에서 설명할 자동
탐색에 쓰이지 않는다. 그래서 여기 적은 풀이가 곧 정의할 일반적인 쌍 인스턴스를 방해하지 않는다.
`@[instance_reducible]` 속성은 인스턴스끼리 비교할 때 정의를 펼쳐도 된다는 뜻이다. `instance`에는 저절로 붙고, `def`에
빠뜨리면 Lean이 경고한다.
-/

@[instance_reducible] def showNatBool : Show (Nat × Bool) := by sorry

/-!
이제 오버로딩된 `render`를 사용하는 함수를 다음과 같이 정의할 수 있다.
-/

def showOne [Show α] (a : α) := "The value is " ++ Show.render a

#eval showOne true
-- ==> "The value is true"
#eval showOne 42
-- ==> "The value is 42"

/-!
매개변수 `[Show α]`는 클래스 제약이다. `showOne`을 `Show` 클래스에 속하는 타입 `α`의 값에만 적용할 수 있다는 뜻이다.

구체적으로 이 제약은 `α`가 `Show`의 인스턴스라는 증거를 전달하는 `showOne`의 추가 매개변수다. 사실상 `α`의 `render`
함수이며, `Show.render a`를 쓸 때 이 함수가 암묵적으로 호출된다. 대괄호는 이 매개변수가 인스턴스 암묵 인자임을
나타낸다. 호출하는 쪽에서 생략하면 Lean이 인스턴스 가운데서 알맞은 값을 찾는다.

한 함수에 클래스 제약이 여러 개 있을 수도 있다.
-/

def showTwo [Show α] [Show β] (a : α) (b : β) :=
  "First is " ++ Show.render a ++ " and second is " ++ Show.render b

#eval showTwo true 42
-- ==> "First is true and second is 42"
#eval showTwo Primary.red Primary.green
-- ==> "First is Red and second is Green"

/-!
`showTwo` 본문에서는 각 `render`에 전달한 인자의 타입에 따라 `α`용과 `β`용 중 어떤 함수를 암묵적으로 호출할지가
정해진다.

#### 연습문제: 별 1개, 표준

`showOne`이나 `showTwo` 정의에서 클래스 제약을 빠뜨리면 어떻게 될까? 직접 지워 보고 결과를 확인해 보자.
-/

/-!
타입클래스는 `Show` 외에도 여러 곳에서 유용하다. `render` 같은 범용 함수에 전달한 인자의 타입에 따라 특정 함수를
고르거나 구성해야 할 때가 많다. 동등성 검사기가 또 하나의 대표적인 예다.

다음은 동등성을 불리언으로 검사할 수 있는 타입을 나타내는 기본 타입클래스 `EqTest`와 기본 인스턴스들이다.
-/

class EqTest (α : Type) where
  eqb : α → α → Bool

instance : EqTest Nat := ⟨(· == ·)⟩
instance : EqTest Bool := ⟨(· == ·)⟩
instance : EqTest Primary := ⟨fun x y => decide (x = y)⟩

#eval EqTest.eqb 3 4
-- ==> false

/-!
같은 역할을 하는 라이브러리 클래스는 `BEq`이고, 그 메서드 `BEq.beq`를 `==`로 표기한다. 위의 처음 두 인스턴스는 이를
그대로 가져다 쓴다. 세 번째 인스턴스는 `deriving`으로 얻은 `DecidableEq Primary`를 이용한다.

Lean의 명제적 동등성 `x = y`는 모든 타입에서 쓸 수 있는데 불리언 동등성에 왜 타입클래스가 따로 필요할까? `x`와 `y`가
같다고 주장하는 것은 두 값의 타입이 무엇이든 가능하지만, 모든 타입에 대해 동등성을 판정하는 검사기를 작성할 수는
없다. 특히 `Nat → Nat` 같은 함수 타입의 동등성은 판정할 수 없으므로 인스턴스도 없다.
-/

/-- error: failed to synthesize
  DecidableEq (Nat → Nat) -/
#guard_msgs (substring := true) in
#synth DecidableEq (Nat → Nat)

/-!
`#synth C`는 `C`의 인스턴스를 찾아 결과를 출력하는 명령이다. 앞으로 자주 쓴다.

#### 연습문제: 별 3개, 표준, 선택

`Bool → Bool`처럼 동등성을 검사할 수 있는 함수 타입도 있다. 이 타입을 위한 `EqTest` 인스턴스를 작성해 보자.
-/

@[instance_reducible] def boolArrowBool : EqTest (Bool → Bool) := by sorry

/-!
### 매개변수화한 인스턴스

쌍의 `Show` 인스턴스는 어떻게 만들까?

어떤 두 타입의 값이라도 쌍으로 묶을 수 있으므로 `Show` 인스턴스는 두 타입을 매개변수로 받아야 한다. 두 타입 모두
`Show`의 인스턴스여야 한다는 제약도 필요하다. 쌍의 `EqTest` 인스턴스도 같은 모양이다.
-/

instance [Show α] [Show β] : Show (α × β) where
  render p := "(" ++ Show.render p.1 ++ "," ++ Show.render p.2 ++ ")"

instance [EqTest α] [EqTest β] : EqTest (α × β) where
  eqb p q := EqTest.eqb p.1 q.1 && EqTest.eqb p.2 q.2

#eval Show.render (true, 42)
-- ==> "(true,42)"

/-!
리스트의 `Show` 인스턴스도 정의할 수 있다.
-/

instance [Show α] : Show (List α) where
  render xs := "[" ++ String.intercalate ", " (xs.map Show.render) ++ "]"

#eval Show.render [(true, 1), (false, 2)]
-- ==> "[(true,1), (false,2)]"

/-!
#### 연습문제: 별 3개, 표준

리스트의 `EqTest` 인스턴스와 `Option` 타입 생성자의 `Show`, `EqTest` 인스턴스를 작성해 보자.
-/

@[instance_reducible] def eqList [EqTest α] : EqTest (List α) := by sorry
@[instance_reducible] def showOption [Show α] : Show (Option α) := by sorry
@[instance_reducible] def eqOption [EqTest α] : EqTest (Option α) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택

`boolArrowBool`의 풀이를 일반화해 `α`에 `EqTest` 인스턴스가 있을 때 모든 `Bool → α` 타입의 동등성 인스턴스를 만들자.
`Bool → Bool → Nat`에서도 동작함을 보여 보자. 탐색에 이 정의를 쓰려면 먼저 `attribute [local instance] boolArrowA`를
적고, 비교할 함수에는 타입을 명시한다.
-/

@[instance_reducible] def boolArrowA [EqTest α] : EqTest (Bool → α) := by sorry

/-!
### 인스턴스 자동 유도

많은 클래스에서는 새 데이터 타입의 인스턴스가 생성자만으로 완전히 정해지므로 직접 쓰는 것이 지루하다. `inductive`나
`structure` 선언 뒤에 `deriving` 절을 붙이면 Lean이 대신 작성한다.
-/

inductive Suit where
  | clubs | diamonds | hearts | spades
  deriving Repr, BEq, DecidableEq, Hashable, Inhabited, Ord

#eval Suit.clubs == Suit.hearts
-- ==> false
#eval compare Suit.clubs Suit.hearts
-- ==> Ordering.lt
#eval (default : Suit)
-- ==> SoftwareFoundation.QC.Typeclasses.Suit.clubs

/-!
`Repr`은 라이브러리에서 `Show`에 가장 가까운 클래스이며 `#eval`이 결과를 표시할 때 쓴다. 타입을 선언할 때 빠뜨린
클래스가 나중에 필요해지면 `deriving instance`로 추가할 수 있다.
-/

deriving instance Repr for Primary

/-!
모든 클래스에 통하는 마법은 아니다. 자동 유도할 수 있는 클래스마다 선언을 살펴보고 인스턴스 코드를 생성하는
프로그램인 유도 처리기가 있다. 우리가 만든 `Show`에는 그런 처리기가 없다.
-/

/-- error: No deriving handlers have been implemented for class `Show` -/
#guard_msgs in
deriving instance Show for Suit

/-!
일반 명령으로 인스턴스를 생성하는 방법도 있다. 이 책의 `ch06_QuickChickInterface`에서는 단순한 귀납 타입의 생성기와
축소기 인스턴스를 만들어 주는 `deriveQC` 명령을 정의한다.
-/

/-!
### 클래스 계층

타입클래스를 계층으로 묶고 싶을 때가 많다. 예를 들어 동등성 검사와 ‘작거나 같다’ 비교를 모두 지원하는 순서 타입의
클래스를 정의할 수 있다.

한 가지 방법은 두 연산을 모두 포함하는 새 클래스를 만드는 것이다. 하지만 좋은 방법은 아니다.
-/

class OrdBad (α : Type) where
  eqbad : α → α → Bool
  lebad : α → α → Bool

/-!
이렇게 하면 순서가 있는 값의 동등성을 검사하는 데 새 연산자 `eqbad`를 따로 써야 하기 때문이다.
-/

def lt [OrdBad α] (x y : α) := OrdBad.lebad x y && !OrdBad.eqbad x y

/-!
더 나은 방법은 `EqTest` 클래스 제약을 매개변수로 받아 클래스를 정의하는 것이다.
-/

class OrderTest (α : Type) [EqTest α] where
  le : α → α → Bool

#check @OrderTest
-- ==> OrderTest : (α : Type) → [EqTest α] → Type

/-!
기존 `EqTest`를 `OrderTest`의 ‘상위 클래스’라고도 하지만 이 말도 오해를 부를 수 있다. 객체 지향 프로그래밍과의 비유에
얽매이지 말자.

`OrderTest` 인스턴스를 정의할 때는 `le` 연산만 구현하면 된다. `EqTest Nat` 인스턴스는 자동으로 찾는다.
-/

instance : OrderTest Nat := ⟨fun x y => decide (x ≤ y)⟩

/-!
`OrderTest` 인스턴스를 사용할 함수에는 이제 클래스 제약이 둘 붙는다. 하나는 `eqb` 연산이 있다는 증거이고, 다른 하나는
`le`가 있다는 증거다.
-/

def maximum [EqTest α] [OrderTest α] (x y : α) :=
  if OrderTest.le x y then y else x

#eval maximum 3 5
-- ==> 5

/-!
#### 연습문제: 별 1개, 표준

`maximum`의 정의에서 `OrderTest` 제약을 빼면 Lean은 어떤 메시지를 내는가? `EqTest` 제약을 빼면 어떻게 될까?

#### 연습문제: 별 3개, 표준

옵션과 쌍의 `OrderTest` 인스턴스를 정의해 보자. 위의 `eqOption`은 `def`라서 자동으로 찾지 못하므로, 옵션에서는 필요한
`EqTest (Option α)` 인스턴스를 매개변수로 받는다.
-/

@[instance_reducible] def ordOption [EqTest α] [OrderTest α] [EqTest (Option α)] : OrderTest (Option α) := by sorry
@[instance_reducible] def ordPair [EqTest α] [EqTest β] [OrderTest α] [OrderTest β] : OrderTest (α × β) := by sorry

/-!
#### 연습문제: 별 3개, 표준

연습 삼아 리스트의 `OrderTest` 인스턴스도 정의해 보자.
-/

@[instance_reducible] def ordList [EqTest α] [OrderTest α] [EqTest (List α)] : OrderTest (List α) := by sorry

/-!
계층을 만드는 방법이 하나 더 있다. 클래스가 다른 클래스를 확장(`extends`)하는 것이다. 아래 `OrderedType`의 인스턴스는
`EqTest` 인스턴스를 구성 요소로 포함하므로 제약 하나로 충분하다.
-/

class OrderedType (α : Type) extends EqTest α where
  le : α → α → Bool

#check @OrderedType.toEqTest
-- ==> @OrderedType.toEqTest : {α : Type} → [self : OrderedType α] → EqTest α

def strictlyLess [OrderedType α] (x y : α) : Bool :=
  OrderedType.le x y && !EqTest.eqb x y

/-!
이 선언은 사영 `OrderedType.toEqTest`를 만들고 이를 인스턴스로 등록한다. `strictlyLess` 본문의 `EqTest.eqb x y`가
인스턴스를 찾을 수 있는 것은 이 때문이다.

Lean 라이브러리에서는 두 방식을 모두 쓴다. 예를 들어 `LawfulBEq α`는 `[BEq α]`를 매개변수로 받고 `Monad m`은
`Applicative m`과 `Bind m`을 확장한다. `extends`는 아래에서 다시 살펴본다.
-/

/-!
## 동작 원리

Lean의 타입클래스는 강력하지만, 논리의 표현력이 높아 Haskell의 ‘인스턴스 중첩’ 탐지기 같은 검사를 구현하기는 어렵다.

따라서 타입클래스를 효과적으로 쓰고 문제가 생겼을 때 원인을 찾으려면 내부 동작을 정확히 이해해야 한다.

### 자동으로 묶이는 암묵 인자

먼저 위 선언들에서 `α`를 따로 도입하지 않고 쓴 것이 정확히 무슨 뜻인지 알아보자. 이는 ‘자동으로 묶이는 암묵
인자’라는 범용 기능이다. 타입클래스와 함께 쓰면 편리하지만 타입클래스만을 위한 것은 아니다.

기본 원리는 선언 머리에 아직 묶이지 않은 식별자가 나타나면 그 바인더 앞에 암묵 인자로 자동으로 묶는 것이다. 그래서
`showOne`은 `α`의 바인더를 직접 적어 다음처럼 정의할 수도 있었다.
-/

def showOne1 {α : Type} [Show α] (a : α) := "The value is " ++ Show.render a

#check @showOne
-- ==> @showOne : {α : Type} → [Show α] → α → String
#check @showOne1
-- ==> @showOne1 : {α : Type} → [Show α] → α → String

/-!
Lean은 `[Show α]` 속의 `α`가 묶이지 않았음을 알아보고 방금 직접 적은 바인더를 자동으로 넣는다. `Show`의 선언을 보고
`α`가 `Type`이라는 것까지 알아낸다.

중괄호와 대괄호는 모두 그 인자를 보통 생략한다는 뜻이지만 채우는 방법이 다르다. `{...}` 인자는 다른 인자나 기대되는
타입과의 단일화로 찾고, `[...]` 인자는 인스턴스 탐색으로 찾는다. `@showOne`이라고 쓰면 자동 삽입이 꺼진다. 그러므로
`showOne`만 쓴 것은 `@showOne _ _`와 같고, 두 번째 `_`는 인스턴스 탐색으로 채운다.

편리한 대신 대가도 있다. 선언 머리에서 타입 이름을 잘못 쓰면 조용히 새 변수가 되어 버릴 수 있다. 아래의 `Nta`는
`Nat`의 오타다.
-/

def typo (x : Nta) : Nta := x

#check typo
-- ==> SoftwareFoundation.QC.Typeclasses.typo.{u_1} {Nta : Sort u_1} (x : Nta) : Nta

/-!
이럴 때 오류가 나기를 원하는 프로젝트에서는 `autoImplicit` 옵션을 `false`로 두고 모든 변수를 직접 묶는다.

`[Show α]`라고 쓸 때는 제약 자체를 가리키는 이름도 생략한 것이다. 클래스 제약을 다음처럼 조금 더 명시적으로 적기도
한다.
-/

def showOne2 {α : Type} [Show α] (a : α) := "The value is " ++ Show.render a

/-! 또는 이렇게 쓴다. -/

def showOne3 {α : Type} [w : Show α] (a : α) := "The value is " ++ @Show.render α w a

/-!
마지막 방식은 `Show α`의 증거에 이름을 주므로 함수 본문에서 그 증거를 명시적으로 가리킬 수 있다. 코드가 복잡해져 내부
동작을 자세히 파악하고 제어하려 할 때 유용하다.

일반 인자를 선언 머리 밖으로 옮겨도 의미는 같다.
-/

def showOne4 [Show α] := fun (a : α) => "The value is " ++ Show.render a

/-!
원래는 숨기는 인자까지 출력해 보면 이 정의들이 내부에서는 같다는 사실을 알 수 있다. `rfl`로도 확인된다.
-/

/-- info: def SoftwareFoundation.QC.Typeclasses.showOne1 : {α : Type} → [Show α] → α → String :=
fun {α} [inst : Show α] a =>
  @HAppend.hAppend String String String (@instHAppendOfAppend String instAppendString) "The value is "
    (@Show.render α inst a) -/
#guard_msgs in
set_option pp.explicit true in
#print showOne1

/-- info: def SoftwareFoundation.QC.Typeclasses.showOne3 : {α : Type} → [w : Show α] → α → String :=
fun {α} [w : Show α] a =>
  @HAppend.hAppend String String String (@instHAppendOfAppend String instAppendString) "The value is "
    (@Show.render α w a) -/
#guard_msgs in
set_option pp.explicit true in
#print showOne3

example : @showOne = @showOne1 := rfl
example : @showOne1 = @showOne2 := rfl
example : @showOne2 = @showOne3 := rfl
example : @showOne3 = @showOne4 := rfl

/-!
그 자체로 `EqTest` 인스턴스가 필요한 `OrderTest` 같은 클래스는 어떨까? 자동 바인딩은 `α` 같은 변수만 추가한다. 빠진
클래스 제약까지 넣어 주지는 않으므로 `[OrderTest α]`만 적은 선언 머리는 본문을 보기도 전에 거부된다.
-/

/-- error: failed to synthesize instance of type class
  EqTest α -/
#guard_msgs (substring := true) in
def maxMissing [OrderTest α] (x y : α) : α := x

/-! 두 제약을 모두 직접 적어야 한다. -/

def max1 [EqTest α] [OrderTest α] (x y : α) := maximum x y

/-- info: def SoftwareFoundation.QC.Typeclasses.max1 : {α : Type} → [inst : EqTest α] → [@OrderTest α inst] → α → α → α :=
fun {α} [inst : EqTest α] [inst_1 : @OrderTest α inst] x y => @maximum α inst inst_1 x y -/
#guard_msgs in
set_option pp.explicit true in
#print max1

/-!
여러 정의가 같은 제약을 공유하면 `variable`로 섹션 안에서 한 번만 선언할 수 있다. 정의에는 필요한 변수만 추가되고,
인스턴스 인자도 실제로 사용하는 것만 붙는다.
-/

section
variable {α : Type} [EqTest α] [OrderTest α]

def minimum (x y : α) := if OrderTest.le x y then x else y
def sameThree (x y z : α) := EqTest.eqb x y && EqTest.eqb y z
end

#check @minimum
-- ==> @minimum : {α : Type} → [inst : EqTest α] → [OrderTest α] → α → α → α
#check @sameThree
-- ==> @sameThree : {α : Type} → [EqTest α] → α → α → α → Bool

/-!
타입클래스를 선언하지 않는 자리에서도 이 기능을 쓸 수 있다. 비형식적 수학의 관례처럼 명제의 자유 변수를 암묵적으로
한정해 준다. `+`는 어느 타입의 것이든 될 수 있으므로 변수 하나에는 `Nat`라고 타입을 적었다.
-/

theorem addCommAuto : (x : Nat) + y = y + x := Nat.add_comm x y

#check addCommAuto
-- ==> SoftwareFoundation.QC.Typeclasses.addCommAuto {x y : Nat} : x + y = y + x

/-! 바인더를 직접 적으면 다음과 같다. -/

theorem commutativityProperty (x y : Nat) : x + y = y + x := Nat.add_comm _ _

/-!
다만 평범한 함수의 인자를 암묵 인자로 만드는 것은 대개 좋은 생각이 아니다. 모든 인자가 자동으로 삽입되므로 함수를
그냥 적용할 수 없다.
-/

def implicitFun {x y : Nat} := x + y

/-- info: Function expected at
  implicitFun
but this term has type
  Nat -/
#guard_msgs (substring := true) in
#check_failure (implicitFun 2 3)

/-! 그래서 `@`를 쓰거나 인자 이름을 적어야 한다. -/

#eval @implicitFun 2 3
-- ==> 5
#eval implicitFun (x := 2) (y := 3)
-- ==> 5

/-! 소괄호를 쓰면 명시적 인자가 된다. -/

def implicitFun1 (x y : Nat) := x + y

#eval implicitFun1 2 3
-- ==> 5

/-!
### 구조체는 곱이다

Lean은 레코드를 정의하고 쓰는 문법을 제공하며 이를 구조체라고 부른다. 구조체 타입은 사용하기 전에 선언해야 한다. 예를
들어 다음과 같다.
-/

structure Point where
  px : Nat
  py : Nat

/-!
내부에서는 이 선언이 대략 다음과 같이 생성자가 하나인 귀납 타입이며, 필드마다 사영 함수가 함께 생긴다.

```
inductive Point where
  | mk (px : Nat) (py : Nat)
```

원한다면 생성자 `Point.mk`를 직접 적용해 이 타입의 값을 만들 수 있다. 더 익숙한 레코드 표기법을 쓰면 필드 이름을
명시하고 원하는 순서로 적을 수도 있다. 익명 생성자 괄호도 쓸 수 있다.
-/

#check Point.mk 2 4
#check ({ px := 2, py := 4 } : Point)
#check ({ py := 4, px := 2 } : Point)
#check (⟨2, 4⟩ : Point)

/-!
구조체의 필드는 흔히 쓰는 점 표기법으로 접근한다.
-/

def r : Point := { px := 2, py := 4 }
example : r.px + r.py = 6 := rfl

#eval r.px + r.py
-- ==> 6

/-!
구조체 선언도 매개변수화할 수 있다.
-/

structure LabeledPoint (α : Type) where
  lx : Nat
  ly : Nat
  label : α

#check ({ lx := 2, ly := 4, label := "hello" } : LabeledPoint String)
-- ==> { lx := 2, ly := 4, label := "hello" } : LabeledPoint String

/-!
필드 이름은 구조체의 이름 공간에 속한다. 사영의 이름이 `Point.px`, `LabeledPoint.lx`처럼 되므로 서로 다른 구조체에서
같은 필드 이름을 써도 된다. `{ ... }`를 만나면 Lean은 문맥에서 구조체 타입을 알아낸다. 여기서 타입을 적어 준 것은
이 때문이다.

#### 연습문제: 별 1개, 표준

`LabeledPoint` 정의에서 매개변수 `α`를 중괄호가 아닌 소괄호로 묶었다. 이 선택이 더 나은 이유는 무엇일까?

### 타입클래스는 구조체다

타입클래스와 인스턴스는 기본적으로 구조체 타입과 그 값이다. 여기에 아래에서 볼 기능, 즉 타입을 검사할 때 증명 탐색으로
알맞은 인스턴스를 채워 넣는 기능이 더해진다.

`class` 선언은 매개변수화된 `structure` 선언에 클래스라는 표시를 더한 것이다.
-/

#print Show
-- ==> class SoftwareFoundation.QC.Typeclasses.Show (α : Type) : Type
--     number of parameters: 1
--     fields:
--       SoftwareFoundation.QC.Typeclasses.Show.render : α → String
--     constructor:
--       SoftwareFoundation.QC.Typeclasses.Show.mk {α : Type} (render : α → String) : Show α

/-!
마찬가지로 `instance` 선언은 구조체 값을 정의하고 `instance` 속성으로 등록한다.
-/

#print instShowNat
-- ==> @[instance_reducible] def SoftwareFoundation.QC.Typeclasses.instShowNat : Show Nat :=
--     { render := stringOfNat }

/-!
`render`처럼 오버로딩된 함수도 실제로는 구조체의 사영이다. 사영은 생성자의 특정 인자를 꺼내는 함수다. 평범한 구조체의
사영과 다른 점은 구조체 인자를 대괄호로 받는다는 것뿐이다.
-/

#check @Point.px
-- ==> Point.px : Point → Nat
#check @Show.render
-- ==> @Show.render : {α : Type} → [self : Show α] → α → String

/-! 그러므로 인스턴스를 직접 넘길 수도 있다. -/

#eval @Show.render Bool ⟨fun _ => "by hand"⟩ true
-- ==> "by hand"
#eval Show.render (self := ⟨fun _ => "by hand"⟩) true
-- ==> "by hand"

/-!
### 인스턴스 추론

지금까지 살펴본 장치는 대체로 간단했다. 타입클래스의 진가는 타입 검사 과정에서 알맞은 인스턴스를 자동으로 추론하고
필요하면 구성하는 데 있다.

예를 들어 `Show.render (42 : Nat)`라고 쓰면 실제로는 `@Show.render Nat instShowNat 42`가 된다.
-/

def eg42 := Show.render (42 : Nat)

/-- info: def SoftwareFoundation.QC.Typeclasses.eg42 : String :=
@Show.render Nat instShowNat (@OfNat.ofNat Nat (nat_lit 42) (instOfNatNat (nat_lit 42))) -/
#guard_msgs in
set_option pp.explicit true in
#print eg42

/-!
숫자 리터럴 자체도 오버로딩되어 있다. `42 : Nat`는 `@OfNat.ofNat Nat 42 _`를 뜻하고, `_`는 `OfNat` 클래스의
인스턴스다.

어떤 과정을 거치는 것일까? 우선 `Show.render`의 처음 두 인자가 암묵적이어서 입력한 식은 `@Show.render _ _ 42`로
확장된다. 첫 번째 `_`에 `Nat`가 들어가는 것은 분명하다. 두 번째 자리에는 무엇이 들어갈까?

일반적인 타입 추론을 통해 Lean은 전체 식의 타입이 맞으려면 두 번째 인자가 `Show Nat` 타입의 값이어야 한다는 것을
안다. 이 인자는 인스턴스 암묵 인자이므로 `instance`로 표시된 선언과 현재 선언의 클래스 제약 가운데서 그런 값을 찾거나
구성한다. 같은 탐색을 직접 시작하는 방법은 세 가지다. `#synth`는 찾은 인스턴스를 출력하고, `inferInstance`는 항으로,
`infer_instance`는 전술로 쓴다.
-/

#synth Show Nat
-- ==> instShowNat

example : Show (List Nat) := inferInstance
example : Show (List Nat) := by infer_instance

/-!
`inferInstance` 안에 탐색 절차가 들어 있는 것은 아니다. 인스턴스 암묵 인자를 그대로 돌려주는 항등 함수일 뿐이고, 그
인자를 채우는 과정에서 탐색이 일어난다.
-/

#check @inferInstance
-- ==> @inferInstance : {α : Sort u_1} → [i : α] → α

/-!
현재 선언의 클래스 제약은 전역 인스턴스보다 우선한다. `renderWith` 본문에서 출력에 나오는 `inst`는 `instShowNat`가
아니라 제약을 가리킨다.
-/

def renderWith [Show Nat] (n : Nat) := Show.render n

/-- info: def SoftwareFoundation.QC.Typeclasses.renderWith : [Show Nat] → Nat → String :=
fun [inst : Show Nat] n => @Show.render Nat inst n -/
#guard_msgs in
set_option pp.explicit true in
#print renderWith

/-!
#### 연습문제: 별 1개, 표준

Lean은 선언된 인스턴스를 색인에 보관하고 결과 타입이 목표와 맞을 만한 것을 찾아본다. 다음 명령의 `Show Nat` 자리에
`Show (Bool × Nat)`, `Show (List Nat)`, `Show String`을 넣어 실행하고, 목표가 나올 때마다 어떤 인스턴스가 후보가
되는지 살펴보자.
-/

/-- info: instShowNat -/
#guard_msgs in
set_option trace.Meta.synthInstance.instances true in
#synth Show Nat

/-!
`trace.Meta.synthInstance` 옵션을 켜면 추론 과정 전체를 볼 수 있다.
-/

/-- info: instShowNat
---
trace: [Meta.synthInstance] ✅️ Show Nat
  [Meta.synthInstance] ✅️ new goal Show Nat
    [Meta.synthInstance.instances] #[instShowNat]
  [Meta.synthInstance.apply] ✅️ apply instShowNat to Show Nat
    [Meta.synthInstance.tryResolve] ✅️ Show Nat ≟ Show Nat
    [Meta.synthInstance.answer] ✅️ Show Nat
  [Meta.synthInstance] result instShowNat -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth Show Nat

/-!
위에서부터 읽어 보자. 목표는 `Show Nat`이고 색인에서 찾은 후보는 `instShowNat` 하나다. 후보의 타입이 목표와 단일화되고
(`≟`의 뜻이다) 그것으로 목표의 답을 얻었다.

이 간단한 예에서는 `instShowNat`가 인스턴스로 등록되어 있어서 탐색이 즉시 성공했다. 더 복잡한 경우에는 인스턴스로
선언된 함수와 상수를 조합해 원하는 타입의 식을 만들어야 한다. 증명 탐색 전술이 환경의 정리들을 조합해 복합적인 증명을
자동으로 만드는 과정과 아주 비슷하다.
-/

/-- info: instShowProd
---
trace: [Meta.synthInstance] ✅️ Show (Bool × Nat)
  [Meta.synthInstance] ✅️ new goal Show (Bool × Nat)
    [Meta.synthInstance.instances] #[@instShowProd]
  [Meta.synthInstance.apply] ✅️ apply @instShowProd to Show (Bool × Nat)
    [Meta.synthInstance.tryResolve] ✅️ Show (Bool × Nat) ≟ Show (Bool × Nat)
    [Meta.synthInstance] ✅️ new goal Show Bool
      [Meta.synthInstance.instances] #[instShowBool]
  [Meta.synthInstance.apply] ✅️ apply instShowBool to Show Bool
    [Meta.synthInstance.tryResolve] ✅️ Show Bool ≟ Show Bool
    [Meta.synthInstance.answer] ✅️ Show Bool
  [Meta.synthInstance.resume] ✅️ propagating Show Bool to subgoal Show Bool of Show (Bool × Nat)
    [Meta.synthInstance.resume] size: 1
    [Meta.synthInstance] ✅️ new goal Show Nat
      [Meta.synthInstance.instances] #[instShowNat]
  [Meta.synthInstance.apply] ✅️ apply instShowNat to Show Nat
    [Meta.synthInstance.tryResolve] ✅️ Show Nat ≟ Show Nat
    [Meta.synthInstance.answer] ✅️ Show Nat
  [Meta.synthInstance.resume] ✅️ propagating Show Nat to subgoal Show Nat of Show (Bool × Nat)
    [Meta.synthInstance.resume] size: 2
    [Meta.synthInstance.answer] ✅️ Show (Bool × Nat)
  [Meta.synthInstance] result instShowProd -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth Show (Bool × Nat)

/-!
탐색기는 `instShowProd`를 적용해 보기로 한다. 단일화를 조금 진행하면 `Show Bool`과 `Show Nat`의 인스턴스가 각각
필요하다는 것을 알 수 있다. 둘은 새 목표가 되고 모두 앞에서처럼 바로 성공한다. `resume` 줄은 기다리고 있던 목표에
답을 돌려주었다는 기록이다. `#synth`는 결과의 머리 부분만 출력하는데 전체 항은 다음과 같다.
-/

example : (inferInstance : Show (Bool × Nat)) = @instShowProd Bool Nat instShowBool instShowNat := rfl

/-!
전체 단계를 다시 펼쳐 보자.

```
Show.render (42 : Nat)
   ===>   { implicit arguments }
@Show.render _ _ 42
   ===>   { typing }
@Show.render (?α : Type) (?self : Show ?α) 42
   ===>   { unification }
@Show.render Nat (?self : Show Nat) 42
   ===>   { instance search for Show Nat returns instShowNat }
@Show.render Nat instShowNat 42
```

### 표를 이용한 해석

추적에 목표와 답, 재개라는 말이 나오는 것은 Lean이 단순한 깊이 우선 탐색과 되추적을 쓰지 않기 때문이다. Lean은 표를
이용한 해석(tabled resolution)을 쓴다(`Bib`의 [Selsam et al. 2020]). 각 목표를 단일화 변수의 이름 차이는 무시하고
표에 올리고, 지금까지 찾은 답을 함께 기록한다. 같은 목표가 다시 나오면 또 풀지 않고 표에 있는 답을 기다리기만 한다.

`Show (Nat × Nat)`을 찾는 과정에서 이를 관찰할 수 있다. 두 성분에 모두 `Show Nat`이 필요하지만 `new goal Show Nat`은
한 번만 나오고 그 답이 두 번 전달된다.
-/

/-- info: instShowProd
---
trace: [Meta.synthInstance] ✅️ Show (Nat × Nat)
  [Meta.synthInstance] ✅️ new goal Show (Nat × Nat)
    [Meta.synthInstance.instances] #[@instShowProd]
  [Meta.synthInstance.apply] ✅️ apply @instShowProd to Show (Nat × Nat)
    [Meta.synthInstance.tryResolve] ✅️ Show (Nat × Nat) ≟ Show (Nat × Nat)
    [Meta.synthInstance] ✅️ new goal Show Nat
      [Meta.synthInstance.instances] #[instShowNat]
  [Meta.synthInstance.apply] ✅️ apply instShowNat to Show Nat
    [Meta.synthInstance.tryResolve] ✅️ Show Nat ≟ Show Nat
    [Meta.synthInstance.answer] ✅️ Show Nat
  [Meta.synthInstance.resume] ✅️ propagating Show Nat to subgoal Show Nat of Show (Nat × Nat)
    [Meta.synthInstance.resume] size: 1
  [Meta.synthInstance.resume] ✅️ propagating Show Nat to subgoal Show Nat of Show (Nat × Nat)
    [Meta.synthInstance.resume] size: 2
    [Meta.synthInstance.answer] ✅️ Show (Nat × Nat)
  [Meta.synthInstance] result instShowProd -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth Show (Nat × Nat)

/-!
답을 공유하면 지수적으로 커질 탐색이 선형으로 줄어들 수 있다. 표는 순환하는 인스턴스도 무해하게 만든다. 아래에서
`Ping α`는 `Pong α`에서 나오고 그 반대도 성립한다. 단순한 탐색기라면 `Ping Nat`을 찾으며 끝없이 맴돌 것이다. Lean은
`Ping Nat` 목표에 두 번째로 이르렀을 때 표에 이미 있고 답은 없다는 것을 확인하고 멈춘다.
-/

class Ping (α : Type) where
class Pong (α : Type) where
instance pingOfPong [Pong α] : Ping α := ⟨⟩
instance pongOfPing [Ping α] : Pong α := ⟨⟩

/-- error: failed to synthesize
  Ping Nat

Hint: Additional diagnostic information may be available using the `set_option diagnostics true` command.
---
trace: [Meta.synthInstance] ❌️ Ping Nat
  [Meta.synthInstance] ✅️ new goal Ping Nat
    [Meta.synthInstance.instances] #[@pingOfPong]
  [Meta.synthInstance.apply] ✅️ apply @pingOfPong to Ping Nat
    [Meta.synthInstance.tryResolve] ✅️ Ping Nat ≟ Ping Nat
    [Meta.synthInstance] ✅️ new goal Pong Nat
      [Meta.synthInstance.instances] #[@pongOfPing]
  [Meta.synthInstance.apply] ✅️ apply @pongOfPing to Pong Nat
    [Meta.synthInstance.tryResolve] ✅️ Pong Nat ≟ Pong Nat
  [Meta.synthInstance] result <not-available> -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth Ping Nat

/-!
## 타입클래스와 증명

Lean에서 프로그램과 증명은 근본적으로 같은 재료로 만들어진다. 따라서 데이터와 함수뿐 아니라 증명까지 클래스에
포함하는 경우에도 같은 타입클래스 장치를 자연스럽게 쓸 수 있다.

기초 입문서에서 모두 다루기에는 큰 주제이므로 몇 가지만 짚어 보자.

### 명제를 담은 타입클래스 필드

`EqTest`는 어떤 타입의 두 원소가 같은지 검사하는 오버로딩된 함수 하나를 정의한다. 이를 확장해 이 검사기가 정확하다는
증명도 가진 하위 클래스를 만들 수 있다. 즉, 검사기가 `true`를 반환할 때, 그리고 그때에만 두 값이 명제적 의미에서도
같음을 보장한다.
-/

class EqDec (α : Type) [EqTest α] where
  eqb_eq : ∀ x y : α, EqTest.eqb x y = true ↔ x = y

/-!
이제 `EqDec` 인스턴스를 만들려면 적절한 증명을 제공해야 한다. 명제인 필드도 다른 필드처럼 채운다. 라이브러리에 이미
있는 항을 쓰거나 `by` 뒤에 전술로 증명하면 된다.
-/

instance : EqDec Nat where
  eqb_eq := by intro x y; change (x == y) = true ↔ x = y; simp

instance : EqDec Bool where
  eqb_eq := by intro x y; cases x <;> cases y <;> decide

/-!
명제에 해당하는 필드가 있는 타입클래스에서는 그 필드를 이용해 해당 클래스에 관한 성질을 증명할 수 있다. 예를 들어
다음은 `EqDec` 클래스의 임의의 값에 성립하는 성질을 증명하는 짧고 다소 인위적인 예다.
-/

theorem eqb_fact [EqTest α] [EqDec α] (x y z : α)
    (h : EqTest.eqb x y = true) (k : EqTest.eqb y z = true) : x = z :=
  ((EqDec.eqb_eq x y).mp h).trans ((EqDec.eqb_eq y z).mp k)

/-!
전술로 쓴 같은 증명이다. 인스턴스 인자는 인스턴스 탐색이 채우므로 클래스 필드로 바로 재작성할 수 있다.
-/

example [EqTest α] [EqDec α] (x y z : α)
    (h : EqTest.eqb x y = true) (k : EqTest.eqb y z = true) : x = z := by
  rw [EqDec.eqb_eq] at h k
  rw [h, k]

/-!
라이브러리에서 이에 해당하는 것은 `==`가 `=`와 일치함을 말하는 `LawfulBEq`, 그리고 검사와 그 정확성을 인스턴스
하나에 묶은 `DecidableEq`다.

대규모 증명에서 타입클래스를 어떻게 써야 할지, 또 어떤 방식은 피해야 할지에 대해서는 할 이야기가 더 많다. 아래 추천
자료를 참고하자.

### 부분 구조

한 타입클래스의 필드로 다른 타입클래스의 인스턴스를 둘 수도 있다. 이를 부분 구조라고 하며 `extends`로 선언한다. 관계를
다루는 예를 살펴보자.
-/

class ReflexiveRel (R : α → α → Prop) where
  refl : ∀ a, R a a

class TransitiveRel (R : α → α → Prop) where
  trans : ∀ {a b c}, R a b → R b c → R a c

theorem trans3 {R : α → α → Prop} [TransitiveRel R] {a b c d : α}
    (ab : R a b) (bc : R b c) (cd : R c d) : R a d :=
  TransitiveRel.trans (TransitiveRel.trans ab bc) cd

class PreorderRel (R : α → α → Prop) extends ReflexiveRel R, TransitiveRel R

/-!
`extends` 절은 `PreorderRel`을 `ReflexiveRel`로도 `TransitiveRel`로도 볼 수 있게 한다. 사영
`PreorderRel.toReflexiveRel`과 `PreorderRel.toTransitiveRel`이 인스턴스로 등록되므로, 추이 관계가 필요한 곳에 준순서를
쓸 수 있다.
-/

theorem trans3Pre {R : α → α → Prop} [PreorderRel R] {a b c d : α}
    (ab : R a b) (bc : R b c) (cd : R c d) : R a d :=
  trans3 ab bc cd

instance : PreorderRel (fun a b : Nat => a ≤ b) where
  refl := Nat.le_refl
  trans := Nat.le_trans

#synth TransitiveRel (fun a b : Nat => a ≤ b)
-- ==> instPreorderRelNatLe.toTransitiveRel

/-!
## 유용한 타입클래스

### `Decidable`

명제 `p`가 판정 가능하다는 것은 무슨 뜻일까? Lean에서는 클래스 `Decidable p`로 나타낸다. 이 클래스의 인스턴스는 `p`와
`¬ p` 중 어느 쪽인지 계산으로 구분할 수 있는 ‘정보를 담은 논리합’이다. `p`의 증명 `h`를 담은 `isTrue h`이거나 `¬ p`의
증명 `h`를 담은 `isFalse h`이고, 프로그램이 둘 중 어느 것인지 계산할 수 있다. 내부에는
결과 불리언과 그것이 옳다는 증명이 저장되지만, `isTrue`와 `isFalse`는 인스턴스를 만들 때도 `match`의 패턴으로도 쓸 수
있다.
-/

#check @isTrue
-- ==> @isTrue : {p : Prop} → p → Decidable p
#check @isFalse
-- ==> @isFalse : {p : Prop} → ¬p → Decidable p

/-!
여러 형태의 명제가 판정 가능하다는 정보를 인스턴스로 표현할 수 있다. 예를 들어 `x`와 `y`가 `EqDec` 인스턴스가 있는
타입에 속하면 구체적인 `x`, `y`에 대한 `x = y`는 판정 가능하다.
-/

@[instance_reducible] def decEqOfEqDec [EqTest α] [EqDec α] (x y : α) : Decidable (x = y) :=
  if h : EqTest.eqb x y = true then isTrue ((EqDec.eqb_eq x y).mp h)
  else isFalse (fun he => h ((EqDec.eqb_eq x y).mpr he))

/-!
마찬가지로 논리곱 같은 논리 연산자를 통해 판정 가능성을 확장할 수 있다. 흔히 쓰는 논리 연산자의 인스턴스는
라이브러리에 이미 있고 `∧`의 것은 `instDecidableAnd`다. 그래서 여기서는 `def`를 써서 우리 정의가 탐색에 끼어들지 않게
한다.
-/

@[instance_reducible] def decConj (p q : Prop) [hp : Decidable p] [hq : Decidable q] : Decidable (p ∧ q) :=
  match hp, hq with
  | isTrue hp, isTrue hq => isTrue ⟨hp, hq⟩
  | isFalse hp, _ => isFalse fun h => hp h.1
  | _, isFalse hq => isFalse fun h => hq h.2

/-!
#### 연습문제: 별 3개, 표준

`p`와 `q`가 판정 가능한 명제일 때 `¬ p`와 `p ∨ q`도 판정 가능함을 보이는 정의를 작성해 보자. 라이브러리 인스턴스는
쓰지 않는다.
-/

@[instance_reducible] def decNeg (p : Prop) [Decidable p] : Decidable (¬ p) := by sorry
@[instance_reducible] def decDisj (p q : Prop) [Decidable p] [Decidable q] : Decidable (p ∨ q) := by sorry

/-!
#### 연습문제: 별 4개, 표준

다음 함수는 리스트를 받아 그 안의 모든 원소가 술어 `P`를 만족한다는 명제를 만든다.
-/

def All (P : α → Prop) : List α → Prop
  | [] => True
  | x :: xs => P x ∧ All P xs

/-!
모든 `a`에 대해 `P a`가 판정 가능하다고 가정하고 `All P xs`의 `Decidable` 인스턴스를 만들어 보자. `DecidablePred P`는
`(a : α) → Decidable (P a)`의 줄임말이다.
-/

@[instance_reducible] def decAll (P : α → Prop) [DecidablePred P] (xs : List α) : Decidable (All P xs) := by sorry

/-!
이렇게 해 두면 다루는 명제가 판정 가능하다는 사실을 알 때마다 불리언과 명제 사이를 쉽게 오갈 수 있다. 특히 `decide p`는
판정 가능한 명제 `p`를 불리언 식으로 바꾼다.
-/

#eval decide (1 = 2 ∧ 3 = 3)
-- ==> false

/-!
`if p then a else b`의 조건에는 `Decidable` 인스턴스가 있는 명제라면 무엇이든 쓸 수 있다. 그래서 수의 동등성 검사 함수가
무엇인지 기억할 필요가 없다. 다음처럼 쓰는 대신
-/

def sillyFun1 (x y z : Nat) :=
  if (x == y) && (y == z) && (x == z) then "all equal" else "not all equal"

/-! 이렇게 쓸 수 있다. -/

def sillyFun2 (x y z : Nat) :=
  if x = y ∧ y = z ∧ x = z then "all equal" else "not all equal"

#eval sillyFun2 3 3 3
-- ==> "all equal"

/-!
전술 `decide`도 같은 인스턴스를 쓴다. 목표의 인스턴스를 계산해 결과가 `isTrue`이면 목표를 닫는다. 인스턴스가 없으면
`if`도 `decide`도 실패한다.
-/

example : 2 = 2 ∧ ¬ 3 = 4 := by decide

/-- error: failed to synthesize instance of type class
  Decidable (f = id) -/
#guard_msgs (substring := true) in
def isIdentity (f : Nat → Nat) : Bool := if f = id then true else false

/-!
### `Monad`

Haskell에서 타입클래스를 특히 많이 쓰는 예가 `Monad`다. 모나드 연산을 작성하는 `do` 표기법과 함께 자주 사용한다.
Lean에서도 마찬가지다.

계산이 결과 외에도 어떤 ‘효과’를 낸다고 볼 수 있는 상황에서 모나드는 코드를 정리하고 간결하게 만드는 강력한 도구다.
효과에는 다음과 같은 것이 있다.

  - input / output (입출력)
  - state mutation (상태 변경)
  - failure (실패)
  - nondeterminism (비결정성)
  - randomness (무작위성)
  - etc.

웹에는 Haskell의 모나드 프로그래밍을 소개하는 좋은 자료가 많고, _Functional Programming in Lean_(`Bib`의
[Christiansen])에도 여러 장에 걸친 설명이 있다. 모나드가 처음이라면 그런 자료를 먼저 읽어 두면 여기 나오는 예를
이해하는 데 도움이 된다.

Lean 라이브러리는 `Monad` 클래스를 하나 제공하고 `do` 표기법은 그 모든 인스턴스에서 동작한다. 핵심은 다음 두 함수다.
-/

#check @pure
-- ==> @pure : {f : Type u_1 → Type u_2} → [self : Pure f] → {α : Type u_1} → α → f α
#check @bind
-- ==> @bind : {m : Type u_1 → Type u_2} → [self : Bind m] → {α β : Type u_1} → m α → (α → m β) → m β

/-!
즉, 알맞은 타입의 `pure`와 `bind` 함수를 정의할 수 있으면 타입족 `m`은 `Monad`의 인스턴스가 된다. 실제 정의에서
`Monad`는 `Applicative`와 `Bind`를 확장하고 `pure`는 `Pure` 클래스에서 온다. `map` 같은 나머지 메서드에는 이 두 함수로
작성한 기본 정의가 있다. 타입 변수가 유니버스까지 매개변수로 받는 것은 여기서 다루지 않는다.

예를 들어 `Option`의 모나드 인스턴스는 다음처럼 정의할 수 있다. 라이브러리에 이미 있으므로 이번에도 `def`를 쓴다.
-/

@[instance_reducible] def optionMonad : Monad Option where
  pure := some
  bind o f := match o with
    | none => none
    | some a => f a

/-!
이 클래스 덕분에 `bind`를 짧게 쓰는 표기법도 얻는다. 다음 식 대신

```
bind m1 (fun x => m2)
```

이렇게 쓸 수 있다.

```
do let x ← m1
   m2
```

`m1`의 결과가 `m2`에 필요하지 않다면 `bind m1 (fun _ => m2)` 대신 `do` 블록의 두 줄에 `m1`과 `m2`를 차례로 적으면 된다.
`do` 밖에서는 `bind`를 `m1 >>= f`로도 쓴다.

이 표기법 덕분에 `Option` 값을 차례로 연결하는 함수를 짧게 쓸 수 있다. 예를 들어 리스트에서 `0`부터 세어 인덱스 `n`에
있는 원소를 찾고, 리스트가 짧으면 `none`을 반환하는 함수가 있다고 하자. 라이브러리 표기법 `l[n]?`가 바로 이 일을 한다.
-/

def nthOpt (n : Nat) (l : List α) : Option α := l[n]?

/-!
리스트의 처음 세 원소를 더하고 너무 짧으면 `none`을 돌려주는 함수를 다음처럼 작성할 수 있다.
-/

def sum3 (l : List Nat) : Option Nat := do
  let a ← nthOpt 0 l
  let b ← nthOpt 1 l
  let c ← nthOpt 2 l
  pure (a + b + c)

#eval sum3 [1, 2, 3, 4]
-- ==> some 6
#eval sum3 [1, 2]
-- ==> none

/-!
모나드 프로그래밍에서 쓸 만한 편의 기능이 하나 더 있다. 일반 값에 작용하는 함수를 모나드 계산에 작용하는 함수로
‘올리는’ 연산이다. 인자가 한 개, 두 개, 세 개인 함수에 각각 하나씩 정의해 보자. `liftOne`의 `(← x)`는 그 줄 바로
앞에서 `x`를 바인딩하는 것을 줄여 쓴 것이다. 첫 번째 연산은 라이브러리에 `Functor`의 메서드 `map`으로 이미 있고
`f <$> x`로 쓴다. 라이브러리의 `liftM`은 이와 다른 것으로, 한 모나드의 계산을 다른 모나드로 옮긴다.
-/

def liftOne [Monad m] (f : α → β) (x : m α) : m β := do pure (f (← x))

def liftM₂ [Monad m] (f : α → β → γ) (a : m α) (b : m β) : m γ := do
  let x ← a
  let y ← b
  pure (f x y)

def liftM₃ [Monad m] (f : α → β → γ → δ) (a : m α) (b : m β) (c : m γ) : m δ := do
  let x ← a
  let y ← b
  let z ← c
  pure (f x y z)

/-!
예를 들어 `Option Nat` 두 개를 더하되 어느 하나라도 `none`이면 `none`을 반환하고 싶다고 하자. 아래처럼 쓰는 대신
-/

def sum3optDirect (a b : Option Nat) : Option Nat := do
  let x ← a
  let y ← b
  pure (x + y)

/-! `liftM₂`를 쓰면 더 간결해진다. -/

def sum3opt (a b : Option Nat) := liftM₂ Nat.add a b

#eval sum3opt (some 3) (some 4)
-- ==> some 7

/-!
### 그 밖의 타입클래스

Lean 라이브러리에서 자주 만나게 될 클래스를 몇 가지 더 소개한다.

  - `ToString`과 `Repr`은 값을 문자열로 바꾼다. 앞의 것은 사용자에게, 뒤의 것은 프로그래머에게 보여 주기 위한 것이다.
  - `Inhabited α`는 `α`의 기본 원소를 제공한다. `Nonempty α`는 원소가 있다고 주장하기만 한다.
  - `Add`, `HAdd`, `LE`, `LT`, `OfNat`, `GetElem` 등은 산술, 순서, 숫자, 인덱스 표기에 의미를 준다.
  - `Coe α β`와 관련 클래스들은 `α`에서 `β`로 가는 강제 변환을 넣는 방법을 알려 준다.
  - `Hashable`은 `BEq`와 함께 해시 테이블의 키에 필요하다.
  - `LawfulBEq`와 `LawfulMonad`는 `BEq`와 `Monad`의 올바른 인스턴스가 만족하는 법칙을 나타낸다.
  - `Setoid α`는 `α`의 동치 관계를 담으며 몫 타입을 만들 때 필요하다. `Equivalence` 자체는 클래스가 아니라 평범한
    구조체다.
  - `Trans`는 `calc`에서 `<`와 `≤`처럼 서로 다른 관계의 단계를 이어 준다.

관계를 다루는 클래스는 Castéran과 Sozeau의 _A Gentle Introduction to Type Classes and Relations in Coq_ 후반부에
설명되어 있다. (https://www.labri.fr/perso/casteran/CoqArt/TypeClassesTut/typeclassestut.pdf)

수학을 형식화하는 데 쓰는 훨씬 다양한 타입클래스는 Bas Spitters와 Eelis van der Weegen의 _Type Classes for
Mathematics in Type Theory_에서 볼 수 있다. (https://arxiv.org/pdf/1102.1323.pdf) Lean에서는 Mathlib의 대수 구조
계층이 이에 해당하며, 이 책에서는 쓰지 않는다.
-/

/-!
## 인스턴스 선택 제어하기

### 멈춘 문제와 기본 선택

오버로딩된 `eqb` 연산자의 타입을 보면
-/

#check @EqTest.eqb
-- ==> @EqTest.eqb : {α : Type} → [self : EqTest α] → α → α → Bool

/-!
어떤 `EqTest` 타입에서나 사용할 수 있음을 알 수 있다. 그렇다면 다음처럼 함수 정의에서 `eqb`를 쓰고
-/

def foo [EqTest α] (x : α) : String :=
  if EqTest.eqb x x then "Of course" else "Impossible"

/-! 임의의 `EqTest` 타입의 값을 `foo`에 넘길 수 있다. -/

#eval foo true
-- ==> "Of course"

/-! 그런데 타입을 모두 생략했다면 어떻게 될까? -/

/-- error: typeclass instance problem is stuck
  EqTest ?m.1

Note: Lean will not try to resolve this typeclass instance problem because the type argument to `EqTest` is a metavariable. This argument must be fully determined before Lean will try to resolve the typeclass.

Hint: Adding type annotations and supplying implicit arguments to functions can give Lean more information for typeclass resolution. For example, if you have a variable `x` that you intend to be a `Nat`, but Lean reports it as having an unresolved type like `?m`, replacing `x` with `(x : Nat)` can get typeclass resolution un-stuck. -/
#guard_msgs in
def fooStuck x := if EqTest.eqb x x then "Of course" else "Impossible"

/-!
과정을 따라가 보자.

  - `x`의 타입을 지정하지 않아 Lean은 그 자리에 단일화 변수, 즉 메타변수 `?m`을 넣었다.
  - `EqTest.eqb x x`의 타입을 검사하는 동안 인스턴스 탐색기는 `EqTest ?m` 타입의 식을 찾아야 했다.
  - `?m`을 적당히 고르면 어떤 `EqTest` 인스턴스든 맞출 수 있으므로, 처음 나온 것을 택하면 `x`의 타입이 제멋대로 정해질
    것이다. Lean은 인스턴스 탐색이 바깥 문제에 속한 메타변수에 값을 넣지 못하게 한다. 탐색은 멈추고, 나머지 정의에서
    `?m`이 정해지기를 기대하며 뒤로 미뤄진다. 여기에는 `?m`을 정해 줄 것이 없으므로 오류가 보고된다.

인스턴스 탐색에 정확히 어떤 문제를 넘기는지에 따라 결과가 크게 달라진다는 점을 기억하자.

#### 연습문제: 별 1개, 표준

`fooStuck` 앞에 `set_option trace.Meta.synthInstance true in`을 붙이고 `#guard_msgs`를 지워 실제로 이 과정이
일어나는지 확인해 보자. `💥️`로 시작하는 것이 도중에 멈춘 탐색의 추적이다.

다른 정보가 없을 때 당연히 골라야 할 인스턴스가 있는 클래스도 있다. 그런 인스턴스는 기본 인스턴스로 표시할 수 있다.
Lean은 문제가 끝까지 풀리지 않을 때만 이를 쓴다.
-/

class HasSize (α : Type) where
  size : α → Nat

instance : HasSize String := ⟨String.length⟩

@[default_instance]
instance : HasSize Nat := ⟨fun n => n⟩

def sizeOrNat x := HasSize.size x

#check sizeOrNat
-- ==> SoftwareFoundation.QC.Typeclasses.sizeOrNat (x : Nat) : Nat
#eval HasSize.size "hello"
-- ==> 5

/-!
`sizeOrNat`의 정의는 받아들여지지만 `Nat`에만 쓸 수 있다. 다형 함수를 기대했다면 뜻밖의 결과다.
-/

/-- info: Application type mismatch: The argument
  "hello"
has type
  String
but is expected to have type
  Nat
in the application
  sizeOrNat "hello"
---
info: sizeOrNat sorry : Nat -/
#guard_msgs (substring := true) in
#check_failure sizeOrNat "hello"

/-!
숫자 리터럴이 다른 정보가 없을 때 자연수가 되는 것도 이 장치 덕분이다. `Nat`에 대한 `OfNat` 인스턴스가 기본
인스턴스다.
-/

#check 42
-- ==> 42 : Nat
#check (42 : Int)
-- ==> 42 : Int

/-!
### 출력 매개변수

매개변수가 여럿인 클래스는 다른 이유로도 자주 멈춘다. 여러 종류의 모음에서 첫 원소를 꺼내고 싶다고 하자.
-/

class First (coll : Type) (elem : Type) where
  first? : coll → Option elem

instance : First (List α) α := ⟨List.head?⟩
instance : First String Char := ⟨fun s => s.toList.head?⟩

/-- error: typeclass instance problem is stuck
  First String ?m.3 -/
#guard_msgs (substring := true) in
#eval First.first? "abc"

#eval (First.first? "abc" : Option Char)
-- ==> some 'a'

/-!
문자열의 원소가 문자라는 것을 우리는 알지만, Lean이 보기에는 내일이라도 `First String Nat` 인스턴스가 생길 수 있다.
원소 타입이 모음 타입에 따라 정해진다는 사실은 출력 매개변수로 선언해 알릴 수 있다.
-/

class FirstOut (coll : Type) (elem : outParam Type) where
  first? : coll → Option elem

instance : FirstOut (List α) α := ⟨List.head?⟩
instance : FirstOut String Char := ⟨fun s => s.toList.head?⟩

#eval FirstOut.first? "abc"
-- ==> some 'a'

/-!
탐색할 때 출력 매개변수는 질문에 포함되지 않는다. Lean은 그 자리를 새 변수로 바꾸고 나머지 매개변수만으로 인스턴스를
찾은 다음, 결과를 원래 요청과 맞춰 본다. 추적에서 이를 볼 수 있다. `Nat`를 물었는데도 목표는 `FirstOut String` 뒤에
변수가 붙은 모양이다.
-/

/-- error: failed to synthesize
  FirstOut String Nat

Hint: Additional diagnostic information may be available using the `set_option diagnostics true` command.
---
trace: [Meta.synthInstance] ❌️ FirstOut String Nat
  [Meta.synthInstance] ✅️ new goal FirstOut String _tc.0
    [Meta.synthInstance.instances] #[instFirstOutStringChar]
  [Meta.synthInstance.apply] ✅️ apply instFirstOutStringChar to FirstOut String Char
    [Meta.synthInstance.tryResolve] ✅️ FirstOut String Char ≟ FirstOut String Char
    [Meta.synthInstance.answer] ✅️ FirstOut String Char
  [Meta.synthInstance] ❌️ result type
        FirstOut String Char
      is not definitionally equal to
        FirstOut String Nat
  [Meta.synthInstance] result <not-available> -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth FirstOut String Nat

/-!
라이브러리에서는 `HAdd α β γ`와 `GetElem coll idx elem valid`에서 출력 매개변수를 쓴다. 앞의 것은 `x + y`의 결과 타입
`γ`가 인자 타입에 따라 정해지고, 뒤의 것은 `l[i]` 표기에 쓰이는 클래스다.

### 인스턴스 중첩과 우선순위

Lean과 Haskell의 타입클래스 사이에서 큰 차이 하나는 Lean이 ‘인스턴스 중첩’을 자동으로 검사하지 않는다는 점이다. 즉,
같은 타입을 같은 클래스의 인스턴스로 만드는 방법을 서로 다르게 두 번 정의해도 된다.
-/

inductive Baz where
  | mk (n : Nat)

@[instance_reducible] def baz1 : Show Baz := ⟨fun (.mk n) => "Baz: " ++ Show.render n⟩
@[instance_reducible] def baz2 : Show Baz := ⟨fun (.mk n) => "[" ++ Show.render n ++ " is a Baz]"⟩

/-!
지금은 둘 다 평범한 정의다. `attribute [instance]` 명령은 이미 있는 정의를 인스턴스로 만든다. 타입의 마지막 결과가
클래스를 적용한 형태이기만 하면 된다. `local`을 붙이면 섹션이 끝날 때까지만 유효하다.
-/

section
attribute [local instance] baz1 baz2

#eval Show.render (Baz.mk 42)
-- ==> "[42 is a Baz]"

/-!
이럴 때 Lean은 아무 경고 없이 하나를 고른다. 추적에는 두 후보가 모두 나온다. Lean은 배열을 뒤에서부터 살펴보므로
우선순위가 같으면 나중에 선언한 것을 먼저 시도한다. 여기서는 `baz2`다.
-/

/-- info: baz2
---
trace: [Meta.synthInstance.instances] #[baz1, baz2] -/
#guard_msgs in
set_option trace.Meta.synthInstance.instances true in
#synth Show Baz

end

/-!
Lean의 타입 시스템은 Haskell보다 훨씬 복잡해 일반적으로 두 인스턴스가 겹치는지 판정하기가 매우 어렵다. 그래서 Lean은 이
검사를 하지 않는다. 일반적인 인스턴스 곁에 더 효율적인 특수 인스턴스를 두는 경우처럼 일부러 겹치게 할 때도 많다.

복잡한 상황에서는 인스턴스가 겹친다는 사실 자체를 눈치채기 어려워 곤란할 수 있다.

겹치는 인스턴스를 다루는 한 가지 방법은 필요한 인스턴스를 명시적으로 추가하거나 제거하는 것이다. 추가하는 방법은 방금
보았다. `-instance` 속성은 현재 섹션이나 파일이 끝날 때까지 인스턴스를 제거한다.
-/

section
attribute [local instance] baz1
def displayBaz1 := Show.render (Baz.mk 42)

#eval displayBaz1
-- ==> "Baz: 42"
end

section
attribute [-instance] instShowNat

/-- error: failed to synthesize
  Show Nat -/
#guard_msgs (substring := true) in
#synth Show Nat
end

#synth Show Nat
-- ==> instShowNat

/-!
탐색이 선택할 인스턴스를 제어하는 다른 방법은 겹치는 인스턴스에 우선순위를 주는 것이다.
-/

section
local instance (priority := 1000) baz3 : Show Baz :=
  ⟨fun (.mk n) => "Use me first!  " ++ Show.render n⟩
local instance (priority := 900) baz4 : Show Baz :=
  ⟨fun (.mk n) => "Use me second!  " ++ Show.render n⟩
def preferredBaz := Show.render (Baz.mk 42)

#eval preferredBaz
-- ==> "Use me first!  42"

/-!
큰 수를 먼저 시도하므로 `baz4`를 나중에 선언했는데도 `baz3`가 선택된다. 우선순위를 지정하지 않으면 1000이다. 몇몇
값에는 이름도 있다. `low`는 100, `mid`는 500, `default`는 1000, `high`는 10000이다.

`attribute [instance]`에도 우선순위를 직접 줄 수 있다.
-/

attribute [local instance high] baz1

#eval Show.render (Baz.mk 42)
-- ==> "Baz: 42"
end

/-!
우선순위는 인스턴스가 얼마나 구체적인지와 무관하다. 모든 타입에 맞는 인스턴스를 만들 때는 낮은 우선순위를 직접 주어
선택이 탐색의 세부 동작에 좌우되지 않게 하자.
-/

section
local instance (priority := low) showAnything {α : Type} : Show α := ⟨fun _ => "<value>"⟩

#eval Show.render (42, "hello")
-- ==> "(42,<value>)"
end

/-!
## 디버깅

### 인스턴스화 실패

타입클래스를 쓸 때, 특히 여러 클래스를 한꺼번에 쓸 때의 단점은 오류 메시지가 난해해질 수 있다는 것이다. 비교적
이해하기 쉬운 예부터 보자.
-/

inductive Bar where
  | mk (n : Nat)

/-- error: failed to synthesize instance of type class
  EqTest Bar -/
#guard_msgs (substring := true) in
def eqBar := EqTest.eqb (Bar.mk 42) (Bar.mk 43)

/-- error: failed to synthesize instance of type class
  OrderTest (List Bar) -/
#guard_msgs (substring := true) in
def ordBarList := OrderTest.le [Bar.mk 42] [Bar.mk 43]

/-!
이 경우에는 원인이 분명하다. 새 인스턴스를 정의하면 된다. 하지만 더 복잡한 상황에서는 그리 간단하지 않다. 메시지는
처음 목표만 알려 주고 실제로 풀지 못한 하위 목표는 알려 주지 않는다.
-/

/-- error: failed to synthesize instance of type class
  Show (List (Nat × Bool × Bar)) -/
#guard_msgs (substring := true) in
def showNested := Show.render [(1, true, Bar.mk 42)]

/-!
다음 방법들이 도움이 된다.

  - `set_option pp.explicit true`를 켠 뒤 `#check`와 `#print`로 오류가 보고된 식 안의 값들이 어떤 타입인지 조사한다.
    `set_option pp.all true`는 더 많은 것을 보여 준다.
  - `#synth`로 인스턴스 목표를 하나씩 시험한다.
  - `@`를 붙이고 자동으로 채워져야 할 인자를 일부 직접 채워 보자. 어떤 값이 들어가야 한다고 생각했는지 검토할 수 있다.
  - `set_option trace.Meta.synthInstance true`로 인스턴스 탐색 추적을 켠다.

추적에서는 `no instances for ...` 줄을 찾아보자. `showNested`의 경우 원인을 바로 알려 준다.
-/

/-- error: failed to synthesize
  Show (Nat × Bar)

Hint: Additional diagnostic information may be available using the `set_option diagnostics true` command.
---
trace: [Meta.synthInstance] ❌️ Show (Nat × Bar)
  [Meta.synthInstance] ✅️ new goal Show (Nat × Bar)
    [Meta.synthInstance.instances] #[@instShowProd]
  [Meta.synthInstance.apply] ✅️ apply @instShowProd to Show (Nat × Bar)
    [Meta.synthInstance.tryResolve] ✅️ Show (Nat × Bar) ≟ Show (Nat × Bar)
    [Meta.synthInstance] ✅️ new goal Show Nat
      [Meta.synthInstance.instances] #[instShowNat]
  [Meta.synthInstance.apply] ✅️ apply instShowNat to Show Nat
    [Meta.synthInstance.tryResolve] ✅️ Show Nat ≟ Show Nat
    [Meta.synthInstance.answer] ✅️ Show Nat
  [Meta.synthInstance.resume] ✅️ propagating Show Nat to subgoal Show Nat of Show (Nat × Bar)
    [Meta.synthInstance.resume] size: 1
    [Meta.synthInstance] ✅️ no instances for Show Bar
      [Meta.synthInstance.instances] #[]
  [Meta.synthInstance] result <not-available> -/
#guard_msgs in
set_option trace.Meta.synthInstance true in
#synth Show (Nat × Bar)

/-!
대괄호를 써야 할 자리에 중괄호를 쓰는 것도 이해하기 어려운 오류의 원인이다. 예를 들어 다음과 같다.
-/

/-- error: Invalid field notation: Type of
  OrderTest
is not known; cannot resolve field `le` -/
#guard_msgs (substring := true) in
def maximumBraces {α : Type} [EqTest α] {OrderTest α} (x y : α) :=
  if OrderTest.le x y then y else x

/-!
무엇이 잘못됐을까? `{OrderTest α}`에는 콜론이 없으므로 Lean은 이를 `OrderTest`와 `α`라는 새 변수 두 개의 바인더로
읽는다. 클래스는 전혀 언급되지 않은 셈이고, 정의 안에서 `OrderTest`는 타입을 모르는 변수일 뿐이다. 반면 인스턴스 암묵
바인더 `[OrderTest α]`에는 타입을 적으며 이름은 생략할 수 있다.

### 종료하지 않는 탐색

인스턴스 탐색이 아예 끝나지 않을 때는 더 난감하다. 어떻게 그런 일이 생기고 Lean은 어떻게 대처하는지 살펴보자.

타입 매개변수 `α`와 `β`를 받는 타입클래스를 선언한다. `α`에서 `β`로 가는 아무 함수나 담을 수 있는 단순한 클래스다.
그리고 `Bool`을 `Nat`로 바꾸는 인스턴스와 `Nat`를 `String`으로 바꾸는 인스턴스를 선언한다.
-/

class MyMap (α β : Type) where
  mymap : α → β

instance : MyMap Bool Nat := ⟨fun b => if b then 0 else 42⟩
instance : MyMap Nat String := ⟨fun n => if n ≤ 20 then "Pretty small" else "Pretty big"⟩

def e1 : Nat := MyMap.mymap true
#eval e1
-- ==> 0

def e2 : String := MyMap.mymap (42 : Nat)
#eval e2
-- ==> "Pretty big"

/-!
여기서는 결과 타입을 적어야 한다. `β`가 출력 매개변수가 아니므로 적지 않으면 탐색이 멈춘다.

이 두 인스턴스만으로는 `Bool`에서 `String`으로 자동 변환되지 않는다.
-/

/-- error: failed to synthesize instance of type class
  MyMap Bool String -/
#guard_msgs (substring := true) in
def e3Missing : String := MyMap.mymap false

/-!
`α`에서 `β`로 가는 인스턴스와 `β`에서 `γ`로 가는 인스턴스를 조합하는 범용 인스턴스를 정의해 볼 수 있다. 가운데 타입을
명시해 직접 쓰면 잘 동작한다.
-/

@[instance_reducible] def myMapTrans [MyMap α β] [MyMap β γ] : MyMap α γ :=
  ⟨fun a => MyMap.mymap (MyMap.mymap a : β)⟩

def e3 : String := @MyMap.mymap Bool String (myMapTrans (β := Nat)) false
#eval e3
-- ==> "Pretty big"

/-! 하지만 Lean은 이것을 인스턴스로 만들어 주지 않는다. -/

/-- error: cannot find synthesization order for instance @myMapTrans with type
  {α β γ : Type} → [MyMap α β] → [MyMap β γ] → MyMap α γ
all remaining arguments have metavariables:
  MyMap α ?β
  MyMap ?β γ -/
#guard_msgs in
attribute [local instance] myMapTrans

/-!
인스턴스를 선언하면 Lean은 인스턴스 인자들을 풀 순서를 찾는다. 각 하위 목표에 이르렀을 때 모든 것이 정해져 있어야
한다. 여기서는 목표 `MyMap α γ`가 `β`에 대해 아무것도 말해 주지 않으므로 어느 쪽을 먼저 풀어도 미지수가 남는다. `β`가
`MyMap`의 출력 매개변수였다면 `MyMap α ?β`를 먼저 풀어 정할 수 있었을 것이다. 추이성 인스턴스는 탐색이 끝나지 않는
대표적인 원인인데, 이 검사가 이를 일찍 잡아낸다.

검사를 끄고 무슨 일이 일어나는지 볼 수도 있다.
-/

section
set_option synthInstance.checkSynthOrder false in
attribute [local instance] myMapTrans

def e3Auto : String := MyMap.mymap false
#eval e3Auto
-- ==> "Pretty big"

/-!
이렇게 하면 `Bool`에서 `String`으로 자동 변환할 수 있다. 존재하지 않는 인스턴스를 찾아 달라고 하면 어떻게 될까? 깊이
우선 탐색이라면 끝나지 않는다. `Bool`에서 `List Nat`로 가려고 `Bool`에서 나가는 길을 찾고, 거기서 또 나가는 길을 찾는
일을 되풀이하기 때문이다. 표를 이용한 해석에서는 서로 다른 목표가 유한 개만 나오므로 탐색이 끝난다.
-/

/-- error: failed to synthesize instance of type class
  MyMap Bool (List Nat) -/
#guard_msgs (substring := true) in
def e4 : List Nat := MyMap.mymap false
end

/-!
하지만 목표가 계속 커지면 표도 소용이 없다. 다음 인스턴스는 위의 검사를 통과하지만 쓸 때마다 더 큰 목표가 생기고, 그
목표는 아직 표에 없다.
-/

class Grow (α : Type) where

section
local instance growList [Grow (List α)] : Grow α := ⟨⟩

/-!
Lean은 탐색이 정해진 작업량을 넘으면 포기한다. 한도는 `synthInstance.maxHeartbeats`이고 바꾸지 않으면 20000이다. 더
빨리 실패하도록 여기서는 낮춰 두었다.
-/

/-- error: failed to synthesize
  Grow Nat
(deterministic) timeout at `typeclass`, maximum number of heartbeats (200) has been reached -/
#guard_msgs (substring := true) in
set_option synthInstance.maxHeartbeats 200 in
#synth Grow Nat

end

/-!
#### 연습문제: 별 1개, 표준

`Ping Nat`의 탐색은 끝났는데 `Grow Nat`의 탐색은 정확히 무엇 때문에 끝나지 않는가? 마지막 명령에
`trace.Meta.synthInstance`를 켜고 `#guard_msgs`를 지운 뒤 출력을 살펴보자. 한도를 낮춘 채로 두지 않으면 출력이 매우
길어진다.

## 다른 구조화 방법

큰 프로젝트를 구조화하는 방법이 타입클래스만 있는 것은 아니다. 다음과 같은 대안도 있다.

  - 의존 레코드를 직접 쓰는 방법. 평범한 `structure`를 정의하고 그 값을 명시적으로 넘긴다.
  - 정준 구조(canonical structures). 인스턴스 탐색이 아니라 단일화가 빠진 구조를 채운다. Lean의 `unif_hint` 명령이 이와
    관련이 있다.
  - 모듈과 펑터. 이를 갖춘 언어에서 쓴다. Lean에는 이름 공간과 섹션이 있지만 이름 공간을 인자로 넘길 수는 없다. 그
    역할은 구조체가 맡는다.

지금까지 써 온 예를 첫 번째 방법으로 작성하면 다음과 같다. 동작은 호출하는 쪽이 고르고, 같은 타입에 여러 선택지가 함께
있어도 된다.
-/

structure Shower (α : Type) where
  render : α → String

def plainNat : Shower Nat := ⟨stringOfNat⟩
def starredNat : Shower Nat := ⟨fun n => "*" ++ stringOfNat n ++ "*"⟩

def showOneWith (s : Shower α) (a : α) := "The value is " ++ s.render a

#eval showOneWith plainNat 42
-- ==> "The value is 42"
#eval showOneWith starredNat 42
-- ==> "The value is *42*"

/-!
정준 구조의 입문 자료와 정준 구조를 타입클래스와 비교한 자료는 다음과 같다.

  - Assia Mahboubi와 Enrico Tassi, “Canonical Structures for the working Coq user.” Sandrine Blazy, Christine Paulin,
    David Pichardie 편, ITP 2013, 제4회 Conference on Interactive Theorem Proving, LNCS 7998권, 19–34쪽. 프랑스 렌,
    2013, Springer. https://hal.inria.fr/hal-00816703v1/document
  - Gonthier 외, “How to make ad hoc proof automation less ad hoc”, JFP 23(4), 357–401, 2013. 타입클래스의 약점 몇 가지와
    Mathematical Components 라이브러리가 정준 구조를 쓰는 이유를 설명한다.

타입클래스와 의존 레코드를 비교한 다음 논의도 유용하다.

  - https://stackoverflow.com/questions/29872260/coq-typeclasses-vs-dependent-records

## 전문가의 조언

원서의 저자들은 이 장을 준비하며 타입클래스를 오래 써 온 사람들에게 문제를 예방하고 디버깅하는 요령, 그리고
타입클래스와 모듈·정준 구조 같은 다른 구조화 방법 가운데 무엇을 선택할지 물었다. 원서에는 답변이 거의 그대로 실려
있다. 답변은 다른 증명 보조기를 두고 쓴 것이므로 아래 글은 인용문이 아니다. Lean에도 통하는 내용을 Lean에 맞게 다시
적은 것이며, 예제와 Lean에 관한 설명은 이 판에서 쓴 것이다.

### Matthieu Sozeau의 조언에서

타입클래스 해석이 증명 탐색에 의존한다는 점은 분명 장점이자 단점이다. 오류 메시지는 처음 어떤 문제에서 탐색이
실패했는지만 알려 준다. 무엇이 빠졌는지, 최악의 경우 무엇 때문에 탐색이 끝나지 않는지 알아내려면 대개 해석 단계의 추적
기록을 봐야 한다. 인스턴스의 재귀 구조가 분명하고, 인스턴스를 맞추려고 인덱스의 정의를 펼치는 식으로 계산이 탐색과
뒤섞이지 않으며, 종속된 하위 목표를 만들지 않는다면 사실상 Haskell 98 방식의 인스턴스를 작성하는 셈이어서 비슷한
단순성을 기대할 수 있다.

정의를 펼치는 문제는 Lean에서 쉽게 관찰할 수 있다. 인스턴스 탐색은 평범한 정의를 펼치지 않는다. 그래서 `def`로 정의한
타입은 원래 타입의 인스턴스를 물려받지 못하지만 `abbrev`는 물려받는다.
-/

def Age := Nat
abbrev Count := Nat

/-- error: failed to synthesize
  Show Age -/
#guard_msgs (substring := true) in
#synth Show Age

#synth Show Count
-- ==> instShowNat

/-!
인덱스에 항이 들어가거나 의존성과 계산이 얽히는 경우에는 예상 밖의 실패가 생기면 추적이 필요하다. `#synth` 같은
명령으로 논리 프로그램을 시험해 보면 탐색의 결과를 파악하기 좋다. 우리가 겪는 문제는 논리 프로그래밍에서와 같고, 이런
프로그램을 디버깅하는 만능 해법은 없다.

처음 쓰는 사람이 흔히 겪는 문제는 다음과 같다.

  - 인스턴스 누락. 있어야 할 인스턴스를 예제로 나열한 포괄 테스트로 예방할 수 있다.
  - 탐색의 비종료. 추적 기록을 보면 이해할 수 있다. 대개 추이성이나 대칭성 같은 위험한 인스턴스가 원인이므로 제한하거나
    제거해야 한다.
  - 예상과 다른 인스턴스 선택. 주로 중첩 때문이며 우선순위를 주면 도움이 된다.
-/

-- `Show`의 포괄 테스트.
example : Show (List (Primary × Nat)) := inferInstance
example : Show (Bool × List Bool) := inferInstance

/-!
구조체를 명시적으로 넘기는 방식은 모든 것이 드러난다는 장점이 있다. 모듈을 갖춘 언어에서는 모듈도 그렇다. 다만 추상화
비용이 조금 높다. 같은 타입에 같은 인터페이스의 인스턴스가 여럿 있을 수 있다면 보통 구조체를 직접 넘기는 편이
적합하다. 물론 인덱스를 더 추가해 인스턴스를 구별할 수도 있다.

### John Wiegley의 조언에서

경고가 나지 않아서 겹치는 인스턴스를 쉽게 작성하게 된다. 그래서 추적을 켜고 어느 조회에서 예상과 다른 인스턴스가
선택됐는지 볼 일이 많다. 대개 다음 두 방법 중 하나로 해결된다.

  - 겹치는 인스턴스의 우선순위를 바꾼다.
  - `instance`를 `def`로 바꾼다. 그러면 명시적으로 전달하는 딕셔너리로는 계속 쓸 수 있고 자동 탐색에서는 제외된다.

또 자주 하는 실수가 있다. 임의의 인스턴스에서 동작하는 함수를 작성하려 했는데 인스턴스를 인자로 받는 것을 잊는
것이다. 타입이 변수라면 `missingConstraint`에서 보았듯 오류가 난다. 하지만 구체적인 타입이면 전역에서 찾은
인스턴스로 정해져 버린다.
-/

def renderFixed (n : Nat) := Show.render n

#eval @renderWith ⟨fun _ => "my own format"⟩ 42
-- ==> "my own format"
#eval renderFixed 42
-- ==> "42"

/-!
대개 함수를 사용하려다 지나치게 구체적임을 발견하거나 `pp.explicit`을 켜고 정의를 보고 알게 된다. 긴 식 깊숙한 곳에 그
함수가 있으면 왜 실패하는지 도무지 알기 어렵다. 다른 해결책은 겹칠 수 있는 `instance` 선언이 없도록 직접 관리하는
것이다.

마지막으로 한 클래스에 두 경로로 도달할 때 생기는 악명 높은 ‘다이아몬드 문제’가 있다. 아래 두 클래스가 모두
`HasMethod`를 포함하고, 이 둘을 필드로 갖는 구조체가 필요하다고 하자.
-/

class HasMethod where
  method : Type → Type

class LeftSide extends HasMethod where
class RightSide extends HasMethod where

structure Oops where
  left : LeftSide
  right : RightSide

/-!
`Oops`는 두 `HasMethod`를 참조한다. 둘이 같다는 사실을 알려면 명시적인 증거가 필요하다. 선언의 어디에서도 이를 강제하지
않으며 실제로 다를 수도 있다.
-/

/-- error: Type mismatch
  rfl
has type
  ?m.3 = ?m.3
but is expected to have type
  o.left.toHasMethod = o.right.toHasMethod -/
#guard_msgs (substring := true) in
example (o : Oops) : o.left.toHasMethod = o.right.toHasMethod := rfl

def twoMethods : Oops where
  left := { method := fun _ => Unit }
  right := { method := fun _ => Empty }

example : twoMethods.left.method Nat = Unit := rfl
example : twoMethods.right.method Nat = Empty := rfl

/-!
이 문제가 생기면 서로 다른 부분이 숨겨진 암묵 인자 안에 있다. 그래서 가설과 목표가 똑같아 보이는데도 맞지 않는다.
분명해 보이는 일이 뜻대로 되지 않을 때마다 `pp.explicit`을 켜 보는 습관이 금방 생긴다.

공유하는 부분을 매개변수로 두는 식으로 인덱스를 써서 우회할 수 있다.
-/

class LeftOver (M : HasMethod) where
class RightOver (M : HasMethod) where
class BothOver (M : HasMethod) extends LeftOver M, RightOver M

/-!
여러 경로로 상속될 가능성이 있는 클래스만 이렇게 인덱스로 올리면 된다.

Lean에서는 더 쉬운 해결책이 있을 때가 많다. 한 클래스가 공통 조상을 가진 두 클래스를 확장(`extends`)하면 Lean은 겹치는
부분을 알아보고 조상의 필드를 한 번만 저장한다. 그러면 두 경로가 정의상 일치한다.
-/

class BothSides extends LeftSide, RightSide

example (b : BothSides) : b.toLeftSide.toHasMethod = b.toRightSide.toHasMethod := rfl

/-!
### Michael Soegtrop의 조언에서

일부 타입클래스에는 암묵적 매개변수가 있다. 중첩이 얕으면 잘 동작하지만 깊어지면 단일화가 오래 걸리고 오류 메시지를
이해하기 어려워진다. 또 증명의 뒷부분에 가서 같은 타입클래스의 서로 다른 매개변수 사이에 특정 관계가 필요해질 수 있다.
최초 탐색 때 이 관계가 명시되지 않았다면 조건에 맞는 인스턴스가 있는데도 맞지 않는 것을 선택할 수 있다. 대개는 암묵적
매개변수 몇 개를 직접 지정하고 특히 서로의 관계를 명시하면 해결된다. 무엇이 실제로 일어나는지 파악하기 쉬워진다는 장점도
있다.

### Abhishek Anand의 조언에서

타입클래스가 하는 일은 증명 탐색으로 일부 암묵적 인자를 추론하는 것뿐이다. 그 바탕이 되는 모듈화 장치, 곧 생성자가
하나인 귀납 타입은 어차피 있다. 타입클래스는 인자를 더 많이 생략하게 해 장황함을 줄일 뿐이다. 증명 탐색에 의존하면
결과를 예측하기 어렵다는 문제가 따르므로 탐색을 제어하는 방법을 익히는 것이 유용하다. Lean을 다룬 책은 아니지만
Chlipala의 _Certified Programming with Dependent Types_(CPDT) 13장이 좋은 배경 지식이 될 수 있다. 해석이 암묵적 인자를
결정하지 못하면 인자의 일부나 전부를 직접 넘길 수 있다는 점도 기억할 만하다. 인자 하나만 알려 줘도 나머지를 전부
추론하기에 충분한 단서가 될 때가 많다.

여러 연산을 묶을지도 설계할 때 결정해야 한다. 다음 논문은 묶지 않는 방식을 설득력 있게 설명한다. Bas Spitters와 Eelis
Van Der Weegen, “Type Classes for Mathematics in Type Theory.” MSCS 21, 특별호 04 (2011), 795–825.
doi:10.1017/S0960129511000119. https://arxiv.org/pdf/1102.1323v1.pdf

묶지 않는 방식을 선호할 이유가 하나 더 있다. 흔히 앞으로 필요할 모든 연산과 정확성 조건을 전부 인터페이스 하나에 넣고
라이브러리의 모든 항목이 이를 매개변수로 받게 한다. 이렇게 묶으면 인터페이스의 연산 하나만 빠져도, 실제로 그 연산을
쓰지 않는 부분까지 포함해 라이브러리의 어느 부분도 사용할 수 없다. 묶지 않는 방식에서는 섹션과 `variable`로 정의가 실제
사용하는 항목에만 의존하게 할 수 있다. 위의 `sameThree`가 `OrderTest` 인자를 받지 않은 것이 그 예다. 정리에서는 조금 더
주의해야 한다. Lean은 정리의 명제만 보고 포함할 변수를 정하며, 거기 나오는 타입에 붙은 클래스 제약을 함께 넣는다.
증명에 필요하지 않으면 린터가 이를 빼는 `omit` 명령을 제안한다.
-/

section
variable {α : Type} [EqTest α] [OrderTest α]

omit [OrderTest α] in
theorem sameThree_comm [EqDec α] (x y z : α) (h : sameThree x y z = true) : sameThree z y x = true := by
  simp only [sameThree, Bool.and_eq_true, EqDec.eqb_eq] at h ⊢
  exact ⟨h.2.symm, h.1.symm⟩
end

#check @sameThree_comm
-- ==> @sameThree_comm : ∀ {α : Type} [inst : EqTest α] [EqDec α] (x y z : α), sameThree x y z = true → sameThree z y x = true

/-!
## 더 읽을거리

Haskell 타입클래스의 기원에 관해서는 다음 논문을 참고한다.

Lean의 타입클래스에 관한 자료는 다음과 같다.

타입 이론에 바탕을 둔 다른 증명 보조기의 타입클래스에 관한 자료는 다음과 같다.

  - 위에서 인용한 Castéran과 Sozeau의 “Gentle Introduction”과
    Sozeau가 펜실베이니아 대학교에서 발표한 강연 슬라이드. 이 장의 원서를 작성할 때 참고한 자료다.
    https://www.cis.upenn.edu/~bcpierce/courses/670Fall12/slides.pdf

Haskell의 타입클래스를 설명하는 여러 입문 자료 중 일부다.

  - https://en.wikibooks.org/wiki/Haskell/Classes_and_types
  - http://learnyouahaskell.com/types-and-typeclasses
  - http://learnyouahaskell.com/making-our-own-types-and-typeclasses
-/

end SoftwareFoundation.QC.Typeclasses
