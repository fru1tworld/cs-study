import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses
import Lean.PrettyPrinter.Delaborator
import Lean.PrettyPrinter.Parenthesizer

import SoftwareFoundation.«02_PLF».Support.SFLCompat

/-!
# Imp: 간단한 명령형 프로그램

이 장에서는 Lean을 도구로 삼아 다른 대상을 본격적으로 연구해 본다. 예제로 사용할 Imp는 C나
Java처럼 널리 쓰이는 언어에서 핵심 기능 몇 가지만 추린 간단한 명령형 프로그래밍 언어다.

다음은 익숙한 수학 함수를 Imp로 작성한 예다.

```
Z := X;
Y := 1;
while (Z ≠ 0) {
  Y := Y * Z;
  Z := Z - 1
}
```

여기서는 Imp의 구문과 의미를 정의한다. 이후 장에서는 두 프로그램이 동등하다는 것이 무슨 뜻인지
살펴보고, 명령형 프로그램의 동작을 추론하는 데 널리 쓰이는 호어 논리를 소개한다.

Imp는 세 단계로 구성한다. 먼저 Slang 장(`Support/TS/Slang.lean`)에서 산술식과 불 식만 있는 핵심
언어를 만들므로 그 장부터 읽자. Slang에서는 산술식(`Aexp`)과 불 식(`Bexp`)의 추상 구문을 정의하고,
식의 평가를 재귀 함수와 귀납적 관계로 각각 표현한 뒤 두 정의가 동등함을 증명한다. 간단한 프로그램
변환 `optimize0plus`와 그 정당성 증명도 다룬다. 이때까지 식에는 변수가 없다.

이 장에서는 그 식에 변수를 추가한다. 이어서 대입, 조건 분기, 순차 실행, 반복을 표현하는 명령을
정의한다.

## 변수를 포함하는 식

다시 Imp의 정의로 돌아가 산술식과 불 식에 변수를 추가하자. 간단히 하기 위해 모든 변수는 전역
변수이며 수만 저장한다고 가정한다.

### 상태

변수의 현재 값을 조회하려면 `Typeclasses` 장(`Support/LF/Typeclasses.lean`)에서 다룬 전역 함수 맵(total
map)이 필요하다. 프로그램 실행 중 특정 시점에 각 변수가 어떤 값을 갖는지를 기계 상태 또는 줄여서
상태라고 한다.

한 프로그램에서 쓸 수 있는 변수 이름은 유한하지만, 편의상 상태에는 모든 변수의 값이 정해져
있다고 가정한다. 각 변수에는 자연수가 들어가므로 상태를 문자열(변수 이름)에서 `Nat`로 가는 전역
함수 맵으로 나타내고, 저장소의 기본값은 `0`으로 정한다.

변수 식별자의 타입에 `Ident`라는 이름을 붙인다. 지금은 `String`과 같은 타입이지만 이름을 통해
용도를 드러낼 수 있다.
-/

open scoped MyGetElem

abbrev Ident := String
abbrev State := TotalMap Ident Nat

/-!
### 구문

앞서 정의한 산술식에 생성자 하나를 추가하면 변수를 사용할 수 있다. 여기서 정의하는 새 `Aexp`는
Slang 장의 변수 없는 식을 대체한다.
-/

inductive Aexp where
  | num (n : Nat)
  | id (x : Ident)                -- NEW
  | plus (a₁ a₂ : Aexp)
  | minus (a₁ a₂ : Aexp)
  | mult (a₁ a₂ : Aexp)

/-!
`Bexp`의 정의는 이제 새 `Aexp`를 참조한다는 점만 달라진다.
-/

inductive Bexp where
  | bool (b : Bool)
  | eq (a₁ a₂ : Aexp)
  | neq (a₁ a₂ : Aexp)
  | le (a₁ a₂ : Aexp)
  | gt (a₁ a₂ : Aexp)
  | not (b : Bexp)
  | and (b₁ b₂ : Bexp)

/-!
몇몇 변수 이름에 약칭을 붙여 두면 예제를 읽기가 쉽다.
-/

abbrev W : Ident := "W"
abbrev X : Ident := "X"
abbrev Y : Ident := "Y"
abbrev Z : Ident := "Z"

/-!
### 표기법

Imp 프로그램을 읽고 쓰기 쉽도록 몇 가지 표기법을 도입한다.

대문자로 시작하는 식별자는 Imp의 변수 이름 자체로 해석한다. 따라서 `X`, `Y`, `Z`는 Imp 변수다.
소문자로 시작하는 `a`나 `c` 등은 Lean 변수로 해석한다. 단, `true`/`false`는 `Bexp` 리터럴이다.
나중에 Imp 프로그램에 관한 정리를 쓸 때 Imp 구문 안에서 Lean 변수를 쓸 수 있으면 편리하다. 변수
이외의 Lean 항 `e`를 넣으려면 `~e`라고 쓴다. 그러면 `e`가 들어간다. 이 책에서는 드물게
등장하므로 실제로 쓰는 곳에서 짚겠다.

#### 건너뛰어도 되는 세부 사항: 산술식의 표기

아래 코드 블록들은 다음과 같이 연결된다.

- `declare_syntax_cat`은 Lean 문법에 `imp_aexp`라는 비단말 기호를 추가한다. 아래에서 다른 비단말
  기호도 추가한다.
- `syntax` 지시문 하나가 문법 생성 규칙 하나를 정의한다. 처음 일곱 규칙은 `imp_aexp`를 구성한다.
  처음 두 규칙은 숫자 리터럴과 식별자를 각각 `imp_aexp`로 만든다. 다음 세 규칙은 연산자의
  우선순위와 결합 방향을 지정하면서 더 큰 식을 만든다. 마지막 두 규칙은 괄호로 식을 묶거나 `~`로
  Lean 구문을 끼워 넣는다. 여덟째 규칙인 `aexp { … }`는 Lean의 `term` 범주에 속하므로 일반 Lean
  코드 안에서도 Imp 식을 쓸 수 있다.
