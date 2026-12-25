import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

/-!
# 타입이 있는 명령형 언어 사례 연구
-/

namespace SoftwareFoundation.QC.TImp

open SoftwareFoundation.QC.QuickChickInterface

/-!
앞 장에서 무작위 테스트의 기초를 익혔으니 좀 더 현실적인 사례를 살펴보자. _Logical Foundations_에서 소개한 간단한 명령형
언어 Imp에 타입을 추가해 본다.

이전 Imp에서는 불리언 식과 산술식을 문법부터 구분했다. 한 타입은 불리언 식만, 다른 타입은 산술식만 나타낸다. 변수도
산술식에서만 쓸 수 있어 수만 저장한다. _Typed Imp_(TImp)에서는 식 문법을 하나로 합쳐 변수가 수나 불리언을 가리킬 수 있게
한다. 대신 프로그램 전체에서 각 변수가 한 타입의 값만 가리키는, 타입이 올바른 식과 프로그램의 개념을 도입한다. TImp의 연산
의미론은 부분 평가 함수로 정의한다. 통합 문법으로는 `0 + true`처럼 뜻이 통하지 않는 식도 쓸 수 있기 때문이다.

함수형 프로그래밍에서는 흔히 “타입이 올바른 프로그램은 잘못된 상태에 빠지지 않는다”라고 한다. TImp에서도 마찬가지다.
TImp의 건전성은 타입이 올바른 식과 프로그램을 평가하면 항상 성공한다는 성질로 표현한다.

테스트 관점에서 건전성이 흥미로운 이유는 조건부 성질이기 때문이다. 앞 장에서 보았듯 이런 성질을 효과적으로 검사하려면 전용
생성기가 필요하다. 이 장에서는 `QC` 장에서 배운 기법을 확장해 타입이 올바른 식과 프로그램을 생성한다. 생성기와 짝을 이루는
문제로, 불변조건을 보존하는 전용 축소기가 왜 필요한지도 살펴본다.

이 장의 초판에 중요한 기여를 해 준 Nicolas Koh에게 감사한다.

이 장에 인용한 `#checkQC`와 `#sampleQC`의 출력에서는 Lean이 생성자 이름 앞에 붙이는 이름 공간
`SoftwareFoundation.QC.TImp`와 `...QuickChickInterface`를 생략했다.

## 식별자, 타입, 문맥

### 식별자

TImp 식별자는 자연수를 감싸는 별도의 타입으로 정의한다. `deriving` 절로 식별자의 동등성을 판정하는 방법과 출력기를 얻는다.
-/

structure Id where
  index : Nat
  deriving DecidableEq, Repr

/-!
식별자에는 `fresh` 연산이 필요하다. 식별자의 유한 집합이 주어졌을 때 집합 안의 어떤 식별자와도 다른 새 식별자를 만드는
연산이다. `Id`의 리스트에서 새 `Id`를 만들려면 리스트의 최댓값보다 1 큰 수를 쓰면 된다.
-/

def fresh (ids : List Id) : Id := ⟨1 + (ids.map Id.index).foldr Nat.max 0⟩

/-!
TImp의 식별자는 아무 자연수나 뽑아서 만들지 않는다. 보통 식별자 집합을 만들거나 주어진 집합에서 식별자 하나를 골라야 한다.
집합을 리스트로 나타내면 빈 리스트에서 출발해 서로 다른 식별자 `n`개를 재귀적으로 만들 수 있다. 하나를 뽑을 때는 `elems`
조합기를 쓴다.
-/

def getFreshIds : Nat → List Id → List Id
  | 0, ids => ids
  | n+1, ids => getFreshIds n (fresh ids :: ids)

#eval getFreshIds 3 []
-- ==> [{ index := 3 }, { index := 2 }, { index := 1 }]

/-!
#### 연습문제: 별 2개, 표준 (genId)

`elems` 조합기와 `getFreshIds`를 사용해 `Id`의 생성기를 작성해 보자. `Gen` 타입클래스로도 쓸 수 있게 하려면 그 뒤에
`instance : Gen Id := ⟨genId⟩`를 적는다.
-/

def genId : G Id := by sorry

/-!
`Id`에 대한 `shrink`를 어떻게 정의할지는 이 장의 뒤에서 식별자를 실제로 쓸 때 살펴본다. 지금은 `Shrink` 인스턴스가
아무것도 축소하지 않도록 둔다.
-/

instance : Shrink Id := ⟨fun _ => []⟩

/-!
### 타입

TImp의 타입을 나타내는 자료형은 다음과 같다. TImp의 값은 불리언과 자연수 두 종류다.
-/

inductive Ty where
  | bool | nat
  deriving DecidableEq, Repr

/-!
테스트에서 `Ty`를 사용하려면 생성기와 축소기도 필요하다. `QC` 장에서 생성기를 직접 작성하는 법을 보았다. `Ty`의 생성기는
한 줄이면 된다.
-/

instance : Gen Ty := ⟨elems .bool [.bool, .nat]⟩

/-!
단순한 귀납 타입에서는 이 과정을 대부분 자동화할 수 있다는 것도 보았다. `deriveQC` 명령은 생성기와 축소기를 인스턴스까지
함께 정의한다. `Ty`에 쓰면 함수 `TyQCGenerate`와 `TyQCShrink`가 만들어진다. `Gen.arbitrary`는 여전히 직접 작성한
인스턴스를 쓴다.
-/

deriveQC Ty

#check (TyQCGenerate : Nat → G Ty)
#check (TyQCShrink : Ty → List Ty)

/-!
### 리스트로 구현한 맵

타입 환경과 뒤에서 볼 상태를 나타내려면 식별자로 값을 찾는 맵이 필요하다. _Software Foundations_의 Imp에서 쓴 함수 기반
표현은 테스트에 불편하다. 맵의 정의역을 가져오고 원소를 순회해 누적 연산을 하고 두 맵의 동등성을 검사해야 하는데, 식별자를
받는 임의의 함수에 대해서는 어느 것도 계산할 수 없다. 따라서 `Id`를 키로 쓰는 간단한 리스트 기반 맵을 도입한다.

필요한 연산은 다음과 같다.

  - `mapEmpty`는 빈 맵을 만든다.
  - `mapGet`은 원소에 연결된 값이 있는지 찾아본다.
  - `mapSet`은 원소에 연결된 값을 갱신한다.
  - `mapDom`은 맵의 키 리스트를 구한다.

맵은 단순한 연관 리스트로 구현한다. 같은 키를 가진 쌍이 여러 개면 맨 앞에 있는 쌍의 값을 쓴다. 따라서 뒤쪽에 있는 바인딩은
앞의 바인딩에 가려질 수 있다.
-/

abbrev Map (α : Type) := List (Id × α)

/-!
빈 맵은 빈 리스트다.
-/

def mapEmpty : Map α := []

/-!
식별자 `x`의 값을 찾으려면 리스트를 앞에서부터 순회해 키가 `x`와 같은 첫 번째 쌍을 찾으면 된다.
-/

def mapGet (x : Id) : Map α → Option α
  | [] => none
  | (y, a) :: m => if x = y then some a else mapGet x m

/-!
식별자의 값을 갱신할 때는 새 바인딩을 리스트 맨 앞에 붙인다.
-/

