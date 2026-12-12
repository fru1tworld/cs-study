import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

namespace VC.Spec_triang

/-
(** * Spec_triang: VSU specification of the Triang module *)

* Spec_triang: Triang 모듈의 VSU 명세

(** We will now write the ASI (abstract specification interface) of
  the [triang2] module. *)

이제 [triang2] 모듈의 추상 명세 인터페이스(ASI)를 작성한다.

(* ----------------------------------------------------------------- *)
(** *** triang2.h

#include <stddef.h>
int triang (int n);

This header file suggests that the [triang] module exports just one function,
that computes the triangular number of its input, that is, 1+2+...+n.

이 헤더를 보면 [triang] 모듈이 함수 하나만 공개한다는 것을 알 수 있다. 이 함수는 입력 n의
삼각수, 즉 1+2+...+n을 계산한다.
*)

(* ----------------------------------------------------------------- *)
(** *** triang2.c

#include <stddef.h>
#include "stdlib.h"
#include "stack2.h"
#include "triang2.h"

void push_increasing (struct stack *st, int n) {
  int i=0;
  while (i<n) { i++; push(st,i); }
}

int pop_and_add (struct stack *st, int n) {
  int i=0;
  int t, s=0;
  while (i<n) { t=pop(st); s += t; i++; }
  return s;
}

int triang(int n) {
  struct stack *st;
  int i,t,s;
  st = newstack();
  push_increasing(st, n);
  s = pop_and_add(st, n);
  return s;
}

In the file [triang2.c], the functions [push_increasing] and [pop_and_add]
are identical to the ones in [Verif_stack].  These are _internal_
functions to the module, not exported.  In a typical C program, you
might make these functions _static_ to restrict visibility, but we won't
do that here, for two reasons:

[triang2.c]의 [push_increasing]과 [pop_and_add]는 [Verif_stack]에서 본 함수와 같다. 두 함수는
모듈 내부에서만 사용하고 외부에는 공개하지 않는다. 일반적인 C 프로그램에서는 가시성을 제한하려고
이 함수들을 static으로 선언할 수 있지만, 여기서는 다음 두 가지 이유로 그렇게 하지 않는다.
 - We will use VSU's specification facilities to enforce locality in the proof;

- 증명에서는 VSU의 명세 기능으로 함수 사용 범위를 제한한다.
 - One might build the [triang] module from more than one .c file, with
    the different .c files referencing "internal" functions from each other.
    In this case, _static_ won't work in C, but our VSU can still specify
    the module structure.

- [triang] 모듈을 여러 .c 파일에 나누어 구현하면 모듈 내부 함수를 파일 사이에서 참조해야 할 수도
있다. C의 static은 이 경우에 맞지 않지만, VSU에서는 여전히 이런 모듈 구조를 명세할 수 있다.
*)

