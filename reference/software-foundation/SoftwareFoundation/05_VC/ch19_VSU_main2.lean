import SoftwareFoundation.«05_VC».ch17_VSU_main
import SoftwareFoundation.«05_VC».ch18_VSU_stdlib2

namespace VC.VSU_main2

/-
(** * VSU_main2: linking with stdlib2 instead of with stdlib *)

* VSU_main2: stdlib 대신 stdlib2와 링크하기

(**  In this chapter we link the stack/triang program with
  stdlib2 (our internal implementation of malloc/free/exit) instead
 of with stdlib (which axiomatizes malloc/free/exit as external functions).

이번 장에서는 stack/triang 프로그램을 stdlib2와 링크한다. stdlib가 malloc/free/exit를 외부
함수로 공리화했다면, stdlib2는 이들을 프로그램 내부에서 구현한다.

  Both programs use the exact same main.c program:

두 프로그램이 사용하는 main.c는 완전히 같다.

#include <stddef.h>
#include "stdlib.h"
#include "stack2.h"
#include "triang2.h"

int main(void) {
  return triang(10);
}

and the only difference would be in the Makefile, the Unix [ld] or [cc] command
would link the programs together with stdlib2.o instead of stdlib.o.

차이는 Makefile뿐이다. 유닉스의 [ld]나 [cc] 명령이 stdlib.o 대신 stdlib2.o를 함께 링크한다.

The Rocq code in this chapter is practically the same as in [VSU_main],
since the client program (main.c) should be oblivious of private data
representations (etc.) of the stdlib module. The only difference is that
in some places it says [stdlib2] instead of [stdlib].

main.c는 클라이언트이므로 stdlib 모듈의 비공개 데이터 표현 등 내부 사항을 알 필요가 없다. 그래서
이 장의 Rocq 코드는 [VSU_main]과 거의 같다. 몇 곳의 [stdlib]가 [stdlib2]로 바뀔 뿐이다.

In addition, we illustrate a new concept, restrictExports, a more general
mechanism than privatizeExports. *)

아울러 privatizeExports보다 일반적인 기능인 restrictExports를 소개한다.

