/-!
# STLC에 레코드 추가하기

## 레코드 추가하기

MoreStlc 장에서는 곱을 중첩한 표현에 구문 설탕을 입혀 레코드를 나타내는 방법을 보았다. 간단한
예에는 충분하지만 그 인코딩은 비형식적이다. 실제로 이렇게 구현한다면 여기서 생략한 파서가 변환을
맡는다. 효율이 좋지도 않고 타입 검사에서 거부된 프로그램에 이해하기 쉬운 오류 메시지를 주기도
어렵다. 이 장에서는 레코드를 언어에서 직접 지원하는 방법을 살펴본다.

앞서 제시한 비형식적 정의를 떠올려 보자.

구문:

```
t ::=                          Terms:
    | {i=t, ..., i=t}             record
    | t.i                         projection
    | ...

v ::=                          Values:
    | {i=v, ..., i=v}             record value
    | ...

τ ::=                          Types:
    | {i:τ, ..., i:τ}             record type
    | ...
```

축약:

```
                              tₙ ⟶ tₙ'
--------------------------------------------------------------------  (rcd)
{i₁=v₁, ..., iₘ=vₘ, iₙ=tₙ, ...} ⟶ {i₁=v₁, ..., iₘ=vₘ, iₙ=tₙ', ...}

                               t₁ ⟶ t₁'
                             ------------                            (proj₁)
                             t₁.i ⟶ t₁'.i

                       -----------------------                       (projRcd)
                       {..., i=vᵢ, ...}.i ⟶ vᵢ
```

타입 규칙:

```
         Γ ⊢ t₁ ⦂ τ₁     ...     Γ ⊢ tₙ ⦂ τₙ
      -------------------------------------------      (rcd)
      Γ ⊢ {i₁=t₁, ..., iₙ=tₙ} ⦂ {i₁:τ₁, ..., iₙ:τₙ}

               Γ ⊢ t₀ ⦂ {..., i:τᵢ, ...}
               -------------------------               (proj)
                     Γ ⊢ t₀.i ⦂ τᵢ
```
-/

/-!
## 레코드 형식화하기
-/

namespace PLF.Records

/-!
### 구문과 연산 의미론

레코드 타입의 구문을 형식화할 때 가장 먼저 떠오르는 정의는 다음과 같다.
-/

namespace FirstTry

abbrev AssocList (α : Type) := List (String × α)

inductive Ty where
  | base (name : String)
  | arrow (domain codomain : Ty)
  | record (fields : List (String × Ty))

end FirstTry

/-!
생성자 `record`에서는 줄임말 `AssocList Ty` 대신 `List (String × Ty)`를 풀어 썼다. 정의하고 있는
타입이 이 줄임말 안에 들어가면 Lean 커널이 선언을 거부하기 때문이다.

Lean은 이 정의를 받아들이지만 다루기가 번거롭다. `Ty`가 `List`와 `×` 안에 나타나므로 이것은 중첩
귀납 타입이고, 재귀자(recursor)도 기대한 만큼 단순하지 않다. 타입에 대한 동기(motive) 하나만 받는
것이 아니라 `Ty`, `List (String × Ty)`, `String × Ty`에 대한 동기 세 개를 요구한다.
-/

#check @FirstTry.Ty.rec
-- ==> @FirstTry.Ty.rec : {motive_1 : FirstTry.Ty → Sort u_1} →
--       {motive_2 : List (String × FirstTry.Ty) → Sort u_1} →
--         {motive_3 : String × FirstTry.Ty → Sort u_1} → ...

/-!
목록 안의 `Ty` 원소에 관한 정보가 있기는 하지만 나머지 두 동기는 직접 제시해야 한다. 게다가
`induction` 전술은 중첩 귀납 타입을 아예 지원하지 않는다.
-/

/--
error: The `induction` tactic does not support the type `PLF.Records.FirstTry.Ty` because it is a nested inductive type

Hint: Consider using the `cases` tactic instead
-/
#guard_msgs in
example (P : FirstTry.Ty → Prop) (t : FirstTry.Ty) : P t := by
  induction t

/-!
재귀자를 직접 쓰거나 `Ty`와 필드 목록을 함께 다루는 재귀 함수를 작성하면 이런 타입으로도 작업할 수
있다. 하지만 단순한 `inductive` 정의에서 바로 얻는 귀납법만큼 편리하지는 않다.

