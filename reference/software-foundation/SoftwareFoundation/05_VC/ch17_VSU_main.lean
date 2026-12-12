import SoftwareFoundation.«05_VC».ch15_VSU_triang
import SoftwareFoundation.«05_VC».ch14_VSU_stack
import SoftwareFoundation.«05_VC».ch16_VSU_stdlib

namespace VC.VSU_main

/-
(** * VSU_main: linking all the VSUs together with main VSU *)

* VSU_main: 모든 VSU와 main VSU 링크하기

(** This file is not only a VSU for the "main" function, but also shows
  how to link all the VSUs together to make a complete verified program.

이 파일은 main 함수의 VSU를 구성하고, 모든 VSU를 링크해 프로그램 전체의 검증을 완성하는 방법도
보여 준다.

  The [main()] function is special, in VST's separation logic, in that the SEP clause
  of its precondition contains _all_ the global variables of _all_ the modules.

VST의 분리 논리에서 [main()] 함수는 특별하다. 이 함수의 사전조건에 있는 SEP 절에는 모든 모듈의
전역 변수가 전부 들어간다.

  That won't be very noticeable in this example (stdlib/stack/triang/main), because
  none of the modules has global variables.  But in general, each module has its own
  "extern" or "static" global variables, initialized or default-zero-initialized.  They
  constitute the initial footprint (in the separation-logic sense) of the program.

이번 예제(stdlib/stack/triang/main)에서는 어떤 모듈에도 전역 변수가 없어 이 차이가 잘 드러나지
않는다. 일반적으로 각 모듈에는 extern 또는 static 전역 변수가 있다. 이 변수들은 명시적으로
초기화되거나 기본값 0으로 초기화된다. 분리 논리로 말하면 이 변수들이 프로그램이 처음에 점유하는
메모리 영역(footprint)을 이룬다.

   We might expect that each module -- each .c file, or each VSU -- manages (some
  subset of) its own global variables as "private with a hidden representation".
  Clients of the module can refer to this using an abstract predicate, an APD.

각 모듈, 즉 각 .c 파일이나 VSU는 전역 변수 중 일부를 내부 표현을 감춘 비공개 상태로 관리할 수
있다. 클라이언트는 APD의 추상 술어를 통해 이 상태를 가리킨다.

   Indeed, the [mem_mgr] predicate serves exactly this role:  it serves as an
   abstraction for the data structures that the malloc/free system uses to manage
   its free-list.  When we write,

[mem_mgr]가 바로 그런 술어다. malloc/free 시스템이 가용 목록을 관리하는 데 쓰는 자료구조를
추상화한다. 다음 예를 보자.

     Precondition: PROP ... LOCAL ... SEP(mem_mgr M gv; other_stuff)
       p = malloc(n);
     Precondition: PROP ... LOCAL ... SEP(data_at ...; mem_mgr M gv; other_stuff)

   the [mem_mgr M gv] in the postcondition stands for a _different state_ of the
   free-list (with one item removed from it) compared to the [mem_mgr M gv] in
   the precondition.

사후조건의 [mem_mgr M gv]는 사전조건의 [mem_mgr M gv]와 같은 모양이지만, 항목 하나를 꺼낸 뒤의
가용 목록 상태를 나타낸다.

   When verifying any program in VST, the precondition of main (written as [main_pre])
   contains all of these global variables.  The [start_function] tactic
   for VSUs has the job of abstracting these into into module-specific APDs,
   using the mkInitPred lemma that comes with each VSU, as you will see. *)

VST로 프로그램을 검증할 때 main의 사전조건 [main_pre]에는 이 전역 변수들이 모두 들어간다. 곧
보겠지만, VSU용 [start_function] 전술은 각 VSU가 제공하는 mkInitPred 보조정리로 전역 변수들을
해당 모듈의 APD로 추상화한다.

