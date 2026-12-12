import SoftwareFoundation.«05_VC».ch12_Spec_triang
import SoftwareFoundation.«05_VC».ch14_VSU_stack

namespace VC.VSU_triang

/-
(** * VSU_triang: VSU verification of the Triang module *)

* VSU_triang: Triang 모듈의 VSU 검증

(** In this chapter we construct the VSU proving that [triang2.c]
  implements the specification from [Spec_triang]. *)

이 장에서는 [triang2.c]가 [Spec_triang]의 명세를 구현한다는 것을 증명하는 VSU를 구성한다.

(* ================================================================= *)
(** ** Imports *)

** 가져올 모듈

(**
  - We import the standard [floyd.proofauto] and [floyd.VSU].

- 표준 모듈 [floyd.proofauto]와 [floyd.VSU]를 가져온다.
  - This module calls upon functions from [stack2.c], so it needs to import [Spec_stack].

- 이 모듈은 [stack2.c]의 함수를 호출하므로 [Spec_stack]이 필요하다.
  - The module implements the [TriangASI], so it needs to import [Spec_triang], which defines that.

- [TriangASI]를 구현하는 모듈이므로 이를 정의하는 [Spec_triang]도 필요하다.
  - This module uses the [MallocFreeAPD], but not (directly) the [MallocFreeASI].  That is, it uses the [mem_mgr] predicate but doesn't call any of the malloc or free functions.  If we had defined the APD in a separate file from the ASI, we would need to import only one of those files.  As it is, we import [Spec_stdlib].

- 이 모듈은 [MallocFreeAPD]를 사용하지만 [MallocFreeASI]를 직접 사용하지는 않는다. [mem_mgr]
술어는 사용해도 malloc이나 free 함수는 호출하지 않기 때문이다. APD와 ASI를 다른 파일에
정의했다면 그중 APD 파일 하나만 가져오면 된다. 지금은 [Spec_stdlib]를 가져온다.
  - And we must import the C program, [triang2].

- C 프로그램 [triang2]도 가져와야 한다.
*)
Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.
Require Import VC.Spec_stdlib.
Require Import VC.Spec_stack.
Require Import VC.Spec_triang.
Require Import VC.triang2.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.

(* ================================================================= *)
(** ** Parameters for the VSU *)

** VSU의 매개변수

(** As usual, we make a Section to parameterize the VSU by the
 imported APDs. *)

앞에서와 같이 Section을 열어 가져온 APD들을 VSU의 매개변수로 선언한다.

Section Triang_VSU.
Variable M: MallocFreeAPD.
Variable STACK: StackAPD.

(** **** Exercise: 3 stars, standard (Triang_private)

**** 연습문제: 별 3개, 표준 (Triang_private)

    Write funspecs for the two private internal functions, and list them in
    [Triang_private].   Hint: copy and adapt from [Verif_triang],
    bringing in supporting definitions (such as [decreasing]) as needed.
    Refer to [Stack_private] in [VSU_stack] for an example.

비공개 내부 함수 두 개의 명세를 작성하고 [Triang_private]에 나열하자. [Verif_triang]에서 작성한
내용을 가져와 조정하되, [decreasing] 같은 보조 정의도 필요한 만큼 가져오면 된다. 예시는
[VSU_stack]의 [Stack_private]를 참고하자.
 *)

