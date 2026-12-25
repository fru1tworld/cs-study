import SoftwareFoundation.«02_PLF».ch05_Smallstep

/-!
# STLC의 정규화

이 장은 Andrew Tolmach가 집필하고 관리한다.

이 선택 장은 `Bib`에 수록된 [Pierce 2002]의 12장과 [Ahmed 2015]를 바탕으로 했다. 두 참고문헌에는 여기서
반복하지 않은 설명과 비형식적 증명이 있으니 함께 읽어도 좋다.

이 장에서는 단순 타입 람다 계산의 또 다른 기본 성질을 살펴본다. 타입이 올바른 프로그램은 유한 번의 평가
단계 안에 반드시 멈춘다. 달리 말해 타입이 올바른 모든 항은 _정규화할 수 있다_.

지금까지 다룬 타입 안전성과 달리 정규화는 일반적인 프로그래밍 언어 전체에 그대로 성립하지 않는다. 이런
언어에는 거의 예외 없이 일반 재귀(MoreStlc 장 참고)나 재귀 타입처럼 종료하지 않는 프로그램을 쓸 수 있는
기능이 있기 때문이다. 하지만 System F-omega와 같은 다형 람다 계산의 메타이론을 다룰 때는 _타입_ 수준에서
정규화 문제가 다시 등장한다. 이 체계의 타입 언어에는 사실상 단순 타입 람다 계산의 복사본이 들어 있다.
그러므로 타입 검사 알고리즘이 종료하려면 타입 식에 대한 ‘정규화’ 연산이 반드시 종료해야 한다.

정규화 증명을 공부할 이유는 하나 더 있다. 타입 이론 문헌에서 만날 수 있는 가장 아름답고 놀라운 증명 중
일부가 바로 정규화 증명이다. 이 장에서도 그렇듯 이런 증명에서는 흔히 _논리적 관계_라는 기본 증명 기법을
사용한다. 장 끝에서는 이 기법에 더 익숙해지도록 타입 안전성도 다른 방식으로 증명한다.

여기서 다루는 체계는 기본 타입 `bool` 하나와 쌍을 갖춘 단순 타입 람다 계산이다. `bool`을 별도의 해석이
없는 기본 타입으로 보고 기본 람다 항을 중심으로 전개한 뒤, 불리언 연산자와 쌍으로 확장하는 부분은 대부분
독자에게 맡긴다. 항을 한 번 환원할 때 부분항 안의 환원 가능한 식이 복제될 수 있으므로 기본 계산
체계에서도 정규화 증명은 간단하지 않다.

#### 연습문제: 별 2개, 표준 (norm_fail)

타입이 올바른 항의 크기에 대한 단순한 귀납법으로 정규화를 증명하려 하면 어디서 막힐까?
-/

-- 여기에 작성한다.

/-!
이처럼 복잡한 증명을 이해하려면 빈 곳을 직접 채우고 증명을 확장해 보는 것이 좋다. 다음 전개에서는 일부
보조정리의 증명과, 핵심 증명에서 곱 타입 및 조건식에 관한 경우를 비워 연습문제로 남겨 두었다.
-/

namespace PLF.Norm

/-!
## 언어

먼저 이 장에서 쓰는 STLC 변형을 다시 정의하고 타입 보존성과 한 단계 환원의 결정성을 비롯해 필요한 결과를
정리한다. 이 변형은 MoreStlc 장에서 본 것과 비슷하다. 진행성은 여기서 쓰지 않는다. 익숙하다면 정규화
절로 바로 넘어가도 된다.

### 구문과 연산 의미론

항에는 순수 STLC의 항(`var`, `app`, `abs`), 불리언(`tru`, `fls`, `ite`), 쌍(`pair`, `fst`, `snd`)이 있다.
-/

inductive Ty where
  | bool
  | arrow (domain codomain : Ty)
  | prod (fst snd : Ty)

inductive Tm where
  | var (x : String)
  | app (fn arg : Tm)
  | abs (x : String) (domain : Ty) (body : Tm)
  | tru | fls
  | ite (condition thenBranch elseBranch : Tm)
  | pair (first second : Tm)
  | fst (p : Tm)
  | snd (p : Tm)

/-!
비형식적으로 설명할 때는 `.arrow a b`와 `.prod a b`를 `a → b`와 `a × b`로, `.abs x a t`를 `λx:a. t`로,
`.app t s`를 `t s`로 쓴다.

### 치환

`subst x s t`는 `t`에 자유롭게 나타나는 `x`를 `s`로 바꾼다. 비형식적으로는 `[x:=s]t`라고 쓴다.
-/

def subst (x : String) (s : Tm) : Tm → Tm
  | .var y => if x == y then s else .var y
  | .abs y a t => .abs y a (if x == y then t else subst x s t)
  | .app f t => .app (subst x s f) (subst x s t)
  | .tru => .tru
  | .fls => .fls
  | .ite c t e => .ite (subst x s c) (subst x s t) (subst x s e)
  | .pair a b => .pair (subst x s a) (subst x s b)
  | .fst t => .fst (subst x s t)
  | .snd t => .snd (subst x s t)

/-!
### 환원

`Step t u`는 `t ⟶ u`로, `Multi Step t u`는 `t ⟶* u`로 쓴다. 관계 `Multi`, 술어 `IsNormalForm`, 성질
`Deterministic`은 Smallstep 장에서 정의한 것이다.
-/

inductive Value : Tm → Prop where
  | abs : Value (.abs x a t)
  | tru : Value .tru
  | fls : Value .fls
  | pair : Value a → Value b → Value (.pair a b)

inductive Step : Tm → Tm → Prop where
  | beta : Value v → Step (.app (.abs x a t) v) (subst x v t)
  | app₁ : Step f g → Step (.app f t) (.app g t)
  | app₂ : Value f → Step a b → Step (.app f a) (.app f b)
  | ifTrue : Step (.ite .tru t e) t
  | ifFalse : Step (.ite .fls t e) e
  | ifStep : Step a b → Step (.ite a t e) (.ite b t e)
  | pair₁ : Step a b → Step (.pair a t) (.pair b t)
  | pair₂ : Value v → Step a b → Step (.pair v a) (.pair v b)
  | fstStep : Step a b → Step (.fst a) (.fst b)
  | sndStep : Step a b → Step (.snd a) (.snd b)
  | fstPair : Value a → Value b → Step (.fst (.pair a b)) a
  | sndPair : Value a → Value b → Step (.snd (.pair a b)) b

theorem value_normal (h : Value t) : IsNormalForm Step t := by
  intro ⟨u, hs⟩
  induction h generalizing u with
  | abs => cases hs
  | tru => cases hs
  | fls => cases hs
  | pair _ _ ih₁ ih₂ =>
    cases hs with
    | pair₁ hstep => exact ih₁ _ hstep
    | pair₂ _ hstep => exact ih₂ _ hstep

/-!
보조정리의 인자를 _암시적_으로 두면 나머지 인자에서 그 값을 _추론_한다. 위 보조정리에서는 `t`를 선언하지도
않았다. 이런 변수는 Lean이 자동으로 암시적 인자로 추가하며, `#check`의 출력에서는 중괄호로 나타난다.
`Value t`의 증명에 보조정리를 적용하면 Lean이 `t`를 추론한다. 일반적인 다형 함수에서 타입 인자를 추론하는
방식과 같다. 보조정리를 명시적으로 적용할 때도 인자를 일일이 쓸 필요가 없다. 이 장의 나머지 보조정리에는
대부분 이 방식을 쓴다.
-/

#check @value_normal
-- ==> @value_normal : ∀ {t : Tm}, Value t → IsNormalForm Step t

/-!
### 타입 규칙

문맥은 변수 이름을 받아, 그 변수에 타입이 있으면 타입을 돌려주는 함수다. `bind Γ x a`는 `Γ`에 `x`의
타입이 `a`라는 바인딩을 추가하고, `x`에 대한 앞선 바인딩을 가린다. 비형식적으로는 `HasType Γ t a`를
`Γ ⊢ t : a`로, `HasType empty t a`를 `⊢ t : a`로 쓴다. 규칙은 앞에서와 같다.
-/

abbrev Context := String → Option Ty

def empty : Context := fun _ => none

def bind (Γ : Context) (x : String) (a : Ty) : Context :=
  fun y => if x == y then some a else Γ y

inductive HasType : Context → Tm → Ty → Prop where
  | var : Γ x = some a → HasType Γ (.var x) a
  | abs : HasType (bind Γ x a) t b → HasType Γ (.abs x a t) (.arrow a b)
  | app : HasType Γ f (.arrow a b) → HasType Γ t a → HasType Γ (.app f t) b
  | tru : HasType Γ .tru .bool
  | fls : HasType Γ .fls .bool
  | ite : HasType Γ c .bool → HasType Γ t a → HasType Γ e a → HasType Γ (.ite c t e) a
  | pair : HasType Γ s a → HasType Γ t b → HasType Γ (.pair s t) (.prod a b)
  | fst : HasType Γ p (.prod a b) → HasType Γ (.fst p) a
  | snd : HasType Γ p (.prod a b) → HasType Γ (.snd p) b

/-!
### 약화

약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다.
-/

def Included (Γ Δ : Context) := ∀ x a, Γ x = some a → Δ x = some a

theorem included_bind (h : Included Γ Δ) : Included (bind Γ x a) (bind Δ x a) := by
  intro y b hy
  by_cases e : x = y
  · simpa [bind, e] using hy
  · simp [bind, e] at hy ⊢
    exact h y b hy

theorem weakening (ht : HasType Γ t a) (h : Included Γ Δ) : HasType Δ t a := by
  induction ht generalizing Δ with
  | var hx => exact .var (h _ _ hx)
  | abs _ ih => exact .abs (ih (included_bind h))
  | app _ _ hf ha => exact .app (hf h) (ha h)
  | tru => exact .tru
  | fls => exact .fls
  | ite _ _ _ hc ht he => exact .ite (hc h) (ht h) (he h)
  | pair _ _ hs ht => exact .pair (hs h) (ht h)
  | fst _ ih => exact .fst (ih h)
  | snd _ ih => exact .snd (ih h)

