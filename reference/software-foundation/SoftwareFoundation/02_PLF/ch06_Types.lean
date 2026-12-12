-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import Lean.PrettyPrinter.Delaborator
import Lean.PrettyPrinter.Parenthesizer
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».ch05_Smallstep

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Types: Type Systems
-- # Types: 타입 체계

--  Our next major topic is *type systems* — static program analyses that
--  classify expressions according to the "shapes" of their results. We'll
--  begin with a typed version of the simplest imaginable language, to
--  introduce the basic ideas of types and typing rules and the fundamental
--  theorems about type systems: *type preservation* and *progress*. In the
--  next chapter we'll move on to the *simply typed lambda-calculus*, which
--  lives at the core of every modern functional programming language
--  (including Lean!).
-- 이제 식을 평가한 결과가 어떤 형태일지 정적으로 분류하는 타입 체계를 살펴본다. 먼저 아주 단순한
-- 언어에 타입을 도입해 타입과 타입 규칙이 무엇인지 알아보고, 타입 체계의 두 기본 정리인 타입
-- 보존과 진행성을 증명한다. 다음 장에서는 Lean을 비롯한 현대 함수형 언어의 바탕이 되는 단순 타입
-- 람다 계산을 살펴본다.

--  ## Typed Arithmetic Expressions
-- ## 타입이 있는 산술식

--  To motivate the discussion of type systems, let's begin as usual with a
--  tiny toy language. We want it to have the potential for programs to go
--  wrong because of runtime type errors, so we endow it with two kinds of
--  data — numbers and booleans — where not every operation is defined on
--  both types of data. For example, program terms like `5 + true` and
--  `if 42 then 0 else 1` use undefined operator/data-type combinations.
-- 타입 체계가 왜 필요한지 작은 예제 언어로 살펴보자. 실행 중에 타입 오류가 날 수 있도록 수와
-- 불리언을 넣고, 각 연산이 받을 수 있는 데이터의 종류를 제한한다. 예를 들어 이 언어에서는
-- `5 + true`나 `if 42 then 0 else 1`처럼 연산자가 지원하지 않는 종류의 값을 넘겼을 때의 동작을
-- 정의하지 않는다.
--
--  The language definition is completely routine.
-- 언어는 앞에서와 같은 방식으로 정의한다.

--  ### Syntax
-- ### 구문

--  Here is the syntax of program terms, informally:
-- 프로그램 항의 구문을 비형식적으로 쓰면 다음과 같다.

--  t ::= true
--      | false
--      | if t then t else t
--      | 0
--      | succ t
--      | pred t
--      | iszero t

--  And here it is formally:
-- 같은 구문을 형식적으로 정의해 보자.

namespace TM

inductive Tm where
  | tru
  | fls
  | ite (c t e : Tm)
  | zero
  | succ (t : Tm)
  | pred (t : Tm)
  | isZero (t : Tm)

--  #### Notation
-- #### 표기법

--  Writing terms as raw constructors (`.ite .fls .zero (.succ .zero)`)
--  gets unreadable quickly. We introduce a *concrete syntax* so that a
--  term can be written inside `<{ … }>` — for example
--  `<{ if false then 0 else succ 0 }>` — mirroring the informal grammar
--  above. A bare identifier is spliced as a Lean term (so a variable `t`
--  is written just `t`); `~e` escapes an arbitrary Lean expression, and
--  `( … )` groups.
-- 항을 생성자로만 쓰면 `.ite .fls .zero (.succ .zero)`처럼 금세 읽기 어려워진다. 앞에서 본 문법에
-- 맞춰 `<{ if false then 0 else succ 0 }>`처럼 쓸 수 있도록 `<{ … }>` 안의 구체 구문을 정의한다.
-- 식별자 하나는 그대로 Lean 항으로 끼워 넣으므로 변수 `t`는 그냥 `t`라고 쓰면 된다. 임의의 Lean
-- 식을 넣을 때는 `~e`, 묶을 때는 `( … )`를 쓴다.
--
--  You do not need to understand exactly how the declarations below work.
-- 아래 선언이 어떻게 동작하는지 세세히 알 필요는 없다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
--  Every object language in this volume is given its syntax the same way;
--  here is the pattern:
-- 표기법 구현에 관한 다음 설명은 건너뛰어도 된다. 이 책에 나오는 대상 언어는 모두 다음 방식으로
-- 구문을 정의한다.
--  - `declare_syntax_cat` adds a new non-terminal to Lean's grammar — here
--    `tm`, the terms of this chapter's language.
-- `declare_syntax_cat`으로 Lean 문법에 새 비단말 기호를 추가한다. 여기서는 이 장의 언어에 속하는
-- 항을 나타내는 `tm`이다.
--  - Each `syntax` directive declares one production of that non-terminal,
--    with annotations fixing precedence, and the last one declares the
--    `<{ … }>` brackets that let a `tm` appear where Lean expects a term.
-- 각 `syntax` 지시문은 이 비단말 기호의 생성 규칙 하나와 우선순위를 정한다. 마지막 지시문은 Lean
-- 항이 필요한 자리에 `tm`을 쓸 수 있게 하는 괄호 `<{ … }>`를 선언한다.
--  - `macro_rules` then translates the resulting syntax forms into the
--    corresponding constructors of `Tm`.
-- `macro_rules`는 이렇게 얻은 구문을 각각에 해당하는 `Tm` 생성자로 바꾼다.

declare_syntax_cat tm
-- The keyword atoms (`true`/`false`/`succ`/`pred`/`iszero`) are
-- parsed as bare identifiers and dispatched in the macro below,
-- rather than declared as reserved symbols.  Reserving them would
-- break ordinary Lean uses of `true`/`false` and clash with the
-- 키워드 `true`, `false`, `succ`, `pred`, `iszero`는 일반 식별자로 파싱한 뒤 아래 매크로에서
-- 구별한다. 예약 기호로 선언하면 Lean에서 평소처럼 `true`와 `false`를 쓸 수 없고 생성자나 분기
-- 이름 `succ`, `pred`와도 충돌한다.
-- constructor/case names `succ`, `pred`.
syntax:max num : tm
syntax:max ident : tm
syntax:75 ident ppHardSpace tm:76 : tm
syntax:max "(" tm ")" : tm
syntax:max "~" term:max : tm
syntax:50 "if " tm:51 " then " tm:51 " else " tm:51 : tm
syntax:max "<{ " tm " }>" : term

