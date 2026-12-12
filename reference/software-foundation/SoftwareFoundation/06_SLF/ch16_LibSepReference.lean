import SoftwareFoundation.«06_SLF».ch17_LibSepFmap
import SoftwareFoundation.«06_SLF».ch18_LibSepVar

namespace SLF.LibSepReference

/-
(** * LibSepReference: Appendix - The Full Construction *)

* LibSepReference: 부록 — 전체 구성

(** This file provides an end-to-end construction of a weakest-precondition
    style characteristic formula generator (the function named [wpgen] in
    chapter [WPgen]), for a core programming language with programs assumed
    to be in A-normal form, including support for records with up to 3 fields. *)

이 파일에서는 핵심 프로그래밍 언어를 위한 최약 사전 조건 방식의 특성 공식 생성기를 처음부터
끝까지 구성한다. [WPgen]의 함수 [wpgen]이 이 생성기다. 프로그램은 A-정규형이라고 가정하며,
필드가 최대 3개인 레코드도 지원한다.

Set Implicit Arguments.
From SLF Require Export LibCore.
From SLF Require Export LibSepTLCbuffer LibSepVar LibSepFmap.
From SLF Require LibSepSimpl.
Module Fmap := LibSepFmap. (* Short name for Fmap module. *)

Fmap 모듈의 짧은 이름이다.

