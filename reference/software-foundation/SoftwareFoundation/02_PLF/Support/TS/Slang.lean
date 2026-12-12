-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Slang: Arithmetic and Boolean Expressions
-- # Slang: 산술식과 불 식

--  In **Logical Foundations** (LF) we went through the basics of how to
--  use Lean to prove theorems and write functional programs. Now, we begin
--  to shift gears to using it to reason about properties of programs and
--  programming languages. We begin by looking at a language we call
--  **Slang** (for *simple language*). Despite its simplicity, Slang lets
--  us introduce key concepts for specifying the *syntax* and *semantics*
--  of programming languages and show how those concepts are realized in
--  Lean.
-- **Logical Foundations**(LF)에서는 Lean으로 정리를 증명하고 함수형 프로그램을 작성하는 기초를
-- 익혔다. 이제 Lean으로 프로그램과 프로그래밍 언어의 성질을 추론해 보자. 첫 예제는 ‘간단한
-- 언어’(simple language)를 줄여 **Slang**이라고 부른다. 작은 언어이지만 프로그래밍 언어의 *구문*과
-- *의미*를 명세하는 핵심 개념을 도입하고 Lean에서 구현하는 방법을 보이기에 충분하다.
--
--  (This chapter is shared, word for word, between two volumes: **Type
--  Systems** (TS) and **Hoare Logic** (HL). If you have already worked
--  through it in the other volume, you can safely skip ahead to the next
--  chapter of this one.)
-- 이 장은 **Type Systems**(TS)와 **Hoare Logic**(HL) 두 권에 한 글자도 다르지 않게 실려 있다. 다른
-- 권에서 이미 공부했다면 다음 장으로 넘어가도 된다.

--  ## Arithmetic and Boolean Expressions
-- ## 산술식과 불 식

--  Slang is a simple core language of *arithmetic and boolean expressions*
--  sufficient to express simple computations and logical predicates.
-- Slang은 간단한 계산과 논리 술어를 표현할 만큼의 *산술식과 불 식*으로 이루어진 작은 핵심 언어다.

--  ### Syntax
-- ### 구문

namespace Slang

--  These two definitions specify the *abstract syntax* of arithmetic and
--  boolean expressions.
-- 두 정의는 산술식과 불 식의 *추상 구문*을 명세한다.

inductive Aexp where
  | num (n : Nat)
  | plus (a₁ a₂ : Aexp)
  | minus (a₁ a₂ : Aexp)
  | mult (a₁ a₂ : Aexp)

inductive Bexp where
  | bool (b : Bool)
  | eq (a₁ a₂ : Aexp)
  | neq (a₁ a₂ : Aexp)
  | le (a₁ a₂ : Aexp)
  | gt (a₁ a₂ : Aexp)
  | not (b : Bexp)
  | and (b₁ b₂ : Bexp)

--  In this chapter, we'll ignore the translation from the *concrete
--  syntax* that a programmer would actually write to these abstract syntax
--  trees — the process that, for example, would translate the string
--  `"1 + 2 * 3"` to the AST `.plus (.num 1) (.mult (.num 2) (.num 3))`.
-- 이 장에서는 프로그래머가 실제로 쓰는 *구체 구문*을 추상 구문 트리로 바꾸는 과정은 다루지 않는다.
-- 예를 들면 문자열 `"1 + 2 * 3"`을 AST `.plus (.num 1) (.mult (.num 2) (.num 3))`으로 변환하는
-- 과정이다.
--
--  For comparison, here's a conventional BNF (Backus-Naur Form) grammar
--  defining the same abstract syntax:
-- 비교를 위해 같은 추상 구문을 전통적인 BNF(Backus-Naur Form) 문법으로 정의해 보자.

--  a ::= nat
--      | a + a
--      | a − a
--      | a * a
--  b ::= bool
--      | a = a
--      | a ≠ a
--      | a ≤ a
--      | a > a
--      | ¬ b
--      | b ∧ b

--  Compared to the Lean version above...
-- 위의 Lean 정의와 비교하면 다음과 같다.
--  - The BNF is more informal — for example, it gives some suggestions
--    about the surface syntax of expressions (like the fact that the
--    addition operation is written with an infix `+`) while leaving other
--    aspects of lexical analysis and parsing (like the relative precedence
--    of `+`, `-`, and `*`, the use of parens to group subexpressions,
--    etc.) unspecified. Some additional information — and human
--    intelligence — would be required to turn this description into a
--    formal definition, e.g., for implementing a compiler. The Lean
--    version consistently omits all this information and concentrates on
--    the abstract syntax only.
-- - BNF는 형식적인 제약이 느슨하다. 덧셈에 중위 기호 `+`를 쓴다는 것처럼 표면 구문을 암시하지만,
-- `+`, `-`, `*` 사이의 우선순위나 부분식을 괄호로 묶는 방법 같은 어휘 분석과 파싱의 세부 사항은
-- 정하지 않는다. 이 설명으로 컴파일러를 구현할 만큼 엄밀한 정의를 만들려면 정보를 보충하고 사람이
-- 의도를 판단해야 한다. Lean 정의는 그런 정보를 처음부터 모두 생략하고 추상 구문만 다룬다.
--
--  - Conversely, the BNF version is lighter and easier to read. Its
--    informality makes it flexible, a big advantage in situations like
--    discussions at the blackboard, where conveying general ideas is more
--    important than nailing down every detail precisely.
-- - 반대로 BNF는 간결하고 읽기 쉽다. 세부 사항을 정확히 규정하는 것보다 개념을 전달하는 일이
-- 중요한 칠판 토론에서는 이런 유연성이 장점이다.
--
--    Indeed, there are dozens of BNF-like notations and people switch
--    freely among them — usually without bothering to say which kind of
--    BNF they're using, because there is no need to: a rough-and-ready
--    informal understanding is all that's important.
-- 실제로 BNF와 비슷한 표기법은 수십 가지이며 사람들은 그때그때 바꾸어 쓴다. 대략적인 뜻만 통하면
-- 충분하므로 어느 BNF를 쓰는지 굳이 밝히지도 않는다.
--
--  It's good to be comfortable with both sorts of notations: informal ones
--  for communicating between humans and formal ones for carrying out
--  implementations and proofs.
-- 사람끼리 뜻을 주고받을 때는 비형식 표기를, 구현하고 증명할 때는 형식 표기를 쓸 수 있도록 둘 다
-- 익혀 두면 좋다.