(* ################################################################# *)
(** * Let's verify! *)

* 검증해 보자!

Require Import VST.floyd.proofauto.
Require Import VC.triang2.
Require Import VC.Spec_stdlib.
Require Import VC.Spec_stack.

(* ================================================================= *)
(** ** Abstract Predicate Declaration (APD) *)

** 추상 술어 선언(APD)

(** This module does not use any abstract data types in its
  external interface.  The only type used in [int triang (int n)] is
  the [int] type.  So this module does not need any APDs at all.

이 모듈의 외부 인터페이스에는 추상 자료형이 없다. [int triang (int n)]이 사용하는 타입은 [int]뿐이다.
따라서 이 모듈 자체를 위해 APD를 선언할 필요는 없다.

  Conversely, a module whose API uses more than one abstract
  data type might have more than one APD.  There is no 1-1
  matching between APDs and ASIs. *)

반대로 API에서 여러 추상 자료형을 사용하면 APD도 여러 개일 수 있다. APD와 ASI가 일대일로
대응하는 것은 아니다.

(* ================================================================= *)
(** ** Abstract Specification Interface (ASI) *)

** 추상 명세 인터페이스(ASI)

(** As usual, we make a Section to introduce the APD parameters *)

앞에서처럼 Section을 열어 APD 매개변수를 도입한다.

Section TriangASI.

(** We need to mention the MallocFreeAPD because the [triang]
  function uses [mem_mgr] in its pre and postconditions. *)

[triang] 함수는 사전조건과 사후조건에서 [mem_mgr]를 사용하므로 MallocFreeAPD를 명시해야 한다.
Variable M: MallocFreeAPD.

(** Although the _implementation_ of this module uses the StackAPD,
  that use is purely internal, and does not need to be mentioned
  in the external interface specification. *)

이 모듈의 구현은 StackAPD를 사용하지만, 그 사용은 모듈 내부에 한정된다. 따라서 외부 인터페이스
명세에는 적을 필요가 없다.

(** **** Exercise: 2 stars, standard (triang_spec)

**** 연습문제: 별 2개, 표준 (triang_spec)

    Adjust this funspec until it properly specifies the triang function.
   Suggestion: the PROP clause of the precondition could very reasonably
   limit the size of the input to approximately the square root of the
   maxium integer, so that the triangular number does not overflow. *)

triang 함수의 동작을 올바르게 명세하도록 함수 명세를 수정해 보자. 삼각수 계산에서 오버플로가
발생하지 않도록 사전조건의 PROP 절에서 입력의 상한을 표현 가능한 최댓값의 제곱근 정도로 제한하는
방법이 있다.
Definition triang_spec : ident * funspec :=
 DECLARE _triang
 WITH gv: globals (*... more WITH variables... *)

... WITH 변수를 더 추가한다 ...
(* FILL IN HERE *)
 PRE [
(* FILL IN HERE *)
       ]
    PROP (
(* FILL IN HERE *)
     )
    PARAMS(
(* FILL IN HERE *)
     )
    GLOBALS(gv)
    SEP (mem_mgr M gv)
 POST [ tint ]
    (* Suggestion: this postcondition does not need an EX, but you
       may add one if you wish to. *)

이 사후조건에는 EX가 필요 없지만 원한다면 추가해도 된다.
    PROP (
(* FILL IN HERE *)
    )
    RETURN (
(* FILL IN HERE *)
    )
    SEP (mem_mgr M gv).


-/

open VC.Spec_stdlib

/-- Exercise triang_spec. State the machine-integer bound and the triangular-number postcondition. -/
-- 연습문제 triang_spec. 기계 정수의 표현 범위를 고려해 입력의 상한을 정하고, 반환값이 삼각수라는
-- 사후조건을 작성하자.
def triangSpec {H : Type} {m : Memory H} (M : MallocFreeAPD m) (n : Int) :
    Contract H Int := by
  sorry

/-
(** If you don't get this quite right, you will notice it either when
  you prove [VSU_triang] (verification of [triang.c]) or when
  you prove [VSU_main] (verification of the client).  In that case,
  just come back here and adjust the funspec. *)

명세에 문제가 있으면 [VSU_triang]에서 [triang.c]를 검증하거나 [VSU_main]에서 클라이언트를 검증할
때 드러난다. 그때 이곳으로 돌아와 함수 명세를 조정하면 된다.

(** [] *)

(** Because the functions [push_increasing] and [pop_and_add] are not
  exported from the module -- they are used only internally by [triang],
  their funspecs need not be mentioned here. *)

[push_increasing]과 [pop_and_add]는 [triang] 내부에서만 사용하고 모듈 밖으로 공개하지 않는다.
따라서 두 함수의 명세는 여기 적을 필요가 없다.

(* ----------------------------------------------------------------- *)
(** *** Completing the Triang ASI *)

*** Triang ASI 완성하기

(** Now the "Triang Abstract Specification Interface" is just a list of the
   exported funspecs *)

이제 Triang의 추상 명세 인터페이스는 외부에 공개하는 함수 명세의 목록이다.

Definition TriangASI : funspecs := [  triang_spec ].

End TriangASI.

(** And remember that StackASI is parameterized by the Variables of the Section: *)

StackASI가 Section에서 선언한 Variables를 매개변수로 받는다는 점도 기억하자.
Check TriangASI.  (*   : MallocFreeAPD -> funspecs *)

(* ================================================================= *)
(** ** Next Chapter: [Spec_stdlib] *)

** 다음 장: [Spec_stdlib]

(* 2026-08-24 10:27 *)

-/

structure TriangASI (H : Type) where
  triang : Int → Contract H Int

def triangASI {H : Type} {m : Memory H} (M : MallocFreeAPD m) : TriangASI H :=
  ⟨triangSpec M⟩

end VC.Spec_triang
