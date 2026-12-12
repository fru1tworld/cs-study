import SoftwareFoundation.«05_VC».ch13_Spec_stdlib
import SoftwareFoundation.«05_VC».ch02_Verif_reverse

-- https://softwarefoundations.cis.upenn.edu/vc-current/Verif_stack.html

-- (** * Verif_stack: Stack ADT implemented by linked lists *)
-- * Verif_stack: 연결 리스트로 구현한 스택 추상 자료형
-- 
-- (** Here is a little C program, [stack.c]
-- 짧은 C 프로그램 [stack.c]를 보자.
-- 
--     #include <stddef.h>
-- 
--     extern void * malloc (size_t n);
--     extern void free (void *p);
--     extern void exit(int n);
-- 
--     struct cons {
--       int value;
--       struct cons *next;
--     };
-- 
--     struct stack {
--       struct cons *top;
--     };
-- 
--     struct stack *newstack(void) {
--       struct stack *p;
--       p = (struct stack * ) malloc (sizeof (struct stack));
--       if (!p) exit(1);
--       p->top = NULL;
--       return p;
--     }
-- 
--     void push (struct stack *p, int i) {
--       struct cons *q;
--       q = (struct cons * ) malloc (sizeof (struct cons));
--       if (!q) exit(1);
--       q->value = i;
--       q->next = p->top;
--       p->top = q;
--     }
-- 
--     int pop (struct stack *p) {
--       struct cons *q;
--       int i;
--       q = p->top;
--       p->top = q->next;
--       i = q->value;
--       free(q);
--       return i;
--     }
-- 
--  This program implements a stack ADT (abstract data type).
-- 이 프로그램은 스택 추상 자료형(ADT)을 구현한다.
--  - To create a new stack, [st = newstack();]
-- - 새 스택을 만들려면 [st = newstack();]을 실행한다.
--  - To push integer [i] onto the stack, [push(st,i);]
-- - 정수 [i]를 스택에 넣으려면 [push(st,i);]를 실행한다.
--  - To pop from the stack, [i=pop(st);]
-- - 스택에서 값을 꺼내려면 [i=pop(st);]를 실행한다.
-- 
--  This stack is implemented as a header node ([struct stack])
--  pointing to a linked list of cons cells ([struct cons]). *)
-- 이 스택의 헤더 노드([struct stack])는 cons 셀([struct cons])로 이루어진 연결 리스트를 가리킨다.
-- 
-- (* ================================================================= *)
-- (** ** Let's verify! *)
-- ** 검증해 보자!
-- 
-- Require VC.Preface. (* Check for the right version of VST *)
-- VST 버전이 맞는지 확인한다.
-- Require Import VST.floyd.proofauto.
-- Require Import VST.floyd.library.
-- Require Import VC.stack.
-- #[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
-- Definition Vprog : varspecs.  mk_varspecs prog. Defined.
-- Require Import VC.hints.  (* Import special hints for this tutorial. *)
-- 이 교재에서 사용하는 힌트를 가져온다.
-- 
-- (* ================================================================= *)
-- (** ** Malloc and free *)
-- ** malloc과 free
-- 
-- (** When you use C's malloc/free library, you write [p=malloc(n);]
--   to get a pointer [p] to a block of [n] bytes; when you're done
--   with that block, you call [free(p)] to dispose of it.
--   How does the [free] function know how many bytes to dispose?
-- C의 malloc/free 라이브러리에서는 [p=malloc(n);]으로 [n]바이트 블록을 가리키는 포인터 [p]를
-- 얻는다. 블록을 다 쓰면 [free(p)]로 해제한다. 그렇다면 [free]는 몇 바이트를 해제해야 하는지
-- 어떻게 알까?
-- 
--   The answer is, the malloc/free library puts an extra "header"
--   field just before address [p], so really you get this:
-- 한 가지 방법은 malloc/free 라이브러리가 주소 [p] 바로 앞에 헤더 필드를 하나 더 두는 것이다. 실제
-- 메모리 모습은 다음과 같다.
-- 
--       +-----------+
--       | header    |
--       +-----------+
--   p-->|  zero     |
--       +-----------+
--       |  one      |
--       +-----------+
--       |  two      |
--       +-----------+
-- 
--   where in this case, [header=3].
-- 이 예에서는 [header=3]이다.
-- 
--   In separation logic, we can describe this as
-- 분리 논리로는 다음과 같이 기술할 수 있다.
--   - [malloc_token Ews p * data_at Ews (Tstruct _mystruct noattr) (zero,one,two) p]
--   where [malloc_token Ews p] describes this picture:
-- 여기서 [malloc_token Ews p]가 나타내는 부분은 다음 그림과 같다.
-- 
--       +-----------+
--       | header    |
--       +-----------+
--   p-->
-- 
--   Of course, the malloc/free library might have a different way
--   of "remembering" the size that [p] points to, so its representation
--   of [malloc_token] is _not necessarily_ a word at offset -1.
--   Therefore, clients of the malloc/free library treat [malloc_token]
--   as an abstract predicate.  Now, the function-specifications of malloc
--   and free are something like this: *)
-- 물론 malloc/free 라이브러리가 [p]가 가리키는 영역의 크기를 다른 방식으로 기억할 수도 있다.
-- 따라서 [malloc_token]의 표현이 반드시 오프셋 -1의 워드일 필요는 없다. 클라이언트는
-- [malloc_token]을 추상 술어로 다룬다. 이제 malloc과 free의 함수 명세는 대략 다음과 같다.
-- 
-- Definition malloc_spec_example  :=
--  DECLARE _malloc
--  WITH t:type, gv: globals
--  PRE [ tuint ]
--     PROP (0 <= sizeof t <= Int.max_unsigned;
--           complete_legal_cosu_type t = true;
--           natural_aligned natural_alignment t = true)
--     PARAMS (Vint (Int.repr (sizeof t)))
--     SEP (mem_mgr gv)
--  POST [ tptr tvoid ] EX p:_,
--     PROP ()
--     RETURN (p)
--     SEP (mem_mgr gv;
--             if eq_dec p nullval then emp
--             else (malloc_token Ews t p * data_at_ Ews t p)).
-- 
-- Definition free_spec_example :=
--  DECLARE _free
--  WITH t: type, p:val, gv: globals
--  PRE [ tptr tvoid ]
--      PROP ()
--      PARAMS (p)
--      SEP (mem_mgr gv; malloc_token Ews t p; data_at_ Ews t p)
--  POST [ Tvoid ]
--      PROP () RETURN () SEP (mem_mgr gv).
-- 
-- (** If your source program says [malloc(sizeof(t))], your [forward_call]
--     should supply (as a WITH-witness) the C type [t].
--     Malloc may choose to return NULL, in which case the SEP part
--     of the postcondition is [emp], or it may return a pointer,
--     in which case you get [data_at_ Ews t p], and as a free bonus
--     you get a [malloc_token Ews t p].  But don't lose that [malloc_token]!
--     You will need to supply it later to the [free] function when
--     you dispose of the object.
-- 소스 코드가 [malloc(sizeof(t))]를 호출한다면 [forward_call]의 WITH 증거로 C 타입 [t]를 넘긴다.
-- malloc이 NULL을 반환하면 사후조건의 SEP 부분은 [emp]다. 포인터를 반환하면 [data_at_ Ews t p]와
-- 함께 [malloc_token Ews t p]도 얻는다. 이 [malloc_token]은 잘 보관하자. 나중에 객체를 해제할 때
-- [free]에 넘겨줘야 한다.
-- 
--     The SEP predicate [data_at_ Ews t p] is an _uninitialized_
--     structure of type [t].  It is equivalent to,
--     [data_at Ews t (default_val t) p].  The [default_val] is basically
--     a struct or array full of [Vundef] values. *)
-- SEP 술어 [data_at_ Ews t p]는 타입 [t]의 구조체가 아직 초기화되지 않았음을 나타낸다. 이는
-- [data_at Ews t (default_val t) p]와 동치다. [default_val]은 대체로 [Vundef] 값으로 채워진
-- 구조체나 배열이다.
-- 
-- (* ================================================================= *)
-- (** ** Specification of linked lists
-- ** 연결 리스트의 명세
-- 
--     This is much like the linked lists in [Verif_reverse]. *)
-- [Verif_reverse]에서 다룬 연결 리스트와 거의 같다.
-- 
-- Fixpoint listrep (il: list Z) (p: val) : mpred :=
--  match il with
--  | i::il' => EX y: val,
--         malloc_token Ews (Tstruct _cons noattr) p *
--         data_at Ews (Tstruct _cons noattr) (Vint (Int.repr i),y) p *
-- 	listrep il' y
--  | nil => !! (p = nullval) && emp
--  end.
-- 
-- (** Proof automation for user-defined separation predicates works better
--   if you disable automatic simplification, as follows: *)
-- 사용자 정의 분리 술어를 사용할 때는 다음과 같이 자동 단순화를 끄면 증명 자동화가 더 잘 동작한다.
-- Arguments listrep il p : simpl never.
-- 
-- (** As usual, we should populate the Hint databases
--     [saturate_local] and [valid_pointer] *)
-- 평소처럼 [saturate_local]과 [valid_pointer] 힌트 데이터베이스에 보조정리를 등록하자.
-- 
-- (** **** Exercise: 1 star, standard (stack_listrep_properties) *)
-- **** 연습문제: 별 1개, 표준 (stack_listrep_properties)
-- Lemma listrep_local_prop: forall il p, listrep il p |--
--         !! (is_pointer_or_null p  /\ (p=nullval <-> il=nil)).
-- (** See if you can remember how to prove this; or look again
--   at [Verif_reverse] to see how it's done. *)
-- 증명 방법을 떠올려 보자. 필요하면 [Verif_reverse]에서 어떻게 했는지 다시 살펴보자.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_local_prop : saturate_local.
-- 
-- Lemma listrep_valid_pointer:
--   forall il p,
--    listrep il p |-- valid_pointer p.
-- (** See if you can remember how to prove this; or look again
--   at [Verif_reverse] to see how it's done. *)
-- 증명 방법을 떠올려 보자. 필요하면 [Verif_reverse]에서 어떻게 했는지 다시 살펴보자.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve listrep_valid_pointer : valid_pointer.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Specification of stack data structure *)
-- ** 스택 자료구조의 명세
-- 
-- (** Our stack data structure looks like this:
-- 스택 자료구조의 모습은 다음과 같다.
-- 
--       +-----------+
--       | token     |
--       +-----------+       +---------
--   p-->|  top------+---q-->| linked list...
--       +-----------+       +---------
-- 
--  The stack object [p] points to a header node with one field [top]
--  (plus a malloc token); the _contents_ of the [top] field
--  is some pointer [q] that points to a linked list. *)
-- 스택 객체 [p]는 [top] 필드 하나가 있는 헤더 노드를 가리키고 malloc 토큰도 갖는다. [top] 필드의
-- 값은 연결 리스트를 가리키는 어떤 포인터 [q]다.
-- 
-- Definition stack (il: list Z) (p: val) :=
--  EX q: val,
--   malloc_token Ews (Tstruct _stack noattr) p *
--   data_at Ews (Tstruct _stack noattr) q p *
--   listrep il q.
-- 
-- Arguments stack il p : simpl never.
-- (** **** Exercise: 1 star, standard (stack_properties) *)
-- **** 연습문제: 별 1개, 표준 (stack_properties)
-- 
-- Lemma stack_local_prop: forall il p, stack il p |--  !! (isptr p).
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve stack_local_prop : saturate_local.
-- 
-- Lemma stack_valid_pointer:
--   forall il p,
--    stack il p |-- valid_pointer p.
-- (* FILL IN HERE *) Admitted.
-- #[export] Hint Resolve stack_valid_pointer : valid_pointer.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Function specifications for the stack operations *)
-- ** 스택 연산의 함수 명세
-- 
-- Definition newstack_spec : ident * funspec :=
--  DECLARE _newstack
--  WITH gv: globals
--  PRE [ ]
--     PROP () PARAMS() GLOBALS(gv) SEP (mem_mgr gv)
--  POST [ tptr (Tstruct _stack noattr) ]
--     EX p: val, PROP ( ) RETURN (p) SEP (stack nil p; mem_mgr gv).
-- 
-- Definition push_spec : ident * funspec :=
--  DECLARE _push
--  WITH p: val, i: Z, il: list Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr), tint ]
--     PROP (Int.min_signed <= i <= Int.max_signed)
--     PARAMS (p; Vint (Int.repr i)) GLOBALS(gv)
--     SEP (stack il p; mem_mgr gv)
--  POST [ tvoid ]
--     PROP ( ) RETURN () SEP (stack (i::il) p; mem_mgr gv).
-- 
-- Definition pop_spec : ident * funspec :=
--  DECLARE _pop
--  WITH p: val, i: Z, il: list Z, gv: globals
--  PRE [ tptr (Tstruct _stack noattr) ]
--     PROP ()
--     PARAMS (p) GLOBALS(gv)
--     SEP (stack (i::il) p; mem_mgr gv)
--  POST [ tint ]
--     PROP ( ) RETURN (Vint (Int.repr i)) SEP (stack il p; mem_mgr gv).
-- 
-- (** Putting all the funspecs together: *)
-- 함수 명세를 모두 모으면 다음과 같다.
-- 
-- Definition Gprog : funspecs :=
--         ltac:(with_library prog [
--                    newstack_spec; push_spec; pop_spec
--  ]).
-- 
-- (* ================================================================= *)
-- (** ** Proofs of the function bodies *)
-- ** 함수 본문 증명
-- 
-- (** An _Abstract Data Type_ (ADT) is a type provided with a
--   _representation_ and a set of _operations_.  Clients of the ADT
--   never see the representation, they only call upon the operations.
--   Implementations of the operations do need to manipulate the
--   representation directly.
-- 추상 자료형(ADT)은 하나의 타입에 표현 방식과 연산 집합을 갖춘 것이다. 클라이언트는 그 표현을
-- 들여다보지 않고 연산만 호출한다. 연산의 구현은 표현을 직접 조작해야 한다.
-- 
--   In this case, [stack] is our ADT.  The operations are [newstack],
--   [push], and [pop].  Clients of these operations see only
--   [stack il p], where [il] is the list of values that the client
--   has pushed onto the stack, and [p] is the client's "handle",
--   the address of the representation of the stack.  The client does
--   not know whether the abstract list [il] is represented in C
--   data structures by a singly linked list, a doubly linked list,
--   an array, or some other data structure.  The client _never unfolds_
--   the Definition [stack].
-- 여기서 [stack]이 추상 자료형이고 연산은 [newstack], [push], [pop]이다. 클라이언트가 보는 것은
-- [stack il p]뿐이다. [il]은 클라이언트가 스택에 넣은 값들의 리스트이고 [p]는 클라이언트가
-- 사용하는 핸들, 즉 스택 표현의 주소다. C에서 추상 리스트 [il]을 단일 연결 리스트, 이중 연결
-- 리스트, 배열, 또는 다른 자료구조로 표현하는지는 알 필요가 없다. 클라이언트는 [stack]의
-- Definition을 결코 펼치지 않는다.
-- 
--   The operations [newstack, push, pop] are implemented in C,
--   and they directly manipulate (in this case) a singly linked list.
--   In proving the correctness of [newstack, push, pop], we need to
--   know the representation.  Therefore,
-- [newstack, push, pop] 연산은 C로 구현되어 있고, 이 경우 단일 연결 리스트를 직접 조작한다. 따라서
-- [newstack, push, pop]의 정확성을 증명하려면 내부 표현을 알아야 한다.
-- 
--   Hint:  At the beginning of [body_pop], of [body_push], and of
--   [body_newstack], the first thing you should do is
--   [unfold stack in *]. *)
-- 힌트: [body_pop], [body_push], [body_newstack]의 증명을 시작할 때 가장 먼저 [unfold stack in *]를
-- 실행하자.
-- 
-- (** **** Exercise: 2 stars, standard (body_pop) *)
-- **** 연습문제: 별 2개, 표준 (body_pop)
-- Lemma body_pop: semax_body Vprog Gprog f_pop pop_spec.
-- Proof.
-- start_function.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (body_push) *)
-- **** 연습문제: 별 2개, 표준 (body_push)
-- Lemma body_push: semax_body Vprog Gprog f_push push_spec.
-- Proof.
-- start_function.
-- forward_call (Tstruct _cons noattr, gv).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (body_newstack) *)
-- **** 연습문제: 별 2개, 표준 (body_newstack)
-- Lemma body_newstack: semax_body Vprog Gprog f_newstack newstack_spec.
-- Proof.
-- start_function.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 10:27 *)

