import SoftwareFoundation.«02_PLF».ch02_Hoare

import SoftwareFoundation.«02_PLF».Support.SFLCompat

-- Lean 학생판 출처 https://www.engineering.upenn.edu/~cis5000/current/sf-lean/hl/sf-hl-lean.zip

-- (** * Hoare2: Hoare Logic, Part II *)
-- * Hoare2: 호어 논리 II
--
-- Set Warnings "-notation-overridden".
-- Ltac intuition_solver ::= auto.
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From Stdlib Require Import Bool.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import PeanoNat. Import Nat.
-- From Stdlib Require Import Lia.
-- From PLF Require Export Imp.
-- From PLF Require Import Hoare.
--
-- Definition FILL_IN_HERE := <{True}>.
--
-- (* ################################################################# *)

--  # Hoare2: Hoare Logic, Part II
-- # Hoare2: 호어 논리 II

open scoped Com MyGetElem Assertion HasTriple HasEval

--  In Hoare, we defined Hoare Logic's proof rules and proved them sound.
--  In this chapter, we put those rules to work: verifying Imp programs by
--  formalizing the informal proof sketches we call *decorated programs*.
-- Hoare 장에서는 호어 논리의 증명 규칙을 정의하고 그 규칙의 건전성을 증명했다. 이제 이 규칙을 실제
-- Imp 프로그램 검증에 써 보자. 명령 사이에 단언문을 붙여 표현한 비형식 증명을 형식화하는 것이 이
-- 장의 목표다.
--
--  Such proofs require *specifications*, i.e., the pre- and
--  post-conditions that explain what programs are supposed to do. Let's
--  play with writing specifications.
-- 이런 증명에는 프로그램이 무엇을 해야 하는지를 나타내는 명세, 즉 사전조건과 사후조건이 필요하다.
-- 먼저 간단한 프로그램의 명세를 직접 작성해 보자.

--   ----------------------------------------

--  _Quiz:_

--  Write down a Hoare-triple specification for the following program:
-- 다음 프로그램의 명세를 호어 트리플로 작성하라.
--
--      X := 2;
--      Y := X + X

--   ----------------------------------------

--  _Quiz:_

--  Write down a (useful) specification for the following program:
-- 다음 프로그램이 어떤 일을 하는지 알려 주는 명세를 작성하라.
--
--      X := X + 1;
--      Y := X + 1

--   ----------------------------------------

--  _Quiz:_

--  Write down a (useful) specification for the following program:
-- 다음 프로그램이 어떤 일을 하는지 알려 주는 명세를 작성하라.
--
--      if X ≤ Y then
--        skip
--      else
--        Z := X;
--        X := Y;
--        Y := Z
--      end

--   ----------------------------------------

--  _Quiz:_

--  Write down a (useful) specification for the following program:
-- 다음 프로그램이 어떤 일을 하는지 알려 주는 명세를 작성하라.
--
--      X := m;
--      Y := X + X

--   ----------------------------------------

--  _Quiz:_

--  Write down a (useful) specification for the following program:
-- 다음 프로그램이 어떤 일을 하는지 알려 주는 명세를 작성하라.
--
--      X := m;
--      Z := 0;
--      while X ≠ 0 do
--        X := X - 2;
--        Z := Z + 1
--      end

--   ----------------------------------------


-- (** * Decorated Programs *)
-- * 단언문을 붙인 프로그램
--
-- (** The beauty of Hoare Logic is that it is _syntax directed: the
--     structure of proofs exactly follows the structure of programs.
-- 호어 논리의 매력은 프로그램의 구문을 그대로 따라 증명을 구성할 수 있다는 데 있다. 증명의 구조가
-- 프로그램의 구조와 정확히 일치한다.
--
--     We can record the essential ideas of a Hoare-logic proof --
--     omitting low-level calculational details -- by "decorating" a
--     program with appropriate assertions on each of its commands.
-- 프로그램의 각 명령에 적절한 단언문을 붙이면 세부 계산을 생략하고도 호어 논리 증명의 핵심을
-- 기록할 수 있다.
--
--     Such a _decorated program_ carries within itself an argument for
--     its own correctness. *)
-- 이렇게 단언문을 붙인 프로그램에는 프로그램이 올바른 이유까지 담긴다.
--
-- (** For example, consider the program:
-- 다음 프로그램을 보자.
--
--     X := m;
--     Z := p;
--     while X <> 0 do
--       Z := Z - 1;
--       X := X - 1
--     end
-- *)
-- (** Here is one possible specification for this program, in the
--     form of a Hoare triple:
-- 이 프로그램의 명세를 호어 트리플로 쓰는 한 가지 방법은 다음과 같다.
--
--     {{ True }}
--     X := m;
--     Z := p;
--     while X <> 0 do
--       Z := Z - 1;
--       X := X - 1
--     end
--     {{ Z = p - m }}
-- *)
-- (** (Note the _parameters_ [m] and [p], which stand for
--    fixed-but-arbitrary numbers.  Formally, they are simply Rocq
--    variables of type [nat].) *)
-- 여기서 매개변수 [m]과 [p]는 임의로 택해 고정한 수를 뜻한다. Rocq에서는 둘 다 [nat] 타입의
-- 변수다.
--
-- (** Here is a decorated version of this program, embodying a
--     proof of this specification:
-- 다음은 이 명세의 증명을 프로그램에 단언문으로 적어 넣은 것이다.
--
--     {{ True }} ->>
--     {{ m = m }}
--       X := m
--                          {{ X = m }} ->>
--                          {{ X = m /\ p = p }};
--       Z := p;
--                          {{ X = m /\ Z = p }} ->>
--                          {{ Z - X = p - m }}
--       while X <> 0 do
--                          {{ Z - X = p - m /\ X <> 0 }} ->>
--                          {{ (Z - 1) - (X - 1) = p - m }}
--         Z := Z - 1
--                          {{ Z - (X - 1) = p - m }};
--         X := X - 1
--                          {{ Z - X = p - m }}
--       end
--     {{ Z - X = p - m /\ ~ (X <> 0) }} ->>
--     {{ Z = p - m }}
-- *)
--
-- (** Concretely, a decorated program consists of the program's text
--     interleaved with assertions (sometimes multiple assertions
--     separated by ->>). *)
-- 구체적으로는 프로그램 코드 사이사이에 단언문을 넣는다. 단언문이 여러 개 이어지는 곳에서는 ->>로
-- 구분하기도 한다.
--
-- (** A decorated program can be viewed as a compact representation of a
--     proof in Hoare Logic: the assertions surrounding each command
--     specify the Hoare triple to be proved for that part of the program
--     using one of the Hoare Logic rules, and the structure of the
--     program itself shows how to assemble all these individual steps
--     into a proof for the whole program. *)
-- 이 표기에는 호어 논리 증명이 압축되어 있다. 각 명령의 앞뒤에 붙은 단언문은 그 부분에서 호어 논리
-- 규칙으로 증명해야 할 트리플을 나타낸다. 개별 증명을 어떻게 연결해야 전체 프로그램의 증명이
-- 되는지는 프로그램 자체의 구조가 알려 준다.
--
-- (** Our goal is to verify such decorated programs "mostly
--     automatically."  But, before we can verify anything, we need to be
--     able to _find_ a proof for a given specification, and for this we
--     need to discover the right assertions. This can be done in an
--     almost mechanical way, with the exception of finding loop
--     invariants. In the remainder of this section, we explain in detail
--     how to construct decorations for several short programs, all of
--     which are loop free or have simple loop invariants. We'll return
--     to finding more interesting loop invariants later in the chapter. *)
-- 목표는 이렇게 작성한 프로그램의 검증을 대부분 자동화하는 것이다. 다만 검증하려면 먼저 주어진
-- 명세에 맞는 증명을 찾아야 하며, 그러려면 어디에 어떤 단언문을 붙일지 알아야 한다. 루프 불변식을
-- 찾는 일을 제외하면 이 과정은 거의 기계적으로 진행할 수 있다. 이 절에서는 루프가 없거나 불변식이
-- 단순한 짧은 프로그램 몇 개에 직접 단언문을 붙여 본다. 더 복잡한 루프 불변식을 찾는 방법은 이
-- 장의 뒷부분에서 다룬다.
--
-- (* ================================================================= *)

--  ## Decorated Programs
-- ## 단언문을 붙인 프로그램

--  The beauty of Hoare Logic is that it is *syntax directed*: the
--  structure of proofs exactly follows the structure of programs.
-- 호어 논리의 매력은 프로그램의 구문을 그대로 따라 증명을 구성할 수 있다는 데 있다. 증명의 구조가
-- 프로그램의 구조와 정확히 일치한다.
--
--  We can record the essential ideas of a Hoare-logic proof — omitting
--  low-level calculational details — by "decorating" a program with
--  appropriate assertions on each of its commands.
-- 프로그램의 각 명령에 적절한 단언문을 붙이면 세부 계산을 생략하고도 호어 논리 증명의 핵심을
-- 기록할 수 있다.
--
--  Such a *decorated program* carries within itself an argument for its
--  own correctness.
-- 이렇게 단언문을 붙인 프로그램에는 프로그램이 올바른 이유까지 담긴다.
--
--  For example, consider the program:
-- 다음 프로그램을 보자.
--
--      X := m;
--      Z := p;
--      while X ≠ 0 do
--        Z := Z - 1;
--        X := X - 1
--      end
--
--  Here is one possible specification for this program, in the form of a
--  Hoare triple:
-- 이 프로그램의 명세를 호어 트리플로 쓰는 한 가지 방법은 다음과 같다.
--
--      {{ True }}
--      X := m;
--      Z := p;
--      while X ≠ 0 do
--        Z := Z - 1;
--        X := X - 1
--      end
--      {{ Z = p - m }}
--
--  (Note the *parameters* `m` and `p`, which stand for fixed-but-arbitrary
--  numbers. Formally, they are simply Lean variables of type `Nat`.)
-- 여기서 매개변수 `m`과 `p`는 임의로 택해 고정한 수를 뜻한다. Lean에서는 둘 다 `Nat` 타입의
-- 변수다.
--
--  Here is a decorated version of this program, embodying a proof of this
--  specification:
-- 다음은 이 명세의 증명을 프로그램에 단언문으로 적어 넣은 것이다.
--
--      {{ True }} ↠
--      {{ m = m }}
--        X := m
--                           {{ X = m }} ↠
--                           {{ X = m ∧ p = p }};
--        Z := p;
--                           {{ X = m ∧ Z = p }} ↠
--                           {{ Z - X = p - m }}
--        while X ≠ 0 do
--                           {{ Z - X = p - m ∧ X ≠ 0 }} ↠
--                           {{ (Z - 1) - (X - 1) = p - m }}
--          Z := Z - 1
--                           {{ Z - (X - 1) = p - m }};
--          X := X - 1
--                           {{ Z - X = p - m }}
--        end
--      {{ Z - X = p - m ∧ ¬ (X ≠ 0) }} ↠
--      {{ Z = p - m }}
--
--  Concretely, a decorated program consists of the program's text
--  interleaved with assertions (sometimes multiple assertions separated by
--  ↠).
-- 구체적으로는 프로그램 코드 사이사이에 단언문을 넣는다. 단언문이 여러 개 이어지는 곳에서는 ->>로
-- 구분하기도 한다.
--
--  A decorated program can be viewed as a compact representation of a
--  proof in Hoare Logic: the assertions surrounding each command specify
--  the Hoare triple to be proved for that part of the program using one of
--  the Hoare Logic rules, and the structure of the program itself shows
--  how to assemble all these individual steps into a proof for the whole
--  program.
-- 이 표기에는 호어 논리 증명이 압축되어 있다. 각 명령의 앞뒤에 붙은 단언문은 그 부분에서 호어 논리
-- 규칙으로 증명해야 할 트리플을 나타낸다. 개별 증명을 어떻게 연결해야 전체 프로그램의 증명이
-- 되는지는 프로그램 자체의 구조가 알려 준다.
--
--  Our goal is to verify such decorated programs "mostly automatically."
--  But, before we can verify anything, we need to be able to *find* a
--  proof for a given specification, and for this we need to discover the
--  right assertions. This can be done in an almost mechanical way, with
--  the exception of finding loop invariants. In the remainder of this
--  section, we explain in detail how to construct decorations for several
--  short programs, all of which are loop free or have simple loop
--  invariants. We'll return to finding more interesting loop invariants
--  later in the chapter.
-- 목표는 이렇게 작성한 프로그램의 검증을 대부분 자동화하는 것이다. 다만 검증하려면 먼저 주어진
-- 명세에 맞는 증명을 찾아야 하며, 그러려면 어디에 어떤 단언문을 붙일지 알아야 한다. 루프 불변식을
-- 찾는 일을 제외하면 이 과정은 거의 기계적으로 진행할 수 있다. 이 절에서는 루프가 없거나 불변식이
-- 단순한 짧은 프로그램 몇 개에 직접 단언문을 붙여 본다. 더 복잡한 루프 불변식을 찾는 방법은 이
-- 장의 뒷부분에서 다룬다.


-- (** ** Example: Swapping *)
-- ** 예제: 두 값 맞바꾸기
--
-- (** Consider the following program, which swaps the values of two
--     variables using addition and subtraction, instead of by assigning
--     to a temporary variable.
-- 다음 프로그램은 임시 변수 없이 덧셈과 뺄셈으로 두 변수의 값을 맞바꾼다.
--
--        X := X + Y;
--        Y := X - Y;
--        X := X - Y
--
--     We can give a proof, in the form of decorations, that this program is
--     correct -- i.e., it really swaps [X] and [Y] -- as follows.
-- 프로그램이 실제로 [X]와 [Y]를 맞바꾼다는 사실은 다음처럼 단언문을 붙여 증명할 수 있다.
--
--     (1)    {{ X = m /\ Y = n }} ->>
--     (2)    {{ (X + Y) - ((X + Y) - Y) = n /\ (X + Y) - Y = m }}
--              X := X + Y
--     (3)                     {{ X - (X - Y) = n /\ X - Y = m }};
--              Y := X - Y
--     (4)                     {{ X - Y = n /\ Y = m }};
--              X := X - Y
--     (5)    {{ X = n /\ Y = m }}
--
--     The decorations can be constructed as follows:
-- 단언문은 다음 순서로 작성한다.
--
--       - We begin with the undecorated program (the unnumbered lines).
-- - 먼저 단언문이 없는 프로그램, 즉 번호가 없는 줄에서 시작한다.
--
--       - We add the specification -- i.e., the outer precondition (1)
--         and postcondition (5). In the precondition, we use parameters
--         [m] and [n] to remember the initial values of variables [X]
--         and [Y] so that we can refer to them in the postcondition (5).
-- - 프로그램 전체의 명세인 사전조건 (1)과 사후조건 (5)를 적는다. 사후조건 (5)에서 [X]와 [Y]의
-- 초깃값을 가리킬 수 있도록 사전조건에서 매개변수 [m]과 [n]을 사용한다.
--
--       - We work backwards, mechanically, starting from (5) and
--         proceeding until we get to (2). At each step, we obtain the
--         precondition of the assignment from its postcondition by
--         substituting the assigned variable with the right-hand-side of
--         the assignment. For instance, we obtain (4) by substituting
--         [X] with [X - Y] in (5), and we obtain (3) by substituting [Y]
--         with [X - Y] in (4).
-- - (5)에서 시작해 (2)까지 거꾸로 올라간다. 대입문을 지날 때마다 사후조건에 나오는 대입 대상
-- 변수를 대입문 오른쪽의 식으로 치환하면 사전조건을 얻는다. 예를 들어 (5)의 [X]를 [X - Y]로 바꾸면
-- (4)가 되고, (4)의 [Y]를 [X - Y]로 바꾸면 (3)이 된다.
--
--       - Finally, we verify that (1) logically implies (2) -- i.e., that
--         the step from (1) to (2) is a valid use of the law of
--         consequence -- by doing a bit of high-school algebra.
-- - 마지막으로 간단한 대수 계산을 통해 (1)이 (2)를 함의하는지 확인한다. 그러면 (1)에서 (2)로
-- 넘어갈 때 귀결 규칙을 올바르게 적용했다는 사실이 증명된다.
--  *)
--
-- (* ================================================================= *)

--  ### Example: Swapping
-- ### 예제: 두 값 맞바꾸기

--  Consider the following program, which swaps the values of two variables
--  using addition and subtraction, instead of by assigning to a temporary
--  variable.
-- 다음 프로그램은 임시 변수 없이 덧셈과 뺄셈으로 두 변수의 값을 맞바꾼다.
--
--      X := X + Y;
--      Y := X - Y;
--      X := X - Y
--
--  We can give a proof, in the form of decorations, that this program is
--  correct — i.e., it really swaps `X` and `Y` — as follows.
-- 프로그램이 실제로 `X`와 `Y`를 맞바꾼다는 사실은 다음처럼 단언문을 붙여 증명할 수 있다.
--
--      (1)    {{ X = m ∧ Y = n }} ↠
--      (2)    {{ (X + Y) - ((X + Y) - Y) = n ∧ (X + Y) - Y = m }}
--               X := X + Y
--      (3)                     {{ X - (X - Y) = n ∧ X - Y = m }};
--               Y := X - Y
--      (4)                     {{ X - Y = n ∧ Y = m }};
--               X := X - Y
--      (5)    {{ X = n ∧ Y = m }}
--
--  The decorations can be constructed as follows:
-- 단언문은 다음 순서로 작성한다.
--  - We begin with the undecorated program (the unnumbered lines).
-- - 먼저 단언문이 없는 프로그램, 즉 번호가 없는 줄에서 시작한다.
--  - We add the specification — i.e., the outer precondition (1) and
--    postcondition (5). In the precondition, we use parameters `m` and `n`
--    to remember the initial values of variables `X` and `Y` so that we
--    can refer to them in the postcondition (5).
-- - 프로그램 전체의 명세인 사전조건 (1)과 사후조건 (5)를 적는다. 사후조건 (5)에서 `X`와 `Y`의
-- 초깃값을 가리킬 수 있도록 사전조건에서 매개변수 `m`과 `n`을 사용한다.
--  - We work backwards, mechanically, starting from (5) and proceeding
--    until we get to (2). At each step, we obtain the precondition of the
--    assignment from its postcondition by substituting the assigned
--    variable with the right-hand-side of the assignment. For instance, we
--    obtain (4) by substituting `X` with `X - Y` in (5), and we obtain (3)
--    by substituting `Y` with `X - Y` in (4).
-- - (5)에서 시작해 (2)까지 거꾸로 올라간다. 대입문을 지날 때마다 사후조건에 나오는 대입 대상
-- 변수를 대입문 오른쪽의 식으로 치환하면 사전조건을 얻는다. 예를 들어 (5)의 `X`를 `X - Y`로 바꾸면
-- (4)가 되고, (4)의 `Y`를 `X - Y`로 바꾸면 (3)이 된다.
--  - Finally, we verify that (1) logically implies (2) — i.e., that the
--    step from (1) to (2) is a valid use of the law of consequence — by
--    doing a bit of high-school algebra.
-- - 마지막으로 간단한 대수 계산을 통해 (1)이 (2)를 함의하는지 확인한다. 그러면 (1)에서 (2)로
-- 넘어갈 때 귀결 규칙을 올바르게 적용했다는 사실이 증명된다.


-- (** ** Example: Simple Conditionals *)
-- ** 예제: 간단한 조건문
--
-- (** Here is a simple decorated program using conditionals:
-- 다음은 조건문에 단언문을 붙인 간단한 예다.
--
--       (1)   {{ True }}
--               if X <= Y then
--       (2)                    {{ True /\ X <= Y }} ->>
--       (3)                    {{ (Y - X) + X = Y \/ (Y - X) + Y = X }}
--                 Z := Y - X
--       (4)                    {{ Z + X = Y \/ Z + Y = X }}
--               else
--       (5)                    {{ True /\ ~(X <= Y) }} ->>
--       (6)                    {{ (X - Y) + X = Y \/ (X - Y) + Y = X }}
--                 Z := X - Y
--       (7)                    {{ Z + X = Y \/ Z + Y = X }}
--               end
--       (8)   {{ Z + X = Y \/ Z + Y = X }}
--
-- These decorations can be constructed as follows:
-- 다음 순서로 단언문을 채운다.
--
--   - We start with the outer precondition (1) and postcondition (8).
-- - 프로그램 전체의 사전조건 (1)과 사후조건 (8)부터 적는다.
--
--   - Following the format dictated by the [hoare_if] rule, we copy the
--     postcondition (8) to (4) and (7). We conjoin the precondition (1)
--     with the guard of the conditional to obtain (2). We conjoin (1)
--     with the negated guard of the conditional to obtain (5).
-- - [hoare_if] 규칙의 형태에 맞춰 사후조건 (8)을 (4)와 (7)에 복사한다. 사전조건 (1)에 분기 조건을
-- 논리곱으로 연결하면 (2), 그 조건의 부정을 연결하면 (5)가 된다.
--
--   - In order to use the assignment rule and obtain (3), we substitute
--     [Z] by [Y - X] in (4). To obtain (6) we substitute [Z] by [X - Y]
--     in (7).
-- - 대입 규칙을 적용해 (4)의 [Z]를 [Y - X]로 바꾸면 (3)을 얻는다. 마찬가지로 (7)의 [Z]를 [X - Y]로
-- 바꾸면 (6)을 얻는다.
--
--   - Finally, we verify that (2) implies (3) and (5) implies (6). Both
--     of these implications crucially depend on the ordering of [X] and
--     [Y] obtained from the guard. For instance, knowing that [X <= Y]
--     ensures that subtracting [X] from [Y] and then adding back [X]
--     produces [Y], as required by the first disjunct of (3). Similarly,
--     knowing that [~ (X <= Y)] ensures that subtracting [Y] from [X]
--     and then adding back [Y] produces [X], as needed by the second
--     disjunct of (6). Note that [n - m + m = n] does _not_ hold for
--     arbitrary natural numbers [n] and [m] (for example, [3 - 5 + 5 =
--     5]). *)
-- - 마지막으로 (2)가 (3)을, (5)가 (6)을 함의하는지 확인한다. 두 경우 모두 분기 조건에서 얻은 [X]와
-- [Y]의 대소 관계가 중요하다. [X <= Y]이면 [Y]에서 [X]를 빼고 다시 [X]를 더한 결과가 [Y]이므로
-- (3)의 첫 번째 선택지가 참이다. 마찬가지로 [~ (X <= Y)]이면 [X]에서 [Y]를 빼고 다시 [Y]를 더한
-- 결과가 [X]이므로 (6)의 두 번째 선택지가 참이다. 자연수 [n]과 [m]에 대해 [n - m + m = n]이 항상
-- 성립하는 것은 아니다. 예를 들어 [3 - 5 + 5 = 5]다.
--
-- (** **** Exercise: 2 stars, standard, optional (if_minus_plus_reloaded)
-- **** 연습문제: 별 2개, 표준, 선택 (if_minus_plus_reloaded)
--
--     N.b.: Although this exercise is marked optional, it is an
--     excellent warm-up for the (non-optional) [if_minus_plus_correct]
--     exercise below!
-- 선택 문제지만, 뒤에 나오는 필수 문제 [if_minus_plus_correct]를 풀기 전에 연습하기 좋다.
--
--     Fill in valid decorations for the following program: *)
-- 다음 프로그램의 빈칸에 올바른 단언문을 채워 보자.
-- (*
--   {{ True }}
--     if X <= Y then
--               {{                         }} ->>
--               {{                         }}
--       Z := Y - X
--               {{                         }}
--     else
--               {{                         }} ->>
--               {{                         }}
--       Y := X + Z
--               {{                         }}
--     end
--   {{ Y = X + Z }}
-- *)
-- (**
--     Briefly justify each use of [->>].
-- 각 [->>]가 성립하는 이유를 짧게 설명하라.
-- *)
--
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Example: Simple Conditionals
-- ### 예제: 간단한 조건문

--  Here is a simple decorated program using conditionals:
-- 다음은 조건문에 단언문을 붙인 간단한 예다.
--
--      (1)   {{ True }}
--              if X ≤ Y then
--      (2)                    {{ True ∧ X ≤ Y }} ↠
--      (3)                    {{ (Y - X) + X = Y ∨ (Y - X) + Y = X }}
--                Z := Y - X
--      (4)                    {{ Z + X = Y ∨ Z + Y = X }}
--              else
--      (5)                    {{ True ∧ ¬(X ≤ Y) }} ↠
--      (6)                    {{ (X - Y) + X = Y ∨ (X - Y) + Y = X }}
--                Z := X - Y
--      (7)                    {{ Z + X = Y ∨ Z + Y = X }}
--              end
--      (8)   {{ Z + X = Y ∨ Z + Y = X }}
--
--  These decorations can be constructed as follows:
-- 다음 순서로 단언문을 채운다.
--  - We start with the outer precondition (1) and postcondition (8).
-- - 프로그램 전체의 사전조건 (1)과 사후조건 (8)부터 적는다.
--  - Following the format dictated by the `hoare_if` rule, we copy the
--    postcondition (8) to (4) and (7). We conjoin the precondition (1)
--    with the guard of the conditional to obtain (2). We conjoin (1) with
--    the negated guard of the conditional to obtain (5).
-- - `hoare_if` 규칙의 형태에 맞춰 사후조건 (8)을 (4)와 (7)에 복사한다. 사전조건 (1)에 분기 조건을
-- 논리곱으로 연결하면 (2), 그 조건의 부정을 연결하면 (5)가 된다.
--  - In order to use the assignment rule and obtain (3), we substitute `Z`
--    by `Y - X` in (4). To obtain (6) we substitute `Z` by `X - Y` in (7).
-- - 대입 규칙을 적용해 (4)의 `Z`를 `Y - X`로 바꾸면 (3)을 얻는다. 마찬가지로 (7)의 `Z`를 `X - Y`로
-- 바꾸면 (6)을 얻는다.
--  - Finally, we verify that (2) implies (3) and (5) implies (6). Both of
--    these implications crucially depend on the ordering of `X` and `Y`
--    obtained from the guard. For instance, knowing that `X ≤ Y` ensures
--    that subtracting `X` from `Y` and then adding back `X` produces `Y`,
--    as required by the first disjunct of (3). Similarly, knowing that
--    `¬ (X ≤ Y)` ensures that subtracting `Y` from `X` and then adding
--    back `Y` produces `X`, as needed by the second disjunct of (6). Note
--    that `n - m + m = n` does *not* hold for arbitrary natural numbers
--    `n` and `m` (for example, [3 - 5 + 5 = 5]).
-- - 마지막으로 (2)가 (3)을, (5)가 (6)을 함의하는지 확인한다. 두 경우 모두 분기 조건에서 얻은 `X`와
-- `Y`의 대소 관계가 중요하다. `X ≤ Y`이면 `Y`에서 `X`를 빼고 다시 `X`를 더한 결과가 `Y`이므로
-- (3)의 첫 번째 선택지가 참이다. 마찬가지로 `¬ (X ≤ Y)`이면 `X`에서 `Y`를 빼고 다시 `Y`를 더한
-- 결과가 `X`이므로 (6)의 두 번째 선택지가 참이다. 자연수 `n`과 `m`에 대해 `n - m + m = n`이 항상
-- 성립하는 것은 아니다. 예를 들어 [3 - 5 + 5 = 5]다.

--  ### Exercise (2 stars): if_minus_plus_reloaded (Optional, Manually graded) ⭐⭐
-- ### 연습문제(별 2개): if_minus_plus_reloaded (선택, 수동 채점) ⭐⭐

--  N.b.: Although this exercise is marked optional, it is an excellent
--  warm-up for the (non-optional) `if_minus_plus_correct` exercise below!
-- 선택 문제지만, 뒤에 나오는 필수 문제 `if_minus_plus_correct`를 풀기 전에 연습하기 좋다.
--
--  Fill in valid decorations for the following program:
-- 다음 프로그램의 빈칸에 올바른 단언문을 채워 보자.
--
--      {{ True }}
--        if X ≤ Y then
--                  {{                         }} ↠
--                  {{                         }}
--          Z := Y - X
--                  {{                         }}
--        else
--                  {{                         }} ↠
--                  {{                         }}
--          Y := X + Z
--                  {{                         }}
--        end
--      {{ Y = X + Z }}
--
--  Briefly justify each use of `↠`.
-- 각 `↠`가 성립하는 이유를 짧게 설명하라.


-- (** ** Example: Reduce to Zero *)
-- ** 예제: 값을 0까지 줄이기
--
-- (** Here is a [while] loop that is so simple that [True] suffices
--     as a loop invariant.
-- 다음 [while] 루프는 [True]만으로도 루프 불변식이 충분하다.
--
--         (1)    {{ True }}
--                  while X <> 0 do
--         (2)                  {{ True /\ X <> 0 }} ->>
--         (3)                  {{ True }}
--                    X := X - 1
--         (4)                  {{ True }}
--                  end
--         (5)    {{ True /\ ~(X <> 0) }} ->>
--         (6)    {{ X = 0 }}
--
--    The decorations can be constructed as follows:
-- 단언문은 다음 순서로 작성한다.
--
--      - Start with the outer precondition (1) and postcondition (6).
-- - 프로그램 전체의 사전조건 (1)과 사후조건 (6)에서 시작한다.
--
--      - Following the format dictated by the [hoare_while] rule, we copy
-- - [hoare_while] 규칙의 형태에 맞춰 다음과 같이 불변식을 복사한다.
--        (1) to (4). We conjoin (1) with the guard to obtain (2). We also
--        conjoin (1) with the negation of the guard to obtain (5).
-- (1)을 (4)에 그대로 옮긴다. (1)과 루프 조건의 논리곱이 (2)이고, (1)과 루프 조건의 부정의 논리곱이
-- (5)다.
--
--      - Because the final postcondition (6) does not syntactically match (5),
--        we add an implication between them.
-- - 최종 사후조건 (6)은 (5)와 구문상 다르므로 둘 사이에 함의 표시를 넣는다.
--
--      - Using the assignment rule with assertion (4), we trivially substitute
--        and obtain assertion (3).
-- - (4)에 대입 규칙을 적용해 치환하면 바로 (3)을 얻는다.
--
--      - We add the implication between (2) and (3).
-- - (2)와 (3) 사이에도 함의 표시를 넣는다.
--
--    Finally we check that the implications do hold; both are trivial. *)
-- 마지막으로 두 함의가 실제로 성립하는지 확인한다. 둘 다 바로 알 수 있다.
--
-- (* ================================================================= *)

--  ### Example: Reduce to Zero
-- ### 예제: 값을 0까지 줄이기

--  Here is a `while` loop that is so simple that `True` suffices as a loop
--  invariant.
-- 다음 `while` 루프는 `True`만으로도 루프 불변식이 충분하다.
--
--      (1)    {{ True }}
--               while X ≠ 0 do
--      (2)                  {{ True ∧ X ≠ 0 }} ↠
--      (3)                  {{ True }}
--                 X := X - 1
--      (4)                  {{ True }}
--               end
--      (5)    {{ True ∧ ¬(X ≠ 0) }} ↠
--      (6)    {{ X = 0 }}
--
--  The decorations can be constructed as follows:
-- 단언문은 다음 순서로 작성한다.
--  - Start with the outer precondition (1) and postcondition (6).
-- - 프로그램 전체의 사전조건 (1)과 사후조건 (6)에서 시작한다.
--  - Following the format dictated by the `hoare_while` rule, we copy (1)
--    to (4). We conjoin (1) with the guard to obtain (2). We also conjoin
-- - `hoare_while` 규칙에 맞춰 (1)을 (4)에 그대로 옮긴다. (1)과 루프 조건의 논리곱이 (2)다. 또
--    (1) with the negation of the guard to obtain (5).
-- (1)과 루프 조건의 부정의 논리곱이 (5)다.
--  - Because the final postcondition (6) does not syntactically match (5),
--    we add an implication between them.
-- - 최종 사후조건 (6)은 (5)와 구문상 다르므로 둘 사이에 함의 표시를 넣는다.
--  - Using the assignment rule with assertion (4), we trivially substitute
--    and obtain assertion (3).
-- - (4)에 대입 규칙을 적용해 치환하면 바로 (3)을 얻는다.
--  - We add the implication between (2) and (3).
-- - (2)와 (3) 사이에도 함의 표시를 넣는다.
--
--  Finally we check that the implications do hold; both are trivial.
-- 마지막으로 두 함의가 실제로 성립하는지 확인한다. 둘 다 바로 알 수 있다.


-- (** ** Example: Division *)
-- ** 예제: 나눗셈
--
-- (** Let's do one more example of simple reasoning about a loop.
-- 루프를 간단히 검증하는 예를 하나 더 보자.
--
--     The following Imp program calculates the integer quotient and
--     remainder of parameters [m] and [n].
-- 다음 Imp 프로그램은 매개변수 [m]을 [n]으로 나눈 정수 몫과 나머지를 계산한다.
--
--        X := m;
--        Y := 0;
--        while n <= X do
--          X := X - n;
--          Y := Y + 1
--        end;
--
--     If we replace [m] and [n] by concrete numbers and execute the program, it
--     will terminate with the variable [X] set to the remainder when [m]
--     is divided by [n] and [Y] set to the quotient. *)
-- [m]과 [n]에 구체적인 수를 넣고 실행하면, 프로그램이 종료될 때 [X]에는 [m]을 [n]으로 나눈
-- 나머지가, [Y]에는 몫이 들어 있다.
--
-- (** In order to give a specification to this program we need to
--     remember that dividing [m] by [n] produces a remainder [X] and a
--     quotient [Y] such that [n * Y + X = m /\ X < n].
-- 이 프로그램의 명세를 쓰려면 [m]을 [n]으로 나눈 나머지 [X]와 몫 [Y]가 [n * Y + X = m /\ X < n]을
-- 만족한다는 점을 떠올리면 된다.
--
--     It turns out that we get lucky with this program and don't have to
--     think very hard about the loop invariant: the loop invariant is just
--     the first conjunct, [n * Y + X = m], and we can use this to
--     decorate the program.
-- 이 예에서는 불변식을 쉽게 찾을 수 있다. 첫 번째 조건 [n * Y + X = m]이 바로 루프 불변식이므로,
-- 이를 기준으로 단언문을 채우면 된다.
--
--       (1)  {{ True }} ->>
--       (2)  {{ n * 0 + m = m }}
--              X := m;
--       (3)                     {{ n * 0 + X = m }}
--              Y := 0;
--       (4)                     {{ n * Y + X = m }}
--              while n <= X do
--       (5)                     {{ n * Y + X = m /\ n <= X }} ->>
--       (6)                     {{ n * (Y + 1) + (X - n) = m }}
--                X := X - n;
--       (7)                     {{ n * (Y + 1) + X = m }}
--                Y := Y + 1
--       (8)                     {{ n * Y + X = m }}
--              end
--       (9)  {{ n * Y + X = m /\ ~ (n <= X) }} ->>
--      (10)  {{ n * Y + X = m /\ X < n }}
--
--     Assertions (4), (5), (8), and (9) are derived mechanically from
--     the loop invariant and the loop's guard.  Assertions (8), (7), and (6)
--     are derived using the assignment rule going backwards from (8)
--     to (6).  Assertions (4), (3), and (2) are again backwards
--     applications of the assignment rule.
-- (4), (5), (8), (9)는 불변식과 루프 조건에서 기계적으로 얻는다. (8)에서 대입 규칙을 거꾸로
-- 적용하면 (7)을 거쳐 (6)에 이른다. (4)에서 (3), (2)로 올라갈 때도 같은 규칙을 쓴다.
--
--     Now that we've decorated the program it only remains to check that
--     the uses of the consequence rule are correct -- i.e., that (1)
--     implies (2), that (5) implies (6), and that (9) implies (10). This
--     is indeed the case:
-- 단언문을 다 채웠으니 귀결 규칙을 적용한 곳만 확인하면 된다. (1)이 (2)를, (5)가 (6)을, (9)가
-- (10)을 함의하는 이유는 다음과 같다.
--       - (1) ->> (2):  trivial, by algebra.
-- - (1) ->> (2): 간단한 대수 계산으로 성립한다.
--       - (5) ->> (6):  because [n <= X], we are guaranteed that the
--         subtraction in (6) does not get zero-truncated.  We can
--         therefore rewrite (6) as [n * Y + n + X - n] and cancel the
--         [n]s, which results in the left conjunct of (5).
-- - (5) ->> (6): [n <= X]이므로 (6)의 뺄셈에서 음수가 0으로 잘릴 일이 없다. 따라서 (6)의 왼쪽을
-- [n * Y + n + X - n]으로 다시 써서 [n]을 소거하면 (5)의 첫 번째 등식을 얻는다.
--       - (9) ->> (10):  if [~ (n <= X)] then [X < n].  That's
--         straightforward from high-school algebra.
--     So, we have a valid decorated program. *)
-- - (9) ->> (10): [~ (n <= X)]이면 [X < n]이다. 기본적인 대소 관계만으로 확인할 수 있으므로 이
-- 프로그램에 붙인 단언문은 모두 타당하다.
--
-- (* ================================================================= *)

--  ### Example: Division
-- ### 예제: 나눗셈

--  Let's do one more example of simple reasoning about a loop.
-- 루프를 간단히 검증하는 예를 하나 더 보자.
--
--  The following Imp program calculates the integer quotient and remainder
--  of parameters `m` and `n`.
-- 다음 Imp 프로그램은 매개변수 `m`을 `n`으로 나눈 정수 몫과 나머지를 계산한다.
--
--      X := m;
--      Y := 0;
--      while n ≤ X do
--        X := X - n;
--        Y := Y + 1
--      end;
--
--  If we replace `m` and `n` by concrete numbers and execute the program,
--  it will terminate with the variable `X` set to the remainder when `m`
--  is divided by `n` and `Y` set to the quotient.
-- `m`과 `n`에 구체적인 수를 넣고 실행하면, 프로그램이 종료될 때 `X`에는 `m`을 `n`으로 나눈
-- 나머지가, `Y`에는 몫이 들어 있다.
--
--  In order to give a specification to this program we need to remember
--  that dividing `m` by `n` produces a remainder `X` and a quotient `Y`
--  such that `n * Y + X = m ∧ X < n`.
-- 이 프로그램의 명세를 쓰려면 `m`을 `n`으로 나눈 나머지 `X`와 몫 `Y`가 `n * Y + X = m ∧ X < n`을
-- 만족한다는 점을 떠올리면 된다.
--
--  It turns out that we get lucky with this program and don't have to
--  think very hard about the loop invariant: the loop invariant is just
--  the first conjunct, `n * Y + X = m`, and we can use this to decorate
--  the program.
-- 이 예에서는 불변식을 쉽게 찾을 수 있다. 첫 번째 조건 `n * Y + X = m`이 바로 루프 불변식이므로,
-- 이를 기준으로 단언문을 채우면 된다.
--
--       (1)  {{ True }} ↠
--       (2)  {{ n * 0 + m = m }}
--              X := m;
--       (3)                     {{ n * 0 + X = m }}
--              Y := 0;
--       (4)                     {{ n * Y + X = m }}
--              while n ≤ X do
--       (5)                     {{ n * Y + X = m ∧ n ≤ X }} ↠
--       (6)                     {{ n * (Y + 1) + (X - n) = m }}
--                X := X - n;
--       (7)                     {{ n * (Y + 1) + X = m }}
--                Y := Y + 1
--       (8)                     {{ n * Y + X = m }}
--              end
--       (9)  {{ n * Y + X = m ∧ ¬ (n ≤ X) }} ↠
--      (10)  {{ n * Y + X = m ∧ X < n }}
--
--  Assertions (4), (5), (8), and (9) are derived mechanically from the
--  loop invariant and the loop's guard. Assertions (8), (7), and (6) are
--  derived using the assignment rule going backwards from (8) to (6).
--  Assertions (4), (3), and (2) are again backwards applications of the
--  assignment rule.
-- (4), (5), (8), (9)는 불변식과 루프 조건에서 기계적으로 얻는다. (8)에서 대입 규칙을 거꾸로
-- 적용하면 (7)을 거쳐 (6)에 이른다. (4)에서 (3), (2)로 올라갈 때도 같은 규칙을 쓴다.
--
--  Now that we've decorated the program it only remains to check that the
--  uses of the consequence rule are correct — i.e., that (1) implies (2),
--  that (5) implies (6), and that (9) implies (10). This is indeed the
--  case:
-- 단언문을 다 채웠으니 귀결 규칙을 적용한 곳만 확인하면 된다. (1)이 (2)를, (5)가 (6)을, (9)가
-- (10)을 함의하는 이유는 다음과 같다.
--  - (1) ↠ (2): trivial, by algebra.
-- - (1) ->> (2): 간단한 대수 계산으로 성립한다.
--  - (5) ↠ (6): because `n ≤ X`, we are guaranteed that the subtraction in
-- - (5) ↠ (6): `n ≤ X`이므로
--    (6) does not get zero-truncated. We can therefore rewrite (6) as
--    `n * Y + n + X - n` and cancel the `n`s, which results in the left
--    conjunct of (5).
-- (6)의 뺄셈에서 음수가 0으로 잘리지 않는다. 따라서 (6)의 왼쪽을 `n * Y + n + X - n`으로 다시 쓰고
-- `n`을 소거하면 (5)의 첫 번째 등식을 얻는다.
--  - (9) ↠ (10): if `¬ (n ≤ X)` then `X < n`. That's straightforward from
--    high-school algebra. So, we have a valid decorated program.
-- - (9) ->> (10): `¬ (n ≤ X)`이면 `X < n`이다. 기본적인 대소 관계만으로 확인할 수 있으므로 이
-- 프로그램에 붙인 단언문은 모두 타당하다.


-- (** ** From Decorated Programs to Formal Proofs *)
-- ** 단언문을 붙인 프로그램에서 형식 증명으로
--
-- (** From an informal proof in the form of a decorated program, it is
--     "easy in principle" to read off a formal proof using the Rocq
--     theorems corresponding to the Hoare Logic rules, but these proofs
--     can be a bit long and fiddly. *)
-- 단언문으로 기록한 비형식 증명에서 호어 논리 규칙에 대응하는 Rocq 정리를 따라가면 원칙적으로 형식
-- 증명을 쉽게 얻을 수 있다. 다만 실제로 쓰다 보면 증명이 길어지고 손이 많이 간다.
--
-- (** Note that we do _not_ unfold the definition of [valid_hoare_triple]
--     anywhere in this proof: the point of the game we're playing now
--     is to use the Hoare rules as a self-contained logic for reasoning
--     about programs. *)
-- 이 증명에서는 [valid_hoare_triple]의 정의를 한 번도 펼치지 않는다. 이제는 호어 규칙만으로
-- 프로그램에 관해 추론하는 것이 목표이기 때문이다.
--
-- (** For example... *)
-- 다음 예를 보자.
-- Definition reduce_to_zero : com :=
--   <{ while X <> 0 do
--        X := X - 1
--      end }>.
--
-- Theorem reduce_to_zero_correct' :
--   {{True}}
--     reduce_to_zero
--   {{X = 0}}.
-- Proof.
--   unfold reduce_to_zero.
--   (* First we need to transform the postcondition so
--      that hoare_while will apply. *)
-- 먼저 hoare_while을 적용할 수 있도록 사후조건을 바꾼다.
--   eapply hoare_consequence_post.
--   - apply hoare_while.
--     + (* Loop body preserves loop invariant *)
-- 루프 본문이 불변식을 보존한다.
--       (* Massage precondition so [hoare_asgn] applies *)
-- [hoare_asgn]을 적용할 수 있도록 사전조건을 바꾼다.
--       eapply hoare_consequence_pre.
--       * apply hoare_asgn.
--       * (* Proving trivial implication (2) ->> (3) *)
--         unfold assertion_sub, "->>". simpl. intros.
--         exact I.
--   - (* Loop invariant and negated guard imply post *)
-- 루프 불변식과 루프 조건의 부정으로부터 사후조건이 따라온다.
--     intros st [Inv GuardFalse].
--     simpl in *.
--     destruct (eqb_spec (st X) 0); lia.
-- Qed.
--
-- (** In [Hoare] we introduced a series of tactics named
--     [assertion_auto] to automate proofs involving assertions.
-- [Hoare] 장에서는 단언문을 다루는 증명을 자동화하기 위해 [assertion_auto]라는 이름의 전술을
-- 단계별로 만들었다.
--
--     The following declaration introduces a more sophisticated tactic
--     that will help with proving assertions throughout the rest of this
--     chapter.  You don't need to understand the details, but briefly:
--     it uses [split] repeatedly to turn all the conjunctions into
--     separate subgoals, tries to use several theorems about booleans
--     and (in)equalities, then uses [eauto] and [lia] to finish off as
--     many subgoals as possible. What's left after [verify_assertion] does
--     its thing should be just the "interesting parts" of the proof
--     (which, if we're lucky, might be nothing at all!). *)
-- 다음 선언에서는 이 장에서 단언문을 증명할 때 쓸 전술을 한 단계 더 발전시킨다. 세부 구현을 모두
-- 이해할 필요는 없다. 먼저 [split]을 반복해 논리곱을 각각의 하위 목표로 나누고, 불리언과
-- 등식·부등식에 관한 정리들을 적용해 본다. 그런 다음 [eauto]와 [lia]로 가능한 하위 목표를 모두
-- 해결한다. [verify_assertion]이 끝나면 직접 생각해야 할 부분만 남는다. 운이 좋으면 아무것도 남지
-- 않는다.
--
-- Ltac verify_assertion :=
--   repeat split;
--   simpl;
--   unfold assert_implies;
--   unfold bassertion in *; unfold beval in *; unfold aeval in *;
--   unfold assertion_sub; intros;
--   repeat (simpl in *;
--           rewrite t_update_eq ||
--           (try rewrite t_update_neq;
--           [| (intro X; inversion X; fail)]));
--   simpl in *;
--   repeat match goal with [H : _ /\ _ |- _] =>
--                          destruct H end;
--   repeat match goal with
--   | |- context [ ?X =? ?Y] => destruct (eqb_spec X Y)
--   | |- context [ ?X <? ?Y] => destruct (ltb_spec0 X Y)
--   | |- context [ ?X <=? ?Y] => destruct (leb_spec0 X Y)
--   | H: context [ ?X =? ?Y] |- _ => destruct (eqb_spec X Y)
--   | H: context [ ?X <? ?Y] |- _ => destruct (ltb_spec0 X Y)
--   | H: context [ ?X <=? ?Y] |- _ => destruct (leb_spec0 X Y)
--     end;
--   subst;
--   try eauto;
--   try lia.
--
-- (** This makes it pretty easy to verify [reduce_to_zero]: *)
-- 이 전술을 쓰면 [reduce_to_zero]도 쉽게 검증할 수 있다.
--
-- Theorem reduce_to_zero_correct''' :
--   {{True}}
--     reduce_to_zero
--   {{X = 0}}.
-- Proof.
--   unfold reduce_to_zero.
--   eapply hoare_consequence_post.
--   - apply hoare_while.
--     + eapply hoare_consequence_pre.
--       * apply hoare_asgn.
--       * verify_assertion.
--   - verify_assertion.
-- Qed.
--
-- (** This example shows that it is conceptually straightforward to read
--     off the main elements of a formal proof from a decorated program.
--     Indeed, the process is so straightforward that it can be
--     automated, as we will see next. *)
-- 이 예에서 보듯이 단언문이 붙어 있으면 형식 증명의 주요 단계를 프로그램에서 곧바로 읽어 낼 수
-- 있다. 다음 절에서는 이 과정까지 자동화한다.
--
-- (* ################################################################# *)

--  ### From Decorated Programs to Formal Proofs
-- ### 단언문을 붙인 프로그램에서 형식 증명으로

--  From an informal proof in the form of a decorated program, it is "easy
--  in principle" to read off a formal proof using the Lean theorems
--  corresponding to the Hoare Logic rules, but these proofs can be a bit
--  long and fiddly.
-- 단언문으로 기록한 비형식 증명에서 호어 논리 규칙에 대응하는 Lean 정리를 따라가면 원칙적으로 형식
-- 증명을 쉽게 얻을 수 있다. 다만 실제로 쓰다 보면 증명이 길어지고 손이 많이 간다.
--
--  Note that we do *not* unfold the definition of `ValidHoareTriple`
--  anywhere in this proof: the point of the game we're playing now is to
--  use the Hoare rules as a self-contained logic for reasoning about
--  programs.
-- 이 증명에서는 `ValidHoareTriple`의 정의를 한 번도 펼치지 않는다. 이제는 호어 규칙만으로
-- 프로그램에 관해 추론하는 것이 목표이기 때문이다.
--
--  For example...
-- 다음 예를 보자.

def reduceToZero : Com :=
  imp {
    while (X ≠ 0) {
      X := X - 1
    }
  }

theorem reduce_to_zero_correct' :
    {{ True }} reduceToZero {{ X = 0 }} := by
  -- First put the postcondition into the form expected by
  -- the while rule.
-- 먼저 사후조건을 while 규칙에 맞는 형태로 바꾼다.
  apply hoare_consequence_post
  -- We use the fact that after the `while` loop,
  -- the loops condition must not hold.
-- `while` 루프가 끝나면 루프 조건이 거짓이라는 사실을 사용한다.
  · apply hoare_while
    -- Trivial postcondition: we just need to prove `True`
-- 사후조건은 간단하다. `True`만 증명하면 된다.
    · apply hoare_post_true; simp
    -- Our precondition that `X ≠ 0` cannot hold is
    -- exactly what we need to prove `X = 0`.
-- 사전조건에서 `X ≠ 0`이 성립하지 않는다고 했으므로, 바로 `X = 0`을 얻는다.
  · simp
    intros _ h; assumption

--  In Hoare we introduced a series of tactics named `assertion_auto` to
--  automate proofs involving assertions.
-- Hoare 장에서는 단언문이 등장하는 증명을 자동화하려고 `assertion_auto`라는 이름의 전술을 단계별로
-- 만들었다.
--
--  The following declaration introduces a more sophisticated tactic that
--  will help with proving assertions throughout the rest of this chapter.
--  You don't need to understand the details, but briefly: it introduces
--  the available hypotheses, simplifies assertions, maps, and arithmetic
--  expressions, and then asks `lia` to solve linear arithmetic goals.
--  What's left after `verify_assertion` does its work should be just the
--  "interesting parts" of the proof (which, if we're lucky, will be
--  nothing at all!).
-- 다음은 이 장의 나머지 증명에서 단언문을 다룰 전술이다. 세부 구현을 모두 이해할 필요는 없다. 먼저
-- 사용할 수 있는 가설을 도입하고 단언문, 맵, 산술식을 단순화한다. 그런 다음 선형 산술 목표를 `lia`에
-- 맡긴다. `verify_assertion`이 끝나면 직접 생각해야 할 부분만 남는다. 운이 좋으면 아무것도 남지
-- 않는다.

macro "verify_assertion" : tactic =>
  `(tactic| assertion_auto)

--  This makes it pretty easy to verify `reduce_to_zero`:
-- 이 전술을 쓰면 `reduce_to_zero`도 쉽게 검증할 수 있다.

theorem reduce_to_zero_correct''' :
    {{ True }} reduceToZero {{ X = 0 }} := by
  apply hoare_consequence_post
  apply hoare_while
  all_goals verify_assertion

--  This example shows that it is conceptually straightforward to read off
--  the main elements of a formal proof from a decorated program. Indeed,
--  the process is so straightforward that it can be automated, as we will
--  see next.
-- 이 예에서 보듯이 단언문이 붙어 있으면 형식 증명의 주요 단계를 프로그램에서 곧바로 읽어 낼 수
-- 있다. 다음 절에서는 이 과정까지 자동화한다.


-- (** * Formal Decorated Programs *)
-- * 단언문을 붙인 프로그램의 형식화
--
-- (** Our informal conventions for decorated programs amount to a
--     way of "displaying" Hoare triples, in which commands are annotated
--     with enough embedded assertions that checking the validity of a
--     triple is reduced to simple logical and algebraic calculations
--     showing that some assertions imply others.
-- 지금까지 쓴 표기법은 호어 트리플을 프로그램 위에 드러내는 방법이다. 명령 사이에 단언문을 충분히
-- 넣어 두면, 트리플의 타당성을 확인하는 일은 몇 가지 논리·대수 계산으로 한 단언문이 다른 단언문을
-- 함의함을 보이는 일로 줄어든다.
--
--     In this section, we show that this presentation style can be made
--     completely formal -- and indeed that checking the validity of
--     decorated programs can be largely automated.  *)
-- 이 절에서는 이 표기법 자체를 형식화하고, 프로그램에 붙인 단언문이 타당한지 확인하는 일도 대부분
-- 자동화할 수 있음을 보인다.
--
-- (* ================================================================= *)

--  ## Formal Decorated Programs
-- ## 단언문을 붙인 프로그램의 형식화

--  Our informal conventions for decorated programs amount to a way of
--  "displaying" Hoare triples, in which commands are annotated with enough
--  embedded assertions that checking the validity of a triple is reduced
--  to simple logical and algebraic calculations showing that some
--  assertions imply others.
-- 지금까지 쓴 표기법은 호어 트리플을 프로그램 위에 드러내는 방법이다. 명령 사이에 단언문을 충분히
-- 넣어 두면, 트리플의 타당성을 확인하는 일은 몇 가지 논리·대수 계산으로 한 단언문이 다른 단언문을
-- 함의함을 보이는 일로 줄어든다.
--
--  In this section, we show that this presentation style can be made
--  completely formal — and indeed that checking the validity of decorated
--  programs can be largely automated.
-- 이 절에서는 이 표기법 자체를 형식화하고, 프로그램에 붙인 단언문이 타당한지 확인하는 일도 대부분
-- 자동화할 수 있음을 보인다.


-- (** ** Syntax *)
-- ** 구문
--
-- (** The first thing we need to do is to formalize a variant of the
--     syntax of Imp commands that includes embedded assertions, which
--     we'll call "decorations."  We call the new commands _decorated
--     commands_, or [dcom]s.
-- 먼저 Imp 명령의 구문을 확장해 단언문을 안에 넣을 수 있게 한다. 이 단언문을 주석이라고 부르고,
-- 주석을 붙인 새 명령을 [dcom]이라고 부른다.
--
--     The choice of exactly where to put assertions in the definition of
--     [dcom] is a bit subtle.  The simplest thing to do would be to
--     annotate every [dcom] with a precondition and postcondition --
--     something like this... *)
-- [dcom]을 정의할 때 단언문을 어디에 넣을지는 조금 생각해 볼 문제다. 가장 간단한 방법은 다음처럼
-- 모든 [dcom]에 사전조건과 사후조건을 하나씩 붙이는 것이다.
--
-- Module DComFirstTry.
--
-- Inductive dcom : Type :=
-- | DCSkip (P : Assertion)
--   (* {{ P }} skip {{ P }} *)
-- | DCSeq (P : Assertion) (d1 : dcom) (Q : Assertion)
--         (d2 : dcom) (R : Assertion)
--   (* {{ P }} d1 {{Q}}; d2 {{ R }} *)
-- | DCAsgn (X : string) (a : aexp) (Q : Assertion)
--   (* etc. *)
-- | DCIf (P : Assertion) (b : bexp) (P1 : Assertion) (d1 : dcom)
--        (P2 : Assertion) (d2 : dcom) (Q : Assertion)
-- | DCWhile (P : Assertion) (b : bexp)
--           (P1 : Assertion) (d : dcom) (P2 : Assertion)
--           (Q : Assertion)
-- | DCPre (P : Assertion) (d : dcom)
-- | DCPost (d : dcom) (Q : Assertion).
--
-- End DComFirstTry.
--
-- (** But this would result in _very_ verbose decorated programs with a
--     lot of repeated annotations: a simple program like
--     [skip;skip] would be decorated like this,
-- 하지만 이러면 같은 단언문이 반복되어 프로그램이 지나치게 길어진다. 간단한 [skip;skip]조차
-- 다음처럼 써야 한다.
--
--         {{P}} ({{P}} skip {{P}}) ; ({{P}} skip {{P}}) {{P}}
--
--     with pre- and post-conditions around each [skip], plus identical
--     pre- and post-conditions on the semicolon! *)
-- 각 [skip] 앞뒤에 사전조건과 사후조건을 쓰고, 세미콜론 앞뒤에도 같은 조건을 다시 쓰게 된다.
--
-- (** In other words, we don't want both preconditions and
--     postconditions on each command, because a sequence of two commands
--     would contain redundant decorations--the postcondition of the
--     first likely being the same as the precondition of the second.
-- 두 명령을 차례로 실행할 때 첫 번째 명령의 사후조건은 대개 두 번째 명령의 사전조건과 같다. 따라서
-- 모든 명령에 양쪽 조건을 다 쓰면 같은 단언문이 중복된다.
--
--     Instead, our formal syntax of decorated commands will omit
--     preconditions whenever possible and embed just postconditions. *)
-- 이 중복을 피하기 위해 형식 구문에서는 될 수 있는 한 사전조건을 생략하고 사후조건만 명령에
-- 넣는다.
--
-- (** - The [skip] command, for example, is decorated only with its
--       postcondition
-- - 예를 들어 [skip]에는 다음처럼 사후조건만 붙인다.
--
--       skip {{ Q }}
--
--       on the assumption that the precondition will be provided by
--       somebody else.
-- 사전조건은 이 명령이 쓰이는 문맥에서 제공한다고 가정한다.
--
--       We carry the same assumption through the other syntactic forms:
--       each decorated command is assumed to carry its own postcondition
--       within itself but take its precondition from its context in
--       which it is used. *)
-- 다른 구문도 마찬가지다. 각 명령은 자신의 사후조건을 갖고, 사전조건은 그 명령이 놓인 문맥에서
-- 받는다.
--
-- (** - Sequences [d1 ; d2] need no additional decorations.
-- - 순차 실행 [d1 ; d2]에는 단언문을 더 붙일 필요가 없다.
--
--       Why?
-- 왜 그럴까?
--
--       Because inside [d2] there will be a postcondition, which also
--       serves as the postcondition of [d1;d2].
-- [d2]에 이미 들어 있는 사후조건이 [d1;d2] 전체의 사후조건이기 때문이다.
--
--       Similarly, inside [d1] there will also be a postcondition, which
--       additionally serves as the _precondition_ for [d2]. *)
-- 마찬가지로 [d1]에 들어 있는 사후조건이 [d2]의 사전조건도 겸한다.
--
-- (** - An assignment [X := a] is decorated only with its postcondition:
-- - 대입문 [X := a]에는 사후조건만 붙인다.
--
--       X := a {{ Q }}
-- *)
--
-- (** - A conditional [if b then d1 else d2] is decorated with a
--       postcondition for the entire statement, as well as preconditions
--       for each branch:
-- - 조건문 [if b then d1 else d2]에는 명령 전체의 사후조건과 각 분기의 사전조건을 붙인다.
--
--       if b then {{ P1 }} d1 else {{ P2 }} d2 end {{ Q }}
-- *)
--
-- (** - A loop [while b do d end] is decorated with its final
--       postcondition plus a precondition for the body:
-- - 루프 [while b do d end]에는 최종 사후조건과 본문의 사전조건을 붙인다.
--
--       while b do {{ P }} d end {{ Q }}
--
--       The postcondition embedded in [d] serves as the loop invariant. *)
-- [d]에 들어 있는 사후조건이 루프 불변식이 된다.
--
-- (** - Implications [->>] can be added as decorations either for a
--       precondition...
-- - 함의 [->>]는 다음처럼 사전조건에 붙일 수 있다.
--
--       ->> {{ P }} d
--
--       ...or for a postcondition:
-- 사후조건에도 붙일 수 있다.
--
--       d ->> {{ Q }}
--
--       The former is waiting for another precondition to be supplied by
--       the context; the latter relies on the postcondition already
--       embedded in [d]. *)
-- 앞의 경우에는 문맥이 제공할 사전조건이 하나 더 필요하다. 뒤의 경우에는 [d]에 이미 들어 있는
-- 사후조건을 사용한다.
--
-- (** Putting this all together gives us the formal syntax of decorated
--     commands: *)
-- 이를 모두 모으면 단언문을 붙인 명령의 형식 구문은 다음과 같다.
--
-- Inductive dcom : Type :=
-- | DCSkip (Q : Assertion)
--   (* skip {{ Q }} *)
-- | DCSeq (d1 d2 : dcom)
--   (* d1 ; d2 *)
-- | DCAsgn (X : string) (a : aexp) (Q : Assertion)
--   (* X := a {{ Q }} *)
-- | DCIf (b : bexp) (P1 : Assertion) (d1 : dcom)
--        (P2 : Assertion) (d2 : dcom) (Q : Assertion)
--   (* if b then {{ P1 }} d1 else {{ P2 }} d2 end {{ Q }} *)
-- | DCWhile (b : bexp) (P : Assertion) (d : dcom)
--           (Q : Assertion)
--   (* while b do {{ P }} d end {{ Q }} *)
-- | DCPre (P : Assertion) (d : dcom)
--   (* ->> {{ P }} d *)
-- | DCPost (d : dcom) (Q : Assertion)
--   (* d ->> {{ Q }} *).
--
-- (** To provide the initial precondition that goes at the very top of a
--     decorated program, we introduce a new type [decorated]: *)
-- 프로그램 맨 앞에 올 최초의 사전조건까지 담기 위해 [decorated]라는 타입을 도입한다.
--
-- Inductive decorated : Type :=
--   | Decorated : Assertion -> dcom -> decorated.
--
-- (** To avoid clashing with the existing [Notation]s for ordinary
--     commands, we introduce these notations in a new grammar scope
--     called [dcom]. *)
-- 일반 명령에 쓰는 기존 [Notation]과 충돌하지 않도록 새 표기는 [dcom]이라는 별도의 문법 범위에
-- 둔다.
--
-- Declare Scope dcom_scope.
-- Notation "'skip' '{{' P '}}'" := (DCSkip P)
--   (in custom com at level 0,
--     P custom assn at level 99,
--     format "'[v' 'skip' '/' '{{' P '}}' ']'") : dcom_scope.
-- Notation "l ':=' a '{{' P '}}'" := (DCAsgn l a P)
--   (in custom com at level 0,
--     l constr at level 0,
--     a custom com at level 85,
--     P custom assn at level 99,
--     no associativity,
--     format "'[v' l  ':='  a '/' '{{'  P  '}}' ']'") : dcom_scope.
-- Notation "'while' b 'do' '{{' Pbody '}}' d 'end' '{{' Ppost '}}'" := (DCWhile b Pbody d Ppost)
--   (in custom com at level 89,
--     b custom com at level 99,
--     Pbody custom assn at level 99,
--     Ppost custom assn at level 99,
--     format "'[v' 'while'  b  'do' '/  ' '{{' Pbody '}}' '/  ' d '/' 'end' '/' '{{' Ppost '}}' ']'") : dcom_scope.
-- Notation "'if' b 'then' {{ P1 }} d1 'else' {{ P2 }} d2 'end' {{ Q }}" := (DCIf b P1 d1 P2 d2 Q)
--   (in custom com at level 89,
--     b custom com at level 99,
--     P1 custom assn at level 99,
--     P2 custom assn at level 99,
--     Q custom assn at level 99,
--     format "'[v' 'if'  b  'then' '/  ' '{{' P1 '}}' '/  ' d1 '/' 'else' '/  ' '{{' P2 '}}' '/  ' d2 '/' 'end' '/' '{{' Q '}}' ']'"): dcom_scope.
-- Notation "'->>' {{ P }} d"
--       := (DCPre P d)
--           (in custom com at level 12, right associativity, P custom assn at level 99)
--           : dcom_scope.
-- Notation "d '->>' {{ P }}"
--       := (DCPost d P)
--            (in custom com at level 10, right associativity, P custom assn at level 99)
--            : dcom_scope.
-- Notation "x ; y" := (DCSeq x y)
--   (in custom com at level 90,
--     right associativity,
--     format "'[v' x ; '/' y ']'") : dcom_scope.
-- Notation "{{ P }} d" := (Decorated P d)
--   (in custom com at level 91,
--     P custom assn at level 99,
--     format "'[v' '{{'  P  '}}' '/' d ']'"): dcom_scope.
--
-- Local Open Scope dcom_scope.
--
-- Example dec0 : dcom :=
--   <{ skip {{ True }} }>.
-- Example dec1 : dcom :=
--   <{ while true do {{ True }} skip {{ True }} end {{ True }} }>.
--
-- (** Recall that you can [Set Printing All] to see how all that
--     notation is desugared. *)
-- [Set Printing All]을 사용하면 이 표기들을 모두 풀어 쓴 형태를 볼 수 있다.
-- Set Printing All.
-- Print dec1.
-- Unset Printing All.
--
-- (** An example [decorated] program that decrements [X] to [0]: *)
-- 다음은 [X]를 [0]까지 감소시키는 [decorated] 프로그램이다.
--
-- Example dec_while : decorated :=
--   <{
--   {{ True }}
--     while X <> 0
--     do
--                  {{ True /\ (X <> 0) }}
--       X := X - 1
--                  {{ True }}
--     end
--   {{ True /\  X = 0}} ->>
--   {{ X = 0 }} }>.
--
-- (** It is easy to go from a [dcom] to a [com] by erasing all
--     annotations. *)
-- [dcom]에서 단언문을 모두 지우면 원래의 [com]을 쉽게 얻을 수 있다.
--
-- Fixpoint erase (d : dcom) : com :=
--   match d with
--   | DCSkip _           => CSkip
--   | DCSeq d1 d2        => CSeq (erase d1) (erase d2)
--   | DCAsgn X a _       => CAsgn X a
--   | DCIf b _ d1 _ d2 _ => CIf b (erase d1) (erase d2)
--   | DCWhile b _ d _    => CWhile b (erase d)
--   | DCPre _ d          => erase d
--   | DCPost d _         => erase d
--   end.
--
-- Definition erase_d (dec : decorated) : com :=
--   match dec with
--   | Decorated P d => erase d
--   end.
--
-- Example erase_while_ex :
--     erase_d dec_while
--   = <{while X <> 0 do X := X - 1 end}>.
-- Proof.
--   unfold dec_while.
--   reflexivity.
-- Qed.
--
-- (** It is also straightforward to extract the precondition and
--     postcondition from a decorated program. *)
-- 프로그램에 붙은 단언문에서 전체 사전조건과 사후조건을 꺼내는 일도 간단하다.
--
-- Definition precondition_from (dec : decorated) : Assertion :=
--   match dec with
--   | Decorated P d => P
--   end.
--
-- Fixpoint post (d : dcom) : Assertion :=
--   match d with
--   | DCSkip P                => P
--   | DCSeq _ d2              => post d2
--   | DCAsgn _ _ Q            => Q
--   | DCIf  _ _ _ _ _ Q       => Q
--   | DCWhile _ _ _ Q         => Q
--   | DCPre _ d               => post d
--   | DCPost _ Q              => Q
--   end.
--
-- Definition postcondition_from (dec : decorated) : Assertion :=
--   match dec with
--   | Decorated P d => post d
--   end.
--
-- Example precondition_from_while : precondition_from dec_while = True.
-- Proof. reflexivity. Qed.
--
-- Example postcondition_from_while : postcondition_from dec_while = {{ X = 0 }}.
-- Proof. reflexivity. Qed.
--
-- (** We can then express what it means for a decorated program to be
--     correct as follows: *)
-- 이들을 이용하면 단언문을 붙인 프로그램이 올바르다는 말의 의미를 다음처럼 나타낼 수 있다.
--
-- Definition outer_triple_valid (dec : decorated) :=
--   {{$(precondition_from dec)}} erase_d dec {{$(postcondition_from dec)}}.
--
-- (** For example: *)
-- 예를 들면 다음과 같다.
--
-- Example dec_while_triple_correct :
--      outer_triple_valid dec_while
--    =
--      {{ True }}
--        while X <> 0 do X := X - 1 end
--      {{ X = 0 }}.
-- Proof. reflexivity. Qed.
--
-- (** The outer Hoare triple of a decorated program is just a [Prop];
--     thus, to show that it is _valid_, we need to produce a proof of
--     this proposition.
-- 프로그램 전체를 감싸는 호어 트리플은 [Prop]이다. 따라서 이 트리플이 타당함을 보이려면 그 명제를
-- 증명해야 한다.
--
--     We will do this by extracting "proof obligations" from the
--     decorations sprinkled throughout the program.
-- 그 증명은 프로그램 곳곳의 단언문에서 증명해야 할 조건을 뽑아내는 것으로 시작한다.
--
--     These obligations are often called _verification conditions_,
--     because they are the facts that must be verified to see that the
--     decorations are locally consistent and thus constitute a proof of
--     validity of the outer triple. *)
-- 이렇게 얻은 조건을 흔히 검증 조건이라고 한다. 각 조건을 확인하면 단언문들이 해당 위치의 명령과
-- 서로 들어맞고, 따라서 전체 트리플이 타당하다는 것을 보일 수 있기 때문이다.
--
-- (* ================================================================= *)

--  ### Syntax
-- ### 구문

--  The first thing we need to do is to formalize a variant of the syntax
--  of Imp commands that includes embedded assertions, which we'll call
--  "decorations." We call the new commands *decorated commands*, or
--  `dcom`s.
-- 먼저 Imp 명령의 구문을 확장해 단언문을 안에 넣을 수 있게 한다. 이 단언문을 주석이라고 부르고,
-- 주석을 붙인 새 명령을 `dcom`이라고 부른다.
--
--  The choice of exactly where to put assertions in the definition of
--  `dcom` is a bit subtle. The simplest thing to do would be to annotate
--  every `dcom` with a precondition and postcondition — something like
--  this...
-- `dcom`을 정의할 때 단언문을 어디에 넣을지는 조금 생각해 볼 문제다. 가장 간단한 방법은 다음처럼
-- 모든 `dcom`에 사전조건과 사후조건을 하나씩 붙이는 것이다.

namespace DComFirstTry

inductive DCom where
  | skip (pre : Assertion)
  | seq (pre : Assertion) (first : DCom)
      (middle : Assertion)
      (second : DCom) (post : Assertion)
  | asgn (x : Ident) (a : Aexp) (post : Assertion)
  | cond (pre : Assertion) (b : Bexp)
      (thenPre : Assertion) (thenBranch : DCom)
      (elsePre : Assertion) (elseBranch : DCom)
      (post : Assertion)
  | whileDo (pre : Assertion) (b : Bexp)
      (bodyPre : Assertion) (body : DCom)
      (bodyPost : Assertion) (post : Assertion)
  | strengthenPre (pre : Assertion) (body : DCom)
  | weakenPost (body : DCom) (post : Assertion)

end DComFirstTry

--  But this would result in *very* verbose decorated programs with a lot
--  of repeated annotations: a simple program like `skip;skip` would be
--  decorated like this,
-- 하지만 이러면 같은 단언문이 반복되어 프로그램이 지나치게 길어진다. 간단한 `skip;skip`조차
-- 다음처럼 써야 한다.
--
--      {{p}} ({{p}} skip {{p}}) ; ({{p}} skip {{p}}) {{p}}
--
--  with pre- and post-conditions around each `skip`, plus identical pre-
--  and post-conditions on the semicolon!
-- 각 `skip` 앞뒤에 사전조건과 사후조건을 쓰고, 세미콜론 앞뒤에도 같은 조건을 다시 쓰게 된다.
--
--  In other words, we don't want both preconditions and postconditions on
--  each command, because a sequence of two commands would contain
--  redundant decorations — the postcondition of the first likely being the
--  same as the precondition of the second.
-- 두 명령을 차례로 실행할 때 첫 번째 명령의 사후조건은 대개 두 번째 명령의 사전조건과 같다. 따라서
-- 모든 명령에 양쪽 조건을 다 쓰면 같은 단언문이 중복된다.
--
--  Instead, our formal syntax of decorated commands will omit
--  preconditions whenever possible and embed just postconditions.
-- 이 중복을 피하기 위해 형식 구문에서는 될 수 있는 한 사전조건을 생략하고 사후조건만 명령에
-- 넣는다.
--
--  The **skip** command `skip` is decorated only with its postcondition.
-- **skip 명령** `skip`에는 사후조건만 붙인다.
--
--      skip {{ q }}
--
--  The precondition will be provided by somebody else. We carry the same
--  assumption through the other syntactic forms: each decorated command is
--  assumed to carry its own postcondition within itself but take its
--  precondition from its context in which it is used.
-- 사전조건은 이 명령을 사용하는 쪽에서 제공한다. 다른 구문에서도 마찬가지로 각 명령에는 사후조건을
-- 넣고, 사전조건은 그 명령이 놓인 문맥에서 받는다.
--
--  **Sequences** `d₁ ; d₂` need no additional decorations. Why? Because
--  inside `d₂` there will be a postcondition, which also serves as the
--  postcondition of `d₁;d₂`. Similarly, inside `d₁` there will also be a
--  postcondition, which additionally serves as the *precondition* for
--  `d₂`.
-- **순차 실행** `d₁ ; d₂`에는 단언문을 추가할 필요가 없다. 왜일까? `d₂`의 사후조건은 전체 `d₁;d₂`의
-- 사후조건이 되고, `d₁`의 사후조건은 `d₂`의 사전조건이 되기 때문이다.
--
--  An **assignment** `X := a` is decorated only with its postcondition:
-- **대입문** `X := a`에는 사후조건만 붙인다.
--
--      X := a {{ q }}
--
--  A **conditional** `if b then d₁ else d₂` is decorated with a
--  postcondition for the entire statement, as well as preconditions for
--  each branch:
-- **조건문** `if b then d₁ else d₂`에는 명령 전체의 사후조건과 각 분기의 사전조건을 붙인다.
--
--      if b then {{ p₁ }} d₁ else {{ p₂ }} d₂ end {{ q }}
--
--  A **loop** `while (b) {d}` is decorated with its final postcondition
--  plus a precondition for the body:
-- **루프** `while (b) {d}`에는 최종 사후조건과 본문의 사전조건을 붙인다.
--
--      while (b) {{ p }} { d } {{ q }}
--
--  The postcondition embedded in `d` serves as the loop invariant.
-- `d`에 들어 있는 사후조건이 루프 불변식이 된다.
--
--  **Implications** `↠` can be added as decorations either for a
--  precondition...
-- **함의** `↠`는 사전조건에 붙일 수도 있고,
--
--      ↠ {{ p }} d
--
--  ...or for a postcondition:
-- 사후조건에도 붙일 수 있다.
--
--      d ↠ {{ q }}
--
--  The former is waiting for another precondition to be supplied by the
--  context; the latter relies on the postcondition already embedded in
--  `d`.
-- 앞의 경우에는 문맥이 제공할 사전조건이 하나 더 필요하다. 뒤의 경우에는 `d`에 이미 들어 있는
-- 사후조건을 사용한다.
--
--  Putting this all together gives us the formal syntax of decorated
--  commands:
-- 이를 모두 모으면 단언문을 붙인 명령의 형식 구문은 다음과 같다.

inductive DCom where
  | skip (post : Assertion)
  | seq (first second : DCom)
  | asgn (x : Ident) (a : Aexp) (post : Assertion)
  | cond (b : Bexp)
      (thenPre : Assertion) (thenBranch : DCom)
      (elsePre : Assertion) (elseBranch : DCom)
      (post : Assertion)
  | whileDo (b : Bexp) (bodyPre : Assertion) (body : DCom)
      (post : Assertion)
  | pre (pre : Assertion) (body : DCom)
  | post (body : DCom) (post : Assertion)

--  Lean keeps decorated-command notation in its own syntax category,
--  `dcom`, so it can coexist with the ordinary Imp command syntax.
-- Lean은 단언문을 붙인 명령을 별도 구문 범주 `dcom`에 두어 일반 Imp 명령의 구문과 함께 쓸 수 있게
-- 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: decorated commands)
-- 다음 세부 사항은 건너뛰어도 된다. 단언문을 붙인 명령의 표기법 구현을 다룬다.
declare_syntax_cat dcom

syntax:max "(" dcom ")" : dcom
syntax:max "skip" " {{" term "}}" : dcom
syntax:max ident " := " imp_aexp " {{" term "}}" : dcom
syntax:20 dcom:21 ";" ppDedent(ppLine dcom:20) : dcom
syntax:max "if " "(" imp_bexp ")" ppHardSpace "then" ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "else") ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "end") ppLine
  "{{" term "}}" : dcom