- 마지막으로 `macro_rules`는 비단말 기호 `imp_aexp`의 각 생성 규칙을 Lean 식으로 변환한다.
-/

/-- Imp의 산술식 -/
declare_syntax_cat imp_aexp
/-- 숫자 리터럴 -/
syntax:max num : imp_aexp
/-- `Ident` 또는 Lean 식별자 -/
syntax:max ident : imp_aexp
/-- 덧셈 -/
syntax:65 imp_aexp:65 " + " imp_aexp:66 : imp_aexp
/-- 뺄셈 -/
syntax:65 imp_aexp:65 " - " imp_aexp:66 : imp_aexp
/-- 곱셈 -/
syntax:70 imp_aexp:70 " * " imp_aexp:71 : imp_aexp
/-- 그룹을 지정하는 괄호 -/
syntax:max "(" imp_aexp ")" : imp_aexp
/-- Lean 구문 끼워 넣기 -/
syntax:max "~" term:max : imp_aexp

/-- Imp 산술식을 Lean 항에 삽입한다. -/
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

/-!
(세부 사항 끝)

#### 건너뛰어도 되는 세부 사항: 불리언 식의 표기
-/

/-- Imp의 불리언 식 -/
declare_syntax_cat imp_bexp
/--
불리언 리터럴(`true` 또는 `false`)과 Lean 식별자
-/
syntax:max ident : imp_bexp
/-- 두 산술식의 값이 같은지 비교한다. -/
syntax:50 imp_aexp:51 " = " imp_aexp:51 : imp_bexp
/-- 두 산술식의 값이 다른지 비교한다. -/
syntax:50 imp_aexp:51 " ≠ " imp_aexp:51 : imp_bexp
/-- 작거나 같다. -/
syntax:50 imp_aexp:51 " ≤ " imp_aexp:51 : imp_bexp
/-- 크다. -/
syntax:50 imp_aexp:51 " > " imp_aexp:51 : imp_bexp
/-- 불리언 부정 -/
syntax:70 "¬ " imp_bexp:70 : imp_bexp
/-- 불리언 논리곱(오른쪽 결합) -/
syntax:35 imp_bexp:36 " ∧ " imp_bexp:35 : imp_bexp
/-- 그룹을 지정하는 괄호 -/
syntax:max "(" imp_bexp ")" : imp_bexp
/-- Lean 구문 끼워 넣기 -/
syntax:max "~" term:max : imp_bexp

/-- Imp 불리언 식을 Lean 항 안에 삽입한다. -/
syntax:80 "bexp " "{" imp_bexp "}" : term

/-!
(세부 사항 끝)

#### 건너뛰어도 되는 세부 사항: 불리언 식의 매크로 규칙
-/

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

/-!
(세부 사항 끝)
-/

#check aexp { 3 + (X * 2) }
#check bexp { true ∧ ¬(X ≤ 4) }
#check fun x:Aexp => aexp { 3 + x }
#check fun x:Aexp => aexp { 3 + ~(Aexp.mult x x) }

/-!
#### 건너뛰어도 되는 세부 사항: 식을 원래 표기로 출력하기

여기서는 `Aexp`와 `Bexp`의 *역정교화기(delaborator)*를 작성한다. 역정교화기는 `macro_rules`와 반대
방향으로 동작한다고 생각하면 된다. *정교화된* 항을 사용자가 읽기 좋은 표기로 되돌려 출력하는
역할이다.
-/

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

/-!
(세부 사항 끝)

보기 좋게 출력한 식의 모양은 원래 표기와 조금 다를 수 있다. 예를 들어 `aexp { 3 + (X * 2) }`에서
`X * 2`를 감싼 괄호는 출력하지 않는다. 괄호를 배치하는 단계에서 이 괄호가 불필요하다고 판단하기
때문이다.
-/

/-- info: aexp {3 + X * 2} : Aexp -/
#guard_msgs in
#check aexp { 3 + (X * 2) }

/-- info: bexp {true ∧ ¬ (X ≤ 4)} : Bexp -/
#guard_msgs in
#check bexp { true ∧ ¬(X ≤ 4) }

/-!
### 평가

산술식과 불리언 식의 평가기가 변수를 처리할 수 있도록 상태 `st`를 추가 인자로 받게 하자. 변수 값은
`Typeclasses` 장에서 정의한 사상 조회 표기 `st[x]`로 읽는다. 앞에서 `open scoped MyGetElem`을 쓴
이유도 이 표기를 쓰기 위해서다. 이 명령은 모듈 전체가 아니라 표기처럼 해당 범위에 등록한 항목만
연다.
-/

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

/-!
상태에도 전체 맵의 표기(`x →ₜ v` 등)를 그대로 사용한다.
-/

example : aexp { 3 + (X * 2) }.eval (X →ₜ 5) = 13 := by rfl

example : aexp { Z + (X * Y) }.eval (X →ₜ 5 ; Y →ₜ 4) = 20 := by rfl

example : bexp { true ∧ ¬(X ≤ 4) }.eval (X →ₜ 5) = true := by rfl

/-!
## 명령

이제 Imp *명령*(또는 *문장*)의 구문과 동작을 정의할 준비가 되었다. 명령 `c`의 형태는
비형식적으로 다음 BNF 문법으로 표현한다.

```
c ::= skip
    | x := a
    | c ; c
    | if ( b ) { c } else { c }
    | while ( b ) { c }
```

명령의 추상 구문을 형식적으로 정의하면 다음과 같다.
-/

inductive Com where
  | skip
  | asgn (x : Ident) (a : Aexp)
  | seq (c₁ c₂ : Com)
  | cond (b : Bexp) (c₁ c₂ : Com)
  | whileDo (b : Bexp) (c : Com)

