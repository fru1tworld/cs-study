-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# StlcProp: 단순 타입 람다 계산의 성질

이 장에서는 단순 타입 람다 계산의 기본 이론을 살펴보고, 특히 타입 안전성 정리를 증명한다.

Stlc 장에서 이어지는 내용이므로 아래의 정리들은 모두 앞에서 다룬 정의와 같은 이름공간에 둔다.
-/

namespace Stlc

open scoped MyGetElem
open scoped Elab

/-!
## 정준형

Types 장의 간단한 언어에서 보았듯이, 축약과 타입의 기본 성질을 증명하려면 각 타입에서 가능한 *정준형*, 즉 타입이
올바른 값의 형태부터 파악해야 한다. `Bool` 타입의 값은 여전히 `true`와 `false`이며, 함수 타입의 값은 람다
추상이다.

실제 증명에서는 타입이 올바르면서 닫혀 있는 항에 대해서만 이 보조정리들이 필요하다. 즉 빈 문맥에서 타입을 부여할 수
있는 항만 다룬다.
-/

theorem canonical_forms_bool (t : Tm)
    (hτ : <{ ∅ ⊢ t ⦂ Bool }>) (hv : t.IsValue) :
    t = <{ true }> ∨ t = <{ false }> := by
  cases hv with
  | abs x τ t₁ => cases hτ
  | tru => left; rfl
  | fls => right; rfl

theorem canonical_forms_fun (t : Tm) {τ₁ τ₂ : Ty}
    (hτ : <{ ∅ ⊢ t ⦂ τ₁ → τ₂ }>) (hv : t.IsValue) :
    ∃ x u, t = <{ λ x : τ₁ . u }> := by
  cases hv with
  | abs x τ t₁ => cases hτ with | abs _ _ _ _ _ _ =>
    exists x, t₁
  | tru => cases hτ
  | fls => cases hτ

/-!
## 진행성

*진행성* 정리는 타입이 올바른 닫힌 항이 중간에 막히지 않는다는 뜻이다. 그런 항은 값이거나 한 단계 축약할 수 있다.
Types 장의 진행성 증명을 자연스럽게 확장해 증명할 수 있다. 먼저 말로 설명한 뒤 형식 증명을 살펴본다.

증명: `∅ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.

  - 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 유도의 마지막 규칙은 `HasType.var`일 수 없다.
  - `HasType.tru`, `HasType.fls`, `HasType.abs`의 경우에는 각 규칙만 보아도 `t`가 값임을 알 수 있다.
  - 유도의 마지막 규칙이 `HasType.app`이면 `t`는 어떤 `t₁`과 `t₂`에 대해 `t₁ t₂` 꼴이다. 어떤 타입 `τ₂`에 대해
    `∅ ⊢ t₁ ⦂ τ₂ → τ`와 `∅ ⊢ t₂ ⦂ τ₂`가 성립한다. 첫 번째 부분 유도에 대한 귀납 가설에 따르면 `t₁`은 값이거나
    한 단계 축약할 수 있다.
    - `t₁`이 값이면 `t₂`를 살펴본다. 두 번째 부분 유도의 귀납 가설에 따라 `t₂`도 값이거나 한 단계 축약할 수 있다.
      - `t₂`가 값이라고 하자. `t₁`은 함수 타입의 값이므로 람다 추상이어야 한다. 따라서 `t₁ t₂`는
        `Step.appAbs`에 따라 한 단계 축약한다.
      - 그렇지 않으면 `t₂`가 한 단계 축약할 수 있으므로 `t₁ t₂`도 `Step.app2`에 따라 한 단계 축약할 수 있다.
    - `t₁`이 한 단계 축약할 수 있다면 `t₁ t₂`도 `Step.app1`에 따라 한 단계 축약할 수 있다.
  - 마지막 규칙이 `HasType.ite`이면 `t = if t₁ then t₂ else t₃`이고, `t₁`의 타입은 `Bool`이다. 첫 번째 귀납
    가설에 따르면 `t₁`은 값이거나 한 단계 축약한다.
    - `t₁`이 값이면 타입이 `Bool`이므로 `true`나 `false` 중 하나다. `true`이면 `t`가 `t₂`로, 그렇지 않으면
      `t₃`으로 축약한다.
    - 그렇지 않으면 `t₁`이 한 단계 축약하고, `Step.ifStep`에 따라 `t`도 한 단계 축약한다.
-/

theorem progress (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  generalize hΓ : (∅ : Context) = Γ at hτ
  induction hτ with
  | var Γ x τ₁ h =>
    subst hΓ
    -- 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 모순이다.
    inversion h
  | abs => left; constructor
  | tru => left; constructor
  | fls => left; constructor
  | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
    -- `t = t₁ t₂`이다. `t₁`이 값인지 한 단계 축약하는지에 따라 나눈다.
    subst hΓ
    right
    cases ih₁ (by rfl) with
    | inl hv₁ =>
      cases ih₂ (by rfl) with
      | inl hv₂ =>
        obtain ⟨x, u, rfl⟩ := canonical_forms_fun t₁ h₁ hv₁
        exists <{ [x := t₂] u }>
        constructor
        assumption
      | inr hs₂ =>
        obtain ⟨t₂', h⟩ := hs₂
        exists <{ t₁ t₂' }>
        constructor <;> assumption
    | inr hs₁ =>
      obtain ⟨t₁', h⟩ := hs₁
      exists <{ t₁' t₂ }>
      constructor <;> assumption
  | ite Γ t₁ t₂ t₃ τ₁ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    subst hΓ
    right
    cases ih₁ (by rfl) with
    | inl hv₁ =>
      cases canonical_forms_bool t₁ h₁ hv₁ with
      | inl he =>
        subst he
        exists t₂
        constructor
      | inr he =>
        subst he
        exists t₃
        constructor
    | inr hs₁ =>
      obtain ⟨t₁', h⟩ := hs₁
      exists <{ if t₁' then t₂ else t₃ }>
      constructor
      assumption

/-!
#### 연습문제: 별 3개, 고급 (progress_from_term_ind)

타입 유도에 대한 귀납법 대신 항에 대한 귀납법으로도 진행성을 증명할 수 있음을 보여라.

(귀납 가설이 모든 타입에 적용되어야 하므로 `induction t generalizing τ`로 시작한다.)
-/

theorem progress' (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  sorry

/-!
## 보존성

타입 건전성의 나머지 절반은 축약해도 타입이 보존된다는 성질이다. 이를 증명하려면 변수와 치환을 다루는 보조정리가
필요하다. 최종 목표에서 출발해 각 경우의 증명에 필요한 보조정리까지 거슬러 올라가 보자.

  - *보존 정리*는 Types 장에서처럼 타입 유도에 대한 귀납법을 적용하고 한 단계 축약에 쓰인 규칙에 따라 경우를 나누어
    증명한다. 한 가지 큰 차이는 정의에서 치환을 사용하는 `Step.appAbs` 규칙이다. 이 단계가 타입을 보존함을
    보이려면 치환 자체가 타입을 보존한다는 사실이 필요하다.
  - *치환 보조정리*는 항 `t`의 변수 `x`를 타입이 올바른 닫힌 항 `s`로 치환해도 `t`의 타입이 보존된다는 정리다.
    `t`의 형태에 대한 귀납법으로 치환 정의의 각 경우를 살펴본다. 변수의 경우에는 빈 문맥에서 `s`의 타입이
    `σ`라는 사실로부터 임의의 문맥에서도 `s`의 타입이 `σ`임을 도출해야 한다. 이를 위해 다음 정리를 증명한다.
  - *약화* 보조정리. 문맥 `Γ`를 확장해도 타입 판단이 보존된다는 정리다.

Lean에서 형식화할 때는 필요한 보조정리부터 정의해야 하므로 약화에서 시작해 반대 순서로 진행한다.

### 약화 보조정리

먼저 문맥 `Γ`를 확장해도 타입 판단이 보존됨을 보인다. `Support/LF/Typeclasses.lean`에서 정의한
맵의 포함 관계 `Γ ⊆ Γ'`을 떠올려 보자.

