/-!
# 레코드의 부분타입

이 장에서는 순수 STLC의 두 가지 주요 확장, 곧 Records 장의 레코드와 Sub 장의 부분타입을 한데 모아 서로
어떤 영향을 주는지 살펴본다. 대부분의 개념은 두 장에서 이미 다루었으므로 여기서는 간결하게 서술하고,
기존과 다른 부분에 설명을 덧붙인다.
-/

namespace PLF.RecordSub

/-!
## 기본 정의

### 구문

타입에는 일반 타입 `base`, `arrow`, `top`과 레코드 타입 `rnil`, `rcons`가 있다. 항도 같은 방식으로
나뉜다. `rnil`과 `rcons`로 레코드를 만들고 `proj`로 필드를 꺼낸다.
-/

inductive Ty where
  | base (name : String)
  | arrow (input output : Ty)
  | rnil
  | rcons (label : String) (field tail : Ty)
  | top

inductive Tm where
  | var (x : String)
  | app (fn arg : Tm)
  | abs (x : String) (arg : Ty) (body : Tm)
  | proj (record : Tm) (label : String)
  | rnil
  | rcons (label : String) (field tail : Tm)

/-!
비형식적으로 설명할 때는 익숙한 표기를 쓴다. `{i:S, R}`은 `.rcons i S R`, `{i=t, r}`은 `.rcons i t r`,
`{}`는 `.rnil`, `t.i`는 `.proj t i`를 뜻한다.

### 올바른 형식

항과 타입의 구문은 조금 느슨하다. 가령 레코드 타입의 마지막 ‘꼬리’에 `rnil` 대신 `top`이나 함수 타입이
와도 구문상 허용된다. 이런 경우를 배제하려면 다루는 레코드 타입과 레코드 항이 몇 가지 간단한 형식
조건을 만족한다고 가정하는 편이 편리하다.
-/

inductive RecordTy : Ty → Prop where
  | nil : RecordTy .rnil
  | cons : RecordTy (.rcons i field tail)

inductive RecordTm : Tm → Prop where
  | nil : RecordTm .rnil
  | cons : RecordTm (.rcons i field tail)

inductive WellFormed : Ty → Prop where
  | base : WellFormed (.base name)
  | arrow : WellFormed a → WellFormed b → WellFormed (.arrow a b)
  | nil : WellFormed .rnil
  | cons : WellFormed a → WellFormed tail → RecordTy tail → WellFormed (.rcons i a tail)
  | top : WellFormed .top

/-!
예를 들어 꼬리가 `top`인 레코드 타입은 `Ty`로 쓸 수는 있지만 형식이 올바르지 않다.
-/

example : ¬ WellFormed (.rcons "x" (.base "A") .top) := by
  intro h
  cases h with
  | cons _ _ htail => cases htail

/-!
### 치환

치환과 환원은 앞에서와 같다.
-/

def subst (x : String) (s : Tm) : Tm → Tm
  | .var y => if x == y then s else .var y
  | .abs y a t => .abs y a (if x == y then t else subst x s t)
  | .app f t => .app (subst x s f) (subst x s t)
  | .proj t i => .proj (subst x s t) i
  | .rnil => .rnil
  | .rcons i a tail => .rcons i (subst x s a) (subst x s tail)

/-!
### 환원

모든 필드가 값인 레코드는 값이다. 함수 `typeLookup`과 `termLookup`은 각각 레코드 타입과 레코드 항에서
주어진 레이블을 가진 첫 번째 필드를 찾는다.
-/

inductive Value : Tm → Prop where
  | abs : Value (.abs x a t)
  | nil : Value .rnil
  | cons : Value a → Value tail → Value (.rcons i a tail)

def typeLookup (i : String) : Ty → Option Ty
  | .rcons j a tail => if i == j then some a else typeLookup i tail
  | _ => none

def termLookup (i : String) : Tm → Option Tm
  | .rcons j a tail => if i == j then some a else termLookup i tail
  | _ => none