namespace VC.Verif_stack

open VC.Verif_reverse (Heap Node listrep)

structure Stack where
  address : Nat
  top : Nat
  nodes : Heap Int

def stack (contents : List Int) (s : Stack) : Prop :=
  s.address ≠ 0 ∧ s.address ∉ s.nodes.map Node.address ∧ listrep contents s.top s.nodes

def newstack (addr : Nat) : Stack := ⟨addr, 0, []⟩

theorem newstack_spec (addr : Nat) (ha : addr ≠ 0) : stack [] (newstack addr) := by
  simp [stack, newstack, listrep, ha]

def push (s : Stack) (fresh : Nat) (v : Int) : Stack :=
  ⟨s.address, fresh, ⟨fresh, v, s.top⟩ :: s.nodes⟩

theorem push_spec (s : Stack) (il : List Int) (v : Int) (fresh : Nat)
    (h : stack il s) (hn : fresh ≠ 0) (hs : s.address ≠ fresh)
    (hf : fresh ∉ s.nodes.map Node.address) : stack (v :: il) (push s fresh v) := by
  rcases h with ⟨ha, hns, hr⟩
  exact ⟨ha, by simpa [push] using And.intro hs hns, hn, rfl, rfl, hf, hr⟩

def pop (s : Stack) : Option (Int × Stack) :=
  match s.nodes with
  | [] => none
  | n :: rest => some (n.value, ⟨s.address, n.next, rest⟩)

