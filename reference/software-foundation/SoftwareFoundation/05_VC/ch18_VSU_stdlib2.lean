import SoftwareFoundation.«05_VC».ch16_VSU_stdlib

namespace VC.VSU_stdlib2

/-
(** * VSU_stdlib2: Malloc/free/exit programmed in C *)

* VSU_stdlib2: C로 구현한 malloc/free/exit

(** In contrast to [VSU_stdlib] which axiomatized malloc, free,
  and exit as external functions, in this chapter we construct them as
  ordinary C functions, and prove them correct.  This chapter shows
  how to manage global variables that are private to a module.

[VSU_stdlib]에서는 malloc, free, exit를 외부 함수로 공리화했다. 이번 장에서는 세 함수를 평범한 C
함수로 구현하고 그 정확성을 증명한다. 이 과정에서 모듈 내부에서만 사용하는 전역 변수를 어떻게
관리하는지도 살펴본다.

 In the C code, there is a [stdlib.h] interface, with alternative
 implementations [stdlib.c] and [stdlib2.c] that are quite
 independent of each other.

C 코드에서는 하나의 [stdlib.h] 인터페이스에 대해 [stdlib.c]와 [stdlib2.c]가 서로 독립적인 두
구현을 제공한다.

 The the proofs, there is a specification [Spec_stdlib.MallocFreeASI]
 (that is, the "malloc-free Abstract Specification Interface")
 with two alternative implementations-with-proofs,
 [VSU_stdlib.MallocFreeVSU] and [VSU_stdlib2.MallocFreeVSU].

증명에서도 하나의 [Spec_stdlib.MallocFreeASI], 곧 malloc/free 추상 명세 인터페이스에 두 가지
구현과 그 증명이 대응한다. [VSU_stdlib.MallocFreeVSU]와 [VSU_stdlib2.MallocFreeVSU]다.

 That second VSU is the one we build in this chapter.

이번 장에서는 두 번째 VSU를 만든다.
*)

