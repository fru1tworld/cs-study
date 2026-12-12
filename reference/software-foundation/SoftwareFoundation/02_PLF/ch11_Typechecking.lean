import SoftwareFoundation.«02_PLF».ch09_MoreStlc

namespace PLF.Typechecking

open Stlc
open scoped MyGetElem

deriving instance DecidableEq for Stlc.Ty

def eqbTy (a b : Ty) : Bool := decide (a = b)

theorem eqbTy_refl (a : Ty) : eqbTy a a = true := by simp [eqbTy]

theorem eqbTy_eq {a b : Ty} (h : eqbTy a b = true) : a = b := by
  simpa [eqbTy] using h

namespace FirstTry

-- The first presentation spells out failure propagation with nested matches.
-- 첫 번째 구현은 중첩된 패턴 매칭으로 실패가 어떻게 전달되는지 명시한다.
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

end FirstTry

/-- Each successful branch also constructs the corresponding typing derivation. -/
-- 성공하는 분기에서는 해당하는 타입 유도도 함께 만든다.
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

def typeCheck (Γ : Context) (t : Stlc.Tm) : Option Ty :=
  (infer Γ t).map Subtype.val

theorem type_checking_sound {Γ t a} (h : typeCheck Γ t = some a) : HasType Γ t a := by
  unfold typeCheck at h
  cases hi : infer Γ t with
  | none => simp [hi] at h
  | some result =>
    have he : result.val = a := by simpa [hi] using h
    exact he ▸ result.property

theorem infer_complete {Γ t a} (h : HasType Γ t a) :
    infer Γ t = some ⟨a, h⟩ := by
  induction h <;> simp_all [infer]
  split <;> simp_all
  grind

theorem type_checking_complete {Γ t a} (h : HasType Γ t a) : typeCheck Γ t = some a := by
  simp [typeCheck, infer_complete h]

example : typeCheck ∅ (.abs "x" .bool (.var "x")) = some (.arrow .bool .bool) := rfl

namespace Extensions

open StlcExtended

deriving instance DecidableEq for StlcExtended.Ty

def eqbTy (a b : StlcExtended.Ty) : Bool := decide (a = b)

theorem eqbTy_refl (a : StlcExtended.Ty) : eqbTy a a = true := by simp [eqbTy]

theorem eqbTy_eq {a b : StlcExtended.Ty} (h : eqbTy a b = true) : a = b := by
  simpa [eqbTy] using h

-- Complete the cases for sums, lists, unit, pairs, let and fix.
-- 합 타입, 리스트, 단위 타입, 순서쌍, let, fix의 경우를 완성하라.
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

theorem type_checking_sound {Γ t a} (h : typeCheck Γ t = some a) :
    StlcExtended.HasType Γ t a := by sorry

theorem type_checking_complete {Γ t a} (h : StlcExtended.HasType Γ t a) :
    typeCheck Γ t = some a := by sorry

def valuef : StlcExtended.Tm → Bool
  | .var _ | .app _ _ => false
  | .abs _ _ _ | .const _ => true
  | .succ _ | .pred _ | .mult _ _ | .ite0 _ _ _ => false
  | _ => by sorry

def assertValue (b : Bool) (r : Option StlcExtended.Tm) : Option StlcExtended.Tm :=
  if b then r else none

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
  | _ => by sorry

theorem sound_valuef (h : valuef t = true) : StlcExtended.Tm.IsValue t := by sorry

theorem complete_valuef (h : StlcExtended.Tm.IsValue t) : valuef t = true := by sorry

theorem value_stepf_nf (h : StlcExtended.Tm.IsValue t) : stepf t = none := by sorry

theorem sound_stepf (h : stepf t = some u) : StlcExtended.Step t u := by sorry

theorem complete_stepf (h : StlcExtended.Step t u) : stepf t = some u := by sorry

end Extensions

namespace StlcImpl
-- Exercise (5 stars, optional). Write a parser for the extended term language.
-- Combine its result with Extensions.typeCheck and Extensions.stepf to build
-- the complete typechecker and interpreter.
-- 연습문제(별 5개, 선택). 확장한 항 언어의 파서를 작성하라. 파싱 결과를 Extensions.typeCheck 및
-- Extensions.stepf와 연결해 완전한 타입 검사기와 인터프리터를 만들어라.
end StlcImpl

end PLF.Typechecking