Definition push_increasing_spec : ident * funspec
 (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.

이 줄을 ":= _your_definition_ ."으로 바꾼다.

Definition pop_and_add_spec  : ident * funspec
 (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.

이 줄을 ":= _your_definition_ ."으로 바꾼다.


-/

/-- The mathematical stack contents after the push loop, with the top on the left. -/
-- push 루프가 끝난 뒤의 스택 내용을 수학적으로 나타낸다. 스택의 맨 위 원소가 왼쪽에 온다.
def pushIncreasing : Nat → List Nat → List Nat
  | 0, st => st
  | n + 1, st => (n + 1) :: pushIncreasing n st

def popAndAdd : Nat → List Nat → Option (Nat × List Nat)
  | 0, st => some (0, st)
  | _ + 1, [] => none
  | n + 1, i :: rest => do
    let (s, st) ← popAndAdd n rest
    pure (i + s, st)

def triangular : Nat → Nat
  | 0 => 0
  | n + 1 => (n + 1) + triangular n

/-
Definition Triang_private : funspecs := [
  (* FILL IN HERE *)
  ].

(** [] *)

Definition Triang_imports : funspecs := StackASI M STACK.
Definition Triang_internals : funspecs := Triang_private ++ (TriangASI M).
Definition Triang_Gprog : funspecs := Triang_imports ++ Triang_internals.
Definition Triang_Vprog : varspecs.  mk_varspecs prog. Defined.

(** **** Exercise: 2 stars, standard (body_push_increasing) *)

**** 연습문제: 별 2개, 표준 (body_push_increasing)

(** Prove the semax_body lemma for push_increasing.
   You'll want to copy definitions and lemmas from your solution
   to [Verif_triang]. *)

push_increasing에 대한 semax_body 보조정리를 증명하자. [Verif_triang]의 풀이에서 필요한 정의와
보조정리를 가져오면 된다.

Lemma body_push_increasing: semax_body Triang_Vprog Triang_Gprog
                         f_push_increasing push_increasing_spec.
(* FILL IN HERE *) Admitted.
(** [] *)

(** **** Exercise: 2 stars, standard (body_pop_and_add) *)

**** 연습문제: 별 2개, 표준 (body_pop_and_add)

(** Prove the semax_body lemma for pop_and_add.
   You'll want to copy definitions and lemmas from your solution
   to [Verif_triang]. *)

pop_and_add에 대한 semax_body 보조정리를 증명하자. [Verif_triang]의 풀이에서 필요한 정의와
보조정리를 가져오면 된다.

Lemma body_pop_and_add: semax_body Triang_Vprog Triang_Gprog f_pop_and_add pop_and_add_spec.
(* FILL IN HERE *) Admitted.

(** [] *)


-/

/-- Lean counterpart of the loop exercise on mathematical stack contents. -/
-- 스택 내용을 수학적으로 표현한 루프 연습문제를 Lean으로 옮긴 것이다.
theorem popAfterPush (n : Nat) (st : List Nat) :
    popAndAdd n (pushIncreasing n st) = some (triangular n, st) := by
  sorry

/-
(** **** Exercise: 3 stars, standard (body_triang)

**** 연습문제: 별 3개, 표준 (body_triang)

    Prove the correctness of the triang function.

triang 함수의 정확성을 증명하자.

   When you get near the end, you may come upon the proof goal,
   [ stackrep STACK nil st |-- emp ]

증명이 거의 끝날 무렵 [ stackrep STACK nil st |-- emp ]라는 목표를 만날 수 있다.

   This goal arises because the current assertion is,
    [ ... SEP(mem_mgr M gv;  stackrep STACK nil st)  ]
   but the postcondition of triang contains just,
   [ ... SEP(mem_mgr M gv) ].

이 목표는 현재 단언이 [ ... SEP(mem_mgr M gv; stackrep STACK nil st) ]인데 triang의 사후조건에는
[ ... SEP(mem_mgr M gv) ]만 있기 때문에 생긴다.

  This is a symptom of the fact that the specifications and abstractions
  don't actually fit together!   There are three possible ways to fix
  the problem:

이는 명세와 추상화가 제대로 맞물리지 않는다는 신호다. 해결 방법은 세 가지다.

  - Adjust the postcondition of [triang] to [...SEP(mem_mgr M gv; TT)],
     which means that [triang] is permitted to have a "space leak".
     That is, [triang] may allocate things that it does not free.

- [triang]의 사후조건을 [...SEP(mem_mgr M gv; TT)]로 바꾼다. 이렇게 하면 [triang]이 메모리를
할당한 뒤 해제하지 않고 반환하는 메모리 누수를 허용하게 된다.
  - Adjust the StackAPD with one more field in its Rocq record:
     [stackrep_nil: forall st, stackrep STACK [] st |-- emp].
     This specifies that, whatever is the low-level representation
     of a stack, the empty stack will always use no memory.
     Although that is true of our [stack2.c] implementation, one
     can easily imagine other implementations of stacks in which
     that is not true.  Therefore, this design choice limits the
     generality of the interface.

- StackAPD를 선언한 Rocq 레코드에 [stackrep_nil: forall st, stackrep STACK [] st |-- emp] 필드를
추가한다. 이 조건은 스택의 저수준 표현이 어떻든 빈 스택은 항상 메모리를 사용하지 않는다고
명시한다. 본문의 [stack2.c] 구현에서는 이 조건이 성립하지만, 다른 스택 구현에서는 성립하지 않을
수 있다. 따라서 이 설계를 택하면 인터페이스의 일반성이 줄어든다.
  - Adjust the Stack API with another function, [freestack],
     perhaps with precondition [SEP(mem_mgr M gv; stackrep STACK st)]
     and postcondition [SEP(mem_mgr M gv)].  Then call this at the
     end of the [triang] function.

- 스택 API에 [freestack] 함수를 추가한다. 예를 들어 사전조건을
[SEP(mem_mgr M gv; stackrep STACK st)], 사후조건을 [SEP(mem_mgr M gv)]로 둘 수 있다. 그런 다음
[triang]이 끝날 때 이 함수를 호출한다.

   Any one of these choices is a legitimate software-engineering
   design decision, but the point is that _some_ choice must be made,
   otherwise this collection of modules (stack, triang) can't be verified.

세 방법 모두 소프트웨어 설계로서 타당하다. 다만 하나는 선택해야 한다. 그러지 않으면 이
모듈들(stack, triang)을 함께 검증할 수 없다.

   As a work-around, you can finish the verification of body_triang
   by assuming this axiom: *)

임시 방편으로 아래 공리를 가정하면 body_triang 검증을 마칠 수 있다.

Axiom stackrep_nil: forall st, stackrep STACK [] st |-- emp.



Lemma body_triang: semax_body Triang_Vprog Triang_Gprog f_triang (triang_spec M).
(* FILL IN HERE *) Admitted.
(** [] *)


-/

def triang (n : Nat) : Option Nat :=
  (popAndAdd n (pushIncreasing n [])).map Prod.fst

theorem triangResult (n : Nat) : triang n = some (triangular n) := by
  simp [triang, popAfterPush]

/-
Definition TriangVSU: @VSU NullExtension.Espec nil Triang_imports
     ltac:(QPprog prog) (TriangASI M) emp.
Proof.
(** with the right definition of [body_push_increasing] etc. this will work: *)

[body_push_increasing] 등을 적절히 정의하면 다음 증명이 동작한다.
(* mkVSU prog Triang_internals.
 + solve_SF_internal body_push_increasing.
   solve_SF_internal body_push_increasing.
 + solve_SF_internal body_pop_and_add.
 + solve_SF_internal body_triang. *)
(* FILL IN HERE *) Admitted.

End Triang_VSU.

(* ================================================================= *)
(** ** Next Chapter: [VSU_stdlib] *)

** 다음 장: [VSU_stdlib]

(* 2026-08-24 10:27 *)

-/

open VC.Spec_stdlib VC.Spec_stack VC.VSU_stack

variable {H : Type} {m : Memory H}

def descending : Nat → List Int
  | 0 => []
  | n + 1 => Int.ofNat (n + 1) :: descending n

/-- Returning runs of the two loop bodies through the imported stack interface.
The pop loop carries the actual accumulator, so its signed-overflow guard is at the C addition. -/
-- 가져온 스택 인터페이스를 통해 두 루프가 정상적으로 반환하는 실행을 나타낸다. pop 루프가 실제
-- 누산기를 전달하므로 부호 있는 정수 오버플로도 C 코드의 덧셈 위치에서 검사한다.
def pushLoop (ops : StackCalls H) (p : Nat) : Nat → H → H → Prop
  | 0, h, h' => h' = h
  | n + 1, h, h' => ∃ mid, pushLoop ops p n h mid ∧
      (Int.ofNat (n + 1) < 2^31) ∧ ops.push p (Int.ofNat (n + 1)) mid () h'

def popLoop (ops : StackCalls H) (p : Nat) : Nat → Int → Returns H Int
  | 0, acc, h, r, h' => r = acc ∧ h' = h
  | n + 1, acc, h, r, h' => ∃ x mid, ops.pop p h x mid ∧
      (-(2^31 : Int) ≤ acc + x ∧ acc + x < 2^31) ∧ popLoop ops p n (acc + x) mid r h'

theorem pushLoopSpec (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p : Nat) (xs : List Int) (n : Nat)
    {h h' : H} (start : sep m (S.stackrep xs p) M.memMgr h)
    (steps : pushLoop ops p n h h') : sep m (S.stackrep (descending n ++ xs) p) M.memMgr h' := by
  induction n generalizing h' with
  | zero =>
    change h' = h at steps
    cases steps
    exact start
  | succ n ih =>
    obtain ⟨mid, prev, bound, call⟩ := steps
    exact api.push p (Int.ofNat (n + 1)) (descending n ++ xs) mid () h'
      ⟨Int.le_trans (by decide : -(2^31 : Int) ≤ 0) (Int.natCast_nonneg _), bound, ih prev⟩ call

theorem popLoopSpec (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (p : Nat) (take rest : List Int) (acc : Int)
    {h h' : H} {r : Int} (start : sep m (S.stackrep (take ++ rest) p) M.memMgr h)
    (steps : popLoop ops p take.length acc h r h') :
    r = acc + take.sum ∧ sep m (S.stackrep rest p) M.memMgr h' := by
  induction take generalizing acc h with
  | nil =>
    obtain ⟨value, finalHeap⟩ := steps
    subst h'
    exact ⟨by simpa using value, start⟩
  | cons x xs ih =>
    obtain ⟨v, mid, call, _, tail⟩ := steps
    obtain ⟨hv, hmid⟩ := api.pop p x (xs ++ rest) h v mid start call
    subst v
    obtain ⟨hr, hend⟩ := ih (acc + x) hmid tail
    exact ⟨by simpa [List.sum_cons, Int.add_assoc] using hr, hend⟩

/-- The workaround stated in VSU_triang is an explicit premise on the imported representation. -/
-- VSU_triang에서 제시한 우회 방법을 가져온 표현에 대한 명시적 전제로 둔다.
def EmptyStackDisposable (S : StackAPD m) : Prop := ∀ p, Entails (S.stackrep [] p) m.emp

def triangRun (ops : StackCalls H) (n : Nat) : Returns H Int :=
  fun h r h' => ∃ p fresh filled, ops.newstack h p fresh ∧ pushLoop ops p n fresh filled ∧
    popLoop ops p n 0 filled r h'

theorem bodyTriangReturns (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (api : Implements ops (stackASI M S)) (dispose : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h)
    (n : Nat) {h h' : H} {r : Int} (before : M.memMgr h) (run : triangRun ops n h r h') :
    r = (descending n).sum ∧ M.memMgr h' := by
  obtain ⟨p, fresh, filled, newstack, pushes, pops⟩ := run
  have initialHeap := api.newstack h p fresh before newstack
  have full := pushLoopSpec M S ops api p [] n initialHeap pushes
  have len : ∀ k, (descending k).length = k := by
    intro k
    induction k with
    | zero => rfl
    | succ k ih => simp [descending, ih]
  have pops' : popLoop ops p (descending n).length 0 filled r h' := by
    simpa [len] using pops
  obtain ⟨result, empty⟩ := popLoopSpec M S ops api p (descending n) [] 0 full pops'
  obtain ⟨a, b, hab, stackEmpty, mgr⟩ := empty
  have hb := empLeft a b h' hab (dispose p a stackEmpty)
  exact ⟨by simpa using result, hb ▸ mgr⟩

end VC.VSU_triang
