import SoftwareFoundation.«06_SLF».ch17_LibSepFmap
import SoftwareFoundation.«06_SLF».ch18_LibSepVar

namespace SLF.LibSepMinimal

/-
(** * LibSepMinimal: Appendix - Minimalistic Soundness Proof *)

* LibSepMinimal: 부록 — 최소한의 건전성 증명

(** This file contains a stand-alone, minimalistic formalization of the
    soundness of Separation Logic reasoning rules with respect to an
    omni-big-step semantics. For a development grounded with respect to a
    small-step semantics, see the two approaches described in chapter
    [Triples]. *)

이 파일에서는 모든 실행 경로를 다루는 큰 단계 의미론에 대해 분리 논리 추론 규칙이 건전함을
독립적으로 형식화한다. 형식화에 필요한 내용만 담았다. 작은 단계 의미론을 토대로 한 두 가지
방법은 [Triples]에서 다룬다.

(* ################################################################# *)
(** * Source Language *)

* 대상 언어

(* ================================================================= *)
(** ** Syntax *)

** 구문

Set Implicit Arguments.
From SLF Require Export LibString LibCore.
From SLF Require Export LibSepTLCbuffer LibSepFmap.
Module Fmap := LibSepFmap.

(** Variables are defined as strings, [var_eq] denotes boolean comparison. *)

변수는 문자열로 정의한다. [var_eq]는 두 변수를 비교해 불리언 값을 돌려준다.

Definition var : Type := string.

Definition var_eq := String.string_dec.

(** Locations are defined as natural numbers. *)

메모리 위치는 자연수로 정의한다.

Definition loc : Type := nat.

(** Primitive operations include memory operations, as well as addition and
    division to illustrate a total and a partial arithmetic operations. *)

기본 연산에는 메모리 연산이 들어간다. 모든 입력에서 정의되는 산술 연산과 일부 입력에서만
정의되는 산술 연산의 예로 덧셈과 나눗셈도 넣는다.


-/

open SLF.LibSepFmap SLF.LibSepVar

abbrev Loc := Nat

inductive Prim where
  | ref | get | set | free | add | div | rand

mutual
  inductive Val where
    | unit
    | bool (b : Bool)
    | int (n : Int)
    | loc (p : Loc)
    | prim (op : Prim)
    | fixpoint (f x : Var) (body : Trm)

  inductive Trm where
    | val (v : Val)
    | var (x : Var)
    | fixpoint (f x : Var) (body : Trm)
    | app (t u : Trm)
    | letIn (x : Var) (t u : Trm)
    | ite (c t u : Trm)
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

/-
Inductive prim : Type :=
  | val_ref : prim
  | val_get : prim
  | val_set : prim
  | val_free : prim
  | val_add : prim
  | val_div : prim
  | val_rand : prim.

(** The grammar of closed values (assumed to contain no free variables)
    includes values of ground types, primitive operations, and closures. *)

닫힌 값에는 자유 변수가 없다고 가정한다. 닫힌 값의 문법에는 기초 타입의 값, 기본 연산, 클로저가
들어간다.

Inductive val : Type :=
  | val_unit : val
  | val_bool : bool -> val
  | val_int : int -> val
  | val_loc : loc -> val
  | val_prim : prim -> val
  | val_fix : var -> var -> trm -> val

(** The grammar of terms includes closed values, variables, functions,
    applications, let-binding and conditional. *)

항의 문법에는 닫힌 값, 변수, 함수, 함수 적용, let 바인딩, 조건식이 들어간다.

with trm : Type :=
  | trm_val : val -> trm
  | trm_var : var -> trm
  | trm_fix : var -> var -> trm -> trm
  | trm_app : trm -> trm -> trm
  | trm_let : var -> trm -> trm -> trm
  | trm_if : trm -> trm -> trm -> trm.

(** Coercions are used to improve conciseness in the statment of evaluation
    rules. *)

평가 규칙을 간결하게 적기 위해 암묵적 형 변환을 사용한다.

Coercion val_bool : bool >-> val.
Coercion val_int : Z >-> val.
Coercion val_loc : loc >-> val.
Coercion val_prim : prim >-> val.
Coercion trm_val : val >-> trm.
Coercion trm_var : var >-> trm.
Coercion trm_app : trm >-> Funclass.

(** The type of values is inhabited (useful for finite map operations). *)

값 타입에는 적어도 하나의 값이 있다. 이는 유한 맵 연산에서 유용하다.

Global Instance Inhab_val : Inhab val.
Proof. apply (Inhab_of_val val_unit). Qed.

(** A heap, a.k.a. heap, consists of a finite map from location to values.
    Finite maps are formalized in the file [LibSepFmap.v]. (We purposely do not
    use TLC's finite map library to avoid complications with typeclasses.) *)

힙은 위치를 값에 대응시키는 유한 맵이다. 유한 맵은 [LibSepFmap.v]에서 형식화했다. 타입
클래스에서 생기는 복잡성을 피하려고 TLC의 유한 맵 라이브러리는 쓰지 않았다.

Definition heap : Type := fmap loc val.

(** Implicit types associate meta-variable with types. *)

암묵적 타입 선언으로 메타변수에 타입을 지정한다.

Implicit Types f : var.
Implicit Types b : bool.
Implicit Types p : loc.
Implicit Types n : int.
Implicit Types v w r : val.
Implicit Types t : trm.
Implicit Types s h : heap.

(* ================================================================= *)
(** ** Semantics *)

** 의미론

(** The standard capture-avoiding substitution is written [subst y w t]. *)

일반적인 포획 회피 치환을 [subst y w t]로 쓴다.

Fixpoint subst (y:var) (w:val) (t:trm) : trm :=
  let aux t := subst y w t in
  let if_y_eq x t1 t2 := if var_eq x y then t1 else t2 in
  match t with
  | trm_val v => trm_val v
  | trm_var x => if_y_eq x (trm_val w) t
  | trm_fix f x t1 => trm_fix f x (if_y_eq f t1 (if_y_eq x t1 (aux t1)))
  | trm_app t1 t2 => trm_app (aux t1) (aux t2)
  | trm_let x t1 t2 => trm_let x (aux t1) (if_y_eq x t2 (aux t2))
  | trm_if t0 t1 t2 => trm_if (aux t0) (aux t1) (aux t2)
  end.

(* ================================================================= *)
(** ** Definition of Omni-Big-Step Semantics *)

** 모든 실행 경로를 다루는 큰 단계 의미론의 정의

Implicit Types Q : val->heap->Prop.


-/

def unary (p : Prim) (v : Val) : Trm := .app (.val (.prim p)) (.val v)

def binary (p : Prim) (v w : Val) : Trm := .app (unary p v) (.val w)

inductive Eval : Heap → Trm → Post → Prop where
  | val {s : Heap} {v : Val} {Q : Post} : Q v s → Eval s (.val v) Q
  | fixpoint {s : Heap} {f x : Var} {t : Trm} {Q : Post} : Q (.fixpoint f x t) s → Eval s (.fixpoint f x t) Q
  | appFix {s : Heap} {f x : Var} {t : Trm} {v : Val} {Q : Post} :
    Eval s (subst x v (subst f (.fixpoint f x t) t)) Q →
    Eval s (.app (.val (.fixpoint f x t)) (.val v)) Q
  | letIn {s : Heap} {x : Var} {t u : Trm} {Q : Post} (Q₁ : Post) :
    Eval s t Q₁ → (∀ v s', Q₁ v s' → Eval s' (subst x v u) Q) →
    Eval s (.letIn x t u) Q
  | ite {s : Heap} {b : Bool} {t u : Trm} {Q : Post} : Eval s (if b then t else u) Q →
    Eval s (.ite (.val (.bool b)) t u) Q
  | add {s : Heap} {a b : Int} {Q : Post} : Q (.int (a + b)) s → Eval s (binary .add (.int a) (.int b)) Q
  | div {s : Heap} {a b : Int} {Q : Post} : b ≠ 0 → Q (.int (Int.tdiv a b)) s →
    Eval s (binary .div (.int a) (.int b)) Q
  | rand {s : Heap} {n : Int} {Q : Post} : n > 0 → (∀ i, 0 ≤ i → i < n → Q (.int i) s) →
    Eval s (unary .rand (.int n)) Q
  | ref {s : Heap} {v : Val} {Q : Post} : (∀ p, ¬ indom s p → Q (.loc p) (update s p v)) →
    Eval s (unary .ref v) Q
  | get {s : Heap} {p : Loc} {v : Val} {Q : Post} : s.get p = some v → Q v s → Eval s (unary .get (.loc p)) Q
  | set {s : Heap} {p : Loc} {v : Val} {Q : Post} : indom s p → Q .unit (update s p v) →
    Eval s (binary .set (.loc p) v) Q
  | free {s : Heap} {p : Loc} {Q : Post} : indom s p → Q .unit (remove s p) →
    Eval s (unary .free (.loc p)) Q

/-
Inductive eval : heap -> trm -> (val->heap->Prop) -> Prop :=
  | eval_val : forall s v Q,
      Q v s ->
      eval s (trm_val v) Q
  | eval_fix : forall s f x t1 Q,
      Q (val_fix f x t1) s ->
      eval s (trm_fix f x t1) Q
  | eval_app_fix : forall s v1 v2 f x t1 Q,
      v1 = val_fix f x t1 ->
      eval s (subst x v2 (subst f v1 t1)) Q ->
      eval s (trm_app v1 v2) Q
  | eval_let : forall Q1 s x t1 t2 Q,
      eval s t1 Q1 ->
      (forall v1 s2, Q1 v1 s2 -> eval s2 (subst x v1 t2) Q) ->
      eval s (trm_let x t1 t2) Q
  | eval_if : forall s (b:bool) t1 t2 Q,
      eval s (if b then t1 else t2) Q ->
      eval s (trm_if (val_bool b) t1 t2) Q
  | eval_add : forall s n1 n2 Q,
      Q (val_int (n1 + n2)) s ->
      eval s (val_add (val_int n1) (val_int n2)) Q
  | eval_div : forall s n1 n2 Q,
      n2 <> 0 ->
      Q (val_int (Z.quot n1 n2)) s ->
      eval s (val_div (val_int n1) (val_int n2)) Q
  | eval_rand : forall s n Q,
      n > 0 ->
      (forall n1, 0 <= n1 < n -> Q n1 s) ->
      eval s (val_rand (val_int n)) Q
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

(* ================================================================= *)
(** ** Automation for Heap Equality and Heap Disjointness *)

** 힙의 동등성과 서로소성 증명 자동화

(** For goals asserting equalities between heaps, i.e., of the form [h1 = h2],
    we set up automation so that it performs some tidying: substitution,
    removal of empty heaps, normalization with respect to associativity. *)

[h1 = h2]처럼 두 힙이 같다는 목표는 자동화 전술이 치환을 수행하고 빈 힙을 제거한 뒤 결합법칙에
따라 정규화하도록 설정한다.

#[global] Hint Rewrite union_assoc union_empty_l union_empty_r : fmap.
#[global] Hint Extern 1 (_ = _ :> heap) => subst; autorewrite with fmap.

(** For goals asserting disjointness between heaps, i.e., of the form
    [Fmap.disjoint h1 h2], we set up automation to perform simplifications:
    substitution, exploit distributivity of the disjointness predicate over
    unions of heaps, and exploit disjointness with empty heaps. The tactic
    [jauto_set] used here comes from the TLC library; essentially, it destructs
    conjunctions and existentials. *)

[Fmap.disjoint h1 h2]처럼 두 힙이 서로소라는 목표에서도 치환을 수행한다. 이어서 힙의 합집합에
대한 서로소 술어의 분배 성질과, 빈 힙이 모든 힙과 서로소라는 성질로 식을 단순화한다. 여기서 쓰는
[jauto_set]은 TLC 라이브러리의 전술로, 주로 논리곱과 존재 명제를 분해한다.

#[global] Hint Resolve Fmap.disjoint_empty_l Fmap.disjoint_empty_r.
#[global] Hint Rewrite disjoint_union_eq_l disjoint_union_eq_r : disjoint.
#[global] Hint Extern 1 (Fmap.disjoint _ _) =>
  subst; autorewrite with rew_disjoint in *; jauto_set.

(* ################################################################# *)
(** * Heap Predicates and Entailment *)

* 힙 술어와 함의

(* ================================================================= *)
(** ** Extensionality Axioms *)

** 외연성 공리

(** Extensionality axioms are essential to assert equalities between heap
    predicates of type [hprop], and between postconditions, of type
    [val->hprop]. *)

[hprop] 타입의 힙 술어 두 개가 같다고 보이거나 [val->hprop] 타입의 사후 조건 두 개가 같다고
보이려면 외연성 공리가 필요하다.

Axiom functional_extensionality : forall A B (f g:A->B),
  (forall x, f x = g x) ->
  f = g.

Axiom propositional_extensionality : forall (P Q:Prop),
  (P <-> Q) ->
  P = Q.

(* ================================================================= *)
(** ** Core Heap Predicates *)

** 기본 힙 술어

(** The type of heap predicates is named [hprop]. *)

힙 술어의 타입은 [hprop]이다.

Definition hprop := heap -> Prop.

(** We bind a few more meta-variables. *)

메타변수를 몇 개 더 선언한다.

Implicit Types P : Prop.
Implicit Types H : hprop.

(** Core heap predicates, and their associated notations:

기본 힙 술어와 그 표기는 다음과 같다.

    - [\[]] denotes the empty heap predicate

- [\[]]는 빈 힙 술어다.
    - [\[P]] denotes a pure fact

- [\[P]]는 순수 명제를 나타낸다.
    - [p ~~> v] denotes a singleton heap

- [p ~~> v]는 셀이 하나뿐인 힙을 나타낸다.
    - [H1 \* H2] denotes the separating conjunction

- [H1 \* H2]는 분리곱을 나타낸다.
    - [Q1 \*+ H2] denotes the separating conjunction extending a postcondition

- [Q1 \*+ H2]는 사후 조건에 힙 술어를 덧붙이는 분리곱이다.
    - [\exists x, H] denotes an existential

- [\exists x, H]는 존재 한정이다.
    - [\forall x, H] denotes a universal. *)

- [\forall x, H]는 전칭 한정이다.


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

Definition hpure (P:Prop) : hprop := (* encoded as [\exists (p:P), \[]] *)

[\exists (p:P), \[]]로 표현한다.
  hexists (fun (p:P) => hempty).

Declare Scope hprop_scope.

Notation "\[]" := (hempty)
  (at level 0) : hprop_scope.

Notation "\[ P ]" := (hpure P)
  (at level 0, format "\[ P ]") : hprop_scope.

Notation "p '~~>' v" := (hsingle p v) (at level 32) : hprop_scope.

Notation "H1 '\*' H2" := (hstar H1 H2)
  (at level 41, right associativity) : hprop_scope.

Notation "Q \*+ H" := (fun x => hstar (Q x) H)
  (at level 40) : hprop_scope.

Notation "'\exists' x1 .. xn , H" :=
  (hexists (fun x1 => .. (hexists (fun xn => H)) ..))
  (at level 39, x1 binder, H at level 50, right associativity,
   format "'[' '\exists' '/ '  x1  ..  xn , '/ '  H ']'") : hprop_scope.

Notation "'\forall' x1 .. xn , H" :=
  (hforall (fun x1 => .. (hforall (fun xn => H)) ..))
  (at level 39, x1 binder, H at level 50, right associativity,
   format "'[' '\forall' '/ '  x1  ..  xn , '/ '  H ']'") : hprop_scope.

(* ================================================================= *)
(** ** Entailment *)

** 함의

Declare Scope hprop_scope.
Open Scope hprop_scope.

(** Entailment for heap predicates, written [H1 ==> H2]. *)

힙 술어 사이의 함의는 [H1 ==> H2]로 쓴다.

Definition himpl (H1 H2:hprop) : Prop :=
  forall h, H1 h -> H2 h.

Notation "H1 ==> H2" := (himpl H1 H2) (at level 55) : hprop_scope.

(** Entailment between postconditions, written [Q1 ===> Q2] *)

사후 조건 사이의 함의는 [Q1 ===> Q2]로 쓴다.

Definition qimpl A (Q1 Q2:A->hprop) : Prop :=
  forall (v:A), Q1 v ==> Q2 v.

Notation "Q1 ===> Q2" := (qimpl Q1 Q2) (at level 55) : hprop_scope.

(** Entailment defines an order on heap predicates *)

함의는 힙 술어 사이에 순서를 정의한다.

Lemma himpl_refl : forall H,
  H ==> H.
Proof. introv M. auto. Qed.

Lemma himpl_trans : forall H2 H1 H3,
  (H1 ==> H2) ->
  (H2 ==> H3) ->
  (H1 ==> H3).
Proof. introv M1 M2. unfolds* himpl. Qed.

Lemma himpl_antisym : forall H1 H2,
  (H1 ==> H2) ->
  (H2 ==> H1) ->
  (H1 = H2).
Proof. introv M1 M2. applys pred_ext_1. intros h. iff*. Qed.

Lemma qimpl_refl : forall Q,
  Q ===> Q.
Proof. intros Q v. applys himpl_refl. Qed.

#[global] Hint Resolve himpl_refl qimpl_refl.

(* ================================================================= *)
(** ** Properties of [hstar] *)

** [hstar]의 성질

Lemma hstar_intro : forall H1 H2 h1 h2,
  H1 h1 ->
  H2 h2 ->
  Fmap.disjoint h1 h2 ->
  (H1 \* H2) (Fmap.union h1 h2).
Proof. intros. exists* h1 h2. Qed.

Lemma hstar_comm : forall H1 H2,
   H1 \* H2 = H2 \* H1.
Proof.
  unfold hprop, hstar. intros H1 H2. applys himpl_antisym.
  { intros h (h1&h2&M1&M2&D&U).
    rewrite* Fmap.union_comm_of_disjoint in U. exists* h2 h1. }
  { intros h (h1&h2&M1&M2&D&U).
    rewrite* Fmap.union_comm_of_disjoint in U. exists* h2 h1. }
Qed.

Lemma hstar_assoc : forall H1 H2 H3,
  (H1 \* H2) \* H3 = H1 \* (H2 \* H3).
Proof.
  intros H1 H2 H3. applys himpl_antisym; intros h.
  { intros (h'&h3&(h1&h2&M3&M4&D'&U')&M2&D&U). subst h'.
    exists h1 (h2 \+ h3). splits*. { applys* hstar_intro. } }
  { intros (h1&h'&M1&(h2&h3&M3&M4&D'&U')&D&U). subst h'.
    exists (h1 \+ h2) h3. splits*. { applys* hstar_intro. } }
Qed.

Lemma hstar_hempty_l : forall H,
  \[] \* H = H.
Proof.
  intros. applys himpl_antisym; intros h.
  { intros (h1&h2&M1&M2&D&U). hnf in M1. subst. rewrite* Fmap.union_empty_l. }
  { intros M. exists (@Fmap.empty loc val) h. splits*. { hnfs*. } }
Qed.

Lemma hstar_hexists : forall A (J:A->hprop) H,
  (hexists J) \* H = hexists (fun x => (J x) \* H).
Proof.
  intros. applys himpl_antisym; intros h.
  { intros (h1&h2&(x&M1)&M2&D&U). exists* x h1 h2. }
  { intros (x&(h1&h2&M1&M2&D&U)). exists h1 h2. splits*. { exists* x. } }
Qed.

Lemma hstar_hforall : forall H A (J:A->hprop),
  (hforall J) \* H ==> hforall (J \*+ H).
Proof.
  intros. intros h M. destruct M as (h1&h2&M1&M2&D&U). intros x. exists* h1 h2.
Qed.

Lemma himpl_frame_l : forall H2 H1 H1',
  H1 ==> H1' ->
  (H1 \* H2) ==> (H1' \* H2).
Proof. introv W (h1&h2&?). exists* h1 h2. Qed.

(** Additional, symmetric results, useful for tactics *)

전술에서 유용하게 쓰는 대칭적인 성질도 있다.

Lemma hstar_hempty_r : forall H,
  H \* \[] = H.
Proof.
  applys neutral_r_of_comm_neutral_l. applys* hstar_comm. applys* hstar_hempty_l.
Qed.

Lemma himpl_frame_r : forall H1 H2 H2',
  H2 ==> H2' ->
  (H1 \* H2) ==> (H1 \* H2').
Proof.
  introv M. do 2 rewrite (@hstar_comm H1). applys* himpl_frame_l.
Qed.

(* ================================================================= *)
(** ** Properties of [hpure] *)

** [hpure]의 성질

Lemma hstar_hpure_l : forall P H h,
  (\[P] \* H) h = (P /\ H h).
Proof.
  intros. apply prop_ext. unfold hpure.
  rewrite hstar_hexists. rewrite* hstar_hempty_l.
  iff (p&M) (p&M). { split*. } { exists* p. }
Qed.

Lemma himpl_hstar_hpure_r : forall P H H',
  P ->
  (H ==> H') ->
  H ==> (\[P] \* H').
Proof. introv HP W. intros h K. rewrite* hstar_hpure_l. Qed.

Lemma himpl_hstar_hpure_l : forall P H H',
  (P -> H ==> H') ->
  (\[P] \* H) ==> H'.
Proof. introv W Hh. rewrite hstar_hpure_l in Hh. applys* W. Qed.

(* ================================================================= *)
(** ** Properties of [hexists] *)

** [hexists]의 성질

Lemma himpl_hexists_l : forall A H (J:A->hprop),
  (forall x, J x ==> H) ->
  (hexists J) ==> H.
Proof. introv W. intros h (x&Hh). applys* W. Qed.

Lemma himpl_hexists_r : forall A (x:A) H J,
  (H ==> J x) ->
  H ==> (hexists J).
Proof. introv W. intros h. exists x. apply* W. Qed.

Lemma himpl_hexists : forall A (J1 J2:A->hprop),
  J1 ===> J2 ->
  hexists J1 ==> hexists J2.
Proof.
  introv W. applys himpl_hexists_l. intros x. applys himpl_hexists_r W.
Qed.

(* ================================================================= *)
(** ** Properties of [hforall] *)

** [hforall]의 성질

Lemma himpl_hforall_r : forall A (J:A->hprop) H,
  (forall x, H ==> J x) ->
  H ==> (hforall J).
Proof. introv M. intros h Hh x. apply* M. Qed.

Lemma himpl_hforall_l : forall A x (J:A->hprop) H,
  (J x ==> H) ->
  (hforall J) ==> H.
Proof. introv M. intros h Hh. apply* M. Qed.

Lemma himpl_hforall : forall A (J1 J2:A->hprop),
  J1 ===> J2 ->
  hforall J1 ==> hforall J2.
Proof.
  introv W. applys himpl_hforall_r. intros x. applys himpl_hforall_l W.
Qed.

(* ================================================================= *)
(** ** Properties of [hsingle] *)

** [hsingle]의 성질

Lemma hstar_hsingle_same_loc : forall p v1 v2,
  (p ~~> v1) \* (p ~~> v2) ==> \[False].
Proof.
  intros. unfold hsingle. intros h (h1&h2&E1&E2&D&E). false.
  subst. applys* Fmap.disjoint_single_single_same_inv.
Qed.

(* ================================================================= *)
(** ** Basic Tactics for Simplifying Entailments *)

** 함의를 단순화하는 기본 전술

(** [xsimpl] performs immediate simplifications on entailment relations. *)

[xsimpl]은 함의에서 바로 단순화할 수 있는 부분을 처리한다.

#[global] Hint Rewrite hstar_assoc hstar_hempty_l hstar_hempty_r : hstar.

Tactic Notation "xsimpl" :=
  try solve [ apply qimpl_refl ];
  try match goal with |- _ ===> _ => intros ? end;
  autorewrite with hstar; repeat match goal with
  | |- ?H \* _ ==> ?H \* _ => apply himpl_frame_r
  | |- _ \* ?H ==> _ \* ?H => apply himpl_frame_l
  | |- _ \* ?H ==> ?H \* _ => rewrite hstar_comm; apply himpl_frame_r
  | |- ?H \* _ ==> _ \* ?H => rewrite hstar_comm; apply himpl_frame_l
  | |- ?H ==> ?H => apply himpl_refl
  | |- ?H ==> ?H' => is_evar H'; apply himpl_refl end.

Tactic Notation "xsimpl" "*" := xsimpl; auto_star.

(** [xchange] helps rewriting in entailments. *)

[xchange]를 쓰면 함의 안에서 식을 다시 쓸 수 있다.

Lemma xchange_lemma : forall H1 H1',
  H1 ==> H1' -> forall H H' H2,
  H ==> H1 \* H2 ->
  H1' \* H2 ==> H' ->
  H ==> H'.
Proof.
  introv M1 M2 M3. applys himpl_trans M2. applys himpl_trans.
  { applys himpl_frame_l. applys M1. } { applys M3. }
Qed.

Tactic Notation "xchange" constr(M) :=
  forwards_nounfold_then M ltac:(fun K =>
    eapply xchange_lemma; [ eapply K | xsimpl | ]).

(* ################################################################# *)
(** * Separation Logic *)

* 분리 논리

(* ================================================================= *)
(** ** Definition of Separation Logic triples *)

** 분리 논리 트리플의 정의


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

(* ================================================================= *)
(** ** Key Properties of Omni-Big-Step Semantics *)

** 모든 실행 경로를 다루는 큰 단계 의미론의 주요 성질

Lemma eval_conseq : forall s t Q1 Q2,
  eval s t Q1 ->
  Q1 ===> Q2 ->
  eval s t Q2.
Proof using.
  introv M W.
  asserts W': (forall v h, Q1 v h -> Q2 v h). { auto. } clear W.
  induction M; try solve [ constructors* ].
Qed.

Lemma eval_frame : forall h1 h2 t Q,
  eval h1 t Q ->
  Fmap.disjoint h1 h2 ->
  eval (Fmap.union h1 h2) t (Q \*+ (= h2)).
Proof using.
  introv M HD. gen h2. induction M; intros;
    try solve [ hint hstar_intro; constructors* ].
  { rename M into M1, H into M2, IHM into IH1, H0 into IH2.
    specializes IH1 HD. applys eval_let IH1. introv HK.
    lets (h1'&h2'&K1'&K2'&KD&KU): HK. subst. applys* IH2. }
  { rename H into M. applys eval_ref. intros p Hp.
    rewrite Fmap.indom_union_eq in Hp. rew_logic in Hp.
    destruct Hp as [Hp1 Hp2].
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

(* ================================================================= *)
(** ** Structural Rules *)

** 구조 규칙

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
  introv M. intros h HF. lets (h1&h2&M1&M2&MD&MU): (rm HF).
  subst. specializes M M1. applys eval_conseq.
  { applys eval_frame M MD. } { xsimpl. intros h' ->. applys M2. }
Qed.

Lemma triple_hexists : forall t (A:Type) (J:A->hprop) Q,
  (forall (x:A), triple t (J x) Q) ->
  triple t (hexists J) Q.
Proof using. introv M. intros h (x&Hh). applys M Hh. Qed.

Lemma triple_hpure : forall t (P:Prop) H Q,
  (P -> triple t H Q) ->
  triple t (\[P] \* H) Q.
Proof using.
  introv M. intros h (h1&h2&M1&M2&D&U). destruct M1 as (M1&HP).
  inverts HP. subst. rewrite Fmap.union_empty_l. applys~ M.
Qed.

(* ================================================================= *)
(** ** Reasoning Rules for Terms *)

** 항에 대한 추론 규칙

Lemma triple_val : forall v H Q,
  H ==> Q v ->
  triple (trm_val v) H Q.
Proof using. introv M Hs. applys* eval_val. Qed.

Lemma triple_fix : forall f x t1 H Q,
  H ==> Q (val_fix f x t1) ->
  triple (trm_fix f x t1) H Q.
Proof using. introv M Hs. applys* eval_fix. Qed.

Lemma triple_if : forall (b:bool) t1 t2 H Q,
  triple (if b then t1 else t2) H Q ->
  triple (trm_if b t1 t2) H Q.
Proof using. introv M Hs. applys* eval_if. Qed.

Lemma triple_app_fix : forall v1 v2 f x t1 H Q,
  v1 = val_fix f x t1 ->
  triple (subst x v2 (subst f v1 t1)) H Q ->
  triple (trm_app v1 v2) H Q.
Proof using. introv E M Hs. applys* eval_app_fix. Qed.

Lemma triple_let : forall x t1 t2 Q1 H Q,
  triple t1 H Q1 ->
  (forall v1, triple (subst x v1 t2) (Q1 v1) Q) ->
  triple (trm_let x t1 t2) H Q.
Proof using. introv M1 M2 Hs. applys* eval_let. Qed.

(* ================================================================= *)
(** ** Specification of Primitive Operations *)

** 기본 연산의 명세

Lemma triple_add : forall n1 n2,
  triple (val_add n1 n2)
    \[]
    (fun r => \[r = val_int (n1 + n2)]).
Proof using.
  introv Hs. applys* eval_add. inverts Hs. exists*. hnfs*.
Qed.

Lemma triple_div : forall n1 n2,
  n2 <> 0 ->
  triple (val_div n1 n2)
    \[]
    (fun r => \[r = val_int (Z.quot n1 n2)]).
Proof using.
  introv Hn2 Hs. applys* eval_div. inverts Hs. exists*. hnfs*.
Qed.

Lemma triple_rand : forall n,
  n > 0 ->
  triple (val_rand n)
    \[]
    (fun r => \[exists n1, r = val_int n1 /\ 0 <= n1 < n]).
Proof using.
  introv Hn2 Hs. applys* eval_rand. inverts Hs.
  intros n1 Hn1. hnfs. exists*. hnfs*.
Qed.

Lemma triple_ref : forall v,
  triple (val_ref v)
    \[]
    (fun r => \exists p, \[r = val_loc p] \* p ~~> v).
Proof using.
  intros. intros s1 K. applys eval_ref. intros p D.
  inverts K. rewrite Fmap.update_empty. exists p.
  rewrite hstar_hpure_l. split*. hnfs*.
Qed.

Lemma triple_get : forall v p,
  triple (val_get p)
    (p ~~> v)
    (fun r => \[r = v] \* (p ~~> v)).
Proof using.
  intros. intros s K. inverts K. applys eval_get.
  { applys* Fmap.indom_single. }
  { rewrite hstar_hpure_l. split*. rewrite* Fmap.read_single. hnfs*. }
Qed.

Lemma triple_set : forall w p v,
  triple (val_set (val_loc p) v)
    (p ~~> w)
    (fun r => (p ~~> v)).
Proof using.
  intros. intros s1 K. inverts K. applys eval_set.
  { applys* Fmap.indom_single. }
  { rewrite Fmap.update_single. hnfs*. }
Qed.

Lemma triple_free : forall p v,
  triple (val_free (val_loc p))
    (p ~~> v)
    (fun r => \[]).
Proof using.
  intros. intros s1 K. inverts K. applys eval_free.
  { applys* Fmap.indom_single. }
  { rewrite* Fmap.remove_single. hnfs*. }
Qed.

(* ################################################################# *)
(** * Bonus: Example Proof *)

* 보충: 증명 예제

(** See chapter [Rules] for comments on this proof.

이 증명의 설명은 [Rules]를 참고하자.

OCaml:

   let incr p =
      let n = !p in
      let m = n+1 in
      p := m
*)

(** Definition of the function [incr], using low-level syntax. *)

저수준 구문으로 함수 [incr]를 정의한다.

Open Scope string_scope.

Definition incr : val :=
  val_fix "f" "p" (
    trm_let "n" (trm_app val_get (trm_var "p")) (
    trm_let "m" (trm_app (trm_app val_add
                             (trm_var "n")) (val_int 1)) (
    trm_app (trm_app val_set (trm_var "p")) (trm_var "m")))).

(** Specification of the function [incr]. *)

함수 [incr]의 명세

Lemma triple_incr : forall (p:loc) (n:int),
  triple (trm_app incr p)
    (p ~~> n)
    (fun _ => p ~~> (n+1)).

(** Verification of [incr], applying the reasoning rules by hand. *)

추론 규칙을 하나씩 직접 적용해 [incr]를 검증한다.

Proof using.
  intros. applys triple_app_fix. { reflexivity. } simpl.
  applys triple_let. { apply triple_get. }
  intros n'. simpl. apply triple_hpure. intros ->.
  applys triple_let. { applys triple_conseq.
    { applys triple_frame. applys triple_add. }
    { xsimpl. }
    { xsimpl. } }
  intros m'. simpl. apply triple_hpure. intros ->.
  { apply triple_set. }
Qed.

(* 2026-08-24 10:09 *)

-/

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

end SLF.LibSepMinimal