syntax:max "while " "(" imp_bexp ")" ppHardSpace "do" ppLine
  "{{" term "}}" ppLine dcom ppDedent(ppLine "end") ppLine
  "{{" term "}}" : dcom
syntax:5 "↠" " {{" term "}}" ppLine dcom:0 : dcom
syntax:5 dcom:6 ppLine "↠" " {{" term "}}" : dcom

syntax:min "dcom" ppHardSpace "{" ppLine dcom
  ppDedent(ppLine "}") : term

macro_rules
  | `(dcom { $s }) => do
    let stx ← match s with
      | `(dcom| ($body:dcom)) => `(dcom { $body })
      | `(dcom| skip {{ $q }}) => `(DCom.skip ({{ $q }}))
      | `(dcom| $x:ident := $a:imp_aexp {{ $q }}) =>
        `(DCom.asgn $x (aexp { $a }) ({{ $q }}))
      | `(dcom| $d₁:dcom; $d₂:dcom) =>
        `(DCom.seq (dcom { $d₁ }) (dcom { $d₂ }))
      | `(dcom|
          if ($b:imp_bexp) then
            {{ $p₁ }}
            $d₁:dcom
          else
            {{ $p₂ }}
            $d₂:dcom
          end
            {{ $q }}) =>
        `(DCom.cond (bexp { $b })
          ({{ $p₁ }}) (dcom { $d₁ })
          ({{ $p₂ }}) (dcom { $d₂ })
          ({{ $q }}))
      | `(dcom|
          while ($b:imp_bexp) do
            {{ $p }}
            $body:dcom
          end
            {{ $q }}) =>
        `(DCom.whileDo (bexp { $b }) ({{ $p }})
          (dcom { $body }) ({{ $q }}))
      | `(dcom| ↠ {{ $p }} $body:dcom) =>
        `(DCom.pre ({{ $p }}) (dcom { $body }))
      | `(dcom| $body:dcom ↠ {{ $q }}) =>
        `(DCom.post (dcom { $body }) ({{ $q }}))
      | _ => Lean.Macro.throwUnsupported
    return Imp.Elab.withSourceInfoOf s stx

namespace DCom.Delab

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer
  Imp.Elab Imp.Delab

@[category_parenthesizer «dcom»]
def dcom.parenthesizer : CategoryParenthesizer := fun prec => do
  maybeParenthesize `dcom false wrapParens prec <|
    parenthesizeCategoryCore `dcom prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let stxInfo := SourceInfo.fromRef stx
    let stx := stx.setInfo .none
    let pstx ← `(dcom| ($(⟨stx⟩)))
    return pstx.raw.setInfo stxInfo