한 가지 알아 둘 점이 있다. 여기와 치환 보조정리에서 쓰는 맵의 성질은 `TotalMap.update_neq`,
`TotalMap.update_shadow`, `TotalMap.update_permute`에 의존하는데, `Support/LF/Typeclasses.lean`은 이들을 연습문제로
남겨 두었다. 그 문제들을 풀기 전에는 이 장의 보존성 증명 자체에 `sorry`가 없어도 `#print axioms preservation`에
`sorryAx`가 나온다.
-/

theorem weakening {Γ Γ' : Context} {t : Tm} {τ : Ty}
    (hi : Γ ⊆ Γ') (ht : <{ Γ ⊢ t ⦂ τ }>) : <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
  | var _ x _ h =>
    constructor
    exact hi h
  | abs _ x _ _ _ _ ih =>
    constructor
    apply ih
    apply PartialMap.update_subset
    assumption
  | app _ _ _ _ _ _ _ ih₁ ih₂ =>
    constructor
    · apply ih₁
      exact hi
    · apply ih₂
      exact hi
  | tru => constructor
  | fls => constructor
  | ite _ _ _ _ _ _ _ _ ih₁ ih₂ ih₃ =>
    constructor
    · apply ih₁
      exact hi
    · apply ih₂
      exact hi
    · apply ih₃
      exact hi

/-!
`apply_rules`를 잘 활용하면 이 증명의 대부분을 자동화할 수 있다. `with` 뒤의 전술은 `induction`의 각 경우에
적용되고 `apply_rules`의 자동화로 모든 경우를 처리한다. 그러려면 전술에 `HasType`의 모든 생성자와
`PartialMap.update_subset` 보조정리를 제공해야 한다.
-/

theorem weakening' {Γ Γ' : Context} {t : Tm} {τ : Ty}
    (hi : Γ ⊆ Γ') (ht : <{ Γ ⊢ t ⦂ τ }>) : <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (apply_rules [PartialMap.update_subset] using StlcTyping)

/-!
아래에서 실제로 필요한 것은 이 정리에서 바로 따라오는 다음 결과다.
-/

theorem weakening_empty {Γ : Context} {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  -- 빈 문맥이 모든 문맥의 부분집합이라는 것을 직접 보이는 방법이다. 빈 문맥에서 조회에 성공하는
  -- 경우가 없음을 보이면 된다.
  · intros x b contra
    contradiction
  · assumption

/-!
### 치환 보조정리

이제 축약이 타입을 보존한다는 증명의 핵심, 즉 치환이 타입을 보존한다는 성질을 살펴보자.

치환 보조정리의 내용은 이렇다. 항 `t`에 자유 변수 `x`가 있고, `x`의 타입을 `τ'`으로 가정하면 `t`의 타입이 `τ`라고
하자. 또 다른 항 `v`의 타입이 `τ'`임을 이미 보였다고 하자. `v`는 `t`의 타입을 확인할 때 `x`에 대해 세운 가정을
만족하므로, `t`에서 자유롭게 등장하는 `x`를 각각 `v`로 바꾸어도 결과의 타입은 여전히 `τ`다.

증명: `t`에 대한 귀납법으로 모든 `τ`와 `Γ`에 대해 `x ↦ τ' ; Γ ⊢ t ⦂ τ`이고 `∅ ⊢ v ⦂ τ'`이면
`Γ ⊢ [x:=v]t ⦂ τ`임을 보인다.

  - `t`가 변수인 경우에는 `t`가 `x`인지 다른 변수인지에 따라 나눈다.

    - `t = x`이면 `x ↦ τ' ; Γ ⊢ x ⦂ τ`로부터 `τ' = τ`를 얻는다. 빈 문맥에서 `v`의 타입은 `τ' = τ`이므로, 이제
      `Γ`에서 `[x:=v]x = v`의 타입이 `τ`임을 보이면 된다. 약화 보조정리를 적용하면 된다.

    - `t`가 `x`와 다른 변수 `y`이면, 문맥 `x ↦ τ' ; Γ`와 `Γ`에서 `y`의 타입이 같다는 점만 확인하면 된다.

  - `t`가 람다 추상 `λy:σ. t₀`이면 `τ = σ → τ₁`다. 귀납 가설에 따르면 모든 `Γ'`, `τ₀`에 대해
    `x ↦ τ' ; Γ' ⊢ t₀ ⦂ τ₀`이면 `Γ' ⊢ [x:=v]t₀ ⦂ τ₀`이다. 타입 규칙을 살펴보면
    `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`도 성립해야 한다.

    결론의 치환 결과는 `x`와 `y`가 같은 변수인지에 따라 달라진다.

    먼저 `x = y`라고 하자. 치환의 정의에 따라 `[x:=v]t = t`이므로 `Γ ⊢ t ⦂ τ`만 보이면 된다. `HasType.abs`
    규칙을 적용하려면 `y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`을 보여야 한다. 이미 `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`이고
    `x = y`이므로 결론이 따라온다.

    다음으로 `x ≠ y`라고 하자. 다시 `HasType.abs`를 적용하면 `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`을 보이는 문제로
    바뀐다. `x ≠ y`이므로 `y ↦ σ ; x ↦ τ' ; Γ = x ↦ τ' ; y ↦ σ ; Γ`이고 따라서
    `x ↦ τ' ; y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`다. 이제 `Γ' = y ↦ σ ; Γ`로 두고 귀납 가설을 적용하면 원하는
    `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`을 얻는다.

  - `t`가 함수 적용 `t₁ t₂`이면 치환의 정의와 귀납 가설로 결론이 바로 따라온다.

  - 나머지 경우도 함수 적용의 경우와 비슷하다.
-/

theorem substitution_preserves_typing (Γ : Context) (x : String)
    (τ' : Ty) (t v : Tm) (τ : Ty)
    (hτ : <{ x ↦ τ' ; Γ ⊢ t ⦂ τ }>) (hv : <{ ∅ ⊢ v ⦂ τ' }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  -- `t`에 대한 귀납법을 쓰고 각 경우에 `hτ`의 유도를 살펴본다.
  induction t generalizing Γ τ with
  | var y =>
    cases hτ with
    | var _ _ _ h =>
      by_cases hxy : x = y
      · subst hxy
        rw [PartialMap.update_eq, Option.some.injEq] at h
        subst h
        rw [subst_var_eq]
        apply weakening_empty
        exact hv
      · rw [PartialMap.update_neq hxy] at h
        rw [subst_var_ne _ _ _ hxy]
        constructor
        exact h
  | app t₁ t₂ ih₁ ih₂ =>
    cases hτ with
    | app _ _ _ _ _ h₁ h₂ =>
      rw [subst_app]
      constructor
      · apply ih₁
        exact h₁
      · apply ih₂
        exact h₂
  | abs y σ t₁ ih =>
    cases hτ with
    | abs _ _ _ _ _ h =>
      by_cases hxy : x = y
      · subst hxy
        rw [subst_abs_eq]
        rw [PartialMap.update_shadow] at h
        constructor
        exact h
      · rw [subst_abs_ne _ _ _ _ _ hxy]
        rw [PartialMap.update_permute (Ne.symm hxy)] at h
        constructor
        apply ih
        exact h
  | tru =>
    cases hτ with
    | tru =>
      rw [subst_tru]
      constructor
  | fls =>
    cases hτ with
    | fls =>
      rw [subst_fls]
      constructor
  | ite c t e ihc iht ihe =>
    cases hτ with
    | ite _ _ _ _ _ h₁ h₂ h₃ =>
      rw [subst_ite]
      constructor
      · apply ihc
        exact h₁
      · apply iht
        exact h₂
      · apply ihe
        exact h₃

/-!
위 보조정리에서 `v`의 타입이 `τ'`이라고 가정한 문맥은 빈 문맥이다. 즉 `v`가 닫힌 항이라는 조건이 있다. 여기서 쓰는
간단한 치환 정의는 변수 포획을 피하지 않으므로 자유 변수가 있는 항을 다른 항에 대입하기에는 적합하지 않다. 다행히 이
증명에는 닫힌 항만 필요하다.

치환 보조정리는 치환과 타입 부여의 순서를 바꾸어도 결과가 같다는 뜻으로도 볼 수 있다. 적절한 문맥에서 `t`와 `v`에
각각 타입을 부여하고 치환으로 결합해도 되고, 먼저 치환한 뒤 `[x:=v] t`에 타입을 부여해도 된다.

#### 연습문제: 별 3개, 고급 (substitution_preserves_typing_from_typing_ind)

치환이 타입을 보존한다는 정리를 항에 대한 귀납법 대신 타입 유도에 대한 귀납법으로도 증명할 수 있음을 보여라.

(`progress`의 증명에서처럼 먼저 `generalize`로 `hτ`의 문맥에 이름을 붙인다. 여기서는 등식
`hΓ' : PartialMap.update Γ x τ' = Γ'`을 남긴다. 그런 다음 `generalizing Γ`를 붙여 귀납법을 쓴다.)
-/

theorem substitution_preserves_typing_from_typing_ind (Γ : Context)
    (x : String) (τ' : Ty) (t v : Tm) (τ : Ty)
    (hτ : <{ x ↦ τ' ; Γ ⊢ t ⦂ τ }>) (hv : <{ ∅ ⊢ v ⦂ τ' }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  sorry

/-!
### 보존 정리

이제 보존성을 증명할 준비가 됐다. 타입이 `τ`인 닫힌 항 `t`가 한 단계 축약해 `t'`이 되면 `t'`도 타입이 `τ`인 닫힌
항이다. 즉 작은 단계 축약 관계는 타입을 보존한다.

증명: `∅ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.

  - 마지막 규칙이 `HasType.var`, `HasType.abs`, `HasType.tru`, `HasType.fls`일 가능성은 바로 제외한다. 어느
    경우에도 `t`가 한 단계 축약할 수 없기 때문이다.

  - 마지막 규칙이 `HasType.app`이면 `t = t₁ t₂`이다. 부분 유도들로부터 `∅ ⊢ t₁ ⦂ τ₂ → τ`와 `∅ ⊢ t₂ ⦂ τ₂`를
    얻고 두 귀납 가설도 얻는다. (1) `t₁ ⟶ t₁'`이면 `∅ ⊢ t₁' ⦂ τ₂ → τ`이고, (2) `t₂ ⟶ t₂'`이면
    `∅ ⊢ t₂' ⦂ τ₂`이다. 이제 `t₁ t₂`를 `t'`으로 축약한 규칙에 따라 세 경우로 나눈다.

    - `t₁`이 `t₁'`으로 축약하고 `t₁ t₂`가 `Step.app1`에 따라 축약했다면, 첫 번째 귀납 가설에 의해 `t₁'`의
      타입은 `t₁`과 같은 `∅ ⊢ t₁' ⦂ τ₂ → τ`다. 따라서 `HasType.app`에 의해 `t₁' t₂`의 타입은 `τ`이다.

    - `Step.app2`의 경우도 같다. 이번에는 두 번째 귀납 가설을 쓴다.

    - `t₁ t₂`가 `Step.appAbs`로 축약하면 `t₁ = λx:τ₀. t₀`이고, `t₁ t₂`는 `[x:=t₂]t₀`로 축약한다. 치환
      보조정리를 적용하면 결론을 얻는다.

  - 마지막 규칙이 `HasType.ite`이면 `t = if t₁ then t₂ else t₃`이고 `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ₁`,
    `∅ ⊢ t₃ ⦂ τ₁`이 성립한다. 귀납 가설은 세 가지다. (1) `t₁ ⟶ t₁'`이면 `∅ ⊢ t₁' ⦂ Bool`이고, (2)
    `t₂ ⟶ t₂'`이면 `∅ ⊢ t₂' ⦂ τ₁`이며, (3) `t₃ ⟶ t₃'`이면 `∅ ⊢ t₃' ⦂ τ₁`이다.

    이번에도 `t`를 축약한 규칙에 따라 세 경우로 나눈다.

    - `t`가 `Step.ifTrue`나 `Step.ifFalse`로 `t₂` 또는 `t₃`이 되었다면, `t₂`와 `t₃`의 타입이 모두 `t`의
      타입과 같으므로 바로 결론을 얻는다.

    - 그 밖에는 `t`가 `Step.ifStep`에 따라 축약한다. 이때는 첫 번째 귀납 가설에서 곧바로 결론이 따라온다.
-/

theorem preservation (t t' : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) (hs : t ⟶ t') : <{ ∅ ⊢ t' ⦂ τ }> := by
  generalize hΓ : (∅ : Context) = Γ at hτ
  induction hτ generalizing t' with
  | var => cases hs
  | abs => cases hs
  | tru => cases hs
  | fls => cases hs
  | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
    subst hΓ
    cases hs with
    | appAbs _ _ _ _ _ =>
      -- 따로 확인할 경우는 하나뿐이다. 이 경우의 결론이 바로 치환 보조정리다.
      cases h₁ with
      | abs _ _ _ _ _ hb =>
        apply substitution_preserves_typing
        · exact hb
        · exact h₂
    | app1 _ t₁' _ h =>
      constructor
      · apply ih₁
        · exact h
        · rfl
      · exact h₂
    | app2 _ _ t₂' _ h =>
      constructor
      · exact h₁
      · apply ih₂
        · exact h
        · rfl
  | ite Γ t₁ t₂ t₃ τ₁ h₁ h₂ h₃ ih₁ ih₂ ih₃ =>
    subst hΓ
    cases hs with
    | ifTrue => exact h₂
    | ifFalse => exact h₃
    | ifStep _ t₁' _ _ h =>
      constructor
      · apply ih₁
        · exact h
        · rfl
      · exact h₂
      · exact h₃

/-!
#### 연습문제: 별 2개, 표준 (subject_expansion_stlc)

Types 장의 연습문제에서는 산술식과 불리언 식으로 이루어진 간단한 언어에서 주제 확장(subject expansion)이
성립하는지 물었다. 그 언어에서 성립하지 않았듯이 STLC에서도 성립하지 않는다. 즉 `t ⟶ t'`이고 `∅ ⊢ t' ⦂ τ`이라고
해서 언제나 `∅ ⊢ t ⦂ τ`인 것은 아니다. 조건문이 없는 반례로 보여라.

힌트: 각 증인은 `exists <{ ... }>`로 제시하라. `<{ true }>`, `<{ Bool }>`처럼 항과 타입 모두에 이 표기를 쓸 수 있다.
-/

theorem not_subject_expansion :
    ∃ (t t' : Tm) (τ : Ty),
      t ⟶ t' ∧ <{ ∅ ⊢ t' ⦂ τ }> ∧ ¬ <{ ∅ ⊢ t ⦂ τ }> := by
    sorry

/-!
## 타입 건전성

#### 연습문제: 별 2개, 표준, 선택 (type_soundness)

진행성과 보존성을 결합해 타입이 올바른 항은 *절대로* 막힌 상태에 도달하지 않음을 보여라.
-/

def Tm.IsStuck (t : Tm) : Prop := IsNormalForm Step t ∧ ¬ t.IsValue

theorem type_soundness (t t' : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) (hm : t ⟶* t') : ¬ t'.IsStuck := by
  intro hst
  obtain ⟨hnf, hnv⟩ := hst
  induction hm with
  | refl u =>
    sorry
  | step u w z h₁ _ ih =>
    sorry

/-!
## 타입의 유일성

#### 연습문제: 별 3개, 표준, 선택 (unique_types)

STLC에서는 타입도 유일하다. 주어진 문맥에서 한 항에 부여할 수 있는 타입은 많아야 하나다.
-/

theorem unique_types (Γ : Context) (e : Tm) (τ τ' : Ty)
    (h : <{ Γ ⊢ e ⦂ τ }>) (h' : <{ Γ ⊢ e ⦂ τ' }>) : τ = τ' := by
  sorry

/-!
## 문맥 불변성 (선택)

타입이 있는 언어에서 자주 쓰는 또 하나의 정리가 *문맥 불변성*이다. 문맥 `Γ`에서 항의 자유 변수에 영향을 주지 않는
부분을 바꾸어도 타입 판단은 유지된다. 이 절에서는 관련 용어를 정의하며 우리 체계에서 이 성질을 증명한다.

먼저 항의 *자유 변수*를 정의해야 한다. 항에 등장하는 변수 중에서 같은 이름을 바인딩하는 람다 추상의 유효 범위 바깥에
있는 변수다.

정확히 말해 항 `t` 안에서 변수 `X`가 적어도 한 번은 `X`를 바인딩하는 람다 추상 바깥에 등장하면 `X`는 `t`에
*자유롭게 등장한다*고 한다. 예를 들면 다음과 같다.

  - `λX:τ → τ'. X Y`에서는 `Y`가 자유롭게 등장하지만 `X`는 그렇지 않다.
  - `(λX:τ → τ'. X Y) X`에서는 `X`와 `Y`가 모두 자유롭게 등장한다.
  - `λX:τ → τ'. λY:τ. X Y`에는 자유롭게 등장하는 변수가 없다.

이를 `x ∈ᶠ t`라고 쓰고 “`x`는 `t`의 자유 변수다”라고 읽는다. 형식적으로는 다음과 같다.
-/

section
set_option hygiene false in
local infix:50 " ∈ᶠ " => AppearsFreeIn

inductive AppearsFreeIn (x : String) : Tm → Prop where
  | var : x ∈ᶠ (Tm.var x)
  | app1 (t₁ t₂ : Tm) (h : x ∈ᶠ t₁) : x ∈ᶠ <{ t₁ t₂ }>
  | app2 (t₁ t₂ : Tm) (h : x ∈ᶠ t₂) : x ∈ᶠ <{ t₁ t₂ }>
  | abs (y : String) (τ₁ : Ty) (t₁ : Tm) (hne : y ≠ x) (h : x ∈ᶠ t₁) :
      x ∈ᶠ <{ λ y : τ₁ . t₁ }>
  | ite1 (t₁ t₂ t₃ : Tm) (h : x ∈ᶠ t₁) :
      x ∈ᶠ <{ if t₁ then t₂ else t₃ }>
  | ite2 (t₁ t₂ t₃ : Tm) (h : x ∈ᶠ t₂) :
      x ∈ᶠ <{ if t₁ then t₂ else t₃ }>
  | ite3 (t₁ t₂ t₃ : Tm) (h : x ∈ᶠ t₃) :
      x ∈ᶠ <{ if t₁ then t₂ else t₃ }>
end

scoped infix:50 " ∈ᶠ " => AppearsFreeIn

/-!
항의 자유 변수는 그 항에 자유롭게 등장하는 변수들이다. 이를 이용하면 *닫힌* 항을 새로 정의할 수 있다. 이 정의는 타입이
잘못된 항에도 적용되며, 실제로 닫힌 항의 표준 정의다.
-/

def Tm.Closed (t : Tm) : Prop := ∀ x, ¬ x ∈ᶠ t

/-!
반대로 *열린* 항은 자유 변수가 있을 수도 있는 항이다. 즉 여기서 모든 항은 열린 항이고, 닫힌 항들은 그 부분집합이다.
‘열렸다’는 말은 정확히 ‘자유 변수를 포함할 수 있다’는 뜻이다.

#### 연습문제: 별 1개, 표준, 선택 (afi)

선택 문제지만 꼭 풀어 보기를 권한다. 아래에 `∈ᶠ` 관계의 각 규칙을 비형식 추론 규칙 표기로 적어라. 각 규칙의 뜻을
생각해 보는 것이 목적이니 표기는 편한 것을 써도 된다. 다소 기술적인 정의지만 람다 계산의 핵심인 치환과 그 성질을
이해하려면 꼭 알아야 한다.
-/

-- FILL IN HERE

/-!
다음으로, 변수 `x`가 항 `t`에 자유롭게 등장하고 `t`의 타입이 문맥 `Γ`에서 올바르면 `Γ`가 반드시 `x`에 어떤 타입을
부여함을 보인다.

증명: `x`가 `t`에 자유롭게 등장한다는 증명에 대한 귀납법을 사용한다. 임의의 문맥 `Γ`에서 `t`에 타입을 부여할 수
있다면 `Γ`가 `x`에 어떤 타입을 부여한다는 것을 보인다.

  - 마지막 규칙이 `AppearsFreeIn.var`이면 `t = x`이다. `t`에 문맥 `Γ`에서 타입을 부여할 수 있다고 가정했으므로
    `Γ`가 `x`에 타입을 부여한다는 결론을 바로 얻는다.
  - 마지막 규칙이 `AppearsFreeIn.app1`이면 `t = t₁ t₂`이고 `x`가 `t₁`에 자유롭게 등장한다. `t`의 타입이
    `Γ`에서 올바르므로 타입 규칙에 의해 `t₁`도 그렇다. 귀납 가설을 적용하면 `Γ`가 `x`에 타입을 부여함을 알 수
    있다.
  - 나머지 경우는 거의 비슷하다. `x`는 `t`의 부분항에 자유롭게 등장한다. `t`가 `Γ`에서 타입이 올바르므로 `x`가
    등장하는 부분항도 `Γ`에서 타입이 올바르다. 이제 귀납 가설이 원하는 결론을 준다.
  - 남은 경우는 `AppearsFreeIn.abs`이다. 여기서는 `t = λy:τ₁. t₁`이고 `x`가 `t₁`에 자유롭게 등장하며 `x`와
    `y`가 서로 다르다. 앞의 경우들과 달리 `t`의 타입은 `Γ`에서 올바르지만 본문 `t₁`의 타입은 확장된 문맥
    `y ↦ τ₁ ; Γ`에서 올바르다. 따라서 귀납 가설은 `y ↦ τ₁ ; Γ`가 `x`에 어떤 타입을 부여한다는 것까지만 알려
    준다. `x`와 `y`가 서로 다른 변수이므로 `PartialMap.update_neq`를 적용하면 `Γ`도 `x`에 타입을 부여한다고
    결론지을 수 있다.

#### 연습문제: 별 2개, 표준 (free_in_context)

다음 증명을 완성하라.
-/

theorem free_in_context (x : String) (t : Tm) (τ : Ty) (Γ : Context)
    (ha : x ∈ᶠ t) (hτ : <{ Γ ⊢ t ⦂ τ }>) : ∃ τ', Γ[x] = some τ' := by
  induction ha generalizing Γ τ with
  | var =>
    cases hτ with
    | var _ _ _ h =>
      constructor
      exact h
  | app1 _ _ _ ih =>
    cases hτ with
    | app _ _ _ _ _ h₁ _ =>
      apply ih
      exact h₁
  | app2 _ _ _ ih =>
    cases hτ with
    | app _ _ _ _ _ _ h₂ =>
      apply ih
      exact h₂
  | abs y _ _ hne _ ih =>
    sorry
  | ite1 _ _ _ _ ih =>
    cases hτ with
    | ite _ _ _ _ _ h₁ _ _ =>
      apply ih
      exact h₁
  | ite2 _ _ _ _ ih =>
    cases hτ with
    | ite _ _ _ _ _ _ h₂ _ =>
      apply ih
      exact h₂
  | ite3 _ _ _ _ ih =>
    cases hτ with
    | ite _ _ _ _ _ _ _ h₃ =>
      apply ih
      exact h₃

/-!
`free_in_context` 보조정리에서, 빈 문맥에서 타입이 올바른 항 `t`는 닫혀 있다는 사실이 바로 따라온다. 즉 자유
변수가 없다.

#### 연습문제: 별 2개, 표준, 선택 (typable_empty_closed)
-/

theorem typable_empty_closed (t : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) : t.Closed := by
  sorry

/-!
마지막으로 문맥 불변성을 보인다. 이는 타입 판단 `Γ ⊢ t ⦂ τ`의 증명에서 문맥 `Γ`를 다른 문맥 `Γ'`으로 바꾸고 싶을
때 유용하다. 언제 바꿔도 될까? 적어도 `t`의 모든 자유 변수에 대해 `Γ'`이 `Γ`와 같은 타입을 부여해야 할 것이다.
사실 이 조건 하나면 충분하다.

증명: `Γ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.

  - 마지막 규칙이 `HasType.var`이면 `t = x`이고 `Γ x = τ`다. 가정에 의해 `Γ' x = τ`도 성립하므로
    `HasType.var`에 따라 `Γ' ⊢ t ⦂ τ`를 얻는다.

  - 마지막 규칙이 `HasType.abs`이면 `t = λy:τ₂. t₁`이며 `τ = τ₂ → τ₁`과 `y ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁`이 성립한다.
    귀납 가설에 따르면 임의의 문맥 `Γ''`이 `t₁`의 모든 자유 변수에 `y ↦ τ₂ ; Γ`와 같은 타입을 부여하면,
    `Γ''`에서 `t₁`의 타입은 `τ₁`이다. 이제 `t`의 자유 변수에서 `Γ`와 일치하는 문맥 `Γ'`을 택하면
    `Γ' ⊢ λy:τ₂. t₁ ⦂ τ₂ → τ₁`을 보여야 한다.

    `HasType.abs`에 따라 `y ↦ τ₂ ; Γ' ⊢ t₁ ⦂ τ₁`만 보이면 된다. 귀납 가설에서 `Γ'' = y ↦ τ₂ ; Γ'`으로 두면,
    `t₁`에 자유롭게 등장하는 모든 변수에 대해 `y ↦ τ₂ ; Γ`와 `y ↦ τ₂ ; Γ'`이 같은 타입을 부여함을 보이는 것으로
    충분하다.

    `t₁`에 자유롭게 등장하는 변수는 `y`이거나 다른 변수다. `y ↦ τ₂ ; Γ`와 `y ↦ τ₂ ; Γ'`은 `y`에 같은 타입을
    부여한다. `t₁`에 자유롭게 등장하는 `y` 이외의 변수는 `t = λy:τ₂. t₁`에도 자유롭게 등장하므로, 가정에 의해
    `Γ`와 `Γ'`에서 타입이 같다. 따라서 `y ↦ τ₂ ; Γ`와 `y ↦ τ₂ ; Γ'`에서도 타입이 같다.

  - 마지막 규칙이 `HasType.app`이면 `t = t₁ t₂`이고 `Γ ⊢ t₁ ⦂ τ₂ → τ`와 `Γ ⊢ t₂ ⦂ τ₂`가 성립한다. 한 귀납
    가설에 따르면 모든 문맥 `Γ'`에 대해 `t₁`의 자유 변수에서 `Γ'`이 `Γ`와 일치하면 `Γ'`에서 `t₁`의 타입은
    `τ₂ → τ`이다. `t₂`에 대해서도 비슷한 귀납 가설이 있다. 이제 `t₁ t₂`의 모든 자유 변수에 대해 `Γ'`과 `Γ`가
    일치한다고 할 때 `Γ'`에서도 `t₁ t₂`의 타입이 `τ`임을 보여야 한다. `HasType.app`에 따라 `t₁`과 `t₂` 각각의
    타입이 `Γ'`에서나 `Γ`에서나 같음을 보이면 된다. 두 부분항의 자유 변수는 모두 `t₁ t₂`의 자유 변수이므로 귀납
    가설에서 결론이 따라온다.

#### 연습문제: 별 3개, 표준, 선택 (context_invariance)

다음 증명을 완성하라.
-/

theorem context_invariance (Γ Γ' : Context) (t : Tm) (τ : Ty)
    (hτ : <{ Γ ⊢ t ⦂ τ }>) (hf : ∀ x, x ∈ᶠ t → Γ[x] = Γ'[x]) :
    <{ Γ' ⊢ t ⦂ τ }> := by
  induction hτ generalizing Γ' with
  | var _ x _ h =>
    sorry
  | abs _ y _ _ _ _ ih =>
    sorry
  | app _ _ _ t₁ t₂ _ _ ih₁ ih₂ =>
    sorry
  | tru => constructor
  | fls => constructor
  | ite _ t₁ t₂ t₃ _ _ _ _ ih₁ ih₂ ih₃ =>
    constructor
    · apply ih₁
      intro z hz
      apply hf
      apply AppearsFreeIn.ite1
      exact hz
    · apply ih₂
      intro z hz
      apply hf
      apply AppearsFreeIn.ite2
      exact hz
    · apply ih₃
      intro z hz
      apply hf
      apply AppearsFreeIn.ite3
      exact hz

/-!
앞서 본 핵심 결과인 치환 보조정리는 약화 보조정리 대신 문맥 불변성 보조정리를 써서 증명할 수도 있다.

## 추가 연습문제

#### 연습문제: 별 1개, 표준, 선택 (progress_preservation_statement)

선택 문제지만 꼭 풀어 보기를 권한다. 위에 나온 정리문을 보지 말고 단순 타입 람다 계산의 진행성 정리와 보존 정리를
Lean 정리로 작성하라. 증명 자리에는 `sorry`를 써도 된다.

작성한 정리문이 변수 이름을 빼고 위의 것과 같다면 `apply progress`와 `apply preservation`으로 증명된다.

    theorem progress_statement :
        FILL IN HERE := by
      apply progress

    theorem preservation_statement :
        FILL IN HERE := by
      apply preservation

#### 연습문제: 별 2개, 표준 (stlc_variation1)

새 항 `zap`과 다음 축약 규칙을 추가한다고 하자.

    -------  (zap)
    t ⟶ zap

타입 규칙도 다음과 같이 추가한다.

    -----------  (zap)
    Γ ⊢ zap ⦂ τ

이 규칙들을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각 성질에 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고,
거짓이 된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준 (stlc_variation2)

이번에는 새 항 `foo`와 다음 축약 규칙들을 추가한다고 하자.

    ---------------   (foo1)
    (λx:τ. x) ⟶ foo

      ----------      (foo2)
      foo ⟶ true

이 규칙들을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이
된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준 (stlc_variation3)

이번에는 `Step` 관계에서 `Step.app1` 규칙을 제거한다고 하자. STLC의 다음 성질 중 어떤 것이 계속 성립하는가? 각각
‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준, 선택 (stlc_variation4)

이번에는 축약 관계에 다음 규칙을 추가한다고 하자.

    --------------------------------  (funnyIfTrue)
    (if true then t₁ else t₂) ⟶ true

이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이
된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준, 선택 (stlc_variation5)

이번에는 타입 관계에 다음 규칙을 추가한다고 하자.

    Γ ⊢ t₁ ⦂ Bool → Bool → Bool
           Γ ⊢ t₂ ⦂ Bool
    ---------------------------  (funnyApp)
         Γ ⊢ t₁ t₂ ⦂ Bool

이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이
된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준, 선택 (stlc_variation6)

이번에는 타입 관계에 다음 규칙을 추가한다고 하자.

     Γ ⊢ t₁ ⦂ Bool
     Γ ⊢ t₂ ⦂ Bool
    ----------------  (funnyApp')
    Γ ⊢ t₁ t₂ ⦂ Bool

이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이
된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성

#### 연습문제: 별 2개, 표준, 선택 (stlc_variation7)

STLC의 타입 관계에 다음 새 규칙을 추가한다고 하자.

    ---------------------  (funnyAbs)
    ∅ ⊢ λx:Bool. t ⦂ Bool

이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이
된 성질에는 반례를 들어라.

  - `Step`의 결정성
  - 진행성
  - 보존성
-/

end Stlc

/-!
## 연습문제: 산술 연산이 있는 STLC

STLC가 실제 프로그래밍 언어의 핵심이 될 수 있는지 알아보기 위해, 수를 나타내는 기초 타입과 상수, 기본 연산자를
추가해 보자.

추가할 산술 연산은 `Support/TS/Slang.lean`의 숫자 상수와 곱셈, Types 장의 후속자, 선행자, 0
검사다. 달라진 점은 이 연산들이 이제 변수와 람다 추상, 함수 적용도 갖춘 언어 안에 있다는 것이다. 따라서 산술 계산을 함수로 묶어 값처럼 주고받을 수 있다.
-/

namespace StlcArith

open scoped MyGetElem

/-!
타입에는 자연수 기초 타입을 더한다. 구성을 간단히 하려고 불리언 타입은 뺀다.
-/

inductive Ty where
  | arrow (τ₁ τ₂ : Ty)
  | nat

/-!
항에는 자연수 상수, 후속자, 선행자, 곱셈, 0 검사를 더한다.
-/

inductive Tm where
  | var (x : String)
  | app (t₁ t₂ : Tm)
  | abs (x : String) (τ : Ty) (t : Tm)
  | const (n : Nat)
  | succ (t : Tm)
  | pred (t : Tm)
  | mult (t₁ t₂ : Tm)
  | ite0 (c t e : Tm)

/-!
`StlcArith`는 이 장의 STLC를 확장한 언어가 아니라 별개의 언어다. 그래서 함께 쓰는 구체 구문도 따로 해석해야 한다. 항과
타입은 여전히 `<{ ... }>`를 쓰고 Stlc의 식별자 규약을 따른다. 라틴 대문자 식별자는 대상 언어 `StlcArith`의
이름이고, 소문자와 그리스 문자 식별자는 현재 범위에 있는 Lean 변수를 직접 가리킨다. 임의의 Lean 식을 넣으려면 `~`
역인용을 쓰며 대상 언어의 식별자에는 마침표를 넣을 수 없다.

(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

scoped syntax:max num : stlcTm
scoped syntax:60 stlcTm:60 " * " stlcTm:61 : stlcTm
scoped syntax:50 "if0 " stlcTm:51 " then " stlcTm:50 " else " stlcTm:50 : stlcTm

namespace Elab

open StlcCommon
open Lean Meta Elab Term

def language : Language where
  tyType := ``Ty
  tmType := ``Tm
  arrowCtor := ``Ty.arrow
  varCtor := ``Tm.var
  appCtor := ``Tm.app
  absCtor := ``Tm.abs

  -- 뒤에서 정의한다.
  subst := `StlcArith.subst
  hasType := `StlcArith.HasType

def natTyHandler : TyElabHandler :=
  fun _recur k T => do
    match T with
    | `(stlcTy| Nat) =>
        return mkConst ``Ty.nat
    | _ => k T

def tyHandlers : TyElabHandler :=
  natTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def arithTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| $n:num) => do
        return (mkApp (mkConst ``Tm.const) (mkNatLit n.getNat), free)
    | `(stlcTm| Nat) => do
        throwError "`Nat` is not a valid term."
    | `(stlcTm| succ $e:stlcTm) => do
        let (e, free) ←  recur Γ free e
        return (mkApp (mkConst ``Tm.succ) e, free)
    | `(stlcTm| pred $e:stlcTm) => do
        let (e, free) ←  recur Γ free e
        return (mkApp (mkConst ``Tm.pred) e, free)
    | `(stlcTm| $t₁:stlcTm * $t₂:stlcTm) => do
        let (e₁, free) ←  recur Γ free t₁
        let (e₂, free) ←  recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.mult) e₁ e₂, free)
    | `(stlcTm| if0 $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite0) c t e, free)
    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  arithTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.nat]
private def Ty.unexpandNat : Unexpander
  | stx => do
    let T ← `(stlcTy| $(mkIdentFrom stx `Nat):ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

private def reservedNames : String → Bool
  | "Nat" | "succ" | "pred" | "if0" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander :=
  Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.ite0]
private def Tm.unexpandIte : Unexpander
  | `($_ $c $t $e) =>
      `(<{ if0 $(getTm c) then $(getTm t) else $(getTm e) }>)
  | _ => throw ()

@[app_unexpander Tm.const]
def Tm.unexpandConst : Unexpander
  | `($_ $n:num) => `(<{ $n:num }>)
  | _ => throw ()

@[app_unexpander Tm.succ]
def Tm.unexpandSucc : Unexpander
  | stx@`($_ $t) => do
    let succ := mkObjectIdentFrom stx "succ"
    `(<{ $succ:ident $(getTm t) }>)
  | _ => throw ()

@[app_unexpander Tm.pred]
def Tm.unexpandPred : Unexpander
  | stx@`($_ $t) => do
    let pred := mkObjectIdentFrom stx "pred"
    `(<{ $pred:ident $(getTm t) }>)
  | _ => throw ()

@[app_unexpander Tm.mult]
def Tm.unexpandMult : Unexpander
  | `($_ $t₁ $t₂) => do
    let t ← `(stlcTm| $(getTm t₁) * $(getTm t₂))
    let q ← `(stlcQuoted| $t:stlcTm)
    `(<{ $q:stlcQuoted }>)
  | _ => throw ()

end Delab

/-!
이 종합 연습문제에서는 산술 연산을 갖춘 STLC의 정의와 성질을 다음 순서로 형식화한다.

STLC와 같은 규칙과 항에서 시작해 `StlcArith`의 핵심 정의를 채워라. 이어서 주어진 주요 보조정리와 정리를 증명하라.
앞에서처럼 필요한 보조정리를 직접 정의하고 증명해야 한다.

`Tm.IsValue`와 `Step`의 생성자를 채울 때, Stlc 장에서 `StlcEval`을 붙인 것처럼 `StlcArithEval` 속성을 붙여 두자.
그러면 이 언어에서도 `normalize using StlcArithEval`을 쓸 수 있다.

다 채운 뒤에는 Lean이 파일 전체를 받아들이는지 확인하라.

#### 연습문제: 별 5개, 표준 (StlcArith.subst)

치환은 STLC에서와 똑같이 정의하되, 새 생성자마다 경우를 하나씩 추가한다.
-/

def subst (x : String) (s : Tm) (t : Tm) : Tm := sorry

/-!
(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst

/-!
Stlc 장에서처럼 생성자마다 `subst`의 동작을 나타내는 `@[simp]` 단순화 보조정리도 작성해 두는 것이 좋다. 아래 치환
보조정리는 정의를 펼치지 않고 이 등식들로 고쳐 써서 증명한다. 두 생성자에는 보조정리가 두 개씩 필요하다. 바인딩하는
이름이 치환 대상과 같은지에 따라 동작이 다르기 때문이다.
-/

section
variable (x y : String) (s t t₁ t₂ t₃ : Tm) (τ : Ty) (n : Nat)
-- FILL IN HERE
end

/-!
다음은 값의 정의다.
-/

inductive Tm.IsValue : Tm → Prop where
  -- FILL IN HERE

/-!
이제 축약 관계를 정의한다.
-/

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  -- FILL IN HERE
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

/-!
다음 예를 보자.
-/

theorem Nat_step_example :
    ∃ t, <{ (λ X : Nat . λ Y : Nat . X * Y) 3 2 }> ⟶* t := by
  sorry

/-!
타입 문맥은 앞에서처럼 변수에서 타입으로 가는 부분 맵이다.
-/

abbrev Context := PartialMap String Ty

/-!
이제 타입 관계를 정의한다.
-/

inductive HasType : Context → Tm → Ty → Prop where
  -- FILL IN HERE

/-!
(다음 표기법의 내부 구현은 건너뛰어도 된다.)
-/

open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType

/-!
다음 예를 보자.
-/

theorem Nat_typing_example :
    <{ ∅ ⊢ (λ X : Nat . λ Y : Nat . X * Y) 3 2 ⦂ Nat }> := by
  sorry

/-!
### 증명에 필요한 정리

다음 보조정리들의 증명은 앞에서와 정확히 같다.

#### 연습문제: 별 4개, 표준 (StlcArith.weakening)
-/

theorem weakening (Γ Γ' : Context) (t : Tm) (τ : Ty)
    (hi : Γ ⊆ Γ') (hτ : <{ Γ ⊢ t ⦂ τ }>) : <{ Γ' ⊢ t ⦂ τ }> := by
  sorry

/-!
약화가 필요한 두 보조정리 역시 STLC에서와 같은 방법으로 증명한다.
-/

-- FILL IN HERE

/-!
### 보존성

#### 연습문제: 별 4개, 표준 (StlcArith.preservation)

힌트: 앞에서 사용했던 것과 같은 보조정리를 정의하고 증명해야 한다.
-/

theorem preservation (t t' : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) (hs : t ⟶ t') : <{ ∅ ⊢ t' ⦂ τ }> := by
  sorry

/-!
### 진행성

#### 연습문제: 별 4개, 표준 (StlcArith.progress)
-/

theorem progress (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  sorry

end StlcArith