inductive Step : Tm → Tm → Prop where
  | beta : Value v → Step (.app (.abs x a t) v) (subst x v t)
  | app₁ : Step f g → Step (.app f t) (.app g t)
  | app₂ : Value f → Step a b → Step (.app f a) (.app f b)
  | proj₁ : Step a b → Step (.proj a i) (.proj b i)
  | field : Value r → termLookup i r = some v → Step (.proj r i) v
  | head : Step a b → Step (.rcons i a t) (.rcons i b t)
  | tail : Value v → Step a b → Step (.rcons i v a) (.rcons i v b)

/-!
예를 들어 필드가 하나인 레코드에서 그 필드를 꺼내는 사영은 `field` 규칙으로 한 단계 환원된다.
-/

example (i : String) : Step (.proj (.rcons i .rnil .rnil) i) .rnil :=
  .field (.cons .nil .nil) (by simp [termLookup])

/-!
## 부분타입

이제 새로 추가한 기능들이 서로 영향을 주기 시작한다. 먼저 부분타입 관계를 정의하고 몇 가지 중요한
성질을 증명한다.

### 정의

부분타입 관계의 정의는 대체로 Sub 장에서 레코드의 부분타입을 다룰 때 설명한 그대로다. 다만 몇몇 규칙에는
형식이 올바르다는 부가 조건이 필요하다. 또한 너비, 깊이, 순열에 대한 다항 부분타입 규칙을 첫 번째 필드만
다루는 더 단순한 규칙으로 바꾼다. `perm`은 처음 두 필드를 다룬다.

`refl`, `trans`, `top`, `arrow`는 레코드가 없는 언어에도 있던 규칙이고 `width`, `depth`, `perm`은 레코드
타입 사이의 규칙이다. Lean의 핵심 라이브러리에도 `{x // p x}` 같은 타입을 나타내는 `Subtype`이 있지만, 이
이름공간 안에서 `Subtype`은 여기서 정의한 관계를 가리킨다. 비형식적으로는 `Subtype S T`를 `S <: T`라고
쓴다.
-/

inductive Subtype : Ty → Ty → Prop where
  | refl : WellFormed a → Subtype a a
  | trans : Subtype a b → Subtype b c → Subtype a c
  | top : WellFormed a → Subtype a .top
  | arrow : Subtype a₂ a₁ → Subtype b₁ b₂ → Subtype (.arrow a₁ b₁) (.arrow a₂ b₂)
  | width : WellFormed (.rcons i a t) → Subtype (.rcons i a t) .rnil
  | depth : Subtype a b → Subtype s t → RecordTy s → RecordTy t →
            Subtype (.rcons i a s) (.rcons i b t)
  | perm : WellFormed (.rcons i a (.rcons j b t)) → i ≠ j →
           Subtype (.rcons i a (.rcons j b t)) (.rcons j b (.rcons i a t))

/-!
### 예제
-/

namespace Examples

abbrev A := Ty.base "A"

abbrev B := Ty.base "B"

abbrev C := Ty.base "C"

/-!
다음은 레코드 타입 `{j:B→B}`와 `{k:A→A, j:B→B}`다.
-/

def TRcd_j := Ty.rcons "j" (.arrow B B) .rnil

def TRcd_kj := Ty.rcons "k" (.arrow A A) TRcd_j

/-!
첫 예제는 `C → {k:A→A, j:B→B} <: C → {}`를 보인다. `arrow` 규칙을 쓰면 정의역에 대한 `C <: C`와 공역에
대한 `width`의 사례가 남는다. 나머지 인자는 타입의 형식이 올바르다는 증명이다.
-/

theorem subtyping_example_0 : Subtype (.arrow C TRcd_kj) (.arrow C .rnil) :=
  .arrow (.refl .base)
    (.width (.cons (.arrow .base .base) (.cons (.arrow .base .base) .nil .nil) .cons))

/-!
다음 사실은 대부분 Lean에서 쉽게 증명할 수 있다. 연습을 충분히 하려면 종이 위에서 어떻게 증명하는지도
확인하라.

#### 연습문제: 별 2개, 표준 (subtyping_example_1)

    {k:A→A, j:B→B} <: {j:B→B}
-/

theorem subtyping_example_1 : Subtype TRcd_kj TRcd_j := by sorry