(* ################################################################# *)
(** * The C program *)

* C 프로그램

(** Here is our C program.  Notice the variables [pool, pool_index, freelist]
that are global to the module, but meant to be private--not to be
directly manipulated by clients of the module.  Furthermore, these
variables have initial values ([pool_index=0, freelist=NULL],
and [pool] zero-initialized implicitly) that
represent a meaningful initial state.

다음은 C 프로그램이다. [pool, pool_index, freelist]는 모듈 전체에서 사용하는 전역 변수이지만
클라이언트가 직접 조작하지 않도록 내부에 둔다. 초깃값에도 의미가 있다.
[pool_index=0, freelist=NULL]로 초기화하고 [pool]은 암시적으로 0으로 채워, 할당기의 초기 상태를
나타낸다.

/* stdlib2.c */
#include <stddef.h>
#include "stdlib.h"

struct cell {struct cell *a, *b, *c, *d;};

#define N 80000

struct cell pool[N];
int pool_index = 0;
struct cell *freelist=NULL;

void *malloc (size_t n) {
  struct cell *p;
  if (n>sizeof(struct cell)) return NULL;
  if (freelist) {
    p = freelist;
    freelist = p->a;
  } else if (pool_index < N) {
    p = pool+pool_index++;
  } else p=NULL;
  return (void* ) p;
}

void free (void *p) {
  struct cell *pp = p;
  if (pp==NULL) return;
  pp->a = freelist;
  freelist=pp;
}

void exit (int n) {
  while (1) ;
}

As you can see, malloc can allocate blocks whose size ranges from
 0 to sizeof(struct cell), that is, up to four words long.  Any malloc
 request larger than that will return NULL, which is legal behavior
 for malloc.  Furthermore, the maximum size of the pool is N=80000,
 beyond which malloc will return NULL.

이 malloc이 할당할 수 있는 크기는 0바이트부터 sizeof(struct cell)바이트까지, 즉 최대 네 워드다.
이보다 큰 블록을 요청하면 NULL을 반환하며, 이는 malloc의 명세가 허용하는 동작이다. 풀에 들어갈
수 있는 셀 수도 N=80000으로 제한되어 있어, 남은 셀이 없으면 malloc이 NULL을 반환한다.

  The exit() function infinite-loops, so that it satisfies its postcondition
  of False in our Hoare logic of partial correctness.

exit() 함수는 무한히 반복한다. 따라서 부분 정확성을 다루는 호어 논리에서는 사후조건 False를
만족한다.
*)


-/

/-- A non-null pointer is represented by its zero-based index in the C pool. -/
-- 널이 아닌 포인터는 C의 풀에서 0부터 세는 인덱스로 표현한다.
structure Pool where
  next : Nat
  freeCells : List Nat
  deriving Repr, DecidableEq

def capacity : Nat := 80000

def initial : Pool := ⟨0, []⟩

def malloc (pointerBytes n : Nat) (pool : Pool) : Option Nat × Pool :=
  if n > 4 * pointerBytes then (none, pool)
  else match pool.freeCells with
    | p :: rest => (some p, { pool with freeCells := rest })
    | [] => if pool.next < capacity then
              (some pool.next, { pool with next := pool.next + 1 })
            else (none, pool)

def free (p : Option Nat) (pool : Pool) : Pool :=
  match p with
  | none => pool
  | some ptr => { pool with freeCells := ptr :: pool.freeCells }

/-- In this operational model exit has no returning transition. -/
-- 이 연산 모델에서 exit에는 호출자에게 반환하는 전이가 없다.
def exit (_code : Int) (_before : Pool) (_result : Unit) (_after : Pool) : Prop := False

/-
(* ################################################################# *)
(** * The normal boilerplate *)

* 기본 설정
Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.
Require Import VC.stdlib2.
Require Import VC.Spec_stdlib.
#[export] Instance CompSpecs : compspecs. make_compspecs stdlib2.prog. Defined.

(** As usual, we define representation relations.  First, for the free list,
    which is just a linked list much as in [VSU_stack].*)

앞에서와 같이 표현 관계를 정의하자. 먼저 가용 목록부터 다룬다. 이는 [VSU_stack]에서와 마찬가지로
연결 리스트다.

Definition tcell := Tstruct _cell noattr.

Fixpoint freelistrep (n: nat) (p: val) : mpred :=
 match n with
 | S n' => EX y: val,
        !! malloc_compatible (sizeof tcell) p &&
        data_at Ews tcell (y, (Vundef, (Vundef, Vundef))) p *
        freelistrep n' y
 | O => !! (p = nullval) && emp
 end.

Arguments freelistrep n p : simpl never.

Lemma freelistrep_local_prop: forall n p,
   freelistrep n p |--  !! (is_pointer_or_null p /\ (n=0<->p=nullval) /\ (n>0<->isptr p))%nat.
(* FILL IN HERE *) Admitted.
#[export] Hint Resolve freelistrep_local_prop : saturate_local.

Lemma freelistrep_valid_pointer:
  forall n p,
   freelistrep n p |-- valid_pointer p.
(* FILL IN HERE *) Admitted.
#[export] Hint Resolve freelistrep_valid_pointer : valid_pointer.
(** [] *)

(* ################################################################# *)
(** * malloc_token *)

(** Suppose the user does [p = malloc(7);].  Then [p] points to
  a newly allocated block of 7 bytes.  What does [malloc_token(p)]
  represent?

사용자가 [p = malloc(7);]을 실행했다고 하자. 그러면 [p]는 새로 할당한 7바이트 블록을 가리킨다.
이때 [malloc_token(p)]는 무엇을 나타낼까?
  - Normally, there must be some way for [free(p)] to figure out
   the size of the block.  This can be done by having a header word,
   just before address p, that gives the size (though there are other
   ways to do it).  Normally, this header word is part of what
   malloc_token represents.  But in this implementation, all blocks
   are the same size, so there's no need for such a header.

- 보통 [free(p)]가 블록 크기를 알아낼 방법이 필요하다. 예를 들어 주소 p 바로 앞의 헤더 워드에
크기를 저장할 수 있다. 물론 다른 방법도 있다. 이런 헤더 워드가 있다면 보통 malloc_token이
나타내는 영역에 포함된다. 여기서는 모든 블록의 크기가 같으므로 헤더가 필요 없다.
  - The memory-manager's free list contains blocks all of size
   sizeof(tcell), which  is 16 bytes when [sizeof(size_t)=4] or
   32 bytes when [sizeof(size_t)=8].  When [malloc(7)] splits a
   block into two pieces, the malloc_token represents the
   second piece, the portion of the block between offset 7 and the end.
   That is the [memory_block] shown in the definition below.

- 메모리 관리자의 가용 목록에는 sizeof(tcell) 크기의 블록만 들어 있다. [sizeof(size_t)=4]이면
16바이트, [sizeof(size_t)=8]이면 32바이트다. [malloc(7)]이 블록을 둘로 나누면 malloc_token은
오프셋 7부터 끝까지인 두 번째 조각을 나타낸다. 아래 정의에 나오는 [memory_block]이 바로 이
부분이다.
  - In addition, the malloc_token has three propositional facts about
   address [p], that will assist the [free()] function in reconstituting
   the two parts of the split block. *)

- malloc_token에는 주소 [p]에 대한 세 가지 명제도 들어 있다. [free()]가 나뉘었던 두 조각을 다시
하나의 블록으로 합칠 때 이 성질을 사용한다.

Definition malloc_token_sz (sh: share) (n: Z) (p: val) : mpred :=
  !! (field_compatible tcell [] p
      /\ malloc_compatible (sizeof tcell) p
      /\ 0 <= n <= sizeof tcell)
 &&  memory_block Ews (sizeof tcell - n) (offset_val n p).

(** **** Exercise: 2 stars, standard (malloc_token_properties) *)

**** 연습문제: 별 2개, 표준 (malloc_token_properties)
Lemma malloc_token_sz_valid_pointer:
    forall (sh : share) (sz : Z)  (p : val),
            sz <= 0 ->
              malloc_token_sz sh sz p |-- valid_pointer p.
(* FILL IN HERE *) Admitted.

Lemma  malloc_token_sz_local_facts :
   forall (sh : share) (sz : Z) (p : val),
     malloc_token_sz sh sz p |-- !! malloc_compatible sz p.
(* FILL IN HERE *) Admitted.
(** [] *)

(** The next three lines define an opaque constant that, nevertheless,
  rep_lia can unfold.     See VC.pdf, chapter 65 "Opaque Constants". *)

다음 세 줄은 불투명한 상수를 정의한다. 불투명하지만 rep_lia에서는 정의를 펼칠 수 있다. VC.pdf의
65장 “Opaque Constants”를 참고하자.
Definition N : Z := proj1_sig (opaque_constant 80000).
Definition N_eq : N=_ := proj2_sig (opaque_constant _).
#[export] Hint Rewrite N_eq : rep_lia.

(* ----------------------------------------------------------------- *)
(** *** Digression (feel free to skip this) *)

*** 보충 설명(건너뛰어도 좋다)

Module Digression.
(** Suppose someone changes the source program stdlib2.c,  putting a
  different constant than 80000.  You would like your verification
  script to automatically adjust.    We will revise the line,
  [Definition N : Z := ...]  to find the constant automagically.

누군가 stdlib2.c에서 80000을 다른 상수로 바꾼다고 하자. 검증 스크립트도 자동으로 새 값에
맞춰지면 좋을 것이다. [Definition N : Z := ...]를 수정해 프로그램에서 상수를 알아서 찾도록 하자.

  Step one is to find the constant.  You can look in stdlib2.v, which
  is produced by CompCert clightgen from stdlib2.c, for the variable
  definition v_pool.  And now look where the number 80000 appears
  in [gvar_info(v_pool)]: *)

우선 상수를 찾아야 한다. CompCert의 clightgen이 stdlib2.c로부터 생성한 stdlib2.v에서 변수 정의
v_pool을 찾자. 이제 [gvar_info(v_pool)]에서 80000이 어디에 나타나는지 살펴보자.
Compute gvar_info (stdlib2.v_pool).
  (*   = Tarray
         (Tstruct 57 {| attr_volatile := false; attr_alignas := None |})
         80000
         {| attr_volatile := false; attr_alignas := None |}
     : type *)

(** It's easy to extract that number automatically: *)

이 수를 자동으로 꺼내는 일은 간단하다.

Compute match gvar_info (stdlib2.v_pool) with Tarray _ n _ => n | _ => 0 end.
  (*  = 80000: Z *)

(** The following definition of [N] won't work well, because N will
  not be a constant, it'll be a match expression: *)

다음과 같이 [N]을 정의하면 N이 상수가 아니라 match 식으로 남아 사용하기 불편하다.
Definition N' := match gvar_info (stdlib2.v_pool) with Tarray _ n _ => n | _ => 0 end.
Print N'.  (* N' = match gvar_info v_pool with Tarray _ n _ => n | _ => 0 end *)

(** So instead, use this Rocq trick: *)

그 대신 다음 Rocq 기법을 써 보자.

Definition N'' :=
  ltac:(let x := constr:(match gvar_info (stdlib2.v_pool) with
                         | Tarray _ n _ => n
			 | _ => 0 end)
        in let x := eval compute in x in exact x).
Print N''. (* N'' = 80000 : Z *)

(** Now, throw away N'' and we'll combine the two tricks together:

이제 N''은 버리고 두 기법을 결합한다.
 - [opaque_constant] to define a constant that won't unfold except
    by explicit rewriting; and

- [opaque_constant]로 명시적으로 재작성할 때만 펼쳐지는 상수를 정의한다.
 - extract the value of the constant from the program itself. *)

- 상수의 값은 프로그램 자체에서 추출한다.
Definition N := proj1_sig (opaque_constant
                            (ltac:(let x := constr:(match gvar_info (stdlib2.v_pool) with
                                          Tarray _ n _ => n | _ => 0 end)
                                    in let x := eval compute in x in exact x))).
Definition N_eq : N=_ := proj2_sig (opaque_constant _).
#[export] Hint Rewrite N_eq : rep_lia.
Check N_eq.  (* : N = 80000 *)

End Digression.

(* ----------------------------------------------------------------- *)
(** *** End of digression. Aren't you glad you skipped it? *)

*** 보충 설명 끝. 건너뛰길 잘했다는 생각이 들지 않는가?

(* ################################################################# *)
(** * Defining the mem_mgr APD *)

* mem_mgr APD 정의하기

(** This [mem_mgr] predicate is the client-view abstract predicate
  that characterizes the contents of this module's global state variables,
  [pool], [pool_index], and [freelist]. *)

[mem_mgr]는 클라이언트 관점의 추상 술어로, 이 모듈의 전역 상태 변수 [pool], [pool_index],
[freelist]에 들어 있는 내용을 기술한다.

Definition mem_mgr (gv: globals) : mpred :=
 EX i: Z, EX p: val, EX frees: nat,
  !! (0 <= i <= N) &&
  data_at Ews tint (Vint (Int.repr i)) (gv _pool_index) *
  data_at_ Ews (tarray tcell (N-i))
     (field_address0 (tarray tcell N) [ArraySubsc i]  (gv _pool)) *
  data_at Ews (tptr tcell) p (gv _freelist) *
  freelistrep frees p.


-/

def WellFormed (pool : Pool) : Prop :=
  pool.next ≤ capacity ∧ pool.freeCells.Nodup ∧ ∀ p ∈ pool.freeCells, p < pool.next

/-
Definition M : MallocFreeAPD :=
    Build_MallocFreeAPD mem_mgr malloc_token_sz
           malloc_token_sz_valid_pointer malloc_token_sz_local_facts.

(* ################################################################# *)
(** * Constructing Vprog and Gprog *)

* Vprog와 Gprog 구성하기

  Definition MF_ASI: funspecs := MallocFreeASI M.
  Definition MF_imported_specs:funspecs :=  nil.
  Definition MF_internal_specs: funspecs := MF_ASI.
  Definition MF_globals gv : mpred:= Spec_stdlib.mem_mgr M gv.
  Definition MFVprog : varspecs. mk_varspecs stdlib2.prog. Defined.
  Definition MFGprog: funspecs := MF_imported_specs ++ MF_internal_specs.

(** **** Exercise: 3 stars, standard (stdlib2_body_malloc) *)

**** 연습문제: 별 3개, 표준 (stdlib2_body_malloc)


-/

theorem mallocPreserves (pointerBytes n : Nat) (pool : Pool) (h : WellFormed pool) :
    WellFormed (malloc pointerBytes n pool).2 := by
  sorry

/-
Lemma body_malloc: semax_body MFVprog MFGprog f_malloc (malloc_spec_sz M).
(* FILL IN HERE *) Admitted.
(** [] *)

(** **** Exercise: 3 stars, standard (stdlib2_body_free) *)

**** 연습문제: 별 3개, 표준 (stdlib2_body_free)

-/

theorem freePreserves (p : Nat) (pool : Pool) (h : WellFormed pool)
    (live : p < pool.next) (owned : p ∉ pool.freeCells) :
    WellFormed (free (some p) pool) := by
  sorry

/-
Lemma body_free: semax_body MFVprog MFGprog f_free (free_spec_sz M).
(* FILL IN HERE *) Admitted.
(** [] *)

(** **** Exercise: 2 stars, standard (stdlib2_body_exit) *)

**** 연습문제: 별 2개, 표준 (stdlib2_body_exit)
Lemma body_exit: semax_body MFVprog MFGprog f_exit exit_spec.
(* FILL IN HERE *) Admitted.
(** [] *)

(* ################################################################# *)
(** * Initializers for global data *)

* 전역 데이터 초기화

Check @Comp_MkInitPred.
(**  Each VSU may have private global variables that constitute its
  "local state".  The client of the VSU should not access these
  directly; and in separation logic all these variables should be
  abstracted as a single abstract predicate.  Since these variables
  may have initial values that concretely represent some abstract
  state, we need an axiom in the VSU interface (proved as a lemma
  in the VSU implementation), saying that the initial values
  properly represent a proper state of the abstract predicate. *)

VSU는 비공개 전역 변수로 자신의 지역 상태를 구성할 수 있다. 클라이언트는 이 변수들에 직접
접근하지 않아야 하며, 분리 논리에서는 모두 하나의 추상 술어로 묶어야 한다. 전역 변수들의
구체적인 초깃값이 특정 추상 상태를 표현할 수 있으므로, 그 초깃값들이 추상 술어가 허용하는 상태를
올바로 표현한다는 사실도 필요하다. 이는 VSU 인터페이스에서는 공리로 제공하고 VSU 구현에서
보조정리로 증명한다.

(** **** Exercise: 2 stars, standard (stdlib2_initialize) *)

**** 연습문제: 별 2개, 표준 (stdlib2_initialize)

-/

theorem initializePool : WellFormed initial := by
  simp [WellFormed, initial, capacity]

/-
Lemma initialize: VSU_initializer prog MF_globals.
Proof.
InitGPred_tac.
unfold MF_globals.
(* FILL IN HERE *) Admitted.

(* ================================================================= *)
(** ** Defining the pieces of a VSU

** VSU의 구성 요소 정의하기

    And now, in the usual way, we can put totether the pieces: *)

이제 앞에서와 같은 방식으로 구성 요소를 조립할 수 있다.

(* ################################################################# *)
(** * Constructing the Component and the VSU *)

* 컴포넌트와 VSU 구성하기

  Definition MF_Externs : funspecs := nil.

Definition MallocFreeVSU: @VSU NullExtension.Espec
         MF_Externs MF_imported_specs ltac:(QPprog prog) MF_ASI MF_globals.
  Proof.
 mkVSU prog MF_internal_specs.
    - solve_SF_internal body_malloc.
    - solve_SF_internal body_free.
    - solve_SF_internal body_exit.
    - apply initialize; auto.
Qed.

(* ================================================================= *)
(** ** Next Chapter: [VSU_main2] *)

** 다음 장: [VSU_main2]

(* 2026-08-24 10:27 *)

-/

open VC.Spec_stdlib
variable {H : Type} {m : Memory H}

/-- Interpretation of the C fields for one ABI and one globals environment. -/
-- 하나의 ABI와 전역 변수 환경에서 C 구조체의 필드를 어떻게 해석할지 기술한다.
structure PoolLayout (H : Type) where
  cell : Layout H
  freeCell : Nat → Nat → Assertion H
  poolIndex : Nat → Assertion H
  unusedSuffix : Nat → Nat → Assertion H
  freelistHead : Nat → Assertion H

def freelistrep {H : Type} {m : Memory H} (fields : PoolLayout H) : Nat → Nat → Assertion H
  | 0, p => fun h => p = 0 ∧ m.emp h
  | n + 1, p => fun h => ∃ q, m.mallocCompatible fields.cell.size p ∧
      sep m (fields.freeCell p q) (freelistrep (m := m) fields n q) h

/-- The token owns the unused bytes at the end of the cell allocated to the caller. -/
-- 토큰은 호출자에게 할당한 셀 끝부분에서 사용하지 않는 바이트들을 소유한다.
def mallocTokenSz {H : Type} {m : Memory H} (fields : PoolLayout H) (n : Int) (p : Nat) : Assertion H :=
  fun h => fields.cell.fieldCompatible p ∧ m.mallocCompatible fields.cell.size p ∧
    0 ≤ n ∧ n ≤ fields.cell.size ∧ m.memoryBlock (fields.cell.size - n) (p + n.toNat) h

def memMgr {H : Type} {m : Memory H} (fields : PoolLayout H) : Assertion H := fun h =>
  ∃ i p count, i ≤ capacity ∧
    sep m (sep m (sep m (fields.poolIndex i) (fields.unusedSuffix i (capacity - i)))
      (fields.freelistHead p)) (freelistrep (m := m) fields count p) h

structure PoolLayoutLaws (m : Memory H) (fields : PoolLayout H) : Prop where
  cellPositive : 0 < fields.cell.size
  validBlock : ∀ n p h, 0 < n → m.memoryBlock n p h → m.validPointer p h
  compatiblePrefix : ∀ n p, 0 ≤ n → n ≤ fields.cell.size →
    m.mallocCompatible fields.cell.size p → m.mallocCompatible n p
  freeCellPtr : ∀ p q h, fields.freeCell p q h → p ≠ 0 ∧ m.validPointer p h
  nullValid : ∀ h, m.emp h → m.validPointer 0 h
  validLeft : ∀ p a b h, m.split a b h → m.validPointer p a → m.validPointer p h

theorem freelistFacts (fields : PoolLayout H) (laws : PoolLayoutLaws m fields) (n p : Nat)
    (h : H) (rep : freelistrep (m := m) fields n p h) :
    (n = 0 ↔ p = 0) ∧ m.validPointer p h := by
  cases n with
  | zero =>
    obtain ⟨rfl, he⟩ := rep
    exact ⟨Iff.rfl, laws.nullValid h he⟩
  | succ n =>
    obtain ⟨q, _, a, b, hab, ha, _⟩ := rep
    obtain ⟨hp, valid⟩ := laws.freeCellPtr p q a ha
    exact ⟨by simp [hp], laws.validLeft p a b h hab valid⟩

theorem tokenValidPointer (fields : PoolLayout H) (laws : PoolLayoutLaws m fields)
    (n : Int) (p : Nat) (hn : n ≤ 0) :
    Entails (mallocTokenSz (m := m) fields n p) (m.validPointer p) := by
  intro h ht
  obtain ⟨_, _, lower, _, block⟩ := ht
  have zero : n = 0 := by omega
  subst n
  apply laws.validBlock fields.cell.size p h laws.cellPositive
  simpa using block

theorem tokenLocalFacts (fields : PoolLayout H) (laws : PoolLayoutLaws m fields)
    (n : Int) (p : Nat) (h : H) (ht : mallocTokenSz (m := m) fields n p h) :
    m.mallocCompatible n p :=
  laws.compatiblePrefix n p ht.2.2.1 ht.2.2.2.1 ht.2.1

def mallocFreeAPD (fields : PoolLayout H) (laws : PoolLayoutLaws m fields) : MallocFreeAPD m where
  memMgr := memMgr (m := m) fields
  token := mallocTokenSz (m := m) fields
  valid := tokenValidPointer fields laws
  compatible := tokenLocalFacts fields laws

/-- Initial pool globals, with every cell unused and the free-list head set to NULL. -/
-- 풀 전역 변수의 초기 상태다. 모든 셀이 미사용 상태이고 가용 목록의 머리는 NULL이다.
def globalInitializer {H : Type} {m : Memory H} (fields : PoolLayout H) : Assertion H :=
  sep m (sep m (sep m (fields.poolIndex 0) (fields.unusedSuffix 0 capacity))
    (fields.freelistHead 0)) m.emp

theorem initializeGlobals (fields : PoolLayout H) :
    Entails (globalInitializer (m := m) fields) (memMgr (m := m) fields) := by
  intro h hh
  obtain ⟨a, b, hab, globals, empty⟩ := hh
  refine ⟨0, 0, 0, Nat.zero_le _, a, b, hab, ?_, rfl, empty⟩
  simpa using globals

end VC.VSU_stdlib2
