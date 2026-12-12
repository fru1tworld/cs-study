import Std

namespace VC.Spec_stdlib

/-
(** * Spec_stdlib: Specification of external malloc, free, exit functions *)

* Spec_stdlib: 외부 함수 malloc, free, exit의 명세

(* ################################################################# *)
(** * Abstract Predicate Definition *)

* 추상 술어 정의

Require VC.Preface. (* Check for the right version of VST *)

VST 버전이 맞는지 확인한다.
Require Import VST.floyd.proofauto.
Require Import VC.stdlib.

(** In the first view chapters of this volume ([Verif_stack],
  [Verif_triang], etc.) we demonstrated all-in-one-file C programs,
  and we used a form of [malloc_token] with the type, *)

이 책의 앞부분([Verif_stack], [Verif_triang] 등)에서는 C 프로그램 전체를 한 파일에 두었다. 그때
사용한 [malloc_token]의 타입은 다음과 같다.

Require VST.floyd.library.  (* Only needed for the next line *)

다음 줄에서만 필요하다.
About VST.floyd.library.malloc_token.
(*  library.malloc_token : compspecs -> share -> type -> val -> mpred
    Arguments library.malloc_token {cs}

    That is, [malloc_token] takes an implicit compspecs argument,
   and the interpretation of the [type] argument depends on the
   compspecs.  Basically, the [malloc_token] needs to know how many
   bytes the malloc'd record is, so it needs the compspecs in order
   to interpret the type.
       But now we are doing _modular_ C programming, in which each .c file
   can have its own struct and union types -- that is, its own compspecs.
   Our [malloc_token] with a compspecs parameter cannot assume that
   every module will have the same compspecs.  For modular programming,
   we'll start with a more primitive form,  [malloc_token_sz], that just
   depends on the _size_ of the object, of type [Z].  No compspecs required.
      Later in this file, we show how to recover the type-based
   [malloc_token] _within_ each module.

[malloc_token]은 compspecs를 암시적 인자로 받으며, [type] 인자를 어떻게 해석할지도 이
compspecs에 달려 있다. [malloc_token]은 malloc으로 할당한 레코드의 바이트 수를 알아야 하므로,
타입을 해석할 compspecs가 필요하다. 그런데 C 프로그램을 모듈로 나누면 .c 파일마다 struct와 union
타입이 다를 수 있다. 즉, 파일마다 별도의 compspecs가 있다. compspecs를 매개변수로 받는
[malloc_token]이 모든 모듈의 compspecs가 같다고 가정할 수는 없다. 그래서 먼저 객체의 크기([Z]
타입)에만 의존하는 기본형 [malloc_token_sz]를 정의한다. 여기에는 compspecs가 필요 없다. 뒤에서는
각 모듈 안에서 타입 기반의 [malloc_token]을 어떻게 다시 얻는지 살펴본다.

   In the memory-manager APD we have two abstract predicates, [mem_mgr]
   and [malloc_token].  The predicate [mem_mgr] represents the state
   of the memory manager's free list.  That is, when you call [free(p)]
    you might imagine that the memory-block at address p gets
    added back into a free list (or some other data structure), and
    when you call [malloc(n)] then it takes a block from the free list.
    Since the internal representation of the free list is private to
     this module ([stdlib]), it's an abstract predicate.

메모리 관리자 APD에는 [mem_mgr]와 [malloc_token]이라는 두 추상 술어가 있다. [mem_mgr]는 메모리
관리자가 유지하는 가용 블록 목록의 상태를 나타낸다. [free(p)]를 호출하면 주소 p의 메모리 블록이
이 목록이나 그에 준하는 자료구조로 돌아가고, [malloc(n)]을 호출하면 목록에서 블록 하나를
꺼낸다고 생각하면 된다. 가용 목록을 실제로 어떻게 표현하는지는 [stdlib] 모듈 내부에서만 알면
되므로 추상 술어로 둔다.

*)

Record MallocFreeAPD := {
   mem_mgr: globals -> mpred;
   malloc_token_sz: share -> Z -> val -> mpred;
   malloc_token_sz_valid_pointer: forall sh sz p,
      sz <= 0 -> malloc_token_sz sh sz p |-- valid_pointer p;
   malloc_token_sz_local_facts:  forall sh sz p,
      malloc_token_sz sh sz p |-- !! malloc_compatible sz p
}.


-/

abbrev Assertion (Heap : Type) := Heap → Prop
abbrev Entails {Heap : Type} (P Q : Assertion Heap) := ∀ h, P h → Q h

/-- Heap and pointer operations used by the APDs. A zero address denotes NULL. -/
-- APD에서 사용하는 힙과 포인터 연산이다. 주소 0은 NULL을 나타낸다.
structure Memory (Heap : Type) where
  emp : Assertion Heap
  split : Heap → Heap → Heap → Prop
  validPointer : Nat → Assertion Heap
  mallocCompatible : Int → Nat → Prop
  memoryBlock : Int → Nat → Assertion Heap
  maxSize : Int

def sep {H : Type} (m : Memory H) (P Q : Assertion H) : Assertion H :=
  fun h => ∃ a b, m.split a b h ∧ P a ∧ Q b

structure MallocFreeAPD {H : Type} (m : Memory H) where
  memMgr : Assertion H
  token : Int → Nat → Assertion H
  valid : ∀ n p, n ≤ 0 → Entails (token n p) (m.validPointer p)
  compatible : ∀ n p h, token n p h → m.mallocCompatible n p

structure Contract (Heap Result : Type) where
  pre : Assertion Heap
  post : Result → Assertion Heap

/-
#[export] Hint Resolve malloc_token_sz_valid_pointer : valid_pointer.
#[export] Hint Resolve malloc_token_sz_local_facts : saturate_local.

(* ################################################################# *)
(** * Abstract Specification Interface *)

* 추상 명세 인터페이스

(** As usual, build a Section to parameterize the interface by the APD: *)

앞에서와 같이 Section을 열고, 인터페이스가 APD를 매개변수로 받도록 한다.
Section MallocFreeASI.
Variable M:MallocFreeAPD.

(** Specification of [malloc] has the same issue with [compspecs] that we
  discussed above for [malloc_token]:  That is, we need the ASI to be
  independent of any particular module's struct/union declarations.
  So we will define [malloc_spec_sz] which is a size-based, not type-based,
  specification. *)

[malloc] 명세에서도 [malloc_token]에서 본 [compspecs] 문제가 생긴다. ASI가 특정 모듈의 struct나
union 선언에 의존해서는 안 된다. 그래서 객체의 크기를 기준으로 하는 명세 [malloc_spec_sz]를
정의한다.

Definition malloc_spec_sz :=
 DECLARE _malloc
   WITH n:Z, gv: globals
   PRE [ size_t ]
       PROP (0 <= n <= Ptrofs.max_unsigned)
       PARAMS (Vptrofs (Ptrofs.repr n)) GLOBALS (gv)
       SEP (mem_mgr M gv)
    POST [ tptr tvoid ] EX p:_,
       PROP ()
       LOCAL (temp ret_temp p)
       SEP (mem_mgr M gv;
             if eq_dec p nullval then emp
            else (malloc_token_sz M Ews n p * memory_block Ews n p)).

Definition free_spec_sz :=
 DECLARE _free
   WITH n:Z, p:val, gv: globals
   PRE [ tptr tvoid ]
       PROP ()
       PARAMS (p) GLOBALS (gv)
       SEP (mem_mgr M gv;
              if eq_dec p nullval then emp
              else (malloc_token_sz M Ews n p * memory_block Ews n p))
    POST [ Tvoid ]
       PROP ()
       LOCAL ()
       SEP (mem_mgr M gv).

(**  Of course the [exit] system call is not really part of the malloc/free
   library, but this is a convenient place to put its specification. *)

[exit] 시스템 호출은 원래 malloc/free 라이브러리의 일부가 아니지만, 편의상 그 명세도 여기에
둔다.

Definition exit_spec :=
 DECLARE _exit
 WITH i: Z
 PRE [tint]
   PROP () PARAMS (Vint (Int.repr i)) GLOBALS () SEP()
 POST [ tvoid ]
   PROP(False) LOCAL() SEP().

(** And now we can construct the ASI, which (as usual) is just a list
  of (APD-parameterized) funspecs. *)

이제 APD를 매개변수로 받는 함수 명세들을 목록으로 묶어 ASI를 구성할 수 있다.

Definition MallocFreeASI:funspecs := [ malloc_spec_sz; free_spec_sz; exit_spec].

End MallocFreeASI.


-/

variable {H : Type} {m : Memory H}

def allocation (M : MallocFreeAPD m) (n : Int) (p : Nat) : Assertion H :=
  if p = 0 then m.emp else sep m (M.token n p) (m.memoryBlock n p)

def mallocSpec (M : MallocFreeAPD m) (n : Int) : Contract H Nat where
  pre := fun h => 0 ≤ n ∧ n ≤ m.maxSize ∧ M.memMgr h
  post := fun p => sep m M.memMgr (allocation M n p)

def freeSpec (M : MallocFreeAPD m) (n : Int) (p : Nat) : Contract H Unit where
  pre := sep m M.memMgr (allocation M n p)
  post := fun _ => M.memMgr

def exitSpec (m : Memory H) (_code : Int) : Contract H Unit where
  pre := m.emp
  post := fun _ _ => False

/-
(* ################################################################# *)
(** * Type-based specification of malloc and free *)

* 타입을 기준으로 한 malloc과 free 명세

(** Of course, it is much easer for the user to use a funspec for
  malloc whose postcondition has a [data_at_] of the right type.
  So here we will define an alternate [malloc_token] and [malloc_spec]
  that uses compspecs and types. *)

malloc의 사후조건에 원하는 타입의 [data_at_]가 있으면 함수를 사용하는 쪽에서 명세를 다루기가
훨씬 쉽다. 이를 위해 compspecs와 타입을 사용하는 [malloc_token]과 [malloc_spec]을 별도로
정의한다.

Definition malloc_token {cs: compspecs} (M:MallocFreeAPD) sh t v :=
   !! field_compatible t [] v &&
   malloc_token_sz M sh (sizeof t) v.

Lemma malloc_token_valid_pointer: forall {cs: compspecs} M sh t p,
      sizeof t <= 0 -> malloc_token M sh t p |-- valid_pointer p.
Proof. intros. unfold malloc_token.
 apply andp_left2. apply malloc_token_sz_valid_pointer; auto.
Qed.

Ltac malloc_token_data_at_valid_pointer :=
  (* If the size of t is unknown, can still prove valid pointer
      from (malloc_token sh t p * ... * data_at[_] sh t p)  *)

t의 크기를 모를 때도 (malloc_token sh t p * ... * data_at[_] sh t p)에서 포인터의 유효성을
증명할 수 있다.
  match goal with |- ?A |-- valid_pointer ?p =>
   match A with
   | context [malloc_token _ _ ?t p] =>
         try (assert (sizeof t <= 0)
	  by (simpl sizeof in *; rep_lia); fail 1);
         try (assert (sizeof t > 0)
	  by (simpl sizeof in *; rep_lia); fail 1);
         destruct (zlt 0 (sizeof t));
         auto with valid_pointer
   | context [malloc_token_sz _ _ ?n p] =>
         try (assert (n <= 0) by rep_lia; fail 1);
         try (assert (n > 0) by rep_lia; fail 1);
         destruct (zlt 0 n);
         auto with valid_pointer
   end
 end.

#[export] Hint Extern 1 (malloc_token _ _ _ _ |-- valid_pointer _) =>
  (simple apply malloc_token_valid_pointer; data_at_valid_aux) : valid_pointer.
#[export] Hint Extern 4 (_ |-- valid_pointer _) => malloc_token_data_at_valid_pointer : valid_pointer.

Lemma malloc_token_local_facts:  forall {cs: compspecs} M sh t p,
      malloc_token M sh t p |-- !! (field_compatible t [] p /\ malloc_compatible (sizeof t) p).
Proof. intros.
 unfold malloc_token.
 normalize. rewrite prop_and.
 apply andp_right. apply prop_right; auto.
 apply malloc_token_sz_local_facts.
Qed.
#[export] Hint Resolve malloc_token_local_facts : saturate_local.

Definition malloc_spec (M:MallocFreeAPD) {cs: compspecs} (t: type) :=
 DECLARE _malloc
   WITH gv: globals
   PRE [ size_t ]
       PROP (0 <= sizeof t <= Ptrofs.max_unsigned;
                complete_legal_cosu_type t = true;
                natural_aligned natural_alignment t = true)
       PARAMS (Vptrofs (Ptrofs.repr (sizeof t))) GLOBALS (gv)
       SEP (mem_mgr M gv)
    POST [ tptr tvoid ] EX p:_,
       PROP ()
       LOCAL (temp ret_temp p)
       SEP (mem_mgr M gv;
             if eq_dec p nullval then emp
            else (malloc_token M Ews t p * data_at_ Ews t p)).

Definition free_spec (M:MallocFreeAPD)  {cs: compspecs} (t: type) :=
 DECLARE _free
   WITH p: val, gv: globals
   PRE [ tptr tvoid ]
       PROP ()
       PARAMS (p) GLOBALS (gv)
       SEP (mem_mgr M gv;
              if eq_dec p nullval then emp
              else (malloc_token M Ews t p * data_at_ Ews t p))
    POST [ Tvoid ]
       PROP ()
       LOCAL ()
       SEP (mem_mgr M gv).


-/

structure Layout (H : Type) where
  size : Int
  fieldCompatible : Nat → Prop
  dataAt : Nat → Assertion H
  legal : Prop
  aligned : Prop

def mallocToken (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Assertion H :=
  fun h => t.fieldCompatible p ∧ M.token t.size p h

theorem mallocTokenValid (M : MallocFreeAPD m) (t : Layout H) (p : Nat)
    (hn : t.size ≤ 0) : Entails (mallocToken M t p) (m.validPointer p) :=
  fun h ht => M.valid t.size p hn h ht.2

theorem mallocTokenFacts (M : MallocFreeAPD m) (t : Layout H) (p : Nat) (h : H)
    (ht : mallocToken M t p h) : t.fieldCompatible p ∧ m.mallocCompatible t.size p :=
  ⟨ht.1, M.compatible t.size p h ht.2⟩

def typedAllocation (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Assertion H :=
  if p = 0 then m.emp else sep m (mallocToken M t p) (t.dataAt p)

def mallocTyped (M : MallocFreeAPD m) (t : Layout H) : Contract H Nat where
  pre := fun h => (mallocSpec M t.size).pre h ∧ t.legal ∧ t.aligned
  post := fun p => sep m M.memMgr (typedAllocation M t p)

def freeTyped (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Contract H Unit where
  pre := sep m M.memMgr (typedAllocation M t p)
  post := fun _ => M.memMgr

/-
(* ================================================================= *)
(** ** How to use the type-based [malloc_spec] *)

** 타입 기반 [malloc_spec] 사용하기

(** Both [malloc_spec_sz] and [malloc_spec] are specifications of the
  same malloc function, so any given program (.c file) can be verified
  using either of the specs.  However, since the ASI provides
  [malloc_spec_sz], then in order to use [malloc_spec] in the verification
  of the client, one must do [forward_call] with the (optional)
  [funspec_sub] argument.

[malloc_spec_sz]와 [malloc_spec]은 같은 malloc 함수의 명세다. 따라서 어느 명세로든 주어진 C
프로그램(.c 파일)을 검증할 수 있다. 다만 ASI가 제공하는 명세는 [malloc_spec_sz]이므로,
클라이언트 검증에 [malloc_spec]을 쓰려면 [forward_call]에 선택 인자 [funspec_sub]를 전달해야
한다.

   Here we prove that (for any compspecs),
    [malloc_spec_sz] implies [malloc_spec]. *)

여기서는 어떤 compspecs에 대해서든 [malloc_spec_sz]로부터 [malloc_spec]이 따라온다는 것을
증명한다.

Lemma malloc_spec_sub:
 forall  (M:MallocFreeAPD) {cs: compspecs} (t: type),
   funspec_sub (snd (malloc_spec_sz M)) (snd (malloc_spec M t)).
Proof.
  do_funspec_sub. rename w into gv. clear H.
  Exists (sizeof t, gv) emp. simpl; entailer!.
  intros tau ? ?. Exists (eval_id ret_temp tau).
  entailer!.
  if_tac; auto.
  unfold malloc_token.
  assert_PROP (field_compatible t [] (eval_id ret_temp tau)).
  { entailer!.
    apply malloc_compatible_field_compatible; auto. }
  entailer!.
  rewrite memory_block_data_at_; auto.
Qed.

Lemma free_spec_sub:
 forall (M:MallocFreeAPD) {cs: compspecs} (t: type),
   funspec_sub (snd (free_spec_sz M)) (snd (free_spec M t)).
Proof.
  do_funspec_sub. destruct w as [p gv]. clear H.
  Exists (sizeof t, p, gv) emp. simpl; entailer!.
  if_tac; trivial.
  sep_apply data_at__memory_block_cancel.
  unfold malloc_token; entailer!.
Qed.


-/

def Refines {R : Type} (provided requested : Contract H R) : Prop :=
  Entails requested.pre provided.pre ∧ ∀ r, Entails (provided.post r) (requested.post r)

theorem sepMonoRight (P Q R : Assertion H) (sub : Entails Q R) :
    Entails (sep m P Q) (sep m P R) := by
  rintro h ⟨a, b, hab, ha, hb⟩
  exact ⟨a, b, hab, ha, sub b hb⟩

/-- A C-layout interpretation supplies the conversion between raw bytes and typed storage. -/
-- C의 메모리 배치를 해석하는 규칙을 이용해 원시 바이트 표현과 타입이 지정된 저장 영역 표현을 서로
-- 변환한다.
theorem mallocSpecSub (M : MallocFreeAPD m) (t : Layout H)
    (layout : ∀ p, Entails (allocation M t.size p) (typedAllocation M t p)) :
    Refines (mallocSpec M t.size) (mallocTyped M t) :=
  ⟨fun _ h => h.1, fun p => sepMonoRight _ _ _ (layout p)⟩

theorem freeSpecSub (M : MallocFreeAPD m) (t : Layout H) (p : Nat)
    (layout : Entails (typedAllocation M t p) (allocation M t.size p)) :
    Refines (freeSpec M t.size p) (freeTyped M t p) :=
  ⟨sepMonoRight _ _ _ layout, fun _ _ h => h⟩

/-
(** Now, the pattern for using [malloc_spec] will be as shown in
  [VSU_stack], like this:

[VSU_stack]에서 보듯이 [malloc_spec]은 다음과 같이 사용한다.

   [forward_call (malloc_spec_sub M t) gv]

   [forward_call (free_spec_sub M (Tstruct _cons noattr)) (q, gv)]

   It works like this:  [t] (or, for example, [Tstruct _cons noattr]) is
   any type of the client's choosing, interpreted using the client's own
   compspecs.  [forward_call] looks up [malloc] in the imported
   ASIs (that is, in the Gprog), and finds [malloc_spec_sz] as its
   specification.   Then it uses the [funspec_sub] proof to adapt
   the spec into [malloc_spec M {cs} t], where the [cs] argument is
   instantiated using the _client's_  compspecs, as desired.

클라이언트는 원하는 타입 [t]를 고른다. 예를 들어 [Tstruct _cons noattr]를 고를 수 있다. 이
타입은 클라이언트 자신의 compspecs로 해석한다. [forward_call]은 가져온 ASI들, 곧 Gprog에서
[malloc]을 찾아 그 명세 [malloc_spec_sz]를 얻는다. 이어서 [funspec_sub]의 증명으로 명세를
[malloc_spec M {cs} t]로 바꾼다. 이때 [cs]에는 의도한 대로 클라이언트의 compspecs가 들어간다.

   And similarly for [free].

[free]도 같은 방식으로 처리한다.
*)

(* ================================================================= *)
(** ** Next Chapter: [VSU_stack] *)

** 다음 장: [VSU_stack]

(* 2026-08-24 10:27 *)

-/

/-- Primitive C-layout rules used when a client adapts a size-based ASI to its own types. -/
-- 크기 기반 ASI를 클라이언트가 자신의 타입에 맞출 때 사용하는 C 메모리 배치의 기본 규칙이다.
structure LayoutLaws (m : Memory H) (t : Layout H) : Prop where
  field : ∀ p, m.mallocCompatible t.size p → t.fieldCompatible p
  bytesToData : ∀ p, t.fieldCompatible p → Entails (m.memoryBlock t.size p) (t.dataAt p)
  dataToBytes : ∀ p, Entails (t.dataAt p) (m.memoryBlock t.size p)

theorem rawToTyped (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (p : Nat) :
    Entails (allocation M t.size p) (typedAllocation M t p) := by
  by_cases hp : p = 0
  · simp [allocation, typedAllocation, hp, Entails]
  · intro h hh
    simp only [allocation, if_neg hp, sep] at hh
    obtain ⟨a, b, hab, token, bytes⟩ := hh
    have field := laws.field p (M.compatible t.size p a token)
    simp only [typedAllocation, if_neg hp, sep]
    exact ⟨a, b, hab, ⟨field, token⟩, laws.bytesToData p field b bytes⟩

theorem typedToRaw (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (p : Nat) :
    Entails (typedAllocation M t p) (allocation M t.size p) := by
  by_cases hp : p = 0
  · simp [allocation, typedAllocation, hp, Entails]
  · intro h hh
    simp only [typedAllocation, if_neg hp, sep] at hh
    obtain ⟨a, b, hab, token, data⟩ := hh
    simp only [allocation, if_neg hp, sep]
    exact ⟨a, b, hab, token.2, laws.dataToBytes p b data⟩

theorem mallocTypedRefinement (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) :
    Refines (mallocSpec M t.size) (mallocTyped M t) :=
  mallocSpecSub M t (rawToTyped M t laws)

theorem freeTypedRefinement (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t)
    (p : Nat) : Refines (freeSpec M t.size p) (freeTyped M t p) :=
  freeSpecSub M t p (typedToRaw M t laws p)

/-- MallocFreeASI packages the three dependent contracts from the C header. -/
-- MallocFreeASI는 C 헤더에 대응하는 세 종속 계약을 하나로 묶는다.
structure MallocFreeASI (H : Type) where
  malloc : Int → Contract H Nat
  free : Int → Nat → Contract H Unit
  exit : Int → Contract H Unit

def mallocFreeASI (M : MallocFreeAPD m) : MallocFreeASI H :=
  ⟨mallocSpec M, freeSpec M, exitSpec m⟩

/-- A returning call transforms a heap and yields one C result. Non-returning calls have no such transition. -/
-- 함수 호출이 반환하면 힙이 바뀌고 C의 결과값 하나가 나온다. 반환하지 않는 호출에는 이런 전이가
-- 없다.
abbrev Returns (H R : Type) := H → R → H → Prop

def CorrectReturn {H R : Type} (run : Returns H R) (contract : Contract H R) : Prop :=
  ∀ h r h', contract.pre h → run h r h' → contract.post r h'

end VC.Spec_stdlib