def getAssnBody (stx : Term) : Term :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `({{ $p }}) => return p
    | _ => return stx

private def getDCom? (stx : Term) : Option (TSyntax `dcom) :=
  match stx with
  | `(dcom { $d:dcom }) =>
      some <| withSourceInfoOf (canonical := false) stx d
  | _ => none

@[app_unexpander DCom.skip]
def unexpandSkip : Unexpander
  | `($_ $q) => `(dcom { skip {{ $(getAssnBody q) }} })
  | _ => throw ()

@[app_unexpander DCom.asgn]
def unexpandAsgn : Unexpander
  | `($_ $x:ident $a $q) =>
      `(dcom { $x:ident := $(getAexp a) {{ $(getAssnBody q) }} })
  | _ => throw ()

@[app_unexpander DCom.seq]
def unexpandSeq : Unexpander
  | `($_ $first $second) => do
      let some first := getDCom? first | throw ()
      let some second := getDCom? second | throw ()
      `(dcom { $first; $second })
  | _ => throw ()

@[app_unexpander DCom.cond]
def unexpandCond : Unexpander
  | `($_ $b $thenPre $thenBranch $elsePre $elseBranch $post) => do
      let some thenBranch := getDCom? thenBranch | throw ()
      let some elseBranch := getDCom? elseBranch | throw ()
      `(dcom {
        if ($(getBexp b)) then
          {{ $(getAssnBody thenPre) }}
          $thenBranch
        else
          {{ $(getAssnBody elsePre) }}
          $elseBranch
        end
          {{ $(getAssnBody post) }}
      })
  | _ => throw ()

@[app_unexpander DCom.whileDo]
def unexpandWhileDo : Unexpander
  | `($_ $b $bodyPre $body $post) => do
      let some body := getDCom? body | throw ()
      `(dcom {
        while ($(getBexp b)) do
          {{ $(getAssnBody bodyPre) }}
          $body
        end
          {{ $(getAssnBody post) }}
      })
  | _ => throw ()

@[app_unexpander DCom.pre]
def unexpandPre : Unexpander
  | `($_ $pre $body) => do
      let some body := getDCom? body | throw ()
      `(dcom { ↠ {{ $(getAssnBody pre) }} $body })
  | _ => throw ()

@[app_unexpander DCom.post]
def unexpandPost : Unexpander
  | `($_ $body $post) => do
      let some body := getDCom? body | throw ()
      `(dcom { $body ↠ {{ $(getAssnBody post) }} })
  | _ => throw ()

end DCom.Delab
--  END DETAILS
-- 세부 설명 끝

def dec0 : DCom :=
  dcom { skip {{ True }} }

def dec1 : DCom :=
  dcom {
    while (true) do
      {{ True }}
      skip {{ True }}
    end
      {{ True }}
  }

set_option pp.all true in
#print dec1

--  To inspect the fully elaborated term behind this notation, put
--  `set_option pp.all true in` before a `#check` or `#print` command.
-- 이 표기 뒤에 있는 항을 완전히 정교화한 형태로 보려면 `#check`나 `#print` 명령 앞에
-- `set_option pp.all true in`을 붙인다.
--
--  To provide the initial precondition that goes at the very top of a
--  decorated program, we introduce a new type `decorated`:
-- 프로그램 맨 앞에 올 최초의 사전조건까지 담기 위해 `decorated`라는 타입을 도입한다.

structure Decorated where
  pre : Assertion
  body : DCom

--  An example `decorated` program that decrements `X` to `0`:
-- 다음은 `X`를 `0`까지 감소시키는 `decorated` 프로그램이다.

def decWhile : Decorated where
  pre := ({{ True }})
  body := dcom {
    while (X ≠ 0) do
      {{ True ∧ ¬ X = 0 }}
      X := X - 1 {{ True }}
    end
      {{ True ∧ X = 0 }}
    ↠ {{ X = 0 }}
  }

--  It is easy to go from a `dcom` to a `com` by erasing all annotations.
-- `dcom`에서 단언문을 모두 지우면 원래의 `com`을 쉽게 얻을 수 있다.

def DCom.erase (d : DCom) : Com :=
  match d with
  | .skip _ => .skip
  | .seq d₁ d₂ => .seq d₁.erase d₂.erase
  | .asgn x a _ => .asgn x a
  | .cond b _ d₁ _ d₂ _ => .cond b d₁.erase d₂.erase
  | .whileDo b _ body _ => .whileDo b body.erase
  | .pre _ body => body.erase
  | .post body _ => body.erase

def Decorated.erase (dec : Decorated) : Com :=
  dec.body.erase

example :
    decWhile.erase =
      (imp {
        while (X ≠ 0) {
          X := X - 1
        }
      }) := by
  rfl

--  Aside: In the `DCom.erase` function we do not use `dcom { ... }` syntax
--  in the pattern match. This is because `dcom` syntax is implemented with
--  `elab_rules`, which provides no way to extend patterns, but provides
--  more helpful error messages than does `macro_rules`, which we used to
--  implement the `imp` syntax. In a definition, you can use either
--  constructors directly or the decorated-command notation.
-- 참고로 `DCom.erase`의 패턴 매칭에서는 `dcom { ... }` 구문을 쓰지 않는다. `dcom`을 구현한
-- `elab_rules`는 패턴을 확장할 수 없기 때문이다. 대신 `imp` 구문에 쓴 `macro_rules`보다 오류
-- 메시지가 자세하다. 정의에서 값을 만들 때에는 생성자를 직접 써도 되고 단언문을 붙인 명령의 표기를
-- 써도 된다.
--
--  It is also straightforward to extract the precondition and
--  postcondition from a decorated program.
-- 프로그램에 붙은 단언문에서 전체 사전조건과 사후조건을 꺼내는 일도 간단하다.

@[simp]
def Decorated.precondition (dec : Decorated) : Assertion :=
  dec.pre

--  Notice the `@[simp]` annotation we added here.
-- 여기에 붙인 `@[simp]` 속성을 보자.
--
--  This directs Lean to generate an equational lemma of the same form as
--  the characterizing lemmas we've been writing by hand, such as
--  `validHoareTriple_def` and `Assertion.subst_apply` in the Hoare
--  chapter, and add it to the `simp` set. We can see the added equation by
--  printing it.
-- 이 속성을 붙이면 Lean이 Hoare 장에서 직접 작성한 `validHoareTriple_def`나
-- `Assertion.subst_apply`와 같은 형태의 등식 보조정리를 생성해 `simp` 집합에 추가한다. 생성된
-- 등식은 출력해 확인할 수 있다.

#print equations Decorated.precondition

--  Output:
--    equations:
--    @[backward_defeq] theorem Decorated.precondition.eq_1 : ∀ (dec : Decorated), dec.precondition = dec.pre

--  We'll add `@[simp]` annotations on the following definitions, too.
-- 이어지는 정의에도 `@[simp]`를 붙인다.

@[simp]
def DCom.postcondition (d : DCom) : Assertion :=
  match d with
  | .skip q => q
  | .seq _ d₂ => d₂.postcondition
  | .asgn _ _ q => q
  | .cond _ _ _ _ _ q => q
  | .whileDo _ _ _ q => q
  | .pre _ body => body.postcondition
  | .post _ q => q

@[simp]
def Decorated.postcondition (dec : Decorated) : Assertion :=
  dec.body.postcondition

example : decWhile.precondition = {{ True }} := by
  funext st
  rfl

example : decWhile.postcondition = {{ X = 0 }} := by
  funext st
  rfl