/-!
#### 건너뛰어도 되는 세부 사항: 명령의 표기와 매크로 규칙
-/

/-- Imp 명령 -/
declare_syntax_cat imp_com
/-- 아무 일도 하지 않는 명령(`skip`) -/
syntax:max ident : imp_com
/--
순차 실행은 한 명령에 이어 다음 명령을 실행한다. 오른쪽으로 결합하며 우선순위는 min + 1 =
11이다.
-/
syntax:80 imp_com:11 Lean.Parser.semicolonOrLinebreak ppHardSpace imp_com:min : imp_com
/-- 대입 -/
syntax:max ident ppHardSpace ":=" ppHardSpace imp_aexp : imp_com
/-- 조건문 -/
syntax:max "if " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" ppHardSpace "else" ppHardSpace "{" imp_com "}" : imp_com
/-- 루프 -/
syntax:max "while " "(" imp_bexp ")" ppHardSpace "{" imp_com "}" : imp_com
/-- Lean 구문 끼워 넣기 -/
syntax:max "~" term:max : imp_com

/-- Lean 코드에 Imp 명령을 삽입한다. -/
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

/-!
(세부 사항 끝)

#### 건너뛰어도 되는 세부 사항: 명령을 원래 표기로 출력하기
-/

namespace Imp.Delab
open Lean PrettyPrinter Delaborator SubExpr Imp.Elab

/--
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

/-!
(세부 사항 끝)

앞에서 본 팩토리얼 함수를 형식적 정의로 다시 써 보자. 이 명령이 종료하면 변수 `Y`에는 `X`의
초깃값의 팩토리얼이 들어 있다. 이 장 맨 앞의 구체적인 Imp 프로그램과 비교해 보라.
-/

def fact_in_lean : Com := imp {
  Z := X
  Y := 1
  while (Z ≠ 0) {
    Y := Y * Z
    Z := Z - 1
  }
}

/-!
역정교화기를 등록했으므로 `#print`로 정의된 프로그램을 살펴볼 수 있다. 그러면 저장된 정의를
역정교화해 같은 구문으로 출력한다.
-/

#print fact_in_lean
-- ==> def fact_in_lean : Com :=
--     imp {Z := X; Y := 1; while (Z ≠ 0) {Y := Y * Z; Z := Z - 1}}

/-!
### 표기법을 풀어 보기

표기법은 식의 전체 구조를 파악하는 데 유용하다. 반대로 표기를 끄고 파싱된 구조를 기본 항으로
확인하면 도움이 될 때도 있다. `Typeclasses` 장에서 잠깐 언급한 `set_option pp.notation false`를
다음과 같이 사용하면 된다.
-/

#check imp { X := X + 1 }
-- ==> imp {X := X + 1} : Com

set_option pp.notation false in
#check imp { X := X + 1 }
-- ==> Com.asgn "X" ((Aexp.id "X").plus (Aexp.num 1)) : Com

/-!
### 추가 예제

몇 가지 예를 더 살펴보자.

대입의 예다.
-/

def plus2 : Com := imp { X := X + 2 }
def multXandYinZ : Com := imp { Z := X * Y }

/-!
반복문의 예다.
-/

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

/-!
무한 루프의 예다.
-/

def loop : Com := imp { while (true) { skip } }

/-!
## 명령 평가

이제 Imp 명령을 평가한다는 것이 무엇인지 정의하자. `while` 루프가 항상 종료하는 것은 아니므로
평가 함수를 정의하기가 까다롭다.

### 함수로 정의한 평가: 실패한 시도

일반적인 프로그래밍 언어라면 평가 함수를 다음과 같이 정의할 수 있다. Lean은 이 정의를 거부한다. 정의
뒤의 주석은 `sf_expect_failure_in?`를 썼을 때 출력되는 메시지다.
-/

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
-- ==> fail to show termination for
--       Com.eval
--     with errors
--     failed to infer structural recursion:
--     Cannot use parameter st:
--       the type TotalMap Ident Nat does not have a `.brecOn` recursor
--     Cannot use parameter c:
--       failed to eliminate recursive application
--         eval st (imp {c; while (b) {c}})
--
--
--     failed to prove termination, possible solutions:
--       - Use `have`-expressions to prove the remaining goals
--       - Use `termination_by` to specify a different well-founded relation
--       - Use `decreasing_by` to specify your own tactic for discharging this kind of goal
--     st : State
--     b : Bexp
--     c : Com
--     h✝ : Bexp.eval st b = true
--     ⊢ 1 + sizeOf c + (1 + sizeOf b + sizeOf c) < 1 + sizeOf b + sizeOf c

/-!
Lean은 이 함수가 반드시 종료한다는 보장이 없으므로 정의를 거부한다. 오류 메시지의 `sizeOf`는 구문
트리의 크기인데, 마지막 재귀 호출에 넘긴 `c; while (b) {c}`가 원래의 `while (b) {c}`보다 크다.
실제로 *항상 종료하지는 않는다*. 완전한 `Com.eval`을 위의 `loop` 프로그램에 적용하면 영원히
실행된다. Lean은 프로그래밍 언어이면서 일관된 논리 체계여야 하므로 종료하지 않을 수 있는 함수를
보통의 정의로 받아들이지 않는다. `partial` 키워드를 붙이면 그런 함수도 정의하고 실행할 수 있다.
하지만 그때는 Lean이 함수의 본문을 증명에서 볼 수 없게 감추므로, 이 함수가 명령을 어떻게 평가하는지
증명할 수 없다.

Lean이 종료하지 않는 재귀 함수를 허용한다면 어떤 문제가 생기는지 보자.
-/

sf_expect_failure_in
  theorem loop_false (n : Nat) : False := loop_false n

/-!
그러면 `False` 같은 명제도 증명할 수 있다. 예를 들어 `loop_false 0`이 `False`의 증명이 되어
논리의 일관성이 무너진다.

