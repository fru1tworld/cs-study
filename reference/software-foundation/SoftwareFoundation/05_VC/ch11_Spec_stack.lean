import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

namespace VC.Spec_stack

/-
(** * Spec_stack: VSU specification of the Stack module *)

* Spec_stack: 스택 모듈의 VSU 명세

(** Recall the Stack module described in [Verif_stack].  Recall that
   [stack.c] really contained two modules, "stack" and "triang".  We
   will break this program into four pieces, as follows:

[Verif_stack]에서 살펴본 스택 모듈을 떠올려 보자. [stack.c] 한 파일에는 사실 두 모듈, stack과
triang이 들어 있었다. 이제 이 프로그램을 다음 네 부분으로 나눈다.

 - [stdlib.c]  (and [stdlib.h]) characterizing the external library functions, malloc, free, exit.

- [stdlib.c]와 [stdlib.h]는 외부 라이브러리 함수 malloc, free, exit를 기술한다.
 - [stack2.c]  (and [stack2.h]) with newstack, push, pop.

- [stack2.c]와 [stack2.h]에는 newstack, push, pop이 들어간다.
 - [triang2.c] (and [triang2.h]) with push_increasing, pop_and_add, and triang.

- [triang2.c]와 [triang2.h]에는 push_increasing, pop_and_add, triang이 들어간다.
 - [main2.c] with a main function that calls triang.

- [main2.c]에는 triang을 호출하는 main 함수가 들어간다.

For the [stack] module we have the header file [stack2.h]:

[stack] 모듈의 헤더 파일 [stack2.h]는 다음과 같다.

    /* stack2.h */
    #include <stddef.h>
    struct stack;
    struct stack *newstack(void);
    void push (struct stack *p, int i);
    int pop (struct stack *p);
*)

