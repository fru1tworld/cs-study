
namespace VC.VSU_intro

/-
(** * VSU_intro: Introduction to Verified Software Units *)

* VSU_intro: 검증된 소프트웨어 단위(Verified Software Units) 소개

(* ################################################################# *)
(** * Looking back: single-module programs *)

* 돌아보기: 모듈 하나로 된 프로그램

(** You've now seen how to verify programs that use many of C's data
  structures (arrays, pointers, structs, integers) and control
  structures (functions, if-then-else, loops), and abstraction
  structures (data abstraction, module interfaces).  The capstone exercise
  (hash tables) demonstrated all of these at once, in addition to a
  key concept: layering the proof using a functional model,
  so that proofs about the properties of the functional model ([Hashfun])
  cleanly separate from the implementation proof ([Verif_hash]) showing
  that the C program refines the functional model. *)

지금까지 C의 자료구조(배열, 포인터, 구조체, 정수), 제어 구조(함수, 조건문, 반복문), 추상화
수단(데이터 추상화, 모듈 인터페이스)을 사용하는 프로그램을 검증했다. 마지막 해시 테이블
연습문제에서는 이 기법들을 함께 사용하면서 함수형 모델로 증명을 나누는 방법도 살펴봤다. 함수형
모델 자체의 성질은 [Hashfun]에서 증명하고, C 프로그램이 그 모델을 정제한다는 구현 증명은
[Verif_hash]에서 별도로 다뤘다.

(* ################################################################# *)
(** * Next: modular verification of modular programs *)

* 다음 주제: 모듈 단위로 프로그램 검증하기

(** VST's facility for verifying modular programs is called "Verified
   Software Units,"  designed and implemented by Lennart Beringer.

VST에서 모듈형 프로그램을 검증하는 기능의 이름은 Verified Software Units(VSU)다. Lennart
Beringer가 설계하고 구현했다.

   A program module in C

C 프로그램의 모듈에는 다음과 같은 특징이 있다.
  - is implemented in one or more .c files;

- 하나 이상의 .c 파일에 걸쳐 구현한다.
  - exports some set of functions (an API) described in a .h file

- .h 파일에 선언한 함수들을 API로 공개한다.
  - (perhaps) has some private functions that are not exported

- 모듈 밖에 공개하지 않는 함수가 있을 수 있다.
  - imports from other modules, various sets of functions described in .h files

- 다른 모듈의 .h 파일에 선언된 함수들을 가져와 사용한다.
  - (perhaps) manipulates data structures whose representations should be kept private from client modules

- 클라이언트 모듈에 내부 표현을 공개하지 않아야 하는 자료구조를 다룰 수 있다.
  - (perhaps) has global variables of its own that (perhaps) other modules should not directly manipulate

- 자체 전역 변수를 둘 수 있으며, 다른 모듈에서 그 변수를 직접 조작하지 못하게 해야 할 수도 있다.

  Although the C programming language has the notion of [static] functions
  and variables that are "global" only within a .c file, and not exported from
  that .c file, we will not rely on this feature;

C에는 하나의 .c 파일 안에서만 전역으로 쓰이고 다른 파일에 공개되지 않는 [static] 함수와 변수가
있다. 여기서는 이 기능에 의존하지 않는다.
  - in part because a single "module" may be implemented in more than one .c file, to which the [static] keyword does not generalize;

- 하나의 모듈을 여러 .c 파일로 구현할 수 있는데, [static]은 그런 범위까지 일반화되지 않는다.
  - in part because we will use Verifiable C's  "VSU" facility to enforce this kind of locality.

- Verifiable C의 VSU 기능으로 모듈 내부에서만 사용할 수 있는 범위를 지정할 것이기 때문이다.

  Therefore the private functions and private variables of a module will
  be [extern] in the C sense.

따라서 모듈의 비공개 함수와 변수도 C의 관점에서는 [extern]이다.

  The C programs you have already seen in previous chapters -- stack, strlib, hash --
  are already written as program modules in this sense.  But the VST
  verifications in [Verif_stack], [Verif_hash], don't enforce
  data abstraction, and don't show you how to link the modules together.
  That is a job for VSU - Verified Software Units -- and the next chapters
  show how to verify those same .c programs in the VSU style.

앞 장에서 본 C 프로그램 stack, strlib, hash는 이미 이런 의미의 모듈로 작성되어 있다. 다만
[Verif_stack]과 [Verif_hash]의 VST 검증에서는 데이터 추상화를 강제하거나 모듈을 서로 링크하는
방법까지 다루지 않았다. 이것이 검증된 소프트웨어 단위(VSU)의 역할이다. 다음 장들에서는 같은 .c
프로그램을 VSU 방식으로 검증한다.

   VSU verification of a module (for example, "Stack") usually comprises these separate files:

모듈 하나(예를 들어 Stack)를 VSU로 검증할 때는 보통 다음 파일로 나누어 작업한다.
   - [Model_stack.v],  the functional model, just in the sense that [hash.v] is the
       functional model for our hash table.  But the functional model for stacks
       is so simple -- just Rocq lists -- that we will merge that into Spec_stack.v.

- [Model_stack.v]는 함수형 모델을 담는다. 해시 테이블에서 [hash.v]가 맡은 역할과 같다. 스택의
함수형 모델은 Rocq 리스트만으로 충분하므로 여기서는 Spec_stack.v에 함께 둔다.
   - [Spec_stack.v], the API specification of the stack module.  This is the one that
       clients import; it contains (for example) funspecs and the names of
       abstract data types (ADTs).  The important thing is that it contains
       nothing about the _implementation_ of the function bodies, or
       the representations of ADTs, or any mention of internal functions
       that are not meant to be exported through the API.

- [Spec_stack.v]는 스택 모듈의 API 명세로, 클라이언트가 가져다 쓰는 파일이다. 함수 명세와 추상
자료형(ADT)의 이름 등이 들어간다. 함수 본문의 구현, ADT의 내부 표현, API로 공개할 의도가 없는
내부 함수는 이 파일에 드러내지 않는 것이 중요하다.
   - [VSU_stack.v] is the proof that the implementation of the stack module,
        [stack.c], correctly implements the API spec in [Spec_stack.v].

- [VSU_stack.v]는 스택 모듈의 구현 [stack.c]가 [Spec_stack.v]의 API 명세를 만족함을 증명한다.
*)

(* ################################################################# *)
(** * A Stack/Triang program to verify *)

* 검증할 Stack/Triang 프로그램

(** As an exercise in VSU verification, we will use the [stack.c] program
  that was introduced in [Verif_stack] and [Verif_triang].
  But first we'll break it up into modules: *)

VSU 검증을 연습하기 위해 [Verif_stack]과 [Verif_triang]에서 소개한 [stack.c]를 사용한다. 먼저
프로그램을 다음과 같이 모듈로 나누자.
(* ----------------------------------------------------------------- *)
(** *** stdlib.h

  #include <stddef.h>
  extern void * malloc (size_t n);
  extern void free (void *p);
  extern void exit(int n);
*)
(* ----------------------------------------------------------------- *)
(** *** stack2.h

  struct stack;
  struct stack *newstack(void);
  void push (struct stack *p, int i);
  int pop (struct stack *p);
*)
(* ----------------------------------------------------------------- *)
(** *** triang2.h

  int triang (int n);
*)
(* ----------------------------------------------------------------- *)
(** *** main2.c

  #include "triang2.h"
  int main(void) { return triang(10); }
*)

(** With, of course, stack2.c and triang2.c that implement
 modules corresponding to stack2.h and triang2.h. *)

물론 stack2.h와 triang2.h에 대응하는 모듈 구현인 stack2.c와 triang2.c도 있다.

(* ================================================================= *)
(** ** Let's verify!

** 검증해 보자!

    And with that preamble, you can move on to the next chapter,
   [Spec_stack].

준비가 끝났으니 다음 장인 [Spec_stack]으로 넘어가자.
*)

(* ================================================================= *)
(** ** Warning *)

** 주의

(** VSU is still a new feature, and some of the VSU tactics don't give
   very good error diagnostics when something goes wrong.

VSU는 아직 새로운 기능이라서 일부 VSU 전술은 문제가 생겨도 원인을 파악하기 좋은 오류 메시지를
주지 않는다.
*)

(* ================================================================= *)
(** ** Next Chapter: [Spec_stack] *)

** 다음 장: [Spec_stack]

(* 2026-08-24 10:27 *)

-/

/- 이 절에서 사용하는 헤더별 C 함수 시그니처. 구조체의 필드는 클라이언트에 공개하지 않는다. -/
inductive Function where
  | malloc | free | exit | placeholder | surelyMalloc | newstack | push | pop
  | pushIncreasing | popAndAdd | triang | main
  deriving DecidableEq, Repr

inductive CType where
  | void | cint | sizeT | voidPtr | stackPtr
  deriving DecidableEq, Repr

def signature : Function → List CType × CType
  | .malloc | .surelyMalloc => ([.sizeT], .voidPtr)
  | .free => ([.voidPtr], .void)
  | .exit => ([.cint], .void)
  | .placeholder => ([], .cint)
  | .newstack => ([], .stackPtr)
  | .push | .pushIncreasing => ([.stackPtr, .cint], .void)
  | .pop => ([.stackPtr], .cint)
  | .popAndAdd => ([.stackPtr, .cint], .cint)
  | .triang => ([.cint], .cint)
  | .main => ([], .cint)

/-- Translation-unit interfaces in the example. The two allocator implementations export the same header. -/
-- 예제에 쓰이는 번역 단위별 인터페이스다. 두 할당기 구현은 같은 헤더를 공개한다.
structure Module where
  imports : List Function
  exports : List Function
  privateFunctions : List Function

def stdlib : Module := ⟨[], [.malloc, .free, .exit], [.placeholder]⟩
def stdlib2 : Module := ⟨[], [.malloc, .free, .exit], []⟩
def stack : Module := ⟨stdlib.exports, [.newstack, .push, .pop], [.surelyMalloc]⟩
def triang : Module := ⟨stack.exports, [.triang], [.pushIncreasing, .popAndAdd]⟩
def mainModule : Module := ⟨triang.exports, [.main], []⟩

end VC.VSU_intro
