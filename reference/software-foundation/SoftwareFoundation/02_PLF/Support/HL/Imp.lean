import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses
import Lean.PrettyPrinter.Delaborator
import Lean.PrettyPrinter.Parenthesizer

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # Imp: Simple Imperative Programs
-- # Imp: 간단한 명령형 프로그램

--  In this chapter, we take a more serious look at how to use Lean as a
--  tool to study other things. Our case study is a *simple imperative
--  programming language* called Imp, embodying a tiny core fragment of
--  conventional mainstream languages such as C and Java.
-- 이 장에서는 Lean을 도구로 삼아 다른 대상을 본격적으로 연구해 본다. 예제로 사용할 Imp는 C나
-- Java처럼 널리 쓰이는 언어에서 핵심 기능 몇 가지만 추린 간단한 명령형 프로그래밍 언어다.
--
--  Here is a familiar mathematical function written in Imp.
-- 다음은 익숙한 수학 함수를 Imp로 작성한 예다.
--
--      Z := X;
--      Y := 1;
--      while (Z ≠ 0) {
--        Y := Y * Z;
--        Z := Z - 1
--      }
--
--  We concentrate here on defining the *syntax* and *semantics* of Imp;
--  later in this volume we develop a theory of *program equivalence* and
--  introduce *Hoare Logic*, a popular logic for reasoning about imperative
--  programs.
-- 여기서는 Imp의 구문과 의미를 정의한다. 이후 장에서는 두 프로그램이 동등하다는 것이 무슨 뜻인지
-- 살펴보고, 명령형 프로그램의 동작을 추론하는 데 널리 쓰이는 호어 논리를 소개한다.
--
--  We build Imp in three layers. The first — a core language of
--  *arithmetic and boolean expressions* — is developed in its own chapter,
--  *Slang*; read that one first. There you meet the abstract syntax of
--  arithmetic expressions (`Aexp`) and boolean expressions (`Bexp`), their
--  evaluation both as a recursive *function* and as an inductive
--  *relation* (proved equivalent), and a small `optimize0plus` program
--  transformation together with its correctness proof. Those expressions
--  are *variable-free*.
-- Imp는 세 단계로 구성한다. 먼저 Slang 장에서 산술식과 불 식만 있는 핵심 언어를 만들므로 그 장부터
-- 읽자. Slang에서는 산술식(`Aexp`)과 불 식(`Bexp`)의 추상 구문을 정의하고, 식의 평가를 재귀 함수와
-- 귀납적 관계로 각각 표현한 뒤 두 정의가 동등함을 증명한다. 간단한 프로그램 변환 `optimize0plus`와
-- 그 정당성 증명도 다룬다. 이때까지 식에는 변수가 없다.
--
--  This chapter picks up from there. First we extend the expressions with
--  *variables*; then we add a language of *commands* — assignment,
--  conditionals, sequencing, and loops.
-- 이 장에서는 그 식에 변수를 추가한다. 이어서 대입, 조건 분기, 순차 실행, 반복을 표현하는 명령을
-- 정의한다.

--  ## Expressions With Variables
-- ## 변수를 포함하는 식

--  Let's return to defining Imp. The next thing we need to do is to enrich
--  our arithmetic and boolean expressions with variables. To keep things
--  simple, we'll assume that all variables are global and that they only
--  hold numbers.
-- 다시 Imp의 정의로 돌아가 산술식과 불 식에 변수를 추가하자. 간단히 하기 위해 모든 변수는 전역
-- 변수이며 수만 저장한다고 가정한다.

--  ### States
-- ### 상태

--  Since we'll want to look variables up to find out their current values,
--  we'll use total maps from the `Typeclasses` chapter of *Logical
--  Foundations*. A *machine state* (or just *state*) represents the
--  current values of all variables at some point in the execution of a
--  program.
-- 변수의 현재 값을 조회하려면 *Logical Foundations*의 `Typeclasses` 장에서 다룬 전역 함수 맵(total
-- map)이 필요하다. 프로그램 실행 중 특정 시점에 각 변수가 어떤 값을 갖는지를 기계 상태 또는 줄여서
-- 상태라고 한다.
--
--  For simplicity, we assume that the state is defined for *all*
--  variables, even though any given program is only able to mention a
--  finite number of them. Because each variable stores a natural number,
--  we represent the state as a total map from strings (variable names) to
--  `Nat`, and will use `0` as the default value in the store.
-- 한 프로그램에서 쓸 수 있는 변수 이름은 유한하지만, 편의상 상태에는 모든 변수의 값이 정해져
-- 있다고 가정한다. 각 변수에는 자연수가 들어가므로 상태를 문자열(변수 이름)에서 `Nat`로 가는 전역
-- 함수 맵으로 나타내고, 저장소의 기본값은 `0`으로 정한다.
--
--  We give the type of variable identifiers a name, `Ident`. For now it is
--  just `String`; naming it makes the intent clearer.
-- 변수 식별자의 타입에 `Ident`라는 이름을 붙인다. 지금은 `String`과 같은 타입이지만 이름을 통해
-- 용도를 드러낼 수 있다.

open scoped MyGetElem

abbrev Ident := String
abbrev State := TotalMap Ident Nat

--  ### Syntax
-- ### 구문

--  We can add variables to the arithmetic expressions we had before simply
--  by including one more constructor. (This is a fresh `Aexp`, replacing
--  the variable-free one from the Slang chapter.)
-- 앞서 정의한 산술식에 생성자 하나를 추가하면 변수를 사용할 수 있다. 여기서 정의하는 새 `Aexp`는
-- Slang 장의 변수 없는 식을 대체한다.

inductive Aexp where
  | num (n : Nat)
  | id (x : Ident)                -- NEW
  | plus (a₁ a₂ : Aexp)
  | minus (a₁ a₂ : Aexp)
  | mult (a₁ a₂ : Aexp)

--  The `Bexp` definition is unchanged, except that it now refers to the
--  new `Aexp`.
-- `Bexp`의 정의는 이제 새 `Aexp`를 참조한다는 점만 달라진다.

inductive Bexp where
  | bool (b : Bool)
  | eq (a₁ a₂ : Aexp)
  | neq (a₁ a₂ : Aexp)
  | le (a₁ a₂ : Aexp)
  | gt (a₁ a₂ : Aexp)
  | not (b : Bexp)
  | and (b₁ b₂ : Bexp)

--  Defining a few variable names as shorthands will make examples easier
--  to read.
-- 몇몇 변수 이름에 약칭을 붙여 두면 예제를 읽기가 쉽다.

abbrev W : Ident := "W"
abbrev X : Ident := "X"
abbrev Y : Ident := "Y"
abbrev Z : Ident := "Z"

--  ### Notation
-- ### 표기법

--  To make Imp programs easier to read and write, we introduce some
--  notation.
-- Imp 프로그램을 읽고 쓰기 쉽도록 몇 가지 표기법을 도입한다.
--
--  By convention, our notation always treats identifiers starting with
--  capital Latin letters as being literal names in Imp. Thus `X`, `Y`, and
--  `Z` are Imp variables. Meanwhile, names beginning with lowercase Latin
--  letters (like `a` or `c`) are treated as Lean variables, with the
--  exception `true`/`false`, which are `Bexp` literals. Allowing Lean
--  variables in Imp programs will be useful later when we need to write
--  theorems about Imp programs. For Lean terms `e` that are not variables,
--  `~e` splices `e` into Imp syntax. We will rarely need to use this in
--  this book; we'll point out examples of this when they occur.
-- 대문자로 시작하는 식별자는 Imp의 변수 이름 자체로 해석한다. 따라서 `X`, `Y`, `Z`는 Imp 변수다.
-- 소문자로 시작하는 `a`나 `c` 등은 Lean 변수로 해석한다. 단, `true`/`false`는 `Bexp` 리터럴이다.
-- 나중에 Imp 프로그램에 관한 정리를 쓸 때 Imp 구문 안에서 Lean 변수를 쓸 수 있으면 편리하다. 변수
-- 이외의 Lean 항 `e`를 넣으려면 `~e`라고 쓴다. 그러면 `e`가 들어간다. 이 책에서는 드물게
-- 등장하므로 실제로 쓰는 곳에서 짚겠다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: arithmetic expressions)
--  Briefly, here is how the blocks below fit together:
-- 다음 세부 사항은 건너뛰어도 좋다. 산술식 표기를 구현하는 아래 코드 블록들은 다음과 같이
-- 연결된다.
--  - The `declare_syntax_cat` directive adds a new non-terminal to Lean's
--    grammar, called `imp_aexp`. We'll add additional non-terminals
--    further below.
-- - `declare_syntax_cat`은 Lean 문법에 `imp_aexp`라는 비단말 기호를 추가한다. 아래에서 다른 비단말
-- 기호도 추가한다.
--  - Each `syntax` directive defines a grammar production. Seven of them
--    build the `imp_aexp` category itself: the first two make a numeric
--    literal and an identifier into an `imp_aexp`, the next three build
--    larger expressions (with annotations that fix precedence and
--    associativity), and the last two are parentheses for grouping and
--    `~`, the escape back to Lean. The eighth, `aexp { … }`, is a
--    production of Lean's own `term` category — it is what lets an Imp
--    expression appear in ordinary Lean code.
-- - `syntax` 지시문 하나가 문법 생성 규칙 하나를 정의한다. 처음 일곱 규칙은 `imp_aexp`를 구성한다.
-- 처음 두 규칙은 숫자 리터럴과 식별자를 각각 `imp_aexp`로 만든다. 다음 세 규칙은 연산자의
-- 우선순위와 결합 방향을 지정하면서 더 큰 식을 만든다. 마지막 두 규칙은 괄호로 식을 묶거나 `~`로
-- Lean 구문을 끼워 넣는다. 여덟째 규칙인 `aexp { … }`는 Lean의 `term` 범주에 속하므로 일반 Lean
-- 코드 안에서도 Imp 식을 쓸 수 있다.
--  - Finally, `macro_rules` is used to translate each production of the
--    `imp_aexp` non-terminal into a Lean expression.
-- - 마지막으로 `macro_rules`는 비단말 기호 `imp_aexp`의 각 생성 규칙을 Lean 식으로 변환한다.

/-- Arithmetic expressions of Imp -/
-- Imp의 산술식
declare_syntax_cat imp_aexp
/-- Numeric literal -/
-- 숫자 리터럴
syntax:max num : imp_aexp
/-- `Ident` or Lean identifier -/
-- `Ident` 또는 Lean 식별자
syntax:max ident : imp_aexp
/-- Addition -/
-- 덧셈
syntax:65 imp_aexp:65 " + " imp_aexp:66 : imp_aexp
/-- Subtraction -/
-- 뺄셈
syntax:65 imp_aexp:65 " - " imp_aexp:66 : imp_aexp
/-- Multiplication -/
-- 곱셈
syntax:70 imp_aexp:70 " * " imp_aexp:71 : imp_aexp
/-- Parentheses for grouping -/
-- 그룹을 지정하는 괄호
syntax:max "(" imp_aexp ")" : imp_aexp
/-- Escape to Lean -/
-- Lean 구문 끼워 넣기
syntax:max "~" term:max : imp_aexp

/-- Embed an Imp arithmetic expression into a Lean term -/
-- Imp 산술식을 Lean 항에 삽입한다.
syntax:80 "aexp " "{" imp_aexp "}" : term

namespace Imp.Elab