open Lean in
macro_rules
  | `(<{ $n:num }>) =>
      if n.getNat == 0 then `(Tm.zero)
      else Macro.throwErrorAt n
        "the only numeric literal in this language is 0"
  | `(<{ $x:ident }>) =>
      match x.getId.toString with
      | "true"  => `(Tm.tru)
      | "false" => `(Tm.fls)
      -- a bare identifier is a spliced Lean term (usually a variable)
-- 식별자 하나는 Lean 항(대개 변수)으로 끼워 넣는다.
      | _ => `($x)
  | `(<{ $f:ident $e:tm }>) =>
      match f.getId.toString with
      | "succ"   => `(Tm.succ <{ $e }>)
      | "pred"   => `(Tm.pred <{ $e }>)
      | "iszero" => `(Tm.isZero <{ $e }>)
      | _ => Macro.throwErrorAt f s!"unknown operator `{f.getId}`"
  | `(<{ ($e) }>) => `(<{ $e }>)
  | `(<{ ~$e }>) => pure e
  | `(<{ if $c then $t else $e }>) =>
      `(Tm.ite <{ $c }> <{ $t }> <{ $e }>)

--  A *delaborator* closes the loop: it walks a `Tm` value and rebuilds the
--  concrete syntax, so that terms appearing in goals, `#check`, and
--  `#eval` output print as `<{ … }>` rather than as a pile of
--  constructors. (Setting `pp.notation false` turns it off, revealing the
--  raw constructors.) A `Ty` prints as `Bool` or `Nat`.
-- 역정교화기(delaborator)는 목표나 `#check`, `#eval` 결과에 나오는 항을 생성자의 나열 대신
-- `<{ … }>`로 읽을 수 있도록 `Tm` 값을 순회해 구체 구문으로 되돌린다. `pp.notation false`를
-- 설정하면 원래 생성자가 보인다. `Ty`는 `Bool` 또는 `Nat`로 표시한다.

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer in
/-- Re-inserts parentheses in `tm` output according to the grammar's
precedences. -/
-- 문법의 우선순위에 맞게 `tm` 출력에 괄호를 다시 넣는다.
@[category_parenthesizer tm]
def tm.parenthesizer : CategoryParenthesizer | prec => do
  maybeParenthesize `tm true wrapParens prec <|
    parenthesizeCategoryCore `tm prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let pstx ← `(tm| ($(⟨stx⟩)))
    return pstx.raw.setInfo (SourceInfo.fromRef stx)

open Lean PrettyPrinter Delaborator SubExpr in
/-- Rebuild `tm` concrete syntax from a `Tm` term. -/
-- `Tm` 항에서 `tm`의 구체 구문을 복원한다.
partial def delabTmInner : DelabM (TSyntax `tm) := do
  let stx ←
    match_expr ← getExpr with
    | Tm.tru => `(tm| $(mkIdent `true):ident)
    | Tm.fls => `(tm| $(mkIdent `false):ident)
    | Tm.zero => `(tm| 0)
    | Tm.succ _ => do
        `(tm| $(mkIdent `succ):ident $(← withAppArg delabTmInner))
    | Tm.pred _ => do
        `(tm| $(mkIdent `pred):ident $(← withAppArg delabTmInner))
    | Tm.isZero _ => do
        `(tm| $(mkIdent `iszero):ident $(← withAppArg delabTmInner))
    | Tm.ite _ _ _ => do
        let c ← withAppFn <| withAppFn <| withAppArg delabTmInner
        let t ← withAppFn <| withAppArg delabTmInner
        let e ← withAppArg delabTmInner
        `(tm| if $c then $t else $e)
    | _ => do
        -- A bare variable prints without the `~` escape; anything
        -- else keeps it.
-- 변수 하나는 이스케이프 기호 `~` 없이 출력하고, 그 밖의 항에는 기호를 남긴다.
        match ← delab with
        | `($i:ident) => `(tm| $i:ident)
        | e => `(tm| ~$e)
  (⟨·⟩) <$> annotateTermInfo ⟨stx.raw⟩

open Lean PrettyPrinter Delaborator SubExpr in
-- The keys are the constants' full names: `Tm` lives in namespace
-- `TM`, and the `delab` attribute does not resolve its argument
-- against the current namespace.
-- 키에는 상수의 전체 이름을 쓴다. `Tm`이 `TM` 이름공간 안에 있고, `delab` 속성은 인자의 이름을
-- 찾을 때 현재 이름공간을 고려하지 않기 때문이다.
@[delab app.TM.Tm.tru, delab app.TM.Tm.fls, delab app.TM.Tm.zero,
  delab app.TM.Tm.succ, delab app.TM.Tm.pred, delab app.TM.Tm.isZero,
  delab app.TM.Tm.ite]
partial def delabTm : Delab := whenPPOption getPPNotation do
  guard <| match_expr ← getExpr with
    | Tm.tru => true | Tm.fls => true | Tm.zero => true
    | Tm.succ _ => true | Tm.pred _ => true | Tm.isZero _ => true
    | Tm.ite _ _ _ => true | _ => false
  match ← delabTmInner with
  | `(tm| ~$e) => pure e
  | e => `(<{ $e }>)
--  END DETAILS
-- 세부 설명 끝

--  #### Values
-- #### 값

--  *Values* are `true`, `false`, and numeric values (`0`, and `succ` of a
--  numeric value).
-- 값은 `true`, `false` 또는 수 값이다. 수 값은 `0`이거나 다른 수 값에 `succ`를 적용한 것이다.

inductive Tm.IsBValue : Tm → Prop where
  | tru : Tm.IsBValue <{ true }>
  | fls : Tm.IsBValue <{ false }>

inductive Tm.IsNValue : Tm → Prop where
  | zero : Tm.IsNValue <{ 0 }>
  | succ (t : Tm) (h : Tm.IsNValue t) : Tm.IsNValue <{ succ t }>

def Tm.IsValue (t : Tm) : Prop := Tm.IsBValue t ∨ Tm.IsNValue t

--  ### Operational Semantics
-- ### 연산 의미론

--  Here is the single-step relation, informally.
-- 한 단계 평가 관계를 비형식적으로 쓰면 다음과 같다.
--
--               ----------------------------           (ifTrue)
--               if true then t₁ else t₂ ⟶ t₁
--
--              -----------------------------           (ifFalse)
--              if false then t₁ else t₂ ⟶ t₂
--
--                         t₁ ⟶ t₁'
--      ----------------------------------------------  (ifStep)
--      if t₁ then t₂ else t₃ ⟶ if t₁' then t₂ else t₃
--
--                         t₁ ⟶ t₁'
--                    ------------------                (succStep)
--                    succ t₁ ⟶ succ t₁'
--
--                        ----------                    (predZero)
--                        pred 0 ⟶ 0
--
--                       IsNValue v
--                    -----------------                 (predSucc)
--                    pred (succ v) ⟶ v
--
--                         t₁ ⟶ t₁'
--                    ------------------                (predStep)
--                    pred t₁ ⟶ pred t₁'
--
--                     ---------------                  (isZeroZero)
--                     iszero 0 ⟶ true
--
--                       IsNValue v
--                 -----------------------              (isZeroSucc)
--                 iszero (succ v) ⟶ false
--
--                         t₁ ⟶ t₁'
--                  ----------------------              (isZeroStep)
--                  iszero t₁ ⟶ iszero t₁'
--
--  The formal rules are below. We are defining them differently than we
--  have previously: We are using the relation's own notation (`⟶`) inside
--  the constructors. We achieve this by defining `Tm.Step` within a
--  `section`, and within that section using `set_option hygiene false` on
--  `⟶` so that the constructors read in this syntax; after the `section`
--  closes, we use a `scoped notation` as we have done before.
-- 아래 형식 규칙에서는 이전과 달리 생성자 안에서도 관계 자체의 표기 `⟶`를 쓴다. 이를 위해
-- `section` 안에서 `Tm.Step`을 정의하고, 그 안에서 `⟶`에 `set_option hygiene false`를 적용해
-- 생성자가 이 표기법을 쓰게 한다. `section`이 끝나면 앞에서처럼 `scoped notation`을 선언한다.

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Tm.Step t t'
inductive Tm.Step : Tm → Tm → Prop where
  | ifTrue {t₁ t₂ : Tm} : <{ if true then t₁ else t₂ }> ⟶ t₁
  | ifFalse {t₁ t₂ : Tm} : <{ if false then t₁ else t₂ }> ⟶ t₂
  | ifStep {c c' t₂ t₃ : Tm} (h : c ⟶ c') :
      <{ if c then t₂ else t₃ }> ⟶ <{ if c' then t₂ else t₃ }>
  | succStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ succ t₁ }> ⟶ <{ succ t₁' }>
  | predZero : <{ pred 0 }> ⟶ <{ 0 }>
  | predSucc {v : Tm} (hv : Tm.IsNValue v) : <{ pred (succ v) }> ⟶ v
  | predStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ pred t₁ }> ⟶ <{ pred t₁' }>
  | isZeroZero : <{ iszero 0 }> ⟶ <{ true }>
  | isZeroSucc {v : Tm} (hv : Tm.IsNValue v) :
      <{ iszero (succ v) }> ⟶ <{ false }>
  | isZeroStep {t₁ t₁' : Tm} (h : t₁ ⟶ t₁') :
      <{ iszero t₁ }> ⟶ <{ iszero t₁' }>
end

scoped notation:40 t:41 " ⟶ " t':41 => Tm.Step t t'

--  The `Tm.IsNValue` premises in `predSucc` and `isZeroSucc` are needed
--  for determinism (this will be proved in an optional exercise below).
-- `predSucc`와 `isZeroSucc`에서 `Tm.IsNValue`를 전제로 두어야 평가가 결정적이다. 아래 선택
-- 연습문제에서 증명한다.
--
--  Notice that the `Tm.Step` relation doesn't care about whether the
--  expression being stepped makes global sense — it just checks that the
--  operation in the *next* reduction step is being applied to the right
--  kinds of operands. For example, the term `succ true` cannot take a
--  step, but the almost as obviously nonsensical term
-- `Tm.Step`은 식 전체가 의미 있는지 검사하지 않는다. 다음 축약 단계에서 수행할 연산이 올바른
-- 종류의 피연산자를 받는지만 확인한다. 예를 들어 `succ true`는 한 단계도 진행할 수 없지만, 얼핏
-- 보아도 비슷하게 앞뒤가 맞지 않는 다음 항은

--  succ (if true then true else true)

--  can take a step (once, before becoming stuck).
-- 한 단계를 진행한 뒤에야 막힌다.

--  ### Normal Forms and Values
-- ### 정규형과 값

--  The first interesting thing to notice about this `Tm.Step` relation is
--  that the strong progress theorem from the Smallstep chapter fails here.
--  That is, there are terms that are normal forms (they can't take a step)
--  but not values (they are not included in our definition of possible
--  "results of reduction").
-- `Tm.Step`을 보면 Smallstep 장의 강한 진행성 정리가 여기서는 성립하지 않는다. 더는 평가할 수 없어
-- 정규형이지만, 가능한 평가 결과로 정의한 값에는 속하지 않는 항이 있다.
--
--  Such terms are *stuck*.
-- 이런 항을 막힌 항이라고 한다.

def Tm.IsNormalForm (t : Tm) : Prop := _root_.IsNormalForm Tm.Step t

def Tm.IsStuck (t : Tm) : Prop := Tm.IsNormalForm t ∧ ¬ Tm.IsValue t

--  ### Exercise (2 stars): some_term_is_stuck ⭐⭐
-- ### 연습문제 some_term_is_stuck (별 2개)

theorem some_term_is_stuck : ∃ t, Tm.IsStuck t := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  However, although values and normal forms are *not* the same in this
--  language, the set of values is a subset of the set of normal forms.
-- 이 언어에서 값과 정규형이 완전히 일치하지는 않아도, 값의 집합은 정규형 집합의 부분집합이다.
--
--  This is important because it shows we did not accidentally define
--  things so that some value could still take a step.
-- 따라서 정의를 잘못해서 값을 한 단계 더 평가할 수 있는 경우는 없다.

theorem nvalue_is_nf (t : Tm)
    (h : Tm.IsNValue t) : Tm.IsNormalForm t := by
  induction h with
  | zero => intro hc; obtain ⟨t', hstp⟩ := hc; inversion hstp
  | succ t₀ hn₀ ih =>
      intro hc; obtain ⟨t', hstp⟩ := hc
      inversion hstp with
      | succStep t₁' h => apply ih; exists t₁'

--  ### Exercise (3 stars): value_is_nf ⭐⭐⭐
-- ### 연습문제 value_is_nf (별 3개)

--  (Hint: You will reach a point in this proof where you need to use an
--  induction to reason about a term that is known to be a numeric value.
--  This induction can be performed either over the term itself or over the
--  evidence that it is a numeric value. The proof goes through in either
--  case, but you will find that one way is quite a bit shorter than the
--  other. For the sake of the exercise, try to complete the proof both
--  ways.)
-- 힌트. 증명 도중 어떤 항이 수 값이라는 사실을 가지고 귀납법을 써야 한다. 항 자체에 대한 귀납법과
-- 그 항이 수 값이라는 증거에 대한 귀납법 모두 가능하지만, 한쪽 증명이 훨씬 짧다. 연습 삼아 두
-- 방법을 모두 시도해 보자.

theorem value_is_nf (t : Tm)
    (h : Tm.IsValue t) : Tm.IsNormalForm t := by
  sorry

--  The "other way" mentioned in the hint proves the same fact by induction
--  on the term itself rather than on the evidence that it is a numeric
--  value. It goes through, but is a bit longer than the `nvalue_is_nf`
--  route above.
-- 힌트에서 말한 다른 방법은 항이 수 값이라는 증거 대신 항 자체에 귀납법을 적용한다. 같은 사실을
-- 증명하지만 위의 `nvalue_is_nf`를 이용하는 방법보다 조금 길다.

theorem value_is_nf' (t : Tm)
    (h : Tm.IsValue t) : Tm.IsNormalForm t := by
  sorry

--  ### Exercise (3 stars): step_deterministic (Optional) ⭐⭐⭐
-- ### 연습문제 step_deterministic (별 3개 · 선택)

--  Use `value_is_nf` (here, `nvalue_is_nf`) to show that the `Tm.Step`
--  relation is also deterministic.
-- `value_is_nf`(여기서는 `nvalue_is_nf`)를 이용해 `Tm.Step` 관계도 결정적임을 보이자.

theorem step_deterministic : Deterministic Tm.Step := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  Is the following term stuck?
-- 다음 항은 막혀 있는가?

--  iszero (if true then (succ 0) else 0)

--  (A) Yes (B) No
-- (A) 그렇다 (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one? Is it stuck?
-- 이 항은 어떤가? 막혀 있는가?

--  if (succ 0) then true else false

--  (A) Yes (B) No
-- (A) 그렇다 (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one? Is it stuck?
-- 이 항은 어떤가? 막혀 있는가?

--  succ (succ 0)

--  (A) Yes (B) No
-- (A) 그렇다 (B) 아니다

--   ----------------------------------------

--  _Quiz:_

--  What about this one? Is it stuck?
-- 이 항은 어떤가? 막혀 있는가?

--  succ (if true then true else true)

--  (A) Yes (B) No
-- (A) 그렇다 (B) 아니다
--
--  (Hint: Notice that the `Tm.Step` relation doesn't care about whether
--  the expression being stepped makes global sense — it just checks that
--  the operation in the *next* reduction step is being applied to the
--  right kinds of operands.)
-- 힌트. `Tm.Step`은 식 전체가 의미 있는지 따지지 않고, 바로 다음 축약 단계의 연산이 올바른 종류의
-- 피연산자를 받는지만 확인한다.

--   ----------------------------------------

--  *Optional aside, good practice with step relations but tangential to
--  the main development.* We define an alternate step relation `⇢` and a
--  step *function* for it.
-- *선택 학습: 한 단계 평가 관계를 연습하기에 좋지만 이 장의 주된 논의와는 별개다.* 기존 규칙을
-- 바꾼 평가 관계 `⇢`와 그 관계에 대응하는 한 단계 평가 *함수*를 정의한다.
--
--  Suppose we define an alternate single-step relation, written `t ⇢ t'`,
--  that *drops* the `Tm.IsNValue` premise from the `predSucc` and
--  `isZeroSucc` rules — so `pred (succ t)` and `iszero (succ t)` may step
--  even when `t` is not a numeric value. (It is built with exactly the
--  same notation setup as `Tm.Step`; note `predSucc`/`isZeroSucc` no
--  longer take a premise.)
-- `predSucc`와 `isZeroSucc`에서 `Tm.IsNValue` 전제를 뺀 한 단계 평가 관계를 `t ⇢ t'`라고 쓰자.
-- 그러면 `t`가 수 값이 아니어도 `pred (succ t)`와 `iszero (succ t)`를 평가할 수 있다. 표기법은
-- `Tm.Step`과 같은 방식으로 정의하지만, 이제 두 규칙은 전제를 받지 않는다.

section
set_option hygiene false in
local notation:40 t:41 " ⇢ " t':41 => Tm.AltStep t t'
inductive Tm.AltStep : Tm → Tm → Prop where
  | ifTrue {t₁ t₂ : Tm} : <{ if true then t₁ else t₂ }> ⇢ t₁
  | ifFalse {t₁ t₂ : Tm} : <{ if false then t₁ else t₂ }> ⇢ t₂
  | ifStep {t₁ t₁' t₂ t₃ : Tm} : t₁ ⇢ t₁' →
      <{ if t₁ then t₂ else t₃ }> ⇢ <{ if t₁' then t₂ else t₃ }>
  | succStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' → <{ succ t₁ }> ⇢ <{ succ t₁' }>
  | predZero : <{ pred 0 }> ⇢ <{ 0 }>
  | predSucc {t₁ : Tm} : <{ pred (succ t₁) }> ⇢ t₁
  | predStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' → <{ pred t₁ }> ⇢ <{ pred t₁' }>
  | isZeroZero : <{ iszero 0 }> ⇢ <{ true }>
  | isZeroSucc {t₁ : Tm} : <{ iszero (succ t₁) }> ⇢ <{ false }>
  | isZeroStep {t₁ t₁' : Tm} : t₁ ⇢ t₁' →
      <{ iszero t₁ }> ⇢ <{ iszero t₁' }>
end

scoped notation:40 t:41 " ⇢ " t':41 => Tm.AltStep t t'

--  Some questions about this relation (answers inline):
-- 이 관계에 관한 몇 가지 질문과 답을 살펴보자.
--  - Is `⇢` deterministic (`∀ t t' t'', t ⇢ t' → t ⇢ t'' → t' = t''`)?
-- `⇢`는 결정적인가? 즉, `∀ t t' t'', t ⇢ t' → t ⇢ t'' → t' = t''`인가?
--
--    No: `pred (succ (pred 0))` steps to both `pred 0` (by `predSucc`) and
--    `pred (succ 0)` (by `predStep`, since `pred 0 ⇢ 0`).
-- 아니다. `pred (succ (pred 0))`에 `predSucc`를 적용하면 `pred 0`이 된다. 한편 `pred 0 ⇢ 0`이므로
-- `predStep`을 적용하면 `pred (succ 0)`도 된다.
--
--  - Is every `Tm.Step` normal form also a `⇢` normal form?
-- 모든 `Tm.Step` 정규형은 `⇢`의 정규형인가?
--
--    No: `pred (succ true)` is stuck for `Tm.Step` but steps under `⇢` (to
--    `true`, by `predSucc`, now that the `Tm.IsNValue` premise is gone).
-- 아니다. `pred (succ true)`는 `Tm.Step`에서 막힌다. 반면 `⇢`의 `predSucc`에는 `Tm.IsNValue`
-- 전제가 없으므로 `true`로 진행한다.
--
--  - Is every `⇢` normal form also a `Tm.Step` normal form?
-- 모든 `⇢` 정규형은 `Tm.Step`의 정규형인가?
--
--    Yes — `Tm.Step` is a subrelation of `⇢`, so anything stuck for `⇢` is
--    stuck for `Tm.Step`.
-- 그렇다. `Tm.Step`은 `⇢`의 부분 관계이므로 `⇢`에서 더 진행할 수 없는 항은 `Tm.Step`에서도 진행할
-- 수 없다.
--
--  - Is every value reachable by `Tm.Step` (in many steps) also reachable
--    by `⇢` (in many steps)?
-- `Tm.Step`을 여러 번 적용해서 도달할 수 있는 값에는 `⇢`를 여러 번 적용해서도 도달할 수 있는가?
--
--    Yes, for the same subrelation reason.
-- 그렇다. 앞에서 본 부분 관계의 성질 때문이다.
--
--  - Conversely?
-- 그 역도 성립하는가?
--
--    No: `iszero (succ true)` reaches the value `false` under `⇢` but is
--    stuck under `Tm.Step`.
-- 아니다. `iszero (succ true)`는 `⇢`에서 값 `false`에 도달하지만 `Tm.Step`에서는 막힌다.
--
--  A *functional* version computes a single `⇢` step of a term, returning
--  `none` when the term is a `⇢` normal form. This is a nice chance to see
--  a step *function*, which the chapter otherwise gives only as a
--  relation:
-- 함수로도 항을 `⇢`에 따라 한 단계 평가할 수 있다. 항이 `⇢`의 정규형이면 `none`을 반환한다. 이
-- 장에서 줄곧 관계로 다뤘던 한 단계 평가를 함수로 살펴볼 기회다.

def alt_simplify_step (t : Tm) : Option Tm :=
  match t with
  | <{ if t₁ then t₂ else t₃ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ if t₁' then t₂ else t₃ }>
      | none =>
        match t₁ with
        | <{ true }>  => some t₂
        | <{ false }> => some t₃
        | _           => none
  | <{ succ t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ succ t₁' }>
      | none     => none
  | <{ pred t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ pred t₁' }>
      | none =>
        match t₁ with
        | <{ 0 }>       => some <{ 0 }>
        | <{ succ t₂ }> => some t₂
        | _             => none
  | <{ iszero t₁ }> =>
      match alt_simplify_step t₁ with
      | some t₁' => some <{ iszero t₁' }>
      | none =>
        match t₁ with
        | <{ 0 }>       => some <{ true }>
        | <{ succ t₂ }> => some <{ false }>
        | _             => none
  | _ => none

-- `pred (succ true)` steps under `⇢` (the dropped `IsNValue` premise)
-- even though it is stuck under `Tm.Step`:
-- `pred (succ true)`는 `Tm.Step`에서 막히지만 `IsNValue` 전제를 없앤 `⇢`에서는 한 단계 진행한다.
example :
    alt_simplify_step <{ pred (succ true) }> = some <{ true }> := by
  rfl
example :
    alt_simplify_step <{ if true then 0 else succ 0 }> =
      some <{ 0 }> := by
  rfl
example : alt_simplify_step <{ 0 }> = none := by rfl

--  ### Typing
-- ### 타입 부여

--  The next critical observation is that, although this language has stuck
--  terms, they are always nonsensical, mixing booleans and numbers in a
--  way that we don't even *want* to have a meaning. We can easily exclude
--  such ill-typed terms by defining a *typing relation* that relates terms
--  to the types (either numeric or boolean) of their final results.
-- 이 언어에서 막히는 항을 보면 불리언과 수를 애초에 의미를 부여하고 싶지 않은 방식으로 섞어 쓰고
-- 있다. 항과 최종 결과의 타입(수 또는 불리언)을 연결하는 타입 관계를 정의하면 이런 항을 걸러낼 수
-- 있다.
--
--  The *typing relation* `⊢ t ⦂ τ` relates terms to the types of their
--  results. In informal notation it is often written `⊢ t ⦂ τ` and
--  pronounced "`t` has type `τ`." The `⊢` symbol is called a "turnstile."
--  The `⦂` between the term and its type is a dedicated type-colon glyph
--  (distinct from an ordinary `:`); in the editor you enter it with the
--  Lean input abbreviation `\tc` followed by a space. Below, we're going
--  to see richer typing relations where one or more additional "context"
--  arguments are written to the left of the turnstile. For the moment, the
--  context is always empty.
-- 타입 관계 `⊢ t ⦂ τ`는 항과 그 결과의 타입을 연결한다. 비형식적으로는 `⊢ t ⦂ τ`라고 쓰고 “`t`의
-- 타입은 `τ`이다”라고 읽는다. `⊢`는 턴스타일(turnstile)이라 부른다. 항과 타입 사이의 `⦂`는 일반
-- 콜론 `:`과 다른 기호다. 편집기에서 Lean 입력 약어 `\tc` 뒤에 공백을 입력하면 된다. 뒤에서는
-- 턴스타일 왼쪽에 문맥을 하나 이상 적는 타입 관계도 본다. 지금은 문맥이 항상 비어 있다.
--
--             -------------         (tru)
--             ⊢ true ⦂ Bool
--
--            --------------         (fls)
--            ⊢ false ⦂ Bool
--
--              ⊢ t₁ ⦂ Bool
--               ⊢ t₂ ⦂ τ
--               ⊢ t₃ ⦂ τ
--      ---------------------------  (ite)
--      ⊢ if t₁ then t₂ else t₃ ⦂ τ
--
--               ---------           (zero)
--               ⊢ 0 ⦂ Nat
--
--              ⊢ t₁ ⦂ Nat
--            ---------------        (succ)
--            ⊢ succ t₁ ⦂ Nat
--
--              ⊢ t₁ ⦂ Nat
--            ---------------        (pred)
--            ⊢ pred t₁ ⦂ Nat
--
--              ⊢ t₁ ⦂ Nat
--          ------------------       (isZero)
--          ⊢ iszero t₁ ⦂ Bool
--
--  Here are the formal rules.
-- 형식 규칙은 다음과 같다.
--
--  The typing judgment is written `<{ ⊢ t ⦂ T }>`: the whole judgment is
--  wrapped in `<{ … }>`, the term is in the object grammar (bare
--  variables, no inner `<{ }>`) and the type written as `Bool`/`Nat` (a
--  type variable is spliced, `~T` escapes to a Lean `Ty`). As with
--  `Tm.Step`, we define the relation using its own notation. The detailed
--  definition of the notation is folded into the box below.
-- 타입 판단은 `<{ ⊢ t ⦂ T }>`처럼 전체를 `<{ … }>`로 감싼다. 항은 대상 언어 문법으로 쓰므로 변수
-- 앞에 별도 표시나 안쪽 `<{ }>`가 필요 없다. 타입은 `Bool`이나 `Nat`로 쓰고, 타입 변수는 그대로
-- 끼워 넣으며 `~T`로 Lean의 `Ty`를 쓸 수 있다. `Tm.Step`과 마찬가지로 타입 관계를 정의할 때도 그
-- 관계의 표기법을 쓴다. 표기법의 세부 정의는 아래 상자에 있다.

inductive Ty where
  | bool
  | nat

syntax:max "<{ " "⊢ " tm " ⦂ " ident " }>" : term
syntax:max "<{ " "⊢ " tm " ⦂ " "~" term:max " }>" : term

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: typing relation)
--  The notation is defined inside a `section` with
--  `set_option hygiene false` so the bare name `Tm.HasType` in the
--  expansion resolves to the relation being defined; after the `section`
--  we re-declare the same rules hygienically for real use. Unlike `⟶`, the
--  judgment builds on the custom `tm` syntactic category, so it must use
--  `syntax`/`macro_rules` rather than `notation` — which is why it still
--  needs the `app_unexpander` to print the judgment back.
-- 선택 사항인 표기법 구현 설명이다. `section` 안에서 `set_option hygiene false`로 표기법을
-- 정의하면 매크로가 만들어 낸 이름 `Tm.HasType`이 지금 정의하는 관계를 가리킨다. 구역을 닫은
-- 뒤에는 실제로 사용할 수 있도록 위생적 매크로 규칙을 다시 선언한다. `⟶`와 달리 이 판단은 사용자
-- 정의 구문 범주 `tm`에 의존하므로 `notation` 대신 `syntax`와 `macro_rules`를 써야 한다. 판단을
-- 원래 표기로 출력하려면 `app_unexpander`도 필요하다.

section
set_option hygiene false in
local macro_rules
  | `(<{ ⊢ $t ⦂ $T:ident }>) =>
      match T.getId.toString with
      | "Bool" => `(Tm.HasType <{ $t }> Ty.bool)
      | "Nat"  => `(Tm.HasType <{ $t }> Ty.nat)
      | _      => `(Tm.HasType <{ $t }> $T)
  | `(<{ ⊢ $t ⦂ ~$T }>) => `(Tm.HasType <{ $t }> $T)
--  END DETAILS
-- 세부 설명 끝

-- The actual definition, written in the notation above.
-- 위 표기법을 사용한 실제 정의다.
inductive Tm.HasType : Tm → Ty → Prop where
  | tru : <{ ⊢ true ⦂ Bool }>
  | fls : <{ ⊢ false ⦂ Bool }>
  | ite {t₁ t₂ t₃ : Tm} {τ : Ty}
      (h₁ : <{ ⊢ t₁ ⦂ Bool }>)
      (h₂ : <{ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ ⊢ t₃ ⦂ τ }>) :
      <{ ⊢ if t₁ then t₂ else t₃ ⦂ τ }>
  | zero : <{ ⊢ 0 ⦂ Nat }>
  | succ {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ succ t₁ ⦂ Nat }>
  | pred {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ pred t₁ ⦂ Nat }>
  | isZero {t₁ : Tm} (h : <{ ⊢ t₁ ⦂ Nat }>) : <{ ⊢ iszero t₁ ⦂ Bool }>

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: typing relation)
-- The same rules repeated with hygiene enabled, for use after the
-- section.
-- 선택 사항인 타입 관계 표기법 구현이다. 구역 밖에서 사용할 수 있도록 매크로 위생을 켜고 같은
-- 규칙을 다시 선언한다.
macro_rules
  | `(<{ ⊢ $t ⦂ $T:ident }>) =>
      match T.getId.toString with
      | "Bool" => `(Tm.HasType <{ $t }> Ty.bool)
      | "Nat"  => `(Tm.HasType <{ $t }> Ty.nat)
      | _      => `(Tm.HasType <{ $t }> $T)
  | `(<{ ⊢ $t ⦂ ~$T }>) => `(Tm.HasType <{ $t }> $T)

-- Print `Tm.HasType`/`Ty` values back as `<{ ⊢ … ⦂ … }>` notation:
-- `delabTy`
open Lean PrettyPrinter Delaborator SubExpr in
@[delab app.TM.Ty.bool, delab app.TM.Ty.nat]
def delabTy : Delab := whenPPOption getPPNotation do
  match_expr ← getExpr with
  | Ty.bool => `($(mkIdent `Bool):ident)
  | Ty.nat  => `($(mkIdent `Nat):ident)
  | _ => failure

@[app_unexpander Tm.HasType]
def Tm.HasType.unexpand : Lean.PrettyPrinter.Unexpander
  | `($_ <{ $t }> $T:ident) => `(<{ ⊢ $t ⦂ $T }>)
  | `($_ $t:ident $T:ident)  => `(<{ ⊢ $(⟨t.raw⟩) ⦂ $T }>)
  | `($_ $t $T)              => `(<{ ⊢ ~$t ⦂ ~$T }>)
  | _ => throw ()
end
--  END DETAILS
-- 세부 설명 끝

example : <{ ⊢ if false then 0 else succ 0 ⦂ Nat }> := by
  exact .ite .fls .zero (.succ .zero)

--  It's important to realize that the typing relation is a *conservative*
--  (or *static*) approximation: it does not consider what happens when the
--  term is reduced — in particular, it does not calculate the type of its
--  normal form.
-- 타입 관계는 보수적인 정적 근사라는 점에 주목하자. 항을 실제로 축약하는 과정은 살펴보지 않으므로,
-- 특히 정규형이 무엇인지 구해서 그 타입을 계산하지 않는다.

example : ¬ <{ ⊢ if false then 0 else true ⦂ Bool }> := by
  intro hc; inversion hc with | ite h₁ h₂ h₃ => inversion h₂

example :
    ¬ <{ ⊢ if iszero (succ 0) then succ false else true ⦂ Bool }> :=
  by intro hc; inversion hc with | ite h₁ h₂ h₃ => inversion h₂

--  ### Exercise (1 star): succ_hastype_nat__hastype_nat (Optional) ⭐
-- ### 연습문제 succ_hastype_nat__hastype_nat (별 1개 · 선택)

example (t : Tm) (h : <{ ⊢ succ t ⦂ Nat }>) : <{ ⊢ t ⦂ Nat }> := by
  sorry

--  ### Canonical Forms
-- ### 표준형

--  The following two lemmas capture the fundamental fact that the
--  definitions of boolean and numeric values agree with the typing
--  relation: a well-typed value of type `Bool` is a boolean value, and of
--  type `Nat` a numeric value.
-- 다음 두 보조정리는 불리언 값과 수 값의 정의가 타입 관계와 일치함을 보여 준다. 타입이 올바른 값
-- 가운데 타입이 `Bool`인 것은 불리언 값이고 `Nat`인 것은 수 값이다.

theorem bool_canonical (t : Tm) (hT : <{ ⊢ t ⦂ Bool }>)
    (hv : Tm.IsValue t) : Tm.IsBValue t := by
  inversion hv with
  | inl hb => exact hb
  | inr hn => cases hn with
    | zero => inversion hT
    | succ t₀ h => inversion hT

theorem nat_canonical (t : Tm) (hT : <{ ⊢ t ⦂ Nat }>)
    (hv : Tm.IsValue t) : Tm.IsNValue t := by
  cases hv with
  | inl hb => inversion hb <;> inversion hT
  | inr hn => exact hn

--  ### Progress
-- ### 진행성

--  The typing relation enjoys two critical properties.
-- 타입 관계에는 중요한 성질 두 가지가 있다.
--
--  The first is that well-typed normal forms are not stuck — or
--  conversely, if a term is well typed, then either it is a value or it
--  can take at least one step. We call this *progress*.
-- 첫째, 타입이 올바른 정규형은 막히지 않는다. 같은 뜻으로, 타입이 올바른 항은 이미 값이거나 적어도
-- 한 단계는 평가할 수 있다. 이를 진행성이라고 한다.

--  ### Exercise (3 stars): finish_progress ⭐⭐⭐
-- ### 연습문제 finish_progress (별 3개)

--  Complete the formal proof of the `progress` property. (Make sure you
--  understand the parts we've given of the informal proof in the following
--  exercise before starting — this will save you a lot of time.)
-- `progress`의 형식 증명을 완성하자. 먼저 다음 연습문제의 비형식적 증명에서 이미 주어진 부분을
-- 이해해 두면 시간을 많이 아낄 수 있다.

theorem progress (t : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>) :
    Tm.IsValue t ∨ ∃ t', t ⟶ t' := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  What is the relation between the *progress* property defined here and
--  the *strong progress* from the Smallstep chapter?
-- 여기서 정의한 진행성과 Smallstep 장의 강한 진행성은 어떤 관계인가?
--
--  (A) No difference — they mean the same thing
-- (A) 둘은 같은 뜻이다.
--
--  (B) Progress implies strong progress
-- (B) 진행성이 강한 진행성을 함의한다.
--
--  (C) Strong progress implies progress
-- (C) 강한 진행성이 진행성을 함의한다.
--
--  (D) No relationship
-- (D) 아무 관계가 없다.
--
--  (E) Dunno
-- (E) 모르겠다.

--   ----------------------------------------

--  ### Exercise (3 stars): finish_progress_informal (Advanced, Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제 finish_progress_informal (별 3개 · 심화 · 선택 · 수동 채점)

--  Complete the corresponding informal proof.
-- 이에 대응하는 비형식적 증명을 완성하자.
--
--  *Theorem*: If `⊢ t ⦂ T`, then either `t` is a value or else `t ⟶ t'`
--  for some `t'`.
-- 정리. `⊢ t ⦂ T`이면 `t`는 값이거나 어떤 `t'`에 대해 `t ⟶ t'`이다.
--
--  *Proof*: By induction on a derivation of `⊢ t ⦂ T`.
-- 증명. `⊢ t ⦂ T`의 유도에 귀납법을 적용한다.
--  - If the last rule in the derivation is `ite`, then
--    `t = if t₁ then t₂
--        else t₃`, with `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T` and
--    `⊢ t₃ ⦂ T`. By the IH, either `t₁` is a value or else `t₁` can step
--    to some `t₁'`.
-- 유도의 마지막 규칙이 `ite`라면 `t = if t₁ then t₂ else t₃`이고 `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T`,
-- `⊢ t₃ ⦂ T`이다. 귀납 가설에 따라 `t₁`은 값이거나 어떤 `t₁'`로 한 단계 진행한다.
--    - If `t₁` is a value, then by the canonical forms lemmas and the fact
--      that `⊢ t₁ ⦂ Bool` we have that `t₁` is a boolean value
--      (`Tm.IsBValue`) — i.e., it is either `true` or `false`. If
--      `t₁ = true`, then `t` steps to `t₂` by `ifTrue`, while if
--      `t₁ = false`, then `t` steps to `t₃` by `ifFalse`. Either way, `t`
--      can step, which is what we wanted to show.
-- `t₁`이 값이라면 표준형 보조정리와 `⊢ t₁ ⦂ Bool`에 따라 불리언 값(`Tm.IsBValue`)이다. 따라서
-- `true`이거나 `false`이다. `t₁ = true`이면 `ifTrue`에 따라 `t`가 `t₂`로, `t₁ = false`이면
-- `ifFalse`에 따라 `t₃`로 진행한다. 어느 쪽이든 보이려던 대로 `t`가 한 단계 진행한다.
--    - If `t₁` itself can take a step, then, by `ifStep`, so can `t`.
-- `t₁`이 한 단계 진행할 수 있다면 `ifStep`에 따라 `t`도 진행할 수 있다.

--  (End of exercise)
-- (연습문제 끝)

--  This theorem is more interesting than the strong progress theorem that
--  we saw in the Smallstep chapter, where *all* normal forms were values.
--  Here a term can be stuck, but only if it is ill typed.
-- Smallstep 장의 강한 진행성 정리에서는 모든 정규형이 값이었다. 이 언어에는 막힌 항도 있지만,
-- 타입이 올바르지 않을 때만 막힌다는 점에서 이번 정리가 더 흥미롭다.

--   ----------------------------------------

--  _Quiz:_

--  Quick review: in the language defined at the start of this chapter...
-- 잠시 복습해 보자. 이 장 처음에 정의한 언어에서 다음 주장은 참인가?
--  - Every well-typed normal form is a value.
-- 타입이 올바른 모든 정규형은 값이다.
--
--  (A) True (B) False
-- (A) 참 (B) 거짓

--   ----------------------------------------

--  _Quiz:_

--  In this language...
-- 이 언어에서 다음 주장은 참인가?
--  - Every value is a normal form.
-- 모든 값은 정규형이다.
--
--  (A) True (B) False
-- (A) 참 (B) 거짓

--   ----------------------------------------

--  _Quiz:_

--  In this language...
-- 이 언어에서 다음 주장은 참인가?
--  - The single-step reduction relation is a partial function (i.e., it is
--    deterministic).
-- 한 단계 축약 관계는 부분 함수이다. 즉, 결정적이다.
--
--  (A) True (B) False
-- (A) 참 (B) 거짓

--   ----------------------------------------

--  _Quiz:_

--  In this language...
-- 이 언어에서 다음 주장은 참인가?
--  - The single-step reduction relation is a *total* function.
-- 한 단계 축약 관계는 전함수이다.
--
--  (A) True (B) False
-- (A) 참 (B) 거짓

--   ----------------------------------------

--  ### Type Preservation
-- ### 타입 보존

--  The second critical property of typing is that, when a well-typed term
--  takes a step, the result is a well-typed term (of the same type).
-- 둘째, 타입이 올바른 항을 한 단계 평가하면 결과도 같은 타입을 갖는 올바른 항이다.

--  ### Exercise (2 stars): finish_preservation ⭐⭐
-- ### 연습문제 finish_preservation (별 2개)

--  Complete the formal proof of the `preservation` property. (Again, make
--  sure you understand the informal proof fragment in the following
--  exercise first.)
-- `preservation`의 형식 증명을 완성하자. 이번에도 먼저 다음 연습문제에 주어진 비형식적 증명의
-- 일부를 이해하고 시작하자.

theorem preservation (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') : <{ ⊢ t' ⦂ τ }> := by
  sorry

--  ### Exercise (3 stars): finish_preservation_informal (Advanced, Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제 finish_preservation_informal (별 3개 · 심화 · 선택 · 수동 채점)

--  Complete the following informal proof.
-- 다음 비형식적 증명을 완성하자.
--
--  *Theorem*: If `⊢ t ⦂ T` and `t ⟶ t'`, then `⊢ t' ⦂ T`.
-- 정리. `⊢ t ⦂ T`이고 `t ⟶ t'`이면 `⊢ t' ⦂ T`이다.
--
--  *Proof*: By induction on a derivation of `⊢ t ⦂ T`.
-- 증명. `⊢ t ⦂ T`의 유도에 귀납법을 적용한다.
--  - If the last rule in the derivation is `ite`, then
--    `t = if t₁ then t₂
--        else t₃`, with `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T` and
--    `⊢ t₃ ⦂ T`.
-- 마지막으로 쓴 규칙이 `ite`라면 `t = if t₁ then t₂ else t₃`이고 `⊢ t₁ ⦂ Bool`, `⊢ t₂ ⦂ T`,
-- `⊢ t₃ ⦂ T`이다.
--
--    Inspecting the rules for the small-step reduction relation and
--    remembering that `t` has the form `if ...`, we see that the only ones
--    that could have been used to prove `t ⟶ t'` are `ifTrue`, `ifFalse`,
--    or `ifStep`.
-- 작은 단계 축약 규칙을 살펴보자. `t`가 `if ...` 꼴이므로 `t ⟶ t'`를 증명하는 데 썼을 만한 규칙은
-- `ifTrue`, `ifFalse`, `ifStep`뿐이다.
--    - If the last rule was `ifTrue`, then `t' = t₂`. But we know that
--      `⊢ t₂ ⦂ T`, so we are done.
-- 마지막 규칙이 `ifTrue`라면 `t' = t₂`이다. 이미 `⊢ t₂ ⦂ T`를 알고 있으므로 증명이 끝난다.
--    - If the last rule was `ifFalse`, then `t' = t₃`. But we know that
--      `⊢ t₃ ⦂ T`, so we are done.
-- 마지막 규칙이 `ifFalse`라면 `t' = t₃`이다. 이미 `⊢ t₃ ⦂ T`를 알고 있으므로 증명이 끝난다.
--    - If the last rule was `ifStep`, then `t' = if t₁' then t₂ else t₃`,
--      where `t₁ ⟶ t₁'`. We know `⊢ t₁ ⦂ Bool` so, by the IH,
--      `⊢ t₁' ⦂
--            Bool`. The `ite` rule then gives us
--      `⊢ if t₁' then t₂ else t₃ ⦂ T`, as required.
-- 마지막 규칙이 `ifStep`이면 `t' = if t₁' then t₂ else t₃`이고 `t₁ ⟶ t₁'`이다. `⊢ t₁ ⦂ Bool`이므로
-- 귀납 가설에 따라 `⊢ t₁' ⦂ Bool`이다. 이제 `ite`를 적용하면 원하는 `⊢ if t₁' then t₂ else t₃ ⦂ T`를
-- 얻는다.

--  ### Exercise (3 stars): preservation_alternate_proof ⭐⭐⭐
-- ### 연습문제 preservation_alternate_proof (별 3개)

--  Now prove the same property again by induction on the *evaluation*
--  derivation instead of on the typing derivation. Begin by carefully
--  reading and thinking about the first few lines of the above proofs to
--  make sure you understand what each one is doing. The set-up for this
--  proof is similar, but not exactly the same.
-- 이번에는 평가 유도에 대한 귀납법으로 같은 성질을 증명하자. 위 증명의 첫 몇 줄을 꼼꼼히 읽고 각
-- 줄이 무슨 일을 하는지 살펴보자. 이번 증명도 비슷하게 시작하지만 준비 과정이 완전히 같지는 않다.

theorem preservation' (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (he : t ⟶ t') : <{ ⊢ t' ⦂ τ }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  The preservation theorem is often called *subject reduction*, because
--  it tells us what happens when the "subject" of the typing relation is
--  reduced. This terminology comes from thinking of typing statements as
--  sentences, where the term is the subject and the type is the predicate.
-- 타입 보존을 주어 축약(subject reduction)이라고도 한다. 타입 판단을 문장으로 보면 항이 주어이고
-- 타입이 술어인데, 이 정리는 그 주어를 축약했을 때 무슨 일이 일어나는지를 말해 주기 때문이다.

--  ### Type Soundness
-- ### 타입 건전성

--  Putting progress and preservation together, we see that a well-typed
--  term can never reach a stuck state.
-- 진행성과 타입 보존을 합치면 타입이 올바른 항은 결코 막힌 상태에 이르지 않는다는 결론을 얻는다.

def Tm.MultiStep (t₁ t₂ : Tm) : Prop := Multi Tm.Step t₁ t₂

scoped notation:40 t₁:41 " ⟶* " t₂:41 => Tm.MultiStep t₁ t₂

theorem soundness (t t' : Tm) (τ : Ty) (hT : <{ ⊢ t ⦂ τ }>)
    (hm : t ⟶* t') : ¬ Tm.IsStuck t' := by
  induction hm generalizing τ with
  | refl a =>
      intro hst; obtain ⟨hnf, hnv⟩ := hst
      cases progress a τ hT with
      | inl hv => exact hnv hv
      | inr hs => exact hnf hs
  | step a b c h₁ h₂ ih => exact ih τ (preservation a b τ hT h₁)

--   ----------------------------------------

--  _Quiz:_

--  Suppose we add the following two new rules to the reduction relation:
-- 축약 관계에 다음 두 규칙을 추가한다고 하자.

--  | predTrue  : pred true  ⟶ pred false
--  | predFalse : pred false ⟶ pred true

--  Which of the following properties remain true in the presence of these
--  rules? (Choose 1 for yes, 2 for no.)
-- 두 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가? 그렇다면 1, 아니라면 2를 고르자.
--  - Determinism of `Tm.Step`
-- `Tm.Step`의 결정성
--  - Progress
-- 진행성
--  - Preservation
-- 타입 보존

--   ----------------------------------------

--  _Quiz:_

--  Suppose, instead, that we add this new rule to the typing relation:
-- 이번에는 타입 관계에 다음 규칙을 추가한다고 하자.

--  | ifFunny : ⊢ t₂ ⦂ Nat → ⊢ if true then t₂ else t₃ ⦂ Nat

--  Which of the following properties remain true in the presence of this
--  rule?
-- 이 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가?
--  - Determinism of `Tm.Step`
-- `Tm.Step`의 결정성
--  - Progress
-- 진행성
--  - Preservation
-- 타입 보존

--   ----------------------------------------

--  ## Additional Exercises
-- ## 추가 연습문제

--  ### Exercise (3 stars): subject_expansion ⭐⭐⭐
-- ### 연습문제 subject_expansion (별 3개)

--  Having seen the subject reduction property, one might wonder whether
--  the opposite property — subject *expansion* — also holds. That is, is
--  it always the case that, if `t ⟶ t'` and `⊢ t' ⦂ T`, then `⊢ t ⦂ T`? If
--  so, prove it. If not, give a counterexample.
-- 주어 축약의 역인 주어 확장(subject expansion)도 성립할까? 다시 말해 `t ⟶ t'`이고 `⊢ t' ⦂ T`이면
-- 언제나 `⊢ t ⦂ T`인가? 참이면 증명하고 거짓이면 반례를 들자.

theorem subject_expansion :
    (∀ (t t' : Tm) (τ : Ty), t ⟶ t' ∧ <{ ⊢ t' ⦂ τ }> → <{ ⊢ t ⦂ τ }>)
    ∨ ¬ (∀ (t t' : Tm) (τ : Ty),
          t ⟶ t' ∧ <{ ⊢ t' ⦂ τ }> → <{ ⊢ t ⦂ τ }>) := by
  sorry

end TM

--  (End of exercise)
-- (연습문제 끝)

--  The following are *thought exercises*: for each modification, say which
--  of determinism / progress / preservation still hold, with a
--  counterexample if one breaks. (These are graded manually; there is no
--  Lean code to complete.)
-- 다음은 사고 연습문제다. 각 변경에 대해 결정성, 진행성, 타입 보존 중 무엇이 여전히 성립하는지
-- 밝히고, 깨지는 성질에는 반례를 들자. 수동으로 채점하며 완성할 Lean 코드는 없다.

--  ### Exercise (2 stars): variation1 (Manually graded) ⭐⭐
-- ### 연습문제 variation1 (별 2개 · 수동 채점)

--  Suppose that we add this new rule to the typing relation:
-- 타입 관계에 다음 규칙을 추가한다고 하자.

--  succBool : ⊢ t ⦂ Bool → ⊢ succ t ⦂ Bool

--  Which of the following properties remain true in the presence of this
--  rule? For each one, write either "remains true" or else "becomes
--  false." If a property becomes false, give a counterexample.
-- 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가? 각각에 대해 “여전히 성립한다” 또는
-- “성립하지 않는다”라고 쓰고, 성립하지 않으면 반례를 들자.
--  - Determinism of `Tm.Step`
-- `Tm.Step`의 결정성
--  - Progress
-- 진행성
--  - Preservation
-- 타입 보존

--  ### Exercise (2 stars): variation2 (Manually graded) ⭐⭐
-- ### 연습문제 variation2 (별 2개 · 수동 채점)

--  Suppose, instead, that we add this new rule to the `Tm.Step` relation:
-- 대신 `Tm.Step` 관계에 다음 규칙을 추가한다고 하자.

--  funny1 : if true then t₂ else t₃ ⟶ t₃

--  Which of the above properties become false in the presence of this
--  rule? For each one that does, give a counterexample.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

--  ### Exercise (2 stars): variation3 (Optional) ⭐⭐
-- ### 연습문제 variation3 (별 2개 · 선택)

--  Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.

--  funny2 : t₂ ⟶ t₂' → if t₁ then t₂ else t₃ ⟶ if t₁ then t₂' else t₃

--  Which of the above properties become false in the presence of this
--  rule? For each one that does, give a counterexample.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

--  ### Exercise (2 stars): variation4 (Optional) ⭐⭐
-- ### 연습문제 variation4 (별 2개 · 선택)

--  Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.

--  funny3 : pred false ⟶ pred (pred false)

--  Which of the above properties become false in the presence of this
--  rule? For each one that does, give a counterexample.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

--  ### Exercise (2 stars): variation5 (Optional) ⭐⭐
-- ### 연습문제 variation5 (별 2개 · 선택)

--  Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.

--  funny4 : ⊢ 0 ⦂ Bool

--  Which of the above properties become false in the presence of this
--  rule? For each one that does, give a counterexample.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

--  ### Exercise (2 stars): variation6 (Optional) ⭐⭐
-- ### 연습문제 variation6 (별 2개 · 선택)

--  Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.

--  funny5 : ⊢ pred 0 ⦂ Bool

--  Which of the above properties become false in the presence of this
--  rule? For each one that does, give a counterexample.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.

--  ### Exercise (3 stars): more_variations (Optional) ⭐⭐⭐
-- ### 연습문제 more_variations (별 3개 · 선택)

--  Make up some exercises of your own along the same lines as the ones
--  above. Try to find ways of selectively breaking properties — i.e., ways
--  of changing the definitions that break just one of the properties and
--  leave the others alone.
-- 앞의 예를 따라 직접 몇 가지 문제를 만들어 보자. 정의를 바꿔서 다른 성질은 유지하면서 한 가지
-- 성질만 깨뜨릴 수 있는지 생각해 보자.

--  ### Exercise (1 star): remove_pred0 (Manually graded) ⭐
-- ### 연습문제 remove_pred0 (별 1개 · 수동 채점)

--  The reduction rule `predZero` is a bit counter-intuitive: we might feel
--  that it makes more sense for the predecessor of `0` to be undefined,
--  rather than being defined to be `0`. Can we achieve this simply by
--  removing the rule from the definition of `Tm.Step`? Would doing so
--  create any problems elsewhere?
-- `predZero`는 다소 직관에 어긋난다. `0`의 직전 수를 `0`으로 정의하는 대신 아예 정의하지 않는 편이
-- 자연스러워 보일 수 있다. `Tm.Step`에서 이 규칙만 빼면 그렇게 되는가? 다른 곳에 문제는 생기지
-- 않을까?

--  ### Exercise (4 stars): prog_pres_bigstep (Advanced, Manually graded) ⭐⭐⭐⭐
-- ### 연습문제 prog_pres_bigstep (별 4개 · 심화 · 수동 채점)

--  Suppose our evaluation relation is defined in the big-step style. State
--  appropriate analogs of the progress and preservation properties. (You
--  do not need to prove them.)
-- 평가 관계를 큰 단계 방식으로 정의했다고 하자. 이에 맞는 진행성과 타입 보존의 명제를 각각
-- 서술하자. 증명할 필요는 없다.
--
--  Can you see any limitations of either of your properties? Do they allow
--  for nonterminating programs? Why might we prefer the small-step
--  semantics for stating preservation and progress?
-- 두 명제에는 어떤 한계가 있는가? 종료하지 않는 프로그램도 허용하는가? 진행성과 타입 보존을 서술할
-- 때 작은 단계 의미론을 선호할 만한 이유는 무엇인가?

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (Types.v)
-- (** * Types: Type Systems *)
-- * Types: 타입 체계
-- 
-- (** Our next major topic is _type systems_ -- static program
--     analyses that classify expressions according to the "shapes" of
--     their results.  We'll begin with a typed version of the simplest
--     imaginable language, to introduce the basic ideas of types and
--     typing rules and the fundamental theorems about type systems:
--     _type preservation_ and _progress_. In chapter [Stlc] we'll move
--     on to the _simply typed lambda-calculus_, which lives at the core
--     of every modern functional programming language (including
--     Rocq!). *)
-- 이제 식을 평가한 결과가 어떤 형태일지 정적으로 분류하는 타입 체계를 살펴본다. 먼저 단순한 언어에
-- 타입을 도입해 타입과 타입 규칙, 타입 보존과 진행성이라는 두 기본 정리를 알아본다. [Stlc]
-- 장에서는 Rocq를 비롯한 현대 함수형 언어의 바탕이 되는 단순 타입 람다 계산으로 넘어간다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Arith.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- Set Default Goal Selector "!".
-- 
-- Hint Constructors multi : core.
-- 
-- (* ################################################################# *)
-- (** * Typed Arithmetic Expressions *)
-- * 타입이 있는 산술식
-- 
-- (** To motivate the discussion of type systems, let's begin as
--     usual with a tiny toy language.  We want it to have the potential
--     for programs to go wrong because of runtime type errors, so we
--     need something a tiny bit more complex than the language of
--     constants and addition that we used in chapter [Smallstep]: a
--     single kind of data (e.g., numbers) is too simple, but just two
--     kinds (numbers and booleans) gives us enough material to tell an
--     interesting story.
-- 타입 체계가 왜 필요한지 작은 예제 언어로 살펴보자. 실행 중 타입 오류가 날 수 있어야 하므로
-- [Smallstep] 장에서 사용한 상수와 덧셈만 있는 언어보다 조금 더 복잡해야 한다. 수처럼 데이터가 한
-- 종류뿐인 언어는 지나치게 단순하지만, 수와 불리언 두 종류만 있어도 흥미로운 현상을 볼 수 있다.
-- 
--     The language definition is completely routine. *)
-- 언어는 앞에서와 같은 방식으로 정의한다.
-- 
-- (* ================================================================= *)
-- (** ** Syntax *)
-- ** 구문
-- 
-- (** Here is the syntax, informally:
-- 프로그램 항의 구문을 비형식적으로 쓰면 다음과 같다.
-- 
--     t ::= true
--         | false
--         | if t then t else t
--         | 0
--         | succ t
--         | pred t
--         | iszero t
-- *)
-- (** And here it is formally: *)
-- 같은 구문을 형식적으로 정의해 보자.
-- Module TM.
-- 
-- Inductive tm : Type :=
--   | tru : tm
--   | fls : tm
--   | ite : tm -> tm -> tm -> tm
--   | zro : tm
--   | scc : tm -> tm
--   | prd : tm -> tm
--   | iszro : tm -> tm.
-- 
-- Declare Custom Entry tm.
-- Declare Scope tm_scope.
-- Notation "'true'"  := true (at level 1): tm_scope.
-- Notation "'true'" := (tru) (in custom tm at level 0): tm_scope.
-- Notation "'false'"  := false (at level 1): tm_scope.
-- Notation "'false'" := (fls) (in custom tm at level 0): tm_scope.
-- Notation "<{ e }>" := e (e custom tm at level 99): tm_scope.
-- Notation "( x )" := x (in custom tm, x at level 99): tm_scope.
-- Notation "x" := x (in custom tm at level 0, x constr at level 0): tm_scope.
-- Notation "'0'" := (zro) (in custom tm at level 0): tm_scope.
-- Notation "'0'"  := 0 (at level 1): tm_scope.
-- Notation "'succ' x" := (scc x) (in custom tm at level 90, x custom tm at level 80): tm_scope.
-- Notation "'pred' x" := (prd x) (in custom tm at level 90, x custom tm at level 80): tm_scope.
-- Notation "'iszero' x" := (iszro x) (in custom tm at level 80, x custom tm at level 70): tm_scope.
-- Notation "'if' c 'then' t 'else' e" := (ite c t e)
--                  (in custom tm at level 90, c custom tm at level 80,
--                   t custom tm at level 80, e custom tm at level 80): tm_scope.
-- Local Open Scope tm_scope.
-- 
-- (** _Values_ are [true], [false], and numeric values... *)
-- 값에는 [true], [false], 그리고 수 값이 있다.
-- Inductive bvalue : tm -> Prop :=
--   | bv_true : bvalue <{ true }>
--   | bv_false : bvalue <{ false }>.
-- 
-- Inductive nvalue : tm -> Prop :=
--   | nv_0 : nvalue <{ 0 }>
--   | nv_succ : forall t, nvalue t -> nvalue <{ succ t }>.
-- 
-- Definition value (t : tm) := bvalue t \/ nvalue t.
-- 
-- Hint Constructors bvalue nvalue : core.
-- Hint Unfold value : core.
-- 
-- (* ================================================================= *)
-- (** ** Operational Semantics *)
-- ** 연산 의미론
-- 
-- (** Here is the single-step relation, first informally...
-- 한 단계 평가 관계를 비형식적으로 쓰면 다음과 같다.
-- 
--                    -------------------------------                   (ST_IfTrue)
--                    if true then t1 else t2 --> t1
-- 
--                    -------------------------------                  (ST_IfFalse)
--                    if false then t1 else t2 --> t2
-- 
--                                t1 --> t1'
--             ------------------------------------------------             (ST_If)
--             if t1 then t2 else t3 --> if t1' then t2 else t3
-- 
--                              t1 --> t1'
--                          --------------------                          (ST_Succ)
--                          succ t1 --> succ t1'
-- 
--                            ------------                               (ST_Pred0)
--                            pred 0 --> 0
-- 
--                          numeric value v
--                         -------------------                        (ST_PredSucc)
--                         pred (succ v) --> v
-- 
--                               t1 --> t1'
--                          --------------------                          (ST_Pred)
--                          pred t1 --> pred t1'
-- 
--                           -----------------                         (ST_IsZero0)
--                           iszero 0 --> true
-- 
--                          numeric value v
--                       -------------------------                  (ST_IsZeroSucc)
--                       iszero (succ v) --> false
-- 
--                             t1 --> t1'
--                        ------------------------                      (ST_IsZero)
--                        iszero t1 --> iszero t1'
-- *)
-- 
-- (** ... and then formally: *)
-- 같은 구문을 형식적으로 정의해 보자.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_IfTrue : forall t1 t2,
--       <{ if true then t1 else t2 }> --> t1
--   | ST_IfFalse : forall t1 t2,
--       <{ if false then t1 else t2 }> --> t2
--   | ST_If : forall c c' t2 t3,
--       c --> c' ->
--       <{ if c then t2 else t3 }> --> <{ if c' then t2 else t3 }>
--   | ST_Succ : forall t1 t1',
--       t1 --> t1' ->
--       <{ succ t1 }> --> <{ succ t1' }>
--   | ST_Pred0 :
--       <{ pred 0 }> --> <{ 0 }>
--   | ST_PredSucc : forall v,
--       nvalue v ->
--       <{ pred (succ v) }> --> v
--   | ST_Pred : forall t1 t1',
--       t1 --> t1' ->
--       <{ pred t1 }> --> <{ pred t1' }>
--   | ST_IsZero0 :
--       <{ iszero 0 }> --> <{ true }>
--   | ST_IsZeroSucc : forall v,
--        nvalue v ->
--       <{ iszero (succ v) }> --> <{ false }>
--   | ST_IsZero : forall t1 t1',
--       t1 --> t1' ->
--       <{ iszero t1 }> --> <{ iszero t1' }>
-- 
-- where "t '-->' t'" := (step t t').
-- 
-- Hint Constructors step : core.
-- 
-- (** The [nvalue] conditions in [ST_PredSucc] and [ST_IszeroSucc] are
--     needed for determinism (will be proved in an optional exercise below). *)
-- [ST_PredSucc]와 [ST_IszeroSucc]에 [nvalue] 조건이 있어야 평가가 결정적이다. 아래 선택
-- 연습문제에서 증명한다.
-- 
-- (** Notice that the [step] relation doesn't care about whether the
--     expression being stepped makes global sense -- it just checks that
--     the operation in the _next_ reduction step is being applied to the
--     right kinds of operands.  For example, the term [succ true] cannot
--     take a step, but the almost as obviously nonsensical term
-- [step]은 식 전체가 의미 있는지 따지지 않는다. 다음 축약 단계에서 수행할 연산이 올바른 종류의
-- 피연산자를 받는지만 확인한다. 예를 들어 [succ true]는 한 단계도 진행할 수 없지만, 얼핏 보아도
-- 비슷하게 앞뒤가 맞지 않는 다음 항은
-- 
--        succ (if true then true else true)
-- 
--     can take a step (once, before becoming stuck). *)
-- 한 단계를 진행한 뒤에야 막힌다.
-- 
-- (* ================================================================= *)
-- (** ** Normal Forms and Values *)
-- ** 정규형과 값
-- 
-- (** The first interesting thing to notice about this [step] relation
--     is that the strong progress theorem from the [Smallstep]
--     chapter fails here.  That is, there are terms that are normal
--     forms (they can't take a step) but not values (they are not
--     included in our definition of possible "results of reduction").
-- 이 [step] 관계에서는 [Smallstep] 장의 강한 진행성 정리가 성립하지 않는다. 더는 평가할 수 없어
-- 정규형이지만, 가능한 평가 결과로 정의한 값에는 속하지 않는 항이 있다.
-- 
--     Such terms are _stuck_. *)
-- 이런 항을 막힌 항이라고 한다.
-- 
-- Notation step_normal_form := (normal_form step).
-- 
-- Definition stuck (t : tm) : Prop :=
--   step_normal_form t /\ ~ value t.
-- 
-- Hint Unfold stuck : core.
-- 
-- (** **** Exercise: 2 stars, standard (some_term_is_stuck) *)
-- **** 연습문제: 별 2개, 표준 (some_term_is_stuck)
-- Example some_term_is_stuck :
--   exists t, stuck t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** However, although values and normal forms are _not_ the same in this
--     language, the set of values is a subset of the set of normal forms.
-- 이 언어에서 값과 정규형이 완전히 일치하지는 않아도, 값의 집합은 정규형 집합의 부분집합이다.
-- 
--     This is important because it shows we did not accidentally define
--     things so that some value could still take a step. *)
-- 따라서 정의를 잘못해서 값을 한 단계 더 평가할 수 있는 경우는 없다.
-- 
-- (** **** Exercise: 3 stars, standard (value_is_nf) *)
-- **** 연습문제: 별 3개, 표준 (value_is_nf)
-- Lemma value_is_nf : forall t,
--   value t -> step_normal_form t.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** (Hint: You will reach a point in this proof where you need to
--     use an induction to reason about a term that is known to be a
--     numeric value.  This induction can be performed either over the
--     term itself or over the evidence that it is a numeric value.  The
--     proof goes through in either case, but you will find that one way
--     is quite a bit shorter than the other.  For the sake of the
--     exercise, try to complete the proof both ways.)
-- 힌트. 증명 도중 어떤 항이 수 값이라는 사실을 가지고 귀납법을 써야 한다. 항 자체에 대한 귀납법과
-- 그 항이 수 값이라는 증거에 대한 귀납법 모두 가능하지만, 한쪽 증명이 훨씬 짧다. 연습 삼아 두
-- 방법을 모두 시도해 보자.
-- 
--     [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (step_deterministic)
-- **** 연습문제: 별 3개, 표준, 선택 (step_deterministic)
-- 
--     Use [value_is_nf] to show that the [step] relation is also
--     deterministic. *)
-- [value_is_nf]를 이용해 [step] 관계도 결정적임을 보이자.
-- 
-- Theorem step_deterministic:
--   deterministic step.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Typing *)
-- ** 타입 규칙
-- 
-- (** The next critical observation is that, although this
--     language has stuck terms, they are always nonsensical, mixing
--     booleans and numbers in a way that we don't even _want_ to have a
--     meaning.  We can easily exclude such ill-typed terms by defining a
--     _typing relation_ that relates terms to the types (either numeric
--     or boolean) of their final results.  *)
-- 이 언어에서 막히는 항을 보면 불리언과 수를 애초에 의미를 부여하고 싶지 않은 방식으로 섞어 쓰고
-- 있다. 항과 최종 결과의 타입(수 또는 불리언)을 연결하는 타입 관계를 정의하면 이런 항을 걸러낼 수
-- 있다.
-- 
-- Inductive ty : Type :=
--   | Bool : ty
--   | Nat : ty.
-- 
-- (** In informal notation, the typing relation is often written
--     [|-- t \in T] and pronounced "[t] has type [T]."  The [|--] symbol
--     is called a "turnstile."  Below, we're going to see richer typing
--     relations where one or more additional "context" arguments are
--     written to the left of the turnstile.  For the moment, the context
--     is always empty.
-- 타입 관계는 비형식적으로 [|-- t \in T]라고 쓰고 “[t]의 타입은 [T]이다”라고 읽는다. [|--] 기호는
-- 턴스타일(turnstile)이라고 한다. 뒤에서는 턴스타일 왼쪽에 문맥을 하나 이상 적는 타입 관계도 본다.
-- 지금은 문맥이 항상 비어 있다.
-- 
--                            -----------------                   (T_True)
--                            |-- true \in Bool
-- 
--                           ------------------                   (T_False)
--                           |-- false \in Bool
-- 
--            |-- t1 \in Bool    |-- t2 \in T    |-- t3 \in T
--            -----------------------------------------------     (T_If)
--                    |-- if t1 then t2 else t3 \in T
-- 
--                              --------------                    (T_0)
--                              |-- 0 \in Nat
-- 
--                             |-- t1 \in Nat
--                           -------------------                  (T_Succ)
--                           |-- succ t1 \in Nat
-- 
--                             |-- t1 \in Nat
--                           -------------------                  (T_Pred)
--                           |-- pred t1 \in Nat
-- 
--                             |-- t1 \in Nat
--                           ----------------------               (T_IsZero)
--                           |-- iszero t1 \in Bool
-- *)
-- 
-- Declare Custom Entry ty.
-- Notation "'Nat'" := Nat (in custom ty).
-- Notation "'Bool'" := Bool (in custom ty).
-- Notation "x" := x (in custom ty, x global).
-- 
-- Reserved Notation "<{ '|--' t '\in' T }>"
--             (at level 0, t custom tm, T custom ty).
-- 
-- Inductive has_type : tm -> ty -> Prop :=
--   | T_True :
--        <{ |-- true \in Bool }>
--   | T_False :
--        <{ |-- false \in Bool }>
--   | T_If : forall t1 t2 t3 T,
--        <{ |-- t1 \in Bool }> ->
--        <{ |-- t2 \in T }> ->
--        <{ |-- t3 \in T }> ->
--        <{ |-- if t1 then t2 else t3 \in T }>
--   | T_0 :
--        <{ |-- 0 \in Nat }>
--   | T_Succ : forall t1,
--        <{ |-- t1 \in Nat }> ->
--        <{ |-- succ t1 \in Nat }>
--   | T_Pred : forall t1,
--        <{ |-- t1 \in Nat }> ->
--        <{ |-- pred t1 \in Nat }>
--   | T_Iszero : forall t1,
--        <{ |-- t1 \in Nat }> ->
--        <{ |-- iszero t1 \in Bool }>
-- 
-- where "<{ '|--' t '\in' T }>" := (has_type t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- Example has_type_1 :
--   <{ |-- if false then 0 else (succ 0) \in Nat }>.
-- Proof.
--   apply T_If.
--   - apply T_False.
--   - apply T_0.
--   - apply T_Succ. apply T_0.
-- Qed.
-- 
-- (** (Since we've included all the constructors of the typing relation
--     in the hint database, the [auto] tactic can actually find this
--     proof automatically.) *)
-- 타입 관계의 생성자를 모두 힌트 데이터베이스에 넣었으므로 [auto] 전술이 이 증명을 자동으로 찾을
-- 수 있다.
-- 
-- (** It's important to realize that the typing relation is a
--     _conservative_ (or _static_) approximation: it does not consider
--     what happens when the term is reduced -- in particular, it does
--     not calculate the type of its normal form. *)
-- 타입 관계는 보수적인 정적 근사라는 점에 주목하자. 항을 실제로 축약하는 과정은 살펴보지 않으므로,
-- 특히 정규형이 무엇인지 구해서 그 타입을 계산하지 않는다.
-- 
-- Example not_has_type :
--   ~ <{ |-- if false then 0 else true \in Bool }>.
-- Proof.
--   intros Contra. solve_by_inverts 2.  Qed.
-- 
-- Example not_has_type' :
--   ~ <{ |-- if iszero (succ 0) then succ false else true \in Bool }>.
-- Proof.
--   intros Contra. solve_by_inverts 2.  Qed.
-- 
-- (** **** Exercise: 1 star, standard, optional (succ_hastype_nat__hastype_nat) *)
-- **** 연습문제: 별 1개, 표준, 선택 (succ_hastype_nat__hastype_nat)
-- Example succ_hastype_nat__hastype_nat : forall t,
--   <{ |--  succ t \in Nat }> ->
--   <{ |-- t \in Nat }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Canonical forms *)
-- *** 표준형
-- 
-- (** The following two lemmas capture the fundamental fact that the
--     definitions of boolean and numeric values agree with the typing
--     relation. *)
-- 다음 두 보조정리는 불리언 값과 수 값의 정의가 타입 관계와 일치함을 보여 준다.
-- 
-- Lemma bool_canonical : forall t,
--   <{ |-- t \in Bool }> -> value t -> bvalue t.
-- Proof.
--   intros t HT [Hb | Hn].
--   - assumption.
--   - destruct Hn as [ | Hs].
--     + inversion HT.
--     + inversion HT.
-- Qed.
-- 
-- Lemma nat_canonical : forall t,
--   <{ |-- t \in Nat }> -> value t -> nvalue t.
-- Proof.
--   intros t HT [Hb | Hn].
--   - inversion Hb; subst; inversion HT.
--   - assumption.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Progress *)
-- ** 진행성
-- 
-- (** The typing relation enjoys two critical properties.
-- 타입 관계에는 중요한 성질 두 가지가 있다.
-- 
--     The first is that well-typed normal forms are not stuck -- or
--     conversely, if a term is well typed, then either it is a value or it
--     can take at least one step.  We call this _progress_. *)
-- 첫째, 타입이 올바른 정규형은 막히지 않는다. 같은 뜻으로, 타입이 올바른 항은 이미 값이거나 적어도
-- 한 단계는 평가할 수 있다. 이를 진행성이라고 한다.
-- 
-- (** **** Exercise: 3 stars, standard (finish_progress) *)
-- **** 연습문제: 별 3개, 표준 (finish_progress)
-- Theorem progress : forall t T,
--   <{ |-- t \in T }> ->
--   value t \/ exists t', t --> t'.
-- 
-- (** Complete the formal proof of the [progress] property.  (Make sure
--     you understand the parts we've given of the informal proof in the
--     following exercise before starting -- this will save you a lot of
--     time.) *)
-- [progress]의 형식 증명을 완성하자. 먼저 다음 연습문제에 주어진 비형식적 증명을 이해해 두면
-- 시간을 많이 아낄 수 있다.
-- Proof.
--   intros t T HT.
--   induction HT; auto.
--   (* The cases that were obviously values, like T_True and
--      T_False, are eliminated immediately by auto *)
-- T_True와 T_False처럼 값임이 분명한 경우는 auto가 곧바로 처리한다.
--   - (* T_If *)
--     right. destruct IHHT1.
--     + (* t1 is a value *)
-- t1은 값이다.
--     apply (bool_canonical t1 HT1) in H.
--     destruct H.
--       * exists t2. auto.
--       * exists t3. auto.
--     + (* t1 can take a step *)
-- t1이 한 단계 진행할 수 있다.
--       destruct H as [t1' H1].
--       exists <{ if t1' then t2 else t3 }>. auto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced, optional (finish_progress_informal)
-- **** 연습문제: 별 3개, 심화, 선택 (finish_progress_informal)
-- 
--     Complete the corresponding informal proof: *)
-- 이에 대응하는 비형식적 증명을 완성하자.
-- 
-- (** _Theorem_: If [|-- t \in T], then either [t] is a value or else
--     [t --> t'] for some [t']. *)
-- 정리. [|-- t \in T]이면 [t]가 값이거나 어떤 [t']에 대해 [t --> t']이다.
-- 
-- (** _Proof_: By induction on a derivation of [|-- t \in T].
-- 증명. [|-- t \in T]의 유도에 귀납법을 적용한다.
-- 
--     - If the last rule in the derivation is [T_If], then [t = if t1
--       then t2 else t3], with [|-- t1 \in Bool], [|-- t2 \in T] and [|-- t3
--       \in T].  By the IH, either [t1] is a value or else [t1] can step
--       to some [t1'].
-- 마지막 규칙이 [T_If]이면 [t = if t1 then t2 else t3]이고 [|-- t1 \in Bool], [|-- t2 \in T],
-- [|-- t3 \in T]이다. 귀납 가설에 따라 [t1]은 값이거나 어떤 [t1']로 한 단계 진행한다.
-- 
--       - If [t1] is a value, then by the canonical forms lemmas
--         and the fact that [|-- t1 \in Bool] we have that [t1]
--         is a [bvalue] -- i.e., it is either [true] or [false].
--         If [t1 = true], then [t] steps to [t2] by [ST_IfTrue],
--         while if [t1 = false], then [t] steps to [t3] by
--         [ST_IfFalse].  Either way, [t] can step, which is what
--         we wanted to show.
-- [t1]이 값이면 표준형 보조정리와 [|-- t1 \in Bool]에 따라 불리언 값([bvalue])이다. 따라서 [true]이거나
-- [false]이다. [t1 = true]이면 [ST_IfTrue]에 따라 [t]가 [t2]로, [t1 = false]이면 [ST_IfFalse]에
-- 따라 [t3]로 진행한다. 어느 쪽이든 보이려던 대로 [t]가 한 단계 진행한다.
-- 
--       - If [t1] itself can take a step, then, by [ST_If], so can
--         [t].
-- [t1] 자체가 한 단계 진행할 수 있다면 [ST_If]에 따라 [t]도 진행할 수 있다.
-- 
--     - (* FILL IN HERE *)
--  *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_finish_progress_informal : option (nat*string) := None.
-- (** [] *)
-- 
-- (** This theorem is more interesting than the strong progress theorem
--     that we saw in the [Smallstep] chapter, where _all_ normal forms
--     were values.  Here a term can be stuck, but only if it is ill
--     typed. *)
-- [Smallstep] 장의 강한 진행성 정리에서는 모든 정규형이 값이었다. 이 언어에는 막힌 항도 있지만
-- 타입이 올바르지 않을 때만 막힌다는 점에서 이번 정리가 더 흥미롭다.
-- 
-- (* ================================================================= *)
-- (** ** Type Preservation *)
-- ** 타입 보존
-- 
-- (** The second critical property of typing is that, when a well-typed
--     term takes a step, the result is a well-typed term (of the same type). *)
-- 둘째, 타입이 올바른 항을 한 단계 평가하면 결과도 같은 타입을 갖는 올바른 항이다.
-- 
-- (** **** Exercise: 2 stars, standard (finish_preservation) *)
-- **** 연습문제: 별 2개, 표준 (finish_preservation)
-- Theorem preservation : forall t t' T,
--   <{ |-- t \in T }> ->
--   t --> t' ->
--   <{ |-- t' \in T }>.
-- 
-- (** Complete the formal proof of the [preservation] property.
--     (Again, make sure you understand the informal proof fragment in
--     the following exercise first.) *)
-- [preservation]의 형식 증명을 완성하자. 이번에도 다음 연습문제에 주어진 비형식적 증명을 먼저
-- 이해하고 시작하자.
-- 
-- Proof.
--   intros t t' T HT HE.
--   generalize dependent t'.
--   induction HT;
--     (* every case needs to introduce a couple of things... *)
-- 어느 경우든 몇 가지 대상을 먼저 도입해야 한다.
--        intros t' HE;
--     (* and we can deal with several impossible cases at once... *)
-- 불가능한 경우 여럿을 한꺼번에 처리할 수 있다.
--        try solve_by_invert.
--     - (* T_If *) inversion HE; subst; clear HE.
--       + (* ST_IFTrue *) assumption.
--       + (* ST_IfFalse *) assumption.
--       + (* ST_If *) apply T_If; try assumption.
--         apply IHHT1; assumption.
--     (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, advanced, optional (finish_preservation_informal)
-- **** 연습문제: 별 3개, 심화, 선택 (finish_preservation_informal)
-- 
--     Complete the following informal proof: *)
-- 다음 비형식적 증명을 완성하자.
-- 
-- (** _Theorem_: If [|-- t \in T] and [t --> t'], then [|-- t' \in T]. *)
-- 정리. [|-- t \in T]이고 [t --> t']이면 [|-- t' \in T]이다.
-- 
-- (** _Proof_: By induction on a derivation of [|-- t \in T].
-- 증명. [|-- t \in T]의 유도에 귀납법을 적용한다.
-- 
--     - If the last rule in the derivation is [T_If], then [t = if t1
--       then t2 else t3], with [|-- t1 \in Bool], [|-- t2 \in T] and [|-- t3
--       \in T].
-- 마지막 규칙이 [T_If]이면 [t = if t1 then t2 else t3]이고 [|-- t1 \in Bool], [|-- t2 \in T],
-- [|-- t3 \in T]이다.
-- 
--       Inspecting the rules for the small-step reduction relation and
--       remembering that [t] has the form [if ...], we see that the
--       only ones that could have been used to prove [t --> t'] are
--       [ST_IfTrue], [ST_IfFalse], or [ST_If].
-- 작은 단계 축약 규칙을 살펴보자. [t]가 [if ...] 꼴이므로 [t --> t']를 증명하는 데 썼을 만한
-- 규칙은 [ST_IfTrue], [ST_IfFalse], [ST_If]뿐이다.
-- 
--       - If the last rule was [ST_IfTrue], then [t' = t2].  But we
--         know that [|-- t2 \in T], so we are done.
-- 마지막 규칙이 [ST_IfTrue]라면 [t' = t2]이다. 이미 [|-- t2 \in T]를 알고 있으므로 증명이 끝난다.
-- 
--       - If the last rule was [ST_IfFalse], then [t' = t3].  But we
--         know that [|-- t3 \in T], so we are done.
-- 마지막 규칙이 [ST_IfFalse]라면 [t' = t3]이다. 이미 [|-- t3 \in T]를 알고 있으므로 증명이 끝난다.
-- 
--       - If the last rule was [ST_If], then [t' = if t1' then t2
--         else t3], where [t1 --> t1'].  We know [|-- t1 \in Bool] so,
--         by the IH, [|-- t1' \in Bool].  The [T_If] rule then gives us
--         [|-- if t1' then t2 else t3 \in T], as required.
-- 마지막 규칙이 [ST_If]이면 [t' = if t1' then t2 else t3]이고 [t1 --> t1']이다. [|-- t1 \in Bool]이므로
-- 귀납 가설에 따라 [|-- t1' \in Bool]이다. 이제 [T_If]를 적용하면 원하는
-- [|-- if t1' then t2 else t3 \in T]를 얻는다.
-- 
--     - (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_finish_preservation_informal : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard (preservation_alternate_proof)
-- **** 연습문제: 별 3개, 표준 (preservation_alternate_proof)
-- 
--     Now prove the same property again by induction on the
--     _evaluation_ derivation instead of on the typing derivation.
--     Begin by carefully reading and thinking about the first few
--     lines of the above proofs to make sure you understand what
--     each one is doing.  The set-up for this proof is similar, but
--     not exactly the same. *)
-- 이번에는 평가 유도에 대한 귀납법으로 같은 성질을 증명하자. 위 증명의 첫 몇 줄을 꼼꼼히 읽고 각
-- 줄이 무슨 일을 하는지 살펴보자. 이번 증명도 비슷하게 시작하지만 준비 과정이 완전히 같지는 않다.
-- 
-- Theorem preservation' : forall t t' T,
--   <{ |-- t \in T }> ->
--   t --> t' ->
--   <{ |-- t' \in T }>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** The preservation theorem is often called _subject reduction_,
--     because it tells us what happens when the "subject" of the typing
--     relation is reduced.  This terminology comes from thinking of
--     typing statements as sentences, where the term is the subject and
--     the type is the predicate. *)
-- 타입 보존을 주어 축약(subject reduction)이라고도 한다. 타입 판단을 문장으로 보면 항이 주어이고
-- 타입이 술어인데, 이 정리는 그 주어를 축약했을 때 무슨 일이 일어나는지를 말해 주기 때문이다.
-- 
-- (* ================================================================= *)
-- (** ** Type Soundness *)
-- ** 타입 건전성
-- 
-- (** Putting progress and preservation together, we see that a
--     well-typed term can never reach a stuck state.  *)
-- 진행성과 타입 보존을 합치면 타입이 올바른 항은 결코 막힌 상태에 이르지 않는다는 결론을 얻는다.
-- 
-- Definition multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- Corollary soundness : forall t t' T,
--   <{ |-- t \in T }> ->
--   t -->* t' ->
--   ~(stuck t').
-- Proof.
--   intros t t' T HT P. induction P; intros [R S].
--   - apply progress in HT. destruct HT; auto.
--   - apply IHP.
--     + apply preservation with (t := x); auto.
--     + unfold stuck. split; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Additional Exercises *)
-- ** 추가 연습문제
-- 
-- (** **** Exercise: 3 stars, standard, especially useful (subject_expansion)
-- **** 연습문제: 별 3개, 표준, 특히 유용 (subject_expansion)
-- 
--     Having seen the subject reduction property, one might
--     wonder whether the opposite property -- subject _expansion_ --
--     also holds.  That is, is it always the case that, if [t --> t']
--     and [|-- t' \in T], then [|-- t \in T]?  If so, prove it.  If
--     not, give a counter-example.
-- 주어 축약의 역인 주어 확장도 성립할까? [t --> t']이고 [|-- t' \in T]이면 언제나 [|-- t \in T]인가?
-- 그렇다면 증명하고, 아니라면 반례를 들자.
-- 
--     (* FILL IN HERE *)
-- *)
-- 
-- Theorem subject_expansion:
--   (forall t t' T, t --> t' /\ <{ |-- t' \in T }> -> <{ |-- t \in T }>)
--   \/
--   ~ (forall t t' T, t --> t' /\ <{ |-- t' \in T }> -> <{ |-- t \in T }>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (variation1)
-- **** 연습문제: 별 2개, 표준 (variation1)
-- 
--     Suppose that we add this new rule to the typing relation:
-- 타입 관계에 다음 규칙을 추가한다고 하자.
-- 
--       | T_SuccBool : forall t,
--            <{ |-- t \in Bool }> ->
--            <{ |--  succ t \in Bool }>
-- 
--    Which of the following properties remain true in the presence of
--    this rule?  For each one, write either "remains true" or
--    else "becomes false." If a property becomes false, give a
--    counterexample.
-- 규칙을 추가한 뒤에도 다음 중 어떤 성질이 성립하는가? 각각에 대해 “여전히 성립한다” 또는
-- “성립하지 않는다”라고 쓰고, 성립하지 않으면 반례를 들자.
--       - Determinism of [step]
-- [step]의 결정성
--             (* FILL IN HERE *)
--       - Progress
-- 진행성
--             (* FILL IN HERE *)
--       - Preservation
-- 타입 보존
--             (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_variation1 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (variation2)
-- **** 연습문제: 별 2개, 표준 (variation2)
-- 
--     Suppose, instead, that we add this new rule to the [step] relation:
-- 이번에는 [step] 관계에 다음 규칙을 추가한다고 하자.
-- 
--       | ST_Funny1 : forall t2 t3,
--            (<{ if true then t2 else t3 }>) --> t3
-- 
--    Which of the above properties become false in the presence of
--    this rule?  For each one that does, give a counter-example.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.
--             (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_variation2 : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (variation3)
-- **** 연습문제: 별 2개, 표준, 선택 (variation3)
-- 
--     Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.
-- 
--       | ST_Funny2 : forall t1 t2 t2' t3,
--            t2 --> t2' ->
--            (<{ if t1 then t2 else t3 }>) --> (<{ if t1 then t2' else t3 }>)
-- 
--    Which of the above properties become false in the presence of
--    this rule?  For each one that does, give a counter-example.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.
--             (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (variation4)
-- **** 연습문제: 별 2개, 표준, 선택 (variation4)
-- 
--     Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.
-- 
--       | ST_Funny3 :
--           (<{pred false}>) --> (<{ pred (pred false)}>)
-- 
--    Which of the above properties become false in the presence of
--    this rule?  For each one that does, give a counter-example.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (variation5)
-- **** 연습문제: 별 2개, 표준, 선택 (variation5)
-- 
--     Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.
-- 
--       | T_Funny4 :
--             |-- <{ 0 }> \in Bool
-- 
--    Which of the above properties become false in the presence of
--    this rule?  For each one that does, give a counter-example.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard, optional (variation6)
-- **** 연습문제: 별 2개, 표준, 선택 (variation6)
-- 
--     Suppose instead that we add this rule:
-- 이번에는 다음 규칙을 추가한다고 하자.
-- 
--       | T_Funny5 :
--             |--  pred 0 }> \in Bool
-- 
--    Which of the above properties become false in the presence of
--    this rule?  For each one that does, give a counter-example.
-- 이 규칙을 추가하면 앞의 성질 중 무엇이 성립하지 않게 되는가? 각각에 대해 반례를 들자.
-- (* FILL IN HERE *)
-- *)
-- (** [] *)
-- 
-- (** **** Exercise: 3 stars, standard, optional (more_variations)
-- **** 연습문제: 별 3개, 표준, 선택 (more_variations)
-- 
--     Make up some exercises of your own along the same lines as
--     the ones above.  Try to find ways of selectively breaking
--     properties -- i.e., ways of changing the definitions that
--     break just one of the properties and leave the others alone.
-- 앞의 예를 따라 직접 몇 가지 문제를 만들어 보자. 정의를 바꿔서 다른 성질은 유지하면서 한 가지
-- 성질만 깨뜨릴 수 있는지 생각해 보자.
-- *)
-- (* FILL IN HERE
-- 
--     [] *)
-- 
-- (** **** Exercise: 1 star, standard (remove_pred0)
-- **** 연습문제: 별 1개, 표준 (remove_pred0)
-- 
--     The reduction rule [ST_Pred0] is a bit counter-intuitive: we
--     might feel that it makes more sense for the predecessor of [0] to
--     be undefined, rather than being defined to be [0].  Can we
--     achieve this simply by removing the rule from the definition of
--     [step]?  Would doing so create any problems elsewhere?
-- [ST_Pred0]은 다소 직관에 어긋난다. [0]의 직전 수를 [0]으로 정의하는 대신 아예 정의하지 않는 편이
-- 더 자연스러워 보일 수 있다. [step]에서 이 규칙만 빼면 그렇게 되는가? 다른 곳에 문제는 생기지
-- 않을까?
-- 
-- (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_remove_pred0  : option (nat*string) := None.
-- (** [] *)
-- 
-- (** **** Exercise: 4 stars, advanced (prog_pres_bigstep)
-- **** 연습문제: 별 4개, 심화 (prog_pres_bigstep)
-- 
--     Suppose our evaluation relation is defined in the big-step style.
--     State appropriate analogs of the progress and preservation
--     properties. (You do not need to prove them.)
-- 평가 관계를 큰 단계 방식으로 정의했다고 하자. 이에 맞는 진행성과 타입 보존의 명제를 각각
-- 서술하자. 증명할 필요는 없다.
-- 
--     Can you see any limitations of either of your properties?  Do they
--     allow for nonterminating programs?  Why might we prefer the
--     small-step semantics for stating preservation and progress?
-- 두 명제에는 어떤 한계가 있는가? 종료하지 않는 프로그램도 허용하는가? 진행성과 타입 보존을 서술할
-- 때 작은 단계 의미론을 선호할 만한 이유는 무엇인가?
-- 
-- (* FILL IN HERE *)
-- *)
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_prog_pres_bigstep : option (nat*string) := None.
-- (** [] *)
-- End TM.
-- 
-- (* 2026-08-24 09:57 *)