(* ################################################################# *)
(** * The VSU for main *)

* main의 VSU

(** This VSU has the standard preamble: *)

이 VSU도 표준 도입부로 시작한다.

Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.
Require Import VC.main2.
Require VC.stdlib2 VC.stack2 VC.triang2.
Require VC.Spec_stdlib VC.Spec_stack VC.Spec_triang.

Require VC.VSU_stdlib2 VC.VSU_stack VC.VSU_triang.
#[export] Instance Compspecs: compspecs. make_compspecs VC.main2.prog. Defined.

Definition M : Spec_stdlib.MallocFreeAPD := VSU_stdlib2.M.
Definition STACK : Spec_stack.StackAPD := VSU_stack.STACK M.

Time Definition stacktriangVSU1 := ltac:(linkVSUs
         (VSU_stack.StackVSU M) (VSU_triang.TriangVSU M STACK)).
   (* 1.98 seconds to 6  seconds  *)

1.98초에서 6초

(* ================================================================= *)
(** ** An alternate way to adjust the Exports of a VSU *)

** VSU의 Exports를 조정하는 또 다른 방법

(** Recall that in [VSU_main] we needed to restrict the Exports list
   of [stacktriangVSU1], to obtain [stacktriangVSU].  We did this using
   [privatizeExports].  But sometimes one _also_ wants to restrict the
   Exports list in a different way: weaken some of the funspecs using
   funspec_sub, to provide more abstraction (give the client less information).

[VSU_main]에서는 [privatizeExports]로 [stacktriangVSU1]의 Exports 목록을 제한해 [stacktriangVSU]를
만들었다. 함수 명세 일부를 funspec_sub로 약화하는 방식으로도 Exports를 제한할 수 있다. 이렇게
하면 클라이언트에 제공하는 정보를 줄여 추상화 수준을 높일 수 있다.

    In this stack+triang+main program, we have no need to do that, but
    we illustrate the process. *)

stack+triang+main 프로그램에 꼭 필요한 작업은 아니지만 그 과정을 살펴보자.

Check restrictExports. (* :  VSU E Imports p Exports GP -> funspecs -> Type *)

Check prove_restrictExports. (*
 : forall (v: VSU ?E ?Imports ?p ?Exports ?GP )
          (Exports': funspecs),
       list_norepet (map fst Exports') ->
       Forall (funspec_sub_in ?Exports) Exports' ->
       restrictExports v Exports'  *)

(** Given a VSU v,  [restrictExports v Exports'] is the type of a new VSU
   whose Exports list has been replaced by Exports'.

VSU v가 주어졌을 때 [restrictExports v Exports']는 Exports 목록을 Exports'로 바꾼 새 VSU의
타입이다.

  The lemma [prove_restrictExports] says,

[prove_restrictExports] 보조정리의 내용은 다음과 같다.
  - if Exports' does not have any repeated identifiers, and

- Exports'에 중복 식별자가 없고,
  - if for every (id,fspec') in Exports', there is an (id,fspec) in Exports
       such that funspec_sub (fspec,fspec'),

- Exports'의 모든 (id,fspec')에 대해 Exports에서 같은 식별자를 가진 (id,fspec)를 찾을 수 있으며
funspec_sub (fspec,fspec')가 성립하면,
  - then there is a new VSU whose exports is Exports'.

- Exports가 Exports'인 새로운 VSU가 존재한다.

  We will now use this to build [stacktriangVSU].  *)

이제 이 결과로 [stacktriangVSU]를 구성하자.

Eval simpl in VSU_Exports stacktriangVSU1.  (* newstack, push, pop, triang *)

Lemma stacktriangVSU:
   restrictExports stacktriangVSU1
   (Spec_triang.TriangASI M).
Proof.
prove_restrictExports.
(** At this point, we must prove [funspec_sub] for every (id,fspec') in
  the TriangASI.  There is just one, namely  [triang_spec].  So just
  one bulleted subgoal.  And because (in this use of restrictExports)
  we did not change the funspec between Exports and Exports',
  we can use [funspec_sub_refl] to prove it. *)

여기서는 TriangASI의 각 (id,fspec')에 대해 [funspec_sub]를 증명해야 한다. 들어 있는 명세는
[triang_spec] 하나이므로 하위 목표도 하나뿐이다. 또 이번 restrictExports에서는 Exports에서
Exports'로 바꿀 때 함수 명세 자체는 바꾸지 않았으므로 [funspec_sub_refl]을 적용하면 된다.
- apply funspec_sub_refl.
Qed.


-/

open VC.Spec_stdlib VC.VSU_stdlib

theorem restrictExport {H R : Type} (exec : H → R → H → Prop)
    (provided requested : Contract H R) (implementation : Satisfies exec provided)
    (weaker : Refines provided requested) : Satisfies exec requested := by
  intro before r after hpre step
  exact weaker.2 r after (implementation before r after (weaker.1 before hpre) step)

/-
Eval hnf in VSU_Exports stacktriangVSU.  (* newstack, push, pop, triang *)

(** For more significant uses of funspec_sub to adapt and abstract VSUs, see:
   "Verified Software Units", by Lennart Beringer, ESOP'21. *)

funspec_sub로 VSU를 조정하고 추상화하는 더 본격적인 예는 Lennart Beringer의 ESOP'21 논문
“Verified Software Units”를 참고하자.

(* ================================================================= *)
(** ** End of digression about restrictExports *)

** restrictExports에 대한 보충 설명 끝

Time Definition coreVSU :=
   privatizeExports
   ltac:(linkVSUs stacktriangVSU VSU_stdlib2.MallocFreeVSU)
  [stdlib._malloc; stdlib._free; stdlib._exit] .

Time Definition whole_prog := ltac:(QPlink_progs (QPprog prog) (VSU_prog coreVSU)).
(** The funspec for [main] is just as it was in [VSU_main]. *)

[main]의 함수 명세는 [VSU_main]에서와 같다.

Definition main_spec :=
 DECLARE _main
 WITH gv: globals
 PRE [ ] main_pre whole_prog tt gv
 POST[ tint ]
    PROP()
    RETURN (Vint (Int.repr 55))
    SEP(TT).

Definition Vprog: varspecs := QPvarspecs whole_prog.

Definition Main_imports: funspecs := Spec_triang.TriangASI M.
Definition Main_Gprog : funspecs := Main_imports ++ [main_spec].

-/

/-- A cell owned by the stack carries its pool index and the integer stored there. -/
-- 스택이 소유한 각 셀에는 풀 안에서의 인덱스와 그곳에 저장된 정수가 들어 있다.
abbrev OwnedStack := List (Nat × Nat)

def pushIncreasing (wordBytes : Nat) : Nat → VC.VSU_stdlib2.Pool →
    Option (OwnedStack × VC.VSU_stdlib2.Pool)
  | 0, pool => some ([], pool)
  | n + 1, pool => do
    let (cells, pool) ← pushIncreasing wordBytes n pool
    let (p, pool) := VC.VSU_stdlib2.malloc wordBytes (2 * wordBytes) pool
    let idx ← p
    pure ((idx, n + 1) :: cells, pool)

def popAndAdd (cells : OwnedStack) (pool : VC.VSU_stdlib2.Pool) :
    Nat × VC.VSU_stdlib2.Pool :=
  match cells with
  | [] => (0, pool)
  | (idx, x) :: rest =>
    let (total, pool) := popAndAdd rest (VC.VSU_stdlib2.free (some idx) pool)
    (x + total, pool)

/-- The header remains allocated when triang returns, as in triang2.c. -/
-- triang2.c에서처럼 triang이 반환한 뒤에도 헤더는 할당된 상태로 남는다.
def main (wordBytes : Nat) : Option (Nat × VC.VSU_stdlib2.Pool) := do
  let (header, pool) := VC.VSU_stdlib2.malloc wordBytes wordBytes VC.VSU_stdlib2.initial
  let _ ← header
  let (stack, pool) ← pushIncreasing wordBytes 10 pool
  pure (popAndAdd stack pool)

/-- Exercise body_main for the concrete pool on the two pointer widths in the chapter. -/
-- 연습문제 body_main. 이 장에서 다룬 두 포인터 크기에 대해 구체적인 풀 구현을 사용하는 main의
-- 동작을 증명하자.
theorem bodyMain (wordBytes : Nat) (abi : wordBytes = 4 ∨ wordBytes = 8) :
    (main wordBytes).map Prod.fst = some 55 := by
  sorry

/-
Lemma body_main: semax_body Vprog Main_Gprog f_main main_spec.
(** Identical to the proof of [body_main] in [VSU_main]. *)

[VSU_main]의 [body_main] 증명과 같다.
(* FILL IN HERE *) Admitted.

Definition MainComp:  MainCompType nil ltac:(QPprog prog) coreVSU whole_prog (snd main_spec) emp.
Proof.
mkComponent prog.
solve_SF_internal body_main.
Qed.

Lemma WholeComp: WholeCompType coreVSU MainComp.
Proof. proveWholeComponent. Qed.

Lemma WholeProgSafe: WholeProgSafeType WholeComp tt.
Proof. proveWholeProgSafe. Qed.

Eval red in WholeProgSafeType WholeComp tt.

(* 2026-08-24 10:27 *)

-/

/-- The client proof for the pool implementation starts at its private C global initializer. -/
-- 풀 구현의 클라이언트 증명은 C 모듈 내부의 전역 변수 초기화 상태에서 시작한다.
theorem poolMainReturns {H : Type} {m : Memory H} (fields : VC.VSU_stdlib2.PoolLayout H)
    (laws : VC.VSU_stdlib2.PoolLayoutLaws m fields) (S : VC.Spec_stack.StackAPD m)
    (ops : VC.VSU_stack.StackCalls H)
    (api : VC.VSU_stack.Implements ops (VC.Spec_stack.stackASI (VC.VSU_stdlib2.mallocFreeAPD fields laws) S))
    (empty : VC.VSU_triang.EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h)
    {h h' : H} {r : Int} (initial : VC.VSU_stdlib2.globalInitializer (m := m) fields h)
    (steps : VC.VSU_main.linkedMain ops h r h') : r = 55 :=
  VC.VSU_main.linkedMainCorrect (VC.VSU_stdlib2.mallocFreeAPD fields laws) S ops api empty empLeft
    h r h' (VC.VSU_stdlib2.initializeGlobals fields h initial) steps

namespace PoolProgram

/-- A pool index is an address within the C pool. The optional pointer in a header or
next field distinguishes the first cell (index zero) from a null C pointer. -/
-- 풀 인덱스는 C의 풀 안에 있는 주소다. 헤더나 next 필드의 포인터를 선택적 값으로 표현해 인덱스 0인
-- 첫 번째 셀과 C의 널 포인터를 구별한다.
inductive Cell where
  | header (top : Option Nat)
  | node (value : Int) (next : Option Nat)
  deriving DecidableEq, Repr

structure State where
  pool : VC.VSU_stdlib2.Pool
  cells : Nat → Option Cell

def initial : State := ⟨VC.VSU_stdlib2.initial, fun _ => none⟩

inductive Stop where
  | exit (code : Int)
  | invalidAccess
  | signedOverflow
  deriving DecidableEq, Repr

def store (s : State) (p : Nat) (c : Option Cell) : State :=
  { s with cells := fun q => if q = p then c else s.cells q }

def allocate (wordBytes words : Nat) (s : State) (c : Cell) : Except Stop (Nat × State) :=
  let (addr, pool) := VC.VSU_stdlib2.malloc wordBytes (words * wordBytes) s.pool
  match addr with
  | none => .error (.exit 1)
  | some p => .ok (p, store { s with pool := pool } p (some c))

def push (wordBytes p : Nat) (value : Int) (s : State) : Except Stop State := do
  let some (.header prev) := s.cells p | throw .invalidAccess
  let (node, s) ← allocate wordBytes 2 s (.node value prev)
  return store s p (some (.header (some node)))

def pop (p : Nat) (s : State) : Except Stop (Int × State) := do
  let some (.header (some q)) := s.cells p | throw .invalidAccess
  let some (.node x next) := s.cells q | throw .invalidAccess
  let s := store s p (some (.header next))
  let s := store s q none
  return (x, { s with pool := VC.VSU_stdlib2.free (some q) s.pool })

def pushIncreasing (wordBytes p : Nat) : Nat → State → Except Stop State
  | 0, s => .ok s
  | n + 1, s => do
    let s ← pushIncreasing wordBytes p n s
    if Int.ofNat (n + 1) ≥ 2^31 then throw .signedOverflow
    push wordBytes p (Int.ofNat (n + 1)) s

def popAndAdd (p : Nat) : Nat → Int → State → Except Stop (Int × State)
  | 0, acc, s => .ok (acc, s)
  | n + 1, acc, s => do
    let (x, s) ← pop p s
    let next := acc + x
    if next < -(2^31 : Int) ∨ 2^31 ≤ next then throw .signedOverflow
    popAndAdd p n next s

def main (wordBytes : Nat) : Except Stop (Int × State) := do
  let (p, s) ← allocate wordBytes 1 initial (.header none)
  let s ← pushIncreasing wordBytes p 10 s
  popAndAdd p 10 0 s

/-- Observe the return register and allocator globals after main returns. -/
-- main이 반환한 뒤의 반환 레지스터와 할당기의 전역 변수 값을 관찰한다.
def observe (wordBytes : Nat) : Except Stop (Int × Nat × List Nat × Option Cell) := do
  let (r, s) ← main wordBytes
  return (r, s.pool.next, s.pool.freeCells, s.cells 0)

set_option maxRecDepth 8192 in
/-- Both word sizes return normally. The ten nodes have been freed and the header remains allocated. -/
-- 두 워드 크기에서 모두 정상적으로 반환한다. 노드 열 개는 모두 해제되고 헤더는 할당된 상태로
-- 남는다.
theorem mainReturns (wordBytes : Nat) (abi : wordBytes = 4 ∨ wordBytes = 8) :
    observe wordBytes = .ok (55, 11, [1,2,3,4,5,6,7,8,9,10], some (.header none)) := by
  rcases abi with rfl | rfl <;> rfl

end PoolProgram

end VC.VSU_main2
