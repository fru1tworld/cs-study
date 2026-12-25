import SoftwareFoundation.«02_PLF».ch09_MoreStlc

/-!
# STLC의 타입 검사기

STLC의 `HasType` 관계는 어떤 문맥에서 한 항이 어떤 타입을 가진다는 것이 무슨 뜻인지 정의한다. 하지만 이
관계만으로는 주어진 항의 타입이 올바른지 _검사하는_ 알고리즘을 얻지 못한다.

다행히 `HasType`의 규칙은 _구문 지향적_이다. 항의 구문 형태마다 타입을 부여할 수 있는 규칙이 정확히
하나씩 있다. 따라서 각 타입 규칙을 타입 검사 _함수_의 분기로 옮기기 쉽다. 이 함수는 항과 문맥을 받아
항의 타입을 반환하거나 타입을 부여할 수 없음을 알린다.

이 짧은 장에서는 그 함수를 구현하고 정확성을 증명한다.
-/

namespace PLF.Typechecking

open Stlc
open scoped MyGetElem

/-!
## 타입 비교

먼저 두 타입이 같은지 비교하는 함수가 필요하다. 두 타입을 따라가는 재귀 함수로 직접 쓸 수도 있지만
Lean이 비교 함수를 만들어 줄 수 있다. `Ty`에 대해 `DecidableEq`를 유도하면 타입 사이의 등식 `a = b`를
모두 판정하는 절차가 생기고, `decide`는 그 판정 결과를 `Bool`로 바꾼다.
-/

deriving instance DecidableEq for Stlc.Ty

def eqbTy (a b : Ty) : Bool := decide (a = b)

/-!
그런 다음 `eqbTy`의 불리언 결과와 두 입력이 같다는 논리 명제가 양방향으로 대응함을 보인다.
-/

theorem eqbTy_refl (a : Ty) : eqbTy a a = true := by simp [eqbTy]

theorem eqbTy_eq {a b : Ty} (h : eqbTy a b = true) : a = b := by
  simpa [eqbTy] using h

/-!
## 타입 검사기

타입 검사기는 주어진 항의 구조를 따라가며 `some a` 또는 `none`을 반환한다. 부분항의 타입을 알아보려고
재귀 호출할 때마다 반환값을 패턴 매칭해 `none`이 아닌지 확인한다. `app`의 경우에는 함수의 화살표 타입을
패턴 매칭해 왼쪽과 오른쪽 타입을 꺼낸다. 함수의 타입이 어떤 `a`, `b`에 대해서도 `.arrow a b` 꼴이
아니면 검사에 실패한다.

첫 번째 구현에서는 중첩된 패턴 매칭으로 실패가 어떻게 전달되는지 그대로 드러낸다.
-/

namespace FirstTry

def typeCheck (Γ : Context) : Stlc.Tm → Option Ty
  | .var x => Γ[x]
  | .abs x a t =>
    match typeCheck (PartialMap.update Γ x a) t with
    | some b => some (.arrow a b)
    | none => none
  | .app f t =>
    match typeCheck Γ f, typeCheck Γ t with
    | some (.arrow a b), some a' => if eqbTy a a' then some b else none
    | _, _ => none
  | .tru | .fls => some .bool
  | .ite c t e =>
    match typeCheck Γ c, typeCheck Γ t, typeCheck Γ e with
    | some .bool, some a, some b => if eqbTy a b then some a else none
    | _, _, _ => none

/-!
## 잠깐: 표기 간소화하기

알고리즘의 성질을 살펴보기 전에 이를 더 깔끔하게 다시 써 보자. `Option`은 _모나드_이므로 Lean의 `do`
표기를 쓰면 옵션 결과를 다음 계산으로 전달하는 코드가 간결해진다.

  - `let x ← e₁` 뒤에 `e₂`를 쓰면 실패할 수 있는 두 계산, 즉 옵션을 반환하는 두 계산을 합성한다. `e₁`이
    `some x`이면 `e₂`로 이어지고, `none`이면 블록 전체가 `none`이 된다.
  - `return e`는 `some e`를 뜻한다.
  - `let p ← e₁ | none`은 `e₁`의 결과가 패턴 `p`와 일치할 것까지 요구한다. 일치하지 않으면 막대 뒤의
    식을 결과로 삼는데, 여기서는 실패를 뜻하는 `none`이다.

