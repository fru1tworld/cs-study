/-
# 01. Basics: Functional Programming in Lean

# 01. Basics: Lean에서 배우는 함수형 프로그래밍

원문: https://softwarefoundations.cis.upenn.edu/lf-current/Basics.html
`sorry`를 지우고 채운다. 테스트 `example`은 정의를 채운 뒤 `rfl`이나 `by decide`로 바꾼다.
-/

namespace LF.Basics



-- (** * Basics: Functional Programming in Rocq *)
-- * Basics: Rocq에서 배우는 함수형 프로그래밍
--
-- (* REMINDER:
--
--           #####################################################
--           ###  PLEASE DO NOT DISTRIBUTE SOLUTIONS PUBLICLY  ###
-- ### 연습문제의 풀이를 공개적으로 배포하지 말자. ###
--           #####################################################
--
--    (See the [Preface] for why.)
-- (이유는 [Preface]에서 설명한다.)
-- *)
--
-- (* ################################################################# *)
-- (** * Introduction *)
-- * 들어가며
--
-- (** The _functional style_ of programming is founded on simple,
--     everyday mathematical intuitions: If a procedure or method has no
--     side effects, then (ignoring efficiency) all we need to understand
--     about it is how it maps inputs to outputs -- that is, we can think
--     of it as just a concrete method for computing a mathematical
--     function.  This is one sense of the word "functional" in
--     "functional programming."  The direct connection between programs
--     and simple mathematical objects supports both formal correctness
--     proofs and sound informal reasoning about program behavior.
-- 함수형 프로그래밍은 익숙한 수학적 직관에서 출발한다. 프로시저나 메서드에 부수 효과가 없다면,
-- 효율을 잠시 제쳐 두고 볼 때 입력을 어떤 출력으로 바꾸는지만 알아도 그 동작을 이해할 수 있다.
-- 수학적 함수를 계산하는 구체적인 방법으로 프로그램을 보는 것이다. 이것이 ‘함수형 프로그래밍’에서
-- ‘함수형’이 갖는 첫 번째 뜻이다. 프로그램을 단순한 수학적 대상과 직접 연결하면 프로그램이
-- 올바르다는 사실을 형식적으로 증명할 수도 있고, 형식적인 증명 없이 그 동작을 타당하게 추론할 수도
-- 있다.
--
--     The other sense in which functional programming is "functional" is
--     that it emphasizes the use of functions as _first-class_ values --
--     i.e., values that can be passed as arguments to other functions,
--     returned as results, included in data structures, etc.  The
--     recognition that functions can be treated as data gives rise to a
--     host of useful and powerful programming idioms.
-- 함수형 프로그래밍에서 ‘함수형’이 갖는 두 번째 뜻은 함수를 일급 값으로 다룬다는 것이다. 다른
-- 함수의 인수로 넘기거나 결과로 반환할 수 있고, 자료구조 안에 넣을 수도 있다. 함수를 데이터처럼
-- 다룰 수 있다는 점에서 여러 유용한 프로그래밍 기법이 나온다.
--
--     Other common features of functional languages include _algebraic
--     data types_ and _pattern matching_, which make it easy to
--     construct and manipulate rich data structures, and _polymorphic
--     type systems_ supporting abstraction and code reuse.  Rocq offers
--     all of these features.
-- 함수형 언어에는 복잡한 자료구조를 쉽게 만들고 다룰 수 있는 대수적 데이터 타입과 패턴 매칭이 흔히
-- 쓰인다. 추상화와 코드 재사용을 돕는 다형 타입 체계도 공통적인 특징이다. Rocq는 이 기능을 모두
-- 제공한다.
--
--     The first half of this chapter introduces some key elements of
--     Rocq's native functional programming language, _Gallina_.  The
--     second half introduces some basic _tactics_ that can be used to
--     prove properties of Gallina programs. *)
-- 이 장의 전반부에서는 Rocq에 내장된 함수형 프로그래밍 언어 Gallina의 주요 요소를 배운다.
-- 후반부에서는 Gallina 프로그램의 성질을 증명할 때 쓰는 기본 전술을 살펴본다.
--
-- (* ################################################################# *)
-- (** * Homework Submission Guidelines *)
-- * 과제 제출 안내
--
-- (** If you are using _Software Foundations_ in a course, your
--     instructor may use automatic scripts to help grade your homework
--     assignments.  In order for these scripts to work correctly (and
--     ensure that you get full credit for your work!), please be
--     careful to follow these rules:
-- 수업에서 《Software Foundations》를 사용한다면 담당 교수가 과제를 자동 채점하는 스크립트를 쓸 수
-- 있다. 스크립트가 제대로 작동하고 자신이 푼 만큼 점수를 받으려면 다음 규칙을 지킨다.
--
--       - Do not change the names of exercises. Otherwise the grading
--         scripts will be unable to find your solution.
-- - 연습문제의 이름을 바꾸지 않는다. 이름이 달라지면 채점 스크립트가 풀이를 찾을 수 없다.
--       - Do not delete exercises.  If you skip an exercise (e.g.,
--         because it is marked "optional," or because you can't solve it),
--         it is OK to leave a partial proof in your [.v] file; in
--         this case, please make sure it ends with the keyword [Admitted]
--         (not, for example, [Abort]).
-- - 연습문제는 삭제하지 않는다. 선택 문제이거나 풀지 못해 건너뛴다면 [.v] 파일에 미완성 증명을
-- 남겨도 된다. 이때 증명은 [Abort] 등이 아닌 [Admitted]로 끝낸다.
--       - It is fine to use additional definitions (of helper functions,
--         useful lemmas, etc.) in your solutions.  You can put these
--         before the theorem you are asked to prove.
-- - 풀이에 필요한 도우미 함수나 보조정리를 추가로 정의해도 된다. 증명할 정리 앞에 두면 된다.
--       - If you introduce a helper lemma that you end up being unable
--         to prove, hence end it with [Admitted], then make sure to also
--         end the main theorem in which you use it with [Admitted], not
--         [Qed].  This will make sure you get partial credit if you
--         use that main theorem to solve a later exercise.
-- - 보조정리를 증명하지 못해 [Admitted]로 끝냈다면, 그 보조정리를 사용하는 본 정리도 [Qed] 대신
-- [Admitted]로 끝낸다. 그래야 뒤의 문제에서 본 정리를 사용하더라도 부분 점수를 받을 수 있다.
--
--     You will also notice that each chapter (e.g., [Basics.v]) is
--     accompanied by a _test script_ (e.g., [BasicsTest.v]) that
--     automatically calculates points for the finished homework problems
--     in the chapter.  These scripts are mostly for the auto-grading
--     tools, but you may also want to use them to double-check that your
--     file is well formatted before handing it in.  In a terminal
--     window, either type "[make BasicsTest.vo]" or do the following:
-- 각 장의 파일(예: [Basics.v])에는 그 장에서 푼 문제의 점수를 자동으로 계산하는 테스트
-- 스크립트(예: [BasicsTest.v])가 함께 제공된다. 주로 자동 채점 도구에서 쓰지만 제출하기 전에 파일
-- 형식이 올바른지 확인할 때도 쓸 수 있다. 터미널에서 [make BasicsTest.vo]를 입력하거나 다음 명령을
-- 실행한다.
--
--        rocq compile -Q . LF Basics.v
--        rocq compile -Q . LF BasicsTest.v
--
--     See the end of this chapter for more information about how to interpret
--     the output of test scripts.
-- 테스트 스크립트의 출력을 해석하는 방법은 이 장의 끝에서 설명한다.
--
--     There is no need to hand in [BasicsTest.v] itself (or [Preface.v]).
-- [BasicsTest.v]나 [Preface.v] 자체는 제출할 필요가 없다.
--
--     If your class is using the Canvas system to hand in assignments...
-- 수업에서 Canvas로 과제를 제출한다면 다음 두 가지를 기억한다.
--       - If you submit multiple versions of the assignment, you may
--         notice that they are given different names.  This is fine: The
--         most recent submission is the one that will be graded.
-- - 한 과제를 여러 번 제출하면 파일 이름이 서로 달라질 수 있다. 가장 최근 제출본을 채점하므로
-- 괜찮다.
--       - If you are handing in multiple files at the same time (i.e.,
--         if more than one chapter is assigned in the same week), you
--         should make a _single_ submission with all the files at once
--         by using the "Add another file" button just above the comment
--         box. *)
-- - 같은 주에 여러 장을 과제로 받아 파일을 여러 개 제출할 때는 댓글 입력란 바로 위의 “Add another
-- file” 버튼을 사용해 한 번에 모두 제출한다.
--
-- (* ################################################################# *)
-- (** * Data and Functions *)
-- * 데이터와 함수
--
-- (* ================================================================= *)
-- (** ** Enumerated Types *)
-- ** 열거형
--
-- (** One notable thing about Rocq is that its set of built-in
--     features is _extremely_ small.  For example, instead of the usual
--     palette of atomic data types (booleans, integers, strings, etc.),
--     Rocq offers a powerful mechanism for defining new data types from
--     scratch, with all these familiar types as instances.
-- Rocq의 특징 중 하나는 내장 기능이 극히 적다는 점이다. 불리언, 정수, 문자열 같은 기본 타입을 미리
-- 갖추는 대신 새 데이터 타입을 처음부터 정의할 수 있는 기능을 제공한다. 익숙한 타입들도 모두 이
-- 기능으로 정의할 수 있다.
--
--     Naturally, the Rocq distribution also comes with an extensive
--     standard library providing definitions of booleans, numbers, and
--     many common data structures like lists and hash tables.  But there
--     is nothing magic or primitive about these library definitions.  To
--     illustrate this, in this course we will explicitly recapitulate
--     almost all the definitions we need, rather than getting them
--     from the standard library. *)
-- 물론 Rocq 배포판에는 불리언과 수, 리스트나 해시 테이블처럼 자주 쓰이는 자료구조를 정의한 방대한
-- 표준 라이브러리가 들어 있다. 이 정의들이 언어 자체에서 특별한 지위를 갖는 것은 아니다. 이 점을
-- 살펴보기 위해 이 책에서는 필요한 정의를 대부분 표준 라이브러리에서 가져오지 않고 직접 작성한다.
--
-- (* ================================================================= *)
-- (** ** Days of the Week *)
-- ** 요일
--
-- (** To see how the datatype definition mechanism works, let's
--     start with a very simple example.  The following declaration tells
--     Rocq that we are defining a set of data values -- a _type_. *)
-- 간단한 예로 데이터 타입을 정의하는 방법을 살펴보자. 다음 선언은 데이터 값들의 모임, 즉 하나의
-- 타입을 새로 정의한다고 Rocq에 알려 준다.
--

/-! ## 요일 -/

inductive Day where
  | monday | tuesday | wednesday | thursday | friday | saturday | sunday
  deriving Repr, DecidableEq

open Day

-- Inductive day : Type :=
--   | monday
--   | tuesday
--   | wednesday
--   | thursday
--   | friday
--   | saturday
--   | sunday.
--
-- (** The new type is called [day], and its members are [monday],
--     [tuesday], etc.
-- 새 타입의 이름은 [day]이고, [monday], [tuesday] 등이 이 타입의 값이다.
--
--     Having defined [day], we can write functions that operate on
--     days. *)
-- 이제 [day]를 정의했으니 요일을 다루는 함수를 작성할 수 있다.
--

def nextWorkingDay : Day → Day
  | monday => tuesday
  | tuesday => wednesday
  | wednesday => thursday
  | thursday => friday
  | friday => monday
  | saturday => monday
  | sunday => monday

#eval nextWorkingDay friday

example : nextWorkingDay (nextWorkingDay wednesday) = friday := rfl

-- Definition next_working_day (d:day) : day :=
--   match d with
--   | monday    => tuesday
--   | tuesday   => wednesday
--   | wednesday => thursday
--   | thursday  => friday
--   | friday    => monday
--   | saturday  => monday
--   | sunday    => monday
--   end.
--
-- (** Note that the argument and return types of this function are
--     explicitly declared on the first line.  Like most functional
--     programming languages, Rocq can often figure out these types for
--     itself when they are not given explicitly -- i.e., it can do _type
--     inference_ -- but we'll generally include them to make reading
--     easier. *)
-- 첫 줄에 함수의 인수 타입과 반환 타입을 명시했다. 대부분의 함수형 언어처럼 Rocq도 타입을 적지
-- 않으면 스스로 알아낼 때가 많다. 이를 타입 추론이라고 한다. 이 책에서는 코드를 읽기 쉽도록 대체로
-- 타입을 적는다.
--
-- (** Having defined a function, we can check that it works on
--     some examples.  There are actually three different ways to do
--     examples in Rocq.  First, we can use the command [Compute] to
--     evaluate a compound expression involving [next_working_day]. *)
-- 함수를 정의했으니 몇 가지 예로 동작을 확인해 보자. Rocq에서는 세 가지 방법으로 확인할 수 있다.
-- 첫 번째 방법은 [Compute] 명령으로 [next_working_day]를 포함하는 식을 계산하는 것이다.
--
-- Compute (next_working_day friday).
-- (* ==> monday : day *)
--
#eval nextWorkingDay (nextWorkingDay saturday)

-- Compute (next_working_day (next_working_day saturday)).
-- (* ==> tuesday : day *)
--
-- (** (We show Rocq's responses in comments; if you have a computer
--     handy, this would be an excellent moment to fire up the Rocq
--     interpreter under your favorite IDE (see the [Preface] for
--     installation instructions) and try it for yourself.  Load this
--     file, [Basics.v], from the book's Rocq sources, find the above
--     example, submit it to Rocq, and observe the result.) *)
-- 이 책에서는 Rocq의 응답을 주석으로 표시한다. 컴퓨터가 있다면 평소 쓰는 IDE에서 Rocq 인터프리터를
-- 실행해 직접 확인해 보자. 설치 방법은 [Preface]에 있다. 책에 딸린 Rocq 소스에서 [Basics.v]를 열고
-- 위 예제를 찾아 실행한 다음 결과를 확인한다.
--
-- (** Second, we can record what we _expect_ the result to be in the
--     form of a Rocq "example": *)
-- 두 번째 방법은 예상하는 결과를 Rocq의 [Example] 선언으로 기록하는 것이다.
--
-- Example test_next_working_day:
--   (next_working_day (next_working_day saturday)) = tuesday.
--
-- (** This declaration does two things: it makes an assertion
--     (that the second working day after [saturday] is [tuesday]), and it
--     gives the assertion a name that can be used to refer to it later.
--     Having made the assertion, we can also ask Rocq to _verify_ it, like
--     this: *)
-- 이 선언은 [saturday] 다음으로 두 번째 근무일이 [tuesday]라고 주장하고, 나중에 이를 참조할 수
-- 있게 이름을 붙인다. 이제 이 주장이 옳은지 Rocq에서 다음과 같이 검증할 수 있다.
--
-- Proof. simpl. reflexivity.  Qed.
--
-- (** The details are not important just now, but essentially this
--     little script can be read as "The assertion we've just made can be
--     proved by observing that both sides of the equality evaluate to
--     the same thing." *)
-- 지금은 세부 사항을 몰라도 된다. 이 짧은 스크립트는 등식의 양변을 계산하면 같은 값이 나온다는
-- 사실로 방금 한 주장을 증명한다.
--
-- (** Third, we can ask Rocq to _extract_, from our [Definition], a
--     program in a more conventional programming language (OCaml,
--     Scheme, or Haskell) with a high-performance compiler.  This
--     facility is very useful, since it gives us a path from
--     proved-correct algorithms written in Gallina to efficient machine
--     code.
-- 세 번째 방법은 Rocq의 [Definition]에서 고성능 컴파일러를 갖춘 일반적인 언어(OCaml, Scheme,
-- Haskell)의 프로그램을 추출하는 것이다. 이 기능을 쓰면 Gallina로 작성해 정확성을 증명한
-- 알고리즘에서 효율적인 기계어 코드를 얻을 수 있다.
--
--     (Of course, we are trusting the correctness of the
--     OCaml/Haskell/Scheme compiler, and of Rocq's extraction facility
--     itself, but this is still a big step forward from the way most
--     software is developed today!)
-- 물론 OCaml, Haskell, Scheme 컴파일러와 Rocq의 추출 기능 자체는 올바르게 동작한다고 믿어야 한다.
-- 그래도 오늘날 대부분의 소프트웨어 개발 방식과 비교하면 큰 진전이다.
--
--     Indeed, this is one of the main uses for which Rocq was developed.
--     We'll come back to this topic in later chapters. *)
-- 실제로 이것이 Rocq를 개발한 주요 목적 중 하나다. 뒤에서 다시 다룬다.
--
-- (** The [Require Export] statement on the next line tells Rocq to use
--     the [String] module from the standard library.  We'll use strings
--     for various things in later chapters, but we need to [Require] it here so
--     that the grading scripts can use it for internal purposes. *)
-- 다음 줄의 [Require Export]는 Rocq 표준 라이브러리의 [String] 모듈을 사용하라는 뜻이다. 문자열은
-- 뒤에서 여러 용도로 쓰겠지만, 여기서 미리 [Require]하는 것은 채점 스크립트가 내부적으로 문자열을
-- 사용하기 때문이다.
-- From Stdlib Require Export String.
--
-- (* ================================================================= *)
-- (** ** Booleans *)
-- ** 불리언
--
-- (** Following the pattern of the days of the week above, we can
--     define the standard type [bool] of booleans, with members [true]
--     and [false]. *)
-- 앞에서 요일을 정의한 방식대로 [true]와 [false]를 값으로 갖는 표준 불리언 타입 [bool]을 정의할 수
-- 있다.
--

/-! ## 불리언

Lean 내장 `Bool`과 겹치지 않게 `MyBool`로 직접 정의한다. -/

inductive MyBool where
  | true | false
  deriving Repr, DecidableEq

-- Inductive bool : Type :=
--   | true
--   | false.
--
-- (** Functions over booleans can be defined in the same way as
--     above: *)
-- 불리언을 다루는 함수도 같은 방식으로 정의한다.
--

def negb : MyBool → MyBool
  | .true => .false
  | .false => .true

-- Definition negb (b:bool) : bool :=
--   match b with
--   | true => false
--   | false => true
--   end.
--

def andb : MyBool → MyBool → MyBool
  | .true, b => b
  | .false, _ => .false

-- Definition andb (b1:bool) (b2:bool) : bool :=
--   match b1 with
--   | true => b2
--   | false => false
--   end.
--

def orb : MyBool → MyBool → MyBool
  | .true, _ => .true
  | .false, b => b

example : orb .true .false = .true := rfl
example : orb .false .false = .false := rfl

-- Definition orb (b1:bool) (b2:bool) : bool :=
--   match b1 with
--   | true => true
--   | false => b2
--   end.
--
-- (** (Although we are rolling our own booleans here for the sake
--     of building up everything from scratch, Rocq does, of course,
--     provide a default implementation of the booleans, together with a
--     multitude of useful functions and lemmas.  Wherever possible,
--     we've named our own definitions and theorems to match the ones in
--     the standard library.) *)
-- 처음부터 직접 만들어 보기 위해 여기서는 불리언도 새로 정의했다. 물론 Rocq에는 기본 불리언 구현과
-- 유용한 함수 및 보조정리가 이미 많다. 이 책에서 정의하는 함수와 정리에는 가능한 한 표준
-- 라이브러리와 같은 이름을 붙였다.
--
-- (** The last two of these illustrate Rocq's syntax for
--     multi-argument function definitions.  The corresponding
--     multi-argument _application_ syntax is illustrated by the
--     following "unit tests," which constitute a complete specification
--     -- a truth table -- for the [orb] function: *)
-- 마지막 두 함수에서는 인수가 여러 개인 함수를 Rocq에서 어떻게 정의하는지 볼 수 있다. 다음 단위
-- 테스트는 그런 함수를 여러 인수에 적용하는 문법을 보여 준다. 네 테스트를 모으면 [orb]의 동작을
-- 빠짐없이 기술하는 진리표가 된다.
--
-- Example test_orb1:  (orb true  false) = true.
-- Proof. simpl. reflexivity.  Qed.
-- Example test_orb2:  (orb false false) = false.
-- Proof. simpl. reflexivity.  Qed.
example : orb .false .true = .true := rfl

-- Example test_orb3:  (orb false true)  = true.
-- Proof. simpl. reflexivity.  Qed.
example : orb .true .true = .true := rfl

-- Example test_orb4:  (orb true  true)  = true.
-- Proof. simpl. reflexivity.  Qed.
--
-- (** We can also introduce more familiar and readable infix
--     syntax for the boolean operations we have just defined. The
--     [Notation] command defines a new symbolic notation for an existing
--     definition. *)
-- 방금 정의한 불리언 연산에는 더 익숙하고 읽기 쉬운 중위 표기법을 붙일 수 있다. [Notation] 명령은
-- 이미 있는 정의를 새 기호로 표기하는 방법을 정한다.
--
-- Notation "x && y" := (andb x y).
-- Notation "x || y" := (orb x y).
--
example : orb (orb .false .false) .true = .true := rfl

-- Example test_orb5:  false || false || true = true.
-- Proof. simpl. reflexivity. Qed.
--
-- (** _A note on notation_: In [.v] files, we use square brackets
--     to delimit fragments of Rocq code within comments; this
--     convention, also used by the [rocq doc] documentation tool, keeps
--     them visually separate from the surrounding text.  In the HTML
--     version of the files, these pieces of text appear in a different
--     font (and without the brackets). *)
-- 표기법에 관해 한 가지 짚고 넘어가자. [.v] 파일의 주석에서는 Rocq 코드를 대괄호로 감싸 주변
-- 설명과 구분한다. [rocq doc] 문서화 도구도 같은 규칙을 쓴다. HTML 문서에서는 대괄호를 없애고
-- 글꼴을 달리해 코드를 표시한다.
--
-- (** These examples are also an opportunity to introduce one more
--     feature of Rocq's programming language: conditional expressions... *)
-- 이 예제들로 Rocq 프로그래밍 언어의 또 다른 기능인 조건식을 살펴보자.
--
def negb' (b : MyBool) : MyBool := if b = .true then .false else .true

-- Definition negb' (b:bool) : bool :=
--   if b then false
--   else true.
--
def andb' (b c : MyBool) : MyBool := if b = .true then c else .false

-- Definition andb' (b1:bool) (b2:bool) : bool :=
--   if b1 then b2
--   else false.
--
def orb' (b c : MyBool) : MyBool := if b = .true then .true else c

-- Definition orb' (b1:bool) (b2:bool) : bool :=
--   if b1 then true
--   else b2.
--
-- (** Rocq's conditionals are exactly like those found in any other
--     language, with one small generalization:
-- Rocq의 조건식은 다른 언어의 조건식과 같은 방식으로 동작하되, 한 가지 점에서 더 일반적이다.
--
--     Since the [bool] type is not built in, Rocq actually supports
--     conditional expressions over _any_ inductively defined type with
--     exactly two clauses in its definition.  The guard is considered
--     true if it evaluates to the "constructor" of the first clause of
--     the [Inductive] definition (which happens to be called [true] in
--     this case) and false if it evaluates to the second. *)
-- [bool]은 언어에 내장된 타입이 아니므로, Rocq의 조건식은 귀납적 정의의 절이 정확히 두 개인
-- 타입이라면 어느 것에나 쓸 수 있다. 조건을 계산한 값이 [Inductive] 정의의 첫 번째 절에 나오는
-- 생성자이면 참으로, 두 번째 절의 생성자이면 거짓으로 처리한다. [bool]에서는 첫 번째 생성자의
-- 이름이 마침 [true]다.
--
-- (** For example we can define the following datatype [bw], with
--     two constructors representing black ([b]) and white ([w]) and
--     define a function [invert] that inverts values of this type using
--     a conditional. *)
-- 예를 들어 검정([b])과 흰색([w])을 나타내는 두 생성자로 데이터 타입 [bw]를 정의한 다음,
-- 조건식으로 색을 뒤집는 함수 [invert]를 작성할 수 있다.
--
inductive BW where
  | black | white
  deriving Repr, DecidableEq

-- Inductive bw : Type :=
--   | bw_black
--   | bw_white.
--
def invert : BW → BW
  | .black => .white
  | .white => .black

#eval invert .black
#eval invert .white

-- Definition invert (x: bw) : bw :=
--   if x then bw_white
--   else bw_black.
--
-- Compute (invert bw_black).
-- (* ==> bw_white : bw *)
--
-- Compute (invert bw_white).
-- (* ==> bw_black : bw *)
--
-- (** **** Exercise: 1 star, standard (nandb)
-- **** 연습문제: 별 1개, 표준 (nandb)
--
--     The [Admitted] command can be used as a placeholder for an
--     incomplete proof.  We use it in exercises to indicate the parts
--     that we're leaving for you -- i.e., your job is to replace
--     [Admitted]s with real proofs.
-- [Admitted]는 아직 완성하지 않은 증명의 자리를 표시하는 명령이다. 연습문제에서 [Admitted]로 남겨
-- 둔 자리는 독자가 직접 증명을 작성해 채운다.
--
--     Remove "[Admitted.]" below and complete the definition of the
--     following function; then make sure that the [Example] assertions
--     below can each be verified by Rocq.  (I.e., fill in each proof,
--     following the model of the [orb] tests above, and make sure Rocq
--     accepts it.) The function should return [true] if either or both
--     of its inputs are [false].
-- 아래의 [Admitted.]를 지우고 함수 정의를 완성한 뒤, 이어지는 [Example] 선언을 Rocq가 모두
-- 검증하는지 확인한다. 앞에서 본 [orb] 테스트처럼 각 증명을 작성해 Rocq가 받아들이게 하면 된다. 두
-- 입력 중 하나라도 [false]이면 함수는 [true]를 반환해야 한다.
--
--     Hint: if [simpl] will not simplify the goal in your proof, it's
--     probably because you defined [nandb] without using a [match]
--     expression. Try a different definition of [nandb], or just skip
--     over [simpl] and go directly to [reflexivity]. We'll explain
--     what's happening later in the chapter. *)
-- 힌트: [simpl]로 증명 목표가 단순해지지 않는다면 [nandb]를 [match] 없이 정의했기 때문일 수 있다.
-- [nandb]를 다른 방식으로 정의해 보거나, [simpl]을 건너뛰고 바로 [reflexivity]를 써 보자. 이유는
-- 이 장의 뒤에서 설명한다.
--

/-! ### Exercise: 1 star, standard (nandb) -/
-- ### 연습문제: 별 1개, 표준 (nandb)

def nandb (b1 b2 : MyBool) : MyBool :=
  negb (andb b1 b2)

example : nandb .true .false = .true := rfl
example : nandb .false .false = .true := rfl
example : nandb .false .true = .true := rfl
example : nandb .true .true = .false := rfl

-- Definition nandb (b1:bool) (b2:bool) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_nandb1:               (nandb true false) = true.
-- (* FILL IN HERE *) Admitted.
-- Example test_nandb2:               (nandb false false) = true.
-- (* FILL IN HERE *) Admitted.
-- Example test_nandb3:               (nandb false true) = true.
-- (* FILL IN HERE *) Admitted.
-- Example test_nandb4:               (nandb true true) = false.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (andb3)
-- **** 연습문제: 별 1개, 표준 (andb3)
--
--     Do the same for the [andb3] function below. This function should
--     return [true] when all of its inputs are [true], and [false]
--     otherwise. *)
-- 아래 [andb3]도 같은 방식으로 정의한다. 입력이 모두 [true]일 때 [true]를 반환하고, 그 밖에는
-- [false]를 반환해야 한다.
--

/-! ### Exercise: 1 star, standard (andb3) -/
-- ### 연습문제: 별 1개, 표준 (andb3)

def andb3 (b1 b2 b3 : MyBool) : MyBool :=
  andb b1 (andb b2 b3)

example : andb3 .true .true .true = .true := by rfl
example : andb3 .false .true .true = .false := by rfl
example : andb3 .true .false .true = .false := by rfl
example : andb3 .true .true .false = .false := by rfl

-- Definition andb3 (b1:bool) (b2:bool) (b3:bool) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_andb31:                 (andb3 true true true) = true.
-- (* FILL IN HERE *) Admitted.
-- Example test_andb32:                 (andb3 false true true) = false.
-- (* FILL IN HERE *) Admitted.
-- Example test_andb33:                 (andb3 true false true) = false.
-- (* FILL IN HERE *) Admitted.
-- Example test_andb34:                 (andb3 true true false) = false.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Types *)
-- ** 타입
--
-- (** Every expression in Rocq has a type describing what sort of
--     thing it computes. The [Check] command asks Rocq to print the type
--     of an expression. *)
-- Rocq의 모든 식에는 계산 결과가 어떤 종류의 값인지를 나타내는 타입이 있다. [Check] 명령은 식의
-- 타입을 출력한다.
--
/- Rocq의 Check는 식의 타입을 보여 준다. Lean에서는 #check 뒤에 같은 식을 쓴다. -/
#check MyBool.true
#check negb MyBool.true
#check negb

-- Check true.
-- (* ===> true : bool *)
--
-- (** If the thing after [Check] is followed by a colon and a type
--     declaration, Rocq will verify that the type of the expression
--     matches the given type and signal an error if not. *)
-- [Check]에서 식 뒤에 콜론과 타입을 적으면 Rocq는 식의 타입이 지정한 타입과 일치하는지 확인한다.
-- 일치하지 않으면 오류를 낸다.
--
-- Check true
--   : bool.
-- Check (negb true)
--   : bool.
--
-- (** Functions like [negb] itself are also data values, just like
--     [true] and [false].  Their types are called _function types_, and
--     they are written with arrows. *)
-- [negb] 같은 함수 자체도 [true]나 [false]처럼 데이터 값이다. 함수의 타입은 함수 타입이라고 하며
-- 화살표로 표기한다.
--
-- Check negb
--   : bool -> bool.
--
-- (** The type of [negb], written [bool -> bool] and pronounced
--     "[bool] arrow [bool]," can be read, "Given an input of type
--     [bool], this function produces an output of type [bool]."
--     Similarly, the type of [andb], written [bool -> bool -> bool], can
--     be read, "Given two inputs, each of type [bool], this function
--     produces an output of type [bool]." *)
-- [negb]의 타입은 [bool -> bool]로 쓰고 ‘[bool] 화살표 [bool]’이라고 읽는다. [bool] 타입의 입력을
-- 받아 [bool] 타입의 출력을 낸다는 뜻이다. 마찬가지로 [andb]의 타입 [bool -> bool -> bool]은
-- [bool] 타입의 입력 둘을 받아 [bool] 타입의 출력을 낸다는 뜻으로 읽을 수 있다.
--
-- (* ================================================================= *)
-- (** ** New Types from Old *)
-- ** 기존 타입으로 새 타입 만들기
--
-- (** The types we have defined so far are examples of simple
--     "enumerated types": their definitions explicitly enumerate a
--     finite set of elements, called _constructors_.  Here is a more
--     interesting type definition, [color], where one of the
--     constructors takes an argument: *)
-- 지금까지 정의한 타입은 단순한 열거형이다. 정의에 유한 개의 원소를 하나씩 나열하며 이 원소들을
-- 생성자라고 한다. 이번에는 생성자 하나가 인수를 받는 타입 [color]를 정의해 보자.
--

/-! ## 색 -/

inductive RGB where
  | red | green | blue
  deriving Repr, DecidableEq

-- Inductive rgb : Type :=
--   | red
--   | green
--   | blue.
--

inductive Color where
  | black | white
  | primary (p : RGB)
  deriving Repr, DecidableEq

-- Inductive color : Type :=
--   | black
--   | white
--   | primary (p : rgb).
--
-- (** Let's look at this in a little more detail.
-- 이 정의를 조금 더 자세히 살펴보자.
--
--     An [Inductive] definition does two things:
-- [Inductive] 정의는 두 가지 일을 한다.
--
--     - It introduces a set of new _constructors_. E.g., [red],
--       [primary], [true], [false], [monday], etc. are constructors.
-- - 새 생성자를 도입한다. [red], [primary], [true], [false], [monday] 등이 모두 생성자다.
--
--     - It groups them into a new named type, like [bool], [rgb], or
--       [color].
-- - 생성자들을 [bool], [rgb], [color]처럼 이름을 가진 새 타입으로 묶는다.
--
--     _Constructor expressions_ are formed by applying a constructor
--     to zero or more other constructors or constructor expressions,
--     obeying the declared number and types of the constructor arguments.
--     E.g., these are valid constructor expressions...
-- 생성자 식은 생성자에 다른 생성자나 생성자 식을 0개 이상 적용해 만든다. 생성자를 정의할 때 정한
-- 인수 개수와 타입을 지켜야 한다. 예를 들어 다음은 올바른 생성자 식이다.
--         - [red]
--         - [true]
--         - [primary red]
--         - etc.
--     ...but these are not:
-- 반면 다음 식들은 올바르지 않다.
--         - [red primary]
--         - [true red]
--         - [primary (primary red)]
--         - etc.
-- *)
--
-- (** In particular, the definitions of [rgb] and [color] say
--     which constructor expressions belong to the sets [rgb] and
--     [color]:
-- 특히 [rgb]와 [color]의 정의를 보면 어떤 생성자 식이 각각의 집합 [rgb]와 [color]에 속하는지 알 수
-- 있다.
--
--     - [red], [green], and [blue] belong to the set [rgb];
-- - [red], [green], [blue]는 [rgb]에 속한다.
--     - [black] and [white] belong to the set [color];
-- - [black]과 [white]는 [color]에 속한다.
--     - if [p] is a constructor expression belonging to the set [rgb],
--       then [primary p] ("the constructor [primary] applied to the
--       argument [p]") is a constructor expression belonging to the set
--       [color]; and
-- - [p]가 [rgb]에 속하는 생성자 식이면, [primary]를 [p]에 적용한 생성자 식 [primary p]는 [color]에
-- 속한다.
--     - constructor expressions formed in these ways are the _only_ ones
--       belonging to the sets [rgb] and [color]. *)
-- - [rgb]와 [color]에는 이 방법으로 만든 생성자 식만 속한다.
--
-- (** We can define functions on colors using pattern matching just as
--     we did for [day] and [bool]. *)
-- [day]와 [bool]의 함수를 정의했을 때처럼 색을 다루는 함수도 패턴 매칭으로 정의할 수 있다.
--

def monochrome : Color → MyBool
  | .black => .true
  | .white => .true
  | .primary _ => .false

-- Definition monochrome (c : color) : bool :=
--   match c with
--   | black => true
--   | white => true
--   | primary p => false
--   end.
--
-- (** Since the [primary] constructor takes an argument, a pattern
--     matching [primary] should include either a variable, as we just
--     did (note that we can choose its name freely), or a constant of
--     appropriate type (as below). *)
-- [primary] 생성자는 인수를 하나 받으므로, [primary]와 일치하는 패턴에는 방금처럼 변수 하나를
-- 적거나 아래처럼 타입에 맞는 상수를 적어야 한다. 변수 이름은 자유롭게 정할 수 있다.
--

def isred : Color → MyBool
  | .primary .red => .true
  | _ => .false

-- Definition isred (c : color) : bool :=
--   match c with
--   | black => false
--   | white => false
--   | primary red => true
--   | primary _ => false
--   end.
--
-- (** The pattern "[primary _]" here is shorthand for "the constructor
--     [primary] applied to any [rgb] constructor except [red]." *)
-- 여기서 [primary _]는 [red]를 제외한 임의의 [rgb] 생성자에 [primary]를 적용한 경우를 가리킨다.
--
-- (** (The wildcard pattern [_] has the same effect as the dummy
--     pattern variable [p] in the definition of [monochrome].) *)
-- 와일드카드 [_]는 [monochrome]을 정의할 때 쓰지 않는 값에 이름만 붙인 패턴 변수 [p]와 같은 역할을
-- 한다.
--
-- (* ================================================================= *)
-- (** ** Modules *)
-- ** 모듈
--
-- (** Rocq provides a _module system_ to aid in organizing large
--     developments.  We won't need most of its features, but one is
--     useful here: If we enclose a collection of declarations between
--     [Module X] and [End X] markers, then, in the remainder of the file
--     after the [End], these definitions are referred to by names like
--     [X.foo] instead of just [foo].  We will use this feature to limit
--     the scope of definitions, so that we are free to reuse names. *)
-- Rocq의 모듈 시스템은 규모가 큰 개발을 체계화하는 데 쓰인다. 여기서는 그 기능 가운데 하나만
-- 있으면 된다. 여러 선언을 [Module X]와 [End X] 사이에 넣으면 [End] 뒤에서 해당 선언을 가리킬 때
-- [foo] 대신 [X.foo]라고 쓴다. 정의의 유효 범위를 이렇게 제한하면 다른 곳에서 같은 이름을 다시 쓸
-- 수 있다.
--

namespace Playground

-- Module Playground.
def foo : RGB := .blue

--   Definition foo : rgb := blue.
-- End Playground.
--

end Playground

def foo : Bool := true

-- Definition foo : bool := true.
--
#check (Playground.foo : RGB)
#check (foo : Bool)

-- Check Playground.foo : rgb.
-- Check foo : bool.
--
-- (* ================================================================= *)
-- (** ** Tuples *)
-- ** 튜플
--

namespace TuplePlayground

-- Module TuplePlayground.
--
-- (** A single constructor with multiple parameters can be used
--     to create a tuple type. As an example, consider representing
--     the four bits in a nybble (half a byte). We first define
--     a datatype [bit] that resembles [bool] (using the
--     constructors [B0] and [B1] for the two possible bit values)
--     and then define the datatype [nybble], which is essentially
--     a tuple of four bits. *)
-- 인수를 여러 개 받는 생성자 하나로 튜플 타입을 만들 수 있다. 예를 들어 반 바이트에 해당하는
-- 니블(nybble)의 네 비트를 표현해 보자. 먼저 [bool]과 비슷한 [bit] 타입을 정의하고 비트의 두 값에
-- 각각 [B0]와 [B1]이라는 생성자를 붙인다. 그다음 네 비트를 튜플 하나로 묶는 타입 [nybble]을
-- 정의한다.
--

inductive Bit where
  | B1 | B0
  deriving Repr, DecidableEq

-- Inductive bit : Type :=
--   | B1
--   | B0.
--

inductive Nybble where
  | bits (a b c d : Bit)
  deriving Repr, DecidableEq

-- Inductive nybble : Type :=
--   | bits (b0 b1 b2 b3 : bit).
--
#check (Nybble.bits .B1 .B0 .B1 .B0 : Nybble)

-- Check (bits B1 B0 B1 B0)
--   : nybble.
--
-- (** The [bits] constructor acts as a wrapper for its contents.
--     Unwrapping can be done by pattern-matching, as in the [all_zero]
--     function below, which tests a nybble to see if all its bits are
--     [B0]. *)
-- [bits] 생성자는 그 안에 들어 있는 값을 한데 묶는다. 패턴 매칭으로 묶음을 풀 수 있다. 아래
-- [all_zero] 함수는 이 방법으로 니블의 네 비트가 모두 [B0]인지 확인한다.
--

def allZero : Nybble → Bool
  | .bits .B0 .B0 .B0 .B0 => true
  | _ => false

#eval allZero (.bits .B1 .B0 .B1 .B0)
#eval allZero (.bits .B0 .B0 .B0 .B0)

end TuplePlayground

-- Definition all_zero (nb : nybble) : bool :=
--   match nb with
--   | (bits B0 B0 B0 B0) => true
--   | (bits _ _ _ _) => false
--   end.
--
-- (** (The underscore (_) here is a _wildcard pattern_, which avoids
--     inventing variable names that will not be used.) *)
-- 여기서 밑줄(_)은 와일드카드 패턴이다. 나중에 쓰지 않을 값에 이름을 붙이지 않아도 된다.
--
-- Compute (all_zero (bits B1 B0 B1 B0)).
-- (* ===> false : bool *)
-- Compute (all_zero (bits B0 B0 B0 B0)).
-- (* ===> true : bool *)
--
-- End TuplePlayground.
--
-- (* ================================================================= *)
-- (** ** Numbers *)
-- ** 수
--
-- (** We put this section in a module so that our own definition of
--     natural numbers does not interfere with the one from the
--     standard library.  In the rest of the book, we'll want to use
--     the standard library's. *)
-- 이 절을 모듈 속에 두면 직접 정의하는 자연수 타입과 표준 라이브러리의 자연수 타입이 충돌하지
-- 않는다. 이 절이 끝나면 표준 라이브러리의 타입을 사용한다.
--

/-! ## 자연수 -/

namespace NatPlayground

-- Module NatPlayground.
--
-- (** All the types we have defined so far -- both "enumerated
--     types" such as [day], [bool], and [bit] and tuple types such as
--     [nybble] built from them -- are finite.  The natural numbers, on
--     the other hand, are an infinite set, so we'll need to use a
--     slightly richer form of type declaration to represent them.
-- 지금까지 정의한 [day], [bool], [bit] 같은 열거형과 이들로 만든 [nybble] 같은 튜플 타입은 모두
-- 유한하다. 자연수는 무한한 집합이므로 조금 더 표현력 있는 타입 선언이 필요하다.
--
--     There are many representations of numbers to choose from. You are
--     certainly familiar with decimal notation (base 10), using the
--     digits 0 through 9, for example, to form the number 123. You may
--     very likely also have encountered hexadecimal notation (base 16),
--     in which the same number is represented as 7B, or octal (base 8),
--     where it is 173, or binary (base 2), where it is 1111011. Using an
--     enumerated type to represent digits, we could use any of these as
--     our representation natural numbers. Indeed, there are
--     circumstances where each of these choices would be useful.
-- 수를 표기하는 방법은 여러 가지다. 익숙한 십진법은 0부터 9까지의 숫자로 123 같은 수를 쓴다. 같은
-- 수도 십육진법에서는 7B, 팔진법에서는 173, 이진법에서는 1111011이다. 자릿값에 쓰는 숫자들을
-- 열거형으로 정의하면 어느 진법으로든 자연수를 표현할 수 있다. 각각의 방식이 유용한 상황도 있다.
--
--     The binary representation is valuable in computer hardware because
--     the digits can be represented with just two distinct voltage
--     levels, resulting in simple circuitry. Analogously, we wish here
--     to choose a representation that makes _proofs_ simpler.
-- 컴퓨터 하드웨어는 두 가지 전압만으로 이진법의 각 자릿값을 구분할 수 있어 회로를 단순하게 만들 수
-- 있다. 여기서는 마찬가지로 증명을 단순하게 만드는 표현을 선택하려 한다.
--
--     In fact, there is a representation of numbers that is even simpler
--     than binary, namely unary (base 1), in which only a single digit
--     is used -- as our forebears might have done to count days by
--     making scratches on the walls of their caves. To represent unary
--     numbers with a Rocq datatype, we use two constructors. The
--     capital-letter [O] constructor represents zero. The [S]
--     constructor can be applied to the representation of the natural
--     number [n], yielding the representation of [n+1], where [S] stands for
--     "successor" (or "scratch").  Here is the complete datatype
--     definition: *)
-- 이진법보다 더 단순한 표기도 있다. 단항 표기법(일진법)은 기호 하나를 반복한다. 옛사람이 동굴 벽에
-- 금을 하나씩 그어 날짜를 세던 방식과 비슷하다. 이를 Rocq의 데이터 타입으로 나타낼 때는 두
-- 생성자를 쓴다. 대문자 [O]는 0을 나타낸다. 자연수 [n]의 표현에 [S]를 적용하면 [n+1]의 표현을
-- 얻는다. [S]는 ‘다음 수(successor)’의 첫 글자다. 벽에 그은 금(scratch)을 떠올려도 좋다. 전체
-- 정의는 다음과 같다.
--

inductive MyNat where
  | O
  | S (n : MyNat)
  deriving Repr, DecidableEq

open MyNat

-- Inductive nat : Type :=
--   | O
--   | S (n : nat).
--
-- (** With this definition, 0 is represented by [O], 1 by [S O],
--     2 by [S (S O)], and so on. *)
-- 이 정의에서 0은 [O], 1은 [S O], 2는 [S (S O)]로 표현한다. 그 뒤의 수도 같은 방식으로 쓴다.
--
-- (** Informally, the clauses of the definition can be read:
-- 정의의 각 절은 다음과 같이 읽을 수 있다.
--       - [O] is a natural number (remember this is the letter "[O],"
--         not the numeral "[0]").
-- - [O]는 자연수다. 숫자 [0]과 글자 [O]를 구별하자.
--       - [S] can be put in front of a natural number to yield another
--         one -- i.e., if [n] is a natural number, then [S n] is too. *)
-- - 자연수 앞에 [S]를 붙이면 또 다른 자연수가 된다. 곧 [n]이 자연수이면 [S n]도 자연수다.
--
-- (** Again, let's look at this a bit more closely.  The definition
--     of [nat] says how expressions in the set [nat] can be built:
-- 좀 더 자세히 보면 [nat]의 정의는 집합 [nat]에 속하는 식을 만드는 방법을 정한다.
--
--     - the constructor expression [O] belongs to the set [nat];
-- - 생성자 식 [O]는 [nat]에 속한다.
--     - if [n] is a constructor expression belonging to the set [nat],
--       then [S n] is also a constructor expression belonging to the set
--       [nat]; and
-- - [n]이 [nat]에 속하는 생성자 식이면 [S n]도 [nat]에 속하는 생성자 식이다.
--     - constructor expressions formed in these two ways are the only
--       ones belonging to the set [nat]. *)
-- - [nat]에는 이 두 가지 방법으로 만든 생성자 식만 속한다.
--
-- (** These conditions are the precise force of the [Inductive]
--     declaration that we gave to Rocq.  They imply that the constructor
--     expression [O], the constructor expression [S O], the constructor
--     expression [S (S O)], the constructor expression [S (S (S O))],
--     and so on all belong to the set [nat], while other constructor
--     expressions like [true], [andb true false], [S (S false)], and
--     [O (O (O S))] do not.
-- 이 조건들이 방금 작성한 [Inductive] 선언의 정확한 의미다. [O], [S O], [S (S O)], [S (S (S O))]
-- 등은 모두 [nat]에 속한다. 반면 [true], [andb true false], [S (S false)], [O (O (O S))] 같은 식은
-- [nat]에 속하지 않는다.
--
--     A critical point here is that what we've done so far is just to
--     define a _representation_ of numbers: a way of writing them down.
--     The names [O] and [S] are arbitrary, and at this point they have
--     no special meaning -- they are just two different marks that we
--     can use to write down numbers, together with a rule that says any
--     [nat] will be written as some string of [S] marks followed by an
--     [O].  If we like, we can write essentially the same definition
--     this way: *)
-- 지금까지 정의한 것은 수를 적는 방법, 즉 수의 표현이다. [O]와 [S]라는 이름은 임의로 정했으며 아직
-- 특별한 의미가 없다. 두 기호와 규칙 하나가 있을 뿐이다. [nat] 값은 [S]를 0개 이상 쓰고 마지막에
-- [O]를 붙여 적는다. 이름을 바꾸어 다음처럼 써도 본질은 같다.
--

inductive OtherNat where
  | stop
  | tick (foo : OtherNat)

-- Inductive otherNat : Type :=
--   | stop
--   | tick (foo : otherNat).
--
-- (** The _interpretation_ of these marks arises from how we use them to
--     compute. *)
-- 이 기호에 의미를 부여하는 것은 기호를 사용해 계산하는 방식이다.
--
-- (** We can do this by writing functions that pattern match on
--     representations of natural numbers just as we did above with
--     booleans and days -- for example, here is the predecessor
--     function: *)
-- 앞에서 불리언과 요일을 다뤘듯 자연수의 표현에 패턴 매칭하는 함수를 작성해 보자. 예를 들어 다음
-- 함수는 바로 앞 수를 구한다.
--

def pred : MyNat → MyNat
  | O => O
  | S n => n

-- Definition pred (n : nat) : nat :=
--   match n with
--   | O => O
--   | S n' => n'
--   end.
--
-- (** The second branch can be read: "if [n] has the form [S n']
--     for some [n'], then return [n']."  *)
-- 두 번째 분기는 “[n]이 어떤 [n']에 대해 [S n'] 꼴이면 [n']을 반환한다”라고 읽는다.
--
-- (** The following [End] command closes the current module, so
--     [nat] will refer back to the type from the standard library. *)
-- 다음 [End] 명령은 현재 모듈을 닫는다. 이제 [nat]는 다시 표준 라이브러리의 타입을 가리킨다.
--
-- End NatPlayground.
--
-- (** Because natural numbers are such a pervasive kind of data,
--     Rocq does provide a tiny bit of built-in magic for parsing and
--     printing them: ordinary decimal numerals can be used as an
--     alternative to the "unary" notation defined by the constructors
--     [S] and [O].  Rocq prints numbers in decimal form by default: *)
-- 자연수는 아주 흔히 쓰이므로 Rocq는 자연수를 읽고 출력할 때 조금 편의를 제공한다. 생성자 [S]와
-- [O]를 쓰는 단항 표기 대신 보통의 십진 숫자를 쓸 수 있다. Rocq도 기본적으로 자연수를 십진법으로
-- 출력한다.
--
#check S (S (S (S O)))

-- Check (S (S (S (S O)))).
-- (* ===> 4 : nat *)
--
def minustwo : Nat → Nat
  | 0 | 1 => 0
  | n + 2 => n

#eval minustwo 4
#check minustwo

-- Definition minustwo (n : nat) : nat :=
--   match n with
--   | O => O
--   | S O => O
--   | S (S n') => n'
--   end.
--
-- Compute (minustwo 4).
-- (* ===> 2 : nat *)
--
-- (** The constructor [S] has the type [nat -> nat], just like functions
--     such as [pred] and [minustwo]: *)
-- 생성자 [S]의 타입은 [pred], [minustwo] 같은 함수와 마찬가지로 [nat -> nat]이다.
--
#check (S : MyNat → MyNat)
#check (pred : MyNat → MyNat)

-- Check S        : nat -> nat.
-- Check pred     : nat -> nat.
-- Check minustwo : nat -> nat.
--
-- (** These are all things that can be applied to a number to yield a
--     number.  However, there is a fundamental difference between [S]
--     and the other two: functions like [pred] and [minustwo] are
--     defined by giving _computation rules_ -- e.g., the definition of
--     [pred] says that [pred 2] can be simplified to [1] -- while the
--     definition of [S] has no such behavior attached.  Although it is
--     _like_ a function in the sense that it can be applied to an
--     argument, it does not _do_ anything at all!  It is just a way of
--     writing down numbers.
-- 셋 다 수에 적용하면 수를 얻는다. 하지만 [S]와 나머지 둘 사이에는 근본적인 차이가 있다. [pred]나
-- [minustwo]를 정의할 때는 계산 규칙을 준다. 예를 들어 [pred]의 정의에 따라 [pred 2]는 [1]로
-- 줄어든다. [S]에는 그런 동작이 따로 없다. 인수를 받는다는 점에서는 함수와 비슷하지만 그 자체로
-- 수행하는 계산은 없다. 수를 적는 방법일 뿐이다.
--
--     Think about standard decimal numerals: the numeral [1] is not a
--     computation; it's a piece of data.  When we write [111] to mean
--     the number one hundred and eleven, we are using [1], three times,
--     to write down a concrete representation of a number.
-- 일반적인 십진 표기를 생각해 보자. 숫자 [1]은 데이터다. 백십일을 뜻하는 [111]을 쓸 때는 [1]을 세
-- 번 적어 한 수의 구체적인 표현을 만든다.
--
--     Let's go on and define some more functions over numbers.
-- 이제 수를 다루는 함수를 몇 가지 더 정의해 보자.
--
--     For most interesting computations involving numbers, simple
--     pattern matching is not enough: we also need recursion.  For
--     example, to check that a number [n] is even, we may need to
--     recursively check whether [n-2] is even.  Such functions are
--     introduced with the keyword [Fixpoint] instead of [Definition]. *)
-- 수에 관한 계산은 대개 단순한 패턴 매칭만으로는 부족해 재귀를 함께 써야 한다. 예를 들어 [n]이
-- 짝수인지 확인하려면 [n-2]가 짝수인지 재귀적으로 확인해야 할 수 있다. 이런 함수는 [Definition]
-- 대신 [Fixpoint]로 정의한다.
--
-- Fixpoint even (n:nat) : bool :=
--   match n with
--   | O        => true
--   | S O      => false
--   | S (S n') => even n'
--   end.
--
-- (** We could define [odd] by a similar [Fixpoint] declaration, but
--     here is a simpler way: *)
-- [odd]도 비슷한 [Fixpoint] 선언으로 정의할 수 있지만 더 간단한 방법이 있다.
--
-- Definition odd (n:nat) : bool :=
--   negb (even n).
--
-- Example test_odd1:    odd 1 = true.
-- Proof. simpl. reflexivity.  Qed.
-- Example test_odd2:    odd 4 = false.
-- Proof. simpl. reflexivity.  Qed.
--
-- (** (You may notice if you step through these proofs that
--     [simpl] actually has no effect on the goal -- all of the work is
--     done by [reflexivity].  We'll discuss why shortly.)
-- 이 증명들을 한 단계씩 실행해 보면 [simpl]은 목표를 바꾸지 않고 [reflexivity]가 증명을 모두
-- 끝낸다. 이유는 잠시 뒤에 살펴본다.
--
--     Naturally, we can also define multi-argument functions by
--     recursion.  *)
-- 인수가 여러 개인 함수도 재귀로 정의할 수 있다.
--
-- Module NatPlayground2.
--

def plus : MyNat → MyNat → MyNat
  | O, m => m
  | S n, m => S (plus n m)

-- Fixpoint plus (n : nat) (m : nat) : nat :=
--   match n with
--   | O => m
--   | S n' => S (plus n' m)
--   end.
--
-- (** Adding three to two gives us five (whew!): *)
-- 3에 2를 더하면 다행히도 5가 나온다.
--
#eval plus (S (S (S O))) (S (S O))

-- Compute (plus 3 2).
-- (* ===> 5 : nat *)
--
-- (** The steps of simplification that Rocq performs here can be
--     visualized as follows: *)
-- Rocq가 여기서 식을 단순화하는 과정을 한 단계씩 펼쳐 보면 다음과 같다.
--
-- (*      [plus 3 2]
--    i.e. [plus (S (S (S O))) (S (S O))]
--     ==> [S (plus (S (S O)) (S (S O)))]
--           by the second clause of the [match]
--     ==> [S (S (plus (S O) (S (S O))))]
--           by the second clause of the [match]
--     ==> [S (S (S (plus O (S (S O)))))]
--           by the second clause of the [match]
--     ==> [S (S (S (S (S O))))]
--           by the first clause of the [match]
--    i.e. [5]  *)
-- [match]의 두 번째 절에 따라 ==> [S (S (plus (S O) (S (S O))))], 다시 두 번째 절에 따라 ==>
-- [S (S (S (plus O (S (S O)))))], 다시 두 번째 절에 따라 ==> [S (S (S (S (S O))))], 마지막으로
-- [match]의 첫 번째 절을 적용한다. 결과는 [5]다.
--
-- (** As a notational convenience, if two or more arguments have
--     the same type, they can be grouped together.  In the following
--     definition, [(n m : nat)] means just the same as if we had written
--     [(n : nat) (m : nat)]. *)
-- 타입이 같은 인수 둘 이상은 묶어서 표기할 수 있다. 다음 정의에서 [(n m : nat)]은
-- [(n : nat) (m : nat)]과 같은 뜻이다.
--

def mult : MyNat → MyNat → MyNat
  | O, _ => O
  | S n, m => plus m (mult n m)

-- Fixpoint mult (n m : nat) : nat :=
--   match n with
--   | O => O
--   | S n' => plus m (mult n' m)
--   end.
--
private def three : MyNat := S (S (S O))

example : mult three three = plus three (plus three three) := rfl

-- Example test_mult1: (mult 3 3) = 9.
-- Proof. simpl. reflexivity.  Qed.
--
-- (** We can match two expressions at once by putting a comma
--     between them: *)
-- 두 식 사이에 쉼표를 넣으면 한 번에 두 식을 패턴 매칭할 수 있다.
--

def minus : MyNat → MyNat → MyNat
  | O, _ => O
  | n, O => n
  | S n, S m => minus n m

example : plus (S (S O)) (S O) = S (S (S O)) := rfl

end NatPlayground

/-! 여기부터는 Lean 내장 `Nat`과 `Bool`을 쓴다. -/

def even : Nat → Bool
  | 0 => true
  | 1 => false
  | n + 2 => even n

/- 원문의 test_odd1과 test_odd2는 아래 odd 정의를 계산하면 확인할 수 있다. -/

def odd (n : Nat) : Bool := !(even n)

-- Fixpoint minus (n m:nat) : nat :=
--   match n, m with
--   | O   , _    => O
--   | S _ , O    => n
--   | S n', S m' => minus n' m'
--   end.
--
-- End NatPlayground2.
--

def exp (base : Nat) : Nat → Nat
  | 0 => 1
  | p + 1 => base * exp base p

example : odd 1 = true := rfl
example : odd 4 = false := rfl

-- Fixpoint exp (base power : nat) : nat :=
--   match power with
--   | O => S O
--   | S p => mult base (exp base p)
--   end.
--
-- (** **** Exercise: 1 star, standard (factorial)
-- **** 연습문제: 별 1개, 표준 (factorial)
--
--     Recall the standard mathematical factorial function:
-- 수학에서 쓰는 팩토리얼 함수의 정의를 떠올려 보자.
--
--        factorial(0)  =  1
--        factorial(n)  =  n * factorial(n-1)     (if n>0)
--
--     Translate this into Rocq.
-- 이 정의를 Rocq로 옮긴다.
--
--     Hint: Make sure you put a [:=] between the header we've provided
--     and your definition.  If you see an error like "The reference
--     factorial was not found in the current environment," it means
--     you've forgotten the [:=]. *)
-- 힌트: 주어진 함수 선언부와 직접 작성한 정의 사이에 [:=]를 넣는다. “The reference factorial was
-- not found in the current environment”라는 오류가 나오면 [:=]를 빠뜨린 것이다.
--

/-! ### Exercise: 1 star, standard (factorial) -/
-- ### 연습문제: 별 1개, 표준 (factorial)

def factorial (n : Nat) : Nat :=
  if n = 0 then 1
  else n * (factorial (n - 1))

example : factorial 3 = 6 := by simp [factorial]
example : factorial 5 = 10 * 12 := by simp [factorial]

-- Fixpoint factorial (n:nat) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example test_factorial1:          (factorial 3) = 6.
-- (* FILL IN HERE *) Admitted.
-- Example test_factorial2:          (factorial 5) = (mult 10 12).
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Again, we can make numerical expressions easier to read and write
--     by introducing notations for addition, subtraction, and
--     multiplication. *)
-- 덧셈, 뺄셈, 곱셈에도 표기법을 도입하면 수식을 읽고 쓰기 쉬워진다.
--
-- Notation "x + y" := (plus x y)
--                        (at level 50, left associativity)
--                        : nat_scope.
-- Notation "x - y" := (minus x y)
--                        (at level 50, left associativity)
--                        : nat_scope.
-- Notation "x * y" := (mult x y)
--                        (at level 40, left associativity)
--                        : nat_scope.
--
#check ((0 + 1) + 1 : Nat)

-- Check ((0 + 1) + 1) : nat.
--
-- (** (The [level], [associativity], and [nat_scope] annotations
--     control how these notations are treated by Rocq's parser.  The
--     details are not important for present purposes, but interested
--     readers can check out the "More on Notation" section at the end of
--     this chapter.)
-- [level], [associativity], [nat_scope]는 Rocq의 파서가 이 표기들을 어떻게 해석하는지 지정한다.
-- 지금은 자세히 알 필요가 없지만, 궁금하다면 이 장 뒤쪽의 ‘표기법 더 살펴보기’를 참고한다.
--
--     Note that these declarations do not change the definitions we've
--     already made: they are simply instructions to Rocq's parser to
--     accept [x + y] in place of [plus x y] and, conversely, to its
--     pretty-printer to display [plus x y] as [x + y]. *)
-- 이 선언들로 이미 작성한 정의가 바뀌지는 않는다. 파서에는 [plus x y] 대신 [x + y]도 받아들이라고
-- 알려 주고, 거꾸로 출력기에는 [plus x y]를 [x + y]로 표시하라고 알려 줄 뿐이다.
--
-- (** When we say that Rocq comes with almost nothing built-in, we really
--     mean it: even testing equality is a user-defined operation!
--     Here is a function [eqb] that tests natural numbers for
--     [eq]uality, yielding a [b]oolean.  Note the use of nested
--     [match]es -- we could also have used a simultaneous match, as
--     in [minus]. *)
-- Rocq의 내장 기능이 거의 없다는 말은 과장이 아니다. 두 수가 같은지 확인하는 연산조차 사용자가
-- 정의한다. 아래 [eqb]는 자연수가 같은지([eq]uality) 판정해 불리언([b]oolean)을 반환한다. 여기서는
-- [match]를 중첩했지만 [minus]처럼 두 값을 한꺼번에 패턴 매칭해도 된다.
--

def eqb : Nat → Nat → Bool
  | 0, 0 => true
  | 0, _ + 1 => false
  | _ + 1, 0 => false
  | n + 1, m + 1 => eqb n m

-- Fixpoint eqb (n m : nat) : bool :=
--   match n with
--   | O => match m with
--          | O => true
--          | S m' => false
--          end
--   | S n' => match m with
--             | O => false
--             | S m' => eqb n' m'
--             end
--   end.
--
-- (** Similarly, the [leb] function tests whether its first argument is
--     less than or equal to its second argument, yielding a boolean. *)
-- 마찬가지로 [leb]는 첫 번째 인수가 두 번째 인수보다 작거나 같은지를 불리언으로 반환한다.
--

def leb : Nat → Nat → Bool
  | 0, _ => true
  | _ + 1, 0 => false
  | n + 1, m + 1 => leb n m

-- Fixpoint leb (n m : nat) : bool :=
--   match n with
--   | O => true
--   | S n' =>
--       match m with
--       | O => false
--       | S m' => leb n' m'
--       end
--   end.
--
example : leb 2 2 = true := rfl

-- Example test_leb1:                leb 2 2 = true.
-- Proof. simpl. reflexivity.  Qed.
example : leb 2 4 = true := rfl

-- Example test_leb2:                leb 2 4 = true.
-- Proof. simpl. reflexivity.  Qed.
example : leb 4 2 = false := rfl

-- Example test_leb3:                leb 4 2 = false.
-- Proof. simpl. reflexivity.  Qed.
--
-- (** We'll be using these (especially [eqb]) a lot, so let's give
--     them infix notations. *)
-- 앞으로 이 함수들, 특히 [eqb]를 자주 쓰므로 중위 표기를 붙여 두자.
--
-- Notation "x =? y" := (eqb x y) (at level 70) : nat_scope.
-- Notation "x <=? y" := (leb x y) (at level 70) : nat_scope.
--
-- Example test_leb3': (4 <=? 2) = false.
-- Proof. simpl. reflexivity.  Qed.
--
-- (** We now have two symbols that both look like equality: [=]
--     and [=?].  We'll have much more to say about their differences and
--     similarities later. For now, the main thing to notice is that
--     [x = y] is a logical _claim_ -- a "proposition" -- that we can try to
--     prove, while [x =? y] is a boolean _expression_ whose value (either
--     [true] or [false]) we can compute. *)
-- 등호처럼 보이는 기호가 이제 [=]와 [=?] 두 개다. 둘의 공통점과 차이는 나중에 자세히 다룬다.
-- 지금은 [x = y]가 증명을 시도할 수 있는 논리적 주장, 즉 명제라는 점을 기억하자. [x =? y]는
-- 계산하면 [true] 또는 [false]가 나오는 불리언 식이다.
--
-- (** **** Exercise: 1 star, standard (ltb)
-- **** 연습문제: 별 1개, 표준 (ltb)
--
--     Fill in the definition of an [ltb] function that tests natural
--     numbers for [l]ess-[t]han, yielding a [b]oolean.
-- 자연수 하나가 다른 자연수보다 작은지([l]ess-[t]han) 확인해 불리언([b]oolean)을 반환하는 함수
-- [ltb]의 정의를 완성한다.
--
--     Hint: Instead of making up a new [Fixpoint] for
--     this one, define it in terms of a previously defined
--     function.  It can be done with just one previously defined
--     function, but you can use two if you want. *)
-- 힌트: 새 [Fixpoint]를 작성하는 대신 앞에서 정의한 함수를 사용한다. 함수 하나면 충분하지만 두
-- 개를 써도 된다.
--

/-! ### Exercise: 1 star, standard (ltb) -/
-- ### 연습문제: 별 1개, 표준 (ltb)

def ltb (n m : Nat) : Bool :=
    if eqb n m then false
    else leb n m

example : ltb 2 2 = false := rfl
example : ltb 2 4 = true := rfl
example : ltb 4 2 = false := rfl

-- Definition ltb (n m : nat) : bool
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Notation "x <? y" := (ltb x y) (at level 70) : nat_scope.
--
-- Example test_ltb1:             (ltb 2 2) = false.
-- (* FILL IN HERE *) Admitted.
-- Example test_ltb2:             (ltb 2 4) = true.
-- (* FILL IN HERE *) Admitted.
-- Example test_ltb3:             (ltb 4 2) = false.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Proof by Simplification *)
-- * 단순화로 증명하기
--
-- (** Now that we've looked at a few datatypes and functions,
--     let's turn to stating and proving properties of their behavior.
-- 데이터 타입과 함수를 몇 가지 살펴보았으니, 이제 이들이 어떻게 동작하는지 명제로 표현하고 증명해
-- 보자.
--
--     Actually, we've already started doing this: each [Example] in the
--     previous sections made a precise claim about the behavior of some
--     function on some particular inputs.  The proofs of these claims
--     were always the same: use [simpl] to simplify both sides of the
--     equation, then use [reflexivity] to check that both sides contain
--     identical values.
-- 사실 앞에서 이미 시작했다. 앞 절의 [Example]은 모두 특정 입력에서 함수가 어떻게 동작하는지
-- 정확한 주장을 담고 있다. 증명 방법도 같았다. [simpl]로 등식의 양변을 단순화하고, [reflexivity]로
-- 양변에 같은 값이 남았는지 확인했다.
--  *)
example : 1 + 1 = 2 := rfl

-- Example plus_1_1 : 1 + 1 = 2.
-- Proof. simpl. reflexivity. Qed.
--
-- (**   The same sort of "proof by simplification" can also be used to
--     establish more interesting properties.  For example, the
--     fact that [0] is a "neutral element" for [+] on the left can be
--     proved just by observing that [0 + n] reduces to [n] no matter
--     what [n] is -- a fact that can be read off directly from the
--     definition of [plus]. *)
-- 이런 방식으로 좀 더 흥미로운 성질도 증명할 수 있다. 예를 들어 [0]이 [+]의 왼쪽 항등원이라는
-- 사실은 [n]이 무엇이든 [0 + n]이 [n]으로 줄어든다는 점에서 바로 따른다. 이는 [plus]의 정의만 봐도
-- 알 수 있다.
--

/-! ## 단순화와 재작성으로 증명하기 -/

theorem plus_O_n (n : Nat) : 0 + n = n := by
  simp

-- Theorem plus_O_n : forall n : nat, 0 + n = n.
-- Proof.
--   intros n. simpl. reflexivity.  Qed.
--
-- (** (You may notice that the above statement looks different if
--     you look at the [.v] file in your IDE than it does if you view the
--     HTML rendition in your browser. In [.v] files, we write the
--     universal quantifier [forall] using the reserved identifier
--     "forall."  When the [.v] files are converted to HTML, this gets
--     transformed into the standard upside-down-A symbol.)
-- IDE에서 [.v] 파일을 볼 때와 브라우저에서 HTML 문서를 볼 때 위 명제의 표기가 다를 수 있다. [.v]
-- 파일에서는 전칭 양화사 [forall]를 예약어 forall로 쓰고, 문서를 HTML로 바꿀 때는 표준 기호인
-- 뒤집힌 A로 표시한다.
--
--     This is a good place to mention that [reflexivity] is a bit more
--     powerful than we have suggested. In the examples we have seen,
--     the calls to [simpl] were actually not required because
--     [reflexivity] will do some simplification automatically when
--     checking that two sides are equal; [simpl] was just added so that
--     we could see the intermediate state, after simplification but
--     before finishing the proof.  Here is a shorter proof: *)
-- 사실 [reflexivity]는 지금까지 설명한 것보다 조금 더 많은 일을 한다. 양변이 같은지 확인하면서
-- 어느 정도는 스스로 단순화하므로 앞의 예제에서는 [simpl]이 필요하지 않았다. [simpl]을 넣은 것은
-- 단순화를 마치고 증명을 끝내기 전의 중간 상태를 보여 주기 위해서다. 더 짧게 증명하면 다음과 같다.
--
theorem plus_O_n' (n : Nat) : 0 + n = n := Nat.zero_add n

-- Theorem plus_O_n' : forall n : nat, 0 + n = n.
-- Proof.
--   intros n. reflexivity. Qed.
--
-- (** Moreover, it is useful to know that [reflexivity] does
--     somewhat _more_ simplification than [simpl] does -- for example,
--     it tries "unfolding" defined terms, replacing them with their
--     right-hand sides.  The reason for this difference is that, if
--     reflexivity succeeds, the whole goal is finished and we don't need
--     to look at whatever expanded expressions [reflexivity] has created
--     by all this simplification and unfolding; by contrast, [simpl] is
--     used in situations where we may have to read and understand the
--     new goal that it creates, so we would not want it blindly
--     expanding definitions and leaving the goal in a messy state.
-- [reflexivity]는 [simpl]보다 더 많이 단순화하기도 한다. 예를 들어 정의한 항을 정의의 우변으로
-- 바꾸는 ‘펼치기’를 시도한다. [reflexivity]가 성공하면 목표가 사라지므로 이렇게 확장된 식을 읽을
-- 필요가 없다. 반대로 [simpl]로 만든 새 목표는 직접 읽고 이해해야 할 수 있다. 이때 무턱대고 정의를
-- 펼치면 남은 목표가 읽기 어려워진다.
--
--     The form of the theorem we just stated and its proof are almost
--     exactly the same as the simpler examples we saw earlier; there are
--     just a few differences.
-- 방금 적은 정리와 증명은 앞의 간단한 예제들과 형태가 거의 같다. 몇 가지 달라진 점을 살펴보자.
--
--     First, we've used the keyword [Theorem] instead of [Example].
--     This difference is just a matter of style; the keywords
--     [Example] and [Theorem] (and a few others, including [Lemma],
--     [Fact], and [Remark]) mean pretty much the same thing to Rocq.
-- 첫째, [Example] 대신 [Theorem]을 썼다. 이는 작성 관례의 차이다. Rocq에서 [Example]과 [Theorem]은
-- [Lemma], [Fact], [Remark] 등과 마찬가지로 사실상 같은 역할을 한다.
--
--     Second, we've added the quantifier [forall n:nat], so that our
--     theorem talks about _all_ natural numbers [n].  Informally, to
--     prove theorems of this form, we generally start by saying "Suppose
--     [n] is some number..."  Formally, this is achieved in the proof by
--     [intros n], which moves [n] from the quantifier in the goal to a
--     _context_ of current assumptions.
-- 둘째, [forall n:nat]를 넣어 모든 자연수 [n]에 대해 성립하는 정리를 만들었다. 이런 정리를 말로
-- 증명할 때는 보통 “[n]을 임의의 자연수라고 하자”로 시작한다. 형식 증명에서는 [intros n]이 이
-- 역할을 맡는다. 목표의 양화사에 묶여 있던 [n]을 현재 가정들의 모임인 문맥으로 옮긴다.
--
--     Incidentally, we could have used another identifier instead of [n]
--     in the [intros] clause, (though of course this might be confusing
--     to human readers of the proof): *)
-- 참고로 [intros]에서는 [n] 대신 다른 식별자를 써도 된다. 다만 증명을 읽는 사람은 헷갈릴 수 있다.
--
theorem plus_O_n'' (n : Nat) : 0 + n = n := Nat.zero_add n

-- Theorem plus_O_n'' : forall n : nat, 0 + n = n.
-- Proof.
--   intros m. reflexivity. Qed.
--
-- (** The keywords [intros], [simpl], and [reflexivity] are
--     examples of _tactics_.  A tactic is a command that is used between
--     [Proof] and [Qed] to guide the process of checking some claim we
--     are making.  We will see several more tactics in the rest of this
--     chapter and many more in future chapters. *)
-- [intros], [simpl], [reflexivity] 같은 명령을 전술이라고 한다. 전술은 [Proof]와 [Qed] 사이에서
-- 우리가 내놓은 주장을 어떻게 검증할지 지시한다. 이 장의 나머지 부분과 뒤의 장들에서 더 많은
-- 전술을 만난다.
--
-- (** Other similar theorems can be proved with the same pattern. *)
-- 비슷한 정리들은 같은 방식으로 증명한다.
--
theorem plus_1_l (n : Nat) : 1 + n = Nat.succ n := by omega

-- Theorem plus_1_l : forall n:nat, 1 + n = S n.
-- Proof.
--   intros n. reflexivity.  Qed.
--
theorem mult_0_l (n : Nat) : 0 * n = 0 := Nat.zero_mul n

-- Theorem mult_0_l : forall n:nat, 0 * n = 0.
-- Proof.
--   intros n. reflexivity.  Qed.
--
-- (** The [_l] suffix in the names of these theorems is
--     pronounced "on the left." *)
-- 이 정리들의 이름 끝에 붙은 [_l]은 ‘왼쪽에서(on the left)’라는 뜻이다.
--
-- (** It is worth stepping through these proofs to observe how the
--     context and the goal change.  You may want to add calls to [simpl]
--     before [reflexivity] to see the simplifications that Rocq performs
--     on the terms before checking that they are equal. *)
-- 각 증명을 한 단계씩 실행하면서 문맥과 목표가 어떻게 달라지는지 살펴보자. [reflexivity] 앞에
-- [simpl]을 넣으면 Rocq가 양변이 같은지 확인하기 전에 항을 어떻게 단순화하는지도 볼 수 있다.
--
-- (* ################################################################# *)
-- (** * Proof by Rewriting *)
-- * 다시 쓰기로 증명하기
--
-- (** The following theorem is a bit more interesting than the
--     ones we've seen: *)
-- 다음 정리는 앞에서 본 것보다 조금 더 흥미롭다.
--

theorem plus_id_example (n m : Nat) (h : n = m) : n + n = m + m := by
  rw [h]

-- Theorem plus_id_example : forall n m:nat,
--   n = m ->
--   n + n = m + m.
--
-- (** Instead of making a universal claim about all numbers [n] and [m],
--     it talks about a more specialized property that only holds when
--     [n = m].  The arrow symbol is pronounced "implies."
-- 모든 수 [n]과 [m]에 대해 무조건 성립한다고 말하는 대신 [n = m]일 때만 성립하는 성질을 다룬다.
-- 화살표는 ‘이면’이라고 읽는다.
--
--     As before, we need to be able to reason by assuming we are given such
--     numbers [n] and [m].  We also need to assume the hypothesis
--     [n = m]. The [intros] tactic will serve to move all three of these
--     from the goal into assumptions in the current context.
-- 이번에도 임의의 수 [n]과 [m]이 주어졌다고 두고 추론한다. 여기에 [n = m]이라는 가정도 필요하다.
-- [intros] 전술로 이 셋을 목표에서 현재 문맥으로 옮긴다.
--
--     Since [n] and [m] are arbitrary numbers, we can't just use
--     simplification to prove this theorem.  Instead, we prove it by
--     observing that, if we are assuming [n = m], then we can replace
--     [n] with [m] in the goal statement and obtain an equality with the
--     same expression on both sides.  The tactic that tells Rocq to
--     perform this replacement is called [rewrite]. *)
-- [n]과 [m]은 임의의 수이므로 단순화만으로는 이 정리를 증명할 수 없다. 대신 [n = m]을 가정했으므로
-- 목표에서 [n]을 [m]으로 바꾸면 양변이 같은 식이 된다. Rocq에서 이런 치환을 지시하는 전술은
-- [rewrite]다.
--
-- Proof.
--   (* move both quantifiers into the context: *)
-- 두 양화사에 묶인 변수를 문맥으로 옮긴다.
--   intros n m.
--   (* move the hypothesis into the context: *)
-- 가정을 문맥으로 옮긴다.
--   intros H.
--   (* rewrite the goal using the hypothesis: *)
-- 가정을 이용해 목표를 다시 쓴다.
--   rewrite -> H.
--   reflexivity.  Qed.
--
-- (** The first line of the proof moves the universally quantified
--     variables [n] and [m] into the context.  The second moves the
--     hypothesis [n = m] into the context and gives it the name [H].
--     The third tells Rocq to rewrite the current goal ([n + n = m + m])
--     by replacing the left side of the equality hypothesis [H] with the
--     right side.
-- 증명 첫 줄은 전칭 양화된 변수 [n]과 [m]을 문맥으로 옮긴다. 둘째 줄은 가정 [n = m]을 문맥으로
-- 옮기면서 이름 [H]를 붙인다. 셋째 줄은 현재 목표 [n + n = m + m]에서 등식 가정 [H]의 왼쪽을
-- 오른쪽으로 바꾸라고 지시한다.
--
--     (The arrow symbol in the [rewrite] has nothing to do with
--     implication: it tells Rocq to apply the rewrite from left to right.
--     Indeed, we can omit the arrow, and Rocq will default to rewriting
--     left to right.  To rewrite from right to left, use [rewrite <-].
--     Try making this change in the above proof and see what changes.) *)
-- [rewrite]의 화살표는 논리적 함의를 나타내지 않는다. 왼쪽에서 오른쪽으로 다시 쓰라는 방향 표시다.
-- 화살표를 생략해도 기본 방향은 왼쪽에서 오른쪽이다. 반대 방향으로 바꾸려면 [rewrite <-]를 쓴다.
-- 위 증명에서 바꿔 보고 무엇이 달라지는지 살펴보자.
-- (** **** Exercise: 1 star, standard (plus_id_exercise)
-- **** 연습문제: 별 1개, 표준 (plus_id_exercise)
--
--     Remove "[Admitted.]" and fill in the proof.  (Note that the
--     theorem has _two_ hypotheses -- [n = m] and [m = o] -- each to the
--     left of an implication arrow.) *)
-- [Admitted.]를 지우고 증명을 완성한다. 이 정리에는 [n = m]과 [m = o]라는 가정이 두 개 있고, 각
-- 가정은 함의 화살표 왼쪽에 있다.
--

/-! ### Exercise: 1 star, standard (plus_id_exercise) -/
-- ### 연습문제: 별 1개, 표준 (plus_id_exercise)

theorem plus_id_exercise (n m o : Nat) : n = m → m = o → n + m = m + o := by
  -- rw []
  sorry

-- Theorem plus_id_exercise : forall n m o : nat,
--   n = m -> m = o -> n + m = m + o.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** The [Admitted] command tells Rocq that we want to skip trying
--     to prove this theorem and just accept it as a given.  This is
--     often useful for developing longer proofs: we can state subsidiary
--     lemmas that we believe will be useful for making some larger
--     argument, use [Admitted] to accept them on faith for the moment,
--     and continue working on the main argument until we are sure it
--     makes sense; then we can go back and fill in the proofs we
--     skipped.
-- [Admitted]는 이 정리를 증명하는 일은 건너뛰고 일단 주어진 사실로 받아들이라는 명령이다. 긴
-- 증명을 작성할 때 유용하다. 큰 논증에 필요해 보이는 보조정리를 먼저 적고 [Admitted]로 잠시
-- 받아들인 뒤 본 증명을 계속 진행한다. 전체 논증이 맞는다는 확신이 들면 돌아와 생략한 증명을 채울
-- 수 있다.
--
--     Be careful, though: every time you say [Admitted] you are leaving
--     a door open for total nonsense to enter Rocq's safe, formally
--     checked world! *)
-- 다만 [Admitted]를 쓸 때마다 Rocq가 형식적으로 검증하는 영역에 터무니없는 주장도 들어올 여지를
-- 남긴다는 점을 기억하자.
--
-- (** The [Check] command can also be used to examine the statements of
--     previously declared lemmas and theorems.  The two examples below
--     are lemmas about multiplication that are proved in the standard
--     library.  (We will see how to prove them ourselves in the next
--     chapter.) *)
-- [Check]로 앞에서 선언한 보조정리나 정리의 명제도 확인할 수 있다. 아래 두 예는 표준
-- 라이브러리에서 증명한 곱셈의 보조정리다. 다음 장에서는 직접 증명해 본다.
--
#check Nat.mul_zero
#check Nat.mul_succ

-- Check mult_n_O.
-- (* ===> forall n : nat, 0 = n * 0 *)
--
-- Check mult_n_Sm.
-- (* ===> forall n m : nat, n * m + n = n * S m *)
--
-- (** We can use the [rewrite] tactic with a previously proved theorem
--     instead of a hypothesis from the context. If the statement of the
--     previously proved theorem involves quantified variables, as in the
--     example below, Rocq will try to fill in appropriate values for them
--     by matching the body of the previous theorem statement against the
--     current goal. *)
-- [rewrite]에는 문맥의 가정 대신 이미 증명한 정리도 쓸 수 있다. 아래처럼 정리에 양화된 변수가
-- 있으면 Rocq는 정리의 본문을 현재 목표와 대조해 그 변수에 들어갈 값을 찾는다.
--
theorem mult_n_0_m_0 (p q : Nat) : p*0 + q*0 = 0 := rfl

-- Theorem mult_n_0_m_0 : forall p q : nat,
--   (p * 0) + (q * 0) = 0.
-- Proof.
--   intros p q.
--   rewrite <- mult_n_O.
--   rewrite <- mult_n_O.
--   reflexivity. Qed.
--
-- (** **** Exercise: 1 star, standard (mult_n_1)
-- **** 연습문제: 별 1개, 표준 (mult_n_1)
--
--     Use [mult_n_Sm] and [mult_n_O] to prove the following
--     theorem.  (Recall that [1] is [S O].) *)
-- [mult_n_Sm]과 [mult_n_O]를 이용해 다음 정리를 증명한다. [1]은 [S O]임을 떠올리자.
--

/-! ### Exercise: 1 star, standard (mult_n_1) -/
-- ### 연습문제: 별 1개, 표준 (mult_n_1)

theorem mult_n_1 (p : Nat) : p * 1 = p := by
  sorry

-- Theorem mult_n_1 : forall p : nat,
--   p * 1 = p.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Proof by Case Analysis *)
-- * 경우를 나누어 증명하기
--
-- (** Of course, not everything can be proved by simple
--     calculation and rewriting: In general, unknown, hypothetical
--     values (arbitrary numbers, booleans, lists, etc.) can block
--     simplification.  For example, if we try to prove the following
--     fact using the [simpl] tactic as above, we get stuck.  (We then
--     use the [Abort] command to give up on it for the moment.)*)
-- 단순한 계산과 다시 쓰기만으로 모든 명제를 증명할 수 있는 것은 아니다. 임의의 수나 불리언,
-- 리스트처럼 값이 정해지지 않은 대상은 단순화를 가로막을 수 있다. 다음 명제를 앞에서처럼 [simpl]로
-- 증명해 보면 더 진행할 수 없다. 여기서는 [Abort]로 일단 증명 시도를 중단한다.
--
/- 원문의 첫 시도는 덧셈을 정의에 따라 줄이다가 멈춘다. Lean의 Nat.add는 두 번째
인수로 재귀하므로 n + 1은 Nat.succ n으로 줄고 eqb의 서로 다른 생성자 분기가 결정된다. -/
example (n : Nat) : eqb (n + 1) 0 = false := rfl

-- Theorem plus_1_neq_0_firsttry : forall n : nat,
--   (n + 1) =? 0 = false.
-- Proof.
--   intros n.
--   simpl.  (* does nothing! *)
-- 아무것도 달라지지 않는다!
-- Abort.
--
-- (** The reason for getting stuck is that the definitions of both
--     [eqb] and [+] begin by performing a [match] on their first argument.
--     Here, the first argument to [+] is the unknown number [n] and the
--     argument to [eqb] is the compound expression [n + 1]; neither can
--     be simplified.
-- [eqb]와 [+]는 모두 첫 번째 인수에 [match]를 적용하는 것으로 정의가 시작된다. 여기서 [+]의 첫
-- 번째 인수는 값이 정해지지 않은 [n]이고 [eqb]의 첫 번째 인수는 복합식 [n + 1]이다. 어느 쪽도
-- 단순화할 수 없다.
--
--     To make progress, we need to consider the possible forms of [n],
--     separately.  If [n] is [O], then we can calculate the final result
--     of [(n + 1) =? 0] and check that it is, indeed, [false].  And if
--     [n = S n'] for some [n'], then -- although we don't know exactly
--     what number [n + 1] represents -- we can calculate that at least
--     it will begin with one [S]; and this is enough to calculate that,
--     again, [(n + 1) =? 0] will yield [false].
-- 계속하려면 [n]이 취할 수 있는 형태를 나누어 생각해야 한다. [n]이 [O]이면 [(n + 1) =? 0]을 끝까지
-- 계산해 결과가 [false]임을 확인할 수 있다. 어떤 [n']에 대해 [n = S n']이면 [n + 1]의 정확한 값은
-- 몰라도 맨 바깥 생성자가 [S]라는 사실은 알 수 있다. 그것만으로도 [(n + 1) =? 0]이 이번에도
-- [false]임을 계산할 수 있다.
--
--     The tactic that tells Rocq to consider separate cases where
--     [n = O] and [n = S n'] is called [destruct]. *)
-- Rocq에 [n = O]인 경우와 [n = S n']인 경우를 따로 다루라고 지시하는 전술은 [destruct]다.
--

/-! ## 경우 분석 -/

theorem plus_1_neq_0 (n : Nat) : eqb (n + 1) 0 = false := by
  cases n <;> rfl

-- Theorem plus_1_neq_0 : forall n : nat,
--   (n + 1) =? 0 = false.
-- Proof.
--   intros n. destruct n as [| n'] eqn:E.
--   - reflexivity.
--   - reflexivity.   Qed.
--
-- (** The [destruct] generates _two_ subgoals, which we must then
--     prove, separately, in order to get Rocq to accept the theorem.
-- [destruct]를 적용하면 하위 목표 두 개가 생긴다. Rocq가 정리를 받아들이려면 둘을 각각 증명해야
-- 한다.
--
--     The annotation "[as [| n']]" is called an _intro pattern_.  It
--     tells Rocq what variable names to introduce in each subgoal.  In
--     general, what goes between the square brackets is a _list of
--     lists_ of names, separated by [|].  In this case, the first
--     component is empty, since the [O] constructor doesn't take any
--     arguments.  The second component gives a single name, [n'], since
--     [S] is a unary constructor.
-- [as [| n']]은 도입 패턴이다. 하위 목표마다 어떤 변수 이름을 도입할지 정한다. 일반적으로 대괄호
-- 안에는 이름의 목록들을 [|]로 구분해 쓴다. 여기서는 [O] 생성자가 인수를 받지 않으므로 첫 번째
-- 목록은 비어 있다. [S]는 인수를 하나 받으므로 두 번째 목록에는 이름 [n'] 하나가 들어간다.
--
--     In each subgoal, Rocq remembers the assumption about [n] that is
--     relevant for this subgoal -- either [n = 0] or [n = S n'] for some
--     n'.  The [eqn:E] annotation tells [destruct] to give the name [E]
--     to this equation.  (Leaving off the [eqn:E] annotation causes Rocq
--     to elide these assumptions in the subgoals.  This slightly
--     streamlines proofs where the assumptions are not explicitly used,
--     but it is better practice to keep them for the sake of
--     documentation, as they can help keep you oriented when working
--     with the subgoals.)
-- 각 하위 목표에서 Rocq는 [n]에 대해 그 경우에 해당하는 가정을 기억한다. 한쪽에는 [n = 0]이, 다른
-- 쪽에는 어떤 n'에 대해 [n = S n']이 있다. [eqn:E]는 [destruct]가 이 등식에 [E]라는 이름을 붙이게
-- 한다. [eqn:E]를 생략하면 하위 목표에서 이 가정들이 사라진다. 등식을 직접 사용하지 않을 때는
-- 증명이 간결해지지만, 어느 경우를 다루는지 파악하기 쉽도록 남겨 두는 편이 좋다.
--
--     The [-] signs on the second and third lines are called _bullets_,
--     and they mark the parts of the proof that correspond to the two
--     generated subgoals.  The part of the proof script that comes after
--     a bullet is the entire proof for the corresponding subgoal.  In
--     this example, each of the subgoals is easily proved by a single
--     use of [reflexivity], which itself performs some simplification --
--     e.g., the second one simplifies [(S n' + 1) =? 0] to [false] by
--     first rewriting [(S n' + 1)] to [S (n' + 1)], then unfolding
--     [eqb], and then simplifying the [match].
-- 둘째 줄과 셋째 줄의 [-]는 불릿이다. 하위 목표 두 개에 각각 대응하는 증명의 시작을 표시한다. 불릿
-- 뒤에는 해당 하위 목표의 증명 전체가 온다. 이 예에서는 [reflexivity]가 자체적으로 단순화까지
-- 수행하므로 각 목표에 한 번씩만 적용하면 된다. 예를 들어 둘째 경우에는 [(S n' + 1)]을
-- [S (n' + 1)]로 바꾸고 [eqb]의 정의를 펼친 다음 [match]를 단순화해 [(S n' + 1) =? 0]에서 [false]를
-- 얻는다.
--
--     Marking cases with bullets is optional: if bullets are not
--     present, Rocq simply expects you to prove each subgoal in
--     sequence, one at a time. But it is a good idea to use bullets, and
--     you should make a habit of doing it! For one thing, bullets make
--     the structure of a proof apparent, improving readability.
--     Moreover, bullets instruct Rocq to ensure that a subgoal is
--     complete before trying to verify the next one, preventing proofs
--     for different subgoals from getting mixed up. These issues become
--     especially important in larger developments, where fragile proofs
--     can lead to long debugging sessions!
-- 불릿은 생략할 수 있다. 이때 Rocq는 하위 목표를 주어진 순서대로 하나씩 증명한다고 본다. 그래도
-- 불릿을 사용하는 습관을 들일 만하다. 증명의 구조가 한눈에 보이고, 앞 하위 목표가 끝나야 다음
-- 불릿으로 갈 수 있어 여러 목표의 증명이 뒤섞이지 않는다. 규모가 커질수록 작은 변경에 깨지는
-- 증명을 디버깅하는 데 오래 걸리므로 이 점이 특히 중요하다.
--
--     There are no hard and fast rules for how proofs should be
--     formatted in Rocq -- e.g., where lines should be broken and how
--     sections of the proof should be indented to indicate their nested
--     structure.  However, if the places where multiple subgoals are
--     generated are marked with explicit bullets at the beginning of
--     lines, then the proof will be readable almost no matter what
--     choices are made about other aspects of layout.
-- Rocq 증명에서 줄바꿈을 어디에 넣고 중첩된 부분을 몇 칸 들여쓸지에 엄격한 규칙은 없다. 다만 하위
-- 목표가 여러 개 생기는 곳에서 각 줄 앞에 불릿을 붙이면, 나머지 서식을 어떻게 정하더라도 증명
-- 구조를 읽기 쉽다.
--
--     This is also a good place to mention one other piece of somewhat
--     obvious advice about line lengths. Beginning Rocq users sometimes
--     tend to the extremes, either writing each tactic on its own line
--     or writing entire proofs on a single line. Good style lies
--     somewhere in the middle. One reasonable guideline is to limit
--     yourself to 80 (or, if you have a wide screen or good eyes,
-- 줄 길이에 관해서도 한 가지 덧붙이자. Rocq에 익숙하지 않을 때는 전술 하나마다 줄을 바꾸거나
-- 반대로 증명 전체를 한 줄에 쓰기 쉽다. 그 중간 정도가 읽기 좋다. 한 줄에 80자를 넘기지 않는 것을
-- 기준으로 삼을 수 있고, 화면이 넓거나 시력이 좋다면
--     120) character lines.
-- 120자를 기준으로 삼아도 된다.
--
--     The [destruct] tactic can be used with any inductively defined
--     datatype.  For example, we use it next to prove that boolean
--     negation is involutive -- i.e., that negation is its own
--     inverse. *)
-- [destruct]는 귀납적으로 정의한 모든 데이터 타입에 쓸 수 있다. 다음 예에서는 불리언 부정을 두 번
-- 적용하면 원래 값이 된다는 성질, 곧 부정의 역함수가 자기 자신이라는 성질을 증명한다.
--

theorem negb_involutive (b : MyBool) : negb (negb b) = b := by
  cases b <;> rfl

-- Theorem negb_involutive : forall b : bool,
--   negb (negb b) = b.
-- Proof.
--   intros b. destruct b eqn:E.
--   - reflexivity.
--   - reflexivity.  Qed.
--
-- (** Note that the [destruct] here has no [as] clause because
--     none of the subcases of the [destruct] need to bind any variables,
--     so there is no need to specify any names.  In fact, we can omit
--     the [as] clause from _any_ [destruct] and Rocq will fill in
--     variable names automatically.  This is generally considered bad
--     style, since Rocq often makes confusing choices of names when left
--     to its own devices.
-- 여기서는 어느 경우에도 새 변수에 이름을 붙일 일이 없어 [destruct]에 [as]를 쓰지 않았다. 사실
-- 어떤 [destruct]에서든 [as]를 생략하면 Rocq가 변수 이름을 알아서 정한다. 다만 자동으로 붙은
-- 이름은 헷갈리기 쉬워 대체로 권하지 않는다.
--
--     It is sometimes useful to invoke [destruct] inside a subgoal,
--     generating yet more proof obligations. In this case, we use
--     different kinds of bullets to mark goals on different "levels."
--     For example: *)
-- 하위 목표 안에서 다시 [destruct]를 적용해 목표를 더 나누는 편이 유용할 때도 있다. 이때는 중첩
-- 단계마다 다른 불릿을 사용한다. 다음 예를 보자.
--

theorem andb_commutative (b c : MyBool) : andb b c = andb c b := by
  cases b <;> cases c <;> rfl

-- Theorem andb_commutative : forall b c, andb b c = andb c b.
-- Proof.
--   intros b c. destruct b eqn:Eb.
--   - destruct c eqn:Ec.
--     + reflexivity.
--     + reflexivity.
--   - destruct c eqn:Ec.
--     + reflexivity.
--     + reflexivity.
-- Qed.
--
-- (** Each pair of calls to [reflexivity] corresponds to the
--     subgoals that were generated after the execution of the [destruct c]
--     line right above it. *)
-- [reflexivity] 두 번이 한 쌍을 이룬다. 각 쌍은 바로 위의 [destruct c]가 만든 두 하위 목표에
-- 대응한다.
--
-- (** Besides [-] and [+], we can use [*] (asterisk) or any repetition
--     of a bullet symbol (e.g. [--] or [***]) as a bullet.  We can also
--     enclose sub-proofs in curly braces instead of using bullets: *)
-- [-]와 [+] 말고도 별표 [*]나 같은 불릿을 반복한 [--], [***] 등을 쓸 수 있다. 불릿 대신 중괄호로
-- 하위 증명을 감싸도 된다.
--
theorem andb_commutative' (b c : MyBool) : andb b c = andb c b := by cases b <;> cases c <;> rfl

-- Theorem andb_commutative' : forall b c, andb b c = andb c b.
-- Proof.
--   intros b c. destruct b eqn:Eb.
--   { destruct c eqn:Ec.
--     { reflexivity. }
--     { reflexivity. } }
--   { destruct c eqn:Ec.
--     { reflexivity. }
--     { reflexivity. } }
-- Qed.
--
-- (** Since curly braces mark both the beginning and the end of a proof,
--     they can be used for multiple subgoal levels, as this example
--     shows. Furthermore, curly braces allow us to reuse the same bullet
--     shapes at multiple levels in a proof.
-- 예에서 보듯 중괄호는 증명의 시작과 끝을 모두 표시하기 때문에 여러 단계로 중첩할 수 있다.
-- 중괄호를 쓰면 서로 다른 단계에서 같은 모양의 불릿을 다시 사용할 수도 있다.
--
--     The choice of braces, bullets, or a combination of the two is purely
--     a matter of taste. *)
-- 중괄호와 불릿 중 무엇을 쓸지, 둘을 섞어 쓸지는 취향에 따라 정하면 된다.
--

theorem andb3_exchange (b c d : MyBool) :
    andb (andb b c) d = andb (andb b d) c := by
  cases b <;> cases c <;> cases d <;> rfl

-- Theorem andb3_exchange :
--   forall b c d, andb (andb b c) d = andb (andb b d) c.
-- Proof.
--   intros b c d. destruct b eqn:Eb.
--   - destruct c eqn:Ec.
--     { destruct d eqn:Ed.
--       - reflexivity.
--       - reflexivity. }
--     { destruct d eqn:Ed.
--       - reflexivity.
--       - reflexivity. }
--   - destruct c eqn:Ec.
--     { destruct d eqn:Ed.
--       - reflexivity.
--       - reflexivity. }
--     { destruct d eqn:Ed.
--       - reflexivity.
--       - reflexivity. }
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (andb_true_elim2)
-- **** 연습문제: 별 2개, 표준 (andb_true_elim2)
--
--     Prove the following claim, marking cases (and subcases) with
--     bullets when you use [destruct].
-- 다음 명제를 증명한다. [destruct]로 경우를 나눌 때는 각 경우와 그 안의 세부 경우를 불릿으로
-- 구분한다.
--
--     Hint 1: Thus far, we've only ever used [simpl] to simplify the goal.
--     It is also possible to use it to simplify hypotheses:
--     use [simpl in H], where [H] is a hypothesis, to simplify it.
--     You may find this useful in this exercise.
-- 힌트 1: 지금까지 [simpl]은 목표를 단순화하는 데만 썼다. 가정 [H]를 단순화하려면 [simpl in H]를
-- 쓴다. 이번 문제에서 유용할 수 있다.
--
--     Hint 2: You will eventually need to destruct both booleans, as in
--     the theorems above. It is better to simplify the hypothesis
--     before attempting to destruct the second boolean.
-- 힌트 2: 위 정리들처럼 결국 두 불리언 모두에 대해 경우를 나눠야 한다. 두 번째 불리언을 나누기
-- 전에 가정을 먼저 단순화하면 좋다.
--
--     Hint 3: If you reach a contradiction in the hypotheses, focus on
--     how to [rewrite] using that contradiction. *)
-- 힌트 3: 가정들에서 모순을 얻었다면 그 모순을 [rewrite]에 어떻게 사용할지 생각해 보자.
--

/-! ### Exercise: 2 stars, standard (andb_true_elim2) -/
-- ### 연습문제: 별 2개, 표준 (andb_true_elim2)

theorem andb_true_elim2 (b c : MyBool) : andb b c = .true → c = .true := by
  sorry

-- Theorem andb_true_elim2 : forall b c : bool,
--   andb b c = true -> c = true.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** Before closing the chapter, we should mention one final
--     convenience.  As you may have noticed, many proofs perform case
--     analysis on a variable right after introducing it:
-- 장을 마치기 전에 편리한 표기를 하나 더 살펴보자. 많은 증명이 변수를 도입하자마자 다음처럼 경우를
-- 나눈다.
--
--        intros x y. destruct y as [|y] eqn:E.
--
--     This pattern is so common that Rocq provides a shorthand for it: we
--     can perform case analysis on a variable when introducing it by
--     using an intro pattern instead of a variable name. For instance,
--     here is a shorter proof of the [plus_1_neq_0] theorem
--     above.  (You'll also note one downside of this shorthand: we lose
--     the equation recording the assumption we are making in each
--     subgoal, which we previously got from the [eqn:E] annotation.) *)
-- 이 패턴은 자주 쓰이므로 Rocq는 약식 표기를 제공한다. 변수를 도입할 때 이름 대신 도입 패턴을 쓰면
-- 그 자리에서 바로 경우를 나눌 수 있다. 다음은 앞의 [plus_1_neq_0]을 더 짧게 증명한 예다. 단,
-- [eqn:E]로 얻었던 등식이 사라져 각 하위 목표에서 어떤 가정을 했는지를 등식으로 남길 수 없다는
-- 단점도 있다.
--
theorem plus_1_neq_0' (n : Nat) : eqb (n+1) 0 = false := rfl

-- Theorem plus_1_neq_0' : forall n : nat,
--   (n + 1) =? 0 = false.
-- Proof.
--   intros [|n].
--   - reflexivity.
--   - reflexivity.  Qed.
--
-- (** If there are no constructor arguments that need names, we can just
--     write [[]] to get the case analysis. *)
-- 생성자 인수에 이름을 붙일 필요가 없으면 [[]]만 써도 경우가 나뉜다.
--
theorem andb_commutative'' (b c : MyBool) : andb b c = andb c b := by cases b <;> cases c <;> rfl

-- Theorem andb_commutative'' :
--   forall b c, andb b c = andb c b.
-- Proof.
--   intros [] [].
--   - reflexivity.
--   - reflexivity.
--   - reflexivity.
--   - reflexivity.
-- Qed.
--
-- (** **** Exercise: 1 star, standard (zero_nbeq_plus_1) *)
-- **** 연습문제: 별 1개, 표준 (zero_nbeq_plus_1)

/-! ### Exercise: 1 star, standard (zero_nbeq_plus_1) -/
-- ### 연습문제: 별 1개, 표준 (zero_nbeq_plus_1)

theorem zero_nbeq_plus_1 (n : Nat) : eqb 0 (n + 1) = false := by
  sorry

-- Theorem zero_nbeq_plus_1 : forall n : nat,
--   0 =? (n + 1) = false.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)
/- Lean의 infixl과 infixr는 각각 왼쪽과 오른쪽 결합을 지정한다. 우선순위 숫자가
클수록 먼저 묶인다. 아래 식의 곱셈은 덧셈보다 먼저 계산된다. -/
example : 1 + 2 * 3 * 4 = 1 + ((2 * 3) * 4) := rfl

-- (** ** More on Notation (Optional) *)
-- ** 표기법 더 살펴보기 (선택)
--
-- (** (In general, sections marked Optional are not needed to follow the
--     rest of the book, except possibly other Optional sections.  On a
--     first reading, you might want to just skim these sections so that
--     you know what's there for future reference.)
-- 선택이라고 표시한 절은 다른 선택 절을 읽는 경우를 제외하면 책의 나머지를 이해하는 데 꼭
-- 필요하지는 않다. 처음에는 어떤 내용이 있는지 훑어 두었다가 필요할 때 다시 읽어도 된다.
--
--     Recall the notation definitions for infix plus and times: *)
-- 덧셈과 곱셈의 중위 표기를 어떻게 정의했는지 떠올려 보자.
--
-- Notation "x + y" := (plus x y)
--                        (at level 50, left associativity)
--                        : nat_scope.
-- Notation "x * y" := (mult x y)
--                        (at level 40, left associativity)
--                        : nat_scope.
--
-- (** For each notation symbol in Rocq, we can specify its _precedence
--     level_ and its _associativity_.  The precedence level [n] is
--     specified by writing [at level n]; this helps Rocq parse compound
--     expressions.  The associativity setting helps to disambiguate
--     expressions containing multiple occurrences of the same
--     symbol. For example, the parameters specified above for [+] and
--     [*] say that the expression [1+2*3*4] is shorthand for
--     [(1+((2*3)*4))]. Rocq uses precedence levels from 0 to 100, and
--     _left_, _right_, or _no_ associativity.  We will see more examples
--     of this later, e.g., in the [Lists] chapter.
-- Rocq에서는 각 기호에 우선순위와 결합 방향을 지정할 수 있다. 우선순위 [n]은 [at level n]으로
-- 지정하며, Rocq가 복합식을 분석할 때 사용한다. 같은 기호가 여러 번 나오면 결합 방향에 따라 묶는
-- 순서가 결정된다. 위 [+]와 [*]의 설정에 따르면 [1+2*3*4]는 [(1+((2*3)*4))]의 약식이다. Rocq의
-- 우선순위는 0부터 100까지이고 결합 방향은 왼쪽, 오른쪽, 결합 없음 중 하나다. [Lists] 장 등에서
-- 다른 예를 살펴본다.
--
--     Each notation symbol is also associated with a _notation scope_.
--     Rocq tries to guess what scope is meant from context, so when it
--     sees [S (O*O)] it guesses [nat_scope], but when it sees the pair
--     type type [bool*bool] (which we'll see in a later chapter) it
--     guesses [type_scope].  Occasionally, it is necessary to help it
--     out by writing, for example, [(x*y)%nat], and sometimes in what
--     Rocq prints it will use [%nat] to indicate what scope a notation is
--     in.
-- 각 표기에는 표기 범위도 있다. Rocq는 문맥에서 범위를 추론한다. [S (O*O)]에서는 [nat_scope]로
-- 해석하고, 뒤에서 배울 순서쌍 타입 [bool*bool]에서는 [type_scope]로 해석한다. 가끔 [(x*y)%nat]처럼
-- 범위를 명시해야 하고, Rocq가 출력할 때도 해당 표기의 범위를 나타내기 위해 [%nat]를 붙이기도
-- 한다.
--
--     Notation scopes also apply to numeral notations ([3], [4], [5],
--     [42], etc.), so you may sometimes see [0%nat], which means
--     [O] (the natural number [0] that we're using in this chapter), or
--     [0%Z], which means the integer zero (which comes from a different
--     part of the standard library).
-- 범위는 [3], [4], [5], [42] 같은 숫자 표기에도 적용된다. [0%nat]은 [O], 곧 이 장에서 쓰는 자연수
-- [0]을 뜻하고, [0%Z]는 표준 라이브러리의 다른 부분에서 정의하는 정수 0을 뜻한다.
--
--     Pro tip: Rocq's notation mechanism is not especially powerful.
--     Don't expect too much from it. *)
-- 한 가지 조언하자면, Rocq 표기법의 기능에는 한계가 있으니 너무 많은 것을 기대하지 말자.
--
-- (* ================================================================= *)
-- (** ** Fixpoints and Structural Recursion (Optional) *)
-- ** 고정점과 구조적 재귀 (선택)
--
-- (** Here is a copy of the definition of addition: *)
-- 덧셈의 정의를 다시 보자.
--
def plus' : Nat → Nat → Nat
  | 0, m => m
  | n+1, m => Nat.succ (plus' n m)

-- Fixpoint plus' (n : nat) (m : nat) : nat :=
--   match n with
--   | O => m
--   | S n' => S (plus' n' m)
--   end.
--
-- (** When Rocq checks this definition, it notes that [plus'] is
--     "decreasing on 1st argument."  What this means is that we are
--     performing a _structural recursion_ over the argument [n] -- i.e.,
--     that we make recursive calls only on strictly smaller values of
--     [n].  This implies that all calls to [plus'] will eventually
--     terminate.  Rocq demands that some argument of _every_ [Fixpoint]
--     definition be "decreasing."
-- Rocq는 이 정의를 검사할 때 [plus']의 첫 번째 인수가 감소한다고 알려 준다. 인수 [n]에 대해 구조적
-- 재귀를 하고 있다는 뜻이다. 재귀 호출에서 [n]은 항상 처음보다 엄격히 작아지므로 [plus']의 모든
-- 호출은 결국 종료한다. Rocq는 모든 [Fixpoint] 정의에서 적어도 한 인수가 이처럼 감소할 것을
-- 요구한다.
--
--     This requirement is a fundamental feature of Rocq's design: In
--     particular, it guarantees that every function that can be defined
--     in Rocq will terminate on all inputs.  However, because Rocq's
--     "decreasing analysis" is not very sophisticated, it is sometimes
--     necessary to write functions in slightly unnatural ways. *)
-- 이는 Rocq 설계의 기본 요건이다. 특히 Rocq에서 정의할 수 있는 모든 함수는 모든 입력에서
-- 종료한다는 보장이 여기서 나온다. 다만 Rocq가 감소 여부를 판정하는 방식은 그리 정교하지 않아,
-- 때로는 함수를 조금 부자연스러운 형태로 작성해야 한다.
--
/- Lean에서 재귀 호출이 원래 인수의 직접적인 부분이 아니면 termination_by로
감소하는 척도를 정할 수 있다. 연습에서는 어떤 호출이 구조적 재귀 검사에서 걸리는지 설명해 본다. -/

-- (** **** Exercise: 2 stars, standard, optional (decreasing)
-- **** 연습문제: 별 2개, 표준, 선택 (decreasing)
--
--     To get a concrete sense of this, find a way to write a sensible
--     [Fixpoint] definition (of a simple function on numbers, say) that
--     _does_ terminate on all inputs, but that Rocq will reject because
--     of this restriction.
-- 이 제약을 직접 경험해 보자. 예를 들어 수를 다루는 간단한 함수로, 모든 입력에서 실제로 종료하지만
-- 이 제약 때문에 Rocq가 거부하는 자연스러운 [Fixpoint] 정의를 작성해 본다.
--
--     (If you choose to turn in this optional exercise as part of a
--     homework assignment, make sure you comment out your solution so
--     that it doesn't cause Rocq to reject the whole file!) *)
-- 선택 문제를 과제로 제출한다면 이 풀이를 주석으로 감싼다. 그렇지 않으면 Rocq가 파일 전체를
-- 거부한다.
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ################################################################# *)
-- (** * More Exercises *)
-- * 추가 연습문제
--
-- (* ================================================================= *)
-- (** ** Warmups *)
-- ** 준비 문제
--
-- (** **** Exercise: 1 star, standard (identity_fn_applied_twice)
-- **** 연습문제: 별 1개, 표준 (identity_fn_applied_twice)
--
--     Use the tactics you have learned so far to prove the following
-- 지금까지 배운 전술로 다음 명제를 증명한다.
--     theorem about boolean functions. *)
--

/-! ## 추가 연습 -/

/-! ### Exercise: 1 star, standard (identity_fn_applied_twice) -/
-- ### 연습문제: 별 1개, 표준 (identity_fn_applied_twice)

theorem identity_fn_applied_twice (f : MyBool → MyBool) (h : ∀ x, f x = x) (b : MyBool) :
    f (f b) = b := by
  sorry

/-! ### Exercise: 1 star, standard (negation_fn_applied_twice) -/
-- ### 연습문제: 별 1개, 표준 (negation_fn_applied_twice)

theorem negation_fn_applied_twice (f : MyBool → MyBool) (h : ∀ x, f x = negb x) (b : MyBool) :
    f (f b) = b := by
  sorry

-- Theorem identity_fn_applied_twice :
--   forall (f : bool -> bool),
--   (forall (x : bool), f x = x) ->
--   forall (b : bool), f (f b) = b.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard (negation_fn_applied_twice)
-- **** 연습문제: 별 1개, 표준 (negation_fn_applied_twice)
--
--     Now state and prove a theorem [negation_fn_applied_twice] similar
--     to the previous one but where the hypothesis says that the
--     function [f] has the property that [f x = negb x]. *)
-- 이번에는 앞 문제와 비슷한 정리 [negation_fn_applied_twice]를 직접 서술하고 증명한다. 단, 가정은
-- 함수 [f]가 [f x = negb x]를 만족한다는 것으로 바꾼다.
--
-- (* FILL IN HERE *)
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_negation_fn_applied_twice : option (nat*string) := None.
-- (** (The last definition is used by the autograder.)
-- 마지막 정의는 자동 채점기가 사용한다.
--
--     [] *)
--
-- (** **** Exercise: 3 stars, standard, optional (andb_eq_orb)
-- **** 연습문제: 별 3개, 표준, 선택 (andb_eq_orb)
--
--     Prove the following theorem.  (Hint: This can be a bit tricky,
--     depending on how you approach it.  You will probably need both
--     [destruct] and [rewrite], but destructing everything in sight is
--     not the best way.) *)
-- 다음 정리를 증명한다. 접근 방법에 따라 까다로울 수 있다. [destruct]와 [rewrite]가 모두 필요할
-- 가능성이 크지만 보이는 것마다 [destruct]로 나누는 방법은 피하는 편이 좋다.
--

/-! ### Exercise: 3 stars, standard, optional (andb_eq_orb) -/
-- ### 연습문제: 별 3개, 표준, 선택 (andb_eq_orb)

theorem andb_eq_orb (b c : MyBool) : andb b c = orb b c → b = c := by
  sorry

-- Theorem andb_eq_orb :
--   forall (b c : bool),
--   (andb b c = orb b c) ->
--   b = c.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ================================================================= *)
-- (** ** Course Late Policies, Formalized *)
-- ** 과제 지각 제출 규칙을 형식화하기
--
-- (** Suppose that a course has a grading policy based on late days,
--     where a student's final letter grade is lowered if they submit too
--     many homework assignments late.
-- 한 과목에서 과제의 지각 일수를 성적에 반영한다고 하자. 늦게 낸 과제가 너무 많으면 최종 문자
-- 등급을 낮춘다.
--
--     In the next series of problems, we model this situation using the
--     features of Rocq that we have seen so far and prove some simple
--     facts about this grading policy.  *)
-- 이어지는 문제에서는 지금까지 배운 Rocq 기능으로 이 상황을 모델링하고, 성적 산정 규칙의 간단한
-- 성질을 증명한다.
--

namespace LateDays

-- Module LateDays.
--
-- (** First, we inroduce a datatype for modeling the "letter" component
--     of a grade. *)
-- 먼저 성적에서 문자에 해당하는 부분을 나타낼 데이터 타입을 도입한다.

inductive Letter where
  | A | B | C | D | F
  deriving DecidableEq, Repr, Ord

-- Inductive letter : Type :=
--   | A | B | C | D | F.
--
-- (** Then we define the modifiers -- a [Natural] [A] is just a "plain"
--     grade of [A]. *)
-- 그다음 등급에 붙는 기호를 정의한다. [Natural]이 붙은 [A]는 기호가 없는 보통 [A]를 뜻한다.

inductive Modifier where
  | Plus | Natural | Minus
  deriving DecidableEq, Repr, Ord

-- Inductive modifier : Type :=
--   | Plus | Natural | Minus.
--
-- (** A full [grade], then, is just a [letter] and a [modifier].
-- 따라서 성적 [grade] 하나는 [letter]와 [modifier] 하나씩으로 구성된다.
--
--     We might write, informally, "A-" for the Rocq value [Grade A Minus],
--     and similarly "C" for the Rocq value [Grade C Natural]. *)
-- 일상적인 표기인 A-는 Rocq 값 [Grade A Minus]에, C는 [Grade C Natural]에 해당한다.

structure Grade where
  letter : Letter
  modifier : Modifier
  deriving DecidableEq, Repr

-- Inductive grade : Type :=
--   Grade (l:letter) (m:modifier).
--
-- (** We will want to be able to say when one grade is "better" than
--     another.  In other words, we need a way to compare two grades.  As
--     with natural numbers, we could define [bool]-valued functions
--     [grade_eqb], [grade_ltb], etc., and that would work fine.
--     However, we can also define a slightly more informative type for
--     comparing two values, as shown below.  This datatype has three
--     constructors that can be used to indicate whether two values are
--     "equal", "less than", or "greater than" one another. (This
--     definition also appears in the Rocq standard libary.)  *)
-- 어느 성적이 다른 성적보다 좋은지 말하려면 두 성적을 비교할 방법이 있어야 한다. 자연수에서처럼
-- [bool] 값을 내는 [grade_eqb], [grade_ltb] 등을 정의해도 충분하다. 하지만 비교 결과에 정보를 조금
-- 더 담은 타입을 아래처럼 정의할 수도 있다. 두 값이 같은지, 첫째가 둘째보다 작은지, 큰지에 각각
-- 대응하는 생성자 세 개를 갖는다. 같은 정의가 Rocq 표준 라이브러리에도 있다.
--
-- Inductive comparison : Type :=
--   | Eq         (* "equal" *)
-- 같다
--   | Lt         (* "less than" *)
-- 작다
--   | Gt.        (* "greater than" *)
-- 크다
--
-- (** Using pattern matching, it is not difficult to define the
--     comparison operation for two letters [l1] and [l2] (see below).
--     This definition uses two features of [match] patterns: First,
--     recall that we can match against _two_ values simultaneously by
--     separating them and the corresponding patterns with comma [,].
--     This is simply a convenient abbreviation for nested pattern
--     matching.  For example, the match expression on the left below is
--     just shorthand for the lower-level "expanded version" shown on the
--     right:
-- 아래와 같이 패턴 매칭으로 두 문자 등급 [l1]과 [l2]를 비교하기는 어렵지 않다. 이 정의에서는
-- [match] 패턴의 두 가지 기능을 사용한다. 첫째, 앞서 본 것처럼 두 값과 그에 대응하는 패턴을 쉼표
-- [,]로 구분해 한꺼번에 대조할 수 있다. 이는 중첩된 패턴 매칭을 간결하게 쓰는 방법이다. 아래
-- 왼쪽의 match 식을 풀어서 쓰면 오른쪽과 같다.
--
--   match l1, l2 with          match l1 with
--   | A, A => Eq               | A => match l2 with
--   | A, _ => Gt                      | A => Eq
--   end                               | _ => Gt
--                                     end
--                              end
-- *)
-- (** As another shorthand, we can also match one of several
--     possibilites by using [|] in the pattern.  For example the pattern
--     [C , (A | B)] stands for two cases: [C, A] and [C, B]. *)
-- 둘째, 패턴 안에 [|]를 쓰면 여러 경우를 하나로 묶을 수 있다. 예를 들어 [C , (A | B)]는 [C, A]와
-- [C, B]를 함께 나타낸다.
--

def letterComparison (left right : Letter) : Ordering := compare right left

-- Definition letter_comparison (l1 l2 : letter) : comparison :=
--   match l1, l2 with
--   | A, A => Eq
--   | A, _ => Gt
--   | B, A => Lt
--   | B, B => Eq
--   | B, _ => Gt
--   | C, (A | B) => Lt
--   | C, C => Eq
--   | C, _ => Gt
--   | D, (A | B | C) => Lt
--   | D, D => Eq
--   | D, _ => Gt
--   | F, (A | B | C | D) => Lt
--   | F, F => Eq
--   end.
--
-- (** We can test the [letter_comparison] operation by trying it out on a few
--     examples. *)
-- 몇 가지 예에 [letter_comparison]을 적용해 비교 연산이 제대로 동작하는지 살펴보자.
#eval letterComparison .B .A
#eval letterComparison .D .D
#eval letterComparison .B .F

-- Compute letter_comparison B A.
-- (** ==> Lt *)
-- Compute letter_comparison D D.
-- (** ==> Eq *)
-- Compute letter_comparison B F.
-- (** ==> Gt *)
--
-- (** As a further sanity check, we can prove that the
--     [letter_comparison] function does indeed give the result [Eq] when
--     comparing a letter [l] against itself.  *)
-- 더 확인해 보려면 어떤 문자 [l]을 자기 자신과 비교하더라도 [letter_comparison]이 [Eq]를
-- 반환한다는 사실을 증명할 수 있다.
-- (** **** Exercise: 1 star, standard (letter_comparison) *)
-- **** 연습문제: 별 1개, 표준 (letter_comparison)

theorem letter_comparison_Eq (l : Letter) : letterComparison l l = .eq := by
  sorry

-- Theorem letter_comparison_Eq :
--   forall l, letter_comparison l l = Eq.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** We can follow the same strategy to define the comparison operation
--     for two grade modifiers.  We consider them to be ordered as
--     [Plus > Natural > Minus]. *)
-- 등급에 붙은 기호 둘을 비교하는 연산도 같은 방법으로 정의한다. 기호의 순서는
-- [Plus > Natural > Minus]로 정한다.

def modifierComparison (left right : Modifier) : Ordering := compare right left

-- Definition modifier_comparison (m1 m2 : modifier) : comparison :=
--   match m1, m2 with
--   | Plus, Plus => Eq
--   | Plus, _ => Gt
--   | Natural, Plus => Lt
--   | Natural, Natural => Eq
--   | Natural, _ => Gt
--   | Minus, (Plus | Natural) => Lt
--   | Minus, Minus => Eq
--   end.
--
-- (** **** Exercise: 2 stars, standard (grade_comparison)
-- **** 연습문제: 별 2개, 표준 (grade_comparison)
--
--     Use pattern matching to complete the following definition.
-- 패턴 매칭을 사용해 다음 정의를 완성한다.
--
--     (This ordering on grades is sometimes called "lexicographic"
--     ordering: we first compare the letters, and we only consider the
--     modifiers in the case that the letters are equal.  I.e. all grade
--     variants of [A] are greater than all grade variants of [B].)
-- 이 등급 순서는 ‘사전식 순서’라고도 한다. 먼저 문자를 비교하고 문자가 같을 때만 기호를 비교하기
-- 때문이다. 따라서 [A]에 어떤 기호가 붙어도 [B] 계열의 모든 등급보다 높다.
--
--     Hint: match against [g1] and [g2] simultaneously, but don't try to
--     enumerate all the cases.  Instead do case analysis on the result
--     of a suitable call to [letter_comparison] to end up with just [3]
--     possibilities. *)
-- 힌트: [g1]과 [g2]를 동시에 패턴 매칭하되 모든 경우를 나열하지 않는다. 대신 [letter_comparison]을
-- 적절히 호출한 뒤 그 결과에 따라 경우를 나누면 가능한 결과는 [3]가지뿐이다.
--

def gradeComparison (g₁ g₂ : Grade) : Ordering := sorry

example : gradeComparison ⟨.A, .Minus⟩ ⟨.B, .Plus⟩ = .gt := by sorry
example : gradeComparison ⟨.A, .Minus⟩ ⟨.A, .Plus⟩ = .lt := by sorry
example : gradeComparison ⟨.F, .Plus⟩ ⟨.F, .Plus⟩ = .eq := by sorry
example : gradeComparison ⟨.B, .Minus⟩ ⟨.C, .Plus⟩ = .gt := by sorry

-- Definition grade_comparison (g1 g2 : grade) : comparison
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** The following "unit tests" of your [grade_comparison] function
--     should pass once you have defined it correctly. *)
-- [grade_comparison]을 올바르게 정의했다면 다음 단위 테스트가 모두 통과해야 한다.
--
-- Example test_grade_comparison1 :
--   (grade_comparison (Grade A Minus) (Grade B Plus)) = Gt.
-- (* FILL IN HERE *) Admitted.
--
-- Example test_grade_comparison2 :
--   (grade_comparison (Grade A Minus) (Grade A Plus)) = Lt.
-- (* FILL IN HERE *) Admitted.
--
-- Example test_grade_comparison3 :
--   (grade_comparison (Grade F Plus) (Grade F Plus)) = Eq.
-- (* FILL IN HERE *) Admitted.
--
-- Example test_grade_comparison4 :
--   (grade_comparison (Grade B Minus) (Grade C Plus)) = Gt.
-- (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** Now that we have a definition of grades and how they compare to
--     one another, let us implement a late-penalty fuction. *)
-- 등급과 등급 사이의 비교를 정의했으니 이제 지각에 따른 감점 함수를 구현해 보자.
--
-- (** First, we define what it means to lower the [letter] component of
--     a grade.  Since [F] is already the lowest grade possible, we just
--     leave it alone.  *)
-- 먼저 성적의 [letter] 부분을 내린다는 것이 무엇인지 정의한다. [F]는 이미 가장 낮은 등급이므로
-- 그대로 둔다.

def lowerLetter : Letter → Letter
  | .A => .B
  | .B => .C
  | .C => .D
  | .D | .F => .F

-- Definition lower_letter (l : letter) : letter :=
--   match l with
--   | A => B
--   | B => C
--   | C => D
--   | D => F
--   | F => F  (* Can't go lower than [F]! *)
-- [F]보다 더 낮출 수는 없다.
--   end.
--
-- (** Our formalization can already help us understand some corner cases
--     of the grading policy.  For example, we might expect that if we
--     use the [lower_letter] function its result will actually be lower,
--     as claimed in the following theorem.  But this theorem is not
--     provable!  (Do you see why?) *)
-- 형식화한 정의만으로도 성적 규칙의 경계 사례를 찾을 수 있다. 예를 들어 [lower_letter]를 적용하면
-- 다음 정리가 주장하듯 결과가 항상 더 낮을 것으로 예상할 수 있다. 그런데 이 정리는 증명할 수 없다.
-- 이유가 무엇일까?
-- Theorem lower_letter_lowers: forall (l : letter),
--   letter_comparison (lower_letter l) l = Lt.
-- Proof.
--   intros l.
--   destruct l.
--   - simpl. reflexivity.
--   - simpl. reflexivity.
--   - simpl. reflexivity.
--   - simpl. reflexivity.
--   - simpl. (* We get stuck here. *)
-- 여기에서 더 진행할 수 없다.
-- Abort.
--
-- (** The problem, of course, has to do with the "edge case" of lowering
--     [F], as we can see like this: *)
-- 문제는 다음처럼 [F]를 더 낮추려는 경계 사례에서 생긴다.

theorem lower_letter_F_is_F : lowerLetter .F = .F := rfl

-- Theorem lower_letter_F_is_F:
--   lower_letter F = F.
-- Proof.
--   simpl. reflexivity.
-- Qed.
--
-- (** With this insight, we can state a better version of the lower
--     letter theorem that actually is provable.  In this version, the
--     hypothesis about [F] says that [F] is strictly smaller than [l],
--     which rules out the problematic case above. In other words, as
--     long as [l] is bigger than [F], it will be lowered. *)
-- 이를 반영하면 실제로 증명할 수 있는 명제를 만들 수 있다. 새 명제는 [F]가 [l]보다 엄격하게 낮다고
-- 가정해서 문제가 된 경우를 제외한다. 다시 말해 [l]이 [F]보다 높다면 반드시 등급이 내려간다.
-- (** **** Exercise: 2 stars, standard (lower_letter_lowers)
-- **** 연습문제: 별 2개, 표준 (lower_letter_lowers)
--
--     Prove the following theorem. *)
-- 다음 정리를 증명한다.
--

theorem lower_letter_lowers (l : Letter) (h : letterComparison .F l = .lt) :
    letterComparison (lowerLetter l) l = .lt := by
  cases l <;> first | rfl | contradiction

-- Theorem lower_letter_lowers:
--   forall (l : letter),
--     letter_comparison F l = Lt ->
--     letter_comparison (lower_letter l) l = Lt.
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard (lower_grade)
-- **** 연습문제: 별 2개, 표준 (lower_grade)
--
--     We can now use the [lower_letter] definition as a helper to define
--     what it means to lower a grade by one step.  Complete the
--     definition below so that it sends a grade [g] to one step lower
--     (unless it is already [Grade F Minus], which should remain
--     unchanged).  Once you have implemented it correctly, the subsequent
--     "unit test" examples should hold trivially.
-- 이제 [lower_letter]를 이용해 성적을 한 단계 내리는 함수를 정의할 수 있다. 아래 정의를 완성해
-- 등급 [g]를 한 단계 낮춘다. 단, 이미 [Grade F Minus]이면 그대로 둔다. 올바르게 구현했다면
-- 이어지는 단위 테스트 예제는 간단히 증명된다.
--
--     Hint: To make this a succinct definition that is easy to prove
--     properties about, you will probably want to use nested pattern
--     matching. The outer match should not match on the specific letter
--     component of the grade -- it should consider only the modifier.
--     You should definitely _not_ try to enumerate all of the
--     cases.
-- 힌트: 정의를 짧게 유지하면서 성질도 쉽게 증명하려면 패턴 매칭을 중첩하는 방법이 좋다. 바깥쪽
-- match에서는 등급의 문자를 구체적으로 나누지 말고 기호만 구분한다. 가능한 경우를 모두 나열하지
-- 않는다.
--
--     Our solution is under 10 lines of code total. *)
-- 책의 풀이에 쓰인 코드는 모두 합해 10줄이 채 되지 않는다.

def lowerGrade (g : Grade) : Grade := sorry

example : lowerGrade ⟨.A, .Plus⟩ = ⟨.A, .Natural⟩ := by sorry
example : lowerGrade ⟨.A, .Natural⟩ = ⟨.A, .Minus⟩ := by sorry
example : lowerGrade ⟨.A, .Minus⟩ = ⟨.B, .Plus⟩ := by sorry
example : lowerGrade ⟨.B, .Plus⟩ = ⟨.B, .Natural⟩ := by sorry
example : lowerGrade ⟨.F, .Natural⟩ = ⟨.F, .Minus⟩ := by sorry
example : lowerGrade (lowerGrade ⟨.B, .Minus⟩) = ⟨.C, .Natural⟩ := by sorry
example : lowerGrade (lowerGrade (lowerGrade ⟨.B, .Minus⟩)) = ⟨.C, .Minus⟩ := by sorry

-- Definition lower_grade (g : grade) : grade
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Example lower_grade_A_Plus :
--   lower_grade (Grade A Plus) = (Grade A Natural).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_A_Natural :
--   lower_grade (Grade A Natural) = (Grade A Minus).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_A_Minus :
--   lower_grade (Grade A Minus) = (Grade B Plus).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_B_Plus :
--   lower_grade (Grade B Plus) = (Grade B Natural).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_F_Natural :
--   lower_grade (Grade F Natural) = (Grade F Minus).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_twice :
--   lower_grade (lower_grade (Grade B Minus)) = (Grade C Natural).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- Example lower_grade_thrice :
--   lower_grade (lower_grade (lower_grade (Grade B Minus))) = (Grade C Minus).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (** Rocq makes no distinction between an [Example] and a [Theorem]. We
--     state the following as a [Theorem] only as a hint that we will use
--     it in proofs below. *)
-- Rocq는 [Example]과 [Theorem]을 구분하지 않는다. 다음 명제를 [Theorem]으로 적은 것은 뒤의
-- 증명에서 다시 쓸 것임을 알리기 위해서다.

theorem lower_grade_F_Minus : lowerGrade ⟨.F, .Minus⟩ = ⟨.F, .Minus⟩ := by sorry

-- Theorem lower_grade_F_Minus : lower_grade (Grade F Minus) = (Grade F Minus).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (* GRADE_THEOREM 0.25: lower_grade_A_Plus *)
-- (* GRADE_THEOREM 0.25: lower_grade_A_Natural *)
-- (* GRADE_THEOREM 0.25: lower_grade_A_Minus *)
-- (* GRADE_THEOREM 0.25: lower_grade_B_Plus *)
-- (* GRADE_THEOREM 0.25: lower_grade_F_Natural *)
-- (* GRADE_THEOREM 0.25: lower_grade_twice *)
-- (* GRADE_THEOREM 0.25: lower_grade_thrice *)
-- (* GRADE_THEOREM 0.25: lower_grade_F_Minus
--
--     [] *)
--
-- (** **** Exercise: 3 stars, standard (lower_grade_lowers)
-- **** 연습문제: 별 3개, 표준 (lower_grade_lowers)
--
--     Prove the following theorem, which says that, as long as the grade
--     starts out above F-, the [lower_grade] option does indeed lower
--     the grade.  As usual, destructing everything in sight is _not_ a
--     good idea.  Judicious use of [destruct] along with rewriting is a
--     better strategy.
-- 처음 성적이 F-보다 높으면 [lower_grade]를 적용했을 때 실제로 성적이 내려간다는 다음 정리를
-- 증명한다. 여기서도 눈에 보이는 값을 전부 나누기보다는 필요한 곳에만 [destruct]를 적용하고 등식을
-- 이용해 다시 쓰는 편이 낫다.
--
--     Hint: If you defined your [grade_comparison] function as suggested,
--     you will only need to destruct a [letter] in one case.
--     The case for [F] will probably benefit from [lower_grade_F_Minus].
-- 힌트: 앞에서 제안한 대로 [grade_comparison]을 정의했다면 한 경우에만 [letter]를 분해하면 된다.
-- [F]인 경우에는 [lower_grade_F_Minus]가 도움이 될 수 있다.
--   *)

theorem lower_grade_lowers (g : Grade) (h : gradeComparison ⟨.F, .Minus⟩ g = .lt) :
    gradeComparison (lowerGrade g) g = .lt := by sorry

-- Theorem lower_grade_lowers :
--   forall (g : grade),
--     grade_comparison (Grade F Minus) g = Lt ->
--     grade_comparison (lower_grade g) g = Lt.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** Now that we have implemented and tested a function that lowers a
--     grade by one step, we can implement a specific late-days policy.
--     Given a number of [late_days], the [apply_late_policy] function
--     computes the final grade from [g], the initial grade.
-- 성적을 한 단계 내리는 함수를 구현하고 테스트했으니 구체적인 지각 규칙을 구현해 보자.
-- [apply_late_policy]는 지각 일수 [late_days]와 최초 등급 [g]로부터 최종 등급을 계산한다.
--
--     This function encodes the following policy:
-- 이 함수에 담긴 규칙은 다음과 같다.
--
--       # late days     penalty
-- # 지각 일수와 감점
--          0 - 8        no penalty
--          9 - 16       lower grade by one step (A+ => A, A => A-, A- => B+, etc.)
--         17 - 20       lower grade by two steps
--           >= 21       lower grade by three steps (a whole letter)
-- 0~8일은 감점이 없다. 9~16일은 한 단계 낮춘다(A+는 A, A는 A-, A-는 B+ 등). 17~20일은 두 단계
-- 낮추고, 21일 이상은 세 단계, 곧 문자 등급 하나만큼 낮춘다.
-- *)

def applyLatePolicy (lateDays : Nat) (g : Grade) : Grade :=
  if lateDays < 9 then g
  else if lateDays < 17 then lowerGrade g
  else if lateDays < 21 then lowerGrade (lowerGrade g)
  else lowerGrade (lowerGrade (lowerGrade g))

-- Definition apply_late_policy (late_days : nat) (g : grade) : grade :=
--   if late_days <? 9 then g
--   else if late_days <? 17 then lower_grade g
--   else if late_days <? 21 then lower_grade (lower_grade g)
--   else lower_grade (lower_grade (lower_grade g)).
--
-- (** Sometimes it is useful to be able to "unfold" a definition to be
--     able to make progress on a proof.  Soon, we will see how to do this
--     in a much simpler way automatically, but for now, it is easy to prove
--     that a use of any definition like [apply_late_policy] is equal to its
--     right hand side just by using reflexivity.
-- 증명을 진행하려면 정의를 펼쳐야 할 때가 있다. 곧 이 일을 더 간단히 자동화하는 법도 살펴본다.
-- 지금은 [apply_late_policy] 같은 정의를 적용한 식과 그 정의의 우변이 같다는 것을 반사성만으로
-- 쉽게 증명할 수 있다.
--
--     This result is useful because it allows us to use [rewrite] to
--     expose the internals of the definition. *)
-- 이 결과를 [rewrite]에 사용하면 해당 정의의 내부 식이 드러난다.

theorem apply_late_policy_unfold (d : Nat) (g : Grade) :
    applyLatePolicy d g = (if d < 9 then g else if d < 17 then lowerGrade g
      else if d < 21 then lowerGrade (lowerGrade g)
      else lowerGrade (lowerGrade (lowerGrade g))) := rfl

-- Theorem apply_late_policy_unfold :
--   forall (late_days : nat) (g : grade),
--     (apply_late_policy late_days g)
--     =
--     (if late_days <? 9 then g  else
--        if late_days <? 17 then lower_grade g
--        else if late_days <? 21 then lower_grade (lower_grade g)
--             else lower_grade (lower_grade (lower_grade g))).
-- Proof.
--   intros. reflexivity.
-- Qed.
--
-- (** Now let's prove some properties about this policy. *)
-- 이제 이 규칙의 성질을 몇 가지 증명해 보자.
--
-- (** The next theorem states that if a student accrues no more than eight
--     late days throughout the semester, their grade is unaffected. It
--     is easy to prove: once you use the [apply_late_policy_unfold] you
--     can rewrite using the hypothesis. *)
-- 다음 정리는 한 학기 동안 지각 일수가 8일을 넘지 않으면 성적이 그대로라는 내용이다.
-- [apply_late_policy_unfold]를 적용한 뒤 가정을 이용해 다시 쓰면 쉽게 증명된다.
--
-- (** **** Exercise: 2 stars, standard (no_penalty_for_mostly_on_time) *)
-- **** 연습문제: 별 2개, 표준 (no_penalty_for_mostly_on_time)

theorem no_penalty_for_mostly_on_time (d : Nat) (g : Grade) (h : d < 9) :
    applyLatePolicy d g = g := by sorry

-- Theorem no_penalty_for_mostly_on_time :
--   forall (late_days : nat) (g : grade),
--     (late_days <? 9 = true) ->
--     apply_late_policy late_days g = g.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** The following theorem states that, if a student has between 9 and
--     16 late days, their final grade is lowered by one step. *)
-- 다음 정리는 지각 일수가 9일 이상 16일 이하이면 최종 성적이 한 단계 낮아진다는 내용이다.
--
-- (** **** Exercise: 2 stars, standard (graded_lowered_once) *)
-- **** 연습문제: 별 2개, 표준 (graded_lowered_once)

theorem grade_lowered_once (d : Nat) (g : Grade) (h₁ : ¬d < 9) (h₂ : d < 17) :
    applyLatePolicy d g = lowerGrade g := by sorry

end LateDays

-- Theorem grade_lowered_once :
--   forall (late_days : nat) (g : grade),
--     (late_days <? 9 = false) ->
--     (late_days <? 17 = true) ->
--     (apply_late_policy late_days g) = (lower_grade g).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
-- End LateDays.
--
-- (* ================================================================= *)
-- (** ** Binary Numerals *)
-- ** 이진수
--
-- (** **** Exercise: 3 stars, standard (binary)
-- **** 연습문제: 별 3개, 표준 (binary)
--
--     We can generalize our unary representation of natural numbers to
--     the more efficient binary representation by treating a binary
--     number as a sequence of constructors [B0] and [B1] (representing 0s
--     and 1s), terminated by a [Z]. For comparison, in the unary
--     representation, a number is a sequence of [S] constructors terminated
--     by an [O].
-- 자연수를 단항 표기보다 효율적인 이진 표기로 일반화할 수 있다. 이진수는 0과 1을 뜻하는 생성자
-- [B0]와 [B1]을 늘어놓고 마지막에 [Z]를 붙인다. 단항 표기에서는 [S]를 늘어놓고 마지막에 [O]를
-- 붙였던 것과 비교해 보자.
--
--     For example:
-- 예를 들면 다음과 같다.
--
--         decimal               binary                          unary
--            0                       Z                              O
--            1                    B1 Z                            S O
--            2                B0 (B1 Z)                        S (S O)
--            3                B1 (B1 Z)                     S (S (S O))
--            4            B0 (B0 (B1 Z))                 S (S (S (S O)))
--            5            B1 (B0 (B1 Z))              S (S (S (S (S O))))
--            6            B0 (B1 (B1 Z))           S (S (S (S (S (S O)))))
--            7            B1 (B1 (B1 Z))        S (S (S (S (S (S (S O))))))
--            8        B0 (B0 (B0 (B1 Z)))    S (S (S (S (S (S (S (S O)))))))
--
--     Note that the low-order bit is on the left and the high-order bit
--     is on the right -- the opposite of the way binary numbers are
--     usually written.  This choice makes them easier to manipulate.
-- 가장 낮은 자리의 비트가 왼쪽, 가장 높은 자리의 비트가 오른쪽에 있다. 보통 이진수를 쓰는 순서와
-- 반대지만 이쪽이 연산하기 쉽다.
--
--     (Comprehension check: What unary numeral does [B0 Z] represent?) *)
-- 이해했는지 확인해 보자. [B0 Z]를 단항 표기로 쓰면 어떤 수인가?
--

/-! ### Exercise: 3 stars, standard (binary) -/
-- ### 연습문제: 별 3개, 표준 (binary)

inductive Bin where
  | Z
  | B0 (n : Bin)
  | B1 (n : Bin)
  deriving Repr, DecidableEq

-- Inductive bin : Type :=
--   | Z
--   | B0 (n : bin)
--   | B1 (n : bin).
--
-- (** Complete the definitions below of an increment function [incr]
--     for binary numbers, and a function [bin_to_nat] to convert
--     binary numbers to unary numbers. *)
-- 이진수를 1 증가시키는 함수 [incr]와 이진수를 단항 표기의 자연수로 바꾸는 함수 [bin_to_nat]의
-- 정의를 완성한다.
--

def incr (m : Bin) : Bin := sorry

-- Fixpoint incr (m:bin) : bin
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--

def binToNat (m : Bin) : Nat := sorry

example : incr (.B1 .Z) = .B0 (.B1 .Z) := by sorry
example : incr (.B0 (.B1 .Z)) = .B1 (.B1 .Z) := by sorry
example : incr (.B1 (.B1 .Z)) = .B0 (.B0 (.B1 .Z)) := by sorry
example : binToNat (.B0 (.B1 .Z)) = 2 := by sorry
example : binToNat (incr (.B1 .Z)) = 1 + binToNat (.B1 .Z) := by sorry
example : binToNat (incr (incr (.B1 .Z))) = 2 + binToNat (.B1 .Z) := by sorry

example : binToNat (.B0 (.B0 (.B0 (.B1 .Z)))) = 8 := by sorry

-- Fixpoint bin_to_nat (m:bin) : nat
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (** The following "unit tests" of your increment and binary-to-unary
--     functions should pass after you have defined those functions correctly.
--     Of course, unit tests don't fully demonstrate the correctness of
--     your functions!  We'll return to that thought at the end of the
--     next chapter. *)
-- 두 함수를 올바르게 정의했다면 다음 단위 테스트들이 통과해야 한다. 물론 단위 테스트만으로 함수의
-- 정확성을 모두 보인 것은 아니다. 다음 장의 끝에서 다시 살펴보자.
--
-- Example test_bin_incr1 : (incr (B1 Z)) = B0 (B1 Z).
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr2 : (incr (B0 (B1 Z))) = B1 (B1 Z).
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr3 : (incr (B1 (B1 Z))) = B0 (B0 (B1 Z)).
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr4 : bin_to_nat (B0 (B1 Z)) = 2.
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr5 :
--         bin_to_nat (incr (B1 Z)) = 1 + bin_to_nat (B1 Z).
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr6 :
--         bin_to_nat (incr (incr (B1 Z))) = 2 + bin_to_nat (B1 Z).
-- (* FILL IN HERE *) Admitted.
--
-- Example test_bin_incr7 : bin_to_nat (B0 (B0 (B0 (B1 Z)))) = 8.
-- (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ################################################################# *)
-- (** * Optional: Testing Your Solutions *)
-- * 선택: 풀이를 테스트하는 방법
--
-- (** Each SF chapter comes with a test file containing scripts that
--     check whether you have solved the required exercises. If you're
--     using SF as part of a course, your instructor will likely be
--     running these test files to autograde your solutions. You can also
--     use these test files, if you like, to make sure you haven't missed
--     anything.
-- 《Software Foundations》의 각 장에는 필수 연습문제를 풀었는지 확인하는 테스트 스크립트가 들어
-- 있다. 수업에서 이 책을 쓴다면 담당 교수가 이 파일로 풀이를 자동 채점할 수 있다. 제출 전에 빠뜨린
-- 문제가 없는지 스스로 확인하는 데 써도 된다.
--
--     Important: This step is _optional_: if you've completed all the
--     non-optional exercises and Rocq accepts your answers, this already
--     shows that you are in good shape.
-- 이 단계는 선택 사항이다. 필수 문제를 모두 풀었고 Rocq가 답을 받아들였다면 이미 필요한 작업은 잘
-- 마친 셈이다.
--
--     The test file for this chapter is [BasicsTest.v]. To run it, make
--     sure you have saved [Basics.v] to disk.  Then first run
--     [rocq compile -Q . LF Basics.v] and then run [rocq compile -Q . LF BasicsTest.v];
--     or, if you have make installed, you can run [make BasicsTest.vo].
--     (Make sure you do this in a directory that also contains a file
--     named [_CoqProject] containing the single line [-Q . LF].)
-- 이 장의 테스트 파일은 [BasicsTest.v]다. 먼저 [Basics.v]를 디스크에 저장하고
-- [rocq compile -Q . LF Basics.v], [rocq compile -Q . LF BasicsTest.v]를 차례로 실행한다. make가
-- 설치되어 있다면 [make BasicsTest.vo]로 대신할 수 있다. 명령을 실행할 디렉터리에는 [-Q . LF] 한
-- 줄이 담긴 [_CoqProject] 파일도 있어야 한다.
--
--     If you accidentally deleted an exercise or changed its name, then
--     [make BasicsTest.vo] will fail with an error that tells you the
--     name of the missing exercise.  Otherwise, you will get a lot of
--     useful output:
-- 연습문제를 실수로 지우거나 이름을 바꿨다면 [make BasicsTest.vo]가 실패하면서 누락된 문제의
-- 이름을 알려 준다. 그런 문제가 없다면 다음 정보가 출력된다.
--
--     - First will be all the output produced by [Basics.v] itself.
-- - 먼저 [Basics.v] 자체가 생성한 출력이 모두 나온다.
--
--     - Second, for each required exercise, there is a report that tells
--       you its point value (the number of stars or some fraction
--       thereof if there are multiple parts to the exercise), whether
--       its type is ok, and what assumptions it relies upon.
-- - 다음으로 필수 문제마다 배점, 타입이 올바른지, 어떤 가정에 의존하는지 나온다. 배점은 별 개수에
-- 해당하며 여러 부분으로 나뉜 문제는 그 일부일 수 있다.
--
--       If the _type_ is not [ok], it means you proved the wrong thing:
--       most likely, you accidentally modified the theorem statement
--       while you were proving it.  The autograder won't give you any
--       points in this case, so make sure to correct the theorem.
-- 타입이 [ok]가 아니면 요구한 것과 다른 명제를 증명한 것이다. 대개 증명 중에 정리의 명제를 실수로
-- 수정했을 때 이런 일이 생긴다. 자동 채점에서는 점수를 받을 수 없으므로 정리를 바로잡는다.
--
--       The _assumptions_ are any unproved theorems which your solution
--       relies upon.  "Closed under the global context" is a fancy way
--       of saying "none": you have solved the exercise. (Hooray!)  On
--       the other hand, a list of axioms means you haven't fully solved
--       the exercise. (But see below regarding "Allowed Axioms.") If the
--       exercise name itself is in the list, that means you haven't
--       solved it; probably you have [Admitted] it.
-- ‘가정’은 풀이가 의존하는 미증명 정리다. “Closed under the global context”는 그런 가정이 없다는
-- 뜻이므로 문제를 다 풀었다. 반대로 공리 목록이 나오면 아직 풀이가 완성되지 않았다. 다만 아래의
-- “Allowed Axioms”는 예외다. 목록에 문제 자체의 이름이 있다면 그 문제를 풀지 않은 것으로,
-- [Admitted]로 끝냈을 가능성이 크다.
--
--     - Third, you will see the maximum number of points in standard and
--       advanced versions of the assignment.  That number is based on
--       the number of stars in the non-optional exercises.  (In the
--       present file, there are no advanced exercises.)
-- - 셋째로 일반 과제와 심화 과제 각각의 만점이 나온다. 필수 문제의 별 개수로 계산하며, 이 파일에는
-- 심화 문제가 없다.
--
--     - Fourth, you will see a list of "Allowed Axioms".  These are
--       unproven theorems that your solution is permitted to depend
--       upon, aside from the fundamental axioms of Rocq's logic.  You'll
--       probably see something about [functional_extensionality] for
--       this chapter; we'll cover what that means in a later chapter.
-- - 넷째로 “Allowed Axioms” 목록이 나온다. Rocq 논리의 기본 공리 외에, 풀이에서 사용해도 되는
-- 미증명 정리들이다. 이 장에서는 [functional_extensionality]가 보일 수 있다. 의미는 뒤에서 배운다.
--
--     - Finally, you will see a summary of whether you have solved each
--       exercise.  Note that summary does not include the critical
--       information of whether the type is ok (that is, whether you
--       accidentally changed the theorem statement): you have to look
--       above for that information.
-- - 마지막에는 각 문제를 풀었는지 요약이 나온다. 이 요약에는 타입이 올바른지, 곧 정리의 명제를
-- 실수로 바꾸지 않았는지를 알려 주는 중요한 정보가 빠져 있다. 그 내용은 위에서 확인해야 한다.
--
--     Exercises that are manually graded will also show up in the
--     output.  But since they have to be graded by a human, the test
--     script won't be able to tell you much about them.  *)
-- 사람이 직접 채점하는 문제도 출력에 나온다. 다만 사람의 판단이 필요하므로 테스트 스크립트가 알려
-- 줄 수 있는 내용은 많지 않다.
--
-- (* 2026-08-24 09:55 *)

end LF.Basics