open Lean Elab Term Meta

def withSourceInfoOf {kind : Name} (ref : Syntax) (stx : TSyntax kind)
    (canonical := true) : TSyntax kind :=
  let info := SourceInfo.fromRef ref (canonical := canonical)
  ⟨stx.raw.setInfo info⟩

def isGreek (c : Char) : Bool :=
  let n := c.val.toNat
  decide (
    (0x0370 ≤ n ∧ n ≤ 0x03ff) ∨
    (0x1f00 ≤ n ∧ n ≤ 0x1fff))

inductive IdentKind where
  | object
  | metavar
  deriving BEq

def classifyIdent? (id : Lean.Ident) : Option (IdentKind × String) := do
  let Name.str .anonymous s := id.getId.eraseMacroScopes
    | failure
  if s.isEmpty || s.contains '.' then failure
  let c := s.front
  if c.isUpper then return (.object, s)
  else if c.isLower || isGreek c then return (.metavar, s)
  else failure

def mkObjectIdentFrom (ref : Syntax) (name : String) : Lean.Ident :=
  mkIdentFrom ref (Name.mkSimple name)

def elabMetavarOnlyIdent (what : String) (expectedType : Term) (x : Lean.Ident) :
    MacroM Term := do
  match classifyIdent? x with
  | some (.metavar, _) => `(($x : $expectedType))
  | some (.object, name) =>
      Macro.throwErrorAt x
        s!"no Imp {what} named `{name}`; capitalized bare names are always \
read as Imp identifiers — use a lowercase name or escape with `~` to refer to Lean name"
  | none => Macro.throwErrorAt x "invalid bare identifier"

macro_rules
  | `(aexp { $exp:imp_aexp }) => do
    let stx ← match exp with
      | `(imp_aexp| $n:num) => ``(Aexp.num $n)
      | `(imp_aexp| ~$e:term) => ``(($e : Aexp))
      | `(imp_aexp| $x:ident) =>
          match classifyIdent? x with
          | some (.object, name) =>
              let nameLit : Term := ⟨Syntax.mkStrLit name⟩
              ``(Aexp.id $nameLit)
          | some (.metavar, _) => ``(($x : Aexp))
          | none => Macro.throwErrorAt x "invalid bare identifier"
      | `(imp_aexp| $a + $b) => ``(Aexp.plus (aexp {$a}) (aexp {$b}))
      | `(imp_aexp| $a - $b) => ``(Aexp.minus (aexp {$a}) (aexp {$b}))
      | `(imp_aexp| $a * $b) => ``(Aexp.mult (aexp {$a}) (aexp {$b}))
      | `(imp_aexp| ($a)) => ``(aexp {$a})
      | _ => Lean.Macro.throwUnsupported
    return withSourceInfoOf exp stx

end Imp.Elab
--  END DETAILS
-- 세부 설명 끝

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: boolean expressions)
-- 다음 세부 사항은 건너뛰어도 된다(불리언 식의 표기 구현).
/-- Boolean expressions of Imp -/
-- Imp의 불리언 식
declare_syntax_cat imp_bexp
/-- Boolean literal (`true` or `false`) and Lean identifier -/
-- 불리언 리터럴(`true` 또는 `false`)과 Lean 식별자
syntax:max ident : imp_bexp
/-- Equality of arithmetic expressions -/
-- 두 산술식의 값이 같은지 비교한다.
syntax:50 imp_aexp:51 " = " imp_aexp:51 : imp_bexp
/-- Disequality of arithmetic expressions -/
-- 두 산술식의 값이 다른지 비교한다.
syntax:50 imp_aexp:51 " ≠ " imp_aexp:51 : imp_bexp
/-- Less than or equal -/
-- 작거나 같다.
syntax:50 imp_aexp:51 " ≤ " imp_aexp:51 : imp_bexp
/-- Greater than -/
-- 크다.
syntax:50 imp_aexp:51 " > " imp_aexp:51 : imp_bexp
/-- Boolean negation -/
-- 불리언 부정
syntax:70 "¬ " imp_bexp:70 : imp_bexp
/-- Boolean conjunction (right associative) -/
-- 불리언 논리곱(오른쪽 결합)
syntax:35 imp_bexp:36 " ∧ " imp_bexp:35 : imp_bexp
/-- Parentheses for grouping -/
-- 그룹을 지정하는 괄호
syntax:max "(" imp_bexp ")" : imp_bexp
/-- Escape to Lean -/
-- Lean 구문 끼워 넣기
syntax:max "~" term:max : imp_bexp

/-- Embed an Imp boolean expression into a Lean term -/
-- Imp 불리언 식을 Lean 항 안에 삽입한다.
syntax:80 "bexp " "{" imp_bexp "}" : term
--  END DETAILS
-- 세부 설명 끝

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: boolean expressions, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(불리언 식의 표기 구현과 매크로 규칙).
namespace Imp.Elab

open Lean

macro_rules
  | `(bexp { $exp:imp_bexp }) => do
    let stx ← match exp with
      | `(imp_bexp| true) => ``(Bexp.bool true)
      | `(imp_bexp| false) => ``(Bexp.bool false)
      | `(imp_bexp| $x:ident) => do elabMetavarOnlyIdent "boolean" (← ``(Bexp)) x
      | `(imp_bexp| ~$e:term) => ``(($e : Bexp))
      | `(imp_bexp| $a:imp_aexp = $b:imp_aexp) => ``(Bexp.eq (aexp {$a}) (aexp {$b}))
      | `(imp_bexp| $a:imp_aexp ≠ $b:imp_aexp) => ``(Bexp.neq (aexp {$a}) (aexp {$b}))
      | `(imp_bexp| $a:imp_aexp ≤ $b:imp_aexp) => ``(Bexp.le (aexp {$a}) (aexp {$b}))
      | `(imp_bexp| $a:imp_aexp > $b:imp_aexp) => ``(Bexp.gt (aexp {$a}) (aexp {$b}))
      | `(imp_bexp| ¬ $b:imp_bexp) => ``(Bexp.not (bexp {$b}))
      | `(imp_bexp| $b₁:imp_bexp ∧ $b₂:imp_bexp) => ``(Bexp.and (bexp {$b₁}) (bexp {$b₂}))
      | `(imp_bexp| ($b:imp_bexp)) => ``(bexp {$b})
      | _ => Macro.throwUnsupported
    return withSourceInfoOf exp stx

end Imp.Elab
--  END DETAILS
-- 세부 설명 끝

#check aexp { 3 + (X * 2) }
#check bexp { true ∧ ¬(X ≤ 4) }
#check fun x:Aexp => aexp { 3 + x }
#check fun x:Aexp => aexp { 3 + ~(Aexp.mult x x) }

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: printing expressions back)
--  Here, we write a suite of *delaborators* for `Aexp` and `Bexp`.
--  Delaborators are like the opposite of `macro_rules` — they are used to
--  pretty print *elaborated* terms back to the user.
-- 다음 세부 사항은 건너뛰어도 된다(식을 원래 표기로 출력하는 방법). 여기서는 `Aexp`와 `Bexp`의
-- *역정교화기(delaborator)*를 작성한다. 역정교화기는 `macro_rules`와 반대 방향으로 동작한다고
-- 생각하면 된다. *정교화된* 항을 사용자가 읽기 좋은 표기로 되돌려 출력하는 역할이다.

namespace Imp.Delab

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer Imp.Elab

@[category_parenthesizer imp_aexp]
def imp_aexp.parenthesizer : CategoryParenthesizer := fun prec => do
  maybeParenthesize `imp_aexp true wrapParens prec <|
    parenthesizeCategoryCore `imp_aexp prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let stxInfo := SourceInfo.fromRef stx
    let stx := stx.setInfo .none
    let pstx ← `(imp_aexp| ($(⟨stx⟩)))
    return pstx.raw.setInfo stxInfo

