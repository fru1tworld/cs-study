-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».Support.TS.StlcCommon
import SoftwareFoundation.«02_PLF».ch05_Smallstep

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Stlc: The Simply Typed Lambda-Calculus
-- # Stlc: 단순 타입 람다 계산

--  The simply typed lambda-calculus (STLC) is a tiny core calculus
--  embodying the key concept of *functional abstraction*. This concept
--  shows up in pretty much every real-world programming language in some
--  form (functions, procedures, methods, etc.).
-- 단순 타입 람다 계산(STLC)은 *함수 추상화*라는 핵심 개념을 담은 작은 계산 체계다. 실제 프로그래밍
-- 언어라면 거의 어디서나 함수, 프로시저, 메서드 같은 형태로 함수 추상화를 만날 수 있다.
--
--  We will follow exactly the same pattern as in the previous chapter when
--  formalizing this calculus (syntax, small-step semantics, typing rules)
--  and its main properties (progress and preservation). The new technical
--  challenges arise from the mechanisms of *variable binding* and
--  *substitution*. It will take some work to deal with these.
-- 이 계산 체계의 구문, 작은 단계 의미론, 타입 규칙과 그 주요 성질인 진행성과 보존성을 형식화하는
-- 순서는 앞 장과 같다. 다만 이번에는 *변수 바인딩*과 *치환*을 어떻게 다룰지가 새로운 과제다. 이를
-- 해결하려면 조금 더 작업이 필요하다.
--
--  The STLC lives in the lower-left front corner of the famous *lambda
--  cube* (also called the *Barendregt Cube*), which visualizes three sets
--  of features that can be added to its simple core:
-- 유명한 *람다 큐브*(*바렌드레흐트 큐브*라고도 한다)에서 STLC는 앞면 왼쪽 아래 꼭짓점에 놓인다. 이
-- 큐브는 단순한 핵심 계산 체계에 추가할 수 있는 기능 세 종류를 나타낸다.

--  Calculus of Constructions
--   type operators +--------+
--                 /|       /|
--                / |      / |
--  polymorphism +--------+  |
--               |  |     |  |
--               |  +-----|--+
--               | /      | /
--               |/       |/
--               +--------+ dependent types
--             STLC

--  Moving from bottom to top in the cube corresponds to adding
--  *polymorphic types* like `∀ α : Type, α → α`. Adding *just*
--  polymorphism gives us the famous Girard-Reynolds calculus, System F.
-- 아래에서 위로 이동하면 `∀ α : Type, α → α` 같은 *다형 타입*을 추가한다. 다형성*만* 추가한 것이
-- 지라르–레이놀즈의 유명한 계산 체계 System F다.
--
--  Moving from front to back corresponds to adding *type operators* like
--  `List`.
-- 앞에서 뒤로 이동하면 `List` 같은 *타입 연산자*를 추가한다.
--
--  Moving from left to right corresponds to adding *dependent types* like
--  `∀ n m : Nat, n = m`.
-- 왼쪽에서 오른쪽으로 이동하면 `∀ n m : Nat, n = m` 같은 *의존 타입*을 추가한다.
--
--  The top right corner on the back, which combines all three features, is
--  called the *Calculus of Constructions*. First studied by Coquand and
--  Huet, it forms the foundation of Lean's logic.
-- 뒷면 오른쪽 위 꼭짓점에서는 세 기능이 모두 만난다. 이를 *구성 계산*(Calculus of
-- Constructions)이라고 한다. 코캉과 위에가 처음 연구한 이 계산 체계는 Lean 논리의 토대다.

--  ## Overview
-- ## 개요

