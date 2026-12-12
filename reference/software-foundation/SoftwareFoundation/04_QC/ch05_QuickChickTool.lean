import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

namespace SoftwareFoundation.QC.QuickChickTool

/-
(** * QuickChickTool: The QuickChick Command-Line Tool *)

* QuickChickTool: QuickChick 명령줄 도구

Set Warnings "-notation-overridden,-parsing".
Set Warnings "-extraction-opaque-accessed,-extraction".
Set Warnings "-deprecated-dirpath-Coq".
Set Warnings "-notation-incompatible-prefix".

From QuickChick Require Import QuickChick Tactics.
Import QcDefaultNotation. Open Scope qc_scope.

From Stdlib Require Import Arith List. Import ListNotations.

Set Bullet Behavior "Strict Subproofs".

(* ################################################################# *)
(** * Overview *)

* 개요

(** In this chapter we will introduce the QuickChick command-line
    tool, which supports testing of larger-scale projects than the
    examples we have seen so far. The command-line tool offers several
    useful features:

이 장에서는 지금까지 본 예제보다 큰 프로젝트를 테스트할 수 있는 QuickChick 명령줄 도구를
소개한다. 이 도구는 다음 기능들을 제공한다.
      - Batch processing, compilation and execution of tests

- 테스트 일괄 처리, 컴파일, 실행
      - Mutation testing

- 변이 테스트
      - Sectioning of tests and mutants

- 테스트와 변이를 섹션별로 묶기

    This chapter reads a bit differently than most SF chapters, as it
    deals with a command-line tool. The code that it discusses, a
    simple compiler from a high-level expression language to a
    low-level stack machine, can be found in the directory
    [stack-compiler] of the QuickChick repository (available here:

명령줄 도구를 다루므로 이 장의 구성은 다른 SF 장들과 조금 다르다. 예제로 쓰는 코드는 고수준 식
언어를 저수준 스택 기계로 옮기는 간단한 컴파일러로, QuickChick 저장소의 [stack-compiler]
디렉터리에 있다. 저장소 주소는 다음과 같다.
    {https://github.com/QuickChick/QuickChick/tree/master/examples/stack-compiler}),
    broken up into two files: [Exp.v] containing the high-level
    expression languages and [Stack.v] containing the low-level
    stack machine and the compiler. The chapter's text assumes
    you have copied that directory as a subdirectory of [qc],
    and will tell you what to type on the command line or where to
    look in that subdirectory as needed.

코드는 두 파일로 나뉜다. [Exp.v]에는 고수준 식 언어가 있고, [Stack.v]에는 저수준 스택 기계와
컴파일러가 있다. 이 장에서는 해당 디렉터리를 [qc] 아래에 복사했다고 가정하고, 필요한 명령이나
확인할 파일의 위치를 그 기준으로 설명한다.

    To get started, let's try the tool out and see it's output! Go to
    the [stack-compiler] subdirectory and run the following command:

먼저 도구를 실행하고 결과를 보자. [stack-compiler] 하위 디렉터리로 이동해 다음 명령을 실행한다.

    quickChick -color -top Stack
*)

(** The [-color] flag colors certain lines in the output for easier reading.
    The [-top] flag controls the namespace for the compilation and should
    be the same as the [-R] or [-Q] command in your [_CoqProject] file.
    Running this command should produce quite a bit of output in your
    terminal.

[-color]는 출력의 일부 줄에 색을 입혀 읽기 쉽게 한다. [-top]은 컴파일할 때의 네임스페이스를
지정하며 [_CoqProject]의 [-R] 또는 [-Q] 명령에서 지정한 이름과 같아야 한다. 명령을 실행하면
터미널에 꽤 긴 결과가 출력된다.
 *)

(**

    The output consists of four parts, delimited by (colored) headers such as

출력은 네 부분으로 나뉜다. 각 부분은 색이 적용된 다음과 같은 머리말로 시작한다.

    Testing base...

    or

또는

    Testing mutant 2 (./Exp.v: line 20): Plus-copy-paste-error

    Let's take a closer look at the first one.

첫 번째 부분을 자세히 보자.

    Testing base...
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    Checking Exp.optimize_correct_prop...
    +++ Passed 10000 tests (0 discards)
    Checking Stack.compiles_correctly...
    +++ Passed 10000 tests (0 discards)

    As we will see later in this chapter, the [QuickChick] command-line tool
    gathers [QuickChick] tests from the sources and runs them together in one
    single, efficient extraction. To do that, it copies all the files (here [Exp.v]
    and [Stack.v]) in a new subdirectory that is a "sibling" of the current one
    (that is both the directory where you ran [quickChick] and the new directory
    are subdirectories of the same parent). This new directory is always named
    [_qc_<DIRNAME>.tmp]. [QuickChick] also produces a new file
    [QuickChickTop.v] that contains all the tests that will be run and more
    extraction directives.

뒤에서 자세히 보겠지만, [QuickChick] 명령줄 도구는 소스의 [QuickChick] 테스트를 모아 한 번의
코드 추출로 함께 실행한다. 이를 위해 모든 파일(여기서는 [Exp.v]와 [Stack.v])을 현재 디렉터리와
부모가 같은 새 디렉터리에 복사한다. 즉, [quickChick]을 실행한 디렉터리와 새 디렉터리가 나란히
놓인다. 새 디렉터리 이름은 항상 [_qc_<DIRNAME>.tmp]다. [QuickChick]은 실행할 테스트 전체와 추가
추출 지시문을 담은 [QuickChickTop.v]도 만든다.

    Following the output of the [QuickChick] command-line tool, all it does is
    compile everything in [_qc_stack-compiler.tmp], using the [Makefile] of
    the original development as is and a [_CoqProject] modified to include the
    new [QuickChickTop.v] file. This compilation leads to extracting all necessary
    files in _separate_ OCaml modules, which are in turn compiled using
    [ocamlbuild], and then run. The separate extraction into distinct
    ocaml modules allows us to reuse compilation effort across different
    mutants as well as different calls to [quickChick], as we can identify whether
    newly extracted modules are actually different and recompile them or
    not accordingly!

[QuickChick]의 출력을 따라가 보면 [_qc_stack-compiler.tmp]의 모든 파일을 컴파일한다. 원래
[Makefile]은 그대로 두고 [_CoqProject]에는 새 [QuickChickTop.v]를 추가한다. 컴파일 과정에서
필요한 파일을 서로 다른 OCaml 모듈로 추출한 뒤 [ocamlbuild]로 컴파일해 실행한다. 모듈을 분리해
추출하면 새 결과가 달라진 모듈만 다시 컴파일할 수 있어 변이를 바꾸거나 [quickChick]을 다시
호출해도 이전 컴파일 결과를 재사용할 수 있다.

    The rest of the 3 parts of the output are similar, with the main difference
    being that instead of running all the tests on the unaltered, base development,
    they run the same tests on _mutated_ code. We will see exactly what
    mutation testing is later in this chapter.

나머지 세 부분도 비슷하다. 기준 코드 대신 변이를 적용한 코드에서 같은 테스트를 실행한다는 점이
다르다. 변이 테스트가 무엇인지는 뒤에서 살펴본다.

    If all is well, the last line should be a reassuring success report:

모두 잘되었다면 마지막에 다음과 같이 성공 메시지가 나온다.

    All tests produced the expected results
*)

(* ################################################################# *)
(** * Arithmetic Expressions *)

* 산술식

(** The code in the [stack-compiler] subdirectory consists of two
    modules, [Exp] and [Stack], each containing a number of
    definitions and properties. After some [Import]s at the top, the
    [Exp] module begins with a _section declaration_:

[stack-compiler] 디렉터리의 코드는 [Exp]와 [Stack] 두 모듈로 이루어지고, 각 모듈에는 여러 정의와
성질이 들어 있다. [Exp] 모듈은 맨 위에 몇 가지 [Import]를 적은 다음 섹션을 선언한다.

    (*! Section arithmetic_expressions *)

   We will explain what quickChick sections are and how to use them
   later in this chapter.

quickChick의 섹션이 무엇이고 어떻게 쓰는지는 뒤에서 설명한다.
*)

(** It then defines a little arithmetic language, consisting of
    natural literals, addition, subtraction and multiplication. *)

그다음 자연수 리터럴과 덧셈, 뺄셈, 곱셈으로 구성된 작은 산술 언어를 정의한다.
Inductive exp : Type :=
  | ANum : nat -> exp
  | APlus : exp -> exp -> exp
  | AMinus : exp -> exp -> exp
  | AMult : exp -> exp -> exp.

(** Since [exp] is a simple datatype, QuickChick can derive a generator, a

[exp]는 단순한 자료형이므로 QuickChick이 생성기와
-/

inductive Exp where
  | num (n : Nat)
  | plus (a b : Exp)
  | minus (a b : Exp)
  | mult (a b : Exp)
  deriving Repr, DecidableEq

/-
    shrinker, and a printer automatically. *)

축소기, 출력기를 자동으로 유도할 수 있다.

QCDerive (Arbitrary, Show) for exp.

(** The [eval] function evaluates an expression to a number. *)

[eval] 함수는 식을 평가해 수를 구한다.
Fixpoint eval (e : exp) : nat :=
  match e with
  | ANum n => n
  | APlus e1 e2 => (eval e1) + (eval e2)
  | AMinus e1 e2  => (eval e1) - (eval e2)
  | AMult e1 e2 => (eval e1) * (eval e2)
  end.
(** (The actual definition in the file [Exp.v] contains a few more

실제 [Exp.v]의 정의에는
-/

def eval : Exp → Nat
  | .num n => n
  | .plus a b => eval a + eval b
  | .minus a b => eval a - eval b
  | .mult a b => eval a * eval b

/-
    annotations in comments, defining a _mutant_. We will discuss
    these annotations later in this chapter. *)

변이를 정의하는 주석이 더 있다. 이 주석은 뒤에서 설명한다.

(** Now let's write a simple optimization: whenever we see an
    unnecessary operation (adding/subtracting 0) we optimize it
    away. *)

이제 불필요한 연산을 없애는 간단한 최적화를 작성해 보자. 식에서 0을 더하거나 빼는 연산이
나타나면 제거한다.
Fixpoint optimize (e : exp) : exp :=
  match e with
  | ANum n => ANum n
  | APlus e (ANum 0)  => optimize e
  | APlus (ANum 0) e  => optimize e
  | APlus e1 e2 => APlus (optimize e1) (optimize e2)
  | AMinus e (ANum 0) => optimize e
  | AMinus e1 e2 => AMinus (optimize e1) (optimize e2)
  | AMult e1 e2 => AMult (optimize e1) (optimize e2)
  end.

(** Again, the actual definition in [Exp.v] contains again a few more

여기서도 실제 [Exp.v]의 정의에는
-/

def optimize : Exp → Exp
  | .num n => .num n
  | .plus a (.num 0) => optimize a
  | .plus (.num 0) b => optimize b
  | .plus a b => .plus (optimize a) (optimize b)
  | .minus a (.num 0) => optimize a
  | .minus a b => .minus (optimize a) (optimize b)
  | .mult a b => .mult (optimize a) (optimize b)

/-
    annotations in comments (another section annotation and another
    mutant). *)

섹션 하나와 변이 하나를 더 표시하는 주석이 들어 있다.

(** We can now write a simple correctness property for the optimizer,
    namely that evaluating an optimized expression yields the same
    number as evaluating the original one. *)

이제 최적화기의 정확성을 표현하는 간단한 성질을 쓸 수 있다. 최적화한 식을 평가한 값은 원래 식을
평가한 값과 같아야 한다.

Definition optimize_correct_prop (e : exp) := eval (optimize e) = eval e?.
-/

def optimizeCorrectProp (e : Exp) : Bool := eval (optimize e) == eval e

/-

(**

    (*! QuickChick optimize_correct_prop. *)
*)
(**

    QuickChecking optimize_correct_prop
    +++ Passed 10000 tests (0 discards)
*)

(* ################################################################# *)
(** * QuickChick Test Annotations *)

* QuickChick 테스트 주석

(** In earlier chapters, we have included [QuickChick] commands in
    comments, with an invitation to the reader to uncomment and
    execute them. This has been done to avoid executing each and every
    test when compiling the volume as a whole. If we were to leave the
    [QuickChick] commands uncommented, then for each test we would
    extract the entire volume up to that point, compile the extracted
    OCaml, execute the test (up to 10000 tests by default for
    successes), and report the outcome.  While this process is often
    adequate for small developments, it quickly becomes intractable
    for large Rocq files, multi-file developments, or large numbers of
    properties that need to be tested.

앞선 장에서는 [QuickChick] 명령을 주석 안에 넣고 독자가 주석을 풀어 실행하도록 했다. 책 전체를
컴파일할 때 모든 테스트를 하나씩 실행하지 않기 위해서다. 명령을 활성화해 두면 각 테스트마다 그
지점까지의 코드를 모두 추출하고 OCaml 코드를 컴파일한 뒤, 테스트를 실행하고 결과를 보고해야
한다. 성공한 테스트는 기본적으로 최대 10,000회까지 실행한다. 작은 예제에서는 괜찮아도 Rocq
파일이 크거나 여러 파일로 나뉘거나 검사할 성질이 많으면 금세 감당하기 어려워진다.

    One main feature of the command line tool is to gather all
    QuickChick commands, perform a _single_ extraction and compilation
    pass, and report the results for all tests. This is achieved with
    special QuickChick annotations. *)

명령줄 도구의 주요 기능은 모든 QuickChick 명령을 모아 한 번만 추출하고 컴파일한 뒤 전체 테스트
결과를 보고하는 것이다. 이를 위해 전용 QuickChick 주석을 쓴다.

(** Notice that this QuickChick comment, just like all
    QuickChick-specific annotations in the file, begin with an
    exclamation mark. _Comments that begin with an exclamation mark
    are special to the QuickChick command-line tool parser and signify
    a test, a section, or a mutant_.

이 QuickChick 주석은 파일 안의 다른 전용 주석처럼 느낌표로 시작한다. 명령줄 도구의 파서는
느낌표로 시작하는 주석을 테스트, 섹션, 변이 중 하나로 해석한다.

    The annotation above defines a test of the property
    [optimize_correct_prop]. For simplicity, each test annotation
    requires a _named_ property, like [optimize_correct_prop]. That
    is, while inline one could successfully execute a command like the
    one below, the command-line tool requires a defined constant in
    the test annotation.

위 주석은 [optimize_correct_prop] 속성의 테스트를 정의한다. 단순하게 유지하기 위해 각 테스트
주석에는 [optimize_correct_prop]처럼 이름을 붙인 속성을 써야 한다. 다음 명령처럼 속성을 직접
적어 실행할 수 있는 경우에도 명령줄 도구의 테스트 주석에는 미리 정의한 상수 이름을 적어야 한다.

    QuickChick (fun e => eval (optimize e) = eval e?).
*)
(* ################################################################# *)
(** * Sections *)

* 섹션

(** When in the middle of a large development, it is useful to be able
    to concentrate your tests in the parts of the development you are
    actively changing. For example, if you are playing with the
    optimizer for your high-level language it is not ideal to spend
    time re-running the (successful) tests of the code generator. This
    is where QuickChick's sections come in.

큰 프로젝트를 작업할 때는 지금 바꾸고 있는 부분에 테스트를 집중할 수 있어야 한다. 예를 들어
고수준 언어의 최적화기를 고치는 동안 이미 통과한 코드 생성기 테스트까지 매번 다시 돌릴 필요는
없다. 이때 QuickChick의 섹션을 사용한다.

    Sections are contiguous blocks of code within modules, and are
    allowed to depend on earlier ones. They contain sets of
    tests (and later on mutants) that correspond to a single aspect of
    the development and that are meant to be run together. *)

섹션은 모듈 안에서 연속된 코드 블록이며 앞서 정의한 섹션에 의존할 수 있다. 구현의 한 측면에
해당하고 함께 실행할 테스트들을 한 섹션에 모은다. 뒤에서 볼 변이도 여기에 속한다.

(** Thare are two kinds of section declarations in QuickChick.
    The first section declaration in the [Exp] module simply defines
    the start of a new block that can be identified by the name
    "arithmetic_expressions".

QuickChick의 섹션 선언은 두 종류다. [Exp] 모듈의 첫 선언은 “arithmetic_expressions”라는 이름으로
식별할 새 블록의 시작만 표시한다.

      (*! Section arithmetic_expressions *)

    The second also includes an [extends] clause.

두 번째 선언은 [extends] 절도 포함한다.

      (*! Section optimizations *)(*! extends arithmetic_expressions *)

   This signifies that this new block (until the end of the file,
   in this case, since there are no further section headers), also
   contains all tests and mutants from the [arithmetic_expressions]
   section as well.

이 새 블록에는 [arithmetic_expressions] 섹션의 테스트와 변이도 모두 포함된다. 이 예에서는 다음
섹션 머리말이 없으므로 블록이 파일 끝까지 이어진다.
*)

(** To see sectioning in action, execute the following command from
    the [stack-compiler] directory:

[stack-compiler] 디렉터리에서 다음 명령을 실행해 섹션이 어떻게 동작하는지 확인해 보자.

       quickChick -color -top Stack -s optimizations


    Testing base...
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    Checking Exp.optimize_correct_prop...
    +++ Passed 10000 tests (0 discards)
    ... etc ...

    In addition to the standard arguments ([-color], [-top Stack])
    we also specified that we only care about the [optimizations] section
    with the [-s] flag. Therefore this time, when testing the base
    development, only the single test in [optimizations] was executed.

이번에는 기존 인자 [-color], [-top Stack]에 [-s]를 추가해 [optimizations] 섹션만 지정했다.
그래서 기준 코드를 검사할 때도 [optimizations]의 테스트 하나만 실행됐다.
*)

(* ################################################################# *)
(** * Mutation Testing *)

* 변이 테스트

(** The last major feature of the QuickChick command-line tool is
    _mutation testing_.

QuickChick 명령줄 도구의 마지막 주요 기능은 변이 테스트다.

    A question that naturally arises when random testing a software
    artifact is whether the testing is actually good. Does our
    property succeed for 10000 tests because everything is correct, or
    because we are not covering enough of the input space? How much
    testing is enough? Mutation testing can be used to answer such
    questions, by intentionally introducing bugs in either the
    artifacts or the properties we are testing and then checking that
    the tests can detect them. *)

무작위 테스트를 할 때는 테스트 자체가 충분한지 궁금해진다. 10,000회 통과했다면 프로그램이 정확한
걸까, 아니면 입력 공간을 충분히 살펴보지 못한 걸까? 언제 충분히 검사했다고 할 수 있을까? 변이
테스트는 프로그램이나 검사할 속성에 일부러 오류를 넣고 테스트가 이를 찾아내는지 확인해 이런
질문에 답한다.

(** Here is an excerpt of the [eval] function with a simple mutant annotation:

다음은 간단한 변이 주석을 붙인 [eval] 함수의 일부다.

       (*! *)
         | APlus e1 e2 => (eval e1) + (eval e2)
       (*!! Plus-copy-paste-error *)
       (*! | APlus e1 e2 => (eval e1) + (eval e1) *)

    Let's break it down into its parts.

각 부분을 하나씩 살펴보자.
*)

(** QuickChick mutants come in three parts. First, an annotation
    that signifies the beginning of a mutant. That is always the same:

QuickChick 변이는 세 부분으로 이루어진다. 첫 부분은 변이의 시작을 표시하는 주석으로 언제나 같다.

       (*! *)

    This is followed by the correct code. In our example, by the evaluation
    of [APlus e1 e2].

그 뒤에는 올바른 코드가 온다. 이 예에서는 [APlus e1 e2]를 평가하는 코드다.

    Afterwards, we can include an optional (but recommended) name for
    the mutant, which begins with two exclamation marks to help the parser.

다음에는 변이 이름을 적을 수 있다. 선택 사항이지만 이름을 붙이는 편이 좋다. 파서가 알아볼 수
있도록 느낌표 두 개로 시작한다.

       (*!! Plus-copy-paste-error *)

    Finally, we include mutations of the original code, each in a QuickChick
    single-exclamation-mark annotation. The code of the mutation is meant to be
    able to verbatim replace the original code. Here, a copy-paste error
    has been made to evaluate [e1] twice as both operands in an addition. *)

마지막으로 원래 코드를 대체할 변이들을 각각 느낌표 하나로 시작하는 QuickChick 주석에 넣는다.
변이 코드는 원래 코드 자리에 그대로 넣을 수 있어야 한다. 여기서는 복사·붙여넣기 실수로 덧셈의 두
피연산자 모두에서 [e1]을 평가한다.

(** Similarly, in the [optimize] function we encounter the following mutant.

[optimize] 함수에도 비슷한 변이가 있다.

       (*! *)
         | AMinus e (ANum 0) => optimize e
       (*!! Minus-Reverse *)
       (*!
         | AMinus (ANum 0) e => optimize e
       *)

    This bug allows the optimization of [0-e] to [e] instead of [e-0] to [e]. *)

이 오류가 있으면 [e-0]을 [e]로 바꿔야 하는데 [0-e]를 [e]로 바꾼다.

(** To see these mutants in action, let's look at the rest of the output of the
    last [quickChick] command we ran:

앞에서 실행한 [quickChick] 명령의 나머지 출력을 보면서 이 변이들이 어떤 결과를 내는지 살펴보자.

    quickChick -color -top Stack -s optimizations

    Testing mutant 0 (./Exp.v: line 35): Minus-Reverse
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    AMinus (ANum 0) (ANum 1)
    Checking Exp.optimize_correct_prop...
    *** Failed after 13 tests and 4 shrinks. (0 discards)

    Testing mutant 1 (./Exp.v: line 20): Plus-copy-paste-error
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    APlus (ANum 1) (ANum 0)
    Checking Exp.optimize_correct_prop...
    *** Failed after 5 tests and 3 shrinks. (0 discards)
    All tests produced the expected results

    After running all the tests for [base] (the unmutated artifact), the
    [quickChick] tool proceeds to run the single test in the [optimizations]
    section for each of the mutants it finds. Since the [optimizations] section
    _extends_ the [arithmetic_expressions] section, the mutants from both
    sections will be included. As expected, the optimize property fails in
    both cases. *)

[quickChick]은 변이를 적용하지 않은 [base]에서 테스트를 모두 실행한 뒤, 발견한 변이를 하나씩
적용해 [optimizations] 섹션의 테스트 하나를 실행한다. [optimizations]가 [arithmetic_expressions]를
확장하므로 두 섹션의 변이가 모두 대상이다. 예상대로 두 변이 모두 최적화기의 속성을 위반한다.

(* ################################################################# *)
(** * A Low-Level Stack Machine *)

* 저수준 스택 기계

(** The second module of our development is [Stack.v], which describes
    a low-level stack machine for arithmetic expressions. It contains
    a single section, [stack_instructions] which extends
    [arithmetic_expressions] but not [optimizations]. This allows us
    to independently run tests for the compiler or the optimzer
    without worrying about extra tests or mutants. *)

두 번째 모듈 [Stack.v]는 산술식을 위한 저수준 스택 기계를 기술한다. 유일한 섹션
[stack_instructions]는 [arithmetic_expressions]만 확장하고 [optimizations]는 확장하지 않는다.
덕분에 관계없는 테스트나 변이를 실행하지 않고 컴파일러와 최적화기를 따로 검사할 수 있다.

(** We begin by defining a low-level stack machine instruction set,
    which closely corresponds to the high-level expression language. *)

먼저 고수준 식 언어와 밀접하게 대응하는 저수준 스택 기계 명령어 집합을 정의한다.
Inductive sinstr : Type :=
| SPush : nat -> sinstr
| SPlus : sinstr
| SMinus : sinstr
| SMult : sinstr.

-/

inductive Instr where
  | push (n : Nat)
  | plus | minus | mult
  deriving Repr, DecidableEq

/-
(** Then we describe how to execute the stack machine. *)

다음은 스택 기계의 실행 방법이다.

Fixpoint execute (stack : list nat) (prog : list sinstr) : list nat :=
  match (prog, stack) with
  | (nil,             _           ) => stack
  | (SPush n::prog',  _           ) => execute (n::stack) prog'
  | (SPlus::prog',    m::n::stack') => execute ((m+n)::stack') prog'
  | (SMinus::prog',   m::n::stack') => execute ((m-n)::stack') prog'
  | (SMult::prog',    m::n::stack') => execute ((m*n)::stack') prog'
  | (_::prog',        _           ) => execute stack prog'
  end.

(** Given the current [stack] (a list of natural numbers) and the

자연수 리스트인 현재 [stack]과
-/

def execute (stack : List Nat) : List Instr → List Nat
  | [] => stack
  | .push n :: p => execute (n :: stack) p
  | op :: p =>
    match stack with
    | m :: n :: s =>
      match op with
      | .plus => execute ((m + n) :: s) p
      | .minus => execute ((m - n) :: s) p
      | .mult => execute ((m * n) :: s) p
      | .push v => execute (v :: stack) p
    | _ => execute stack p

/-
    [prog]ram to be executed, we will produce a resulting stack.

실행할 프로그램 [prog]를 받아 실행 후의 스택을 만든다.
      - If [prog] is empty, we return the current [stack].

- [prog]가 비어 있으면 현재 [stack]을 반환한다.
      - To [Push] an integer, we cons it in the front of the list
        and execute the remainder of the program.

- [Push]로 정수를 넣을 때는 리스트의 맨 앞에 추가한 뒤 나머지 프로그램을 실행한다.
      - To perform an arithmetic operation, we expect two integers
        at the top of the stack, operate, push the result, and execute
        the remainder of the program.

- 산술 연산은 스택 맨 위의 두 정수에 적용한다. 그 둘을 연산 결과로 대체하고 나머지 프로그램을
실행한다.
      - Finally, if such a thing is not possible (i.e. we tried to
        perform a binary operation with less than 2 elements on the
        stack), we ignore the instruction and proceed to the rest. *)

- 스택에 원소가 두 개 미만인데 이항 연산을 시도하면 그 명령을 건너뛰고 나머지를 실행한다.

(** Now we can compile expressions to their corresponding
    stack-instruction sequences. *)

이제 식을 대응하는 스택 명령어열로 컴파일할 수 있다.

Fixpoint compile (e : exp) : list sinstr :=
  match e with
  | ANum n => [SPush n]
  | APlus  e1 e2 => compile e1 ++ compile e2 ++ [SPlus]
  | AMinus e1 e2 => compile e1 ++ compile e2 ++ [SMinus]
  | AMult  e1 e2 => compile e1 ++ compile e2 ++ [SMult]
  end.

(** In the compilation above we have made a rookie compiler-writer
    mistake.  (Can you spot it without running QuickChick?)

위 컴파일 코드에는 처음 컴파일러를 만들 때 하기 쉬운 실수가 들어 있다. QuickChick을 실행하기
전에 찾아낼 수 있을까?

    The property we would expect to hold is that executing the
    compiled instruction sequence of a given expression [e], would
    result in a single element stack with [eval e] as its only
    element. *)

식 [e]를 컴파일한 명령어열을 실행하면 스택에는 원소가 하나만 남고 그 값은 [eval e]여야 한다.

Definition compiles_correctly (e : exp) := (execute [] (compile e)) = [eval e]?.

-/

def compile : Exp → List Instr
  | .num n => [.push n]
  | .plus a b => compile a ++ compile b ++ [.plus]
  | .minus a b => compile a ++ compile b ++ [.minus]
  | .mult a b => compile a ++ compile b ++ [.mult]

def compilesCorrectly (e : Exp) : Bool := execute [] (compile e) == [eval e]

example : compilesCorrectly (.minus (.num 2) (.num 1)) = false := rfl

/-
(*! QuickChick compiles_correctly. *)

(**

===>
    QuickChecking compiles_correctly
    AMinus (ANum 0) (ANum 1)
    *** Failed after 3 tests and 2 shrinks. (0 discards)

    The problem is that subtraction is not associative and we have compiled
    the two operands in the wrong order! We can now log that mutant in our
    development as shown in the [Stack] module.

문제는 뺄셈에 결합법칙이 성립하지 않는데 두 피연산자를 잘못된 순서로 컴파일했다는 데 있다.
[Stack] 모듈에서처럼 이 잘못된 코드를 변이로 기록해 둘 수 있다.

    Fixpoint compile (e : exp) : list sinstr :=
      match e with
      | ANum n => [SPush n]
    (*! *)
    | APlus  e1 e2 => compile e2 ++ compile e1 ++ [SPlus]
      | AMinus e1 e2 => compile e2 ++ compile e1 ++ [SMinus]
      | AMult  e1 e2 => compile e2 ++ compile e1 ++ [SMult]
    (*!! Wrong associativity *)
    (*!
      | APlus  e1 e2 => compile e1 ++ compile e2 ++ [SPlus]
      | AMinus e1 e2 => compile e1 ++ compile e2 ++ [SMinus]
      | AMult  e1 e2 => compile e1 ++ compile e2 ++ [SMult]
    *)
      end.

    We can now run a different command to test [compiles_correctly], using
    [-s stack] to only check the [stack] section.

이번에는 [-s stack]을 주어 [stack] 섹션만 대상으로 [compiles_correctly]를 검사해 보자.

    quickChick -color -top Stack -s stack

    Testing base...
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    Checking Stack.compiles_correctly...
    +++ Passed 10000 tests (0 discards)

    Testing mutant 0 (./Stack.v: line 33): Wrong associativity
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    AMinus (ANum 0) (ANum 1)
    Checking Stack.compiles_correctly...
    *** Failed after 5 tests and 6 shrinks. (0 discards)

    Testing mutant 1 (./Exp.v: line 20): Plus-copy-paste-error
    make -f Makefile.coq
    make[1]: Entering directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    COQDEP VFILES
    COQC Exp.v
    COQC Stack.v
    COQC QuickChickTop.v
    make[1]: Leaving directory '/home/lemonidas/sfdev/qc/_qc_stack-compiler.tmp'
    APlus (ANum 0) (ANum 1)
    Checking Stack.compiles_correctly...
    *** Failed after 5 tests and 2 shrinks. (0 discards)
    All tests produced the expected results

    We can see that the main property succeeds, while the two mutants (the one
    in [arithmetic_expressions] that was included because of the extension
    and the one in [stack]) both fail. *)

기준 코드에서는 속성이 성립하고, 확장을 통해 [arithmetic_expressions]에서 가져온 변이와 [stack]
자체의 변이에서는 모두 실패한다.

(* ################################################################# *)
(** * QuickChick Command-Line Tool Flags *)

* QuickChick 명령줄 옵션

(** For more information on the tool's flags, look at the reference manual
    in [QuickChickInterface].

옵션에 대한 자세한 설명은 [QuickChickInterface] 참조 설명서에 있다.
*)

(* 2026-08-24 10:31 *)
-/

open SoftwareFoundation.QC.QuickChickInterface

def genExp : Nat → G Exp
  | 0 => Exp.num <$> Gen.arbitrary
  | n+1 =>
    let child := genExp n
    let pair (op : Exp → Exp → Exp) : G Exp := do pure (op (← child) (← child))
    let literal := Exp.num <$> Gen.arbitrary
    oneOf literal [literal, pair .plus, pair .minus, pair .mult]

def shrinkExp : Exp → List Exp
  | .num 0 => []
  | .num (n+1) => [.num 0, .num ((n+1)/2)]
  | .plus a b => [a,b] ++ (shrinkExp a).map (fun x => .plus x b) ++ (shrinkExp b).map (.plus a)
  | .minus a b => [a,b] ++ (shrinkExp a).map (fun x => .minus x b) ++ (shrinkExp b).map (.minus a)
  | .mult a b => [a,b] ++ (shrinkExp a).map (fun x => .mult x b) ++ (shrinkExp b).map (.mult a)

def checkOptimizer := forAllShrink (sized genExp) shrinkExp optimizeCorrectProp
def checkCompiler := forAllShrink (sized genExp) shrinkExp compilesCorrectly

/-- The command-line chapter activates one mutation at a time. The evaluation
and optimization functions carry the selected mutation through recursive calls. -/
-- 명령줄 도구를 다루는 장에서는 변이를 한 번에 하나씩 활성화한다. 평가 함수와 최적화 함수는 재귀
-- 호출에도 선택한 변이를 전달한다.
inductive Mutation where
  | original | plusCopyPaste | minusReverse | wrongAssociativity
  deriving Repr, DecidableEq

def evalWith (m : Mutation) : Exp → Nat
  | .num n => n
  | .plus a b => evalWith m a + (if m = .plusCopyPaste then evalWith m a else evalWith m b)
  | .minus a b => evalWith m a - evalWith m b
  | .mult a b => evalWith m a * evalWith m b

def optimizeWith (m : Mutation) : Exp → Exp
  | .num n => .num n
  | .plus a (.num 0) => optimizeWith m a
  | .plus (.num 0) b => optimizeWith m b
  | .plus a b => .plus (optimizeWith m a) (optimizeWith m b)
  | .minus a b =>
    if m = .minusReverse then
      match a with
      | .num 0 => optimizeWith m b
      | _ => .minus (optimizeWith m a) (optimizeWith m b)
    else
      match b with
      | .num 0 => optimizeWith m a
      | _ => .minus (optimizeWith m a) (optimizeWith m b)
  | .mult a b => .mult (optimizeWith m a) (optimizeWith m b)

def compileCorrect : Exp → List Instr
  | .num n => [.push n]
  | .plus a b => compileCorrect b ++ compileCorrect a ++ [.plus]
  | .minus a b => compileCorrect b ++ compileCorrect a ++ [.minus]
  | .mult a b => compileCorrect b ++ compileCorrect a ++ [.mult]

theorem compileCorrect_continuation (e : Exp) (stack : List Nat) (suffix : List Instr) :
    execute stack (compileCorrect e ++ suffix) = execute (eval e :: stack) suffix := by
  induction e generalizing stack suffix with
  | num n => rfl
  | plus a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]
  | minus a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]
  | mult a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]

theorem compileCorrect_sound (e : Exp) : execute [] (compileCorrect e) = [eval e] := by
  simpa [execute] using compileCorrect_continuation e [] []

inductive Section where
  | optimizations | stack
  deriving Repr

def Section.mutations : Section → List Mutation
  | .optimizations => [.original, .minusReverse, .plusCopyPaste]
  | .stack => [.original, .wrongAssociativity, .plusCopyPaste]

def checkSection (sectionName : Section) (m : Mutation) (maxShrinks : Nat) : Checker :=
  let property : Exp → Bool := match sectionName with
    | .optimizations => fun e => evalWith m (optimizeWith m e) == evalWith m e
    | .stack => fun e =>
      let prog := if m = .wrongAssociativity then compile e else compileCorrect e
      execute [] prog == [evalWith m e]
  forAllShrink (sized genExp) shrinkExp property maxShrinks

def runSection (sectionName : Section) (args : Args) (seed : StdGen) :
    List (Mutation × RunResult) :=
  sectionName.mutations.map fun m =>
    (m, runChecks args seed (checkSection sectionName m args.maxShrinks))

end SoftwareFoundation.QC.QuickChickTool