(* ################################################################# *)
(** * Let's verify! *)

* 검증해 보자!

Require Import VST.floyd.proofauto.
Require Import VC.stack2.
Require Import VC.Spec_stdlib.

(* ================================================================= *)
(** ** Abstract Predicate Declaration (APD)

** 추상 술어 선언(APD)

    As you recall from [Verif_stack], the stack module implements
  an abstract data type; that is, a data structure with a private representation
  and public operators.  In the C program, the name of the type is [struct stack],
  and in the header file above, we emphasize that the representation is
  private by writing [struct stack;] instead of [struct stack {...fields...};].

[Verif_stack]에서 보았듯이 스택 모듈은 추상 자료형을 구현한다. 내부 표현을 감추고 연산만
공개하는 자료구조다. C 프로그램에서 이 타입의 이름은 [struct stack]이다. 위 헤더에서는 내부
표현이 비공개라는 점을 드러내려고 필드까지 적은 [struct stack {...fields...};] 대신
[struct stack;]만 선언했다.

  That means any .c file that imports just [stack.h] can't access the individual
  fields, and is meant to use the API functions [newstack], [push], and [pop] to
  create and manipulate values of type <struct stack *>.  C programs can't
  exactly _enforce_ this, because the client could "cheat" by declaring
  <struct stack {...fields...}> or by casting values of type <struct stack *> to
  other types.  But in our VST verification, we _can_ enforce this data abstraction.
  We do so by making an _Abstract Predicate Declaration_  (APD) . *)

따라서 [stack.h]만 포함하는 .c 파일에서는 각 필드에 접근할 수 없다. <struct stack *> 타입의 값을
만들고 다룰 때는 API 함수 [newstack], [push], [pop]을 사용하도록 설계한 것이다. 다만 C에서는
클라이언트가 <struct stack {...fields...}>를 직접 선언하거나 <struct stack *> 값을 다른 타입으로
캐스팅해 이 제약을 우회할 수 있다. VST로 검증할 때는 추상 술어 선언(Abstract Predicate
Declaration, APD)을 만들어 이 데이터 추상화를 강제할 수 있다.

Record StackAPD := {
  stackrep: list Z -> val -> mpred;
  stackrep_local_facts: forall il p, stackrep il p |-- !! (isptr p);
  stackrep_valid_pointer: forall il p, stackrep il p |-- valid_pointer p
}.


-/

open VC.Spec_stdlib

structure StackAPD {H : Type} (m : Memory H) where
  stackrep : List Int → Nat → Assertion H
  localFacts : ∀ xs p h, stackrep xs p h → p ≠ 0
  validPointer : ∀ xs p, Entails (stackrep xs p) (m.validPointer p)

/-
(** Here, [stackrep] serves the same purpose as [stack] in [Verif_stack];
  that is, it is the separation-logic representation relation for stacks.
  In particular, [stackrep il p]  is an [mpred] that says, "at address p is
  a data structure representing the sequence il".  But the difference here
  is that we don't say _what_ the representation is, we just give its type
  signature, [list Z -> val -> mpred].  In addition, we must provide
  the [local_facts] and the [valid_pointer] lemmas for this relation, just
  as we did in [Verif_stack]; but here we just present them as axioms,
  not as theorems.  All of this is bundled into a Record, the _abstract
  predicate declaration_ (APD).  The client need never know how the
  data structure is really represented, that is, the details of the stackrep
  predicate. *)

여기서 [stackrep]은 [Verif_stack]의 [stack]처럼 분리 논리에서 스택의 표현 관계를 나타낸다.
[stackrep il p]는 “주소 p에 수열 il을 표현하는 자료구조가 있다”는 [mpred]다. 이 선언에서는
구체적인 표현 방법을 정하지 않고 타입 시그니처 [list Z -> val -> mpred]만 제시한다.
[Verif_stack]에서처럼 이 관계에 대한 [local_facts]와 [valid_pointer] 보조정리도 제공해야 한다.
여기서는 두 성질을 공리로 요구한다. 이들을 하나의 Record로 묶은 것이 추상 술어 선언(APD)이다.
클라이언트는 자료구조의 실제 표현, 곧 stackrep 술어의 내부 정의를 몰라도 된다.

(** If we examine the type of [stackrep], ... *)

[stackrep]의 타입을 살펴보면,
Check stackrep.  (* : StackAPD -> list Z -> val -> mpred

    we find that, given an _instance_    [S:StackAPD], then
   [stackrep S] will be a relation of type [list Z -> val -> mpred].
  At the moment, we don't yet have an instance; after all, this is an
  abstract data type whose representation will be provided by the
  implementation of a module, and in this file we are describing only
  the interface, not the implementation. *)

인스턴스 [S:StackAPD]가 주어졌을 때 [stackrep S]가 [list Z -> val -> mpred] 타입의 관계임을 알
수 있다. 아직 인스턴스는 없다. 추상 자료형의 표현은 모듈을 구현할 때 제공하고, 이 파일에서는
인터페이스만 기술하기 때문이다.

(** Now, just as we did in [Verif_stack], we add the lemmas/axioms
    about stackrep to the respective hint databases. *)

[Verif_stack]에서 했듯이, 이제 stackrep에 대한 보조정리와 공리를 각각 해당 힌트 데이터베이스에
추가한다.
#[export] Hint Resolve stackrep_local_facts : saturate_local.
#[export] Hint Resolve stackrep_valid_pointer: valid_pointer.

(* ================================================================= *)
(** ** Abstract Specification Interface (ASI) *)

** 추상 명세 인터페이스(ASI)

(** The specification interface between one module and another consists
  primarily of the _funspecs_ of API functions that the client module
  can call upon.  In an Abstract Specification Interface (ASI) we present those
  funspecs, but not their proofs.  Those funspecs, in their preconditions and
  postconditions, may use separation-logic predicates (mpreds) that are
  APDs -- of this module or of other modules -- and these APDs will be
  parameters of the module.  The funspecs can also use ordinary mpreds
  such as [data_at].

두 모듈 사이의 명세 인터페이스는 주로 클라이언트 모듈에서 호출할 수 있는 API 함수의
명세(funspec)로 이루어진다. 추상 명세 인터페이스(Abstract Specification Interface, ASI)에는 함수
명세를 제시하고 증명은 구현 쪽에 둔다. 명세의 사전조건과 사후조건에는 이 모듈이나 다른 모듈의
APD가 제공하는 분리 논리 술어(mpred)를 쓸 수 있다. 이때 APD는 모듈의 매개변수가 된다. [data_at]
같은 일반적인 mpred도 쓸 수 있다.

  In this case, the Stack ASI needs to refer to 2 APDs: the [MallocFreeAPD]
  imported from the MallocFree module, and the [StackAPD] that will be
  exported from this module.  That is, every funspec will be parameterized
  by [M] (an instance of [MallocFreeAPD]), and by STACK (an instance of
  [StackAPD]).  We do this using a [Section]. *)

스택 ASI는 두 APD를 참조한다. 하나는 MallocFree 모듈에서 가져오는 [MallocFreeAPD]이고, 다른
하나는 이 모듈이 내보낼 [StackAPD]다. 따라서 모든 함수 명세가 [MallocFreeAPD]의 인스턴스 [M]과
[StackAPD]의 인스턴스 STACK을 매개변수로 받는다. 이 매개변수들은 [Section] 안에서 선언한다.

Section StackASI.
Variable M: MallocFreeAPD.
Variable STACK: StackAPD.

(** Now the funspecs look just as they did in [Verif_stack], except that
  we write [mem_mgr M] instead of [mem_mgr], and we write [stackrep STACK]
  instead of [stack].  By the way, in [Verif_stack] the identifier
  mem_mgr referred to [VST.floyd.library.mem_mgr], but here we are
  referring to [Spec_stdlib.mem_mgr] which is not the same.
  We'll explain that one in Chapter [Spec_stdlib]. *)

함수 명세의 형태는 [Verif_stack]에서와 같다. 다만 [mem_mgr] 자리에는 [mem_mgr M]을, [stack]
자리에는 [stackrep STACK]을 쓴다. 참고로 [Verif_stack]의 mem_mgr는 [VST.floyd.library.mem_mgr]를
가리켰다. 여기서 가리키는 [Spec_stdlib.mem_mgr]는 별도의 술어이며, [Spec_stdlib] 장에서
설명한다.

Locate mem_mgr.  (* short for  VC.Spec_stdlib.mem_mgr *)

VC.Spec_stdlib.mem_mgr의 짧은 이름
Check mem_mgr.  (* MallocFreeAPD -> globals -> mpred. *)

Definition newstack_spec : ident * funspec :=
 DECLARE _newstack
 WITH gv: globals
 PRE [ ]
    PROP () PARAMS() GLOBALS(gv) SEP (mem_mgr M gv)
 POST [ tptr (Tstruct _stack noattr) ]
    EX p: val, PROP ( ) RETURN (p)
               SEP (stackrep STACK nil p; mem_mgr M gv).

Definition push_spec : ident * funspec :=
 DECLARE _push
 WITH p: val, i: Z, il: list Z, gv: globals
 PRE [ tptr (Tstruct _stack noattr), tint ]
    PROP (Int.min_signed <= i <= Int.max_signed)
    PARAMS (p; Vint (Int.repr i)) GLOBALS(gv)
    SEP (stackrep STACK il p; mem_mgr M gv)
 POST [ tvoid ]
    PROP ( ) RETURN ()
    SEP (stackrep STACK (i::il) p; mem_mgr M gv).

Definition pop_spec : ident * funspec :=
 DECLARE _pop
 WITH p: val, i: Z, il: list Z, gv: globals
 PRE [ tptr (Tstruct _stack noattr) ]
    PROP ()
    PARAMS (p) GLOBALS(gv)
    SEP (stackrep STACK (i::il) p; mem_mgr M gv)
 POST [ tint ]
    PROP ( ) RETURN (Vint (Int.repr i))
    SEP (stackrep STACK il p; mem_mgr M gv).


-/

variable {H : Type} {m : Memory H}

def newstackSpec (M : MallocFreeAPD m) (S : StackAPD m) : Contract H Nat where
  pre := M.memMgr
  post := fun p => sep m (S.stackrep [] p) M.memMgr

def pushSpec (M : MallocFreeAPD m) (S : StackAPD m) (p : Nat) (i : Int)
    (xs : List Int) : Contract H Unit where
  pre := fun h => -(2^31 : Int) ≤ i ∧ i < 2^31 ∧ sep m (S.stackrep xs p) M.memMgr h
  post := fun _ => sep m (S.stackrep (i :: xs) p) M.memMgr

def popSpec (M : MallocFreeAPD m) (S : StackAPD m) (p : Nat) (i : Int)
    (xs : List Int) : Contract H Int where
  pre := sep m (S.stackrep (i :: xs) p) M.memMgr
  post := fun r h => r = i ∧ sep m (S.stackrep xs p) M.memMgr h

/-
(** Now the "Stack Abstract Specification Interface" is just a list of the
   exported funspecs *)

이제 스택의 추상 명세 인터페이스는 외부에 공개하는 함수 명세를 모은 목록이다.

Definition StackASI : funspecs := [  newstack_spec; push_spec; pop_spec ].

End StackASI.

(** And remember that StackASI is parameterized by the Variables of the Section: *)

StackASI가 Section에서 선언한 Variables를 매개변수로 받는다는 점도 기억하자.
Check StackASI.  (*   : MallocFreeAPD -> StackAPD -> funspecs *)

(* ================================================================= *)
(** ** Next Chapter: [Spec_triang] *)

** 다음 장: [Spec_triang]

(* 2026-08-24 10:27 *)

-/

/-- The abstract stack predicate remains shared by all three exported contracts. -/
-- 외부에 공개하는 세 계약은 모두 같은 추상 스택 술어를 사용한다.
structure StackASI (H : Type) where
  newstack : Contract H Nat
  push : Nat → Int → List Int → Contract H Unit
  pop : Nat → Int → List Int → Contract H Int

def stackASI (M : MallocFreeAPD m) (S : StackAPD m) : StackASI H :=
  ⟨newstackSpec M S, pushSpec M S, popSpec M S⟩

end VC.Spec_stack