--  ### Semantics: Evaluation
-- ### 의미론: 평가

--  The *semantics* of a programming language gives meaning to its
--  programs. For Slang, the meaning of each arithmetic expression is the
--  number it *evaluates* to. We can specify evaluation using a simple
--  recursive function, an intepreter.
-- 프로그래밍 언어의 *의미론*은 그 언어로 쓴 프로그램이 무엇을 뜻하는지 정한다. Slang에서 산술식의
-- 의미는 식을 *평가*해 얻은 수다. 간단한 재귀 함수, 즉 인터프리터로 평가를 명세할 수 있다.

namespace Aexp
def eval (a : Aexp) : Nat :=
  match a with
  | num   n     =>  n
  | plus  a₁ a₂ =>  a₁.eval + a₂.eval
  | minus a₁ a₂ =>  a₁.eval - a₂.eval
  | mult  a₁ a₂ =>  a₁.eval * a₂.eval

@[simp] theorem eval_num (n : Nat) : (num n).eval = n := by rfl
@[simp] theorem eval_plus (a₁ a₂ : Aexp) :
    (plus a₁ a₂).eval = a₁.eval + a₂.eval := by rfl
@[simp] theorem eval_minus (a₁ a₂ : Aexp) :
    (minus a₁ a₂).eval = a₁.eval - a₂.eval := by rfl
@[simp] theorem eval_mult (a₁ a₂ : Aexp) :
    (mult a₁ a₂).eval = a₁.eval * a₂.eval := by rfl

example : eval (.plus (.num 2) (.num 2)) = 4 := by rfl
end Aexp

--  Similarly, the semantics of a boolean expression is the boolean it
--  evaluates to.
-- 마찬가지로 불 식의 의미는 평가해서 얻은 불 값이다.

namespace Bexp
def eval (b : Bexp) : Bool :=
  match b with
  | bool b     =>  b
  | eq   a₁ a₂ =>  a₁.eval == a₂.eval
  | neq  a₁ a₂ =>  a₁.eval != a₂.eval
  | le   a₁ a₂ =>  a₁.eval ≤ a₂.eval
  | gt   a₁ a₂ =>  a₁.eval > a₂.eval
  | not  b₁    =>  !eval b₁
  | and  b₁ b₂ =>  eval b₁ && eval b₂

@[simp] theorem eval_bool (b : Bool) : (bool b).eval = b := by rfl
@[simp] theorem eval_eq (a₁ a₂ : Aexp) :
    (eq a₁ a₂).eval = (a₁.eval == a₂.eval) := by rfl
@[simp] theorem eval_neq (a₁ a₂ : Aexp) :
    (neq a₁ a₂).eval = (a₁.eval != a₂.eval) := by rfl
@[simp] theorem eval_le (a₁ a₂ : Aexp) :
    (le a₁ a₂).eval = (a₁.eval ≤ a₂.eval : Bool) := by rfl
@[simp] theorem eval_gt (a₁ a₂ : Aexp) :
    (gt a₁ a₂).eval = (a₁.eval > a₂.eval : Bool) := by rfl
@[simp] theorem eval_not (b : Bexp) : (not b).eval = !b.eval := by rfl
@[simp] theorem eval_and (b₁ b₂ : Bexp) :
    (and b₁ b₂).eval = (b₁.eval && b₂.eval) := by rfl
end Bexp

--  It's worth noting that `≤` and `>` are `Prop`-valued, i.e.
--  `a₁.eval ≤ a₂.eval` is a proposition, but `Bexp.eval` returns a `Bool`,
--  so Lean implicitly inserts a `decide` coercion. You can observe the
--  call to `decide` by hovering over `Bexp.eval_le` and `Bexp.eval_gt`.
-- `≤`와 `>`는 `Prop`을 반환한다. 즉 `a₁.eval ≤ a₂.eval`은 명제다. 반면 `Bexp.eval`은 `Bool`을
-- 반환하므로 Lean이 암시적으로 `decide`를 삽입해 변환한다. `Bexp.eval_le`나 `Bexp.eval_gt`에
-- 커서를 올리면 `decide` 호출을 확인할 수 있다.

--   ----------------------------------------

--  _Quiz:_

