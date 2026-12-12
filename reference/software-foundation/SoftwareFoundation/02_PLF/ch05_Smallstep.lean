import SoftwareFoundation.«01_LF».ch13_Imp
-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.TS.Slang
import SoftwareFoundation.«02_PLF».Support.TS.AttributeDecls

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Smallstep: Small-step Operational Semantics
-- # Smallstep: 작은걸음 실행 의미론

--  ## Big-step and Small-step Evaluation
-- ## 큰걸음 평가와 작은걸음 평가

--  The evaluators we saw for Slang were formulated in a "big-step" style:
--  they specify how a given expression can be evaluated to its final value
--  "all in one big step":
-- 앞서 Slang에서 본 평가기는 ‘큰걸음’ 방식으로 정의했다. 주어진 식이 어떤 최종값으로 평가되는지를
-- ‘한 번의 큰 걸음’으로 나타낸다.

--  2 + 2 + 3 * 4 ⇓ 16

--  This style is simple and natural for many purposes — indeed, Gilles
--  Kahn, who popularized it, called it *natural semantics*. But there are
--  some things it does not do well. In particular, it does not give us a
--  convenient way of talking about *concurrent* programming languages,
--  where the semantics of a program — the essence of how it behaves —
--  includes not just which input states get mapped to which output states,
--  but also the intermediate states that it passes through along the way;
--  this is crucial, since these states can also be observed by
--  concurrently executing code.
-- 큰걸음 방식은 여러 경우에 간단하고 자연스럽다. 이 방식을 널리 알린 Gilles Kahn은 이를 *자연
-- 의미론*이라 불렀다. 하지만 이 방식으로 다루기 까다로운 경우도 있다. 대표적으로 *동시성*
-- 프로그래밍 언어에서는 어떤 입력 상태가 어떤 출력 상태로 이어졌는지만으로 프로그램의 동작을
-- 설명할 수 없다. 도중에 어떤 상태들을 거쳤는지도 중요하다. 동시에 실행되는 다른 코드가 바로 그
-- 중간 상태를 관찰할 수 있기 때문이다.
--
--  Another shortcoming of the big-step style is more technical but equally
--  critical in many situations. Suppose we want to define a variant of our
--  expression language where a value could be *either* a number *or* a
--  list of numbers. In the syntax of this extended language, it will be
--  possible to write strange expressions like `2 + nil`, and our semantics
--  for arithmetic expressions will then need to say something about how
--  such expressions behave. One possibility is to maintain the convention
--  that every arithmetic expression evaluates to some number by choosing
--  some way of viewing a list as a number — e.g., by specifying that a
--  list should be interpreted as `0` when it occurs in a context expecting
--  a number. But this would be a bit of a hack.
-- 큰걸음 방식에는 좀 더 기술적이지만 마찬가지로 중요한 한계가 하나 더 있다. 식의 값이 *수일 수도
-- 있고 수의 리스트일 수도 있는* 언어를 정의한다고 하자. 확장한 문법으로는 `2 + nil`처럼 이상한
-- 식도 쓸 수 있으므로 산술식의 의미론은 이런 식이 어떻게 동작하는지도 설명해야 한다. 리스트를 어떤
-- 방식으로든 수로 해석하면 모든 산술식이 수로 평가된다는 기존 규약을 유지할 수 있다. 예를 들어
-- 수가 필요한 자리에 리스트가 오면 `0`으로 해석하도록 정할 수도 있다. 하지만 이런 규칙은 다소
-- 임의적이다.
--
--  A much more natural approach is simply to say that the behavior of the
--  expression `2 + nil` is *undefined* — i.e., it doesn't evaluate to any
--  result at all. And we can easily do this: we just have to formulate
--  `aeval` and `beval` as inductive propositions rather than functions, so
--  that we can make them partial functions instead of total ones.
-- 더 자연스러운 방법은 `2 + nil`의 동작이 *정의되지 않았다*고 하는 것이다. 즉 이 식을 평가해서
-- 얻을 수 있는 결과가 없다. 그렇게 정의하기는 쉽다. `aeval`과 `beval`을 함수 대신 귀납적 명제로
-- 서술하면 모든 입력에 결과가 있는 전함수가 아니라 일부 입력에서만 결과가 있는 부분함수로 다룰 수
-- 있다.
--
--  Now, however, we encounter a subtlety that will become important once
--  we move to a full programming language with looping. There, a program
--  might fail to produce a result for *two quite different reasons*:
--  either because the execution gets into an infinite loop or because, at
--  some point, the program tries to do an operation that makes no sense,
--  such as adding a number to a list, so that none of the evaluation rules
--  can be applied.
-- 그런데 반복문이 있는 프로그래밍 언어로 넘어가면 중요한 차이가 드러난다. 프로그램이 결과를 내지
-- 못하는 데는 *서로 다른 두 가지 이유*가 있다. 실행이 무한 반복에 빠질 수도 있고, 수와 리스트를
-- 더하는 등 의미 없는 연산을 시도해 어떤 평가 규칙도 적용할 수 없는 상태에 이를 수도 있다.
--
--  These two outcomes — nontermination vs. getting stuck in an erroneous
--  configuration — should not be confused. In particular, we want to
--  *allow* the first (because permitting the possibility of infinite loops
--  is the price we pay for the convenience of programming with general
--  looping constructs) but *prevent* the second (which is just wrong), for
--  example by adding some form of *typechecking* to the language. Indeed,
--  this will be a major topic of the next chapter, on *types*. As a first
--  step, we need a way of presenting the semantics that allows us to
--  distinguish nontermination from erroneous "stuck states."
-- 비종료와 오류 상태에서 막히는 일은 구분해야 한다. 일반적인 반복 구문을 편리하게 사용하는 대가로
-- 무한 반복의 가능성은 *허용*하지만, 오류 상태에서 막히는 일은 *예방*하고 싶다. 예를 들어 언어에
-- *타입 검사*를 도입할 수 있다. 다음 장의 주제인 *타입*이 바로 이 문제를 다룬다. 우선 의미론에서
-- 비종료와 잘못된 ‘막힌 상태’를 구별할 방법이 필요하다.
--
--  So, for lots of reasons, we'd like to have a finer-grained way of
--  defining and reasoning about program behaviors. This is the topic of
--  the present chapter. Our goal is to replace the "big-step" `Eval`
--  relation with a "small-step" relation that specifies, for a given
--  program, how its atomic steps of computation are performed. In the
--  *small-step* style, we show how to "reduce" an expression to a simpler
--  form by performing a single step of computation:
-- 이런 이유로 프로그램의 동작을 더 세밀하게 정의하고 추론하는 방법을 이 장에서 살펴본다. 목표는
-- 큰걸음 `Eval` 관계를 프로그램의 계산이 한 단계씩 어떻게 진행되는지 나타내는 작은걸음 관계로
-- 바꾸는 것이다. *작은걸음* 방식에서는 계산 한 단계를 수행해 식을 더 단순한 형태로 ‘축약’하는
-- 방법을 보인다.

--  2 + 2 + 3 * 4
--  ⟶ 2 + 2 + 12
--  ⟶ 4 + 12
--  ⟶ 16

--  ## A Toy Language
-- ## 작은 예제 언어

--  To save space, we start with an incredibly simple language of just
--  constants and addition. (We use single-letter constructors `c` and `p`
--  — for Constant and Plus — for brevity.) The same techniques scale up to
--  richer languages.
-- 설명을 간결하게 하려고 상수와 덧셈만 있는 아주 간단한 언어부터 시작한다. 생성자 이름도
-- Constant와 Plus의 첫 글자를 따서 `c`와 `p`로 줄여 쓴다. 여기서 쓰는 기법은 더 풍부한 언어에도
-- 그대로 적용할 수 있다.

inductive Tm where
  | c (n : Nat)          -- Constant
  | p (t₁ t₂ : Tm)       -- Plus
-- 상수와 덧셈

--  A standard big-step evaluator, as a function.
-- 표준적인 큰걸음 평가기를 함수로 정의하면 다음과 같다.

def evalF (t : Tm) : Nat :=
  match t with
  | .c n => n
  | .p t₁ t₂ => evalF t₁ + evalF t₂

--  Here is the same evaluator, written in exactly the same style, but
--  formulated as an inductively defined relation. We use the notation
--  `t ⇓ n` for "`t` evaluates to `n`."
-- 같은 평가기를 앞과 똑같은 방식으로 쓰되, 이번에는 귀납적으로 정의한 관계로 서술한다. ‘`t`가 `n`으로
-- 평가된다’를 `t ⇓ n`으로 표기한다.
--
--  The `notation` command below is how that is declared: it introduces `⇓`
--  as infix syntax for the `Eval` relation defined with it, with a
--  precedence saying how tightly it binds. This is the lightweight way to
--  name a relation; later chapters, where a whole object language needs a
--  grammar rather than a single operator, reach for `declare_syntax_cat`
--  instead.
-- 아래의 `notation` 명령은 함께 정의한 관계 `Eval`에 중위 표기 `⇓`를 도입하고 이 연산자가 얼마나
-- 강하게 결합하는지 우선순위를 지정한다. 관계 하나에 표기를 붙이는 간단한 방법이다. 이후 장에서
-- 연산자 하나가 아니라 대상 언어 전체의 문법을 정의할 때는 `declare_syntax_cat`을 사용한다.
--
--          -------                (const)
--          c n ⇓ n
--
--           t₁ ⇓ n₁
--           t₂ ⇓ n₂
--      -----------------          (plus)
--      p t₁ t₂ ⇓ n₁ + n₂

inductive Eval : Tm → Nat → Prop where
  | const (n : Nat) : Eval (.c n) n
  | plus (t₁ t₂ : Tm) (n₁ n₂ : Nat)
      (h₁ : Eval t₁ n₁) (h₂ : Eval t₂ n₂) :
      Eval (.p t₁ t₂) (n₁ + n₂)

notation:50 t " ⇓ " n => Eval t n

--  Now, here is the corresponding *small-step* relation, written `t ⟶ t'`:
-- 이에 대응하는 *작은걸음* 관계를 `t ⟶ t'`로 표기하며 다음과 같이 정의한다.
--
--      -----------------------------   (plus)
--      p (c n₁) (c n₂) ⟶ c (n₁ + n₂)
--
--                   t₁ ⟶ t₁'
--              ------------------      (plusLeft)
--              p t₁ t₂ ⟶ p t₁' t₂
--
--                   t₂ ⟶ t₂'
--          --------------------------  (plusRight)
--          p (c n₁) t₂ ⟶ p (c n₁) t₂'

namespace SimpleArith1

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) :
      Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (n₁ : Nat) (t₂ t₂' : Tm)
      (h : Step t₂ t₂') :
      Step (.p (.c n₁) t₂) (.p (.c n₁) t₂')

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'

--  Things to notice:
-- 다음 세 가지에 주목하자.
--  - We are defining a single reduction step, in which just one `p` node
--    is replaced by its value.
-- - 여기서 정의하는 것은 축약 한 단계다. 한 번에 `p` 노드 하나만 그 값으로 바뀐다.
--  - Each step finds the *leftmost* `p` node that is ready to go (both of
--    its operands are constants) and rewrites it in place. The first rule
--    tells how to rewrite this `p` node itself; the other two rules tell
--    how to find it.
-- - 각 단계에서는 두 피연산자가 모두 상수여서 계산할 준비가 된 `p` 노드 중 *가장 왼쪽*에 있는 것을
-- 찾아 그 자리에서 다시 쓴다. 첫 번째 규칙은 이 `p` 노드 자체를 바꾸는 방법을, 나머지 두 규칙은
-- 해당 노드를 찾아가는 방법을 나타낸다.
--  - A term that is just a constant cannot take a step.
-- - 상수 하나뿐인 항은 더 진행할 단계가 없다.
--
--  Let's pause and check a couple of examples of reasoning with the step
--  relation.
-- 이제 걸음 관계로 추론하는 예를 두 개 살펴보자.
--
--  If `t₁` steps to `t₁'`, then `p t₁ t₂` steps to `p t₁' t₂`.
-- `t₁`이 한 걸음에 `t₁'`이 되면 `p t₁ t₂`는 한 걸음에 `p t₁' t₂`가 된다.

example :
    (.p
      (.p (.c 1) (.c 3))
      (.p (.c 2) (.c 4))) ⟶
    (.p
      (.c 4)
      (.p (.c 2) (.c 4))) := by
  apply Step.plusLeft; apply Step.plus

--  ### Exercise (1 star): test_step_2 ⭐
-- ### 연습문제(별 1개): test_step_2 ⭐

--  Right-hand sides step only once the left side is a value.
-- 왼쪽 피연산자가 값이 된 뒤에야 오른쪽 피연산자가 한 걸음 진행한다.

theorem test_step_2 :
    (.p
      (.c 0)
      (.p
        (.c 2)
        (.p
          (.c 1)
          (.c 3))))
      ⟶
    (.p
      (.c 0)
      (.p
        (.c 2)
        (.c 4))) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  To what does the following term step?
-- 다음 항은 한 걸음에 어떤 항으로 바뀌는가?

--  .p
--    (.p
--      (.c 1)
--      (.c 2))
--    (.p
--      (.c 1)
--      (.c 2))

--  (A) `.c 6` (B) `.p (.c 3) (.p (.c 1) (.c 2))` (C)
--  `.p (.p (.c 1) (.c 2)) (.c 3)` (D) `.p (.c 3) (.c 3)` (E) None of the
--  above
-- (A) `.c 6` (B) `.p (.c 3) (.p (.c 1) (.c 2))` (C) `.p (.p (.c 1) (.c 2)) (.c 3)` (D)
-- `.p (.c 3) (.c 3)` (E) 해당 없음

--   ----------------------------------------

--  _Quiz:_

--  What about this one?
-- 다음 항은 어떨까?

--  .c 1

--  (A) `.c 1` (B) `.p (.c 0) (.c 1)` (C) None of the above
-- (A) `.c 1` (B) `.p (.c 0) (.c 1)` (C) 해당 없음

--   ----------------------------------------

end SimpleArith1

--  ## Relations
-- ## 관계

--  We will be working with several different single-step relations, so it
--  is helpful to generalize a bit and state a few definitions and theorems
--  about relations in general. (The optional chapter `Rel` in *Logical
--  Foundations* develops some of these ideas in a bit more detail;
--  reviewing that chapter may be useful if the treatment here feels too
--  terse.)
-- 이 장에서는 여러 종류의 한 걸음 관계를 다룬다. 먼저 일반적인 관계의 정의와 정리 몇 가지를
-- 살펴보면 편리하다. *『논리적 기초』*의 선택 장 `Rel`에서는 이 개념들 중 일부를 더 자세히 다룬다.
-- 이곳의 설명이 지나치게 짧게 느껴지면 그 장을 다시 살펴보자.
--
--  A *binary relation* on a type `α` is a family of propositions
--  parameterized by two elements of `α` — i.e., a proposition about pairs
--  of elements of `α`. The type of a binary relation on a type `α` is
--  `α → α → Prop`.
-- 타입 `α` 위의 *이항 관계*는 `α`의 원소 두 개를 매개변수로 받는 명제들의 모음이다. 즉 `α`에
-- 속하는 두 원소 사이에 어떤 관계가 성립하는지를 나타낸다. 타입 `α` 위의 이항 관계는
-- `α → α → Prop` 타입을 갖는다.

def Relation (α : Type) := α → α → Prop

--  Our main examples of such relations in this chapter will be the
--  single-step reduction relation, `⟶`, and its multi-step variant, `⟶*`,
--  defined below, but there are many other examples — e.g., the "equals,"
--  "less than," "less than or equal to," and "is the square of" relations
--  on numbers, and the "prefix of" relation on lists and strings.
-- 이 장에서 주로 다루는 예는 한 걸음 축약 관계 `⟶`와 아래에서 정의할 여러 걸음 관계 `⟶*`다. 다른
-- 예로는 수 사이의 ‘같다’, ‘작다’, ‘작거나 같다’, ‘제곱이다’ 관계와 리스트나 문자열 사이의
-- ‘접두부이다’ 관계가 있다.
--
--  One simple property a relation may have is being *deterministic*: like
--  Slang's big-step evaluation, each element is related to at most one
--  other.
-- 관계가 가질 수 있는 간단한 성질 하나가 *결정성*이다. Slang의 큰걸음 평가처럼 각 원소에 대응하는
-- 원소가 많아야 하나라는 뜻이다.
--
--  *Theorem*: For each `t`, there is at most one `t'` such that `t` steps
--  to `t'`. We prove it by induction on the derivation of the first step.
-- *정리*: 각 `t`에 대해 `t`가 한 걸음에 도달할 수 있는 `t'`는 많아야 하나다. 첫 번째 걸음의 유도에
-- 대해 귀납해 증명한다.
--
--  *Proof sketch*: We show that if `x` steps to both `y₁` and `y₂`, then
--  `y₁` and `y₂` are equal, by induction on a derivation of `x ⟶ y₁`.
--  There are several cases, depending on the last rule used in this
--  derivation and the last rule in the given derivation of `x ⟶ y₂`.
-- *증명 개요*: `x`가 한 걸음에 `y₁`에도 `y₂`에도 도달할 수 있다면 `y₁`과 `y₂`가 같음을 보인다.
-- `x ⟶ y₁`의 유도에 대해 귀납하며, 이 유도에서 마지막으로 쓴 규칙과 주어진 `x ⟶ y₂`의 유도에서
-- 마지막으로 쓴 규칙에 따라 경우를 나눈다.
--  - If both are `plus`, the result is immediate.
-- - 둘 다 `plus`이면 결론이 바로 따라온다.
--  - The cases when both derivations end with `plusLeft` or `plusRight`
--    follow by the induction hypothesis.
-- - 두 유도가 모두 `plusLeft`로 끝나거나 모두 `plusRight`로 끝나면 귀납 가설을 적용한다.
--  - It cannot happen that one is `plus` and the other is
--    `plusLeft`/`plusRight`, since this would imply that `x` has the form
--    `p t₁ t₂` where both `t₁` and `t₂` are constants (by `plus`) *and*
--    one of `t₁` or `t₂` has the form `p _`.
-- - 한쪽이 `plus`이고 다른 쪽이 `plusLeft` 또는 `plusRight`인 경우는 불가능하다. `plus` 규칙에
-- 따르면 `x`는 `p t₁ t₂` 꼴이고 `t₁`과 `t₂`는 모두 상수여야 한다. 그런데 다른 규칙에 따르면 `t₁`과
-- `t₂` 중 하나가 동시에 `p _` 꼴이어야 한다.
--  - Similarly, it cannot happen that one is `plusLeft` and the other is
--    `plusRight`, since this would imply that `x` has the form `p t₁ t₂`
--    where `t₁` has both the form `p t₁₁ t₁₂` and the form `c n`.
-- - 마찬가지로 한쪽이 `plusLeft`이고 다른 쪽이 `plusRight`일 수 없다. `x`가 `p t₁ t₂` 꼴이고 `t₁`이
-- 동시에 `p t₁₁ t₁₂`와 `c n` 두 꼴이어야 하기 때문이다.
--
--  Formally,
-- 이를 형식적으로 쓰면 다음과 같다.

def Deterministic {α : Type} (R : Relation α) : Prop :=
  ∀ x y₁ y₂ : α, R x y₁ → R x y₂ → y₁ = y₂

namespace SimpleArith2

theorem step_deterministic : Deterministic SimpleArith1.Step := by
  intro x y₁ y₂ h₁
  induction h₁ generalizing y₂ with
  | plus n₁ n₂ =>
      intro h₂
      cases h₂ <;> try contradiction
      rfl
  | plusLeft t₁ t₁' t₂ hs ih =>
      intro h₂
      cases h₂ <;> try contradiction
      case plusLeft.plusLeft h => rw [ih _ h]
  | plusRight n₁ t₂ t₂' hs ih =>
      intro h₂
      cases h₂ <;> try contradiction
      case plusRight.plusRight h => rw [ih _ h]

end SimpleArith2

--  ### Values
-- ### 값

--  Next, it will be useful to slightly reformulate the definition of
--  single-step reduction by stating it in terms of "values."
-- 이제 ‘값’이라는 개념을 사용해 한 걸음 축약의 정의를 조금 바꾸어 보자.
--
--  It can be useful to think of the `⟶` relation as defining an *abstract
--  machine*:
-- `⟶` 관계가 다음과 같은 *추상 기계*를 정의한다고 생각하면 편리하다.
--  - At any moment, the *state* of the machine is a term.
-- - 어느 시점이든 기계의 *상태*는 하나의 항이다.
--  - A *step* of the machine is an atomic unit of computation — here, a
--    single "add" operation.
-- - 기계의 *한 걸음*은 계산의 원자적 단위다. 여기서는 덧셈 한 번에 해당한다.
--  - The *halting states* of the machine are ones where there is no more
--    computation to be done.
-- - 기계의 *정지 상태*는 더 수행할 계산이 없는 상태다.
--
--  We can then *execute* a term `t` as follows:
-- 그러면 다음 방법으로 항 `t`를 *실행*할 수 있다.
--  - Take `t` as the starting state of the machine.
-- - `t`를 기계의 초기 상태로 둔다.
--  - Repeatedly use the `⟶` relation to find a sequence of machine states,
--    starting with `t`, where each state steps to the next.
-- - `⟶` 관계를 반복해서 사용해 `t`에서 시작하는 기계 상태열을 얻는다. 각 상태는 한 걸음에 다음
-- 상태로 간다.
--  - When no more reduction is possible, "read out" the final state of the
--    machine as the result of execution.
-- - 더 축약할 수 없을 때 기계의 최종 상태를 읽어 실행 결과로 삼는다.
--
--  Intuitively, it is clear that the final states of our machine are
--  always terms of the form `c n` for some `n`. We call such terms
--  *values*.
-- 이 기계의 최종 상태가 항상 어떤 `n`에 대한 `c n` 꼴의 항이라는 점은 직관적으로 분명하다. 이런
-- 항을 *값*이라고 부른다.

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)

--  Having introduced the idea of values, we can use it in the definition
--  of the `⟶` relation to write the `plusRight` rule in a slightly more
--  elegant way.
-- 이제 `⟶` 관계의 정의에서 값 개념을 사용하면 `plusRight` 규칙을 좀 더 간결하게 쓸 수 있다.
--
--      -----------------------------  (plus)
--      p (c n₁) (c n₂) ⟶ c (n₁ + n₂)
--
--                   t₁ ⟶ t₁'
--              ------------------     (plusLeft)
--              p t₁ t₂ ⟶ p t₁' t₂
--
--                  IsValue v₁
--                   t₂ ⟶ t₂'
--              ------------------     (plusRight)
--              p v₁ t₂ ⟶ p v₁ t₂'
--
--  Again, the variable names in the informal presentation carry important
--  information: by convention, `v₁` ranges only over values, while `t₁`
--  and `t₂` range over arbitrary terms.
-- 여기서도 비형식적인 규칙에 사용하는 변수 이름에는 의미가 있다. 관례상 `v₁`은 값만 가리키지만
-- `t₁`과 `t₂`는 임의의 항을 가리킨다.
--
--  (Given this convention, the explicit `IsValue` hypothesis is arguably
--  redundant, since the naming convention tells us where to add it when
--  translating the informal rule to Lean. We'll keep it for now, to
--  maintain a close correspondence between the informal and Lean versions
--  of the rules, but later on we'll drop it in informal rules for
--  brevity.)
-- 이 관례대로라면 명시적인 `IsValue` 가설은 중복이라고 볼 수도 있다. 비형식 규칙을 Lean으로 옮길
-- 때 변수 이름만 보고도 그 가설을 어디에 추가할지 알 수 있기 때문이다. 지금은 비형식 규칙과 Lean
-- 규칙이 긴밀히 대응하도록 남겨 두고, 나중에는 간결하게 쓰기 위해 비형식 규칙에서 생략한다.
--
--  Here are the formal rules.
-- 형식 규칙은 다음과 같다.

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) :
      Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

notation:40 t:41 " ⟶ " t':41 => Step t t'

--  ### Exercise (3 stars): redo_determinism ⭐⭐⭐
-- ### 연습문제(별 3개): redo_determinism ⭐⭐⭐

--  As a sanity check on this change, let's re-verify determinism. Here's
--  an informal proof:
-- 이 변경이 타당한지 확인하기 위해 결정성을 다시 증명해 보자. 먼저 비형식적인 증명을 보자.
--
--  *Proof sketch*: We must show that if `x` steps to both `y₁` and `y₂`,
--  then `y₁` and `y₂` are equal. Consider the final rules used in the
--  derivations of `x ⟶ y₁` and `x ⟶ y₂`.
-- *증명 개요*: `x`가 한 걸음에 `y₁`에도 `y₂`에도 도달할 수 있다면 `y₁`과 `y₂`가 같음을 보여야
-- 한다. `x ⟶ y₁`과 `x ⟶ y₂`의 유도에서 각각 마지막으로 사용한 규칙을 살펴보자.
--  - If both are `plus`, the result is immediate.
-- - 둘 다 `plus`이면 결론이 바로 따라온다.
--  - The cases when both derivations end with `plusLeft` or `plusRight`
--    follow by the induction hypothesis.
-- - 두 유도가 모두 `plusLeft`로 끝나거나 모두 `plusRight`로 끝나면 귀납 가설을 적용한다.
--  - It cannot happen that one is `plus` and the other is
--    `plusLeft`/`plusRight`, since this would imply that `x` has the form
--    `p t₁ t₂` where both `t₁` and `t₂` are constants (by `plus`) *and*
--    one of `t₁` or `t₂` has the form `p _`.
-- - 한쪽이 `plus`이고 다른 쪽이 `plusLeft` 또는 `plusRight`인 경우는 불가능하다. `plus` 규칙에
-- 따르면 `x`는 `p t₁ t₂` 꼴이고 `t₁`과 `t₂`는 모두 상수여야 한다. 그런데 다른 규칙에 따르면 `t₁`과
-- `t₂` 중 하나가 동시에 `p _` 꼴이어야 한다.
--  - Similarly, it cannot happen that one is `plusLeft` and the other is
--    `plusRight`, since this would imply that `x` has the form `p t₁ t₂`
--    where `t₁` both has the form `p t₁₁ t₁₂` and is a value (hence has
--    the form `c n`).
-- - 한쪽이 `plusLeft`이고 다른 쪽이 `plusRight`인 경우도 불가능하다. 그 경우 `x`는 `p t₁ t₂`
-- 꼴인데, `t₁`이 `p t₁₁ t₁₂` 꼴이면서 동시에 값이어야 한다. 값이라면 `c n` 꼴이어야 하므로
-- 모순이다.
--
--  Most of this proof is the same as the one above. But to get maximum
--  benefit from the exercise you should try to write your formal version
--  from scratch and just use the earlier one if you get stuck. The
--  impossible cross-cases now also use the fact that a `IsValue` (a `c n`)
--  cannot step.
-- 증명은 대부분 앞의 증명과 같다. 연습을 위해 형식적 증명은 처음부터 직접 작성해 보고 막힐 때만
-- 앞의 증명을 참고하자. 이제 불가능한 규칙 조합을 배제할 때는 `IsValue`인 항, 곧 `c n`이 한 걸음도
-- 진행할 수 없다는 사실도 사용한다.

theorem step_deterministic : Deterministic Step := by
  sorry

--  ### Strong Progress and Normal Forms
-- ### 강한 진행성과 정규형

--  The definition of single-step reduction for our toy language is fairly
--  simple, but for a larger language it would be easy to forget one of the
--  rules and accidentally create a situation where some term cannot take a
--  step even though it has not been completely reduced to a value. The
--  following theorem shows that we did not, in fact, make such a mistake
--  here.
-- 이 작은 언어의 한 걸음 축약은 정의가 비교적 간단하다. 언어가 더 커지면 규칙 하나를 빠뜨려 어떤
-- 항이 아직 값으로 다 축약되지 않았는데도 더는 진행할 수 없게 만들기 쉽다. 다음 정리는 이
-- 언어에서는 그런 실수가 없음을 보여 준다.
--
--  *Theorem* (*Strong Progress*): If `t` is a term, then either `t` is a
-- 강한 진행성
--  value or else there exists a term `t'` such that `t ⟶ t'`.
-- 값이거나, `t ⟶ t'`를 만족하는 항 `t'`가 존재한다.
--
--  *Proof*: By induction on `t`.
-- *증명*: `t`에 대해 귀납한다.
--  - Suppose `t = c n`. Then `t` is a value.
-- - `t = c n`이라고 하자. 그러면 `t`는 값이다.
--  - Suppose `t = p t₁ t₂`, where (by the IH) `t₁` either is a value or
--    can step to some `t₁'`, and where `t₂` is either a value or can step
--    to some `t₂'`. We must show `p t₁ t₂` is either a value or steps to
--    some `t'`.
-- - `t = p t₁ t₂`라고 하자. 귀납 가설에 따르면 `t₁`은 값이거나 어떤 `t₁'`으로 한 걸음 진행할 수
-- 있다. `t₂`도 값이거나 어떤 `t₂'`으로 진행할 수 있다. 이제 `p t₁ t₂`가 값이거나 어떤 `t'`으로 한
-- 걸음 진행함을 보여야 한다.
--    - If `t₁` and `t₂` are both values, then `t` can take a step, by
--      `plus`.
-- - `t₁`과 `t₂`가 모두 값이면 `plus` 규칙에 따라 `t`가 한 걸음 진행한다.
--    - If `t₁` is a value and `t₂` can take a step, then so can `t`, by
--      `plusRight`.
-- - `t₁`이 값이고 `t₂`가 한 걸음 진행할 수 있으면 `plusRight`에 의해 `t`도 한 걸음 진행할 수 있다.
--    - If `t₁` can take a step, then so can `t`, by `plusLeft`.
-- - `t₁`이 한 걸음 진행할 수 있으면 `plusLeft`에 의해 `t`도 한 걸음 진행할 수 있다.
--
--  Or, formally:
-- 형식적 증명은 다음과 같다.

theorem strong_progress (t : Tm) : IsValue t ∨ ∃ t', t ⟶ t' := by
  induction t with
  | c n => left; constructor
  | p t₁ t₂ ih₁ ih₂ =>
      right
      cases ih₁ with
      | inl hv₁ =>
          cases ih₂ with
          | inl hv₂ =>
              cases hv₁ with
              | const n₁ =>
                  cases hv₂ with
                  | const n₂ =>
                      exists .c (n₁ + n₂)
                      apply Step.plus
          | inr h₂ =>
              obtain ⟨t₂', ht₂⟩ := h₂
              exists .p t₁ t₂'
              apply Step.plusRight
              · exact hv₁
              · exact ht₂
      | inr h₁ =>
          obtain ⟨t₁', ht₁⟩ := h₁
          exists .p t₁' t₂
          apply Step.plusLeft
          exact ht₁

--  This important property is called *strong progress*, because every term
--  either is a value or can "make progress" by stepping to some other
--  term. (The qualifier "strong" distinguishes it from a more refined
--  version that we'll see in later chapters, called simply *progress*.)
-- 이 중요한 성질을 *강한 진행성*이라고 한다. 모든 항은 이미 값이거나 다른 항으로 한 걸음 ‘진행’할
-- 수 있기 때문이다. ‘강한’이라는 말은 뒤의 장에서 간단히 *진행성*이라고 부를 더 정교한 형태와
-- 구별하기 위해 붙였다.
--
--  The idea of "making progress" can be extended to tell us something
--  interesting about values in this language: they are exactly the terms
--  that do *not* make progress in this sense. Let's give a name to "terms
--  that cannot make progress." We'll call them *normal forms*.
-- ‘진행한다’는 개념을 사용하면 이 언어의 값에 관해 흥미로운 사실을 말할 수 있다. 값은 정확히 이
-- 의미로 진행할 수 *없는* 항들이다. ‘더 진행할 수 없는 항’에 *정규형*이라는 이름을 붙이자.

def IsNormalForm {α : Type} (R : Relation α) (t : α) : Prop :=
  ¬ ∃ t', R t t'

--  Note that this definition specifies what it is to be a normal form for
--  an *arbitrary* relation `R` over an arbitrary type `α`, not just for
--  the particular single-step reduction relation over terms that we are
--  interested in at the moment. We'll re-use the same terminology for
--  talking about other relations later in the course.
-- 이 정의는 지금 살펴보는 항의 한 걸음 축약 관계뿐 아니라 임의의 타입 `α` 위의 *임의의* 관계 `R`에
-- 대해 정규형을 정의한다. 뒤에서 다른 관계를 다룰 때도 같은 용어를 쓸 것이다.
--
--  We can use this terminology to generalize the observation we made in
--  the strong progress theorem: in this language (though not necessarily,
--  in general), normal forms and values are actually the same thing.
-- 이 용어를 사용하면 강한 진행성 정리에서 관찰한 사실을 더 일반적인 말로 표현할 수 있다. 일반적인
-- 언어에서 항상 그런 것은 아니지만 이 언어에서는 정규형과 값이 정확히 일치한다.

theorem value_is_nf (v : Tm)
    (h : IsValue v) : IsNormalForm Step v := by
  intro hc
  obtain ⟨t', ht⟩ := hc
  cases h with
  | const n => cases ht

theorem nf_is_value (t : Tm)
    (h : IsNormalForm Step t) : IsValue t := by
  cases strong_progress t with
  | inl hv => exact hv
  | inr hstep => contradiction

theorem nf_same_as_value (t : Tm) :
    IsNormalForm Step t ↔ IsValue t := by
  constructor
  · apply nf_is_value
  · apply value_is_nf

--  Why is this interesting? Because `IsValue` is a *syntactic* concept —
--  it is defined by looking at the way a term is written — while
--  `IsNormalForm` is a *semantic* one — it is defined by looking at how
--  the term steps.
-- 이 일치가 왜 흥미로울까? `IsValue`는 항을 어떤 꼴로 썼는지에 따라 정의하는 *구문적* 개념이다.
-- 반면 `IsNormalForm`은 항이 어떤 걸음을 취할 수 있는지에 따라 정의하는 *의미론적* 개념이다.
--
--  It is not obvious that these concepts should characterize the same set
--  of terms!
-- 두 개념으로 골라낸 항의 집합이 같아야 한다는 것은 결코 자명하지 않다.
--
--  Indeed, we could easily have written the definitions (incorrectly) so
--  that they would *not* coincide.
-- 실제로 정의를 조금만 잘못 작성해도 두 개념은 쉽게 *어긋난다*.
--
--  Suppose, for example, we define `IsValue` so that it includes some
--  terms that are not finished reducing. (Even if you don't work the
--  exercise `value_not_same_as_normal_form1` below and the following ones,
--  make sure you can think of an example of such a term.)
-- 예를 들어 아직 축약이 끝나지 않은 항을 값에 포함하도록 `IsValue`를 정의했다고 하자. 아래의
-- `value_not_same_as_normal_form1`을 비롯한 연습문제를 풀지 않더라도 그런 항의 예는 하나 생각해
-- 보자.

namespace Temp1

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)
  | funny (t₁ : Tm) (n : Nat) : IsValue (.p t₁ (.c n))     -- <---

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

--   ----------------------------------------

--  _Quiz:_

--  Using this wrong definition of `IsValue`, to how many different values
--  does the following term reduce in zero or more steps?
-- 이 잘못된 `IsValue` 정의를 사용하면 다음 항은 0번 이상 축약해 서로 다른 값 몇 개에 도달할 수
-- 있는가?

--  .p (.p (.c 1) (.c 2)) (.c 3)

--   ----------------------------------------

--  _Quiz:_

--  To how many different terms does the following term `Step` (in one
--  step)?
-- 다음 항이 `Step` 한 걸음으로 도달할 수 있는 서로 다른 항은 몇 개인가?

--  .p (.p (.c 1) (.c 2)) (.p (.c 3) (.c 4))

--   ----------------------------------------

--  ### Exercise (3 stars): value_not_same_as_normal_form1 (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): value_not_same_as_normal_form1 (선택) ⭐⭐⭐

theorem value_not_same_as_normal_form :
    ∃ v, IsValue v ∧ ¬ IsNormalForm Step v := by
  exists .p (.c 0) (.c 0)
  constructor
  · apply IsValue.funny
  · sorry

--  (End of exercise)
-- (연습문제 끝)

end Temp1

--  ### Exercise (2 stars): value_not_same_as_normal_form2 (Optional) ⭐⭐
-- ### 연습문제(별 2개): value_not_same_as_normal_form2 (선택) ⭐⭐

--  Or we might (again, wrongly) define `Step` so that it permits something
--  designated as a value to reduce further. We again lose the property
--  that values are the same as normal forms.
-- 또는 `Step`을 잘못 정의해 이미 값으로 지정한 항이 더 축약되게 할 수도 있다. 이 경우에도 값과
-- 정규형이 같다는 성질이 깨진다.

namespace Temp2

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)               -- Original definition
-- 원래 정의