-- (** ** Extracting Verification Conditions *)
-- ** 검증 조건 추출하기
--
-- (** The function [verification_conditions] takes a decorated command
--     [d] together with a precondition [P] and returns a _proposition_
--     that, if it can be proved, implies that the triple
-- [verification_conditions]는 단언문이 붙은 명령 [d]와 사전조건 [P]를 받아 하나의 명제를 돌려준다.
-- 이 명제를 증명하면 다음 트리플이
--
--      {{P}} erase d {{post d}}
--
--     is valid.
-- 타당하다는 결론을 얻는다.
--
--     It does this by walking over [d] and generating a big conjunction
--     that includes
-- 이 함수는 [d]의 구조를 따라가며 다음 조건들을 모아 하나의 큰 논리곱을 만든다.
--
--     - local consistency checks for each form of command, plus
-- - 각 명령의 형태에 맞는 국소 일관성 검사
--
--     - uses of [->>] to bridge the gap between the assertions found
--       inside a decorated command and the assertions imposed by the
--       external precondition; these uses correspond to applications
--       of the consequence rule. *)
-- - 명령 안의 단언문과 바깥 사전조건이 요구하는 단언문 사이를 잇는 함의 [->>]. 이는 귀결 규칙을
-- 적용하는 단계에 해당한다.
--
-- (** _Local consistency_ is defined as follows... *)
-- 여기서 국소 일관성이란 다음 조건을 뜻한다.
--
-- (** - The decorated command
-- - 단언문을 붙인 다음 명령은
--
--         skip {{Q}}
--
--       is locally consistent with respect to a precondition [P] if
--       [P ->> Q].
-- [P ->> Q]가 성립할 때 사전조건 [P]에 대해 국소적으로 일관된다.
-- *)
--
-- (** - The sequential composition of [d1] and [d2] is locally
--       consistent with respect to [P] if [d1] is locally consistent with
--       respect to [P] and [d2] is locally consistent with respect to
--       the postcondition of [d1]. *)
-- - 순차 실행 [d1]과 [d2]가 [P]에 대해 국소적으로 일관되려면, [d1]이 [P]에 대해, [d2]가 [d1]의
-- 사후조건에 대해 각각 국소적으로 일관되어야 한다.
--
-- (** - An assignment
-- - 다음 대입문이
--
--         X := a {{Q}}
--
--       is locally consistent with respect to a precondition [P] if:
-- 사전조건 [P]에 대해 국소적으로 일관되려면 다음 함의가 성립해야 한다.
--
--         P ->> Q [X |-> a]
-- *)
--
-- (** - A conditional
-- - 다음 조건문이
--
--         if b then {{P1}} d1 else {{P2}} d2 end {{Q}}
--
--       is locally consistent with respect to precondition [P] if
-- 사전조건 [P]에 대해 국소적으로 일관되려면 다음 조건들이 성립해야 한다.
--
--          (1) [P /\ b ->> P1]
--
--          (2) [P /\ ~b ->> P2]
--
--          (3) [d1] is locally consistent with respect to [P1]
-- (3) [d1]이 [P1]에 대해 국소적으로 일관된다.
--
--          (4) [d2] is locally consistent with respect to [P2]
-- (4) [d2]가 [P2]에 대해 국소적으로 일관된다.
--
--          (5) [post d1 ->> Q]
--
--          (6) [post d2 ->> Q]
-- *)
-- (** - A loop
-- - 다음 루프가
--
--         while b do {{Q}} d end {{R}}
--
--       is locally consistent with respect to precondition [P] if:
-- 사전조건 [P]에 대해 국소적으로 일관되려면 다음 조건들이 성립해야 한다.
--
--          (1) [P ->> post d]
--
--          (2) [post d /\ b ->> Q]
--
--          (3) [post d /\ ~b ->> R]
--
--          (4) [d] is locally consistent with respect to [Q]
-- (4) [d]가 [Q]에 대해 국소적으로 일관된다.
-- *)
--
-- (** - A command with an extra assertion at the beginning
-- - 앞에 단언문을 하나 더 붙인 명령
--
--          ->> {{Q}} d
--
--       is locally consistent with respect to a precondition [P] if:
-- 사전조건 [P]에 대해 국소적으로 일관되려면 다음 함의가 성립해야 한다.
--
--         (1) [P ->> Q]
--
--         (2) [d] is locally consistent with respect to [Q]
-- (2) [d]가 [Q]에 대해 국소적으로 일관된다.
-- *)
--
-- (** - A command with an extra assertion at the end
-- - 뒤에 단언문을 하나 더 붙인 명령
--
--          d ->> {{Q}}
--
--       is locally consistent with respect to a precondition [P] if:
-- 사전조건 [P]에 대해 국소적으로 일관되려면 다음 함의가 성립해야 한다.
--
--         (1) [d] is locally consistent with respect to [P]
-- (1) [d]가 [P]에 대해 국소적으로 일관된다.
--
--         (2) [post d ->> Q]
-- *)
--
-- (** With all this in mind, we can write a _verification condition
--     generator_ that takes a decorated command and reads off a
--     proposition saying that all its decorations are locally
--     consistent.
-- 이제 단언문이 붙은 명령을 읽어, 모든 단언문이 국소적으로 일관된다는 명제를 만드는 검증 조건
-- 생성기를 작성할 수 있다.
--
--     Formally, since a decorated command is "waiting for its
--     precondition" the main VC generator takes a [dcom] plus a given
--     preondition as arguments. *)
-- 각 명령의 사전조건은 문맥에서 오므로, 검증 조건 생성기의 인자는 [dcom]과 외부에서 주어지는
-- 사전조건이다.
--
-- Fixpoint verification_conditions (P : Assertion) (d : dcom) : Prop :=
--   match d with
--   | DCSkip Q =>
--          (P ->> Q)
--   | DCSeq d1 d2 =>
--          verification_conditions P d1
--       /\ verification_conditions (post d1) d2
--   | DCAsgn X a Q =>
--           P ->> {{ Q [X |-> a] }}
--   | DCIf b P1 d1 P2 d2 Q =>
--          {{ P /\ b }} ->> P1
--       /\ {{ P /\ ~ b }}  ->> P2
--       /\ (post d1 ->> Q) /\ (post d2 ->> Q)
--       /\ verification_conditions P1 d1
--       /\ verification_conditions P2 d2
--   | DCWhile b Q d R =>
--       (* (post d) is both the loop invariant and the initial
--          precondition *)
-- (post d)는 루프 불변식이면서 최초 사전조건이다.
--          (P ->> post d)
--       /\ {{ $(post d) /\ b }} ->> Q
--       /\ {{ $(post d) /\ ~ b }} ->> R
--       /\ verification_conditions Q d
--   | DCPre P' d =>
--          (P ->> P')
--       /\ verification_conditions P' d
--   | DCPost d Q =>
--          verification_conditions P d
--       /\ (post d ->> Q)
--   end.
--
-- (** The following key theorem states that [verification_conditions]
--     does its job correctly.  Not surprisingly, each of the Hoare Logic
--     rules plays a critical role at some point in the proof. *)
-- 다음 정리는 [verification_conditions]가 올바른 검증 조건을 생성한다는 것을 보인다. 증명에서는 각
-- 명령을 다룰 때 그 명령에 해당하는 호어 논리 규칙을 사용한다.
--
-- Theorem verification_correct : forall d P,
--   verification_conditions P d -> {{P}} erase d {{ $(post d) }}.
-- Proof.
--   induction d; intros; simpl in *.
--   - (* Skip *)
--     eapply hoare_consequence_pre.
--       + apply hoare_skip.
--       + assumption.
--   - (* Seq *)
--     destruct H as [H1 H2].
--     eapply hoare_seq.
--       + apply IHd2. apply H2.
--       + apply IHd1. apply H1.
--   - (* Asgn *)
--     eapply hoare_consequence_pre.
--       + apply hoare_asgn.
--       + assumption.
--   - (* If *)
--     destruct H as [HPre1 [HPre2 [Hd1 [Hd2 [HThen HElse] ] ] ] ].
--     apply IHd1 in HThen. clear IHd1.
--     apply IHd2 in HElse. clear IHd2.
--     apply hoare_if.
--       + eapply hoare_consequence; eauto.
--       + eapply hoare_consequence; eauto.
--   - (* While *)
--     destruct H as [Hpre [Hbody1 [Hpost1  Hd] ] ].
--     eapply hoare_consequence; eauto.
--     apply hoare_while.
--     eapply hoare_consequence_pre; eauto.
--   - (* Pre *)
--     destruct H as [HP Hd].
--     eapply hoare_consequence_pre; eauto.
--   - (* Post *)
--     destruct H as [Hd HQ].
--     eapply hoare_consequence_post; eauto.
-- Qed.
--
-- (** Now that all the pieces are in place, we can define what it means
--     to verify an entire program. *)
-- 이제 프로그램 전체를 검증한다는 말의 의미를 정의할 수 있다.
--
-- Definition verification_conditions_from
--               (dec : decorated) : Prop :=
--   match dec with
--   | Decorated P d => verification_conditions P d
--   end.
--
-- (** And this brings us to the main theorem of this section: *)
-- 이 정의에서 이 절의 핵심 정리가 나온다.
--
-- Corollary verification_conditions_correct : forall dec,
--   verification_conditions_from dec ->
--   outer_triple_valid dec.
-- Proof.
--   intros [P d]. apply verification_correct.
-- Qed.
--
-- (* ================================================================= *)

--  ### Extracting Verification Conditions
-- ### 검증 조건 추출하기

--  Now that we have defined what a decorated program is, we can express
--  what it means for a particular decorated program to be *correct*, as a
--  valid Hoare Triple:
-- 이제 단언문을 붙인 프로그램을 정의했으니, 그 프로그램이 올바르다는 말의 의미를 호어 트리플의
-- 타당성으로 표현할 수 있다.

def Decorated.OuterTripleValid (dec : Decorated) : Prop :=
  ValidHoareTriple dec.precondition dec.erase
    dec.postcondition

--  For example, here is this definition unfolded for `decWhile`:
-- 예를 들어 `decWhile`에 대해 이 정의를 펼치면 다음과 같다.

example : decWhile.OuterTripleValid =
    {{ True }}
      while (X ≠ 0) {
        X := X - 1
      }
    {{ X = 0 }} := by
  rfl

--  The outer Hoare triple of a decorated program is just a `Prop`; thus,
--  to show that it is *valid*, we need to produce a proof of this
--  proposition.
-- 프로그램 전체를 감싸는 호어 트리플은 `Prop`이다. 따라서 이 트리플이 타당함을 보이려면 그 명제를
-- 증명해야 한다.
--
--  We will do this by extracting "proof obligations" from the decorations
--  sprinkled throughout the program.
-- 그 증명은 프로그램 곳곳의 단언문에서 증명해야 할 조건을 뽑아내는 것으로 시작한다.
--
--  These obligations are often called *verification conditions*, because
--  they are the facts that must be verified to see that the decorations
--  are locally consistent and thus constitute a proof of validity of the
--  outer triple.
-- 이렇게 얻은 조건을 흔히 검증 조건이라고 한다. 각 조건을 확인하면 단언문들이 해당 위치의 명령과
-- 서로 들어맞고, 따라서 전체 트리플이 타당하다는 것을 보일 수 있기 때문이다.
--
--  The function `DCom.VerificationConditions` takes a decorated command
--  `d` together with a precondition `p` and returns a *proposition* that,
--  if it can be proved, implies that the triple
-- `DCom.VerificationConditions`는 단언문이 붙은 명령 `d`와 사전조건 `p`를 받아 하나의 명제를
-- 돌려준다. 이 명제를 증명하면 다음 트리플이
--
--      {{p}} d.erase {{d.postcondition}}
--
--  is valid.
-- 타당하다는 결론을 얻는다.
--
--  It does this by walking over `d` and generating a big conjunction that
--  includes
-- 이 함수는 `d`의 구조를 따라가며 다음 조건들을 모아 하나의 큰 논리곱을 만든다.
--  - local consistency checks for each form of command, plus
-- - 각 명령의 형태에 맞는 국소 일관성 검사
--  - uses of `↠` to bridge the gap between the assertions found inside a
--    decorated command and the assertions imposed by the external
--    precondition; these uses correspond to applications of the
--    consequence rule.
-- - 명령 안의 단언문과 바깥 사전조건이 요구하는 단언문 사이를 잇는 함의 `↠`. 이는 귀결 규칙을
-- 적용하는 단계에 해당한다.

--  #### Local consistency
-- #### 국소 일관성

--  The **skip** command `skip {{q}}` is locally consistent with respect to
--  a precondition `p` if `p ↠ q`.
-- **skip 명령** `skip {{q}}`는 `p ↠ q`가 성립하면 사전조건 `p`에 대해 국소적으로 일관된다.
--
--  The **sequential composition** `d₁` and `d₂` is locally consistent with
--  respect to `p` if
-- `d₁`과 `d₂`의 **순차 실행**이 `p`에 대해 국소적으로 일관되려면 다음 조건을 만족해야 한다.
--  1. `d₁` is locally consistent with respect to `p`
-- (1) `d₁`가 `p`에 대해 국소적으로 일관된다.
--  2. `d₂` is locally consistent with respect to the postcondition of
--     `d₁`.
-- 2. `d₂`가 `d₁`의 사후조건에 대해 국소적으로 일관된다.
--
--  An **assignment** `X := a {{q}}` is locally consistent with respect to
--  a precondition `p` if `p ↠ q [X ↦ a]`.
-- **대입문** `X := a {{q}}`는 `p ↠ q [X ↦ a]`가 성립하면 사전조건 `p`에 대해 국소적으로 일관된다.
--
--  A **conditional** `if b then {{p₁}} d₁ else {{p₂}} d₂ end {{q}}` is
--  locally consistent with respect to precondition `p` if
-- **조건문** `if b then {{p₁}} d₁ else {{p₂}} d₂ end {{q}}`가 사전조건 `p`에 대해 국소적으로
-- 일관되려면 다음 조건을 만족해야 한다.
--  1. `p ∧ b ↠ p₁`
--  2. `p ∧ ¬ b ↠ p₂`
--  3. `d₁` is locally consistent with respect to `p₁`
-- (3) `d₁`이 `p₁`에 대해 국소적으로 일관된다.
--  4. `d₂` is locally consistent with respect to `p₂`
-- (4) `d₂`가 `p₂`에 대해 국소적으로 일관된다.
--  5. `d₁.postcondition ↠ q`
--  6. `d₂.postcondition ↠ q`
--
--  A **loop** `while (b) {{{q}} d} {{r}}` is locally consistent with
--  respect to precondition `p` if:
-- **루프** `while (b) {{{q}} d} {{r}}`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음 조건을
-- 만족해야 한다.
--  1. `p ↠ d.postcondition`
--  2. `d.postcondition ∧ b ↠ q`
--  3. `d.postcondition ∧ ¬ b ↠ r`
--  4. `d` is locally consistent with respect to `q`
-- (4) `d`가 `q`에 대해 국소적으로 일관된다.
--
--  A command with an extra **assertion at the beginning**, `↠ {{q}} d` is
--  locally consistent with respect to a precondition `p` if:
-- 앞에 단언문을 하나 더 붙인 명령 `↠ {{q}} d`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음
-- 조건이 성립해야 한다.
--  1. `p ↠ q`
--  2. `d` is locally consistent with respect to `q`
-- (2) `d`가 `q`에 대해 국소적으로 일관된다.
--
--  A command with an extra **assertion at the end** `d ↠ {{q}}` is locally
--  consistent with respect to a precondition `p` if:
-- 뒤에 단언문을 하나 더 붙인 명령 `d ↠ {{q}}`가 사전조건 `p`에 대해 국소적으로 일관되려면 다음
-- 조건이 성립해야 한다.
--  1. `d` is locally consistent with respect to `p`
-- (1) `d`가 `p`에 대해 국소적으로 일관된다.
--  2. `d.postcondition ↠ q`

--  #### Verification Condition Generation
-- #### 검증 조건 생성

--  With all this in mind, we can write a *verification condition
--  generator* that takes a decorated command and reads off a proposition
--  saying that all its decorations are locally consistent.
-- 이제 단언문이 붙은 명령을 읽어, 모든 단언문이 국소적으로 일관된다는 명제를 만드는 검증 조건
-- 생성기를 작성할 수 있다.
--
--  Formally, since a decorated command is "waiting for its precondition"
--  the main VC generator takes a `dcom` plus a given precondition as
--  arguments.
-- 단언문을 붙인 명령의 사전조건은 바깥에서 오므로 검증 조건 생성기는 `dcom`과 주어진 사전조건을
-- 인자로 받는다.

@[simp]
def DCom.VerificationConditions
    (p : Assertion) (d : DCom) : Prop :=
  match d with
  | .skip q =>
      p ↠ q
  | .seq d₁ d₂ =>
      d₁.VerificationConditions p ∧
      d₂.VerificationConditions d₁.postcondition
  | .asgn x a q =>
      p ↠ {{ q [x ↦ a] }}
  | .cond b p₁ d₁ p₂ d₂ q =>
      ({{ p ∧ b }} ↠ p₁) ∧
      ({{ p ∧ ¬ b }} ↠ p₂) ∧
      (d₁.postcondition ↠ q) ∧
      (d₂.postcondition ↠ q) ∧
      d₁.VerificationConditions p₁ ∧
      d₂.VerificationConditions p₂
  | .whileDo b bodyPre body q =>
      -- The body's postcondition is both the loop invariant
      -- and the precondition for the first iteration.
-- 본문의 사후조건은 루프 불변식인 동시에 첫 번째 반복의 사전조건이다.
      (p ↠ body.postcondition) ∧
      ({{ body.postcondition ∧ b }} ↠ bodyPre) ∧
      ({{ body.postcondition ∧ ¬ b }} ↠ q) ∧
      body.VerificationConditions bodyPre
  | .pre p' body =>
      (p ↠ p') ∧ body.VerificationConditions p'
  | .post body q =>
      body.VerificationConditions p ∧
      (body.postcondition ↠ q)

--  The following key theorem states that `DCom.VerificationConditions`
--  does its job correctly. Not surprisingly, each of the Hoare Logic rules
--  plays a critical role at some point in the proof.
-- 다음 정리는 `DCom.VerificationConditions`가 올바른 검증 조건을 생성한다는 것을 보인다.
-- 증명에서는 각 명령을 다룰 때 그 명령에 해당하는 호어 논리 규칙을 사용한다.

theorem verification_correct (d : DCom) (p : Assertion)
    (hvc : d.VerificationConditions p) :
    ValidHoareTriple p d.erase d.postcondition := by
  induction d generalizing p with
    simp only [DCom.VerificationConditions, DCom.erase,
      DCom.postcondition] at hvc ⊢
  -- Note that we need to escape `skip` as `«skip»`,
  -- as it is a reserved word under Hoare2's `dcom` syntax.
-- Hoare2의 `dcom` 구문에서 `skip`은 예약어이므로 `«skip»`처럼 감싸서 쓴다.
  | «skip» q =>
    apply hoare_consequence_pre
    · apply hoare_skip
    · exact hvc
  | seq d₁ d₂ ih₁ ih₂ =>
    obtain ⟨h₁, h₂⟩ := hvc
    apply hoare_seq
    · apply ih₂; exact h₂
    · apply ih₁; exact h₁
  | asgn x a q =>
    apply hoare_consequence_pre
    · apply hoare_asgn
    · exact hvc
  | cond b p₁ d₁ p₂ d₂ q ih₁ ih₂ =>
    obtain ⟨hpre₁, hpre₂, hd₁, hd₂, hthen, helse⟩ := hvc
    specialize ih₁ p₁ hthen
    specialize ih₂ p₂ helse
    apply hoare_if
    · apply hoare_consequence
      · exact ih₁
      · exact hpre₁
      · exact hd₁
    · apply hoare_consequence
      · exact ih₂
      · exact hpre₂
      · exact hd₂
  | whileDo b bodyPre body q ih =>
    obtain ⟨hpre, hbody, hpost, hd⟩ := hvc
    apply hoare_consequence
    · apply hoare_while
      apply hoare_consequence_pre
      · apply ih; exact hd
      · exact hbody
    · exact hpre
    · exact hpost
  | pre p' body ih =>
    obtain ⟨hp, hd⟩ := hvc
    apply hoare_consequence_pre
    · apply ih; exact hd
    · exact hp
  | post body q ih =>
    obtain ⟨hd, hq⟩ := hvc
    apply hoare_consequence_post
    · apply ih; exact hd
    · exact hq

--  Now that all the pieces are in place, we can define what it means to
--  verify an entire program.
-- 이제 프로그램 전체를 검증한다는 말의 의미를 정의할 수 있다.

@[simp]
def Decorated.VerificationConditions
    (dec : Decorated) : Prop :=
  dec.body.VerificationConditions dec.pre

--  And this brings us to the main theorem of this section:
-- 이 정의에서 이 절의 핵심 정리가 나온다.

theorem verification_conditions_correct (dec : Decorated)
    (hvc : dec.VerificationConditions) :
    dec.OuterTripleValid := by
  exact verification_correct dec.body dec.pre hvc


-- (** ** More Automation *)
-- ** 검증 자동화 확장하기
--
-- (** The propositions generated by [verification_conditions] are fairly
--     big and contain many conjuncts that are essentially trivial. *)
-- [verification_conditions]가 만들어 내는 명제는 꽤 크지만, 논리곱으로 묶인 조건 중에는 바로
-- 증명할 수 있는 것이 많다.
--
-- Eval simpl in verification_conditions_from dec_while.
-- (* ==>
--    ((fun _ : state => True) ->>
--            (fun _ : state => True)) /\
--    ((fun st : state => True /\ negb (st X =? 0) = true) ->>
--            (fun st : state => True /\ st X <> 0)) /\
--    ((fun st : state => True /\ negb (st X =? 0) <> true) ->>
--            (fun st : state => True /\ st X = 0)) /\
--    (fun st : state => True /\ st X <> 0) ->>
--            (fun _ : state => True) [X |-> X - 1]) /\
--    (fun st : state => True /\ st X = 0) ->>
--            (fun st : state => st X = 0)
-- : Prop
-- *)
--
-- (** Fortunately, our [verify_assertion] tactic can generally take care of
--     most (or sometimes all) of them. *)
-- 다행히 [verify_assertion]은 대개 이 조건들의 대부분을, 때로는 전부를 증명해 준다.
-- Example vc_dec_while : verification_conditions_from dec_while.
-- Proof. verify_assertion. Qed.
--
-- (** To automate the overall process of verification, we can use
--     [verification_correct] to extract the verification conditions, use
--     [verify_assertion] to verify them as much as it can, and finally tidy
--     up any remaining bits by hand.  *)
-- 전체 검증도 자동화할 수 있다. [verification_correct]로 검증 조건을 추출한 뒤 [verify_assertion]으로
-- 가능한 만큼 증명하고 남은 부분만 직접 마무리하면 된다.
-- Ltac verify :=
--   intros;
--   apply verification_correct;
--   verify_assertion.
--
-- (** Here's the final, formal proof that dec_while is correct. *)
-- 다음은 dec_while의 정확성에 대한 최종 형식 증명이다.
--
-- Theorem dec_while_correct :
--   outer_triple_valid dec_while.
-- Proof. verify. Qed.
--
-- (** Similarly, here is the formal decorated program for the "swapping
--     by adding and subtracting" example that we saw earlier. *)
-- 앞에서 덧셈과 뺄셈으로 두 값을 교환했던 예제도 같은 방식으로 단언문을 붙여 형식화할 수 있다.
--
-- Definition swap_dec (m n:nat) : decorated :=
--   <{
--     {{ X = m /\ Y = n}} ->>
--          {{ (X + Y) - ((X + Y) - Y) = n /\ (X + Y) - Y = m }}
--     X := X + Y
--          {{ X - (X - Y) = n /\ X - Y = m }};
--     Y := X - Y
--          {{ X - Y = n /\ Y = m }};
--     X := X - Y
--     {{ X = n /\ Y = m}}
--   }>.
--
-- Theorem swap_correct : forall m n,
--   outer_triple_valid (swap_dec m n).
-- Proof. verify. Qed.
--
-- (** And here is the formal decorated version of the "positive
--     difference" program from earlier: *)
-- 앞에서 두 수의 차를 음이 아닌 값으로 구했던 프로그램도 다음처럼 형식화한다.
--
-- Definition positive_difference_dec :=
--   <{
--     {{True}}
--     if X <= Y then
--           {{True /\ X <= Y}} ->>
--           {{(Y - X) + X = Y \/ (Y - X) + Y = X}}
--       Z := Y - X
--           {{Z + X = Y \/ Z + Y = X}}
--     else
--           {{True /\ ~(X <= Y)}} ->>
--           {{(X - Y) + X = Y \/ (X - Y) + Y = X}}
--       Z := X - Y
--           {{Z + X = Y \/ Z + Y = X}}
--     end
--     {{Z + X = Y \/ Z + Y = X}}
--   }>.
--
-- Theorem positive_difference_correct :
--   outer_triple_valid positive_difference_dec.
-- Proof. verify. Qed.
--
-- (** **** Exercise: 2 stars, standard, especially useful (if_minus_plus_correct)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (if_minus_plus_correct)
--
--     Here is a skeleton of the formal decorated version of the
--     [if_minus_plus] program that we saw earlier.  Replace all
--     occurrences of [FILL_IN_HERE] with appropriate assertions and fill
--     in the proof (which should be just as straightforward as in the
--     examples above). *)
-- 다음은 앞에서 본 [if_minus_plus]에 단언문을 붙일 자리만 표시해 둔 것이다. [FILL_IN_HERE]를 모두
-- 적절한 단언문으로 바꾸고 증명을 완성하라. 앞의 예제와 비슷한 방법으로 풀 수 있다.
--
-- Definition if_minus_plus_dec :=
--   <{
--   {{True}}
--   if (X <= Y) then
--               {{ FILL_IN_HERE }} ->>
--               {{ FILL_IN_HERE }}
--     Z := Y - X
--               {{ FILL_IN_HERE }}
--   else
--               {{ FILL_IN_HERE }} ->>
--               {{ FILL_IN_HERE }}
--     Y := X + Z
--               {{ FILL_IN_HERE }}
--   end
--   {{ Y = X + Z}} }>.
--
-- Theorem if_minus_plus_correct :
--   outer_triple_valid if_minus_plus_dec.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, standard, optional (div_mod_outer_triple_valid)
-- **** 연습문제: 별 2개, 표준, 선택 (div_mod_outer_triple_valid)
--
--     Fill in appropriate assertions for the division program from above. *)
-- 앞의 나눗셈 프로그램에 적절한 단언문을 채워 넣어라.
--
-- Definition div_mod_dec (a b : nat) : decorated :=
--   <{
--   {{ True }} ->>
--   {{ FILL_IN_HERE }}
--     X := a
--              {{ FILL_IN_HERE }};
--     Y := 0
--              {{ FILL_IN_HERE }};
--     while b <= X do
--              {{ FILL_IN_HERE }} ->>
--              {{ FILL_IN_HERE }}
--       X := X - b
--              {{ FILL_IN_HERE }};
--       Y := Y + 1
--              {{ FILL_IN_HERE }}
--     end
--   {{ FILL_IN_HERE }} ->>
--   {{ FILL_IN_HERE }} }>.
--
-- Theorem div_mod_outer_triple_valid : forall a b,
--   outer_triple_valid (div_mod_dec a b).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ################################################################# *)

--  ### More Automation
-- ### 검증 자동화 확장하기

--  The propositions generated by `DCom.VerificationConditions` are fairly
--  big and contain many conjuncts that are essentially trivial.
-- `DCom.VerificationConditions`가 만들어 내는 명제는 꽤 크지만, 논리곱으로 묶인 조건 중에는 바로
-- 증명할 수 있는 것이 많다.

sf_expect_failure_in
  example : decWhile.VerificationConditions := by
    rw [Decorated.VerificationConditions, decWhile]
    simp only [DCom.VerificationConditions,
      DCom.postcondition]

--  Fortunately, our `verify_assertion` tactic can generally take care of
--  most (or sometimes, all) of them.
-- 다행히 `verify_assertion`은 대개 이 조건들의 대부분을, 때로는 전부를 증명해 준다.

example : decWhile.VerificationConditions := by
  simp only [decWhile]
  verify_assertion

--  We develop another tactic, `verify`, to automate the overall process of
--  verification. It uses `verification_conditions_correct` to extract the
--  verification conditions, and the logic of `verify_assertion` to verify
--  them as much as it can.
-- 전체 검증을 자동화하는 전술 `verify`를 정의한다. `verification_conditions_correct`로 검증 조건을
-- 추출한 뒤 `verify_assertion`의 절차로 가능한 만큼 증명한다.
--
--  We enhance this logic with four low-level simplification lemmas,
--  defined next, to make the process a little smoother. In particular,
--  these lemmas translate the `Bexp.eval` equations introduced by
--  conditional and loop guards into inequalities on the underlying
--  arithmetic expressions. This makes them visible to `lia` for further
--  simplification. For these lemmas to have maximum effect, the tactic
--  removes `Bexp.eval_le` and `Bexp.eval_gt`, since these could rewrite
--  `Bexp.eval` expressions in a way that would cause the four
--  simplification lemmas not to match.
-- 다음 네 가지 단순화 보조정리를 추가하면 이 과정이 더 수월해진다. 이 정리들은 조건문과 루프의
-- 조건에서 생기는 `Bexp.eval` 등식을 원래 산술식에 대한 부등식으로 바꿔 `lia`가 다룰 수 있게 한다.
-- 전술의 단순화 규칙에서 `Bexp.eval_le`와 `Bexp.eval_gt`는 제외한다. 이 둘이 `Bexp.eval` 식을 먼저
-- 고쳐 쓰면 네 보조정리를 적용할 형태가 사라질 수 있기 때문이다.

theorem Bexp.eval_le_true {st : State} {a₁ a₂ : Aexp} :
    (Bexp.le a₁ a₂).eval st = true ↔ a₁.eval st ≤ a₂.eval st := by
  simp

theorem Bexp.eval_le_false {st : State} {a₁ a₂ : Aexp} :
    (Bexp.le a₁ a₂).eval st = false ↔ ¬ a₁.eval st ≤ a₂.eval st := by
  simp

theorem Bexp.eval_gt_true {st : State} {a₁ a₂ : Aexp} :
    (Bexp.gt a₁ a₂).eval st = true ↔ a₁.eval st > a₂.eval st := by
  simp

theorem Bexp.eval_gt_false {st : State} {a₁ a₂ : Aexp} :
    (Bexp.gt a₁ a₂).eval st = false ↔ ¬ a₁.eval st > a₂.eval st := by
  simp

macro "verify" : tactic =>
  `(tactic|
    (apply verification_conditions_correct;
     simp +decide [-Bexp.eval_le, -Bexp.eval_gt,
       Bexp.eval_le_true, Bexp.eval_le_false,
       Bexp.eval_gt_true, Bexp.eval_gt_false,
       assertImplies_def, assertIff_def,
       validHoareTriple_def, Assertion.subst_def];
     all_goals and_intros;
     all_goals try lia))

--  Here's the final, formal proof that `decWhile` is correct.
-- 다음은 `decWhile`이 올바르다는 최종 형식 증명이다.

theorem dec_while_correct : decWhile.OuterTripleValid := by
  simp only [decWhile]
  verify

--  Similarly, here is the formal decorated program for the "swapping by
--  adding and subtracting" example that we saw earlier.
-- 앞에서 덧셈과 뺄셈으로 두 값을 교환했던 예제도 같은 방식으로 단언문을 붙여 형식화할 수 있다.

def swapDec (m n : Nat) : Decorated where
  pre := ({{ X = m ∧ Y = n }})
  body := dcom {
    ↠ {{ (X + Y) - ((X + Y) - Y) = n ∧ (X + Y) - Y = m }}
    X := X + Y {{ X - (X - Y) = n ∧ X - Y = m }};
    Y := X - Y {{ X - Y = n ∧ Y = m }};
    X := X - Y {{ X = n ∧ Y = m }}
  }

theorem swap_correct (m n : Nat) :
    (swapDec m n).OuterTripleValid := by
  simp only [swapDec]
  verify

--  And here is the formal decorated version of the "positive difference"
--  program from earlier:
-- 앞에서 두 수의 차를 음이 아닌 값으로 구했던 프로그램도 다음처럼 형식화한다.

def positiveDifferenceDec : Decorated where
  pre := ({{ True }})
  body := dcom {
    if (X ≤ Y) then
      {{ True ∧ X ≤ Y }}
      ↠ {{ (Y - X) + X = Y ∨ (Y - X) + Y = X }}
      Z := Y - X {{ Z + X = Y ∨ Z + Y = X }}
    else
      {{ True ∧ ¬ X ≤ Y }}
      ↠ {{ (X - Y) + X = Y ∨ (X - Y) + Y = X }}
      Z := X - Y {{ Z + X = Y ∨ Z + Y = X }}
    end
      {{ Z + X = Y ∨ Z + Y = X }}
  }

theorem positive_difference_correct :
    positiveDifferenceDec.OuterTripleValid := by
  simp only [positiveDifferenceDec]
  verify

--  ### Exercise (2 stars): if_minus_plus_correct ⭐⭐
-- ### 연습문제(별 2개): if_minus_plus_correct ⭐⭐

--  Here is a skeleton of the formal decorated version of the
--  `if_minus_plus` program that we saw earlier. Replace all occurrences of
--  `sorry` with appropriate assertions and fill in the proof (which should
--  be just as straightforward as in the examples above).
-- 다음은 앞에서 본 `if_minus_plus`에 단언문을 붙일 자리만 표시해 둔 것이다. `sorry`를 모두 적절한
-- 단언문으로 바꾸고 증명을 완성하라. 앞의 예제와 비슷한 방법으로 풀 수 있다.

def ifMinusPlusDec : Decorated where
  pre := ({{ True }})
  body := dcom {
    if (X ≤ Y) then
      {{ sorry }}
      ↠ {{ sorry }}
      Z := Y - X {{ sorry }}
    else
      {{ sorry }}
      ↠ {{ sorry }}
      Y := X + Z {{ sorry }}
    end
      {{ Y = X + Z }}
  }

theorem if_minus_plus_correct :
    ifMinusPlusDec.OuterTripleValid := by
  sorry

--  ### Exercise (2 stars): div_mod_outer_triple_valid (Optional) ⭐⭐
-- ### 연습문제(별 2개): div_mod_outer_triple_valid (선택) ⭐⭐

--  Fill in appropriate assertions for the division program from above.
-- 앞의 나눗셈 프로그램에 적절한 단언문을 채워 넣어라.

def divModDec (a b : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := ~(Aexp.num a) {{ sorry }};
    Y := 0 {{ sorry }};
    while (~(Aexp.num b) ≤ X) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X - ~(Aexp.num b) {{ sorry }};
      Y := Y + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ sorry }}
  }

theorem div_mod_outer_triple_valid (a b : Nat) :
    (divModDec a b).OuterTripleValid := by
  sorry


-- (** * Finding Loop Invariants *)
-- * 루프 불변식 찾기
--
-- (** Once the outermost precondition and postcondition are
--     chosen, the only creative part of a verifying program using Hoare
--     Logic is finding the right loop invariants.  The reason this is
--     difficult is the same as the reason that inductive mathematical
--     proofs are:
-- 프로그램 전체의 사전조건과 사후조건을 정하고 나면, 호어 논리로 검증할 때 아이디어가 필요한
-- 부분은 적절한 루프 불변식을 찾는 일이다. 그 이유는 수학적 귀납법에서 적절한 귀납 명제를 정하기
-- 어려운 이유와 같다.
--
--     - Strengthening a _loop invariant_ means that you have a stronger
--       assumption to work with when trying to establish the
--       postcondition of the loop body, but it also means that the loop
--       body's postcondition is harder to prove.
-- - 루프 불변식을 강화하면 본문의 사후조건을 증명할 때 더 강한 가정을 쓸 수 있다. 하지만 그
-- 사후조건 자체도 강해지므로 증명해야 할 내용이 늘어난다.
--
--     - Similarly, strengthening an _induction hypothesis_ means that
--       you have a stronger assumption to work with when trying to
--       complete the induction step of the proof, but it also means that
--       the statement being proved inductively is harder to prove.
-- - 마찬가지로 귀납 가설을 강화하면 귀납 단계에서 더 강한 가정을 쓸 수 있다. 그만큼 귀납적으로
-- 증명할 명제도 강해져 증명이 어려워진다.
--
--     This section explains how to approach the challenge of finding
--     loop invariants through a series of examples and exercises. *)
-- 이 절에서는 예제와 연습문제를 통해 루프 불변식을 찾는 방법을 살펴본다.
--
-- (* ================================================================= *)

--  ## Finding Loop Invariants
-- ## 루프 불변식 찾기

--  Once the outermost precondition and postcondition are chosen, the only
--  creative part of a verifying program using Hoare Logic is finding the
--  right loop invariants. The reason this is difficult is the same as the
--  reason that inductive mathematical proofs are:
-- 프로그램 전체의 사전조건과 사후조건을 정하고 나면, 호어 논리로 검증할 때 아이디어가 필요한
-- 부분은 적절한 루프 불변식을 찾는 일이다. 그 이유는 수학적 귀납법에서 적절한 귀납 명제를 정하기
-- 어려운 이유와 같다.
--  - Strengthening a *loop invariant* means that you have a stronger
--    assumption to work with when trying to establish the postcondition of
--    the loop body, but it also means that the loop body's postcondition
--    is harder to prove.
-- - 루프 불변식을 강화하면 본문의 사후조건을 증명할 때 더 강한 가정을 쓸 수 있다. 하지만 그
-- 사후조건 자체도 강해지므로 증명해야 할 내용이 늘어난다.
--  - Similarly, strengthening an *induction hypothesis* means that you
--    have a stronger assumption to work with when trying to complete the
--    induction step of the proof, but it also means that the statement
--    being proved inductively is harder to prove.
-- - 마찬가지로 귀납 가설을 강화하면 귀납 단계에서 더 강한 가정을 쓸 수 있다. 그만큼 귀납적으로
-- 증명할 명제도 강해져 증명이 어려워진다.
--
--  This section explains how to approach the challenge of finding loop
--  invariants through a series of examples and exercises.
-- 이 절에서는 예제와 연습문제를 통해 루프 불변식을 찾는 방법을 살펴본다.


-- (** ** Example: Slow Subtraction *)
-- ** 예제: 하나씩 줄여 뺄셈하기
--
-- (** The following program subtracts the value of [X] from the value of
--     [Y] by repeatedly decrementing both [X] and [Y].  We want to verify its
--     correctness with respect to the pre- and postconditions shown:
-- 다음 프로그램은 [X]와 [Y]를 함께 하나씩 줄여 [Y]의 값에서 [X]의 값을 뺀다. 주어진 사전조건과
-- 사후조건을 기준으로 이 프로그램을 검증해 보자.
--
--            {{ X = m /\ Y = n }}
--              while X <> 0 do
--                Y := Y - 1;
--                X := X - 1
--              end
--            {{ Y = n - m }}
-- *)
--
-- (** To verify this program, we need to find an invariant [Inv] for the
--     loop.  As a first step we can leave [Inv] as an unknown and build a
--     _skeleton_ for the proof by applying the rules for local
--     consistency, working from the end of the program to the beginning,
--     as usual, and without doing any thinking at all yet. *)
-- 먼저 루프 불변식 [Inv]를 찾아야 한다. 다만 처음부터 불변식을 결정할 필요는 없다. [Inv]를
-- 미지수로 남겨 두고 프로그램의 끝에서 처음으로 거슬러 올라가며 국소 일관성 규칙을 적용하면 증명의
-- 골격부터 만들 수 있다.
--
-- (** This leads to the following skeleton:
-- 그렇게 얻은 골격은 다음과 같다.
--
--         (1)    {{ X = m /\ Y = n }}  ->>                   (a)
--         (2)    {{ Inv }}
--                  while X <> 0 do
--         (3)              {{ Inv /\ X <> 0 }}  ->>          (c)
--         (4)              {{ Inv [X |-> X-1] [Y |-> Y-1] }}
--                    Y := Y - 1;
--         (5)              {{ Inv [X |-> X-1] }}
--                    X := X - 1
--         (6)              {{ Inv }}
--                  end
--         (7)    {{ Inv /\ ~ (X <> 0) }}  ->>                (b)
--         (8)    {{ Y = n - m }}
-- *)
-- (** Examining this skeleton, we can see that any valid [Inv] will
--     have to respect three conditions:
-- 이 골격을 보면 올바른 [Inv]가 만족해야 할 세 가지 조건을 알 수 있다.
--     - (a) it must be _weak_ enough to be implied by the loop's
--       precondition, i.e., (1) must imply (2);
-- - (a) 루프의 사전조건으로부터 도출할 수 있을 만큼 약해야 한다. 즉 (1)이 (2)를 함의해야 한다.
--     - (b) it must be _strong_ enough to imply the program's postcondition,
--       i.e., (7) must imply (8);
-- - (b) 루프가 끝났을 때 프로그램의 사후조건을 도출할 만큼 강해야 한다. 즉 (7)이 (8)을 함의해야
-- 한다.
--     - (c) it must be _preserved_ by a single iteration of the loop, assuming
--       that the loop guard also evaluates to true, i.e., (3) must imply (4). *)
-- - (c) 루프 조건이 참일 때 본문을 한 번 실행해도 보존되어야 한다. 즉 (3)이 (4)를 함의해야 한다.
--
-- (** These conditions are actually independent of the particular
--     program and specification we are considering: every loop
--     invariant has to satisfy them.
-- 이 세 조건은 지금 살펴보는 프로그램이나 명세에만 해당하지 않는다. 어떤 루프 불변식이든 모두
-- 만족해야 한다.
--
--     One way to find a loop invariant that simultaneously satisfies these
--     three conditions is by using an iterative process: start with a
--     "candidate" invariant (e.g., a guess or a heuristic choice) and
--     check the three conditions above; if any of the checks fails, try
--     to use the information that we get from the failure to produce
--     another -- hopefully better -- candidate invariant, and repeat.
-- 세 조건을 모두 만족하는 루프 불변식은 후보를 조금씩 고쳐 가며 찾을 수 있다. 먼저 직관이나 경험을
-- 바탕으로 불변식 후보를 하나 정하고 세 조건을 차례로 검사한다. 어느 조건에서 실패했는지 살펴보면
-- 후보를 어떻게 고쳐야 할지 단서를 얻을 수 있다. 새 후보로 같은 과정을 반복한다.
--
--     For instance, in the reduce-to-zero example above, we saw that,
--     for a very simple loop, choosing [True] as a loop invariant did the
--     job.  Maybe it will work here too.  To find out, let's try
--     instantiating [Inv] with [True] in the skeleton above and
--     see what we get...
-- 앞에서 값을 0까지 줄이는 단순한 루프에서는 불변식으로 [True]만으로 충분했다. 여기서도 통할까?
-- 앞서 작성한 프로그램 골격에서 [Inv] 자리에 [True]를 넣어 보자.
--
--         (1)    {{ X = m /\ Y = n }} ->>                    (a - OK)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립)
--         (2)    {{ True }}
--                  while X <> 0 do
--         (3)                   {{ True /\ X <> 0 }} ->>     (c - OK)
--         (4)                   {{ True }}
--                    Y := Y - 1;
--         (5)                   {{ True }}
--                    X := X - 1
--         (6)                   {{ True }}
--                  end
--         (7)    {{ True /\ ~(X <> 0) }} ->>                 (b - WRONG!)
--         (8)    {{ Y = n - m }}
--
--     While conditions (a) and (c) are trivially satisfied,
-- (a)와 (c)는 곧바로 성립하지만,
--     (b) is wrong: it is not the case that [True /\ X = 0] (7)
--     implies [Y = n - m] (8).  In fact, the two assertions are
--     completely unrelated, so it is very easy to find a counterexample
--     to the implication (say, [Y = X = m = 0] and [n = 1]).
-- (b)는 성립하지 않는다. (7)의 [True /\ X = 0]으로부터 (8)의 [Y = n - m]을 얻을 수 없기 때문이다.
-- 두 단언문은 서로 관련이 없으므로 반례도 쉽게 찾을 수 있다. 예를 들어 [Y = X = m = 0]이고 [n = 1]이면
-- 된다.
--
--     If we want (b) to hold, we need to strengthen the loop invariant so
--     that it implies the postcondition (8).  One simple way to do
--     this is to let the loop invariant _be_ the postcondition.  So let's
--     return to our skeleton, instantiate [Inv] with [Y = n - m], and
--     try checking conditions (a) to (c) again.
-- (b)를 만족시키려면 사후조건 (8)을 도출할 수 있도록 불변식을 강화해야 한다. 먼저 사후조건 자체를
-- 불변식으로 삼아 보자. 위 골격의 [Inv]에 [Y = n - m]을 넣고 (a)부터 (c)까지 다시 확인한다.
--
--     (1)    {{ X = m /\ Y = n }} ->>                        (a - WRONG!)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립하지 않음)
--     (2)    {{ Y = n - m }}
--              while X <> 0 do
--     (3)                     {{ Y = n - m /\ X <> 0 }} ->>  (c - WRONG!)
--     (4)                     {{ Y - 1 = n - m }}
--                Y := Y - 1;
--     (5)                     {{ Y = n - m }}
--                X := X - 1
--     (6)                     {{ Y = n - m }}
--              end
--     (7)    {{ Y = n - m /\ ~(X <> 0) }} ->>                (b - OK)
--     (8)    {{ Y = n - m }}
--
--     This time, condition (b) holds trivially, but (a) and (c) are
--     broken. Condition (a) requires that (1) [X = m /\ Y = n]
--     implies (2) [Y = n - m].  If we substitute [Y] by [n] we have to
--     show that [n = n - m] for arbitrary [m] and [n], which is not
--     the case (for instance, when [m = n = 1]).  Condition (c) requires
--     that [n - m - 1 = n - m], which fails, for instance, for [n = 1]
--     and [m = 0]. So, although [Y = n - m] holds at the end of the loop,
--     it does not hold from the start, and it doesn't hold on each
--     iteration; it is not a correct loop invariant.
-- 이번에는 (b)가 바로 성립하지만 (a)와 (c)가 성립하지 않는다. (a)가 성립하려면 (1)의
-- [X = m /\ Y = n]이 (2)의 [Y = n - m]을 함의해야 한다. [Y]를 [n]으로 바꾸면 임의의 [m], [n]에
-- 대해 [n = n - m]을 보여야 하는데, [m = n = 1]만 넣어도 거짓이다. (c)에서는 [n - m - 1 = n - m]이
-- 필요하지만 [n = 1], [m = 0]이면 성립하지 않는다. 즉 [Y = n - m]은 루프가 끝날 때만 성립할 뿐
-- 시작할 때나 매 반복에서 유지되지 않으므로 올바른 불변식이 아니다.
--
--     This failure is not very surprising: the variable [Y] changes
--     during the loop, while [m] and [n] are constant, so the assertion
--     we chose didn't have much chance of being a loop invariant!
-- 루프가 도는 동안 [Y]는 계속 바뀌지만 [m]과 [n]은 그대로다. 따라서 이들을 단순히 같다고 놓은
-- 단언문이 불변식이 되기 어려운 것도 자연스럽다.
--
--     To do better, we need to generalize (7) to some statement that is
--     equivalent to (8) when [X] is [0], since this will be the case
--     when the loop terminates, and that "fills the gap" in some
--     appropriate way when [X] is nonzero.  Looking at how the loop
--     works, we can observe that [X] and [Y] are decremented together
--     until [X] reaches [0].  So, if [X = 2] and [Y = 5] initially,
--     after one iteration of the loop we obtain [X = 1] and [Y = 4];
--     after two iterations [X = 0] and [Y = 3]; and then the loop stops.
--     Notice that the difference between [Y] and [X] stays constant
--     between iterations: initially, [Y = n] and [X = m], and the
--     difference is always [n - m].  So let's try instantiating [Inv] in
--     the skeleton above with [Y - X = n - m].
-- 루프가 종료되면 [X]가 [0]이므로 그때는 (8)과 동치이고, [X]가 0이 아닌 동안에도 성립하도록 (7)을
-- 일반화해 보자. [X]가 [0]이 될 때까지 [X]와 [Y]는 함께 1씩 줄어든다. 가령 처음에 [X = 2], [Y = 5]라면
-- 한 번 반복한 뒤에는 [X = 1], [Y = 4]가 되고, 두 번 반복하면 [X = 0], [Y = 3]이 되어 멈춘다.
-- 그동안 [Y]와 [X]의 차이는 한 번도 바뀌지 않았다. 처음에 [Y = n], [X = m]이니 그 차이는 줄곧
-- [n - m]이다. 이번에는 [Inv]에 [Y - X = n - m]을 넣어 보자.
--
--     (1)    {{ X = m /\ Y = n }} ->>                            (a - OK)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립)
--     (2)    {{ Y - X = n - m }}
--              while X <> 0 do
--     (3)                    {{ Y - X = n - m /\ X <> 0 }} ->>   (c - OK)
--     (4)                    {{ (Y - 1) - (X - 1) = n - m }}
--                Y := Y - 1;
--     (5)                    {{ Y - (X - 1) = n - m }}
--                X := X - 1
--     (6)                    {{ Y - X = n - m }}
--              end
--     (7)    {{ Y - X = n - m /\ ~(X <> 0) }} ->>                (b - OK)
--     (8)    {{ Y = n - m }}
--
--     Success!  Conditions (a), (b) and (c) all hold now.  (To
--     verify (c), we need to check that, under the assumption that
--     [X <> 0], we have [Y - X = (Y - 1) - (X - 1)]; this holds for all
--     natural numbers [X] and [Y].)
-- 이제 (a), (b), (c)가 모두 성립한다. (c)를 확인하려면 [X <> 0]일 때 [Y - X = (Y - 1) - (X - 1)]임을
-- 보이면 된다. 이는 그 가정을 만족하는 모든 자연수 [X]와 [Y]에 대해 성립한다.
--
--     Here is the final version of the decorated program: *)
-- 단언문을 모두 채운 프로그램은 다음과 같다.
--
-- Example subtract_slowly_dec (m : nat) (n : nat) : decorated :=
--   <{
--   {{ X = m /\  Y = n }} ->>
--   {{ Y - X = n - m }}
--     while X <> 0 do
--                   {{ Y - X = n - m /\ X  <>  0 }} ->>
--                   {{ (Y - 1) - (X - 1) = n - m }}
--        Y := Y - 1
--                   {{ Y - (X - 1) = n - m }} ;
--        X := X - 1
--                   {{ Y - X = n - m }}
--     end
--   {{ Y - X = n - m /\ X = 0 }} ->>
--   {{ Y = n - m }} }>.
--
-- Theorem subtract_slowly_outer_triple_valid : forall m n,
--   outer_triple_valid (subtract_slowly_dec m n).
-- Proof.
--   verify. (* this grinds for a bit! *)
-- 이 증명은 계산에 시간이 조금 걸린다.
-- Qed.
--
-- (* ================================================================= *)

--  ### Example: Slow Subtraction
-- ### 예제: 하나씩 줄여 뺄셈하기

--  The following program subtracts the value of `X` from the value of `Y`
--  by repeatedly decrementing both `X` and `Y`. We want to verify its
--  correctness with respect to the pre- and postconditions shown:
-- 다음 프로그램은 `X`와 `Y`를 함께 하나씩 줄여 `Y`의 값에서 `X`의 값을 뺀다. 주어진 사전조건과
-- 사후조건을 기준으로 이 프로그램을 검증해 보자.
--
--      {{ X = m ∧ Y = n }}
--        while X ≠ 0 do
--          Y := Y - 1;
--          X := X - 1
--        end
--      {{ Y = n - m }}
--
--  To verify this program, we need to find an invariant `Inv` for the
--  loop. As a first step we can leave `Inv` as an unknown and build a
--  *skeleton* for the proof by applying the rules for local consistency,
--  working from the end of the program to the beginning, as usual, and
--  without doing any thinking at all yet.
-- 먼저 루프 불변식 `Inv`를 찾아야 한다. 다만 처음부터 불변식을 결정할 필요는 없다. `Inv`를
-- 미지수로 남겨 두고 프로그램의 끝에서 처음으로 거슬러 올라가며 국소 일관성 규칙을 적용하면 증명의
-- 골격부터 만들 수 있다.
--
--  This leads to the following skeleton:
-- 그렇게 얻은 골격은 다음과 같다.
--
--      (1)    {{ X = m ∧ Y = n }}  ↠                  (a)
--      (2)    {{ Inv }}
--               while X ≠ 0 do
--      (3)              {{ Inv ∧ X ≠ 0 }}  ↠          (c)
--      (4)              {{ Inv [X ↦ X-1] [Y ↦ Y-1] }}
--                 Y := Y - 1;
--      (5)              {{ Inv [X ↦ X-1] }}
--                 X := X - 1
--      (6)              {{ Inv }}
--               end
--      (7)    {{ Inv ∧ ¬ (X ≠ 0) }}  ↠                (b)
--      (8)    {{ Y = n - m }}
--
--  Examining this skeleton, we can see that any valid `Inv` will have to
--  respect three conditions:
-- 이 골격을 보면 올바른 `Inv`가 만족해야 할 세 가지 조건을 알 수 있다.
--  - (a) it must be *weak* enough to be implied by the loop's
--    precondition, i.e., (1) must imply (2);
-- - (a) 루프의 사전조건으로부터 도출할 수 있을 만큼 약해야 한다. 즉 (1)이 (2)를 함의해야 한다.
--  - (b) it must be *strong* enough to imply the program's postcondition,
--    i.e., (7) must imply (8);
-- - (b) 루프가 끝났을 때 프로그램의 사후조건을 도출할 만큼 강해야 한다. 즉 (7)이 (8)을 함의해야
-- 한다.
--  - (c) it must be *preserved* by a single iteration of the loop,
--    assuming that the loop guard also evaluates to true, i.e., (3) must
--    imply (4).
-- - (c) 루프 조건이 참일 때 본문을 한 번 실행해도 보존되어야 한다. 즉 (3)이 (4)를 함의해야 한다.
--
--  These conditions are actually independent of the particular program and
--  specification we are considering: every loop invariant has to satisfy
--  them.
-- 이 세 조건은 지금 살펴보는 프로그램이나 명세에만 해당하지 않는다. 어떤 루프 불변식이든 모두
-- 만족해야 한다.
--
--  One way to find a loop invariant that simultaneously satisfies these
--  three conditions is by using an iterative process: start with a
--  "candidate" invariant (e.g., a guess or a heuristic choice) and check
--  the three conditions above; if any of the checks fails, try to use the
--  information that we get from the failure to produce another — hopefully
--  better — candidate invariant, and repeat.
-- 세 조건을 모두 만족하는 루프 불변식은 후보를 조금씩 고쳐 가며 찾을 수 있다. 먼저 직관이나 경험을
-- 바탕으로 불변식 후보를 하나 정하고 세 조건을 차례로 검사한다. 어느 조건에서 실패했는지 살펴보면
-- 후보를 어떻게 고쳐야 할지 단서를 얻을 수 있다. 새 후보로 같은 과정을 반복한다.
--
--  For instance, in the reduce-to-zero example above, we saw that, for a
--  very simple loop, choosing `True` as a loop invariant did the job.
--  Maybe it will work here too. To find out, let's try instantiating `Inv`
--  with `True` in the skeleton above and see what we get...
-- 앞에서 값을 0까지 줄이는 단순한 루프에서는 불변식으로 `True`만으로 충분했다. 여기서도 통할까?
-- 앞서 작성한 프로그램 골격에서 `Inv` 자리에 `True`를 넣어 보자.
--
--      (1)    {{ X = m ∧ Y = n }} ↠                   (a - OK)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립)
--      (2)    {{ True }}
--               while X ≠ 0 do
--      (3)                   {{ True ∧ X ≠ 0 }} ↠     (c - OK)
--      (4)                   {{ True }}
--                 Y := Y - 1;
--      (5)                   {{ True }}
--                 X := X - 1
--      (6)                   {{ True }}
--               end
--      (7)    {{ True ∧ ¬(X ≠ 0) }} ↠                 (b - WRONG!)
--      (8)    {{ Y = n - m }}
--
--  While conditions (a) and (c) are trivially satisfied, (b) is wrong: it
--  is not the case that `True ∧ X = 0` (7) implies `Y = n - m` (8). In
--  fact, the two assertions are completely unrelated, so it is very easy
--  to find a counterexample to the implication (say, `Y = X = m = 0` and
--  `n = 1`).
-- (a)와 (c)는 바로 성립하지만 (b)는 거짓이다. (7)의 `True ∧ X = 0`으로부터 (8)의 `Y = n - m`이
-- 따라오지 않기 때문이다. 두 단언문은 서로 관련이 없으므로 반례도 쉽게 찾을 수 있다. 예를 들어
-- `Y = X = m = 0`이고 `n = 1`인 경우를 보자.
--
--  If we want (b) to hold, we need to strengthen the loop invariant so
--  that it implies the postcondition (8). One simple way to do this is to
--  let the loop invariant *be* the postcondition. So let's return to our
--  skeleton, instantiate `Inv` with `Y = n - m`, and try checking
--  conditions (a) to (c) again.
-- (b)를 만족시키려면 사후조건 (8)을 도출할 수 있도록 불변식을 강화해야 한다. 먼저 사후조건 자체를
-- 불변식으로 삼아 보자. 위 골격의 `Inv`에 `Y = n - m`을 넣고 (a)부터 (c)까지 다시 확인한다.
--
--      (1)    {{ X = m ∧ Y = n }} ↠                       (a - WRONG!)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립하지 않음)
--      (2)    {{ Y = n - m }}
--               while X ≠ 0 do
--      (3)                     {{ Y = n - m ∧ X ≠ 0 }} ↠  (c - WRONG!)
--      (4)                     {{ Y - 1 = n - m }}
--                 Y := Y - 1;
--      (5)                     {{ Y = n - m }}
--                 X := X - 1
--      (6)                     {{ Y = n - m }}
--               end
--      (7)    {{ Y = n - m ∧ ¬(X ≠ 0) }} ↠                (b - OK)
--      (8)    {{ Y = n - m }}
--
--  This time, condition (b) holds trivially, but (a) and (c) are broken.
--  Condition (a) requires that (1) `X = m ∧ Y = n` implies (2)
--  `Y = n - m`. If we substitute `Y` by `n` we have to show that
--  `n = n - m` for arbitrary `m` and `n`, which is not the case (for
--  instance, when `m = n = 1`). Condition (c) requires that
--  `n - m - 1 = n - m`, which fails, for instance, for `n = 1` and
--  `m = 0`. So, although `Y = n - m` holds at the end of the loop, it does
--  not hold from the start, and it doesn't hold on each iteration; it is
--  not a correct loop invariant.
-- 이번에는 (b)가 바로 성립하지만 (a)와 (c)가 성립하지 않는다. (a)가 성립하려면 (1)의
-- `X = m ∧ Y = n`이 (2)의 `Y = n - m`을 함의해야 한다. `Y`를 `n`으로 바꾸면 임의의 `m`, `n`에 대해
-- `n = n - m`을 보여야 하는데, `m = n = 1`만 넣어도 거짓이다. (c)에서는 `n - m - 1 = n - m`이
-- 필요하지만 `n = 1`, `m = 0`이면 성립하지 않는다. 즉 `Y = n - m`은 루프가 끝날 때만 성립할 뿐
-- 시작할 때나 매 반복에서 유지되지 않으므로 올바른 불변식이 아니다.
--
--  This failure is not very surprising: the variable `Y` changes during
--  the loop, while `m` and `n` are constant, so the assertion we chose
--  didn't have much chance of being a loop invariant!
-- 루프가 도는 동안 `Y`는 계속 바뀌지만 `m`과 `n`은 그대로다. 따라서 이들을 단순히 같다고 놓은
-- 단언문이 불변식이 되기 어려운 것도 자연스럽다.
--
--  To do better, we need to generalize (7) to some statement that is
--  equivalent to (8) when `X` is `0`, since this will be the case when the
--  loop terminates, and that "fills the gap" in some appropriate way when
--  `X` is nonzero. Looking at how the loop works, we can observe that `X`
--  and `Y` are decremented together until `X` reaches `0`. So, if `X = 2`
--  and `Y = 5` initially, after one iteration of the loop we obtain
--  `X = 1` and `Y = 4`; after two iterations `X = 0` and `Y = 3`; and then
--  the loop stops. Notice that the difference between `Y` and `X` stays
--  constant between iterations: initially, `Y = n` and `X = m`, and the
--  difference is always `n - m`. So let's try instantiating `Inv` in the
--  skeleton above with `Y - X = n - m`.
-- 루프가 종료되면 `X`가 `0`이므로 그때는 (8)과 동치이고, `X`가 0이 아닌 동안에도 성립하도록 (7)을
-- 일반화해 보자. `X`가 `0`이 될 때까지 `X`와 `Y`는 함께 1씩 줄어든다. 가령 처음에 `X = 2`, `Y = 5`라면
-- 한 번 반복한 뒤에는 `X = 1`, `Y = 4`가 되고, 두 번 반복하면 `X = 0`, `Y = 3`이 되어 멈춘다.
-- 그동안 `Y`와 `X`의 차이는 한 번도 바뀌지 않았다. 처음에 `Y = n`, `X = m`이니 그 차이는 줄곧
-- `n - m`이다. 이번에는 `Inv`에 `Y - X = n - m`을 넣어 보자.
--
--      (1)    {{ X = m ∧ Y = n }} ↠                           (a - OK)
-- (1) {{ X = m /\ Y = n }} ->> (a - 성립)
--      (2)    {{ Y - X = n - m }}
--               while X ≠ 0 do
--      (3)                    {{ Y - X = n - m ∧ X ≠ 0 }} ↠   (c - OK)
--      (4)                    {{ (Y - 1) - (X - 1) = n - m }}
--                 Y := Y - 1;
--      (5)                    {{ Y - (X - 1) = n - m }}
--                 X := X - 1
--      (6)                    {{ Y - X = n - m }}
--               end
--      (7)    {{ Y - X = n - m ∧ ¬(X ≠ 0) }} ↠                (b - OK)
--      (8)    {{ Y = n - m }}
--
--  Success! Conditions (a), (b) and (c) all hold now. (To verify (c), we
--  need to check that, under the assumption that `X ≠ 0`, we have
--  `Y - X = (Y - 1) - (X - 1)`; this holds for all natural numbers `X` and
--  `Y`.)
-- 이제 (a), (b), (c)가 모두 성립한다. (c)를 확인하려면 `X ≠ 0`일 때 `Y - X = (Y - 1) - (X - 1)`임을
-- 보이면 된다. 이는 그 가정을 만족하는 모든 자연수 `X`와 `Y`에 대해 성립한다.
--
--  Here is the final version of the decorated program:
-- 단언문을 모두 채운 프로그램은 다음과 같다.

def subtractSlowlyDec (m n : Nat) : Decorated where
  pre := ({{ X = m ∧ Y = n }})
  body := dcom {
    ↠ {{ Y - X = n - m }}
    while (X ≠ 0) do
      {{ Y - X = n - m ∧ ¬ X = 0 }}
      ↠ {{ (Y - 1) - (X - 1) = n - m }}
      Y := Y - 1 {{ Y - (X - 1) = n - m }};
      X := X - 1 {{ Y - X = n - m }}
    end
      {{ Y - X = n - m ∧ X = 0 }}
    ↠ {{ Y = n - m }}
  }

theorem subtract_slowly_outer_triple_valid (m n : Nat) :
    (subtractSlowlyDec m n).OuterTripleValid := by
  simp only [subtractSlowlyDec]
  verify


-- (** ** Exercise: Slow Assignment *)
-- ** 연습문제: 하나씩 옮겨 대입하기
--
-- (** **** Exercise: 2 stars, standard (slow_assignment)
-- **** 연습문제: 별 2개, 표준 (slow_assignment)
--
--     A roundabout way of assigning a number currently stored in [X] to
--     the variable [Y] is to start [Y] at [0], then decrement [X] until
--     it hits [0], incrementing [Y] at each step. Here is a program that
--     implements this idea.  Fill in decorations and prove the decorated
--     program correct. (The proof should be very simple.) *)
-- [X]에 들어 있는 수를 [Y]에 대입하는 우회적인 방법이 있다. [Y]를 [0]으로 초기화한 뒤, [X]가 [0]이
-- 될 때까지 [X]를 하나 줄일 때마다 [Y]를 하나 늘린다. 다음 프로그램에 단언문을 채우고 올바름을
-- 증명하라. 증명은 매우 간단하다.
--
-- Example slow_assignment_dec (m : nat) : decorated :=
--   <{
--     {{ X = m }}
--       Y := 0
--                     {{ FILL_IN_HERE }} ->>
--                     {{ FILL_IN_HERE }} ;
--       while X <> 0 do
--                     {{ FILL_IN_HERE }} ->>
--                     {{ FILL_IN_HERE }}
--          X := X - 1
--                     {{ FILL_IN_HERE }} ;
--          Y := Y + 1
--                     {{ FILL_IN_HERE }}
--       end
--     {{ FILL_IN_HERE }} ->>
--     {{ Y = m }}
--   }>.
--
-- Theorem slow_assignment : forall m,
--   outer_triple_valid (slow_assignment_dec m).
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Exercise: Slow Assignment
-- ### 연습문제: 하나씩 옮겨 대입하기

--  ### Exercise (2 stars): slow_assignment ⭐⭐
-- ### 연습문제(별 2개): slow_assignment ⭐⭐

--  A roundabout way of assigning a number currently stored in `X` to the
--  variable `Y` is to start `Y` at `0`, then decrement `X` until it hits
--  `0`, incrementing `Y` at each step. Here is a program that implements
--  this idea. Fill in decorations and prove the decorated program correct.
--  (The proof should be very simple.)
-- `X`에 들어 있는 수를 `Y`에 대입하는 우회적인 방법이 있다. `Y`를 `0`으로 초기화한 뒤, `X`가 `0`이
-- 될 때까지 `X`를 하나 줄일 때마다 `Y`를 하나 늘린다. 다음 프로그램에 단언문을 채우고 올바름을
-- 증명하라. 증명은 매우 간단하다.

def slowAssignmentDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body := dcom {
    Y := 0 {{ sorry }};
    (↠ {{ sorry }}
      while (X ≠ 0) do
        {{ sorry }}
        ↠ {{ sorry }}
        X := X - 1 {{ sorry }};
        (↠ {{ sorry }}
          Y := Y + 1 {{ sorry }})
      end
        {{ sorry }}
      ↠ {{ Y = m }})
  }

theorem slow_assignment (m : Nat) :
    (slowAssignmentDec m).OuterTripleValid := by
  sorry


-- (** ** Example: Parity *)
-- ** 예제: 홀짝 판별
--
-- (** Here is a cute way of computing the parity of a value initially
--     stored in [X], due to Daniel Cristofani.
-- 다음은 Daniel Cristofani가 제안한 방법으로, [X]에 처음 저장된 값이 홀수인지 짝수인지 구한다.
--
--        {{ X = m }}
--          while 2 <= X do
--            X := X - 2
--          end
--        {{ X = parity m }}
--
--     The [parity] function used in the specification is defined in
--     Rocq as follows: *)
-- 명세에 쓰인 [parity] 함수는 Rocq에서 다음처럼 정의한다.
--
-- Fixpoint parity x :=
--   match x with
--   | 0 => 0
--   | 1 => 1
--   | S (S x') => parity x'
--   end.
--
-- (** The postcondition does not hold at the beginning of the loop,
--     since [m = parity m] does not hold for an arbitrary [m], so we
--     cannot hope to use that as a loop invariant.  To find a loop invariant
--     that works, let's think a bit about what this loop does.  On each
--     iteration it decrements [X] by [2], which preserves the parity of [X].
--     So the parity of [X] does not change, i.e., it is invariant.  The initial
--     value of [X] is [m], so the parity of [X] is always equal to the
--     parity of [m]. Using [parity X = parity m] as an invariant we
--     obtain the following decorated program:
-- 임의의 [m]에 대해 [m = parity m]이 성립하지 않으므로 사후조건은 루프가 시작될 때부터 성립하지
-- 않는다. 따라서 사후조건 자체를 불변식으로 쓸 수는 없다. 다른 불변식을 찾기 위해 루프가 하는 일을
-- 보자. 매번 [X]를 [2]씩 줄이므로 [X]의 홀짝성은 바뀌지 않는다. [X]의 초깃값은 [m]이니 [X]와 [m]의
-- 홀짝성은 계속 같다. 이를 [parity X = parity m]이라는 불변식으로 쓰면 다음과 같이 단언문을 채울
-- 수 있다.
--
--       {{ X = m }} ->>                                         (a - OK)
--       {{ parity X = parity m }}
--         while 2 <= X do
--                      {{ parity X = parity m /\ 2 <= X }} ->>  (c - OK)
--                      {{ parity (X-2) = parity m }}
--           X := X - 2
--                      {{ parity X = parity m }}
--         end
--       {{ parity X = parity m /\ ~(2 <= X) }} ->>              (b - OK)
--       {{ X = parity m }}
-- {{ X = m }} ->> (a - 성립) {{ parity X = parity m }} while 2 <= X do {{ parity X = parity m /\ 2
-- <= X }} ->> (c - 성립) {{ parity (X-2) = parity m }} X := X - 2 {{ parity X = parity m }} end {{
-- parity X = parity m /\ ~(2 <= X) }} ->> (b - 성립) {{ X = parity m }}
--
--     With this loop invariant, conditions (a), (b), and (c) are all
--     satisfied. For verifying (b), we observe that, when [X < 2], we
--     have [parity X = X] (we can easily see this in the definition of
--     [parity]).  For verifying (c), we observe that, when [2 <= X], we
--     have [parity X = parity (X-2)]. *)
-- 이 불변식은 (a), (b), (c)를 모두 만족한다. (b)는 [X < 2]이면 [parity X = X]라는 사실에서
-- 따라온다. [parity]의 정의를 보면 바로 확인할 수 있다. (c)는 [2 <= X]일 때
-- [parity X = parity (X-2)]라는 사실을 이용한다.
--
-- (** **** Exercise: 3 stars, standard, optional (parity)
-- **** 연습문제: 별 3개, 표준, 선택 (parity)
--
--     Translate the above informal decorated program into a formal one
--     and prove it correct.
-- 위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.
--
--     Hint: There are actually several possible loop invariants that all
--     lead to good proofs; one that leads to a particularly simple proof
--     is [parity X = parity m] -- or more formally, using the
--     [#] syntax to lift the application of the [parity] function
--     into the syntax of assertions, [{{ #parity X = #parity m }}]. *)
-- 힌트: 사용할 수 있는 불변식은 여러 가지다. 특히 증명이 간단해지는 후보는 [parity X = parity m]이다.
-- [parity]의 함수 적용을 [#] 표기로 단언문 구문에 넣으면 [{{ #parity X = #parity m }}]이 된다.
--
-- Definition parity_dec (m:nat) : decorated :=
--   <{
--   {{ X = m }} ->>
--   {{ FILL_IN_HERE }}
--     while 2 <= X do
--                   {{ FILL_IN_HERE }} ->>
--                   {{ FILL_IN_HERE }}
--       X := X - 2
--                   {{ FILL_IN_HERE }}
--     end
--   {{ FILL_IN_HERE }} ->>
--   {{ X = #parity m }} }>.
--
-- (** If you use the suggested loop invariant, you may find the following
--     lemmas helpful (as well as [leb_complete] and [leb_correct]). *)
-- 이 불변식을 쓴다면 [leb_complete], [leb_correct]와 함께 다음 보조정리들이 도움이 될 수 있다.
--
-- Lemma parity_ge_2 : forall x,
--   2 <= x ->
--   parity (x - 2) = parity x.
-- Proof.
--   destruct x; intros; simpl.
--   - reflexivity.
--   - destruct x; simpl.
--     + lia.
--     + rewrite sub_0_r. reflexivity.
-- Qed.
--
-- Lemma parity_lt_2 : forall x,
--   ~ 2 <= x ->
--   parity x = x.
-- Proof.
--   induction x; intros; simpl.
--   - reflexivity.
--   - destruct x.
--     + reflexivity.
--     + lia.
-- Qed.
--
-- Theorem parity_outer_triple_valid : forall m,
--   outer_triple_valid (parity_dec m).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Example: Parity
-- ### 예제: 홀짝 판별

--  Here is a cute way of computing the parity of a value initially stored
--  in `X`, due to Daniel Cristofani.
-- 다음은 Daniel Cristofani가 제안한 방법으로, `X`에 처음 저장된 값이 홀수인지 짝수인지 구한다.
--
--      {{ X = m }}
--        while 2 ≤ X do
--          X := X - 2
--        end
--      {{ X = parity m }}
--
--  The `parity` function used in the specification is defined in Lean as
--  follows:
-- 명세에 쓰인 `parity` 함수는 Lean에서 다음처럼 정의한다.

def parity : Nat → Nat
  | 0 => 0
  | 1 => 1
  | Nat.succ (Nat.succ n) => parity n

--  The postcondition does not hold at the beginning of the loop, since
--  `m = parity m` does not hold for an arbitrary `m`, so we cannot hope to
--  use that as a loop invariant. To find a loop invariant that works,
--  let's think a bit about what this loop does. On each iteration it
--  decrements `X` by `2`, which preserves the parity of `X`. So the parity
--  of `X` does not change, i.e., it is invariant. The initial value of `X`
--  is `m`, so the parity of `X` is always equal to the parity of `m`.
--  Using `parity X = parity m` as an invariant we obtain the following
--  decorated program:
-- 임의의 `m`에 대해 `m = parity m`이 성립하지 않으므로 사후조건은 루프가 시작될 때부터 성립하지
-- 않는다. 따라서 사후조건 자체를 불변식으로 쓸 수는 없다. 다른 불변식을 찾기 위해 루프가 하는 일을
-- 보자. 매번 `X`를 `2`씩 줄이므로 `X`의 홀짝성은 바뀌지 않는다. `X`의 초깃값은 `m`이니 `X`와 `m`의
-- 홀짝성은 계속 같다. 이를 `parity X = parity m`이라는 불변식으로 쓰면 다음과 같이 단언문을 채울
-- 수 있다.
--
--      {{ X = m }} ↠                                       (a - OK)
--      {{ parity X = parity m }}
--        while 2 ≤ X do
--                     {{ parity X = parity m ∧ 2 ≤ X }} ↠  (c - OK)
--                     {{ parity (X-2) = parity m }}
--          X := X - 2
--                     {{ parity X = parity m }}
--        end
--      {{ parity X = parity m ∧ ¬(2 ≤ X) }} ↠              (b - OK)
--      {{ X = parity m }}
-- {{ X = m }} ->> (a - 성립) {{ parity X = parity m }} while 2 <= X do {{ parity X = parity m /\ 2
-- <= X }} ->> (c - 성립) {{ parity (X-2) = parity m }} X := X - 2 {{ parity X = parity m }} end {{
-- parity X = parity m /\ ~(2 <= X) }} ->> (b - 성립) {{ X = parity m }}
--
--  With this loop invariant, conditions (a), (b), and (c) are all
--  satisfied. For verifying (b), we observe that, when `X < 2`, we have
--  `parity X = X` (we can easily see this in the definition of `parity`).
--  For verifying (c), we observe that, when `2 ≤ X`, we have
--  `parity X = parity (X-2)`.
-- 이 불변식은 (a), (b), (c)를 모두 만족한다. (b)는 `X < 2`이면 `parity X = X`라는 사실에서
-- 따라온다. `parity`의 정의를 보면 바로 확인할 수 있다. (c)는 `2 ≤ X`일 때
-- `parity X = parity (X-2)`라는 사실을 이용한다.

--  ### Exercise (3 stars): parity (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): parity (선택) ⭐⭐⭐

--  Translate the above informal decorated program into a formal one and
--  prove it correct.
-- 위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.
--
--  Hint: There are actually several possible loop invariants that all lead
--  to good proofs; one that leads to a particularly simple proof is
--  `parity X = parity m`. Ordinary Lean functions can be applied directly
--  to Imp variables inside assertions, so this can be written as
--  `{{ parity X = parity m }}`.
-- 힌트: 불변식은 여러 가지로 잡을 수 있다. 특히 증명이 간단한 후보는 `parity X = parity m`이다.
-- Lean에서는 단언문 안의 Imp 변수에 보통 함수를 바로 적용할 수 있으므로
-- `{{ parity X = parity m }}`이라고 쓰면 된다.

def parityDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body :=
    let inv : Assertion :=
      sorry
    let guardedInv : Assertion :=
      sorry
    let bodyPre : Assertion :=
      sorry
    let exit : Assertion :=
      sorry
    let post : Assertion :=
      fun st => st[X] = parity m
    dcom {
    ↠ {{ inv }}
    while (2 ≤ X) do
      {{ guardedInv }}
      ↠ {{ bodyPre }}
      X := X - 2 {{ inv }}
    end
      {{ exit }}
    ↠ {{ post }}
  }

--  If you use the suggested loop invariant, you may find the following two
--  lemmas helpful.
-- 제시한 불변식을 사용한다면 다음 두 보조정리가 도움이 될 수 있다.

theorem parity_ge_2 (x : Nat) (h : 2 ≤ x) :
    parity (x - 2) = parity x := by
  cases x with
  | zero => rfl
  | succ x =>
    cases x with
    | zero => lia
    | succ x =>
      -- Both sides compute to `parity x`.
-- 양변을 계산하면 모두 `parity x`가 된다.
      rfl

theorem parity_lt_2 (x : Nat) (h : ¬ 2 ≤ x) :
    parity x = x := by
  cases x with
  | zero => rfl
  | succ x =>
    cases x with
    | zero => rfl
    | succ x => lia

theorem parity_outer_triple_valid (m : Nat) :
    (parityDec m).OuterTripleValid := by
  sorry


-- (** ** Example: Finding Square Roots *)
-- ** 예제: 제곱근 찾기
--
-- (** The following program computes the integer square root of [X]
--     by naive iteration:
-- 다음 프로그램은 단순한 반복으로 [X]의 정수 제곱근을 구한다.
--
--     {{ X=m }}
--       Z := 0;
--       while (Z+1)*(Z+1) <= X do
--         Z := Z+1
--       end
--     {{ Z*Z<=m /\ m<(Z+1)*(Z+1) }}
-- *)
--
-- (** As we did before, we can try to use the postcondition as a
--     candidate loop invariant, obtaining the following decorated program:
-- 앞에서처럼 사후조건을 루프 불변식 후보로 정하고 단언문을 붙여 보자.
--
--     (1)  {{ X=m }} ->>                  (a - second conjunct of (2) WRONG!)
-- (1) {{ X=m }} ->> (a - (2)의 두 번째 조건이 성립하지 않음)
--     (2)  {{ 0*0 <= m /\ m<(0+1)*(0+1) }}
--             Z := 0
--     (3)            {{ Z*Z <= m /\ m<(Z+1)*(Z+1) }};
--             while (Z+1)*(Z+1) <= X do
--     (4)            {{ Z*Z<=m /\ m<(Z+1)*(Z+1)
--                              /\ (Z+1)*(Z+1)<=X }} ->>          (c - WRONG!)
--     (5)            {{ (Z+1)*(Z+1)<=m /\ m<((Z+1)+1)*((Z+1)+1) }}
--               Z := Z+1
--     (6)            {{ Z*Z<=m /\ m<(Z+1)*(Z+1) }}
--             end
--     (7)  {{ Z*Z<=m /\ m<(Z+1)*(Z+1) /\ ~((Z+1)*(Z+1)<=X) }} ->>    (b - OK)
--     (8)  {{ Z*Z<=m /\ m<(Z+1)*(Z+1) }}
--
--     This didn't work very well: conditions (a) and (c) both failed.
--     Looking at condition (c), we see that the second conjunct of (4)
--     is almost the same as the first conjunct of (5), except that (4)
--     mentions [X] while (5) mentions [m]. But note that [X] is never
--     assigned in this program, so we should always have [X=m]. We
--     didn't propagate this information from (1) into the loop
--     invariant, but we could!
-- 이번에는 (a)와 (c)가 모두 실패한다. (c)를 보면 (4)의 두 번째 조건과 (5)의 첫 번째 조건이 거의
-- 같은데, 한쪽에는 [X]가 있고 다른 쪽에는 [m]이 있다. 하지만 프로그램은 [X]에 값을 대입하지
-- 않으므로 [X=m]은 계속 참이다. (1)에서 얻은 이 사실을 불변식에 포함하면 된다.
--
--     Also, we don't need the second conjunct of (8), since we can
--     obtain it from the negation of the guard -- the third conjunct
--     in (7) -- again under the assumption that [X=m].  This allows
--     us to simplify a bit.
-- (8)의 두 번째 조건도 불변식 자체에 넣을 필요가 없다. [X=m]이면 루프 조건의 부정, 즉 (7)의 세
-- 번째 조건에서 그 결론을 얻을 수 있다. 그만큼 불변식을 단순하게 만들 수 있다.
--
--     So we now try [X=m /\ Z*Z <= m] as the loop invariant:
-- 이번에는 루프 불변식으로 [X=m /\ Z*Z <= m]을 써 보자.
--
--     {{ X=m }} ->>                                           (a - OK)
--     {{ X=m /\ 0*0 <= m }}
--       Z := 0
--                  {{ X=m /\ Z*Z <= m }};
--       while (Z+1)*(Z+1) <= X do
--                  {{ X=m /\ Z*Z<=m /\ (Z+1)*(Z+1)<=X }} ->>  (c - OK)
--                  {{ X=m /\ (Z+1)*(Z+1)<=m }}
--         Z := Z + 1
--                  {{ X=m /\ Z*Z<=m }}
--       end
--     {{ X=m /\ Z*Z<=m /\ ~((Z+1)*(Z+1)<=X) }} ->>            (b - OK)
--     {{ Z*Z<=m /\ m<(Z+1)*(Z+1) }}
-- {{ X=m }} ->> (a - 성립) {{ X=m /\ 0*0 <= m }} Z := 0 {{ X=m /\ Z*Z <= m }}; while (Z+1)*(Z+1)
-- <= X do {{ X=m /\ Z*Z<=m /\ (Z+1)*(Z+1)<=X }} ->> (c - 성립) {{ X=m /\ (Z+1)*(Z+1)<=m }} Z := Z
-- + 1 {{ X=m /\ Z*Z<=m }} end {{ X=m /\ Z*Z<=m /\ ~((Z+1)*(Z+1)<=X) }} ->> (b - 성립) {{ Z*Z<=m /\
-- m<(Z+1)*(Z+1) }}
--
--     This works, since conditions (a), (b), and (c) are now all
--     rather trivially satisfied.
-- 이제는 (a), (b), (c)를 모두 쉽게 확인할 수 있다.
--
--     Very often, when a variable is used in a loop in a read-only
--     fashion (i.e., it is referred to by the program or by the
--     specification, and it is not changed by the loop), it is necessary
--     to record the _fact_ that it doesn't change in the loop invariant. *)
-- 루프가 어떤 변수의 값을 읽기만 하는 경우가 있다. 프로그램이나 명세가 이 변수를 참조하지만 루프는
-- 그 값을 바꾸지 않는다. 이럴 때에는 값이 그대로라는 사실을 루프 불변식에 명시해야 하는 경우가
-- 많다.
--
-- (** **** Exercise: 3 stars, standard, optional (sqrt)
-- **** 연습문제: 별 3개, 표준, 선택 (sqrt)
--
--     Translate the above informal decorated program into a formal one
--     and prove it correct.
-- 위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.
--
--     Hint: The loop invariant here must ensure that Z*Z is consistently
--     less than or equal to X. *)
-- 힌트: 루프 불변식으로 Z*Z가 항상 X 이하임을 보장해야 한다.
--
-- Definition sqrt_dec (m:nat) : decorated :=
--   <{
--     {{ X = m }} ->>
--     {{ FILL_IN_HERE }}
--       Z := 0
--                    {{ FILL_IN_HERE }};
--       while ((Z+1)*(Z+1) <= X) do
--                    {{ FILL_IN_HERE }} ->>
--                    {{ FILL_IN_HERE }}
--         Z := Z + 1
--                    {{ FILL_IN_HERE }}
--       end
--     {{ FILL_IN_HERE }} ->>
--     {{ Z*Z<=m /\ m<(Z+1)*(Z+1) }}
--   }>.
--
-- Theorem sqrt_correct : forall m,
--   outer_triple_valid (sqrt_dec m).
-- Proof. (* FILL IN HERE *) Admitted.
--
-- (* ================================================================= *)

--  ### Example: Finding Square Roots
-- ### 예제: 제곱근 찾기

--  The following program computes the integer square root of `X` by naive
--  iteration:
-- 다음 프로그램은 단순한 반복으로 `X`의 정수 제곱근을 구한다.
--
--      {{ X=m }}
--        Z := 0;
--        while (Z+1)*(Z+1) ≤ X do
--          Z := Z+1
--        end
--      {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
--
--  As we did before, we can try to use the postcondition as a candidate
--  loop invariant, obtaining the following decorated program:
-- 앞에서처럼 사후조건을 루프 불변식 후보로 정하고 단언문을 붙여 보자.
--
--      (1)  {{ X=m }} ↠                (a - second conjunct of (2) WRONG!)
-- (1) {{ X=m }} ->> (a - (2)의 두 번째 조건이 성립하지 않음)
--      (2)  {{ 0*0 ≤ m ∧ m<(0+1)*(0+1) }}
--              Z := 0
--      (3)            {{ Z*Z ≤ m ∧ m<(Z+1)*(Z+1) }};
--              while (Z+1)*(Z+1) ≤ X do
--      (4)            {{ Z*Z≤m ∧ m<(Z+1)*(Z+1)
--                               ∧ (Z+1)*(Z+1)≤X }} ↠          (c - WRONG!)
--      (5)            {{ (Z+1)*(Z+1)≤m ∧ m<((Z+1)+1)*((Z+1)+1) }}
--                Z := Z+1
--      (6)            {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
--              end
--      (7)  {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) ∧ ¬((Z+1)*(Z+1)≤X) }} ↠      (b - OK)
--      (8)  {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
--
--  This didn't work very well: conditions (a) and (c) both failed. Looking
--  at condition (c), we see that the second conjunct of (4) is almost the
--  same as the first conjunct of (5), except that (4) mentions `X` while
-- 이번에는 (a)와 (c)가 모두 실패한다. (c)를 보면 (4)의 두 번째 조건과 (5)의 첫 번째 조건이 거의
-- 같지만, (4)에는 `X`가,
--  (5) mentions `m`. But note that `X` is never assigned in this program,
--  so we should always have `X=m`. We didn't propagate this information
--  from (1) into the loop invariant, but we could!
-- (5)에는 `m`이 나온다. 이 프로그램은 `X`에 값을 대입하지 않으므로 `X=m`은 항상 성립한다. (1)에서
-- 얻은 이 정보를 불변식에 포함하면 된다.
--
--  Also, we don't need the second conjunct of (8), since we can obtain it
--  from the negation of the guard — the third conjunct in (7) — again
--  under the assumption that `X=m`. This allows us to simplify a bit.
-- (8)의 두 번째 조건도 불변식 자체에 넣을 필요가 없다. `X=m`이면 루프 조건의 부정, 즉 (7)의 세
-- 번째 조건에서 그 결론을 얻을 수 있다. 그만큼 불변식을 단순하게 만들 수 있다.
--
--  So we now try `X=m ∧ Z*Z ≤ m` as the loop invariant:
-- 이번에는 루프 불변식으로 `X=m ∧ Z*Z ≤ m`을 써 보자.
--
--      {{ X=m }} ↠                                       (a - OK)
--      {{ X=m ∧ 0*0 ≤ m }}
--        Z := 0
--                   {{ X=m ∧ Z*Z ≤ m }};
--        while (Z+1)*(Z+1) ≤ X do
--                   {{ X=m ∧ Z*Z≤m ∧ (Z+1)*(Z+1)≤X }} ↠  (c - OK)
--                   {{ X=m ∧ (Z+1)*(Z+1)≤m }}
--          Z := Z + 1
--                   {{ X=m ∧ Z*Z≤m }}
--        end
--      {{ X=m ∧ Z*Z≤m ∧ ¬((Z+1)*(Z+1)≤X) }} ↠            (b - OK)
--      {{ Z*Z≤m ∧ m<(Z+1)*(Z+1) }}
-- {{ X=m }} ->> (a - 성립) {{ X=m /\ 0*0 <= m }} Z := 0 {{ X=m /\ Z*Z <= m }}; while (Z+1)*(Z+1)
-- <= X do {{ X=m /\ Z*Z<=m /\ (Z+1)*(Z+1)<=X }} ->> (c - 성립) {{ X=m /\ (Z+1)*(Z+1)<=m }} Z := Z
-- + 1 {{ X=m /\ Z*Z<=m }} end {{ X=m /\ Z*Z<=m /\ ~((Z+1)*(Z+1)<=X) }} ->> (b - 성립) {{ Z*Z<=m /\
-- m<(Z+1)*(Z+1) }}
--
--  This works, since conditions (a), (b), and (c) are now all rather
--  trivially satisfied.
-- 이제는 (a), (b), (c)를 모두 쉽게 확인할 수 있다.
--
--  Very often, when a variable is used in a loop in a read-only fashion
--  (i.e., it is referred to by the program or by the specification, and it
--  is not changed by the loop), it is necessary to record the *fact* that
--  it doesn't change in the loop invariant.
-- 루프가 어떤 변수의 값을 읽기만 하는 경우가 있다. 프로그램이나 명세가 이 변수를 참조하지만 루프는
-- 그 값을 바꾸지 않는다. 이럴 때에는 값이 그대로라는 사실을 루프 불변식에 명시해야 하는 경우가
-- 많다.

--  ### Exercise (3 stars): sqrt (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): sqrt (선택) ⭐⭐⭐

--  Translate the above informal decorated program into a formal one and
--  prove it correct.
-- 위에서 비형식적으로 단언문을 붙인 프로그램을 형식 구문으로 옮겨 올바름을 증명하라.
--
--  Hint: The loop invariant here must ensure that `Z*Z` is consistently
--  less than or equal to X.
-- 힌트: 루프 불변식으로 `Z*Z`가 항상 X 이하임을 보장해야 한다.

def sqrtDec (m : Nat) : Decorated where
  pre := ({{ X = m }})
  body := dcom {
    ↠ {{ sorry }}
    Z := 0 {{ sorry }};
    while ((Z + 1) * (Z + 1) ≤ X) do
      {{ sorry }}
      ↠ {{ sorry }}
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ Z * Z ≤ m ∧ m < (Z + 1) * (Z + 1) }}
  }

theorem sqrt_correct (m : Nat) :
    (sqrtDec m).OuterTripleValid := by
  sorry


-- (** ** Example: Squaring *)
-- ** 예제: 제곱하기
--
-- (** Here is a program that squares [X] by repeated addition:
-- 다음은 덧셈을 반복해 [X]의 제곱을 구하는 프로그램이다.
--
--   {{ X = m }}
--     Y := 0;
--     Z := 0;
--     while Y <> X  do
--       Z := Z + X;
--       Y := Y + 1
--     end
--   {{ Z = m*m }}
-- *)
--
-- (** The first thing to note is that the loop reads [X] but doesn't
--     change its value. As we saw in the previous example, it can be a good idea
--     in such cases to add [X = m] to the loop invariant.  The other thing
--     that we know is often useful in the loop invariant is the postcondition,
--     so let's add that too, leading to the candidate loop invariant
--     [Z = m * m /\ X = m].
-- 먼저 이 루프는 [X]를 읽기만 하고 값을 바꾸지 않는다. 앞의 예처럼 이런 경우에는 [X = m]을
-- 불변식에 넣는 것이 좋다. 사후조건도 불변식의 출발점이 될 때가 많으므로 둘을 합친
-- [Z = m * m /\ X = m]을 후보로 놓아 보자.
--
--     {{ X = m }} ->>                                       (a - WRONG)
--     {{ 0 = m*m /\ X = m }}
--       Y := 0
--                    {{ 0 = m*m /\ X = m }};
--       Z := 0
--                    {{ Z = m*m /\ X = m }};
--       while Y <> X do
--                    {{ Z = m*m /\ X = m /\ Y <> X }} ->>   (c - WRONG)
--                    {{ Z+X = m*m /\ X = m }}
--         Z := Z + X
--                    {{ Z = m*m /\ X = m }};
--         Y := Y + 1
--                    {{ Z = m*m /\ X = m }}
--       end
--     {{ Z = m*m /\ X = m /\ ~(Y <> X) }} ->>               (b - OK)
--     {{ Z = m*m }}
-- {{ X = m }} ->> (a - 성립하지 않음) {{ 0 = m*m /\ X = m }} Y := 0 {{ 0 = m*m /\ X = m }}; Z := 0
-- {{ Z = m*m /\ X = m }}; while Y <> X do {{ Z = m*m /\ X = m /\ Y <> X }} ->> (c - 성립하지 않음)
-- {{ Z+X = m*m /\ X = m }} Z := Z + X {{ Z = m*m /\ X = m }}; Y := Y + 1 {{ Z = m*m /\ X = m }}
-- end {{ Z = m*m /\ X = m /\ ~(Y <> X) }} ->> (b - 성립) {{ Z = m*m }}
--
--     Conditions (a) and (c) fail because of the [Z = m*m] part.  While
--     [Z] starts at [0] and works itself up to [m*m], we can't expect
--     [Z] to be [m*m] from the start.  If we look at how [Z] progresses
--     in the loop, after the 1st iteration [Z = m], after the 2nd
--     iteration [Z = 2*m], and at the end [Z = m*m].  Since the variable
--     [Y] tracks how many times we go through the loop, this leads us to
--     derive a new loop invariant candidate: [Z = Y*m /\ X = m].
-- [Z = m*m] 때문에 (a)와 (c)가 실패한다. [Z]는 [0]에서 시작해 [m*m]까지 커지므로 처음부터 [m*m]일
-- 수는 없다. 한 번 반복하면 [Z = m], 두 번 반복하면 [Z = 2*m]이고, 마지막에 [Z = m*m]이 된다. 반복
-- 횟수를 세는 변수가 [Y]이므로 새로운 불변식 후보는 [Z = Y*m /\ X = m]이다.
--
--     {{ X = m }} ->>                                        (a - OK)
--     {{ 0 = 0*m /\ X = m }}
--       Y := 0
--                     {{ 0 = Y*m /\ X = m }};
--       Z := 0
--                     {{ Z = Y*m /\ X = m }};
--       while Y <> X do
--                     {{ Z = Y*m /\ X = m /\ Y <> X }} ->>   (c - OK)
--                     {{ Z+X = (Y+1)*m /\ X = m }}
--         Z := Z + X
--                     {{ Z = (Y+1)*m /\ X = m }};
--         Y := Y + 1
--                     {{ Z = Y*m /\ X = m }}
--       end
--     {{ Z = Y*m /\ X = m /\ ~(Y <> X) }} ->>                (b - OK)
--     {{ Z = m*m }}
-- {{ X = m }} ->> (a - 성립) {{ 0 = 0*m /\ X = m }} Y := 0 {{ 0 = Y*m /\ X = m }}; Z := 0 {{ Z =
-- Y*m /\ X = m }}; while Y <> X do {{ Z = Y*m /\ X = m /\ Y <> X }} ->> (c - 성립) {{ Z+X =
-- (Y+1)*m /\ X = m }} Z := Z + X {{ Z = (Y+1)*m /\ X = m }}; Y := Y + 1 {{ Z = Y*m /\ X = m }} end
-- {{ Z = Y*m /\ X = m /\ ~(Y <> X) }} ->> (b - 성립) {{ Z = m*m }}
--
--     This new loop invariant makes the proof go through: all three
--     conditions are easy to check.
-- 이 불변식으로 바꾸면 세 조건을 모두 쉽게 확인할 수 있어 증명이 끝난다.
--
--     It is worth comparing the postcondition [Z = m*m] and the
--     [Z = Y*m] conjunct of the loop invariant. It is often the case
--     that one has to replace parameters with variables -- or with
--     expressions involving both variables and parameters, like
--     [m - Y] -- when going from postconditions to loop invariants. *)
-- 사후조건의 [Z = m*m]과 불변식의 [Z = Y*m]을 비교해 보자. 사후조건을 불변식으로 일반화할 때는
-- 매개변수를 프로그램 변수로 바꾸거나 [m - Y]처럼 변수와 매개변수가 함께 들어간 식으로 바꾸어야 할
-- 때가 많다.
--
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Example: Squaring
-- ### 예제: 제곱하기

--  Here is a program that squares `X` by repeated addition:
-- 다음은 덧셈을 반복해 `X`의 제곱을 구하는 프로그램이다.
--
--      {{ X = m }}
--        Y := 0;
--        Z := 0;
--        while Y ≠ X  do
--          Z := Z + X;
--          Y := Y + 1
--        end
--      {{ Z = m*m }}
--
--  The first thing to note is that the loop reads `X` but doesn't change
--  its value. As we saw in the previous example, it can be a good idea in
--  such cases to add `X = m` to the loop invariant. The other thing that
--  we know is often useful in the loop invariant is the postcondition, so
--  let's add that too, leading to the candidate loop invariant
--  `Z = m*m ∧ X = m`.
-- 먼저 이 루프는 `X`를 읽기만 하고 값을 바꾸지 않는다. 앞의 예처럼 이런 경우에는 `X = m`을
-- 불변식에 넣는 것이 좋다. 사후조건도 불변식의 출발점이 될 때가 많으므로 둘을 합친
-- `Z = m*m ∧ X = m`을 후보로 놓아 보자.
--
--      {{ X = m }} ↠                                    (a - WRONG)
--      {{ 0 = m*m ∧ X = m }}
--        Y := 0
--                     {{ 0 = m*m ∧ X = m }};
--        Z := 0
--                     {{ Z = m*m ∧ X = m }};
--        while Y ≠ X do
--                     {{ Z = m*m ∧ X = m ∧ Y ≠ X }} ↠   (c - WRONG)
--                     {{ Z+X = m*m ∧ X = m }}
--          Z := Z + X
--                     {{ Z = m*m ∧ X = m }};
--          Y := Y + 1
--                     {{ Z = m*m ∧ X = m }}
--        end
--      {{ Z = m*m ∧ X = m ∧ ¬(Y ≠ X) }} ↠               (b - OK)
--      {{ Z = m*m }}
-- {{ X = m }} ->> (a - 성립하지 않음) {{ 0 = m*m /\ X = m }} Y := 0 {{ 0 = m*m /\ X = m }}; Z := 0
-- {{ Z = m*m /\ X = m }}; while Y <> X do {{ Z = m*m /\ X = m /\ Y <> X }} ->> (c - 성립하지 않음)
-- {{ Z+X = m*m /\ X = m }} Z := Z + X {{ Z = m*m /\ X = m }}; Y := Y + 1 {{ Z = m*m /\ X = m }}
-- end {{ Z = m*m /\ X = m /\ ~(Y <> X) }} ->> (b - 성립) {{ Z = m*m }}
--
--  Conditions (a) and (c) fail because of the `Z = m*m` part. While `Z`
--  starts at `0` and works itself up to `m*m`, we can't expect `Z` to be
--  `m*m` from the start. If we look at how `Z` progresses in the loop,
--  after the 1st iteration `Z = m`, after the 2nd iteration `Z = 2*m`, and
--  at the end `Z = m*m`. Since the variable `Y` tracks how many times we
--  go through the loop, this leads us to derive a new loop invariant
--  candidate: `Z = Y*m ∧ X = m`.
-- `Z = m*m` 때문에 (a)와 (c)가 실패한다. `Z`는 `0`에서 시작해 `m*m`까지 커지므로 처음부터 `m*m`일
-- 수는 없다. 한 번 반복하면 `Z = m`, 두 번 반복하면 `Z = 2*m`이고, 마지막에 `Z = m*m`이 된다. 반복
-- 횟수를 세는 변수가 `Y`이므로 새로운 불변식 후보는 `Z = Y*m ∧ X = m`이다.
--
--      {{ X = m }} ↠                                     (a - OK)
--      {{ 0 = 0*m ∧ X = m }}
--        Y := 0
--                      {{ 0 = Y*m ∧ X = m }};
--        Z := 0
--                      {{ Z = Y*m ∧ X = m }};
--        while Y ≠ X do
--                      {{ Z = Y*m ∧ X = m ∧ Y ≠ X }} ↠   (c - OK)
--                      {{ Z+X = (Y+1)*m ∧ X = m }}
--          Z := Z + X
--                      {{ Z = (Y+1)*m ∧ X = m }};
--          Y := Y + 1
--                      {{ Z = Y*m ∧ X = m }}
--        end
--      {{ Z = Y*m ∧ X = m ∧ ¬(Y ≠ X) }} ↠                (b - OK)
--      {{ Z = m*m }}
-- {{ X = m }} ->> (a - 성립) {{ 0 = 0*m /\ X = m }} Y := 0 {{ 0 = Y*m /\ X = m }}; Z := 0 {{ Z =
-- Y*m /\ X = m }}; while Y <> X do {{ Z = Y*m /\ X = m /\ Y <> X }} ->> (c - 성립) {{ Z+X =
-- (Y+1)*m /\ X = m }} Z := Z + X {{ Z = (Y+1)*m /\ X = m }}; Y := Y + 1 {{ Z = Y*m /\ X = m }} end
-- {{ Z = Y*m /\ X = m /\ ~(Y <> X) }} ->> (b - 성립) {{ Z = m*m }}
--
--  This new loop invariant makes the proof go through: all three
--  conditions are easy to check.
-- 이 불변식으로 바꾸면 세 조건을 모두 쉽게 확인할 수 있어 증명이 끝난다.
--
--  It is worth comparing the postcondition `Z = m*m` and the `Z = Y*m`
--  conjunct of the loop invariant. It is often the case that one has to
--  replace parameters with variables — or with expressions involving both
--  variables and parameters, like `m - Y` — when going from postconditions
--  to loop invariants.
-- 사후조건의 `Z = m*m`과 불변식의 `Z = Y*m`을 비교해 보자. 사후조건을 불변식으로 일반화할 때는
-- 매개변수를 프로그램 변수로 바꾸거나 `m - Y`처럼 변수와 매개변수가 함께 들어간 식으로 바꾸어야 할
-- 때가 많다.


-- (** ** Exercise: Factorial *)
-- ** 연습문제: 계승
--
-- (** **** Exercise: 4 stars, advanced (factorial_correct)
-- **** 연습문제: 별 4개, 고급 (factorial_correct)
--
--     Recall that [n!] denotes the factorial of [n] (i.e., [n! =
--     1*2*...*n]).  Formally, the factorial function is defined
--     recursively in the Rocq standard library in a way that is
--     equivalent to the following:
-- [n!]은 [n]의 계승, 즉 [n! = 1*2*...*n]을 뜻한다. Rocq 표준 라이브러리는 계승 함수를 다음과
-- 동등한 방식으로 재귀적으로 정의한다.
--
--     Fixpoint fact (n : nat) : nat :=
--       match n with
--       | O => 1
--       | S n' => n * (fact n')
--       end.
-- *)
--
-- Compute fact 5. (* ==> 120 *)
--
-- (** First, write the Imp program [factorial] that calculates the factorial
--     of the number initially stored in the variable [X] and puts it in
--     the variable [Y]. *)
-- 먼저 변수 [X]의 초깃값에 대한 계승을 계산해 [Y]에 저장하는 Imp 프로그램 [factorial]을 작성하라.
--
-- (** Using your definition [factorial] and [slow_assignment_dec] as a
--     guide, write a formal decorated program [factorial_dec] that
--     implements the factorial function.  Hint: recall the use of [#]
--     in assertions to apply a function to an Imp variable.
-- 방금 정의한 [factorial]과 [slow_assignment_dec]를 참고해 계승을 구하는 형식 프로그램
-- [factorial_dec]에 단언문을 붙여라. 힌트: 단언문에서 Imp 변수에 함수를 적용하는 데 쓰는 [#]
-- 표기를 떠올려 보라.
--
--     Fill in the blanks and finish the proof of correctness. Bear in mind
--     that we are working with natural numbers, for which both division
--     and subtraction can behave differently than with real numbers.
--     Excluding both operations from your loop invariant is advisable!
-- 빈칸을 채우고 정확성 증명을 마무리하라. 여기서 다루는 수는 자연수이므로 나눗셈과 뺄셈의 결과가
-- 실수에서와 다를 수 있다. 가능하면 두 연산 모두 루프 불변식에서 피하는 것이 좋다.
--
--     Then state a theorem named [factorial_correct] that says
--     [factorial_dec] is correct, and prove the theorem.  If all goes
--     well, [verify] will leave you with just two subgoals, each of
--     which requires establishing some mathematical property of [fact],
--     rather than proving anything about your program.
-- 이어서 [factorial_dec]가 올바르다는 정리 [factorial_correct]를 쓰고 증명하라. 잘 작성했다면
-- [verify]를 적용한 뒤에는 두 하위 목표만 남는다. 둘 다 프로그램의 성질이 아니라 [fact]의 수학적
-- 성질을 증명하는 문제다.
--
--     Hint: if those two subgoals become tedious to prove, give some
--     thought to how you could restate your assertions such that the
--     mathematical operations are more amenable to manipulation in Rocq.
--     For example, recall that [1 + ...] is easier to work with than
--     [... + 1]. *)
-- 힌트: 두 하위 목표의 증명이 번거롭다면, Rocq에서 계산을 다루기 쉽도록 단언문을 다시 쓸 수 있는지
-- 생각해 보라. 예를 들어 [... + 1]보다 [1 + ...]을 다루기 쉽다는 점을 떠올려 보라.
--
-- Example factorial_dec (m:nat) : decorated
-- (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
--
-- (* FILL IN HERE *)
--
-- Theorem factorial_correct: forall m,
--   outer_triple_valid (factorial_dec m).
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Exercise: Factorial
-- ### 연습문제: 계승

--  ### Exercise (4 stars): factorial_correct (Advanced) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): factorial_correct (고급) ⭐⭐⭐⭐

--  Recall that `n!` denotes the factorial of `n` (i.e., `n! =
--  1*2*...*n`).
--  We can define the factorial function recursively in Lean as follows:
-- `n!`은 `n`의 계승이다. 즉 `n! = 1*2*...*n`이다. Lean에서는 다음과 같이 재귀 함수로 정의할 수
-- 있다.

def fact : Nat → Nat
  | 0 => 1
  | Nat.succ n => Nat.succ n * fact n

#eval fact 5

--  First, write the Imp program `factorial` that calculates the factorial
--  of the number initially stored in the variable `X` and puts it in the
--  variable `Y`.
-- 먼저 변수 `X`의 초깃값에 대한 계승을 계산해 `Y`에 저장하는 Imp 프로그램 `factorial`을 작성하라.
--
--  Using your definition `factorial` and `slowAssignmentDec` as a guide,
--  write a formal decorated program `factorialDec` that implements the
--  factorial function. Ordinary Lean functions such as `fact` can be
--  applied directly to Imp variables inside assertions.
-- 방금 정의한 `factorial`과 `slowAssignmentDec`를 참고해 계승을 계산하는 프로그램에 단언문을
-- 붙이고 `factorialDec`로 정의하라. 단언문 안에서는 `fact`처럼 일반적인 Lean 함수를 Imp 변수에
-- 바로 적용할 수 있다.
--
--  Fill in the blanks and finish the proof of correctness. Bear in mind
--  that we are working with natural numbers, for which both division and
--  subtraction can behave differently than with real numbers. Excluding
--  both operations from your loop invariant is advisable!
-- 빈칸을 채우고 정확성 증명을 마무리하라. 여기서 다루는 수는 자연수이므로 나눗셈과 뺄셈의 결과가
-- 실수에서와 다를 수 있다. 가능하면 두 연산 모두 루프 불변식에서 피하는 것이 좋다.
--
--  Then state a theorem named `factorial_correct` that says `factorialDec`
--  is correct, and prove the theorem. If all goes well, `verify` will
--  leave you with just two subgoals, each of which requires establishing
--  some mathematical property of `fact`, rather than proving anything
--  about your program.
-- 이어서 `factorialDec`가 올바르다는 정리 `factorial_correct`를 쓰고 증명하라. 잘 작성했다면
-- `verify`를 적용한 뒤에는 두 하위 목표만 남는다. 둘 다 프로그램의 성질이 아니라 `fact`의 수학적
-- 성질을 증명하는 문제다.
--
--  Hint: if those two subgoals become tedious to prove, give some thought
--  to how you could restate your assertions such that the mathematical
--  operations are more amenable to manipulation in Lean. For example,
--  recall that `1 + ...` is easier to work with than `... + 1`.
-- 힌트: 두 하위 목표의 증명이 번거롭다면, Lean에서 계산을 다루기 쉽도록 단언문을 다시 쓸 수 있는지
-- 생각해 보라. 예를 들어 `... + 1`보다 `1 + ...`을 다루기 쉽다는 점을 떠올려 보라.

def factorialDec (m : Nat) : Decorated := sorry

theorem fact_sub_one (m : Nat) (h : m ≠ 0) :
    m * fact (m - 1) = fact m := by
  sorry

theorem factorial_correct (m : Nat) :
    (factorialDec m).OuterTripleValid := by
  sorry


-- (** ** Exercise: Minimum *)
-- ** 연습문제: 최솟값
--
-- (** **** Exercise: 3 stars, advanced (minimum_correct)
-- **** 연습문제: 별 3개, 고급 (minimum_correct)
--
--     Fill in decorations for the following program and prove them
--     correct.  As with [factorial], be careful about mathematical
--     reasoning involving natural numbers, especially subtraction.
-- 다음 프로그램에 단언문을 붙이고 올바름을 증명하라. [factorial]에서와 마찬가지로 자연수 연산,
-- 특히 뺄셈을 다룰 때 주의하라.
--
--     Also, remember that applications of Rocq functions in assertions
--     need an [ap] or [ap2] to be parsed correctly.  E.g., [min a b]
--     needs to be written [ap2 min a b] in an assertion.
-- 단언문 안에서 Rocq 함수 적용이 올바르게 파싱되려면 [ap]나 [ap2]를 써야 한다. 예를 들어 [min a b]는
-- 단언문에서 [ap2 min a b]로 적는다.
--
--     You may find [andb_true_eq] useful (perhaps after using symmetry
--     to get an equality the right way around). *)
-- [andb_true_eq]가 도움이 될 수 있다. 필요하면 먼저 대칭성을 적용해 등식의 방향을 맞추어라.
--
-- Definition minimum_dec (a b : nat) : decorated :=
--   <{
--     {{ True }} ->>
--     {{ FILL_IN_HERE }}
--       X := a
--              {{ FILL_IN_HERE }};
--       Y := b
--              {{ FILL_IN_HERE }};
--       Z := 0
--              {{ FILL_IN_HERE }};
--       while X <> 0 && Y <> 0 do
--              {{ FILL_IN_HERE }} ->>
--              {{ FILL_IN_HERE }}
--         X := X - 1
--              {{ FILL_IN_HERE }};
--         Y := Y - 1
--              {{ FILL_IN_HERE }};
--         Z := Z + 1
--              {{ FILL_IN_HERE }}
--       end
--     {{ FILL_IN_HERE }} ->>
--     {{ Z = #min a b }}
--   }>.
--
-- Theorem minimum_correct : forall a b,
--   outer_triple_valid (minimum_dec a b).
-- Proof. (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Exercise: Minimum
-- ### 연습문제: 최솟값

--  ### Exercise (3 stars): minimum_correct (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개): minimum_correct (고급) ⭐⭐⭐

--  Fill in decorations for the following program and prove them correct.
--  As with `factorial`, be careful about mathematical reasoning involving
--  natural numbers, especially subtraction.
-- 다음 프로그램에 단언문을 붙이고 올바름을 증명하라. `factorial`에서와 마찬가지로 자연수 연산,
-- 특히 뺄셈을 다룰 때 주의하라.
--
--  Lean functions can be applied directly inside assertions. For example,
--  the minimum of `a` and `b` can be written `Nat.min a b`.
-- Lean 함수는 단언문 안에서도 바로 적용할 수 있다. 예를 들어 `a`와 `b`의 최솟값은 `Nat.min a b`로
-- 쓴다.

def minimumDec (a b : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := ~(Aexp.num a) {{
      sorry
    }};
    Y := ~(Aexp.num b) {{
      sorry
    }};
    Z := 0 {{
      sorry
    }};
    while (X ≠ 0 ∧ Y ≠ 0) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X - 1 {{
        sorry
      }};
      Y := Y - 1 {{
        sorry
      }};
      Z := Z + 1 {{
        sorry
      }}
    end
      {{ sorry }}
    ↠ {{ Z = Nat.min a b }}
  }

theorem minimum_correct (a b : Nat) :
    (minimumDec a b).OuterTripleValid := by
  sorry


-- (** ** Exercise: Two Loops *)
-- ** 연습문제: 두 개의 루프
--
-- (** **** Exercise: 3 stars, standard (two_loops)
-- **** 연습문제: 별 3개, 표준 (two_loops)
--
--     Here is a pretty inefficient way of adding 3 numbers:
-- 다음은 세 수를 더하는 꽤 비효율적인 방법이다.
--
--      X := 0;
--      Y := 0;
--      Z := c;
--      while X <> a do
--        X := X + 1;
--        Z := Z + 1
--      end;
--      while Y <> b do
--        Y := Y + 1;
--        Z := Z + 1
--      end
--
--     Show that it does what it should by completing the
--     following decorated program.
-- 다음 프로그램에 단언문을 채워 의도한 계산을 수행한다는 것을 보여라.
-- *)
-- Definition two_loops_dec (a b c : nat) : decorated :=
--   <{
--     {{ True }} ->>
--     {{ FILL_IN_HERE }}
--       X := 0
--                    {{ FILL_IN_HERE }};
--       Y := 0
--                    {{ FILL_IN_HERE }};
--       Z := c
--                    {{ FILL_IN_HERE }};
--       while X <> a do
--                    {{ FILL_IN_HERE }} ->>
--                    {{ FILL_IN_HERE }}
--         X := X + 1
--                    {{ FILL_IN_HERE }};
--         Z := Z + 1
--                    {{ FILL_IN_HERE }}
--       end
--                    {{ FILL_IN_HERE }} ->>
--                    {{ FILL_IN_HERE }};
--       while Y <> b do
--                    {{ FILL_IN_HERE }} ->>
--                    {{ FILL_IN_HERE }}
--         Y := Y + 1
--                    {{ FILL_IN_HERE }};
--         Z := Z + 1
--                    {{ FILL_IN_HERE }}
--       end
--     {{ FILL_IN_HERE }} ->>
--     {{ Z = a + b + c }}
--   }>.
--
-- Theorem two_loops : forall a b c,
--   outer_triple_valid (two_loops_dec a b c).
-- Proof.
--   (* FILL IN HERE *) Admitted.
--
-- (** [] *)
--
-- (* ================================================================= *)

--  ### Exercise: Two Loops
-- ### 연습문제: 두 개의 루프

--  ### Exercise (3 stars): two_loops ⭐⭐⭐
-- ### 연습문제(별 3개): two_loops ⭐⭐⭐

--  Here is a pretty inefficient way of adding 3 numbers:
-- 다음은 세 수를 더하는 꽤 비효율적인 방법이다.
--
--      X := 0;
--      Y := 0;
--      Z := c;
--      while X ≠ a do
--        X := X + 1;
--        Z := Z + 1
--      end;
--      while Y ≠ b do
--        Y := Y + 1;
--        Z := Z + 1
--      end
--
--  Show that it does what it should by completing the following decorated
--  program.
-- 다음 프로그램에 단언문을 채워 의도한 계산을 수행한다는 것을 보여라.

def twoLoopsDec (a b c : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := 0 {{ sorry }};
    Y := 0 {{ sorry }};
    Z := ~(Aexp.num c) {{
      sorry
    }};
    (while (X ≠ ~(Aexp.num a)) do
      {{ sorry }}
      ↠ {{ sorry }}
      X := X + 1 {{
        sorry
      }};
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ sorry }});
    while (Y ≠ ~(Aexp.num b)) do
      {{ sorry }}
      ↠ {{ sorry }}
      Y := Y + 1 {{ sorry }};
      Z := Z + 1 {{ sorry }}
    end
      {{ sorry }}
    ↠ {{ Z = a + b + c }}
  }

theorem two_loops (a b c : Nat) :
    (twoLoopsDec a b c).OuterTripleValid := by
  sorry


-- (** ** Exercise: Power Series *)
-- ** 연습문제: 거듭제곱의 합
--
-- (** **** Exercise: 4 stars, standard, optional (dpow2)
-- **** 연습문제: 별 4개, 표준, 선택 (dpow2)
--
--     Here is a program that computes the series:
--     [1 + 2 + 2^2 + ... + 2^m = 2^(m+1) - 1]
-- 다음 프로그램은 [1 + 2 + 2^2 + ... + 2^m = 2^(m+1) - 1]이라는 급수의 합을 계산한다.
--
--     X := 0;
--     Y := 1;
--     Z := 1;
--     while X <> m do
--       Z := 2 * Z;
--       Y := Y + Z;
--       X := X + 1
--     end
--
--     Turn this into a decorated program and prove it correct. *)
-- 이 프로그램에 단언문을 붙이고 정확성을 증명하라.
--
-- Fixpoint pow2 n :=
--   match n with
--   | 0 => 1
--   | S n' => 2 * (pow2 n')
--   end.
--
-- Definition dpow2_dec (n : nat) :=
--   <{
--     {{ True }} ->>
--     {{ FILL_IN_HERE }}
--       X := 0
--                {{ FILL_IN_HERE }};
--       Y := 1
--                {{ FILL_IN_HERE }};
--       Z := 1
--                {{ FILL_IN_HERE }};
--       while X <> n do
--                {{ FILL_IN_HERE }} ->>
--                {{ FILL_IN_HERE }}
--         Z := 2 * Z
--                {{ FILL_IN_HERE }};
--         Y := Y + Z
--                {{ FILL_IN_HERE }};
--         X := X + 1
--                {{ FILL_IN_HERE }}
--       end
--     {{ FILL_IN_HERE }} ->>
--     {{ Y = #pow2 (n+1) - 1 }}
--   }>.
--
-- (** Some lemmas that you may find useful... *)
-- 다음 보조정리들이 도움이 될 수 있다.
--
-- Lemma pow2_plus_1 : forall n,
--   pow2 (n+1) = pow2 n + pow2 n.
-- Proof.
--   induction n; simpl.
--   - reflexivity.
--   - lia.
-- Qed.
--
-- Lemma pow2_le_1 : forall n, pow2 n >= 1.
-- Proof.
--   induction n; simpl; [constructor | lia].
-- Qed.
--
-- (** The main correctness theorem: *)
-- 정확성을 나타내는 주된 정리는 다음과 같다.
--
-- Theorem dpow2_down_correct : forall n,
--   outer_triple_valid (dpow2_dec n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced, optional (fib_eqn)
-- **** 연습문제: 별 2개, 고급, 선택 (fib_eqn)
--
--     The Fibonacci function is usually written like this:
-- 피보나치 함수는 보통 다음과 같이 쓴다.
--
--       Fixpoint fib n :=
--         match n with
--         | 0 => 1
--         | 1 => 1
--         | _ => fib (pred n) + fib (pred (pred n))
--         end.
--
--    This doesn't pass Rocq's termination checker, but here is a
--    slightly clunkier definition that does: *)
-- 이 정의는 Rocq의 종료 검사를 통과하지 못한다. 조금 번거롭지만 다음처럼 쓰면 검사를 통과한다.
--
-- Fixpoint fib n :=
--   match n with
--   | 0 => 1
--   | S n' => match n' with
--             | 0 => 1
--             | S n'' => fib n' + fib n''
--             end
--   end.
--
-- (** Prove that [fib] satisfies the following equation.  You will need this
--     as a lemma in the next exercise. *)
-- [fib]이 다음 등식을 만족함을 증명하라. 다음 연습문제에서 이 결과를 보조정리로 쓸 것이다.
--
-- Lemma fib_eqn : forall n,
--   n > 0 ->
--   fib n + fib (pred n) = fib (1 + n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 4 stars, advanced, optional (fib)
-- **** 연습문제: 별 4개, 고급, 선택 (fib)
--
--     The following Imp program leaves the value of [fib n] in the
--     variable [Y] when it terminates:
-- 다음 Imp 프로그램은 종료할 때 변수 [Y]에 [fib n]을 남긴다.
--
--     X := 1;
--     Y := 1;
--     Z := 1;
--     while X <> 1 + n do
--       T := Z;
--       Z := Z + Y;
--       Y := T;
--       X := 1 + X
--     end
--
--     Fill in the following definition of [dfib] and prove that it
--     satisfies this specification:
-- [dfib]의 정의를 완성하고 다음 명세를 만족함을 증명하라.
--
--       {{ True }} dfib {{ Y = fib n }}
--
--     You will need many uses of [ap] in your assertions.
--     If all goes well, your proof will be very brief.
-- 단언문에 [ap]를 여러 번 써야 한다. 잘 작성했다면 증명 자체는 아주 짧다.
-- *)
--
-- Definition T : string := "T".
--
-- Definition dfib (n : nat) : decorated :=
--   <{
--     {{ True }} ->>
--     {{ FILL_IN_HERE }}
--     X := 1
--                 {{ FILL_IN_HERE }} ;
--     Y := 1
--                 {{ FILL_IN_HERE }} ;
--     Z := 1
--                 {{ FILL_IN_HERE }} ;
--     while X <> 1 + n do
--                   {{ FILL_IN_HERE }} ->>
--                   {{ FILL_IN_HERE }}
--       T := Z
--                   {{ FILL_IN_HERE }};
--       Z := Z + Y
--                   {{ FILL_IN_HERE }};
--       Y := T
--                   {{ FILL_IN_HERE }};
--       X := 1 + X
--                   {{ FILL_IN_HERE }}
--     end
--     {{ FILL_IN_HERE }} ->>
--     {{ Y = #fib n }}
--    }>.
--
-- Theorem dfib_correct : forall n,
--   outer_triple_valid (dfib n).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 5 stars, advanced, optional (improve_dcom)
-- **** 연습문제: 별 5개, 고급, 선택 (improve_dcom)
--
--     The formal decorated programs defined above are intended
--     to look as similar as possible to the informal ones defined
--     earlier.  If we drop this requirement, we can eliminate almost all
--     annotations, just requiring final postconditions and loop
--     invariants to be provided explicitly.  Do this -- i.e., define a
--     new version of dcom with as few annotations as possible and adapt
--     the rest of the formal development leading up to the
--     [verification_correct] theorem. *)
-- 앞에서 정의한 형식 프로그램은 비형식적으로 단언문을 붙인 프로그램과 최대한 비슷하게 보이도록
-- 설계했다. 이 제약을 없애면 최종 사후조건과 루프 불변식만 명시하고 나머지 단언문은 거의 모두
-- 생략할 수 있다. 단언문을 최소화한 새 버전의 dcom을 정의하고 [verification_correct] 정리까지의
-- 형식화를 이에 맞게 수정하라.
--
-- (* FILL IN HERE
--
--     [] *)
--
-- (* ################################################################# *)
-- (** * Weakest Preconditions (Optional) *)
-- * 최약 사전조건 (선택)
--
-- (** Some preconditions are more interesting than others.
--     For example, the Hoare triple
-- 어떤 사전조건은 다른 사전조건보다 더 많은 정보를 준다. 예를 들어 다음 호어 트리플을 보자.
--
--       {{ False }}  X := Y + 1  {{ X <= 5 }}
--
--     is _not_ very interesting: although it is perfectly valid , it
--     tells us nothing useful.  Since the precondition isn't
--     satisfied by any state, it doesn't describe any situations where
--     we can use the command [X := Y + 1] to achieve the postcondition
--     [X <= 5].
-- 이 트리플은 타당하지만 프로그램을 언제 쓸 수 있는지는 알려 주지 않는다. 사전조건을 만족하는
-- 상태가 하나도 없으므로 [X := Y + 1]을 실행해 사후조건 [X <= 5]을 얻을 수 있는 상황을 제시하지
-- 못한다.
--
--     By contrast,
-- 다음 트리플을 보자.
--
--       {{ Y <= 4 /\ Z = 0 }}  X := Y + 1 {{ X <= 5 }}
--
--     has a useful precondition: it tells us that, if we can somehow
--     create a situation in which we know that [Y <= 4 /\ Z = 0], then
--     running this command will produce a state satisfying the
--     postcondition.  However, this precondition is not as useful as it
--     could be, because the [Z = 0] clause in the precondition actually
--     has nothing to do with the postcondition [X <= 5].
-- 이 사전조건은 쓸모가 있다. [Y <= 4 /\ Z = 0]인 상태를 준비하면 이 명령을 실행한 뒤 사후조건이
-- 성립한다는 것을 알려 준다. 하지만 [Z = 0]은 사후조건 [X <= 5]와 아무 관련이 없으므로 필요
-- 이상으로 강한 조건이다.
--
--     The _most_ useful precondition for this command is this one:
-- 이 명령에 가장 유용한 사전조건은 다음과 같다.
--
--       {{ Y <= 4 }}  X := Y + 1  {{ X <= 5 }}
--
--     The assertion [Y <= 4] is called the _weakest precondition_ of
--     [X := Y + 1] with respect to the postcondition [X <= 5]. *)
-- [Y <= 4]를 사후조건 [X <= 5]에 대한 명령 [X := Y + 1]의 최약 사전조건이라고 한다.
--
-- (** Assertion [Y <= 4] is a _weakest precondition_ of command [X :=
--     Y + 1] with respect to postcondition [X <= 5].  Think of _weakest_
--     here as meaning "easiest to satisfy": a weakest precondition is
--     one that as many states as possible can satisfy. *)
-- [Y <= 4]는 사후조건 [X <= 5]에 대한 [X := Y + 1]의 최약 사전조건이다. 여기서 ‘가장 약하다’는
-- 말은 ‘가장 만족시키기 쉽다’는 뜻이다. 최약 사전조건은 가능한 한 많은 상태를 허용한다.
--
-- (** [P] is a weakest precondition of command [c] for postcondition [Q]
--     if
-- [P]가 사후조건 [Q]에 대한 명령 [c]의 최약 사전조건이려면 다음 두 가지를 만족해야 한다.
--
--       - [P] is a precondition, that is, [{{P}} c {{Q}}]; and
-- - [P]가 사전조건이다. 즉 [{{P}} c {{Q}}]가 성립한다.
--       - [P] is at least as weak as all other preconditions, that is,
--         if [{{P'}} c {{Q}}] then [P' ->> P].
-- - [P]가 다른 어떤 사전조건보다 강하지 않다. 즉 [{{P'}} c {{Q}}]이면 [P' ->> P]이다.
--  *)
--
-- (** Note that weakest preconditions need not be unique.  For
--     example, [Y <= 4] was a weakest precondition above, but so are the
--     logically equivalent assertions [Y < 5], [Y <= 2 * 2], etc.
--     It is easy to show that any two weakest preconditions [P] and [P']
--     of a command [c] with respect to postcondition [Q] are logically
--     equivalent; that is, [P <<->> P']. *)
-- 최약 사전조건을 나타내는 식은 여러 개일 수 있다. 위에서는 [Y <= 4]를 썼지만 논리적으로 동치인
-- [Y < 5], [Y <= 2 * 2]도 최약 사전조건이다. 같은 명령 [c]와 사후조건 [Q]에 대한 두 최약 사전조건
-- [P]와 [P']는 항상 논리적으로 동치다. 즉 [P <<->> P']임을 쉽게 보일 수 있다.
--
-- Definition is_wp P c Q :=
--   {{P}} c {{Q}} /\
--   forall P', {{P'}} c {{Q}} -> (P' ->> P).
--
-- (** **** Exercise: 1 star, standard, optional (wp)
-- **** 연습문제: 별 1개, 표준, 선택 (wp)
--
--     What are weakest preconditions of the following commands
--     for the following postconditions?
-- 다음 각 명령과 사후조건에 대한 최약 사전조건을 구하라.
--
--   1) {{ ? }}  skip  {{ X = 5 }}
--
--   2) {{ ? }}  X := Y + Z {{ X = 5 }}
--
--   3) {{ ? }}  X := Y  {{ X = Y }}
--
--   4) {{ ? }}
--      if X = 0 then Y := Z + 1 else Y := W + 2 end
--      {{ Y = 5 }}
--
--   5) {{ ? }}
--      X := 5
--      {{ X = 0 }}
--
--   6) {{ ? }}
--      while true do X := 0 end
--      {{ X = 0 }}
-- *)
-- (* FILL IN HERE
--
--     [] *)
--
-- (** **** Exercise: 3 stars, advanced, optional (is_wp)
-- **** 연습문제: 별 3개, 고급, 선택 (is_wp)
--
--     Prove formally, using the definition of [valid_hoare_triple], that [Y <= 4]
--     is indeed a weakest precondition of [X := Y + 1] with respect to
--     postcondition [X <= 5].
-- [valid_hoare_triple]의 정의를 사용해 [Y <= 4]가 사후조건 [X <= 5]에 대한 명령 [X := Y + 1]의
-- 최약 사전조건임을 형식적으로 증명하라.
--
--     Note: we have to put parentheses around the inputs to [is_wp] to
--     prevent Rocq from parsing those three things as a Hoare triple.
-- 참고로 [is_wp]의 인자들에 괄호를 씌운 것은 Rocq가 세 인자를 하나의 호어 트리플로 해석하지 않도록
-- 하기 위해서다.
--  *)
--
-- Theorem is_wp_example :
--   is_wp ({{ Y <= 4 }}) (<{X := Y + 1}>) ({{ X <= 5 }}).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced, optional (hoare_asgn_weakest)
-- **** 연습문제: 별 2개, 고급, 선택 (hoare_asgn_weakest)
--
--     Show that the precondition in the rule [hoare_asgn] is in fact the
--     weakest precondition. *)
-- [hoare_asgn] 규칙의 사전조건이 실제로 최약 사전조건임을 보여라.
--
-- Theorem hoare_asgn_weakest : forall Q X a,
--   is_wp ({{ Q [X |-> a] }}) <{ X := a }> Q.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
--
-- (** **** Exercise: 2 stars, advanced, optional (hoare_havoc_weakest)
-- **** 연습문제: 별 2개, 고급, 선택 (hoare_havoc_weakest)
--
--     Show that your [havoc_pre] function from the [himp_hoare] exercise
--     in the [Hoare] chapter returns a weakest precondition. *)
-- [Hoare] 장의 [himp_hoare] 연습문제에서 정의한 [havoc_pre] 함수가 최약 사전조건을 돌려준다는 것을
-- 보여라.
-- Module Himp2.
-- Import Himp.
--
-- Lemma hoare_havoc_weakest : forall (P Q : Assertion) (X : string),
--   {{ P }} havoc X {{ Q }} ->
--   P ->> havoc_pre X Q.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- End Himp2.
-- (** [] *)
--
-- (* 2026-08-24 09:57 *)

--  ### Exercise: Power Series
-- ### 연습문제: 거듭제곱의 합

--  ### Exercise (4 stars): dpow2 (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): dpow2 (선택) ⭐⭐⭐⭐

--  Here is a program that computes the series:
--  `1 + 2 + 2^2 + ... + 2^m = 2^(m+1) - 1`
-- 다음 프로그램은 급수의 합 `1 + 2 + 2^2 + ... + 2^m = 2^(m+1) - 1`을 계산한다.
--
--      X := 0;
--      Y := 1;
--      Z := 1;
--      while X ≠ m do
--        Z := 2 * Z;
--        Y := Y + Z;
--        X := X + 1
--      end
--
--  Turn this into a decorated program and prove it correct.
-- 이 프로그램에 단언문을 붙이고 정확성을 증명하라.

def pow2 : Nat → Nat
  | 0 => 1
  | Nat.succ n => 2 * pow2 n

def dpow2Dec (n : Nat) : Decorated where
  pre := ({{ True }})
  body := dcom {
    ↠ {{ sorry }}
    X := 0 {{
      sorry
    }};
    Y := 1 {{
      sorry
    }};
    Z := 1 {{
      sorry
    }};
    while (X ≠ ~(Aexp.num n)) do
      {{ sorry }}
      ↠ {{ sorry }}
      Z := 2 * Z {{
        sorry
      }};
      Y := Y + Z {{
        sorry
      }};
      X := X + 1 {{
        sorry
      }}
    end
      {{ sorry }}
    ↠ {{ Y = pow2 (n + 1) - 1 }}
  }

--  Some lemmas that you may find useful...
-- 다음 보조정리들이 도움이 될 수 있다.

theorem pow2_add_one (n : Nat) :
    pow2 (n + 1) = pow2 n + pow2 n := by
  simp only [pow2]
  lia

theorem one_le_pow2 (n : Nat) : 1 ≤ pow2 n := by
  induction n with
  | zero => constructor
  | succ n ih =>
    simp only [pow2]
    lia

--  The main correctness theorem:
-- 정확성을 나타내는 주된 정리는 다음과 같다.

theorem dpow2_down_correct (n : Nat) :
    (dpow2Dec n).OuterTripleValid := by
  sorry

--  ### Exercise (2 stars): fib_eqn (Advanced, Optional) ⭐⭐
-- ### 연습문제(별 2개): fib_eqn (고급, 선택) ⭐⭐

--  The Fibonacci function is characterized by the equations
-- 피보나치 함수는 다음 식들로 결정된다.
--
--      fib 0 = 1
--      fib 1 = 1
--      fib (n + 2) = fib (n + 1) + fib n
--
--  This recurrence can be defined structurally in Lean as follows:
-- Lean에서는 이 점화식을 다음처럼 구조적 재귀로 정의할 수 있다.

def fib : Nat → Nat
  | 0 => 1
  | Nat.succ 0 => 1
  | Nat.succ (Nat.succ n) => fib (Nat.succ n) + fib n

--  Prove that `fib` satisfies the following equation. You will need this
--  as a lemma in the next exercise.
-- `fib`이 다음 등식을 만족함을 증명하라. 다음 연습문제에서 이 결과를 보조정리로 쓸 것이다.

theorem fib_eqn (n : Nat) (h : n > 0) :
    fib n + fib (Nat.pred n) = fib (1 + n) := by
  sorry

--  ### Exercise (4 stars): fib (Advanced, Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): fib (고급, 선택) ⭐⭐⭐⭐

--  The following Imp program leaves the value of `fib n` in the variable
--  `Y` when it terminates:
-- 다음 Imp 프로그램은 종료할 때 변수 `Y`에 `fib n`의 값을 남긴다.
--
--      X := 1;
--      Y := 1;
--      Z := 1;
--      while X ≠ 1 + n do
--        T := Z;
--        Z := Z + Y;
--        Y := T;
--        X := 1 + X
--      end
--
--  Fill in the following definition of `dfib` and prove that it satisfies
--  this specification:
-- 다음 `dfib`의 정의를 완성하고 아래 명세를 만족한다는 것을 증명하라.
--
--      {{ True }} dfib {{ Y = fib n }}
--
--  Ordinary Lean function application can be used in the assertions. If
--  all goes well, your proof will be very brief.
-- 단언문 안에서도 Lean의 일반적인 함수 적용 문법을 쓸 수 있다. 잘 작성했다면 증명은 매우 짧다.

def T : Ident := "T"

def dfib (n : Nat) : Decorated where
  pre := ({{ True }})
  body :=
    let init : Assertion :=
      sorry
    let afterX : Assertion :=
      sorry
    let afterY : Assertion :=
      sorry
    let inv : Assertion :=
      sorry
    let guardedInv : Assertion :=
      sorry
    let bodyPre : Assertion :=
      sorry
    let afterT : Assertion :=
      sorry
    let afterZ : Assertion :=
      sorry
    let afterYBody : Assertion :=
      sorry
    let exit : Assertion :=
      sorry
    dcom {
      ↠ {{ init }}
      X := 1 {{ afterX }};
      Y := 1 {{ afterY }};
      Z := 1 {{ inv }};
      while (X ≠ ~(Aexp.num (1 + n))) do
        {{ guardedInv }}
        ↠ {{ bodyPre }}
        T := Z {{ afterT }};
        Z := Z + Y {{ afterZ }};
        Y := T {{ afterYBody }};
        X := 1 + X {{ inv }}
      end
        {{ exit }}
      ↠ {{ Y = fib n }}
    }

theorem dfib_correct (n : Nat) :
    (dfib n).OuterTripleValid := by
  sorry

--  ### Exercise (5 stars): improve_dcom (Advanced, Optional) ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): improve_dcom (고급, 선택) ⭐⭐⭐⭐⭐

--  The formal decorated programs defined above are intended to look as
--  similar as possible to the informal ones defined earlier. If we drop
--  this requirement, we can eliminate almost all annotations, just
--  requiring final postconditions and loop invariants to be provided
--  explicitly. Do this — i.e., define a new version of `DCom` with as few
--  annotations as possible and adapt the rest of the formal development
--  leading up to the `verification_correct` theorem.
-- 앞에서 정의한 형식 프로그램은 비형식적으로 단언문을 붙인 프로그램과 최대한 비슷하게 보이도록
-- 설계했다. 이 제약을 없애면 최종 사후조건과 루프 불변식만 명시하고 나머지 단언문은 거의 모두
-- 생략할 수 있다. 단언문을 최소화한 새 버전의 `DCom`을 정의하고 `verification_correct` 정리까지의
-- 형식화를 이에 맞게 수정하라.

namespace SparseAnnotations

end SparseAnnotations

--  ## Weakest Preconditions
-- ## 최약 사전조건

--  Some preconditions are more interesting than others. For example, the
--  Hoare triple
-- 어떤 사전조건은 다른 사전조건보다 더 많은 정보를 준다. 예를 들어 다음 호어 트리플을 보자.
--
--      {{ False }}  X := Y + 1  {{ X ≤ 5 }}
--
--  is *not* very interesting: although it is perfectly valid, it tells us
--  nothing useful. Since the precondition isn't satisfied by any state, it
--  doesn't describe any situations where we can use the command
--  `X := Y + 1` to achieve the postcondition `X ≤ 5`.
-- 이 트리플은 타당하지만 프로그램을 언제 쓸 수 있는지는 알려 주지 않는다. 어떤 상태에서도
-- 사전조건이 성립하지 않으므로 `X := Y + 1`을 실행해 사후조건 `X ≤ 5`을 얻을 수 있는 상황을
-- 제시하지 못한다.
--
--  By contrast,
-- 다음 트리플을 보자.
--
--      {{ Y ≤ 4 ∧ Z = 0 }}  X := Y + 1 {{ X ≤ 5 }}
--
--  has a useful precondition: it tells us that, if we can somehow create a
--  situation in which we know that `Y ≤ 4 ∧ Z = 0`, then running this
--  command will produce a state satisfying the postcondition. However,
--  this precondition is not as useful as it could be, because the `Z = 0`
--  clause in the precondition actually has nothing to do with the
--  postcondition `X ≤ 5`.
-- 이 사전조건은 쓸모가 있다. `Y ≤ 4 ∧ Z = 0`인 상태를 준비하면 명령을 실행한 뒤 사후조건이
-- 성립한다. 하지만 `Z = 0`은 사후조건 `X ≤ 5`와 아무 관련이 없으므로 필요 이상으로 강한 조건이다.
--
--  The *most* useful precondition for this command is this one:
-- 이 명령에 가장 유용한 사전조건은 다음과 같다.
--
--      {{ Y ≤ 4 }}  X := Y + 1  {{ X ≤ 5 }}
--
--  The assertion `Y ≤ 4` is called the *weakest precondition* of
--  `X := Y + 1` with respect to the postcondition `X ≤ 5`.
-- 단언문 `Y ≤ 4`를 사후조건 `X ≤ 5`에 대한 명령 `X := Y + 1`의 최약 사전조건이라고 한다.
--
--  Assertion `Y ≤ 4` is a *weakest precondition* of command `X := Y + 1`
--  with respect to postcondition `X ≤ 5`. Think of *weakest* here as
--  meaning "easiest to satisfy": a weakest precondition is one that as
--  many states as possible can satisfy.
-- `Y ≤ 4`는 사후조건 `X ≤ 5`에 대한 `X := Y + 1`의 최약 사전조건이다. ‘가장 약하다’는 말은 ‘가장
-- 만족시키기 쉽다’는 뜻이다. 최약 사전조건은 가능한 한 많은 상태를 허용한다.
--
--  `p` is a weakest precondition of command `c` for postcondition `q` if
-- `p`가 사후조건 `q`에 대한 명령 `c`의 최약 사전조건이려면 다음 두 가지를 만족해야 한다.
--  - `p` is a precondition, that is, `{{p}} c {{q}}`; and
-- - `p`가 사전조건이다. 즉 `{{p}} c {{q}}`가 성립한다.
--  - `p` is at least as weak as all other preconditions, that is, if
--    `{{p'}} c {{q}}` then `p' ↠ p`.
-- - `p`가 다른 어떤 사전조건보다 강하지 않다. 즉 `{{p'}} c {{q}}`이면 `p' ↠ p`이다.
--
--  Note that weakest preconditions need not be unique. For example,
--  `Y ≤ 4` was a weakest precondition above, but so are the logically
--  equivalent assertions `Y < 5`, `Y ≤ 2 * 2`, etc. It is easy to show
--  that any two weakest preconditions `p` and `p'` of a command `c` with
--  respect to postcondition `q` are logically equivalent; that is,
--  `p ↞↠ p'`.
-- 최약 사전조건은 여러 식으로 쓸 수 있다. 앞에서 본 `Y ≤ 4`와 논리적으로 동치인 `Y < 5`,
-- `Y ≤ 2 * 2`도 같은 예제의 최약 사전조건이다. 명령 `c`와 사후조건 `q`가 같다면 두 최약 사전조건
-- `p`와 `p'`는 항상 논리적으로 동치다. 즉 `p ↞↠ p'`임을 쉽게 보일 수 있다.

def IsWp (p : Assertion) (c : Com) (q : Assertion) : Prop :=
  ValidHoareTriple p c q ∧
  ∀ p' : Assertion, {{ p' }} c {{ q }} → p' ↠ p

theorem isWp_def {p : Assertion} {c : Com} {q : Assertion} :
    IsWp p c q ↔
      ValidHoareTriple p c q ∧
      ∀ p' : Assertion, {{ p' }} c {{ q }} → p' ↠ p := by
  rfl

--   ----------------------------------------

--  _Quiz:_

--  What are weakest preconditions of the following commands for the
--  following postconditions?
-- 다음 각 명령과 사후조건에 대한 최약 사전조건을 구하라.
--  1. `{{ ? }}  skip  {{ X = 5 }}`
--  2. `{{ ? }}  X := Y + Z  {{ X = 5 }}`
--  3. `{{ ? }}  X := Y  {{ X = Y }}`
--  4. `{{ ? }}
--     if X = 0 then Y := Z + 1 else Y := W + 2 end
--     {{ Y = 5 }}`
--  5. `{{ ? }}  X := 5  {{ X = 0 }}`
--  6. `{{ ? }}
--     while (true) {X := 0}
--     {{ X = 0 }}`

--   ----------------------------------------

--  ### Exercise (3 stars): is_wp (Advanced, Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): is_wp (고급, 선택) ⭐⭐⭐

--  Prove formally, using the definition of `ValidHoareTriple`, that
--  `Y ≤ 4` is indeed a weakest precondition of `X := Y + 1` with respect
--  to postcondition `X ≤ 5`.
-- `ValidHoareTriple`의 정의로 `Y ≤ 4`가 사후조건 `X ≤ 5`에 대한 명령 `X := Y + 1`의 최약
-- 사전조건임을 형식적으로 증명하라.

theorem is_wp_example :
    IsWp ({{ Y ≤ 4 }}) (imp {X := Y + 1})
      ({{ X ≤ 5 }}) := by
  sorry

--  ### Exercise (2 stars): hoare_asgn_weakest (Advanced, Optional) ⭐⭐
-- ### 연습문제(별 2개): hoare_asgn_weakest (고급, 선택) ⭐⭐

--  Show that the precondition in the rule `hoare_asgn` is in fact the
--  weakest precondition.
-- `hoare_asgn` 규칙의 사전조건이 최약 사전조건임을 보여라.

theorem hoare_asgn_weakest
    (q : Assertion) (x : Ident) (a : Aexp) :
    IsWp ({{ q [x ↦ a] }}) (imp {x := a}) q := by
  sorry

--  ### Exercise (2 stars): hoare_havoc_weakest (Advanced, Optional) ⭐⭐
-- ### 연습문제(별 2개): hoare_havoc_weakest (고급, 선택) ⭐⭐

--  Show that your `havoc_pre` function from the `himp_hoare` exercise in
--  the Hoare chapter returns a weakest precondition.
-- Hoare 장의 `himp_hoare` 연습문제에서 정의한 `havoc_pre` 함수가 최약 사전조건을 돌려준다는 것을
-- 보여라.

namespace HimpHoare2
open HimpHoare

theorem validHoareTriple_def' {P : Assertion} {c : HimpHoare.Com}
    {Q : Assertion} :
    HimpHoare.ValidHoareTriple P c Q ↔ ∀ {st st' : State},
      (st =[ c ]=> st') →
      P st →
      Q st' := by
  exact HimpHoare.validHoareTriple_def

theorem hoare_havoc_weakest (p q : Assertion) (x : Ident)
    (h : ValidHoareTriple p (Com.havoc x) q) :
    p ↠ havoc_pre x q := by
  sorry

end HimpHoare2

-- Source revision: 480044d, committed 2026-11-22 23:11 UTC
-- 원본 리비전: 480044d, 커밋 시각 2026-11-22 23:11 UTC