--  What does the following expression evaluate to?
-- 다음 식을 평가하면 무엇이 나오는가?

--  Aexp.eval (.plus (.num 3) (.minus (.num 4) (.num 1)))

--  (A) true (B) false (C) 0 (D) 3 (E) 6

--   ----------------------------------------

--  As a technical note: We are specifying the semantics of Slang in what
--  is called the "big step" style: each `eval` function take an expression
--  (the input) in one "big step" to its meaning (the output, as a number
--  or boolean).
-- 엄밀히 말하면 지금은 Slang의 의미를 ‘큰 걸음’ 방식으로 명세하고 있다. 각 `eval` 함수는 입력
-- 식에서 출력인 의미(수나 불 값)까지를 한 걸음으로 처리한다.
--
--  This is in contrast to the "small step" style, which breaks a single
--  evaluation into multiple, smaller steps. The small-step style is
--  introduced in the Type Systems volume; we stick with big-step
--  throughout the Hoare Logic volume.
-- 반면 ‘작은 걸음’ 방식은 한 번의 평가를 여러 작은 단계로 나눈다. 작은 걸음은 Type Systems 권에서
-- 도입하며, Hoare Logic 권에서는 계속 큰 걸음을 쓴다.

--  ### Optimization
-- ### 최적화

--  We can now start to get some mileage out of these definitions. Suppose
--  we define a function that takes an arithmetic expression and slightly
--  simplifies it, changing every occurrence of `0 + e` (i.e.,
--  `.plus (.num 0) e`) into just `e`.
-- 지금까지 만든 정의를 활용해 보자. 산술식에서 `0 + e`, 즉 `.plus (.num 0) e`가 나올 때마다 `e`
-- 하나로 바꾸어 식을 단순화하는 함수를 정의하자.

namespace Aexp

def optimize0plus (a : Aexp) : Aexp :=
  match a with
  | num   n          => num n
  | plus  (num 0) e₂ => optimize0plus e₂
  | plus  e₁      e₂ => plus  (optimize0plus e₁) (optimize0plus e₂)
  | minus e₁      e₂ => minus (optimize0plus e₁) (optimize0plus e₂)
  | mult  e₁      e₂ => mult  (optimize0plus e₁) (optimize0plus e₂)

--  To gain confidence that our optimization is doing the right thing, we
--  can test it on some examples and see if the output looks OK.
-- 몇 가지 예제에 최적화를 적용해 결과를 살펴보면 의도한 대로 동작하는지 짐작할 수 있다.

example :
    Aexp.optimize0plus (.plus (.num 2)
                               (.plus (.num 0)
                                      (.plus (.num 0) (.num 1))))
      = .plus (.num 2) (.num 1) := by rfl

--  But if we want to be certain the optimization is correct — that
--  evaluating an optimized expression *always* gives the same result as
--  the original — we should prove it!
-- 하지만 최적화의 정당성, 즉 최적화한 식을 평가한 결과가 *언제나* 원래 식과 같다고 확신하려면
-- 증명이 필요하다.
--
--  Here is a first, deliberately explicit, proof, by induction on `a`. The
--  interesting case is `Aexp.plus`: because `Aexp.optimize0plus` treats
--  `plus (num 0) e` specially, we case-split on the left operand `a₁` —
--  and, when it is a numeral, on whether that numeral is `0` — to line the
--  proof up with the function's own branches. Once the constructors are
--  exposed, each case is discharged by essentially the same incantation:
--  unfold `Aexp.optimize0plus`, rewrite `Aexp.eval` by its characterizing
--  lemmas, then finish with the induction hypotheses. Notice how
--  repetitive that makes the proof.
-- 먼저 일부러 단계를 모두 드러내어 `a`에 대한 귀납법으로 증명해 보자. 흥미로운 경우는 `Aexp.plus`다.
-- `Aexp.optimize0plus`가 `plus (num 0) e`를 특별하게 처리하므로 왼쪽 피연산자 `a₁`의 경우를
-- 나누고, 숫자라면 그 숫자가 `0`인지 다시 나눠 함수의 분기와 맞춘다. 생성자가 드러나면 각 경우에
-- 거의 같은 절차를 반복한다. `Aexp.optimize0plus`를 펼치고 `Aexp.eval`을 특성화하는 보조 정리로
-- 치환한 다음 귀납 가설로 마무리한다. 같은 증명 단계가 얼마나 반복되는지 살펴보자.

theorem optimize0plus_sound (a : Aexp) :
    a.optimize0plus.eval = a.eval := by
  induction a with
  | num n => rfl
  | plus a₁ a₂ ih₁ ih₂ =>
    cases a₁ with
    | num n =>
      cases n with
      | zero =>
        simp only [optimize0plus, eval_plus, eval_num, Nat.zero_add]
        exact ih₂
      | succ n =>
        simp only [optimize0plus, eval_plus, eval_num]
        rw [ih₂]
    | plus b₁ b₂ =>
      simp only [optimize0plus, eval_plus] at ih₁ ⊢
      rw [ih₁, ih₂]
    | minus b₁ b₂ =>
      simp only [optimize0plus, eval_plus] at ih₁ ⊢
      rw [ih₁, ih₂]
    | mult b₁ b₂ =>
      simp only [optimize0plus, eval_plus] at ih₁ ⊢
      rw [ih₁, ih₂]
  | minus a₁ a₂ ih₁ ih₂ =>
    simp only [optimize0plus, eval_minus]
    rw [ih₁, ih₂]
  | mult a₁ a₂ ih₁ ih₂ =>
    simp only [optimize0plus, eval_mult]
    rw [ih₁, ih₂]

