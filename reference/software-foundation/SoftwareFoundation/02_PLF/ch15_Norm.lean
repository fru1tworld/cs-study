import SoftwareFoundation.«02_PLF».ch05_Smallstep

namespace PLF.Norm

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

def freeIn (x : String) : Tm → Prop
  | .var y => x = y
  | .abs y _ t => x ≠ y ∧ freeIn x t
  | .app f t | .pair f t => freeIn x f ∨ freeIn x t
  | .ite c t e => freeIn x c ∨ freeIn x t ∨ freeIn x e
  | .fst t | .snd t => freeIn x t
  | .tru | .fls => False

def Closed (t : Tm) := ∀ x, ¬ freeIn x t

def Halts (t : Tm) := ∃ v, Multi Step t v ∧ Value v

theorem value_halts (v : Value t) : Halts t := ⟨t, .refl t, v⟩

def N : Ty → Tm → Prop
  | .bool, t => HasType empty t .bool ∧ Halts t ∧ True
  | .arrow a b, t => HasType empty t (.arrow a b) ∧ Halts t ∧
                     ∀ s, N a s → N b (.app t s)
  | .prod a b, t => HasType empty t (.prod a b) ∧ Halts t ∧
                    (N a (.fst t) ∧ N b (.snd t))

theorem N_halts {a : Ty} {t : Tm} (h : N a t) : Halts t := by
  cases a <;> exact h.2.1

theorem N_typable_empty {a : Ty} {t : Tm} (h : N a t) : HasType empty t a := by
  cases a <;> exact h.1

abbrev Env := List (String × Tm)
abbrev TypeAssignment := List (String × Ty)

def msubst : Env → Tm → Tm
  | [], t => t
  | (x, s) :: rest, t => msubst rest (subst x s t)

def mupdate (Γ : Context) : TypeAssignment → Context
  | [] => Γ
  | (x, a) :: rest => bind (mupdate Γ rest) x a

def remove (x : String) (env : Env) : Env :=
  env.filter fun entry => entry.1 != x

def ClosedEnv (env : Env) := ∀ p ∈ env, Closed p.2

inductive Instantiation (R : Ty → Tm → Prop) : TypeAssignment → Env → Prop where
  | nil : Instantiation R [] []
  | cons : Value v → R a v → Instantiation R c e → Instantiation R ((x,a)::c) ((x,v)::e)

def Safe (t : Tm) := ∀ u, Multi Step t u → IsNormalForm Step u → Value u

def Sv : Ty → Tm → Prop
  | .bool, t => Closed t ∧ (t = .tru ∨ t = .fls)
  | .arrow a b, t => Closed t ∧ ∃ x body, t = .abs x a body ∧
                     ∀ s, Sv a s → ∀ u, Multi Step (subst x s body) u →
                       IsNormalForm Step u → Sv b u
  | .prod a b, t => Closed t ∧ ∃ s u, t = .pair s u ∧ Sv a s ∧ Sv b u

def St (a : Ty) (t : Tm) := ∀ u, Multi Step t u → IsNormalForm Step u → Sv a u

def HasSemanticType (Γ : Context) (t : Tm) (a : Ty) :=
  ∀ c, Γ = mupdate empty c → ∀ e, Instantiation Sv c e → St a (msubst e t)

theorem Sv_closed {a : Ty} {t : Tm} (h : Sv a t) : Closed t := by
  cases a <;> exact h.1

theorem Sv_val {a : Ty} {t : Tm} (h : Sv a t) : Value t := by
  induction a generalizing t with
  | bool => rcases h.2 with rfl | rfl <;> constructor
  | arrow a b ih₁ ih₂ =>
      obtain ⟨x, body, rfl, _⟩ := h.2
      exact .abs
  | prod a b ih₁ ih₂ =>
      obtain ⟨s, u, rfl, hs, hu⟩ := h.2
      exact .pair (ih₁ hs) (ih₂ hu)

theorem St_safe {a : Ty} {t : Tm} (h : St a t) : Safe t :=
  fun u steps normal => Sv_val (h u steps normal)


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

theorem Sv_St (h : Sv a t) : St a t := by
  intro u steps _
  cases steps with
  | refl => exact h
  | step _ _ _ hs _ => exact False.elim (value_normal (Sv_val h) ⟨_, hs⟩)

theorem step_preserves_N (step : Step t u) (h : N a t) : N a u := by sorry

theorem multistep_preserves_N (steps : Multi Step t u) (h : N a t) : N a u := by
  induction steps with
  | refl => exact h
  | step _ _ _ hs _ ih => exact ih (step_preserves_N hs h)

theorem step_preserves_N' (ht : HasType empty t a) (step : Step t u) (h : N a u) : N a t := by
  sorry

theorem step_preserves_halting (h : Step t u) : Halts t ↔ Halts u := by sorry

theorem vacuous_substitution (hf : ¬freeIn x t) (u : Tm) : subst x u t = t := by sorry

theorem subst_closed (hc : Closed t) (x : String) (u : Tm) : subst x u t = t :=
  vacuous_substitution (hc x) u

theorem subst_not_afi (hc : Closed v) : ¬freeIn x (subst x v t) := by sorry

theorem duplicate_subst (hc : Closed v) : subst x u (subst x v t) = subst x v t :=
  vacuous_substitution (subst_not_afi hc) u

theorem msubst_closed (hc : Closed t) (e : Env) : msubst e t = t := by
  induction e with
  | nil => rfl
  | cons p e ih => simpa [msubst, subst_closed hc] using ih

theorem msubst_subst (hv : Closed v) (he : ClosedEnv e) :
    msubst e (subst x v t) = subst x v (msubst (remove x e) t) := by sorry

theorem msubst_app (e : Env) (t₁ t₂ : Tm) :
    msubst e (.app t₁ t₂) = .app (msubst e t₁) (msubst e t₂) := by sorry

def RClosed (R : Ty → Tm → Prop) := ∀ {a t}, R a t → Closed t

theorem instantiation_msubst (hr : RClosed R) (inst : Instantiation R c e)
    (lookup : mupdate empty c x = some a) : R a (msubst e (.var x)) := by sorry

theorem instantiation_env_closed (hr : RClosed R) (inst : Instantiation R c e) : ClosedEnv e := by
  sorry

theorem N_instantiation_preserves_typing (inst : Instantiation N c e)
    (ht : HasType (mupdate Γ c) t a) : HasType Γ (msubst e t) a := by sorry