이제 같은 타입 검사 함수를 명령형 코드에 가까운 형태로 쓸 수 있다.
-/

def typeCheckDo (Γ : Context) : Stlc.Tm → Option Ty
  | .var x => Γ[x]
  | .abs x a t => do
    let b ← typeCheckDo (PartialMap.update Γ x a) t
    return .arrow a b
  | .app f t => do
    let .arrow a b ← typeCheckDo Γ f | none
    let a' ← typeCheckDo Γ t
    if eqbTy a a' then return b else none
  | .tru | .fls => return .bool
  | .ite c t e => do
    let .bool ← typeCheckDo Γ c | none
    let a ← typeCheckDo Γ t
    let b ← typeCheckDo Γ e
    if eqbTy a b then return a else none

/-!
두 구현은 모든 입력에서 같은 결과를 낸다.
-/

theorem typeCheckDo_eq (Γ : Context) (t : Stlc.Tm) : typeCheckDo Γ t = typeCheck Γ t := by
  induction t generalizing Γ <;> simp_all only [typeCheckDo, typeCheck, bind, Option.bind, pure]
  all_goals grind

end FirstTry

/-!
## 증거도 함께 반환하기

Lean에서는 한 걸음 더 나아갈 수 있다. 아래 함수 `infer`는 구조가 같지만, 타입만 반환하지 않고 부분 타입
`{a : Ty // HasType Γ t a}`의 원소를 반환한다. 이 원소는 타입 `a`와 `t`의 타입이 `a`라는 증명을 묶은
것이다. 따라서 성공하는 분기마다 재귀 호출에서 받은 타입 유도로 해당하는 타입 유도를 만들어야 한다.
불리언 함수 `eqbTy` 대신 `if h : a' = a then ...`로 타입을 비교하면 `then` 분기 안에서 등식의 증명
`h`를 쓸 수 있고, `h ▸ ht`는 이를 이용해 `a'`에 대한 유도를 `a`에 대한 유도로 바꾼다.
-/

