import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.HL.Imp

import SoftwareFoundation.«02_PLF».Support.SFLCompat

-- Lean 학생판 출처 https://www.engineering.upenn.edu/~cis5000/current/sf-lean/hl/sf-hl-lean.zip

-- (** * Hoare: Hoare Logic, Part I *)
-- * Hoare: 호어 논리 1부
--
-- Set Warnings "-notation-overridden".
-- From PLF Require Import Maps.
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import PeanoNat. Import Nat.
-- From Stdlib Require Import Lia.
-- From PLF Require Export Imp.
--
-- (** In the final chaper of _Logical Foundations_ (_Software
--     Foundations_, volume 1), we began applying the mathematical tools
--     developed in the first part of the course to studying the theory
--     of a small programming language, Imp.
-- _Software Foundations_ 1권 _Logical Foundations_의 마지막 장에서는 강의 앞부분에서 익힌 수학적
-- 도구로 작은 프로그래밍 언어 Imp의 이론을 살펴보기 시작했다.
--
--     - We defined a type of _abstract syntax trees_ for Imp, together
--       with an _evaluation relation_ (a partial function on states)
--       that specifies the _operational semantics_ of programs.
-- - Imp의 _추상 구문 트리_를 나타내는 타입과 프로그램의 _연산 의미론_을 규정하는 _평가 관계_를
-- 정의했다. 이 관계는 상태에서 상태로 가는 부분 함수다.
--
--       The language we defined, though small, captures some of the key
--       features of full-blown languages like C, C++, and Java,
--       including the fundamental notion of mutable state and some
--       common control structures.
-- Imp는 작은 언어지만 변경 가능한 상태와 흔히 쓰는 제어 구조를 갖췄다. C, C++, Java 같은
-- 언어에서도 핵심이 되는 기능들이다.
--
--     - We proved a number of _metatheoretic properties_ -- "meta" in
--       the sense that they are properties of the language as a whole,
--       rather than of particular programs in the language.  These
--       included:
-- - 여러 _메타이론적 성질_을 증명했다. 여기서 ‘메타’는 개별 프로그램이 아니라 언어 전체에 관한
-- 성질이라는 뜻이다. 다음이 그 예다.
--
--         - determinism of evaluation
-- - 평가 결과의 결정성
--
--         - equivalence of some different ways of writing down the
--           definitions (e.g., functional and relational definitions of
--           arithmetic expression evaluation)
-- - 같은 개념을 서로 다르게 정의했을 때의 동치성. 예를 들어 산술식 평가는 함수로 정의해도 관계로
-- 정의해도 결과가 같다.
--
--         - guaranteed termination of certain classes of programs
-- - 특정 부류의 프로그램이 반드시 종료한다는 성질
--
--         - correctness (in the sense of preserving meaning) of a number
--           of useful program transformations
-- - 여러 유용한 프로그램 변환의 정확성. 여기서 정확성이란 변환이 프로그램의 의미를 보존한다는
-- 뜻이다.
--
--         - behavioral equivalence of programs (in the [Equiv]
--           chapter). *)
-- - 프로그램 간의 동작 동치([Equiv] 장)
--
-- (** If we stopped here, we would already have something useful: a set
--     of tools for defining and discussing programming languages and
--     language features that are mathematically precise, flexible, and
--     easy to work with, applied to a set of key properties.  All of
--     these properties are things that language designers, compiler
--     writers, and users might care about knowing.  Indeed, many of them
--     are so fundamental to our understanding of the programming
--     languages we deal with that we might not consciously recognize
--     them as "theorems."  But properties that seem intuitively obvious
--     can sometimes be quite subtle (sometimes also subtly wrong!).
-- 여기까지만 해도 프로그래밍 언어와 그 기능을 수학적으로 엄밀하면서도 유연하게 정의하고 논의할
-- 도구를 갖췄다. 또 이 도구로 언어 설계자와 컴파일러 개발자, 사용자 모두가 궁금해할 핵심 성질을
-- 증명했다. 그중에는 우리가 언어를 이해하는 데 너무나 기본적이어서 굳이 ‘정리’라고 의식하지 않는
-- 성질도 많다. 하지만 직관적으로 당연해 보이는 성질이 알고 보면 미묘할 수 있고, 미처 눈치채지 못한
-- 부분에서 틀리기도 한다.
--
--     We'll return to the theme of metatheoretic properties of whole
--     languages later in this volume when we discuss _types_ and _type
--     soundness_.  In this chapter, though, we turn to a different set
--     of issues.
-- 이 책 뒷부분에서 _타입_과 _타입 건전성_을 다룰 때 언어 전체의 메타이론적 성질로 돌아온다. 이
-- 장에서는 다른 문제를 살펴보자.
-- *)
-- (** Our goal in this chapter is to develop the tools to work through
--     some simple examples of _program verification_ -- i.e., to use the
--     precise definition of Imp to prove formally that particular
--     programs satisfy particular specifications of their behavior.
-- 이 장의 목표는 간단한 _프로그램 검증_ 예제를 풀어 볼 도구를 마련하는 것이다. Imp의 엄밀한 정의를
-- 바탕으로 개별 프로그램이 주어진 동작 명세를 만족한다는 사실을 형식적으로 증명한다.
--
--     We'll develop a reasoning system called _Floyd-Hoare Logic_ --
--     often shortened to just _Hoare Logic_ -- in which each of the
--     syntactic constructs of Imp is equipped with a generic "proof
--     rule" that can be used to reason compositionally about the
--     correctness of programs involving this construct. *)
-- 이를 위해 _플로이드-호어 논리_, 줄여서 _호어 논리_라고 부르는 추론 체계를 만든다. Imp의 각
-- 구문에 일반적인 ‘증명 규칙’을 하나씩 대응시켜, 구문을 조합해 프로그램을 만들듯 각 부분의 증명을
-- 조합해 프로그램 전체의 정확성을 증명한다.
--
-- (** Hoare Logic originated in the 1960s, and it continues to be the
--     subject of intensive research right up to the present day.  It
--     lies at the core of a multitude of tools that are being used in
--     academia and industry to specify and verify real software systems. *)
-- 호어 논리는 1960년대에 등장했으며 지금도 활발히 연구되고 있다. 학계와 산업계에서 실제 소프트웨어
-- 시스템을 명세하고 검증하는 많은 도구가 호어 논리를 바탕으로 한다.
--
-- (** Hoare Logic combines two beautiful ideas: a natural way of writing
--     down _specifications_ of programs, and a _structured proof
--     technique_ for proving that programs are correct with respect to
--     such specifications -- where by "structured" we mean that the
--     structure of proofs directly mirrors the structure of the programs
--     that they are about. *)
-- 호어 논리는 두 가지 아이디어를 결합한다. 프로그램의 _명세_를 자연스럽게 쓰는 표기법과,
-- 프로그램이 그 명세를 만족한다는 사실을 보이는 _구조적 증명 기법_이다. 여기서 ‘구조적’이라는 말은
-- 증명의 구조가 대상 프로그램의 구조를 그대로 따른다는 뜻이다.
--
-- (* ################################################################# *)

--  # Hoare: Hoare Logic, Part I
-- # Hoare: 호어 논리 1부

--  In the Imp and Equiv chapters, we built up the mathematical machinery
--  for talking about Imp programs precisely — an evaluation relation
--  giving their operational semantics, and a notion of behavioral
--  equivalence for judging when two programs do the same thing. We now
--  turn to a different kind of question: whether a single program behaves
--  the way we intend.
-- Imp와 Equiv 장에서는 Imp 프로그램을 엄밀하게 논의할 수학적 도구를 마련했다. 평가 관계로
-- 프로그램의 연산 의미론을 정하고, 동작 동치를 통해 두 프로그램이 같은 일을 하는지 판단했다. 이제
-- 시선을 개별 프로그램으로 돌려, 한 프로그램이 우리가 의도한 대로 동작하는지 살펴보자.
--
--  Our goal in this chapter is to develop the tools for simple *program
--  verification*: using the precise definition of Imp to prove, formally,
--  that particular programs satisfy particular specifications of their
--  behavior. We'll develop a reasoning system called *Floyd-Hoare Logic* —
--  usually shortened to *Hoare Logic* — that equips each syntactic
--  construct of Imp with a generic "proof rule," so that the structure of
--  a correctness proof mirrors the structure of the program it is about.
--  First developed in the 1960s, Hoare Logic remains the basis of a
--  multitude of tools used in academia and industry to specify and verify
--  real software systems.
-- 이 장의 목표는 간단한 *프로그램 검증*에 필요한 도구를 마련하는 것이다. Imp의 엄밀한 정의를
-- 사용해 개별 프로그램이 그 동작에 관한 명세를 만족함을 형식적으로 증명한다. 이를 위해
-- *플로이드-호어 논리*, 줄여서 *호어 논리*라고 부르는 추론 체계를 만든다. Imp의 각 구문에 일반적인
-- ‘증명 규칙’을 하나씩 대응시키면 프로그램의 구조를 따라 정확성 증명을 구성할 수 있다. 1960년대에
-- 처음 개발된 호어 논리는 오늘날에도 학계와 산업계에서 실제 소프트웨어 시스템을 명세하고 검증하는
-- 많은 도구의 기반이다.
--
--  Hoare Logic combines two beautiful ideas: a natural way of writing down
--  *specifications* of programs, and a *structured proof technique* for
--  proving that programs are correct with respect to such specifications —
--  where by "structured" we mean that the structure of proofs directly
--  mirrors the structure of the programs that they are about.
-- 호어 논리는 두 가지 아이디어를 결합한다. 프로그램의 *명세*를 자연스럽게 쓰는 표기법과,
-- 프로그램이 그 명세를 만족한다는 사실을 보이는 *구조적 증명 기법*이다. 여기서 ‘구조적’이라는 말은
-- 증명의 구조가 대상 프로그램의 구조를 그대로 따른다는 뜻이다.


-- (** * Assertions *)
-- * 단언
--
-- (** An _assertion_ is a logical claim about the state of a program's
--     memory -- formally, a property of [state]s. *)
-- _단언_은 프로그램의 메모리 상태에 관한 논리적 주장이다. 형식적으로는 [state]가 만족할 수 있는
-- 성질이다.
--
-- Definition Assertion := state -> Prop.
--
-- (** For example,
-- 예를 들어 다음과 같다.
--
--     - [fun st => st X = 3] holds for states [st] in which value of [X]
--       is [3],
-- - [fun st => st X = 3]은 [X]의 값이 [3]인 상태 [st]에서 성립한다.
--
--     - [fun st => True] hold for all states, and
-- - [fun st => True]는 모든 상태에서 성립한다.
--
--     - [fun st => False] holds for no states. *)
-- - [fun st => False]는 어떤 상태에서도 성립하지 않는다.
--
-- (** **** Exercise: 1 star, standard, optional (assertions)
-- **** 연습문제: 별 1개, 표준, 선택 (assertions)
--
--     Paraphrase the following assertions in English (or your favorite
--     natural language). *)
-- 다음 단언을 영어 또는 자신에게 익숙한 자연어로 풀어 써 보자.
--
-- Module ExAssertions.
-- Definition assertion1 : Assertion := fun st => st X <= st Y.
-- Definition assertion2 : Assertion :=
--   fun st => st X = 3 \/ st X <= st Y.
-- Definition assertion3 : Assertion :=
--   fun st => st Z * st Z <= st X /\
--             ~ (((S (st Z)) * (S (st Z))) <= st X).
-- Definition assertion4 : Assertion :=
--   fun st => st Z = max (st X) (st Y).
-- (* FILL IN HERE *)
-- End ExAssertions.
-- (** [] *)
--
-- (* ================================================================= *)

--  ## Assertions
-- ## 단언

--  An *assertion* is a logical claim about the state of a program's memory
--  — formally, a predicate of `State`s.
-- *단언*은 프로그램의 메모리 상태에 관한 논리적 주장이다. 형식적으로는 `State`에 대한 술어다.

open scoped Com MyGetElem KVPair
open Com

abbrev Assertion := State → Prop

--  For example,
-- 예를 들어 다음과 같다.
--  - `fun st => st[X] = 3` holds for states `st` in which the value of `X`
--    is `3`,
-- - `fun st => st[X] = 3`은 `X`의 값이 `3`인 상태 `st`에서 성립한다.
--  - `fun st => True` holds for all states, and
-- - `fun st => True`는 모든 상태에서 성립한다.
--  - `fun st => False` holds for no states.
-- - `fun st => False`는 어떤 상태에서도 성립하지 않는다.

--   ----------------------------------------

--  _Quiz:_

--  Paraphrase the following assertions in English (i.e., say which states
--  satisfy them)
-- 다음 단언을 영어로 풀어 써 보자. 각 단언이 어떤 상태에서 성립하는지 설명하면 된다.
--
--  (A) `fun st => st[X] ≤ st[Y]`
--
--  (B) `fun st => st[X] = 3 ∨ st[X] ≤ st[Y]`
--
--  (C)
--  `fun st => st[Z] * st[Z] ≤ st[X] ∧ ¬ ((st[Z] + 1) * (st[Z] + 1) ≤ st[X])`

--   ----------------------------------------

--  ### Exercise (1 star): assertions (Optional) ⭐
-- ### 연습문제(별 1개): assertions (선택) ⭐

--  Paraphrase the following assertions in English (or your favorite
--  natural language).
-- 다음 단언을 영어 또는 자신에게 익숙한 자연어로 풀어 써 보자.

namespace PLF.Hoare

abbrev ArithmeticAssertion := State → Nat

def assert_of_Prop (p : Prop) : Assertion := fun _ => p

def Aexp_of_nat (n : Nat) : ArithmeticAssertion := fun _ => n

def Aexp_of_aexp (a : Aexp) : ArithmeticAssertion := fun st => a.eval st

end PLF.Hoare

namespace ExAssertions
def assertion1 : Assertion := fun st => st[X] ≤ st[Y]
def assertion2 : Assertion :=
  fun st => st[X] = 3 ∨ st[X] ≤ st[Y]
def assertion3 : Assertion :=
  fun st => st[Z] * st[Z] ≤ st[X] ∧
            ¬ ((st[Z] + 1) * (st[Z] + 1) ≤ st[X])
def assertion4 : Assertion :=
  fun st => st[Z] = max st[X] st[Y]

end ExAssertions


-- (** ** Notations for Assertions *)
-- ** 단언의 표기법
--
-- (** This way of writing assertions can be a little bit heavy,
--     for two reasons: (1) every single assertion that we ever write is
--     going to begin with [fun st => ]; and (2) this state [st] is the
--     only one that we ever use to look up variables in assertions (we
--     will almost never need to talk about two different memory states at the
--     same time).  For discussing examples informally, we'll adopt some
--     simplifying conventions: we'll drop the initial [fun st =>], and
--     we'll write just [X] to mean [st X].  Thus, instead of writing
-- 이렇게 단언을 쓰면 두 가지 이유로 표기가 번거롭다. 첫째, 단언은 항상 [fun st => ]로 시작한다.
-- 둘째, 단언에서 변숫값을 조회할 때 쓰는 상태는 항상 이 [st]다. 서로 다른 메모리 상태 두 개를
-- 한꺼번에 언급할 일은 거의 없다. 그래서 예제를 비형식적으로 설명할 때는 앞의 [fun st =>]를
-- 생략하고 [st X]를 [X]라고만 쓰기로 하자. 예를 들어 다음 식을
--
--       fun st => st X = m
--
--     we'll write just
-- 이렇게 줄여 쓴다.
--
--       {{ X = m }}.
-- *)
--
-- (** Here the "doubly curly" braces [{{] and [}}] delimit
--     the scope of an assertion.  We'll see more examples below. *)
-- 여기서 겹중괄호 [{{]와 [}}]는 단언의 범위를 표시한다. 아래 예제에서도 이 표기를 볼 수 있다.
--
-- (** This example also illustrates a convention that we'll use
--     throughout the Hoare Logic chapters: in informal assertions,
--     capital letters like [X], [Y], and [Z] are Imp variables, while
--     lowercase letters like [x], [y], [m], and [n] are ordinary Rocq
--     variables (of type [nat]).  This is why, when translating from
--     informal to formal, we replace [X] with [st X] but leave [m]
--     alone.
-- 이 예제에는 호어 논리를 다루는 장 전체에서 쓸 약속이 하나 더 있다. 비형식적으로 쓴 단언에서 [X],
-- [Y], [Z] 같은 대문자는 Imp 변수이고, [x], [y], [m], [n] 같은 소문자는 [nat] 타입의 일반 Rocq
-- 변수다. 그래서 형식적인 표현으로 옮길 때 [X]는 [st X]로 바꾸고 [m]은 그대로 둔다.
--
--     The convention described above can be implemented in Rocq with a
--     little syntax magic, using coercions and annotation scopes, much
--     as we did with the [<{ com }>] notation in [Imp]. This new
--     notation automatically lifts [aexp]s, numbers, and [Prop]s into
--     [Assertion]s when they appear in the [{{ _ }}] scope, or when Rocq
--     knows that the type of an expression is [Assertion].
-- [Imp]에서 [<{ com }>] 표기를 만들 때처럼 강제 변환과 표기 범위를 활용하면 이 약속을 Rocq에서도
-- 구현할 수 있다. [{{ _ }}] 안에서 쓰거나 Rocq이 식의 타입을 [Assertion]으로 알고 있으면 새 표기가
-- [aexp], 수, [Prop]을 자동으로 [Assertion]으로 올려 준다.
--
--     There is no need to understand the details of how these notation
--     hacks work, so we hide them in the HTML version of the notes.  (We
--     barely understand some of it ourselves!)  For the gory details,
--     see the Rocq development.  *)
-- 이 표기법의 구현을 이해할 필요는 없어 강의 노트의 HTML 버전에서는 접어 두었다. (사실 우리도 겨우
-- 이해한 부분이 있다!) 자세한 구현이 궁금하면 Rocq 소스를 참고하자.
--
-- Definition Aexp : Type := state -> nat.
--
-- Definition assert_of_Prop (P : Prop) : Assertion := fun _ => P.
-- Definition Aexp_of_nat (n : nat) : Aexp := fun _ => n.
--
-- Definition Aexp_of_aexp (a : aexp) : Aexp := fun st => aeval st a.
--
-- Coercion assert_of_Prop : Sortclass >-> Assertion.
-- Coercion Aexp_of_nat : nat >-> Aexp.
-- Coercion Aexp_of_aexp : aexp >-> Aexp.
--
-- Arguments assert_of_Prop /.
-- Arguments Aexp_of_nat /.
-- Arguments Aexp_of_aexp /.
--
-- Declare Custom Entry assn. (* The grammar for Hoare logic Assertions *)
-- 호어 논리 단언의 문법
-- Declare Scope assertion_scope.
-- Bind Scope assertion_scope with Assertion.
-- Bind Scope assertion_scope with Aexp.
-- Delimit Scope assertion_scope with assertion.
--
-- (** One small limitation of this approach is that we don't have
--     an automatic way to coerce a function application that appears
--     within an assertion to make appropriate use of the state when its
--     arguments should be interpets as Imp arithmetic expressions.
--     Instead, we introduce a notation [#f e1 .. en] that stands for [(fun
--     st => f (e1 st) .. (en st)], letting us manually mark such function
--     calls when they're needed as part of an assertion.  *)
-- 이 방법에는 작은 제약이 있다. 단언 안에서 함수를 호출할 때 인수를 Imp 산술식으로 해석해야
-- 한다면, 함수가 상태를 적절히 사용하도록 자동으로 변환할 방법이 없다. 그래서
-- [(fun st => f (e1 st) .. (en st)]를 뜻하는 [#f e1 .. en] 표기를 도입해, 단언에서 그런 호출이
-- 필요한 곳을 직접 표시한다.
--
-- Notation "# f x .. y" := (fun st => (.. (f ((x:Aexp) st)) .. ((y:Aexp) st)))
--                   (in custom assn at level 2,
--                   f constr at level 0, x custom assn at level 1,
--                   y custom assn at level 1) : assertion_scope.
--
-- Notation "P -> Q" := (fun st => (P:Assertion) st -> (Q:Assertion) st) (in custom assn at level 99, right associativity) : assertion_scope.
-- Notation "P <-> Q" := (fun st => (P:Assertion) st <-> (Q:Assertion) st) (in custom assn at level 95) : assertion_scope.
--
-- Notation "P \/ Q" := (fun st => (P:Assertion) st \/ (Q:Assertion) st) (in custom assn at level 85, right associativity) : assertion_scope.
-- Notation "P /\ Q" := (fun st => (P:Assertion) st /\ (Q:Assertion) st) (in custom assn at level 80, right associativity) : assertion_scope.
-- Notation "~ P" := (fun st => ~ ((P:Assertion) st)) (in custom assn at level 75, right associativity) : assertion_scope.
-- Notation "a = b" := (fun st => (a:Aexp) st = (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "a <> b" := (fun st => (a:Aexp) st <> (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "a <= b" := (fun st => (a:Aexp) st <= (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "a < b" := (fun st => (a:Aexp) st < (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "a >= b" := (fun st => (a:Aexp) st >= (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "a > b" := (fun st => (a:Aexp) st > (b:Aexp) st) (in custom assn at level 70) : assertion_scope.
-- Notation "'True'" := True.
-- Notation "'True'" := (fun st => True) (in custom assn at level 0) : assertion_scope.
-- Notation "'False'" := False.
-- Notation "'False'" := (fun st => False) (in custom assn at level 0) : assertion_scope.
--
-- Notation "a + b" := (fun st => (a:Aexp) st + (b:Aexp) st) (in custom assn at level 50, left associativity) : assertion_scope.
-- Notation "a - b" := (fun st => (a:Aexp) st - (b:Aexp) st) (in custom assn at level 50, left associativity) : assertion_scope.
-- Notation "a * b" := (fun st => (a:Aexp) st * (b:Aexp) st) (in custom assn at level 40, left associativity) : assertion_scope.
--
-- Notation "( x )" := x (in custom assn at level 0, x at level 99) : assertion_scope.
--
-- (** Occasionally we need to "escape" a raw "Rocq-defined" function to express
--     a particularly complicated assertion.  We can do that using a [$] prefix,
--     as in [{{ $(raw_rocq) }}].
-- 복잡한 단언을 나타내려면 가끔 단언의 표기법을 벗어나 Rocq으로 직접 정의한 함수를 써야 한다.
-- [{{ $(raw_rocq) }}]처럼 [$] 접두사를 붙이면 된다.
--
--     For example, [{{ $(fun st => forall X, st X = 0) }}] indicates an assertion that
--     every variable of [X] maps to [0] in the given state.
-- 예를 들어 [{{ $(fun st => forall X, st X = 0) }}]는 주어진 상태에서 모든 변수 [X]의 값이 [0]이라는
-- 단언이다.
--  *)
--
-- Notation "$ f" := f (in custom assn at level 0, f constr at level 0) : assertion_scope.
-- Notation "x" := x (in custom assn at level 0, x constr at level 0) : assertion_scope.
--
-- Declare Scope hoare_spec_scope.
-- Open Scope hoare_spec_scope.
--
-- Notation "{{ e }}" := e (at level 2, e custom assn at level 99) : assertion_scope.
-- Open Scope assertion_scope.
--
-- (* ================================================================= *)

--  ### Notations for Assertions
-- ### 단언의 표기법

--  This way of writing assertions can be a little bit heavy, for two
--  reasons: (1) every single assertion that we ever write is going to
--  begin with `fun st => `; and (2) this state `st` is the only one that
--  we ever use to look up variables in assertions (we will almost never
--  need to talk about two different memory states at the same time). For
--  discussing examples informally, we'll adopt some simplifying
--  conventions: we'll drop the initial `fun st =>`, and we'll write just
--  `X` to mean `st[X]`. Thus, instead of writing
-- 이렇게 단언을 적으면 두 가지 이유로 표기가 번거롭다. 첫째, 모든 단언이 `fun st => `로 시작한다.
-- 둘째, 단언 안에서 변숫값을 조회하는 데 쓰는 상태는 늘 이 `st`다. 서로 다른 메모리 상태 두 개를
-- 한꺼번에 언급할 일은 거의 없다. 그래서 예제를 비형식적으로 설명할 때는 앞의 `fun st =>`를
-- 생략하고 `st[X]`를 `X`라고만 쓰기로 하자. 예를 들어 다음 식을
--
--      fun st => st[X] = m
--
--  we'll write just
-- 이렇게 줄여 쓴다.
--
--      {{ X = m }}.
--
--  Here the "doubly curly" braces `{{` and `}}` delimit the scope of an
--  assertion. We'll see more examples below.
-- 여기서 겹중괄호 `{{`와 `}}`는 단언의 범위를 표시한다. 아래 예제에서도 이 표기를 볼 수 있다.
--
--  This example also illustrates a convention that we'll use throughout
--  the Hoare Logic chapters: in informal assertions, capital letters like
--  `X`, `Y`, and `Z` are Imp variables, while lowercase letters like `x`,
--  `y`, `m`, and `n` are ordinary Lean variables. This is why, when
--  translating from informal to formal, we replace `X` with `st[X]` but
--  leave `m` alone.
-- 이 예제에는 호어 논리를 다루는 장 전체에서 적용할 약속이 하나 더 있다. 비형식적으로 쓴 단언에서
-- `X`, `Y`, `Z` 같은 대문자는 Imp 변수이고, `x`, `y`, `m`, `n` 같은 소문자는 일반 Lean 변수다.
-- 그래서 형식적 표현으로 옮길 때 `X`는 `st[X]`로 바꾸고 `m`은 그대로 둔다.
--
--  The convention described above can be implemented with a little syntax
--  magic, much as we did with the `imp { … }` notation in Imp. This new
--  notation automatically lifts `Aexp`s, numbers, and `Prop`s into
--  `Assertion`s when they appear between the `{{ _ }}` brackets.
-- Imp 장에서 `imp { … }` 표기를 만들 때처럼 구문을 조금 손보면 이 약속을 구현할 수 있다. 새
-- 표기법은 `{{ _ }}` 안에 등장하는 `Aexp`, 수, `Prop`을 자동으로 `Assertion`으로 올려 준다.
--
--  There is no need to understand the details of how these notations work,
--  so we have tucked them away in a collapsible block below.
-- 표기법의 세부 구현까지 이해할 필요는 없다. 궁금할 때 펼쳐 볼 수 있도록 아래에 접어 두었다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation: Assertions)
-- 다음 세부 사항은 건너뛰어도 된다(표기법: 단언).
namespace Assertion

open Lean Elab Term Meta Imp.Elab

scoped syntax:max "assn(" ident "; " term ")" : term
scoped syntax:lead "{{" term "}}" : term

-- `: Assertion` guards that the resulting type is `State → Prop`.
-- `: Assertion`은 결과의 타입이 `State → Prop`인지 검사한다.
macro_rules
  | `({{ $t }}) =>
      `((fun st : _root_.State => assn(st; $t) : Assertion))

macro_rules
  | `(assn($st; $t)) => do
    let result ← match t with
      | `(($P)) => ``((assn($st; $P)))
      | `($l = $r) => ``(assn($st; $l) = assn($st; $r))
      | `($l + $r) => ``(assn($st; $l) + assn($st; $r))
      | `($l - $r) => ``(assn($st; $l) - assn($st; $r))
      | `($l * $r) => ``(assn($st; $l) * assn($st; $r))
      | `($l ≤ $r) => ``(assn($st; $l) ≤ assn($st; $r))
      | `($l < $r) => ``(assn($st; $l) < assn($st; $r))
      | `($l ≥ $r) => ``(assn($st; $l) ≥ assn($st; $r))
      | `($l > $r) => ``(assn($st; $l) > assn($st; $r))
      | `($l ∧ $r) => ``(assn($st; $l) ∧ assn($st; $r))
      | `($l ∨ $r) => ``(assn($st; $l) ∨ assn($st; $r))
      | `($l → $r) => ``(assn($st; $l) → assn($st; $r))
      | `($l ↔ $r) => ``(assn($st; $l) ↔ assn($st; $r))
      | `(¬ $p) => ``(¬ assn($st; $p))
      | `($f $args*) => do
        let mut result := f
        for arg in args do
          result ← `($result assn($st; $arg))
        pure result
      | _ => Macro.throwUnsupported
    return withSourceInfoOf t result

elab_rules : term
  | `(assn($st; $t:term)) => do
    let t ← elabTerm t none
    let ty ← whnf (← inferType t)
    tryPostponeIfMVar ty
    let st ← elabTerm st none
    match_expr ty with
    | String => mkAppM ``_root_.MyGetElem.getElem #[st, t]
    | Aexp => mkAppM ``Aexp.eval #[st, t]
    | Bexp => mkAppM ``Bexp.eval #[st, t]
    | _ =>
      match ty with
      | .forallE _ domain body _ =>
        if body.isProp &&
            (← isDefEq domain (mkConst ``_root_.State)) then
          pure <| mkApp t st
        else
          pure t
      | _ => pure t

end Assertion
open scoped Assertion
--  END DETAILS
-- 세부 설명 끝

--  Function applications inside assertions automatically interpret their
--  arguments in the current state. Thus, `{{ f e1 ... en }}` stands for
--  `fun st => f (e1 st) ... (en st)`.
-- 단언 안에서 함수를 호출하면 각 인수를 현재 상태에서 자동으로 해석한다. 따라서
-- `{{ f e1 ... en }}`은 `fun st => f (e1 st) ... (en st)`를 뜻한다.
--
--  Occasionally it is simpler to write an assertion directly as a Lean
--  function. A `fun st => …` can be placed inside the assertion notation
--  without an escape marker, and so can the name of an assertion.
-- 간혹 단언을 Lean 함수로 직접 쓰는 편이 간단하다. 단언 표기 안에 `fun st => …`를 별도 표시 없이
-- 그대로 적을 수 있으며, 단언의 이름도 마찬가지다.
--
--  For example, `{{ fun st => ∀ x, st[x] = 0 }}` indicates an assertion
--  that every variable maps to `0` in the given state.
-- 예를 들어 `{{ fun st => ∀ x, st[x] = 0 }}`은 주어진 상태에서 모든 변수의 값이 `0`이라는
-- 단언이다.
--
--  (An assertion obtained by *applying* a function to arguments, say
--  `f x y`, must be written as `fun st => f x y st`, since the notation
--  would otherwise interpret `x` and `y` in the current state. We will see
--  an example in the `havoc` exercise at the end of the chapter.)
-- (함수를 인수에 *적용해서* 얻은 단언, 예를 들어 `f x y`는 `fun st => f x y st`로 적어야 한다.
-- 그렇지 않으면 단언 표기가 `x`와 `y`를 현재 상태에서 해석하기 때문이다. 이 장 끝의 `havoc`
-- 연습문제에서 그 예를 볼 수 있다.)

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: printing assertions back)
--  As in the Imp chapter, the assertion notation above is *input* only:
--  Lean reads `{{ X ≤ 5 }}` but still prints the underlying function by
--  default. The delaborators below close the loop for plain assertions: a
--  state lambda whose body Lean can rebuild is printed back in `{{ … }}`
--  notation, and an assertion Lean cannot rebuild falls back to the raw
--  `fun st => …` form, which is exactly this notation's escape syntax, so
--  what you see is always valid input. Each time a new notation involving
--  assertions appears below (implication, Hoare triples, substitution), a
--  small delaborator defined next to it will extend this printing to cover
--  it. As before, there is no need to understand the details.
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 단언 출력). Imp 장에서처럼 위 단언 표기는
-- *입력*에만 적용된다. Lean은 `{{ X ≤ 5 }}`를 읽을 수 있지만 기본적으로 내부의 함수를 출력한다.
-- 아래의 역정교화기(delaborator)는 일반적인 단언을 다시 표기법으로 출력한다. Lean이 본문을
-- 재구성할 수 있는 상태 람다는 `{{ … }}`로 표시하고, 재구성할 수 없으면 `fun st => …`를 그대로
-- 출력한다. 이 람다 자체가 단언 안에 직접 쓸 수 있는 형식이라 출력은 언제나 유효한 입력이다.
-- 아래에 함의, 호어 삼중항, 치환 등 새 표기가 등장할 때마다 곁에 정의한 작은 역정교화기가 해당
-- 표기의 출력도 맡는다. 앞에서처럼 세부 사항을 모두 이해할 필요는 없다.

namespace Assertion.Delab

open Lean PrettyPrinter Delaborator SubExpr Imp.Elab Imp.Delab

private def getAssn (stx : Term) : Term :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
  match stx with
  | `({{ $P }}) => return P
  | _ => return stx

/-- Rebuild the surface form of an assertion body, undoing the state
threading the `assn` elaborator performs: `st[X]` prints as `X`,
`Aexp.eval st a` as `a`, `Bexp.eval st b = true` as `b`, an applied
assertion `P st` as `P`, and a subterm that does not mention the state
prints as itself. -/
-- `assn` 정교화기가 각 부분에 전달한 상태 인수를 걷어 내 단언 본문의 표면 구문을 복원한다. `st[X]`는
-- `X`, `Aexp.eval st a`는 `a`, `Bexp.eval st b = true`는 `b`, 상태에 적용한 단언 `P st`는 `P`로
-- 출력한다. 상태를 언급하지 않는 부분식은 그대로 출력한다.
partial def delabBody (stId : FVarId) : DelabM Term := do
  let e ← getExpr
  if !e.containsFVar stId then
    delab
  else
    match_expr e with
    | MyGetElem.getElem _ _ _ _ st k =>
      guard (st == .fvar stId)
      if let .lit (.strVal s) := k then
        `($(mkIdent (Name.mkSimple s)):ident)
      else
        withAppArg delab
    | Aexp.eval st _ =>
      guard (st == .fvar stId)
      withAppArg delab
    | HAdd.hAdd _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) +
        $(← withAppArg (delabBody stId)))
    | HSub.hSub _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) -
        $(← withAppArg (delabBody stId)))
    | HMul.hMul _ _ _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) *
        $(← withAppArg (delabBody stId)))
    | Eq _ l r =>
      -- `Bexp.eval st b = true` is the threaded form of a bare
      -- boolean `b`
-- `Bexp.eval st b = true`는 불 식 `b`에 상태 인수를 전달한 형태다.
      if r.isConstOf ``Bool.true && l.isAppOfArity ``Bexp.eval 2
          && l.appFn!.appArg! == .fvar stId then
        withAppFn <| withAppArg <| withAppArg delab
      else
        `($(← withAppFn <| withAppArg (delabBody stId)) =
          $(← withAppArg (delabBody stId)))
    | Ne _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≠
        $(← withAppArg (delabBody stId)))
    | LE.le _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≤
        $(← withAppArg (delabBody stId)))
    | LT.lt _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) <
        $(← withAppArg (delabBody stId)))
    | GE.ge _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ≥
        $(← withAppArg (delabBody stId)))
    | GT.gt _ _ _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) >
        $(← withAppArg (delabBody stId)))
    | And _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ∧
        $(← withAppArg (delabBody stId)))
    | Or _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ∨
        $(← withAppArg (delabBody stId)))
    | Iff _ _ =>
      `($(← withAppFn <| withAppArg (delabBody stId)) ↔
        $(← withAppArg (delabBody stId)))
    | Not _ =>
      `(¬ $(← withAppArg (delabBody stId)))
    | _ =>
      if e.isArrow then
        `($(← withBindingDomain (delabBody stId)) →
          $(← withBindingBody `h (delabBody stId)))
      else if let .app f v := e then
        if v == .fvar stId && !f.containsFVar stId then
          -- an applied assertion `P st` (or an applied escape
          -- lambda); the state applied to anything else (say
          -- `Result.normal st`) is not an assertion, so the whole
          -- lambda falls back to raw printing
-- 상태에 적용한 단언 `P st` 또는 상태에 적용한 직접 작성 람다를 처리한다. 다른 식에 상태를 적용한
-- 경우(예: `Result.normal st`)는 단언이 아니므로 람다 전체를 원래 형태로 출력한다.
          let fty ← Meta.whnfR (← Meta.inferType f)
          guard <| fty.isArrow && fty.bindingBody!.isProp
          guard <|
            ← Meta.isDefEq fty.bindingDomain! (mkConst ``_root_.State)
          if f.isLambda then
            -- an applied escape lambda `(fun st' => …) st`, which is
            -- what substituting a concrete assertion for a variable
            -- leaves behind: print its body with `st` in place of
            -- `st'`
-- 직접 작성한 람다를 적용한 `(fun st' => …) st`는 변수 자리에 구체적인 단언을 치환하면 남는
-- 식이다. 본문의 `st'` 자리에 `st`를 넣어 출력한다.
            descend (f.bindingBody!.instantiate1 v) 0 (delabBody stId)
          else
            -- only a name or a substitution reads back the same
            -- inside the braces: any other applied term (say
            -- `havoc_pre x Q st`) would have the state threaded
            -- through its arguments, so it keeps the escape form
-- 중괄호 안에서 다시 읽어도 의미가 같은 것은 이름과 치환뿐이다. 그 밖의 적용식(예:
-- `havoc_pre x Q st`)은 인수에 상태가 전달되어 의미가 달라지므로 직접 작성한 형태를 유지한다.
            guard <| f.isFVar || f.isConst || f.isMVar ||
              f.isAppOf `Assertion.subst
            withAppFn delab
        else
          `($(← withAppFn (delabBody stId))
            $(← withAppArg (delabBody stId)))
      else
        failure

/-- Print an `Assertion`-valued term as it appears inside `{{ … }}`: a
state lambda is un-threaded; a term the printer cannot rebuild falls
back to the lambda itself, which is exactly this notation's escape
form.  An applied lambda at the head of the body, `fun st => (fun
st' => …) st`, is reduced first so that the escape form stays a
single lambda. -/
-- `Assertion` 값인 항을 `{{ … }}` 안에서 보이는 형태로 출력한다. 상태 람다에서 암묵적으로 전달된
-- 상태 인수를 걷어 내고, 출력기가 재구성할 수 없으면 단언 표기의 직접 작성 형식인 원래 람다를
-- 쓴다. 본문 맨 앞이 `fun st => (fun st' => …) st`처럼 람다 적용이면 먼저 축약해 직접 작성 형식에
-- 람다가 하나만 남도록 한다.
partial def delabAssn : DelabM Term := do
  let e ← getExpr
  if e.isLambda then
    let e := e.updateLambdaE! e.bindingDomain! e.bindingBody!.headBeta
    descend e 0 do
      (withBindingBody' `st (pure ·.fvarId!) fun stId =>
          delabBody stId)
        <|> Delaborator.delab
  else
    delab

/-- Print an assertion-position argument: a state lambda gets the
`{{ … }}` notation; any other term (a named assertion, a substitution)
already reads well bare. -/
-- 단언 자리에 오는 인수를 출력한다. 상태 람다는 `{{ … }}`로 표시하고, 다른 항(이름이 붙은 단언이나
-- 치환)은 그대로 읽을 수 있으므로 감싸지 않는다.
def delabAssnArg (i : Nat) : DelabM Term := do
  if (← withNaryArg i getExpr).isLambda then
    `({{ $(← withNaryArg i delabAssn) }})
  else
    withNaryArg i Delaborator.delab

/-- Print a bare assertion lambda in `{{ … }}` notation.  Keyed on
lambdas at large, so the guards bail out cheaply unless the binder
is a `State` and the body is a proposition the printer can rebuild. -/
-- 별도 표기 없이 쓴 단언 람다를 `{{ … }}`로 출력한다. 모든 람다에 대해 호출되므로, 바인더가
-- `State`이고 본문이 출력기가 재구성할 수 있는 명제인 경우만 처리하고 나머지는 빠르게 건너뛴다.
@[delab lam]
def delabAssertion : Delab := whenPPOption getPPNotation do
  let e ← getExpr
  guard <| e.isLambda && e.bindingDomain!.isConstOf ``_root_.State
  let P ← withBindingBody' `st (pure ·.fvarId!) fun stId => do
    guard (← Meta.inferType (← getExpr)).isProp
    delabBody stId
  `({{ $P }})

/-- An existential over states, `∃ st, …`, is printed as a binder
rather than as `Exists {{ … }}`: its body is a state lambda, but not
an assertion. -/
-- 상태에 대한 존재 양화 `∃ st, …`는 `Exists {{ … }}`가 아니라 바인더 형태로 출력한다. 본문을
-- 추상화하면 상태 람다가 되지만 여기서는 단언으로 쓰이지 않기 때문이다.
@[delab app.Exists]
def delabExistsState : Delab := whenPPOption getPPNotation do
  let e ← getExpr
  guard <| e.isAppOfArity ``Exists 2
  let lam := e.appArg!
  guard <| lam.isLambda && lam.bindingDomain!.isConstOf ``_root_.State
  withAppArg <| withBindingBodyUnusedName fun x => do
    let x : TSyntax `ident := ⟨x⟩
    let body ← delab
    `(∃ $x:ident, $body)

end Assertion.Delab
--  END DETAILS
-- 세부 설명 끝


-- (** ** Example Assertions *)
-- ** 단언 예제
--
-- (** Here are some example assertions that take advantage of this
--     new notation. *)
-- 다음은 새 표기법을 사용한 단언의 예다.
--
-- Module  ExamplePrettyAssertions.
-- Definition assertion1 : Assertion := {{ X = 3 }}.
-- Definition assertion2 : Assertion := {{ True }}.
-- Definition assertion3 : Assertion := {{ False }}.
-- Definition assertion4 : Assertion := {{ True \/ False }}.
-- Definition assertion5 : Assertion := {{ X <= Y }}.
-- Definition assertion6 : Assertion := {{ X = 3 \/ X <= Y }}.
-- Definition assertion7 : Assertion := {{ Z = (#max X Y) }}.
-- Definition assertion8 : Assertion := {{ Z * Z <= X
--                                         /\  ~ (((#S Z) * (#S Z)) <= X) }}.
-- Definition assertion9 : Assertion := {{ #add X Y > #max Y X }}.
-- End ExamplePrettyAssertions.
--
-- (* ================================================================= *)

--  ### Example Assertions
-- ### 단언 예제

--  Here are some example assertions that take advantage of this new
--  notation.
-- 다음은 새 표기법을 사용한 단언의 예다.

namespace ExamplePrettyAssertions

def assertion1 : Assertion := {{ X = 3 }}
def assertion2 : Assertion := {{ True }}
def assertion3 : Assertion := {{ False }}
def assertion4 : Assertion := {{ True ∨ False }}
def assertion5 : Assertion := {{ X ≤ Y }}
def assertion6 : Assertion := {{ X = 3 ∨ X ≤ Y }}
def assertion7 : Assertion := {{ Z = max X Y }}
def assertion8 : Assertion := {{ Z * Z ≤ X
                                 ∧ ¬ (((Z + 1) * (Z + 1)) ≤ X) }}
def assertion9 : Assertion := {{ Nat.add X Y > max Y X }}

#print assertion8

--  Output:
--    def ExamplePrettyAssertions.assertion8 : Assertion :=
--    {{Z * Z ≤ X ∧ ¬(Z + 1) * (Z + 1) ≤ X}}

end ExamplePrettyAssertions


-- (** ** Assertion Implication *)
-- ** 단언 사이의 함의
--
-- (** Given two assertions [P] and [Q], we say that [P] _implies_ [Q],
--     written [P ->> Q], if, whenever [P] holds in some state [st], [Q]
--     also holds. *)
-- 어떤 상태 [st]에서든 단언 [P]가 성립할 때마다 [Q]도 성립하면 [P]가 [Q]를 _함의_한다고 하고
-- [P ->> Q]라고 쓴다.
--
-- Definition assert_implies (P Q : Assertion) : Prop :=
--   forall st, P st -> Q st.
--
-- (** Note that the notation for _assertion implication_ is analogous
--     to the "usual" Rocq implication [->]. *)
-- _단언 사이의 함의_를 나타내는 표기는 Rocq에서 흔히 쓰는 함의 표기 [->]와 닮았다.
--
-- Notation "P ->> Q" := (assert_implies P Q)
--                         (at level 80) : hoare_spec_scope.
--
-- (** We'll also want the "iff" variant of implication between
--     assertions: *)
-- 두 단언이 서로를 함의하는 ‘필요충분조건’ 표기도 쓰게 될 것이다.
--
-- Notation "P <<->> Q" := (P ->> Q /\ Q ->> P)
--                           (at level 80) : hoare_spec_scope.
--
-- (** (The [hoare_spec_scope] annotation here tells Rocq that this
--     notation is not global but is intended to be used in particular
--     contexts.) *)
-- (여기서 [hoare_spec_scope]는 이 표기를 특정 문맥에서만 사용한다고 Rocq에 알려 준다.)
--
-- (* ################################################################# *)

--  ### Assertion Implication
-- ### 단언 사이의 함의

--  Given two assertions `P` and `Q`, we say that `P` *implies* `Q`,
--  written `P ↠ Q`, if, whenever `P` holds in some state `st`, `Q` also
--  holds.
-- 어떤 상태 `st`에서든 단언 `P`가 성립할 때마다 `Q`도 성립하면 `P`가 `Q`를 *함의*한다고 하고
-- `P ↠ Q`라고 쓴다.

def AssertImplies (P Q : Assertion) : Prop :=
  ∀ st : State, P st → Q st

--  Note that the notation for *assertion implication* is analogous to the
--  "usual" Lean implication `→`.
-- *단언 사이의 함의* 표기는 Lean에서 흔히 쓰는 함의 표기 `→`와 닮았다.

namespace Assertion
scoped notation:26 P:27 " ↠ " Q:27 => AssertImplies P Q
end Assertion

theorem assertImplies_def {P Q : Assertion} :
    P ↠ Q ↔ ∀ st : State, P st → Q st := by rfl

--  (The `scoped` keyword tells Lean that this notation is not global but
--  is available only where the `Assertion` namespace is open, as it is
--  throughout this chapter.)
-- (`scoped` 키워드는 이 표기를 `Assertion` 이름 공간이 열려 있는 문맥에서만 사용할 수 있다고
-- Lean에 알려 준다. 이 장에서는 계속 이 이름 공간을 열어 둔다.)
--
--  To type `↠` in VS Code, we can write `\rr-`.
-- VS Code에서 `↠`를 입력하려면 `\rr-`를 쓴다.
--
--  We'll also want the "iff" variant of implication between assertions:
-- 두 단언이 서로를 함의하는 ‘필요충분조건’ 표기도 쓰게 될 것이다.

def AssertIff (P Q : Assertion) : Prop :=
  (P ↠ Q) ∧ (Q ↠ P)

namespace Assertion
scoped notation:26 P:27 " ↞↠ " Q:27 => AssertIff P Q
end Assertion

theorem assertIff_def {P Q : Assertion} :
    P ↞↠ Q ↔ (P ↠ Q) ∧ (Q ↠ P) := by rfl

--  To type `↞↠` in VS Code, we can write `\llrr` or `\ll-\rr-`.
-- VS Code에서 `↞↠`를 입력하려면 `\llrr` 또는 `\ll-\rr-`를 쓴다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: printing implications back)
--  The matching delaborators print implications and equivalences between
--  assertions back in `↠` and `↞↠` notation.
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 함의 출력). 각 표기에 대응하는 역정교화기는 단언
-- 사이의 함의와 동치를 각각 `↠`와 `↞↠`로 출력한다.

namespace Assertion.Delab
open Lean PrettyPrinter Delaborator SubExpr

@[delab app.AssertImplies]
def delabAssertImplies : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``AssertImplies 2
  `($(← delabAssnArg 0) ↠ $(← delabAssnArg 1))

@[delab app.AssertIff]
def delabAssertIff : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``AssertIff 2
  `($(← delabAssnArg 0) ↞↠ $(← delabAssnArg 1))

end Assertion.Delab
--  END DETAILS
-- 세부 설명 끝


-- (** * Hoare Triples, Informally *)
-- * 예제로 보는 호어 삼중항
--
-- (** A _Hoare triple_ is a claim about the state before and
--     after executing a command.  The standard notation is
-- _호어 삼중항_은 명령을 실행하기 전과 후의 상태에 관한 주장이다. 다음이 표준 표기다.
--
--       {P} c {Q}
--
--     meaning:
-- 이 표기는 다음과 같이 읽는다.
--
--       - If command [c] begins execution in a state satisfying assertion [P],
-- - 단언 [P]를 만족하는 상태에서 명령 [c]를 실행하고,
--       - and if [c] eventually terminates in some final state,
-- - [c]가 언젠가 종료하여 최종 상태에 이르면,
--       - then that final state will satisfy the assertion [Q].
-- - 그 최종 상태는 단언 [Q]를 만족한다.
--
--     Assertion [P] is called the _precondition_ of the triple, and [Q] is
--     the _postcondition_.
-- 단언 [P]를 삼중항의 _사전조건_, [Q]를 _사후조건_이라 한다.
--
--     Because single braces are already used for other things in Rocq, we'll write
--     Hoare triples with double braces:
-- Rocq에서는 홑중괄호를 다른 용도로 이미 쓰고 있으므로 호어 삼중항에는 겹중괄호를 쓴다.
--
--        {{P}} c {{Q}}
-- *)
-- (** For example,
-- 예를 들어 다음과 같다.
--
--     - The Hoare triple
-- - 다음 호어 삼중항은
--
--           {{X = 0}} X := X + 1 {{X = 1}}
--
--       states that command [X := X + 1] will transform a state in
--       which [X = 0] to a state in which [X = 1].
-- 명령 [X := X + 1]이 [X = 0]인 상태를 [X = 1]인 상태로 바꾼다는 뜻이다.
--
--     - On the other hand,
-- - 한편 다음 식은
--
--           forall m, {{X = m}} X := X + 1 {{X = m + 1}}
--
--       is a _proposition_ stating that the Hoare triple [{{X = m}} X :=
--       X + 1 {{X = m + 1}}] is valid for any choice of [m].  Note that
--       [m] in the two assertions is a reference to the _Rocq_ variable
--       [m], which is bound outside the Hoare triple. *)
-- 어떤 [m]을 택하더라도 호어 삼중항 [{{X = m}} X := X + 1 {{X = m + 1}}]이 타당하다는 _명제_다. 두
-- 단언에 등장하는 [m]은 호어 삼중항 바깥에서 바인딩한 _Rocq_ 변수 [m]을 가리킨다.
--
-- (** **** Exercise: 1 star, standard, optional (triples)
-- **** 연습문제: 별 1개, 표준, 선택 (triples)
--
--     Paraphrase the following in English.
-- 다음 식을 영어로 풀어 써 보자.
--
--      1) {{True}} c {{X = 5}}
--
--      2) forall m, {{X = m}} c {{X = m + 5)}}
--
--      3) {{X <= Y}} c {{Y <= X}}
--
--      4) {{True}} c {{False}}
--
--      5) forall m,
--           {{X = m}}
--           c
--           {{Y = real_fact m}}
--
--      6) forall m,
--           {{X = m}}
--           c
--           {{(Z * Z) <= m /\ ~ (((S Z) * (S Z)) <= m)}}
-- *)
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 1 star, standard, optional (valid_triples)
-- **** 연습문제: 별 1개, 표준, 선택 (valid_triples)
--
--     Which of the following Hoare triples are _valid_ -- i.e., the
--     claimed relation between [P], [c], and [Q] is true?
-- 다음 호어 삼중항 중 _타당한_ 것은 어느 것인가? 다시 말해, [P], [c], [Q] 사이에 주장한 관계가
-- 실제로 성립하는 것은 어느 것인가?
--
--    1) {{True}} X := 5 {{X = 5}}
--
--    2) {{X = 2}} X := X + 1 {{X = 3}}
--
--    3) {{True}} X := 5; Y := 0 {{X = 5}}
--
--    4) {{X = 2 /\ X = 3}} X := 5 {{X = 0}}
--
--    5) {{True}} skip {{False}}
--
--    6) {{False}} skip {{True}}
--
--    7) {{True}} while true do skip end {{False}}
--
--    8) {{X = 0}}
--         while X = 0 do X := X + 1 end
--       {{X = 1}}
--
--    9) {{X = 1}}
--         while X <> 0 do X := X + 1 end
--       {{X = 100}}
-- *)
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ################################################################# *)

--  ## Hoare Triples, Informally
-- ## 예제로 보는 호어 삼중항

--  A *Hoare triple* is a claim about the state before and after executing
--  a command. A common notation for Hoare triples, and the one we use in
--  this book, is
-- *호어 삼중항*은 명령을 실행하기 전과 후의 상태에 관한 주장이다. 이 책에서는 흔히 쓰이는 다음
-- 표기법을 사용한다.
--
--      {{P}} c {{Q}}
--
--  meaning:
--  - If command `c` begins execution in a state satisfying assertion `P`,
-- - 단언 `P`를 만족하는 상태에서 명령 `c`를 실행하고,
--  - and if `c` eventually terminates in some final state,
-- - `c`가 언젠가 종료하여 최종 상태에 이르면,
--  - then that final state will satisfy the assertion `Q`.
-- - 그 최종 상태는 단언 `Q`를 만족한다.
--
--  Assertion `P` is called the *precondition* of the triple, and `Q` is
--  the *postcondition*.
-- 단언 `P`를 삼중항의 *사전조건*, `Q`를 *사후조건*이라 한다.
--
--  For example,
-- 예를 들어 다음과 같다.
--  - The Hoare triple
-- - 다음 호어 삼중항은
--
--    `{{X = 0}} X := X + 1 {{X = 1}}`
--
--    states that command `X := X + 1` will transform a state in which
--    `X = 0` to a state in which `X = 1`.
-- 이 삼중항은 명령 `X := X + 1`이 `X = 0`인 상태를 `X = 1`인 상태로 바꾼다는 뜻이다.
--
--  - On the other hand,
-- - 한편 다음 식은
--
--    `∀ m, {{X = m}} X := X + 1 {{X = m + 1}}`
--
--    is a *proposition* stating that the Hoare triple
--    `{{X = m}} X := X + 1 {{X = m + 1}}` is valid for any choice of `m`.
--    Note that `m` in the two assertions is a reference to the *Lean*
--    variable `m`, which is bound outside the Hoare triple.
-- 이 식은 어떤 `m`을 택하더라도 호어 삼중항 `{{X = m}} X := X + 1 {{X = m + 1}}`이 타당하다는
-- *명제*다. 두 단언의 `m`은 호어 삼중항 바깥에서 바인딩한 *Lean* 변수 `m`을 가리킨다.

--   ----------------------------------------

--  _Quiz:_

--  Paraphrase the following in English.
-- 다음 식을 영어로 풀어 써 보자.
--
--      1) {{True}} c {{X = 5}}
--
--      2) ∀ m, {{X = m}} c {{X = m + 5}}
--
--      3) {{X ≤ Y}} c {{Y ≤ X}}
--
--      4) {{True}} c {{False}}
--
--      5) ∀ m,
--           {{X = m}}
--           c
--           {{Y = realFact m}}
--
--      6) ∀ m,
--           {{X = m}}
--           c
--           {{(Z * Z) ≤ m ∧ ¬ ((Z + 1) * (Z + 1) ≤ m)}}

--   ----------------------------------------

--  ### Exercise (1 star): triples (Optional) ⭐
-- ### 연습문제(별 1개): triples (선택) ⭐

--  Paraphrase the following in English.
-- 다음 식을 영어로 풀어 써 보자.
--
--      1) {{True}} c {{X = 5}}
--
--      2) ∀ m, {{X = m}} c {{X = m + 5}}
--
--      3) {{X ≤ Y}} c {{Y ≤ X}}
--
--      4) {{True}} c {{False}}
--
--      5) ∀ m,
--           {{X = m}}
--           c
--           {{Y = realFact m}}
--
--      6) ∀ m,
--           {{X = m}}
--           c
--           {{(Z * Z) ≤ m ∧ ¬ ((Z + 1) * (Z + 1) ≤ m)}}

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  Is the following Hoare triple *valid* — i.e., is the claimed relation
--  between `P`, `c`, and `Q` true?
-- 다음 호어 삼중항은 *타당*한가? 즉, `P`, `c`, `Q` 사이에 주장한 관계가 참인가?
--
--      {{True}} X := 5 {{X = 5}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{X = 2}} X := X + 1 {{X = 3}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{True}} X := 5; Y := 0 {{X = 5}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{X = 2 ∧ X = 3}} X := 5 {{X = 0}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{True}} skip {{False}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{False}} skip {{True}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?
--
--      {{True}} while true do skip end {{False}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  This one?
-- 이번 삼중항은 어떤가?
--
--      {{X = 0}}
--        while X = 0 do X := X + 1 end
--      {{X = 1}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  This one?
-- 이번 삼중항은 어떤가?
--
--      {{X = 1}}
--        while X ≠ 0 do X := X + 1 end
--      {{X = 100}}
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  ### Exercise (1 star): valid_triples (Optional) ⭐
-- ### 연습문제(별 1개): valid_triples (선택) ⭐

--  Which of the following Hoare triples are *valid* — i.e., the claimed
--  relation between `P`, `c`, and `Q` is true?
-- 다음 호어 삼중항 중 *타당한* 것은 어느 것인가? 다시 말해, `P`, `c`, `Q` 사이에 주장한 관계가
-- 실제로 성립하는 것은 어느 것인가?
--
--      1) {{True}} X := 5 {{X = 5}}
--
--      2) {{X = 2}} X := X + 1 {{X = 3}}
--
--      3) {{True}} X := 5; Y := 0 {{X = 5}}
--
--      4) {{X = 2 ∧ X = 3}} X := 5 {{X = 0}}
--
--      5) {{True}} skip {{False}}
--
--      6) {{False}} skip {{True}}
--
--      7) {{True}} while true do skip end {{False}}
--
--      8) {{X = 0}}
--          while X = 0 do X := X + 1 end
--        {{X = 1}}
--
--      9) {{X = 1}}
--          while X ≠ 0 do X := X + 1 end
--        {{X = 100}}


-- (** * Hoare Triples, Formally *)
-- * 호어 삼중항의 형식적 정의
--
-- (** We formalize valid Hoare triples in Rocq as follows: *)
-- 타당한 호어 삼중항을 Rocq에서 다음과 같이 정의한다.
--
-- Definition valid_hoare_triple
--            (P : Assertion) (c : com) (Q : Assertion) : Prop :=
--   forall st st',
--      st =[ c ]=> st' ->
--      P st  ->
--      Q st'.
--
-- (** Notation for Hoare triples *)
-- 호어 삼중항 표기법
--
-- Notation "{{ P }} c {{ Q }}" :=
--   (valid_hoare_triple P c Q)
--     (at level 2, P custom assn at level 99, c custom com at level 99,
--      Q custom assn at level 99)
--     : hoare_spec_scope.
--
-- (** **** Exercise: 1 star, standard (hoare_post_true) *)
-- **** 연습문제: 별 1개, 표준 (hoare_post_true)
--
-- (** Prove that if [Q] holds in every state, then any triple with [Q]
--     as its postcondition is valid. *)
-- [Q]가 모든 상태에서 성립하면 [Q]를 사후조건으로 갖는 모든 삼중항이 타당함을 증명하라.
--
-- Theorem hoare_post_true : forall (P Q : Assertion) c,
--   (forall st, Q st) ->
--   {{P}} c {{Q}}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 1 star, standard, optional (hoare_pre_false) *)
-- **** 연습문제: 별 1개, 표준, 선택 (hoare_pre_false)
--
-- (** Prove that if [P] holds in no state, then any triple with [P] as
--     its precondition is valid. *)
-- [P]가 어떤 상태에서도 성립하지 않으면 [P]를 사전조건으로 갖는 모든 삼중항이 타당함을 증명하라.
--
-- Theorem hoare_pre_false : forall (P Q : Assertion) c,
--   (forall st, ~ (P st)) ->
--   {{P}} c {{Q}}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

--  ## Hoare Triples, Formally
-- ## 호어 삼중항의 형식적 정의

--  We formalize valid Hoare triples in Lean as follows:
-- 타당한 호어 삼중항을 Lean에서 다음과 같이 정의한다.

open scoped HasEval

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

--  We overload the `{{ P }} c {{ Q }}` notation across command types with
--  a typeclass, the same way the `Equiv` typeclass of Equiv overloads `≃`:
-- Equiv 장에서 `Equiv` 타입 클래스로 `≃`를 여러 타입에 사용했듯이, 여기서는 타입 클래스를 사용해
-- `{{ P }} c {{ Q }}` 표기를 여러 명령 타입에 공통으로 쓴다.

class HasTriple (α : Type) where
  Triple : Assertion → α → Assertion → Prop

instance : HasTriple Com where
  Triple := ValidHoareTriple

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation: Hoare triples)
-- 다음 세부 사항은 건너뛰어도 된다(표기법: 호어 삼중항).
namespace HasTriple

/-- Hoare triple: `{{ P }} c {{ Q }}` with `imp_com` command syntax -/
-- 호어 삼중항 표기 `{{ P }} c {{ Q }}`에서 명령은 `imp_com` 구문을 따른다.
scoped syntax:lead "{{" term "}} " imp_com:min " {{" term "}}" : term
scoped macro_rules
  | `({{ $P }} $c:imp_com {{ $Q }}) =>
      ``(HasTriple.Triple ({{ $P }}) (imp { $c }) ({{ $Q }}))

end HasTriple
--  END DETAILS
-- 세부 설명 끝

--  We make `ValidHoareTriple` irreducible for technical reasons. In your
--  proofs, if you need to prove the validity of a Hoare triple, you should
--  use `validHoareTriple_def` with `rw` or `simp`.
-- 기술적인 이유로 `ValidHoareTriple`의 정의는 자동으로 펼칠 수 없게 설정한다. 호어 삼중항의
-- 타당성을 증명할 때는 `rw`나 `simp`와 함께 `validHoareTriple_def`를 사용하자.

open scoped HasTriple

theorem validHoareTriple_def
  {P : Assertion} {c : Com} {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: printing triples back)
--  The delaborator is agnostic to the command type: it prints the command
--  with whatever printer is registered for its constructors and splices
--  the result into the triple, so a language-extension chapter only has to
--  register a printer for its own `Com`.
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 삼중항 출력). 역정교화기는 명령 타입에 의존하지
-- 않는다. 각 생성자에 등록된 출력기로 명령을 출력한 다음 결과를 삼중항에 끼워 넣는다. 따라서
-- 언어를 확장하는 장에서는 자체 `Com` 타입의 출력기만 등록하면 된다.

namespace HasTriple.Delab

open Lean PrettyPrinter Delaborator SubExpr Assertion.Delab Imp.Delab
@[delab app.HasTriple.Triple]
def delabTriple : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``HasTriple.Triple 5
  let P ← withNaryArg 2 delabAssn
  let c ← withNaryArg 3 delab
  let Q ← withNaryArg 4 delabAssn
  match c with
  | `(imp { $c:imp_com }) => ``({{ $P }} $c:imp_com {{ $Q }})
  | c => ``({{ $P }} ~$c {{ $Q }})

end HasTriple.Delab

namespace HasEval.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Delab

def delabEvalR : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).getAppNumArgs == 3
  let c ← withNaryArg 0 delab
  let st ← withNaryArg 1 delab
  let st' ← withNaryArg 2 delab
  match c with
  | `(imp { $c:imp_com }) => ``($st =[ $c ]=> $st')
  | c => ``($st =[ ~$c ]=> $st')

attribute [app_delab Com.EvalR] delabEvalR

end HasEval.Delab
--  END DETAILS
-- 세부 설명 끝

--  ### Exercise (1 star): hoare_post_true ⭐
-- ### 연습문제(별 1개): hoare_post_true ⭐

--  Prove that if `Q` holds in every state, then any triple with `Q` as its
--  postcondition is valid.
-- `Q`가 모든 상태에서 성립하면 `Q`를 사후조건으로 갖는 모든 삼중항이 타당함을 증명하라.

theorem hoare_post_true {P Q : Assertion} {c : Com}
    (h : ∀ st : State, Q st) :
    {{ P }} c {{ Q }} := by
  sorry

--  ### Exercise (1 star): hoare_pre_false (Optional) ⭐
-- ### 연습문제(별 1개): hoare_pre_false (선택) ⭐

--  Prove that if `P` holds in no state, then any triple with `P` as its
--  precondition is valid.
-- `P`가 어떤 상태에서도 성립하지 않으면 `P`를 사전조건으로 갖는 모든 삼중항이 타당함을 증명하라.

theorem hoare_pre_false {P Q : Assertion} {c : Com}
    (h : ∀ st : State, ¬ (P st)) :
    {{ P }} c {{ Q }} := by
  sorry


-- (** * Proof Rules *)
-- * 증명 규칙
--
-- (** The goal of Hoare logic is to provide a _compositional_
--     method for proving the validity of specific Hoare triples.  That
--     is, we want the structure of a program's correctness proof to
--     mirror the structure of the program itself.  To this end, in the
--     sections below, we'll introduce a rule for reasoning about each of
--     the different syntactic forms of commands in Imp -- one for
--     assignment, one for sequencing, one for conditionals, etc. -- plus
--     a couple of "structural" rules for gluing things together.  We
--     will then be able to prove programs correct using these proof
--     rules, without ever unfolding the definition of [valid_hoare_triple]. *)
-- 호어 논리의 목표는 개별 호어 삼중항의 타당성을 _조합적으로_ 증명하는 것이다. 즉, 프로그램의
-- 구조를 따라 정확성 증명을 구성하고자 한다. 이를 위해 다음 절에서는 대입, 순차 실행, 조건문 등
-- Imp의 각 명령 구문에 맞는 추론 규칙과 이들을 연결할 몇 가지 ‘구조적’ 규칙을 소개한다. 이
-- 규칙들을 갖추면 [valid_hoare_triple]의 정의를 한 번도 펼치지 않고 프로그램의 정확성을 증명할 수
-- 있다.
--
-- (* ================================================================= *)

--  ## Proof Rules
-- ## 증명 규칙

--  The goal of Hoare logic is to provide a *compositional* method for
--  proving the validity of specific Hoare triples. That is, we want the
--  structure of a program's correctness proof to mirror the structure of
--  the program itself. To this end, in the sections below, we'll introduce
--  a rule for reasoning about each of the different syntactic forms of
--  commands in Imp — one for assignment, one for sequencing, one for
--  conditionals, etc. — plus a couple of "structural" rules for gluing
--  things together. We will then be able to prove programs correct using
--  these proof rules, without ever unfolding the definition of
--  `ValidHoareTriple`.
-- 호어 논리의 목표는 개별 삼중항의 타당성을 *조합적으로* 증명하는 것이다. 즉, 프로그램의 구조를
-- 따라 정확성 증명을 구성하고자 한다. 다음 절에서는 대입, 순차 실행, 조건문 등 Imp의 각 명령
-- 구문에 맞는 추론 규칙과 이들을 연결할 몇 가지 ‘구조적’ 규칙을 소개한다. 이 규칙들을 갖추면
-- `ValidHoareTriple`의 정의를 한 번도 펼치지 않고 프로그램의 정확성을 증명할 수 있다.
--
--  The presentation of Hoare logic in this chapter could be described as
--  *model-theoretic*: the proof rules for each of the syntactic forms are
--  presented as *theorems* about the evaluation behavior of programs,
--  justified according to `ValidHoareTriple`. Another way of presenting
--  Hoare logic is to define a completely separate proof system — a set of
--  axioms and inference rules as part of an inductive proposition — and
--  then say that a proof of a Hoare triple is a valid derivation in that
--  logic. Then we would prove this logic *sound* in the sense that all
--  proofs in that logic (its derivations) have a corresponding (Lean)
--  proof of `ValidHoareTriple`. This approach could be described as *proof
--  theoretic*. Since the most natural proof of soundness would be via the
--  model-theoretic approach, we present that approach and leave a proof
--  theoretic presentation (and discussion of its potential advantages) to
--  a future development.
-- 이 장에서 호어 논리를 다루는 방식은 *모형 이론적*이라고 할 수 있다. 각 구문의 증명 규칙을
-- 프로그램 평가의 동작에 관한 *정리*로 제시하고 `ValidHoareTriple`의 정의에 따라 정당화한다. 다른
-- 방법도 있다. 귀납 명제의 생성자로 공리와 추론 규칙을 정해 별도의 증명 체계를 만들고, 그 체계에서
-- 올바르게 유도한 것을 호어 삼중항의 증명이라 하는 것이다. 이때는 그 논리의 모든 유도마다
-- `ValidHoareTriple`에 대응하는 Lean 증명이 있음을 보여 논리의 *건전성*을 증명한다. 이 방법은
-- *증명 이론적*이라고 할 수 있다. 건전성을 보이는 가장 자연스러운 증명이 모형 이론적 접근을
-- 거치므로 여기서는 모형 이론적 방법을 소개한다. 증명 이론적 전개와 그 장점에 대한 논의는 나중의
-- 과제로 남겨 둔다.


-- (** ** Skip *)
-- ** skip 명령
--
-- (** Since [skip] doesn't change the state, it preserves any
--     assertion [P]:
-- [skip]은 상태를 바꾸지 않으므로 어떤 단언 [P]든 그대로 보존한다.
--
--       --------------------  (hoare_skip)
--       {{ P }} skip {{ P }}
-- *)
--
-- Theorem hoare_skip : forall P,
--      {{P}} skip {{P}}.
-- Proof.
--   intros P st st' H HP. inversion H; subst. assumption.
-- Qed.
--
-- (* ================================================================= *)

--  ### Skip
-- ### skip 명령

--  Since `skip` doesn't change the state, it preserves any assertion `P`:
-- `skip`은 상태를 바꾸지 않으므로 어떤 단언 `P`든 그대로 보존한다.
--
--      --------------------  (hoare_skip)
--      {{ P }} skip {{ P }}

theorem hoare_skip {P : Assertion} :
    {{ P }} skip {{ P }} := by
  rw [validHoareTriple_def]
  intro st st' h hpre
  inversion h
  exact hpre


-- (** ** Sequencing *)
-- ** 순차 실행
--
-- (** If command [c1] takes any state where [P] holds to a state where
--     [Q] holds, and if [c2] takes any state where [Q] holds to one
--     where [R] holds, then doing [c1] followed by [c2] will take any
--     state where [P] holds to one where [R] holds:
-- 명령 [c1]이 [P]가 성립하는 어떤 상태에서 시작해도 [Q]가 성립하는 상태에 이르고, [c2]가 [Q]가
-- 성립하는 어떤 상태에서 시작해도 [R]이 성립하는 상태에 이른다고 하자. 그러면 [c1]과 [c2]를 차례로
-- 실행했을 때 [P]가 성립하는 상태에서 [R]이 성립하는 상태에 이른다.
--
--         {{ P }} c1 {{ Q }}
--         {{ Q }} c2 {{ R }}
--        ----------------------  (hoare_seq)
--        {{ P }} c1;c2 {{ R }}
-- *)
--
-- Theorem hoare_seq : forall P Q R c1 c2,
--      {{Q}} c2 {{R}} ->
--      {{P}} c1 {{Q}} ->
--      {{P}} c1; c2 {{R}}.
-- Proof.
--   intros P Q R c1 c2 H1 H2 st st' H12 Pre.
--   inversion H12; subst.
--   eauto.
-- Qed.
--
-- (** Note that, in the formal rule [hoare_seq], the premises are
--     given in backwards order ([c2] before [c1]).  This matches the
--     natural flow of information in many of the situations where we'll
--     use the rule, since the natural way to construct a Hoare-logic
--     proof is to begin at the end of the program (with the final
--     postcondition) and push postconditions backwards through commands
--     until we reach the beginning. *)
-- 형식적 규칙 [hoare_seq]에서는 전제를 역순으로 적는다([c2]가 [c1]보다 먼저 나온다). 이는 실제로
-- 이 규칙을 쓸 때 정보가 흐르는 방향과 잘 맞는다. 호어 논리 증명은 보통 프로그램 끝의 최종
-- 사후조건에서 출발해, 각 명령을 거꾸로 거슬러 올라가며 프로그램 시작점에 이를 때까지 필요한
-- 조건을 구하기 때문이다.
--
-- (* ================================================================= *)

--  ### Sequencing
-- ### 순차 실행

--  If command `c₁` takes any state where `P` holds to a state where `Q`
--  holds, and if `c₂` takes any state where `Q` holds to one where `R`
--  holds, then doing `c₁` followed by `c₂` will take any state where `P`
--  holds to one where `R` holds:
-- 명령 `c₁`이 `P`가 성립하는 상태를 `Q`가 성립하는 상태로 바꾸고, `c₂`가 `Q`가 성립하는 상태를 `R`이
-- 성립하는 상태로 바꾼다고 하자. 그러면 `c₁`에 이어 `c₂`를 실행하면 `P`가 성립하는 상태에서 `R`이
-- 성립하는 상태에 이른다.
--
--        {{ P }} c₁ {{ Q }}
--        {{ Q }} c₂ {{ R }}
--      ----------------------  (hoare_seq)
--      {{ P }} c₁; c₂ {{ R }}

theorem hoare_seq {P Q R : Assertion} {c₁ c₂ : Com}
    (h₁ : {{ Q }} c₂ {{ R }}) (h₂ : {{ P }} c₁ {{ Q }}) :
    {{ P }} c₁; c₂ {{ R }} := by
  rw [validHoareTriple_def]
  intro st st' heval hpre
  inversion heval with
  | seq _ hc₁ hc₂ =>
    rw [validHoareTriple_def] at h₁ h₂
    -- We now "string together" each piece of information to conclude.
-- 이제 각 단계에서 얻은 사실을 이어 붙여 결론을 도출한다.
    exact h₁ hc₂ (h₂ hc₁ hpre)

--  Note that, in the formal rule `hoare_seq`, the premises are given in
--  backwards order (`c₂` before `c₁`). This matches the natural flow of
--  information in many of the situations where we'll use the rule, since
--  the natural way to construct a Hoare-logic proof is to begin at the end
--  of the program (with the final postcondition) and push postconditions
--  backwards through commands until we reach the beginning.
-- 형식적 규칙 `hoare_seq`에서는 전제를 역순으로 적는다(`c₂`가 `c₁`보다 먼저 나온다). 이는 실제로
-- 규칙을 쓸 때 정보가 흐르는 방향과 잘 맞는다. 호어 논리 증명은 보통 프로그램 끝의 최종
-- 사후조건에서 출발해, 각 명령을 거꾸로 거슬러 올라가며 프로그램의 시작점에 이를 때까지 필요한
-- 조건을 구하기 때문이다.


-- (** ** Assignment *)
-- ** 대입
--
-- (** The rule for assignment is the most fundamental of the Hoare
--     logic proof rules.  Here's how it works.
-- 대입 규칙은 호어 논리의 증명 규칙 가운데 가장 기본이 된다. 예제로 살펴보자.
--
--     Consider this incomplete Hoare triple:
-- 다음은 사전조건을 비워 둔 호어 삼중항이다.
--
--        {{ ??? }}  X := Y  {{ X = 1 }}
--
--     We want to assign [Y] to [X] and finish in a state where [X] is [1].
--     What could the precondition be?
-- [Y]를 [X]에 대입한 뒤 [X]가 [1]인 상태에 도달하려 한다. 어떤 사전조건이 필요할까?
--
--     One possibility is [Y = 1], because if [Y] is already [1] then
--     assigning it to [X] causes [X] to be [1].  That leads to a valid
--     Hoare triple:
-- 한 가지 답은 [Y = 1]이다. [Y]가 이미 [1]이라면 그 값을 [X]에 대입했을 때 [X]도 [1]이 되므로 다음
-- 삼중항은 타당하다.
--
--        {{ Y = 1 }}  X := Y  {{ X = 1 }}
--
--     It may seem as though coming up with that precondition must have
--     taken some clever thought.  But there is a mechanical way we could
--     have done it: if we take the postcondition [X = 1] and in it
--     replace [X] with [Y]---that is, replace the left-hand side of the
--     assignment statement with the right-hand side---we get the
--     precondition, [Y = 1]. *)
-- 이런 사전조건을 떠올리려면 묘수가 필요할 것 같지만 기계적으로 구할 수 있다. 사후조건 [X = 1]에서
-- [X]를 [Y]로 바꾸어 보자. 대입문의 좌변을 우변으로 바꾸기만 하면 사전조건 [Y = 1]을 얻는다.
--
-- (** That same idea works in more complicated cases.  For
--     example:
-- 조금 더 복잡한 식에도 같은 방법을 쓸 수 있다. 예를 들어 다음 식을 보자.
--
--        {{ ??? }}  X := X + Y  {{ X = 1 }}
--
--     If we replace the [X] in [X = 1] with [X + Y], we get [X + Y = 1].
--     That again leads to a valid Hoare triple:
-- [X = 1]의 [X]를 [X + Y]로 바꾸면 [X + Y = 1]이 된다. 이번에도 타당한 호어 삼중항을 얻는다.
--
--        {{ X + Y = 1 }}  X := X + Y  {{ X = 1 }}
--
--     Why does this technique work?  The postcondition identifies some
--     property [P] that we want to hold of the variable [X] being
--     assigned.  In this case, [P] is "equals [1]".  To complete the
--     triple and make it valid, we need to identify a precondition that
--     guarantees that property will hold of [X].  Such a precondition
--     must ensure that the same property holds of _whatever is being
--     assigned to_ [X].  So, in the example, we need "equals [1]" to
--     hold of [X + Y].  That's exactly what the technique guarantees. *)
-- 왜 이 방법이 통할까? 사후조건은 대입을 마친 변수 [X]가 만족해야 할 성질 [P]를 정한다. 여기서 [P]는
-- ‘[1]과 같다’이다. 삼중항을 타당하게 만들려면 대입 뒤의 [X]가 이 성질을 만족하도록 보장하는
-- 사전조건이 필요하다. 그러려면 _[X]에 대입할 값_이 이미 그 성질을 만족해야 한다. 위 예제에서는
-- [X + Y]가 ‘[1]과 같다’를 만족해야 하는데, 바로 앞의 방법으로 얻은 조건이 이를 보장한다.
--
--
-- (** In general, the postcondition could be some arbitrary assertion
--     [Q], and the right-hand side of the assignment could be some
--     arbitrary arithmetic expression [a]:
-- 일반적으로 사후조건 자리에는 임의의 단언 [Q]가, 대입문의 우변에는 임의의 산술식 [a]가 올 수
-- 있다.
--
--        {{ ??? }}  X := a  {{ Q }}
--
--     The precondition would then be [Q], but with any occurrences of
--     [X] in it replaced by [a].
-- 이때 사전조건은 [Q] 안에 나타나는 모든 [X]를 [a]로 바꾼 것이다.
--
--     Let's introduce a notation for this idea of replacing occurrences:
--     Define [Q [X |-> a]] to mean "[Q] where [a] is substituted in
--     place of [X]".
-- 이런 치환을 나타낼 표기를 도입하자. [Q [X |-> a]]는 ‘[Q] 안의 [X] 자리에 [a]를 대입한
-- 단언’이라는 뜻이다.
--
--     This yields the Hoare logic rule for assignment:
-- 이 표기로 호어 논리의 대입 규칙을 쓸 수 있다.
--
--       {{ Q [X |-> a] }}  X := a  {{ Q }}
--
--     One way of reading this rule is: If you want statement [X := a]
--     to terminate in a state that satisfies assertion [Q], then it
--     suffices to start in a state that also satisfies [Q], except
--     where [a] is substituted for every occurrence of [X]. *)
-- 이 규칙은 이렇게 읽을 수 있다. [X := a]가 단언 [Q]를 만족하는 상태에서 종료하도록 하려면, [Q]에
-- 나타나는 모든 [X]를 [a]로 바꾼 단언을 만족하는 상태에서 시작하면 충분하다.
--
-- (** To many people, this rule seems "backwards" at first, because
--     it proceeds from the postcondition to the precondition.  Actually
--     it makes good sense to go in this direction: the postcondition is
--     often what is more important, because it characterizes what will be
--     true after running the code.
-- 처음에는 사후조건에서 사전조건으로 거슬러 올라가는 이 규칙이 ‘거꾸로’처럼 보이기도 한다. 하지만
-- 실행이 끝난 뒤 어떤 사실이 성립해야 하는지를 나타내는 사후조건이 주된 관심사인 경우가 많으므로
-- 이 방향으로 생각하는 것이 자연스럽다.
--
--     Nonetheless, it's also possible to formulate a "forward" assignment
--     rule.  We'll do that later in some exercises. *)
-- 물론 ‘순방향’ 대입 규칙을 만들 수도 있다. 뒤의 연습문제에서 직접 만들어 보자.
--
-- (** Here are some valid instances of the assignment rule:
-- 다음은 대입 규칙을 적용해 얻은 타당한 삼중항들이다.
--
--       {{ (X <= 5) [X |-> X + 1] }}         (that is, X + 1 <= 5)
--         X := X + 1
--       {{ X <= 5 }}
-- {{ (X <= 5) [X |-> X + 1] }} (즉, X + 1 <= 5) X := X + 1 {{ X <= 5 }}
--
--       {{ (X = 3) [X |-> 3] }}              (that is, 3 = 3)
--         X := 3
--       {{ X = 3 }}
-- {{ (X = 3) [X |-> 3] }} (즉, 3 = 3) X := 3 {{ X = 3 }}
--
--       {{ (0 <= X /\ X <= 5) [X |-> 3] }}.  (that is, 0 <= 3 /\ 3 <= 5)
--         X := 3
--       {{ 0 <= X /\ X <= 5 }}
-- {{ (0 <= X /\ X <= 5) [X |-> 3] }}. (즉, 0 <= 3 /\ 3 <= 5) X := 3 {{ 0 <= X /\ X <= 5 }}
-- *)
--
-- (** To formalize the rule, we must first formalize the idea of
--     "substituting an expression for an Imp variable in an assertion",
--     which we refer to as assertion substitution, or [assertion_sub].
-- 대입 규칙을 형식화하려면 먼저 ‘단언 속의 Imp 변수를 식으로 치환한다’는 말의 의미를 정의해야
-- 한다. 이 연산을 단언 치환, 또는 [assertion_sub]라고 부른다.
--
--     Intuitively, given a proposition [P], a variable [X], and an
--     arithmetic expression [a], we want to derive another proposition
--     [P'] that is just the same as [P] except that [P'] should mention
--     [a] wherever [P] mentions [X]. *)
-- 직관적으로는 명제 [P], 변수 [X], 산술식 [a]가 주어졌을 때 [P]에 나타나는 [X]만 전부 [a]로 바꾼
-- 새 명제 [P']를 얻고 싶다.
--
-- (** This operation is related to the idea of substituting Imp
--     expressions for Imp variables that we saw in [Equiv]
--     ([subst_aexp] and friends). The difference is that, here,
--     [P] is an arbitrary Rocq assertion, so we can't directly
--     "edit" its text. *)
-- [Equiv]에서 [subst_aexp] 등으로 Imp 변수를 Imp 식으로 치환한 일을 떠올려 보자. 이번에는 [P]가
-- 임의의 Rocq 단언이므로 그 내용을 직접 ‘편집’할 수 없다.
--
-- (** However, we can achieve the same effect by evaluating [P] in an
--     updated state, defined as follows: *)
-- 대신 다음과 같이 갱신한 상태에서 [P]를 평가하면 같은 효과를 얻을 수 있다.
--
-- Definition assertion_sub X (a:aexp) (P:Assertion) : Assertion :=
--   fun (st : state) => P (X !-> (aeval st a); st).
--
-- Notation "P [ X |-> a ]" := (assertion_sub X a P)
--                               (in custom assn at level 10, left associativity,
--                                P custom assn, X global, a custom com)
--                           : assertion_scope.
--
-- (**  This notation allows us to write this operation as:
-- 다음 표기를 쓰면 이 연산을 이렇게 적을 수 있다.
--
--         P[ X |-> a ]
-- *)
--
-- (** That is, [P [X |-> a]] stands for an assertion -- let's call it
--     [P'] -- that behaves just like [P] except that, wherever [P] looks up
--     the variable [X] in the current state, [P'] instead uses the value
--     of the expression [a]. *)
-- [P [X |-> a]]가 나타내는 단언을 [P']라고 하자. [P']는 [P]처럼 동작하되, [P]가 현재 상태에서 변수
-- [X]를 조회할 때마다 그 자리에 식 [a]의 값을 사용한다.
--
-- (** To see how this works in more detail, let's calculate what happens with
--     a couple of examples.  First, suppose [P'] is [(X <= 5) [X |-> 3]] --
--     that is, more formally, [P'] is the Rocq expression
-- 실제로 어떤 결과가 나오는지 두 가지 예제를 계산해 보자. 먼저 [P']가 [(X <= 5) [X |-> 3]]이라고
-- 하자. 이를 Rocq 식으로 풀어 쓰면 다음과 같다.
--
--     fun st =>
--       (fun st' => st' X <= 5)
--       (X !-> aeval st 3 ; st),
--
--     which simplifies to
-- 이 식을 간단히 하면
--
--     fun st =>
--       (fun st' => st' X <= 5)
--       (X !-> 3 ; st)
--
--     and further simplifies to
-- 이고, 함수를 적용하면
--
--     fun st =>
--       ((X !-> 3 ; st) X) <= 5
--
--     and finally to
-- 가 된다. 마지막으로 변숫값을 조회하면 다음 식이 남는다.
--
--     fun st =>
--       3 <= 5.
--
--     That is, [P'] is the assertion that [3] is less than or equal to
--     [5] (as expected). *)
-- 예상대로 [P']는 [3]이 [5]보다 작거나 같다는 단언이다.
--
-- (** For a more interesting example, suppose [P'] is [(X <= 5) [X |->
--     X + 1]].  Formally, [P'] is the Rocq expression
-- 이번에는 조금 더 흥미로운 예로 [P']가 [(X <= 5) [X |-> X + 1]]이라고 하자. Rocq 식으로 쓰면
-- 다음과 같다.
--
--     fun st =>
--       (fun st' => st' X <= 5)
--       (X !-> aeval st (X + 1); st),
--
--     which simplifies to
-- 이 식을 간단히 하면
--
--     fun st =>
--       (X !-> aeval st (X + 1) ; st) X <= 5
--
--     and further simplifies to
-- 이고, 함수를 적용하면
--
--     fun st =>
--       (aeval st (X + 1)) <= 5.
--
--     That is, [P'] is the assertion that [X + 1] is at most [5].
-- 즉, [P']는 [X + 1]이 [5] 이하라는 단언이다.
-- *)
--
-- (** We can demonstrate formally that we have captured intuitive meaning of
--     "assertion subsitution" by proving some example logical equivalences: *)
-- 다음 예제에서 두 단언이 논리적으로 동치임을 증명하면 방금 정의한 연산이 ‘단언 치환’의 직관과
-- 일치하는지 형식적으로 확인할 수 있다.
--
-- Module ExampleAssertionSub.
-- Example equivalent_assertion1 :
--   {{ (X <= 5) [X |-> 3] }} <<->> {{ 3 <= 5 }}.
-- Proof.
--   split; unfold assert_implies, assertion_sub; intros st H;
--   simpl in *; apply H.
-- Qed.
--
-- Example equivalent_assertion2 :
--   {{ (X <= 5) [X |-> X + 1] }} <<->> {{ (X + 1) <= 5 }}.
-- Proof.
--   split; unfold assert_implies, assertion_sub; intros st H;
--   simpl in *; apply H.
-- Qed.
-- End ExampleAssertionSub.
--
-- (** Now, using the substitution operation we've just defined, we can
--     give the precise proof rule for assignment:
-- 이제 방금 정의한 치환 연산으로 대입의 증명 규칙을 엄밀하게 쓸 수 있다.
--
--       ---------------------------- (hoare_asgn)
--       {{Q [X |-> a]}} X := a {{Q}}
-- *)
--
-- (** We can prove formally that this rule is indeed valid. *)
-- 이 규칙이 실제로 타당하다는 것도 형식적으로 증명할 수 있다.
--
-- Theorem hoare_asgn : forall Q X (a:aexp),
--   {{Q [X |-> a]}} X := a {{Q}}.
-- Proof.
--   intros Q X a st st' HE HQ.
--   inversion HE. subst.
--   unfold assertion_sub in HQ. simpl in HQ. assumption.  Qed.
--
-- (** Here's a first formal proof of a Hoare triple using this rule. *)
-- 다음은 이 규칙을 사용해 호어 삼중항을 형식적으로 증명하는 첫 예제다.
--
-- Example assertion_sub_example :
--   {{(X < 5) [X |-> X + 1]}}
--     X := X + 1
--   {{X < 5}}.
-- Proof.
--   apply hoare_asgn.  Qed.
--
-- (** Of course, we'd probably prefer to work with this simpler triple:
-- 실제로는 다음처럼 간단한 삼중항을 쓰고 싶을 것이다.
--
--       {{X < 4}} X := X + 1 {{X < 5}}
--
--    We will see how to do so in the next section. *)
-- 다음 절에서 그 방법을 살펴보자.
--
-- (** Complete these Hoare triples by providing an appropriate
--     precondition using [exists], then prove then with [apply
--     hoare_asgn]. If you find that tactic doesn't suffice, double check
--     that you have completed the triple properly. *)
-- [exists]로 적절한 사전조건을 제시해 다음 호어 삼중항을 완성하고, [apply hoare_asgn]으로
-- 증명하라. 이 전술만으로 증명이 끝나지 않으면 삼중항을 올바르게 완성했는지 다시 살펴보자.
--
-- (** **** Exercise: 2 stars, standard, optional (hoare_asgn_examples1) *)
-- **** 연습문제: 별 2개, 표준, 선택 (hoare_asgn_examples1)
-- Example hoare_asgn_examples1 :
--   exists P,
--     {{ P }}
--       X := 2 * X
--     {{ X <= 10 }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (hoare_asgn_examples2) *)
-- **** 연습문제: 별 2개, 표준, 선택 (hoare_asgn_examples2)
-- Example hoare_asgn_examples2 :
--   exists P,
--     {{ P }}
--       X := 3
--     {{ 0 <=  X /\ X <= 5 }}.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, especially useful (hoare_asgn_wrong) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (hoare_asgn_wrong)
--
-- (** The assignment rule looks backward to almost everyone the first
--     time they see it.  If it still seems puzzling to you, it may help
--     to think a little about alternative "forward" rules.  Here is a
--     seemingly natural one:
-- 대입 규칙을 처음 보면 대부분 방향이 거꾸로인 것 같다고 느낀다. 아직 낯설다면 ‘순방향’ 규칙을
-- 생각해 보자. 다음은 얼핏 자연스러워 보이는 규칙이다.
--
--       ------------------------------ (hoare_asgn_wrong)
--       {{ True }} X := a {{ X = a }}
--
--     Give a counterexample showing that this rule is incorrect and use
--     it to complete the proof below, showing that it is really a
--     counterexample.  (Hint: The rule universally quantifies over the
--     arithmetic expression [a], so your counterexample needs to
--     exhibit an [a] for which the rule doesn't work.) *)
-- 이 규칙이 틀렸음을 보일 반례를 찾고, 아래 증명을 완성해 실제로 반례가 된다는 사실을 확인하라.
-- (힌트: 규칙은 모든 산술식 [a]에 대해 성립한다고 주장하므로, 성립하지 않는 식 [a] 하나를 제시하면
-- 된다.)
--
-- Theorem hoare_asgn_wrong : exists a:aexp,
--   ~ {{ True }} X := a {{ X = a }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 3 stars, advanced, optional (hoare_asgn_fwd)
-- **** 연습문제: 별 3개, 심화, 선택 (hoare_asgn_fwd)
--
--     By using a _parameter_ [m] (a Rocq number) to remember the
--     original value of [X] we can define a Hoare rule for assignment
--     that does, intuitively, "work forwards" rather than backwards.
-- Rocq의 수 [m]을 _매개변수_로 두어 [X]의 원래 값을 기억하면 직관적으로 ‘앞으로’ 진행하는 호어
-- 대입 규칙을 정의할 수 있다.
--
--        ------------------------------------------ (hoare_asgn_fwd)
--        {{fun st => P st /\ st X = m}}
--          X := a
--        {{fun st => P (X !-> m ; st) /\ st X = aeval (X !-> m ; st) a }}
--
--     Note that we need to write out the postcondition in "desugared"
--     form, because it needs to talk about two different states: we use
--     the original value of [X] to reconstruct the state [st'] before the
--     assignment took place.  (Also note that this rule is more complicated
--     than [hoare_asgn]!)
-- 사후조건에서는 서로 다른 두 상태를 다뤄야 하므로 간편 표기를 풀어 써야 한다. 현재 상태에서 [X]의
-- 원래 값을 복원하면 대입 전의 상태 [st']를 재구성할 수 있다. (이 규칙이 [hoare_asgn]보다
-- 복잡하다는 점도 눈여겨보자!)
--
--     Prove that this rule is correct. *)
-- 이 규칙이 옳음을 증명하라.
--
-- Theorem hoare_asgn_fwd :
--   forall (m:nat) (a:aexp) (P : Assertion),
--   {{P /\ X = m}}
--     X := a
--   {{ $(fun st => (P (X !-> m ; st)
--              /\ st X = aeval (X !-> m ; st) a)) }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced, optional (hoare_asgn_fwd_exists)
-- **** 연습문제: 별 2개, 심화, 선택 (hoare_asgn_fwd_exists)
--
--     Another way to define a forward rule for assignment is to
--     existentially quantify over the previous value of the assigned
--     variable.  Prove that it is correct.
-- 순방향 대입 규칙을 정의하는 또 다른 방법은 대입할 변수의 이전 값에 존재 양화사를 쓰는 것이다. 이
-- 규칙이 옳음을 증명하라.
--
--       ------------------------------------ (hoare_asgn_fwd_exists)
--       {{fun st => P st}}
--         X := a
--       {{fun st => exists m, P (X !-> m ; st) /\
--                      st X = aeval (X !-> m ; st) a }}
-- *)
--
-- Theorem hoare_asgn_fwd_exists :
--   forall a (P : Assertion),
--   {{ P }}
--     X := a
--   {{ $(fun st => exists m, P (X !-> m ; st) /\
--                 st X = aeval (X !-> m ; st) a) }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Assignment
-- ### 대입

--  The rule for assignment is the most fundamental of the Hoare logic
--  proof rules. Here's how it works.
-- 대입 규칙은 호어 논리의 증명 규칙 가운데 가장 기본이 된다. 예제로 살펴보자.
--
--  Consider this incomplete Hoare triple:
-- 다음은 사전조건을 비워 둔 호어 삼중항이다.
--
--      {{ ??? }}  X := Y  {{ X = 1 }}
--
--  We want to assign `Y` to `X` and finish in a state where `X` is `1`.
--  What could the precondition be?
-- `Y`를 `X`에 대입한 뒤 `X`가 `1`인 상태에 도달하려 한다. 어떤 사전조건이 필요할까?
--
--  One possibility is `Y = 1`, because if `Y` is already `1` then
--  assigning it to `X` causes `X` to be `1`. That leads to a valid Hoare
--  triple:
-- 한 가지 답은 `Y = 1`이다. `Y`가 이미 `1`이라면 그 값을 `X`에 대입했을 때 `X`도 `1`이 되므로 다음
-- 삼중항은 타당하다.
--
--      {{ Y = 1 }}  X := Y  {{ X = 1 }}
--
--  It may seem as though coming up with that precondition must have taken
--  some clever thought. But there is a mechanical way we could have done
--  it: if we take the postcondition `X = 1` and in it replace `X` with `Y`
--  — that is, replace the left-hand side of the assignment statement with
--  the right-hand side — we get the precondition, `Y = 1`.
-- 이런 사전조건을 떠올리려면 묘수가 필요할 것 같지만 기계적으로 구할 수 있다. 사후조건 `X = 1`에서
-- `X`를 `Y`로 바꾸어 보자. 대입문의 좌변을 우변으로 바꾸기만 하면 사전조건 `Y = 1`을 얻는다.
--
--  That same idea works in more complicated cases. For example:
-- 조금 더 복잡한 식에도 같은 방법을 쓸 수 있다. 예를 들어 다음 식을 보자.
--
--      {{ ??? }}  X := X + Y  {{ X = 1 }}
--
--  If we replace the `X` in `X = 1` with `X + Y`, we get `X + Y = 1`. That
--  again leads to a valid Hoare triple:
-- `X = 1`의 `X`를 `X + Y`로 바꾸면 `X + Y = 1`이 된다. 이번에도 타당한 호어 삼중항을 얻는다.
--
--      {{ X + Y = 1 }}  X := X + Y  {{ X = 1 }}
--
--  Why does this technique work? The postcondition identifies some
--  property `P` that we want to hold of the variable `X` being assigned.
--  In this case, `P` is "equals `1`". To complete the triple and make it
--  valid, we need to identify a precondition that guarantees that property
--  will hold of `X`. Such a precondition must ensure that the same
--  property holds of *whatever is being assigned to* `X`. So, in the
--  example, we need "equals `1`" to hold of `X + Y`. That's exactly what
--  the technique guarantees.
-- 왜 이 방법이 통할까? 사후조건은 대입을 마친 변수 `X`가 만족해야 할 성질 `P`를 정한다. 여기서 `P`는
-- ‘`1`과 같다’이다. 삼중항을 타당하게 만들려면 대입 뒤의 `X`가 이 성질을 만족하도록 보장하는
-- 사전조건이 필요하다. 그러려면 *`X`에 대입할 값*이 이미 그 성질을 만족해야 한다. 위 예제에서는
-- `X + Y`가 ‘`1`과 같다’를 만족해야 하는데, 바로 앞의 방법으로 얻은 조건이 이를 보장한다.
--
--  In general, the postcondition could be some arbitrary assertion `Q`,
--  and the right-hand side of the assignment could be some arbitrary
--  arithmetic expression `a`:
-- 일반적으로 사후조건 자리에는 임의의 단언 `Q`가, 대입문의 우변에는 임의의 산술식 `a`가 올 수
-- 있다.
--
--      {{ ??? }}  X := a  {{ Q }}
--
--  The precondition would then be `Q`, but with any occurrences of `X` in
--  it replaced by `a`.
-- 이때 사전조건은 `Q` 안에 나타나는 모든 `X`를 `a`로 바꾼 것이다.
--
--  Let's introduce a notation for this idea of replacing occurrences:
--  Define `Q [X ↦ a]` to mean "`Q` where `a` is substituted in place of
--  `X`".
-- 이런 치환을 나타낼 표기를 도입하자. `Q [X ↦ a]`는 ‘`Q` 안의 `X` 자리에 `a`를 대입한 단언’이라는
-- 뜻이다.
--
--  This yields the Hoare logic rule for assignment:
-- 이 표기로 호어 논리의 대입 규칙을 쓸 수 있다.
--
--      {{ Q [X ↦ a] }}  X := a  {{ Q }}
--
--  One way of reading this rule is: If you want statement `X := a` to
--  terminate in a state that satisfies assertion `Q`, then it suffices to
--  start in a state that also satisfies `Q`, except where `a` is
--  substituted for every occurrence of `X`.
-- 이 규칙은 이렇게 읽을 수 있다. `X := a`가 단언 `Q`를 만족하는 상태에서 종료하도록 하려면, `Q`에
-- 나타나는 모든 `X`를 `a`로 바꾼 단언을 만족하는 상태에서 시작하면 충분하다.
--
--  To many people, this rule seems "backwards" at first, because it
--  proceeds from the postcondition to the precondition. Actually it makes
--  good sense to go in this direction: the postcondition is often what is
--  more important, because it characterizes what will be true after
--  running the code.
-- 처음에는 사후조건에서 사전조건으로 거슬러 올라가는 이 규칙이 ‘거꾸로’처럼 보이기도 한다. 하지만
-- 실행이 끝난 뒤 어떤 사실이 성립해야 하는지를 나타내는 사후조건이 주된 관심사인 경우가 많으므로
-- 이 방향으로 생각하는 것이 자연스럽다.
--
--  Nonetheless, it's also possible to formulate a "forward" assignment
--  rule. We'll do that later in some exercises.
-- 물론 ‘순방향’ 대입 규칙을 만들 수도 있다. 뒤의 연습문제에서 직접 만들어 보자.
--
--  Here are some valid instances of the assignment rule:
-- 다음은 대입 규칙을 적용해 얻은 타당한 삼중항들이다.
--
--      {{ (X ≤ 5) [X ↦ X + 1] }}        (that is, X + 1 ≤ 5)
--        X := X + 1
--      {{ X ≤ 5 }}
-- {{ (X ≤ 5) [X ↦ X + 1] }} (즉, X + 1 ≤ 5) X := X + 1 {{ X ≤ 5 }}
--
--      {{ (X = 3) [X ↦ 3] }}            (that is, 3 = 3)
--        X := 3
--      {{ X = 3 }}
-- {{ (X = 3) [X ↦ 3] }} (즉, 3 = 3) X := 3 {{ X = 3 }}
--
--      {{ (0 ≤ X ∧ X ≤ 5) [X ↦ 3] }}    (that is, 0 ≤ 3 ∧ 3 ≤ 5)
--        X := 3
--      {{ 0 ≤ X ∧ X ≤ 5 }}
-- {{ (0 ≤ X ∧ X ≤ 5) [X ↦ 3] }} (즉, 0 ≤ 3 ∧ 3 ≤ 5) X := 3 {{ 0 ≤ X ∧ X ≤ 5 }}
--
--  To formalize the rule, we must first formalize the idea of
--  "substituting an expression for an Imp variable in an assertion", which
--  we refer to as assertion substitution, or `Assertion.subst`.
-- 대입 규칙을 형식화하려면 먼저 ‘단언 속의 Imp 변수를 식으로 치환한다’는 말의 의미를 정의해야
-- 한다. 이 연산을 단언 치환, 또는 `Assertion.subst`라고 부른다.
--
--  Intuitively, given a proposition `P`, a variable `X`, and an arithmetic
--  expression `a`, we want to derive another proposition `P'` that is just
--  the same as `P` except that `P'` should mention `a` wherever `P`
--  mentions `X`.
-- 직관적으로는 명제 `P`, 변수 `X`, 산술식 `a`가 주어졌을 때 `P`에 나타나는 `X`만 전부 `a`로 바꾼
-- 새 명제 `P'`를 얻고 싶다.
--
--  This operation is related to the idea of substituting Imp expressions
--  for Imp variables that we saw in Equiv (`Aexp.subst` and friends). The
--  difference is that, here, `P` is an arbitrary Lean assertion, so we
--  can't directly "edit" its text.
-- Equiv 장에서 `Aexp.subst` 등으로 Imp 변수를 Imp 식으로 치환한 일을 떠올려 보자. 이번에는 `P`가
-- 임의의 Lean 단언이므로 그 내용을 직접 ‘편집’할 수 없다.
--
--  However, we can achieve the same effect by evaluating `P` in an updated
--  state, defined as follows:
-- 대신 다음과 같이 갱신한 상태에서 `P`를 평가하면 같은 효과를 얻을 수 있다.

namespace Assertion

def subst (x : Ident) (a : Aexp) (P : Assertion) : Assertion :=
  fun (st : State) => P (x →ₜ a.eval st ; st)

theorem subst_def {x : Ident} {a : Aexp} {P : Assertion} :
    Assertion.subst x a P =
      fun (st : State) => P (x →ₜ a.eval st ; st) := by
  rfl

@[simp]
theorem subst_apply {x : Ident} {a : Aexp} {P : Assertion}
    {st : State} :
    Assertion.subst x a P st ↔ P (x →ₜ a.eval st ; st) := by rfl

end Assertion

--  We write assertion substitution with the notation `P [X ↦ a]`,
--  implemented the same `{{ }}`-plus-typeclass way as the notations above.
-- 단언 치환은 `P [X ↦ a]`라고 쓴다. 위의 표기법처럼 `{{ }}`와 타입 클래스를 조합해 구현한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation: Assertion substitution)
-- 다음 세부 사항은 건너뛰어도 된다(표기법: 단언 치환).
namespace Assertion

/-- Assertion substitution, written inside the braces: `{{ (P) [X ↦ a]
}}`. The substituted assertion is re-read with the same notation, so
Imp variables in it mean state lookups as usual; a named assertion is
passed through directly.  The high priority keeps `P [X ↦ a]` from
being read as `P` applied to a one-element list of `KVPair`s (the `{X
↦ 1}` state notation is open chapter-wide). -/
-- 단언 치환은 `{{ (P) [X ↦ a] }}`처럼 중괄호 안에 쓴다. 치환할 단언은 같은 표기법으로 다시
-- 읽으므로 그 안의 Imp 변수는 평소처럼 상태 조회를 뜻하고, 이름이 붙은 단언은 그대로 전달한다. 이
-- 표기법에 높은 우선순위를 주면 `P [X ↦ a]`를 `P`에 원소가 하나인 `KVPair` 리스트를 적용한 것으로
-- 해석하는 일을 막는다. 이 장 전체에서 `{X ↦ 1}` 상태 표기를 열어 두기 때문에 이 구분이 필요하다.
scoped syntax:max (priority := high) term:arg " [" ident " ↦ "
  imp_aexp "]" : term

macro_rules
  | `(assn($st; $P [$x ↦ $a:imp_aexp])) =>
    match P with
    | `($_:ident) => ``(Assertion.subst $x (aexp { $a }) $P $st)
    | _ => ``(Assertion.subst $x (aexp { $a }) ({{ $P }}) $st)

end Assertion

namespace Assertion.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Elab Imp.Delab

/-- Print an `Assertion.subst` back in `P [x ↦ a]` notation.  Emits
the bare inside-the-braces form: the generic application case of
`delabBody` picks it up inside an assertion body, and the enclosing
printer supplies the single pair of braces. -/
-- `Assertion.subst`를 다시 `P [x ↦ a]` 표기로 출력한다. 중괄호 내부에 들어갈 부분만 내보내면
-- `delabBody`의 일반 함수 적용 처리가 이를 받아들이고, 바깥 출력기가 중괄호를 한 쌍 붙인다.
@[app_unexpander Assertion.subst]
def unexpandSubst : Unexpander
  | `($_ $x $a $P) => do
    let x ← match x with
      | `($x:ident) => pure x
      | `($s:str) => pure (mkObjectIdentFrom s.raw s.getString)
      | _ => throw ()
    match getAssn P with
    | `($P:ident) => `($P:ident [$x:ident ↦ $(getAexp a):imp_aexp])
    | P => `(($P) [$x:ident ↦ $(getAexp a):imp_aexp])
  | _ => throw ()

end Assertion.Delab
--  END DETAILS
-- 세부 설명 끝

--  This notation allows us to write this operation as:
-- 다음 표기를 쓰면 이 연산을 이렇게 적을 수 있다.
--
--      P [ X ↦ a ]
--
--  That is, `P [X ↦ a]` stands for an assertion — let's call it `P'` —
--  that behaves just like `P` except that, wherever `P` looks up the
--  variable `X` in the current state, `P'` instead uses the value of the
--  expression `a`.
-- `P [X ↦ a]`가 나타내는 단언을 `P'`라고 하자. `P'`는 `P`처럼 동작하되, `P`가 현재 상태에서 변수
-- `X`를 조회할 때마다 그 자리에 식 `a`의 값을 사용한다.
--
--  To see how this works in more detail, let's calculate what happens with
--  a couple of examples. First, suppose `P'` is `(X ≤ 5) [X ↦ 3]` — that
--  is, more formally, `P'` is the Lean expression
-- 실제로 어떤 결과가 나오는지 두 가지 예제를 계산해 보자. 먼저 `P'`가 `(X ≤ 5) [X ↦ 3]`이라고
-- 하자. 이를 Lean 식으로 풀어 쓰면 다음과 같다.
--
--      fun st =>
--        (fun st' => st'[X] ≤ 5)
--        (X →ₜ Aexp.eval st 3 ; st),
--
--  which simplifies to
-- 이 식을 간단히 하면
--
--      fun st =>
--        (fun st' => st'[X] ≤ 5)
--        (X →ₜ 3 ; st)
--
--  and further simplifies to
-- 이고, 함수를 적용하면
--
--      fun st =>
--        ((X →ₜ 3 ; st)[X]) ≤ 5
--
--  and finally to
-- 가 된다. 마지막으로 변숫값을 조회하면 다음 식이 남는다.
--
--      fun st =>
--        3 ≤ 5.
--
--  That is, `P'` is the assertion that `3` is less than or equal to `5`
--  (as expected).
-- 예상대로 `P'`는 `3`이 `5`보다 작거나 같다는 단언이다.
--
--  For a more interesting example, suppose `P'` is `(X ≤ 5) [X ↦
--  X + 1]`.
--  Formally, `P'` is the Lean expression
-- 이번에는 조금 더 흥미로운 예로 `P'`가 `(X ≤ 5) [X ↦ X + 1]`이라고 하자. Lean 식으로 쓰면 다음과
-- 같다.
--
--      fun st =>
--        (fun st' => st'[X] ≤ 5)
--        (X →ₜ Aexp.eval st (aexp { X + 1 }) ; st),
--
--  which simplifies to
-- 이 식을 간단히 하면
--
--      fun st =>
--        (X →ₜ Aexp.eval st (aexp { X + 1 }) ; st)[X] ≤ 5
--
--  and further simplifies to
-- 이고, 함수를 적용하면
--
--      fun st =>
--        (Aexp.eval st (aexp { X + 1 })) ≤ 5.
--
--  That is, `P'` is the assertion that `X + 1` is at most `5`.
-- 즉, `P'`는 `X + 1`이 `5` 이하라는 단언이다.
--
--  Some examples of using substitution:
-- 다음 예제는 치환을 어떻게 쓰는지 보여 준다.

#check {{ (X ≤ 10) [X ↦ 2 * X] }}
#check (∀ st, ({{ (X ≤ 10) [X ↦ 2 * X] }}) st)
-- Written explicitly:
-- 이를 명시적으로 쓰면 다음과 같다.
#check (fun st =>
  Assertion.subst X (aexp { 2 * X }) ({{ X ≤ 10 }}) st)

--  Output:
--    {{(X ≤ 10) [X ↦ 2 * X]}} : State → Prop

--  Output:
--    ∀ (st : State), ({{(X ≤ 10) [X ↦ 2 * X]}}) st : Prop

--  Output:
--    {{(X ≤ 10) [X ↦ 2 * X]}} : State → Prop

--  We can demonstrate formally that we have captured the intuitive meaning
--  of "assertion substitution" by proving some example logical
--  equivalences:
-- 다음 예제에서 두 단언이 논리적으로 동치임을 증명하면 방금 정의한 연산이 ‘단언 치환’의 직관과
-- 일치하는지 형식적으로 확인할 수 있다.

namespace ExampleAssertionSub
example :
    {{ (X ≤ 5) [X ↦ 3] }} ↞↠ {{ 3 ≤ 5 }} := by
  rw [assertIff_def]
  constructor
  · rw [assertImplies_def]
    intro st _
    simp
  · rw [assertImplies_def]
    intro st _
    simp

example :
    {{ (X ≤ 5) [X ↦ X + 1] }} ↞↠ {{ (X + 1) ≤ 5 }} := by
  rw [assertIff_def]
  constructor
  · rw [assertImplies_def]
    intro st
    simp
  · rw [assertImplies_def]
    intro st
    simp

end ExampleAssertionSub

--  Most of the `simp` calls rely on `Assertion.subst_apply` and
--  `TotalMap.update_eq`, plus some `Aexp` characterizing lemmas like
--  `Aexp.eval_num`.
-- 대부분의 `simp` 호출은 `Assertion.subst_apply`, `TotalMap.update_eq`, 그리고 `Aexp.eval_num`처럼
-- `Aexp`의 동작을 기술하는 보조정리를 사용한다.
--
--  Now, using the substitution operation we've just defined, we can give
--  the precise proof rule for assignment:
-- 이제 방금 정의한 치환 연산으로 대입의 증명 규칙을 엄밀하게 쓸 수 있다.
--
--      -------------------------- (hoare_asgn)
--      {{Q [X ↦ a]}} X := a {{Q}}
--
--  We can prove formally that this rule is indeed valid.
-- 이 규칙이 실제로 타당하다는 것도 형식적으로 증명할 수 있다.

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{ Q [x ↦ a] }} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st st' heval hQ
  inversion heval with
  | asgn n h =>
    subst h
    rw [Assertion.subst_def] at hQ
    exact hQ

--  Here's a first formal proof of a Hoare triple using this rule.
-- 다음은 이 규칙을 사용해 호어 삼중항을 형식적으로 증명하는 첫 예제다.

theorem assertion_sub_example :
    {{ (X < 5) [X ↦ X + 1] }}
      X := X + 1
    {{ X < 5 }} := by
  exact hoare_asgn

--  Of course, we'd probably prefer to work with this simpler triple:
-- 실제로는 다음처럼 간단한 삼중항을 쓰고 싶을 것이다.
--
--      {{X < 4}} X := X + 1 {{X < 5}}
--
--  We will see how to do so in the next section.
-- 다음 절에서 그 방법을 살펴보자.
--
--  Several proofs below use the facts about total-map updates proved in
--  the *Typeclasses* chapter — `TotalMap.update_eq`,
--  `TotalMap.update_neq`, `TotalMap.update_shadow`,
--  `TotalMap.update_same`, and `TotalMap.update_permute`. Make sure you
--  understand their statements.
-- 아래의 여러 증명은 *Typeclasses* 장에서 전체 맵의 갱신에 관해 증명한 `TotalMap.update_eq`,
-- `TotalMap.update_neq`, `TotalMap.update_shadow`, `TotalMap.update_same`,
-- `TotalMap.update_permute`를 사용한다. 각 정리가 무엇을 말하는지 확인해 두자.
--
--  Complete these Hoare triples by providing an appropriate precondition
--  using `exists`, then prove them with `apply
--  hoare_asgn`. If you find
--  that tactic doesn't suffice, double check that you have completed the
--  triple properly.
-- `exists`로 적절한 사전조건을 제시해 다음 호어 삼중항을 완성하고, `apply hoare_asgn`으로
-- 증명하라. 이 전술만으로 증명이 끝나지 않으면 삼중항을 올바르게 완성했는지 다시 확인하라.

--  ### Exercise (2 stars): hoare_asgn_examples1 (Optional) ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_examples1 (선택) ⭐⭐

theorem hoare_asgn_examples1 :
    ∃ P : Assertion,
      {{ P }}
        X := 2 * X
      {{ X ≤ 10 }} := by
  sorry

--  ### Exercise (2 stars): hoare_asgn_examples2 (Optional) ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_examples2 (선택) ⭐⭐

theorem hoare_asgn_examples2 :
    ∃ P : Assertion,
      {{ P }}
        X := 3
      {{ 0 ≤ X ∧ X ≤ 5 }} := by
  sorry

--  ### Exercise (2 stars): hoare_asgn_wrong ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_wrong ⭐⭐

--  The assignment rule looks backward to almost everyone the first time
--  they see it. If it still seems puzzling to you, it may help to think a
--  little about alternative "forward" rules. Here is a seemingly natural
--  one:
-- 대입 규칙을 처음 보면 대부분 방향이 거꾸로인 것 같다고 느낀다. 아직 낯설다면 ‘순방향’ 규칙을
-- 생각해 보자. 다음은 얼핏 자연스러워 보이는 규칙이다.
--
--      ----------------------------- (hoare_asgn_wrong)
--      {{ True }} X := a {{ X = a }}
--
--  Give a counterexample showing that this rule is incorrect and use it to
--  complete the proof below, showing that it is really a counterexample.
--  (Hint: The rule universally quantifies over the arithmetic expression
--  `a`, so your counterexample needs to exhibit an `a` for which the rule
--  doesn't work.)
-- 이 규칙이 틀렸음을 보일 반례를 찾고, 아래 증명을 완성해 실제로 반례가 된다는 사실을 확인하라.
-- (힌트: 규칙은 모든 산술식 `a`에 대해 성립한다고 주장하므로, 성립하지 않는 식 `a` 하나를 제시하면
-- 된다.)

theorem hoare_asgn_wrong : ∃ a : Aexp,
    ¬ {{ True }} X := a {{ X = a }} := by
  sorry

--  ### Exercise (3 stars): hoare_asgn_fwd (Advanced, Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): hoare_asgn_fwd (심화, 선택) ⭐⭐⭐

--  By using a *parameter* `m` (a Lean number) to remember the original
--  value of `X` we can define a Hoare rule for assignment that does,
--  intuitively, "work forwards" rather than backwards.
-- Lean의 수 `m`을 *매개변수*로 두어 `X`의 원래 값을 기억하면 직관적으로 ‘앞으로’ 진행하는 호어
-- 대입 규칙을 정의할 수 있다.
--
--      ------------------------------------------ (hoare_asgn_fwd)
--      {{ P ∧ X = m }}
--        X := a
--      {{ fun st => P (X →ₜ m ; st) ∧ st[X] = a.eval (X →ₜ m ; st) }}
--
--  Note that we need to write out the postcondition in "desugared" form,
--  because it needs to talk about two different states: we use the
--  original value of `X` to reconstruct the state `st'` before the
--  assignment took place. (Also note that this rule is more complicated
--  than `hoare_asgn`!)
-- 사후조건에서는 서로 다른 두 상태를 다뤄야 하므로 간편 표기를 풀어 써야 한다. 현재 상태에서 `X`의
-- 원래 값을 복원하면 대입 전의 상태 `st'`를 재구성할 수 있다. (이 규칙이 `hoare_asgn`보다
-- 복잡하다는 점도 눈여겨보자!)
--
--  Prove that this rule is correct.
-- 이 규칙이 옳음을 증명하라.

theorem hoare_asgn_fwd {m : Nat} {a : Aexp} {P : Assertion} :
    {{ P ∧ X = m }}
      X := a
    {{ fun st => P (X →ₜ m ; st)
         ∧ st[X] = a.eval (X →ₜ m ; st) }} := by
  sorry

--  ### Exercise (2 stars): hoare_asgn_fwd_exists (Advanced, Optional) ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_fwd_exists (심화, 선택) ⭐⭐

--  Another way to define a forward rule for assignment is to existentially
--  quantify over the previous value of the assigned variable. Prove that
--  it is correct.
-- 순방향 대입 규칙을 정의하는 또 다른 방법은 대입할 변수의 이전 값에 존재 양화사를 쓰는 것이다. 이
-- 규칙이 옳음을 증명하라.
--
--      ------------------------------------ (hoare_asgn_fwd_exists)
--      {{ P }}
--        X := a
--      {{ fun st => ∃ m, P (X →ₜ m ; st) ∧
--                      st[X] = a.eval (X →ₜ m ; st) }}

theorem hoare_asgn_fwd_exists {a : Aexp} {P : Assertion} :
    {{ P }}
      X := a
    {{ fun st => ∃ m, P (X →ₜ m ; st) ∧
         st[X] = a.eval (X →ₜ m ; st) }} := by
  sorry


-- (** ** Consequence *)
-- ** 귀결 규칙
--
-- (** Sometimes the preconditions and postconditions we get from the
--     Hoare rules won't quite be the ones we want in the particular
--     situation at hand -- they may be logically equivalent but have a
--     different syntactic form that fails to unify with the goal we are
--     trying to prove, or they actually may be logically weaker (for
--     preconditions) or stronger (for postconditions) than what we need. *)
-- 호어 규칙에서 얻은 사전조건과 사후조건이 지금 필요한 조건과 꼭 맞지는 않을 때가 있다.
-- 논리적으로는 동치여도 식의 모양이 달라 증명 목표와 단일화되지 않을 수 있다. 또는 규칙에서 얻은
-- 사전조건이 필요한 것보다 논리적으로 약하거나 사후조건이 더 강할 수도 있다.
--
-- (** For instance,
-- 예를 들어 다음 삼중항은
--
--       {{(X = 3) [X |-> 3]}} X := 3 {{X = 3}},
--
--     follows directly from the assignment rule, but
-- 대입 규칙에서 바로 얻을 수 있지만 다음 삼중항은 그렇지 않다.
--
--       {{True}} X := 3 {{X = 3}}
--
--     does not.  This triple is valid, but it is not an instance of
--     [hoare_asgn] because [True] and [(X = 3) [X |-> 3]] are not
--     syntactically equal assertions.
-- 이 삼중항도 타당하지만 [True]와 [(X = 3) [X |-> 3]]은 구문상 같은 단언이 아니므로 [hoare_asgn]을
-- 직접 적용할 수 없다.
--
--     However, they are logically _equivalent_, so if one triple is
--     valid, then the other must certainly be as well.  We can capture
--     this observation with the following rule:
-- 하지만 두 단언은 논리적으로 _동치_이므로 한 삼중항이 타당하면 다른 삼중항도 타당하다. 이 관찰을
-- 다음 규칙으로 나타낼 수 있다.
--
--                 {{P'}} c {{Q}}
--                   P <<->> P'
--              ---------------------
--                 {{P}} c {{Q}}
-- *)
--
-- (** Taking this line of thought a bit further, we can see that
--     strengthening the precondition or weakening the postcondition of a
--     valid triple always produces another valid triple. This
--     observation is captured by two _Rules of Consequence_.
-- 여기서 한 걸음 더 나아가면, 타당한 삼중항의 사전조건을 강화하거나 사후조건을 약화해도 항상
-- 타당한 삼중항을 얻는다는 것을 알 수 있다. 이를 나타내는 두 규칙을 _귀결 규칙_이라 한다.
--
--                 {{P'}} c {{Q}}
--                    P ->> P'
--          -----------------------------   (hoare_consequence_pre)
--                 {{P}} c {{Q}}
--
--                 {{P}} c {{Q'}}
--                   Q' ->> Q
--          -----------------------------    (hoare_consequence_post)
--                 {{P}} c {{Q}}
-- *)
--
-- (** Here are the formal versions: *)
-- 형식적으로 쓰면 다음과 같다.
--
-- Theorem hoare_consequence_pre : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   unfold valid_hoare_triple, "->>".
--   intros P P' Q c Hhoare Himp st st' Heval Hpre.
--   apply Hhoare with (st := st).
--   - assumption.
--   - apply Himp. assumption.
-- Qed.
--
-- Theorem hoare_consequence_post : forall (P Q Q' : Assertion) c,
--   {{P}} c {{Q'}} ->
--   Q' ->> Q ->
--   {{P}} c {{Q}}.
-- Proof.
--   unfold valid_hoare_triple, "->>".
--   intros P Q Q' c Hhoare Himp st st' Heval Hpre.
--   apply Himp.
--   apply Hhoare with (st := st).
--   - assumption.
--   - assumption.
-- Qed.
--
-- (** For example, we can use the first consequence rule like this:
-- 예를 들어 첫 번째 귀결 규칙은 다음과 같이 쓸 수 있다.
--
--     {{ True }} ->>
--     {{ (X = 1) [X |-> 1] }}
--       X := 1
--     {{ X = 1 }}
--
--     Or, formally... *)
-- 이를 형식적 증명으로 쓰면 다음과 같다.
--
-- Example hoare_asgn_example1 :
--   {{True}} X := 1 {{X = 1}}.
-- Proof.
--   (* WORKED IN CLASS *)
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - unfold "->>", assertion_sub, t_update; simpl.
--     intros st _. reflexivity.
-- Qed.
--
-- (** We can also use it to prove the example mentioned earlier.
-- 앞에서 본 예제도 이 규칙으로 증명할 수 있다.
--
--     {{ X < 4 }} ->>
--     {{ (X < 5)[X |-> X + 1] }}
--       X := X + 1
--     {{ X < 5 }}
--
--    Or, formally ... *)
-- 같은 내용을 형식적으로 써 보자.
--
-- Example assertion_sub_example2 :
--   {{X < 4}}
--     X := X + 1
--   {{X < 5}}.
-- Proof.
--   (* WORKED IN CLASS *)
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - unfold "->>", assertion_sub, t_update.
--     intros st H. simpl in *. lia.
-- Qed.
--
-- (** Finally, here is a combined rule of consequence that allows us to
--     vary both the precondition and the postcondition.
-- 마지막으로 사전조건과 사후조건을 한꺼번에 바꿀 수 있도록 두 귀결 규칙을 합치면 다음과 같다.
--
--                 {{P'}} c {{Q'}}
--                    P ->> P'
--                    Q' ->> Q
--          -----------------------------   (hoare_consequence)
--                 {{P}} c {{Q}}
-- *)
--
-- Theorem hoare_consequence : forall (P P' Q Q' : Assertion) c,
--   {{P'}} c {{Q'}} ->
--   P ->> P' ->
--   Q' ->> Q ->
--   {{P}} c {{Q}}.
-- Proof.
--   intros P P' Q Q' c Htriple Hpre Hpost.
--   apply hoare_consequence_pre with (P' := P').
--   - apply hoare_consequence_post with (Q' := Q'); assumption.
--   - assumption.
-- Qed.
--
-- (* ================================================================= *)

--  ### Consequence
-- ### 귀결 규칙

--  Sometimes the preconditions and postconditions we get from the Hoare
--  rules won't quite be the ones we want in the particular situation at
--  hand — they may be logically equivalent but have a different syntactic
--  form that fails to unify with the goal we are trying to prove, or they
--  actually may be logically weaker (for preconditions) or stronger (for
--  postconditions) than what we need.
-- 호어 규칙에서 얻은 사전조건과 사후조건이 지금 필요한 조건과 꼭 맞지는 않을 때가 있다.
-- 논리적으로는 동치여도 식의 모양이 달라 증명 목표와 단일화되지 않을 수 있다. 또는 규칙에서 얻은
-- 사전조건이 필요한 것보다 논리적으로 약하거나 사후조건이 더 강할 수도 있다.
--
--  For instance,
-- 예를 들어 다음 삼중항은
--
--      {{(X = 3) [X ↦ 3]}} X := 3 {{X = 3}},
--
--  follows directly from the assignment rule, but
-- 대입 규칙에서 바로 얻을 수 있지만 다음 삼중항은 그렇지 않다.
--
--      {{True}} X := 3 {{X = 3}}
--
--  does not. This triple is valid, but it is not an instance of
--  `hoare_asgn` because `True` and `(X = 3) [X ↦ 3]` are not syntactically
--  equal assertions.
-- 이 삼중항도 타당하지만 `True`와 `(X = 3) [X ↦ 3]`은 구문상 같은 단언이 아니므로 `hoare_asgn`을
-- 직접 적용할 수 없다.
--
--  However, they are logically *equivalent*, so if one triple is valid,
--  then the other must certainly be as well. We can capture this
--  observation with the following rule:
-- 하지만 두 단언은 논리적으로 *동치*이므로 한 삼중항이 타당하면 다른 삼중항도 타당하다. 이 관찰을
-- 다음 규칙으로 나타낼 수 있다.
--
--      {{P'}} c {{Q}}
--          P ↞↠ P'
--      --------------
--      {{P}} c {{Q}}
--
--  Taking this line of thought a bit further, we can see that
--  strengthening the precondition or weakening the postcondition of a
--  valid triple always produces another valid triple. This observation is
--  captured by two *Rules of Consequence*.
-- 여기서 한 걸음 더 나아가면, 타당한 삼중항의 사전조건을 강화하거나 사후조건을 약화해도 항상
-- 타당한 삼중항을 얻는다는 것을 알 수 있다. 이를 나타내는 두 규칙을 *귀결 규칙*이라 한다.
--
--      {{P'}} c {{Q}}
--          P ↠ P'
--      --------------   (hoare_consequence_pre)
--      {{P}} c {{Q}}
--
--      {{P}} c {{Q'}}
--         Q' ↠ Q
--      --------------   (hoare_consequence_post)
--      {{P}} c {{Q}}
--
--  Here are the formal versions:
-- 형식적으로 쓰면 다음과 같다.

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare heval
  rw [assertImplies_def] at himp
  exact himp _ hpre

theorem hoare_consequence_post {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  rw [assertImplies_def] at himp
  apply himp
  exact hhoare heval hpre

--  For example, we can use the first consequence rule like this:
-- 예를 들어 첫 번째 귀결 규칙은 다음과 같이 쓸 수 있다.
--
--      {{ True }} ↠
--      {{ (X = 1) [X ↦ 1] }}
--        X := 1
--      {{ X = 1 }}
--
--  Or, formally...
-- 이를 형식적 증명으로 쓰면 다음과 같다.

theorem hoare_asgn_example1 :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre (P' := {{ (X = 1) [X ↦ 1] }})
  · exact hoare_asgn
  · rw [assertImplies_def]
    intro st _
    simp

--  We can also use it to prove the example mentioned earlier.
-- 앞에서 본 예제도 이 규칙으로 증명할 수 있다.
--
--      {{ X < 4 }} ↠
--      {{ (X < 5)[X ↦ X + 1] }}
--        X := X + 1
--      {{ X < 5 }}
--
--  Or, formally ...
-- 같은 내용을 형식적으로 써 보자.

theorem assertion_sub_example2 :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre (P' := {{ (X < 5) [X ↦ X + 1] }})
  · exact hoare_asgn
  · rw [assertImplies_def]
    simp
    lia

--  Finally, here is a combined rule of consequence that allows us to vary
--  both the precondition and the postcondition.
-- 마지막으로 사전조건과 사후조건을 한꺼번에 바꿀 수 있도록 두 귀결 규칙을 합치면 다음과 같다.
--
--      {{P'}} c {{Q'}}
--           P ↠ P'
--          Q' ↠ Q
--      ---------------   (hoare_consequence)
--       {{P}} c {{Q}}

theorem hoare_consequence {P P' Q Q' : Assertion} {c : Com}
    (htriple : {{ P' }} c {{ Q' }}) (hpre : P ↠ P') (hpost : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  apply hoare_consequence_pre (P' := P')
  · exact hoare_consequence_post htriple hpost
  · exact hpre


-- (** ** Automation *)
-- ** 증명 자동화
--
-- (** Many of the proofs we have done so far with Hoare triples can be
--     streamlined using the automation techniques that we introduced in
--     the [Auto] chapter of _Logical Foundations_.
-- 지금까지 살펴본 호어 삼중항 증명 중 상당수는 _Logical Foundations_의 [Auto] 장에서 배운 자동화
-- 기법으로 간결하게 쓸 수 있다.
--
--     Recall that the [auto] tactic can be told to [unfold] definitions
--     as part of its proof search.  Let's give it that hint for the
--     definitions and coercions we're using: *)
-- [auto]가 증명을 탐색하는 도중에 정의를 [unfold]하도록 지정할 수 있었다. 여기서 쓰는 정의와 강제
-- 변환도 펼치도록 힌트를 주자.
--
-- Hint Unfold assert_implies assertion_sub t_update : core.
-- Hint Unfold valid_hoare_triple : core.
-- Hint Unfold assert_of_Prop Aexp_of_nat Aexp_of_aexp : core.
--
-- (** Also recall that [auto] will search for a proof involving [intros]
--     and [apply].  By default, the theorems that it will apply include
--     any of the local hypotheses, as well as theorems in the "core" hint
--     database. *)
-- [auto]는 [intros]와 [apply]를 사용해 증명을 탐색한다. 기본적으로 현재 문맥의 가설과 ‘core’ 힌트
-- 데이터베이스의 정리들을 적용해 본다.
--
-- (** The proof of [hoare_consequence_pre], repeated below, looks
--     like an opportune place for such automation, because all it does
--     is [unfold], [intros], and [apply].  (It uses [assumption], too,
--     but that's just application of a hypothesis.) *)
-- 아래에 다시 적은 [hoare_consequence_pre]의 증명은 자동화를 시도하기에 알맞다. [unfold], [intros],
-- [apply]만 쓰기 때문이다. ([assumption]도 쓰지만 이것도 가설을 적용하는 일이다.)
--
-- Theorem hoare_consequence_pre' : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   unfold valid_hoare_triple, "->>".
--   intros P P' Q c Hhoare Himp st st' Heval Hpre.
--   apply Hhoare with (st := st).
--   - assumption.
--   - apply Himp. assumption.
-- Qed.
--
-- (** Merely using [auto], though, doesn't complete the proof. *)
-- 하지만 [auto]만으로는 증명이 끝나지 않는다.
--
-- Theorem hoare_consequence_pre'' : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   auto. (* no progress *)
-- 진전 없음
-- Abort.
--
-- (** The problem is the [apply Hhoare with...] part of the proof.  Rocq
--     isn't able to figure out how to instantiate [st] without some help
--     from us.  Recall, though, that there are versions of many tactics
--     that will use _existential variables_ to make progress even when
--     the regular versions of those tactics would get stuck.
-- 문제가 되는 부분은 [apply Hhoare with...]이다. Rocq이 스스로 [st]에 넣을 값을 찾지 못한다.
-- 하지만 많은 전술에는 _존재 변수_를 사용해 일반 전술이 막히는 곳에서도 진행할 수 있는 변형이
-- 있었다.
--
--     Here, the [eapply] tactic will introduce an existential variable
--     [?st] as a placeholder for [st], and [eassumption] will
--     instantiate [?st] with [st] when it discovers [st] in assumption
--     [Heval].  By using [eapply] we are essentially telling Rocq, "Be
--     patient: The missing part is going to be filled in later in the
--     proof." *)
-- 여기서 [eapply]는 [st] 자리에 존재 변수 [?st]를 두고, [eassumption]은 가설 [Heval]에서 [st]를
-- 발견하면 [?st]를 그 [st]로 채운다. [eapply]는 Rocq에 “지금 비어 있는 부분은 증명을 더 진행하면서
-- 채우면 된다”라고 알려 주는 셈이다.
--
-- Theorem hoare_consequence_pre''' : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   unfold valid_hoare_triple, "->>".
--   intros P P' Q c Hhoare Himp st st' Heval Hpre.
--   eapply Hhoare.
--   - eassumption.
--   - apply Himp. assumption.
-- Qed.
--
-- (** The [eauto] tactic will use [eapply] as part of its proof search.
--     So, the entire proof can actually be done in just one line. *)
-- [eauto]는 증명 탐색에 [eapply]를 사용한다. 덕분에 이 증명 전체를 한 줄로 쓸 수 있다.
--
-- Theorem hoare_consequence_pre'''' : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   eauto.
-- Qed.
--
-- (** Of course, it's hard to predict that [eauto] suffices here
--     without having gone through the original proof of
--     [hoare_consequence_pre] to see the tactics it used. But now that
--     we know [eauto] worked there, it's a good bet that it will also
--     work for [hoare_consequence_post]. *)
-- [hoare_consequence_pre]의 원래 증명에서 어떤 전술을 썼는지 먼저 살펴보지 않았다면 [eauto]만으로
-- 충분하다고 예상하기는 어렵다. 하지만 이 증명에서 통한다는 것을 확인했으니
-- [hoare_consequence_post]에서도 통하리라 기대할 수 있다.
--
-- Theorem hoare_consequence_post' : forall (P Q Q' : Assertion) c,
--   {{P}} c {{Q'}} ->
--   Q' ->> Q ->
--   {{P}} c {{Q}}.
-- Proof.
--   eauto.
-- Qed.
--
-- (** We can also use [eapply] to streamline a proof
--     ([hoare_asgn_example1]), that we did earlier as an example of
--     using the consequence rule: *)
-- 앞에서 귀결 규칙의 예로 증명한 [hoare_asgn_example1]도 [eapply]를 쓰면 짧아진다.
--
-- Example hoare_asgn_example1' :
--   {{True}} X := 1 {{X = 1}}.
-- Proof.
--   eapply hoare_consequence_pre. (* no need to state an assertion *)
-- 단언을 명시할 필요가 없다.
--   - apply hoare_asgn.
--   - unfold "->>", assertion_sub, t_update.
--     intros st _. simpl. reflexivity.
-- Qed.
--
-- (** The final bullet of that proof also looks like a candidate for
--     automation. *)
-- 이 증명의 마지막 항목도 자동화할 수 있어 보인다.
--
-- Example hoare_asgn_example1'' :
--   {{True}} X := 1 {{X = 1}}.
-- Proof.
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - auto.
-- Qed.
--
-- (** Now we have quite a nice proof script: it simply identifies the
--     Hoare rules that need to be used and leaves the remaining
--     low-level details up to Rocq to figure out. *)
-- 이제 증명 스크립트에는 필요한 호어 규칙만 명시하면 된다. 나머지 세부 사항은 Rocq이 처리한다.
--
-- (** By now it might be apparent that the _entire_ proof could be
--     automated if we added [hoare_consequence_pre] and [hoare_asgn] to
--     the hint database.  We won't do that in this chapter, so that we
--     can get a better understanding of when and how the Hoare rules are
--     used.  In the next chapter, [Hoare2], we'll dive deeper into
--     automating entire proofs of Hoare triples. *)
-- 여기까지 보면 [hoare_consequence_pre]와 [hoare_asgn]을 힌트 데이터베이스에 추가하면 증명
-- _전체_도 자동화할 수 있으리라는 생각이 들 것이다. 이 장에서는 호어 규칙을 언제 어떻게 쓰는지
-- 익히기 위해 직접 적용한다. 다음 장 [Hoare2]에서 호어 삼중항 증명 전체를 자동화하는 방법을 더
-- 깊이 살펴본다.
--
-- (** The other example of using consequence that we did earlier,
--     [hoare_asgn_example2], requires a little more work to automate.
--     We can streamline the first line with [eapply], but we can't just use
--     [auto] for the final bullet, since it needs [lia]. *)
-- 앞에서 귀결 규칙의 또 다른 예로 본 [hoare_asgn_example2]를 자동화하려면 작업이 조금 더 필요하다.
-- 첫 줄은 [eapply]로 줄일 수 있지만 마지막 항목에는 [lia]가 필요해 [auto]만으로는 충분하지 않다.
--
-- Example assertion_sub_example2' :
--   {{X < 4}}
--     X := X + 1
--   {{X < 5}}.
-- Proof.
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - auto. (* no progress *)
-- 진전 없음
--     unfold "->>", assertion_sub, t_update.
--     intros st H. simpl in *. lia.
-- Qed.
--
-- (** Let's introduce our own tactic to handle both that bullet and the
--     bullet from example 1: *)
-- 이 항목과 첫 번째 예제의 항목을 모두 처리할 전술을 직접 만들어 보자.
--
-- Ltac assertion_auto :=
--   try auto;  (* as in example 1, above *)
-- 위의 예제 1과 같이
--   try (unfold "->>", assertion_sub, t_update;
--        intros; simpl in *; lia). (* as in example 2 *)
-- 예제 2와 같이
--
-- Example assertion_sub_example2'' :
--   {{X < 4}}
--     X := X + 1
--   {{X < 5}}.
-- Proof.
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - assertion_auto.
-- Qed.
--
-- Example hoare_asgn_example1''':
--   {{True}} X := 1 {{X = 1}}.
-- Proof.
--   eapply hoare_consequence_pre.
--   - apply hoare_asgn.
--   - assertion_auto.
-- Qed.
--
-- (** Again, we have quite a nice proof script.  All the low-level
--     details of proofs about assertions have been taken care of
--     automatically. Of course, [assertion_auto] isn't able to prove
--     everything we could possibly want to know about assertions --
--     there's no magic here! But it's pretty good. *)
-- 이번에도 증명 스크립트가 간결해졌다. 단언을 다루는 증명의 세부 사항은 모두 자동으로 처리한다.
-- 물론 [assertion_auto]가 단언에 대해 알고 싶은 모든 사실을 증명하지는 못한다. 마법은 아니지만 꽤
-- 쓸 만한 전술이다.
--
-- (** **** Exercise: 2 stars, standard (hoare_asgn_examples_2)
-- **** 연습문제: 별 2개, 표준 (hoare_asgn_examples_2)
--
--     Prove these triples.  Try to make your proof scripts nicely
--     automated by following the examples above. *)
-- 다음 삼중항들을 증명하라. 위의 예제를 참고해 증명 스크립트를 자동화해 보자.
--
-- Example assertion_sub_ex1' :
--   {{ X <= 5 }}
--     X := 2 * X
--   {{ X <= 10 }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- Example assertion_sub_ex2' :
--   {{ 0 <= 3 /\ 3 <= 5 }}
--     X := 3
--   {{ 0 <= X /\ X <= 5 }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Automation
-- ### 증명 자동화

--  Many of the proofs we have done so far with Hoare triples can be
--  streamlined using the automation techniques that we introduced in the
--  *Automation* chapter of *Logical Foundations*.
-- 지금까지 살펴본 호어 삼중항 증명 중 상당수는 *Logical Foundations*의 *Automation* 장에서 배운
-- 자동화 기법으로 간결하게 쓸 수 있다.
--
--  Recall that `simp` rewrites with any lemmas we pass it. The definitions
--  whose meaning we keep needing to expose in this chapter —
--  `ValidHoareTriple`, `AssertImplies`, and `Assertion.subst` — each come
--  with a characterizing lemma (`validHoareTriple_def`,
--  `assertImplies_def`, `Assertion.subst_def`) restating the definition as
--  an equation. Passing these lemmas to `simp` replaces the defined
--  notions by their meanings wherever they appear. We'll do that
--  explicitly below (and shortly package the recipe up as a tactic of our
--  own).
-- `simp`는 인수로 받은 보조정리로 식을 다시 쓴다. 이 장에서 뜻을 자주 풀어 써야 하는 정의
-- `ValidHoareTriple`, `AssertImplies`, `Assertion.subst`에는 각각 정의를 등식으로 서술한 보조정리
-- `validHoareTriple_def`, `assertImplies_def`, `Assertion.subst_def`가 있다. 이 정리들을 `simp`에
-- 주면 정의된 표현이 나타나는 곳마다 원래 의미로 바꾼다. 아래에서는 이 과정을 명시적으로 수행하고,
-- 조금 뒤에 하나의 전술로 묶어 보자.
--
--  The proof of `hoare_consequence_pre`, repeated below, looks like an
--  opportune place for automation, because all it does is rewrite with the
--  characterizing lemmas, `intro`, and `apply`. (It uses `exact`, too, but
--  that's just application of a hypothesis.)
-- 아래에 다시 적은 `hoare_consequence_pre`의 증명은 자동화를 시도하기에 알맞다. 정의를 기술하는
-- 보조정리로 식을 다시 쓰고 `intro`와 `apply`를 적용하기만 하기 때문이다. (`exact`도 쓰지만 이것
-- 역시 가설을 적용하는 일이다.)

sf_recall
  theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
      (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
      {{ P }} c {{ Q }} := by
    rw [validHoareTriple_def] at hhoare ⊢
    intro st st' heval hpre
    apply hhoare heval
    rw [assertImplies_def] at himp
    exact himp _ hpre

--  Since `AssertImplies` is not marked `irreducible`, and
--  `assertImplies_def` is a proof by definitional equality, we can skip
--  the `rw [assertImplies_def] at himp` and use `P ↠ P'` like an
--  implication directly.
-- `AssertImplies`에는 `irreducible` 표시가 없고 `assertImplies_def`는 정의적 동등성에 의한
-- 증명이다. 그러므로 `rw [assertImplies_def] at himp`를 생략하고 `P ↠ P'`를 함의처럼 바로 사용할
-- 수 있다.

theorem hoare_consequence_pre' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare heval
  exact himp _ hpre

--  From now on, we will not usually rewrite `assertImplies_def`
--  explicitly.
-- 앞으로는 대개 `assertImplies_def`로 식을 다시 쓰는 단계를 명시하지 않는다.
--
--  Since, after the `rw` and `intro`, the remaining steps just apply
--  hypotheses to the goal (and each other), the remaining proof can be
--  compressed into a single tactic: `apply_rules`. Besides local
--  hypotheses, `apply_rules` also tries `rfl` and `trivial` automatically,
--  and `apply_rules [l₁, l₂, …]` additionally tries the given lemmas.
-- `rw`와 `intro` 이후에 남은 일은 가설을 목표나 다른 가설에 적용하는 것뿐이다. 따라서 남은 증명을
-- `apply_rules` 하나로 줄일 수 있다. `apply_rules`는 현재 문맥의 가설 외에 `rfl`과 `trivial`도
-- 자동으로 시도한다. `apply_rules [l₁, l₂, …]`라고 쓰면 지정한 보조정리도 시도한다.

theorem hoare_consequence_pre'' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

-- `apply hhoare`로 남겨 둔 시작 상태는 실행 가정 `heval`로 결정된다.
theorem hoare_consequence_pre''' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply hhoare
  · exact heval
  · exact himp st hpre

theorem hoare_consequence_pre'''' {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  apply_rules [hoare_consequence_pre]

--  The same trick works for `hoare_consequence_post`.
-- `hoare_consequence_post`에도 같은 방법이 통한다.

theorem hoare_consequence_post' {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

--  We can also leave a metavariable for `P'` in `hoare_asgn_example1`,
--  which we did earlier as an example of using the consequence rule:
-- 앞에서 귀결 규칙을 적용한 예제 `hoare_asgn_example1`에서도 `P'`를 메타변수로 남겨 둘 수 있다.

theorem hoare_asgn_example1' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · -- The goal is `{{?P'}} X := 1 {{X = 1}}`
-- 목표는 `{{?P'}} X := 1 {{X = 1}}`이다.
    exact hoare_asgn
    -- assigns `{{ (X = 1) [X ↦ 1] }}` to `?P'`, closing `case P'`
-- `?P'`에 `{{ (X = 1) [X ↦ 1] }}`를 대입해 `case P'`를 마친다.
  · intro st _
    -- Since `↠` is an implication, we can just use `intro` directly.
-- `↠`는 함의이므로 `intro`를 바로 쓸 수 있다.
    simp

--  The final bullet of that proof also looks like a candidate for
--  automation.
-- 이 증명의 마지막 항목도 자동화할 수 있어 보인다.

theorem hoare_asgn_example1'' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · simp [assertImplies_def]

--  Now we have quite a nice proof script: it simply identifies the Hoare
--  rules that need to be used and leaves the remaining low-level details
--  up to Lean to figure out.
-- 이제 증명 스크립트에는 필요한 호어 규칙만 명시하면 된다. 나머지 세부 사항은 Lean이 처리한다.
--
--  By now it might be apparent that the *entire* proof could be automated
--  by a more ambitious tactic that also knew about the Hoare rules
--  themselves. We won't build one in this chapter, so that we can get a
--  better understanding of when and how the Hoare rules are used. In the
--  next chapter, *Hoare2*, we'll dive deeper into automating entire proofs
--  of Hoare triples.
-- 호어 규칙까지 아는 전술을 만들면 증명 *전체*를 자동화할 수 있으리라는 생각이 들 것이다. 이
-- 장에서는 호어 규칙을 언제 어떻게 쓰는지 익히기 위해 그런 전술을 만들지 않는다. 다음 장
-- *Hoare2*에서 호어 삼중항 증명 전체를 자동화하는 방법을 더 깊이 살펴본다.
--
--  The other example of using consequence that we did earlier,
--  `assertion_sub_example2`, requires a little more work to automate.
--  `simp` simplifies the assertion implication in the final bullet, but
--  cannot finish it: the leftover goal is arithmetic, so it needs `lia`.
-- 앞에서 귀결 규칙의 또 다른 예로 본 `assertion_sub_example2`를 자동화하려면 작업이 조금 더
-- 필요하다. `simp`는 마지막 항목에서 단언 사이의 함의를 단순화하지만, 남은 목표가 산술 명제이므로
-- 마무리하려면 `lia`가 필요하다.

theorem assertion_sub_example2' :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · simp [assertImplies_def] -- an arithmetic goal remains
-- 산술 목표 하나가 남는다.
    lia

--  Let's introduce our own tactic to handle both that bullet and the
--  bullet from example 1. A `macro` declaration gives a name to a canned
--  sequence of tactics:
-- 이 항목과 첫 번째 예제의 항목을 모두 처리할 전술을 직접 만들어 보자. `macro` 선언은 미리 정한
-- 전술의 실행 순서에 이름을 붙여 준다.

macro "assertion_auto" : tactic =>
  `(tactic| focus
      (simp +decide
          [assertImplies_def, assertIff_def, validHoareTriple_def,
            Assertion.subst_def] at *
        <;> lia))

theorem assertion_sub_example2'' :
    {{X < 4}}
      X := X + 1
    {{X < 5}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · assertion_auto

theorem hoare_asgn_example1''' :
    {{True}} X := 1 {{X = 1}} := by
  apply hoare_consequence_pre
  · exact hoare_asgn
  · assertion_auto

--  Again, we have quite a nice proof script. All the low-level details of
--  proofs about assertions have been taken care of automatically. Of
--  course, `assertion_auto` isn't able to prove everything we could
--  possibly want to know about assertions — there's no magic here! But
--  it's pretty good.
-- 이번에도 증명 스크립트가 간결해졌다. 단언을 다루는 증명의 세부 사항은 모두 자동으로 처리한다.
-- 물론 `assertion_auto`가 단언에 대해 알고 싶은 모든 사실을 증명하지는 못한다. 마법은 아니지만 꽤
-- 쓸 만한 전술이다.

--  ### Exercise (2 stars): hoare_asgn_examples_2 ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_examples_2 ⭐⭐

--  Prove these triples. Try to make your proof scripts nicely automated by
--  following the examples above.
-- 다음 삼중항들을 증명하라. 위의 예제를 참고해 증명 스크립트를 자동화해 보자.

theorem assertion_sub_ex1' :
    {{ X ≤ 5 }}
      X := 2 * X
    {{ X ≤ 10 }} := by
  sorry

theorem assertion_sub_ex2' :
    {{ 0 ≤ 3 ∧ 3 ≤ 5 }}
      X := 3
    {{ 0 ≤ X ∧ X ≤ 5 }} := by
  sorry


-- (** ** Sequencing + Assignment *)
-- ** 순차 실행과 대입
--
-- (** Here's an example of a program involving both sequencing and
--     assignment.  Note the use of [hoare_seq] in conjunction with
--     [hoare_consequence_pre] and the [eapply] tactic. *)
-- 다음은 순차 실행과 대입을 함께 사용하는 프로그램이다. [hoare_seq]를 [hoare_consequence_pre],
-- [eapply]와 어떻게 조합하는지 살펴보자.
--
-- Example hoare_asgn_example3 : forall (a:aexp) (n:nat),
--   {{a = n}}
--     X := a;
--     skip
--   {{X = n}}.
-- Proof.
--   intros a n. eapply hoare_seq.
--   - (* right part of seq *)
-- 순차 실행의 오른쪽 명령
--     apply hoare_skip.
--   - (* left part of seq *)
-- 순차 실행의 왼쪽 명령
--     eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto.
-- Qed.
--
-- (** Informally, a nice way of displaying a proof using the sequencing
--     rule is as a "decorated program" where the intermediate assertion
--     [Q] is written between [c1] and [c2]:
-- 순차 실행 규칙을 사용한 증명은 비형식적으로 ‘단언을 단 프로그램’으로 나타내면 읽기 좋다. 중간
-- 단언 [Q]를 [c1]과 [c2] 사이에 적는 방식이다.
--
--               {{ a = n }}
--      X := a
--               {{ X = n }};    <--- decoration for Q
--      skip
--               {{ X = n }}
-- {{ a = n }} X := a {{ X = n }}; <--- 여기에 Q를 표시한다. skip {{ X = n }}
-- *)
-- (** We'll come back to the idea of decorated programs in much more
--     detail in the next chapter. *)
-- 다음 장에서는 이렇게 프로그램에 단언을 다는 방법을 더 자세히 살펴본다.
--
-- (** **** Exercise: 2 stars, standard, especially useful (hoare_asgn_example4)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (hoare_asgn_example4)
--
--     Translate this "decorated program" into a formal proof:
-- 다음과 같이 단언을 단 프로그램을 형식적 증명으로 옮겨 보자.
--
--                    {{ True }} ->>
--                    {{ 1 = 1 }}
--     X := 1
--                    {{ X = 1 }} ->>
--                    {{ X = 1 /\ 2 = 2 }};
--     Y := 2
--                    {{ X = 1 /\ Y = 2 }}
--
--    Note the use of "[->>]" decorations, each marking a use of
--    [hoare_consequence_pre].
-- [->>] 표기는 [hoare_consequence_pre]를 적용하는 곳마다 붙인다.
--
--    We've started you off by providing a use of [hoare_seq] that
--    explicitly identifies [X = 1] as the intermediate assertion. *)
-- 첫 단계로 [X = 1]을 중간 단언으로 명시한 [hoare_seq]의 적용을 적어 두었다.
--
-- Example hoare_asgn_example4 :
--   {{ True }}
--     X := 1;
--     Y := 2
--   {{ X = 1 /\ Y = 2 }}.
-- Proof.
--   eapply hoare_seq with (Q := {{ X = 1 }}).
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, standard (swap_exercise)
-- **** 연습문제: 별 3개, 표준 (swap_exercise)
--
--     Write an Imp program [c] that swaps the values of [X] and [Y] and
--     show that it satisfies the following specification:
-- [X]와 [Y]의 값을 맞바꾸는 Imp 프로그램 [c]를 작성하고 다음 명세를 만족함을 보여라.
--
--       {{X <= Y}} c {{Y <= X}}
--
--     Your proof should not need to use [unfold valid_hoare_triple].
-- 증명에 [unfold valid_hoare_triple]을 쓸 필요는 없다.
--
--     Hints:
-- 힌트
--        - Remember that Imp commands need to be enclosed in <{...}>
--          brackets.
-- - Imp 명령은 <{...}> 괄호로 감싸야 한다.
--        - Remember that the assignment rule works best when it's
--          applied "back to front," from the postcondition to the
--          precondition.  So your proof will want to start at the end
--          and work back to the beginning of your program.
-- - 대입 규칙은 사후조건에서 사전조건으로 ‘거슬러’ 적용하기 좋다. 프로그램 끝에서 증명을 시작해
-- 앞쪽으로 진행해 보자.
--        - Remember that [eapply] is your friend.)  *)
-- - [eapply]를 활용하자.
--
-- Definition swap_program : com
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem swap_exercise :
--   {{X <= Y}}
--     swap_program
--   {{Y <= X}}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced (invalid_triple)
-- **** 연습문제: 별 4개, 심화 (invalid_triple)
--
--     Show that
-- 다음 삼중항이
--
--     {{ a = n }} X := 3; Y := a {{ Y = n }}
--
--     is not a valid Hoare triple for some choices of [a] and [n].
-- [a]와 [n]의 선택에 따라 타당하지 않을 수 있음을 보여라.
--
--     Conceptual hint: Invent a particular [a] and [n] for which the
--     triple in invalid, then use those to complete the proof.
-- 아이디어 힌트: 삼중항을 타당하지 않게 만드는 [a]와 [n]을 하나씩 고르고, 그 값으로 증명을
-- 완성하자.
--
--     Technical hint: Hypothesis [H] below begins [forall a n, ...].
--     You'll want to instantiate that with the particular [a] and [n]
--     you've invented.  You can do that with [assert] and [apply], but
--     you may remember (from [Tactics.v] in Logical Foundations)
--     that Rocq offers an even easier tactic: [specialize].  If you write
-- 전술 힌트: 아래 가설 [H]는 [forall a n, ...]으로 시작한다. 이 가설에 방금 고른 [a]와 [n]을
-- 대입해야 한다. [assert]와 [apply]로 해도 되지만, _Logical Foundations_의 [Tactics.v]에서 배운
-- [specialize]를 쓰면 더 간단하다. 다음과 같이 쓰면
--
--        specialize H with (a := your_a) (n := your_n)
--
--     the hypothesis will be instantiated on [your_a] and [your_n].
-- 가설에 [your_a]와 [your_n]이 대입된다.
--
--     Having chosen your [a] and [n], proceed as follows:
-- [a]와 [n]을 골랐다면 다음 순서로 진행하자.
--      - Use the (assumed) validity of the given hoare triple to derive
--        a state [st'] in which [Y] has some value [y1]
-- - 주어진 호어 삼중항이 타당하다는 가정으로부터 [Y]가 어떤 값 [y1]을 갖는 상태 [st']를 도출한다.
--      - Use the evaluation rules ([E_Seq] and [E_Asgn]) to show that
--        [Y] has a _different_ value [y2] in the same final state [st']
-- - 평가 규칙 [E_Seq]와 [E_Asgn]을 사용해 같은 최종 상태 [st']에서 [Y]의 값이 [y1]과 _다른_ [y2]라는
-- 사실을 보인다.
--      - Since [y1] and [y2] are both equal to [st' Y], they are equal
--        to each other. But we chose them to be different, so this is a
--        contradiction, which finishes the proof.
-- - [y1]과 [y2]는 모두 [st' Y]와 같으므로 서로 같아야 한다. 그런데 두 값을 다르게 골랐으므로
-- 모순이다. 이로써 증명이 끝난다.
--  *)
--
-- Theorem invalid_triple : ~ forall (a : aexp) (n : nat),
--     {{ a = n }}
--       X := 3; Y := a
--     {{ Y = n }}.
-- Proof.
--   unfold valid_hoare_triple.
--   intros H.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Sequencing + Assignment
-- ### 순차 실행과 대입

--  Here's an example of a program involving both sequencing and
--  assignment. Note the use of `hoare_seq` in conjunction with
--  `hoare_consequence_pre` and `apply`'s metavariables.
-- 다음은 순차 실행과 대입을 함께 사용하는 프로그램이다. `hoare_seq`를 `hoare_consequence_pre`,
-- 그리고 `apply`가 도입하는 메타변수와 어떻게 조합하는지 살펴보자.

theorem hoare_asgn_example3 (a : Aexp) (n : Nat) :
    {{a = n}}
      X := a;
      skip
    {{X = n}} := by
  apply hoare_seq
  · -- right part of seq
-- 순차 실행의 오른쪽 명령
    exact hoare_skip
  · -- left part of seq
-- 순차 실행의 왼쪽 명령
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto

--  Informally, a nice way of displaying a proof using the sequencing rule
--  is as a "decorated program" where the intermediate assertion `Q` is
--  written between `c₁` and `c₂`:
-- 순차 실행 규칙을 사용한 증명은 비형식적으로 ‘단언을 단 프로그램’으로 나타내면 읽기 좋다. 중간
-- 단언 `Q`를 `c₁`과 `c₂` 사이에 적는 방식이다.
--
--               {{ a = n }}
--      X := a
--               {{ X = n }};    <--- decoration for Q
--      skip
--               {{ X = n }}
-- {{ a = n }} X := a {{ X = n }}; <--- 여기에 Q를 표시한다. skip {{ X = n }}
--
--  We'll come back to the idea of decorated programs in much more detail
--  in the next chapter.
-- 다음 장에서는 이렇게 프로그램에 단언을 다는 방법을 더 자세히 살펴본다.

--  ### Exercise (2 stars): hoare_asgn_example4 ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_example4 ⭐⭐

--  Translate this "decorated program" into a formal proof:
-- 다음과 같이 단언을 단 프로그램을 형식적 증명으로 옮겨 보자.
--
--                     {{ True }} ↠
--                     {{ 1 = 1 }}
--      X := 1
--                     {{ X = 1 }} ↠
--                     {{ X = 1 ∧ 2 = 2 }};
--      Y := 2
--                     {{ X = 1 ∧ Y = 2 }}
--
--  Note the use of "`↠`" decorations, each marking a use of
--  `hoare_consequence_pre`.
-- `↠` 표기는 `hoare_consequence_pre`를 적용하는 곳마다 붙인다.
--
--  We've started you off by providing a use of `hoare_seq` that explicitly
--  identifies `X = 1` as the intermediate assertion.
-- 첫 단계로 `X = 1`을 중간 단언으로 명시한 `hoare_seq`의 적용을 적어 두었다.

theorem hoare_asgn_example4 :
    {{ True }}
      X := 1;
      Y := 2
    {{ X = 1 ∧ Y = 2 }} := by
  apply hoare_seq (Q := {{ X = 1 }})
  · -- right part of seq
-- 순차 실행의 오른쪽 명령
    sorry
  · -- left part of seq
-- 순차 실행의 왼쪽 명령
    sorry

--  ### Exercise (3 stars): swap_exercise (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): swap_exercise (수동 채점) ⭐⭐⭐

--  Write an Imp program `c` that swaps the values of `X` and `Y` and show
--  that it satisfies the following specification:
-- `X`와 `Y`의 값을 맞바꾸는 Imp 프로그램 `c`를 작성하고 다음 명세를 만족함을 보여라.
--
--      {{X ≤ Y}} c {{Y ≤ X}}
--
--  Your proof should not need to use `rw [validHoareTriple_def]`.
-- 증명에 `rw [validHoareTriple_def]`를 사용할 필요는 없다.
--
--  Hints:
--  - Remember that Imp commands need to be enclosed in `imp { … }`
--    brackets.
-- - Imp 명령은 `imp { … }` 괄호로 감싸야 한다.
--  - Remember that the assignment rule works best when it's applied "back
--    to front," from the postcondition to the precondition. So your proof
--    will want to start at the end and work back to the beginning of your
--    program.
-- - 대입 규칙은 사후조건에서 사전조건으로 ‘거슬러’ 적용하기 좋다. 프로그램 끝에서 증명을 시작해
-- 앞쪽으로 진행해 보자.
--  - Remember that `apply` is your friend.
-- - `apply`를 활용하자.

def swapProgram : Com := sorry

theorem swap_exercise :
    {{X ≤ Y}}
      swapProgram
    {{Y ≤ X}} := by
  sorry

--  ### Exercise (4 stars): invalid_triple (Advanced) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): invalid_triple (심화) ⭐⭐⭐⭐

--  Show that
-- 다음 삼중항이
--
--      {{ a = n }} X := 3; Y := a {{ Y = n }}
--
--  is not a valid Hoare triple for some choices of `a` and `n`.
-- `a`와 `n`의 선택에 따라 이 호어 삼중항이 타당하지 않을 수 있음을 보여라.
--
--  Conceptual hint: Invent a particular `a` and `n` for which the triple
--  is invalid, then use those to complete the proof.
-- 아이디어 힌트: 삼중항을 타당하지 않게 만드는 `a`와 `n`을 하나씩 고르고, 그 값으로 증명을
-- 완성하자.
--
--  Technical hint: Hypothesis `h` below begins `∀ a n, ...`. You'll want
--  to instantiate that with the particular `a` and `n` you've invented.
--  You can do that with `have` and `apply`, but you may remember (from the
--  *Tactics* chapter of *Logical Foundations*) that Lean offers an even
--  easier tactic: `specialize`. If you write
-- 전술 힌트: 아래 가설 `h`는 `∀ a n, ...`으로 시작한다. 이 가설에 방금 고른 `a`와 `n`을 대입해야
-- 한다. `have`와 `apply`로 해도 되지만, *Logical Foundations*의 *Tactics* 장에서 배운 `specialize`를
-- 쓰면 더 간단하다. 다음과 같이 쓰면
--
--      specialize h your_a your_n
--
--  the hypothesis will be instantiated on `your_a` and `your_n`.
-- 가설에 `your_a`와 `your_n`이 대입된다.
--
--  Having chosen your `a` and `n`, proceed as follows:
-- `a`와 `n`을 골랐다면 다음 순서로 진행하자.
--  - Use the (assumed) validity of the given hoare triple to derive a
--    state `st'` in which `Y` has some value `y1`
-- - 주어진 호어 삼중항이 타당하다는 가정으로부터 `Y`가 어떤 값 `y1`을 갖는 상태 `st'`를 도출한다.
--  - Use the evaluation rules (`EvalR.seq` and `EvalR.asgn`) to show that
--    `Y` has a *different* value `y2` in the same final state `st'`
-- - 평가 규칙 `EvalR.seq`와 `EvalR.asgn`으로 같은 최종 상태 `st'`에서 `Y`의 값이 `y1`과 *다른*
-- `y2`라는 사실을 보인다.
--  - Since `y1` and `y2` are both equal to `st'[Y]`, they are equal to
--    each other. But we chose them to be different, so this is a
--    contradiction, which finishes the proof.
-- - `y1`과 `y2`는 모두 `st'[Y]`와 같으므로 서로 같아야 한다. 그런데 두 값을 다르게 골랐으므로
-- 모순이다. 이로써 증명이 끝난다.

theorem invalid_triple : ¬ ∀ (a : Aexp) (n : Nat),
    {{ a = n }}
      X := 3; Y := a
    {{ Y = n }} := by
  intro h
  simp only [validHoareTriple_def] at h
  sorry


-- (** ** Conditionals *)
-- ** 조건문
--
-- (** What sort of rule do we want for reasoning about conditional
--     commands?
-- 조건문을 추론하려면 어떤 규칙이 필요할까?
--
--     Certainly, if the same assertion [Q] holds after executing
--     either of the branches, then it holds after the whole conditional.
--     So we might be tempted to write:
-- 어느 분기를 실행하더라도 같은 단언 [Q]가 성립한다면 조건문 전체를 실행한 뒤에도 [Q]가 성립한다.
-- 그러니 다음과 같은 규칙을 떠올릴 수 있다.
--
--               {{P}} c1 {{Q}}
--               {{P}} c2 {{Q}}
--       ---------------------------------
--       {{P}} if b then c1 else c2 {{Q}}
-- *)
--
-- (** However, this is rather weak. For example, using this rule,
--    we cannot show
-- 하지만 이 규칙은 다소 약하다. 예를 들어 다음 삼중항은 이 규칙으로 증명할 수 없다.
--
--      {{ True }}
--        if X = 0
--          then Y := 2
--          else Y := X + 1
--        end
--      {{ X <= Y }}
--
--    since the rule doesn't tell us enough about the state in which the
--    assignments take place in the "then" and "else" branches. *)
-- ‘then’ 분기와 ‘else’ 분기에서 각각 어떤 상태로 대입을 실행하는지에 관한 정보가 부족하기
-- 때문이다.
--
-- (** Fortunately, we can say something more precise.  In the
--     "then" branch, we know that the boolean expression [b] evaluates to
--     [true], and in the "else" branch, we know it evaluates to [false].
--     Making this information available in the premises of the rule gives
--     us more information to work with when reasoning about the behavior
--     of [c1] and [c2] (i.e., the reasons why they establish the
--     postcondition [Q]).
-- 더 정확한 규칙을 만들 수 있다. ‘then’ 분기에서는 불 식 [b]가 [true]로 평가됐고, ‘else’
-- 분기에서는 [false]로 평가됐다. 규칙의 전제에 이 정보를 포함하면 [c1]과 [c2]의 동작을 추론할 때,
-- 즉 각 명령이 어떻게 사후조건 [Q]를 만족시키는지 밝힐 때 활용할 수 있다.
--
--               {{P /\   b}} c1 {{Q}}
--               {{P /\ ~ b}} c2 {{Q}}
--       ------------------------------------  (hoare_if)
--       {{P}} if b then c1 else c2 end {{Q}}
-- *)
--
-- (** To interpret this rule formally, we need to do a little work.
--     Strictly speaking, the assertion we've written, [P /\ b], is the
--     conjunction of an assertion and a boolean expression -- i.e., it
--     doesn't typecheck.  To fix this, we need a way of formally
--     "lifting" any bexp [b] to an assertion.  We'll write [bassertion b] for
--     the assertion "the boolean expression [b] evaluates to [true] (in
--     the given state)." *)
-- 이 규칙을 형식적으로 해석하려면 한 단계가 더 필요하다. 엄밀히 말해 [P /\ b]는 단언과 불 식을
-- 논리곱으로 묶은 꼴이라 타입 검사를 통과하지 못한다. 그러므로 임의의 불 식 [b]를 단언으로
-- ‘올리는’ 방법을 정하자. [bassertion b]는 ‘주어진 상태에서 불 식 [b]가 [true]로 평가된다’는
-- 단언이다.
--
-- Definition bassertion b : Assertion :=
--   fun st => (beval st b = true).
--
-- Coercion bassertion : bexp >-> Assertion.
--
-- Arguments bassertion /.
--
-- (** A useful fact about [bassertion]: *)
-- [bassertion]에 관해 다음 성질이 유용하다.
--
-- Lemma bexp_eval_false : forall b st,
--   beval st b = false -> ~ ((bassertion b) st).
-- Proof. congruence. Qed.
--
-- Hint Resolve bexp_eval_false : core.
--
-- (** We mentioned the [congruence] tactic in passing in
--     [Auto] when building the [find_rwd] tactic.  Like
--     [find_rwd], [congruence] is able to automatically find that both
--     [beval st b = false] and [beval st b = true] are being assumed,
--     notice the contradiction, and [discriminate] to complete the
--     proof. *)
-- [Auto]에서 [find_rwd] 전술을 만들 때 [congruence]를 잠깐 언급했다. [find_rwd]와 마찬가지로
-- [congruence]도 [beval st b = false]와 [beval st b = true]가 동시에 가정되었음을 자동으로
-- 찾아낸다. 둘이 모순임을 알아내고 [discriminate]로 증명을 끝낼 수 있다.
--
-- (** Now we can formalize the Hoare proof rule for conditionals
--     and prove it correct. *)
-- 이제 조건문의 호어 증명 규칙을 형식화하고 그 규칙이 옳음을 증명할 수 있다.
--
-- Theorem hoare_if : forall P Q (b:bexp) c1 c2,
--   {{ P /\ b }} c1 {{Q}} ->
--   {{ P /\ ~ b}} c2 {{Q}} ->
--   {{P}} if b then c1 else c2 end {{Q}}.
-- (** That is (unwrapping the notations):
-- 표기를 풀어 쓰면 다음과 같다.
--
--       Theorem hoare_if : forall P Q b c1 c2,
--         {{fun st => P st /\ bassertion b st}} c1 {{Q}} ->
--         {{fun st => P st /\ ~ (bassertion b st)}} c2 {{Q}} ->
--         {{P}} if b then c1 else c2 end {{Q}}.
-- *)
-- Proof.
--   intros P Q b c1 c2 HTrue HFalse st st' HE HP.
--   inversion HE; subst; eauto.
-- Qed.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Example *)
-- *** 예제
--
-- (** Here is a formal proof that the program we used to motivate
--     the rule satisfies the specification we wanted. *)
-- 이 규칙을 도입할 때 예로 든 프로그램이 원하는 명세를 만족한다는 사실을 형식적으로 증명해 보자.
--
-- Example if_example :
--   {{True}}
--     if (X = 0)
--       then Y := 2
--       else Y := X + 1
--     end
--   {{X <= Y}}.
-- Proof.
--   apply hoare_if.
--   - (* Then *)
-- then 분기
--     eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto. (* no progress *)
-- 진전 없음
--       unfold "->>", assertion_sub, t_update, bassertion.
--       simpl. intros st [_ H]. apply eqb_eq in H.
--       rewrite H. lia.
--   - (* Else *)
-- else 분기
--     eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto.
-- Qed.
--
-- (** As we did earlier, it would be nice to eliminate all the low-level
--     proof script that isn't about the Hoare rules.  Unfortunately, the
--     [assertion_auto] tactic we wrote wasn't quite up to the job.  Looking
--     at the proof of [if_example], we can see why.  We had to unfold a
--     definition ([bassertion]) and use a theorem ([eqb_eq]) that we didn't
--     need in earlier proofs.  So, let's add those into our tactic, and
--     clean it up a little in the process. *)
-- 앞에서처럼 호어 규칙 자체와 관련 없는 세부 증명은 자동화하고 싶다. 하지만 앞서 작성한
-- [assertion_auto]만으로는 충분하지 않다. [if_example]의 증명을 보면 이유를 알 수 있다. 이전에는
-- 필요 없었던 정의 [bassertion]을 펼치고 정리 [eqb_eq]를 써야 했다. 이 두 가지를 전술에 추가하면서
-- 전술 자체도 조금 정리해 보자.
--
-- Ltac assertion_auto' :=
--   unfold "->>", assertion_sub, t_update, bassertion;
--   intros; simpl in *;
--   try rewrite -> eqb_eq in *; (* for equalities *)
-- 등식 처리
--   auto; try lia.
--
-- (** Now the proof is quite streamlined. *)
-- 이제 증명이 상당히 간결해졌다.
--
-- Example if_example'' :
--   {{True}}
--     if X = 0
--       then Y := 2
--       else Y := X + 1
--     end
--   {{X <= Y}}.
-- Proof.
--   apply hoare_if.
--   - eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto'.
--   - eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto'.
-- Qed.
--
-- (** We can even shorten it a little bit more. *)
-- 여기서 한 번 더 줄일 수도 있다.
--
-- Example if_example''' :
--   {{True}}
--     if X = 0
--       then Y := 2
--       else Y := X + 1
--     end
--   {{X <= Y}}.
-- Proof.
--   apply hoare_if; eapply hoare_consequence_pre;
--     try apply hoare_asgn; try assertion_auto'.
-- Qed.
--
-- (** For later proofs, it will help to extend [assertion_auto'] to handle
--     inequalities, too. *)
-- 뒤의 증명을 위해 [assertion_auto']가 부등식도 처리할 수 있게 확장하자.
--
-- Ltac assertion_auto'' :=
--   unfold "->>", assertion_sub, t_update, bassertion;
--   intros; simpl in *;
--   try rewrite -> eqb_eq in *;
--   try rewrite -> leb_le in *;  (* for inequalities *)
-- 부등식 처리
--   auto; try lia.
--
-- (** **** Exercise: 2 stars, standard (if_minus_plus)
-- **** 연습문제: 별 2개, 표준 (if_minus_plus)
--
--     Prove the theorem below using [hoare_if].  Do not use [unfold
--     valid_hoare_triple].  The [assertion_auto''] tactic we just
--     defined may be useful. *)
-- [hoare_if]로 다음 정리를 증명하라. [unfold valid_hoare_triple]은 사용하지 않는다. 방금 정의한
-- [assertion_auto'']가 도움이 될 수 있다.
--
-- Theorem if_minus_plus :
--   {{True}}
--     if (X <= Y)
--       then Z := Y - X
--       else Y := X + Z
--     end
--   {{Y = X + Z}}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Exercise: One-sided conditionals *)
-- *** 연습문제: else 없는 조건문
--
-- (** In this exercise we consider extending Imp with "one-sided
--     conditionals" of the form [if1 b then c end]. Here [b] is a boolean
--     expression, and [c] is a command. If [b] evaluates to [true], then
--     command [c] is evaluated. If [b] evaluates to [false], then [if1 b
--     then c end] does nothing.
-- 이 연습문제에서는 Imp에 [if1 b then c end] 형태의 ‘else 없는 조건문’을 추가한다. [b]는 불 식이고
-- [c]는 명령이다. [b]가 [true]로 평가되면 [c]를 실행하고, [false]로 평가되면 [if1 b then c end]는
-- 아무 일도 하지 않는다.
--
--     We recommend that you complete this exercise before attempting the
--     ones that follow, as it should help solidify your understanding of
--     the material. *)
-- 지금까지의 내용을 확실히 익힐 수 있도록 뒤의 연습문제로 넘어가기 전에 이 문제를 먼저 풀어 보길
-- 권한다.
--
-- (** The first step is to extend the syntax of commands and introduce
--     the usual notations.  (We've done this for you, in a separate
--     module to prevent polluting the global name space.) *)
-- 첫 단계는 명령의 구문을 확장하고 익숙한 표기법을 도입하는 것이다. (전역 이름 공간에 영향을 주지
-- 않도록 별도 모듈에 이 부분을 작성해 두었다.)
--
-- Module If1.
--
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CIf1 : bexp -> com -> com.
--
-- Notation "'if1' x 'then' y 'end'" :=
--          (CIf1 x y)
--              (in custom com at level 0, x custom com at level 99).
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- (** **** Exercise: 2 stars, standard, especially useful (if1_ceval) *)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (if1_ceval)
--
-- (** Add two new evaluation rules to relation [ceval], below, for
--     [if1]. Let the rules for [if] guide you. *)
-- 아래 [ceval] 관계에 [if1]을 위한 평가 규칙 두 개를 추가하라. [if]의 규칙을 참고하면 된다.
--
-- Reserved Notation
--          "st0 '=[' c ']=>' st1 '/' s"
--          (at level 40, c custom com at level 99,
--           st0 constr, st1 constr at next level,
--           format "'[hv' st0  =[ '/  ' '[' c ']' '/' ]=>  st1 / s ']'").
--
-- Inductive ceval : com -> state -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a1 n x,
--       aeval st a1 = n ->
--       st =[ x := a1 ]=> (x !-> n ; st)
--   | E_Seq : forall c1 c2 st st' st'',
--       st  =[ c1 ]=> st'  ->
--       st' =[ c2 ]=> st'' ->
--       st  =[ c1 ; c2 ]=> st''
--   | E_IfTrue : forall st st' b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_IfFalse : forall st st' b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> st
--   | E_WhileTrue : forall st st' st'' b c,
--       beval st b = true ->
--       st  =[ c ]=> st' ->
--       st' =[ while b do c end ]=> st'' ->
--       st  =[ while b do c end ]=> st''
-- (* FILL IN HERE *)
--
-- where "st '=[' c ']=>' st'" := (ceval c st st').
--
-- Hint Constructors ceval : core.
--
-- (** The following unit tests should be provable simply by [eauto] if
--     you have defined the rules for [if1] correctly. *)
-- [if1]의 규칙을 올바르게 정의했다면 다음 단위 테스트들은 [eauto]만으로 증명할 수 있다.
--
-- Example if1true_test :
--   empty_st =[ if1 X = 0 then X := 1 end ]=> (X !-> 1).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- Example if1false_test :
--   (X !-> 2) =[ if1 X = 0 then X := 1 end ]=> (X !-> 2).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (** Now we have to repeat the definition and notation of Hoare triples,
--     so that they will use the updated [com] type. *)
-- 이제 갱신한 [com] 타입을 쓰도록 호어 삼중항의 정의와 표기도 다시 적어야 한다.
--
-- Definition valid_hoare_triple
--            (P : Assertion) (c : com) (Q : Assertion) : Prop :=
--   forall st st',
--        st =[ c ]=> st' ->
--        P st  ->
--        Q st'.
--
-- Hint Unfold valid_hoare_triple : core.
--
-- Notation "{{ P }} c {{ Q }}" :=
--   (valid_hoare_triple P c Q)
--     (at level 2, P custom assn at level 99, c custom com at level 99, Q custom assn at level 99)
--     : hoare_spec_scope.
--
-- (** **** Exercise: 2 stars, standard (hoare_if1) *)
-- **** 연습문제: 별 2개, 표준 (hoare_if1)
--
-- (** Invent a Hoare logic proof rule for [if1].  State and prove a
--     theorem named [hoare_if1] that shows the validity of your rule.
--     Use [hoare_if] as a guide. Try to invent a rule that is
--     _complete_, meaning it can be used to prove the correctness of as
--     many one-sided conditionals as possible.  Also try to keep your
--     rule _compositional_, meaning that any Imp command that appears
--     in a premise should syntactically be a part of the command
--     in the conclusion.
-- [if1]의 호어 논리 증명 규칙을 설계하고, 그 규칙이 타당함을 보이는 정리를 [hoare_if1]이라는
-- 이름으로 서술하고 증명하라. [hoare_if]를 참고하자. 가능한 한 많은 else 없는 조건문의 정확성을
-- 증명할 수 있도록 _완전한_ 규칙을 만드는 것이 목표다. 아울러 규칙이 _조합적_이어야 한다. 즉,
-- 전제에 등장하는 모든 Imp 명령은 결론에 등장하는 명령의 구문상 일부여야 한다.
--
--     Hint: if you encounter difficulty getting Rocq to parse part of
--     your rule as an assertion, try manually indicating that it should
--     be in the assertion scope.  For example, if you want [e] to be
--     parsed as an assertion, write it as [(e)%assertion]. *)
-- 힌트: Rocq이 규칙의 일부를 단언으로 해석하지 못한다면 단언의 표기 범위를 명시해 보자. 예를 들어
-- [e]를 단언으로 해석하게 하려면 [(e)%assertion]이라고 쓴다.
--
-- (* FILL IN HERE *)
--
-- (** For example ([hoare_if1_good]) your rule should be strong
--     enough to show the following Hoare triple is valid:
-- 예를 들어 [hoare_if1_good]에서처럼 다음 호어 삼중항의 타당성을 보일 수 있을 만큼 강한 규칙이어야
-- 한다.
--
--   {{ X + Y = Z }}
--     if1 Y <> 0 then
--       X := X + Y
--     end
--   {{ X = Z }}
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_hoare_if1 : option (nat*string) := None.
-- (** [] *)
--
-- (** Before the next exercise, we need to restate the Hoare rules of
--     consequence (for preconditions) and assignment for the new [com]
--     type. *)
-- 다음 연습문제에 앞서 새 [com] 타입에 맞게 사전조건에 대한 귀결 규칙과 대입 규칙을 다시 서술해야
-- 한다.
--
-- Theorem hoare_consequence_pre : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   eauto.
-- Qed.
--
-- Theorem hoare_asgn : forall Q X a,
--   {{Q [X |-> a]}} (X := a) {{Q}}.
-- Proof.
--   intros Q X a st st' Heval HQ.
--   inversion Heval; subst.
--   auto.
-- Qed.
--
-- (** **** Exercise: 2 stars, standard (hoare_if1_good) *)
-- **** 연습문제: 별 2개, 표준 (hoare_if1_good)
--
-- (** Use your [if1] rule to prove the following (valid) Hoare triple.
-- 직접 만든 [if1] 규칙으로 다음 호어 삼중항이 타당하다는 사실을 증명하라.
--
--     Hint: [assertion_auto''] will once again get you most but not all
--     the way to a completely automated proof.  You can finish manually,
--     or tweak the tactic further.
-- 힌트: 이번에도 [assertion_auto'']가 증명의 대부분을 자동화하지만 마지막까지 끝내 주지는 않는다.
-- 나머지는 직접 증명하거나 전술을 더 다듬어 보자.
--
--     Hint: If you see a message like [Unable to unify "Imp.ceval
--     Imp.CSkip st st'" with...], it probably means you are using a
--     definition or theorem [e.g., hoare_skip] from above this exercise
--     without re-proving it for the new version of Imp with if1. *)
-- 힌트: [Unable to unify "Imp.ceval Imp.CSkip st st'" with...] 같은 메시지가 나온다면, 이 연습문제
-- 앞에서 사용한 정의나 정리[e.g., hoare_skip]를 [if1]이 추가된 새 Imp에 맞게 다시 증명하지 않고
-- 사용했을 가능성이 크다.
--
-- Lemma hoare_if1_good :
--   {{ X + Y = Z }}
--     if1 Y <> 0 then
--       X := X + Y
--     end
--   {{ X = Z }}.
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- End If1.
--
-- (* ================================================================= *)

--  ### Conditionals
-- ### 조건문

--  What sort of rule do we want for reasoning about conditional commands?
-- 조건문을 추론하려면 어떤 규칙이 필요할까?
--
--  Certainly, if the same assertion `Q` holds after executing either of
--  the branches, then it holds after the whole conditional. So we might be
--  tempted to write:
-- 어느 분기를 실행하더라도 같은 단언 `Q`가 성립한다면 조건문 전체를 실행한 뒤에도 `Q`가 성립한다.
-- 그러니 다음과 같은 규칙을 떠올릴 수 있다.
--
--              {{P}} c₁ {{Q}}
--              {{P}} c₂ {{Q}}
--      --------------------------------
--      {{P}} if b then c₁ else c₂ {{Q}}
--
--  However, this is rather weak. For example, using this rule, we cannot
--  show
-- 하지만 이 규칙은 다소 약하다. 예를 들어 다음 삼중항은 이 규칙으로 증명할 수 없다.
--
--      {{ True }}
--        if X = 0
--          then Y := 2
--          else Y := X + 1
--        end
--      {{ X ≤ Y }}
--
--  since the rule doesn't tell us enough about the state in which the
--  assignments take place in the "then" and "else" branches.
-- ‘then’ 분기와 ‘else’ 분기에서 각각 어떤 상태로 대입을 실행하는지에 관한 정보가 부족하기
-- 때문이다.
--
--  Fortunately, we can say something more precise. In the "then" branch,
--  we know that the boolean expression `b` evaluates to `true`, and in the
--  "else" branch, we know it evaluates to `false`. Making this information
--  available in the premises of the rule gives us more information to work
--  with when reasoning about the behavior of `c₁` and `c₂` (i.e., the
--  reasons why they establish the postcondition `Q`).
-- 더 정확한 규칙을 만들 수 있다. ‘then’ 분기에서는 불 식 `b`가 `true`로 평가됐고, ‘else’
-- 분기에서는 `false`로 평가됐다. 규칙의 전제에 이 정보를 포함하면 `c₁`과 `c₂`의 동작을 추론할 때,
-- 즉 각 명령이 어떻게 사후조건 `Q`를 만족시키는지 밝힐 때 활용할 수 있다.
--
--              {{P ∧   b}} c₁ {{Q}}
--              {{P ∧ ¬ b}} c₂ {{Q}}
--      ------------------------------------  (hoare_if)
--      {{P}} if b then c₁ else c₂ end {{Q}}
--
--  To interpret this rule formally, we need to do a little work. Strictly
--  speaking, the assertion we've written, `P ∧ b`, is the conjunction of
--  an assertion and a boolean expression — i.e., it doesn't typecheck. To
--  fix this, we need a way of formally "lifting" any `Bexp` `b` to an
--  assertion. Inside the `{{ }}` brackets, a boolean expression `b` stands
--  for the assertion "the boolean expression `b` evaluates to `true` (in
--  the given state)," that is, `fun st => b.eval st = true`.
-- 이 규칙을 형식적으로 해석하려면 한 단계가 더 필요하다. 엄밀히 말해 `P ∧ b`는 단언과 불 식을
-- 논리곱으로 묶은 꼴이라 타입 검사를 통과하지 못한다. 따라서 `Bexp` 타입의 임의의 `b`를 단언으로
-- ‘올리는’ 방법이 필요하다. `{{ }}` 안에서 불 식 `b`는 ‘주어진 상태에서 `b`가 `true`로 평가된다’는
-- 단언, 곧 `fun st => b.eval st = true`를 뜻한다.
--
--  Now we can formalize the Hoare proof rule for conditionals and prove it
--  correct.
-- 이제 조건문의 호어 증명 규칙을 형식화하고 그 규칙이 옳음을 증명할 수 있다.

def bassertion (b : Bexp) (st : State) : Prop := b.eval st = true

theorem bexp_eval_false {b : Bexp} {st : State} (h : b.eval st = false) :
    ¬ bassertion b st := by
  simp [bassertion, h]

theorem hoare_if {P Q : Assertion} {b : Bexp} {c₁ c₂ : Com}
    (htrue : {{ P ∧ b }} c₁ {{ Q }})
    (hfalse : {{ P ∧ ¬ b }} c₂ {{ Q }}) :
    {{ P }} if (b) { c₁ } else { c₂ } {{ Q }} := by
  rw [validHoareTriple_def] at htrue hfalse ⊢
  intro st st' heval hpre
  inversion heval with
  | ifTrue hb hc =>
    exact htrue hc ⟨hpre, hb⟩
  | ifFalse hb hc =>
    rw [← Bool.not_eq_true] at hb
    exact hfalse hc ⟨hpre, hb⟩

--  #### Example
-- #### 예제

--  Here is a formal proof that the program we used to motivate the rule
--  satisfies the specification we wanted.
-- 이 규칙을 도입할 때 예로 든 프로그램이 원하는 명세를 만족한다는 사실을 형식적으로 증명해 보자.

theorem if_example :
    {{True}}
      if (X = 0) {
        Y := 2
      } else {
        Y := X + 1
      }
    {{X ≤ Y}} := by
  apply hoare_if
  · -- Then
-- then 분기
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto
  · -- Else
-- else 분기
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto

--  We can even shorten it a little bit more. Recall that wherever Lean
--  expects a term of some type, we may write `(by <tactics>)` in its
--  place: the tactics run immediately, and the proof they produce is
--  spliced in as that term. Here we use it to supply
--  `hoare_consequence_pre`'s second argument, the implication `P ↠ P'`,
--  directly at the call site, instead of `apply`-ing
--  `hoare_consequence_pre` and discharging that goal afterward with a
--  separate bullet.
-- 여기서 한 번 더 줄일 수 있다. Lean에서 어떤 타입의 항이 올 자리에는 `(by <tactics>)`를 쓸 수
-- 있다. 이때 전술이 즉시 실행되고 그 결과로 얻은 증명 항이 그 자리에 들어간다. 여기서는
-- `hoare_consequence_pre`의 두 번째 인수인 함의 `P ↠ P'`의 증명을 호출 위치에 바로 쓴다. 덕분에
-- `apply`로 `hoare_consequence_pre`를 적용한 뒤 별도 항목에서 목표를 증명하는 단계를 줄일 수 있다.

theorem if_example' :
    {{True}}
      if (X = 0) {
        Y := 2
      } else {
        Y := X + 1
      }
    {{X ≤ Y}} := by
  apply hoare_if <;>
    apply hoare_consequence_pre hoare_asgn (by assertion_auto)

theorem if_example'' :
    {{True}} if (X = 0) { Y := 2 } else { Y := X + 1 } {{X ≤ Y}} := by
  apply hoare_if
  · apply hoare_consequence_pre hoare_asgn
    assertion_auto
  · apply hoare_consequence_pre hoare_asgn
    assertion_auto

theorem if_example''' :
    {{True}} if (X = 0) { Y := 2 } else { Y := X + 1 } {{X ≤ Y}} := by
  apply hoare_if <;> apply hoare_consequence_pre hoare_asgn <;> assertion_auto

--  ### Exercise (2 stars): if_minus_plus ⭐⭐
-- ### 연습문제(별 2개): if_minus_plus ⭐⭐

--  Prove the theorem below using `hoare_if`. Do not unfold
--  `ValidHoareTriple` (i.e., do not use `validHoareTriple_def`). The
--  `assertion_auto` tactic defined above may be useful.
-- `hoare_if`를 사용해 아래 정리를 증명하라. `ValidHoareTriple`의 정의를 펼치지 않는다. 즉,
-- `validHoareTriple_def`를 사용하지 않는다. 앞서 정의한 `assertion_auto` 전술이 도움이 될 수 있다.

theorem if_minus_plus :
    {{True}}
      if (X ≤ Y) {
        Z := Y - X
      } else {
        Y := X + Z
      }
    {{Y = X + Z}} := by
  sorry

--  #### Exercise: One-sided conditionals
-- #### 연습문제: else 없는 조건문

--  In this exercise we consider extending Imp with "one-sided
--  conditionals" of the form `if1 (b) { c }`. Here `b` is a boolean
--  expression, and `c` is a command. If `b` evaluates to `true`, then
--  command `c` is evaluated. If `b` evaluates to `false`, then
--  `if1 (b) { c }` does nothing.
-- 이 연습문제에서는 Imp에 `if1 (b) { c }` 형태의 ‘else 없는 조건문’을 추가한다. `b`는 불 식이고
-- `c`는 명령이다. `b`가 `true`로 평가되면 `c`를 실행하고, `false`로 평가되면 `if1 (b) { c }`는
-- 아무 일도 하지 않는다.
--
--  We recommend that you complete this exercise before attempting the ones
--  that follow, as it should help solidify your understanding of the
--  material.
-- 지금까지의 내용을 확실히 익힐 수 있도록 뒤의 연습문제로 넘어가기 전에 이 문제를 먼저 풀어 보길
-- 권한다.
--
--  The first step is to extend the syntax of commands and introduce the
--  usual notations. (We've done this for you, in a separate namespace to
--  prevent polluting the global name space. The `scoped` notations below
--  are active only inside `namespace If1`.)
-- 첫 단계는 명령의 구문을 확장하고 익숙한 표기법을 도입하는 것이다. (전역 이름 공간에 영향을 주지
-- 않도록 별도 이름 공간에 이 부분을 작성해 두었다. 아래의 `scoped` 표기는 `namespace If1` 안에서만
-- 유효하다.)

namespace If1

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | if1 : Bexp → Com → Com

--  We also need to extend the `imp { }` notation to parse the new `if1`
--  command.
-- 새 명령 `if1`을 파싱하도록 `imp { }` 표기도 확장해야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
/-- One-sided conditional -/
-- else 없는 조건문
scoped syntax "if1 " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" :
  imp_com

namespace Com

open Lean Imp.Elab

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| $x:ident) => ``(($x : Com))
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
        ``(Com.asgn $x (aexp {$a}))
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| if1 ($b) {$c}) =>
        ``(Com.if1 (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return withSourceInfoOf s stx

end Com

open scoped Com

--  The delaborators are re-instantiated the same way: the Imp printer is
--  parameterized over the namespace of the command constructors, so the
--  extended printer is that printer at `If1.Com` plus one case for `if1`.
-- 역정교화기도 같은 방법으로 새 인스턴스를 만든다. Imp 출력기는 명령 생성자의 이름 공간을
-- 매개변수로 받으므로, `If1.Com`을 넘긴 출력기에 `if1`을 처리하는 경우 하나만 추가하면 된다.

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.if1]
private def Com.unexpandIf1 : Unexpander
  | `($_ $b $c) => `(imp { if1 ($(getBexp b)) { $(getImp c) } })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab
--  END DETAILS
-- 세부 설명 끝

--  ### Exercise (2 stars): if1_ceval ⭐⭐
-- ### 연습문제(별 2개): if1_ceval ⭐⭐

--  Add two new evaluation rules to relation `Com.EvalR`, below, for `if1`.
--  Let the rules for `if` guide you.
-- 아래 `Com.EvalR` 관계에 `if1`을 위한 평가 규칙 두 개를 추가하라. `if`의 규칙을 참고하면 된다.

inductive Com.EvalR : Com → State → State → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (x →ₜ n ; st)
  | seq {c₁ c₂ : Com} {st st' st'' : State}
      (h₁ : EvalR c₁ st st') (h₂ : EvalR c₂ st' st'') :
      EvalR (imp {c₁; c₂}) st st''
  | ifTrue {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
--  FILL IN HERE

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

--  The following unit tests should be provable simply by applying your new
--  rules (plus `rfl` for the boolean side conditions) if you have defined
--  them correctly.
-- 규칙을 올바르게 정의했다면 다음 단위 테스트들은 새 규칙을 적용하고 불 식에 관한 부가 조건을
-- `rfl`로 처리하는 것만으로 증명할 수 있다.

theorem if1true_test :
    ∅ =[ if1 (X = 0) { X := 1 } ]=> {X ↦ 1} := by
  sorry

theorem if1false_test :
    {X ↦ 2} =[ if1 (X = 0) { X := 1 } ]=> {X ↦ 2} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Now we have to repeat the definition of Hoare triples, so that it uses
--  the updated `Com` type. The `{{ P }} c {{ Q }}` notation itself is
--  generic: it only needs a new `HasTriple` instance.
-- 이제 갱신한 `Com` 타입을 쓰도록 호어 삼중항의 정의를 다시 적어야 한다. `{{ P }} c {{ Q }}` 표기
-- 자체는 여러 타입에 공통으로 쓸 수 있으므로 `HasTriple` 인스턴스만 하나 추가하면 된다.

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

--  ### Exercise (2 stars): hoare_if1 (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): hoare_if1 (수동 채점) ⭐⭐

--  Invent a Hoare logic proof rule for `if1`. State and prove a theorem
--  named `hoare_if1` that shows the validity of your rule. Use `hoare_if`
--  as a guide. Try to invent a rule that is *complete*, meaning it can be
--  used to prove the correctness of as many one-sided conditionals as
--  possible. Also try to keep your rule *compositional*, meaning that any
--  Imp command that appears in a premise should syntactically be a part of
--  the command in the conclusion.
-- `if1`의 호어 논리 증명 규칙을 설계하고 그 규칙이 타당함을 보이는 정리를 `hoare_if1`이라는
-- 이름으로 서술하고 증명하라. `hoare_if`를 참고하자. 가능한 한 많은 else 없는 조건문의 정확성을
-- 증명할 수 있도록 *완전한* 규칙을 만드는 것이 목표다. 아울러 규칙이 *조합적*이어야 한다. 즉,
-- 전제에 등장하는 모든 Imp 명령은 결론에 등장하는 명령의 구문상 일부여야 한다.
--
--  Hint: if you encounter difficulty getting Lean to parse part of your
--  rule as an assertion, try wrapping it in the `{{ … }}` brackets (and in
--  parentheses, when it is an argument of `↠`). For example, if you want
--  `P ∧ ¬ b` to be read as an assertion, write it as `({{ P ∧ ¬ b }})`.
-- 힌트: Lean이 규칙의 일부를 단언으로 해석하지 못한다면 그 부분을 `{{ … }}`로 감싸 보자. `↠`의
-- 인수라면 바깥에 소괄호도 붙인다. 예를 들어 `P ∧ ¬ b`를 단언으로 읽게 하려면 `({{ P ∧ ¬ b }})`라고
-- 쓴다.

--  FILL IN HERE

--  For example (`hoare_if1_good`) your rule should be strong enough to
--  show the following Hoare triple is valid:
-- 예를 들어 `hoare_if1_good`에서처럼 다음 호어 삼중항의 타당성을 보일 수 있을 만큼 강한 규칙이어야
-- 한다.
--
--      {{ X + Y = Z }}
--      if1 (Y ≠ 0) {
--        X := X + Y
--      }
--      {{ X = Z }}

--  (End of exercise)
-- (연습문제 끝)

--  Before the next exercise, we need to restate the Hoare rules of
--  consequence (for preconditions) and assignment for the new `Com` type.
-- 다음 연습문제에 앞서 새 `Com` 타입에 맞게 사전조건에 대한 귀결 규칙과 대입 규칙을 다시 서술해야
-- 한다.

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  exact hhoare heval (himp st hpre)

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{Q [x ↦ a]}} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st st' heval hQ
  rw [Assertion.subst_apply] at hQ
  inversion heval with
  | asgn n h =>
    subst h
    exact hQ

--  ### Exercise (2 stars): hoare_if1_good ⭐⭐
-- ### 연습문제(별 2개): hoare_if1_good ⭐⭐

--  Use your `if1` rule to prove the following (valid) Hoare triple.
-- 직접 만든 `if1` 규칙으로 다음 호어 삼중항이 타당하다는 사실을 증명하라.
--
--  Hint: `assertion_auto` will once again get you most but not all the way
--  to a completely automated proof. You can finish manually, or tweak the
--  tactic further.
-- 힌트: 이번에도 `assertion_auto`가 증명의 대부분을 자동화하지만 마지막까지 끝내 주지는 않는다.
-- 나머지는 직접 증명하거나 전술을 더 다듬어 보자.
--
--  Hint: If you see a message about failing to unify commands from the
--  top-level `Com` with commands from this namespace, it probably means
--  you are using a definition or theorem (e.g., `hoare_skip`) from above
--  this exercise without re-proving it for the new version of Imp with
--  `if1`.
-- 힌트: 최상위 `Com`의 명령과 현재 이름 공간의 명령을 단일화할 수 없다는 메시지가 나온다면, 이
-- 연습문제 앞에서 사용한 정의나 정리(예: `hoare_skip`)를 `if1`이 추가된 새 Imp에 맞게 다시
-- 증명하지 않고 사용했을 가능성이 크다.

theorem hoare_if1_good :
    {{ X + Y = Z }}
      if1 (Y ≠ 0) {
        X := X + Y
      }
    {{ X = Z }} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end If1


-- (** ** While Loops *)
-- ** while 반복문
--
-- (** The Hoare rule for [while] loops is based on the idea of a
--     _command invariant_ (or just _invariant_): an assertion whose
--     truth is guaranteed after executing a command, assuming it is true
--     before.
-- [while] 반복문의 호어 규칙은 _명령 불변식_(줄여서 _불변식_)에 기반한다. 불변식은 명령을 실행하기
-- 전에 참이었다면 실행한 뒤에도 참임이 보장되는 단언이다.
--
--     That is, an assertion [P] is a command invariant of [c] if
-- 즉, 단언 [P]가 [c]의 명령 불변식이라는 말은
--
--       {{P}} c {{P}}
--
--     holds.  Note that the command invariant might temporarily become
--     false in the middle of executing [c], but by the end of [c] it
--     must be restored. *)
-- 가 성립한다는 뜻이다. [c]가 실행되는 도중에는 잠시 불변식이 거짓이 되어도 되지만 [c]가 끝날
-- 때에는 다시 참이어야 한다.
--
-- (**  As a first attempt at a [while] rule, we could try:
-- [while] 규칙을 처음 만들어 본다면 다음처럼 쓸 수 있다.
--
--              {{P}} c {{P}}
--       ---------------------------
--       {{P} while b do c end {{P}}
--
--     This rule is valid: if [P] is a command invariant of [c], as the
--     premise requires, then, no matter how many times the loop body
--     executes, [P] is going to be true when the loop finally finishes.
-- 이 규칙은 타당하다. 전제에서 요구하듯 [P]가 [c]의 명령 불변식이면 반복문 본문이 몇 번 실행되든
-- 반복문이 종료하는 시점에 [P]가 참이기 때문이다.
--
--     But the rule also omits two crucial pieces of information.  First,
--     the loop terminates when [b] becomes false.  So we can strengthen
--     the postcondition in the conclusion:
-- 하지만 이 규칙에는 중요한 정보 두 가지가 빠져 있다. 첫째, 반복문은 [b]가 거짓이 되면 종료한다.
-- 따라서 결론의 사후조건을 강화할 수 있다.
--
--               {{P}} c {{P}}
--       ---------------------------------
--       {{P} while b do c end {{P /\ ~b}}
--
--     Second, the loop body will be executed only if [b] is true.  So we
--     can also strengthen the precondition in the premise:
-- 둘째, 반복문 본문은 [b]가 참일 때만 실행한다. 그러므로 전제의 사전조건도 강화할 수 있다.
--
--             {{P /\ b}} c {{P}}
--       --------------------------------- (hoare_while)
--       {{P} while b do c end {{P /\ ~b}}
-- *)
--
-- (** That is the Hoare [while] rule.  Note how it combines
--     aspects of [skip] and conditionals:
-- 이것이 호어 논리의 [while] 규칙이다. 이 규칙에는 [skip]과 조건문의 특징이 함께 나타난다.
--
--     - If the loop body executes zero times, the rule is like [skip] in
--       that the precondition survives to become (part of) the
--       postcondition.
-- - 본문을 한 번도 실행하지 않으면 [skip]과 마찬가지로 사전조건이 사후조건의 일부로 그대로 남는다.
--
--     - Like a conditional, we can assume guard [b] holds on entry to
--       the subcommand. *)
-- - 조건문처럼 하위 명령을 시작할 때 가드 [b]가 성립한다고 가정할 수 있다.
--
-- Theorem hoare_while : forall P (b:bexp) c,
--   {{P /\ b}} c {{P}} ->
--   {{P}} while b do c end {{P /\ ~ b}}.
-- Proof.
--   intros P b c Hhoare st st' Heval HP.
--   (* We proceed by induction on [Heval], because, in the "keep
--      looping" case, its hypotheses talk about the whole loop instead
--      of just [c]. The [remember] is used to keep the original command
--      in the hypotheses; otherwise, it would be lost in the
--      [induction]. By using [inversion] we clear away all the cases
--      except those involving [while]. *)
-- 여기서는 [Heval]에 대한 귀납법을 사용한다. 그래야 ‘반복을 계속하는’ 경우의 귀납 가설이 [c]뿐만
-- 아니라 반복문 전체를 다루기 때문이다. [remember]는 [induction] 과정에서 사라질 원래 명령을
-- 가설에 남겨 둔다. 그런 다음 [inversion]을 사용해 [while]과 관련 없는 경우를 모두 제거한다.
--   remember <{while b do c end}> as original_command eqn:Horig.
--   induction Heval;
--     try (inversion Horig; subst; clear Horig);
--     eauto.
-- Qed.
--
-- (** We call [P] a _loop invariant_ of [while b do c end] if
-- [P]를 [while b do c end]의 _루프 불변식_이라 부르는 조건은 다음과 같다.
--
--       {{P /\ b}} c {{P}}
--
--     is a valid Hoare triple.
-- 이 삼중항이 타당해야 한다.
--
--     This means that [P] will be true at the end of the loop body
--     whenever the loop body executes. If [P] contradicts [b], this
--     holds trivially since the precondition is false.
-- 이는 본문 실행을 시작할 때 [P]가 참이면 본문이 끝날 때도 [P]가 참이라는 뜻이다. [P]와 [b]가 서로
-- 모순이면 사전조건이 거짓이므로 이 삼중항은 자명하게 성립한다.
--
--     For instance, [X = 0] is a loop invariant of
-- 예를 들어 [X = 0]은 다음 반복문의 루프 불변식이다.
--
--       while X = 2 do X := 1 end
--
--     since the program will never enter the loop. *)
-- [X = 0]이면 프로그램이 본문에 들어갈 일이 없기 때문이다.
--
-- (** The program
-- 다음 프로그램에는
--
--     while Y > 10 do Y := Y - 1; Z := Z + 1 end
--
--     admits an interesting loop invariant:
-- 흥미로운 루프 불변식이 있다.
--
--     X = Y + Z
--
--     Note that this doesn't contradict the loop guard but neither
--     is it a command invariant of
-- 이 불변식은 반복 가드와 모순되지 않지만 다음 명령의 명령 불변식은 아니다.
--
--     Y := Y - 1; Z := Z + 1
--
--     since, if X = 5,
--     Y = 0 and Z = 5, running the command will set Y + Z to 6. The
--     loop guard [Y > 10] guarantees that this will not be the case.
--     We will see many such loop invariants in the following chapter.
-- X = 5, Y = 0, Z = 5일 때 명령을 실행하면 Y + Z가 6이 되기 때문이다. 반복 가드 [Y > 10]은 이런
-- 상황에서 본문을 실행하지 않도록 보장한다. 다음 장에서 이와 같은 루프 불변식을 더 만나게 된다.
-- *)
--
-- Example while_example :
--   {{X <= 3}}
--     while (X <= 2) do
--       X := X + 1
--     end
--   {{X = 3}}.
--  Proof.
--   eapply hoare_consequence_post.
--   - apply hoare_while.
--     eapply hoare_consequence_pre.
--     + apply hoare_asgn.
--     + assertion_auto''.
--   - assertion_auto''.
-- Qed.
--
-- (** If the loop never terminates, any postcondition will work. *)
-- 반복문이 영원히 종료하지 않으면 어떤 사후조건을 써도 된다.
--
-- Theorem always_loop_hoare : forall Q,
--   {{True}} while true do skip end {{Q}}.
-- Proof.
--   intros Q.
--   eapply hoare_consequence_post.
--   - apply hoare_while. apply hoare_post_true. auto.
--   - simpl. intros st [Hinv Hguard]. congruence.
-- Qed.
--
-- (** Of course, this result is not surprising if we remember that
--     the definition of [valid_hoare_triple] asserts that the postcondition
--     must hold _only_ when the command terminates.  If the command
--     doesn't terminate, we can prove anything we like about the
--     post-condition.
-- [valid_hoare_triple]의 정의를 떠올리면 놀라운 결과는 아니다. 사후조건이 성립해야 하는 것은
-- 명령이 종료할 _때뿐_이다. 명령이 종료하지 않는다면 사후조건에 관해 무엇이든 증명할 수 있다.
--
--     Hoare rules that specify what happens _if_ commands terminate,
--     without proving that they do, are said to describe a logic of
--     _partial_ correctness.  It is also possible to give Hoare rules
--     for _total_ correctness, which additionally specifies that
--     commands must terminate. Total correctness is out of the scope of
--     this textbook. *)
-- 명령이 종료함을 증명하지 않고 _종료한다면_ 어떤 결과를 얻는지만 명시하는 호어 규칙은 _부분
-- 정확성_ 논리를 이룬다. 여기에 명령이 반드시 종료한다는 조건까지 더한 _전체 정확성_의 호어 규칙도
-- 만들 수 있다. 전체 정확성은 이 책의 범위를 벗어난다.
--
-- (* ----------------------------------------------------------------- *)
-- (** *** Exercise: [REPEAT] *)
-- *** 연습문제: [REPEAT]
--
-- (** **** Exercise: 4 stars, advanced, optional (hoare_repeat)
-- **** 연습문제: 별 4개, 심화, 선택 (hoare_repeat)
--
--     In this exercise, we'll add a new command to our language of
--     commands: [REPEAT] c [until] b [end]. You will write the
--     evaluation rule for [REPEAT] and add a new Hoare rule to the
--     language for programs involving it.  (You may recall that the
--     evaluation rule is given in an example in the [Auto] chapter.
--     Try to figure it out yourself here rather than peeking.) *)
-- 이 연습문제에서는 [REPEAT] c [until] b [end]라는 새 명령을 언어에 추가한다. [REPEAT]의 평가
-- 규칙을 작성하고, 이 명령이 들어 있는 프로그램에 사용할 호어 규칙을 추가하라. ([Auto] 장의 예제에
-- 평가 규칙이 나왔지만, 그 예제를 다시 보기 전에 직접 생각해 보자.)
--
-- Module RepeatExercise.
--
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CRepeat : com -> bexp -> com.
--
-- (** [REPEAT] behaves like [while], except that the loop guard is
--     checked _after_ each execution of the body, with the loop
--     repeating as long as the guard stays _false_.  Because of this,
--     the body will always execute at least once. *)
-- [REPEAT]는 [while]과 비슷하지만 본문을 실행한 _뒤에_ 가드를 검사하고, 가드가 _거짓_인 동안
-- 반복한다. 따라서 본문을 언제나 적어도 한 번은 실행한다.
--
-- Notation "'repeat' e1 'until' b2 'end'" :=
--           (CRepeat e1 b2)
--               (in custom com at level 0,
--                e1 custom com at level 99, b2 custom com at level 99).
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- (** Add new rules for [REPEAT] to [ceval] below.  You can use the rules
--     for [while] as a guide, but remember that the body of a [REPEAT]
--     should always execute at least once, and that the loop ends when
--     the guard becomes true. *)
-- 아래 [ceval]에 [REPEAT] 규칙을 추가하라. [while]의 규칙을 참고하되, [REPEAT]는 본문을 적어도 한
-- 번 실행하고 가드가 참이 되면 종료한다는 점에 주의하자.
--
-- Inductive ceval : state -> com -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a1 n x,
--       aeval st a1 = n ->
--       st =[ x := a1 ]=> (x !-> n ; st)
--   | E_Seq : forall c1 c2 st st' st'',
--       st  =[ c1 ]=> st'  ->
--       st' =[ c2 ]=> st'' ->
--       st  =[ c1 ; c2 ]=> st''
--   | E_IfTrue : forall st st' b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_IfFalse : forall st st' b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> st
--   | E_WhileTrue : forall st st' st'' b c,
--       beval st b = true ->
--       st  =[ c ]=> st' ->
--       st' =[ while b do c end ]=> st'' ->
--       st  =[ while b do c end ]=> st''
-- (* FILL IN HERE *)
--
-- where "st '=[' c ']=>' st'" := (ceval st c st').
--
-- (** A couple of definitions from above, copied here so they use the
--     new [ceval]. *)
-- 위에서 쓴 정의 두 개가 새 [ceval]을 사용하도록 이곳에 다시 적었다.
--
-- Definition valid_hoare_triple (P : Assertion) (c : com) (Q : Assertion)
--                         : Prop :=
--   forall st st', st =[ c ]=> st' -> P st -> Q st'.
--
-- Notation "{{ P }} c {{ Q }}" :=
--   (valid_hoare_triple P c Q)
--     (at level 2, P custom assn at level 99, c custom com at level 99, Q custom assn at level 99)
--     : hoare_spec_scope.
--
-- (** To make sure you've got the evaluation rules for [repeat] right,
--     prove that [ex1_repeat] evaluates correctly. *)
-- [ex1_repeat]가 올바르게 평가됨을 증명해 [repeat]의 평가 규칙을 제대로 정의했는지 확인하라.
--
-- Definition ex1_repeat :=
--   <{ repeat
--        X := 1;
--        Y := Y + 1
--      until (X = 1) end }>.
--
-- Theorem ex1_repeat_works :
--   empty_st =[ ex1_repeat ]=> (Y !-> 1 ; X !-> 1).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** Now state and prove a theorem, [hoare_repeat], that expresses an
--     appropriate proof rule for [repeat] commands.  Use [hoare_while]
--     as a model, and try to make your rule as precise as possible. *)
-- 이제 [repeat] 명령에 알맞은 증명 규칙을 정리 [hoare_repeat]로 서술하고 증명하라. [hoare_while]을
-- 참고해 가능한 한 정밀한 규칙을 만들어 보자.
--
-- (* FILL IN HERE *)
--
-- (** For full credit, make sure (informally) that your rule can be used
--     to prove the following valid Hoare triple:
-- 만점을 받으려면 아래의 타당한 호어 삼중항을 자신이 만든 규칙으로 증명할 수 있는지 비형식적으로
-- 확인하라.
--
--   {{ X > 0 }}
--     repeat
--       Y := X;
--       X := X - 1
--     until X = 0 end
--   {{ X = 0 /\ Y > 0 }}
-- *)
--
-- End RepeatExercise.
--
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_hoare_repeat : option (nat*string) := None.
-- (** [] *)
--
-- (* ################################################################# *)

--  ### While Loops
-- ### while 반복문

--  The Hoare rule for `while` loops is based on the idea of a *command
--  invariant* (or just *invariant*): an assertion whose truth is
--  guaranteed after executing a command, assuming it is true before.
-- `while` 반복문의 호어 규칙은 *명령 불변식*(줄여서 *불변식*)에 기반한다. 불변식은 명령을 실행하기
-- 전에 참이었다면 실행한 뒤에도 참임이 보장되는 단언이다.
--
--  That is, an assertion `P` is a command invariant of `c` if
-- 즉, 단언 `P`가 `c`의 명령 불변식이라는 말은 다음 삼중항이 성립한다는 뜻이다.
--
--      {{P}} c {{P}}
--
--  holds. Note that the command invariant might temporarily become false
--  in the middle of executing `c`, but by the end of `c` it must be
--  restored.
-- `c`가 실행되는 도중에는 잠시 불변식이 거짓이 되어도 되지만 `c`가 끝날 때에는 다시 참이어야 한다.
--
--  As a first attempt at a `while` rule, we could try:
-- `while` 규칙을 처음 만들어 본다면 다음처럼 쓸 수 있다.
--
--             {{P}} c {{P}}
--      ---------------------------
--      {{P}} while b do c end {{P}}
--
--  This rule is valid: if `P` is a command invariant of `c`, as the
--  premise requires, then, no matter how many times the loop body
--  executes, `P` is going to be true when the loop finally finishes.
-- 이 규칙은 타당하다. 전제에서 요구하듯 `P`가 `c`의 명령 불변식이면 반복문 본문이 몇 번 실행되든
-- 반복문이 종료하는 시점에 `P`가 참이기 때문이다.
--
--  But the rule also omits two crucial pieces of information. First, the
--  loop terminates when `b` becomes false. So we can strengthen the
--  postcondition in the conclusion:
-- 하지만 이 규칙에는 중요한 정보 두 가지가 빠져 있다. 첫째, 반복문은 `b`가 거짓이 되면 종료한다.
-- 따라서 결론의 사후조건을 강화할 수 있다.
--
--                {{P}} c {{P}}
--      ---------------------------------
--      {{P}} while b do c end {{P ∧ ¬b}}
--
--  Second, the loop body will be executed only if `b` is true. So we can
--  also strengthen the precondition in the premise:
-- 둘째, 반복문 본문은 `b`가 참일 때만 실행한다. 그러므로 전제의 사전조건도 강화할 수 있다.
--
--              {{P ∧ b}} c {{P}}
--      --------------------------------- (hoare_while)
--      {{P}} while b do c end {{P ∧ ¬b}}
--
--  That is the Hoare `while` rule. Note how it combines aspects of `skip`
--  and conditionals:
-- 이것이 호어 논리의 `while` 규칙이다. 이 규칙에는 `skip`과 조건문의 특징이 함께 나타난다.
--  - If the loop body executes zero times, the rule is like `skip` in that
--    the precondition survives to become (part of) the postcondition.
-- - 본문을 한 번도 실행하지 않으면 `skip`과 마찬가지로 사전조건이 사후조건의 일부로 그대로 남는다.
--  - Like a conditional, we can assume guard `b` holds on entry to the
--    subcommand.
-- - 조건문처럼 하위 명령을 시작할 때 가드 `b`가 성립한다고 가정할 수 있다.

theorem hoare_while {P : Assertion} {b : Bexp} {c : Com}
    (hhoare : {{P ∧ b}} c {{ P }}) :
    {{ P }} while (b) { c } {{P ∧ ¬ b}} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  /- We proceed by induction on `heval`, because, in the "keep
  looping" case, its hypotheses talk about the whole loop instead
  of just `c`. We begin by generalizing over an
  arbitrary command, together with an equation remembering that the
  command is the original loop. The cases for commands other than
  `while` are dismissed because their equations are contradictory. -/
-- 여기서는 `heval`에 대한 귀납법을 사용한다. 그래야 ‘반복을 계속하는’ 경우의 귀납 가설이 `c`뿐만
-- 아니라 반복문 전체를 다루기 때문이다. 임의의 명령에 대해 일반화하되 새 명령이 원래 반복문과
-- 같다는 등식을 남겨 둔다. 그러면 `while` 이외의 명령에 해당하는 경우는 이 등식이 모순이므로
-- 제외할 수 있다.
  generalize heq : (imp { while (b) { c } }) = cmd at heval
  induction heval with
  | whileFalse hb =>
    injection heq with hbeq hceq
    subst hbeq hceq
    exact ⟨hpre, by simp [hb]⟩
  | whileTrue hb hc hloop ih₁ ih₂ =>
    injection heq with hbeq hceq
    subst hbeq hceq
    apply ih₂ (hhoare hc ⟨hpre, hb⟩) (by rfl)
  | skip | asgn | seq | ifTrue | ifFalse =>
    contradiction

--  We call `P` a *loop invariant* of `while b do c end` if
-- `P`를 `while b do c end`의 *루프 불변식*이라 부르는 조건은 다음과 같다.
--
--      {{P ∧ b}} c {{P}}
--
--  is a valid Hoare triple.
-- 이 삼중항이 타당해야 한다.
--
--  This means that `P` will be true at the end of the loop body whenever
--  the loop body executes. If `P` contradicts `b`, this holds trivially
--  since the precondition is false.
-- 이는 본문 실행을 시작할 때 `P`가 참이면 본문이 끝날 때도 `P`가 참이라는 뜻이다. `P`와 `b`가 서로
-- 모순이면 사전조건이 거짓이므로 이 삼중항은 자명하게 성립한다.
--
--  For instance, `X = 0` is a loop invariant of
-- 예를 들어 `X = 0`은 다음 반복문의 루프 불변식이다.
--
--      while X = 2 do X := 1 end
--
--  since the program will never enter the loop.
-- [X = 0]이면 프로그램이 본문에 들어갈 일이 없기 때문이다.

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      Y = 0
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while X < 100 do X := X + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X = 0
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while X < 100 do X := X + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X < Y
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while true do X := X + 1; Y := Y + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X = Y + Z
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while Y > 10 do Y := Y - 1; Z := Z + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  The program
-- 다음 프로그램에는
--
--      while Y > 10 do Y := Y - 1; Z := Z + 1 end
--
--  admits an interesting loop invariant:
-- 흥미로운 루프 불변식이 있다.
--
--      X = Y + Z
--
--  Note that this doesn't contradict the loop guard but neither is it a
--  command invariant of
-- 이 불변식은 반복 가드와 모순되지 않지만 다음 명령의 명령 불변식은 아니다.
--
--      Y := Y - 1; Z := Z + 1
--
--  since, if X = 5, Y = 0 and Z = 5, running the command will set Y + Z to
-- X = 5, Y = 0, Z = 5일 때 명령을 실행하면 Y + Z의 값은
--  6. The loop guard `Y > 10` guarantees that this will not be the case.
--  We will see many such loop invariants in the following chapter.
-- 6이 되기 때문이다. 반복 가드 `Y > 10`은 이런 상황에서 본문을 실행하지 않도록 보장한다. 다음
-- 장에서 이와 같은 루프 불변식을 더 만나게 된다.

theorem while_example :
    {{X ≤ 3}}
      while (X ≤ 2) {
        X := X + 1
      }
    {{X = 3}} := by
  apply hoare_consequence_post
  · apply hoare_while
    apply hoare_consequence_pre
    · exact hoare_asgn
    · assertion_auto
  · assertion_auto

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X > 0
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while X = 0 do X := X - 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X < 100
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while X < 100 do X := X + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  Is the assertion
-- 다음 단언은
--
--      X > 10
--
--  a loop invariant of the following?
-- 아래 반복문의 루프 불변식인가?
--
--      while X > 10 do X := X + 1 end
--
--  (A) Yes
-- (A) 그렇다
--
--  (B) No
-- (B) 아니다

--   ----------------------------------------

--  If the loop never terminates, any postcondition will work.
-- 반복문이 영원히 종료하지 않으면 어떤 사후조건을 써도 된다.

theorem always_loop_hoare (Q : Assertion) :
    {{True}} while (true) { skip } {{ Q }} := by
  apply hoare_consequence_post
  · apply hoare_while
    apply hoare_post_true
    intro st
    exact True.intro
  · intro st ⟨_, hguard⟩
    simp at hguard

--  Of course, this result is not surprising if we remember that the
--  definition of `ValidHoareTriple` asserts that the postcondition must
--  hold *only* when the command terminates. If the command doesn't
--  terminate, we can prove anything we like about the post-condition.
-- `ValidHoareTriple`의 정의를 떠올리면 놀라운 결과는 아니다. 사후조건이 성립해야 하는 것은 명령이
-- 종료할 *때뿐*이다. 명령이 종료하지 않는다면 사후조건에 관해 무엇이든 증명할 수 있다.
--
--  Hoare rules that specify what happens *if* commands terminate, without
--  proving that they do, are said to describe a logic of *partial*
--  correctness. It is also possible to give Hoare rules for *total*
--  correctness, which additionally specifies that commands must terminate.
--  Total correctness is out of the scope of this textbook.
-- 명령이 종료함을 증명하지 않고 *종료한다면* 어떤 결과를 얻는지만 명시하는 호어 규칙은 *부분*
-- 정확성 논리를 이룬다. 여기에 명령이 반드시 종료한다는 조건까지 더한 *전체* 정확성의 호어 규칙도
-- 만들 수 있다. 전체 정확성은 이 책의 범위를 벗어난다.

--  #### Exercise: `repeat`
-- #### 연습문제: `repeat`

--  ### Exercise (4 stars): hoare_repeat (Advanced, Optional, Manually graded) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): hoare_repeat (심화, 선택, 수동 채점) ⭐⭐⭐⭐

--  In this exercise, we'll add a new command to our language of commands:
--  `repeat { c } until (b)`. You will write the evaluation rule for
--  `repeat` and add a new Hoare rule to the language for programs
--  involving it.
-- 이 연습문제에서는 `repeat { c } until (b)`라는 새 명령을 언어에 추가한다. `repeat`의 평가 규칙을
-- 작성하고 이 명령이 들어 있는 프로그램에 사용할 호어 규칙을 추가하라.

namespace RepeatExercise

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | repeatUntil : Com → Bexp → Com

--  `repeat` behaves like `while`, except that the loop guard is checked
--  *after* each execution of the body, with the loop repeating as long as
--  the guard stays *false*. Because of this, the body will always execute
--  at least once.
-- `repeat`는 `while`과 비슷하지만 본문을 실행한 *뒤에* 가드를 검사하고, 가드가 *거짓*인 동안
-- 반복한다. 따라서 본문을 언제나 적어도 한 번은 실행한다.

--  We also need to extend the `imp { }` notation to parse the new `repeat`
--  command.
-- 새 명령 `repeat`를 파싱하도록 `imp { }` 표기도 확장해야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
/-- Repeat loop -/
-- repeat 반복문
scoped syntax "repeat" ppHardSpace "{" ppLine imp_com
  ppDedent(ppLine "}") " until " "(" imp_bexp ")" : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { repeat {$c} until ($b) }) =>
    `(Com.repeatUntil (imp {$c}) (bexp {$b}))
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.repeatUntil]
private def Com.unexpandRepeatUntil : Unexpander
  | `($_ $c $b) =>
      `(imp { repeat { $(getImp c) } until ($(getBexp b)) })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab
--  END DETAILS
-- 세부 설명 끝

--  Add new rules for `repeat` to `Com.EvalR` below. You can use the rules
--  for `while` as a guide, but remember that the body of a `repeat` should
--  always execute at least once, and that the loop ends when the guard
--  becomes true.
-- 아래 `Com.EvalR`에 `repeat`의 규칙을 추가하라. `while`의 규칙을 참고하되, `repeat`는 본문을
-- 적어도 한 번 실행하고 가드가 참이 되면 종료한다는 점에 주의하자.

inductive Com.EvalR : Com → State → State → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (x →ₜ n ; st)
  | seq {c₁ c₂ : Com} {st st' st'' : State}
      (h₁ : EvalR c₁ st st') (h₂ : EvalR c₂ st' st'') :
      EvalR (imp {c₁; c₂}) st st''
  | ifTrue {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
--  FILL IN HERE

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

--  A couple of definitions from above, copied here so they use the new
--  `Com.EvalR`.
-- 위에서 쓴 정의 두 개가 새 `Com.EvalR`을 사용하도록 이곳에 다시 적었다.

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

--  To make sure you've got the evaluation rules for `repeat` right, prove
--  that `ex1Repeat` evaluates correctly.
-- `ex1Repeat`가 올바르게 평가됨을 증명해 `repeat`의 평가 규칙을 제대로 정의했는지 확인하라.

def ex1Repeat : Com :=
  imp {
    repeat {
      X := 1;
      Y := Y + 1
    } until (X = 1)
  }

theorem ex1Repeat_works :
    ∅ =[ ex1Repeat ]=> {Y ↦ 1, X ↦ 1} := by
  sorry

--  Now state and prove a theorem, `hoare_repeat`, that expresses an
--  appropriate proof rule for `repeat` commands. Use `hoare_while` as a
--  model, and try to make your rule as precise as possible.
-- 이제 `repeat` 명령에 알맞은 증명 규칙을 정리 `hoare_repeat`로 서술하고 증명하라. `hoare_while`을
-- 참고해 가능한 한 정밀한 규칙을 만들어 보자.

--  FILL IN HERE

--  For full credit, make sure (informally) that your rule can be used to
--  prove the following valid Hoare triple:
-- 만점을 받으려면 아래의 타당한 호어 삼중항을 자신이 만든 규칙으로 증명할 수 있는지 비형식적으로
-- 확인하라.
--
--      {{ X > 0 }}
--      repeat {
--        Y := X;
--        X := X - 1
--      } until (X = 0)
--      {{ X = 0 ∧ Y > 0 }}

--  FILL IN HERE

--  FILL IN HERE

--  FILL IN HERE

--  FILL IN HERE
end RepeatExercise


-- (** * Summary *)
-- * 요약
--
-- (** So far, we've introduced Hoare Logic as a tool for reasoning about
--     Imp programs.
-- 지금까지 Imp 프로그램을 추론하는 도구로 호어 논리를 소개했다.
--
--     The rules of Hoare Logic are:
-- 호어 논리의 규칙은 다음과 같다.
--
--              --------------------------- (hoare_asgn)
--              {{Q [X |-> a]}} X:=a {{Q}}
--
--              --------------------  (hoare_skip)
--              {{ P }} skip {{ P }}
--
--                {{ P }} c1 {{ Q }}
--                {{ Q }} c2 {{ R }}
--               ----------------------  (hoare_seq)
--               {{ P }} c1;c2 {{ R }}
--
--               {{P /\   b}} c1 {{Q}}
--               {{P /\ ~ b}} c2 {{Q}}
--       ------------------------------------  (hoare_if)
--       {{P}} if b then c1 else c2 end {{Q}}
--
--                {{P /\ b}} c {{P}}
--         -----------------------------------  (hoare_while)
--         {{P}} while b do c end {{P /\ ~ b}}
--
--                 {{P'}} c {{Q'}}
--                    P ->> P'
--                    Q' ->> Q
--          -----------------------------   (hoare_consequence)
--                 {{P}} c {{Q}}
-- *)
--
-- (** Our main task in this chapter has been to _define_ the rules of
--     Hoare logic, and prove that the definitions are sound.  Having
--     done so, we can go on and work _within_ Hoare logic to prove that
--     particular programs satisfy particular Hoare triples.  In the next
--     chapter, we'll see how Hoare logic is can be used to prove that
--     more interesting programs satisfy interesting specifications of
--     their behavior.
-- 이 장에서는 호어 논리의 규칙을 _정의_하고 그 규칙들이 건전함을 증명했다. 이제부터는 호어 논리
-- _안에서_ 개별 프로그램이 주어진 호어 삼중항을 만족한다는 사실을 증명할 수 있다. 다음 장에서는 더
-- 흥미로운 프로그램의 동작이 주어진 명세를 만족함을 호어 논리로 증명하는 방법을 살펴본다.
--
--     Crucially, we will do so without ever again [unfold]ing the
--     definition of Hoare triples -- i.e., we will take the rules of
--     Hoare logic as a closed world for reasoning about programs. *)
-- 이때는 호어 삼중항의 정의를 다시 [unfold]하지 않아도 된다는 점이 중요하다. 앞으로는 호어 논리의
-- 규칙만으로 프로그램을 추론한다.
--
-- (* ################################################################# *)

--  ## Summary
-- ## 요약

--  So far, we've introduced Hoare Logic as a tool for reasoning about Imp
--  programs.
-- 지금까지 Imp 프로그램을 추론하는 도구로 호어 논리를 소개했다.
--
--  The rules of Hoare Logic are:
-- 호어 논리의 규칙은 다음과 같다.
--
--           --------------------------          (hoare_asgn)
--           {{Q [X ↦ a]}} X := a {{Q}}
--
--              --------------------             (hoare_skip)
--              {{ P }} skip {{ P }}
--
--               {{ P }} c₁ {{ Q }}
--               {{ Q }} c₂ {{ R }}
--              ----------------------            (hoare_seq)
--              {{ P }} c₁; c₂ {{ R }}
--
--              {{P ∧   b}} c₁ {{Q}}
--              {{P ∧ ¬ b}} c₂ {{Q}}
--      ------------------------------------       (hoare_if)
--      {{P}} if b then c₁ else c₂ end {{Q}}
--
--               {{P ∧ b}} c {{P}}
--       -----------------------------------    (hoare_while)
--       {{P}} while b do c end {{P ∧ ¬ b}}
--
--                {{P'}} c {{Q'}}
--                   P ↠ P'
--                   Q' ↠ Q
--         -----------------------------  (hoare_consequence)
--                {{P}} c {{Q}}
--
--  Our main task in this chapter has been to *define* the rules of Hoare
--  logic, and prove that the definitions are sound. Having done so, we can
--  go on and work *within* Hoare logic to prove that particular programs
--  satisfy particular Hoare triples. In the next chapter, we'll see how
--  Hoare logic can be used to prove that more interesting programs satisfy
--  interesting specifications of their behavior.
-- 이 장에서는 호어 논리의 규칙을 *정의*하고 그 규칙들이 건전함을 증명했다. 이제부터는 호어 논리
-- *안에서* 개별 프로그램이 주어진 호어 삼중항을 만족한다는 사실을 증명할 수 있다. 다음 장에서는 더
-- 흥미로운 프로그램의 동작이 주어진 명세를 만족함을 호어 논리로 증명하는 방법을 살펴본다.
--
--  Crucially, we will do so without ever again unfolding the definition of
--  Hoare triples (via `validHoareTriple_def`) — i.e., we will take the
--  rules of Hoare logic as a closed world for reasoning about programs.
-- 이때는 `validHoareTriple_def`로 호어 삼중항의 정의를 다시 펼치지 않아도 된다는 점이 중요하다.
-- 앞으로는 호어 논리의 규칙만으로 프로그램을 추론한다.


-- (** * Additional Exercises *)
-- * 추가 연습문제
--
-- (* ================================================================= *)

--  ## Additional Exercises
-- ## 추가 연습문제


-- (** ** Havoc *)
-- ** havoc 명령
--
-- (** In this exercise, we will derive proof rules for a [HAVOC]
--     command, which is similar to the nondeterministic [any] expression
--     from the the [Imp] chapter.
-- 이 연습문제에서는 [HAVOC] 명령의 증명 규칙을 도출한다. [HAVOC]는 [Imp] 장의 비결정적 식 [any]와
-- 비슷하다.
--
--     First, we enclose this work in a separate module, and recall the
--     syntax and big-step semantics of Himp commands. *)
-- 먼저 이 작업을 별도 모듈에 넣고 Himp 명령의 구문과 큰 단계 의미론을 다시 살펴본다.
--
-- Module Himp.
--
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CHavoc : string -> com.
--
-- Notation "'havoc' l" := (CHavoc l)
--                           (in custom com at level 60, l constr at level 0).
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- Inductive ceval : com -> state -> state -> Prop :=
--   | E_Skip : forall st,
--       st =[ skip ]=> st
--   | E_Asgn  : forall st a1 n x,
--       aeval st a1 = n ->
--       st =[ x := a1 ]=> (x !-> n ; st)
--   | E_Seq : forall c1 c2 st st' st'',
--       st  =[ c1 ]=> st'  ->
--       st' =[ c2 ]=> st'' ->
--       st  =[ c1 ; c2 ]=> st''
--   | E_IfTrue : forall st st' b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_IfFalse : forall st st' b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> st' ->
--       st =[ if b then c1 else c2 end ]=> st'
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> st
--   | E_WhileTrue : forall st st' st'' b c,
--       beval st b = true ->
--       st  =[ c ]=> st' ->
--       st' =[ while b do c end ]=> st'' ->
--       st  =[ while b do c end ]=> st''
--   | E_Havoc : forall st x n,
--       st =[ havoc x ]=> (x !-> n ; st)
--
-- where "st '=[' c ']=>' st'" := (ceval c st st').
--
-- Hint Constructors ceval : core.
--
-- (** The definition of Hoare triples is exactly as before. *)
-- 호어 삼중항의 정의는 이전과 완전히 같다.
--
-- Definition valid_hoare_triple (P:Assertion) (c:com) (Q:Assertion) : Prop :=
--   forall st st', st =[ c ]=> st' -> P st -> Q st'.
--
-- Hint Unfold valid_hoare_triple : core.
--
-- Notation "{{ P }} c {{ Q }}" :=
--   (valid_hoare_triple P c Q)
--     (at level 2, P custom assn at level 99, c custom com at level 99, Q custom assn at level 99)
--     : hoare_spec_scope.
--
-- (** And the precondition consequence rule is exactly as before. *)
-- 사전조건에 대한 귀결 규칙도 이전과 완전히 같다.
--
-- Theorem hoare_consequence_pre : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof. eauto. Qed.
--
-- (** **** Exercise: 3 stars, advanced (hoare_havoc) *)
-- **** 연습문제: 별 3개, 심화 (hoare_havoc)
--
-- (** Complete the Hoare rule for [HAVOC] commands below by defining
--     [havoc_pre], and prove that the resulting rule is correct. *)
-- [havoc_pre]를 정의해 아래 [HAVOC] 명령의 호어 규칙을 완성하고 그 규칙이 옳음을 증명하라.
--
-- Definition havoc_pre (X : string) (Q : Assertion) (st : total_map nat) : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- Theorem hoare_havoc : forall (Q : Assertion) (X : string),
--   {{ $(havoc_pre X Q) }} havoc X {{ Q }}.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 3 stars, advanced (havoc_post)
-- **** 연습문제: 별 3개, 심화 (havoc_post)
--
--     Complete the following proof without changing any of the provided
--     commands. If you find that it can't be completed, your definition of
--     [havoc_pre] is probably too strong. Find a way to relax it so that
--     [havoc_post] can be proved.
-- 주어진 명령을 하나도 바꾸지 않고 다음 증명을 완성하라. 증명이 안 된다면 [havoc_pre]의 정의가
-- 너무 강할 가능성이 크다. [havoc_post]를 증명할 수 있도록 조건을 완화하는 방법을 찾아보자.
--
--     Hint: the [assertion_auto] tactics we've built won't help you here.
--     You need to proceed manually. *)
-- 힌트: 여기서는 앞서 만든 [assertion_auto] 전술이 도움이 되지 않으므로 직접 증명해야 한다.
--
-- Theorem havoc_post : forall (P : Assertion) (X : string),
--   {{ P }} havoc X {{ $(fun st => exists (n:nat), ({{P [X |-> n] }}) st) }}.
-- Proof.
--   intros P X. eapply hoare_consequence_pre.
--   - apply hoare_havoc.
--   - (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- End Himp.
--
-- (* ================================================================= *)

--  ### Havoc
-- ### havoc 명령

--  In this exercise, we will derive proof rules for a `havoc` command,
--  which is similar to the nondeterministic `any` expression from the Imp
--  chapter.
-- 이 연습문제에서는 `havoc` 명령의 증명 규칙을 도출한다. `havoc`은 Imp 장의 비결정적 식 `any`와
-- 비슷하다.
--
--  First, we enclose this work in a separate namespace, and recall the
--  syntax and big-step semantics of Himp commands from the Equiv chapter.
-- 먼저 이 작업을 별도 이름 공간에 넣고 Equiv 장에서 다룬 Himp 명령의 구문과 큰 단계 의미론을 다시
-- 살펴본다.

namespace HimpHoare

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | havoc : Ident → Com

--  We also need to extend the `imp { }` notation to parse the new `havoc`
--  command, and to print it back.
-- 새 명령 `havoc`을 파싱하고 같은 표기로 다시 출력하도록 `imp { }` 표기도 확장해야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
/-- Havoc: set a variable to a nondeterministically chosen number
(`havoc x;`).  As with `skip`, the word `havoc` is not reserved: the
production accepts any identifier and the macro below rejects
everything except `havoc`. -/
-- Havoc은 비결정적으로 고른 수를 변수에 대입한다(`havoc x;`). `skip`과 마찬가지로 `havoc`은
-- 예약어가 아니다. 이 생성 규칙은 임의의 식별자를 받아들이고 아래 매크로가 `havoc` 이외의 식별자를
-- 거부한다.
scoped syntax ident ident : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { $h:ident $x:ident }) =>
    if h.getId == `havoc then `(Com.havoc $x)
    else Macro.throwErrorAt h s!"expected 'havoc', got '{h.getId}'"
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.havoc]
private def Com.unexpandHavoc : Unexpander
  | `($_ $x:ident) => `(imp { $(mkIdent `havoc):ident $x:ident })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab
--  END DETAILS
-- 세부 설명 끝

inductive Com.EvalR : Com → State → State → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (x →ₜ n ; st)
  | seq {c₁ c₂ : Com} {st st' st'' : State}
      (h₁ : EvalR c₁ st st') (h₂ : EvalR c₂ st' st'') :
      EvalR (imp {c₁; c₂}) st st''
  | ifTrue {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂} }) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c} }) st' st'') :
      EvalR (imp {while (b) {c} }) st st''
  | havoc {st : State} {x : Ident} {n : Nat} :
      EvalR (imp {havoc x}) st (x →ₜ n ; st)

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

--  The definition of Hoare triples is exactly as before.
-- 호어 삼중항의 정의는 이전과 완전히 같다.

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st st' : State},
    (st =[ c ]=> st') →
    P st →
    Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by rfl

attribute [irreducible] ValidHoareTriple

--  And the precondition consequence rule is exactly as before.
-- 사전조건에 대한 귀결 규칙도 이전과 완전히 같다.

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st st' heval hpre
  apply_rules

--  ### Exercise (3 stars): hoare_havoc (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개): hoare_havoc (심화) ⭐⭐⭐

--  Complete the Hoare rule for `havoc` commands below by defining
--  `havoc_pre`, and prove that the resulting rule is correct.
-- `havoc_pre`를 정의해 아래 `havoc` 명령의 호어 규칙을 완성하고 그 규칙이 옳음을 증명하라.

def havoc_pre (x : Ident) (Q : Assertion) (st : State) : Prop :=
  sorry

theorem hoare_havoc {Q : Assertion} {x : Ident} :
    {{ fun st => havoc_pre x Q st }} havoc x {{ Q }} := by
  sorry

--  ### Exercise (3 stars): havoc_post (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개): havoc_post (심화) ⭐⭐⭐

--  Complete the following proof without changing any of the provided
--  commands. If you find that it can't be completed, your definition of
--  `havoc_pre` is probably too strong. Find a way to relax it so that
--  `havoc_post` can be proved.
-- 주어진 명령을 하나도 바꾸지 않고 다음 증명을 완성하라. 증명이 안 된다면 `havoc_pre`의 정의가
-- 너무 강할 가능성이 크다. `havoc_post`를 증명할 수 있도록 조건을 완화하는 방법을 찾아보자.
--
--  Hint: the `assertion_auto` tactic we've built won't help you here. You
--  need to proceed manually.
-- 힌트: 여기서는 앞서 만든 `assertion_auto` 전술이 도움이 되지 않으므로 직접 증명해야 한다.

theorem havoc_post {P : Assertion} {x : Ident} :
    {{ P }}
    havoc x
    {{ fun st => ∃ (n : Nat), ({{ P [x ↦ ~(.num n)] }}) st }} := by
  apply hoare_consequence_pre
  · exact hoare_havoc
  · sorry

--  (End of exercise)
-- (연습문제 끝)

end HimpHoare


-- (** ** Assert and Assume *)
-- ** Assert와 Assume
--
-- (** **** Exercise: 4 stars, standard (assert_vs_assume)
-- **** 연습문제: 별 4개, 표준 (assert_vs_assume)
--
--     In this exercise, we will extend IMP with two commands, [assert]
--     and [assume]. Both commands are ways to indicate that a certain
--     assertion should hold any time this part of the program is
--     reached. However they differ as follows:
-- 이 연습문제에서는 IMP에 [assert]와 [assume] 두 명령을 추가한다. 두 명령 모두 실행이 프로그램의
-- 해당 지점에 도달할 때마다 특정 단언이 성립해야 함을 나타내지만 동작은 다음과 같이 다르다.
--
--     - If an [assert] statement fails, it causes the program to go into
--       an error state and exit.
-- - [assert] 문이 실패하면 프로그램은 오류 상태로 들어가 종료한다.
--
--     - If an [assume] statement fails, the program fails to evaluate at
--       all. In other words, the program gets stuck and has no final
--       state.
-- - [assume] 문이 실패하면 프로그램에 대한 평가 자체가 성립하지 않는다. 실행이 막히므로 최종
-- 상태도 없다.
--
--     The new set of commands is: *)
-- 새 명령 집합은 다음과 같다.
--
-- Module HoareAssertAssume.
--
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CAssert : bexp -> com
--   | CAssume : bexp -> com.
--
-- Notation "'assert' l" := (CAssert l)
--                            (in custom com at level 8, l custom com at level 0).
-- Notation "'assume' l" := (CAssume l)
--                           (in custom com at level 8, l custom com at level 0).
-- Notation "'skip'"  := CSkip
--   (in custom com at level 0) : com_scope.
-- Notation "x := y"  := (CAsgn x y)
--   (in custom com at level 0, x constr at level 0, y at level 85, no associativity,
--     format "x  :=  y") : com_scope.
-- Notation "x ; y" := (CSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : com_scope.
-- Notation "'if' x 'then' y 'else' z 'end'" := (CIf x y z)
--   (in custom com at level 89, x at level 99, y at level 99, z at level 99,
--     format "'[v' 'if'  x  'then' '/  ' y '/' 'else' '/  ' z '/' 'end' ']'") : com_scope.
-- Notation "'while' x 'do' y 'end'" := (CWhile x y)
--   (in custom com at level 89, x at level 99, y at level 99,
--     format "'[v' 'while'  x  'do' '/  ' y '/' 'end' ']'") : com_scope.
--
-- (** To define the behavior of [assert] and [assume], we need to add
--     notation for an error, which indicates that an assertion has
--     failed. We modify the [ceval] relation, therefore, so that
--     it relates a start state to either an end state or to [error].
--     The [result] type indicates the end value of a program,
--     either a state or an error: *)
-- [assert]와 [assume]의 동작을 정의하려면 단언 실패를 나타내는 오류 표기가 필요하다. 그래서
-- [ceval]이 시작 상태를 최종 상태 또는 [error]와 연결하도록 관계를 바꾼다. [result] 타입은
-- 프로그램의 최종 결과가 상태인지 오류인지를 나타낸다.
--
-- Inductive result : Type :=
--   | RNormal : state -> result
--   | RError : result.
--
-- (** Now we are ready to give you the ceval relation for the new language. *)
-- 이제 새 언어의 ceval 관계를 정의할 수 있다.
--
-- Inductive ceval : com -> state -> result -> Prop :=
--   (* Old rules, several modified *)
-- 기존 규칙 중 일부를 수정했다.
--   | E_Skip : forall st,
--       st =[ skip ]=> RNormal st
--   | E_Asgn  : forall st a1 n x,
--       aeval st a1 = n ->
--       st =[ x := a1 ]=> RNormal (x !-> n ; st)
--   | E_SeqNormal : forall c1 c2 st st' r,
--       st  =[ c1 ]=> RNormal st' ->
--       st' =[ c2 ]=> r ->
--       st  =[ c1 ; c2 ]=> r
--   | E_SeqError : forall c1 c2 st,
--       st =[ c1 ]=> RError ->
--       st =[ c1 ; c2 ]=> RError
--   | E_IfTrue : forall st r b c1 c2,
--       beval st b = true ->
--       st =[ c1 ]=> r ->
--       st =[ if b then c1 else c2 end ]=> r
--   | E_IfFalse : forall st r b c1 c2,
--       beval st b = false ->
--       st =[ c2 ]=> r ->
--       st =[ if b then c1 else c2 end ]=> r
--   | E_WhileFalse : forall b st c,
--       beval st b = false ->
--       st =[ while b do c end ]=> RNormal st
--   | E_WhileTrueNormal : forall st st' r b c,
--       beval st b = true ->
--       st  =[ c ]=> RNormal st' ->
--       st' =[ while b do c end ]=> r ->
--       st  =[ while b do c end ]=> r
--   | E_WhileTrueError : forall st b c,
--       beval st b = true ->
--       st =[ c ]=> RError ->
--       st =[ while b do c end ]=> RError
--   (* Rules for Assert and Assume *)
-- Assert와 Assume의 규칙
--   | E_AssertTrue : forall st b,
--       beval st b = true ->
--       st =[ assert b ]=> RNormal st
--   | E_AssertFalse : forall st b,
--       beval st b = false ->
--       st =[ assert b ]=> RError
--   | E_Assume : forall st b,
--       beval st b = true ->
--       st =[ assume b ]=> RNormal st
--
-- where "st '=[' c ']=>' r" := (ceval c st r).
--
-- (** We redefine hoare triples: Now, [{{P}} c {{Q}}] means that,
--     whenever [c] is started in a state satisfying [P], and terminates
--     with result [r], then [r] is not an error and the state of [r]
--     satisfies [Q]. *)
-- 호어 삼중항도 다시 정의한다. 이제 [{{P}} c {{Q}}]는 [P]를 만족하는 상태에서 [c]의 실행을 시작해
-- 결과 [r]로 종료하면, [r]이 오류가 아니며 [r]에 담긴 상태가 [Q]를 만족한다는 뜻이다.
--
-- Definition valid_hoare_triple
--            (P : Assertion) (c : com) (Q : Assertion) : Prop :=
--   forall st r,
--      st =[ c ]=> r  -> P st  ->
--      (exists st', r = RNormal st' /\ Q st').
--
-- Notation "{{ P }} c {{ Q }}" :=
--   (valid_hoare_triple P c Q)
--     (at level 2, P custom assn at level 99, c custom com at level 99, Q custom assn at level 99)
--     : hoare_spec_scope.
--
-- (** To test your understanding of this modification, give an example
--     precondition and postcondition that are satisfied by the [assume]
--     statement but not by the [assert] statement. *)
-- 바뀐 정의를 이해했는지 확인해 보자. [assume] 문은 만족하지만 [assert] 문은 만족하지 않는
-- 사전조건과 사후조건의 예를 들어라.
--
-- Theorem assert_assume_differ : exists (P:Assertion) b (Q:Assertion),
--        ({{P}} assume b {{Q}})
--   /\ ~ ({{P}} assert b {{Q}}).
-- (* FILL IN HERE *) Admitted.
--
-- (** Then prove that any triple for an [assert] also works when
--     [assert] is replaced by [assume]. *)
-- 그런 다음 [assert]에 대해 타당한 어떤 삼중항이든 [assert]를 [assume]으로 바꿔도 타당함을
-- 증명하라.
--
-- Theorem assert_implies_assume : forall P b Q,
--      ({{P}} assert b {{Q}})
--   -> ({{P}} assume b {{Q}}).
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- (** Next, here are proofs for the old hoare rules adapted to the new
--     semantics.  You don't need to do anything with these. *)
-- 다음은 기존 호어 규칙의 증명을 새 의미론에 맞춰 옮긴 것이다. 이 부분은 따로 작성할 것이 없다.
--
-- Theorem hoare_asgn : forall Q X a,
--   {{Q [X |-> a]}} X := a {{Q}}.
-- Proof.
--   unfold valid_hoare_triple.
--   intros Q X a st st' HE HQ.
--   inversion HE. subst.
--   exists (X !-> aeval st a ; st). split; try reflexivity.
--   assumption. Qed.
--
-- Theorem hoare_consequence_pre : forall (P P' Q : Assertion) c,
--   {{P'}} c {{Q}} ->
--   P ->> P' ->
--   {{P}} c {{Q}}.
-- Proof.
--   intros P P' Q c Hhoare Himp.
--   intros st st' Hc HP. apply (Hhoare st st').
--   - assumption.
--   - apply Himp. assumption. Qed.
--
-- Theorem hoare_consequence_post : forall (P Q Q' : Assertion) c,
--   {{P}} c {{Q'}} ->
--   Q' ->> Q ->
--   {{P}} c {{Q}}.
-- Proof.
--   intros P Q Q' c Hhoare Himp.
--   intros st r Hc HP.
--   unfold valid_hoare_triple in Hhoare.
--   assert (exists st', r = RNormal st' /\ Q' st').
--   { apply (Hhoare st); assumption. }
--   destruct H as [st' [Hr HQ'] ].
--   exists st'. split; try assumption.
--   apply Himp. assumption.
-- Qed.
--
-- Theorem hoare_seq : forall P Q R c1 c2,
--   {{Q}} c2 {{R}} ->
--   {{P}} c1 {{Q}} ->
--   {{P}} c1;c2 {{R}}.
-- Proof.
--   intros P Q R c1 c2 H1 H2 st r H12 Pre.
--   inversion H12; subst.
--   - eapply H1.
--     + apply H6.
--     + apply H2 in H3. apply H3 in Pre.
--         destruct Pre as [st'0 [Heq HQ] ].
--         inversion Heq; subst. assumption.
--   - (* Find contradictory assumption *)
-- 모순되는 가설 찾기
--      apply H2 in H5. apply H5 in Pre.
--      destruct Pre as [st' [C _] ].
--      inversion C.
-- Qed.
--
-- (** Here are the other proof rules (sanity check) *)
-- 나머지 증명 규칙도 확인해 보자.
-- Theorem hoare_skip : forall P,
--      {{P}} skip {{P}}.
-- Proof.
--   intros P st st' H HP. inversion H. subst.
--   eexists. split.
--   - reflexivity.
--   - assumption.
-- Qed.
--
-- Theorem hoare_if : forall P Q (b:bexp) c1 c2,
--   {{ P /\ b}} c1 {{Q}} ->
--   {{ P /\ ~ b}} c2 {{Q}} ->
--   {{P}} if b then c1 else c2 end {{Q}}.
-- Proof.
--   intros P Q b c1 c2 HTrue HFalse st st' HE HP.
--   inversion HE; subst.
--   - (* b is true *)
-- b가 참인 경우
--     apply (HTrue st st').
--     + assumption.
--     + split; assumption.
--   - (* b is false *)
-- b가 거짓인 경우
--     apply (HFalse st st').
--     + assumption.
--     + split.
--       * assumption.
--       * apply bexp_eval_false. assumption.
-- Qed.
--
-- Theorem hoare_while : forall P (b:bexp) c,
--   {{P /\ b}} c {{P}} ->
--   {{P}} while b do c end {{ P /\ ~b}}.
-- Proof.
--   intros P b c Hhoare st st' He HP.
--   remember <{while b do c end}> as wcom eqn:Heqwcom.
--   induction He;
--     try (inversion Heqwcom); subst; clear Heqwcom.
--   - (* E_WhileFalse *)
--     eexists. split.
--     + reflexivity.
--     + split; try assumption.
--       apply bexp_eval_false. assumption.
--   - (* E_WhileTrueNormal *)
--     clear IHHe1.
--     apply IHHe2.
--     + reflexivity.
--     + clear IHHe2 He2 r.
--       unfold valid_hoare_triple in Hhoare.
--       apply Hhoare in He1.
--       * destruct He1 as [st1 [Heq Hst1] ].
--         inversion Heq; subst.
--         assumption.
--       * split; assumption.
--   - (* E_WhileTrueError *)
--      exfalso. clear IHHe.
--      unfold valid_hoare_triple in Hhoare.
--      apply Hhoare in He.
--      + destruct He as [st' [C _] ]. inversion C.
--      + split; assumption.
-- Qed.
--
-- (** Finally, state Hoare rules for [assert] and [assume] and use them
--     to prove a simple program correct.  Name your rules [hoare_assert]
--     and [hoare_assume]. *)
-- 마지막으로 [assert]와 [assume]의 호어 규칙을 서술하고 이 규칙으로 간단한 프로그램의 정확성을
-- 증명하라. 규칙의 이름은 [hoare_assert]와 [hoare_assume]으로 한다.
--
-- (* FILL IN HERE *)
--
-- (** Use your rules to prove the following triple. *)
-- 직접 만든 규칙으로 다음 삼중항을 증명하라.
--
-- Example assert_assume_example:
--   {{True}}
--     assume (X = 1);
--     X := X + 1;
--     assert (X = 2)
--   {{True}}.
-- Proof.
-- (* FILL IN HERE *) Admitted.
--
-- End HoareAssertAssume.
-- (** [] *)
--
--
--
-- (* 2026-08-24 09:57 *)

--  ### Assert and Assume
-- ### Assert와 Assume

--  ### Exercise (4 stars): assert_vs_assume ⭐⭐⭐⭐
-- ### 연습문제(별 4개): assert_vs_assume ⭐⭐⭐⭐

--  In this exercise, we will extend Imp with two commands, `assert` and
--  `assume`. Both commands are ways to indicate that a certain assertion
--  should hold any time this part of the program is reached. However they
--  differ as follows:
-- 이 연습문제에서는 Imp에 `assert`와 `assume` 두 명령을 추가한다. 두 명령 모두 실행이 프로그램의
-- 해당 지점에 도달할 때마다 특정 단언이 성립해야 함을 나타내지만 동작은 다음과 같이 다르다.
--  - If an `assert` statement fails, it causes the program to go into an
--    error state and exit.
-- - `assert` 문이 실패하면 프로그램은 오류 상태로 들어가 종료한다.
--  - If an `assume` statement fails, the program fails to evaluate at all.
--    In other words, the program gets stuck and has no final state.
-- - `assume` 문이 실패하면 프로그램에 대한 평가 자체가 성립하지 않는다. 실행이 막히므로 최종
-- 상태도 없다.
--
--  The new set of commands is:
-- 새 명령 집합은 다음과 같다.

namespace HoareAssertAssume

inductive Com : Type where
  | skip : Com
  | asgn : Ident → Aexp → Com
  | seq : Com → Com → Com
  | cond : Bexp → Com → Com → Com
  | whileDo : Bexp → Com → Com
  | assert : Bexp → Com
  | assume : Bexp → Com

--  We also need to extend the `imp { }` notation to parse the new `assert`
--  and `assume` commands.
-- 새 명령 `assert`와 `assume`을 파싱하도록 `imp { }` 표기도 확장해야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
/-- Assert / assume (`assert (b);`, `assume (b);`).  As with `skip`,
the words `assert` and `assume` are not reserved: the production
accepts any identifier and the macro below rejects everything else. -/
-- `assert`와 `assume`은 예약어가 아니다. 이 생성 규칙은 임의의 식별자를 받아들이고, 아래 매크로가
-- 두 이름 이외의 식별자를 거부한다.
scoped syntax ident " (" imp_bexp ")" : imp_com

open Lean in
scoped macro_rules
  | `(imp { $x:ident }) =>
    if x.getId == `skip then `(Com.skip)
    else pure x
  | `(imp { $h:ident ($b) }) =>
    if h.getId == `assert then `(Com.assert (bexp {$b}))
    else if h.getId == `assume then `(Com.assume (bexp {$b}))
    else
      Macro.throwErrorAt h
        s!"expected 'assert' or 'assume', got '{h.getId}'"
  | `(imp { $c1; $c2 }) =>
    `(Com.seq (imp {$c1}) (imp {$c2}))
  | `(imp { $x:ident := $a }) =>
    `(Com.asgn $x (aexp {$a}))
  | `(imp { if ($b) {$c1} else {$c2} }) =>
    `(Com.cond (bexp {$b}) (imp {$c1}) (imp {$c2}))
  | `(imp { while ($b) {$c} }) =>
    `(Com.whileDo (bexp {$b}) (imp {$c}))
  | `(imp { ~$c }) =>
    pure c

namespace Delab

open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.assert]
private def Com.unexpandAssert : Unexpander
  | `($_ $b) => `(imp { $(mkIdent `assert):ident ($(getBexp b)) })
  | _ => throw ()

@[app_unexpander Com.assume]
private def Com.unexpandAssume : Unexpander
  | `($_ $b) => `(imp { $(mkIdent `assume):ident ($(getBexp b)) })
  | _ => throw ()

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab
--  END DETAILS
-- 세부 설명 끝

--  To define the behavior of `assert` and `assume`, we need to add
--  notation for an error, which indicates that an assertion has failed. We
--  modify the `Com.EvalR` relation, therefore, so that it relates a start
--  state to either an end state or to `error`. The `Result` type indicates
--  the end value of a program, either a state or an error:
-- `assert`와 `assume`의 동작을 정의하려면 단언 실패를 나타내는 오류 표기가 필요하다. 그래서
-- `Com.EvalR`이 시작 상태를 최종 상태 또는 `error`와 연결하도록 관계를 바꾼다. `Result` 타입은
-- 프로그램의 최종 결과가 상태인지 오류인지를 나타낸다.

inductive Result : Type where
  | normal (st : State) : Result
  | error : Result

--  Now we are ready to give you the evaluation relation for the new
--  language.
-- 이제 새 언어의 평가 관계를 정의할 수 있다.

inductive Com.EvalR : Com → State → Result → Prop where
  /- Old rules, several modified -/
-- 기존 규칙 중 일부를 수정했다.
  | skip {st : State} :
      EvalR (imp {skip}) st (.normal st)
  | asgn {st : State} {a : Aexp} {n : Nat} {x : Ident}
      (h : a.eval st = n) :
      EvalR (imp {x := a}) st (.normal (x →ₜ n ; st))
  | seqNormal {c₁ c₂ : Com} {st st' : State} {r : Result}
      (h₁ : EvalR c₁ st (.normal st')) (h₂ : EvalR c₂ st' r) :
      EvalR (imp {c₁; c₂}) st r
  | seqError {c₁ c₂ : Com} {st : State} (h : EvalR c₁ st .error) :
      EvalR (imp {c₁; c₂}) st .error
  | ifTrue {st : State} {r : Result} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = true) (hc : EvalR c₁ st r) :
      EvalR (imp {if (b) {c₁} else {c₂} }) st r
  | ifFalse {st : State} {r : Result} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st r) :
      EvalR (imp {if (b) {c₁} else {c₂} }) st r
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c} }) st (.normal st)
  | whileTrueNormal {st st' : State} {r : Result} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st (.normal st'))
      (hloop : EvalR (imp {while (b) {c} }) st' r) :
      EvalR (imp {while (b) {c} }) st r
  | whileTrueError {st : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st .error) :
      EvalR (imp {while (b) {c} }) st .error
  /- Rules for Assert and Assume -/
-- Assert와 Assume의 규칙
  | assertTrue {st : State} {b : Bexp} (hb : b.eval st = true) :
      EvalR (imp {assert (b)}) st (.normal st)
  | assertFalse {st : State} {b : Bexp} (hb : b.eval st = false) :
      EvalR (imp {assert (b)}) st .error
  | assume {st : State} {b : Bexp} (hb : b.eval st = true) :
      EvalR (imp {assume (b)}) st (.normal st)

instance : HasEval Com State Result where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st : State} {res : Result} :
    EvalR c st res ↔ st =[ c ]=> res := by rfl

attribute [app_delab Com.EvalR] HasEval.Delab.delabEvalR

--  We redefine Hoare triples: Now, `{{ P }} c {{ Q }}` means that,
--  whenever `c` is started in a state satisfying `P`, and terminates with
--  result `r`, then `r` is not an error and the state of `r` satisfies
--  `Q`.
-- 호어 삼중항도 다시 정의한다. 이제 `{{ P }} c {{ Q }}`는 `P`를 만족하는 상태에서 `c`의 실행을
-- 시작해 결과 `r`로 종료하면, `r`이 오류가 아니며 `r`에 담긴 상태가 `Q`를 만족한다는 뜻이다.

def ValidHoareTriple
    (P : Assertion) (c : Com) (Q : Assertion) : Prop :=
  ∀ {st : State} {r : Result},
    (st =[ c ]=> r) → P st →
    ∃ st' : State, r = Result.normal st' ∧ Q st'

instance : HasTriple Com where
  Triple := ValidHoareTriple

theorem validHoareTriple_def {P : Assertion} {c : Com}
    {Q : Assertion} :
    {{ P }} c {{ Q }} ↔ ∀ {st : State} {r : Result},
      (st =[ c ]=> r) → P st →
      ∃ st' : State, r = Result.normal st' ∧ Q st' := by rfl

attribute [irreducible] ValidHoareTriple

--  To test your understanding of this modification, give an example
--  precondition and postcondition that are satisfied by the `assume`
--  statement but not by the `assert` statement.
-- 바뀐 정의를 이해했는지 확인해 보자. `assume` 문은 만족하지만 `assert` 문은 만족하지 않는
-- 사전조건과 사후조건의 예를 들어라.

theorem assert_assume_differ :
    ∃ (P : Assertion) (b : Bexp) (Q : Assertion),
    ({{ P }} assume (b) {{ Q }})
    ∧ ¬ ({{ P }} assert (b) {{ Q }}) := by
  sorry

--  Then prove that any triple for an `assert` also works when `assert` is
--  replaced by `assume`.
-- 그런 다음 `assert`에 대해 타당한 어떤 삼중항이든 `assert`를 `assume`으로 바꿔도 타당함을
-- 증명하라.

theorem assert_implies_assume {P : Assertion} {b : Bexp}
    {Q : Assertion}
    (hhoare : {{ P }} assert (b) {{ Q }}) :
    {{ P }} assume (b) {{ Q }} := by
  sorry

--  Next, here are proofs for the old Hoare rules adapted to the new
--  semantics. You don't need to do anything with these.
-- 다음은 기존 호어 규칙의 증명을 새 의미론에 맞춰 옮긴 것이다. 이 부분은 따로 작성할 것이 없다.

theorem hoare_asgn {Q : Assertion} {x : Ident} {a : Aexp} :
    {{Q [x ↦ a]}} x := a {{ Q }} := by
  rw [validHoareTriple_def]
  intro st r heval hQ
  rw [Assertion.subst_apply] at hQ
  inversion heval with
  | asgn n h =>
    exists (x →ₜ n ; st)
    subst h
    exact ⟨by rfl, hQ⟩

theorem hoare_consequence_pre {P P' Q : Assertion} {c : Com}
    (hhoare : {{ P' }} c {{ Q }}) (himp : P ↠ P') :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r hc hpre
  apply_rules

theorem hoare_consequence_post {P Q Q' : Assertion} {c : Com}
    (hhoare : {{ P }} c {{ Q' }}) (himp : Q' ↠ Q) :
    {{ P }} c {{ Q }} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r hc hpre
  obtain ⟨st', hr, hQ'⟩ := hhoare hc hpre
  exists st'
  exact ⟨hr, himp _ hQ'⟩

theorem hoare_seq {P Q R : Assertion} {c₁ c₂ : Com}
    (h₁ : {{ Q }} c₂ {{R}}) (h₂ : {{ P }} c₁ {{ Q }}) :
    {{ P }} c₁; c₂ {{R}} := by
  rw [validHoareTriple_def] at h₁ h₂ ⊢
  intro st r heval hpre
  inversion heval with
  | seqNormal _ hc₁ hc₂ =>
    apply h₁ hc₂
    specialize h₂ hc₁ hpre
    obtain ⟨st'', heq, hQ⟩ := h₂
    injection heq with e
    subst e
    exact hQ
  | seqError hc₁ =>
    -- Find contradictory assumption
-- 모순되는 가설 찾기
    specialize h₂ hc₁ hpre
    obtain ⟨st', hC, _⟩ := h₂
    contradiction

--  Here are the other proof rules (sanity check)
-- 나머지 증명 규칙도 확인해 보자.

theorem hoare_skip {P : Assertion} :
    {{ P }} skip {{ P }} := by
  rw [validHoareTriple_def]
  intro st r h hpre
  inversion h
  exists st

theorem hoare_if {P Q : Assertion} {b : Bexp} {c₁ c₂ : Com}
    (htrue : {{ P ∧ b}} c₁ {{ Q }})
    (hfalse : {{ P ∧ ¬ b}} c₂ {{ Q }}) :
    {{ P }} if (b) { c₁ } else { c₂ } {{ Q }} := by
  rw [validHoareTriple_def] at htrue hfalse ⊢
  intro st r heval hpre
  inversion heval with
  | ifTrue hb hc =>
    -- b is true; `htrue` needs a proof of `P st ∧ b.eval st = true`,
    -- which `apply_rules` builds from `hpre` and `hb` via `And.intro`
    -- (conjunction-introduction isn't one of its automatic defaults)
-- b가 참인 경우다. `htrue`에는 `P st ∧ b.eval st = true`의 증명이 필요하다. `apply_rules`가
-- `And.intro`를 적용해 `hpre`와 `hb`로부터 이 증명을 구성한다. 논리곱 도입은 이 전술이 기본으로
-- 자동 적용하는 규칙에 포함되지 않는다.
    apply_rules [And.intro]
  | ifFalse hb hc =>
    -- b is false
-- b가 거짓인 경우
    apply hfalse hc
    exact ⟨hpre, by simp [hb]⟩

theorem hoare_while {P : Assertion} {b : Bexp} {c : Com}
    (hhoare : {{P ∧ b}} c {{ P }}) :
    {{ P }} while (b) { c } {{ P ∧ ¬ b}} := by
  rw [validHoareTriple_def] at hhoare ⊢
  intro st r heval hpre
  generalize heq : (imp { while (b) { c } }) = cmd at heval
  induction heval generalizing P with
  | @whileFalse _ st _ hb =>
    injection heq with hbeq hceq
    subst hbeq hceq
    exists st
    simp_all
  | whileTrueNormal hb hc hloop ih₁ ih₂ =>
    injection heq with hbeq hceq
    subst hbeq hceq
    apply ih₂ hhoare _ (by rfl)
    obtain ⟨s₁, heq₁, hs₁⟩ := hhoare hc ⟨hpre, hb⟩
    injection heq₁ with he
    subst he
    exact hs₁
  | whileTrueError hb hc =>
    injection heq with hbeq hceq
    subst hbeq hceq
    obtain ⟨s₁, heq₁, hs₁⟩ := hhoare hc ⟨hpre, hb⟩
    simp at heq₁
  | skip | asgn | seqNormal | seqError | ifTrue | ifFalse | assertTrue
      | assertFalse | assume =>
    contradiction

--  Finally, state Hoare rules for `assert` and `assume` and use them to
--  prove a simple program correct. Name your rules `hoare_assert` and
--  `hoare_assume`.
-- 마지막으로 `assert`와 `assume`의 호어 규칙을 서술하고 이 규칙으로 간단한 프로그램의 정확성을
-- 증명하라. 규칙의 이름은 `hoare_assert`와 `hoare_assume`으로 한다.

--  FILL IN HERE

--  Use your rules to prove the following triple.
-- 직접 만든 규칙으로 다음 삼중항을 증명하라.

theorem assert_assume_example :
    {{True}}
      assume (X = 1);
      X := X + 1;
      assert (X = 2)
    {{True}} := by
  sorry

end HoareAssertAssume

-- Source revision: 480044d, committed 2026-11-22 23:11 UTC
-- 원본 리비전: 480044d, 커밋 시각 2026-11-22 23:11 UTC