이처럼 일부 입력에서 종료하지 않으므로 완전한 `Com.eval`을 그대로 Lean에 정의할 수는 없다.
별도의 기법이나 우회 방법이 필요하다.

### 관계로 정의한 평가

더 나은 방법은 `Com.eval`을 *함수* 대신 *관계*로 정의하는 것이다. Slang 장의 `Aexp.EvalR`에서처럼
결과를 `State` 대신 `Prop`으로 둔다.

이렇게 하면 번거로운 우회책을 피할 뿐 아니라 정의도 더 유연해진다. 예를 들어 언어에 `any` 같은
비결정적 기능을 추가하면 평가 역시 비결정적이어야 한다. 그 경우 평가는 전함수가 아닐 뿐더러
하나의 입력에 여러 결과가 가능하므로 함수 자체가 아니다.

### 연산 의미론

`Com.EvalR` 관계에는 `st =[ c ]=> st'`라는 표기를 쓴다. `st =[ c ]=> st'`는 초기 상태 `st`에서
프로그램 `c`를 실행한 결과가 최종 상태 `st'`라는 뜻이다. “`c`가 상태 `st`를 `st'`로 바꾼다”라고
읽을 수 있다.

평가의 뜻을 먼저 추론 규칙으로 적어 보자.

```
          ───────────────── (skip)
          st =[ skip ]=> st

            a.eval st = n
     ────────────────────────────── (asgn)
     st =[ x := a ]=> (x →ₜ n ; st)

           st  =[ c₁ ]=> st'
           st' =[ c₂ ]=> st''
          ──────────────────── (seq)
          st =[ c₁;c₂ ]=> st''

           b.eval st = true
           st =[ c₁ ]=> st'
─────────────────────────────────────── (ifTrue)
st =[ if (b) { c₁ } else { c₂ } ]=> st'

           b.eval st = false
           st =[ c₂ ]=> st'
─────────────────────────────────────── (ifFalse)
st =[ if (b) { c₁ } else { c₂ } ]=> st'

           b.eval st = false
      ──────────────────────────── (whileFalse)
      st =[ while (b) { c } ]=> st

           b.eval st = true
            st =[ c ]=> st'
    st' =[ while (b) { c } ]=> st''
    ─────────────────────────────── (whileTrue)
    st  =[ while (b) { c } ]=> st''
```

다음은 이를 형식화한 정의다. 각 생성자가 어떤 추론 규칙에 대응하는지 확인하자.
-/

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

/-!
#### 건너뛰어도 되는 세부 사항: 평가 관계의 표기
-/

class HasEval (Com : Type) (In : outParam <| Type) (Out : outParam <| Type) where
  Eval : Com → In → Out → Prop

namespace HasEval
/--
평가 표기 `st =[ c ]=> st'`에서 명령을 `imp_com` 구문으로 쓴다.
-/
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

/-!
(세부 사항 끝)