theorem pop_spec (x : Int) (xs : List Int) (s : Stack) (h : stack (x :: xs) s) :
    ∃ rest, pop s = some (x, rest) ∧ stack xs rest := by
  rcases s with ⟨a, t, ns⟩
  cases ns with
  | nil => exact False.elim h.2.2
  | cons n ns =>
    rcases h with ⟨ha, hns, _, _, hv, _, ht⟩
    refine ⟨⟨a, n.next, ns⟩, ?_, ha, ?_, ht⟩
    · simp [pop, hv]
    · intro hm
      exact hns (List.mem_cons_of_mem _ hm)

end VC.Verif_stack


namespace VC.Verif_stack

open VC.Verif_reverse (Heap Node listrep validPointer)

theorem listrep_local_prop (il : List Int) (p : Nat) (h : Heap Int) (hr : listrep il p h) :
    p = 0 ↔ il = [] := VC.Verif_reverse.listrep_local_facts il p h hr

theorem listrep_valid_pointer (il : List Int) (p : Nat) (h : Heap Int) (hr : listrep il p h) :
    validPointer p h := by sorry

theorem stack_local_prop (il : List Int) (s : Stack) (hs : stack il s) : s.address ≠ 0 := hs.1

theorem stack_valid_pointer (il : List Int) (s : Stack) (hs : stack il s) :
    s.address ≠ 0 ∧ s.address ∉ s.nodes.map Node.address := ⟨hs.1, hs.2.1⟩

end VC.Verif_stack

namespace VC.Verif_stack

open VC.Spec_stdlib

/-- 성공한 할당은 데이터 영역과 그 할당을 해제할 권한을 함께 돌려준다. -/
def malloc_spec_example {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H) :
    Contract H Nat where
  pre := fun h => 0 ≤ t.size ∧ t.size ≤ 2^32-1 ∧ t.legal ∧ t.aligned ∧ M.memMgr h
  post := fun p => sep m M.memMgr (typedAllocation M t p)

def free_spec_example {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H) (p : Nat) :
    Contract H Unit where
  pre := sep m M.memMgr (sep m (mallocToken M t p) (t.dataAt p))
  post := fun _ => M.memMgr

end VC.Verif_stack