-- (** * Typechecking: A Typechecker for STLC *)
-- * Typechecking: STLC의 타입 검사기
-- 
-- (** The [has_type] relation of the STLC defines what it means for a
--     term to belong to a type (in some context).  But it doesn't, by
--     itself, give us an algorithm for _checking_ whether or not a term
--     is well typed.
-- STLC의 [has_type] 관계는 어떤 문맥에서 한 항이 어떤 타입을 가진다는 것이 무슨 뜻인지 정의한다.
-- 하지만 이 관계만으로는 주어진 항의 타입이 올바른지 _검사하는_ 알고리즘을 얻지 못한다.
-- 
--     Fortunately, the rules defining [has_type] are _syntax directed_
--     -- that is, for every syntactic form of the language, there is
--     just one rule that can be used to give a type to terms of that
--     form.  This makes it straightforward to translate the typing rules
--     into clauses of a typechecking _function_ that takes a term and a
--     context and either returns the term's type or else signals that
--     the term is not typable.  *)
-- 다행히 [has_type]의 규칙은 _구문 지향적_이다. 항의 구문 형태마다 타입을 부여할 수 있는 규칙이
-- 정확히 하나씩 있다. 따라서 각 타입 규칙을 타입 검사 _함수_의 분기로 옮기기 쉽다. 이 함수는 항과
-- 문맥을 받아 항의 타입을 반환하거나 타입을 부여할 수 없음을 알린다.
-- 
-- (** This short chapter constructs such a function and proves it
--     correct. *)
-- 이 짧은 장에서는 그 함수를 구현하고 정확성을 증명한다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- Set Warnings "-non-recursive".
-- From Stdlib Require Import Bool.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- From PLF Require Import Stlc.
-- From PLF Require MoreStlc.
-- 
-- Module STLCTypes.
-- Export STLC.
-- 
-- (* ################################################################# *)
-- (** * Comparing Types *)
-- * 타입 비교
-- 
-- (** First, we need a function to compare two types for equality... *)
-- 먼저 두 타입이 같은지 비교하는 함수가 필요하다.
-- 
-- Fixpoint eqb_ty (T1 T2:ty) : bool :=
--   match T1,T2 with
--   | <{{ Bool }}> , <{{ Bool }}> =>
--       true
--   | <{{ T11->T12 }}>, <{{ T21->T22 }}> =>
--       andb (eqb_ty T11 T21) (eqb_ty T12 T22)
--   | _,_ =>
--       false
--   end.
-- 
-- (** ... and we need to establish the usual two-way connection between
--     the boolean result returned by [eqb_ty] and the logical
--     proposition that its inputs are equal. *)
-- 그런 다음 [eqb_ty]의 불리언 결과와 두 입력이 같다는 논리 명제가 양방향으로 대응함을 보인다.
-- 
-- Lemma eqb_ty_refl : forall T,
--   eqb_ty T T = true.
-- Proof.
--   intros T. induction T; simpl.
--     reflexivity.
--     rewrite IHT1. rewrite IHT2. reflexivity.  Qed.
-- 
-- Lemma eqb_ty__eq : forall T1 T2,
--   eqb_ty T1 T2 = true -> T1 = T2.
-- Proof with auto.
--   intros T1. induction T1; intros T2 Hbeq; destruct T2; inversion Hbeq.
--   - (* T1=Bool *)
--     reflexivity.
--   - (* T1 = T1_1->T1_2 *)
--     rewrite andb_true_iff in H0. inversion H0 as [Hbeq1 Hbeq2].
--     apply IHT1_1 in Hbeq1. apply IHT1_2 in Hbeq2. subst...  Qed.
-- End STLCTypes.
-- 
-- (* ################################################################# *)
-- (** * The Typechecker *)
-- * 타입 검사기
-- 
-- (** The typechecker works by walking over the structure of the given
--     term, returning either [Some T] or [None].  Each time we make a
--     recursive call to find out the types of the subterms, we need to
--     pattern-match on the results to make sure that they are not
--     [None].  Also, in the [app] case, we use pattern matching to
--     extract the left- and right-hand sides of the function's arrow
--     type (and fail if the type of the function is not [T11->T12]
--     for some [T11] and [T12]). *)
-- 타입 검사기는 주어진 항의 구조를 따라가며 [Some T] 또는 [None]을 반환한다. 부분항의 타입을
-- 알아보려고 재귀 호출할 때마다 반환값을 패턴 매칭해 [None]이 아닌지 확인한다. [app]의 경우에는
-- 함수의 화살표 타입을 패턴 매칭해 왼쪽과 오른쪽 타입을 꺼낸다. 함수의 타입이 어떤 [T11], [T12]에
-- 대해서도 [T11->T12] 꼴이 아니면 검사에 실패한다.
-- 
-- Module FirstTry.
-- Import STLCTypes.
-- 
-- Fixpoint type_check (Gamma : context) (t : tm) : option ty :=
--   match t with
--   | tm_var x =>
--       Gamma x
--   | <{\x:T2, t1}> =>
--       match type_check (x |-> T2 ; Gamma) t1 with
--       | Some T1 => Some <{{ T2->T1 }}>
--       | _ => None
--       end
--   | <{t1 t2}> =>
--       match type_check Gamma t1, type_check Gamma t2 with
--       | Some <{{ T11->T12 }}>, Some T2 =>
--           if eqb_ty T11 T2 then Some T12 else None
--       | _,_ => None
--       end
--   | <{true}> =>
--       Some <{{ Bool }}>
--   | <{false}> =>
--       Some <{{ Bool }}>
--   | <{if guard then t else f}> =>
--       match type_check Gamma guard with
--       | Some <{{ Bool }}> =>
--           match type_check Gamma t, type_check Gamma f with
--           | Some T1, Some T2 =>
--               if eqb_ty T1 T2 then Some T1 else None
--           | _,_ => None
--           end
--       | _ => None
--       end
--   end.
-- 
-- End FirstTry.
-- 
-- (* ################################################################# *)
-- (** * Digression: Improving the Notation *)
-- * 잠깐: 표기 간소화하기
-- 
-- (** Before we consider the properties of this algorithm, let's write
--     it out again in a cleaner way, using "monadic" notations in the
--     style of Haskell to streamline the plumbing of options.  First, we
--     define a notation for composing two potentially failing (i.e.,
--     option-returning) computations: *)
-- 알고리즘의 성질을 살펴보기 전에 Haskell 스타일의 모나드 표기로 다시 작성해 보자. 옵션 결과를
-- 다음 계산으로 전달하는 코드가 간결해진다. 먼저 실패할 수 있는 두 계산, 즉 옵션을 반환하는 두
-- 계산을 합성하는 표기를 정의한다.
-- 
-- Notation " x <- e1 ;; e2" := (match e1 with
--                               | Some x => e2
--                               | None => None
--                               end)
--          (right associativity, at level 60).
-- 
-- (** Second, we define [return] and [fail] as synonyms for [Some] and
--     [None]: *)
-- 다음으로 [return]과 [fail]을 각각 [Some]과 [None]의 다른 이름으로 정의한다.
-- 
-- Notation " 'return' e "
--   := (Some e) (at level 60).
-- 
-- Notation " 'fail' "
--   := None.
-- 
-- Module STLCChecker.
-- Import STLCTypes.
-- 
-- (** Now we can write the same type-checking function in a more
--     imperative-looking style using these notations. *)
-- 이제 이 표기들을 사용하면 같은 타입 검사 함수를 명령형 코드에 가까운 형태로 쓸 수 있다.
-- 
-- Fixpoint type_check (Gamma : context) (t : tm) : option ty :=
--   match t with
--   | tm_var x =>
--       match Gamma x with
--       | Some T => return T
--       | None   => fail
--       end
--   | <{\x:T2, t1}> =>
--       T1 <- type_check (x |-> T2 ; Gamma) t1 ;;
--       return <{{ T2->T1 }}>
--   | <{t1 t2}> =>
--       T1 <- type_check Gamma t1 ;;
--       T2 <- type_check Gamma t2 ;;
--       match T1 with
--       | <{{ T11->T12 }}> =>
--           if eqb_ty T11 T2 then return T12 else fail
--       | _ => fail
--       end
--   | <{ true }> =>
--       return <{{ Bool }}>
--   | <{ false }> =>
--       return <{{ Bool }}>
--   | <{ if guard then t1 else t2 }> =>
--       Tguard <- type_check Gamma guard ;;
--       T1 <- type_check Gamma t1 ;;
--       T2 <- type_check Gamma t2 ;;
--       match Tguard with
--       | <{{ Bool }}> =>
--           if eqb_ty T1 T2 then return T1 else fail
--       | _ => fail
--       end
--   end.
-- 
-- (* ################################################################# *)
-- (** * Properties *)
-- * 성질
-- 
-- (** To verify that the typechecking algorithm is correct, we show that
--     it is _sound_ and _complete_ for the original [has_type]
--     relation -- that is, [type_check] and [has_type] define the same
--     partial function. *)
-- 타입 검사 알고리즘의 정확성을 검증하려면 원래 [has_type] 관계에 대한 _건전성_과 _완전성_을
-- 보인다. 즉 [type_check]와 [has_type]가 같은 부분 함수를 정의함을 보이는 것이다.
-- 
-- Theorem type_checking_sound : forall Gamma t T,
--   type_check Gamma t = Some T -> has_type Gamma t T.
-- Proof with eauto.
--   intros Gamma t. generalize dependent Gamma.
--   induction t; intros Gamma T Htc; inversion Htc.
--   - (* var *) rename s into x. destruct (Gamma x) eqn:H.
-- 변수(var)
--     rename t into T'. inversion H0. subst. eauto. solve_by_invert.
--   - (* app *)
-- 함수 적용(app)
--     remember (type_check Gamma t1) as TO1.
--     destruct TO1 as [T1|]; try solve_by_invert;
--     destruct T1 as [|T11 T12]; try solve_by_invert;
--     remember (type_check Gamma t2) as TO2;
--     destruct TO2 as [T2|]; try solve_by_invert.
--     destruct (eqb_ty T11 T2) eqn: Heqb.
--     apply eqb_ty__eq in Heqb.
--     inversion H0; subst...
--     inversion H0.
--   - (* abs *)
-- 추상화(abs)
--     rename s into x, t into T1.
--     remember (x |-> T1 ; Gamma) as G'.
--     remember (type_check G' t0) as TO2.
--     destruct TO2; try solve_by_invert.
--     inversion H0; subst...
--   - (* tru *) eauto.
-- 참(tru)
--   - (* fls *) eauto.
-- 거짓(fls)
--   - (* test *)
-- 조건식(test)
--     remember (type_check Gamma t1) as TOc.
--     remember (type_check Gamma t2) as TO1.
--     remember (type_check Gamma t3) as TO2.
--     destruct TOc as [Tc|]; try solve_by_invert.
--     destruct Tc; try solve_by_invert;
--     destruct TO1 as [T1|]; try solve_by_invert;
--     destruct TO2 as [T2|]; try solve_by_invert.
--     destruct (eqb_ty T1 T2) eqn:Heqb;
--     try solve_by_invert.
--     apply eqb_ty__eq in Heqb.
--     inversion H0. subst. subst...
-- Qed.
-- 
-- Theorem type_checking_complete : forall Gamma t T,
--   has_type Gamma t T -> type_check Gamma t = Some T.
-- Proof with auto.
--   intros Gamma t T Hty.
--   induction Hty; simpl.
--   - (* T_Var *) destruct (Gamma _) eqn:H0; assumption.
--   - (* T_Abs *) rewrite IHHty...
--   - (* T_App *)
--     rewrite IHHty1. rewrite IHHty2.
--     rewrite (eqb_ty_refl T2)...
--   - (* T_True *) eauto.
--   - (* T_False *) eauto.
--   - (* T_If *) rewrite IHHty1. rewrite IHHty2.
--     rewrite IHHty3. rewrite (eqb_ty_refl T1)...
-- Qed.
-- 
-- End STLCChecker.
-- 
-- (* ################################################################# *)
-- (** * Exercises *)
-- * 연습문제
-- 
-- (** In this exercise we'll extend the typechecker to deal with the
--     extended features discussed in chapter [MoreStlc].  Your job
--     is to fill in the omitted cases in the following. *)
-- 이 연습문제에서는 [MoreStlc] 장에서 추가한 기능을 타입 검사기가 처리하도록 확장한다. 아래에서
-- 생략한 경우를 채워라.
-- 
-- Module TypecheckerExtensions.
-- Import MoreStlc.
-- Import STLCExtended.
-- 
-- Fixpoint eqb_ty (T1 T2 : ty) : bool :=
--   match T1,T2 with
--   | <{{Nat}}>, <{{Nat}}> =>
--       true
--   | <{{Unit}}>, <{{Unit}}> =>
--       true
--   | <{{T11 -> T12}}>, <{{T21 -> T22}}> =>
--       andb (eqb_ty T11 T21) (eqb_ty T12 T22)
--   | <{{T11 * T12}}>, <{{T21 * T22}}> =>
--       andb (eqb_ty T11 T21) (eqb_ty T12 T22)
--   | <{{T11 + T12}}>, <{{T21 + T22}}> =>
--       andb (eqb_ty T11 T21) (eqb_ty T12 T22)
--   | <{{List T11}}>, <{{List T21}}> =>
--       eqb_ty T11 T21
--   | _,_ =>
--       false
--   end.
-- 
-- Lemma eqb_ty_refl : forall T,
--   eqb_ty T T = true.
-- Proof.
--   intros T.
--   induction T; simpl; auto;
--     rewrite IHT1; rewrite IHT2; reflexivity.  Qed.
-- 
-- Lemma eqb_ty__eq : forall T1 T2,
--   eqb_ty T1 T2 = true -> T1 = T2.
-- Proof.
--   intros T1.
--   induction T1; intros T2 Hbeq; destruct T2; inversion Hbeq;
--     try reflexivity;
--     try (rewrite andb_true_iff in H0; inversion H0 as [Hbeq1 Hbeq2];
--          apply IHT1_1 in Hbeq1; apply IHT1_2 in Hbeq2; subst; auto);
--     try (apply IHT1 in Hbeq; subst; auto).
--  Qed.
-- 
-- (** **** Exercise: 4 stars, standard (type_check_defn) *)
-- **** 연습문제: 별 4개, 표준 (type_check_defn)
-- Fixpoint type_check (Gamma : context) (t : tm) : option ty :=
--   match t with
--   | tm_var x =>
--       match Gamma x with
--       | Some T => return T
--       | None   => fail
--       end
--   | <{ \ x1 : T1, t2 }> =>
--       T2 <- type_check (x1 |-> T1 ; Gamma) t2 ;;
--       return <{{T1 -> T2}}>
--   | <{ t1 t2 }> =>
--       T1 <- type_check Gamma t1 ;;
--       T2 <- type_check Gamma t2 ;;
--       match T1 with
--       | <{{T11 -> T12}}> =>
--           if eqb_ty T11 T2 then return T12 else fail
--       | _ => fail
--       end
--   | tm_const _ =>
--       return <{{Nat}}>
--   | <{ succ t1 }> =>
--       T1 <- type_check Gamma t1 ;;
--       match T1 with
--       | <{{Nat}}> => return <{{Nat}}>
--       | _ => fail
--       end
--   | <{ pred t1 }> =>
--       T1 <- type_check Gamma t1 ;;
--       match T1 with
--       | <{{Nat}}> => return <{{Nat}}>
--       | _ => fail
--       end
--   | <{ t1 * t2 }> =>
--       T1 <- type_check Gamma t1 ;;
--       T2 <- type_check Gamma t2 ;;
--       match T1, T2 with
--       | <{{Nat}}>, <{{Nat}}> => return <{{Nat}}>
--       | _,_        => fail
--       end
--   | <{ if0 guard then t else f }> =>
--       Tguard <- type_check Gamma guard ;;
--       T1 <- type_check Gamma t ;;
--       T2 <- type_check Gamma f ;;
--       match Tguard with
--       | <{{Nat}}> => if eqb_ty T1 T2 then return T1 else fail
--       | _ => fail
--       end
-- 
--   (* Complete the following cases. *)
-- 다음 경우의 정의를 완성해 보자.
-- 
--   (* sums *)
-- 합 타입
--   (* FILL IN HERE *)
--   (* lists (the [tm_lcase] is given for free) *)
-- 리스트([tm_lcase]인 경우는 이미 작성되어 있다)
--   (* FILL IN HERE *)
--   | <{ case t0 of | nil => t1 | x21 :: x22 => t2 }> =>
--       T0 <- type_check Gamma t0 ;;
--       match T0 with
--       | <{{List T}}> =>
--           T1 <- type_check Gamma t1 ;;
--           T2 <- type_check (x21 |-> T ; x22 |-> <{{List T}}> ; Gamma) t2 ;;
--           if eqb_ty T1 T2 then return T1 else fail
--       | _ => fail
--       end
--   (* unit *)
-- 단위 타입
--   (* FILL IN HERE *)
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
--   | _ => None  (* ... and delete this line when you complete the exercise. *)
-- 연습문제를 끝내면 이 줄도 지워라.
--   end.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_type_check_defn : option (nat*string) := None.
-- (** [] *)
-- 
-- (** Just for fun, we'll do the soundness proof with just a bit more
--     automation than above, using these "mega-tactics": *)
-- 이번에는 아래의 큰 전술 조합으로 앞에서보다 자동화를 조금 더 활용해 건전성을 증명해 보자.
-- 
-- Ltac invert_typecheck Gamma t T :=
--   remember (type_check Gamma t) as TO;
--   destruct TO as [T|];
--   try solve_by_invert; try (inversion H0; eauto); try (subst; eauto).
-- 
-- Ltac analyze T T1 T2 :=
--   destruct T as [T1 T2| |T1 T2|T1| |T1 T2]; try solve_by_invert.
-- 
-- Ltac fully_invert_typecheck Gamma t T T1 T2 :=
--   let TX := fresh T in
--   remember (type_check Gamma t) as TO;
--   destruct TO as [TX|]; try solve_by_invert;
--   destruct TX as [T1 T2| |T1 T2|T1| |T1 T2];
--   try solve_by_invert; try (inversion H0; eauto); try (subst; eauto).
-- 
-- Ltac case_equality S T :=
--   destruct (eqb_ty S T) eqn: Heqb;
--   inversion H0; apply eqb_ty__eq in Heqb; subst; subst; eauto.
-- 
-- (** **** Exercise: 2 stars, standard (ext_type_checking_sound) *)
-- **** 연습문제: 별 2개, 표준 (ext_type_checking_sound)
-- Theorem type_checking_sound : forall Gamma t T,
--   type_check Gamma t = Some T ->
--   has_type Gamma t T.
-- Proof with eauto.
--   intros Gamma t. generalize dependent Gamma.
--   induction t; intros Gamma T Htc; inversion Htc.
--   - (* var *) rename s into x. destruct (Gamma x) eqn:H.
-- 변수(var)
--     rename t into T'. inversion H0. subst. eauto. solve_by_invert.
--   - (* app *)
-- 함수 적용(app)
--     invert_typecheck Gamma t1 T1.
--     invert_typecheck Gamma t2 T2.
--     analyze T1 T11 T12.
--     case_equality T11 T2.
--   - (* abs *)
-- 추상화(abs)
--     rename s into x, t into T1.
--     remember (x |-> T1 ; Gamma) as Gamma'.
--     invert_typecheck Gamma' t0 T0.
--   - (* const *) eauto.
-- 상수(const)
--   - (* scc *)
-- 후속자(scc)
--     rename t into t1.
--     fully_invert_typecheck Gamma t1 T1 T11 T12.
--   - (* prd *)
-- 선행자(prd)
--     rename t into t1.
--     fully_invert_typecheck Gamma t1 T1 T11 T12.
--   - (* mlt *)
-- 곱셈(mlt)
--     invert_typecheck Gamma t1 T1.
--     invert_typecheck Gamma t2 T2.
--     analyze T1 T11 T12; analyze T2 T21 T22.
--     inversion H0. subst. eauto.
--   - (* test0 *)
--     invert_typecheck Gamma t1 T1.
--     invert_typecheck Gamma t2 T2.
--     invert_typecheck Gamma t3 T3.
--     destruct T1; try solve_by_invert.
--     case_equality T2 T3.
--   (* Complete the following cases. *)
-- 다음 경우의 정의를 완성해 보자.
--   (* sums *)
-- 합 타입
--   (* FILL IN HERE *)
--   (* lists (the [tm_lcase] is given for free) *)
-- 리스트([tm_lcase]인 경우는 이미 작성되어 있다)
--   (* FILL IN HERE *)
--   - (* tlcase *)
-- 리스트 분기(tlcase)
--     rename s into x31, s0 into x32.
--     fully_invert_typecheck Gamma t1 T1 T11 T12.
--     invert_typecheck Gamma t2 T2.
--     remember (x31 |-> T11 ; x32 |-> <{{List T11}}> ; Gamma) as Gamma'2.
--     invert_typecheck Gamma'2 t3 T3.
--     case_equality T2 T3.
--   (* unit *)
-- 단위 타입
--   (* FILL IN HERE *)
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (ext_type_checking_complete) *)
-- **** 연습문제: 별 2개, 표준 (ext_type_checking_complete)
-- Theorem type_checking_complete : forall Gamma t T,
--   has_type Gamma t T ->
--   type_check Gamma t = Some T.
-- Proof.
--   intros Gamma t T Hty.
--   induction Hty; simpl;
--     try (rewrite IHHty);
--     try (rewrite IHHty1);
--     try (rewrite IHHty2);
--     try (rewrite IHHty3);
--     try (rewrite (eqb_ty_refl T0));
--     try (rewrite (eqb_ty_refl T1));
--     try (rewrite (eqb_ty_refl T2));
--     try (rewrite (eqb_ty_refl T3));
--     eauto.
--     - destruct (Gamma _); [assumption| solve_by_invert].
--   (* The above proof script suffices for the reference solution. *)
-- 위 증명 스크립트로 참조 풀이의 증명이 끝난다.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End TypecheckerExtensions.
-- 
-- (** Above, we showed how to write a typechecking function and prove it
--     sound and complete for the typing relation.  Do the same for the
--     operational semantics -- i.e., write a _function_ [stepf] of type
--     [tm -> option tm] and prove that it is sound and complete with
--     respect to [step] from chapter [MoreStlc]. *)
-- 앞에서는 타입 검사 함수를 작성하고 타입 부여 관계에 대한 건전성과 완전성을 증명했다. 이제 연산
-- 의미론에도 같은 일을 해 보라. 타입이 [tm -> option tm]인 _함수_ [stepf]를 작성하고, [MoreStlc]
-- 장의 [step] 관계에 대해 건전하고 완전함을 증명하라.
-- 
-- Module StepFunction.
-- Import MoreStlc.
-- Import STLCExtended.
-- 
-- (** **** Exercise: 2 stars, standard, optional (valuef_defn) *)
-- **** 연습문제: 별 2개, 표준, 선택 (valuef_defn)
-- (* We must first also redefine [value] as a function. *)
-- 먼저 [value]도 함수로 다시 정의해야 한다.
-- Fixpoint valuef (t : tm) : bool :=
--   match t with
--   | tm_var _ => false
--   | <{ \ x : T, _ }> => true
--   | <{ _ _ }> => false
--   | tm_const _ => true
--   | <{ succ _ }> | <{ pred _ }> | <{ _ * _ }> | <{ if0 _ then _ else _ }> => false
--   (* Complete the following cases *)
-- 다음 경우들을 완성하라.
--   (* sums *)
-- 합 타입
--   (* FILL IN HERE *)
--   | _ => false  (* ... and delete this line when you complete the exercise. *)
-- 연습문제를 끝내면 이 줄도 지워라.
--   end.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_valuef_defn : option (nat*string) := None.
-- (** [] *)
-- 
-- (* A little helper to concisely check some boolean properties
--    (in this case, that some term is a value, with [valuef]). *)
-- 불리언으로 나타낸 조건을 간결하게 검사하는 작은 보조 함수다. 여기서는 [valuef]로 주어진 항이
-- 값인지 확인한다.
-- Definition assert (b : bool) (a : option tm) : option tm :=
--   if b then a else None.
-- 
-- (** **** Exercise: 3 stars, standard, optional (stepf_defn) *)
-- **** 연습문제: 별 3개, 표준, 선택 (stepf_defn)
-- (* Operational semantics as a Rocq function. *)
-- 연산 의미론을 Rocq 함수로 표현한다.
-- Fixpoint stepf (t : tm) : option tm :=
--   match t with
--   (* pure STLC *)
-- 순수 STLC
--   | tm_var x => None (* We only define step for closed terms *)
-- 닫힌 항에 대해서만 평가 단계를 정의한다.
--   | <{ \x1:T1, t2 }> => None (* Abstraction is a value *)
-- 추상화는 값이다.
--   | <{ t1 t2 }> =>
--     match stepf t1, stepf t2, t1 with
--     | Some t1', _, _ => Some <{ t1' t2 }>
--     (* otherwise [t1] is a normal form *)
-- 그렇지 않으면 [t1]은 정규형이다.
--     | None, Some t2', _ => assert (valuef t1) (Some <{ t1 t2' }>)
--     (* otherwise [t1], [t2] are normal forms *)
-- 그렇지 않으면 [t1]과 [t2]는 정규형이다.
--     | None, None, <{ \x:T, t11 }> =>
--       assert (valuef t2) (Some <{ [x:=t2]t11 }>)
--     | _, _, _ => None
--     end
--   (* numbers *)
-- 수
--   | tm_const _ => None (* number value *)
-- 수 값
--   | <{ succ t1 }> =>
--     match stepf t1, t1 with
--     | Some t1', _ => Some <{ succ t1' }>
--     (* otherwise [t1] is a normal form *)
-- 그렇지 않으면 [t1]은 정규형이다.
--     | None, tm_const n => Some (tm_const (S n))
--     | None, _ => None
--     end
--   | <{ pred t1 }> =>
--     match stepf t1, t1 with
--     | Some t1', _ => Some <{ pred t1' }>
--     (* otherwise [t1] is a normal form *)
-- 그렇지 않으면 [t1]은 정규형이다.
--     | None, tm_const n => Some (tm_const (n - 1))
--     | _, _ => None
--     end
--   | <{ t1 * t2 }>  =>
--     match stepf t1, stepf t2, t1, t2 with
--     | Some t1', _, _, _ => Some <{ t1' * t2 }>
--     (* otherwise [t1] is a normal form *)
-- 그렇지 않으면 [t1]은 정규형이다.
--     | None, Some t2', _, _ =>
--       assert (valuef t1) (Some <{ t1 * t2' }>)
--     | None, None, tm_const n1, tm_const n2 => Some (tm_const (mult n1 n2))
--     | _, _, _, _ => None
--     end
--   | <{ if0 guard then t else f }> =>
--     match stepf guard, guard with
--     | Some guard', _ => Some <{ if0 guard' then t else f }>
--     (* otherwise [guard] is a normal form *)
-- 그렇지 않으면 [guard]는 정규형이다.
--     | None, tm_const 0 => Some t
--     | None, tm_const (S _) => Some f
--     | _, _ => None
--     end
--   (* Complete the following cases. *)
-- 다음 경우의 정의를 완성해 보자.
--   (* sums *)
-- 합 타입
--   (* FILL IN HERE *)
--   (* lists (the [tm_lcase] is given for free) *)
-- 리스트([tm_lcase]인 경우는 이미 작성되어 있다)
--   (* FILL IN HERE *)
--   | <{ case t0 of | nil => t1 | x21 :: x22 => t2 }> =>
--     match stepf t0, t0 with
--     | Some t0', _ => Some <{ case t0' of | nil => t1 | x21 :: x22 => t2 }>
--     (* otherwise [t0] is a normal form *)
-- 그렇지 않으면 [t0]은 정규형이다.
--     | None, <{ nil T }> => Some t1
--     | None, <{ vh :: vt }> =>
--       assert (valuef vh) (assert (valuef vt)
--         (Some <{ [x22:=vt]([x21:=vh]t2) }> ))
--     | None, _ => None
--     end
--   (* unit *)
-- 단위 타입
--   (* FILL IN HERE *)
--   (* pairs *)
-- 쌍
--   (* FILL IN HERE *)
--   (* let *)
-- let 바인딩
--   (* FILL IN HERE *)
--   (* fix *)
-- 고정점 연산자 fix
--   (* FILL IN HERE *)
--    | _ => None  (* ... and delete this line when you complete the exercise. *)
-- 연습문제를 끝내면 이 줄도 지워라.
--   end.
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_stepf_defn : option (nat*string) := None.
-- (** [] *)
-- 
-- (* To prove that [stepf] is equivalent to [step], we start with
--    a couple of intermediate lemmas. *)
-- [stepf]가 [step]과 동치임을 보이기 위해 먼저 보조정리 두 개를 증명한다.
-- 
-- (* We show that [valuef] is sound and complete with respect to [value]. *)
-- [valuef]가 [value]에 대해 건전하고 완전함을 보인다.
-- 
-- (** **** Exercise: 2 stars, standard, optional (sound_valuef) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sound_valuef)
-- (* [valuef] is sound with respect to [value] *)
-- [valuef]는 [value]에 대해 건전하다.
-- Lemma sound_valuef : forall t,
--     valuef t = true -> value t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (complete_valuef) *)
-- **** 연습문제: 별 2개, 표준, 선택 (complete_valuef)
-- (* [valuef] is complete with respect to [value].
--    This proof by induction is quite easily done by simplification. *)
-- [valuef]는 [value]에 대해 완전하다. 귀납법을 적용한 뒤 단순화하면 쉽게 증명할 수 있다.
-- Lemma complete_valuef : forall t,
--     value t -> valuef t = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* Soundness of [stepf]:
-- [stepf]의 건전성
-- 
--    Theorem sound_stepf : forall t t',
--        stepf t = Some t'  ->  t --> t'.
-- 
--    By induction on [t]. We automate the handling of each case with
--    the following tactic [auto_stepf]. *)
-- [t]에 대한 귀납법을 쓴다. 각 경우의 처리는 다음 전술 [auto_stepf]로 자동화한다.
-- 
-- Tactic Notation "auto_stepf" ident(H) :=
--   (* Step 1: In every case, the left hand side of the hypothesis
--      [H : stepf t = Some t'] simplifies to some combination of
--      [match u with ... end], [assert u (...)] (for some [u]).
--      The tactic [auto_stepf] then destructs [u] as required.
--      We repeat this step as long as it is possible. *)
-- 1단계. 어느 경우든 가정 [H : stepf t = Some t']의 왼쪽을 단순화하면 어떤 [u]에 대한
-- [match u with ... end]와 [assert u (...)]의 조합이 된다. [auto_stepf]는 필요에 따라 [u]를 경우로
-- 나눈다. 가능한 동안 이 단계를 반복한다.
--   repeat
--     match type of H with
--     | (match ?u with _ => _ end = _) =>
--       let e := fresh "e" in
--       destruct u eqn:e
--     | (assert ?u _ = _) =>
--       (* In this case, [u] is always of the form [valuef t0]
--          for some term [t0]. If [valuef t0 = true], we immediately
--          deduce [value t0] via [sound_valuef]. If [valuef t0 = false],
--          then that equation simplifies to [None = Some t'], which is
--          contradictory and can be eliminated with [discriminate]. *)
-- 여기서 [u]는 항상 어떤 항 [t0]에 대한 [valuef t0] 꼴이다. [valuef t0 = true]면 [sound_valuef]로
-- 곧바로 [value t0]를 얻는다. [valuef t0 = false]면 등식이 [None = Some t']로 단순화되어
-- 모순이므로 [discriminate]로 그 경우를 없앨 수 있다.
--       let e := fresh "e" in
--       destruct u eqn:e;
--       simpl in H; (* [assert true (...)] must be simplified
--                      explicitly. *)
-- [assert true (...)]는 명시적으로 단순화해야 한다.
--       [apply sound_valuef in e | discriminate]
--     end;
--   (* Step 2: We are now left with either [H : None = Some t'] or
--      [Some (...) = Some t'], and the rest of the proof is a
--      straightforward combination of the induction hypotheses. *)
-- 2단계. 이제 [H : None = Some t'] 또는 [Some (...) = Some t']가 남는다. 여기서부터는 귀납 가정을
-- 조합하면 증명이 끝난다.
--   (discriminate + (inversion H; subst; auto)).
-- 
-- (** **** Exercise: 2 stars, standard, optional (sound_stepf) *)
-- **** 연습문제: 별 2개, 표준, 선택 (sound_stepf)
-- (* Soundness of [stepf]. *)
-- [stepf]의 건전성.
-- Theorem sound_stepf : forall t t',
--     stepf t = Some t'  ->  t --> t'.
-- Proof.
--   intros t.
--   induction t; simpl; intros t' H;
--     auto_stepf H.
--  (* The above proof script suffices for the reference solution. *)
-- 위 증명 스크립트로 참조 풀이의 증명이 끝난다.
--  (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (value_stepf_nf) *)
-- **** 연습문제: 별 2개, 표준, 선택 (value_stepf_nf)
-- (* Now for completeness, another lemma will be useful:
--    every value is a normal form for [stepf]. *)
-- 완전성을 보이려면 보조정리 하나가 더 필요하다. 모든 값은 [stepf]의 정규형이다.
-- Lemma value_stepf_nf : forall t,
--     value t -> stepf t = None.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (complete_stepf) *)
-- **** 연습문제: 별 2개, 표준, 선택 (complete_stepf)
-- (* Completeness of [stepf]. *)
-- [stepf]의 완전성.
-- Theorem complete_stepf : forall t t',
--     t --> t'  ->  stepf t = Some t'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End StepFunction.
-- 
-- (** **** Exercise: 5 stars, standard, optional (stlc_impl)
-- **** 연습문제: 별 5개, 표준, 선택 (stlc_impl)
-- 
--     Using the Imp parser described in the [ImpParser] chapter
--     of _Logical Foundations_ as a guide, build a parser for extended
--     STLC programs.  Combine it with the typechecking and stepping
--     functions from the above exercises to yield a complete typechecker
--     and interpreter for this language. *)
-- _Logical Foundations_의 [ImpParser] 장에 나온 Imp 파서를 참고하여 확장 STLC 프로그램을 읽는
-- 파서를 만들어라. 앞선 연습문제에서 작성한 타입 검사 함수 및 한 단계 평가 함수와 결합해 이 언어의
-- 타입 검사기와 인터프리터를 완성하라.
-- 
-- Module StlcImpl.
-- Import StepFunction.
-- 
-- (* FILL IN HERE *)
-- End StlcImpl.
-- (** [] *)
-- 
-- (* 2026-08-24 09:57 *)