--  The STLC is built on some collection of *base types*: booleans,
--  numbers, strings, etc. The exact choice of base types doesn't matter
--  much — the definition of the language as well as its theoretical
--  properties work out the same no matter what we choose — so for the sake
--  of brevity let's take just `Bool` for the moment. In the next chapter
--  we'll see how to add more base types, and in later chapters we'll
--  enrich the pure STLC with other useful constructs like pairs, records,
--  subtyping, and mutable state.
-- STLC는 불리언, 수, 문자열과 같은 *기본 타입* 몇 가지에서 출발한다. 무엇을 기본 타입으로 택해도
-- 언어의 정의와 이론적 성질을 다루는 방식은 같으므로, 여기서는 간단히 `Bool`만 사용한다. 다음
-- 장에서는 기본 타입을 추가하는 방법을 살펴보고, 이후에는 순서쌍, 레코드, 부분 타입, 가변 상태
-- 등의 기능을 추가해 순수 STLC를 확장한다.
--
--  Starting from boolean constants and conditionals, we add three things:
-- 불리언 상수와 조건식에서 출발해 다음 세 가지를 추가한다.
--  - variables
-- - 변수
--  - function abstractions
-- - 함수 추상화
--  - application
-- - 함수 적용
--
--  This gives us the following collection of abstract syntax constructors
--  (written out first in informal BNF notation — we'll formalize it below)
--  for STLC terms `t`.
-- 이제 STLC의 항 `t`를 만드는 추상 구문 생성자는 다음과 같다. 먼저 비형식적인 BNF 표기로 쓰고
-- 아래에서 형식화한다.

--  t ::= x                     (variable)
--      | λ x : T . t           (abstraction)
--      | t t                   (application)
--      | true                  (constant true)
--      | false                 (constant false)
--      | if t then t else t    (conditional)

--  The Greek letter λ ("lambda") in a function abstraction `λx:T. t` is
--  what gives the calculus its name. The variable `x` is called the
--  *parameter* to the function; the term `t` is its *body*. The annotation
--  `:T` specifies the *type* of arguments that the function can be applied
--  to.
-- 함수 추상화 `λx:T. t`에 쓰이는 그리스 문자 λ(람다)에서 람다 계산이라는 이름이 나왔다. 변수 `x`를
-- 함수의 *매개변수*, 항 `t`를 *본문*이라고 한다. 표기 `:T`는 이 함수에 전달할 수 있는 인수의
-- *타입*을 지정한다.
--
--  The types of the STLC include `Bool`, which classifies the boolean
--  constants `true` and `false` as well as more complex computations that
--  yield booleans, plus *arrow types* that classify functions (as is the
--  case in Lean).
-- STLC의 타입에는 불리언 상수 `true`, `false`와 불리언 값을 내는 복합적인 계산을 분류하는 `Bool`이
-- 있다. Lean과 마찬가지로 함수는 *화살표 타입*으로 분류한다.

--  T ::= Bool
--      | T → T

--  Some examples of STLC terms:
-- STLC 항의 예를 살펴보자.

--   `λx:Bool. x`

--  The identity function for booleans.
-- 불리언의 항등 함수.

--   `(λx:Bool. x) true`

--  The identity function for booleans, applied to the boolean `true`.
-- 불리언 항등 함수를 불리언 값 `true`에 적용한 항.

--   `λx:Bool. if x then false else true`

--  The boolean "not" function.
-- 불리언 부정 함수.

--   `λx:Bool. true`

--  The constant function that takes every (boolean) argument to `true`.
-- 어떤 불리언 인수에도 `true`를 돌려주는 상수 함수.

--   `λx:Bool. λy:Bool. x`

--  A two-argument function that takes two booleans and returns the first
--  one.
-- 불리언 두 개를 받아 첫 번째 값을 돌려주는 함수.
--
--  (As in Lean, a two-argument function in the lambda-calculus is really a
--  one-argument function whose body is also a one-argument function.)
-- (Lean과 마찬가지로 람다 계산에서 인수 두 개를 받는 함수는 실제로 인수 하나를 받는 함수이고, 그
-- 본문이 다시 인수 하나를 받는 함수다.)

--   `(λx:Bool. λy:Bool. x) false true`

--  A two-argument function that takes two booleans and returns the first
--  one, applied to the booleans `false` and `true`.
-- 불리언 두 개를 받아 첫 번째 값을 돌려주는 함수에 `false`와 `true`를 차례로 적용한 항.
--
--  (As in Lean, application associates to the left — i.e., this expression
--  is parsed as `((λx:Bool. λy:Bool. x) false) true`.)
-- (Lean처럼 함수 적용은 왼쪽으로 결합한다. 따라서 이 식은 `((λx:Bool. λy:Bool. x) false) true`로
-- 해석한다.)

--   `λf:Bool → Bool. f (f true)`

--  A higher-order function that takes a *function* `f` (from booleans to
--  booleans) as an argument, applies `f` to `true`, and applies `f` again
--  to the result.
-- *함수* `f`(불리언에서 불리언으로 가는 함수)를 인수로 받아, `f`를 `true`에 적용하고 그 결과에
-- 다시 `f`를 적용하는 고차 함수.

--   `(λf:Bool → Bool. f (f true)) (λx:Bool. false)`

--  The same higher-order function, applied to the constantly `false`
--  function.
-- 같은 고차 함수를 언제나 `false`를 돌려주는 함수에 적용한 항.

--  The last two examples show, the STLC is a language of *higher-order*
--  functions: we can write down functions that take other functions as
--  arguments and/or return other functions as results.
-- 마지막 두 예처럼 STLC에서는 *고차* 함수를 쓸 수 있다. 다른 함수를 인수로 받거나 결과로 반환할 수
-- 있고, 두 가지를 함께 할 수도 있다.
--
--  The STLC doesn't provide any primitive syntax for defining *named*
--  functions: i.e., all functions are "anonymous." We'll see in chapter
--  MoreStlc that it is easy to add named functions — indeed, the
--  fundamental naming and binding mechanisms are exactly the same.
-- STLC에는 *이름 있는* 함수를 정의하는 기본 구문이 없으므로 모든 함수가 익명이다. MoreStlc 장에서
-- 보겠지만 함수에 이름을 붙이는 기능은 쉽게 추가할 수 있다. 이름을 짓고 바인딩하는 기본 원리가
-- 같기 때문이다.
--
--  Now reconsider our examples, each along with its type:
-- 이제 앞에서 본 각 예의 타입을 살펴보자.
--  - `λx:Bool. x` has type `Bool → Bool`
-- - `λx:Bool. x`의 타입은 `Bool → Bool`이다.
--  - `(λx:Bool. x) true` has type `Bool`
-- - `(λx:Bool. x) true`의 타입은 `Bool`이다.
--  - `λx:Bool. if x then false else true` has type `Bool → Bool`
-- - `λx:Bool. if x then false else true`의 타입은 `Bool → Bool`이다.
--  - `λx:Bool. true` has type `Bool → Bool`
-- - `λx:Bool. true`의 타입은 `Bool → Bool`이다.
--  - `λx:Bool. λy:Bool. x` has type `Bool → Bool → Bool` (i.e.,
--    `Bool → (Bool → Bool)`)
-- - `λx:Bool. λy:Bool. x`의 타입은 `Bool → Bool → Bool`, 즉 `Bool → (Bool → Bool)`이다.
--  - `(λx:Bool. λy:Bool. x) false true` has type `Bool`
-- - `(λx:Bool. λy:Bool. x) false true`의 타입은 `Bool`이다.
--
--  The last two, higher-order examples are left off the list on purpose —
--  working out their types is the subject of the quizzes that follow.
-- 마지막 고차 함수 예 두 개는 일부러 목록에서 뺐다. 이어지는 퀴즈에서 타입을 직접 구해 보자.

--   ----------------------------------------

--  _Quiz:_

--  What is the type of the following term?
-- 다음 항의 타입은 무엇인가?
--
--      λf:Bool → Bool. f (f true)
--
--  (A) `Bool → (Bool → Bool)`
--
--  (B) `(Bool → Bool) → Bool`
--
--  (C) `Bool → Bool`
--
--  (D) `Bool`
--
--  (E) none of the above
-- (E) 위 보기 중 없음

--   ----------------------------------------

--  _Quiz:_

--  How about the type of this one?
-- 이번 항의 타입은 무엇인가?
--
--      (λf:Bool → Bool. f (f true)) (λx:Bool. false)
--
--  (A) `Bool → (Bool → Bool)`
--
--  (B) `(Bool → Bool) → Bool`
--
--  (C) `Bool → Bool`
--
--  (D) `Bool`
--
--  (E) none of the above
-- (E) 위 보기 중 없음

--   ----------------------------------------

--  ## Syntax
-- ## 구문

--  We next formalize the syntax of the STLC.
-- 이제 STLC의 구문을 형식화한다.

namespace Stlc

open scoped MyGetElem

--  ### Types
-- ### 타입

inductive Ty where
  | bool
  | arrow (τ₁ τ₂ : Ty)

--  ### Terms
-- ### 항

inductive Tm where
  | var (x : String)
  | app (t₁ t₂ : Tm)
  | abs (x : String) (τ : Ty) (t : Tm)
  | tru
  | fls
  | ite (c t e : Tm)

--  The constructors above give us a precise representation of STLC syntax,
--  but expressions written directly with them quickly become hard to read.
--  We need some notation magic to set up the concrete syntax, as we did in
--  the Types chapter...
-- 위 생성자로 STLC 구문을 정확하게 표현할 수 있지만, 생성자만으로 식을 쓰면 금세 읽기가
-- 어려워진다. Types 장에서처럼 구체 구문을 위한 표기법을 마련하자.
--
--  We will write STLC syntax inside `<{ ... }>` brackets. For example,
--  `<{ λ X : Bool . X }>` represents the term
--  `Tm.abs "X" Ty.bool (Tm.var "X")`.
-- STLC 구문은 `<{ ... }>`로 감싼다. 예를 들어 `<{ λ X : Bool . X }>`는
-- `Tm.abs "X" Ty.bool (Tm.var "X")`를 나타낸다.
--
--  This notation must also support definitions and proofs about an
--  *arbitrary* piece of STLC syntax. For example, a theorem may introduce
--  Lean variables `t : Tm` and `τ : Ty`, representing an arbitrary STLC
--  term and type. Inside the brackets, we can then write
--  `<{ λ X : τ . t }>`. Here `X` is the name of a variable in the STLC
--  term being represented, while `τ` and `t` refer to the Lean variables
--  in the surrounding theorem.
-- 이 표기로 *임의의* STLC 구문에 대한 정의나 증명도 쓸 수 있어야 한다. 정리에서 Lean 변수 `t : Tm`과
-- `τ : Ty`로 임의의 STLC 항과 타입을 나타낸다고 하자. 이제 `<{ λ X : τ . t }>`라고 쓸 수 있다.
-- 여기서 `X`는 표현하려는 STLC 항의 변수 이름이고 `τ`, `t`는 그 정리에서 선언한 Lean 변수다.
--
--  The notation distinguishes these two uses by naming convention, which
--  we will follow throughout the STLC chapters:
-- 이 두 용법을 구별하기 위해 STLC를 다루는 장 전체에서 다음 명명 관례를 사용한다.
--  - A name beginning with a capital Latin letter is taken literally as a
--    name in the STLC syntax. Thus `X`, `Y`, and `Z` are STLC term
--    variables. Such a name must be a single Lean identifier and cannot
--    contain a dot. In languages with named base types, which we will see
--    in the Sub chapter, names such as `A`, `Int`, and `Bool` name those
--    types.
-- - 라틴 대문자로 시작하는 이름은 STLC의 이름을 그대로 나타낸다. 예를 들어 `X`, `Y`, `Z`는 STLC 항
-- 변수다. 이런 이름은 점을 포함하지 않는 하나의 Lean 식별자여야 한다. Sub 장에서 다룰 언어처럼
-- 기본 타입에 이름을 붙일 수 있다면 `A`, `Int`, `Bool`도 그런 타입의 이름이다.
--  - A name beginning with a lowercase letter or a Greek letter refers to
--    a Lean variable in the surrounding definition or proof. This lets us
--    use the usual names `x` and `y` for strings, `t` and `u` for terms,
--    `τ` for types, and `Γ` for contexts without additional punctuation.
-- - 소문자나 그리스 문자로 시작하는 이름은 현재 정의나 증명에 있는 Lean 변수를 가리킨다. 그래서
-- 다른 기호를 덧붙이지 않아도 문자열은 `x`, `y`, 항은 `t`, `u`, 타입은 `τ`, 문맥은 `Γ`로 표기할 수
-- 있다.
--  - To insert a larger Lean expression, prefix it with `~`. For example,
--    `<{ ~(Tm.var "X") t }>` inserts the expression `Tm.var "X"` as the
--    function and the Lean variable `t` as its argument. The same escape
--    is needed to insert a capitalized Lean variable, since an unescaped
--    capitalized name is assumed to be an STLC name.
-- - 더 큰 Lean 식을 삽입하려면 앞에 `~`를 붙인다. 예를 들어 `<{ ~(Tm.var "X") t }>`에서는
-- `Tm.var "X"`라는 식이 함수 자리에, Lean 변수 `t`가 인수 자리에 들어간다. 대문자로 시작하는 Lean
-- 변수를 넣을 때도 같은 표시가 필요하다. 그렇지 않으면 STLC 이름으로 해석된다.
--
--  This capitalization convention applies to actual variable names in
--  concrete STLC examples and inside `<{ ... }>` brackets. In grammars,
--  inference rules, and general explanations, symbols such as `x`, `t`,
--  and `T` instead stand for an arbitrary variable name, term, or type. We
--  keep the conventional lowercase notation for these schematic symbols.
-- 이 대소문자 관례는 구체적인 STLC 예제의 변수 이름과 `<{ ... }>` 안에서 적용된다. 문법, 추론
-- 규칙, 일반 설명에서 `x`, `t`, `T` 같은 기호는 임의의 변수 이름, 항, 타입을 나타낸다. 이렇게 구문
-- 전체를 대신하는 기호에는 통상적인 소문자 표기를 유지한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
syntax:50 "if " stlcTm:51 " then " stlcTm:50 " else " stlcTm:50 : stlcTm

namespace Elab

open StlcCommon
open Lean Meta Elab Term

def language : Language where
  tyType := ``Ty
  tmType := ``Tm
  arrowCtor := ``Ty.arrow
  varCtor := ``Tm.var
  appCtor := ``Tm.app
  absCtor := ``Tm.abs

  -- defined later
-- 뒤에서 정의한다.
  subst := `Stlc.subst
  hasType := `Stlc.HasType

def boolTyHandler : TyElabHandler :=
  fun _recur k T => do
    match T with
    | `(stlcTy| Bool) =>
        return mkConst ``Ty.bool
    | _ => k T

def tyHandlers : TyElabHandler :=
  boolTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def boolTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| true) => do
        return (mkConst ``Tm.tru, free)
    | `(stlcTm| false) => do
        return (mkConst ``Tm.fls, free)
    | `(stlcTm| Bool) => do
        throwError "`Bool` is not a valid term."
    | `(stlcTm| if $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite) c t e, free)
    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  boolTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    let `(<{ $q:stlcQuoted }>) := stx
      | throwUnsupportedSyntax
    elabQuoted language elabTy elabTm elabCtx q expectedType?

end Elab

open scoped Elab

namespace Delab

open StlcCommon Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.bool]
private def Ty.unexpandBool : Unexpander
  | _ => do
    let T ← `(stlcTy| $(mkIdent `Bool):ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Tm.tru]
private def Tm.unexpandTru : Unexpander
  | _ => do
    let t ← `(stlcTm| $(mkIdent `true):ident)
    `(<{ $t:stlcTm }>)

@[app_unexpander Tm.fls]
private def Tm.unexpandFls : Unexpander
  | _ => do
    let t ← `(stlcTm| $(mkIdent `false):ident)
    `(<{ $t:stlcTm }>)

private def reservedNames : String → Bool
  | "true" | "false" | "Bool" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander := Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.ite]
private def Tm.unexpandIte : Unexpander
  | `($_ $c $t $e) =>
      `(<{ if $(getTm c) then $(getTm t) else $(getTm e) }>)
  | _ => throw ()

end Delab
--  END DETAILS
-- 세부 설명 끝

--  Here are the terms we will use as running examples, written in the new
--  notation:
-- 새 표기로 이 장에서 계속 사용할 예제 항을 써 보자.

abbrev idB := <{ λ X : Bool . X }>

abbrev idBB := <{ λ X : Bool → Bool . X }>

abbrev idBBBB := <{ λ X : (Bool → Bool) → (Bool → Bool) . X }>

abbrev k := <{ λ X : Bool . λ Y : Bool . X }>

abbrev notB := <{ λ X : Bool . if X then false else true }>

--  Note that an abstraction `λ x : T . t` (formally, `Tm.abs` applied to
--  `x`, `T`, and `t`) is always annotated with the type `T` of its
--  parameter, in contrast to Lean (and other functional languages like ML,
--  Haskell, etc.), which use type inference to fill in missing
--  annotations. We're not considering type inference at all here.
-- 추상화 `λ x : T . t`(형식적으로는 `Tm.abs`에 `x`, `T`, `t`를 적용한 항)에는 매개변수의 타입 `T`를
-- 항상 적는다. Lean이나 ML, Haskell과 같은 함수형 언어에서는 생략된 타입을 추론할 수 있지만
-- 여기서는 타입 추론을 다루지 않는다.

--  ## Operational Semantics
-- ## 연산 의미론

--  To define the small-step semantics of STLC terms, we begin, as always,
--  by defining the set of values. Next, we define the critical notions of
--  *free variables* and *substitution*, which are used in the reduction
--  rule for application expressions. And finally we give the small-step
--  relation itself.
-- STLC 항의 작은 단계 의미론을 정의하려면 먼저 값의 집합을 정한다. 그런 다음 함수 적용의 축약
-- 규칙에 필요한 *자유 변수*와 *치환*을 정의하고, 마지막으로 작은 단계 관계 자체를 정의한다.

--  ### Values
-- ### 값

--  To define the values of the STLC, we have a few cases to consider.
-- STLC에서 무엇을 값으로 볼지 몇 가지 경우로 나누어 보자.
--
--  First, for the boolean part of the language, the situation is clear:
--  `true` and `false` are the only values. An `if` expression is never a
--  value.
-- 첫째, 불리언에 대해서는 명확하다. `true`와 `false`만 값이고 `if` 식은 값이 아니다.
--
--  Second, an application is not a value: it represents a function being
--  invoked on some argument, which clearly still has work left to do.
-- 둘째, 함수 적용은 인수에 대해 함수를 호출하는 계산이 아직 남아 있으므로 값이 아니다.
--
--  Third, for abstractions, we have a choice:
-- 셋째, 추상화에 대해서는 두 가지 선택이 가능하다.
--  - We can say that `λx:T. t` is a value only when `t` is a value — i.e.,
--    only if the function's body has been reduced (as much as it can be
--    without knowing what argument it is going to be applied to).
-- - `t`가 값일 때만 `λx:T. t`도 값이라고 정할 수 있다. 즉 어떤 인수가 들어올지 몰라도 줄일 수 있는
-- 데까지 함수 본문을 축약한다.
--  - Or we can say that `λx:T. t` is always a value, no matter whether `t`
--    is one or not — in other words, we can say that reduction stops at
--    abstractions.
-- - 또는 `t`가 값인지와 무관하게 `λx:T. t`를 항상 값이라고 정할 수 있다. 이 경우 축약은 추상화에서
-- 멈춘다.
--
--  Our usual way of evaluating expressions in Lean makes the first choice
--  — for example,
-- Lean에서 흔히 쓰는 식 평가 방식은 첫 번째 선택을 따른다. 예를 들어

#reduce fun _x : Bool => 3 + 4

--  yields:
-- 다음 결과가 나온다.
--
--      fun _x => 7
--
--  But Lean is rather unusual in this respect. Most functional programming
--  languages make the second choice — reduction of a function's body only
--  begins when the function is actually applied to an argument.
-- 이 점에서 Lean은 조금 특별하다. 대부분의 함수형 프로그래밍 언어는 두 번째 방식을 택해 함수가
-- 실제로 인수에 적용될 때부터 본문을 축약한다.
--
--  We also make the second choice here.
-- 여기서도 두 번째 방식을 택한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (`#reduce` vs. `#eval` -- same but different)
--  Both `#reduce` and `#eval` compute the same thing, but `#reduce` can be
--  used in some circumstances that `#eval` cannot. This is because `#eval`
--  compiles and executes the code that it is given, which requires a
--  printable representation of the final result. However, the typeclasses
--  `#eval` tries to use to get this representation — `ToExpr`, `Repr`, and
--  `ToString` — are not defined for function types like `Bool → Nat`. The
--  `#reduce` directive simplifies its argument using the Lean kernel,
--  which then prints it like it does any `Expr`, so no special typeclasses
--  are needed.
--  END DETAILS
-- 건너뛰어도 되는 세부 설명. `#reduce`와 `#eval`이 계산하는 내용은 같지만 `#eval`을 쓸 수 없는
-- 곳에서도 `#reduce`를 쓸 수 있다. `#eval`은 코드를 컴파일해 실행하고 결과를 출력할 표현을 구한다.
-- 이때 사용하는 타입클래스 `ToExpr`, `Repr`, `ToString`은 `Bool → Nat` 같은 함수 타입에 정의되어
-- 있지 않다. 반면 `#reduce`는 Lean 커널로 인수를 단순화한 뒤 일반 `Expr`처럼 출력하므로 특별한
-- 타입클래스가 필요 없다. 세부 설명 끝.

inductive Tm.IsValue : Tm → Prop where
  | abs (x : String) (τ₂ : Ty) (t₁ : Tm) :
      IsValue <{ λ x : τ₂ . t₁ }>
  | tru : IsValue <{ true }>
  | fls : IsValue <{ false }>

-- for later use with `normalize`
-- 나중에 `normalize`에서 사용한다.
attribute [StlcEval] Tm.IsValue.abs Tm.IsValue.tru Tm.IsValue.fls

--  The example terms named above are all abstractions, hence all values.
--  We record that once each, so that the reduction examples can cite the
--  fact by name instead of unfolding the definition again at every use.
-- 앞에서 이름을 붙인 예제 항들은 모두 추상화이므로 값이다. 매번 정의를 다시 펼치지 않고 이름으로
-- 인용할 수 있도록 각각 값이라는 사실을 기록해 둔다.
--
--  Here `..` tells Lean to fill in the constructor's remaining explicit
--  arguments (the abstraction's parameter name, type, and body) with
--  underscores, to be found by unifying against the goal.
-- 여기서 `..`는 생성자의 나머지 명시적 인수인 매개변수 이름, 타입, 본문을 밑줄로 채우라고 Lean에
-- 지시한다. 실제 인수는 목표와의 단일화로 정해진다.

theorem idB_value : Tm.IsValue idB := by exact .abs ..
theorem idBB_value : Tm.IsValue idBB := by exact .abs ..
theorem notB_value : Tm.IsValue notB := by exact .abs ..

--  ### STLC Programs
-- ### STLC 프로그램

--  Finally, we must consider what constitutes a *complete* program.
-- 마지막으로 무엇을 *완전한* 프로그램이라 할지 정하자.
--
--  Intuitively, a "complete program" must not refer to any undefined
--  variables. (We'll formally define the *free* variables of an STLC term
--  in the StlcProp chapter.) A complete program, then, is one that is
--  *closed* — that is, that contains no free variables.
-- 직관적으로 완전한 프로그램은 정의되지 않은 변수를 참조해서는 안 된다. STLC 항의 *자유* 변수는
-- StlcProp 장에서 형식적으로 정의한다. 완전한 프로그램은 *닫힌* 프로그램, 즉 자유 변수가 하나도
-- 없는 프로그램이다.
--
--  (Conversely, a term that may contain free variables is often called an
--  *open term*.)
-- (반대로 자유 변수가 있을 수 있는 항을 흔히 *열린 항*이라 부른다.)
--
--  Having made the choice not to reduce under abstractions, we don't need
--  to worry about whether variables are values, since we'll always be
--  reducing programs "from the outside in," and that means the `step`
--  relation will always be working with closed terms.
-- 추상화 안에서 축약하지 않기로 했으므로 변수가 값인지 따질 필요는 없다. 프로그램은 언제나
-- 바깥쪽에서 안쪽으로 축약하며, 따라서 `step` 관계가 다루는 항은 항상 닫혀 있다.

--  ### Substitution
-- ### 치환

--  Now we come to the heart of the STLC: the operation of *substituting*
--  one term for a variable in another term. This operation is used below
--  to define the operational semantics of function application, where we
--  will need to substitute the argument term for the function parameter in
--  the function's body. For example, we reduce
-- 이제 STLC의 핵심인 *치환*을 살펴보자. 한 항 안의 변수를 다른 항으로 바꾸는 연산이다. 아래에서
-- 함수 적용의 연산 의미론을 정의할 때는 함수 본문에서 매개변수를 인수 항으로 치환한다. 예를 들어
-- 다음 식은
--
--      (λX:Bool. if X then true else X) false
--
--  to
-- 다음은 이를 단순화한 명령열이다.
--
--      if false then true else false
--
--  by substituting `false` for the parameter `X` in the body of the
--  function.
-- 함수 본문의 매개변수 `X`를 `false`로 치환해 축약한다.
--
--  In general, we need to be able to substitute some given term `s` for
--  occurrences of some variable `x` in another term `t`. Informally, this
--  is written `[x:=s]t` and pronounced "substitute `s` for `x` in `t`."
-- 일반적으로는 항 `t` 안에 나타나는 변수 `x`를 주어진 항 `s`로 바꿀 수 있어야 한다. 이를
-- 비형식적으로 `[x:=s]t`라 쓰고 “`t`에서 `x`를 `s`로 치환한다”라고 읽는다.
--
--  Here are some examples:
-- 몇 가지 예를 보자.
--  - `[X:=true] (if X then true else false)` yields
--    `if true then true else false`
-- - `[X:=true] (if X then true else false)`의 결과는 `if true then true else false`다.
--  - `[X:=true] X` yields `true`
-- - `[X:=true] X`의 결과는 `true`다.
--  - `[X:=true] (if X then X else Y)` yields `if true then true else Y`
-- - `[X:=true] (if X then X else Y)`의 결과는 `if true then true else Y`다.
--  - `[X:=true] Y` yields `Y`
-- - `[X:=true] Y`의 결과는 `Y`다.
--  - `[X:=true] false` yields `false` (vacuous substitution)
-- - `[X:=true] false`의 결과는 `false`다. 치환할 변수가 없기 때문이다.
--  - `[X:=true] (λY:Bool. if Y then X else false)` yields
--    `λY:Bool. if Y then true else false`
-- - `[X:=true] (λY:Bool. if Y then X else false)`의 결과는 `λY:Bool. if Y then true else false`다.
--  - `[X:=true] (λY:Bool. X)` yields `λY:Bool. true`
-- - `[X:=true] (λY:Bool. X)`의 결과는 `λY:Bool. true`다.
--  - `[X:=true] (λY:Bool. Y)` yields `λY:Bool. Y`
-- - `[X:=true] (λY:Bool. Y)`의 결과는 `λY:Bool. Y`다.
--  - `[X:=true] (λX:Bool. X)` yields `λX:Bool. X`
-- - `[X:=true] (λX:Bool. X)`의 결과는 `λX:Bool. X`다.
--
--  The last example is illuminating: substituting `X` with `true` in
--  `λX:Bool. X` does *not* yield `λX:Bool. true`! The reason for this is
--  that the `X` in the body of `λX:Bool. X` is *bound* by the abstraction:
--  it is a new, local name that just happens to be spelled the same as
--  some global name `X`.
-- 마지막 예에 주목하자. `λX:Bool. X`에서 `X`를 `true`로 치환해도 결과는 `λX:Bool. true`가
-- *아니다*. `λX:Bool. X`의 본문에 있는 `X`는 이 추상화에 *바인딩*되어 있다. 바깥의 이름 `X`와
-- 철자만 같을 뿐 새로 도입한 지역 이름이다.
--
--  Here is the definition, informally...
-- 먼저 비형식적으로 정의하면 다음과 같다.
--
--      [x:=s]x               = s
--      [x:=s]y               = y                     if x ≠ y
--      [x:=s](λx:T. t)       = λx:T. t
--      [x:=s](λy:T. t)       = λy:T. [x:=s]t         if x ≠ y
--      [x:=s](t₁ t₂)         = ([x:=s]t₁) ([x:=s]t₂)
--      [x:=s]true            = true
--      [x:=s]false           = false
--      [x:=s](if t₁ then t₂ else t₃) =
--                      if [x:=s]t₁ then [x:=s]t₂ else [x:=s]t₃
--
--  ... and formally:
-- 이를 형식적으로 쓰면 다음과 같다.

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  | .tru => .tru
  | .fls => .fls
  | .ite t₁ t₂ t₃ =>
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }>

--  Note that due to an unfortunate limitation of Lean's notation system,
--  we must use constructor names for match statements rather than our
--  custom syntax.
-- Lean 표기 체계의 제약 때문에 match 식에서는 사용자 정의 구문 대신 생성자 이름을 써야 한다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst
--  END DETAILS
-- 세부 설명 끝

--  As we did for the evaluators in the Slang chapter, we pair the
--  definition with one *simplification lemma* per constructor, saying how
--  `subst` behaves on that constructor. The variable and abstraction cases
--  each need two lemmas, since substitution treats a bound name
--  differently depending on whether it is the name being substituted for.
-- Slang 장의 평가 함수에서 했듯이 각 생성자에 대해 `subst`의 동작을 알려 주는 *단순화 보조정리*를
-- 하나씩 둔다. 변수와 추상화에는 각각 두 개가 필요하다. 바인딩한 이름이 치환할 이름과 같은지에
-- 따라 치환의 동작이 달라지기 때문이다.

section
variable (x y : String) (s t t₁ t₂ t₃ : Tm) (τ : Ty)

@[simp] theorem subst_var_eq : <{ [x := s] ~(Tm.var x) }> = s := by
  simp [subst]

@[simp] theorem subst_var_ne (h : x ≠ y) :
    <{ [x := s] ~(Tm.var y) }> = .var y := by
  simp [subst, h]

@[simp] theorem subst_abs_eq :
    <{ [x := s] (λ x : τ . t) }> = <{ λ x : τ . t }> := by
  simp [subst]

@[simp] theorem subst_abs_ne (h : x ≠ y) :
    <{ [x := s] (λ y : τ . t) }> = <{ λ y : τ . [x := s] t }> := by
  simp [subst, h]

@[simp] theorem subst_app :
    <{ [x := s] (t₁ t₂) }> = <{ ([x := s] t₁) ([x := s] t₂) }> := by rfl

@[simp] theorem subst_tru : <{ [x := s] true }> = <{ true }> := by rfl

@[simp] theorem subst_fls : <{ [x := s] false }> = <{ false }> := by rfl

@[simp] theorem subst_ite :
    <{ [x := s] (if t₁ then t₂ else t₃) }> =
      <{ if [x := s] t₁ then [x := s] t₂ else [x := s] t₃ }> := by rfl
end

--  As a sanity check, here are formal versions of two of the substitution
--  examples given above:
-- 앞에서 본 두 치환 예를 형식화해 정의를 확인해 보자.

example : <{ [X := true] (if X then true else false) }> =
    <{ if true then true else false }> := by rfl

example : <{ [X := true] (λ Y : Bool . if Y then X else false) }> =
    <{ λ Y : Bool . if Y then true else false }> := by rfl

--   ----------------------------------------

--  _Quiz:_

--  What is the result of the following substitution?
-- 다음 치환의 결과는 무엇인가?
--
--      [X:=s](λY:T₁. X (λX:T₂. X))
--
--  (1) `(λY:T₁. X (λX:T₂. X))`
--
--  (2) `(λY:T₁. s (λX:T₂. s))`
--
--  (3) `(λY:T₁. s (λX:T₂. X))`
--
--  (4) none of the above
-- (4) 위 보기 중 없음

--   ----------------------------------------

--  *Technical note*: Substitution becomes trickier to define if we
--  consider the case where `s`, the term being substituted for a variable
--  in some other term, may itself contain free variables. We say that `s`
--  is an *open* term.
-- *기술적 참고.* 어떤 항의 변수 자리에 대입할 항 `s` 자체에 자유 변수가 들어 있으면 치환을
-- 정의하기가 더 까다롭다. 자유 변수가 들어 있는 `s`를 *열린* 항이라고 한다.
--
--  Here is an example. Using the above definition to substitute the open
--  term
-- 예를 들어 앞의 정의로 다음 열린 항을
--
--      s = λX:Bool. R
--
--  (where `R` is a *free* reference to some global resource) for the free
--  variable `Z` in the term
-- (여기서 `R`은 전역 자원에 대한 *자유* 참조다) 다음 항의 자유 변수 `Z` 자리에 넣는다고 하자.
--
--      t = λR:Bool. Z
--
--  where `R` is a bound variable, we would get
-- 여기서 `R`은 바인딩된 변수다. 치환하면 다음을 얻는다.
--
--      λR:Bool. λX:Bool. R
--
--  where the free reference to `R` in `s` has been "captured" by the
--  binder at the beginning of `t`.
-- 그 결과 `s`에서 자유로웠던 `R` 참조가 `t`의 맨 앞에 있는 바인더에 “포획”된다.
--
--  Why would this be bad? Because it violates the principle that the names
--  of bound variables do not matter. For example, if we rename the bound
--  variable in `t`, e.g., let
-- 왜 문제일까? 바인딩된 변수의 이름은 의미에 영향을 주지 않아야 하기 때문이다. 예를 들어 `t`의
-- 바인딩된 변수 이름을 다음처럼 바꾸면
--
--      t' = λW:Bool. Z
--
--  then `[Z:=s]t'` is
-- `[Z:=s]t'`는 다음과 같다.
--
--      λW:Bool. λX:Bool. R
--
--  which does not behave the same as the substitution in the original `t`:
-- 이 결과는 원래 `t`에서 치환했을 때와 다르게 동작한다.
--
--      [Z:=s]t = λR:Bool. λX:Bool. R
--
--  That is, renaming a bound variable in `t` would change how `t` behaves
--  under our simple substitution. So substitution gets more complicated in
--  that setting, but fortunately we don't have that problem in our STLC
--  variant.
-- 즉 단순한 치환을 쓰면 `t`에서 바인딩된 변수의 이름을 바꾸는 것만으로 동작이 달라질 수 있다. 이런
-- 상황에서 올바른 치환은 더 복잡하지만 여기서 다루는 STLC에는 이 문제가 없다.
--
--  Fortunately, since we are only interested here in defining the `step`
--  relation on *closed* terms (i.e., terms like `λX:Bool. X` that include
--  binders for all of the variables they mention), we can sidestep this
--  extra complexity, but it must be dealt with when formalizing richer
--  languages.
-- 여기서 `step` 관계는 *닫힌* 항에 대해서만 정의한다. 예컨대 `λX:Bool. X`는 사용하는 모든 변수에
-- 바인더가 있다. 그래서 이 복잡한 문제를 피할 수 있다. 더 풍부한 언어를 형식화할 때는 이를
-- 처리해야 한다.

--  ### Exercise (3 stars): substi_correct ⭐⭐⭐
-- ### 연습문제(별 3개): substi_correct ⭐⭐⭐

--  The definition that we gave above defines substitution as a *function*.
--  Suppose, instead, we wanted to define substitution as an inductive
--  *relation* `Substi`. We've begun the definition by providing the
--  `inductive` header and one of the constructors; your job is to fill in
--  the rest of the constructors and prove that the relation you've defined
--  coincides with the function given above.
-- 위에서는 치환을 *함수*로 정의했다. 이번에는 귀납적 *관계* `Substi`로 정의해 보자. `inductive`
-- 머리와 생성자 하나를 제시해 두었다. 나머지 생성자를 채우고, 완성한 관계가 앞의 함수와 일치함을
-- 증명하라.

inductive Substi (s : Tm) (x : String) : Tm → Tm → Prop where
  | var1 :
      Substi s x (.var x) s
--  FILL IN HERE

theorem substi_correct (s : Tm) (x : String) (t t' : Tm) :
    <{ [x := s] t }> = t' ↔ Substi s x t t' := by
  sorry

--  ### Reduction
-- ### 축약

--  The small-step reduction relation for STLC now follows the same pattern
--  as the ones we have seen before. Intuitively, to reduce a function
--  application, we first reduce its left-hand side (the function) until it
--  becomes an abstraction; then we reduce its right-hand side (the
--  argument) until it is also a value; and finally we substitute the
--  argument for the bound variable in the body of the abstraction. This
--  last rule, written informally as
-- STLC의 작은 단계 축약 관계도 앞에서 본 방식을 따른다. 함수 적용을 축약하려면 먼저 왼쪽(함수)을
-- 추상화가 될 때까지 축약하고, 다음으로 오른쪽(인수)을 값이 될 때까지 축약한다. 마지막으로 추상화
-- 본문에서 바인딩된 변수를 그 인수로 치환한다. 이 마지막 규칙을 비형식적으로 쓰면 다음과 같으며,
--
--      (λx:T. t₁₂) v₂ ⟶ [x:=v₂] t₁₂
--
--  is traditionally called *beta-reduction*.
-- 이를 전통적으로 *베타 축약*이라고 한다.
--
--            v.IsValue
--      ---------------------- (appAbs)
--      (λx:T. t) v ⟶ [x:=v]t
--
--               t₁ ⟶ t₁'
--      ---------------------  (app1)
--            t₁ t₂ ⟶ t₁' t₂
--
--           v.IsValue
--               t₂ ⟶ t₂'
--      ---------------------  (app2)
--            v₁ t₂ ⟶ v₁ t₂'
--
--  ... plus the usual rules for conditionals:
-- 여기에 조건식의 일반적인 규칙도 추가한다.
--
--                ------------------------------            (ifTrue)
--                (if true then t₁ else t₂) ⟶ t₁
--
--               -------------------------------            (ifFalse)
--               (if false then t₁ else t₂) ⟶ t₂
--
--                           t₁ ⟶ t₁'
--      --------------------------------------------------- (ifStep)
--      (if t₁ then t₂ else t₃) ⟶ (if t₁' then t₂ else t₃)
--
--  This is *call by value* reduction: to reduce an application `(t₁ t₂)`,
--  we
-- 이 방식은 *값에 의한 호출*이다. 적용 `(t₁ t₂)`를 축약하는 순서는 다음과 같다.
--  - first reduce `t₁` to a value: a function `λx:T. t`
-- - 먼저 `t₁`을 값, 즉 함수 `λx:T. t`로 축약한다.
--  - then reduce the argument `t₂` to a value `v`
-- - 다음으로 인수 `t₂`를 값 `v`로 축약한다.
--  - then reduce the application itself by substituting `v` for the bound
--    variable `x` in the body `t`.
-- - 마지막으로 본문 `t`에서 바인딩된 변수 `x`를 `v`로 치환하여 적용 자체를 축약한다.
--
--  Formally:
-- 형식적으로 적으면 다음과 같다.

section
set_option hygiene false in
local notation:40 t:41 " ⟶ " t':41 => Step t t'

inductive Step : Tm → Tm → Prop where
  | appAbs (x : String) (τ : Ty) (t v : Tm) (hv : v.IsValue) :
      <{ (λ x : τ . t) v }> ⟶ <{ [x := v] t }>
  | app1 (t₁ t₁' t₂ : Tm) (h : t₁ ⟶ t₁') :
      <{ t₁ t₂ }> ⟶ <{ t₁' t₂ }>
  | app2 (v₁ t₂ t₂' : Tm) (hv : v₁.IsValue) (h : t₂ ⟶ t₂') :
      <{ v₁ t₂ }> ⟶ <{ v₁ t₂' }>
  | ifTrue (t₁ t₂ : Tm) :
      <{ if true then t₁ else t₂ }> ⟶ t₁
  | ifFalse (t₁ t₂ : Tm) :
      <{ if false then t₁ else t₂ }> ⟶ t₂
  | ifStep (t₁ t₁' t₂ t₃ : Tm) (h : t₁ ⟶ t₁') :
      <{ if t₁ then t₂ else t₃ }> ⟶ <{ if t₁' then t₂ else t₃ }>
end

scoped notation:40 t:41 " ⟶ " t':41 => Step t t'
scoped notation:40 t:41 " ⟶* " t':41 => Multi Step t t'

attribute [StlcEval] Step.appAbs Step.app1 Step.app2
attribute [StlcEval] Step.ifTrue Step.ifFalse Step.ifStep

--  As in the Smallstep chapter, `⟶*` is the multi-step closure of `⟶` —
--  that is, `Multi` applied to this chapter's step relation. We inherit
--  its reflexivity lemma along with it, so a zero-step execution goal
--  `t ⟶* t` is closed by `rfl`.
-- Smallstep 장에서처럼 `⟶*`는 `⟶`의 다단계 폐포, 즉 이 장의 한 단계 관계에 `Multi`를 적용한
-- 것이다. 반사성 보조정리도 사용할 수 있으므로 0단계 실행 목표 `t ⟶* t`는 `rfl`로 끝난다.

--   ----------------------------------------

--  _Quiz:_

--  What does the following term step to?
-- 다음 항을 한 단계 축약하면 무엇이 되는가?
--
--      (λX:Bool → Bool. X) (λX:Bool. X) ⟶ ???
--
--  (A) `λX:Bool. X`
--
--  (B) `λX:Bool → Bool. X`
--
--  (C) `(λX:Bool → Bool. X) (λX:Bool. X)`
--
--  (D) none of the above
-- (D) 위 보기 중 없음

--   ----------------------------------------

--  _Quiz:_

--  What does the following term step to?
-- 다음 항을 한 단계 축약하면 무엇이 되는가?
--
--      (λX:Bool → Bool. X)
--          ((λX:Bool → Bool. X) (λX:Bool. X)) ⟶ ???
--
--  (A) `λX:Bool. X`
--
--  (B) `λX:Bool → Bool. X`
--
--  (C) `(λX:Bool → Bool. X) (λX:Bool. X)`
--
--  (D) `(λX:Bool → Bool. X) ((λX:Bool → Bool. X) (λX:Bool. X))`
--
--  (E) none of the above
-- (E) 위 보기 중 없음

--   ----------------------------------------

--  _Quiz:_

--  What does the following term *normalize* to?
-- 다음 항의 *정규형*은 무엇인가?
--
--      (λX:Bool → Bool. X) notB true ⟶* ???
--
--  where `notB` abbreviates `λX:Bool. if X then false else true`
-- 여기서 `notB`는 `λX:Bool. if X then false else true`의 약칭이다.
--
--  (A) `λX:Bool. X`
--
--  (B) `true`
--
--  (C) `false`
--
--  (D) `notB`
--
--  (E) none of the above
-- (E) 위 보기 중 없음

--   ----------------------------------------

--  _Quiz:_

--  What does the following term normalize to?
-- 다음 항을 정규화하면 무엇이 되는가?
--
--      (λX:Bool. X) (notB true) ⟶* ???
--
--  (A) `λX:Bool. X`
--
--  (B) `true`
--
--  (C) `false`
--
--  (D) `notB true`
--
--  (E) none of the above
-- (E) 위 보기 중 없음

--   ----------------------------------------

--  ### Examples
-- ### 예제

--  Example:
-- 예:
--
--      (λX:Bool → Bool. X) (λX:Bool. X) ⟶* λX:Bool. X
--
--  i.e.,
--
--      idBB idB ⟶* idB

example : <{ idBB idB }> ⟶* idB := by
  apply Multi.step (y := idB)
  · exact .appAbs "X" <{ Bool → Bool }> <{ X }> idB idB_value
  · rfl

--  Example:
-- 예:
--
--      (λX:Bool → Bool. X) ((λX:Bool → Bool. X) (λX:Bool. X))
--            ⟶* λX:Bool. X
--
--  i.e.,
--
--      (idBB (idBB idB)) ⟶* idB.

example : <{ idBB (idBB idB) }> ⟶* idB := by
  -- the same reduction happens twice, so we name it
-- 같은 축약이 두 번 일어나므로 이름을 붙여 둔다.
  have step₁ : <{ idBB idB }> ⟶ idB := by
    exact .appAbs "X" <{ Bool → Bool }> <{ X }> idB idB_value
  apply Multi.step (y := <{ idBB idB }>)
  · exact .app2 idBB <{ idBB idB }> idB idBB_value step₁
  apply Multi.step (y := idB)
  · exact step₁
  · rfl

--  Example:
-- 예:
--
--      (λX:Bool → Bool. X)
--         (λX:Bool. if X then false else true)
--         true
--            ⟶* false
--
--  i.e.,
--
--      (idBB notB) true ⟶* false.

example : <{ idBB notB true }> ⟶* <{ false }> := by
  apply Multi.step (y := <{ notB true }>)
  · exact .app1 <{ idBB notB }> notB <{ true }>
      (.appAbs "X" <{ Bool → Bool }> <{ X }> notB notB_value)
  apply Multi.step (y := <{ if true then false else true }>)
  · exact .appAbs "X" <{ Bool }> <{ if X then false else true }>
      <{ true }> .tru
  apply Multi.step (y := <{ false }>)
  · exact .ifTrue <{ false }> <{ true }>
  · rfl

--  Example:
-- 예:
--
--      (λX:Bool → Bool. X)
--         ((λX:Bool. if X then false else true) true)
--            ⟶* false
--
--  i.e.,
--
--      idBB (notB true) ⟶* false.
--
--  (Note that this term doesn't actually typecheck; even so, we can ask
--  how it reduces.)
-- (이 항은 실제로는 타입 검사를 통과하지 않는다. 그래도 어떻게 축약되는지는 살펴볼 수 있다.)

example : <{ idBB (notB true) }> ⟶* <{ false }> := by
  apply Multi.step (y := <{ idBB (if true then false else true) }>)
  · exact .app2 idBB <{ notB true }> <{ if true then false else true }> idBB_value
      (.appAbs "X" <{ Bool }> <{ if X then false else true }> <{ true }> .tru)
  apply Multi.step (y := <{ idBB false }>)
  · exact .app2 idBB <{ if true then false else true }> <{ false }> idBB_value
      (.ifTrue <{ false }> <{ true }>)
  apply Multi.step (y := <{ false }>)
  · exact .appAbs "X" <{ Bool → Bool }> <{ X }> <{ false }> .fls
  · rfl

--  As in the Smallstep chapter, we can use the `normalize` tactic to
--  simplify these proofs:
-- Smallstep 장에서처럼 `normalize` 전술로 이 증명들을 간단히 쓸 수 있다.

example : <{ idBB idB }> ⟶* idB := by
  normalize using StlcEval

example : <{ idBB (idBB idB) }> ⟶* idB := by
  normalize using StlcEval

example : <{ idBB notB true }> ⟶* <{ false }> := by
  normalize using StlcEval

example : <{ idBB (notB true) }> ⟶* <{ false }> := by
  normalize using StlcEval

--   ----------------------------------------

--  _Quiz:_

--  Do values and normal forms coincide in the language presented so far?
-- 지금까지 정의한 언어에서 값과 정규형은 일치하는가?
--
--  (A) yes
-- (A) 그렇다.
--
--  (B) no
-- (B) 그렇지 않다.

--   ----------------------------------------

--  ### Exercise (2 stars): step_example5 ⭐⭐
-- ### 연습문제(별 2개): step_example5 ⭐⭐

--  Try to do this one both with and without `normalize`.
-- `normalize`를 사용하는 방법과 사용하지 않는 방법으로 각각 풀어 보라.

theorem stepExample5 : <{ idBBBB idBB idB }> ⟶* idB := by
  sorry

theorem stepExample5' : <{ idBBBB idBB idB }> ⟶* idB := by
  sorry

--  ## Typing
-- ## 타입 부여

--  Next we consider the typing relation of the STLC, which is meant to
--  prevent reduction from getting stuck.
-- 다음으로 축약이 도중에 막히는 것을 방지하기 위한 STLC의 타입 부여 관계를 살펴본다.
--
--  For instance, the following two STLC terms are both stuck:
-- 예를 들어 다음 두 STLC 항은 모두 더 축약하지 못하고 막힌다.

--   `if λX:Bool. X then true else false`

--  Here we branch on a function as though it were a boolean.
-- 여기서는 함수를 불리언처럼 조건 분기에 사용한다.

--   `true false`

--  Here we apply a boolean as though it were a function.
-- 여기서는 불리언을 함수처럼 적용한다.

--  ### Contexts
-- ### 문맥

--  Although we are primarily interested in the binary relation `⊢ t ⦂ T`,
--  relating a closed term `t` to its type `T`, we need to generalize a bit
--  to make the definitions work.
-- 우리가 주로 관심을 두는 것은 닫힌 항 `t`와 그 타입 `T`를 연결하는 이항 관계 `⊢ t ⦂ T`다. 하지만
-- 정의를 만들려면 조금 더 일반화해야 한다.
--
--  Consider checking that `λx:T₁₁. t₁₂` has type `T₁₁ → T₁₂`. Intuitively,
--  we need to check that `t₁₂` has type `T₁₂`. However, we have removed
--  the binder `λx`, so `x` may occur free in `t₁₂` (that is, `t₁₂` may be
--  *open*). While checking that `t₁₂` has type `T₁₂`, we must remember
--  that `x` has type `T₁₁`, in order to deal with these free occurrences
--  of `x`. Similarly, `t₁₂` itself could contain abstractions, and
--  typechecking their bodies could require looking up the declared types
--  of yet more free variables.
-- `λx:T₁₁. t₁₂`의 타입이 `T₁₁ → T₁₂`인지 검사한다고 하자. 본문 `t₁₂`의 타입이 `T₁₂`인지 확인해야
-- 한다. 그런데 바인더 `λx`를 벗겼으므로 `x`가 `t₁₂`에서 자유롭게 나타날 수 있다. 즉 `t₁₂`는 *열린*
-- 항일 수 있다. 따라서 `t₁₂`의 타입이 `T₁₂`인지 검사하는 동안 `x`의 타입이 `T₁₁`이라는 사실을
-- 기억해야 한다. 또 `t₁₂` 안에 다른 추상화가 있다면 그 본문을 검사할 때 더 많은 자유 변수의 선언된
-- 타입을 찾아야 할 수 있다.
--
--  To keep track of all this, we add a third element to the relation, a
--  *typing context* `Γ`, which records the types of the variables that may
--  occur free in a term — that is, `Γ` is a partial map from variables to
--  types.
-- 이 정보를 담기 위해 관계의 세 번째 인수로 *타입 문맥* `Γ`를 추가한다. `Γ`는 항에 자유롭게 나타날
-- 수 있는 변수의 타입을 저장하는, 변수에서 타입으로 가는 부분 맵이다.
--
--  The new *typing judgment* is written `Γ ⊢ t ⦂ T` and informally read as
--  "term `t` has type `T`, given the types of free variables in `t` as
--  specified by `Γ`".
-- 새 *타입 판단*을 `Γ ⊢ t ⦂ T`로 쓰고 “`t`의 자유 변수에 `Γ`가 지정한 타입을 부여하면 항 `t`의
-- 타입은 `T`다”라고 읽는다.
--
--  We'll also write `x ↦ T ; Γ` for "update the partial map `Γ` so that it
--  maps `x` to `T`," following the notation from the `Typeclasses`
--  chapter.
-- `Typeclasses` 장의 표기를 따라, 부분 맵 `Γ`를 갱신해 `x`를 `T`에 대응시키는 것을 `x ↦ T ; Γ`로
-- 쓴다.
--
--  With these refinements, we are ready to give informal and formal
--  specifications of the typing relation.
-- 이제 타입 부여 관계를 자연어와 형식적 정의로 각각 나타낼 수 있다.

abbrev Context := PartialMap String Ty

--  A context is a `PartialMap` from variable names to types — the partial
--  maps of the `Typeclasses` chapter, which are total maps whose values
--  are optional, so that `none` at a variable means "not bound here".
-- 문맥은 변수 이름에서 타입으로 가는 `PartialMap`이다. `Typeclasses` 장의 부분 맵은 값을 옵션으로
-- 갖는 전체 맵으로 구현했다. 어떤 변수의 값이 `none`이면 그 문맥에서는 바인딩되지 않았다는 뜻이다.

--  ### Typing Relation
-- ### 타입 부여 관계

--                 Γ x = τ₁
--                ----------           (var)
--                Γ ⊢ x ⦂ τ₁
--
--           x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁
--         -----------------------      (abs)
--         Γ ⊢ λx:τ₂. t₁ ⦂ τ₂ → τ₁
--
--             Γ ⊢ t₁ ⦂ τ₂ → τ₁
--               Γ ⊢ t₂ ⦂ τ₂
--             ----------------         (app)
--              Γ ⊢ t₁ t₂ ⦂ τ₁
--
--             ---------------          (tru)
--             Γ ⊢ true ⦂ Bool
--
--             ----------------         (fls)
--             Γ ⊢ false ⦂ Bool
--
--              Γ ⊢ t₁ ⦂ Bool
--               Γ ⊢ t₂ ⦂ τ₁
--               Γ ⊢ t₃ ⦂ τ₁
--      ------------------------------  (ite)
--      Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ₁
--
--  We can read the three-place relation `Γ ⊢ t ⦂ T` as: "under the
--  assumptions in `Γ`, the term `t` has the type `T`."
-- 세 인수를 갖는 관계 `Γ ⊢ t ⦂ T`는 “`Γ`의 가정 아래 항 `t`의 타입은 `T`다”라고 읽는다.
--
--  In the formal development, we write this judgment inside the same
--  `<{ .. }>` brackets we use for types and terms, as introduced by the
--  following notational conventions.
-- 형식적으로는 타입과 항에 사용한 `<{ .. }>` 안에 다음 표기로 판단을 적는다.
--
--  A context is written `∅` when empty and `x ↦ τ ; Γ` when extended with
--  a binding. The whole judgment then goes inside the same `<{ … }>`
--  brackets as terms, written with the turnstile and colon of the Types
--  chapter: `<{ Γ ⊢ t ⦂ τ }>`.
-- 빈 문맥은 `∅`, 바인딩을 추가한 문맥은 `x ↦ τ ; Γ`로 쓴다. 판단 전체는 Types 장에서 쓴 판단
-- 기호와 콜론을 사용해 항과 같은 `<{ … }>` 안에 넣어 `<{ Γ ⊢ t ⦂ τ }>`로 쓴다.

inductive HasType : Context → Tm → Ty → Prop where
  | var (Γ : Context) (x : String) (τ₁ : Ty)
      (h : Γ[x] = some τ₁) :
      <{ Γ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs (Γ : Context) (x : String)
      (τ₁ τ₂ : Ty) (t₁ : Tm)
      (h : <{ x ↦ τ₂ ; Γ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app (Γ : Context) (τ₁ τ₂ : Ty)
      (t₁ t₂ : Tm)
      (h₁ : <{ Γ ⊢ t₁ ⦂ τ₂ → τ₁ }>)
      (h₂ : <{ Γ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ ⊢ t₁ t₂ ⦂ τ₁ }>
  | tru (Γ : Context) :
       <{ Γ ⊢ true ⦂ Bool }>
  | fls (Γ : Context) :
       <{ Γ ⊢ false ⦂ Bool }>
  | ite (Γ : Context) (t₁ t₂ t₃ : Tm) (τ₁ : Ty)
      (h₁ : <{ Γ ⊢ t₁ ⦂ Bool }>)
      (h₂ : <{ Γ ⊢ t₂ ⦂ τ₁ }>)
      (h₃ : <{ Γ ⊢ t₃ ⦂ τ₁ }>) :
      <{ Γ ⊢ if t₁ then t₂ else t₃ ⦂ τ₁ }>

-- for later use with apply_rules
-- 나중에 apply_rules에서 사용한다.
attribute [StlcTyping] HasType.var HasType.abs HasType.app
attribute [StlcTyping] HasType.tru HasType.fls HasType.ite

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander := StlcCommon.Delab.unexpandHasType
--  END DETAILS
-- 세부 설명 끝

--  ### Examples
-- ### 예제

example : <{ ∅ ⊢ λ X : Bool . X ⦂ Bool → Bool }> := by
  apply HasType.abs
  apply HasType.var; rfl

--  The derivation is small enough to write out directly: an abstraction
--  rule whose premise is the variable rule, and the variable rule's
--  premise — that the extended context maps `X` to `Bool` — holds by
--  computation, hence `rfl`.
-- 유도가 짧으므로 직접 적을 수 있다. 추상화 규칙의 전제에는 변수 규칙을 적용한다. 변수 규칙의
-- 전제, 즉 확장한 문맥에서 `X`가 `Bool`에 대응한다는 사실은 계산으로 성립하므로 `rfl`로 끝난다.
--
--  Much like reduction sequences, long derivations of typing rules can
--  grow quite tedious to prove by hand. In the proof we just gave, every
--  step just applies one rule of `HasType`, eventually ending with `rfl`.
--  Lean can discover such straight-line derivations using another tactic:
--  `apply_rules`. Like `normalize`, it takes a `using` argument naming the
--  set of constructors to draw from, and repeatedly applies whichever of
--  them fits the goal. Unlike `normalize`, however, it is more efficient
--  and will make progress even if it cannot solve the goal outright.
-- 축약열처럼 긴 타입 유도도 직접 쓰려면 번거롭다. 방금 본 증명은 단계마다 `HasType` 규칙 하나를
-- 적용하고 마지막에 `rfl`로 끝났다. Lean의 `apply_rules` 전술은 이런 유도를 찾아준다. `normalize`처럼
-- `using` 인수로 생성자 집합을 지정하면 목표에 맞는 규칙을 반복해서 적용한다. `normalize`보다
-- 효율적이며, 목표를 완전히 해결하지 못해도 일부 단계를 진행한다.

example : <{ ∅ ⊢ λ X : Bool . X ⦂ Bool → Bool }> := by
  apply_rules using StlcTyping

--  Of course, it scales to much bigger derivations than this example.
-- 이 방식은 이 예보다 훨씬 큰 유도에도 적용된다.
--
--      ∅ ⊢ λX:Bool. λY:Bool → Bool. Y (Y X)
--            ⦂ Bool → (Bool → Bool) → Bool.

example :
    <{ ∅ ⊢ λ X : Bool . λ Y : Bool → Bool . Y (Y X) ⦂
       Bool → (Bool → Bool) → Bool }> := by
  apply_rules using StlcTyping

--  It's worth noting that `apply_rules` relies on an important property of
--  our typing rules — namely, that they are *syntax directed*. A
--  syntax-directed judgment is one where the syntax of a term completely
--  determines which rule can be applied at any given time; only one rule
--  can be applied to each term. This is important because `apply_rules`
--  just applies the first rule in its set of constructors or lemmas that
--  it can — it doesn't backtrack if that rule isn't correct. So, making
--  sure that only one rule can apply to any given term is important to
--  ensure that `apply_rules` always discovers a valid derivation, if one
-- `apply_rules`가 잘 동작하는 이유는 타입 규칙이 *구문 지향적*이기 때문이다. 구문 지향적
-- 판단에서는 항의 구문이 다음에 적용할 규칙을 완전히 결정하므로 각 항에 적용할 수 있는 규칙이
-- 하나뿐이다. `apply_rules`는 주어진 생성자나 보조정리 가운데 처음 적용되는 것을 택하고, 그 선택이
-- 잘못되어도 되돌아가지 않는다. 따라서 유도가 있을 때 `apply_rules`가 항상 그 유도를 찾게 하려면
-- 항마다 규칙이 하나만 적용되도록 하는 것이 중요하다.
--  exists.

--  ### Exercise (2 stars): typing_example_2_full (Optional) ⭐⭐
-- ### 연습문제(별 2개): typing_example_2_full (선택) ⭐⭐

--  Prove the same result, applying one rule at a time and naming the
--  argument type of each application explicitly.
-- 각 함수 적용에서 인수의 타입을 명시하고 한 번에 규칙 하나씩 적용하여 같은 결과를 증명하라.

theorem typing_example_2_full :
    <{ ∅ ⊢ λ X : Bool . λ Y : Bool → Bool . Y (Y X) ⦂
       Bool → (Bool → Bool) → Bool }> := by
  sorry

--  ### Exercise (2 stars): typing_example_3 ⭐⭐
-- ### 연습문제(별 2개): typing_example_3 ⭐⭐

--  Formally prove the following typing derivation holds:
-- 다음 타입 유도가 성립함을 형식적으로 증명하라.
--
--      ∃ τ,
--         ∅ ⊢ λX : Bool → Bool . λY : Bool → Bool . λZ : Bool .
--                     Y (X Z)
--               ⦂ τ

theorem typing_example_3 :
    ∃ τ,
      <{ ∅ ⊢ λ X : Bool → Bool . λ Y : Bool → Bool . λ Z : Bool .
              Y (X Z)
            ⦂ τ }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  We can also show that some terms are *not* typable. For example, we can
--  check that there is no typing derivation assigning a type to the term
--  `λX:Bool. λY:Bool. X Y` — i.e.,
-- 타입을 *부여할 수 없는* 항도 보일 수 있다. 예를 들어 `λX:Bool. λY:Bool. X Y`에 어떤 타입을
-- 부여하는 유도도 존재하지 않음을 확인할 수 있다. 즉
--
--      ¬ ∃ τ, ∅ ⊢ λX:Bool. λY:Bool. X Y ⦂ τ

example :
    ¬ ∃ τ, <{ ∅ ⊢ λ X : Bool . λ Y : Bool . X Y ⦂ τ }> := by
  intro ⟨τ, hc⟩
  -- Each `inversion` peels off one rule of the derivation,
  -- naming the premise it leaves behind; the context stays
  -- small because the old hypothesis goes away.
-- `inversion`은 유도에서 규칙을 하나씩 벗기고 남은 전제에 이름을 붙인다. 기존 가정은 사라지므로
-- 문맥을 작게 유지할 수 있다.
  inversion hc with
  | abs h₁ =>
    inversion h₁ with
    | abs h₂ =>
      inversion h₂ with
      | app _ hf =>
        inversion hf with
        | var hx =>
          -- `X` is bound to `Bool` in the context, but the
          -- application rule needs it to have an arrow type.
-- 문맥에서 `X`는 `Bool`에 바인딩되어 있지만 적용 규칙을 쓰려면 화살표 타입이어야 한다.
          injections

--  ### Exercise (3 stars): typing_nonexample_3 (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): typing_nonexample_3 (선택) ⭐⭐⭐

--  Another nonexample: formally prove that the following term is not
--  typable.
-- 또 다른 반례다. 다음 항에 타입을 부여할 수 없음을 형식적으로 증명하라.
--
--      ¬ ∃ σ τ, ∅ ⊢ λX:σ. X X ⦂ τ

theorem typing_nonexample_3 : ¬ ∃ τ σ, <{ ∅ ⊢ λ X : τ . X X ⦂ σ }> := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  Which of the following propositions is *not* provable?
-- 다음 명제 중 증명할 수 *없는* 것은 무엇인가?
--
--  (A) `Y ↦ Bool ; ∅ ⊢ λX:Bool. X ⦂ Bool → Bool`
--
--  (B) `∃ τ,  ∅ ⊢ λY:Bool → Bool. λX:Bool. Y X ⦂ τ`
--
--  (C) `∃ τ,  ∅ ⊢ λY:Bool → Bool. λX:Bool. X Y ⦂ τ`
--
--  (D) `∃ σ, X ↦ σ ; ∅ ⊢ λY:Bool → Bool. Y X ⦂ (Bool → Bool) → σ`

--   ----------------------------------------

--  _Quiz:_

--  Which of these is not provable?
-- 다음 중 증명할 수 없는 것은 무엇인가?
--
--  (A) `∃ τ,  ∅ ⊢ λY:Bool → Bool → Bool. λX:Bool. Y X ⦂ τ`
--
--  (B) `∃ σ τ, X ↦ σ ; ∅ ⊢ X X X ⦂ τ`
--
--  (C) `∃ σ υ τ, X ↦ σ ; Y ↦ υ ; ∅ ⊢ λZ:Bool. X (Y Z) ⦂ τ`
--
--  (D) `∃ σ τ, X ↦ σ ; ∅ ⊢ λY:Bool. X (X Y) ⦂ τ`

--   ----------------------------------------

end Stlc

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

-- Rocq 원문 (Stlc.v)
-- (** * Stlc: The Simply Typed Lambda-Calculus *)
-- * Stlc: 단순 타입 람다 계산
-- 
-- (** The simply typed lambda-calculus (STLC) is a tiny core
--     calculus embodying the key concept of _functional abstraction_.
--     This concept shows up in pretty much every real-world programming
--     language in some form (functions, procedures, methods, etc.).
-- 단순 타입 람다 계산(STLC)은 _함수 추상화_라는 개념을 담은 작은 계산 체계다. 실용 프로그래밍
-- 언어는 거의 모두 함수, 프로시저, 메서드 등의 형태로 이 개념을 제공한다.
-- 
--     We will follow exactly the same pattern as in the previous chapter
--     when formalizing this calculus (syntax, small-step semantics,
--     typing rules) and its main properties (progress and preservation).
--     The new technical challenges arise from the mechanisms of
--     _variable binding_ and _substitution_.  It will take some work to
--     deal with these. *)
-- 앞 장과 같은 순서로 구문, 작은 단계 의미론, 타입 규칙을 형식화한 뒤 진행과 보존을 살펴본다.
-- 이번에 새로 만나는 어려움은 _변수 바인딩_과 _치환_이다. 둘을 정확히 다루려면 조금 공을 들여야
-- 한다.
-- 
-- (** The STLC lives in the lower-left front corner of the famous
--     _lambda cube_ (also called the _Barendregt Cube_), which
--     visualizes three sets of features that can be added to its
--     simple core:
-- STLC는 _람다 큐브_ 또는 _바렌드레흐트 큐브_라고 부르는 도표에서 왼쪽 아래 앞쪽 꼭짓점에 있다.
-- 큐브의 세 축은 이 간단한 체계에 추가할 수 있는 세 가지 기능을 나타낸다.
-- 
--                                Calculus of Constructions
--       type operators +--------+
--                     /|       /|
--                    / |      / |
--      polymorphism +--------+  |
--                   |  |     |  |
--                   |  +-----|--+
--                   | /      | /
--                   |/       |/
--                   +--------+ dependent types
--                 STLC
-- 
--     Moving from bottom to top in the cube corresponds to adding
--     _polymorphic types_ like [forall X, X -> X].  Adding _just_
--     polymorphism gives us the famous Girard-Reynolds calculus, System F.
-- 아래에서 위로 가면 [forall X, X -> X] 같은 _다형 타입_을 추가한다. 다형성만 추가하면 지라르와
-- 레이놀즈의 계산 체계인 시스템 F를 얻는다.
-- 
--     Moving from front to back corresponds to adding _type operators_
--     like [list].
-- 앞에서 뒤로 가면 [list] 같은 _타입 연산자_를 추가한다.
-- 
--     Moving from left to right corresponds to adding _dependent types_
--     like [forall n, array-of-size n].
-- 왼쪽에서 오른쪽으로 가면 [forall n, array-of-size n] 같은 _의존 타입_을 추가한다.
-- 
--     The top right corner on the back, which combines all three features,
--     is called the _Calculus of Constructions_.  First studied by
--     Coquand and Huet, it forms the foundation of Rocq's logic. *)
-- 세 기능을 모두 갖춘 오른쪽 위 뒤쪽 꼭짓점은 _구성 계산_(Calculus of Constructions)이다. 코캉과
-- 위에가 처음 연구한 이 체계는 Rocq 논리의 토대가 되었다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- From Stdlib Require Import Strings.String.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- Set Default Goal Selector "!".
-- 
-- (* ################################################################# *)
-- (** * Overview *)
-- * 개요
-- 
-- (** The STLC is built on some collection of _base types_:
--     booleans, numbers, strings, etc.  The exact choice of base types
--     doesn't matter much -- the definition of the language as well as
--     its theoretical properties work out the same no matter what we
--     choose -- so for the sake of brevity let's take just [Bool] for
--     the moment.  In the next chapter we'll see how to add more
--     base types, and in later chapters we'll enrich the pure STLC with
--     other useful constructs like pairs, records, subtyping, and
--     mutable state.
-- STLC를 정의할 때는 불리언, 수, 문자열 등 _기본 타입_을 먼저 고른다. 어느 것을 골라도 언어의
-- 정의와 이론적 성질을 똑같이 다룰 수 있으므로 지금은 [Bool]만 사용한다. 다음 장에서 기본 타입을
-- 더 추가하는 방법을 보고, 이후에는 순수 STLC에 순서쌍, 레코드, 서브타이핑, 가변 상태 등을 더한다.
-- 
--     Starting from boolean constants and conditionals, we add three
--     things:
-- 불리언 상수와 조건식에서 출발해 다음 세 가지를 추가한다.
--         - variables
-- - 변수
--         - function abstractions
-- - 함수 추상화
--         - application
-- - 함수 적용
-- 
--     This gives us the following collection of abstract syntax
--     constructors (written out first in informal BNF notation -- we'll
--     formalize it below).
-- 그러면 추상 구문에 다음 생성자가 생긴다. 우선 비형식적인 BNF 표기법으로 적고 아래에서
-- 형식화하자.
-- 
--        t ::= x                         (variable)
--            | \x:T,t                    (abstraction)
--            | t1 t2                     (application)
--            | true                      (constant true)
--            | false                     (constant false)
--            | if t1 then t2 else t3     (conditional)
-- *)
-- (** The [\] symbol in a function abstraction [\x:T,t] is usually
--     written as a Greek letter "lambda" (hence the name of the
--     calculus).  The variable [x] is called the _parameter_ to the
--     function; the term [t] is its _body_.  The annotation [:T]
--     specifies the type of arguments that the function can be applied
--     to. *)
-- 함수 추상화 [\x:T,t]의 [\]는 보통 그리스 문자 람다로 쓴다. 람다 계산이라는 이름도 여기에서 왔다.
-- 변수 [x]는 함수의 _매개변수_이고 항 [t]는 _본문_이다. 주석 [:T]는 이 함수가 받을 수 있는 인자의
-- 타입을 지정한다.
-- 
-- (** If you've seen lambda-calculus notation elsewhere, you might
--     be wondering why abstraction is written here as [\x:T,t] instead
--     of the usual "[\x:T.t]". The reason is that some user interfaces
--     for interacting with Rocq use periods to separate a file into
--     "sentences" to be passed separately to the Rocq top level. *)
-- 다른 곳에서 람다 계산 표기법을 보았다면 흔히 쓰는 "[\x:T.t]" 대신 [\x:T,t]라고 쓴 이유가 궁금할
-- 수 있다. 일부 Rocq 인터페이스는 마침표를 기준으로 파일을 나누어 각 문장을 Rocq 최상위 환경에
-- 따로 전달하기 때문이다.
-- 
-- (** Some examples:
-- 몇 가지 예를 보자.
-- 
--       - [\x:Bool, x]
-- 
--         The identity function for booleans.
-- 불리언의 항등 함수.
-- 
--       - [(\x:Bool, x) true]
-- 
--         The identity function for booleans, applied to the boolean [true].
-- 불리언 항등 함수를 불리언 [true]에 적용한다.
-- 
--       - [\x:Bool, if x then false else true]
-- 
--         The boolean "not" function.
-- 불리언 부정 함수.
-- 
--       - [\x:Bool, true]
-- 
--         The constant function that takes every (boolean) argument to
--         [true]. *)
-- 어떤 불리언 인자를 받아도 [true]를 반환하는 상수 함수다.
-- 
-- (**
--       - [\x:Bool, \y:Bool, x]
-- 
--         A two-argument function that takes two booleans and returns
--         the first one. *)
-- 불리언 두 개를 받아 첫 번째 값을 돌려주는 함수.
-- 
-- (** (As in Rocq, a two-argument function in the
--     lambda-calculus is really a one-argument function whose body
--     is also a one-argument function.) *)
-- (Rocq에서처럼 람다 계산의 두 인자 함수도 실제로는 한 인자 함수이며, 그 본문이 또 하나의 한 인자
-- 함수다.)
-- 
-- (**   - [(\x:Bool, \y:Bool, x) false true]
-- 
--         A two-argument function that takes two booleans and returns
--         the first one, applied to the booleans [false] and [true]. *)
-- 두 불리언 중 첫 번째 값을 반환하는 함수에 [false]와 [true]를 차례로 적용한다.
-- 
-- (** (As in Rocq, application associates to the left -- i.e., this
--     expression is parsed as [((\x:Bool, \y:Bool, x) false) true].) *)
-- (Rocq에서처럼 함수 적용은 왼쪽부터 묶이므로 이 식은 [((\x:Bool, \y:Bool, x) false) true]로
-- 해석한다.)
-- 
-- (**
--       - [\f:Bool->Bool, f (f true)]
-- 
--         A higher-order function that takes a _function_ [f] (from
--         booleans to booleans) as an argument, applies [f] to [true],
--         and applies [f] again to the result.
-- 불리언을 받아 불리언을 돌려주는 _함수_ [f]를 인자로 받는 고차 함수다. [f]를 [true]에 적용하고 그
-- 결과에 [f]를 한 번 더 적용한다.
-- 
--       - [(\f:Bool->Bool, f (f true)) (\x:Bool, false)]
-- 
--         The same higher-order function, applied to the constantly
--         [false] function. *)
-- 같은 고차 함수에 항상 [false]를 반환하는 함수를 인자로 준다.
-- 
-- (** As the last several examples show, the STLC is a language of
--     _higher-order_ functions: we can write down functions that take
--     other functions as arguments and/or return other functions as
--     results.
-- 이 예들에서 보듯이 STLC에서는 _고차_ 함수를 쓸 수 있다. 다른 함수를 인자로 받거나 결과로 반환할
-- 수 있고, 둘 다 할 수도 있다.
-- 
--     The STLC doesn't provide any primitive syntax for defining _named_
--     functions: i.e., all functions are "anonymous."  We'll see in chapter
--     [MoreStlc] that it is easy to add named functions -- indeed, the
--     fundamental naming and binding mechanisms are exactly the same.
-- STLC에는 _이름 있는_ 함수를 정의하는 기본 구문이 없어 모든 함수가 익명이다. [MoreStlc] 장에서는
-- 이름 있는 함수를 쉽게 추가할 수 있다는 점을 살펴본다. 이름을 붙이고 바인딩하는 원리는 그대로다.
-- 
--     The _types_ of the STLC include [Bool], which classifies the
--     boolean constants [true] and [false] as well as more complex
--     computations that yield booleans, plus _arrow types_ that classify
--     functions.
-- STLC의 _타입_ 중 [Bool]은 불리언 상수 [true], [false]뿐 아니라 계산 결과가 불리언인 복잡한 항도
-- 분류한다. 함수는 _화살표 타입_으로 분류한다.
-- 
--       T ::= Bool
--           | T -> T
-- *)
-- (**
--     For example:
-- 예를 들면 다음과 같다.
-- 
--       - [\x:Bool, false] has type [Bool->Bool]
-- - [\x:Bool, false]의 타입은 [Bool->Bool]이다.
-- 
--       - [\x:Bool, x] has type [Bool->Bool]
-- - [\x:Bool, x]의 타입은 [Bool->Bool]이다.
-- 
--       - [(\x:Bool, x) true] has type [Bool]
-- - [(\x:Bool, x) true]의 타입은 [Bool]이다.
-- 
--       - [\x:Bool, \y:Bool, x] has type [Bool->Bool->Bool]
--                               (i.e., [Bool -> (Bool->Bool)])
-- - [\x:Bool, \y:Bool, x]의 타입은 [Bool->Bool->Bool], 즉 [Bool -> (Bool->Bool)]이다.
-- 
--       - [(\x:Bool, \y:Bool, x) false] has type [Bool->Bool]
-- - [(\x:Bool, \y:Bool, x) false]의 타입은 [Bool->Bool]이다.
-- 
--       - [(\x:Bool, \y:Bool, x) false true] has type [Bool] *)
-- - [(\x:Bool, \y:Bool, x) false true]의 타입은 [Bool]이다.
-- 
-- (* ################################################################# *)
-- (** * Syntax *)
-- * 구문
-- 
-- (** We next formalize the syntax of the STLC. *)
-- 이제 STLC의 구문을 형식화한다.
-- 
-- Module STLC.
-- 
-- (* ================================================================= *)
-- (** ** Types *)
-- ** 타입
-- 
-- Inductive ty : Type :=
--   | Ty_Bool  : ty
--   | Ty_Arrow : ty -> ty -> ty.
-- 
-- (* ================================================================= *)
-- (** ** Terms *)
-- ** 항
-- 
-- Inductive tm : Type :=
--   | tm_var   : string -> tm
--   | tm_app   : tm -> tm -> tm
--   | tm_abs   : string -> ty -> tm -> tm
--   | tm_true  : tm
--   | tm_false : tm
--   | tm_if    : tm -> tm -> tm -> tm.
-- 
-- (** We need some notation magic to set up the concrete syntax, as
--     we did in the [Imp] chapter... *)
-- [Imp] 장에서처럼 구체 구문을 쓸 수 있도록 표기법을 몇 가지 정의하자.
-- 
-- Declare Scope stlc_scope.
-- Delimit Scope stlc_scope with stlc.
-- Open Scope stlc_scope.
-- 
-- Declare Custom Entry stlc_ty.
-- Declare Custom Entry stlc_tm.
-- 
-- Notation "x" := x (in custom stlc_ty at level 0, x global) : stlc_scope.
-- 
-- Notation "<{{ x }}>" := x (x custom stlc_ty).
-- 
-- Notation "( t )" := t (in custom stlc_ty at level 0, t custom stlc_ty) : stlc_scope.
-- Notation "S -> T" := (Ty_Arrow S T) (in custom stlc_ty at level 99, right associativity) : stlc_scope.
-- 
-- Notation "$( t )" := t (in custom stlc_ty at level 0, t constr) : stlc_scope.
-- 
-- Notation "'Bool'" := Ty_Bool (in custom stlc_ty at level 0) : stlc_scope.
-- Notation "'if' x 'then' y 'else' z" :=
--   (tm_if x y z) (in custom stlc_tm at level 200,
--                     x custom stlc_tm,
--                     y custom stlc_tm,
--                     z custom stlc_tm at level 200,
--                     left associativity).
-- Notation "'true'"  := true (at level 1).
-- Notation "'true'"  := tm_true (in custom stlc_tm at level 0).
-- Notation "'false'"  := false (at level 1).
-- Notation "'false'"  := tm_false (in custom stlc_tm at level 0).
-- 
-- (** We'll write types inside of [<{{ ... }}>] brackets: *)
-- 타입은 [<{{ ... }}>] 괄호 안에 쓴다.
-- 
-- Check <{{ Bool }}>.
-- Check <{{ Bool -> Bool }}>.
-- Check <{{ (Bool -> Bool) -> Bool }}>.
-- 
-- Notation "$( x )" := x (in custom stlc_tm at level 0, x constr, only parsing) : stlc_scope.
-- Notation "x" := x (in custom stlc_tm at level 0, x constr at level 0) : stlc_scope.
-- Notation "<{ e }>" := e (e custom stlc_tm at level 200) : stlc_scope.
-- Notation "( x )" := x (in custom stlc_tm at level 0, x custom stlc_tm) : stlc_scope.
-- 
-- Notation "x y" := (tm_app x y) (in custom stlc_tm at level 10, left associativity) : stlc_scope.
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc_tm at level 200, x global,
--                      t custom stlc_ty,
--                      y custom stlc_tm at level 200,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- Arguments tm_var _%_string.
-- 
-- Definition x : string := "x".
-- Definition y : string := "y".
-- Definition z : string := "z".
-- Hint Unfold x : core.
-- Hint Unfold y : core.
-- Hint Unfold z : core.
-- 
-- (** The upshot of these notation definitions is that we can
--     write STLC terms in these brackets: [<{ .. }>] (similar to how we
--     wrote Imp commands) and STLC types in these brackets: [<{{ .. }}>].
-- 이 표기법을 정의하면 Imp 명령처럼 STLC 항을 [<{ .. }>] 안에, STLC 타입을 [<{{ .. }}>] 안에 쓸 수
-- 있다.
-- 
--     As before, we can use [$(..)] to "escape" to arbitrary Rocq notation.
-- 앞서와 마찬가지로 [$(..)] 안에서는 Rocq 표기법을 자유롭게 쓸 수 있다.
--  *)
-- 
-- (** And terms inside of [<{ .. }>] brackets: *)
-- 항은 [<{ .. }>] 괄호 안에 쓴다.
-- 
-- (** Examples... *)
-- 
-- Notation idB :=
--   <{ \x:Bool, x }>.
-- 
-- Notation idBB :=
--   <{ \x:Bool->Bool, x }>.
-- 
-- Notation idBBBB :=
--   <{ \x: (Bool->Bool)->(Bool->Bool), x}>.
-- 
-- Notation k := <{ \x:Bool, \y:Bool, x }>.
-- 
-- Notation notB := <{ \x:Bool, if x then false else true }>.
-- 
-- (** Note that an abstraction [\x:T,t] (formally, [tm_abs x T t]) is
--     always annotated with the type [T] of its parameter, in contrast
--     to Rocq (and other functional languages like ML, Haskell, etc.),
--     which use type inference to fill in missing annotations.  We're
--     not considering type inference at all here. *)
-- 추상화 [\x:T,t], 즉 [tm_abs x T t]에는 항상 매개변수의 타입 [T]를 적는다. Rocq나 ML, Haskell
-- 같은 함수형 언어는 생략된 타입을 추론하지만 여기서는 타입 추론을 다루지 않는다.
-- 
-- (** (We write these as [Notation]s rather than [Definition]s to make
--     things easier for [auto].) *)
-- ([auto]가 처리하기 쉽도록 [Definition] 대신 [Notation]으로 적는다.)
-- 
-- (* ################################################################# *)
-- (** * Operational Semantics *)
-- * 연산 의미론
-- 
-- (** To define the small-step semantics of STLC terms, we begin,
--     as always, by defining the set of values.  Next, we define the
--     critical notions of _free variables_ and _substitution_, which are
--     used in the reduction rule for application expressions.  And
--     finally we give the small-step relation itself. *)
-- STLC 항의 작은 단계 의미론을 정의하려면 먼저 어떤 항이 값인지 정해야 한다. 이어서 함수 적용의
-- 축약 규칙에 필요한 _자유 변수_와 _치환_을 정의하고, 마지막으로 작은 단계 관계를 제시한다.
-- 
-- (* ================================================================= *)
-- (** ** Values *)
-- ** 값
-- 
-- (** To define the values of the STLC, we have a few cases to consider.
-- STLC에서 무엇을 값으로 볼지 몇 가지 경우로 나누어 보자.
-- 
--     First, for the boolean part of the language, the situation is
--     clear: [true] and [false] are the only values.  An [if] expression
--     is never a value. *)
-- 불리언부터 살펴보자. [true]와 [false]만 값이며 [if] 식은 값이 될 수 없다.
-- 
-- (** Second, an application is not a value: it represents a function
--     being invoked on some argument, which clearly still has work left
--     to do. *)
-- 둘째, 함수 적용은 인수에 대해 함수를 호출하는 계산이 아직 남아 있으므로 값이 아니다.
-- 
-- (** Third, for abstractions, we have a choice:
-- 셋째, 추상화에 대해서는 두 가지 선택이 가능하다.
-- 
--       - We can say that [\x:T, t] is a value only when [t] is a
--         value -- i.e., only if the function's body has been
--         reduced (as much as it can be without knowing what argument it
--         is going to be applied to).
-- - [t]가 값일 때만 [\x:T, t]를 값으로 볼 수 있다. 이 방식에서는 아직 인자를 모르는 상태에서
-- 가능한 만큼 함수 본문을 축약한다.
-- 
--       - Or we can say that [\x:T, t] is always a value, no matter
--         whether [t] is one or not -- in other words, we can say that
--         reduction stops at abstractions.
-- - [t]가 값인지와 무관하게 [\x:T, t]를 언제나 값으로 볼 수도 있다. 이 방식에서는 추상화에
-- 도달하면 축약을 멈춘다.
-- 
--     Our usual way of evaluating expressions in Gallina makes the first
--     choice -- for example,
-- Gallina에서 흔히 쓰는 식 평가 방식은 첫 번째 선택을 따른다. 예를 보자.
-- 
--          Compute (fun x:bool => 3 + 4)
-- 
--     yields:
-- 다음 결과가 나온다.
-- 
--          fun x:bool => 7
-- 
--     But Gallina is rather unusual in this respect.  Most functional
--     programming languages make the second choice -- reduction of a
--     function's body only begins when the function is actually applied
--     to an argument.
-- 이 점에서 Gallina는 다소 특이하다. 대부분의 함수형 언어는 두 번째 방식을 택하므로 함수를 실제로
-- 인자에 적용할 때 비로소 본문을 축약한다.
-- 
--     We also make the second choice here. *)
-- 여기서도 두 번째 방식을 택한다.
-- 
-- Inductive value : tm -> Prop :=
--   | v_abs : forall x T2 t1,
--       value <{\x:T2, t1}>
--   | v_true :
--       value <{true}>
--   | v_false :
--       value <{false}>.
-- 
-- Hint Constructors value : core.
-- 
-- (** Finally, we must consider what constitutes a _complete_ program.
-- 마지막으로 어떤 프로그램을 _완전한_ 프로그램이라고 할지도 정해야 한다.
-- 
--     Intuitively, a "complete program" must not refer to any undefined
--     variables.  We'll see shortly how to define the _free_ variables
--     in a STLC term.  A complete program, then, is one that is
--     _closed_ -- that is, that contains no free variables.
-- 직관적으로 완전한 프로그램에는 정의되지 않은 변수를 참조하는 곳이 없어야 한다. 곧 STLC 항에서
-- 어떤 변수가 _자유_ 변수인지 정의한다. 그러면 완전한 프로그램을 자유 변수가 없는 _닫힌_
-- 프로그램이라고 말할 수 있다.
-- 
--     (Conversely, a term that may contain free variables is often
--     called an _open term_.) *)
-- (반대로 자유 변수를 포함할 수 있는 항은 흔히 _열린 항_이라고 한다.)
-- 
-- (** Having made the choice not to reduce under abstractions, we don't
--     need to worry about whether variables are values, since we'll
--     always be reducing programs "from the outside in," and that means
--     the [step] relation will always be working with closed terms. *)
-- 추상화 안에서 축약하지 않기로 했으므로 변수를 값으로 간주할지 따로 정할 필요는 없다. 프로그램을
-- 항상 바깥에서 안쪽으로 축약하면 [step] 관계가 다루는 항은 언제나 닫혀 있기 때문이다.
-- 
-- (* ================================================================= *)
-- (** ** Substitution *)
-- ** 치환
-- 
-- (** Now we come to the heart of the STLC: the operation of
--     substituting one term for a variable in another term.  This
--     operation is used below to define the operational semantics of
--     function application, where we will need to substitute the
--     argument term for the function parameter in the function's body.
--     For example, we reduce
-- 이제 STLC의 핵심인 치환을 살펴보자. 치환은 어떤 항에 나타나는 변수를 다른 항으로 바꾸는
-- 연산이다. 아래에서 함수 적용의 연산 의미론을 정의할 때, 함수 본문의 매개변수를 인자 항으로
-- 바꾸는 데 이 연산을 쓴다. 예를 들어 다음 식을 축약해 보자.
-- 
--        (\x:Bool, if x then true else x) false
-- 
--     to
-- 다음은 이를 단순화한 명령열이다.
-- 
--        if false then true else false
-- 
--     by substituting [false] for the parameter [x] in the body of the
--     function.
-- 함수 본문에서 매개변수 [x]를 [false]로 바꾸어서 얻은 결과다.
-- 
--     In general, we need to be able to substitute some given term [s]
--     for occurrences of some variable [x] in another term [t].
--     Informally, this is written [ [x:=s]t ] and pronounced "substitute
--     [s] for [x] in [t]." *)
-- 일반적으로 항 [t]에 나타나는 변수 [x]를 주어진 항 [s]로 바꿀 수 있어야 한다. 이를 비형식적으로
-- [ [x:=s]t ]라고 쓰고 “[t]에서 [x]를 [s]로 치환한다”라고 읽는다.
-- 
-- (** Here are some examples:
-- 몇 가지 예를 보자.
-- 
--       - [[x:=true] (if x then true else false)]
--            yields [if true then true else false]
-- 결과는 [if true then true else false]이다.
-- 
--       - [[x:=true] x] yields [true]
-- - [[x:=true] x]의 결과는 [true]이다.
-- 
--       - [[x:=true] (if x then x else y)] yields [if true then true else y]
-- - [[x:=true] (if x then x else y)]의 결과는 [if true then true else y]이다.
-- 
--       - [[x:=true] y] yields [y]
-- - [[x:=true] y]의 결과는 [y]이다.
-- 
--       - [[x:=true] false] yields [false] (vacuous substitution)
-- - [[x:=true] false]의 결과는 [false]이다. 바꿀 변수가 없어 항이 그대로다.
-- 
--       - [[x:=true] (\y:Bool, if y then x else false)]
--            yields [\y:Bool, if y then true else false]
-- 결과는 [\y:Bool, if y then true else false]이다.
-- 
--       - [[x:=true] (\y:Bool, x)] yields [\y:Bool, true]
-- - [[x:=true] (\y:Bool, x)]의 결과는 [\y:Bool, true]이다.
-- 
--       - [[x:=true] (\y:Bool, y)] yields [\y:Bool, y]
-- - [[x:=true] (\y:Bool, y)]의 결과는 [\y:Bool, y]이다.
-- 
--       - [[x:=true] (\x:Bool, x)] yields [\x:Bool, x]
-- - [[x:=true] (\x:Bool, x)]의 결과는 [\x:Bool, x]이다.
-- 
--     The last example is key: substituting [x] with [true] in
--     [\x:Bool, x] does _not_ yield [\x:Bool, true]!  The reason for
--     this is that the [x] in the body of [\x:Bool, x] is _bound_ by the
--     abstraction: it is a new, local name that just happens to be
--     spelled the same as some global name [x]. *)
-- 마지막 예를 주의해서 보자. [\x:Bool, x]에서 [x]를 [true]로 치환해도 [\x:Bool, true]가 되지는
-- 않는다. [\x:Bool, x] 본문에 있는 [x]는 이 추상화에 _바인딩_되어 있다. 전역 이름 [x]와 철자만
-- 같을 뿐, 이 자리에서 새로 도입한 지역 이름이다.
-- 
-- (** Here is the definition, informally...
-- 먼저 비형식적으로 정의하면 다음과 같다.
-- 
--        [x:=s]x               = s
--        [x:=s]y               = y                     if x <> y
--        [x:=s](\x:T, t)       = \x:T, t
--        [x:=s](\y:T, t)       = \y:T, [x:=s]t         if x <> y
--        [x:=s](t1 t2)         = ([x:=s]t1) ([x:=s]t2)
--        [x:=s]true            = true
--        [x:=s]false           = false
--        [x:=s](if t1 then t2 else t3) =
--                        if [x:=s]t1 then [x:=s]t2 else [x:=s]t3
-- *)
-- 
-- (** ... and formally: *)
-- 이를 형식적으로 쓰면 다음과 같다.
-- 
-- Reserved Notation "'[' x ':=' s ']' t" (in custom stlc_tm at level 5, x global, s custom stlc_tm,
--       t custom stlc_tm at next level, right associativity).
-- 
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   | tm_var y =>
--       if String.eqb x y then s else t
--   | <{\y:T, t1}> =>
--       if String.eqb x y then t else <{\y:T, [x:=s] t1}>
--   | <{t1 t2}> =>
--       <{[x:=s] t1 [x:=s] t2}>
--   | <{true}> =>
--       <{true}>
--   | <{false}> =>
--       <{false}>
--   | <{if t1 then t2 else t3}> =>
--       <{if [x:=s] t1 then [x:=s] t2 else [x:=s] t3}>
--   end
-- 
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm).
-- 
-- (** _Technical note_: Substitution also becomes trickier to define if
--     we consider the case where [s], the term being substituted for a
--     variable in some other term, may itself contain free variables. *)
-- _기술적 참고._ 치환할 때 변수 자리에 넣는 항 [s] 자체에 자유 변수가 있으면 치환을 정의하기가 더
-- 까다롭다.
-- 
-- (** Here is an example of how things would become trickier if one were
--     to substitute _open_ terms. Using the simple definition of
--     substitution above to substitute the open term
-- _열린_ 항을 대입하면 무엇이 어려워지는지 살펴보자. 위에서 단순하게 정의한 치환으로 다음 열린
-- 항을 대입한다고 하자.
-- 
--       s = \x:Bool, r
-- 
--     (where [r] is a _free_ reference to some global resource) for
--     the free variable [z] in the term
-- (여기서 [r]은 어떤 전역 자원을 가리키는 _자유_ 변수다.) 이 항으로 다음 항의 자유 변수 [z]를
-- 바꾸어 보자.
-- 
--       t = \r:Bool, z
-- 
--     where [r] is a bound variable, we would get
-- 여기서 [r]은 바인딩된 변수다. 치환하면 다음과 같다.
-- 
--       \r:Bool, \x:Bool, r
-- 
--     where the free reference to [r] in [s] has been "captured" by
--     the binder at the beginning of [t]. *)
-- 원래 [s]에서 자유로웠던 [r]이 [t] 맨 앞의 바인더에 ‘포획’되었다.
-- 
-- (** Why would this be bad?  Because it violates the principle that the
--     names of bound variables do not matter.  For example, if we rename
--     the bound variable in [t], e.g., let
-- 무엇이 문제일까? 바인딩된 변수의 이름은 의미에 영향을 주지 않아야 한다는 원칙이 깨진다. 예를
-- 들어 [t]에 바인딩된 변수의 이름을 다음처럼 바꾸어 보자.
-- 
--       t' = \w:Bool, z
-- 
--     then [[z:=s]t'] is
-- 그러면 [[z:=s]t']는 다음과 같다.
-- 
--       \w:Bool, \x:Bool, r
-- 
--     which does not behave the same as the substituting in the original t:
-- 이 항의 동작은 원래 t에서 치환했을 때와 다르다.
-- 
--       [z:=s]t = \r:Bool, \x:Bool, r
-- 
--     That is, renaming a bound variable in [t] would change how [t]
--     behaves under our simple substitution. So substitution gets more
--     complicated in that setting, but fortunately we don't have that
--     problem in our STLC variant. *)
-- 이렇게 단순한 치환을 쓰면 [t]에 바인딩된 변수의 이름만 바꾸어도 [t]의 동작이 달라진다. 이런
-- 상황에서는 치환을 더 정교하게 정의해야 하지만 여기서 다루는 STLC에는 이 문제가 없다.
-- 
-- (** See, for example, [Aydemir 2008] (in Bib.v) for further discussion
--     of this issue. *)
-- 이 문제를 더 자세히 살펴보려면 Bib.v의 [Aydemir 2008]을 참고하자.
-- 
-- (** Fortunately, since we are only interested here in defining the
--     [step] relation on _closed_ terms (i.e., terms like [\x:Bool, x]
--     that include binders for all of the variables they mention), we
--     can sidestep this extra complexity, but it must be dealt with when
--     formalizing richer languages. *)
-- 여기서는 _닫힌_ 항에 대해서만 [step] 관계를 정의하므로 이 문제를 피할 수 있다. 예를 들어
-- [\x:Bool, x]에는 항에 등장하는 모든 변수에 해당하는 바인더가 있다. 더 풍부한 언어를 형식화할
-- 때는 이 문제도 다루어야 한다.
-- (** **** Exercise: 3 stars, standard (substi_correct)
-- **** 연습문제: 별 3개, 표준 (substi_correct)
-- 
--     The definition that we gave above uses Rocq's [Fixpoint] facility
--     to define substitution as a _function_.  Suppose, instead, we
--     wanted to define substitution as an inductive _relation_ [substi].
--     We've begun the definition by providing the [Inductive] header and
--     one of the constructors; your job is to fill in the rest of the
--     constructors and prove that the relation you've defined coincides
--     with the function given above. *)
-- 위에서는 Rocq의 [Fixpoint]를 이용해 치환을 _함수_로 정의했다. 이번에는 귀납적 _관계_ [substi]로
-- 정의해 보자. [Inductive] 선언의 첫 줄과 생성자 하나는 주어져 있다. 나머지 생성자를 채우고,
-- 완성한 관계가 위의 함수와 일치함을 증명하라.
-- 
-- Inductive substi (s : tm) (x : string) : tm -> tm -> Prop :=
--   | s_var1 :
--       substi s x (tm_var x) s
--   (* FILL IN HERE *)
-- .
-- 
-- Hint Constructors substi : core.
-- 
-- Theorem substi_correct : forall s x t t',
--   <{ [x:=s]t }> = t' <-> substi s x t t'.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Reduction *)
-- ** 환원
-- 
-- (** The small-step reduction relation for STLC now follows the
--     same pattern as the ones we have seen before.  Intuitively, to
--     reduce a function application, we first reduce its left-hand
--     side (the function) until it becomes an abstraction; then we
--     reduce its right-hand side (the argument) until it is also a
--     value; and finally we substitute the argument for the bound
--     variable in the body of the abstraction.  This last rule, written
--     informally as
-- STLC의 작은 단계 축약 관계도 앞에서 본 방식을 따른다. 함수 적용을 축약하려면 먼저 왼쪽(함수)을
-- 추상화가 될 때까지 축약하고, 다음으로 오른쪽(인수)을 값이 될 때까지 축약한다. 마지막으로 추상화
-- 본문에서 바인딩된 변수를 그 인수로 치환한다. 이 마지막 규칙을 비형식적으로 쓰면 다음과 같으며,
-- 
--       (\x:T,t12) v2 --> [x:=v2] t12
-- 
--     is traditionally called _beta-reduction_. *)
-- 이 규칙을 전통적으로 _베타 축약_이라고 한다.
-- 
-- (**
--                               value v
--                        -----------------------                      (ST_AppAbs)
--                        (\x:T,t) v --> [x:=v]t
-- 
--                               t1 --> t1'
--                            ----------------                           (ST_App1)
--                            t1 t2 --> t1' t2
-- 
--                               value v1
--                               t2 --> t2'
--                            ----------------                           (ST_App2)
--                            v1 t2 --> v1 t2'
-- *)
-- (** ... plus the usual rules for conditionals:
-- 여기에 조건식의 일반적인 규칙도 추가한다.
-- 
--                     --------------------------------               (ST_IfTrue)
--                     (if true then t1 else t2) --> t1
-- 
--                     ---------------------------------              (ST_IfFalse)
--                     (if false then t1 else t2) --> t2
-- 
--                              t1 --> t1'
--       --------------------------------------------------------     (ST_If)
--       (if t1 then t2 else t3) --> (if t1' then t2 else t3)
-- *)
-- 
-- (** This is _call by value_ reduction: to reduce an
--     application [(t1 t2)], we
-- 이 방식은 _값 호출_(call by value) 축약이다. 함수 적용 [(t1 t2)]를 다음 순서로 축약한다.
--       - first reduce [t1] to a value: a function [\x:T,t]
-- - 먼저 [t1]을 값, 즉 함수 [\x:T,t]로 축약한다.
--       - then reduce the argument [t2] to a value [v]
-- - 이어서 인자 [t2]를 값 [v]로 축약한다.
--       - then reduce the application itself by substituting [v] for
--         the bound variable [x] in the body [t]. *)
-- - 마지막으로 본문 [t]의 바인딩된 변수 [x]를 [v]로 치환해 함수 적용 자체를 축약한다.
-- 
-- (** Formally: *)
-- 형식적으로 적으면 다음과 같다.
-- 
-- Reserved Notation "t '-->' t'" (at level 40).
-- 
-- Inductive step : tm -> tm -> Prop :=
--   | ST_AppAbs : forall x T t v,
--          value v ->
--          <{(\x:T, t) v}> --> <{ [x:=v]t }>
--   | ST_App1 : forall t1 t1' t2,
--          t1 --> t1' ->
--          <{t1 t2}> --> <{t1' t2}>
--   | ST_App2 : forall v1 t2 t2',
--          value v1 ->
--          t2 --> t2' ->
--          <{v1 t2}> --> <{v1  t2'}>
--   | ST_IfTrue : forall t1 t2,
--       <{if true then t1 else t2}> --> t1
--   | ST_IfFalse : forall t1 t2,
--       <{if false then t1 else t2}> --> t2
--   | ST_If : forall t1 t1' t2 t3,
--       t1 --> t1' ->
--       <{if t1 then t2 else t3}> --> <{if t1' then t2 else t3}>
-- 
-- where "t '-->' t'" := (step t t').
-- 
-- Hint Constructors step : core.
-- 
-- Notation multistep := (multi step).
-- Notation "t1 '-->*' t2" := (multistep t1 t2) (at level 40).
-- 
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
-- 
-- (** Example:
-- 예:
-- 
--       (\x:Bool->Bool, x) (\x:Bool, x) -->* \x:Bool, x
-- 
--     i.e.,
-- 
--       idBB idB -->* idB
-- *)
-- 
-- Lemma step_example1 :
--   <{idBB idB}> -->* idB.
-- Proof.
--   eapply multi_step.
--   - apply ST_AppAbs.
--     apply v_abs.
--   - simpl.
--     apply multi_refl.  Qed.
-- 
-- (** Example:
-- 예:
-- 
--       (\x:Bool->Bool, x) ((\x:Bool->Bool, x) (\x:Bool, x))
--             -->* \x:Bool, x
-- 
--     i.e.,
-- 
--       (idBB (idBB idB)) -->* idB.
-- *)
-- 
-- Lemma step_example2 :
--   <{idBB (idBB idB)}> -->* idB.
-- Proof.
--   eapply multi_step.
--   - apply ST_App2.
--     + auto.
--     + apply ST_AppAbs. auto.
--   - eapply multi_step.
--     + apply ST_AppAbs. simpl. auto.
--     + simpl. apply multi_refl.  Qed.
-- 
-- (** Example:
-- 예:
-- 
--       (\x:Bool->Bool, x)
--          (\x:Bool, if x then false else true)
--          true
--             -->* false
-- 
--     i.e.,
-- 
--        (idBB notB) true -->* false.
-- *)
-- 
-- Lemma step_example3 :
--   <{idBB notB true}> -->* <{false}>.
-- Proof.
--   eapply multi_step.
--   - apply ST_App1. apply ST_AppAbs. auto.
--   - simpl. eapply multi_step.
--     + apply ST_AppAbs. auto.
--     + simpl. eapply multi_step.
--       * apply ST_IfTrue.
--       * apply multi_refl.  Qed.
-- 
-- (** Example:
-- 예:
-- 
--       (\x:Bool -> Bool, x)
--          ((\x:Bool, if x then false else true) true)
--             -->* false
-- 
--     i.e.,
-- 
--       idBB (notB true) -->* false.
-- 
--     (Note that this term doesn't actually typecheck; even so, we can
--     ask how it reduces.)
-- (이 항은 실제로는 타입 검사를 통과하지 않는다. 그래도 어떻게 축약되는지는 살펴볼 수 있다.)
-- *)
-- 
-- Lemma step_example4 :
--   <{idBB (notB true)}> -->* <{false}>.
-- Proof.
--   eapply multi_step.
--   - apply ST_App2; auto.
--   - eapply multi_step.
--     + apply ST_App2; auto.
--       apply ST_IfTrue.
--     + eapply multi_step.
--       * apply ST_AppAbs. auto.
--       * simpl. apply multi_refl.  Qed.
-- 
-- (** We can use the [normalize] tactic defined in the [Smallstep] chapter
--     to simplify these proofs. *)
-- [Smallstep] 장에서 정의한 [normalize] 전술을 쓰면 이 증명들을 단순하게 쓸 수 있다.
-- 
-- Lemma step_example1' :
--   <{idBB idB}> -->* idB.
-- Proof. normalize.  Qed.
-- 
-- Lemma step_example2' :
--   <{idBB (idBB idB)}> -->* idB.
-- Proof. normalize. Qed.
-- 
-- Lemma step_example3' :
--   <{idBB notB true}> -->* <{false}>.
-- Proof. normalize.  Qed.
-- 
-- Lemma step_example4' :
--   <{idBB (notB true)}> -->* <{false}>.
-- Proof. normalize.  Qed.
-- 
-- (** **** Exercise: 2 stars, standard (step_example5)
-- **** 연습문제: 별 2개, 표준 (step_example5)
-- 
--     Try to do this one both with and without [normalize]. *)
-- 이 문제를 [normalize]를 쓰는 방식과 쓰지 않는 방식으로 각각 풀어 보라.
-- 
-- Lemma step_example5 :
--        <{idBBBB idBB idB}>
--   -->* idB.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- 
-- Lemma step_example5_with_normalize :
--        <{idBBBB idBB idB}>
--   -->* idB.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Typing *)
-- * 타입 부여
-- 
-- (** Next we consider the typing relation of the STLC, which is
--     meant to prevent reduction from getting stuck. *)
-- 다음으로 축약이 도중에 막히는 것을 방지하기 위한 STLC의 타입 부여 관계를 살펴본다.
-- 
-- (** For instance, the following two STLC terms are both stuck
--     [if \x:Bool,x then true else false] (where we branch on a function
--     as a boolean) and [true false] (where we apply a boolean as a
--     function). *)
-- 예를 들어 다음 두 STLC 항은 모두 막힌다. [if \x:Bool,x then true else false]는 함수를 불리언
-- 조건으로 사용하고, [true false]는 불리언을 함수처럼 적용한다.
-- 
-- (* ================================================================= *)
-- (** ** Contexts *)
-- ** 문맥
-- 
-- (** Although we are primarily interested in the binary relation
--     [|-- t \in T], relating a closed term [t] to its type [T], we need
--     to generalize a bit to make the definitions work.
-- 우리가 주로 관심을 두는 것은 닫힌 항 [t]와 그 타입 [T]를 연결하는 이항 관계 [|-- t \in T]다. 이
-- 관계를 정의하려면 먼저 조금 더 일반적인 경우를 다루어야 한다.
-- 
--     Consider checking that [\x:T11,t12] has type
--     [T11->T12]. Intuitively, we need to check that [t12] has type
--     [T12]. However, we have removed the binder [\x], so [x] may occur
--     free in [t12] (that is, [t12] may be _open_).  While checking that
--     [t12] has type [T12], we must remember that [x] has type [T11], in
--     order to deal with these free occurrences of [x]. Similarly, [t12]
--     itself could contain abstractions, and typechecking their bodies
--     could require looking up the declared types of yet more free
--     variables.
-- [\x:T11,t12]의 타입이 [T11->T12]인지 검사한다고 하자. 직관적으로는 본문 [t12]의 타입이 [T12]인지
-- 확인하면 된다. 그런데 바인더 [\x]를 떼어 냈으므로 [t12]에는 자유 변수 [x]가 나타날 수 있다. 즉
-- [t12]는 _열린_ 항일 수 있다. [t12]의 타입이 [T12]인지 검사하는 동안 이 자유 변수들을 처리하려면
-- [x]의 타입이 [T11]임을 기억해야 한다. 마찬가지로 [t12] 안에 또 추상화가 있다면 그 본문의 타입을
-- 검사할 때 다른 자유 변수들의 선언된 타입까지 찾아야 할 수 있다.
-- 
--     To keep track of all this, we add a third element to the relation,
--     a _typing context_ [Gamma], which records the types of the
--     variables that may occur free in a term -- that is, Gamma is a
--     partial map from variables to types.
-- 이를 기록하려고 관계에 세 번째 요소인 _타입 문맥_ [Gamma]를 추가한다. Gamma는 항에서 자유 변수로
-- 나타날 수 있는 각 변수의 타입을 기록한다. 즉 변수에서 타입으로 가는 부분 맵이다.
-- 
--     The new _typing judgment_ is written [Gamma |-- t \in T] and
--     informally read as "term [t] has type [T], given the types of free
--     variables in [t] as specified by [Gamma]".
-- 새 _타입 판단_은 [Gamma |-- t \in T]로 쓴다. “[t]의 자유 변수들에 [Gamma]가 지정한 타입을 주면
-- 항 [t]의 타입은 [T]다”라고 읽는다.
-- 
--     We'll also write [x |-> T ; Gamma] for "update the partial map
--     [Gamma] so that it maps [x] to [T]," following the notation from
--     the [Maps] chapter.
-- [Maps] 장의 표기법에 따라 “부분 맵 [Gamma]에서 [x]가 [T]로 대응되도록 갱신한다”는 뜻으로
-- [x |-> T ; Gamma]를 쓴다.
-- 
--     With these refinements, we are ready to give informal and formal
--     specifications of the typing relation.
-- 이제 타입 부여 관계를 자연어와 형식적 정의로 각각 나타낼 수 있다.
-- *)
-- 
-- Definition context := partial_map ty.
-- 
-- (* ================================================================= *)
-- (** ** Typing Relation *)
-- ** 타입 관계
-- 
-- (**
--                             Gamma x = T1
--                           ------------------                             (T_Var)
--                           Gamma |-- x \in T1
-- 
--                       x |-> T2 ; Gamma |-- t1 \in T1
--                       ------------------------------                     (T_Abs)
--                        Gamma |-- \x:T2,t1 \in T2->T1
-- 
--                         Gamma |-- t1 \in T2->T1
--                           Gamma |-- t2 \in T2
--                          ----------------------                          (T_App)
--                          Gamma |-- t1 t2 \in T1
-- 
--                          -----------------------                         (T_True)
--                          Gamma |-- true \in Bool
-- 
--                          ------------------------                       (T_False)
--                          Gamma |-- false \in Bool
-- 
--     Gamma |-- t1 \in Bool    Gamma |-- t2 \in T    Gamma |-- t3 \in T
--     -----------------------------------------------------------------    (T_If)
--                   Gamma |-- if t1 then t2 else t3 \in T
-- 
--     We can read the three-place relation [Gamma |-- t \in T] as:
--     "under the assumptions in Gamma, the term [t] has the type [T]." *)
-- 삼항 관계 [Gamma |-- t \in T]는 “Gamma의 가정 아래에서 항 [t]의 타입은 [T]다”라고 읽을 수 있다.
-- 
-- (** In the formal development, we write this judgment in
--     [<{ .. }>] brackets, as introduced by the following notational
--     conventions. *)
-- 형식화할 때는 다음 표기 규약을 이용해 이 판단을 [<{ .. }>] 괄호 안에 적는다.
-- 
-- 
-- 
-- Notation "x '|->' v ';' m " := (update m x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v  custom stlc_ty, right associativity) : stlc_scope.
-- 
-- Notation "x '|->' v " := (update empty x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v custom stlc_ty) : stlc_scope.
-- 
-- Notation "'empty'" := empty (in custom stlc_tm) : stlc_scope.
-- 
-- Reserved Notation "<{ Gamma '|--' t '\in' T }>"
--             (at level 0, Gamma custom stlc_tm at level 200, t custom stlc_tm, T custom stlc_ty).
-- 
-- Inductive has_type : context -> tm -> ty -> Prop :=
--   | T_Var : forall Gamma x T1,
--       Gamma x = Some T1 ->
--       <{ Gamma |-- x \in T1 }>
--   | T_Abs : forall Gamma x T1 T2 t1,
--       <{ x |-> T2 ; Gamma |-- t1 \in T1 }> ->
--       <{ Gamma |-- \x:T2, t1 \in T2 -> T1 }>
--   | T_App : forall T1 T2 Gamma t1 t2,
--       <{ Gamma |-- t1 \in T2 -> T1 }> ->
--       <{ Gamma |-- t2 \in T2 }> ->
--       <{ Gamma |-- t1 t2 \in T1 }>
--   | T_True : forall Gamma,
--       <{ Gamma |-- true \in Bool }>
--   | T_False : forall Gamma,
--       <{ Gamma |-- false \in Bool }>
--   | T_If : forall t1 t2 t3 T1 Gamma,
--        <{ Gamma |-- t1 \in Bool }> ->
--        <{ Gamma |-- t2 \in T1 }> ->
--        <{ Gamma |-- t3 \in T1 }> ->
--        <{ Gamma |-- if t1 then t2 else t3 \in T1 }>
-- 
-- where "<{ Gamma '|--' t '\in' T }>" := (has_type Gamma t T) : stlc_scope.
-- 
-- Hint Constructors has_type : core.
-- 
-- (* ================================================================= *)
-- (** ** Examples *)
-- ** 예제
-- 
-- Example typing_example_1 :
--   <{ empty |-- \x:Bool, x \in Bool -> Bool }>.
-- Proof. eauto. Qed.
-- 
-- (** Note that, since we added the [has_type] constructors to the hints
--     database, [eauto] can solve this one immediately. *)
-- [has_type]의 생성자를 힌트 데이터베이스에 추가해 두었으므로 [eauto]가 이 목표를 곧바로 해결한다.
-- 
-- (** For what it's worth, in this case [auto] works too, since our term
--     contains no application nodes: *)
-- 이 항에는 함수 적용 노드가 없으므로 여기서는 [auto]로도 증명할 수 있다.
-- Example typing_example_1' :
--   <{ empty |-- \x:Bool, x \in Bool -> Bool }>.
-- Proof. auto.  Qed.
-- 
-- (** More examples:
-- 예를 더 살펴보자.
-- 
--        empty |-- \x:Bool, \y:Bool->Bool, y (y x)
--              \in Bool -> (Bool->Bool) -> Bool.
-- *)
-- 
-- Example typing_example_2 :
--   <{ empty |--
--     \x:Bool,
--        \y:Bool->Bool,
--           (y (y x)) \in
--     Bool -> (Bool -> Bool) -> Bool }>.
-- Proof. eauto 20. Qed.
-- 
-- (** **** Exercise: 2 stars, standard, optional (typing_example_2_full)
-- **** 연습문제: 별 2개, 표준, 선택 (typing_example_2_full)
-- 
--     Prove the same result without using [auto], [eauto], or
--     [eapply] (or [...]). *)
-- [auto], [eauto], [eapply], [...]를 사용하지 않고 같은 결과를 증명하라.
-- 
-- Example typing_example_2_full :
--  <{ empty |--
--     \x:Bool,
--        \y:Bool->Bool,
--           (y (y x)) \in
--     Bool -> (Bool -> Bool) -> Bool }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** **** Exercise: 2 stars, standard (typing_example_3)
-- **** 연습문제: 별 2개, 표준 (typing_example_3)
-- 
--     Formally prove the following typing derivation holds:
-- 다음 타입 유도가 성립함을 형식적으로 증명하라.
-- 
--     exists T,
--        empty |-- \x:Bool->Bool, \y:Bool->Bool, \z:Bool,
--                    y (x z)
--              \in T.
-- *)
-- 
-- Example typing_example_3 :
--   exists T,
--    <{ empty |--
--       \x:Bool->Bool,
--          \y:Bool->Bool,
--             \z:Bool,
--                (y (x z)) \in
--       T }>.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We can also show that some terms are _not_ typable.  For example,
--     we can check that there is no typing derivation assigning a type
--     to the term [\x:Bool, \y:Bool, x y] -- i.e.,
-- 어떤 항에는 타입을 붙일 수 _없음_을 보일 수도 있다. 예를 들어 [\x:Bool, \y:Bool, x y]에 타입을
-- 부여하는 타입 유도가 존재하지 않음을 확인할 수 있다. 이를 적으면 다음과 같다.
-- 
--     ~ exists T,
--         empty |-- \x:Bool, \y:Bool, x y \in T.
-- *)
-- 
-- Example typing_nonexample_1 :
--   ~ exists T,
--     <{  empty |--
--         \x:Bool,
--             \y:Bool,
--                (x y) \in
--         T }>.
-- Proof.
--   intros Hc. destruct Hc as [T Hc].
--   (* The [clear] tactic is useful here for tidying away bits of
--      the context that we're not going to need again. *)
-- 다시 쓰지 않을 문맥의 가정을 정리할 때는 [clear] 전술이 유용하다.
--   inversion Hc; subst; clear Hc.
--   inversion H4; subst; clear H4.
--   inversion H5; subst; clear H5 H4.
--   inversion H2; subst; clear H2.
--   discriminate H1.
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard, optional (typing_nonexample_3)
-- **** 연습문제: 별 3개, 표준, 선택 (typing_nonexample_3)
-- 
--     Another nonexample:
-- 타입을 붙일 수 없는 예를 하나 더 보자.
-- 
--     ~ (exists S T,
--           empty |-- \x:S, x x \in T).
-- *)
-- 
-- Example typing_nonexample_3 :
--   ~ (exists S T,
--       <{ empty |--
--           \x:S, x x \in T }>).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- End STLC.
-- 
-- (* 2026-08-24 09:57 *)
