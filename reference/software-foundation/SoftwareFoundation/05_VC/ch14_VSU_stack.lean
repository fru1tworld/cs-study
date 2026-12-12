import SoftwareFoundation.«05_VC».ch11_Spec_stack

namespace VC.VSU_stack

/-
(** * VSU_stack: VSU verification of the Stack module *)

* VSU_stack: 스택 모듈의 VSU 검증

(* ================================================================= *)
(** ** stack2.c

    The module stack2.c is slightly adjusted from stack.c; it uses an
  internal function surely_malloc, just to illustrate how to handle
  local functions that are not exported in the ASI module interface.

stack2.c는 stack.c를 조금 수정한 모듈이다. ASI 모듈 인터페이스에 공개하지 않는 내부 함수의 처리
방법을 보여 주기 위해 surely_malloc이라는 내부 함수를 사용한다.

    #include <stddef.h>
    #include "stdlib.h"
    #include "stack2.h"

    struct cons { int value; struct cons *next; };

    struct stack { struct cons *top; };

    void *surely_malloc (size_t n) {
      void *p = malloc(n);
      if (!p) exit(1);
      return p;
    }

    struct stack *newstack(void) {
      struct stack *p;
      p = (struct stack * ) surely_malloc(sizeof (struct stack));
      p->top = NULL;
      return p;
    }

    void push (struct stack *p, int i) {
      struct cons *q;
      q = (struct cons * ) surely_malloc(sizeof (struct cons));
      q->value = i;
      q->next = p->top;
      p->top = q;
    }

    int pop (struct stack *p) {
      struct cons *q;
      int i;
      q = p->top;
      p->top = q->next;
      i = q->value;
      free(q);
      return i;
    }
*)