theorem weakening_empty (ht : HasType empty t a) (Γ : Context) : HasType Γ t a :=
  weakening ht (by intro x b hx; cases hx)

/-!
### 치환의 타입 보존

`t`에 대한 귀납법으로 증명한다. 각 경우에 `cases ht`를 쓰면 마지막에 적용한 타입 규칙의 전제를 얻는다.
`var`와 `abs`의 경우에는 두 변수 이름이 같은지도 나누어 본다.
-/

theorem bind_shadow (Γ : Context) (x : String) (a b : Ty) :
    bind (bind Γ x a) x b = bind Γ x b := by
  funext y
  by_cases h : x = y <;> simp [bind, h]

theorem bind_permute (Γ : Context) (x y : String) (a b : Ty) (h : x ≠ y) :
    bind (bind Γ x a) y b = bind (bind Γ y b) x a := by
  funext k
  by_cases hx : x = k
  · subst k
    simp [bind, Ne.symm h]
  · by_cases hy : y = k <;> simp [bind, hx, hy, h, Ne.symm h]

theorem substitution_preserves_typing (ht : HasType (bind Γ x a) t b)
    (hv : HasType empty v a) : HasType Γ (subst x v t) b := by
  induction t generalizing Γ b with
  | var y =>
    cases ht with
    | var h =>
      by_cases e : x = y
      · subst y
        simp [bind] at h
        cases h
        simpa [subst] using weakening_empty hv Γ
      · simp [subst, e]
        exact .var (by simpa [bind, e] using h)
  | abs y ty t ih =>
    cases ht with
    | abs h =>
      by_cases e : x = y
      · subst y
        simp [subst]
        exact .abs (by simpa [bind_shadow] using h)
      · simp [subst, e]
        exact .abs (ih (by simpa [bind_permute Γ x y a ty e] using h))
  | app f t ihf iht => cases ht with | app hf h => exact .app (ihf hf) (iht h)
  | tru => cases ht; exact .tru
  | fls => cases ht; exact .fls
  | ite c t e ihc iht ihe => cases ht with | ite hc h he => exact .ite (ihc hc) (iht h) (ihe he)
  | pair s t ihs iht => cases ht with | pair hs h => exact .pair (ihs hs) (iht h)
  | fst t ih => cases ht with | fst h => exact .fst (ih h)
  | snd t ih => cases ht with | snd h => exact .snd (ih h)

/-!
### 보존성
-/

theorem preservation (ht : HasType empty t a) (hs : Step t u) : HasType empty u a := by
  induction hs generalizing a with
  | beta hv =>
    cases ht with
    | app hf harg => cases hf with | abs hb => exact substitution_preserves_typing hb harg
  | app₁ _ ih => cases ht with | app hf ha => exact .app (ih hf) ha
  | app₂ _ _ ih => cases ht with | app hf ha => exact .app hf (ih ha)
  | ifTrue => cases ht with | ite _ h _ => exact h
  | ifFalse => cases ht with | ite _ _ h => exact h
  | ifStep _ ih => cases ht with | ite hc h₁ h₂ => exact .ite (ih hc) h₁ h₂
  | pair₁ _ ih => cases ht with | pair h₁ h₂ => exact .pair (ih h₁) h₂
  | pair₂ _ _ ih => cases ht with | pair h₁ h₂ => exact .pair h₁ (ih h₂)
  | fstStep _ ih => cases ht with | fst h => exact .fst (ih h)
  | sndStep _ ih => cases ht with | snd h => exact .snd (ih h)
  | fstPair => cases ht with | fst h => cases h with | pair h₁ _ => exact h₁
  | sndPair => cases ht with | snd h => cases h with | pair _ h₂ => exact h₂

/-!
여러 단계로는 간단한 귀납법으로 일반화할 수 있다. 뒤에서 실패하는 증명을 살펴볼 때 이 정리를 쓴다.
-/

theorem multistep_preserves_typing (steps : Multi Step t u) (ht : HasType empty t a) :
    HasType empty u a := by
  induction steps with
  | refl => exact ht
  | step _ _ _ hs _ ih => exact ih (preservation ht hs)

/-!
### 자유 변수와 닫힌 항

‘`x`가 `t`에 자유롭게 나타난다’는 말은 `t`에 대한 재귀로 명제를 돌려주는 함수로 정의한다.
`freeIn x (.abs y a t)`를 계산하면 `x ≠ y ∧ freeIn x t`가 되고 `freeIn x (.app f t)`를 계산하면 논리합이
된다. 그래서 이런 가설은 보통의 논리곱이나 논리합처럼 분해할 수 있다. 자유롭게 나타나는 변수가 하나도 없는
항을 _닫힌_ 항이라고 한다.
-/

def freeIn (x : String) : Tm → Prop
  | .var y => x = y
  | .abs y _ t => x ≠ y ∧ freeIn x t
  | .app f t | .pair f t => freeIn x f ∨ freeIn x t
  | .ite c t e => freeIn x c ∨ freeIn x t ∨ freeIn x e
  | .fst t | .snd t => freeIn x t
  | .tru | .fls => False

def Closed (t : Tm) := ∀ x, ¬ freeIn x t

theorem free_in_context (ht : HasType Γ t a) (hf : freeIn x t) : Γ x ≠ none := by
  induction ht with
  | var hx => cases hf; simp [hx]
  | abs h ih =>
    obtain ⟨hne, hfree⟩ := hf
    simpa [bind, Ne.symm hne] using ih hfree
  | tru => cases hf
  | fls => cases hf
  | app _ _ ih₁ ih₂ | pair _ _ ih₁ ih₂ => exact hf.elim ih₁ ih₂
  | ite _ _ _ ih₁ ih₂ ih₃ => exact hf.elim ih₁ (fun h => h.elim ih₂ ih₃)
  | fst _ ih | snd _ ih => exact ih hf

theorem typable_empty_closed (ht : HasType empty t a) : Closed t :=
  fun _ hf => free_in_context ht hf rfl

/-!
### 결정성

결정성을 증명하기 위해 한 단계 환원 관계를 함수로 나타낸다. `isValue`는 항이 값인지 검사하고,
`stepResult t`는 `t`를 한 단계 환원한 결과나 `none`을 계산한다. 이 정의는 `Step`이 정한 평가 순서를 따른다.
함수 적용이라면 먼저 함수를 환원해 보고, 함수가 값이면 인자를 환원해 보고, 그다음에야 환원 가능한 식을
축약한다.
-/

private def isValue : Tm → Bool
  | .abs .. | .tru | .fls => true
  | .pair a b => isValue a && isValue b
  | _ => false

private theorem isValue_of_value (h : Value t) : isValue t = true := by
  induction h <;> simp [isValue, *]

private def stepResult : Tm → Option Tm
  | .app f t =>
    match stepResult f with
    | some f' => some (.app f' t)
    | none =>
      if isValue f then
        match stepResult t with
        | some t' => some (.app f t')
        | none => match f with
          | .abs x _ b => if isValue t then some (subst x t b) else none
          | _ => none
      else none
  | .ite c t e =>
    match c with
    | .tru => some t
    | .fls => some e
    | _ => (stepResult c).map fun c' => .ite c' t e
  | .pair a b =>
    match stepResult a with
    | some a' => some (.pair a' b)
    | none => if isValue a then (stepResult b).map (.pair a) else none
  | .fst t =>
    match stepResult t with
    | some t' => some (.fst t')
    | none => match t with
      | .pair a b => if isValue a && isValue b then some a else none
      | _ => none
  | .snd t =>
    match stepResult t with
    | some t' => some (.snd t')
    | none => match t with
      | .pair a b => if isValue a && isValue b then some b else none
      | _ => none
  | _ => none

/-!
값은 환원되지 않으므로 값에 대한 `stepResult`의 결과는 `none`이다. 또 `Step t u`가 성립하면 `stepResult t`는
항상 `some u`다. 함수의 결과는 하나뿐이므로 같은 항에서 출발한 두 단계는 같은 항에 도달한다.
-/

private theorem stepResult_value (h : Value t) : stepResult t = none := by
  induction h with
  | pair h₁ _ ih₁ ih₂ => simp [stepResult, ih₁, ih₂, isValue_of_value h₁]
  | _ => rfl

private theorem stepResult_of_step (hs : Step t u) : stepResult t = some u := by
  induction hs with
  | beta hv => simp [stepResult, stepResult_value hv, isValue_of_value hv, isValue]
  | app₁ _ ih => simp [stepResult, ih]
  | app₂ hv _ ih => simp [stepResult, stepResult_value hv, isValue_of_value hv, ih]
  | ifTrue | ifFalse => rfl
  | @ifStep c c' t e st ih =>
    cases c <;> simp_all [stepResult]
  | pair₁ _ ih => simp [stepResult, ih]
  | pair₂ hv _ ih => simp [stepResult, stepResult_value hv, isValue_of_value hv, ih]
  | fstStep _ ih | sndStep _ ih => simp [stepResult, ih]
  | fstPair ha hb | sndPair ha hb =>
    simp [stepResult, stepResult_value ha, stepResult_value hb, isValue_of_value ha, isValue_of_value hb]

theorem step_deterministic : Deterministic Step :=
  fun _ _ _ hs hu => Option.some.inj ((stepResult_of_step hs).symm.trans (stepResult_of_step hu))

/-!
## 정규화

이제 정규화를 증명한다.

목표는 타입이 올바른 모든 닫힌 항이 정규형으로 환원됨을 증명하는 것이다. Smallstep 장의 `Normalizing`을
타입이 올바른 항으로 한정한 성질이다. 실제로는 그런 항이 모두 _값_으로 환원된다는 조금 더 강한 성질을 보이는
편이 편리하다. 이 성질은 약한 성질에 진행성을 적용해 얻을 수도 있다. 왜 그런지 생각해 보자. 그 밖에는
진행성을 쓸 일이 없으므로 앞에서 다시 증명하지 않았다.