def mapSet (m : Map α) (x : Id) (v : α) : Map α := (x, v) :: m

/-!
맵의 정의역은 그 맵에 들어 있는 키의 리스트다.
-/

def mapDom (m : Map α) := m.map Prod.fst

/-!
다음으로 간단한 관계 `boundTo m x a`를 정의한다. `m`에서 식별자 `x`에 연결된 값이 `a`일 때, 그리고 그때에만 성립한다.
-/

def boundTo (m : Map α) (x : Id) (a : α) : Prop := mapGet x m = some a

/-!
### `boundTo` 판정하기 (선택)

이제 `m`, `x`, `a`가 주어졌을 때 `boundTo m x a`가 성립하는지 판정할 수 있다. Lean은 인스턴스를 찾을 때 `boundTo`의
정의를 펼치지 않으므로 이 사실을 스스로 알아내지는 못한다. 하지만 `boundTo m x v`가 등식 `mapGet x m = some v`일 뿐이라고
알려 주면, `α`의 동등성을 판정할 수 있을 때 나머지는 옵션의 동등성에 대한 인스턴스가 처리한다. `inferInstanceAs`는 우리가
지정한 타입의 인스턴스를 찾아 필요한 타입의 인스턴스로 쓴다.
-/

instance [DecidableEq α] (m : Map α) (x : Id) (v : α) : Decidable (boundTo m x v) :=
  inferInstanceAs (Decidable (mapGet x m = some v))

/-!
### 문맥

TImp의 타입 문맥은 식별자를 타입에 대응시키는 맵이다.
-/

abbrev Context := Map Ty

/-!
문맥 `ctx`와 타입 `t`가 주어졌을 때 `ctx`에서 `t`에 연결된 식별자 하나를 무작위로 생성해 보자.

`List.filter`로 `ctx`에서 타입이 `t`인 원소만 남기고 각 쌍에서 이름만 가져온다. `elems`는 이 이름들 가운데 하나를 무작위로
뽑는다. 조건을 만족하는 원소가 하나도 없을 수 있으므로 결과는 `Option`이고, `elems`의 기본값으로 `none`을 쓴다.
-/

def genTypedIdFromContext (ctx : Context) (t : Ty) : G (Option Id) :=
  elems none ((ctx.filter (fun p => decide (p.2 = t))).map (fun p => some p.1))

/-!
타입 문맥 자체도 생성해야 한다. 문맥의 크기인 자연수 `n`이 주어지면 서로 다른 식별자 `n`개로 정의역을 만들고, `vectorOf`와
`Ty`의 `Gen` 인스턴스로 임의의 타입 `n`개를 만든다. 그다음 `List.zip`으로 식별자와 타입을 짝지어 리스트 기반 맵을 얻는다.
-/

def genContext (n : Nat) : G Context := do
  let ts ← vectorOf n Gen.arbitrary
  pure ((getFreshIds n []).zip ts)

/-!
## 식

이제 TImp의 식 문법을 소개할 차례다. 원래 Imp는 산술식과 불리언 식을 서로 다른 타입으로 구분했고, 변수는 자연수만 가리킬 수
있었다. TImp에서는 변수에 불리언 값도 허용하고 모든 식을 하나의 타입 `Exp`로 합친다.
-/

inductive Exp where
  | var (x : Id)
  | num (n : Nat)
  | plus (a b : Exp) | minus (a b : Exp) | mult (a b : Exp)
  | litTrue | litFalse
  | eq (a b : Exp) | le (a b : Exp) | neg (a : Exp) | and (a b : Exp)
  deriving Repr, DecidableEq

/-!
### 타입이 있는 식

다음 귀납적 관계는 식이 주어진 타입을 갖는 조건을 나타낸다. 규칙은 단순하다. 변수의 경우 `boundTo`를 사용해 타입 문맥에서
그 변수가 가리키는 타입을 찾는다.
-/