(* ################################################################# *)
(** * Imports *)

* 가져오는 모듈

(* ================================================================= *)
(** ** Extensionality Axioms *)

** 외연성 공리

(** These standard extensionality axioms may also be found in
    the [LibAxiom.v] file associated with the TLC library. *)

이 표준 외연성 공리들은 TLC 라이브러리의 [LibAxiom.v] 파일에도 있다.

Axiom functional_extensionality : forall A B (f g:A->B),
  (forall x, f x = g x) ->
  f = g.

Axiom propositional_extensionality : forall (P Q:Prop),
  (P <-> Q) ->
  P = Q.

(* ================================================================= *)
(** ** Variables *)

** 변수

(** The file [LibSepVar.v], whoses definitions are imported in the header to
    the present file, defines the type [var] as an alias for [string].
    It also provides the boolean function [var_eq x y] to compare two variables,
    and the tactic [case_var] to perform case analysis on expressions of the
    form [if var_eq x y then .. else ..] that appear in the goal. *)

파일 첫머리에서 가져온 [LibSepVar.v]는 [var]를 [string]의 별칭으로 정의한다. 불리언 함수
[var_eq x y]로 두 변수를 비교할 수 있고, 전술 [case_var]로 목표에 나타난
[if var_eq x y then .. else ..] 꼴의 식을 경우별로 나눌 수 있다.

(* ================================================================= *)
(** ** Finite Maps *)

** 유한 맵

(** The file [LibSepFmap.v], which is bound by the short name [Fmap] in the
    header, provides a formalization of finite maps. These maps are used to
    represent heaps in the semantics. The library provides a tactic called
    [fmap_disjoint] to automate disjointness proofs, and a tactic called
    [fmap_eq] for proving equalities between heaps modulo associativity and
    commutativity. Without these two tactics, proofs involving finite maps
    would be much more tedious and fragile. *)

파일 첫머리에서 [Fmap]이라는 짧은 이름을 붙인 [LibSepFmap.v]는 유한 맵을 형식화한다.
의미론에서는 이 맵으로 힙을 표현한다. [fmap_disjoint]는 힙의 서로소성 증명을 자동화하고,
[fmap_eq]는 결합법칙과 교환법칙을 이용해 힙이 같음을 증명한다. 두 전술이 없다면 유한 맵에 관한
증명은 훨씬 번거로워지고 작은 변경에도 쉽게 깨진다.

(* ################################################################# *)
(** * Source Language *)

* 대상 언어

(* ================================================================= *)
(** ** Syntax *)

** 구문

(** The grammar of primitive operations includes a number of operations. *)

기본 연산의 문법에는 다음 연산들이 들어간다.


-/

open SLF.LibSepFmap SLF.LibSepVar

abbrev Loc := Nat

inductive Prim where
  | ref | get | set | free | neg | opp | eq | add | neq | sub | mul | div | mod | rand | le | lt | ge | gt | ptrAdd

mutual
  inductive Val where
    | unit
    | bool (b : Bool)
    | int (n : Int)
    | loc (p : Loc)
    | prim (op : Prim)
    | fixpoint (f x : Var) (body : Trm)
    | fn (x : Var) (body : Trm)
    | uninit
    | error

  inductive Trm where
    | val (v : Val)
    | var (x : Var)
    | fixpoint (f x : Var) (body : Trm)
    | app (t u : Trm)
    | letIn (x : Var) (t u : Trm)
    | ite (c t u : Trm)
    | fn (x : Var) (body : Trm)
    | seq (t u : Trm)
end

abbrev Heap := Fmap Loc Val
abbrev Hprop := Heap → Prop
abbrev Post := Val → Hprop

def subst (x : Var) (v : Val) : Trm → Trm
  | .val w => .val w
  | .var y => if y = x then .val v else .var y
  | .fixpoint f y body =>
    .fixpoint f y (if f = x ∨ y = x then body else subst x v body)
  | .app t u => .app (subst x v t) (subst x v u)
  | .letIn y t u => .letIn y (subst x v t) (if y = x then u else subst x v u)
  | .ite c t u => .ite (subst x v c) (subst x v t) (subst x v u)
  | .fn y body => .fn y (if y = x then body else subst x v body)
  | .seq t u => .seq (subst x v t) (subst x v u)

/-
Inductive prim : Type :=
  | val_ref : prim
  | val_get : prim
  | val_set : prim
  | val_free : prim
  | val_neg : prim
  | val_opp : prim
  | val_eq : prim
  | val_add : prim
  | val_neq : prim
  | val_sub : prim
  | val_mul : prim
  | val_div : prim
  | val_mod : prim
  | val_rand : prim
  | val_le : prim
  | val_lt : prim
  | val_ge : prim
  | val_gt : prim
  | val_ptr_add : prim.

(** Locations are defined as natural numbers. *)

메모리 위치는 자연수로 정의한다.

Definition loc : Type := nat.

(** The null location corresponds to address zero. *)

널 위치는 주소 0에 해당한다.

Definition null : loc := 0%nat.

(** The grammar of closed values includes includes basic values such as [int]
    and [bool], but also locations, closures. It also includes two special
    values, [val_uninit] used in the formalization of arrays, and [val_error]
    used for stating semantics featuring error-propagation. *)

닫힌 값에는 [int], [bool] 같은 기초 타입의 값뿐 아니라 위치와 클로저도 있다. 특수한 값으로는
배열을 형식화할 때 쓰는 [val_uninit]과 오류 전파를 포함한 의미론을 기술할 때 쓰는 [val_error]가
있다.

Inductive val : Type :=
  | val_unit : val
  | val_bool : bool -> val
  | val_int : int -> val
  | val_loc : loc -> val
  | val_prim : prim -> val
  | val_fun : var -> trm -> val
  | val_fix : var -> var -> trm -> val
  | val_uninit : val
  | val_error : val

(** The grammar of terms includes values, variables, functions, applications,
    sequence, let-bindings, and conditions. Sequences are redundant with
    let-bindings, but are useful in practice to avoid binding dummy names,
    and serve on numerous occasion as a warm-up before proving results on
    let-bindings. *)

항의 문법은 값, 변수, 함수, 함수 적용, 순차 실행, let 바인딩, 조건식을 포함한다. 순차 실행은 let
바인딩만으로도 표현할 수 있지만, 쓰지 않을 이름을 굳이 붙이지 않아도 되어 편리하다. let 바인딩의
성질을 증명하기에 앞서 더 간단한 순차 실행부터 살펴보는 경우도 많다.

with trm : Type :=
  | trm_val : val -> trm
  | trm_var : var -> trm
  | trm_fun : var -> trm -> trm
  | trm_fix : var -> var -> trm -> trm
  | trm_app : trm -> trm -> trm
  | trm_seq : trm -> trm -> trm
  | trm_let : var -> trm -> trm -> trm
  | trm_if : trm -> trm -> trm -> trm.

(** A state, a.k.a. [heap], consists of a finite map from location to values.
    Records and arrays are represented as sets of consecutive cells, preceeded
    by a header field describing the length of the block. *)

상태, 즉 [heap]은 위치를 값에 대응시키는 유한 맵이다. 레코드와 배열은 연속된 셀로 표현하며, 블록
길이를 기록하는 헤더 필드가 그 앞에 온다.

Definition heap : Type := fmap loc val.

(* ================================================================= *)
(** ** Rocq Tweaks *)

** Rocq 설정

(** [h1 \u h2] is a notation for union of two heaps. *)

[h1 \u h2]는 두 힙의 합집합을 나타낸다.

Notation "h1 \u h2" := (Fmap.union h1 h2)
  (at level 37, right associativity).

(** Implicit types associated with meta-variables. *)

메타변수의 암묵적 타입을 지정한다.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types p : loc.
Implicit Types n : int.
Implicit Types v w r vf vx : val.
Implicit Types t : trm.
Implicit Types h s : heap.

(** The types of values and terms are inhabited. *)

값 타입과 항 타입에는 각각 적어도 하나의 원소가 있다.

Global Instance Inhab_val : Inhab val.
Proof using. apply (Inhab_of_val val_unit). Qed.

Global Instance Inhab_trm : Inhab trm.
Proof using. apply (Inhab_of_val (trm_val val_unit)). Qed.

(** Coercions to improve conciseness in the statment of evaluation rules. *)

평가 규칙을 간결하게 쓰기 위한 암묵적 형 변환이다.

Coercion val_bool : bool >-> val.
Coercion val_int : Z >-> val.
Coercion val_loc : loc >-> val.
Coercion val_prim : prim >-> val.

Coercion trm_val : val >-> trm.
Coercion trm_var : var >-> trm.
Coercion trm_app : trm >-> Funclass.

(* ================================================================= *)
(** ** Values and Substitutions *)

** 값과 치환

(** The predicate [trm_is_val t] asserts that [t] is a value. *)

술어 [trm_is_val t]는 [t]가 값이라는 뜻이다.

Definition trm_is_val (t:trm) : Prop :=
  match t with trm_val v => True | _ => False end.

(** The standard capture-avoiding substitution, written [subst x v t]. *)

표준적인 포획 회피 치환을 [subst x v t]로 적는다.

Fixpoint subst (y:var) (v':val) (t:trm) : trm :=
  let aux t := subst y v' t in
  let if_y_eq x t1 t2 := if var_eq x y then t1 else t2 in
  match t with
  | trm_val v => trm_val v
  | trm_var x => if_y_eq x (trm_val v') t
  | trm_fun x t1 => trm_fun x (if_y_eq x t1 (aux t1))
  | trm_fix f x t1 => trm_fix f x (if_y_eq f t1 (if_y_eq x t1 (aux t1)))
  | trm_app t1 t2 => trm_app (aux t1) (aux t2)
  | trm_seq t1 t2 => trm_seq  (aux t1) (aux t2)
  | trm_let x t1 t2 => trm_let x (aux t1) (if_y_eq x t2 (aux t2))
  | trm_if t0 t1 t2 => trm_if (aux t0) (aux t1) (aux t2)
  end.

(* ================================================================= *)
(** ** Small-Step Semantics *)

** 작은걸음 의미론

(** The judgment [step s t s' t'] asserts that the configuration [(s,t)]
    can take one reduction step towards the program configuration [(s',t')]. *)

판단 [step s t s' t']는 프로그램 구성 [(s,t)]가 한 단계 축약되어 [(s',t')]가 될 수 있다는
뜻이다.

Inductive step : heap -> trm -> heap -> trm -> Prop :=

  (* Context rules *)

문맥 규칙
  | step_seq_ctx : forall s1 s2 t1 t1' t2,
      step s1 t1 s2 t1' ->
      step s1 (trm_seq t1 t2) s2 (trm_seq t1' t2)
  | step_let_ctx : forall s1 s2 x t1 t1' t2,
      step s1 t1 s2 t1' ->
      step s1 (trm_let x t1 t2) s2 (trm_let x t1' t2)
  | step_app_arg1 : forall s1 s2 t1 t1' t2,
      step s1 t1 s2 t1' ->
      step s1 (trm_app t1 t2) s2 (trm_app t1' t2)
  | step_app_arg2 : forall s1 s2 v1 t2 t2',
      step s1 t2 s2 t2' ->
      step s1 (trm_app v1 t2) s2 (trm_app v1 t2')

  (* Reductions *)

축약
  | step_fun : forall s x t1,
      step s (trm_fun x t1) s (val_fun x t1)
  | step_fix : forall s f x t1,
      step s (trm_fix f x t1) s (val_fix f x t1)
  | step_app_fun : forall s v1 v2 x t1,
      v1 = val_fun x t1 ->
      step s (trm_app v1 v2) s (subst x v2 t1)
  | step_app_fix : forall s v1 v2 f x t1,
      v1 = val_fix f x t1 ->
      step s (trm_app v1 v2) s (subst x v2 (subst f v1 t1))
  | step_if : forall s b t1 t2,
      step s (trm_if (val_bool b) t1 t2) s (if b then t1 else t2)
  | step_seq : forall s t2 v1,
      step s (trm_seq v1 t2) s t2
  | step_let : forall s x t2 v1,
      step s (trm_let x v1 t2) s (subst x v1 t2)

  (* Unary operations *)

단항 연산
  | step_neg : forall s b,
      step s (val_neg (val_bool b)) s (val_bool (neg b))
  | step_opp : forall s n,
      step s (val_opp (val_int n)) s (val_int (- n))
  | step_rand : forall s n n1,
      0 <= n1 < n ->
      step s (val_rand (val_int n)) s (val_int n1)

  (* Binary operations *)

이항 연산
  | step_eq : forall s v1 v2,
      step s (val_eq v1 v2) s (val_bool (isTrue (v1 = v2)))
  | step_neq : forall s v1 v2,
      step s (val_neq v1 v2) s (val_bool (isTrue (v1 <> v2)))
  | step_add : forall s n1 n2,
      step s (val_add (val_int n1) (val_int n2)) s (val_int (n1 + n2))
  | step_sub : forall s n1 n2,
      step s (val_sub (val_int n1) (val_int n2)) s (val_int (n1 - n2))
  | step_mul : forall s n1 n2,
      step s (val_mul (val_int n1) (val_int n2)) s (val_int (n1 * n2))
  | step_div : forall s n1 n2,
      n2 <> 0 ->
      step s (val_div (val_int n1) (val_int n2)) s (Z.quot n1 n2)
  | step_mod : forall s n1 n2,
      n2 <> 0 ->
      step s (val_mod (val_int n1) (val_int n2)) s (Z.rem n1 n2)
  | step_le : forall s n1 n2,
      step s (val_le (val_int n1) (val_int n2)) s (val_bool (isTrue (n1 <= n2)))
  | step_lt : forall s n1 n2,
      step s (val_lt (val_int n1) (val_int n2)) s (val_bool (isTrue (n1 < n2)))
  | step_ge : forall s n1 n2,
      step s (val_ge (val_int n1) (val_int n2)) s (val_bool (isTrue (n1 >= n2)))
  | step_gt : forall s n1 n2,
      step s (val_gt (val_int n1) (val_int n2)) s (val_bool (isTrue (n1 > n2)))
  | step_ptr_add : forall s p1 p2 n,
      (p2:int) = p1 + n ->
      step s (val_ptr_add (val_loc p1) (val_int n)) s (val_loc p2)

  (* Heap operations *)

힙 연산
  | step_ref : forall s v p,
      ~ Fmap.indom s p ->
      step s (val_ref v) (Fmap.update s p v) (val_loc p)
  | step_get : forall s p,
      Fmap.indom s p ->
      step s (val_get (val_loc p)) s (Fmap.read s p)
  | step_set : forall s p v,
      Fmap.indom s p ->
      step s (val_set (val_loc p) v) (Fmap.update s p v) val_unit
  | step_free : forall s p,
      Fmap.indom s p ->
      step s (val_free (val_loc p)) (Fmap.remove s p) val_unit.

(** The judgment [steps s t s' t'] corresponds to the reflexive-transitive
  closure of [step]. Concretely, this judgment asserts that the configuration
  [(s,t)] can reduce in zero, one, or several steps to [(s',t')]. *)

판단 [steps s t s' t']는 [step]의 반사·추이 폐쇄다. 즉 구성 [(s,t)]가 0번 이상의 축약을 거쳐
[(s',t')]가 될 수 있다는 뜻이다.

Inductive steps : heap -> trm -> heap -> trm -> Prop :=
  | steps_refl : forall s t,
      steps s t s t
  | steps_step : forall s1 s2 s3 t1 t2 t3,
      step s1 t1 s2 t2 ->
      steps s2 t2 s3 t3 ->
      steps s1 t1 s3 t3.

Lemma steps_of_step : forall s1 s2 t1 t2,
  step s1 t1 s2 t2 ->
  steps s1 t1 s2 t2.
Proof using. introv M. applys steps_step M. applys steps_refl. Qed.

Lemma steps_trans : forall s1 s2 s3 t1 t2 t3,
  steps s1 t1 s2 t2 ->
  steps s2 t2 s3 t3 ->
  steps s1 t1 s3 t3.
Proof using. introv M1. induction M1; introv M2. { auto. } { constructors*. } Qed.

(** The predicate [reducible s t] asserts that the configuration [(s,t)]
    can take a step. *)

[reducible s t]는 구성 [(s,t)]에서 한 단계 진행할 수 있다는 뜻이다.


-/

abbrev Transition := Heap → Trm → Heap → Trm → Prop

inductive Steps (step : Transition) : Transition where
  | refl (s t) : Steps step s t s t
  | cons : step s t s' t' → Steps step s' t' s'' t'' → Steps step s t s'' t''

def reducible (step : Transition) (s : Heap) (t : Trm) :=
  ∃ s' t', step s t s' t'

def notstuck (step : Transition) (s : Heap) (t : Trm) :=
  (∃ v, t = Trm.val v) ∨ reducible step s t

theorem steps_trans {step : Transition} (h₁ : Steps step s t s' t')
    (h₂ : Steps step s' t' s'' t'') : Steps step s t s'' t'' := by
  induction h₁ with
  | refl => exact h₂
  | cons hs _ ih => exact .cons hs (ih h₂)

/-
Definition reducible (s:heap) (t:trm) : Prop :=
  exists s' t', step s t s' t'.

(** The predicate [notstuck s t] asserts that [t] is a value or is reducible. *)

[notstuck s t]는 [t]가 이미 값이거나 축약할 수 있다는 뜻이다.

Definition notstuck (s:heap) (t:trm) : Prop :=
  trm_is_val t \/ reducible s t.

(* ================================================================= *)
(** ** Omni-Big-Step Semantics of primitive operations *)

** 모든 실행 경로를 다루는 기본 연산의 큰 단계 의미론

(** Evaluation rules for unary operations are captured by the predicate
    [evalunop op v1 P], which asserts that [op v1] evaluates to a value
    [v2] satisfying [P]. *)

단항 연산의 평가 규칙은 [evalunop op v1 P]로 나타낸다. [op v1]을 평가하면 [P]를 만족하는 값 [v2]가
나온다는 뜻이다.


-/

def unary (op : Prim) (v : Val) : Trm := .app (.val (.prim op)) (.val v)

def binary (op : Prim) (a b : Val) : Trm := .app (unary op a) (.val b)

inductive EvalUnop : Prim → Val → (Val → Prop) → Prop where
  | neg (b : Bool) : EvalUnop .neg (.bool b) (· = .bool (!b))
  | opp (n : Int) : EvalUnop .opp (.int n) (· = .int (-n))
  | rand {n : Int} : n > 0 → EvalUnop .rand (.int n) (fun v => ∃ i, v = .int i ∧ 0 ≤ i ∧ i < n)

noncomputable def valEq (v w : Val) : Bool := by classical exact decide (v = w)

inductive EvalBinop : Prim → Val → Val → (Val → Prop) → Prop where
  | eq (v w : Val) : EvalBinop .eq v w (· = .bool (valEq v w))
  | neq (v w : Val) : EvalBinop .neq v w (· = .bool (!(valEq v w)))
  | add (a b : Int) : EvalBinop .add (.int a) (.int b) (· = .int (a + b))
  | sub (a b : Int) : EvalBinop .sub (.int a) (.int b) (· = .int (a - b))
  | mul (a b : Int) : EvalBinop .mul (.int a) (.int b) (· = .int (a * b))
  | div (a b : Int) : b ≠ 0 → EvalBinop .div (.int a) (.int b) (· = .int (Int.tdiv a b))
  | mod (a b : Int) : b ≠ 0 → EvalBinop .mod (.int a) (.int b) (· = .int (Int.tmod a b))
  | le (a b : Int) : EvalBinop .le (.int a) (.int b) (· = .bool (decide (a ≤ b)))
  | lt (a b : Int) : EvalBinop .lt (.int a) (.int b) (· = .bool (decide (a < b)))
  | ge (a b : Int) : EvalBinop .ge (.int a) (.int b) (· = .bool (decide (a ≥ b)))
  | gt (a b : Int) : EvalBinop .gt (.int a) (.int b) (· = .bool (decide (a > b)))
  | ptrAdd (p q : Nat) (n : Int) : (q : Int) = (p : Int) + n →
    EvalBinop .ptrAdd (.loc p) (.int n) (· = .loc q)

def purepost (h : Heap) (P : Val → Prop) : Post := fun v h' => P v ∧ h' = h

def purepostin (h : Heap) (P : Val → Prop) (Q : Post) := ∀ v, P v → Q v h

def trmIsVal (t : Trm) := ∃ v, t = .val v

inductive Eval : Heap → Trm → Post → Prop where
  | val {s v} {Q : Post} : Q v s → Eval s (.val v) Q
  | fn {s x t} {Q : Post} : Q (.fn x t) s → Eval s (.fn x t) Q
  | fixpoint {s f x t} {Q : Post} : Q (.fixpoint f x t) s → Eval s (.fixpoint f x t) Q
  | appLeft {s t u} {Q R : Post} : ¬ trmIsVal t → Eval s t R →
    (∀ v s', R v s' → Eval s' (.app (.val v) u) Q) → Eval s (.app t u) Q
  | appRight {s v u} {Q R : Post} : ¬ trmIsVal u → Eval s u R →
    (∀ w s', R w s' → Eval s' (.app (.val v) (.val w)) Q) →
    Eval s (.app (.val v) u) Q
  | appFn {s x t v Q} : Eval s (subst x v t) Q →
    Eval s (.app (.val (.fn x t)) (.val v)) Q
  | appFix {s f x t v Q} : Eval s (subst x v (subst f (.fixpoint f x t) t)) Q →
    Eval s (.app (.val (.fixpoint f x t)) (.val v)) Q
  | seq {s t u} {Q R : Post} : Eval s t R → (∀ v s', R v s' → Eval s' u Q) →
    Eval s (.seq t u) Q
  | letIn {s x t u} {Q R : Post} : Eval s t R →
    (∀ v s', R v s' → Eval s' (subst x v u) Q) → Eval s (.letIn x t u) Q
  | ite {s t u Q} (b : Bool) : Eval s (if b then t else u) Q →
    Eval s (.ite (.val (.bool b)) t u) Q
  | unop {s op v P Q} : EvalUnop op v P → purepostin s P Q → Eval s (unary op v) Q
  | binop {s op v w P Q} : EvalBinop op v w P → purepostin s P Q → Eval s (binary op v w) Q
  | ref {s v} {Q : Post} : (∀ p, ¬ indom s p → Q (.loc p) (update s p v)) →
    Eval s (unary .ref v) Q
  | get {s : Heap} {p v} {Q : Post} : s.get p = some v → Q v s →
    Eval s (unary .get (.loc p)) Q
  | set {s p v} {Q : Post} : indom s p → Q .unit (update s p v) →
    Eval s (binary .set (.loc p) v) Q
  | free {s p} {Q : Post} : indom s p → Q .unit (remove s p) →
    Eval s (unary .free (.loc p)) Q

/-
Inductive evalunop : prim -> val -> (val->Prop) -> Prop :=
  | evalunop_neg : forall b1,
      evalunop val_neg (val_bool b1) (= val_bool (neg b1))
  | evalunop_opp : forall n1,
      evalunop val_opp (val_int n1) (= val_int (- n1))
  | evalunop_rand : forall n,
      n > 0 ->
      evalunop val_rand (val_int n) (fun r => exists n1, r = val_int n1 /\ 0 <= n1 < n).

(** Evaluation rules for binary operations are captured by the predicate
    [redupop op v1 v2 P], which asserts that [op v1 v2] evaluates to a
    value [v3] satisfying [P]. *)

이항 연산의 평가 규칙은 [redupop op v1 v2 P]로 나타낸다. [op v1 v2]를 평가하면 [P]를 만족하는 값
[v3]가 나온다는 뜻이다.

Inductive evalbinop : val -> val -> val -> (val->Prop) -> Prop :=
  | evalbinop_eq : forall v1 v2,
      evalbinop val_eq v1 v2 (= val_bool (isTrue (v1 = v2)))
  | evalbinop_neq : forall v1 v2,
      evalbinop val_neq v1 v2 (= val_bool (isTrue (v1 <> v2)))
  | evalbinop_add : forall n1 n2,
      evalbinop val_add (val_int n1) (val_int n2) (= val_int (n1 + n2))
  | evalbinop_sub : forall n1 n2,
      evalbinop val_sub (val_int n1) (val_int n2) (= val_int (n1 - n2))
  | evalbinop_mul : forall n1 n2,
      evalbinop val_mul (val_int n1) (val_int n2) (= val_int (n1 * n2))
  | evalbinop_div : forall n1 n2,
      n2 <> 0 ->
      evalbinop val_div (val_int n1) (val_int n2) (= val_int (Z.quot n1 n2))
  | evalbinop_mod : forall n1 n2,
      n2 <> 0 ->
      evalbinop val_mod (val_int n1) (val_int n2) (= val_int (Z.rem n1 n2))
  | evalbinop_le : forall n1 n2,
      evalbinop val_le (val_int n1) (val_int n2) (= val_bool (isTrue (n1 <= n2)))
  | evalbinop_lt : forall n1 n2,
      evalbinop val_lt (val_int n1) (val_int n2) (= val_bool (isTrue (n1 < n2)))
  | evalbinop_ge : forall n1 n2,
      evalbinop val_ge (val_int n1) (val_int n2) (= val_bool (isTrue (n1 >= n2)))
  | evalbinop_gt : forall n1 n2,
      evalbinop val_gt (val_int n1) (val_int n2) (= val_bool (isTrue (n1 > n2)))
  | evalbinop_ptr_add : forall p1 p2 n,
      (p2:int) = p1 + n ->
      evalbinop val_ptr_add (val_loc p1) (val_int n) (= val_loc p2).

(* ================================================================= *)
(** ** Omni-Big-Step Semantics *)

** 모든 실행 경로를 다루는 큰 단계 의미론

Section Eval.

(** The predicate [purepost s P] converts a predicate [P:val->Prop] into
    a postcondition of type [val->heap->Prop] that holds in the state [s]. *)

[purepost s P]는 술어 [P:val->Prop]를 상태 [s]에서 성립하는 [val->heap->Prop] 타입의 사후
조건으로 바꾼다.

Definition purepost (s:heap) (P:val->Prop) : val->heap->Prop :=
  fun v s' => P v /\ s' = s.

Definition purepostin (s:heap) (P:val->Prop) (Q:val->heap->Prop) : Prop :=
  (* equivalent to [purepost S P ===> Q] *)

[purepost S P ===> Q]와 동치다.
  forall v, P v -> Q v s.

(** Omni-Big-step evaluation judgement, written [eval s t Q]. *)

모든 실행 경로를 다루는 큰 단계 평가 판단을 [eval s t Q]로 쓴다.

Implicit Types Q : val->heap->Prop.

Inductive eval : heap -> trm -> (val->heap->Prop) -> Prop :=
  | eval_val : forall s v Q,
      Q v s ->
      eval s (trm_val v) Q
  | eval_fun : forall s x t1 Q,
      Q (val_fun x t1) s ->
      eval s (trm_fun x t1) Q
  | eval_fix : forall s f x t1 Q,
      Q (val_fix f x t1) s ->
      eval s (trm_fix f x t1) Q
  | eval_app_arg1 : forall s1 t1 t2 Q1 Q,
      ~ trm_is_val t1 ->
      eval s1 t1 Q1 ->
      (forall v1 s2, Q1 v1 s2 -> eval s2 (trm_app v1 t2) Q) ->
      eval s1 (trm_app t1 t2) Q
  | eval_app_arg2 : forall s1 v1 t2 Q1 Q,
      ~ trm_is_val t2 ->
      eval s1 t2 Q1 ->
      (forall v2 s2, Q1 v2 s2 -> eval s2 (trm_app v1 v2) Q) ->
      eval s1 (trm_app v1 t2) Q
  | eval_app_fun : forall s1 v1 v2 x t1 Q,
      v1 = val_fun x t1 ->
      eval s1 (subst x v2 t1) Q ->
      eval s1 (trm_app v1 v2) Q
  | eval_app_fix : forall s v1 v2 f x t1 Q,
      v1 = val_fix f x t1 ->
      eval s (subst x v2 (subst f v1 t1)) Q ->
      eval s (trm_app v1 v2) Q
  | eval_seq : forall Q1 s t1 t2 Q,
      eval s t1 Q1 ->
      (forall v1 s2, Q1 v1 s2 -> eval s2 t2 Q) ->
      eval s (trm_seq t1 t2) Q
  | eval_let : forall Q1 s x t1 t2 Q,
      eval s t1 Q1 ->
      (forall v1 s2, Q1 v1 s2 -> eval s2 (subst x v1 t2) Q) ->
      eval s (trm_let x t1 t2) Q
  | eval_if : forall s (b:bool) t1 t2 Q,
      eval s (if b then t1 else t2) Q ->
      eval s (trm_if (val_bool b) t1 t2) Q
  | eval_unop : forall op s v1 P Q,
      evalunop op v1 P ->
      purepostin s P Q ->
      eval s (op v1) Q
  | eval_binop : forall op s v1 v2 P Q,
      evalbinop op v1 v2 P ->
      purepostin s P Q ->
      eval s (op v1 v2) Q
  | eval_ref : forall s v Q,
      (forall p, ~ Fmap.indom s p ->
          Q (val_loc p) (Fmap.update s p v)) ->
      eval s (val_ref v) Q
  | eval_get : forall s p Q,
      Fmap.indom s p ->
      Q (Fmap.read s p) s ->
      eval s (val_get (val_loc p)) Q
  | eval_set : forall s p v Q,
      Fmap.indom s p ->
      Q val_unit (Fmap.update s p v) ->
      eval s (val_set (val_loc p) v) Q
  | eval_free : forall s p Q,
      Fmap.indom s p ->
      Q val_unit (Fmap.remove s p) ->
      eval s (val_free (val_loc p)) Q.

(** Specialized rule for values, to instantiate the postcondition *)

값에 대해 사후 조건을 구체화한 규칙


-/

inductive Step : Heap → Trm → Heap → Trm → Prop where
  | seqCtx : Step s t s' t' → Step s (.seq t u) s' (.seq t' u)
  | letCtx : Step s t s' t' → Step s (.letIn x t u) s' (.letIn x t' u)
  | appLeft : Step s t s' t' → Step s (.app t u) s' (.app t' u)
  | appRight : Step s u s' u' → Step s (.app (.val v) u) s' (.app (.val v) u')
  | fn : Step s (.fn x t) s (.val (.fn x t))
  | fixpoint : Step s (.fixpoint f x t) s (.val (.fixpoint f x t))
  | appFn : Step s (.app (.val (.fn x t)) (.val v)) s (subst x v t)
  | appFix : Step s (.app (.val (.fixpoint f x t)) (.val v)) s (subst x v (subst f (.fixpoint f x t) t))
  | ite (b : Bool) : Step s (.ite (.val (.bool b)) t u) s (if b then t else u)
  | seq : Step s (.seq (.val v) t) s t
  | letIn : Step s (.letIn x (.val v) t) s (subst x v t)
  | unop {op v P w} : EvalUnop op v P → P w → Step s (unary op v) s (.val w)
  | binop {op v w P r} : EvalBinop op v w P → P r → Step s (binary op v w) s (.val r)
  | ref : ¬ indom s p → Step s (unary .ref v) (update s p v) (.val (.loc p))
  | get {s : Heap} : s.get p = some v → Step s (unary .get (.loc p)) s (.val v)
  | set : indom s p → Step s (binary .set (.loc p) v) (update s p v) (.val .unit)
  | free : indom s p → Step s (unary .free (.loc p)) (remove s p) (.val .unit)

theorem steps_of_step {s t s' t'} (e : Step s t s' t') : Steps Step s t s' t' :=
  .cons e (.refl ..)

theorem eval_val_minimal (h : Heap) (v : Val) :
    Eval h (.val v) (fun w h' => w = v ∧ h' = h) := .val ⟨rfl, rfl⟩

theorem eval_add (h : Heap) (a b : Int) :
    Eval h (binary .add (.int a) (.int b)) (purepost h (· = .int (a + b))) :=
  .binop (.add a b) (fun _ hv => ⟨hv, rfl⟩)

theorem eval_div {b : Int} (h : Heap) (a : Int) (nonzero : b ≠ 0) :
    Eval h (binary .div (.int a) (.int b)) (purepost h (· = .int (Int.tdiv a b))) :=
  .binop (.div a b nonzero) (fun _ hv => ⟨hv, rfl⟩)

/-
Lemma eval_val_minimal : forall s v,
  eval s (trm_val v) (fun v' s' => (v' = v) /\ (s' = s)).
Proof using. intros. applys* eval_val. Qed.

(** Specialized evaluation rules for selected operations, to avoid the
    indirection via [eval_unop] and [eval_binop] in the course. *)

본문에서 매번 [eval_unop]와 [eval_binop]을 거치지 않도록 일부 연산에 특화한 평가 규칙을 둔다.

Lemma eval_add : forall s n1 n2 Q,
  Q (val_int (n1 + n2)) s ->
  eval s (val_add (val_int n1) (val_int n2)) Q.
Proof using.
  intros. applys* eval_binop.
  { applys* evalbinop_add. }
  { intros ? ->. auto. }
Qed.

Lemma eval_div : forall s n1 n2 Q,
  n2 <> 0 ->
  Q (val_int (Z.quot n1 n2)) s ->
  eval s (val_div (val_int n1) (val_int n2)) Q.
Proof using.
  intros. applys* eval_binop.
  { applys* evalbinop_div. }
  { intros ? ->. auto. }
Qed.

Lemma eval_rand : forall s n Q,
  n > 0 ->
  (forall n1, 0 <= n1 < n -> Q n1 s) ->
  eval s (val_rand (val_int n)) Q.
Proof using.
  intros. applys* eval_unop.
  { applys* evalunop_rand. }
  { intros ? (?&->&?). auto. }
Qed.

(** Derived rule for reasoning about an applications, without need to
    perform a case analysis on whether the entities are already values. *)

함수와 인자가 이미 값인지 경우를 나누지 않고도 함수 적용을 추론할 수 있도록 유도한 규칙이다.

Lemma eval_app_arg1' : forall s1 t1 t2 Q1 Q,
  eval s1 t1 Q1 ->
  (forall v1 s2, Q1 v1 s2 -> eval s2 (trm_app v1 t2) Q) ->
  eval s1 (trm_app t1 t2) Q.
Proof using.
  introv M1 M2. tests C1: (trm_is_val t1).
  { destruct t1; tryfalse. inverts M1. applys* M2. }
  { applys* eval_app_arg1. }
Qed.

Lemma eval_app_arg2' : forall s1 v1 t2 Q1 Q,
  eval s1 t2 Q1 ->
  (forall v2 s2, eval s2 (trm_app v1 v2) Q) ->
  eval s1 (trm_app v1 t2) Q.
Proof using.
  introv M1 M2. tests C1: (trm_is_val t2).
  { destruct t2; tryfalse. inverts M1. applys* M2. }
  { applys* eval_app_arg2. }
Qed.

(** [eval_like t1 t2] asserts that [t2] evaluates like [t1]. In particular,
    this relation hold whenever [t2] reduces in small-step to [t1]. *)

[eval_like t1 t2]는 [t2]가 [t1]과 같은 방식으로 평가된다는 뜻이다. 특히 작은 단계 의미론에서
[t2]가 [t1]로 축약되면 이 관계가 성립한다.

Definition eval_like (t1 t2:trm) : Prop :=
  forall s Q, eval s t1 Q -> eval s t2 Q.

End Eval.

(* ################################################################# *)
(** * Heap Predicates *)

* 힙 술어

(** We next define heap predicates and establish their properties. All this
    material is wrapped in a module, allowing us to instantiate the functor from
    chapter [LibSepSimpl] that defines the tactic [xsimpl]. *)

이제 힙 술어를 정의하고 그 성질을 증명한다. 이 내용을 모듈 하나로 묶으면 [LibSepSimpl]에서
[xsimpl] 전술을 정의한 함자에 인자로 넘길 수 있다.
Module SepSimplArgs.

(* ================================================================= *)
(** ** Hprop and Entailment *)

** Hprop과 함의

Declare Scope hprop_scope.
Open Scope hprop_scope.

(** The type of heap predicates is named [hprop]. *)

힙 술어의 타입은 [hprop]이다.

Definition hprop := heap -> Prop.

(** Implicit types for meta-variables. *)

메타변수의 암묵적 타입을 지정한다.

Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(** Entailment for heap predicates, written [H1 ==> H2]. This entailment
    is linear. *)

힙 술어 사이의 함의는 [H1 ==> H2]로 쓴다. 이 함의는 선형이다.

Definition himpl (H1 H2:hprop) : Prop :=
  forall h, H1 h -> H2 h.

Notation "H1 ==> H2" := (himpl H1 H2) (at level 55) : hprop_scope.

(** Entailment between postconditions, written [Q1 ===> Q2]. *)

사후 조건 사이의 함의는 [Q1 ===> Q2]로 쓴다.

Definition qimpl A (Q1 Q2:A->hprop) : Prop :=
  forall (v:A), Q1 v ==> Q2 v.

Notation "Q1 ===> Q2" := (qimpl Q1 Q2) (at level 55) : hprop_scope.

(* ================================================================= *)
(** ** Definition of Heap Predicates *)

** 힙 술어의 정의

(** The core heap predicates are defined next, together with the
    associated notation:

이제 기본 힙 술어와 각 술어의 표기를 정의한다.

    - [\[]] denotes the empty heap predicate

- [\[]]는 빈 힙 술어다.
    - [\[P]] denotes a pure fact

- [\[P]]는 순수 명제를 나타낸다.
    - [\Top] denotes the true heap predicate (affine)

- [\Top]은 모든 힙에서 참인 아핀 술어다.
    - [p ~~> v] denotes a singleton heap

- [p ~~> v]는 셀이 하나뿐인 힙을 나타낸다.
    - [H1 \* H2] denotes the separating conjunction

- [H1 \* H2]는 분리곱을 나타낸다.
    - [Q1 \*+ H2] denotes the separating conjunction extending a postcondition

- [Q1 \*+ H2]는 사후 조건에 힙 술어를 덧붙이는 분리곱이다.
    - [\exists x, H] denotes an existential quantifier

- [\exists x, H]는 존재 한정자다.
    - [\forall x, H] denotes a universal quantifier

- [\forall x, H]는 전칭 한정자다.
    - [H1 \-* H2] denotes a magic wand between heap predicates

- [H1 \-* H2]는 두 힙 술어 사이의 분리 함의(magic wand)다.
    - [Q1 \--* Q2] denotes a magic wand between postconditions. *)

- [Q1 \--* Q2]는 두 사후 조건 사이의 분리 함의다.


-/

def hempty (h : Heap) := h = empty

def hsingle (p : Loc) (v : Val) (h : Heap) := h = single p v

def hstar (P Q : Hprop) (h : Heap) :=
  ∃ a b, disjoint a b ∧ P a ∧ Q b ∧ h = union a b

def hexists (J : α → Hprop) (h : Heap) := ∃ x, J x h

def hforall (J : α → Hprop) (h : Heap) := ∀ x, J x h

def hpure (P : Prop) (h : Heap) := P ∧ hempty h

def himpl (P Q : Hprop) := ∀ h, P h → Q h

def qimpl (P Q : Post) := ∀ v, himpl (P v) (Q v)

theorem himpl_refl (P : Hprop) : himpl P P := fun _ h => h

theorem himpl_trans {P Q R : Hprop} (pq : himpl P Q) (qr : himpl Q R) : himpl P R :=
  fun h p => qr h (pq h p)

theorem himpl_antisymm {P Q : Hprop} (pq : himpl P Q) (qp : himpl Q P) : P = Q :=
  funext fun h => propext ⟨pq h, qp h⟩

theorem hstar_comm (P Q : Hprop) : hstar P Q = hstar Q P := by
  have swap (A B : Hprop) : himpl (hstar A B) (hstar B A) := by
    rintro h ⟨a, b, disj, ha, hb, rfl⟩
    exact ⟨b, a, mapDisjoint_symm disj, hb, ha, union_comm disj⟩
  exact himpl_antisymm (swap P Q) (swap Q P)

/-
Definition hempty : hprop :=
  fun h => (h = Fmap.empty).

Definition hsingle (p:loc) (v:val) : hprop :=
  fun h => (h = Fmap.single p v).

Definition hstar (H1 H2 : hprop) : hprop :=
  fun h => exists h1 h2, H1 h1
                              /\ H2 h2
                              /\ Fmap.disjoint h1 h2
                              /\ h = Fmap.union h1 h2.

Definition hexists A (J:A->hprop) : hprop :=
  fun h => exists x, J x h.

Definition hforall (A : Type) (J : A -> hprop) : hprop :=
  fun h => forall x, J x h.

Notation "\[]" := (hempty)
  (at level 0) : hprop_scope.

Notation "p '~~>' v" := (hsingle p v) (at level 32) : hprop_scope.

Notation "H1 '\*' H2" := (hstar H1 H2)
  (at level 41, right associativity) : hprop_scope.

Notation "'\exists' x1 .. xn , H" :=
  (hexists (fun x1 => .. (hexists (fun xn => H)) ..))
  (at level 39, x1 binder, H at level 50, right associativity,
   format "'[' '\exists' '/ '  x1  ..  xn , '/ '  H ']'") : hprop_scope.

Notation "'\forall' x1 .. xn , H" :=
  (hforall (fun x1 => .. (hforall (fun xn => H)) ..))
  (at level 39, x1 binder, H at level 50, right associativity,
   format "'[' '\forall' '/ '  x1  ..  xn , '/ '  H ']'") : hprop_scope.

(** The remaining operators are defined in terms of the preivous above,
    rather than directly as functions over heaps. Doing so reduces the
    amount of proofs, by allowing to better leverage the tactic [xsimpl]. *)

나머지 연산자는 힙을 받는 함수로 직접 정의하는 대신 앞서 정의한 연산자로 표현한다. 그러면 전술
[xsimpl]을 더 잘 활용할 수 있어 직접 작성해야 할 증명도 줄어든다.

Definition hpure (P:Prop) : hprop :=
  \exists (p:P), \[].

Definition htop : hprop :=
  \exists (H:hprop), H.

Definition hwand (H1 H2 : hprop) : hprop :=
  \exists H0, H0 \* hpure ((H1 \* H0) ==> H2).

Definition qwand A (Q1 Q2:A->hprop) : hprop :=
  \forall x, hwand (Q1 x) (Q2 x).

Notation "\[ P ]" := (hpure P)
  (at level 0, format "\[ P ]") : hprop_scope.

Notation "\Top" := (htop) : hprop_scope.

Notation "Q \*+ H" := (fun x => hstar (Q x) H)
  (at level 40) : hprop_scope.

Notation "H1 \-* H2" := (hwand H1 H2)
  (at level 43, right associativity) : hprop_scope.

Notation "Q1 \--* Q2" := (qwand Q1 Q2)
  (at level 43) : hprop_scope.

(* ================================================================= *)
(** ** Basic Properties of Separation Logic Operators *)

** 분리 논리 연산자의 기본 성질

(* ----------------------------------------------------------------- *)
(** *** Tactic for Automation *)

*** 자동화 전술

(** We set up [auto] to process goals of the form [h1 = h2] by calling
    [fmap_eq], which proves equality modulo associativity and commutativity. *)

[h1 = h2] 꼴의 목표에는 [auto]가 [fmap_eq]를 호출하도록 설정한다. 이 전술은 결합법칙과
교환법칙을 이용해 등식을 증명한다.

#[global] Hint Extern 1 (_ = _ :> heap) => fmap_eq.

(** We also set up [auto] to process goals of the form [Fmap.disjoint h1 h2]
    by calling the tactic [fmap_disjoint], which essentially normalizes all
    disjointness goals and hypotheses, split all conjunctions, and invokes
    proof search with a base of hints specified in [LibSepFmap.v]. *)

[Fmap.disjoint h1 h2] 꼴의 목표에서는 [auto]가 [fmap_disjoint]를 호출하게 한다. 이 전술은
서로소성을 다루는 목표와 가정을 정규화하고 논리곱을 모두 분해한 뒤, [LibSepFmap.v]에 등록한
힌트로 증명을 탐색한다.

Import Fmap.DisjointHints.

Tactic Notation "fmap_disjoint_pre" :=
  subst; rew_disjoint; jauto_set.

#[global] Hint Extern 1 (Fmap.disjoint _ _) => fmap_disjoint_pre.

(* ----------------------------------------------------------------- *)
(** *** Properties of [himpl] and [qimpl] *)

*** [himpl]과 [qimpl]의 성질

Lemma himpl_refl : forall H,
  H ==> H.
Proof using. introv M. auto. Qed.

#[global] Hint Resolve himpl_refl.

Lemma himpl_trans : forall H2 H1 H3,
  (H1 ==> H2) ->
  (H2 ==> H3) ->
  (H1 ==> H3).
Proof using. introv M1 M2. unfolds* himpl. Qed.

Lemma himpl_trans_r : forall H2 H1 H3,
   H2 ==> H3 ->
   H1 ==> H2 ->
   H1 ==> H3.
Proof using. introv M1 M2. applys* himpl_trans M2 M1. Qed.

Lemma himpl_antisym : forall H1 H2,
  (H1 ==> H2) ->
  (H2 ==> H1) ->
  (H1 = H2).
Proof using. introv M1 M2. applys pred_ext_1. intros h. iff*. Qed.

Lemma hprop_op_comm : forall (op:hprop->hprop->hprop),
  (forall H1 H2, op H1 H2 ==> op H2 H1) ->
  (forall H1 H2, op H1 H2 = op H2 H1).
Proof using. introv M. intros. applys himpl_antisym; applys M. Qed.

Lemma qimpl_refl : forall A (Q:A->hprop),
  Q ===> Q.
Proof using. intros. unfolds*. Qed.

#[global] Hint Resolve qimpl_refl.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hempty] *)

*** [hempty]의 성질

Lemma hempty_intro :
  \[] Fmap.empty.
Proof using. unfolds*. Qed.

Lemma hempty_inv : forall h,
  \[] h ->
  h = Fmap.empty.
Proof using. auto. Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hstar] *)

*** [hstar]의 성질

Lemma hstar_intro : forall H1 H2 h1 h2,
  H1 h1 ->
  H2 h2 ->
  Fmap.disjoint h1 h2 ->
  (H1 \* H2) (Fmap.union h1 h2).
Proof using. intros. exists~ h1 h2. Qed.

Lemma hstar_inv : forall H1 H2 h,
  (H1 \* H2) h ->
  exists h1 h2, H1 h1 /\ H2 h2 /\ Fmap.disjoint h1 h2 /\ h = Fmap.union h1 h2.
Proof using. introv M. applys M. Qed.

Lemma hstar_comm : forall H1 H2,
   H1 \* H2 = H2 \* H1.
Proof using.
  applys hprop_op_comm. unfold hprop, hstar. intros H1 H2.
  intros h (h1&h2&M1&M2&D&U). rewrite~ Fmap.union_comm_of_disjoint in U.
  exists* h2 h1.
Qed.

Lemma hstar_assoc : forall H1 H2 H3,
  (H1 \* H2) \* H3 = H1 \* (H2 \* H3).
Proof using.
  intros H1 H2 H3. applys himpl_antisym; intros h.
  { intros (h'&h3&(h1&h2&M3&M4&D'&U')&M2&D&U). subst h'.
    exists h1 (h2 \+ h3). splits~. { applys* hstar_intro. } }
  { intros (h1&h'&M1&(h2&h3&M3&M4&D'&U')&D&U). subst h'.
    exists (h1 \+ h2) h3. splits~. { applys* hstar_intro. } }
Qed.

Lemma hstar_hempty_l : forall H,
  \[] \* H = H.
Proof using.
  intros. applys himpl_antisym; intros h.
  { intros (h1&h2&M1&M2&D&U). forwards E: hempty_inv M1. subst.
    rewrite~ Fmap.union_empty_l. }
  { intros M. exists (Fmap.empty:heap) h. splits~. { applys hempty_intro. } }
Qed.

Lemma hstar_hempty_r : forall H,
  H \* \[] = H.
Proof using.
  applys neutral_r_of_comm_neutral_l. applys~ hstar_comm. applys~ hstar_hempty_l.
Qed.

Lemma hstar_hexists : forall A (J:A->hprop) H,
  (hexists J) \* H = hexists (fun x => (J x) \* H).
Proof using.
  intros. applys himpl_antisym; intros h.
  { intros (h1&h2&(x&M1)&M2&D&U). exists~ x h1 h2. }
  { intros (x&(h1&h2&M1&M2&D&U)). exists h1 h2. splits~. { exists~ x. } }
Qed.

Lemma hstar_hforall : forall H A (J:A->hprop),
  (hforall J) \* H ==> hforall (J \*+ H).
Proof using.
  intros. intros h M. destruct M as (h1&h2&M1&M2&D&U). intros x. exists~ h1 h2.
Qed.

Lemma himpl_frame_l : forall H2 H1 H1',
  H1 ==> H1' ->
  (H1 \* H2) ==> (H1' \* H2).
Proof using. introv W (h1&h2&?). exists* h1 h2. Qed.

Lemma himpl_frame_r : forall H1 H2 H2',
  H2 ==> H2' ->
  (H1 \* H2) ==> (H1 \* H2').
Proof using.
  introv M. do 2 rewrite (@hstar_comm H1). applys~ himpl_frame_l.
Qed.

Lemma himpl_frame_lr : forall H1 H1' H2 H2',
  H1 ==> H1' ->
  H2 ==> H2' ->
  (H1 \* H2) ==> (H1' \* H2').
Proof using.
  introv M1 M2. applys himpl_trans. applys~ himpl_frame_l M1. applys~ himpl_frame_r.
Qed.

Lemma himpl_hstar_trans_l : forall H1 H2 H3 H4,
  H1 ==> H2 ->
  H2 \* H3 ==> H4 ->
  H1 \* H3 ==> H4.
Proof using.
  introv M1 M2. applys himpl_trans_r M2. applys himpl_frame_l M1.
Qed.

Lemma himpl_hstar_trans_r : forall H1 H2 H3 H4,
  H1 ==> H2 ->
  H3 \* H2 ==> H4 ->
  H3 \* H1 ==> H4.
Proof using.
  introv M1 M2. applys himpl_trans_r M2. applys himpl_frame_r M1.
Qed.

(* ----------------------------------------------------------------- *)
(** ***  Properties of [hpure] *)

*** [hpure]의 성질

Lemma hpure_intro : forall P,
  P ->
  \[P] Fmap.empty.
Proof using. introv M. exists M. unfolds*. Qed.

Lemma hpure_inv : forall P h,
  \[P] h ->
  P /\ h = Fmap.empty.
Proof using. introv (p&M). split~. Qed.

Lemma hstar_hpure_l : forall P H h,
  (\[P] \* H) h = (P /\ H h).
Proof using.
  intros. apply prop_ext. unfold hpure.
  rewrite hstar_hexists. rewrite* hstar_hempty_l.
  iff (p&M) (p&M). { split~. } { exists~ p. }
Qed.

Lemma hstar_hpure_r : forall P H h,
  (H \* \[P]) h = (H h /\ P).
Proof using.
  intros. rewrite hstar_comm. rewrite hstar_hpure_l. apply* prop_ext.
Qed.

Lemma himpl_hstar_hpure_r : forall P H H',
  P ->
  (H ==> H') ->
  H ==> (\[P] \* H').
Proof using. introv HP W. intros h K. rewrite* hstar_hpure_l. Qed.

Lemma hpure_inv_hempty : forall P h,
  \[P] h ->
  P /\ \[] h.
Proof using.
  introv M. rewrite <- hstar_hpure_l. rewrite~ hstar_hempty_r.
Qed.

Lemma hpure_intro_hempty : forall P h,
  \[] h ->
  P ->
  \[P] h.
Proof using.
  introv M N. rewrite <- (hstar_hempty_l \[P]). rewrite~ hstar_hpure_r.
Qed.

Lemma himpl_hempty_hpure : forall P,
  P ->
  \[] ==> \[P].
Proof using. introv HP. intros h Hh. applys* hpure_intro_hempty. Qed.

Lemma himpl_hstar_hpure_l : forall P H H',
  (P -> H ==> H') ->
  (\[P] \* H) ==> H'.
Proof using.
  introv W Hh. rewrite hstar_hpure_l in Hh. applys* W.
Qed.

Lemma hempty_eq_hpure_true :
  \[] = \[True].
Proof using.
  applys himpl_antisym; intros h M.
  { applys* hpure_intro_hempty. }
  { forwards*: hpure_inv_hempty M. }
Qed.

Lemma hfalse_hstar_any : forall H,
  \[False] \* H = \[False].
Proof using.
  intros. applys himpl_antisym; intros h; rewrite hstar_hpure_l; intros M.
  { false*. } { lets: hpure_inv_hempty M. false*. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hexists] *)

*** [hexists]의 성질

Lemma hexists_intro : forall A (x:A) (J:A->hprop) h,
  J x h ->
  (hexists J) h.
Proof using. intros. exists~ x. Qed.

Lemma hexists_inv : forall A (J:A->hprop) h,
  (hexists J) h ->
  exists x, J x h.
Proof using. intros. destruct H as [x H]. exists~ x. Qed.

Lemma himpl_hexists_l : forall A H (J:A->hprop),
  (forall x, J x ==> H) ->
  (hexists J) ==> H.
Proof using. introv W. intros h (x&Hh). applys* W. Qed.

Lemma himpl_hexists_r : forall A (x:A) H J,
  (H ==> J x) ->
  H ==> (hexists J).
Proof using. introv W. intros h. exists x. apply~ W. Qed.

Lemma himpl_hexists : forall A (J1 J2:A->hprop),
  J1 ===> J2 ->
  hexists J1 ==> hexists J2.
Proof using.
  introv W. applys himpl_hexists_l. intros x. applys himpl_hexists_r W.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hforall] *)

*** [hforall]의 성질

Lemma hforall_intro : forall A (J:A->hprop) h,
  (forall x, J x h) ->
  (hforall J) h.
Proof using. introv M. applys* M. Qed.

Lemma hforall_inv : forall A (J:A->hprop) h,
  (hforall J) h ->
  forall x, J x h.
Proof using. introv M. applys* M. Qed.

Lemma himpl_hforall_r : forall A (J:A->hprop) H,
  (forall x, H ==> J x) ->
  H ==> (hforall J).
Proof using. introv M. intros h Hh x. apply~ M. Qed.

Lemma himpl_hforall_l : forall A x (J:A->hprop) H,
  (J x ==> H) ->
  (hforall J) ==> H.
Proof using. introv M. intros h Hh. apply~ M. Qed.

Lemma hforall_specialize : forall A (x:A) (J:A->hprop),
  (hforall J) ==> (J x).
Proof using. intros. applys* himpl_hforall_l x. Qed.

Lemma himpl_hforall : forall A (J1 J2:A->hprop),
  J1 ===> J2 ->
  hforall J1 ==> hforall J2.
Proof using.
  introv W. applys himpl_hforall_r. intros x. applys himpl_hforall_l W.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hwand] *)

*** [hwand]의 성질

Lemma hwand_equiv : forall H0 H1 H2,
  (H0 ==> H1 \-* H2) <-> (H1 \* H0 ==> H2).
Proof using.
  unfold hwand. iff M.
  { rewrite hstar_comm. applys himpl_hstar_trans_l (rm M).
    rewrite hstar_hexists. applys himpl_hexists_l. intros H.
    rewrite (hstar_comm H). rewrite hstar_assoc.
    rewrite (hstar_comm H H1). applys~ himpl_hstar_hpure_l. }
  { applys himpl_hexists_r H0.
    rewrite <- (hstar_hempty_r H0) at 1.
    applys himpl_frame_r. applys himpl_hempty_hpure M. }
Qed.

Lemma himpl_hwand_r : forall H1 H2 H3,
  H2 \* H1 ==> H3 ->
  H1 ==> (H2 \-* H3).
Proof using. introv M. rewrite~ hwand_equiv. Qed.

Lemma himpl_hwand_r_inv : forall H1 H2 H3,
  H1 ==> (H2 \-* H3) ->
  H2 \* H1 ==> H3.
Proof using. introv M. rewrite~ <- hwand_equiv. Qed.

Lemma hwand_cancel : forall H1 H2,
  H1 \* (H1 \-* H2) ==> H2.
Proof using. intros. applys himpl_hwand_r_inv. applys himpl_refl. Qed.

Arguments hwand_cancel : clear implicits.

Lemma himpl_hempty_hwand_same : forall H,
  \[] ==> (H \-* H).
Proof using. intros. apply himpl_hwand_r. rewrite~ hstar_hempty_r. Qed.

Lemma hwand_hempty_l : forall H,
  (\[] \-* H) = H.
Proof using.
  intros. applys himpl_antisym.
  { rewrite <- hstar_hempty_l at 1. applys hwand_cancel. }
  { rewrite hwand_equiv. rewrite~ hstar_hempty_l. }
Qed.

Lemma hwand_hpure_l : forall P H,
  P ->
  (\[P] \-* H) = H.
Proof using.
  introv HP. applys himpl_antisym.
  { lets K: hwand_cancel \[P] H. applys himpl_trans_r K.
    applys* himpl_hstar_hpure_r. }
  { rewrite hwand_equiv. applys* himpl_hstar_hpure_l. }
Qed.

Lemma hwand_curry : forall H1 H2 H3,
  (H1 \* H2) \-* H3 ==> H1 \-* (H2 \-* H3).
Proof using.
  intros. apply himpl_hwand_r. apply himpl_hwand_r.
  rewrite <- hstar_assoc. rewrite (hstar_comm H1 H2).
  applys hwand_cancel.
Qed.

Lemma hwand_uncurry : forall H1 H2 H3,
  H1 \-* (H2 \-* H3) ==> (H1 \* H2) \-* H3.
Proof using.
  intros. rewrite hwand_equiv. rewrite (hstar_comm H1 H2).
  rewrite hstar_assoc. applys himpl_hstar_trans_r.
  { applys hwand_cancel. } { applys hwand_cancel. }
Qed.

Lemma hwand_curry_eq : forall H1 H2 H3,
  (H1 \* H2) \-* H3 = H1 \-* (H2 \-* H3).
Proof using.
  intros. applys himpl_antisym.
  { applys hwand_curry. }
  { applys hwand_uncurry. }
Qed.

Lemma hwand_inv : forall h1 h2 H1 H2,
  (H1 \-* H2) h2 ->
  H1 h1 ->
  Fmap.disjoint h1 h2 ->
  H2 (h1 \u h2).
Proof using.
  introv M2 M1 D. unfolds hwand. lets (H0&M3): hexists_inv M2.
  lets (h0&h3&P1&P3&D'&U): hstar_inv M3. lets (P4&E3): hpure_inv P3.
  subst h2 h3. rewrite union_empty_r in *. applys P4. applys* hstar_intro.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of qwand *)

*** qwand의 성질

Lemma qwand_equiv : forall H A (Q1 Q2:A->hprop),
  H ==> (Q1 \--* Q2) <-> (Q1 \*+ H) ===> Q2.
Proof using.
  unfold qwand. iff M.
  { intros x. rewrite hstar_comm. applys himpl_hstar_trans_l (rm M).
    applys himpl_trans. applys hstar_hforall. simpl.
    applys himpl_hforall_l x. rewrite hstar_comm. applys hwand_cancel. }
  { applys himpl_hforall_r. intros x. rewrite* hwand_equiv. }
Qed.

Lemma qwand_cancel : forall A (Q1 Q2:A->hprop),
  Q1 \*+ (Q1 \--* Q2) ===> Q2.
Proof using. intros. rewrite <- qwand_equiv. applys qimpl_refl. Qed.

Lemma himpl_qwand_r : forall A (Q1 Q2:A->hprop) H,
  Q1 \*+ H ===> Q2 ->
  H ==> (Q1 \--* Q2).
Proof using. introv M. rewrite~ qwand_equiv. Qed.

Arguments himpl_qwand_r [A].

Lemma qwand_specialize : forall A (x:A) (Q1 Q2:A->hprop),
  (Q1 \--* Q2) ==> (Q1 x \-* Q2 x).
Proof using. intros. applys* himpl_hforall_l x. Qed.

Arguments qwand_specialize [ A ].

(* ----------------------------------------------------------------- *)
(** *** Properties of [htop] *)

*** [htop]의 성질

Lemma htop_intro : forall h,
  \Top h.
Proof using. intros. exists~ (=h). Qed.

Lemma himpl_htop_r : forall H,
  H ==> \Top.
Proof using. intros. intros h Hh. applys* htop_intro. Qed.

Lemma htop_eq :
  \Top = (\exists H, H).
Proof using. auto. Qed.

Lemma hstar_htop_htop :
  \Top \* \Top = \Top.
Proof using.
  applys himpl_antisym.
  { applys himpl_htop_r. }
  { rewrite <- hstar_hempty_r at 1. applys himpl_frame_r. applys himpl_htop_r. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** Properties of [hsingle] *)

*** [hsingle]의 성질

Lemma hsingle_intro : forall p v,
  (p ~~> v) (Fmap.single p v).
Proof using. intros. hnfs*. Qed.

Lemma hsingle_inv: forall p v h,
  (p ~~> v) h ->
  h = Fmap.single p v.
Proof using. auto. Qed.

Lemma hstar_hsingle_same_loc : forall p w1 w2,
  (p ~~> w1) \* (p ~~> w2) ==> \[False].
Proof using.
  intros. unfold hsingle. intros h (h1&h2&E1&E2&D&E). false.
  subst. applys* Fmap.disjoint_single_single_same_inv.
Qed.

Arguments hstar_hsingle_same_loc : clear implicits.

(* ----------------------------------------------------------------- *)
(** *** Definition and Properties of [haffine] and [hgc] *)

*** [haffine]과 [hgc]의 정의와 성질

Definition haffine (H:hprop) :=
  True.

Lemma haffine_hany : forall (H:hprop),
  haffine H.
Proof using. unfold haffine. auto. Qed.

Lemma haffine_hempty :
  haffine \[].
Proof using. applys haffine_hany. Qed.

Definition hgc := (* equivalent to [\exists H, \[haffine H] \* H] *)

[\exists H, \[haffine H] \* H]와 동치다.
  htop.

Notation "\GC" := (hgc) : hprop_scope.

Lemma haffine_hgc :
  haffine \GC.
Proof using. applys haffine_hany. Qed.

Lemma himpl_hgc_r : forall H,
  haffine H ->
  H ==> \GC.
Proof using. introv M. applys himpl_htop_r. Qed.

Lemma hstar_hgc_hgc :
  \GC \* \GC = \GC.
Proof using. applys hstar_htop_htop. Qed.

(* ----------------------------------------------------------------- *)
(** *** Functor Instantiation to Obtain [xsimpl] *)

*** 함자에 모듈을 적용해 [xsimpl] 얻기

End SepSimplArgs.

(** We are now ready to instantiate the functor that defines [xsimpl].
    Demos of [xsimpl] are presented in chapter [Himpl.v]. *)

이제 [xsimpl]을 정의하는 함자에 모듈을 적용할 수 있다. [xsimpl] 사용 예는 [Himpl.v]에 있다.

Module Export HS := LibSepSimpl.XsimplSetup(SepSimplArgs).

Export SepSimplArgs.

(** From now on, all operators have opaque definitions. *)

이제부터는 모든 연산자의 정의를 불투명하게 취급한다.

Global Opaque hempty hpure hstar hsingle hexists hforall
              hwand qwand htop hgc haffine.

(** At this point, the tactic [xsimpl] is defined. There remains to customize
    the tactic so that it recognizes the predicate [p ~~> v] in a special way
    when performing simplifications. *)

이 시점에 [xsimpl] 전술은 정의되었다. 이제 단순화를 수행할 때 [p ~~> v] 꼴의 술어를 별도로
다루도록 설정한다.

(** The tactic [xsimpl_hook_hsingle p v] operates as part of [xsimpl].
    The specification that follows makes sense only in the context of the
    presentation of the invariants of [xsimpl] described in [LibSepSimpl.v].
    This tactic is invoked on goals of the form [Xsimpl (Hla, Hlw, Hlt) HR],
    where [Hla] is of the form [H1 \* .. \* Hn \* \[]]. The tactic
    [xsimpl_hook_hsingle p v] searches among the [Hi] for a heap predicate
    of the form [p ~~> v']. If it finds one, it moves this [Hi] to the front,
    just before [H1]. Then, it cancels it out with the [p ~~> v] that occurs
    in [HR]. Otherwise, the tactic fails. *)

[xsimpl_hook_hsingle p v]는 [xsimpl] 내부에서 동작한다. 다음 명세는 [LibSepSimpl.v]에서 설명한
[xsimpl]의 불변식을 전제로 한다. 목표는 [Xsimpl (Hla, Hlw, Hlt) HR] 꼴이고 [Hla]는
[H1 \* .. \* Hn \* \[]] 꼴이다. 전술은 [Hi] 가운데 [p ~~> v'] 꼴의 힙 술어를 찾는다. 찾으면 그
[Hi]를 맨 앞, 즉 [H1] 앞으로 옮기고 [HR]에 있는 [p ~~> v]와 소거한다. 찾지 못하면 실패한다.

Ltac xsimpl_hook_hsingle p :=
  xsimpl_pick_st ltac:(fun H' =>
    match H' with (hsingle p ?v') =>
      constr:(true) end);
  apply xsimpl_lr_cancel_eq;
  [ xsimpl_lr_cancel_eq_repr_post tt | ].

(** The tactic [xsimpl_hook] handles cancellation of heap predicates of the
    form [p ~~> v]. It forces their cancellation against heap predicates of
    the form [p ~~> w], by asserting the equality [v = w]. Note: this tactic
    is later refined to also handle records. *)

[xsimpl_hook]은 [p ~~> v] 꼴의 힙 술어를 소거한다. [p ~~> w]와 짝지어 [v = w]라는 등식을
요구함으로써 두 술어를 소거한다. 뒤에서는 레코드도 다루도록 이 전술을 확장한다.

Ltac xsimpl_hook H ::=
  match H with
  | hsingle ?p ?v => xsimpl_hook_hsingle p
  end.

(** One last hack is to improve the [math] tactic so that it is able
    to handle the [val_int] coercion in goals and hypotheses of the
    form [val_int ?n = val_int ?m], and so that it is able to process
    the well-founded relations [dowto] and [upto] for induction on
    integers. *)

마지막으로 [math] 전술을 확장한다. 목표와 가정에서 [val_int ?n = val_int ?m] 꼴의 [val_int] 형
변환을 처리하고, 정수에 대한 귀납법에서 정초 관계 [dowto]와 [upto]를 다루도록 한다.

Ltac math_0 ::=
  unfolds downto, upto;
  repeat match goal with
  | |- val_int _ = val_int _ => fequal
  | H: val_int _ = val_int _ |- _ => inverts H
  end.

(* ================================================================= *)
(** ** Properties of [haffine] *)

** [haffine]의 성질

(** The lemma [haffine_any] asserts
    that [haffine H] holds for any [H]. Nevertheless, let us state corollaries
    of [haffine_any] for specific heap predicates, to illustrate how the
    [xaffine] tactic works in chapter [Affine]. *)

보조정리 [haffine_any]는 모든 [H]에 대해 [haffine H]가 성립한다는 뜻이다. 그래도 [Affine]에서
전술 [xaffine]이 어떻게 동작하는지 보여주기 위해 몇 가지 힙 술어에 특화한 따름정리를 제시한다.

Lemma haffine_hempty :
  haffine \[].
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hpure : forall P,
  haffine \[P].
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hstar : forall H1 H2,
  haffine H1 ->
  haffine H2 ->
  haffine (H1 \* H2).
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hexists : forall A (J:A->hprop),
  (forall x, haffine (J x)) ->
  haffine (\exists x, (J x)).
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hforall : forall A `{Inhab A} (J:A->hprop),
  (forall x, haffine (J x)) ->
  haffine (\forall x, (J x)).
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hstar_hpure : forall (P:Prop) H,
  (P -> haffine H) ->
  haffine (\[P] \* H).
Proof using. intros. applys haffine_hany. Qed.

Lemma haffine_hgc :
  haffine \GC.
Proof using. intros. applys haffine_hany. Qed.

(** Using these lemmas, we are able to configure the [xaffine] tactic. *)

이 보조정리들로 [xaffine] 전술을 설정할 수 있다.

Ltac xaffine_core tt ::=
  repeat match goal with |- haffine ?H =>
    match H with
    | (hempty) => apply haffine_hempty
    | (hpure _) => apply haffine_hpure
    | (hstar _ _) => apply haffine_hstar
    | (hexists _) => apply haffine_hexists
    | (hforall _) => apply haffine_hforall
    | (hgc) => apply haffine_hgc
    | _ => eauto with haffine
    end
  end.

(* ################################################################# *)
(** * Reasoning Rules *)

* 추론 규칙

Implicit Types P : Prop.
Implicit Types H : hprop.
Implicit Types Q : val->hprop.

(* ================================================================= *)
(** ** Definition of Separation Logic Triples. *)

** 분리 논리 트리플의 정의

(** The Separation Logic triple [triple t H Q] is defined in terms of
    the omni-big-step semantics predicate [eval s t Q]. *)

분리 논리 트리플 [triple t H Q]는 모든 실행 경로를 다루는 큰 단계 의미론의 술어 [eval s t Q]로
정의한다.


-/

def triple (t : Trm) (P : Hprop) (Q : Post) := ∀ h, P h → Eval h t Q

theorem triple_val (v : Val) (Q : Post) : triple (.val v) (Q v) Q :=
  fun _ hv => .val hv

/-

-/

theorem hstar_hempty_l (P : Hprop) : hstar hempty P = P := by
  apply himpl_antisymm
  · rintro _ ⟨a, b, _, (rfl : a = empty), hb, rfl⟩
    simpa using hb
  · intro h hp
    exact ⟨empty, h, empty_disjoint h, rfl, hp, (union_empty_l h).symm⟩

theorem hstar_hempty_r (P : Hprop) : hstar P hempty = P := by
  rw [hstar_comm, hstar_hempty_l]

theorem hstar_pure_l (p : Prop) (P : Hprop) (h : Heap) :
    hstar (hpure p) P h ↔ p ∧ P h := by
  constructor
  · rintro ⟨a, b, _, ⟨pr, (rfl : a = empty)⟩, pb, rfl⟩
    exact ⟨pr, by simpa using pb⟩
  · rintro ⟨pr, ph⟩
    exact ⟨empty, h, empty_disjoint h, ⟨pr, rfl⟩, ph, (union_empty_l h).symm⟩

theorem hstar_pure_r (P : Hprop) (p : Prop) (h : Heap) :
    hstar P (hpure p) h ↔ p ∧ P h := by
  rw [hstar_comm, hstar_pure_l]

/-

-/

theorem hstar_assoc (P Q R : Hprop) : hstar (hstar P Q) R = hstar P (hstar Q R) := by
  apply himpl_antisymm
  · rintro _ ⟨_, c, d, ⟨a, b, ab, pa, qb, rfl⟩, rc, rfl⟩
    obtain ⟨ac, bc⟩ := disjoint_union_l.mp d
    exact ⟨a, union b c, disjoint_union_r.mpr ⟨ab, ac⟩, pa,
      ⟨b, c, bc, qb, rc, rfl⟩, union_assoc a b c⟩
  · rintro _ ⟨a, _, d, pa, ⟨b, c, bc, qb, rc, rfl⟩, rfl⟩
    obtain ⟨ab, ac⟩ := disjoint_union_r.mp d
    exact ⟨union a b, c, disjoint_union_l.mpr ⟨ac, bc⟩,
      ⟨a, b, ab, pa, qb, rfl⟩, rc, (union_assoc a b c).symm⟩

theorem hstar_left_comm (P Q R : Hprop) : hstar P (hstar Q R) = hstar Q (hstar P R) := by
  rw [← hstar_assoc, hstar_comm P Q, hstar_assoc]

theorem hstar_mono {P P' Q Q' : Hprop} (lp : himpl P P') (rq : himpl Q Q') :
    himpl (hstar P Q) (hstar P' Q') := by
  rintro _ ⟨a, b, dab, pa, qb, rfl⟩
  exact ⟨a, b, dab, lp _ pa, rq _ qb, rfl⟩

/-
Definition triple (t:trm) (H:hprop) (Q:val->hprop) : Prop :=
  forall s, H s -> eval s t Q.

(** We introduce a handy notation for postconditions of functions
    that return a pointer:  [funloc p => H] is short for
    [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H)]. *)

포인터를 반환하는 함수의 사후 조건을 간결하게 쓰기 위해 [funloc p => H]라는 표기를 도입한다.
이는 [fun (r:val) => \exists (p:loc), \[r = val_loc p] \* H)]를 줄여 쓴 것이다.

Notation "'funloc' p '=>' H" :=
  (fun (r:val) => \exists p, \[r = val_loc p] \* H)
  (at level 200, p name, format "'funloc'  p  '=>'  H") : hprop_scope.

(* ================================================================= *)
(** ** Soundness of Triples w.r.t. the Small-Step Semantics *)

** 작은 단계 의미론에 대한 트리플의 건전성

(** If one considers the omni-big-step semantics to be the starting point
    of a development, then the definition of [triple] is obviously sound
    with respect to that semantics, as it concludes [eval s t Q].
    If, however, one considers the small-step semantics to be the starting
    point, then to establish soundness it is required to prove that
    [triple t H Q] ensures that all possible evaluations of [t] in a
    heap satisfy [H] are: (1) terminating, (2) always reaching a value,
    and (3) this value and the final state obtained satisfy the postconditon [Q]. *)

모든 실행 경로를 다루는 큰 단계 의미론에서 출발하면, [triple]의 정의가 [eval s t Q]를 결론으로
삼으므로 이 의미론에 대한 건전성은 바로 따라온다. 그러나 작은 단계 의미론에서 출발한다면 별도의
건전성 증명이 필요하다. [triple t H Q]가 성립할 때 [H]를 만족하는 힙에서 시작한 [t]의 모든
실행이 (1) 종료하고, (2) 반드시 값에 도달하며, (3) 그 값과 최종 상태가 사후 조건 [Q]를 만족함을
보여야 한다.

(** The judgment [terminates s t] is defined inductively. The execution
    starting from [(s,t)] terminates if, for any possible step leads to
    a configuration that terminates. Note that a configuration that has
    reached a value cannot take a step, hence is considered terminating. *)

[terminates s t]는 귀납적으로 정의한다. [(s,t)]에서 한 단계 진행해 도달할 수 있는 모든 구성이
종료한다면 [(s,t)]에서 시작한 실행도 종료한다. 이미 값에 도달한 구성은 한 단계도 진행할 수
없으므로 종료하는 것으로 본다.

Inductive terminates : heap->trm->Prop :=
  | terminates_step : forall s t,
      (forall s' t', step s t s' t' -> terminates s' t') ->
      terminates s t.

(** The judgment [safe s t] asserts that no execution may reach a stuck
    term. In other words, for any configuration [(s',t')] reachable from
    [(s,t)], it is the case that the configuration [(s',t')] is either
    a value or is reducible. *)

판단 [safe s t]는 어떤 실행도 막힌 항에 도달할 수 없다는 뜻이다. 다시 말해 [(s,t)]에서 도달할 수
있는 모든 구성 [(s',t')]에서 이미 값에 도달했거나 [(s',t')]를 더 축약할 수 있다.

Definition safe (s:heap) (t:trm) : Prop :=
  forall s' t', steps s t s' t' -> notstuck s' t'.

(** The judgment [correct s t Q] asserts that if the execution of [(s,t)] reaches
    a final configuration, then this final configuration satisfies [Q]. *)

판단 [correct s t Q]는 [(s,t)]에서 시작한 실행이 최종 구성에 도달하면 그 구성이 [Q]를 만족한다는
뜻이다.

Definition correct (s:heap) (t:trm) (Q:val->hprop) : Prop :=
  forall s' v, steps s t s' v -> Q v s'.

(** The aim is to show that [triple t H Q] entails that, for any [s] satisfying [H],
   [terminates s t] and [safe s t] and [correct s t Q] holds. *)

목표는 [triple t H Q]로부터 [H]를 만족하는 임의의 [s]에 대해 [terminates s t], [safe s t],
[correct s t Q]가 모두 성립함을 보이는 것이다.

(** The judgment [seval s t Q] asserts that any execution of [(s,t)]
    terminates and reaches a configuration satisfying [Q]. In the "base" case,
    [seval s v Q] holds if the terminal configuration [(s,v)] satisfies [Q].
    In the "step" case, [seval s t Q] holds if (1) the configuration [(s,t)]
    is reducible, and (2) if for any step that [(s,t)] may take to [(s',t')],
    the predicate [seval s' t' Q] holds. *)

판단 [seval s t Q]는 [(s,t)]에서 시작하는 모든 실행이 종료하며 [Q]를 만족하는 구성에 도달한다는
뜻이다. ‘기초’ 경우에는 최종 구성 [(s,v)]가 [Q]를 만족하면 [seval s v Q]가 성립한다. ‘단계’
경우에는 두 조건이 갖추어지면 [seval s t Q]가 성립한다. 첫째, 구성 [(s,t)]를 축약할 수 있어야
한다. 둘째, [(s,t)]에서 한 걸음에 도달할 수 있는 모든 [(s',t')]에 대해 [seval s' t' Q]가
성립해야 한다.

Inductive seval : heap->trm->(val->hprop)->Prop :=
  | seval_val : forall s v Q,
      Q v s ->
      seval s v Q
  | seval_step : forall s t Q,
      reducible s t -> (* (exists s' t', step s t s' t') *)
      (forall s' t', step s t s' t' -> seval s' t' Q) ->
      seval s t Q.

(** The judgment [seval s t Q] satisfies the 3 targeted soundness properties. *)

[seval s t Q]는 앞서 목표로 삼은 세 가지 건전성 성질을 만족한다.

Lemma seval_terminates : forall s t Q,
  seval s t Q ->
  terminates s t.
Proof using.
  introv M. induction M; constructors; introv R.
  { inverts R. }
  { eauto. }
Qed.

Lemma seval_safe : forall s t Q,
  seval s t Q ->
  safe s t.
Proof using.
  introv M R. gen Q. induction R; intros.
  { inverts M. { left. hnfs*. } { right*. } }
  { rename H into S. inverts M. { inverts S. } { applys* IHR. } }
Qed.

Lemma seval_correct : forall s t Q,
  seval s t Q ->
  correct s t Q.
Proof using.
  introv M. induction M; introv R.
  { inverts R as. { auto. } { introv S. inverts S. } }
  { rename H1 into IH. inverts R. { lets (?&?&R): H. inverts R. } applys* IH. }
Qed.

(** [false_step] is a handy tactic to get rid of goals with assumptions
    of the form [step s v s' t'] or [step s (op v) s' t'] for a binary operator [op]. *)

[false_step]은 [step s v s' t'] 꼴의 가정이나, 이항 연산자 [op]에 대해 [step s (op v) s' t']
꼴의 가정이 있는 목표를 모순으로 마무리할 때 유용하다.

Ltac false_step :=
  solve [ match goal with
  | K: step _ (trm_app (trm_val (val_prim _)) (trm_val _)) _ _ |- _ =>
      inversion K; clear K; subst; false_step
  | K: step _ (trm_val _) _ _ |- _ =>
      inversion K; clear K; subst
  | _ => false
  end ].

(** The proof that [eval s t Q] entails [seval s t Q] begins with a bunch
    of auxiliary lemmas. *)

[eval s t Q]가 [seval s t Q]를 함의한다는 것을 증명하기에 앞서 몇 가지 보조정리를 준비한다.

Lemma seval_fun : forall s x t1 Q,
  Q (val_fun x t1) s ->
  seval s (trm_fun x t1) Q.
Proof using.
  introv M. applys seval_step.
  { do 2 esplit. constructor. }
  { introv R. inverts R. { applys seval_val. applys M. } }
Qed.

Lemma seval_fix : forall s f x t1 Q,
  Q (val_fix f x t1) s ->
  seval s (trm_fix f x t1) Q.
Proof using.
  introv M. applys seval_step.
  { do 2 esplit. constructor. }
  { introv R. inverts R. { applys seval_val. applys M. } }
Qed.

Lemma seval_app_fun : forall s x v1 v2 t1 Q,
  v1 = val_fun x t1 ->
  seval s (subst x v2 t1) Q ->
  seval s (trm_app v1 v2) Q.
Proof using.
  introv E M. applys seval_step.
  { do 2 esplit. applys* step_app_fun. }
  { introv R. invert R; try solve [intros; false | introv R; inverts R].     introv -> -> -> -> -> R. inverts E. applys M. }
Qed.

Lemma seval_app_fix : forall s f x v1 v2 t1 Q,
  v1 = val_fix f x t1 ->
  seval s (subst x v2 (subst f v1 t1)) Q ->
  seval s (trm_app v1 v2) Q.
Proof using.
  introv E M. applys seval_step.
  { do 2 esplit. applys* step_app_fix. }
  { introv R. invert R; try solve [intros; false | introv R; inverts R].     introv -> -> -> -> -> R. inverts E. applys M. }
Qed.

Lemma seval_seq : forall s t1 t2 Q1 Q,
  seval s t1 Q1 ->
  (forall s1 v1, Q1 v1 s1 -> seval s1 t2 Q) ->
  seval s (trm_seq t1 t2) Q.
Proof using.
  introv M1 M2. gen_eq Q1': Q1.
  induction M1; intros; subst.
  { apply seval_step.
    { do 2 esplit. applys step_seq. }
    { introv R. inverts R as R'. { inverts R'. } applys* M2. } }
  { rename t into t1, H1 into IH.
    destruct H as (s'&t'&RE). applys seval_step.
    { do 2 esplit. constructors. applys RE. }
    { introv R. inverts R as R'.
      { applys* IH R' M2. }
      { false. inverts RE. } } }
Qed.

Lemma seval_let : forall s x t1 t2 Q1 Q,
  seval s t1 Q1 ->
  (forall s1 v1, Q1 v1 s1 -> seval s1 (subst x v1 t2) Q) ->
  seval s (trm_let x t1 t2) Q.
Proof using.
  introv M1 M2. gen_eq Q1': Q1.
  induction M1; intros; subst.
  { apply seval_step.
    { do 2 esplit. applys step_let. }
    { introv R. inverts R as R'. { inverts R'. } applys* M2. } }
  { rename t into t1, H1 into IH.
    destruct H as (s'&t'&RE). applys seval_step.
    { do 2 esplit. constructors. applys RE. }
    { introv R. inverts R as R'.
      { applys* IH R' M2. }
      { false. inverts RE. } } }
Qed.

Lemma seval_app_arg1 : forall t1 t2 Q1 s1 Q,
  seval s1 t1 Q1 ->
  (forall v1 s2, Q1 v1 s2 -> seval s2 (v1 t2) Q) ->
  seval s1 (t1 t2) Q.
Proof using.
  introv M1 M2. gen_eq Q1': Q1.
  induction M1; intros; subst.
  { applys* M2. }
  { rename t into t1, H1 into IH.
    destruct H as (s'&t'&RE). applys seval_step.
    { do 2 esplit. applys step_app_arg1. applys RE. }
    { introv R. inverts R as R'; try solve [inverts RE]; try false_step.
      { applys* IH R'. } } }
Qed.

Lemma seval_app_arg2 : forall v1 t2 Q1 s1 Q,
  seval s1 t2 Q1 ->
  (forall v2 s2, Q1 v2 s2 -> seval s2 (v1 v2) Q) ->
  seval s1 (v1 t2) Q.
Proof using.
  introv M1 M2. gen_eq Q1': Q1.
  induction M1; intros; subst.
  { applys* M2. }
  { rename t into t1, H1 into IH.
    destruct H as (s'&t'&RE). applys seval_step.
    { do 2 esplit. applys step_app_arg2. applys RE. }
    { introv R. inverts R as R'; try solve [inverts RE]; try false_step.
      { applys* IH R'. } } }
Qed.

Lemma seval_if : forall s b t1 t2 Q,
  seval s (if b then t1 else t2) Q ->
  seval s (trm_if b t1 t2) Q.
Proof using.
  introv M. applys seval_step.
  { do 2 esplit. constructors*. }
  { introv R. inverts R; tryfalse. { applys M. } }
Qed.

Lemma seval_of_eval : forall s t Q,
  eval s t Q ->
  seval s t Q.
Proof using.
  introv M. induction M.
  { applys* seval_val. }
  { applys* seval_fun. }
  { applys* seval_fix. }
  { applys* seval_app_arg1. }
  { applys* seval_app_arg2. }
  { applys* seval_app_fun. }
  { applys* seval_app_fix. }
  { applys* seval_seq. }
  { applys* seval_let. }
  { applys* seval_if. }
  { rename H into HE, H0 into K. unfolds purepostin.
    applys seval_step.
    { inverts HE; try solve [do 2 esplit; constructor; eauto].
      { exists s 0. applys step_rand. math. } }
    { introv R. inverts R; try false_step; inverts HE; applys* seval_val. } }
   { rename H into HE, H0 into K. unfolds purepostin.
    applys seval_step.
    { inverts HE; try solve [do 2 esplit; constructor; eauto]. }
    { introv R. inverts R; do 2 (try inverts_if_head step); inverts HE; applys* seval_val.
      (* alternative: inverts HE; inverts R; try false_step; applys* seval_val. *)

다른 증명: inverts HE; inverts R; try false_step; applys* seval_val.
      { math_rewrite (p2 = p3). { applys eq_nat_of_eq_int. math. } eauto. } } }
  { applys seval_step.
    { forwards~ (p&D&N): (exists_fresh null s).
      do 2 esplit. applys* step_ref. }
    { introv R. do 2 (try inverts_if_head step). applys* seval_val. } }
  { applys seval_step.
    { do 2 esplit. applys* step_get. }
    { introv R. do 2 (try inverts_if_head step). applys* seval_val. } }
  { applys seval_step.
    { do 2 esplit. applys* step_set. }
    { introv R. do 3 (try inverts_if_head step). applys* seval_val. } }
  { applys seval_step.
    { do 2 esplit. applys* step_free. }
    { introv R. do 2 (try inverts_if_head step). applys* seval_val. } }
Qed.

(** Final soundness theorem with respect to the small-step semantics. *)

작은 단계 의미론에 대한 최종 건전성 정리다.

Lemma triple_sound : forall t H Q,
  triple t H Q ->
  forall s, H s -> terminates s t /\ safe s t /\ correct s t Q.
Proof using.
  introv M Hs. specializes M Hs. lets M': seval_of_eval M. splits.
  { applys* seval_terminates. }
  { applys* seval_safe. }
  { applys* seval_correct. }
Qed.

(* ================================================================= *)
(** ** Structural Properties of the [eval] Predicate *)

** 술어 [eval]의 구조적 성질

Section EvalProp.
Hint Constructors eval.

(** Covariance property *)

공변성


-/

theorem eval_conseq {s t P} (e : Eval s t P) {Q : Post} (w : qimpl P Q) : Eval s t Q := by
  induction e generalizing Q with
  | val hv => exact .val (w _ _ hv)
  | fn hv => exact .fn (w _ _ hv)
  | fixpoint hv => exact .fixpoint (w _ _ hv)
  | appLeft notVal first _ _ ih => exact .appLeft notVal first (fun v s hs => ih v s hs w)
  | appRight notVal first _ _ ih => exact .appRight notVal first (fun v s hs => ih v s hs w)
  | appFn _ ih => exact .appFn (ih w)
  | appFix _ ih => exact .appFix (ih w)
  | seq first _ _ ih => exact .seq first (fun v s hs => ih v s hs w)
  | letIn first _ _ ih => exact .letIn first (fun v s hs => ih v s hs w)
  | ite b _ ih => exact .ite b (ih w)
  | unop op post => exact .unop op (fun v hv => w _ _ (post v hv))
  | binop op post => exact .binop op (fun v hv => w _ _ (post v hv))
  | ref post => exact .ref (fun p fresh => w _ _ (post p fresh))
  | get mem post => exact .get mem (w _ _ post)
  | set mem post => exact .set mem (w _ _ post)
  | free mem post => exact .free mem (w _ _ post)

/-
Lemma eval_conseq : forall s t Q1 Q2,
  eval s t Q1 ->
  Q1 ===> Q2 ->
  eval s t Q2.
Proof using.
  introv M W.
  asserts W': (forall v h, Q1 v h -> Q2 v h). { auto. } clear W.
  induction M; try solve [ constructors* ].
  { applys* eval_unop. unfolds* purepostin. }
  { applys* eval_binop. unfolds* purepostin. }
Qed.

(** Frame property *)

프레임 성질

Lemma eval_frame : forall h1 h2 t Q,
  eval h1 t Q ->
  Fmap.disjoint h1 h2 ->
  eval (h1 \u h2) t (Q \*+ (= h2)).
Proof using.
  introv M HD. gen h2. induction M; intros;
    try solve [ hint hstar_intro; constructors* ].
  { rename M into M1, H into M2, IHM into IH1, H1 into IH2.
    specializes IH1 HD. applys* eval_app_arg1 IH1. introv HK.
    lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
  { rename M into M1, H into M2, IHM into IH1, H1 into IH2.
    specializes IH1 HD. applys* eval_app_arg2 IH1. introv HK.
    lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
  { rename M into M1, H into M2, IHM into IH1, H0 into IH2.
    specializes IH1 HD. applys eval_seq IH1. introv HK.
    lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
  { rename M into M1, H into M2, IHM into IH1, H0 into IH2.
    specializes IH1 HD. applys eval_let IH1. introv HK.
    lets (h1'&h2'&K1'&K2'&KD&KU): hstar_inv HK. subst. applys* IH2. }
  { applys* eval_unop. unfolds* purepostin. introv Hv. applys* hstar_intro. }
  { applys* eval_binop. unfolds* purepostin. introv Hv. applys* hstar_intro. }
  { rename H into M. applys eval_ref. intros p Hp.
    rewrite Fmap.indom_union_eq in Hp. rew_logic in Hp. destruct Hp as [Hp1 Hp2].
    rewrite* Fmap.update_union_not_r. applys hstar_intro.
    { applys* M. } { auto. } { applys* Fmap.disjoint_update_not_r. } }
  { applys eval_get. { rewrite* Fmap.indom_union_eq. }
    { rewrite* Fmap.read_union_l. applys* hstar_intro. } }
  { applys eval_set. { rewrite* Fmap.indom_union_eq. }
    { rewrite* Fmap.update_union_l. applys hstar_intro.
      { auto. } { auto. } { applys* Fmap.disjoint_update_l. } } }
  { applys eval_free. { rewrite* Fmap.indom_union_eq. }
    { rewrite* Fmap.remove_disjoint_union_l. applys hstar_intro.
      { auto. } { auto. } { applys* Fmap.disjoint_remove_l. } } }
Qed.

End EvalProp.

(* ================================================================= *)
(** ** Structural Rules *)

** 구조 규칙

(** Consequence and frame rule. *)

귀결 규칙과 프레임 규칙


-/

theorem triple_conseq {t : Trm} {P P' : Hprop} {Q Q' : Post} (pre : himpl P P')
    (ht : triple t P' Q') (post : qimpl Q' Q) : triple t P Q :=
  fun s hs => eval_conseq (ht s (pre s hs)) post

theorem triple_hpure (t : Trm) (p : Prop) (P : Hprop) (Q : Post)
    (run : p → triple t P Q) : triple t (hstar (hpure p) P) Q := by
  intro s hs
  obtain ⟨hp, hP⟩ := (hstar_pure_l _ _ _).mp hs
  exact run hp s hP

theorem triple_hexists (t : Trm) (J : α → Hprop) (Q : Post)
    (run : ∀ x, triple t (J x) Q) : triple t (hexists J) Q := by
  rintro s ⟨x, hx⟩
  exact run x s hx

theorem triple_hforall (t : Trm) (J : α → Hprop) (x : α) (Q : Post)
    (run : triple t (J x) Q) : triple t (hforall J) Q :=
  fun s hs => run s (hs x)

/-
Lemma triple_conseq : forall t H' Q' H Q,
  triple t H' Q' ->
  H ==> H' ->
  Q' ===> Q ->
  triple t H Q.
Proof using. unfolds triple. introv M MH MQ HF. applys* eval_conseq. Qed.

Lemma triple_frame : forall t H Q H',
  triple t H Q ->
  triple t (H \* H') (Q \*+ H').
Proof.
  introv M. intros h HF. lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
  subst. specializes M M1. applys eval_conseq.
  { applys eval_frame M MD. } { xsimpl. intros h' ->. applys M2. }
Qed.

(** Extraction Rules *)

추출 규칙

Lemma triple_hpure : forall t (P:Prop) H Q,
  (P -> triple t H Q) ->
  triple t (\[P] \* H) Q.
Proof using.
  introv M. intros h (h1&h2&M1&M2&D&U). destruct M1 as (M1&HP).
  lets E: hempty_inv HP. subst. rewrite Fmap.union_empty_l. applys~ M.
Qed.

Lemma triple_hexists : forall t (A:Type) (J:A->hprop) Q,
  (forall (x:A), triple t (J x) Q) ->
  triple t (hexists J) Q.
Proof using. introv M. intros h (x&Hh). applys M Hh. Qed.

Lemma triple_hforall : forall t (A:Type) (x:A) (J:A->hprop) Q,
  triple t (J x) Q ->
  triple t (hforall J) Q.
Proof using. introv M. applys* triple_conseq M. applys hforall_specialize. Qed.

Lemma triple_hwand_hpure_l : forall t (P:Prop) H Q,
  P ->
  triple t H Q ->
  triple t (\[P] \-* H) Q.
Proof using. introv HP M. applys* triple_conseq M. rewrite* hwand_hpure_l. Qed.

(** A corollary of [triple_hpure] useful for the course *)

본문에서 유용하게 쓰는 [triple_hpure]의 따름정리

Parameter triple_hpure' : forall t (P:Prop) Q,
  (P -> triple t \[] Q) ->
  triple t \[P] Q.

(** Heap-naming rule *)

힙에 이름 붙이기 규칙

Lemma triple_named_heap : forall t H Q,
  (forall h, H h -> triple t (= h) Q) ->
  triple t H Q.
Proof using. introv M Hs. applys M Hs. auto. Qed.

(** Combined and ramified rules. *)

결합 규칙과 분기 프레임 규칙

Lemma triple_conseq_frame : forall H2 H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* H2 ->
  Q1 \*+ H2 ===> Q ->
  triple t H Q.
Proof using.
  introv M WH WQ. applys triple_conseq WH WQ. applys triple_frame M.
Qed.

Lemma triple_ramified_frame : forall H1 Q1 t H Q,
  triple t H1 Q1 ->
  H ==> H1 \* (Q1 \--* Q) ->
  triple t H Q.
Proof using.
  introv M W. applys triple_conseq_frame (Q1 \--* Q) M W.
  { rewrite~ <- qwand_equiv. }
Qed.

(* ================================================================= *)
(** ** Rules for Terms *)

** 항에 대한 규칙

Lemma triple_eval_like : forall t1 t2 H Q,
  eval_like t1 t2 ->
  triple t1 H Q ->
  triple t2 H Q.
Proof using. introv E M1 Hv. applys* E. Qed.

Lemma triple_val : forall v H Q,
  H ==> Q v ->
  triple (trm_val v) H Q.
Proof using. introv M Hs. applys* eval_val. Qed.

Lemma triple_val_minimal : forall v,
  triple (trm_val v) \[] (fun r => \[r = v]).
Proof using. intros. applys triple_val. xsimpl*. Qed.

Lemma triple_fun : forall x t1 H Q,
  H ==> Q (val_fun x t1) ->
  triple (trm_fun x t1) H Q.
Proof using. introv M Hs. applys* eval_fun. Qed.

Lemma triple_fix : forall f x t1 H Q,
  H ==> Q (val_fix f x t1) ->
  triple (trm_fix f x t1) H Q.
Proof using. introv M Hs. applys* eval_fix. Qed.

Lemma triple_seq : forall t1 t2 H Q H1,
  triple t1 H (fun v => H1) ->
  triple t2 H1 Q ->
  triple (trm_seq t1 t2) H Q.
Proof using. introv M1 M2 Hs. applys* eval_seq. Qed.

Lemma triple_let : forall x t1 t2 Q1 H Q,
  triple t1 H Q1 ->
  (forall v1, triple (subst x v1 t2) (Q1 v1) Q) ->
  triple (trm_let x t1 t2) H Q.
Proof using. introv M1 M2 Hs. applys* eval_let. Qed.

Lemma triple_let_val : forall x v1 t2 H Q,
  triple (subst x v1 t2) H Q ->
  triple (trm_let x v1 t2) H Q.
Proof using.
  introv M. applys triple_let (fun v => \[v = v1] \* H).
  { applys triple_val. xsimpl*. }
  { intros v. applys triple_hpure. intros ->. applys M. }
Qed.

Lemma triple_if : forall (b:bool) t1 t2 H Q,
  triple (if b then t1 else t2) H Q ->
  triple (trm_if b t1 t2) H Q.
Proof using. introv M Hs. applys* eval_if. Qed.

Lemma triple_app_fun : forall x v1 v2 t1 H Q,
  v1 = val_fun x t1 ->
  triple (subst x v2 t1) H Q ->
  triple (trm_app v1 v2) H Q.
Proof using. introv E M Hs. applys* eval_app_fun. Qed.

Lemma triple_app_fun_direct : forall x v2 t1 H Q,
  triple (subst x v2 t1) H Q ->
  triple (trm_app (val_fun x t1) v2) H Q.
Proof using. introv M. applys* triple_app_fun. Qed.

Lemma triple_app_fix : forall v1 v2 f x t1 H Q,
  v1 = val_fix f x t1 ->
  triple (subst x v2 (subst f v1 t1)) H Q ->
  triple (trm_app v1 v2) H Q.
Proof using. introv E M Hs. applys* eval_app_fix. Qed.

Lemma triple_app_fix_direct : forall v2 f x t1 H Q,
  f <> x ->
  triple (subst x v2 (subst f (val_fix f x t1) t1)) H Q ->
  triple (trm_app (val_fix f x t1) v2) H Q.
Proof using. introv N M. applys* triple_app_fix. Qed.

(* ================================================================= *)
(** ** Rules for Heap-Manipulating Primitive Operations *)

** 힙을 다루는 기본 연산의 규칙

Lemma triple_ref : forall v,
  triple (val_ref v)
    \[]
    (fun r => \exists p, \[r = val_loc p] \* p ~~> v).
Proof using.
  intros. intros s1 K. applys eval_ref. intros p D.
  lets ->: hempty_inv K. rewrite Fmap.update_empty.
  applys hexists_intro p. rewrite hstar_hpure_l. split*.
  applys hsingle_intro.
Qed.

Lemma triple_get : forall v p,
  triple (val_get p)
    (p ~~> v)
    (fun r => \[r = v] \* (p ~~> v)).
Proof using.
  intros. intros s K. lets ->: hsingle_inv K.
  applys eval_get.
  { applys* Fmap.indom_single. }
  { rewrite hstar_hpure_l. split*. rewrite* Fmap.read_single. }
Qed.

Lemma triple_set : forall w p v,
  triple (val_set (val_loc p) v)
    (p ~~> w)
    (fun r => \[r = val_unit] \* (p ~~> v)).
Proof using.
  intros. intros s1 K. lets ->: hsingle_inv K. lets Hp: indom_single p v.
  applys eval_set.
  { applys* Fmap.indom_single. }
  { rewrite hstar_hpure_l. split*. rewrite Fmap.update_single. applys hsingle_intro. }
Qed.

Lemma triple_free' : forall p v,
  triple (val_free (val_loc p))
    (p ~~> v)
    (fun r => \[r = val_unit]).
Proof using.
  intros. intros s1 K. lets ->: hsingle_inv K. lets Hp: indom_single p v.
  applys eval_free.
  { applys* Fmap.indom_single. }
  { rewrite* Fmap.remove_single. applys* hpure_intro. }
Qed.

Lemma triple_free : forall p v,
  triple (val_free (val_loc p))
    (p ~~> v)
    (fun r => \[]).
Proof using. intros. applys triple_conseq triple_free'; xsimpl*. Qed.

(* ================================================================= *)
(** ** Rules for Other Primitive Operations *)

** 나머지 기본 연산의 규칙

Lemma triple_unop' : forall op v1 (P:val->Prop) Q, (* DEPRECATED? *)

더는 사용하지 않는 규칙인가?
  evalunop op v1 P ->
  (forall v, P v -> Q v Fmap.empty) -> (* purepostin heap_empty P Q ->*)
  triple (op v1) \[] Q.
Proof using.
  introv M R Hs. lets ->: hempty_inv Hs. applys eval_unop M. hnfs*.
Qed.

Lemma triple_binop' : forall op v1 v2 (P:val->Prop) Q, (* DEPRECATED? *)

더는 사용하지 않는 규칙인가?
  evalbinop op v1 v2 P ->
  (forall v, P v -> Q v Fmap.empty) ->
  triple (op v1 v2) \[] Q.
Proof using.
  introv M R Hs. lets ->: hempty_inv Hs. applys eval_binop M. hnfs*.
Qed.

Lemma triple_unop : forall op v1 (P:val->Prop),
  evalunop op v1 P ->
  triple (op v1) \[] (fun r => \[P r]).
Proof using.
  introv M Hs. lets ->: hempty_inv Hs.
  applys eval_conseq (fun v s => P v /\ s = Fmap.empty).
  { applys* eval_unop M. hnfs*. }
  { intros v s (?&->). applys* hpure_intro. }
Qed.

Lemma triple_binop : forall op v1 v2 (P:val->Prop),
  evalbinop op v1 v2 P ->
  triple (op v1 v2) \[] (fun r => \[P r]).
Proof using.
  introv M Hs. lets ->: hempty_inv Hs.
  applys eval_conseq (fun v s => P v /\ s = Fmap.empty).
  { applys* eval_binop M. hnfs*. }
  { intros v s (?&->). applys* hpure_intro. }
Qed.

Lemma triple_add : forall n1 n2,
  triple (val_add n1 n2)
    \[]
    (fun r => \[r = val_int (n1 + n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_add. Qed.

Lemma triple_div : forall n1 n2,
  n2 <> 0 ->
  triple (val_div n1 n2)
    \[]
    (fun r => \[r = val_int (Z.quot n1 n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_div. Qed.

Lemma triple_rand : forall n,
  n > 0 ->
  triple (val_rand n)
    \[]
    (fun r => \[exists n1, r = val_int n1 /\ 0 <= n1 < n]).
Proof using. intros. applys* triple_unop. applys* evalunop_rand. Qed.

Lemma triple_neg : forall (b1:bool),
  triple (val_neg b1)
    \[]
    (fun r => \[r = val_bool (neg b1)]).
Proof using. intros. applys* triple_unop. applys* evalunop_neg. Qed.

Lemma triple_opp : forall n1,
  triple (val_opp n1)
    \[]
    (fun r => \[r = val_int (- n1)]).
Proof using. intros. applys* triple_unop. applys* evalunop_opp. Qed.

Lemma triple_eq : forall v1 v2,
  triple (val_eq v1 v2)
    \[]
    (fun r => \[r = isTrue (v1 = v2)]).
Proof using. intros. applys* triple_binop. applys evalbinop_eq. Qed.

Lemma triple_neq : forall v1 v2,
  triple (val_neq v1 v2)
    \[]
    (fun r => \[r = isTrue (v1 <> v2)]).
Proof using. intros. applys* triple_binop. applys evalbinop_neq. Qed.

Lemma triple_sub : forall n1 n2,
  triple (val_sub n1 n2)
    \[]
    (fun r => \[r = val_int (n1 - n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_sub. Qed.

Lemma triple_mul : forall n1 n2,
  triple (val_mul n1 n2)
    \[]
    (fun r => \[r = val_int (n1 * n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_mul. Qed.

Lemma triple_mod : forall n1 n2,
  n2 <> 0 ->
  triple (val_mod n1 n2)
    \[]
    (fun r => \[r = val_int (Z.rem n1 n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_mod. Qed.

Lemma triple_le : forall n1 n2,
  triple (val_le n1 n2)
    \[]
    (fun r => \[r = isTrue (n1 <= n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_le. Qed.

Lemma triple_lt : forall n1 n2,
  triple (val_lt n1 n2)
    \[]
    (fun r => \[r = isTrue (n1 < n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_lt. Qed.

Lemma triple_ge : forall n1 n2,
  triple (val_ge n1 n2)
    \[]
    (fun r => \[r = isTrue (n1 >= n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_ge. Qed.

Lemma triple_gt : forall n1 n2,
  triple (val_gt n1 n2)
    \[]
    (fun r => \[r = isTrue (n1 > n2)]).
Proof using. intros. applys* triple_binop. applys* evalbinop_gt. Qed.

Lemma triple_ptr_add : forall p n,
  p + n >= 0 ->
  triple (val_ptr_add p n)
    \[]
    (fun r => \[r = val_loc (abs (p + n))]).
Proof using.
  intros. applys* triple_binop. applys* evalbinop_ptr_add.
  { rewrite~ abs_nonneg. }
Qed.

Lemma triple_ptr_add_nat : forall p (f:nat),
  triple (val_ptr_add p f)
    \[]
    (fun r => \[r = val_loc (p+f)%nat]).
Proof using.
  intros. applys triple_conseq triple_ptr_add. { math. } { xsimpl. }
  { xsimpl. intros. subst. fequals.
    applys eq_nat_of_eq_int. rewrite abs_nonneg; math. }
Qed.

(* ----------------------------------------------------------------- *)
(** *** Structural Rule for [wp] *)

*** [wp]의 구조 규칙

(** Definition of [wp] *)

[wp]의 정의

Definition wp (t:trm) (Q:val->hprop) : hprop :=
  fun s => eval s t Q.

(** Equivalence between [wp] and [triple] *)

[wp]와 [triple] 사이의 동치

Lemma wp_equiv : forall t H Q,
  (H ==> wp t Q) <-> (triple t H Q).
Proof using. intros. unfold wp, triple. iff*. Qed.

(** Consequence rule for [wp]. *)

[wp]의 귀결 규칙

Lemma wp_conseq : forall t Q1 Q2,
  Q1 ===> Q2 ->
  wp t Q1 ==> wp t Q2.
Proof using. unfold wp. introv M. intros s Hs. applys* eval_conseq. Qed.

(** Frame rule for [wp]. *)

[wp]의 프레임 규칙

Lemma wp_frame : forall t H Q,
  (wp t Q) \* H ==> wp t (Q \*+ H).
Proof using.
  intros. unfold wp. intros h HF.
  lets (h1&h2&M1&M2&MD&MU): hstar_inv (rm HF).
  subst. applys eval_conseq.
  { applys eval_frame M1 MD. }
  { xsimpl. intros h' ->. applys M2. }
Qed.

(** Corollaries, including ramified frame rule. *)

분기 프레임 규칙을 포함한 따름정리

Lemma wp_ramified : forall t Q1 Q2,
  (wp t Q1) \* (Q1 \--* Q2) ==> (wp t Q2).
Proof using.
  intros. applys himpl_trans.
  { applys wp_frame. }
  { applys wp_conseq. xsimpl. }
Qed.

Lemma wp_conseq_frame : forall t H Q1 Q2,
  Q1 \*+ H ===> Q2 ->
  (wp t Q1) \* H ==> (wp t Q2).
Proof using.
  introv M. rewrite <- qwand_equiv in M. xchange M. applys wp_ramified.
Qed.

Lemma wp_ramified_trans : forall t H Q1 Q2,
  H ==> (wp t Q1) \* (Q1 \--* Q2) ->
  H ==> (wp t Q2).
Proof using. introv M. xchange M. applys wp_ramified. Qed.

(* ----------------------------------------------------------------- *)
(** *** Weakest-Precondition Style Reasoning Rules for Terms. *)

*** 최약 사전 조건 방식으로 쓴 항의 추론 규칙

Lemma wp_eval_like : forall t1 t2 Q,
  eval_like t1 t2 ->
  wp t1 Q ==> wp t2 Q.
Proof using. introv E Hs. applys* E Hs. Qed.

Lemma wp_val : forall v Q,
  Q v ==> wp (trm_val v) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_val. Qed.

Lemma wp_fun : forall x t Q,
  Q (val_fun x t) ==> wp (trm_fun x t) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_fun. Qed.

Lemma wp_fix : forall f x t Q,
  Q (val_fix f x t) ==> wp (trm_fix f x t) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_fix. Qed.

Lemma wp_app_fun : forall x v1 v2 t1 Q,
  v1 = val_fun x t1 ->
  wp (subst x v2 t1) Q ==> wp (trm_app v1 v2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_app_fun. Qed.

Lemma wp_app_fix : forall f x v1 v2 t1 Q,
  v1 = val_fix f x t1 ->
  wp (subst x v2 (subst f v1 t1)) Q ==> wp (trm_app v1 v2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_app_fix. Qed.

Lemma wp_seq : forall t1 t2 Q,
  wp t1 (fun r => wp t2 Q) ==> wp (trm_seq t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_seq. Qed.

Lemma wp_let : forall x t1 t2 Q,
  wp t1 (fun v => wp (subst x v t2) Q) ==> wp (trm_let x t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_let. Qed.

Lemma wp_if : forall b t1 t2 Q,
  wp (if b then t1 else t2) Q ==> wp (trm_if b t1 t2) Q.
Proof using. unfold wp. intros. intros h K. applys* eval_if. Qed.

Lemma wp_if_case : forall b t1 t2 Q,
  (if b then wp t1 Q else wp t2 Q) ==> wp (trm_if b t1 t2) Q.
Proof using. intros. applys himpl_trans_r wp_if. case_if~. Qed.

(* ################################################################# *)
(** * WP Generator *)

* 최약 사전 조건 생성기

(** This section defines a "weakest-precondition style characteristic
     formula generator". This technology adapts the technique of
     "characteristic formulae" (originally developed in CFML 1.0)
     to produce weakest preconditions. (The formulae, their manipulation,
     and their correctness proofs are simpler in wp-style.)

이 절에서는 ‘최약 사전 조건 방식의 특성 공식 생성기’를 정의한다. CFML 1.0에서 처음 개발된 특성
공식 기법을 응용해 최약 사전 조건을 생성한다. 이 방식에서는 공식 자체와 공식을 다루는 방법,
올바름 증명이 더 간단해진다.

    The goal of the section is to define a function [wpgen t], recursively
    over the structure of [t], such that [wpgen t Q] entails [wp t Q].
    Unlike [wp t Q], which is defined semantically, [wpgen t Q] is defined
    following the syntax of [t].

이 절의 목표는 [wpgen t Q]가 [wp t Q]를 함의하도록 [t]의 구조에 대한 재귀 함수 [wpgen t]를
정의하는 것이다. [wp t Q]는 의미론으로 정의하지만 [wpgen t Q]는 [t]의 구문을 따라 정의한다.

    Technically, we define [wpgen E t], where [E] is a list of bindings,
    to compute a formula that entails [wp (isubst E t)], where [isubst E t]
    denotes the iterated substitution of bindings from [E] inside [t]. *)

구체적으로는 바인딩 목록 [E]를 받아 [wp (isubst E t)]를 함의하는 공식을 계산하는 [wpgen E t]를
정의한다. [isubst E t]는 [E]의 바인딩을 [t] 안에 차례로 치환한 항이다.

(* ================================================================= *)
(** ** Definition of Context as List of Bindings *)

** 문맥을 바인딩 목록으로 정의하기

(** In order to define a structurally recursive and relatively
    efficient characteristic formula generator, we need to introduce
    contexts, that essentially serve to apply substitutions lazily. *)

구조적 재귀로 동작하면서도 비교적 효율적인 특성 공식 생성기를 정의하기 위해 문맥을 도입한다.
문맥은 치환을 꼭 필요할 때까지 미루는 역할을 한다.

Open Scope liblist_scope.

(** A context is an association list from variables to values. *)

문맥은 변수를 값에 대응시키는 연관 리스트다.

Definition ctx : Type := list (var*val).

(** [lookup x E] returns [Some v] if [x] is bound to a value [v],
    and [None] otherwise. *)

[lookup x E]는 [x]가 값 [v]에 바인딩되어 있으면 [Some v]를, 그렇지 않으면 [None]을 반환한다.

Fixpoint lookup (x:var) (E:ctx) : option val :=
  match E with
  | nil => None
  | (y,v)::E1 => if var_eq x y
                   then Some v
                   else lookup x E1
  end.

(** [rem x E] denotes the removal of bindings on [x] from [E]. *)

[rem x E]는 [E]에서 [x]에 대한 바인딩을 모두 제거한 문맥이다.

Fixpoint rem (x:var) (E:ctx) : ctx :=
  match E with
  | nil => nil
  | (y,v)::E1 =>
      let E1' := rem x E1 in
      if var_eq x y then E1' else (y,v)::E1'
  end.

(** [ctx_disjoint E1 E2] asserts that the two contexts have disjoint
    domains. *)

[ctx_disjoint E1 E2]는 두 문맥의 정의역이 서로소라는 뜻이다.

Definition ctx_disjoint (E1 E2:ctx) : Prop :=
  forall x v1 v2, lookup x E1 = Some v1 -> lookup x E2 = Some v2 -> False.

(** [ctx_equiv E1 E2] asserts that the two contexts bind same
    keys to same values. *)

[ctx_equiv E1 E2]는 두 문맥이 같은 키를 같은 값에 대응시킨다는 뜻이다.

Definition ctx_equiv (E1 E2:ctx) : Prop :=
  forall x, lookup x E1 = lookup x E2.

(** Basic properties of context operations follow. *)

이어서 문맥 연산의 기본 성질을 살펴본다.

Section CtxOps.

Lemma lookup_app : forall E1 E2 x,
  lookup x (E1 ++ E2) = match lookup x E1 with
                         | None => lookup x E2
                         | Some v => Some v
                         end.
Proof using.
  introv. induction E1 as [|(y,w) E1']; rew_list; simpl; intros.
  { auto. } { case_var~. }
Qed.

Lemma lookup_rem : forall x y E,
  lookup x (rem y E) = If x = y then None else lookup x E.
Proof using.
  intros. induction E as [|(z,v) E'].
  { simpl. case_var~. }
  { simpl. case_var~; simpl; case_var~. }
Qed.

Lemma rem_app : forall x E1 E2,
  rem x (E1 ++ E2) = rem x E1 ++ rem x E2.
Proof using.
  intros. induction E1 as [|(y,w) E1']; rew_list; simpl. { auto. }
  { case_var~. { rew_list. fequals. } }
Qed.

Lemma ctx_equiv_rem : forall x E1 E2,
  ctx_equiv E1 E2 ->
  ctx_equiv (rem x E1) (rem x E2).
Proof using.
  introv M. unfolds ctx_equiv. intros y.
  do 2 rewrite lookup_rem. case_var~.
Qed.

Lemma ctx_disjoint_rem : forall x E1 E2,
  ctx_disjoint E1 E2 ->
  ctx_disjoint (rem x E1) (rem x E2).
Proof using.
  introv D. intros y v1 v2 K1 K2. rewrite lookup_rem in *.
  case_var~. applys* D K1 K2.
Qed.

Lemma ctx_disjoint_equiv_app : forall E1 E2,
  ctx_disjoint E1 E2 ->
  ctx_equiv (E1 ++ E2) (E2 ++ E1).
Proof using.
  introv D. intros x. do 2 rewrite~ lookup_app.
  case_eq (lookup x E1); case_eq (lookup x E2); auto.
  { intros v2 K2 v1 K1. false* D. }
Qed.

End CtxOps.

(* ================================================================= *)
(** ** Multi-Substitution *)

** 다중 치환

(* ----------------------------------------------------------------- *)
(** *** Definition of Multi-Substitution *)

*** 다중 치환의 정의

(** The specification of the characteristic formula generator is expressed
    using the multi-substitution function, which substitutes a list of
    bindings inside a term. *)

특성 공식 생성기의 명세를 기술할 때는 다중 치환 함수를 쓴다. 이 함수는 바인딩 목록을 받아 항에
나타나는 각 변수를 목록에서 대응하는 값으로 치환한다.

Fixpoint isubst (E:ctx) (t:trm) : trm :=
  match t with
  | trm_val v =>
       v
  | trm_var x =>
       match lookup x E with
       | None => t
       | Some v => v
       end
  | trm_fun x t1 =>
       trm_fun x (isubst (rem x E) t1)
  | trm_fix f x t1 =>
       trm_fix f x (isubst (rem x (rem f E)) t1)
  | trm_if t0 t1 t2 =>
       trm_if (isubst E t0) (isubst E t1) (isubst E t2)
  | trm_seq t1 t2 =>
       trm_seq (isubst E t1) (isubst E t2)
  | trm_let x t1 t2 =>
       trm_let x (isubst E t1) (isubst (rem x E) t2)
  | trm_app t1 t2 =>
       trm_app (isubst E t1) (isubst E t2)
  end.

(* ----------------------------------------------------------------- *)
(** *** Properties of Multi-Substitution *)

*** 다중 치환의 성질

(** The goal of this entire section is only to establish [isubst_nil]
    and [isubst_rem], which assert:

이 절의 목표는 다음 두 등식을 나타내는 [isubst_nil]과 [isubst_rem]을 증명하는 것이다.

        isubst nil t = t
    and
        isubst ((x,v)::E) t = subst x v (isubst (rem x E) t)
*)

(** [isubst_nil] explains that the empty substitution is the identity. *)

[isubst_nil]은 빈 치환이 항을 그대로 둔다는 뜻이다.

Lemma isubst_nil : forall t,
  isubst nil t = t.
Proof using. intros t. induction t; simpl; fequals. Qed.

(** [subst_eq_isubst_one] relates [subst] and [isubst]. *)

[subst_eq_isubst_one]은 [subst]와 [isubst] 사이의 관계를 나타낸다.

Lemma subst_eq_isubst_one : forall x v t,
  subst x v t = isubst ((x,v)::nil) t.
Proof using.
  intros. induction t; simpl.
  { fequals. }
  { case_var~. }
  { fequals. case_var~. { rewrite~ isubst_nil. } }
  { fequals. case_var; try case_var; simpl; try case_var; try rewrite isubst_nil; auto. }
  { fequals*. }
  { fequals*. }
  { fequals*. case_var~. { rewrite~ isubst_nil. } }
  { fequals*. }
Qed.

(** The next lemma shows that equivalent contexts produce equal
    results for [isubst]. *)

다음 보조정리는 동치인 두 문맥으로 [isubst]를 수행하면 같은 결과가 나온다는 뜻이다.

Lemma isubst_ctx_equiv : forall t E1 E2,
  ctx_equiv E1 E2 ->
  isubst E1 t = isubst E2 t.
Proof using.
  hint ctx_equiv_rem.
  intros t. induction t; introv EQ; simpl; fequals~.
  { rewrite~ EQ. }
Qed.

(** [isubst_app] asserts that [isubst] distribute over concatenation. *)

[isubst_app]은 두 문맥을 이어 붙이는 연산에 대해 [isubst]가 분배된다는 뜻이다.

Lemma isubst_app : forall t E1 E2,
  isubst (E1 ++ E2) t = isubst E2 (isubst E1 t).
Proof using.
  hint ctx_disjoint_rem.
  intros t. induction t; simpl; intros.
  { fequals. }
  { rename v into x. rewrite~ lookup_app.
    case_eq (lookup x E1); introv K1; case_eq (lookup x E2); introv K2; auto.
    { simpl. rewrite~ K2. }
    { simpl. rewrite~ K2. } }
  { fequals. rewrite* rem_app. }
  { fequals. do 2 rewrite* rem_app. }
  { fequals*. }
  { fequals*. }
  { fequals*. { rewrite* rem_app. } }
  { fequals*. }
Qed.

(** [isubst_cons] is a corollary *)

[isubst_cons]는 그 따름정리다.

Lemma isubst_cons : forall x v xvs t,
  isubst ((x,v)::xvs) t = isubst xvs (subst x v t).
Proof using.
  intros. rewrite <- app_cons_one_r. rewrite isubst_app.
  rewrite* <- subst_eq_isubst_one.
Qed.

(** The next lemma asserts that the concatenation order is irrelevant
    in a substitution if the contexts have disjoint domains. *)

다음 보조정리는 두 문맥의 정의역이 서로소라면 어느 쪽을 먼저 이어 붙여도 치환 결과가 같다는
뜻이다.

Lemma isubst_app_swap : forall t E1 E2,
  ctx_disjoint E1 E2 ->
  isubst (E1 ++ E2) t = isubst (E2 ++ E1) t.
Proof using.
  introv D. applys isubst_ctx_equiv. applys~ ctx_disjoint_equiv_app.
Qed.

(** We are ready to derive the second targeted property of [isubst]. *)

이제 [isubst]에 대해 목표로 삼은 두 번째 성질을 유도할 수 있다.

Lemma isubst_rem : forall x v E t,
  isubst ((x, v)::E) t = subst x v (isubst (rem x E) t).
Proof using.
  intros. rewrite subst_eq_isubst_one. rewrite <- isubst_app.
  rewrite isubst_app_swap.
  { applys isubst_ctx_equiv. intros y. rew_list. simpl. rewrite lookup_rem. case_var~. }
  { intros y v1 v2 K1 K2. simpls. rewrite lookup_rem in K1. case_var. }
Qed.

(** A variant useful for [trm_fix] is proved next. *)

이어서 [trm_fix]에 유용한 변형을 증명한다.

Lemma isubst_rem_2 : forall f x vf vx E t,
  isubst ((f,vf)::(x,vx)::E) t = subst x vx (subst f vf (isubst (rem x (rem f E)) t)).
Proof using.
  intros. do 2 rewrite subst_eq_isubst_one. do 2 rewrite <- isubst_app.
  rewrite isubst_app_swap.
  { applys isubst_ctx_equiv. intros y. rew_list. simpl. do 2 rewrite lookup_rem. case_var~. }
  { intros y v1 v2 K1 K2. rew_listx in *. simpls. do 2 rewrite lookup_rem in K1. case_var. }
Qed.

(* ================================================================= *)
(** ** Definition of [wpgen] *)

** [wpgen]의 정의

(** The definition of [wpgen E t] comes next. It depends on a predicate
    called [mkstruct] for handling structural rules, and on one auxiliary
    definition for each term rule. *)

이제 [wpgen E t]를 정의한다. 구조 규칙을 처리하는 술어 [mkstruct]와 항의 각 규칙에 대응하는 보조
정의를 사용한다.

(* ----------------------------------------------------------------- *)
(** *** Definition of [mkstruct] *)

*** [mkstruct]의 정의

(** Let [formula] denote the type of [wp t] and [wpgen t]. *)

[wp t]와 [wpgen t]의 타입을 [formula]라고 하자.

Definition formula := (val -> hprop) -> hprop.

Implicit Type F : formula.

(** [mkstruct F] transforms a formula [F] into one that satisfies structural
    rules of Separation Logic. This predicate transformer enables integrating
    support for the frame rule (and other structural rules), in characteristic
    formulae. *)

[mkstruct F]는 공식 [F]를 분리 논리의 구조 규칙을 만족하는 공식으로 바꾼다. 이 술어 변환기를
통해 특성 공식에 프레임 규칙을 비롯한 구조 규칙을 반영한다.

Definition mkstruct (F:formula) : formula :=
  fun Q => \exists Q', F Q' \* (Q' \--* Q).

Lemma mkstruct_ramified : forall Q1 Q2 F,
  (mkstruct F Q1) \* (Q1 \--* Q2) ==> (mkstruct F Q2).
Proof using. unfold mkstruct. xsimpl. Qed.

Arguments mkstruct_ramified : clear implicits.

Lemma mkstruct_erase : forall Q F,
  F Q ==> mkstruct F Q.
Proof using. unfolds mkstruct. xsimpl. Qed.

Arguments mkstruct_erase : clear implicits.

Lemma mkstruct_conseq : forall F Q1 Q2,
  Q1 ===> Q2 ->
  mkstruct F Q1 ==> mkstruct F Q2.
Proof using.
  introv WQ. unfolds mkstruct. xpull. intros Q. xsimpl Q. xchanges WQ.
Qed.

Lemma mkstruct_frame : forall F H Q,
  (mkstruct F Q) \* H ==> mkstruct F (Q \*+ H).
Proof using.
  intros. unfold mkstruct. xpull. intros Q'. xsimpl Q'.
Qed.

Lemma mkstruct_monotone : forall F1 F2 Q,
  (forall Q, F1 Q ==> F2 Q) ->
  mkstruct F1 Q ==> mkstruct F2 Q.
Proof using.
  introv WF. unfolds mkstruct. xpull. intros Q'. xchange WF. xsimpl Q'.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Definition of Auxiliary Definition for [wpgen] *)

*** [wpgen]의 보조 정의

(** we state auxiliary definitions for [wpgen], one per term construct.
    For simplicity, we here assume the term [t] to be in A-normal form.
    If it is not, the formula generated will be incomplete, that is,
    useless to prove triples about the term [t]. Note that the actual
    generator in CFML2 does support terms that are not in A-normal form. *)

항의 각 구문에 대응하는 [wpgen] 보조 정의를 하나씩 제시한다. 논의를 단순하게 하려고 항 [t]는
A-정규형이라고 가정한다. 이 조건을 만족하지 않으면 생성된 공식은 불완전해져 [t]에 대한 트리플을
증명하는 데 쓸 수 없다. CFML2의 실제 생성기는 A-정규형이 아닌 항도 지원한다.

Definition wpgen_fail : formula := fun Q =>
  \[False].

Definition wpgen_val (v:val) : formula := fun Q =>
  Q v.

Definition wpgen_fun (Fof:val->formula) : formula := fun Q =>
  \forall vf, \[forall vx Q', Fof vx Q' ==> wp (trm_app vf vx) Q'] \-* Q vf.

Definition wpgen_fix (Fof:val->val->formula) : formula := fun Q =>
  \forall vf, \[forall vx Q', Fof vf vx Q' ==> wp (trm_app vf vx) Q'] \-* Q vf.

Definition wpgen_var (E:ctx) (x:var) : formula :=
  match lookup x E with
  | None => wpgen_fail
  | Some v => wpgen_val v
  end.

Definition wpgen_seq (F1 F2:formula) : formula := fun Q =>
  F1 (fun v => F2 Q).

Definition wpgen_let (F1:formula) (F2of:val->formula) : formula := fun Q =>
  F1 (fun v => F2of v Q).

Definition wpgen_if (t:trm) (F1 F2:formula) : formula := fun Q =>
  \exists (b:bool), \[t = trm_val (val_bool b)] \* (if b then F1 Q else F2 Q).

Definition wpgen_if_trm (F0 F1 F2:formula) : formula :=
  wpgen_let F0 (fun v => mkstruct (wpgen_if v F1 F2)).

Definition wpgen_app (t:trm) : formula := fun Q =>
  \exists H, H \* \[triple t H Q].

(* ----------------------------------------------------------------- *)
(** *** Recursive Definition of [wpgen] *)

*** [wpgen]의 재귀적 정의

(** [wpgen E t] is structurally recursive on [t]. Note that this function does
    not recurse through values. Note also that the context [E] gets extended
    when traversing bindings, in the let-binding and the function cases. *)

[wpgen E t]는 [t]의 구조를 따라 재귀한다. 값의 내부로는 재귀하지 않는다. let 바인딩이나 함수의
바인더를 지날 때는 문맥 [E]에 새 바인딩을 추가한다.

Fixpoint wpgen (E:ctx) (t:trm) : formula :=
  mkstruct match t with
  | trm_val v => wpgen_val v
  | trm_var x => wpgen_var E x
  | trm_fun x t1 => wpgen_fun (fun v => wpgen ((x,v)::E) t1)
  | trm_fix f x t1 => wpgen_fix (fun vf v => wpgen ((f,vf)::(x,v)::E) t1)
  | trm_if t0 t1 t2 => wpgen_if (isubst E t0) (wpgen E t1) (wpgen E t2)
  | trm_seq t1 t2 => wpgen_seq (wpgen E t1) (wpgen E t2)
  | trm_let x t1 t2 => wpgen_let (wpgen E t1) (fun v => wpgen ((x,v)::E) t2)
  | trm_app t1 t2 => wpgen_app (isubst E t)
  end.

(* ----------------------------------------------------------------- *)
(** *** Soundness of [wpgen] *)

*** [wpgen]의 건전성

(** [formula_sound t F] asserts that, for any [Q], the Separation Logic
    judgment [triple (F Q) t Q] is valid. In other words, it states that
    [F] is a stronger formula than [wp t].

[formula_sound t F]는 임의의 [Q]에 대해 분리 논리 판단 [triple (F Q) t Q]가 타당하다는 뜻이다.
달리 말하면 [F]가 [wp t]보다 강한 공식이라는 뜻이다.

    The soundness theorem that we are ultimately interested in asserts that
    [formula_sound (isubst E t) (wpgen E t)] holds for any [E] and [t]. *)

최종 건전성 정리는 임의의 [E]와 [t]에 대해 [formula_sound (isubst E t) (wpgen E t)]가 성립한다는
것이다.

Definition formula_sound (t:trm) (F:formula) : Prop :=
  forall Q, F Q ==> wp t Q.

Lemma wp_sound : forall t,
  formula_sound t (wp t).
Proof using. intros. intros Q. applys himpl_refl. Qed.

(** One soundness lemma for [mkstruct]. *)

[mkstruct]에 대한 건전성 보조정리

Lemma mkstruct_wp : forall t,
  mkstruct (wp t) = (wp t).
Proof using.
  intros. applys fun_ext_1. intros Q. applys himpl_antisym.
  { unfold mkstruct. xpull. intros Q'. applys wp_ramified. }
  { applys mkstruct_erase. }
Qed.

Lemma mkstruct_sound : forall t F,
  formula_sound t F ->
  formula_sound t (mkstruct F).
Proof using.
  introv M. unfolds formula_sound. intros Q'.
  rewrite <- mkstruct_wp. applys* mkstruct_monotone M.
Qed.

(** One soundness lemma for each term construct. *)

항의 각 구문에 대한 건전성 보조정리

Lemma wpgen_fail_sound : forall t,
  formula_sound t wpgen_fail.
Proof using. intros. intros Q. unfold wpgen_fail. xpull. Qed.

Lemma wpgen_val_sound : forall v,
  formula_sound (trm_val v) (wpgen_val v).
Proof using. intros. intros Q. unfolds wpgen_val. applys wp_val. Qed.

Lemma wpgen_fun_sound : forall x t1 Fof,
  (forall vx, formula_sound (subst x vx t1) (Fof vx)) ->
  formula_sound (trm_fun x t1) (wpgen_fun Fof).
Proof using.
  introv M. intros Q. unfolds wpgen_fun. applys himpl_hforall_l (val_fun x t1).
  xchange hwand_hpure_l.
  { intros. applys himpl_trans_r. { applys* wp_app_fun. } { applys* M. } }
  { applys wp_fun. }
Qed.

Lemma wpgen_fix_sound : forall f x t1 Fof,
  (forall vf vx, formula_sound (subst x vx (subst f vf t1)) (Fof vf vx)) ->
  formula_sound (trm_fix f x t1) (wpgen_fix Fof).
Proof using.
  introv M. intros Q. unfolds wpgen_fix.
  applys himpl_hforall_l (val_fix f x t1). xchange hwand_hpure_l.
  { intros. applys himpl_trans_r. { applys* wp_app_fix. } { applys* M. } }
  { applys wp_fix. }
Qed.

Lemma wpgen_seq_sound : forall F1 F2 t1 t2,
  formula_sound t1 F1 ->
  formula_sound t2 F2 ->
  formula_sound (trm_seq t1 t2) (wpgen_seq F1 F2).
Proof using.
  introv S1 S2. intros Q. unfolds wpgen_seq. applys himpl_trans_r wp_seq.
  applys himpl_trans S1. applys wp_conseq. intros v. applys S2.
Qed.

Lemma wpgen_let_sound : forall F1 F2of x t1 t2,
  formula_sound t1 F1 ->
  (forall v, formula_sound (subst x v t2) (F2of v)) ->
  formula_sound (trm_let x t1 t2) (wpgen_let F1 F2of).
Proof using.
  introv S1 S2. intros Q. unfolds wpgen_let. applys himpl_trans_r wp_let.
  applys himpl_trans S1. applys wp_conseq. intros v. applys S2.
Qed.

Lemma wpgen_if_sound : forall F1 F2 t0 t1 t2,
  formula_sound t1 F1 ->
  formula_sound t2 F2 ->
  formula_sound (trm_if t0 t1 t2) (wpgen_if t0 F1 F2).
Proof using.
  introv S1 S2. intros Q. unfold wpgen_if. xpull. intros b ->.
  applys himpl_trans_r wp_if. case_if. { applys S1. } { applys S2. }
Qed.

Lemma wpgen_app_sound : forall t,
  formula_sound t (wpgen_app t).
Proof using.
  intros t Q. unfold wpgen_app. xpull. intros H M. rewrite wp_equiv. apply M.
Qed.

(** The main inductive proof for the soundness theorem. *)

건전성 정리의 핵심 귀납 증명

Lemma wpgen_sound : forall E t,
  formula_sound (isubst E t) (wpgen E t).
Proof using.
  intros. gen E. induction t; intros; simpl;
   try applys mkstruct_sound.
  { applys wpgen_val_sound. }
  { rename v into x. unfold wpgen_var. case_eq (lookup x E).
    { intros v EQ. applys wpgen_val_sound. }
    { intros N. applys wpgen_fail_sound. } }
  { applys wpgen_fun_sound.
    { intros vx. rewrite* <- isubst_rem. } }
  { applys* wpgen_fix_sound.
    { fold isubst. intros vf vx. rewrite* <- isubst_rem_2. } }
  { applys wpgen_app_sound. }
  { applys* wpgen_seq_sound. }
  { rename v into x. applys* wpgen_let_sound.
    { intros v. rewrite* <- isubst_rem. } }
  { applys* wpgen_if_sound. }
Qed.

Lemma himpl_wpgen_wp : forall t Q,
  wpgen nil t Q ==> wp t Q.
Proof using.
  introv M. lets N: (wpgen_sound nil t). rewrite isubst_nil in N. applys* N.
Qed.

(** The final theorem for closed terms. *)

닫힌 항에 대한 최종 정리

Lemma triple_of_wpgen : forall t H Q,
  H ==> wpgen nil t Q ->
  triple t H Q.
Proof using.
  introv M. rewrite <- wp_equiv. xchange M. applys himpl_wpgen_wp.
Qed.

(* ################################################################# *)
(** * Practical Proofs *)

* 실제 검증 증명

(** This last section shows the techniques involved in setting up the lemmas
    and tactics required to carry out verification in practice, through
    concise proof scripts. *)

마지막 절에서는 간결한 증명 스크립트로 실제 프로그램을 검증하기 위해 필요한 보조정리와 전술을
구성하는 방법을 살펴본다.

(* ================================================================= *)
(** ** Lemmas for Tactics to Manipulate [wpgen] Formulae *)

** [wpgen] 공식을 다루는 전술의 보조정리

Lemma xstruct_lemma : forall F H Q,
  H ==> F Q ->
  H ==> mkstruct F Q.
Proof using. introv M. xchange M. applys mkstruct_erase. Qed.

Lemma xval_lemma : forall v H Q,
  H ==> Q v ->
  H ==> wpgen_val v Q.
Proof using. introv M. applys M. Qed.

Lemma xlet_lemma : forall H F1 F2of Q,
  H ==> F1 (fun v => F2of v Q) ->
  H ==> wpgen_let F1 F2of Q.
Proof using. introv M. xchange M. Qed.

Lemma xseq_lemma : forall H F1 F2 Q,
  H ==> F1 (fun v => F2 Q) ->
  H ==> wpgen_seq F1 F2 Q.
Proof using. introv M. xchange M. Qed.

Lemma xif_lemma : forall b H F1 F2 Q,
  (b = true -> H ==> F1 Q) ->
  (b = false -> H ==> F2 Q) ->
  H ==> wpgen_if b F1 F2 Q.
Proof using. introv M1 M2. unfold wpgen_if. xsimpl* b. case_if*. Qed.

Lemma xapp_lemma : forall t Q1 H1 H Q,
  triple t H1 Q1 ->
  H ==> H1 \* (Q1 \--* protect Q) ->
  H ==> wpgen_app t Q.
Proof using.
  introv M W. unfold wpgen_app. xsimpl.
  applys triple_ramified_frame M. applys W.
Qed.

Lemma xfun_spec_lemma : forall (S:val->Prop) H Q Fof,
  (forall vf,
    (forall vx H' Q', (H' ==> Fof vx Q') -> triple (trm_app vf vx) H' Q') ->
    S vf) ->
  (forall vf, S vf -> (H ==> Q vf)) ->
  H ==> wpgen_fun Fof Q.
Proof using.
  introv M1 M2. unfold wpgen_fun. xsimpl. intros vf N.
  applys M2. applys M1. introv K. rewrite <- wp_equiv. xchange K. applys N.
Qed.

Lemma xfun_nospec_lemma : forall H Q Fof,
  (forall vf,
     (forall vx H' Q', (H' ==> Fof vx Q') -> triple (trm_app vf vx) H' Q') ->
     (H ==> Q vf)) ->
  H ==> wpgen_fun Fof Q.
Proof using.
  introv M. unfold wpgen_fun. xsimpl. intros vf N. applys M.
  introv K. rewrite <- wp_equiv. xchange K. applys N.
Qed.

Lemma xfix_spec_lemma : forall (S:val->Prop) H Q Fof,
  (forall vf,
    (forall vx H' Q', (H' ==> Fof vf vx Q') -> triple (trm_app vf vx) H' Q') ->
    S vf) ->
  (forall vf, S vf -> (H ==> Q vf)) ->
  H ==> wpgen_fix Fof Q.
Proof using.
  introv M1 M2. unfold wpgen_fix. xsimpl. intros vf N.
  applys M2. applys M1. introv K. rewrite <- wp_equiv. xchange K. applys N.
Qed.

Lemma xfix_nospec_lemma : forall H Q Fof,
  (forall vf,
     (forall vx H' Q', (H' ==> Fof vf vx Q') -> triple (trm_app vf vx) H' Q') ->
     (H ==> Q vf)) ->
  H ==> wpgen_fix Fof Q.
Proof using.
  introv M. unfold wpgen_fix. xsimpl. intros vf N. applys M.
  introv K. rewrite <- wp_equiv. xchange K. applys N.
Qed.

Lemma xwp_lemma_fun : forall v1 v2 x t H Q,
  v1 = val_fun x t ->
  H ==> wpgen ((x,v2)::nil) t Q ->
  triple (trm_app v1 v2) H Q.
Proof using.
  introv M1 M2. rewrite <- wp_equiv. xchange M2.
  xchange (>> wpgen_sound ((x,v2)::nil) t Q).
  rewrite <- subst_eq_isubst_one. applys* wp_app_fun.
Qed.

Lemma xwp_lemma_fix : forall v1 v2 f x t H Q,
  v1 = val_fix f x t ->
  f <> x ->
  H ==> wpgen ((f,v1)::(x,v2)::nil) t Q ->
  triple (trm_app v1 v2) H Q.
Proof using.
  introv M1 N M2. rewrite <- wp_equiv. xchange M2.
  xchange (>> wpgen_sound (((f,v1)::nil) ++ (x,v2)::nil) t Q).
  rewrite isubst_app. do 2 rewrite <- subst_eq_isubst_one.
  applys* wp_app_fix.
Qed.

Lemma xtriple_lemma : forall t H (Q:val->hprop),
  H ==> mkstruct (wpgen_app t) Q ->
  triple t H Q.
Proof using.
  introv M. rewrite <- wp_equiv. xchange M. unfold mkstruct, wpgen_app.
  xpull. intros Q' H' N. rewrite <- wp_equiv in N. xchange N.
  applys wp_ramified.
Qed.

(* ================================================================= *)
(** ** Tactics to Manipulate [wpgen] Formulae *)

** [wpgen] 공식을 다루는 전술

(** The tactic are presented in chapter [WPgen]. *)

이 전술들은 [WPgen]에서 소개한다.

(** Database of hints for [xapp]. *)

[xapp]의 힌트 데이터베이스

#[global] Hint Resolve triple_get triple_set triple_ref triple_free : triple.

#[global] Hint Resolve triple_add triple_div triple_neg triple_opp triple_eq
   triple_neq triple_sub triple_mul triple_mod triple_le triple_lt
   triple_ge triple_gt triple_ptr_add triple_ptr_add_nat : triple.

(** [xstruct] removes the leading [mkstruct]. *)

[xstruct]는 맨 앞의 [mkstruct]를 제거한다.

Tactic Notation "xstruct" :=
  applys xstruct_lemma.

(** [xstruct_if_needed] removes the leading [mkstruct] if there is one. *)

[xstruct_if_needed]는 맨 앞에 [mkstruct]가 있을 때만 제거한다.

Tactic Notation "xstruct_if_needed" :=
  try match goal with |- ?H ==> mkstruct ?F ?Q => xstruct end.

Tactic Notation "xval" :=
  xstruct_if_needed; applys xval_lemma.

Tactic Notation "xlet" :=
  xstruct_if_needed; applys xlet_lemma.

Tactic Notation "xseq" :=
  xstruct_if_needed; applys xseq_lemma.

Tactic Notation "xseq_xlet_if_needed" :=
  try match goal with |- ?H ==> mkstruct ?F ?Q =>
  match F with
  | wpgen_seq ?F1 ?F2 => xseq
  | wpgen_let ?F1 ?F2of => xlet
  end end.

Tactic Notation "xif" :=
  xseq_xlet_if_needed; xstruct_if_needed;
  applys xif_lemma; rew_bool_eq.

(** [xapp_try_clear_unit_result] implements some post-processing for
    cleaning up unused variables. *)

[xapp_try_clear_unit_result]는 더 이상 쓰지 않는 변수를 정리하는 후처리를 한다.

Tactic Notation "xapp_try_clear_unit_result" :=
  try match goal with |- val -> _ => intros _ end.

Tactic Notation "xtriple" :=
  intros; applys xtriple_lemma.

Tactic Notation "xtriple_if_needed" :=
  try match goal with |- triple ?t ?H ?Q => applys xtriple_lemma end.

(** [xapp_simpl] performs the final step of the tactic [xapp].
    It leverages [xsimpl_no_cancel_wand tt] which is a restricted version of
    [xsimpl] that does not attempt to cancel out magic wands. *)

[xapp_simpl]은 전술 [xapp]의 마지막 단계를 처리한다. 이때 [xsimpl]에서 분리 함의의 소거를
시도하지 않도록 제한한 [xsimpl_no_cancel_wand tt]를 쓴다.

Lemma xapp_simpl_lemma : forall F H Q,
  H ==> F Q ->
  H ==> F Q \* (Q \--* protect Q).
Proof using. introv M. xchange M. unfold protect. xsimpl. Qed.

Tactic Notation "xapp_simpl" :=
  first [ eapply xapp_simpl_lemma (* handles specification coming from [xfun] *)

[xfun]에서 나온 명세를 처리한다.
        | xsimpl_no_cancel_wand tt; unfold protect; xapp_try_clear_unit_result ].

Tactic Notation "xapp_pre" :=
  xtriple_if_needed; xseq_xlet_if_needed; xstruct_if_needed.

(** [xapp_nosubst E] implements the heart of [xapp E]. If the argument [E] was
    always a triple, it would suffice to run [applys xapp_lemma E; xapp_simpl].
    Yet, [E] might be an specification involving quantifiers. These quantifiers
    need to be first instantiated. This instantiation is achieved by means of
    the tactic [forwards_nounfold_then] offered by the TLC library. *)

[xapp_nosubst E]는 [xapp E]의 핵심을 구현한다. 인자 [E]가 언제나 트리플이라면
[applys xapp_lemma E; xapp_simpl]만 실행하면 된다. 그러나 [E]가 한정자를 포함하는 명세일 수도
있다. 그때는 TLC 라이브러리의 전술 [forwards_nounfold_then]을 사용해 한정자에 먼저 인자를
대입한다.

Tactic Notation "xapp_nosubst" constr(E) :=
  xapp_pre;
  forwards_nounfold_then E ltac:(fun K => applys xapp_lemma K; xapp_simpl).

(** [xapp_apply_spec] implements the heart of [xapp], when called without
    argument. If finds out the specification triple, either in the hint data
    base named [triple], or in the context by looking for an induction
    hypothesis. Disclaimer: as explained in chapter [WPgen], the simple
    implementation of [xapp_apply_spec] which we use here does not apply when
    the specification includes premises that cannot be solved by [eauto];
    it such cases, the tactic [xapp E] must be called, providing the
    specification [E] explicitly. This limitation is overcome using more
    involved [Hint Extern] tricks in CFML 2.0. *)

[xapp_apply_spec]은 인자 없이 부르는 [xapp]의 핵심이다. [triple] 힌트 데이터베이스에서 명세
트리플을 찾거나, 문맥에서 귀납 가설을 찾아 사용한다. [WPgen]에서 설명했듯이 이 간단한 구현은
명세의 전제를 [eauto]로 풀 수 없으면 적용되지 않는다. 그때는 명세 [E]를 명시해 [xapp E]를
호출해야 한다. CFML 2.0에서는 [Hint Extern]을 더 정교하게 사용해 이 제약을 해소한다.

Tactic Notation "xapp_apply_spec" :=
  first [ solve [ eauto with triple ]
        | match goal with H: _ |- _ => eapply H end ].

(** [xapp_nosubst_for_records] is place holder for implementing [xapp] on
    records. It is implemented further on. *)

[xapp_nosubst_for_records]는 레코드에 대한 [xapp] 구현을 넣을 자리다. 실제 구현은 뒤에 나온다.

Ltac xapp_nosubst_for_records tt :=
 fail.

(** [xapp] first calls [xtriple] if the goal is [triple t H Q] instead
    of [H ==> wp t Q]. *)

목표가 [H ==> wp t Q]가 아니라 [triple t H Q]이면 [xapp]은 먼저 [xtriple]을 호출한다.

Tactic Notation "xapp_nosubst" :=
  xapp_pre;
  first [ applys xapp_lemma; [ xapp_apply_spec | xapp_simpl ]
        | xapp_nosubst_for_records tt ].

(** [xapp_try_subst] checks if the goal is of the form:

[xapp_try_subst]는 목표가 다음 두 형태 가운데 하나인지 확인한다.
    - either [forall (r:val), (r = ...) -> ...]

- [forall (r:val), (r = ...) -> ...]이거나
    - or [forall (r:val), forall x, (r = ...) -> ...]

- [forall (r:val), forall x, (r = ...) -> ...]인 경우다.

    in which case it substitutes [r] away. *)

이 경우 [r]를 치환해 제거한다.

Tactic Notation "xapp_try_subst" :=
  try match goal with
  | |- forall (r:val), (r = _) -> _ => intros ? ->
  | |- forall (r:val), forall x, (r = _) -> _ =>
      let y := fresh x in intros ? y ->; revert y
  end.

Tactic Notation "xapp" constr(E) :=
  xapp_nosubst E; xapp_try_subst.

Tactic Notation "xapp" :=
  xapp_nosubst; xapp_try_subst.

Tactic Notation "xapp_view" :=
  xseq_xlet_if_needed; xstruct_if_needed; applys xapp_lemma.

(** [xapp] is essentially equivalent to
    [ xapp_view; [ xapp_apply_spec | xapp_simpl ] ]. *)

[xapp]은 대체로 [ xapp_view; [ xapp_apply_spec | xapp_simpl ] ]와 같다.

(** [xfun] handles local functions, only for functions of one argument. *)

[xfun]은 인자가 하나인 지역 함수를 처리한다.

Tactic Notation "xfun" constr(S) :=
  xseq_xlet_if_needed; xstruct_if_needed;
  first [ applys xfun_spec_lemma S
        | applys xfix_spec_lemma S ].

Tactic Notation "xfun" :=
  xseq_xlet_if_needed; xstruct_if_needed;
  first [ applys xfun_nospec_lemma
        | applys xfix_nospec_lemma ].

(** [xvars] may be called for unfolding "program variables as definitions",
    which take the form [Vars.x], and revealing the underlying string. *)

[xvars]는 [Vars.x]와 같이 정의로 표현한 프로그램 변수를 펼쳐 실제 문자열을 드러낸다.

Tactic Notation "xvars" :=
  DefinitionsForVariables.libsepvar_unfold.

(** [xwp_simpl] is a specialized version of [simpl] to be used for
    getting the function [wp] to compute properly. *)

[xwp_simpl]은 [wp]를 제대로 계산하기 위해 [simpl]을 특화한 전술이다.

From Stdlib Require Bool.

Ltac xwp_simpl :=
  xvars;
  cbn beta delta [
     LibListExec.combine List.combine
     wpgen wpgen_var isubst lookup var_eq
     string_dec string_rec string_rect
     sumbool_rec sumbool_rect
     Ascii.ascii_dec Ascii.ascii_rec Ascii.ascii_rect
     Bool.bool_dec bool_rec bool_rect ] iota zeta;
  simpl.

(** [xwp] evaluates [wpgen] for the term appearing in the goal.
    This implementation of [xwp] is for functions of arity one only,
    refined further on for arbitrary arities. *)

[xwp]는 목표에 있는 항에 대해 [wpgen]을 계산한다. 여기서는 단항 함수만 처리하고, 뒤에서 임의
개수의 인자를 처리하도록 확장한다.

Tactic Notation "xwp_arity_one_only" :=
  intros;
  first [ applys xwp_lemma_fun; [ reflexivity | ]
        | applys xwp_lemma_fix; [ reflexivity | ] ];
  xwp_simpl.

(* ================================================================= *)
(** ** Additional Tooling for [xapp] *)

** [xapp]을 위한 보조 도구

(** [xapp*] is a convenient notation for [xapp; auto_star].
    [xapp* E] is a convenient notation for [xapp E; auto_star]. *)

[xapp*]은 [xapp; auto_star]를, [xapp* E]는 [xapp E; auto_star]를 줄여 쓴 표기다.

Tactic Notation "xapp" "*" :=
  xapp; auto_star.

Tactic Notation "xapp" "*" constr(E) :=
  xapp E; auto_star.

(** [xapp_debug] is a tactic to help debugging a call to [xapp]. *)

[xapp_debug]는 [xapp] 호출을 디버깅하는 전술이다.

Tactic Notation "xapp_debug" :=
  let step msg := (idtac msg; match goal with |- ?H => idtac H end) in
  xapp_pre;
  step "============= goal after [xapp_pre] ==============";
  first
  [ applys xapp_lemma;
     [ step "============= triple for [xapp_apply_spec] ==============";
       first [ xapp_apply_spec; fail 1
             | idtac "=====================================================";
               idtac "===> [xapp_apply_spec] failed!";
               idtac "===> [eauto with triple] could not solve find a specification";
               idtac "===> try [xapp_view. eapply myspec.] or [xapp myspec]. ";
               idtac "===> if side-conditions are not solved by [eauto], [xapp] won't work."]
     | idtac ]
  | applys xapp_lemma;
    [ xapp_apply_spec
    | step "============= entailment for [xapp_simpl] ==============";
       xapp_simpl  ] ].

(* ================================================================= *)
(** ** Notations for Triples and [wpgen] *)

** 트리플과 [wpgen]의 표기

Declare Scope wp_scope.

(** Notation for printing proof obligations arising from [wpgen]. *)

[wpgen]이 생성한 증명 목표를 출력하는 표기다.

Notation "'PRE' H 'CODE' F 'POST' Q" :=
  (H ==> (mkstruct F) Q)
  (at level 8, H at level 0, F, Q at level 0,
   format "'[v' 'PRE'  H  '/' 'CODE'  F '/' 'POST'  Q ']'") : wp_scope.

Notation "` F" :=
  (mkstruct F)
  (at level 10,
   format "` F") : wp_scope.

(** Custom grammar for the display of characteristic formulae. *)

특성 공식을 표시하는 사용자 정의 문법이다.

Declare Custom Entry wp.

Notation "<[ e ]>" :=
  e
  (at level 0, e custom wp at level 99) : wp_scope.

Notation "` F" :=
  (mkstruct F)
  (in custom wp at level 10,
   format "` F") : wp_scope.

Notation "( x )" :=
  x
  (in custom wp,
   x at level 99) : wp_scope.

Notation "{ x }" :=
  x
  (in custom wp at level 0,
   x constr,
   only parsing) : wp_scope.

Notation "x" :=
  x
  (in custom wp at level 0,
   x constr at level 0) : wp_scope.

Notation "'Fail'" :=
  ((wpgen_fail))
  (in custom wp at level 69) : wp_scope.

Notation "'Val' v" :=
  ((wpgen_val v))
  (in custom wp at level 69) : wp_scope.

Notation "'Let' x ':=' F1 'in' F2" :=
  ((wpgen_let F1 (fun x => F2)))
  (in custom wp at level 69,
   x name, (* NOTE: For compilation with Rocq 8.12, replace "name" with "ident",
               here and in the next 3 occurrences in the rest of the section. *)

Rocq 8.12에서 컴파일하려면 여기와 이 절에서 다음 세 번 나오는 "name"을 "ident"로 바꿔야 한다.
   F1 custom wp at level 99,
   F2 custom wp at level 99,
   right associativity,
  format "'[v' '[' 'Let'  x  ':='  F1  'in' ']' '/' '[' F2 ']' ']'") : wp_scope.

Notation "'Seq' F1 ; F2" :=
  ((wpgen_seq F1 F2))
  (in custom wp at level 68,
   F1 custom wp at level 99,
   F2 custom wp at level 99,
   right associativity,
   format "'[v' 'Seq'  '[' F1 ']'  ; '/' '[' F2 ']' ']'") : wp_scope.

Notation "'App' t0 t1 .. tn" :=
 ((wpgen_app (trm_app .. (trm_app t0 t1) .. tn)))
  (in custom wp at level 68,
   t0 constr at level 0,
   t1 constr at level 0,
   tn constr at level 0)
  : wp_scope.

Notation "'If_' v 'Then' F1 'Else' F2" :=
  ((wpgen_if v F1 F2))
  (in custom wp at level 69,
   F1 custom wp at level 99,
   F2 custom wp at level 99,
   left associativity,
   format "'[v' '[' 'If_'  v  'Then'  ']' '/' '['   F1 ']' '/' 'Else' '/' '['   F2 ']' ']'") : wp_scope.

Notation "'Fun' x '=>' F1" :=
  ((wpgen_fun (fun x => F1)))
  (in custom wp at level 69,
   x name,
   F1 custom wp at level 99,
   right associativity,
  format "'[v' '[' 'Fun'  x  '=>'  F1  ']' ']'") : wp_scope.

Notation "'Fix' vf x '=>' F1" :=
  ((wpgen_fix (fun vf x => F1)))
  (in custom wp at level 69,
   vf name, x name,
   F1 custom wp at level 99,
   right associativity,
   format "'[v' '[' 'Fix'  vf  x  '=>'  F1  ']' ']'") : wp_scope.

(* ================================================================= *)
(** ** Notation for Concrete Terms *)

** 구체적인 항의 표기

(** The custom grammar for [trm] is defined in [LibSepVar]. *)

[trm]의 사용자 정의 문법은 [LibSepVar]에 있다.

Declare Scope val_scope.

(** Terms *)

항

Notation "<{ e }>" :=
  e
  (at level 0, e custom trm at level 99) : trm_scope.

Notation "( x )" :=
  x
  (in custom trm, x at level 99) : trm_scope.

Notation "'begin' e 'end'" :=
  e
  (in custom trm, e custom trm at level 99, only parsing) : trm_scope.

Notation "{ x }" :=
  x
  (in custom trm, x constr) : trm_scope.

Notation "x" := x
  (in custom trm at level 0,
   x constr at level 0) : trm_scope.

Notation "t1 t2" := (trm_app t1 t2)
  (in custom trm at level 30,
   left associativity,
   only parsing) : trm_scope.

Notation "'if' t0 'then' t1 'else' t2" :=
  (trm_if t0 t1 t2)
  (in custom trm at level 69,
   t0 custom trm at level 99,
   t1 custom trm at level 99,
   t2 custom trm at level 99,
   left associativity,
   format "'[v' '[' 'if'  t0  'then'  ']' '/' '['   t1 ']' '/' 'else' '/' '['   t2 ']' ']'") : trm_scope.

Notation "'if' t0 'then' t1 'end'" :=
  (trm_if t0 t1 (trm_val val_unit))
  (in custom trm at level 69,
   t0 custom trm at level 99, (* at level 0 ? *)

우선순위 0인가?
   t1 custom trm at level 99,
   left associativity,
   format "'[v' '[' 'if'  t0  'then'  ']' '/' '['   t1 ']' '/' 'end' ']'") : trm_scope.

Notation "t1 ';' t2" :=
  (trm_seq t1 t2)
  (in custom trm at level 68,
   t2 custom trm at level 99,
   right associativity,
   format "'[v' '[' t1 ']' ';' '/' '[' t2 ']' ']'") : trm_scope.

Notation "'let' x '=' t1 'in' t2" :=
  (trm_let x t1 t2)
  (in custom trm at level 69,
   x at level 0,
   t1 custom trm at level 99,
   t2 custom trm at level 99,
   right associativity,
   format "'[v' '[' 'let'  x  '='  t1  'in' ']' '/' '[' t2 ']' ']'") : trm_scope.

(* Let-functions *)

let으로 정의한 함수

Notation "'let' f x1 '=' t1 'in' t2" :=
  (trm_let f (trm_fun x1 t1) t2)
  (in custom trm at level 69,
   t1 custom trm,
   t2 custom trm,
   f, x1 at level 0,
   format "'let'  f  x1  '='  t1  'in'  t2") : val_scope.

Notation "'let' f x1 .. xn '=' t1 'in' t2" :=
  (trm_let f (trm_fun x1 .. (trm_fun xn t1) ..) t2)
  (in custom trm at level 69,
   t1 custom trm,
   t2 custom trm,
   f, x1, xn at level 0,
   format "'let'  f  x1  ..  xn  '='  t1  'in'  t2") : val_scope.

Notation "'let' 'rec' f x1 '=' t1 'in' t2" :=
  (trm_let f (trm_fix f x1 t1) t2)
  (in custom trm at level 69,
   t1 custom trm,
   t2 custom trm,
   f, x1 at level 0,
   format "'let'  'rec'  f  x1  '='  t1  'in'  t2") : val_scope.

Notation "'let' 'rec' f x1 x2 .. xn '=' t1 'in' t2" :=
  (trm_let f (trm_fix f x1 (trm_fun x2 .. (trm_fun xn t1) ..)) t2)
  (in custom trm at level 69,
   t1 custom trm,
   t2 custom trm,
   f, x1, x2, xn at level 0,
   format "'let'  'rec'  f  x1  x2  ..  xn  '='  t1  'in'  t2") : val_scope.

(* On-the-fly functions, as values *)

그 자리에서 생성하는 함수를 값으로 표현하기

Notation "'fun' x1 '=>' t" :=
  (val_fun x1 t)
  (in custom trm at level 69,
   x1 at level 0,
   t custom trm at level 99,
   format "'fun'  x1  '=>'  t") : val_scope.

Notation "'fun' x1 x2 .. xn '=>' t" :=
  (val_fun x1 (trm_fun x2 .. (trm_fun xn t) ..))
  (in custom trm at level 69,
   t custom trm,
   x1, x2, xn at level 0,
   format "'fun'  x1  x2  ..  xn  '=>'  t") : val_scope.

Notation "'fix' f x1 '=>' t" :=
  (val_fix f x1 t)
  (in custom trm at level 69,
   f, x1 at level 0,
   t custom trm at level 99,
   format "'fix'  f  x1  '=>'  t") : val_scope.

Notation "'fix' f x1 x2 .. xn '=>' t" :=
  (val_fix f x1 (trm_fun x2 .. (trm_fun xn t) ..))
  (in custom trm at level 69,
   t custom trm,
   f, x1, x2, xn at level 0,
   format "'fix'  f  x1  x2  ..  xn  '=>'  t") : val_scope.

(* On-the-fly functions, as terms *)

그 자리에서 생성하는 함수를 항으로 표현하기

Notation "'fun_' x1 '=>' t" :=
  (trm_fun x1 t)
  (in custom trm at level 69,
   x1 at level 0,
   t custom trm at level 99,
   format "'fun_'  x1  '=>'  t") : trm_scope.

Notation "'fun_' x1 .. xn '=>' t" :=
  (trm_fun x1 .. (trm_fun xn t) ..)
  (in custom trm at level 69,
   t custom trm,
   x1, xn at level 0,
   format "'fun_'  x1  ..  xn  '=>'  t") : trm_scope.

Notation "'fix_' vf x1 '=>' t" :=
  (trm_fix vf x1 t)
  (in custom trm at level 69,
   vf, x1 at level 0,
   t custom trm at level 99,
   format "'fix_'  vf x1  '=>'  t") : trm_scope.

Notation "'fix_' vf x1 x2 .. xn '=>' t" :=
  (trm_fix vf x1 (trm_fun x2 .. (trm_fun xn t) ..))
  (in custom trm at level 69,
   t custom trm,
   vf, x1, x2, xn at level 0,
   format "'fix_'  vf  x1  x2  ..  xn  '=>'  t") : trm_scope.

Notation "()" :=
  (trm_val val_unit)
  (in custom trm at level 0) : trm_scope.

Notation "()" :=
  (val_unit)
  (at level 0) : val_scope.

(** Notation for Primitive Operations. *)

Notation "'ref'" :=
  (trm_val (val_prim val_ref))
  (in custom trm at level 0, only parsing) : trm_scope.

Notation "'free'" :=
  (trm_val (val_prim val_free))
  (in custom trm at level 0, only parsing) : trm_scope.

Notation "'not'" :=
  (trm_val (val_prim val_neg))
  (in custom trm at level 0, only parsing) : trm_scope.

Notation "! t" :=
  (val_get t)
  (in custom trm at level 67,
   t custom trm at level 99) : trm_scope.

Notation "t1 := t2" :=
  (val_set t1 t2)
  (in custom trm at level 67) : trm_scope.

Notation "t1 + t2" :=
  (val_add t1 t2)
  (in custom trm at level 58) : trm_scope.

Notation "'- t" :=
  (val_opp t)
  (in custom trm at level 57,
   t custom trm at level 99) : trm_scope.

Notation "t1 - t2" :=
  (val_sub t1 t2)
  (in custom trm at level 58) : trm_scope.

Notation "t1 * t2" :=
  (val_mul t1 t2)
  (in custom trm at level 57) : trm_scope.

Notation "t1 / t2" :=
  (val_div t1 t2)
  (in custom trm at level 57) : trm_scope.

Notation "t1 'mod' t2" :=
  (val_mod t1 t2)
  (in custom trm at level 57) : trm_scope.

Notation "t1 = t2" :=
  (val_eq t1 t2)
  (in custom trm at level 58) : trm_scope.

Notation "t1 <> t2" :=
  (val_neq t1 t2)
  (in custom trm at level 58) : trm_scope.

Notation "t1 <= t2" :=
  (val_le t1 t2)
  (in custom trm at level 60) : trm_scope.

Notation "t1 < t2" :=
  (val_lt t1 t2)
  (in custom trm at level 60) : trm_scope.

Notation "t1 >= t2" :=
  (val_ge t1 t2)
  (in custom trm at level 60) : trm_scope.

Notation "t1 > t2" :=
  (val_gt t1 t2)
  (in custom trm at level 60) : trm_scope.

(* TESTING
Module TestingNotation.
Local Open Scope val_scope.
Local Open Scope trm_scope.

Definition test_app1 t1 t2 : trm :=
  <{ t1 t2 }>.

Definition test_app2 t1 t2 t3 : trm :=
  <{ t1 t2 t3 }>.

Definition test_fun1 x1 t : val :=
  <{ fun x1 => t }>.

Definition test_fun2 x1 x2 t : val :=
  <{ fun x1 x2 => t }>.

Definition test_fun3 x1 x2 x3 t : val :=
  <{ fun x1 x2 x3 => t }>.

Definition test_fix1 f x1 t : val :=
  <{ fun f x1 => t }>.

Definition test_fix2 f x1 x2 t : val :=
  <{ fun f x1 x2 => t }>.

Definition test_fix3 f x1 x2 x3 t : val :=
  <{ fun f x1 x2 x3 => t }>.

Definition test_trmfun_1 f x1 : trm :=
  <{ fun_ f x1 => x1 }>.

Definition test_trmfun_2 f x1 x2 : trm :=
  <{ fun_ f x1 x2 => x1 }>.

Definition test_trmfun_3 f x1 x2 x3 : trm :=
  <{ fun_ f x1 x2 x3 => x1 }>.

Definition test_trmfix1 f x1 t : trm :=
  <{ fix_ f x1 => t }>.

Definition test_trmfix2 f x1 x2 t : trm :=
  <{ fix_ f x1 x2 => t }>.

Definition test_trmfix3 f x1 x2 x3 t : trm :=
  <{ fix_ f x1 x2 x3 => t }>.

Definition test_letfun_1 f x1 t : trm :=
  <{ let f x1 = x1 in t }>.

Definition test_letfun_2 f x1 x2 t : trm :=
  <{ let f x1 x2 = x1 in t }>.

Definition test_letfun_3 f x1 x2 x3 t : trm :=
  <{ let f x1 x2 x3 = x1 in t }>.

Definition test_letfix_1 f x1 t : trm :=
  <{ let rec f x1 = x1 in t }>.

Definition test_letfix_2 f x1 x2 t : trm :=
  <{ let rec f x1 x2 = x1 in t }>.

Definition test_letfix_3 f x1 x2 x3 t : trm :=
  <{ let rec f x1 x2 x3 = x1 in t }>.

Print test_app1.
Print test_app2.
Print test_trmfix3.
Print test_fun3.

End TestingNotation.
*)

(* ================================================================= *)
(** ** Scopes, Coercions and Notations for Concrete Programs *)

** 구체적인 프로그램의 스코프, 형 변환, 표기

Module ProgramSyntax.

Export NotationForVariables.

Module Vars := DefinitionsForVariables.

Close Scope fmap_scope.
Open Scope string_scope.
Open Scope val_scope.
Open Scope trm_scope.
Open Scope wp_scope.
Coercion string_to_var (x:string) : var := x.

End ProgramSyntax.

(* ################################################################# *)
(** * Additional Separation Logic Operators *)

* 추가 분리 논리 연산자

(* ================================================================= *)
(** ** Disjunction: Definition and Properties of [hor] *)

** 논리합: [hor]의 정의와 성질

Definition hor (H1 H2 : hprop) : hprop :=
  \exists (b:bool), if b then H1 else H2.

Lemma hor_sym : forall H1 H2,
  hor H1 H2 = hor H2 H1.
Proof using.
  intros. unfold hor. applys himpl_antisym.
  { applys himpl_hexists_l. intros b.
    applys himpl_hexists_r (neg b). destruct* b. }
  { applys himpl_hexists_l. intros b.
    applys himpl_hexists_r (neg b). destruct* b. }
Qed.

Lemma himpl_hor_r_l : forall H1 H2,
  H1 ==> hor H1 H2.
Proof using. intros. unfolds hor. exists* true. Qed.

Lemma himpl_hor_r_r : forall H1 H2,
  H2 ==> hor H1 H2.
Proof using. intros. unfolds hor. exists* false. Qed.

Lemma himpl_hor_l : forall H1 H2 H3,
  H1 ==> H3 ->
  H2 ==> H3 ->
  hor H1 H2 ==> H3.
Proof using.
  introv M1 M2. unfolds hor. applys himpl_hexists_l. intros b. case_if*.
Qed.

Lemma triple_hor : forall t H1 H2 Q,
  triple t H1 Q ->
  triple t H2 Q ->
  triple t (hor H1 H2) Q.
Proof using.
  introv M1 M2. unfold hor. applys triple_hexists.
  intros b. destruct* b.
Qed.

(* ================================================================= *)
(** ** Conjunction: Definition and Properties of [hand] *)

** 논리곱: [hand]의 정의와 성질

Definition hand (H1 H2 : hprop) : hprop :=
  \forall (b:bool), if b then H1 else H2.

Lemma hand_sym : forall H1 H2,
  hand H1 H2 = hand H2 H1.
Proof using.
  intros. unfold hand. applys himpl_antisym.
  { applys himpl_hforall_r. intros b.
    applys himpl_hforall_l (neg b). destruct* b. }
  { applys himpl_hforall_r. intros b.
    applys himpl_hforall_l (neg b). destruct* b. }
Qed.

Lemma himpl_hand_l_r : forall H1 H2,
  hand H1 H2 ==> H1.
Proof using. intros. unfolds hand. applys* himpl_hforall_l true. Qed.

Lemma himpl_hand_l_l : forall H1 H2,
  hand H1 H2 ==> H2.
Proof using. intros. unfolds hand. applys* himpl_hforall_l false. Qed.

Lemma himpl_hand_r : forall H1 H2 H3,
  H1 ==> H2 ->
  H1 ==> H3 ->
  H1 ==> hand H2 H3.
Proof using.
  introv M1 M2. unfold hand. applys himpl_hforall_r. intros b. case_if*.
Qed.

Lemma triple_hand_l : forall t H1 H2 Q,
  triple t H1 Q ->
  triple t (hand H1 H2) Q.
Proof using. introv M1. unfold hand. applys~ triple_hforall true. Qed.

Lemma triple_hand_r : forall t H1 H2 Q,
  triple t H2 Q ->
  triple t (hand H1 H2) Q.
Proof using. introv M1. unfold hand. applys~ triple_hforall false. Qed.

(* ################################################################# *)
(** * Generalization to N-ary Functions *)

* n인자 함수로 일반화하기

(* ================================================================= *)
(** ** Smart Constructors for N-ary Functions and Applications *)

** n인자 함수와 함수 적용을 만드는 생성자

Definition vars : Type := list var.
Definition vals : Type := list val.
Definition trms : Type := list trm.

(** [trm_apps f ts] builds the application of the function [f] to the list
    of terms [ts]. *)

[trm_apps f ts]는 함수 [f]에 항 목록 [ts]를 인자로 적용한 항을 만든다.

Fixpoint trm_apps (f:trm) (ts:trms) : trm :=
  match ts with
  | nil => f
  | ti::ts' => trm_apps (trm_app f ti) ts'
  end.

(** [trm_funs xs t] builds a term describing a function that expects
    arguments with names [xs], and that has [t] for body. *)

[trm_funs xs t]는 이름 목록 [xs]를 인자로 받고 본문이 [t]인 함수를 항으로 만든다.

Fixpoint trm_funs (xs:vars) (t:trm) : trm :=
  match xs with
  | nil => t
  | x1::xs' => trm_fun x1 (trm_funs xs' t)
  end.

(** [val_funs xs t] is similar to [trm_funs xs t] but produces a value. *)

[val_funs xs t]는 [trm_funs xs t]와 비슷하지만 결과는 값이다.

Definition val_funs (xs:vars) (t:trm) : val :=
  match xs with
  | nil => arbitrary
  | x1::xs' => val_fun x1 (trm_funs xs' t)
  end.

(** [trm_fixs f xs t] builds a term describing a recursive function
    named [f] that expects  arguments with names [xs], and that has [t]
    for body. *)

[trm_fixs f xs t]는 이름이 [f]이고 인자 이름 목록이 [xs]이며 본문이 [t]인 재귀 함수를 항으로
만든다.

Definition trm_fixs (f:var) (xs:vars) (t:trm) : trm :=
  match xs with
  | nil => arbitrary
  | x1::xs' => trm_fix f x1 (trm_funs xs' t)
  end.

(** [val_fixs xs t] is similar to [trm_fixs xs t] but produces a value. *)

[val_fixs xs t]는 [trm_fixs xs t]와 비슷하지만 결과는 값이다.

Definition val_fixs (f:var) (xs:vars) (t:trm) : val :=
  match xs with
  | nil => arbitrary
  | x1::xs' => val_fix f x1 (trm_funs xs' t)
  end.

(** [var_funs xs n] asserts that [xs] is a nonempty list made of
    [n] distinct variable names. *)

[var_funs xs n]은 [xs]가 서로 다른 변수 이름 [n]개로 이루어진 비어 있지 않은 목록이라는 뜻이다.

Definition var_funs (xs:vars) (n:nat) : Prop :=
     LibList.noduplicates xs
  /\ length xs = n
  /\ xs <> nil.

(** [trms_vals vs] converts a list of values [vs] into a list of terms
    made of the corresponding values, each converted using [trm_val]. *)

[trms_vals vs]는 목록 [vs]의 각 값에 [trm_val]을 적용해 항 목록으로 바꾼다.

Coercion trms_vals (vs:vals) : trms :=
  LibList.map trm_val vs.

Lemma trms_vals_nil :
  trms_vals nil = nil.
Proof using. auto. Qed.

Lemma trms_vals_cons : forall v vs,
  trms_vals (v :: vs) = trm_val v :: trms_vals vs.
Proof using. intros. unfold trms_vals. rew_listx*. Qed.

#[local] Hint Rewrite trms_vals_nil trms_vals_cons : rew_listx.

(* ================================================================= *)
(** ** Evaluation Rules for N-ary Constructs *)

** n인자 구문의 평가 규칙

(** [subst_trm_funs] distributes [subst] over [trm_funs]. *)

[subst_trm_funs]는 [trm_funs] 안으로 [subst]를 분배한다.

Lemma subst_trm_funs : forall xs x v t1,
  ~ mem x xs ->
  subst x v (trm_funs xs t1) = trm_funs xs (subst x v t1).
Proof using.
  intros xs. induction xs as [|x xs']; introv N.
  { auto. }
  { rew_listx in N. rew_logic in N. destruct N. simpl. case_var. fequals*. }
Qed.

(** Evaluation rule for reducing [trm_funs] into [val_funs] *)

[trm_funs]를 [val_funs]로 축약하는 평가 규칙

Lemma eval_like_trm_funs : forall xs t1,
  xs <> nil ->
  eval_like (val_funs xs t1) (trm_funs xs t1).
Proof using.
  introv N M. destruct xs; tryfalse. simpls. inverts M. applys* eval_fun.
Qed.

(** Auxiliary lemma: evaluation rule for reducing the first argument
    of a [val_funs] applied to an argument. *)

인자를 적용한 [val_funs]에서 첫 번째 인자를 처리하는 평가 규칙을 나타내는 보조정리다.

Lemma eval_like_app_val_funs_cons : forall x xs t1 t0 v,
  eval_like (val_funs (x :: xs) t1) t0 ->
  ~ mem x xs ->
  xs <> nil ->
  eval_like (val_funs xs (subst x v t1)) (t0 v).
Proof using.
  introv R Nx Hx M. unfolds eval_like. applys eval_app_arg1'.
  { applys R. applys eval_val_minimal. }
  { simpl. intros ? ? (->&->). applys* eval_app_fun.
    rewrite* subst_trm_funs. applys* eval_like_trm_funs. }
Qed.

(** Auxiliary lemma: evaluation rule for reducing a [val_funs] applied
    to its last argument. *)

[val_funs]에 마지막 인자를 적용하는 평가 규칙을 나타내는 보조정리다.

Lemma eval_like_app_val_funs_one : forall x t1 t0 v,
  eval_like ((val_funs (x::nil) t1)) t0 ->
  eval_like (subst x v t1) (trm_app t0 v).
Proof using.
  introv R N. applys eval_app_arg1'.
  { applys R. applys eval_val_minimal. }
  { simpl. intros ? ? (->&->). applys* eval_app_fun. }
Qed.

(** Evaluation rule for the application of a [val_funs] with [n] variables
    to a list of [n] values. *)

변수가 [n]개인 [val_funs]에 값 [n]개로 이루어진 목록을 적용하는 평가 규칙이다.

Lemma eval_like_trm_apps_funs : forall xs t0 vs t1,
  eval_like (val_funs xs t1) t0 ->
  var_funs xs (length vs) ->
  eval_like (isubst (combine xs vs) t1) (trm_apps t0 (trms_vals vs)).
Proof using.
  introv E (R1&R2&R3). gen t1 t0 vs. induction xs; intros.
  { false*. }
  { inverts R1. destruct vs as [|v vs]; rew_list in *; tryfalse.
    rew_listx. rewrite isubst_cons. simpl.
    tests: (xs = nil).
    { destruct vs as [|]; tryfalse.
      rew_listx. rewrite isubst_nil. simpl.
      applys* eval_like_app_val_funs_one. }
    { applys* IHxs. applys* eval_like_app_val_funs_cons. } }
Qed.

(** Evaluation rule for application of a recursive n-ary function of the form
    [val_fix f (trm_funs xs t1)] to a list of values of the appropriate length. *)

[val_fix f (trm_funs xs t1)] 꼴의 n인자 재귀 함수에 길이가 맞는 값 목록을 적용하는 평가
규칙이다.

Lemma eval_like_trm_apps_fixs : forall f xs vs t1 v0,
  v0 = val_fixs f xs t1 ->
  var_funs xs (length vs) ->
  ~ mem f xs ->
  xs <> nil ->
  eval_like (isubst (combine (f::xs) (v0::vs)) t1) (trm_apps v0 (trms_vals vs)).
Proof using.
  introv E F N1 N2. rew_listx. rewrite isubst_cons.
  destruct F as (F1&F2&F3).
  destruct xs as [|x xs']; tryfalse.
  destruct vs as [|v vs']; tryfalse.
  tests C: (xs' = nil).
  { destruct vs' as [|]; tryfalse.
    rew_listx. rewrite isubst_cons, isubst_nil. simpl.
    introv M. applys* eval_app_fix. }
  { rew_listx. rewrite isubst_cons. simpl. rew_listx in N1.
    rew_logic in N1. destruct N1 as (Nf&N1). inverts F1 as (Fx&F1).
    applys eval_like_trm_apps_funs.
    { introv M. applys* eval_app_fix.
      inverts M. rewrite* subst_trm_funs. rewrite* subst_trm_funs.
      applys* eval_like_trm_funs. applys* eval_val. }
    { rew_list in F2. splits*. } }
Qed.

(* ================================================================= *)
(** ** Tooling for N-ary Functions and Applications *)

** n인자 함수와 함수 적용을 위한 도구

(** [var_funs_exec xs n] is a computable version of [var_funs xs n]. *)

[var_funs_exec xs n]은 [var_funs xs n]을 계산할 수 있게 만든 버전이다.

Section Var_funs_exec.
Import LibListExec.RewListExec.

Definition var_funs_exec (xs:vars) (n:nat) : bool :=
     LibListExec.noduplicates var_eq xs
  && (LibNat.beq (LibListExec.length xs) n
  && LibListExec.is_not_nil xs).

Lemma var_funs_exec_eq : forall xs (n:nat),
  var_funs_exec xs n = isTrue (var_funs xs n).
Proof using.
  intros. hint var_eq_spec.
  unfold var_funs_exec, var_funs.
  rewrite LibNat.beq_eq. rew_list_exec; auto.
  extens; rew_istrue. splits*.
Qed.

End Var_funs_exec.

(** [trms_to_vals] is the reciprocal of [trms_vals], in the sense that
    [trms_to_vals ts = Some vs] ensurse that [ts = trms_vals vs]. *)

[trms_to_vals]는 [trms_vals]의 역방향 변환이다. [trms_to_vals ts = Some vs]이면
[ts = trms_vals vs]가 성립한다.

Fixpoint trms_to_vals (ts:trms) : option vals :=
  match ts with
  | nil => Some nil
  | (trm_val v)::ts' =>
      match trms_to_vals ts' with
      | None => None
      | Some vs' => Some (v::vs')
      end
  | _ => None
  end.

Lemma trms_to_vals_spec : forall ts vs,
  trms_to_vals ts = Some vs ->
  ts = trms_vals vs.
Proof using.
  intros ts. induction ts as [|t ts']; simpl; introv E.
  { inverts E. auto. }
  { destruct t; inverts E as E. cases (trms_to_vals ts') as C; inverts E.
    rename v0 into vs'. rewrite* (IHts' vs'). }
Qed.

(** [trm_apps_of_trm t] is a tactic that takes a term [t] and returns a
    corresponding term in the form [trm_apps f ts], assuming it is possible. *)

[trm_apps_of_trm t]는 [t]를 [trm_apps f ts] 꼴로 나타낼 수 있으면 그 표현을 돌려준다.

Ltac trm_apps_of_trm t :=
  let rec aux acc t :=
    match t with
    | trm_app ?t0 ?t1 =>
        let acc' := constr:(t1::acc) in
        aux acc' t0
    | _ => constr:(trm_apps t acc)
    end in
  aux (@nil trm) t.

Lemma trm_apps_of_trm_demo : forall (f x1 x2 x3:trm) H Q,
  triple (f x1 x2 x3) H Q.
Proof using.
  intros.
  match goal with |- triple ?t _ _ =>
    let r := trm_apps_of_trm t in
    change t with r end.
Abort.

(** [prove_eq_trm_apps] applies to a goal of the form [t = trm_apps ?f ?vs],
    and solve it by instantiating [f] and [vs], assuming it is possible. *)

[prove_eq_trm_apps]는 [t = trm_apps ?f ?vs] 꼴의 목표에서 가능한 경우 [f]와 [vs]를 정해 등식을
증명한다.

Ltac prove_eq_trm_apps :=
  match goal with |- ?t = trm_apps _ _ =>
    let r := trm_apps_of_trm t in
    apply (refl_equal r) end.

Lemma prove_eq_trm_apps_demo : forall (f x1 x2 x3:trm),
  (forall t ts, f x1 x2 x3 = trm_apps t ts -> (t,ts) = (t,ts) -> True) ->
  True.
Proof using. intros. eapply H. prove_eq_trm_apps. Abort.

(** [trm_funs_of_trm t] is a tactic that takes a term [t] and returns a
    corresponding term in the form [trm_funs xs t1], assuming it is possible. *)

[trm_funs_of_trm t]는 [t]를 [trm_funs xs t1] 꼴로 나타낼 수 있으면 그 표현을 돌려준다.

Ltac trm_funs_of_trm t :=
  let rec aux t :=
    match t with
    | trm_fun ?x ?t1 =>
        match aux t1 with
        | trm_funs ?xs ?t0 => constr:(trm_funs (x::xs) t0)
        | ?t0 => constr:(trm_funs (x::nil) t0)
        end
    | _ => constr:(t)
    end in
  let t := eval hnf in t in
  aux t.

(** [val_funs_of_trm t] is a tactic that takes a term [t] and returns a
    corresponding term in the form [val_funs xs t1], assuming it is possible. *)

[val_funs_of_trm t]는 [t]를 [val_funs xs t1] 꼴로 나타낼 수 있으면 그 표현을 돌려준다.

Ltac val_funs_of_trm t :=
  let t := eval hnf in t in
  match t with
  | val_fun ?x ?t1 =>
      match trm_funs_of_trm t1 with
      | trm_funs ?xs ?t0 => constr:(val_funs (x::xs) t0)
      | ?t0 => constr:(val_funs (x::nil) t0)
      end
  | _ => constr:(t)
  end.

(** [prove_eq_val_funs] applies to a goal of the form [v = val_funs ?xs ?t1]
    and solves it is possible by instantiating [xs] and [t1] *)

[prove_eq_val_funs]는 [v = val_funs ?xs ?t1] 꼴의 목표에서 가능한 경우 [xs]와 [t1]을 정해 등식을
증명한다.

Ltac prove_eq_val_funs :=
  match goal with |- ?t = val_funs _ _ =>
    let r := val_funs_of_trm t in
    apply (refl_equal r) end.

Lemma prove_eq_val_funs_demo : forall (x1 x2:var) (t0:trm),
  (forall xs t, val_fun x1 (trm_fun x2 t0) = val_funs xs t -> (xs,t) = (xs,t) -> True) ->
  True.
Proof using. intros. eapply H. prove_eq_val_funs. Abort.

(** [val_fixs_of_trm t] is a tactic that takes a term [t] and returns a
    corresponding term in the form [val_fixs xs t1], if possible. *)

[val_fixs_of_trm t]는 [t]를 [val_fixs xs t1] 꼴로 나타낼 수 있으면 그 표현을 돌려준다.

Ltac val_fixs_of_trm t :=
  let t := eval hnf in t in
  match t with
  | val_fix ?f ?x ?t1 =>
      match trm_funs_of_trm t1 with
      | trm_funs ?xs ?t0 => constr:(val_fixs f (x::xs) t0)
      | _ => constr:(val_fixs f (x::nil) t1)
      end
  | _ => constr:(t)
  end.

(** [prove_eq_val_fix_trm_funs] applies to a goal of the form
    [v = val_fix ?f (trm_funs ?xs ?t1)] and solves it is possible. *)

[prove_eq_val_fix_trm_funs]는 [v = val_fix ?f (trm_funs ?xs ?t1)] 꼴의 등식을 증명할 수 있으면
증명한다.

Ltac prove_eq_val_fix_trm_funs :=
  match goal with |- ?t = val_fixs _ _ _ =>
    let r := val_fixs_of_trm t in
    apply (refl_equal r) end.

Lemma prove_eq_val_fix_trm_funs_demo : forall (x1 x2:var) (t0:trm),
  (forall f xs t, val_fix f x1 (trm_fun x2 t0) = val_fixs f xs t -> (f,xs,t) = (f,xs,t) -> True) ->
  True.
Proof using. intros. eapply H. prove_eq_val_fix_trm_funs. Abort.

(* ================================================================= *)
(** ** Implementation of the Tactic [xwp] *)

** [xwp] 전술의 구현

Lemma xwp_lemma_funs : forall t v0 ts vs xs t1 H Q,
  t = trm_apps v0 ts ->
  v0 = val_funs xs t1 ->
  trms_to_vals ts = Some vs ->
  var_funs_exec xs (LibList.length vs) ->
  H ==> (wpgen (LibListExec.combine xs vs) t1) Q ->
  triple t H Q.
Proof using.
  introv -> E M1 F M2. rewrite var_funs_exec_eq in F. rew_bool_eq in F.
  lets HL: (proj32 F). rewrite* LibListExec.combine_eq in M2.
  lets ->: trms_to_vals_spec (rm M1).
  rewrite <- wp_equiv. xchange (rm M2). xchange wpgen_sound.
  applys wp_eval_like. applys* eval_like_trm_apps_funs.
  { subst. introv M. applys M. }
Qed.

Lemma xwp_lemma_fixs : forall t v0 ts vs f xs t1 H Q,
  t = trm_apps v0 ts ->
  v0 = val_fixs f xs t1 ->
  trms_to_vals ts = Some vs ->
  var_funs_exec xs (LibList.length vs) ->
  negb (LibListExec.mem var_eq f xs) ->
  H ==> (wpgen (LibListExec.combine (f::xs) (v0::vs)) t1) Q ->
  triple t H Q.
Proof using.
  introv -> E M1 F N1 M2. rewrite var_funs_exec_eq in F. rew_bool_eq in F.
  lets HL: (proj32 F). rewrite* LibListExec.combine_eq in M2; [|rew_list*].
  lets Nxs: (proj33 F). lets ->: trms_to_vals_spec (rm M1).
  rewrite LibListExec.mem_eq in N1; [| applys var_eq_spec ]. rew_bool_eq in N1.
  rewrite <- wp_equiv. xchange (rm M2). xchange wpgen_sound.
  applys wp_eval_like. applys* eval_like_trm_apps_fixs.
Qed.

Tactic Notation "xwp" :=
  intros;
  first [ applys xwp_lemma_funs;
          [ prove_eq_trm_apps
          | prove_eq_val_funs
          | reflexivity
          | try reflexivity
          | ]
        | applys xwp_lemma_fixs;
          [ prove_eq_trm_apps
          | prove_eq_val_fix_trm_funs
          | reflexivity
          | try reflexivity
          | try reflexivity
          | ] ];
  xwp_simpl.

(* ================================================================= *)
(** ** Specification of Array Operations *)

** 배열 연산의 명세

(** See chapter [Array]. *)

[Array]를 참고하자.

(* ================================================================= *)
(** ** Specification of Record Operations *)

** 레코드 연산의 명세

(** The chapter [Struct] shows how to these specifications may be
    realized. *)

[Struct]에서는 이 명세를 구현하는 방법을 살펴본다.

Implicit Types k : nat.

(* ----------------------------------------------------------------- *)
(** *** Representation of Records *)

*** 레코드의 표현

(** A field name is implemented as a natural number *)

필드 이름은 자연수로 구현한다.

Definition field : Type := nat.

(** A record field is described as the pair of a field and a value stored
    in that field. *)

레코드 필드는 필드 이름과 그 필드에 저장된 값의 쌍으로 나타낸다.

Definition hrecord_field : Type := (field * val).

(** A record consists of a list of fields. *)

레코드는 필드 목록으로 이루어진다.

Definition hrecord_fields : Type := list hrecord_field.

Implicit Types kvs : hrecord_fields.

(** Record fields syntax, e.g., [`{ head := x; tail := q }]. *)

레코드 필드 구문의 예는 [`{ head := x; tail := q }]다.

Notation "`{ k1 := v1 }" :=
  ((k1,(v1:val))::nil)
  (at level 0, k1 at level 0, only parsing)
  : val_scope.

Notation "`{ k1 := v1 ; k2 := v2 }" :=
  ((k1,(v1:val))::(k2,(v2:val))::nil)
  (at level 0, k1, k2 at level 0, only parsing)
  : val_scope.

Notation "`{ k1 := v1 ; k2 := v2 ; k3 := v3 }" :=
  ((k1,(v1:val))::(k2,(v2:val))::(k3,(v3:val))::nil)
  (at level 0, k1, k2, k3 at level 0, only parsing)
  : val_scope.

Notation "`{ k1 := v1 }" :=
  ((k1,v1)::nil)
  (at level 0, k1 at level 0, only printing)
  : val_scope.

Notation "`{ k1 := v1 ; k2 := v2 }" :=
  ((k1,v1)::(k2,v2)::nil)
  (at level 0, k1, k2 at level 0, only printing)
  : val_scope.

Notation "`{ k1 := v1 ; k2 := v2 ; k3 := v3 }" :=
  ((k1,v1)::(k2,v2)::(k3,v3)::nil)
  (at level 0, k1, k2, k3 at level 0, only printing)
  : val_scope.

Open Scope val_scope.

(** [hrecord kvs p], written [p ~~~> kvs], describes a record at location [p],
    with fields described by the list [kvs]. *)

[hrecord kvs p]를 [p ~~~> kvs]로 쓴다. 이는 위치 [p]의 레코드를 나타내며 필드는 목록 [kvs]가
기술한다.

Parameter hrecord : forall (kvs:hrecord_fields) (p:loc), hprop.

Notation "p '~~~>' kvs" := (hrecord kvs p)
  (at level 32) : hprop_scope.

(** The heap predicate [hrecord kvs p] captures in particular the invariant
    that the location [p] is not null. *)

힙 술어 [hrecord kvs p]는 특히 위치 [p]가 널이 아니라는 불변식을 포함한다.

Parameter hrecord_not_null : forall p kvs,
  hrecord kvs p ==> hrecord kvs p \* \[p <> null].

(* ----------------------------------------------------------------- *)
(** *** Read Operation on Record Fields *)

*** 레코드 필드 읽기

(** [val_get_field k p], written [p'.k], reads field [k] from the record
    at location [p]. *)

[val_get_field k p]는 [p'.k]로 쓰며, 위치 [p]에 있는 레코드의 필드 [k]를 읽는다.

Parameter val_get_field : field -> val.

Notation "t1 '`.' k" :=
  (val_get_field k t1)
  (in custom trm at level 56, k at level 0, format "t1 '`.' k" ) : trm_scope.

(** Generator of specifications of [val_get_field]. *)

[val_get_field]의 명세 생성기

Fixpoint hfields_lookup (k:field) (kvs:hrecord_fields) : option val :=
  match kvs with
  | nil => None
  | (ki,vi)::kvs' => if Nat.eq_dec k ki
                       then Some vi
                       else hfields_lookup k kvs'
  end.

(** Specification of [val_get_field] in terms of [hrecord]. *)

[hrecord]로 기술한 [val_get_field]의 명세

Parameter triple_get_field_hrecord : forall kvs p k v,
  hfields_lookup k kvs = Some v ->
  triple (val_get_field k p)
    (hrecord kvs p)
    (fun r => \[r = v] \* hrecord kvs p).

(* ----------------------------------------------------------------- *)
(** *** Write Operation on Record Fields *)

*** 레코드 필드 쓰기

(** [val_set_field k p v], written [Set p'.k ':= v], update the contents
    of the field [k] from the record at location [p], with the value [v]. *)

[val_set_field k p v]는 [Set p'.k ':= v]로 쓰며, 위치 [p]에 있는 레코드의 필드 [k]를 값 [v]로
갱신한다.

Parameter val_set_field : field -> val.

Notation "t1 '`.' k ':=' t2" :=
  (val_set_field k t1 t2)
  (in custom trm at level 56,
   k at level 0, format "t1 '`.' k  ':='  t2")
   : trm_scope.

(** Generator of specifications for [val_set_field]. *)

[val_set_field]의 명세 생성기

Fixpoint hfields_update (k:field) (v:val) (kvs:hrecord_fields)
                        : option hrecord_fields :=
  match kvs with
  | nil => None
  | (ki,vi)::kvs' => if Nat.eq_dec k ki
                   then Some ((k,v)::kvs')
                   else match hfields_update k v kvs' with
                        | None => None
                        | Some LR => Some ((ki,vi)::LR)
                        end
  end.

(** Specification of [val_set_field] in terms of [hrecord]. *)

[hrecord]로 기술한 [val_set_field]의 명세

Parameter triple_set_field_hrecord : forall kvs kvs' k p v,
  hfields_update k v kvs = Some kvs' ->
  triple (val_set_field k p v)
    (hrecord kvs p)
    (fun _ => hrecord kvs' p).

(* ----------------------------------------------------------------- *)
(** *** Allocation of Records *)

*** 레코드 할당

(** [val_alloc_hrecord ks] allocates a record with fields [ks], storing
    uninitialized contents. *)

[val_alloc_hrecord ks]는 필드 목록이 [ks]이고 값은 아직 초기화하지 않은 레코드를 할당한다.

Parameter val_alloc_hrecord : forall (ks:list field), trm.

Parameter triple_alloc_hrecord : forall ks,
  ks = nat_seq 0 (LibListExec.length ks) ->
  triple (val_alloc_hrecord ks)
    \[]
    (funloc p => hrecord (LibListExec.map (fun k => (k,val_uninit)) ks) p).

(** An arity-generic version of the definition of allocation combined with
    initialization is beyond the scope of this course. We only include
    constructors for arity 2 and 3. *)

이 강의에서는 필드 수에 관계없이 할당과 초기화를 함께 처리하는 일반적인 정의까지 다루지는
않는다. 필드가 2개 또는 3개인 경우의 생성자만 제시한다.

(** [val_new_record_2 k1 k2 v1 v2], written [`{ k1 := v1 ; k2 := v2 }],
    allocates a record with two fields and initialize the fields. *)

[val_new_record_2 k1 k2 v1 v2]를 [`{ k1 := v1 ; k2 := v2 }]로 쓴다. 이 연산은 필드가 두 개인
레코드를 할당하고 필드를 초기화한다.

Parameter val_new_hrecord_2 : forall (k1:field) (k2:field), val.

Notation "`{ k1 := v1 ; k2 := v2 }" :=
  (val_new_hrecord_2 k1 k2 v1 v2)
  (in custom trm at level 65,
   k1, k2 at level 0,
   v1, v2 at level 65) : trm_scope.

Open Scope trm_scope.

Parameter triple_new_hrecord_2 : forall k1 k2 v1 v2,
  k1 = 0%nat ->
  k2 = 1%nat ->
  triple <{ `{ k1 := v1; k2 := v2 } }>
    \[]
    (funloc p => p ~~~> `{ k1 := v1 ; k2 := v2 }).

#[global] Hint Resolve val_new_hrecord_2 : triple.

(** [val_new_record_3 k1 k2 k3 v1 v2 v3], written
    [`{ k1 := v1 ; k2 := v2 ; k3 := v3 }],
    allocates a record with three fields and initialize the fields. *)

[val_new_record_3 k1 k2 k3 v1 v2 v3]를 [`{ k1 := v1 ; k2 := v2 ; k3 := v3 }]로 쓴다. 이 연산은
필드가 세 개인 레코드를 할당하고 필드를 초기화한다.

Parameter val_new_hrecord_3 : forall (k1:field) (k2:field) (k3:field), val.

Notation "`{ k1 := v1 ; k2 := v2 ; k3 := v3 }" :=
  (val_new_hrecord_3 k1 k2 k3 v1 v2 v3)
  (in custom trm at level 65,
   k1, k2, k3 at level 0,
   v1, v2, v3 at level 65) : trm_scope.

Parameter triple_new_hrecord_3 : forall k1 k2 k3 v1 v2 v3,
  k1 = 0%nat ->
  k2 = 1%nat ->
  k3 = 2%nat ->
  triple <{ `{ k1 := v1; k2 := v2; k3 := v3 } }>
    \[]
    (funloc p => p ~~~> `{ k1 := v1 ; k2 := v2 ; k3 := v3 }).

#[global] Hint Resolve val_new_hrecord_3 : triple.

(* ----------------------------------------------------------------- *)
(** *** Deallocation of Records *)

*** 레코드 해제

(** [val_dealloc_hrecord p], written [delete p], deallocates the record
    at location [p]. *)

[val_dealloc_hrecord p]를 [delete p]로 쓴다. 위치 [p]에 있는 레코드를 해제한다.

Parameter val_dealloc_hrecord : val.

Notation "'delete'" :=
  (trm_val val_dealloc_hrecord)
  (in custom trm at level 0) : trm_scope.

Parameter triple_dealloc_hrecord : forall kvs p,
  triple (val_dealloc_hrecord p)
    (hrecord kvs p)
    (fun _ => \[]).

#[global] Hint Resolve triple_dealloc_hrecord : triple.

(* ----------------------------------------------------------------- *)
(** *** Extending [xapp] to Support Record Access Operations *)

*** 레코드 접근 연산을 지원하도록 [xapp] 확장하기

(** The tactic [xapp] is refined to automatically invoke the lemmas
    [triple_get_field_hrecord] and [triple_set_field_hrecord]. *)

[xapp]이 보조정리 [triple_get_field_hrecord]와 [triple_set_field_hrecord]를 자동으로 호출하도록
확장한다.

Parameter xapp_get_field_lemma : forall H k p Q,
  H ==> \exists kvs, (hrecord kvs p) \*
     match hfields_lookup k kvs with
     | None => \[False]
     | Some v => ((fun r => \[r = v] \* hrecord kvs p) \--* protect Q) end ->
  H ==> wpgen_app (val_get_field k p) Q.

Parameter xapp_set_field_lemma : forall H k p v Q,
  H ==> \exists kvs, (hrecord kvs p) \*
     match hfields_update k v kvs with
     | None => \[False]
     | Some kvs' => ((fun _ => hrecord kvs' p) \--* protect Q) end ->
  H ==> wpgen_app (val_set_field k p v) Q.

Ltac xapp_nosubst_for_records tt ::=
  first [ applys xapp_set_field_lemma; xsimpl; simpl; xapp_simpl
        | applys xapp_get_field_lemma; xsimpl; simpl; xapp_simpl ].

(* ----------------------------------------------------------------- *)
(** *** Extending [xsimpl] to Simplify Record Equalities *)

*** 레코드 등식을 단순화하도록 [xsimpl] 확장하기

(** [fequals_fields] simplifies equalities between values of types
    [hrecord_fields], i.e. list of pairs of field names and values. *)

[fequals_fields]는 [hrecord_fields] 타입 값, 즉 필드 이름과 값의 쌍으로 이루어진 목록 사이의
등식을 단순화한다.

Ltac fequals_fields :=
  match goal with
  | |- nil = nil => reflexivity
  | |- cons _ _ = cons _ _ => applys args_eq_2; [ fequals | fequals_fields ]
  end.

(** At this point, the tactic [xsimpl] is refined to take into account
    simplifications of predicates of the form [p ~~~> kvs]. The idea is to find
    a matching predicate of the form [p ~~~> kvs'] on the right-hand side of
    the entailment, then to simplify the list equality [kvs = kvs']. *)

이제 [xsimpl]이 [p ~~~> kvs] 꼴의 술어도 단순화하도록 확장한다. 함의 오른쪽에서 이에 대응하는
[p ~~~> kvs']를 찾아 목록의 등식 [kvs = kvs']를 단순화하는 방식이다.

Ltac xsimpl_hook_hrecord p :=
  xsimpl_pick_st ltac:(fun H' =>
    match H' with hrecord ?kvs' p =>
      constr:(true) end);
  apply xsimpl_lr_cancel_eq;
  [ fequal; first [ reflexivity | try fequals_fields ] | ].

Ltac xsimpl_hook H ::=
  match H with
  | hsingle ?p ?v => xsimpl_hook_hsingle p
  | hrecord ?kvs ?p => xsimpl_hook_hrecord p
  end.

(* ################################################################# *)
(** * Demo Programs *)

* 예제 프로그램

Module DemoPrograms.
Export ProgramSyntax.

(* ----------------------------------------------------------------- *)
(** *** Definition and Verification of [incr]. *)

*** [incr]의 정의와 검증

(** Here is an implementation of the increment function,
    written in A-normal form.

다음은 A-정규형으로 작성한 증가 함수다.

OCaml:

   let incr p =
       let n = !p in
       let m = n + 1 in
       p := m

The notation ['p] stands for [("x":var)]. It is defined in [LibSepVar.v]. *)

['p] 표기는 [("x":var)]를 뜻한다. [LibSepVar.v]에 정의되어 있다.

Definition incr : val :=
  <{ fun 'p =>
     let 'n = ! 'p in
     let 'm = 'n + 1 in
     'p := 'm }>.

(** Here is the Separation Logic triple specifying increment.
    And the proof follows. Note that the script contains explicit
    references to the specification lemmas of the functions being
    called (e.g. [triple_get] for the [get] operation). The actual
    CFML2 setup is able to automatically infer those names. *)

다음은 증가 연산의 명세를 나타내는 분리 논리 트리플과 그 증명이다. 증명 스크립트는 호출하는
함수의 명세 보조정리를 직접 지정한다. 예를 들어 [get] 연산에는 [triple_get]을 쓴다. 실제 CFML2
설정에서는 이 이름들을 자동으로 추론할 수 있다.

Lemma triple_incr : forall (p:loc) (n:int),
  triple (incr p)
    (p ~~> n)
    (fun _ => (p ~~> (n+1))).
Proof using.
  xwp. xapp. xapp. xapp. xsimpl*.
Qed.

(** We register this specification so that it may be automatically invoked
    in further examples. *)

뒤의 예제에서 자동으로 호출할 수 있도록 이 명세를 등록한다.

#[global] Hint Resolve triple_incr : triple.

(** Alternative definition using variable names without quotes, obtained
    by importing the module [Vars] from [LibSepVar.v]. *)

[LibSepVar.v]에서 [Vars] 모듈을 가져오면 변수 이름에 따옴표를 쓰지 않는 다른 정의도 가능하다.

Module Export Def_incr. Import Vars.

Definition incr' : val :=
  <{ fun p =>
       let n = ! p in
       let m = n + 1 in
       p := m }>.

End Def_incr.

Lemma triple_incr' : forall (p:loc) (n:int),
  triple (incr' p)
    (p ~~> n)
    (fun _ => (p ~~> (n+1))).
Proof using.
  xwp. xapp. xapp. xapp. xsimpl*.
Qed.

(* ----------------------------------------------------------------- *)
(** *** The Decrement Function *)

*** 감소 함수

Definition decr : val :=
  <{ fun 'p =>
       let 'n = ! 'p in
       let 'm = 'n - 1 in
       'p := 'm }>.

Module Export Def_decr. Import Vars.

Definition decr : val :=
  <{ fun p =>
       let n = !p in
       let m = n - 1 in
       p := m }>.

End Def_decr.

Lemma triple_decr : forall (p:loc) (n:int),
  triple (trm_app decr p)
    (p ~~> n)
    (fun _ => p ~~> (n-1)).
Proof using.
  xwp. xapp. xapp. xapp. xsimpl*.
Qed.

#[global] Hint Resolve triple_decr : triple.

(* ----------------------------------------------------------------- *)
(** *** Definition and Verification of [mysucc]. *)

*** [mysucc]의 정의와 검증

(** Another example, involving a call to [incr]. *)

[incr] 호출을 포함하는 예제다.

Module Export Def_mysucc. Import Vars.

Definition mysucc : val :=
  <{ fun n =>
       let r = ref n in
       incr r;
       let x = !r in
       free r;
       x }>.

End Def_mysucc.

Lemma triple_mysucc : forall n,
  triple (trm_app mysucc n)
    \[]
    (fun v => \[v = n+1]).
Proof using.
  xwp. xapp. intros r. xapp. xapp. xapp. xval. xsimpl. auto.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Definition and Verification of [myrec]. *)

*** [myrec]의 정의와 검증

(** Another example, involving a function involving 3 arguments, as
    well as record operations.

인자를 3개 받는 함수와 레코드 연산을 함께 쓰는 예제다.

OCaml:

   let myrec r n1 n2 =
      r.myfield := r.myfield + n1 + n2
*)

Definition myfield : field := 0%nat.

Module Export Def_myrec. Import Vars.

Definition myrec : val :=
  <{ fun p n1 n2 =>
       let n = (p`.myfield) in
       let m1 = n + n1 in
       let m2 = m1 + n2 in
       p`.myfield := m2 }>.

Lemma triple_myrec : forall (p:loc) (n n1 n2:int),
  triple (myrec p n1 n2)
    (p ~~~> `{ myfield := n})
    (fun _ => p ~~~> `{ myfield := (n+n1+n2) }).
Proof using.
  xwp. xapp. xapp. xapp. xapp. xsimpl.
Qed.

End Def_myrec.

(* ----------------------------------------------------------------- *)
(** *** Definition and Verification of [myfun]. *)

*** [myfun]의 정의와 검증

(** Another example involving a local function definition. *)

지역 함수 정의를 포함하는 또 다른 예제다.

Module Export Def_myfun. Import Vars.

Definition myfun : val :=
  <{ fun p =>
       let f = (fun_ u => incr p) in
       f();
       f() }>.

End Def_myfun.

Lemma triple_myfun : forall (p:loc) (n:int),
  triple (myfun p)
    (p ~~> n)
    (fun _ => p ~~> (n+2)).
Proof using.
  xwp.
  xfun (fun (f:val) => forall (m:int),
    triple (f())
      (p ~~> m)
      (fun _ => p ~~> (m+1))); intros f Hf.
  { intros. applys Hf. clear Hf. xapp. xsimpl. }
  xapp. xapp.
  replace (n+1+1) with (n+2); [|math]. xsimpl.
Qed.

(* ----------------------------------------------------------------- *)
(** *** Demo of a Function with Multiple Arguments. *)

*** 여러 인자를 받는 함수 예제

Definition project_32 : val :=
  <{ fun 'a 'b 'c => 'b }>.

Lemma triple_project_32 : forall (a b c : int),
  triple (project_32 a b c)
    \[]
    (fun r => \[r = b]).
Proof using. xwp. xval. xsimpl*. Qed.

Definition project_32_rec : val :=
  <{ fix 'f 'a 'b 'c => if false then 'f 'b end }>.

Lemma triple_project_32_rec : forall (a b c : int),
  triple (project_32_rec a b c)
    \[]
    (fun _ => \[]).
Proof using. xwp. xif; auto_false. intros _. xval. xsimpl. Qed.

End DemoPrograms.

(* 2026-08-24 10:09 *)

-/

private def framedPost (f : Heap) (Q : Post) : Post := fun v h =>
  ∃ s, disjoint s f ∧ Q v s ∧ h = union s f

private theorem framedEval {s t Q} (run : Eval s t Q) (f : Heap) (d : disjoint s f) :
    Eval (union s f) t (framedPost f Q) := by
  induction run with
  | val hv => exact .val ⟨_, d, hv, rfl⟩
  | fn hv => exact .fn ⟨_, d, hv, rfl⟩
  | fixpoint hv => exact .fixpoint ⟨_, d, hv, rfl⟩
  | appLeft notVal _ _ ih₁ ih₂ =>
    apply Eval.appLeft notVal (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | appRight notVal _ _ ih₁ ih₂ =>
    apply Eval.appRight notVal (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | appFn _ ih => exact .appFn (ih d)
  | appFix _ ih => exact .appFix (ih d)
  | seq _ _ ih₁ ih₂ =>
    apply Eval.seq (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | letIn _ _ ih₁ ih₂ =>
    apply Eval.letIn (ih₁ d)
    rintro v _ ⟨s', ds, hs, rfl⟩
    exact ih₂ v s' hs ds
  | ite b _ ih => exact .ite b (ih d)
  | unop op post => exact .unop op (fun v hv => ⟨_, d, post v hv, rfl⟩)
  | binop op post => exact .binop op (fun v hv => ⟨_, d, post v hv, rfl⟩)
  | @ref small _ _ post =>
    apply Eval.ref
    intro p fresh
    classical
    have noneAt : (union small f).get p = none := by
      apply Classical.byContradiction
      exact fresh
    obtain ⟨localFree, frameFree⟩ := union_get_none.mp noneAt
    exact ⟨_, disjoint_update _ d frameFree, post p (fun h => h localFree), update_union ..⟩
  | get found post => exact .get (get_union_of_some found) ⟨_, d, post, rfl⟩
  | set allocated post =>
    exact .set (indom_union_left allocated)
      ⟨_, disjoint_update _ d ((d _).resolve_left allocated), post, update_union ..⟩
  | free allocated post =>
    exact .free (indom_union_left allocated)
      ⟨_, disjoint_remove _ d, post, remove_union _ _ _ ((d _).resolve_left allocated)⟩

theorem eval_frame {s t Q} (run : Eval s t Q) (f : Heap) (d : disjoint s f) :
    Eval (union s f) t (fun v => hstar (Q v) (· = f)) := by
  apply eval_conseq (framedEval run f d)
  rintro v h ⟨a, da, qa, rfl⟩
  exact ⟨a, f, da, qa, rfl, rfl⟩

theorem triple_frame {t : Trm} {P F : Hprop} {Q : Post} (run : triple t P Q) :
    triple t (hstar P F) (fun v => hstar (Q v) F) := by
  rintro _ ⟨s, f, ds, ps, ff, rfl⟩
  apply eval_conseq (framedEval (run s ps) f ds)
  rintro v _ ⟨s', ds', qs', rfl⟩
  exact ⟨s', f, ds', qs', ff, rfl⟩

theorem qimpl_refl (Q : Post) : qimpl Q Q := fun _ => himpl_refl _

theorem hstar_intro {P Q : Hprop} {a b : Heap} (pa : P a) (qb : Q b) (d : disjoint a b) :
    hstar P Q (union a b) := ⟨a, b, d, pa, qb, rfl⟩

theorem hstar_hexists (J : α → Hprop) (F : Hprop) :
    hstar (hexists J) F = hexists (fun x => hstar (J x) F) := by
  apply himpl_antisymm
  · rintro h ⟨a,b,d,⟨x,p⟩,fb,e⟩
    exact ⟨x,a,b,d,p,fb,e⟩
  · rintro h ⟨x,a,b,d,p,fb,e⟩
    exact ⟨a,b,d,⟨x,p⟩,fb,e⟩

theorem hstar_hforall (P : Hprop) (J : α → Hprop) :
    himpl (hstar (hforall J) P) (hforall (fun x => hstar (J x) P)) := by
  rintro h ⟨a,b,d,pa,pb,e⟩ x
  exact ⟨a,b,d,pa x,pb,e⟩

theorem himpl_frame_l {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar P F) (hstar Q F) := hstar_mono imp (himpl_refl F)

theorem himpl_frame_r {P Q : Hprop} (F : Hprop) (imp : himpl P Q) :
    himpl (hstar F P) (hstar F Q) := hstar_mono (himpl_refl F) imp

theorem himpl_hexists_l {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl (J x) P) :
    himpl (hexists J) P := fun h ⟨x,p⟩ => m x h p

theorem himpl_hexists_r {P : Hprop} {J : α → Hprop} (x : α) (m : himpl P (J x)) :
    himpl P (hexists J) := fun h p => ⟨x,m h p⟩

theorem himpl_hexists {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hexists J) (hexists K) := fun h ⟨x,p⟩ => ⟨x,m x h p⟩

theorem himpl_hforall_r {P : Hprop} {J : α → Hprop} (m : ∀ x, himpl P (J x)) :
    himpl P (hforall J) := fun h p x => m x h p

theorem himpl_hforall_l {P : Hprop} {J : α → Hprop} (x : α) (m : himpl (J x) P) :
    himpl (hforall J) P := fun h p => m h (p x)

theorem himpl_hforall {J K : α → Hprop} (m : ∀ x, himpl (J x) (K x)) :
    himpl (hforall J) (hforall K) := fun h holds x => m x h (holds x)

theorem hstar_hsingle_same_loc (p : Loc) (v w : Val) :
    himpl (hstar (hsingle p v) (hsingle p w)) (hpure False) := by
  rintro h ⟨a,b,d,(rfl : a = single p v),(rfl : b = single p w),_⟩
  exact False.elim ((disjoint_single_single ..).mp d rfl)

theorem xchange_lemma {P P' H H' F : Hprop} (changeP : himpl P P')
    (find : himpl H (hstar P F)) (finish : himpl (hstar P' F) H') : himpl H H' :=
  himpl_trans find (himpl_trans (himpl_frame_l F changeP) finish)

theorem triple_ref (v : Val) : triple (unary .ref v) hempty
    (fun r => hexists (fun p => hstar (hpure (r = .loc p)) (hsingle p v))) := by
  rintro s (rfl : s = empty)
  apply Eval.ref
  intro p _
  refine ⟨p, (hstar_pure_l _ _ _).mpr ⟨rfl, ?_⟩⟩
  exact update_empty _ _

theorem triple_get (v : Val) (p : Loc) : triple (unary .get (.loc p)) (hsingle p v)
    (fun r => hstar (hpure (r = v)) (hsingle p v)) := by
  rintro s (rfl : s = single p v)
  exact Eval.get (by simp) ((hstar_pure_l _ _ _).mpr ⟨rfl,rfl⟩)

theorem triple_set' (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old)
      (fun r => hstar (hpure (r = .unit)) (hsingle p v)) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl)
    ((hstar_pure_l _ _ _).mpr ⟨rfl, update_single p v old⟩)

theorem triple_set (old v : Val) (p : Loc) :
    triple (binary .set (.loc p) v) (hsingle p old) (fun _ => hsingle p v) := by
  rintro s (rfl : s = single p old)
  exact Eval.set ((indom_single_eq ..).mpr rfl) (update_single p v old)

theorem triple_free' (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun r => hpure (r = .unit)) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) ⟨rfl, remove_single p v⟩

theorem triple_free (v : Val) (p : Loc) :
    triple (unary .free (.loc p)) (hsingle p v) (fun _ => hempty) := by
  rintro s (rfl : s = single p v)
  exact Eval.free ((indom_single_eq ..).mpr rfl) (remove_single p v)

end SLF.LibSepReference