@[category_parenthesizer imp_bexp]
def imp_bexp.parenthesizer : CategoryParenthesizer := fun prec => do
  Parenthesizer.maybeParenthesize `imp_bexp true wrapParens prec <|
    Parenthesizer.parenthesizeCategoryCore `imp_bexp prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let stxInfo := SourceInfo.fromRef stx
    let stx := stx.setInfo .none
    let pstx ← `(imp_bexp| ($(⟨stx⟩)))
    return pstx.raw.setInfo stxInfo

/--
Recognizes a term as being an `aexp { ... }` expression.

항이 `aexp { ... }` 형태의 식인지 판별한다.
-/
def getAexp (stx : Term) : TSyntax `imp_aexp :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `(aexp { $e:imp_aexp }) => return e
    | `($id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) => `(imp_aexp| $id:ident)
        | _ => `(imp_aexp| ~$stx)
    | _ => `(imp_aexp| ~$stx)

@[app_unexpander Aexp.num]
private def Aexp.unexpandNum : Unexpander
  | `($_ $n:num) => `(aexp { $n:num })
  | _ => throw ()

@[app_unexpander Aexp.id]
private def Aexp.unexpandId : Unexpander
  | `($_ $s:str) => do
      let id := mkObjectIdentFrom s.raw s.getString
      match classifyIdent? id with
      | some (.object, _) => `(aexp { $id:ident })
      | _ => throw ()
  | _ => throw ()

@[app_unexpander Aexp.plus]
private def Aexp.unexpandPlus : Unexpander
  | `($_ $a $b) => `(aexp { $(getAexp a) + $(getAexp b) })
  | _ => throw ()

@[app_unexpander Aexp.minus]
private def Aexp.unexpandMinus : Unexpander
  | `($_ $a $b) => `(aexp { $(getAexp a) - $(getAexp b) })
  | _ => throw ()

@[app_unexpander Aexp.mult]
private def Aexp.unexpandMult : Unexpander
  | `($_ $a $b) => `(aexp { $(getAexp a) * $(getAexp b) })
  | _ => throw ()

/--
Recognizes a term as being an `bexp { ... }` expression.

항이 `bexp { ... }` 형태의 식인지 판별한다.
-/
def getBexp (stx : Term) : TSyntax `imp_bexp :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `(bexp { $e:imp_bexp }) => return e
    | `($id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) => `(imp_bexp| $id:ident)
        | _ => `(imp_bexp| ~$stx)
    | _ => `(imp_bexp| ~$stx)

/--
Delaborator for `Bexp.bool`. This is needed since we want to be sure we are
matching on the actual `true`/`false` expressions, rather than matching on the
delaborated identifiers `true`/`false` (which might not be accurate).

`Bexp.bool`의 역정교화기다. 역정교화한 뒤의 식별자 `true`와 `false`만 보고 판별하면 결과가
정확하지 않을 수 있으므로, 실제 `true`와 `false` 식을 직접 대조한다.
-/
@[app_delab Bexp.bool]
private def BExp.delabBool : Delab := whenPPOption getPPNotation do
  let e ← getExpr
  guard <| e.isAppOfArity ``Bexp.bool 1
  match_expr e.appArg! with
  | true => `(bexp { $(mkIdent `true):ident })
  | false => `(bexp { $(mkIdent `false):ident })
  | _ => failure

@[app_unexpander Bexp.eq]
private def Bexp.unexpandEq : Unexpander
  | `($_ $a $b) => `(bexp { $(getAexp a):imp_aexp = $(getAexp b):imp_aexp })
  | _ => throw ()

@[app_unexpander Bexp.neq]
private def Bexp.unexpandNeq : Unexpander
  | `($_ $a $b) => `(bexp { $(getAexp a):imp_aexp ≠ $(getAexp b):imp_aexp })
  | _ => throw ()

@[app_unexpander Bexp.le]
private def Bexp.unexpandLe : Unexpander
  | `($_ $a $b) => `(bexp { $(getAexp a):imp_aexp ≤ $(getAexp b):imp_aexp })
  | _ => throw ()

@[app_unexpander Bexp.gt]
private def Bexp.unexpandGt : Unexpander
  | `($_ $a $b) => `(bexp { $(getAexp a):imp_aexp > $(getAexp b):imp_aexp })
  | _ => throw ()

@[app_unexpander Bexp.not]
private def Bexp.unexpandNot : Unexpander
  | `($_ $a) => `(bexp { ¬ $(getBexp a):imp_bexp })
  | _ => throw ()

@[app_unexpander Bexp.and]
private def Bexp.unexpandAnd : Unexpander
  | `($_ $a $b) => `(bexp { $(getBexp a):imp_bexp ∧ $(getBexp b):imp_bexp })
  | _ => throw ()

end Imp.Delab
--  END DETAILS
-- 세부 설명 끝

--  The pretty-printed version of an expression might not exactly match its
--  original form. For example, the parentheses around `X * 2` in
--  `aexp { 3 + (X * 2) }` are not printed because they are redundant,
--  which the parenthesizer knows.
-- 보기 좋게 출력한 식의 모양은 원래 표기와 조금 다를 수 있다. 예를 들어 `aexp { 3 + (X * 2) }`에서
-- `X * 2`를 감싼 괄호는 출력하지 않는다. 괄호를 배치하는 단계에서 이 괄호가 불필요하다고 판단하기
-- 때문이다.

/-- info: aexp {3 + X * 2} : Aexp -/
#guard_msgs in
#check aexp { 3 + (X * 2) }

/-- info: bexp {true ∧ ¬ (X ≤ 4)} : Bexp -/
#guard_msgs in
#check bexp { true ∧ ¬(X ≤ 4) }

--  ### Evaluation
-- ### 평가

--  The arithmetic and boolean evaluators must now be extended to handle
--  variables, taking a state `st` as an extra argument. A variable is
--  looked up in the state with the map-indexing notation `st[x]` from the
--  `Typeclasses` chapter in the Logical Foundations book. For the notation
--  to work, we used `open scoped MyGetElem` earlier, which opens only the
--  scoped items like notation from the module.
-- 산술식과 불리언 식의 평가기가 변수를 처리할 수 있도록 상태 `st`를 추가 인자로 받게 하자. 변수
-- 값은 1권 Logical Foundations의 `Typeclasses` 장에서 정의한 사상 조회 표기 `st[x]`로 읽는다.
-- 앞에서 `open scoped MyGetElem`을 쓴 이유도 이 표기를 쓰기 위해서다. 이 명령은 모듈 전체가 아니라
-- 표기처럼 해당 범위에 등록한 항목만 연다.

def Aexp.eval (st : State) (a : Aexp) : Nat :=
  match a with
  | num   n     =>  n
  | id    x     =>  st[x]                    -- NEW
  | plus  a₁ a₂ =>  a₁.eval st + a₂.eval st
  | minus a₁ a₂ =>  a₁.eval st - a₂.eval st
  | mult  a₁ a₂ =>  a₁.eval st * a₂.eval st

def Bexp.eval (st : State) (b : Bexp) : Bool :=
  match b with
  | bool b      =>  b
  | eq   a₁ a₂  =>  a₁.eval st == a₂.eval st
  | neq  a₁ a₂  =>  a₁.eval st != a₂.eval st
  | le   a₁ a₂  =>  a₁.eval st ≤  a₂.eval st
  | gt   a₁ a₂  =>  a₁.eval st >  a₂.eval st
  | not  b₁     =>  !b₁.eval st
  | and  b₁ b₂  =>  b₁.eval st && b₂.eval st

@[simp] theorem Aexp.eval_num (st : State) (n : Nat) :
    (num n).eval st = n := by rfl
@[simp] theorem Aexp.eval_id (st : State) (x : Ident) :
    (Aexp.id x).eval st = st[x] := by rfl
@[simp] theorem Aexp.eval_plus (st : State) (a₁ a₂ : Aexp) :
    (plus a₁ a₂).eval st = a₁.eval st + a₂.eval st := by rfl
@[simp] theorem Aexp.eval_minus (st : State) (a₁ a₂ : Aexp) :
    (minus a₁ a₂).eval st = a₁.eval st - a₂.eval st := by rfl
@[simp] theorem Aexp.eval_mult (st : State) (a₁ a₂ : Aexp) :
    (mult a₁ a₂).eval st = a₁.eval st * a₂.eval st := by rfl

@[simp] theorem Bexp.eval_bool (st : State) (b : Bool) :
    (bool b).eval st = b := by rfl
@[simp] theorem Bexp.eval_eq (st : State) (a₁ a₂ : Aexp) :
    (eq a₁ a₂).eval st = (a₁.eval st == a₂.eval st) := by rfl
@[simp] theorem Bexp.eval_neq (st : State) (a₁ a₂ : Aexp) :
    (neq a₁ a₂).eval st = (a₁.eval st != a₂.eval st) := by rfl
@[simp] theorem Bexp.eval_le (st : State) (a₁ a₂ : Aexp) :
    (le a₁ a₂).eval st = (a₁.eval st ≤ a₂.eval st : Bool) := by rfl
@[simp] theorem Bexp.eval_gt (st : State) (a₁ a₂ : Aexp) :
    (gt a₁ a₂).eval st = (a₁.eval st > a₂.eval st : Bool) := by rfl
@[simp] theorem Bexp.eval_not (st : State) (b : Bexp) :
    (not b).eval st = !b.eval st := by rfl
@[simp] theorem Bexp.eval_and (st : State) (b₁ b₂ : Bexp) :
    (and b₁ b₂).eval st = (b₁.eval st && b₂.eval st) := by rfl

--  We reuse the total-map notation (`x →ₜ v` etc.) for states.
-- 상태에도 전체 맵의 표기(`x →ₜ v` 등)를 그대로 사용한다.

example : aexp { 3 + (X * 2) }.eval (X →ₜ 5) = 13 := by rfl

example : aexp { Z + (X * Y) }.eval (X →ₜ 5 ; Y →ₜ 4) = 20 := by rfl

example : bexp { true ∧ ¬(X ≤ 4) }.eval (X →ₜ 5) = true := by rfl

--  ## Commands
-- ## 명령

--  Now we are ready to define the syntax and behavior of Imp *commands*
--  (or *statements*). Informally, commands `c` are described by the
--  following BNF grammar:
-- 이제 Imp *명령*(또는 *문장*)의 구문과 동작을 정의할 준비가 되었다. 명령 `c`의 형태는
-- 비형식적으로 다음 BNF 문법으로 표현한다.

--  c ::= skip
--      | x := a
--      | c ; c
--      | if ( b ) { c } else { c }
--      | while ( b ) { c }

--  Here is the formal definition of the abstract syntax of commands.
-- 명령의 추상 구문을 형식적으로 정의하면 다음과 같다.

inductive Com where
  | skip
  | asgn (x : Ident) (a : Aexp)
  | seq (c₁ c₂ : Com)
  | cond (b : Bexp) (c₁ c₂ : Com)
  | whileDo (b : Bexp) (c : Com)

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
/-- Imp commands -/
-- Imp 명령
declare_syntax_cat imp_com
/-- The command that does nothing (`skip`) -/
-- 아무 일도 하지 않는 명령(`skip`)
syntax:max ident : imp_com
/-- Sequencing: one command after another (right associative; min + 1 = 11) -/
-- 순차 실행은 한 명령에 이어 다음 명령을 실행한다. 오른쪽으로 결합하며 우선순위는 min + 1 =
-- 11이다.
syntax:80 imp_com:11 Lean.Parser.semicolonOrLinebreak ppHardSpace imp_com:min : imp_com
/-- Assignment -/
-- 대입
syntax:max ident ppHardSpace ":=" ppHardSpace imp_aexp : imp_com
/-- Conditional -/
-- 조건문
syntax:max "if " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" ppHardSpace "else" ppHardSpace "{" imp_com "}" : imp_com
/-- Loop -/
-- 루프
syntax:max "while " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" : imp_com
/-- Escape to Lean -/
-- Lean 구문 끼워 넣기
syntax:max "~" term:max : imp_com

/-- Include an Imp command in Lean code -/
-- Lean 코드에 Imp 명령을 삽입한다.
syntax:80 "imp" ppHardSpace "{" imp_com "}" : term

namespace Com

open Lean Imp.Elab

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| $x:ident) => do elabMetavarOnlyIdent "command" (← ``(Com)) x
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
          match classifyIdent? x with
          | some (.object, name) =>
              let nameLit : Term := ⟨Syntax.mkStrLit name⟩
              ``(Com.asgn $nameLit (aexp {$a}))
          | some (.metavar, _) => ``(Com.asgn $x (aexp {$a}))
          | none => Macro.throwErrorAt x "invalid bare identifier"
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return withSourceInfoOf s stx

end Com

open scoped Com
--  END DETAILS
-- 세부 설명 끝

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: printing commands back)
-- 다음 세부 사항은 건너뛰어도 된다(명령을 원래 표기로 출력하는 방법).
namespace Imp.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Elab

/--
Recognizes a term as being an `imp { ... }` expression.

항이 `imp { ... }` 형태의 식인지 판별한다.
-/
def getImp (stx : Term) : TSyntax `imp_com :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `(imp { $e:imp_com }) => return e
    | `($id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) => `(imp_com| $id:ident)
        | _ => `(imp_com| ~$stx)
    | _ => `(imp_com| ~$stx)

@[app_unexpander Com.skip]
def unexpandComSkip : Unexpander
  | _ => `(imp { $(mkIdent `skip):ident })

@[app_unexpander Com.asgn]
def unexpandComAsgn : Unexpander
  | `($_ $x:ident $a) => `(imp { $x:ident := $(getAexp a) })
  | `($_ $s:str $a) => do
      let id := mkObjectIdentFrom s.raw s.getString
      match classifyIdent? id with
      | some (.object, _) => `(imp { $id:ident := $(getAexp a) })
      | _ => throw ()
  | _ => throw ()

@[app_unexpander Com.seq]
def unexpandComSeq : Unexpander
  | `($_ $a $b) =>
    match a with
    | `(imp { $_ ; $_ }) =>
      -- seq syntax is right associative, so need to quote `a`
-- seq 구문은 오른쪽으로 결합하므로 `a`를 구문 인용으로 감싸야 한다.
      `(imp { ~$a ; $(getImp b):imp_com })
    | _ =>
      `(imp { $(getImp a):imp_com ; $(getImp b):imp_com })
  | _ => throw ()

@[app_unexpander Com.cond]
def unexpandComCond : Unexpander
  | `($_ $b $c₁ $c₂) => `(imp { if ($(getBexp b)) { $(getImp c₁) } else { $(getImp c₂) } })
  | _ => throw ()

@[app_unexpander Com.whileDo]
def unexpandComWhileDo : Unexpander
  | `($_ $b $c) => `(imp { while ($(getBexp b)) { $(getImp c) } })
  | _ => throw ()

end Imp.Delab
--  END DETAILS
-- 세부 설명 끝

--  As an example, here is the factorial function again, written as a
--  formal definition. When this command terminates, the variable `Y` will
--  contain the factorial of the initial value of `X`. (Compare this to the
--  concrete Imp program at the very start of the chapter.)
-- 앞에서 본 팩토리얼 함수를 형식적 정의로 다시 써 보자. 이 명령이 종료하면 변수 `Y`에는 `X`의
-- 초깃값의 팩토리얼이 들어 있다. 이 장 맨 앞의 구체적인 Imp 프로그램과 비교해 보라.

def fact_in_lean : Com := imp {
  Z := X
  Y := 1
  while (Z ≠ 0) {
    Y := Y * Z
    Z := Z - 1
  }
}

--  Because we registered a delaborator, we can inspect a defined program
--  with `#print`, which pretty-prints (i.e., delaborates) the stored
--  definition using the same syntax:
-- 역정교화기를 등록했으므로 `#print`로 정의된 프로그램을 살펴볼 수 있다. 그러면 저장된 정의를
-- 역정교화해 같은 구문으로 출력한다.

#print fact_in_lean

--  Output:
--    def fact_in_lean : Com :=
--    imp {Z := X; Y := 1; while (Z ≠ 0) {Y := Y * Z; Z := Z - 1}}

--  ### Desugaring Notations
-- ### 표기법을 풀어 보기

--  Even though the notations are useful for getting the high-level
--  picture, it's sometimes helpful to turn off the notation to see the
--  parsed structure as a plain term. This can be done with
--  `set_option pp.notation false` (which we briefly mentioned in the
--  `Typeclasses` chapter) as follows:
-- 표기법은 식의 전체 구조를 파악하는 데 유용하다. 반대로 표기를 끄고 파싱된 구조를 기본 항으로
-- 확인하면 도움이 될 때도 있다. `Typeclasses` 장에서 잠깐 언급한 `set_option pp.notation false`를
-- 다음과 같이 사용하면 된다.

#check imp { X := X + 1 }

--  Output:
--    imp {X := X + 1} : Com

set_option pp.notation false in
#check imp { X := X + 1 }

--  Output:
--    Com.asgn "X" ((Aexp.id "X").plus (Aexp.num 1)) : Com

--  ### More Examples
-- ### 추가 예제

--  A few more examples.
-- 몇 가지 예를 더 살펴보자.
--
--  Assignment:

def plus2 : Com := imp { X := X + 2 }
def multXandYinZ : Com := imp { Z := X * Y }

--  Loops:

def subtract_slowly_body : Com := imp {
  Z := Z - 1;
  X := X - 1
}

def subtract_slowly : Com := imp {
  while (X ≠ 0) {
    subtract_slowly_body
  }
}

def subtract_3_from_5_slowly : Com := imp {
  X := 3;
  Z := 5;
  subtract_slowly
}

--  An infinite loop:
-- 무한 루프의 예다.

def loop : Com := imp { while (true) { skip } }

--  ## Evaluating Commands
-- ## 명령 평가

--  Next we need to define what it means to evaluate an Imp command. The
--  fact that `while` loops don't necessarily terminate makes defining an
--  evaluation function tricky.
-- 이제 Imp 명령을 평가한다는 것이 무엇인지 정의하자. `while` 루프가 항상 종료하는 것은 아니므로
-- 평가 함수를 정의하기가 까다롭다.

--  ### Evaluation as a Function (Failed Attempt)
-- ### 함수로 정의한 평가: 실패한 시도

--  In a more conventional language we could define the evaluation function
--  as follows:
-- 일반적인 프로그래밍 언어라면 평가 함수를 다음과 같이 정의할 수 있다.

sf_expect_failure_in
  def Com.eval (st : State) (c : Com) : State :=
    match c with
    | imp {skip} => st
    | imp {x := a} => (x →ₜ a.eval st ; st)
    | imp {c₁; c₂} =>
        let st' := eval st c₁
        eval st' c₂
    | imp {if (b) {c₁} else {c₂}} =>
        if b.eval st then eval st c₁
        else eval st c₂
    | imp {while (b) {c}} =>
        if b.eval st then eval st (imp { c; while (b) {c}})
        --                ^-- recursive call without a decreasing argument
        -- ^-- 인자가 줄어들지 않는 재귀 호출
        else st

--  Output:
--    fail to show termination for
--      Com.eval
--    with errors
--    failed to infer structural recursion:
--    Cannot use parameter st:
--      the type TotalMap Ident Nat does not have a `.brecOn` recursor
--    Cannot use parameter c:
--      failed to eliminate recursive application
--        eval st (imp {c; while (b) {c}})
--
--
--    failed to prove termination, possible solutions:
--      - Use `have`-expressions to prove the remaining goals
--      - Use `termination_by` to specify a different well-founded relation
--      - Use `decreasing_by` to specify your own tactic for discharging this kind of goal
--    st : State
--    b : Bexp
--    c : Com
--    h✝ : Bexp.eval st b = true
--    ⊢ 1 + sizeOf c + (1 + sizeOf b + sizeOf c) < 1 + sizeOf b + sizeOf c

--  Lean doesn't accept such a definition because the function we want to
--  define is not guaranteed to terminate. Indeed, it *doesn't* always
--  terminate: the full `Com.eval` applied to the `loop` program above
--  would run forever. Since Lean aims to be not just a programming
--  language but also a consistent logic, any potentially non-terminating
--  function must be rejected.
-- Lean은 이 함수가 반드시 종료한다는 보장이 없으므로 정의를 거부한다. 실제로 *항상 종료하지는
-- 않는다*. 완전한 `Com.eval`을 위의 `loop` 프로그램에 적용하면 영원히 실행된다. Lean은 프로그래밍
-- 언어이면서 일관된 논리 체계여야 하므로 종료하지 않을 수 있는 함수는 거부해야 한다.
--
--  Here is what would go wrong if Lean allowed non-terminating recursive
--  functions:
-- Lean이 종료하지 않는 재귀 함수를 허용한다면 어떤 문제가 생기는지 보자.

sf_expect_failure_in
  theorem loop_false (n : Nat) : False := loop_false n

--  That is, propositions like `False` would become provable
--  (`loop_false 0` would be a proof of `False`), a disaster for logical
--  consistency.
-- 그러면 `False` 같은 명제도 증명할 수 있다. 예를 들어 `loop_false 0`이 `False`의 증명이 되어
-- 논리의 일관성이 무너진다.
--
--  Thus, because it doesn't terminate on all inputs, the full `Com.eval`
--  cannot be written in Lean — at least not without additional tricks and
--  workarounds.
-- 이처럼 일부 입력에서 종료하지 않으므로 완전한 `Com.eval`을 그대로 Lean에 정의할 수는 없다.
-- 별도의 기법이나 우회 방법이 필요하다.

--  ### Evaluation as a Relation
-- ### 관계로 정의한 평가

--  Here's a better way: define `Com.eval` as a *relation* rather than a
--  *function* — i.e., make its result a `Prop` rather than a `State`,
--  similar to what we did for `Aexp.EvalR` in the Slang chapter.
-- 더 나은 방법은 `Com.eval`을 *함수* 대신 *관계*로 정의하는 것이다. Slang 장의 `Aexp.EvalR`에서처럼
-- 결과를 `State` 대신 `Prop`으로 둔다.
--
--  This is an important change. Besides freeing us from awkward
--  workarounds, it gives us more flexibility in the definition. For
--  example, if we add nondeterministic features like `any` to the
--  language, we want the definition of evaluation to be nondeterministic —
--  i.e., not only will it not be total, it will not even be a function!
-- 이렇게 하면 번거로운 우회책을 피할 뿐 아니라 정의도 더 유연해진다. 예를 들어 언어에 `any` 같은
-- 비결정적 기능을 추가하면 평가 역시 비결정적이어야 한다. 그 경우 평가는 전함수가 아닐 뿐더러
-- 하나의 입력에 여러 결과가 가능하므로 함수 자체가 아니다.

--  ### Operational Semantics
-- ### 연산 의미론

--  We'll use the notation `st =[ c ]=> st'` for the `Com.EvalR` relation:
--  `st =[ c ]=> st'` means that executing program `c` in a starting state
--  `st` results in an ending state `st'`. This can be pronounced "`c`
--  takes state `st` to `st'`".
-- `Com.EvalR` 관계에는 `st =[ c ]=> st'`라는 표기를 쓴다. `st =[ c ]=> st'`는 초기 상태 `st`에서
-- 프로그램 `c`를 실행한 결과가 최종 상태 `st'`라는 뜻이다. “`c`가 상태 `st`를 `st'`로 바꾼다”라고
-- 읽을 수 있다.
--
--  Here is an informal definition of evaluation, presented as inference
--  rules for readability:
-- 평가의 뜻을 먼저 추론 규칙으로 적어 보자.
--
--                ───────────────── (skip)
--                st =[ skip ]=> st
--
--                  a.eval st = n
--           ────────────────────────────── (asgn)
--           st =[ x := a ]=> (x →ₜ n ; st)
--
--                 st  =[ c₁ ]=> st'
--                 st' =[ c₂ ]=> st''
--                ──────────────────── (seq)
--                st =[ c₁;c₂ ]=> st''
--
--                 b.eval st = true
--                 st =[ c₁ ]=> st'
--      ─────────────────────────────────────── (ifTrue)
--      st =[ if (b) { c₁ } else { c₂ } ]=> st'
--
--                 b.eval st = false
--                 st =[ c₂ ]=> st'
--      ─────────────────────────────────────── (ifFalse)
--      st =[ if (b) { c₁ } else { c₂ } ]=> st'
--
--                 b.eval st = false
--            ──────────────────────────── (whileFalse)
--            st =[ while (b) { c } ]=> st
--
--                 b.eval st = true
--                  st =[ c ]=> st'
--          st' =[ while (b) { c } ]=> st''
--          ─────────────────────────────── (whileTrue)
--          st  =[ while (b) { c } ]=> st''
--
--  Here is the formal definition. Make sure you understand how it
--  corresponds to the inference rules.
-- 다음은 이를 형식화한 정의다. 각 생성자가 어떤 추론 규칙에 대응하는지 확인하자.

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
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | ifFalse {st st' : State} {b : Bexp} {c₁ c₂ : Com}
      (hb : b.eval st = false) (hc : EvalR c₂ st st') :
      EvalR (imp {if (b) {c₁} else {c₂}}) st st'
  | whileFalse {b : Bexp} {st : State} {c : Com}
      (hb : b.eval st = false) :
      EvalR (imp {while (b) {c}}) st st
  | whileTrue {st st' st'' : State} {b : Bexp} {c : Com}
      (hb : b.eval st = true) (hc : EvalR c st st')
      (hloop : Com.EvalR (imp {while (b) {c}}) st' st'') :
      EvalR (imp {while (b) {c}}) st st''

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands)
-- 다음 세부 사항은 건너뛰어도 좋다. 명령 표기법을 구현하는 부분이다.
class HasEval (Com : Type) (In : outParam <| Type) (Out : outParam <| Type) where
  Eval : Com → In → Out → Prop

namespace HasEval
/-- Evaluation: `st =[ c ]=> st'` with `imp_com` command syntax -/
-- 평가 표기 `st =[ c ]=> st'`에서 명령을 `imp_com` 구문으로 쓴다.
scoped syntax:lead term " =[ " imp_com:min " ]=> " term : term
scoped macro_rules
  | `($st =[ $c:imp_com ]=> $st') => ``(HasEval.Eval (imp { $c }) $st $st')

namespace Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Delab
@[delab app.HasEval.Eval]
def delabTriple : Delab := whenPPOption getPPNotation do
  guard <| (← getExpr).isAppOfArity ``HasEval.Eval 7
  let c ← withNaryArg 4 delab
  let st ← withNaryArg 5 delab
  let st' ← withNaryArg 6 delab
  ``($st =[ $(getImp c) ]=> $st')
end Delab
end HasEval

open scoped HasEval

instance : HasEval Com State State where
  Eval := Com.EvalR

@[simp]
theorem Com.evalR_eq {c : Com} {st st' : State} :
    EvalR c st st' ↔ st =[ c ]=> st' := by rfl
--  END DETAILS
-- 세부 설명 끝

--  The cost of defining evaluation as a relation instead of a function is
--  that we now need to construct a *proof* that some program evaluates to
--  some result state, rather than letting Lean's computation mechanism do
--  it for us.
-- 평가를 관계로 정의하면 Lean의 계산만으로 프로그램의 최종 상태를 구할 수 없다. 주어진 프로그램이
-- 그 상태에 도달한다는 증명을 직접 구성해야 한다.

open scoped KVPair
open Com

example :
    ∅ =[
      X := 2;
      if (X ≤ 1) {
        Y := 3
      } else {
        Z := 4
      }
    ]=> {Z ↦ 4, X ↦ 2} := by
  -- To supply the intermediate state to the `seq` rule, which is
  -- sometimes necessary, we can write `EvalR.seq (st' := ...)`.
  -- We can also write `EvalR.asgn (by rfl)` to immediately close
  -- the subgoal generated by the lookup.
-- `seq` 규칙에 중간 상태를 명시해야 할 때는 `EvalR.seq (st' := ...)`로 쓴다. `EvalR.asgn (by rfl)`로
-- 쓰면 변수 조회에서 생기는 하위 목표를 곧바로 닫을 수 있다.
  apply EvalR.seq (st' := {X ↦ 2})
  · apply EvalR.asgn (by rfl)
  · apply EvalR.ifFalse
    · rfl
    · apply EvalR.asgn (by rfl)

--  Since the total-map update notation (`→ₜ`) is difficult to type, we
--  prefer to use the `{}`-notation with `KVPair`s.
-- 전역 함수 맵의 갱신 기호(`→ₜ`)는 입력하기 번거로우므로 `KVPair`들을 `{}` 안에 쓰는 표기법을
-- 선호한다.
--
--  In the above proof, proving the premise of `EvalR.asgn` with `rfl` is
--  convenient because it computes the value of the right-hand side and can
--  use it to determine `st'`.
-- 위 증명에서 `EvalR.asgn`의 전제를 `rfl`로 보이면 우변의 값이 계산되어 `st'`까지 결정할 수 있다.
--
--  Here are some more examples. Note the use of `~` in the first, since
--  `.num x` is a Lean term that we want to splice into Imp.
-- 예제를 몇 가지 더 보자. 첫 번째 예제에서 `~`를 쓴 이유는 Lean 항 `.num x`를 Imp 구문 안에 넣기
-- 위해서다.

example {x : Nat} : ∅ =[ X := ~(.num x) ]=> {X ↦ x} := by
  apply EvalR.asgn
  -- `⊢ Aexp.eval ∅ x = (X ↦ x).value`, which we can prove with
  -- `simp` or `rfl`
-- `⊢ Aexp.eval ∅ x = (X ↦ x).value`는 `simp`나 `rfl`로 증명할 수 있다.
  simp

--  We can abbreviate this further using `apply EvalR.asgn (by rfl)`, which
--  automatically closes the `=` subproof with `rfl`.
-- `apply EvalR.asgn (by rfl)`를 쓰면 더 짧아진다. `=`에 대한 하위 증명을 `rfl`이 곧바로
-- 마무리한다.

example {x : Nat} : ∅ =[ X := ~(.num x) ]=> {X ↦ x} := by
  apply EvalR.asgn (by rfl)

example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
  apply EvalR.seq
  · -- `⊢ imp {X := 2}.EvalR ∅ ?st'`
    -- assigns the metavariable `?st'` to `{X ↦ 2}` (or equivalent)
-- 메타변수 `?st'`에 `{X ↦ 2}` 또는 이와 동등한 상태를 대입한다.
    apply EvalR.asgn (by rfl)
  · simp only [Aexp.eval_num, evalR_eq]
    apply EvalR.asgn (by rfl)

--  This is a case where `rfl` is more powerful than `simp`, because it can
--  assign the `?st'` metavariable. To demonstrate, here's a version with
--  `simp`:
-- 이 경우에는 `rfl`이 메타변수 `?st'`의 값까지 정할 수 있어 `simp`보다 강력하다. 다음과 같이
-- `simp`를 써 보면 차이가 드러난다.

sf_expect_failure_in
  example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
    apply EvalR.seq
    · apply EvalR.asgn
      simp -- doesn't work because `simp` doesn't assign the metavariable
      -- `simp`가 메타변수의 값을 정하지 못하므로 실패한다.
    · sorry

--  However, it's possible to use `simp` as long as we have assigned `st'`
--  ourselves:
-- `st'`를 직접 지정하면 `simp`도 쓸 수 있다.

example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
  apply EvalR.seq (st' := {X ↦ 2})
  · apply EvalR.asgn
    simp
  · apply EvalR.asgn
    simp

--  ### Exercise (2 stars): ceval_example₂ ⭐⭐
-- ### 연습문제(별 2개): ceval_example₂ ⭐⭐

theorem ceval_example₂ :
    ∅ =[
      X := 0;
      Y := 1;
      Z := 2
    ]=> {Z ↦ 2, Y ↦ 1, X ↦ 0} := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--   ----------------------------------------

--  _Quiz:_

--  Is the following proposition provable?
-- 다음 명제를 증명할 수 있는가?
--
--      ∀ (c : Com) (st st' : State),
--        st =[ skip; c ]=> st' →
--        st =[ c ]=> st'
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  Is the following proposition provable?
-- 다음 명제를 증명할 수 있는가?
--
--      ∀ (c₁ c₂ : Com) (st st' : State),
--        st =[ c₁; c₂ ]=> st' →
--        st =[ c₁ ]=> st →
--        st =[ c₂ ]=> st'
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  Is the following proposition provable?
-- 다음 명제를 증명할 수 있는가?
--
--      ∀ (b : Bexp) (c : Com) (st st' : State),
--        st =[ if (b) { c } else { c } ]=> st' →
--        st =[ c ]=> st'
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  Is the following proposition provable?
-- 다음 명제를 증명할 수 있는가?
--
--      ∀ (b : Bexp),
--        (∀ st, b.eval st = true) →
--        ∀ (c : Com) (st : State),
--        ¬ ∃ st', st =[ while (b) { c } ]=> st'
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  _Quiz:_

--  Is the following proposition provable?
-- 다음 명제를 증명할 수 있는가?
--
--      ∀ (b : Bexp) (c : Com) (st : State),
--        (¬ ∃ st', st =[ while (b) { c } ]=> st') →
--        ∀ st'', b.eval st'' = true
--
--  (A) Yes (B) No (C) Not sure
-- (A) 그렇다 (B) 아니다 (C) 모르겠다

--   ----------------------------------------

--  ### Determinism of Evaluation
-- ### 평가의 결정성

--  Changing from a computational to a relational definition of evaluation
--  is a good move because it frees us from the artificial requirement that
--  evaluation be a total function. But it raises a question: is the
--  relational definition really a partial *function*? Could the same
--  command, from the same state, evaluate to two different final states?
--  In fact, this cannot happen: `Com.EvalR` *is* a partial function.
-- 평가를 계산 대신 관계로 정의하면 모든 입력에서 평가가 끝나야 한다는 제약이 없어진다. 그렇다면 이
-- 관계는 정말 부분 *함수*일까? 같은 상태에서 같은 명령을 실행해 서로 다른 두 최종 상태에 도달할 수
-- 있을까? 그런 일은 일어나지 않는다. `Com.EvalR`는 부분 함수다.

theorem ceval_deterministic {c : Com} {st st1 st2 : State}
    (e₁ : st =[ c ]=> st1) (e₂ : st =[ c ]=> st2) : st1 = st2 := by
  induction e₁ generalizing st2 with
  | skip =>
      inversion e₂
      rfl
  | asgn =>
      inversion e₂ with
      | asgn h' => subst_vars; rfl
  | seq h₁ h₂ ih₁ ih₂ =>
      inversion e₂ with
      | seq st2' h₁' h₂' =>
          apply ih₁ at h₁'; subst h₁'
          exact ih₂ h₂'
  | ifTrue hb hc ih =>
      inversion e₂ with
      | ifTrue hb' hc' => exact ih hc'
      | ifFalse hb' hc' => simp_all
  | ifFalse hb hc ih =>
      inversion e₂ with
      | ifTrue hb' hc' => simp_all
      | ifFalse hb' hc' => exact ih hc'
  | whileFalse hb =>
      inversion e₂ with
      | whileFalse hb' => rfl
      | whileTrue hb' hc' hl' => simp_all
  | whileTrue hb hc hloop ih₁ ih₂ =>
      inversion e₂ with
      | whileFalse hb' => simp_all
      | whileTrue st2' _ hc' hl' =>
          apply ih₁ at hc'; subst hc'
          exact ih₂ hl'

--  Here is an interesting property that `ceval_deterministic` allows us to
--  prove. (It is the answer to the second quiz question, above.)
-- `ceval_deterministic`을 사용하면 다음과 같은 성질을 증명할 수 있다. 위의 두 번째 퀴즈에 대한
-- 답이기도 하다.

theorem quiz2_answer (c₁ c₂ : Com) (st st' : State)
    (h₁ : st =[ c₁; c₂ ]=> st') (h₂ : st =[ c₁ ]=> st) :
    st =[ c₂ ]=> st' := by
  inversion h₁ with
  | seq smid hc₁ hc₂ =>
    have hmid : smid = st := ceval_deterministic hc₁ h₂
    subst hmid
    exact hc₂

--  ### Exercise (3 stars): pupToN (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): pupToN (선택) ⭐⭐⭐

--  Write an Imp program that sums the numbers from `1` to `X` (inclusive)
--  in the variable `Y`. Your program should update the state as shown in
--  `pup_to_2_ceval`, which you can reverse-engineer to discover the
--  program you should write. The proof of that theorem will be somewhat
--  lengthy.
-- `1`부터 `X`까지 양 끝을 포함한 수의 합을 변수 `Y`에 저장하는 Imp 프로그램을 작성하라.
-- `pup_to_2_ceval`을 거꾸로 읽어 프로그램이 상태를 어떻게 바꿔야 하는지 알아보자. 이 정리의 증명은
-- 다소 길다.

def pupToN : Com := sorry

theorem pup_to_2_ceval :
    {X ↦ 2} =[ pupToN ]=>
      {X ↦ 0, Y ↦ 3, X ↦ 1, Y ↦ 2, Y ↦ 0, X ↦ 2} := by
  sorry

--  ## Reasoning About Imp Programs
-- ## Imp 프로그램의 성질 증명하기

--  We'll get into more systematic and powerful techniques for reasoning
--  about Imp programs in the next chapter, but we can already do a few
--  things (albeit in a somewhat low-level way) just by working with the
--  bare definitions. This section explores some examples.
-- 다음 장에서는 Imp 프로그램의 성질을 더 체계적으로 증명하는 기법을 배운다. 여기서는 기본
-- 정의만으로도 무엇을 증명할 수 있는지 몇 가지 예를 살펴보자. 세부 단계를 직접 다뤄야 하지만
-- 지금까지 배운 것만으로도 가능하다.

theorem plus2_spec {st : State} {n : Nat} {st' : State}
    (hx : st[X] = n) (heval : st =[ plus2 ]=> st') :
    st'[X] = n + 2 := by
  -- Inverting `heval` forces one step of the evaluation relation: since
  -- `plus2` is an assignment, `st'` must be `st` extended at `X`.
-- `heval`에 역전을 적용하면 평가 관계의 한 단계가 드러난다. `plus2`는 대입이므로 `st'`는 `st`에서
-- `X`의 값을 갱신한 상태여야 한다.
  rw [plus2] at heval
  inversion heval with
  | asgn m h =>
    simp [hx] at h ⊢
    lia

--  ### Exercise (3 stars): multXandYinZ_spec (Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): multXandYinZ_spec (선택, 수동 채점) ⭐⭐⭐

--  State and prove a specification of `multXandYinZ`.
-- `multXandYinZ`의 명세를 작성하고 증명하라.

--  FILL IN HERE

--  ### Exercise (3 stars): loop_never_stops (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): loop_never_stops (선택) ⭐⭐⭐

--  Hint: proceed by induction on the assumed derivation showing that
--  `loop` terminates. Most of the cases are immediately contradictory and
--  so can be solved in one step (by `simp`/`contradiction` on the
--  impossible command equation).
-- 힌트: `loop`가 종료한다는 가정의 유도 과정에 귀납법을 적용한다. 대부분의 경우에는 명령의 동등식
-- 자체가 성립할 수 없으므로 `simp`/`contradiction` 한 단계로 끝난다.

theorem loop_never_stops (st st' : State) :
    ¬ (st =[ loop ]=> st') := by
  sorry

--  ### Exercise (3 stars): no_whiles_eqv ⭐⭐⭐
-- ### 연습문제(별 3개): no_whiles_eqv ⭐⭐⭐

--  The following function yields `true` just on programs with no while
--  loops. Using `inductive`, write a property `Com.NoWhilesR` that holds
--  exactly when `c` is while-free, then prove it equivalent to
--  `Com.no_whiles`.
-- 다음 함수는 while 반복문이 없는 프로그램에서만 `true`를 반환한다. `inductive`를 사용해 `c`에
-- while이 없을 때만 성립하는 성질 `Com.NoWhilesR`를 정의하고 이것이 `Com.no_whiles`와 동치임을
-- 증명하라.

def Com.no_whiles (c : Com) : Bool :=
  match c with
  | imp {skip} => true
  | imp {x := a} => true
  | imp {c₁; c₂} => no_whiles c₁ && no_whiles c₂
  | imp {if (b) {ct} else {cf}} => no_whiles ct && no_whiles cf
  | imp {while (b) {c}} => false

inductive Com.NoWhilesR : Com → Prop where
  --  FILL IN HERE

theorem no_whiles_eqv (c : Com) :
    c.no_whiles = true ↔ Com.NoWhilesR c := by
  sorry

--  ### Exercise (4 stars): no_whiles_terminating ⭐⭐⭐⭐
-- ### 연습문제(별 4개): no_whiles_terminating ⭐⭐⭐⭐

--  The following theorem states that Imp programs that don't involve
--  `while` loops always terminate. Prove it.
-- 다음 정리는 `while` 반복문이 없는 Imp 프로그램은 항상 종료한다고 말한다. 이를 증명하라.

theorem no_whiles_terminating {c : Com} (st : State)
    (h : Com.NoWhilesR c) :
    ∃ st', st =[ c ]=> st' := by
  sorry

--  ## Case Study (Optional)
-- ## 사례 연구(선택)

--  Recall the factorial program (broken up into smaller pieces this time,
--  for convenience of proving things about it).
-- 앞에서 본 팩토리얼 프로그램을 다시 보자. 이번에는 증명하기 편하도록 작은 부분으로 나누었다.

def factBody : Com := imp {
  Y := Y * Z;
  Z := Z - 1
}

def factLoop : Com := imp {
  while (Z ≠ 0) {
    factBody
  }
}

def factCom : Com := imp {
  Z := X;
  Y := 1;
  factLoop
}

--  Here is an alternative "mathematical" definition of the factorial
--  function:
-- 팩토리얼 함수는 수학적으로 다음과 같이 정의할 수도 있다.

def realFact (n : Nat) : Nat :=
  match n with
  | 0 => 1
  | n' + 1 => (n' + 1) * realFact n'

--  We would like to show that they agree — if we start `factCom` in a
--  state where variable `X` contains some number `n`, then it will
--  terminate in a state where variable `Y` contains the factorial of `n`.
-- 두 정의의 결과가 같음을 보이자. 변수 `X`의 값이 `n`인 상태에서 `factCom`을 시작하면 프로그램이
-- 종료하고, 그때 변수 `Y`에는 `n`의 팩토리얼이 들어 있어야 한다.
--
--  To show this, we rely on the critical idea of a *loop invariant*.
-- 이를 증명하는 데 핵심이 되는 개념은 반복문 불변식이다.

def FactInvariant (n : Nat) (st : State) : Prop :=
  st[Y] * realFact st[Z] = realFact n

--  We show that the body of the factorial loop preserves the invariant:
-- 먼저 팩토리얼 반복문의 본문이 불변식을 보존한다는 것을 보인다.

theorem factBody_preserves_invariant {st st' : State} {n : Nat}
    (hinv : FactInvariant n st) (hz : st[Z] ≠ 0)
    (heval : st =[ factBody ]=> st') :
    FactInvariant n st' := by
  rw [FactInvariant] at hinv ⊢
  rw [factBody] at heval
  inversion heval with
  | seq _ h₁ h₂ =>
    inversion h₁ with
    | asgn hy =>
      inversion h₂ with
      | asgn hz' =>
        subst hy hz'
        have hyz : Y ≠ Z := by decide
        have hzy : Z ≠ Y := by decide
        simp [hyz, hzy]
        -- Show that `st[Z] = z + 1` for some `z`
-- 어떤 `z`에 대해 `st[Z] = z + 1`임을 보인다.
        cases hzz : st[Z] with
        | zero => contradiction
        | succ z =>
          rw [hzz, realFact] at hinv
          rw [Nat.add_sub_cancel, Nat.mul_assoc]
          exact hinv

--  From this, we can show that the whole loop also preserves the
--  invariant:
-- 이 결과로 반복문 전체가 불변식을 보존한다는 것도 증명할 수 있다.

theorem factLoop_preserves_invariant {st st' : State} {n : Nat}
    (hinv : FactInvariant n st) (heval : st =[ factLoop ]=> st') :
    FactInvariant n st' := by
  generalize heq : factLoop = c at heval
  induction heval with
  | whileFalse hb =>
    -- trivial when the loop doesn't run...
-- 반복문을 한 번도 실행하지 않으면 자명하다.
    exact hinv
  | @whileTrue st st' st'' b c hb hc hloop ih₁ ih₂ =>
    -- if the loop does run, we know that `factBody` preserves
    -- `FactInvariant` -- we just need to assemble the pieces
-- 반복문을 실행하면 `factBody`가 `FactInvariant`를 보존한다는 사실을 이용해 증명 단계를 연결하면
-- 된다.
    rw [factLoop] at heq
    injection heq with hb' hc'
    subst hb' hc'
    have hz : st[Z] ≠ 0 := by
      intro hz
      simp [hz] at hb
    apply ih₂ (factBody_preserves_invariant hinv hz hc)
    rfl
  | skip | asgn | seq | ifTrue | ifFalse => simp [factLoop] at heq

--  Next, we show that, for any loop, if the loop terminates, then the
--  condition guarding the loop must be false at the end:
-- 이제 임의의 반복문에서 실행이 종료했다면 마지막 상태에서 반복 조건이 거짓임을 보인다.

theorem guard_false_after_loop {b : Bexp} {c : Com} {st st' : State}
    (heval : st =[ while (b) {c} ]=> st') :
    b.eval st' = false := by
  generalize heq : (imp { while (b) {c} }) = cmd at heval
  induction heval with
  | whileFalse hb =>
    injection heq with hb' _
    subst hb'
    exact hb
  | whileTrue _ _ _ _ ih₂ => exact ih₂ heq
  | skip | asgn | seq | ifTrue | ifFalse => simp at heq

--  Finally, we can patch it all together...
-- 이제 앞선 결과를 조합할 수 있다.

theorem factCom_correct {st st' : State} {n : Nat}
    (hx : st[X] = n) (heval : st =[ factCom ]=> st') :
    st'[Y] = realFact n := by
  rw [factCom] at heval
  inversion heval with
  | seq _ h₁ h₂ =>
    inversion h₁ with
    | asgn hz =>
      inversion h₂ with
      | seq _ h₃ h₄ =>
        inversion h₃ with
        | asgn hy =>
          subst hz hy
          -- The invariant is true before the loop runs...
-- 반복문을 실행하기 전에는 불변식이 참이다.
          have hinv : FactInvariant n (Y →ₜ 1 ; Z →ₜ st[X] ; st) := by
            have hyz : Y ≠ Z := by decide
            simp [FactInvariant, hyz, hx]
          -- ...so when the loop is done running, the invariant
          -- is maintained
-- 따라서 반복문이 끝난 뒤에도 불변식이 성립한다.
          have hinv' := factLoop_preserves_invariant hinv h₄
          -- Finally, if the loop terminated, then `Z` is `0`; so
          -- `Y` must be factorial of `X`
-- 반복문이 종료했다면 `Z`는 `0`이다. 그러므로 `Y`는 `X`의 팩토리얼이다.
          rw [factLoop] at h₄
          have hz := guard_false_after_loop h₄
          simp at hz
          rw [FactInvariant, hz, realFact, Nat.mul_one] at hinv'
          exact hinv'

--  One might wonder whether all this work with poking at states and
--  unfolding definitions could be ameliorated with some more powerful
--  lemmas and/or more uniform reasoning principles... Indeed, this is
--  exactly the point of the Hoare chapters!
-- 상태를 하나씩 확인하고 정의를 풀어 쓰는 작업을 더 강력한 보조 정리나 일관된 추론 원리로 줄일 수
-- 있을까? 바로 그 문제를 호어 논리 장에서 다룬다.

--  ### Exercise (4 stars): subtract_slowly_spec (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): subtract_slowly_spec (선택) ⭐⭐⭐⭐

--  Prove a specification for `subtract_slowly`, using the above
--  specification of `factCom` and the invariant below as guides.
-- 위의 `factCom` 명세와 아래 불변식을 참고해 `subtract_slowly`의 명세를 증명하라.

def SsInvariant (n z : Nat) (st : State) : Prop :=
  st[Z] - st[X] = z - n

--  FILL IN HERE

--  ## Additional Exercises
-- ## 추가 연습문제

--  ### Exercise (3 stars): stack_compiler ⭐⭐⭐
-- ### 연습문제(별 3개): stack_compiler ⭐⭐⭐

--  Old HP calculators, programming languages like Forth and Postscript,
--  and abstract machines like the Java Virtual Machine all evaluate
--  arithmetic expressions using a *stack*. For instance, the expression
-- 옛 HP 계산기, Forth와 Postscript 같은 프로그래밍 언어, Java 가상 머신 같은 추상 기계는 스택으로
-- 산술식을 평가한다. 예를 들어 다음 식을 보자.
--
--      (2*3)+(3*(4-2))
--
--  would be written as
-- 이 식을 스택 명령으로 쓰면 다음과 같다.
--
--            2 3 * 3 4 2 - * +
--
--  and evaluated like this (where we show the program being evaluated on
--  the right and the contents of the stack on the left):
-- 평가 과정은 다음과 같다. 왼쪽에는 스택의 내용이, 오른쪽에는 실행할 프로그램이 있다.

--  [ ]           |    2 3 * 3 4 2 - * +
--        [2]           |    3 * 3 4 2 - * +
--        [3, 2]        |    * 3 4 2 - * +
--        [6]           |    3 4 2 - * +
--        [3, 6]        |    4 2 - * +
--        [4, 3, 6]     |    2 - * +
--        [2, 4, 3, 6]  |    - * +
--        [2, 3, 6]     |    * +
--        [6, 6]        |    +
--        [12]          |

--  The goal of this exercise is to write a small compiler that translates
--  `Aexp`s into stack machine instructions.
-- 이 연습문제의 목표는 `Aexp`를 스택 기계 명령으로 변환하는 작은 컴파일러를 만드는 것이다.
--
--  The instruction set for our stack language will consist of the
--  following instructions:
-- 스택 언어의 명령어 집합은 다음과 같다.
--  - `sPush n`: Push the number `n` on the stack.
-- - `sPush n`은 수 `n`을 스택에 넣는다.
--  - `sLoad x`: Load the identifier `x` from the store and push it on the
--    stack.
-- - `sLoad x`는 저장소에서 식별자 `x`의 값을 읽어 스택에 넣는다.
--  - `sPlus`: Pop the two top numbers from the stack, add them, and push
--    the result onto the stack.
-- - `sPlus`는 스택 맨 위의 두 수를 꺼내 더한 뒤 결과를 다시 넣는다.
--  - `sMinus`: Similar, but subtract the first number from the second.
-- - `sMinus`도 마찬가지로 두 수를 꺼내되, 두 번째로 꺼낸 수에서 첫 번째 수를 뺀다.
--  - `sMult`: Similar, but multiply.
-- - `sMult`는 같은 방식으로 두 수를 곱한다.

namespace StackCompiler

inductive Sinstr : Type where
  | sPush (n : Nat)
  | sLoad (x : String)
  | sPlus
  | sMinus
  | sMult

open Sinstr

--  Write a function to evaluate programs in the stack language. It should
--  take as input a state, a stack represented as a list of numbers (top
--  stack item is the head of the list), and a program represented as a
--  list of instructions, and it should return the stack after executing
--  the program. Test your function on the examples below.
-- 스택 언어 프로그램을 평가하는 함수를 작성하라. 입력은 상태, 수의 리스트로 나타낸 스택, 명령의
-- 리스트로 나타낸 프로그램이다. 리스트의 첫 원소가 스택의 맨 위에 있다. 프로그램을 실행한 뒤의
-- 스택을 반환하고 아래 예제로 함수를 확인하라.
--
--  Note that it is unspecified what to do when encountering an `sPlus`,
--  `sMinus`, or `sMult` instruction if the stack contains fewer than two
--  elements. In a sense, it is immaterial what we do, since a correct
--  compiler will never emit such a malformed program. But for the sake of
--  later exercises, it would be best to skip the offending instruction and
--  continue with the next one.
-- 스택에 원소가 두 개 미만일 때 `sPlus`, `sMinus`, `sMult`를 어떻게 처리할지는 정해져 있지 않다.
-- 올바른 컴파일러라면 그런 프로그램을 만들지 않으므로 어느 쪽도 상관없다. 다만 뒤의 연습문제에서는
-- 해당 명령을 건너뛰고 다음 명령을 실행하는 편이 좋다.

def sExecute (st : State) (stack : List Nat) (prog : List Sinstr) :
    List Nat :=
  sorry

--  FILL IN HERE

theorem sExecute1 :
    sExecute ∅ [] [sPush 5, sPush 3, sPush 1, sMinus] = [2, 5] := by
  sorry

theorem sExecute2 :
    sExecute {X ↦ 3} [3, 4] [sPush 4, sLoad X, sMult, sPlus] =
      [15, 4] := by
  sorry

--  Next, write a function that compiles an `Aexp` into a stack machine
--  program. The effect of running the program should be the same as
--  pushing the value of the expression on the stack.
-- 이제 `Aexp`를 스택 기계 프로그램으로 컴파일하는 함수를 작성하라. 프로그램을 실행한 결과는 식의
-- 값을 스택에 넣은 것과 같아야 한다.

def sCompile (a : Aexp) : List Sinstr :=
  sorry

--  FILL IN HERE

--  After you've defined `sCompile`, prove the following to test that it
--  works.
-- `sCompile`을 정의한 뒤 다음 명제를 증명해 제대로 작동하는지 확인하라.

theorem sCompile1 :
    sCompile (aexp { X - (2 * Y) }) =
      [sLoad X, sPush 2, sLoad Y, sMult, sMinus] := by
  sorry

--  ### Exercise (3 stars): execute_app ⭐⭐⭐
-- ### 연습문제(별 3개): execute_app ⭐⭐⭐

--  Execution can be decomposed in the following sense: executing stack
--  program `p₁ ++ p₂` is the same as executing `p₁`, taking the resulting
--  stack, and executing `p₂` from that stack. Prove that fact.
-- 스택 프로그램 `p₁ ++ p₂`의 실행은 두 단계로 나눌 수 있다. 먼저 `p₁`을 실행하고 그 결과 스택에서
-- `p₂`를 실행해도 결과가 같음을 증명하라.

theorem execute_app (st : State) (p₁ p₂ : List Sinstr)
    (stack : List Nat) :
    sExecute st stack (p₁ ++ p₂) =
      sExecute st (sExecute st stack p₁) p₂ := by
  sorry

--  ### Exercise (3 stars): compiler_correct ⭐⭐⭐
-- ### 연습문제(별 3개): compiler_correct ⭐⭐⭐

--  Now we'll prove the correctness of the compiler implemented in the
--  previous exercise. Begin by proving the following lemma. If it becomes
--  difficult, consider whether your implementation of `sExecute` or
--  `sCompile` could be simplified.
-- 앞서 구현한 컴파일러의 정당성을 증명하자. 아래 보조 정리부터 증명하라. 어렵다면 `sExecute`나
-- `sCompile`의 구현을 단순화할 수 있는지 살펴보라.

theorem sCompile_correct_aux (st : State) (a : Aexp) (stack : List Nat) :
    sExecute st stack (sCompile a) = Aexp.eval st a :: stack := by
  sorry

--  The main theorem should be a very easy corollary of that lemma.
-- 이 보조 정리를 증명하면 본 정리는 쉽게 따라온다.

theorem sCompile_correct (st : State) (a : Aexp) :
    sExecute st [] (sCompile a) = [Aexp.eval st a] := by
  sorry

end StackCompiler

--  ### Exercise (3 stars): short_circuit (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): short_circuit (선택) ⭐⭐⭐

--  Most modern programming languages use a "short-circuit" evaluation rule
--  for boolean `and`: to evaluate `Bexp.and b₁ b₂`, first evaluate `b₁`.
--  If it evaluates to `false`, then the entire `and` expression evaluates
--  to `false` immediately, without evaluating `b₂`. Otherwise, `b₂` is
--  evaluated to determine the result of the `and` expression.
-- 현대 프로그래밍 언어 대부분은 불 연산 `and`를 단락 평가한다. `Bexp.and b₁ b₂`에서는 먼저 `b₁`을
-- 평가한다. 결과가 `false`이면 `b₂`를 평가하지 않고 전체 `and` 식의 값으로 즉시 `false`를
-- 반환한다. 그 외에는 `b₂`를 평가해 `and`의 결과를 정한다.
--
--  Write an alternate version of `Bexp.eval` that performs short-circuit
--  evaluation of `Bexp.and` in this manner, and prove that it is
--  equivalent to `Bexp.eval`. (N.B. This is only true because expression
--  evaluation in Imp is rather simple. In a bigger language where
--  evaluating an expression might diverge, the short-circuiting `and`
--  would *not* be equivalent to the original, since it would make more
--  programs terminate.)
-- `Bexp.and`를 이 방식으로 단락 평가하도록 `Bexp.eval`의 다른 버전을 작성하고 원래의 `Bexp.eval`과
-- 동등함을 증명하라. Imp의 식 평가가 단순하기 때문에 가능한 일이다. 식 평가가 끝나지 않을 수 있는
-- 언어에서는 단락 평가하는 `and`를 쓰면 종료하는 프로그램이 늘어나므로 원래 정의와 동등하지 않다.

def Bexp.evalSC (st : State) (b : Bexp) : Bool := sorry

--  FILL IN HERE

theorem Bexp.eval_eq_evalSC (st : State) (b : Bexp) :
    b.eval st = b.evalSC st := by
  sorry

--  ### Exercise (3 stars): break_imp (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): break_imp (선택) ⭐⭐⭐

--  Imperative languages like C and Java often include a `break` or similar
--  statement for interrupting the execution of loops. In this exercise we
--  consider how to add `break` to Imp. First, we need to enrich the
--  language of commands with an additional case. Because `break` is a
--  reserved keyword in Lean, we will abbreviate it as `brk`.
-- C와 Java 같은 명령형 언어에는 반복문 실행을 중단하는 `break`나 이에 해당하는 문장이 있다.
-- 이번에는 Imp에 `break`를 추가하자. 먼저 명령의 구문에 경우 하나를 더해야 한다. Lean에서 `break`는
-- 예약어이므로 `brk`로 줄여 쓴다.

namespace Imp.Break

inductive Com where
  | skip
  | brk                          -- <--- NEW
  | asgn (x : Ident) (a : Aexp)
  | seq (c₁ c₂ : Com)
  | cond (b : Bexp) (c₁ c₂ : Com)
  | whileDo (b : Bexp) (c : Com)

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding: commands, macro rules)
-- 다음 세부 사항은 건너뛰어도 된다(표기법 구현: 명령과 매크로 규칙).
namespace Com

open Lean

scoped macro_rules
  | `(imp { $s }) => do
    let stx ← match s with
      | `(imp_com| skip) => ``(Com.skip)
      | `(imp_com| brk) => ``(Com.brk)
      | `(imp_com| $x:ident) => do Imp.Elab.elabMetavarOnlyIdent "command" (← ``(Com)) x
      | `(imp_com| $c₁ ; $c₂) =>
        ``(Com.seq (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| $x:ident := $a) =>
          match Imp.Elab.classifyIdent? x with
          | some (.object, name) =>
              let nameLit : Term := ⟨Syntax.mkStrLit name⟩
              ``(Com.asgn $nameLit (aexp {$a}))
          | some (.metavar, _) => ``(Com.asgn $x (aexp {$a}))
          | none => Macro.throwErrorAt x "invalid bare identifier"
      | `(imp_com| if ($b) {$c₁} else {$c₂}) =>
        ``(Com.cond (bexp {$b}) (imp {$c₁}) (imp {$c₂}))
      | `(imp_com| while ($b) {$c}) =>
        ``(Com.whileDo (bexp {$b}) (imp {$c}))
      | `(imp_com| ~$c) => `(($c : Com))
      | _ => Macro.throwUnsupported
    return Imp.Elab.withSourceInfoOf s stx

end Com

open scoped Com

namespace Delab
open Lean PrettyPrinter Imp.Delab

@[app_unexpander Com.brk]
private def unexpandComBrk : Unexpander
  | _ => `(imp { $(mkIdent `brk):ident })

attribute [app_unexpander Com.skip] unexpandComSkip
attribute [app_unexpander Com.asgn] unexpandComAsgn
attribute [app_unexpander Com.seq] unexpandComSeq
attribute [app_unexpander Com.cond] unexpandComCond
attribute [app_unexpander Com.whileDo] unexpandComWhileDo

end Delab

/-- info: imp {brk} : Com -/
#guard_msgs in
#check imp {brk}
--  END DETAILS
-- 세부 설명 끝

--  Next, we need to define the behavior of `brk`. Informally, whenever
--  `brk` is executed in a sequence of commands, it stops the execution of
--  that sequence and signals that the innermost enclosing loop should
--  terminate. (If there aren't any enclosing loops, then the whole program
--  simply terminates.) The final state should be the same as the one in
--  which the `brk` statement was executed.
-- 다음은 `brk`의 동작을 정할 차례다. 순서대로 실행하는 명령들 가운데 `brk`를 만나면 나머지 명령의
-- 실행을 멈추고 가장 가까운 바깥 반복문에 종료 신호를 보낸다. 바깥에 반복문이 없으면 프로그램
-- 전체가 종료한다. 최종 상태는 `brk`를 실행하던 시점 그대로다.
--
--  One important point is what to do when there are multiple loops
--  enclosing a given `brk`. In those cases, `brk` should only terminate
--  the *innermost* loop. Thus, after executing the following...
-- `brk`가 여러 반복문 안에 중첩된 경우를 주의하자. 이때 `brk`는 가장 안쪽 반복문 하나만 종료해야
-- 한다. 따라서 다음 프로그램을 실행하고 나면
--
--          X := 0;
--          Y := 1;
--          while (0 ≠ Y) {
--            while (true) {
--              brk
--            };
--            X := 1;
--            Y := Y - 1
--          }
--
--  ... the value of `X` should be `1`, and not `0`.
-- `X`의 값은 `0`이 아니라 `1`이어야 한다.
--
--  One way of expressing this behavior is to add another parameter to the
--  evaluation relation that specifies whether evaluation of a command
--  executes a `brk` statement:
-- 이 동작을 표현하는 한 방법은 평가 관계에 매개변수 하나를 추가해 명령이 `brk`를 실행했는지
-- 기록하는 것이다.

inductive Result : Type where
  | sContinue
  | sBreak

open Result

--  We will use the syntax `st =[ c ]=> st' // s` to mean that, if `c` is
--  started in state `st`, then it terminates in state `st'` and either
--  signals that the innermost surrounding loop (or the whole program)
--  should exit immediately (`s = sBreak`) or that execution should
--  continue normally (`s = sContinue`).
-- `st =[ c ]=> st' // s`는 상태 `st`에서 명령 `c`를 시작하면 상태 `st'`에서 종료하며 신호 `s`를
-- 보낸다는 뜻이다. `s = sBreak`이면 가장 안쪽의 바깥 반복문(또는 프로그램 전체)을 즉시 종료하고,
-- `s = sContinue`이면 정상적으로 계속 실행한다.
--
--  The definition of the `st =[ c ]=> st' // s` relation is very similar
--  to the one we gave above for the regular evaluation relation
--  (`st =[ c ]=> st'`) — we just need to handle the termination signals
--  appropriately:
-- `st =[ c ]=> st' // s`의 정의는 기존 평가 관계(`st =[ c ]=> st'`)와 거의 같다. 각 명령에서 종료
-- 신호를 어떻게 처리할지만 정하면 된다.
--  - If the command is `skip`, then the state doesn't change and execution
--    of any enclosing loop can continue normally.
-- - `skip`은 상태를 그대로 두고 바깥 반복문이 계속 실행되도록 한다.
--  - If the command is `brk`, the state stays unchanged but we signal a
--    `sBreak`.
-- - `brk`는 상태를 그대로 두고 `sBreak` 신호를 보낸다.
--  - If the command is an assignment, then we update the binding for that
--    variable in the state accordingly and signal that execution can
--    continue normally.
-- - 대입 명령은 상태에서 해당 변수의 값을 갱신하고 정상적으로 계속하라는 신호를 보낸다.
--  - If the command is of the form `if (b) {c₁} else {c₂}`, then the state
--    is updated as in the original semantics of Imp, except that we also
--    propagate the signal from the execution of whichever branch was
--    taken.
-- - `if (b) {c₁} else {c₂}`는 기존 Imp 의미론과 같은 방식으로 상태를 갱신하고 실제로 실행한 분기의
-- 신호를 전달한다.
--  - If the command is a sequence `c₁ ; c₂`, we first execute `c₁`. If
--    this yields a `sBreak`, we skip the execution of `c₂` and propagate
--    the `sBreak` signal to the surrounding context; the resulting state
--    is the same as the one obtained by executing `c₁` alone. Otherwise,
--    we execute `c₂` on the state obtained after executing `c₁`, and
--    propagate the signal generated there.
-- - 순차 명령 `c₁ ; c₂`는 먼저 `c₁`을 실행한다. `sBreak`가 나오면 `c₂`를 건너뛰고 `sBreak`를
-- 바깥으로 전달한다. 결과 상태는 `c₁`만 실행한 상태다. 그 외에는 `c₁`의 결과 상태에서 `c₂`를
-- 실행하고 거기서 나온 신호를 전달한다.
--  - Finally, for a loop of the form `while (b) {c}`, the semantics is
--    almost the same as before. The only difference is that, when `b`
--    evaluates to `true`, we execute `c` and check the signal that it
--    raises. If that signal is `sContinue`, then the execution proceeds as
--    in the original semantics. Otherwise, we stop the execution of the
--    loop, and the resulting state is the same as the one resulting from
--    the execution of the current iteration. In either case, since `brk`
--    only terminates the innermost loop, `while` signals `sContinue`.
-- - `while (b) {c}`도 이전처럼 동작한다. 다만 `b`가 `true`이면 `c`를 실행한 뒤 신호를 확인한다.
-- `sContinue`이면 이전처럼 반복하고, 그렇지 않으면 이번 반복의 결과 상태에서 반복문을 종료한다.
-- `brk`는 가장 안쪽 반복문만 종료하므로 어느 경우든 `while`이 바깥에 전달하는 신호는 `sContinue`다.
--
--  Based on the above description, complete the definition of the
--  `Com.EvalR` relation:
-- 위 설명에 맞게 `Com.EvalR` 관계의 정의를 완성하라.

inductive Com.EvalR : Com → State → State → Result → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st sContinue
  --  FILL IN HERE

scoped notation:40 st0:41 " =[ " c " ]=> " st1:41 " // " s:41 =>
    Com.EvalR c st0 st1 s

--  Now prove the following properties of your definition:
-- 이제 정의한 관계에 대해 다음 성질들을 증명하라.

theorem break_ignore {c : Com} (st st' : State) {s : Result}
  (h : st =[ imp { brk ; c } ]=> st' // s) :
  st = st' := by
  sorry

theorem while_continue {b : Bexp} {c : Com} {st st' : State} {s : Result}
  (h : st =[ imp { while (b) {c} } ]=> st' // s) :
  s = sContinue := by
  sorry

theorem while_stops_on_break {b : Bexp} {c : Com} {st st' : State}
    (h₁ : b.eval st = true)
    (h₂ : st =[ imp { c } ]=> st' // sBreak) :
    st =[ imp { while (b) {c} } ]=> st' // sContinue := by
  sorry

theorem seq_continue {c₁ c₂ : Com} {st st' st'' : State}
  (h₁ : st =[ imp { c₁ } ]=> st' // sContinue)
  (h₂ : st' =[ imp { c₂ } ]=> st'' // sContinue) :
  st =[ imp { c₁ ; c₂ } ]=> st'' // sContinue := by
  sorry

theorem seq_stops_on_break {c₁ c₂ : Com} {st st' : State}
  (h : st =[ imp { c₁ } ]=> st' // sBreak) :
  st =[ imp { c₁ ; c₂ } ]=> st' // sBreak := by
  sorry

--  ### Exercise (3 stars): while_break_true (Optional) ⭐⭐⭐
-- ### 연습문제(별 3개): while_break_true (선택) ⭐⭐⭐

--  Prove that if the condition of a while loop is true after it
--  terminates, then the inner command must have breaked.
-- while 반복문이 종료했는데도 조건이 참이라면 본문에서 break를 실행했어야 함을 증명하라.

theorem while_break_true {b : Bexp} {c : Com} {st st' : State}
  (h₁ : st =[ imp { while (b) {c} } ]=> st' // sContinue)
  (h₂ : b.eval st' = true) :
  ∃ st'', st'' =[ imp { c } ]=> st' // sBreak := by
  sorry

--  ### Exercise (4 stars): ceval_deterministic (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): ceval_deterministic (선택) ⭐⭐⭐⭐

--  Prove that your defined relation is deterministic.
-- 정의한 관계가 결정적임을 증명하라.

theorem ceval_deterministic {c : Com} {st st₁ st₂ : State}
  {s₁ s₂ : Result}
  (h₁ : st =[ imp { c } ]=> st₁ // s₁)
  (h₂ : st =[ imp { c } ]=> st₂ // s₂) :
  st₁ = st₂ ∧ s₁ = s₂ := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end Imp.Break

--  ### Exercise (4 stars): add_for_loop (Optional) ⭐⭐⭐⭐
-- ### 연습문제(별 4개): add_for_loop (선택) ⭐⭐⭐⭐

--  Add C-style `for` loops to the language of commands, update the
--  `Com.EvalR` definition to define the semantics of `for` loops, and add
--  cases for `for` loops as needed so that all the proofs in this file are
--  accepted by Lean.
-- 명령 언어에 C 방식의 `for` 반복문을 추가하고 `Com.EvalR`에서 `for`의 의미를 정의하라. 이 파일의
-- 모든 증명을 Lean이 받아들이도록 필요한 곳에 `for`의 경우를 추가하라.
--
--  A `for` loop should be parameterized by (a) a statement executed
--  initially, (b) a test that is run on each iteration of the loop to
--  determine whether the loop should continue, (c) a statement executed at
--  the end of each loop iteration, and (d) a statement that makes up the
--  body of the loop. (You don't need to worry about making up a concrete
--  Notation for `for` loops, but feel free to play with this too if you
--  like.)
-- `for` 반복문은 네 요소를 인자로 받는다. (a) 시작할 때 실행하는 문장, (b) 반복을 계속할지 매번
-- 결정하는 조건, (c) 매 반복의 끝에서 실행하는 문장, (d) 반복문 본문이다. `for`의 구체적인
-- 표기법은 정하지 않아도 된다. 원한다면 직접 만들어 보아도 좋다.

-- Source revision: 480044d, committed 2026-11-22 23:11 UTC
-- 원본 리비전: 480044d, 커밋 시각 2026-11-22 23:11 UTC