다행히 어떤 면에서는 더 단순하고 자연스럽게 레코드를 형식화하는 방법이 있다. 표준 `List` 타입을
쓰는 대신 그 생성자인 ‘nil’과 ‘cons’를 타입의 구문 안으로 가져오면 된다.
-/

inductive Ty where
  | base (name : String)
  | arrow (input output : Ty)
  | rnil
  | rcons (label : String) (field tail : Ty)

/-!
항에도 마찬가지로 빈 레코드를 나타내는 생성자 `Tm.rnil`과 필드 목록의 맨 앞에 필드 하나를 추가하는
`Tm.rcons`를 둔다.
-/

inductive Tm where
  | var (x : String)
  | app (fn arg : Tm)
  | abs (x : String) (arg : Ty) (body : Tm)
  | proj (record : Tm) (label : String)
  | rnil
  | rcons (label : String) (field tail : Tm)

/-!
레코드 타입의 예로 `{ i1:A }`와 `{ i1:A→B, i2:A }`를 보자. 이 장에서는 별도의 표기를 도입하지 않고
타입과 항을 생성자로 직접 쓴다.
-/

namespace Examples

abbrev A := Ty.base "A"
abbrev B := Ty.base "B"

#check (.rcons "i1" A .rnil : Ty)
-- ==> Ty.rcons "i1" A Ty.rnil : Ty

#check (.rcons "i1" (.arrow A B) (.rcons "i2" A .rnil) : Ty)
-- ==> Ty.rcons "i1" (A.arrow B) (Ty.rcons "i2" A Ty.rnil) : Ty

/-!
### 올바른 형식

레코드의 추상 구문을 목록에서 nil/cons 표현으로 일반화하면 다음과 같은 이상한 타입도 쓸 수 있다.
-/

def weird_type : Ty := .rcons "a" A B

end Examples

/-!
이 레코드 타입은 ‘꼬리’가 레코드 타입이 아니다.

`weird_type`처럼 형식이 잘못된 타입이 항에 부여되지 않도록 타입 판정을 구성한다. 이를 위해 레코드
타입과 레코드 항을 각각 식별하는 술어 `RecordTy`, `RecordTm`과 형식이 잘못된 타입을 걸러 내는
`WellFormed`를 정의한다.

먼저 가장 바깥쪽 생성자가 `rnil` 또는 `rcons`이면 레코드 타입이다.
-/

inductive RecordTy : Ty → Prop where
  | nil : RecordTy .rnil
  | cons : RecordTy (.rcons i field tail)

/-!
이제 형식이 올바른 타입을 정의할 수 있다.
-/

inductive WellFormed : Ty → Prop where
  | base : WellFormed (.base name)
  | arrow : WellFormed a → WellFormed b → WellFormed (.arrow a b)
  | nil : WellFormed .rnil
  | cons : WellFormed a → WellFormed tail → RecordTy tail → WellFormed (.rcons i a tail)

/-!
`RecordTy`는 가장 바깥쪽 생성자만 확인하므로 재귀적으로 정의하지 않는다. 한편 `WellFormed`는 타입
전체를 검사한다. 모든 레코드의 꼬리, 곧 `rcons`의 마지막 인자가 레코드여야 한다.
-/

namespace Examples

def fieldTypes : Ty := .rcons "i1" (.arrow A A) (.rcons "i2" (.arrow B B) .rnil)

theorem wf_ty_example : WellFormed fieldTypes :=
  .cons (.arrow .base .base) (.cons (.arrow .base .base) .nil .nil) .cons

example : ¬ WellFormed weird_type := by
  intro h
  cases h with
  | cons _ _ hr => cases hr

end Examples

/-!
물론 타입뿐 아니라 항도 형식이 잘못될 수 있다. 다만 타입 검사는 이미 항의 구조를 들여다보므로 항의
형식을 검사하는 술어를 따로 두지 않아도 그런 항을 걸러 낼 수 있다. `RecordTy`에 대응하여 `Tm.rnil`이나
`Tm.rcons`로 만든 항이 레코드 항임을 나타내는 술어만 있으면 된다.
-/