--  We can do much better. The case analysis we performed by hand — peeling
--  `plus` apart to reach the `plus (num 0) e` branch — is exactly the case
--  analysis that `Aexp.optimize0plus` itself performs.
-- 더 간단히 쓸 수 있다. 방금 `plus`를 분해해 `plus (num 0) e` 분기에 도달한 경우 분석은
-- `Aexp.optimize0plus` 자체가 하는 경우 분석과 정확히 같다.
--
--  The `fun_induction` tactic inducts along a function's **own** recursion
--  structure: `fun_induction Aexp.optimize0plus a` hands us one goal per
--  branch of `optimize0plus` — the special `plus (num 0) e` branch
--  included — so the nested `cases` disappear.
-- `fun_induction` 전술은 **함수 자체의** 재귀 구조를 따라 귀납법을 적용한다.
-- `fun_induction Aexp.optimize0plus a`는 특별한 `plus (num 0) e`를 포함해 `optimize0plus`의
-- 분기마다 목표를 하나씩 생성하므로 `cases`를 중첩할 필요가 없다.
--
--  Before applying `fun_induction` to a function as complex as
--  `Aexp.optimize0plus`, let's see how it works on something simpler.
--  Recall the definition of `Nat.even` and `Nat.odd`:
-- `Aexp.optimize0plus`처럼 복잡한 함수에 `fun_induction`을 적용하기 전에 더 간단한 예로 동작을
-- 살펴보자. `Nat.even`과 `Nat.odd`의 정의를 떠올려 보자.

def Nat.even (n : Nat) :=
  match n with
  | 0 => true
  | 1 => false
  | n' + 2 => even n'

def Nat.odd (n : Nat) := Nat.even (n + 1)

--  Normally, if we perform induction on `n`, we get two cases — `0` and
--  `n' + 1` — one for each of the cases in the inductive definition of
--  natural numbers. Functional induction on `Nat.even`, however, gives us
--  three cases — `0`, `1`, and `n' + 2` — corresponding to each of the
--  cases of its definition.
-- 보통 `n`에 귀납법을 적용하면 자연수의 귀납적 정의처럼 `0`과 `n' + 1` 두 경우가 생긴다. 반면
-- `Nat.even`의 함수 귀납법에서는 그 함수 정의의 분기에 대응하는 `0`, `1`, `n' + 2` 세 경우가
-- 생긴다.

example (n : Nat) (h : Nat.even n = true) : Nat.odd n = false := by
  fun_induction Nat.even n
  . rfl
  . contradiction
  . simp [Nat.odd, Nat.even] at *
    lia

--  Now let's try using `fun_induction` on `Aexp.optimize0plus`. When we do
--  this, every goal has the same shape, so we can attack them uniformly
--  with the `<;>` combinator and a single tactic, `simp_all`, which
--  rewrites `Aexp.eval` by the `@[simp]` characterizing lemmas and uses
--  the induction hypotheses — which it picks up from the local context
--  automatically — to close each goal. The whole proof collapses to two
--  lines.
-- 이제 `Aexp.optimize0plus`에 `fun_induction`을 써 보자. 모든 목표의 모양이 같으므로 `<;>`로
-- 각각에 `simp_all` 하나만 적용할 수 있다. `simp_all`은 `@[simp]`가 붙은 특성화 보조 정리로
-- `Aexp.eval`을 치환하고 지역 문맥에서 자동으로 찾은 귀납 가설을 이용해 각 목표를 닫는다. 전체
-- 증명은 두 줄이면 된다.

theorem optimize0plus_sound' (a : Aexp) :
    a.optimize0plus.eval = a.eval := by
  fun_induction Aexp.optimize0plus a <;> simp_all

end Aexp

--  ### Exercise (3 stars): optimize0plus_sound ⭐⭐⭐
-- ### 연습문제(별 3개): optimize0plus_sound ⭐⭐⭐

--  Since the `Aexp.optimize0plus` transformation doesn't change the value
--  of an `Aexp`, we should be able to apply it to all the `Aexp`s that
--  appear in a `Bexp` without changing the `Bexp`'s value. Write a
--  function that performs this transformation on `Bexp`s and prove it
--  sound. Use the combinators we've just seen to make the proof as short
--  and elegant as possible.
-- `Aexp.optimize0plus`는 `Aexp`의 값을 바꾸지 않으므로 `Bexp` 안의 모든 `Aexp`에 적용해도 `Bexp`의
-- 값은 같아야 한다. `Bexp`에 이 변환을 적용하는 함수를 작성하고 올바름을 증명하라. 방금 본 전술
-- 조합을 사용해 증명을 최대한 간결하게 써 보자.

def Bexp.optimize0plus (b : Bexp) : Bexp := sorry

theorem Bexp.optimize0plus_test1 :
    Bexp.optimize0plus
        (.not (.gt (.plus (.num 0) (.num 4)) (.num 8)))
      = (.not (.gt (.num 4) (.num 8))) := sorry