theorem multistep_App2 (h : Value v) (steps : Multi Step t t') :
    Multi Step (.app v t) (.app v t') := by sorry

theorem typable_N (ht : HasType (mupdate empty c) t a) (inst : Instantiation N c e) :
    N a (msubst e t) := by sorry

theorem normalization (ht : HasType empty t a) : Halts t :=
  N_halts (typable_N (c := []) (e := []) ht .nil)

theorem instantiation_closes (hr : RClosed R) (inst : Instantiation R c e)
    (ht : HasType (mupdate empty c) t a) : Closed (msubst e t) := by sorry

theorem value_dec (t : Tm) : Value t ∨ ¬ Value t := Classical.em _

theorem nf_dec (t : Tm) : IsNormalForm Step t ∨ ∃ u, Step t u := by sorry

theorem norm_App2 (steps : Multi Step (.app v t) u) (hv : Value v)
    (hn : IsNormalForm Step u) :
    ∃ w, Multi Step t w ∧ IsNormalForm Step w ∧ Multi Step (.app v w) u := by sorry

theorem syntactic_type_semantic (ht : HasType Γ t a) : HasSemanticType Γ t a := by sorry

theorem type_soundness (ht : HasType empty t a) : Safe t :=
  St_safe (syntactic_type_semantic ht [] rfl [] .nil)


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

theorem N_closed : RClosed N := fun h => typable_empty_closed (N_typable_empty h)

theorem multistep_preserves_N' (hs : Multi Step t u) (ht : HasType empty t a) (h : N a u) :
    N a t := by
  induction hs with
  | refl => exact h
  | step _ _ _ step _ ih => exact step_preserves_N' ht step (ih (preservation ht step) h)

theorem swap_subst (hne : x ≠ y) (hv : Closed v) (hw : Closed w) :
    subst y w (subst x v t) = subst x v (subst y w t) := by sorry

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


-- A one-step evaluator exposes the unique reduct chosen by each evaluation context.
-- 한 단계 평가기를 정의하면 각 평가 문맥이 선택하는 유일한 환원 결과를 알 수 있다.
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

namespace Examples

theorem empty_context (h : Instantiation R c e) (hc : mupdate empty c = empty) : e = [] := by
  cases h with
  | nil => rfl
  | @cons v a c e x hv hr hi =>
    have impossible := congrFun hc x
    simp [mupdate, bind, empty] at impossible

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

-- The three aborted proof attempts in the text motivate generalizing over a closing
-- substitution. Keeping them as propositions permits inspecting them independently.
-- 본문에서 세 차례 증명을 시도했다가 멈추는 과정을 보면 자유 변수를 닫는 치환에 대해 명제를
-- 일반화하는 이유를 알 수 있다. 각 시도의 명제를 따로 정의해 각각 살펴볼 수 있게 했다.
def normalization_try1 : Prop := ∀ t a, HasType empty t a → Halts t
def typable_N_try1 : Prop := ∀ t a, HasType empty t a → N a t
def type_soundness_try1 : Prop := ∀ t a, HasType empty t a → Safe t

end PLF.Norm

-- (** * Norm: Normalization of STLC *)
-- * Norm: STLC의 정규화
-- 
-- (* Chapter written and maintained by Andrew Tolmach *)
-- 이 장은 Andrew Tolmach가 집필하고 관리한다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import List.
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- 
-- Hint Constructors multi : core.
-- 
-- (** This optional chapter is based on [Pierce 2002] (in Bib.v) Chapter 12,
--     and [Ahmed 2015] (in Bib.v).  It may be useful to look at those
--     references, since they include some explanations and informal
--     proofs that are not repeated here.
-- 이 선택 장은 Bib.v에 수록된 [Pierce 2002]의 12장과 [Ahmed 2015]를 바탕으로 했다. 두 참고문헌에는
-- 여기서 반복하지 않은 설명과 비형식적 증명이 있으니 함께 읽어도 좋다.
-- 
--     In this chapter, we consider another fundamental theoretical
--     property of the simply typed lambda-calculus: the fact that the
--     evaluation of a well-typed program is guaranteed to halt in a
--     finite number of steps---i.e., every well-typed term is
--     _normalizable_.
-- 이 장에서는 단순 타입 람다 계산의 또 다른 기본 성질을 살펴본다. 타입이 올바른 프로그램은 유한
-- 번의 평가 단계 안에 반드시 멈춘다. 달리 말해 타입이 올바른 모든 항은 _정규화할 수 있다_.
-- 
--     Unlike the type-safety properties we have considered so far, the
--     normalization property does not extend to full-blown programming
--     languages, because these languages nearly always include features,
--     such as general recursion (see the [MoreStlc] chapter) or
--     recursive types, that can be used to write nonterminating
--     programs.  However, the issue of normalization reappears at the
--     level of _types_ when we consider the metatheory of polymorphic
--     versions of the lambda calculus such as System F-omega: in this
--     system, the language of types effectively contains a copy of the
--     simply typed lambda-calculus, and the termination of the
--     typechecking algorithm thus hinges on the fact that a
--     "normalization" operation on type expressions is guaranteed to
--     terminate.
-- 지금까지 다룬 타입 안전성과 달리 정규화는 일반적인 프로그래밍 언어 전체에 그대로 성립하지
-- 않는다. 이런 언어에는 거의 예외 없이 일반 재귀([MoreStlc] 장 참고)나 재귀 타입처럼 종료하지 않는
-- 프로그램을 쓸 수 있는 기능이 있기 때문이다. 하지만 System F-omega와 같은 다형 람다 계산의
-- 메타이론을 다룰 때는 _타입_ 수준에서 정규화 문제가 다시 등장한다. 이 체계의 타입 언어에는 사실상
-- 단순 타입 람다 계산의 복사본이 들어 있다. 그러므로 타입 검사 알고리즘이 종료하려면 타입 식에
-- 대한 ‘정규화’ 연산이 반드시 종료해야 한다.
-- 
--     Another reason for studying normalization proofs is that they are
--     some of the most beautiful---and mind-blowing---mathematics to be
--     found in the type theory literature, often (as here) involving the
--     fundamental proof technique of _logical relations_.  To give
--     readers more exposure to this proof technique, we also use it to
--     develop an alternative proof of type safety at the end of this
--     chapter.
-- 정규화 증명을 공부할 이유는 하나 더 있다. 타입 이론 문헌에서 만날 수 있는 가장 아름답고 놀라운
-- 증명 중 일부가 바로 정규화 증명이다. 이 장에서도 그렇듯 이런 증명에서는 흔히 _논리적 관계_라는
-- 기본 증명 기법을 사용한다. 장 끝에서는 이 기법에 더 익숙해지도록 타입 안전성도 다른 방식으로
-- 증명한다.
-- 
--     The calculus we shall consider here is the simply typed
--     lambda-calculus over a single base type [bool] and with
--     pairs. We'll give most details of the development for the basic
--     lambda-calculus terms treating [bool] as an uninterpreted base
--     type, and leave the extension to the boolean operators and pairs
--     to the reader.  Even for the base calculus, normalization is not
--     trivial to prove, since each reduction of a term can duplicate
--     redexes in subterms. *)
-- 여기서 다루는 체계는 기본 타입 [bool] 하나와 쌍을 갖춘 단순 타입 람다 계산이다. [bool]을 별도의
-- 해석이 없는 기본 타입으로 보고 기본 람다 항을 중심으로 전개한 뒤, 불리언 연산자와 쌍으로
-- 확장하는 부분은 독자에게 맡긴다. 항을 한 번 환원할 때 부분항 안의 환원 가능한 식이 복제될 수
-- 있으므로 기본 계산 체계에서도 정규화 증명은 간단하지 않다.
-- 
-- (** **** Exercise: 2 stars, standard (norm_fail)
-- **** 연습문제: 별 2개, 표준 (norm_fail)
-- 
--     Where do we fail if we attempt to prove normalization by a
--     straightforward induction on the size of a well-typed term? *)
-- 타입이 올바른 항의 크기에 대한 단순한 귀납법으로 정규화를 증명하려 하면 어디서 막힐까?
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_norm_fail : option (nat*string) := None.
-- (** [] *)
-- 
-- (** The best ways to understand an intricate proof like this is
--     are (1) to help fill it in and (2) to extend it.  We've omitted some
--     parts of the following development, including some proofs of lemmas
--     and all the cases involving products and conditionals, and left
--     them as exercises. *)
-- 이처럼 복잡한 증명을 이해하려면 빈 곳을 직접 채우고 증명을 확장해 보는 것이 좋다. 다음
-- 전개에서는 일부 보조정리의 증명과 곱 타입 및 조건식에 관한 모든 경우를 비워 연습문제로 남겨
-- 두었다.
-- 
-- (* ################################################################# *)
-- (** * Language *)
-- * 언어
-- 
-- (** We begin by repeating the definition of our STLC variant, which is
--     similar to those in the [MoreStlc] chapter, plus supporting
--     results including type preservation and step determinism.  (We
--     won't need progress.)  You may just wish to skip down to the
--     Normalization section... *)
-- 먼저 이 장에서 쓰는 STLC 변형을 다시 정의하고 타입 보존성과 한 단계 환원의 결정성을 비롯해
-- 필요한 결과를 정리한다. 이 변형은 [MoreStlc] 장에서 본 것과 비슷하다. 진행성은 여기서 쓰지
-- 않는다. 익숙하다면 정규화 절로 바로 넘어가도 된다.
-- 
-- (* A handy tactic. *)
-- 유용한 전술 하나를 정의한다.
-- Ltac inv H := inversion H; subst; clear H.
-- 
-- Open Scope string.
-- 
-- (* ================================================================= *)
-- (** ** Syntax and Operational Semantics *)
-- ** 구문과 연산 의미론
-- 
-- Inductive ty : Type :=
--   | Ty_Bool : ty
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_Prod  : ty -> ty -> ty.
-- 
-- Inductive tm : Type :=
--     (* pure STLC *)
-- 순수 STLC
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--     (* booleans *)
-- 불리언
--   | tm_true : tm
--   | tm_false : tm
--   | tm_if : tm -> tm -> tm -> tm
--     (* pairs *)
-- 쌍
--   | tm_pair : tm -> tm -> tm
--   | tm_fst : tm -> tm
--   | tm_snd : tm -> tm.
-- 
-- Declare Custom Entry stlc.
-- 
-- Notation "<{ e }>" := e (e custom stlc at level 99).
-- Notation "( x )" := x (in custom stlc, x at level 99).
-- Notation "x" := x (in custom stlc at level 0, x constr at level 0).
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc at level 50, right associativity).
-- Notation "x y" := (tm_app x y) (in custom stlc at level 1, left associativity).
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc at level 90, x at level 99,
--                      t custom stlc at level 99,
--                      y custom stlc at level 99,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- 
-- Notation "{ x }" := x (in custom stlc at level 1, x constr).
-- 
-- Notation "'Bool'" := Ty_Bool (in custom stlc at level 0).
-- Notation "'if' x 'then' y 'else' z" :=
--   (tm_if x y z) (in custom stlc at level 89,
--                     x custom stlc at level 99,
--                     y custom stlc at level 99,
--                     z custom stlc at level 99,
--                     left associativity).
-- Notation "'true'"  := true (at level 1).
-- Notation "'true'"  := tm_true (in custom stlc at level 0).
-- Notation "'false'"  := false (at level 1).
-- Notation "'false'"  := tm_false (in custom stlc at level 0).
-- 
-- Notation "X * Y" :=
--   (Ty_Prod X Y) (in custom stlc at level 2, X custom stlc, Y custom stlc at level 0).
-- Notation "( x ',' y )" := (tm_pair x y) (in custom stlc at level 0,
--                                                 x custom stlc at level 99,
--                                                 y custom stlc at level 99).
-- Notation "t '.fst'" := (tm_fst t) (in custom stlc at level 1).
-- Notation "t '.snd'" := (tm_snd t) (in custom stlc at level 1).
-- 
-- (* ================================================================= *)
-- (** ** Substitution *)
-- ** 치환
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc at level 20, x constr).
-- 
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   | tm_var y =>
--       if x =? y then s else t
--   | <{ \ y : T, t1 }> =>
--       if x =? y then t else <{ \y:T, [x:=s] t1 }>
--   | <{t1 t2}> =>
--       <{ ([x:=s]t1) ([x:=s]t2)}>
--   | <{true}> =>
--       <{true}>
--   | <{false}> =>
--       <{false}>
--   | <{if t1 then t2 else t3}> =>
--       <{if ([x:=s] t1) then ([x:=s] t2) else ([x:=s] t3)}>
--   | <{(t1, t2)}> =>
--       <{( ([x:=s] t1), ([x:=s] t2) )}>
--   | <{t0.fst}> =>
--       <{ ([x:=s] t0).fst}>
--   | <{t0.snd}> =>
--       <{ ([x:=s] t0).snd}>
--   end
-- 
--   where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc).
-- 
-- (* ================================================================= *)
-- (** ** Reduction *)
-- ** 환원
-- 
-- Inductive value : tm -> Prop :=
--   | v_abs : forall x T2 t1,
--       value <{\x:T2, t1}>
--   | v_true :
--       value <{true}>
--   | v_false :
--       value <{false}>
--   | v_pair : forall v1 v2,
--       value v1 ->
--       value v2 ->
--       value <{(v1, v2)}>.
-- 
-- Hint Constructors value : core.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_AppAbs : forall x T2 t1 v2,
--          value v2 ->
--          <{(\x:T2, t1) v2}> --> <{ [x:=v2]t1 }>
--   | ST_App1 : forall t1 t1' t2,
--          t1 --> t1' ->
--          <{t1 t2}> --> <{t1' t2}>
--   | ST_App2 : forall v1 t2 t2',
--          value v1 ->
--          t2 --> t2' ->
--          <{v1 t2}> --> <{v1  t2'}>
--   | ST_IfTrue : forall t1 t2,
--       <{if true then t1 else t2}> --> t1
--   | ST_IfFalse : forall t1 t2,
--       <{if false then t1 else t2}> --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       <{if t1 then t2 else t3}> --> <{if t1' then t2 else t3}>
--   | ST_Pair1 : forall t1 t1' t2,
--         t1 --> t1' ->
--         <{ (t1,t2) }> --> <{ (t1' , t2) }>
--   | ST_Pair2 : forall v1 t2 t2',
--         value v1 ->
--         t2 --> t2' ->
--         <{ (v1, t2) }> -->  <{ (v1, t2') }>
--   | ST_Fst1 : forall t0 t0',
--         t0 --> t0' ->
--         <{ t0.fst }> --> <{ t0'.fst }>
--   | ST_FstPair : forall v1 v2,
--         value v1 ->
--         value v2 ->
--         <{ (v1,v2).fst }> --> v1
--   | ST_Snd1 : forall t0 t0',
--         t0 --> t0' ->
--         <{ t0.snd }> --> <{ t0'.snd }>
--   | ST_SndPair : forall v1 v2,
--         value v1 ->
--         value v2 ->
--         <{ (v1,v2).snd }> --> v2
-- 
-- where "t '-->' t'" := (step t t').
-- 
-- Hint Constructors step : core.
-- 
-- Notation multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- Notation step_normal_form := (normal_form step).
-- 
-- Lemma value__normal : forall {t}, value t -> step_normal_form t.
-- Proof with eauto.
--   intros t H; induction H; intros [t' ST]; inversion ST...
-- Qed.
-- 
-- (** Aside: As a reminder, putting curly braces around one ore more
--     parameters in a lemma statement means that the parameters are to
--     be _inferred_ from the remaining parameters.  For example, in the
--     above lemma, Rocq can infer [t] from the provided [value t].
--     This is entirely analogous to inference of type arguments in
--     ordinary polymorphic functions, and it can remove clutter from
--     explicit applications of the lemma. We use this style for most
--     lemma statements in the remainder of this chapter. *)
-- 보조정리의 매개변수를 하나 이상 중괄호로 감싸면 나머지 매개변수에서 그 값을 _추론_한다는 뜻이다.
-- 예를 들어 위 보조정리에서 [value t]를 주면 Rocq가 [t]를 추론할 수 있다. 일반적인 다형 함수에서
-- 타입 인자를 추론하는 방식과 같다. 보조정리를 명시적으로 적용할 때도 인자를 일일이 쓸 필요가
-- 없다. 이 장의 나머지 보조정리에는 대부분 이 표기법을 쓴다.
-- 
-- (* ================================================================= *)
-- (** ** Typing *)
-- ** 타입 규칙
-- 
-- Definition context := partial_map ty.
-- 
-- Reserved Notation "Gamma '|--' t '\in' T" (at level 40,
--                                           t custom stlc, T custom stlc at level 0).
-- 
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   (* Same as before: *)
-- 앞에서와 같다.
--   (* pure STLC *)
-- 순수 STLC
--   | T_Var : forall Gamma x T1,
--       Gamma x = Some T1 ->
--       Gamma |-- x \in T1
--   | T_Abs : forall Gamma x T1 T2 t1,
--       (x |-> T2 ; Gamma) |-- t1 \in T1 ->
--       Gamma |-- \x:T2, t1 \in (T2 -> T1)
--   | T_App : forall T1 T2 Gamma t1 t2,
--       Gamma |-- t1 \in (T2 -> T1) ->
--       Gamma |-- t2 \in T2 ->
--       Gamma |-- t1 t2 \in T1
--   | T_True : forall Gamma,
--        Gamma |-- true \in Bool
--   | T_False : forall Gamma,
--        Gamma |-- false \in Bool
--   | T_If : forall t1 t2 t3 T1 Gamma,
--       Gamma |-- t1 \in Bool ->
--       Gamma |-- t2 \in T1 ->
--       Gamma |-- t3 \in T1 ->
--       Gamma |-- if t1 then t2 else t3 \in T1
--   | T_Pair : forall Gamma t1 t2 T1 T2,
--       Gamma |-- t1 \in T1 ->
--       Gamma |-- t2 \in T2 ->
--       Gamma |-- (t1, t2) \in (T1 * T2)
--   | T_Fst : forall Gamma t0 T1 T2,
--       Gamma |-- t0 \in (T1 * T2) ->
--       Gamma |-- t0.fst \in T1
--   | T_Snd : forall Gamma t0 T1 T2,
--       Gamma |-- t0 \in (T1 * T2) ->
--       Gamma |-- t0.snd \in T2
-- 
-- where "Gamma '|--' t '\in' T" := (has_type Gamma t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- (* ================================================================= *)
-- (** ** Weakening *)
-- ** 약화
-- 
-- (** The weakening lemma is proved as in pure STLC. *)
-- 약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다.
-- 
-- Lemma weakening : forall {Gamma Gamma' t T},
--      includedin Gamma Gamma' ->
--      Gamma  |-- t \in T  ->
--      Gamma' |-- t \in T.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
-- 
-- Lemma weakening_empty : forall {Gamma t T},
--      empty |-- t \in T  ->
--      Gamma |-- t \in T.
-- Proof.
--   intros Gamma t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Substitution *)
-- ** 치환
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--   (x |-> U ; Gamma) |-- t \in T ->
--   empty |-- v \in U   ->
--   Gamma |-- [x:=v]t \in T.
-- Proof with eauto.
--   intros Gamma x U t v T Ht Hv.
--   generalize dependent Gamma. generalize dependent T.
--   induction t; intros T Gamma H;
--   (* in each case, we'll want to get at the derivation of H *)
-- 각 경우에 H를 어떻게 유도했는지 살펴본다.
--     inv H; simpl; eauto.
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
-- (* ================================================================= *)
-- (** ** Preservation *)
-- ** 보존성
-- 
--  Theorem preservation : forall {t t' T},
--    empty |-- t \in T  ->
--    t --> t'  ->
--    empty |-- t' \in T.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--     intros t' HE; subst; inversion HE; subst...
--   - (* T_App *)
--     inversion HE; subst...
--     + (* ST_AppAbs *)
--       apply substitution_preserves_typing with T2...
--       inversion HT1...
--   - (* T_Fst *)
--     inversion HT...
--   - (* T_Snd *)
--     inversion HT...
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Free Variables and Closed Terms *)
-- ** 자유 변수와 닫힌 항
-- 
-- Inductive appears_free_in : string -> tm -> Prop :=
--   | afi_var : forall (x : string),
--       appears_free_in x <{ x }>
--   | afi_app1 : forall x t1 t2,
--       appears_free_in x t1 -> appears_free_in x <{ t1 t2 }>
--   | afi_app2 : forall x t1 t2,
--       appears_free_in x t2 -> appears_free_in x <{ t1 t2 }>
--   | afi_abs : forall x y T11 t12,
--         y <> x  ->
--         appears_free_in x t12 ->
--         appears_free_in x <{ \y : T11, t12 }>
--   (* booleans *)
-- 불리언
--   | afi_if0 : forall x t0 t1 t2,
--       appears_free_in x t0 ->
--       appears_free_in x <{ if t0 then t1 else t2 }>
--   | afi_if1 : forall x t0 t1 t2,
--       appears_free_in x t1 ->
--       appears_free_in x <{ if t0 then t1 else t2 }>
--   | afi_if2 : forall x t0 t1 t2,
--       appears_free_in x t2 ->
--       appears_free_in x <{ if t0 then t1 else t2 }>
--   (* pairs *)
-- 쌍
--   | afi_pair1 : forall x t1 t2,
--       appears_free_in x t1 ->
--       appears_free_in x <{ (t1, t2) }>
--   | afi_pair2 : forall x t1 t2,
--       appears_free_in x t2 ->
--       appears_free_in x <{ (t1 , t2) }>
--   | afi_fst : forall x t,
--       appears_free_in x t ->
--       appears_free_in x <{ t.fst }>
--   | afi_snd : forall x t,
--       appears_free_in x t ->
--       appears_free_in x <{ t.snd }>.
-- 
-- Hint Constructors appears_free_in : core.
-- 
-- Definition closed (t:tm) :=
--   forall x, ~ appears_free_in x t.
-- 
-- Lemma free_in_context : forall x {t T Gamma},
--    appears_free_in x t ->
--    Gamma |-- t \in T ->
--    Gamma x <> None.
-- Proof with eauto.
--   intros x t T Gamma Hafi Htyp.
--   induction Htyp; inv Hafi...
--   - (* T_Var *)
--     rewrite H; intro X; inv X.
--   - (* T_Abs *)
--     pose proof (IHHtyp H4). rewrite update_neq in H; auto.
-- Qed.
-- 
-- Corollary typable_empty__closed : forall {t T},
--     empty |-- t \in T  ->
--     closed t.
-- Proof.
--   intros. unfold closed. intros x H1.
--   eapply free_in_context; eauto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Determinism *)
-- ** 결정성
-- 
-- (** To prove determinism, we introduce a helpful tactic that
--       identifies cases in which a value takes a step and solves them
--       using [value__normal].  *)
-- 결정성을 증명할 때 값이 한 단계 환원된다는 가정이 있는 경우를 찾아 [value__normal]로 해결하는
-- 전술을 도입한다.
-- 
-- Ltac solve_by_value_nf :=
--   match goal with | H : value ?v, H' : ?v --> ?v' |- _ =>
--   exfalso; apply value__normal in H; eauto
--   end.
-- 
-- Lemma step_deterministic :
--    deterministic step.
-- Proof with eauto.
--    unfold deterministic.
--    intros t t' t'' E1 E2.
--    generalize dependent t''.
--    induction E1; intros t'' E2; inv E2;
--    try solve_by_invert; try f_equal; try solve_by_value_nf; eauto.
--    - inv E1; solve_by_value_nf.
--    - inv H2; solve_by_value_nf.
--    - inv E1; solve_by_value_nf.
--    - inv H2; solve_by_value_nf.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Normalization *)
-- * 정규화
-- 
-- (** Now for the actual normalization proof.
-- 이제 정규화를 증명한다.
-- 
--     Our goal is to prove that every well-typed term reduces to a
--     normal form.  In the terminology of Chapter [Smallstep], we
--     want to show [normalizing step]. In fact, it turns out to be
--     convenient to prove something slightly stronger, namely that every
--     well-typed term reduces to a _value_.  This follows from the
--     weaker property via progress (why?) but otherwise we don't need
--     progress, and we didn't bother re-proving it above.
-- 목표는 타입이 올바른 모든 항이 정규형으로 환원됨을 증명하는 것이다. [Smallstep] 장의 용어로는
-- [normalizing step]을 보이는 셈이다. 실제로는 ‘타입이 올바른 모든 항이 _값_으로 환원된다’는 조금
-- 더 강한 성질을 보이는 편이 편리하다. 이 성질은 약한 성질에 진행성을 적용해 얻을 수도 있다. 왜
-- 그런지 생각해 보자. 그 밖에는 진행성을 쓸 일이 없으므로 앞에서 다시 증명하지 않았다.
-- 
--     Here's the key definition: *)
-- 핵심 정의는 다음과 같다.
-- 
-- Definition halts  (t:tm) : Prop :=  exists t', t -->* t' /\  value t'.
-- 
-- (** **** Exercise: 2 stars, standard (value_halts)
-- **** 연습문제: 별 2개, 표준 (value_halts)
-- 
--     Complete the proof of the this simple but useful fact: *)
-- 다음은 간단하지만 유용한 성질이다. 증명을 완성해 보자.
-- 
-- Lemma value_halts : forall {v}, value v -> halts v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (step_preserves_halting)
-- **** 연습문제: 별 3개, 표준 (step_preserves_halting)
-- 
--     Another useful and suggestive fact: the property of halting is
--     preserved by taking a reduction step _or_ "undoing" a reduction
--     step. Complete the proof of this lemma.
-- 종료 여부는 한 단계 환원해도, 반대로 환원 단계를 ‘되돌려도’ 보존된다. 이 보조정리의 증명을
-- 완성해 보자.
-- 
--     (The proof does not depend on the precise details of the step
--     relation, but in one direction you will want to use
--     [value__normal] and [step_deterministic]. The lemma might still
--     be true for nondeterministic languages, but the proof would be
--     harder!) *)
-- 이 증명은 한 단계 환원 관계의 세부 규칙에 의존하지 않는다. 다만 한쪽 방향을 증명할 때는
-- [value__normal]과 [step_deterministic]을 쓰면 된다. 비결정적 언어에서도 이 보조정리가 참일 수
-- 있지만 증명은 더 까다로울 것이다.
-- 
-- Lemma step_preserves_halting :
--   forall {t t'}, (t --> t') -> (halts t <-> halts t').
-- Proof.
--  intros t t' ST.  unfold halts.
--  split.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** First Proof Attempt *)
-- ** 첫 번째 증명 시도
-- 
-- (** The normalization proof is quite complicated, and it requires several
--     different kinds of auxiliary mechanisms. To understand the motivation
--     for these, it is instructive to look at some failed proof attempts.
-- 정규화 증명은 꽤 복잡하고 몇 종류의 보조 수단을 필요로 한다. 왜 그런 수단이 필요한지 이해하기
-- 위해 먼저 실패하는 증명들을 살펴보자.
-- 
--     First of all, let's try to prove normalization directly using just
--     induction on the typing judgments. We wouldn't expect this to
--     succeed, but it is useful to see just where it goes wrong. *)
-- 우선 타이핑 판단에 대한 귀납법만으로 정규화를 직접 증명해 보자. 성공하리라고 기대하기는 어렵지만
-- 정확히 어디서 막히는지는 살펴볼 만하다.
-- 
-- Theorem normalization_try1: forall {t T},
--     empty |-- t \in T ->
--     halts t.
-- Proof.
--   intros t T HT.
--   (* We want to induct over the typing hypothesis.  Recall that Rocq's
--      induction tactic forces us to generalize to an arbitrary context
--      [Gamma] first and keep track separately of the fact that [Gamma]
--      is really always [empty]. *)
-- 타이핑 가정에 귀납법을 적용하려 한다. Rocq의 induction 전술을 쓰려면 먼저 임의의 문맥 [Gamma]로
-- 일반화하고, 실제로는 [Gamma]가 항상 [empty]라는 사실을 따로 유지해야 한다.
--   remember empty as Gamma.
--   induction HT; subst Gamma; intros.
--   - (* Var *)
--     (* This case is impossible because a bare variable is not typable
--        in an empty enivonment. *)
-- 빈 환경에서는 변수 하나만으로 이루어진 항에 타입을 부여할 수 없으므로 이 경우는 일어나지 않는다.
--     rewrite apply_empty in H.  inv H.
--   - (* Abs *)
--     (* This case is immediate because an abstraction is already a value *)
-- 추상은 이미 값이므로 이 경우는 바로 성립한다.
--     apply value_halts.
--     econstructor.
--   - (* App *)
--     unfold halts.
--     (* This is the hard (actually impossible) case, but let's see how
--        far we can get.  The only way that an application can reduce to
--        a value is if we can somehow use the [ST_AppAbs] rule (otherwise
--        the reduction sequence will get stuck while still at a term that
--        is still an application, which is never a value). To make that
--        rule applicable, [t1] must reduce to an abstraction term and
--        [t2] must reduce to a value. The inductive hypotheses get us
--        almost there... *)
-- 어려운 경우다. 이 방법으로는 증명할 수 없지만 어디까지 갈 수 있는지 보자. 함수 적용을 값으로
-- 환원하려면 언젠가 [ST_AppAbs] 규칙을 써야 한다. 그렇지 않으면 적용 형태가 그대로인 상태에서
-- 환원이 막히며, 함수 적용 자체는 값이 될 수 없다. 이 규칙을 쓰려면 [t1]이 추상으로 환원되고 [t2]는
-- 값으로 환원되어야 한다. 귀납 가설로 거의 여기까지 도달할 수 있다.
--     destruct (IHHT1 eq_refl) as [v1 [ST1 V1]].
--     destruct (IHHT2 eq_refl) as [v2 [ST2 V2]].
--     (* We still need to show that [v1] is an abstraction term, which
--        we can do by repeated use of preservation and some reasoning
--        about canonical forms. *)
-- 아직 [v1]이 추상임을 보여야 한다. 보존성을 반복 적용하고 정규형에 대해 추론하면 이를 보일 수
-- 있다.
--     assert (HTV1: empty |-- v1 \in (T2 -> T1)).
--     { clear - HT1 ST1. induction ST1; eauto using preservation. }
--     assert (V1ABS: exists x, exists t, v1 = <{ \ x : T2 , t }>).
--     { inv V1; inv HTV1; eauto. }
--     destruct V1ABS as [x [t E]]. subst v1.
--     (* Now we can show that reduction will indeed reach a use
--        of [ST_AppAbs], by repeated use of [ST_App1] and [ST_App2]. *)
-- 이제 [ST_App1]과 [ST_App2]를 반복해서 적용하면 환원이 실제로 [ST_AppAbs]를 적용하는 단계에
-- 도달함을 보일 수 있다.
--     assert (ST11: <{ t1 t2 }> -->* <{ (\ x : T2, t)  t2 }>).
--     { clear - ST1. induction ST1; eauto. (* using [ST_App1] *) }
-- [ST_App1] 사용
--     assert (ST22: <{ (\ x: T2, t) t2 }> -->* <{ (\ x : T2, t) v2 }>).
--     { clear - ST2. induction ST2; eauto. (* using [ST_App2] *) }
-- [ST_App2] 사용
--     assert (ST23: <{ t1 t2 }> -->* <{ (\ x : T2, t)  v2 }>).
--     { eapply multi_trans; eauto. }
--     assert (STT: <{ t1 t2 }> -->* <{ [ x:= v2 ] t }>).
--     { eapply multi_trans; eauto.  (* using [ST_AppAbs] *) }
-- [ST_AppAbs] 사용
--     (* But this is as far as we can go. The induction hypotheses don't
--        tell us anything about [<{ [x := v2] t >}], because it is not a
--        syntactic subterm of the original term. So we have no way to
--        show that it ultimately reduces to a value, and we cannot do
--        anything more with this case.  (For what it's worth, the remaining
--        cases actually go through successfully.) *)
-- 하지만 여기서 막힌다. [<{ [x := v2] t >}]는 원래 항의 구문적 부분항이 아니어서 귀납 가설이 이
-- 항에 관해 알려 주는 것이 없다. 결국 값으로 환원된다는 사실을 보일 방법이 없으므로 이 경우는 더
-- 이상 진행할 수 없다. 참고로 나머지 경우의 증명은 모두 성공한다.
-- Abort.
-- 
-- (** ** The [N] relation
-- ** 관계 [N]
-- 
--     The key issue in the normalization proof (as in many proofs by
--     induction) is finding a strong enough induction hypothesis.  To
--     this end, we begin by defining, for each type [T], a set [N_T] of
--     closed terms of type [T], where N stands for "normalizing."
--     We will specify these sets using a relation [N] and write
--     [N T t] when [t] is in [N_T]. (The sets [N_T] are sometimes called
--     _saturated sets_ or _reducibility candidates_.)
-- 다른 귀납 증명에서도 그렇듯 정규화 증명의 관건은 충분히 강한 귀납 가설을 찾는 것이다. 각 타입
-- [T]에 대해 [T] 타입의 닫힌 항들로 이루어진 집합 [N_T]를 정의하자. N은
-- ‘정규화된다(normalizing)’는 뜻이다. 이 집합들을 관계 [N]으로 명시하며, [t]가 [N_T]에 속하면
-- [N T t]라고 쓴다. [N_T]를 _포화 집합_이나 _환원 가능성 후보_라고 부르기도 한다.
-- 
--     Here is the definition of [N] for the base language:
-- 기본 언어에서는 [N]을 다음처럼 정의한다.
-- 
--     - [N bool t] iff [t] is a closed term of type [bool] and [t] halts
--       in a value
-- - [N bool t]가 성립할 필요충분조건은 [t]가 타입 [bool]의 닫힌 항이며 어떤 값에 도달해 멈추는
-- 것이다.
-- 
--     - [N (T1 -> T2) t] iff [t] is a closed term of type [T1 -> T2] and
--       [t] halts in a value _and_, for any term [s] such that [N T1 s],
--       we have [N T2 (t s)].
-- - [N (T1 -> T2) t]가 성립할 필요충분조건은 [t]가 타입 [T1 -> T2]의 닫힌 항이고, 어떤 값에서
-- 멈추며, [N T1 s]를 만족하는 _모든_ 항 [s]에 대해 [N T2 (t s)]가 성립하는 것이다.
-- 
--     This definition gives us the strengthened induction hypothesis that we
--     need.  Our primary goal is to show that all _programs_ ---i.e., all
--     closed terms of base type---halt.  But closed terms of base type can
--     contain subterms of functional type, so we need to know something
--     about these as well.  Moreover, it is not enough to know that these
--     subterms halt, because the application of a normalized function to a
--     normalized argument involves a substitution, which may enable more
--     reduction steps.  So we need a stronger condition for terms of
--     functional type: not only should they halt themselves, but, when
--     applied to halting arguments, they should yield halting results.
-- 이 정의를 쓰면 필요한 만큼 귀납 가설을 강화할 수 있다. 원래 목표는 모든 _프로그램_, 즉 기본
-- 타입을 갖는 닫힌 항이 종료한다는 것이다. 하지만 기본 타입의 닫힌 항도 함수 타입의 부분항을
-- 포함할 수 있으므로 이 부분항에 대해서도 알아야 한다. 그 부분항이 종료한다는 사실만으로는
-- 충분하지 않다. 정규화된 함수에 정규화된 인자를 적용할 때 치환이 일어나서 다시 환원할 수 있는
-- 식이 생길 수 있기 때문이다. 따라서 함수 타입의 항에는 더 강한 조건이 필요하다. 함수 자체가
-- 종료하고, 종료하는 인자에 적용하면 그 결과도 종료해야 한다.
-- 
--     We also have to define the predicate for any other types in the
--     language---in our case, products. (Even though the cases of the
--     proof attempt above that deal with products are not problematic,
--     once we choose to introduce [N] to handle functions properly,
--     we have to consider its interaction with _all_ other types --
--     think about products of functions, for example.) This part of
--     the [N] definition, and the subsequent proof cases that involve it,
--     are left as an exercise for you.
-- 언어에 다른 타입이 있으면 그 타입에 대해서도 술어를 정의해야 한다. 여기서는 곱 타입이 해당한다.
-- 앞선 시도에서 곱 타입의 경우 자체는 문제가 없었지만, 함수를 제대로 다루려고 [N]을 도입한 이상
-- _모든_ 타입과의 관계를 따져야 한다. 함수로 이루어진 쌍을 생각해 보자. [N] 정의에서 이 부분을
-- 채우고 뒤에서 관련된 경우를 증명하는 일은 연습문제로 남긴다.
-- 
--     The form of [N] is characteristic of the _logical relations_ proof
--     technique. If we want to prove some property [P] of all closed
--     terms of type [A], we proceed by proving, by induction on types,
--     that all terms of type [A] _possess_  property [P], all terms of type
--     [A->A] _preserve_ property [P], all terms of type [(A->A)->(A->A)]
--     _preserve the property of preserving_ property [P], and so on.
--     We do this by defining a family of predicates, indexed by types.
--     For the base type [A], the predicate just enforces property [P].
--     For functional types, it says that the function should map values
--     satisfying the property at the input type to values satisfying the
--     property at the output type.
-- [N]과 같은 정의가 _논리적 관계_ 증명 기법의 특징이다. 타입 [A]의 모든 닫힌 항에 성질 [P]가
-- 있음을 보이려면 타입에 대한 귀납법을 쓴다. 타입 [A]의 모든 항은 [P]를 _만족_하고, [A->A]의 모든
-- 항은 [P]를 _보존_하고, [(A->A)->(A->A)]의 모든 항은 _[P]를 보존한다는 성질을 보존_한다는 식이다.
-- 이를 위해 타입마다 술어를 하나씩 정의한다. 기본 타입 [A]에서 술어는 [P]를 요구한다. 함수
-- 타입에서는 입력 타입의 술어를 만족하는 값을 함수에 주면 출력 타입의 술어를 만족하는 값이 나와야
-- 한다.
-- 
--     A warning about terminology: "logical relations" refers to
--     relations that are "logical" in a very special sense;
--     "type-indexed inductive relations" might be a better name. In
--     general, one can study logical relations between two or more
--     terms, but here we are only considering single terms, so we should
--     more properly say _logical predicates_.  (Confusingly, since these
--     predicates are indexed by types, they have the form of a relation
--     between types and terms---but this is not a "logical" relation!)
--     In addition to using the logical predicates technique to prove
--     normalization, we will also apply it to give an alternative proof
--     of type safety at the end of this chapter. See [Ahmed 2015] (in Bib.v)
--     and [Mitchell 1996] (in Bib.v) for more details and applications of logical
--     relations.
-- ‘논리적 관계’에서 ‘논리적’이라는 말은 특수한 뜻으로 쓰인다. ‘타입으로 색인된 귀납적 관계’가 더
-- 나은 이름일지도 모른다. 일반적으로 둘 이상의 항 사이의 논리적 관계를 연구할 수도 있지만 여기서는
-- 항을 하나씩 다루므로 _논리적 술어_가 더 정확한 표현이다. 이 술어가 타입으로 색인되어 타입과 항
-- 사이의 관계처럼 보인다는 점이 헷갈릴 수 있다. 그러나 그 관계가 ‘논리적 관계’라는 뜻은 아니다. 이
-- 장에서는 논리적 술어로 정규화를 증명한 뒤 같은 기법으로 타입 안전성도 다시 증명한다. 더 자세한
-- 내용과 응용은 Bib.v의 [Ahmed 2015]와 [Mitchell 1996]을 참고하자.
-- 
--     When we come to formalize the definition of [N] in Rocq, we hit a
--     problem.  The most obvious formulation would be as a parameterized
--     Inductive proposition like this:
-- [N]을 Rocq에서 형식화하려고 하면 문제가 하나 생긴다. 가장 먼저 떠오르는 방법은 다음과 같이
-- 매개변수를 갖는 귀납적 명제로 정의하는 것이다.
-- 
--       Inductive N : ty -> tm -> Prop :=
--       | N_bool : forall b t, empty |-- t \in <{ Bool }> ->
--                       halts t ->
--                       N <{ Bool }> t
--       | N_arrow : forall T1 T2 t, empty |-- t \in <{ T1 -> T2 }> ->
--                       halts t ->
--                       (forall s, N T1 s -> N T2 <{t s}>) ->
--                       N <{ T1 -> T2 }> t.
-- 
--     Unfortunately, Rocq rejects this definition because it violates the
--     _strict positivity requirement_ for inductive definitions, which says
--     that the type being defined must not occur to the left of an arrow in
--     the type of a constructor argument. Here, it is the third argument to
--     [N_arrow], namely [(forall s, N T1 s -> N T2 <{t s}>)], and
--     specifically the [N T1 s] part, that violates this rule.  (The
--     outermost arrows separating the constructor arguments don't count when
--     applying this rule; if they did, we could never have genuinely inductive
--     properties at all!)  The reason for the rule is that types defined
--     with non-positive recursion can be used to build non-terminating
--     functions, which as we know would be a disaster for Rocq's logical
--     soundness. Even though the relation we want in this case might be
--     perfectly innocent, Rocq still rejects it because it fails the
--     positivity test.
-- Rocq는 이 정의가 귀납적 정의의 _엄격 양성 조건(strict positivity requirement)_을 위반한다고 보고
-- 거부한다. 정의하고 있는 타입이 생성자 인자의 타입에서 화살표 왼쪽에 나타나면 안 된다는 조건이다.
-- 여기서는 [N_arrow]의 셋째 인자 [(forall s, N T1 s -> N T2 <{t s}>)] 안의 [N T1 s]가 문제다.
-- 생성자 인자들을 구분하는 가장 바깥쪽 화살표는 검사 대상이 아니다. 그것까지 세면 귀납적 성질을
-- 귀납적으로 정의할 수 없기 때문이다. 이 조건이 필요한 이유는 양성이 아닌 재귀로 정의한 타입을
-- 이용해 종료하지 않는 함수를 만들 수 있고, 그러면 Rocq의 논리적 건전성이 무너지기 때문이다.
-- 여기서 정의하려는 관계 자체에는 문제가 없을지 몰라도 Rocq의 양성 검사를 통과하지 못한다.
-- 
--     Fortunately, it turns out that we _can_ define [N] using a
--     [Fixpoint], as shown below. *)
-- 다행히 아래처럼 [Fixpoint]를 사용하면 [N]을 정의할 수 있다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (N_products)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (N_products)
-- 
--     Fix the product case for this definition.
-- 이 정의에서 곱 타입에 해당하는 경우를 수정한다.
-- 
--     Note 1: There is more than one valid way to do this; if your first
--     attempt does not work out well when you come to the later proofs,
--     try another!
-- 참고 1. 올바른 정의는 하나가 아니다. 나중에 증명하면서 처음 정의가 잘 맞지 않으면 다른 방법을
-- 시도해 보자.
-- 
--     Note 2: you can skip this exercise until you are ready to start
--     extending the later proofs. *)
-- 참고 2. 뒤에 나오는 증명을 확장할 준비가 될 때까지 이 연습문제를 건너뛰어도 된다.
-- 
-- Fixpoint N (T:ty) (t:tm) : Prop :=
--   empty |-- t \in T /\ halts t /\
--   (match T with
--    | <{ Bool }>  => True
--    | <{ T1 -> T2 }> => (forall s, N T1 s -> N T2 <{t s}> )
-- 
--    (* ... edit the next line when dealing with products *)
-- 곱 타입을 다룰 때 다음 줄을 수정한다.
--    | <{ T1 * T2 }> => False    (* FILL IN HERE *)
--    end).
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_N_products : option (nat*string) := None.
-- (** [] *)
-- 
-- (** As immediate consequences of this definition, we have that every
--     element of every set [N_T] halts in a value and is closed with
--     type [T] :*)
-- 이 정의에서 곧바로 두 사실이 따라온다. 어떤 [N_T]의 원소든 값에 도달해 멈추며, 타입이 [T]인 닫힌
-- 항이다.
-- 
-- Lemma N_halts : forall {T t}, N T t -> halts t.
-- Proof.
--   intros.
--   destruct T; unfold N in H; destruct H as [_ [H _]]; assumption.
-- Qed.
-- 
-- Lemma N_typable_empty : forall {T t}, N T t -> empty |-- t \in T.
-- Proof.
--   intros.
--   destruct T; unfold N in H; destruct H as [H _]; assumption.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** **  Membership in [N_T] Is Invariant Under Reduction *)
-- ** 환원해도 [N_T] 소속 여부는 변하지 않는다
-- 
-- (** There's a deeper property of [N_T] that will turn out to be
--    essential for the normalization proof, namely that membership in
--    [N_T] is _invariant_ under reduction.  We will need this property
--    in both directions, i.e., both to show that a term in [N_T] stays
--    in [N_T] when it takes a forward step, and to show that any term
--    that ends up in [N_T] after a step must have been in [N_T] to
--    begin with.  This means that, if any term in a chain of reductions
--    is in [N_T], then so is every other (well-typed) term. We will use
--    this to establish that well-typed abstraction terms are indeed in [N_T].
-- 정규화 증명에서 중요한 [N_T]의 또 다른 성질은 [N_T] 소속 여부가 환원에 대해 _불변_이라는 점이다.
-- 이 성질은 양방향 모두 필요하다. [N_T]의 항을 한 단계 환원해도 [N_T]에 남고, 반대로 한 단계
-- 환원한 결과가 [N_T]에 속하면 원래 항도 [N_T]에 속한다. 따라서 이어지는 환원 과정에서 한 항이
-- [N_T]에 속하면 다른 모든 타입이 올바른 항도 [N_T]에 속한다. 이를 이용해 타입이 올바른 추상이
-- 실제로 [N_T]에 속함을 보인다.
-- 
--    This lemma is similar to the [step_preserves_halting] property we
--    gave above, but the proof is more complicated because it makes
--    fundamental use of the structure of types.  Each direction of the
--    lemma proceeds by induction on the type [T].
-- 이 보조정리는 앞에서 다룬 [step_preserves_halting]과 비슷하다. 다만 타입의 구조를 본질적으로
-- 이용하므로 증명은 더 복잡하다. 각 방향을 타입 [T]에 대한 귀납법으로 증명한다.
-- 
--    One requirement for staying in [N_T] is to stay in type [T]. In
--    the forward direction, we get this from ordinary type
--    preservation. The product case is left as an exercise for you. *)
-- [N_T]에 계속 속하려면 우선 타입이 [T]로 유지되어야 한다. 순방향에서는 통상적인 타입 보존성으로
-- 이 조건을 얻는다. 곱 타입의 경우는 연습문제로 남긴다.
-- 
-- (** **** Exercise: 3 stars, standard (step_preserves_N) *)
-- **** 연습문제: 별 3개, 표준 (step_preserves_N)
-- 
-- Lemma step_preserves_N: forall {T t t'}, (t --> t') -> N T t -> N T t'.
-- Proof.
--  induction T;  intros t t' E Nt; simpl in Nt |- *;
--                destruct Nt as [typable_empty_t [halts_t NN]].
--   - (* Bool *)
-- 불리언 타입
--     split;[|split].
--     + eapply preservation; eauto.
--     + apply (step_preserves_halting E); eauto.
--     + auto.
--   - (* Arrow *)
-- 함수 타입
--     split;[|split].
--     + eapply preservation; eauto.
--     + apply (step_preserves_halting E); eauto.
--     + intros.
--       eapply IHT2.
--       * apply ST_App1. apply E.
--       * apply NN; auto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The generalization to multiple steps is trivial: *)
-- 여러 단계로 일반화하는 것은 간단하다.
-- 
-- Lemma multistep_preserves_N : forall {T t t'},
--   (t -->* t') -> N T t -> N T t'.
-- Proof.
--   intros T t t' STM; induction STM; intros.
--   - assumption.
--   - apply IHSTM. eapply step_preserves_N.
--     + apply H.
--     + assumption.
-- Qed.
-- 
-- (** In the reverse direction, we must add the fact that [t] has type
--    [T] _before_ stepping as an additional hypothesis, because
--    _subject expansion_ does not hold for this language (see [StlcProp]). *)
-- 역방향에서는 한 단계 환원하기 _전_에 [t]의 타입이 [T]였다는 사실을 가정으로 추가해야 한다. 이
-- 언어에서는 [StlcProp] 장에서 보았듯이 _역방향 타입 보존성(subject expansion)_이 성립하지 않기
-- 때문이다.
-- 
-- (** **** Exercise: 4 stars, standard, especially useful (step_preserves_N') *)
-- **** 연습문제: 별 4개, 표준, 특히 유용 (step_preserves_N')
-- 
-- Lemma step_preserves_N' : forall {T t t'},
--   empty |-- t \in T -> (t --> t') -> N T t' -> N T t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Lemma multistep_preserves_N' : forall {T t} t',
--   empty |-- t \in T -> (t -->* t') -> N T t' -> N T t.
-- Proof.
--   intros T t t' HT STM.
--   induction STM; intros.
--     assumption.
--     eapply step_preserves_N'.  assumption. apply H. apply IHSTM.
--     eapply preservation;  eauto. auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Second Proof Attempt *)
-- ** 두 번째 증명 시도
-- 
-- (** Given the [N_halts] lemma, the task of proving normalization
--     reduces to proving that every well-typed closed term of type [T]
--     is a member of [N_T]. So let's attempt to prove that fact, again
--     by induction on the typing derivation.  We'll ultimately get stuck
--     again, but the failed proof sketch will again be instructive.
-- [N_halts]에 따르면 정규화를 증명하려면 타입 [T]를 갖는 모든 닫힌 항이 [N_T]의 원소임을 보이면
-- 된다. 이번에도 타이핑 유도에 귀납법을 적용해 보자. 결국 다시 막히겠지만, 어디서 실패하는지
-- 살펴보면 다음 증명의 실마리가 보인다.
-- 
--     Unlike our previous attempt, the difficult part of this proof will
--     be in the [Abs] case, while the [App] case will fall out directly
--     from the definition of [N_T].
-- 이번에 막히는 곳은 앞서와 달리 [Abs]의 경우다. [App]의 경우는 [N_T]의 정의에서 바로 따라온다.
-- *)
-- 
-- Lemma typable_N_try1: forall t T,
--     empty |-- t \in T ->
--     N T t.
-- Proof.
--   intros t T HT.
--   remember empty as Gamma.  (* as before, we must do this to induct
--                                over HT. *)
-- 앞에서와 마찬가지로 HT에 귀납법을 적용하려면 이 과정이 필요하다.
--   induction HT; subst Gamma; intros.
--   - (* Var *)
--     (* This case is again impossible because [t] is closed. *)
-- [t]가 닫혀 있으므로 이번에도 이 경우는 불가능하다.
--     rewrite apply_empty in H.  inv H.
--   - (* Abs *)
--     simpl; split; [| split].
--     + econstructor; eauto.
--     + eapply value_halts. econstructor.
--     + intros s NS.
--       (* This is now the hard (sub)case.
--          Taking stock of what we know, we first observe that
--          [s] reduces to a value [v] *)
-- 이제 어려운 경우에 이르렀다. 알고 있는 사실부터 짚어 보면, 우선 [s]가 어떤 값 [v]로 환원된다.
--       destruct (N_halts NS) as [v [STV V]].
--       (* Moreover, using the invariance of [N] under reduction,
--          we know that [v] is in [N T2]. *)
-- 또한 환원해도 [N] 소속 여부가 변하지 않으므로 [v]는 [N T2]에 속한다.
--       assert (NV: N T2 v) by (eapply multistep_preserves_N; eauto).
--       (* Also, the application in the goal reduces to a substitution. *)
-- 목표에 있는 함수 적용은 치환으로 환원된다.
--       assert (ST: <{ (\ x : T2, t1) s }> -->* <{ [x := v] t1 }>).
--       { eapply multi_trans with <{ (\ x : T2, t1) v }>.
--         - clear - STV. induction STV; eauto. (* using ST_App2 *)
-- ST_App2 사용
--         - eapply multi_trans.
--           + eapply multi_R; eapply ST_AppAbs; auto.
--           + eapply multi_refl.
--       }
--       (* And the application in the gaol is well-typed *)
-- 목표에 있는 함수 적용의 타입도 올바르다.
--       assert (empty |-- (\x : T2, t1) s \in T1).
--       { econstructor.
--         - econstructor; eauto.
--         - eapply N_typable_empty; eauto.
--       }
--       (* Now we can use the the invariance of [N] under
--          reverse steps to simplify the goal. *)
-- 이제 환원을 거슬러도 [N] 소속 여부가 변하지 않는다는 성질을 써서 목표를 단순화할 수 있다.
--       eapply multistep_preserves_N'; eauto.
--       (* Alas, we have no way to prove this goal!  If we knew that
--          [t1] was in [N], the goal would be plausible: substituting
--          an N term into a N body "should" give a N result. And
--          since [t1] is a subterm of the original application, we might
--          hope that the induction hypothesis would tell us something
--          useful about it.  But in fact, the induction hypothesis
--          [IHHT] is completely useless, since its assumption
--          [((x) |-> T2) = empty] is false!  Moreover, the conclusion
--          [N T1 t1] of [IHHT] doesn't make sense anyway, since all
--          terms in [N] are closed but [t1] may contain [x] free.
--          All this suggests that we need an even more general induction
--          hypothesis that talks about open terms. *)
-- 하지만 여기서 목표를 증명할 방법이 없다. [t1]이 [N]에 속한다고 알았다면, N에 속하는 본문에 N에
-- 속하는 항을 치환한 결과도 N에 속하리라는 기대가 그럴듯하다. [t1]은 원래 함수 적용의 부분항이므로
-- 귀납 가설에서 유용한 사실을 얻을 수도 있을 것 같다. 그러나 귀납 가설 [IHHT]의 전제
-- [((x) |-> T2) = empty]가 거짓이어서 적용할 수 없다. 결론 [N T1 t1]에도 문제가 있다. [N]의 항은
-- 모두 닫혀 있어야 하는데 [t1]에는 [x]가 자유롭게 나타날 수 있다. 따라서 열린 항도 다루도록 귀납
-- 가설을 한 번 더 일반화해야 한다.
--       admit. (* impossible! *)
-- 성립할 수 없다!
--   - (* App *)
--     (* at least this case is now immediate, as we expected *)
-- 예상대로 적어도 이 경우는 이제 바로 성립한다.
--     eapply IHHT1; eauto.
-- Abort.
-- 
-- (* ================================================================= *)
-- (** ** Closing Multi-substitutions and Instantiations *)
-- ** 항을 닫는 다중 치환과 구체화
-- 
-- (** The upshot of this failed proof attempt is that we need another
--     generalization to state and prove [typable_N] properly.  To
--     recap: Since we are arguing by induction, the demonstration that a
--     term [\x : T1, t2] belongs to [N_(T1->T2)] should involve
--     applying the induction hypothesis to show that [t2] belongs to
--     [N_T2].  But [N_T2] is defined to be a set of _closed_
--     terms, while [t2] may contain [x] free, so this does not make
--     sense.
-- 이번 시도가 보여 준 것은 [typable_N]의 명제를 세우고 증명하려면 한 번 더 일반화해야 한다는
-- 점이다. 귀납법으로 [\x : T1, t2]가 [N_(T1->T2)]에 속함을 보이려면, 귀납 가설을 적용해 [t2]가
-- [N_T2]에 속함을 보여야 할 것이다. 하지만 [N_T2]는 _닫힌_ 항들의 집합이고 [t2]에는 [x]가 자유롭게
-- 나타날 수 있어 이 주장은 맞지 않는다.
-- 
--     We resolve this problem by using a standard trick to suitably
--     generalize the induction hypothesis: instead of proving a
--     statement involving a closed term, we generalize it to cover all
--     closed _instances_ of an open term [t] that satisfy N.
--     Informally, the statement of the lemma will look like this:
-- 이를 해결하기 위해 귀납 가설을 일반화하는 표준적인 방법을 쓴다. 하나의 닫힌 항에 대한 명제에서
-- 출발해, N을 만족하는 값들을 열린 항 [t]에 대입하여 얻는 모든 닫힌 _인스턴스_를 다루도록 한다.
-- 보조정리를 비형식적으로 쓰면 다음과 같다.
-- 
--     If [x1:T1,..xn:Tn |-- t : T] and [v1,...,vn] are values such that
--     [N T1 v1], [N T2 v2], ..., [N Tn vn], then [N T
--     ([x1:=v1][x2:=v2]...[xn:=vn]t)].
-- [x1:T1,..xn:Tn |-- t : T]이고 값 [v1,...,vn]이 각각 [N T1 v1], [N T2 v2], …, [N Tn vn]을
-- 만족하면 [N T ([x1:=v1][x2:=v2]...[xn:=vn]t)]가 성립한다.
-- 
--     The proof will proceed by induction on the typing derivation
--     [x1:T1,..xn:Tn |-- t : T]; the most interesting case will be the
--     one for abstraction.
-- 타이핑 유도 [x1:T1,..xn:Tn |-- t : T]에 귀납법을 적용해 증명한다. 가장 눈여겨볼 경우는 추상이다.
-- 
--     However, before we can proceed to formalize the statement and
--     proof of the lemma, we'll need to take a detour to build some
--     (rather tedious) machinery to deal with the fact that we are
--     performing _multiple_ substitutions on term [t] and _multiple_
--     extensions of the typing context.  In particular, we must be
--     precise about the order in which the substitutions occur and how
--     they act on each other.  Often these details are simply elided in
--     informal paper proofs, but of course Rocq won't let us do
--     that. Since here we are substituting closed terms, we don't need
--     to worry about how one substitution might affect the term put in
--     place by another.  But we still do need to worry about the _order_
--     of substitutions, because it is quite possible for the same
--     variable name to appear multiple times among the [x1,...xn] with
--     different associated [vi] and [Ti].
-- 보조정리의 명제와 증명을 형식화하기 전에 항 [t]에 _여러_ 치환을 적용하고 타입 문맥을 _여러 번_
-- 확장하는 데 필요한 다소 번거로운 정의를 마련해야 한다. 특히 치환의 순서와 서로에게 미치는 영향을
-- 정확히 정해야 한다. 종이 위의 비형식적 증명에서는 자주 생략하지만 Rocq에서는 건너뛸 수 없다.
-- 여기서는 닫힌 항으로 치환하므로 다른 치환으로 이미 집어넣은 항이 변할 걱정은 없다. 그래도 치환의
-- _순서_는 중요하다. [x1,...xn]에 같은 이름이 여러 번 나오면서 서로 다른 [vi]와 [Ti]에 대응할 수
-- 있기 때문이다.
-- 
--     To make everything precise, we will assume that typing context
--     updates are performed from right to left, and multiple term
--     substitutions are performed from left to right.  To see that this
--     is consistent, suppose we have a type assignment written as
--     [...,y:Bool,...,y:Bool*Bool,...]  and a corresponding term
--     substitution written as [...[y:=true]...[y:=(false,false)]...t].
--     Since contexts are extended from right to left, the binding
--     [y:Bool] hides the binding [y:Bool*Bool]; since substitutions are
--     performed left to right, we do the substitution [y:=true] first,
--     so the substitution [y:=(false,false)] has no effect. Substitution
--     thus correctly preserves the type of the term.
-- 타입 문맥은 오른쪽에서 왼쪽으로 갱신하고 항의 다중 치환은 왼쪽에서 오른쪽으로 적용한다고 정하자.
-- 이 두 순서가 맞물리는 모습을 예로 보자. 타입 할당이 [...,y:Bool,...,y:Bool*Bool,...]이고 항의
-- 치환이 [...[y:=true]...[y:=(false,false)]...t]라고 하자. 문맥을 오른쪽부터 확장하므로 [y:Bool]이
-- [y:Bool*Bool]을 가린다. 치환은 왼쪽부터 하므로 [y:=true]가 먼저 적용되고, 나중에
-- [y:=(false,false)]를 적용해도 바뀌는 것이 없다. 따라서 치환이 항의 타입을 올바르게 보존한다.
-- 
--     With these points in mind, the following definitions should make
--     sense.
-- 이 순서를 염두에 두고 다음 정의를 살펴보자.
-- 
--     A _multi-substitution_ is the result of applying a list of
--     substitutions, which we call an _environment_. *)
-- 치환들의 리스트를 _환경_이라 부르고, 이 리스트의 치환을 차례로 적용한 결과를 _다중 치환_이라고
-- 한다.
-- 
-- Definition env := list (string * tm).
-- 
-- Fixpoint msubst (ss:env) (t:tm) : tm :=
-- match ss with
-- | nil => t
-- | ((x,s)::ss') => msubst ss' <{ [x:=s]t }>
-- end.
-- 
-- (** We need similar machinery to talk about repeated extension of a
--     typing context using a list of (variable, type) pairs, which we
--     call a _type assignment_. This is a more concrete representation
--     of typing contexts than the partial maps (developed in
--     [Maps]) that we have used up to this point. Representing
--     maps as functions is appealingly simple for many purposes, but
--     it has one major drawback: we cannot enumerate the domain of a
--     map or perform induction over it.  We _can_ do induction over
--     type assignments, and this turns out to be very useful. *)
-- 타입 문맥을 여러 차례 확장할 때도 비슷한 장치가 필요하다. (변수, 타입) 쌍의 리스트를 _타입
-- 할당_이라 부른다. 이는 지금까지 사용한 [Maps] 장의 부분 맵보다 타입 문맥을 더 구체적으로
-- 표현한다. 맵을 함수로 표현하면 많은 경우 간단하지만, 정의역을 열거하거나 그 위에서 귀납법을 쓸
-- 수 없다는 단점이 있다. 반면 타입 할당에는 귀납법을 쓸 수 있고, 이 성질은 뒤에서 유용하다.
-- 
-- Definition tass := list (string * ty).
-- 
-- Fixpoint mupdate (Gamma : context) (xts : tass) : context :=
--   match xts with
--   | nil => Gamma
--   | ((x,v)::xts') => update (mupdate Gamma xts') x v
--   end.
-- 
-- (** A type assignment is readily converted into a typing context. *)
-- 타입 할당은 타입 문맥으로 쉽게 변환할 수 있다.
-- 
-- Definition tass_context (c:tass) := mupdate empty c.
-- Hint Unfold tass_context : core.
-- 
-- (** Finally, we describe the combination of a type assignment and a
--     value environment that have the same domain and where
--     corresponding type and value elements are related. We call this an
--     _instantiation_.  We parameterize the definition over an arbitrary
--     type-indexed predicate R over closed terms, since many properties
--     of instantiations don't depend on the specific choice of R. (This will
--     allow us to reuse these definitions and properties on other logical
--     predicates besides N later in the chapter.) *)
-- 마지막으로 타입 할당과 값 환경을 짝짓는다. 둘의 정의역이 같고 대응하는 타입과 값이 주어진 관계를
-- 만족하는 짝을 _구체화(instantiation)_라고 한다. 구체화의 여러 성질은 어떤 관계를 골랐는지와
-- 무관하므로 닫힌 항에 대한 임의의 타입 색인 술어 R을 매개변수로 둔다. 이렇게 하면 이 장 뒤쪽에서
-- N 이외의 논리적 술어에도 같은 정의와 성질을 사용할 수 있다.
-- 
-- Definition R_closed (R: ty -> tm -> Prop) :=
--   forall T t, R T t -> closed t.
-- Hint Unfold R_closed : core.
-- 
-- Inductive instantiation (R: ty -> tm -> Prop)  (RC: R_closed R) :
--                                             tass -> env -> Prop :=
-- | V_nil :
--     instantiation R RC nil nil
-- | V_cons : forall x T v c e,
--     value v -> R T v ->
--     instantiation R RC c e ->
--     instantiation R RC ((x,T)::c) ((x,v)::e).
-- Hint Constructors instantiation: core.
-- 
-- (** We now proceed to prove various properties of these definitions. *)
-- 이제 이 정의들로부터 여러 성질을 증명한다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** More Substitution Facts *)
-- *** 치환에 관한 추가 성질
-- 
-- (** First we need some additional lemmas on (ordinary)
--     substitution. These will ultimately support lemmas about how
--     single substitutions and multi-substitutions commute. *)
-- 먼저 보통의 단일 치환에 관한 보조정리 몇 개가 더 필요하다. 이 정리들은 뒤에서 단일 치환과 다중
-- 치환의 순서를 어떻게 바꿀 수 있는지 보일 때 쓰인다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (vacuous_substitution) *)
-- **** 연습문제: 별 3개, 표준, 선택 (vacuous_substitution)
-- 
-- (** Show that substituting for a variable which doesn't appear (free) has
--     no effect. *)
-- 자유롭게 나타나지 않는 변수에 치환을 적용해도 항이 변하지 않음을 보이라.
-- 
-- Lemma vacuous_substitution : forall {t x},
--      ~ appears_free_in x t  ->
--      forall t', <{ [x:=t']t }> = t.
-- Proof with eauto.
--   induction t; intros; simpl...
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Substituting over a closed term has no effect. *)
-- 닫힌 항에 치환을 적용해도 항은 변하지 않는다.
-- 
-- Lemma subst_closed: forall {t},
--      closed t  ->
--      forall x t', <{ [x:=t']t }> = t.
-- Proof.
--   intros. apply vacuous_substitution; auto.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard, optional (subst_not_afi) *)
-- **** 연습문제: 별 3개, 표준, 선택 (subst_not_afi)
-- 
-- (** Show that after substituting for a variable (with a closed term),
--     that variable is no longer free. Proof is by induction on [t]. *)
-- 변수를 닫힌 항으로 치환하고 나면 그 변수가 더 이상 자유롭게 나타나지 않음을 보이라. [t]에 대한
-- 귀납법으로 증명한다.
-- 
-- Lemma subst_not_afi : forall {t x v},
--     closed v ->  ~ appears_free_in x <{ [x:=v]t }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Substituting for the same variable twice has no effect. *)
-- 같은 변수에 두 번 치환해도 첫 치환의 결과는 달라지지 않는다.
-- 
-- Lemma duplicate_subst : forall {t' x t v},
--   closed v -> <{ [x:=t]([x:=v]t') }> = <{ [x:=v]t' }>.
-- Proof.
--   intros.
--   eapply vacuous_substitution.
--   apply subst_not_afi; auto.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard (swap_subst) *)
-- **** 연습문제: 별 3개, 표준 (swap_subst)
-- 
-- (** Changing the order of two (closed) substitutions for different
--     variables has no effect. Complete the following proof. *)
-- 서로 다른 두 변수에 닫힌 항을 치환할 때는 순서를 바꿔도 결과가 같다. 다음 증명을 완성하라.
-- 
-- Lemma swap_subst : forall {t x x1 v v1},
--     x <> x1 ->
--     closed v -> closed v1 ->
--     <{ [x1:=v1]([x:=v]t) }> = <{ [x:=v]([x1:=v1]t) }>.
-- Proof with eauto.
--  induction t; intros; simpl.
--   - (* var *)
-- 변수(var)
--    destruct (eqb_spec x s); destruct (eqb_spec x1 s).
--    + subst. exfalso...
--    + subst. simpl. rewrite eqb_refl. apply subst_closed...
--    + subst. simpl. rewrite eqb_refl. symmetry. apply subst_closed...
--    + simpl. rewrite <- eqb_neq in n; rewrite n.
--      rewrite <- eqb_neq in n0; rewrite n0...
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Properties of Multi-Substitutions *)
-- *** 다중 치환의 성질
-- 
-- (** We can distribute [msubst] over [subst] provided that all
--     substituted terms are closed. But we need to adjust the
--     environment on the right-hand side to account for the possibility
--     that the multi-substitution has duplicate variable names. *)
-- 치환에 쓰는 항이 모두 닫혀 있으면 [msubst]를 [subst] 안으로 분배할 수 있다. 다만 다중 치환에
-- 같은 변수 이름이 여러 번 등장할 수 있으므로 우변의 환경을 조정해야 한다.
-- 
-- Fixpoint closed_env (e:env) :=
--   match e with
--   | nil => True
--   | (_,t)::e' => closed t /\ closed_env e'
--   end.
-- 
-- Fixpoint remove (n:string) (e: env) : env :=
--   match e with
--     | nil => nil
--     | ((n',x)::nxs') =>
--         if n' =? n then remove n nxs'
--         else (n',x)::(remove n nxs')
--   end.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (msubst_subst)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (msubst_subst)
-- 
--     Complete the following proof by induction on [e]. Hint: Use the lemmas
--     about substitution proved above! *)
-- [e]에 대한 귀납법으로 다음 증명을 완성하라. 앞에서 증명한 치환 보조정리를 활용해 보라.
-- 
-- Lemma msubst_subst: forall {e x v t},
--     closed v ->
--     closed_env e ->
--     msubst e <{ [x:=v]t }> = <{ [x:=v]  { msubst (remove x e) t }  }> .
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Multi-substituting into a closed term has no effect. *)
-- 닫힌 항에 다중 치환을 적용하면 원래 항을 그대로 얻는다.
-- Lemma msubst_closed: forall {t},
--     closed t ->
--     forall {ss}, msubst ss t = t.
-- Proof.
--   induction ss.
--   - reflexivity.
--   - destruct a. simpl. rewrite subst_closed; assumption.
-- Qed.
-- 
-- (** Next come a series of easy lemmas characterizing how [msubst]
--     distributes over each term form *)
-- 다음 보조정리들은 [msubst]가 각 형태의 항에 어떻게 분배되는지 보여 준다. 증명은 간단하다.
-- 
-- Lemma msubst_abs: forall {ss x T t},
--   msubst ss <{ \ x : T, t }> = <{ \x : T, {msubst (remove x ss) t} }>.
-- Proof.
--   induction ss; intros.
--   - reflexivity.
--   - destruct a. simpl. destruct (s =? x); simpl; auto.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (msubst_app) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (msubst_app)
-- 
-- Lemma msubst_app : forall {ss t1 t2},
--     msubst ss <{ t1 t2 }> = <{ {msubst ss t1} ({msubst ss t2}) }>.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** To complete the product cases of the main lemma below, you'll want
--     similar results on all the other term constructors; the proofs
--     are extremely similar to [msubst_app]. *)
-- 아래 핵심 보조정리에서 곱의 경우를 완성하려면 나머지 항 생성자에도 비슷한 결과가 필요하다.
-- 증명은 [msubst_app]과 거의 같다.
-- 
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** General Properties of Instantiations *)
-- *** 인스턴스화의 일반적인 성질
-- 
-- (** These don't depend on the underlying predicate R, and their proofs
--     are straightforward. *)
-- 이 성질들은 바탕이 되는 술어 R에 의존하지 않으며 증명도 간단하다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (instantiation_msubst)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (instantiation_msubst)
-- 
--     Applying the multi-substitution from an instantiation of R
--     to a variable of type [T] yields a term [t] such that R T t.  *)
-- R의 인스턴스화가 제공하는 다중 치환을 타입 [T]인 변수에 적용하면 R T t를 만족하는 항 [t]를
-- 얻는다.
-- 
-- Lemma instantiation_msubst : forall {R RC c e},
--     instantiation R RC c e ->
--     forall x T,
--       tass_context c x = Some T ->
--       R T (msubst e x).
-- Proof.
--   intros R RC c e V.
--   induction V; intros x' T' G.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (instantiation_env_closed)
-- **** 연습문제: 별 2개, 표준 (instantiation_env_closed)
-- 
--     The environment of an instantiation is always closed. *)
-- 인스턴스화의 환경은 항상 닫혀 있다.
-- 
-- Lemma instantiation_env_closed : forall {R RC c e},
--     instantiation R RC c e ->
--     closed_env e.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** **  Properties of N Instantiations *)
-- ** N 인스턴스화의 성질
-- 
-- (** The key lemma about preservation of typing under substitution can
--     be lifted to N-specific instantiations. *)
-- 치환이 타입을 보존한다는 핵심 보조정리를 N의 인스턴스화로 확장할 수 있다.
-- 
-- Lemma N_closed: R_closed N.
-- Proof.
--   unfold R_closed. intros.
--   eapply typable_empty__closed.
--   eapply N_typable_empty; eauto.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard (N_instantiation_preserves_typing) *)
-- **** 연습문제: 별 3개, 표준 (N_instantiation_preserves_typing)
-- 
-- Lemma N_instantiation_preserves_typing : forall {c e},
--      instantiation N N_closed c e ->
--      forall Gamma t S, (mupdate Gamma c) |-- t \in S ->
--      Gamma |-- { (msubst e t) } \in S.
-- Proof.
--     (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Congruence Lemmas on Multistep *)
-- ** 다단계 축약의 합동 보조정리
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (multistep_App2) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (multistep_App2)
-- 
-- (** If we can reduce the right-hand side of an application, we can
--     reduce the whole application. *)
-- 함수 적용에서 오른쪽 항을 축약할 수 있으면 적용식 전체도 축약할 수 있다.
-- 
-- Lemma multistep_App2 : forall {v t t'},
--   value v -> (t -->* t') -> <{ v t }> -->* <{ v t' }>.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** To complete the conditional and product cases of the main lemma below,
--     you'll want similar lemmas; add them as the demand arises (the proofs
--     are essentially identical). *)
-- 아래 핵심 보조정리에서 조건식과 곱의 경우를 완성하려면 비슷한 보조정리가 필요하다. 증명은 거의
-- 같으므로 필요할 때마다 추가하라.
-- 
-- 
-- (* ================================================================= *)
-- (** ** Completed Proof using N *)
-- ** N으로 증명 마무리하기
-- 
-- (** **** Exercise: 5 stars, standard, especially useful (typable_N) *)
-- **** 연습문제: 별 5개, 표준, 특히 유용 (typable_N)
-- 
-- (** At long last, the main lemma! The conditional and product cases are
--     left for you. *)
-- 이제 핵심 보조정리를 증명할 차례다. 조건식과 곱의 경우는 직접 완성하라.
-- 
-- Lemma typable_N : forall c {t T},
--     tass_context c |-- t \in T ->
--     forall e,
--     instantiation N N_closed c e ->
--     N T (msubst e t).
-- Proof.
--   intros c t T HT.
--   (* We need to generalize the form of the
--      hypothesis a bit before invoking induction *)
-- 귀납법을 적용하기 전에 가설의 형태를 조금 일반화해야 한다.
--   remember (tass_context c) as Gamma.
--   generalize dependent c.
--   induction HT; intros c HeqGamma e V;
--     try rewrite HeqGamma in *; clear HeqGamma.
--   - (* T_Var *)
--     eapply instantiation_msubst; eauto.
--   - (* T_Abs *)
--     simpl.
--     split;[|split].
--     + eapply N_instantiation_preserves_typing; eauto.
--     + rewrite msubst_abs. apply value_halts. apply v_abs.
--     + intros.
--       destruct (N_halts H) as [v [P Q]].
--       pose proof (multistep_preserves_N P H).
--       apply multistep_preserves_N' with (msubst ((x,v)::e) t1).
--       * eapply T_App.
--         -- eapply N_instantiation_preserves_typing; eauto.
--         -- eapply N_typable_empty; auto.
--       * rewrite msubst_abs.
--         eapply multi_trans.
--         -- eapply multistep_App2; eauto.
--         -- eapply multi_R.
--            simpl. rewrite msubst_subst.
--            ++ eapply ST_AppAbs; eauto.
--            ++ eapply typable_empty__closed.
--               apply (N_typable_empty H0).
--            ++ eapply instantiation_env_closed; eauto.
--      * eapply (IHHT ((x,T2)::c)).
--        -- auto.
--        -- constructor; auto.
-- 
--   - (* T_App *)
--     rewrite msubst_app.
--     edestruct IHHT1 as [_ [_ P1]]; eauto.  fold N in P1.
--     apply P1. eapply IHHT2; auto.
-- 
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** And the final theorem: *)
-- 마지막으로 다음 정리를 얻는다.
-- 
-- Theorem normalization : forall t T, empty |-- t \in T -> halts t.
-- Proof.
--   intros.
--   replace t with (msubst nil t) by reflexivity.
--   eapply N_halts.
--   apply (typable_N nil); eauto.
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * Type Safety via a Logical Predicate (Optional) *)
-- * 논리 술어로 증명하는 타입 안전성 (선택)
-- 
-- (** In this section, we further illustrate the proof technique of
--     logical predicates by developing a proof of type safety for the
--     simply typed lambda calculus which works rather differently than
--     the standard one based on progress and preservation that we
--     studied in [StlcProp]. In this alternative approach, we
--     define a notion of _semantic_ type safety as a logical predicate
--     over terms that trivially implies the property that evaluation
--     cannot get stuck. Then we prove that syntactically well-typed
--     terms obey this predicate.
-- 여기서는 단순 타입 람다 계산의 타입 안전성을 증명하면서 논리 술어를 활용하는 방법을 더 살펴본다.
-- [StlcProp]에서 배운 진행성과 보존성에 기초한 표준 증명과는 접근이 상당히 다르다. 먼저 항에 대한
-- 논리 술어로 _의미론적_ 타입 안전성을 정의한다. 이 술어를 만족하면 평가 도중 막힐 수 없다는
-- 성질이 곧바로 따라온다. 그런 다음 구문적으로 타입이 올바른 항이 이 술어를 만족함을 증명한다.
-- 
--     The overall shape of this proof will be similar to that of the
--     normalization proof. The logical predicate definition will again
--     give us a stronger induction hypothesis for reasoning about
--     functions (and booleans and pairs), although the technical details
--     will be a bit different. To deal with open terms, we will be able
--     to re-use the machinery of multi-substitutions and instantiations
--     that we developed earlier in this chapter. Studying and
--     completing the proof should give you an deeper understanding of
--     how logical predicates (and, more generally, logical relations)
--     can be used.
-- 증명의 큰 흐름은 정규화 증명과 비슷하다. 기술적인 세부 사항은 조금 달라도, 이번에도 논리 술어의
-- 정의 덕분에 함수와 불리언, 쌍에 관해 더 강한 귀납 가설을 얻는다. 열린 항을 다룰 때는 이 장
-- 앞부분에서 마련한 다중 치환과 인스턴스화를 다시 쓸 수 있다. 증명을 따라가며 빈 부분을 채워 보면
-- 논리 술어와, 더 일반적으로는 논리 관계를 어떻게 활용하는지 더 깊이 이해할 수 있다.
-- 
--     In addition, this proof provides an introduction to the idea of
--     "semantic typing," Semantic typing allows us to type many terms
--     that don't have valid syntactic types; we'll see some examples
--     below. And while the semantic safety proof for STLC is
--     undoubtedly more complicated than the standard syntactic
--     one using progress and preservation, it may generalize better to
--     complex real-world languages, such as Rust, that support
--     encapsulated _unsafe_ computations (although these are beyond
--     the scope of this chapter). *)
-- 이 증명은 ‘의미론적 타입 부여’라는 개념도 소개한다. 의미론적으로는 구문적 타입을 부여할 수 없는
-- 여러 항에도 타입을 줄 수 있다. 아래에서 예를 살펴본다. STLC의 의미론적 안전성 증명은 진행성과
-- 보존성을 활용하는 표준 구문론적 증명보다 확실히 복잡하다. 하지만 Rust처럼 _안전하지 않은_ 계산을
-- 캡슐화할 수 있는 복잡한 실제 언어로는 더 쉽게 일반화할 수도 있다. 그런 언어는 이 장의 범위를
-- 벗어난다.
-- 
-- (** We begin by giving a compact characterization of what it means for
--     a term to be _safe_, namely that it never gets stuck. *)
-- 먼저 항이 _안전하다_는 말, 곧 평가가 결코 막히지 않는다는 말의 뜻을 간단히 정의하자.
-- 
-- Definition safe  (t:tm) : Prop :=
--   forall t', t -->* t' -> step_normal_form t' -> value t'.
-- 
-- (* ================================================================= *)
-- (** ** First Proof Attempt *)
-- ** 첫 번째 증명 시도
-- 
-- (** Our ultimate goal is to show that every syntactically well-typed
--     term is safe in this sense. We know this can be done by
--     alternating uses of progress and preservation, but it is once again
--     instructive to attempt a direct inductive proof and see where the
--     argument fails to go through.
-- 궁극적인 목표는 구문적으로 타입이 올바른 항이 모두 이 의미에서 안전함을 보이는 것이다. 진행성과
-- 보존성을 번갈아 적용해 증명할 수 있다는 것은 이미 안다. 이번에도 직접 귀납 증명을 시도하면서
-- 논증이 어디에서 막히는지 살펴보자.
-- 
--     Actually, we'll temporarily assume we have separately proved
--     preservation, so really this theorem can be viewed as an
--     alternative to the progress lemma which deals with entire
--     normalizing sequences of steps rather than just a single step at a
--     time. *)
-- 여기서는 일단 보존성을 따로 증명했다고 가정한다. 따라서 이 정리는 한 번에 한 단계만 다루는
-- 진행성 보조정리 대신, 정규형에 이르는 전체 축약열을 다루는 정리로 볼 수 있다.
-- 
-- Theorem type_soundness_try1: forall t T, empty |-- t \in T -> safe t.
-- Proof.
--   remember empty as Gamma. (* As before, we must do this to induct
--                               over HT. *)
-- 앞에서처럼 HT에 귀납법을 적용하려면 이 과정이 필요하다.
--   intros t T HT.
--   unfold safe.
--   induction HT; subst Gamma; intros t' ST.
--   - (* T_Var *)
--     (* This case is impossible because [t] is typable in an empty
--        environment. *)
-- [t]는 빈 환경에서 타입을 부여할 수 있으므로 이 경우는 불가능하다.
--     inv H.
--   - (* T_Abs *)
--     (* This case is immediate because [t] is already a value (and
--        cannot step further). *)
-- [t]는 이미 값이어서 더 진행할 수 없으므로 이 경우는 바로 성립한다.
--     inv ST.
--     + econstructor.
--     + inv H.
--   - (* T_App *)
--     intros NFt'.
--     (* This is the hard case. The only way [t'] can be a value is if
--        the [ST] sequence somehow uses the [ST_AppAbs] rule (otherwise it
--        gets stuck at some kind of application term, which is never a
--        value).  To make that rule applicable, [t1] must reduce to an
--        abstraction term and [t2] must reduce to a value.  With some effort,
--        we can establish these facts... *)
-- 이 경우가 어렵다. [t']가 값이 되려면 축약열 [ST] 어딘가에서 [ST_AppAbs] 규칙을 써야 한다. 그렇지
-- 않으면 어떤 적용식에서 멈추고, 적용식은 결코 값이 아니다. 그 규칙을 적용하려면 [t1]은 추상화
-- 항으로, [t2]는 값으로 축약되어야 한다. 이 두 사실은 조금 수고하면 보일 수 있다.
--     (* First, we can analyze [ST] to see that [t1] must step to a
--        normal form somewhere along the way to [t'] (by zero or more
--        uses of [ST_App1]). *)
-- 먼저 [ST]를 분석하면 [t']에 이르는 도중에 [ST_App1]을 0번 이상 적용하여 [t1]이 정규형에 도달해야
-- 함을 알 수 있다.
--     assert (N1: exists t1', t1 -->* t1'
--                             /\ step_normal_form t1'
--                             /\ <{ t1' t2 }> -->* t').
--     { admit. (* this is provable by induction on [ST] *) }
-- 이는 [ST]에 대한 귀납법으로 증명할 수 있다.
--     destruct N1 as [t1' [ST1 [NF1 RST1]]].
--     (* The first induction hypothesis says [t1'] must be a value. *)
-- 첫 번째 귀납 가설에 따르면 [t1']은 값이어야 한다.
--     assert (V1: value t1') by (eapply IHHT1; eauto).
--     (* We can now use preservation to show that [t1'] has type [Ty_Arrow]. *)
-- 이제 보존성을 적용하면 [t1']의 타입이 [Ty_Arrow]임을 보일 수 있다.
--     assert (HT1': empty |-- t1' \in (T2 -> T1)).
--     { clear - HT1 ST1. induction ST1; eauto using preservation. }
--     (* And a value of type [Ty_Arrow] must be an abstraction term. *)
-- 타입이 [Ty_Arrow]인 값은 반드시 추상화 항이다.
--     inversion HT1'; subst; try (inv V1; fail).
--     (* Now, analyzing [RST1], we can see that [t2] must step to a
--        normal form somewhere along the way to [t1'] (by zero or more
--        uses of [ST_App2]). *)
-- 이제 [RST1]을 분석하면 [t1']에 이르는 도중에 [ST_App2]를 0번 이상 적용하여 [t2]가 정규형에
-- 도달해야 함을 알 수 있다.
--     assert (N2: exists t2', t2 -->* t2'
--                             /\ step_normal_form t2'
--                              /\ <{ (\ x: T2, t0) t2' }> -->* t').
--     { admit. (* this is provable by induction on [RST1] *) }
-- 이는 [RST1]에 대한 귀납법으로 증명할 수 있다.
--     destruct N2 as [t2' [ST2 [NF2 RST2]]].
--     (* And by the second induction hypothesis, [t2'] must be a value. *)
-- 두 번째 귀납 가설에 따르면 [t2']는 값이어야 한다.
--     assert (V2: value t2') by (eapply IHHT2; eauto).
--     (* Now we finally have enough facts to apply the [St_AppAbs]
--        rule. *)
-- 이제야 [St_AppAbs]를 적용하는 데 필요한 사실이 모두 모였다.
--     assert (ONE:  <{ (\ x: T2, t0) t2' }> --> <{ [x := t2'] t0 }>).
--     { apply ST_AppAbs; eauto. }
--     (* But unfortunately, we have no induction hypothesis that tells
--        us anything about the behavior of [t0], much less [[x := t2'] t0]
--        (which is not even a syntactic subterm of our original [t]).
--        So we cannot proceed any further with this case.  (The
--        remaining cases actually go through successfully.) *)
-- 그러나 [t0]의 동작에 관해 알려 주는 귀납 가설이 없다. [[x := t2'] t0]에 관해서는 더더욱 알 수
-- 없다. 이 항은 원래 항 [t]의 구문적 부분항조차 아니다. 따라서 이 경우의 증명은 여기에서 막힌다.
-- 나머지 경우는 모두 증명할 수 있다.
-- Abort.
-- 
-- (* ================================================================= *)
-- (** ** [St] and [Sv] Predicates *)
-- ** 술어 [St]와 [Sv]
-- 
-- (** Examining this failed attempt, we can see the need for a stronger
--     induction hypothesis that talks about the behavior of the _bodies_
--     of abstractions (after substitution of a suitable argument). This
--     is similar to what we did in the normalization proof, and we will
--     again use a logical predicate for this purpose.
-- 방금 막힌 지점을 보면 적절한 인자를 치환한 뒤 추상화의 _본문_이 어떻게 동작하는지까지 알려 주는
-- 더 강한 귀납 가설이 필요하다. 정규화 증명과 비슷한 상황이므로 이번에도 논리 술어를 사용한다.
-- 
--     As before, our logical predicate [St] will be a type-indexed
--     predicate over closed terms.  Any term in [St] should be safe, but
--     moreover, if the term evaluates to an abstraction, the result of
--     applying that abstraction (to a safe value) should also be safe,
--     and so on.  (Similar considerations apply to pairs; as before, we
--     leave this case to you.)  This leads us to invent another logical
--     predicate [Sv] to characterize these "strongly safe" values.
--     The definitions of [St] and [Sv] need to be mutually recursive,
--     so we would want to write them like this:
-- 앞에서처럼 논리 술어 [St]는 타입을 지표로 삼아 닫힌 항에 대해 정의한다. [St]를 만족하는 항은
-- 안전해야 한다. 여기에 더해, 그 항이 추상화로 평가된다면 그 추상화를 안전한 값에 적용한 결과도
-- 안전해야 하며, 이후에도 같은 조건이 이어진다. 쌍도 같은 방식으로 생각할 수 있으므로 앞에서처럼
-- 연습으로 남긴다. 이렇게 ‘강한 의미에서 안전한’ 값을 나타내기 위해 또 다른 논리 술어 [Sv]를
-- 도입한다. [St]와 [Sv]는 서로 재귀적으로 정의해야 하므로 다음과 같이 쓰고 싶을 것이다.
-- 
--  [[
--     Fixpoint St (T:ty) (t: tm) : Prop :=
--        forall t', t -->* t' -> step_normal_form t' -> Sv T t'
--     with Sv (T:ty) (t:tm) {struct T}  : Prop :=
--        closed t /\
--           (match T with
--            | <{ Bool }> => (t = <{ true }> \/ t = <{ false }> )
--            | <{ T1 -> T2 }> =>
--                   exists x t2,
--                       t = <{ \x:T1,t2 }> /\
--                       forall s, Sv T1 s -> St T2 <{ [x:=s] t2 }>
--            | <{ T1 * T2 }> => ... (* left for you to fill in *)
-- 이 부분은 직접 채워라.
--            end).
-- 
--     Unfortunately, Rocq rejects these definitions because it cannot
--     convince itself that they are they are structurally recursive (on
--     [T]) as we have claimed. To get around that problem, we use a
--     standard trick of inlining the definition of [St] into [Sv],
--     obtaining the definitions below.  *)
-- 하지만 Rocq는 이 정의들을 받아들이지 않는다. 앞에서 선언한 대로 [T]에 대한 구조적 재귀라는 점을
-- 확인할 수 없기 때문이다. 이럴 때 흔히 쓰는 방법은 [Sv] 안에서 [St]를 호출하는 자리에 그 정의를
-- 직접 풀어 쓰는 것이다. 그러면 아래와 같은 정의를 얻는다.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (Sv_products)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (Sv_products)
-- 
--     Fix the product case for this definition. Note: you can skip this
--     exercise until you are ready to start extending the later proofs.
-- 이 정의에서 곱 타입의 경우를 고쳐라. 뒤의 증명을 확장할 준비가 될 때까지 이 문제를 미뤄도 좋다.
-- *)
-- 
-- Fixpoint Sv (T:ty) (t:tm) {struct T}  : Prop :=
--   closed t /\
--     (match T with
--      | <{ Bool }> => (t = <{ true }> \/ t = <{ false }> )
--      | <{ T1 -> T2 }> =>
--          exists x t2, t = <{ \x:T1,t2 }> /\
--                  (forall s, Sv T1 s ->
--                         (forall t', <{ [x := s] t2 }> -->* t' ->
--                                step_normal_form t' ->
--                                Sv T2 t'))
-- 
--    (* ... edit the next line when dealing with products *)
-- 곱 타입을 다룰 때 다음 줄을 수정한다.
--    | <{ T1 * T2 }> => False    (* FILL IN HERE *)
--      end).
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_Sv_products : option (nat*string) := None.
-- (** [] *)
-- 
-- Definition St (T:ty) (t: tm) : Prop :=
--   forall t', t -->* t' -> step_normal_form t' -> Sv T t'.
-- 
-- (** [Sv T] and [St T] are sometimes called the "value interpretation"
--     and "term (or expression) interpretation" of type [T]. They
--     characterize the values and terms that _behave like_ members of
--     that type should.
-- [Sv T]와 [St T]를 각각 타입 [T]의 ‘값 해석’과 ‘항 해석’(또는 ‘식 해석’)이라고도 한다. 이 두
-- 술어는 그 타입의 원소가 _동작해야 하는 방식_을 따르는 값과 항을 나타낸다.
-- 
--     Note that these predicates do _not_ require (syntactic) well-typedness.
--     This is unusual for a logical predicates proof, but it is appropriate
--     here, since after all we are trying to prove type safety from new
--     principles. If we did require well-typedness, we could still make the
--     proof go through, but only with the help of the
--     [substitution_preserves_typing] lemma, which is the main result needed
--     to prove preservation. With the approach we take here, we don't need
--     either progress or preservation.
-- 두 술어 모두 구문적으로 타입이 올바르다는 조건을 요구하지 않는다. 논리 술어를 쓰는 증명에서는
-- 드문 선택이지만, 새로운 원리에서 출발해 타입 안전성을 증명하려는 지금의 목적에 맞는다. 타입이
-- 올바르다는 조건을 넣어도 증명할 수는 있다. 다만 보존성을 증명할 때 핵심이 되는
-- [substitution_preserves_typing] 보조정리가 필요해진다. 여기서 택한 방법에는 진행성도 보존성도
-- 필요하지 않다.
-- 
--     We do, however, explicitly require that [Sv] contain only closed
--     terms. (The proof works if we impose the same requirement on [St], but
--     it brings no benefit.)
-- 다만 [Sv]에 속하는 항은 닫혀 있어야 한다는 조건을 명시한다. [St]에도 같은 조건을 넣어도 증명은
-- 성립하지만 얻는 이점은 없다.
-- 
--     We start with a few simple consequences of these definitions: *)
-- 먼저 이 정의들에서 곧바로 따라오는 몇 가지 성질을 살펴보자.
-- 
-- (** **** Exercise: 2 stars, standard (Sv_val)
-- **** 연습문제: 별 2개, 표준 (Sv_val)
-- 
--     Once you have defined the product case for [Sv], complete
--     this proof that terms in [Sv] are values. *)
-- [Sv]에서 곱 타입의 경우를 정의했다면, [Sv]에 속하는 항은 모두 값이라는 증명을 완성하라.
-- 
-- Lemma Sv_val : forall {T t}, Sv T t -> value t.
-- Proof.
--   induction T; intros.
--   - inv H. destruct H1; subst; auto.
--   - inv H. destruct H1  as [x [t2 [E _]]]; subst; auto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Terms in [Sv] are also in [St]. *)
-- [Sv]에 속하는 항은 [St]에도 속한다.
-- 
-- Lemma Sv_St : forall {T t}, Sv T t -> St T t.
-- Proof.
--   intros.
--   unfold St.
--   intros. pose proof (Sv_val H). eapply value__normal in H2.
--   inv H0; auto.
--   exfalso; eapply H2. eexists;  eauto.
-- Qed.
-- 
-- (** We have successfully captured safety in [St]. (This is sometimes
--     called an "adequacy" theorem for [St].) *)
-- 이제 [St]로 안전성을 표현할 수 있다. 이를 [St]의 ‘적절성’ 정리라고도 한다.
-- 
-- Lemma St_safe: forall {T t}, St T t -> safe t.
-- Proof.
--   intros.
--   unfold safe.
--   intros.
--   unfold St in H.
--   eapply Sv_val; eauto.
-- Qed.
-- 
-- (** As in the normalization proof, we will need to deal with open
--     terms by defining closing substitutions. The instantiation
--     machinery works for [Sv] just as it did for [N]. *)
-- 정규화 증명에서처럼 열린 항을 다루려면 항을 닫아 주는 치환을 정의해야 한다. [N]에서 쓴
-- 인스턴스화를 [Sv]에도 그대로 적용할 수 있다.
-- 
-- Lemma Sv_closed: R_closed Sv.
-- Proof.
--   unfold R_closed.
--   intros. destruct T; destruct H; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Semantic Typing *)
-- ** 의미론적 타입 부여
-- 
-- (** To state our main result succinctly, we define the notion of
--     "semantic type" for arbitrary open terms, written [Gamma |= T \in
--     t].  Our main goal will then be to prove that [Gamma |- T \in t ->
--     Gamma |= T \in t]. *)
-- 핵심 결과를 간결하게 쓰기 위해 임의의 열린 항에 대해 ‘의미론적 타입’을 정의하고
-- [Gamma |= T \in t]로 표기한다. 이제 목표는 [Gamma |- T \in t -> Gamma |= T \in t]를 증명하는
-- 것이다.
-- 
-- Definition has_semantic_type (Gamma: context) (t:tm) (T:ty) : Prop :=
--   forall (c:tass), Gamma = tass_context c ->
--               forall (e:env), instantiation Sv Sv_closed c e ->
--                          St T (msubst e t).
-- 
-- Notation "Gamma '|==' t '\in' T" := (has_semantic_type Gamma t T) (at level 40,
--                                           t custom stlc, T custom stlc at level 0).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Semantic Typing Examples *)
-- *** 의미론적 타입 부여의 예
-- 
-- (** Before proceeding to the proof that syntactic typing implies
--     semantic typing, we might stop to wonder whether the converse of
--     this also holds, i.e. whether syntactic and semantic typing are
--     exactly the same thing. It turns out they are not, as we
--     illustrate by giving a couple of examples of terms that are not
--     syntactically well-typed, but which "behave" correctly and are
--     therefore semantically well-typed, *)
-- 구문적으로 타입이 올바르면 의미론적으로도 올바르다는 것을 증명하기 전에 역도 성립하는지 생각해
-- 보자. 두 타입 판정은 정확히 일치할까? 다음 두 예에서 보듯이 구문적으로는 타입이 올바르지 않아도
-- 올바르게 ‘동작’해서 의미론적으로는 타입이 올바른 항이 있다.
-- 
-- Module Examples.
-- 
--   (** First a handy lemma. *)
-- 먼저 뒤에서 쓸 보조정리 하나를 보자.
-- 
--   Lemma empty_context : forall {R RC c e},
--       instantiation R RC c e ->
--       tass_context c = empty ->
--       e = nil.
--   Proof.
--     intros.
--     destruct c.
--     - inv H. auto.
--     - exfalso.
--       unfold tass_context in H0.
--       simpl in H0. destruct p.
--       assert (((s) |-> t; (mupdate empty c) s) = empty s) by (rewrite H0; auto).
--       rewrite update_eq in H1.  rewrite apply_empty in H1.  inv H1.
--   Qed.
-- 
--   (** In the first example, the two arms of the conditional have
--       different types, but the expression reduces to a [Bool] value. *)
-- 첫 번째 예에서는 조건식의 두 분기의 타입이 다르지만 식은 [Bool] 값으로 축약된다.
-- 
--   Remark hst_ex1 : empty |== <{ if true then false else (false,false) }> \in Ty_Bool.
--   Proof.
--     unfold has_semantic_type.
--     intros.
--     erewrite empty_context; eauto.
--     simpl.
--     unfold St.
--     intros.
--     inv H1.
--     + unfold step_normal_form in H2. exfalso; apply H2; eauto.
--     + inv H3.
--       * inv H4.
--         -- unfold Sv.  split.
--            ++ unfold closed. intros. intro. inv H1.
--            ++ right; auto.
--         -- inv H1.
--       * inv H8.
--   Qed.
-- 
--   (** In the second example, the term doesn't reduce to a value at all
--       (in fact, it reduces to itself!).  So not only is it
--       syntactically ill-typed; the normalization theorem tells us that
--       there is no possible choice of types on the variable bindings
--       that would _make_ it syntactically well-typed. But we can give
--       it any semantic type we like. *)
-- 두 번째 예의 항은 아무리 축약해도 값에 도달하지 않는다. 한 단계 축약하면 자기 자신으로 돌아오기
-- 때문이다. 이 항은 구문적으로 타입이 올바르지 않다. 게다가 정규화 정리에 따르면 변수 바인딩의
-- 타입을 어떻게 골라도 구문적으로 타입이 올바르게 _만들_ 수 없다. 반면 의미론적 타입은 원하는 대로
-- 부여할 수 있다.
-- 
--   Definition x : string := "x".
--   Hint Unfold x : core.
--   Remark hst_ex2: forall T, empty |== <{ (\ x : Bool, (x x)) (\x : Bool, (x x)) }> \in T.
--   Proof.
--     unfold has_semantic_type.
--     intros.
--     erewrite empty_context; eauto.
--     simpl.
--     unfold St.
--     intros.
--     remember <{ (\ x : Bool, (x x)) (\ x : Bool, (x x)) }> as t.
--     induction H1.
--     + subst x0. unfold step_normal_form in H2. exfalso; apply H2. eexists.  eauto.
--     + subst x0. inv H1.
--       * simpl in H3. simpl <{ [x := \ x : Bool, x x] x x }>  in IHmulti.
--         eauto.
--       * inv H7.
--       * inv H8.
--   Qed.
-- 
-- End Examples.
-- 
-- (* ================================================================= *)
-- (** ** More Properties of Substitution and Instantiation *)
-- ** 치환과 인스턴스화의 추가 성질
-- 
-- (** Now we turn to the syntactic --> semantic proof. As usual, we start
--     with a few technical preliminaries.
-- 이제 구문적 타입 판정에서 의미론적 타입 판정을 이끌어 내는 증명으로 넘어간다. 먼저 증명에 필요한
-- 몇 가지 성질을 준비하자.
-- 
--     First, we will want an additional basic fact about instantiations
--     (over any relational predicate).  Given an instantiation relating
--     context [Gamma] and environment [e], if [t] is well-typed under
--     [Gamma], applying [msubst e] to [t] yields a closed term. *)
-- 먼저 임의의 관계 술어에 대한 인스턴스화가 만족하는 성질이 하나 더 필요하다. 문맥 [Gamma]와 환경
-- [e]를 연결하는 인스턴스화가 주어졌다고 하자. [Gamma]에서 [t]의 타입이 올바르면 [t]에 [msubst e]를
-- 적용한 결과는 닫힌 항이다.
-- 
-- (** **** Exercise: 4 stars, standard (instantiation_closes) *)
-- **** 연습문제: 별 4개, 표준 (instantiation_closes)
-- 
-- Lemma instantiation_closes: forall R RC c e,
--     instantiation R RC c e ->
--     forall t T, tass_context c |-- t \in T ->
--     closed (msubst e t).
-- Proof.
--   (* Hint: this proof is fairly straightforward once you have found
--      a suitable generalization of the induction hypothesis. *)
-- 힌트. 귀납 가설을 어떻게 일반화할지 찾고 나면 증명은 비교적 간단하다.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Inversion lemmas about multistepping *)
-- ** 다단계 축약에 관한 역전 보조정리
-- 
-- (** The other preliminaries are inspired by the [admit]s that appeared
--     in our initial, unsuccessful attempt to prove safety. We need a
--     family of lemmas that invert the normalizing multistep
--     relation. These are straightforward but rather tedious.
-- 나머지 보조정리는 안전성 증명을 처음 시도하다가 [admit]으로 남겨 두었던 부분에서 나온다.
-- 정규형에 도달하는 다단계 축약 관계를 역으로 분석하는 보조정리가 몇 개 필요하다. 증명은
-- 간단하지만 같은 작업을 여러 번 해야 한다.
-- 
--     First, some basic facts about decidability of values and stepping.
--     Note that in classical logic these lemmas follow directly from the
--     law of excluded middle, but in Rocq's constructive logic setting
--     we have to prove them.  For the second lemma, the constructive
--     proof gives us a useful result term [t']. Think about using
--     a custom tactic to help automate this proof. *)
-- 먼저 항이 값인지, 한 단계 축약할 수 있는지 판정하는 데 필요한 기본 성질을 보자. 고전 논리에서는
-- 이 보조정리들이 배중률에서 바로 따라오지만, Rocq의 구성적 논리에서는 직접 증명해야 한다. 두 번째
-- 보조정리를 구성적으로 증명하면 결과 항 [t']도 얻을 수 있다. 증명의 일부를 자동화하도록 전술을
-- 직접 만들어 보라.
-- 
-- Lemma value_dec : forall t, value t \/ ~ value t.
-- Proof.
--   induction t; try (right; intro X; inv X; fail); try (left; auto; fail).
--   destruct IHt1; destruct IHt2;
--     try (right; intro X; inv X; contradiction);
--     try (left; auto; fail).
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (nf_dec) *)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (nf_dec)
-- 
-- Lemma nf_dec : forall t, step_normal_form t \/ exists t', t --> t'.
-- Proof with eauto.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Now we can proceed to the inversion lemmas themselves. All the
--     proofs are extremely similar. *)
-- 이제 역전 보조정리를 증명할 수 있다. 각 증명은 서로 매우 비슷하다.
-- 
-- Lemma norm_App1 : forall {t1 t2 t'},
--     <{ t1 t2 }> -->* t' -> step_normal_form t' ->
--     exists t1', t1 -->* t1'
--                 /\ step_normal_form t1'
--                 /\ <{ t1' t2 }> -->* t'.
-- Proof.
--   intros until 1.
--   remember <{ t1 t2 }> as t.
--   generalize dependent t1.
--   induction H; intros; subst x.
--   - exists t1.
--     split; [|split]; eauto.
--     intros [t' P]; eauto.
--   - destruct (nf_dec t1) as [P|[t1' P]]; eauto.
--     edestruct (IHmulti t1') as [t1'' [P1 [P2 P3]]]; eauto.
--     eapply step_deterministic; eauto.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (norm_App2) *)
-- **** 연습문제: 별 2개, 표준 (norm_App2)
-- 
-- Lemma norm_App2 : forall {v1 t2 t'},
--     <{ v1 t2 }> -->* t' -> value v1 ->
--     step_normal_form t' ->
--     exists t2', t2 -->* t2'
--                 /\ step_normal_form t2'
--                 /\ <{ v1 t2' }> -->* t'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Add similar lemmas for other term forms as needed in the main proof below. *)
-- 아래의 핵심 증명에서 필요할 때마다 다른 형태의 항에도 비슷한 보조정리를 추가하라.
-- 
-- (* ================================================================= *)
-- (** ** Syntactic Typing implies Semantic Typing *)
-- ** 구문적 타입 판정에서 의미론적 타입 판정 도출하기
-- 
-- (** **** Exercise: 5 stars, standard, especially useful (syntactic_type_semantic)
-- **** 연습문제: 별 5개, 표준, 특히 유용 (syntactic_type_semantic)
-- 
--     Finally we reach the main lemma. Again, the conditional and product
--     cases are left for you. *)
-- 이제 핵심 보조정리를 증명할 차례다. 이번에도 조건식과 곱의 경우는 직접 완성하라.
-- 
-- Lemma syntactic_type_semantic : forall {Gamma t T},
--     Gamma |-- t \in T ->
--     Gamma |== t \in T.
-- Proof.
--   unfold has_semantic_type.
--   intros Gamma t T HT.
--   induction HT; intros c E e V; try rewrite E in *; clear E.
-- 
--   - (* T_Var *)
--     eapply Sv_St.
--     eapply instantiation_msubst; eauto.
-- 
--   - (* T_Abs *)
--     unfold St.
--     rewrite msubst_abs.
--     intros.
--     inv H; [| inv H1].
--     unfold Sv; fold Sv; split.
--     + rewrite <- msubst_abs. eapply instantiation_closes; eauto.
--     + eexists. eexists. split; [eauto|].
--       intros s H.
--       pose proof (Sv_closed _ _ H).
--       pose proof (instantiation_env_closed V).
--       intros.
--       rewrite <- msubst_subst in H3; auto.
--       replace (msubst e <{ [x := s] t1 }>)
--            with (msubst ((x,s)::e) t1) in H3 by auto.
--       eapply (IHHT ((x,T2)::c)); eauto.
--       constructor; auto. eapply Sv_val; eauto.
-- 
--   - (* T_App *)
--     pose proof (IHHT1 _ eq_refl _ V).
--     pose proof (IHHT2 _ eq_refl _ V).
--     unfold St.
--     rewrite msubst_app.
--     intros.
--     destruct (norm_App1 H1 H2) as [t1' [S1 [S2 S3]]].
--     pose proof (H _ S1 S2).
--     inv H3. destruct H5 as [x [t11 [E P]]].
--     subst t1'.
--     assert (value <{ \x : T2, t11 }>) by eauto.
--     destruct (norm_App2 S3 H3 H2) as [t2' [Q1 [Q2 Q3]]].
--     pose proof (H0 _ Q1 Q2).
--     pose proof (P _ H5).
--     eapply H6; auto.
--     pose proof (Sv_val H5).
--     pose proof (ST_AppAbs x T2 t11 t2' H7).
--     inv Q3.
--     + exfalso. eapply H2. eexists; eauto.
--     + erewrite (step_deterministic _ _ _ H9 H8) in H10.
--       eauto.
-- 
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Safety Theorem *)
-- ** 안전성 정리
-- 
-- (** Putting everything tegether, we obtain our alternative
--     proof of type soundness. *)
-- 지금까지의 결과를 모으면 타입 건전성을 증명하는 또 다른 방법을 얻는다.
-- 
-- Theorem type_soundness : forall t T, empty |-- t \in T -> safe t.
-- Proof.
--   intros.
--   eapply St_safe.
--   eapply syntactic_type_semantic in H.
--   unfold has_semantic_type in H.
--   assert (empty = mupdate empty nil) by reflexivity.
--   eapply (H nil H0 nil). eauto.
-- Qed.
-- 
-- (* 2026-08-24 09:57 *)