inductive RecordTm : Tm → Prop where
  | nil : RecordTm .rnil
  | cons : RecordTm (.rcons i field tail)

/-!
### 치환

치환도 쉽게 확장할 수 있다.
-/

def subst (x : String) (s : Tm) : Tm → Tm
  | .var y => if x == y then s else .var y
  | .abs y a t => .abs y a (if x == y then t else subst x s t)
  | .app f t => .app (subst x s f) (subst x s t)
  | .proj t i => .proj (subst x s t) i
  | .rnil => .rnil
  | .rcons i a tail => .rcons i (subst x s a) (subst x s tail)

/-!
### 축약

모든 필드가 값이면 레코드도 값이다.
-/

inductive Value : Tm → Prop where
  | abs : Value (.abs x a t)
  | nil : Value .rnil
  | cons : Value a → Value tail → Value (.rcons i a tail)

/-!
축약을 정의하려면 레코드 항에서 필드 하나를 꺼내는 보조 함수가 필요하다.
-/

def termLookup (i : String) : Tm → Option Tm
  | .rcons j a tail => if i == j then some a else termLookup i tail
  | _ => none

/-!
`Step` 관계의 사영 규칙 `field`는 이 항 수준의 조회 함수를 사용한다. 레코드는 왼쪽부터 축약한다.
`head`는 첫 필드를 한 단계 축약하고, 첫 필드가 값이 되면 `tail`이 나머지를 축약한다.
-/

inductive Step : Tm → Tm → Prop where
  | beta : Value v → Step (.app (.abs x a t) v) (subst x v t)
  | app₁ : Step f g → Step (.app f t) (.app g t)
  | app₂ : Value f → Step a b → Step (.app f a) (.app f b)
  | proj₁ : Step a b → Step (.proj a i) (.proj b i)
  | field : Value r → termLookup i r = some v → Step (.proj r i) v
  | head : Step a b → Step (.rcons i a t) (.rcons i b t)
  | tail : Value v → Step a b → Step (.rcons i v a) (.rcons i v b)

example (i : String) : Step (.proj (.rcons i .rnil .rnil) i) .rnil :=
  .field (.cons .nil .nil) (by simp [termLookup])

/-!
### 타입 규칙

다음으로 타입 규칙을 정의한다. 앞서 제시한 추론 규칙을 거의 그대로 옮긴 것이며, 주요 차이는
`WellFormed`를 사용한다는 점이다. 비형식적 설명에서는 형식이 올바른 레코드 타입만 허용하는 문법을
사용했으므로 따로 검사할 필요가 없었다.

유지하고 싶은 조건은 `HasType Γ t a`가 성립할 때마다 `WellFormed a`도 성립한다는 것이다. 그래야
`HasType`이 형식이 잘못된 타입을 항에 부여하지 않는다. 아래의 `has_type_wf`에서 이를 실제로 증명한다.
`HasType`의 정의가 불필요한 검사로 복잡해지지 않도록, `HasType`의 재귀적 전제만으로 타입의 형식이
확인되지 않는 곳에만 `WellFormed`를 넣는다. 예를 들어 `var`에는 그런 전제가 없으므로 `WellFormed a`를
검사한다. `abs`에서도 본문에 대한 `HasType` 전제는 결과 타입 `b`의 형식만 보장하므로 인자 타입 `a`에
대해 `WellFormed a`의 증명이 필요하다.

사영의 타입 규칙에는 `termLookup`에 대응하는 타입 수준의 조회 함수가 필요하다.
-/

def typeLookup (i : String) : Ty → Option Ty
  | .rcons j a tail => if i == j then some a else typeLookup i tail
  | _ => none

abbrev Context := String → Option Ty

def bind (Γ : Context) (x : String) (a : Ty) : Context :=
  fun y => if y == x then some a else Γ y

inductive HasType : Context → Tm → Ty → Prop where
  | var : Γ x = some a → WellFormed a → HasType Γ (.var x) a
  | abs : WellFormed a → HasType (bind Γ x a) t b → HasType Γ (.abs x a t) (.arrow a b)
  | app : HasType Γ f (.arrow a b) → HasType Γ t a → HasType Γ (.app f t) b
  | proj : HasType Γ t r → typeLookup i r = some a → HasType Γ (.proj t i) a
  | nil : HasType Γ .rnil .rnil
  | cons : HasType Γ t a → HasType Γ ts tail → RecordTy tail → RecordTm ts →
           HasType Γ (.rcons i t ts) (.rcons i a tail)