(* ################################################################# *)
(** * The VSU for main *)

* main의 VSU

(** This VSU has the standard preamble: *)

이 VSU도 표준 도입부로 시작한다.

Require Import VST.floyd.proofauto.
Require Import VST.floyd.VSU.
Require Import VC.main2.
Require VC.stdlib VC.stack2 VC.triang2.
Require VC.Spec_stdlib VC.Spec_stack VC.Spec_triang.
(* ================================================================= *)
(** ** Funspec for main function *)

** main 함수의 명세

(** Because the funspec for main refers to all the initial values of all
    the global variables of all the modules, before writing [main_spec]
    we must link all the modules together into a single program. *)

main 함수의 명세는 모든 모듈에 있는 전역 변수의 초깃값을 참조한다. 따라서 [main_spec]을 작성하기
전에 모든 모듈을 하나의 프로그램으로 링크해야 한다.

(** First, gain access to the VSUs that we have built. *)

먼저 앞에서 만든 VSU를 가져온다.
Require VC.VSU_stdlib VC.VSU_stack VC.VSU_triang.

#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.

(** Those VSUs are parametrized by Abstract Predicate Definitions (APDs),

이들 VSU는 추상 술어 정의(APD)를 매개변수로 받는다.
  - [M],  the internal data representation of the malloc/free library, and

- [M]은 malloc/free 라이브러리의 내부 데이터 표현이다.
  - [STACK], the internal data representation of the stack module.
  For example, the StackVSU is parametrized by M, and the TriangVSU is
  parametrized by both M and STACK.

- [STACK]은 스택 모듈의 내부 데이터 표현이다. 예를 들어 StackVSU는 M을, TriangVSU는 M과 STACK을
매개변수로 받는다.

 But now in linking the whole program together, we must instantiate those
 parameters with the actual representations defined in their respective VSUs: *)

이제 프로그램 전체를 링크하려면 각 VSU에서 정의한 실제 표현을 해당 매개변수에 넣어야 한다.

Definition M : Spec_stdlib.MallocFreeAPD := VSU_stdlib.M.
Definition STACK : Spec_stack.StackAPD := VSU_stack.STACK M.
Definition stackVSU := VSU_stack.StackVSU M.
Definition triangVSU := VSU_triang.TriangVSU M STACK.
(** Each VSU has

각 VSU는 다음 항목을 갖는다.
  - [Externs] :   functions entirely external to the whole C program, such as system calls
               and assembly-language functions that we won't prove in VST.  The
               function-specifications (funspecs) that we give for these functions are
               _axioms_  (but see "Connecting Higher-Order Separation Logic to a
               First-Order Outside World" by Mansky et al. 2020 to see how these axioms
               can be proved as theorems in Rocq).

- [Externs]는 C 프로그램 전체의 외부에 있는 함수다. VST로 증명하지 않을 시스템 호출이나 어셈블리
함수가 그 예다. 이들에 부여하는 함수 명세(funspec)는 공리로 취급한다. 이 공리들을 Rocq 정리로
증명하는 방법은 Mansky 외의 2020년 논문 “Connecting Higher-Order Separation Logic to a
First-Order Outside World”를 참고하자.
  - [Imports]:  functions external to _this_ module, but which will be proved in other VSUs;
               the [Imports] list says what funspecs we assume about them.

- [Imports]는 이 모듈 밖에 있으면서 다른 VSU에서 검증할 함수다. [Imports] 목록에는 각 함수에
대해 가정하는 명세가 들어간다.
  - [Exports]:  functions exported from this module, with funspecs guaranteed by proofs.

- [Exports]는 이 모듈이 외부에 공개하는 함수와 증명으로 보장하는 각 함수의 명세다.
  - [G]:   funspecs of _internal_ functions of the module.  Since these functions are
        not exported, not used in other modules, we don't need to "publish" these
        funspecs; they existed only in support of [semax_body] proofs of the exported
         functions.  Therefore, the [G] list is private to the VSU, and hidden by Rocq's
         opacity mechanisms.

- [G]는 모듈 내부 함수의 명세다. 이 함수들은 다른 모듈에서 쓸 수 없으므로 명세를 공개할 필요가
없다. 공개 함수의 [semax_body] 증명을 뒷받침하는 데만 쓰이기 때문이다. 따라서 [G] 목록은 VSU
내부에 두고 Rocq의 불투명성 기법으로 감춘다.

   Let's examine the Externs, Imports, and Exports of StackVSU and TriangVSU: *)

StackVSU와 TriangVSU의 Externs, Imports, Exports를 살펴보자.

Eval hnf in VSU_Externs stackVSU.   (* nil *)
Eval hnf in VSU_Imports stackVSU.   (* malloc, free, exit *)
Eval hnf in VSU_Exports stackVSU.   (* newstack, push, pop *)

Eval hnf in VSU_Externs triangVSU.   (* nil *)
Eval hnf in VSU_Imports triangVSU.   (* newstack, push, pop *)
Eval hnf in VSU_Exports triangVSU.   (* triang *)

(** We link together [stackVSU] and [triangVSU] to make [stacktriangVSU1]: *)

[stackVSU]와 [triangVSU]를 링크해 [stacktriangVSU1]을 만든다.

Definition stacktriangVSU1 := ltac:(linkVSUs stackVSU triangVSU).

(** When we link VSUs, C=linkVSUs(A,B),  the Imports of C are the union of
   the Imports of A and B, _minus_ the defined functions (and externs) of A and B.
   So, for example, newstack,push,pop are imported by triangVSU,
  but they are not in the Imports of stacktriangVSU because they are provided
  by stackVSU.

두 VSU를 C=linkVSUs(A,B)로 링크하면, C의 Imports는 A와 B의 Imports를 합친 뒤 A와 B에 정의된
함수와 extern 함수를 제외한 목록이다. 예를 들어 triangVSU는 newstack, push, pop을 가져오지만, 이
함수들은 stackVSU가 제공하므로 stacktriangVSU의 Imports에는 남지 않는다.

  Similarly, the Exports of C are the union of the Exports of A and B. *)

마찬가지로 C의 Exports는 A와 B의 Exports를 합친 것이다.

Eval simpl in VSU_Externs stacktriangVSU1.  (* nil *)
Eval simpl in VSU_Imports stacktriangVSU1.  (* malloc, free, exit *)
Eval simpl in VSU_Exports stacktriangVSU1.  (* newstack, push, pop, triang *)

(** If we view stack+triang as a module, then what is the client view?
   (Hint:  the client is main.c, so what functions does main() call?)
  The client computes the triangular number of N.  So therefore this module
  should not export [newstack,push,pop] to the client; it should export only
  [triang].  The stack functions are there only to support the triang function.

stack+triang을 하나의 모듈로 본다면 클라이언트에는 무엇을 보여 줘야 할까? 클라이언트는 main.c다.
main()이 어떤 함수를 호출하는지 생각해 보자. 클라이언트가 하려는 일은 N의 삼각수를 구하는
것이므로 [triang]만 공개하면 된다. [newstack,push,pop]은 triang의 구현을 뒷받침하는 데만 쓰인다.

  To make a stack+triang  VSU that exports only triang, we start with
  stacktriangVSU1, and privatize the three functions that we want to hide
  from clients.  As follows: *)

triang만 공개하는 stack+triang VSU를 만들려면 stacktriangVSU1에서 시작해 클라이언트에게 숨길
함수 세 개를 비공개로 바꾼다. 방법은 다음과 같다.

Definition stacktriangVSU :=
 privatizeExports stacktriangVSU1
  [stack2._newstack; stack2._push; stack2._pop].

(** Having done that, we can examine the exports of this new VSU: *)

이제 새 VSU의 Exports를 확인할 수 있다.

Eval simpl in VSU_Exports stacktriangVSU.   (* triang *)

(** Next, let's examine the MallocFreeVSU:  *)

다음은 MallocFreeVSU를 살펴보자.

Eval hnf in VSU_Externs VSU_stdlib.MallocFreeVSU.  (* malloc, free, exit *)
Eval hnf in VSU_Imports VSU_stdlib.MallocFreeVSU.  (* nil *)
Eval hnf in VSU_Exports VSU_stdlib.MallocFreeVSU.  (* malloc, free, exit *)

(** What we learn here (which we could have known already by reading VSU_stdlib.v)
   is that malloc,free,exit are _external_ functions, not implemented within the
   entire C program we are verifying.  Once the MallocFree module (stdlib.c)
   re-exports them, the clients (such as stackVSU) will treat them as ordinary Imports,
   not knowing the difference.  *)

여기서 malloc, free, exit가 검증 대상 C 프로그램 안에 구현되어 있지 않은 외부 함수임을 알 수
있다. VSU_stdlib.v를 읽어도 같은 사실을 알 수 있다. MallocFree 모듈(stdlib.c)이 이를 다시
공개하면 stackVSU 같은 클라이언트는 이 차이를 알 필요 없이 일반적인 Imports처럼 사용한다.

(**  We link the stacktriangVSU with the MallocFreeVSU.   We can do the privateExports
    step at the same time, without needing a separate Definition. *)

stacktriangVSU와 MallocFreeVSU를 링크한다. 이때 privateExports 단계도 함께 처리할 수 있어 별도의
Definition이 필요 없다.

Time Definition coreVSU :=
   privatizeExports
   ltac:(linkVSUs stacktriangVSU VSU_stdlib.MallocFreeVSU)
  [stdlib._malloc; stdlib._free; stdlib._exit] .

Eval simpl in VSU_Externs coreVSU.  (* malloc, free, exit *)
Eval simpl in VSU_Imports coreVSU.  (* nil *)
Eval simpl in VSU_Exports coreVSU.  (* triang *)

(** We call this the "core" VSU for a specific reason:  It's everything except main().
   We have to treat main() specially, because the [main] function is the one that
   receives the initial values of all the global variables -- even the ones in other
  modules.  This is just a feature of how Separation Logic accounts for these variables.

이 결과를 core VSU라고 부르는 이유가 있다. main()을 제외한 모든 부분이 여기에 들어간다. 분리
논리에서는 다른 모듈의 전역 변수까지 포함해 모든 전역 변수의 초깃값을 [main] 함수에 넘기는
방식으로 계산하므로, main()은 별도로 다뤄야 한다.

   So therefore, the "recipe" is this:  First, construct the coreVSU that includes
   everything except main;  then construct the whole_prog that's the entire
   program including main: *)

따라서 먼저 main을 제외한 모든 부분으로 coreVSU를 만들고, 이어서 main까지 포함한 전체 프로그램
whole_prog를 만든다.

Time Definition whole_prog := ltac:(QPlink_progs (QPprog prog) (VSU_prog coreVSU)).

(** The main point about whole_prog is that it contains the intializers for
   every global variable _including_ main.

whole_prog에는 main을 포함해 프로그램 전체의 전역 변수 초기화 정보가 들어간다는 점이 중요하다.

   The funspec for [main] should have precondition [main_pre p z gv], where

[main]의 함수 명세에는 [main_pre p z gv]를 사전조건으로 둔다. 각 인자의 뜻은 다음과 같다.
  - [p] is the program (e.g., all the .c files linked together),

- [p]는 프로그램이다. 예를 들어 모든 .c 파일을 링크한 결과다.
  - [z] is the "external oracle" characterizing the initial state of the outside world,

- [z]는 외부 세계의 초기 상태를 나타내는 외부 오라클이다.
  - [gv] is the usual global-variable mapping.

- [gv]는 앞에서 사용하던 전역 변수 매핑이다.

 Because our stacktriang program doesn't interact with the outside world, the type of its
 external oracle can be simply [unit], and for [z] we can use [tt].   Which is to say,
 we have been using NullExtension.Espec as the Espec for all our VSUs in this program,
 and [@OK_ty NullExtension.Espec = tt].

stacktriang 프로그램은 외부와 상호작용하지 않으므로 외부 오라클의 타입으로 [unit]을, [z]의
값으로 [tt]를 쓰면 된다. 이 프로그램의 모든 VSU에서 Espec으로 NullExtension.Espec을 사용해
왔으며 [@OK_ty NullExtension.Espec = tt]라는 뜻이다.

 The definition [main_pre p z gv] calculates a separation-logic mpred that characterizes
 all the initialized global variables of the program [p].

[main_pre p z gv]는 프로그램 [p]의 초기화된 전역 변수 전체를 기술하는 분리 논리 술어 mpred를
계산한다.

 The postcondition of [main_spec], in this case, says that it returns the
 10th triangular number. *)

이 예에서 [main_spec]의 사후조건은 main이 열 번째 삼각수를 반환한다는 것이다.

Definition main_spec :=
 DECLARE _main
 WITH gv: globals
 PRE [ ] main_pre whole_prog tt gv
 POST[ tint ]
    PROP()
    RETURN (Vint (Int.repr 55))
    SEP(TT).


-/

def mainSpec (result : Nat) : Prop := result = 55

def main : Option Nat := VC.VSU_triang.triang 10

theorem bodyMain : ∀ result, main = some result → mainSpec result := by
  sorry

/-
(** Soon we will prove [semax_body V G f_main main_spec],  where [f_main]
   is the function-body from main.c, and main_spec is the funspec just above. *)

곧 [semax_body V G f_main main_spec]을 증명할 것이다. [f_main]은 main.c에 있는 함수 본문이고,
main_spec은 바로 위에서 작성한 함수 명세다.

Locate f_main.  (* VC main2.f_main *)

(** In order to prove a semax_body, we need a CompSpecs (which is an implicit
  parameter of @semax_body).  We compute this in the ordinary way from
   VC.main2.prog, just as you would in any module.  *)

semax_body를 증명하려면 @semax_body의 암시적 매개변수인 CompSpecs가 필요하다. 다른 모듈에서와
같은 방식으로 VC.main2.prog에서 계산한다.
#[export] Instance Compspecs: compspecs. make_compspecs VC.main2.prog. Defined.

(** It's important to build this [Instance] _after_ the [Require] statements just above,
 so that this is the [compspecs] instance that typeclass-resolution will find, instead
 of finding [VSU_stdlib.CompSpecs], [VSU_stack.CompSpecs], etc. *)

이 [Instance]는 반드시 위의 [Require] 문 뒤에 구성해야 한다. 그래야 타입클래스 탐색이
[VSU_stdlib.CompSpecs]나 [VSU_stack.CompSpecs] 대신 방금 만든 [compspecs] 인스턴스를 찾는다.

(** The [body_main] lemma will need a Vprog, which in this case must
  be the [varspecs] for the whole program: *)

[body_main] 보조정리에는 Vprog가 필요하다. 여기서는 프로그램 전체의 [varspecs]를 써야 한다.

Definition Vprog: varspecs := QPvarspecs whole_prog.

(** The Gprog for main is, as usual, the funspecs of all the functions in this
   module plus the Imports of this module. *)

main의 Gprog는 앞에서와 마찬가지로 이 모듈에 있는 모든 함수의 명세와 모듈의 Imports를 합친
것이다.

Definition Main_imports: funspecs := Spec_triang.TriangASI M.
Definition Main_Gprog : funspecs := Main_imports ++ [main_spec].

(* ################################################################# *)
(** * Proof of body_main *)

* body_main 증명

(** The [semax_body] proof for [main] is _almost_ like any other,
 except that before [start_function] we do [pose proof Core_VSU].
 This signals to [start_function] that it can use the [mkInitPred]
 lemmas from [Core_VSU] to process all the global variables *)

[main]의 [semax_body] 증명도 다른 함수와 거의 같다. 차이는 [start_function] 전에
[pose proof Core_VSU]를 실행한다는 점이다. 이러면 [start_function]이 [Core_VSU]의 [mkInitPred]
보조정리들로 전역 변수 전체를 처리할 수 있다.

Lemma body_main: semax_body Vprog Main_Gprog f_main main_spec.
Proof.
pose coreVSU.
start_function.
fold M.  (* See "Exercise: Delete" below to see why this is needed *)

이 단계가 필요한 이유는 아래의 삭제 연습문제에서 확인하자.

(** Now the SEP clause of the precondition is, [ (Spec_stdlib.mem_mgr M gv; has_ext tt) ]

이제 사전조건의 SEP 절은 [ (Spec_stdlib.mem_mgr M gv; has_ext tt) ]이다.

 In general, there will be one clause for each VSU that has a
 state predicate, plus a [has_ext] clause to characterize the
 external world.  In this program, which does no I/O, the
 external world is trivial, characterized by the unit value [tt].
 In this program, just one of the modules has a state predicate;
 that's the [stdlib] module with its [mem_mgr] predicate.
 That was put into the SEP clause by [start_function], signalled
 to do so by [pose proof Core_VSU]. *)

일반적으로는 상태 술어가 있는 VSU마다 절이 하나씩 들어가고, 외부 세계를 기술하는 [has_ext] 절이
추가된다. 이 프로그램에는 입출력이 없으므로 외부 세계는 unit 값 [tt]로 충분하다. 또 상태 술어를
가진 모듈은 [stdlib] 하나뿐이며, 그 술어가 [mem_mgr]다. [pose proof Core_VSU]로 알려 준 덕분에
[start_function]이 이 술어를 SEP 절에 넣었다.

(** Now, as usual prove correctness of the function body.  Start with a
  [forward_call(XX)] to the [triang] function.  The parameter XX will
 depend on what you have put in the WITH clause of the [triang_spec]
 in [Spec_triang]. *)

이제 보통 때처럼 함수 본문의 정확성을 증명하자. 먼저 [forward_call(XX)]로 [triang] 함수를
호출한다. XX에 무엇을 넣을지는 [Spec_triang]의 [triang_spec]을 작성할 때 WITH 절에 선언한 내용에
달려 있다.
(* FILL IN HERE *) Admitted.

(** Exercise:  Once you've finished the proof of [body_main], go back and delete the

연습문제: [body_main]의 증명을 끝냈다면 처음으로 돌아가 다음 실험을 해 보자.
   [fold M] near the top of [body_main], and proceed to the point immediately
  after the [forward_call].  You'll probably see an extra proof obligation here,
  which is provable by (fold M; cancel).   That suggests why the [fold M] is
  useful at the top of the function. *)

[body_main]의 앞부분에서 [fold M]을 지우고 [forward_call] 바로 뒤까지 진행한다. 아마 새 증명
의무가 하나 생길 텐데, (fold M; cancel)로 증명할 수 있다. 이를 보면 함수의 시작 부분에서
[fold M]이 어떤 역할을 하는지 알 수 있다.

(* ################################################################# *)
(** * The Main Component, the Whole Component *)

* Main 컴포넌트와 전체 프로그램 컴포넌트

(** There are several different concepts (and types) here:

여기서는 서로 다른 개념과 타입을 구별해야 한다.
  - [Clight.program]   is the Abstract Syntax Tree (AST) of a Clight program
                as produced by clightgen;

- [Clight.program]은 clightgen이 생성한 Clight 프로그램의 추상 구문 트리(AST)다.
  - [QP.program]  is an alternate version of that AST that's more
                efficient to link computationally in Rocq;

- [QP.program]은 같은 AST를 Rocq에서 더 효율적으로 링크할 수 있도록 표현한 것이다.
  - [Component] is a set of correctness proofs (and other property proofs) about
                a QP.program;

- [Component]는 QP.program의 정확성과 그 밖의 성질에 대한 증명을 모은 것이다.
  - [VSU] is a [Component] with its internal funspecs hidden by Rocq's abstraction
       mechanism (sigT), and with the component's varspecs in a standard form.

- [VSU]는 내부 함수 명세를 Rocq의 추상화 기법(sigT)으로 감추고 varspecs를 표준 형식으로 갖춘
[Component]다.

  Unlike ordinary modules, we don't turn main.c (or the module containing main())
  into a VSU; it's slightly nonstandard because it imports the "varspecs" of all
  the other modules (i.e., global-variable-initializer specifications).   We make
  a [Component]. *)

main.c 또는 main()이 들어 있는 모듈은 다른 모듈처럼 VSU로 만들지 않는다. 다른 모든 모듈의
varspecs, 즉 전역 변수 초기화 명세를 가져온다는 점이 일반적인 모듈과 다르기 때문이다. 여기서는
[Component]를 만든다.

Definition MainComp:  MainCompType nil ltac:(QPprog prog) coreVSU whole_prog (snd main_spec) emp.
Proof.
mkComponent prog.
(** Now, for each function in the Main module, we have a solve_SF_internal just
   as we would (for ordinary components) after [mkVSU]. *)

이제 일반적인 컴포넌트에서 [mkVSU] 뒤에 하던 것처럼 Main 모듈의 함수마다 solve_SF_internal을
적용한다.
- solve_SF_internal body_main.
Qed.

(** The arguments of MainCompType (above) are,

위의 MainCompType은 다음 인자를 받는다.
    -  nil,   the Externs of Main, just in case main() calls some system-calls directly
                  (in this case, there are none);

- nil은 Main의 Externs다. main()이 시스템 호출을 직접 사용할 경우에 필요하지만 이 예에는 그런
호출이 없다.
    - (QPprog prog),   the main.c program,

- (QPprog prog)는 main.c 프로그램이다.
    - coreVSU,   the VSU of the entire program except main.c;

- coreVSU는 main.c를 제외한 전체 프로그램의 VSU다.
    - whole_prog,   the whole program including main.c+core;

- whole_prog는 main.c와 core를 모두 포함한 전체 프로그램이다.
    - snd main_spec,  the funspec of the main function;

- snd main_spec은 main 함수의 명세다.
    - emp,   the separation-logic characterization of all the global variables
                     of main.c (in this case, there are none).

- emp는 main.c의 전역 변수 전체를 분리 논리로 나타낸 것이다. 이 예에서 main.c에는 전역 변수가
없다.
*)

(** Having made the Main component, we link it with the coreVSU to form the
    Component corresponding to the whole program. *)

Main 컴포넌트를 만든 뒤 coreVSU와 링크하면 전체 프로그램에 대응하는 Component를 얻는다.

Lemma WholeComp: WholeCompType coreVSU MainComp.
Proof. proveWholeComponent. Qed.

(* ################################################################# *)
(** * Soundness! *)

* 건전성

Import SeparationLogicSoundness.VericMinimumSeparationLogic.CSHL_Defs.
Require Import VST.veric.SequentialClight.

(** VST's program logic is proved sound with respect to the operational semantics
   of Clight.  That means,

VST의 프로그램 논리는 Clight의 연산 의미론에 대해 건전하다는 증명이 있다. 그 뜻은 다음과 같다.
  - if you prove in VST that some program satisfies its specification, written
      as [@semax_prog Espec CompSpecs prog init V G]

- 프로그램이 명세를 만족함을 VST에서 증명하면, 즉 [@semax_prog Espec CompSpecs prog init V G]를
증명하면,
  - then (in the operational semantics of CompCert Clight) it will behave
      according to that specification. *)

- 그 프로그램은 CompCert Clight의 연산 의미론에서 해당 명세에 따라 동작한다.

About semax_prog.   (*
   semax_prog : forall {Espec : OracleKind},
          compspecs -> Clight.program -> OK_ty -> varspecs -> funspecs -> Prop *)

(** [semax_prog] basically means that all the function-bodies in prog satisfy their
      funspecs in G, along with some other useful side-conditions. *)

[semax_prog]는 기본적으로 prog의 모든 함수 본문이 G에 적힌 자기 함수 명세를 만족하고, 그 밖에
필요한 몇 가지 부대조건도 성립한다는 뜻이다.

(** If we could just prove [semax_prog] about a program, then we could apply
 the following soundness theorem to prove it runs correctly: *)

프로그램에 대해 [semax_prog]만 증명하면 다음 건전성 정리로 프로그램이 올바르게 실행된다는 것을
보일 수 있다.
Check whole_program_sequential_safety_ext.

(** That's a complicated theorem-statement, but the main premise is

정리의 문장은 복잡하지만 핵심 전제는 다음과 같다.
   -  [semax_prog prog initial_oracle V G]
   meaning "you proved the program correct",  and the main conclusion is

이는 “프로그램이 올바르다고 증명했다”는 뜻이다. 핵심 결론은 다음과 같다.
   -  [step_lemmas.dry_safeN ...]
   meaning "the program runs safely, interacting correctly as specified
   with its external environment."

이는 “프로그램이 안전하게 실행되며 명세에 따라 외부 환경과 올바르게 상호작용한다”는 뜻이다.

   What we want from the VSU system is a proof that the C program you get by
   linking all these VSUs together (with the MainComponent) satisfies [semax_prog].
   And here is that theorem: *)

VSU 시스템에서 얻고 싶은 증명은 모든 VSU를 MainComponent와 함께 링크한 C 프로그램이 [semax_prog]를
만족한다는 것이다. 바로 다음 정리가 그 내용이다.

Lemma WholeProgSafe: WholeProgSafeType WholeComp tt.
Proof.  proveWholeProgSafe. Qed.

(** And you can see what was just proved by unfolding WholeProgSafeType: *)

WholeProgSafeType의 정의를 펼쳐 보면 방금 증명한 내용을 확인할 수 있다.

Eval red in (WholeProgSafeType WholeComp tt).
(*   {G : funspecs
       | semax_prog (prog_of_component WholeComp) tt (QPvarspecs whole_prog) G} *)

(** or in other words, there exists a complete set [G] of funspecs (for all the
    functions in the program) such that the Clight program corresponding to
    the WholeComponent is proved correct.  Now we could apply
    [whole_program_sequential_safety_ext] to get the corollary that the program
   runs correctly. *)

다시 말해 프로그램의 모든 함수에 대한 명세를 빠짐없이 담은 [G]가 존재하며, 이 명세들에 비추어
WholeComponent에 대응하는 Clight 프로그램이 올바름을 증명했다. 이제
[whole_program_sequential_safety_ext]를 적용하면 프로그램이 올바르게 실행된다는 따름정리를
얻는다.

(* ================================================================= *)
(** ** Next Chapter: [VSU_stdlib2] *)

** 다음 장: [VSU_stdlib2]

(* 2026-08-24 10:27 *)

-/

open VC.Spec_stdlib VC.Spec_stack VC.VSU_stack VC.VSU_triang
variable {H : Type} {m : Memory H}

/-- The body of main has a single return expression, triang(10). -/
-- main의 본문에는 triang(10)을 반환하는 식 하나만 있다.
def linkedMain (ops : StackCalls H) : Returns H Int := triangRun ops 10

/-- Client contract for main after its global initializer has established mem_mgr. -/
-- 전역 초기화가 mem_mgr를 성립시킨 뒤 클라이언트가 사용하는 main 계약이다.
def linkedMainSpec (M : MallocFreeAPD m) : Contract H Int where
  pre := M.memMgr
  post := fun r _ => r = 55

theorem linkedMainCorrect (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (stack : Implements ops (stackASI M S)) (empty : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) :
    CorrectReturn (linkedMain ops) (linkedMainSpec M) := by
  intro h r h' initial steps
  have result := (bodyTriangReturns M S ops stack empty empLeft 10 initial steps).1
  exact result.trans (by decide)

/-- External allocator initialization closes the last precondition for the client of main. -/
-- 외부 할당기를 초기화하면 main의 클라이언트에 남아 있던 마지막 사전조건이 충족된다.
theorem externalMainReturns (library : VC.VSU_stdlib.ExternalLibrary m)
    (S : StackAPD m) (ops : StackCalls H)
    (stack : Implements ops (stackASI library.M S)) (empty : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) {h h' : H} {r : Int}
    (initial : m.emp h) (steps : linkedMain ops h r h') : r = 55 :=
  linkedMainCorrect library.M S ops stack empty empLeft h r h' (library.initialize h initial) steps

end VC.VSU_main