/-!
#### 연습문제: 별 1개, 표준 (subtyping_example_2)

    Top → {k:A→A, j:B→B} <: (C→C) → {j:B→B}
-/

theorem subtyping_example_2 :
    Subtype (.arrow .top TRcd_kj) (.arrow (.arrow C C) TRcd_j) := by sorry

/-!
#### 연습문제: 별 1개, 표준 (subtyping_example_3)

    {} → {j:A} <: {k:B} → {}
-/

theorem subtyping_example_3 :
    Subtype (.arrow .rnil (.rcons "j" A .rnil)) (.arrow (.rcons "k" B .rnil) .rnil) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (subtyping_example_4)

    {x:A, y:B, z:C} <: {z:C, y:B, x:A}
-/

theorem subtyping_example_4 :
    Subtype (.rcons "x" A (.rcons "y" B (.rcons "z" C .rnil)))
            (.rcons "z" C (.rcons "y" B (.rcons "x" A .rnil))) := by sorry

end Examples

/-!
### 부분타입 관계의 성질

#### 올바른 형식

부분타입 관계에 관한 증명을 시작하려면 두 가지 기술적 보조정리가 필요하다. 첫 번째 정리를 사용하면
부분타입 유도에 들어 있는 형식 조건을 꺼낼 수 있다. 두 번째 정리는 형식이 올바른 레코드 타입에서 각
필드의 타입도 형식이 올바르다는 사실을 담는다.
-/

theorem subtype_wf (h : Subtype a b) : WellFormed a ∧ WellFormed b := by
  induction h with
  | refl h => exact ⟨h, h⟩
  | trans _ _ ha hb => exact ⟨ha.1, hb.2⟩
  | top h => exact ⟨h, .top⟩
  | arrow _ _ ha hb => exact ⟨.arrow ha.2 hb.1, .arrow ha.1 hb.2⟩
  | width h => exact ⟨h, .nil⟩
  | depth _ _ rs rt h₁ h₂ => exact ⟨.cons h₁.1 h₂.1 rs, .cons h₁.2 h₂.2 rt⟩
  | perm h _ =>
    refine ⟨h, ?_⟩
    cases h with
    | cons h₁ htail _ =>
      cases htail with
      | cons h₂ h₃ hr => exact .cons h₂ (.cons h₁ h₃ hr) .cons

theorem wf_rcd_lookup (h : WellFormed r) (found : typeLookup i r = some a) : WellFormed a := by
  induction h with
  | cons hfield htail hr ihfield ihtail =>
    simp only [typeLookup] at found
    split at found
    · cases found
      exact hfield
    · exact ihtail found
  | _ => simp [typeLookup] at found

/-!
#### 필드 조회

부분타입이 있으면 레코드 대응 보조정리가 두 가지 이유로 조금 복잡해진다. 첫째, 레코드 타입이 해당 항의
구조를 정확히 나타낸다는 보장이 없다. 둘째, 타입 판정이 구문만으로 결정되지 않으므로 타입 유도에 대한
귀납 증명이 전반적으로 어려워진다.

다음 보조정리에 따르면 `T`에 필드 `i`가 있을 때 `T`의 모든 부분타입 `S`에도 필드 `i`가 있고, 그 타입은
`T`에 적힌 타입의 부분타입이다. `depth`의 경우 `i`가 첫 번째 필드의 레이블인지 나누어 본다. 그렇다면
`hhead`가 필요한 관계이고, 아니라면 꼬리에 대한 귀납 가설을 쓴다. `perm`의 경우 두 조회의 결과가 같다.
처음 두 레이블이 서로 다르므로 `i`는 둘 중 많아야 하나와 같기 때문이다.
-/