inductive Step : Tm → Tm → Prop where
  | funny (n : Nat) : Step (.c n) (.p (.c n) (.c 0))     -- <--- NEW
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)
  | plusRight (v₁ t₂ t₂' : Tm)
      (hv : IsValue v₁)
      (h : Step t₂ t₂') :
      Step (.p v₁ t₂) (.p v₁ t₂')

--   ----------------------------------------

--  _Quiz:_

--  With this definition, to how many different terms does the following
--  term step (in exactly one step)?
-- 이 정의에서 다음 항이 정확히 한 걸음으로 도달할 수 있는 서로 다른 항은 몇 개인가?

--  .p (.c 1) (.c 3)

--   ----------------------------------------

theorem value_not_same_as_normal_form :
    ∃ v, IsValue v ∧ ¬ IsNormalForm Step v := by
  exists .c 5
  constructor
  · apply IsValue.const
  · sorry

end Temp2

--  ### Exercise (3 stars): value_not_same_as_normal_form3 (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): value_not_same_as_normal_form3 (선택) ⭐⭐⭐

--  Finally, we might define `IsValue` and `Step` so that there is some
--  term that is *not* a value but that *also* cannot take a step. Such
--  terms are said to be *stuck*. In this case, this is caused by a mistake
--  in the semantics, but we will also see situations where, even in a
--  correct language definition, it makes sense to allow some terms to be
--  stuck. (Note that `plusRight` is missing below.)
-- 마지막으로 `IsValue`와 `Step`의 정의에 따라 값도 *아니고* 한 걸음도 진행할 수 *없는* 항이 생길
-- 수 있다. 이런 항을 *막혔다*고 한다. 이 예에서는 의미론을 잘못 정의해 그런 항이 생겼지만,
-- 뒤에서는 언어를 올바르게 정의했어도 일부 항이 막히도록 허용하는 것이 자연스러운 상황을 살펴본다.
-- 아래 정의에서 `plusRight`가 빠졌다는 점에 주목하자.

namespace Temp3

inductive IsValue : Tm → Prop where
  | const (n : Nat) : IsValue (.c n)

inductive Step : Tm → Tm → Prop where
  | plus (n₁ n₂ : Nat) : Step (.p (.c n₁) (.c n₂)) (.c (n₁ + n₂))
  | plusLeft (t₁ t₁' t₂ : Tm)
      (h : Step t₁ t₁') :
      Step (.p t₁ t₂) (.p t₁' t₂)

--   ----------------------------------------

--  _Quiz:_

--  With this definition, to how many terms does the following term step
--  (in one step)?
-- 이 정의에서 다음 항이 한 걸음으로 도달할 수 있는 항은 몇 개인가?

--  .p (.c 1) (.p (.c 1) (.c 2))

--   ----------------------------------------

theorem value_not_same_as_normal_form :
    ∃ t, ¬ IsValue t ∧ IsNormalForm Step t := by
  exists .p (.c 1) (.p (.c 1) (.c 2))
  constructor
  · sorry
  · sorry

end Temp3

--  ## Multi-Step Reduction
-- ## 여러 걸음 축약

--  We've been working so far with the *single-step reduction* relation
--  `⟶`, which formalizes the individual steps of an abstract machine for
--  executing programs. We can use the same machine to reduce programs to
--  completion — to find out what final result they yield. This can be
--  formalized as follows:
-- 지금까지 다룬 *한 걸음 축약* 관계 `⟶`는 프로그램을 실행하는 추상 기계의 개별 계산 단계를
-- 형식화한다. 같은 기계로 프로그램을 끝까지 축약해 최종 결과를 구할 수도 있다. 이를 다음과 같이
-- 형식화한다.
--  - First, we define a *multi-step reduction relation* `⟶*`, which
--    relates terms `t` and `t'` if `t` can reach `t'` by any number
--    (including zero) of single reduction steps.
-- - 먼저 *여러 걸음 축약 관계* `⟶*`를 정의한다. 항 `t`에서 한 걸음 축약을 0번 이상 반복해 항 `t'`에
-- 도달할 수 있으면 두 항은 이 관계에 있다.
--  - Then we define a "result" of a term `t` as a normal form that `t` can
--    reach by multi-step reduction.
-- - 그런 다음 항 `t`의 ‘결과’를 `t`에서 여러 걸음 축약해 도달할 수 있는 정규형으로 정의한다.
--
--  Since we'll want to reuse the idea of multi-step reduction many times
--  with many different single-step relations, let's define the concept
--  generically. Given a relation `R` (e.g., the step relation `⟶`), we
--  define a new relation `Multi R`, called the *multi-step closure of
--  `R`*, as follows.
-- 서로 다른 한 걸음 관계에서도 여러 걸음 축약을 반복해서 쓰게 되므로 이를 일반적으로 정의하자.
-- 관계 `R`(예를 들어 걸음 관계 `⟶`)가 주어졌을 때 새 관계 `Multi R`를 다음과 같이 정의하고, 이를 *`R`의
-- 여러 걸음 폐포*라고 한다.

inductive Multi {α : Type} (R : Relation α) : α → α → Prop where
  | refl (x : α) : Multi R x x
  | step (x y z : α) (h₁ : R x y) (h₂ : Multi R y z) : Multi R x z

--  The effect of this definition is that `Multi R` relates two elements
--  `x` and `y` if
-- 이 정의에 따르면 `Multi R`는 다음 중 하나를 만족하는 원소 `x`와 `y`를 연결한다.
--  - `x = y`, or
-- - `x = y`이거나,
--
--  - `R x y`, or
-- - `R x y`이거나,
--
--  - there is some nonempty sequence `z₁`, `z₂` , ..., `zₙ` such that
-- - 다음 조건을 만족하는 비어 있지 않은 순서열 `z₁`, `z₂`, …, `zₙ`이 존재한다.
--
--    `R x₁ z₁,
--    R z₁ z₂,
--    ...,
--    R zₙ y.`
--
--  Intuitively, if `R` describes a single-step of computation, then
--  `z₁ ... zₙ` are the intermediate steps of computation that get us from
--  `x` to `y`.
-- 직관적으로 `R`이 계산 한 단계를 나타낸다면 `z₁ ... zₙ`은 `x`에서 `y`로 가는 도중의 중간
-- 상태들이다.
--
--  We write `⟶*` for the `Multi Step` relation on terms
-- 항에 대한 `Multi Step` 관계를 `⟶*`로 쓴다.

notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

--  The relation `Multi R` has several crucial properties.
-- `Multi R`에는 몇 가지 중요한 성질이 있다.
--
--  First, it is obviously *reflexive* (a term can execute to itself by
--  taking zero steps). That is just what the `Multi.refl` constructor
--  says, so such a goal can always be closed with `exact .refl _`. It
--  comes up often enough that it is worth registering the constructor as a
--  *reflexivity lemma*, with the `@[refl]` attribute. The `rfl` tactic
--  then closes a zero-step execution exactly as it closes `x = x`:
-- 첫째, 항은 0걸음 만에 자기 자신에 도달할 수 있으므로 이 관계가 *반사적*임은 분명하다.
-- `Multi.refl` 생성자가 바로 이 사실을 나타내므로 이런 목표는 언제나 `exact .refl _`로 해결할 수
-- 있다. 이 경우는 자주 나오므로 `@[refl]` 속성을 붙여 생성자를 *반사성 보조정리*로 등록해 두자.
-- 그러면 `rfl` 전술은 `x = x`를 증명하듯 0걸음 실행도 증명한다.

attribute [refl] Multi.refl

example : (.c 5 : Tm) ⟶* .c 5 := by rfl

--  This pays off at the *end* of a reduction sequence too: the final
--  `Multi.step` leaves a goal relating a term to itself, which `rfl`
--  discharges.
-- 축약 순서열의 *끝*에서도 이 등록이 유용하다. 마지막 `Multi.step`을 적용하면 어떤 항과 자기
-- 자신을 연결하는 목표가 남는데, `rfl`이 그 목표를 해결한다.

example : (.p (.c 1) (.c 2)) ⟶* .c (1 + 2) := by
  apply Multi.step (y := .c (1 + 2))
  · exact .plus 1 2
  · rfl

--  Second, it *contains* `R` — single-step reductions are a particular
--  case of multi-step executions. (It is this fact that justifies the word
--  "closure" in "multi-step closure of `R`.")
-- 둘째, 이 관계는 `R`를 *포함*한다. 한 걸음 축약은 여러 걸음 실행의 특수한 경우다. 그래서 ‘`R`의
-- 여러 걸음 폐포’라는 표현에 ‘폐포’라는 말을 쓴다.

theorem multi_single {α : Type} (R : Relation α) (x y : α)
    (h : R x y) : Multi R x y := by
  apply Multi.step (y := y)
  · exact h
  · rfl

--  Third, `Multi R` is *transitive*.
-- 셋째, `Multi R`는 *추이적*이다.

theorem multi_trans {α : Type} (R : Relation α) (x y z : α)
    (g : Multi R x y) (h : Multi R y z) : Multi R x z := by
  induction g with
  | refl a => exact h
  | step a b c h₁ h₂ ih =>
      apply Multi.step (y := b)
      · exact h₁
      · exact ih h

--  In particular, for the `Multi Step` relation on terms, if `t₁ ⟶* t₂`
--  and `t₂ ⟶* t₃`, then `t₁ ⟶* t₃`.
-- 특히 항에 대한 `Multi Step` 관계에서는 `t₁ ⟶* t₂`이고 `t₂ ⟶* t₃`이면 `t₁ ⟶* t₃`이다.

--   ----------------------------------------

--  _Quiz:_

--  Which of the following relations on numbers *cannot* be expressed as
--  `Multi R` for some `R`?
-- 다음 수 사이의 관계 중 어떤 `R`을 택해도 `Multi R`로 표현할 수 *없는* 것은 무엇인가?
--
--  (A) less than or equal (B) strictly less than (C) equal (D) none of the
--  above
-- (A) 작거나 같다 (B) 엄밀히 작다 (C) 같다 (D) 해당 없음

--   ----------------------------------------

--  ### Examples
-- ### 예제

example :
    (.p (.p (.c 0) (.c 3)) (.p (.c 2) (.c 4)))
      ⟶* .c ((0 + 3) + (2 + 4)) := by
  apply Multi.step (y := .p (.c (0 + 3)) (.p (.c 2) (.c 4)))
  · apply Step.plusLeft
    apply Step.plus
  apply Multi.step (y := .p (.c (0 + 3)) (.c (2 + 4)))
  · apply Step.plusRight
    · apply IsValue.const
    · apply Step.plus
  · apply multi_single
    apply Step.plus

--  ### Exercise (1 star): test_multistep_2 (Optional) ⭐
-- ### 연습문제(별 1개): test_multistep_2 (선택) ⭐

example : (.c 3 : Tm) ⟶* .c 3 := sorry

--  ### Exercise (1 star): test_multistep_3 (Optional) ⭐
-- ### 연습문제(별 1개): test_multistep_3 (선택) ⭐

example : (.p (.c 0) (.c 3)) ⟶* .p (.c 0) (.c 3) := sorry

--  ### Exercise (2 stars): test_multistep_4 ⭐⭐
-- ### 연습문제(별 2개): test_multistep_4 ⭐⭐

theorem test_multistep_4 :
    (.p (.c 0) (.p (.c 2) (.p (.c 0) (.c 3))))
      ⟶* (.p (.c 0) (.c (2 + (0 + 3)))) := by
  sorry

--  ### Exercise (2 stars): test_multistep_rfl ⭐⭐
-- ### 연습문제(별 2개): test_multistep_rfl ⭐⭐

--  Prove the following reduction, ending the chain with `rfl` instead of
--  `multi_single`.
-- 다음 축약을 증명하라. 마지막 단계에서는 `multi_single` 대신 `rfl`을 사용하라.

theorem test_multistep_rfl :
    (.p (.p (.c 1) (.c 2)) (.c 4)) ⟶* .c ((1 + 2) + 4) := by
  sorry

--  ### Normal Forms Again
-- ### 정규형 다시 보기

--  If `t` reduces to `t'` in zero or more steps and `t'` is a normal form,
--  we say that "`t'` is *a normal form of* `t`."
-- `t`가 0걸음 이상을 거쳐 `t'`으로 축약되고 `t'`이 정규형이면 ‘`t'`은 *`t`의 정규형 중 하나*’라고
-- 한다.

def IsNormalFormOf {α : Type} (R : Relation α) (t t' : α) : Prop :=
  Multi R t t' ∧ IsNormalForm R t'

--  We have already seen that, for our language, single-step reduction is
--  deterministic — i.e., a given term can take a single step in at most
--  one way. It follows that, if `t` can reach a normal form, then this
--  normal form is unique.
-- 이 언어에서 한 걸음 축약이 결정적임은 이미 보았다. 주어진 항이 한 걸음을 취하는 방법은 많아야
-- 하나다. 따라서 `t`가 정규형에 도달할 수 있다면 그 정규형은 유일하다.
--
--  In other words, we can actually pronounce `IsNormalFormOf t t'` as
--  "`t'` is *the* normal form of `t`."
-- 즉 `IsNormalFormOf t t'`는 ‘`t'`은 `t`의 *유일한* 정규형이다’라고 읽어도 된다.

--  ### Exercise (3 stars): normal_forms_unique (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): normal_forms_unique (선택) ⭐⭐⭐

theorem normal_forms_unique :
    Deterministic (IsNormalFormOf Step) := by
  -- We recommend using this initial setup as-is!
-- 증명은 다음에 주어진 설정을 그대로 사용해 시작하기를 권한다.
  intro x y₁ y₂ p₁ p₂
  obtain ⟨p₁₁, p₁₂⟩ := p₁
  obtain ⟨p₂₁, p₂₂⟩ := p₂
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  Indeed, something stronger is true for this language (though not for
--  all the languages we will see): the reduction of *any* term `t` will
--  eventually reach a normal form in a finite number of steps — i.e.,
--  `IsNormalFormOf` is a *total* function. We say the `Step` relation is
--  *normalizing*. To prove it, we need a couple of congruence lemmas.
-- 이 언어에서는 더 강한 성질도 성립한다. *모든* 항 `t`가 유한한 걸음 안에 정규형에 도달한다.
-- 따라서 `IsNormalFormOf`는 *전함수*에 해당한다. 이런 `Step` 관계를 *정규화하는* 관계라고 한다.
-- 뒤에서 만날 모든 언어가 이 성질을 만족하는 것은 아니다. 증명을 위해 합동성 보조정리 두 개를
-- 준비하자.

def Normalizing {α : Type} (R : Relation α) : Prop :=
  ∀ t, ∃ t', IsNormalFormOf R t t'

theorem multistep_congr_1 (t₁ t₁' t₂ : Tm) (h : t₁ ⟶* t₁') :
    (.p t₁ t₂) ⟶* (.p t₁' t₂) := by
  induction h with
  | refl x => exact .refl _
  | step x y z h₁ h₂ ih =>
      apply Multi.step (y := .p y t₂)
      · apply Step.plusLeft
        exact h₁
      · exact ih

--  ### Exercise (2 stars): multistep_congr_2 ⭐⭐
-- ### 연습문제(별 2개): multistep_congr_2 ⭐⭐

theorem multistep_congr_2 (v₁ t₂ t₂' : Tm) (hv : IsValue v₁)
    (h : t₂ ⟶* t₂') :
    (.p v₁ t₂) ⟶* (.p v₁ t₂') := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  With these lemmas in hand, the main proof is a straightforward
-- 이 보조정리들을 사용하면 본 정리는 간단한 귀납으로 증명할 수 있다.
--  induction.
--
--  *Theorem*: The `Step` relation is normalizing — i.e., for every `t`
--  there exists some `t'` such that `t` reduces to `t'` and `t'` is a
--  normal form.
-- *정리*: `Step` 관계는 정규화하는 관계다. 즉 모든 `t`에 대해 `t`가 `t'`으로 축약되고 `t'`이
-- 정규형인 어떤 `t'`이 존재한다.
--
--  *Proof sketch*: By induction on terms. There are two cases:
-- *증명 개요*: 항에 대해 귀납한다. 경우는 두 가지다.
--  - `t = c n` for some `n`. Here `t` doesn't take a step, and we have
--    `t' = t`. We derive the left-hand side by reflexivity and the
--    right-hand side by observing (a) that values are normal forms (by
--    `nf_same_as_value`) and (b) that `t` is a value (by `const`).
-- - 어떤 `n`에 대해 `t = c n`인 경우다. 여기서는 `t`가 한 걸음도 진행하지 않으므로 `t' = t`로
-- 잡는다. 왼쪽 조건은 반사성으로 증명한다. 오른쪽 조건은 (a) `nf_same_as_value`에 따라 값은
-- 정규형이며 (b) `const`에 따라 `t`가 값이라는 사실에서 따라온다.
--  - `t = p t₁ t₂` for some `t₁` and `t₂`. By the IH, `t₁` and `t₂` reduce
--    to normal forms `t₁'` and `t₂'`. Recall that normal forms are values
--    (by `nf_same_as_value`); we therefore know that `t₁' = c n₁` and
--    `t₂' = c n₂` for some `n₁` and `n₂`. We combine the `⟶*` derivations
--    for `t₁` and `t₂` using `multistep_congr_1` and `multistep_congr_2`
--    to prove that `p t₁ t₂` reduces in many steps to `t' = c (n₁ + n₂)`.
--    Finally, `c (n₁ + n₂)` is a value, which is in turn a normal form.
-- - 어떤 `t₁`과 `t₂`에 대해 `t = p t₁ t₂`인 경우다. 귀납 가설에 따라 `t₁`과 `t₂`는 각각 정규형
-- `t₁'`과 `t₂'`으로 축약된다. `nf_same_as_value`에 의해 정규형은 값이므로 어떤 `n₁`과 `n₂`에 대해
-- `t₁' = c n₁`, `t₂' = c n₂`이다. 이제 `multistep_congr_1`과 `multistep_congr_2`로 `t₁`과 `t₂`의
-- `⟶*` 유도를 조합하면 `p t₁ t₂`가 여러 걸음에 걸쳐 `t' = c (n₁ + n₂)`로 축약됨을 보일 수 있다.
-- 마지막으로 `c (n₁ + n₂)`는 값이므로 정규형이다.

theorem step_normalizing : Normalizing Step := by
  intro t
  induction t with
  | c n =>
      exists .c n
      constructor
      · apply Multi.refl
      · apply (nf_same_as_value _).mpr
        apply IsValue.const
  | p t₁ t₂ ih₁ ih₂ =>
      obtain ⟨t₁', hs₁, hnf₁⟩ := ih₁
      obtain ⟨t₂', hs₂, hnf₂⟩ := ih₂
      obtain ⟨n₁⟩ := (nf_same_as_value _).mp hnf₁
      obtain ⟨n₂⟩ := (nf_same_as_value _).mp hnf₂
      exists .c (n₁ + n₂)
      constructor
      · apply multi_trans _ _ _ _ (multistep_congr_1 t₁ (.c n₁) t₂ hs₁)
        apply multi_trans _ _ _ _ (multistep_congr_2 (.c n₁) t₂ (.c n₂) (.const n₁) hs₂)
        apply multi_single
        apply Step.plus
      · apply (nf_same_as_value _).mpr
        apply IsValue.const

--  ### Equivalence of Big-Step and Small-Step
-- ### 큰걸음 평가와 작은걸음 평가의 동치

--  Having defined the operational semantics of our tiny programming
--  language in two different ways (big-step and small-step), it makes
--  sense to ask whether these definitions actually define the same thing!
-- 이 작은 프로그래밍 언어의 실행 의미론을 큰걸음과 작은걸음 두 방식으로 정의했다. 두 정의가 실제로
-- 같은 동작을 나타낼까?
--
--  They do, though it takes a little work to show it. The details are left
--  as an exercise. We consider the two implications separately. First,
--  big-step evaluation implies multi-step reduction to a value.
-- 답은 그렇다. 증명에는 몇 단계가 필요하며 세부 사항은 연습문제로 남긴다. 두 방향을 나누어
-- 살펴보자. 먼저 큰걸음 평가가 성립하면 여러 걸음 축약으로 값에 도달함을 보인다.

--  ### Exercise (3 stars): multistep_of_eval ⭐⭐⭐
-- ### 연습문제(별 3개): multistep_of_eval ⭐⭐⭐

theorem multistep_of_eval (t : Tm) (n : Nat) (h : t ⇓ n) :
    t ⟶* .c n := by
  sorry

--  The key ideas in the proof can be seen in the following picture:
-- 다음 그림에서 증명의 핵심을 볼 수 있다.

--  p t₁ t₂ ⟶            (by plusLeft)
--  p t₁' t₂ ⟶           (by plusLeft)
--  p t₁'' t₂ ⟶          (by plusLeft)
--  ...
--  p (c n₁) t₂ ⟶        (by plusRight)
--  p (c n₁) t₂' ⟶       (by plusRight)
--  p (c n₁) t₂'' ⟶      (by plusRight)
--  ...
--  p (c n₁) (c n₂) ⟶    (by plus)
--  c (n₁ + n₂)

--  That is, the multi-step reduction of a term of the form `p t₁ t₂`
--  proceeds in three phases:
-- 즉 `p t₁ t₂` 꼴의 항을 여러 걸음 축약할 때는 세 단계를 거친다.
--  - First, we use `plusLeft` some number of times to reduce `t₁` to a
--    normal form, which must (by `nf_same_as_value`) be a term of the form
--    `c n₁` for some `n₁`.
-- - 먼저 `plusLeft`를 필요한 만큼 사용해 `t₁`을 정규형으로 축약한다. `nf_same_as_value`에 따라 그
-- 정규형은 어떤 `n₁`에 대한 `c n₁` 꼴이다.
--  - Next, we use `plusRight` some number of times to reduce `t₂` to a
--    normal form, which must again be a term of the form `c n₂` for some
--    `n₂`.
-- - 다음으로 `plusRight`를 필요한 만큼 사용해 `t₂`를 정규형으로 축약한다. 이 정규형 역시 어떤 `n₂`에
-- 대한 `c n₂` 꼴이다.
--  - Finally, we use `plus` one time to reduce `p (c n₁) (c n₂)` to
--    `c (n₁ + n₂)`.
-- - 마지막으로 `plus`를 한 번 사용해 `p (c n₁) (c n₂)`를 `c (n₁ + n₂)`로 축약한다.
--
--  To formalize this intuition, you'll need the congruence lemmas from
--  above, plus some basic properties of `⟶*` (that it is reflexive,
--  transitive, and includes `⟶`).
-- 이 과정을 형식화할 때는 앞서 증명한 합동성 보조정리들과 `⟶*`의 기본 성질을 사용한다. 이 관계는
-- 반사적이고 추이적이며 `⟶`를 포함한다.

--  ### Exercise (3 stars): multistep_of_eval_inf (Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): multistep_of_eval_inf (선택, 수동 채점) ⭐⭐⭐

--  Write a detailed informal version of the proof of `multistep_of_eval`.
--  (A paper exercise — there is no Lean proof to fill in here.)
-- `multistep_of_eval`의 증명을 자세한 비형식적 증명으로 작성하라. 필기 문제이므로 여기에 채워 넣을
-- Lean 증명은 없다.

--  (End of exercise)
-- (연습문제 끝)

--  For the converse, we need one lemma, which establishes a relation
--  between single-step reduction and big-step evaluation. A single step
--  preserves the big-step value.
-- 역방향에는 한 걸음 축약과 큰걸음 평가의 관계를 나타내는 보조정리 하나가 필요하다. 작은 한 걸음은
-- 큰걸음으로 평가한 값을 보존한다.

--  ### Exercise (3 stars): eval_of_step ⭐⭐⭐
-- ### 연습문제(별 3개): eval_of_step ⭐⭐⭐

theorem eval_of_step (t t' : Tm) (n : Nat) (hs : t ⟶ t')
    (he : t' ⇓ n) : t ⇓ n := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  The fact that small-step reduction implies big-step evaluation is now
--  straightforward to prove, once we have factored out the observation
--  that every normal form is a value. The proof proceeds by induction on
--  the multi-step reduction sequence that is buried in the hypothesis
--  `IsNormalFormOf t t'`. (Make sure you understand the statement before
--  you start to work on the proof.)
-- 모든 정규형은 값이라는 사실을 별도로 정리하고 나면, 작은걸음 축약에서 큰걸음 평가가 따라온다는
-- 것을 쉽게 증명할 수 있다. 가설 `IsNormalFormOf t t'` 안에 있는 여러 걸음 축약 순서열에 대해
-- 귀납하면 된다. 증명을 시작하기 전에 명제의 의미부터 분명히 이해하자.

--  ### Exercise (3 stars): eval_of_multistep ⭐⭐⭐
-- ### 연습문제(별 3개): eval_of_multistep ⭐⭐⭐

theorem eval_of_multistep (t t' : Tm) (h : IsNormalFormOf Step t t') :
    ∃ n, t' = .c n ∧ t ⇓ n := by
  sorry

--  ### Exercise (3 stars): interp_tm (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): interp_tm (선택) ⭐⭐⭐

--  Remember that we also defined big-step evaluation of terms as a
--  function `evalF`. Prove that it is equivalent to the relational
--  semantics. (Hint: we just proved that `Eval` and `multistep` are
--  equivalent, so logically it doesn't matter which you choose. One will
--  be easier than the other, though!)
-- 항의 큰걸음 평가를 함수 `evalF`로도 정의했다는 점을 떠올려 보자. 이 함수가 관계로 정의한
-- 의미론과 동치임을 증명하라. 힌트: 방금 `Eval`과 `multistep`이 동치임을 증명했으므로 논리적으로는
-- 어느 쪽을 골라도 된다. 다만 한쪽이 증명하기 더 쉽다.

theorem evalF_eval (t : Tm) (n : Nat) : evalF t = n ↔ t ⇓ n := by
  sorry

--  ## Small-Step Slang
-- ## Slang의 작은걸음 의미론

--  Now for a more serious example: a small-step semantics for the richer
--  arithmetic and boolean expressions of the Slang chapter (with
--  subtraction, multiplication, and the boolean operators) rather than the
--  two-constructor toy language we have used so far.
-- 이제 좀 더 본격적인 예로 넘어가자. 지금까지 쓴 생성자가 두 개뿐인 언어 대신 Slang 장에서 본
-- 산술식과 불리언 식의 작은걸음 의미론을 다룬다. 여기에는 뺄셈, 곱셈, 불리언 연산자도 있다.
--
--  The small-step reduction relations for these expressions are
--  straightforward extensions of the tiny language we've been working up
--  to now. To make them easier to read, we introduce the symbolic
--  notations `⟶a` and `⟶b` for the arithmetic and boolean step relations.
-- 이 식들의 작은걸음 축약 관계는 지금까지 다룬 언어를 자연스럽게 확장한 것이다. 규칙을 읽기 쉽도록
-- 산술식과 불리언 식의 걸음 관계에 각각 `⟶a`와 `⟶b`라는 기호를 붙인다.
--
--  We work in the `Slang` namespace, reusing the arithmetic and boolean
--  expression syntax (`Aexp`, `Bexp`) and the big-step evaluator
--  (`Aexp.eval`) from the `Slang` chapter:
-- `Slang` 이름공간에서 작업하며 `Slang` 장에서 정의한 산술식과 불리언 식의 구문(`Aexp`, `Bexp`)과
-- 큰걸음 평가기 `Aexp.eval`을 재사용한다.

namespace Slang

--  ### Arithmetic Expressions
-- ### 산술식

--  The arithmetic *values* (the normal forms of the small-step relation
--  below) are just the numeric literals:
-- 산술식의 *값*, 곧 아래에서 정의할 작은걸음 관계의 정규형은 숫자 리터럴뿐이다.

inductive IsAValue : Aexp → Prop where
  | num (n : Nat) : IsAValue (.num n)

--  Here is the small-step relation for arithmetic expressions. A compound
--  expression reduces its left operand first; once that is a value, it
--  reduces its right operand; once both are values, it computes the
--  result. (We show the rules for `+` in full; those for `−` and `×` have
--  exactly the same shape.)
-- 산술식의 작은걸음 관계는 다음과 같다. 복합식에서는 왼쪽 피연산자를 먼저 축약한다. 그 피연산자가
-- 값이 되면 오른쪽 피연산자를 축약하고, 둘 다 값이 되면 연산 결과를 계산한다. `+`의 규칙은 모두
-- 보이지만 `−`와 `×`의 규칙도 모양은 정확히 같다.
--
--           a₁ ⟶a a₁'
--      -------------------       (plusLeft)
--      a₁ + a₂ ⟶a a₁' + a₂
--
--          IsAValue v₁
--           a₂ ⟶a a₂'
--      -------------------       (plusRight)
--      v₁ + a₂ ⟶a v₁ + a₂'
--
--      ------------------------  (plus)
--      n₁ + n₂ ⟶a num (n₁ + n₂)

inductive AStep : Aexp → Aexp → Prop where
  | plusLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.plus a₁ a₂) (.plus a₁' a₂)
  | plusRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.plus v₁ a₂) (.plus v₁ a₂')
  | plus (n₁ n₂ : Nat) :
      AStep (.plus (.num n₁) (.num n₂)) (.num (n₁ + n₂))
  | minusLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.minus a₁ a₂) (.minus a₁' a₂)
  | minusRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.minus v₁ a₂) (.minus v₁ a₂')
  | minus (n₁ n₂ : Nat) :
      AStep (.minus (.num n₁) (.num n₂)) (.num (n₁ - n₂))
  | multLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      AStep (.mult a₁ a₂) (.mult a₁' a₂)
  | multRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      AStep (.mult v₁ a₂) (.mult v₁ a₂')
  | mult (n₁ n₂ : Nat) :
      AStep (.mult (.num n₁) (.num n₂)) (.num (n₁ * n₂))

scoped notation:40 a:41 " ⟶a " a':41 => AStep a a'

--  Notice that `AStep` has exactly the shape `Aexp → Aexp → Prop` — i.e.,
--  it is a `Relation Aexp` in the sense of the *Relations* section above.
--  So the generic vocabulary from that section (`Deterministic`,
--  `IsNormalForm`, the multi-step closure `Multi`, ...) applies to it
--  directly.
-- `AStep`의 타입은 정확히 `Aexp → Aexp → Prop`이다. 즉 위의 *관계* 절에서 정의한 `Relation Aexp`에
-- 해당한다. 따라서 그 절의 일반 개념인 `Deterministic`, `IsNormalForm`, 여러 걸음 폐포 `Multi`
-- 등을 그대로 적용할 수 있다.
--
--  Here is a one-step reduction: since the left operand `3` is already a
--  value, the right operand is the one that takes a step.
-- 다음은 한 걸음 축약의 예다. 왼쪽 피연산자 `3`이 이미 값이므로 한 걸음 진행하는 것은 오른쪽
-- 피연산자다.

example :
    (Aexp.plus (.num 3) (.plus (.num 2) (.num 1)))
      ⟶a (.plus (.num 3) (.num 3)) := by
  apply AStep.plusRight
  · apply IsAValue.num
  · apply AStep.plus

--  ### Exercise (2 stars): strong_progress_arith ⭐⭐
-- ### 연습문제(별 2개): strong_progress_arith ⭐⭐

--  Every arithmetic expression is either a value or can take a step — the
--  same *strong progress* property we proved for the toy language, now for
--  the richer `Slang` arithmetic expressions.
-- 모든 산술식은 값이거나 한 걸음 진행할 수 있다. 작은 예제 언어에서 증명한 *강한 진행성*을 더
-- 풍부한 `Slang` 산술식에 대해서도 증명하라.

theorem strong_progress_arith (a : Aexp) :
    IsAValue a ∨ ∃ a', a ⟶a a' := by
  sorry

--  ### Boolean Expressions
-- ### 불리언 식

--  The small-step relation for boolean expressions reduces the arithmetic
--  subexpressions of a comparison (using `⟶a`) and then applies the
--  comparison, and it short-circuits `¬` and `∧` on boolean literals.
-- 불리언 식의 작은걸음 관계는 비교식 안의 산술 부분식을 `⟶a`로 축약한 뒤 비교 연산을 수행한다.
-- 불리언 리터럴에 적용된 `¬`와 `∧`는 결과가 정해지는 대로 단락 평가한다.
--
--  We are not actually going to bother to define boolean values, since
--  they aren't needed in the definition of `⟶b` below (why?), though they
--  might be if our language were a bit more complicated (why?).
-- 여기서는 아래 `⟶b`의 정의에 불리언 값이 따로 필요하지 않아서 정의하지 않는다. 왜 필요하지
-- 않을까? 언어가 조금 더 복잡하다면 필요할 수도 있는데 왜 그럴까?
--
--  Again we show a representative sample; `neq`, `le`, and `gt` follow the
--  same pattern as `eq`.
-- 이번에도 대표적인 규칙만 보인다. `neq`, `le`, `gt`는 `eq`와 같은 형태다.
--
--              a₁ ⟶a a₁'
--         -------------------   (eqLeft)
--         a₁ = a₂ ⟶b a₁' = a₂
--
--             IsAValue v₁
--              a₂ ⟶a a₂'
--         -------------------   (eqRight)
--         v₁ = a₂ ⟶b v₁ = a₂'
--
--         --------------------  (eq)
--         n₁ = n₂ ⟶b (n₁ = n₂)
--
--              b₁ ⟶b b₁'
--            -------------      (notStep)
--            ¬ b₁ ⟶b ¬ b₁'
--
--          ---------------      (notTrue)
--          ¬ true ⟶b false
--
--      -------------------      (andFalse)
--      false ∧ b₂ ⟶b false
--
--  Here are the formal rules.
-- 형식 규칙은 다음과 같다.

inductive BStep : Bexp → Bexp → Prop where
  | eqLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.eq a₁ a₂) (.eq a₁' a₂)
  | eqRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.eq v₁ a₂) (.eq v₁ a₂')
  | eq (n₁ n₂ : Nat) :
      BStep (.eq (.num n₁) (.num n₂)) (.bool (decide (n₁ = n₂)))
  | neqLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.neq a₁ a₂) (.neq a₁' a₂)
  | neqRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.neq v₁ a₂) (.neq v₁ a₂')
  | neq (n₁ n₂ : Nat) :
      BStep (.neq (.num n₁) (.num n₂)) (.bool (decide (n₁ ≠ n₂)))
  | leLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.le a₁ a₂) (.le a₁' a₂)
  | leRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.le v₁ a₂) (.le v₁ a₂')
  | le (n₁ n₂ : Nat) :
      BStep (.le (.num n₁) (.num n₂)) (.bool (decide (n₁ ≤ n₂)))
  | gtLeft {a₁ a₁' a₂ : Aexp}
      (h : AStep a₁ a₁') :
      BStep (.gt a₁ a₂) (.gt a₁' a₂)
  | gtRight {v₁ a₂ a₂' : Aexp}
      (hv : IsAValue v₁)
      (h : AStep a₂ a₂') :
      BStep (.gt v₁ a₂) (.gt v₁ a₂')
  | gt (n₁ n₂ : Nat) :
      BStep (.gt (.num n₁) (.num n₂)) (.bool (decide (n₁ > n₂)))
  | notStep {b₁ b₁' : Bexp}
      (h : BStep b₁ b₁') :
      BStep (.not b₁) (.not b₁')
  | notTrue : BStep (.not (.bool true)) (.bool false)
  | notFalse : BStep (.not (.bool false)) (.bool true)
  | andStep {b₁ b₁' b₂ : Bexp}
      (h : BStep b₁ b₁') :
      BStep (.and b₁ b₂) (.and b₁' b₂)
  | andTrueStep {b₂ b₂' : Bexp} (h : BStep b₂ b₂') :
      BStep (.and (.bool true) b₂) (.and (.bool true) b₂')
  | andFalse (b₂ : Bexp) : BStep (.and (.bool false) b₂) (.bool false)
  | andTrueTrue : BStep (.and (.bool true) (.bool true)) (.bool true)
  | andTrueFalse :
      BStep (.and (.bool true) (.bool false)) (.bool false)

scoped notation:40 b:41 " ⟶b " b':41 => BStep b b'

--  A boolean example — the left comparison operand reduces first:
-- 불리언 식의 예를 보자. 비교 연산의 왼쪽 피연산자가 먼저 축약된다.

example :
    (Bexp.le (.plus (.num 1) (.num 1)) (.num 3))
      ⟶b (.le (.num 2) (.num 3)) := by
  apply BStep.leLeft
  apply AStep.plus

--   ----------------------------------------

--  _Quiz:_

--  Which of these properties does this small-step semantics for `Slang`
--  expressions satisfy? (Yes or No for each.)
-- `Slang` 식의 작은걸음 의미론은 다음 성질 중 어떤 것을 만족하는가? 각각 예 또는 아니요로 답하라.
--  - determinism
-- - 결정성
--  - strong progress (every non-value takes a step)
-- - 강한 진행성(값이 아닌 항은 모두 한 걸음 진행할 수 있다)
--  - values and normal forms coincide (i.e., there are no "stuck" terms)
-- - 값과 정규형의 일치(‘막힌’ 항이 없다)
--  - the step relation is normalizing (i.e., evaluation always terminates)
-- - 걸음 관계의 정규화 성질(평가가 항상 종료한다)

--   ----------------------------------------

--  Let us make good on the first of those answers. Both step relations are
--  *deterministic*: the value guards on the "step the right operand" rules
--  mean that at most one rule ever applies to a given term.
-- 첫 번째 답을 증명해 보자. 두 걸음 관계는 모두 *결정적*이다. ‘오른쪽 피연산자를 한 걸음 진행하는’
-- 규칙에 왼쪽 피연산자가 값이어야 한다는 조건이 있으므로 어떤 항에든 적용할 수 있는 규칙은 많아야
-- 하나다.

--  ### Exercise (3 stars): astep_deterministic ⭐⭐⭐
-- ### 연습문제(별 3개): astep_deterministic ⭐⭐⭐

--  The arithmetic step relation is deterministic. (Structurally this is
--  the value-based determinism proof from the toy language, repeated for
--  `+`, `−`, and `×`; the impossible cross-cases close because a value
--  `num n` cannot step.)
-- 산술식의 걸음 관계는 결정적이다. 증명 구조는 작은 예제 언어에서 값 개념을 사용해 결정성을 증명할
-- 때와 같다. 이를 `+`, `−`, `×`에 대해 반복한다. 규칙이 엇갈려 적용되는 불가능한 경우에는 값
-- `num n`이 한 걸음도 진행할 수 없다는 사실을 사용한다.

theorem astep_deterministic : Deterministic AStep := by
  sorry

--  ### Exercise (3 stars): bstep_deterministic ⭐⭐⭐
-- ### 연습문제(별 3개): bstep_deterministic ⭐⭐⭐

--  The boolean step relation is deterministic too. The comparison cases
--  (`eq`, `neq`, `le`, `gt`) reduce their operands with `⟶a`, so they
--  inherit determinism from `astep_deterministic`; `¬` and the
--  short-circuiting `∧` contribute only base cases.
-- 불리언 식의 걸음 관계도 결정적이다. 비교 연산인 `eq`, `neq`, `le`, `gt`는 `⟶a`로 피연산자를
-- 축약하므로 `astep_deterministic`의 결정성을 그대로 이용할 수 있다. `¬`와 단락 평가되는 `∧`는
-- 기초 경우만 추가한다.

theorem bstep_deterministic : Deterministic BStep := by
  sorry

--  ### Nondeterministic Evaluation
-- ### 비결정적 평가

--  The relation `⟶a` above bakes in a *left-to-right* evaluation order:
--  the rule `plusRight` can fire only once the left operand is already a
--  value (`IsAValue v₁`). But nothing about the *meaning* of `+` requires
--  that order — we could just as well reduce the right operand first, or
--  interleave the two. Different orders are exactly what a concurrent or
--  optimizing implementation might choose, so it is natural to ask whether
--  the choice can affect the final answer.
-- 위의 `⟶a` 관계에는 *왼쪽에서 오른쪽으로* 평가하는 순서가 들어 있다. `plusRight` 규칙은 왼쪽
-- 피연산자가 이미 값일 때(`IsAValue v₁`)만 적용할 수 있다. 하지만 `+`의 *의미*에서 그 순서가
-- 필연적으로 나오는 것은 아니다. 오른쪽을 먼저 축약해도 되고 양쪽의 계산을 번갈아 진행할 수도
-- 있다. 동시 실행이나 최적화를 지원하는 구현에서는 실제로 다른 순서를 선택할 수 있으므로, 그
-- 선택이 최종 결과에 영향을 미치는지 물어볼 만하다.
--
--  Let's find out. We define a second small-step relation, `⟶n`, that is
--  identical to `⟶a` except that we *drop* the `IsAValue` side-condition:
--  either operand may take a step at any time.
-- 이를 확인하려고 두 번째 작은걸음 관계 `⟶n`을 정의한다. `⟶a`에서 보조 조건 `IsAValue`를 *제거*한
-- 것만 다르다. 어느 쪽 피연산자든 언제든지 한 걸음 진행할 수 있다.

inductive ANStep : Aexp → Aexp → Prop where
  | plusLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.plus a₁ a₂) (.plus a₁' a₂)
  | plusRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.plus a₁ a₂) (.plus a₁ a₂')
  | plus (n₁ n₂ : Nat) :
      ANStep (.plus (.num n₁) (.num n₂)) (.num (n₁ + n₂))
  | minusLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.minus a₁ a₂) (.minus a₁' a₂)
  | minusRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.minus a₁ a₂) (.minus a₁ a₂')
  | minus (n₁ n₂ : Nat) :
      ANStep (.minus (.num n₁) (.num n₂)) (.num (n₁ - n₂))
  | multLeft {a₁ a₁' a₂ : Aexp}
      (h : ANStep a₁ a₁') :
      ANStep (.mult a₁ a₂) (.mult a₁' a₂)
  | multRight {a₁ a₂ a₂' : Aexp}
      (h : ANStep a₂ a₂') :
      ANStep (.mult a₁ a₂) (.mult a₁ a₂')
  | mult (n₁ n₂ : Nat) :
      ANStep (.mult (.num n₁) (.num n₂)) (.num (n₁ * n₂))

scoped notation:40 a:41 " ⟶n " a':41 => ANStep a a'

--  Unlike `⟶a`, this relation really is nondeterministic: a single term
--  can step in two different ways, depending on which operand we choose to
--  advance.
-- `⟶a`와 달리 이 관계는 실제로 비결정적이다. 같은 항이라도 어느 피연산자를 먼저 진행시키느냐에
-- 따라 서로 다른 두 걸음을 취할 수 있다.

theorem anstep_not_deterministic : ¬ Deterministic ANStep := by
  intro hd
  have s₁ : ANStep (.plus (.plus (.num 1) (.num 1)) (.plus (.num 2) (.num 2)))
      (.plus (.num 2) (.plus (.num 2) (.num 2))) := by
    exact .plusLeft (.plus 1 1)
  have s₂ : ANStep (.plus (.plus (.num 1) (.num 1)) (.plus (.num 2) (.num 2)))
      (.plus (.plus (.num 1) (.num 1)) (.num 4)) := by
    exact .plusRight (.plus 2 2)
  have heq := hd _ _ _ s₁ s₂
  simp at heq

--  Remarkably, this nondeterminism does *not* affect the final answer. The
--  key observation is that a single step never changes the big-step
--  *value* of an expression — whichever operand we advance, `eval` is
--  preserved.
-- 흥미롭게도 이 비결정성은 최종 결과를 바꾸지 *않는다*. 어느 피연산자를 진행시키든 작은 한 걸음은
-- 식의 큰걸음 평가 *값*을 바꾸지 않는다는 점이 핵심이다. 즉 `eval`이 보존된다.

--  ### Exercise (2 stars): anstep_preserves_eval ⭐⭐
-- ### 연습문제(별 2개): anstep_preserves_eval ⭐⭐

--  Prove that one nondeterministic step leaves the big-step value
--  unchanged. *Hint:* induction on the step derivation; each case is
--  immediate from `eval` and, where present, the induction hypothesis.
-- 비결정적 한 걸음이 큰걸음 평가 값을 보존함을 증명하라. *힌트:* 걸음 유도에 대해 귀납하라. 각
-- 경우는 `eval`의 정의와, 해당하는 경우에는 귀납 가설에서 바로 따라온다.

theorem anstep_preserves_eval (a a' : Aexp) (h : a ⟶n a') :
    a.eval = a'.eval := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  This lifts to any number of steps by a routine induction on the
--  multi-step derivation:
-- 여러 걸음 유도에 대한 간단한 귀납을 사용하면 같은 결과를 임의의 걸음 수로 확장할 수 있다.

theorem multi_anstep_preserves_eval (a a' : Aexp)
    (h : Multi ANStep a a') : a.eval = a'.eval := by
  induction h with
  | refl x => rfl
  | step x y z h₁ _ ih => rw [anstep_preserves_eval x y h₁]; exact ih

--  Finally we can compare the two semantics. The deterministic relation
--  `⟶a` is a *special case* of `⟶n`: every `⟶a` step is also an `⟶n` step
--  (it merely happens, in addition, to respect the `IsAValue` guard).
-- 이제 두 의미론을 비교할 수 있다. 결정적 관계 `⟶a`는 `⟶n`의 *특수한 경우*다. 모든 `⟶a` 걸음은
-- `⟶n` 걸음이기도 하다. 여기에 `IsAValue` 조건까지 만족한다는 점만 다르다.

theorem astep_imp_anstep (a a' : Aexp) (h : a ⟶a a') : a ⟶n a' := by
  induction h with
  | plusLeft _ ih => exact .plusLeft ih
  | plusRight _ _ ih => exact .plusRight ih
  | plus n₁ n₂ => exact .plus n₁ n₂
  | minusLeft _ ih => exact .minusLeft ih
  | minusRight _ _ ih => exact .minusRight ih
  | minus n₁ n₂ => exact .minus n₁ n₂
  | multLeft _ ih => exact .multLeft ih
  | multRight _ _ ih => exact .multRight ih
  | mult n₁ n₂ => exact .mult n₁ n₂

theorem multi_astep_imp_anstep (a a' : Aexp)
    (h : Multi AStep a a') : Multi ANStep a a' := by
  induction h with
  | refl x => exact .refl x
  | step x y z h₁ _ ih =>
      apply Multi.step (y := y)
      · apply astep_imp_anstep
        exact h₁
      · exact ih

--  ### Exercise (3 stars): astep_anstep_agree ⭐⭐⭐
-- ### 연습문제(별 3개): astep_anstep_agree ⭐⭐⭐

--  Now put the pieces together: prove that the deterministic and
--  nondeterministic semantics always compute the *same* final result. That
--  is, if `a` fully reduces to `.num n₁` under `⟶a` and to `.num n₂` under
--  `⟶n`, then `n₁ = n₂`.
-- 앞의 결과를 조합해 결정적 의미론과 비결정적 의미론이 언제나 *같은* 최종 결과를 계산함을
-- 증명하라. 즉 `a`가 `⟶a` 아래에서 `.num n₁`로 완전히 축약되고 `⟶n` 아래에서 `.num n₂`로 완전히
-- 축약되면 `n₁ = n₂`임을 보여라.
--
--  *Hint:* both `.num n₁` and `.num n₂` are reachable by `⟶n` (use
--  `multi_astep_imp_anstep` for the first), and `⟶n` preserves `eval`.
-- *힌트:* `⟶n`을 사용하면 `.num n₁`과 `.num n₂` 모두에 도달할 수 있다. 첫 번째에는
-- `multi_astep_imp_anstep`을 사용하라. 또한 `⟶n`은 `eval`을 보존한다.

theorem astep_anstep_agree (a : Aexp) (n₁ n₂ : Nat)
    (hd : Multi AStep a (.num n₁)) (hn : Multi ANStep a (.num n₂)) :
    n₁ = n₂ := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  So even though `⟶n` is genuinely nondeterministic, the value it
--  eventually produces is completely determined — and it is the same value
--  the deterministic machine (and the big-step evaluator) computes. This
--  *confluence to a unique result* is exactly the property one wants when
--  reordering or parallelizing the evaluation of pure expressions.
-- 따라서 `⟶n`의 계산 과정은 실제로 비결정적이지만 마지막에 얻는 값은 완전히 정해져 있다. 그 값은
-- 결정적 기계와 큰걸음 평가기가 계산하는 값과 같다. 이처럼 *유일한 결과로 합류하는 성질*이야말로
-- 순수한 식의 평가 순서를 바꾸거나 병렬화할 때 필요한 성질이다.

--  ### A Small-Step Stack Machine
-- ### 작은걸음 스택 기계

--  Our last example is a small-step semantics for a *stack machine* that
--  evaluates arithmetic expressions. The machine's instructions push a
--  constant or combine the top two stack entries. The machine's behavior
--  should match the big-step `Aexp.eval` function defined earlier.
-- 마지막 예로 산술식을 평가하는 *스택 기계*의 작은걸음 의미론을 살펴본다. 기계의 명령어는 상수를
-- 스택에 넣거나 스택 맨 위의 두 항목을 조합한다. 이 기계의 동작은 앞에서 정의한 큰걸음 평가 함수
-- `Aexp.eval`과 일치해야 한다.
--
--  A *program* is a list of instructions, and the *stack* is a list of
--  numbers.
-- *프로그램*은 명령어들의 리스트이고, *스택*은 수들의 리스트다.

inductive SInstr where
  | push (n : Nat)
  | plus
  | minus
  | mult

abbrev Stack := List Nat
abbrev Prog := List SInstr

--  The compiler emits code in the postfix order sketched above:
-- 컴파일러는 앞서 본 후위 표기 순서로 코드를 생성한다.

def compile : Aexp → Prog
  | .num n => [.push n]
  | .plus a₁ a₂ => compile a₁ ++ compile a₂ ++ [.plus]
  | .minus a₁ a₂ => compile a₁ ++ compile a₂ ++ [.minus]
  | .mult a₁ a₂ => compile a₁ ++ compile a₂ ++ [.mult]

example :
    compile (.plus (.num 2) (.num 3)) =
      [.push 2, .push 3, .plus] := by
  rfl

--  Now the small-step machine itself: each step consumes the next
--  instruction and updates the stack.
-- 이제 작은걸음 기계 자체를 정의한다. 각 걸음은 다음 명령어 하나를 소비하고 스택을 갱신한다.

inductive StackStep : Prog × Stack → Prog × Stack → Prop where
  | push (p : Prog) (stk : Stack) (n : Nat) :
      StackStep (.push n :: p, stk) (p, n :: stk)
  | plus (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.plus :: p, n :: m :: stk) (p, (m + n) :: stk)
  | minus (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.minus :: p, n :: m :: stk) (p, (m - n) :: stk)
  | mult (p : Prog) (stk : Stack) (n m : Nat) :
      StackStep (.mult :: p, n :: m :: stk) (p, (m * n) :: stk)

--  The machine is deterministic:
-- 이 기계는 결정적이다.

theorem stack_step_deterministic : Deterministic StackStep := by
  intro x y₁ y₂ h₁ h₂
  cases h₁ <;> cases h₂ <;> rfl

--  ### Exercise (3 stars): compiler_is_correct (Advanced) ⭐⭐⭐
-- ### 연습문제(별 3개, 심화): compiler_is_correct ⭐⭐⭐

--  Prove the compiler correct: running the compiled program from the empty
--  stack reduces, in some number of steps, to a stack holding exactly the
--  value of the expression.
-- 컴파일러가 정확함을 증명하라. 빈 스택에서 컴파일된 프로그램을 시작해 몇 걸음 실행하면 식의 값
-- 하나만 들어 있는 스택에 도달한다는 것을 보여라.
--
--  *Hint:* this will not go through by a direct induction — the induction
--  hypothesis is too weak. Prove a more general statement first, about
--  running `compile a` followed by *any* leftover program `p`, starting
--  from *any* stack `stk`. (Reassociating the `++`s with
--  `List.append_assoc`, and chaining steps with
--  `multi_trans`/`multi_single`, are the moves you need.)
-- *힌트:* 곧바로 귀납하면 귀납 가설이 너무 약해 증명이 진행되지 않는다. 먼저 *임의의* 스택 `stk`에서
-- 시작해 `compile a` 뒤에 *임의의* 나머지 프로그램 `p`를 붙여 실행하는 더 일반적인 명제를
-- 증명하라. `List.append_assoc`로 `++`의 결합 순서를 바꾸고 `multi_trans`와 `multi_single`로
-- 걸음들을 연결하면 된다.

theorem compiler_is_correct (a : Aexp) :
    Multi StackStep (compile a, []) ([], [a.eval]) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end Slang

--  ### Automation with `solve_by_elim`
-- ### `solve_by_elim`을 사용한 자동화

--  When experimenting with definitions of programming languages in Lean,
--  we often want to see what a particular term steps to - i.e., we want to
--  find proofs for goals of the form `t ⟶* t'`. Consider, for example,
--  reducing an arithmetic expression using the small-step relation
--  `AStep`.
-- Lean에서 프로그래밍 언어의 정의를 실험하다 보면 특정 항이 어떤 항으로 축약되는지 알고 싶을 때가
-- 많다. 즉 `t ⟶* t'` 형태의 목표를 증명하려는 것이다. 예를 들어 작은걸음 관계 `AStep`으로 산술식을
-- 축약하는 경우를 생각해 보자.

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  apply Multi.step (y := .p (.c 3) (.c 7))
  · apply Step.plusRight
    · apply IsValue.const
    · apply Step.plus
  · apply Multi.step (y := .c 10)
    · apply Step.plus
    · apply Multi.refl

--  Proofs that one term normalizes to another must repeatedly apply
--  `Multi.step` until the term reaches a normal form, with some very
--  simple intermediate steps along the way. Thankfully, we can automate
--  this process with a new tactic: `solve_by_elim`. When supplied with a
--  list of constructors, `solve_by_elim [c₁, c₂, c₃, ...]` will attempt to
--  apply these constructors repeatedly to a goal. It will also
--  automatically attempt to use simple tactics like `rfl`, `trivial`,
--  `congr` and hypotheses from the context in order to solve simple goals.
--  So, for example, the proof above also be written:
-- 한 항이 다른 정규형으로 축약됨을 보이려면 정규형에 도달할 때까지 `Multi.step`을 반복해서
-- 적용하고 중간의 간단한 목표들을 해결해야 한다. 이 과정은 새 전술 `solve_by_elim`으로 자동화할 수
-- 있다. 생성자 목록을 넘긴 `solve_by_elim [c₁, c₂, c₃, ...]`은 그 생성자들을 목표에 반복 적용해
-- 본다. 간단한 목표에는 `rfl`, `trivial`, `congr` 같은 전술과 문맥에 있는 가설도 자동으로
-- 시도한다. 따라서 앞의 증명도 다음과 같이 쓸 수 있다.

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  repeat apply Multi.step <;>
    try solve_by_elim [Step.plusRight, Step.plusLeft, Step.plus, IsValue.const]

--  This one script would suffice to prove most concrete reduction
--  sequences for this simple language. To make it work for others, we
--  would need to supply constructors for those other languages to
--  `solve_by_elim`. The languages we will study in this book can grow to a
--  large number of constructors for their `Step` relations, so we'd like a
--  way to supply all of them to `solve_by_elim` more easily. Luckily, Lean
--  supports this. We can register a constructor (or lemma) for use with
--  `solve_by_elim` with an `attribute` command:
-- 이 간단한 언어의 구체적인 축약 순서열 대부분은 이 스크립트 하나로 증명할 수 있다. 다른 언어에
-- 쓰려면 해당 언어의 생성자를 `solve_by_elim`에 전달해야 한다. 이 책에서 다룰 언어의 `Step` 관계는
-- 생성자가 많아질 수 있으므로 이를 `solve_by_elim`에 한꺼번에 전달하는 방법이 있으면 편리하다.
-- Lean에서는 `attribute` 명령으로 생성자나 보조정리를 `solve_by_elim`에 사용할 수 있도록 등록할 수
-- 있다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Attributes)
--  The command below tags all of these constructors with the `SimpleArith`
--  attribute, which we can then use to automatically pull all of these
--  constructors in when we use `solve_by_elim`. However, due to a
--  limitation of Lean, this attribute needs to be pre-declared in a
--  different file; we can't create it here and then immediately use it.
-- 선택 설명(속성): 아래 명령은 생성자 모두에 `SimpleArith` 속성을 붙인다. 그러면 `solve_by_elim`을
-- 사용할 때 이 속성이 있는 모든 생성자를 자동으로 가져올 수 있다. 다만 Lean에서는 이 속성을 다른
-- 파일에 미리 선언해야 한다. 여기서 생성하자마자 곧바로 사용할 수는 없다.
--
--  For this book, we've predeclared all the attributes we'll use in a file
--  called `AttributeDecls.lean`, following the typical pattern from
--  libraries like Mathlib.
--  END DETAILS
-- 이 책에서는 Mathlib 같은 라이브러리에서 흔히 사용하는 방식에 따라 필요한 모든 속성을
-- `AttributeDecls.lean` 파일에 미리 선언해 두었다. 선택 설명은 여기까지다.

attribute [SimpleArith]
  Step.plusRight Step.plusLeft Step.plus IsValue.const

--  This `using` option then tells `solve_by_elim` to try to use every
--  constructor we've registered with the supplied attribute:
-- 이제 `using` 옵션을 주면 `solve_by_elim`은 지정한 속성으로 등록된 생성자를 모두 시도한다.

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  repeat apply Multi.step <;>
    try solve_by_elim using SimpleArith

--  We can package all this up into a dedicated tactic for solving
--  reduction sequences, which we'll call `normalize`:
-- 이 과정을 축약 순서열을 증명하는 전용 전술로 묶어 `normalize`라고 부르자.

syntax "normalize" " using " ident,+ : tactic

macro_rules
  | `(tactic| normalize using $xs,*) =>
    `(tactic|
      first
      | apply Multi.refl
      | (apply Multi.step
         · solve_by_elim (maxDepth := 15) (constructor := false) only using $xs,*
         · normalize using $xs,*))

--  And voilà:
-- 이제 다음처럼 쓸 수 있다.

example : (.p (.c 3) (.p (.c 3) (.c 4))) ⟶* (.c 10) := by
  normalize using SimpleArith

--  ### Exercise (1 star): normalize_ex ⭐
-- ### 연습문제(별 1개): normalize_ex ⭐

--  Use the `normalize` tactic to prove the following. You will need to
--  supply the term `e'` yourself.
-- `normalize` 전술로 다음 명제를 증명하라. 항 `e'`은 직접 제시해야 한다.

theorem normalize_ex :
    exists e', (.p (.c 3) (.p (.c 2) (.c 1))) ⟶* e' ∧ IsValue e' := by
  sorry

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (Smallstep.v)
-- (** * Smallstep: Small-step Operational Semantics *)
-- * Smallstep: 작은걸음 실행 의미론
-- 
-- Set Warnings "-notation-overridden".
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import EqNat.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import Lia.
-- From Stdlib Require Import List. Import ListNotations.
-- From PLF Require Import Maps.
-- From PLF Require Import Imp.
-- 
-- Definition FILL_IN_HERE := <{True}>.
-- 
-- (** The evaluators we have seen so far (for [aexp]s, [bexp]s,
--     commands, ...) have been formulated in a "big-step" style: they
--     specify how a given expression can be evaluated to its final
--     value (or a how command plus a store can be evaluated to a final
--     store) "all in one big step."
-- 지금까지 [aexp], [bexp], 명령 등에 대해 본 평가기는 ‘큰걸음’ 방식으로 정의했다. 식이 최종값으로
-- 평가되는 과정이나 명령과 저장소에서 최종 저장소를 얻는 과정을 ‘한 번의 큰 걸음’으로 나타낸다.
-- 
--     This style is simple and natural for many purposes -- indeed,
--     Gilles Kahn, who popularized it, called it _natural semantics_.
--     But there are some things it does not do well.  In particular, it
--     does not give us a convenient way of talking about _concurrent_
--     programming languages, where the semantics of a program -- the
--     essence of how it behaves -- includes not just which input states
--     get mapped to which output states, but also the intermediate
--     states that it passes through along the way; this is crucial,
--     since these states can also be observed by concurrently executing
--     code.
-- 큰걸음 방식은 여러 경우에 간단하고 자연스럽다. 이 방식을 널리 알린 Gilles Kahn은 이를 _자연
-- 의미론_이라 불렀다. 하지만 _동시성_ 프로그래밍 언어를 다루기에는 불편하다. 프로그램의 동작을
-- 설명하려면 어느 입력 상태가 어느 출력 상태로 가는지뿐 아니라 도중에 어떤 상태를 거치는지도
-- 알아야 한다. 동시에 실행되는 다른 코드가 중간 상태를 관찰할 수 있기 때문이다.
-- 
--     Another shortcoming of the big-step style is more technical but
--     equally critical in many situations.
-- 큰걸음 방식에는 좀 더 기술적이지만 여러 상황에서 마찬가지로 중요한 한계도 있다.
-- 
--     Suppose we want to define a variant of Imp where variables could
--     hold _either_ numbers _or_ lists of numbers.  In the syntax of
--     this extended language, it will be possible to write strange
--     expressions like [2 + nil], and our semantics for arithmetic
--     expressions will then need to say something about how such
--     expressions behave.  One possibility is to maintain the convention
--     that every arithmetic expression evaluates to some number by
--     choosing some way of viewing a list as a number -- e.g., by
--     specifying that a list should be interpreted as [0] when it occurs
--     in a context expecting a number.  But this would be a bit of a
--     hack.
-- 변수에 _수_ 또는 _수의 리스트_를 저장할 수 있는 Imp의 변형을 정의한다고 하자. 확장된 문법으로는
-- [2 + nil] 같은 이상한 식도 쓸 수 있으므로 산술식의 의미론은 이런 식의 동작도 설명해야 한다.
-- 리스트를 수로 해석하는 규칙을 정하면 모든 산술식이 어떤 수로 평가된다는 기존 규약을 지킬 수
-- 있다. 예를 들어 수가 필요한 자리에 리스트가 오면 [0]으로 해석하도록 정할 수도 있지만 이는 다소
-- 임의적이다.
-- 
--     A much more natural approach is simply to say that the behavior of
--     the expression [2+nil] is _undefined_ -- i.e., it doesn't evaluate
--     to any result at all.  And we can easily do this: we just have to
--     formulate [aeval] and [beval] as [Inductive] propositions rather
--     than [Fixpoint]s, so that we can make them partial functions
--     instead of total ones.
-- 더 자연스러운 방법은 식 [2+nil]의 동작이 _정의되지 않았다_고 하는 것이다. 즉 평가해서 얻을 수
-- 있는 결과가 없다. [aeval]과 [beval]을 [Fixpoint] 대신 [Inductive] 명제로 서술하면 전함수가 아닌
-- 부분함수로 만들 수 있으므로 이렇게 정의하기는 쉽다.
-- 
--     Now, however, we encounter a serious deficiency.  In this
--     language, a command might fail to map a given starting state to
--     any ending state for _two quite different reasons_: either because
--     the execution gets into an infinite loop or because, at some
--     point, the program tries to do an operation that makes no sense,
--     such as adding a number to a list, so that none of the evaluation
--     rules can be applied.
-- 하지만 여기서 큰 문제가 하나 드러난다. 주어진 초기 상태에서 명령이 어떤 최종 상태에도 도달할 수
-- 없는 데는 _서로 다른 두 가지 이유_가 있다. 실행이 무한 반복에 빠질 수도 있고, 수와 리스트를
-- 더하는 등 의미 없는 연산을 시도해 어느 평가 규칙도 적용할 수 없게 될 수도 있다.
-- 
--     These two outcomes -- nontermination vs. getting stuck in an
--     erroneous configuration -- should not be confused.  In particular,
--     we want to _allow_ the first (because permitting the possibility
--     of infinite loops is the price we pay for the convenience of
--     programming with general looping constructs like [while]) but
--     _prevent_ the second (which is just wrong), for example by adding
--     some form of _typechecking_ to the language.  Indeed, this will be
--     a major topic in the rest of the course.  As a first step, we need
--     a way of presenting the semantics that allows us to distinguish
--     nontermination from erroneous "stuck states."
-- 비종료와 오류 상태에서 막히는 일은 구분해야 한다. [while] 같은 반복 구문을 편리하게 사용하는
-- 대가로 무한 반복의 가능성은 _허용_하지만 잘못된 상태에서 막히는 일은 _예방_하고 싶다. 예를 들어
-- 언어에 _타입 검사_를 도입할 수 있다. 이 문제는 남은 강의의 주요 주제 중 하나다. 우선 의미론에서
-- 비종료와 잘못된 ‘막힌 상태’를 구별할 방법이 필요하다.
-- 
--     So, for lots of reasons, we'd like to have a finer-grained way of
--     defining and reasoning about program behaviors.  This is the topic
--     of the present chapter.  Our goal is to replace the "big-step"
--     [eval] relation with a "small-step" relation that specifies, for a
--     given program, how its atomic steps of computation are
--     performed. *)
-- 이런 이유로 프로그램 동작을 더 세밀하게 정의하고 추론하는 방법을 이 장에서 살펴본다. 목표는
-- 큰걸음 [eval] 관계를 주어진 프로그램의 계산이 한 단계씩 어떻게 진행되는지를 지정하는 작은걸음
-- 관계로 바꾸는 것이다.
-- 
-- (* ################################################################# *)
-- (** * A Toy Language *)
-- * 작은 예제 언어
-- 
-- (** To save space in the discussion, let's start with an
--     incredibly simple language containing just constants and
--     addition.  (We use single letters -- [C] and [P] (for Constant and
--     Plus) -- as constructor names, for brevity.)  At the end of the
--     chapter, we'll see how to apply the same techniques to the full
--     Imp language.  *)
-- 설명을 간결하게 하려고 상수와 덧셈만 있는 아주 간단한 언어에서 시작하자. 생성자 이름도
-- Constant와 Plus에서 따온 한 글자 [C]와 [P]로 줄여 쓴다. 장의 끝에서는 같은 기법을 전체 Imp
-- 언어에 적용하는 방법을 살펴본다.
-- 
-- Inductive tm : Type :=
--   | C : nat -> tm         (* Constant *)
-- 상수
--   | P : tm -> tm -> tm.   (* Plus *)
-- 덧셈
-- 
-- (** Here is a standard evaluator for this language, written in
--     the big-step style that we've been using up to this point. *)
-- 지금까지 사용한 큰걸음 방식으로 이 언어의 표준 평가기를 작성하면 다음과 같다.
-- 
-- Fixpoint evalF (t : tm) : nat :=
--   match t with
--   | C n => n
--   | P t1 t2 => evalF t1 + evalF t2
--   end.
-- 
-- (** Here is the same evaluator, written in exactly the same
--     style, but formulated as an inductively defined relation.
--     We use the notation [t ==> n] for "[t] evaluates to [n]."
-- 같은 평가기를 같은 방식으로 작성하되 이번에는 귀납적으로 정의한 관계로 서술한다. ‘[t]가 [n]으로
-- 평가된다’를 [t ==> n]으로 쓴다.
-- 
--                                ---------                               (E_C)
--                                C n ==> n
-- 
--                                t1 ==> n1
--                                t2 ==> n2
--                            -------------------                         (E_P)
--                            P t1 t2 ==> n1 + n2
-- *)
-- 
-- Reserved Notation " t '==>' n " (at level 50, left associativity).
-- 
-- Inductive eval : tm -> nat -> Prop :=
--   | E_C : forall n,
--       C n ==> n
--   | E_P : forall t1 t2 n1 n2,
--       t1 ==> n1 ->
--       t2 ==> n2 ->
--       P t1 t2 ==> (n1 + n2)
-- 
-- where " t '==>' n " := (eval t n).
-- 
-- Module SimpleArith1.
-- 
-- (** Now, here is the corresponding _small-step_ evaluation relation.
-- 이에 대응하는 _작은걸음_ 평가 관계는 다음과 같다.
-- 
--                      -------------------------------                (ST_PCC)
--                      P (C n1) (C n2) --> C (n1 + n2)
-- 
--                               t1 --> t1'
--                          --------------------                        (ST_P1)
--                          P t1 t2 --> P t1' t2
-- 
--                               t2 --> t2'
--                       ----------------------------                   (ST_P2)
--                       P (C n1) t2 --> P (C n1) t2'
-- *)
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_PCC : forall n1 n2,
--       P (C n1) (C n2) --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--       t1 --> t1' ->
--       P t1 t2 --> P t1' t2
--   | ST_P2 : forall n1 t2 t2',
--       t2 --> t2' ->
--       P (C n1) t2 --> P (C n1) t2'
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- (** Things to notice:
-- 다음 세 가지에 주목하자.
-- 
--     - We are defining a single reduction step, in which just one [P]
--       node is replaced by its value.
-- - 여기서 정의하는 것은 축약 한 단계다. 한 번에 [P] 노드 하나만 그 값으로 바뀐다.
-- 
--     - Each step finds the _leftmost_ [P] node that is ready to
--       go (both of its operands are constants) and rewrites it in
--       place.  The first rule tells how to rewrite this [P] node
--       itself; the other two rules tell how to find it.
-- - 각 단계에서는 두 피연산자가 모두 상수여서 계산할 준비가 된 [P] 노드 중 _가장 왼쪽_에 있는 것을
-- 찾아 그 자리에서 다시 쓴다. 첫 번째 규칙은 이 [P] 노드 자체를 바꾸는 방법을, 나머지 두 규칙은
-- 해당 노드를 찾아가는 방법을 나타낸다.
-- 
--     - A term that is just a constant cannot take a step. *)
-- - 상수 하나뿐인 항은 더 진행할 단계가 없다.
-- 
-- (** Let's pause and check a couple of examples of reasoning with
--     the [step] relation... *)
-- 이제 [step] 관계로 추론하는 예를 두 개 살펴보자.
-- 
-- (** If [t1] can take a step to [t1'], then [P t1 t2] steps
--     to [P t1' t2]: *)
-- [t1]이 한 걸음에 [t1']으로 갈 수 있으면 [P t1 t2]는 한 걸음에 [P t1' t2]로 간다.
-- 
-- Example test_step_1 :
--       P
--         (P (C 1) (C 3))
--         (P (C 2) (C 4))
--       -->
--       P
--         (C 4)
--         (P (C 2) (C 4)).
-- Proof.
--   apply ST_P1. apply ST_PCC.  Qed.
-- 
-- (** **** Exercise: 1 star, standard (test_step_2)
-- **** 연습문제: 별 1개, 표준 (test_step_2)
-- 
--     Right-hand sides of sums can take a step only when the
--     left-hand side is finished: if [t2] can take a step to [t2'],
--     then [P (C n) t2] steps to [P (C n) t2']: *)
-- 덧셈의 오른쪽은 왼쪽의 계산이 끝난 뒤에야 한 걸음 진행할 수 있다. [t2]가 한 걸음에 [t2']으로 갈
-- 수 있으면 [P (C n) t2]는 한 걸음에 [P (C n) t2']로 간다.
-- 
-- Example test_step_2 :
--       P
--         (C 0)
--         (P
--           (C 2)
--           (P (C 1) (C 3)))
--       -->
--       P
--         (C 0)
--         (P
--           (C 2)
--           (C 4)).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End SimpleArith1.
-- 
-- (* ################################################################# *)
-- (** * Relations *)
-- * 관계
-- 
-- (** We will be working with several different single-step
--     relations, so it is helpful to generalize a bit and state a few
--     definitions and theorems about relations in general.  (The
--     optional chapter [Rel.v] in _Logical Foundations_ develops some of
--     these ideas in a bit more detail; reviewing that chapter may be
--     useful if the treatment here feels too terse.) *)
-- 이 장에서는 여러 종류의 한 걸음 관계를 다루므로 일반적인 관계에 관한 정의와 정리 몇 가지를 먼저
-- 살펴보면 편리하다. _『논리적 기초』_의 선택 장 [Rel.v]에서는 이 개념들 중 일부를 더 자세히
-- 다룬다. 설명이 지나치게 짧게 느껴지면 그 장을 다시 살펴보자.
-- 
-- (** A _binary relation_ on a set [X] is a family of propositions
--     parameterized by two elements of [X] -- i.e., a proposition about
--     pairs of elements of [X].  *)
-- 집합 [X] 위의 _이항 관계_는 [X]의 원소 두 개를 매개변수로 받는 명제들의 모음이다. 즉 [X]에
-- 속하는 두 원소 사이에 어떤 관계가 성립하는지를 나타낸다.
-- 
-- Definition relation (X : Type) := X -> X -> Prop.
-- 
-- (** Our main examples of such relations in this chapter will be
--     the single-step reduction relation, [-->], and its multi-step
--     variant, [-->*], defined below, but there are many other
--     examples -- e.g., the "equals," "less than," "less than or equal
--     to," and "is the square of" relations on numbers, and the "prefix
--     of" relation on lists and strings. *)
-- 이 장에서는 주로 한 걸음 축약 관계 [-->]와 아래에서 정의할 여러 걸음 관계 [-->*]를 다룬다. 다른
-- 예로는 수 사이의 ‘같다’, ‘작다’, ‘작거나 같다’, ‘제곱이다’ 관계와 리스트나 문자열 사이의
-- ‘접두부이다’ 관계가 있다.
-- 
-- (** One simple property of the [-->] relation is that, like the
--     big-step evaluation relation for Imp, it is _deterministic_.
-- [-->] 관계의 간단한 성질 하나는 Imp의 큰걸음 평가 관계처럼 _결정적_이라는 것이다.
-- 
--     _Theorem_: For each [t], there is at most one [t'] such that [t]
--     steps to [t'] ([t --> t'] is provable). *)
-- _정리_: 각 [t]에 대해 [t]가 한 걸음에 도달할 수 있는 [t']는 많아야 하나다. 여기서 도달할 수
-- 있다는 것은 [t --> t']를 증명할 수 있다는 뜻이다.
-- 
-- (** _Proof sketch_: We show that if [x] steps to both [y1] and
--     [y2], then [y1] and [y2] are equal, by induction on a derivation
--     of [step x y1].  There are several cases to consider, depending on
--     the last rule used in this derivation and the last rule in the
--     given derivation of [step x y2].
-- _증명 개요_: [x]가 한 걸음에 [y1]에도 [y2]에도 도달할 수 있다면 [y1]과 [y2]가 같음을 보인다.
-- [step x y1]의 유도에 대해 귀납하며, 이 유도에서 마지막으로 쓴 규칙과 주어진 [step x y2]의
-- 유도에서 마지막으로 쓴 규칙에 따라 경우를 나눈다.
-- 
--       - If both are [ST_PCC], the result is immediate.
-- - 양쪽 모두 [ST_PCC]이면 결론이 바로 따라온다.
-- 
--       - The cases when both derivations end with [ST_P1] or
--         [ST_P2] follow by the induction hypothesis.
-- - 두 유도가 모두 [ST_P1]로 끝나거나 모두 [ST_P2]로 끝나는 경우에는 귀납 가설을 적용한다.
-- 
--       - It cannot happen that one is [ST_PCC] and the other
--         is [ST_P1] or [ST_P2], since this would imply that [x]
--         has the form [P t1 t2] where both [t1] and [t2] are
--         constants (by [ST_PCC]) _and_ one of [t1] or [t2]
--         has the form [P _].
-- - 하나가 [ST_PCC]이고 다른 하나가 [ST_P1] 또는 [ST_P2]일 수는 없다. [x]가 [P t1 t2] 꼴일 때
-- [ST_PCC]에 따르면 [t1]과 [t2]가 모두 상수여야 하는데, 다른 규칙에 따르면 둘 중 하나는 [P _]
-- 꼴이어야 하기 때문이다.
-- 
--       - Similarly, it cannot happen that one is [ST_P1] and the
--         other is [ST_P2], since this would imply that [x] has the
--         form [P t1 t2] where [t1] has both the form [P t11 t12] and the
--         form [C n]. [] *)
-- - 마찬가지로 하나가 [ST_P1]이고 다른 하나가 [ST_P2]일 수도 없다. 그러려면 [x]가 [P t1 t2] 꼴이고
-- [t1]이 동시에 [P t11 t12] 꼴이면서 [C n] 꼴이어야 한다. []
-- 
-- (** Formally: *)
-- 형식적으로 적으면 다음과 같다.
-- 
-- Definition deterministic {X : Type} (R : relation X) :=
--   forall x y1 y2 : X, R x y1 -> R x y2 -> y1 = y2.
-- 
-- Module SimpleArith2.
-- Import SimpleArith1.
-- 
-- Theorem step_deterministic:
--   deterministic step.
-- Proof.
--   unfold deterministic. intros x y1 y2 Hy1.
--   generalize dependent y2.
--   induction Hy1; intros y2 Hy2.
--   - (* ST_PCC *) inversion Hy2; subst.
--     + (* ST_PCC *) reflexivity.
--     + (* ST_P1 *) inversion H2.
--     + (* ST_P2 *) inversion H2.
--   - (* ST_P1 *) inversion Hy2; subst.
--     + (* ST_PCC *)
--       inversion Hy1.
--     + (* ST_P1 *)
--       apply IHHy1 in H2. rewrite H2. reflexivity.
--     + (* ST_P2 *)
--       inversion Hy1.
--   - (* ST_P2 *) inversion Hy2; subst.
--     + (* ST_PCC *)
--       inversion Hy1.
--     + (* ST_P1 *) inversion H2.
--     + (* ST_P2 *)
--       apply IHHy1 in H2. rewrite H2. reflexivity.
-- Qed.
-- 
-- End SimpleArith2.
-- 
-- (** There is some annoying repetition in this proof.  Each use of
--     [inversion Hy2] results in three subcases, only one of which is
--     relevant (the one that matches the current case in the induction
--     on [Hy1]).  The other two subcases need to be dismissed by finding
--     the contradiction among the hypotheses and doing inversion on it.
-- 이 증명에는 반복되는 부분이 있다. [inversion Hy2]를 쓸 때마다 하위 경우가 셋 생기는데 그 가운데
-- [Hy1]에 대한 귀납의 현재 경우와 일치하는 하나만 필요하다. 나머지 둘에서는 가정들 사이의 모순을
-- 찾아 해당 가정에 역전을 적용해 경우를 배제해야 한다.
-- 
--     The following custom tactic, called [solve_by_inverts], can be
--     helpful in such cases.  It will solve the goal if it can be solved
--     by inverting some hypothesis; otherwise, it fails. *)
-- 이럴 때 도움이 되는 전용 전술이 [solve_by_inverts]다. 가정 하나를 역전해 목표를 해결할 수 있으면
-- 증명을 끝내고, 그렇지 않으면 실패한다.
-- 
-- Ltac solve_by_inverts n :=
--   match goal with | H : ?T |- _ =>
--   match type of T with Prop =>
--     solve [
--       inversion H;
--       match n with S (S (?n')) => subst; solve_by_inverts (S n') end ]
--   end end.
-- 
-- (** The details of how this works are not important, but it
--     illustrates the power of Rocq's [Ltac] language for
--     programmatically defining special-purpose tactics.  It looks
--     through the current proof state for a hypothesis [H] (the first
--     [match]) of type [Prop] (the second [match]) such that performing
--     inversion on [H] (followed by a recursive invocation of the same
--     tactic, if its argument [n] is greater than one) completely solves
--     the current goal.  If no such hypothesis exists, it fails.
-- 세부 구현을 모두 이해할 필요는 없지만, 특정 목적에 맞는 전술을 프로그래밍할 수 있는 Rocq의
-- [Ltac]이 얼마나 강력한지 보여 준다. 첫 번째 [match]는 현재 증명 상태에서 가설 [H]를 찾고, 두
-- 번째 [match]는 그 타입이 [Prop]인지 본다. [H]를 역전한 뒤, 인자 [n]이 1보다 크면 같은 전술을
-- 재귀적으로 호출해 현재 목표가 완전히 해결되는지 확인한다. 그런 가설이 없으면 실패한다.
-- 
--     We will usually want to call [solve_by_inverts] with argument
--     [1] (especially as larger arguments can lead to very slow proof
--     checking), so we define [solve_by_invert] as a shorthand for this
--     case. *)
-- 주로 인자 [1]로 [solve_by_inverts]를 호출한다. 인자가 커지면 증명 검사가 아주 느려질 수 있으므로
-- 이 경우를 줄여 [solve_by_invert]라고 정의한다.
-- 
-- Ltac solve_by_invert :=
--   solve_by_inverts 1.
-- 
-- (** The proof of the previous theorem can now be simplified... *)
-- 이제 앞 정리의 증명을 단순화할 수 있다.
-- 
-- Module SimpleArith3.
-- Import SimpleArith1.
-- 
-- Theorem step_deterministic_alt: deterministic step.
-- Proof.
--   intros x y1 y2 Hy1.
--   generalize dependent y2.
--   induction Hy1; intros y2 Hy2;
--     inversion Hy2; subst; try solve_by_invert.
--   - (* ST_PCC *) reflexivity.
--   - (* ST_P1 *)
--     apply IHHy1 in H2. rewrite H2. reflexivity.
--   - (* ST_P2 *)
--     apply IHHy1 in H2. rewrite H2. reflexivity.
-- Qed.
-- 
-- End SimpleArith3.

namespace SimpleArith3
theorem step_deterministic_alt : Deterministic SimpleArith1.Step :=
  SimpleArith2.step_deterministic
end SimpleArith3
-- 
-- (* ================================================================= *)
-- (** ** Values *)
-- ** 값
-- 
-- (** Next, it will be useful to slightly reformulate the
--     definition of single-step reduction by stating it in terms of
--     "values." *)
-- 이제 ‘값’이라는 개념을 사용해 한 걸음 축약의 정의를 조금 바꾸어 보자.
-- 
-- (** It can be useful to think of the [-->] relation as defining an
--     _abstract machine_:
-- [-->] 관계가 추상 기계를 정의한다고 생각하면 이해에 도움이 된다.
-- 
--       - At any moment, the _state_ of the machine is a term.
-- - 어느 시점에서나 기계의 상태는 항 하나다.
-- 
--       - A _step_ of the machine is an atomic unit of computation --
--         here, a single "add" operation.
-- - 기계의 한 스텝은 더 나누지 않는 계산 단위다. 여기서는 덧셈 한 번이다.
-- 
--       - The _halting states_ of the machine are ones where there is no
--         more computation to be done. *)
-- - 더는 계산할 것이 없는 상태가 기계의 정지 상태다.
-- 
-- (** We can then _execute_ a term [t] as follows:
-- 그러면 항 [t]를 다음처럼 실행할 수 있다.
-- 
--       - Take [t] as the starting state of the machine.
-- - [t]를 기계의 시작 상태로 삼는다.
-- 
--       - Repeatedly use the [-->] relation to find a sequence of
--         machine states, starting with [t], where each state steps to
--         the next.
-- - [-->] 관계를 반복 적용해 [t]에서 출발하고 각 상태가 다음 상태로 한 스텝 진행하는 상태열을
-- 찾는다.
-- 
--       - When no more reduction is possible, "read out" the final state
--         of the machine as the result of execution. *)
-- - 더 축약할 수 없을 때 기계의 최종 상태를 읽어 실행 결과로 삼는다.
-- 
-- (** Intuitively, it is clear that the final states of our
--     machine are always terms of the form [C n] for some [n].
--     We call such terms _values_. *)
-- 직관적으로 이 기계가 멈추는 상태는 언제나 어떤 [n]에 대해 [C n] 꼴인 항이다. 이런 항을 값이라고
-- 부른다.
-- 
-- Inductive value : tm -> Prop :=
--   | v_C : forall n, value (C n).
-- 
-- (** Having introduced the idea of values, we can use it in the
--     definition of the [-->] relation to write [ST_P2] rule in a
--     slightly more elegant way: *)
-- 값의 개념을 도입했으니 [-->]의 정의에 이를 사용해 [ST_P2] 규칙을 조금 더 간결하게 쓸 수 있다.
-- 
-- (**
--                      -------------------------------                (ST_PCC)
--                      P (C n1) (C n2) --> C (n1 + n2)
-- 
--                               t1 --> t1'
--                          --------------------                        (ST_P1)
--                          P t1 t2 --> P t1' t2
-- 
--                                value v1
--                               t2 --> t2'
--                          --------------------                        (ST_P2)
--                          P v1 t2 --> P v1 t2'
-- *)
-- 
-- (** Again, the variable names in the informal presentation carry
--     important information: by convention, [v1] ranges only over
--     values, while [t1] and [t2] range over arbitrary terms.
-- 비형식적으로 쓴 규칙에서도 변수 이름에는 중요한 정보가 담겨 있다. 관례상 [v1]은 값만 가리키고
-- [t1]과 [t2]는 임의의 항을 가리킨다.
-- 
--     (Given this convention, the explicit [value] hypothesis is
--     arguably redundant, since the naming convention tells us where to
--     add it when translating the informal rule to Rocq.  We'll keep it
--     for now, to maintain a close correspondence between the informal
--     and Rocq versions of the rules, but later on we'll drop it in
--     informal rules for brevity.) *)
-- 이 관례를 따르면 비형식적 규칙의 [value] 가정은 생략해도 된다. Rocq으로 옮길 때 어디에 넣어야
-- 하는지 변수 이름으로 알 수 있기 때문이다. 당장은 비형식적 규칙과 Rocq 정의를 쉽게 대조할 수
-- 있도록 남겨 두고, 뒤에서는 간결하게 쓰기 위해 비형식적 규칙에서 생략한다.
-- 
-- (**  Here are the formal rules: *)
-- 이를 형식화한 규칙은 다음과 같다.
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_PCC : forall n1 n2,
--           P (C n1) (C n2)
--       --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--         t1 --> t1' ->
--         P t1 t2 --> P t1' t2
--   | ST_P2 : forall v1 t2 t2',
--         value v1 ->                     (* <--- n.b. *)
--         t2 --> t2' ->
--         P v1 t2 --> P v1 t2'
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (redo_determinism)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (redo_determinism)
-- 
--     As a sanity check on this change, let's re-verify determinism.
--     Here's an informal proof:
-- 이 변경이 타당한지 확인하기 위해 결정성을 다시 증명해 보자. 먼저 비형식적인 증명을 보자.
-- 
--     _Proof sketch_: We must show that if [x] steps to both [y1] and
--     [y2], then [y1] and [y2] are equal.  Consider the final rules used
--     in the derivations of [step x y1] and [step x y2].
-- 증명 개요: [x]에서 한 스텝으로 [y1]에도, [y2]에도 갈 수 있다면 [y1]과 [y2]가 같음을 보여야 한다.
-- [step x y1]과 [step x y2]의 유도에서 마지막으로 적용한 규칙을 살펴보자.
-- 
--     - If both are [ST_PCC], the result is immediate.
-- - 양쪽 모두 [ST_PCC]이면 결론이 바로 따라온다.
-- 
--     - The cases when both derivations end with [ST_P1] or
--       [ST_P2] follow by the induction hypothesis.
-- - 두 유도가 모두 [ST_P1]로 끝나거나 모두 [ST_P2]로 끝나는 경우에는 귀납 가설을 적용한다.
-- 
--     - It cannot happen that one is [ST_PCC] and the other
--       is [ST_P1] or [ST_P2], since this would imply that [x] has
--       the form [P t1 t2] where both [t1] and [t2] are constants (by
--       [ST_PCC]) _and_ one of [t1] or [t2] has the form [P
--       _].
-- - 하나가 [ST_PCC]이고 다른 하나가 [ST_P1] 또는 [ST_P2]일 수는 없다. [x]가 [P t1 t2] 꼴일 때
-- [ST_PCC]에 따르면 [t1]과 [t2]가 모두 상수여야 하는데, 다른 규칙에 따르면 둘 중 하나는 [P _]
-- 꼴이어야 하기 때문이다.
-- 
--     - Similarly, it cannot happen that one is [ST_P1] and the other
--       is [ST_P2], since this would imply that [x] has the form [P
--       t1 t2] where [t1] both has the form [P t11 t12] and is a
--       value (hence has the form [C n]). [] *)
-- - 마찬가지로 한쪽이 [ST_P1]이고 다른 쪽이 [ST_P2]일 수는 없다. 그러려면 [x]가 [P t1 t2] 꼴이면서
-- [t1]이 [P t11 t12] 꼴인 동시에 값, 즉 [C n] 꼴이어야 한다. []
-- 
-- (** Most of this proof is the same as the one above.  But to get
--     maximum benefit from the exercise you should try to write your
--     formal version from scratch and just use the earlier one if you
--     get stuck. *)
-- 증명 대부분은 앞의 증명과 같다. 그래도 충분히 연습하려면 형식 증명을 처음부터 직접 작성해 보고,
-- 막혔을 때만 앞의 증명을 참고하자.
-- 
-- Theorem step_deterministic :
--   deterministic step.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Strong Progress and Normal Forms *)
-- ** 강한 진행성과 정규형
-- 
-- (** The definition of single-step reduction for our toy language
--     is fairly simple, but for a larger language it would be easy to
--     forget one of the rules and accidentally create a situation where
--     some term cannot take a step even though it has not been
--     completely reduced to a value.  The following theorem shows that
--     we did not, in fact, make such a mistake here. *)
-- 이 작은 언어의 한 걸음 축약은 정의가 비교적 간단하다. 언어가 더 커지면 규칙 하나를 빠뜨려 어떤
-- 항이 아직 값으로 다 축약되지 않았는데도 더는 진행할 수 없게 만들기 쉽다. 다음 정리는 이
-- 언어에서는 그런 실수가 없음을 보여 준다.
-- 
-- (** _Theorem_ (_Strong Progress_): If [t] is a term, then either [t]
--     is a value or else there exists a term [t'] such that [t --> t']. *)
-- 정리(강한 진행성): 항 [t]는 값이거나, [t --> t']를 만족하는 항 [t']가 존재한다.
-- 
-- (** _Proof_: By induction on [t].
-- 증명: [t]에 대한 귀납법을 쓴다.
-- 
--     - Suppose [t = C n]. Then [t] is a value.
-- - [t = C n]이라고 하자. 그러면 [t]는 값이다.
-- 
--     - Suppose [t = P t1 t2], where (by the IH) [t1] either is a value
--       or can step to some [t1'], and where [t2] is either a value or
--       can step to some [t2']. We must show [P t1 t2] is either a value
--       or steps to some [t'].
-- - [t = P t1 t2]라고 하자. 귀납 가설에 의해 [t1]은 값이거나 어떤 [t1']로 한 스텝 진행할 수 있고,
-- [t2] 역시 값이거나 어떤 [t2']로 한 스텝 진행할 수 있다. [P t1 t2]가 값이거나 어떤 [t']로 한 스텝
-- 진행함을 보여야 한다.
-- 
--       - If [t1] and [t2] are both values, then [t] can take a step, by
--         [ST_PCC].
-- - [t1]과 [t2]가 모두 값이면 [ST_PCC]에 의해 [t]가 한 스텝 진행한다.
-- 
--       - If [t1] is a value and [t2] can take a step, then so can [t],
--         by [ST_P2].
-- - [t1]이 값이고 [t2]가 한 스텝 진행할 수 있으면 [ST_P2]에 의해 [t]도 한 스텝 진행한다.
-- 
--       - If [t1] can take a step, then so can [t], by [ST_P1].  []
-- - [t1]이 한 스텝 진행할 수 있으면 [ST_P1]에 의해 [t]도 한 스텝 진행한다. []
-- 
--    Or, formally: *)
-- 형식적 증명은 다음과 같다.
-- 
-- Theorem strong_progress : forall t,
--   value t \/ (exists t', t --> t').
-- Proof.
--   induction t.
--   - (* C case *) left. apply v_C.
-- C의 경우
--   - (* P case *) right. destruct IHt1 as [IHt1 | [t1' Ht1] ].
-- P의 경우
--     + (* t1 is a value *) destruct IHt2 as [IHt2 | [t2' Ht2] ].
-- t1은 값이다.
--       * (* t2 is a value *) inversion IHt1. inversion IHt2.
-- t2가 값이다.
--         exists (C (n + n0)).
--         apply ST_PCC.
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         exists (P t1 t2').
--         apply ST_P2; auto.
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       exists (P t1' t2).
--       apply ST_P1. apply Ht1.
-- Qed.
-- 
-- (** This important property is called _strong progress_, because
--     every term either is a value or can "make progress" by stepping to
--     some other term.  (The qualifier "strong" distinguishes it from a
--     more refined version that we'll see in later chapters, called
--     simply _progress_.) *)
-- 이 중요한 성질을 강한 진행성이라고 한다. 모든 항은 값이거나 다른 항으로 한 스텝 ‘진행’할 수 있기
-- 때문이다. ‘강한’이라는 수식어는 뒤에서 볼 더 세밀한 성질인 ‘진행성’과 구별하기 위해 붙였다.
-- 
-- (** The idea of "making progress" can be extended to tell us something
--     interesting about values in this language: they are exactly the
--     terms that do _not_ make progress in this sense.
-- 이 언어의 값과 진행 가능성 사이에는 더 흥미로운 관계가 있다. 바로 이 의미에서 진행할 수 없는
-- 항들이 정확히 값이다.
-- 
--     To state this observation formally, let's begin by giving a name
--     to "terms that cannot make progress."  We'll call them _normal
--     forms_.  *)
-- 이를 형식적으로 표현하기 위해 ‘진행할 수 없는 항’에 이름을 붙이자. 이런 항을 정규형이라고
-- 부른다.
-- 
-- Definition normal_form {X : Type}
--               (R : relation X) (t : X) : Prop :=
--   ~ exists t', R t t'.
-- 
-- (** Note that this definition specifies what it is to be a normal form
--     for an _arbitrary_ relation [R] over an arbitrary set [X], not
--     just for the particular single-step reduction relation over terms
--     that we are interested in at the moment.  We'll re-use the same
--     terminology for talking about other relations later in the
--     course. *)
-- 이 정의는 지금 관심을 두는 항의 한 단계 축약 관계에만 적용되지 않는다. 임의의 집합 [X] 위에
-- 정의된 임의의 관계 [R]에 대한 정규형을 정의한다. 뒤에서 다른 관계를 다룰 때도 같은 용어를 쓴다.
-- 
-- (** We can use this terminology to generalize the observation we
--     made in the strong progress theorem: in this language (though not
--     necessarily, in general), normal forms and values are actually the
--     same thing. *)
-- 이 용어를 사용하면 강한 진행성 정리에서 관찰한 사실을 더 일반적인 말로 표현할 수 있다. 일반적인
-- 언어에서 항상 그런 것은 아니지만 이 언어에서는 정규형과 값이 정확히 일치한다.
-- 
-- Lemma value_is_nf : forall v,
--   value v -> normal_form step v.
-- Proof.
--   unfold normal_form. intros v H contra.
--   destruct contra. destruct H. inversion H0.
-- Qed.
-- 
-- Lemma nf_is_value : forall t,
--   normal_form step t -> value t.
-- Proof. (* a corollary of [strong_progress]... *)
-- [strong_progress]의 따름정리
--   unfold normal_form. intros t H.
--   assert (G : value t \/ exists t', t --> t').
--   { apply strong_progress. }
--   destruct G as [G | G].
--   - (* l *) apply G.
--   - (* r *) contradiction.
-- Qed.
-- 
-- Corollary nf_same_as_value : forall t,
--   normal_form step t <-> value t.
-- Proof.
--   split.
--   - apply nf_is_value.
--   - apply value_is_nf.
-- Qed.
-- 
-- (** Why is this interesting?
-- 이 점이 왜 흥미로울까?
-- 
--     Because [value] is a syntactic concept -- it is defined by looking
--     at the way a term is written -- while [normal_form] is a semantic
--     one -- it is defined by looking at how the term steps.
-- [value]는 항을 어떻게 썼는지를 살펴 정의하는 구문 개념인 데 비해, [normal_form]은 항이 어떻게 한
-- 스텝 진행하는지를 보고 정의하는 의미 개념이기 때문이다.
-- 
--     It is not obvious that these concepts should characterize the same
--     set of terms!  *)
-- 두 개념으로 골라낸 항의 집합이 같아야 한다는 것은 결코 자명하지 않다.
-- 
-- (** Indeed, we could easily have written the definitions (incorrectly)
--     so that they would _not_ coincide... *)
-- 실제로 정의를 조금만 잘못 쓰면 두 개념은 쉽게 어긋날 수 있다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (value_not_same_as_normal_form1)
-- **** 연습문제: 별 3개, 표준, 선택 (value_not_same_as_normal_form1)
-- 
--     We might, for example, define [value] so that it
--     includes some terms that are not finished reducing:
-- 예를 들어 [value]를 정의할 때 아직 축약이 끝나지 않은 항을 포함시킬 수도 있다.
-- 
--     (Even if you don't work this exercise and the following ones
--     in Rocq, make sure you can think of an example of such a term.) *)
-- 이 문제와 이어지는 문제를 Rocq에서 직접 풀지 않더라도 그런 항의 예를 하나 떠올려 보자.
-- 
-- Module Temp1.
-- 
-- Inductive value : tm -> Prop :=
--   | v_C : forall n, value (C n)
--   | v_funny : forall t1 n,
--                 value (P t1 (C n)).              (* <--- *)
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- Inductive step : tm -> tm -> Prop :=
--   | ST_PCC : forall n1 n2,
--       P (C n1) (C n2) --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--       t1 --> t1' ->
--       P t1 t2 --> P t1' t2
--   | ST_P2 : forall v1 t2 t2',
--       value v1 ->
--       t2 --> t2' ->
--       P v1 t2 --> P v1 t2'
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- Lemma value_not_same_as_normal_form :
--   exists v, value v /\ ~ normal_form step v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- End Temp1.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (value_not_same_as_normal_form2)
-- **** 연습문제: 별 2개, 표준, 선택 (value_not_same_as_normal_form2)
-- 
--     Or we might (again, wrongly) define [step] so that it permits
--     something designated as a value to reduce further. *)
-- 반대로 [step]을 잘못 정의해 값으로 지정한 항이 더 축약될 수 있게 만들 수도 있다.
-- 
-- Module Temp2.
-- 
-- Inductive value : tm -> Prop :=
--   | v_C : forall n, value (C n).         (* Original definition *)
-- 원래 정의
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_Funny : forall n,
--       C n --> P (C n) (C 0)                  (* <--- NEW *)
--   | ST_PCC : forall n1 n2,
--       P (C n1) (C n2) --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--       t1 --> t1' ->
--       P t1 t2 --> P t1' t2
--   | ST_P2 : forall v1 t2 t2',
--       value v1 ->
--       t2 --> t2' ->
--       P v1 t2 --> P v1 t2'
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- Lemma value_not_same_as_normal_form :
--   exists v, value v /\ ~ normal_form step v.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- End Temp2.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (value_not_same_as_normal_form3)
-- **** 연습문제: 별 3개, 표준, 선택 (value_not_same_as_normal_form3)
-- 
--     Finally, we might define [value] and [step] so that there is some
--     term that is not a value but that cannot take a step in the [step]
--     relation.  Such terms are said to be _stuck_.  In this case, this is
--     caused by a mistake in the semantics, but we will also see
--     situations where, even in a correct language definition, it makes
--     sense to allow some terms to be stuck. *)
-- 마지막으로 [value]와 [step]을 정의한 결과, 값도 아니고 [step] 관계에서 한 스텝도 진행할 수 없는
-- 항이 생길 수 있다. 이런 항은 ‘막혔다(stuck)’고 한다. 여기서는 의미론을 잘못 정의해서 생긴
-- 일이지만, 뒤에서는 언어를 올바르게 정의해도 일부 항이 막히도록 두는 편이 자연스러운 경우를 볼
-- 것이다.
-- 
-- Module Temp3.
-- 
-- Inductive value : tm -> Prop :=
--   | v_C : forall n, value (C n).
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_PCC : forall n1 n2,
--       P (C n1) (C n2) --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--       t1 --> t1' ->
--       P t1 t2 --> P t1' t2
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- (** (Note that [ST_P2] is missing.) *)
-- [ST_P2]가 빠졌음에 주목하자.
-- 
-- Lemma value_not_same_as_normal_form :
--   exists t, ~ value t /\ normal_form step t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- End Temp3.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Additional Exercises *)
-- *** 추가 연습문제
-- 
-- Module Temp4.
-- 
-- (** Here is another very simple language whose terms, instead of being
--     just addition expressions and numbers, are just the booleans true
--     and false plus a conditional expression... *)
-- 또 다른 간단한 언어를 보자. 이번에는 수와 덧셈식 대신 불리언 true와 false, 그리고 조건식만으로
-- 항을 구성한다.
-- 
-- Inductive tm : Type :=
--   | tru : tm
--   | fls : tm
--   | test : tm -> tm -> tm -> tm.
-- 
-- Inductive value : tm -> Prop :=
--   | v_tru : value tru
--   | v_fls : value fls.
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_IfTrue : forall t1 t2,
--       test tru t1 t2 --> t1
--   | ST_IfFalse : forall t1 t2,
--       test fls t1 t2 --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       test t1 t2 t3 --> test t1' t2 t3
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- (** **** Exercise: 1 star, standard, optional (smallstep_bools)
-- **** 연습문제: 별 1개, 표준, 선택 (smallstep_bools)
-- 
--     Which of the following propositions are provable?  (This is just a
--     thought exercise, but for an extra challenge feel free to prove
--     your answers in Rocq.) *)
-- 다음 명제 중 어떤 것을 증명할 수 있는가? 생각만 해 보는 문제지만, 더 도전하고 싶다면 Rocq에서
-- 직접 증명해도 좋다.
-- 
-- Definition bool_step_prop1 :=
--   fls --> fls.
-- 
-- (* FILL IN HERE *)
-- 
-- Definition bool_step_prop2 :=
--      test
--        tru
--        (test tru tru tru)
--        (test fls fls fls)
--   -->
--      tru.
-- 
-- (* FILL IN HERE *)
-- 
-- Definition bool_step_prop3 :=
--      test
--        (test tru tru tru)
--        (test tru tru tru)
--        fls
--    -->
--      test
--        tru
--        (test tru tru tru)
--        fls.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_smallstep_bools : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (strong_progress_bool)
-- **** 연습문제: 별 3개, 표준, 선택 (strong_progress_bool)
-- 
--     Just as we proved a progress theorem for plus expressions, we can
--     do so for boolean expressions as well. *)
-- 덧셈식에 대한 진행성 정리를 증명했듯이 불리언 식에서도 같은 정리를 증명할 수 있다.
-- 
-- Theorem strong_progress_bool : forall t,
--   value t \/ (exists t', t --> t').
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (step_deterministic) *)
-- **** 연습문제: 별 2개, 표준, 선택 (step_deterministic)
-- Theorem step_deterministic : deterministic step.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- Module Temp5.
-- 
-- (** **** Exercise: 2 stars, standard (smallstep_bool_shortcut)
-- **** 연습문제: 별 2개, 표준 (smallstep_bool_shortcut)
-- 
--     Suppose we want to add a "short circuit" to the step relation for
--     boolean expressions, so that it can recognize when the [then] and
--     [else] branches of a conditional are the same value (either
--     [tru] or [fls]) and reduce the whole conditional to this
--     value in a single step, even if the guard has not yet been reduced
--     to a value. For example, we would like this proposition to be
--     provable:
-- 불리언 식의 스텝 관계에 ‘단락’ 규칙을 추가하고 싶다고 하자. 조건식의 [then]과 [else]가 같은 값([tru]
-- 또는 [fls])이면 조건을 아직 값으로 축약하지 않았더라도 전체 조건식을 그 값으로 한 스텝에
-- 축약한다. 예를 들어 다음 명제를 증명할 수 있기를 바란다.
-- 
--          test
--             (test tru tru tru)
--             fls
--             fls
--      -->
--          fls.
-- *)
-- 
-- (** Write an extra clause for the step relation that achieves this
--     effect and prove [bool_step_prop4]. *)
-- 이 동작을 구현하는 절을 스텝 관계에 추가하고 [bool_step_prop4]를 증명해 보자.
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_IfTrue : forall t1 t2,
--       test tru t1 t2 --> t1
--   | ST_IfFalse : forall t1 t2,
--       test fls t1 t2 --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       test t1 t2 t3 --> test t1' t2 t3
--   (* FILL IN HERE *)
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- Definition bool_step_prop4 :=
--          test
--             (test tru tru tru)
--             fls
--             fls
--      -->
--          fls.
-- 
-- Example bool_step_prop4_holds :
--   bool_step_prop4.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (properties_of_altered_step)
-- **** 연습문제: 별 3개, 표준, 선택 (properties_of_altered_step)
-- 
--     It can be shown that the determinism and strong progress theorems
--     for the step relation in the lecture notes also hold for the
--     definition of [step] given above.
-- 강의 노트에 나온 스텝 관계의 결정성과 강한 진행성 정리는 위에서 정의한 [step]에 대해서도
-- 성립함을 보일 수 있다.
-- 
--     After we add the clause [ST_ShortCircuit]...
-- 이제 [ST_ShortCircuit] 절을 추가하면 어떻게 될까?
-- 
--     - Is the [step] relation still deterministic?  Write yes or no and
--       briefly (1 sentence) explain your answer.
-- - [step]은 여전히 결정적인가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명해 보자.
-- 
--       Optional: prove your answer correct in Rocq. *)
-- 선택 문제: Rocq으로 답이 옳음을 증명해 보자.
-- 
-- (* FILL IN HERE
--    - Does a strong progress theorem hold? Write yes or no and
--      briefly (1 sentence) explain your answer.
-- - 강한 진행성 정리는 성립하는가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명해 보자.
-- 
--      Optional: prove your answer correct in Rocq.
-- 선택 문제: Rocq으로 답이 옳음을 증명해 보자.
-- *)
-- 
-- (* FILL IN HERE
--    - In general, is there any way we could cause strong progress to
--      fail if we took away one or more constructors from the original
--      step relation? Write yes or no and briefly (1 sentence) explain
--      your answer.
-- - 일반적으로 원래 스텝 관계에서 생성자를 하나 이상 제거하면 강한 진행성이 성립하지 않게 할 수
-- 있는가? 예 또는 아니요로 답하고 이유를 한 문장으로 설명해 보자.
-- 
-- (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_properties_of_altered_step : option (nat*string) := None.
-- (** [] *)
-- 
-- End Temp5.
-- End Temp4.

namespace PLF.Smallstep.Temp4

inductive Term where
  | tru | fls
  | test (c yes no : Term)

inductive Value : Term → Prop where
  | tru : Value .tru
  | fls : Value .fls

inductive Step : Term → Term → Prop where
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)

def bool_step_prop1 := Step .fls .fls
def bool_step_prop2 := Step (.test .tru (.test .tru .tru .tru) (.test .fls .fls .fls)) .tru
def bool_step_prop3 := Step (.test (.test .tru .tru .tru) (.test .tru .tru .tru) .fls)
                            (.test .tru (.test .tru .tru .tru) .fls)

theorem strong_progress_bool (t : Term) : Value t ∨ ∃ u, Step t u := by sorry
theorem step_deterministic : Deterministic Step := by sorry

namespace Temp5

inductive Step : Term → Term → Prop where
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)
  -- Add the rule for identical value branches here.
-- 두 분기가 같은 값일 때 적용하는 규칙을 여기에 추가하라.

def bool_step_prop4 := Step (.test (.test .tru .tru .tru) .fls .fls) .fls

theorem bool_step_prop4_holds : bool_step_prop4 := by sorry

end Temp5
end PLF.Smallstep.Temp4

-- 
-- (* ################################################################# *)
-- (** * Multi-Step Reduction *)
-- * 다단계 축약
-- 
-- (** We've been working so far with the _single-step reduction_
--     relation [-->], which formalizes the individual steps of an
--     abstract machine for executing programs.
-- 지금까지는 프로그램을 실행하는 추상 기계의 스텝 하나를 형식화하는 한 단계 축약 관계 [-->]를
-- 다뤘다.
-- 
--     We can use the same machine to reduce programs to completion -- to
--     find out what final result they yield.  This can be formalized as
--     follows:
-- 같은 기계로 프로그램을 끝까지 축약해 최종 결과를 구할 수 있다. 이를 다음과 같이 형식화한다.
-- 
--     - First, we define a _multi-step reduction relation_ [-->*], which
--       relates terms [t] and [t'] if [t] can reach [t'] by any number
--       (including zero) of single reduction steps.
-- - 먼저 다단계 축약 관계 [-->*]를 정의한다. 한 단계 축약을 0번 이상 적용해 [t]에서 [t']에 도달할
-- 수 있을 때 두 항을 이 관계로 연결한다.
-- 
--     - Then we define a "result" of a term [t] as a normal form that
--       [t] can reach by multi-step reduction. *)
-- - 그다음 항 [t]의 ‘결과’를 [t]에서 다단계 축약으로 도달할 수 있는 정규형으로 정의한다.
-- 
-- (** Since we'll want to reuse the idea of multi-step reduction many
--     times with many different single-step relations, let's pause and
--     define the concept generically.
-- 여러 한 단계 관계에 다단계 축약을 반복해서 사용할 것이므로 이 개념을 먼저 일반적으로 정의하자.
-- 
--     Given a relation [R] (e.g., the step relation [-->]), we define a
--     new relation [multi R], called the _multi-step closure of [R]_ as
--     follows. *)
-- 관계 [R](예를 들어 스텝 관계 [-->])가 주어지면 ‘[R]의 다단계 폐포’라고 하는 새 관계 [multi R]를
-- 다음처럼 정의한다.
-- 
-- Inductive multi {X : Type} (R : relation X) : relation X :=
--   | multi_refl : forall (x : X), multi R x x
--   | multi_step : forall (x y z : X),
--                     R x y ->
--                     multi R y z ->
--                     multi R x z.
-- 
-- (** (In the [Rel] chapter of _Logical Foundations_ and in
--     the Rocq standard library, this relation is called
--     [clos_refl_trans_1n].  We give it a shorter name here for the sake
--     of readability.) *)
-- _Logical Foundations_의 [Rel] 장과 Rocq 표준 라이브러리에서는 이 관계를 [clos_refl_trans_1n]이라고
-- 부른다. 여기서는 읽기 쉽게 더 짧은 이름을 쓴다.
-- 
-- (** The effect of this definition is that [multi R] relates two
--     elements [x] and [y] if
-- 이 정의에 따르면 다음 중 하나가 성립할 때 [multi R]가 두 원소 [x]와 [y]를 연결한다.
-- 
--        - [x = y], or
-- - [x = y]이거나,
--        - [R x y], or
-- - [R x y]이거나,
--        - there is some nonempty sequence [z1], [z2], ..., [zn] such that
-- - 다음을 만족하는 비어 있지 않은 원소열 [z1], [z2], ..., [zn]이 있다.
-- 
--            R x z1
--            R z1 z2
--            ...
--            R zn y.
-- 
--     Intuitively, if [R] describes a single-step of computation, then
--     [z1] ... [zn] are the intermediate steps of computation that get
--     us from [x] to [y]. *)
-- [R]이 계산 한 스텝을 기술한다면 [z1]에서 [zn]까지는 [x]에서 [y]에 이르는 계산의 중간 상태로
-- 이해하면 된다.
-- 
-- (** We write [-->*] for the [multi step] relation on terms. *)
-- 항 위에 정의한 [multi step] 관계를 [-->*]로 표기한다.
-- 
-- Notation " t '-->*' t' " := (multi step t t') (at level 40).
-- 
-- (** The relation [multi R] has several crucial properties.
-- 관계 [multi R]에는 몇 가지 중요한 성질이 있다.
-- 
--     First, it is obviously _reflexive_ (that is, [forall x, multi R x
--     x]).  In the case of the [-->*] (i.e., [multi step]) relation, the
--     intuition is that a term can execute to itself by taking zero
--     steps of reduction. *)
-- 첫째, 반사적이다. 즉, [forall x, multi R x x]가 성립한다. [-->*], 곧 [multi step]에서 이는 어떤
-- 항이든 0단계 축약으로 자기 자신에 도달할 수 있다는 뜻이다.
-- 
-- (** Second, it contains [R] -- that is, single-step reductions are a
--     particular case of multi-step executions.  (It is this fact that
--     justifies the word "closure" in the term "multi-step closure of
--     [R].") *)
-- 둘째, [R]을 포함한다. 한 단계 축약도 다단계 실행의 특수한 경우다. ‘[R]의 다단계 폐포’라는 이름에
-- ‘폐포’가 들어가는 근거다.
-- 
-- Theorem multi_R : forall (X : Type) (R : relation X) (x y : X),
--     R x y -> (multi R) x y.
-- Proof.
--   intros X R x y H.
--   apply multi_step with y.
--   - apply H.
--   - apply multi_refl.
-- Qed.
-- 
-- (** Third, [multi R] is _transitive_. *)
-- 셋째, [multi R]는 추이적이다.
-- 
-- Theorem multi_trans :
--   forall (X : Type) (R : relation X) (x y z : X),
--       multi R x y  ->
--       multi R y z ->
--       multi R x z.
-- Proof.
--   intros X R x y z G H.
--   induction G.
--     - (* multi_refl *) assumption.
--     - (* multi_step *)
--       apply multi_step with y.
--       + assumption.
--       + apply IHG. assumption.
-- Qed.
-- 
-- (** In particular, for the [multi step] relation on terms, if
--     [t1 -->* t2] and [t2 -->* t3], then [t1 -->* t3]. *)
-- 특히 항에 대한 [multi step] 관계에서는 [t1 -->* t2]이고 [t2 -->* t3]이면 [t1 -->* t3]이다.
-- 
-- (* ================================================================= *)
-- (** ** Examples
-- ** 예제
-- 
--     Here's a specific instance of the [multi step] relation: *)
-- 다음은 [multi step] 관계가 성립하는 구체적인 예다.
-- 
-- Lemma test_multistep_1:
--       P
--         (P (C 0) (C 3))
--         (P (C 2) (C 4))
--    -->*
--       C ((0 + 3) + (2 + 4)).
-- Proof.
--   apply multi_step with
--             (P (C (0 + 3))
--                (P (C 2) (C 4))).
--   { apply ST_P1. apply ST_PCC. }
--   apply multi_step with
--             (P (C (0 + 3))
--                (C (2 + 4))).
--   { apply ST_P2.
--     - apply v_C.
--     - apply ST_PCC. }
--   apply multi_R.
--   apply ST_PCC.
-- Qed.
-- 
-- (** Here's an alternate proof of the same fact that uses [eapply] to
--     avoid explicitly constructing all the intermediate terms. *)
-- 같은 사실을 [eapply]로 증명하면 모든 중간 항을 명시적으로 구성하지 않아도 된다.
-- 
-- Lemma test_multistep_1':
--       P
--         (P (C 0) (C 3))
--         (P (C 2) (C 4))
--   -->*
--       C ((0 + 3) + (2 + 4)).
-- Proof.
--   eapply multi_step. { apply ST_P1. apply ST_PCC. }
--   eapply multi_step. { apply ST_P2.
--                        - apply v_C.
--                        - apply ST_PCC. }
--   eapply multi_step. { apply ST_PCC. }
--   apply multi_refl.
-- Qed.
-- 
-- (** **** Exercise: 1 star, standard, optional (test_multistep_2) *)
-- **** 연습문제: 별 1개, 표준, 선택 (test_multistep_2)
-- Lemma test_multistep_2:
--   C 3 -->* C 3.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (test_multistep_3) *)
-- **** 연습문제: 별 1개, 표준, 선택 (test_multistep_3)
-- Lemma test_multistep_3:
--       P (C 0) (C 3)
--    -->*
--       P (C 0) (C 3).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (test_multistep_4) *)
-- **** 연습문제: 별 2개, 표준 (test_multistep_4)
-- Lemma test_multistep_4:
--       P
--         (C 0)
--         (P
--           (C 2)
--           (P (C 0) (C 3)))
--   -->*
--       P
--         (C 0)
--         (C (2 + (0 + 3))).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Normal Forms Again *)
-- ** 다시 보는 정규형
-- 
-- (** If [t] reduces to [t'] in zero or more steps and [t'] is a
--     normal form, we say that "[t'] is a normal form of [t]." *)
-- [t]가 0단계 이상의 축약으로 [t']가 되고 [t']가 정규형이면 “[t']는 [t]의 정규형이다”라고 한다.
-- 
-- Definition normal_form_of {X : Type} (R : relation X)  (t t' : X) :=
--   ((multi R) t t' /\ normal_form R t').
-- 
-- (** We have already seen that, for our language, single-step
--     reduction is deterministic -- i.e., a given term can take a single
--     step in at most one way.  It follows from this that, if [t] can
--     reach a normal form, then this normal form is unique.
-- 이 언어에서 한 단계 축약은 결정적임을 이미 보았다. 즉, 각 항이 한 스텝 진행하는 방법은 많아야
-- 하나다. 따라서 [t]가 정규형에 도달할 수 있다면 그 정규형은 유일하다.
-- 
--     In other words, we can actually pronounce [normal_form t t'] as
--     "[t'] is _the_ normal form of [t]." *)
-- 그러므로 [normal_form t t']는 “[t']가 [t]의 유일한 정규형이다”라고 읽어도 된다.
-- 
-- (** **** Exercise: 3 stars, standard, optional (normal_forms_unique) *)
-- **** 연습문제: 별 3개, 표준, 선택 (normal_forms_unique)
-- Theorem normal_forms_unique:
--   deterministic (normal_form_of step).
-- Proof.
--   (* We recommend using this initial setup as-is! *)
-- 증명은 다음에 주어진 설정을 그대로 사용해 시작하기를 권한다.
--   unfold deterministic. unfold normal_form_of.
--   intros x y1 y2 P1 P2.
--   destruct P1 as [P11 P12].
--   destruct P2 as [P21 P22].
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** Indeed, something stronger is true for this language (though
--     not for all the languages we will see): the reduction of _any_
--     term [t] will eventually reach a normal form in a finite number of steps-- i.e.,
--     [normal_form_of] is a _total_ function.  We say the [step]
--     relation is _normalizing_. *)
-- 이 언어에서는 더 강한 성질도 성립하지만 앞으로 볼 모든 언어에서 그런 것은 아니다. 어떤 항 [t]든
-- 유한 번 축약하면 결국 정규형에 도달한다. 즉, [normal_form_of]는 전함수다. 이때 [step] 관계가
-- 정규화된다고 한다.
-- 
-- Definition normalizing {X : Type} (R : relation X) :=
--   forall t, exists t', normal_form_of R t t'.
-- 
-- (** To prove that [step] is normalizing, we need a couple of lemmas.
--     First, we observe that, if [t] reduces to [t'] in many steps, then
--     the same sequence of reduction steps within [t] is also possible
--     when [t] appears as the first argument to [P], and
--     similarly when [t] appears as the second argument to [P]
--     (and the first argument is a value). *)
-- [step]의 정규화를 증명하려면 보조정리 두 개가 필요하다. [t]가 여러 단계에 걸쳐 [t']로 축약된다면
-- [t]가 [P]의 첫 번째 인자에 놓여도 [t] 내부에서 같은 순서로 축약할 수 있다. [t]가 두 번째 인자일
-- 때도 첫 번째 인자가 값이라면 마찬가지다.
-- 
-- Lemma multistep_congr_1 : forall t1 t1' t2,
--      t1 -->* t1' ->
--      P t1 t2 -->* P t1' t2.
-- Proof.
--   intros t1 t1' t2 H. induction H.
--   - (* multi_refl *) apply multi_refl.
--   - (* multi_step *) apply multi_step with (P y t2).
--     + apply ST_P1. apply H.
--     + apply IHmulti.
-- Qed.
-- 
-- (** **** Exercise: 2 stars, standard (multistep_congr_2) *)
-- **** 연습문제: 별 2개, 표준 (multistep_congr_2)
-- Lemma multistep_congr_2 : forall v1 t2 t2',
--      value v1 ->
--      t2 -->* t2' ->
--      P v1 t2 -->* P v1 t2'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** With these lemmas in hand, the main proof is a straightforward
-- 이 보조정리들을 사용하면 본 정리는 간단한 귀납으로 증명할 수 있다.
--     induction.
-- 
--     _Theorem_: The [step] function is normalizing -- i.e., for every
--     [t] there exists some [t'] such that [t] reduces to [t'] and [t']
--     is a normal form.
-- 정리: [step]은 정규화된다. 즉, 모든 [t]에 대해 [t]가 [t']로 축약되고 [t']가 정규형인 어떤 [t']가
-- 존재한다.
-- 
--     _Proof sketch_: By induction on terms.  There are two cases to
--     consider:
-- 증명 개요: 항에 대한 귀납법을 쓴다. 경우는 둘이다.
-- 
--     - [t = C n] for some [n].  Here [t] doesn't take a step, and we
--       have [t' = t].  We can derive the left-hand side by reflexivity
--       and the right-hand side by observing (a) that values are normal
--       forms (by [nf_same_as_value]) and (b) that [t] is a value (by
--       [v_C]).
-- - 어떤 [n]에 대해 [t = C n]인 경우다. [t]는 한 스텝도 진행하지 않으며 [t' = t]로 잡는다. 왼쪽
-- 조건은 반사성으로 보인다. 오른쪽은 [v_C]에 의해 [t]가 값이고 [nf_same_as_value]에 의해 값이
-- 정규형이라는 사실로 보인다.
-- 
--     - [t = P t1 t2] for some [t1] and [t2].  By the IH, [t1] and [t2]
--       reduce to normal forms [t1'] and [t2'].  Recall that normal
--       forms are values (by [nf_same_as_value]); we therefore know that
--       [t1' = C n1] and [t2' = C n2], for some [n1] and [n2].  We can
--       combine the [-->*] derivations for [t1] and [t2] using
--       [multi_congr_1] and [multi_congr_2] to prove that [P t1 t2]
--       reduces in many steps to [t' = C (n1 + n2)].
-- - 어떤 [t1], [t2]에 대해 [t = P t1 t2]인 경우다. 귀납 가설에 의해 [t1], [t2]는 각각 정규형 [t1'],
-- [t2']로 축약된다. [nf_same_as_value]에 의해 정규형은 값이므로 어떤 [n1], [n2]에 대해
-- [t1' = C n1], [t2' = C n2]다. [multi_congr_1]과 [multi_congr_2]로 [t1], [t2]의 [-->*] 유도를
-- 조합하면 [P t1 t2]가 여러 단계에 걸쳐 [t' = C (n1 + n2)]로 축약됨을 보일 수 있다.
-- 
--       Finally, [C (n1 + n2)] is a value, which is in turn a normal
--       form by [nf_same_as_value]. [] *)
-- 마지막으로 [C (n1 + n2)]는 값이므로 [nf_same_as_value]에 의해 정규형이다. []
-- 
-- Theorem step_normalizing :
--   normalizing step.
-- Proof.
--   unfold normalizing.
--   induction t.
--   - (* C case *)
-- C의 경우
--     exists (C n).
--     split.
--     + (* l *) apply multi_refl.
--     + (* r *)
--       (* We can use [rewrite] with "iff" statements, not
--            just equalities: *)
-- [rewrite]는 등식뿐 아니라 ‘필요충분조건(iff)’ 명제에도 쓸 수 있다.
--       apply nf_same_as_value. apply v_C.
-- 
--   - (* P case *)
-- P의 경우
--     destruct IHt1 as [t1' [Hsteps1 Hnormal1] ].
--     destruct IHt2 as [t2' [Hsteps2 Hnormal2] ].
--     apply nf_same_as_value in Hnormal1.
--     apply nf_same_as_value in Hnormal2.
--     destruct Hnormal1 as [n1].
--     destruct Hnormal2 as [n2].
--     exists (C (n1 + n2)).
--     split.
--     + (* l *)
--       apply multi_trans with (P (C n1) t2).
--       * apply multistep_congr_1. apply Hsteps1.
--       * apply multi_trans with (P (C n1) (C n2)).
--         { apply multistep_congr_2.
--           - apply v_C.
--           - apply Hsteps2. }
--         apply multi_R. apply ST_PCC.
--     + (* r *)
--       apply nf_same_as_value. apply v_C.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Equivalence of Big-Step and Small-Step *)
-- ** 큰 단계 의미론과 작은 단계 의미론의 동치
-- 
-- (** Having defined the operational semantics of our tiny programming
--     language in two different ways (big-step and small-step), it makes
--     sense to ask whether these definitions actually define the same
--     thing! *)
-- 이 작은 프로그래밍 언어의 실행 의미론을 큰걸음과 작은걸음 두 방식으로 정의했다. 두 정의가 실제로
-- 같은 동작을 나타낼까?
-- 
-- (** They do, though it takes a little work to show it.  The
--     details are left as an exercise.
-- 두 의미론은 실제로 일치하지만 이를 보이려면 조금 수고해야 한다. 자세한 증명은 연습문제로 남긴다.
-- 
--     We consider the two implications separately. *)
-- 두 방향의 함의를 따로 살펴보자.
-- 
-- (** **** Exercise: 3 stars, standard (eval__multistep) *)
-- **** 연습문제: 별 3개, 표준 (eval__multistep)
-- Theorem eval__multistep : forall t n,
--   t ==> n -> t -->* C n.
-- 
-- (** The key ideas in the proof can be seen in the following picture:
-- 다음 그림에서 증명의 핵심을 볼 수 있다.
-- 
--        P t1 t2 -->            (by ST_P1)
--        P t1' t2 -->           (by ST_P1)
--        P t1'' t2 -->          (by ST_P1)
--        ...
--        P (C n1) t2 -->        (by ST_P2)
--        P (C n1) t2' -->       (by ST_P2)
--        P (C n1) t2'' -->      (by ST_P2)
--        ...
--        P (C n1) (C n2) -->    (by ST_PCC)
--        C (n1 + n2)
-- 
--     That is, the multi-step reduction of a term of the form [P t1 t2]
--     proceeds in three phases:
-- 즉, [P t1 t2] 형태인 항의 다단계 축약은 세 과정으로 진행된다.
--        - First, we use [ST_P1] some number of times to reduce [t1]
--          to a normal form, which must (by [nf_same_as_value]) be a
--          term of the form [C n1] for some [n1].
-- - 먼저 [ST_P1]을 필요한 만큼 적용해 [t1]을 정규형으로 축약한다. [nf_same_as_value]에 의해 그
-- 정규형은 어떤 [n1]에 대해 [C n1] 꼴이어야 한다.
--        - Next, we use [ST_P2] some number of times to reduce [t2]
--          to a normal form, which must again be a term of the form [C
--          n2] for some [n2].
-- - 다음으로 [ST_P2]를 필요한 만큼 적용해 [t2]를 정규형으로 축약한다. 이 정규형도 어떤 [n2]에 대해
-- [C n2] 꼴이어야 한다.
--        - Finally, we use [ST_PCC] one time to reduce [P (C
--          n1) (C n2)] to [C (n1 + n2)]. *)
-- - 마지막으로 [ST_PCC]를 한 번 적용해 [P (C n1) (C n2)]를 [C (n1 + n2)]로 축약한다.
-- 
-- (** To formalize this intuition, you'll need to use the congruence
--     lemmas from above (you might want to review them now, so that
--     you'll be able to recognize when they are useful), plus some basic
--     properties of [-->*] (that it is reflexive, transitive, and
--     includes [-->]). *)
-- 이 과정을 형식화하려면 앞서 본 합동 보조정리와 [-->*]의 기본 성질, 즉 반사성, 추이성, [-->]를
-- 포함한다는 사실을 써야 한다. 어느 때 보조정리를 써야 할지 알아볼 수 있도록 미리 다시 읽어 두어도
-- 좋다.
-- 
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced, optional (eval__multistep_inf)
-- **** 연습문제: 별 3개, 심화, 선택 (eval__multistep_inf)
-- 
--     Write a detailed informal version of the proof of [eval__multistep].
-- [eval__multistep]의 증명을 비형식적으로 자세히 작성해 보자.
-- 
-- (* FILL IN HERE *)
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_eval__multistep_inf : option (nat*string) := None.
-- (** [] *)
-- 
-- (** For the other direction, we need one lemma, which establishes a
--     relation between single-step reduction and big-step evaluation. *)
-- 반대 방향에는 한 단계 축약과 큰 단계 평가의 관계를 나타내는 보조정리 하나가 필요하다.
-- 
-- (** **** Exercise: 3 stars, standard (step__eval) *)
-- **** 연습문제: 별 3개, 표준 (step__eval)
-- Lemma step__eval : forall t t' n,
--      t --> t' ->
--      t' ==> n ->
--      t  ==> n.
-- Proof.
--   intros t t' n Hs. generalize dependent n.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The fact that small-step reduction implies big-step evaluation is now
--     straightforward to prove.
-- 이제 작은 단계 축약이 큰 단계 평가를 함의한다는 사실은 쉽게 증명할 수 있다.
-- 
--     The proof proceeds by induction on the multi-step reduction
--     sequence that is buried in the hypothesis [normal_form_of t t']. *)
-- 가정 [normal_form_of t t'] 안에 있는 다단계 축약열에 귀납법을 적용한다.
-- 
-- (** Make sure you understand the statement before you start to
--     work on the proof.  *)
-- 증명을 시작하기 전에 명제가 무엇을 말하는지 이해했는지 확인하자.
-- 
-- (** **** Exercise: 3 stars, standard (multistep__eval) *)
-- **** 연습문제: 별 3개, 표준 (multistep__eval)
-- Theorem multistep__eval : forall t t',
--   normal_form_of step t t' -> exists n, t' = C n /\ t ==> n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Additional Exercises *)
-- ** 추가 연습문제
-- 
-- (** **** Exercise: 3 stars, standard, optional (interp_tm)
-- **** 연습문제: 별 3개, 표준, 선택 (interp_tm)
-- 
--     Remember that we also defined big-step evaluation of terms as a
--     function [evalF].  Prove that it is equivalent to the existing
--     semantics.  (Hint: we just proved that [eval] and [multistep] are
--     equivalent, so logically it doesn't matter which you choose.
--     One will be easier than the other, though!) *)
-- 항의 큰 단계 평가를 함수 [evalF]로도 정의했다. 이 함수와 기존 의미론이 동치임을 증명해 보자.
-- 힌트: 방금 [eval]과 [multistep]가 동치임을 증명했으므로 논리적으로는 어느 쪽을 택해도 된다. 다만
-- 한쪽이 더 쉽다.
-- 
-- Theorem evalF_eval : forall t n,
--   evalF t = n <-> t ==> n.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We've considered arithmetic and conditional expressions
--     separately.  This exercise explores how the two interact. *)
-- 지금까지 산술식과 조건식을 따로 다뤘다. 다음 연습문제에서는 둘이 어떻게 상호작용하는지 살펴본다.
-- Module Combined.
-- 
-- Inductive tm : Type :=
--   | C : nat -> tm
--   | P : tm -> tm -> tm
--   | tru : tm
--   | fls : tm
--   | test : tm -> tm -> tm -> tm.
-- 
-- Inductive value : tm -> Prop :=
--   | v_C : forall n, value (C n)
--   | v_tru : value tru
--   | v_fls : value fls.
-- 
-- Reserved Notation " t '-->' t' " (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_PCC : forall n1 n2,
--       P (C n1) (C n2) --> C (n1 + n2)
--   | ST_P1 : forall t1 t1' t2,
--       t1 --> t1' ->
--       P t1 t2 --> P t1' t2
--   | ST_P2 : forall v1 t2 t2',
--       value v1 ->
--       t2 --> t2' ->
--       P v1 t2 --> P v1 t2'
--   | ST_IfTrue : forall t1 t2,
--       test tru t1 t2 --> t1
--   | ST_IfFalse : forall t1 t2,
--       test fls t1 t2 --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       test t1 t2 t3 --> test t1' t2 t3
-- 
--   where " t '-->' t' " := (step t t').
-- 
-- (** Earlier, we separately proved for both plus- and if-expressions...
-- 앞에서 덧셈식과 조건식에 대해 각각 다음 두 성질을 증명했다.
-- 
--     - that the step relation was deterministic, and
-- - 스텝 관계가 결정적이다.
-- 
--     - a strong progress lemma, stating that every term is either a
--       value or can take a step.
-- - 모든 항은 값이거나 한 스텝 진행할 수 있다는 강한 진행성 보조정리가 성립한다.
-- 
--     Formally prove or disprove these two properties for the combined
--     language. *)
-- 두 문법을 합친 언어에서도 이 두 성질이 성립하는지 각각 형식적으로 증명하거나 반증해 보자.
-- 
-- (** **** Exercise: 3 stars, standard (combined_step_deterministic) *)
-- **** 연습문제: 별 3개, 표준 (combined_step_deterministic)
-- Theorem combined_step_deterministic: (deterministic step) \/ ~ (deterministic step).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (combined_strong_progress) *)
-- **** 연습문제: 별 3개, 표준 (combined_strong_progress)
-- Theorem combined_strong_progress :
--   (forall t, value t \/ (exists t', t --> t'))
--   \/ ~ (forall t, value t \/ (exists t', t --> t')).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End Combined.

namespace PLF.Smallstep.Combined

inductive Term where
  | const (n : Nat)
  | plus (a b : Term)
  | tru | fls
  | test (c yes no : Term)

inductive Value : Term → Prop where
  | const : Value (.const n)
  | tru : Value .tru
  | fls : Value .fls

inductive Step : Term → Term → Prop where
  | add : Step (.plus (.const m) (.const n)) (.const (m + n))
  | plus₁ : Step a b → Step (.plus a t) (.plus b t)
  | plus₂ : Value v → Step a b → Step (.plus v a) (.plus v b)
  | ifTrue : Step (.test .tru t e) t
  | ifFalse : Step (.test .fls t e) e
  | ifStep : Step a b → Step (.test a t e) (.test b t e)

theorem combined_step_deterministic : Deterministic Step ∨ ¬ Deterministic Step := by sorry

theorem combined_strong_progress :
    (∀ t, Value t ∨ ∃ u, Step t u) ∨ ¬ (∀ t, Value t ∨ ∃ u, Step t u) := by sorry

end PLF.Smallstep.Combined

-- 
-- (* ################################################################# *)
-- (** * Small-Step Imp *)
-- * Imp의 작은 단계 의미론
-- 
-- (** Now for a more serious example: a small-step version of the Imp
--     operational semantics. *)
-- 조금 더 본격적인 예로 Imp의 연산 의미론을 작은 단계로 정의해 보자.
-- 
-- (** The small-step reduction relations for arithmetic and
--     boolean expressions are straightforward extensions of the tiny
--     language we've been working up to now.  To make them easier to
--     read, we introduce the symbolic notations [-->a] and [-->b] for
--     the arithmetic and boolean step relations. *)
-- 산술식과 불리언 식의 작은 단계 축약 관계는 지금까지 다룬 작은 언어를 그대로 확장하면 된다. 읽기
-- 쉽도록 산술식의 스텝 관계는 [-->a], 불리언 식의 스텝 관계는 [-->b]로 표기한다.
-- 
-- Inductive aval : aexp -> Prop :=
--   | av_num : forall n, aval (ANum n).
-- 
-- (** We are not actually going to bother to define boolean
--     values, since they aren't needed in the definition of [-->b]
--     below (why?), though they might be if our language were a bit
--     more complicated (why?). *)
-- 아래의 [-->b] 정의에는 불리언 값에 대한 별도 정의가 필요하지 않아 생략한다. 왜 필요 없을까?
-- 언어가 조금 더 복잡했다면 필요할 수도 있다. 어떤 경우일까?
-- 
-- 
-- Reserved Notation " a '/' st '-->a' a' "
--                   (at level 40, st at next level, left associativity).
-- Inductive astep (st : state) : aexp -> aexp -> Prop :=
--   | AS_Id : forall (i : string),
--       i / st -->a ANum (st i)
--   | AS_P1 : forall a1 a1' a2,
--       a1 / st -->a a1' ->
--       <{ a1 + a2 }> / st -->a <{ a1' + a2 }>
--   | AS_P2 : forall v1 a2 a2',
--       aval v1 ->
--       a2 / st -->a a2' ->
--       <{ v1 + a2 }>  / st -->a <{ v1 + a2' }>
--   | AS_P : forall (v1 v2 : nat),
--       <{ v1 + v2 }> / st -->a ANum (v1 + v2)
--   | AS_Minus1 : forall a1 a1' a2,
--       a1 / st -->a a1' ->
--       <{ a1 - a2 }> / st -->a <{ a1' - a2 }>
--   | AS_Minus2 : forall v1 a2 a2',
--       aval v1 ->
--       a2 / st -->a a2' ->
--       <{ v1 - a2 }>  / st -->a <{ v1 - a2' }>
--   | AS_Minus : forall (v1 v2 : nat),
--       <{ v1 - v2 }> / st -->a ANum (v1 - v2)
--   | AS_Mult1 : forall a1 a1' a2,
--       a1 / st -->a a1' ->
--       <{ a1 * a2 }> / st -->a <{ a1' * a2 }>
--   | AS_Mult2 : forall v1 a2 a2',
--       aval v1 ->
--       a2 / st -->a a2' ->
--       <{ v1 * a2 }>  / st -->a <{ v1 * a2' }>
--   | AS_Mult : forall (v1 v2 : nat),
--       <{ v1 * v2 }> / st -->a ANum (v1 * v2)
-- 
--     where " a '/' st '-->a' a' " := (astep st a a').
-- 
-- Reserved Notation " b '/' st '-->b' b' "
--                   (at level 40, st at next level, left associativity).
-- Inductive bstep (st : state) : bexp -> bexp -> Prop :=
-- | BS_Eq1 : forall a1 a1' a2,
--     a1 / st -->a a1' ->
--     <{ a1 = a2 }> / st -->b <{ a1' = a2 }>
-- | BS_Eq2 : forall v1 a2 a2',
--     aval v1 ->
--     a2 / st -->a a2' ->
--     <{ v1 = a2 }> / st -->b <{ v1 = a2' }>
-- | BS_Eq : forall (v1 v2 : nat),
--     <{ v1 = v2 }> / st -->b
--     (if (v1 =? v2) then BTrue else BFalse)
-- | BS_LtEq1 : forall a1 a1' a2,
--     a1 / st -->a a1' ->
--     <{ a1 <= a2 }> / st -->b <{ a1' <= a2 }>
-- | BS_LtEq2 : forall v1 a2 a2',
--     aval v1 ->
--     a2 / st -->a a2' ->
--     <{ v1 <= a2 }> / st -->b <{ v1 <= a2' }>
-- | BS_LtEq : forall (v1 v2 : nat),
--     <{ v1 <= v2 }> / st -->b
--     (if (v1 <=? v2) then BTrue else BFalse)
-- | BS_NotStep : forall b1 b1',
--     b1 / st -->b b1' ->
--     <{ ~ b1 }> / st -->b <{ ~ b1' }>
-- | BS_NotTrue  : <{ ~ true }> / st  -->b <{ false }>
-- | BS_NotFalse : <{ ~ false }> / st -->b <{ true }>
-- | BS_AndStep : forall b1 b1' b2,
--     b1 / st -->b b1' ->
--     <{ b1 && b2 }> / st -->b <{ b1' && b2 }>
-- | BS_AndTrueStep : forall b2 b2',
--     b2 / st -->b b2' ->
--     <{ true && b2 }> / st -->b <{ true && b2' }>
-- | BS_AndFalse : forall b2,
--     <{ false && b2 }> / st -->b <{ false }>
-- | BS_AndTrueTrue  : <{ true && true  }> / st -->b <{ true }>
-- | BS_AndTrueFalse : <{ true && false }> / st -->b <{ false }>
-- 
-- where " b '/' st '-->b' b' " := (bstep st b b').
-- 
-- (** The semantics of commands is the interesting part.  We need two
--     small tricks to make it work:
-- 눈여겨볼 부분은 명령문의 의미론이다. 이를 정의하는 데 작은 요령 두 가지를 쓴다.
-- 
--        - We use [skip] as a "command value" -- i.e., a command that
--          has reached a normal form.
-- - [skip]을 ‘명령문의 값’, 즉 정규형에 도달한 명령문으로 사용한다.
-- 
--             - An assignment command reduces to [skip] (and an updated
--               state).
-- - 대입 명령은 상태를 갱신하고 [skip]으로 축약한다.
-- 
--             - The sequencing command waits until its left-hand
--               subcommand has reduced to [skip], then throws it away so
--               that reduction can continue with the right-hand
--               subcommand.
-- - 순차 실행 명령은 왼쪽 명령이 [skip]으로 축약될 때까지 기다렸다가 이를 버리고 오른쪽 명령을
-- 계속 축약한다.
-- 
--        - We reduce a [while] command a single step by transforming it
--          into a conditional followed by the same [while]. *)
-- - [while] 명령을 한 스텝 축약할 때는 조건문 안에서 본문 뒤에 같은 [while]이 이어지도록 바꾼다.
-- 
-- (** (There are other ways of achieving the effect of the latter
--     trick, but they all share the feature that the original [while]
--     command is stashed away somewhere while a single copy of the loop body is
--     being reduced.) *)
-- 마지막 기법과 같은 효과를 내는 방법은 여럿이다. 어느 방법이든 루프 본문 한 벌을 축약하는 동안
-- 원래 [while] 명령을 어딘가에 보관한다는 점은 같다.
-- 
-- Reserved Notation " t '/' st '-->' t' '/' st' "
--                   (at level 40, st at next level, t' at next level, left associativity).
-- Inductive cstep : (com * state) -> (com * state) -> Prop :=
--   | CS_AsgnStep : forall st i a1 a1',
--       a1 / st -->a a1' ->
--       <{ i := a1 }> / st --> <{ i := a1' }> / st
--   | CS_Asgn : forall st i (n : nat),
--       <{ i := n }> / st --> <{ skip }> / (i !-> n ; st)
--   | CS_SeqStep : forall st c1 c1' st' c2,
--       c1 / st --> c1' / st' ->
--       <{ c1 ; c2 }> / st --> <{ c1' ; c2 }> / st'
--   | CS_SeqFinish : forall st c2,
--       <{ skip ; c2 }> / st --> c2 / st
--   | CS_IfStep : forall st b1 b1' c1 c2,
--       b1 / st -->b b1' ->
--       <{ if b1 then c1 else c2 end }> / st
--       -->
--       <{ if b1' then c1 else c2 end }> / st
--   | CS_IfTrue : forall st c1 c2,
--       <{ if true then c1 else c2 end }> / st --> c1 / st
--   | CS_IfFalse : forall st c1 c2,
--       <{ if false then c1 else c2 end }> / st --> c2 / st
--   | CS_While : forall st b1 c1,
--       <{ while b1 do c1 end }> / st
--       -->
--       <{ if b1 then c1; while b1 do c1 end else skip end }> / st
-- 
--   where " t '/' st '-->' t' '/' st' " := (cstep (t,st) (t',st')).
-- 
-- (* ################################################################# *)
-- (** * Concurrent Imp *)
-- * 동시 실행을 지원하는 Imp
-- 
-- (** Finally, to show the power of this definitional style, let's
--     enrich Imp with a new form of command that runs two subcommands in
--     parallel and terminates when both have terminated.  To reflect the
--     unpredictability of scheduling, the actions of the subcommands may
--     be interleaved in any order, but they share the same memory and
--     can communicate by reading and writing the same variables. *)
-- 마지막으로 이 정의 방식의 표현력을 보기 위해 두 하위 명령을 병렬로 실행하고 둘 다 종료하면
-- 끝나는 명령을 Imp에 추가하자. 스케줄링 순서를 예측할 수 없으므로 두 명령의 동작은 어떤 순서로든
-- 섞일 수 있다. 두 명령은 메모리를 공유하므로 같은 변수를 읽고 쓰면서 통신할 수 있다.
-- 
-- (** For example:
-- 예를 들면 다음과 같다.
--      - This program sets [X] to [0] in one thread and [1] in another,
--        leaving it set to either [0] or [1] at the end:
-- - 이 프로그램은 한 스레드에서 [X]에 [0]을, 다른 스레드에서 [1]을 대입한다. 끝났을 때 [X]는 [0]
-- 또는 [1]이다.
-- 
--           X := 0 || X := 1
-- 
--      - This one leaves [X] set to one of [0], [1], [2], or [3] at the
--        end:
-- - 다음 프로그램이 끝나면 [X]에는 [0], [1], [2], [3] 중 하나가 남는다.
-- 
--           X := 0; (X := X+2 || X := X+1 || X := 0)
-- *)
-- 
-- Module CImp.

namespace PLF.Smallstep.Imp
open LF.Imp

inductive AValue : AExp → Prop where
  | num : AValue (.num n)

inductive AStep (st : State) : AExp → AExp → Prop where
  | id : AStep st (.id i) (.num (st i))
  | plus₁ : AStep st a b → AStep st (.plus a t) (.plus b t)
  | plus₂ : AValue v → AStep st a b → AStep st (.plus v a) (.plus v b)
  | plus : AStep st (.plus (.num m) (.num n)) (.num (m + n))
  | minus₁ : AStep st a b → AStep st (.minus a t) (.minus b t)
  | minus₂ : AValue v → AStep st a b → AStep st (.minus v a) (.minus v b)
  | minus : AStep st (.minus (.num m) (.num n)) (.num (m - n))
  | mult₁ : AStep st a b → AStep st (.mult a t) (.mult b t)
  | mult₂ : AValue v → AStep st a b → AStep st (.mult v a) (.mult v b)
  | mult : AStep st (.mult (.num m) (.num n)) (.num (m * n))

inductive BStep (st : State) : BExp → BExp → Prop where
  | eq₁ : AStep st a b → BStep st (.eq a t) (.eq b t)
  | eq₂ : AValue v → AStep st a b → BStep st (.eq v a) (.eq v b)
  | eq : BStep st (.eq (.num m) (.num n)) (if m = n then .tru else .fls)
  | le₁ : AStep st a b → BStep st (.le a t) (.le b t)
  | le₂ : AValue v → AStep st a b → BStep st (.le v a) (.le v b)
  | le : BStep st (.le (.num m) (.num n)) (if m ≤ n then .tru else .fls)

  | notStep : BStep st a b → BStep st (.not a) (.not b)
  | notTrue : BStep st (.not .tru) .fls
  | notFalse : BStep st (.not .fls) .tru
  | andStep : BStep st a b → BStep st (.and a t) (.and b t)
  | andTrueStep : BStep st a b → BStep st (.and .tru a) (.and .tru b)
  | andFalse : BStep st (.and .fls t) .fls
  | andTrueTrue : BStep st (.and .tru .tru) .tru
  | andTrueFalse : BStep st (.and .tru .fls) .fls

inductive CStep : Com × State → Com × State → Prop where

  | assignStep : AStep st a b → CStep (.assign x a, st) (.assign x b, st)
  | assign : CStep (.assign x (.num n), st) (.skip, update st x n)
  | seqStep : CStep (c, st) (c', st') → CStep (.seq c d, st) (.seq c' d, st')
  | seqFinish : CStep (.seq .skip c, st) (c, st)
  | ifStep : BStep st a b → CStep (.ite a c d, st) (.ite b c d, st)
  | ifTrue : CStep (.ite .tru c d, st) (c, st)
  | ifFalse : CStep (.ite .fls c d, st) (d, st)
  | loop : CStep (.whileDo b c, st) (.ite b (.seq c (.whileDo b c)) .skip, st)

end PLF.Smallstep.Imp

-- 
-- Inductive com : Type :=
--   | CSkip : com
--   | CAsgn : string -> aexp -> com
--   | CSeq : com -> com -> com
--   | CIf : bexp -> com -> com -> com
--   | CWhile : bexp -> com -> com
--   | CPar : com -> com -> com.         (* <--- NEW: c1||c2 *)
-- 
-- Notation "x '||' y" := (CPar x y)
--   (in custom com at level 100, right associativity,
--     format "'[v'   x '/' '||' '/ '  y ']'").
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
-- Inductive cstep : (com * state)  -> (com * state) -> Prop :=
--     (* Old part: *)
-- 기존 부분
--   | CS_AsgnStep : forall st i a1 a1',
--       a1 / st -->a a1' ->
--       <{ i := a1 }> / st --> <{ i := a1' }> / st
--   | CS_Asgn : forall st i (n : nat),
--       <{ i := n }> / st --> <{ skip }> / (i !-> n ; st)
--   | CS_SeqStep : forall st c1 c1' st' c2,
--       c1 / st --> c1' / st' ->
--       <{ c1 ; c2 }> / st --> <{ c1' ; c2 }> / st'
--   | CS_SeqFinish : forall st c2,
--       <{ skip ; c2 }> / st --> c2 / st
--   | CS_IfStep : forall st b1 b1' c1 c2,
--       b1 / st -->b b1' ->
--       <{ if b1 then c1 else c2 end }> / st
--       -->
--       <{ if b1' then c1 else c2 end }> / st
--   | CS_IfTrue : forall st c1 c2,
--       <{ if true then c1 else c2 end }> / st --> c1 / st
--   | CS_IfFalse : forall st c1 c2,
--       <{ if false then c1 else c2 end }> / st --> c2 / st
--   | CS_While : forall st b1 c1,
--       <{ while b1 do c1 end }> / st
--       -->
--       <{ if b1 then c1; while b1 do c1 end else skip end }> / st
--     (* New part: *)
-- 추가한 부분
--   | CS_Par1 : forall st c1 c1' c2 st',
--       c1 / st --> c1' / st' ->
--       <{ c1 || c2 }> / st --> <{ c1' || c2 }> / st'
--   | CS_Par2 : forall st c1 c2 c2' st',
--       c2 / st --> c2' / st' ->
--       <{ c1 || c2 }> / st --> <{ c1 || c2' }> / st'
--   | CS_ParDone : forall st,
--       <{ skip || skip }> / st --> <{ skip }> / st
-- 
--   where " t '/' st '-->' t' '/' st' " := (cstep (t,st) (t',st')).
-- 
-- Notation " t '/' st '-->*' t' '/' st' " :=
--    (multi cstep  (t,st) (t',st'))
--    (at level 40, st at next level, t' at next level, left associativity).
-- 
-- (** Among the many interesting properties of this language is the fact
--     that the following program can terminate with the variable [X] set
--     to any value. *)
-- 이 언어에는 흥미로운 성질이 많다. 예를 들어 다음 프로그램은 종료될 때 변수 [X]에 임의의 값을
-- 남길 수 있다.
-- 
-- Definition par_loop : com :=
--   <{
--       Y := 1
--     ||
--       while (Y = 0) do X := X + 1 end
--    }>.
-- 
-- (** In particular, it can terminate with [X] set to [0]: *)
-- 특히 [X]에 [0]을 남기고 종료할 수 있다.
-- 
-- Example par_loop_example_0:
--   exists st',
--        par_loop / empty_st  -->* <{skip}> / st'
--     /\ st' X = 0.
-- Proof.
--   unfold par_loop.
--   eexists. split.
--   - eapply multi_step.
--     + apply CS_Par1.  apply CS_Asgn.
--     + eapply multi_step.
--       * apply CS_Par2. apply CS_While.
--       * eapply multi_step.
--         -- apply CS_Par2. apply CS_IfStep.
--            apply BS_Eq1. apply AS_Id.
--         -- eapply multi_step.
--            ++ apply CS_Par2. apply CS_IfStep.
--               apply BS_Eq.
--            ++ simpl. eapply multi_step.
--               ** apply CS_Par2. apply CS_IfFalse.
--               ** eapply multi_step.
--                --- apply CS_ParDone.
--                --- eapply multi_refl.
--   - reflexivity.
-- Qed.
-- 
-- (** It can also terminate with [X] set to [2]: *)
-- [X]에 [2]를 남기고 종료할 수도 있다.
-- 
-- (** The following proofs are particularly "deep" -- they require
--     following the small step semantics in a particular strategy to
--     exhibit the desired behavior. For that reason, they are a bit
--     awkward to write with "forced bullets". Nevertheless, we keep them
--     because they emphasize that the witness for an evaluation by
--     small-step semantics has a size that is proportional to the number
--     of steps taken.  It would be an interesting exercise to write Rocq
--     tactics that can help automate the construction of such proofs,
--     but such a tactic would need to "search" among the many
--     possibilities. *)
-- 다음 증명들은 유도의 깊이가 특히 깊다. 원하는 동작을 보이려면 특정 전략을 따라 작은 단계
-- 의미론을 한 단계씩 적용해야 한다. 그래서 각 하위 목표에 불릿을 강제하는 방식으로 쓰기는 다소
-- 불편하다. 그래도 이 증명들을 남겨 둔 까닭은 작은 단계 의미론에서 평가의 증거 크기가 실제 스텝
-- 수에 비례한다는 사실을 잘 보여 주기 때문이다. 이를 자동화하는 Rocq 전술을 만들어 보는 것도
-- 흥미로운 연습이지만, 그 전술은 많은 가능성 중에서 적절한 경로를 탐색할 수 있어야 한다.
-- 
-- Example par_loop_example_2:
--   exists st',
--        par_loop / empty_st -->* <{skip}> / st'
--     /\ st' X = 2.
-- Proof.
--   unfold par_loop.
--   eexists. split.
--   - eapply multi_step.
--     + apply CS_Par2. apply CS_While.
--     + eapply multi_step.
--       * apply CS_Par2. apply CS_IfStep.
--         apply BS_Eq1. apply AS_Id.
--       * eapply multi_step.
--         -- apply CS_Par2. apply CS_IfStep.
--            apply BS_Eq.
--         -- simpl. eapply multi_step.
--            ++ apply CS_Par2. apply CS_IfTrue.
--            ++ eapply multi_step.
--               ** apply CS_Par2. apply CS_SeqStep.
--                  apply CS_AsgnStep. apply AS_P1. apply AS_Id.
--               ** eapply multi_step.
--                  --- apply CS_Par2. apply CS_SeqStep.
--                      apply CS_AsgnStep. apply AS_P.
--                  --- eapply multi_step.
--                      +++ apply CS_Par2. apply CS_SeqStep.
--                          apply CS_Asgn.
--                      +++ eapply multi_step.
--                          *** apply CS_Par2. apply CS_SeqFinish.
--                          *** eapply multi_step.
--                              ---- apply CS_Par2. apply CS_While.
--                              ---- eapply multi_step.
--                                   ++++ apply CS_Par2. apply CS_IfStep.
--                                        apply BS_Eq1. apply AS_Id.
--                                   ++++ eapply multi_step.
--                                        **** apply CS_Par2. apply CS_IfStep.
--                                             apply BS_Eq.
--                                        **** simpl.
--                                             eapply multi_step.
--                                             ----- apply CS_Par2. apply CS_IfTrue.
--                                             ----- eapply multi_step.
--                                             +++++ apply CS_Par2. apply CS_SeqStep.
--                                             apply CS_AsgnStep. apply AS_P1. apply AS_Id.
--                                             +++++ eapply multi_step.
--                                             ***** apply CS_Par2. apply CS_SeqStep.
--                                             apply CS_AsgnStep. apply AS_P.
--                                             ***** eapply multi_step.
--                                             ------ apply CS_Par2. apply CS_SeqStep.
--                                             apply CS_Asgn.
--                                             ------ eapply multi_step.
--                                             ++++++ apply CS_Par1. apply CS_Asgn.
--                                             ++++++ eapply multi_step.
--                                             ****** apply CS_Par2. apply CS_SeqFinish.
--                                             ****** eapply multi_step.
--                                             ------- apply CS_Par2. apply CS_While.
--                                             ------- eapply multi_step.
--                                             +++++++ apply CS_Par2. apply CS_IfStep.
--                                             apply BS_Eq1. apply AS_Id.
--                                             +++++++ eapply multi_step.
--                                             ******* apply CS_Par2. apply CS_IfStep.
--                                             apply BS_Eq.
--                                             ******* simpl. eapply multi_step.
--                                             -------- apply CS_Par2. apply CS_IfFalse.
--                                             -------- eapply multi_step.
--                                             ++++++++ apply CS_ParDone.
--                                             ++++++++ eapply multi_refl.
--   - reflexivity. Qed.
-- 
-- (** More generally... *)
-- 더 일반적으로 보자.
-- 
-- (** **** Exercise: 3 stars, standard, optional (par_body_n__Sn) *)
-- **** 연습문제: 별 3개, 표준, 선택 (par_body_n__Sn)
-- Lemma par_body_n__Sn : forall n st,
--   st X = n /\ st Y = 0 ->
--   par_loop / st -->* par_loop / (X !-> S n ; st).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (par_body_n) *)
-- **** 연습문제: 별 3개, 표준, 선택 (par_body_n)
-- Lemma par_body_n : forall n st,
--   st X = 0 /\ st Y = 0 ->
--   exists st',
--     par_loop / st -->*  par_loop / st' /\ st' X = n /\ st' Y = 0.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** ... the above loop can exit with [X] having any value
--     whatsoever. *)
-- 위 루프는 [X]에 어떤 값이든 남기고 종료할 수 있다.
-- 
-- Theorem par_loop_any_X:
--   forall n, exists st',
--     par_loop / empty_st -->*  <{skip}> / st'
--     /\ st' X = n.
-- Proof.
--   intros n.
--   destruct (par_body_n n empty_st).
--   - split; reflexivity.
--   - rename x into st.
--   inversion H as [H' [HX HY] ]; clear H.
--   exists (Y !-> 1 ; st). split.
--     + eapply multi_trans with (par_loop,st).
--       * apply H'.
--       * eapply multi_step.
--         -- apply CS_Par1. apply CS_Asgn.
--         -- eapply multi_step.
--            ++ apply CS_Par2. apply CS_While.
--            ++ eapply multi_step.
--               ** apply CS_Par2. apply CS_IfStep.
--                  apply BS_Eq1. apply AS_Id.
--               ** rewrite t_update_eq.
--                  eapply multi_step.
--                  --- apply CS_Par2. apply CS_IfStep.
--                      apply BS_Eq.
--                  --- simpl. eapply multi_step.
--                      +++ apply CS_Par2. apply CS_IfFalse.
--                      +++ eapply multi_step.
--                          *** apply CS_ParDone.
--                          *** apply multi_refl.
--     + rewrite t_update_neq.
--       * assumption.
--       * intro X; inversion X.
-- Qed.
-- 
-- End CImp.

namespace PLF.Smallstep.Imp.CImp

open LF.Imp

inductive Command where
  | skip
  | assign (x : String) (a : AExp)
  | seq (first second : Command)
  | ite (c : BExp) (yes no : Command)
  | whileDo (c : BExp) (body : Command)
  | par (left right : Command)

inductive CStep : Command × State → Command × State → Prop where

  | assignStep : AStep st a b → CStep (.assign x a, st) (.assign x b, st)
  | assign : CStep (.assign x (.num n), st) (.skip, update st x n)
  | seqStep : CStep (c, st) (c', st') → CStep (.seq c d, st) (.seq c' d, st')
  | seqFinish : CStep (.seq .skip c, st) (c, st)
  | ifStep : BStep st a b → CStep (.ite a c d, st) (.ite b c d, st)
  | ifTrue : CStep (.ite .tru c d, st) (c, st)
  | ifFalse : CStep (.ite .fls c d, st) (d, st)
  | loop : CStep (.whileDo b c, st) (.ite b (.seq c (.whileDo b c)) .skip, st)

  | par₁ : CStep (c, st) (c', st') → CStep (.par c d, st) (.par c' d, st')
  | par₂ : CStep (d, st) (d', st') → CStep (.par c d, st) (.par c d', st')
  | parDone : CStep (.par .skip .skip, st) (.skip, st)

def par_loop : Command :=
  .par (.assign Y (.num 1)) (.whileDo (.eq (.id Y) (.num 0)) (.assign X (.plus (.id X) (.num 1))))

theorem par_body_n__Sn (h : st X = n ∧ st Y = 0) :
    Multi CStep (par_loop, st) (par_loop, update st X (n+1)) := by sorry

theorem par_body_n (n : Nat) (h : st X = 0 ∧ st Y = 0) :
    ∃ st', Multi CStep (par_loop, st) (par_loop, st') ∧ st' X = n ∧ st' Y = 0 := by sorry

private theorem stop (st : State) :
    Multi CStep (par_loop, st) (.skip, update st Y 1) := by
  apply Multi.step _ _ _ (CStep.par₁ CStep.assign)
  apply Multi.step _ _ _ (CStep.par₂ CStep.loop)
  apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep (BStep.eq₁ AStep.id)))
  apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep BStep.eq))
  apply Multi.step _ _ _ (CStep.par₂ CStep.ifFalse)
  exact multi_single _ _ _ CStep.parDone

theorem par_loop_any_X (n : Nat) :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = n := by
  obtain ⟨st, steps, hx, _⟩ := par_body_n n (st := emptyState) ⟨rfl, rfl⟩
  exact ⟨update st Y 1, multi_trans _ _ _ _ steps (stop st), by simpa [update, X, Y] using hx⟩

theorem par_loop_example_0 :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = 0 :=
  ⟨update emptyState Y 1, stop emptyState, rfl⟩

theorem par_loop_example_2 :
    ∃ st, Multi CStep (par_loop, emptyState) (.skip, st) ∧ st X = 2 := by
  refine ⟨update (update (update emptyState X 1) X 2) Y 1, ?_, rfl⟩
  iterate 2
    apply Multi.step _ _ _ (CStep.par₂ CStep.loop)
    apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep (BStep.eq₁ AStep.id)))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.ifStep BStep.eq))
    apply Multi.step _ _ _ (CStep.par₂ CStep.ifTrue)
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep (CStep.assignStep (AStep.plus₁ AStep.id))))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep (CStep.assignStep AStep.plus)))
    apply Multi.step _ _ _ (CStep.par₂ (CStep.seqStep CStep.assign))
    apply Multi.step _ _ _ (CStep.par₂ CStep.seqFinish)
  exact stop _


end PLF.Smallstep.Imp.CImp

-- 
-- (* ################################################################# *)
-- (** * A Small-Step Stack Machine *)
-- * 작은 단계 스택 기계
-- 
-- (** Our last example is a small-step semantics for the stack machine
--     example from the [Imp] chapter of _Logical Foundations_. *)
-- 마지막 예는 _Logical Foundations_의 [Imp] 장에서 본 스택 기계의 작은 단계 의미론이다.
-- 
-- Definition stack := list nat.
-- Definition prog  := list sinstr.
-- 
-- Inductive stack_step (st : state) : prog * stack -> prog * stack -> Prop :=
--   | SS_Push : forall stk n p,
--     stack_step st (SPush n :: p, stk)      (p, n :: stk)
--   | SS_Load : forall stk i p,
--     stack_step st (SLoad i :: p, stk)      (p, st i :: stk)
--   | SS_P : forall stk n m p,
--     stack_step st (SPlus :: p, n::m::stk)  (p, (m+n)::stk)
--   | SS_Minus : forall stk n m p,
--     stack_step st (SMinus :: p, n::m::stk) (p, (m-n)::stk)
--   | SS_Mult : forall stk n m p,
--     stack_step st (SMult :: p, n::m::stk)  (p, (m*n)::stk).
-- 
-- Theorem stack_step_deterministic : forall st,
--   deterministic (stack_step st).
-- Proof.
--   unfold deterministic. intros st x y1 y2 H1 H2.
--   induction H1; inversion H2; reflexivity.
-- Qed.
-- 
-- Definition stack_multistep st := multi (stack_step st).

namespace PLF.Smallstep.Imp
open LF.Imp

abbrev Stack := List Nat
abbrev Program := List SInstr

inductive StackStep (st : State) : Program × Stack → Program × Stack → Prop where
  | push : StackStep st (.push n :: p, s) (p, n :: s)
  | load : StackStep st (.load x :: p, s) (p, st x :: s)
  | plus : StackStep st (.plus :: p, n :: m :: s) (p, (m+n) :: s)
  | minus : StackStep st (.minus :: p, n :: m :: s) (p, (m-n) :: s)
  | mult : StackStep st (.mult :: p, n :: m :: s) (p, (m*n) :: s)

theorem stack_step_deterministic (st : State) : Deterministic (StackStep st) := by
  intro x y z h₁ h₂
  cases h₁ <;> cases h₂ <;> rfl

abbrev stackMultistep (st : State) := Multi (StackStep st)

-- State the correctness criterion for LF.Imp.sCompile, then prove it.
-- LF.Imp.sCompile의 정확성 조건을 서술하고 증명하라.
def compiler_is_correct_statement : Prop := by sorry
theorem compiler_is_correct : compiler_is_correct_statement := by sorry

end PLF.Smallstep.Imp

-- 
-- (** **** Exercise: 3 stars, advanced (compiler_is_correct)
-- **** 연습문제: 별 3개, 심화 (compiler_is_correct)
-- 
--     Remember the definition of [compile] for [aexp] given in the
--     [Imp] chapter of _Logical Foundations_. We want now to
--     prove [s_compile] correct with respect to the stack machine.
-- _Logical Foundations_의 [Imp] 장에서 [aexp]에 대해 정의한 [compile]을 떠올려 보자. 이제 스택
-- 기계의 동작을 기준으로 [s_compile]이 정확하다는 것을 증명하려 한다.
-- 
--     Copy your definition of [s_compile] from Imp here, then state
--     what it means for the compiler to be correct according to the
--     stack machine small step semantics, and then prove it. *)
-- Imp에서 작성한 [s_compile]의 정의를 여기로 복사하자. 스택 기계의 작은 단계 의미론에서 컴파일러의
-- 정확성이 무엇을 뜻하는지 명제로 쓰고 증명해 보자.
-- 
-- (* ...Put your definition of s_compile here... *)
-- 여기에 s_compile의 정의를 넣는다.
-- 
-- Definition compiler_is_correct_statement : Prop
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- Theorem compiler_is_correct : compiler_is_correct_statement.
-- Proof.
-- (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Aside: A [normalize] Tactic *)
-- * 보충: [normalize] 전술
-- 
-- (** When experimenting with definitions of programming languages
--     in Rocq, we often want to see what a particular concrete term steps
--     to -- i.e., we want to find proofs for goals of the form [t -->*
--     t'], where [t] is a completely concrete term and [t'] is unknown.
--     These proofs are quite tedious to do by hand.  Consider, for
--     example, reducing an arithmetic expression using the small-step
--     relation [astep]. *)
-- Rocq으로 프로그래밍 언어 정의를 실험할 때는 구체적인 항이 어디까지 축약되는지 보고 싶을 때가
-- 많다. 즉, [t]는 완전히 정해져 있고 [t']는 모르는 상태에서 [t -->* t'] 꼴의 목표를 증명하고 싶다.
-- 이런 증명은 손으로 작성하기 번거롭다. 작은 단계 관계 [astep]으로 산술식을 축약하는 예를 보자.
-- 
-- Example step_example1 :
--   (P (C 3) (P (C 3) (C 4)))
--   -->* (C 10).
-- Proof.
--   apply multi_step with (P (C 3) (C 7)).
--   - apply ST_P2.
--     + apply v_C.
--     + apply ST_PCC.
--   - apply multi_step with (C 10).
--     + apply ST_PCC.
--     + apply multi_refl.
-- Qed.
-- 
-- (** Proofs that one term normalizes to another must repeatedly apply
--     [multi_step] until the term reaches a normal form.  Fortunately,
--     the sub-proofs for the intermediate steps are simple enough that
--     [auto], with appropriate hints, can solve them. *)
-- 한 항이 다른 항으로 정규화된다는 증명에서는 정규형에 도달할 때까지 [multi_step]을 반복 적용한다.
-- 다행히 각 중간 단계의 하위 증명은 단순해 적절한 힌트를 주면 [auto]가 해결할 수 있다.
-- 
-- Hint Constructors step value : core.
-- Example step_example1' :
--   (P (C 3) (P (C 3) (C 4)))
--   -->* (C 10).
-- Proof.
--   eapply multi_step; auto. simpl.
--   eapply multi_step; auto. simpl.
--   apply multi_refl.
-- Qed.
-- 
-- (** The following custom [Tactic Notation] definition captures this
--     pattern.  In addition, before each step, we print out the current
--     goal, so that we can follow how the term is being reduced. *)
-- 다음의 전용 [Tactic Notation] 정의는 이 패턴을 전술로 만든 것이다. 각 스텝을 진행하기 전 현재
-- 목표도 출력해 항이 어떻게 축약되는지 따라갈 수 있다.
-- 
-- Tactic Notation "print_goal" :=
--   match goal with |- ?x => idtac x end.
-- 
-- Tactic Notation "normalize" :=
--   repeat (print_goal; eapply multi_step ;
--             [ (eauto 10; fail) | simpl]);
--   apply multi_refl.
-- 
-- Example step_example1'' :
--   (P (C 3) (P (C 3) (C 4)))
--   -->* (C 10).
-- Proof.
--   normalize.
--   (* The [print_goal] in the [normalize] tactic shows
--      a trace of how the expression reduced...
--          (P (C 3) (P (C 3) (C 4)) -->* C 10)
--          (P (C 3) (C 7) -->* C 10)
--          (C 10 -->* C 10)
-- [normalize] 전술의 [print_goal]은 식이 축약되는 과정을 다음처럼 보여 준다. (P (C 3) (P (C 3) (C
-- 4)) -->* C 10) (P (C 3) (C 7) -->* C 10) (C 10 -->* C 10)
--   *)
-- Qed.
-- 
-- (** The [normalize] tactic also provides a simple way to calculate the
--     normal form of a term, by starting with a goal with an existentially
--     bound variable. *)
-- 존재 한정자로 묶인 변수가 있는 목표로 시작하면 [normalize]를 이용해 항의 정규형을 간단하게
-- 계산할 수도 있다.
-- 
-- Example step_example1''' : exists e',
--   (P (C 3) (P (C 3) (C 4)))
--   -->* e'.
-- Proof.
--   eexists. normalize.
-- Qed.
-- (** This time, the trace is:
-- 이번 추적 결과는 다음과 같다.
-- 
--        (P (C 3) (P (C 3) (C 4)) -->* ?e')
--        (P (C 3) (C 7) -->* ?e')
--        (C 10 -->* ?e')
-- 
--    where [?e'] is the variable ``guessed'' by eapply. *)
-- 여기서 [?e']는 eapply가 ‘추측한’ 변수다.
-- 
-- (** **** Exercise: 1 star, standard (normalize_ex) *)
-- **** 연습문제: 별 1개, 표준 (normalize_ex)
-- Theorem normalize_ex : exists e',
--   (P (C 3) (P (C 2) (C 1)))
--   -->* e' /\ value e'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 1 star, standard, optional (normalize_ex')
-- **** 연습문제: 별 1개, 표준, 선택 (normalize_ex')
-- 
--     For comparison, prove it using [apply] instead of [eapply]. *)
-- 비교를 위해 [eapply] 대신 [apply]를 써서 증명해 보자.
-- 
-- Theorem normalize_ex' : exists e',
--   (P (C 3) (P (C 2) (C 1)))
--   -->* e' /\ value e'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* 2026-08-24 09:57 *)

namespace PLF.Smallstep

theorem step_example1_exists : ∃ u, Multi _root_.Step (.p (.c 3) (.p (.c 3) (.c 4))) u := by
  refine ⟨.c 10, ?_⟩
  exact .step _ _ _ (.plusRight _ _ _ (by constructor) (.plus 3 4))
    (.step _ _ _ (.plus 3 7) (.refl _))

-- Repeat normalize_ex with the intermediate terms supplied explicitly.
-- 중간 항을 직접 지정해 normalize_ex를 다시 풀어 보자.
theorem normalize_ex' : ∃ u, Multi _root_.Step (.p (.c 3) (.p (.c 2) (.c 1))) u ∧ IsValue u := by
  sorry

end PLF.Smallstep