/-!
### 예제

#### 연습문제: 별 2개, 표준 (examples)

아래 증명을 완성하라. Lean의 자동화 기능을 사용해도 좋다. 아직 타입 시스템에 익숙하지 않다면 먼저
기본 기능으로 증명해 보라. 특히 `apply`로 타입 규칙을 하나씩 적용해 보고, 나중에 자동화로 증명을 줄여
보는 것도 좋다.

_어떤_ 증명이든 시작하기 전에 명제가 무엇을 말하는지부터 확인하라.

비형식적 규칙의 표기로 쓰면 세 명제는 다음과 같다.

```
∅ ⊢ (λ a : {i1:A→A, i2:B→B}. a.i2) {i1=(λ a:A. a), i2=(λ a:B. a)} ⦂ B→B

¬ ∃ τ, a ↦ {i2:A→A} ⊢ (i1=(λ a:B. a) :: a) ⦂ τ

¬ ∃ τ, y ↦ A ⊢ (λ a : {i1:A}. a.i1) {i1=y, i2=y} ⦂ τ
```

두 번째 명제의 `::`는 `rcons`를 나타낸다. 레코드의 꼬리 자리에 변수 `a`가 있다.
-/

namespace Examples

theorem typing_example_2 :
    HasType (fun _ => none)
      (.app (.abs "a" fieldTypes (.proj (.var "a") "i2"))
        (.rcons "i1" (.abs "a" A (.var "a")) (.rcons "i2" (.abs "a" B (.var "a")) .rnil)))
      (.arrow B B) := by sorry

theorem typing_nonexample :
    ¬ ∃ ty, HasType (bind (fun _ => none) "a" (.rcons "i2" (.arrow A A) .rnil))
      (.rcons "i1" (.abs "a" B (.var "a")) (.var "a")) ty := by sorry

theorem typing_nonexample_2 (y : String) :
    ¬ ∃ ty, HasType (bind (fun _ => none) y A)
      (.app (.abs "a" (.rcons "i1" A .rnil) (.proj (.var "a") "i1"))
        (.rcons "i1" (.var y) (.rcons "i2" (.var y) .rnil))) ty := by sorry

end Examples

/-!
### 타입 부여의 성질

이 시스템의 진행성과 보존성 증명은 순수 단순 타입 람다 계산에서와 거의 같다. 다만 레코드에 관한
보조정리가 몇 개 더 필요하다.

#### 올바른 형식

형식이 올바른 타입에서 필드를 조회하면 형식이 올바른 타입이 나온다. 레코드 항은 한 단계 축약해도
레코드 항이다. 그리고 `HasType`은 형식이 올바른 타입만 부여한다.
-/

theorem wf_rcd_lookup (h : WellFormed r) (found : typeLookup i r = some a) : WellFormed a := by
  induction h with
  | cons hfield htail hr ihfield ihtail =>
    simp only [typeLookup] at found
    split at found
    · cases found
      exact hfield
    · exact ihtail found
  | _ => simp [typeLookup] at found

