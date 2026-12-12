-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # StlcProp: Properties of STLC
-- # StlcProp: 단순 타입 람다 계산의 성질

--  In this chapter, we develop the fundamental theory of the Simply Typed
--  Lambda Calculus — in particular, the type safety theorem.
-- 이 장에서는 단순 타입 람다 계산의 기본 이론을 살펴보고, 특히 타입 안전성 정리를 증명한다.
--
--  We pick up where the Stlc chapter left off, so everything below lives
--  in the same namespace as the definitions it is about.
-- Stlc 장에서 이어지는 내용이므로 아래의 정리들은 모두 앞에서 다룬 정의와 같은 이름공간에 둔다.

namespace Stlc

open scoped MyGetElem
open scoped Elab

--  ## Canonical Forms
-- ## 정준형

--  As we saw for the very simple language in the Types chapter, the first
--  step in establishing basic properties of reduction and types is to
--  identify the possible *canonical forms* (i.e., well-typed values)
--  belonging to each type. For `Bool`, these are again the boolean values
--  `true` and `false`; for arrow types, they are lambda-abstractions.
-- Types 장의 간단한 언어에서 보았듯이, 축약과 타입의 기본 성질을 증명하려면 각 타입에서 가능한
-- 정준형, 즉 타입이 올바른 값의 형태부터 파악해야 한다. `Bool` 타입의 값은 여전히 `true`와 `false`이며,
-- 함수 타입의 값은 람다 추상이다.
--
--  Formally, we will need these lemmas only for terms that are not only
--  well typed but *closed* — i.e., well typed in the empty context.
-- 실제 증명에서는 타입이 올바르면서 닫혀 있는 항에 대해서만 이 보조정리들이 필요하다. 즉 빈
-- 문맥에서 타입을 부여할 수 있는 항만 다룬다.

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

--  ## Progress
-- ## 진행성

--  The *progress* theorem tells us that closed, well-typed terms are not
--  stuck: either a well-typed term is a value, or it can take a reduction
--  step. The proof is a relatively straightforward extension of the
--  progress proof we saw in the Types chapter. We give the proof in
--  English first, then the formal version.
-- 진행성 정리는 타입이 올바른 닫힌 항이 중간에 막히지 않는다는 뜻이다. 그런 항은 값이거나 한 단계
-- 축약할 수 있다. Types 장의 진행성 증명을 자연스럽게 확장해 증명할 수 있다. 먼저 말로 설명한 뒤
-- 형식 증명을 살펴본다.
--
--  *Proof*: By induction on the derivation of `∅ ⊢ t ⦂ τ`.
-- 증명: `∅ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.
--  - The last rule of the derivation cannot be `HasType.var`, since a
--    variable is never well typed in an empty context.
-- - 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 유도의 마지막 규칙은 `HasType.var`일 수 없다.
--  - The `HasType.tru`, `HasType.fls`, and `HasType.abs` cases are
--    trivial, since in each of these cases we can see by inspecting the
--    rule that `t` is a value.
-- - `HasType.tru`, `HasType.fls`, `HasType.abs`의 경우에는 각 규칙만 보아도 `t`가 값임을 알 수
-- 있다.
--  - If the last rule of the derivation is `HasType.app`, then `t` has the
--    form `t₁ t₂` for some `t₁` and `t₂`, where `∅ ⊢ t₁ ⦂ τ₂ → τ` and
--    `∅ ⊢ t₂ ⦂ τ₂` for some type `τ₂`. The induction hypothesis for the
--    first subderivation says that either `t₁` is a value or else it can
--    take a reduction step.
-- - 유도의 마지막 규칙이 `HasType.app`이면 `t`은 어떤 `t₁`와 `t₂`에 대해 `t₁ t₂` 꼴이다. 어떤 타입
-- `τ₂`에 대해 `∅ ⊢ t₁ ⦂ τ₂ → τ`와 `∅ ⊢ t₂ ⦂ τ₂`이 성립한다. 첫 번째 부분 유도에 대한 귀납 가설에
-- 따르면 `t₁`은 값이거나 한 단계 축약할 수 있다.
--    - If `t₁` is a value, then consider `t₂`, which by the induction
--      hypothesis for the second subderivation must also either be a value
--      or take a step.
-- - `t₁`이 값이면 `t₂`을 살펴본다. 두 번째 부분 유도의 귀납 가설에 따라 `t₂`도 값이거나 한 단계
-- 축약할 수 있다.
--      - Suppose `t₂` is a value. Since `t₁` is a value with an arrow
--        type, it must be a lambda abstraction; hence `t₁ t₂` can take a
--        step by `Step.appAbs`.
-- - `t₂`이 값이라고 하자. `t₁`은 함수 타입의 값이므로 람다 추상이어야 한다. 따라서 `t₁ t₂`는
-- `Step.appAbs`에 따라 한 단계 축약한다.
--      - Otherwise, `t₂` can take a step, and hence so can `t₁ t₂` by
--        `Step.app2`.
-- - 그렇지 않으면 `t₂`이 한 단계 축약할 수 있으므로 `t₁ t₂`도 `Step.app2`에 따라 한 단계 축약할 수
-- 있다.
--    - If `t₁` can take a step, then so can `t₁ t₂` by `Step.app1`.
-- - `t₁`이 한 단계 축약할 수 있다면 `t₁ t₂`도 `Step.app1`에 따라 한 단계 축약할 수 있다.
--  - If the last rule of the derivation is `HasType.ite`, then
--    `t = if t₁ then t₂ else t₃`, where `t₁` has type `Bool`. The first IH
--    says that `t₁` either is a value or takes a step.
-- - 마지막 규칙이 `HasType.ite`이면 `t = if t₁ then t₂ else t₃`이고, `t₁`의 타입은 `Bool`이다. 첫
-- 번째 귀납 가설에 따르면 `t₁`는 값이거나 한 단계 축약한다.
--    - If `t₁` is a value, then since it has type `Bool` it must be either
--      `true` or `false`. If it is `true`, then `t` steps to `t₂`;
--      otherwise it steps to `t₃`.
-- - `t₁`이 값이면 타입이 `Bool`이므로 `true`나 `false` 중 하나다. `true`이면 `t`가 `t₂`로, 그렇지
-- 않으면 `t₃`으로 축약한다.
--    - Otherwise, `t₁` takes a step, and therefore so does `t` (by
--      `Step.ifStep`).
-- - 그렇지 않으면 `t₁`이 한 단계 축약하고, `Step.ifStep`에 따라 `t`도 한 단계 축약한다.

theorem progress (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  generalize hΓ : (∅ : Context) = Γ at hτ
  induction hτ with
  | var Γ x τ₁ h =>
    subst hΓ
    -- Contradictory: variables cannot be typed in an empty context.
-- 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 모순이다.
    inversion h
  | abs => left; constructor
  | tru => left; constructor
  | fls => left; constructor
  | app Γ τ₁ τ₂ t₁ t₂ h₁ h₂ ih₁ ih₂ =>
    -- `t = t₁ t₂`. Proceed on whether `t₁` is a value or steps.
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

--  ### Exercise (3 stars): progress_from_term_ind (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개): progress_from_term_ind (고급) ⭐⭐⭐

--  Show that progress can also be proved by induction on terms instead of
--  induction on typing derivations.
-- 타입 유도에 대한 귀납법 대신 항에 대한 귀납법으로도 진행성을 증명할 수 있음을 보여라.

theorem progress' (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  sorry

--  ## Preservation
-- ## 보존성

--  The other half of the type soundness property is the preservation of
--  types during reduction. For this part, we'll need to develop some
--  technical machinery for reasoning about variables and substitution.
--  Working from top to bottom (from the high-level property we are
--  actually interested in to the lowest-level technical lemmas that are
--  needed by various cases of the more interesting proofs), the story goes
--  like this:
-- 타입 건전성의 나머지 절반은 축약해도 타입이 보존된다는 성질이다. 이를 증명하려면 변수와 치환을
-- 다루는 보조정리가 필요하다. 최종 목표에서 출발해 각 경우의 증명에 필요한 보조정리까지 거슬러
-- 올라가 보자.
--  - The *preservation theorem* is proved by induction on a typing
--    derivation and case analysis on the step relation, pretty much as we
--    did in the Types chapter. The one case that is significantly
--    different is the one for the `Step.appAbs` rule, whose definition
--    uses the substitution operation. To see that this step preserves
--    typing, we need to know that the substitution itself does. So we
--    prove a...
-- - 보존 정리는 Types 장에서처럼 타입 유도에 대한 귀납법을 적용하고 한 단계 축약에 쓰인 규칙에
-- 따라 경우를 나누어 증명한다. 한 가지 큰 차이는 정의에서 치환을 사용하는 `Step.appAbs` 규칙이다.
-- 이 단계가 타입을 보존함을 보이려면 치환 자체가 타입을 보존한다는 사실이 필요하다.
--  - *substitution lemma*, stating that substituting a (closed,
--    well-typed) term `s` for a variable `x` in a term `t` preserves the
--    type of `t`. The proof goes by induction on the form of `t` and
--    requires looking at all the different cases in the definition of
--    substitution. This time, for the variables case, we discover that we
--    need to deduce from the fact that a term `s` has type `σ` in the
--    empty context the fact that `s` has type `σ` in every context. For
--    this we prove a...
-- - 치환 보조정리는 항 `t`의 변수 `x`을 타입이 올바른 닫힌 항 `s`으로 치환해도 `t`의 타입이
-- 보존된다는 정리다. `t`의 형태에 대한 귀납법으로 치환 정의의 각 경우를 살펴본다. 변수의 경우에는
-- 빈 문맥에서 `s`의 타입이 `σ`이라는 사실로부터 임의의 문맥에서도 `s`의 타입이 `σ`임을 도출해야
-- 한다. 이를 위해 다음 정리를 증명한다.
--  - *weakening* lemma, showing that typing is preserved under
--    "extensions" to the context `Γ`.
-- - 약화 보조정리. 문맥 `Γ`를 확장해도 타입 판단이 보존된다는 정리다.
--
--  To make Lean happy, though, we need to formalize the story in the
--  opposite order, starting with weakening...
-- Lean에서 형식화할 때는 필요한 보조정리부터 정의해야 하므로 약화에서 시작해 반대 순서로 진행한다.

--  ### The Weakening Lemma
-- ### 약화 보조정리

--  First, we show that typing is preserved under "extensions" to the
--  context `Γ`. (Recall map inclusion, `Γ ⊆ Γ'`, from the `Typeclasses`
--  chapter.)
-- 먼저 문맥 `Γ`를 확장해도 타입 판단이 보존됨을 보인다. `Typeclasses` 장에서 본 맵의 포함 관계
-- `Γ ⊆ Γ'`를 떠올려 보자.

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

--  Through judicious use of `apply_rules`, we can heavily automate this
--  proof. The tactic after `with` is applied to every case of the
--  `induction` and handles all the cases using `apply_rules`'s automation.
--  We must give the tactic access to all the `HasType` constructors and
--  the `PartialMap.update_subset` lemma for this to work:
-- `apply_rules`을 잘 활용하면 이 증명의 대부분을 자동화할 수 있다. `with` 뒤의 전술은 `induction`의
-- 각 경우에 적용되고 `apply_rules`의 자동화로 모든 경우를 처리한다. 그러려면 전술에 `HasType`의
-- 모든 생성자와 `PartialMap.update_subset` 보조정리를 제공해야 한다.