theorem rcd_types_match (h : Subtype s t) (found : typeLookup i t = some a) :
    ∃ b, typeLookup i s = some b ∧ Subtype b a := by
  induction h generalizing a with
  | refl hw => exact ⟨a, found, .refl (wf_rcd_lookup hw found)⟩
  | trans _ _ ih₁ ih₂ =>
    obtain ⟨mid, hm, hma⟩ := ih₂ found
    obtain ⟨b, hget, hbm⟩ := ih₁ hm
    exact ⟨b, hget, .trans hbm hma⟩
  | top => simp [typeLookup] at found
  | arrow => simp [typeLookup] at found
  | width => simp [typeLookup] at found
  | depth hhead _ _ _ _ ihTail =>
    simp only [typeLookup] at found ⊢
    split at found
    · rename_i eq
      cases found
      exact ⟨_, by simp [eq], hhead⟩
    · rename_i ne
      simpa [ne] using ihTail found
  | @perm i₁ a₁ i₂ a₂ tail hw ne =>
    have hget : typeLookup i (.rcons i₁ a₁ (.rcons i₂ a₂ tail)) = some a := by
      by_cases e₁ : i = i₁
      · subst i
        simpa [typeLookup, ne, Ne.symm ne] using found
      · by_cases e₂ : i = i₂
        · subst i
          simpa [typeLookup, ne, Ne.symm ne] using found
        · simpa [typeLookup, e₁, e₂] using found
    exact ⟨a, hget, .refl (wf_rcd_lookup hw hget)⟩

/-!
#### 연습문제: 별 3개, 표준 (rcd_types_match_informal)

`rcd_types_match` 보조정리의 비형식적 증명을 빠짐없이 작성하라.
-/

-- 여기에 작성한다.

/-!
### 역전 보조정리

#### 연습문제: 별 3개, 표준, 선택 (sub_inversion_arrow)

함수 타입의 부분타입은 다시 함수 타입이다. `Ty.arrow a b`는 변수가 아니므로 `induction h`를 바로 쓸 수
없다. 먼저 `generalize`로 이 식에 이름을 붙이면서 등식을 남겨 두고, 귀납 가설은 `a`와 `b`에 대해
일반화하라.
-/

theorem sub_inversion_arrow (h : Subtype u (.arrow a b)) :
    ∃ u₁ u₂, u = .arrow u₁ u₂ ∧ Subtype a u₁ ∧ Subtype u₂ b := by sorry

/-!
## 타입 부여

문맥은 변수 이름을 받아, 그 변수에 타입이 있으면 타입을 돌려주는 함수다. `bind Γ x a`는 `Γ`에 `x`의
타입이 `a`라는 바인딩을 추가한다. 빈 문맥은 `fun _ => none`이다. STLC와 비교하면 레코드에 관한 규칙 `proj`,
`nil`, `cons`와 포섭 규칙 `sub`가 새로 들어왔다. 비형식적으로는 `HasType Γ t T`를 `Γ ⊢ t : T`라고 쓰고,
문맥이 비어 있으면 `⊢ t : T`라고 쓴다.
-/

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
  | sub : HasType Γ t a → Subtype a b → HasType Γ t b

/-!
### 타입 부여 예제
-/

namespace Examples

/-!
#### 연습문제: 별 1개, 표준 (typing_example_0)

    ⊢ {k=(λz:A. z), j=(λz:B. z)} : {k:A→A, j:B→B}
-/

def trcd_kj :=
  Tm.rcons "k" (.abs "z" A (.var "z")) (.rcons "j" (.abs "z" B (.var "z")) .rnil)

theorem typing_example_0 : HasType (fun _ => none) trcd_kj TRcd_kj := by sorry

/-!
#### 연습문제: 별 2개, 표준 (typing_example_1)

    ⊢ (λx:{j:B→B}. x.j) {k=(λz:A. z), j=(λz:B. z)} : B→B
-/

theorem typing_example_1 : HasType (fun _ => none)
    (.app (.abs "x" TRcd_j (.proj (.var "x") "j")) trcd_kj) (.arrow B B) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (typing_example_2)

    ⊢ (λz:(C→C)→{j:B→B}. (z (λx:C. x)).j)
        (λz:C→C. {k=(λz:A. z), j=(λz:B. z)}) : B→B
-/

theorem typing_example_2 : HasType (fun _ => none)
    (.app (.abs "z" (.arrow (.arrow C C) TRcd_j)
            (.proj (.app (.var "z") (.abs "x" C (.var "x"))) "j"))
          (.abs "z" (.arrow C C) trcd_kj)) (.arrow B B) := by sorry