평가를 관계로 정의하면 Lean의 계산만으로 프로그램의 최종 상태를 구할 수 없다. 주어진 프로그램이
그 상태에 도달한다는 증명을 직접 구성해야 한다.
-/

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
  -- `seq` 규칙에 중간 상태를 명시해야 할 때는 `EvalR.seq (st' := ...)`로 쓴다. `EvalR.asgn (by
  -- rfl)`로 쓰면 변수 조회에서 생기는 하위 목표를 곧바로 닫을 수 있다.
  apply EvalR.seq (st' := {X ↦ 2})
  · apply EvalR.asgn (by rfl)
  · apply EvalR.ifFalse
    · rfl
    · apply EvalR.asgn (by rfl)

/-!
전역 함수 맵의 갱신 기호(`→ₜ`)는 입력하기 번거로우므로 `KVPair`들을 `{}` 안에 쓰는 표기법을
선호한다.

위 증명에서 `EvalR.asgn`의 전제를 `rfl`로 보이면 우변의 값이 계산되어 `st'`까지 결정할 수 있다.

예제를 몇 가지 더 보자. 첫 번째 예제에서 `~`를 쓴 이유는 Lean 항 `.num x`를 Imp 구문 안에 넣기
위해서다.
-/

example {x : Nat} : ∅ =[ X := ~(.num x) ]=> {X ↦ x} := by
  apply EvalR.asgn
  -- `⊢ Aexp.eval ∅ (Aexp.num x) = (X ↦ x).value`는 `simp`나 `rfl`로 증명할 수 있다.
  simp

/-!
`apply EvalR.asgn (by rfl)`를 쓰면 더 짧아진다. `=`에 대한 하위 증명을 `rfl`이 곧바로
마무리한다.
-/

example {x : Nat} : ∅ =[ X := ~(.num x) ]=> {X ↦ x} := by
  apply EvalR.asgn (by rfl)

example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
  apply EvalR.seq
  · -- `⊢ imp {X := 2}.EvalR ∅ ?st'`
    -- 메타변수 `?st'`에 `{X ↦ 2}` 또는 이와 동등한 상태를 대입한다.
    apply EvalR.asgn (by rfl)
  · simp only [Aexp.eval_num, evalR_eq]
    apply EvalR.asgn (by rfl)

/-!
이 경우에는 `rfl`이 `simp`보다 강력하다. 상태 `?st'`는 `X →ₜ ?n ; ∅` 꼴이고, `EvalR.asgn`의 전제는
아직 모르는 값 `?n`이 우변에 있는 등식이다. `rfl`은 `?n`의 값을 정할 수 있지만 `simp`는 그러지
못한다. 다음과 같이 `simp`를 쓰면 목표 `2 = ?n`이 풀리지 않고 남는다.
-/

sf_expect_failure_in
  example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
    apply EvalR.seq
    · apply EvalR.asgn
      simp -- `simp`가 메타변수의 값을 정하지 못하므로 실패한다.
    · sorry

/-!
`st'`를 직접 지정하면 `simp`도 쓸 수 있다.
-/

example : ∅ =[ X := 2; Y := 3 ]=> {Y ↦ 3, X ↦ 2} := by
  apply EvalR.seq (st' := {X ↦ 2})
  · apply EvalR.asgn
    simp
  · apply EvalR.asgn
    simp

/-!
#### 연습문제: 별 2개 (ceval_example₂)
-/

theorem ceval_example₂ :
    ∅ =[
      X := 0;
      Y := 1;
      Z := 2
    ]=> {Z ↦ 2, Y ↦ 1, X ↦ 0} := by
  sorry

/-!
#### 퀴즈

다음 명제를 증명할 수 있는가?

```
∀ (c : Com) (st st' : State),
  st =[ skip; c ]=> st' →
  st =[ c ]=> st'
```

(A) 그렇다 (B) 아니다 (C) 모르겠다

#### 퀴즈

다음 명제를 증명할 수 있는가?

```
∀ (c₁ c₂ : Com) (st st' : State),
  st =[ c₁; c₂ ]=> st' →
  st =[ c₁ ]=> st →
  st =[ c₂ ]=> st'
```

(A) 그렇다 (B) 아니다 (C) 모르겠다

#### 퀴즈

다음 명제를 증명할 수 있는가?

```
∀ (b : Bexp) (c : Com) (st st' : State),
  st =[ if (b) { c } else { c } ]=> st' →
  st =[ c ]=> st'
```

(A) 그렇다 (B) 아니다 (C) 모르겠다

#### 퀴즈

다음 명제를 증명할 수 있는가?

```
∀ (b : Bexp),
  (∀ st, b.eval st = true) →
  ∀ (c : Com) (st : State),
  ¬ ∃ st', st =[ while (b) { c } ]=> st'
```

(A) 그렇다 (B) 아니다 (C) 모르겠다

#### 퀴즈

다음 명제를 증명할 수 있는가?

```
∀ (b : Bexp) (c : Com) (st : State),
  (¬ ∃ st', st =[ while (b) { c } ]=> st') →
  ∀ st'', b.eval st'' = true
```

(A) 그렇다 (B) 아니다 (C) 모르겠다

### 평가의 결정성

평가를 계산 대신 관계로 정의하면 모든 입력에서 평가가 끝나야 한다는 제약이 없어진다. 그렇다면 이
관계는 정말 부분 *함수*일까? 같은 상태에서 같은 명령을 실행해 서로 다른 두 최종 상태에 도달할 수
있을까? 그런 일은 일어나지 않는다. `Com.EvalR`는 부분 함수다.
-/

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

/-!
`ceval_deterministic`을 사용하면 다음과 같은 성질을 증명할 수 있다. 위의 두 번째 퀴즈에 대한
답이기도 하다.
-/

theorem quiz2_answer (c₁ c₂ : Com) (st st' : State)
    (h₁ : st =[ c₁; c₂ ]=> st') (h₂ : st =[ c₁ ]=> st) :
    st =[ c₂ ]=> st' := by
  inversion h₁ with
  | seq smid hc₁ hc₂ =>
    have hmid : smid = st := ceval_deterministic hc₁ h₂
    subst hmid
    exact hc₂

/-!
#### 연습문제: 별 3개, 선택 (pupToN)

`1`부터 `X`까지 양 끝을 포함한 수의 합을 변수 `Y`에 저장하는 Imp 프로그램을 작성하라.
`pup_to_2_ceval`을 거꾸로 읽어 프로그램이 상태를 어떻게 바꿔야 하는지 알아보자. 이 정리의 증명은
다소 길다.
-/

def pupToN : Com := sorry

theorem pup_to_2_ceval :
    {X ↦ 2} =[ pupToN ]=>
      {X ↦ 0, Y ↦ 3, X ↦ 1, Y ↦ 2, Y ↦ 0, X ↦ 2} := by
  sorry

/-!
## Imp 프로그램의 성질 증명하기

뒤의 장들에서는 Imp 프로그램의 성질을 더 체계적으로 증명하는 기법을 배운다. 여기서는 기본
정의만으로도 무엇을 증명할 수 있는지 몇 가지 예를 살펴보자. 세부 단계를 직접 다뤄야 하지만
지금까지 배운 것만으로도 가능하다.
-/

theorem plus2_spec {st : State} {n : Nat} {st' : State}
    (hx : st[X] = n) (heval : st =[ plus2 ]=> st') :
    st'[X] = n + 2 := by
  -- `heval`에 역전을 적용하면 평가 관계의 한 단계가 드러난다. `plus2`는 대입이므로 `st'`는 `st`에서
  -- `X`의 값을 갱신한 상태여야 한다.
  rw [plus2] at heval
  inversion heval with
  | asgn m h =>
    simp [hx] at h ⊢
    lia

/-!
#### 연습문제: 별 3개, 선택 (multXandYinZ_spec)

`multXandYinZ`의 명세를 작성하고 증명하라.
-/

-- 여기에 작성한다.

/-!
#### 연습문제: 별 3개, 선택 (loop_never_stops)

힌트: `loop`가 종료한다는 가정의 유도 과정에 귀납법을 적용한다. 대부분의 경우에는 명령의 동등식
자체가 성립할 수 없으므로 `simp`/`contradiction` 한 단계로 끝난다. `induction`을 쓰려면
`h : st =[ loop ]=> st'`의 명령 자리가 변수여야 하므로, 먼저 `generalize heq : loop = c at h`로 이름을
붙인다.
-/

theorem loop_never_stops (st st' : State) :
    ¬ (st =[ loop ]=> st') := by
  sorry

/-!
#### 연습문제: 별 3개 (no_whiles_eqv)

다음 함수는 while 반복문이 없는 프로그램에서만 `true`를 반환한다. `inductive`를 사용해 `c`에
while이 없을 때만 성립하는 성질 `Com.NoWhilesR`를 정의하고 이것이 `Com.no_whiles`와 동치임을
증명하라.
-/

def Com.no_whiles (c : Com) : Bool :=
  match c with
  | imp {skip} => true
  | imp {x := a} => true
  | imp {c₁; c₂} => no_whiles c₁ && no_whiles c₂
  | imp {if (b) {ct} else {cf}} => no_whiles ct && no_whiles cf
  | imp {while (b) {c}} => false

inductive Com.NoWhilesR : Com → Prop where
  -- 여기에 작성한다.

theorem no_whiles_eqv (c : Com) :
    c.no_whiles = true ↔ Com.NoWhilesR c := by
  sorry

/-!
#### 연습문제: 별 4개 (no_whiles_terminating)

다음 정리는 `while` 반복문이 없는 Imp 프로그램은 항상 종료한다고 말한다. 이를 증명하라.
-/

theorem no_whiles_terminating {c : Com} (st : State)
    (h : Com.NoWhilesR c) :
    ∃ st', st =[ c ]=> st' := by
  sorry

/-!
## 사례 연구(선택)

앞에서 본 팩토리얼 프로그램을 다시 보자. 이번에는 증명하기 편하도록 작은 부분으로 나누었다.
-/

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

/-!
팩토리얼 함수는 수학적으로 다음과 같이 정의할 수도 있다.
-/

def realFact (n : Nat) : Nat :=
  match n with
  | 0 => 1
  | n' + 1 => (n' + 1) * realFact n'

/-!
두 정의의 결과가 같음을 보이자. 변수 `X`의 값이 `n`인 상태에서 `factCom`을 시작하면 프로그램이
종료하고, 그때 변수 `Y`에는 `n`의 팩토리얼이 들어 있어야 한다.

이를 증명하는 데 핵심이 되는 개념은 반복문 불변식이다.
-/

def FactInvariant (n : Nat) (st : State) : Prop :=
  st[Y] * realFact st[Z] = realFact n

/-!
먼저 팩토리얼 반복문의 본문이 불변식을 보존한다는 것을 보인다.
-/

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
        -- 어떤 `z`에 대해 `st[Z] = z + 1`임을 보인다.
        cases hzz : st[Z] with
        | zero => contradiction
        | succ z =>
          rw [hzz, realFact] at hinv
          rw [Nat.add_sub_cancel, Nat.mul_assoc]
          exact hinv

/-!
이 결과로 반복문 전체가 불변식을 보존한다는 것도 증명할 수 있다.
-/

theorem factLoop_preserves_invariant {st st' : State} {n : Nat}
    (hinv : FactInvariant n st) (heval : st =[ factLoop ]=> st') :
    FactInvariant n st' := by
  generalize heq : factLoop = c at heval
  induction heval with
  | whileFalse hb =>
    -- 반복문을 한 번도 실행하지 않으면 자명하다.
    exact hinv
  | @whileTrue st st' st'' b c hb hc hloop ih₁ ih₂ =>
    -- 반복문을 실행하면 `factBody`가 `FactInvariant`를 보존한다는 사실을 이용해 증명 단계를
    -- 연결하면 된다.
    rw [factLoop] at heq
    injection heq with hb' hc'
    subst hb' hc'
    have hz : st[Z] ≠ 0 := by
      intro hz
      simp [hz] at hb
    apply ih₂ (factBody_preserves_invariant hinv hz hc)
    rfl
  | skip | asgn | seq | ifTrue | ifFalse => simp [factLoop] at heq

/-!
이제 임의의 반복문에서 실행이 종료했다면 마지막 상태에서 반복 조건이 거짓임을 보인다.
-/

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

/-!
이제 앞선 결과를 조합할 수 있다.
-/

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
          -- 반복문을 실행하기 전에는 불변식이 참이다.
          have hinv : FactInvariant n (Y →ₜ 1 ; Z →ₜ st[X] ; st) := by
            have hyz : Y ≠ Z := by decide
            simp [FactInvariant, hyz, hx]
          -- 따라서 반복문이 끝난 뒤에도 불변식이 성립한다.
          have hinv' := factLoop_preserves_invariant hinv h₄
          -- 반복문이 종료했다면 `Z`는 `0`이다. 그러므로 `Y`는 `X`의 팩토리얼이다.
          rw [factLoop] at h₄
          have hz := guard_false_after_loop h₄
          simp at hz
          rw [FactInvariant, hz, realFact, Nat.mul_one] at hinv'
          exact hinv'

/-!
상태를 하나씩 확인하고 정의를 풀어 쓰는 작업을 더 강력한 보조 정리나 일관된 추론 원리로 줄일 수
있을까? 바로 그 문제를 호어 논리 장에서 다룬다.

#### 연습문제: 별 4개, 선택 (subtract_slowly_spec)

위의 `factCom` 명세와 아래 불변식을 참고해 `subtract_slowly`의 명세를 증명하라.
-/

def SsInvariant (n z : Nat) (st : State) : Prop :=
  st[Z] - st[X] = z - n

-- 여기에 작성한다.

/-!
## 추가 연습문제

#### 연습문제: 별 3개 (stack_compiler)

옛 HP 계산기, Forth와 Postscript 같은 프로그래밍 언어, Java 가상 머신 같은 추상 기계는 스택으로
산술식을 평가한다. 예를 들어 다음 식을 보자.

```
(2*3)+(3*(4-2))
```

이 식을 스택 명령으로 쓰면 다음과 같다.

```
2 3 * 3 4 2 - * +
```

평가 과정은 다음과 같다. 왼쪽에는 스택의 내용이, 오른쪽에는 실행할 프로그램이 있다.

```
[ ]           |    2 3 * 3 4 2 - * +
[2]           |    3 * 3 4 2 - * +
[3, 2]        |    * 3 4 2 - * +
[6]           |    3 4 2 - * +
[3, 6]        |    4 2 - * +
[4, 3, 6]     |    2 - * +
[2, 4, 3, 6]  |    - * +
[2, 3, 6]     |    * +
[6, 6]        |    +
[12]          |
```

이 연습문제의 목표는 `Aexp`를 스택 기계 명령으로 변환하는 작은 컴파일러를 만드는 것이다.

스택 언어의 명령어 집합은 다음과 같다.

- `sPush n`은 수 `n`을 스택에 넣는다.
- `sLoad x`는 저장소에서 식별자 `x`의 값을 읽어 스택에 넣는다.
- `sPlus`는 스택 맨 위의 두 수를 꺼내 더한 뒤 결과를 다시 넣는다.
- `sMinus`도 마찬가지로 두 수를 꺼내되, 두 번째로 꺼낸 수에서 첫 번째 수를 뺀다.
- `sMult`는 같은 방식으로 두 수를 곱한다.
-/

namespace StackCompiler

inductive Sinstr : Type where
  | sPush (n : Nat)
  | sLoad (x : String)
  | sPlus
  | sMinus
  | sMult

open Sinstr

/-!
스택 언어 프로그램을 평가하는 함수를 작성하라. 입력은 상태, 수의 리스트로 나타낸 스택, 명령의
리스트로 나타낸 프로그램이다. 리스트의 첫 원소가 스택의 맨 위에 있다. 프로그램을 실행한 뒤의
스택을 반환하고 아래 예제로 함수를 확인하라.

스택에 원소가 두 개 미만일 때 `sPlus`, `sMinus`, `sMult`를 어떻게 처리할지는 정해져 있지 않다.
올바른 컴파일러라면 그런 프로그램을 만들지 않으므로 어느 쪽도 상관없다. 다만 뒤의 연습문제에서는
해당 명령을 건너뛰고 다음 명령을 실행하는 편이 좋다.
-/

def sExecute (st : State) (stack : List Nat) (prog : List Sinstr) :
    List Nat :=
  sorry

-- 여기에 작성한다.

theorem sExecute1 :
    sExecute ∅ [] [sPush 5, sPush 3, sPush 1, sMinus] = [2, 5] := by
  sorry

theorem sExecute2 :
    sExecute {X ↦ 3} [3, 4] [sPush 4, sLoad X, sMult, sPlus] =
      [15, 4] := by
  sorry

/-!
이제 `Aexp`를 스택 기계 프로그램으로 컴파일하는 함수를 작성하라. 프로그램을 실행한 결과는 식의
값을 스택에 넣은 것과 같아야 한다.
-/

def sCompile (a : Aexp) : List Sinstr :=
  sorry

-- 여기에 작성한다.

/-!
`sCompile`을 정의한 뒤 다음 명제를 증명해 제대로 작동하는지 확인하라.
-/

theorem sCompile1 :
    sCompile (aexp { X - (2 * Y) }) =
      [sLoad X, sPush 2, sLoad Y, sMult, sMinus] := by
  sorry

/-!
#### 연습문제: 별 3개 (execute_app)

스택 프로그램 `p₁ ++ p₂`의 실행은 두 단계로 나눌 수 있다. 먼저 `p₁`을 실행하고 그 결과 스택에서
`p₂`를 실행해도 결과가 같음을 증명하라.
-/

theorem execute_app (st : State) (p₁ p₂ : List Sinstr)
    (stack : List Nat) :
    sExecute st stack (p₁ ++ p₂) =
      sExecute st (sExecute st stack p₁) p₂ := by
  sorry

/-!
#### 연습문제: 별 3개 (compiler_correct)

앞서 구현한 컴파일러의 정당성을 증명하자. 아래 보조 정리부터 증명하라. 어렵다면 `sExecute`나
`sCompile`의 구현을 단순화할 수 있는지 살펴보라.
-/

theorem sCompile_correct_aux (st : State) (a : Aexp) (stack : List Nat) :
    sExecute st stack (sCompile a) = Aexp.eval st a :: stack := by
  sorry

/-!
이 보조 정리를 증명하면 본 정리는 쉽게 따라온다.
-/

theorem sCompile_correct (st : State) (a : Aexp) :
    sExecute st [] (sCompile a) = [Aexp.eval st a] := by
  sorry

end StackCompiler

/-!
#### 연습문제: 별 3개, 선택 (short_circuit)

현대 프로그래밍 언어 대부분은 불 연산 `and`를 단락 평가한다. `Bexp.and b₁ b₂`에서는 먼저 `b₁`을
평가한다. 결과가 `false`이면 `b₂`를 평가하지 않고 전체 `and` 식의 값으로 즉시 `false`를
반환한다. 그 외에는 `b₂`를 평가해 `and`의 결과를 정한다.

`Bexp.and`를 이 방식으로 단락 평가하도록 `Bexp.eval`의 다른 버전을 작성하고 원래의 `Bexp.eval`과
동등함을 증명하라. Imp의 식 평가가 단순하기 때문에 가능한 일이다. 식 평가가 끝나지 않을 수 있는
언어에서는 단락 평가하는 `and`를 쓰면 종료하는 프로그램이 늘어나므로 원래 정의와 동등하지 않다.
-/

def Bexp.evalSC (st : State) (b : Bexp) : Bool := sorry

-- 여기에 작성한다.

theorem Bexp.eval_eq_evalSC (st : State) (b : Bexp) :
    b.eval st = b.evalSC st := by
  sorry

/-!
#### 연습문제: 별 3개, 선택 (break_imp)

C와 Java 같은 명령형 언어에는 반복문 실행을 중단하는 `break`나 이에 해당하는 문장이 있다.
이번에는 Imp에 `break`를 추가하자. 먼저 명령의 구문에 경우 하나를 더해야 한다. Lean에서 `break`는
예약어이므로 `brk`로 줄여 쓴다.
-/

namespace Imp.Break

inductive Com where
  | skip
  | brk                          -- <--- NEW
  | asgn (x : Ident) (a : Aexp)
  | seq (c₁ c₂ : Com)
  | cond (b : Bexp) (c₁ c₂ : Com)
  | whileDo (b : Bexp) (c : Com)

/-!
#### 건너뛰어도 되는 세부 사항: 명령의 표기와 매크로 규칙
-/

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

/-!
(세부 사항 끝)

다음은 `brk`의 동작을 정할 차례다. 순서대로 실행하는 명령들 가운데 `brk`를 만나면 나머지 명령의
실행을 멈추고 가장 가까운 바깥 반복문에 종료 신호를 보낸다. 바깥에 반복문이 없으면 프로그램
전체가 종료한다. 최종 상태는 `brk`를 실행하던 시점 그대로다.

`brk`가 여러 반복문 안에 중첩된 경우를 주의하자. 이때 `brk`는 가장 안쪽 반복문 하나만 종료해야
한다. 따라서 다음 프로그램을 실행하고 나면

```
X := 0;
Y := 1;
while (0 ≠ Y) {
  while (true) {
    brk
  };
  X := 1;
  Y := Y - 1
}
```

`X`의 값은 `0`이 아니라 `1`이어야 한다.

이 동작을 표현하는 한 방법은 평가 관계에 매개변수 하나를 추가해 명령이 `brk`를 실행했는지
기록하는 것이다.
-/

inductive Result : Type where
  | sContinue
  | sBreak

open Result

/-!
`st =[ c ]=> st' // s`는 상태 `st`에서 명령 `c`를 시작하면 상태 `st'`에서 종료하며 신호 `s`를
보낸다는 뜻이다. `s = sBreak`이면 가장 안쪽의 바깥 반복문(또는 프로그램 전체)을 즉시 종료하고,
`s = sContinue`이면 정상적으로 계속 실행한다.

`st =[ c ]=> st' // s`의 정의는 기존 평가 관계(`st =[ c ]=> st'`)와 거의 같다. 각 명령에서 종료
신호를 어떻게 처리할지만 정하면 된다.

- `skip`은 상태를 그대로 두고 바깥 반복문이 계속 실행되도록 한다.
- `brk`는 상태를 그대로 두고 `sBreak` 신호를 보낸다.
- 대입 명령은 상태에서 해당 변수의 값을 갱신하고 정상적으로 계속하라는 신호를 보낸다.
- `if (b) {c₁} else {c₂}`는 기존 Imp 의미론과 같은 방식으로 상태를 갱신하고 실제로 실행한 분기의
  신호를 전달한다.
- 순차 명령 `c₁ ; c₂`는 먼저 `c₁`을 실행한다. `sBreak`가 나오면 `c₂`를 건너뛰고 `sBreak`를
  바깥으로 전달한다. 결과 상태는 `c₁`만 실행한 상태다. 그 외에는 `c₁`의 결과 상태에서 `c₂`를
  실행하고 거기서 나온 신호를 전달한다.
- `while (b) {c}`도 이전처럼 동작한다. 다만 `b`가 `true`이면 `c`를 실행한 뒤 신호를 확인한다.
  `sContinue`이면 이전처럼 반복하고, 그렇지 않으면 이번 반복의 결과 상태에서 반복문을 종료한다.
  `brk`는 가장 안쪽 반복문만 종료하므로 어느 경우든 `while`이 바깥에 전달하는 신호는 `sContinue`다.

위 설명에 맞게 `Com.EvalR` 관계의 정의를 완성하라.
-/

inductive Com.EvalR : Com → State → State → Result → Prop where
  | skip {st : State} : EvalR (imp {skip}) st st sContinue
  -- 여기에 작성한다.

scoped notation:40 st0:41 " =[ " c " ]=> " st1:41 " // " s:41 =>
    Com.EvalR c st0 st1 s

/-!
이제 정의한 관계에 대해 다음 성질들을 증명하라.
-/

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

/-!
#### 연습문제: 별 3개, 선택 (while_break_true)

while 반복문이 종료했는데도 조건이 참이라면 본문에서 `brk`를 실행했어야 함을 증명하라.
-/

theorem while_break_true {b : Bexp} {c : Com} {st st' : State}
  (h₁ : st =[ imp { while (b) {c} } ]=> st' // sContinue)
  (h₂ : b.eval st' = true) :
  ∃ st'', st'' =[ imp { c } ]=> st' // sBreak := by
  sorry

/-!
#### 연습문제: 별 4개, 선택 (ceval_deterministic)

정의한 관계가 결정적임을 증명하라.
-/

theorem ceval_deterministic {c : Com} {st st₁ st₂ : State}
  {s₁ s₂ : Result}
  (h₁ : st =[ imp { c } ]=> st₁ // s₁)
  (h₂ : st =[ imp { c } ]=> st₂ // s₂) :
  st₁ = st₂ ∧ s₁ = s₂ := by
  sorry

end Imp.Break

/-!
#### 연습문제: 별 4개, 선택 (add_for_loop)

명령 언어에 C 방식의 `for` 반복문을 추가하고 `Com.EvalR`에서 `for`의 의미를 정의하라. 이 파일의
모든 증명을 Lean이 받아들이도록 필요한 곳에 `for`의 경우를 추가하라.

`for` 반복문은 네 요소를 인자로 받는다. (a) 시작할 때 실행하는 문장, (b) 반복을 계속할지 매번
결정하는 조건, (c) 매 반복의 끝에서 실행하는 문장, (d) 반복문 본문이다. `for`의 구체적인
표기법은 정하지 않아도 된다. 원한다면 직접 만들어 보아도 좋다.

원본 리비전: 480044d
-/