theorem weakening' {Γ Γ' : Context} {t : Tm} {τ : Ty}
    (hi : Γ ⊆ Γ') (ht : <{ Γ ⊢ t ⦂ τ }>) : <{ Γ' ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with
    (apply_rules [PartialMap.update_subset] using StlcTyping)

--  The following simple corollary is what we actually need below.
-- 아래에서 실제로 필요한 것은 이 정리에서 바로 따라오는 다음 결과다.

theorem weakening_empty {Γ : Context} {t : Tm} {τ : Ty}
    (ht : <{ ∅ ⊢ t ⦂ τ }>) :
    <{ Γ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  -- this is the "manual" way to show that the empty context is a
  -- subset of any context: show that a 'lookup' in it is impossible.
-- 빈 문맥이 모든 문맥의 부분집합이라는 것을 직접 보이는 방법이다. 빈 문맥에서 조회에 성공하는
-- 경우가 없음을 보이면 된다.
  · intros x b contra
    contradiction
  · assumption

--  ### The Substitution Lemma
-- ### 치환 보조정리

--  Now we come to the conceptual heart of the proof that reduction
--  preserves types — namely, the observation that *substitution* preserves
--  types.
-- 이제 축약이 타입을 보존한다는 증명의 핵심, 즉 치환이 타입을 보존한다는 성질을 살펴보자.
--
--  Formally, the so-called *substitution lemma* says this: Suppose we have
--  a term `t` with a free variable `x`, and suppose we've assigned a type
--  `τ` to `t` under the assumption that `x` has some type `τ'`. Also,
--  suppose that we have some other term `v` and that we've shown that `v`
--  has type `τ'`. Then, since `v` satisfies the assumption we made about
--  `x` when typing `t`, we can substitute `v` for each of the occurrences
--  of `x` in `t` and obtain a new term that still has type `τ`.
-- 치환 보조정리의 내용은 이렇다. 항 `t`에 자유 변수 `x`이 있고, `x`의 타입을 `τ'`으로 가정하면 `t`의
-- 타입이 `τ`라고 하자. 또 다른 항 `v`의 타입이 `τ'`임을 이미 보였다고 하자. `v`는 `t`의 타입을
-- 확인할 때 `x`에 대해 세운 가정을 만족하므로, `t`에서 자유롭게 등장하는 `x`을 각각 `v`로 바꾸어도
-- 결과의 타입은 여전히 `τ`다.
--
--  *Proof*: We show, by induction on `t`, that for all `τ` and `Γ`, if
--  `x ↦ τ' ; Γ ⊢ t ⦂ τ` and `∅ ⊢ v ⦂ τ'`, then `Γ ⊢ [x:=v]t ⦂ τ`.
-- 증명: `t`에 대한 귀납법으로 모든 `τ`와 `Γ`에 대해 `x ↦ τ' ; Γ ⊢ t ⦂ τ`이고 `∅ ⊢ v ⦂ τ'`이면
-- `Γ ⊢ [x:=v]t ⦂ τ`임을 보인다.
--  - If `t` is a variable there are two cases to consider, depending on
--    whether `t` is `x` or some other variable.
-- - `t`이 변수인 경우에는 `t`이 `x`인지 다른 변수인지에 따라 나눈다.
--    - If `t = x`, then from the fact that `x ↦ τ' ; Γ ⊢ x ⦂ τ` we
--      conclude that `τ' = τ`. We must show that `[x:=v]x = v` has type
--      `τ` under `Γ`, given the assumption that `v` has type `τ' = τ`
--      under the empty context. This follows from the weakening lemma.
-- - `t = x`이면 `x ↦ τ' ; Γ ⊢ x ⦂ τ`로부터 `τ' = τ`를 얻는다. 빈 문맥에서 `v`의 타입은 `τ' = τ`이므로,
-- 이제 `Γ`에서 `[x:=v]x = v`의 타입이 `τ`임을 보이면 된다. 약화 보조정리를 적용하면 된다.
--    - If `t` is some variable `y` that is not equal to `x`, then we need
--      only note that `y` has the same type under `x ↦ τ' ; Γ` as under
--      `Γ`.
-- - `t`이 `x`와 다른 변수 `y`이면, 문맥 `x ↦ τ' ; Γ`과 `Γ`에서 `y`의 타입이 같다는 점만 확인하면
-- 된다.
--
--  - If `t` is an abstraction `λy:σ. t₀`, then `τ = σ → τ₁` and the IH
--    tells us, for all `Γ'` and `τ₀`, that if `x ↦ τ' ; Γ' ⊢ t₀ ⦂ τ₀`,
--    then `Γ' ⊢ [x:=v]t₀ ⦂ τ₀`. Moreover, by inspecting the typing rules
--    we see it must be the case that `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`.
-- - `t`이 람다 추상 `λy:σ. t₀`이면 `τ = σ → τ₁`다. 귀납 가설에 따르면 모든 `Γ'`, `τ₀`에 대해
-- `x ↦ τ' ; Γ' ⊢ t₀ ⦂ τ₀`이면 `Γ' ⊢ [x:=v]t₀ ⦂ τ₀`이다. 타입 규칙을 살펴보면
-- `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`도 성립해야 한다.
--
--    The substitution in the conclusion behaves differently depending on
--    whether `x` and `y` are the same variable.
-- 결론의 치환 결과는 `x`와 `y`이 같은 변수인지에 따라 달라진다.
--
--    First, suppose `x = y`. Then, by the definition of substitution,
--    `[x:=v]t = t`, so we just need to show `Γ ⊢ t ⦂ τ`. Using
--    `HasType.abs`, we need to show that `y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`. But we
--    know `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`, and the claim follows since
--    `x = y`.
-- 먼저 `x = y`이라고 하자. 치환의 정의에 따라 `[x:=v]t = t`이므로 `Γ ⊢ t ⦂ τ`만 보이면 된다.
-- `HasType.abs` 규칙을 적용하려면 `y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`를 보여야 한다. 이미
-- `y ↦ σ ; x ↦ τ' ; Γ ⊢ t₀ ⦂ τ₁`이고 `x = y`이므로 결론이 따라온다.
--
--    Second, suppose `x ≠ y`. Again, using `HasType.abs`, we need to show
--    that `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`. Since `x ≠ y`, we have
--    `y ↦ σ ; x ↦ τ' ; Γ = x ↦ τ' ; y ↦ σ ; Γ`. So we have
--    `x ↦ τ' ; y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`. Then, the IH applies (taking
--    `Γ' = y ↦ σ ; Γ`), giving us `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`, as
--    required.
-- 다음으로 `x ≠ y`이라고 하자. 다시 `HasType.abs`을 적용하면 `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`를 보이는
-- 문제로 바뀐다. `x ≠ y`이므로 `y ↦ σ ; x ↦ τ' ; Γ = x ↦ τ' ; y ↦ σ ; Γ`이고 따라서
-- `x ↦ τ' ; y ↦ σ ; Γ ⊢ t₀ ⦂ τ₁`다. 이제 `Γ' = y ↦ σ ; Γ`로 두고 귀납 가설을 적용하면 원하는
-- `y ↦ σ ; Γ ⊢ [x:=v]t₀ ⦂ τ₁`를 얻는다.
--
--  - If `t` is an application `t₁ t₂`, the result follows
--    straightforwardly from the definition of substitution and the
-- - `t`이 함수 적용 `t₁ t₂`이면 치환의 정의와 귀납 가설로 결론이 바로 따라온다.
--    induction hypotheses.
--
--  - The remaining cases are similar to the application case.
-- - 나머지 경우도 함수 적용의 경우와 비슷하다.

theorem substitution_preserves_typing (Γ : Context) (x : String)
    (τ' : Ty) (t v : Tm) (τ : Ty)
    (hτ : <{ x ↦ τ' ; Γ ⊢ t ⦂ τ }>) (hv : <{ ∅ ⊢ v ⦂ τ' }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  -- By induction on `t`;
  -- in each case we get at the derivation of `hτ`.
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

--  One technical subtlety in the statement of the above lemma is that we
--  assume `v` has type `τ'` in the *empty* context — in other words, we
--  assume `v` is closed. (Since we are using a simple definition of
--  substitution that is not capture-avoiding, it doesn't make sense to
--  substitute non-closed terms into other terms. Fortunately, closed terms
--  are all we need!)
-- 위 보조정리에서 `v`의 타입이 `τ'`이라고 가정한 문맥은 빈 문맥이다. 즉 `v`이 닫힌 항이라는 조건이
-- 있다. 여기서 쓰는 간단한 치환 정의는 변수 포획을 피하지 않으므로 자유 변수가 있는 항을 다른 항에
-- 대입하기에는 적합하지 않다. 다행히 이 증명에는 닫힌 항만 필요하다.
--
--  The substitution lemma can also be viewed as a kind of "commutation
--  property." Intuitively, it says that substitution and typing can be
--  done in either order: we can either assign types to the terms `t` and
--  `v` separately (under suitable contexts) and then combine them using
--  substitution, or we can substitute first and then assign a type to
--  `[x:=v] t`; the result is the same either way.
-- 치환 보조정리는 치환과 타입 부여의 순서를 바꾸어도 결과가 같다는 뜻으로도 볼 수 있다. 적절한
-- 문맥에서 `t`과 `v`에 각각 타입을 부여하고 치환으로 결합해도 되고, 먼저 치환한 뒤 `[x:=v] t`에
-- 타입을 부여해도 된다.

--  ### Exercise (3 stars): substitution_preserves_typing_from_typing_ind (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개): substitution_preserves_typing_from_typing_ind (고급) ⭐⭐⭐

--  Show that substitution*preserves*typing can also be proved by induction
--  on typing derivations instead of induction on terms.
-- 치환이 타입을 보존한다는 정리를 항에 대한 귀납법 대신 타입 유도에 대한 귀납법으로도 증명할 수
-- 있음을 보여라.

theorem substitution_preserves_typing_from_typing_ind (Γ : Context)
    (x : String) (τ' : Ty) (t v : Tm) (τ : Ty)
    (hτ : <{ x ↦ τ' ; Γ ⊢ t ⦂ τ }>) (hv : <{ ∅ ⊢ v ⦂ τ' }>) :
    <{ Γ ⊢ [x := v] t ⦂ τ }> := by
  sorry

--  ### Main Theorem
-- ### 보존 정리

--  We now have the ingredients we need to prove preservation: if a closed,
--  well-typed term `t` has type `τ` and takes a step to `t'`, then `t'` is
--  also a closed term with type `τ`. In other words, the small-step
--  reduction relation preserves types.
-- 이제 보존성을 증명할 준비가 됐다. 타입이 `τ`인 닫힌 항 `t`이 한 단계 축약해 `t'`가 되면 `t'`도
-- 타입이 `τ`인 닫힌 항이다. 즉 작은 단계 축약 관계는 타입을 보존한다.
--
--  *Proof*: By induction on the derivation of `∅ ⊢ t ⦂ τ`.
-- 증명: `∅ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.
--  - We can immediately rule out `HasType.var`, `HasType.abs`,
--    `HasType.tru`, and `HasType.fls` as final rules in the derivation,
--    since in each of these cases `t` cannot take a step.
-- - 마지막 규칙이 `HasType.var`, `HasType.abs`, `HasType.tru`, `HasType.fls`일 가능성은 바로
-- 제외한다. 어느 경우에도 `t`가 한 단계 축약할 수 없기 때문이다.
--
--  - If the last rule in the derivation is `HasType.app`, then
--    `t = t₁ t₂`, and there are subderivations showing that
--    `∅ ⊢ t₁ ⦂ τ₂ → τ` and `∅ ⊢ t₂ ⦂ τ₂` plus two induction hypotheses:
-- - 마지막 규칙이 `HasType.app`이면 `t = t₁ t₂`이다. 부분 유도들로부터 `∅ ⊢ t₁ ⦂ τ₂ → τ`와
-- `∅ ⊢ t₂ ⦂ τ₂`을 얻고 두 귀납 가설도 얻는다.
--    (1) `t₁ ⟶ t₁'` implies `∅ ⊢ t₁' ⦂ τ₂ → τ` and (2) `t₂ ⟶ t₂'` implies
--    `∅ ⊢ t₂' ⦂ τ₂`. There are now three subcases to consider, one for
--    each rule that could be used to show that `t₁ t₂` takes a step to
--    `t'`.
-- (1) `t₁ ⟶ t₁'`이면 `∅ ⊢ t₁' ⦂ τ₂ → τ`이고, (2) `t₂ ⟶ t₂'`이면 `∅ ⊢ t₂' ⦂ τ₂`이다. 이제 `t₁ t₂`를
-- `t'`로 축약한 규칙에 따라 세 경우로 나눈다.
--    - If `t₁ t₂` takes a step by `Step.app1`, with `t₁` stepping to
--      `t₁'`, then, by the first IH, `t₁'` has the same type as `t₁`
--      (`∅ ⊢ t₁' ⦂ τ₂ → τ`), and hence by `HasType.app` `t₁' t₂` has type
--      `τ`.
-- - `t₁`가 `t₁'`으로 축약하고 `t₁ t₂`이 `Step.app1`에 따라 축약했다면, 첫 번째 귀납 가설에 의해
-- `t₁'`의 타입은 `t₁`와 같은 `∅ ⊢ t₁' ⦂ τ₂ → τ`다. 따라서 `HasType.app`에 의해 `t₁' t₂`의 타입은
-- `τ`이다.
--    - The `Step.app2` case is similar, using the second IH.
-- - `Step.app2`의 경우도 같다. 이번에는 두 번째 귀납 가설을 쓴다.
--    - If `t₁ t₂` takes a step by `Step.appAbs`, then `t₁ = λx:τ₀. t₀` and
--      `t₁ t₂` steps to `[x:=t₂]t₀`; the desired result now follows from
--      the substitution lemma.
-- - `t₁ t₂`이 `Step.appAbs`로 축약하면 `t₁ = λx:τ₀. t₀`이고, `t₁ t₂`은 `[x:=t₂]t₀`으로 축약한다.
-- 치환 보조정리를 적용하면 결론을 얻는다.
--
--  - If the last rule in the derivation is `HasType.ite`, then
--    `t = if t₁ then t₂ else t₃`, with `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ₁`, and
--    `∅ ⊢ t₃ ⦂ τ₁`, and with three induction hypotheses: (1) `t₁ ⟶ t₁'`
--    implies `∅ ⊢ t₁' ⦂ Bool`, (2) `t₂ ⟶ t₂'` implies `∅ ⊢ t₂' ⦂ τ₁`, and
-- - 마지막 규칙이 `HasType.ite`이면 `t = if t₁ then t₂ else t₃`이고 `∅ ⊢ t₁ ⦂ Bool`, `∅ ⊢ t₂ ⦂ τ₁`,
-- `∅ ⊢ t₃ ⦂ τ₁`가 성립한다. 귀납 가설은 세 가지다. (1) `t₁ ⟶ t₁'`이면 `∅ ⊢ t₁' ⦂ Bool`이고, (2)
-- `t₂ ⟶ t₂'`이면 `∅ ⊢ t₂' ⦂ τ₁`이며,
--    (3) `t₃ ⟶ t₃'` implies `∅ ⊢ t₃' ⦂ τ₁`.
-- (3) `t₃ ⟶ t₃'`이면 `∅ ⊢ t₃' ⦂ τ₁`이다.
--
--    There are again three subcases to consider, depending on how `t`
--    steps.
-- 이번에도 `t`을 축약한 규칙에 따라 세 경우로 나눈다.
--    - If `t` steps to `t₂` or `t₃` by `Step.ifTrue` or `Step.ifFalse`,
--      the result is immediate, since `t₂` and `t₃` have the same type as
--      `t`.
-- - `t`이 `Step.ifTrue`이나 `Step.ifFalse`로 `t₂` 또는 `t₃`가 되었다면, `t₂`과 `t₃`의 타입이 모두
-- `t`의 타입과 같으므로 바로 결론을 얻는다.
--    - Otherwise, `t` steps by `Step.ifStep`, and the desired conclusion
--      follows directly from the first induction hypothesis.
-- - 그 밖에는 `t`이 `Step.ifStep`에 따라 축약한다. 이때는 첫 번째 귀납 가설에서 곧바로 결론이
-- 따라온다.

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
      -- The one interesting case: the desired result is the
      -- substitution lemma.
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

--  ### Exercise (2 stars): subject_expansion_stlc (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): subject_expansion_stlc (수동 채점) ⭐⭐

--  An exercise in the Types chapter asked about the *subject expansion*
--  property for the simple language of arithmetic and boolean expressions.
--  This property did not hold for that language, and it also fails for
--  STLC. That is, it is not always the case that, if `t ⟶ t'` and
--  `∅ ⊢ t' ⦂ τ`, then `∅ ⊢ t ⦂ τ`. Show this by giving a counter-example
--  that does *not involve conditionals*.
-- Types 장의 연습문제에서는 산술식과 불리언 식으로 이루어진 간단한 언어에서 주제 확장(subject
-- expansion)이 성립하는지 물었다. 그 언어에서 성립하지 않았듯이 STLC에서도 성립하지 않는다. 즉
-- `t ⟶ t'`이고 `∅ ⊢ t' ⦂ τ`이라고 해서 언제나 `∅ ⊢ t ⦂ τ`인 것은 아니다. 조건문이 없는 반례로
-- 보여라.

theorem not_subject_expansion :
    ∃ (t t' : Tm) (τ : Ty),
      t ⟶ t' ∧ <{ ∅ ⊢ t' ⦂ τ }> ∧ ¬ <{ ∅ ⊢ t ⦂ τ }> := by
    -- Hint: for giving counterexamples in STLC, give each witness
    -- with `exists <{ … }>`.  This works for both terms and types, as
    -- in `<{true}>` and `<{ Bool }>`.
-- 힌트: STLC 반례의 각 증인은 `exists <{ … }>`로 제시하라. `<{true}>`, `<{ Bool }>`처럼 항과 타입
-- 모두에 이 표기를 쓸 수 있다.
    sorry

--  ## Type Soundness
-- ## 타입 건전성

--  ### Exercise (2 stars): type_soundness (Optional) ⭐⭐
-- ### 연습문제(별 2개): type_soundness (선택) ⭐⭐

--  Put progress and preservation together and show that a well-typed term
--  can *never* reach a stuck state.
-- 진행성과 보존성을 결합해 타입이 올바른 항은 절대로 막힌 상태에 도달하지 않음을 보여라.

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

--  ## Uniqueness of Types
-- ## 타입의 유일성

--  ### Exercise (3 stars): unique_types (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): unique_types (선택) ⭐⭐⭐

--  Another nice property of the STLC is that types are unique: a given
--  term (in a given context) has at most one type.
-- STLC에서는 타입도 유일하다. 주어진 문맥에서 한 항에 부여할 수 있는 타입은 많아야 하나다.

theorem unique_types (Γ : Context) (e : Tm) (τ τ' : Ty)
    (h : <{ Γ ⊢ e ⦂ τ }>) (h' : <{ Γ ⊢ e ⦂ τ' }>) : τ = τ' := by
  sorry

--  ## Context Invariance (Optional)
-- ## 문맥 불변성 (선택)

--  Another standard technical lemma associated with typed languages is
--  *context invariance*. It states that typing is preserved under
--  "inessential changes" to the context `Γ` — in particular, changes that
--  do not affect any of the free variables of the term. In this section,
--  we establish this property for our system, introducing some other
--  standard terminology on the way.
-- 타입이 있는 언어에서 자주 쓰는 또 하나의 정리가 문맥 불변성이다. 문맥 `Γ`에서 항의 자유 변수에
-- 영향을 주지 않는 부분을 바꾸어도 타입 판단은 유지된다. 이 절에서는 관련 용어를 정의하며 우리
-- 체계에서 이 성질을 증명한다.
--
--  First, we need to define the *free variables* in a term — i.e.,
--  variables that are used in the term in positions that are *not* in the
--  scope of an enclosing function abstraction binding a variable of the
--  same name.
-- 먼저 항의 자유 변수를 정의해야 한다. 항에 등장하는 변수 중에서 같은 이름을 바인딩하는 람다
-- 추상의 유효 범위 바깥에 있는 변수다.
--
--  More technically, a variable `X` *appears free in* a term `t` if `t`
--  contains some occurrence of `X` that is not under an abstraction
--  labeled `X`. For example:
-- 정확히 말해 항 `t` 안에서 변수 `X`이 적어도 한 번은 `X`을 바인딩하는 람다 추상 바깥에 등장하면
-- `X`은 `t`에 자유롭게 등장한다고 한다. 예를 들면 다음과 같다.
--  - `Y` appears free, but `X` does not, in `λX:τ → τ'. X Y`
-- - `λX:τ → τ'. X Y`에서는 `Y`이 자유롭게 등장하지만 `X`은 그렇지 않다.
--  - both `X` and `Y` appear free in `(λX:τ → τ'. X Y) X`
-- - `(λX:τ → τ'. X Y) X`에서는 `X`과 `Y`이 모두 자유롭게 등장한다.
--  - no variables appear free in `λX:τ → τ'. λY:τ. X Y`
-- - `λX:τ → τ'. λY:τ. X Y`에는 자유롭게 등장하는 변수가 없다.
--
--  We write this schematically as `x ∈ᶠ t`, reading the relation as "`x`
--  is one of the free variables of `t`". Formally:
-- 이를 `x ∈ᶠ t`라고 쓰고 “`x`은 `t`의 자유 변수다”라고 읽는다. 형식적으로는 다음과 같다.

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

--  The *free variables* of a term are just the variables that appear free
--  in it. This gives us another way to define *closed* terms — arguably a
--  better one, since it applies even to ill-typed terms. Indeed, this is
--  the standard definition of the term "closed."
-- 항의 자유 변수는 그 항에 자유롭게 등장하는 변수들이다. 이를 이용하면 닫힌 항을 새로 정의할 수
-- 있다. 이 정의는 타입이 잘못된 항에도 적용되며, 실제로 닫힌 항의 표준 정의다.

def Tm.Closed (t : Tm) : Prop := ∀ x, ¬ x ∈ᶠ t

--  Conversely, an *open* term is one that may contain free variables.
--  (I.e., every term is an open term; the closed terms are a subset of the
--  open ones. "Open" precisely means "possibly containing free
--  variables.")
-- 반대로 열린 항은 자유 변수가 있을 수도 있는 항이다. 즉 여기서 모든 항은 열린 항이고, 닫힌 항들은
-- 그 부분집합이다. ‘열렸다’는 말은 정확히 ‘자유 변수를 포함할 수 있다’는 뜻이다.

--  ### Exercise (1 star): afi (Optional, Manually graded) ⭐
-- ### 연습문제(별 1개): afi (선택, 수동 채점) ⭐

--  (Officially optional, but strongly recommended!) In the space below,
--  write out the rules of the `∈ᶠ` relation in informal inference-rule
--  notation. (Use whatever notational conventions you like — the point of
--  the exercise is just for you to think a bit about the meaning of each
--  rule.) Although this is a rather low-level, technical definition,
--  understanding it is crucial to understanding substitution and its
--  properties, which are really the crux of the lambda-calculus.
-- 선택 문제지만 꼭 풀어 보기를 권한다. 아래에 `∈ᶠ` 관계의 각 규칙을 비형식 추론 규칙 표기로
-- 적어라. 각 규칙의 뜻을 생각해 보는 것이 목적이니 표기는 편한 것을 써도 된다. 다소 기술적인
-- 정의지만 람다 계산의 핵심인 치환과 그 성질을 이해하려면 꼭 알아야 한다.

--  (End of exercise)
-- (연습문제 끝)

--  Next, we show that if a variable `x` appears free in a term `t`, and if
--  we know `t` is well typed in context `Γ`, then it must be the case that
--  `Γ` assigns a type to `x`.
-- 다음으로, 변수 `x`이 항 `t`에 자유롭게 등장하고 `t`의 타입이 문맥 `Γ`에서 올바르면 `Γ`가 반드시
-- `x`에 어떤 타입을 부여함을 보인다.
--
--  *Proof*: We show, by induction on the proof that `x` appears free in
--  `t`, that, for all contexts `Γ`, if `t` is well typed under `Γ`, then
--  `Γ` assigns some type to `x`.
-- 증명: `x`가 `t`에 자유롭게 등장한다는 증명에 대한 귀납법을 사용한다. 임의의 문맥 `Γ`에서 `t`에
-- 타입을 부여할 수 있다면 `Γ`가 `x`에 어떤 타입을 부여한다는 것을 보인다.
--  - If the last rule used is `AppearsFreeIn.var`, then `t = x`, and from
--    the assumption that `t` is well typed under `Γ` we have immediately
--    that `Γ` assigns a type to `x`.
-- - 마지막 규칙이 `AppearsFreeIn.var`이면 `t = x`이다. `t`에 문맥 `Γ`에서 타입을 부여할 수 있다고
-- 가정했으므로 `Γ`이 `x`에 타입을 부여한다는 결론을 바로 얻는다.
--  - If the last rule used is `AppearsFreeIn.app1`, then `t = t₁ t₂` and
--    `x` appears free in `t₁`. Since `t` is well typed under `Γ`, we can
--    see from the typing rules that `t₁` must also be, and the IH then
--    tells us that `Γ` assigns `x` a type.
-- - 마지막 규칙이 `AppearsFreeIn.app1`이면 `t = t₁ t₂`이고 `x`가 `t₁`에 자유롭게 등장한다. `t`의
-- 타입이 `Γ`에서 올바르므로 타입 규칙에 의해 `t₁`도 그렇다. 귀납 가설을 적용하면 `Γ`가 `x`에
-- 타입을 부여함을 알 수 있다.
--  - Almost all the other cases are similar: `x` appears free in a subterm
--    of `t`, and since `t` is well typed under `Γ`, we know the subterm of
--    `t` in which `x` appears is well typed under `Γ` as well, and the IH
--    gives us exactly the conclusion we want.
-- - 나머지 경우는 거의 비슷하다. `x`은 `t`의 부분항에 자유롭게 등장한다. `t`이 `Γ`에서 타입이
-- 올바르므로 `x`이 등장하는 부분항도 `Γ`에서 타입이 올바르다. 이제 귀납 가설이 원하는 결론을 준다.
--  - The only remaining case is `AppearsFreeIn.abs`. In this case
--    `t = λy:τ₁. t₁` and `x` appears free in `t₁`, and we also know that
--    `x` is different from `y`. The difference from the previous cases is
--    that, whereas `t` is well typed under `Γ`, its body `t₁` is well
--    typed under `y ↦ τ₁ ; Γ`, so the IH allows us to conclude that `x` is
--    assigned some type by the extended context `y ↦ τ₁ ; Γ`. To conclude
--    that `Γ` assigns a type to `x`, we appeal to lemma
--    `PartialMap.update_neq`, noting that `x` and `y` are different
--    variables.
-- - 남은 경우는 `AppearsFreeIn.abs`이다. 여기서는 `t = λy:τ₁. t₁`이고 `x`가 `t₁`에 자유롭게
-- 등장하며 `x`와 `y`가 서로 다르다. 앞의 경우들과 달리 `t`의 타입은 `Γ`에서 올바르지만 본문 `t₁`의
-- 타입은 확장된 문맥 `y ↦ τ₁ ; Γ`에서 올바르다. 따라서 귀납 가설은 `y ↦ τ₁ ; Γ`이 `x`에 어떤
-- 타입을 부여한다는 것까지만 알려 준다. `x`와 `y`가 서로 다른 변수이므로 `PartialMap.update_neq`을
-- 적용하면 `Γ`도 `x`에 타입을 부여한다고 결론지을 수 있다.

--  ### Exercise (2 stars): free_in_context ⭐⭐
-- ### 연습문제(별 2개): free_in_context ⭐⭐

--  Complete the following proof.
-- 다음 증명을 완성하라.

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

--  (End of exercise)
-- (연습문제 끝)

--  From the `free_in_context` lemma, it immediately follows that any term
--  `t` that is well typed in the empty context is closed (it has no free
--  variables).
-- `free_in_context` 보조정리에서, 빈 문맥에서 타입이 올바른 항 `t`은 닫혀 있다는 사실이 바로
-- 따라온다. 즉 자유 변수가 없다.

--  ### Exercise (2 stars): typable_empty_closed (Optional) ⭐⭐
-- ### 연습문제(별 2개): typable_empty_closed (선택) ⭐⭐

theorem typable_empty_closed (t : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) : t.Closed := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Finally, we establish *context invariance*. It is useful in cases when
--  we have a proof of some typing relation `Γ ⊢ t ⦂ τ`, and we need to
--  replace `Γ` by a different context `Γ'`. When is it safe to do this?
--  Intuitively, it must at least be the case that `Γ'` assigns the same
--  types as `Γ` to all the variables that appear free in `t`. In fact,
--  this is the only condition that is needed.
-- 마지막으로 문맥 불변성을 보인다. 이는 타입 판단 `Γ ⊢ t ⦂ τ`의 증명에서 문맥 `Γ`을 다른 문맥 `Γ'`로
-- 바꾸고 싶을 때 유용하다. 언제 바꿔도 될까? 적어도 `t`의 모든 자유 변수에 대해 `Γ'`가 `Γ`과 같은
-- 타입을 부여해야 할 것이다. 사실 이 조건 하나면 충분하다.
--
--  *Proof*: By induction on the derivation of `Γ ⊢ t ⦂ τ`.
-- 증명: `Γ ⊢ t ⦂ τ`의 유도에 대한 귀납법을 쓴다.
--  - If the last rule in the derivation was `HasType.var`, then `t = x`
--    and `Γ x = τ`. By assumption, `Γ' x = τ` as well, and hence
--    `Γ' ⊢ t ⦂ τ` by `HasType.var`.
-- - 마지막 규칙이 `HasType.var`이면 `t = x`이고 `Γ x = τ`다. 가정에 의해 `Γ' x = τ`도 성립하므로
-- `HasType.var`에 따라 `Γ' ⊢ t ⦂ τ`를 얻는다.
--
--  - If the last rule was `HasType.abs`, then `t = λy:τ₂. t₁`, with
--    `τ = τ₂ → τ₁` and `y ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁`. The induction hypothesis
--    states that for any context `Γ''`, if `y ↦ τ₂ ; Γ` and `Γ''` assign
--    the same types to all the free variables in `t₁`, then `t₁` has type
--    `τ₁` under `Γ''`. Let `Γ'` be a context which agrees with `Γ` on the
--    free variables in `t`; we must show `Γ' ⊢ λy:τ₂. t₁ ⦂ τ₂ → τ₁`.
-- - 마지막 규칙이 `HasType.abs`이면 `t = λy:τ₂. t₁`이며 `τ = τ₂ → τ₁`와 `y ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁`이
-- 성립한다. 귀납 가설에 따르면 임의의 문맥 `Γ''`가 `t₁`의 모든 자유 변수에 `y ↦ τ₂ ; Γ`와 같은
-- 타입을 부여하면, `Γ''`에서 `t₁`의 타입은 `τ₁`이다. 이제 `t`의 자유 변수에서 `Γ`와 일치하는 문맥
-- `Γ'`을 택하면 `Γ' ⊢ λy:τ₂. t₁ ⦂ τ₂ → τ₁`을 보여야 한다.
--
--    By `HasType.abs`, it suffices to show that `y ↦ τ₂ ; Γ' ⊢ t₁ ⦂ τ₁`.
--    By the IH (setting `Γ'' = y ↦ τ₂ ; Γ'`), it suffices to show that
--    `y ↦ τ₂ ; Γ` and `y ↦ τ₂ ; Γ'` agree on all the variables that appear
--    free in `t₁`.
-- `HasType.abs`에 따라 `y ↦ τ₂ ; Γ' ⊢ t₁ ⦂ τ₁`만 보이면 된다. 귀납 가설에서 `Γ'' = y ↦ τ₂ ; Γ'`로
-- 두면, `t₁`에 자유롭게 등장하는 모든 변수에 대해 `y ↦ τ₂ ; Γ`과 `y ↦ τ₂ ; Γ'`가 같은 타입을
-- 부여함을 보이는 것으로 충분하다.
--
--    Any variable occurring free in `t₁` must be either `y` or some other
--    variable. `y ↦ τ₂ ; Γ` and `y ↦ τ₂ ; Γ'` clearly agree on `y`.
--    Otherwise, note that any variable other than `y` that occurs free in
--    `t₁` also occurs free in `t = λy:τ₂. t₁`, and by assumption `Γ` and
--    `Γ'` agree on all such variables; hence so do `y ↦ τ₂ ; Γ` and
--    `y ↦ τ₂ ; Γ'`.
-- `t₁`에 자유롭게 등장하는 변수는 `y`이거나 다른 변수다. `y ↦ τ₂ ; Γ`와 `y ↦ τ₂ ; Γ'`은 `y`에 같은
-- 타입을 부여한다. `t₁`에 자유롭게 등장하는 `y` 이외의 변수는 `t = λy:τ₂. t₁`에도 자유롭게
-- 등장하므로, 가정에 의해 `Γ`와 `Γ'`에서 타입이 같다. 따라서 `y ↦ τ₂ ; Γ`와 `y ↦ τ₂ ; Γ'`에서도
-- 타입이 같다.
--
--  - If the last rule was `HasType.app`, then `t = t₁ t₂`, with
--    `Γ ⊢ t₁ ⦂ τ₂ → τ` and `Γ ⊢ t₂ ⦂ τ₂`. One induction hypothesis states
--    that for all contexts `Γ'`, if `Γ'` agrees with `Γ` on the free
--    variables in `t₁`, then `t₁` has type `τ₂ → τ` under `Γ'`; there is a
--    similar IH for `t₂`. We must show that `t₁ t₂` also has type `τ`
--    under `Γ'`, given the assumption that `Γ'` agrees with `Γ` on all the
--    free variables in `t₁ t₂`. By `HasType.app`, it suffices to show that
--    `t₁` and `t₂` each have the same type under `Γ'` as under `Γ`. But
--    all free variables in `t₁` are also free in `t₁ t₂`, and similarly
--    for `t₂`; hence the desired result follows from the induction
--    hypotheses.
-- - 마지막 규칙이 `HasType.app`이면 `t = t₁ t₂`이고 `Γ ⊢ t₁ ⦂ τ₂ → τ`와 `Γ ⊢ t₂ ⦂ τ₂`이 성립한다.
-- 한 귀납 가설에 따르면 모든 문맥 `Γ'`에 대해 `t₁`의 자유 변수에서 `Γ'`가 `Γ`와 일치하면 `Γ'`에서
-- `t₁`의 타입은 `τ₂ → τ`이다. `t₂`에 대해서도 비슷한 귀납 가설이 있다. 이제 `t₁ t₂`의 모든 자유
-- 변수에 대해 `Γ'`와 `Γ`가 일치한다고 할 때 `Γ'`에서도 `t₁ t₂`의 타입이 `τ`임을 보여야 한다.
-- `HasType.app`에 따라 `t₁`과 `t₂` 각각의 타입이 `Γ'`에서나 `Γ`에서나 같음을 보이면 된다. 두
-- 부분항의 자유 변수는 모두 `t₁ t₂`의 자유 변수이므로 귀납 가설에서 결론이 따라온다.

--  ### Exercise (3 stars): context_invariance (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): context_invariance (선택) ⭐⭐⭐

--  Complete the following proof.
-- 다음 증명을 완성하라.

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

--  (End of exercise)
-- (연습문제 끝)

--  The context invariance lemma can actually be used in place of the
--  weakening lemma to prove the crucial substitution lemma stated earlier.
-- 앞서 본 핵심 결과인 치환 보조정리는 약화 보조정리 대신 문맥 불변성 보조정리를 써서 증명할 수도
-- 있다.

--  ## Additional Exercises
-- ## 추가 연습문제

--  ### Exercise (1 star): progress_preservation_statement (Optional, Manually graded) ⭐
-- ### 연습문제(별 1개): progress_preservation_statement (선택, 수동 채점) ⭐

--  (Officially optional, but strongly recommended!) Without peeking at
--  their statements above, write down the progress and preservation
--  theorems for the simply typed lambda-calculus (as Lean theorems). You
--  can write `sorry` for the proofs.
-- 선택 문제지만 꼭 풀어 보기를 권한다. 위에 나온 정리문을 보지 말고 단순 타입 람다 계산의 진행성
-- 정리와 보존 정리를 Lean 정리로 작성하라. 증명 자리에는 `sorry`을 써도 된다.

--  theorem progress_statement :
--      FILL IN HERE := by
--    apply progress
--
--  theorem preservation_statement :
--      FILL IN HERE := by
--    apply preservation

--  ### Exercise (2 stars): stlc_variation1 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation1 (수동 채점) ⭐⭐

--  Suppose we add a new term `zap` with the following reduction rule
-- 새 항 `zap`과 다음 축약 규칙을 추가한다고 하자.
--
--      -------  (zap)
--      t ⟶ zap
--
--  and the following typing rule:
-- 타입 규칙도 다음과 같이 추가한다.
--
--      -----------  (zap)
--      Γ ⊢ zap ⦂ τ
--
--  Which of the following properties of the STLC remain true in the
--  presence of these rules? For each property, write either "remains true"
--  or "becomes false." If a property becomes false, give a counterexample.
-- 이 규칙들을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각 성질에 ‘여전히 참’ 또는
-- ‘거짓이 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation2 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation2 (수동 채점) ⭐⭐

--  Suppose instead that we add a new term `foo` with the following
--  reduction rules:
-- 이번에는 새 항 `foo`과 다음 축약 규칙들을 추가한다고 하자.
--
--      ---------------   (foo1)
--      (λx:τ. x) ⟶ foo
--
--      ----------------  (foo2)
--            foo ⟶ true
--
--  Which of the following properties of the STLC remain true in the
--  presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation3 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation3 (수동 채점) ⭐⭐

--  Suppose instead that we remove the rule `Step.app1` from the `Step`
--  relation. Which of the following properties of the STLC remain true in
--  the presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이번에는 `Step` 관계에서 `Step.app1` 규칙을 제거한다고 하자. STLC의 다음 성질 중 어떤 것이 계속
-- 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation4 (Optional) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation4 (선택) ⭐⭐

--  Suppose instead that we add the following new rule to the reduction
--  relation:
-- 이번에는 축약 관계에 다음 규칙을 추가한다고 하자.
--
--      --------------------------------  (funnyIfTrue)
--      (if true then t₁ else t₂) ⟶ true
--
--  Which of the following properties of the STLC remain true in the
--  presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation5 (Optional) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation5 (선택) ⭐⭐

--  Suppose instead that we add the following new rule to the typing
--  relation:
-- 이번에는 타입 관계에 다음 규칙을 추가한다고 하자.
--
--      Γ ⊢ t₁ ⦂ Bool → Bool → Bool
--             Γ ⊢ t₂ ⦂ Bool
--      ---------------------------  (funnyApp)
--           Γ ⊢ t₁ t₂ ⦂ Bool
--
--  Which of the following properties of the STLC remain true in the
--  presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation6 (Optional) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation6 (선택) ⭐⭐

--  Suppose instead that we add the following new rule to the typing
--  relation:
-- 이번에는 타입 관계에 다음 규칙을 추가한다고 하자.
--
--       Γ ⊢ t₁ ⦂ Bool
--       Γ ⊢ t₂ ⦂ Bool
--      ----------------  (funnyApp')
--      Γ ⊢ t₁ t₂ ⦂ Bool
--
--  Which of the following properties of the STLC remain true in the
--  presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): stlc_variation7 (Optional) ⭐⭐
-- ### 연습문제(별 2개): stlc_variation7 (선택) ⭐⭐

--  Suppose we add the following new rule to the typing relation of the
--  STLC:
-- STLC의 타입 관계에 다음 새 규칙을 추가한다고 하자.
--
--      ---------------------  (funnyAbs)
--      ∅ ⊢ λx:Bool. t ⦂ Bool
--
--  Which of the following properties of the STLC remain true in the
--  presence of this rule? For each one, write either "remains true" or
--  else "becomes false." If a property becomes false, give a
--  counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
--  - Determinism of `Step`
-- - `Step`의 결정성
--
--  - Progress
-- 진행성
--
--  - Preservation
-- 타입 보존

--  (End of exercise)
-- (연습문제 끝)

end Stlc

--  ### Exercise: STLC with Arithmetic
-- ### 연습문제: 산술 연산이 있는 STLC

--  To see how the STLC might function as the core of a real programming
--  language, let's extend it with a concrete base type of numbers and some
--  constants and primitive operators.
-- STLC가 실제 프로그래밍 언어의 핵심이 될 수 있는지 알아보기 위해, 수를 나타내는 기초 타입과 상수,
-- 기본 연산자를 추가해 보자.
--
--  The arithmetic we are adding is the arithmetic of the Slang chapter —
--  numeric constants and multiplication — together with the successor,
--  predecessor, and zero-test operations of the Types chapter. What is new
--  is the setting: those operations now live in a language that also has
--  variables, abstraction, and application, so an arithmetic computation
--  can be packaged up as a function and passed around as a value.
-- 추가할 산술 연산은 Slang 장의 숫자 상수와 곱셈, Types 장의 후속자, 선행자, 0 검사다. 달라진 점은
-- 이 연산들이 이제 변수와 람다 추상, 함수 적용도 갖춘 언어 안에 있다는 것이다. 따라서 산술 계산을
-- 함수로 묶어 값처럼 주고받을 수 있다.

namespace StlcArith

open scoped MyGetElem

--  To types, we add a base type of natural numbers (and remove booleans,
--  for brevity).
-- 타입에는 자연수 기초 타입을 더한다. 구성을 간단히 하려고 불리언 타입은 뺀다.

inductive Ty where
  | arrow (τ₁ τ₂ : Ty)
  | nat

--  To terms, we add natural number constants, along with successor,
--  predecessor, multiplication, and zero-testing.
-- 항에는 자연수 상수, 후속자, 선행자, 곱셈, 0 검사를 더한다.

inductive Tm where
  | var (x : String)
  | app (t₁ t₂ : Tm)
  | abs (x : String) (τ : Ty) (t : Tm)
  | const (n : Nat)
  | succ (t : Tm)
  | pred (t : Tm)
  | mult (t₁ t₂ : Tm)
  | ite0 (c t e : Tm)

--  `StlcArith` is a **different** language from the STLC of this chapter,
--  not an extension of it, so it needs its own interpretation of the
--  shared concrete syntax. Terms and types still use `<{ ... }>` and the
--  same identifier convention as Stlc: capital Latin identifiers are
--  object-language (`StlcArith`) names; lowercase and Greek identifiers
--  refer directly to in-scope Lean variables; arbitrary Lean expressions
--  require `~` antiquotation; and object-language identifiers cannot
--  contain dots.
-- `StlcArith`은 이 장의 STLC를 그대로 확장한 언어와는 구성이 다르므로 겉으로 같은 표기도 별도로
-- 해석해야 한다. 항과 타입은 여전히 `<{ ... }>`를 쓰고 Stlc의 식별자 규약을 따른다. 라틴 대문자
-- 식별자는 대상 언어 `StlcArith`의 이름이고, 소문자와 그리스 문자 식별자는 현재 범위에 있는 Lean
-- 변수를 직접 가리킨다. 임의의 Lean 식을 넣으려면 `~` 역인용을 쓰며 대상 언어의 식별자에는
-- 마침표를 넣을 수 없다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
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

  -- defined later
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
--  END DETAILS
-- 세부 설명 끝

--  In this extended exercise, your job is to finish formalizing the
--  definition and properties of the STLC extended with arithmetic.
--  Specifically:
-- 이 종합 연습문제에서는 산술 연산을 갖춘 STLC의 정의와 성질을 다음 순서로 형식화한다.
--
--  Fill in the core definitions for `StlcArith`, by starting with the
--  rules and terms which are the same as the STLC. Then prove the key
--  lemmas and theorems we provide. You will need to define and prove
--  helper lemmas, as before.
-- STLC와 같은 규칙과 항에서 시작해 `StlcArith`의 핵심 정의를 채워라. 이어서 주어진 주요 보조정리와
-- 정리를 증명하라. 앞에서처럼 필요한 보조정리를 직접 정의하고 증명해야 한다.
--
--  Make sure Lean accepts the whole file before submitting.
-- 제출하기 전에 Lean이 파일 전체를 받아들이는지 확인하라.

--  ### Exercise (5 stars): StlcArith.subst ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): StlcArith.subst ⭐⭐⭐⭐⭐

--  Substitution is defined exactly as it was for the STLC, with one clause
--  per new constructor.
-- 치환은 STLC에서와 똑같이 정의하되, 새 생성자마다 경우를 하나씩 추가한다.

def subst (x : String) (s : Tm) (t : Tm) : Tm := sorry

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst
--  END DETAILS
-- 세부 설명 끝

--  You will also want one `@[simp]` simplification lemma per constructor,
--  saying how your `subst` behaves on that constructor, in the style of
--  the Stlc chapter — the substitution lemma below is proved by rewriting
--  with them rather than by unfolding the definition. Two of the
--  constructors need two lemmas apiece, since substitution treats a bound
--  name differently depending on whether it is the name being substituted
--  for.
-- Stlc 장에서처럼 생성자마다 `subst`의 동작을 나타내는 `@[simp]` 단순화 보조정리도 작성해 두는
-- 것이 좋다. 아래 치환 보조정리는 정의를 펼치지 않고 이 등식들로 고쳐 써서 증명한다. 두 생성자에는
-- 보조정리가 두 개씩 필요하다. 바인딩하는 이름이 치환 대상과 같은지에 따라 동작이 다르기 때문이다.

section
variable (x y : String) (s t t₁ t₂ t₃ : Tm) (τ : Ty) (n : Nat)
--  FILL IN HERE
end

--  Next, the values.
-- 다음은 값의 정의다.

inductive Tm.IsValue : Tm → Prop where
--  FILL IN HERE

--  Now the reduction relation.
-- 이제 축약 관계를 정의한다.

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
--  FILL IN HERE
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

--  An example:
-- 다음 예를 보자.

--  FILL IN HERE

theorem Nat_step_example :
    ∃ t, <{ (λ X : Nat . λ Y : Nat . X * Y) 3 2 }> ⟶* t := by
  sorry

--  A typing context is a partial map from variables to types, exactly as
--  before.
-- 타입 문맥은 앞에서처럼 변수에서 타입으로 가는 부분 맵이다.

abbrev Context := PartialMap String Ty

--  Now the typing relation.
-- 이제 타입 관계를 정의한다.

inductive HasType : Context → Tm → Ty → Prop where
--  FILL IN HERE

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType
--  END DETAILS
-- 세부 설명 끝

--  An example:
-- 다음 예를 보자.

theorem Nat_typing_example :
    <{ ∅ ⊢ (λ X : Nat . λ Y : Nat . X * Y) 3 2 ⦂ Nat }> := by
  sorry

--  #### The Technical Theorems
-- #### 증명에 필요한 정리

--  The next lemmas are proved *exactly* as before.
-- 다음 보조정리들의 증명은 앞에서와 정확히 같다.

--  ### Exercise (4 stars): StlcArith.weakening ⭐⭐⭐⭐
-- ### 연습문제(별 4개): StlcArith.weakening ⭐⭐⭐⭐

theorem weakening (Γ Γ' : Context) (t : Tm) (τ : Ty)
    (hi : Γ ⊆ Γ') (hτ : <{ Γ ⊢ t ⦂ τ }>) : <{ Γ' ⊢ t ⦂ τ }> := by
  sorry

--  The two helper lemmas that weakening is for are also proved just as
--  they were for the STLC.
-- 약화가 필요한 두 보조정리 역시 STLC에서와 같은 방법으로 증명한다.

--  FILL IN HERE

--  #### Preservation
-- ## 보존성

--  ### Exercise (4 stars): StlcArith.preservation ⭐⭐⭐⭐
-- ### 연습문제(별 4개): StlcArith.preservation ⭐⭐⭐⭐

--  *Hint*: you will need to define and prove the same helper lemmas we
--  used before.
-- 힌트: 앞에서 사용했던 것과 같은 보조정리를 정의하고 증명해야 한다.

theorem preservation (t t' : Tm) (τ : Ty)
    (hτ : <{ ∅ ⊢ t ⦂ τ }>) (hs : t ⟶ t') : <{ ∅ ⊢ t' ⦂ τ }> := by
  sorry

--  #### Progress
-- ## 진행성

--  ### Exercise (4 stars): StlcArith.progress ⭐⭐⭐⭐
-- ### 연습문제(별 4개): StlcArith.progress ⭐⭐⭐⭐

theorem progress (t : Tm) (τ : Ty) (hτ : <{ ∅ ⊢ t ⦂ τ }>) :
    t.IsValue ∨ ∃ t', t ⟶ t' := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end StlcArith

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (StlcProp.v)
-- (** * StlcProp: Properties of STLC *)
-- # StlcProp: 단순 타입 람다 계산의 성질
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From PLF Require Import Maps.
-- From PLF Require Import Types.
-- From PLF Require Import Stlc.
-- From PLF Require Import Smallstep.
-- Set Default Goal Selector "!".
-- Module STLCProp.
-- Import STLC.
-- 
-- (** In this chapter, we develop the fundamental theory of the Simply
--     Typed Lambda Calculus -- in particular, the type safety
-- 이 장에서는 단순 타입 람다 계산의 기본 이론을 살펴보고, 특히 타입 안전성을 다룬다.
--     theorem. *)
-- 
-- (* ################################################################# *)
-- (** * Canonical Forms *)
-- ## 정준형
-- 
-- (** As we saw for the very simple language in the [Types]
--     chapter, the first step in establishing basic properties of
--     reduction and types is to identify the possible _canonical
--     forms_ (i.e., well-typed values) belonging to each type.  For
--     [Bool], these are again the boolean values [true] and [false]; for
--     arrow types, they are lambda-abstractions. *)
-- [Types] 장의 간단한 언어에서 보았듯이, 축약과 타입의 기본 성질을 증명하려면 각 타입에서 가능한
-- 정준형, 즉 타입이 올바른 값의 형태부터 파악해야 한다. [Bool] 타입의 값은 [true]와 [false]이며,
-- 함수 타입의 값은 람다 추상이다.
-- 
-- (** Formally, we will need these lemmas only for terms that are not
--     only well typed but _closed_ -- i.e., well typed in the empty
--     context. *)
-- 실제 증명에서는 타입이 올바르면서 닫혀 있는 항에 대해서만 이 보조정리들이 필요하다. 즉 빈
-- 문맥에서 타입을 부여할 수 있는 항만 다룬다.
-- 
-- Lemma canonical_forms_bool : forall t,
--   <{ empty |-- t \in Bool }> ->
--   value t ->
--   (t = <{true}>) \/ (t = <{false}>).
-- Proof.
--   intros t HT HVal.
--   destruct HVal; auto.
--   inversion HT.
-- Qed.
-- 
-- Lemma canonical_forms_fun : forall t T1 T2,
--   <{ empty |-- t \in T1 -> T2 }> ->
--   value t ->
--   exists x u, t = <{\x:T1, u}>.
-- Proof.
--   intros t T1 T2 HT HVal.
--   destruct HVal as [x ? t1| |] ; inversion HT; subst.
--   exists x, t1. reflexivity.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Progress *)
-- ## 진행성
-- 
-- (** The _progress_ theorem tells us that closed, well-typed
--     terms are not stuck: either a well-typed term is a value, or it
--     can take a reduction step.  The proof is a relatively
--     straightforward extension of the progress proof we saw in the
--     [Types] chapter.  We give the proof in English first, then
--     the formal version. *)
-- 진행성 정리는 타입이 올바른 닫힌 항이 중간에 막히지 않는다는 뜻이다. 그런 항은 값이거나 한 단계
-- 축약할 수 있다. [Types] 장의 진행성 증명을 자연스럽게 확장해 증명할 수 있다. 먼저 말로 설명한 뒤
-- 형식 증명을 살펴본다.
-- 
-- Theorem progress : forall t T,
--   <{ empty |-- t \in T }> ->
--   value t \/ exists t', t --> t'.
-- 
-- (** _Proof_: By induction on the derivation of [|-- t \in T].
-- 증명은 [|-- t \in T]의 유도에 대한 귀납법으로 진행한다.
-- 
--     - The last rule of the derivation cannot be [T_Var], since a
--       variable is never well typed in an empty context.
-- - 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 유도의 마지막 규칙은 [T_Var]일 수 없다.
-- 
--     - The [T_True], [T_False], and [T_Abs] cases are trivial, since in
--       each of these cases we can see by inspecting the rule that [t]
--       is a value.
-- - [T_True], [T_False], [T_Abs]의 경우에는 각 규칙만 보아도 [t]가 값임을 알 수 있다.
-- 
--     - If the last rule of the derivation is [T_App], then [t] has the
--       form [t1 t2] for some [t1] and [t2], where [|-- t1 \in T2 -> T]
--       and [|-- t2 \in T2] for some type [T2].  The induction hypothesis
--       for the first subderivation says that either [t1] is a value or
--       else it can take a reduction step.
-- - 유도의 마지막 규칙이 [T_App]이면 [t]은 어떤 [t1]와 [t2]에 대해 [t1 t2] 꼴이다. 어떤 타입 [T2]에
-- 대해 [|-- t1 \in T2 -> T]와 [|-- t2 \in T2]이 성립한다. 첫 번째 부분 유도에 대한 귀납 가설에
-- 따르면 [t1]은 값이거나 한 단계 축약할 수 있다.
-- 
--         - If [t1] is a value, then consider [t2], which by the
--           induction hypothesis for the second subderivation must also
--           either be a value or take a step.
-- - [t1]이 값이면 [t2]을 살펴본다. 두 번째 부분 유도의 귀납 가설에 따라 [t2]도 값이거나 한 단계
-- 축약할 수 있다.
-- 
--             - Suppose [t2] is a value.  Since [t1] is a value with an
--               arrow type, it must be a lambda abstraction; hence [t1
--               t2] can take a step by [ST_AppAbs].
-- - [t2]이 값이라고 하자. [t1]은 함수 타입의 값이므로 람다 추상이어야 한다. 따라서 [t1 t2]는
-- [ST_AppAbs]에 따라 한 단계 축약한다.
-- 
--             - Otherwise, [t2] can take a step, and hence so can [t1
--               t2] by [ST_App2].
-- - 그렇지 않으면 [t2]이 한 단계 축약할 수 있으므로 [t1 t2]도 [ST_App2]에 따라 한 단계 축약할 수
-- 있다.
-- 
--         - If [t1] can take a step, then so can [t1 t2] by [ST_App1].
-- - [t1]이 한 단계 축약할 수 있다면 [t1 t2]도 [ST_App1]에 따라 한 단계 축약할 수 있다.
-- 
--     - If the last rule of the derivation is [T_If], then [t = if
--       t1 then t2 else t3], where [t1] has type [Bool].  The first IH
--       says that [t1] either is a value or takes a step.
-- - 마지막 규칙이 [T_If]이면 [t = if t1 then t2 else t3]이고, [t1]의 타입은 [Bool]이다. 첫 번째
-- 귀납 가설에 따르면 [t1]는 값이거나 한 단계 축약한다.
-- 
--         - If [t1] is a value, then since it has type [Bool] it must be
--           either [true] or [false].  If it is [true], then [t] steps to
--           [t2]; otherwise it steps to [t3].
-- - [t1]이 값이면 타입이 [Bool]이므로 [true]나 [false] 중 하나다. [true]이면 [t]가 [t2]로, 그렇지
-- 않으면 [t3]으로 축약한다.
-- 
--         - Otherwise, [t1] takes a step, and therefore so does [t] (by
--           [ST_If]). *)
-- - 그렇지 않으면 [t1]이 한 단계 축약하고, [ST_If]에 따라 [t]도 한 단계 축약한다.
-- Proof with eauto.
--   intros t T Ht.
--   remember empty as Gamma.
--   induction Ht; subst Gamma; auto.
--   (* auto solves all three cases in which t is a value *)
-- t가 값인 세 경우는 모두 auto로 푼다.
--   - (* T_Var *)
--     (* contradictory: variables cannot be typed in an
--        empty context *)
-- 빈 문맥에서는 변수에 타입을 부여할 수 없으므로 모순이다.
--     discriminate H.
-- 
--   - (* T_App *)
--     (* [t] = [t1 t2].  Proceed by cases on whether [t1] is a
--        value or steps... *)
-- 값이거나 한 걸음 평가될 수 있다.
--     right. destruct IHHt1...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2...
--       * (* t2 is also a value *)
-- t2도 값이다.
--         eapply canonical_forms_fun in Ht1; [|assumption].
--         destruct Ht1 as [x [t0 H1]]. subst.
--         exists (<{ [x:=t2]t0 }>)...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct H0 as [t2' Hstp]. exists (<{t1 t2'}>)...
-- 
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp]. exists (<{t1' t2}>)...
-- 
--   - (* T_If *)
--     right. destruct IHHt1...
-- 
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct (canonical_forms_bool t1); subst; eauto.
-- 
--     + (* t1 also steps *)
-- t1도 한 걸음 평가된다.
--       destruct H as [t1' Hstp]. exists <{if t1' then t2 else t3}>...
-- Qed.
-- 
-- (** **** Exercise: 3 stars, advanced (progress_from_term_ind)
-- **** 연습문제: 별 3개, 고급 (progress_from_term_ind)
-- 
--     Show that progress can also be proved by induction on terms
--     instead of induction on typing derivations. *)
-- 타입 유도에 대한 귀납법 대신 항에 대한 귀납법으로도 진행성을 증명할 수 있음을 보여라.
-- 
-- Theorem progress' : forall t T,
--      <{ empty |-- t \in T }> ->
--      value t \/ exists t', t --> t'.
-- Proof.
--   intros t.
--   induction t; intros T Ht; auto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Preservation *)
-- ## 보존성
-- 
-- (** The other half of the type soundness property is the
--     preservation of types during reduction.  For this part, we'll need
--     to develop some technical machinery for reasoning about variables
--     and substitution.  Working from top to bottom (from the high-level
--     property we are actually interested in to the lowest-level
--     technical lemmas that are needed by various cases of the more
--     interesting proofs), the story goes like this:
-- 타입 건전성의 나머지 절반은 축약해도 타입이 보존된다는 성질이다. 이를 증명하려면 변수와 치환을
-- 다루는 보조정리가 필요하다. 최종 목표에서 출발해 각 경우의 증명에 필요한 보조정리까지 거슬러
-- 올라가 보자.
-- 
--       - The _preservation theorem_ is proved by induction on a typing
--         derivation and case analysis on the step relation,
--         pretty much as we did in the [Types] chapter.
--         The one case that is significantly different is the one for
--         the [ST_AppAbs] rule, whose definition uses the substitution
--         operation.  To see that this step preserves typing, we need to
--         know that the substitution itself does.  So we prove a...
-- - 보존 정리는 [Types] 장에서처럼 타입 유도에 대한 귀납법을 적용하고 한 단계 축약에 쓰인 규칙에
-- 따라 경우를 나누어 증명한다. 다른 점은 [ST_AppAbs] 규칙이 정의에서 치환을 사용한다는 것이다. 이
-- 규칙이 타입을 보존함을 보이려면 치환 자체가 타입을 보존한다는 사실이 필요하다.
-- 
--       - _substitution lemma_, stating that substituting a (closed,
--         well-typed) term [s] for a variable [x] in a term [t]
--         preserves the type of [t].  The proof goes by induction on the
--         form of [t] and requires looking at all the different cases in
--         the definition of substitition.  This time, for the variables
--         case, we discover that we need to deduce from the fact that a
--         term [s] has type S in the empty context the fact that [s] has
--         type S in every context. For this we prove a...
-- - 치환 보조정리는 항 [t]의 변수 [x]을 타입이 올바른 닫힌 항 [s]으로 치환해도 [t]의 타입이
-- 그대로임을 말한다. [t]의 구조에 대한 귀납법을 사용해 치환 정의의 모든 경우를 살펴본다. 변수의
-- 경우에는 빈 문맥에서 [s]의 타입이 S임을 알 때 모든 문맥에서 [s]의 타입이 S임을 도출해야 한다.
-- 이를 위해 다음 보조정리를 증명한다.
-- 
--       - _weakening_ lemma, showing that typing is preserved under
--         "extensions" to the context [Gamma].
-- - 약화 보조정리. 문맥 [Gamma]를 확장해도 타입 판단이 보존된다는 정리다.
-- 
--    To make Rocq happy, though, we need to formalize the story in the
--    opposite order, starting with weakening... *)
-- 다만 Rocq에서 형식화할 때는 필요한 보조정리부터 정의해야 하므로 약화에서 시작해 반대 순서로
-- 진행한다.
-- 
-- (* ================================================================= *)
-- (** ** The Weakening Lemma *)
-- ### 약화 보조정리
-- 
-- (** First, we show that typing is preserved under "extensions" to the
--     context [Gamma].  (Recall the definition of "includedin" from
--     Maps.v.) *)
-- 우선 문맥 [Gamma]를 확장해도 타입 판단이 보존된다는 것을 보인다. Maps.v에서 정의한 includedin을
-- 떠올려 보자.
-- 
-- Lemma weakening : forall Gamma Gamma' t T,
--      includedin Gamma Gamma' ->
--      <{ Gamma  |-- t \in T }>  ->
--      <{ Gamma' |-- t \in T }>.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
-- 
-- (** The following simple corollary is what we actually need below. *)
-- 아래에서 실제로 필요한 것은 이 정리에서 바로 따라오는 다음 결과다.
-- 
-- Lemma weakening_empty : forall Gamma t T,
--      <{ empty |-- t \in T }> ->
--      <{ Gamma |-- t \in T }>.
-- Proof.
--   intros Gamma t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** The Substitution Lemma *)
-- ### 치환 보조정리
-- 
-- (** Now we come to the conceptual heart of the proof that reduction
--     preserves types -- namely, the observation that _substitution_
--     preserves types. *)
-- 이제 축약이 타입을 보존한다는 증명의 핵심, 즉 치환이 타입을 보존한다는 성질을 살펴보자.
-- 
-- (** Formally, the so-called _substitution lemma_ says this:
--     Suppose we have a term [t] with a free variable [x], and suppose
--     we've assigned a type [T] to [t] under the assumption that [x] has
--     some type [U].  Also, suppose that we have some other term [v] and
--     that we've shown that [v] has type [U].  Then, since [v] satisfies
--     the assumption we made about [x] when typing [t], we can
--     substitute [v] for each of the occurrences of [x] in [t] and
--     obtain a new term that still has type [T]. *)
-- 치환 보조정리의 내용은 이렇다. 항 [t]에 자유 변수 [x]이 있고, [x]의 타입을 [U]으로 가정하면 [t]의
-- 타입이 [T]라고 하자. 또 다른 항 [v]의 타입이 [U]임을 이미 보였다고 하자. [v]는 [t]의 타입을
-- 확인할 때 [x]에 대해 세운 가정을 만족하므로, [t]에서 자유롭게 등장하는 [x]을 각각 [v]로 바꾸어도
-- 결과의 타입은 여전히 [T]다.
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--   <{ x |-> U ; Gamma |-- t \in T }> ->
--   <{ empty |-- v \in U }>  ->
--   <{ Gamma |-- [x:=v]t \in T }>.
-- 
-- (** The substitution lemma can be viewed as a kind of "commutation
--     property."  Intuitively, it says that substitution and typing can
--     be done in either order: we can either assign types to the terms
--     [t] and [v] separately (under suitable contexts) and then combine
--     them using substitution, or we can substitute first and then
--     assign a type to [ [x:=v] t ]; the result is the same either
--     way.
-- 치환 보조정리는 치환과 타입 부여의 순서를 바꾸어도 결과가 같다는 뜻으로 볼 수 있다. 적절한
-- 문맥에서 [t]과 [v]에 각각 타입을 부여하고 치환으로 결합해도 되고, 먼저 치환한 뒤 [ [x:=v] t ]에
-- 타입을 부여해도 된다.
-- 
--     _Proof_: We show, by induction on [t], that for all [T] and
--     [Gamma], if [x|->U; Gamma |-- t \in T] and [|-- v \in U], then
--     [Gamma |-- [x:=v]t \in T].
-- 증명: [t]에 대한 귀납법으로 모든 [T]과 [Gamma]에 대해 [x|->U; Gamma |-- t \in T]과 [|-- v \in U]이면
-- [Gamma |-- [x:=v]t \in T]임을 보인다.
-- 
--       - If [t] is a variable there are two cases to consider,
--         depending on whether [t] is [x] or some other variable.
-- - [t]이 변수인 경우에는 [t]이 [x]인지 다른 변수인지에 따라 나눈다.
-- 
--           - If [t = x], then from the fact that [x|->U; Gamma |-- x \in
--             T] we conclude that [U = T].  We must show that [[x:=v]x =
--             v] has type [T] under [Gamma], given the assumption that
--             [v] has type [U = T] under the empty context.  This
--             follows from the weakening lemma.
-- - [t = x]이면 [x|->U; Gamma |-- x \in T]로부터 [U = T]를 얻는다. 빈 문맥에서 [v]의 타입은
-- [U = T]이므로, 이제 [Gamma]에서 [[x:=v]x = v]의 타입이 [T]임을 보이면 된다. 약화 보조정리를
-- 적용하면 된다.
-- 
--           - If [t] is some variable [y] that is not equal to [x], then
--             we need only note that [y] has the same type under [x|->U;
--             Gamma] as under [Gamma].
-- - [t]이 [x]와 다른 변수 [y]이면, 문맥 [x|->U; Gamma]과 [Gamma]에서 [y]의 타입이 같다는 점만
-- 확인하면 된다.
-- 
--       - If [t] is an abstraction [\y:S, t0], then [T = S->T1] and
--         the IH tells us, for all [Gamma'] and [T0], that if [x|->U;
--         Gamma' |-- t0 \in T0], then [Gamma' |-- [x:=v]t0 \in T0].
--         Moreover, by inspecting the typing rules we see it must be
--         the case that [y|->S; x|->U; Gamma |-- t0 \in T1].
-- - [t]이 람다 추상 [\y:S, t0]이면 [T = S->T1]다. 귀납 가설에 따르면 모든 [Gamma'], [T0]에 대해
-- [x|->U; Gamma' |-- t0 \in T0]이면 [Gamma' |-- [x:=v]t0 \in T0]이다. 타입 규칙을 살펴보면
-- [y|->S; x|->U; Gamma |-- t0 \in T1]도 성립해야 한다.
-- 
--         The substitution in the conclusion behaves differently
--         depending on whether [x] and [y] are the same variable.
-- 결론의 치환 결과는 [x]와 [y]이 같은 변수인지에 따라 달라진다.
-- 
--         First, suppose [x = y].  Then, by the definition of
--         substitution, [[x:=v]t = t], so we just need to show [Gamma |--
--         t \in T].  Using [T_Abs], we need to show that [y|->S; Gamma
--         |-- t0 \in T1]. But we know [y|->S; x|->U; Gamma |-- t0 \in T1],
--         and the claim follows since [x = y].
-- 먼저 [x = y]이라고 하자. 치환의 정의에 따라 [[x:=v]t = t]이므로 [Gamma |-- t \in T]만 보이면
-- 된다. [T_Abs] 규칙을 적용하려면 [y|->S; Gamma |-- t0 \in T1]를 보여야 한다. 이미
-- [y|->S; x|->U; Gamma |-- t0 \in T1]이고 [x = y]이므로 결론이 따라온다.
-- 
--         Second, suppose [x <> y]. Again, using [T_Abs],
--         we need to show that [y|->S; Gamma |-- [x:=v]t0 \in T1].
--         Since [x <> y], we have
--         [y|->S; x|->U; Gamma = x|->U; y|->S; Gamma]. So
--         we have [x|->U; y|->S; Gamma |-- t0 \in T1]. Then, the
--         the IH applies (taking [Gamma' = y|->S; Gamma]), giving us
--         [y|->S; Gamma |-- [x:=v]t0 \in T1], as required.
-- 이번에는 [x <> y]이라고 하자. 다시 [T_Abs]을 적용하면 [y|->S; Gamma |-- [x:=v]t0 \in T1]를
-- 보여야 한다. [x <> y]이므로 [y|->S; x|->U; Gamma = x|->U; y|->S; Gamma]이고, 따라서
-- [x|->U; y|->S; Gamma |-- t0 \in T1]다. [Gamma' = y|->S; Gamma]로 두고 귀납 가설을 적용하면
-- 원하는 [y|->S; Gamma |-- [x:=v]t0 \in T1]를 얻는다.
-- 
--       - If [t] is an application [t1 t2], the result follows
--         straightforwardly from the definition of substitution and the
-- - [t]이 함수 적용 [t1 t2]이면 치환의 정의와 귀납 가설로 결론이 바로 따라온다.
--         induction hypotheses.
-- 
--       - The remaining cases are similar to the application case. *)
-- - 나머지 경우도 함수 적용의 경우와 비슷하다.
-- 
-- Proof.
--   intros Gamma x U t v T Ht Hv.
--   generalize dependent Gamma. generalize dependent T.
--   induction t; intros T Gamma H;
--   (* in each case, we'll want to get at the derivation of H *)
-- 각 경우에 H를 어떻게 유도했는지 살펴본다.
--     inversion H; clear H; subst; simpl; eauto.
--   - (* var *)
-- 변수(var)
--     rename s into y. destruct (eqb_spec x y); subst.
--     + (* x=y *)
--       rewrite update_eq in H2.
--       injection H2 as H2; subst.
--       apply weakening_empty. assumption.
--     + (* x<>y *)
--       apply T_Var. rewrite update_neq in H2; auto.
--   - (* abs *)
-- 추상화(abs)
--     rename s into y, t into S.
--     destruct (eqb_spec x y); subst; apply T_Abs.
--     + (* x=y *)
--       rewrite update_shadow in H5. assumption.
--     + (* x<>y *)
--       apply IHt.
--       rewrite update_permute; auto.
-- Qed.
-- 
-- (** One technical subtlety in the statement of the above lemma is that
--     we assume [v] has type [U] in the _empty_ context -- in other
--     words, we assume [v] is closed.  (Since we are using a simple
--     definition of substition that is not capture-avoiding, it doesn't
--     make sense to substitute non-closed terms into other terms.
--     Fortunately, closed terms are all we need!)
-- 위 보조정리에서 [v]이 타입 [U]을 갖는 문맥은 빈 문맥이다. 다시 말해 [v]은 닫힌 항이어야 한다.
-- 여기서 쓰는 단순한 치환은 변수 포획을 피하지 않으므로 닫혀 있지 않은 항을 다른 항에 대입하기에는
-- 적절하지 않다. 다행히 여기에는 닫힌 항만 필요하다.
--  *)
-- 
-- (** **** Exercise: 3 stars, advanced (substitution_preserves_typing_from_typing_ind)
-- **** 연습문제: 별 3개, 고급 (substitution_preserves_typing_from_typing_ind)
-- 
--     Show that substitution_preserves_typing can also be
--     proved by induction on typing derivations instead
--     of induction on terms. *)
-- 치환이 타입을 보존한다는 정리를 항에 대한 귀납법 대신 타입 유도에 대한 귀납법으로도 증명할 수
-- 있음을 보여라.
-- Lemma substitution_preserves_typing_from_typing_ind : forall Gamma x U t v T,
--   <{ x |-> U ; Gamma |-- t \in T }> ->
--   <{ empty |-- v \in U }>   ->
--   <{ Gamma |-- [x:=v]t \in T }>.
-- Proof.
--   intros Gamma x U t v T Ht Hv.
--   remember (x |-> U; Gamma) as Gamma'.
--   generalize dependent Gamma.
--   induction Ht; intros Gamma' G; simpl; eauto.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Main Theorem *)
-- ### 보존 정리
-- 
-- (** We now have the ingredients we need to prove preservation: if a
--     closed, well-typed term [t] has type [T] and takes a step to [t'],
--     then [t'] is also a closed term with type [T].  In other words,
--     the small-step reduction relation preserves types. *)
-- 이제 보존성을 증명할 준비가 됐다. 타입이 [T]인 닫힌 항 [t]이 한 단계 축약해 [t']가 되면 [t']도
-- 타입이 [T]인 닫힌 항이다. 즉 작은 단계 축약 관계는 타입을 보존한다.
-- 
-- Theorem preservation : forall t t' T,
--   <{ empty |-- t \in T }> ->
--   t --> t'  ->
--   <{ empty |-- t' \in T }>.
-- 
-- (** _Proof_: By induction on the derivation of [|-- t \in T].
-- 증명은 [|-- t \in T]의 유도에 대한 귀납법으로 진행한다.
-- 
--     - We can immediately rule out [T_Var], [T_Abs], [T_True], and
--       [T_False] as final rules in the derivation, since in each of these
--       cases [t] cannot take a step.
-- - 마지막 규칙이 [T_Var], [T_Abs], [T_True], [T_False]일 가능성은 바로 제외한다. 어느 경우에도
-- [t]가 한 단계 축약할 수 없기 때문이다.
-- 
--     - If the last rule in the derivation is [T_App], then [t = t1 t2],
--       and there are subderivations showing that [|-- t1 \in T2->T] and
--       [|-- t2 \in T2] plus two induction hypotheses: (1) [t1 --> t1']
--       implies [|-- t1' \in T2->T] and (2) [t2 --> t2'] implies [|-- t2'
--       \in T2].  There are now three subcases to consider, one for
--       each rule that could be used to show that [t1 t2] takes a step
--       to [t'].
-- - 마지막 규칙이 [T_App]이면 [t = t1 t2]이고 [|-- t1 \in T2->T]와 [|-- t2 \in T2]을 보이는 부분
-- 유도가 있다. 귀납 가설은 (1) [t1 --> t1']이면 [|-- t1' \in T2->T]이고, (2) [t2 --> t2']이면
-- [|-- t2' \in T2]이라는 것이다. [t1 t2]을 [t']로 축약할 때 사용한 규칙에 따라 세 경우로 나눈다.
-- 
--         - If [t1 t2] takes a step by [ST_App1], with [t1] stepping to
--           [t1'], then, by the first IH, [t1'] has the same type as
--           [t1] ([|-- t1' \in T2->T]), and hence by [T_App] [t1' t2] has
--           type [T].
-- - [t1]가 [t1']으로 축약하고 [t1 t2]이 [ST_App1]에 따라 축약했다면, 첫 번째 귀납 가설에 의해
-- [t1']의 타입은 [t1]와 같은 [|-- t1' \in T2->T]다. 따라서 [T_App]에 의해 [t1' t2]의 타입은 [T]이다.
-- 
--         - The [ST_App2] case is similar, using the second IH.
-- - [ST_App2]의 경우도 같다. 이번에는 두 번째 귀납 가설을 쓴다.
-- 
--         - If [t1 t2] takes a step by [ST_AppAbs], then [t1 =
--           \x:T0,t0] and [t1 t2] steps to [[x0:=t2]t0]; the desired
--           result now follows from the substitution lemma.
-- - [t1 t2]이 [ST_AppAbs]로 축약하면 [t1 = \x:T0,t0]이고, [t1 t2]은 [[x0:=t2]t0]으로 축약한다.
-- 치환 보조정리를 적용하면 결론을 얻는다.
-- 
--     - If the last rule in the derivation is [T_If], then [t = if
--       t1 then t2 else t3], with [|-- t1 \in Bool], [|-- t2 \in T1], and
--       [|-- t3 \in T1], and with three induction hypotheses: (1) [t1 -->
--       t1'] implies [|-- t1' \in Bool], (2) [t2 --> t2'] implies [|-- t2'
--       \in T1], and (3) [t3 --> t3'] implies [|-- t3' \in T1].
-- - 마지막 규칙이 [T_If]이면 [t = if t1 then t2 else t3]이고 [|-- t1 \in Bool], [|-- t2 \in T1],
-- [|-- t3 \in T1]가 성립한다. 세 귀납 가설은 (1) [t1 --> t1']이면 [|-- t1' \in Bool], (2)
-- [t2 --> t2']이면 [|-- t2' \in T1], (3) [t3 --> t3']이면 [|-- t3' \in T1]이라는 것이다.
-- 
--       There are again three subcases to consider, depending on how [t]
--       steps.
-- 이번에도 [t]을 축약한 규칙에 따라 세 경우로 나눈다.
-- 
--         - If [t] steps to [t2] or [t3] by [ST_IfTrue] or
--           [ST_IfFalse], the result is immediate, since [t2] and [t3]
--           have the same type as [t].
-- - [t]이 [ST_IfTrue]이나 [ST_IfFalse]로 [t2] 또는 [t3]가 되었다면, [t2]과 [t3]의 타입이 모두 [t]의
-- 타입과 같으므로 바로 결론을 얻는다.
-- 
--         - Otherwise, [t] steps by [ST_If], and the desired
--           conclusion follows directly from the first induction
--           hypothesis. *)
-- - 그 밖에는 [t]이 [ST_If]에 따라 축약한다. 이때는 첫 번째 귀납 가설에서 곧바로 결론이 따라온다.
-- 
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--        intros t' HE; subst;
--        try solve [inversion HE; subst; auto].
--   - (* T_App *)
--     inversion HE; subst...
--     (* Most of the cases are immediate by induction,
--        and [eauto] takes care of them *)
-- 대부분의 경우는 귀납 가설에서 곧바로 따라오므로 [eauto]가 처리한다.
--     + (* ST_AppAbs *)
--       apply substitution_preserves_typing with T2...
--       inversion HT1...
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (subject_expansion_stlc)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (subject_expansion_stlc)
-- 
--     An exercise in the [Types] chapter asked about the _subject
--     expansion_ property for the simple language of arithmetic and
--     boolean expressions.  This property did not hold for that language,
--     and it also fails for STLC.  That is, it is not always the case that,
--     if [t --> t'] and [empty |-- t' \in T], then [empty |-- t \in T].
--     Show this by giving a counter-example that does _not involve
--     conditionals_. *)
-- [Types] 장에서 산술식과 불리언 식으로 이루어진 간단한 언어에 대해 주제 확장(subject expansion)이
-- 성립하는지 살펴보았다. 그 성질은 STLC에서도 성립하지 않는다. 즉 [t --> t']이고
-- [empty |-- t' \in T]이더라도 항상 [empty |-- t \in T]인 것은 아니다. 조건문이 없는 반례로
-- 보여라.
-- 
-- (* FILL IN HERE *)
-- 
-- Theorem not_subject_expansion:
--   exists t t' T, t --> t' /\ <{ empty |-- t' \in T }> /\ ~ <{ empty |-- t \in T }>.
-- Proof.
--   (* Note: Write "exists <{ ... }>" to use STLC term notation and
-- 참고: STLC 항 표기를 쓰려면 "exists <{ ... }>"라고 작성하고,
--      exists <{{ ... }}> to use STCL type notation.
--    *)
--   (* FILL IN HERE *) Admitted.
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_subject_expansion_stlc : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Type Soundness *)
-- ## 타입 건전성
-- 
-- (** **** Exercise: 2 stars, standard, optional (type_soundness)
-- **** 연습문제: 별 2개, 표준, 선택 (type_soundness)
-- 
--     Put progress and preservation together and show that a well-typed
--     term can _never_ reach a stuck state.  *)
-- 진행성과 보존성을 결합해 타입이 올바른 항은 절대로 막힌 상태에 도달하지 않음을 보여라.
-- 
-- Definition stuck (t:tm) : Prop :=
--   (normal_form step) t /\ ~ value t.
-- 
-- Corollary type_soundness : forall t t' T,
--   <{ empty |-- t \in T }> ->
--   t -->* t' ->
--   ~(stuck t').
-- Proof.
--   intros t t' T Hhas_type Hmulti. unfold stuck.
--   intros [Hnf Hnot_val]. unfold normal_form in Hnf.
--   induction Hmulti.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Uniqueness of Types *)
-- ## 타입의 유일성
-- 
-- (** **** Exercise: 3 stars, standard (unique_types)
-- **** 연습문제: 별 3개, 표준 (unique_types)
-- 
--     Another nice property of the STLC is that types are unique: a
--     given term (in a given context) has at most one type. *)
-- STLC에서는 타입도 유일하다. 주어진 문맥에서 한 항에 부여할 수 있는 타입은 많아야 하나다.
-- 
-- Theorem unique_types : forall Gamma e T T',
--   <{ Gamma |-- e \in T }> ->
--   <{ Gamma |-- e \in T' }> ->
--   T = T'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Context Invariance (Optional) *)
-- ## 문맥 불변성 (선택)
-- 
-- (** Another standard technical lemma associated with typed languages
--     is _context invariance_. It states that typing is preserved under
--     "inessential changes" to the context [Gamma] -- in particular,
--     changes that do not affect any of the free variables of the
--     term. In this section, we establish this property for our system,
--     introducing some other standard terminology on the way.  *)
-- 타입이 있는 언어에서 자주 쓰는 또 하나의 정리가 문맥 불변성이다. 문맥 [Gamma]에서 항의 자유
-- 변수에 영향을 주지 않는 부분을 바꾸어도 타입 판단은 유지된다. 이 절에서는 관련 용어를 정의하며
-- 우리 체계에서 이 성질을 증명한다.
-- 
-- (** First, we need to define the _free variables_ in a term -- i.e.,
--     variables that are used in the term in positions that are _not_ in
--     the scope of an enclosing function abstraction binding a variable
--     of the same name.
-- 먼저 항의 자유 변수를 정의해야 한다. 항에 등장하는 변수 중에서 같은 이름을 바인딩하는 람다
-- 추상의 유효 범위 바깥에 있는 변수다.
-- 
--     More technically, a variable [x] _appears free in_ a term _t_ if
--     [t] contains some occurrence of [x] that is not under an
--     abstraction labeled [x]. For example:
-- 정확히 말해 항 [t]에서 변수 [x]이 적어도 한 번은 이름 [x]을 바인딩하는 람다 추상 바깥에
-- 등장하면, [x]은 그 항에 자유롭게 등장한다고 한다. 예를 들면 다음과 같다.
--       - [y] appears free, but [x] does not, in [\x:T->U, x y]
-- - [\x:T->U, x y]에서는 [y]이 자유롭게 등장하지만 [x]은 그렇지 않다.
--       - both [x] and [y] appear free in [(\x:T->U, x y) x]
-- - [(\x:T->U, x y) x]에서는 [x]과 [y]이 모두 자유롭게 등장한다.
--       - no variables appear free in [\x:T->U, \y:T, x y]
-- - [\x:T->U, \y:T, x y]에는 자유롭게 등장하는 변수가 없다.
-- 
--       Formally: *)
-- 형식적으로 적으면 다음과 같다.
-- 
-- Inductive appears_free_in (x : string) : tm -> Prop :=
--   | afi_var : appears_free_in x <{x}>
--   | afi_app1 : forall t1 t2,
--       appears_free_in x t1 ->
--       appears_free_in x <{t1 t2}>
--   | afi_app2 : forall t1 t2,
--       appears_free_in x t2 ->
--       appears_free_in x <{t1 t2}>
--   | afi_abs : forall y T1 t1,
--       y <> x  ->
--       appears_free_in x t1 ->
--       appears_free_in x <{\y:T1, t1}>
--   | afi_if1 : forall t1 t2 t3,
--       appears_free_in x t1 ->
--       appears_free_in x <{if t1 then t2 else t3}>
--   | afi_if2 : forall t1 t2 t3,
--       appears_free_in x t2 ->
--       appears_free_in x <{if t1 then t2 else t3}>
--   | afi_if3 : forall t1 t2 t3,
--       appears_free_in x t3 ->
--       appears_free_in x <{if t1 then t2 else t3}>.
-- 
-- Hint Constructors appears_free_in : core.
-- 
-- (** The _free variables_ of a term are just the variables that appear
--     free in it.  This gives us another way to define _closed_ terms --
--     arguably a better one, since it applies even to ill-typed
--     terms.  Indeed, this is the standard definition of the term
--     "closed." *)
-- 항의 자유 변수는 그 항에 자유롭게 등장하는 변수들이다. 이 개념으로 닫힌 항을 새로 정의할 수
-- 있다. 이 정의는 타입이 잘못된 항에도 적용할 수 있으며, 실제로 ‘닫힌 항’의 표준 정의다.
-- 
-- Definition closed (t:tm) :=
--   forall x, ~ appears_free_in x t.
-- 
-- (** Conversely, an _open_ term is one that may contain free
--     variables.  (I.e., every term is an open term; the closed terms
--     are a subset of the open ones.  "Open" precisely means "possibly
--     containing free variables.") *)
-- 반대로 열린 항은 자유 변수가 있을 수도 있는 항이다. 즉 여기서 모든 항은 열린 항이고, 닫힌 항들은
-- 그 부분집합이다. ‘열렸다’는 말은 정확히 ‘자유 변수를 포함할 수 있다’는 뜻이다.
-- 
-- (** **** Exercise: 1 star, standard, optional (afi)
-- **** 연습문제: 별 1개, 표준, 선택 (afi)
-- 
--     (Officially optional, but strongly recommended!) In the space
--     below, write out the rules of the [appears_free_in] relation in
--     informal inference-rule notation.  (Use whatever notational
--     conventions you like -- the point of the exercise is just for you
--     to think a bit about the meaning of each rule.)  Although this is
--     a rather low-level, technical definition, understanding it is
--     crucial to understanding substitution and its properties, which
--     are really the crux of the lambda-calculus. *)
-- 선택 문제지만 꼭 풀어 보기를 권한다. 아래에 [appears_free_in] 관계의 각 규칙을 비형식 추론 규칙
-- 표기로 적어라. 각 규칙의 뜻을 생각해 보는 것이 목적이니 표기는 편한 것을 써도 된다. 다소
-- 기술적인 정의지만 람다 계산의 핵심인 치환과 그 성질을 이해하려면 꼭 알아야 한다.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_afi : option (nat*string) := None.
-- (** [] *)
-- 
-- (** Next, we show that if a variable [x] appears free in a term [t],
--     and if we know [t] is well typed in context [Gamma], then it
--     must be the case that [Gamma] assigns a type to [x]. *)
-- 다음으로, 변수 [x]이 항 [t]에 자유롭게 등장하고 [t]의 타입이 문맥 [Gamma]에서 올바르면 [Gamma]가
-- 반드시 [x]에 어떤 타입을 부여함을 보인다.
-- 
-- Lemma free_in_context : forall x t T Gamma,
--    appears_free_in x t ->
--    <{ Gamma |-- t \in T }> ->
--    exists T', Gamma x = Some T'.
-- 
-- (** _Proof_: We show, by induction on the proof that [x] appears free
--     in [t], that, for all contexts [Gamma], if [t] is well typed under
--     [Gamma], then [Gamma] assigns some type to [x].
-- 증명: [x]이 [t]에 자유롭게 등장한다는 증명에 대한 귀납법을 쓴다. 임의의 문맥 [Gamma]에서 [t]의
-- 타입이 올바르면 [Gamma]가 [x]에 어떤 타입을 부여한다는 것을 보인다.
-- 
--     - If the last rule used is [afi_var], then [t = x], and from the
--       assumption that [t] is well typed under [Gamma] we have
--       immediately that [Gamma] assigns a type to [x].
-- - 마지막 규칙이 [afi_var]이면 [t = x]이다. [t]에 문맥 [Gamma]에서 타입을 부여할 수 있다고
-- 가정했으므로 [Gamma]이 [x]에 타입을 부여한다는 결론을 바로 얻는다.
-- 
--     - If the last rule used is [afi_app1], then [t = t1 t2] and [x]
--       appears free in [t1].  Since [t] is well typed under [Gamma], we
--       can see from the typing rules that [t1] must also be, and the IH
--       then tells us that [Gamma] assigns [x] a type.
-- - 마지막 규칙이 [afi_app1]이면 [t = t1 t2]이고 [x]가 [t1]에 자유롭게 등장한다. [t]의 타입이
-- [Gamma]에서 올바르므로 타입 규칙에 의해 [t1]도 그렇다. 귀납 가설을 적용하면 [Gamma]가 [x]에
-- 타입을 부여함을 알 수 있다.
-- 
--     - Almost all the other cases are similar: [x] appears free in a
--       subterm of [t], and since [t] is well typed under [Gamma], we
--       know the subterm of [t] in which [x] appears is well typed under
--       [Gamma] as well, and the IH gives us exactly the conclusion we
--       want.
-- - 나머지 경우는 거의 비슷하다. [x]은 [t]의 부분항에 자유롭게 등장한다. [t]이 [Gamma]에서 타입이
-- 올바르므로 [x]이 등장하는 부분항도 [Gamma]에서 타입이 올바르다. 이제 귀납 가설이 원하는 결론을
-- 준다.
-- 
--     - The only remaining case is [afi_abs].  In this case [t =
--       \y:T1,t1] and [x] appears free in [t1], and we also know that
--       [x] is different from [y].  The difference from the previous
--       cases is that, whereas [t] is well typed under [Gamma], its body
--       [t1] is well typed under [y|->T1; Gamma], so the IH allows us
--       to conclude that [x] is assigned some type by the extended
--       context [y|->T1; Gamma].  To conclude that [Gamma] assigns a
--       type to [x], we appeal to lemma [update_neq], noting that [x]
--       and [y] are different variables. *)
-- - 남은 경우는 [afi_abs]이다. 여기서는 [t = \y:T1,t1]이고 [x]가 [t1]에 자유롭게 등장하며 [x]와
-- [y]가 서로 다르다. 앞의 경우들과 달리 [t]의 타입은 [Gamma]에서 올바르지만 본문 [t1]의 타입은
-- 확장된 문맥 [y|->T1; Gamma]에서 올바르다. 따라서 귀납 가설은 [y|->T1; Gamma]이 [x]에 어떤 타입을
-- 부여한다는 것까지만 알려 준다. [x]와 [y]가 서로 다른 변수이므로 [update_neq]을 적용하면 [Gamma]도
-- [x]에 타입을 부여한다고 결론지을 수 있다.
-- 
-- (** **** Exercise: 2 stars, standard (free_in_context)
-- **** 연습문제: 별 2개, 표준 (free_in_context)
-- 
--     Complete the following proof. *)
-- 다음 증명을 완성하라.
-- 
-- Proof.
--   intros x t T Gamma H H0. generalize dependent Gamma.
--   generalize dependent T.
--   induction H as [| | |y T1 t1 H H0 IHappears_free_in| | |];
--          intros; try solve [inversion H0; eauto].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** From the [free_in_context] lemma, it immediately follows that any
--     term [t] that is well typed in the empty context is closed (it has
--     no free variables). *)
-- [free_in_context] 보조정리에서, 빈 문맥에서 타입이 올바른 항 [t]은 닫혀 있다는 사실이 바로
-- 따라온다. 즉 자유 변수가 없다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (typable_empty__closed) *)
-- **** 연습문제: 별 2개, 표준, 선택 (typable_empty__closed)
-- Corollary typable_empty__closed : forall t T,
--     <{ empty |-- t \in T }> ->
--     closed t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Finally, we establish _context_invariance_.  It is useful in cases
--     when we have a proof of some typing relation [Gamma |-- t \in T],
--     and we need to replace [Gamma] by a different context [Gamma'].
--     When is it safe to do this?  Intuitively, it must at least be the
--     case that [Gamma'] assigns the same types as [Gamma] to all the
--     variables that appear free in [t]. In fact, this is the only
--     condition that is needed. *)
-- 마지막으로 문맥 불변성을 보인다. 이는 타입 판단 [Gamma |-- t \in T]의 증명에서 문맥 [Gamma]을
-- 다른 문맥 [Gamma']로 바꾸고 싶을 때 유용하다. 언제 바꿔도 될까? 적어도 [t]의 모든 자유 변수에
-- 대해 [Gamma']가 [Gamma]과 같은 타입을 부여해야 할 것이다. 사실 이 조건 하나면 충분하다.
-- 
-- Lemma context_invariance : forall Gamma Gamma' t T,
--      <{ Gamma |-- t \in T }> ->
--      (forall x, appears_free_in x t -> Gamma x = Gamma' x) ->
--      <{ Gamma' |-- t \in T }>.
-- 
-- (** _Proof_: By induction on the derivation of [Gamma |-- t \in T].
-- 증명은 [Gamma |-- t \in T]의 유도에 대한 귀납법으로 진행한다.
-- 
--     - If the last rule in the derivation was [T_Var], then [t = x] and
--       [Gamma x = T].  By assumption, [Gamma' x = T] as well, and hence
--       [Gamma' |-- t \in T] by [T_Var].
-- - 마지막 규칙이 [T_Var]이면 [t = x]이고 [Gamma x = T]다. 가정에 의해 [Gamma' x = T]도 성립하므로
-- [T_Var]에 따라 [Gamma' |-- t \in T]를 얻는다.
-- 
--     - If the last rule was [T_Abs], then [t = \y:T2, t1], with [T =
--       T2 -> T1] and [y|->T2; Gamma |-- t1 \in T1].  The induction
--       hypothesis states that for any context [Gamma''], if [y|->T2;
--       Gamma] and [Gamma''] assign the same types to all the free
--       variables in [t1], then [t1] has type [T1] under [Gamma''].
--       Let [Gamma'] be a context which agrees with [Gamma] on the free
--       variables in [t]; we must show [Gamma' |-- \y:T2, t1 \in T2 -> T1].
-- - 마지막 규칙이 [T_Abs]이면 [t = \y:T2, t1]이며 [T = T2 -> T1]와 [y|->T2; Gamma |-- t1 \in T1]이
-- 성립한다. 귀납 가설에 따르면 임의의 문맥 [Gamma'']가 [t1]의 모든 자유 변수에 [y|->T2; Gamma]와
-- 같은 타입을 부여하면, [Gamma'']에서 [t1]의 타입은 [T1]이다. 이제 [t]의 자유 변수에서 [Gamma]와
-- 일치하는 문맥 [Gamma']을 택하면 [Gamma' |-- \y:T2, t1 \in T2 -> T1]을 보여야 한다.
-- 
--       By [T_Abs], it suffices to show that [y|->T2; Gamma' |-- t1 \in
--       T1].  By the IH (setting [Gamma'' = y|->T2;Gamma']), it
--       suffices to show that [y|->T2;Gamma] and [y|->T2;Gamma'] agree
--       on all the variables that appear free in [t1].
-- [T_Abs]에 따라 [y|->T2; Gamma' |-- t1 \in T1]만 보이면 된다. 귀납 가설에서
-- [Gamma'' = y|->T2;Gamma']로 두면, [t1]에 자유롭게 등장하는 모든 변수에 대해 [y|->T2;Gamma]과
-- [y|->T2;Gamma']가 같은 타입을 부여함을 보이는 것으로 충분하다.
-- 
--       Any variable occurring free in [t1] must be either [y] or some
--       other variable.  [y|->T2; Gamma] and [y|->T2; Gamma'] clearly
--       agree on [y].  Otherwise, note that any variable other than [y]
--       that occurs free in [t1] also occurs free in [t = \y:T2, t1],
--       and by assumption [Gamma] and [Gamma'] agree on all such
--       variables; hence so do [y|->T2; Gamma] and [y|->T2; Gamma'].
-- [t1]에 자유롭게 등장하는 변수는 [y]이거나 다른 변수다. [y|->T2; Gamma]와 [y|->T2; Gamma']은 [y]에
-- 같은 타입을 부여한다. [t1]에 자유롭게 등장하는 [y] 이외의 변수는 [t = \y:T2, t1]에도 자유롭게
-- 등장하므로, 가정에 의해 [Gamma]와 [Gamma']에서 타입이 같다. 따라서 [y|->T2; Gamma]와
-- [y|->T2; Gamma']에서도 타입이 같다.
-- 
--     - If the last rule was [T_App], then [t = t1 t2], with [Gamma |--
--       t1 \in T2 -> T] and [Gamma |-- t2 \in T2].  One induction
--       hypothesis states that for all contexts [Gamma'], if [Gamma']
--       agrees with [Gamma] on the free variables in [t1], then [t1] has
--       type [T2 -> T] under [Gamma']; there is a similar IH for [t2].
--       We must show that [t1 t2] also has type [T] under [Gamma'],
--       given the assumption that [Gamma'] agrees with [Gamma] on all
--       the free variables in [t1 t2].  By [T_App], it suffices to show
--       that [t1] and [t2] each have the same type under [Gamma'] as
--       under [Gamma].  But all free variables in [t1] are also free in
--       [t1 t2], and similarly for [t2]; hence the desired result
--       follows from the induction hypotheses. *)
-- - 마지막 규칙이 [T_App]이면 [t = t1 t2]이고 [Gamma |-- t1 \in T2 -> T]와 [Gamma |-- t2 \in T2]이
-- 성립한다. 한 귀납 가설에 따르면 모든 문맥 [Gamma']에 대해 [t1]의 자유 변수에서 [Gamma']가
-- [Gamma]와 일치하면 [Gamma']에서 [t1]의 타입은 [T2 -> T]이다. [t2]에 대해서도 비슷한 귀납 가설이
-- 있다. 이제 [t1 t2]의 모든 자유 변수에 대해 [Gamma']와 [Gamma]가 일치한다고 할 때 [Gamma']에서도
-- [t1 t2]의 타입이 [T]임을 보여야 한다. [T_App]에 따라 [t1]과 [t2] 각각의 타입이 [Gamma']에서나
-- [Gamma]에서나 같음을 보이면 된다. 두 부분항의 자유 변수는 모두 [t1 t2]의 자유 변수이므로 귀납
-- 가설에서 결론이 따라온다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (context_invariance)
-- **** 연습문제: 별 3개, 표준, 선택 (context_invariance)
-- 
--     Complete the following proof. *)
-- 다음 증명을 완성하라.
-- Proof.
--   intros.
--   generalize dependent Gamma'.
--   induction H as [| ? x0 ????? | | | |]; intros; auto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The context invariance lemma can actually be used in place of the
--     weakening lemma to prove the crucial substitution lemma stated
--     earlier. *)
-- 앞서 본 핵심 결과인 치환 보조정리는 약화 보조정리 대신 문맥 불변성 보조정리를 써서 증명할 수도
-- 있다.
-- 
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
-- 
-- (** **** Exercise: 1 star, standard, optional (progress_preservation_statement)
-- **** 연습문제: 별 1개, 표준, 선택 (progress_preservation_statement)
-- 
--     (Officially optional, but strongly recommended!) Without peeking
--     at their statements above, write down the progress and
--     preservation theorems for the simply typed lambda-calculus (as Rocq
--     theorems).  You can write [Admitted] for the proofs. *)
-- 선택 문제지만 꼭 풀어 보기를 권한다. 위의 정리문을 보지 말고 단순 타입 람다 계산의 진행성 정리와
-- 보존 정리를 Rocq 정리로 적어라. 증명 자리에는 [Admitted]을 써도 된다.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_progress_preservation_statement : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (stlc_variation1)
-- **** 연습문제: 별 2개, 표준 (stlc_variation1)
-- 
--     Suppose we add a new term [zap] with the following reduction rule
-- 새 항 [zap]과 다음 축약 규칙을 추가한다고 하자.
-- 
--                          ---------                  (ST_Zap)
--                          t --> zap
-- 
-- and the following typing rule:
-- 타입 규칙도 다음과 같이 추가한다.
-- 
--                       -------------------           (T_Zap)
--                       Gamma |-- zap \in T
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of these rules?  For each property, write either
--     "remains true" or "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙들을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각 성질에 ‘여전히 참’ 또는
-- ‘거짓이 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_stlc_variation1 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (stlc_variation2)
-- **** 연습문제: 별 2개, 표준 (stlc_variation2)
-- 
--     Suppose instead that we add a new term [foo] with the following
--     reduction rules:
-- 이번에는 새 항 [foo]과 다음 축약 규칙들을 추가한다고 하자.
-- 
--                        -----------------                (ST_Foo1)
--                        (\x:A, x) --> foo
-- 
--                          ------------                   (ST_Foo2)
--                          foo --> true
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_stlc_variation2 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (stlc_variation3)
-- **** 연습문제: 별 2개, 표준 (stlc_variation3)
-- 
--     Suppose instead that we remove the rule [ST_App1] from the [step]
--     relation. Which of the following properties of the STLC remain
--     true in the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이번에는 [step] 관계에서 [ST_App1] 규칙을 제거한다고 하자. STLC의 다음 성질 중 어떤 것이 계속
-- 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_stlc_variation3 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (stlc_variation4)
-- **** 연습문제: 별 2개, 표준, 선택 (stlc_variation4)
-- 
--     Suppose instead that we add the following new rule to the
--     reduction relation:
-- 이번에는 축약 관계에 다음 규칙을 추가한다고 하자.
-- 
--             ----------------------------------        (ST_FunnyIfTrue)
--             (if true then t1 else t2) --> true
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (stlc_variation5)
-- **** 연습문제: 별 2개, 표준, 선택 (stlc_variation5)
-- 
--     Suppose instead that we add the following new rule to the typing
--     relation:
-- 이번에는 타입 관계에 다음 규칙을 추가한다고 하자.
-- 
--                  Gamma |-- t1 \in Bool->Bool->Bool
--                      Gamma |-- t2 \in Bool
--                  ---------------------------------       (T_FunnyApp)
--                     Gamma |-- t1 t2 \in Bool
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (stlc_variation6)
-- **** 연습문제: 별 2개, 표준, 선택 (stlc_variation6)
-- 
--     Suppose instead that we add the following new rule to the typing
--     relation:
-- 이번에는 타입 관계에 다음 규칙을 추가한다고 하자.
-- 
--                     Gamma |-- t1 \in Bool
--                     Gamma |-- t2 \in Bool
--                     ------------------------            (T_FunnyApp')
--                     Gamma |-- t1 t2 \in Bool
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (stlc_variation7)
-- **** 연습문제: 별 2개, 표준, 선택 (stlc_variation7)
-- 
--     Suppose we add the following new rule to the typing relation
--     of the STLC:
-- STLC의 타입 관계에 다음 새 규칙을 추가한다고 하자.
-- 
--                          ---------------------- (T_FunnyAbs)
--                          |-- \x:Bool,t \in Bool
-- 
--     Which of the following properties of the STLC remain true in
--     the presence of this rule?  For each one, write either
--     "remains true" or else "becomes false." If a property becomes
--     false, give a counterexample.
-- 이 규칙을 추가해도 STLC의 다음 성질 중 어느 것이 성립하는가? 각각 ‘여전히 참’ 또는 ‘거짓이
-- 됨’이라고 쓰고, 거짓이 된 성질에는 반례를 들어라.
-- 
--       - Determinism of [step]
-- [step]의 결정성
-- (* FILL IN HERE *)
--       - Progress
-- 진행성
-- (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- End STLCProp.
-- 
-- (* ================================================================= *)
-- (** ** Exercise: STLC with Arithmetic *)
-- ### 연습문제: 산술 연산이 있는 STLC
-- 
-- (** To see how the STLC might function as the core of a real
--     programming language, let's extend it with a concrete base
--     type of numbers and some constants and primitive
--     operators. *)
-- STLC가 실제 프로그래밍 언어의 핵심이 될 수 있는지 알아보기 위해, 수를 나타내는 기초 타입과 상수,
-- 기본 연산자를 추가해 보자.
-- 
-- Module STLCArith.
-- Import STLC.
-- 
-- (** To types, we add a base type of natural numbers (and remove
--     booleans, for brevity). *)
-- 타입에는 자연수 기초 타입을 더한다. 구성을 간단히 하려고 불리언 타입은 뺀다.
-- 
-- Inductive ty : Type :=
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_Nat  : ty.
-- 
-- (** To terms, we add natural number constants, along with
--     successor, predecessor, multiplication, and zero-testing. *)
-- 항에는 자연수 상수, 후속자, 선행자, 곱셈, 0 검사를 더한다.
-- 
-- Inductive tm : Type :=
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--   | tm_const  : nat -> tm
--   | tm_succ : tm -> tm
--   | tm_pred : tm -> tm
--   | tm_mult : tm -> tm -> tm
--   | tm_if0 : tm -> tm -> tm -> tm.
-- 
-- Notation "<{{ x }}>" := x (x custom stlc_ty).
-- 
-- Notation "( t )" := t (in custom stlc_ty at level 0, t custom stlc_ty) : stlc_scope.
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc_ty at level 99, right associativity) : stlc_scope.
-- 
-- Notation "$( t )" := t (in custom stlc_ty at level 0, t constr) : stlc_scope.
-- 
-- Notation "$( x )" := x (in custom stlc_tm at level 0, x constr, only parsing) : stlc_scope.
-- Notation "x" := x (in custom stlc_tm at level 0, x constr at level 0) : stlc_scope.
-- Notation "<{ e }>" := e (e custom stlc_tm at level 200) : stlc_scope.
-- Notation "( x )" := x (in custom stlc_tm at level 0, x custom stlc_tm) : stlc_scope.
-- 
-- Notation "x y" := (tm_app x y) (in custom stlc_tm at level 10, left associativity) : stlc_scope.
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc_tm at level 200, x global,
--                      t custom stlc_ty,
--                      y custom stlc_tm at level 200,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- Arguments tm_var _%_string.
-- 
-- Notation "'Nat'" := Ty_Nat (in custom stlc_ty at level 0).
-- Notation "'succ' x" := (tm_succ x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "'pred' x" := (tm_pred x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "x * y" := (tm_mult x y) (in custom stlc_tm at level 95,
--                                       right associativity) : stlc_scope.
-- Notation "'if0' x 'then' y 'else' z" :=
--   (tm_if0 x y z) (in custom stlc_tm at level 0,
--                     x custom stlc_tm at level 0,
--                     y custom stlc_tm at level 0,
--                     z custom stlc_tm at level 0) : stlc_scope.
-- 
-- Coercion tm_const : nat >-> tm.
-- 
-- (** In this extended exercise, your job is to finish formalizing the
--     definition and properties of the STLC extended with arithmetic.
--     Specifically:
-- 이 종합 연습문제에서는 산술 연산을 갖춘 STLC의 정의와 성질을 다음 순서로 형식화한다.
-- 
--     Fill in the core definitions for STLCArith, by starting with the rules
--     and terms which are the same as STLC.  Then prove the key lemmas and
--     theorems we provide.  You will need to define and prove helper lemmas,
--     as before.
-- STLC와 같은 규칙과 항에서 시작해 STLCArith의 핵심 정의를 채워라. 이어서 주어진 주요 보조정리와
-- 정리를 증명하라. 앞에서처럼 필요한 보조정리를 직접 정의하고 증명해야 한다.
-- 
--     It will be necessary to also fill in "Reserved Notation", "Notation",
--     and "Hint Constructors".
-- "Reserved Notation", "Notation", "Hint Constructors"도 채워야 한다.
-- 
--     Hint: If you get an error "STLC.tm" found instead of term "tm" then Rocq
--     is picking up the old notation for ie: subst instead of the new
--     notation for STLCArith, so you need to overwrite the old with the
--     notation before you can use it.
-- 힌트: "tm" 대신 "STLC.tm"이 발견되었다는 오류가 뜬다면 Rocq가 subst 같은 표기를 STLCArith의 새
-- 구문이 아니라 예전 구문으로 읽고 있는 것이다. 사용하기 전에 새 표기로 덮어써라.
-- 
--     Make sure Rocq accepts the whole file before submitting. *)
-- 제출하기 전에 Rocq가 파일 전체를 받아들이는지 확인하라.
-- 
-- (** **** Exercise: 5 stars, standard (STLCArith.subst) *)
-- **** 연습문제: 별 5개, 표준 (STLCArith.subst)
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- (** (You'll need to remove the period at the end of this
--     definition and add
-- 정의를 채울 때는 끝에 있는 마침표를 지우고
-- 
--     where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm).
-- 
--     when you fill it in.) *)
-- 를 덧붙여야 한다.
-- 
-- Inductive value : tm -> Prop :=
--   (* FILL IN HERE *)
-- .
-- 
-- Hint Constructors value : core.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   (* FILL IN HERE *)
-- where "t '-->' t'" := (step t t').
-- 
-- Notation multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- Hint Constructors step : core.
-- 
-- (* An example *)
-- 다음 예를 보자.
-- 
-- Example Nat_step_example : exists t,
-- <{(\x: Nat, \y: Nat, x * y ) $(3) $(2) }> -->* t.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (* Typing *)
-- 타입 부여
-- 
-- Definition context := partial_map ty.
-- 
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   (* FILL IN HERE *)
-- where "<{ Gamma '|--' t '\in' T }>" := (has_type Gamma t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- (* An example *)
-- 다음 예를 보자.
-- 
-- Example Nat_typing_example :
--    <{ empty |-- ( \x: Nat, \y: Nat, x * y ) $(3) $(2) \in Nat }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** The Technical Theorems *)
-- #### 증명에 필요한 정리
-- 
-- (** The next lemmas are proved _exactly_ as before. *)
-- 다음 보조정리들의 증명은 앞에서와 정확히 같다.
-- 
-- (** **** Exercise: 4 stars, standard (STLCArith.weakening) *)
-- **** 연습문제: 별 4개, 표준 (STLCArith.weakening)
-- Lemma weakening : forall Gamma Gamma' t T,
--      includedin Gamma Gamma' ->
--      <{ Gamma  |-- t \in T }> ->
--      <{ Gamma' |-- t \in T }>.
-- Proof. (* FILL IN HERE *) Admitted.
-- 
-- (* FILL IN HERE *)
-- 
-- (** [] *)
-- 
-- (* Preservation *)
-- ## 보존성
-- (* Hint: You will need to define and prove the same helper lemmas we used before *)
-- 힌트: 앞에서 사용한 것과 같은 보조정리를 정의하고 증명해야 한다.
-- 
-- (** **** Exercise: 4 stars, standard (STLCArith.preservation) *)
-- **** 연습문제: 별 4개, 표준 (STLCArith.preservation)
-- Theorem preservation : forall t t' T,
--   <{ empty |-- t \in T }> ->
--   t --> t'  ->
--   <{ empty |-- t' \in T }>.
-- Proof with eauto. (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (* Progress *)
-- ## 진행성
-- 
-- (** **** Exercise: 4 stars, standard (STLCArith.progress) *)
-- **** 연습문제: 별 4개, 표준 (STLCArith.progress)
-- Theorem progress : forall t T,
--   <{ empty |-- t \in T }> ->
--   value t \/ exists t', t --> t'.
-- Proof with eauto. (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End STLCArith.
-- 
-- (* 2026-08-24 09:57 *)