theorem Bexp.optimize0plus_test2 :
    Bexp.optimize0plus
        (.and (.le (.plus (.num 0) (.num 4)) (.num 5)) (.bool true))
      = (.and (.le (.num 4) (.num 5)) (.bool true)) :=
    sorry

theorem Bexp.optimize0plus_sound (b : Bexp) :
    b.optimize0plus.eval = b.eval := by
  sorry

--  ### Exercise (4 stars): optimize (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): optimize (선택) ⭐⭐⭐⭐

--  The optimization implemented by our `Aexp.optimize0plus` is only one of
--  many possible optimizations on arithmetic and boolean expressions.
--  Write a more sophisticated optimizer and prove it correct. (You will
--  probably find it easiest to start small — add just a single, simple
--  optimization and its correctness proof — and build up incrementally to
--  something more interesting.)
-- `Aexp.optimize0plus`는 산술식과 불 식에 적용할 수 있는 여러 최적화 중 하나다. 더 정교한
-- 최적화기를 만들고 정당성을 증명하라. 처음에는 단순한 최적화 하나와 그 증명만 추가한 뒤 조금씩
-- 확장하는 편이 쉽다.

--  ## Evaluation as a Relation
-- ## 관계로 표현한 평가

--  We have presented `Aexp.eval` and `Bexp.eval` as functions defined by
--  recursion. Another way to think about evaluation — one that is often
--  more flexible — is as a *relation* between expressions and their
--  values. This perspective leads to inductive definitions like the
--  following.
-- `Aexp.eval`과 `Bexp.eval`을 재귀 함수로 정의했다. 평가를 식과 값 사이의 *관계*로 보는 방법도
-- 있으며, 이쪽이 더 유연할 때가 많다. 이 관점에서는 다음과 같은 귀납적 정의를 얻는다.

inductive Aexp.EvalR : Aexp → Nat → Prop where
  | num (n : Nat) : EvalR (.num n) n
  | plus {a₁ a₂ : Aexp} {n₁ n₂ : Nat}
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.plus a₁ a₂) (n₁ + n₂)
  | minus {a₁ a₂ : Aexp} {n₁ n₂ : Nat}
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.minus a₁ a₂) (n₁ - n₂)
  | mult {a₁ a₂ : Aexp} {n₁ n₂ : Nat}
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.mult a₁ a₂) (n₁ * n₂)

--  One comment on the style of this definition. We could instead have
--  presented this relation with **positional** hypotheses — no names for
--  the premises.
-- 정의 방식에 대해 한 가지 덧붙이자. 전제에 이름을 붙이지 않고 **위치**로만 구분해도 같은 관계를
-- 나타낼 수 있다.

namespace ArithUnnamed

inductive Aexp.EvalR : Aexp → Nat → Prop where
  | num (n : Nat) : EvalR (.num n) n
  | plus {a₁ a₂ : Aexp} {n₁ n₂ : Nat} :
      EvalR a₁ n₁ → EvalR a₂ n₂ → EvalR (.plus a₁ a₂) (n₁ + n₂)
  | minus {a₁ a₂ : Aexp} {n₁ n₂ : Nat} :
      EvalR a₁ n₁ → EvalR a₂ n₂ → EvalR (.minus a₁ a₂) (n₁ - n₂)
  | mult {a₁ a₂ : Aexp} {n₁ n₂ : Nat} :
      EvalR a₁ n₁ → EvalR a₂ n₂ → EvalR (.mult a₁ a₂) (n₁ * n₂)

end ArithUnnamed

--  The version above makes the rules somewhat easier to read, but gives
--  less control over naming the hypotheses during proofs involving the
--  relation. For this reason we adopt the named style.
-- 위 방식은 규칙을 읽기가 조금 쉽지만 그 관계를 써서 증명할 때 가정의 이름을 원하는 대로 지정하기
-- 어렵다. 그래서 여기서는 전제에 이름을 붙이는 방식을 쓴다.
--
--  It will be convenient to have an infix notation for `Aexp.EvalR`. We'll
--  write `e ⇓ n` to mean that arithmetic expression `e` evaluates to value
--  `n`. The `⇓` symbol is typed `\Downarrow`.
-- `Aexp.EvalR`에 중위 표기를 두면 편리하다. 산술식 `e`를 평가해 값 `n`을 얻는다는 뜻으로 `e ⇓ n`이라고
-- 쓰자. `⇓`는 `\Downarrow`로 입력한다.

namespace Aexp
scoped notation:55 e:56 " ⇓ " n:56 => EvalR e n

--  The `notation` is declared right after the inductive. The `scoped`
--  keyword allows us to scope the notation to the `Aexp` namespace so it
--  doesn't collide with other notations we use for different evaluation
--  relations later.
-- 귀납 선언 바로 뒤에서 `notation`을 선언한다. `scoped` 키워드로 표기를 `Aexp` 네임스페이스에
-- 한정해 나중에 다른 평가 관계에 쓸 표기와 충돌하지 않게 한다.

--  ### Inference Rule Notation
-- ### 추론 규칙 표기법