inductive Typing (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → Typing ctx (.var x) t
  | num (n) : Typing ctx (.num n) .nat
  | plus {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.plus a b) .nat
  | minus {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.minus a b) .nat
  | mult {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.mult a b) .nat
  | litTrue : Typing ctx .litTrue .bool
  | litFalse : Typing ctx .litFalse .bool
  | eq {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.eq a b) .bool
  | le {a b} : Typing ctx a .nat → Typing ctx b .nat → Typing ctx (.le a b) .bool
  | neg {a} : Typing ctx a .bool → Typing ctx (.neg a) .bool
  | and {a b} : Typing ctx a .bool → Typing ctx b .bool → Typing ctx (.and a b) .bool

/-!
타입 관계의 규칙은 대부분 표준적이지만 `.eq`의 규칙에서는 한 가지 선택이 필요하다. 위의 생성자 `Typing.eq`는 Imp에서처럼
동등성 검사의 두 인자를 모두 산술식으로 제한한다. 그래야 이 장의 나머지 설명이 조금 단순해진다. 불리언끼리의 동등성 검사도
허용할 수 있는데, 이 장 끝의 연습문제로 남겨 둔다.

TImp에서는 타입을 판정할 수 있다. 식 `e`, 문맥 `ctx`, 타입 `t`가 주어지면 `Typing ctx e t`가 성립하는지 결정할 수 있다는
뜻이다. 이를 보이는 가장 쉬운 방법은 타입 검사기를 작성하고 그것이 관계와 일치함을 증명하는 것이다. 식의 타입은 많아야
하나이므로 검사기에서 바로 계산할 수 있다. `inferTy ctx e`는 `e`의 타입을 돌려주고, `e`의 타입이 올바르지 않으면 `none`을
돌려준다.
-/

def checkBinary (want result : Ty) (a b : Option Ty) : Option Ty :=
  if a = some want ∧ b = some want then some result else none

def inferTy (ctx : Context) : Exp → Option Ty
  | .var x => mapGet x ctx
  | .num _ => some .nat
  | .plus a b | .minus a b | .mult a b => checkBinary .nat .nat (inferTy ctx a) (inferTy ctx b)
  | .litTrue | .litFalse => some .bool
  | .eq a b | .le a b => checkBinary .nat .bool (inferTy ctx a) (inferTy ctx b)
  | .neg a => if inferTy ctx a = some .bool then some .bool else none
  | .and a b => checkBinary .bool .bool (inferTy ctx a) (inferTy ctx b)

/-!
`HasType`은 `Typing`과 같은 내용을 타입 검사기로 표현한다. 계산하거나 다시 쓰기에 이용할 진술에서는 이쪽이 편하다.
-/

def HasType (ctx : Context) (e : Exp) (t : Ty) : Prop := inferTy ctx e = some t

/-!
이제 둘이 일치함을 증명하자. 증명 세부 사항에 관심이 없다면 다음 연습문제로 건너뛰어도 좋다.

한 방향은 타입 유도에 대한 간단한 귀납법이다. `simp_all`이 귀납 가설을 이용해 검사기의 결과를 계산한다.
-/

theorem inferTy_of_typing (h : Typing ctx e t) : inferTy ctx e = some t := by
  induction h <;> simp_all [inferTy, checkBinary, boundTo]

/-!
반대 방향에서는 `checkBinary`가 언제 성공하는지 알아야 한다. 두 입력의 타입이 모두 규칙에 맞을 때, 그리고 그때에만
성공한다. 그러면 식에 대한 귀납법으로 증명할 수 있다. 이항 연산의 경우마다 이 보조정리가 성공한 검사를 타입 규칙의 두
전제로 바꾼다.
-/

private theorem checkBinary_eq_some {need out t : Ty} {l r : Option Ty} :
    checkBinary need out l r = some t ↔ l = some need ∧ r = some need ∧ out = t := by
  unfold checkBinary
  split <;> simp_all

theorem typing_of_inferTy (e : Exp) {t : Ty} (h : inferTy ctx e = some t) : Typing ctx e t := by
  induction e generalizing t with
  | var x => exact .var h
  | num n => simp [inferTy] at h; subst t; exact .num n
  | litTrue => simp [inferTy] at h; subst t; exact .litTrue
  | litFalse => simp [inferTy] at h; subst t; exact .litFalse
  | neg e ih =>
    simp only [inferTy] at h
    split at h
    next ht => cases h; exact .neg (ih ht)
    next => contradiction
  | plus a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .plus (ha l) (hb r)
  | minus a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .minus (ha l) (hb r)
  | mult a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .mult (ha l) (hb r)
  | eq a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .eq (ha l) (hb r)
  | le a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .le (ha l) (hb r)
  | and a b ha hb =>
    obtain ⟨l,r,rfl⟩ := checkBinary_eq_some.mp h
    exact .and (ha l) (hb r)

theorem hasType_iff_typing {ctx : Context} {e : Exp} {t : Ty} : HasType ctx e t ↔ Typing ctx e t :=
  ⟨typing_of_inferTy e, inferTy_of_typing⟩

/-!
`Decidable` 인스턴스는 타입 검사기를 실행하고 결과에 따라 두 정리 중 하나를 쓴다.
-/

instance (ctx : Context) (e : Exp) (t : Ty) : Decidable (Typing ctx e t) :=
  if h : inferTy ctx e = some t then isTrue (typing_of_inferTy e h)
  else isFalse (fun derivation => h (inferTy_of_typing derivation))

example : Typing [(⟨1⟩, .nat)] (.eq (.var ⟨1⟩) (.num 0)) .bool := by decide
example : ¬ Typing [] (.plus (.num 0) .litTrue) .nat := by decide

/-!
#### 연습문제: 별 3개, 표준 (arbitraryExp)

주어진 크기의 임의의 식을 타입은 따지지 않고 만드는 생성기 `arbitraryExp`를 작성해 보자. 직접 작성해도 되고
`deriveQC Exp`를 써도 된다. 후자에는 `Id`의 `Gen` 인스턴스가 필요하다. 타입이 올바른 식을 얼마나 잘 생성하는지 알아보기
위해 조건부 성질 `condProp`을 작성한다. 식의 타입이 올바르다는 사전조건을 두고 결론은 항상 참이 되도록 한 뒤, 다음과 같이
검사해 보자.

```
#eval runReport { maxSize := 3 } (mkStdGen 0) condProp
```

이 방식은 모든 생성기의 최대 크기를 기본값인 `7` 대신 `3`으로 설정한다. `runReport`는 크기 0부터 시작해 최대 크기까지 서서히
올리고 다시 처음부터 반복한다. 상한을 바꾸면 어떻게 될까?
-/

def arbitraryExp (size : Nat) : G Exp := by sorry

def condProp : Checker := by sorry

/-!
### 타입이 올바른 식 생성하기

식을 생성한 뒤 `Typing`으로 걸러 내는 대신, 주어진 문맥에서 타입이 올바른 식만 직접 만들어 보자.

조건부 생성기는 내부에서 잘못된 선택을 해 실패할 가능성을 나타내려고 흔히 `Option`을 반환한다. 예를 들어 `.nat` 타입의 식을
만들기로 하고 변수를 선택했는데 문맥이 비어 있거나 불리언 변수만 있다면 생성할 수 없다.

`G (Option ...)` 형태의 생성기를 둘 이어 붙이려면 첫 번째 생성기를 실행한 뒤 결과를 검사해 `some`일 때만 두 번째 생성기를
적용한다. 자주 쓰이는 패턴이라 라이브러리에 `bindGenOpt` 함수가 있다.
-/

#check (bindGenOpt : G (Option Id) → (Id → G (Option Exp)) → G (Option Exp))

/-!
이제 타입이 올바른 식의 생성기를 만들어 보자. 생성 과정의 입력은 `ctx`와 `t`이고, 생성할 식의 깊이를 제어하는 크기
매개변수도 받는다. 즉, 크기를 받는 생성기를 정의한다.

작은 부분부터 조합해 복잡한 생성기를 만드는 방법을 보기 위해 `Typing`의 첫 번째 생성자만 가진 작은 관계에서 시작하자.
-/

namespace TypePlayground1
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
end TypePlayground1

/-!
`HasType ctx e t`를 만족하는 `e`를 생성하려면 생성자 하나를 고른 뒤 그 전제들을 만족할 값을 만들어야 한다. 여기서는
생성자가 하나뿐이다. `ctx`와 `t`로 `HasType.var`를 만족시키려면 `boundTo ctx x t`를 만족하는 `x`가 필요하다. 이 생성기는
이미 있으니 결과를 `.var`로 감싸기만 하면 된다.
-/

def genTypedEVar (ctx : Context) (t : Ty) : G (Option Exp) :=
  Option.map Exp.var <$> genTypedIdFromContext ctx t

/-!
이제 앞의 타입 관계에 타입 판단을 전제로 요구하지 않는 `Typing`의 생성자를 모두 추가해 보자. 이 생성자들이 최종 생성기의
기본 경우가 된다.
-/

namespace TypePlayground2
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
  | num (n) : HasType ctx (.num n) .nat
  | litTrue : HasType ctx .litTrue .bool
  | litFalse : HasType ctx .litFalse .bool
end TypePlayground2

/-!
`HasType.var`를 만족하는 값은 `genTypedEVar`로 만들 수 있다. 다른 규칙은 입력 타입 `t`에 대해 패턴 매칭해야 한다.
`HasType.num`은 `t`가 `.nat`일 때만, `HasType.litTrue`와 `HasType.litFalse`는 `t`가 `.bool`일 때만 쓸 수 있기 때문이다. 쓸
수 있는 생성기를 가중치와 함께 리스트로 모은다.
-/

def genBase (ctx : Context) (t : Ty) : List (Nat × G (Option Exp)) :=
  let variableChoice := (Option.map Exp.var) <$> genTypedIdFromContext ctx t
  let constants : List (Nat × G (Option Exp)) := match t with
    | .nat => [(2, (fun (n : Nat) => some (Exp.num n)) <$> Gen.arbitrary)]
    | .bool => [(1, pure (some .litTrue)), (1, pure (some .litFalse))]
  (2, variableChoice) :: constants

def genBaseUnweighted (ctx : Context) (t : Ty) := (genBase ctx t).map Prod.snd

/-!
이제 실패할 수 있는 여러 생성기를 담은 리스트를 하나의 생성기로 합칠 차례다. 균등하게 고르는 `oneOf`를
`genBaseUnweighted ctx t`에 쓰거나, 가중치가 있는 리스트에 `frequency`를 써도 된다. 여기서는 대신 `backtrack`을 쓴다. 이
조합기는 `List (Nat × G (Option α))` 타입의 인자를 받는다.

`backtrack`은 `frequency`와 같이 가중치에 따라 생성기 하나를 선택한다. 다만 고른 생성기가 `none`을 반환하면 그 생성기를
제외하고 다른 생성기를 고른다. 하나가 성공하거나 모든 후보가 소진될 때까지 반복한다. 이를 이용하면 기본 경우의 생성기를
다음처럼 쓸 수 있다.
-/

def genHasType2 (ctx : Context) (t : Ty) := backtrack (genBase ctx t)

/-!
빈 문맥에는 변수가 없지만 `backtrack`은 언제나 상수로 넘어간다.
-/

#eval sample (genHasType2 [] .bool) (mkStdGen 0) 5
-- ==> [some (Exp.litTrue),
--  some (Exp.litTrue),
--  some (Exp.litTrue),
--  some (Exp.litFalse),
--  some (Exp.litFalse)]

/-!
재귀 규칙을 처리하는 방법을 보기 위해 이번에는 변수와 덧셈만 있는 세 번째 부분 관계를 살펴보자.
-/

namespace TypePlayground3
inductive HasType (ctx : Context) : Exp → Ty → Prop where
  | var {x t} : boundTo ctx x t → HasType ctx (.var x) t
  | plus {a b} : HasType ctx a .nat → HasType ctx b .nat → HasType ctx (.plus a b) .nat
end TypePlayground3

/-!
`.plus` 노드를 포함한 타입 유도는 이진 트리이므로 종료를 보장하려면 크기 매개변수가 필요하다. 기본 경우인 `HasType.var`는
앞에서처럼 `genTypedEVar`로 처리한다. 재귀 경우에는 변수나 덧셈의 생성을 시도할 수 있다. 후자는 입력 타입 `t`가 `.nat`일
때만 적용되므로 다시 `t`에 대해 패턴 매칭한다. 보조 함수 `genBinary`는 두 피연산자를 생성해 합친다.
-/

private def genBinary (ctor : Exp → Exp → Exp) (g : G (Option Exp)) : G (Option Exp) :=
  bindGenOpt g fun l => bindGenOpt g fun r => pure (some (ctor l r))

def genHasType3 : Nat → Context → Ty → G (Option Exp)
  | 0, ctx, t => genTypedEVar ctx t
  | n+1, ctx, t =>
    let base := [(1, genTypedEVar ctx t)]
    match t with
    | .bool => backtrack base
    | .nat => backtrack (base ++ [(n+1, genBinary .plus (genHasType3 n ctx .nat))])

/-!
지금까지의 내용을 합치면 타입이 올바른 식을 만드는 완전한 생성기를 얻는다. 재귀적인 선택지의 가중치는 `n + 1`이므로 크기가
클수록 기본 경우보다 자주 뽑힌다.
-/

def genExpTypedSized : Nat → Context → Ty → G (Option Exp)
  | 0, ctx, t => backtrack (genBase ctx t)
  | n+1, ctx, t =>
    let numbers := genExpTypedSized n ctx .nat
    let bools := genExpTypedSized n ctx .bool
    let recursiveChoices : List (G (Option Exp)) := match t with
      | .nat => [genBinary .plus numbers, genBinary .minus numbers, genBinary .mult numbers]
      | .bool => [genBinary .eq numbers, genBinary .le numbers,
          (Option.map Exp.neg) <$> bools, genBinary .and bools]
    backtrack (genBase ctx t ++ recursiveChoices.map (fun g => (n+1, g)))

/-!
복잡한 생성기를 작성할 때는 의도한 값이 나오는지도 검사해 두는 편이 좋다. 예를 들어 `genExpTypedSized`가 반환하는 식은 항상
타입이 올바를 것으로 기대한다. 이런 성질은 `forAll`로 표현할 수 있다. 변수가 네 개인 문맥과 크기가 3인 식을 쓴다.
-/

def genTypedHasType : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => true
    | some e => decide (inferTy ctx e = some t)

#checkQC genTypedHasType using 3
-- ==> { result := RunResult.passed 10000 0, counts := [] }

/-!
이 검사는 `none`도 받아들인다. 생성에 실패했다고 해서 타입이 틀린 식이 나온 것은 아니기 때문이다. 사실 기본 경우에 항상
상수가 있으므로 `none`은 나오지 않아야 한다. 아래의 `shrinkTypedHasType` 검사에서 이 점도 확인한다.
-/

/-!
## 값과 상태

### 값

_Logical Foundations_의 Imp에서는 변수가 자연수만 가리켰으므로 상태는 식별자를 `Nat`로 보내는 맵이었다. 이제 불리언도
담으려면 두 종류를 모두 포함하는 `Value` 타입이 필요하다.
-/

inductive Value where
  | nat (n : Nat)
  | bool (b : Bool)
  deriving Repr, DecidableEq

/-!
값의 타입은 하나로 정해지므로 값의 타입 관계 대신 함수를 쓸 수 있다. 명제 `valueTy v = t`는 `v`의 타입이 `t`라는 뜻이고,
`Ty`의 동등성을 판정할 수 있으므로 이 명제도 판정할 수 있다.
-/

def valueTy : Value → Ty
  | .nat _ => .nat
  | .bool _ => .bool

/-!
주어진 타입의 값을 만드는 생성기도 쉽게 정의할 수 있다.
-/

def genTypedValue : Ty → G Value
  | .nat => Value.nat <$> Gen.arbitrary
  | .bool => Value.bool <$> Gen.arbitrary

/-!
이 생성기는 단순해서 테스트할 필요도 없다. 어떤 크기와 시드에서도 요청한 타입의 값을 반환한다는 사실을 증명할 수 있다.
-/

theorem genTypedValue_sound (t : Ty) (n : Nat) (seed : StdGen) :
    valueTy ((genTypedValue t).run n seed) = t := by cases t <;> rfl

/-!
### 상태

TImp의 상태는 식별자를 값에 대응시키는 맵이다.
-/

abbrev State := Map Value

/-!
이제 어떤 상태가 문맥에서 올바른 타입을 갖는지 나타내는 귀납적 관계를 도입한다. 즉, 상태의 모든 변수가 문맥에서 요구하는
타입의 값에 연결되는지를 표현한다.

이 관계는 원소별로 정의한다. 빈 상태는 빈 문맥에서만 타입이 올바르다. 비어 있지 않은 상태에서는 첫 식별자에 맞는 타입의 값이
연결되어야 하고 남은 상태도 남은 문맥에서 타입이 올바라야 한다.
-/

inductive WellTypedState : Context → State → Prop where
  | empty : WellTypedState [] []
  | cons {ctx st x t v} : valueTy v = t → WellTypedState ctx st →
      WellTypedState ((x, t) :: ctx) ((x, v) :: st)

/-!
이 관계를 판정할 때도 계산할 수 있는 것을 찾는다. 상태의 타입이 올바른 문맥은 각 값을 그 타입으로 바꾸어 얻는 문맥
하나뿐이다. 따라서 그 문맥을 주어진 문맥과 비교하면 된다.
-/

def canonicalState (st : State) : Context := st.map fun (x,v) => (x, valueTy v)

theorem wellTypedState_iff (ctx : Context) (st : State) :
    WellTypedState ctx st ↔ canonicalState st = ctx := by
  constructor
  · intro h
    induction h with
    | empty => rfl
    | cons hv _ ih => simp_all [canonicalState]
  · intro h
    subst ctx
    induction st with
    | nil => exact .empty
    | cons p rest ih => exact .cons rfl ih

instance (ctx : Context) (st : State) : Decidable (WellTypedState ctx st) :=
  if h : canonicalState st = ctx then isTrue ((wellTypedState_iff ctx st).mpr h)
  else isFalse (fun typed => h ((wellTypedState_iff ctx st).mp typed))

/-!
주어진 문맥 `ctx`에서 타입이 올바른 상태를 생성하기 위해 `List.mapM`을 쓴다. 이 함수는 문맥을 순회하며 각 쌍 `(x, t)`마다
생성기를 실행하고 결과를 리스트로 모은다. 각 쌍의 생성기는 해당 타입의 임의 값을 만든다.
-/

def genWellTypedState (ctx : Context) : G State :=
  ctx.mapM fun (x,t) => do pure (x, ← genTypedValue t)

/-!
## 평가

평가 함수는 상태와 식을 받아 값이 있을 수도, 없을 수도 있는 결과를 반환한다. 예를 들어 불리언에 덧셈을 적용하는 동적 타입
오류를 만나면 `none`을 반환할 수 있다. 보조 함수 `onNats`는 두 수에 연산을 적용하고 다른 값이 오면 실패한다.
-/

private def onNats (f : Nat → Nat → Value) : Option Value → Option Value → Option Value
  | some (.nat x), some (.nat y) => some (f x y)
  | _, _ => none

def eval (st : State) : Exp → Option Value
  | .var x => mapGet x st
  | .num n => some (.nat n)
  | .plus a b => onNats (fun x y => .nat (x+y)) (eval st a) (eval st b)
  | .minus a b => onNats (fun x y => .nat (x-y)) (eval st a) (eval st b)
  | .mult a b => onNats (fun x y => .nat (x*y)) (eval st a) (eval st b)
  | .litTrue => some (.bool true)
  | .litFalse => some (.bool false)
  | .eq a b => onNats (fun x y => .bool (x == y)) (eval st a) (eval st b)
  | .le a b => onNats (fun x y => .bool (decide (x ≤ y))) (eval st a) (eval st b)
  | .neg a => match eval st a with
    | some (.bool b) => some (.bool (!b))
    | _ => none
  | .and a b => match eval st a, eval st b with
    | some (.bool v), some (.nat _) => some (.bool (!v))
    | _, _ => none

/-!
평가 함수에는 일부러 단순한 오류 하나를 넣어 두었다. 테스트로 찾아낼 것이므로 아직은 찾아보지 말자. 이런 변이를 체계적으로
도입하고 자동으로 검사하는 방법은 `QuickChickTool` 장에서 살펴본다.

타입 건전성이란 타입 `t`인 식 `e`와 타입이 올바른 상태 `st`가 주어졌을 때 `st`에서 `e`를 평가하면 절대 실패하지 않는다는
성질이다. 참인지 아직 모르므로 정리가 아니라 정의로 적는다.
-/

def ExpressionSoundness : Prop :=
  ∀ ctx st e t, WellTypedState ctx st → Typing ctx e t → (eval st e).isSome

/-!
이 성질을 테스트할 검사기를 다음처럼 구성한다.
-/

def expressionSoundnessExec : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => true
    | some e => (eval st e).isSome

#checkQC expressionSoundnessExec using 3
-- ==> { result := RunResult.failed
--               0
--               0
--               ["[({ index := 4 }, Ty.bool),\n ({ index := 3 }, Ty.nat),\n ({ index := 2 }, Ty.nat),\n ({ index := 1 }, Ty.nat)]",
--                "[({ index := 4 }, Value.bool true),\n ({ index := 3 }, Value.nat 0),\n ({ index := 2 }, Value.nat 0),\n ({ index := 1 }, Value.nat 0)]",
--                "Ty.bool",
--                "some (Exp.and\n  (Exp.eq\n    (Exp.num 0)\n    (Exp.plus\n      (Exp.num 0)\n      (Exp.var { index := 2 })))\n  (Exp.eq\n    (Exp.num 0)\n    (Exp.plus\n      (Exp.num 0)\n      (Exp.var { index := 1 }))))"],
--   counts := [] }

/-!
네 문자열은 차례로 문맥, 상태, 타입, 식이다. 어디가 잘못됐을까? 반례를 좀 더 줄여야 할 듯하다.

### 식 축소하기

타입을 무시하는 축소기를 그대로 적용하면 무슨 일이 생기는지 보자. `shrinkUntyped`는 자동으로 유도한 축소기와 거의 같은 일을
한다. 식을 부분식 하나로 바꾸거나 부분식 하나를 축소한다. 보조 함수 `shrinkBinary`는 피연산자의 축소 후보들을 받아 식 전체의
후보로 만든다.
-/

private def shrinkBinary (ctor : Exp → Exp → Exp) (a b : Exp)
    (left right : List Exp) :=
  left.map (fun e => ctor e b) ++ right.map (fun e => ctor a e)

def shrinkUntyped : Exp → List Exp
  | .var _ => []
  | .litTrue => []
  | .litFalse => [.litTrue]
  | .num n => (Shrink.shrink n).map Exp.num
  | .neg a => a :: (shrinkUntyped a).map Exp.neg
  | .plus a b => [a,b] ++ shrinkBinary .plus a b (shrinkUntyped a) (shrinkUntyped b)
  | .minus a b => [a,b] ++ shrinkBinary .minus a b (shrinkUntyped a) (shrinkUntyped b)
  | .mult a b => [a,b] ++ shrinkBinary .mult a b (shrinkUntyped a) (shrinkUntyped b)
  | .eq a b => [a,b] ++ shrinkBinary .eq a b (shrinkUntyped a) (shrinkUntyped b)
  | .le a b => [a,b] ++ shrinkBinary .le a b (shrinkUntyped a) (shrinkUntyped b)
  | .and a b => [a,b] ++ shrinkBinary .and a b (shrinkUntyped a) (shrinkUntyped b)

/-!
우리 생성기는 `Option Exp` 타입의 값을 만든다. 다음 함수는 축소기를 선택적 값에도 적용할 수 있게 한다.
-/

def liftShrink (shrink : α → List α) : Option α → List (Option α)
  | some x => (shrink x).map some
  | none => []

def expressionSoundnessExecFirstShrink : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
    forAllShrink (genExpTypedSized 3 ctx t) (liftShrink shrinkUntyped) fun candidate =>
      match candidate with
      | none => true
      | some e => (eval st e).isSome

#checkQC expressionSoundnessExecFirstShrink using 3
-- ==> { result := RunResult.failed
--               0
--               0
--               ["[({ index := 4 }, Ty.bool),\n ({ index := 3 }, Ty.nat),\n ({ index := 2 }, Ty.nat),\n ({ index := 1 }, Ty.nat)]",
--                "[({ index := 4 }, Value.bool true),\n ({ index := 3 }, Value.nat 0),\n ({ index := 2 }, Value.nat 0),\n ({ index := 1 }, Value.nat 0)]",
--                "Ty.bool",
--                "some (Exp.and (Exp.num 0) (Exp.num 0))"],
--   counts := [] }

/-!
축소한 결과는 타입이 올바르지 않은 식이다. 이 식도 검사기를 실패하게 하므로 라이브러리는 축소에 성공했다고 본다. 하지만
원래 생성기는 이런 식을 만들 수 없고 사전조건도 만족하지 않는다. 검사기에서 사전조건을 확인해 축소 결과를 걸러 낼 수도 있지만
비효율적이다.

식의 크기를 줄이면서 타입도 보존해야 한다. 생성기를 만들 때의 과정을 거꾸로 따라가면 된다. 타입 유도에서 어느 부분으로
줄여도 그 부분의 타입이 유지되고 식 전체의 타입도 달라지지 않는지 살펴보자.

`genExpTypedSized` 때와 마찬가지로 축소기도 단계적으로 완성하자. 우선 상수를 줄인다.

  - 어떤 `n`에 대해 `e`가 `.num n`이라면 `n`을 줄이는 방법밖에 없다.
  - `e`가 `.litTrue`나 `.litFalse`라면 다른 쪽으로 바꿀 수 있다. 하지만 두 방향을 모두 허용하면 축소 횟수의 상한에 이를 때까지
    둘 사이를 오갈 수 있다. 여기서는 `.litFalse`에서 `.litTrue`로만 줄인다.
-/

def shrinkBase : Exp → List Exp
  | .num n => (Shrink.shrink n).map Exp.num
  | .litFalse => [.litTrue]
  | _ => []

/-!
다음 경우인 `.var`에서는 보존할 타입 `t`를 고려해야 한다. 식별자 내부의 자연수를 줄일 수도 있지만, 이름을 나타내는 숫자를
줄여 봐야 의미가 없다. 대신 변수를 같은 타입의 상수로 바꾼다. `Id`의 `Shrink` 인스턴스를 정의할 때 남겨 둔 질문의 답이
이것이다.
-/

def shrinkEVar (t : Ty) : Exp → List Exp
  | .var _ => if t = .nat then [.num 0] else [.litTrue,.litFalse]
  | _ => []

/-!
마지막으로 재귀 경우도 축소할 수 있어야 한다. `.plus a b`를 살펴보자.

  - `a`나 `b`의 `.nat` 타입을 유지하면서 재귀적으로 줄일 수 있다.
  - `a`와 `b`의 타입은 `.plus a b`와 같으므로 둘 중 하나만 남길 수도 있다.

이번에는 `.eq a b`를 살펴보자.

  - 마찬가지로 `a`나 `b`를 재귀적으로 줄일 수 있다.
  - 하지만 타입이 다르므로 `a`나 `b`만 남길 수는 없다.
  - 더 빨리 줄이려면 이런 식을 불리언 상수로 바로 바꾸는 방법도 있다.
-/

def shrinkRec (t : Ty) : Exp → List Exp
  | .plus l r => [l,r] ++ shrinkBinary .plus l r (shrinkRec t l) (shrinkRec t r)
  | .eq l r => [.litTrue,.litFalse] ++ shrinkBinary .eq l r (shrinkRec .nat l) (shrinkRec .nat r)
  | _ => []

/-!
이를 모두 합치면 타입을 고려하는 다음 축소기를 얻는다. `shrinkBase`와 달리 숫자는 그대로 둔다.
-/

def shrinkExpTyped (t : Ty) : Exp → List Exp
  | .var _ => match t with
    | .nat => [.num 0]
    | .bool => [.litTrue, .litFalse]
  | .num _ | .litTrue => []
  | .litFalse => [.litTrue]
  | .plus a b => [a,b] ++ shrinkBinary .plus a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .minus a b => [a,b,.plus a b] ++ shrinkBinary .minus a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .mult a b => [a,b,.plus a b] ++ shrinkBinary .mult a b (shrinkExpTyped t a) (shrinkExpTyped t b)
  | .eq a b => [.litTrue,.litFalse] ++ shrinkBinary .eq a b (shrinkExpTyped .nat a) (shrinkExpTyped .nat b)
  | .le a b => [.litTrue,.litFalse,.eq a b] ++ shrinkBinary .le a b (shrinkExpTyped .nat a) (shrinkExpTyped .nat b)
  | .neg e => [.litTrue,.litFalse,e] ++ (shrinkExpTyped t e).map Exp.neg
  | .and a b => [.litTrue,.litFalse,a,b] ++ shrinkBinary .and a b (shrinkExpTyped .bool a) (shrinkExpTyped .bool b)

/-!
생성기와 마찬가지로 축소기도 의도대로 동작하는지 검사할 수 있다. 주어진 타입의 식을 축소하면 결과로 나오는 식들의 타입이 모두
원래 타입과 같아야 한다.
-/

def shrinkTypedHasType : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (Gen.arbitrary : G Ty) fun t =>
  forAll (genExpTypedSized 3 ctx t) fun candidate =>
    match candidate with
    | none => false
    | some e => (shrinkExpTyped t e).all fun s => decide (Typing ctx s t)

#checkQC shrinkTypedHasType using 3
-- ==> { result := RunResult.passed 10000 0, counts := [] }

/-!
축소기에 대해서는 타입 유도에 대한 귀납법으로 이 성질을 증명할 수도 있다.
-/

theorem shrinkExpTyped_sound {ctx : Context} {e : Exp} {t : Ty} (h : Typing ctx e t) :
    ∀ e' ∈ shrinkExpTyped t e, Typing ctx e' t := by
  induction h with
  | @var x t hx => cases t <;> simp [shrinkExpTyped, Typing.num, Typing.litTrue, Typing.litFalse]
  | num n => simp [shrinkExpTyped]
  | litTrue => simp [shrinkExpTyped]
  | litFalse => simp [shrinkExpTyped, Typing.litTrue]
  | _ => simp only [shrinkExpTyped, shrinkBinary]; grind [Typing]

/-!
### 다시 건전성으로

이제 반례를 축소해 평가기의 오류를 정확히 짚을 수 있다.
-/

def expressionSoundnessExecShrink : Checker :=
  forAll (genContext 4) fun ctx =>
  forAll (genWellTypedState ctx) fun st =>
  forAll (Gen.arbitrary : G Ty) fun t =>
    let shrink : Option Exp → List (Option Exp) := fun candidate =>
      match candidate with
      | none => []
      | some e => (shrinkExpTyped t e).map some
    forAllShrink (genExpTypedSized 3 ctx t) shrink fun candidate =>
      match candidate with
      | none => true
      | some e => (eval st e).isSome

#checkQC expressionSoundnessExecShrink using 3
-- ==> { result := RunResult.failed
--               0
--               0
--               ["[({ index := 4 }, Ty.bool),\n ({ index := 3 }, Ty.nat),\n ({ index := 2 }, Ty.nat),\n ({ index := 1 }, Ty.nat)]",
--                "[({ index := 4 }, Value.bool true),\n ({ index := 3 }, Value.nat 0),\n ({ index := 2 }, Value.nat 0),\n ({ index := 1 }, Value.nat 0)]",
--                "Ty.bool",
--                "some (Exp.and\n  (Exp.litTrue)\n  (Exp.litTrue))"],
--   counts := [] }

/-!
오류는 `eval`의 `.and` 분기에 있다. 두 번째 피연산자가 불리언인지 확인하고 둘의 논리곱을 반환해야 하는데 수를 기대하고 있다.
그래서 불리언 둘을 받으면 `.and`는 항상 실패한다.
-/

example : eval [] (.and .litTrue .litFalse) = none := rfl

/-!
반례에는 변수조차 필요하지 않다. 그래서 앞에서 진술한 타입 건전성이 거짓이라는 증명도 바로 얻는다.
-/

theorem not_expressionSoundness : ¬ ExpressionSoundness := fun h =>
  absurd (h [] [] (.and .litTrue .litTrue) .bool .empty (.and .litTrue .litTrue)) (by decide)

/-!
## 타입이 올바른 프로그램

이제 TImp의 명령문을 소개한다. 명령문의 종류는 Imp와 같다. 조건문의 이름은 `branch`, while 반복문의 이름은 `loop`다.
-/

inductive Com where
  | skip
  | assign (x : Id) (e : Exp)
  | seq (a b : Com)
  | branch (e : Exp) (yes no : Com)
  | loop (e : Exp) (body : Com)
  deriving Repr

/-!
주어진 문맥에서 명령문의 타입이 올바르다는 것이 무엇인지 정의하자. 눈여겨볼 규칙은 `assign`과 `branch`/`loop`다.
`assign`은 대입할 변수와 식의 타입이 같아야 한다고 요구한다. `branch`와 `loop`는 조건식이 불리언이어야 한다고 요구한다.
-/

inductive WellTypedCom (ctx : Context) : Com → Prop where
  | skip : WellTypedCom ctx .skip
  | assign {x e t} : boundTo ctx x t → HasType ctx e t → WellTypedCom ctx (.assign x e)
  | seq {a b} : WellTypedCom ctx a → WellTypedCom ctx b → WellTypedCom ctx (.seq a b)
  | branch {e a b} : HasType ctx e .bool → WellTypedCom ctx a → WellTypedCom ctx b →
      WellTypedCom ctx (.branch e a b)
  | loop {e a} : HasType ctx e .bool → WellTypedCom ctx a → WellTypedCom ctx (.loop e a)

/-!
### 명령문의 타입 판정하기

식에서와 같이 명령문의 타입 검사기를 작성하고 그것이 관계와 일치함을 증명한다. 대입문의 경우 검사기는 변수의 타입을 찾아 식의
타입과 비교한다.
-/

def checkCommand (ctx : Context) : Com → Bool
  | .skip => true
  | .assign x e => match mapGet x ctx with
    | none => false
    | some t => decide (inferTy ctx e = some t)
  | .seq a b => checkCommand ctx a && checkCommand ctx b
  | .branch e a b =>
    decide (inferTy ctx e = some .bool) && checkCommand ctx a && checkCommand ctx b
  | .loop e body => decide (inferTy ctx e = some .bool) && checkCommand ctx body

theorem checkCommand_of_typed (h : WellTypedCom ctx c) : checkCommand ctx c = true := by
  induction h <;> simp_all [checkCommand, boundTo, HasType]

theorem typed_of_checkCommand (c : Com) (h : checkCommand ctx c = true) : WellTypedCom ctx c := by
  induction c with
  | skip => exact .skip
  | assign x e =>
    cases hx : mapGet x ctx with
    | none => simp [checkCommand,hx] at h
    | some t =>
      have he : inferTy ctx e = some t := by simpa [checkCommand,hx] using h
      exact .assign hx he
  | seq a b ha hb =>
    obtain ⟨l,r⟩ := Bool.and_eq_true_iff.mp h
    exact .seq (ha l) (hb r)
  | branch e a b ha hb =>
    have hh : (inferTy ctx e = some .bool ∧ checkCommand ctx a = true) ∧ checkCommand ctx b = true := by
      simpa [checkCommand] using h
    exact .branch hh.1.1 (ha hh.1.2) (hb hh.2)
  | loop e body ih =>
    have hh : inferTy ctx e = some .bool ∧ checkCommand ctx body = true := by simpa [checkCommand] using h
    exact .loop hh.1 (ih hh.2)

/-!
`decidable_of_iff`는 판정할 수 있는 명제와의 동치로부터 `Decidable` 인스턴스를 만든다.
-/

instance (ctx : Context) (c : Com) : Decidable (WellTypedCom ctx c) :=
  decidable_of_iff (checkCommand ctx c = true) ⟨typed_of_checkCommand c, checkCommand_of_typed⟩

/-!
대입문의 검사가 이렇게 가능한 것은 한 문맥에서 변수의 타입이 많아야 하나이고 식의 타입도 많아야 하나이기 때문이다.
`boundTo`와 `HasType`은 함수의 결과에 관한 등식이므로 두 사실은 곧바로 나온다.
-/

theorem bindDeterministic {ctx : Context} {x : Id} {a b : Ty} (ha : boundTo ctx x a) (hb : boundTo ctx x b) : a = b :=
  Option.some.inj (ha.symm.trans hb)

theorem hasTypeDeterministic (ha : HasType ctx e a) (hb : HasType ctx e b) : a = b :=
  Option.some.inj (ha.symm.trans hb)

/-!
#### 연습문제: 별 4개, 표준 (arbitrary_well_typed_com)

주어진 문맥 `ctx`에서 타입이 올바른 프로그램의 생성기와 축소기를 작성해 보자. 이들이 기대대로 동작하는지 확인할 검사도
작성하고 결과를 확인한다.
-/

def arbitraryWellTypedCom (size : Nat) (ctx : Context) : G (Option Com) := by sorry

def shrinkWellTypedCom (ctx : Context) (cmd : Com) : List Com := by sorry

/-!
TImp 테스트의 마지막 예는 주어진 상태에서 명령문을 평가하는 함수다. 여기에도 오류가 있을까? 종료를 보장하려고 ‘연료’
매개변수를 넣었다. 연료가 0이 되면 `outOfGas`를 반환한다. 평가를 계속했다면 성공했을지, 실패했을지, 끝나지 않았을지는 알 수
없다는 뜻이다.
-/

inductive Result where
  | success (st : State)
  | fail | outOfGas
  deriving Repr

def ceval : Nat → State → Com → Result
  | 0, _, _ => .outOfGas
  | _+1, st, .skip => .success st
  | _+1, st, .assign x e =>
    match eval st e with
    | some v => .success (mapSet st x v)
    | none => .fail
  | n+1, st, .seq a b =>
    match ceval n st a with
    | .success st' => ceval n st' b
    | _ => .fail
  | n+1, st, .branch e yes no =>
    match eval st e with
    | some (.bool b) => ceval n st (if b then yes else no)
    | _ => .fail
  | n+1, st, .loop e body =>
    match eval st e with
    | some (.bool true) => ceval n st (.seq body (.loop e body))
    | some (.bool false) => .success st
    | _ => .fail

def isFail : Result → Bool
  | .fail => true
  | _ => false

/-!
타입 건전성: 타입이 올바른 명령문의 평가는 실패하지 않는다.
-/

def CommandSoundness : Prop :=
  ∀ ctx st, WellTypedState ctx st → ∀ c, WellTypedCom ctx c → ∀ fuel, isFail (ceval fuel st c) = false

/-!
#### 연습문제: 별 4개, 표준 (well_typed_state_never_stuck)

위 성질의 검사기를 작성하고 오류가 있다면 찾아 수정해 보자. 함수 `wellTypedStateNeverStuck`은 이 성질의 결론을 실행할 수 있는
형태로 나타낸 것이다.
-/

def wellTypedStateNeverStuck (fuel : Nat) (st : State) (cmd : Com) : Bool :=
  !isFail (ceval fuel st cmd)

def checkStateNeverStuck (fuel : Nat) (ctx : Context) : Checker := by sorry

/-!
#### 연습문제: 별 4개, 표준 (ty_eq_polymorphic)

`Typing`에서는 산술식 사이의 동등성 검사만 허용했다. 불리언 식끼리도 같은지 검사할 수 있도록 타입 규칙을 추가해 보자.

```
| eqBool {a b} : Typing ctx a .bool → Typing ctx b .bool → Typing ctx (.eq a b) .bool
```

불리언 값을 비교할 수 있게 평가 함수도 수정한다. 생성기와 축소기를 이에 맞게 바꾸어 위의 잘못된 성질에 대한 반례를 찾아보자.
앞의 함수들을 그대로 두기 위해 새 버전은 아래 이름 공간에 작성한다.

힌트: 축소기를 수정할 때는 동등성을 비교하는 두 식의 타입을 알아내야 한다. 타입 검사기나 `Typing`의 `Decidable` 인스턴스가
유용하다. 둘 다 문맥을 알아야 하므로 `shrink`에 문맥을 매개변수로 추가해도 된다.
-/

namespace PolymorphicEqualityExercise
def inferTy (ctx : Context) (e : Exp) : Option Ty := by sorry
def eval (st : State) (e : Exp) : Option Value := by sorry
def genExp (n : Nat) (ctx : Context) (t : Ty) : G (Option Exp) := by sorry
def shrink (t : Ty) (e : Exp) : List Exp := by sorry
end PolymorphicEqualityExercise

/-!
## 다시 보는 자동화

테스트 라이브러리라면 모든 부분을 필요에 맞게 바꿀 수 있으면서도 반복적인 작업은 대부분 자동화해 주는 것이 이상적이다. 이 사례
연구를 마무리하며, 술어를 만족해야 하는 데이터에서는 이것이 어디까지 가능한지 살펴보자.

술어 `valueTy v = t`와 이에 대응하는 생성기 `genTypedValue`를 떠올려 보자. 원래의 QuickChick에는 이와 같은 생성기, 즉
귀납적으로 정의한 성질을 만족하는 자료구조의 생성기를 자동으로 유도하는 기능이 있다. 그런 성질의 판정 절차와 정확성 증명도
함께 유도할 수 있다. 어떻게 가능한지는 PLDI '22 논문 _Computing Correctly with Inductive Relations_에 설명되어 있다. 우리
Lean 라이브러리에는 이런 기능이 없고 `deriveQC`는 일반 자료형만 다룬다. 따라서 필요한 부분을 직접 작성하지만, 그것이
옳은지는 여전히 Lean의 타입으로 검사할 수 있다.

`genTypedSubtype`은 값을 만들 때 그 타입이 맞는다는 증명도 함께 만든다.
-/

def genTypedSubtype : (t : Ty) → G {v : Value // valueTy v = t}
  | .nat => (fun n => ⟨.nat n, rfl⟩) <$> Gen.arbitrary
  | .bool => (fun b => ⟨.bool b, rfl⟩) <$> Gen.arbitrary

/-!
### 생성을 위한 타입클래스 더 살펴보기

라이브러리에는 술어를 만족하는 데이터의 생성을 위한 타입클래스가 있다. 크기 인자를 받는 버전과 받지 않는 버전이 있고, 첫 번째
버전에서 두 번째 버전을 얻는 인스턴스도 있다.
-/

#check @GenSizedSuchThat.arbitrarySizeST
-- ==> @GenSizedSuchThat.arbitrarySizeST : {α : Type} → (p : α → Prop) → [self : GenSizedSuchThat α p] →
--       Nat → G (Option α)

#check @GenSuchThat.arbitraryST
-- ==> @GenSuchThat.arbitraryST : {α : Type} → (p : α → Prop) → [self : GenSuchThat α p] → G (Option α)

example (p : Value → Prop) [GenSizedSuchThat Value p] : GenSuchThat Value p := inferInstance

/-!
`genSuchThatFromSubtype`은 부분타입의 생성기로 인스턴스를 만들고, `genST`는 술어만 받아 그 인스턴스를 실행한다.
-/

instance (t : Ty) : GenSizedSuchThat Value (fun v => valueTy v = t) :=
  genSuchThatFromSubtype (fun v => valueTy v = t) fun _ => genTypedSubtype t

#eval sample (genST (fun v => valueTy v = .nat)) (mkStdGen 0) 4
-- ==> [some (Value.nat 0), some (Value.nat 0), some (Value.nat 2), some (Value.nat 3)]

/-!
판정을 포기할 수도 있는 절차는 `Option Bool`을 돌려주는 함수로 쓸 수 있다. `some true`와 `some false`는 확실한 답이고
`none`은 모른다는 뜻이다. 값의 타입을 판정할 때는 포기할 일이 없고, 정확성도 한 줄로 증명된다.
-/

def decOptHasTypeValue (v : Value) (t : Ty) : Option Bool := some (decide (valueTy v = t))

theorem decOptHasTypeValue_correct (v : Value) (t : Ty) :
    decOptHasTypeValue v t = some true ↔ valueTy v = t := by simp [decOptHasTypeValue]

/-!
### 폐기되는 테스트 없애기

다음은 당연히 참인 조건부 성질이다.
-/

theorem conditionalPropExample (x y : Nat) (h : x = y) : x = y := h

/-!
`x`와 `y`를 따로 생성해 단순하게 검사하면 대부분의 쌍이 사전조건을 만족하지 않아 폐기된다.
-/

#checkQC (fun x y : Nat => implication (x == y) (Checkable.checker (x == y))) using 0
-- ==> { result := RunResult.passed 10000 19552, counts := [] }

/-!
더 나은 생성기는 한 번 뽑은 값을 양쪽에 모두 쓴다. 그러면 생성하는 모든 사례에서 두 값이 같다.
-/

def checkConditionalProp : Checker :=
  forAll ((fun n : Nat => (n,n)) <$> Gen.arbitrary) fun p => decide (p.1 = p.2)

#checkQC checkConditionalProp using 0
-- ==> { result := RunResult.passed 10000 0, counts := [] }

/-!
폐기된 테스트의 수가 0이라는 점에 주목하자. 이 생성기는 `x = y`인 `x`와 `y`만 만든다.

## 감사의 글

이 자료의 첫 버전은 Nicolas Koh와 함께 작성했다.
-/

end SoftwareFoundation.QC.TImp