end Examples

/-!
### 타입 부여의 성질

#### 올바른 형식

항에 부여된 타입은 모두 형식이 올바르다. 눈여겨볼 경우는 `wf_rcd_lookup`을 쓰는 `proj`와 `subtype_wf`를
쓰는 `sub`다.
-/

theorem has_type_wf (h : HasType Γ t a) : WellFormed a := by
  induction h with
  | var _ h => exact h
  | abs h _ ih => exact .arrow h ih
  | app _ _ hfn _ => cases hfn with | arrow _ hb => exact hb
  | proj _ hlookup ih => exact wf_rcd_lookup ih hlookup
  | nil => exact .nil
  | cons _ _ hr _ ih₁ ih₂ => exact .cons ih₁ ih₂ hr
  | sub _ hs _ => exact (subtype_wf hs).2

/-!
레코드 항을 한 단계 환원하면 다시 레코드 항이 된다. `HasType.cons` 규칙이 꼬리에 `RecordTm`을 요구하므로
뒤에서 이 성질이 필요하다.
-/

theorem step_preserves_record_tm (r : RecordTm t) (h : Step t t') : RecordTm t' := by
  cases r <;> cases h <;> constructor

/-!
#### 필드 조회

레코드 값의 타입에 필드 `i`가 있으면 값 자체에도 필드 `i`가 있고, 그 필드의 타입은 기대한 대로다. `sub`의
경우에 `rcd_types_match`를 쓴다. `cons`의 경우 `i`는 첫 번째 필드의 레이블이거나 꼬리에 있는 레이블이다.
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
  | sub ht hsub ih =>
    obtain ⟨b, hlookup, hba⟩ := rcd_types_match hsub hfind
    obtain ⟨v, hget, htyping⟩ := ih hv hlookup
    exact ⟨v, hget, .sub htyping hba⟩

/-!
### 진행성

#### 연습문제: 별 3개, 표준 (canonical_arrow)

함수 타입의 표준형 보조정리를 증명하라. 함수 타입을 갖는 값은 추상화다.
-/

theorem canonical_arrow (ht : HasType Γ f (.arrow a b)) (hv : Value f) :
    ∃ x a' t, f = .abs x a' t := by sorry

/-!
진행성은 타입 유도에 대한 귀납법으로 증명한다. `HasType (fun _ => none) t a`의 문맥은 변수가 아니다.
그래서 `progress_of_empty`에서 먼저 임의의 `Γ`와 등식 `Γ = (fun _ => none)`에 대해 성질을 서술하고,
`progress`에서 우리가 원하는 특수한 경우를 얻는다.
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
  | sub _ _ ih => exact ih

theorem progress (ht : HasType (fun _ => none) t a) : Value t ∨ ∃ u, Step t u :=
  progress_of_empty ht rfl

/-!
_정리_. 임의의 항 `t`와 타입 `T`에 대해 `⊢ t : T`이면 `t`가 값이거나, 어떤 항 `t'`에 대해 `t ⟶ t'`이다.

_증명_. `⊢ t : T`를 만족하는 `t`와 `T`가 주어졌다고 하자. 주어진 타입 유도에 귀납법을 적용한다. `app`처럼
접두사 없이 쓴 규칙 이름은 `HasType`의 생성자를 뜻한다.

    타입 유도의 마지막 단계가 `abs`나 `nil`인 경우, 추상화와 `{}`는 언제나 값이므로 결론이 바로 나온다. 빈
    문맥에서 변수에 타입을 부여할 수 없으므로 `var`의 경우는 발생하지 않는다.

    타입 유도의 마지막 규칙이 `app`이면 `t = t₁ t₂`, `T = T₂`, `⊢ t₁ : T₁ → T₂`, `⊢ t₂ : T₁`을 만족하는 항
    `t₁`, `t₂`와 타입 `T₁`, `T₂`가 존재한다.

    이 두 타입 유도에 귀납 가설을 적용하면 `t₁`과 `t₂`는 각각 값이거나 한 단계 환원할 수 있다.

        어떤 항 `t₁'`에 대해 `t₁ ⟶ t₁'`이라고 하자. `Step.app₁`에 의해 `t₁ t₂ ⟶ t₁' t₂`이다.

        그렇지 않으면 `t₁`은 값이다.

            어떤 항 `t₂'`에 대해 `t₂ ⟶ t₂'`이라고 하자. `t₁`이 값이므로 `Step.app₂`에 의해
            `t₁ t₂ ⟶ t₁ t₂'`이다.

            그렇지 않으면 `t₂`는 값이다. `canonical_arrow`에 의해 어떤 `x`, `S₁`, `s₂`에 대해
            `t₁ = λx:S₁. s₂`이다. `t₂`가 값이므로 `Step.beta`에 의해 `(λx:S₁. s₂) t₂ ⟶ [x:=t₂]s₂`이다.

    유도의 마지막 규칙이 `proj`이면 `t = tr.i`, `⊢ tr : Tr`, `typeLookup i Tr = some T`를 만족하는 항 `tr`,
    타입 `Tr`, 레이블 `i`가 존재한다.

    귀납 가설에 의해 `tr`은 값이거나 한 단계 환원할 수 있다. 어떤 항 `tr'`에 대해 `tr ⟶ tr'`이면
    `Step.proj₁`에 의해 `tr.i ⟶ tr'.i`이다.

    `tr`이 값이면 `lookup_field_in_value`에 의해 `termLookup i tr = some tᵢ`를 만족하는 항 `tᵢ`가 있다. 따라서
    `Step.field`에 의해 `tr.i ⟶ tᵢ`이다.

    유도의 마지막 규칙이 `sub`이면 `S <: T`와 `⊢ t : S`를 만족하는 타입 `S`가 있다. 이때 결론은 타입의 부분
    유도에 대한 귀납 가설과 정확히 같다.

    유도의 마지막 규칙이 `cons`이면 항 `t₁`, `tr`, 타입 `T₁`, `Tr`, 레이블 `i`가 존재하여 `t = {i=t₁, tr}`,
    `T = {i:T₁, Tr}`, `RecordTy Tr`, `RecordTm tr`, `⊢ t₁ : T₁`, `⊢ tr : Tr`가 성립한다.

    이 두 타입 유도에 귀납 가설을 적용하면 `t₁`과 `tr`은 각각 값이거나 한 단계 환원할 수 있다. 경우를 나누어
    보자.

        어떤 항 `t₁'`에 대해 `t₁ ⟶ t₁'`이라고 하자. `Step.head`에 의해 `{i=t₁, tr} ⟶ {i=t₁', tr}`이다.

        그렇지 않으면 `t₁`은 값이다.

            어떤 항 `tr'`에 대해 `tr ⟶ tr'`이라고 하자. `t₁`이 값이므로 `Step.tail`에 의해
            `{i=t₁, tr} ⟶ {i=t₁, tr'}`이다.

            그렇지 않으면 `tr`도 값이다. 따라서 `Value.cons`에 의해 `{i=t₁, tr}`은 값이다.
-/

/-!
### 추상화의 타입 부여에 대한 역전

추상화의 타입을 유도할 때 마지막에 포섭 규칙을 적용했을 수 있다. 그래서 추상화의 타입이 `abs` 규칙이 준
함수 타입과 똑같다는 보장은 없다. 역전 보조정리는 본문의 원래 타입을 복원한다. 추상화의 타입은 본문의 타입
`b`에 대해 `a → b`의 상위 타입이다.
-/

theorem typing_inversion_abs (ht : HasType Γ (.abs x a body) ty) :
    ∃ b, Subtype (.arrow a b) ty ∧ HasType (bind Γ x a) body b := by
  generalize heq : Tm.abs x a body = term at ht
  induction ht with
  | abs hw hb _ =>
    cases heq
    exact ⟨_, .refl (.arrow hw (has_type_wf hb)), hb⟩
  | sub _ hs ih =>
    obtain ⟨b, h, hb⟩ := ih heq
    exact ⟨b, .trans h hs, hb⟩
  | _ => cases heq

theorem abs_arrow (ht : HasType Γ (.abs x a body) (.arrow s t)) :
    Subtype s a ∧ HasType (bind Γ x a) body t := by
  obtain ⟨b, hs, hb⟩ := typing_inversion_abs ht
  obtain ⟨a', b', eq, hdom, hcod⟩ := sub_inversion_arrow hs
  cases eq
  exact ⟨hdom, .sub hb hcod⟩

/-!
### 약화

약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다. `Included Γ Δ`는 `Γ`의 모든 바인딩이 `Δ`에도
있다는 뜻이다.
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
  | sub _ hs ih => exact .sub (ih incl) hs

theorem weakening_empty (h : HasType (fun _ => none) t a) (Γ : Context) : HasType Γ t a :=
  weakening h (by intro x b hx; cases hx)

/-!
### 보존성

치환 보조정리에는 세 가지 작은 성질이 필요하다. 같은 변수의 나중 바인딩은 앞선 바인딩을 가리고, 서로 다른
변수의 바인딩은 순서를 바꿀 수 있으며, 레코드 항에 치환을 적용해도 레코드 항이다.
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

/-!
증명에는 타입 유도에 대한 귀납법을 쓴다. 순수 STLC와 비교해 새로 생긴 경우 가운데 귀납 가설과 원래 규칙의
전제만으로 끝나지 않는 것은 `cons`뿐이다. 이 경우 `RecordTm` 전제를 `subst_record`로 얻는다.
-/

private theorem substitution_from (ht : HasType Δ t b) (hv : HasType (fun _ => none) v a) :
    ∀ Γ, bind Γ x a = Δ → HasType Γ (subst x v t) b := by
  induction ht <;> intro Γ heq
  case var Δ ty y hlook hw =>
    cases heq
    by_cases hxy : x = y
    · subst y
      simp [bind] at hlook
      cases hlook
      simpa [subst] using weakening_empty hv Γ
    · simp [subst, hxy]
      exact .var (by simpa [bind, Ne.symm hxy] using hlook) hw
  case abs ty Δ y body out hw hb ih =>
    cases heq
    by_cases hxy : x = y
    · subst y
      simp [subst]
      exact .abs hw (by simpa [bind_shadow] using hb)
    · simp [subst, hxy]
      exact .abs hw (ih (bind Γ y ty) (bind_permute Γ x y a ty hxy).symm)
  case app _ _ ih₁ ih₂ => exact .app (ih₁ Γ heq) (ih₂ Γ heq)
  case proj _ hlook ih => exact .proj (ih Γ heq) hlook
  case nil => exact .nil
  case cons _ _ hr hs ih₁ ih₂ => exact .cons (ih₁ Γ heq) (ih₂ Γ heq) hr (subst_record hs)
  case sub _ hs ih => exact .sub (ih Γ heq) hs

theorem substitution_preserves_typing (ht : HasType (bind Γ x a) t b)
    (hv : HasType (fun _ => none) v a) : HasType Γ (subst x v t) b :=
  substitution_from ht hv Γ rfl

private theorem preservation_from (ht : HasType Γ t a) :
    Γ = (fun _ => none) → ∀ u, Step t u → HasType (fun _ => none) u a := by
  induction ht <;> intro heq u step
  case var => cases step
  case abs => cases step
  case app hf ha ihf iha =>
    cases heq
    cases step with
    | beta _ =>
      obtain ⟨hdom, hb⟩ := abs_arrow hf
      exact substitution_preserves_typing hb (.sub ha hdom)
    | app₁ hs => exact .app (ihf rfl _ hs) ha
    | app₂ _ hs => exact .app hf (iha rfl _ hs)
  case proj hr hlook ih =>
    cases heq
    cases step with
    | proj₁ hs => exact .proj (ih rfl _ hs) hlook
    | field hv hget =>
      obtain ⟨w, hw, htype⟩ := lookup_field_in_value hr hv hlook
      rw [hget] at hw
      cases hw
      exact htype
  case nil => cases step
  case cons h₁ h₂ hr hrt ih₁ ih₂ =>
    cases heq
    cases step with
    | head hs => exact .cons (ih₁ rfl _ hs) h₂ hr hrt
    | tail _ hs => exact .cons h₁ (ih₂ rfl _ hs) hr (step_preserves_record_tm hrt hs)
  case sub _ hs ih => exact .sub (ih heq _ step) hs

theorem preservation (ht : HasType (fun _ => none) t a) (hs : Step t u) :
    HasType (fun _ => none) u a :=
  preservation_from ht rfl u hs

/-!
_정리_. 항 `t`, `t'`와 타입 `T`에 대해 `⊢ t : T`이고 `t ⟶ t'`이면 `⊢ t' : T`이다.

_증명_. `⊢ t : T`를 만족하는 `t`와 `T`가 주어졌다고 하자. `t'`를 고정하지 않고 타입 유도의 구조에 귀납법을
적용한다. 추상화와 `{}`는 환원할 수 없으므로 `abs`와 `nil`의 경우는 발생하지 않는다. 문맥이 비어 있으므로
`var`도 발생하지 않는다. 변수는 환원할 수도 없다.

    유도의 마지막 규칙이 `app`이면 `t = t₁ t₂`, `T = T₂`, `⊢ t₁ : T₁ → T₂`, `⊢ t₂ : T₁`을 만족하는 항 `t₁`,
    `t₂`와 타입 `T₁`, `T₂`가 있다.

    `Step`의 정의에 따르면 `t₁ t₂`가 환원되는 방법은 세 가지다. `Step.app₁`과 `Step.app₂`의 경우는 부분 타입
    유도에 귀납 가설을 적용하고 `app`을 쓰면 바로 증명된다.

    이번에는 `Step.beta`에 따라 `t₁ t₂`가 환원된다고 하자. 그러면 어떤 타입 `S`와 항 `t₁₂`에 대해
    `t₁ = λx:S. t₁₂`이고 `t' = [x:=t₂]t₁₂`이다.

    `abs_arrow`에 의해 `T₁ <: S`이고 `x:S ⊢ t₁₂ : T₂`이다. `sub`를 쓰면 `⊢ t₂ : S`이다. 이제
    `substitution_preserves_typing`에 의해 원하는 결론 `⊢ [x:=t₂]t₁₂ : T₂`를 얻는다.

    유도의 마지막 규칙이 `proj`이면 `t = tr.i`, `⊢ tr : Tr`, `typeLookup i Tr = some T`를 만족하는 항 `tr`,
    타입 `Tr`, 레이블 `i`가 있다.

    이 타입 유도에 대한 귀납 가설에 따르면 임의의 항 `tr'`에 대해 `tr ⟶ tr'`이면 `⊢ tr' : Tr`이다. `Step`의
    정의를 보면 사영이 환원되는 방법은 두 가지다. `Step.proj₁`의 경우는 귀납 가설로 바로 증명된다.

    이번에는 `Step.field`에 의해 `tr.i`가 환원된다고 하자. 그러면 `tr`은 값이고 `termLookup i tr = some vᵢ`와
    `t' = vᵢ`를 만족하는 항 `vᵢ`가 있다. `lookup_field_in_value`에 의해 원하는 결론 `⊢ vᵢ : T`가 성립한다.

    유도의 마지막 규칙이 `sub`이면 `S <: T`와 `⊢ t : S`를 만족하는 타입 `S`가 있다. 부분 타입 유도에 귀납
    가설을 적용한 다음 `sub`를 쓰면 결론이 바로 나온다.

    유도의 마지막 규칙이 `cons`이면 항 `t₁`, `tr`, 타입 `T₁`, `Tr`, 레이블 `i`가 존재하여 `t = {i=t₁, tr}`,
    `T = {i:T₁, Tr}`, `RecordTy Tr`, `RecordTm tr`, `⊢ t₁ : T₁`, `⊢ tr : Tr`가 성립한다.

    `Step`의 정의에 따라 `t`에 적용한 규칙은 `Step.head` 또는 `Step.tail`이다. 첫째 경우에는 `t₁`의 타입
    유도에 대한 귀납 가설과 `cons`를 사용한다. 둘째 경우에는 `tr`의 타입 유도에 대한 귀납 가설, `cons`,
    `step_preserves_record_tm` 보조정리를 사용하면 결론이 나온다.
-/

end PLF.RecordSub
