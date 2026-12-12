namespace PLF.Records

inductive Ty where
  | base (name : String)
  | arrow (input output : Ty)
  | rnil
  | rcons (label : String) (field tail : Ty)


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


example (i : String) : Step (.proj (.rcons i .rnil .rnil) i) .rnil :=
  .field (.cons .nil .nil) (by simp [termLookup])

theorem step_preserves_record_tm (r : RecordTm t) (h : Step t t') : RecordTm t' := by
  cases r <;> cases h <;> constructor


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

theorem canonical_arrow (ht : HasType Γ f (.arrow a b)) (hv : Value f) :
    ∃ x a' t, f = .abs x a' t := by
  cases ht <;> cases hv
  exact ⟨_, _, _, rfl⟩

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


namespace FirstTry

abbrev AssocList (α : Type) := List (String × α)

inductive Ty where
  | base (name : String)
  | arrow (domain codomain : Ty)
  | record (fields : List (String × Ty))

end FirstTry

namespace Examples

abbrev A := Ty.base "A"
abbrev B := Ty.base "B"

def weird_type : Ty := .rcons "a" A B

def fieldTypes : Ty := .rcons "i1" (.arrow A A) (.rcons "i2" (.arrow B B) .rnil)

theorem wf_ty_example : WellFormed fieldTypes :=
  .cons (.arrow .base .base) (.cons (.arrow .base .base) .nil .nil) .cons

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

end PLF.Records

-- (** * Records: Adding Records to STLC *)
-- * Records: STLC에 레코드 추가하기
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- From PLF Require Import Stlc.
-- 
-- (* ################################################################# *)
-- (** * Adding Records *)
-- * 레코드 추가하기
-- 
-- (** We saw in chapter [MoreStlc] how records can be treated as
--     just syntactic sugar for nested uses of products.  This is OK for
--     simple examples, but the encoding is informal (in reality, if we
--     actually treated records this way, the translation would be
--     carried out in the parser, which we are eliding here), and anyway
--     it is not very efficient, nor does it lead to nice error messages
--     for programs that the typechecker rejects.  So it is also
--     interesting to see how records can be treated as first-class
--     citizens of the language.  This chapter shows how.
-- [MoreStlc] 장에서는 곱을 중첩한 표현에 구문 설탕을 입혀 레코드를 나타내는 방법을 보았다. 간단한
-- 예에는 충분하지만 그 인코딩은 비형식적이다. 실제로 이렇게 구현한다면 여기서 생략한 파서가 변환을
-- 맡는다. 효율이 좋지도 않고 타입 검사에서 거부된 프로그램에 이해하기 쉬운 오류 메시지를 주기도
-- 어렵다. 이 장에서는 레코드를 언어에서 직접 지원하는 방법을 살펴본다.
-- 
--     Recall the informal definitions we gave before: *)
-- 앞서 제시한 비형식적 정의를 떠올려 보자.
-- 
-- (**
--     Syntax:
-- 구문
-- 
--        t ::=                          Terms:
--            | {i=t, ..., i=t}             record
--            | t.i                         projection
--            | ...
-- 
--        v ::=                          Values:
--            | {i=v, ..., i=v}             record value
--            | ...
-- 
--        T ::=                          Types:
--            | {i:T, ..., i:T}             record type
--            | ...
-- 
--    Reduction:
-- 환원
-- 
--                                tn ==> tn'
--   -------------------------------------------------------------------- (ST_Rcd)
--   {i1=v1, ..., im=vm, in=tn, ...} ==> {i1=v1, ..., im=vm, in=tn', ...}
-- 
--                                  t1 ==> t1'
--                                --------------                        (ST_Proj1)
--                                t1.i ==> t1'.i
-- 
--                           -------------------------                (ST_ProjRcd)
--                           {..., i=vi, ...}.i ==> vi
-- 
--    Typing:
-- 타입 규칙
-- 
--               Gamma |-- t1 : T1     ...     Gamma |-- tn : Tn
--              ---------------------------------------------------        (T_Rcd)
--              Gamma |-- {i1=t1, ..., in=tn} : {i1:T1, ..., in:Tn}
-- 
--                        Gamma |-- t0 : {..., i:Ti, ...}
--                        -------------------------------                  (T_Proj)
--                             Gamma |-- t0.i : Ti
-- *)
-- 
-- (* ################################################################# *)
-- (** * Formalizing Records *)
-- * 레코드 형식화하기
-- 
-- Module STLCExtendedRecords.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Syntax and Operational Semantics *)
-- *** 구문과 연산 의미론
-- 
-- (** The most obvious way to formalize the syntax of record types would
--     be this: *)
-- 레코드 타입의 구문을 형식화할 때 가장 먼저 떠오르는 정의는 다음과 같다.
-- 
-- Module FirstTry.
-- 
-- Definition alist (X : Type) := list (string * X).
-- 
-- Inductive ty : Type :=
--   | Base     : string -> ty
--   | Arrow    : ty -> ty -> ty
--   | TRcd     : (alist ty) -> ty.
-- 
-- (** Unfortunately, we encounter here a limitation in Rocq: this type
--     does not automatically give us the induction principle we expect:
--     the induction hypothesis in the [TRcd] case doesn't give us
--     any information about the [ty] elements of the list, making it
--     useless for the proofs we want to do.  *)
-- 그런데 여기서 Rocq의 한계에 부딪힌다. 이 타입에서 자동으로 생성되는 귀납 원리는 기대한 것과
-- 다르다. [TRcd]의 경우에 귀납 가설이 목록 안의 [ty] 원소에 관해 아무것도 알려 주지 않으므로
-- 원하는 증명에 쓸 수 없다.
-- 
-- (* Check ty_ind.
--    ====>
--     ty_ind :
--       forall P : ty -> Prop,
--         (forall i : id, P (Base i)) ->
--         (forall t : ty, P t -> forall t0 : ty, P t0
--                             -> P (Arrow t t0)) ->
--         (forall a : alist ty, P (TRcd a)) ->    (* ??? *)
--         forall t : ty, P t
-- *)
-- 
-- End FirstTry.
-- 
-- (** It is possible to get a better induction principle out of Rocq, but
--     the details of how this is done are not very pretty, and the
--     principle we obtain is not as intuitive to use as the ones Rocq
--     generates automatically for simple [Inductive] definitions.
-- Rocq에서 더 나은 귀납 원리를 얻을 수는 있다. 다만 그 과정이 번거롭고, 그렇게 얻은 원리도 단순한
-- [Inductive] 정의에서 Rocq가 자동으로 만들어 주는 원리만큼 직관적으로 쓰기는 어렵다.
-- 
--     Fortunately, there is a different way of formalizing records that
--     is, in some ways, even simpler and more natural: instead of using
--     the standard Rocq [list] type, we can essentially incorporate its
--     constructors ("nil" and "cons") in the syntax of our types. *)
-- 다행히 어떤 면에서는 더 단순하고 자연스럽게 레코드를 형식화하는 방법이 있다. Rocq의 표준 [list]
-- 타입을 쓰는 대신 그 생성자인 ‘nil’과 ‘cons’를 타입의 구문 안으로 가져오면 된다.
-- 
-- Inductive ty : Type :=
--   | Ty_Base : string -> ty
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_RNil : ty
--   | Ty_RCons : string -> ty -> ty -> ty.
-- 
-- (** Similarly, at the level of terms, we have constructors [trnil],
--     for the empty record, and [rcons], which adds a single field to
--     the front of a list of fields. *)
-- 항에도 마찬가지로 빈 레코드를 나타내는 생성자 [trnil]과 필드 목록의 맨 앞에 필드 하나를 추가하는
-- [rcons]를 둔다.
-- 
-- Inductive tm : Type :=
--   | tm_var : string -> tm
--   | tm_app : tm -> tm -> tm
--   | tm_abs : string -> ty -> tm -> tm
--   (* records *)
-- 레코드
--   | tm_rproj : tm -> string -> tm
--   | tm_rnil :  tm
--   | tm_rcons : string -> tm -> tm -> tm.
-- 
-- Notation "x" := x (in custom stlc_ty at level 0, x global) : stlc_scope.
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
-- Notation "'Base' x" := (Ty_Base x) (in custom stlc_ty at level 0, x constr at level 0) : stlc_scope.
-- 
-- Notation "  l ':' t1  '::' t2" := (Ty_RCons l t1 t2) (in custom stlc_ty at level 0, l global, t1 custom stlc_ty at level 0, right associativity).
-- Notation " l := e1 '::' e2" := (tm_rcons l e1 e2) (in custom stlc_tm at level 3, right associativity).
-- Notation "'nil'" := (Ty_RNil) (in custom stlc_ty).
-- Notation "'nil'" := (tm_rnil) (in custom stlc_tm).
-- Notation "o --> l" := (tm_rproj o l) (in custom stlc_tm at level 0).
-- 
-- (** Some examples... *)
-- 몇 가지 예를 보자.
-- Open Scope string_scope.
-- Open Scope stlc_scope.
-- 
-- Notation a := "a".
-- Notation f := "f".
-- Notation g := "g".
-- Notation l := "l".
-- Notation A := <{{ Base "A" }}>.
-- Notation B := <{{ Base "B" }}>.
-- Notation k := "k".
-- Notation i1 := "i1".
-- Notation i2 := "i2".
-- 
-- (** [{ i1:A }] *)
-- 
-- (* Check (RCons i1 A RNil). *)
-- 
-- (** [{ i1:A->B, i2:A }] *)
-- 
-- (* Check (RCons i1 (Arrow A B)
--            (RCons i2 A RNil)). *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Well-Formedness *)
-- *** 올바른 형식
-- Check <{{ nil -> nil }}>.
-- 
-- (** One issue with generalizing the abstract syntax for records from
--     lists to the nil/cons presentation is that it introduces the
--     possibility of writing strange types like this... *)
-- 레코드의 추상 구문을 목록에서 nil/cons 표현으로 일반화하면 다음과 같은 이상한 타입도 쓸 수 있다.
-- 
-- Definition weird_type := <{{  a : A  :: B }}>.
-- 
-- (** where the "tail" of a record type is not actually a record type! *)
-- 이 레코드 타입은 ‘꼬리’가 레코드 타입이 아니다.
-- 
-- (** We'll structure our typing judgement so that no ill-formed types
--     like [weird_type] are ever assigned to terms.  To support this, we
--     define predicates [record_ty] and [record_tm], which identify
--     record types and terms, and [well_formed_ty] which rules out the
--     ill-formed types. *)
-- [weird_type]처럼 형식이 잘못된 타입이 항에 부여되지 않도록 타입 판정을 구성한다. 이를 위해
-- 레코드 타입과 레코드 항을 각각 식별하는 술어 [record_ty], [record_tm]과 형식이 잘못된 타입을
-- 걸러 내는 [well_formed_ty]를 정의한다.
-- 
-- (** First, a type is a record type if it is built with just [RNil]
--     and [RCons] at the outermost level. *)
-- 먼저 가장 바깥쪽 생성자가 [RNil] 또는 [RCons]이면 레코드 타입이다.
-- 
-- Inductive record_ty : ty -> Prop :=
--   | RTnil :
--         record_ty <{{ nil }}>
--   | RTcons : forall i T1 T2,
--         record_ty <{{ i : T1 :: T2 }}>.
-- 
-- (** With this, we can define well-formed types. *)
-- 이제 형식이 올바른 타입을 정의할 수 있다.
-- 
-- Inductive well_formed_ty : ty -> Prop :=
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
-- Hint Constructors record_ty well_formed_ty : core.
-- 
-- (** Note that [record_ty] is not recursive -- it just checks the
--     outermost constructor.  The [well_formed_ty] property, on the
--     other hand, verifies that the whole type is well formed in the
--     sense that the tail of every record (the second argument to
--     [RCons]) is a record.
-- [record_ty]는 가장 바깥쪽 생성자만 확인하므로 재귀적으로 정의하지 않는다. 한편 [well_formed_ty]는
-- 타입 전체를 검사한다. 모든 레코드의 꼬리, 곧 [RCons]의 두 번째 인자가 레코드여야 한다.
-- 
--     Of course, we should also be concerned about ill-formed terms, not
--     just types; but typechecking can rule those out without the help
--     of an extra [well_formed_tm] definition because it already
--     examines the structure of terms.  All we need is an analog of
--     [record_ty] saying that a term is a record term if it is built
--     with [trnil] and [rcons]. *)
-- 물론 타입뿐 아니라 항도 형식이 잘못될 수 있다. 다만 타입 검사는 이미 항의 구조를 들여다보므로
-- 별도의 [well_formed_tm] 정의 없이도 그런 항을 걸러 낼 수 있다. [record_ty]에 대응하여 [trnil]이나
-- [rcons]로 만든 항이 레코드 항임을 나타내는 술어만 있으면 된다.
-- Lemma wf_ty_example: well_formed_ty <{{  i1 : (A -> A) ::  i2 : (B -> B) :: nil }}>.
-- Proof.
--   auto.
-- Qed.
-- 
-- Inductive record_tm : tm -> Prop :=
--   | rtnil :
--         record_tm <{ nil }>
--   | rtcons : forall i t1 t2,
--         record_tm <{ i := t1 :: t2 }>.
-- 
-- Hint Constructors record_tm : core.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Substitution *)
-- *** 치환
-- 
-- (** Substitution extends easily. *)
-- 치환도 쉽게 확장할 수 있다.
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc_tm at level 5, x global, s custom stlc_tm,
--       t custom stlc_tm at next level, right associativity).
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
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm).
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Reduction *)
-- *** 환원
-- 
-- (** A record is a value if all of its fields are. *)
-- 모든 필드가 값이면 레코드도 값이다.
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
-- (** To define reduction, we'll need a utility function for extracting
--     one field from record term: *)
-- 축약을 정의하려면 레코드 항에서 필드 하나를 꺼내는 보조 함수가 필요하다.
-- 
-- Fixpoint tlookup (i:string) (tr:tm) : option tm :=
--   match tr with
--   | <{ i' := t :: tr'}> => if String.eqb i i' then Some t else tlookup i tr'
--   | _ => None
--   end.
-- 
-- (** The [step] function uses this term-level lookup function in the
--     projection rule. *)
-- [step] 함수의 사영 규칙은 이 항 수준의 조회 함수를 사용한다.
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
-- Notation multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- Hint Constructors step : core.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Typing *)
-- *** 타입 규칙
-- 
-- (** Next we define the typing rules.  These are nearly direct
--     transcriptions of the inference rules shown above: the only
--     significant difference is the use of [well_formed_ty].  In the
--     informal presentation we used a grammar that only allowed
--     well-formed record types, so we didn't have to add a separate
--     check.
-- 다음으로 타입 규칙을 정의한다. 앞서 제시한 추론 규칙을 거의 그대로 옮긴 것이며, 주요 차이는
-- [well_formed_ty]를 사용한다는 점이다. 비형식적 설명에서는 형식이 올바른 레코드 타입만 허용하는
-- 문법을 사용했으므로 따로 검사할 필요가 없었다.
-- 
--     One sanity condition that we'd like to maintain is that, whenever
--     [has_type Gamma t T] holds, will also be the case that
--     [well_formed_ty T], so that [has_type] never assigns ill-formed
--     types to terms.  In fact, we prove this theorem below.  However,
--     we don't want to clutter the definition of [has_type] with
--     unnecessary uses of [well_formed_ty].  Instead, we place
--     [well_formed_ty] checks only where needed: where an inductive call
--     to [has_type] won't already be checking the well-formedness of a
--     type.  For example, we check [well_formed_ty T] in the [T_Var]
--     case, because there is no inductive [has_type] call that would
--     enforce this.  Similarly, in the [T_Abs] case, we require a proof
--     of [well_formed_ty T11] because the inductive call to [has_type]
--     only guarantees that [T12] is well-formed. *)
-- 유지하고 싶은 조건은 [has_type Gamma t T]가 성립할 때마다 [well_formed_ty T]도 성립한다는
-- 것이다. 그래야 [has_type]이 형식이 잘못된 타입을 항에 부여하지 않는다. 아래에서 이를 실제로
-- 증명한다. [has_type]의 정의가 불필요한 검사로 복잡해지지 않도록 [has_type]의 귀납적 호출만으로
-- 타입의 형식이 확인되지 않는 곳에만 [well_formed_ty]를 넣는다. 예를 들어 [T_Var]에는 그런 호출이
-- 없으므로 [well_formed_ty T]를 검사한다. [T_Abs]에서도 귀납적 호출은 [T12]의 형식만 보장하므로
-- [well_formed_ty T11]의 증명이 필요하다.
-- 
-- Fixpoint Tlookup (i:string) (Tr:ty) : option ty :=
--   match Tr with
--   | <{{ i' : T :: Tr' }}> =>
--       if String.eqb i i' then Some T else Tlookup i Tr'
--   | _ => None
--   end.
-- 
-- Definition context := partial_map ty.
-- 
-- Notation "x '|->' v ';' m " := (update m x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v  custom stlc_ty, right associativity) : stlc_scope.
-- 
-- Notation "x '|->' v " := (update empty x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v custom stlc_ty) : stlc_scope.
-- 
-- Notation "'empty'" := empty (in custom stlc_tm) : stlc_scope.
-- 
-- Reserved Notation "<{ Gamma '|--' t '\in' T }>"
--             (at level 0, Gamma custom stlc_tm at level 200, t custom stlc_tm, T custom stlc_ty).
-- 
-- Inductive has_type (Gamma : context) :tm -> ty -> Prop :=
--   | T_Var : forall x T,
--       Gamma x = Some T ->
--       well_formed_ty T ->
--       <{ Gamma |-- x \in T }>
--   | T_Abs : forall x T11 T12 t12,
--       well_formed_ty T11 ->
--       <{ x |-> T11; Gamma |-- t12 \in T12 }> ->
--       <{ Gamma |-- \x : T11, t12 \in T11 -> T12 }>
--   | T_App : forall T1 T2 t1 t2,
--       <{ Gamma |-- t1 \in T1 -> T2 }> ->
--       <{ Gamma |-- t2 \in T1 }> ->
--       <{ Gamma |-- ( t1 t2) \in T2 }>
--   (* records: *)
-- 레코드
--   | T_Proj : forall i t Ti Tr,
--       <{ Gamma |-- t \in Tr }> ->
--       Tlookup i Tr = Some Ti ->
--       <{ Gamma |-- (t --> i) \in Ti }>
--   | T_RNil :
--       <{ Gamma |-- nil \in nil }>
--   | T_RCons : forall i t T tr Tr,
--       <{ Gamma |-- t \in T }> ->
--       <{ Gamma |-- tr \in Tr }> ->
--       record_ty Tr ->
--       record_tm tr ->
--       <{ Gamma |-- ( i := t :: tr) \in i : T :: Tr }>
-- 
-- where "<{ Gamma '|--' t '\in' T }>" := (has_type Gamma t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
-- 
-- (** **** Exercise: 2 stars, standard (examples)
-- **** 연습문제: 별 2개, 표준 (examples)
-- 
--     Finish the proofs below.  Feel free to use Rocq's automation
--     features in this proof.  However, if you are not confident about
--     how the type system works, you may want to carry out the proofs
--     first using the basic features ([apply] instead of [eapply], in
--     particular) and then perhaps compress it using automation.
-- 아래 증명을 완성하라. Rocq의 자동화 기능을 사용해도 좋다. 아직 타입 시스템에 익숙하지 않다면
-- 먼저 기본 기능으로 증명해 보라. 특히 [eapply] 대신 [apply]를 써 보고, 나중에 자동화로 증명을
-- 줄여 보는 것도 좋다.
-- 
--     Before starting to prove _anything_, make sure you understand what
--     it is saying. :-) *)
-- _어떤_ 증명이든 시작하기 전에 명제가 무엇을 말하는지부터 확인하라.
-- 
-- Lemma typing_example_2 :
--   <{ empty |-- (\a : ( i1 : (A -> A) :: i2 : (B -> B) :: nil), a --> i2)
--             ( i1 := (\a : A, a) :: i2 := (\a : B,a ) :: nil )  \in B -> B }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Example typing_nonexample :
--   ~ exists T,
--      <{ (a |-> <{{  i2 : (A -> A) :: nil   }}>) |--
--        ( i1 := (\a : B, a) :: a ) \in
--                T }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Example typing_nonexample_2 : forall y,
--   ~ exists T,
--    <{ (y |-> A) |--
--      (\a : ( i1 : A  :: nil ), a --> i1 )
--       ( i1 := y :: i2 := y :: nil )  \in T }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Properties of Typing *)
-- ** 타이핑의 성질
-- 
-- (** The proofs of progress and preservation for this system are
--     essentially the same as for the pure simply typed lambda-calculus,
--     but we need to add some technical lemmas involving records. *)
-- 이 시스템의 진행성과 보존성 증명은 순수 단순 타입 람다 계산에서와 거의 같다. 다만 레코드에 관한
-- 보조정리가 몇 개 더 필요하다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Well-Formedness *)
-- *** 올바른 형식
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
--     destruct (String.eqb i s)...
--     inversion H0. subst...  Qed.
-- 
-- Lemma step_preserves_record_tm : forall tr tr',
--   record_tm tr ->
--   tr --> tr' ->
--   record_tm tr'.
-- Proof.
--   intros tr tr' Hrt Hstp.
--   inversion Hrt; subst; inversion Hstp; subst; auto.
-- Qed.
-- 
-- Lemma has_type__wf : forall Gamma t T,
--   <{ Gamma |-- t \in T }> -> well_formed_ty T.
-- Proof with eauto.
--   intros Gamma t T Htyp.
--   induction Htyp...
--   - (* T_App *)
--     inversion IHHtyp1...
--   - (* T_Proj *)
--     eapply wf_rcd_lookup...
-- Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Field Lookup *)
-- *** 필드 조회
-- 
-- (** Lemma: If [empty |-- v : T] and [Tlookup i T] returns [Some Ti],
--      then [tlookup i v] returns [Some ti] for some term [ti] such
--      that [empty |-- ti \in Ti].
-- 보조정리. [empty |-- v : T]이고 [Tlookup i T]가 [Some Ti]를 반환하면, [empty |-- ti \in Ti]를
-- 만족하는 어떤 항 [ti]에 대해 [tlookup i v]가 [Some ti]를 반환한다.
-- 
--     Proof: By induction on the typing derivation [Htyp].  Since
--       [Tlookup i T = Some Ti], [T] must be a record type, this and
--       the fact that [v] is a value eliminate most cases by inspection,
--       leaving only the [T_RCons] case.
-- 증명. 타입 유도 [Htyp]에 귀납법을 적용한다. [Tlookup i T = Some Ti]이므로 [T]는 레코드 타입이다.
-- 이 사실과 [v]가 값이라는 점을 이용하면 [T_RCons] 이외의 모든 경우를 바로 배제할 수 있다.
-- 
--       If the last step in the typing derivation is by [T_RCons], then
--       [t = rcons i0 t tr] and [T = RCons i0 T Tr] for some [i0],
--       [t], [tr], [T] and [Tr].
-- 타입 유도의 마지막 규칙이 [T_RCons]이면 어떤 [i0], [t], [tr], [T], [Tr]에 대해
-- [t = rcons i0 t tr]이고 [T = RCons i0 T Tr]이다.
-- 
--       This leaves two possiblities to consider - either [i0 = i] or
--       not.
-- 이제 [i0 = i]가 성립하는지에 따라 두 경우로 나눈다.
-- 
--       - If [i = i0], then since [Tlookup i (RCons i0 T Tr) = Some
--         Ti] we have [T = Ti].  It follows that [t] itself satisfies
--         the theorem.
-- - [i = i0]이면 [Tlookup i (RCons i0 T Tr) = Some Ti]이므로 [T = Ti]이다. 따라서 [t] 자체가
-- 정리의 조건을 만족한다.
-- 
--       - On the other hand, suppose [i <> i0].  Then
-- - 이번에는 [i <> i0]이라고 하자. 그러면
-- 
--         Tlookup i T = Tlookup i Tr
-- 
--         and
-- 그리고
-- 
--         tlookup i t = tlookup i tr,
-- 
--         so the result follows from the induction hypothesis. []
-- 이므로 귀납 가설에서 결론이 따라온다. []
-- 
--     Here is the formal statement:
-- 이를 형식적으로 쓰면 다음과 같다.
-- *)
-- 
-- Lemma lookup_field_in_value : forall v T i Ti,
--   value v ->
--   <{ empty |-- v \in T }> ->
--   Tlookup i T = Some Ti ->
--   exists ti, tlookup i v = Some ti /\ <{ empty |-- ti \in Ti }>.
-- Proof with eauto.
--   intros v T i Ti Hval Htyp Hget.
--   remember empty as Gamma.
--   induction Htyp; subst; try solve_by_invert...
--   - (* T_RCons *)
--     simpl in Hget. simpl. destruct (String.eqb i i0).
--     + (* i is first *)
-- i가 첫 번째 필드인 경우
--       simpl. injection Hget as Hget. subst.
--       exists t...
--     + (* get tail *)
-- 꼬리를 구한다
--       destruct IHHtyp2 as [vi [Hgeti Htypi] ]...
--       inversion Hval... Qed.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Progress *)
-- *** 진행성
-- 
-- Theorem progress : forall t T,
--      <{ empty |-- t \in T }> ->
--      value t \/ exists t', t --> t'.
-- Proof with eauto.
--   (* Theorem: Suppose empty |-- t : T.  Then either
-- 정리. empty |-- t : T라고 하자. 그러면 다음 중 하나가 성립한다.
--        1. t is a value, or
-- 1. t는 값이다.
--        2. t --> t' for some t'.
--      Proof: By induction on the given typing derivation. *)
-- 2. 어떤 t'에 대해 t --> t'이다. 증명. 주어진 타입 유도에 귀납법을 적용한다.
--   intros t T Ht.
--   remember empty as Gamma.
--   generalize dependent HeqGamma.
--   induction Ht; intros HeqGamma; subst.
--   - (* T_Var *)
--     (* The final rule in the given typing derivation cannot be
--        [T_Var], since it can never be the case that
--        [empty |-- x : T] (since the context is empty). *)
-- 문맥이 비어 있으므로 [empty |-- x : T]가 성립할 수 없다. 따라서 주어진 타입 유도의 마지막 규칙은
-- [T_Var]일 수 없다.
--     inversion H.
--   - (* T_Abs *)
--     (* If the [T_Abs] rule was the last used, then
--        [t = abs x T11 t12], which is a value. *)
-- 마지막에 [T_Abs]를 적용했다면 [t = abs x T11 t12]이므로 [t]는 값이다.
--     left...
--   - (* T_App *)
--     (* If the last rule applied was T_App, then [t = t1 t2],
--        and we know from the form of the rule that
--          [empty |-- t1 : T1 -> T2]
--          [empty |-- t2 : T1]
--        By the induction hypothesis, each of t1 and t2 either is a value
--        or can take a step. *)
-- 마지막 규칙이 T_App이면 [t = t1 t2]이고, 규칙의 형태로부터 [empty |-- t1 : T1 -> T2]와
-- [empty |-- t2 : T1]을 안다. 귀납 가설에 따라 t1과 t2는 각각 값이거나 한 단계 축약할 수 있다.
--     right.
--     destruct IHHt1; subst...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2; subst...
--       * (* t2 is a value *)
-- t2가 값이다.
--       (* If both [t1] and [t2] are values, then we know that
--          [t1 = abs x T11 t12], since abstractions are the only
--          values that can have an arrow type.  But
--          [(abs x T11 t12) t2 --> [x:=t2]t12] by [ST_AppAbs]. *)
-- [t1]과 [t2]가 모두 값이라면 함수 타입을 가질 수 있는 값은 추상화뿐이므로 [t1 = abs x T11 t12]이다.
-- [ST_AppAbs]에 의해 [(abs x T11 t12) t2 --> [x:=t2]t12]이다.
--         inversion H; subst; try solve_by_invert.
--         exists <{ [x:=t2]t0 }>...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         (* If [t1] is a value and [t2 --> t2'], then
--            [t1 t2 --> t1 t2'] by [ST_App2]. *)
-- [t1]이 값이고 [t2 --> t2']이면 [ST_App2]에 따라 [t1 t2 --> t1 t2']이다.
--         destruct H0 as [t2' Hstp]. exists <{ t1 t2' }>...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       (* Finally, If [t1 --> t1'], then [t1 t2 --> t1' t2]
--          by [ST_App1]. *)
-- 마지막으로 [t1 --> t1']이면 [ST_App1]에 따라 [t1 t2 --> t1' t2]이다.
--       destruct H as [t1' Hstp]. exists <{ t1' t2 }>...
--   - (* T_Proj *)
--     (* If the last rule in the given derivation is [T_Proj], then
--        [t = rproj t i] and
--            [empty |-- t : (TRcd Tr)]
--        By the IH, [t] either is a value or takes a step. *)
-- 주어진 유도의 마지막 규칙이 [T_Proj]이면 [t = rproj t i]이고 [empty |-- t : (TRcd Tr)]이다. 귀납
-- 가설에 따라 [t]는 값이거나 한 단계 축약할 수 있다.
--     right. destruct IHHt...
--     + (* rcd is value *)
-- 레코드가 값인 경우
--       (* If [t] is a value, then we may use lemma
--          [lookup_field_in_value] to show [tlookup i t = Some ti]
--          for some [ti] which gives us [rproj i t --> ti] by
--          [ST_ProjRcd]. *)
-- [t]가 값이면 [lookup_field_in_value]를 써서 어떤 [ti]에 대해 [tlookup i t = Some ti]임을 보일 수
-- 있다. 따라서 [ST_ProjRcd]에 의해 [rproj i t --> ti]이다.
--       destruct (lookup_field_in_value _ _ _ _ H0 Ht H)
--         as [ti [Hlkup _] ].
--       exists ti...
--     + (* rcd_steps *)
--       (* On the other hand, if [t --> t'], then
--          [rproj t i --> rproj t' i] by [ST_Proj1]. *)
-- 한편 [t --> t']이면 [ST_Proj1]에 의해 [rproj t i --> rproj t' i]이다.
--       destruct H0 as [t' Hstp]. exists <{ t' --> i }>...
--   - (* T_RNil *)
--     (* If the last rule in the given derivation is [T_RNil],
--        then [t = trnil], which is a value. *)
-- 주어진 유도의 마지막 규칙이 [T_RNil]이면 [t = trnil]이고 이는 값이다.
--     left...
--   - (* T_RCons *)
--     (* If the last rule is [T_RCons], then [t = rcons i t tr] and
--          [empty |-- t : T]
--          [empty |-- tr : Tr]
--        By the IH, each of [t] and [tr] either is a value or can
--        take a step. *)
-- 마지막 규칙이 [T_RCons]이면 [t = rcons i t tr]이고 [empty |-- t : T], [empty |-- tr : Tr]이다.
-- 귀납 가설에 따라 [t]와 [tr]은 각각 값이거나 한 단계 축약할 수 있다.
--     destruct IHHt1...
--     + (* head is a value *)
-- 리스트의 머리가 값인 경우
--       destruct IHHt2; try reflexivity.
--       * (* tail is a value *)
-- 꼬리가 값인 경우
--       (* If [t] and [tr] are both values, then [rcons i t tr]
--          is a value as well. *)
-- [t]와 [tr]이 모두 값이면 [rcons i t tr]도 값이다.
--         left...
--       * (* tail steps *)
-- 리스트의 꼬리가 한 단계 환원되는 경우
--         (* If [t] is a value and [tr --> tr'], then
--            [rcons i t tr --> rcons i t tr'] by
--            [ST_Rcd_Tail]. *)
-- [t]가 값이고 [tr --> tr']이면 [ST_Rcd_Tail]에 의해 [rcons i t tr --> rcons i t tr']이다.
--         right. destruct H2 as [tr' Hstp].
--         exists <{ i := t :: tr'}>...
--     + (* head steps *)
-- 리스트의 머리가 한 단계 환원되는 경우
--       (* If [t --> t'], then
--          [rcons i t tr --> rcons i t' tr]
--          by [ST_Rcd_Head]. *)
-- [t --> t']이면 [ST_Rcd_Head]에 의해 [rcons i t tr --> rcons i t' tr]이다.
--       right. destruct H1 as [t' Hstp].
--       exists <{ i := t' :: tr }>...  Qed.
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
--      <{ Gamma  |-- t \in T }> ->
--      <{ Gamma' |-- t \in T }>.
-- Proof.
--   intros Gamma Gamma' t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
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
-- (* ----------------------------------------------------------------- *)
-- (** *** Preservation *)
-- *** 보존성
-- 
-- (** As before, we prove the substitution lemma by induction
--     on the term t. The only new case (compared to the proof in
--     StlcProp.v) is the case of rcons. For this case, we must do a little
--     extra work to show that substituting into a term doesn't change
--     whetherit is a record term. *)
-- 앞에서처럼 항 t에 대한 귀납법으로 치환 보조정리를 증명한다. StlcProp.v의 증명과 비교할 때 새롭게
-- 다룰 경우는 rcons뿐이다. 이때는 치환이 어떤 항의 레코드 항 여부를 바꾸지 않는다는 사실을 추가로
-- 보인다.
-- 
-- Lemma substitution_preserves_typing : forall Gamma x U t v T,
--   <{ x |-> U ; Gamma |-- t \in T }> ->
--   <{ empty |-- v \in U }>  ->
--   <{ Gamma |-- [x:=v]t \in T }>.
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
--       rewrite update_eq in H1.
--       injection H1 as H1; subst.
--       apply weakening_empty. assumption.
--     + (* x<>y *)
--       apply T_Var. rewrite update_neq in H1; auto. assumption.
--   - (* abs *)
-- 추상화(abs)
--     rename s into y, t into T.
--     destruct (eqb_spec x y); subst; apply T_Abs; try assumption.
--     + (* x=y *)
--       rewrite update_shadow in H5. assumption.
--     + (* x<>y *)
--       apply IHt.
--       rewrite update_permute; auto.
--   - (* rcons *)   (* <=== only new case compared to pure STLC *)
-- 순수 STLC와 비교해 유일하게 새로 생긴 경우다.
--      apply T_RCons; eauto.
--      inversion H7; subst; simpl; auto.
-- Qed.
-- 
-- Theorem preservation : forall t t' T,
--   <{ empty |-- t \in T }>  ->
--   t --> t'  ->
--   <{ empty |-- t' \in T }>.
-- Proof with eauto.
--   intros t t' T HT. generalize dependent t'.
--   remember empty as Gamma.
--   induction HT;
--        intros t' HE; subst;
--        try solve [inversion HE; subst; auto].
--   - (* T_App *)
--     inversion HE; subst...
--     + (* ST_AppAbs *)
--       apply substitution_preserves_typing with T1...
--       inversion HT1...
--   - (* T_Proj *) (* <=== new case compared to pure STLC *)
-- 순수 STLC와 비교해 새로 생긴 경우다.
--     (* If the last rule was [T_Proj], then [t = rproj t1 i].
--        Two rules could have caused [t --> t']: [T_Proj1] and
--        [T_ProjRcd].  The typing of [t'] follows from the IH
--        in the former case, so we only consider [T_ProjRcd].
-- 마지막 규칙이 [T_Proj]이면 [t = rproj t1 i]이다. [t --> t']에 적용한 규칙은 [T_Proj1]과
-- [T_ProjRcd] 중 하나다. 전자에서는 귀납 가설로 [t']의 타입을 구할 수 있으므로 [T_ProjRcd]만
-- 살펴보자.
-- 
--        Here we have that [t] is a record value.  Since rule
--        [T_Proj] was used, we know [empty |-- t \in Tr] and
--        [Tlookup i Tr = Some Ti] for some [i] and [Tr].
--        We may therefore apply lemma [lookup_field_in_value]
--        to find the record element this projection steps to. *)
-- 여기서 [t]는 레코드 값이다. [T_Proj]를 사용했으므로 어떤 [i]와 [Tr]에 대해 [empty |-- t \in Tr]이고
-- [Tlookup i Tr = Some Ti]이다. 따라서 [lookup_field_in_value]를 적용해 이 사영이 한 단계 후에
-- 돌려줄 레코드 원소를 찾을 수 있다.
--     inversion HE; subst...
--     destruct (lookup_field_in_value _ _ _ _ H2 HT H)
--       as [vi [Hget Htyp] ].
--     rewrite H4 in Hget. injection Hget as Hget. subst...
--   - (* T_RCons *) (* <=== new case compared to pure STLC *)
-- 순수 STLC와 비교해 새로 생긴 경우다.
--     (* If the last rule was [T_RCons], then [t = rcons i t tr]
--        for some [i], [t] and [tr] such that [record_tm tr].  If
--        the step is by [ST_Rcd_Head], the result is immediate by
--        the IH.  If the step is by [ST_Rcd_Tail], [tr --> tr2']
--        for some [tr2'] and we must also use lemma [step_preserves_record_tm]
--        to show [record_tm tr2']. *)
-- 마지막 규칙이 [T_RCons]이면 [record_tm tr]을 만족하는 어떤 [i], [t], [tr]에 대해
-- [t = rcons i t tr]이다. [ST_Rcd_Head]로 축약한 경우에는 귀납 가설에서 결론이 바로 나온다.
-- [ST_Rcd_Tail]로 축약했다면 어떤 [tr2']에 대해 [tr --> tr2']이며, [step_preserves_record_tm]도
-- 사용하여 [record_tm tr2']임을 보여야 한다.
--     inversion HE; subst...
--     apply T_RCons... eapply step_preserves_record_tm...
-- Qed.
-- 
-- End STLCExtendedRecords.
-- 
-- (* 2026-08-24 09:57 *)