def infer (Γ : Context) : (t : Stlc.Tm) → Option {a : Ty // HasType Γ t a}
  | .var x =>
    match h : Γ[x] with
    | some a => some ⟨a, .var Γ x a h⟩
    | none => none
  | .abs x a t => do
    let ⟨b, ht⟩ ← infer (PartialMap.update Γ x a) t
    return ⟨.arrow a b, .abs Γ x b a t ht⟩
  | .app f t => do
    let ⟨.arrow a b, hf⟩ ← infer Γ f | none
    let ⟨a', ht⟩ ← infer Γ t
    if h : a' = a then
      return ⟨b, .app Γ b a f t hf (h ▸ ht)⟩
    else none
  | .tru => some ⟨.bool, .tru Γ⟩
  | .fls => some ⟨.bool, .fls Γ⟩
  | .ite c t e => do
    let ⟨.bool, hc⟩ ← infer Γ c | none
    let ⟨a, ht⟩ ← infer Γ t
    let ⟨b, he⟩ ← infer Γ e
    if h : b = a then
      return ⟨a, .ite Γ c t e a hc ht (h ▸ he)⟩
    else none

/-!
실제 타입 검사기는 여기서 증거를 버리고 타입만 남긴다.
-/

def typeCheck (Γ : Context) (t : Stlc.Tm) : Option Ty :=
  (infer Γ t).map Subtype.val

example : typeCheck ∅ (.abs "x" .bool (.var "x")) = some (.arrow .bool .bool) := rfl

/-!
## 성질

타입 검사 알고리즘의 정확성을 검증하려면 원래 `HasType` 관계에 대한 _건전성_과 _완전성_을 보인다. 즉
`typeCheck`와 `HasType`이 같은 부분 함수를 정의함을 보이는 것이다.

여기서는 건전성을 증명할 때 귀납법이 필요 없다. `infer`가 성공했다면 그 결과의 둘째 성분이 바로 우리가
원하는 유도다.
-/

theorem type_checking_sound {Γ t a} (h : typeCheck Γ t = some a) : HasType Γ t a := by
  unfold typeCheck at h
  cases hi : infer Γ t with
  | none => simp [hi] at h
  | some result =>
    have he : result.val = a := by simpa [hi] using h
    exact he ▸ result.property

/-!
완전성은 타입 유도에 대한 귀납법으로 `infer`가 그 타입을 찾아냄을 보인다. `HasType Γ t a`는 명제이므로
증명 무관성에 따라 그 유도는 모두 서로 같다. 그래서 정리의 결론에 증거 `h`를 그대로 적을 수 있다.
-/

theorem infer_complete {Γ t a} (h : HasType Γ t a) :
    infer Γ t = some ⟨a, h⟩ := by
  induction h <;> simp_all [infer]
  split <;> simp_all
  grind

theorem type_checking_complete {Γ t a} (h : HasType Γ t a) : typeCheck Γ t = some a := by
  simp [typeCheck, infer_complete h]

/-!
## 연습문제

이 연습문제에서는 MoreStlc 장에서 추가한 기능을 타입 검사기가 처리하도록 확장한다. 아래에서 생략한
경우를 채워라.

먼저 MoreStlc 장에서 `StlcExtended.subst`, `StlcExtended.Step`, `StlcExtended.HasType`의 정의를
완성하자. 아래 정리들은 여기서 만드는 함수를 그 정의와 비교하므로, 해당하는 규칙이 있어야 쌍, `let`,
`fix`의 경우를 증명할 수 있다.
-/

namespace Extensions

open StlcExtended

deriving instance DecidableEq for StlcExtended.Ty

def eqbTy (a b : StlcExtended.Ty) : Bool := decide (a = b)

theorem eqbTy_refl (a : StlcExtended.Ty) : eqbTy a a = true := by simp [eqbTy]

theorem eqbTy_eq {a b : StlcExtended.Ty} (h : eqbTy a b = true) : a = b := by
  simpa [eqbTy] using h

/-!
#### 연습문제: 별 4개, 표준 (type_check_defn)

합 타입, 리스트, 단위 타입, 쌍, `let`, `fix`의 경우를 완성하라. `listCase`의 경우는 이미 작성되어 있다.
나머지를 한꺼번에 받는 마지막 줄을 직접 작성한 경우들로 바꾸면 된다.
-/

def typeCheck (Γ : StlcExtended.Context) : StlcExtended.Tm → Option StlcExtended.Ty
  | .var x => Γ[x]
  | .abs x a t => do return .arrow a (← typeCheck (PartialMap.update Γ x a) t)
  | .app f t => do
    let .arrow a b ← typeCheck Γ f | none
    let a' ← typeCheck Γ t
    if eqbTy a a' then some b else none
  | .const _ => some .nat
  | .succ t | .pred t => do
    let .nat ← typeCheck Γ t | none
    return .nat
  | .mult s t => do
    let .nat ← typeCheck Γ s | none
    let .nat ← typeCheck Γ t | none
    return .nat
  | .ite0 c t e => do
    let .nat ← typeCheck Γ c | none
    let a ← typeCheck Γ t
    let b ← typeCheck Γ e
    if eqbTy a b then some a else none
  | .listCase r n x xs body => do
    let .list a ← typeCheck Γ r | none
    let b ← typeCheck Γ n
    let c ← typeCheck (PartialMap.update (PartialMap.update Γ xs (.list a)) x a) body
    if eqbTy b c then some b else none
  | _ => by sorry

/-!
#### 연습문제: 별 2개, 표준 (ext_type_checking_sound)

이번 `typeCheck`는 증거를 반환하지 않으므로 건전성을 증명하려면 귀납법이 필요하다. `Γ`와 `a`를 일반화한
채 항 `t`에 대한 귀납법을 쓴다. 각 경우에 `h`에서 `typeCheck`를 펼치고 계산 과정을 분해한다.

  - `Option.bind_eq_some_iff`는 `do` 블록의 한 단계가 성공했다는 사실을, 재귀 호출이 어떤 타입을
    반환했고 블록의 나머지도 그 타입으로 성공했다는 명제로 바꾼다.
  - `split at h`는 `h`에 있는 `match`나 `if`를 경우로 나눈다. `h`가 `none = some a`가 되는 분기는
    모순이다.
  - `eqbTy_eq`는 성공한 비교를 타입 사이의 등식으로 바꾼다.

그런 다음 귀납 가설에 타입 규칙을 적용하면 된다.
-/

theorem type_checking_sound {Γ t a} (h : typeCheck Γ t = some a) :
    StlcExtended.HasType Γ t a := by sorry

/-!
#### 연습문제: 별 2개, 표준 (ext_type_checking_complete)

타입 유도에 대한 귀납법을 쓴다. 모든 경우에서 귀납 가설과 `eqbTy_refl`로 다시 쓰면 충분하다. `simp_all`에
`typeCheck`와 `eqbTy_refl`을 넘기면 이 과정을 처리할 수 있다.
-/

theorem type_checking_complete {Γ t a} (h : StlcExtended.HasType Γ t a) :
    typeCheck Γ t = some a := by sorry

/-!
### 한 단계 평가 함수

앞에서는 타입 검사 함수를 작성하고 타입 부여 관계에 대한 건전성과 완전성을 증명했다. 이제 연산
의미론에도 같은 일을 해 보라. 타입이 `StlcExtended.Tm → Option StlcExtended.Tm`인 _함수_ `stepf`를
작성하고, MoreStlc 장의 `StlcExtended.Step` 관계에 대해 건전하고 완전함을 증명하라.

#### 연습문제: 별 2개, 표준, 선택 (valuef_defn)

먼저 `IsValue`도 함수로 다시 정의해야 한다. 나머지 경우를 완성하고, 이번에도 마지막 줄을 그 경우들로
바꾸어라.
-/

def valuef : StlcExtended.Tm → Bool
  | .var _ | .app _ _ => false
  | .abs _ _ _ | .const _ => true
  | .succ _ | .pred _ | .mult _ _ | .ite0 _ _ _ => false
  | _ => by sorry

/-!
다음은 불리언으로 나타낸 조건을 간결하게 검사하는 작은 보조 함수다. 여기서는 `valuef`로 주어진 항이
값인지 확인할 때 쓴다.
-/

def assertValue (b : Bool) (r : Option StlcExtended.Tm) : Option StlcExtended.Tm :=
  if b then r else none

/-!
#### 연습문제: 별 3개, 표준, 선택 (stepf_defn)

이제 연산 의미론을 Lean 함수로 작성한다. 닫힌 항에 대해서만 평가 단계를 정의하므로 변수는 진행하지
않는다. 추상화와 상수는 값이므로 진행하지 않는다. 그 밖의 경우 `stepf`는 먼저 부분항을 왼쪽부터 한 단계
진행시켜 본다. 부분항의 결과가 `none`이면 그 항은 정규형이므로, 이어서 알맞은 형태의 값인지 확인한다.

합 타입, 리스트, 단위 타입, 쌍, `let`, `fix`의 경우를 완성하라. `listCase`의 경우는 이번에도 작성되어
있다.
-/

def stepf : StlcExtended.Tm → Option StlcExtended.Tm
  | .var _ | .abs _ _ _ | .const _ => none
  | .app f a =>
    match stepf f, stepf a, f with
    | some f', _, _ => some (.app f' a)
    | none, some a', _ => assertValue (valuef f) (some (.app f a'))
    | none, none, .abs x _ body => assertValue (valuef a) (some (StlcExtended.subst x a body))
    | _, _, _ => none
  | .succ t =>
    match stepf t, t with
    | some u, _ => some (.succ u)
    | none, .const n => some (.const (n + 1))
    | _, _ => none
  | .pred t =>
    match stepf t, t with
    | some u, _ => some (.pred u)
    | none, .const n => some (.const (n - 1))
    | _, _ => none
  | .mult s t =>
    match stepf s, stepf t, s, t with
    | some u, _, _, _ => some (.mult u t)
    | none, some u, _, _ => assertValue (valuef s) (some (.mult s u))
    | none, none, .const m, .const n => some (.const (m * n))
    | _, _, _, _ => none
  | .ite0 c t e =>
    match stepf c, c with
    | some u, _ => some (.ite0 u t e)
    | none, .const 0 => some t
    | none, .const (_ + 1) => some e
    | _, _ => none
  | .listCase r n x xs body =>
    match stepf r, r with
    | some u, _ => some (.listCase u n x xs body)
    | none, .listNil _ => some n
    | none, .listCons vh vt =>
      assertValue (valuef vh) (assertValue (valuef vt)
        (some (StlcExtended.subst xs vt (StlcExtended.subst x vh body))))
    | _, _ => none
  | _ => by sorry

