namespace PLF.RecordSub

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

def subst (x : String) (s : Tm) : Tm → Tm
  | .var y => if x == y then s else .var y
  | .abs y a t => .abs y a (if x == y then t else subst x s t)
  | .app f t => .app (subst x s f) (subst x s t)
  | .proj t i => .proj (subst x s t) i
  | .rnil => .rnil
  | .rcons i a tail => .rcons i (subst x s a) (subst x s tail)

def typeLookup (i : String) : Ty → Option Ty
  | .rcons j a tail => if i == j then some a else typeLookup i tail
  | _ => none

def termLookup (i : String) : Tm → Option Tm
  | .rcons j a tail => if i == j then some a else termLookup i tail
  | _ => none

inductive Value : Tm → Prop where
  | abs : Value (.abs x a t)
  | nil : Value .rnil
  | cons : Value a → Value tail → Value (.rcons i a tail)

inductive Step : Tm → Tm → Prop where
  | beta : Value v → Step (.app (.abs x a t) v) (subst x v t)
  | app₁ : Step f g → Step (.app f t) (.app g t)
  | app₂ : Value f → Step a b → Step (.app f a) (.app f b)
  | proj₁ : Step a b → Step (.proj a i) (.proj b i)
  | field : Value r → termLookup i r = some v → Step (.proj r i) v
  | head : Step a b → Step (.rcons i a t) (.rcons i b t)
  | tail : Value v → Step a b → Step (.rcons i v a) (.rcons i v b)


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

example (i : String) : Step (.proj (.rcons i .rnil .rnil) i) .rnil :=
  .field (.cons .nil .nil) (by simp [termLookup])