핵심 정의는 다음과 같다.
-/

def Halts (t : Tm) := ∃ v, Multi Step t v ∧ Value v

/-!
#### 연습문제: 별 2개, 표준 (value_halts)

다음은 간단하지만 유용한 성질이다. 증명해 보자.
-/

theorem value_halts (v : Value t) : Halts t := ⟨t, .refl t, v⟩

/-!
#### 연습문제: 별 3개, 표준 (step_preserves_halting)

종료 여부는 한 단계 환원해도, 반대로 환원 단계를 ‘되돌려도’ 보존된다. 이 보조정리의 증명을 완성해 보자.

이 증명은 한 단계 환원 관계의 세부 규칙에 의존하지 않는다. 다만 한쪽 방향을 증명할 때는 `value_normal`과
`step_deterministic`을 쓰면 된다. 비결정적 언어에서도 이 보조정리가 참일 수 있지만 증명은 더 까다로울
것이다.
-/

theorem step_preserves_halting (h : Step t u) : Halts t ↔ Halts u := by sorry

/-!
### 첫 번째 증명 시도

정규화 증명은 꽤 복잡하고 몇 종류의 보조 수단을 필요로 한다. 왜 그런 수단이 필요한지 이해하기 위해 먼저
실패하는 증명들을 살펴보자.

우선 타이핑 판단에 대한 귀납법만으로 정규화를 직접 증명해 보자. 성공하리라고 기대하기는 어렵지만 정확히
어디서 막히는지는 살펴볼 만하다. 증명했다고 주장하지 않으면서 이 명제를 다룰 수 있도록 이름을 붙여 둔다.
-/

def normalization_try1 : Prop := ∀ t a, HasType empty t a → Halts t

/-!
타이핑 가정에 귀납법을 적용하려 한다. 그런데 `HasType empty t a`의 문맥은 변수가 아니라 `empty`이므로 Lean의
`induction` 전술이 거부한다.

    error: Invalid target: Index in target's type is not a variable (consider using the `cases` tactic instead)
      empty

먼저 임의의 문맥 `Γ`로 일반화하고, 실제로는 `Γ`가 항상 `empty`라는 사실을 따로 유지해야 한다.
`generalize hΓ : empty = Γ at ht`가 이 일을 한다.

```
example : normalization_try1 := by
  intro t a ht
  generalize hΓ : empty = Γ at ht
  induction ht with
  | var hx => subst hΓ; cases hx
  | abs => exact value_halts .abs
  | app hf ha ihf iha => ...
  ...
```

빈 환경에서는 변수 하나만으로 이루어진 항에 타입을 부여할 수 없으므로 `var`의 경우는 일어나지 않는다.
추상화는 이미 값이므로 `abs`의 경우는 바로 성립한다.

어려운 것은 `app`의 경우다. 이 방법으로는 증명할 수 없지만 어디까지 갈 수 있는지 보자. 함수 적용을 값으로
환원하려면 언젠가 `beta` 규칙을 써야 한다. 그렇지 않으면 적용 형태가 그대로인 상태에서 환원이 막히며, 함수
적용 자체는 값이 될 수 없다. 이 규칙을 쓰려면 `f`가 추상화로 환원되고 `t`는 값으로 환원되어야 한다. 귀납
가설로 거의 여기까지 도달할 수 있다. 아직 `f`의 값이 추상화임을 보여야 하는데, 보존성을 적용하고 표준형에
대해 추론하면 이를 보일 수 있다.

그러면 `app₁`과 `app₂`를 반복해서 적용해 환원이 실제로 `beta`를 적용하는 단계에 도달함을 보일 수 있다.
`app₁`에는 다음 보조정리가 필요하다.
-/

theorem multistep_App1 (steps : Multi Step f f') : Multi Step (.app f t) (.app f' t) := by
  induction steps with
  | refl => exact .refl _
  | step _ _ _ hs _ ih => exact .step _ _ _ (.app₁ hs) ih

/-!
`app₂`에 대한 같은 사실은 아래 연습문제 `multistep_App2`이므로 여기서는 가설 `right`로 둔다. `ihf`와 `iha`는
귀납 가설이다. `app`의 경우에 증명할 수 있는 것은 여기까지다.
-/