theorem step_preserves_record_tm (r : RecordTm t) (h : Step t t') : RecordTm t' := by
  cases r <;> cases h <;> constructor

theorem has_type_wf (h : HasType Γ t a) : WellFormed a := by
  induction h with
  | var _ h => exact h
  | abs h _ ih => exact .arrow h ih
  | app _ _ hfn _ => cases hfn with | arrow _ hb => exact hb
  | proj _ hlookup ih => exact wf_rcd_lookup ih hlookup
  | nil => exact .nil
  | cons _ _ hr _ ih₁ ih₂ => exact .cons ih₁ ih₂ hr

/-!
#### 필드 조회

**보조정리.** `v`가 값이고 `Γ ⊢ v ⦂ r`이며 `typeLookup i r`가 `some a`를 반환하면, `Γ ⊢ u ⦂ a`를
만족하는 어떤 항 `u`에 대해 `termLookup i v`가 `some u`를 반환한다. 진행성과 보존성에서는 빈 문맥에
대해 쓰지만, 증명에서 문맥이 비어 있어야 할 곳은 없다.

**증명.** 타입 유도에 귀납법을 적용한다. `typeLookup i r = some a`이므로 `r`는 레코드 타입이다. 이
사실과 `v`가 값이라는 점을 이용하면 `cons` 이외의 모든 경우를 바로 배제할 수 있다.

타입 유도의 마지막 규칙이 `cons`이면 어떤 `j`, `u`, `us`, `b`, `tail`에 대해 `v = rcons j u us`이고
`r = rcons j b tail`이다. 이제 `i = j`가 성립하는지에 따라 두 경우로 나눈다.

  - `i = j`이면 `typeLookup i (rcons j b tail) = some a`이므로 `b = a`이다. 따라서 `u` 자체가 정리의
    조건을 만족한다.
  - 이번에는 `i ≠ j`라고 하자. 그러면 `typeLookup i r = typeLookup i tail`이고
    `termLookup i v = termLookup i us`이므로 귀납 가설에서 결론이 따라온다.

이를 형식적으로 쓰면 다음과 같다.
-/

theorem lookup_field_in_value (ht : HasType Γ t r) (hv : Value t)
    (hfind : typeLookup i r = some a) :
    ∃ u, termLookup i t = some u ∧ HasType Γ u a := by
  induction ht generalizing i a with
  | var => cases hv
  | abs => simp [typeLookup] at hfind
  | app => cases hv
  | proj => cases hv
  | nil => simp [typeLookup] at hfind
  | @cons Γ u b us tail j hu ht hr hs ihu iht =>
    cases hv with
    | cons _ hvTail =>
      by_cases e : i = j
      · simp [typeLookup, e] at hfind
        subst a
        exact ⟨u, by simp [termLookup, e], hu⟩
      · simp [typeLookup, e] at hfind
        obtain ⟨v, hget, htype⟩ := iht hvTail hfind
        exact ⟨v, by simpa [termLookup, e] using hget, htype⟩

/-!
### 진행성

앞에서와 같이 함수 타입을 가질 수 있는 값은 추상뿐이다. 여기에는 부분타입이 없으므로 타입 유도와
`Value f`를 경우별로 나누기만 하면 증명된다.
-/

theorem canonical_arrow (ht : HasType Γ f (.arrow a b)) (hv : Value f) :
    ∃ x a' t, f = .abs x a' t := by
  cases ht <;> cases hv
  exact ⟨_, _, _, rfl⟩

/-!
**정리**(진행성). `∅ ⊢ t ⦂ a`라고 하자. 그러면 다음 중 하나가 성립한다.

  1. `t`는 값이다.
  2. 어떤 `u`에 대해 `t ⟶ u`이다.

**증명.** 주어진 타입 유도에 귀납법을 적용한다.

  - `var`: 문맥이 비어 있으므로 `∅ ⊢ x ⦂ a`가 성립할 수 없다. 따라서 마지막 규칙은 `var`일 수 없다.
  - `abs`: `t`는 추상이므로 값이다.
  - `app`: `t = f s`이고, 규칙의 형태로부터 `∅ ⊢ f ⦂ a → b`와 `∅ ⊢ s ⦂ a`를 안다. 귀납 가설에 따라 `f`와
    `s`는 각각 값이거나 한 단계 축약할 수 있다.
    - 둘 다 값이면 `canonical_arrow`에 의해 `f = λ x : a'. t'`이고, 이 적용은 `beta`로 축약한다.
    - `f`가 값이고 `s ⟶ s'`이면 `app₂`에 의해 `f s ⟶ f s'`이다.
    - `f ⟶ f'`이면 `app₁`에 의해 `f s ⟶ f' s`이다.
  - `proj`: `t = r.i`이고 `r`의 타입은 레코드 타입이다. 귀납 가설에 따라 `r`는 값이거나 한 단계 축약할
    수 있다.
    - `r`가 값이면 `lookup_field_in_value`를 써서 어떤 `u`에 대해 `termLookup i r = some u`임을 보일 수
      있다. 따라서 `field`에 의해 `r.i ⟶ u`이다.
    - 한편 `r ⟶ r'`이면 `proj₁`에 의해 `r.i ⟶ r'.i`이다.
  - `nil`: `t = rnil`이고 이는 값이다.
  - `cons`: `t = rcons i s ts`이고 `s`와 `ts` 모두 타입이 올바르다. 귀납 가설에 따라 각각 값이거나 한
    단계 축약할 수 있다.
    - 둘 다 값이면 `rcons i s ts`도 값이다.
    - `s`가 값이고 `ts ⟶ ts'`이면 `tail`에 의해 `rcons i s ts ⟶ rcons i s ts'`이다.
    - `s ⟶ s'`이면 `head`에 의해 `rcons i s ts ⟶ rcons i s' ts`이다.

`induction`을 쓰려면 가설의 문맥이 변수여야 한다. 그래서 빈 문맥과 같다고 가정한 임의의 `Γ`에 대해
먼저 증명한 뒤 빈 문맥으로 특수화한다.
-/

theorem progress_of_empty (ht : HasType Γ t a) :
    Γ = (fun _ => none) → Value t ∨ ∃ u, Step t u := by
  induction ht with
  | var hx _ =>
    intro e
    simp [e] at hx
  | abs => exact fun _ => .inl .abs
  | app hf _ ihf iha =>
    intro e
    rcases ihf e with hvf | ⟨f', hstep⟩
    · rcases iha e with hva | ⟨u, hstep⟩
      · obtain ⟨x, a', t, rfl⟩ := canonical_arrow hf hvf
        exact .inr ⟨_, .beta hva⟩
      · exact .inr ⟨_, .app₂ hvf hstep⟩
    · exact .inr ⟨_, .app₁ hstep⟩
  | proj ht found ih =>
    intro e
    rcases ih e with hv | ⟨u, hs⟩
    · obtain ⟨u, hg, _⟩ := lookup_field_in_value ht hv found
      exact .inr ⟨u, .field hv hg⟩
    · exact .inr ⟨_, .proj₁ hs⟩
  | nil => exact fun _ => .inl .nil
  | cons _ _ _ _ ih₁ ih₂ =>
    intro e
    rcases ih₁ e with hv | ⟨u, hstep⟩
    · rcases ih₂ e with hvs | ⟨u, hstep⟩
      · exact .inl (.cons hv hvs)
      · exact .inr ⟨_, .tail hv hstep⟩
    · exact .inr ⟨_, .head hstep⟩

theorem progress (ht : HasType (fun _ => none) t a) : Value t ∨ ∃ u, Step t u :=
  progress_of_empty ht rfl

/-!
### 약화

약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다.
-/

def Included (Γ Δ : Context) : Prop := ∀ x a, Γ x = some a → Δ x = some a

theorem included_bind (h : Included Γ Δ) : Included (bind Γ x a) (bind Δ x a) := by
  intro y b hy
  by_cases e : y = x
  · simpa [bind, e] using hy
  · simp [bind, e] at hy ⊢
    exact h y b hy

theorem weakening (h : HasType Γ t a) (incl : Included Γ Δ) : HasType Δ t a := by
  induction h generalizing Δ with
  | var h hw => exact .var (incl _ _ h) hw
  | abs hw _ ih => exact .abs hw (ih (included_bind incl))
  | app _ _ hf ht => exact .app (hf incl) (ht incl)
  | proj _ hlookup ih => exact .proj (ih incl) hlookup
  | nil => exact .nil
  | cons _ _ hr hs h₁ h₂ => exact .cons (h₁ incl) (h₂ incl) hr hs

theorem weakening_empty (h : HasType (fun _ => none) t a) (Γ : Context) : HasType Γ t a :=
  weakening h (by intro x b hx; cases hx)

/-!
### 보존성

앞에서처럼 항 `t`에 대한 귀납법으로 치환 보조정리를 증명한다. StlcProp의 증명과 비교할 때 새로운
생각이 필요한 경우는 `rcons`뿐이다. 이때는 레코드 항에 치환을 적용해도 레코드 항이라는 사실
(`subst_record`)을 추가로 보인다. 문맥에 관한 보조정리 `bind_shadow`와 `bind_permute`는 `abs`인 경우에
쓴다.
-/

theorem bind_shadow (Γ : Context) (x : String) (a b : Ty) :
    bind (bind Γ x a) x b = bind Γ x b := by
  funext y
  by_cases h : y = x <;> simp [bind, h]

theorem bind_permute (Γ : Context) (x y : String) (a b : Ty) (h : x ≠ y) :
    bind (bind Γ x a) y b = bind (bind Γ y b) x a := by
  funext k
  by_cases hx : k = x
  · subst k
    simp [bind, h]
  · by_cases hy : k = y <;> simp [bind, hx, hy, Ne.symm h]

theorem subst_record (h : RecordTm t) : RecordTm (subst x v t) := by
  cases h <;> constructor

theorem substitution_preserves_typing (ht : HasType (bind Γ x a) t b)
    (hv : HasType (fun _ => none) v a) : HasType Γ (subst x v t) b := by
  induction t generalizing Γ b with
  | var y =>
    cases ht with
    | var h hw =>
      by_cases e : x = y
      · subst y
        simp [bind] at h
        cases h
        simpa [subst] using weakening_empty hv Γ
      · exact (by
          simp [subst, e]
          exact .var (by simpa [bind, Ne.symm e] using h) hw)
  | abs y ty t ih =>
    cases ht with
    | abs hw hbody =>
      by_cases e : x = y
      · subst y
        simp [subst]
        exact .abs hw (by simpa [bind_shadow] using hbody)
      · simp [subst, e]
        exact .abs hw (ih (by simpa [bind_permute Γ x y a ty e] using hbody))
  | app f t ihf iht =>
    cases ht with
    | app hf ha => exact .app (ihf hf) (iht ha)
  | proj t i ih =>
    cases ht with
    | proj h found => exact .proj (ih h) found
  | rnil => cases ht; exact .nil
  | rcons i t tail ih ih' =>
    cases ht with
    | cons h h' hr hs => exact .cons (ih h) (ih' h') hr (subst_record hs)

/-!
여기서는 한 단계 축약 `t ⟶ u`에 귀납법을 적용하고, 각 경우에 타입 유도를 역전하여 보존성을 증명한다.
순수 STLC와 비교해 새로 생긴 경우는 다음과 같다.

  - 사영 `r.i`에 적용할 수 있는 규칙은 `proj₁`과 `field`다. 전자에서는 귀납 가설로 결과의 타입을 구할 수
    있으므로 `field`만 살펴보자. 여기서 `r`는 레코드 값이다. `r.i`의 타입은 `proj` 규칙으로 부여했으므로
    `r`는 빈 문맥에서 어떤 타입 `r'`을 가지며 `typeLookup i r' = some a`이다. 따라서
    `lookup_field_in_value`를 적용해 이 사영이 한 단계 후에 돌려줄 레코드 원소를 찾을 수 있다.
  - `cons` 규칙으로 타입을 부여한 레코드 `rcons i s ts`는 `RecordTm ts`를 만족한다. `head`로 축약한
    경우에는 귀납 가설에서 결론이 바로 나온다. `tail`로 축약했다면 어떤 `ts'`에 대해 `ts ⟶ ts'`이며,
    `step_preserves_record_tm`도 사용하여 `RecordTm ts'`임을 보여야 한다.
-/

theorem preservation (ht : HasType (fun _ => none) t a) (hs : Step t u) :
    HasType (fun _ => none) u a := by
  induction hs generalizing a with
  | beta hv =>
    cases ht with
    | app hf harg =>
      cases hf with
      | abs _ hbody => exact substitution_preserves_typing hbody harg
  | app₁ _ ih => cases ht with | app hf ha => exact .app (ih hf) ha
  | app₂ _ _ ih => cases ht with | app hf ha => exact .app hf (ih ha)
  | proj₁ _ ih => cases ht with | proj h found => exact .proj (ih h) found
  | field hv hget =>
    cases ht with
    | proj h found =>
      obtain ⟨u, hu, htu⟩ := lookup_field_in_value h hv found
      rw [hget] at hu
      cases hu
      exact htu
  | head _ ih => cases ht with | cons h h' hr hs => exact .cons (ih h) h' hr hs
  | tail _ step ih =>
    cases ht with
    | cons h h' hr hs => exact .cons h (ih h') hr (step_preserves_record_tm hs step)

end PLF.Records