/-!
`stepf`가 `Step`과 동치임을 보이기 위해 먼저 보조정리 두 개를 증명한다. `valuef`가 `IsValue`에 대해
건전하고 완전함을 보인다.

#### 연습문제: 별 2개, 표준, 선택 (sound_valuef)

`valuef`는 `IsValue`에 대해 건전하다.
-/

theorem sound_valuef (h : valuef t = true) : StlcExtended.Tm.IsValue t := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (complete_valuef)

`valuef`는 `IsValue`에 대해 완전하다. 귀납법을 적용한 뒤 단순화하면 쉽게 증명할 수 있다.
-/

theorem complete_valuef (h : StlcExtended.Tm.IsValue t) : valuef t = true := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (value_stepf_nf)

`stepf`의 완전성을 보이려면 보조정리 하나가 더 필요하다. 모든 값은 `stepf`의 정규형이다.
-/

theorem value_stepf_nf (h : StlcExtended.Tm.IsValue t) : stepf t = none := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (sound_stepf)

`stepf`의 건전성, 즉 `stepf t = some u`이면 `t ⟶ u`임을 증명한다. `u`를 일반화한 채 `t`에 대한 귀납법을
쓴다. 모든 경우를 같은 방법으로 처리할 수 있다.

  - 1단계. `h : stepf t = some u`에서 `stepf`와 `assertValue`를 펼치면 재귀 호출과 부분항에 대한 `match`,
    그리고 어떤 항 `t₀`에 대한 `valuef t₀`를 조건으로 하는 `if`가 조합된 식이 남는다. 가능한 동안
    `split at h`로 이를 나눈다. `valuef t₀ = true`이면 `sound_valuef`로 `t₀`가 값임을 얻는다.
  - 2단계. 이제 모순인 `h : none = some u` 또는 `h : some (...) = some u`가 남는다. 여기서부터는 귀납
    가설을 조합하면 증명이 끝난다.
-/

theorem sound_stepf (h : stepf t = some u) : StlcExtended.Step t u := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (complete_stepf)

`stepf`의 완전성.
-/

theorem complete_stepf (h : StlcExtended.Step t u) : stepf t = some u := by sorry

end Extensions

/-!
#### 연습문제: 별 5개, 표준, 선택 (stlc_impl)

_Logical Foundations_의 ImpParser 장에 나온 Imp 파서를 참고하여 확장 STLC 프로그램을 읽는 파서를
만들어라. 앞선 연습문제에서 작성한 `Extensions.typeCheck` 및 `Extensions.stepf`와 결합해 이 언어의 타입
검사기와 인터프리터를 완성하라.
-/

namespace StlcImpl

-- FILL IN HERE

end StlcImpl

end PLF.Typechecking