example (right : ∀ {v t t'}, Value v → Multi Step t t' → Multi Step (.app v t) (.app v t'))
    (hf : HasType empty f (.arrow a b)) (ihf : Halts f) (iha : Halts t) :
    ∃ x body v, Value v ∧ Multi Step (.app f t) (subst x v body) := by
  obtain ⟨v₁, steps₁, hv₁⟩ := ihf
  obtain ⟨v₂, steps₂, hv₂⟩ := iha
  -- `v₁`은 함수 타입이므로 람다 추상이다.
  have ht₁ : HasType empty v₁ (.arrow a b) := multistep_preserves_typing steps₁ hf
  have habs : ∃ x body, v₁ = .abs x a body := by
    cases ht₁ <;> cases hv₁
    exact ⟨_, _, rfl⟩
  obtain ⟨x, body, rfl⟩ := habs
  refine ⟨x, body, v₂, hv₂, ?_⟩
  have left : Multi Step (.app f t) (.app (.abs x a body) t) := multistep_App1 steps₁
  have both : Multi Step (.app f t) (.app (.abs x a body) v₂) :=
    multi_trans _ _ _ _ left (right .abs steps₂)
  exact multi_trans _ _ _ _ both (multi_single _ _ _ (.beta hv₂))

/-!
귀납 가설은 `subst x v body`에 관해 아무것도 알려 주지 않는다. 원래 항의 구문적 부분항이 아니기 때문이다.
결국 값으로 환원된다는 사실을 보일 방법이 없으므로 이 경우는 더 이상 진행할 수 없다. 참고로 나머지 경우의
증명은 모두 성공한다.
-/

/-!
### 관계 `N`

다른 귀납 증명에서도 그렇듯 정규화 증명의 관건은 충분히 강한 귀납 가설을 찾는 것이다. 각 타입 `a`에 대해 `a`
타입의 닫힌 항들로 이루어진 집합 `N_a`를 정의하자. N은 ‘정규화된다(normalizing)’는 뜻이다. 이 집합들을 관계
`N`으로 명시하며, `t`가 `N_a`에 속하면 `N a t`라고 쓴다. `N_a`를 _포화 집합_이나 _환원 가능성 후보_라고
부르기도 한다.

기본 언어에서는 `N`을 다음처럼 정의한다.

    `N .bool t`가 성립할 필요충분조건은 `t`가 타입 `bool`의 닫힌 항이며 어떤 값에 도달해 멈추는 것이다.

    `N (.arrow a b) t`가 성립할 필요충분조건은 `t`가 타입 `a → b`의 닫힌 항이고, 어떤 값에서 멈추며, `N a s`를
    만족하는 _모든_ 항 `s`에 대해 `N b (.app t s)`가 성립하는 것이다.

이 정의를 쓰면 필요한 만큼 귀납 가설을 강화할 수 있다. 원래 목표는 모든 _프로그램_, 즉 기본 타입을 갖는
닫힌 항이 종료한다는 것이다. 하지만 기본 타입의 닫힌 항도 함수 타입의 부분항을 포함할 수 있으므로 이
부분항에 대해서도 알아야 한다. 그 부분항이 종료한다는 사실만으로는 충분하지 않다. 정규화된 함수에 정규화된
인자를 적용할 때 치환이 일어나서 다시 환원할 수 있는 식이 생길 수 있기 때문이다. 따라서 함수 타입의 항에는
더 강한 조건이 필요하다. 함수 자체가 종료하고, 종료하는 인자에 적용하면 그 결과도 종료해야 한다.

언어에 다른 타입이 있으면 그 타입에 대해서도 술어를 정의해야 한다. 여기서는 곱 타입이 해당한다. 앞선
시도에서 곱 타입의 경우 자체는 문제가 없었지만, 함수를 제대로 다루려고 `N`을 도입한 이상 _모든_ 타입과의
관계를 따져야 한다. 함수로 이루어진 쌍을 생각해 보자.

`N`과 같은 정의가 _논리적 관계_ 증명 기법의 특징이다. 타입 `A`의 모든 닫힌 항에 성질 `P`가 있음을 보이려면
타입에 대한 귀납법을 쓴다. 타입 `A`의 모든 항은 `P`를 _만족_하고, `A→A`의 모든 항은 `P`를 _보존_하고,
`(A→A)→(A→A)`의 모든 항은 _`P`를 보존한다는 성질을 보존_한다는 식이다. 이를 위해 타입마다 술어를 하나씩
정의한다. 기본 타입 `A`에서 술어는 `P`를 요구한다. 함수 타입에서는 입력 타입의 술어를 만족하는 값을 함수에
주면 출력 타입의 술어를 만족하는 값이 나와야 한다.

‘논리적 관계’에서 ‘논리적’이라는 말은 특수한 뜻으로 쓰인다. ‘타입으로 색인된 귀납적 관계’가 더 나은 이름일지도
모른다. 일반적으로 둘 이상의 항 사이의 논리적 관계를 연구할 수도 있지만 여기서는 항을 하나씩 다루므로 _논리적
술어_가 더 정확한 표현이다. 이 술어가 타입으로 색인되어 타입과 항 사이의 관계처럼 보인다는 점이 헷갈릴 수
있다. 그러나 그 관계가 ‘논리적 관계’라는 뜻은 아니다. 이 장에서는 논리적 술어로 정규화를 증명한 뒤 같은
기법으로 타입 안전성도 다시 증명한다. 더 자세한 내용과 응용은 `Bib`의 [Ahmed 2015]와 [Mitchell 1996]을
참고하자.

`N`을 Lean에서 형식화하려고 하면 문제가 하나 생긴다. 가장 먼저 떠오르는 방법은 다음과 같이 귀납적 명제로
정의하는 것이다.

```
inductive N : Ty → Tm → Prop where
  | bool : HasType empty t .bool → Halts t → N .bool t
  | arrow : HasType empty t (.arrow a b) → Halts t →
      (∀ s, N a s → N b (.app t s)) → N (.arrow a b) t
```

하지만 Lean은 이 정의를 거부한다.

    error: (kernel) arg #6 of 'PLF.Norm.N.arrow' has a non positive occurrence of the datatypes being declared

이 정의는 귀납적 정의의 _엄격 양성 조건(strict positivity requirement)_을 위반한다. 정의하고 있는 타입이
생성자 인자의 타입에서 화살표 왼쪽에 나타나면 안 된다는 조건이다. 여기서는 가설
`∀ s, N a s → N b (.app t s)` 안의 `N a s`가 문제다. 이 가설이 6번 인자인 까닭은 Lean이 암시적 인자 `t`, `a`,
`b`까지 세기 때문이다. 생성자 인자들을 구분하는 가장 바깥쪽 화살표는 검사 대상이 아니다. 그것까지 세면
진정으로 귀납적인 성질을 하나도 정의할 수 없다. 이 조건이 필요한 이유는 양성이 아닌 정의를 제한 없이 허용하면
논리가 모순되기 때문이다. 그런 정의 가운데 일부로는 `False`를 증명할 수 있다. 여기서 정의하려는 관계 자체는
문제가 없을지 몰라도 Lean의 양성 검사를 통과하지 못한다.

다행히 명제를 돌려주는 재귀 함수로는 `N`을 정의할 수 있다. 재귀는 타입에 대해 일어난다. `N (.arrow a b) t`는
`N a`와 `N b`를 호출하며 `a`와 `b`는 모두 `.arrow a b`보다 구조적으로 작다. `N b (.app t s)`에서처럼 항 인자는
커질 수도 있지만 문제가 되지 않는다.

#### 연습문제: 별 3개, 표준, 특히 유용 (N_products)

이 정의에서 곱 타입의 경우가 왜 이런 모양이어야 하는지 설명해 보자. `t`의 두 사영이 각각 해당 타입의 집합에
속하면 `t`는 `N (.prod a b)`에 속한다.

참고. 올바른 정의는 하나가 아니다. 예를 들어 `t`가 `N a`와 `N b`에 속하는 두 값의 쌍으로 환원된다고 요구할
수도 있다. 뒤의 증명을 할 때 정의를 바꾸면 증명이 어떻게 달라질지 생각해 보자.
-/

def N : Ty → Tm → Prop
  | .bool, t => HasType empty t .bool ∧ Halts t ∧ True
  | .arrow a b, t => HasType empty t (.arrow a b) ∧ Halts t ∧
                     ∀ s, N a s → N b (.app t s)
  | .prod a b, t => HasType empty t (.prod a b) ∧ Halts t ∧
                    (N a (.fst t) ∧ N b (.snd t))

/-!
세 경우의 모양은 모두 같다. 타입에 관한 사실, `Halts t`의 증명, 타입에 따라 달라지는 조건이 차례로 나온다.
`bool`에서는 마지막 조건이 `True`다.

이 정의에서 곧바로 두 사실이 따라온다. 어떤 `N_a`의 원소든 값에 도달해 멈추며, 타입이 `a`인 닫힌 항이다. `N`의
정의는 타입의 모양을 알아야 계산되므로 증명은 `cases a`로 시작한다.
-/

theorem N_halts {a : Ty} {t : Tm} (h : N a t) : Halts t := by
  cases a <;> exact h.2.1

theorem N_typable_empty {a : Ty} {t : Tm} (h : N a t) : HasType empty t a := by
  cases a <;> exact h.1

/-!
### 환원해도 `N_a` 소속 여부는 변하지 않는다

정규화 증명에서 중요한 `N_a`의 또 다른 성질은 `N_a` 소속 여부가 환원에 대해 _불변_이라는 점이다. 이 성질은
양방향 모두 필요하다. `N_a`의 항을 한 단계 환원해도 `N_a`에 남고, 반대로 한 단계 환원한 결과가 `N_a`에 속하면
원래 항도 `N_a`에 속한다. 따라서 이어지는 환원 과정에서 한 항이 `N_a`에 속하면 다른 모든 타입이 올바른 항도
`N_a`에 속한다. 이를 이용해 타입이 올바른 추상화가 실제로 `N_a`에 속함을 보인다.

이 보조정리는 앞에서 다룬 `step_preserves_halting`과 비슷하다. 다만 타입의 구조를 본질적으로 이용하므로
증명은 더 복잡하다. 각 방향을 타입 `a`에 대한 귀납법으로 증명한다.

`N_a`에 계속 속하려면 우선 타입이 `a`로 유지되어야 한다. 순방향에서는 통상적인 타입 보존성으로 이 조건을
얻는다. 곱 타입의 경우는 연습문제로 남긴다.

#### 연습문제: 별 3개, 표준 (step_preserves_N)
-/

theorem step_preserves_N (step : Step t u) (h : N a t) : N a u := by
  induction a generalizing t u with
  | bool =>
    obtain ⟨ht, halts, _⟩ := h
    exact ⟨preservation ht step, (step_preserves_halting step).1 halts, trivial⟩
  | arrow a b _ ihb =>
    obtain ⟨ht, halts, happ⟩ := h
    refine ⟨preservation ht step, (step_preserves_halting step).1 halts, ?_⟩
    intro s hs
    exact ihb (.app₁ step) (happ s hs)
  | prod a b iha ihb => sorry -- 여기에 작성한다.

/-!
여러 단계로 일반화하는 것은 간단하다.
-/

theorem multistep_preserves_N (steps : Multi Step t u) (h : N a t) : N a u := by
  induction steps with
  | refl => exact h
  | step _ _ _ hs _ ih => exact ih (step_preserves_N hs h)

/-!
역방향에서는 한 단계 환원하기 _전_에 `t`의 타입이 `a`였다는 사실을 가정으로 추가해야 한다. 이 언어에서는
StlcProp 장에서 보았듯이 _주제 확장(subject expansion)_이 성립하지 않기 때문이다.

#### 연습문제: 별 4개, 표준, 특히 유용 (step_preserves_N')
-/

theorem step_preserves_N' (ht : HasType empty t a) (step : Step t u) (h : N a u) : N a t := by
  sorry

theorem multistep_preserves_N' (hs : Multi Step t u) (ht : HasType empty t a) (h : N a u) :
    N a t := by
  induction hs with
  | refl => exact h
  | step _ _ _ step _ ih => exact step_preserves_N' ht step (ih (preservation ht step) h)

/-!
### 두 번째 증명 시도

`N_halts`에 따르면 정규화를 증명하려면 타입 `a`를 갖는 모든 닫힌 항이 `N_a`의 원소임을 보이면 된다. 이번에도
타이핑 유도에 귀납법을 적용해 보자. 결국 다시 막히겠지만, 어디서 실패하는지 살펴보면 다음 증명의 실마리가
보인다.
-/

def typable_N_try1 : Prop := ∀ t a, HasType empty t a → N a t

/-!
이번에 막히는 곳은 앞서와 달리 `abs`의 경우다. `app`의 경우는 `N`의 정의에서 바로 따라온다.
-/

example (hf : N (.arrow a b) f) (ht : N a t) : N b (.app f t) := hf.2.2 t ht

/-!
`abs`의 경우에는 `N (.arrow a b) (.abs x a body)`를 보여야 한다. 처음 두 부분은 쉽다. 셋째 부분을 위해 `N a s`를
만족하는 항 `s`를 잡자. 알고 있는 사실부터 짚어 보면, 우선 `s`가 어떤 값 `v`로 환원된다. 환원해도 `N` 소속
여부가 변하지 않으므로 `v`도 `N_a`에 속한다. 또 목표에 있는 함수 적용은 치환으로 환원되며 타입도 올바르다.
따라서 환원을 거슬러도 `N` 소속 여부가 변하지 않는다는 성질을 써서 목표를 단순화할 수 있다. 끝에 남는 것은
가설 `stuck`으로 표시했다.
-/

example (right : ∀ {v t t'}, Value v → Multi Step t t' → Multi Step (.app v t) (.app v t'))
    (hb : HasType (bind empty x a) body b)
    (stuck : ∀ v, Value v → N a v → N b (subst x v body)) :
    N (.arrow a b) (.abs x a body) := by
  refine ⟨.abs hb, value_halts .abs, ?_⟩
  intro s hs
  obtain ⟨v, steps, hv⟩ := N_halts hs
  have hNv : N a v := multistep_preserves_N steps hs
  have reduces : Multi Step (.app (.abs x a body) s) (subst x v body) :=
    multi_trans _ _ _ _ (right .abs steps) (multi_single _ _ _ (.beta hv))
  have ht : HasType empty (.app (.abs x a body) s) b := .app (.abs hb) (N_typable_empty hs)
  apply multistep_preserves_N' reduces ht
  exact stuck v hv hNv

/-!
하지만 `stuck`을 증명할 방법이 없다. `body`가 `N`에 속한다고 알았다면, N에 속하는 본문에 N에 속하는 항을
치환한 결과도 N에 속하리라는 기대가 그럴듯하다. `body`는 원래 항의 부분항이므로 귀납 가설에서 유용한 사실을
얻을 수도 있을 것 같다. 그러나 귀납 가설은 전혀 쓸모가 없다. `generalize hΓ : empty = Γ at ht`를 쓰고 나면
귀납 가설은 다음과 같다.

    empty = bind empty x a → N b body

이 가설의 전제는 거짓이다. 결론 `N b body`에도 문제가 있다. `N`의 항은 모두 닫혀 있어야 하는데 `body`에는
`x`가 자유롭게 나타날 수 있다. 따라서 열린 항도 다루도록 귀납 가설을 한 번 더 일반화해야 한다.
-/

/-!
### 항을 닫는 다중 치환과 구체화

이번 시도가 보여 준 것은 `typable_N`의 명제를 세우고 증명하려면 한 번 더 일반화해야 한다는 점이다. 귀납법으로
`λx:a. t`가 `N_(a→b)`에 속함을 보이려면, 귀납 가설을 적용해 `t`가 `N_b`에 속함을 보여야 할 것이다. 하지만
`N_b`는 _닫힌_ 항들의 집합이고 `t`에는 `x`가 자유롭게 나타날 수 있어 이 주장은 맞지 않는다.

이를 해결하기 위해 귀납 가설을 일반화하는 표준적인 방법을 쓴다. 하나의 닫힌 항에 대한 명제에서 출발해, N을
만족하는 값들을 열린 항 `t`에 대입하여 얻는 모든 닫힌 _인스턴스_를 다루도록 한다. 보조정리를 비형식적으로 쓰면
다음과 같다.

`x₁:a₁,...,xₙ:aₙ ⊢ t : a`이고 값 `v₁,...,vₙ`이 각각 `N a₁ v₁`, `N a₂ v₂`, …, `N aₙ vₙ`을 만족하면
`N a ([xₙ:=vₙ]...[x₂:=v₂][x₁:=v₁]t)`가 성립한다. 치환은 `x₁`부터 한다.

타이핑 유도 `x₁:a₁,...,xₙ:aₙ ⊢ t : a`에 귀납법을 적용해 증명한다. 가장 눈여겨볼 경우는 추상화다.

보조정리의 명제와 증명을 형식화하기 전에 항 `t`에 _여러_ 치환을 적용하고 타입 문맥을 _여러 번_ 확장하는 데
필요한 다소 번거로운 정의를 마련해야 한다. 특히 치환의 순서와 서로에게 미치는 영향을 정확히 정해야 한다. 종이
위의 비형식적 증명에서는 자주 생략하지만 Lean에서는 건너뛸 수 없다. 여기서는 닫힌 항으로 치환하므로 다른
치환으로 이미 집어넣은 항이 변할 걱정은 없다. 그래도 치환의 _순서_는 중요하다. `x₁,...,xₙ`에 같은 이름이 여러
번 나오면서 서로 다른 `vᵢ`와 `aᵢ`에 대응할 수 있기 때문이다.

이를 정확히 하기 위해 리스트를 쓰고, 이름이 겹치면 앞쪽에 있는 바인딩이 효력을 갖게 한다. 타입 문맥은 리스트의
오른쪽 끝에서 왼쪽으로 확장하고 치환은 왼쪽에서 오른쪽으로 적용한다. 이 두 순서가 맞물리는 모습을 예로 보자.
타입의 리스트가 `[..., (y, bool), ..., (y, bool × bool), ...]`이고 대응하는 치환의 리스트가
`[..., (y, tru), ..., (y, (fls, fls)), ...]`라고 하자. 문맥을 오른쪽부터 확장하므로 `y`를 `bool`에 묶는 바인딩이
`bool × bool`에 묶는 바인딩을 가린다. 치환은 왼쪽부터 하므로 `y`에 `tru`가 먼저 들어가고, 나중에 `y`에
`(fls, fls)`를 치환해도 바뀌는 것이 없다. 따라서 치환이 항의 타입을 올바르게 보존한다.

이 순서를 염두에 두고 다음 정의를 살펴보자.

치환들의 리스트를 _환경_이라 부르고, 이 리스트의 치환을 차례로 적용한 결과를 _다중 치환_이라고 한다.
-/

abbrev Env := List (String × Tm)

def msubst : Env → Tm → Tm
  | [], t => t
  | (x, s) :: rest, t => msubst rest (subst x s t)

/-!
타입 문맥을 여러 차례 확장할 때도 비슷한 장치가 필요하다. (변수, 타입) 쌍의 리스트를 _타입 할당_이라 부른다.
이는 지금까지 사용한 `Context` 타입의 함수보다 타입 문맥을 더 구체적으로 표현한다. 문맥을 함수로 표현하면 많은
경우 간단하지만, 정의역을 열거하거나 그 위에서 귀납법을 쓸 수 없다는 단점이 있다. 반면 타입 할당에는 귀납법을
쓸 수 있고, 이 성질은 뒤에서 유용하다.
-/

abbrev TypeAssignment := List (String × Ty)

def mupdate (Γ : Context) : TypeAssignment → Context
  | [] => Γ
  | (x, a) :: rest => bind (mupdate Γ rest) x a

/-!
타입 할당 `c`는 `mupdate empty c`라고 쓰면 타입 문맥으로 쉽게 변환된다. `y`에 대한 바인딩이 둘인 예는 위에서
설명한 대로 동작한다.
-/

example : mupdate empty [("y", .bool), ("y", .prod .bool .bool)] "y" = some .bool := rfl
example : msubst [("y", .tru), ("y", .pair .fls .fls)] (.var "y") = .tru := rfl

/-!
마지막으로 타입 할당과 값 환경을 짝짓는다. 둘의 정의역이 같고 대응하는 타입과 값이 주어진 관계를 만족하는 짝을
_구체화(instantiation)_라고 한다. 구체화의 여러 성질은 어떤 관계를 골랐는지와 무관하므로 임의의 타입 색인 술어
`R`을 매개변수로 둔다. 이렇게 하면 이 장 뒤쪽에서 `N` 이외의 논리적 술어에도 같은 정의와 성질을 사용할 수
있다. 우리가 관심을 두는 것은 닫힌 항에 대해서만 성립하는 술어다. `Instantiation`의 정의에서는 이를 요구하지
않고, 이 조건이 필요한 보조정리에서 `RClosed R`의 증명을 가설로 받는다.
-/

def RClosed (R : Ty → Tm → Prop) := ∀ {a t}, R a t → Closed t

inductive Instantiation (R : Ty → Tm → Prop) : TypeAssignment → Env → Prop where
  | nil : Instantiation R [] []
  | cons : Value v → R a v → Instantiation R c e → Instantiation R ((x,a)::c) ((x,v)::e)

/-!
이제 이 정의들로부터 여러 성질을 증명한다.

#### 치환에 관한 추가 성질

먼저 보통의 단일 치환에 관한 보조정리 몇 개가 더 필요하다. 이 정리들은 뒤에서 단일 치환과 다중 치환의 순서를
어떻게 바꿀 수 있는지 보일 때 쓰인다.

#### 연습문제: 별 3개, 표준, 선택 (vacuous_substitution)

자유롭게 나타나지 않는 변수에 치환을 적용해도 항이 변하지 않음을 보이라.
-/

theorem vacuous_substitution (hf : ¬freeIn x t) (u : Tm) : subst x u t = t := by sorry

/-!
닫힌 항에 치환을 적용해도 항은 변하지 않는다.
-/

theorem subst_closed (hc : Closed t) (x : String) (u : Tm) : subst x u t = t :=
  vacuous_substitution (hc x) u

/-!
#### 연습문제: 별 3개, 표준, 선택 (subst_not_afi)

변수를 닫힌 항으로 치환하고 나면 그 변수가 더 이상 자유롭게 나타나지 않음을 보이라. `t`에 대한 귀납법으로
증명한다.
-/

theorem subst_not_afi (hc : Closed v) : ¬freeIn x (subst x v t) := by sorry

/-!
같은 변수에 두 번 치환해도 첫 치환의 결과는 달라지지 않는다.
-/

theorem duplicate_subst (hc : Closed v) : subst x u (subst x v t) = subst x v t :=
  vacuous_substitution (subst_not_afi hc) u

/-!
#### 연습문제: 별 3개, 표준 (swap_subst)

서로 다른 두 변수에 닫힌 항을 치환할 때는 순서를 바꿔도 결과가 같다. 다음 증명을 완성하라.
-/

theorem swap_subst (hne : x ≠ y) (hv : Closed v) (hw : Closed w) :
    subst y w (subst x v t) = subst x v (subst y w t) := by
  induction t with
  | var z =>
    by_cases hx : x = z
    · subst z
      simp [subst, Ne.symm hne, subst_closed hv]
    · by_cases hy : y = z
      · subst z
        simp [subst, hne, subst_closed hw]
      · simp [subst, hx, hy]
  | _ => sorry -- 여기에 작성한다.

/-!
#### 다중 치환의 성질

치환에 쓰는 항이 모두 닫혀 있으면 `msubst`를 `subst` 안으로 분배할 수 있다. 다만 다중 치환에 같은 변수 이름이
여러 번 등장할 수 있으므로 우변의 환경을 조정해야 한다. `remove x env`는 `x`에 대한 항목을 모두 뺀다. 술어
`ClosedEnv env`는 환경에 들어 있는 모든 항이 닫혀 있다는 뜻이다.
-/

def ClosedEnv (env : Env) := ∀ p ∈ env, Closed p.2

def remove (x : String) (env : Env) : Env :=
  env.filter fun entry => entry.1 != x

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (msubst_subst)

`e`에 대한 귀납법으로 다음 증명을 완성하라. 앞에서 증명한 치환 보조정리를 활용해 보라.
-/

theorem msubst_subst (hv : Closed v) (he : ClosedEnv e) :
    msubst e (subst x v t) = subst x v (msubst (remove x e) t) := by sorry

/-!
닫힌 항에 다중 치환을 적용하면 원래 항을 그대로 얻는다.
-/

theorem msubst_closed (hc : Closed t) (e : Env) : msubst e t = t := by
  induction e with
  | nil => rfl
  | cons p e ih => simpa [msubst, subst_closed hc] using ih

/-!
다음 보조정리들은 `msubst`가 각 형태의 항에 어떻게 분배되는지 보여 준다. 증명은 간단하다.
-/

theorem msubst_abs (env : Env) (x : String) (a : Ty) (body : Tm) :
    msubst env (.abs x a body) = .abs x a (msubst (remove x env) body) := by
  induction env generalizing body with
  | nil => rfl
  | cons pair tail ih =>
    rcases pair with ⟨y, v⟩
    by_cases heq : y = x
    · subst y
      simpa [msubst, subst, remove] using ih body
    · simpa [msubst, subst, remove, heq] using ih (subst y v body)

/-!
#### 연습문제: 별 2개, 표준, 특히 유용 (msubst_app)
-/

theorem msubst_app (e : Env) (t₁ t₂ : Tm) :
    msubst e (.app t₁ t₂) = .app (msubst e t₁) (msubst e t₂) := by sorry

/-!
아래 핵심 보조정리에서 조건식과 곱의 경우를 완성하려면 나머지 항 생성자에도 비슷한 결과가 필요하다. 증명은
`msubst_app`과 거의 같다.

#### 구체화의 일반적인 성질

이 성질들은 닫힌 항에 대한 술어 `R`로 무엇을 골랐는지에 의존하지 않으며 증명도 간단하다.

#### 연습문제: 별 3개, 표준, 특히 유용 (instantiation_msubst)

`R`의 구체화가 제공하는 다중 치환을 타입 `a`인 변수에 적용하면 `R a t`를 만족하는 항 `t`를 얻는다.
-/

theorem instantiation_msubst (hr : RClosed R) (inst : Instantiation R c e)
    (lookup : mupdate empty c x = some a) : R a (msubst e (.var x)) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (instantiation_env_closed)

구체화의 환경은 항상 닫혀 있다.
-/

theorem instantiation_env_closed (hr : RClosed R) (inst : Instantiation R c e) : ClosedEnv e := by
  sorry

/-!
### `N` 구체화의 성질

치환이 타입을 보존한다는 핵심 보조정리를 `N`의 구체화로 확장할 수 있다. 먼저 `N`은 닫힌 항에 대해서만
성립한다.
-/

theorem N_closed : RClosed N := fun h => typable_empty_closed (N_typable_empty h)

/-!
#### 연습문제: 별 3개, 표준 (N_instantiation_preserves_typing)
-/

theorem N_instantiation_preserves_typing (inst : Instantiation N c e)
    (ht : HasType (mupdate Γ c) t a) : HasType Γ (msubst e t) a := by sorry

/-!
### 다단계 환원의 합동 보조정리

#### 연습문제: 별 2개, 표준, 특히 유용 (multistep_App2)

함수 적용에서 오른쪽 항을 환원할 수 있으면 적용식 전체도 환원할 수 있다.
-/

theorem multistep_App2 (h : Value v) (steps : Multi Step t t') :
    Multi Step (.app v t) (.app v t') := by sorry

/-!
아래 핵심 보조정리에서 조건식과 곱의 경우를 완성하려면 비슷한 보조정리가 필요하다. 증명은 거의 같으므로
필요할 때마다 추가하라.

### `N`으로 증명 마무리하기

#### 연습문제: 별 5개, 표준, 특히 유용 (typable_N)

이제 핵심 보조정리를 증명할 차례다. 조건식과 곱의 경우는 직접 완성하라.

`induction`을 적용하기 전에 가설의 형태를 조금 일반화해야 한다. 문맥은 변수 `Γ`와 등식 `hΓ`로 바꾸고, 귀납
가설은 `c`와 `e`에 대해 일반화한다. `abs`의 경우가 증명되는 것은 바로 이 일반화 덕분이다. 이 경우에는 인자
`s`의 값 `v`로 환경을 확장하고, 타입 할당 `(x, a) :: c`와 환경 `(x, v) :: e`로 본문에 대한 귀납 가설을 쓴다.
`msubst_abs`와 `msubst_subst`에 따르면 `beta` 단계의 결과는 정확히 `msubst ((x, v) :: e) body`다.
-/

theorem typable_N (ht : HasType (mupdate empty c) t a) (inst : Instantiation N c e) :
    N a (msubst e t) := by
  generalize hΓ : mupdate empty c = Γ at ht
  induction ht generalizing c e with
  | var hx =>
    subst hΓ
    exact instantiation_msubst N_closed inst hx
  | @abs Γ x a body b hb ih =>
    subst hΓ
    have habs : HasType empty (msubst e (.abs x a body)) (.arrow a b) :=
      N_instantiation_preserves_typing inst (.abs hb)
    refine ⟨habs, ?_, ?_⟩
    · rw [msubst_abs]
      exact value_halts .abs
    · intro s hs
      obtain ⟨v, steps, hv⟩ := N_halts hs
      have hNv : N a v := multistep_preserves_N steps hs
      apply multistep_preserves_N' (u := msubst ((x, v) :: e) body)
      · -- 적용은 본문에 값을 치환한 항으로 축약된다.
        rw [msubst_abs, msubst,
          msubst_subst (N_closed hNv) (instantiation_env_closed N_closed inst)]
        exact multi_trans _ _ _ _ (multistep_App2 .abs steps) (multi_single _ _ _ (.beta hv))
      · -- 적용의 타입이 올바르다.
        exact .app habs (N_typable_empty hs)
      · -- 본문에 값을 치환한 항은 `N`에 속한다.
        exact ih (.cons hv hNv inst) rfl
  | app _ _ ihf iha =>
    rw [msubst_app]
    exact (ihf inst hΓ).2.2 _ (iha inst hΓ)
  | _ => sorry -- 여기에 작성한다.

/-!
마지막으로 다음 정리를 얻는다. 닫힌 항은 타입 할당과 환경이 모두 비어 있는 특수한 경우다. `msubst [] t`를
계산하면 `t`가 된다.
-/

theorem normalization (ht : HasType empty t a) : Halts t :=
  N_halts (typable_N (c := []) (e := []) ht .nil)

/-!
## 논리적 술어로 증명하는 타입 안전성 (선택)

여기서는 단순 타입 람다 계산의 타입 안전성을 증명하면서 논리적 술어를 활용하는 방법을 더 살펴본다.
StlcProp에서 배운 진행성과 보존성에 기초한 표준 증명과는 접근이 상당히 다르다. 먼저 항에 대한 논리적 술어로
_의미론적_ 타입 안전성을 정의한다. 이 술어를 만족하면 평가 도중 막힐 수 없다는 성질이 곧바로 따라온다. 그런
다음 구문적으로 타입이 올바른 항이 이 술어를 만족함을 증명한다.

증명의 큰 흐름은 정규화 증명과 비슷하다. 기술적인 세부 사항은 조금 달라도, 이번에도 논리적 술어의 정의 덕분에
함수와 불리언, 쌍에 관해 더 강한 귀납 가설을 얻는다. 열린 항을 다룰 때는 이 장 앞부분에서 마련한 다중 치환과
구체화를 다시 쓸 수 있다. 증명을 따라가며 빈 부분을 채워 보면 논리적 술어와, 더 일반적으로는 논리적 관계를
어떻게 활용하는지 더 깊이 이해할 수 있다.

이 증명은 ‘의미론적 타입 부여’라는 개념도 소개한다. 의미론적으로는 구문적 타입을 부여할 수 없는 여러 항에도
타입을 줄 수 있다. 아래에서 예를 살펴본다. STLC의 의미론적 안전성 증명은 진행성과 보존성을 활용하는 표준
구문론적 증명보다 확실히 복잡하다. 하지만 Rust처럼 _안전하지 않은_ 계산을 캡슐화할 수 있는 복잡한 실제
언어로는 더 쉽게 일반화할 수도 있다. 그런 언어는 이 장의 범위를 벗어난다.

먼저 항이 _안전하다_는 말, 곧 평가가 결코 막히지 않는다는 말의 뜻을 간단히 정의하자.
-/

def Safe (t : Tm) := ∀ u, Multi Step t u → IsNormalForm Step u → Value u

/-!
### 첫 번째 증명 시도

궁극적인 목표는 구문적으로 타입이 올바른 항이 모두 이 의미에서 안전함을 보이는 것이다. 진행성과 보존성을
번갈아 적용해 증명할 수 있다는 것은 이미 안다. 이번에도 직접 귀납 증명을 시도하면서 논증이 어디에서 막히는지
살펴보자.

이 시도에서는 따로 증명해 둔 보존성을 사용한다. 따라서 이 정리는 한 번에 한 단계만 다루는 진행성 보조정리
대신, 정규형에 이르는 전체 환원열을 다루는 정리로 볼 수 있다.
-/

def type_soundness_try1 : Prop := ∀ t a, HasType empty t a → Safe t

/-!
앞에서처럼 문맥을 일반화한 다음 타이핑 유도에 귀납법을 적용한다. 문맥이 비어 있으므로 `var`의 경우는
불가능하다. `abs`의 경우 항이 이미 값이어서 더 진행할 수 없으므로 바로 성립한다.

`app`의 경우가 어렵다. `.app f t ⟶* u`이고 `u`가 정규형이라고 하자. `u`가 값이 되려면 환원열 어딘가에서 `beta`
규칙을 써야 한다. 그렇지 않으면 어떤 적용식에서 멈추고, 적용식은 결코 값이 아니다. 그 규칙을 적용하려면 `f`는
추상화 항으로, `t`는 값으로 환원되어야 한다. 이 두 사실은 조금 수고하면 보일 수 있다.

    먼저 환원열을 분석하면 `u`에 이르는 도중에 `app₁`을 0번 이상 적용하여 `f`가 정규형에 도달해야 함을 알 수
    있다. 아래의 가설 `inv₁`이다. 환원열에 대한 귀납법으로 증명할 수 있으며 뒤에서 `norm_App1`로 증명한다.

    첫 번째 귀납 가설에 따르면 이 정규형은 값이어야 한다. 보존성에 따라 이 값의 타입은 함수 타입이고, 함수
    타입인 값은 반드시 추상화 항이다.

    이제 남은 환원열을 분석하면 `u`에 이르는 도중에 `app₂`를 0번 이상 적용하여 `t`가 정규형에 도달해야 함을 알
    수 있다. 이것이 가설 `inv₂`이며 아래 연습문제 `norm_App2`에 해당한다. 두 번째 귀납 가설에 따르면 이
    정규형은 값이어야 한다.

    이제야 `beta`를 적용하는 데 필요한 사실이 모두 모였다.
-/

example (hf : HasType empty f (.arrow a b)) (ihf : Safe f) (iha : Safe t)
    (inv₁ : ∃ w, Multi Step f w ∧ IsNormalForm Step w ∧ Multi Step (.app w t) u)
    (inv₂ : ∀ {v}, Value v → Multi Step (.app v t) u →
      ∃ w, Multi Step t w ∧ IsNormalForm Step w ∧ Multi Step (.app v w) u) :
    ∃ x body v, Value v ∧ Multi Step (.app (.abs x a body) v) u ∧
      Step (.app (.abs x a body) v) (subst x v body) := by
  obtain ⟨f', stepsf, normalf, rest⟩ := inv₁
  have hvf : Value f' := ihf f' stepsf normalf
  have htf : HasType empty f' (.arrow a b) := multistep_preserves_typing stepsf hf
  have habs : ∃ x body, f' = .abs x a body := by
    cases htf <;> cases hvf
    exact ⟨_, _, rfl⟩
  obtain ⟨x, body, rfl⟩ := habs
  obtain ⟨v, stepst, normalt, rest⟩ := inv₂ .abs rest
  have hv : Value v := iha v stepst normalt
  exact ⟨x, body, v, hv, rest, .beta hv⟩

/-!
그러나 `body`의 동작에 관해 알려 주는 귀납 가설이 없다. `subst x v body`에 관해서는 더더욱 알 수 없다. 이 항은
원래 항의 구문적 부분항조차 아니다. 따라서 이 경우의 증명은 여기에서 막힌다. 나머지 경우는 모두 증명할 수
있다.

### 술어 `St`와 `Sv`

방금 막힌 지점을 보면 적절한 인자를 치환한 뒤 추상화의 _본문_이 어떻게 동작하는지까지 알려 주는 더 강한 귀납
가설이 필요하다. 정규화 증명과 비슷한 상황이므로 이번에도 논리적 술어를 사용한다.

앞에서처럼 논리적 술어 `St`는 타입을 지표로 삼아 항에 대해 정의한다. `St`를 만족하는 항은 안전해야 한다. 여기에
더해, 그 항이 추상화로 평가된다면 그 추상화를 안전한 값에 적용한 결과도 안전해야 하며, 이후에도 같은 조건이
이어진다. 쌍도 같은 방식으로 생각할 수 있다. 이렇게 ‘강한 의미에서 안전한’ 값을 나타내기 위해 또 다른 논리적
술어 `Sv`를 도입한다. `St`와 `Sv`의 정의는 서로를 가리키므로 다음과 같이 쓰고 싶을 것이다.
-/

namespace Interleaved

mutual
def St (a : Ty) (t : Tm) : Prop :=
  ∀ u, Multi Step t u → IsNormalForm Step u → Sv a u

def Sv : Ty → Tm → Prop
  | .bool, t => Closed t ∧ (t = .tru ∨ t = .fls)
  | .arrow a b, t => Closed t ∧ ∃ x body, t = .abs x a body ∧ ∀ s, Sv a s → St b (subst x s body)
  | .prod a b, t => Closed t ∧ ∃ s u, t = .pair s u ∧ Sv a s ∧ Sv b u
end

end Interleaved

/-!
Lean은 이 정의를 받아들이지만 타입에 대한 구조적 재귀로 처리하지는 않는다. `St a t`가 더 작은 타입이 아니라
_같은_ 타입 `a`에서 `Sv`를 호출하기 때문이다. `St`에 `termination_by structural a`를, `Sv`에
`termination_by structural a => a`를 붙여 구조적 재귀를 강제하면 `failed to infer structural recursion`이라는
오류가 난다. 이런 절이 없으면 Lean은 대신 정초 재귀(well-founded recursion)를 쓴다. 이렇게 정의한 함수는
계산만으로 펼쳐지지 않는다. 예를 들어 다음 등식은 `rfl`로 증명되지 않는다.

    Interleaved.Sv .bool t = (Closed t ∧ (t = .tru ∨ t = .fls))

그래서 쓸 때마다 `Sv`의 등식으로 다시 써야 한다. 이를 피하려고 흔히 쓰는 방법은 `Sv` 안에서 `St`를 호출하는
자리에 그 정의를 직접 풀어 쓰는 것이다. 그러면 `Sv`의 모든 재귀 호출이 더 작은 타입에서 일어나 구조적 재귀가
되고, 증명에서 가설 `h : Sv .bool t`를 `h.1`과 `h.2`로 바로 분해할 수 있다.

#### 연습문제: 별 3개, 표준, 특히 유용 (Sv_products)

이 정의에서 곱 타입의 경우를 설명하고 `N`의 곱 타입 경우와 비교해 보자. 여기서는 왜 `t` 자체가 쌍이라고
요구할 수 있을까?
-/

def Sv : Ty → Tm → Prop
  | .bool, t => Closed t ∧ (t = .tru ∨ t = .fls)
  | .arrow a b, t => Closed t ∧ ∃ x body, t = .abs x a body ∧
                     ∀ s, Sv a s → ∀ u, Multi Step (subst x s body) u →
                       IsNormalForm Step u → Sv b u
  | .prod a b, t => Closed t ∧ ∃ s u, t = .pair s u ∧ Sv a s ∧ Sv b u

def St (a : Ty) (t : Tm) := ∀ u, Multi Step t u → IsNormalForm Step u → Sv a u

/-!
두 정의는 같은 술어를 나타낸다.
-/

theorem interleaved_Sv_iff (a : Ty) (t : Tm) : Interleaved.Sv a t ↔ Sv a t := by
  induction a generalizing t with
  | bool => simp only [Interleaved.Sv, Sv]
  | arrow a b iha ihb => simp only [Interleaved.Sv, Interleaved.St, Sv, iha, ihb]
  | prod a b iha ihb => simp only [Interleaved.Sv, Sv, iha, ihb]

/-!
`Sv a`와 `St a`를 각각 타입 `a`의 ‘값 해석’과 ‘항 해석’(또는 ‘식 해석’)이라고도 한다. 이 두 술어는 그 타입의
원소가 _동작해야 하는 방식_을 따르는 값과 항을 나타낸다.

두 술어 모두 구문적으로 타입이 올바르다는 조건을 요구하지 않는다. 논리적 술어를 쓰는 증명에서는 드문 선택이지만,
새로운 원리에서 출발해 타입 안전성을 증명하려는 지금의 목적에 맞는다. 타입이 올바르다는 조건을 넣어도 증명할
수는 있다. 다만 보존성을 증명할 때 핵심이 되는 `substitution_preserves_typing` 보조정리가 필요해진다. 여기서
택한 방법에는 진행성도 보존성도 필요하지 않다.

다만 `Sv`에 속하는 항은 닫혀 있어야 한다는 조건을 명시한다. `St`에도 같은 조건을 넣어도 증명은 성립하지만 얻는
이점은 없다.

먼저 이 정의들에서 곧바로 따라오는 몇 가지 성질을 살펴보자.

#### 연습문제: 별 2개, 표준 (Sv_val)

`Sv`에 속하는 항은 모두 값임을 증명하라.
-/

theorem Sv_val {a : Ty} {t : Tm} (h : Sv a t) : Value t := by
  induction a generalizing t with
  | bool => rcases h.2 with rfl | rfl <;> constructor
  | arrow a b ih₁ ih₂ =>
      obtain ⟨x, body, rfl, _⟩ := h.2
      exact .abs
  | prod a b ih₁ ih₂ =>
      obtain ⟨s, u, rfl, hs, hu⟩ := h.2
      exact .pair (ih₁ hs) (ih₂ hu)

/-!
`Sv`에 속하는 항은 `St`에도 속한다. 값은 한 단계도 환원되지 않으므로 값에서 도달하는 항은 자기 자신뿐이다.
-/

theorem Sv_St (h : Sv a t) : St a t := by
  intro u steps _
  cases steps with
  | refl => exact h
  | step _ _ _ hs _ => exact False.elim (value_normal (Sv_val h) ⟨_, hs⟩)

/-!
이제 `St`로 안전성을 표현할 수 있다. 이를 `St`의 ‘적절성’ 정리라고도 한다.
-/

theorem St_safe {a : Ty} {t : Tm} (h : St a t) : Safe t :=
  fun u steps normal => Sv_val (h u steps normal)

/-!
정규화 증명에서처럼 열린 항을 다루려면 항을 닫아 주는 치환을 정의해야 한다. `N`에서 쓴 구체화를 `Sv`에도 그대로
적용할 수 있다. `Sv_closed`의 타입은 정의를 펼치면 `RClosed Sv`와 같으므로 `RClosed Sv`의 증명이 필요한 자리에
그대로 넘길 수 있다.
-/

theorem Sv_closed {a : Ty} {t : Tm} (h : Sv a t) : Closed t := by
  cases a <;> exact h.1

/-!
### 의미론적 타입 부여

핵심 결과를 간결하게 쓰기 위해 임의의 열린 항에 대해 ‘의미론적 타입’을 정의하고 비형식적으로 `Γ ⊨ t : a`라고
쓴다. 이제 목표는 `Γ ⊢ t : a`이면 `Γ ⊨ t : a`임을 증명하는 것이다. 정의에서는 `Γ`를 나타내는 모든 타입 할당
`c`와 `c`를 구체화하는 모든 환경 `e`를 다룬다.
-/

def HasSemanticType (Γ : Context) (t : Tm) (a : Ty) :=
  ∀ c, Γ = mupdate empty c → ∀ e, Instantiation Sv c e → St a (msubst e t)

/-!
#### 의미론적 타입 부여의 예

구문적으로 타입이 올바르면 의미론적으로도 올바르다는 것을 증명하기 전에 역도 성립하는지 생각해 보자. 두 타입
판정은 정확히 일치할까? 다음 두 예에서 보듯이 구문적으로는 타입이 올바르지 않아도 올바르게 ‘동작’해서
의미론적으로는 타입이 올바른 항이 있다.
-/

namespace Examples

/-!
먼저 뒤에서 쓸 보조정리 하나를 보자. 빈 문맥을 나타내는 타입 할당을 구체화하는 환경은 빈 리스트뿐이다.
-/

theorem empty_context (h : Instantiation R c e) (hc : mupdate empty c = empty) : e = [] := by
  cases h with
  | nil => rfl
  | @cons v a c e x hv hr hi =>
    have impossible := congrFun hc x
    simp [mupdate, bind, empty] at impossible

/-!
첫 번째 예에서는 조건식의 두 분기의 타입이 다르지만 식은 `bool` 값으로 환원된다. 보조정리 `normal_result`에서는
결정성을 이용한다. `t`가 한 단계에 값 `v`로 환원되면 `t`에서 도달할 수 있는 정규형은 `v`뿐이다.
-/

private theorem normal_result {t v : Tm} (hs : Step t v) (hv : Value v)
    (steps : Multi Step t u) (hn : IsNormalForm Step u) : u = v := by
  cases steps with
  | refl => exact False.elim (hn ⟨v, hs⟩)
  | step t b _ h rest =>
    have eq := step_deterministic t b v h hs
    subst b
    cases rest with
    | refl => rfl
    | step _ _ _ s _ => exact False.elim (value_normal hv ⟨_, s⟩)

theorem hst_ex1 : HasSemanticType empty (.ite .tru .fls (.pair .fls .fls)) .bool := by
  intro c hc e hinst
  obtain rfl := empty_context hinst hc.symm
  intro u steps hn
  have eu := normal_result (t := .ite .tru .fls (.pair .fls .fls)) .ifTrue .fls steps hn
  subst u
  constructor
  · intro x h
    cases h
  · exact .inr rfl

/-!
두 번째 예의 항은 아무리 환원해도 값에 도달하지 않는다. 한 단계 환원하면 자기 자신으로 돌아오기 때문이다. 이
항은 구문적으로 타입이 올바르지 않다. 게다가 정규화 정리에 따르면 변수 바인딩의 타입을 어떻게 골라도 구문적으로
타입이 올바르게 _만들_ 수 없다. 반면 의미론적 타입은 원하는 대로 부여할 수 있다.
-/

def delta : Tm := Tm.abs "x" .bool (.app (.var "x") (.var "x"))

def omega : Tm := Tm.app delta delta

private theorem omega_step : Step omega omega := by
  exact Step.beta (x := "x") (a := .bool) (t := .app (.var "x") (.var "x"))
    (v := delta) Value.abs

private theorem omega_only (steps : Multi Step t u) (eq : t = omega) : u = omega := by
  induction steps with
  | refl => exact eq
  | step t v u h _ ih =>
    subst t
    exact ih (step_deterministic _ _ _ h omega_step)

theorem hst_ex2 (a : Ty) : HasSemanticType empty omega a := by
  intro c hc e hinst
  obtain rfl := empty_context hinst hc.symm
  intro u steps hn
  have eq := omega_only steps rfl
  subst u
  exact False.elim (hn ⟨_, omega_step⟩)

end Examples

/-!
### 치환과 구체화의 추가 성질

이제 구문적 타입 판정에서 의미론적 타입 판정을 이끌어 내는 증명으로 넘어간다. 먼저 증명에 필요한 몇 가지 성질을
준비하자.

먼저 닫힌 항에 대한 임의의 술어의 구체화가 만족하는 성질이 하나 더 필요하다. 타입 할당 `c`와 환경 `e`를 연결하는
구체화가 주어졌다고 하자. `mupdate empty c`에서 `t`의 타입이 올바르면 `t`에 `msubst e`를 적용한 결과는 닫힌
항이다.

#### 연습문제: 별 4개, 표준 (instantiation_closes)

힌트. 귀납 가설을 어떻게 일반화할지 찾고 나면 증명은 비교적 간단하다.
-/

theorem instantiation_closes (hr : RClosed R) (inst : Instantiation R c e)
    (ht : HasType (mupdate empty c) t a) : Closed (msubst e t) := by sorry

/-!
### 다단계 환원에 관한 역전 보조정리

나머지 보조정리는 안전성 증명을 처음 시도하다가 가설 `inv₁`과 `inv₂`로 남겨 두었던 부분에서 나온다. 정규형에
도달하는 다단계 환원 관계를 역으로 분석하는 보조정리가 몇 개 필요하다. 증명은 간단하지만 같은 작업을 여러 번
해야 한다.

먼저 항이 값인지, 한 단계 환원할 수 있는지 판정하는 데 필요한 기본 성질을 보자. Lean에서는 첫 번째 증명에서 보듯
두 성질 모두 배중률 `Classical.em`에서 바로 따라온다. 앞에서 본 함수 `isValue`를 떠올리면 첫 번째 성질을
구성적으로 이해할 수도 있다. 이 함수는 항이 값인지를 계산한다.
-/

theorem value_dec (t : Tm) : Value t ∨ ¬ Value t := Classical.em _

/-!
#### 연습문제: 별 3개, 표준, 특히 유용 (nf_dec)

여기서도 배중률을 쓸 수 있다. 하지만 `t`에 대한 귀납법으로 구성적으로 증명하면 환원 결과 `u`를 어떻게 만드는지
드러나므로 더 배울 점이 많다. 비슷한 경우가 많으니 `<;>` 같은 조합자나 직접 만든 매크로로 증명의 일부를
자동화해 보라.
-/

theorem nf_dec (t : Tm) : IsNormalForm Step t ∨ ∃ u, Step t u := by sorry

/-!
이제 역전 보조정리를 증명할 수 있다. 각 증명은 서로 매우 비슷하다. 이번에도 출발 항 `.app f t`가 변수가
아니므로, 비공개 보조정리에서 임의의 `s`와 등식 `s = .app f t`에 대해 귀납법을 쓴다. `step`의 경우 `nf_dec`로
`f`가 이미 정규형인지 나누어 본다. `f`를 환원할 수 있다면 결정성에 따라 적용식 전체도 바로 그 단계로 환원된
것이다.
-/

private theorem normAppLeft (steps : Multi Step s u) (hn : IsNormalForm Step u) :
    ∀ f t, s = .app f t →
      ∃ w, Multi Step f w ∧ IsNormalForm Step w ∧ Multi Step (.app w t) u := by
  induction steps with
  | refl =>
    intro f t eq
    cases eq
    refine ⟨f, .refl _, ?_, .refl _⟩
    exact fun ⟨_, h⟩ => hn ⟨_, .app₁ h⟩
  | step s v u hs rest ih =>
    intro f t eq
    subst s
    rcases nf_dec f with hnf | ⟨f', hf⟩
    · exact ⟨f, .refl _, hnf, .step _ _ _ hs rest⟩
    · have ev : v = .app f' t := step_deterministic _ _ _ hs (.app₁ hf)
      obtain ⟨w, hfw, hw, hwu⟩ := ih hn f' t ev
      exact ⟨w, .step _ _ _ hf hfw, hw, hwu⟩

theorem norm_App1 (steps : Multi Step (.app f t) u) (hn : IsNormalForm Step u) :
    ∃ w, Multi Step f w ∧ IsNormalForm Step w ∧ Multi Step (.app w t) u :=
  normAppLeft steps hn f t rfl

/-!
#### 연습문제: 별 2개, 표준 (norm_App2)
-/

theorem norm_App2 (steps : Multi Step (.app v t) u) (hv : Value v)
    (hn : IsNormalForm Step u) :
    ∃ w, Multi Step t w ∧ IsNormalForm Step w ∧ Multi Step (.app v w) u := by sorry

/-!
아래의 핵심 증명에서 필요할 때마다 다른 형태의 항에도 비슷한 보조정리를 추가하라.

### 구문적 타입 판정에서 의미론적 타입 판정 도출하기

#### 연습문제: 별 5개, 표준, 특히 유용 (syntactic_type_semantic)

이제 핵심 보조정리를 증명할 차례다. 이번에도 조건식과 곱의 경우는 직접 완성하라.

`abs`의 경우 `msubst e (.abs x a body)`는 값이므로 `Sv`에 속함을 보이면 충분하다. `app`의 경우 두 역전
보조정리를 쓰면 정규형 `u`에 이르는 환원열이 세 부분으로 나뉜다. 함수는 추상화에 도달하고, 인자는 값에
도달하며, `beta` 단계를 거쳐 본문의 인스턴스가 나온다. 함수 타입에서 `Sv`의 정의는 마지막 부분에 대해 알아야 할
것을 정확히 알려 준다.
-/

theorem syntactic_type_semantic (ht : HasType Γ t a) : HasSemanticType Γ t a := by
  induction ht with
  | var hx =>
    intro c hc e inst
    subst hc
    exact Sv_St (instantiation_msubst Sv_closed inst hx)
  | @abs Γ x a body b hb ih =>
    intro c hc e inst
    subst hc
    have hclosed := instantiation_closes Sv_closed inst (.abs hb)
    rw [msubst_abs] at hclosed ⊢
    apply Sv_St
    refine ⟨hclosed, x, _, rfl, ?_⟩
    intro s hs u steps hn
    rw [← msubst_subst (Sv_closed hs) (instantiation_env_closed Sv_closed inst)] at steps
    exact ih ((x, a) :: c) rfl ((x, s) :: e) (.cons (Sv_val hs) hs inst) u steps hn
  | @app Γ f a b t _ _ ihf iha =>
    intro c hc e inst u steps hn
    rw [msubst_app] at steps
    obtain ⟨f', stepsf, normalf, steps⟩ := norm_App1 steps hn
    obtain ⟨_, x, body, rfl, hbody⟩ := ihf c hc e inst f' stepsf normalf
    obtain ⟨v, stepst, normalt, steps⟩ := norm_App2 steps .abs hn
    have hs := iha c hc e inst v stepst normalt
    have hbeta := Step.beta (x := x) (a := a) (t := body) (Sv_val hs)
    cases steps with
    | refl => exact absurd ⟨_, hbeta⟩ hn
    | step _ w _ hw rest =>
      rw [step_deterministic _ _ _ hw hbeta] at rest
      exact hbody v hs u rest hn
  | _ => sorry -- 여기에 작성한다.

/-!
### 안전성 정리

지금까지의 결과를 모으면 타입 건전성을 증명하는 또 다른 방법을 얻는다.
-/

theorem type_soundness (ht : HasType empty t a) : Safe t :=
  St_safe (syntactic_type_semantic ht [] rfl [] .nil)

end PLF.Norm