--  In informal discussions, it is convenient to write the rules for
--  `Aexp.EvalR` and similar relations in the more readable graphical form
--  of *inference rules*, where the premises above the line justify the
--  conclusion below the line. For example, the constructor `plus` can be
--  written like this as an inference rule:
-- 비형식적으로 설명할 때는 `Aexp.EvalR` 같은 관계를 *추론 규칙* 그림으로 쓰면 읽기 쉽다. 가로선
-- 위의 전제들이 선 아래의 결론을 뒷받침한다. 예를 들어 생성자 `plus`는 다음처럼 나타낸다.
--
--            a₁ ⇓ n₁
--            a₂ ⇓ n₂
--      --------------------   (plus)
--      plus a₁ a₂ ⇓ n₁ + n₂
--
--  Notice the structural correspondence between this rule and our version
--  of the inductive type with unnamed hypotheses:
-- 이 규칙과 가정에 이름을 붙이지 않은 귀납 타입 사이의 구조적 대응을 살펴보자.
--
--      | plus (a₁ a₂ : Aexp) (n₁ n₂ : Nat) :
--          EvalR a₁ n₁ →
--          EvalR a₂ n₂ →
--          EvalR (.plus a₁ a₂) (n₁ + n₂)
--
--  Formally, there is nothing deep about inference rules: they are just an
--  informal notation for implications. You can read the rule name on the
--  right as the name of the constructor and read each of the linebreaks
--  between the premises above the line (as well as the line itself) as
--  `→`. All the variables mentioned in the rule (`a₁`, `n₁`, etc.) are
--  implicitly bound by universal quantifiers at the beginning. (Such
--  variables are often called *metavariables* to distinguish them from the
--  variables of whatever language we are defining. At the moment, our
--  arithmetic expressions don't include variables, but we'll soon be
--  adding them.) The whole collection of rules is understood as being
--  wrapped, implicitly, in an inductive declaration. In informal prose,
--  this is sometimes indicated by saying something like "Let `Aexp.EvalR`
--  be the smallest relation closed under the following rules...".
-- 형식적으로 보면 추론 규칙은 함의를 나타내는 비형식 표기다. 오른쪽의 규칙 이름은 생성자 이름으로,
-- 가로선 위에서 전제를 나누는 줄바꿈과 가로선 자체는 각각 `→`로 읽으면 된다. 규칙에 등장하는 `a₁`,
-- `n₁` 등에는 맨 앞에서 암시적으로 전칭 한정자가 붙는다. 정의하는 언어의 변수와 구별하려고 이런
-- 변수를 *메타변수*라고 부른다. 지금까지의 산술식에는 변수가 없지만 곧 추가할 것이다. 모든 규칙을
-- 하나의 귀납 선언으로 묶는 것도 암묵적이다. 이를 글로 표현할 때는 가령 “`Aexp.EvalR`를 다음
-- 규칙들에 대해 닫힌 가장 작은 관계라고 하자”라고 쓴다.
--
--  To summarize:
-- 정리하면 다음과 같다.
--
--  A group of inference rules corresponds to a single inductive
--  definition; each rule's name corresponds to a constructor name; above
--  the line are the premises, below the line the conclusion; metavariables
--  like `a₁` and `n₁` are implicitly universally quantified. The whole
--  collection of rules defines `⇓` as the smallest relation closed under
--  them:
-- 추론 규칙 묶음 하나는 귀납 정의 하나에 대응한다. 각 규칙 이름은 생성자 이름이고 가로선 위가
-- 전제, 아래가 결론이다. `a₁`, `n₁` 같은 메타변수는 암시적으로 전칭 한정된다. 규칙 전체는 `⇓`를 그
-- 규칙들에 대해 닫힌 가장 작은 관계로 정의한다.
--
--            ───────── (num)
--            num n ⇓ n
--
--             a₁ ⇓ n₁
--             a₂ ⇓ n₂
--      ──────────────────── (plus)
--      plus a₁ a₂ ⇓ n₁ + n₂
--
--             a₁ ⇓ n₁
--             a₂ ⇓ n₂
--      ───────────────────── (minus)
--      minus a₁ a₂ ⇓ n₁ - n₂
--
--             a₁ ⇓ n₁
--             a₂ ⇓ n₂
--       ──────────────────── (mult)
--       mult a₁ a₂ ⇓ n₁ * n₂

--   ----------------------------------------

--  _Quiz:_

--  Which rules are needed to prove the following?
-- 다음을 증명하려면 어떤 규칙이 필요한가?

--  .mult (.plus (.num 3) (.num 1)) (.num 0) ⇓ 0

--  (A) `num` and `plus` (B) `num` only (C) `num` and `mult` (D) `mult` and
--  `plus` (E) `num`, `mult`, and `plus`
-- (A) `num`과 `plus` (B) `num`만 (C) `num`과 `mult` (D) `mult`와 `plus` (E) `num`, `mult`, `plus`

--   ----------------------------------------

--  ### Exercise (1 star): beval_rules (Optional, Manually graded) ⭐
-- ### 연습문제(별 1개): beval_rules (선택, 수동 채점) ⭐

--  Here, again, is the definition of the `Bexp.eval` function:
-- `Bexp.eval` 함수의 정의를 다시 보자.
--
--      def Bexp.eval (b : Bexp) : Bool :=
--        match b with
--        | bool b     => b
--        | eq   a₁ a₂ => a₁.eval == a₂.eval
--        | neq  a₁ a₂ => a₁.eval != a₂.eval
--        | le   a₁ a₂ => a₁.eval ≤ a₂.eval
--        | gt   a₁ a₂ => a₁.eval > a₂.eval
--        | not  b₁    => !eval b₁
--        | and  b₁ b₂ => eval b₁ && eval b₂
--
--  Write out a corresponding definition of boolean evaluation as a
--  relation in inference rule notation.
-- 불 식의 평가를 나타내는 관계를 이에 대응하는 추론 규칙으로 작성하라.