(* ################################################################# *)
(** * Building the VSU

* VSU 구성하기

    Now we can verify the implementations of the individual modules.
  That is, for each module, we produce a VSU, a Verified Software Unit.

이제 모듈별 구현을 검증할 수 있다. 각 모듈에 대해 검증된 소프트웨어 단위(VSU)를 하나씩 만든다.

  Each of these verifications imports only ASIs (abstract specification
  interfaces), not other VSUs; that is, the verification of a module
  depends only on interfaces, not on the implementations (or
  verifications) of other modules.

개별 모듈을 검증할 때 가져오는 것은 추상 명세 인터페이스(ASI)뿐이다. 다른 VSU까지 가져올 필요가
없으므로, 검증은 다른 모듈의 구현이나 검증 방식에 의존하지 않고 그 인터페이스만 사용한다.

  We start by importing floyd.proofauto, as usual, but also
  the floyd.VSU support. *)

먼저 평소처럼 floyd.proofauto를 가져오고, 이번에는 VSU를 지원하는 floyd.VSU도 가져온다.

Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.

(** Next, we import the ASIs of the imported modules, and of this
  module.  Since [stack2.c] uses the malloc/free library (exported
  from our stdlib module), we import [Spec_stdlib] as well
  as [Spec_stack]. *)

다음으로 이 모듈이 사용하는 모듈들의 ASI와 자기 자신의 ASI를 가져온다. [stack2.c]는 stdlib
모듈이 공개하는 malloc/free 라이브러리를 쓰므로 [Spec_stack]과 함께 [Spec_stdlib]도 가져온다.

Require Import VC.Spec_stdlib.
Require Import VC.Spec_stack.

(** Next, as usual we import a C program file (as parsed by clightgen).
  But we can import just this module: *)

이어서 평소처럼 clightgen이 파싱한 C 프로그램 파일을 가져온다. 여기서는 이 모듈의 파일 하나만
가져오면 된다.
Require Import VC.stack2.

(** _CompSpecs_ stands for "composite specifications", that is,
  CompCert's description of the struct and union types defined
  in this module.  The different modules of a program, that is,
  the different .c files that will be linked together,  may have
  different structs and unions.  Here we process the compspecs
  of _this_ module. Here, [prog] is really VC.stack2.prog.  *)

CompSpecs는 composite specifications의 줄임말로, 이 모듈에서 정의한 struct와 union 타입에 대한
CompCert의 기술이다. 프로그램의 모듈들, 즉 링크할 여러 .c 파일에는 서로 다른 struct와 union이
있을 수 있다. 여기서는 이 모듈의 compspecs만 처리한다. [prog]가 가리키는 실제 이름은
VC.stack2.prog다.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.

(** Recall that our ASIs are parameterized by the APDs they use;
  and we used a Section for that purpose in [Spec_stack].
  The StackASI was parameterized by (M: MallocFreeAPD) and
  (STACK: StackAPD).

ASI는 자신이 사용하는 APD를 매개변수로 받는다. [Spec_stack]에서는 이를 위해 Section을 사용했다.
StackASI가 받는 매개변수는 (M: MallocFreeAPD)과 (STACK: StackAPD)였다.

  The Stack VSU will use the same two APDs.  As before, M will
  be a parameter.  But STACK will not be a parameter: we will
  build and instantiate that APD in this verification.  So our
  [Section Stack_VSU] is only for the purpose of parameterizing by M. *)

스택 VSU에서도 같은 두 APD를 사용한다. M은 이전처럼 매개변수로 받는다. 반면 STACK은 이번
검증에서 직접 구성해 인스턴스를 만든다. 따라서 [Section Stack_VSU]는 M을 매개변수로 받기
위해서만 사용한다.

Section Stack_VSU.
Variable M: MallocFreeAPD.

(* ================================================================= *)
(** ** First, instantiate the APD *)

** 먼저 APD의 인스턴스 만들기

(** Now it's time to build an instance of StackAPD.  To do that,
  we need to construct the same [stack] mpred that we constructed
  in [Verif_stack].  In this exercise, you will paste in
  your solutions to the corresponding exercises in [Verif_stack],
  leading up to the definition of a StackAPD. *)

이제 StackAPD의 인스턴스를 만들 차례다. 이를 위해 [Verif_stack]에서 만들었던 것과 같은 [stack]
mpred를 구성해야 한다. 이번 연습문제에서는 [Verif_stack]의 해당 문제에서 작성한 풀이를 가져와
StackAPD를 정의한다.

(** **** Exercise: 2 stars, standard (STACK) *)

**** 연습문제: 별 2개, 표준 (STACK)

Fixpoint listrep (il: list Z) (p: val) : mpred :=
 match il with
 | i::il' => EX y: val,
        malloc_token M Ews (Tstruct _cons noattr) p *
        data_at Ews (Tstruct _cons noattr) (Vint (Int.repr i),y) p *
	listrep il' y
 | nil => !! (p = nullval) && emp
 end.


-/

open VC.Spec_stdlib VC.Spec_stack
variable {H : Type} {m : Memory H}

/-- The client C layout supplies the initialized fields of a stack record and a cons cell. -/
-- 클라이언트 쪽의 C 메모리 배치 정의에 따라 스택 레코드와 cons 셀의 초기화된 필드를 해석한다.
structure Fields (H : Type) where
  consLayout : Layout H
  stackLayout : Layout H
  consAt : Nat → Int → Nat → Assertion H
  stackAt : Nat → Nat → Assertion H

def listrep (M : MallocFreeAPD m) (f : Fields H) : List Int → Nat → Assertion H
  | [], p => fun h => p = 0 ∧ m.emp h
  | x :: xs, p => fun h => ∃ q, sep m (sep m (mallocToken M f.consLayout p)
      (f.consAt p x q)) (listrep M f xs q) h

/-
Lemma listrep_local_prop: forall il p, listrep il p |--
        !! (is_pointer_or_null p  /\ (p=nullval <-> il=nil)).
(* FILL IN HERE *) Admitted.
Local Hint Resolve listrep_local_prop : saturate_local.

Lemma listrep_valid_pointer:
  forall il p,
   listrep il p |-- valid_pointer p.
(* FILL IN HERE *) Admitted.
Local Hint Resolve listrep_valid_pointer : valid_pointer.

Definition stack (il: list Z) (p: val) :=
 EX q: val,
  malloc_token M Ews (Tstruct _stack noattr) p *
  data_at Ews (Tstruct _stack noattr) q p *
  listrep il q.


-/

def stack (M : MallocFreeAPD m) (f : Fields H) (xs : List Int) (p : Nat) : Assertion H :=
  fun h => ∃ q, sep m (sep m (mallocToken M f.stackLayout p) (f.stackAt p q))
    (listrep M f xs q) h

/-- Concrete C field predicates must discharge the local facts and validity obligations. -/
-- 구체적인 C 필드 술어를 사용할 때는 지역 사실을 도출하고 포인터의 유효성도 증명해야 한다.
def stackAPD (M : MallocFreeAPD m) (f : Fields H)
    (localFacts : ∀ xs p h, stack M f xs p h → p ≠ 0)
    (valid : ∀ xs p, Entails (stack M f xs p) (m.validPointer p)) : StackAPD m :=
  ⟨stack M f, localFacts, valid⟩

/-
Arguments stack il p : simpl never.

Lemma stack_local_prop: forall il p, stack il p |--  !! (isptr p).
(* FILL IN HERE *) Admitted.
Local Hint Resolve stack_local_prop : saturate_local.

Lemma stack_valid_pointer:
  forall il p,
   stack il p |-- valid_pointer p.
(* FILL IN HERE *) Admitted.
Local Hint Resolve stack_valid_pointer : valid_pointer.
(** [] *)

(** Now we can construct STACK, an instance of StackAPD, by
  gluing together the [stack] predicate with the two lemmas
  about it. *)

[stack] 술어와 그에 대한 두 보조정리를 하나로 묶으면 StackAPD의 인스턴스 STACK을 만들 수 있다.

Definition STACK : StackAPD :=
    Build_StackAPD stack stack_local_prop stack_valid_pointer.

(* ################################################################# *)
(** * Internal functions *)

* 내부 함수

(** Each internal function needs a funspec.  Unlike the exported
  functions, whose funspecs go in the ASI (such as [Spec_stack]),
  funspecs for internal functions go here in the VSU. *)

각 내부 함수에도 함수 명세가 필요하다. 공개 함수의 명세는 [Spec_stack] 같은 ASI에 두지만 내부
함수의 명세는 이 VSU에 둔다.

Definition surely_malloc_spec :=
  DECLARE _surely_malloc
   WITH t:type, gv: globals
   PRE [ size_t ]
       PROP (0 <= sizeof t <= Ptrofs.max_unsigned;
                complete_legal_cosu_type t = true;
                natural_aligned natural_alignment t = true)
       PARAMS (Vptrofs (Ptrofs.repr (sizeof t))) GLOBALS (gv)
       SEP (mem_mgr M gv)
    POST [ tptr tvoid ] EX p:_,
       PROP ()
       RETURN (p)
       SEP (mem_mgr M gv; malloc_token M Ews t p * data_at_ Ews t p).


-/

def surelyMallocSpec (M : MallocFreeAPD m) (t : Layout H) : Contract H Nat where
  pre := (mallocTyped M t).pre
  post := fun p => sep m M.memMgr (sep m (mallocToken M t p) (t.dataAt p))

/-
(* ================================================================= *)
(** ** Constructing Vprog and Gprog *)

** Vprog와 Gprog 구성하기

(** Imports of a VSU is just the concatenation of all the
   ASIs of the modules that it's importing: *)

VSU의 Imports는 가져올 모듈들의 ASI를 모두 이어 붙인 목록이다.
Definition Stack_imports : funspecs := MallocFreeASI M.

(** Privates of a module are the funspecs of locally defined
  functions that are _not_ to be exported for client use *)

모듈의 Privates는 그 안에서 정의하고 클라이언트에게 공개하지 않을 함수의 명세다.
Definition Stack_private : funspecs := [surely_malloc_spec].

(** Internals are just the Privates and the other internal funspecs.
  _IF_ the module does not re-export any imported functions, then that's
  just the same as the Privates plus the Exports, as shown here: *)

Internals는 Privates와 그 밖의 내부 함수 명세를 합친 것이다. 다른 곳에서 가져온 함수를 다시
공개하지 않는 모듈이라면 아래와 같이 Privates와 Exports를 합한 것과 일치한다.
Definition Stack_internals : funspecs := Stack_private ++ (StackASI M STACK).

(** Gprog is the basis on which to prove each semax_body;
  it is always the Imports plus the Internals *)

Gprog는 각 semax_body 증명의 기초가 되는 명세 목록이며, 항상 Imports와 Internals를 합쳐
구성한다.
Definition Stack_Gprog : funspecs := Stack_imports ++ Stack_internals.

(** For every module except Main, the Vprog is computed as, *)

Main을 제외한 모든 모듈의 Vprog는 다음과 같이 계산한다.
Definition Stack_Vprog : varspecs.  mk_varspecs prog. Defined.

(* ================================================================= *)
(** ** Proofs of the function bodies *)

** 함수 본문 증명
(** **** Exercise: 2 stars, standard (stack_bodies)

**** 연습문제: 별 2개, 표준 (stack_bodies)

    Copy and adapt these proofs from [Verif_stack]. *)

[Verif_stack]에서 작성한 증명들을 가져와 여기에 맞게 수정하자.

Lemma body_pop: semax_body Stack_Vprog Stack_Gprog f_pop (pop_spec M STACK).
Proof.
start_function.
simpl stackrep.
(* FILL IN HERE *) Admitted.

Lemma body_push: semax_body Stack_Vprog Stack_Gprog f_push (push_spec M STACK).
Proof.
start_function.
simpl stackrep.
forward_call (Tstruct _cons noattr, gv).
(* FILL IN HERE *) Admitted.

Lemma body_newstack: semax_body Stack_Vprog Stack_Gprog f_newstack (newstack_spec M STACK).
Proof.
start_function.
(* FILL IN HERE *) Admitted.

Lemma body_surely_malloc: semax_body Stack_Vprog Stack_Gprog f_surely_malloc surely_malloc_spec.
Proof.
start_function.
forward_call (malloc_spec_sub M t) gv.
(* FILL IN HERE *) Admitted.
(** [] *)

(* ################################################################# *)
(** * Construction of the VSU *)

* VSU 구성

(** Programs that do input/output need an "External Specification"
  (or [Espec]) that characterizes the interaction.  All the VSUs of the
  program must use the same Espec.   Since this program doesn't do
  any I/O, it can use the standard trivial Espec, as follows: *)

입출력을 수행하는 프로그램에는 외부와의 상호작용을 기술하는 외부 명세(External Specification,
[Espec])가 필요하다. 한 프로그램의 모든 VSU는 같은 Espec을 사용해야 한다. 이 프로그램에는
입출력이 없으므로 다음과 같이 자명한 표준 Espec을 사용한다.
#[export] Existing Instance NullExtension.Espec.

(** Notice that all the [semax_body] proofs above didn't depend at all
  on which Espec we use, so they're portable to any Espec.  That wouldn't
  be true if some of them did I/O. *)

앞에서 작성한 [semax_body] 증명은 어느 Espec을 선택하는지에 의존하지 않았다. 따라서 어떤
Espec에도 그대로 쓸 수 있다. 함수 중 하나라도 입출력을 했다면 이런 성질을 기대할 수 없다.

(** To construct the StackVSU, we first define its _type_, as follows: *)

StackVSU를 구성하려면 먼저 다음과 같이 타입을 정의한다.
Lemma StackVSU: VSU nil Stack_imports ltac:(QPprog stack2.prog)
                                           (StackASI M STACK) emp.
(** That is,

각 인자는 다음을 뜻한다.
 - nil,  the Externs of this module;

- nil은 이 모듈의 Externs다.
 - [Stack_imports], the Imports of this module;

- [Stack_imports]는 이 모듈의 Imports다.
 - [prog], the _program_ of this module, but transformed into a [QP.program]
   by the [QPprog] tactic;

- [prog]는 이 모듈의 프로그램으로, [QPprog] 전술이 [QP.program]으로 변환한 형태를 사용한다.
 - [StackASI], the Exports of this module;

- [StackASI]는 이 모듈의 Exports다.
 - [emp] is the global-variable specifier, since this implementation
      of the stack module has no global variables of its own.

- [emp]는 전역 변수의 명세다. 이 스택 모듈 구현에는 자체 전역 변수가 없기 때문이다.
     *)

(**  Having specified the StackVSU lemma, we now prove it.
  The [mkVSU] line has two arguments: The C program (stack2.prog),
  and the Internals (that were not mentioned in the _type_ of the VSU).
  Then, there is one subgoal for each function-body defined in the .c file.
  In each subgoal,  [solve_SF_internal] solves the goal, using the
  appropriate [semax_body] lemma that you have proved. *)

이제 StackVSU 보조정리의 명제가 정해졌으므로 증명하자. [mkVSU]는 C 프로그램(stack2.prog)과
Internals를 인자로 받는다. Internals는 VSU의 타입에는 나타나지 않는다. 그 뒤에는 .c 파일에
정의한 함수 본문마다 하나씩 하위 목표가 생긴다. 각 목표는 이미 증명한 해당 [semax_body]
보조정리를 [solve_SF_internal]에 넘기면 해결된다.

Proof.
  mkVSU prog Stack_internals.
  + solve_SF_internal body_surely_malloc.
  + solve_SF_internal body_newstack.
  +
(** How do you know which [semax_body] proof to supply for
   each subgoal?  It's easy -- the subgoal has the form,
  [SF Gprog name fundef funspec], where in this case
  name is [_surely_malloc] and fundef is [Internal f_surely_malloc],
  so it's pretty clear that [body_surely_malloc] is what we want to
 provide here. *)

각 목표에 어떤 [semax_body] 증명을 넘겨야 할까? 하위 목표는 [SF Gprog name fundef funspec]
형태다. 여기서는 name이 [_surely_malloc]이고 fundef가 [Internal f_surely_malloc]이므로
[body_surely_malloc]을 사용하면 된다.
      solve_SF_internal body_push.
  + solve_SF_internal body_pop.
Qed.

End Stack_VSU.

(* ================================================================= *)
(** ** Next Chapter: [VSU_triang] *)

** 다음 장: [VSU_triang]

(* 2026-08-24 10:27 *)

-/

/-- Facts about typed cons and stack fields, and validity under extension of a heap. -/
-- 타입이 지정된 cons 및 stack 필드의 성질과 힙을 확장해도 포인터의 유효성이 유지되는 성질을
-- 기술한다.
structure FieldRules (m : Memory H) (f : Fields H) : Prop where
  consPtr : ∀ p i q h, f.consAt p i q h → p ≠ 0 ∧ m.validPointer p h
  stackPtr : ∀ p q h, f.stackAt p q h → p ≠ 0 ∧ m.validPointer p h
  nullValid : ∀ h, m.emp h → m.validPointer 0 h
  validLeft : ∀ p a b h, m.split a b h → m.validPointer p a → m.validPointer p h
  validRight : ∀ p a b h, m.split a b h → m.validPointer p b → m.validPointer p h

theorem listrepLocalProp (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) (h : H) (rep : listrep M f xs p h) : p = 0 ↔ xs = [] := by
  cases xs with
  | nil => exact ⟨fun _ => rfl, fun _ => rep.1⟩
  | cons x xs =>
    obtain ⟨q, a, b, _, ha, _⟩ := rep
    obtain ⟨a₁, a₂, _, _, field⟩ := ha
    have nonnull := (laws.consPtr p x q a₂ field).1
    simp [nonnull]

theorem listrepValidPointer (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) : Entails (listrep M f xs p) (m.validPointer p) := by
  intro h rep
  cases xs with
  | nil =>
    obtain ⟨rfl, he⟩ := rep
    exact laws.nullValid h he
  | cons x xs =>
    obtain ⟨q, a, b, outer, ha, _⟩ := rep
    obtain ⟨a₁, a₂, inner, _, field⟩ := ha
    exact laws.validLeft p a b h outer
      (laws.validRight p a₁ a₂ a inner (laws.consPtr p x q a₂ field).2)

theorem stackPointerFacts (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) (h : H) (rep : stack M f xs p h) :
    p ≠ 0 ∧ m.validPointer p h := by
  obtain ⟨q, a, b, outer, ha, _⟩ := rep
  obtain ⟨a₁, a₂, inner, _, field⟩ := ha
  obtain ⟨nonnull, valid⟩ := laws.stackPtr p q a₂ field
  exact ⟨nonnull, laws.validLeft p a b h outer (laws.validRight p a₁ a₂ a inner valid)⟩

def STACK (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f) : StackAPD m :=
  stackAPD M f (fun xs p h rep => (stackPointerFacts M f laws xs p h rep).1)
    (fun xs p h rep => (stackPointerFacts M f laws xs p h rep).2)

/-- A client can use these operations without opening the representation predicate. -/
-- 클라이언트는 표현 술어의 정의를 펼치지 않고도 이 연산들을 사용할 수 있다.
structure StackCalls (H : Type) where
  newstack : Returns H Nat
  push : Nat → Int → Returns H Unit
  pop : Nat → Returns H Int

structure Implements (run : StackCalls H) (api : StackASI H) : Prop where
  newstack : CorrectReturn run.newstack api.newstack
  push : ∀ p i xs, CorrectReturn (run.push p i) (api.push p i xs)
  pop : ∀ p i xs, CorrectReturn (run.pop p) (api.pop p i xs)

end VC.VSU_stack