theorem step_preserves_record_tm (r : RecordTm t) (h : Step t t') : RecordTm t' := by
  cases r <;> cases h <;> constructor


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

theorem has_type_wf (h : HasType Γ t a) : WellFormed a := by
  induction h with
  | var _ h => exact h
  | abs h _ ih => exact .arrow h ih
  | app _ _ hfn _ => cases hfn with | arrow _ hb => exact hb
  | proj _ hlookup ih => exact wf_rcd_lookup ih hlookup
  | nil => exact .nil
  | cons _ _ hr _ ih₁ ih₂ => exact .cons ih₁ ih₂ hr
  | sub _ hs _ => exact (subtype_wf hs).2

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

-- Exercise: inversion for arrow subtyping.
-- 연습 문제. 함수 타입의 하위 타입 관계에 대한 역전 성질을 증명하라.
theorem sub_inversion_arrow (h : Subtype u (.arrow a b)) :
    ∃ u₁ u₂, u = .arrow u₁ u₂ ∧ Subtype a u₁ ∧ Subtype u₂ b := by sorry

-- Exercise: canonical forms of arrow types.
-- 연습 문제. 함수 타입의 표준형을 구하라.
theorem canonical_arrow (ht : HasType Γ f (.arrow a b)) (hv : Value f) :
    ∃ x a' t, f = .abs x a' t := by sorry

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


namespace Examples

abbrev A := Ty.base "A"
abbrev B := Ty.base "B"
abbrev C := Ty.base "C"

def TRcd_j := Ty.rcons "j" (.arrow B B) .rnil
def TRcd_kj := Ty.rcons "k" (.arrow A A) TRcd_j

theorem subtyping_example_0 : Subtype (.arrow C TRcd_kj) (.arrow C .rnil) :=
  .arrow (.refl .base)
    (.width (.cons (.arrow .base .base) (.cons (.arrow .base .base) .nil .nil) .cons))

theorem subtyping_example_1 : Subtype TRcd_kj TRcd_j := by sorry

theorem subtyping_example_2 :
    Subtype (.arrow .top TRcd_kj) (.arrow (.arrow C C) TRcd_j) := by sorry

theorem subtyping_example_3 :
    Subtype (.arrow .rnil (.rcons "j" A .rnil)) (.arrow (.rcons "k" B .rnil) .rnil) := by sorry

theorem subtyping_example_4 :
    Subtype (.rcons "x" A (.rcons "y" B (.rcons "z" C .rnil)))
            (.rcons "z" C (.rcons "y" B (.rcons "x" A .rnil))) := by sorry

def trcd_kj :=
  Tm.rcons "k" (.abs "z" A (.var "z")) (.rcons "j" (.abs "z" B (.var "z")) .rnil)

theorem typing_example_0 : HasType (fun _ => none) trcd_kj TRcd_kj := by sorry

theorem typing_example_1 : HasType (fun _ => none)
    (.app (.abs "x" TRcd_j (.proj (.var "x") "j")) trcd_kj) (.arrow B B) := by sorry

theorem typing_example_2 : HasType (fun _ => none)
    (.app (.abs "z" (.arrow (.arrow C C) TRcd_j)
            (.proj (.app (.var "z") (.abs "x" C (.var "x"))) "j"))
          (.abs "z" (.arrow C C) trcd_kj)) (.arrow B B) := by sorry

end Examples


-- Subsumption can be the last rule used to type a lambda. Recover its original body type.
-- 람다식의 타입을 유도할 때 마지막에 포섭 규칙을 적용했을 수 있다. 본문의 원래 타입을 복원하라.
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

end PLF.RecordSub

-- (** * RecordSub: Subtyping with Records *)
-- * RecordSub: 레코드의 하위 타입 관계
-- 
-- (** In this chapter, we combine two significant extensions of the pure
--     STLC -- records (from chapter [Records]) and subtyping (from
--     chapter [Sub]) -- and explore their interactions.  Most of the
--     concepts have already been discussed in those chapters, so the
--     presentation here is somewhat terse.  We just comment where things
--     are nonstandard. *)
-- 이 장에서는 순수 STLC의 두 가지 주요 확장, 곧 [Records] 장의 레코드와 [Sub] 장의 하위 타입을
-- 한데 모아 서로 어떤 영향을 주는지 살펴본다. 대부분의 개념은 두 장에서 이미 다루었으므로 여기서는
-- 간결하게 서술하고, 기존과 다른 부분에 설명을 덧붙인다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- 
-- Module RecordSub.
-- 
-- (* ################################################################# *)
-- (** * Core Definitions *)
-- * 기본 정의
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Syntax *)
-- *** 구문
-- 
-- Inductive ty : Type :=
--   (* proper types *)
-- 일반 타입
--   | Ty_Top   : ty
--   | Ty_Base  : string -> ty
--   | Ty_Arrow : ty -> ty -> ty
--   (* record types *)
-- 레코드 타입
--   | Ty_RNil : ty
--   | Ty_RCons : string -> ty -> ty -> ty.
-- 
-- Inductive tm : Type :=
--   (* proper terms *)
-- 일반 항
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--   | tm_rproj : tm -> string -> tm
--   (* record terms *)
-- 레코드 항
--   | tm_rnil :  tm
--   | tm_rcons : string -> tm -> tm -> tm.
-- 
-- Declare Custom Entry stlc.
-- Declare Custom Entry stlc_ty.
-- 
-- Notation "<{ e }>" := e (e custom stlc at level 99).
-- Notation "<{{ e }}>" := e (e custom stlc_ty at level 99).
-- Notation "( x )" := x (in custom stlc, x at level 99).
-- Notation "( x )" := x (in custom stlc_ty, x at level 99).
-- Notation "x" := x (in custom stlc at level 0, x constr at level 0).
-- Notation "x" := x (in custom stlc_ty at level 0, x constr at level 0).
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc_ty at level 50, right associativity).
-- Notation "x y" := (tm_app x y) (in custom stlc at level 1, left associativity).
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc at level 90, x at level 99,
--                      t custom stlc_ty at level 99,
--                      y custom stlc at level 99,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- 
-- Notation "{ x }" := x (in custom stlc at level 1, x constr).
-- 
-- Notation "'Base' x" := (Ty_Base x) (in custom stlc_ty at level 0).
-- 
-- Notation "  l ':' t1  '::' t2" := (Ty_RCons l t1 t2) (in custom stlc_ty at level 3, right associativity).
-- Notation " l := e1 '::' e2" := (tm_rcons l e1 e2) (in custom stlc at level 3, right associativity).
-- Notation "'nil'" := (Ty_RNil) (in custom stlc_ty).
-- Notation "'nil'" := (tm_rnil) (in custom stlc).
-- Notation "o --> l" := (tm_rproj o l) (in custom stlc at level 0).
-- 
-- Notation "'Top'" := (Ty_Top) (in custom stlc_ty at level 0).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Well-Formedness *)
-- *** 올바른 형식
-- 
-- (** The syntax of terms and types is a bit too loose, in the sense
--     that it admits things like a record type whose final "tail" is
--     [Top] or some arrow type rather than [Nil].  To avoid such cases,
--     it is useful to assume that all the record types and terms that we
--     see will obey some simple well-formedness conditions. *)
-- 항과 타입의 구문은 조금 느슨하다. 가령 레코드 타입의 마지막 ‘꼬리’에 [Nil] 자리에 [Top]이나 함수
-- 타입이 와도 구문상 허용된다. 이런 경우를 배제하려면 다루는 레코드 타입과 레코드 항이 몇 가지
-- 간단한 형식 조건을 만족한다고 가정하는 편이 편리하다.
-- 
-- Inductive record_ty : ty -> Prop :=
--   | RTnil :
--         record_ty <{{ nil }}>
--   | RTcons : forall i T1 T2,
--         record_ty <{{ i : T1 :: T2 }}>.
-- 
-- Inductive record_tm : tm -> Prop :=
--   | rtnil :
--         record_tm <{ nil }>
--   | rtcons : forall i t1 t2,
--         record_tm <{ i := t1 :: t2 }>.
-- 
-- Inductive well_formed_ty : ty -> Prop :=
--   |  wfTop :
--         well_formed_ty <{{ Top }}>
--   | wfBase : forall (i : string),
--         well_formed_ty <{{ Base i }}>
--   | wfArrow : forall T1 T2,
--         well_formed_ty T1 ->
--         well_formed_ty T2 ->
--         well_formed_ty <{{ T1 -> T2 }}>
--   | wfRNil :
--         well_formed_ty <{{ nil }}>
--   | wfRCons : forall i T1 T2,
--         well_formed_ty T1 ->
--         well_formed_ty T2 ->
--         record_ty T2 ->
--         well_formed_ty <{{ i : T1 :: T2 }}>.
-- 
-- Hint Constructors record_ty record_tm well_formed_ty : core.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- (** Substitution and reduction are as before. *)
-- 치환과 축약은 앞에서와 같다.
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc at level 20, x constr).
-- 
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   | tm_var y =>
--       if String.eqb x y then s else t
--   | <{\y:T, t1}> =>
--       if String.eqb x y then t else <{\y:T, [x:=s] t1}>
--   | <{t1 t2}> =>
--       <{([x:=s] t1) ([x:=s] t2)}>
--   | <{ t1 --> i }> =>
--       <{ ( [x := s] t1) --> i }>
--   | <{ nil }> =>
--       <{ nil }>
--   | <{ i := t1 :: tr }> =>
--      <{ i :=  [x := s] t1 :: ( [x := s] tr) }>
--   end
-- 
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Reduction *)
-- *** 환원
-- 
-- Inductive value : tm -> Prop :=
--   | v_abs : forall x T2 t1,
--       value  <{ \ x : T2, t1 }>
--   | v_rnil : value <{ nil }>
--   | v_rcons : forall i v1 vr,
--       value v1 ->
--       value vr ->
--       value <{ i := v1 :: vr }>.
-- 
-- Hint Constructors value : core.
-- 
-- Fixpoint Tlookup (i:string) (Tr:ty) : option ty :=
--   match Tr with
--   | <{{ i' : T :: Tr' }}> =>
--       if String.eqb i i' then Some T else Tlookup i Tr'
--   | _ => None
--   end.
-- 
-- Fixpoint tlookup (i:string) (tr:tm) : option tm :=
--   match tr with
--   | <{ i' := t :: tr' }> =>
--       if String.eqb i i' then Some t else tlookup i tr'
--   | _ => None
--   end.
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
--   | ST_Proj1 : forall t1 t1' i,
--         t1 --> t1' ->
--         <{ t1 --> i }> --> <{ t1' --> i }>
--   | ST_ProjRcd : forall tr i vi,
--         value tr ->
--         tlookup i tr = Some vi ->
--         <{ tr --> i }> --> vi
--   | ST_Rcd_Head : forall i t1 t1' tr2,
--         t1 --> t1' ->
--         <{ i := t1 :: tr2 }> --> <{ i := t1' :: tr2 }>
--   | ST_Rcd_Tail : forall i v1 tr2 tr2',
--         value v1 ->
--         tr2 --> tr2' ->
--         <{ i := v1 :: tr2 }> --> <{ i := v1 :: tr2' }>
-- 
-- where "t '-->' t'" := (step t t').
-- 
-- Hint Constructors step : core.
-- 
-- (* ################################################################# *)
-- (** * Subtyping *)
-- * 하위 타입
-- 
-- (** Now we come to the interesting part, where the features we've
--     added start to interact.  We begin by defining the subtyping
--     relation and developing some of its important technical
--     properties. *)
-- 이제 새로 추가한 기능들이 서로 영향을 주기 시작한다. 먼저 하위 타입 관계를 정의하고 몇 가지
-- 중요한 성질을 증명한다.
-- 
-- (* ================================================================= *)
-- (** ** Definition *)
-- ** 정의
-- 
-- (** The definition of subtyping is essentially just what we sketched
--     in the discussion of record subtyping in chapter [Sub], but we
--     need to add well-formedness side conditions to some of the rules.
--     Also, we replace the "n-ary" width, depth, and permutation
--     subtyping rules by binary rules that deal with just the first
--     field. *)
-- 하위 타입 관계의 정의는 대체로 [Sub] 장에서 레코드의 하위 타입을 다룰 때 설명한 그대로다. 몇몇
-- 규칙에는 형식이 올바르다는 부가 조건이 필요하다. 또한 너비, 깊이, 순열에 대한 다항 하위 타입
-- 규칙을 첫 번째 필드만 다루는 이항 규칙으로 바꾼다.
-- 
-- Reserved Notation "T '<:' U" (at level 40).
-- 
-- Inductive subtype : ty -> ty -> Prop :=
--   (* Subtyping between proper types *)
-- 일반 타입 사이의 하위 타입 관계
--   | S_Refl : forall T,
--     well_formed_ty T ->
--     T <: T
--   | S_Trans : forall S U T,
--     S <: U ->
--     U <: T ->
--     S <: T
--   | S_Top : forall S,
--     well_formed_ty S ->
--     S <: <{{ Top }}>
--   | S_Arrow : forall S1 S2 T1 T2,
--     T1 <: S1 ->
--     S2 <: T2 ->
--     <{{ S1 -> S2 }}> <: <{{ T1 -> T2 }}>
--   (* Subtyping between record types *)
-- 레코드 타입 사이의 하위 타입 관계
--   | S_RcdWidth : forall i T1 T2,
--     well_formed_ty <{{ i : T1 :: T2 }}> ->
--     <{{ i : T1 :: T2 }}> <: <{{ nil }}>
--   | S_RcdDepth : forall i S1 T1 Sr2 Tr2,
--     S1 <: T1 ->
--     Sr2 <: Tr2 ->
--     record_ty Sr2 ->
--     record_ty Tr2 ->
--     <{{ i : S1 :: Sr2 }}> <: <{{ i : T1 :: Tr2 }}>
--   | S_RcdPerm : forall i1 i2 T1 T2 Tr3,
--     well_formed_ty <{{ i1 : T1 :: i2 : T2 :: Tr3 }}> ->
--     i1 <> i2 ->
--        <{{ i1 : T1 :: i2 : T2 :: Tr3 }}>
--     <: <{{ i2 : T2 :: i1 : T1 :: Tr3 }}>
-- 
-- where "T '<:' U" := (subtype T U).
-- 
-- Hint Constructors subtype : core.
-- 
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
-- 
-- Module Examples.
-- Open Scope string_scope.
-- 
-- Notation x := "x".
-- Notation y := "y".
-- Notation z := "z".
-- Notation j := "j".
-- Notation k := "k".
-- Notation i := "i".
-- Notation A := <{{ Base "A" }}>.
-- Notation B := <{{ Base "B" }}>.
-- Notation C := <{{ Base "C" }}>.
-- 
-- Definition TRcd_j  :=
--   <{{ j  : (B -> B) :: nil }}>.     (* {j:B->B} *)
-- Definition TRcd_kj :=
--   <{{ k : (A -> A) :: TRcd_j }}>.      (* {k:C->C,j:B->B} *)
-- 
-- Example subtyping_example_0 :
--   <{{ C -> TRcd_kj }}> <: <{{ C -> nil }}>.
-- Proof.
--   apply S_Arrow.
--     apply S_Refl. auto.
--     unfold TRcd_kj, TRcd_j. apply S_RcdWidth; auto.
-- Qed.
-- 
-- (** The following facts are mostly easy to prove in Rocq.  To get full
--     benefit, make sure you also understand how to prove them on
--     paper! *)
-- 다음 사실은 대부분 Rocq에서 쉽게 증명할 수 있다. 연습을 충분히 하려면 종이 위에서 어떻게
-- 증명하는지도 확인하라.
-- 
-- (** **** Exercise: 2 stars, standard (subtyping_example_1) *)
-- **** 연습문제: 별 2개, 표준 (subtyping_example_1)
-- Example subtyping_example_1 :
--   TRcd_kj <: TRcd_j.
-- (* {k:A->A,j:B->B} <: {j:B->B} *)
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (subtyping_example_2) *)
-- **** 연습문제: 별 1개, 표준 (subtyping_example_2)
-- Example subtyping_example_2 :
--   <{{ Top -> TRcd_kj }}> <:
--           <{{ (C -> C) -> TRcd_j }}>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard (subtyping_example_3) *)
-- **** 연습문제: 별 1개, 표준 (subtyping_example_3)
-- Example subtyping_example_3 :
--   <{{ nil -> (j : A :: nil) }}> <:
--           <{{ (k : B :: nil) -> nil }}>.
-- (* {}->{j:A} <: {k:B}->{} *)
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (subtyping_example_4) *)
-- **** 연습문제: 별 2개, 표준 (subtyping_example_4)
-- Example subtyping_example_4 :
--   <{{ x : A :: y : B :: z : C :: nil }}> <:
--   <{{ z : C :: y : B :: x : A :: nil }}>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End Examples.
-- 
-- (* ================================================================= *)
-- (** ** Properties of Subtyping *)
-- ** 하위 타입 관계의 성질
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Well-Formedness *)
-- *** 올바른 형식
-- 
-- (** To get started proving things about subtyping, we need a couple of
--     technical lemmas that intuitively (1) allow us to extract the
--     well-formedness assumptions embedded in subtyping derivations
--     and (2) record the fact that fields of well-formed record types
--     are themselves well-formed types.  *)
-- 하위 타입 관계에 관한 증명을 시작하려면 두 가지 기술적 보조정리가 필요하다. 첫 번째 정리를
-- 사용하면 하위 타입 유도에 들어 있는 형식 조건을 꺼낼 수 있다. 두 번째 정리는 형식이 올바른
-- 레코드 타입에서 각 필드의 타입도 형식이 올바르다는 사실을 담는다.
-- 
-- Lemma subtype__wf : forall S T,
--   subtype S T ->
--   well_formed_ty T /\ well_formed_ty S.
-- Proof with eauto.
--   intros S T Hsub.
--   induction Hsub;
--     intros; try (destruct IHHsub1; destruct IHHsub2)...
--   - (* S_RcdPerm *)
--     split... inversion H. subst. inversion H5...  Qed.
-- 
-- Lemma wf_rcd_lookup : forall i T Ti,
--   well_formed_ty T ->
--   Tlookup i T = Some Ti ->
--   well_formed_ty Ti.
-- Proof with eauto.
--   intros i T.
--   induction T; intros; try solve_by_invert.
--   - (* RCons *)
--     inversion H. subst. unfold Tlookup in H0.
--     destruct (String.eqb i s)...  inversion H0; subst...  Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Field Lookup *)
-- *** 필드 조회
-- 
-- (** The record matching lemmas get a little more complicated in the
--     presence of subtyping, for two reasons.  First, record types no
--     longer necessarily describe the exact structure of the
--     corresponding terms.  And second, reasoning by induction on typing
--     derivations becomes harder in general, because typing is no longer
--     syntax directed. *)
-- 하위 타입이 있으면 레코드 대응 보조정리가 두 가지 이유로 조금 복잡해진다. 첫째, 레코드 타입이
-- 해당 항의 구조를 정확히 나타낸다는 보장이 없다. 둘째, 타입 판정이 구문만으로 결정되지 않으므로
-- 타입 유도에 대한 귀납 증명이 전반적으로 어려워진다.
-- 
-- Lemma rcd_types_match : forall S T i Ti,
--   subtype S T ->
--   Tlookup i T = Some Ti ->
--   exists Si, Tlookup i S = Some Si /\ subtype Si Ti.
-- Proof with (eauto using wf_rcd_lookup).
--   intros S T i Ti Hsub Hget. generalize dependent Ti.
--   induction Hsub; intros Ti Hget;
--     try solve_by_invert.
--   - (* S_Refl *)
--     exists Ti...
--   - (* S_Trans *)
--     destruct (IHHsub2 Ti) as [Ui Hui]... destruct Hui.
--     destruct (IHHsub1 Ui) as [Si Hsi]... destruct Hsi.
--     exists Si...
--   - (* S_RcdDepth *)
--     rename i0 into k.
--     unfold Tlookup. unfold Tlookup in Hget.
--     destruct (String.eqb i k)...
--     + (* i = k -- we're looking up the first field *)
-- i = k이므로 첫 번째 필드를 조회하는 경우다.
--       inversion Hget. subst. exists S1...
--   - (* S_RcdPerm *)
--     exists Ti. split.
--     + (* lookup *)
-- 조회
--       unfold Tlookup. unfold Tlookup in Hget.
--       destruct (eqb_spec i i1)...
--       * (* i = i1 -- we're looking up the first field *)
-- i = i1이므로 첫 번째 필드를 조회하는 경우다.
--         destruct (eqb_spec i i2)...
--         (* i = i2 -- contradictory *)
--         destruct H0.
--         subst...
--     + (* subtype *)
-- 하위 타입
--       inversion H. subst. inversion H5. subst...  Qed.
-- 
-- (** **** Exercise: 3 stars, standard (rcd_types_match_informal)
-- **** 연습문제: 별 3개, 표준 (rcd_types_match_informal)
-- 
--     Write a careful informal proof of the [rcd_types_match]
--     lemma. *)
-- [rcd_types_match] 보조정리의 비형식적 증명을 빠짐없이 작성하라.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_rcd_types_match_informal : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Inversion Lemmas *)
-- *** 역전 보조정리
-- 
-- (** **** Exercise: 3 stars, standard, optional (sub_inversion_arrow) *)
-- **** 연습문제: 별 3개, 표준, 선택 (sub_inversion_arrow)
-- Lemma sub_inversion_arrow : forall U V1 V2,
--      U <: <{{ V1 -> V2 }}> ->
--      exists U1 U2,
--        (U= <{{ U1 -> U2 }}> ) /\ (V1 <: U1) /\ (U2 <: V2).
-- Proof with eauto.
--   intros U V1 V2 Hs.
--   remember <{{ V1 -> V2 }}> as V.
--   generalize dependent V2. generalize dependent V1.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Typing *)
-- * 타입 부여
-- 
-- Definition context := partial_map ty.
-- 
-- Reserved Notation "Gamma '|--' t '\in' T" (at level 40,
--                                           t custom stlc at level 99, T custom stlc_ty at level 0).
-- 
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   | T_Var : forall Gamma (x : string) T,
--       Gamma x = Some T ->
--       well_formed_ty T ->
--       Gamma |-- x \in T
--   | T_Abs : forall Gamma x T11 T12 t12,
--       well_formed_ty T11 ->
--       (x |-> T11; Gamma) |-- t12 \in T12 ->
--       Gamma |-- (\ x : T11, t12) \in (T11 -> T12)
--   | T_App : forall T1 T2 Gamma t1 t2,
--       Gamma |-- t1 \in (T1 -> T2) ->
--       Gamma |-- t2 \in T1 ->
--       Gamma |-- t1 t2 \in T2
--   | T_Proj : forall Gamma i t T Ti,
--       Gamma |-- t \in T ->
--       Tlookup i T = Some Ti ->
--       Gamma |-- t --> i \in Ti
--   (* Subsumption *)
-- 포섭
--   | T_Sub : forall Gamma t S T,
--       Gamma |-- t \in S ->
--       subtype S T ->
--       Gamma |-- t \in T
--   (* Rules for record terms *)
-- 레코드 항의 규칙
--   | T_RNil : forall Gamma,
--       Gamma |-- nil \in nil
--   | T_RCons : forall Gamma i t T tr Tr,
--       Gamma |-- t \in T ->
--       Gamma |-- tr \in Tr ->
--       record_ty Tr ->
--       record_tm tr ->
--       Gamma |-- i := t :: tr \in (i : T :: Tr)
-- 
-- where "Gamma '|--' t '\in' T" := (has_type Gamma t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- (* ================================================================= *)
-- (** ** Typing Examples *)
-- ** 타입 부여 예제
-- 
-- Module Examples2.
-- Import Examples.
-- 
-- (** **** Exercise: 1 star, standard (typing_example_0) *)
-- **** 연습문제: 별 1개, 표준 (typing_example_0)
-- Definition trcd_kj :=
--   <{ k := (\z : A, z) :: j := (\z : B, z) :: nil }>.
-- 
-- Example typing_example_0 :
--   empty |-- trcd_kj \in TRcd_kj.
-- (* empty |-- {k=(\z:A.z), j=(\z:B.z)} : {k:A->A,j:B->B} *)
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (typing_example_1) *)
-- **** 연습문제: 별 2개, 표준 (typing_example_1)
-- Example typing_example_1 :
--   empty |-- (\x : TRcd_j, x --> j) trcd_kj \in (B -> B).
-- (* empty |-- (\x:{k:A->A,j:B->B}, x.j)
--               {k=(\z:A,z), j=(\z:B,z)}
--          : B->B *)
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (typing_example_2) *)
-- **** 연습문제: 별 2개, 표준, 선택 (typing_example_2)
-- Example typing_example_2 :
--   empty |-- (\ z : (C -> C) -> TRcd_j, (z (\ x : C, x) ) --> j )
--             ( \z : (C -> C), trcd_kj ) \in (B -> B).
-- (* empty |-- (\z:(C->C)->{j:B->B}, (z (\x:C,x)).j)
--               (\z:C->C, {k=(\z:A,z), j=(\z:B,z)})
--            : B->B *)
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End Examples2.
-- 
-- (* ================================================================= *)
-- (** ** Properties of Typing *)
-- ** 타이핑의 성질
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Well-Formedness *)
-- *** 올바른 형식
-- 
-- Lemma has_type__wf : forall Gamma t T,
--   has_type Gamma t T -> well_formed_ty T.
-- Proof with eauto.
--   intros Gamma t T Htyp.
--   induction Htyp...
--   - (* T_App *)
--     inversion IHHtyp1...
--   - (* T_Proj *)
--     eapply wf_rcd_lookup...
--   - (* T_Sub *)
--     apply subtype__wf in H.
--     destruct H...
-- Qed.
-- 
-- Lemma step_preserves_record_tm : forall tr tr',
--   record_tm tr ->
--   tr --> tr' ->
--   record_tm tr'.
-- Proof.
--   intros tr tr' Hrt Hstp.
--   inversion Hrt; subst; inversion Hstp; subst; eauto.
-- Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Field Lookup *)
-- *** 필드 조회
-- 
-- Lemma lookup_field_in_value : forall v T i Ti,
--   value v ->
--   empty |-- v \in T ->
--   Tlookup i T = Some Ti ->
--   exists vi, tlookup i v = Some vi /\ empty |-- vi \in Ti.
-- Proof with eauto.
--   remember empty as Gamma.
--   intros t T i Ti Hval Htyp. generalize dependent Ti.
--   induction Htyp; intros; subst; try solve_by_invert.
--   - (* T_Sub *)
--     apply (rcd_types_match S) in H0...
--     destruct H0 as [Si [HgetSi Hsub]].
--     eapply IHHtyp in HgetSi...
--     destruct HgetSi as [vi [Hget Htyvi]]...
--   - (* T_RCons *)
--     simpl in H0. simpl. simpl in H1.
--     destruct (String.eqb i i0).
--     + (* i is first *)
-- i가 첫 번째 필드인 경우
--       injection H1 as H1. subst. exists t...
--     + (* i in tail *)
-- i가 꼬리에 있는 경우
--       eapply IHHtyp2 in H1...
--       inversion Hval...  Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Progress *)
-- *** 진행성
-- 
-- (** **** Exercise: 3 stars, standard (canonical_forms_of_arrow_types) *)
-- **** 연습문제: 별 3개, 표준 (canonical_forms_of_arrow_types)
-- Lemma canonical_forms_of_arrow_types : forall Gamma s T1 T2,
--      Gamma |-- s \in (T1 -> T2) ->
--      value s ->
--      exists x S1 s2,
--         s = <{ \ x  : S1, s2 }>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Theorem progress : forall t T,
--      empty |-- t \in T ->
--      value t \/ exists t', t --> t'.
-- Proof with eauto.
--   intros t T Ht.
--   remember empty as Gamma.
--   revert HeqGamma.
--   induction Ht;
--     intros HeqGamma; subst...
--   - (* T_Var *)
--     inversion H.
--   - (* T_App *)
--     right.
--     destruct IHHt1; subst...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2; subst...
--       * (* t2 is a value *)
-- t2가 값이다.
--         destruct (canonical_forms_of_arrow_types empty t1 T1 T2)
--           as [x [S1 [t12 Heqt1]]]...
--         subst. exists <{ [x:=t2] t12 }>...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct H0 as [t2' Hstp]. exists <{ t1 t2' }> ...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct H as [t1' Hstp]. exists <{ t1' t2 }>...
--   - (* T_Proj *)
--     right. destruct IHHt...
--     + (* rcd is value *)
-- 레코드가 값인 경우
--       destruct (lookup_field_in_value t T i Ti)
--         as [t' [Hget Ht']]...
--     + (* rcd_steps *)
--       destruct H0 as [t' Hstp]. exists <{ t' --> i }>...
--   - (* T_RCons *)
--     destruct IHHt1...
--     + (* head is a value *)
-- 리스트의 머리가 값인 경우
--       destruct IHHt2...
--       * (* tail steps *)
-- 리스트의 꼬리가 한 단계 환원되는 경우
--         right. destruct H2 as [tr' Hstp].
--         exists <{ i := t :: tr' }>...
--     + (* head steps *)
-- 리스트의 머리가 한 단계 환원되는 경우
--       right. destruct H1 as [t' Hstp].
--       exists <{ i := t' :: tr}>...  Qed.
-- 
-- (** _Theorem_ : For any term [t] and type [T], if [empty |-- t : T]
--     then [t] is a value or [t --> t'] for some term [t'].
-- _정리_. 임의의 항 [t]와 타입 [T]에 대해 [empty |-- t : T]이면 [t]가 값이거나, 어떤 항 [t']에
-- 대해 [t --> t']이다.
-- 
--     _Proof_: Let [t] and [T] be given such that [empty |-- t : T].  We
--     proceed by induction on the given typing derivation.
-- _증명_. [empty |-- t : T]를 만족하는 [t]와 [T]가 주어졌다고 하자. 주어진 타입 유도에 귀납법을
-- 적용한다.
-- 
--       - The cases where the last step in the typing derivation is
--         [T_Abs] or [T_RNil] are immediate because abstractions and
--         [{}] are always values.  The case for [T_Var] is vacuous
--         because variables cannot be typed in the empty context.
-- - 타입 유도의 마지막 단계가 [T_Abs]나 [T_RNil]인 경우, 추상화와 [{}]는 언제나 값이므로 결론이
-- 바로 나온다. 빈 문맥에서 변수에 타입을 부여할 수 없으므로 [T_Var]의 경우는 발생하지 않는다.
-- 
--       - If the last step in the typing derivation is by [T_App], then
--         there are terms [t1] [t2] and types [T1] [T2] such that [t =
--         t1 t2], [T = T2], [empty |-- t1 : T1 -> T2] and [empty |-- t2 :
--         T1].
-- - 타입 유도의 마지막 규칙이 [T_App]이면 [t = t1 t2], [T = T2], [empty |-- t1 : T1 -> T2],
-- [empty |-- t2 : T1]을 만족하는 항 [t1], [t2]와 타입 [T1], [T2]가 존재한다.
-- 
--         The induction hypotheses for these typing derivations yield
--         that [t1] is a value or steps, and that [t2] is a value or
--         steps.
-- 이 두 타입 유도에 귀납 가설을 적용하면 [t1]과 [t2]는 각각 값이거나 한 단계 축약할 수 있다.
-- 
--         - Suppose [t1 --> t1'] for some term [t1'].  Then [t1 t2 -->
--           t1' t2] by [ST_App1].
-- - 어떤 항 [t1']에 대해 [t1 --> t1']이라고 하자. [ST_App1]에 의해 [t1 t2 --> t1' t2]이다.
-- 
--         - Otherwise [t1] is a value.
-- - 그렇지 않으면 [t1]은 값이다.
-- 
--           - Suppose [t2 --> t2'] for some term [t2'].  Then [t1 t2 -->
--             t1 t2'] by rule [ST_App2] because [t1] is a value.
-- - 어떤 항 [t2']에 대해 [t2 --> t2']이라고 하자. [t1]이 값이므로 [ST_App2]에 의해
-- [t1 t2 --> t1 t2']이다.
-- 
--           - Otherwise, [t2] is a value.  By Lemma
--             [canonical_forms_for_arrow_types], [t1 = \x:S1,s2] for
--             some [x], [S1], and [s2].  But then [(\x:S1,s2) t2 -->
--             [x:=t2]s2] by [ST_AppAbs], since [t2] is a value.
-- - 그렇지 않으면 [t2]는 값이다. [canonical_forms_for_arrow_types]에 의해 어떤 [x], [S1], [s2]에
-- 대해 [t1 = \x:S1,s2]이다. [t2]가 값이므로 [ST_AppAbs]에 의해 [(\x:S1,s2) t2 --> [x:=t2]s2]이다.
-- 
--       - If the last step of the derivation is by [T_Proj], then there
--         are a term [tr], a type [Tr], and a label [i] such that [t =
--         tr.i], [empty |-- tr : Tr], and [Tlookup i Tr = Some T].
-- - 유도의 마지막 규칙이 [T_Proj]이면 [t = tr.i], [empty |-- tr : Tr], [Tlookup i Tr = Some T]를
-- 만족하는 항 [tr], 타입 [Tr], 레이블 [i]가 존재한다.
-- 
--         By the IH, either [tr] is a value or it steps.  If [tr -->
--         tr'] for some term [tr'], then [tr.i --> tr'.i] by rule
--         [ST_Proj1].
-- 귀납 가설에 의해 [tr]은 값이거나 한 단계 축약할 수 있다. 어떤 항 [tr']에 대해 [tr --> tr']이면
-- [ST_Proj1]에 의해 [tr.i --> tr'.i]이다.
-- 
--         If [tr] is a value, then Lemma [lookup_field_in_value] yields
--         that there is a term [ti] such that [tlookup i tr = Some ti].
--         It follows that [tr.i --> ti] by rule [ST_ProjRcd].
-- [tr]이 값이면 [lookup_field_in_value]에 의해 [tlookup i tr = Some ti]를 만족하는 항 [ti]가 있다.
-- 따라서 [ST_ProjRcd]에 의해 [tr.i --> ti]이다.
-- 
--       - If the final step of the derivation is by [T_Sub], then there
--         is a type [S] such that [S <: T] and [empty |-- t : S].  The
--         desired result is exactly the induction hypothesis for the
--         typing subderivation.
-- - 유도의 마지막 규칙이 [T_Sub]이면 [S <: T]와 [empty |-- t : S]를 만족하는 타입 [S]가 있다. 이때
-- 결론은 타입의 부분 유도에 대한 귀납 가설과 정확히 같다.
-- 
--       - If the final step of the derivation is by [T_RCons], then
--         there exist some terms [t1] [tr], types [T1 Tr] and a label
--         [t] such that [t = {i=t1, tr}], [T = {i:T1, Tr}], [record_ty
--         tr], [record_tm Tr], [empty |-- t1 : T1] and [empty |-- tr :
--         Tr].
-- - 유도의 마지막 규칙이 [T_RCons]이면 항 [t1], [tr], 타입 [T1 Tr], 레이블 [t]가 존재하여
-- [t = {i=t1, tr}], [T = {i:T1, Tr}], [record_ty tr], [record_tm Tr], [empty |-- t1 : T1],
-- [empty |-- tr : Tr]가 성립한다.
-- 
--         The induction hypotheses for these typing derivations yield
--         that [t1] is a value or steps, and that [tr] is a value or
--         steps.  We consider each case:
-- 이 두 타입 유도에 귀납 가설을 적용하면 [t1]과 [tr]은 각각 값이거나 한 단계 축약할 수 있다.
-- 경우를 나누어 보자.
-- 
--         - Suppose [t1 --> t1'] for some term [t1'].  Then [{i=t1, tr}
--           --> {i=t1', tr}] by rule [ST_Rcd_Head].
-- - 어떤 항 [t1']에 대해 [t1 --> t1']이라고 하자. [ST_Rcd_Head]에 의해
-- [{i=t1, tr} --> {i=t1', tr}]이다.
-- 
--         - Otherwise [t1] is a value.
-- - 그렇지 않으면 [t1]은 값이다.
-- 
--           - Suppose [tr --> tr'] for some term [tr'].  Then [{i=t1,
--             tr} --> {i=t1, tr'}] by rule [ST_Rcd_Tail], since [t1] is
--             a value.
-- - 어떤 항 [tr']에 대해 [tr --> tr']이라고 하자. [t1]이 값이므로 [ST_Rcd_Tail]에 의해
-- [{i=t1, tr} --> {i=t1, tr'}]이다.
-- 
--           - Otherwise, [tr] is also a value.  So, [{i=t1, tr}] is a
--             value by [v_rcons]. *)
-- - 그렇지 않으면 [tr]도 값이다. 따라서 [v_rcons]에 의해 [{i=t1, tr}]은 값이다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Inversion Lemma *)
-- *** 역전 보조정리
-- 
-- Lemma typing_inversion_abs : forall Gamma x S1 t2 T,
--      Gamma |-- \ x : S1, t2 \in T ->
--      (exists S2, <{{ S1 -> S2 }}> <: T
--               /\ (x |-> S1; Gamma) |-- t2 \in S2).
-- Proof with eauto.
--   intros Gamma x S1 t2 T H.
--   remember <{ \ x : S1, t2 }> as t.
--   induction H;
--     inversion Heqt; subst; intros; try solve_by_invert.
--   - (* T_Abs *)
--     assert (Hwf := has_type__wf _ _ _ H0).
--     exists T12...
--   - (* T_Sub *)
--     destruct IHhas_type as [S2 [Hsub Hty]]...
--     Qed.
-- 
-- Lemma abs_arrow : forall x S1 s2 T1 T2,
--   empty |-- \x : S1, s2 \in (T1 -> T2) ->
--      T1 <: S1
--   /\ (x |-> S1) |-- s2 \in T2.
-- Proof with eauto.
--   intros x S1 s2 T1 T2 Hty.
--   apply typing_inversion_abs in Hty.
--   destruct Hty as [S2 [Hsub Hty]].
--   apply sub_inversion_arrow in Hsub.
--   destruct Hsub as [U1 [U2 [Heq [Hsub1 Hsub2]]]].
--   inversion Heq; subst...  Qed.
-- 
-- (* ================================================================= *)
-- (** ** Weakening *)
-- ** 약화
-- 
-- (** The weakening lemma is proved as in pure STLC. *)
-- 약화 보조정리는 순수 STLC에서와 같은 방법으로 증명한다.
-- 
-- Lemma weakening : forall Gamma Gamma' t T,
--      includedin Gamma Gamma' ->
--      Gamma  |-- t \in T  ->
--      Gamma' |-- t \in T.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
-- 
-- Lemma weakening_empty : forall Gamma t T,
--      empty |-- t \in T  ->
--      Gamma |-- t \in T.
-- Proof.
--   intros Gamma t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Preservation *)
-- *** 보존성
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--    (x |-> U ; Gamma) |-- t \in T ->
--    empty |-- v \in U   ->
--    Gamma |-- [x:=v]t \in T.
-- Proof.
--   intros Gamma x U t v T Ht Hv.
--   remember (x |-> U; Gamma) as Gamma'.
--   generalize dependent Gamma.
--   induction Ht; intros Gamma' G; simpl; eauto.
--   - (* T_Var *)
--     rename x0 into y.
--     destruct (eqb_spec x y) as [Hxy|Hxy]; subst.
--     + (* x = y *)
--       rewrite update_eq in H.
--       injection H as H. subst.
--       apply weakening_empty. assumption.
--     + (* x<>y *)
--       apply T_Var; [|assumption].
--       rewrite update_neq in H; assumption.
--   - (* T_Abs *)
--     rename x0 into y. subst.
--     destruct (eqb_spec x y) as [Hxy|Hxy]; apply T_Abs; try assumption.
--     + (* x=y *)
--       subst. rewrite update_shadow in Ht. assumption.
--     + (* x <> y *)
--       subst. apply IHHt.
--       rewrite update_permute; auto.
--       - (* rcons *)   (* <=== only new case compared to pure STLC *)
-- 순수 STLC와 비교해 유일하게 새로 생긴 경우다.
--       apply T_RCons; eauto.
--       inversion H0; subst; simpl; auto.
-- Qed.
-- 
-- Theorem preservation : forall t t' T,
--      empty |-- t \in T  ->
--      t --> t'  ->
--      empty |-- t' \in T.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--        intros t' HE; subst;
--        try solve [inversion HE; subst; eauto].
--   - (* T_App *)
--     inversion HE; subst...
--     + (* ST_AppAbs *)
--       destruct (abs_arrow _ _ _ _ _ HT1) as [HA1 HA2].
--       apply substitution_preserves_typing with T0...
--   - (* T_Proj *)
--     inversion HE; subst...
--     destruct (lookup_field_in_value _ _ _ _ H2 HT H)
--       as [vi [Hget Hty]].
--     rewrite H4 in Hget. inversion Hget. subst...
--   - (* T_RCons *)
--     inversion HE; subst...
--     eauto using step_preserves_record_tm.  Qed.
-- 
-- (** _Theorem_: If [t], [t'] are terms and [T] is a type such that
--      [empty |-- t : T] and [t --> t'], then [empty |-- t' : T].
-- _정리_. 항 [t], [t']와 타입 [T]에 대해 [empty |-- t : T]이고 [t --> t']이면 [empty |-- t' : T]이다.
-- 
--     _Proof_: Let [t] and [T] be given such that [empty |-- t : T].  We go
--      by induction on the structure of this typing derivation, leaving
--      [t'] general.  Cases [T_Abs] and [T_RNil] are vacuous because
--      abstractions and [{}] don't step.  Case [T_Var] is vacuous as well,
--      since the context is empty.
-- _증명_. [empty |-- t : T]를 만족하는 [t]와 [T]가 주어졌다고 하자. [t']를 고정하지 않고 타입
-- 유도의 구조에 귀납법을 적용한다. 추상화와 [{}]는 축약할 수 없으므로 [T_Abs]와 [T_RNil]의 경우는
-- 발생하지 않는다. 문맥이 비어 있으므로 [T_Var]도 발생하지 않는다.
-- 
--      - If the final step of the derivation is by [T_App], then there
--        are terms [t1] [t2] and types [T1] [T2] such that [t = t1 t2],
--        [T = T2], [empty |-- t1 : T1 -> T2] and [empty |-- t2 : T1].
-- - 유도의 마지막 규칙이 [T_App]이면 [t = t1 t2], [T = T2], [empty |-- t1 : T1 -> T2],
-- [empty |-- t2 : T1]을 만족하는 항 [t1], [t2]와 타입 [T1], [T2]가 있다.
-- 
--        By inspection of the definition of the step relation, there are
--        three ways [t1 t2] can step.  Cases [ST_App1] and [ST_App2]
--        follow immediately by the induction hypotheses for the typing
--        subderivations and a use of [T_App].
-- 축약 관계의 정의에 따르면 [t1 t2]의 축약 방법은 세 가지다. [ST_App1]과 [ST_App2]의 경우는 부분
-- 타입 유도에 귀납 가설을 적용하고 [T_App]을 쓰면 바로 증명된다.
-- 
--        Suppose instead [t1 t2] steps by [ST_AppAbs].  Then
--        [t1 = \x:S,t12] for some type [S] and term [t12], and
--        [t' = [x:=t2]t12].
-- 이번에는 [ST_AppAbs]에 따라 [t1 t2]가 축약된다고 하자. 그러면 어떤 타입 [S]와 항 [t12]에 대해
-- [t1 = \x:S,t12]이고 [t' = [x:=t2]t12]이다.
-- 
--        By Lemma [abs_arrow], we have [T1 <: S] and [x:S1 |-- s2 : T2].
--        It then follows by lemma [substitution_preserves_typing] that
--        [empty |-- [x:=t2] t12 : T2] as desired.
-- [abs_arrow]에 의해 [T1 <: S]이고 [x:S1 |-- s2 : T2]이다. 이제 [substitution_preserves_typing]에
-- 의해 원하는 결론 [empty |-- [x:=t2] t12 : T2]를 얻는다.
-- 
--      - If the final step of the derivation is by [T_Proj], then there
--        is a term [tr], type [Tr] and label [i] such that [t = tr.i],
--        [empty |-- tr : Tr], and [Tlookup i Tr = Some T].
-- - 유도의 마지막 규칙이 [T_Proj]이면 [t = tr.i], [empty |-- tr : Tr], [Tlookup i Tr = Some T]를
-- 만족하는 항 [tr], 타입 [Tr], 레이블 [i]가 있다.
-- 
--        The IH for the typing derivation gives us that, for any term
--        [tr'], if [tr --> tr'] then [empty |-- tr' Tr].  Inspection of
--        the definition of the step relation reveals that there are two
--        ways a projection can step.  Case [ST_Proj1] follows
--        immediately by the IH.
-- 이 타입 유도에 대한 귀납 가설에 따르면 임의의 항 [tr']에 대해 [tr --> tr']이면
-- [empty |-- tr' Tr]이다. 축약 관계의 정의를 보면 사영을 축약하는 방법은 두 가지다. [ST_Proj1]의
-- 경우는 귀납 가설로 바로 증명된다.
-- 
--        Instead suppose [tr --> i] steps by [ST_ProjRcd].  Then [tr] is a
--        value and there is some term [vi] such that
--        [tlookup i tr = Some vi] and [t' = vi].  But by lemma
--        [lookup_field_in_value], [empty |-- vi : Ti] as desired.
-- 이번에는 [ST_ProjRcd]에 의해 [tr --> i]가 축약된다고 하자. 그러면 [tr]은 값이고
-- [tlookup i tr = Some vi]와 [t' = vi]를 만족하는 항 [vi]가 있다. [lookup_field_in_value]에 의해
-- 원하는 결론 [empty |-- vi : Ti]가 성립한다.
-- 
--      - If the final step of the derivation is by [T_Sub], then there
--        is a type [S] such that [S <: T] and [empty |-- t : S].  The
--        result is immediate by the induction hypothesis for the typing
--        subderivation and an application of [T_Sub].
-- - 유도의 마지막 규칙이 [T_Sub]이면 [S <: T]와 [empty |-- t : S]를 만족하는 타입 [S]가 있다. 부분
-- 타입 유도에 귀납 가설을 적용한 다음 [T_Sub]를 쓰면 결론이 바로 나온다.
-- 
--      - If the final step of the derivation is by [T_RCons], then there
--        exist some terms [t1] [tr], types [T1 Tr] and a label [t] such
--        that [t = i:=t1 :: tr}], [T = i:T1 :: Tr], [record_ty tr],
--        [record_tm Tr], [empty |-- t1 : T1] and [empty |-- tr : Tr].
-- - 유도의 마지막 규칙이 [T_RCons]이면 항 [t1], [tr], 타입 [T1 Tr], 레이블 [t]가 존재하여
-- [t = i:=t1 :: tr}], [T = i:T1 :: Tr], [record_ty tr], [record_tm Tr], [empty |-- t1 : T1],
-- [empty |-- tr : Tr]가 성립한다.
-- 
--        By the definition of the step relation, [t] must have stepped
--        by [ST_Rcd_Head] or [ST_Rcd_Tail].  In the first case, the
--        result follows by the IH for [t1]'s typing derivation and
--        [T_RCons].  In the second case, the result follows by the IH
--        for [tr]'s typing derivation, [T_RCons], and a use of the
--        [step_preserves_record_tm] lemma. *)
-- 축약 관계의 정의에 따라 [t]에 적용한 규칙은 [ST_Rcd_Head] 또는 [ST_Rcd_Tail]이다. 첫째 경우에는
-- [t1]의 타입 유도에 대한 귀납 가설과 [T_RCons]를 사용한다. 둘째 경우에는 [tr]의 타입 유도에 대한
-- 귀납 가설, [T_RCons], [step_preserves_record_tm] 보조정리를 사용하면 결론이 나온다.
-- 
-- End RecordSub.
-- 
-- (* 2026-08-24 09:57 *)