--  ### Equivalence of the Definitions
-- ### 두 정의의 동등성

--  It is straightforward to prove that the relational and functional
--  definitions of evaluation agree.
-- 평가의 관계 정의와 함수 정의가 일치함은 어렵지 않게 증명할 수 있다.

theorem evalR_iff_eval (a : Aexp) (n : Nat) :
    a ⇓ n ↔ a.eval = n := by
  constructor
  · intro h
    induction h with
    | num n => rfl
    | plus h₁ h₂ ih₁ ih₂ => simp only [eval_plus]; rw [ih₁, ih₂]
    | minus h₁ h₂ ih₁ ih₂ => simp only [eval_minus]; rw [ih₁, ih₂]
    | mult h₁ h₂ ih₁ ih₂ => simp only [eval_mult]; rw [ih₁, ih₂]
  · intro h
    subst h
    induction a with
    | num n => exact .num n
    | plus a₁ a₂ ih₁ ih₂ => exact .plus ih₁ ih₂
    | minus a₁ a₂ ih₁ ih₂ => exact .minus ih₁ ih₂
    | mult a₁ a₂ ih₁ ih₂ => exact .mult ih₁ ih₂

--  We can make the proof quite a bit shorter using more automation like we
--  did in the previous section.
-- 앞 절처럼 자동화를 더 활용하면 증명을 훨씬 짧게 쓸 수 있다.

theorem evalR_iff_eval' (a : Aexp) (n : Nat) :
    a ⇓ n ↔ a.eval = n := by
  constructor <;> intro h
  · induction h <;> simp_all
  · subst h
    induction a <;> constructor <;> assumption

end Aexp

namespace Bexp
open scoped Aexp -- opens the ⇓ notation for Aexp.EvalR
-- Aexp.EvalR의 ⇓ 표기를 사용할 수 있게 한다.

--  ### Exercise (3 stars): bevalR ⭐⭐⭐
-- ### 연습문제(별 3개): bevalR ⭐⭐⭐

--  Write a relation `Bexp.EvalR` in the same style as `Aexp.EvalR`, and
--  prove that it is equivalent to `Bexp.eval`.
-- `Aexp.EvalR`와 같은 방식으로 `Bexp.EvalR` 관계를 작성하고 `Bexp.eval`과 동등함을 증명하라.

inductive EvalR : Bexp → Bool → Prop where
  --  FILL IN HERE

scoped notation:55 e:56 " ⇓ " b:56 => EvalR e b

theorem evalR_iff_eval (b : Bexp) (bv : Bool) :
    b ⇓ bv ↔ b.eval = bv := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end Bexp

end Slang

--  ### Functional vs. Relational Definitions
-- ### 함수 정의와 관계 정의

--  For the definitions of evaluation for arithmetic and boolean
--  expressions, the choice of whether to use functional or relational
--  definitions is mainly a matter of taste. However, there are situations
--  where relational definitions work much better than functional ones.
-- 산술식과 불 식의 평가에서는 함수와 관계 중 무엇을 택할지 대체로 취향에 달려 있다. 하지만 함수
-- 정의보다 관계 정의가 훨씬 알맞은 경우도 있다.

namespace Slang.AevalRDivision

--  For example, suppose that we wanted to extend the arithmetic operations
--  with division:
-- 예를 들어 산술 연산에 나눗셈을 추가하고 싶다고 하자.

inductive Aexp where
  | num (n : Nat)
  | plus (a₁ a₂ : Aexp)
  | minus (a₁ a₂ : Aexp)
  | mult (a₁ a₂ : Aexp)
  | div (a₁ a₂ : Aexp)             -- NEW

--  Extending the definition of `Aexp.eval` to handle this new operation
--  would not be straightforward due to division being a *partial*
--  operation; i.e., what should we return as the result of
--  `.div (.num 5) (.num 0)`? One option would be to lift the definition of
--  `Aexp.eval` to return an option:
-- 나눗셈은 *부분* 연산이므로 `Aexp.eval`에 새 연산을 넣는 일은 단순하지 않다. 예를 들어
-- `.div (.num 5) (.num 0)`의 결과로 무엇을 반환해야 할까? 한 가지 방법은 `Aexp.eval`의 반환 타입을
-- 옵션으로 바꾸는 것이다.

namespace Aexp

def eval (a : Aexp) : Option Nat :=
  match a with
  | num   n     =>  some n
  | plus  a₁ a₂ =>  match a₁.eval, a₂.eval with
                    | some n₁, some n₂ => some (n₁ + n₂)
                    | _, _ => none
  | minus a₁ a₂ =>  match a₁.eval, a₂.eval with
                    | some n₁, some n₂ => some (n₁ - n₂)
                    | _, _ => none
  | mult  a₁ a₂ =>  match a₁.eval, a₂.eval with
                    | some n₁, some n₂ => some (n₁ * n₂)
                    | _, _ => none
  | div   a₁ a₂ =>  match a₁.eval, a₂.eval with
                    | _, some 0 => none
                    | some n₁, some n₂ =>
                      if n₂ ∣ n₁ then some (n₁ / n₂) else none
                    | _, _ => none
end Aexp

--  This definition is a lot wordier than the earlier version.
-- 이렇게 하면 정의가 앞선 버전보다 훨씬 길어진다.
--
--  There are tools to reduce this overhead, namely monads, but we will not
--  discuss these in Software Foundations in Lean. Curious readers can
--  learn more about them from [Functional Programming in
--  Lean](https://lean-lang.org/functional_programming_in_lean/Monads/).
-- 모나드를 쓰면 이런 번거로움을 줄일 수 있지만 *Software Foundations in Lean*에서는 다루지 않는다.
-- 궁금하다면 [Functional Programming in Lean](https://lean-lang.org/functional_programming_in_lean/Monads/)을
-- 참고하자.
--
--  By contrast, partiality is no problem for the relational version of the
--  definition.
-- 관계 정의에서는 연산이 부분적이어도 문제가 없다.

inductive Aexp.EvalR : Aexp → Nat → Prop where
  | num (n : Nat) : EvalR (.num n) n
  | plus (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.plus a₁ a₂) (n₁ + n₂)
  | minus (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.minus a₁ a₂) (n₁ - n₂)
  | mult (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.mult a₁ a₂) (n₁ * n₂)
  | div (a₁ a₂ : Aexp) (n₁ n₂ n₃ : Nat)             -- NEW
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂)
      (hpos : n₂ > 0) (hdiv : n₂ * n₃ = n₁) :
      EvalR (.div a₁ a₂) n₃

--  Notice that there are some inputs (those with a divisor of 0) for which
--  this relation does not specify an output.
-- 나누는 수가 0인 입력에서는 이 관계가 출력 값을 지정하지 않는다는 점을 살펴보자.

end Slang.AevalRDivision

namespace Slang.AevalRExtended

--  As another example, suppose that we want to extend the arithmetic
--  operations by a nondeterministic number generator `any` that, when
--  evaluated, may yield any number. (This is not the same as making a
--  *probabilistic* choice among all numbers — we only say which results
--  are *possible*.)
-- 다른 예로 산술 연산에 비결정적 수 생성기 `any`를 추가해 보자. 이를 평가하면 어느 수나 결과로
-- 나올 수 있다. 모든 수 중 하나를 *확률적으로* 고른다는 뜻은 아니다. 어떤 결과들이 *가능한지*만
-- 정한다.

inductive Aexp where
  | any                            -- NEW
  | num (n : Nat)
  | plus (a₁ a₂ : Aexp)
  | minus (a₁ a₂ : Aexp)
  | mult (a₁ a₂ : Aexp)

--  Again, extending `Aexp.eval` would be tricky, since evaluation is now
--  *not* a deterministic function from expressions to numbers; but
--  extending the relation is no problem.
-- 이제 평가는 식에서 수로 가는 결정적 함수가 아니므로 `Aexp.eval`을 확장하기가 까다롭다. 관계를
-- 확장하는 것은 간단하다.

inductive Aexp.EvalR : Aexp → Nat → Prop where
  | any (n : Nat) : EvalR .any n                   -- NEW
  | num (n : Nat) : EvalR (.num n) n
  | plus (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.plus a₁ a₂) (n₁ + n₂)
  | minus (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.minus a₁ a₂) (n₁ - n₂)
  | mult (a₁ a₂ : Aexp) (n₁ n₂ : Nat)
      (h₁ : EvalR a₁ n₁) (h₂ : EvalR a₂ n₂) :
      EvalR (.mult a₁ a₂) (n₁ * n₂)

end Slang.AevalRExtended

--  At this point you may be wondering: which of these styles should I use
--  by default?
-- 그렇다면 보통은 어느 쪽 정의를 써야 할까?
--
--  Where the thing being defined is not easy to express as a function,
--  relational definitions are often simpler. When both styles are
--  workable, relational definitions can be more elegant and easier to
--  understand, and Lean generates useful inversion and induction
--  principles from them. On the other hand, functional definitions are
--  automatically deterministic and total — whereas, for a relation, we
--  must *prove* these if we need them — and we can use Lean's computation
--  mechanism to simplify them during proofs.
-- 함수로 표현하기 어려운 대상은 관계로 정의하면 대체로 단순하다. 두 방식이 모두 가능해도 관계
-- 정의가 더 간결하고 이해하기 쉬울 수 있으며, Lean이 유용한 역전 원리와 귀납 원리를 생성해 준다.
-- 반면 함수 정의는 자동으로 결정적이고 전역적이며 증명 중 Lean의 계산으로 단순화할 수 있다.
-- 관계에서는 결정성과 전역성이 필요할 때 각각 증명해야 한다.
--
--  In large developments it is common to give a definition in *both*
--  styles plus a lemma that the two coincide, allowing later proofs to
--  switch between points of view at will — exactly what we did above in
--  `Slang.Aexp.evalR_iff_eval` and `Slang.Bexp.evalR_iff_eval`.
-- 큰 개발에서는 두 방식으로 모두 정의하고 둘이 일치한다는 보조 정리를 증명해 나중에 관점을
-- 자유롭게 오가기도 한다. 위에서 한 `Slang.Aexp.evalR_iff_eval`과 `Slang.Bexp.evalR_iff_eval`가
-- 바로 그런 예다.

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC
